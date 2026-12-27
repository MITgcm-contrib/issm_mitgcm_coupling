function md=init_ice(W)
% ISSM model started from the submitted IceOcean1r ice sheet (month 1).
% SSA, power-law (Weertman) sliding, 1 km mesh.
here=pwd; cd([W '/ice']);
md=bamg(model,'domain','./Domain.exp','hmax',1000,'splitcorners',1);
md.miscellaneous.name='MISOMIP';
md=setmask(md,'',''); md=parameterize(md,'./Mismip.par');
md=setflowequation(md,'SSA','all');
s=load([W '/../data/submitted_t0.mat']); x=s.x(:); y=s.y(:); k=x<640e3; x=x(k);
f=@(n) togrid(y,x,s.(n)(:,k),md.mesh.y,md.mesh.x);
H=max(f('iceThickness'),1); di=md.materials.rho_ice/md.materials.rho_water; bed=md.geometry.bed;
md.geometry.thickness=H; md.geometry.base=max(bed,-di*H); md.geometry.surface=md.geometry.base+H;
md.mask.ocean_levelset=H+bed/di;
yts=md.constants.yts;
md.initialization.vx=f('uMean')*yts; md.initialization.vy=f('vMean')*yts; md.initialization.vz=zeros(size(H));
md.initialization.vel=hypot(md.initialization.vx,md.initialization.vy);
md.initialization.pressure=md.constants.g*md.materials.rho_ice*H;
n=zeros(md.mesh.numberofvertices,1);
md.basalforcings=basalforcings(); md.basalforcings.groundedice_melting_rate=n;
md.basalforcings.floatingice_melting_rate=n; md.basalforcings.geothermalflux=n;
md.transient.isstressbalance=1; md.transient.ismasstransport=1; md.transient.isgroundingline=1; md.transient.isthermal=0;
md.groundingline.migration='SubelementMigration';
md.groundingline.friction_interpolation='SubelementFriction1';
md.groundingline.melt_interpolation='SubelementMelt1';
md.stressbalance.restol=1; md.stressbalance.reltol=0.001; md.stressbalance.abstol=NaN; md.stressbalance.maxiter=10;
md.transient.requested_outputs={'default','IceVolume','IceVolumeAboveFloatation','GroundedArea','FloatingArea','BasalforcingsFloatingiceMeltingRate'};
md.verbose=verbose('solution',false,'module',false,'convergence',false);
if ~exist('exec','dir'), mkdir('exec'); end
md.cluster=generic('name',oshostname(),'np',8,'executionpath',[W '/ice/exec']);
cd(here);
end
function v=togrid(y,x,a,yi,xi)
a=fillmissing(a,'linear',2,'EndValues','nearest'); % 3 empty cells in the submitted file
assert(~any(isnan(a(:))));
F=griddedInterpolant({y,x},a,'linear','linear'); v=F(yi,xi);
end
