load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/cd_inv_string.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/esmf/ESMF_regridding.ncl"
load "/global/common/software/m1867/NCL/ksa/KSA_functions.ncl"
;load "/glade/u/home/ksa/NCL/KSA_functions.ncl"  ;NCAR
load "/global/common/software/m1867/NCL/ksa/KSA_functions.ncl"  ;NERSC

begin 
    ;;;;; specify the input and output directories ;;;;;
    nersc_host = getenv("NERSC_HOST")
    if(ismissing(nersc_host)) then
        remapdir = "/glade/work/ksa/FACETS/DCA/gridmaps" ;NCAR
        indir_root = "/glade/derecho/scratch/ksa/DCA/data"
        latlonfile = (remapdir + "/cmip6_256x512_latlon.nc")
        outdir = "/glade/work/ksa/FACETS/DCA/climdata/yday"
    else ;NERSC
        indir_root = "/pscratch/sd/k/ksa/simulation/FACETS"
        remapdir = "/global/cfs/cdirs/m2637/ksa/gridmaps"
    end if
end


;icase = "ERAI"
;varname = "TAS_GDS4_SFC" ;"Z_GDS4_ISBL" ;"V_GDS4_ISBL"   ;"TAS_GDS4_SFC" ;"V_GDS4_ISBL"   ;"U_GDS4_ISBL", etc., for ERAI
;varname = "Z_GDS4_ISBL"

;icase="wrf"
;icase = "regcm4"
;varname = "zg"  ;"uv"  ;"uv" -> ua and va must be done together for NACORDEX wrf and regcm4 for rotation

; icase = "cammpas"
; varname = "tas"  

icase="dca01"
varname = "zg"

plev = 200 ; hPa, -1 for single-level variables

outres = "cmip6_256x512"
avg_period = "day"
stats_type = "avg" ;"avg", "max","min","sum"; see NCL function calculate_daily_values
; "avg" is assumed for Z, U, V
styr=2010
edyr=2010
;edyr=1982 ;for test

;base states ---------------
use_sm_bdy = False ;use smoothed boundary climatology for regional models remapped to the global grid

;type #1: simple daily climatoogy, "None" to regrid full/original value, not anomalies
; base_period = "day"  
; clim_styr=1980
; clim_edyr=2010

;#type#2 seasonal mean, for the 2010 case
base_period = "JJA"
clim_styr=2010
clim_edyr=2010

;#3: running-mean base state
; base_period = "runavg40" ;40-day running mean -> default
; clim_styr=-1
; clim_edyr=-1

;#4 not climate anomaly
; base_period = "None"
; clim_styr=default_fillvalue("integer")
; clim_edyr=default_fillvalue("integer")


plev_fname = "150-300" ;for ERAI

;time filter 
ihp = 2 ; band-pass filter index: -1 = no filter, 0: low-pass, 1: high-pass, 2: band-pass
lperiod = 90.0  ;low frequency cutoff (days)
hperiod = 25.0  ;high frequency cutoff (days)

; --------------------- variable names and directory paths ---------------
outvarname = "NA"
if(plev .gt. 0) then
    invarname = (varname + plev)
else
    invarname = varname
end if

isxy = False
g = 9.81; 
r2d = get_r2d("float")
d2r = get_d2r("float")
indir = (indir_root + "/" + icase + "/day" )
outdir = (indir_root + "/" + icase + "/day/" +  outres)

if(icase .eq. "ERAI") then ;ERAI native grid
    indir = "/pscratch/sd/k/ksa/Obs/ERAI/6hr2day"
    ;outdir = ("/global/cfs/cdirs/m2637/ksa/ERAI/day/" + outres)
    infile_prefix = "ei.oper.an.pl.regn128"
    invarname  = varname
    inres = "ERAI_g4"
    namres = inres
    ;lat and lon dimension sizes
    nlat_in = 256
    nlon_in = 512
    latname_in = "g4_lat_1"
    lonname_in = "g4_lon_2"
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
    namres = "NAM-22"
    inres = "wrf_nam-22"
    nlat_in = 281
    nlon_in = 297
    latname_in = "lat"
    lonname_in = "lon"
    outvarname = invarname
    
    if(varname .eq. "tas") .or. (varname .eq. "pr") .or. (varname .eq. "tasmax") then 
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p1_UA-WRF_v3.5.1")
    else
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p1_NCAR-WRF_v3.5.1")
    end if
    isxy = True
end if

if(icase .eq. "regcm4") then
    namres = "NAM-22"
    inres = "regcm4_nam-22"
    nlat_in = 278
    nlon_in = 334
    latname_in = "lat"
    lonname_in = "lon"
    outvarname = invarname
    infile_prefix =(namres + "_ECMWF-ERAINT_evaluation_r1i1p1_ISU-RegCM4_v4.4-rc8") 
    isxy = True
end if

if(isStrSubset(icase,"dca")) then
    ; inres = "wrf_nam-22"
    ; namres = "NAM-22"
    ; nlat_in = 281
    ; nlon_in = 297

    inres = "wrf_NAM-22_raw"
    namres = "NAM-22_raw"
    nlat_in = 301
    nlon_in = 317

    latname_in = "lat"
    lonname_in = "lon"
    outvarname = invarname
    indir = "/pscratch/sd/k/ksa/simulation/WRF/WACCEM/DCA/proc/cat"
    isxy = True

    if(icase .eq. "dca01") then
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p1_PNNL-WRF_v4.6.1")
    else
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p2_PNNL-WRF_v4.6.1")
    end if

end if

if(icase .eq. "cammpas") then
    inres = "mp137218a"
    runcase = "mp137218a_prod05_FA54"
    namres = "NAM-22"
    nlat_in = 137218 ;=ncol
    nlon_in = 1      ;=missing dimension in the unstructured mesh
    latname_in = "ncol"
    lonname_in = "dummy"
    outvarname = invarname
    infile_prefix =(inres + "_ERAINT_evaluation_r1i1p1_PNNL_CAMMPAS_day") 
    indir = (indir_root + "/mp137218a_prod05_FA54/day")
    outdir = (indir_root + "/mp137218a_prod05_FA54/day/" +  outres)
end if


if(isxy) .and. (varname .eq. "uv") then
    invarname = ("ua" + plev)
    vavarname = ("va" + plev)
    outvarname = invarname
end if


if(outvarname .eq. "NA") then
    print("specify output variable name")
    exit()
end if


;for stats check
dopt = True
dopt@PrintStat = True

;---------------- regrid information --------------------------------

 ;remapdir = "/glade/u/home/ksa/dca/mapping" ;NCAR
remapdir = "/global/cfs/cdirs/m2637/ksa/gridmaps" ;NERSC
Opt                = True
Opt@Debug          = True
Opt@PrintTimings   = False
Opt@DstGridType = "rectilinear"

remap_method  = "patch"
;mapfile=(remapdir + "/" + imodel + "_" + inres + "_to_" + outres + "_" + remap_method + ".nc")
mapfile=(remapdir + "/" + inres + "_to_" + outres + "_" + remap_method + ".nc")

;---------------- ohter derived parameters and information ------------------
clim_period = (sprinti("%0.4i", clim_styr) + "-" + sprinti("%0.4i", clim_edyr))


; input files (daily average) ---------------------------------------
;read the data on the original grid
year = ispan(styr,edyr,1)
nyr = dimsizes(year)

files = new(nyr,string)

if(icase .eq. "ERAI") then 

    do iy = 0, nyr-1
        iyear = year(iy)
        if(plev .lt. 0) then
                files(iy) = (indir + "/" + infile_prefix + "_" + invarname + "_day_"  \
                     +  stats_type + "_" + inres + "_" + iyear + ".nc")
    
        else
            files(iy) = (indir + "/" + infile_prefix + "_" + invarname + "_" + plev_fname \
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

        files(iy) = (indir + "/" + invarname + "_" + infile_prefix + "_" +  \
                         "day_" + time_str + ".nc")
    end do

end if

if(icase .eq. "cammpas") then 
    do iy = 0, nyr-1
        iyear = year(iy)
        files(iy) = (indir + "/" + invarname + "_" + infile_prefix + "_" + \
                          iyear + ".nc")
    end do

end if

fin    = addfiles (files, "r")   
;***********************************************************
; Read time and create required yyyyddd                    
;***********************************************************
time    = fin[:]->time                          ; time:units = "hours since 1-1-1 00:00:0.0"                               
TIME    = cd_calendar(time, 0)          ; type float 
calyear    = toint( TIME(:,0) )
calmonth   = toint( TIME(:,1) )
calday     = toint( TIME(:,2) ) 
ddd     = day_of_year(calyear, calmonth, calday) 
yyyyddd = calyear*1000 + ddd                                  ; needed for input
yyyyddd_str = tostring(yyyyddd)
nt = dimsizes(time)

;output file attribute
fAtt               = True            ; assign file attributes
;fAtt@source_file   = infile
fAtt@Conventions   = "None"   
fAtt@creation_date = systemfunc ("date")    
fAtt@script   = "regrid_dailyanom.ncl"   
fAtt@variable   = (invarname + " " + avg_period + " " + stats_type)  


; input coordinates and pressure level ------------------------------------
if(icase .eq. "ERAI") then
    if(plev .gt. 0 ) then
        plevs = fin[0]->lv_ISBL0  
        ipind = closest_val(plev,plevs)  
        invar = fin[:]->$invarname$(:,ipind,:,:)
    else
        invar = fin[:]->$invarname$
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

if(isxy) then ;wrf and regcm4
    invar = fin[:]->$invarname$
    x = fin[0]->x
    y = fin[0]->y
    lat_in = fin[0]->$latname_in$ 
    lon_in = fin[0]->$lonname_in$
end if

if(icase .eq. "cammpas") then
    invar = fin[:]->$invarname$
    lat_in = fin[0]->lat 
    lon_in = (/1.0/)
    lon_in!0 = "dummy"
    lon_in@long_name = "dummy coordinate variable for CAM-MPAS unstructured grid"
    nidims = dimsizes(invar)
    nt = nidims(0)
    ncol = nidims(1)
    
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


printVarSummary(invar)
;istat = stat_dispersion(invar , dopt )

; read or calculate the reference climatology  --------------------
;reference data also on the original grid
if(base_period .eq. "day") then
    print("reading daily cimatology as referene")
    ;climdir = ("/global/cfs/cdirs/m2637/ksa/"+ icase + "/yday")
    climdir = ("/global/cfs/cdirs/m2637/ksa/climdata/yday/")

    climfile = (outvarname + "_" + avg_period + "_" + stats_type + "_clim_" + icase + "_"  \
       + namres + "_" + clim_period + ".nc")

    cf = addfile ((climdir + "/" + climfile), "r")   
    climvar = cf->day_clim
    
    reference = (base_period + " " + stats_type + " in " + clim_period )
    anom_type = "daily_clim_anom"
    delete(cf)
end if

if(isStrSubset(base_period,"runavg")) then
    print("reading running-mean data as reference state")
    itemp = str_split(base_period,"runavg")
    nave = toint(itemp)
    delete(itemp)
    if(icase .eq. "cammpas") then
        climdir = ("/pscratch/sd/k/ksa/simulation/FACETS/" + runcase + "/day/clim" )
    else
        climdir = ("/pscratch/sd/k/ksa/simulation/FACETS/" + icase + "/day/clim" )
    end if
    
    do iy = 0, nyr-1
        iyear = year(iy)
        files(iy) = (climdir + "/" +  outvarname  + "_day_" + stats_type +  "_" + base_period \
                    + "_" + icase + "_"  + namres +  "_"  + sprinti("%0.4i", iyear) + ".nc") 
    end do

    fc    = addfiles (files, "r")   
    climvar = fc[:]->$outvarname$
    printVarSummary(climvar)
    delete(fc)

    anom_type = ("daily_runavg" + nave + "_anom")
    reference = ("Daily running average with " + nave + "-day window")
    
end if

if(base_period .eq. "JJA") then
    print("reading seasonal cimatology as referene")
    climdir = ("/pscratch/sd/k/ksa/simulation/FACETS/climdata/yseas")

    climfile = (outvarname + "_yseas_" + stats_type + "_" + icase + "_"  \
       + namres + "_" + clim_period + "_" + base_period + ".nc")

    cf = addfile ((climdir + "/" + climfile), "r")   
    climvar = cf->$outvarname$
    
    reference = (base_period + " " + stats_type + " in " + clim_period )
    anom_type = (base_period + "_clim_anom")
    delete(cf)

end if

if(base_period .eq. "None") then   
    print("saving full values instead of climatological anomaly")
    reference = "None"
    anom_type = ("daily_" + stats_type )
end if

; ***********************************************
;anomaly against smoothed climatologyif(base_period .eq. "day") then
if(base_period .eq. "day") then
    ;clmDayTLL allows no-leap calendar, but calcDayAnomTLL does not
    if(icase .eq. "cammpas") then
        itemp      = reshape(invar, (/nyr,365,ncol,1/))
        itemp = itemp - conform(itemp,climvar,(/1,2,3/))
        climAnom  = reshape(itemp,(/nyr*365,ncol,1/))
        delete(itemp)
        copy_VarMeta(invar,climAnom)
        climAnom@long_name = ("Daily Climatology Anomaly :" + invar@long_name)
        
    else
        climAnom      = calcDayAnomTLL (invar, yyyyddd, climvar)     
    end if
    climAnom@long_name = (climvar@long_name + " anomaly")
    delete(climvar)

end if

if(isStrSubset(base_period,"runavg")) then
    climAnom = invar - climvar
    copy_VarMeta(climvar,climAnom) 
    climAnom@long_name = (climvar@long_name + " anomaly")
    delete(climvar)

end if

if(base_period .eq. "JJA") then
    climAnom = invar
    climAnom = invar - conform(invar,climvar,(/1,2/))
    climAnom@long_name = (invar@long_name + " anomaly")
    delete(climvar)

end if

if(base_period .eq. "None") then   
    climAnom = invar
end if

climAnom@reference_state = reference
;istat = stat_dispersion(climAnom , dopt )

delete(invar)

;filtering the low-frequency variations by using a 25–90-day Lanczos bandpass filter
if(ihp .ge. 0) then
    print("applying band-pass filter")
    ; ***********************************************
    ; create the filter weights and apply
    ; ***********************************************
    dt = 1.0 ; days per time step
    sigma   = 1.0                           ; Lanczos sigma
    nWgt    = 121                           ; loose 100 each end                            
    fca     = dt/lperiod                       ; low freq
    fcb     = dt/hperiod                        ; high  freq
    wgt     = filwgts_lanczos (nWgt, ihp, fca, fcb, sigma )
    ;printVarSummary(wgt)
    edpt_opt  = 0
    
    
    iBPF    = wgt_runave_n_Wrap (climAnom, wgt, edpt_opt, 0 ) ;apply bandpass filter
      
    ;printVarSummary(iBPF)
    climAnom := iBPF
    
    delete(iBPF)
    
    bpfname = ("bp_" + toint(hperiod) + "-" + toint(lperiod) + "days")
    
else
    bpfname = "nofilter"
end if

;istat = stat_dispersion(climAnom , dopt )


if((isxy) .and. (varname .eq. "uv")) then ;wrf and regcm4, repeat the same for v wind
    ;daily mean v wind ---------------------------
    do iy = 0, nyr-1
        iyear = year(iy)
        files(iy) = (indir + "/" + vavarname + "_" + infile_prefix + "_" +  \
                         "day_" + iyear + "0101-" + iyear + "1231.nc")
    end do
    
    fvin    = addfiles (files, "r")   

    vavar = fvin[:]->$vavarname$

    delete(fvin)
    
    ; ***********************************************
    ;anomaly against smoothed climatologyif(base_period .eq. "day") then
    if(base_period .eq. "day") then
        
        climdir = ("/global/cfs/cdirs/m2637/ksa/climdata/yday/")
    
        climfile = (vavarname + "_" + avg_period + "_" + stats_type + "_clim_" + icase + "_"  \
           + namres + "_" + clim_period + ".nc")
    
        cf = addfile ((climdir + "/" + climfile), "r")   
        climvavar = cf->day_clim
        delete(cf)
        
        climvaAnom      = calcDayAnomTLL (vavar, yyyyddd, climvavar)     
        
    end if


    ;climatology (running mean) ---------------------------
    if(isStrSubset(base_period,"runavg")) then
        do iy = 0, nyr-1
            iyear = year(iy)
            files(iy) = (climdir + "/" +  vavarname  + "_day_" + stats_type +  "_" + base_period \
                        + "_" + icase + "_"  + namres +  "_"  + sprinti("%0.4i", iyear) + ".nc") 
        end do
    
        fc    = addfiles (files, "r")   
        climvavar = fc[:]->$vavarname$
        climvaAnom = vavar - climvavar
        copy_VarMeta(climvavar,climvaAnom) 
        delete(fc)

    end if
    
    delete([/climvavar,vavar/])
    
    if(ihp .ge. 0) then
        iBPF    = wgt_runave_n_Wrap (climvaAnom, wgt, edpt_opt, 0 ) ;apply bandpass filter
        climvaAnom := iBPF           
        delete(iBPF)
    end if
     
    ;rotate the winds
    if(icase .eq. "wrf") then
        print("rotating the u and v winds in Lambert Conformal projection grid to earth coordinate")  
        fAtt@wind_rotation = "u and v winds rotated from Lambert Conformal projection to lat/lon"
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
     
         uvmet = wrf_uvmet(climAnom,climvaAnom,lat_in,lon_in,cen_lon,cone)
         climAnom =  (/uvmet(0,:,:,:)/)
         climvaAnom =  (/uvmet(1,:,:,:)/)
    
         delete([/lon_in,lat_in,uvmet/])
    
    end if ;WRF
    
    if(icase .eq. "regcm4") then
        print("rotating the u and v winds in Rotated Mercator projection grid to earth coordinate")   
        fAtt@wind_rotation = "u and v winds rotated from Rotated Mercator projection to lat/lon"

        clat = 46.0  ;central latitude of model domain (deg)
        clon = 263.0-360.0 ;central longitude of model domain (deg), west is negative
        
        plat = clat; Pole latitude (only for rotated Mercator Proj)
                   ;"grid_north_pole_latitude" in GADSNcPlot.F90
        plon = clon ;Pole longitude (only for rotated Mercator Proj) 
                     ;"grid_north_pole_longitude"
        yxdim = dimsizes(lat_in)
        ny_in = yxdim(0)
        nx_in = yxdim(1)
        ;do loop to get cosdel , sindel = f1, f2 in the submodule backrotate3_rc
        f1 = new(dimsizes(lat_in),typeof(climvaAnom))
        f2 = new(dimsizes(lon_in),typeof(climvaAnom)) 
        ;the following calculations of f1 and f2 taken from subroutine uvrot_rc
        do i = 0 , ny_in-1
            do j = 0 , nx_in-1
                zrla = lon_in(i,j)
                inlat = lat_in(i,j)
                if ( inlat .gt. (90.0 -0.00001)) then
                    zrla = 0.0
                end if
                
                ;the following for pj_p_pollam from subroutine setup_rmc
                if ( plat .gt. 0.0 ) then
                    pphi = (90.0 - plat) * d2r
                    pj_p_pollam = plon + 180.0
                else
                    pphi = (90.0 + plat) * d2r
                    pj_p_pollam = plon
                end if
                
                if ( pj_p_pollam .gt. 180.0 ) then
                    pj_p_pollam = pj_p_pollam - 360.0
                end if
                
                if ( pj_p_pollam .lt. -180.0 ) then
                    pj_p_pollam = 360.0 + pj_p_pollam
                end if
                polcphi = cos(pphi)
                polsphi = sin(pphi)
                ; end of copy from subroutine setup_rmc
                
                zrlap = (pj_p_pollam - zrla)*d2r
                zphi = inlat*d2r
                zarg1 = polcphi*sin(zrlap)
                zarg2 = polsphi*cos(zphi) - polcphi*sin(zphi)*cos(zrlap)
                znorm = 1.0/sqrt(zarg1*zarg1 + zarg2*zarg2)
                sindel = zarg1*znorm  ; this is equal to pj%f1 in RegCM4 source code (subroutine setup_rmc)
                cosdel = zarg2*znorm  ; this is equal to pj%f2
                f1(i,j) = tofloat(cosdel)
                f2(i,j) = tofloat(sindel) 
            end do
        end do

        ;use f1, f2 to rotate winds
        ;following the subroutine backrotate2_rc in RegCM/Share/mod_projections.F90
        do t = 0 , nt-1
          uin = climAnom(t,:,:)
          vin = climvaAnom(t,:,:)
          climAnom(t,:,:) = (/uin*f1 + vin*f2/)    
          climvaAnom(t,:,:) = (/vin*f1 - uin*f2/)    
        end do    
        
        delete([/uin,vin,f1,f2/])
    end if ;RegCM4
   
end if ;wind rotation for regional models

;regrid ********************************************************

if(icase .eq. "cammpas") then
    ;remove the dummy dimension first
    climAnom_remap  = ESMF_regrid_with_weights(rm_single_dims(climAnom),mapfile,Opt)
else
    climAnom_remap  = ESMF_regrid_with_weights(climAnom,mapfile,Opt)
end if

delete(climAnom)

lat = climAnom_remap&lat
lon = climAnom_remap&lon
nlat = dimsizes(lat)
nlon = dimsizes(lon)

fAtt@reference_state = reference

;----------------------------------------------------------------------
; Save in a netCDF file, each year separately
;----------------------------------------------------------------------
;===================================================================
; predefine the coordinate variables and their dimensionality
; Note: to get an UNLIMITED record dimension, we set the dimensionality
; to -1 (or the actual size) and set the dimension name to True.
;===================================================================	 
dimNames = (/"time","lat", "lon"/)  
dimSizes = (/-1, nlat,  nlon/) 
dimUnlim = (/True, False, False/) 

stday = 1
;start do loop for each year
do oy = 0, nyr-1    
    outyear = year(oy)
    if(nyr .gt. 1) then
        if(isleapyear(outyear) .and. (icase .ne. "cammpas")) then
            edday = 366
        else
            edday = 365
        end if
        
        stday_str = (sprinti("%0.4i", outyear) + sprinti("%0.3i", stday))
        edday_str = (sprinti("%0.4i", outyear) + sprinti("%0.3i", edday))
        
        indStrt = ind(yyyyddd_str .eq. stday_str)
        indLast = ind(yyyyddd_str .eq. edday_str) 
            
        var_out = climAnom_remap(indStrt:indLast,:,:)
        timeout = time(indStrt:indLast)
    else
        var_out = climAnom_remap
        timeout = time
    end if

    ;istat = stat_dispersion(var_out , dopt )
    
    ; Output file name
    filo = (outvarname  + "_" + bpfname + "_" + anom_type + "_" + icase + "_" + \
               namres + "_" + sprinti("%0.4i", outyear) + "_" + outres +  ".nc")
            
    print("writing " +  outdir + "/" +   filo + "...")
               
    system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
    fout  = addfile (outdir + "/" + filo, "c")  ; open output file
    ; explicitly declare file definition mode. Improve efficiency.
    ;===================================================================
    setfileoption(fout,"DefineMode",True)
    
    ; create global attributes of the file
    ;===================================================================
    fAtt@missing_data = "no missing data from running average or band-pass filters for this year"
    if(ihp .ge. 0) then
        if(oy .eq. 0) then
            fAtt@missing_data = ("the first " + nWgt + " days are missing due to time filter")    
        end if
        if(oy .eq. (nyr-1)) then
            fAtt@missing_data = ("the last " + nWgt + " days are missing due to time filter")    
        end if
    end if
         
    fileattdef( fout, fAtt )            ; copy file attributes   
    
    filedimdef(fout,dimNames,dimSizes,dimUnlim)  ; define dimensions in the file 
    ;===================================================================
    ; predefine the the dimensionality of the variables to be written out
    filevardef(fout, "time"  ,typeof(timeout),getvardims(timeout))                          
    filevardef(fout, "lat"  ,typeof(lat),getvardims(lat))                          
    filevardef(fout, "lon"  ,typeof(lon),getvardims(lon))  
    filevardef(fout, outvarname  ,typeof(var_out),getvardims(var_out))                          
    
    ;===================================================================
    ; Copy attributes associated with each variable to the file
    ; All attributes associated with each variable will be copied.
    ;====================================================================
    filevarattdef(fout,"time" ,timeout)         ; copy lat attributes
    filevarattdef(fout,"lat" ,lat)         ; copy lat attributes
    filevarattdef(fout,"lon" ,lon)         ; copy lon attributes
    filevarattdef(fout,outvarname ,var_out)                   
    
    ; explicitly exit file definition mode. **NOT REQUIRED**
    ;===================================================================
    setfileoption(fout,"DefineMode",False)
    
    ;===================================================================
    ; output only the data values since the dimensionality and such have
    ; been predefined. The "(/", "/)" syntax tells NCL to only output the
    ; data values to the predefined locations on the file.
    ;====================================================================
    fout->time   = (/timeout/)
    fout->lat   = (/lat/)
    fout->lon   = (/lon/) 
    fout->$outvarname$  = (/var_out/) 
    
    delete([/timeout, var_out/])
    delete(fout)

end do

delete(climAnom_remap)


;wrf and regcm4, repeat the same for v wind
if((isxy) .and. (varname .eq. "uv")) then 
    ;regrid ********************************************************
    
    climvaAnom_remap  = ESMF_regrid_with_weights(climvaAnom,mapfile,Opt)    
    delete(climvaAnom)
    fAtt@variable   = (vavarname + " " + avg_period + " " + stats_type)  

    stday = 1
    ;start do loop for each year
    do oy = 0, nyr-1    
        outyear = year(oy)
    
        if(isleapyear(outyear) .and. (icase .ne. "cammpas")) then
            edday = 366
        else
            edday = 365
        end if
        
        stday_str = (sprinti("%0.4i", outyear) + sprinti("%0.3i", stday))
        edday_str = (sprinti("%0.4i", outyear) + sprinti("%0.3i", edday))
        
        indStrt = ind(yyyyddd_str .eq. stday_str)
        indLast = ind(yyyyddd_str .eq. edday_str) 
            
        var_out = climvaAnom_remap(indStrt:indLast,:,:)
        timeout = time(indStrt:indLast)
        
        ;istat = stat_dispersion(var_out , dopt )
        
        ; Output file name
        filo = (vavarname  + "_" + bpfname + "_" + anom_type + "_" + icase + "_" + \
                   namres + "_" + sprinti("%0.4i", outyear) + "_" + outres +  ".nc")
                
        print("writing " +  outdir + "/" +   filo + "...")
                   
        system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
        fout  = addfile (outdir + "/" + filo, "c")  ; open output file
        ; explicitly declare file definition mode. Improve efficiency.
        ;===================================================================
        setfileoption(fout,"DefineMode",True)
        
        ; create global attributes of the file
        ;===================================================================
        fAtt@missing_data = "no missing data from running average or band-pass filters for this year"
        if(ihp .ge. 0) then
            if(oy .eq. 0) then
                fAtt@missing_data = ("the first " + nWgt + " days are missing due to time filter")    
            end if
            if(oy .eq. (nyr-1)) then
                fAtt@missing_data = ("the last " + nWgt + " days are missing due to time filter")    
            end if
        end if
             
        fileattdef( fout, fAtt )            ; copy file attributes   
        
        filedimdef(fout,dimNames,dimSizes,dimUnlim)  ; define dimensions in the file 
        ;===================================================================
        ; predefine the the dimensionality of the variables to be written out
        filevardef(fout, "time"  ,typeof(timeout),getvardims(timeout))                          
        filevardef(fout, "lat"  ,typeof(lat),getvardims(lat))                          
        filevardef(fout, "lon"  ,typeof(lon),getvardims(lon))  
        filevardef(fout, vavarname  ,typeof(var_out),getvardims(var_out))                          
        
        ;===================================================================
        ; Copy attributes associated with each variable to the file
        ; All attributes associated with each variable will be copied.
        ;====================================================================
        filevarattdef(fout,"time" ,timeout)         ; copy lat attributes
        filevarattdef(fout,"lat" ,lat)         ; copy lat attributes
        filevarattdef(fout,"lon" ,lon)         ; copy lon attributes
        filevarattdef(fout,vavarname ,var_out)                   
        
        ; explicitly exit file definition mode. **NOT REQUIRED**
        ;===================================================================
        setfileoption(fout,"DefineMode",False)
        
        ;===================================================================
        ; output only the data values since the dimensionality and such have
        ; been predefined. The "(/", "/)" syntax tells NCL to only output the
        ; data values to the predefined locations on the file.
        ;====================================================================
        fout->time   = (/timeout/)
        fout->lat   = (/lat/)
        fout->lon   = (/lon/) 
        fout->$vavarname$  = (/var_out/) 
        
        delete([/timeout, var_out/])
        delete(fout)
    
    end do
    
    delete(climvaAnom_remap)


end if



