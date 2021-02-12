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

# Get component based template for component specific flags
include $(COMPONENT_TEMPLATE)

# Build the FFLAGS variable based on requested configurations
FFLAGS_DEFAULT = -fbacktrace -cpp
FFLAGS = $(FFLAGS_DEFAULT) $(COMPONENT_FFLAGS_DEFAULT)
FFLAGS_64BIT = -fdefault-real-8 -fdefault-integer-8
FFLAGS_OPENMP = -fopenmp

# Set the options for various levels of optimizations
FFLAGS_OPT  = -D_IMPI_=4 -g3 -fbacktrace -fPIC -fconvert=big-endian 
FFLAGS_OPT += -static-libgfortran -w -std=legacy -fautomatic 
FFLAGS_OPT += -finit-real=zero -mcmodel=medium -pthread $(COMPONENT_FFLAGS_OPT)
# For now the following is just set to the OPT flags, but this needs to be tested for reproducibility
FFLAGS_REPRO = $(FFLAGS_OPT) $(COMPONENT_FFLAGS_REPRO)

FFLAGS_DEBUG = -O0 -g $(COMPONENT_FFLAGS_DEBUG)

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

# Include flags
INCLUDE_FLAGS = -I./ $(COMPONENT_INCLUDE_FLAGS)

FFLAGS += $(FFLAGS_OPENMP)
FFLAGS += $(INCLUDE_FLAGS)

# Build the LDFLAGS varibles
LDFLAGS = -lmpich -lblas -llapack -static-libgfortran -fopenmp 
LDFLAGS += $(COMPONENT_LDFLAGS)
