load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_code.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_csm.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/contributed.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"

;;;;; Inputs ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;edit these parameters
; simulation identifier ("case" in CESM framework), I use this to organize data
icase = "regcm4" ;"regcm4","wrf","cam-mpas","ERAI","MPI-ESM-LR"
igrid="cmip6_256x512"
raw_res="NAM-22" ;"NAM-22", "ERAI_g4" for ERAI, mp137218a etc. for cam-mpas
idrv = "MPI-ESM-LR"
iexp="historical"  ;"evaluation"  "historical" or "rcp85"
styr="1980"
edyr="2010"
ensid = "r1i1p1"
ifreq="ymon"
;iseason=6
plev = "200"

;----------------------------------------
if(isinteger(iseason)) then
    iseason_str = sprinti("%0.2i", iseason)
else
    iseason_str = iseason
end if


timeind = 0
if(ifreq .eq. "yseason") then
    if(iseason_str .eq. "JJA") then
        timeind = 2
    end if
else
    if(icase .eq. "regcm4") .or. (icase .eq. "wrf") then    
        timeind = iseason-1
    end if
end if

;options for dispersion statistics function
dopt = True
dopt@PrintStat = True


;input directory  --------------------------
inputcase = icase
if(icase .eq. "cam-mpas" ) then
    if(raw_res .eq. "NAM-22") .OR. (raw_res .eq. "mp137218a") then
        inputcase = "mp137218a_prod05_FA54"
    end if
     
end if

indir = ("/global/cfs/cdirs/m2637/ksa/" + inputcase + "/" + ifreq + "/" + igrid)


;input file names
if(icase .eq. "ERAI") then    

    yrseason = (iseason_str + "_" + styr + iseason_str + "_" + edyr + iseason_str)
    if(iseason_str .eq. "JJA") then
        yrseason = (iseason_str + "_" + styr + "06_" + edyr + "08")
    end if
    
    uvfile = ("ei.moda.an.pl.regn128uv_" + yrseason + "_climo_" + igrid + ".nc")
    
else if(icase .eq. "cam-mpas") then
    uvarname = ("ua" + plev)
    ufile = (uvarname + "_" + raw_res + "_ECMWF-ERAINT_" + icase + "_" + iseason_str + "_"  \
            + styr + "-" + edyr + "_" + igrid + ".nc")
    vvarname = ("va" + plev)
    vfile = (vvarname + "_" + raw_res + "_ECMWF-ERAINT_" + icase + "_" + iseason_str + "_"  \
            + styr + "-" + edyr + "_" + igrid + ".nc")
    
else if(icase .eq. "MPI-ESM-LR") .or. (icase .eq. "HadGEM2-ES") then

    uvarname = ("ua" + plev)
            
    ufile =  (uvarname + "_" + icase + "_" +  idrv + "_" + ensid + "_" + iseason_str \
              + "_" +  styr + "01-" + edyr + "12_" + igrid + ".nc")
    
    vvarname = ("va" + plev)
    vfile = (vvarname + "_" + icase + "_" +  idrv + "_" + ensid + "_" + iseason_str \
              + "_" +  styr + "01-" + edyr + "12_" + igrid + ".nc")

else ;WRF or RegCM4    

    refdir = ("/global/cfs/cdirs/m2637/ksa/" + idrv + "/" + ifreq + "/" + igrid)
    ;the global wind fields from ERA-Interim is used to fill in the outside domain   
        
    ;processed model data, using clim_regriduv_dca.ncl
    uvarname = ("ua" + plev)
    ufile = (uvarname + "_" + icase + "_" + raw_res + "_" + idrv + "_" + iexp + "_" +  \
            ensid + "_" + ifreq + "_" + styr + "01-" + edyr + "12_" + igrid + ".nc")
    vvarname = ("va" + plev)
    vfile = (vvarname + "_" + icase + "_" + raw_res + "_" + idrv + "_" + iexp + "_" +  \
            ensid + "_" + ifreq + "_" + styr + "01-" + edyr + "12_" + igrid + ".nc") 
                
    ;if (icase .eq. "wrf") then 
;        uvarname = ("ua" + plev)
;        ufile = (uvarname + "_" + raw_res + "_ECMWF-ERAINT_evaluation_r1i1p1_NCAR-WRF_v3.5.1_" + ifreq + "_" \
;                + styr + "01-" + edyr + "12_" + igrid + ".nc")
;        vvarname = ("va" + plev)
;        vfile = (vvarname + "_" + raw_res + "_ECMWF-ERAINT_evaluation_r1i1p1_NCAR-WRF_v3.5.1_" + ifreq + "_" \
;                + styr + "01-" + edyr + "12_" + igrid + ".nc")    
;    else ;regcm4
;        uvarname = ("ua" + plev)
;        ufile = (uvarname + "_" + raw_res + "_ECMWF-ERAINT_evaluation_r1i1p1_ISU-RegCM4_v4.4-rc8_" + ifreq + "_" \
;                + styr + "01-" + edyr + "12_" + igrid + ".nc")
;        vvarname = ("va" + plev)
;        vfile = (vvarname + "_" + raw_res + "_ECMWF-ERAINT_evaluation_r1i1p1_ISU-RegCM4_v4.4-rc8_" + ifreq + "_" \
;                + styr + "01-" + edyr + "12_" + igrid + ".nc")        
;    end if
    
end if
end if
end if


; output directory
outdir = "/global/cfs/cdirs/m2637/ksa/ray/input"

; choose either 2D Fourier transform or Sherical harmonics to truncate the wind field 
; in wave numbers (retain only certain number of largerest-scale spectral components of U and V)

;spherical harmonics (recommended)
cutoffshwn = 11;  11 or 10 closest (in terms of RMSE) to Yanjie Li's example data 

; Foureir transform (set to -1 not to use it)
cutoffwn = -1  
; larger RMSE for U than triangular truncation with spherical harmonics
; slightly smaller RMSE for V, though, with wncutoff  = 5

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;for regional model outputs, read subset (each month) data and also the reference global 
; driver data (ERA-I or GCMs)
if((icase .eq. "wrf") .OR. (icase .eq. "regcm4")) then
    uf    = addfile ((indir + "/" + ufile), "r")   
    uave =uf->$uvarname$(timeind,:,:)

    delete(uf)

    vf    = addfile ((indir + "/" + vfile), "r")   
    vave = vf->$vvarname$(timeind,:,:)

    delete(vf)
    
    ;read in reference/driver data
    if(idrv .eq. "ERAI") then
        yrseason = (iseason_str + "_" + styr + iseason_str + "_" + edyr + iseason_str)
        if(iseason_str .eq. "JJA") then
            yrseason = (iseason_str + "_" + styr + "06_" + edyr + "08")
            timeind = 2
        end if
        
        reffile = ("ei.moda.an.pl.regn128uv_" + yrseason + "_climo_" + igrid + ".nc")
        
        reff    = addfile ((refdir + "/" + reffile), "r")  
        plev_ref = reff->plev
        pind = closest_val(stringtofloat(plev)*100.0,plev_ref)
        
        uref =reff->ua(0,pind,:,:)
        vref = reff->va(0,pind,:,:)
        
        lon = reff->lon
        lat = reff->lat
    
        delete(reff)

    else
        timeind = 0
        ;file name for the u variable
        ufile_ref = (uvarname + "_" + idrv + "_" + iexp + "_" + ensid + "_" + \
                    iseason_str + "_" + styr + "01-" + edyr + "12_" + igrid + ".nc") 

        uf_ref    = addfile ((refdir + "/" + ufile_ref), "r")  ;file handle
        uref =uf_ref->$uvarname$(0,:,:)  ;variable u
        
        delete(uf_ref)

        vfile_ref = (vvarname + "_" + idrv + "_" + iexp + "_" + ensid + "_" + \
                    iseason_str + "_" + styr + "01-" + edyr + "12_" + igrid + ".nc") 
        vf_ref    = addfile ((refdir + "/" + vfile_ref), "r")  
        vref = vf_ref->$vvarname$(0,:,:)
    
        lon = vf_ref->lon
        lat = vf_ref->lat
    
        delete(vf_ref)
        
    end if 
 
    

    ;Fill the missing values outside the regional domain with ERAI data
    uave = where(ismissing(uave), uref, uave)
  
    vave = where(ismissing(vave), vref, vave)
    

else if(icase .eq. "ERAI") then
    reff    = addfile ((indir + "/" + uvfile), "r")  
    plev_ref = reff->plev
    pind = closest_val(stringtofloat(plev)*100.0,plev_ref)
    
    uave =reff->ua(0,pind,:,:)
    lon = reff->lon
    lat = reff->lat

    vave = reff->va(0,pind,:,:)
    
    delete(reff)
    
else
    uf    = addfile ((indir + "/" + ufile), "r")   
    uave =uf->$uvarname$(timeind,:,:)

    delete(uf)

    vf    = addfile ((indir + "/" + vfile), "r")   
    vave = vf->$vvarname$(timeind,:,:)
    
    lon = vf->lon
    lat = vf->lat

    delete(vf)

end if
end if

;printVarSummary(uave)
;istat = stat_dispersion(uave , dopt )  

nlat = dimsizes(lat)
nlon = dimsizes(lon)

;; change the name of lat/lon coordinate to be the same as ERA40
uave!0 = "latitude"
uave!1 = "longitude"

vave!0 = "latitude"
vave!1 = "longitude"

lat!0 = "latitude"
lon!0 = "longitude"



;; spherical harmonics to smooth  ---------------------------
if(cutoffshwn .gt. -1) then
     
     coef = vhaeC (uave,vave)  ; unlike the description of the function (and shaeC for scalar functions)
     ; nn = mm 
     coefsize = dimsizes(coef)
     nn = coefsize(1)
     mm = coefsize(2)
     imm = (nlon+2)/2  ; mm should be this value...

     Tcoef = coef
     Tcoef = 0.

     Tcoef(0:1,:,:) = tri_trunC (coef(0:1,:,:),cutoffshwn)  ; U component
     Tcoef(2:3,:,:) = tri_trunC (coef(2:3,:,:),cutoffshwn)  ; V component
     uvsm = vhseC ( Tcoef,nlon)

     usm = uave
     vsm = vave
     usm = (/uvsm(0,:,:)/)
     vsm = (/uvsm(1,:,:)/)

     usm@shaeC = ("smoothed using tri_trunC with cutoff wave number of " + cutoffshwn)     
     vsm@shaeC = ("smoothed using tri_trunC with cutoff wave number of " + cutoffshwn)

     delete([/Tcoef, uvsm, coef/])     

;; 2D Fourier transform to smooth  ---------------------------
else if(cutoffwn .gt. -1) then
     ;;; U
     utaper = uave(longitude|:, latitude|:) ; copy the variable as rearranging the dimensions
     utaper = taper(utaper, 0.1, 0)         ; taper in the latitude (rightmost dimension)

     coef = fft2df (utaper(latitude|:, longitude|:))
     M = coef@M
     N = coef@N
     smcoef = coef
     smcoef(:,cutoffwn+1:M-1,cutoffwn+1:(N/2)) = 0.0  ; remove high-wave numbers

     delete([/utaper,coef/])

     usm =  fft2db(smcoef)
     copy_VarCoords (uave,usm)
     copy_VarAtts (uave, usm)
     usm@fft2df = ("smoothed using 2D FFT with cutoff wave number of " + cutoffwn)
     delete(smcoef)
     
     ;;; V
     vtaper = vave(longitude|:, latitude|:) ; copy the variable as rearranging the dimensions
     vtaper = taper(vtaper, 0.1, 0)         ; taper in the latitude

     coef = fft2df (vtaper(latitude|:, longitude|:))
     M = coef@M
     N = coef@N

     smcoef = coef
     smcoef(:,cutoffwn+1:M-1,cutoffwn+1:(N/2)) = 0.0  ; remove high-wave numbers

     delete([/vtaper,coef/])

     vsm =  fft2db(smcoef)
     copy_VarCoords (vave,vsm)
     copy_VarAtts (vave, vsm)
     vsm@fft2df = ("smoothed using 2D FFT with cutoff wave number of " + cutoffwn)
     delete(smcoef)
     
end if
end if

 ;----------------------------------------------------------------------
 ; Save in a netCDF file 
 ;----------------------------------------------------------------------
 ; Output file name
 if(isStrSubset(icase, "regcm") .or. isStrSubset(icase, "wrf") .or. \
    isStrSubset(icase, "mpas")) then
     filo = ("UVsmoothed_" + plev + "hPa_" + icase + "_" + raw_res + "_" + idrv + "_" + \
         styr + "-" + edyr + "_" + iseason_str + ".nc")    
 else
     filo = ("UVsmoothed_" + plev + "hPa_" + icase + "_" + raw_res + "_" + \
         styr + "-" + edyr + "_" + iseason_str + ".nc")  
 end if
 
 system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
 fout  = addfile (outdir + "/" + filo, "c")  ; open output file
 print("writing " + filo + "...")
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
 dimNames = (/"latitude", "longitude"/)  
 dimSizes = (/nlat,  nlon/) 
 dimUnlim = (/False, False/) 

 filedimdef(fout,dimNames,dimSizes,dimUnlim)
 ;===================================================================
 ; predefine the the dimensionality of the variables to be written out
 filevardef(fout, "latitude"  ,typeof(lat),getvardims(lat))                          
 filevardef(fout, "longitude"  ,typeof(lon),getvardims(lon)) 
 filevardef(fout, "uave"  ,typeof(uave),getvardims(uave))                          
 filevardef(fout, "vave"  ,typeof(vave),getvardims(vave))    
 if(cutoffwn .gt. -1 .OR. cutoffshwn .gt. -1) then
       filevardef(fout, "usm"  ,typeof(usm),getvardims(usm))                          
       filevardef(fout, "vsm"  ,typeof(vsm),getvardims(vsm))   
 end if

 ;===================================================================
 ; Copy attributes associated with each variable to the file
 ; All attributes associated with each variable will be copied.
 ;====================================================================
 filevarattdef(fout,"uave" ,uave)                    ; copy time attributes
 filevarattdef(fout,"vave" ,vave) 
 filevarattdef(fout,"latitude" ,lat)                     ; copy lat attributes
 filevarattdef(fout,"longitude" ,lon)                     ; copy lon attributes
 if(cutoffwn .gt. -1 .OR. cutoffshwn .gt. -1) then
     filevarattdef(fout,"usm" ,usm)                    ; copy time attributes
     filevarattdef(fout,"vsm" ,vsm) 
 end if

 ; explicitly exit file definition mode. **NOT REQUIRED**
 ;===================================================================
 setfileoption(fout,"DefineMode",False)

 ;===================================================================
 ; output only the data values since the dimensionality and such have
 ; been predefined. The "(/", "/)" syntax tells NCL to only output the
 ; data values to the predefined locations on the file.
 ;====================================================================
 fout->latitude    = (/lat/)
 fout->longitude   = (/lon/) 
 fout->uave        = (/uave/) 
 fout->vave        = (/vave/)
 if(cutoffwn .gt. -1 .OR. cutoffshwn .gt. -1) then
      fout->usm        = (/usm/) 
      fout->vsm        = (/vsm/)
 end if

 ; Use UVclim_netcdf2bin.f90 to converth the netcdf output. 
 ; OR
 ; Save directlt into a binary file below
 ; http://www.ncl.ucar.edu/Document/Functions/Built-in/fbindirwrite.shtml
 ; Did not work with the executable compiled by ifort. May work with that by gfortran
 ;----------------------------------------------------------------------

if(False) then
     ; U
     filo = "U_300hPa_JJA_clim.dat"    
     
     system("/bin/rm -f " + outdir + "/" + filo)    ; remove if exists
    
     do ilat=0,nlat-1
        fbindirwrite((outdir + "/" + filo),uave(ilat,:))
     end do


     filo = "V_300hPa_JJA_clim.dat"    
     system("/bin/rm -f " + outdir + "/" + filo)    ; remove if exists
     
     do ilat=0,nlat-1
        fbindirwrite((outdir + "/" + filo),vave(ilat,:))
     end do

end if
