!>\file
!>Canadian Terrestrial Ecosystem Model (CTEM)
!!Subroutine to calculate NH3 (ammonia) volatilization from the NH4+ (ammonium) pool.
!!
!!Following Behera et al. (2013) [Ammonia in the atmosphere: a review on emission sources, atmospheric chemistry and             
!!deposition on terrestrial bodies. Environ Sci Pollut Res(2013)20:8092-8131], the instantaneous rate of NH3 loss is
!!calculated as \f$nvol(i,j)=K_b(\chi-NH3a)\f$ (gN/m2s) where \f$K_b=1/(r_a+r_b)\f$ (ms^{-1}) is a bulk transfer coefficient,
!!\chi is concentration of NH3 in the air at the soil/plant-air interface and NH3a is the concentration of NH3 in the free
!!atmosphere. \f$r_a (sm^{-1})\f$ is aerodynamic resistance in the turbulent boundary layer estimated as \f$1./CFLUX_GA\f$.
!!\f$r_b (sm^{-1})\f$ is the resistance of the laminar boundary layer calculated as \f$r_b=6.2*(ustar^-0.67)\f$ following
!!Eq. (10) in Sommer et al. (2004): Ammonia emission from mineral fertilizers and fertilized crops. Adv Agron 82:557-622. 
!!\f$\chi\f$ is calculated as \f$\chi=NH_{3L}*10^{1477.7/T-1.69}\f$ from Eq. (6) in Behera et al. (2013).
!!\f$NH_{3L}=TAN/(1+10^{0.09018+2729.92/T-PH})\f$ following Eq. (5) in Behera et al. (2013) where TAN indicates the
!!concentration of total ammoniacal nitrogen (here NH4+ pool) and NH3L is the concentration of NH3 in the solution.



!!(in g.N/m2.s; m2 of gridcell area) 


subroutine volatilnh3(il1, il2, tbar, CFLUX_GA, USTARBS_GA, soilPH, &
                !--- input variables above this line
                      nh4_mass)
                !--- variables updated above this line 
!
!-------------------------------------------------
! 27 Aug 2018: A. Asaadi   


use ctem_params, only : ilg, ignd, icc, pftlist, iccp1, NH3a, nvol_coeff

implicit none

!ignd: Number of soil layers
!icc : Number of ctem PFTs, currently 9
!ilg : Number of grid cells in each latitude circle

!----- inputs

integer,intent(in)   :: il1              !<il1=1
integer,intent(in)   :: il2              !<il2=ilg (no. of grid cells in latitude circle)
real,dimension(ilg,ignd)  :: tbar        !<soil temperature, k
real,dimension(ilg)       :: soilPH      !<soil PH at its first 4.5 cm layer, should be multiplied by 0.1
real,dimension(ilg)       :: CFLUX_GA    !<aerodynamic conductance (\f$[m s^{-1} ]\f$), inverse of boundary layer aerodynamic resistance (ra)
real,dimension(ilg)       :: USTARBS_GA  !<friction velocity \f$[m s^{-1} ]\f$ 

!----- variables updated
real,dimension(ilg,iccp1),intent(inout)  :: nh4_mass    !<ammonium (NH4+) pool for individual 9 pfts + bare (\f$g N/m^2\f$)

!----- local variables 
real,dimension(ilg,iccp1)  :: NH3L   !<concentration of NH3 at the soil surface (\f$g N m^{-3}\f$)
real,dimension(ilg,iccp1)  :: chi    !<concentration of NH3 at the soil/plant-air interface (\f$g N m^{-3}\f$)
real,dimension(ilg,iccp1)  :: nvol   !<nitrogen volatilization loss from the nh4_mass (i.e., ammonium) pool (\f$g N/m^2s\f$)
real,dimension(ilg)        :: rb     !<resistance of the laminar boundary layer (\f$sm^-1\f$)
real,dimension(ilg)        :: ra     !<aerodynamic resistance of the turbulent boundary layer (\f$sm^-1\f$)
integer i,j

!-----
nvol(:,:)= 0.0

do 01 i = il1, il2
   rb(i)= 6.2*USTARBS_GA(i)**(-0.67)
   ra(i)= CFLUX_GA(i)**(-1.)
   do 02 j= 1, iccp1
      NH3L(i,j)= nh4_mass(i,j)/(1.+10.**(0.09018+(2729.92/tbar(i,1))-soilPH(i)*0.1)) 
      chi(i,j) = NH3L(i,j)*10.**((1477.7/tbar(i,1))-1.69)                            
      nvol(i,j)= nvol_coeff*max((1./(ra(i)+rb(i)))*(chi(i,j)-NH3a),0.)
!      write(*,*)'nvol, nh4mass, %nvol/nh4mass= ',nvol(i,j),nh4_mass(i,j),100.*nvol(i,j)/nh4_mass(i,j)
02 continue
01 continue
     

end
