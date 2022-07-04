# Overview of CLASSIC {#overviewCLASSIC}

## Model versions

CLASSIC version 1.0 was released on October 31st, 2019 [Zenodo repository](https://zenodo.org/record/3522407#.YrZOB3ZKiUk) and described in two papers: Melton et al. 2020 \cite Melton2020-ss and Seiler et al. 2021 \cite Seiler2021-wq. From Melton et al.: 

> We  have  transitioned  CLASS-CTEM  from  an  internally developed model to an open-source community model, which we call the Canadian Land Surface Scheme including Biogeochemical  Cycles  (CLASSIC)  v.1.0.   CLASSIC  contains  many  technical  features  specifically  designed  to  encourage community use including software containerization for serial and parallel simulations, extensive benchmarking software and data (Automated Model Benchmarking; AMBER), self-documenting code, community standard formats for model inputs and outputs, amongst others. Here, we evaluate and benchmark CLASSIC against 31 FLUXNET sites where  the  model  has  been  tailored  to  the  site-level  condi- tions and driven with observed meteorology. Future versions of CLASSIC will be developed using AMBER and these initial benchmark results to evaluate model performance over time. CLASSIC remains under active development and the code, site-level benchmarking data, software container, and AMBER are freely available for community use.


CLASSIC version 1.5 (released DATE) introduced:
 * Non-structural carbohydrates (Asaadi et al., 2018 \cite Asaadi2018-xj)
 * An interactive nitrogen cycle (Asaadi and Arora, 2021 \cite Asaadi2021-yn)
 * An improved representation of biological nitrogen fixation (Kou-Giesbrecht and Arora, 2022 \cite Kou-Giesbrecht2022-wm)
 * Shrubs as a plant functional type (Meyer et al., 2021 \cite Meyer2021-xi)
 * Changed soil moisture interpolation scheme to Lagrange 1st order interpolation (Mackay et al. 2022) CITATION
 * Boreal peatland module fully integrated and operational (Wu et al. 2016 \cite Wu2016-zt)
 * Multilayer soil carbon scheme including turbation. Heterotrophic respiration routines rewrote to accommodate. 
 * Diffuse shortwave radiation as an additional model meteorological forcing
   * Can be used with two-leaf (shaded/sunlit) photosynthesis scheme
   * Can be used with four-band albedo scheme (In development - not recommended to use).
   * Added in read of four-band albedo lookup table
   * Added in read-in and use of black carbon deposition fluxes
 *  Benchmarking suite structure changed.
   * Now included in the repo are each site information file (`*.yaml`) and the CDL-format version of the model initial conditions file (`*_init.cdl`). There are also helper scripts to convert from the `*.cdl` format to `*.nc` and back (including nicer formatting than default from `ncdump`).
   * Number of sites greatly expanded.

Other code changes are listed in the [release notes](https://gitlab.com/cccma/classic/-/releases).


# Plant Functional Types (PFTs) in CLASSIC {#PFTsCLASSIC}

The original PFT scheme of CLASSIC is as follows (parameters for this configuration are found in the configurationFiles/template_run_parameters.txt file):

| CLASS PFTs | CTEM PFTs --- | ---| ---|
|:---------------:|:---------:|----------------|------------|
| Needleleaf tree (NdlTr) | Evergreen ('NdlEvgTr') | Deciduous ('NdlDcdTr') |  |
| Broadleaf tree (BdlTr) | Evergreen ('BdlEvgTr') | Cold Deciduous ('BdlDCoTr') | Drought/Dry Decidous ('BdlDDrTr') |
| Crop (Crops) | \f$C_3\f$ ('CropC3  ') | \f$C_4\f$ ('CropC4  ')|  |
| Grass (Grass) | \f$C_3\f$ ('GrassC3 ') | \f$C_4\f$ ('GrassC4 ')|  |

Shrubs have been implemented as a fifth CLASS PFT allowing for the model physics to distinguish shrubs from trees. Parameters for this configuration are found in the configurationFiles/template_run_parameters_shrubs.txt file):

| CLASS PFTs | CTEM PFTs --- | ---| ---|
|:---------------:|:---------:|----------------|------------|
| Needleleaf tree (NdlTr) | Evergreen ('NdlEvgTr') | Deciduous ('NdlDcdTr') |  |
| Broadleaf tree (BdlTr) | Evergreen ('BdlEvgTr') | Cold Deciduous ('BdlDCoTr') | Drought/Dry Decidous ('BdlDDrTr') |
| Crop (Crops) | \f$C_3\f$ ('CropC3  ') | \f$C_4\f$ ('CropC4  ')|  |
| Grass (Grass) | \f$C_3\f$ ('GrassC3 ') | \f$C_4\f$ ('GrassC4 ')| Sedges ('Sedge   ')  |
| Broadleaf shrub (BdlSh) | Evergreen Shrubs ('BdlEvgSh') | Deciduous Shrubs ('BdlDCoSh')|  |

The model is not limited to these PFTs provided PFT-specific parameters can be determined. As well it is important to thoughtfully integrate new PFTs. Within the model code there are checks for unknown PFTs based upon the short names of the known PFTs in the tables above.

# Rate change equations for carbon pools {#CTEMRateChgEqns}


From the gross canopy photosynthesis rate (\f$G_{\text{canopy}}\f$, @ref PHTSYN3.f), maintenance and growth respirations (\f$R_\mathrm{m}\f$ and \f$R_\mathrm{g}\f$, @ref mainres.f), and
heterotrophic respiration components (\f$R_{\text{h,H}}\f$ and \f$R_{\text{h,D}}\f$, @ref hetres_mod.f90), it is possible to estimate the change in carbon amount of the model's five pools.

When the daily NPP (\f$ G_{canopy} - R_\mathrm{m} - R_\mathrm{g}\f$) is positive, carbon is allocated to the plant's live carbon pools and the rate of change is given by

  \f[
  \frac{\mathrm{d}C_i}{\mathrm{d}t} = a_{fi} \left(G_{canopy}-R_\mathrm{m}-R_\mathrm{g} \right) - D_i - H_i - M_i \\ \quad i = {L, S, R} \qquad (Eqn 1)
   \f]
   <!-- {#rate_change_eqns_live_pools} -->

where \f$a_{fi}\f$ is the corresponding allocation fractions for each pool (stem, root and leaves) and \f$D_i\f$ is the litter produced from these components as explained in @ref phenolgy.f90. \f$H_i\f$ is the loss associated with fire that releases \f$CO_2\f$ and other trace gases to the atmosphere and \f$M_i\f$ is the mortality associated with fire that contributes to the litter pool as explained in @ref disturb.f90.

If the daily NPP is negative (\f$G_{canopy} < R_\mathrm{m}\f$, \f$R_\mathrm{g} = 0\f$), the rate of change is given by

\f[
 \frac{\mathrm{d}C_i}{\mathrm{d}t} = a_{fi}G_{canopy} - R_{m,i}  - D_i  - H_i - M_i, \\ \quad i = {L, S, R} \qquad (Eqn 2)
 \f]
<!-- \label{rate_change_eqns_live_pools2} -->

Negative NPP causes the plant to lose carbon from its live carbon pools due to respiratory costs in addition to the losses due to litter production (\f$D_i\f$) and disturbance (\f$H_i\f$, \f$M_i\f$).

The rate change equations for the litter and soil carbon pools are given by
\f{eqnarray*}{
\frac{\mathrm{d}C_\mathrm{D}}{\mathrm{d}t} &=& D_\mathrm{L} + D_\mathrm{S} +
D_\mathrm{R} + M_\mathrm{L} + M_\mathrm{R} + M_\mathrm{S} - H_\mathrm{D} -C_{\mathrm{D} \rightarrow \mathrm{H}} - R_{h,D} \\
\frac{\mathrm{d}C_\mathrm{H}}{\mathrm{d}t} &=& C_{\mathrm{D} \rightarrow
\mathrm{H}} - R_{h,H}
\qquad (Eqn 3)
\f}
<!-- \label{rate_change_eqns_dead_pools}, -->

where \f$C_{\mathrm{D} \rightarrow \mathrm{H}}\f$ represents the transfer of
humified litter to the soil carbon pool and \f$H_\mathrm{D}\f$
is loss associated with burning of litter associated with fire that releases
\f$CO_2\f$ and other trace gases to the atmosphere.
