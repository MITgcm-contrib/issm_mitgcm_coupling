#!/bin/zsh
# build.sh new_dir "mods dirs": always from an empty folder, so no stale files are reused
cd $(dirname $0); rm -rf $1; mkdir $1; cd $1; ../MITgcm_dan/tools/genmake2 -rootdir ../MITgcm_dan -mpi -mo "$2" -of "${OPTFILE:-../../darwin_arm64_gfortran}" > genmake.log 2>&1 && make depend > depend.log 2>&1 && nice make -j6 > make.log 2>&1; echo "$1 make $?"; grep -B4 "^Error\|^Undefined\|^ld:" make.log | grep -vE "^cat|^mpif77" | head -20; ls -la mitgcmuv
