function check_run(rundir,column,month0)
% check_run(rundir,column,month0): compare total melt with reference_melt.csv
%   check_run('matlab/run1r',2)        MATLAB coupling
%   check_run('mpi/run_test',3)        MPI coupling, started from month 0
%   check_run('mpi/run_split60',4,60)  MPI coupling with earlier splitting, started from month 60
if nargin<3, month0=0; end
W=fileparts(mfilename('fullpath')); r=readmatrix([W '/reference_melt.csv']);
f=dir([W '/' rundir '/out/melt_*.mat']); m=[];
for i=1:numel(f), a=load([f(i).folder '/' f(i).name]); m(i)=sum(a.melt(:))*4e6*917/1e12; end
if isempty(f)
  f=dir([W '/' rundir '/shi.*.data']);
  for i=1:numel(f), g=fopen([f(i).folder '/' f(i).name],'r','b'); a=fread(g,240*42,'real*4'); fclose(g); m(i)=-sum(a)*31556926*4e6/1e12; end
end
assert(~isempty(m),'no melt files in %s',rundir); fprintf('month  this run  reference (Gt/yr)  difference\n');
for i=1:min(numel(m),180-month0), q=r(month0+i,column); fprintf('%5i %9.4f %9.4f %9.3f %%\n',month0+i,m(i),q,100*(m(i)/q-1)); end
end
