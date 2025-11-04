load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/cd_inv_string.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/esmf/ESMF_regridding.ncl"
;load "/glade/u/home/ksa/NCL/KSA_functions.ncl"  ;NCAR
load "/global/common/software/m1867/NCL/ksa/KSA_functions.ncl"  ;NERSC

begin 
    ;;;;; specify the input and output directories ;;;;;
    nersc_host = getenv("NERSC_HOST")
    if(ismissing(nersc_host)) then
    
        remapdir = "/glade/work/ksa/FACETS/DCA/gridmaps" ;NCAR
        indir_root = "/glade/derecho/scratch/ksa/DCA/data"
        latlonfile = (remapdir + "/cmip6_256x512_latlon.nc")
        outdir = "/glade/work/ksa/FACETS/DCA/climdata"
        ;load "/glade/u/home/ksa/NCL/KSA_functions.ncl"
    
    else ;NERSC
        indir_root = "/pscratch/sd/k/ksa/simulation/FACETS"
        remapdir = "/global/cfs/cdirs/m2637/ksa/gridmaps"
        ;indir = ("/pscratch/sd/k/ksa/simulation/FACETS/" + icase + "/day" )
        ;outdir = "/global/cfs/cdirs/m2637/ksa/climdata"
        outdir = "/pscratch/sd/k/ksa/simulation/FACETS/climdata"
        ;load "/global/common/software/m1867/NCL/ksa/KSA_functions.ncl"
    
    end if
end


;base state: all-year, all-frequency time mean and spatialy smoothed, for a given season
;perturbed state; deviation from the base state for each month(?) or day(?) or seasonal mean(?)
; icase = "ERAI"
; varname="TAS_GDS4_SFC"

;icase = "regcm4"
;icase = "wrf"  ;wrf run from NA-CORDEX
icase = "cammpas"
varname = "tasmax" ; "tas" ;"zg200"

plev = -1 ;200 ; 200 ; hPa, -1 for surface and integrated 2D variables
plev_fname = "150-300" ;used only ERA-Interim

stats_type = "max" ; "max","min","sum"; see NCL function calculate_daily_values
; "avg" is assumed for Z, U, V

ipct = 0.95 ;percentile value

base_period = "day"

styr=1990
;edyr=1991 ; for test
edyr=2010

outres = "cmip6_256x512"


;--------------------------------------------------------------------
outvarname = "NA"
fAtt               = True            ; define output file attributes
isxy = False
g = 9.81; 
indir = (indir_root + "/" + icase + "/day")

if(icase .eq. "ERAI") then ;ERAI native grid
    indir = (indir_root + "/" + icase + "/6hr2day")
    inres = "ERAI_g4"
    namres = inres
    nlat_in = 256
    nlon_in = 512
    latname_in = "g4_lat_1"
    lonname_in = "g4_lon_2"
    infile_prefix = "ei.oper.an.pl.regn128"
    
    if(varname .eq. "Z_GDS4_ISBL") then
        outvarname = ("zg" + plev) ; change to geopotential height
    end if
    if(varname .eq. "U_GDS4_ISBL") then
        outvarname = ("ua"+ plev)
    end if
    if(varname .eq. "V_GDS4_ISBL") then
        outvarname = ("va"+ plev)
    end if
    if(varname .eq. "TAS_GDS4_SFC") then
        if(stats_type .eq. "avg") then
            outvarname = "tas"
        end if
        if(stats_type .eq. "max") then
            outvarname = "tasmax"
        end if
        infile_prefix = "ei.oper.an.sfc.regn128"
        plev  = -1
    end if

end if

if(icase .eq. "wrf") then
    inres = "wrf_nam-22"
    namres = "NAM-22"
    nlat_in = 281
    nlon_in = 297
    latname_in = "lat"
    lonname_in = "lon"
    outvarname = varname
    if(varname .eq. "tas") .or. (varname .eq. "pr") .or. (varname .eq. "tasmax") then
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p1_UA-WRF_v3.5.1")
    else
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p1_NCAR-WRF_v3.5.1")
    end if
    
    isxy = True

end if

if(isStrSubset(icase,"dca")) then
    inres = "wrf_nam-22"
    namres = "NAM-22"
    nlat_in = 281
    nlon_in = 297
    latname_in = "lat"
    lonname_in = "lon"
    outvarname = varname
    indir = "/pscratch/sd/k/ksa/simulation/WRF/WACCEM/DCA/proc/cat"
    isxy = True

    if(icase .eq. "dca01") then
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p1_PNNL-WRF_v4.6.1")
    else
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p2_PNNL-WRF_v4.6.1")
    end if

end if


if(icase .eq. "regcm4") then
    inres = "regcm4_nam-22"
    namres = "NAM-22"
    nlat_in = 278
    nlon_in = 334
    latname_in = "lat"
    lonname_in = "lon"
    outvarname = varname
    infile_prefix =(namres + "_ECMWF-ERAINT_evaluation_r1i1p1_ISU-RegCM4_v4.4-rc8") 
    isxy = True

end if

if(icase .eq. "cammpas") then
    inres = "mp137218a"
    namres = "NAM-22"
    nlat_in = 137218 ;=ncol
    nlon_in = 1      ;=missing dimension in the unstructured mesh
    latname_in = "ncol"
    lonname_in = "dummy"
    outvarname = varname
    infile_prefix =(inres + "_ERAINT_evaluation_r1i1p1_PNNL_CAMMPAS_day") 
    indir = (indir_root + "/mp137218a_prod05_FA54/day")
end if

if(outvarname .eq. "NA") then
    print("specify output variable name")
    exit()
end if

;--------------------------------------------------------------------

if(isStrSubset(base_period,"runavg")) then
    outdir = (indir_root + "/" + icase + "/day/clim" )
    itemp = str_split(base_period,"runavg")
    nave = toint(itemp)
    delete(itemp)
end if
if(isStrSubset(base_period,"day")) then
    outdir = (outdir + "/yday" )
end if
if(base_period .eq. "JJA") then
    outdir = (outdir + "/yseas" )
end if

;for stats check --------------------------------
dopt = True
dopt@PrintStat = True

;input files (assuming dayily mean values) --------------------------------
year = ispan(styr,edyr,1)
nyr = dimsizes(year)
files = new(nyr,string)

if(icase .eq. "ERAI") then 

    do iy = 0, nyr-1
        iyear = year(iy)
        if(plev .lt. 0) then
                files(iy) = (indir + "/" + infile_prefix + "_" + varname + "_day_"  \
                     +  stats_type + "_" + inres + "_" + iyear + ".nc")
    
        else
            files(iy) = (indir + "/" + infile_prefix + "_" + varname + "_" + plev_fname \
                         + "hPa_day_" + inres + "_" + iyear + ".nc")
        end if
    end do

end if

if(isxy) then ;wrf and regcm4
    do iy = 0, nyr-1
        iyear = year(iy)
        if(isStrSubset(icase,"dca")) then
            time_str = (iyear + "0301-" + iyear + "1130")
        else
            time_str = (iyear + "0101-" + iyear + "1231")
        end if

        files(iy) = (indir + "/" + varname + "_" + infile_prefix + "_" +  \
                         "day_" + time_str + ".nc")
    end do

end if

if(icase .eq. "cammpas") then 
    do iy = 0, nyr-1
        iyear = year(iy)
        files(iy) = (indir + "/" + varname + "_" + infile_prefix +  "_" + \
                          iyear + ".nc")
    end do

end if


fin    = addfiles (files, "r")   
;***********************************************************
; Read time and create yyyyddd  calendar array                
;***********************************************************
time    = fin[:]->time                          ; time:units = "hours since 1-1-1 00:00:0.0"                               
TIME    = cd_calendar(time, 0)          ; type float 
calyear    = toint( TIME(:,0) )
calmonth   = toint( TIME(:,1) )
calday     = toint( TIME(:,2) ) 
ddd     = day_of_year(calyear, calmonth, calday) 
yyyyddd = calyear*1000 + ddd               
yyyyddd_str = tostring(yyyyddd)

nt = dimsizes(time)

; input coordinates and pressure level ------------------------------------
if(icase .eq. "ERAI") then
    if(plev .gt. 0 ) then
        plevs = fin[0]->lv_ISBL0  
        ipind = closest_val(plev,plevs)  
        invar = fin[:]->$varname$(:,ipind,:,:)
    else
        invar = fin[:]->$varname$
    end if
    
    lat_in = fin[0]->$latname_in$ 
    lon_in = fin[0]->$lonname_in$
    
    if(isStrSubset(outvarname, "zg")) then
        print("Changing Z to zg in ERA-Interim data")
        invar = invar/g
        invar@long_name = "geopotential height"
        invar@units = "m"
    end if    

end if

if(isxy) then
    x = fin[0]->x
    y = fin[0]->y
    lat_in = fin[0]->$latname_in$ 
    lon_in = fin[0]->$lonname_in$
    invar = fin[:]->$varname$

end if

if(icase .eq. "cammpas") then
    ;dummy, for older post-processing script
    ;sampledir = (indir_root + "/" + inres + "_prod05_FA54/climo")
    ;samplefile = "mp137218a_prod05_FA54_01_1990-2010_climo.nc"
    ;fg = addfile ((sampledir + "/" + samplefile), "r")   
    ;lat_in = fg->lat
    ;lon_in = fg->lon
    lat_in = fin[0]->lat 
    lon_in = (/1.0/)
    lon_in!0 = "dummy"
    lon_in@long_name = "dummy coordinate variable for CAM-MPAS unstructured grid"
    ncol = dimsizes(lat_in)
    ;delete(fg)
    invar = fin[:]->$varname$

    itemp = conform_dims((/nt,ncol,1/),invar,(/0,1/))
    copy_VarAtts(invar,itemp)
    itemp!0 = invar!0
    itemp!1 = invar!1
    itemp!2 = "dummy"
    delete(invar)
    invar = itemp
    delete(itemp)
    invar&time = time
    
    yyyyddd@calendar = time@calendar 
end if

;***********************************************************
; load and calculate climatology  
;***********************************************************

printVarSummary(invar)

if(base_period .eq. "day") then
    ;istat = stat_dispersion(invar , dopt )
    sorted_x = dim_pqsort_n(invar, 2, 0) ; return the indices after sorting in increasing order along the dimension 
    N = dimsizes(invar&time) ; Get the size of the sorted dimension
    index_pct = round(ipct * N, 3)  ;get the 95th index

    day_clim_pct = invar(index_pct,:,:)
    day_clim_pct@long_name = (ipct*100 + "th percentile of daily " + stats_type + " values")
    ;istat = stat_dispersion(day_clim_pct , dopt )
end if


fAtt@script   = "calc_pctileclim_.ncl"
fAtt@Conventions   = "None"   
fAtt@creation_date = systemfunc ("date") 
    
;save on the original grid ---------------------
climdimNames = (/latname_in, lonname_in/)  
climdimSizes = (/nlat_in,  nlon_in/) 
climdimUnlim = (/False, False/) 

; Output file name
filo = (outvarname + "_day_" +  stats_type + "_" + ipct*100 + "th_" +  icase + "_" +  \
            namres +  "_" + sprinti("%0.4i", styr) + "-" + \
            sprinti("%0.4i", edyr) + ".nc")    
        
if(isxy) then
    delete(climdimNames)
    climdimNames = (/"y", "x"/)  
end if

print("writing " +  outdir + "/" +   filo + "...")
            
system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
fout  = addfile (outdir + "/" + filo, "c")  ; open output file
; explicitly declare file definition mode. Improve efficiency.
;===================================================================
setfileoption(fout,"DefineMode",True)

; create global attributes of the file
;===================================================================
if(plev .gt. 0) then   
    fAtt@pressure_level = (plev + "hPa")
end if
fileattdef( fout, fAtt )            ; copy file attributes   

filedimdef(fout,climdimNames,climdimSizes,climdimUnlim)  ; define dimensions in the file 
;===================================================================
; predefine the the dimensionality of the variables to be written out                                                 
filevardef(fout, latname_in  ,typeof(lat_in),getvardims(lat_in))                          
filevardef(fout, lonname_in  ,typeof(lon_in),getvardims(lon_in)) 

if(isxy) then
    filevardef(fout, "x"  ,typeof(x),getvardims(x)) 
    filevardef(fout, "y"  ,typeof(y),getvardims(y)) 
end if
;add daily climatologies
filevardef(fout, outvarname ,typeof(day_clim_pct),getvardims(day_clim_pct))       

;===================================================================
; Copy attributes associated with each variable to the file
; All attributes associated with each variable will be copied.
;====================================================================   
filevarattdef(fout,latname_in ,lat_in)         ; copy lat attributes
filevarattdef(fout,lonname_in ,lon_in)         ; copy lon attributes
filevarattdef(fout,outvarname ,day_clim_pct)         ; copy lon attributes

if(isxy) then
    filevarattdef(fout, "x"  ,x) 
    filevarattdef(fout, "y"  ,y) 
end if

; explicitly exit file definition mode. **NOT REQUIRED**
;===================================================================
setfileoption(fout,"DefineMode",False)

;===================================================================
; output only the data values since the dimensionality and such have
; been predefined. The "(/", "/)" syntax tells NCL to only output the
; data values to the predefined locations on the file.
;====================================================================
fout->$latname_in$   = (/lat_in/)
fout->$lonname_in$   = (/lon_in/) 
fout->$outvarname$  = (/day_clim_pct/)     

if(isxy) then
    fout->x   = (/x/)
    fout->y   = (/y/)
end if

delete(fout)

; Also regrid to a common grid
;---------------- regrid information --------------------------------
Opt                = True
Opt@Debug          = True
Opt@PrintTimings   = False
Opt@DstGridType = "rectilinear"
remap_method  = "patch"
mapfile=(remapdir + "/" + inres + "_to_" + outres + "_" + remap_method + ".nc")

if(icase .eq. "cammpas") then
    day_clim_pct_remap  = ESMF_regrid_with_weights(rm_single_dims(day_clim_pct),mapfile,Opt)
else
    day_clim_pct_remap  = ESMF_regrid_with_weights(day_clim_pct,mapfile,Opt)
end if


lat = day_clim_pct_remap&lat
lon = day_clim_pct_remap&lon
nlat = dimsizes(lat)
nlon = dimsizes(lon)
    
remapdimNames = (/"lat", "lon"/)  
remapdimSizes = (/nlat,  nlon/) 
remapdimUnlim = (/False, False/)    

outdir = (outdir + "/" + outres )

; Output file name
filo = (outvarname + "_day_" +  stats_type + "_" + ipct*100 + "th_" +  icase + "_" +  \
            namres +  "_" + sprinti("%0.4i", styr) + "-" + \
            sprinti("%0.4i", edyr) + "_" + outres + ".nc")  


print("writing " +  outdir + "/" +   filo + "...")
            
system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
fout  = addfile (outdir + "/" + filo, "c")  ; open output file
; explicitly declare file definition mode. Improve efficiency.
;===================================================================
setfileoption(fout,"DefineMode",True)

; create global attributes of the file
;===================================================================
fileattdef( fout, fAtt )            ; copy file attributes   

filedimdef(fout,remapdimNames,remapdimSizes,remapdimUnlim)  ; define dimensions in the file
;===================================================================
; predefine the the dimensionality of the variables to be written out                                                 
filevardef(fout, "lat"  ,typeof(lat),getvardims(lat))                          
filevardef(fout, "lon"  ,typeof(lon),getvardims(lon)) 

;add percentile variable
filevardef(fout, outvarname ,typeof(day_clim_pct_remap),getvardims(day_clim_pct_remap))       

;===================================================================
; Copy attributes associated with each variable to the file
; All attributes associated with each variable will be copied.
;====================================================================   
filevarattdef(fout,"lat" ,lat)         ; copy lat attributes
filevarattdef(fout,"lon" ,lon)         ; copy lon attributes
filevarattdef(fout,outvarname ,day_clim_pct_remap)         ; copy lon attributes

; explicitly exit file definition mode. **NOT REQUIRED**
;===================================================================
setfileoption(fout,"DefineMode",False)

;===================================================================
; output only the data values since the dimensionality and such have
; been predefined. The "(/", "/)" syntax tells NCL to only output the
; data values to the predefined locations on the file.
;====================================================================
fout->lat   = (/lat/)
fout->lon   = (/lon/)
fout->$outvarname$   = (/day_clim_pct_remap/)

delete(fout)
