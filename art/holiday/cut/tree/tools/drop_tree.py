import sys;sys.path.insert(0,'.')
from cutlib import *
from PIL import Image
import numpy as np
SQ=float(sys.argv[1]) if len(sys.argv)>1 else .7
T=Image.open('out/tree_raw.webp').convert('RGBA').rotate(90,expand=True)  # tip up
T=T.resize((T.width,int(T.height*SQ)),Image.LANCZOS)  # the flying-tree art is long; squash it to a tree's shape
W,H=T.size;M=70
can=Image.new('RGBA',(W+2*M,H+2*M+40),(0,0,0,0));can.alpha_composite(T,(M,M+40))
D=Image.open('out/dc_star.webp').convert('RGBA');sz=96;r=D.width/D.height;w,h=int(sz*min(1,r)),int(sz/max(1,r))
D=D.resize((w,h),Image.LANCZOS);can.alpha_composite(D,(int(M+W/2-3-.5*w),int(M+40+22-.96*h)))
a=np.array(can);rgba,_=crop(a,2)
f=128/rgba.shape[1];rgba=resize(rgba,f)
out=sticker(rgba,1.6*128/50)
save(out,'out/x_tree2.webp');Image.fromarray(out).save('/tmp/xt.png');print(out.shape)
al=out[...,3]>128
for yy in range(0,48,4):
    row=np.where(al[yy])[0]
    if len(row):print(yy,row.min(),row.max())
