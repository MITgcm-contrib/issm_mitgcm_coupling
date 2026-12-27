#!/bin/sh
# Build the ocean executable build_fast/mitgcmuv used by couple.m
cd "$(dirname "$0")" || exit 1; rm -rf build_fast; mkdir build_fast; cd build_fast || exit 1
../MITgcm66o/tools/genmake2 -mpi -mo "../code_fast ../code" -rd ../MITgcm66o -of "${OPTFILE:-../../darwin_arm64_gfortran}" || exit 1
# current C compilers reject some of the older C files without these flags
sed 's/^CFLAGS = \(.*\)$/CFLAGS = \1 -std=gnu89 -Wno-implicit-function-declaration -Wno-implicit-int -Wno-return-type/' Makefile > Makefile.new && mv Makefile.new Makefile
make depend && make -j6 && ls -l mitgcmuv
