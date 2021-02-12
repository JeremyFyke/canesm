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
FFLAGS = 

# C 
CC = gcc
CFLAGS = 

# Include Flags
INCLUDEFLAGS = -I/usr/include

# Linking Flags
LDFLAGS = -L/usr/lib
LDFLAGS_NETCDF = -lnetcdf -lnetcdff
LDFLAGS_CANDIAG_PLT =
