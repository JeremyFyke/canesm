# GNU compiler chain on

FC := mpifort
LD := mpifort

# Set potential optimization levels
## OPT:   The fastest possible
## DEBUG: Enable debug-compatible flags
## REPRO: Ensures reproducibility while retaining some speed
OPT   ?= 0
DEBUG ?= 0
REPRO ?= 0

# By default, choose the fastest settings to compile
ifeq ($(OPT),0)
ifeq ($(DEBUG),0)
ifeq ($(REPRO),0)
OPT = 1
endif
endif
endif

# Build the FFLAGS variable based on requested configurations
FFLAGS_DEFAULT = -fbacktrace -cpp -I/localscratch/nswart.50803911.0/canesm/CanAM/build/include
FFLAGS = $(FFLAGS_DEFAULT)
FFLAGS_64BIT = -fdefault-real-8 -fdefault-integer-8
FFLAGS_OPENMP = -fopenmp

# Set the options for various levels of optimizations
FFLAGS_OPT  = -D_IMPI_=4 -g3 -fbacktrace -fPIC -fconvert=big-endian -D_IMPI_=4 -static-libgfortran -cpp -w -std=legacy -fautomatic -finit-real=zero -mcmodel=medium -pthread -O3

FFLAGS_DEBUG = -O0 -g
# For now the following is just set to the OPT flags, but this needs to be tested for reproducibility
FFLAGS_REPRO = $(FFLAGS_OPT)

# Add the optimization flags
ifeq ($(OPT),1)
FFLAGS += $(FFLAGS_OPT)
endif
ifeq ($(REPRO),1)
FFLAGS += $(FFLAGS_REPRO)
endif
ifeq ($(DEBUG),1)
FFLAGS += $(FFLAGS_DEBUG)
endif

# Add 64-bit flags if requested
ifeq ($(COMPILE_32BIT),0)
FFLAGS += $(FFLAGS_64BIT)
endif
FFLAGS += $(FFLAGS_OPENMP)

# Build the LDFLAGS varibles
LDFLAGS += -lmpich -lblas -llapack -static-libgfortran -fopenmp
FFLAGS += $(INCLUDE_FLAGS)
