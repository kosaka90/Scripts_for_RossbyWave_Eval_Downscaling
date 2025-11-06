!
!   FILE : ray_rk4_nuniform_batch_nml.f90
!   Program: ray_rk4_nuniform_nml.exe
!   Purpose: Resolving Ray equations in horizontal non-uniform basic flow using 4th Runger-kutta method.
!   Modified by Koichi Sakaguchi for NERSC 
!   Original version written by Yanjie Li, Sen Zhao, and Jianping Li
!---------------------------------------------------------------------------------------
!
!   Reference: 
!    (1)   Li, Y., J. Li, F. F. Jin, and S. Zhao, 2015: Interhemispheric propagation of stationary
!                Rossby waves in the horizontally nonuniform background flow. J. Atmos. Sci., 72, 3233-3256.
!    (2)   Zhao, S., J. Li, and Y. Li, 2015: Dynamics of an interhemispheric teleconnection across
!                the critical latitude through a southerly duct during boreal winter. J. Climate, 28, 7437-7456.
!
!   Copyright (C) 2015, Yanjie Li, Sen Zhao, and Jianping Li 
!   If you have any questions or comments, please contact us.
!   Our E-mail:lyj@mail.iap.ac.cn, zhaos@lasg.iap.ac.cn, ljp@bnu.edu.cn
!
!   Notice: Please cited the paper and acknowledge the use of this waveray software in any publications.
!--------------------------------------------------------------------------------------
!   Useage:
!   1) Modify the parameters in the module ray below according to your need.
!   2) Compile and Run
!   We have written a detail of parameter descriptions for your easy-reading!
!
!
!!===========================================================================
!! module ray
module ray

implicit none
        
!---[1]---
! parameters for the input wind data grid
! The basic flow i.e. U(mm,nn) and V(mm,nn) is global, U and V are zonal velocity and meridional velocity, respectively.
        integer   ( kind = 2 ), parameter :: mm = 512, nn = 256   ! for cmip6_256x512 grid
        !integer   ( kind = 2 ), parameter :: mm = 288, nn = 192   ! mm = 288, nn = 192 for FV1deg grid
        !integer   ( kind = 2 ), parameter :: mm = 320, nn = 161 ! mm = 320, nn = 161 for ERA40
        


!---[2]---
! parameters for waveray system , contants and working variables, we highly recommended you to not edit them! ----
        real   ( kind = 8 ), parameter :: ra        = 6.371e6,          &  ! radius of the earth
                                          pi        = atan(1.0)*4,      &  ! PI
                                          day       = 86400.,           &  ! 1day = 86400 seconds
                                          omiga     = 2*pi/day,         &  ! rotation angular velocity of the earth
                                          d2r       = pi/180.,          &  ! radian per degree
                                          r2d       = 180./pi,          &  ! degree per radian
                                          dx        = 2*pi/mm,          &  ! longitudinal grid interval 360*pi/(mm*180) in unit of radian
                                          dy        = pi/(nn-1),        &  ! latitudinal grid interval 180*pi/(nn*180) in unit of radian
                                          undef     = 999.0                ! undef value for no physical meaning

 !do not edit this part
        real ( kind = 8 ), dimension( mm, nn ) :: u, ux, uxx, uy, uyy, uxy,    &
                                                  v, vx, vxx, vy, vyy, vxy,    &
                                                  q, qx, qxx, qy, qyy, qxy
        common                                    u, ux, uxx, uy, uyy, uxy,    &
                                                  v, vx, vxx, vy, vyy, vxy,    &
                                                  q, qx, qxx, qy, qyy, qxy


        integer( kind = 4 ), parameter :: nv = 4
                                          

! lat,lon,zwn,mwn
!---[3]---
! parameters for wavesources:
! The waveray relys on the basic flow , so it strongly depends on the inital position (a virtual wave source) because the flow
! is horizontal non-uniform. We want to see where the waverays go when their inital position located in different places on the
! map. For simplicity, we construct a source matrix, which contains cx*cy inital positions, where cx and cy is the number of wave
! sources in x,y directions,respectively. The BottomLeft element of the wave source matrix has a postion located in (lat0,lon0)
! on the map. The wavesource matrix postions(lat,lon) increase eastward by nx and northward by ny in unit of degrees (dx,dy) 
! i.e., nx and ny are degree increment in longitude and latitue, respectively. They will be converted to dx and dy in the code
! default values are set in the following lines: they are overwritten by those in the namelist (ray_namelist.nml)
        real   ( kind = 4 )            ::  lon0 = 110. ,lat0 =-5.0
        integer( kind = 4 )            ::  cx = 35, cy = 11  !cn = cx*cy
        real   ( kind = 4 )            ::  nx = 5.  , ny = 2. 
        integer( kind = 4 )            ::  cn 

! domain extent: from lon0 to lon0 + nx*(cx-1), from lat0 to lat0 + ny*(cy-1)
! E.g., Asia case:  0°N, 50°E, nx = 4, ny = 2, cx = 25, cy  = 13 (goes up to 24°N, and goes east to 146°E)
! for longitude, use 0-360° system (not -180 to 180)

!---[4]---
! parameter for inital zonal wavenumber:
! The waveray depends on the initial zonal wavenumber, so we give a list of initial zonal wavenumber from k0 to k1 (k1>=k0)
! to see how large the initial zonal number impact on the waverays. If k1 == k0, there will be only one waveray. And if k1>k0,
! there will be kn=k1-k0+1 waverays.
        integer( kind = 4 ) , parameter :: k0 = 1   , k1 = 12 , kn = k1 - k0 + 1
        integer( kind = 4 ) , parameter :: dt = 3600, ndays = 30, nt = ndays*day/dt


!---[5]---
! parameters for frequency of wave:
! The softwave calculate waveray of stationary waves defaultly. And if you give non-zero frequency, the softwave can calculate a waveray
! of nonstationary waves.
        real   ( kind = 8 ) :: period , freq   ! freq   = 2*pi/(period*day)    ! For nonstationary waves

!---[6]---
! other I/O related variables (added by K.Sakaguchi)
! most of them are defined in the subroutine run_ray so that some information (e.g., pressure levels,
! simulation name, source location numbers, etc) can be included in the directory/file names
  
        integer   ( kind = 2 ), parameter :: plev = 200   ! pressure level (hPa)

        !simulation/data set name (e.g., CESM case name)
        character ( len = 80 )            :: iData = "None"  

        !input and output directories
        character ( len = 250 )           :: InDir 
        character ( len = 250 )           :: nml_path   
        character ( len = 250 )           :: OutDir   
        character ( len = 250 )           :: inputU
        character ( len = 250 )           :: inputV
        character ( len = 250 )           :: OutPath
        character ( len = 120 )           :: OutFileLatLonP   

        character(len=10) :: lat0_char, lon0_char 
        character(len=4)  :: plev_char
        character(len=5)  :: iseason

        !for log output (KSA)
        integer, parameter :: Error_Unit = 0 
        integer, parameter :: Input_Unit = 5 
        integer, parameter :: Output_Unit = 6 
       
contains
!++ KSA
!!***************************************************************************
subroutine read_parameters(file_path, InDir, OutDir, inputU, inputV, iseason, cx, cy, nx, ny,lon0, lat0, cn)
! namelist-group (binds variables together, for namelist I/O).
        !simulation/data set name (e.g., CESM case name)
        character(len=*),  intent(in)  :: file_path
        
        !input and output directories
        character ( len = 250 ), intent(out)           :: OutDir   
        character ( len = 250 ), intent(out)           :: InDir
        character ( len = 250 ), intent(out)           :: inputU
        character ( len = 250 ), intent(out)           :: inputV
        character ( len = 5), intent(out) :: iseason
        integer( kind = 4 ) , intent(out) ::  cx, cy, cn 
        real   ( kind = 4 ) , intent(out) ::  lon0, lat0
        real   ( kind = 4 ) , intent(out) ::  nx, ny
        !integer, intent(out) :: type_
        integer                        :: file_unit, iostat
        
        ! Namelist definition===============================
        namelist/ray_namelist/ lon0, lat0, cx, cy, nx, ny, &
                               InDir, OutDir, iseason
        
        call open_inputfile(file_path, file_unit, iostat)
        if (iostat /= 0) then
            !! write here what to do if opening failed"
            return
        end if
        
        read (nml=ray_namelist, iostat=iostat, unit=file_unit)
        call close_inputfile(file_path, file_unit, iostat)
        if (iostat /= 0) then
            !! write here what to do if reading failed"
            return
        end if
        
        ! For diagnostics: echo information back to terminal.
        write(Output_Unit,'(">> START: Namelist we read <<")')
        write(Output_Unit, nml=ray_namelist)
        write(Output_Unit,'(">> END: Namelist we read   <<")')
        
        cn = cx*cy
        
        !construct input file paths
        inputU   = trim(InDir) // "/U_200hPa_" // trim(iData) // "_1980-2010_" &
                    // trim(iseason) // ".dat"
        inputV   = trim(InDir) // "/V_200hPa_" // trim(iData) // "_1980-2010_" &
                    // trim(iseason) // ".dat"
                     
        !write(Output_Unit,fmt='(2a)') 'input U file: ', inputU
        !write(Output_Unit,fmt='(2a)') 'input V file: ', inputV
        print *, 'input U file: ', inputU
        
end subroutine read_parameters
!!***************************************************************************
subroutine open_inputfile(file_path, file_unit, iostat)
        !! Check whether file exists, with consitent error message
        !! return the file unit
        character(len=*),  intent(in)  :: file_path
        integer,  intent(out) :: file_unit, iostat

        inquire (file=file_path, iostat=iostat)
        
        if (iostat /= 0) then
            write (Error_Unit, '(3a)') 'Error: file "', trim(file_path), '" not found!'
        end if
        open (action='read', file=file_path, iostat=iostat, newunit=file_unit)
end subroutine open_inputfile
!!***************************************************************************

subroutine close_inputfile(file_path, file_unit, iostat)
        !! Check the reading was OK
        !! return error line IF not
        !! close the unit
        character(len=*),  intent(in)  :: file_path
        character(len=1000) :: line
        integer,  intent(in) :: file_unit, iostat

        if (iostat /= 0) then
            write (Error_Unit, '(2a)') 'Error reading file :"', trim(file_path)
            write (Error_Unit, '(a, i0)') 'iostat was:"', iostat
            backspace(file_unit)
            read(file_unit,fmt='(A)') line
            write(Error_Unit,'(A)') &
                'Invalid line : '//trim(line)
        end if
        close (file_unit)   
end subroutine close_inputfile

!!***************************************************************************
function get_data_name () result(arg)
    implicit none
    character ( len = 80 )            :: arg   

    call get_command_argument(1,arg)
    write(Output_Unit,*) "data name from command argument: ",trim(arg)
end function get_data_name
!-- KSA

!!***************************************************************************
!!
!! subroutine for shell run_ray
!!
    subroutine run_ray
        real ( kind = 8 ), dimension( cn, nt + 1, kn )     ::  rlat, rlon, rzwn, rmwn
        integer( kind = 4 )                                :: sn_flag
        !character (len=20)  :: tmpvalue
        real(kind = 4)  :: ndays, pp, qq
        integer( kind = 2 )                                :: inFileID=0           !KSA
!-----------------------------------------------------------------  
        !Use input information above to get paths to input and output
    
        !convert the numeric input parameters into strings to create the output and input file paths
        write(lat0_char, "(F5.1)") lat0
        write(lon0_char, "(F5.1)") lon0
        write(plev_char, "(I4.2)") plev

        !include the starting lat&lon pts, season name, and pressure level in the output file name
        OutFileLatLonP  = "_lat" // trim(adjustl(lat0_char)) // "_lon" // trim(adjustl(lon0_char)) &
                         // "_" // trim(adjustl(plev_char)) // "hPa_" // trim(iseason)
        
        !combine above information to form the path of the output file
        OutPath = trim(OutDir) // "/" // trim(iData) // trim(OutFileLatLonP)
        !even more descriptions will be added to the file name in the subroutine netcdf_out        
!-----------------------------------------------------------------
    ! period and frequenvy
        freq = 0. ! stationary

        period = 20 ! in day
        if(freq /= 0) then
            freq = 2*pi/(period*day)
            print *, "Non-zero frequency wave ray!"
        end if
      
!-----------------------------------------------------------------
        call ld_nonuniformflow     !load the input basic state flow field (KSA)
         
         call cal_abvort( u, v, q ) !calculate absolute vorticity (KSA)
         call cal_der( u, ux, uxx,  uy, uyy,  uxy ) !calculate spatial derivatives (KSA)
         call cal_der( v, vx, vxx,  vy, vyy,  vxy )
         call cal_der( q, qx, qxx,  qy, qyy,  qxy )

       !!= because of slow varing condition, we need to smooth the qx,qy,qxx,qyy,qxy
         pp = 0.5
         qq = 0.25
        call smth9(qxx,pp, qq)
        call smth9(qyy,pp, qq)
        call smth9(qxy,pp, qq)

        print *, "Tracking largest meridional wave numbers" 
        sn_flag = 1
        ! 1 to use the largest meridional wave number obtained from the subroutine cal_ky (KSA)
        call cal_ray( rlat, rlon, rzwn, rmwn, sn_flag ) 
        !call output( rlon, rlat, rzwn, rmwn,  sn_flag ) !output in ascii file

        call netcdf_out( rlon, rlat, rzwn, rmwn,  sn_flag ) !output in netCDF

        !print *, "largest meridional wave number"
        !sn_flag = 2
        ! 2  to use the second largest meridional wave number (KSA)
        ! In Li et al. 2015, only the rays with sn_flag = 1 are used.
        !call cal_ray( rlat, rlon, rzwn, rmwn, sn_flag ) 
        !call output( rlon, rlat, rzwn, rmwn,  sn_flag )
        
        print *, "End of subroutine run_ray" 

    end subroutine run_ray
!! end of subroutine run_ray
!!***************************************************************************

!!!==========================================================================
!  subroutines Part 1: basic flow section
!  load basic flow , calculate absolute vorticity, derivatives, and smoothing function,
!  calculate basic fields for given point 
!
! 1) ld_nonunifromflow
! 3) cal_abvort( fu, fv, fq )
! 4) cal_der( f, fx, fxx, fy, fyy, fxy )
! 5) smth9( f, p, q)
! 6) cal_bs( lat, lon, fu, fv, fux, fuy, fvx, fvy, fqx, fqy, fqxx, fqxy, fqyx, fqyy)
! 7) bilinear( lat, lon, f, ff )
!!***************************************************************************
!!
!! subroutine for loading basic flow from binary file
!!
    subroutine ld_nonuniformflow
        integer  (2)                            :: m, n,  irec
        real ( kind = 4 ), dimension( mm, nn )  :: U0,V0
        
        !open( 1, file = trim(inputU), form = 'unformatted', access = 'direct', recl = mm ) 
        !original written for ifort
        open( 1, file = trim(inputU), form = 'unformatted', access = 'direct', recl = mm*4 )
        !modified for gfortran by KSA
        do n = 1, nn
                read( 1, rec = n ) (U0( m, n ), m = 1, mm )
        end do
        close( 1 )

        !open( 2, file = trim(inputV), form = 'unformatted', access = 'direct', recl = mm )
        open( 2, file = trim(inputV), form = 'unformatted', access = 'direct', recl = mm*4 )
        do n = 1, nn
               read( 2, rec = n ) (V0( m, n ), m = 1, mm )
        end do
        close( 2 )

        do n = 1, nn
             do m = 1, mm
                u(m,n) = U0(m,n)
                v(m,n) = V0(m,n)
             end do
        end do
        return
    end subroutine ld_nonuniformflow
!!   end of subroutine ld_nonuniformflow
!!***************************************************************************

!!***************************************************************************
!!
!!  subroutine for calculating absulate vorticity
!!
    subroutine cal_abvort( fu, fv, fq )
        real   ( kind = 8 ), dimension( mm, nn ), intent(in)   :: fu, fv
        real   ( kind = 8 ), dimension( mm, nn ), intent(out)  :: fq
        ! work
        real   ( kind = 8 ), dimension( nn )        :: lat
        real   ( kind = 8 ), dimension( mm, nn )    :: u1, u1y, v1x
        integer( kind = 2 )                         :: m, n

        do n = 1, nn
            lat( n )  = -0.5 * pi + ( n - 1 ) * dy
            u1( :, n ) = fu( :, n ) * cos( lat( n ) )
        enddo

        do n = 2, nn - 1
            u1y( :, n ) = ( u1( :, n + 1 ) - u1( :, n - 1 ) ) / ( 2 * dy )
        enddo

        u1y( :, 1 ) = ( u1( :, 2 ) - u1( :, 1 ) ) / ( dy )
        u1y( :, nn ) = ( u1( :, nn ) - u1( :, nn - 1 ) ) / ( dy )

        do m = 1, mm
          if( m == 1 )then
            v1x( m, : ) = ( fv( m + 1, : ) - fv( mm, : ) ) / ( 2 * dx )
          elseif( m == mm )then
            v1x( m, : ) = ( fv( 1, : ) - fv( mm - 1, : ) ) / ( 2 * dx )
          else
            v1x( m, : ) = ( fv( m + 1, : ) - fv( m - 1, : ) ) / ( 2 * dx )
          endif
        enddo

        do n = 2, nn - 1
            do m = 1, mm
                fq( m, n ) = ( v1x( m, n ) - u1y( m, n ) ) / ( ra * cos( lat( n ) ) ) + 2 * omiga * sin( lat( n ) )
            enddo
        enddo
        fq( :, 1 ) = undef 
        fq( :, nn ) = undef
        return
    end subroutine cal_abvort
!!   end of subroutine cal_abvort
!!***************************************************************************


!!***************************************************************************
!!
!!  subroutine for calculating some derivatives
!!
    subroutine cal_der( f, fx, fxx, fy, fyy, fxy )
        real   ( kind = 8 ), dimension( mm, nn ), intent(in)  :: f                      ! input
        real   ( kind = 8 ), dimension( mm, nn ), intent(out) :: fx, fxx, fy, fyy,fxy   ! output
        integer( kind = 2 )                                   :: m, n                   ! work

        do m = 1, mm
            do n = 2, nn - 1
                fy  ( m, n ) = ( f( m, n + 1 ) - f( m, n - 1 ) ) / ( 2 * dy )
                fyy ( m, n ) = ( f( m, n + 1 ) - 2 * f( m, n ) + f( m, n - 1 ) ) / ( dy ** 2 )
            enddo
            fy  ( m, 1  ) = fy  ( m, 2      )
            fy  ( m, nn ) = fy  ( m, nn - 1 )
            fyy ( m, 1  ) = fyy ( m, 2      )
            fyy ( m, nn ) = fyy ( m, nn - 1 )
        enddo

        do n = 1, nn
            do m = 2, mm - 1
                fx  ( m, n ) = ( f( m + 1, n ) - f( m - 1, n ) ) / ( 2 * dx )
                fxx ( m, n ) = ( f( m + 1, n ) - 2 * f( m, n ) + f( m - 1, n ) ) / ( dx ** 2 )
            enddo
            fx  ( 1 , n ) = ( f( 2, n ) - f( mm, n ) ) / ( 2 * dx ) 
            fx  ( mm, n ) = ( f( 1, n ) - f( mm - 1, n ) ) / ( 2 * dx ) 
            fxx ( 1 , n ) = ( f( 2, n ) - 2 * f(1, n) + f( mm, n ) ) / ( dx**2 )
            fxx ( mm, n ) = ( f( 1, n ) - 2 * f( mm, n ) + f( mm - 1, n ) ) / ( dx**2 )
        enddo

        do m = 1, mm
            do n = 2, nn - 1
                fxy ( m, n ) = ( fx ( m, n + 1 ) - fx ( m, n - 1 ) ) / ( 2 * dy )
            enddo
            fxy ( m, 1  ) = fxy ( m, 2      )
            fxy ( m, nn ) = fxy ( m, nn - 1 )
        enddo
        return
    end subroutine cal_der
!!   end of subroutine cal_der
!!***************************************************************************


!!***************************************************************************
!!
!!  perform nine point local smoothing on 2D grids
!!     p = 0.5 , q = -0.25 for light smoothing
!!     p = 0.5 , q = 0.25  for heavy smooothing
    subroutine smth9( f, p, q)
        real   ( kind = 8 ), dimension( mm, nn ), intent(inout) :: f        ! input and output
        real   ( kind = 4 )                     , intent(in)    :: p,q      ! input
        integer( kind = 2 )                                     :: m, n     ! work

        do n = 2, nn-2
            do m = 2, mm -2
                f(m,n) = f( m , n ) +                                                          &
                    p/4.* ( f(m-1,n) + f(m,n-1) + f(m,n+1) + f(m+1,n) - 4.* f(m,n) ) +         &
                    q/4.* ( f(m-1,n-1) + f(m-1,n-1) + f(m+1,n-1) + f(m+1,n+1) - 4.* f(m,n) )
            end do
        end do
        return
    end subroutine smth9
!!  end of subroutine smth9
!!***************************************************************************


!!***************************************************************************
!!
!!  subroutine for calculating basic physical variables for a given position using bilinear interpolation method
!!
    subroutine cal_bs( lat, lon, fu, fv, fux, fuy, fvx, fvy, fqx, fqy, fqxx, fqxy, fqyx, fqyy )
        real( kind = 8 ), intent(in)   :: lat, lon                                                         ! input
        real( kind = 8 ), intent(out)  :: fu, fv, fux, fuy, fvx, fvy,  fqx, fqy, fqxx, fqxy, fqyx, fqyy    ! output

        call bilinear( lat, lon, u   , fu    )
        call bilinear( lat, lon, v   , fv    )
        call bilinear( lat, lon, ux  , fux   )
        call bilinear( lat, lon, vx  , fvx   )
        call bilinear( lat, lon, uy  , fuy   )
        call bilinear( lat, lon, vy  , fvy   )
        call bilinear( lat, lon, qx  , fqx   )
        call bilinear( lat, lon, qy  , fqy   )
        call bilinear( lat, lon, qxx , fqxx  )
        call bilinear( lat, lon, qxy , fqxy  )
        call bilinear( lat, lon, qyy , fqyy  )

!----------------------------------------------------------------------
! check and modified by Sen Zhao, March 24, 2013
! convert u to um
        fu  = fu  / cos( lat )
        fv  = fv  / cos( lat )

! the left fux = d(fu)/d(lamda), right fux = d(fum)/d(lamda), fum = fu/cos(phi)
! the left fuy = d(fu)/d(phi), right fuy = d(fum)/d(phi) = ( d(fu)/d(phi) + fum * sin( phi ) ) / cos(phi), fum = fu/cos(phi)
        fux = fux / ( cos( lat ) )
        fvx = fvx / ( cos( lat ) )
        fuy = ( fuy + fu * sin( lat ) ) / ( cos( lat ) )
        fvy = ( fvy + fv * sin( lat ) ) / ( cos( lat ) )

! the left vars are purely on sphere, but in the eqs, the first der is on mecator, and the second der is on sphere
        fqxx = fqxx / ra
        fqyx = fqxy * ( cos( lat ) ) / ra
        fqxy = fqxy / ra
        fqyy = ( fqyy * ( cos( lat ) ) - fqy * ( sin( lat ) ) ) / ra

! fqx and fqy in the equation is on mecator projection, so convert the spherical coordinate to mecator projection.
! d(fq)/dx = (1/ra)*(d(fq)/dlamda)
! d(fq)/dy = (cos(phi)/ra)*(d(fq)/d(phi))
        fqx = fqx / ra
        fqy = fqy * ( cos( lat ) ) / ra
!----------------------------------------------------------------------
        return
    end subroutine cal_bs
!! end of subroutine cal_bs
!!***************************************************************************


!!**************************************************************************
!!
!!  subroutine for bilinear interpolation
!!
    subroutine bilinear( lat, lon, f, ff )
        real   ( kind = 8 ), dimension( mm, nn ), intent(in)  :: f      ! input
        real   ( kind = 8 )                     , intent(out) :: ff     ! output
        
        integer( kind = 4 )                       :: m, n, m0, n0, icont         ! work
        real   ( kind = 8 ), dimension( mm )      :: slon                        ! work
        real   ( kind = 8 ), dimension( nn )      :: slat                        ! work
        real   ( kind = 8 )                       :: lat, lon, xt, yt            ! work

! This if sentence is to judge the location of the ray. as the data is limited to (0, 2*pi),
! while the ray's longitude may be greater (less) than 2*pi(0), thus we have to transfer it to (0, 2*pi).

        if( lon >= 0. .and. lon < 2 * pi ) then
            lon = lon
        !  elseif( lon > 2. * pi ) then
           elseif( lon >= 2.* pi) then                   ! By Zhao Sen 2012.12.24
            icont = abs( int( lon / ( 2 * pi ) ) )
            lon   = lon - icont * 2 * pi
        elseif( lon < 0. ) then
            icont = abs( int( lon / ( 2 * pi ) ) )
            lon   = lon + ( icont + 1 ) * 2 *pi
        endif

        do m = 1, mm
            slon( m ) = (m - 1) * dx
        enddo
        do n = 1, nn
            slat( n ) = -0.5 * pi + (n - 1) * dy
        enddo

        m0 = 0
        n0 = 0
        do  n = 1, nn - 1
            do  m = 1, mm - 1
                if( lat >= slat( n ) .and. lat < slat( n + 1 ) .and. lon >= slon( m ) .and. lon < slon( m + 1 ) ) then
                    m0 = m
                    n0 = n
                elseif( lat >= slat( n ) .and. lat < slat( n + 1 ) .and. lon >= slon( mm ) .and. lon < 2 * pi ) then
                    m0 = mm
                    n0 = n
                endif
            enddo
        enddo

        xt = ( lon - slon( m0 ) ) / dx
        yt = ( lat - slat( n0 ) ) / dy

        if( m0 == mm ) then
            ff = (1-xt)*(1-yt)*f(m0,n0) + (1-xt)*yt*f(m0,n0+1) + xt*(1-yt)*f(1,n0) + xt*yt*f(1,n0+1)
        else
            ff = (1-xt)*(1-yt)*f(m0,n0) + (1-xt)*yt*f(m0,n0+1) + xt*(1-yt)*f(m0+1,n0) + xt*yt*f(m0+1,n0+1)
        endif
        
        return
    end subroutine bilinear
!!   end of subroutine bilinear
!!***************************************************************************
!  end of subroutines Part 1: basic flow section
!!!==========================================================================


!!!==========================================================================
!  subroutine Part 2: wave ray section
!  
!  1) cal_ky( fu, fv, fqx, fqy, zwn, mwn )
!  2) cal_ray( rlat, rlon, rzwn, rmwn, rootoption)
!  3) rk4( yn, yn1, flag )
!  4) diffun( y, dk)
!  5) cal_vars( lat, lon, zwn, mwn, ug, vg, dzwn, dmwn )
!!***************************************************************************
!!
!!  subroutine for calculating meridional wavenumber for given zonal wavenumber, frequency and physical fields using Cardano's Formula
!!  
    subroutine cal_ky( fu, fv, fqx, fqy, zwn, mv )
        real(kind=8),                  intent(in)   :: fu, fv, fqx, fqy, zwn      ! input
        real(kind=8), dimension ( 3 ), intent(out)  :: mv                        ! output            

        integer( kind = 4)               :: i, i0, i1, i2
        real(kind=8)                     :: ps, ss, st, su, sp, sq, sw, swdp, swdn, sd, arc  ! work
        real(kind=8)                     :: tmpswap, sx(3), mwn(3), amwn(3) 
        integer(kind = 2)                :: bestidx

        ps = freq / zwn
        ! ++++++++++++++++++++++++Cardano's Formula++++++++++++++++ By Dr. Yanjie Li
        if( fv /= 0. ) then
            ss = zwn * ( fu - ps )   / fv
            st =  ( zwn * zwn  + fqx / fv )
            su = zwn * zwn * zwn * ( fu - ps - fqy / ( zwn * zwn ) ) / fv
            sp = - ss * ss / 3. + st
            sq = - ss * st / 3. + 2 * ss ** 3 / 27. + su
            sw = - sq / 2.
            sd = ( sw ) ** 2 + ( sp / 3. ) ** 3
            if( sd > 0. ) then
                swdp = sw + sqrt( sd )
                swdn = sw - sqrt( sd )
                if                ( swdp >= 0. .and. swdn >= 0. ) then
                    sx( 1 ) =   ( swdp ) ** 0.3333 + ( swdn ) ** 0.3333
                else if         ( swdp < 0. .and. swdn >= 0. ) then
                    sx( 1 ) = - ( - swdp ) ** 0.3333 + ( swdn ) ** 0.3333
                else if         ( swdp >= 0. .and. swdn < 0. ) then
                    sx( 1 ) =   ( swdp ) ** 0.3333 - ( -swdn ) ** 0.3333
                else if         ( swdp < 0. .and. swdn < 0. ) then
                    sx( 1 ) = - ( - swdp ) ** 0.3333 - ( -swdn ) ** 0.3333
                endif
                sx( 2 ) = undef
                sx( 3 ) = undef
            else if( sd == 0. ) then
                if( sq > 0. ) then
                          sx( 1 ) = - ( 4 * sq ) ** 0.3333
                          sx( 2 ) = 0.5 * ( 4 * sq ) ** 0.3333
                else
                          sx( 1 ) =  (- 4 * sq ) ** 0.3333
                          sx( 2 ) = -0.5 * ( -4 * sq ) ** 0.3333
                endif
                sx( 3 ) = undef
            else if( sd < 0. .and. sp < 0. ) then
                arc = ( - 3 * sq * sqrt( - 3 * sp ) ) / ( 2. * sp* sp )
                if( arc >= -1. .and. arc <= 1. )then
                    arc = acos( arc ) / 3.
                    sx( 1 ) = 2. * sqrt( - 3. * sp ) * cos( arc ) / 3.
                    sx( 2 ) = - sqrt( - 3. * sp ) * ( cos( arc ) + sqrt( 3. ) * sin( arc ) ) /3.
                    sx( 3 ) = - sqrt( - 3. * sp ) * ( cos( arc ) - sqrt( 3. ) * sin( arc ) ) / 3.
                else
                    sx( : ) = undef
                endif
            else
                sx( : ) = undef
            endif

            do i = 1, 3
                if( sx( i ) /= undef ) then
                    mwn( i ) = sx( i ) - ss / 3.
                else
                    mwn( i ) = undef
                endif
            enddo

            !  add by Zhao Sen : Select best mwn 
            !  if mwn have three roots: mwn(1) is positive, mwn(2) is negative, we ignore mwn(3) because abs(mwn(3))is too large 
            !  if mwn only have one roots: mwn(1) is the only root, mwn(2) = mwn(3) = undef
            ! if ( mwn(1) /= undef .and. mwn(2) /=undef .and. mwn(3) /= undef) then
            !     bestidx = 1
            !     do i = 2 , 3
            !         if ( mwn(i) >= 0. .and. mwn(i) < mwn(bestidx) )then
            !             tmpswap      = mwn(i)
            !             mwn(i)       = mwn(bestidx)
            !             mwn(bestidx) = tmpswap
            !         endif
            !     end do
            !     if( (mwn(2) < 0 .and. mwn(3) < 0. .and. mwn(2) < mwn(3)) .or. (mwn(2) > 0 .and. mwn(3) < 0.)) then
            !         tmpswap = mwn(2)
            !         mwn(2)  = mwn(3)
            !         mwn(3)  = tmpswap
            !     end if
            ! else
            !     do i = 1,3
            !         if ( mwn(i) /=undef .and. mwn(i) > 0 ) then
            !             tmpswap = mwn(i)
            !             mwn(i)  = mwn(1)
            !             mwn(1)  = tmpswap
            !             exit
            !         else
            !             tmpswap = mwn(i)
            !             mwn(i)  = mwn(2)
            !             mwn(2)  = tmpswap
            !             exit
            !         endif
            !     end do     
            ! end if

        else  ! for fv = 0 selection
            do i=1,3
                mwn( i ) = undef
            end do
            ss = fu - ps
            st = fqx / zwn 
            su = zwn * zwn * ( fu - ps - fqy / ( zwn * zwn ) ) 
            sd = st * st - 4 * ss * su
            if ( ss /= 0. ) then
                if( sd >= 0. ) then
                    mwn(1) = ( - st + sqrt(sd) ) / 2. / ss
                    mwn(2) = ( - st - sqrt(sd) ) / 2. / ss                    
                end if
           else
                if( st * su >= 0. ) then
                    mwn(1) = su / st
                else
                    mwn(2) = su / st
                end if
            end if
        end if
!    ; sequencing the meridional wavenumber; (Yanjie Li)
          do i = 1, 3
              if( mwn(i)/= undef )then
                amwn(i) = abs(mwn(i))
              else
                amwn(i) = undef
              endif
          enddo
          i0 = minloc(amwn,1)
          i2 = maxloc(amwn,1)
          do i = 1, 3
            if( i/=i0 .and. i/=i2 )then
              i1 = i
            endif
          enddo  
          !With this sequencing, the output is: (cmnt by KSA)
          mv(1) = mwn(i0)   !written in sn_flag = 1: largest (in absolute value) meridional wave number
          mv(2) = mwn(i1)   !written in sn_flag = 2: second largest (in absolute value) meridional wave number
          mv(3) = mwn(i2)
        return
    end subroutine cal_ky
!!   end of subroutine cal_ky
!!***************************************************************************


!!***************************************************************************
!!
!!  subroutine for calculating ray equations
!!
    subroutine cal_ray( rlat, rlon, rzwn, rmwn, sn_flag)
        ! work
        integer( kind = 4 )                             ::  n, k, i, i0, j, flag, sn_flag
        real( kind = 8 )                                ::  afreq, fu, fv, fux, fuy, fvx, fvy, fqx, fqy, fqxx, fqxy, fqyx, fqyy
        real( kind = 8 ), dimension( cn )               ::  ylat, xlon
        real( kind = 8 ), dimension( 3  )               ::  mwn
        real( kind = 8 ), dimension( nt + 1, nv   )     ::  var

        ! output
        real( kind = 8 ), dimension( cn, nt + 1, kn )      ::  rlat, rlon, rzwn, rmwn

        do n = 1, cn                             ! loop for source matrix
        
            if( mod( n, cx ) .eq. 0 )then
                ylat( n ) = int( n / cx )
                xlon( n ) = cx
            else
                ylat( n ) = int( n / cx ) + 1
                xlon( n ) = mod( n, cx )
            endif

            do k = k0, k1                        ! loop for different inital zonal wavenumber

                var( 1, 1 ) = lat0 * d2r + ( ylat( n ) - 1 ) * ny * d2r
                var( 1, 2 ) = lon0 * d2r + ( xlon( n ) - 1 ) * nx * d2r
                var( 1, 3 ) =  k / ra

                ! calculate inital meridional wavenumber and output information to computer screen
                call cal_bs( var( 1, 1 ), var( 1, 2 ), fu, fv, fux, fuy, fvx, fvy, fqx, fqy, fqxx, fqxy, fqyx, fqyy )
                call cal_ky( fu, fv, fqx, fqy, var( 1, 3 ), mwn )
                
                write( Output_Unit , ('(2f8.3, 2G12.3)') ) fu, fv, fqx, fqy 
                if( mwn(3) /= undef ) then
                    write( Output_Unit , ('(2f8.3, I4,A,3f12.3)') ) var(1,1)*r2d, var(1,2)*r2d, k , "  3 mwn : ", mwn*ra
                else
                    if( mwn(2) /= undef ) then
                        if( mwn(1) /= undef ) then
                            write(Output_Unit,('(2f8.3,I4, A,2f12.3)'))    var(1,1)*r2d, var(1,2)*r2d,k, "  2 mwn : ", &
                             mwn(1)*ra, mwn(2)*ra
                        else
                            write(Output_Unit,('(2f8.3,I4, A,A12,f12.3)')) var(1,1)*r2d, var(1,2)*r2d,k, "  1 mwn : ", &
                             "undef" , mwn(2)*ra
                        end if
                    else
                        if( mwn(1) /= undef ) then
                            write(Output_Unit,('(2f8.3,I4, A,f12.3,A12)')) var(1,1)*r2d, var(1,2)*r2d,k, "  1 mwn : ", & 
                            mwn(1)*ra, "undef"
                        else
                            write(Output_Unit,('(2f8.3,I4,A,A12,A12)'))   var(1,1)*r2d, var(1,2)*r2d,k, "  0 mwn : ",  &
                             "undef" , "undef"
                        end if
                    end if
                end if

                CALL flush(Output_Unit) !need to flush write statement from memory to file (KSA)

                var( 1, 4 ) = mwn( sn_flag )   ! sn_flag = 1: l > 0 , northward   
                                               ! sn_flag = 2: l < 0 , southward
                                               ! sn_flag = 3: l is usual too large , no meaning 
! --- after Yinjie's modification, sn_flag = 1 means the largest abs(mwn), = 2 the middle, and =3 is the smallest abs(mwn)
! the largest (sn_flag = 1) in this setting is plotted in her 2015 JAS paper.

                j   = k - k0 + 1
               
                if( var(1,4) /=undef ) then   ! add by Sen Zhao March 27, 2013 
                                              ! beacuse we need make sure the inital meridional wavenumber is not undef
                    i0 = 0.
                    do i = 1, nt
                        call rk4( var( i, : ), var( i + 1, : ), flag )
                        if( flag == 1 ) then  ! flag = 1 means that we meet undef  at i'th integration step, so we need set ">i" unknow 
                            i0 = i
                            exit
                        endif
                    enddo
                    
                    if ( i0 /= 0. ) then
                        do i = i0, nt+1
                            var( i, : ) = var( i0, : )
                        enddo
                    endif

                    rmwn( n, :, j ) = var( :, 4 ) * ra
                else
                    do i = 1, nt+1
                        var( i, : ) = var( 1, : )
                    enddo
                    rmwn( n, :, j ) = var( :, 4 )
                end if
                
                rlat( n, :, j ) = var( :, 1 ) * r2d
                rlon( n, :, j ) = var( :, 2 ) * r2d
                rzwn( n, :, j ) = var( :, 3 ) * ra
            enddo
        enddo
        return
     end subroutine cal_ray
!!   end of subroutine cal_der
!!***************************************************************************


!!***************************************************************************
!!
!! subroutine for rk4 integration
!!
   subroutine rk4( yn, yn1, flag )
        ! input
        real   ( kind = 8 ), dimension( nv ), intent(in)    :: yn
        ! output
        real   ( kind = 8 ), dimension( nv ), intent(out)   :: yn1
        integer( kind = 4 )                 , intent(out)   :: flag
        ! work                
        integer( kind = 4 )                     :: n,j
        real   ( kind = 8 ), dimension( nv )    :: y, ay
        real   ( kind = 8 )                     :: dk( nv, 4 )

        y( : ) = yn( : )
        call diffun(  y  , dk( :, 1 ) )                            ! calculate K1
        if ( dk( 1, 1 ) /= undef ) then
            call diffun(  y + dk( :, 1 ) * dt / 2.0, dk( :, 2 ) )  ! calculate K2
        else
            dk( :, 2 ) = undef
            dk( :, 3 ) = undef
            dk( :, 4 ) = undef
        endif

        if ( dk( 1, 2 ) /= undef ) then
            call diffun(  y + dk( :, 2 ) * dt / 2.0, dk( :, 3 ) )  ! calculate K3
        else
            dk( :, 3 ) = undef
            dk( :, 4 ) = undef
        endif

        if ( dk( 1, 3 ) /= undef ) then
            call diffun(  y + dk( :, 3 ) * dt      , dk( :, 4 ) )  ! calculate K4
        else
            dk( :, 4 ) = undef
        endif

        flag = 0.
        do j = 1, 4
            if ( dk( 1, j ) == undef ) then
                flag = 1.
                exit
            endif
        enddo

        if ( flag == 1. ) then
            yn1( : ) = yn( : )
        else
            do n = 1, nv
                ay(n) = ( dk( n, 1 )  + 2. * ( dk( n, 2 ) + dk( n, 3 ) ) + dk( n, 4 ) ) / 6.
                yn1( n ) = yn( n ) + dt * ay(n)
            enddo
        endif
        return
    end subroutine rk4
!!  end of subroutine rk4
!!***************************************************************************


!!***************************************************************************
!!
!!     subroutine for RHS of waveray equations (2)
!!
    subroutine diffun( y, dk)
        real( kind = 8 ), dimension( nv )  :: y , dk
        real( kind = 8 )                   :: ug, vg, dzwn, dmwn

        if( abs( y( 1 ) ) < 0.5 * pi ) then
            call cal_vars( y( 1 ), y( 2 ), y( 3 ), y( 4 ), ug, vg, dzwn, dmwn )
            if( ug /= undef ) then
                dk( 1 ) =  vg * cos( y( 1 ) ) / ra
                dk( 2 ) =  ug   / ra
                dk( 3 ) =  dzwn / ra
                dk( 4 ) =  dmwn * cos( y( 1 ) ) / ra
            else
               dk( : ) = undef
            endif
        else
            dk( : ) = undef
            print *, 'the latitude out of limit'
        endif

        return
    end subroutine diffun
!!   end of subroutine diffun
!!***************************************************************************


!!***************************************************************************
!!
!!  subroutine for calculating RHS of waveray equations (1)
!!
    subroutine cal_vars( lat, lon, zwn, mwn, ug, vg, dzwn, dmwn )
        real ( kind = 8 ) , intent(in)  :: lat, lon, zwn, mwn         ! input
        real ( kind = 8 ) , intent(out) :: ug , vg , dzwn, dmwn ! output

        ! work
        real ( kind = 8 ) :: fu , fv , fux, fuy, fvx, fvy, fqx, fqy, fqxx, fqxy, fqyx, fqyy,            &  
                             ps, up, kap, kap2, kap1, kk, con, cln
        call cal_bs( lat, lon, fu, fv, fux, fuy, fvx, fvy, fqx, fqy, fqxx, fqxy, fqyx, fqyy )


        ps  = freq / zwn
        up  = fu - ps
        kap = mwn / zwn
        kap2 = kap * kap
        kap1 = 1 + kap2

        kk   = zwn * zwn * kap1
        con  = 1 - kap * fqx / fqy
        cln  = 1 / con

        ug = fu + (( 1 - kap2 ) * fqy - 2 * kap * fqx ) / ( kk * kap1 )
        vg = fv + ( 2 * kap * fqy + ( 1 - kap2 ) * fqx ) / ( kk * kap1 )


        dzwn = -zwn * ( ( fux + kap * fvx ) + ( kap * fqxx - fqyx ) / kk )
        dmwn = -zwn * ( ( fuy + kap * fvy ) + ( kap * fqxy - fqyy ) / kk )

        return
    end subroutine cal_vars
!!  end of subroutine cal_vars
!!***************************************************************************

!!!==========================================================================
! subroutines for output 
!!***************************************************************************
!!
!! subroutine of output
!!
    subroutine output( rlon, rlat, rzwn, rmwn, sn_flag )
        real      ( kind = 8 ), dimension( cn, nt + 1, kn )    :: rlat, rlon, rzwn, rmwn, ramp, rsfa ! input
        real      ( kind = 8 ), dimension( cn, nt + 1, 6, kn ) :: ugvg ! input      
        integer( kind = 4 )                                    :: sn_flag        
        integer   ( kind = 4 )                                 :: i, n, k, j                 ! work
        character ( len = 20)                                   :: sn_str
        
        if (sn_flag == 1) then
            sn_str = "_LargestMWN"
        else
            sn_str = "_SecondLargestMWN"
        end if
        ! +++Formatted output++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
        open ( 11, file = trim(OutPath)// trim(sn_str) // '_path.txt', form = 'formatted' )
        open ( 22, file = trim(OutPath)// trim(sn_str) // '_waveNum.txt', form = 'formatted' )

        do n = 1, cn
            do i = 1, nt+1
                write( 11, 100 ) ( rlon( n, i, k ), rlat( n, i, k ), k = 1, kn )
                write( 22, 200 ) ( rzwn( n, i, k ), rmwn( n, i, k ), k = 1, kn )
            enddo
        enddo
        close( 11 )
        close( 22 )

100        format( 11( 2x, 2f8.2) )   !lat lon coordinates
!200        format( 11( 2x, 2f7.1 )  )  !zonal and meridional wave numbers
!format modifed by KSA to prevent asteriks-filled fields from too narrow field width 
200        format( 11( 2x, es14.6e3 )  )

        return
    end subroutine output
!!***************************************************************************

!!!==========================================================================
!! subroutine of output in netcdf format
!! added by Koichi Sakaguchi
    subroutine netcdf_out( rlon, rlat, rzwn, rmwn, sn_flag )
        use netcdf
        implicit none

        real      ( kind = 8 ), dimension( cn, nt + 1, kn )  :: rlat, rlon, rzwn, rmwn, ramp, rsfa ! input
        integer   ( kind = 4 )                   :: sn_flag
        integer   ( kind = 4 )                   :: ncid, src_dimid, time_dimid, kn_dimid, &
                                                    srclatid, srclonid, timeid, srcid, &
                                                    knid, rlatid, rlonid, rzwnid, rmwnid
        integer   ( kind = 2 ), parameter        :: NDIMS = 3 ! needs to be parameter to specify dimension
        integer   ( kind = 4 )                   :: i, n, k, j   ! work
        character ( len = 20)                    :: sn_str
        character ( len = 250)                   :: ncfilename, dateStr
        real( kind = 8 )                         :: ilat, ilon
        real( kind = 8 ), dimension( cn )        :: srclat, srclon
        real( kind = 8 ), dimension( nt+1 )      :: time
        integer( kind = 4 ), dimension (cn)      :: srcnum
        integer( kind = 4 ), dimension (kn)      :: ini_zwn
        integer( kind = 4 ), dimension (NDIMS)   :: vardimids
        integer( kind = 4 ), dimension (8)       :: dateAndTimeArray

        !cn is the number of wave source points = cx*cy
        !nt is the number of time steps

        !define the source point dimension and associated lat&lon coordinates
        do n = 1, cn  ! loop for source matrix
            srcnum(n) = n

            if( mod( n, cx ) .eq. 0 )then
                ilat = int( n / cx )
                ilon = cx
            else
                ilat = int( n / cx ) + 1
                ilon = mod( n, cx )
            endif

            srclat(n) = lat0  + ( ilat - 1 ) * ny 
            srclon(n) = lon0  + ( ilon - 1 ) * nx 
        enddo

        !define time dimension
        do i = 1, nt+1
            time(i) = real((i-1)*dt)
        enddo


        do k = 1, kn  ! loop for initial zonal wave number
            ini_zwn(k) = k0 + k - 1
        enddo

        !! debug
        !print*, "source location ID"
        !print'(i3)', srcnum

        !print*, "source latitude"
        !print'(f5.2)', srclat

        !print*, "source longitude"
        !print'(f5.2)', srclon

        !print*, "time"
        !print'(f12.2)', time

        !print*, "initial zonal wave number"
        !print'(i3)', ini_zwn

        call date_and_time(values=dateAndTimeArray)
        !print*, "dateAndTimeArray =", dateAndTimeArray

        ! need to write scalars dx and dy for source lat and lon

        if (sn_flag == 1) then
            sn_str = "_LargestMWN"
        else
            sn_str = "_SecondLargestMWN"
        end if

        ncfilename = trim(OutPath)// trim(sn_str) // '_raypath.nc'

        print*, "netCDFoutput is ", ncfilename

        ! Create the netCDF file. The nf90_clobber parameter tells netCDF to
        ! overwrite this file, if it already exists.
        call check( nf90_create(ncfilename, NF90_CLOBBER, ncid) )


        ! Define the dimensions. NetCDF will hand back an ID for each. 
        call check( nf90_def_dim(ncid, "src", cn, src_dimid) )
        call check( nf90_def_dim(ncid, "time", nt+1, time_dimid) )
        call check( nf90_def_dim(ncid, "ini_zwn", kn, kn_dimid) )

        ! Define the variable. The type of the variable in this case is
        ! NF90_INT (4-byte integer).

        ! The dimids array is used to pass the IDs of the dimensions of
        ! the variables. Note that in fortran arrays are stored in
        ! column-major format.
        vardimids =  (/src_dimid, time_dimid, kn_dimid/)

        call check( nf90_def_var(ncid, "src_id", NF90_INT, src_dimid, srcid) )
        call check( nf90_def_var(ncid, "time", NF90_REAL, time_dimid, timeid) )
        call check( nf90_def_var(ncid, "ini_zwn", NF90_INT, kn_dimid, knid) )
        call check( nf90_def_var(ncid, "srclat", NF90_REAL, src_dimid, srclatid) )
        call check( nf90_def_var(ncid, "srclon", NF90_REAL, src_dimid, srclonid) )
        call check( nf90_def_var(ncid, "raylat", NF90_REAL, vardimids, rlatid) )
        call check( nf90_def_var(ncid, "raylon", NF90_REAL, vardimids, rlonid) )
        call check( nf90_def_var(ncid, "rayzwn", NF90_REAL, vardimids, rzwnid) )
        call check( nf90_def_var(ncid, "raymwn", NF90_REAL, vardimids, rmwnid) )

        !put variable attributes
        call check(nf90_put_att(ncid, timeid, "units", "seconds"))
        call check(nf90_put_att(ncid, knid, "long_name", "Initial zonal wave number"))
        call check(nf90_put_att(ncid, srcid, "long_name", "Wave source location ID"))
        call check(nf90_put_att(ncid, srclatid, "long_name", "Wave source latitude"))
        call check(nf90_put_att(ncid, srclatid, "units", "degrees"))
        call check(nf90_put_att(ncid, srclonid, "long_name", "Wave source longitude"))
        call check(nf90_put_att(ncid, srclonid, "units", "degrees"))

        call check(nf90_put_att(ncid, rlatid, "long_name", "Wave ray latitude"))
        call check(nf90_put_att(ncid, rlatid, "units", "degrees"))
        call check(nf90_put_att(ncid, rlonid, "long_name", "Wave ray longitude"))
        call check(nf90_put_att(ncid, rlonid, "units", "degrees"))
        call check(nf90_put_att(ncid, rzwnid, "long_name", "Zonal wave number"))
        call check(nf90_put_att(ncid, rzwnid, "units", "unitless"))
        call check(nf90_put_att(ncid, rmwnid, "long_name", "Meridional wave number"))
        call check(nf90_put_att(ncid, rmwnid, "units", "unitless"))

        !also global attributes of the output file
        call check(nf90_put_att(ncid,NF90_GLOBAL, "title", "Rossby Wave Ray Tracing"))
        call check(nf90_put_att(ncid,NF90_GLOBAL, "case", trim(iData)))
        call check(nf90_put_att(ncid,NF90_GLOBAL, "reference", "Y.Li et al. 2015, JAS"))

        ! End define mode. This tells netCDF we are done defining metadata.
        call check( nf90_enddef(ncid) )

        ! Write the pretend data to the file.
        call check( nf90_put_var(ncid, srcid, srcnum) )
        call check( nf90_put_var(ncid, timeid, time) )
        call check( nf90_put_var(ncid, knid, ini_zwn) )
        call check( nf90_put_var(ncid, srclatid, srclat) )
        call check( nf90_put_var(ncid, srclonid, srclon) )
        call check( nf90_put_var(ncid, rlatid, rlat) )
        call check( nf90_put_var(ncid, rlonid, rlon) )
        call check( nf90_put_var(ncid, rzwnid, rzwn) )
        call check( nf90_put_var(ncid, rmwnid, rmwn) )

        ! Close the file. This frees up any internal netCDF resources
        ! associated with the file, and flushes any buffers.
        call check( nf90_close(ncid) )

    !output++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++


    end subroutine netcdf_out
!!***************************************************************************

!!!==========================================================================

!Check (ever so slightly modified from www.unidata.ucar.edu)
!:======================================================================
    subroutine check(istatus)
        use netcdf
        implicit none
        integer, intent (IN) :: istatus
        if (istatus /= nf90_noerr) then
            write(Error_Unit,*) trim(adjustl(nf90_strerror(istatus)))
        end if
    end subroutine check
!:====================================================================== 


!!***************************************************************************   
end module ray
!! end of module ray
!!===========================================================================


!!===========================================================================
!!
!!  main program ray_rk4_nuniform
!!
    program ray_rk4_nuniform
        use ray
        
        iData = get_data_name()
        nml_path="./ray_namelist.nml"
        
        call read_parameters(nml_path, InDir, OutDir, inputU, inputV, iseason,&
              cx, cy, nx, ny,lon0, lat0, cn)
        
        call run_ray
        
        stop "ok"
    end program ray_rk4_nuniform
!! end of program ray_rk4_nuniform
!!===========================================================================
