function couple(nmonths,rundir)
% Monthly MATLAB coupling of ISSM and MITgcm for MISOMIP1 IceOcean1r (warm).
% Port of step RunCoupledMITgcmISSM in reference_runme.m; differences:
%  - ice starts from the submitted month-1 ice sheet instead of a new spin-up
%  - each month is saved, and a rerun continues after the last finished month
W=fileparts(mfilename('fullpath')); R=[W '/' rundir]; G=[W '/input/']; B=[W '/../data/'];
Nx=240; Ny=42; Nz=37; dt=300; y2s=31536000; rho_ice=917; di=917/1028.14; ts=1/12;
if ~exist(R,'dir'), mkdir(R); mkdir([R '/out']); end
[xx,yy]=ndgrid(1000+320e3+(0:Nx-1)*2e3, 1000-2e3+(0:Ny-1)*2e3);   % [Nx Ny]
g=[B 'isomip+_STD_expt1_geom.nc']; z_bot=ncread(g,'Z_bottom'); z_bed=ncread(g,'Z_base'); z_surf=ncread(g,'Z_surface');
bathy=zeros(Nx,Ny); bathy(:,2:Ny-1)=max(z_bed,-720);
thick=zeros(Nx,Ny); thick(:,2:Ny-1)=z_surf-z_bot;
draft=bathy; p=-di*thick>bathy; draft(p)=-di*thick(p); draft((xx-min(xx(:)))/(max(xx(:))-min(xx(:)))>0.8)=0;
days=[31 28 31 30 31 30 31 31 30 31 30 31];
done=dir([R '/out/month_*.mat']);
if isempty(done)
  m0=0; md=init_ice(W); hist=[];
  kk=reshape((0:Nz-1)/(Nz-2),1,1,Nz);
  S=repmat(33.8+0.75*kk,Nx,Ny); T=-1.9*ones(Nx,Ny,Nz); U=zeros(Nx,Ny,Nz); V=U;
  E=zeros(Nx,Ny); q=load([B 'PH_adj00_m3_linear_m4.mat']); rhoc=1027.21;
  for j=2:Ny-1
    r=(((31.2-27.21)*(-z_bot(:,j-1))/720+27.21)+27.21)/2;
    E(:,j-1)=E(:,j-1)-z_bot(:,j-1).*(1000+r-1027.21)/1027.21;
  end
  E=E-q.PH_adj*rhoc;
  for f={'data.pkg','data.obcs','data.shelfice','data.diagnostics','eedata'}, copyfile([G f{1}],R); end
  k=(0:Nz-1)/(Nz-2); wb([R '/OBs.bin'],repmat(33.8+0.9*k,Ny,1)); wb([R '/OBt.bin'],repmat(-1.9+2.9*k,Ny,1));
  wb([R '/bathymetry.bin'],bathy); copyfile([W '/build_fast/mitgcmuv'],R);
else
  c=load([R '/out/' done(end).name]); m0=c.m; md=c.md; hist=c.hist; draft=c.draft; S=c.S;T=c.T;U=c.U;V=c.V;E=c.E; hF=c.hF;
end
s0=fileread([G 'data']);
for m=m0+1:nmonths
  t0=tic; t=(m-1)*ts;
  % --- ice draft from ISSM where ice floats; grounded cells keep their draft
  F=@(v) reshape(InterpFromMesh2d(md.mesh.elements,md.mesh.x,md.mesh.y,v,xx(:),yy(:)),Nx,Ny);
  id=F(md.geometry.base); fl=F(md.mask.ocean_levelset)<0;
  nd=draft; nd(fl)=id(fl); nd=max(nd,bathy); assert(~any(isnan(nd(:))),'NaN draft');
  nopen=0;
  if m>1
    wet=sum(hF,3)>0; [iw,jw]=find(wet); [im,jm]=find(nd-draft>0);  % cells where the ice base rose
    for i=1:numel(im)
      in=find(hF(im(i),jm(i),:)>0);
      if ~isempty(in)
        S(im(i),jm(i),1:in(1))=S(im(i),jm(i),in(1)); T(im(i),jm(i),1:in(1))=T(im(i),jm(i),in(1));
      else
        [~,c]=min((iw-im(i)).^2+(jw-jm(i)).^2); in=find(hF(iw(c),jw(c),:)>0);
        a=S(iw(c),jw(c),:); b=T(iw(c),jw(c),:);
        a(1:in(1))=a(in(1)); b(1:in(1))=b(in(1)); a(in(end):end)=a(in(end)); b(in(end):end)=b(in(end));
        S(im(i),jm(i),:)=a; T(im(i),jm(i),:)=b; nopen=nopen+1;
      end
    end
  end
  draft=nd; wb([R '/icetopo.bin'],draft);
  wb([R '/Salt.bin'],S); wb([R '/Theta.bin'],T); wb([R '/Uvel.bin'],U); wb([R '/Vvel.bin'],V); wb([R '/Etan.bin'],E);
  sec=days(mod(m-1,12)+1)*86400; it=sec/dt; s=s0;
  for k={'endTime','pChkptFreq','taveFreq','monitorFreq'}, s=regexprep(s,[k{1} '=86400,'],sprintf('%s=%i,',k{1},sec)); end
  fid=fopen([R '/data'],'w'); fwrite(fid,s); fclose(fid);
  pk=sprintf('%s/pickup.%010i.data',R,it); mf=sprintf('%s/SHICE_fwFluxtave.%010i.data',R,it);
  delete([R '/pickup*']); delete([R '/SHICE_*']);
  st=system(sprintf('cd "%s" && mpiexec -np 4 ./mitgcmuv > ocean.log 2>&1',R)); tocn=toc(t0);
  assert(st==0 && exist(pk,'file')==2 && exist(mf,'file')==2,'MITgcm failed in month %i',m);
  P=reshape(rb(pk,'real*8'),Nx,Ny,[]); U=P(:,:,1:Nz); V=P(:,:,Nz+1:2*Nz); T=P(:,:,2*Nz+1:3*Nz); S=P(:,:,3*Nz+1:4*Nz); E=P(:,:,6*Nz+1);
  assert(~any(isnan(P(:))),'NaN in ocean, month %i',m);
  hF=reshape(rb([R '/hFacC.data'],'real*4'),Nx,Ny,Nz);
  % --- time-mean melt to ISSM (m/yr of ice)
  melt=-reshape(rb(mf,'real*4'),Nx,Ny)*y2s/rho_ice;
  X=xx'; Y=yy'; Q=melt'; idx=BamgTriangulate(X(:),Y(:));
  md.basalforcings.floatingice_melting_rate=InterpFromMeshToMesh2d(idx,X(:),Y(:),Q(:),md.mesh.x,md.mesh.y);
  md.timestepping.start_time=t; md.timestepping.final_time=t+ts; md.timestepping.time_step=ts;
  md.cluster.executionpath=[R '/exec']; if ~exist(md.cluster.executionpath,'dir'), mkdir(md.cluster.executionpath); end
  md.miscellaneous.name='MISOMIP'; md.results=struct(); here=cd(R); [~]=evalc('md=solve(md,''tr'',''runtimename'',false);'); cd(here);
  r=md.results.TransientSolution(end); assert(abs(r.time-(t+ts))<1e-6,'ISSM did not finish month %i',m);
  md.geometry.base=r.Base; md.geometry.thickness=r.Thickness; md.geometry.surface=r.Surface; md.mask.ocean_levelset=r.MaskOceanLevelset;
  md.initialization.vx=r.Vx; md.initialization.vy=r.Vy; md.initialization.vel=r.Vel; md.initialization.pressure=r.Pressure; md.results=struct();
  sh=melt~=0 & draft<0; h=[m*ts r.GroundedArea/1e6 r.IceVolumeAboveFloatation r.IceVolume mean(melt(sh)) max(melt(:)) nnz(sh) nopen max(T(:)) toc(t0)]; hist=[hist;h];
  save(sprintf('%s/out/month_%04i.mat',R,m),'md','m','hist','draft','S','T','U','V','E','hF','melt','-v7.3');
  old=sprintf('%s/out/month_%04i.mat',R,m-1);
  save(sprintf('%s/out/melt_%04i.mat',R,m),'melt','draft','h'); if mod(m-1,12)~=0 && exist(old,'file'), delete(old); end
  fprintf('MONTH %4i yr %.3f grounded %.1f VAF %.5e melt mean %.4f max %.2f m/yr cells %i opened %i Tmax %.3f | ocean %.0f s total %.0f s\n',m,h(1:3),h(5:9),tocn,h(10));
end
end
function wb(f,a), fid=fopen(f,'w','b'); fwrite(fid,a,'real*4'); fclose(fid); end
function a=rb(f,p), fid=fopen(f,'r','b'); a=fread(fid,inf,p); fclose(fid); end
