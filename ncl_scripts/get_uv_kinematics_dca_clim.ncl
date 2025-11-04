load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_code.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_csm.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/contributed.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"

;;;;; Inputs ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;edit these parameters
; simulation identifier ("case" in CESM framework), I use this to organize data
icase = "dca01" 
refcase = "ERAI"
igrid="cmip6_256x512"
raw_res="NAM-22"  ;"NAM-22" ;"ERA_g4" ;overwritten below for different cases
idrv = "ERAINT"   ;e.g., "ERAINT" ,  "MPI-ESM-LR", "HadGEM2-ES" 
;use "historical" or "rcp85" etc. for host GCMs 
iseason="JJA"  
ifreq = "yseas"
plev = 200
styr=2010
edyr=2010
ensid = "r1i1p1"
stats_type = "avg" ; "max","min","sum"; see NCL function calculate_daily_values
;if not specified, the script uses older version of climatology files

cutoffshwn = 63;  11 or 10 closest (in terms of RMSE) to Yanjie Li's example data 

;----------------------
dopt = True
dopt@PrintStat = True

erad = 6.37122e06  ; Earth radius in m
PI  = get_pi("float" ) 

;input directory ---------------------------
inputcase = icase
nam_res = "NAM-22"
if(icase .eq. "cammpas" )then
    raw_res = "mp137218a" ;overwrite
    inputcase = "mp137218a_prod05_FA54"
end if
if(icase .eq. "ERAI" )then
      raw_res = "ERAI_g4" ;overwrite
      nam_res = raw_res
end if
if(icase .eq. "MPI-ESM-LR" )then
      raw_res = "MPI-ESM-LR" ;overwrite
end if
if(icase .eq. "HadGEM2-ES" )then
      raw_res = "HadGEM2-ES_2deg" ;overwrite
end if

;In/output file name ----------------------
;indir_root = ("/global/cfs/cdirs/m2637/ksa/" + inputcase)
;indir = (indir_root + "/" + ifreq + "/" + igrid)
indir = ("/pscratch/sd/k/ksa/simulation/FACETS/climdata/" + ifreq + "/" + igrid)

uname = ("ua" + plev)
vname = ("va" + plev)

seasons = (/"DJF","MAM","JJA","SON"/)
tind = str_match_ind(seasons,iseason)

if(idrv .eq. "ERAINT") then
    drv_str = "ERAINT"
    ;iexp = "evaluation"
else if(idrv .eq. "MPI-ESM-LR") then
    drv_str = ("MPI-M-" + str_upper(idrv))
    ;iexp = "historical"
else if(idrv .eq. "HadGEM2-ES") then
    drv_str = ("MOHC-" + idrv)
    ;iexp = "historical"
else
    drv_str = idrv
    ;iexp = "evaluation"
end if
end if
end if

clim_yrs = (styr + "-" + edyr)

if(icase .eq. "regcm4") .or. (icase .eq. "wrf")then
    ;clim_yrs = (styr + "01-" + edyr + "12")
       
    ufile = (uname + "_" + icase + "_" +  raw_res + "_" + idrv + "_" +   \
            ifreq + "_" + clim_yrs + "_" + igrid + ".nc")
    vfile = (vname + "_" + icase + "_" +  raw_res + "_" + idrv + "_" +   \
             ifreq + "_" + clim_yrs + "_" + igrid + ".nc")


    ;read in reference wind fields from ERAI 
    if(plev .eq. 200) then
        ref_ufile = (uname + "_ERAI_ERAI_g4_ERAINT_" + iseason + \
                   "_" + clim_yrs + "_" + igrid + ".nc")
        ref_vfile = (vname + "_ERAI_ERAI_g4_ERAINT_" + iseason + \
               "_" + clim_yrs + "_" + igrid + ".nc")
    else
        reffile =("ei.moda.an.pl.regn128uv_"+ iseason + "_1980_2010_climo_" + igrid + ".nc")

    end if
    
           
else
    if(icase .eq. "cammpas") then
        styr = 1990
        clim_yrs = (styr + "-" + edyr)
    end if
    
    tind = 0
    ufile = (uname + "_" + icase + "_" +  raw_res + "_" + idrv + "_" + iseason + \
               "_" + clim_yrs + "_" + igrid + ".nc")
    vfile = (vname + "_" + icase + "_" +  raw_res + "_" + idrv + "_" + iseason + \
           "_" + clim_yrs + "_" + igrid + ".nc")
    
end if
    
; output directory
outdir = indir

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

if(icase .eq. "ERAI") then
    
    
    if(plev .eq. 200) then
        uf    = addfile ((indir + "/" + ufile), "r")  
        lat =uf->latitude  
        lat!0 = "lat"
        lon =uf->longitude  
        lon!0 = "lon"
        
        uave =uf->ua
        uave!0 = "lat"
        uave!1 = "lon"
        uave&lat = lat
        uave&lon = lon
        
        vf    = addfile ((indir + "/" + vfile), "r")   
        vave = vf->va
        copy_VarCoords(uave,vave)
        
        delete([/uf,vf/])
        
    else
        uf    = addfile ((indir + "/" + ufile), "r")   
        pp = uf->plev
        ip = closest_val(plev*100,pp)   ;need to be in Pa, not hPa
        uave =uf->ua(0,ip,:,:)
        vave =uf->va(0,ip,:,:)
        lon = uf->lon
        lat = uf->lat
        
        delete(uf)

    end if
        
    
else

    uf    = addfile ((indir + "/" + ufile), "r")   
    uave =uf->$uname$(tind,:,:)
    lon = uf->lon
    lat = uf->lat
    
    vf    = addfile ((indir + "/" + vfile), "r")   
    vave = vf->$vname$(tind,:,:)

    delete([/uf,vf/])


    ;printVarSummary(uave)
    ;istat = stat_dispersion(uave , dopt )     
    ;Fill the missing values outside the regional domain with ERAI data
    if((icase .eq. "wrf") .OR. (icase .eq. "regcm4")) then
        ;replace missing value attributes with _FillValue
        if(plev .eq. 200) then
            uf    = addfile ((indir + "/" + ref_ufile), "r")   
            uref =uf->ua
            uref!0 = "lat"
            uref!1 = "lon"
            uref&lat = lat
            uref&lon = lon
            
            vf    = addfile ((indir + "/" + ref_vfile), "r")   
            vref = vf->va
            copy_VarCoords(uref,vref)
            
            delete([/uf,vf/])
    
        else
            reff    = addfile ((indir + "/" + reffile), "r") 
            pp = reff->plev
            ip = closest_val(plev*100,pp)  ;need to be in Pa, not hPa
            uref =reff->ua(0,ip,:,:)
            vref =reff->va(0,ip,:,:)
            delete(reff)

        end if
    
    
        uave@_FillValue = default_fillvalue(typeof(uave))
        uave = where(uave .eq. uave@missing_value, default_fillvalue(typeof(uave)),uave)
        delete(uave@missing_value)      ; not necessary, just cleaning up
        
        vave@_FillValue = default_fillvalue(typeof(vave))
        vave = where(vave .eq. vave@missing_value, default_fillvalue(typeof(vave)),vave)
        delete(vave@missing_value)      
        
        ;create domain mask
        imask =  new(dimsizes(uave),"integer")
        imask = where( ismissing(uave), 0, 1)  ; The default missing value 
        imask@long_name = "mask for the regional model domain:1 = model domain, 0 = outside the domain"
        
        print("filling in u and v outside the " + icase + " domain")
        uave = where(ismissing(uave), uref, uave)
        vave = where(ismissing(vave), vref, vave)
    end if
    
end if

nlat = dimsizes(lat)
nlon = dimsizes(lon)


if(.not. isvar(uave@_FillValue))then
    print("assigning _FillValue attribute to uave")
    uave@_FillValue = default_fillvalue(typeof(uave))
    vave@_FillValue = default_fillvalue(typeof(vave))
end if


if(.not. isvar(uave@units))then
    print("assigning units attribute to uave")
    uave@units = "m/s"
    vave@units = "m/s"
end if

if(cutoffshwn .gt. 0) then

    ; since we want to see the base state, spatially smooth as we do for
    ; the base state for W vector and ray tracing
    ; but too smooth to diagnose stationary wavenumber differences...
    coef = vhaeC (uave,vave)  
    coefsize = dimsizes(coef)
    nn = coefsize(1)
    mm = coefsize(2)
    imm = (nlon+2)/2  ; mm should be this value...
    
    Tcoef = coef
    Tcoef = 0.
    
    Tcoef(0:1,:,:) = tri_trunC (coef(0:1,:,:),cutoffshwn)  ; U component
    Tcoef(2:3,:,:) = tri_trunC (coef(2:3,:,:),cutoffshwn)  ; V component
    uvsm = vhseC ( Tcoef,nlon)
    
    uave = (/uvsm(0,:,:)/)
    vave = (/uvsm(1,:,:)/)
    
    uave@shaeC = ("smoothed using tri_trunC with cutoff wave number of " + cutoffshwn)     
    vave@shaeC = ("smoothed using tri_trunC with cutoff wave number of " + cutoffshwn)
    
    delete([/Tcoef, uvsm, coef/])     

end if


; calculate kinematic and Rossby-wave relevant variables from U and V -------------
; stream function and velocity potential
sfvp  = uv2sfvpF (uave,vave)             ; u,v ==> stream function + velocity pot
sf = sfvp(0,:,:)
vp = sfvp(1,:,:)

delete(sfvp)

copy_VarMeta(uave,sf)
sf@units = "m2/s"
sf@long_name = "stream function"
sf@standard_name = sf@long_name 
copy_VarMeta(sf,vp)
vp@long_name = "velocity potential"
vp@standard_name = vp@long_name 

;rotational and divergent wind
ud = uave
vd = vave
ud@long_name = "zonal divergent wind "
vd@long_name = "meridional divergent wind"

ur = uave
vr = vave
ur@long_name = "zonal rotational wind "
vr@long_name = "meridional rotational wind"

;approach 1: use dv2uvf and vr2uvf
if(False) then
    ; divergent and rotational winds, via vorticity and divergence
    ; https://www.ncl.ucar.edu/Applications/wind.shtml
    div = uv2dvF_Wrap(uave,vave)
    vor = uv2vrF_Wrap(uave,vave)

    dv2uvf(div,ud,vd)
    vr2uvf(vor,ur,vr)
else
   ; use sfvp2uvf
   zdummy = sf
   zdummy(:,:) = 0.0
   sfvp2uvf(sf,zdummy,ur,vr)
   sfvp2uvf(zdummy,vp,ud,vd)
end if


; for Rosby wave analysis, get stationary zonal wavenumber Ks
; e.g., Karoly (1983) and Hoskins and Ambrizzi (1993)
; Need vorticity and the meridional gradient of 
; vorticity 

; divergence and vorticity
div = uv2dvF_Wrap(uave,vave)
vor = uv2vrF_Wrap(uave,vave)

;absolute vorticity
cor = coriolis_param(tofloat(lat))
  
absvor = vor + conform(vor,cor,0)

copy_VarMeta(vor,absvor)
absvor@long_name = "base state (smoothed) absolute vorticity"

;gradient of absolute vorticity
betam = absvor
betaz = absvor
gradsf (absvor, betaz, betam)   
;gradLatLon = grad_latlon_cfd(absvor, lat, lon, True, False)
;betam = gradLatLon[0]
;delete(vor@standard_name)

betam@long_name = "meridional gradient of base state absolute vorticity"
betam@units = "1/sm"

betaz@long_name = "zonal gradient of base state absolute vorticity"
betaz@units = "1/sm"

;ibeta = beta_dfdy_rossby(tofloat(lat),False)
;the Rossby parameter [beta=df/dy] which is the meridional variation of the Coriolis parameter.

;get stationary wavenumber
;printVarSummary(uave)
uainv = uave
uainv = 1. / where(uave.ne.0, uave ,default_fillvalue(typeof(uave)))
uainv@long_name = "1/U"
print("inverse of base state U wind:")
istat = stat_dispersion(uainv , dopt )   

delete(istat)
istat = stat_dispersion(betam , dopt )   

bxu  = uave
;the imaginary number of wavenumber (argument in sqrt < 0) is made missing
bxu = where((betam*uainv) .gt.0, (betam*uainv) ,default_fillvalue(typeof(uave))) 
bxu@long_name = "Bm x 1/U" 
;Or try absolute value of Bm, without the missing values caused by negative Bm
;bxu = where((abs(betam)*uainv) .gt.0, (abs(betam)*uainv) ,default_fillvalue(typeof(uave))) 
;bxu@long_name = "abs(Bm) x 1/U"

printVarSummary(bxu)
delete(istat)
istat = stat_dispersion(bxu , dopt )

;stationary wave number under zonally homogenious background wind (locally ignore zonal change)
Ks = uave
Ks  = erad*sqrt(bxu) ;need to multiply by the radius of the Earth 
;because Rossby wave community uses wavenumber as # of wavelengths per earth
;circumference of a great circle (i.e., not 2pi/L but 2piR/L)

Ks@long_name = "stationary wavenumber from base state"
Ks@units = "unitless" ; "1/m", normalized by Earth radius

delete(istat)
istat = stat_dispersion(Ks , dopt )   

if((icase .eq. "wrf") .OR. (icase .eq. "regcm4")) then
    copy_VarCoords(uave,imask)
end if

;Stationary wavenumber under zonally varying background
;equation 13 in Li et al., 2015, JAS
; with three values of wavenumber vector angles
;tanbeta = betam/betaz ;slope of the absolute vorticity
;or use different definition
;https://spatialanalysisonline.com/HTML/gradient__slope_and_aspect.htm
tanbeta = sqrt(betam^2 + betaz^2)

sfdy = sf
sfdx = sf
gradsf (sf, sfdx, sfdy)   
;tangamma = sfdy/sfdx
tangamma = sqrt(sfdx^2 + sfdy^2)
;istat = stat_dispersion(tanbeta , dopt )   
;istat = stat_dispersion(tangamma , dopt )   
d2r  = get_d2r("float" )


rws1 = -absvor*div
rws2 = - (ud*betaz + vd*betam)

copy_VarMeta(uave,rws1)
rws1@long_name = "vortex streching of vorticity by divergence"
rws1@units = "s**-2"

copy_VarMeta(uave,rws2)
rws1@long_name = "advection of vorticity by divergent winds"
rws1@units = "s**-2"

rws = rws1
rws = rws1 + rws2
rws@long_name = "total Rossby wave source (RHS of equation 2 in Nie et al., 2019 or equation 1 in Fuentes-Franco et al., 2022"

;vorticity advection
vor_adv = uave
vor_adv = - (ur*betaz + vr*betam)
vor_adv@long_name = "vorticity advection by rotational winds (2nd term of LHS in eqn.5 in Sardeshmukh and Hoskins 1988"
vor_adv@units = "s**-2"

;----------------------------------------------------------------------
; Save in a netCDF file 
;----------------------------------------------------------------------
; create global attributes of the file

fAtt               = True            ; assign file attributes
;fAtt@source_file   = infile
fAtt@Conventions   = "None"   
fAtt@creation_date = systemfunc ("date")   
fAtt@script   = "get_uv_kinematics_dca_clim.ncl"   

if(cutoffshwn .gt. 0) then
    filo = ("kinematics" + plev  + "_sm" + cutoffshwn + "_" + icase + "_" + nam_res +  "_" + idrv  \
       + "_" + iseason + "_" +  styr + "-" + \
        edyr +  "_" + igrid + ".nc")    
        fAtt@filter = ("U V winds smoothed first bytri_trunC with cutoff wave number of " + cutoffshwn)

else
    filo = ("kinematics" + plev  + "_" + icase + "_" + nam_res +  "_" + idrv  \
       + "_" + iseason + "_" +  styr + "-" + \
        edyr +  "_" + igrid + ".nc")    
end if
print("writing " + outdir + "/" + filo + "...")

system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
fout  = addfile (outdir + "/" + filo, "c")  ; open output file
; explicitly declare file definition mode. Improve efficiency.
;===================================================================
setfileoption(fout,"DefineMode",True)
 
fileattdef( fout, fAtt )            ; copy file attributes   

;===================================================================
; predefine the coordinate variables and their dimensionality
; Note: to get an UNLIMITED record dimension, we set the dimensionality
; to -1 (or the actual size) and set the dimension name to True.
;===================================================================    
dimNames = (/"lat", "lon"/)  
dimSizes = (/nlat,  nlon/) 
dimUnlim = (/False, False/) 

filedimdef(fout,dimNames,dimSizes,dimUnlim)
;===================================================================
; predefine the the dimensionality of the variables to be written out
filevardef(fout, "lat"  ,typeof(lat),getvardims(lat))                          
filevardef(fout, "lon"  ,typeof(lon),getvardims(lon)) 
filevardef(fout, "ua"  ,typeof(uave),getvardims(uave))                          
filevardef(fout, "va"  ,typeof(vave),getvardims(vave))    
filevardef(fout, "sf"  ,typeof(sf),getvardims(sf))                          
filevardef(fout, "vp"  ,typeof(vp),getvardims(vp))  
filevardef(fout, "vor"  ,typeof(vor),getvardims(vor))   
filevardef(fout, "absvor"  ,typeof(absvor),getvardims(absvor))   
filevardef(fout, "betam"  ,typeof(betam),getvardims(betam))     
filevardef(fout, "betaz"  ,typeof(betaz),getvardims(betaz))                                               
filevardef(fout, "div"  ,typeof(div),getvardims(div))  
filevardef(fout, "ud"  ,typeof(ud),getvardims(ud))                          
filevardef(fout, "vd"  ,typeof(vd),getvardims(vd)) 
filevardef(fout, "ur"  ,typeof(ur),getvardims(ur))                          
filevardef(fout, "vr"  ,typeof(vr),getvardims(vr)) 
filevardef(fout, "rws1"  ,typeof(rws1),getvardims(rws1))                          
filevardef(fout, "rws2"  ,typeof(rws2),getvardims(rws2)) 
filevardef(fout, "rws"  ,typeof(rws),getvardims(rws)) 
filevardef(fout, "vor_adv"  ,typeof(vor_adv),getvardims(vor_adv)) 
filevardef(fout, "Ks"  ,typeof(Ks),getvardims(Ks)) 

if(icase .eq. "regcm4") .or. (icase .eq. "wrf")then
     filevardef(fout, "domain_mask"  ,typeof(imask),getvardims(imask)) 
end if
;===================================================================
; Copy attributes associated with each variable to the file
; All attributes associated with each variable will be copied.
;====================================================================
filevarattdef(fout,"lat" ,lat)                     ; copy lat attributes
filevarattdef(fout,"lon" ,lon)                     ; copy lon attributes
filevarattdef(fout,"ua" ,uave)                    
filevarattdef(fout,"va" ,vave) 
filevarattdef(fout,"sf" ,sf)                   
filevarattdef(fout,"vp" ,vp) 
filevarattdef(fout,"ud" ,ud)                    
filevarattdef(fout,"vd" ,vd) 
filevarattdef(fout,"div" ,div)                   
filevarattdef(fout,"vor" ,vor) 
filevarattdef(fout,"absvor" ,absvor)                   
filevarattdef(fout,"betam" ,betam) 
filevarattdef(fout,"betaz" ,betaz) 
filevarattdef(fout,"ur" ,ur)                    
filevarattdef(fout,"vr" ,vr)  
filevarattdef(fout,"rws1" ,rws1)                    
filevarattdef(fout,"rws2" ,rws2) 
filevarattdef(fout,"rws" ,rws) 
filevarattdef(fout,"vor_adv" ,vor_adv) 
filevarattdef(fout,"Ks" ,Ks) 


if(icase .eq. "regcm4") .or. (icase .eq. "wrf")then
 filevarattdef(fout,"domain_mask" ,imask) 
end if
; explicitly exit file definition mode. **NOT REQUIRED**
;===================================================================
setfileoption(fout,"DefineMode",False)

;===================================================================
; output only the data values since the dimensionality and such have
; been predefined. The "(/", "/)" syntax tells NCL to only output the
; data values to the predefined locations on the file.
;====================================================================
fout->lat    = (/lat/)
fout->lon   = (/lon/) 
fout->ua        = (/uave/) 
fout->va        = (/vave/)
fout->sf        = (/sf/) 
fout->vp        = (/vp/)
fout->vor        = (/vor/) 
fout->div        = (/div/)
fout->absvor        = (/absvor/) 
fout->betam        = (/betam/)
fout->betaz        = (/betaz/)
fout->ud        = (/ud/) 
fout->vd        = (/vd/)
fout->ur        = (/ur/) 
fout->vr        = (/vr/)
fout->rws1        = (/rws1/) 
fout->rws2        = (/rws2/)
fout->rws        = (/rws/)
fout->vor_adv        = (/vor_adv/)
fout->Ks        = (/Ks/)
if(icase .eq. "regcm4") .or. (icase .eq. "wrf")then
 fout->domain_mask        = (/imask/)
end if
 