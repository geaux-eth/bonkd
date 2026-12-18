import sys,json,numpy as np,cv2;sys.path.insert(0,'.')
from cutlib import *;from cut_hold import analyse,SRC
from PIL import Image
out={}
def make(rgb,key,target=584,edge_gu=1.6):
    a=alpha_from(rgb,thr=228,minblob=400)
    rgba=rgba_of(rgb,a);rgba,(ox,oy)=crop(rgba,2);rgb2=rgba[...,:3];a2=rgba[...,3]
    an=analyse(rgb2,a2)
    f=target/(an['feet']-an['crown'][1])
    return rgba,an,f
def finish(rgba,an,f,edge_gu=1.6):
    s=resize(rgba,f);k=180/((an['feet']-an['crown'][1])*f)
    e=edge_gu/k;s2=sticker(s,e);pad=int(e)+3
    P=lambda x,y:(x*f+pad,y*f+pad)
    cr=P(*an['crown']);ft=an['feet']*f+pad
    e1=P(*an['eyes'][0]);e2=P(*an['eyes'][1])
    import math
    mb=an['mbox'];m0=P(mb[0],mb[1]);m1=P(mb[2],mb[3])
    mouth=cv2.resize(an['mouth'].astype(np.uint8)*255,(s.shape[1],s.shape[0]),interpolation=cv2.INTER_AREA)
    mouth=np.pad(mouth,((pad,pad),(pad,pad)))
    info=dict(k=round(k,4),crown=[round(cr[0],1),round(cr[1])],feet=round(ft),
      eye=[round((e1[0]+e2[0])/2,1),round((e1[1]+e2[1])/2,1),round(math.hypot(e2[0]-e1[0],e2[1]-e1[1]),1),round(math.atan2(e2[1]-e1[1],e2[0]-e1[0]),3)],
      hole=[round(m0[0]),round(m0[1]),round(m1[0]),round(m1[1])])
    return s2,mouth,info
