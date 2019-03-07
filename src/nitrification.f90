!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Subroutine to calculate nitrification.
!!@author Ali Asaadi
!!
!!Nitrification has been formulated as \f$Nitrifveg(i,j)=mu_{nit}*f_{nit,sw}(i)*f_{nit,T}(i,j)*nh4_mass(i,j)\f$ where
!!(\f$f_{nit,T}(i,j)\f$) is a temperature function, (\f$f_{nit,sw}(i)\f$) is a function of soil water content, and
!!\f$nh4_mass(i,j)\f$ is available ammonium concentration (i.e., NH4+ pool).

!!The parameter \f$mu_{nit}(day^{-1})\f$ represents the constant rate of nitrification which is determined by model
!!calibration.
!!
!!Following what has been done before in the subroutine "hetres_mod.f90", \f$f_{nit,T}=Q10**((T-T_{opt,nit})/10)\f$
!!is a Q10 function where \f$ Q10=1.44+0.56*tanh[0.075(46.0-T)]\f$ (see Eq. (6) in Melton, Shrestha, and Arora, 2015:
!!The influence of soils on heterotrophic respiration ...). Soil temperature has been averaged over the upper soil
!!layers below nitdenitdpth. Following Xu-Ri and Prentice (2008) [Terrestrial nitrogen cycle simulation with a dynamic
!!global vegetation model], nitrification is assumed to only occur in aerobic microsites in the top 50 cm soil layer.
!!In addition, the optimum temperature for nitrification (\f$T_{opt,nit}\f$) is set to 20 C following Riedo et al. (1998).
!!
!!\f$f_{nit,sw}(i)\f$ is also similar to what has been previously used in the subroutine "hetres_mod.f90", so-called the
!!soil matric potential (Eqs. (9-13) in Melton, Shrestha, and Arora, 2015). More details can be found in the
!!above-mentioned atricle and subroutine. The soil moisture function has been also averaged over the upper soil layers
!!below nitdenitdpth.
!!



subroutine nitrific(il1, il2, spinfast, zbotw, tbar, thliq, thice, thpor, THFC,&
                    fcancmx, delzw, sort, isand, ipeatland, nh4_mass, no3_mass,&
               !--- input variables above this line                            !
                    solctempavg, nitrif, nitrifveg, no_nit, no_nitveg, n2o_nit,&
                    n2o_nitveg)
               !--- output variables above this line
!-------------------------------------------------
! 26 Oct. 2018: A. Asaadi


use ctem_params, only : ilg, ignd, icc, iccp1, mu_nit, topt_nit, &
                        nitdenitdpth, mu_no_nit, mu_n2o_nit,     &
                        tanhq10, abar, ntolerance

implicit none

!ignd: Number of soil layers
!icc : Number of ctem PFTs, currently 9
!ilg : Number of grid cells in each latitude circle

!----- inputs
integer,intent(in)                     :: il1         !<il1=1
integer,intent(in)                     :: il2         !<il2=ilg (no. of grid cells in latitude circle)
integer,intent(in)                     :: spinfast    !<spinup factor for soil carbon & nitrogen pools.
integer,dimension(icc),intent(in)      :: sort        !<index for correspondence between 9 pfts and the 12 values in parameters vectors
integer,dimension(ilg),intent(in)      :: ipeatland   !<Peatland flag: 0 = not a peatland, 1= bog, 2 = fen
integer,dimension(ilg,ignd),intent(in) :: isand       !<flag for bedrock or ice in a soil layer
real,dimension(ilg,ignd),intent(in)    :: tbar        !<soil temperature, k
real,dimension(ilg,ignd),intent(in)    :: thliq       !<liquid moisture content of soil layers \f$[m^3 m^{-3} ]\f$
real,dimension(ilg,ignd),intent(in)    :: thice       !<frozen soil moisture content of soil layers
real,dimension(ilg,ignd),intent(in)    :: thpor       !<soil total porosity \f$(cm^3 cm^{-3})\f$ - daily average
real,dimension(ilg,ignd),intent(in)    :: THFC        !<field capacity soil moisture content \f$[m^3 m^{-3} ]\f$
real,dimension(ilg,icc),intent(in)     :: fcancmx     !<max. fractional coverage of ctem's 9 pfts, but this can be
real,dimension(ilg,ignd),intent(in)    :: zbotw       !<bottom of soil layers
real,dimension(ilg,ignd),intent(in)    :: delzw       !<thicknesses of the soil layers
real,dimension(ilg,iccp1),intent(in)   :: nh4_mass    !<ammonium (NH4+) pool for individual 9 pfts + bare (\f$g N/m^2\f$)
real,dimension(ilg,iccp1),intent(in)   :: no3_mass    !<nitrate (NO3-) pool for individual 9 pfts + bare (\f$g N/m^2\f$)

!----- outputs
real,intent(out),dimension(ilg)       :: nitrif     !<grid avg. nitrification flux from nh4_mass to no3_mass pool (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,iccp1) :: nitrifveg  !<nitrification flux from nh4_mass to no3_mass pool (\f$g N/m^2 day\f$) for individual PFTs + bareground
real,intent(out),dimension(ilg)       :: no_nit     !<grid avg. nitrification-induced NO loss (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg)       :: n2o_nit    !<grid avg. nitrification-induced N2O loss (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,iccp1) :: no_nitveg  !<nitrification-induced NO loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)
real,intent(out),dimension(ilg,iccp1) :: n2o_nitveg !<nitrification-induced N2O loss for individual 9 pfts + bare (\f$g N/m^2 day\f$)

!----- local variables
integer i,j,k
integer,dimension(ignd)   :: ntsl         !<number of upper soil layers to be averaged
real,dimension(ilg,iccp1) :: soilcq10     !<temperature dependent Q10 function in the form of a hyperbolic tan function
real,dimension(ilg,ignd)  :: scmotrm      !<soil carbon moisture term
real,dimension(ilg,iccp1) :: tempq10s     !<soil temperature used in the Q10 function (C)
real,dimension(ilg,iccp1) :: fnit_t       !<function of soil temperature: fnit(T)=Q10**((T-20)/10)
real,dimension(ilg)       :: fnit_sw      !<function of soil water content averaged over the soil layers above nitdenitdpth
real,dimension(ilg)       :: barefrac     !<bare fraction of each grid cell
real,dimension(ilg,iccp1) :: solctempavg  !<soil carbon pool temperature (K) averaged over the soil layers above nitdenitdpth
real,dimension(ilg,ignd)  :: psi          !<matric potential
real,dimension(ilg,ignd)  :: psisat       !<saturation matric potential
real,dimension(ilg,ignd)  :: b            !<parameter b of clapp and hornberger
real,dimension(ilg,iccp1) :: no3_mass_in  !<incoming nitrate (NO3-) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: no3_mass_out !<outgoing nitrate (NO3-) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: nh4_mass_in  !<incoming ammonium (NH4+) pool before being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1) :: nh4_mass_out !<outgoing ammonium (NH4+) pool after being updated (\f$g N/m^2\f$)
real,dimension(ilg,iccp1,ignd):: fracarb  !<fraction of carbon in each soil layer for individual pfts + bare ground
real :: zcarbon
real :: zcarb_g
real :: fcoeff

!-----
do 100 i = il1, il2
    nitrif(i)  = 0.0
    barefrac(i)= 1.0
    ntsl(i)    = 0
    no_nit(i)  = 0.0
    n2o_nit(i) = 0.0
    do 101 k= 1,ignd
       scmotrm(i,k) = 0.0
101 continue
100 continue


do 110 i = il1, il2
     do 120 j= 1, iccp1
           nitrifveg(i,j)   = 0.0
           no_nitveg(i,j)   = 0.0
           n2o_nitveg(i,j)  = 0.0
           solctempavg(i,j) = 0.0
           tempq10s(i,j)    = 0.0
           no3_mass_in(i,j) = 0.0
           no3_mass_out(i,j)= 0.0
           nh4_mass_in(i,j) = 0.0
           nh4_mass_out(i,j)= 0.0
        do 121 k= 1, ignd
            fracarb(i,j,k)= 0.0
121     continue
120  continue
110  continue

!---Number of top soil layers used to calculate averaged tbar.
do 130 k = 1,ignd-1
   do 140 i = il1,il2
      if (nitdenitdpth.gt.zbotw(i,k) .and. nitdenitdpth.le.zbotw(i,k+1)) then
          ntsl(i)= k
      endif
140 continue
130 continue

!--- soil temperature averaged over the soil layers above nitdenitdpth
do 150 j = 1, icc
 do 160 i = il1, il2
    if (fcancmx(i,j) .gt. 0.0) then
      zcarbon = 3.0 / abar(sort(j))
      zcarb_g = 0.0
      do k=1,ignd
        zcarb_g = zcarb_g + delzw(i,k)
      end do
      zcarbon = min(zcarbon,zcarb_g)
      fcoeff=exp(-abar(sort(j))*zcarbon)
      fracarb(i,j,1)=1.0-(exp(-abar(sort(j))*zbotw(i,1))-fcoeff)/(1.0-fcoeff)
      do 170 k = 2,ignd
        if (zcarbon <= zbotw(i,k) - delzw(i,k)+0.0001) then
           fracarb(i,j,k) = 0.0
        elseif (zcarbon <= zbotw(i,k)) then
           fracarb(i,j,k) = (exp(-abar(sort(j)) * zbotw(i,k)-delzw(i,k))- &
                             exp(-abar(sort(j))*zcarbon))/(1. - exp(-abar(sort(j))*zcarbon))
        else
           fracarb(i,j,k) = (exp(-abar(sort(j)) * zbotw(i,k)-delzw(i,k))- &
                             exp(-abar(sort(j))*zbotw(i,k)))/(1. - exp(-abar(sort(j))*zcarbon))
          end if
170   continue
      solctempavg(i,j) = sum(tbar(i,1:ntsl(i))*fracarb(i,j,1:ntsl(i)))/ sum(fracarb(i,j,1:ntsl(i)))
    else
      solctempavg(i,j) = sum(tbar(i,1:ntsl(i)))/ ntsl(i)
    endif
160 continue
150 continue

do 180 i = il1, il2
       solctempavg(i,iccp1)= sum(tbar(i,1:ntsl(i)))/ntsl(i)
180 continue

!--- temperature function averaged over the soil layers above nitdenitdpth
do 190 j= 1,iccp1
   do 200 i = il1, il2
      tempq10s(i,j)= solctempavg(i,j)-273.16
      soilcq10(i,j)= tanhq10(1) + tanhq10(2)*(tanh(tanhq10(3)*(tanhq10(4)-tempq10s(i,j))))
      fnit_t(i,j)  = soilcq10(i,j)**((tempq10s(i,j)-topt_nit)/10.)
200 continue
190 continue

!--- soil moisture function averaged over the soil layers above nitdenitdpth
do 210 k = 1, ignd
   do 220 i = il1, il2

      if(isand(i,k).eq.-3.or.isand(i,k).eq.-4)then
         scmotrm (i,k)= 0.2
         psi (i,k)    = 10000.0 ! set to large number so that ltrmoscl becomes 0.2
      else ! i.e., sand.ne.-3 or -4
         if (ipeatland(i) >0) then
           if (thliq(i,k)+thice(i,k)+0.01 < thpor(i,k) .and. tbar(i,k) < 273.16) then
              psi(i,k) = 0.001
           elseif ( thice(i,k) > thpor(i,k) ) then
              psi(i,k) = 0.001   !set to saturation
           else
              psi(i,k) = psisat(i,k)*(thliq(i,k)/(thpor(i,k)-thice(i,k)))**(-b(i,k))
           endif
         else
         ! the 0.005 below prevents a divide by 0 situation.
              psi(i,k) = psisat(i,k)*(thliq(i,k)/(thpor(i,k)+0.005 -thice(i,k)))**(-b(i,k))
         endif

         if(psi(i,k).ge.10000.0) then
            scmotrm(i,k) = 0.2
         else if( psi(i,k).lt.10000.0 .and.  psi(i,k).gt.6.0 ) then
            scmotrm(i,k) = 1.0 - 0.8*( (log10(psi(i,k)) - log10(6.0))/(log10(10000.0)-log10(6.0)) )
         else if( psi(i,k).le.6.0 .and. psi(i,k).ge.4.0 ) then
            scmotrm(i,k) = 1.0
         else if( psi(i,k).lt.4.0 .and. psi(i,k).gt.psisat(i,k) )then
            scmotrm(i,k) = 1.0 -0.5*( (log10(4.0) - log10(psi(i,k))) /(log10(4.0)-log10(psisat(i,k))) )
         else if( psi(i,k).le.psisat(i,k) ) then
            scmotrm(i,k) = 0.5
         endif

         scmotrm(i,k)= max(0.2,min(1.0,scmotrm(i,k)))

      endif ! sand.eq.-3 or -4

220 continue
210 continue

do 230 i = il1, il2
       fnit_sw(i)= sum(scmotrm(i,1:ntsl(i)))/ ntsl(i)
230 continue

!--- Nitrification & nitrification-induced NO and N2O losses

do 240 i = il1, il2
   do 250 j= 1, icc
     !---individual PTFs
      nitrifveg(i,j) = mu_nit*fnit_t(i,j)*fnit_sw(i)*nh4_mass(i,j)    !initial nitrifcation

      if(nitrifveg(i,j).lt.0.0) then
         write(*,*)'nitrifveg lt zero at i=',i,' for pft=',j
         write(*,*)'nitrifveg = ',nitrifveg(i,j)
         call xit ('nitrification',-100)
      endif

      no_nitveg(i,j) = mu_no_nit*nitrifveg(i,j)                       !NO loss
      n2o_nitveg(i,j)= mu_n2o_nit*nitrifveg(i,j)                      !N2O loss
      nitrifveg(i,j) = nitrifveg(i,j)-no_nitveg(i,j)-n2o_nitveg(i,j)  !net nitrifcation after subtracting losses

      nitrif(i)      = nitrif(i)  + nitrifveg(i,j) *fcancmx(i,j)      !grid avg. nitrification
      no_nit(i)      = no_nit(i)  + no_nitveg(i,j) *fcancmx(i,j)      !grid avg. nitrification-induced NO loss
      n2o_nit(i)     = n2o_nit(i) + n2o_nitveg(i,j)*fcancmx(i,j)      !grid avg. nitrification-induced N2O loss
      barefrac(i)    = barefrac(i)- fcancmx(i,j)
250   continue
     !---bare gorund
      nitrifveg(i,iccp1)  = min(max(mu_nit*fnit_t(i,iccp1)*fnit_sw(i)*nh4_mass(i,iccp1),0.0),nh4_mass(i,iccp1))
      no_nitveg(i,iccp1)  = mu_no_nit*nitrifveg(i,iccp1)
      n2o_nitveg(i,iccp1) = mu_n2o_nit*nitrifveg(i,iccp1)
      nitrifveg(i,iccp1)  = nitrifveg(i,iccp1) - no_nitveg(i,iccp1) - n2o_nitveg(i,iccp1) !subtracting losses
      nitrif(i)           = nitrif(i) + nitrifveg(i,iccp1)*barefrac(i)
      no_nit(i)           = no_nit(i) + no_nitveg(i,iccp1)*barefrac(i)
      n2o_nit(i)          = n2o_nit(i)+ n2o_nitveg(i,iccp1)*barefrac(i)
240   continue

!---checking the mass conservation

do 260 j= 1, iccp1
   do 270 i = il1, il2

      if (spinfast.eq.1) then
         no3_mass_in(i,j)  = no3_mass(i,j) !to check the balance
         nh4_mass_in(i,j)  = nh4_mass(i,j) !to check the balance
         nh4_mass_out(i,j) = nh4_mass(i,j) - (nitrifveg(i,j) + no_nitveg(i,j) + n2o_nitveg(i,j))
         no3_mass_out(i,j) = no3_mass(i,j) + nitrifveg(i,j)

        if (nh4_mass_out(i,j) .lt. 0.0) then
            write(*,*)'nh4_mass lt zero at i=',i,' for pft=',j,''
            write(*,*)'nh4_mass = ',nh4_mass_out(i,j)
            call xit ('nitrification',-200)
        elseif (no3_mass_out(i,j) .lt. 0.0) then
            write(*,*)'no3_mass lt zero at i=',i,' for pft=',j,''
            write(*,*)'no3_mass = ',no3_mass_out(i,j)
            call xit ('nitrification',-300)
        endif

        if (abs(no3_mass_in(i,j)-no3_mass_out(i,j)+nitrifveg(i,j)).gt.ntolerance) then
              write(*,*)'imbalance in nitrate pool in nitrification &
                         subroutine at (i)=',i,'pft=',j  !Note: j=10 is bareground
        elseif (abs(nh4_mass_in(i,j)-nh4_mass_out(i,j)-(nitrifveg(i,j)+&
                 no_nitveg(i,j)+n2o_nitveg(i,j))).gt.ntolerance) then
              write(*,*)'imbalance in ammonium pool in nitrification &
                         subroutine at (i)=',i,'pft=',j  !Note: j=10 is bareground
        endif

      endif

270   continue
260   continue


end
