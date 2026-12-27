# Extract the submitted initial ice sheet (month 1 of IceOcean1r) on its 1 km grid
import h5py,numpy as np,os
from scipy.io import savemat
W=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','')
with h5py.File(W+'submitted/IceOcean1r_COM_ice_ISSMMITgcm_1km_viscous.nc','r') as d:
    o={k:d[k][:].astype(float) for k in('x','y','groundedArea','iceVAF','iceVolume')}
    for k in ['iceThickness','upperSurface','lowerSurface','uMean','vMean','groundedMask','floatingMask']:
        a=d[k][0].astype(float); a[abs(a)>1e5]=np.nan; o[k]=a
        print(k,np.nanmin(a),np.nanmax(a),np.isnan(a).sum(), 'last ice col',np.where(np.isfinite(a).any(0))[0].max())
savemat(W+'data/submitted_t0.mat',o)
x,y=np.meshgrid(o['x'],o['y']); X=x/3e5; bed=np.maximum(-150-728.8*X**2+343.91*X**4-50.57*X**6+500/(1+np.exp(-2/4000*(y-64000)))+500/(1+np.exp(2/4000*(y-16000))),-720)
g=o['groundedMask']>.99; print('grounded base minus bed: max abs',np.nanmax(abs(o['lowerSurface']-bed)[g]),'mean',np.nanmean((o['lowerSurface']-bed)[g]))
f=(o['floatingMask']>.99); r=o['lowerSurface']+918/1028*o['iceThickness']; print('floating hydrostatic misfit 918/1028: max',np.nanmax(abs(r[f])),'with 917/1028.14',np.nanmax(abs(o['lowerSurface']+917/1028.14*o['iceThickness'])[f]))
