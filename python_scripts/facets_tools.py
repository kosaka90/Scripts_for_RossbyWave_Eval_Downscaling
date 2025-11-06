#functions  by KSA for HighResMIP analysis
import sys
import matplotlib.pyplot as plt

sys.path.append("/global/common/software/m1867/python/ksa_env")
from ks_pkg import ksa_functions as ksf #use RMSE, etc

from netCDF4 import Dataset, MFDataset

from cartopy.mpl.gridliner import LONGITUDE_FORMATTER, LATITUDE_FORMATTER
from cartopy import crs as ccrs, feature as cfeature
import matplotlib.ticker as mticker

import numpy as np

import xarray as xr

import socket

system_name =socket.gethostbyaddr(socket.gethostname())[0]
print("logged on " + system_name)

if('ucar' in system_name):
    griddir = '/glade/work/ksa/FACETS/DCA/gridmaps'
else:
    griddir = '/global/cfs/cdirs/m2637/ksa/gridmaps'
    
def plot_boundary_points(ax, lon_hr_bnd, lat_hr_bnd, lon_lr_bnd, lat_lr_bnd, proj, color='gray', alpha=0.3):
    """
    Plot high-resolution and low-resolution boundary points on a map.
    
    Parameters:
    -----------
    ax : matplotlib.axes: The axis object to plot on
    lon_hr_bnd : numpy.ndarray: Longitude coordinates of high-resolution boundary
    lat_hr_bnd : numpy.ndarray: Latitude coordinates of high-resolution boundary
    lon_lr_bnd : numpy.ndarray: Longitude coordinates of low-resolution boundary
    lat_lr_bnd : numpy.ndarray: Latitude coordinates of low-resolution boundary
    proj : cartopy.crs: Map projection for transform
    color : str, optional, Color of the boundary points
    alpha : float, optional, Alpha value for transparency
    """
    _ = ax.plot(lon_hr_bnd, lat_hr_bnd, '.', color=color, alpha=alpha, transform=proj)
    _ = ax.plot(lon_lr_bnd, lat_lr_bnd, '.', color=color, alpha=alpha, transform=proj)
    
def get_gridlatlon(gridname, numpyarray = True):
    infile = (gridname + '_grid.nc')
    
    fgrid = xr.open_dataset(griddir + '/' + infile)

    if(numpyarray):
        lat = fgrid['lat'].data
        lon = fgrid['lon'].data
    else:
        lat = fgrid['lat']
        lon = fgrid['lon']
    
    fgrid.close()
    del fgrid
    
    return lat, lon 

def plot_source_regions(ax, src_list, src_dic, dataproj):
    """
    Plot source regions as rectangles on the map.
    
    Parameters:
    ----------
    ax : matplotlib axis. The axis object to plot on
    src_list : list. List of source region names
    src_dic : dict. Dictionary containing region boundaries
    dataproj : cartopy projection. Projection for the data
    """
    for src_region in src_list:        
        pminlat = src_dic[src_region]['pminlat']
        pmaxlat = src_dic[src_region]['pmaxlat']
        pminlon = src_dic[src_region]['pminlon']
        pmaxlon = src_dic[src_region]['pmaxlon']
        _ = ax.plot([pminlon, pmaxlon, pmaxlon, pminlon, pminlon], 
                    [pminlat, pminlat, pmaxlat, pmaxlat, pminlat],
                    color='k', linewidth=1.2, transform=dataproj)
        
# Create a function to plot the regional model domain boundaries
def plot_domain_boundaries(ax, xlat, xlon, dataproj, lcolor='gray', lwide=1.0, lstyle='--'):
    """
    Plot regional model domain boundaries as dashed lines on the map.
    
    Parameters:
    ----------
    ax : matplotlib axis, The axis object to plot on
    xlat : numpy.ndarray, Latitude coordinates of the domain
    xlon : numpy.ndarray, Longitude coordinates of the domain
    dataproj : cartopy projection, Projection for the data
    """
    _=ax.plot(xlon[0,:], xlat[0,:], linestyle=lstyle, color=lcolor, linewidth=lwide, transform=dataproj)
    _=ax.plot(xlon[-1,:], xlat[-1,:], linestyle=lstyle, color=lcolor, linewidth=lwide, transform=dataproj)
    _=ax.plot(xlon[:,0], xlat[:,0], linestyle=lstyle, color=lcolor, linewidth=lwide, transform=dataproj)
    _=ax.plot(xlon[:,-1], xlat[:,-1], linestyle=lstyle, color=lcolor, linewidth=lwide, transform=dataproj)

def make_pcolor_dca(fig,iax, ix, iy, iplot,mapproj,
                     icmap='turbo', 
                     pvmin=None, pvmax=None, punits=None, 
                     lonmin=0, lonmax=360, latmin=-90, latmax=90, latticks=np.array([]),lonticks=np.array([])):
    #pcolormesh with catropy functions for a single variable plus 
    #filling the outside of the regional model domain
    
    pcm = iax.pcolormesh( ix, iy, iplot, transform=mapproj,shading ='nearest',\
                        vmin=pvmin,vmax=pvmax,cmap = icmap,rasterized=True)

    add_gl_dca(iax,latticks=latticks,lonticks=lonticks)
    
    adjust_mapplot(iax,lonmin, lonmax, latmin, latmax,mapproj)
   
    return pcm
        
def correct_lon(ilon):

    changed = False

    if(ilon < -360):
        olon = ilon + 360
        changed = True
    elif(ilon < 0):
        olon = ilon + 360
        changed = True
    else:
        olon = ilon

    if(ilon > 360):
        olon = ilon - 360
        changed = True
    
    return olon, changed

def do_plot_ray(plon,plat,src_origin,pminlon,pmaxlon):
    #filter rays that do not reach N.America
    ianswer = True
    if(src_origin == 'lat15.0_lon150.0'):
        if ((np.max(plon) < 240 ) or
            (any(plat < 10) ) or
            (any(plon < pminlon)) or
            (any(plon > (360+ pminlon) )) or
            (plon[0] > pmaxlon )): 
                ianswer = False
    elif(src_origin == 'lat0.0_lon90.0'):
        if(any(plon > (360+ pminlon)) or 
           (np.max(plon) < 240 ) or
           (np.max(plat) < 25 ) or
           (any(plat < -10)) ):
            ianswer = False
    elif(src_origin == 'lat0.0_lon210.0') or (src_origin == 'lat10.0_lon200.0'):
        if ((np.max(plon) < 240 ) or
            (any(plon < pminlon)) or
            (any(plat < 0))):  #(any(plon > (360+ pminlon)))
            ianswer = False
            
    return ianswer     

def get_swpoint_wavesrc(src_region):
    if(src_region == 'WPacific'):    
        #southwest corner coordinate, used in the file name
        lat0_str = '5.0' 
        lon0_str = '110.0' 

    elif(src_region == 'EPacific'): 
        lat0_str = '10.0'
        lon0_str = '200.0' 

    elif(src_region == 'IndianMonsoon'): 
        lat0_str = '10.0'
        lon0_str = '60.0' 

    elif(src_region == 'NPacific'): 
        lat0_str = '40.0'
        lon0_str = '165.0' 

    elif(src_region == 'Tibet'): 
        lat0_str = '26.0'
        lon0_str = '80.0' 

    return lat0_str, lon0_str

def get_basepoint_wavesrc(src_region):
    base_lat = None
    base_lon = None
    
    if(src_region == 'east_pacific_Li2019'):
        base_lat   = 30  
        base_lon   = -140  
    elif('WPacific' in src_region):    
        #center point coordinate
        base_lat = 15.0  
        base_lon = 132.0
    elif('EPacific' in src_region): 
        base_lat = 22.0  
        base_lon = 222.0
        #200 - 245 degE
    elif('IndianMonsoon' in src_region): 
        base_lat = 20.0  
        base_lon = 75.0
    elif('NPacific' in src_region): 
        base_lat = 50.0  
        base_lon = 185.0
        #165 - 205 degE
    elif('Tibet' in src_region): 
        base_lat = 33.0  
        base_lon = 95.0
    elif('RedSea' in src_region): 
        base_lat = 22.5  
        base_lon = 32.5
    elif('CaspianSea' in src_region): 
        base_lat = 42.5  
        base_lon = 47.5
    elif('EAsiaMonsoon' in src_region): 
        base_lat = 32.5  
        base_lon = 125.0

    return base_lat, base_lon

def get_grid_bound(infile, modelname):
    ncf = Dataset(infile)
    
    if('wrf' in modelname) or ('dca' in modelname):
        xlat = ncf['XLAT'][0,:,:].filled()
        xlon = ncf['XLONG'][0,:,:].filled()
    elif('regcm' in modelname):
        xlat = ncf['xlat'][:,:].filled()
        xlon = ncf['xlon'][:,:].filled()
    
    ncf.close()
    del ncf
    #"sanitize" the longitude 
    #https://stackoverflow.com/a/67759717/20647995
    xlon = np.where(xlon < 0.0, xlon+360, xlon)  
    
    outdic = {}
    outdic['xlon'] = xlon
    outdic['xlat'] = xlat
        
    return outdic

def get_grid_bound_cordex(infile):
    ncf = Dataset(infile)
    
    xlat = ncf['lat'][:,:].filled()
    xlon = ncf['lon'][:,:].filled()
     
    ncf.close()
    del ncf
    #"sanitize" the longitude 
    #https://stackoverflow.com/a/67759717/20647995
    xlon = np.where(xlon < 0.0, xlon+360, xlon)  
    
    outdic = {}
    outdic['xlon'] = xlon
    outdic['xlat'] = xlat
        
    return outdic

def get_mpas_vrbound(infile):
    #the input file is created by ncl script get_boundary_gridpts.ncl
    ncf = Dataset(infile)
    lat_hr_bnd = ncf['lat_hr_bnd'][:].filled()
    lon_hr_bnd = ncf['lon_hr_bnd'][:].filled()
    lat_lr_bnd = ncf['lat_lr_bnd'][:].filled()
    lon_lr_bnd = ncf['lon_lr_bnd'][:].filled()
    ncf.close()
    del ncf
    
    outdic = {}
    outdic['lat_hr_bnd'] = lat_hr_bnd
    outdic['lon_hr_bnd'] = lon_hr_bnd
    outdic['lat_lr_bnd'] = lat_lr_bnd
    outdic['lon_lr_bnd'] = lon_lr_bnd
    
    return outdic

def make_contour_dca(fig,iax, ix, iy, iplot,mapproj,
                     icmap='turbo', 
                     clevs=None,punits=None, 
                     lonmin=0, lonmax=360, latmin=-90, latmax=90,latticks=np.array([]),lonticks=np.array([])):
   
    if(clevs is None):
        ctf = iax.contourf( ix, iy, iplot, transform=mapproj,
                            cmap = icmap)    
    else:
        print('using preset contour levels')
        ctf = iax.contourf( ix, iy, iplot, transform=mapproj,
                            levels=clevs,cmap = icmap,extend='both')

    add_gl_dca(iax,latticks=latticks,lonticks=lonticks)
    
    adjust_mapplot(iax,lonmin, lonmax, latmin, latmax,mapproj)
        
    return ctf
    
def adjust_mapplot(iax,lonmin, lonmax, latmin, latmax,dataproj):
    _ = iax.coastlines(linewidth=0.5)
    _ = iax.add_feature(cfeature.BORDERS, linewidth=0.5)
    _ = iax.set_extent([lonmin, lonmax, latmin, latmax],crs=dataproj)
    _ = iax.coastlines()
    _ = iax.add_feature(cfeature.BORDERS, linewidth=0.3, edgecolor='brown')
    _ =iax.set_aspect('equal')

def add_gl_dca(iax,latticks=np.array([]),lonticks=np.array([])):
    gl = iax.gridlines(crs=ccrs.PlateCarree(), draw_labels=True,
                  linewidth=0.8, color='darkgray', alpha=0.5, linestyle='--')
    gl.xformatter = LONGITUDE_FORMATTER
    gl.yformatter = LATITUDE_FORMATTER
    gl.top_labels = False
    gl.right_labels = False

    if latticks.any():
        gl.ylocator = mticker.FixedLocator(latticks)
    if lonticks.any():
        gl.xlocator = mticker.FixedLocator(lonticks)
    
    return gl

def get_figsize(targetarea):
    fwide = 12
    fhgt = 10 

    if (targetarea == 'ContNAmerica'):
        fwide = 8
        fhgt = 6 


    return fwide,fhgt

def get_latlon_plot(targetarea, lat, lon):
    centLong = 0
    stlat = 0
    edlat = len(lat)
    stlon = 0
    edlon = len(lon)

    lonticks = np.array([])
    latticks = np.array([])
    lonmin = np.nan
    lonmax = np.nan
    latmin = np.nan
    latmax = np.nan
    latplot = lat
    lonplot = lon
    plotproj = ''
        
    latlon_fig_dic = {}
    
    if (targetarea == 'global'):
        lonticks = np.array([-180, -120,-60, 0, 60, 120, 180])
        latticks = np.array([-20, 0, 20, 40, 60])
        lonmin = -180
        lonmax = 180
        latmin = -30
        latmax = 80
        centLong = -97.0
        plotproj = ccrs.PlateCarree(central_longitude=centLong) 
        
    elif (targetarea == 'NH'):
        lonticks = np.array([-180, -120,-60, 0, 60, 120, 180])
        latticks = np.array([20,  40,  60])
        lonmin = -180
        lonmax = 180
        latmin = 0
        latmax = 80
        centLong = -97.0
        plotproj = ccrs.PlateCarree(central_longitude=centLong) 
        
    elif (targetarea == 'N.America')  or (targetarea == 'NAmerica'):
        #follow Wvec_cor_region.ncl
        lonticks = np.array([-150, -120, -90, -60])
        latticks = np.array([15, 30, 45, 60])
        lonmin = -170
        lonmax = -50
        latmin = 15
        latmax = 75
        centLong = -97.0
        plotproj = ccrs.AlbersEqualArea(central_longitude=centLong) 

    elif (targetarea == 'ContNAmerica'):
        #follow Wvec_cor_region.ncl
        lonticks = np.array([-120, -100, -80])
        latticks = np.array([30, 40, 50])
        lonmin = -125
        lonmax = -70
        latmin = 25
        latmax = 60
        centLong = -97.0
        plotproj = ccrs.AlbersEqualArea(central_longitude=centLong, central_latitude=35)

    elif(targetarea == 'NACORDEX') :
        centLong = -97.0 #-100.0 #-98.0 causes contourf not plotting negative values
        #https://github.com/SciTools/cartopy/issues/2336
        plotproj = ccrs.AlbersEqualArea(central_longitude=centLong)
        lonmin = -165
        lonmax = -30
        #lonmin = -180
        #lonmax = -10
        latmin = 0
        latmax = 80
        lonticks = np.array([-150, -120, -90, -60])
        latticks = np.array([0, 15, 30, 45, 60])
        lon_adj = np.copy(lon)
        lon_adj[lon_adj > 180] -= 360
        stlat = ksf.find_nearest(lat,latmin)
        edlat = ksf.find_nearest(lat,latmax)
        stlon = ksf.find_nearest(lon_adj,lonmin)
        edlon = ksf.find_nearest(lon_adj,lonmax)
        latplot = np.copy(lat[stlat:edlat+1])
        lonplot = np.copy(lon_adj[stlon:edlon+1])
        #lonplot[lonplot > 180] -= 360
        
    
    #group output into a dictionary
    latlon_fig_dic['latmin'] = latmin
    latlon_fig_dic['latmax'] = latmax
    latlon_fig_dic['lonmin'] = lonmin
    latlon_fig_dic['lonmax'] = lonmax
    latlon_fig_dic['latticks'] = latticks
    latlon_fig_dic['lonticks'] = lonticks
    latlon_fig_dic['latplot'] = latplot
    latlon_fig_dic['lonplot'] = lonplot
    latlon_fig_dic['stlat'] = stlat
    latlon_fig_dic['edlat'] = edlat
    latlon_fig_dic['stlon'] = stlon
    latlon_fig_dic['edlon'] = edlon
    latlon_fig_dic['centLong'] = centLong
    latlon_fig_dic['plotproj'] = plotproj
    
    return latlon_fig_dic

def resname_to_km(gridname):
    #input:
    #ires : grid spacing in km
    igrid = ''
    if(gridname ==  'NAM-11'):
        igrid = '12'
    elif(gridname == 'NAM-22'):
        igrid = '25'
    elif(gridname == 'NAM-44'):
        igrid = '50'
    elif(gridname == 'ERAI_g4'):
        igrid = '80'
    elif(gridname == 'MPI-ESM-LR'):
        igrid = '210'
    elif(gridname == 'mp137218a'):
        igrid = '25'
        
    return igrid

def reskm_to_nam(ires):
    #input:
    #ires : grid spacing in km
    namgrid = ''
    if(ires == '12'):
        namgrid = 'NAM-11'
    elif(ires == '25'):
        namgrid = 'NAM-22'
    elif(ires == '50'):
        namgrid = 'NAM-44'
    elif(ires == '79'):
        namgrid = 'ERAI_g4'
        
    return namgrid

def reskm_to_cammpascase(ires,iexp):
    #input:
    #ires : grid spacing in km
    #iexp: experience name (eval or rcp85)
    icase = 'none'
    if('eval' in iexp):
        if(ires == '12'):
            icase = 'mp12-46a_prod02zm_FA54'
        elif(ires == '25'):
            icase = 'mp137218a_prod05_FA54'
        elif(ires == '50'):
            icase = 'mp34306a_prod05_FA54'
        elif(ires == '120'):
            icase = 'mp120a_prod05_FA54'
        elif(ires == '240'):
            icase = 'mp240a_prod05b_FA54'
        
    elif(iexp == 'rcp85'):
        if(ires == '12'):
            icase = 'mp12-46a_rcp85prod01zm_FA54'
        elif(ires == '25'):
            icase = 'mp137218a_rcp85prod01_FA54'
        elif(ires == '50'):
            icase = 'mp34306a_rcp85prod01_FA54'
        elif(ires == '120'):
            icase = 'mp120a_rcp85prod01_FA54'
        elif(ires == '240'):
            icase = 'mp240a_rcp85prod01_FA54'
            
    return icase

def interp_pres(xin,xout,yin,interpdim): # Function is compiled and runs in machine code
    
    #get the dimension sizes of x and y
    vdims = yin.shape
    nvdims = len(vdims)
    ny = vdims[interpdim+1]
    nx = vdims[interpdim+2]
    
    yout = np.zeros((ny,nx))*np.nan

    for i in range(ny):
        for j in range(nx):
            ixin = xin[0,:,i,j]
            iyin  = yin[0,:,i,j]
            yout[i,j] = np.interp(xout, ixin, iyin, left=np.nan,  right=np.nan) #numba does not support left= and right=options

    return yout

#def check_postprocess(longname):
    
    
    
def get_shortname(longname):
    #function to get short name from the casename (longname)
    if(longname == 'mp240a_prod05b_FA54'):
        shortname = 'UR240-eval'
        
    elif(longname == 'mp240a_rcp85prod01_FA54'):
        shortname = 'UR240-rcp85'
        
    elif(longname == 'mp120a_prod05_FA54'):
        shortname = 'UR120-eval'
        
    elif(longname == 'mp120a_rcp85prod01_FA54') :
        shortname = 'UR120-rcp85'
        
    elif(longname == 'mp34306a_prod05_FA54') :
        shortname = 'VR50-200-eval'
        
    elif(longname == 'mp34306a_rcp85prod01_FA54'):
        shortname = 'VR50-200-rcp85'
        
    elif(longname == 'mp137218a_prod05_FA54'):
        shortname = 'VR25-100-eval'
    
    elif(longname == 'mp137218a_rcp85prod01_FA54'):
        shortname = 'VR25-100-rcp85'
    
    elif(longname == 'mp12-46a_prod02zm_FA54'):
        shortname = 'VR12-46-eval'
    
    elif(longname == 'mp12-46a_rcp85prod01zm_FA54'):
        shortname = 'VR12-46-rcp85'
        
    elif(longname == 'mpi-esm-lr_hist'):
        shortname = 'MPI-hist'
        
    elif(longname == 'mpi-esm-lr_rcp85'):
        shortname = 'MPI-rcp85'
        
    elif(longname == 'cam54-mpas4-remap') :
        shortname = 'VR25-100_remapx2'
        
    else:
        shortname = longname
        
    return shortname



def get_caseres(casename):
        
    if('mp240a' in casename) or ('UR240' in casename):
        ires = 'UR240'
        
    elif('mp120a' in casename) or ('UR120' in casename):
        ires = 'UR120'
        
    elif('mp34306a' in casename) or ('VR50-200' in casename):
        ires = 'VR50-200'
        
    elif('mp137218a' in casename) or ('VR25-100' in casename):
        ires = 'VR25-100'
        
    elif('mp12-46a' in casename) or ('VR12-46' in casename):
        ires = 'VR12-46'
        
    elif('mpi' in casename):
        ires = 'MPI-ESM-LR'
        
    elif('wrf' in casename) or ('regcm4' in casename):
        ires = 'NAM-22'

    elif('ERAI' in casename):
        ires = 'ERAI_g4'
    else:
        ires = casename
        
    return ires


def get_domainfile(longname):
        
    if('mp240a' in longname):
        domainfile = '/global/cfs/cdirs/m1867/MPASinput/mp240a/domain.lnd.mp240a_tx0.1v2.190128.nc'
        
    elif('mp120a' in longname):
        domainfile = '/global/cfs/cdirs/m1867/MPASinput/mp120a/domain.lnd.mp120a_tx0.1v2.180808.nc'
        
    elif('mp34306a' in longname):
        domainfile = '/global/cfs/cdirs/m2645/MPAS/FACETS_50-200km/domain.lnd.mp34306a_tx0.1v2.180719.nc'
        
    elif('mp137218a' in longname) :
        domainfile = '/global/cfs/cdirs/m2645/MPAS/FACETS_25-100km/domain.lnd.mp137218a_tx0.1v2.180803.nc'
        
    elif('mp12-46a' in longname) :
        domainfile= '/global/cfs/cdirs/m2645/MPAS/FACETS_12-46km/domain.lnd.FACETS_12-46km_tx0.1v2.180823.nc'
        
    elif('mpi' in longname) :
        domainfile= '/global/cfs/cdirs/m2645/MPAS/FACETS_12-46km/domain.lnd.FACETS_12-46km_tx0.1v2.180823.nc'
        
    else:
        domainfile = 'None'
        
    return domainfile

def get_facetsinfo(longname):
    facetsinfo = {}
    
    #default resolutions to be remapped
    if('mp240a' in longname):
        facetsinfo['namgrid'] = 'NAM-176i'
        facetsinfo['rawgrid'] = 'mp240a'
        
    elif('mp120a' in longname):
        facetsinfo['namgrid'] = 'NAM-88i'
        facetsinfo['rawgrid'] = 'mp120a'
        
    elif('mp34306a' in longname):
        facetsinfo['namgrid'] = 'NAM-44i'
        facetsinfo['rawgrid'] = 'mp34306a'
        
    elif('mp137218a' in longname) :
        facetsinfo['namgrid'] = 'NAM-22i'
        facetsinfo['rawgrid'] = 'mp137218a'
        
    elif('mp12-46a' in longname) :
        facetsinfo['namgrid'] = 'NAM-11i'
        facetsinfo['rawgrid'] = 'mp12-46a'
    
    elif('wrf_NAM-22' in longname) :
        facetsinfo['namgrid'] = 'NAM-22i'
        facetsinfo['rawgrid'] = 'NAM-22'
        
    elif('cam54-mpas4-remap' in longname) :
        facetsinfo['namgrid'] = 'wrf_NAM-22'
        facetsinfo['rawgrid'] = 'NAM-22i'
        
    else:
        facetsinfo['namgrid'] = 'None'
        
    
    #experiments for PNNL DataHub
    if('rcp85' in longname):
        facetsinfo['exp_datahub'] = 'Future'
        facetsinfo['exp_facets'] = 'rcp85'
        facetsinfo['forcing'] = 'ERA-Int-MPI-ESM-LR'
    elif('hist' in longname):
        facetsinfo['exp_datahub'] = 'Historical'
        facetsinfo['exp_facets'] = 'hist'
        facetsinfo['forcing'] = 'MPI-ESM-LR'
    else:
        facetsinfo['exp_datahub'] = 'Historical'
        facetsinfo['exp_facets'] = 'eval'
        facetsinfo['forcing'] = 'ERA-Int'
    
    
    return facetsinfo

def get_casecolor(casename):
    #https://matplotlib.org/stable/gallery/color/named_colors.html
        
    if('mp240a' in casename) or ('UR240' in casename):
        icolor = 'red'
        
    elif('mp120a' in casename) or ('UR120' in casename):
        icolor = 'orange'
        
    elif('mp34306a' in casename) or ('VR50-200' in casename):
        icolor = 'cyan'
        
    elif('mp137218a' in casename) or ('VR25-100' in casename):
        icolor = 'royalblue'
        
    elif('mp12-46a' in casename) or ('VR12-46' in casename):
        icolor = 'darkviolet'
        
    elif('cam54-mpas4' in casename):
        icolor = 'blue'
        
    elif('wrf' in casename):
        icolor = 'darkgreen'
        
    elif('regcm' in casename.lower()):
        icolor = 'limegreen'
        
    elif('ERA5' in casename):
        icolor = 'gray'
        
    else:
        icolor = 'black'
        
    return icolor

def get_linetype(longname):
    #https://matplotlib.org/stable/gallery/color/named_colors.html
        
    if('mp240a' in longname) or ('mp120a' in longname):
        iline = '--'
    else:
        iline = '-'
        
    return iline


def get_facets_st_yr(longname):
    #return the first year of processed archive
    styr = 0
    
    if('mp12-46a' in longname):
        if('rcp85' in longname):
            styr = 2090
        else:
            styr = 2000
    else:
        if('rcp85' in longname):
            styr = 2079
        else:
            styr = 1989
        
    return styr

def get_facets_ed_yr(longname):
    #return the last year of processed archive
    edyr = 0
    
    if('rcp85' in longname):
        edyr = 2100
    else:
        edyr = 2010
    
    return edyr