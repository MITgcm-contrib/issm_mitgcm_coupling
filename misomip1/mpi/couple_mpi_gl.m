function md=couple_mpi_gl(startfile,nmonths,rundir)
% ISSM and MITgcm coupled through MPI, with a moving grounding line. The ocean keeps a 0.5 m water layer under
% grounded ice and gets the true ISSM ice mass everywhere, so cells open and close by themselves.
W=fileparts(mfilename('fullpath')); R=[W '/' rundir]; if exist(R,'dir'), error('%s exists',R); end
mkdir(R); g=getenv('INPUTGL'); if isempty(g), g='input_gl'; end, copyfile([W '/' g '/*'],R); b=getenv('CPLBUILD'); if isempty(b), b='build3_cpl'; end, copyfile([W '/' b '/mitgcmuv'],R);
c=load(startfile); md=c.md; Nx=240; Ny=42; Nz=37; rhoc=1028;
[xx,yy]=ndgrid(1000+320e3+(0:Nx-1)*2e3, 1000-2e3+(0:Ny-1)*2e3);
bathy=zeros(Nx,Ny); bathy(:,2:Ny-1)=double(single(max(ncread([W '/../data/isomip+_STD_expt1_geom.nc'],'Z_base'),-720)));
% same interpolation and ice mask as OceanExchangeDatax.cpp
I=@(v,d) reshape(InterpFromMeshToMesh2d(md.mesh.elements,md.mesh.x,md.mesh.y,v,xx(:),yy(:),'default',d),Nx,Ny);
mass=md.materials.rho_ice*I(md.geometry.thickness,0); mass(I(md.mask.ice_levelset,1)>0)=0;
bathy(1,:)=0;                                        % wall upstream, else the layer connects to the open boundary
sea=bathy<-1; wet=sum(c.hF,3)>0; film=sea&~wet;
draft=bathy; draft(sea)=max(-mass(sea)/rhoc,bathy(sea)+0.5);
fprintf('open or floating cells %i, thin-layer cells %i\n',nnz(wet),nnz(film));
wb('bathymetry.bin',bathy); wb('icetopo.bin',draft); wb('mass.bin',mass);
T=c.T; S=c.S;
% every ocean column gets the values of the nearest wet column, extended up and down
[iw,jw]=find(wet); E=c.E; E(film)=0;
for i=1:Nx, for j=1:Ny, if sea(i,j)
  if wet(i,j), a=i; b=j; else, [~,n]=min((iw-i).^2+(jw-j).^2); a=iw(n); b=jw(n); end
  w=find(c.hF(a,b,:)>0); t=c.T(a,b,:); q=c.S(a,b,:);
  t(1:w(1))=t(w(1)); q(1:w(1))=q(w(1)); t(w(end):end)=t(w(end)); q(w(end):end)=q(w(end)); T(i,j,:)=t; S(i,j,:)=q;
end, end, end
wb('Theta.bin',T); wb('Salt.bin',S); wb('Uvel.bin',c.U); wb('Vvel.bin',c.V); wb('Etan.bin',E);
k=(0:Nz-1)/(Nz-2); wb('OBs.bin',repmat(33.8+0.9*k,Ny,1)); wb('OBt.bin',repmat(-1.9+2.9*k,Ny,1));
s=fileread([R '/data']); s=strrep(s,'NSTEPS',int2str(round(nmonths*md.constants.yts/12/300)+1)); fid=fopen([R '/data'],'w'); fwrite(fid,s); fclose(fid);
ts=1/12; t0=c.m*ts;
md.transient.isoceancoupling=1; md.transient.isgroundingline=1;
md.transient.requested_outputs={'default','IceVolume','IceVolumeAboveFloatation','GroundedArea','FloatingArea'};
md.timestepping.start_time=t0; md.timestepping.final_time=t0+nmonths*ts-1e-9;   % 0.03 s short: rounding must not add a month
md.timestepping.time_step=ts; md.timestepping.coupling_time=ts;
md.cluster.np=4; md.cluster.npocean=4; md.cluster.executionpath=R; md.miscellaneous.name='MISOMIP';
md.results=struct(); here=cd(R); md=solveiceocean(md,'Transient'); cd(here);
save([R '/coupled_md.mat'],'md','-v7.3');
  function wb(f,a), g=fopen([R '/' f],'w','b'); fwrite(g,a,'real*8'); fclose(g); end
end
