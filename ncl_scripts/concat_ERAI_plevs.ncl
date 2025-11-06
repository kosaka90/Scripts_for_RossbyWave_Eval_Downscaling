load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/cd_inv_string.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"

;ERA-Interim raw data directory root for pressure level data
indir_root = "/global/cfs/projectdirs/m3522/cmip6/ERA-Interim/ei.oper.an.pl.nc"

;input arguments:
;varname="U_GDS4_ISBL" ; U_GDS4_ISBL, V_GDS4_ISBL, Z_GDS4_ISBL
;iyear = 1980

;read multiple pressure levels between ptop and pbot (hPa)
ptop = 150
pbot = 300

dopt = True
dopt@PrintStat = True

;;; local function
undef ("get_timearray") ; optional, HIGHLY recommended
function get_timearray (iyear[1]:integer,hrStep[1]:integer, \
         cdopt[1]:integer,tunits[1]:string)
;local yyyymmddhh,yyyy,mmddhh,mm,ddhh,dd,hh,mn,sc,cdopt, ; optional
begin

    ;need a time variable attached as coordinate for the function dcalculate_daily_values
    yyyymmddhh = yyyymmddhh_time(iyear, iyear,  hrStep, "integer")
    yyyy  = yyyymmddhh/1000000 
    mmddhh  = yyyymmddhh-yyyy*1000000                ; mmdd = yyyymmdd%10000
    mm    = mmddhh/10000
    ddhh    = mmddhh-mm*10000                        ; dd   = mmdd%100
    dd = ddhh/100
    hh    = ddhh - dd*100                            ; create arrays [*] of required size
    mn    = hh
    sc    = hh

    mn    = 0     ; array syntax
    sc    = 0 

    ;create time array and attach it to the variables
    time   = cd_inv_calendar(yyyy,mm,dd,hh,mn,sc,tunits, cdopt)
    time@axis = "T" ;
    time@standard_name = "time" ;
    time@long_name = "time" ;
    time@bounds = "time_bnds" ;
    time!0 = "time"

    return(time)
end

print("variable: " + varname)

;6-hourly time array to describe ERA-Interim raw data
hrStep = 6
cdopt = 0 
cdopt@return_type = "double"
cdopt@calendar = "standard"
tunits = "hours after 1979-01-01 00:00:00"

hours = get_timearray(iyear,hrStep,cdopt, tunits)

;daily time array to describe ERA-Interim raw data
hrStep = 24
tunits = "days after 1979-01-01 00:00:00"

time = get_timearray(iyear,hrStep,cdopt, tunits)
ndays = dimsizes(time)

;lat and lon dimension sizes
nlat_g4 = 256
nlon_g4 = 512

outdir = "/pscratch/sd/k/ksa/Obs/ERAI/6hr2day"

isfirst = True

hrst = 0 ;time index counters
dayst = 0

;month loop for a given year
;imon = 1

if(isStrSubset(varname, "U_GDS4") .or. isStrSubset(varname, "V_GDS4")) then
    infile_prefix = "ei.oper.an.pl.regn128uv"
else
    infile_prefix = "ei.oper.an.pl.regn128sc"
end if

do imon = 1, 12
    ;get indir and list of files for this month
    yyyymm = (sprinti("%0.4i", iyear) + sprinti("%0.2i", imon))

    print("working on " + yyyymm)
    indir = (indir_root + "/" + yyyymm)

    files = systemfunc("ls " + indir + "/" + infile_prefix + "." + yyyymm + "*.nc") 
    fin    = addfiles (files, "r")   
    ListSetType (fin, "join") 
    ; no record dimension in the 6-hourly file, need to use this option instead of
    ; default "cat"
    
    if(isfirst) then 
    ;for the very first loop, get lat and lon and pressure arrays
        plev = fin[0]->lv_ISBL0  ;hPa
        g4_lat = fin[0]->g4_lat_1 
        g4_lon = fin[0]->g4_lon_2      
        iptop = closest_val(ptop,plev)  
        ipbot = closest_val(pbot,plev)  
        ipind = ispan(iptop,ipbot,1)
        nplev = dimsizes(ipind)
        plev_out = plev(ipind)
        ;create output variables
        outvar = new((/ndays, nplev, nlat_g4,nlon_g4/),float) ;

    end if

    ;read in the variable and average to daily values
    invar =fin[:]->$varname$(:,ipind,:,:)
    dimsizein = dimsizes(invar)
    ntin = dimsizein(0)
    hred = hrst + ntin -1
       
    intime= hours(hrst:hred)

    invar!0 = "time"
    invar&time = intime
    
    if(any(ismissing(invar))) then
        print("the variable contains some missing values. Beware.")
    end if
    
    itemp  = calculate_daily_values(invar,"avg",0, False)
    dimsizeout = dimsizes(itemp)
    ntout = dimsizeout(0)
    dayed = dayst + ntout -1
    outvar(dayst:dayed,:,:,:) = itemp

    delete(invar)
    
    ;delete scalar input files
    delete(files)
    delete(fin)

    ;update starting time indices
    hrst = hred+1
    dayst = dayed +1
    
    ;clean up month-dependent array variables

    delete(intime)
    delete(itemp)
    isfirst = False
    
    ;save data for each month to be consistent with the RWB program in another script
    ;probably after time filtering
    
end do
print("end of month loop")

;printVarSummary(outvar)
;istat = stat_dispersion(outvar , dopt )

;remove unecessary attributes
delete(outvar@initial_time)
delete(outvar@forecast_time_units)
delete(outvar@forecast_time)
delete(outvar@parameter_number)
delete(outvar@parameter_table_version)
delete(outvar@gds_grid_type)
delete(outvar@level_indicator)

;----------------------------------------------------------------------
; Save in a netCDF file 
;----------------------------------------------------------------------
; Output file name
filo = ("ei.oper.an.pl.regn128_" + varname + "_" + ptop + "-" + pbot + \
        "hPa_day_ERAI_g4_" + iyear + ".nc")   
 
print("writing " + outdir + "/" +   filo + "...")

system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
fout  = addfile (outdir + "/" + filo, "c")  ; open output file
; explicitly declare file definition mode. Improve efficiency.
;===================================================================
setfileoption(fout,"DefineMode",True)

; create global attributes of the file
;===================================================================
fAtt               = True            ; assign file attributes
;fAtt@source_file   = infile
fAtt@Conventions   = "None"   
fAtt@creation_date = systemfunc ("date")        
fileattdef( fout, fAtt )            ; copy file attributes   

;===================================================================
; predefine the coordinate variables and their dimensionality
; Note: to get an UNLIMITED record dimension, we set the dimensionality
; to -1 (or the actual size) and set the dimension name to True.
;===================================================================	 
dimNames = (/"time","lv_ISBL0","g4_lat_1", "g4_lon_2"/)  
dimSizes = (/-1, nplev, nlat_g4,  nlon_g4/) 
dimUnlim = (/True, False, False, False/) 

filedimdef(fout,dimNames,dimSizes,dimUnlim)
;===================================================================
; predefine the the dimensionality of the variables to be written out
filevardef(fout, "time"  ,typeof(time),getvardims(time))                          
filevardef(fout, "g4_lat_1"  ,typeof(g4_lat),getvardims(g4_lat))                          
filevardef(fout, "g4_lon_2"  ,typeof(g4_lon),getvardims(g4_lon)) 
filevardef(fout, "lv_ISBL0"  ,typeof(plev_out),getvardims(plev_out))                          
filevardef(fout, varname  ,typeof(outvar),getvardims(outvar))    

;===================================================================
; Copy attributes associated with each variable to the file
; All attributes associated with each variable will be copied.
;====================================================================
filevarattdef(fout,"time" ,time)    
filevarattdef(fout,"g4_lat_1" ,g4_lat)         ; copy lat attributes
filevarattdef(fout,"g4_lon_2" ,g4_lon)         ; copy lon attributes
filevarattdef(fout,"lv_ISBL0" ,plev_out) 
filevarattdef(fout,varname ,outvar)                   

; explicitly exit file definition mode. **NOT REQUIRED**
;===================================================================
setfileoption(fout,"DefineMode",False)

;===================================================================
; output only the data values since the dimensionality and such have
; been predefined. The "(/", "/)" syntax tells NCL to only output the
; data values to the predefined locations on the file.
;====================================================================
fout->time   = (/time/)
fout->g4_lat_1   = (/g4_lat/)
fout->g4_lon_2   = (/g4_lon/) 
fout->lv_ISBL0        = (/plev_out/) 
fout->$varname$        = (/outvar/)
