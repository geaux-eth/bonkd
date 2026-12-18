import sys;sys.path.insert(0,'.')
from cutlib import *
from PIL import Image
import numpy as np
T=Image.open('out/tree_raw.webp').convert('RGBA').rotate(90,expand=True)  # tip up
W,H=T.size;M=60
can=Image.new('RGBA',(W+2*M,H+2*M+40),(0,0,0,0));can.alpha_composite(T,(M,M+40))
def put(name,x,y,sz,u,v):
    D=Image.open('out/dc_%s.webp'%name).convert('RGBA');r=D.width/D.height
    w,h=(sz,int(sz/r)) if r>=1 else (int(sz*r),sz);D=D.resize((w,h),Image.LANCZOS)
    can.alpha_composite(D,(int(M+x-u*w),int(M+40+y-v*h)))
print(W,H)
put('gift',70,170,44,.5,.05)
put('cane',140,140,50,.38,.05)
put('orn_r',58,245,58,.5,.03)
put('orn_b',150,262,48,.5,.03)
put('orn_r',96,92,34,.5,.03)
put('star',W/2-3,26,84,.5,.96)
a=np.array(can);rgba,_=crop(a,2)
f=128/rgba.shape[1];rgba=resize(rgba,f)
out=sticker(rgba,1.6*128/40)
save(out,'out/x_tree2.webp');Image.fromarray(out).save('/tmp/xt.png');print(out.shape)
al=out[...,3]>128;ys,xs=np.where(al)
for yy in range(0,40,4):
    row=np.where(al[yy])[0]
    if len(row):print(yy,row.min(),row.max())
