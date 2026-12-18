import sys,json,math;sys.path.insert(0,'/home/claude/work/tree')
from cutlib import *
from cut_hold import analyse
import numpy as np
from scipy import ndimage as nd
H='/home/claude/bonkd/art/holiday/';O='out/';INFO=json.load(open(O+'info.json'))
rgb=load(H+'b2_todd_kneel.png');Hh,Ww=rgb.shape[:2];i=0;K=.41
for rr in range(2):
  for cc in range(3):
    cell=rgb[rr*Hh//2:(rr+1)*Hh//2,cc*Ww//3:(cc+1)*Ww//3]
    al=alpha_from(cell,thr=228,minblob=400);rgba,_=crop(rgba_of(cell,al),2)
    an=analyse(rgba[...,:3],rgba[...,3]);e=an['eyes']
    ep=1.6/K;s2=sticker(rgba,ep);pad=int(ep)+3
    if i==0:e=[(165-16,82-16),(213-16,78-16)]  # measured by hand (the glass fooled the eye finder); offsets from the old padding
    ed=math.hypot(e[1][0]-e[0][0],e[1][1]-e[0][1])
    rgb2=rgba[...,:3].astype(int);red=(rgb2[...,0]>170)&(rgb2[...,1]<70)&(rgb2[...,2]<70)&(rgba[...,3]>0)
    red[:int(rgba.shape[0]*.55)]=0;lab,n=nd.label(red);pl=None
    if n:
        sz=nd.sum(red,lab,range(1,n+1));j=int(np.argmax(sz))+1;ys,xs=np.where(lab==j);pl=[float(xs.min()+pad),float(xs.max()+pad),float(ys.max()+pad)]
    INFO['kneel_%d'%i]=dict(k=K,crown=[round(an['crown'][0]+pad,1),int(an['crown'][1]+pad)],feet=int(an['feet']+pad),
      eye=[round((e[0][0]+e[1][0])/2+pad,1),round((e[0][1]+e[1][1])/2+pad,1),round(ed,1),round(math.atan2(e[1][1]-e[0][1],e[1][0]-e[0][0]),3)],plate=pl)
    save(s2,O+'c_todd_kneel_%d.webp'%i);print(i,INFO['kneel_%d'%i]);i+=1
json.dump(INFO,open(O+'info.json','w'),indent=1,default=float)
