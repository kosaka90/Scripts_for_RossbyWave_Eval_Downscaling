;----------------------------------------------------------------------
; postprocess_6hour_v3-2.ncl
; Koichi Sakaguchi
; Convert raw CAM-MPAS outputs to FACETS archive format
;----------------------------------------------------------------------
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_code.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_csm.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/contributed.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/esmf/ESMF_regridding.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"
load "/global/u1/k/ksa/NCL/ncl_FACETS/mynclfunc_FACETS.ncl"

;this script follows nco_average2day.sh, which averaged selected variables to sub-daily output to
;daiily mean values
begin
    ;;;; input parameters ;;;;;
    facetsgrid = "NAM-22"
    modelgrid = "mp137218a"
    modelname = "cam54-MPAS4"
    iexp   = "evaluation" ;experiment type" eval for reanalysis-data forcing,or rcp85 for the future 
    drvdata = "ERAINT"
    icase = "cammpas"  ; model outputs, cam or clm 
    runcase= "mp137218a_prod05_FA54"
    varlist = (/"tas"/); (/"tas","pr"/), tasmax

    ;iyear = 1990; input parameter in the shell script run_ncl_loop.sh

end

print(varlist)
nvar = dimsizes(varlist)

;---Specify the in/output directories ;;;;;
if(.not. ismissing(str_match(varlist,"tas")))
    print("reading the h1 hitstory file")
    dirin =   ("/pscratch/sd/k/ksa/simulation/FACETS/" + runcase + "/run")
    diro =  ("/pscratch/sd/k/ksa/simulation/FACETS/" + runcase + "/day")
    ihist = "h1"
end if

	
;; output file global attributes
fAtt               = True            ; assign file attributes
fAtt@contact = "Koichi Sakaguchi, KoichiSakaguchi@pnnl.gov"
fAtt@frequency = "daily"
fAtt@institution = "Pacific Northwest National Laboratory"
fAtt@institute_id = "PNNL"
fAtt@model_id = modelname
fAtt@project_id = "FACETS"
fAtt@domain = facetsgrid
fAtt@CESMcase = runcase
idate = systemfunc("date -u '+%Y-%m-%d-%T%Z'")
fAtt@creation_date = idate
fAtt@Conventions = "CF-1.6"

;outut dimension
;assume the output is 2D variable; time and column
dimNames = (/"time", "ncol"/)  
dimUnlim = (/True , False/) 
	   
;check number of files
fils = systemfunc ("ls " + dirin  + "/" + runcase + ".cam." + ihist + "." + iyear +  "-*.nc")

nfile = dimsizes(fils)

if(ihist .eq. "h1") then
    ;append last file of the previous year and first file of the next year
    ;due to my stupid 5-day record per file setting for the 100-25km historical simulation
    if(iyear .gt. 1990) then
        lastyr = iyear -1
        lastyfils = systemfunc ("ls " + dirin  + "/" + runcase + ".cam." + ihist + "." + lastyr +  "-12-2*.nc")
        nlastf = dimsizes(lastyfils)
        fils := array_append_record(lastyfils(nlastf-1),fils, 0)
    end if
    
    if(iyear .lt. 2010) then
        nextyr= iyear +1
        nextfils = systemfunc ("ls " + dirin  + "/" + runcase + ".cam." + ihist + "." + nextyr +  "-01-0*.nc")
        fils := array_append_record(fils,nextfils(0), 0)
    end if
else
    if(nfile .ne. 365) then
        print("only " + nfile + " files are found for year " + iyear)
        print("skipping to the next year")
        exit
    end if
end if

fin    = addfiles (fils, "r")   
time = fin[:]->time
    
if(ihist .eq. "h1") then
; get time index for the beginning and ending of iyear
    TIME    = cd_calendar(time, 0)          ; type float 
    calyear    = toint( TIME(:,0) )
    tind = ind(calyear .eq. iyear)
    itst = tind(0)
    ited = tind(dimsizes(tind)-1) 
    time := time(itst:ited)
end if

lat = fin[0]->lat
lon = fin[0]->lon
isfirst = True

do iv = 0, nvar-1 ;; variable loop -----
	outvarname = varlist(iv)
    needp = False
	print("concatenating " + outvarname + " files" + " for year " + iyear)
	iout = varname_CORDEXtoCESM(outvarname)
	cesmvarname = iout(0)
    

    if(ihist .eq. "h1") then
        x = fin[:]->$cesmvarname$(itst:ited,:)
    
    else
        x = fin[:]->$cesmvarname$
    
    end if

    
    if(isfirst) then
        dsize = dimsizes(x)
        ndim_var = dimsizes(dsize)
        nt = dsize(0)
        ncol = dsize(1)
        isfirst = False
    end if
	;----------------------------------------------------------------------
	; set up the output file
	;----------------------------------------------------------------------
	; Output file name
	; "raw" in the filename indicates no bias-correction is made
	filo = (outvarname + "_" + modelgrid  + "_" + drvdata + "_" + iexp  \
			+ "_r1i1p1_PNNL_CAMMPAS_day_" + iyear + ".nc")

	print("writing " + diro + "/" +  filo + "...")

	system("/bin/rm -f " + diro + "/" +  filo)    ; remove if exists
	fout  = addfile (diro +  "/" + filo, "c")  ; open output file

	; explicitly declare file definition mode. Improve efficiency.
	;===================================================================
	setfileoption(fout,"DefineMode",True)

	; set global attributes of the file
	;===================================================================
	fileattdef( fout, fAtt )            ; copy file attributes   

	;===================================================================
	; predefine the coordinate variables and their dimensionality
	; Note: to get an UNLIMITED record dimension, we set the dimensionality
	; to -1 (or the actual size) and set the dimension name to True.
	;===================================================================   
    dimSizes = (/-1 , ncol/) 
	   
	filedimdef(fout,dimNames,dimSizes,dimUnlim)

	;===================================================================
	; predefine the the dimensionality of the variables to be written out
	filevardef(fout, "time" ,typeof(time),getvardims(time))         
	filevardef(fout, "lat" ,typeof(lat),getvardims(lat))                      
	filevardef(fout, "lon" ,typeof(lon),getvardims(lon))                      
	filevardef(fout, outvarname ,typeof(x)  ,getvardims(x))    

	;===================================================================
	; Copy attributes associated with each variable to the file
	; All attributes associated with each variable will be copied.
	;====================================================================
	filevarattdef(fout,"time" ,time)                    ; copy time attributes
    filevarattdef(fout,"lat" ,lat)                    
	filevarattdef(fout,"lon" ,lon)                    
	filevarattdef(fout,outvarname,x)               ; copy the variable attributes

	; explicitly exit file definition mode. **NOT REQUIRED**
	;===================================================================
	setfileoption(fout,"DefineMode",False)

	;===================================================================
	; output only the data values since the dimensionality and such have
	; been predefined. The "(/", "/)" syntax tells NCL to only output the
	; data values to the predefined locations on the file.
	;====================================================================
	fout->time   = (/time/) 
	fout->lat   = (/lat/) 
	fout->lon   = (/lon/) 
	fout->$outvarname$   = (/x/)  

	delete([/filo, x, outvarname, iout/])
	delete(fout)

end do
