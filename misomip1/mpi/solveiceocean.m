function md=solveiceocean(md,solutionstring,varargin)
%SOLVEICEOCEAN - run ISSM and MITgcm together with MPI (test-local version)
%
%   Replaces src/m/solve/solveiceocean.m, which stopped working in June 2026
%   when marshall() began to require a file name. Writes the ISSM input files
%   straight into the shared run directory and launches both models there.
if ~strcmpi(solutionstring,'Transient') && ~strcmpi(solutionstring,'TransientSolution')
	error('ice/ocean coupling only supports transient solutions');
end
md.private.solution='TransientSolution';
md.private.runtimename=md.miscellaneous.name;
ismodelselfconsistent(md);
rundir=md.cluster.executionpath;
name=md.miscellaneous.name;
marshall(md,[rundir '/' name '.bin']);
ToolkitsFile(md.toolkits,[rundir '/' name '.toolkits']);
BuildQueueScriptIceOcean(md.cluster,md,[rundir '/' name '.queue']);
status=system(['cd "' rundir '" && /bin/sh ' name '.queue > coupled.log 2>&1']);
if status~=0, error('coupled run failed with status %i, see %s/coupled.log',status,rundir); end
md=loadresultsfromdisk(md,[rundir '/' name '.outbin']);
