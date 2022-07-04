# Historical overview of the Canadian Terrestrial Ecosystem Model (CTEM) {#overviewCTEM}

Version 1 of the CTEM is the terrestrial carbon cycle component of the second generation Canadian Earth System Model (CanESM2) (Arora et al., 2011)\cite Arora2011-79f where it was coupled to version 2.7 of the Canadian Land Surface Scheme (CLASS). CTEM v. 2.0 (Melton and Arora, 2016) \cite Melton2016-zx has been coupled to CLASS v. 3.6 (Verseghy, 2012) \cite Verseghy2012-c0e. Together CLASS and CTEM form the CLASSIC model which is capable of being run online in the CanESM family of models or offline, driven by observation-based meteorological forcings. CLASSIC models terrestrial ecosystem processes by tracking the flow of carbon, and optionally nitrogen, through three living vegetation components (leaves, stem and roots) and two dead carbon pools (litter and soil).

<!-- \f[
\begin{table}[]
\caption{CTEM and peatland PFTs and their mapping to the CLASS PFTs}
\label{my-label}
\begin{array}{|l|l|l|l|l|l|}
\hline
\multicolumn{1}{|c|}{CLASS PFTs} & \multicolumn{3}{c|}{CTEM PFTs}                    & \multicolumn{2}{c|}{Peatland PFTs}  \\ \hline
Needleleaf tree                  & Evergreen & Deciduous      &                      &                  &                  \\ \hline
Broadleaf tree                   & Evergreen & Cold Deciduous & Drought/Dry Decidous & Evergreen Shrubs & Deciduous Shrubs \\ \hline
Crop                             & C$_3$     & C$_4$          &                      &                  &                  \\ \hline
Grass                            & C$_3$     & C$_4$          &                      & Sedges           &                  \\ \hline
\end{array}
\end{table}
\f] -->

The amount of carbon and nitrogen in these five carbon pools is simulated prognostically (see below). In the CLASSIC framework, CLASS uses structural vegetation attributes (including LAI, vegetation height, canopy mass and rooting depth) simulated by CTEM, and CTEM uses soil moisture, soil temperature and net radiation calculated by CLASS. Combined, CLASS and CTEM simulate the atmosphere--land fluxes of energy, water,  \f$CO_2\f$, nitrogen, and \f$CH_4\f$.

Version 1.0 of CTEM is described in a collection of papers detailing parametrization of photosynthesis, autotrophic and heterotrophic respiration (Arora, 2003) \cite Arora2003-3b7; phenology, carbon allocation, biomass turnover and conversion of biomass to structural attributes (Arora and Boer, 2005) \cite Arora2005-6b1; dynamic root distribution (Arora and Boer, 2003) \cite Arora2003838; and disturbance (fire) (Arora and Boer, 2005) \cite Arora20052ac. These processes are modelled over prescribed fractional coverage of (at the time, typically) nine PFTs (Wang et al., 2006) \cite Wang2006-he and determine the structural vegetation dynamics including vegetation biomass, LAI, vegetation height, fraction of roots in each of the three soil layers, leaf onset and offset times and primary \f$CO_2\f$ fluxes of gross primary productivity (GPP) and NPP.

CTEM v. 2.0 is described in Melton and Arora, 2016 \cite Melton2016-zx. CTEM v. 2.0 can be run in two different modes, either (i) using specified fractional coverage of its PFTs, or (ii) allowing the fractional coverage of its non-crop PFTs to be dynamically determined based on competition between PFTs. The parametrization for simulating competition between PFTs is found in @ref competition_mod.f90 and described in Arora and Boer (2006a,b), \cite Arora2006-ax \cite Arora2006-pp,  Melton and Arora, 2016 \cite Melton2016-zx, and Shrestha et al. (2016) \cite Shrestha2016-do. The fire parametrization has also been refined in the new model version as described in @ref disturb.f90 and Melton and Arora, 2016 \cite Melton2016-zx.