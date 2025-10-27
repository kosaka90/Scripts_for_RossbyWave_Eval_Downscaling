load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_code.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/gsn_csm.ncl"
load "$NCARG_ROOT/lib/ncarg/nclscripts/csm/contributed.ncl"
load "/global/u1/k/ksa/NCL/KSA_functions.ncl"
;input files need to be year-long daily mean files
;!!!! use ncrcat_wrf_daily.sh for the DCA test wrf simulations !!!!

begin
    ;***********************************************************************;
    ;  create a timeseries file for a selected variable and for a given time period (up to a year) -->

    ;***********************************************************************;
    pcase = "DCA"
    icase = "dca01"
    varlist = (/"ua","va","zg","tas"/)
    plevel = 200 ;pressure level in hPa

    igrid = "NAM-22_raw"

    indir_root = "/pscratch/sd/k/ksa/simulation/WRF/WACCEM"
    indir = (indir_root + "/" + pcase + "/" + icase)
    outdir = "/pscratch/sd/k/ksa/simulation/WRF/WACCEM/DCA/proc"

    iyear = 2010
    ; imonth = 5
    ; iday = 1

    hrstep = 6 ; 6-hourly time step in the model output
    lbskp = 10
    ; ***********************************************************************
    nvar = dimsizes(varlist) ;number of variables to process

    outfile_info = ""
    exp_goal = ""
    if(icase .eq. "dca01") then
        outfile_info = "ECMWF-ERAINT_evaluation_r1i1p1_PNNL-WRF_v4.6.1"
        exp_goal = "no spectral nudging"
    end if
    if(icase .eq. "dca02") then 
        outfile_info = "ECMWF-ERAINT_evaluation_r1i1p2_PNNL-WRF_v4.6.1"
        exp_goal = "spectral nudging"
    end if

    ; hour array
    hours = ispan(0, 23, hrstep) ; 0, 6, 12, 18
    nhr = dimsizes(hours) ; number of hours in the day

    ;create a list of input files
    infiles = new(nhr,"string")
    do it = 0, nhr - 1
        ihour = hours(it) ; current hour
        infile =("wrfout_d01_" + sprinti("%0.4i", iyear) + "-" + sprinti("%0.2i", imonth) + \
                   "-" + sprinti("%0.2i", iday) + "_" + sprinti("%0.2i", tointeger(ihour)) + "_00_00")
        infiles(it) = infile
    end do

    f = addfiles((indir + "/" + infiles),"r")
    ; grid dimension of the original domain
    ilat = wrf_user_getvar(f, "lat", 0) ;latitude in degrees
    ilon = wrf_user_getvar(f, "lon", 0) ; longitude in degrees
    igriddims = dimsizes(ilat) ;dimensions of the grid
    iny = igriddims(0) ;number of grid points in the y-direction
    inx = igriddims(1) ;number of grid points in the x-direction

    ;indices to get reduced domain without the lateral boundaries
    if(igrid .eq. "NAM-22") then
        lbskp = 10
    end if
    if(igrid .eq. "NAM-22_raw") then
        lbskp = 0
    end if
    if(igrid .ne. "NAM-22_raw") .and. (igrid .ne. "NAM-22") then
        print("Error: igrid " + igrid + " is not recognized.")
        return
    end if
    xst = lbskp
    xen = inx - lbskp -1
    yst = lbskp
    yen = iny - lbskp -1

    lat = ilat(yst:yen, xst:xen) ;output lat and lon
    lon = ilon(yst:yen, xst:xen) ; 

    griddims = dimsizes(lat) ;dimensions of the grid
    ny = griddims(0) ;number of grid points in the y-direction
    nx = griddims(1) ;number of grid points in the x-direction
    dx = f[0]@DX
    dy = f[0]@DY

    ;create x and y coordinates
    x =  fspan(0, dx*(nx-1), nx) ;
    y =  fspan(0, dy*(ny-1), ny) 
	x@standard_name = "projection_x_coordinate" ;
    x@long_name = "x-coordinate in Cartesian system" ;
    x@units = "m" ;
    x@axis = "X" ;
    x!0 = "x"

	y@standard_name = "projection_y_coordinate" ;
    y@long_name = "y-coordinate in Cartesian system" ;
    y@units = "m" ;
    y@axis = "Y" ;
    y!0 = "y"

    lat!0 = "y"
    lat!1 = "x"

    lon!0 = "y"
    lon!1 = "x"

    ; create output time variable ------------------------
    tunits = "days since 2010-01-01 00:00:00"
    topt = 0
    topt@calendar = "standard"
    outtime = cd_inv_calendar(iyear,imonth,iday,0,0,0,tunits, topt)
    outtime!0 = "time" ;set the time dimension name
    outtime@standard_name = "time" ;
	outtime@long_name = "time" ;

    dimNames = (/"time","y", "x"/)  
    dimSizes = (/-1, ny,  nx/) 
    dimUnlim = (/True, False, False/) 

    ;get pressure for interpolation
    ipf = wrf_user_getvar(f, "pressure", -1) ;full pressure in hPa
    pf = ipf(:,:,yst:yen, xst:xen) ;get the pressure without lateral boundary sponge zones
    delete(ipf)

    ;variable loop
    ;iv = 0
    do iv = 0, nvar - 1
        invarname = varlist(iv) ;name of the variable to process
        print("Processing variable: " + invarname)

        outvar = new((/1,ny,nx/), typeof(pf)) ;create an output variable
        outvar!0 = "time" ;set the time dimension name
        outvar!1 = "y" ;set the y dimension name
        outvar!2 = "x" ;set the x dimension name
        outvar&x = x
        outvar&y = y

        if (invarname .eq. "ua") .or. (invarname .eq. "va") then
            if (invarname .eq. "ua") then
                uv = wrf_user_getvar(f, "uvmet", -1) ;earth-relative u and v wind components
                invar = uv(0,:,:,:,:) ;already destaggered            
            else  ;va
                invar = uv(1,:,:,:,:)
            end if

        else if (invarname .eq. "zg") then
            invar = wrf_user_getvar(f, "z", -1) ;geopotential height
        else if (invarname .eq. "tas") then
            invar = wrf_user_getvar(f, "T2", -1) ;
        else
            invar = wrf_user_getvar(f, invarname, -1) 
        end if
        end if
        end if

        dimensions = dimsizes(invar) ;get the dimensions of the variable
        nvardims = dimsizes(dimensions) ;number of dimensions of the variable
        if(nvardims .eq.4) then
            itemp = wrf_interp_3d_z(invar(:,:,yst:yen, xst:xen),pf,plevel) ;interpolate to the selected pressure level
        else if(nvardims .eq.3) then
            itemp = invar(:,yst:yen, xst:xen) ;no interpolation needed
        else
            print("Error: variable " + invarname + " has an unexpected number of dimensions: " + \
                  sprinti("%i", nvardims) + ". Expected 3 or 4 dimensions.")
            continue ;skip to the next variable
        end if
        end if

        iavg = dim_avg_n_Wrap(itemp, 0) ;average over the time dimension

        outvar(0,:,:) = (/iavg/) ;put the averaged variable into the output variable
        outvar@cell_methods = "time: instantaneous time: mean" ;
        outvarname = (invarname + plevel)

        if (invarname .eq. "ua")
            outvar@standard_name = "eastward_wind" ;
            outvar@long_name = "Eastward Wind" ;
            outvar@plev = "200 hPa" ;
            outvar@units = "m s-1" ;
            outvar@description = "rotated to earth-relative eastward wind component" ;
            outvar@original_name = "x-wind component" ;
        end if

        if (invarname .eq. "va")
            outvar@standard_name = "northward_wind" ;
            outvar@long_name = "Northward Wind" ;
            outvar@plev = "200 hPa" ;
            outvar@units = "m s-1" ;
            outvar@description = "rotated to earth-relative northward wind component" ;
            outvar@original_name = "y-wind component" ;
            delete(uv)
        end if

        if (invarname .eq. "zg")
            outvar@standard_name = "geopotential_height" ;
            outvar@long_name = "Geopotential Height" ;
            outvar@plev = "200 hPa" ;
            outvar@units = "m" ;
            outvar@original_name = "perturbation geopotential"
        end if

        if (invarname .eq. "tas")
            outvar@standard_name = "air_temperature" ;
            outvar@long_name = "Near-Surface Air Temperature" ;
            outvar@units = "K" ;
            outvar@original_name = "TEMP at 2 M"
            outvarname = invarname
        end if
        
        print("output variable: " + outvarname)
        printVarSummary(outvar)

        delete([/invar,itemp,iavg,dimensions/])
    ; Output file name
        filo = (outvarname  + "_" + igrid + "_" + outfile_info + "_day_" + \
                    iyear + sprinti("%0.2i", imonth) + sprinti("%0.2i", iday) +  ".nc")
                
        print("writing " +  outdir + "/" +   filo + "...")
                    
        system("/bin/rm -f " + outdir + "/" +   filo)    ; remove if exists
        fout  = addfile (outdir + "/" + filo, "c")  ; open output file
        ; explicitly declare file definition mode. Improve efficiency.

        ;===================================================================
        setfileoption(fout,"DefineMode",True)
        
        ; create global attributes of the file
        ;===================================================================
        fAtt               = True            ; assign file attributes
        fAtt@experiment_description = exp_goal
        fAtt@institution = "PNNL"
        fAtt@contact = "Koichi Sakaguchi, Koichi.Sakaguchi@pnl.gov"

                
        fileattdef( fout, fAtt )            ; copy file attributes   
        
        filedimdef(fout,dimNames,dimSizes,dimUnlim)  ; define dimensions in the file 
        ;===================================================================
        ; predefine the the dimensionality of the variables to be written out
        filevardef(fout, "time"  ,typeof(outtime),getvardims(outtime))                          
        filevardef(fout, "lat"  ,typeof(lat),getvardims(lat))                          
        filevardef(fout, "lon"  ,typeof(lon),getvardims(lon))  
        filevardef(fout, "x"  ,typeof(x),getvardims(x))                          
        filevardef(fout, "y"  ,typeof(y),getvardims(y))                          
        filevardef(fout, outvarname  ,typeof(outvar),getvardims(outvar))                          
        
        ;===================================================================
        ; Copy attributes associated with each variable to the file
        ; All attributes associated with each variable will be copied.
        ;====================================================================
        filevarattdef(fout,"time" ,outtime)         ; copy lat attributes
        filevarattdef(fout,"lat" ,lat)         ; copy lat attributes
        filevarattdef(fout,"lon" ,lon)         ; copy lon attributes
        filevarattdef(fout,"x" ,x)  
        filevarattdef(fout,"y" ,y)  
        filevarattdef(fout,outvarname ,outvar)                   
        
        ; explicitly exit file definition mode. **NOT REQUIRED**
        ;===================================================================
        setfileoption(fout,"DefineMode",False)
        
        ;===================================================================
        ; output only the data values since the dimensionality and such have
        ; been predefined. The "(/", "/)" syntax tells NCL to only output the
        ; data values to the predefined locations on the file.
        ;====================================================================
        fout->time   = (/outtime/)
        fout->lat   = (/lat/)
        fout->lon   = (/lon/) 
        fout->x   = (/x/) 
        fout->y   = (/y/) 
        fout->$outvarname$  = (/outvar/) 
        
        delete([/outvar/])
        delete(fout)

    end do

end
