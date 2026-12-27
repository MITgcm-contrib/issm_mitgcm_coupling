# MISOMIP1 IceOcean1r with ISSM and MITgcm

The same ice and ocean models, coupled in two ways, on the first part of the MISOMIP1 warm-forcing experiment
(IceOcean1r, COM configuration). Both versions exchange once a month and have been run for 15 years.

The scripts, code changes and input files are not in this folder yet; this file describes the experiments.

## Common set-up
| | |
|---|---|
| Ice | ISSM, SSA, 1 km mesh, Weertman sliding, moving grounding line, partial melt and friction in elements that the grounding line crosses |
| Ocean | MITgcm, 240 x 42 cells at 2 km, 37 layers of 20 m, 300 s time step, linear equation of state |
| Start | Ice sheet of month 1 of the submitted IceOcean1r run; ocean at -1.9 C, salinity 33.8 at the surface to about 34.5 at depth |
| Forcing | Open boundary with temperature from -1.9 C at the surface to 1.0 C at 720 m, salinity from 33.8 to 34.7 |
| Exchange | Every month (1/12 year) |

## Coupling through MATLAB
Each month, a MATLAB script:

1. gives MITgcm the height of the ISSM ice base, where the ice floats;
2. runs MITgcm for the month with the ice shape held fixed;
3. gives ISSM the melt averaged over that month and runs ISSM for the same month;
4. restarts MITgcm with the new ice shape. Newly opened cells take temperature and salinity from their neighbours.

The ocean is MITgcm checkpoint 66o with a linear free surface. Grounded cells are land. This is the method of the
submitted ISSM-MITgcm run.

## Coupling through MPI
ISSM and MITgcm run at the same time and follow [`docs/coupling_rules.txt`](../docs/coupling_rules.txt). For each month:

1. ISSM steps forward without melt and sends the resulting ice mass (kg/m2) to MITgcm.
2. MITgcm turns the change in ice mass into a constant rate, applies it at every time step together with its own melt,
   and runs the month.
3. MITgcm returns the melt averaged over the month.
4. ISSM goes back to the start of the month and repeats it with that melt.

One difference from the rules: the mismatch between the two ice masses at the start, which comes from rounding the ice to
the ocean grid, is held constant instead of being removed during the first month.

The ocean is Dan Goldberg's MITgcm branch [`branch_horiz_remeshing2`](https://github.com/dngoldberg/MITgcm) (May 2024)
with fixes. It uses a nonlinear free surface and real freshwater fluxes, keeps a layer of water at least 0.5 m thick under
grounded ice so that the grounding line can move, and splits or merges the top layer every 600 s as the ice thins or
thickens.

| | MATLAB | MPI |
|---|---|---|
| ISSM sends | Height of the ice base | Ice mass |
| Ice shape seen by the ocean | Changes once a month | Changes every ocean time step |
| Ocean between exchanges | Restarted | Keeps running |
| Under grounded ice | Land | Thin water layer |

## Results, months 1-179
| Run | Total melt (Gt) |
|---|---|
| Submitted (MATLAB) | 476 |
| MATLAB, rerun | 475 |
| MPI | 447 |

The MPI run melts about 6 % less, and its grounding line retreats less near the end. Tests with fixed ice point to the
way MITgcm splits and merges layers, not to the exchange: some cells near the grounding line are split too late and stay
cut off from warm water. With that corrected, and with layers split earlier (threshold 1.12 instead of 1.28), an MPI run
from year 5 to 15 melts 0.8 % less than MATLAB over those ten years. Part of this is compensation: it melts more at first
and about 6 % less in the last year, which is not explained yet. The run with both changes started from the MATLAB ocean and ice at
year 5, so it is not a full repeat of the 15 years.

Exchanging more often than once a month has not been tested yet in this experiment.

## Credits
- Dimitris Menemenlis and Eric Larour wrote the original MATLAB coupling.
- Dimitris Menemenlis wrote the first draft of the MPI coupling (`cpl_issm.F`, June 2023), with Helene Seroussi on the ISSM side.
- Dan Goldberg wrote the MITgcm branch that the MPI version builds on, including the moving grounding line.
- Chris Hill created this repository (March 21, 2023). Dan Goldberg, Dimitris Menemenlis and Helene Seroussi developed
  the coupled experiment in it (`coupled_experiment/`) in March and June 2023.
- Yoshihiro Nakayama ran the ocean model for the submitted ISSM-MITgcm results that both versions are compared with.
- Helene Seroussi, Mathieu Morlighem, Dan Goldberg, Jean-Michel Campin and Chris Hill generously shared their help, ideas
  and code. In March 2023, Helene, Mathieu, Dan, Jean-Michel and Dimitris met at Dartmouth, with Chris joining online, to
  work on ISSM-MITgcm coupling and wetting and drying. Work continued on later visits.
- Claude (Anthropic), working with Dimitris Menemenlis in December 2026, helped debug the MPI coupling, set up the
  moving grounding line, and run the comparisons.
