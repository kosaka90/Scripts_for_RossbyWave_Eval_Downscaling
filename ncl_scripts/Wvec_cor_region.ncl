load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/cd_inv_string.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"


icase = "regcm4"  ; "ERAI"
igrid = "cmip6_256x512"
idrv = "ERAINT"
iexp = "evaluation"

styr=1980
edyr=2010

iplev = 200 ; hPa

;W-vector information
iseason = "JJA"
ipass ="bp_25-90days" ; "nofilter" ; "bp_25-90days"
anom_type = "daily_runavg40_sm11_anom"   ;"daily_runavg60_anom" ;"dailyclim-anom","daily_runavg30_sm11_anom"
wvec_type = "QGWvector" ;"QGWvector_UVZG" ; "Wvector" "QGWvector" for fully QG diagnostics (the base state is pure geostrophic)
idomain = "WCONUS3"   ;area over which the Wvector divergence is averaged

;target variable and domain
tgtvarname  = "tas" ; "zg200" ;"tas"

tgtdomain = "NACORDEX" 
;tgtdomain = "global" 

tgtpass = "nofilter" ; "bp_25-90days"
tgt_type = "daily_avg"  ;not anomaly, full value
;tgt_type = "daily_clim_anom"
;tgt_type = "daily_runavg40_anom"
;further post-process on the target variable
tgt_process = "runavg5" ;"no_proc","runavg5",etc/

use_error_tgt = True
use_error_Wvec = True
ref_case = "ERAI"
ref_orig_res = "ERAI_g4"

;;;;; specify the input and output directories ;;;;;

nersc_host = getenv("NERSC_HOST")
;NCAR
if(ismissing(nersc_host)) then
    remapdir = "/glade/u/home/ksa/dca/mapping" ;NCAR
    indir_root = "/glade/work/ksa/FACETS/DCA"
    latlonfile = (remapdir + "/cmip6_256x512_latlon.nc")

else ;NERSC
    indir_root = "/pscratch/sd/k/ksa/simulation/FACETS"
    remapdir = "/global/cfs/cdirs/m2637/ksa/gridmaps" 
    latlonfile =(remapdir + "/cmip6_256x512_latlon.nc")
    indir = (indir_root + "/" + icase + "/day/" + igrid  )    
    outdir = indir
end if

orig_res = "NAM-22"
if(icase .eq. "ERAI" )then
      orig_res = "ERAI_g4" ;overwrite
end if
if(icase .eq. "MPI-ESM-LR" )then
      orig_res = "MPI-ESM-LR" ;overwrite
end if
if(icase .eq. "HadGEM2-ES" )then
      orig_res = "HadGEM2-ES_2deg" ;overwrite
end if

dopt = True
dopt@PrintStat = True

;;; read files of W vector ------------------------------------------------

year = ispan(styr,edyr,1)
nyr = dimsizes(year)

if(iseason .eq. "JJA") then
    imonth  = "06-08"
end if

files = new(nyr,string)
do iy = 0, nyr-1
    iyear = year(iy)
    files(iy) = (indir +  "/" + wvec_type + "_" + iplev + "hPa_" + ipass + \
                  "_" + anom_type + "_" + icase + "_" + orig_res + "_" +   \
                  sprinti("%0.4i", iyear)  + "_" + imonth + \
                   "_" + igrid + ".nc")
end do

fin    = addfiles (files, "r")   

;***********************************************************
; Read time and create required yyyyddd                    
;***********************************************************
time    = fin[:]->time                          ; time:units = "hours since 1-1-1 00:00:0.0"                               
lat = fin[0]->lat
lon = fin[0]->lon
nt = dimsizes(time)

nlat = dimsizes(lat)
nlon = dimsizes(lon)

;extract CONUS subdomains
if(idomain .eq. "CONUS") then 
    iwest = 240 ; -120 
    ieast = 280 ; -80 
    inorth = 50
    isouth = 30
end if

if(idomain .eq. "WCONUS") then 
    iwest = 235 ; -120 
    ieast = 263 ; -97
    inorth = 50
    isouth = 30
end if

if(idomain .eq. "WCONUS2") then 
    iwest = 230 ; -130 
    ieast = 252 ; -108
    inorth = 50
    isouth = 30
end if

if(idomain .eq. "WCONUS3") then 
    iwest = -125 + 360
    ieast = -110 + 360
    inorth = 45
    isouth = 30
end if


if(idomain .eq. "PacNW") then 
    iwest = -125 + 360
    ieast = -110 + 360
    inorth = 60
    isouth = 45
end if

if(idomain .eq. "PacNW2") then 
    iwest = -125 + 360
    ieast = -110 + 360
    inorth = 65
    isouth = 50
end if

;divergence region over central Canada in cam-mpas
if(idomain .eq. "PacNW3") then 
    iwest = -110 + 360
    ieast = -95 + 360
    inorth = 60
    isouth = 50
end if

;divergence region over Pacific NW in RegCM4
if(idomain .eq. "PacNW4") then 
    iwest = -125 + 360
    ieast = -105 + 360
    inorth = 55
    isouth = 45
end if

if(idomain .eq. "WestLB") then 
    iwest = -120 + 360
    ieast = -95 + 360
    inorth = 55
    isouth = 45
end if

if(idomain .eq. "ECONUS") then 
    iwest = 275 ; -85 
    ieast = 290 ; -70
    inorth = 50
    isouth = 30
end if

if(idomain .eq. "CentCONUS") then 
    iwest = 263 ; -97
    ieast = 277 ; -83
    inorth = 50
    isouth = 30
end if

if(idomain .eq. "CentCONUS2") then 
    iwest = 252 ; -108
    ieast = 270 ; -90 
    inorth = 50
    isouth = 30
end if


sublat = lat({isouth:inorth})
sublon = lon({iwest:ieast})

nsublat = dimsizes(sublat)
nsublon = dimsizes(sublon)

wx = fin[:]->Wx
wy = fin[:]->Wy

;For QG Wvec, missing values in the tropical belt; cannot use uv2dvF Wdv_avg is all missing values
Wdvcfd    = uv2dv_cfd (wx,wy, lat, lon, 1)
copy_VarCoords(wx,Wdvcfd)
      
Wdvcfd_avg = dim_avg_n_Wrap(Wdvcfd(:,{isouth:inorth},{iwest:ieast}), (/1,2/))
;istat = stat_dispersion(Wdvcfd_avg, dopt )
Wdvcfd_avg@units = "m/s2"
Wdvcfd_avg@long_name = ("W flux divergence averaged over " + idomain)


if(use_error_Wvec) then
    print("reading reference case W vector files to estimate the error ")
    refindir = (indir_root + "/" + ref_case + "/day/" + igrid  )    
    reffiles = new(nyr,string)

    do iy = 0, nyr-1
        iyear = year(iy)
        reffiles(iy) = (refindir +  "/" + wvec_type + "_" + iplev + "hPa_" + ipass + \
                    "_" + anom_type + "_" + ref_case + "_" + ref_orig_res + "_" +   \
                    sprinti("%0.4i", iyear)  + "_" + imonth + \
                    "_" + igrid + ".nc")
    end do

    fref    = addfiles (reffiles, "r")   
    wx_ref = fref[:]->Wx
    wy_ref = fref[:]->Wy

    Wdvcfd_ref    = uv2dv_cfd (wx_ref,wy_ref, lat, lon, 1)
    copy_VarCoords(wx_ref,Wdvcfd_ref)
    Wdvcfd_avg_ref = dim_avg_n_Wrap(Wdvcfd_ref(:,{isouth:inorth},{iwest:ieast}), (/1,2/))
    Wdvcfd_avg_ref@units = "m/s2"
    Wdvcfd_avg_ref@long_name = ("W flux divergence averaged over " + idomain + " from " + ref_case)
    Wdvcfd_avg = Wdvcfd_avg - Wdvcfd_avg_ref

    delete([/fref, wx_ref, wy_ref, Wdvcfd_ref, Wdvcfd_avg_ref/])
    delete([/refindir, reffiles/])
end if


;calculate flux in and out at the four boundaries
if(False) then
    latwgt  = latRegWgt(lat, "float", 0)
    sublatwgt =  latwgt({isouth:inorth})

    ;wflux_w = dim_sum_wgt_n_Wrap(wx(:,:,0), sublatwgt, 1, 1)
    ;wflux_e = dim_sum_wgt_n_Wrap(wx(:,:,nlon-1), sublatwgt, 1, 1)
    ;wflux_s = dim_sum_n_Wrap(wx(:,0,:), 1)
    ;wflux_n = dim_sum_n_Wrap(wx(:,nlat-1,:), 1)
    
    wflux_w = dim_sum_wgt_n_Wrap(wx(:,{isouth:inorth},{iwest}), sublatwgt, 1, 1)
    wflux_e = dim_sum_wgt_n_Wrap(wx(:,{isouth:inorth},{ieast}), sublatwgt, 1, 1)
    wflux_s = dim_sum_n_Wrap(wx(:,{isouth},{iwest:ieast}), 1)
    wflux_n = dim_sum_n_Wrap(wx(:,{inorth},{iwest:ieast}), 1)
    
    lbound_s = gc_latlon(sublat(0), sublon(0),sublat(0), sublon(nsublon-1),2,3)
    lbound_n = gc_latlon(sublat(nsublat-1), sublon(0),sublat(nsublat-1), sublon(nsublon-1),2,3)
    
    lbound_w = gc_latlon(sublat(0), sublon(0),sublat(nsublat-1), sublon(0),2,3)
    lbound_e = gc_latlon(sublat(0), sublon(nsublon-1),sublat(nsublat-1), sublon(nsublon-1),2,3)
    
    Re     = 6371220.0   ; m, earth radius
    
    quadH = gc_qarea( (/sublat(0),   sublat(nsublat-1), sublat(nsublat-1),  sublat(0)/),  \   ; 4 corner points
                          (/ sublon(0), sublon(0),   sublon(nsublon-1) , sublon(nsublon-1)/) )*Re^2 ; (m2)
                          
    
    win_w = wflux_w
    win_w = wflux_w*tofloat(lbound_w)
    win_w@units = "m3/s2"
    
    win_e = wflux_e
    win_e = wflux_e*tofloat(lbound_e)
    
    win_s = wflux_s
    win_s = wflux_s*tofloat(lbound_s)
    
    win_n = wflux_n
    win_n = wflux_n*tofloat(lbound_n)
    
    wnet = tofloat((wflux_w - wflux_e + win_s - win_n)/quadH)
    copy_VarMeta(win_w, wnet)
    wnet@units = "m/s2"
    wnet@long_name = ("Net W fluxes over " + idomain)


end if

delete([/wx, wy/])
;----------------------------------------------------------------------

if(False) then
 
  res                      = True               ; plot mods desired
  res@tiMainString         = "Default Color"    ; main title
  res@cnFillOn             = True               ; turn on color fill
  res@cnLinesOn = False
  res@cnLevelSelectionMode = "ManualLevels"	; manually set the contour levels with the following 3 resources
  res@cnMinLevelValF  = -0.3			; set the minimum contour level
  res@cnMaxLevelValF  = 0.3			; set the maximum contour level
  res@cnLevelSpacingF = 0.05			; set the interval between contours
  
  wks = gsn_open_wks("png","wrcfd3")             ; send graphics to PNG file
  plot = gsn_csm_contour_map(wks,wrcfd, res)     ; create plot

end if

;;; read files of other variable ------------------------------------------------
if(tgtdomain .eq. "global") then
    tgteast = 360 ;
    tgtwest = 0 ;
    tgtnorth = 90
    tgtsouth = -90
    tgtlat = lat
    tgtlon = lon

else
    if(tgtdomain .eq. "NACORDEX") then
        tgtwest = 360 - 170   ;        
        tgteast = 360 - 50 ;
        tgtnorth = 75
        tgtsouth = 15
        tgtlat = lat({tgtsouth:tgtnorth})
        tgtlon = lon({tgtwest:tgteast})
    
    end if
end if

ntgtlat = dimsizes(tgtlat)
ntgtlon = dimsizes(tgtlon)

if(tgtvarname  .eq. "tas") .or. (tgtvarname  .eq. "zg200") then
    tgtfiles = new(nyr,string)
    do iy = 0, nyr-1
        iyear = year(iy)
        tgtfiles(iy) = (indir +  "/" + tgtvarname +  "_" + tgtpass + "_" + tgt_type + "_" + \
                        icase + "_" + orig_res + "_" + sprinti("%0.4i", iyear)  \
                       + "_" + igrid + ".nc")
    end do
        
    
    ftgt    = addfiles (tgtfiles, "r")   

    tgttime = ftgt[:]->time
    ntgtt = dimsizes(tgttime)
    TIME    = cd_calendar(tgttime, 0)          ; type float 
    calyear    = toint( TIME(:,0) )
    calmonth   = toint( TIME(:,1) )
    calday     = toint( TIME(:,2) ) 
    ddd     = day_of_year(calyear, calmonth, calday) 
    yyyyddd = calyear*1000 + ddd                                  ; needed for input
    
    ;caltime = calendar_decode2 (time,-5)
    ;iind = ind(caltime(:,0) .eq. iyear .AND. caltime(:,1) .eq. imonth)   
    ;
    ;outtime = time(iind)
    ;outcal = caltime(iind,:)
    
    ;extract selected seasons/months
    if(iseason .eq. "JJA") then
        tind = ind(calmonth .eq. 6 .or. calmonth .eq. 7 .or. calmonth .eq. 8)
        
    end if
        
    tgtvar = ftgt[:]->$tgtvarname$(tind,{tgtsouth:tgtnorth},{tgtwest:tgteast})
    ;tgtvar = f->tas_anom_bpf(tind,{tgtsouth:tgtnorth},{tgtwest:tgteast})
    delete([/TIME, calyear,calmonth,calday, ddd, yyyyddd/])


    if(use_error_tgt) then
        print("reading reference case target variable files to estimate the error ")
        refindir = (indir_root + "/" + ref_case + "/day/" + igrid  )    
        reffiles = new(nyr,string)
        do iy = 0, nyr-1
            iyear = year(iy)
            reffiles(iy) = (refindir +  "/" + tgtvarname +  "_" + tgtpass + "_" + tgt_type + "_" + \
                            ref_case + "_" + ref_orig_res + "_" + sprinti("%0.4i", iyear)  \
                            + "_" + igrid + ".nc")
        end do
        
        fref    = addfiles (reffiles, "r")   
    
        reftgttime = fref[:]->time
        nreft = dimsizes(reftgttime)

        TIME    = cd_calendar(reftgttime, 0)          ; type float 
        calyear    = toint( TIME(:,0) )
        calmonth   = toint( TIME(:,1) )
        calday     = toint( TIME(:,2) ) 
        ddd     = day_of_year(calyear, calmonth, calday) 
        yyyyddd_ref = calyear*1000 + ddd                                  ; needed for input
        
        tind_ref = ind(calmonth .eq. 6 .or. calmonth .eq. 7 .or. calmonth .eq. 8)
        
        refvar = fref[:]->$tgtvarname$(tind_ref,{tgtsouth:tgtnorth},{tgtwest:tgteast})
            
        tgtvar =  tgtvar - refvar
        delete([/TIME, calyear,calmonth,calday, ddd, yyyyddd_ref, refvar/])

    end if


end if


if(tgt_process .eq. "runavg5") then
    tgtvar2 = runave_n_Wrap(tgtvar,5,-1,0)
    tgtvar = tgtvar2
    delete(tgtvar2)
    
    Wdvcfd_avg2 =  runave_n_Wrap(Wdvcfd_avg,5,-1,0)
    Wdvcfd_avg = Wdvcfd_avg2
    delete(Wdvcfd_avg2)
end if

if(tgt_process .eq. "95pct") then
    dopt@PrintStat=False

    istat = stat_dispersion(tgtvar(:,0,0), dopt )
    
    bot1pct = istat(23)
    bot5pct = istat(24)
    top1pct = istat(26)
    top5pct = istat(25)
    tgtstd = istat(1)

end if


print("starting lead-lag correlation calculation ")
mxlag = 15
;lag coordinate variables (helpful for subsequent visualization with xarray)
nlag = mxlag*2+1
lag = ispan(-mxlag,mxlag,1)
lag!0 = "lag"
lag&lag = lag
lag@description = "lead-lag:  negative means the target region lags the rest"
lag@units = "day"


x_Lead_y = esccr(Wdvcfd_avg,tgtvar(lat|:,lon|:,time|:),mxlag) ; tgtvar lags by 1, 2, ... mxlag
y_Lead_x = esccr(tgtvar(lat|:,lon|:,time|:),Wdvcfd_avg,mxlag) ; switch the order of the series (negative lags)
;-> tgtvar at earlier times correlated to x (wdv) by 1, 2, ... mxlag days

x_Lead_y!0 = "lat"
x_Lead_y!1 = "lon"
x_Lead_y!2 = "lag"
copy_VarCoords(x_Lead_y,y_Lead_x)

;output variable #1; 
leadlag_corr = new((/mxlag*2+1,ntgtlat,ntgtlon/),float,tgtvar@_FillValue)

leadlag_corr(0:mxlag,:,:) = (/y_Lead_x(lag|0:mxlag:-1,lat|:,lon|:)/)
leadlag_corr((mxlag+1):nlag-1,:,:) = (/x_Lead_y(lag|1:mxlag,lat|:,lon|:)/)

leadlag_corr!0 = "lag"
leadlag_corr!1 = "lat"
leadlag_corr!2 = "lon"
leadlag_corr&lag = lag
leadlag_corr&lat = tgtlat
leadlag_corr&lon = tgtlon
leadlag_corr@variable = ("Wvec div vs. " + tgtvarname)

print("starting p-value calculation ")

pval = leadlag_corr
pval = 1.0
pval@long_name = "p-value for the lead-lag correlation"
;istat = stat_dispersion(leadlag_corr, dopt )

;also need auto-correlation to estimate the effective degrees of freedom
mxlag_auto = tointeger(nt/5)

print("calculating auto-correlation ")

x_autor= esacr_n(Wdvcfd_avg,mxlag_auto,0) ;
y_autor= esacr_n(tgtvar,mxlag_auto,0) ;

;equation 1 in Li et al. 2019
isum = new((/ntgtlat,ntgtlon/),float)
isum(:,:)= 0.0

do ilag = 1, mxlag_auto
    isum = isum + (mxlag_auto-ilag)*x_autor(ilag)*y_autor(ilag,:,:)/mxlag_auto
end do

Ne = 1.0/(1/mxlag_auto + 2*isum/mxlag_auto) ; effective number of degrees of freedom
;istat = stat_dispersion(Ne, dopt )

; t-test for significance
;https://www.ncl.ucar.edu/Document/Functions/Built-in/ttest.shtml
; or simpler correlation significance shown at the bottom of esccr page
;https://www.ncl.ucar.edu/Document/Functions/Built-in/esccr.shtml
;"The correlation coefficient (r) for n pairs of independent observations 
;can be tested against the null hypothesis (ie.: no correlation) using the statistic
;    r*sqrt[ (n-2)/(1-r^2) ]
;This statistic has a Student t distribution with n-2 degrees of freedom."

;test static
tval = leadlag_corr
tval = 1.0
tval@long_name = "test statistic for the lead-lag correlation"

pval = leadlag_corr
pval = 1.0
pval@long_name = "p-value for the lead-lag correlation"

;remove correlation of 1 (on the target grid point with lag = 0) to avoid division by 0.0
leadlag_corr = where(leadlag_corr .gt. 0.99, 0.99, leadlag_corr)
;istat = stat_dispersion(leadlag_corr, dopt )

do ilag = 0, nlag-1
    print("lag: " + ilag)
    tval(ilag,:,:) = (/leadlag_corr(ilag,:,:)*sqrt( (Ne-2) / (1-leadlag_corr(ilag,:,:)^2 ) ) /)
    pval(ilag,:,:) = student_t(tval(ilag,:,:),Ne)
end do
;istat = stat_dispersion(pval, dopt )


;output #2
if(False) then
    x_Lead_y = esccr(wnet,tgtvar(lat|:,lon|:,time|:),mxlag) ; acr(nlat,nlon,mxlag+1)
    y_Lead_x = esccr(tgtvar(lat|:,lon|:,time|:),wnet,mxlag) ; switch the order of the series
    
    leadlag_corr_wnet = leadlag_corr
    
    leadlag_corr_wnet(0:mxlag,:,:) = (/y_Lead_x(lag|0:mxlag:-1,lat|:,lon|:)/)
    leadlag_corr_wnet((mxlag+1):nlag-1,:,:) = (/x_Lead_y(lag|1:mxlag,lat|:,lon|:)/)
    
    print("starting p-value calculation ")
    
    pval_wnet = leadlag_corr_wnet
    pval_wnet = 1.0
    pval_wnet@long_name = "p-value for the lead-lag correlation on wnet"
    
    x_autor= esacr_n(wnet,mxlag_auto,0) ;
    
    isum(:,:)= 0.0
    do ilag = 1, mxlag_auto
        isum = isum + (mxlag_auto-ilag)*x_autor(ilag)*y_autor(ilag,:,:)/mxlag_auto
    end do
    
    Ne = 1.0/(1/mxlag_auto + 2*isum/mxlag_auto) ; effective number of degrees of freedom
    
    ;test static
    tval(:,:,:) = 1.0
    
    pval_wnet = pval
    pval_wnet(:,:,:) = 1.0
    pval_wnet@long_name = "p-value for the lead-lag correlation between wnet and target variable"
    
    ;remove correlation of 1 (on the target grid point with lag = 0) to avoid division by 0.0
    leadlag_corr_wnet = where(leadlag_corr_wnet .gt. 0.99, 0.99, leadlag_corr_wnet)
    ;istat = stat_dispersion(leadlag_corr, dopt )
    
    do ilag = 0, nlag-1
        print("lag: " + ilag)
        tval(ilag,:,:) = (/leadlag_corr_wnet(ilag,:,:)*sqrt( (Ne-2) / (1-leadlag_corr_wnet(ilag,:,:)^2 ) ) /)
        pval_wnet(ilag,:,:) = student_t(tval(ilag,:,:),Ne)
    end do

end if

;----------------------------------------------------------------------
; Save in a netCDF file 
;----------------------------------------------------------------------
; Output file name
if(use_error_tgt) then
    if(use_error_Wvec) then
        filecase = icase + "_err-Wvec-tgt_" + ref_case
    else
        filecase = icase + "_err-tgt_" + ref_case 
    end if
end if


filo = ("leadlag_corr_" + wvec_type + "_div_" + iplev + "hPa_" + ipass + "_" + anom_type + "_" \
        + idomain + "_vs_" + tgtvarname + "_" + tgtpass + "_" + tgt_type + "_"  \
        + tgt_process + "_" + filecase + "_" + orig_res +  "_" + styr + "-" + edyr + "_" + iseason + "_" \
         + igrid + "_" + tgtdomain +  ".nc") 

print("writing " + outdir + "/" +   filo)
system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
fout  = addfile (outdir + "/" + filo, "c")  ; open output file
; explicitly declare file definition mode. Improve efficiency.
;===================================================================
setfileoption(fout,"DefineMode",True)

; create global attributes of the file
;===================================================================
fAtt               = True            ; assign file attributes
fAtt@script   = "Wvec_cor.ncl"
fAtt@Conventions   = "None"   
fAtt@creation_date = systemfunc ("date")  

fileattdef( fout, fAtt )            ; copy file attributes   

;===================================================================
; predefine the coordinate variables and their dimensionality
; Note: to get an UNLIMITED record dimension, we set the dimensionality
; to -1 (or the actual size) and set the dimension name to True.
;===================================================================	 
dimNames = (/"time","lag","lat", "lon"/)  
dimSizes = (/-1, nlag, ntgtlat,  ntgtlon/) 
dimUnlim = (/True, False, False, False/) 

filedimdef(fout,dimNames,dimSizes,dimUnlim)
;===================================================================
; predefine the the dimensionality of the variables to be written out
filevardef(fout, "time"  ,typeof(time),getvardims(time))                          
filevardef(fout, "lag"  ,typeof(lag),getvardims(lag))                          
filevardef(fout, "lat"  ,typeof(lat),getvardims(tgtlat))                          
filevardef(fout, "lon"  ,typeof(lon),getvardims(tgtlon))  
filevardef(fout, "leadlag_corr"  ,typeof(leadlag_corr),getvardims(leadlag_corr))                          
filevardef(fout, "pval_corr"  ,typeof(pval),getvardims(pval))                          
;filevardef(fout, "leadlag_corr_wnet"  ,typeof(leadlag_corr_wnet),getvardims(leadlag_corr_wnet))                          
;filevardef(fout, "pval_corr_wnet"  ,typeof(pval_wnet),getvardims(pval_wnet)) 
filevardef(fout, "Wdiv_avg"  ,typeof(Wdvcfd_avg),getvardims(Wdvcfd_avg))                          
;filevardef(fout, "Wnet"  ,typeof(wnet),getvardims(wnet))                          
if(tgtdomain .ne. "global") then
    filevardef(fout, "tgtvar"  ,typeof(tgtvar),getvardims(tgtvar))                          
end if

;===================================================================
; Copy attributes associated with each variable to the file
; All attributes associated with each variable will be copied.
;====================================================================
filevarattdef(fout,"time" ,time)         
filevarattdef(fout,"lag" ,lag)         ; copy lat attributes
filevarattdef(fout,"lat" ,tgtlat)         ; copy lat attributes
filevarattdef(fout,"lon" ,tgtlon)         ; copy lon attributes
filevarattdef(fout,"leadlag_corr" ,leadlag_corr)                   
filevarattdef(fout,"pval_corr" ,pval)                   
;filevarattdef(fout,"leadlag_corr_wnet" ,leadlag_corr_wnet)                   
;filevarattdef(fout,"pval_corr_wnet" ,pval_wnet)  
filevarattdef(fout,"Wdiv_avg" ,Wdvcfd_avg)                   
;filevarattdef(fout,"Wnet" ,wnet)  
if(tgtdomain .ne. "global") then
    filevarattdef(fout,"tgtvar" ,tgtvar)  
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
fout->lag   = (/lag/)
fout->lat   = (/tgtlat/)
fout->lon   = (/tgtlon/) 
fout->leadlag_corr  = (/leadlag_corr/) 
fout->pval_corr  = (/pval/) 
;fout->leadlag_corr_wnet  = (/leadlag_corr_wnet/) 
;fout->pval_corr_wnet  = (/pval_wnet/) 
fout->Wdiv_avg  = (/Wdvcfd_avg/) 
;fout->Wnet  = (/wnet/) 
if(tgtdomain .ne. "global") then
    fout->tgtvar  = (/tgtvar/) 
end if