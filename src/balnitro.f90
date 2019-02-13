!>\file
!!Checks nitrogen pools for conservation
!!
!!unless mentioned all pools are in g.N/m2
!!unless mentioned all fluxes are in units of g.N/m2.day
!!
subroutine  balnit (il1, il2, iday, radj, nfertil, appl_fert, appl_fert_g, ndeposit, bnfveg, bnf, nh4_mass, pnh4_mass,  &
                    nh4_mass_g, pnh4_mass_g, no3_mass, pno3_mass, no3_mass_g, pno3_mass_g, ngleafmas, pngleafmas,       &
                    ngleafmas_g, pngleafmas_g, nbleafmas, pnbleafmas, nbleafmas_g, pnbleafmas_g, nstemmass, pnstemmass, &
                    nstemmass_g, pnstemmass_g, nrootmass, pnrootmass, nrootmass_g, pnrootmass_g, nlitrmass, pnlitrmass, &
                    nlitrmass_g, pnlitrmass_g, soilnmas, psoilnmas, soilnmas_g, psoilnmas_g, nleachveg, nleach, nvolveg,&
                    nvol, nitrifveg, nitrif, denitveg, denit, no_nitveg, no_nit, n2o_nitveg, n2o_nit, nuptakeveg, nuptake)
!--------------------------------------------------------------------------
!08 Nov 2018   - this subroutine checks if the various N fluxes
!A. Asaadi       between the different pools balance properly to
!                make sure that conservation of mass is achieved
!                within a specified tolerance.
!
use ctem_params, only : ilg, ntolerance, icc, deltat, iccp1, pftlist, pi, fertstd, fertend
!
implicit none
!
character(8) :: pftkind
integer,intent(in) :: il1  !<il1=1
integer,intent(in) :: il2  !<il2=ilg
integer,intent(in) :: iday !<day of year
integer i, j, k

real,dimension(ilg,iccp1),intent(in)    :: nh4_mass       !<pools (after being updated) : ammonium mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(inout) :: pnh4_mass      !<pools (before being updated): nitrate mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: nh4_mass_g     !<pools (after being updated) : grid avg. NH4+ mass (\f$g N/m^2\f$)
real,dimension(ilg)                     :: pnh4_mass_g    !<pools (before being updated): grid avg. NH4 mass (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(in)    :: no3_mass       !<pools (after being updated) : nitrate mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(inout) :: pno3_mass      !<pools (before being updated): nitrate mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: no3_mass_g     !<pools (after being updated) : grid avg. NO3- pool (\f$g N/m^2\f$)
real,dimension(ilg)                     :: pno3_mass_g    !<pools (before being updated): grid avg. NO3- pool (\f$g N/m^2\f$)

real,dimension(ilg,icc),intent(in)      :: ngleafmas      !<pools (after being updated) : green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc),intent(inout)   :: pngleafmas     !<pools (before being updated): green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: ngleafmas_g    !<pools (after being updated) : grid avg. green leaf nitrogen mass (\f$g N/m^2\f$)
real,dimension(ilg)                     :: pngleafmas_g   !<pools (before being updated): grid avg. green leaf nitrogen mass (\f$g N/m^2\f$)
!real,dimension(ilg,icc),intent(in)      :: ngleafmas_ns   !<pools (after being updated) : non-structural green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
!real,dimension(ilg,icc),intent(in)      :: ngleafmas_s    !<pools (after being updated) : structural green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc),intent(in)      :: nbleafmas      !<pools (after being updated) : brown leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc),intent(inout)   :: pnbleafmas     !<pools (before being updated): brown leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: nbleafmas_g    !<pools (after being updated) : grid avg. brown leaf nitrogen mass (\f$g N/m^2\f$)
real,dimension(ilg)                     :: pnbleafmas_g   !<pools (before being updated): grid avg. brown leaf nitrogen mass (\f$g N/m^2\f$)
real,dimension(ilg,icc),intent(in)      :: nstemmass      !<pools (after being updated) : stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc),intent(inout)   :: pnstemmass     !<pools (before being updated): stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: nstemmass_g    !<pools (after being updated) : grid avg. stem nitrogen mass (\f$g N/m^2\f$)
real,dimension(ilg)                     :: pnstemmass_g   !<pools (before being updated): grid avg. stem nitrogen mass (\f$g N/m^2\f$)
!real,dimension(ilg,icc),intent(in)      :: nstemmass_ns   !<pools (after being updated) : non-structural stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
!real,dimension(ilg,icc),intent(in)      :: nstemmass_s    !<pools (after being updated) : structural stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc),intent(in)      :: nrootmass      !<pools (after being updated) : root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg,icc),intent(inout)   :: pnrootmass     !<pools (before being updated): root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: nrootmass_g    !<pools (after being updated) : grid avg. root nitrogen mass (\f$g N/m^2\f$)
real,dimension(ilg)                     :: pnrootmass_g   !<pools (before being updated): grid avg. root nitrogen mass (\f$g N/m^2\f$)
!real,dimension(ilg,icc),intent(in)      :: nrootmass_ns   !<pools (after being updated) : non-structural root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
!real,dimension(ilg,icc),intent(in)      :: nrootmass_s    !<pools (after being updated) : structural root nitrogen mass for individual PFTs ()\f$g N/m^2\f)
real,dimension(ilg,iccp1),intent(in)    :: nlitrmass      !<pools (after being updated) : litter nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(inout) :: pnlitrmass     !<pools (before being updated): litter nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: nlitrmass_g    !<pools (after being updated) : grid avg. litter nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,dimension(ilg)                     :: pnlitrmass_g   !<pools (before being updated): grid avg. litter nitrogen mass after being updated in n_processes (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(in)    :: soilnmas       !<pools (after being updated) : soil organic nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(inout) :: psoilnmas      !<pools (before being updated): soil organic nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
real,dimension(ilg),intent(in)          :: soilnmas_g     !<pools (after being updated) : grid avg. soil organic nitrogen mass (\f$g N/m^2\f$)
real,dimension(ilg)                     :: psoilnmas_g    !<pools (before being updated): grid avg. soil organic nitrogen mass (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(in)    :: nitrifveg      !<nitrification flux from nh4_mass to no3_mass pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg),intent(in)          :: nitrif         !<grid avg. nitrification flux from nh4_mass to no3_mass pool (\f$g N/m^2 day\f$
real,dimension(ilg,iccp1),intent(in)    :: denitveg       !<total denitrification outflux from no3_mass pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,dimension(ilg),intent(in)          :: denit          !<grid avg. total denitrification outflux from no3_mass pool (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(in)    :: bnfveg         !<biological nitrogen fixation (natural+anthropogenic) for individual pfts (\f$g N/m2 day\f$)
real,dimension(ilg),intent(in)          :: bnf            !<grid avg. total bnf (natural+anthropogenic; g.N/m2.day), per m2 grid cell are
real,dimension(ilg),intent(in)          :: ndeposit       !<nitrogen deposition \f$(g N m^{-2} yr^{-1}\f$
real,dimension(ilg),intent(in)          :: radj           !<latitude in radians
real,dimension(ilg),intent(in)          :: nfertil        !<nitrogen fertilizer \f$(g N m^{-2} cropland yr^{-1}\f$
real,dimension(ilg,iccp1)               :: appl_fert      !<applied nitrogen fertilizer \f$(g N /m^2 cropland day\f$
real,dimension(ilg)                     :: appl_fert_g    !<grid avg. applied nitrogen fertilizer \f$(g N /m^2 day\f$
real,dimension(ilg,iccp1),intent(in)    :: nvolveg        !<nitrogen volatilization loss from the nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(in)          :: nvol           !<grid avg. nitrogen volatilization loss from the nh4_mass (i.e., ammonium) pool (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(in)    :: nleachveg      !<nitrogen leaching from nitrate pool (\f$g N/m^2s\f$)
real,dimension(ilg),intent(in)          :: nleach         !<grid avg. nitrogen leaching from nitrate pool (\f$g N/m^2s\f$)
real,dimension(ilg,iccp1),intent(in)    :: no_nitveg      !<nitrification-induced NO loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(in)          :: no_nit         !<grid avg. nitrification-induced NO loss (\f$g N/m^2 day\f$)
real,dimension(ilg,iccp1),intent(in)    :: n2o_nitveg     !<nitrification-induced N2O loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(in)          :: n2o_nit        !<grid avg. nitrification-induced N2O loss (\f$g N/m^2 day\f$
real,dimension(ilg,icc),intent(in)      :: nuptakeveg     !<nitrogen uptake for individual PFTs (\f$g N/m^2 day\f$)
real,dimension(ilg),intent(in)          :: nuptake        !<grid avg. nitrogen uptake (\f$g N/m^2 day\f)

real diff


!-------------------------------------------------------------------
!to check N budget we go through each pool for each vegetation type.
!
!
!---------- NO3- (i.e., nitrate) pool
do 100 j = 1, iccp1
    do 110 i = il1, il2
       diff = 0.0
       diff = abs(no3_mass(i,j)- (pno3_mass(i,j)         &
                               +  (0.5*ndeposit(i)/365.) &
                               +  nitrifveg(i,j)         &
                               -  denitveg(i,j)          &
                               -  nleachveg(i,j)))
!       if (j.le.icc) then
!          diff = diff + nuptakeveg(i,j)*(no3_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
!       endif

       if(diff.gt.ntolerance) then
          write(*,*)''
          write(*,*)'no3_mass   = ',no3_mass(i,j)
          write(*,*)'pno3_mass  = ',pno3_mass(i,j)
          write(*,*)'ndeposit   = ',0.5*ndeposit(i)/365.
          write(*,*)'nitrifveg  = ',nitrifveg(i,j)
          write(*,*)'denitveg   = ',denitveg(i,j)
          write(*,*)'nleachveg  = ',nleachveg(i,j)
!          write(*,*)'nuptakeveg = ',nuptakeveg(i,j)*(no3_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j)))
          write(*,*)''
          write(*,*)'imbalance in nitrate pool at (i)=',i,'pft=',j  !Note: j=10 is bareground
          write(*,*)''
          call xit('balnit',-10)
       endif
       pno3_mass(i,j) = no3_mass(i,j)

110 continue
100 continue
!>
!!----------NH4+ (i.e., ammonium) pool

do 120 j = 1, iccp1
   do 130 i = il1, il2
          diff = 0.0
          diff = abs( nh4_mass(i,j) - ( pnh4_mass(i,j)           &
                                        + (0.5*ndeposit(i)/365.) &
                                        + bnfveg(i,j)            &
                                        + appl_fert(i,j)         &
                                        - nvolveg(i,j)           &
                                        - nitrifveg(i,j)         &
                                        - no_nitveg(i,j)         &
                                        - n2o_nitveg(i,j)))
!          if (j.le.icc) then
!             diff = abs(diff - nuptakeveg(i,j)*(nh4_mass(i,j)/(nh4_mass(i,j)+no3_mass(i,j))))
!          endif

          if(diff.gt.ntolerance)then
           write(*,*)''
           write(*,*)'nh4_mass   = ',nh4_mass(i,j)
           write(*,*)'pnh4_mass  = ',pnh4_mass(i,j)
           write(*,*)'bnfveg     = ',bnfveg(i,j)
           write(*,*)'ndeposit   = ',ndeposit(i)
           write(*,*)'appl_fert  = ',appl_fert(i,j)
           write(*,*)'nvolveg    = ',nvolveg(i,j)
           write(*,*)'nitrifveg  = ',nitrifveg(i,j)
           write(*,*)'no_nitveg  = ',no_nitveg(i,j)
           write(*,*)'n2o_nitveg = ',n2o_nitveg(i,j)
!           write(*,*)'nuptakeveg = ',nuptakeveg(i,j)

           write(*,*)''
           write(*,*)'imbalance in ammonium pool at (i)=',i,'pft=',j
           write(*,*)''
           call xit('balnit',-20)
        endif
        pnh4_mass(i,j) = nh4_mass(i,j)

130 continue
120 continue

!!---------- ngleafmass

do 140 j = 1, icc
   do 150 i = il1, il2
          diff = 0.0
          diff = abs(ngleafmas(i,j) - ( pngleafmas(i,j)))
          if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'ngleafmas  = ',ngleafmas(i,j)
           write(*,*)'pngleafmas = ',pngleafmas(i,j)

           write(*,*)''
           write(*,*)'imbalance in ngleafmas pool at (i)=',i,'pft=',j
           write(*,*)''
           call xit('balnit',-30)
        endif
        pngleafmas(i,j) = ngleafmas(i,j)

150 continue
140 continue

!!---------- nbleafmass

do 160 j = 1, icc
   do 170 i = il1, il2
          diff = 0.0
          diff = abs(nbleafmas(i,j) - ( pnbleafmas(i,j)))
          if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'nbleafmas  = ',nbleafmas(i,j)
           write(*,*)'pnbleafmas = ',pnbleafmas(i,j)

           write(*,*)''
           write(*,*)'imbalance in nbleafmas pool at (i)=',i,'pft=',j
           write(*,*)''
           call xit('balnit',-40)
        endif
        pnbleafmas(i,j) = nbleafmas(i,j)

170 continue
160 continue


!!---------- nstemmass

do 180 j = 1, icc
   do 190 i = il1, il2
          diff = 0.0
          diff = abs(nstemmass(i,j) - ( pnstemmass(i,j)))
          if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'nstemmass  = ',nstemmass(i,j)
           write(*,*)'pnstemmass = ',pnstemmass(i,j)

           write(*,*)''
           write(*,*)'imbalance in nstemmass pool at (i)=',i,'pft=',j
           write(*,*)''
           call xit('balnit',-50)
        endif
        pnstemmass(i,j) = nstemmass(i,j)

190 continue
180 continue

!!---------- nrootmass

do 200 j = 1, icc
   do 210 i = il1, il2
          diff = 0.0
          diff = abs(nrootmass(i,j) - (pnrootmass(i,j)))! + &
                                       !nuptakeveg(i,j)))
          if(diff.gt.ntolerance)then
           write(*,*)''
           write(*,*)'nrootmass  = ',nrootmass(i,j)
           write(*,*)'pnrootmass = ',pnrootmass(i,j)
!           write(*,*)'nuptakeveg = ',nuptakeveg(i,j)

           write(*,*)''
           write(*,*)'imbalance in nrootmass pool at (i)=',i,'pft=',j
           write(*,*)''
           call xit('balnit',-60)
        endif
        pnrootmass(i,j) = nrootmass(i,j)

210 continue
200 continue

!!---------- nlitrmass

do 220 j = 1, iccp1
   do 230 i = il1, il2
          diff = 0.0
          diff = abs(nlitrmass(i,j) - ( pnlitrmass(i,j)))
          if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'nlitrmass  = ',nlitrmass(i,j)
           write(*,*)'pnlitrmass = ',pnlitrmass(i,j)

           write(*,*)''
           write(*,*)'imbalance in nlitrmass pool at (i)=',i,'pft=',j
           write(*,*)''
           call xit('balnit',-70)
        endif
        pnlitrmass(i,j) = nlitrmass(i,j)

230 continue
220 continue

!!---------- soilnmas

do 240 j = 1, iccp1
   do 250 i = il1, il2
          diff = 0.0
          diff = abs(soilnmas(i,j) - ( psoilnmas(i,j)))
          if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'soilnmas  = ',soilnmas(i,j)
           write(*,*)'psoilnmas = ',psoilnmas(i,j)

           write(*,*)''
           write(*,*)'imbalance in soilnmas pool at (i)=',i,'pft=',j
           write(*,*)''
           call xit('balnit',-80)
        endif
        psoilnmas(i,j) = soilnmas(i,j)

250 continue
240 continue

!###############################################################################
!---------- Now the grid averaged pools

do 260 i = il1, il2

        !--- NH4+ (i.e., ammonium) pool
        diff = 0.0
        diff = abs(nh4_mass_g(i) - (pnh4_mass_g(i)+ bnf(i)        &
                                     + (0.5*ndeposit(i)/365.)     &
                                     + appl_fert_g(i) - nvol(i)   &
                                     - nitrif(i) -	no_nit(i)     &
                                     - n2o_nit(i)))!                 &
                                     !- nuptake(i)*(nh4_mass_g(i)/(nh4_mass_g(i)+no3_mass_g(i)))))

        if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'nh4_mass_g  = ',nh4_mass_g(i)
           write(*,*)'pnh4_mass_g = ',pnh4_mass_g(i)
           write(*,*)'bnf         = ',bnf(i)
           write(*,*)'ndeposit    = ',0.5*ndeposit(i)/365.
           write(*,*)'appl_fert_g = ',appl_fert_g(i)
           write(*,*)'nvol        = ',nvol(i)
           write(*,*)'nitrif      = ',nitrif(i)
           write(*,*)'no_nit      = ',no_nit(i)
           write(*,*)'n2o_nit     = ',n2o_nit(i)
!           write(*,*)'nuptake     = ',nuptake(i)*(nh4_mass_g(i)/(nh4_mass_g(i)+no3_mass_g(i)))
           write(*,*)''
           write(*,*)'imbalance in grid averaged ammonium pool at (i)=',i
           write(*,*)''
           call xit('balnit',-90)
        endif
!        pnh4_mass_g(i) = nh4_mass_g(i)


      	!--- NO3- (i.e., nitrate) pool
        diff = 0.0
        diff = abs(no3_mass_g(i) - (pno3_mass_g(i)           &
                                    + (0.5*ndeposit(i)/365.) &
                                    + nitrif(i) - denit(i)   &
                                    - nleach(i)))!              &
                                    !- nuptake(i)*(no3_mass_g(i)/(nh4_mass_g(i)+no3_mass_g(i)))))

        if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'no3_mass_g  = ',no3_mass_g(i)
           write(*,*)'pno3_mass_g = ',pno3_mass_g(i)
           write(*,*)'ndeposit    = ',ndeposit(i)
           write(*,*)'nitrif      = ',nitrif(i)
           write(*,*)'denit       = ',denit(i)
           write(*,*)'nleach      = ',nleach(i)
!           write(*,*)'nuptake     = ',nuptake(i)
           write(*,*)''
           write(*,*)'imbalance in grid averaged nitrate pool at (i)=',i
           write(*,*)''
           call xit('balnit',-100)
        endif
!        pno3_mass_g(i) = no3_mass_g(i)

        !--- ngleafmas
        diff = 0.0
        diff = abs(ngleafmas_g(i) - (pngleafmas_g(i)))

        if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'ngleafmas_g  = ',ngleafmas_g(i)
           write(*,*)'pngleafmas_g = ',pngleafmas_g(i)
!           write(*,*)'ndeposit    = ',ndeposit(i)

           write(*,*)''
           write(*,*)'imbalance in grid averaged gleafmas at (i)=',i
           write(*,*)''
           call xit('balnit',-110)
        endif
!        pngleafmas_g(i) = ngleafmas_g(i)


        !--- nstemmass
        diff = 0.0
        diff = abs(nstemmass_g(i) - (pnstemmass_g(i)))

        if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'nstemmass_g  = ',nstemmass_g(i)
           write(*,*)'pnstemmass_g = ',pnstemmass_g(i)
!           write(*,*)'ndeposit    = ',ndeposit(i)

           write(*,*)''
           write(*,*)'imbalance in grid averaged stemmass at (i)=',i
           write(*,*)''
           call xit('balnit',-120)
        endif
!        pnstemmass_g(i) = nstemmass_g(i)

        !--- nrootmass
        diff = 0.0
        diff = abs(nrootmass_g(i) - (pnrootmass_g(i)))! &
                                     !+ nuptake(i)))

        if(diff .gt. ntolerance)then
           write(*,*)''
           write(*,*)'nrootmass_g  = ',nrootmass_g(i)
           write(*,*)'pnrootmass_g = ',pnrootmass_g(i)
!           write(*,*)'nuptake      = ',nuptake(i)

           write(*,*)''
           write(*,*)'imbalance in grid averaged nrootmass at (i)=',i
           write(*,*)''
           call xit('balnit',-130)
        endif
!        pnrootmass_g(i) = nrootmass_g(i)

260 continue




end
