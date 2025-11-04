#!/bin/bash
set -e
module load python 
conda activate ncl  #this conda env has NCO

icase="dca01"
namgrid="NAM-22_raw"

varlist=("ua200" "va200" "zg200" "tas")

indir="/pscratch/sd/k/ksa/simulation/WRF/WACCEM/DCA/proc" 
outdir="/pscratch/sd/k/ksa/simulation/WRF/WACCEM/DCA/proc/cat" 

mkdir -p ${outdir}

if [ "$icase" = "dca01" ]; then
    iens_str="r1i1p1"
else
    iens_str="r1i1p2"
fi


iy="2010"
for ivar in "${varlist[@]}"
do
    outfile=${ivar}_${namgrid}_ECMWF-ERAINT_evaluation_${iens_str}_PNNL-WRF_v4.6.1_day_${iy}0301-${iy}1130.nc

    echo writing ${outdir}/${outfile}

    ncrcat -O -h ${indir}/${ivar}_${namgrid}_ECMWF-ERAINT_evaluation_${iens_str}_PNNL-WRF_v4.6.1_day*.nc ${outdir}/${outfile}

done

#for iy in 1990 1991 1992 1993 1994 1995 1996 1997 1998 1999
# for iy in {1992..2010}
# do
    
#     outfile=${icase}.cam.${freq}_cat.${iy}.nc
    
#     echo writing ${outdir}/${outfile}
    
#     ncrcat -O -h -v U,V,PS,PRESSURE ${indir}/${icase}.cam.${freq}.${iy}-*.nc ${outdir}/${outfile}

# done
