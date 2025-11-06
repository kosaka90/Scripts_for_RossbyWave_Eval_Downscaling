load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_code.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_csm.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/contributed.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/contrib/calendar_decode2.ncl"
load "/global/homes/k/ksa/NCL/ncl_FACETS/mynclfunc_FACETS.ncl"
load "/global/common/software/m1867/NCL/ksa/KSA_functions.ncl"


icase = "dca01"
igrid = "cmip6_256x512" 

invarname = "va200"
namres = "NAM-22_raw"

;stats_type ="bp_25-90days_daily_runavg40_anom" ;
;"day_avg" ;"bp_25-90days_JJA_clim_anom"  ; "bp_25-90days_daily_runavg40_anom"
iyear = 1980
ifreq = "day" 
it = 120  ;the time step as sample (0 or ntime-1 is missing for the 1st or last yr after band-pass filtering)

stats_type = "yseas"  
climyr = "2010-2010"
iseason = "JJA"

clim_type = "yseas"  ;"anom","yseas"  
;clim_type="runavg40" 
; clim_styr = 2010
; clim_edyr = 2010
; clim_avg ="JJA"   ;"daily"
; clim_type= "clim"  ; degrees of smoothness: "clim","clim1","clim2","clim3" in get_clim_remap.ncl

refcase = "ERAI"
refres = "ERAI_g4"

;options for dispersion statistics function
dopt = True
dopt@PrintStat = True

;;;;; specify the input and output directories ;;;;;
indir_root = "/pscratch/sd/k/ksa/simulation/FACETS"
mapdir = "/global/cfs/cdirs/m2637/ksa/gridmaps" 
latlonfile =(mapdir + "/cmip6_256x512_latlon.nc")
projdir = "/global/cfs/cdirs/m2637/ksa"

;grid the target/common global information 
if(igrid .eq. "cmip6_256x512") then

    gf  = addfile (latlonfile, "r")   
    lat = gf->lat
    lon = gf->lon
    nlat = dimsizes(lat)
    nlon = dimsizes(lon)
    
    delete(gf)
end if


;get the RCM data remapped onto the global common grid
indir = (indir_root + "/" + icase + "/" + ifreq + "/" + igrid)
infile = (invarname +  "_" + stats_type + "_" + icase + "_" + namres +   \
            "_"  + sprinti("%0.4i", iyear)  + "_" + igrid + ".nc")  
;get the reference data remapped onto the global common grid
refdir = (indir_root + "/" + refcase + "/" + ifreq + "/" + igrid)
reffile = (invarname +  "_" + stats_type+ "_" + refcase + "_" + refres +   \
                "_"  + sprinti("%0.4i", iyear) + "_" + igrid + ".nc")  

if(stats_type .eq. "yseas") then
    indir = (indir_root + "/climdata/" + stats_type + "/" + igrid)
    infile = (invarname +  "_" + stats_type+ "_avg_" + icase + "_" + namres +   \
                "_"  + climyr + "_" + iseason + "_" + igrid + ".nc")  
    refdir = indir
    reffile = (invarname +  "_" + stats_type+ "_avg_" + refcase + "_" + refres +   \
                    "_"  + climyr + "_" + iseason + "_" + igrid + ".nc")
end if

if(clim_type .eq. "runavg40") then
    indir = (indir_root + "/" + icase + "/" + ifreq + "/clim/" + igrid)
    infile = (invarname +  "_" + stats_type + "_" + clim_type + "_" + icase + "_" + namres +   \
            "_"  + sprinti("%0.4i", iyear)  + "_" + igrid + ".nc")  
    refdir = (indir_root + "/" + refcase + "/" + ifreq + "/clim/" + igrid)
    reffile = (invarname +  "_" + stats_type+ "_" + clim_type + "_" + refcase + "_" + refres +   \
                    "_"  + sprinti("%0.4i", iyear) + "_" + igrid + ".nc")  
end if


f = addfile (indir + "/" + infile, "r")
invar = f->$invarname$

var_dimNames = getvardimnames(invar)
var_dimSizes = getvardimsizes(invar)

ndims = dimsizes(var_dimSizes)
; Check for "time" in var_dimNames array
found_time = False
do i = 0, ndims - 1
    if(var_dimNames(i) .eq. "time") then
        found_time = True
        break
    end if
end do

printVarSummary(invar)
;istat = stat_dispersion(invar , dopt )
if(found_time) then
    print("Time dimension found, reading the time variable")
    time = f->time
    caltime = calendar_decode2 (time,-5)
    stmon = caltime(0,1)
    edmon = caltime(dimsizes(time)-1,1)

    stday = caltime(0,2)
    edday = caltime(dimsizes(time)-1,2)

end if

latname = "none"
lonname = "none"
do i = 0, ndims - 1
    if(var_dimNames(i) .eq. "lat") then
        latname = "lat"
        lonname = "lon"
        break
    end if
end do

if(latname .eq. "none") then
    latname = "latitude"
    lonname = "longitude"
end if

lat = f->$latname$
lon = f->$lonname$
nlat = dimsizes(lat)
nlon = dimsizes(lon)

delete(f)



reff = addfile (refdir + "/" + reffile, "r")


if(found_time) then
    reftime = reff->time
    refcaltime = calendar_decode2 (reftime,-5)
    ist = ind(refcaltime(:,0) .eq. iyear .AND. refcaltime(:,1) .eq. stmon .AND. refcaltime(:,2) .eq. stday)
    ied = ind(refcaltime(:,0) .eq. iyear .AND. refcaltime(:,1) .eq. edmon .AND. refcaltime(:,2) .eq. edday)
    refvar = reff->$invarname$(ist:ied, :, :)

else
    refvar = reff->$invarname$

end if
printVarSummary(refvar)
;istat = stat_dispersion(refvar , dopt )

indfile = (mapdir + "/" + icase + "_boundary_indices_" + namres + "_" + igrid + ".nc")

if(fileexists(indfile)) then
    ;read index file
    ncf = addfile (indfile, "r")

    latind_ew = ncf->latind_ew
    lonind_ns = ncf->lonind_ns
    lonind_east = ncf->lonind_east
    lonind_west = ncf->lonind_west
    latind_north = ncf->latind_north
    latind_south = ncf->latind_south

    nlat_ew = dimsizes(latind_ew)
    nlon_ns = dimsizes(lonind_ns)
    delete(ncf)


else
    ;find missing/non-missing domain boundary
    if(found_time) then
        itemp = invar(it,:,:)   
    else if(ndims .eq.2) then
        itemp = invar(:,:)
    end if
    end if

    ;East and west boundaries 
    ;do loop over lat
    latflag = new(nlat,integer)
    latflag(:) = 0

    do j = 0, nlat-1
        if( all( ismissing(itemp(j,:)) ) ) then
            continue
        else
            latflag(j) = 1
        end if
    end do

    nlat_valid = sum(latflag)

    latind_ew = ind(latflag .eq. 1) 
    lonind_east = new(nlat_valid,integer)
    lonind_west = new(nlat_valid,integer)
    do j = 0, nlat_valid-1
        isample = itemp(latind_ew(j),:)
        lon_valid = ind(.not.ismissing(isample))
        nlon_valid = dimsizes(lon_valid)
        lonind_east(j) = lon_valid(nlon_valid-1)
        lonind_west(j) = lon_valid(0)
        delete(isample)
        delete(lon_valid)
    end do

    ;North and south boundaries 
    ;do loop over lon
    lonflag = new(nlon,integer)
    lonflag(:) = 0

    do j = 0, nlon-1
        if( all( ismissing(itemp(:,j)) ) ) then
            continue
        else
            lonflag(j) = 1
        end if
    end do

    nlon_valid = sum(lonflag)
    lonind_ns = ind(lonflag .eq. 1)
    latind_north = new(nlon_valid,integer)
    latind_south = new(nlon_valid,integer)
    do j = 0, nlon_valid-1
        isample = itemp(:,lonind_ns(j))
        lat_valid = ind(.not.ismissing(isample))
        nlat_valid = dimsizes(lat_valid)
        latind_south(j) = lat_valid(0)
        latind_north(j) = lat_valid(nlat_valid-1)
        delete(isample)
        delete(lat_valid)
    end do  

    nlat_ew = dimsizes(latind_ew)
    nlon_ns = dimsizes(lonind_ns)

    latind_ew@long_name = "Latitude index of the valid domain, associated with lonind_west and lonind_east"
    latind_ew@units = "index"
    latind_ew!0 = "valid_lat_ew"
    lonind_ns@long_name = "Longitude index of the valid domain, associated with latind_south and latind_north"
    lonind_ns@units = "index"
    lonind_ns!0 = "valid_lon_ns"

    lonind_east@long_name = "Longitude index of the eastern boundary along latind_ew"
    lonind_east@units = "index"
    lonind_east!0 = "valid_lat_ew"
    lonind_west@long_name = "Longitude index of the western boundary along latind_ew"
    lonind_west@units = "index"
    lonind_west!0 = "valid_lat_ew"

    latind_north@long_name = "Latitude index of the northern boundary along lonind_ns"
    latind_north@units = "index"
    latind_north!0 = "valid_lon_ns"
    latind_south@long_name = "Latitude index of the southern boundary along lonind_ns"
    latind_south@units = "index"
    latind_south!0 = "valid_lon_ns"

    ;save the boundary indices to a file
    ;output file attribute
    fAtt               = True            ; assign file attributes
    fAtt@source_file   = infile
    fAtt@creation_date = systemfunc ("date")    
    fAtt@script   = "patch_LAMs2global.ncl"   
    fAtt@description   = "indices of the boundaries of the valid domain of a RCM on a global grid"
    fAtt@global_grid = igrid
    fAtt@regional_model = icase
    fAtt@regional_grid = (namres + " NA_CORDEX post-processed grid")

    dimNames = (/"valid_lat_ew", "valid_lon_ns"/)  
    dimSizes = (/nlat_ew,  nlon_ns/) 
    dimUnlim = (/False, False/) 

    system("/bin/rm -f " + indfile)    ; remove if exists

    ncf = addfile (indfile, "c")
    fileattdef( ncf, fAtt )            ; copy file attributes
    filedimdef(ncf,dimNames,dimSizes,dimUnlim)  ; define dimensions in the file

    ; predefine the the dimensionality of the variables to be written out
    filevardef(ncf, "latind_ew"  ,typeof(latind_ew),getvardims(latind_ew))                          
    filevardef(ncf, "lonind_ns"  ,typeof(lonind_ns),getvardims(lonind_ns))     
    filevardef(ncf, "lonind_east"  ,typeof(lonind_east),getvardims(lonind_east))                          
    filevardef(ncf, "lonind_west"  ,typeof(lonind_west),getvardims(lonind_west))                          
    filevardef(ncf, "latind_north"  ,typeof(latind_north),getvardims(latind_north))                          
    filevardef(ncf, "latind_south"  ,typeof(latind_south),getvardims(latind_south))                          

    ; Copy attributes associated with each variable to the file
    filevarattdef(ncf,"latind_ew"  ,latind_ew)
    filevarattdef(ncf,"lonind_ns"  ,lonind_ns)
    filevarattdef(ncf,"lonind_east"  ,lonind_east)
    filevarattdef(ncf,"lonind_west"  ,lonind_west)
    filevarattdef(ncf,"latind_north"  ,latind_north)
    filevarattdef(ncf,"latind_south"  ,latind_south)

    setfileoption(ncf,"DefineMode",False)

    ; output only the data values since the dimensionality and such have

    ncf->latind_ew = (/latind_ew/)
    ncf->lonind_ns = (/lonind_ns/)
    ncf->lonind_east = (/lonind_east/)
    ncf->lonind_west = (/lonind_west/)
    ncf->latind_north = (/latind_north/)
    ncf->latind_south = (/latind_south/)    

    delete(ncf)

    ;check
    ; itest = new(nlat_ew,float)
    ; do j = 0, nlat_ew-1
    ;     ;test(j) = itemp(latind_ew(j),lonind_west(j)-1)
    ;     itest(j) = itemp(latind_ew(j),lonind_east(j)-1)
    ; end do

    ; delete(itest)

    ; itest = new(nlon_ns,float)
    ; do j = 0, nlon_ns-1
    ;     itest(j) = itemp(latind_north(j),lonind_ns(j))
    ;     ;itest(j) = itemp(latind_south(j)+1,lonind_ns(j))
    ; end do
    ;delete(itest)

    delete([/dimNames,dimSizes,dimUnlim,fAtt/])
end if

;define the buffer zone width
if(icase .eq. "regcm4") then
     nbdy_org = 24
end if
if(icase .eq. "wrf") .or. (isStrSubset(icase,"dca")) then
     nbdy_org = 10
end if

if(namres .eq. "NAM-22") .or. (namres .eq. "NAM-22_raw") then
    if(igrid .eq. "cmip6_256x512") then
        res_fac = 2.5
    end if
end if

;sponge zone width in the regridded global grid
nbdy = toint(ceil(nbdy_org/res_fac))
nbdy_hf = toint(ceil(nbdy/2.0))  ;inner half of the buffer zone
print("Buffer zone width in the global grid: " + nbdy + " grid points")

;replace with smoothed values in the buffer zones
;heavier smoothing in the inner buffer zone
invar_filled = invar
invar_filled = where(ismissing(invar), refvar, invar)
invar_bdsm = invar_filled

;patch, smooth, and fill the buffer zones with the smoothed values

;Gaussian smoother
iwgt = filwgts_normal(nbdy,1.0,0)
;longitude (x) direction
if(found_time) then
    smdim = 2
else 
    smdim = 1
end if

invar_smx = wgt_runave_n_Wrap(invar_filled, iwgt, 0, smdim)


;latitude (y) direction
if(found_time) then
    smdim = 1
else 
    smdim = 0
end if
invar_smy = wgt_runave_n_Wrap(invar_filled, iwgt, 0, smdim)

;use 9-point smoother
; p_sm = 0.5
; q_sm = -0.25  ;light smoothing
; invar_smlt = smth9_Wrap(invar_filled, p_sm, q_sm, True)
; q_sm = 0.25  ;heavy smoothing
; invar_smhv = smth9_Wrap(invar_filled, p_sm, q_sm, True)

if(ndims .eq.2) then  ;no time dimension ===================================
    ;east/west boundaries
    do i = 0, nlat_ew-1
        ilat = latind_ew(i)
        ;western boundary
        ;  closer half to the model domain using 9-point smoother
        ; ist = lonind_west(i)-nbdy_hf
        ; ied = lonind_west(i)
        ; invar_bdsm(ilat,ist:ied)  =  invar_smhv(ilat,ist:ied)
        ; ;western boundary, closer half to the outer domain
        ; ist = lonind_west(i)-nbdy
        ; ied = lonind_west(i)-nbdy_hf-1
        ; invar_bdsm(ilat,ist:ied)  = invar_smlt(ilat,ist:ied)

        ;Gaussian smoother
        ist = lonind_west(i)-nbdy
        ied = lonind_west(i)-1
        invar_bdsm(ilat,ist:ied)  =  invar_smx(ilat,ist:ied)

        ;eastern boundary
        ; ;eastern boundary, closer half to the model domain using 9-point smoother
        ; ist = lonind_east(i)
        ; ied = lonind_east(i)+nbdy_hf
        ; invar_bdsm(ilat,ist:ied)  = invar_smhv(ilat,ist:ied)
        ; ;eastern boundary, closer half to the outer domain
        ; ist = lonind_east(i)+nbdy_hf+1
        ; ied = lonind_east(i)+nbdy
        ; invar_bdsm(ilat,ist:ied)  = invar_smlt(ilat,ist:ied)
        
        ;Gaussian smoother
        ist = lonind_east(i)+1
        ied = lonind_east(i)+nbdy
        invar_bdsm(ilat,ist:ied)  =  invar_smx(ilat,ist:ied)

    end do
    delete([/ist,ied/])
    ;north/south boundaries
    do j = 0, nlon_ns-1
        ilon = lonind_ns(j)

        ;Gaussian smoother
        ;southern boundary,
        ist = latind_south(j)-nbdy
        ied = latind_south(j)-1
        invar_bdsm(ist:ied,ilon)  =  invar_smy(ist:ied,ilon)

        ;northern boundary,
        ist = latind_north(j)+1
        ied = latind_north(j)+nbdy
        invar_bdsm(ist:ied,ilon)  = invar_smy(ist:ied,ilon)

        ;9-point smoother
        ; ;southern boundary, closer half to the model domain
        ; ist = latind_south(j)-nbdy_hf
        ; ied = latind_south(j)
        ; invar_bdsm(ist:ied,ilon)  = invar_smhv(ist:ied,ilon)

        ; ;southern boundary, closer half to the outer domain
        ; ist = latind_south(j)-nbdy
        ; ied = latind_south(j)-nbdy_hf-1
        ; invar_bdsm(ist:ied,ilon)  = invar_smlt(ist:ied,ilon)

        ; ;eastern boundary, closer half to the model domain
        ; ist = latind_north(j)
        ; ied = latind_north(j)+nbdy_hf
        ; invar_bdsm(ist:ied,ilon)  = invar_smhv(ist:ied,ilon)

        ; ;eastern boundary, closer half to the outer domain
        ; ist = latind_north(j)+nbdy_hf+1
        ; ied = latind_north(j)+nbdy
        ; invar_bdsm(ist:ied,ilon)  = invar_smlt(ist:ied,ilon)

    end do

else ;with time dimension ===================================
    ;east/west boundaries
    do i = 0, nlat_ew-1
        ilat = latind_ew(i)

        ;Gaussian smoother
        ;western boundary
        ist = lonind_west(i)-nbdy
        ied = lonind_west(i)-1
        invar_bdsm(:,ilat,ist:ied)  =  invar_smx(:,ilat,ist:ied)

        ;eastern boundary
        ist = lonind_east(i)+1
        ied = lonind_east(i)+nbdy
        invar_bdsm(:,ilat,ist:ied)  =  invar_smx(:,ilat,ist:ied)

        ;9-point smoother
        ; ;western boundary, closer half to the model domain
        ; ist = lonind_west(i)-nbdy_hf
        ; ied = lonind_west(i);-1
        ; invar_bdsm(:,ilat,ist:ied)  = invar_smhv(:,ilat,ist:ied)

        ; ;western boundary, closer half to the outer domain
        ; ist = lonind_west(i)-nbdy
        ; ied = lonind_west(i)-nbdy_hf-1
        ; invar_bdsm(:,ilat,ist:ied)  = invar_smlt(:,ilat,ist:ied)

        ; ;eastern boundary, closer half to the model domain
        ; ist = lonind_east(i);+1
        ; ied = lonind_east(i)+nbdy_hf
        ; invar_bdsm(:,ilat,ist:ied)  = invar_smhv(:,ilat,ist:ied)

        ; ;eastern boundary, closer half to the outer domain
        ; ist = lonind_east(i)+nbdy_hf+1
        ; ied = lonind_east(i)+nbdy
        ; invar_bdsm(:,ilat,ist:ied)  = invar_smlt(:,ilat,ist:ied)

    end do
    delete([/ist,ied/])

    ;north/south boundaries
    do j = 0, nlon_ns-1
        ilon = lonind_ns(j)

        ;Gaussian smoother
        ;southern boundary,
        ist = latind_south(j)-nbdy
        ied = latind_south(j)-1
        invar_bdsm(:,ist:ied,ilon)  =  invar_smy(:,ist:ied,ilon)

        ;northern boundary
        ist = latind_north(j)+1
        ied = latind_north(j)+nbdy
        invar_bdsm(:,ist:ied,ilon)  = invar_smy(:,ist:ied,ilon)


        ; ;southern boundary, closer half to the model domain
        ; ist = latind_south(j)-nbdy_hf
        ; ied = latind_south(j);-1
        ; invar_bdsm(:,ist:ied,ilon)  = invar_smhv(:,ist:ied,ilon)

        ; ;southern boundary, closer half to the outer domain
        ; ist = latind_south(j)-nbdy
        ; ied = latind_south(j)-nbdy_hf-1
        ; invar_bdsm(:,ist:ied,ilon)  = invar_smlt(:,ist:ied,ilon)

        ; ;eastern boundary, closer half to the model domain
        ; ist = latind_north(j);+1
        ; ied = latind_north(j)+nbdy_hf
        ; invar_bdsm(:,ist:ied,ilon)  = invar_smhv(:,ist:ied,ilon)

        ; ;eastern boundary, closer half to the outer domain
        ; ist = latind_north(j)+nbdy_hf+1
        ; ied = latind_north(j)+nbdy
        ; invar_bdsm(:,ist:ied,ilon)  = invar_smlt(:,ist:ied,ilon)

    end do


end if

; istat = stat_dispersion(invar_filled , dopt )
; istat = stat_dispersion(invar_bdsm , dopt )

;save the patched and boundary-smoothed data to a file
;output file attribute
fAtt               = True            ; assign file attributes
fAtt@source_file   = infile
fAtt@creation_date = systemfunc ("date")    
fAtt@script   = "patch_LAMs2global.ncl"   
fAtt@description   = "patched RCM data on a global grid with smoothing applied in the buffer zones"
fAtt@global_grid = igrid
fAtt@regional_model = icase
fAtt@regional_grid = (namres + " NA_CORDEX post-processed grid")


dimNames = var_dimNames
dimSizes = var_dimSizes
if(found_time) then
    dimUnlim = (/True, False, False/) 
else
    dimUnlim = (/False, False/) 
end if

outdir = indir
outfile = (invarname +  "_" + stats_type+ "_" + icase + "_" + namres +   \
                "_"  + sprinti("%0.4i", iyear) + "_" + igrid + "_fill_gausm.nc")  
outvarname= (invarname + "_fillsm")

if(stats_type .eq. "yseas") then
    outfile = (invarname +  "_" + stats_type+ "_avg_" + icase + "_" + namres +   \
                "_"  + climyr + "_" + iseason + "_" + igrid + "_fill_gausm.nc")  

end if
if(clim_type .eq. "runavg40") then
    outfile = (invarname +  "_" + stats_type + "_" + clim_type + "_" + icase + "_" + namres +   \
            "_"  + sprinti("%0.4i", iyear)  + "_" + igrid + "_fill_gausm.nc") 

end if

system("/bin/rm -f " + outdir + "/" + outfile)    ; remove if exists
ncf = addfile (outdir + "/" + outfile, "c")
fileattdef( ncf, fAtt )            ; copy file attributes
filedimdef(ncf,dimNames,dimSizes,dimUnlim)  ; define dimensions in the file

; predefine the the dimensionality of the variables to be written out
if(found_time) then
    filevardef(ncf, "time"  ,typeof(time),getvardims(time))    
end if
filevardef(ncf, latname  ,typeof(lat),getvardims(lat))    
filevardef(ncf, lonname  ,typeof(lon),getvardims(lon))    
filevardef(ncf, invarname  ,typeof(invar_filled),getvardims(invar_filled))    
filevardef(ncf, outvarname  ,typeof(invar_bdsm),getvardims(invar_bdsm))    
;filevardef(ncf, "invar_smhv"  ,typeof(invar_smhv),getvardims(invar_smhv))    

; Copy attributes associated with each variable to the file
if(found_time) then
    filevarattdef(ncf,"time"  ,time)
end if
filevarattdef(ncf,latname  ,lat)
filevarattdef(ncf,lonname  ,lon)
filevarattdef(ncf,invarname  ,invar_filled)
filevarattdef(ncf,outvarname  ,invar_bdsm)
;filevarattdef(ncf,"invar_smhv"  ,invar_smhv)

setfileoption(ncf,"DefineMode",False)   
; output only the data values since the dimensionality and such have
; already been defined in the file
if(found_time) then
    ncf->time = (/time/)
end if
ncf->$latname$ = (/lat/)
ncf->$lonname$ = (/lon/)
ncf->$invarname$ = (/invar_filled/)
ncf->$outvarname$ = (/invar_bdsm/)
;ncf->invar_smhv= (/invar_smhv/)

delete(ncf)

