;regrid mean/climatology files created by calc_clim.ncl

load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/cd_inv_string.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/esmf/ESMF_regridding.ncl"
;load "/glade/u/home/ksa/NCL/KSA_functions.ncl"  ;NCAR
load "/global/common/software/m1867/NCL/ksa/KSA_functions.ncl"  ;NERSC
load "/global/u1/k/ksa/NCL/ncl_DCA/mynclfunc_FACETS.ncl" 

begin 
    ;;;;; specify the input and output directories ;;;;;
    indir_root = "/pscratch/sd/k/ksa/simulation/FACETS"
    remapdir = "/global/cfs/cdirs/m2637/ksa/gridmaps"
    outdir = "/global/cfs/cdirs/m2637/ksa/climdata/yday"
end


icase = "regcm4"
varname = "uv" ; "tas" ;"zg", "uv" -> ua and va must be done together for wrf and regcm4

plev = 200; ; 200 ; hPa, -1 for surface and integrated 2D variables
stats_type = "avg" ; "max","min","sum"; see NCL function calculate_daily_values
outres = "cmip6_256x512" 
;the cmip6_256x512 grid and its SCRIP format file are created by Charlie Zender, the lead developer of NCO
;and were made available on the NERSC system
;his contact information is listed in the NCO documentation https://nco.sourceforge.net/nco.html

;base_period = "day"
base_period = "JJA" 
styr=1980
;edyr=1993 ; for test
edyr=2010

;running-mean clim/base state, work on one year
;base_period = "runavg40" 
;iyear = 2008

;--------------------------------------------------------------------
fAtt               = True            ; define output file attributes
isxy = False
g = 9.81; 
latlonfile =(remapdir + "/cmip6_256x512_latlon.nc")
r2d = get_r2d("float")
d2r = get_d2r("float")

if(icase .eq. "ERAI") then ;ERAI native grid
    indir = (indir_root + "/" + icase + "/6hr2day")
    inres = "ERAI_g4"
    namres = inres
    nlat_in = 256
    nlon_in = 512
    latname_in = "g4_lat_1"
    lonname_in = "g4_lon_2"
    infile_prefix = "ei.oper.an.pl.regn128"
end if

if(icase .eq. "wrf") then
    inres = "wrf_nam-22"
    namres = "NAM-22"
    nlat_in = 281
    nlon_in = 297
    latname_in = "lat"
    lonname_in = "lon"
    isxy = True

end if

if(icase .eq. "dca01") .or. (icase .eq. "dca02") then 
    ;u and v already rotated in the script process_wrf_6hr2day.ncl
    ;inres = "wrf_nam-22"
    ;nlat_in = 281
    ;nlon_in = 297
   ;namres = "NAM-22"

    inres = "wrf_NAM-22_raw"
    nlat_in = 301
    nlon_in = 317

    namres = "NAM-22_raw"

    latname_in = "lat"
    lonname_in = "lon"
end if


if(icase .eq. "regcm4") then
    inres = "regcm4_nam-22"
    namres = "NAM-22"
    nlat_in = 278
    nlon_in = 334
    latname_in = "lat"
    lonname_in = "lon"
    isxy = True

end if

if(icase .eq. "cammpas") then
    inres = "mp137218a"
    namres = "NAM-22"
    nlat_in = 137218 ;=ncol
    nlon_in = 1      ;=missing dimension in the unstructured mesh
    latname_in = "ncol"
    lonname_in = "dummy"
end if

;---------------- regrid information --------------------------------
Opt                = True
Opt@Debug          = True
Opt@PrintTimings   = False
Opt@DstGridType = "rectilinear"
remap_method  = "patch"
;mapfile=(remapdir + "/" + imodel + "_" + inres + "_to_" + outres + "_" + remap_method + ".nc")
mapfile=(remapdir + "/" + inres + "_to_" + outres + "_" + remap_method + ".nc")


;for stats check --------------------------------
dopt = True
dopt@PrintStat = True
 
 
;input file ------------------------------------
if(varname .eq. "uv") then
    invarname = ("ua" + plev)
    vvarname = ("va" + plev)
else
    if(plev .gt. 0) then
        invarname = (varname + plev)
    else
        invarname = varname
    end if
end if

indir = (indir_root + "/" + icase + "/day/clim")  ;for daily clim files as default

if(isStrSubset(base_period,"runavg")) then
    infile = (invarname  + "_day_" + stats_type +  "_" + base_period \
                    + "_" + icase + "_"  + namres +  "_"  + sprinti("%0.4i", iyear) + ".nc") 
    outdir = (indir + "/" + outres)
    ; Output file name
    filo = (invarname  + "_day_" + stats_type +  "_" + base_period \
            + "_" + icase + "_"  + namres +  "_"  + sprinti("%0.4i", iyear) \
            + "_" + outres + ".nc") 
end if

if(base_period .eq. "JJA") then
    indir = (indir_root + "/climdata/yseas")
    infile = (invarname  + "_yseas_" + stats_type +  "_" + icase + "_" +  namres \
                    + "_" + sprinti("%0.4i", styr) + "-" + sprinti("%0.4i", edyr) + "_" \
                    + base_period +  ".nc")    
            
    outdir = (indir + "/" + outres)
    ; Output file name
    filo = (invarname  + "_yseas_" + stats_type +  "_" + icase + "_" +  namres \
                    + "_" + sprinti("%0.4i", styr) + "-" + sprinti("%0.4i", edyr) + "_" \
                    + base_period + "_" + outres + ".nc")   
                    
end if


fin    = addfile ((indir + "/" + infile), "r")   
;***********************************************************
; Read time and create yyyyddd  calendar array                
;***********************************************************
invar = fin->$invarname$

var_dimNames = getvardimnames(invar)
var_dimSizes = getvardimsizes(invar)
ndims = dimsizes(var_dimSizes)

; Check for "time" in var_dimNames array
found_time = False
do i = 0, ndims - 1
    if(var_dimNames(i) .eq. "time") then
        found_time = True
        print("Found time dimension in variable " + invarname + " with size " + var_dimSizes(i))
        break
    end if
end do


if(found_time) then
    tdim = str_match_ind(var_dimNames,"time")
    nt = var_dimSizes(tdim)
    if(nt .lt.2) then
        print("removing time dimension with size " + nt +  " from the variable " + invarname)
        invar = rm_single_dims(invar)
        nt = 0
        found_time = False
    else
        time    = fin->time
        nt = dimsizes(time)

    end if
    
end if
 

;***********************************************************
;rotate u and v winds to earth-relative
;***********************************************************
if(varname .eq. "uv") then ;this varname is only for wrf and regcm4
    ;read V wind file as well
    if(base_period .eq. "day") then
       vfile = (vvarname + "_day_" +  stats_type + "_clim_" +  icase + "_" +  \
                    namres +  "_" + sprinti("%0.4i", styr) + "-" + \
                    sprinti("%0.4i", edyr) + ".nc")    
    
    end if
    if(isStrSubset(base_period,"runavg")) then
        vfile = (vvarname  + "_day_" + stats_type +  "_" + base_period \
                        + "_" + icase + "_"  + namres +  "_"  + sprinti("%0.4i", iyear) + ".nc") 
    
    end if
    if(base_period .eq. "JJA") then
        vfile = (vvarname  + "_yseas_" + stats_type +  "_" + icase + "_" +  namres \
                        + "_" + sprinti("%0.4i", styr) + "-" + sprinti("%0.4i", edyr) + "_" \
                        + base_period +  ".nc")    
    end if
                    
    fvin = addfile ((indir + "/" + vfile), "r")   
    vvar = fvin->$vvarname$
    printVarSummary(vvar)
    lon2d = fin->lon
    lat2d = fin->lat
        
    if(icase .eq. "wrf") then
        print("rotating the u and v winds in Lambert Conformal projection grid to earth coordinate")    
        ;the following info from the NAM-22 raw model output header
        map_projection = 1 ;Lambert Conformal
        true_lat1 = 35.0
        true_lat2 = 60.0
        radians_per_degree =  get_d2r("float" )
        cen_lon = -97.0
        cone = 1.
        ;the following calculation of "cone" copied from 
        ;ncl_ncarg-6.4.0/ni/src/examples/gsun/WRFUserARW.ncl
        if( map_projection .eq. 1) then    ; Lambert Conformal mapping
            if( (fabs(true_lat1 - true_lat2) .gt. 0.1) .and.  \
               (fabs(true_lat2 - 90. )      .gt. 0.1)       ) then
               cone = log(cos(true_lat1*radians_per_degree)) \ 
                     -log(cos(true_lat2*radians_per_degree)) 
               cone = cone/( log(tan(( 45. -fabs(true_lat1/2.))*radians_per_degree)) - \ 
                             log(tan((45. -fabs(true_lat2/2.))*radians_per_degree)) ) 
            else
               cone = sin(fabs(true_lat1)*radians_per_degree)
            end if
        end if
     
         uvmet = wrf_uvmet(invar,vvar,lat2d,lon2d,cen_lon,cone)
         if(ndims .eq. 3) then
            invar =  (/uvmet(0,:,:,:)/)
            vvar =  (/uvmet(1,:,:,:)/)
         else
            invar =  (/uvmet(0,:,:)/)
            vvar =  (/uvmet(1,:,:)/)
         end if
    
         delete([/lon2d,lat2d,uvmet/])
    
    end if
    
    if(icase .eq. "regcm4") then
        clat = 46.0  ;central latitude of model domain (deg)
        clon = 263.0-360.0 ;central longitude of model domain (deg), west is negative
        print("rotating the u and v winds in rotated Mercator projection grid to earth coordinate")
        uvrot = regcm4_uvmet(invar,vvar,lat2d,lon2d,clat,clon,"rotated_mercator")

        invar := uvrot[0]
        vvar := uvrot[1]

        delete(uvrot)
    end if
    
end if

;***********************************************************
;regrid
;***********************************************************
if(icase .eq. "cammpas") then
    invar_remap  = ESMF_regrid_with_weights(rm_single_dims(invar),mapfile,Opt)
else
    invar_remap  = ESMF_regrid_with_weights(invar,mapfile,Opt)
end if

delete([/invar/])

if(varname .eq. "uv") then
    vvar_remap  = ESMF_regrid_with_weights(vvar,mapfile,Opt)
    delete([/vvar/])

end if


lat = invar_remap&lat
lon = invar_remap&lon
nlat = dimsizes(lat)
nlon = dimsizes(lon)
    
    
if(found_time) then
    remapdimNames = (/"time","lat", "lon"/)  
    remapdimSizes = (/-1,  nlat,  nlon/) 
    remapdimUnlim = (/True, False, False/) 
else
    remapdimNames = (/"lat", "lon"/)  
    remapdimSizes = (/nlat,  nlon/) 
    remapdimUnlim = (/False, False/)      
end if

print("writing " +  outdir + "/" + filo + "...")
filo = ("test_" + filo)  
system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
fout  = addfile (outdir +  "/" + filo, "c")  ; open output file
; explicitly declare file definition mode. Improve efficiency.
;===================================================================
setfileoption(fout,"DefineMode",True)

; create global attributes of the file
;===================================================================
;fAtt@pressure_level = fin@pressure_level
fAtt@script = "regrid_clim.ncl"
if(isStrSubset(base_period,"runavg")) then
    fAtt@missing_data = fin@missing_data
    fAtt@runmean = fin@runmean
    fAtt@variable = fin@variable
end if

fileattdef( fout, fAtt )            ; copy file attributes   

filedimdef(fout,remapdimNames,remapdimSizes,remapdimUnlim)  ; define dimensions in the file 
;===================================================================
; predefine the the dimensionality of the variables to be written out
filevardef(fout, "lat"  ,typeof(lat),getvardims(lat))                          
filevardef(fout, "lon"  ,typeof(lon),getvardims(lon)) 
filevardef(fout, invarname  ,typeof(invar_remap),getvardims(invar_remap))     
if(found_time) then
    filevardef(fout, "time"  ,typeof(time),getvardims(time))                          
end if                     

;===================================================================
; Copy attributes associated with each variable to the file
; All attributes associated with each variable will be copied.
;====================================================================
filevarattdef(fout,"lat" ,lat)         ; copy lat attributes
filevarattdef(fout,"lon" ,lon)         ; copy lon attributes
filevarattdef(fout,invarname ,invar_remap)                   
if(found_time) then
    filevarattdef(fout,"time" ,time)         ; copy lat attributes
end if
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
fout->$invarname$  = (/invar_remap/) 
if(found_time) then
     fout->time   = (/time/)
end if

delete(invar_remap)
delete(fout)

if(varname .eq. "uv") then ;also writes v velocity 
    ; Output file name
    if(isStrSubset(base_period,"runavg")) then
        filo = (vvarname  + "_day_" + stats_type +  "_" + base_period \
                + "_" + icase + "_"  + namres +  "_"  + sprinti("%0.4i", iyear) \
                + "_" + outres + ".nc") 
    else
        filo = (vvarname  + "_yseas_" + stats_type +  "_" + icase + "_" +  namres \
                    + "_" + sprinti("%0.4i", styr) + "-" + sprinti("%0.4i", edyr) + "_" \
                    + base_period + "_" + outres + ".nc") 
    end if

    
    print("writing " +  outdir  + "/" +  filo + "...")
               
    system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
    fout  = addfile (outdir +  "/test_" + filo, "c")  ; open output file
    ; explicitly declare file definition mode. Improve efficiency.
    ;===================================================================
    setfileoption(fout,"DefineMode",True)
    
    ; create global attributes of the file
    ;===================================================================
    if(isStrSubset(base_period,"runavg")) then
        fAtt@variable = fin@variable
    end if
    
    fileattdef( fout, fAtt )            ; copy file attributes   
    
    filedimdef(fout,remapdimNames,remapdimSizes,remapdimUnlim)  ; define dimensions in the file 
    ;===================================================================
    ; predefine the the dimensionality of the variables to be written out
    if(found_time) then
        filevardef(fout, "time"  ,typeof(time),getvardims(time))
    end if                          
    filevardef(fout, "lat"  ,typeof(lat),getvardims(lat))                          
    filevardef(fout, "lon"  ,typeof(lon),getvardims(lon)) 
    filevardef(fout, vvarname  ,typeof(vvar_remap),getvardims(vvar_remap))                          
    
    ;===================================================================
    ; Copy attributes associated with each variable to the file
    ; All attributes associated with each variable will be copied.
    ;====================================================================
    if(found_time) then
        filevarattdef(fout,"time" ,time)         ; copy lat attributes
    end if
    filevarattdef(fout,"lat" ,lat)         ; copy lat attributes
    filevarattdef(fout,"lon" ,lon)         ; copy lon attributes
    filevarattdef(fout,vvarname ,vvar_remap)                   
    
    ; explicitly exit file definition mode. **NOT REQUIRED**
    ;===================================================================
    setfileoption(fout,"DefineMode",False)
    
    ;===================================================================
    ; output only the data values since the dimensionality and such have
    ; been predefined. The "(/", "/)" syntax tells NCL to only output the
    ; data values to the predefined locations on the file.
    ;====================================================================
    if(found_time) then
        fout->time   = (/time/)
    end if
    fout->lat   = (/lat/)
    fout->lon   = (/lon/) 
    fout->$vvarname$  = (/vvar_remap/) 
    
    delete(vvar_remap)
    delete(fout)
    delete(fin)
end if
