function make_start0
% month-0 state of the MATLAB-coupled run (same ice and ocean as couple.m), saved for couple_mpi_gl
W=[fileparts(mfilename('fullpath')) '/../matlab']; G=[W '/../data/']; addpath(W); Nx=240; Ny=42; Nz=37;
[xx,yy]=ndgrid(1000+320e3+(0:Nx-1)*2e3, 1000-2e3+(0:Ny-1)*2e3); g=[G 'isomip+_STD_expt1_geom.nc'];
z_bot=ncread(g,'Z_bottom'); z_bed=ncread(g,'Z_base'); bathy=zeros(Nx,Ny); bathy(:,2:Ny-1)=max(z_bed,-720);
md=init_ice(W); m=0; kk=reshape((0:Nz-1)/(Nz-2),1,1,Nz); S=repmat(33.8+0.75*kk,Nx,Ny); T=-1.9*ones(Nx,Ny,Nz); U=zeros(Nx,Ny,Nz); V=U;
E=zeros(Nx,Ny); q=load([G 'PH_adj00_m3_linear_m4.mat']); rhoc=1027.21;
for j=2:Ny-1, r=(((31.2-27.21)*(-z_bot(:,j-1))/720+27.21)+27.21)/2; E(:,j-1)=E(:,j-1)-z_bot(:,j-1).*(1000+r-1027.21)/1027.21; end
E=E-q.PH_adj*rhoc;
I=@(v,d) reshape(InterpFromMeshToMesh2d(md.mesh.elements,md.mesh.x,md.mesh.y,v,xx(:),yy(:),'default',d),Nx,Ny);
mass=md.materials.rho_ice*I(md.geometry.thickness,0); mass(I(md.mask.ice_levelset,1)>0)=0;
hF=repmat(double(bathy<-1 & mass/1028<-bathy-0.5),1,1,Nz);   % only says which columns are open; every level already has a value
fprintf('open columns %i, surface height %.2f to %.2f m\n',nnz(hF(:,:,1)),min(E(:)),max(E(:)));
save('start_0000.mat','md','m','S','T','U','V','E','hF','-v7.3'); end
