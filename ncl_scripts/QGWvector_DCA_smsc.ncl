load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_code.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_csm.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/contributed.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"
load "/global/homes/k/ksa/NCL/ncl_DCA/mynclfunc_FACETS.ncl"
load "/global/common/software/m1867/NCL/ksa/KSA_functions.ncl"

;; calculate W vector in Takaya and Nakamura 2001, JAS
;; their equation C5 (on P coordinate) but with some factors in eq (38) for spherical coordinates
; need a series of input files processed by the following ncl scripts
;for ERA-Interim:concat_ERAI_plevs.ncl,  Timeffilter_Wvector_ERAI_v2.ncl, get_clim_remap.ncl


icase = "regcm4"
igrid = "cmip6_256x512" 
ipass = "bp_25-90days"  ; "nofilter" for filter not applied "bp_25-90days"
plev  = 200;  specify the pressure level in hPa

;iyear = 1980
stmonth = 6  ;only specific month to avoid missing values in the first and last years for time-filtered anomalies
edmonth = 8

use_sm_bdy = False ;use smoothed boundary data for regional models remapped to the global grid

idebug = False ; True to save all the debugging plots
idrv = "ERAINT"
iexp = "evaluation"
plev_fname = "150-300" ;for non-filtered geopotential height fields

;base-state information
clim_avg ="daily"   ;"daily", "JJA"
;clim_type= "clim"  ; degrees of smoothness: "clim","clim1","clim2","clim3" in get_clim_remap.ncl
clim_type="runavg40"  
clim_styr = 2010
clim_edyr = 2010

;also apply moving avearge here
clim_do_runavg = False ;don't use if clim_type= "runavgXX, to which running average is already applied" 
nwindow = 40

;further averaging/smoothing of the climatology as the reference/background state?
;spherical harmonics (recommended) for spatial smoothing of climatology data
cutoffshwn = 11 ; 11;  11 or 10 closest (in terms of RMSE) to Yanjie Li's example data 
; < 1 for no spatial smoothing; do this for base state other than climatology
;https://climatedataguide.ucar.edu/climate-tools/common-spectral-model-grid-resolutions

;;;;; specified and derived parameters/constants ---------------------------------------
clim_period = (sprinti("%0.4i", clim_styr) + "-" + sprinti("%0.4i", clim_edyr))
orig_res = "NA"  ;specified below for most data set


leapdoy = 59 ;0-based index for Februay 29 in leap years

pi = 4.0*atan(1.0) 
earthrad = 6.37122e06  ; (m)
g = 9.81; 
deg2rad = pi/180.
rad2met = 1/earthrad
omega = 7.292*10.0^-5 ; rad/s

;options for dispersion statistics function
dopt = True
dopt@PrintStat = True

;;;;; specify the input and output directories ;;;;;
nersc_host = getenv("NERSC_HOST")

if(ismissing(nersc_host)) then ;NCAR
    remapdir = "/glade/u/home/ksa/dca/mapping" ;NCAR
    indir_root = "/glade/work/ksa/FACETS/DCA"
    latlonfile = (remapdir + "/cmip6_256x512_latlon.nc")
    projdir = indir_root

else ;NERSC
    indir_root = "/pscratch/sd/k/ksa/simulation/FACETS"
    remapdir = "/global/cfs/cdirs/m2637/ksa/gridmaps" 
    latlonfile =(remapdir + "/cmip6_256x512_latlon.nc")
    projdir = "/global/cfs/cdirs/m2637/ksa"
end if

;grid information 
if(igrid .eq. "cmip6_256x512") then

    gf  = addfile (latlonfile, "r")   
    lat = gf->lat
    lon = gf->lon
    nlat = dimsizes(lat)
    nlon = dimsizes(lon)
    
    delete(gf)
end if

inputcase = icase
orig_res = get_orig_res(icase)

varname = "zg" ;"zg"  ;z for ERA-I, zq f-r NA-CORDEX,
invarname = (varname + plev)

if(icase .eq. "ERAI" )then
    namres = orig_res
end if

if(icase .eq. "cammpas" )then
    orig_res = "mp137218a" ;overwrite
    namres = "NAM-22"
    inputcase = "mp137218a_prod05_FA54"
end if

if(icase .eq. "wrf") then
    orig_res = "wrf_nam-22"
    namres = "NAM-22"
end if

if(icase .eq. "regcm4") then
    orig_res = "regcm4_nam-22"
    namres = "NAM-22"
end if

if(isStrSubset(icase,"dca")) then
    ;orig_res = "wrf_nam-22"
    ;namres = "NAM-22"
    orig_res = "wrf_nam-22_raw"
    namres = "NAM-22_raw"

end if

;string variables for smoothed input files
igrid_filenm = igrid
varname_infile = invarname
if(use_sm_bdy) then
    igrid_filenm = (igrid + "_fill_gausm")
    varname_infile = (invarname + "_fillsm")
end if


;;;; read in reference/base state ---------------------------------------------------------
;climatology file on the same, remapped grid, read all days of the year
;and extract the month or time period of interest after creating z anomaly
if(clim_avg .eq. "daily") then
    if(isStrSubset(clim_type,"clim")) then
        climdir = (HPFAC_dir + "/climdata/yday/" + igrid)
        
        climfile = (invarname + "_day_avg_clim_" +  icase + "_" + namres +  "_"  \
                    + clim_period + "_" + igrid +   ".nc")   
                    
        fc = addfile((climdir + "/" + climfile),"r")
        ZG = fc->day_clim
        printVarSummary(ZG)
        delete(fc)
          
        ;also apply running average
        if(clim_do_runavg) then
            print("applying moving-average on the reference/climatology")
            ZG := runave_n_Wrap(ZG,nwindow,0,0)
        
        end if
        
        ;to fill-in missing domain data from regional models with ERAI data
        if(isStrSubset(icase, "regcm") .or. isStrSubset(icase, "wrf")) then
            refclimdir = ("/pscratch/sd/k/ksa/Obs/ERAI/day/clim/" + igrid)  
            refclimfile = (invarname + "_day_avg_" + clim_type \
                                + "_ERAI_ERAI_g4_"  + sprinti("%0.4i", iyear) \
                                + "_" + igrid + ".nc") 
                                
            reff = addfile((refclimdir + "/" + refclimfile), "r") 
            refZG = reff->z
            
            ;istat = stat_dispersion(refZG , dopt )
            ZG = where(ismissing(ZG), refZG, ZG)
            ;istat = stat_dispersion(ZG , dopt )
        
            delete([/refZ,refZG/])
            delete(reff)
        end if
              
    end if
        
    if(isStrSubset(clim_type,"runavg")) then
        itemp = str_split(clim_type,"runavg")
        nave = toint(itemp)    
        
        climdir = ("/pscratch/sd/k/ksa/simulation/FACETS/" + inputcase + "/day/clim/" + igrid )
        climfile = (invarname + "_day_avg_" + clim_type + "_" + icase + "_"  + namres +  \
                     "_"  + sprinti("%0.4i", iyear) + "_" + igrid_filenm + ".nc") 

        fc = addfile((climdir + "/" + climfile),"r")
        ZG= fc->$varname_infile$
        printVarSummary(ZG)
        delete(fc)

        ;fill-in missing domain data from regional models with ERAI data
        if(.not. use_sm_bdy) then
            if(isStrSubset(icase, "regcm") .or. isStrSubset(icase, "wrf")) then
                refclimdir = ("/pscratch/sd/k/ksa/simulation/FACETS/ERAI/day/clim/" + igrid )
                refclimfile = (invarname + "_day_avg_" + clim_type \
                                    + "_ERAI_ERAI_g4_"  + sprinti("%0.4i", iyear) \
                                    + "_" + igrid + ".nc") 
                                    
                reff = addfile((refclimdir + "/" + refclimfile), "r") 
                refZG = reff->$invarname$
                
                ;istat = stat_dispersion(refZG , dopt )
                ZG = where(ismissing(ZG), refZG, ZG)
                ;istat = stat_dispersion(ZG , dopt )

                delete(refZG)
                delete(reff)
            end if
        end if

    end if

end if

if(clim_avg .eq. "JJA") then
    climdir = (indir_root + "/climdata/yseas/" + igrid)
    climfile = (invarname + "_yseas_avg_" +  icase + "_" + namres +  "_"  \
                + clim_period + "_" + clim_avg + "_" + igrid_filenm +   ".nc")  
    fc = addfile((climdir + "/" + climfile),"r")
    ZG = fc->$varname_infile$
    printVarSummary(ZG)

    delete(fc)
        
    ;also apply running average
    if(clim_do_runavg) then
        print("applying moving-average on the reference/climatology")
        ZG := runave_n_Wrap(ZG,nwindow,0,0)
    end if
    
    ;to fill-in missing domain data from regional models with ERAI data
    if(.not. use_sm_bdy) then
        if(isStrSubset(icase, "regcm") .or. isStrSubset(icase, "wrf") .or. isStrSubset(icase, "dca")) then
            refclimfile = (invarname + "_yseas_avg_ERAI_ERAI_g4_"  \
                            + clim_period + "_" + clim_avg + "_" + igrid +   ".nc")   

            reff = addfile((climdir + "/" + refclimfile), "r") 
            refZG = reff->$invarname$
            
            ;istat = stat_dispersion(refZG , dopt )
            ZG = where(ismissing(ZG), refZG, ZG)
            ;istat = stat_dispersion(ZG , dopt )
        
            delete([/refZG/])
            delete(reff)
        end if
    end if


end if

;extract/average the period of interest (e.g., JJA)
if(clim_avg .eq. "daily") then
    if(icase .eq. "cammpas") then
        refyear = 2001 ;non-leap year as dummy reference year
    else
        refyear = 2000 ;leap year as dummy reference year
    end if
    
    yyyymmdd = yyyymmdd_time(refyear,refyear,"integer");used to check stind and edind
    
    month = ispan(1,12,1)
    dummyyear = month
    
    dummyyear(:) = 2000 ; pick a leap year to get indices from 366-days caledar
    dummyyear@calendar = "standard"
    nday_in_month = days_in_month(dummyyear,month)  
    
    stind = sum(nday_in_month(0:(stmonth-2)))
    ;edind = stind + nday_in_month(edmonth-1) -1
    edind = sum(nday_in_month(0:(edmonth-1))) -1
    
    ZG :=ZG(stind:edind,:,:)
end if


climdim = dimsizes(ZG)
ncdim = dimsizes(climdim)

;smooth the climatology
if(cutoffshwn .gt. 0) then
    print("smoothing the zonal anomaly climatology in space")
    ZGavg = dim_avg_Wrap(ZG)
    ZGanom = ZG 

    
    if(ncdim .eq. 3) then
        confdim =(/0,1/)
    else
        confdim = 0
    end if
    
    ZGanom = ZG - conform(ZG, ZGavg,confdim)


    coef = shaeC (ZGanom)  ; (and shaeC for scalar functions)
    ;coef = shaeC (ZG)  ; (and shaeC for scalar functions)

    ; nn = mm 
    coefsize = dimsizes(coef)
    nn = coefsize(1)
    mm = coefsize(2)
    imm = (nlon+2)/2  ; mm should be this value...
    
    ;first dimension of length four are real and imaginary parts of the u and v coefficients.
    
    Tcoef = tri_trunC (coef,cutoffshwn)  ;
    zgsm = shseC ( Tcoef,nlon)

    copy_VarMeta(ZG,zgsm)
    
    ;zgsm@shaeC = ("spatially smoothed using tri_trunC with cutoff wave number of " + cutoffshwn)     
    zgsm@shaeC = ("spatially smoothed in zonal anomaly using tri_trunC with cutoff wave number of " + cutoffshwn)     
    
    delete([/Tcoef,  coef, ZG/])     
    ZG = zgsm

    ZG = zgsm + conform(ZGanom, ZGavg,confdim)
    
    delete([/zgsm,ZGanom,ZGavg/])         

    clim_type_out = (clim_type + "_sm" + cutoffshwn)
else

    clim_type_out = clim_type
end if


; Geostrophic base-state winds
UV= z2geouv (ZG,lat,lon, 1)  
if(ncdim .eq. 3) then
    U  = UV(0,:,:,:)     
    V  = UV(1,:,:,:)        
    ZG_avg = dim_avg_n_Wrap(ZG,0)                   
else
    U  = UV(0,:,:)     
    V  = UV(1,:,:)     
    ZG_avg = ZG
end if

U@long_name = "geostrophic zonal wind component"
U@units     = "m/s"
copy_VarCoords(ZG,U)
V@long_name = "geostrophic meridional wind component"
V@units     = "m/s"
copy_VarCoords(ZG,V)

delete(ZG)

;get the parameters for calculating the W vectors
; base wind magnitude 
uabs = U
uabs = sqrt(U^2 + V^2)

; lat & lon related variables
fcor = tofloat(2.0*omega*sin(lat*deg2rad))
copy_VarCoords (lat,fcor)
fcor@_FillValue = default_fillvalue("float")
fcor_miss = fcor
; made missing for 10S - 10N to avoid singurality
do ilat = 0, nlat-1
    if (abs(lat(ilat) ).lt. 10. ) then
        fcor_miss(ilat)= fcor_miss@_FillValue
        if(ncdim .eq. 3) then
            uabs(:,ilat,:) = uabs@_FillValue
        else
            uabs(ilat,:) = uabs@_FillValue
        end if
    end if
end do
epsilon = 1e-12
;istat = stat_dispersion(uabs , dopt )
;we still could have grid points with zero velocity; assign missing values to them
uabs = where(uabs .lt. epsilon, uabs@_FillValue, uabs)

; factors needed for spatial differentiation following eqn (38) --------------------------
coslat = tofloat(cos(lat*deg2rad))
coslat!0 = "lat"
coslat&lat = lat

coslat2 = coslat
coslat2 = coslat^2

dacoslat = 1./(earthrad*coslat)
dacoslat!0 = "lat"
dacoslat&lat = lat

dacoslat2 = dacoslat 
dacoslat2 = dacoslat*dacoslat

;commom global lat/lon grid should have constant grid spacing in lat and lon 
dlat = tofloat((lat(1) - lat(0)))*deg2rad
dlon = tofloat((lon(1) - lon(0)))*deg2rad


;read in the daily mean geopotential anomalies -------------------------------------------
if(ismissing(nersc_host)) then ;NCAR
    indir  = (indir_root + "/day/cmip6_256x512")
else ;NERSC
    indir  = (indir_root + "/" + inputcase + "/day/" + igrid)
    infile = (invarname +  "_" + ipass+ "_" + clim_avg + "_" + clim_type +    \
                "_anom_" + icase + "_" + namres +  "_"  + sprinti("%0.4i", iyear) + \
                "_" + igrid_filenm + ".nc") 
end if

;Wvector calculation ---------------------------------------------------------------------
print("start calculation of W vector")

f = addfile((indir + "/" + infile), "r") 

time = f->time
caltime = calendar_decode2 (time,-5)

iind = ind(caltime(:,0) .eq. iyear .AND. caltime(:,1) .eq. stmonth)   
stind = iind(0)
delete(iind)

iind = ind(caltime(:,0) .eq. iyear .AND. caltime(:,1) .eq. edmonth)   
nind = dimsizes(iind)
edind = iind(nind-1)
delete(iind)


outtime = time(stind:edind)
outcal = caltime(stind:edind,:)

;get perturbation geopotential from the input
zg = f->$varname_infile$(stind:edind,:,:)

; Coriolis parameter
ftmp = tofloat(conform_dims(dimsizes(zg),fcor,1))
ftmp_miss = tofloat(conform_dims(dimsizes(zg),fcor_miss,1))

if(ncdim .eq. 3) then
    comform_dim = (/0,1,2/) ;target dimension for Wvector calculation
else
    comform_dim = (/1,2/) ;target dimension for Wvector calculation
end if

;for regional models, fill-in missing domain data with ERAI data, unless use_sm_bdy = True
if(.not. use_sm_bdy) then
    if(isStrSubset(icase, "regcm") .or. isStrSubset(icase, "wrf") .or. isStrSubset(icase, "dca")) then
        refdir  = (indir_root + "/ERAI/day/" + igrid)
        reffile = (invarname +  "_" + ipass+ "_" + clim_avg + "_" + clim_type +    \
                    "_anom_ERAI_ERAI_g4_"  + sprinti("%0.4i", iyear) +  "_" + igrid + ".nc")   

        reff = addfile((refdir + "/" + reffile), "r") 
        ;refcalculate time indices for the reference file
        reftime = reff->time
        refcaltime = calendar_decode2 (reftime,-5)
        iind = ind(refcaltime(:,0) .eq. iyear .AND. refcaltime(:,1) .eq. stmonth)   
        stind = iind(0)
        delete(iind)

        iind = ind(refcaltime(:,0) .eq. iyear .AND. refcaltime(:,1) .eq. edmonth)   
        nind = dimsizes(iind)
        edind = iind(nind-1)
        delete(iind)

        zg_glb = reff->$invarname$(stind:edind,:,:)
        ;istat = stat_dispersion(z_glb , dopt )

        zg = where(ismissing(zg), zg_glb, zg)
        ;istat = stat_dispersion(zg , dopt )
        
        delete([/zg_glb/])
        delete(reff)
        
    end if
end if

;QG get streamfunction anomaly
sfpert =zg/ftmp_miss
sfpert_out =zg/ftmp ;for outut without missing values over the tropics

copy_VarCoords(zg, sfpert)
copy_VarCoords(zg, sfpert_out)

delete(zg)


sfpert@long_name = "perturbation QG stream function"
sfpert@units = "m2/s"
sfpert_out@long_name = "perturbation QG stream function"
sfpert_out@units = "m2/s"

outcal!0 = "time"
outcal&time = outtime
outcal!1 = "cal"
copy_VarAtts (outtime,outcal)
delete_VarAtts (outcal, "units")
outcal@long_name = "calendar time"

nouttime = dimsizes(outtime)


; each term in the x and y components (equation C5, 38)
;partial derivative of pert sf w.r.t. x
print("calculating partial derivatives...")
dsfdx = sfpert   ; partial derivative in longitude direction
dsfdx= center_finite_diff_n (sfpert,dlon,True,0,2) ; 

d2sfd2x = sfpert ; second order in longitude
d2sfd2x= center_finite_diff_n (dsfdx,dlon,True,0,2) ;

dsfdy = sfpert  ; partial derivative in latitude direction
dsfdy = center_finite_diff_n (sfpert,dlat,False,0,1)

d2sfd2y = sfpert  ; second order in latitude
d2sfd2y = center_finite_diff_n (dsfdy,dlat,False,0,1)

d2sfdxdy = sfpert ; cross derivative
d2sfdxdy = center_finite_diff_n (dsfdy,dlon,True,0,2) ; 


if(False) then
   wks = gsn_open_wks("x11","test")
   ;wks = gsn_open_wks("pdf",(figdir + ("U_" + iref)))
   gsn_define_colormap(wks,"matlab_jet")
   icheck = gsn_csm_contour_map (wks,itest,res)
   
end if

print("... each term of W vector x component ...")
; first term of x component
wx1 = sfpert
wx1 = conform(sfpert,U,comform_dim)*conform(sfpert,dacoslat2,1)*(dsfdx^2 - sfpert*d2sfd2x)
; second term of x component
wx2 = sfpert
wx2 = conform(sfpert,V,comform_dim)*conform(sfpert,dacoslat,1)/earthrad*(dsfdx*dsfdy - sfpert*d2sfdxdy)

;; get the total x component
wx = sfpert
wx = wx1 + wx2;

delete([/wx1,wx2/]) 

print("... each term of W vector y component ...")
; first term of y component
wy1 = sfpert
wy1 = conform(sfpert,U,comform_dim)*conform(sfpert,dacoslat,1)/earthrad*(dsfdx*dsfdy - sfpert*d2sfdxdy)
; second term of y component
wy2 = sfpert
wy2 = conform(sfpert,V,comform_dim)/(earthrad^2)*(dsfdy^2 - sfpert*d2sfd2y)

delete([/dsfdx,d2sfd2x,dsfdy,d2sfd2y,d2sfdxdy/])

;; get the total y component
wy = sfpert
wy = wy1 + wy2

delete([/wy1,wy2/])

;; the last factor in eq.(38) (except for P, since we are on the pressure coordinate)
wx = wx*conform(wx,coslat,1)/(2.*conform(sfpert,uabs,comform_dim))
wy = wy*conform(wy,coslat,1)/(2.*conform(sfpert,uabs,comform_dim))

wx@long_name = ("W vector x component")
wy@long_name = ("W vector y component")
wx@units = "m2/s2"
wy@units = "m2/s2"

;printVarSummary(wx)
;printVarSummary(wy)

wx_avg = dim_avg_n_Wrap(wx,0)
wy_avg = dim_avg_n_Wrap(wy,0)

QGu_avg = dim_avg_n_Wrap(U,0)
QGv_avg = dim_avg_n_Wrap(V,0)

delete(f)

;===================================================================  
outdir = indir
outmonths = ( sprinti("%0.2i", stmonth) + "-" +  sprinti("%0.2i", edmonth))
outfile = ("QGWvector_UVZG_" + plev + "hPa_" + ipass + "_" + clim_avg + "_" +  clim_type_out  \
    + "_anom_" + icase  + "_" + namres +  "_" + iyear + "_" + outmonths + "_" + igrid_filenm + ".nc") 
         
         
print("writing " + outdir + "/" +  outfile + "...")
system("/bin/rm -f " + outdir + "/" + outfile)    ; remove if exists
;setfileoption("nc","Format","Classic" )

fout  = addfile (outdir + "/" +  outfile, "c")  ; open output file

; explicitly declare file definition mode. Improve efficiency.
;===================================================================
setfileoption(fout,"DefineMode",True)

; create global attributes of the file
;===================================================================
fAtt               = True            ; assign file attributes
fAtt@title         = ("daily W vector for " + iyear + "_" +  outmonths + \
                      ", " + plev + " hPa level" )  
fAtt@reference_state = (clim_avg + " " + clim_type) 
fAtt@reference_spatial_filter_cutoffSHwn = cutoffshwn
fAtt@time_filter = ipass
fAtt@Conventions   = "None"   
fAtt@creation_date = systemfunc ("date")        
fAtt@script   = "QGWvector_DCA.ncl"   

fileattdef( fout, fAtt )            ; copy file attributes   

;===================================================================
; predefine the coordinate variables and their dimensionality
; Note: to get an UNLIMITED record dimension, we set the dimensionality
; to -1 (or the actual size) and set the dimension name to True.
;===================================================================
dimNames = (/"time","lat", "lon","cal"/)  
dimSizes = (/-1, nlat,  nlon , 6 /) 
dimUnlim = (/True, False, False, False/)   
filedimdef(fout,dimNames,dimSizes,dimUnlim)

;===================================================================
; predefine the the dimensionality of the variables to be written out
filevardef(fout, "lat"  ,typeof(lat),getvardims(lat))                          
filevardef(fout, "lon" ,typeof(lon),getvardims(lon))
filevardef(fout, "time" ,typeof(outtime),getvardims(outtime))
filevardef(fout, "calendar" ,typeof(outcal),getvardims(outcal))
filevardef(fout, "Wx"   ,typeof(wx)  ,getvardims(wx))    
filevardef(fout, "Wy"   ,typeof(wy)  ,getvardims(wy))   
filevardef(fout, "Wx_avg"   ,typeof(wx_avg)  ,getvardims(wx_avg))    
filevardef(fout, "Wy_avg"   ,typeof(wy_avg)  ,getvardims(wy_avg))   
filevardef(fout, "sfpert"   ,typeof(sfpert_out)  ,getvardims(sfpert_out))
filevardef(fout, "QGu_avg"   ,typeof(QGu_avg)  ,getvardims(QGu_avg))    
filevardef(fout, "QGv_avg"   ,typeof(QGv_avg)  ,getvardims(QGv_avg)) 
filevardef(fout, "ZG_avg"   ,typeof(ZG_avg)  ,getvardims(ZG_avg)) 

;===================================================================
; Copy attributes associated with each variable to the file
; All attributes associated with each variable will be copied.
;====================================================================
filevarattdef(fout,"lat"  ,lat)                   ; copy lat attributes
filevarattdef(fout,"lon"  ,lon)                   ; copy lon attributes
filevarattdef(fout,"time"  ,outtime)
filevarattdef(fout,"calendar"  ,outcal)
filevarattdef(fout,"Wx", wx)   
filevarattdef(fout,"Wy", wy) 
filevarattdef(fout,"Wx_avg", wx_avg)   
filevarattdef(fout,"Wy_avg", wy_avg) 
filevarattdef(fout,"QGu_avg", QGu_avg)   
filevarattdef(fout,"QGv_avg", QGv_avg) 
filevarattdef(fout,"ZG_avg", ZG_avg) 
filevarattdef(fout,"sfpert", sfpert_out) 
; explicitly exit file definition mode. **NOT REQUIRED**
;===================================================================
setfileoption(fout,"DefineMode",False)

;===================================================================
; output only the data values since the dimensionality and such have
; been predefined. The "(/", "/)" syntax tells NCL to only output the
; data values to the predefined locations on the file.
;====================================================================
fout->lat    = (/lat/)
fout->lon    = (/lon/) 
fout->time   = (/outtime/) 
fout->calendar   = (/outcal/) 
fout->Wx    = (/wx/)
fout->Wy    = (/wy/)
fout->Wx_avg    = (/wx_avg/)
fout->Wy_avg    = (/wy_avg/)
fout->QGu_avg    = (/QGu_avg/)
fout->QGv_avg    = (/QGv_avg/)
fout->ZG_avg    = (/ZG_avg/)
fout->sfpert    = (/sfpert_out/)