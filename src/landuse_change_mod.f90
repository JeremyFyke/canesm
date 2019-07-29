!>\file
!>Central module for all land use change operations
module landuse_change

use ctem_params

implicit none

! subroutines contained in this module:
public  :: initializeLandCover
public  :: luc
private :: adjust_luc_fracs
private :: adjust_fracs_comp

contains

!-------------------------------------------------------------------------------------------------------------
!>\ingroup landuse_change_initializeLandCover
!>@{
!>Initializes and checks over the PFT fractional cover.
!> @author Joe Melton

subroutine initializeLandCover
!
!    6   Oct  2017  - Rewrote now to only initialize and not read in the LUC since that
!     J. Melton       is now done via netcdfs files. Also removed onetile_perPFT since we
!                     no longer support that code option.
!
!    11  Jul  2016  - Further bug fixes for competing for space within a tile
!     J. Melton
!
!     9  Mar  2016  - Adapt for tiling where we compete for space within a tile
!     J. Melton
!
!     3  Feb  2016  - Remove mosaic flag and replace it with the onetile_perPFT one.
!     J. Melton

!     9  Jan. 2013  - this subroutine takes in luc information from
!     J. Melton       a luc file and adapts them for runclassctem
!                     it is run once to set up the luc info before the
!                     model timestepping begins.
!
!     7  Feb. 2014  - Adapt it to work with competition and start_bare
!     J. Melton
!
!     28 Mar. 2014  - Add in check to ensure we don't make a negative bare
!     J. Melton       fraction when we add in seed fractions.
!

use ctem_params,        only : nmos,nlat,icc,ican,icp1,seed,crop,numcrops,minbare,&
                               modelpft,l2max,nol2pfts
use ctem_statevars,     only : c_switch,vrot
use class_statevars,    only : class_rot

implicit none

! pointers

logical, pointer :: start_bare
logical, pointer :: PFTCompetition
real, dimension(:,:,:), pointer :: FCANROT
real, dimension(:,:,:), pointer :: pfcancmxrow
real, dimension(:,:,:), pointer :: fcancmxrow
real, dimension(:,:,:), pointer :: nfcancmxrow

! local variables:
real, dimension(nlat,nmos) :: barfm  !<bare fraction, used in competition runs to ensure that the bare ground fraction is at least seed.
integer, dimension(1) :: bigpft
integer, dimension(nlat,nmos,icc-numcrops) :: indexposj ! temp var
integer, dimension(nlat,nmos,icc-numcrops) :: indexposm ! temp var
integer :: j,m,i,n,k
integer :: k2,k1
real, dimension(nlat,nmos,icc-numcrops) :: pftarrays ! temp variable

start_bare        => c_switch%start_bare
PFTCompetition    => c_switch%PFTCompetition
FCANROT           => class_rot%FCANROT
pfcancmxrow       => vrot%pfcancmx
nfcancmxrow       => vrot%nfcancmx
fcancmxrow        => vrot%fcancmx

!>-------------------------
!>Some initilizations
FCANROT = 0.0
barfm = 1.0
pftarrays = 0.0

! Set nfcancmxrow to fcancmxrow at start. fcancmxrow is what is initialized from the initial conditions file or
! from the LUC file.
nfcancmxrow(:,:,:) = fcancmxrow(:,:,:)

if (PFTCompetition) then
    do i = 1, nlat
        do m = 1, nmos
            k=1  !reset k for next tile
            do j = 1, icc
                if (.not. crop(j)) then
                    if (start_bare) then
                        nfcancmxrow(i,m,j)=seed
                    else !>not starting bare, but still make sure you have at least seed
                        nfcancmxrow(i,m,j)=max(seed,fcancmxrow(i,m,j))
                    end if
                    barfm(i,m) = barfm(i,m) - nfcancmxrow(i,m,j)
!print*,k,i,m,j,nfcancmxrow(i,m,j),seed,barfm(i,m)
                    !> Keep track of the non-crop nfcancmx for use in loop below.
                    !> pftarrays keeps track of the nfcancmxrow for all non-crops
                    !> indexposj and indexposm store the index values of the non-crops
                    !> in a continuous array for use later. n and k are then the indexes used by
                    !> these arrays.
                    pftarrays(i,m,k) = nfcancmxrow(i,m,j)
                    indexposj(i,m,k) = j
! print*,indexposj(i,m,k)
                    !indexposm(i,m,k) = n
                    n = n+1
                    k = k+1
                    !if (j == icc) k=1  !reset k for next tile
                end if !crops
            end do !icc
        end do !nmos
    end do !nlat

    !> check that in making these seed fraction we haven't made our total fraction
    !> more than 1.0.
    do i=1,nlat
            do m = 1,nmos
                if (barfm(i,m) .lt. 0.) then

                    !> Find out which of the non-crop PFTs covers the largest area.
                    bigpft=maxloc(pftarrays(i,m,:))
                    !> j is then the nmos index and m is the icc index of the PFT with the largest area
                    j = indexposj(i,m,bigpft(1))
                    print*,'big',bigpft,j
                    !>
                    !> Reduce the most dominant PFT by barf and minbare. The extra
                    !! amount is to ensure we don't have trouble later with an extremely
                    !! small bare fraction. barf is a negative value.
                    !!
                    nfcancmxrow(i,m,j)=nfcancmxrow(i,m,j)+barfm(i,j) - minbare

                end if

            end do !nmos
    end do !nlat
end if  ! PFTCompetition

!> get fcans for use by class using the nfcancmxs just read in
k1=0
do 997 j = 1, ican
    if(j.eq.1) then
    k1 = k1 + 1
    else
    k1 = k1 + nol2pfts(j-1)
    endif
    k2 = k1 + nol2pfts(j) - 1
    do 998 n = k1, k2
    do i = 1, nlat
        do m = 1, nmos
            FCANROT(i,m,j)=FCANROT(i,m,j)+nfcancmxrow(i,m,n)
        enddo
    enddo
998       continue
997     continue

!> assign the present pft fractions from those just read in
fcancmxrow(:,:,:)=nfcancmxrow(:,:,:)
pfcancmxrow(:,:,:)=nfcancmxrow(:,:,:)

return

end subroutine initializeLandCover
!>@}
!=======================================================================
!>\ingroup landuse_change_luc
!>@{
!> Deals with the changes in the land cover and estimates land use change (LUC)
!! related carbon emissions. based on whether there is conversion of forests/grassland to crop area,
!! or croplands abandonment, this subroutine reallocates carbon from live vegetation to litter
!! and soil c components. the decomposition from the litter and soil c pools thus implicitly models luc
!! related carbon emissions. set of rules are followed to determine the fate of carbon that
!! results from deforestation or replacement of grasslands by crops.
!> @author Vivek Arora
subroutine    luc(il1,         il2,           nilg,         nol2pfts,       &
                  grclarea,    pfcancmx,      nfcancmx,     iday,           &
                  todfrac,     yesfrac,       interpol,     PFTCompetition, &
                  leapnow,                                                  &
!---------------- inputs above this line ------------------------------------
                  gleafmas,    gleafmas_ns,   gleafmas_s,   bleafmas,       &
                  stemmass,    stemmass_ns,   stemmass_s,   rootmass,       &
                  rootmass_ns, rootmass_s,    litrmass,     soilcmas,       &
                  vgbiomas,    gavgltms,      gavgscms,     fcancmx,        &
                  fcanmx,      ngleafmas,     ngleafmas_ns, ngleafmas_s,    &
                  nbleafmas,   nstemmass,     nstemmass_ns, nstemmass_s,    &
                  nrootmass,   nrootmass_ns,  nrootmass_s,  nlitrmass,      &
                  soilnmas,    nh4_mass,      no3_mass,                     &
!---------------- updated above this line, outputs below --------------------
                  lucemcom,    lucltrin,      lucsocin)
!
!----------------------------------------------------------------------------
!
!     24  July 2019  - Add in N cycle related parts, cleaned up code
!     A. Asaadi
!
!     31  Jan 2014  - Moved parameters to global file (ctem_params.f90)
!     J. Melton
!
!     18  Apr. 2013 - made it so that you will exit luc if the grid cell has
!     J. Melton       no actual luc in this timestep. removed some extraneous checks.
!
!     02  Jan. 2004 - this subroutine deals with the changes in the land
!     V. Arora        cover and estimates land use change (luc)
!                     related carbon emissions. based on whether there
!                     is conversion of forests/grassland to crop area,
!                     or croplands abandonment, this subroutine
!                     reallocates carbon from live vegetation to litter
!                     and soil c components. the decomposition from the
!                     litter and soil c pools thus implicitly models luc
!                     related carbon emissions. set of rules are
!                     followed to determine the fate of carbon that
!                     results from deforestation or replacement of
!                     grasslands by crops.
!
!     ----------------------------------------------------------------
!     inputs
!
!     icc         - no of pfts for use by ctem, currently 9
!     ican        - no of pfts for use by class, currently 4
!     ----------------------------------------------------------------
      use ctem_params,        only : icc, ican, zero, km2tom2, iccp1,     &
                                     combust, paper, furniture, bmasthrs, &
                                     tolrnce1, tolrance, crop, numcrops,  &
                                     minbare
      use ctem_statevars,     only : c_switch

      implicit none

      integer :: il1                               !<il1=1
      integer :: il2                               !<il2=nilg
      integer :: nilg                              !<no. of grid cells in latitude circle(this is passed in as either ilg or nlat depending on comp/mos)
      integer :: i, j, k, m, n, k1, k2, q          !FLAG q needed? JM
      integer :: iday                              !<day of year
      integer,dimension(ican)     :: nol2pfts      !<number of level 2 pfts
      integer,dimension(nilg,icc) :: fraciord      !<fractional coverage increase or decrease increase +1, decrease -1
      integer,dimension(nilg,icc) :: treatind      !<treatment index for combust, paper, & furniture
      integer,dimension(nilg)     :: bareiord      !<bare fraction increases or decreases
      integer :: lrgstpft(1)                       !<
      integer,dimension(nilg,icc-numcrops) :: indexpos !<
      logical :: leapnow                           !< true if this year is a leap year. Only used if the switch 'leap' is true.
      logical :: interpol                          !<if todfrac & yesfrac are provided then interpol must be set to false so that
                                                   !<this subroutine doesn't do its own interpolation using pfcancmx and nfcancmx
                                                   !<which are year end values
      logical,dimension(nilg)     ::  luctkplc     !<
      logical  :: PFTCompetition                   !<true if the competition subroutine is on.
      logical, pointer :: Ncycle_on                !<true if nitrogen cycle is on.

      real,dimension(nilg,icc)   :: gleafmas       !<green or live leaf mass in kg c/m2, for the 9 pfts
      real,dimension(nilg,icc)   :: gleafmas_ns    !<non-structural green or live leaf mass in kg c/m2, for the 9 pfts
      real,dimension(nilg,icc)   :: gleafmas_s     !<structural green or live leaf mass in kg c/m2, for the 9 pfts
      real,dimension(nilg,icc)   :: bleafmas       !<brown or dead leaf mass in kg c/m2, for the 9 pfts
      real,dimension(nilg,icc)   :: stemmass       !<stem biomass in kg c/m2, for the 9 pfts
      real,dimension(nilg,icc)   :: stemmass_ns    !<non-structural stem biomass in kg c/m2, for the 9 pfts
      real,dimension(nilg,icc)   :: stemmass_s     !<structurla stem biomass in kg c/m2, for the 9 pfts
      real,dimension(nilg,icc)   :: rootmass       !<root biomass in kg c/m2, for the 9 pfts
      real,dimension(nilg,icc)   :: rootmass_ns    !<non-structural root biomass in kg c/m2, for the 9 pfts
      real,dimension(nilg,icc)   :: rootmass_s     !<structural root biomass in kg c/m2, for the 9 pfts

      real,dimension(nilg,icc)   :: ngleafmas      !<green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
      real,dimension(nilg,icc)   :: ngleafmas_ns   !<non-structural green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
      real,dimension(nilg,icc)   :: ngleafmas_s    !<structural green leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
      real,dimension(nilg,icc)   :: nbleafmas      !<brown leaf nitrogen mass for individual PFTs (\f$g N/m^2\f$)
      real,dimension(nilg,icc)   :: nstemmass      !<stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
      real,dimension(nilg,icc)   :: nstemmass_ns   !<non-structural stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
      real,dimension(nilg,icc)   :: nstemmass_s    !<structural stem nitrogen mass for individual PFTs (\f$g N/m^2\f$)
      real,dimension(nilg,icc)   :: nrootmass      !<root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
      real,dimension(nilg,icc)   :: nrootmass_ns   !<non-structural root nitrogen mass for individual PFTs (\f$g N/m^2\f$)
      real,dimension(nilg,icc)   :: nrootmass_s    !<structural root nitrogen mass for individual PFTs (\f$g N/m^2\f)
      real,dimension(nilg,iccp1) :: nlitrmass      !<litter nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
      real,dimension(nilg,iccp1) :: soilnmas       !<soil organic nitrogen mass for individual PFTs + bare (\f$g N/m^2\f$)
      real,dimension(ilg,iccp1)  :: nh4_mass       !<ammonium mass for individual 9 pfts + bare (\f$g N/m^2\f$)
      real,dimension(ilg,iccp1)  :: no3_mass       !<nitrate mass for individual 9 pfts + bare (\f$g N/m^2\f$)

      real,dimension(nilg,icc)   :: fcancmx        !<max. fractional coverages of ctem's 9 pfts.
      real,dimension(nilg,icc)   :: pfcancmx       !<previous max. fractional coverages of ctem's 9 pfts.
      real,dimension(nilg)       :: vgbiomas       !<grid averaged vegetation biomass, kg c/m2
      real,dimension(nilg,iccp1) :: soilcmas       !<soil c mass in kg c/m2, for the 9 pfts + bare
      real,dimension(nilg,iccp1) :: litrmass       !<litter mass in kg c/m2, for the 9 pfts + bare
      real,dimension(nilg)       :: gavgltms       !<grid averaged litter mass, kg c/m2
      real,dimension(nilg)       :: gavgscms       !<grid averaged soil c mass, kg c/m2
      real,dimension(nilg,icc)   :: nfcancmx       !<next max. fractional coverages of ctem's 9 pfts.
      real,dimension(nilg,icc)   :: fcancmy        !<
      real,dimension(nilg,icc)   :: todfrac        !<today's fractional coverage of all pfts
      real,dimension(nilg,icc)   :: yesfrac        !<yesterday's fractional coverage of all pfts

      real,dimension(nilg,ican)  :: fcanmx         !<fractional coverages of class 4 pfts (these are found based on new fcancmxs)
      real,dimension(nilg,icc)   :: delfrac        !<
      real,dimension(nilg,icc)   :: cabvgmass      !<above-ground C biomass
      real,dimension(nilg,icc)   :: nabvgmass      !<above-ground N biomass
      real,dimension(nilg)       :: grclarea       !<gcm grid cell area, km2
      real,dimension(nilg,icc)   :: ccombust       !<total carbon from deforestation- combustion
      real,dimension(nilg,icc)   :: cpaper         !<total carbon from deforestation- paper
      real,dimension(nilg,icc)   :: cfurntur       !<total carbon from deforestation- furniture
      real,dimension(nilg,icc)   :: ncombust       !<total nitrogen from deforestation- combustion
      real,dimension(nilg,icc)   :: npaper         !<total nitrogen from deforestation- paper
      real,dimension(nilg,icc)   :: nfurntur       !<total nitrogen from deforestation- furniture
      real,dimension(nilg,icc)   :: cincrlitr      !<
      real,dimension(nilg,icc)   :: cincrsoil      !<
      real,dimension(nilg,icc)   :: nincrlitr      !<
      real,dimension(nilg,icc)   :: nincrsoil      !<
      real,dimension(nilg,icc)   :: nincrnh4       !<
      real,dimension(nilg,icc)   :: nincrno3       !<
      real,dimension(nilg)       :: cchopedbm      !<chopped off C biomass
      real,dimension(nilg)       :: nchopedbm      !<chopped off N biomass
      real,dimension(nilg,icc)   :: compdelfrac    !<with competition on, this is the change in pft frac per timestep

      real :: credubmas1                           !<
      real :: nredubmas1                           !<
      real :: credubmas2                           !<
      real :: nredubmas2                           !<
      real :: term                                 !<
      real,dimension(nilg)       :: barefrac       !<initialize bare fraction to 1.0
      real,dimension(nilg)       :: cgrsumcom      !<grid sum of combustion carbon for all pfts that are chopped
      real,dimension(nilg)       :: cgrsumpap      !<grid sum of paper carbon for all pfts that are chopped
      real,dimension(nilg)       :: cgrsumfur      !<grid sum of furniture carbon for all pfts that are chopped
      real,dimension(nilg)       :: cgrsumlit      !<grid sum of litter carbon for all pfts that are chopped
      real,dimension(nilg)       :: cgrsumsol      !<grid sum of soil carbon for all pfts that are chopped
      real,dimension(nilg)       :: ngrsumcom      !<grid sum of combustion nitrogen for all pfts that are chopped
      real,dimension(nilg)       :: ngrsumpap      !<grid sum of paper nitrogen for all pfts that are chopped
      real,dimension(nilg)       :: ngrsumfur      !<grid sum of furniture nitrogen for all pfts that are chopped
      real,dimension(nilg)       :: ngrsumlit      !<grid sum of litter nitrogen for all pfts that are chopped
      real,dimension(nilg)       :: ngrsumsol      !<grid sum of soil nitrogen for all pfts that are chopped
      real,dimension(nilg)       :: ngrsumnh4      !<grid sum of nh4 nitrogen for all pfts that are chopped
      real,dimension(nilg)       :: ngrsumno3      !<grid sum of no3 nitrogen for all pfts that are chopped
      real,dimension(nilg)       :: pbarefra       !<initialize previous years's bare fraction to 1.0
      real,dimension(nilg)       :: cgrdencom      !<grid averaged densities for combustion carbon
      real,dimension(nilg)       :: cgrdenpap      !<grid averaged densities for paper carbon
      real,dimension(nilg)       :: cgrdenfur      !<grid averaged densities for furniture carbon
      real,dimension(nilg)       :: cgrdenlit      !<grid averaged densities for litter carbon
      real,dimension(nilg)       :: cgrdensol      !<grid averaged densities for soil c carbon
      real,dimension(nilg)       :: ngrdencom      !<grid averaged densities for combustion nitrogen
      real,dimension(nilg)       :: ngrdenpap      !<grid averaged densities for paper nitrogen
      real,dimension(nilg)       :: ngrdenfur      !<grid averaged densities for furniture nitrogen
      real,dimension(nilg)       :: ngrdenlit      !<grid averaged densities for litter nitrogen
      real,dimension(nilg)       :: ngrdensol      !<grid averaged densities for soil nitrogen
      real,dimension(nilg)       :: ngrdennh4      !<grid averaged densities for nh4 nitrogen
      real,dimension(nilg)       :: ngrdenno3      !<grid averaged densities for no3 nitrogen
      real,dimension(nilg)       :: totcmass       !<total c mass (live+dead)
      real,dimension(nilg)       :: totnmass       !<total N mass (live+dead)
      real,dimension(nilg)       :: totlcmass      !<total c mass (live)
      real,dimension(nilg)       :: totlnmass      !<total N mass (live)
      real,dimension(nilg)       :: totdcmass_lit  !<total c mass (dead) litter
      real,dimension(nilg)       :: totdnmass_lit  !<total N mass (dead) litter
      real,dimension(nilg)       :: new_totcmass   !<total c mass (live+dead) after luc treatment
      real,dimension(nilg)       :: new_totnmass   !<total N mass (live+dead) after luc treatment
      real,dimension(nilg)       :: new_totlcmass  !<total c mass (live) after luc treatment
      real,dimension(nilg)       :: new_totlnmass  !<total N mass (live) after luc treatment
      real,dimension(nilg)       :: new_totdcmass_lit  !<total c mass (dead) litter after luc treatment
      real,dimension(nilg)       :: new_totdnmass_lit  !<total N mass (dead) litter after luc treatment
      real,dimension(nilg)       :: lucemcom           !<luc related carbon emission losses from combustion u-mol co2/m2.sec
      real,dimension(nilg)       :: pvgbioms           !<
      real,dimension(nilg)       :: pgavltms           !<
      real,dimension(nilg)       :: pgavscms           !<
      real,dimension(nilg)       :: lucltrin           !<luc related input to litter pool, u-mol co2/m2.sec
      real,dimension(nilg)       :: lucsocin           !<luc related input to soil carbon pool, u-mol co2/m2.sec
      real,dimension(nilg)       :: totdcmass_sol      !<total c mass (dead) soil c
      real,dimension(nilg)       :: totdnmass_sol      !<total N mass (dead) soil N
      real,dimension(nilg)       :: totdnmass_nh4      !<total N mass (dead) nh4
      real,dimension(nilg)       :: totdnmass_no3      !<total N mass (dead) no3
      real,dimension(nilg)       :: new_totdcmass_sol  !<total c mass (dead) soil c after luc treatment
      real,dimension(nilg)       :: new_totdnmass_sol  !<total N mass (dead) soil N after luc treatment
      real,dimension(nilg)       :: new_totdnmass_nh4  !<total N mass (dead) nh4 after luc treatment
      real,dimension(nilg)       :: new_totdnmass_no3  !<total N mass (dead) no3 after luc treatment
      real,dimension(nilg,icc-numcrops) :: pftarrays   !<

      Ncycle_on => c_switch%Ncycle_on

!>---------------------------------------------------------------
!>Constants and parameters are located in ctem_params.f90
!>---------------------------------------------------------------


      if(icc.ne.9)                               call xit('luc',-1)
      if(ican.ne.4)                              call xit('luc',-2)

!>------------------------------------------------------------------

!>find/use provided current and previous day's fractional coverage
!>if competition is on, we will adjust these later.

      if(interpol) then !> perform interpolation
       do 110 j = 1, icc
        do 111 i = il1, il2
          if (PFTCompetition .and. .not. crop(j)) then !FLAG!! JM. ADDED if loop JUL 11 2016 TEST!!!
            nfcancmx(i,j)=yesfrac(i,j)
            pfcancmx(i,j)=yesfrac(i,j)
          end if
          delfrac(i,j)=nfcancmx(i,j)-pfcancmx(i,j) !change in fraction

          if (leapnow) then
            delfrac(i,j)=delfrac(i,j)/366.0
          else
            delfrac(i,j)=delfrac(i,j)/365.0
          endif

          fcancmx(i,j)=pfcancmx(i,j)+(real(iday)*delfrac(i,j))   ! current day
          fcancmy(i,j)=pfcancmx(i,j)+(real(iday-1)*delfrac(i,j)) ! previous day

          if( fcancmx(i,j).lt.0.0.and.abs(fcancmx(i,j)).lt.1.0e-05)then
            fcancmx(i,j)=0.0
          else if( fcancmx(i,j).lt.0.0.and. &
                abs(fcancmx(i,j)).ge.1.0e-05)then
            write(6,*)'fcancmx(',i,',',j,')=',fcancmx(i,j)
            write(6,*)'fractional coverage cannot be negative'
            call xit('luc',-3)
          endif

          if(fcancmy(i,j).lt.0.0.and.abs(fcancmy(i,j)).lt.1.0e-05)then
            fcancmy(i,j)=0.0
          else if( fcancmy(i,j).lt.0.0.and. &
         abs(fcancmy(i,j)).ge.1.0e-05)then
            write(6,*)'fcancmy(',i,',',j,')=',fcancmy(i,j)
            write(6,*)'fractional coverage cannot be negative'
            call xit('luc',-4)
          endif

111     continue
110    continue
      else !> use provided values but still check
!>they are not -ve
       do 115 j = 1, icc
        do 116 i = il1, il2
          fcancmx(i,j) = todfrac(i,j)
          fcancmy(i,j) = yesfrac(i,j)

          if( fcancmx(i,j).lt.0.0.and.abs(fcancmx(i,j)).lt.1.0e-05)then
            fcancmx(i,j)=0.0
          else if( fcancmx(i,j).lt.0.0.and. &
         abs(fcancmx(i,j)).ge.1.0e-05)then
            write(6,*)'fcancmx(',i,',',j,')=',fcancmx(i,j)
            write(6,*)'fractional coverage cannot be negative'
            call xit('luc',-5)
          endif

          if(fcancmy(i,j).lt.0.0.and.abs(fcancmy(i,j)).lt.1.0e-05)then
            fcancmy(i,j)=0.0
          else if( fcancmy(i,j).lt.0.0.and. &
         abs(fcancmy(i,j)).ge.1.0e-05)then
            write(6,*)'fcancmy(',i,',',j,')=',fcancmy(i,j)
            write(6,*)'fractional coverage cannot be negative'
            call xit('luc',-6)
          endif

116     continue
115    continue
      endif
!>
!>If competition is on, we need to adjust the other fractions for the increase/decrease
!>in cropland as only the crops areas is now specified.
      if (PFTCompetition) then

         call adjust_fracs_comp(il1,il2,nilg,iday,pfcancmx,yesfrac,delfrac,compdelfrac)

         do j = 1, icc
          do i = 1, il1, il2

            if (.not. crop(j)) then
             fcancmx(i,j)=yesfrac(i,j)+compdelfrac(i,j) !  current day
             fcancmy(i,j)=yesfrac(i,j) ! previous day
            end if
          end do

         end do
      end if
!>
!!check if this year's fractional coverages have changed or not for any pft
!!
      luctkplc(:)=.false.  ! did land use change take place for any pft in this grid cell
      do 200 j = 1, icc
        do 250 i = il1, il2
          if ( (abs(fcancmx(i,j)-fcancmy(i,j))).gt.zero ) then
            luctkplc(i)=.true. ! yes, luc did take place in this grid cell
          endif
250     continue
200   continue


!     only perform the rest of the subroutine if any luc is actually taking
!     place, otherwise exit.
      do 255 i = il1, il2
        if (luctkplc(i)) then
!     -------------------------------------------------------------------
!     initialization

      do 260 j = 1, ican
            fcanmx(i,j)=0.0 ! fractional coverage of class' pfts
260   continue

      do 270 j = 1, icc
          fraciord(i,j)=0     !fractional coverage increase or decrease
!                             !increase +1, decrease -1
          cabvgmass(i,j)=0.0  !above-ground C biomass
          nabvgmass(i,j)=0.0  !above-ground N biomass
          treatind(i,j) =0    !treatment index for combust, paper, & furniture
          ccombust(i,j) =0.0  !total carbon from deforestation- combustion
          cpaper(i,j)   =0.0  !total carbon from deforestation- paper
          cfurntur(i,j) =0.0  !total carbon from deforestation- furniture
          ncombust(i,j) =0.0  !total nitrogen from deforestation- combustion
          npaper(i,j)   =0.0  !total nitrogen from deforestation- paper
          nfurntur(i,j) =0.0  !total nitrogen from deforestation- furniture
270   continue

        pvgbioms(i)=vgbiomas(i)  ! store grid average quantities in
        pgavltms(i)=gavgltms(i)  ! temporary arrays
        pgavscms(i)=gavgscms(i)

        vgbiomas(i)=0.0
        gavgltms(i)=0.0
        gavgscms(i)=0.0


        barefrac(i)=1.0
        pbarefra(i)=1.0

        cgrsumcom(i)=0.0
        cgrsumpap(i)=0.0
        cgrsumfur(i)=0.0
        cgrsumlit(i)=0.0
        cgrsumsol(i)=0.0
        ngrsumcom(i)=0.0
        ngrsumpap(i)=0.0
        ngrsumfur(i)=0.0
        ngrsumlit(i)=0.0
        ngrsumsol(i)=0.0
        ngrsumnh4(i)=0.0
        ngrsumno3(i)=0.0

        cgrdencom(i)=0.0
        cgrdenpap(i)=0.0
        cgrdenfur(i)=0.0
        cgrdenlit(i)=0.0
        cgrdensol(i)=0.0
        ngrdencom(i)=0.0
        ngrdenpap(i)=0.0
        ngrdenfur(i)=0.0
        ngrdenlit(i)=0.0
        ngrdensol(i)=0.0
        ngrdennh4(i)=0.0
        ngrdenno3(i)=0.0

        totcmass(i)=0.0
        totnmass(i)=0.0
        totlcmass(i)=0.0
        totlnmass(i)=0.0
        totdcmass_lit(i)=0.0
        totdnmass_lit(i)=0.0
        totdcmass_sol(i)=0.0
        totdnmass_sol(i)=0.0
        totdnmass_nh4(i)=0.0
        totdnmass_no3(i)=0.0

        new_totcmass(i)=0.0
        new_totnmass(i)=0.0
        new_totlcmass(i)=0.0
        new_totlnmass(i)=0.0
        new_totdcmass_lit(i)=0.0
        new_totdnmass_lit(i)=0.0
        new_totdcmass_sol(i)=0.0
        new_totdnmass_sol(i)=0.0
        new_totdnmass_nh4(i)=0.0
        new_totdnmass_no3(i)=0.0

        lucemcom(i)=0.0
        lucltrin(i)=0.0
        lucsocin(i)=0.0

        bareiord(i)=0
        cchopedbm(i)=0.0
        nchopedbm(i)=0.0


!>initialization ends

!>-------------------------------------------------------------------

!>if land use change has taken place then get fcanmxs for use by class based on the new fcancmxs

      k1=0
      do 300 j = 1, ican
        if(j.eq.1) then
          k1 = k1 + 1
        else
          k1 = k1 + nol2pfts(j-1)
        endif
        k2 = k1 + nol2pfts(j) - 1
        do 301 m = k1, k2
            fcanmx(i,j)=fcanmx(i,j)+fcancmx(i,m)
            barefrac(i)=barefrac(i)-fcancmx(i,m)
301     continue
300   continue
!>
!>check if the interpol didn't mess up the barefrac. if so, take the
!!extra amount from the pft with the largest area. jm apr 24 2013.
!!but you can't take it from crops!
      pftarrays=0.

         if (barefrac(i).lt.0.0) then ! PFTCompetition only needs minbare but it checks later.

           k=1
           do j = 1,icc
            if (.not. crop(j)) then
             indexpos(i,k) = j
             pftarrays(i,k)=fcancmx(i,j)
             k=k+1
            end if
           end do

            lrgstpft = maxloc(pftarrays(i,:))
            j = indexpos(i,lrgstpft(1))

            if (PFTCompetition) then
               fcancmx(i,j) = fcancmx(i,j) + barefrac(i) - minbare
               barefrac(i) = minbare
            else
               fcancmx(i,j) = fcancmx(i,j) + barefrac(i)
               barefrac(i) = 0.0
            end if
         endif

!>find previous day's bare fraction using previous day's fcancmxs
      do 310 j = 1, icc
          pbarefra(i)=pbarefra(i)-fcancmy(i,j)
310   continue
!>
!>check if the interpol didn't mess up the pbarefra. if so, take the
!!extra amount from the pft with the largest area. jm apr 24 2013.
!!but you can't take it from crops!
         if (pbarefra(i).lt.0.0) then
           k=1
           do j = 1,icc
            if (.not. crop(j)) then
             indexpos(i,k) = j
             pftarrays(i,k)=fcancmy(i,j)
             k=k+1
            end if
           end do

            lrgstpft = maxloc(pftarrays(i,:))
            j = indexpos(i,lrgstpft(1))

           if (PFTCompetition) then
                fcancmy(i,j) = fcancmy(i,j) + pbarefra(i) - minbare
                pbarefra(i) = minbare
            else
                fcancmy(i,j) = fcancmy(i,j) + pbarefra(i)
                pbarefra(i) = 0.0
            end if

         endif
!>
!>based on sizes of 3 live pools and 2 dead pools we estimate the total amount of c in each grid cell.
!>
      do 320 j = 1, icc
          totlcmass(i)=totlcmass(i)+ &
                     (fcancmy(i,j)*(gleafmas(i,j)+bleafmas(i,j)+ &
                      stemmass(i,j)+rootmass(i,j))*grclarea(i)   &
                      *km2tom2)
          if (Ncycle_on) then
             totlnmass(i)= totlnmass(i)+ &
                           (fcancmy(i,j)*(ngleafmas(i,j)+nbleafmas(i,j)+ &
                            nstemmass(i,j)+nrootmass(i,j))*grclarea(i)    &
                            *km2tom2)
          endif !for Ncycle_on
320   continue

      do 340 j = 1, iccp1
          if(j.lt.iccp1) then
            term = fcancmy(i,j)
          else if(j.eq.iccp1) then
            term = pbarefra(i)
          endif
          totdcmass_lit(i)=totdcmass_lit(i)+ &
                            (term*litrmass(i,j)*grclarea(i)*km2tom2)
          totdcmass_sol(i)=totdcmass_sol(i)+ &
                            (term*soilcmas(i,j)*grclarea(i)*km2tom2)
          if (Ncycle_on) then
              totdnmass_lit(i)=totdnmass_lit(i)+ &
                               (term*nlitrmass(i,j)*grclarea(i)*km2tom2)
              totdnmass_sol(i)=totdnmass_sol(i)+ &
                               (term*soilnmas(i,j)*grclarea(i)*km2tom2)
              totdnmass_nh4(i)=totdnmass_nh4(i)+ &
                               (term*nh4_mass(i,j)*grclarea(i)*km2tom2)
              totdnmass_no3(i)=totdnmass_no3(i)+ &
                               (term*no3_mass(i,j)*grclarea(i)*km2tom2)
          endif !for Ncycle_on
340   continue

        totcmass(i)= totlcmass(i) + totdcmass_lit(i) + totdcmass_sol(i)
        totnmass(i)= totlnmass(i) + totdnmass_lit(i) + totdnmass_sol(i) + &
                     totdnmass_nh4(i) + totdnmass_no3(i)
!     bare fractions cannot be negative
        if( pbarefra(i).lt.0.0.and.abs(pbarefra(i)).lt.1.0e-05 )then
          pbarefra(i)=0.0
        else if(pbarefra(i).lt.0.0.and.abs(pbarefra(i)).ge.1.0e-05 )then
          write(6,*)'bare fractions cannot be negative'
          write(6,*)'prev. bare fraction(',i,')  =',pbarefra(i)
          call xit('luc',-7)
        endif

        if( barefrac(i).lt.0.0.and.abs(barefrac(i)).lt.1.0e-05 )then
          write(*,*)'setting bare to zero',barefrac(i)
          barefrac(i)=0.0
        else if(barefrac(i).lt.0.0.and.abs(barefrac(i)).ge.1.0e-05 )then
          write(6,*)'bare fractions cannot be negative'
          write(6,*)'bare fraction(',i,')  =',barefrac(i)
          call xit('luc',-8)
        endif
!>     find above ground biomass and treatment index for combust, paper,
!>     and furniture
      k1=0
      do 500 j = 1, ican
        if(j.eq.1) then
          k1 = k1 + 1
        else
          k1 = k1 + nol2pfts(j-1)
        endif
        k2 = k1 + nol2pfts(j) - 1
        do 510 m = k1, k2
            cabvgmass(i,m) = gleafmas(i,m) + bleafmas(i,m) + stemmass(i,m)
            if(j.eq.1.or.j.eq.2) then  ! trees
              if(cabvgmass(i,m).ge.bmasthrs(1)) then !forest
                treatind(i,m)=1
              else if (cabvgmass(i,m).le.bmasthrs(2)) then !bush
                treatind(i,m)=3
              else  !shrubland
                treatind(i,m)=2
              endif
            else                       !crops and grasses
              treatind(i,m)=3
            endif
            if (Ncycle_on) then
              nabvgmass(i,m)= ngleafmas(i,m)+ nbleafmas(i,m)+ nstemmass(i,m)
            endif !for Ncycle_on
510     continue
500   continue

!>check if a pft's fractional cover is increasing or decreasing

      do 550 j = 1, icc
          if( ( fcancmx(i,j).gt.fcancmy(i,j)) .and. &
             (abs(fcancmy(i,j)-fcancmx(i,j)).gt.zero) ) then
              fraciord(i,j)=1  ! increasing
          else if( ( fcancmx(i,j).lt.fcancmy(i,j)) .and. &
                  (abs(fcancmy(i,j)-fcancmx(i,j)).gt.zero) ) then
              fraciord(i,j)=-1 ! decreasing
          endif
550   continue

!>check if bare fraction increases of decreases

        if( ( barefrac(i).gt.pbarefra(i)) .and. &
           (abs(pbarefra(i)-barefrac(i)).gt.zero) ) then
              bareiord(i)=1  !increasing
        else if ( ( barefrac(i).lt.pbarefra(i)) .and. &
                 (abs(pbarefra(i)-barefrac(i)).gt.zero) ) then
              bareiord(i)=-1 !decreasing
        endif

!>
!>if the fractional coverage of pfts increases then spread their live & dead biomass uniformly
!!over the new fraction. this effectively reduces their per m2 c/n density.
!!
      do 570 j = 1, icc
          if(fraciord(i,j).eq.1)then
            term = fcancmy(i,j)/fcancmx(i,j)

            gleafmas(i,j)    = gleafmas(i,j)    *term
            gleafmas_ns(i,j) = gleafmas_ns(i,j) *term
            gleafmas_s(i,j)  = gleafmas_s(i,j)  *term
            bleafmas(i,j)    = bleafmas(i,j)    *term
            stemmass(i,j)    = stemmass(i,j)    *term
            stemmass_ns(i,j) = stemmass_ns(i,j) *term
            stemmass_s(i,j)  = stemmass_s(i,j)  *term
            rootmass(i,j)    = rootmass(i,j)    *term
            rootmass_ns(i,j) = rootmass_ns(i,j) *term
            rootmass_s(i,j)  = rootmass_s(i,j)  *term
            litrmass(i,j)    = litrmass(i,j)    *term
            soilcmas(i,j)    = soilcmas(i,j)    *term
            if (Ncycle_on) then
               ngleafmas(i,j)   = ngleafmas(i,j)   *term
               ngleafmas_ns(i,j)= ngleafmas_ns(i,j)*term
               ngleafmas_s(i,j) = ngleafmas_s(i,j) *term
               nbleafmas(i,j)   = nbleafmas(i,j)   *term
               nstemmass(i,j)   = nstemmass(i,j)   *term
               nstemmass_ns(i,j)= nstemmass_ns(i,j)*term
               nstemmass_s(i,j) = nstemmass_s(i,j) *term
               nrootmass(i,j)   = nrootmass(i,j)   *term
               nrootmass_ns(i,j)= nrootmass_ns(i,j)*term
               nrootmass_s(i,j) = nrootmass_s(i,j) *term
               nlitrmass(i,j)   = nlitrmass(i,j)   *term
               soilnmas(i,j)    = soilnmas(i,j)    *term
               nh4_mass(i,j)    = nh4_mass(i,j)    *term
               no3_mass(i,j)    = no3_mass(i,j)    *term
            endif !for Ncycle_on
          endif
570   continue
!>
!>if bare fraction increases then spread its litter and soil c/n uniformly over the increased fraction
!>
        if(bareiord(i).eq.1)then
          term = pbarefra(i)/barefrac(i)
          litrmass(i,iccp1) = litrmass(i,iccp1) *term
          soilcmas(i,iccp1) = soilcmas(i,iccp1) *term
          if (Ncycle_on) then
             nlitrmass(i,iccp1)= nlitrmass(i,iccp1)*term
             soilnmas(i,iccp1) = soilnmas(i,iccp1) *term
             nh4_mass(i,iccp1) = nh4_mass(i,iccp1) *term
             no3_mass(i,iccp1) = no3_mass(i,iccp1) *term
          endif !for Ncycle_on
        endif
!>
!>if any of the pfts fractional coverage decreases, then we chop the
!!aboveground biomass and treat it according to our rules (burn it,
!!and convert it into paper and furniture). the below ground live
!!biomass and litter of this pfts gets assimilated into litter of
!!all pfts (uniformly spread over the whole grid cell), and soil c/n
!!from the chopped off fraction of this pft, gets assimilated into
!!soil c/n of all existing pfts as well.
!!
      k1=0
      do 600 j = 1, ican
        if(j.eq.1) then
          k1 = k1 + 1
        else
          k1 = k1 + nol2pfts(j-1)
        endif
        k2 = k1 + nol2pfts(j) - 1
        do 610 m = k1, k2
            if(fraciord(i,m).eq.-1)then

!>chop off above ground biomass
              credubmas1=(fcancmy(i,m)-fcancmx(i,m))*grclarea(i) &
                         *cabvgmass(i,m)*km2tom2

              if(credubmas1.lt.0.0)then
                write(6,*)'credubmas1 less than zero'
                write(6,*)'fcancmy-fcancmx = ',  &
                          fcancmy(i,m)-fcancmx(i,m)
                write(6,*)'grid cell = ',i,' pft = ',m
                call xit('luc',-9)
              endif
              if (Ncycle_on) then
                 nredubmas1=(fcancmy(i,m)-fcancmx(i,m))*grclarea(i) &
                            *nabvgmass(i,m)*km2tom2

                 if(nredubmas1.lt.0.0)then
                   write(6,*)'nredubmas1 less than zero'
                   write(6,*)'fcancmy-fcancmx = ',  &
                              fcancmy(i,m)-fcancmx(i,m)
                   write(6,*)'grid cell = ',i,' pft = ',m
                   call xit('luc',-10)
                 endif
              endif !for Ncycle_on
!>
!>rootmass needs to be chopped as well and all of it goes to the litter/paper pool
!>
              credubmas2 =(fcancmy(i,m)-fcancmx(i,m))*grclarea(i)  &
                          *rootmass(i,m)*km2tom2
              if (Ncycle_on) then
                 nredubmas2=(fcancmy(i,m)-fcancmx(i,m))*grclarea(i)  &
                             *nrootmass(i,m)*km2tom2
              endif !for Ncycle_on

!>keep adding chopped off biomass for each pft to get the total for a grid cell for diagnostics

              cchopedbm(i)= cchopedbm(i) + credubmas1 + credubmas2
              if (Ncycle_on) then
                 nchopedbm(i)= nchopedbm(i) + nredubmas1 + nredubmas2
              endif !for Ncycle_on

!>find what's burnt, and what's converted to paper & furniture
              ccombust(i,m)= combust(treatind(i,m))*credubmas1
              cpaper(i,m)  = paper(treatind(i,m))*credubmas1 + credubmas2
              cfurntur(i,m)= furniture(treatind(i,m))*credubmas1
              if (Ncycle_on) then
                 ncombust(i,m)= combust(treatind(i,m))*nredubmas1
                 npaper(i,m)  = paper(treatind(i,m))*nredubmas1 + nredubmas2
                 nfurntur(i,m)= furniture(treatind(i,m))*nredubmas1
              endif !for Ncycle_on
!>keep adding all this for a given grid cell
              cgrsumcom(i) = cgrsumcom(i) + ccombust(i,m)
              cgrsumpap(i) = cgrsumpap(i) + cpaper(i,m)
              cgrsumfur(i) = cgrsumfur(i) + cfurntur(i,m)
              if (Ncycle_on) then
                 ngrsumcom(i) = ngrsumcom(i) + ncombust(i,m)
                 ngrsumpap(i) = ngrsumpap(i) + npaper(i,m)
                 ngrsumfur(i) = ngrsumfur(i) + nfurntur(i,m)
              endif !for Ncycle_on
!>
!>litter from the chopped off fraction of the chopped
!>off pft needs to be assimilated, and so does soil c/n from
!>the chopped off fraction of the chopped pft
!>
              credubmas1 =(fcancmy(i,m)-fcancmx(i,m))*grclarea(i) &
                          *litrmass(i,m)*km2tom2
              cincrlitr(i,m)=credubmas1

              credubmas1 =(fcancmy(i,m)-fcancmx(i,m))*grclarea(i) &
                          *soilcmas(i,m)*km2tom2
              cincrsoil(i,m)=credubmas1

              cgrsumlit(i)=cgrsumlit(i)+cincrlitr(i,m)
              cgrsumsol(i)=cgrsumsol(i)+cincrsoil(i,m)
              if (Ncycle_on) then
                 nredubmas1 =(fcancmy(i,m)-fcancmx(i,m))*grclarea(i) &
                             *nlitrmass(i,m)*km2tom2
                 nincrlitr(i,m)=nredubmas1

                 nredubmas1 =(fcancmy(i,m)-fcancmx(i,m))*grclarea(i) &
                             *soilnmas(i,m)*km2tom2
                 nincrsoil(i,m)=nredubmas1

                 nredubmas1 =(fcancmy(i,m)-fcancmx(i,m))*grclarea(i) &
                             *nh4_mass(i,m)*km2tom2
                 nincrnh4(i,m)=nredubmas1

                 nredubmas1 =(fcancmy(i,m)-fcancmx(i,m))*grclarea(i) &
                             *no3_mass(i,m)*km2tom2
                 nincrno3(i,m)=nredubmas1

                 ngrsumlit(i)=ngrsumlit(i)+nincrlitr(i,m)
                 ngrsumsol(i)=ngrsumsol(i)+nincrsoil(i,m)
                 ngrsumnh4(i)=ngrsumnh4(i)+nincrnh4(i,m)
                 ngrsumno3(i)=ngrsumno3(i)+nincrno3(i,m)
              endif !for Ncycle_on
            endif !for (fraciord(i,m).eq.-1)

610     continue
600   continue

!>if bare fraction decreases then chop off the litter and soil c/n
!!from the decreased fraction and add it to grsumlit & grsumsoc for spreading over the whole grid cell
!!
        if(bareiord(i).eq.-1)then

          credubmas1=(pbarefra(i)-barefrac(i))*grclarea(i) &
                     *litrmass(i,iccp1)*km2tom2

          credubmas2=(pbarefra(i)-barefrac(i))*grclarea(i) &
                     *soilcmas(i,iccp1)*km2tom2

          cgrsumlit(i)=cgrsumlit(i)+credubmas1
          cgrsumsol(i)=cgrsumsol(i)+credubmas2
          if (Ncycle_on) then
             nredubmas1=(pbarefra(i)-barefrac(i))*grclarea(i) &
                        *nlitrmass(i,iccp1)*km2tom2

             nredubmas2=(pbarefra(i)-barefrac(i))*grclarea(i) &
                        *soilnmas(i,iccp1)*km2tom2

             ngrsumlit(i)=ngrsumlit(i)+nredubmas1
             ngrsumsol(i)=ngrsumsol(i)+nredubmas2

             nredubmas1=(pbarefra(i)-barefrac(i))*grclarea(i) &
                        *nh4_mass(i,iccp1)*km2tom2
             ngrsumnh4(i)=ngrsumnh4(i)+nredubmas1

             nredubmas2=(pbarefra(i)-barefrac(i))*grclarea(i) &
                        *no3_mass(i,iccp1)*km2tom2
             ngrsumno3(i)=ngrsumno3(i)+nredubmas2
          endif !for Ncycle_on
        endif

!>calculate if the chopped off biomass equals the sum of grsumcom(i), grsumpap(i) & grsumfur(i)

       if( abs(cchopedbm(i)-cgrsumcom(i)-cgrsumpap(i)-cgrsumfur(i)).gt. &
          tolrnce1 ) then
           write(6,*)'at grid cell = ',i
           write(6,*)'chopped C biomass does not equals sum of total'
           write(6,*)'luc related emissions'
           write(6,*)'cchopedbm(i) = ',cchopedbm(i)
           write(6,*)'cgrsumcom(i) = ',cgrsumcom(i)
           write(6,*)'cgrsumpap(i) = ',cgrsumpap(i)
           write(6,*)'cgrsumfur(i) = ',cgrsumfur(i)
           write(6,*)'sum of cgrsumcom, cgrsumpap, cgrsumfur(i) = ', &
            cgrsumcom(i)+cgrsumpap(i)+cgrsumfur(i)
           call xit('luc',-11)
       endif
       if( Ncycle_on .and. abs(nchopedbm(i)-ngrsumcom(i)-ngrsumpap(i)-ngrsumfur(i)).gt. &
            tolrnce1 ) then
           write(6,*)'at grid cell = ',i
           write(6,*)'chopped N biomass does not equals sum of total'
           write(6,*)'luc related emissions'
           write(6,*)'nchopedbm(i) = ',nchopedbm(i)
           write(6,*)'ngrsumcom(i) = ',ngrsumcom(i)
           write(6,*)'ngrsumpap(i) = ',ngrsumpap(i)
           write(6,*)'ngrsumfur(i) = ',ngrsumfur(i)
           write(6,*)'sum of ngrsumcom, ngrsumpap, ngrsumfur(i) = ', &
                      ngrsumcom(i)+ngrsumpap(i)+ngrsumfur(i)
           call xit('luc',-12)
       endif
!>
!!spread chopped off stuff uniformly over the litter and soil c/n pools of all existing pfts, including the bare fraction.
!!
!!convert the available c/n into density
!!
        cgrdencom(i) =cgrsumcom(i)/(grclarea(i)*km2tom2)
        cgrdenpap(i) =cgrsumpap(i)/(grclarea(i)*km2tom2)
        cgrdenfur(i) =cgrsumfur(i)/(grclarea(i)*km2tom2)
        cgrdenlit(i) =cgrsumlit(i)/(grclarea(i)*km2tom2)
        cgrdensol(i) =cgrsumsol(i)/(grclarea(i)*km2tom2)
        if (Ncycle_on) then
           ngrdencom(i)=ngrsumcom(i)/(grclarea(i)*km2tom2)
           ngrdenpap(i)=ngrsumpap(i)/(grclarea(i)*km2tom2)
           ngrdenfur(i)=ngrsumfur(i)/(grclarea(i)*km2tom2)
           ngrdenlit(i)=ngrsumlit(i)/(grclarea(i)*km2tom2)
           ngrdensol(i)=ngrsumsol(i)/(grclarea(i)*km2tom2)
           ngrdennh4(i)=ngrsumnh4(i)/(grclarea(i)*km2tom2)
           ngrdenno3(i)=ngrsumno3(i)/(grclarea(i)*km2tom2)
        endif !for Ncycle_on

      do 650 j = 1, icc
          if(fcancmx(i,j).gt.zero)then
            litrmass(i,j) = litrmass(i,j) +cgrdenpap(i) +cgrdenlit(i)
            soilcmas(i,j) = soilcmas(i,j) +cgrdenfur(i) +cgrdensol(i)
            if (Ncycle_on) then
              nlitrmass(i,j)= nlitrmass(i,j)+ngrdenpap(i)+ngrdenlit(i)+ngrdencom(i)
              soilnmas(i,j) = soilnmas(i,j) +ngrdenfur(i)+ngrdensol(i)
              nh4_mass(i,j) = nh4_mass(i,j) +ngrdennh4(i)
              no3_mass(i,j) = no3_mass(i,j) +ngrdenno3(i)
            endif
          else
            gleafmas(i,j)    = 0.0
            gleafmas_ns(i,j) = 0.0
            gleafmas_s(i,j)  = 0.0
            bleafmas(i,j)    = 0.0
            stemmass(i,j)    = 0.0
            stemmass_ns(i,j) = 0.0
            stemmass_s(i,j)  = 0.0
            rootmass(i,j)    = 0.0
            rootmass_ns(i,j) = 0.0
            rootmass_s(i,j)  = 0.0
            litrmass(i,j)    = 0.0
            soilcmas(i,j)    = 0.0
            if (Ncycle_on) then
              ngleafmas(i,j)   = 0.0
              ngleafmas_ns(i,j)= 0.0
              ngleafmas_s(i,j) = 0.0
              nbleafmas(i,j)   = 0.0
              nstemmass(i,j)   = 0.0
              nstemmass_ns(i,j)= 0.0
              nstemmass_s(i,j) = 0.0
              nrootmass(i,j)   = 0.0
              nrootmass_ns(i,j)= 0.0
              nrootmass_s(i,j) = 0.0
              nlitrmass(i,j)   = 0.0
              soilnmas(i,j)    = 0.0
              nh4_mass(i,j)    = 0.0
              no3_mass(i,j)    = 0.0
            endif
          endif
650   continue

        if(barefrac(i).gt.zero)then
          litrmass(i,iccp1) = litrmass(i,iccp1) +cgrdenpap(i) +cgrdenlit(i)
          soilcmas(i,iccp1) = soilcmas(i,iccp1) +cgrdenfur(i) +cgrdensol(i)
          if (Ncycle_on) then
            nlitrmass(i,iccp1)= nlitrmass(i,iccp1)+ngrdenpap(i)+ngrdenlit(i)+ngrdencom(i)
            soilnmas(i,iccp1) = soilnmas(i,iccp1) +ngrdenfur(i)+ngrdensol(i)
            nh4_mass(i,iccp1) = nh4_mass(i,iccp1) +ngrdennh4(i)
            no3_mass(i,iccp1) = no3_mass(i,iccp1) +ngrdenno3(i)
          endif
        else
          litrmass(i,iccp1) =0.0
          soilcmas(i,iccp1) =0.0
          if (Ncycle_on) then
            nlitrmass(i,iccp1)=0.0
            soilnmas(i,iccp1) =0.0
            nh4_mass(i,iccp1) =0.0
            no3_mass(i,iccp1) =0.0
          endif
        endif

!>the combusted c is used to find the c flux that we can release into the atmosphere.

        lucemcom(i) =cgrdencom(i)
!>this is flux in kg c/m2.day that will be emitted
        lucltrin(i)=cgrdenpap(i) ! flux in kg c/m2.day
        lucsocin(i)=cgrdenfur(i) ! flux in kg c/m2.day

!>convert all land use change fluxes to u-mol co2-c/m2.sec
        lucemcom(i)=lucemcom(i)*963.62
        lucltrin(i)=lucltrin(i)*963.62
        lucsocin(i)=lucsocin(i)*963.62

!>and finally we see if the total amount of carbon and nitrogen are conserved

      do 700 j = 1, icc
          new_totlcmass(i)= new_totlcmass(i)+ fcancmx(i,j)* &
                            (gleafmas(i,j)+bleafmas(i,j)    &
                            +stemmass(i,j)+rootmass(i,j))   &
                            *grclarea(i)*km2tom2
          if (Ncycle_on) then
             new_totlnmass(i)= new_totlnmass(i)+ fcancmx(i,j)* &
                               (ngleafmas(i,j)+nbleafmas(i,j)  &
                               +nstemmass(i,j)+nrootmass(i,j)) &
                               *grclarea(i)*km2tom2
          endif
700   continue

      do 710 j = 1, iccp1
          if(j.lt.iccp1) then
            term = fcancmx(i,j)
          else if(j.eq.iccp1) then
            term = barefrac(i)
          endif
          new_totdcmass_lit(i) =new_totdcmass_lit(i)+ &
                                (term*litrmass(i,j)*grclarea(i)*km2tom2)
          new_totdcmass_sol(i)=new_totdcmass_sol(i)+ &
                               (term*soilcmas(i,j)*grclarea(i)*km2tom2)
          if (Ncycle_on) then
            new_totdnmass_lit(i)=new_totdnmass_lit(i)+ &
                                (term*nlitrmass(i,j)*grclarea(i)*km2tom2)
            new_totdnmass_sol(i)=new_totdnmass_sol(i)+ &
                                (term*soilnmas(i,j)*grclarea(i)*km2tom2)
            new_totdnmass_nh4(i)=new_totdnmass_nh4(i)+ &
                                (term*nh4_mass(i,j)*grclarea(i)*km2tom2)
            new_totdnmass_no3(i)=new_totdnmass_no3(i)+ &
                                (term*no3_mass(i,j)*grclarea(i)*km2tom2)
          endif
710   continue

        new_totcmass(i)= new_totlcmass(i) + new_totdcmass_lit(i) + new_totdcmass_sol(i)
        if (Ncycle_on) then
           new_totnmass(i)= new_totlnmass(i) + new_totdnmass_lit(i) + new_totdnmass_sol(i) &
                            + new_totdnmass_nh4(i) + new_totdnmass_no3(i)
        endif
!>
!>total litter mass (before + input from chopped off biomass) and after must be same
!>
        if( abs(totdcmass_lit(i)+cgrsumpap(i)-new_totdcmass_lit(i)).gt.tolrnce1 )then
           write(6,*)'at grid cell = ',i
           write(6,*)'total litter carbon does not balance after luc'
           write(6,*)'totdcmass_lit(i) = ',totdcmass_lit(i)
           write(6,*)'cgrsumpap(i)     = ',cgrsumpap(i)
           write(6,*)'totdcmass_lit(i) + cgrsumpap(i) = ', &
                      totdcmass_lit(i) + cgrsumpap(i)
           write(6,*)'new_totdcmass_lit(i) = ',new_totdcmass_lit(i)
           call xit('luc',-13)
        endif
!vivek
        if( Ncycle_on .and. abs(totdnmass_lit(i)+ngrsumpap(i)+ngrsumcom(i)-new_totdnmass_lit(i)).gt.tolrnce1 )then
           write(6,*)'at grid cell = ',i
           write(6,*)'total litter nitrogen does not balance after luc'
           write(6,*)'totdnmass_lit(i) = ',totdnmass_lit(i)
           write(6,*)'ngrsumpap(i)     = ',ngrsumpap(i)
           write(6,*)'ngrsumcom(i)     = ',ngrsumcom(i)
           write(6,*)'totdnmass_lit(i) + ngrsumpap(i) + ngrsumcom(i) = ', &
                      totdnmass_lit(i) + ngrsumpap(i) + ngrsumcom(i)
           write(6,*)'new_totdnmass_lit(i) = ',new_totdnmass_lit(i)
           call xit('luc',-14)
        endif
!>
!>for conservation totcmass(i) must be equal to new_totcmass(i) plus combustion carbon losses
!>
        if( abs(totcmass(i)-new_totcmass(i)-cgrsumcom(i)).gt.tolrnce1)then
           write(6,*)'at grid cell = ',i
           write(6,*)'total carbon does not balance after luc'
           write(6,*)'totcmass(i) = ',totcmass(i)
           write(6,*)'new_totcmass(i) = ',new_totcmass(i)
           write(6,*)'cgrsumcom(i) = ',cgrsumcom(i)
           call xit('luc',-15)
        endif
        if( Ncycle_on .and. abs(totnmass(i)-new_totnmass(i)).gt.tolrnce1)then
           write(6,*)'at grid cell = ',i
           write(6,*)'total nitrogen does not balance after luc'
           write(6,*)'totnmass(i) = ',totnmass(i)
           write(6,*)'new_totnmass(i) = ',new_totnmass(i)
           write(6,*)'ngrsumcom(i)= ',ngrsumcom(i)
           call xit('luc',-16)
        endif
!>
!>update grid averaged vegetation biomass, and litter and soil c densities
!>
      do 750 j = 1, icc
          vgbiomas(i)=vgbiomas(i)+fcancmx(i,j)*(gleafmas(i,j)+ &
                      bleafmas(i,j)+stemmass(i,j)+rootmass(i,j))
          gavgltms(i)=gavgltms(i)+fcancmx(i,j)*litrmass(i,j)
          gavgscms(i)=gavgscms(i)+fcancmx(i,j)*soilcmas(i,j)
750   continue

        gavgltms(i)=gavgltms(i)+( barefrac(i)*litrmass(i,iccp1) )
        gavgscms(i)=gavgscms(i)+( barefrac(i)*soilcmas(i,iccp1) )
!>
!>just like total amount of carbon must balance, the grid averagred densities must also balance
!>
       if( abs(pvgbioms(i)+pgavltms(i)+pgavscms(i)- &
              vgbiomas(i)-gavgltms(i)-gavgscms(i)- &
              cgrdencom(i)).gt.tolrance ) then
           write(6,*)'iday = ',iday
           write(6,*)'at grid cell = ',i
           write(6,*)'pbarefra(i) = ',pbarefra(i)
           write(6,*)'barefrac(i) = ',barefrac(i)
           write(6,*)'pfcancmx(i,j) = ',(pfcancmx(i,j),j=1,icc)
           write(6,*)'nfcancmx(i,j) = ',(nfcancmx(i,j),j=1,icc)
           write(6,*)'total carbon density does not balance after luc'
           write(6,*)'pvgbioms(i) = ',pvgbioms(i)
           write(6,*)'pgavltms(i) = ',pgavltms(i)
           write(6,*)'pgavscms(i) = ',pgavscms(i)
           write(6,*)'vgbiomas(i) = ',vgbiomas(i)
           write(6,*)'gavgltms(i) = ',gavgltms(i)
           write(6,*)'gavgscms(i) = ',gavgscms(i)
           write(6,*)'cgrdencom(i) = ',cgrdencom(i)
           write(6,*)'pvgbioms + pgavltms + pgavscms = ', &
                   (pvgbioms(i)+pgavltms(i)+pgavscms(i))
           write(6,*)'vgbiomas + gavgltms + gavgscms + cgrdencom = ', &
         (vgbiomas(i)+gavgltms(i)+gavgscms(i)+ cgrdencom(i))
         write(6,*)'diff = ',abs((pvgbioms(i)+pgavltms(i)+pgavscms(i)) &
          -(vgbiomas(i)+gavgltms(i)+gavgscms(i)+ cgrdencom(i)))
           write(6,*)'tolrance = ',tolrance
           call xit('luc',-17)
       endif

      do 800 j = 1, icc
          if((.not. leapnow .and.iday.eq.365) .or. &
             (leapnow.and.iday.eq.366)) then
            pfcancmx(i,j)=nfcancmx(i,j)
          endif
800   continue

       endif  ! loop to check if any luc took place.
255   continue

      return

end subroutine luc
!>@}
!=======================================================================
!>\ingroup landuse_change_adjust_luc_fracs
!>@{
!> Adjusts the amount of each pft to ensure that the fraction of
!> gridcell bare ground is >0.
!> @author Joe Melton
subroutine adjust_luc_fracs(i,onetile_perPFT,nfcancmxrow, &
                          bare_ground_frac, PFTCompetition)

use ctem_params,        only : nlat,nmos,icc,seed

implicit none

! arguments:
integer, intent(in) :: i
real, dimension(nlat,nmos,icc), intent(inout) :: nfcancmxrow
real, intent(in) :: bare_ground_frac
logical, intent(in) :: onetile_perPFT
logical, intent(in) :: PFTCompetition

real, dimension(nlat,nmos,icc) :: outnfcrow

! local variables:
integer :: m, j
real, dimension(icc) :: frac_abv_min_val
real :: needed_bare,reduce_per_pft,tot
real :: min_val

!-------------------------
tot = 0.0

if (PFTCompetition) then
    min_val = seed
else
    min_val = 0.
end if

!> find the amount of needed space in the other pfts
!> need a minimum bare area of min_val.
needed_bare=(-bare_ground_frac) + min_val

!> get the proportionate amounts of each pft above the min_val lower limit
do j = 1,icc
  if (onetile_perPFT) then
    m = j
  else
    m = 1
  end if

  frac_abv_min_val(j)=max(0.0,nfcancmxrow(i,m,j)-min_val)
  tot = tot + frac_abv_min_val(j)

enddo

!> add in the bare ground min fraction of min_val.
  tot = tot + min_val

!> now reduce the pfts proportional to their fractional area to make
!> the bare ground fraction be the min_val amount and no other pft be less than min_val
do j = 1,icc
  if (onetile_perPFT) then
    m = j
  else
    m = 1
  end if
  outnfcrow(i,m,j)=max(min_val,nfcancmxrow(i,m,j) - needed_bare * &
                       frac_abv_min_val(j) / tot)
  nfcancmxrow(i,m,j) = outnfcrow(i,m,j)
enddo

end subroutine adjust_luc_fracs
!>@}
!=======================================================================
!>\ingroup landuse_change_adjust_fracs_comp
!>@{
!> Used when PFTCompetition = true. It adjusts the amount of each pft
!> to allow expansion of cropland.
!> @author Joe Melton

subroutine adjust_fracs_comp(il1,il2,nilg,iday,pfcancmx,yesfrac,delfrac,outdelfrac)

use ctem_params,        only : icc,crop,zero,seed

implicit none

! arguments:
integer, intent(in) :: il1
integer, intent(in) :: il2
integer, intent(in) :: nilg
integer, intent(in) :: iday
real, dimension(nilg,icc), intent(in) :: pfcancmx
real, dimension(nilg,icc), intent(in) :: yesfrac
real, dimension(nilg,icc), intent(in) :: delfrac

real, dimension(nilg,icc), intent(out) :: outdelfrac

! local variables:
integer :: i, j
real, dimension(nilg) :: chgcrop, cropfrac
real, dimension(nilg,icc) :: adjus_fracs,fmx,fmy
real, dimension(nilg) :: barefrac
real, dimension(nilg,1,icc) :: tmpfcancmx

real, parameter :: smallnumber = 1.0e-12

!>-------------------------

!> Some initializations
chgcrop = 0.
cropfrac = 0.
adjus_fracs = 0.
outdelfrac = 0.
barefrac=1.0

!> Find how much the crop area changes this timestep. We only care about the total
!> change, not the per crop PFT change.
do i = il1, il2
  do j = 1, icc
     if (crop(j)) then
          fmx(i,j)=pfcancmx(i,j)+(real(iday)*delfrac(i,j)) !  current day
          fmy(i,j)=pfcancmx(i,j)+(real(iday-1)*delfrac(i,j)) ! previous day
          chgcrop(i) = chgcrop(i) + (fmx(i,j) - fmy(i,j))
          cropfrac(i) = cropfrac(i) + fmx(i,j)
     else
        !> add the seed fracs to the cropfrac for use below since we can't take
        !> area from a pft that only has a seed fraction.
        if (yesfrac(i,j) .eq. seed) then
          cropfrac(i) = cropfrac(i) + seed
        end if

     end if
  end do
end do
!>
!> If the crop area changed we have to reduce the other PFT proportional to their
!> area (if we gained crop area). We don't presently assume anything like grasslands
!> are converted first. We assume that on the scale of our gridcells, area
!> is simply converted proportional to the total.
do i = il1, il2

  if (chgcrop(i) .gt. smallnumber) then

    !> Adjust the non-crop PFT fractions to find their proportional fraction that does not include crops.
    do j = 1, icc
     if (.not. crop(j) .and. yesfrac(i,j) .gt. seed) then

       adjus_fracs(i,j) = yesfrac(i,j) / (1. - cropfrac(i))
       outdelfrac(i,j) = chgcrop(i) * adjus_fracs(i,j)

     end if

     if (.not. crop(j)) then
       barefrac(i) = barefrac(i) - (yesfrac(i,j) + outdelfrac(i,j))
       tmpfcancmx(i,1,j) = yesfrac(i,j) + outdelfrac(i,j)
     else  ! crops
       barefrac(i) = barefrac(i) - fmx(i,j)
       tmpfcancmx(i,1,j) = fmx(i,j)
     end if
    end do

    if (barefrac(i) .lt. 0.0) then
       !> tmpfcancmx has a nilg,1,icc dimension as adjust_luc_fracs expects
       !> a 'row' structure of the array.
       call adjust_luc_fracs(i,.false.,tmpfcancmx,barefrac(i),.true.)
       do j = 1, icc
          outdelfrac(i,j) = tmpfcancmx(i,1,j) - yesfrac(i,j)
       end do
    end if

  end if

end do

end subroutine adjust_fracs_comp
!>@}

!>\namespace landuse_change
!>Central module for all land use change operations
!!
!!The land use change (LUC) module of CTEM is based on (Arora and Boer, 2010) \cite Arora2010-416 and briefly
!! described here. When the area of crop PFTs changes, CTEM generates LUC emissions.
!! In the simulation where fractional coverage of PFTs is specified, the changes in
!! fractional coverage of crop PFTs are made consistent with changes in the
!! fractional coverage of natural non-crop PFTs. That is, an increase or decrease
!! in the area of crop PFTs is associated with a corresponding decrease or increase
!! in the area of non-crop PFTs. This approach is taken by \cite Wang2006-he, which
!! allows one to reconstruct historical land cover given a spatial data set of
!!changes in crop area over the historical period and an estimate of potential
!! natural land cover for the pre-industrial period (as described in Sect.
!!\ref{methods}). When competition between PFTs for space is allowed, only the
!! fractional coverage of crop PFTs is specified. Similar to a simulation with
!!prescribed PFT fractions, when the area of crop PFTs increases, the fractional
!! coverage of non-crop PFTs is decreased in proportion to their existing coverage
!! \cite Wang2006-he. Alternatively, and in contrast to the simulation with prescribed
!! PFT fractions, when the area of crop PFTs decreases then the generated bare
!!fraction is available for recolonization by non-crop PFTs.
!!
!!A decrease in the area of natural non-crop PFTs, associated with an increase in
!! area of crop PFTs, results in deforested biomass (while the term
!!\f$\textit{deforested}\f$ implies clearing of forests, the same processes can
!! occur in grasslands as well and is meant here to imply removal of the biomass).
!! The deforested biomass is divided into three components: (i) the component that
!! is combusted or used for fuel wood immediately after natural vegetated is
!!deforested and which contributes to atmospheric \f$CO_2\f$, (ii) the component
!! left as slash or used for pulp and paper products and (iii) the component that
!!is used for long-lasting wood products. The fractions allocated to these three
!! components depend on whether the PFTs are woody or herbaceous and on their
!! aboveground vegetation biomass density (see Table 1 of \cite Arora2010-416).
!!To account for the timescales involved, the fraction allocated to slash or pulp
!! and paper products is transferred to the model's litter pool and the fraction
!! allocated to long-lasting wood products is allocated to the model's soil carbon
!! pool. Land use change associated with a decrease in the area of natural
!! vegetation thus redistributes carbon from living vegetation to dead litter
!! and soil carbon pools and emits \f$CO_2\f$ to the atmosphere through direct
!! burning of the deforested biomass. The net result is positive LUC carbon
!!emissions from land to the atmosphere.
!!
!!When croplands are abandoned, the area of natural PFTs increases. In simulations
!! with prescribed fractional coverage of PFTs this results in a decreased carbon
!! density for all model pools as the same amount of carbon is spread over a larger
!! fraction of the grid cell. This reduced density implies that natural vegetation
!!is able to take up carbon as it comes into equilibrium with the driving climate
!! and atmospheric \f$CO_2\f$ concentration. This creates the carbon sink associated
!! with abandonment of croplands as natural vegetation grows in its place. In
!! simulations with competition between PFTs, the abandoned land is treated as
!! bare ground, which is subsequently available for recolonization, as mentioned
!! above. As natural vegetation expands into bare ground it takes up carbon, again
!! creating the carbon sink associated with abandonment of croplands. The net
!! result is negative LUC carbon emissions as carbon is taken from atmosphere to
!! grow vegetation over the area that was previously a cropland.
!!

!>\file
end module
