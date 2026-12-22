"""Shared material math. Independent implementation of Moisan's periodic component.

Reference: https://helios2.mi.parisdescartes.fr/~moisan/p%2Bs/ (JMIV 2011).
Only boundary effects are reduced; this does not guarantee aesthetic tiling quality.
"""
import numpy as np

def periodic_component(array):
    h,w,c=array.shape
    boundary=np.zeros_like(array)
    boundary[0]=array[-1]-array[0];boundary[-1]=-boundary[0]
    boundary[:,0]+=array[:,-1]-array[:,0];boundary[:,-1]-=array[:,-1]-array[:,0]
    yy,xx=np.meshgrid(np.arange(h),np.arange(w),indexing='ij')
    divisor=2*np.cos(2*np.pi*xx/w)+2*np.cos(2*np.pi*yy/h)-4
    divisor[0,0]=1
    smooth=np.fft.fft2(boundary,axes=(0,1))/divisor[:,:,None]
    smooth[0,0]=0
    return array-np.fft.ifft2(smooth,axes=(0,1)).real
