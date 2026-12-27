%
% Requirements:
%  ISSM needs to be installed
%
% Usage Notes:
%  ol              % lists available steps
%                    (ol is an ISSM organizer script)
%  steps=...;      % specify what steps to run
%                    (default: steps=1:3;)
%  plotdir=...;    % spec3ify which direcory to plot
%                    (default: plotdir='run';)
%  final_time=...; % specify final time in decimal years
%                    (default: final_time=1;)
%
% Example Usage:
%  ol
%  steps=1:3;
%  runme

%Script control parameters
if ~exist('steps'), steps=0; end % directory to plot
if ~exist('plotdir'), plotdir='run'; end % directory to plot
if ~exist('final_time'), final_time=1; end % in decimal years
%final_time=365*1/365.;
final_time=365*100/365.;
%Organizer
org=organizer('repository','Models/','prefix','MISOMIP.2015#','steps',steps);

%Diverse
% {{{ Tools relevant to this project: 
addpath([pwd '/tools']);
mitgcm_matlab_path = [pwd ...
    '/../../components/mitgcm/install/utils/matlab/cs_grid/read_cs'];
if exist(mitgcm_matlab_path)
    addpath(mitgcm_matlab_path);
end
% }}}
% {{{ ISSM cluster settings 
clustername='pfe';
%clustername='pfe';

if strcmpi(clustername,'pfe'),
	cluster=pfe('name',oshostname(),'numnodes',2,'cpuspernode',20,'processor','bro','queue','long','time',24*5*60,'interactive',10,'grouplist','g26209');
elseif strcmpi(clustername,'ericmurdo');
	cluster=generic('name','murdovpn');
	cluster.executionpath='/proj/ice/larour/issm-uci/execution';
	cluster.codepath='/proj/ice/larour/issm-uci/trunk-jpl/bin';
	cluster.etcpath='/proj/ice/larour/issm-uci/trunk-jpl/etc';
	cluster.login='larour';
	cluster.np=20;
elseif strcmpi(clustername,oshostname()),
	cluster=generic('name',oshostname,'np',20);
else
	error('cluster not supported yet');
end
% }}}
% {{{ Documentation: 
%			---------------------------------------   ^
%			|                                     |   |
%			|                                     |   |
%			|                                     |   |
%			|                                     |   |
%			|                                     |   | dLat
%			|                  *                  |   |
%			|              Long,Lat               |   |
%			|                                     |   |
%			|                                     |   |
%			|                                     |   |
%			|                                     |   |
%			|                                     |   |
%			---------------------------------------   v
%			<-------------------------------------> 
%                            dLong
% }}}

%Parameterization
% {{{ Parameters: 
if perform(org,'Parameters'),
	Nx=240; %number of longitude cells      %When changing these numbers make sure to run step=4 (recompile)
	Ny=42; %number of latitude cells        % Also change input/data/ %
	Nz=37; %number of MITgcm vertical cells % When changing this you need to change SIZE.h as well !! 
    % When changing Nz you also have to change Size.h.bak in ./code because
    % this code somehow reads the back up and update them. (also error in the path of line )    
	nPx=10; %number of MITgcm processes to use in x direction %When changing these numbers make sure to run step=4 (recompile)
	nPy=2; %number of MITgcm processes to use in y direction %
    
        xgOrigin=   0; %origin of longitude !(not used)
	ygOrigin=   0; %origin of latitude  !(not used)
	dLong=0.053; %longitude grid spacing!(not used)
        dLat =0.018; %latitude grid spacing !(not used)
        delX =2.0*10^3;
        delY =2.0*10^3;  
        delZ =20; %thickness of vertical levels
	icefront_position_ratio=0.8; 
	ice_thickness=100;
	rho_ice=917;
	rho_water=1028.14;
	di=rho_ice/rho_water;
        
        % MITgcm initial and lateral boundary conditions
        iniSalt   = 33.8; % initial salinity (PSU) (Since 1,2,3 layers are in the same in z)
        
        iniTheta  = -1.9; % initial potential temperature (deg C)
          
        mlDepth   = 30.; % mixed layer depth (m)        
        
        obcSalt  = 34.4; % open boundary salinity (PSU)
        obcTheta =  -1.9; % open boundary potential temperature (deg C)
        %mlDepth  = 120.; % mixed layer depth (m)
        mlSalt   = 33.4; % open boundary salinity (PSU)
        mlTheta  = -1.9; % open boundary potential temperature (deg C)
        obcUvel  = -0.0; % open boundary velocity (m/s)        
        
	MITgcmDeltaT=300; % MITgcm time step in seconds %changed from 240-> 180
%	MITgcmDeltaT=0.01; % P_adj

    y2s=31536000; % year to seconds conversion, i.e., seconds per year

	% start_time, final_time, and time_step
        start_time=0./12; % in decimal years :time that you want to start -1
	time_step=1/12; % coupling interval in decimal years
   async_step_MITgcm_multiplier=1.; % used to reduce run time for MItgcm
        
	% bedrock/bathymetry
	hmax=1000;
	trough_depth=200;
	deltah=300;
	sea_level=900;

	% issm settings:
	higherorder=0;
	numlayers=10;

% This is for the conventiaonl purpose not to run step run everytime
% modify them for my use later
	savedata(org, Nx, Ny, nPx, nPy, Nz, delX, delY, delZ, xgOrigin, ...
                 ygOrigin, icefront_position_ratio, ice_thickness, rho_ice, ...
                 rho_water, di, hmax, trough_depth, deltah, sea_level, ...
                 iniSalt, iniTheta, obcSalt, obcTheta, mlDepth, mlSalt, ...
                 mlTheta, obcUvel, start_time, time_step, MITgcmDeltaT, y2s,...
                 higherorder,numlayers,clustername,async_step_MITgcm_multiplier);

end
% }}}
% {{{ Bathymetry: 
if perform(org,'Bathymetry'),
    loaddata(org,'Parameters');

    %create lat,long
    xxx=(delX/2)+160*2000:delX:(Nx*delX)+160*2000;  
    yyy=(delY/2)-1*2000:delY:(Ny*delY)-1*2000;    
    %lat=(ygOrigin+dLat/2):dLat:(ygOrigin+Ny*dLat);
    %long=(xgOrigin+dLong/2):dLong:(xgOrigin+Nx*dLong);
    [xxx yyy] =meshgrid(xxx,yyy);
    %[lat long]=meshgrid(lat,long);

    xxxmin=min(xxx(:));
    xxxmax=max(xxx(:));
    yyymin =min(yyy(:));
    yyymax =max(yyy(:));

    %Read ice thickness data
    filename='isomip+_STD_expt1_geom.nc';
    var='Z_bottom';
    [z_bot]=ncread(filename,var);
    var='Z_base';
    [z_base]=ncread(filename,var);    
    var='Z_surface';
    [z_surf]=ncread(filename,var);        
    var='groundedIceFraction';
    [Ground_c]=ncread(filename,var);    
    
%     for i=1:Nx
%        for j=1:Ny-2
%            if(z_base(i,j)<-720.); z_base(i,j)=-720.;end;
%        end 
%     end
      
% Bathymetry    
    bathymetry=zeros(Nx,Ny);
      for i=1:Nx
        for j=2:Ny-1
        bathymetry(i,j)=z_base(i,j-1);
        if(bathymetry(i,j)<-720.); bathymetry(i,j)=-720.;end;
        end 
      end
    %bathymetry=z_base;
    
    %for i=1:Nx
    %    for j=1:Ny
    %      XX=((xxx(j,i)+320*1000)/1000./300.);
    %      YY=yyy(j,i)/1000.;
    %      bathymetry(i,j)=(-150)+(-728.8)*XX^2+(343.91)*XX^4+(-50.57)*XX^6+...
    %                      500/(1+exp(-2*(YY-80/2-24)/4.))+500/(1+exp(2*(YY-80/2+24)/4.));
    %      if bathymetry(i,j)<-720.
    %         bathymetry(i,j)=-720.;
    %      end
    %    end
    %end
    
    savedata(org,yyy,xxx,bathymetry,z_bot);

end
% }}}
% {{{ IceSheetGeometry: 
if perform(org,'IceSheetGeometry'),
	
	loaddata(org,'Parameters');
	loaddata(org,'Bathymetry');

	%put ice_thickness constant layer of ice over the bathymetry, unless it floats: 
	s=size(bathymetry);
	thickness=zeros(s);
%    thickness=z_surf-z_bot;
      for i=1:Nx
        for j=2:Ny-1
        thickness(i,j)=z_surf(i,j-1)-z_bot(i,j-1);
        end 
      end    
    
%    for i=1:s(1)
%        for j=1:s(2)
%             thickness(i,j)=(100);%*(latmax-lat(i,j)+0.7)/(latmax-latmin)+(600*cos(3.1415*(long(i,j)-(longmax+longmin)/2.)/(longmax-longmin)));
%        end
%    end
	%figure out ice shelf: 
	pos=find(-di*thickness>bathymetry);
	iceshelf_mask=zeros(s);
	iceshelf_mask(pos)=1;

	ice_mask=ones(s);
	pos=find(((xxx-xxxmin)/(xxxmax-xxxmin))'>(icefront_position_ratio));
	ice_mask(pos)=0;
	iceshelf_mask(pos)=0;

	%compute draft of ice shelf: 
	draft=bathymetry;
	pos=find(iceshelf_mask);
	draft(pos)=-di*thickness(pos);
	pos=find(~ice_mask); 
	draft(pos)=0;

	savedata(org,ice_mask,iceshelf_mask,draft,thickness);
end
% }}}

%Configure MITgcm
% {{{ GetMITgcm: 
if perform(org,'GetMITgcm'),
  system(' ../../components/mitgcm/install.sh');
end
% }}}
% {{{ BuildMITgcm: 
if perform(org,'BuildMITgcm'),

    %load data: 
    loaddata(org,'Parameters');

    %specify computational grid in SIZE.h
    fidi=fopen('code/SIZE.h.bak','r');
    fido=fopen('code/SIZE.h','w');
    tline = fgetl(fidi);
    fprintf(fido,'%s\n',tline);
    while 1
        tline = fgetl(fidi);
        if ~ischar(tline), break, end
        %do the change here: 
        if strcmpi(tline,'     &           sNx =  20,'),
            fprintf(fido,'%s%i%s\n','     &           sNx =  ',round(Nx/nPx),',');
            continue;
        end
        if strcmpi(tline,'     &           sNy =  20,'),
            fprintf(fido,'%s%i%s\n','     &           sNy =  ',round(Ny/nPy),',');
            continue;
        end
        if strcmpi(tline,'     &           nPx =   1,'),
            fprintf(fido,'%s%i%s\n','     &           nPx = ',nPx,',');
            continue;
        end
        if strcmpi(tline,'     &           nPy =   2,'),
            fprintf(fido,'%s%i%s\n','     &           nPy = ',nPy,',');
            continue;
        end
        fprintf(fido,'%s\n',tline);
    end
    %close  files
    fclose(fidi);
    fclose(fido);

	 if strcmpi(clustername,'pfe'),
		 system(['../../components/mitgcm/build.sh pleiades ' pwd]);
	 else
		 system(['../../components/mitgcm/build.sh generic ' pwd]);
	 end
end
% }}}
% {{{ RunUncoupledMITgcm: 
runfrombeginning=1;
if perform(org,'RunUncoupledMITgcm'),

    %load data: 
	 md=model;
	 md.miscellaneous.name='MISOMIP';
    loaddata(org,'Parameters');
    loaddata(org,'Bathymetry');
    loaddata(org,'IceSheetGeometry');
    endtime = round(MITgcmDeltaT * ...
     floor(time_step*y2s*async_step_MITgcm_multiplier/MITgcmDeltaT));

    % {{{ prepare MITgcm 
    % rename previous run directory and create new one
    if (runfrombeginning)
    if exist ('run.old')
        !\rm -rf run.old
    end
    if exist ('run')
        !\mv run run.old
    end
    
    !\mkdir run
    !\cp build/mitgcmuv run
    !\cp input/* run
    cd run
    !\mkdir results
    cd ..
    end
    %load data: 
    loaddata(org,'Parameters');

    % initial salinity
    S=iniSalt*ones(Nx,Ny,Nz);
    for i=1:Nx
    for j=1:Ny
    for k=1:Nz
    S(i,j,k)=33.8+(34.55-33.8)*(k-1)/(Nz-2); %COLD
%    S(i,j,k)=33.8+(34.7-33.8)*(k-1)/(Nz-2); %WARM    
    end
    end
    end
    writebin('run/Salt.bin',S);
    
    % initial temperature
    T=iniTheta*ones(Nx,Ny,Nz);
    for i=1:Nx
    for j=1:Ny
    for k=1:Nz
    T(i,j,k)=-1.9+(-1.9-(-1.9))*(k-1)/(Nz-2); %COLD
    %T(i,j,k)=-1.9+(1.0-(-1.9))*(k-1)/(Nz-2); %WARM
    end    
    end
    end
    %}
    writebin('run/Theta.bin',T);
    
    % initial velocity
    z=zeros(Nx,Ny,Nz);
    writebin('run/Uvel.bin',z);
    writebin('run/Vvel.bin',z);
    
    % initial sea surface height
    Z=zeros(Nx,Ny);
    rho_t=zeros(Nx,Ny);
    %modifying initial
    for i=1:Nx
    for j=2:Ny-1    
    rho_t(i,j)=(((31.2-27.21)*(-z_bot(i,j-1))/720+27.21)+27.21)/2.;
    Z(i,j-1)=Z(i,j-1)+(-z_bot(i,j-1)*(1000+rho_t(i,j)-1027.21)/(1027.21))*1.0;    
    end    
    end
    
    load PH_adj00_m3_linear_m4.mat
    rhoConst= 1027.21; %There was no need to devide by this. It is already done...
    for i=1:Nx
    for j=1:Ny 
     Z(i,j)=Z(i,j)+(-PH_adj(i,j))*rhoConst;    
    end    
    end    
    clear PH_adj;
    
    writebin('run/Etan.bin',Z);

    % salinity boundary conditions
    S2=iniSalt*ones(Ny,Nz)+1.0;

    for j=1:Ny
    for k=1:Nz
%    S2(j,k)=33.8+(34.55-33.8)*(k-1)/(Nz-2); %COLD;
    S2(j,k)=33.8+(34.7-33.8)*(k-1)/(Nz-2); %WARM   
    end    
    end
    
    writebin('run/OBs.bin',S2);

    % temperature boundary conditions
    T2=iniTheta*ones(Ny,Nz)+1.0;
    for j=1:Ny
    for k=1:Nz
%    T2(j,k)=-1.9+(-1.9-(-1.9))*(k-1)/(Nz-2); %COLD
    T2(j,k)=-1.9+(1.0-(-1.9))*(k-1)/(Nz-2); %WARM
    end   
    end
    writebin('run/OBt.bin',T2);

    % zonal velocity boundary conditions
    U=obcUvel*ones(Ny,Nz);
    writebin('run/OBu.bin',U);
    
    % zero boundary conditions
    Z=zeros(Ny,Nz);
    writebin('run/zeros.bin',Z);

    % build parameter file data.obcs
    fidi=fopen('input/data.obcs','r');
    fido=fopen('run/data.obcs','w');
    tline = fgetl(fidi);
    fprintf(fido,'%s\n',tline);
    while 1
        tline = fgetl(fidi);
        if ~ischar(tline), break, end
        %do the change here: 
        if strcmpi(tline,' OB_Iwest = 40*1,'),
            fprintf(fido,'%s%i%s\n',' OB_Iwest = ',Ny,'*1,');
            continue;
        end
        if strcmpi(tline,' OB_Ieast = 40*-1,'),
            fprintf(fido,'%s%i%s\n',' OB_Ieast = ',Ny,'*-1,');
            continue;
        end
        fprintf(fido,'%s\n',tline);
        
    end
    %close  files
    fclose(fidi);
    fclose(fido);

    %save bathymetry and bedrock in run directory
    writebin('run/bathymetry.bin',bathymetry);
    writebin('run/icetopo.bin',draft);
    % }}}
  
    ccount=start_time*12;
    %start looping:  
    for t=start_time:time_step:final_time, %take caution ! time_step is only set to 1/12. 
        ccount=ccount+1
        disp(['Year: ' num2str(t)])
        % {{{ generate MITgcm parameter file data 
        fidi=fopen('./input/data','r');
        fido=fopen('./run/data','w');
        tline = fgetl(fidi);
        fprintf(fido,'%s\n',tline);
        
        endtime30=30./365.*y2s;
        endtime31=31./365.*y2s;
        endtime28=28./365.*y2s;    
        
        if(rem(ccount,12)==1);endtime=endtime31;endtimep=endtime31;end;
        if(rem(ccount,12)==2);endtime=endtime28;endtimep=endtime31;end;
        if(rem(ccount,12)==3);endtime=endtime31;endtimep=endtime28;end;
        if(rem(ccount,12)==4);endtime=endtime30;endtimep=endtime31;end;        
        if(rem(ccount,12)==5);endtime=endtime31;endtimep=endtime30;end;
        if(rem(ccount,12)==6);endtime=endtime30;endtimep=endtime31;end;      
        if(rem(ccount,12)==7);endtime=endtime31;endtimep=endtime30;end;
        if(rem(ccount,12)==8);endtime=endtime31;endtimep=endtime31;end;             
        if(rem(ccount,12)==9);endtime=endtime30;endtimep=endtime31;end;      
        if(rem(ccount,12)==10);endtime=endtime31;endtimep=endtime30;end;        
        if(rem(ccount,12)==11);endtime=endtime30;endtimep=endtime31;end;      
        if(rem(ccount,12)==0 );endtime=endtime31;endtimep=endtime30;end;         

        while 1
            tline = fgetl(fidi);
            if ~ischar(tline), break, end
            %do the change here: 
            if strcmpi(tline,' endTime=86400,'),
                fprintf(fido,'%s%i%s\n',' endTime= ',endtime,',');        
                continue;
            end
            if strcmpi(tline,' deltaT=60.0,'),
                fprintf(fido,'%s%i%s\n',' deltaT= ',MITgcmDeltaT,',');
                continue;
            end            
            if strcmpi(tline,' pChkptFreq=86400,'),
%                fprintf(fido,'%s%i%s\n',' pChkptFreq= ',86400,',');               
                fprintf(fido,'%s%i%s\n',' pChkptFreq= ',endtime,',');
                continue;
            end
            if strcmpi(tline,' taveFreq=86400,'),
%                fprintf(fido,'%s%i%s\n',' taveFreq= ',86400,',');
                fprintf(fido,'%s%i%s\n',' taveFreq= ',endtime,',');
                continue;
            end
            if strcmpi(tline,' monitorFreq=86400,'),
%                fprintf(fido,'%s%i%s\n',' monitorFreq= ',86400,',');
                fprintf(fido,'%s%i%s\n',' monitorFreq= ',endtime,',');
                continue;
            end
            
            fprintf(fido,'%s\n',tline);
        end
        %close  files
        fclose(fidi);
        fclose(fido);
        % }}}
        % {{{ generate initial MITgcm conditions

        %ds=round(endtime/MITgcmDeltaT);
        ds=round(endtimep/MITgcmDeltaT);
        if t>0.0;  %start_time
            % Read pickup file
            fnm=['run/pickup.' myint2str(ds,10) '.data'];
            U=readbin(fnm,[Nx Ny Nz],1,'real*8',0);
            V=readbin(fnm,[Nx Ny Nz],1,'real*8',1);
            T=readbin(fnm,[Nx Ny Nz],1,'real*8',2);
            S=readbin(fnm,[Nx Ny Nz],1,'real*8',3);
            E=readbin(fnm,[Nx Ny],1,'real*8',6*Nz);
            writebin('run/Salt.bin' ,S);
            writebin('run/Theta.bin',T);
            writebin('run/Uvel.bin' ,U);
            writebin('run/Vvel.bin' ,V);
            writebin('run/Etan.bin' ,E);
        end

        % }}}
		  run_MITgcm
    end
end
% }}}

%Configure ISSM
% {{{ CreateMesh: 
if perform(org,'CreateMesh'),
	loaddata(org,'Parameters');
	loaddata(org,'Bathymetry');
	loaddata(org,'IceSheetGeometry');

	%create model: 
	md=bamg(model,'domain','./Domain.exp','hmax',1000,'splitcorners',1);
	[md.mesh.lat,md.mesh.long]=xy2ll(md.mesh.x,md.mesh.y,-1);
	md.miscellaneous.name='MISOMIP';

	savemodel(org,md);

end
% }}}
% {{{ MeshGeometry: 
if perform(org,'MeshGeometry'),
	
	loaddata(org,'Parameters');
	loaddata(org,'CreateMesh');
	loaddata(org,'Bathymetry');
	loaddata(org,'IceSheetGeometry');

	md=loadmodel(org,'CreateMesh');
	md=setmask(md,'','');
	
	bx=-150-728.8.*(md.mesh.x/300000).^2+343.91.*(md.mesh.x/300000).^4-50.57.*(md.mesh.x/300000).^6;
	by=500./(1+exp(-2/4000.*(md.mesh.y-80000/2-24000)))+500./(1+exp(2/4000.*(md.mesh.y-80000/2+24000)));
	by0=500./(1+exp(-2/4000.*(0-80000/2-24000)))+500./(1+exp(2/4000.*(0-80000/2+24000)));
	md.geometry.bed=max(bx+by,-720);
	md.geometry.surface=max(bx+by0+100,10);
	md.geometry.base=max(md.geometry.bed,-90);
	md.geometry.thickness=md.geometry.surface-md.geometry.base;

	savemodel(org,md);
end
% }}}
% {{{ ParameterizeIce: 
if perform(org,'ParameterizeIce'),
	
	loaddata(org,'Parameters');
	loaddata(org,'CreateMesh');
	md=loadmodel(org,'MeshGeometry');

	disp('      creating drag');
	md.friction.coefficient=sqrt(3.160*10^6)*ones(md.mesh.numberofvertices,1); %q=1.
	md.friction.p=3*ones(md.mesh.numberofelements,1);
	md.friction.q=zeros(md.mesh.numberofelements,1);

	disp('      creating flow law paramter');
	md.materials.rheology_B=1/((6.338*10^-25)^(1/3))*ones(md.mesh.numberofvertices,1);
	md.materials.rheology_n=3*ones(md.mesh.numberofelements,1);
	md.materials.rheology_law='None';

	disp('      boundary conditions for diagnostic model');
	%Create node on boundary fist (because we cannot use mesh)
	md=SetIceShelfBC(md,'./Front.exp');
	md.mask.ice_levelset(:)=-1;
	md.mask.groundedice_levelset(:)=-1;
	pos=find(md.mesh.x<640000.1 & md.mesh.x>639999.9);
	md.mask.ice_levelset(pos)=0;
	md.stressbalance.spcvx(:)=NaN;
	md.stressbalance.spcvy(:)=NaN;
	pos=find((md.mesh.y<80000.1 & md.mesh.y>79999.9) | (md.mesh.y<0.1 & md.mesh.y>-0.1));
	md.stressbalance.spcvy(pos)=0;
	pos2=find(md.mesh.x<0.1 & md.mesh.x>-0.1);
	md.stressbalance.spcvx(pos2)=0;
	md.stressbalance.spcvy(pos2)=0;

	disp('      forcing conditions');
	md.basalforcings=mismipbasalforcings(md);
	md.basalforcings.meltrate_factor=0;
	md.basalforcings.threshold_thickness=75;
	md.basalforcings.upperdepth_melt=-100;
	md.smb.mass_balance=0.3*ones(md.mesh.numberofvertices,1);
	md.basalforcings.geothermalflux=0.5*ones(md.mesh.numberofvertices,1);
	md.basalforcings.groundedice_melting_rate=0.*ones(md.mesh.numberofvertices,1);

	md.thermal.spctemperature=NaN*ones(md.mesh.numberofvertices,1);
	md.groundingline.migration='SubelementMigration';

	%Parameters
	md.materials.rho_ice=918;
	md.materials.rho_water=1028;
	md.constants.g=9.8;
	md.constants.yts=31556926;
	md.transient.isthermal=0;
	md.transient.isgroundingline=1;
	md.stressbalance.isnewton=0;

	%Initialization
	md.initialization.vx=ones(md.mesh.numberofvertices,1);
	md.initialization.vy=ones(md.mesh.numberofvertices,1);
	md.initialization.vz=ones(md.mesh.numberofvertices,1);
	md.initialization.vel=sqrt(2)*ones(md.mesh.numberofvertices,1);
	md.initialization.pressure=md.constants.g*md.materials.rho_ice*md.geometry.thickness;
	md.initialization.temperature=273*ones(md.mesh.numberofvertices,1);

	savemodel(org,md);
end
% }}}
% {{{ RunSteadystateISSM: 
if perform(org,'RunSteadystateISSM'),
	
	loaddata(org,'Parameters');
	md=loadmodel(org,'ParameterizeIce');
	md=setflowequation(md,'ssa','all');

	%timestepping: 
	md.timestepping.final_time=100000;
	md.timestepping.time_step=1;
	md.settings.output_frequency=100;
	md.transient.isstressbalance=1;
	md.transient.ismasstransport=1;
	md.transient.isgroundingline=1;
	md.transient.requested_outputs=1;
	md.transient.isthermal=0;
	md.stressbalance.restol=1;
	md.stressbalance.reltol=0.001;
	md.stressbalance.abstol=NaN;
	md.stressbalance.maxiter=10;
	md.transient.requested_outputs={'default','IceVolume','IceVolumeAboveFloatation','BasalforcingsFloatingiceMeltingRate','GroundedArea'};
	md.groundingline.migration='SubelementMigration';

	md.cluster=cluster;
	md=solve(md,'tr');
	md.mask.groundedice_levelset=md.results.TransientSolution(end-1).MaskGroundediceLevelset;
	md.geometry.base=md.results.TransientSolution(end-1).Base;
	md.geometry.thickness=md.results.TransientSolution(end-1).Thickness;
	md.geometry.surface=md.results.TransientSolution(end-1).Surface;
	md.initialization.vx=md.results.TransientSolution(end-1).Vx;
	md.initialization.vy=md.results.TransientSolution(end-1).Vy;
	md.initialization.vel=md.results.TransientSolution(end-1).Vel;
	md.initialization.pressure=md.results.TransientSolution(end-1).Pressure;

	savemodel(org,md);
end
% }}}

%Run MITgcm/ISSM
% {{{ RunCoupledMITgcmISSM: 
if perform(org,'RunCoupledMITgcmISSM'),

	%load data: 
	loaddata(org,'Parameters');
	loaddata(org,'Bathymetry');
	loaddata(org,'IceSheetGeometry');
	md=loadmodel(org,'RunSteadystateISSM');
	md.groundingline.migration='SubelementMigration3';
        endtime = round(MITgcmDeltaT * ...
         floor(time_step*y2s*async_step_MITgcm_multiplier/MITgcmDeltaT));

        % {{{ prepare MITgcm 
        % rename previous run directory and create new one
        if exist ('run.old')
            !\rm -rf run.old
        end
        if exist ('run')
            !\mv run run.old
        end
        !\mkdir run
        !\cp build/mitgcmuv run
        !\cp input/* run
		  cd run
		  !\mkdir results
		  cd ..

% Probably better to use the preexisting initial conditions and boundary conditions to run the model to reduce possible bug .

        % initial salinity
	 S=iniSalt*ones(Nx,Ny,Nz);
	   for i=1:Nx
	     for j=1:Ny
	       for k=1:Nz
		  S(i,j,k)=33.8+(34.55-33.8)*(k-1)/(Nz-2); %COLD
	     %    S(i,j,k)=33.8+(34.7-33.8)*(k-1)/(Nz-2); %WARM    
	       end
	     end
	   end
		  writebin('run/Salt.bin',S);

        % initial temperature
		  T=iniTheta*ones(Nx,Ny,Nz);
		  for i=1:Nx
			  for j=1:Ny
				  for k=1:Nz
					  T(i,j,k)=-1.9+(-1.9-(-1.9))*(k-1)/(Nz-2); %COLD
					  %T(i,j,k)=-1.9+(1.0-(-1.9))*(k-1)/(Nz-2); %WARM
				  end    
			  end
		  end
		  writebin('run/Theta.bin',T);

        % initial velocity
        Z=zeros(Nx,Ny,Nz);
        writebin('run/Uvel.bin',Z);
        writebin('run/Vvel.bin',Z);

        % initial sea surface height
		  Z=zeros(Nx,Ny);
		  rho_t=zeros(Nx,Ny);
		  %modifying initial
		  for i=1:Nx
			  for j=2:Ny-1    
				  rho_t(i,j)=(((31.2-27.21)*(-z_bot(i,j-1))/720+27.21)+27.21)/2.;
				  Z(i,j-1)=Z(i,j-1)+(-z_bot(i,j-1)*(1000+rho_t(i,j)-1027.21)/(1027.21))*1.0;    
			  end    
		  end
		  load PH_adj00_m3_linear_m4.mat
		  rhoConst= 1027.21; %There was no need to devide by this. It is already done...
		  for i=1:Nx
			  for j=1:Ny 
				  Z(i,j)=Z(i,j)+(-PH_adj(i,j))*rhoConst;    
			  end    
		  end    
		  clear PH_adj;

		  writebin('run/Etan.bin',Z);

		  % salinity boundary conditions
		  S2=iniSalt*ones(Ny,Nz)+1.0;
		  for j=1:Ny
			  for k=1:Nz
				  %    S2(j,k)=33.8+(34.55-33.8)*(k-1)/(Nz-2); %COLD;
				  S2(j,k)=33.8+(34.7-33.8)*(k-1)/(Nz-2); %WARM   
			  end    
		  end
		  writebin('run/OBs.bin',S2);

		  % temperature boundary conditions
		  T2=iniTheta*ones(Ny,Nz)+1.0;
		  for j=1:Ny
			  for k=1:Nz
				  %    T2(j,k)=-1.9+(-1.9-(-1.9))*(k-1)/(Nz-2); %COLD
				  T2(j,k)=-1.9+(1.0-(-1.9))*(k-1)/(Nz-2); %WARM
			  end   
		  end
		  writebin('run/OBt.bin',T2);

		  % zonal velocity boundary conditions
		  U=obcUvel*ones(Ny,Nz);
		  writebin('run/OBu.bin',U);

		  % zero boundary conditions
		  Z=zeros(Ny,Nz);
		  writebin('run/zeros.bin',Z);

		  % build parameter file data.obcs
		  fidi=fopen('input/data.obcs','r');
		  fido=fopen('run/data.obcs','w');
		  tline = fgetl(fidi);
		  fprintf(fido,'%s\n',tline);
		  while 1
			  tline = fgetl(fidi);
			  if ~ischar(tline), break, end
			  %do the change here: 
			  if strcmpi(tline,' OB_Iwest = 40*1,'),
				  fprintf(fido,'%s%i%s\n',' OB_Iwest = ',Ny,'*1,');
				  continue;
			  end
			  if strcmpi(tline,' OB_Ieast = 40*-1,'),
				  fprintf(fido,'%s%i%s\n',' OB_Ieast = ',Ny,'*-1,');
				  continue;
			  end
			  fprintf(fido,'%s\n',tline);
		  end
		  %close  files
		  fclose(fidi);
		  fclose(fido);
%}    
		  %save bathymetry and bedrock in run directory
		  writebin('run/bathymetry.bin',bathymetry); %%%%%
		  writebin('run/icetopo.bin',draft); %%%%%%

        % }}}
	% {{{ ISSM settings:
	setenv('DYLD_LIBRARY_PATH', '/usr/local/gfortran/lib') 
	%timestepping: 
	md.results.coupling=struct([]);
	md.miscellaneous.name='MISOMIP';
	md.timestepping.start_time=start_time;
	md.timestepping.final_time=final_time;
	md.timestepping.time_step=time_step;
	md.cluster=cluster;
	md.transient.isgroundingline=1;
	md.transient.isthermal=0;
	md.groundingline.migration='SubelementMigration';
	md.basalforcings=basalforcings();
	md.basalforcings.groundedice_melting_rate=zeros(md.mesh.numberofvertices,1);
	md.basalforcings.floatingice_melting_rate=zeros(md.mesh.numberofvertices,1);
	md.basalforcings.geothermalflux=zeros(md.mesh.numberofvertices,1);
	md.transient.requested_outputs={'default','IceVolume','IceVolumeAboveFloatation','BasalforcingsFloatingiceMeltingRate','GroundedArea','FloatingArea'};
	% }}}

   ccount=start_time*12;
	%start looping:
final_time=365*100/365.;
	for t=start_time:time_step:final_time
       %ccount=ccount+1
       disp(['Year: ' num2str(t)])

       ccount=ccount+1
	    %send draft from ISSM to MITgcm:
		 issmdraft=InterpFromMesh2d(md.mesh.elements,md.mesh.x,md.mesh.y,md.geometry.base,xxx(:),yyy(:));
		 shelfmask=InterpFromMesh2d(md.mesh.elements,md.mesh.x,md.mesh.y,md.mask.groundedice_levelset,xxx(:),yyy(:));
		 pos=find(shelfmask<0);
		 if t>start_time
			 draft=readbin('run/icetopo.bin',[Nx,Ny]);
		 end
       newdraft=draft';
		 newdraft=newdraft(:);
		 newdraft(pos)=issmdraft(pos);
		 newdraft=reshape(newdraft,[Ny Nx])';
		 issmdraft=max(newdraft,bathymetry);
		 writebin('run/icetopo.bin',issmdraft);

	    % {{{ generate MITgcm parameter file data 
	    fidi=fopen('input/data','r');
	    fido=fopen('run/data','w');
	    tline = fgetl(fidi);
	    fprintf(fido,'%s\n',tline);
		 
      endtime30=30./365.*y2s;
      endtime31=31./365.*y2s;
      endtime28=28./365.*y2s;    
       
      if(rem(ccount,12)==1);endtime=endtime31;endtimep=endtime31;end;
      if(rem(ccount,12)==2);endtime=endtime28;endtimep=endtime31;end;
      if(rem(ccount,12)==3);endtime=endtime31;endtimep=endtime28;end;
      if(rem(ccount,12)==4);endtime=endtime30;endtimep=endtime31;end;        
      if(rem(ccount,12)==5);endtime=endtime31;endtimep=endtime30;end;
      if(rem(ccount,12)==6);endtime=endtime30;endtimep=endtime31;end;      
      if(rem(ccount,12)==7);endtime=endtime31;endtimep=endtime30;end;
      if(rem(ccount,12)==8);endtime=endtime31;endtimep=endtime31;end;             
      if(rem(ccount,12)==9);endtime=endtime30;endtimep=endtime31;end;      
      if(rem(ccount,12)==10);endtime=endtime31;endtimep=endtime30;end;        
      if(rem(ccount,12)==11);endtime=endtime30;endtimep=endtime31;end;      
      if(rem(ccount,12)==0 );endtime=endtime31;endtimep=endtime30;end;         
        while 1
            tline = fgetl(fidi);
            if ~ischar(tline), break, end
            %do the change here: 
            if strcmpi(tline,' endTime=86400,'),
                fprintf(fido,'%s%i%s\n',' endTime= ',endtime,',');        
                continue;
            end
            if strcmpi(tline,' deltaT=60.0,'),
                fprintf(fido,'%s%i%s\n',' deltaT= ',MITgcmDeltaT,',');
                continue;
            end            
            if strcmpi(tline,' pChkptFreq=86400,'),
%                fprintf(fido,'%s%i%s\n',' pChkptFreq= ',86400,',');               
                fprintf(fido,'%s%i%s\n',' pChkptFreq= ',endtime,',');
                continue;
            end
            if strcmpi(tline,' taveFreq=86400,'),
%                fprintf(fido,'%s%i%s\n',' taveFreq= ',86400,',');
                fprintf(fido,'%s%i%s\n',' taveFreq= ',endtime,',');
                continue;
            end
            if strcmpi(tline,' monitorFreq=86400,'),
%                fprintf(fido,'%s%i%s\n',' monitorFreq= ',86400,',');
                fprintf(fido,'%s%i%s\n',' monitorFreq= ',endtime,',');
                continue;
            end
            
            fprintf(fido,'%s\n',tline);
        end
        %close  files
        fclose(fidi);
        fclose(fido);
	    % }}}
	    % {{{ generate initial MITgcm conditions
		 %            ds=round(endtime/MITgcmDeltaT);
		 ds=round(endtimep/MITgcmDeltaT);
            if t>start_time
                %% Read pickup file
                fnm=['run/pickup.' myint2str(ds,10) '.data'];
                U=readbin(fnm,[Nx Ny Nz],1,'real*8',0);
                V=readbin(fnm,[Nx Ny Nz],1,'real*8',1);
                T=readbin(fnm,[Nx Ny Nz],1,'real*8',2);
                S=readbin(fnm,[Nx Ny Nz],1,'real*8',3);
                E=readbin(fnm,[Nx Ny],1,'real*8',6*Nz);

                % find indices of locations where ice shelf retreated
                h=readbin('run/hFacC.data',[Nx Ny Nz]);
                msk=sum(h,3);
                msk(find(msk))=1;
                [iw jw]=find(msk); % horizontal indices where there is water
                tmp=reshape(issmdraft,[Nx,Ny])-draft;
                tmp(find(tmp<0))=0;
                [im jm]=find(tmp); % horizontal indices where there is melt
                
                % Extrapolate T/S to locations where ice shelf retreated
                for i=1:length(im)

                    % first try vertical extrapolation
                    in=find(h(im(i),jm(i),:));
                    if length(in)>0;
                        S(im(i),jm(i),1:min(in)  ) = S(im(i),jm(i),min(in));
                        T(im(i),jm(i),1:min(in)  ) = T(im(i),jm(i),min(in));
                        continue
                    end

                    % if not succesful, use closest neighbor horizontal extrapolation
                    [y c]=min((iw-im(i)).^2+(jw-jm(i)).^2);
                    salt=squeeze(S(iw(c),jw(c),:)); % salinity profile of closest neighbor
                    temp=squeeze(T(iw(c),jw(c),:)); % salinity profile of closest neighbor
                    in=find(h(iw(c),jw(c),:));
                    salt(1:min(in))=salt(min(in));
                    temp(1:min(in))=temp(min(in));
                    salt(max(in):end)=salt(max(in));
                    temp(max(in):end)=temp(max(in));
                    S(im(i),jm(i),:)=salt;
                    T(im(i),jm(i),:)=temp;
                end

                % Write initial conditions
                writebin('run/Salt.bin' ,S);
                writebin('run/Theta.bin',T);
                writebin('run/Uvel.bin' ,U);
                writebin('run/Vvel.bin' ,V);
                %writebin('run/Wvel.bin' ,W);                
                writebin('run/Etan.bin' ,E);
            end
            % }}}
		 run_MITgcm

	    %get melting rates from MITgcm
	    %upward fresh water flux (kg/m^2/s):
	    fnm=['run/SHICE_fwFluxtave.' myint2str(ds,10) '.data'];
	    melting_rate=readbin(fnm,[Nx Ny]);

	    %send averaged melting rate to ISSM
	    %downward fresh water flux (m/y):
	    melting_rate=-melting_rate(:)*y2s/rho_ice;
		 index=BamgTriangulate(xxx(:),yyy(:));
		 ice_melting_rate=reshape(melting_rate,Nx,Ny)';
       md.basalforcings.floatingice_melting_rate=InterpFromMeshToMesh2d(index,xxx(:),yyy(:),ice_melting_rate(:),md.mesh.x,md.mesh.y);

	    % {{{ run ISSM and recover results 

		 md.timestepping.start_time=t;
		 md.timestepping.final_time=t+time_step;
		 md.timestepping.time_step=time_step;
		 md.cluster=cluster;
		 md.results.TransientSolution=[];
		 md=solve(md,'tr');
		 pause(5)
		 if(cluster.interactive==10),
		    eval(['!rm ./run/' md.miscellaneous.name '.lock']);
		 end
		 pause(5)

		 md.geometry.base=md.results.TransientSolution(1).Base;
		 md.geometry.thickness=md.results.TransientSolution(1).Thickness;
		 md.geometry.surface=md.results.TransientSolution(1).Surface
		 md.initialization.vx=md.results.TransientSolution(1).Vx;
		 md.initialization.vy=md.results.TransientSolution(1).Vy;
		 md.initialization.vel=md.results.TransientSolution(1).Vel;
		 md.initialization.pressure=md.results.TransientSolution(1).Pressure;
		 md.mask.groundedice_levelset=md.results.TransientSolution(1).MaskGroundediceLevelset;

		 %save these results in the model, otherwise, they'll be wiped out
		 icestep=md.results.TransientSolution(1);
		 eval(['save ./run/ISSM_' num2str(sprintf('%03f',t)) '.mat icestep'])
		 icestep=[];
		 % }}}
	end

	savemodel(org,md);
end
% }}}
% {{{ RunCoupledMITgcmISSM_Part2: 
if perform(org,'RunCoupledMITgcmISSM_Part2'),

	%load data: 
	loaddata(org,'Parameters');
	loaddata(org,'Bathymetry');
	loaddata(org,'IceSheetGeometry');
	md=loadmodel(org,'RunCoupledMITgcmISSM');
      start_time = 100.;
		endtime = 2*round(MITgcmDeltaT * ...
			floor(time_step*y2s*async_step_MITgcm_multiplier/MITgcmDeltaT));
		final_time=2*365*100/365.;

        % {{{ prepare MITgcm 
		  % salinity boundary conditions
		  S2=iniSalt*ones(Ny,Nz)+1.0;
		  for j=1:Ny
			  for k=1:Nz
				      S2(j,k)=33.8+(34.55-33.8)*(k-1)/(Nz-2); %COLD;
				  %S2(j,k)=33.8+(34.7-33.8)*(k-1)/(Nz-2); %WARM   
			  end    
		  end
		  writebin('run/OBs.bin',S2);

		  % temperature boundary conditions
		  T2=iniTheta*ones(Ny,Nz)+1.0;
		  for j=1:Ny
			  for k=1:Nz
				      T2(j,k)=-1.9+(-1.9-(-1.9))*(k-1)/(Nz-2); %COLD
				  %T2(j,k)=-1.9+(1.0-(-1.9))*(k-1)/(Nz-2); %WARM
			  end   
		  end
		  writebin('run/OBt.bin',T2);

		  % zonal velocity boundary conditions
		  U=obcUvel*ones(Ny,Nz);
		  writebin('run/OBu.bin',U);

		  % zero boundary conditions
		  Z=zeros(Ny,Nz);
		  writebin('run/zeros.bin',Z);

		  % build parameter file data.obcs
		  fidi=fopen('input/data.obcs','r');
		  fido=fopen('run/data.obcs','w');
		  tline = fgetl(fidi);
		  fprintf(fido,'%s\n',tline);
		  while 1
			  tline = fgetl(fidi);
			  if ~ischar(tline), break, end
			  %do the change here: 
			  if strcmpi(tline,' OB_Iwest = 40*1,'),
				  fprintf(fido,'%s%i%s\n',' OB_Iwest = ',Ny,'*1,');
				  continue;
			  end
			  if strcmpi(tline,' OB_Ieast = 40*-1,'),
				  fprintf(fido,'%s%i%s\n',' OB_Ieast = ',Ny,'*-1,');
				  continue;
			  end
			  fprintf(fido,'%s\n',tline);
		  end
		  %close  files
		  fclose(fidi);
		  fclose(fido);
%}    
        % }}}
	% {{{ ISSM settings:
	setenv('DYLD_LIBRARY_PATH', '/usr/local/gfortran/lib') 
	%timestepping: 
	md.miscellaneous.name='MISOMIP';
	md.timestepping.start_time=start_time;
	md.timestepping.final_time=final_time;
	md.timestepping.time_step=time_step;
	md.cluster=cluster;
	md.transient.isgroundingline=1;
	md.transient.isthermal=0;
	md.groundingline.migration='SubelementMigration';
	md.basalforcings=basalforcings();
	md.basalforcings.groundedice_melting_rate=zeros(md.mesh.numberofvertices,1);
	md.basalforcings.floatingice_melting_rate=md.results.coupling(end).FloatingiceMeltingRateOcean;
	md.geometry.thickness=md.results.coupling(end).Thickness;
	md.geometry.surface=md.results.coupling(end).Surface;
	md.geometry.base=md.results.coupling(end).Base;
	md.initialization.vx=md.results.coupling(end).Vx;
	md.initialization.vy=md.results.coupling(end).Vy;
	md.initialization.vel=md.results.coupling(end).Vel;
	md.mask.groundedice_levelset=md.results.coupling(end).MaskGroundediceLevelset;
	md.basalforcings.geothermalflux=zeros(md.mesh.numberofvertices,1);
	md.transient.requested_outputs={'default','IceVolume','IceVolumeAboveFloatation','BasalforcingsFloatingiceMeltingRate','GroundedArea'};
	md.results.coupling=[];
	md.results.coupling=md.results.TransientSolution;
	% }}}

   ccount=start_time*12;
	%start looping:
	final_time=2*365*100/365.;
	for t=start_time:time_step:final_time
       %ccount=ccount+1
       disp(['Year: ' num2str(t)])

       ccount=ccount+1
	    %send draft from ISSM to MITgcm:
		 issmdraft=InterpFromMesh2d(md.mesh.elements,md.mesh.x,md.mesh.y,md.results.coupling(end).Base,xxx(:),yyy(:));
		 shelfmask=InterpFromMesh2d(md.mesh.elements,md.mesh.x,md.mesh.y,md.results.coupling(end).MaskGroundediceLevelset,xxx(:),yyy(:));
		 pos=find(shelfmask<0);
		 draft=readbin('run/icetopo.bin',[Nx,Ny]);
       newdraft=draft';
		 newdraft=newdraft(:);
		 newdraft(pos)=issmdraft(pos);
		 newdraft=reshape(newdraft,[Ny Nx])';
		 issmdraft=max(newdraft,bathymetry);
		 writebin('run/icetopo.bin',issmdraft);

	    % {{{ generate MITgcm parameter file data 
	    fidi=fopen('input/data','r');
	    fido=fopen('run/data','w');
	    tline = fgetl(fidi);
	    fprintf(fido,'%s\n',tline);
		 
      endtime30=30./365.*y2s;
      endtime31=31./365.*y2s;
      endtime28=28./365.*y2s;    
       
      if(rem(ccount,12)==1);endtime=endtime31;endtimep=endtime31;end;
      if(rem(ccount,12)==2);endtime=endtime28;endtimep=endtime31;end;
      if(rem(ccount,12)==3);endtime=endtime31;endtimep=endtime28;end;
      if(rem(ccount,12)==4);endtime=endtime30;endtimep=endtime31;end;        
      if(rem(ccount,12)==5);endtime=endtime31;endtimep=endtime30;end;
      if(rem(ccount,12)==6);endtime=endtime30;endtimep=endtime31;end;      
      if(rem(ccount,12)==7);endtime=endtime31;endtimep=endtime30;end;
      if(rem(ccount,12)==8);endtime=endtime31;endtimep=endtime31;end;             
      if(rem(ccount,12)==9);endtime=endtime30;endtimep=endtime31;end;      
      if(rem(ccount,12)==10);endtime=endtime31;endtimep=endtime30;end;        
      if(rem(ccount,12)==11);endtime=endtime30;endtimep=endtime31;end;      
      if(rem(ccount,12)==0 );endtime=endtime31;endtimep=endtime30;end;         
        while 1
            tline = fgetl(fidi);
            if ~ischar(tline), break, end
            %do the change here: 
            if strcmpi(tline,' endTime=86400,'),
                fprintf(fido,'%s%i%s\n',' endTime= ',endtime,',');        
                continue;
            end
            if strcmpi(tline,' deltaT=60.0,'),
                fprintf(fido,'%s%i%s\n',' deltaT= ',MITgcmDeltaT,',');
                continue;
            end            
            if strcmpi(tline,' pChkptFreq=86400,'),
%                fprintf(fido,'%s%i%s\n',' pChkptFreq= ',86400,',');               
                fprintf(fido,'%s%i%s\n',' pChkptFreq= ',endtime,',');
                continue;
            end
            if strcmpi(tline,' taveFreq=86400,'),
%                fprintf(fido,'%s%i%s\n',' taveFreq= ',86400,',');
                fprintf(fido,'%s%i%s\n',' taveFreq= ',endtime,',');
                continue;
            end
            if strcmpi(tline,' monitorFreq=86400,'),
%                fprintf(fido,'%s%i%s\n',' monitorFreq= ',86400,',');
                fprintf(fido,'%s%i%s\n',' monitorFreq= ',endtime,',');
                continue;
            end
            
            fprintf(fido,'%s\n',tline);
        end
        %close  files
        fclose(fidi);
        fclose(fido);
	    % }}}
	    % {{{ generate initial MITgcm conditions
		 %            ds=round(endtime/MITgcmDeltaT);
		 ds=round(endtimep/MITgcmDeltaT);
				 %% Read pickup file
				 fnm=['run/pickup.' myint2str(ds,10) '.data'];
				 U=readbin(fnm,[Nx Ny Nz],1,'real*8',0);
				 V=readbin(fnm,[Nx Ny Nz],1,'real*8',1);
				 T=readbin(fnm,[Nx Ny Nz],1,'real*8',2);
				 S=readbin(fnm,[Nx Ny Nz],1,'real*8',3);
				 E=readbin(fnm,[Nx Ny],1,'real*8',6*Nz);

				 % find indices of locations where ice shelf retreated
				 h=readbin('run/hFacC.data',[Nx Ny Nz]);
				 msk=sum(h,3);
				 msk(find(msk))=1;
				 [iw jw]=find(msk); % horizontal indices where there is water
				 tmp=reshape(issmdraft,[Nx,Ny])-draft;
				 tmp(find(tmp<0))=0;
				 [im jm]=find(tmp); % horizontal indices where there is melt
				 
				 % Extrapolate T/S to locations where ice shelf retreated
				 for i=1:length(im)

					  % first try vertical extrapolation
					  in=find(h(im(i),jm(i),:));
					  if length(in)>0;
							S(im(i),jm(i),1:min(in)  ) = S(im(i),jm(i),min(in));
							T(im(i),jm(i),1:min(in)  ) = T(im(i),jm(i),min(in));
							continue
					  end

					  % if not succesful, use closest neighbor horizontal extrapolation
					  [y c]=min((iw-im(i)).^2+(jw-jm(i)).^2);
					  salt=squeeze(S(iw(c),jw(c),:)); % salinity profile of closest neighbor
					  temp=squeeze(T(iw(c),jw(c),:)); % salinity profile of closest neighbor
					  in=find(h(iw(c),jw(c),:));
					  salt(1:min(in))=salt(min(in));
					  temp(1:min(in))=temp(min(in));
					  salt(max(in):end)=salt(max(in));
					  temp(max(in):end)=temp(max(in));
					  S(im(i),jm(i),:)=salt;
					  T(im(i),jm(i),:)=temp;

                % Write initial conditions
                writebin('run/Salt.bin' ,S);
                writebin('run/Theta.bin',T);
                writebin('run/Uvel.bin' ,U);
                writebin('run/Vvel.bin' ,V);
                %writebin('run/Wvel.bin' ,W);                
                writebin('run/Etan.bin' ,E);
            end
            % }}}
		 run_MITgcm

	    %get melting rates from MITgcm
	    %upward fresh water flux (kg/m^2/s):
	    fnm=['run/SHICE_fwFluxtave.' myint2str(ds,10) '.data'];
	    melting_rate=readbin(fnm,[Nx Ny]);

	    %send averaged melting rate to ISSM
	    %downward fresh water flux (m/y):
	    melting_rate=-melting_rate(:)*y2s/rho_ice;
		 index=BamgTriangulate(xxx(:),yyy(:));
		 ice_melting_rate=reshape(melting_rate,Nx,Ny)';
       md.basalforcings.floatingice_melting_rate=InterpFromMeshToMesh2d(index,xxx(:),yyy(:),ice_melting_rate(:),md.mesh.x,md.mesh.y);

	    % {{{ run ISSM and recover results 

		 md.timestepping.start_time=t;
		 md.timestepping.final_time=t+time_step;;
		 md.timestepping.time_step=time_step;;
		 md.results.TransientSolution=[];
		 md=solve(md,'tr');
		 if(cluster.interactive==10),
		    eval(['!rm ./run/' md.miscellaneous.name '.lock']);
		 end

		 md.geometry.base=md.results.TransientSolution(1).Base;
		 md.geometry.thickness=md.results.TransientSolution(1).Thickness;
		 md.geometry.surface=md.results.TransientSolution(1).Surface
		 md.initialization.vx=md.results.TransientSolution(1).Vx;
		 md.initialization.vy=md.results.TransientSolution(1).Vy;
		 md.initialization.vel=md.results.TransientSolution(1).Vel;
		 md.initialization.pressure=md.results.TransientSolution(1).Pressure;
		 md.mask.groundedice_levelset=md.results.TransientSolution(1).MaskGroundediceLevelset;

		 %save these results in the model, otherwise, they'll be wiped out
		 icestep=md.results.TransientSolution;
		 eval(['save ./run/ISSM_' num2str(sprintf('%03f',t)) '.mat icestep'])
		 icestep=[];
		 % }}}
	end

	savemodel(org,md);
end
% }}}

%Plotting below
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% {{{ PlotMITgcm: 
if perform(org,'PlotMITgcm'),
    loaddata(org,'Parameters');
    orient tall
    t=start_time+time_step;
    skip=1;
    while t <= final_time
        %plot mitgcm:
        ts=round(t*y2s/MITgcmDeltaT);
        mask=readbin([plotdir '/hFacC.' myint2str(ts,10) '.data'],[Nx Ny Nz]);
        GroundingLine=sum(mask,3);
        clf
        n=1;
        for fld={'icetopo','Eta','SHICE_heatFluxtave','SHICE_fwFluxtave'}
            fnm=[plotdir '/' fld{1} '.' myint2str(ts,10) '.data'];
            tmp=readbin(fnm,[Nx Ny]);
            subplot(3,4,n)
            n=n+1;
            ttl=[];
            switch fld{1}
              case {'icetopo'}
                tmp(find(GroundingLine==0))=0;
                ttl=[', month ' int2str(t*12)];
              case {'PHL'}
              case {'SHICE_heatFluxtave'}
              case {'SHICE_fwFluxtave'}
                tmp=tmp*y2s/rho_ice;
            end
            mypcolor(tmp');
            thincolorbar
            title([fld{1} ttl])
        end
        for k=[1 7]
            for fld={'U','V','T','S'}
                fnm=[plotdir '/' fld{1} '.' myint2str(ts,10) '.data'];
                tmp=readbin(fnm,[Nx Ny],1,'real*4',k-1);
                subplot(3,4,n)
                n=n+1;
                switch fld{1}
                  case {'U'}
                    mypcolor(tmp');
                  case {'V'}
                    mypcolor(tmp');
                  case {'S'}
                    tmp(find(~mask(:,:,k)))=nan;
                    pcolor(tmp'); shading flat
                  case {'T'}
                    tmp(find(~mask(:,:,k)))=nan;
                    pcolor(tmp'); shading flat
                end
                thincolorbar
                title([fld{1} ' level ' int2str(k)])
            end
        end
        oldskip=skip;
	skip=input('Time steps forward (positive) or back (negative): ');
        if isempty(skip), skip=oldskip; end
        t=max(start_time+time_step,t+skip*time_step);
    end
end
% }}}
% {{{ PlotISSM:
if perform(org,'PlotISSM'),
    loaddata(org,'Parameters');
    loaddata(org,'RunCoupledMITgcmISSM');
    orient tall
    wysiwyg
    
    count=2;
    for t=(start_time+time_step):time_step:final_time,
        ts=round(t*y2s/MITgcmDeltaT);
        mask=readbin([plotdir '/hFacC.' myint2str(ts,10) '.data'],[Nx Ny Nz]);
        GroundingLine=sum(mask,3);
        clf
        n=1;

        %icetopo: 
        fnm=[plotdir '/icetopo.' myint2str(ts,10) '.data'];
        icetopo=readbin(fnm,[Nx Ny]);
        icetopo(find(GroundingLine==0))=0;

        
        %SHICE_fwFluxtave
        fnm=[plotdir '/SHICE_fwFluxtave.' myint2str(ts,10) '.data'];
        SHICE_fwFluxtave=readbin(fnm,[Nx Ny]);
        SHICE_fwFluxtave=SHICE_fwFluxtave*y2s/rho_ice;

        %U and V 7
        fnm=[plotdir '/U.' myint2str(ts,10) '.data'];
        U7=readbin(fnm,[Nx Ny],1,'real*4',7-1);
        fnm=[plotdir '/V.' myint2str(ts,10) '.data'];
        V7=readbin(fnm,[Nx Ny],1,'real*4',7-1);

        md.initialization.vx=U7(:);
        md.initialization.vy=V7(:);
        pos=find(md.mask.groundedice_levelset>0);
        md.initialization.vx(pos)=NaN;
        md.initialization.vy(pos)=NaN;

        expcontourlevelzero(md,md.results(count).TransientSolution(end).MaskGroundediceLevelset,0,'Exp/gl.exp');

        plotmodel(md,'data',icetopo(:),'data',SHICE_fwFluxtave(:),'data','quiver','scaling#3',2,...
                  'data',md.results(count).TransientSolution(end).Vel,...
                  'data',md.results(count).TransientSolution(end).Base,...
                  'data',md.results(count).TransientSolution(end).FloatingiceMeltingRate,...
                  'mask#1,2',md.mask.groundedice_levelset<=0,...
                  'mask#4,5,6',md.mask.ice_levelset<=0,...
                  'expdisp#all','Exp/gl.exp','expstyle#all','k-',...
                  'title','Ice Shelf Draft (m)',...
                  'title',{'Heat Flux from Ocean','(m/yr) of ice equivalent'},...
                  'title','Ocean Circulation (7th depth)',...
                  'title','Ice Velocity (m/yr)',...
                  'title','Grounding Line Position',...
                  'title',{'Ice Shelf Melting Rate','(m/yr) of ice equivalent'},...
                  'figposition','halfright','unit#all','km')

        pause	
        count=count+1;
    end
end
% }}}
% {{{ PlotGL:
if perform(org,'PlotGL'),
    loaddata(org,'Parameters');
    loaddata(org,'RunCoupledMITgcmISSM');

    count=2;
    for t=(start_time+time_step):time_step:final_time,
        ts=round(t*y2s/MITgcmDeltaT);
        mask=readbin([plotdir '/hFacC.' myint2str(ts,10) '.data'],[Nx Ny Nz]);
        GroundingLine=sum(mask,3);
        clf

        %icetopo: 
        fnm=[plotdir '/icetopo.' myint2str(ts,10) '.data'];        
        icetopo=readbin(fnm,[Nx Ny]);
        icetopo(find(GroundingLine==0))=0;

        %SHICE_fwFluxtave
        fnm=[plotdir '/SHICE_fwFluxtave.' myint2str(ts,10) '.data'];
        SHICE_fwFluxtave=readbin(fnm,[Nx Ny]);
        SHICE_fwFluxtave=SHICE_fwFluxtave*y2s/rho_ice;

        %U and V 7
        fnm=[plotdir '/U.' myint2str(ts,10) '.data'];
        U7=readbin(fnm,[Nx Ny],1,'real*4',7-1);
        fnm=[plotdir '/V.' myint2str(ts,10) '.data'];
        V7=readbin(fnm,[Nx Ny],1,'real*4',7-1);

        md.initialization.vx=U7(:);
        md.initialization.vy=V7(:);
        pos=find(md.mask.groundedice_levelset>0);
        md.initialization.vx(pos)=NaN;
        md.initialization.vy(pos)=NaN;
	
        expcontourlevelzero(md,md.results(count).TransientSolution(end).MaskGroundediceLevelset,0,'Exp/gl.exp');

        profile='./Exp/Profile5.exp';
        resolution=100;
        [elements,x,y,z,s,gl]=SectionValues(md,md.results(count).TransientSolution(end).MaskGroundediceLevelset,profile,resolution);
        [elements,x,y,z,s,ice]=SectionValues(md,md.mask.ice_levelset,profile,resolution);
        [elements,x,y,z,s,icetopo]=SectionValues(md,icetopo(:),profile,resolution);
        [elements,x,y,z,s,bathymetry]=SectionValues(md,md.geometry.bed,profile,resolution);
        [elements,x,y,z,s,surface]=SectionValues(md,md.results(count).TransientSolution(end).Surface,profile,resolution);
        [elements,x,y,z,s,base]=SectionValues(md,md.results(count).TransientSolution(end).Base,profile,resolution);

        pos=find(ice>0); icetopo(pos)=NaN; surface(pos)=NaN;base(pos)=NaN;
        %hold on;
        plot(s,icetopo,'o',s,bathymetry,s,surface,s,base,s,ice);
        legend('Topo','Bathymetry','Surface','Base','Ice');
        grid;
        pause;

	count=count+1;
    end
end
% }}}
% {{{ CheckBase: 

if perform(org,'CheckBase'),
    loaddata(org,'Parameters');
    loaddata(org,'RunCoupledMITgcmISSM');
    orient tall
    count=2;
    for t=(start_time+time_step):time_step:final_time,
			
        %retrieve contour:
		contours=contourlevelzero(md,md.results(count).TransientSolution(end).MaskGroundediceLevelset,0);
		[contours.lat,contours.long]=xy2ll(contours.x,contours.y,-1);
        count=count+1;

        %plot mitgcm draft:
        ts=round(t*y2s/MITgcmDeltaT);
        mask=readbin([plotdir '/hFacC.' myint2str(ts,10) '.data'],[Nx Ny Nz]);
        GroundingLine=sum(mask,3);
        XC=readbin([plotdir '/XC.data'],[Nx Ny]);
        YC=readbin([plotdir '/YC.data'],[Nx Ny]);
        clf
        fnm=[plotdir '/icetopo.' myint2str(ts,10) '.data'];
        tmp=readbin(fnm,[Nx Ny]);
        tmp(find(GroundingLine==0))=0;
        mypcolor(XC(:,1)',YC(1,:),tmp');
		caxis([-180 0]);
        thincolorbar
        title(['icetopo, month ' int2str(t*12)])
        hold on;

        %plot grounding line position: 
        plot(contours.long,contours.lat,'w-','linewidth',3);
		plot(XC',YC','k.');
        pause
    end
end

% }}}
%}
