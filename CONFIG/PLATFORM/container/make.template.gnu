# Make variables for the gnu compiler in the canesm container
#============================================================

# Fortran
FC = mpifort
FFLAGS_OPT = -O2
FFLAGS_DEBUG = -O0 -g -traceback
FFLAGS_FLOAT_CONTROL = 
FFLAGS_64BIT = -fdefault-real-8 -fdefault-integer-8
FFLAGS_MOD = -J
FFLAGS_CPP = -cpp
FFLAGS_OMP = -fopenmp
FFLAGS_NETCDF = 
FFLAGS_MPI = 
FFLAGS_STATIC = 
FFLAGS_CANDIAG = -fPIC -fconvert=big-endian -fno-range-check

# C 
CC = gcc
### add C flags as necessary

# Include Flags
INCLUDEFLAGS_USR = -I/usr/include

# Linking Flags
LDFLAGS_USR = -L/usr/lib
LDFLAGS_NETCDF = -lnetcdf -lnetcdff
LDFLAGS_CANDIAG_PLT =
