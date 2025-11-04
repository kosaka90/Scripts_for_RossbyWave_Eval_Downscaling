load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/cd_inv_string.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"

;this script diagnoses heatwaves, given the daily maximum temperature timeseries and 
;ipctx100 (or other) percentile thresholds for each grid point, and land/sea fraction
; all data on the same grid (cmip6_256x512). The following scripts produced those
; input data (for ERA-Interim)
;concat_ERAI_sfc_daily.ncl
;calc_pctile_clim.ncl
;regrid_dailyanom.ncl

; begin
icase = "cammpas"  ; "ERAI"
igrid = "cmip6_256x512"
idrv = "ERAINT"
iexp = "evaluation"
igrid = "cmip6_256x512"
varname = "tasmax"
stats_type = "max" ; "max","min","sum"; see NCL function calculate_daily_values
plev  = -1
ipct = 0.95
nhwday = 3

;iyear = 1990

iseason = "JJA"
clim_styr = 1990
clim_edyr = 2010

tgtdomain = "CONUS" 
clim_type = "nofilter_daily"

;;;;; specify the input and output directories ;;;;;
nersc_host = getenv("NERSC_HOST")
;NCAR
if(ismissing(nersc_host)) then
    remapdir = "/glade/u/home/ksa/dca/mapping" ;NCAR
    indir_root = "/glade/work/ksa/FACETS/DCA"
    latlonfile = (remapdir + "/cmip6_256x512_latlon.nc")

else ;NERSC
    indir_root = "/pscratch/sd/k/ksa/simulation/FACETS"
    remapdir = "/global/cfs/cdirs/m2637/ksa/gridmaps" 
    latlonfile =(remapdir + "/cmip6_256x512_latlon.nc")
    indir = (indir_root + "/" + icase + "/day/" + igrid  )    
end if

dopt = True
dopt@PrintStat = True

;---------------------------------------------------------------
orig_res = "NAM-22"
if(icase .eq. "ERAI" )then
      orig_res = "ERAI_g4" ;overwrite
      namres = orig_res
end if

indir = (indir_root + "/" + icase + "/day/" + igrid)

;; read daily file for the year
infile = (varname + "_" + clim_type + "_" +  stats_type + "_" + icase  \
                     + "_" + orig_res + "_" + iyear + "_" + igrid + ".nc")

fin    = addfile ((indir + "/" + infile), "r")   
time = fin->time

TIME    = cd_calendar(time, 0)          ; type float 
calyear    = toint( TIME(:,0) )
calmonth   = toint( TIME(:,1) )
calday     = toint( TIME(:,2) ) 
ddd     = day_of_year(calyear, calmonth, calday) 
yyyyddd = calyear*1000 + ddd                                  ; needed for input
yyyyddd_str = tostring(yyyyddd)
nt = dimsizes(time)

if (iseason .eq. "JJA") then
    stmonth = 6  ;only specific month to avoid missing values in the first and last years for time-filtered anomalies
    edmonth = 8
    stday = 1
    edday = 31
end if

stind = ind(calmonth .eq. stmonth .and. calday .eq. stday)
edind = ind(calmonth .eq. edmonth .and. calday .eq. edday)

invar = fin->$varname$(stind:edind,:,:)

lat =  fin->lat
lon =  fin->lon
nlat = dimsizes(lat)
nlon = dimsizes(lon)
ntime = edind - stind +1
outtime = time(stind:edind)

outcal = TIME(stind:edind,:)
outcal!0 = "time"
outcal&time = outtime
outcal!1 = "cal"
copy_VarAtts (outtime,outcal)
delete_VarAtts (outcal, "units")
outcal@long_name = "calendar time"

;read in land fraction file already remapped onto the same grid
lfracfile = "/global/cfs/cdirs/m2637/ksa/gridmaps/ERAI_LSM_GDS4_SFC_S123_cmip6_256x512.nc"
flfrac = addfile(lfracfile, "r")
lfrac = flfrac->LSM_GDS4_SFC_S123

;read in theshold value file --------------------------------------------------------------
climdir = ("/pscratch/sd/k/ksa/simulation/FACETS/climdata/yday/" + igrid)

pctfile = (varname + "_day_" +  stats_type + "_" + ipct*100 + "th_" +  icase + "_" +  \
            orig_res +  "_" + sprinti("%0.4i", clim_styr) + "-" + \
            sprinti("%0.4i", clim_edyr) + "_" + igrid + ".nc") 

fpct = addfile((climdir + "/" + pctfile), "r")
day_pctile = fpct->$varname$ ; ipct percentile climatology

;put 1 to the days/gridpoints where the surface temperature gets higher than the threshold, and 0 elsewhere
iflag = where(invar .gt. conform(invar, day_pctile, (/1,2/)), 1, 0)
;
;apply land/sea flag; consider only land area (land fraction > 0.5)
iflag@_FillValue =  default_fillvalue("integer")
iflag = where(conform(invar, lfrac, (/1,2/)) .gt. 0.5, iflag, iflag@_FillValue) 
iflag@long_name = "temperature max flag (1 if it exceeds the ipct percentile threshold, 0 otherwise)"
iflag@units = "none"
copy_VarCoords(invar, iflag) ;copy coordinates

; quick check
; iplot = iflag(0,:,:)
; istat = stat_dispersion(iflag , dopt )

;; find heatwave days over the target domain
; if(tgtdomain .eq. "CONUS") then
;     tgtwest = 360 - 125   ;        
;     tgteast = 360 - 65 ;
;     tgtnorth = 60
;     tgtsouth = 30
;     tgtlat = lat({tgtsouth:tgtnorth})
;     tgtlon = lon({tgtwest:tgteast})

; end if

;reshape to collapse two do loops to one to speed up
npts = nlat*nlon
itemp = reshape(iflag, (/ntime, npts/))
ihwmask = itemp
ihwmask(:,:) = 0
;now only the heatwave events get values of one, all others get zero


; the whole do loops take about 20 seconds for 3-months season
do ipt = 0, npts-1
    isample = itemp(:,ipt)
    isum0 = sum(isample)

    if(ismissing(isum0)) .OR. (isum0 .lt. nhwday) then
        ; no heatwave on this grid box
        continue
    end if

    do it = 0, ntime-1
        isum1 = 0
        isum2 = 0
        isum3 = 0
        ;check if this day (it) is a part of three consecutive above-threhold days
        ;if any of these sums is equal to 3, then this day is a part of a heatwave event
        if(it .gt. 1) then
            isum1 = sum(isample(it-2:it))
        end if
        if(it .gt. 0) .AND. (it .lt. ntime-1) then
            isum2 = sum(isample(it-1:it+1))
        end if
        if(it .lt. ntime-2) then
            isum3 = sum(isample(it:it+2))
        end if

        if (isum1 .ge. nhwday) .OR. (isum2 .ge. nhwday) .OR. (isum3 .ge. nhwday) then
            ihwmask(it,ipt) = 1
        end if
    end do
end do

hwmask = reshape(ihwmask, (/ntime, nlat,nlon/))

copy_VarCoords(invar, hwmask) ;copy coordinates
hwmask@long_name = "Heatwave mask (0 not a part of a heatwave event, 1 part of a heatwave event)"
hwmask@units = "none"
hwmask = where(conform(hwmask, lfrac, (/1,2/)) .gt. 0.5, hwmask, hwmask@_FillValue) 

;also get the magnitude of the difference
idiff = where(hwmask .gt. 0, invar - conform(invar, day_pctile, (/1,2/)), invar@_FillValue)
idiff@long_name = "temperature max difference (actual - threshold)"
idiff@units = "K"
copy_VarCoords(invar, idiff) ;copy coordinates
idiff = where(conform(idiff, lfrac, (/1,2/)) .gt. 0.5, idiff, idiff@_FillValue) 


;write output

;===================================================================  
outdir = indir
outmonths = ( sprinti("%0.2i", stmonth) + "-" +  sprinti("%0.2i", edmonth))
outfile = ("HWmask_"  + ipct*100 + "pct_" + icase  + "_" + orig_res +  "_" + iyear + \
            "_" + outmonths + "_" + igrid + ".nc") 
         
         
print("writing " + outdir + "/" +  outfile + "...")
system("/bin/rm -f " + outdir + "/" + outfile)    ; remove if exists
;setfileoption("nc","Format","Classic" )

fout  = addfile (outdir + "/" +  outfile, "c")  ; open output file

; explicitly declare file definition mode. Improve efficiency.
;===================================================================
setfileoption(fout,"DefineMode",True)

; create global attributes of the file
;===================================================================
fAtt               = True            ; assign file attributes
fAtt@title         = ("daily W vector for " + iyear + "_" +  outmonths + \
                      ", " + plev + " hPa level" )  
fAtt@reference = "Barriopedro, D., García-Herrera, R., Ordóñez, C., Miralles, D. G., & Salcedo-Sanz, S. (2023). Heat Waves: Physical Understanding and Scientific Challenges. Reviews of Geophysics, 61(2), e2022RG000780. https://doi.org/10.1029/2022RG000780" 
fAtt@hw_definition = "HWs are defined locally as periods of at least three consecutive days with TX above the local ipct annual percentile of the reference period"
fAtt@Conventions   = "None"   
fAtt@creation_date = systemfunc ("date")        
fAtt@script   = "diag_heatwave.ncl"   

fileattdef( fout, fAtt )            ; copy file attributes   

;===================================================================
; predefine the coordinate variables and their dimensionality
; Note: to get an UNLIMITED record dimension, we set the dimensionality
; to -1 (or the actual size) and set the dimension name to True.
;===================================================================
dimNames = (/"time","lat", "lon","cal"/)  
dimSizes = (/-1, nlat,  nlon , 6 /) 
dimUnlim = (/True, False, False, False/)   
filedimdef(fout,dimNames,dimSizes,dimUnlim)

;===================================================================
; predefine the the dimensionality of the variables to be written out
filevardef(fout, "lat"  ,typeof(lat),getvardims(lat))                          
filevardef(fout, "lon" ,typeof(lon),getvardims(lon))
filevardef(fout, "time" ,typeof(outtime),getvardims(outtime))
filevardef(fout, "calendar" ,typeof(outcal),getvardims(outcal))
filevardef(fout, "HWmask"   ,typeof(hwmask)  ,getvardims(hwmask))    
filevardef(fout, "THmask"   ,typeof(iflag)  ,getvardims(iflag))    
filevardef(fout, "HWmax_diff"   ,typeof(idiff)  ,getvardims(idiff))    

;===================================================================
; Copy attributes associated with each variable to the file
; All attributes associated with each variable will be copied.
;====================================================================
filevarattdef(fout,"lat"  ,lat)                   ; copy lat attributes
filevarattdef(fout,"lon"  ,lon)                   ; copy lon attributes
filevarattdef(fout,"time"  ,outtime)
filevarattdef(fout,"calendar"  ,outcal)
filevarattdef(fout,"HWmask"   ,hwmask)    
filevarattdef(fout,"THmask"   ,iflag)    
filevarattdef(fout,"HWmax_diff"   ,idiff)    

; explicitly exit file definition mode. **NOT REQUIRED**
;===================================================================
setfileoption(fout,"DefineMode",False)

;===================================================================
; output only the data values since the dimensionality and such have
; been predefined. The "(/", "/)" syntax tells NCL to only output the
; data values to the predefined locations on the file.
;====================================================================
fout->lat    = (/lat/)
fout->lon    = (/lon/) 
fout->time   = (/outtime/) 
fout->calendar   = (/outcal/) 
fout->HWmask    = (/hwmask/)
fout->THmask    = (/iflag/)
fout->HWmax_diff    = (/idiff/)
