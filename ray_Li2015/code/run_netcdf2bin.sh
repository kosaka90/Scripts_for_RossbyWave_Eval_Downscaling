#! /bin/bash
# K.Sakaguchi, 
#v2 updated on 3/23/2023
#v1 last modified on 1/31/2017
# plan to make this script into a Makefile or python code...

set -e


nc2binsrc="UVclim_netcdf2bin_cmdinput_nml.f90"
nc2binexe="UVclim_netcdf2bin_cmdinput_nml.exe"
#make sure to edit netcdf2bin_namelist.nml!!


#icase="cam-mpas_mp137218a"
#iclim="06"  #season (or month as 06, 08, etc) name of climatology
#"regcm4_NAM-22", "ERAI","wrf_NAM-22","cam-mpas_mp137218a","mpi-esm-lr"
# nc2binsrc="UVclim_netcdf2bin_cmdinput.f90"
# nc2binexe="UVclim_netcdf2bin_cmdinput_${icase}.exe"

imach="pm"  #machine name, "pm" for Perlmutter

#switches to control compile/run sequence -----------
doclean=false  #clean up previously compiled files in the directory

#true to compile the input format conversion code
nc2binbuild=false 
#run the format conversion program
nc2binrun=true 

if [ "$imach" = "pm" ] ; then 
     module load cpu
     module load cray-hdf5
     module load cray-netcdf
     
     ncflag="-I$NETCDF_DIR/include  -L$NETCDF_DIR/lib -lnetcdf -lnetcdff"
     ftn="ftn"
fi

echo "Fortran compiler: " $ftn
echo "netcdf flag: " $ncflag

#clean up previously compiled files
if [ "$doclean" = true ]; then
    rm -rf ray.mod ${nc2binexe}  ${rayexe}
fi

#compile the input format conversion code
if [ "$nc2binbuild" = true ]; then

    #gfortran -o $rayexe $raysrc $ncflag 
    $ftn -o $nc2binexe $nc2binsrc $ncflag 
    status=$?
    
    if [ $status -eq 0 ]; then
        echo "successfully built " $nc2binexe
        echo "moving the execubale to ../bin"
        cp $nc2binexe ../bin/$nc2binexe
    fi

fi


#run the format conversion program
if [ "$nc2binrun" = true ]; then

    ../bin/$nc2binexe 
fi

