;----------------------------------------------------------------------
; concat_pinterp_cammpas_day.ncl
; Koichi Sakaguchi
; Convert post-processed daily mean CAM-MPAS outputs to FACETS/NA-CORDEX format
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
    ;iyear = 1990; input parameter in the shell script run_ncl_loop.sh

    varlist = (/"ua200","va200","zg200"/)
end

print(varlist)
nvar = dimsizes(varlist)

;---Specify the in/output directories ;;;;;

print("reading post-processed h2 hitstory files")
dirin =   ("/pscratch/sd/k/ksa/simulation/FACETS/" + runcase + "/subday2day")
diro =  ("/pscratch/sd/k/ksa/simulation/FACETS/" + runcase + "/day")
ihist = "h2"

;pressure variable as a scalar
p200 = new(1,double,"No_FillValue")
p200 = 200.0
p200@long_name = "pressure" ;
p200@standard_name = "air pressure" ;
p200@units = "hPa" ;
p200@positive = "down" ;

iplev = tofloat(p200)
	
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
	   
;read pressure variable first
 ;check number of files
fils = systemfunc ("ls " + dirin  + "/PRESSURE_" +  runcase + ".cam." + ihist + "." + iyear +  "-*.nc")
nfile = dimsizes(fils)
fin    = addfiles (fils, "r")   
p = fin[:]->PRESSURE
p = p*0.01; convert to hPa
p@units = "hPa"
;also read in the time and other coordinate variables
time = fin[:]->time  ;use the same time and pressure variables for all variables 
lat = fin[0]->lat
lon = fin[0]->lon
dsize = dimsizes(p)
ndim_var = dimsizes(dsize)
nt = dsize(0)
nlev = dsize(1)
ncol = dsize(2)
       
delete([/fils, fin/])
 
isfirst = True

do iv = 0, nvar-1 ;; variable loop for the same time period (but separate files) -----
	outvarname = varlist(iv)
	print("concatenating " + outvarname + " files" + " for year " + iyear)
	iout = varname_CORDEXtoCESM(outvarname)
	cesmvarname = iout(0)
    needp  = True
    
    ;check number of files
    fils = systemfunc ("ls " + dirin  + "/" + cesmvarname + "_" +  runcase + ".cam." + ihist + "." + iyear +  "-*.nc")
    nfile = dimsizes(fils)
    fin    = addfiles (fils, "r")   
    
    if(needp) then 
        ;pressure interpolation
        itemp = fin[:]->$cesmvarname$
        itemp2 = linint1_n_Wrap (p,itemp,False,iplev,0,1)
        delete(itemp)
        x = rm_single_dims (itemp2)
        delete(itemp2)
    else
        x = fin[:]->$cesmvarname$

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
	;save a scalar coordinate for single-presure level variables
	if(isStrSubset(outvarname, "200")) then
		filevardef(fout, "p200"  ,typeof(p200),"ncl_scalar")
	end if

	;===================================================================
	; Copy attributes associated with each variable to the file
	; All attributes associated with each variable will be copied.
	;====================================================================
	filevarattdef(fout,"time" ,time)                    ; copy time attributes
    filevarattdef(fout,"lat" ,lat)                    
	filevarattdef(fout,"lon" ,lon)                    

	filevarattdef(fout,outvarname,x)               ; copy the variable attributes

	; attributtion for single-presure level variables
	if(isStrSubset(outvarname, "200")) then
		filevarattdef(fout, "p200"  ,p200)
	end if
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
	if(isStrSubset(outvarname, "200")) then
		fout->p200   = (/p200/) 
	end if

	delete([/fils, fin/])
	delete([/filo, x, outvarname, iout/])
	delete(fout)

end do
