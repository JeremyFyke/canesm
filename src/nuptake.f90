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


subroutine uptake(il1, il2, spinfast, sort, fcancmx, deltat, zbotw, delzw, thliq, rootdpth, QFC, ntchlveg, ntchsveg, &
                  ntchrveg, nh4_mass, no3_mass, nrootmass,                                                           &
                 !--- input variables above this line
                  ndemandveg, ndemand, nuptakeveg, nuptake)
                 !--- output variables above this line

!-------------------------------------------------
! 06 Nov. 2018: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, pftlist, ntolerance, c2n_leaf, c2n_stem, c2n_root

implicit none

!ignd: Number of soil layers
!icc : Number of ctem PFTs, currently 9
!ilg : Number of grid cells in each latitude circle

!----- inputs
integer                               :: il1         !<il1=1
integer                               :: il2         !<il2=ilg (no. of grid cells in latitude circle)
real                                  :: deltat      !<CTEM timestep in days
integer,intent(in)                    :: spinfast    !<spinup factor for soil carbon & nitrogen pools
integer,dimension(icc)                :: sort        !<index for correspondence between 9 pfts and the 12 values in parameters vectors
real,dimension(ilg,icc)               :: ntchlveg    !<net change in gleaf biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)               :: ntchsveg    !<net change in stem biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)               :: ntchrveg    !<net change in root biomass after auto. resp. & allocation (\f$kg C/m^2 day\f$)
real,dimension(ilg,icc)               :: fcancmx     !<max. fractional coverage of ctem's 9 pfts
real,dimension(ilg,ignd)              :: delzw       !<thicknesses of the soil layers (m)
real,dimension(ilg,ignd)              :: thliq       !<liquid moisture content of soil layers \f$[m^3 m^{-3} ]\f$
real,dimension(ilg,ignd)              :: zbotw       !<bottom of soil layers
real,dimension(ilg,ignd)              :: QFC         !<water removed from soil layers by transpiration \f$[kg m^{-2} s^{-1}]\f$
real,dimension(ilg,icc)               :: rootdpth    !<99% soil rooting depth (m)
real,dimension(ilg,iccp1)             :: nh4_mass    !<ammonium (NH4+) mass for individual 9 pfts + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1)             :: no3_mass    !<nitrate (NO3-) mass for individual 9 pfts + bare (\f$g N/m^2\f$)
real,dimension(ilg,icc)               :: nrootmass   !<root nitrogen mass for individual PFTs (\f$g N/m^2\f$)

!----- outputs
real,intent(out),dimension(ilg,icc)   :: ndemandveg  !<total nitrogen demand for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: ndemand     !<grid avg. nitrogen demand (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,icc)   :: nuptakeveg  !<total nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: nuptake     !<grid avg. nitrogen uptake (\f$g N/m^2 day\f$)


!----- local variables
integer i,j,k
character(8) :: pftkind
real,dimension(ilg,icc)   :: qfc_rz        !<water removed from rooting zone soil layers by transpiration \f$[g m^{-2} day^{-1}]\f$
real,dimension(ilg,icc)   :: rootzw        !<water content in rooting zone (\f$g/m2\f$)
real,dimension(ilg,icc)   :: nconc_rzw     !<nitrogen concentration in rooting zone for individual PFTs (\f$ g N/g water \f$)
real,dimension(ilg,icc)   :: ndemandveg_l  !<leaf nitrogen demand (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: ndemandveg_s  !<stem nitrogen demand (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: ndemandveg_r  !<root nitrogen demand (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: nuptakeveg_p  !<passive nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: nuptake_p     !<grid avg. passive nitrogen uptake (\f$g N/m^2 day\f$)
real,dimension(ilg,icc)   :: nuptakeveg_a  !<active nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg)       :: nuptake_a     !<grid avg. active nitrogen uptake (\f$g N/m^2 day\f$)

real,dimension(ilg,iccp1) :: nh4_mass_in   !<incoming ammonium (NH4+) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: nh4_mass_out  !<outgoing ammonium (NH4+) pool after being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: no3_mass_in   !<incoming nitrate (NO3-) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: no3_mass_out  !<outgoing nitrate (NO3-) pool after being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nrootmass_in  !<incoming root nitrogen mass before being updated (\f$g N/m^2\f$)
real,dimension(ilg,icc)   :: nrootmass_out !<outgoing root nitrogen mass after being updated (\f$g N/m^2\f$)

real,dimension(ilg) :: ntchgavg !grid avg. net change (kg C/m2 day)

!-----

do 100 i = il1, il2
       ndemand(i)  = 0.0
       nuptake_p(i)= 0.0
       nuptake_a(i)= 0.0
       nuptake(i)  = 0.0
       ntchgavg(i) = 0.0
    do 110 j = 1, icc
       ndemandveg_l(i,j) = 0.0
       ndemandveg_s(i,j) = 0.0
       ndemandveg_r(i,j) = 0.0
       ndemandveg(i,j)   = 0.0
       nconc_rzw(i,j)    = 0.0
       rootzw(i,j)       = 0.0
       qfc_rz(i,j)       = 0.0
       nuptakeveg_p(i,j) = 0.0
       nuptakeveg_a(i,j) = 0.0
       nuptakeveg(i,j)   = 0.0
       nrootmass_in(i,j) = 0.0
       nrootmass_out(i,j)= 0.0
110 continue
    do 111 j = 1, iccp1
      no3_mass_in(i,j) = 0.0
      no3_mass_out(i,j)= 0.0
      nh4_mass_in(i,j) = 0.0
      nh4_mass_out(i,j)= 0.0
111 continue
100 continue

!--- Nitrogen demand for indidual PFTs

do 120 j= 1,icc
   pftkind = pftlist(j)
   do 130 i = il1, il2

       if (ntchlveg(i,j).gt.0.0) then
          ndemandveg_l(i,j)= (ntchlveg(i,j)*deltat/963.62)/c2n_leaf(sort(j))   !in (kg N/m^2 day)
       endif
       if (ntchsveg(i,j).gt.0.0) then ! .and. pftkind.ne.'GrassC3 ' .and. pftkind.ne.'GrassC4 ') then
          ndemandveg_s(i,j)= (ntchsveg(i,j)*deltat/963.62)/c2n_stem(sort(j))   !in (kg N/m^2 day)
       endif
       if (ntchrveg(i,j).gt.0.0) then
          ndemandveg_r(i,j)= (ntchrveg(i,j)*deltat/963.62)/c2n_root(sort(j))   !in (kg N/m^2 day)
       endif
       ndemandveg(i,j)= 1000.*(ndemandveg_l(i,j) + ndemandveg_s(i,j) + ndemandveg_r(i,j))  !in (g N/m^2 day)

       !--- grid avg. nitrogen demand
       ndemand(i)  = ndemand(i) + ndemandveg(i,j)*fcancmx(i,j) !in (g N/m^2 day)
       ntchgavg(i) = ntchgavg(i) + 1000.*(deltat/963.62)*(ntchlveg(i,j)+ntchsveg(i,j)+ntchrveg(i,j))*fcancmx(i,j) !in (g C/m^2 day)

       !write(*,*)'j, ntchgavg, ndemand= ',j, ntchgavg(i), ndemand(i)

130 continue
120 continue

!--- water content of the rooting zone (mm or kg/m2) and total water removed from soil layers
!--- above the rooting zone by transpiration (g/m2.day)
do 140 j = 1, icc
  do 150 i = il1, il2
    do 160 k = 1, ignd

       if (zbotw(i,k).le.rootdpth(i,j)) then
           rootzw(i,j)= rootzw(i,j) + 1000.*thliq(i,k)*delzw(i,k) !water in rooting zone (mm or kg/m2)
!---------- qfc unit is kg/m2.sec = mm/s (it's the average daily transpiration)
           qfc_rz(i,j)= qfc_rz(i,j) + 1000.*86400.*qfc(i,k)              !total water removed (g/m2.day or 10^(-3) mm/day)
       endif

160 continue
    rootzw(i,j) = rootzw(i,j)*1000. !convert to (g/m2)

    !--- Nitrogen concentration in rooting zone water (g.N/g.water)
    if (rootzw(i,j).ne.0.0) then
        nconc_rzw(i,j)= (nh4_mass(i,j)+no3_mass(i,j))/rootzw(i,j) !(g.N/g.water)
    endif

150 continue
140 continue


!!!!!!!!!!! bring in plant-age and soil-moisture dependencies



!----- passive uptake

do 170 j= 1,icc
   do 180 i = il1, il2

      if (ndemandveg(i,j).gt.0.0) then
         nuptakeveg_p(i,j) = qfc_rz(i,j)*nconc_rzw(i,j) !in (g N/m2 day)

         if(nuptakeveg_p(i,j).lt.0.0) then
            write(*,*)'nuptakeveg_p lt zero at i=',i,' for pft=',j
            write(*,*)'nuptakeveg_p = ',nuptakeveg_p(i,j)
            call xit ('nuptake',-100)
         endif
          !write(*,*)'j, concentration, removed water= ',j,nconc_rzw(i,j),qfc_rz(i,j)


          !ASK VIVEK--------
          !if (nuptakeveg_p(i,j).gt.ndemandveg(i,j)) then
          !   nuptakeveg_p(i,j) = ndemandveg(i,j)
          !endif

          !--- grid avg.
          nuptake_p(i)  = nuptake_p(i) + nuptakeveg_p(i,j)*fcancmx(i,j)
      endif

180 continue
170 continue


!--- active & total uptakes

do 190 j= 1,icc
   do 200 i = il1, il2
      if (nuptakeveg_p(i,j).lt.ndemandveg(i,j)) then
          !calculate active N uptake
         nuptakeveg_a(i,j) = 0.0
      endif

      if( nuptakeveg_a(i,j).lt.0.0) then
           write(*,*)'nuptakeveg_a lt zero at i=',i,' for pft=',j
           write(*,*)'nuptakeveg_a = ',nuptakeveg_a(i,j)
           call xit ('nuptake',-200)
      endif
      nuptakeveg(i,j) = nuptakeveg_p(i,j) + nuptakeveg_a(i,j) !in (g N/m2 day)

      !--- grid avg. (g N/m2 day)
      nuptake_a(i)= nuptake_a(i) + nuptakeveg_a(i,j)*fcancmx(i,j)
      nuptake(i)  = nuptake(i)   + nuptakeveg(i,j)*fcancmx(i,j)

200 continue
190 continue

!
!write(*,*)'ndemand, ntchgavg, nuptake_p, nuptake_a= ',ndemand(1), ntchgavg(1), nuptake_p(1), nuptake_a(1)
!write(*,*)ndemand(1),'$',ntchgavg(1),'$',nuptake_p(1),'$',nuptake_a(1)


!--- Checking the mass conservation

do 210 j= 1, icc
   do 220 i = il1, il2

       if (spinfast.eq.1 .and. (nh4_mass(i,j)+no3_mass(i,j)).ne.0.0) then
          no3_mass_in(i,j)   = no3_mass(i,j) !to check the balance
          nh4_mass_in(i,j)   = nh4_mass(i,j) !to check the balance
          nh4_mass_out(i,j)  = nh4_mass(i,j) - nuptakeveg(i,j)*(nh4_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
          no3_mass_out(i,j)  = no3_mass(i,j) - nuptakeveg(i,j)*(no3_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
          nrootmass_in(i,j)  = nrootmass(i,j)
          nrootmass_out(i,j) = nrootmass(i,j) + nuptakeveg(i,j)
      !
         if (nh4_mass_out(i,j).lt.0.0) then
             write(*,*)'nh4_mass lt zero at i=',i,' for pft=',j,''
             write(*,*)'nh4_mass = ',nh4_mass_out(i,j)
             call xit ('nuptake',-300)
         elseif (no3_mass_out(i,j).lt.0.0) then
             write(*,*)'no3_mass lt zero at i=',i,' for pft=',j,''
             write(*,*)'no3_mass = ',no3_mass_out(i,j)
             call xit ('nuptake',-400)
         elseif (nrootmass_out(i,j).lt.0.0 .and. j.le.icc) then
           write(*,*)'nrootmass lt zero at i=',i,' for pft=',j,''
           write(*,*)'nrootmass = ',nrootmass_out(i,j)
           call xit ('nuptake',-500)
         endif
      !
         if (abs(no3_mass_in(i,j)-no3_mass_out(i,j)-nuptakeveg(i,j)*(no3_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))).gt.ntolerance) then
               write(*,*)'imbalance in nitrate pool in nuptake &
                          subroutine at (i)=',i,'pft=',j  !Note: j=10 is bareground
         elseif (abs(nh4_mass_in(i,j)-nh4_mass_out(i,j)-nuptakeveg(i,j)*(nh4_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))).gt.ntolerance) then
               write(*,*)'imbalance in ammonium pool in nuptake &
                          subroutine at (i)=',i,'pft=',j  !Note: j=10 is bareground
         elseif (abs(nrootmass_in(i,j)-nrootmass_out(i,j)+nuptakeveg(i,j)).gt.ntolerance) then
           write(*,*)'imbalance in nrootmass pool in nuptake &
                      subroutine at (i)=',i,'pft=',j
         endif

       endif

220   continue
210   continue






end
