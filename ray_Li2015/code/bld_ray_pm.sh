#! /bin/bash
# K.Sakaguchi, 
#v2 updated on 3/23/2023
#v1 last modified on 1/31/2017
# plan to make this script into a Makefile or python code...

set -e

#icase="ERAI"

raysrc="ray_rk4_nuniform_batch_nml.f90"
rayexe="ray_rk4_nuniform_nml.exe"

imach="pm"  #machine name, "pm" for Perlmutter


#switches to control compile/run sequence -----------
doclean=true  #clean up previously compiled files in the directory

#true to compile the ray tracing code
raybuild=true 

grep "iData =" ${raysrc}

if [ "$imach" = "pm" ] ; then 
     module load cpu
     module load cray-hdf5
     module load cray-netcdf
     
     ncflag="-I$NETCDF_DIR/include  -L$NETCDF_DIR/lib -lnetcdf -lnetcdff"
     flags="-fimplicit-none  -frecursive" #for debugging
     ftn="ftn"
fi

echo "Fortran compiler: " $ftn
echo "netcdf flag: " $ncflag

#clean up previously compiled files
if [ "$doclean" = true ]; then
    rm -rf ray.mod ${rayexe}
fi


#compile the ray tracing code
if [ "$raybuild" = true ]; then
    $ftn -o $rayexe $raysrc $flags $ncflag 
    status=$?
    
    if [ $status -eq 0 ]; then
        echo "successfully built " $rayexe
        echo "moving the execubale to ../run"
        mv $rayexe ../run
    fi

fi
