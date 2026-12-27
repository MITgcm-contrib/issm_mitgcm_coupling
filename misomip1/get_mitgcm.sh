#!/bin/sh
# Get the two MITgcm versions used here
cd "$(dirname "$0")" || exit 1
[ -d matlab/MITgcm66o ] || git clone --depth 1 --branch checkpoint66o https://github.com/MITgcm/MITgcm.git matlab/MITgcm66o
# Dan Goldberg's branch branch_horiz_remeshing2, May 2024
[ -d mpi/MITgcm_dan ] || { git clone https://github.com/dngoldberg/MITgcm.git mpi/MITgcm_dan && git -C mpi/MITgcm_dan checkout 6c4873e71; }
