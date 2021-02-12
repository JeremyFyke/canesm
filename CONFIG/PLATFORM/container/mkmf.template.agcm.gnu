# This file contains AGCM specific build flags for the gnu compiler in
#   the canesm container
#========================================================================
#
# Note that this file is used in combination with the main mkmf.template
#   that gets extracted from `CanESM/CONFIG/PLATFORM/${PLATFORM}` at configuration
#   time.

# FFLAGS
COMPONENT_FFLAGS_DEFAULT =
COMPONENT_FFLAGS_OPT = -O3
COMPONENT_FFLAGS_DEBUG =
COMPONENT_FFLAGS_REPRO = 

# INCLUDE FLAGS
COMPONENT_INCLUDE_FLAGS = 

# LINK FLAGS
COMPONENT_LDFLAGS =
