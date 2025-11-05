#!/bin/bash -l
#SBATCH -A m1867
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH -C cpu
#SBATCH -q shared
#SBATCH -t 24:00:00
##SBATCH -q debug
##SBATCH -t 00:10:00
#SBATCH -J ERAI_Tibet_06 
#SBATCH --mail-type=END,FAIL
#SBATCH --mail-user=koichi.sakaguchi@pnnl.gov
#SBATCH -L cfs


module list
#--------------------------

#run the executable
/global/cfs/cdirs/m2637/ksa/ray/run/ray_rk4_nuniform_nml.exe ERAI &> ray_ERAI_06_jobid$SLURM_JOB_ID.log

