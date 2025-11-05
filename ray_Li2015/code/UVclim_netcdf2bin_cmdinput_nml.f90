program UVclim_netcdf2bin

!-- based on a generic netcdf file reader (read_netcdf.f90) that uses the netcdf fortran 90 interface.
!-- Original: Mark Branson, 2/2007
!-- For more info, see:  
!--   http://www.unidata.ucar.edu/software/netcdf/docs/netcdf-f90/

!-- Koichi Sakaguchi
!-- use run_ray.csh to compile and run, with the input file path specified in the code
!-- so different input data requires compiling the code. Plan to use namelist in the future.

! Contains two subroutines as internal subprograms, which is not generally recommended:
! "internal subprograms have direct access to the data (and other internal subprograms) of 
! their host. This form of unstructured data access may be tempting on the short-term, 
! but generally has a negative effect on the readability of the software."
! Chirila and Lohmann, 2015 

  use netcdf
  implicit none

  integer :: m, n, irec, i, k, mm, nn       
  integer :: ncid, varid, dimid, ndims, nvars, nglobalatts, unlimdimid, latid, lonid
  integer :: dimlen, attlen, att_type
  integer :: vardims, varnatts, vartype, nlat, nlon
  integer, dimension(nf90_max_var_dims) :: vardimids
  integer, dimension(:), allocatable :: dimsize
  real, dimension(:), allocatable :: lat, lon
  real( kind = 4 ), dimension(:,:), allocatable :: u, v
  logical :: exans
  character(len=80) :: dname, attname, attvalue, varname, icase
  character(len=20) :: vtype
  character(len=80), dimension(:), allocatable :: dimname
  character(len = 250 )   :: outdir
  character(len = 250 )   :: Uoutfile 
  character(len = 250 )   :: Voutfile
  character(len = 250 )   :: indir
  character(len = 250 )   :: infile
  character(len = 250 ), parameter :: nml_path="./netcdf2bin_namelist.nml"   
  character(len=5) :: iseason
  integer :: plevel   !hPa
  integer :: styr    
  integer :: edyr    

   !for log output (KSA)
  integer, parameter :: Error_Unit = 0 
  integer, parameter :: Input_Unit = 5 
  integer, parameter :: Output_Unit = 6 

!------------------------------------------!
! get inut parameters from the namelist
        
  call read_parameters(nml_path, indir, outdir,icase, iseason, plevel, styr, edyr) 

  call get_filepath(indir,outdir,icase, iseason, plevel, styr, edyr, infile, Uoutfile,Voutfile )
  

!-- ensure that the chosen input file actually exists
  !write(*,*) 'Enter a netcdf file:'
  !read(*,'(a80)') infile
  inquire(file=trim(infile),exist=exans)

  if (exans) then
    write(*,*) '*** Info for ',trim(infile),' ***'
    
!-- open the netcdf input file
    call check( nf90_open(infile, NF90_NOWRITE, ncid) )
  
!-- get some general information:  
!--   1) number of dimensions
!--   2) number of variables
!--   3) number of global attributes
!--   4) id of unlimited dimension

    call check( nf90_inquire(ncid, nDims, nVars, nGlobalAtts, unlimdimid) )

    write(*,*) '# of dimensions = ',ndims
    write(*,*) '# of variables = ',nvars
    write(*,*) '# of global attributes = ',nglobalatts
    if (unlimdimid == -1) then
      write(*,*) 'There is no unlimited dimension defined for this file.'
    else
      write(*,*) 'id of unlimited dimension = ',unlimdimid
    endif
    write(*,*)
    
    allocate(dimname(ndims),dimsize(ndims))

!-- print out the dimension info
    do n = 1,ndims
       call check( nf90_inquire_dimension(ncid, n, dname, dimlen) )
       write(*,*) '>>> dimension name = ',trim(dname), ' length = ',dimlen
       dimname(n) = dname; dimsize(n) = dimlen
    enddo
    write(*,*)

!-- grab the data 
!-- get variable ID and other infor to read latitude
    call check( nf90_inq_varid(ncid, "latitude", latid) )
    write(*,*) '>>> varID for latitude = ', latid
    call check( nf90_inq_dimid(ncid, "latitude", dimid) )
    write(*,*) '>>> dimID for dimension latitude = ', dimid
    write(*,*) 'dimsize of the dimension latitude = ', dimsize(dimid)
    nlat = dimsize(dimid)
    allocate(lat(nlat))

    call check( nf90_get_var(ncid, latid, lat) )    
       
    nn = nlat  !follows Li et al code syntax
     write(*,*) 'nn:', nn

!-- get variable ID and other infor to read longitude
    call check( nf90_inq_varid(ncid, "longitude", lonid) )
    write(*,*) '>>> varID for longitude = ', lonid
    call check( nf90_inq_dimid(ncid, "longitude", dimid) )
    write(*,*) '>>> dimID for dimension longitude = ', dimid
    write(*,*) 'dimsize of the dimension longitude = ', dimsize(dimid)
    nlon = dimsize(dimid)
    allocate(lon(nlon))

    call check( nf90_get_var(ncid, lonid, lon) )    
    
       
    mm = nlon  !follows Li et al code syntax
    write(*,*) 'mm:', mm

!-- get variable ID and other info to read u
    !call check( nf90_inq_varid(ncid, "uave", varid) ) use smoothed U
    call check( nf90_inq_varid(ncid, "usm", varid) )
    write(*,*) '>>> varID for u = ', varid
   
    call check( nf90_inquire_variable(ncid, varid, varname, vartype,  &
                    vardims, vardimids, varnatts) )
    write(*,'(3a)',advance='no') '>>> variable name = ',trim(varname), '('
       do i = 1,vardims
         if (i < vardims) then
           write(*,'(2a)',advance='no') trim(dimname(vardimids(i))), ','
         else
           write(*,*) trim(dimname(vardimids(i))), ')'
         endif
       enddo
    
    allocate(u(nlon,nlat))

    call check( nf90_get_var(ncid, varid, u) )   
 
    !write(*,*) 'u:', u(1:10,1:10)


!-- get variable ID and other info to read v
    !call check( nf90_inq_varid(ncid, "vave", varid) )  use smoothed V
    call check( nf90_inq_varid(ncid, "vsm", varid) )
    write(*,*) '>>> varID for v = ', varid
   
    call check( nf90_inquire_variable(ncid, varid, varname, vartype,  &
                    vardims, vardimids, varnatts) )
    write(*,'(3a)',advance='no') '>>> variable name = ',trim(varname), '('
       do i = 1,vardims
         if (i < vardims) then
           write(*,'(2a)',advance='no') trim(dimname(vardimids(i))), ','
         else
           write(*,*) trim(dimname(vardimids(i))), ')'
         endif
       enddo


    allocate(v(nlon,nlat))

    call check( nf90_get_var(ncid, varid, v) )   
 
    !write(*,*) 'v:', v(1:10,1:10)


  else 
    write(*,*) 'The selected netcdf file ',trim(infile),' could not be opened.'
  endif


  call check( nf90_close(ncid) )

  !-- write binary files for u and v -------------------------------------------------
   !write(*,*) 'U Output file: ', Uoutfile
   !write(*,*) 'V Output file: ', Voutfile

  open( 1, file = trim(Uoutfile), form = 'unformatted', access = 'direct', status="unknown", recl = mm*4 )
  !RECL = integer-value must be present for DIRECT files. It is the length in bytes of each record in the file. 
  !RECL has to be nlon*4 for kind = 4 real. If not, get runtime error: Write exceeds length of DIRECT access record
  ! here each record corresponds to each latitude, n
  do n = 1, nn
          write( 1, rec = n) (u( m, n ), m = 1, mm ) 
         ! implied do loop
         
  end do
  close( 1 )

  open( 2, file = trim(Voutfile), form = 'unformatted', access = 'direct', status="unknown", recl = mm*4 )
  do n = 1, nn
         write( 2, rec = n ) (v( m, n ), m = 1, mm )
  end do
  close( 2 )


  deallocate(u,v)
  
  contains

    subroutine check(status)
        ! check the error status returned by netCDF utilities
        integer, intent(in) :: status

        if (status /= nf90_noerr) then 
          print *, trim(nf90_strerror(status))
          stop "Stopped"
        endif

    end subroutine check  
  
    !!***************************************************************************
    subroutine read_parameters(nml_path, indir, outdir,icase, iseason, plevel, styr, edyr)
    ! namelist-group (binds variables together, for namelist I/O).
        !simulation/data set name (e.g., CESM case name)
        ! internal subroutines should have access to the global variable...
        !  character(len=*),  intent(in)  :: nml_path
        !input and output directories
        character(  len = 250 ), intent(in) :: nml_path
        character ( len = 250 ), intent(out)           :: indir   
        character ( len = 250 ), intent(out)           :: outdir
        character ( len = 80 ), intent(out)           :: icase
        character ( len = 5), intent(out) :: iseason
        integer, intent(out) ::  plevel
        integer, intent(out) ::  styr
        integer, intent(out) ::  edyr
        integer             :: file_unit, iostat

        ! Namelist definition===============================
        namelist/netcdf2bin_namelist/ indir, outdir,icase, iseason, plevel, styr, edyr

        call open_inputfile(nml_path, file_unit, iostat)
        if (iostat /= 0) then
            !! write here what to do if opening failed"
            !! write here what to do if reading failed"
            print *, "failed opening the namelist"
            stop
        end if

        read (nml=netcdf2bin_namelist, iostat=iostat, unit=file_unit)
        call close_inputfile(nml_path, file_unit, iostat)
        if (iostat /= 0) then
            !! write here what to do if reading failed"
            print *, "failed closing the namelist"
            stop
        end if

        ! For diagnostics: echo information back to terminal.
        write(Output_Unit,'(">> START: Namelist we read <<")')
        write(Output_Unit, nml=netcdf2bin_namelist)
        write(Output_Unit,'(">> END: Namelist we read   <<")')

    end subroutine read_parameters

    subroutine get_filepath (indir,outdir,icase, iseason, plevel, styr, edyr, infile, Uoutfile,Voutfile )
        character ( len = 250 ), intent(out)     :: infile, Uoutfile, Voutfile   
        character ( len = 250 ), intent(in)      :: indir, outdir
        character ( len = 80 ),  intent(in)      :: icase
        character ( len = 5), intent(out) :: iseason
        integer, intent(in) ::  plevel, styr, edyr
        character(len=4)  :: plev_char
        character(len=4)  :: styr_char
        character(len=4)  :: edyr_char

        !convert integer to string/character for file path
        !https://stackoverflow.com/a/5830123/20647995
        if( plevel < 1000 .AND. plevel > 99) then
            write(plev_char, "(I3.0)") plevel
        end if

        write(styr_char, "(I4.4)") styr
        write(edyr_char, "(I4.4)") edyr

        infile = trim(indir) // "/UVsmoothed_" // trim(plev_char) // "hPa_" // trim(icase) // "_" &
                 // trim(styr_char) // "-" // trim(edyr_char) // "_" // trim(iseason) // ".nc"

        print *, 'input file: ', trim(infile)
         
        Uoutfile   = trim(outdir) // "/U_" // trim(plev_char) // "hPa_" // trim(icase) // "_" // & 
                     trim(styr_char) // "-" // trim(edyr_char) // "_" // trim(iseason) // ".dat"

        Voutfile   = trim(outdir) // "/V_" // trim(plev_char) // "hPa_" // trim(icase) // "_" // & 
                     trim(styr_char) // "-" // trim(edyr_char) // "_" // trim(iseason) // ".dat"

        print *, 'output U file: ', trim(Uoutfile)
        print *, 'output V file: ', trim(Voutfile)
    
    end subroutine get_filepath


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

end program UVclim_netcdf2bin
