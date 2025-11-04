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
;icase = "ERAI"
;varname="TAS_GDS4_SFC"
;varname = "U_GDS4_ISBL"   ;"TAS_GDS4_SFC" ;"V_GDS4_ISBL"  "Z_GDS4_ISBL" ;"TAS_GDS4_SFC"

; icase  ="ERA5"
; varname="Z"

;icase = "regcm4"
;icase = "cammpas"
;icase = "wrf"  ;wrf run from NA-CORDEX
icase = "dca01"

;varname = "tas" ; "tas" ;"zg200"
varname = "zg200" ; "tas" ;"zg200"

plev = 200 ;200 ; 200 ; hPa, -1 for surface and integrated 2D variables
plev_fname = "150-300" ;used only ERA-Interim


stats_type = "avg" ; "max","min","sum"; see NCL function calculate_daily_values
; "avg" is assumed for Z, U, V

;base_period = "day"
;base_period = "runavg40"  
base_period = "JJA"  

styr=2010
;edyr=1982 ; for test
edyr=2010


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
        outvarname = "tas"
        infile_prefix = "ei.oper.an.sfc.regn128"
        plev  = -1
    end if

end if


if(icase .eq. "ERA5") then ;ERA5 already on the cmip6 grid
    indir = "/pscratch/sd/k/ksa/Obs/ERA5/ICLASS/global/cat/cmip6_256x512"
    inres = "cmip6_256x512"
    namres = "ERA5_0.25deg"
    nlat_in = 256
    nlon_in = 512
    latname_in = "latitude"
    lonname_in = "longitude"
    infile_prefix = "era5.global" 
    if(varname .eq. "Z") then
        outvarname = ("zg" + plev) ; change to geopotential height
        varname = "Z"
    end if
    if(varname .eq. "U") then
        outvarname = ("ua"+ plev)
        varname = "U"
    end if
    if(varname .eq. "V") then
        outvarname = ("va"+ plev)
        varname = "V"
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
    if(varname .eq. "tas") .or. (varname .eq. "pr") then
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p1_UA-WRF_v3.5.1")
    else
        infile_prefix = (namres + "_ECMWF-ERAINT_evaluation_r1i1p1_NCAR-WRF_v3.5.1")
    end if
    
    isxy = True

end if

if(isStrSubset(icase,"dca")) then
    inres = "wrf_nam-22"
    ;namres = "NAM-22"
    ;nlat_in = 281
    ;nlon_in = 297

    namres = "NAM-22_raw"
    nlat_in = 301
    nlon_in = 317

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

if(icase .eq. "ERA5") then 
    if(base_period .eq. "JJA") then
        delete(files)
        files = new(nyr*3,string)
        do iy = 0, nyr-1
            iyear = year(iy)
            files(iy*3)   = (indir + "/" + infile_prefix + "." + varname + "."  + \
                             iyear + "06_" + inres + ".nc")
            files(iy*3+1) = (indir + "/" + infile_prefix + "." + varname + "."  + \
                             iyear + "07_" + inres + ".nc")
            files(iy*3+2) = (indir + "/" + infile_prefix + "." + varname + "."  + \
                             iyear + "08_" + inres + ".nc")
        end do

    end if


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

if(icase .eq. "ERA5") then
    if(plev .gt. 0 ) then
        plevs = fin[0]->level  
        ipind = closest_val(plev,plevs)  
        invar = fin[:]->$varname$(:,ipind,:,:)
    else
        invar = fin[:]->$varname$
    end if
    lat_in = fin[0]->$latname_in$ 
    lon_in = fin[0]->$lonname_in$

    if(isStrSubset(outvarname, "zg")) then
        print("Changing Z to zg in ERA5 data")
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
; alculate climatology  
;***********************************************************

printVarSummary(invar)
;istat = stat_dispersion(invar , dopt )

if(base_period .eq. "day") then
    dayclim_names = (/"day_clim","day_climh1","day_climh2","day_climh3"/)
    nclim = dimsizes(dayclim_names)
    
    day_clim_temp = clmDayTLL(invar,yyyyddd)    ;raw daily climatology
    ;time coordinate
    year_day = day_clim_temp&year_day
    ndays = dimsizes(year_day)
    
    day_clim = new((/nclim, ndays, nlat_in,nlon_in/),typeof(day_clim_temp))
    day_clim(0,:,:,:) = day_clim_temp
    day_clim(1,:,:,:)= smthClmDayTLL(day_clim_temp,1) ;1 harmonics retained.
    day_clim(2,:,:,:) = smthClmDayTLL(day_clim_temp,2) ;2 harmonics retained.
    day_clim(3,:,:,:) = smthClmDayTLL(day_clim_temp,3) ;3 harmonics retained.
    day_clim!0 = "climatology"
    
    ;day_clim@climatology = "0: normal daily climatology, 1: 1 harmonic retained, 2: 2 harmonics retained, 3: 3 harmonics retained"
    
    if(plev .gt. 0) then
        day_clim@plev = (plev + "hPa")
    end if
    
    delete(day_clim@information)
    delete(day_clim@smoothing)
    delete(day_clim_temp)
    

end if

if(isStrSubset(base_period,"runavg")) then

    day_clim = runave_n_Wrap(invar,nave,0,0)

    print("delete time attribute, if exists")
    delete(day_clim@time)

    fAtt@runmean = ("running mean with " + nave + "-day window, the both ends are set missing")
    if(plev .gt. 0) then   
        fAtt@pressure_level = (plev + "hPa")
    end if
    fAtt@variable   = (varname + " day " + stats_type)  
        
end if

if(base_period .eq. "JJA") then
    ; monavg = calculate_monthly_values(invar,stats_type,0, False)    ;raw daily climatology
    ; clim_mon = clmMonTLL(monavg)
    ; var_out = rm_single_dims(month_to_seasonN(clim_mon,base_period))
    ;more general way to calculate JJA mean from timeseries shorter than year
    tind = ind(calmonth .eq. 6 .or. calmonth .eq. 7 .or. calmonth .eq. 8)
    var_out = dim_avg_n_Wrap(invar(tind,:,:),0) ;average over JJA months


end if


fAtt@script   = "calc_clim_.ncl"
fAtt@Conventions   = "None"   
fAtt@creation_date = systemfunc ("date") 
latname_out = latname_in
lonname_out = lonname_in

;save climatologies on the original grid ---------------------
if(base_period .eq. "day") then

    climdimNames = (/"year_day","month",latname_out, lonname_out/)  
    climdimSizes = (/ndays, 12, nlat_in,  nlon_in/) 
    climdimUnlim = (/False, False, False, False/) 
    
    ; Output file name
    filo = (outvarname + "_day_" +  stats_type + "_clim_" +  icase + "_" +  \
                namres +  "_" + sprinti("%0.4i", styr) + "-" + \
                sprinti("%0.4i", edyr) + ".nc")    
            
    if(isxy) then
        delete(climdimNames)
        climdimNames = (/"year_day","month","y", "x"/)  
    end if
    
    print("writing " +  outdir + "/" +   filo + "...")
               
    system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
    fout  = addfile (outdir + "/" + filo, "c")  ; open output file
    ; explicitly declare file definition mode. Improve efficiency.
    ;===================================================================
    setfileoption(fout,"DefineMode",True)
    
    ; create global attributes of the file
    ;===================================================================
    fAtt@smoothing = "climh1: 1 harmonic retained, climh2: 2 harmonics retained, climh3: 3 harmonics retained"
    if(plev .gt. 0) then   
        fAtt@pressure_level = (plev + "hPa")
    end if
    fileattdef( fout, fAtt )            ; copy file attributes   
    
    filedimdef(fout,climdimNames,climdimSizes,climdimUnlim)  ; define dimensions in the file 
    ;===================================================================
    ; predefine the the dimensionality of the variables to be written out
    filevardef(fout, "year_day"  ,typeof(year_day),getvardims(year_day))  
    ;filevardef(fout, "month"  ,typeof(month),getvardims(month))                                                  
    filevardef(fout, latname_out  ,typeof(lat_in),getvardims(lat_in))                          
    filevardef(fout, lonname_out  ,typeof(lon_in),getvardims(lon_in)) 
    
    if(isxy) then
        filevardef(fout, "x"  ,typeof(x),getvardims(x)) 
        filevardef(fout, "y"  ,typeof(y),getvardims(y)) 
    end if
    ;add daily climatologies
    do ic = 0, nclim-1
        filevardef(fout, dayclim_names(ic) ,typeof(day_clim),getvardims(day_clim(ic,:,:,:)))       
    end do
    
     ;add monthly climatologies
    ; do ic = 0, nclim-1
    ;     filevardef(fout, monthclim_names(ic) ,typeof(month_clim),getvardims(month_clim(ic,:,:,:)))       
    ; end do
                       
    ;===================================================================
    ; Copy attributes associated with each variable to the file
    ; All attributes associated with each variable will be copied.
    ;====================================================================
    filevarattdef(fout,"year_day" ,year_day)        
    ;filevarattdef(fout,"month" ,month)        
    filevarattdef(fout,latname_out ,lat_in)         ; copy lat attributes
    filevarattdef(fout,lonname_out ,lon_in)         ; copy lon attributes
    do ic = 0, nclim-1
        itemp = day_clim(ic,:,:,:) 
        if(ic .gt. 0) then
            itemp@information = "Smoothed climatological averages"
            itemp@smoothing = ("FFT: " + sprinti("%0.0i", ic) + " harmonics were retained")
        end if
        
        filevarattdef(fout, dayclim_names(ic), itemp)  
        delete(itemp)     
    end do
    ; do ic = 0, nclim-1
    ;     itemp = month_clim(ic,:,:,:)
    ;     if(ic .gt. 0) then
    ;         itemp@information = "Smoothed climatological averages"
    ;         itemp@smoothing = ("FFT: " + sprinti("%0.0i", ic) + " daily harmonics were retained")
    ;     end if
    ;     filevarattdef(fout, monthclim_names(ic), itemp)     
    ;     delete(itemp)     
    ; end do
    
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
    fout->year_day   = (/year_day/)
    ;fout->month   = (/month/)
    fout->$latname_out$   = (/lat_in/)
    fout->$lonname_out$   = (/lon_in/) 
    do ic = 0, nclim-1
        fout->$dayclim_names(ic)$  = (/day_clim(ic,:,:,:)/)     
    end do
    ; do ic = 0, nclim-1
    ;     fout->$monthclim_names(ic)$  = (/month_clim(ic,:,:,:)/)     
    ; end do

    if(isxy) then
        fout->x   = (/x/)
        fout->y   = (/y/)
    end if
    
    delete(fout)

end if

if(isStrSubset(base_period,"runavg")) then

    dimNames = (/"time",latname_out, lonname_out/)  
    dimSizes = (/-1,  nlat_in,  nlon_in/) 
    dimUnlim = (/True, False, False/) 

    if(isxy)then
        delete(dimNames)
        dimNames = (/"time","y", "x"/)  
    end if
        
    
    ;start do loop for each year
    stday = 1
    do oy = 0, nyr-1    
        outyear = year(oy)
        if(isleapyear(outyear)) then
            edday = 366
        else
            edday = 365
        end if
        
        stday_str = (sprinti("%0.4i", outyear) + sprinti("%0.3i", stday))
        edday_str = (sprinti("%0.4i", outyear) + sprinti("%0.3i", edday))
        
        indStrt = ind(yyyyddd_str .eq. stday_str)
        indLast = ind(yyyyddd_str .eq. edday_str) 
            
        var_out = day_clim(indStrt:indLast,:,:)
        timeout = time(indStrt:indLast)
        
         ; Output file name
        filo = (outvarname  + "_day_" + stats_type +  "_" + base_period \
                    + "_" + icase + "_"  + namres +  "_"  + sprinti("%0.4i", outyear) + ".nc") 
    
        print("writing " +  outdir + "/" +   filo + "...")
                   
        system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
        fout  = addfile (outdir + "/" + filo, "c")  ; open output file
        ; explicitly declare file definition mode. Improve efficiency.
        ;===================================================================
        setfileoption(fout,"DefineMode",True)
        
        ; create global attributes of the file
        ;===================================================================
        fAtt@missing_data = "no missing data from running average for this year"
        if(oy .eq. 0) then
            fAtt@missing_data = ("the first " + toint(nave/2) + " days are missing due to running average")    
        end if
        if(oy .eq. (nyr-1)) then
            fAtt@missing_data = ("the last " + toint(nave/2)  + " days are missing due to running average")    
        end if
             
        fileattdef( fout, fAtt )            ; copy file attributes   
        
        filedimdef(fout,dimNames,dimSizes,dimUnlim)  ; define dimensions in the file 
        ;===================================================================
        ; predefine the the dimensionality of the variables to be written out
        filevardef(fout, "time"  ,typeof(timeout),getvardims(timeout))                          
        filevardef(fout, latname_out  ,typeof(lat_in),getvardims(lat_in))                          
        filevardef(fout, lonname_out  ,typeof(lon_in),getvardims(lon_in)) 
        filevardef(fout, outvarname  ,typeof(var_out),getvardims(var_out))                          
        if(isxy) then
            filevardef(fout, "x"  ,typeof(x),getvardims(x)) 
            filevardef(fout, "y"  ,typeof(y),getvardims(y)) 
        end if
        ;===================================================================
        ; Copy attributes associated with each variable to the file
        ; All attributes associated with each variable will be copied.
        ;====================================================================
        filevarattdef(fout,"time" ,timeout)         ; copy lat attributes
        filevarattdef(fout,latname_out ,lat_in)         ; copy lat attributes
        filevarattdef(fout,lonname_out ,lon_in)         ; copy lon attributes
        filevarattdef(fout,outvarname ,var_out)                   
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
        fout->time   = (/timeout/)
        fout->$latname_out$   = (/lat_in/)
        fout->$lonname_out$   = (/lon_in/) 
        fout->$outvarname$  = (/var_out/) 
        
        if(isxy) then
            fout->x   = (/x/)
            fout->y   = (/y/)
        end if
    
        delete([/timeout, var_out/])
        delete(fout)
    
    end do 

end if

if(base_period .eq. "JJA") then
    fAtt@grid   = "Model native grid; regional model u and v not yet rotated; Use regrid_clim.ncl to remap (and rotate u and v)"

    
     ; Output file name
    filo = (outvarname  + "_yseas_" +  stats_type + "_" + icase + "_"  + namres +  "_"  \
            + sprinti("%0.4i", styr) + "-" + sprinti("%0.4i", edyr) + "_" + base_period + ".nc") 


    if(icase .eq. "ERA5") then
        ;since daily average data on the CMIP6 grid are available, use the same naming as the remapped data
        fAtt@grid   = "ERA5 remapped to the CMIP6 0.75deg grid by C. Zender"
        filo = (outvarname  + "_yseas_" +  stats_type + "_" + icase + "_"  + namres +  "_"  \
            + sprinti("%0.4i", styr) + "-" + sprinti("%0.4i", edyr) + "_" + base_period + "_" + inres + ".nc") 
        latname_out = "lat"
        lonname_out = "lon"
        lat_in!0 = latname_out
        lon_in!0 = lonname_out
        var_out!0 = latname_out
        var_out!1 = lonname_out
        outdir = (outdir + "/" + inres)
    end if

    dimNames = (/latname_out, lonname_out/)  
    dimSizes = (/nlat_in,  nlon_in/) 
    dimUnlim = (/False, False/) 

    if(isxy)then
        delete(dimNames)
        dimNames = (/"y", "x"/)  
    end if

    print("writing " +  outdir + "/" +   filo + "...")
               
    system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
    fout  = addfile (outdir + "/" + filo, "c")  ; open output file
    ; explicitly declare file definition mode. Improve efficiency.
    ;===================================================================
    setfileoption(fout,"DefineMode",True)
    
    ; create global attributes of the file
    ;===================================================================
    fileattdef( fout, fAtt )            ; copy file attributes   
    
    filedimdef(fout,dimNames,dimSizes,dimUnlim)  ; define dimensions in the file 
    ;===================================================================
    ; predefine the the dimensionality of the variables to be written out
    filevardef(fout, latname_out  ,typeof(lat_in),getvardims(lat_in))                          
    filevardef(fout, lonname_out  ,typeof(lon_in),getvardims(lon_in)) 
    filevardef(fout, outvarname  ,typeof(var_out),getvardims(var_out))                          
    if(isxy) then
        filevardef(fout, "x"  ,typeof(x),getvardims(x)) 
        filevardef(fout, "y"  ,typeof(y),getvardims(y)) 
    end if
    ;===================================================================
    ; Copy attributes associated with each variable to the file
    ; All attributes associated with each variable will be copied.
    ;====================================================================
    filevarattdef(fout,latname_out ,lat_in)         ; copy lat attributes
    filevarattdef(fout,lonname_out ,lon_in)         ; copy lon attributes
    filevarattdef(fout,outvarname ,var_out)                   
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
    fout->$latname_out$   = (/lat_in/)
    fout->$lonname_out$   = (/lon_in/) 
    fout->$outvarname$  = (/var_out/) 
    
    if(isxy) then
        fout->x   = (/x/)
        fout->y   = (/y/)
    end if

    delete(fout)
    


end if
