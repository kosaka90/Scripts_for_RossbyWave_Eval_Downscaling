load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/cd_inv_string.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"
load "/global/common/software/m1867/NCL/ksa/KSA_functions.ncl"


indir_root="/global/cfs/projectdirs/m3522/cmip6/ERA-Interim/ei.oper.an.sfc.nc"

iyear = 1980
invarname = "2T_GDS4_SFC" ;"2T results in \ at the beginning of the output variable name"
stats_type = "avg" ; "avg", "max","min","sum"; see NCL function calculate_daily_values
;https://www.ncl.ucar.edu/Document/Functions/Contributed/calculate_daily_values.shtml


;--------------------------
dopt = True
dopt@PrintStat = True


;6-hourly time array to describe ERA-Interim raw data
hrStep = 6
cdopt = 0 
cdopt@return_type = "double"
cdopt@calendar = "standard"
tunits = "hours after 1979-01-01 00:00:00"

hours = get_timearray(iyear,iyear,hrStep,cdopt, tunits)

;daily time array to describe ERA-Interim raw data
hrStep = 24
tunits = "days after 1979-01-01 00:00:00"

time = get_timearray(iyear,iyear, hrStep,cdopt, tunits)
ndays = dimsizes(time)

;lat and lon dimension sizes
nlat_g4 = 256
nlon_g4 = 512

outdir = "/pscratch/sd/k/ksa/Obs/ERAI/6hr2day"

;create output variables
outvar = new((/ndays, nlat_g4,nlon_g4/),float) ;

isfirst = True

hrst = 0 ;time index counters
dayst = 0
;month loop for a given year
;imon = 1
do imon = 1, 12
    ;get indir and list of files for this month
    yyyymm = (sprinti("%0.4i", iyear) + sprinti("%0.2i", imon))

    print("working on " + yyyymm)
    indir = (indir_root + "/" + yyyymm)

    files = systemfunc("ls " + indir + "/ei.oper.an.sfc.regn128sc." + yyyymm + "*.nc") 
    fin    = addfiles (files, "r")   

    if(isfirst) then 
    ;for the very first loop, get lat and lon and pressure arrays
        g4_lat = fin[0]->g4_lat_0 
        g4_lon = fin[0]->g4_lon_1     
    end if

    ListSetType (fin, "join") 
    ; no record dimension in the 6-hourly file, need to use this option instead of
    ; default "cat"

    invar =fin[:]->$invarname$
    dimsizein = dimsizes(invar)
    ntin = dimsizein(0)
    hred = hrst + ntin -1
       
    intime= hours(hrst:hred)

    invar!0 = "time"
    invar&time = intime
    
    if(any(ismissing(invar))) then
        print("invar contains some missing values. Beware.")
    end if

    ;variable-dependent statistics
    itemp  = calculate_daily_values(invar,stats_type,0, False)

    dimsizeout = dimsizes(itemp)
    ntout = dimsizeout(0)
    dayed = dayst + ntout -1

    outvar(dayst:dayed,:,:) = itemp

    delete(invar)
    delete([/itemp/])

    ;update starting time indices
    hrst = hred+1
    dayst = dayed +1
    
    ;clean up month-dependent array variables
    delete(files)
    delete(fin)
    delete(intime)
    
    isfirst = False
    
end do
print("end of month loop")

g4_lat!0 = "g4_lat_1"
g4_lon!0 = "g4_lon_2"

outvar!1 = "g4_lat_1"
outvar!2 = "g4_lon_2"

if(any(ismissing(outvar))) then
    print("outvar contains some missing values. Beware.")
end if
  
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
outvarname = invarname 
if(outvarname .eq. "2T_GDS4_SFC")then
    outvarname = "TAS_GDS4_SFC"
end if

; Output file name
filo = ("ei.oper.an.sfc.regn128_" + outvarname + "_day_" + stats_type + "_ERAI_g4_" \
         + iyear + ".nc")   
 
system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
fout  = addfile (outdir + "/" + filo, "c")  ; open output file
print("writing " + filo + "...")
; explicitly declare file definition mode. Improve efficiency.
;===================================================================
setfileoption(fout,"DefineMode",True)

; create global attributes of the file
;===================================================================
fAtt               = True            ; assign file attributes
fAtt@script   = "concat_ERAI_sfc_daily.ncl"
fAtt@stats_type  = ("Daily " + stats_type)
fAtt@Conventions   = "None"   
fAtt@creation_date = systemfunc ("date")        
fileattdef( fout, fAtt )            ; copy file attributes   

;===================================================================
; predefine the coordinate variables and their dimensionality
; Note: to get an UNLIMITED record dimension, we set the dimensionality
; to -1 (or the actual size) and set the dimension name to True.
;===================================================================	 
dimNames = (/"time","g4_lat_1", "g4_lon_2"/)  
dimSizes = (/-1, nlat_g4,  nlon_g4/) 
dimUnlim = (/True, False, False/) 

filedimdef(fout,dimNames,dimSizes,dimUnlim)
;===================================================================
; predefine the the dimensionality of the variables to be written out
filevardef(fout, "time"  ,typeof(time),getvardims(time))                          
filevardef(fout, "g4_lat_1"  ,typeof(g4_lat),getvardims(g4_lat))                          
filevardef(fout, "g4_lon_2"  ,typeof(g4_lon),getvardims(g4_lon)) 
filevardef(fout, outvarname  ,typeof(outvar),getvardims(outvar))                                     

;===================================================================
; Copy attributes associated with each variable to the file
; All attributes associated with each variable will be copied.
;====================================================================
filevarattdef(fout,"time" ,time)    
filevarattdef(fout,"g4_lat_1" ,g4_lat)         ; copy lat attributes
filevarattdef(fout,"g4_lon_2" ,g4_lon)         ; copy lon attributes
filevarattdef(fout,outvarname ,outvar)                    
        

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
fout->$outvarname$        = (/outvar/) 

