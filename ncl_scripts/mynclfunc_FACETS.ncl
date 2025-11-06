;
; mynclfunc_FACETS.ncl
; collection of my own ncl functions for FACETS. Includes:
;      
load "$NCARG_ROOT/lib/ncarg/nclscripts/esmf/ESMF_regridding.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_code.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_csm.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/contributed.ncl"
; load "/global/common/software/m1867/NCL/ksa/KSA_functions.ncl"  ;NERSC
; load "/global/u1/k/ksa/NCL/KSA_functions.ncl"  ;NERSC

; parameters


undef ("regcm4_uvmet") ; optional, HIGHLY recommended
function regcm4_uvmet (uin:numeric, vin:numeric, \
         lat2d[*][*]:numeric, lon2d[*][*]:numeric, \
         clat[1]:numeric, clon[1]:numeric, projection_type[1]:string)
begin
    ;input arguments:
    ;uin  : u wind component in model grid 
    ;vin  : v wind component in model grid 
    ;lat2d: 2D latitude array of model grid 
    ;lon2d: 2D longitude array of model grid 
    ;clat  ;central latitude of model domain (deg)
    ;clon ;central longitude of model domain (deg), west is negative
    ;projection_type: string, type of projection, only "rotated_mercator" is implemented here
    
    d2r = get_d2r("float")


    if(projection_type .eq. "rotated_mercator") .OR. (projection_type .eq. "ROTMER") then
        print("starting the function regcm4_uvmet for rotated Mercator projection")
    else
        print("Error: only 'rotated_mercator' projection_type is implemented in regcm4_uvmet function")
        return 1
        ;exit
    end if
    
    uout = uin
    vout = vin
    
    plat = clat; Pole latitude (only for rotated Mercator Proj)
                ;"grid_north_pole_latitude" in GADSNcPlot.F90
    plon = clon ;Pole longitude (only for rotated Mercator Proj) 
                    ;"grid_north_pole_longitude"
    ;get variable dimensions                
    vardim = dimsizes(uin)
    ndims = dimsizes(vardim)
    if(ndims .lt.2) then
        print("Error: input uin and vin must be at least 2D arrays")
        return 1
    end if

    if(ndims .eq. 3) then
        nt = vardim(0)
    else
        nt = -1
    end if


    yxdim = dimsizes(lat2d)
    nyxdim = dimsizes(yxdim)
    if(nyxdim .ne. 2) then
        print("Error: input lat and lon must be 2D arrays")
        return 1
    end if

    ny_in = yxdim(0)
    nx_in = yxdim(1)

    ;do loop to get cosdel , sindel = f1, f2 as in the submodule backrotate3_rc
    f1 = new(dimsizes(lat2d),typeof(uin))
    f2 = new(dimsizes(lon2d),typeof(uin)) 
    ;the following calculations of f1 and f2 taken from the subroutine uvrot_rc
    do i = 0 , ny_in-1
        do j = 0 , nx_in-1
            zrla = lon2d(i,j)
            inlat = lat2d(i,j)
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
    if(ndims .eq. 3) then
        do t = 0 , nt-1
            uout(t,:,:) = (/uin(t,:,:)*f1 + vin(t,:,:)*f2/)    
            vout(t,:,:) = (/vin(t,:,:)*f1 - uin(t,:,:)*f2/)    
        end do    
    else
        uout = (/uin*f1 + vin*f2/)    
        vout = (/vin*f1 - uin*f2/)    

    end if

    uout@rotation_applied = "yes"
    vout@rotation_applied = "yes"
    return([/uout, vout/])  ; return as list
end
;***********************************************************************;
; function : get_timearray                                              ;
; wrapper function to create time array for a given year, given 4 inputs:
;iyear[1]:integer    : year
;hrStep[1]:integer   : step size in units of hours (e.g., for daily use 24)
;cdopt[1]:integer    : an integer variable with several attributes attached as
;cdopt = 0 
;cdopt@return_type = "double"
;cdopt@calendar = "standard"
;tunits[1]:string    : time units, e.g., 
;tunits = "hours after 1979-01-01 00:00:00"
;
;e.g., create a time variable attached as coordinate for the NCL function 
;dcalculate_daily_values
;***********************************************************************;

undef ("get_timearray") ; optional, HIGHLY recommended
function get_timearray (iyear[1]:integer,hrStep[1]:integer, \
         cdopt[1]:integer,tunits[1]:string)
;local yyyymmddhh,yyyy,mmddhh,mm,ddhh,dd,hh,mn,sc,cdopt, ; optional
begin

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

