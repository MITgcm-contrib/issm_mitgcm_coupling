# issm_mitgcm_coupling
git clone git@github.com:MITgcm-contrib/issm_mitgcm_coupling

# coupling routines in ISSM (https://github.com/ISSMteam/ISSM):
- src/c/modules/OceanExchangeDatax/OceanExchangeDatax.cpp
- src/c/cores/transient_core.cpp

# Contents
- [docs/coupling_rules.txt](docs/coupling_rules.txt): how the two models exchange through MPI ([sketch](docs/coupling_rules.jpg))
- [docs/issm_on_mac_silicon.txt](docs/issm_on_mac_silicon.txt): installing ISSM with ocean coupling on a Mac
- [misomip1/README.md](misomip1/README.md): MISOMIP1 IceOcean1r runs, coupled through MATLAB and through MPI (December 2026)
- [coupled_experiment/](coupled_experiment/README.md): first coupled experiment, 2023; its MPI part is out of date
- [mitgcm_uncoupled/](mitgcm_uncoupled/README.md): ocean-only set-up used by the first coupled experiment
