!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Subroutine to calculate nitrification.
!!
!!Nitrogen uptake has been formulated as \f$Denitveg(i,j)=mu_{denit}*f_{denit,sw}(i)*f_{denit,T}(i,j)*no3_mass(i,j)\f$.
!!Other studies (e.g., Lin et al. (2000) [Modelling a global biogeochemical nitrogen cycle...,Ecological Modelling, p89-110],
!!and Huang et al. (2011) [Analysis of nitrogen controls on carbon and water exchanges...,Ecological Modelling, p3743-3760])
!!have been also used a similar approach though with different forms of functions.
!!Here, (\f$f_{denit,T}(i,j)\f$) is a Q10 temperature function, (\f$f_{denit,sw}(i)\f$) is a function of soil water content,
!!and \f$no3_mass(i,j)\f$ is available nitrate concentration (i.e., NO3- pool).

!!The parameter \f$mu_{denit}(day^{-1})\f$ represents the constant rate of denitrification which is determined by model
!!calibration.
!!
!!\f$f_{nit,T}=2**((T-T_{opt,denit})/10)\f$, following Zaehle anf Friend (2010) and Li et al. (2000). Soil temperature has
!!been averaged over the upper soil layers above nitdenitdpth. Also, following Xu-Ri and Prentice (2008) [Terrestrial
!!nitrogen cycle simulation with a dynamic global vegetation model], denitrification is assumed to only occur in anaerobic
!!microsites within the top 50 cm soil layer. The optimum temperature for denitrification (\f$T_{opt,denit}\f$) is set to
!!22.5 C following Li et al. (2000) [A process-oriented model of N2O and NO emissions from forest soils:1.Model development.
!!J. of Geophysical Res., p4369-4384].
!!
!!The function \f$f_{nit,sw}(i) = 1.-tanh(2.5*((1-soilwavg(i))/(1.-denitswthrsh))**2)\f$ has been chosen to resemble Fig. (5)
!!in Porporato et al. (2003) [Hydrologic controls on soil carbon and nitrogen cycles. I. Modeling scheme. Adv. in Water
!!Resources, p45-58]. soilwavg has been also averaged over the upper soil layers above nitdenitdpth.
!!



subroutine uptake(il1, il2, sort, fcancmx, deltat, zbotw, delzw, thliq, rootdpth, qfc, ntchlveg, ntchsveg, &
                  ntchrveg, nh4_mass, no3_mass,                                                            &
                 !--- input variables above this line
                  ndemandveg, ndemand, nuptakeveg, nuptake)
                 !--- output variables above this line

!-------------------------------------------------
! 06 Nov. 2018: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, c2n_leaf, c2n_stem, c2n_root

implicit none

!ignd: Number of soil layers
!icc : Number of ctem PFTs, currently 9
!ilg : Number of grid cells in each latitude circle

!----- inputs
integer                               :: il1         !<il1=1
integer                               :: il2         !<il2=ilg (no. of grid cells in latitude circle)
real                                  :: deltat      !<CTEM timestep in days
integer,dimension(icc)                :: sort        !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real,dimension(ilg,icc)               :: ntchlveg    !<net change in gleaf biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)               :: ntchsveg    !<net change in stem biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)               :: ntchrveg    !<net change in root biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)               :: fcancmx     !<max. fractional coverage of ctem's 9 pfts
real,dimension(ilg,ignd)              :: delzw       !<thicknesses of the soil layers (m)
real,dimension(ilg,ignd)              :: thliq       !<liquid moisture content of soil layers \f$[m^3 m^{-3} ]\f$
real,dimension(ilg,ignd)              :: zbotw       !<bottom of soil layers
real,dimension(ilg,ignd)              :: qfc         !<water removed from soil layers by transpiration \f$[kg m^{-2} day^{-1}]\f$
real,dimension(ilg,icc)               :: rootdpth    !<99% soil rooting depth (m)
real,dimension(ilg,iccp1)             :: nh4_mass    !<ammonium (NH4+) mass for individual 9 pfts + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)             :: no3_mass    !<nitrate (NO3-) mass for individual 9 pfts + bare (\f$g N/m^2\f$)

!----- outputs
real,intent(out),dimension(ilg,icc)   :: ndemandveg  !<total nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: ndemand     !<grid avg. nitrogen demand (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nuptakeveg  !<total nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: nuptake     !<grid avg. nitrogen uptake (\f$g N/m^2 day\f$)


!----- local variables
integer i,j,k
real,dimension(ilg,icc) :: qfc_rz        !<water removed from rooting zone soil layers by transpiration \f$[g m^{-2} day^{-1}]\f$
real,dimension(ilg,icc) :: rootzw        !<water content in rooting zone (\f$g/m2\f$)
real,dimension(ilg,icc) :: nconc_rzw     !<nitrogen concentration in rooting zone for individual PFTs (\f$ g N/g water \f$)
real,dimension(ilg,icc) :: ndemandveg_l  !<leaf nitrogen demand (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: ndemandveg_s  !<stem nitrogen demand (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: ndemandveg_r  !<root nitrogen demand (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: nuptakeveg_p  !<passive nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg)     :: nuptake_p     !<grid avg. passive nitrogen uptake (\f$g N/m^2 day\f$)
real,dimension(ilg,icc) :: nuptakeveg_a  !<active nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg)     :: nuptake_a     !<grid avg. active nitrogen uptake (\f$g N/m^2 day\f$)

real,dimension(ilg) :: ntchgavg !grid avg. net change (kg C/m2 day)

!-----

do 100 i = il1, il2
       ndemand(i)  = 0.0
       nuptake_p(i)= 0.0
       nuptake_a(i)= 0.0
       nuptake(i)  = 0.0
       ntchgavg(i) = 0.0
    do 110 j= 1, icc
       ndemandveg_l(i,j)= 0.0
       ndemandveg_s(i,j)= 0.0
       ndemandveg_r(i,j)= 0.0
       ndemandveg(i,j)  = 0.0
       nconc_rzw(i,j)   = 0.0
       rootzw(i,j)      = 0.0
       qfc_rz(i,j)      = 0.0
       nuptakeveg_p(i,j)= 0.0
       nuptakeveg_a(i,j)= 0.0
       nuptakeveg(i,j)  = 0.0
110 continue
100 continue

!--- Nitrogen demand
do 120 j= 1,icc
   do 130 i = il1, il2
!     if (fcancmx(i,j).gt.0.0) then
       !if (ntchlveg(i,j).ge.0.0 .and. c2n_leaf(sort(j)).ne.0.0) then
!       if (c2n_leaf(sort(j)).ne.0.0) then
!write(*,*)'j, sort(j), c2n_leaf=', j, sort(j), c2n_leaf(sort(j))
          ndemandveg_l(i,j)= (ntchlveg(i,j)*deltat/963.62)/c2n_leaf(sort(j))   !in (kg N/m^2 day)
!       endif
       !if (ntchsveg(i,j).ge.0.0 .and. c2n_stem(sort(j)).ne.0.0) then
        if (j.ne.8 .and. j.ne.9) then
!!write(*,*)'j, sort(j), c2n_stem=', j, sort(j), c2n_stem(sort(j))
          ndemandveg_s(i,j)= (ntchsveg(i,j)*deltat/963.62)/c2n_stem(sort(j))   !in (kg N/m^2 day)
       endif
       !if (ntchrveg(i,j).ge.0.0 .and. c2n_root(sort(j)).ne.0.0) then
!       if (c2n_root(sort(j)).ne.0.0) then
!write(*,*)'j, sort(j), c2n_root=', j, sort(j), c2n_root(sort(j))
          ndemandveg_r(i,j)= (ntchrveg(i,j)*deltat/963.62)/c2n_root(sort(j))   !in (kg N/m^2 day)
!       endif

       ndemandveg(i,j)= 1000.*(ndemandveg_l(i,j) + ndemandveg_s(i,j) + ndemandveg_r(i,j))  !in (g N/m^2 day)

!     endif
130 continue
120 continue

!--- grid avg. nitrogen demand
do 140 j= 1,icc
   do 150 i = il1, il2
      ndemand(i)  = ndemand(i) + ndemandveg(i,j)*fcancmx(i,j)
      ntchgavg(i) = ntchgavg(i) + 1000.*(deltat/963.62)*(ntchlveg(i,j)+ntchsveg(i,j)+ntchrveg(i,j))*fcancmx(i,j) !in (g C/m^2 day)
150 continue
140 continue

!--- Rooting zone water
do 160 j = 1, icc
  do 170 i = il1, il2
    do 180 k = 1, ignd

       if (fcancmx(i,j).gt.0.0 .and. zbotw(i,k).lt.rootdpth(i,j)) then
           rootzw(i,j) = rootzw(i,j) + 1000.*thliq(i,k)*delzw(i,k) !water in rooting zone (mm or kg/m2)
       endif

180 continue
    rootzw(i,j) = rootzw(i,j)*1000. !convert to (g/m2)
170 continue
160 continue

!--- Nitrogen concentration in rooting zone water
do 190 j= 1,icc
   do 200 i = il1, il2

      if (fcancmx(i,j).gt.0.0 .and. rootzw(i,j).ne.0.0) then
          nconc_rzw(i,j) = (nh4_mass(i,j)+no3_mass(i,j))/rootzw(i,j) !in (g.N/g.water)
      endif

200 continue
190 continue

!----- total water removed from rooting zone soil layers by transpiration (in g/m2.day)
do 210 j = 1, icc
  do 220 i = il1, il2
    do 230 k = 1, ignd

       if (fcancmx(i,j).gt.0.0 .and. zbotw(i,k).lt.rootdpth(i,j)) then
          qfc_rz(i,j) = qfc_rz(i,j) + 1000.*qfc(i,k)
       endif

230 continue
220 continue
210 continue


!!!!!!!!!!! bring in plant-age and soil-moisture dependencies



!----- passive uptake

do 240 j= 1,icc
   do 250 i = il1, il2

      if (fcancmx(i,j).gt.0.0) then
          nuptakeveg_p(i,j) = qfc_rz(i,j)*nconc_rzw(i,j) !in (g N/m2 day)
      endif

250 continue
240 continue

!--- grid avg. passive nitrogen uptake

do 260 j= 1,icc
   do 270 i = il1, il2
      nuptake_p(i)  = nuptake_p(i) + nuptakeveg_p(i,j)*fcancmx(i,j)
270 continue
260 continue

!--- active uptake

do 280 j= 1,icc
   do 290 i = il1, il2
      if (ndemandveg(i,j).le.nuptakeveg_p(i,j)) then
          nuptakeveg_a(i,j) = 0.0
      elseif (ndemandveg(i,j).gt.nuptakeveg_p(i,j)) then
          nuptakeveg_a(i,j) = ndemandveg(i,j)-nuptakeveg_p(i,j)
      endif
      nuptakeveg(i,j) = nuptakeveg_p(i,j) + nuptakeveg_a(i,j)
290 continue
280 continue

!--- grid avg. active nitrogen uptake

do 300 j= 1,icc
   do 310 i = il1, il2
      nuptake_a(i)  = nuptake_a(i) + nuptakeveg_a(i,j)*fcancmx(i,j)
      nuptake(i)    = nuptake(i)   + nuptakeveg(i,j)*fcancmx(i,j)
310 continue
300 continue


!
!write(*,*)'ndemand, nuptake_p, nuptake_a= ',ndemand(1), nuptake_p(1), nuptake_a(1)
!write(*,*)ndemand(1),'$',nuptake(1)


!write(*,*)'ntchgavg(i), ndemand(i), %ndemand/ntchgavg= ',ntchgavg(1),ndemand(1), ndemand(1)/ntchgavg(1)

end
