#!/bin/zsh
# run_gl.sh start_month nmonths run_dir minutes: coupled run with a moving grounding line, stopped after the time limit
cd $(dirname $0); W=$PWD; : ${ISSM_DIR:?set ISSM_DIR first}; source $ISSM_DIR/etc/environment.sh
F=../matlab/run1r/out/month_$(printf %04d $1).mat; [ $1 = 0 ] && F=start_0000.mat
"${MATLAB:-matlab}" -batch "addpath('$W','$ISSM_DIR/bin','$ISSM_DIR/lib'); couple_mpi_gl('$F',$2,'$3');" > $3.log 2>&1 & p=$!
(sleep $(($4*60)); pkill -P $p; kill $p 2>/dev/null; for q in $(pgrep -x mitgcmuv issm.exe mpiexec mpiexec.hydra); do lsof -a -p $q -d cwd -Fn | grep -q "/$3\$" && kill $q; done; echo "time limit" >> $3.log) & w=$!
wait $p; echo "$3 exit $?"; pkill -P $w; kill $w 2>/dev/null; tail -5 $3.log
