import sys,json,math;sys.path.insert(0,'/home/claude/work/tree')
from cutlib import *
from cut_hold import analyse
from cut_fx import comps,cut
import numpy as np
from PIL import Image
from scipy import ndimage as nd
H='/home/claude/bonkd/art/holiday/';O='out/';INFO={}
def fit(r,m):
    f=m/max(r.shape[:2]);return resize(r,f) if f<1 else r
# A. milk & cookies drop / store icon
rgb=load(H+'b1_milk_cookies.png');a,cs=comps(rgb,5000);c=max(cs,key=lambda c:c[0]);r=cut(rgb,c[5],c[1:5]);r=resize(r,150/r.shape[1]);save(sticker(r,1.6*150/48),O+'x_milk.webp')
plate_ic=r  # for the plate left on the ground
# B. Todd kneel sheet (2x3), scaled by eye distance to the tree hold's (18.55 game units between the eyes)
rgb=load(H+'b2_todd_kneel.png');Hh,Ww=rgb.shape[:2];i=0
for rr in range(2):
  for cc in range(3):
    cell=rgb[rr*Hh//2:(rr+1)*Hh//2,cc*Ww//3:(cc+1)*Ww//3]
    al=alpha_from(cell,thr=228,minblob=400);rgba,_=crop(rgba_of(cell,al),2)
    an=analyse(rgba[...,:3],rgba[...,3]);e=an['eyes'];ed=math.hypot(e[1][0]-e[0][0],e[1][1]-e[0][1])
    k=18.55/ed;ep=1.6/k;s2=sticker(rgba,ep);pad=int(ep)+3
    # the plate: the biggest red blob in the bottom 40%
    rgb2=rgba[...,:3].astype(int);red=(rgb2[...,0]>170)&(rgb2[...,1]<70)&(rgb2[...,2]<70)&(rgba[...,3]>0)
    red[:int(rgba.shape[0]*.55)]=0;lab,n=nd.label(red);pl=None
    if n:
        sz=nd.sum(red,lab,range(1,n+1));j=int(np.argmax(sz))+1;ys,xs=np.where(lab==j);pl=[float(xs.min()+pad),float(xs.max()+pad),float(ys.max()+pad)]
    INFO['kneel_%d'%i]=dict(k=round(k,4),crown=[round(an['crown'][0]+pad,1),int(an['crown'][1]+pad)],feet=int(an['feet']+pad),
      eye=[round((e[0][0]+e[1][0])/2+pad,1),round((e[0][1]+e[1][1])/2+pad,1),round(ed,1),round(math.atan2(e[1][1]-e[0][1],e[1][0]-e[0][0]),3)],plate=pl)
    save(s2,O+'c_todd_kneel_%d.webp'%i);i+=1
# C. Grumble HUH (still), sticker like his other poses
rgb=load(H+'b3_grumble_huh.png');al=alpha_from(rgb,thr=228,minblob=400);rgba,_=crop(rgba_of(rgb,al),2)
f=600/max(rgba.shape[:2]);rgba=resize(rgba,f)
# snap the body green to Grumble green (206,248,162) where it is close
px=rgba[...,:3].astype(int);d=np.abs(px-np.array([206,248,162])).sum(2);m=(d<60)&(rgba[...,3]>200);rgba[...,:3][m]=[206,248,162]
s2=sticker(rgba,6);save(s2,O+'c_grum_huh.webp');Image.fromarray(s2).save('/tmp/huh.png')
# D. Franky Santa (v3): frames 1,2,4,5,6 (frame 3 raises the wrong fist, user)
rgb=load(H+'b8_franky_santa_v3.png');Hh,Ww=rgb.shape[:2];j=0
for idx in [0,1,3,4,5]:
    rr,cc=idx//3,idx%3;cell=rgb[rr*Hh//2:(rr+1)*Hh//2,cc*Ww//3:(cc+1)*Ww//3]
    al=alpha_from(cell,thr=228,minblob=600);rgba=rgba_of(cell,al)
    s2=sticker(rgba,7);save(s2,O+'fs_%d.webp'%j);j+=1
# E. reindeer v4 (already cut + aligned on the head)
for i in range(6):
    r=np.array(Image.open('/home/claude/work/holiday/rd4/r4_%d.png'%i).convert('RGBA'));save(r,O+'rd_%d.webp'%i)
# F. blizzard plate
im=Image.open(H+'gemini/blizzard_plate_v2.png').convert('RGB');im.save(O+'sb_milk.webp',quality=86,method=6)
# G. pieces: biggest part only (the user doesn't want the little effect marks), except the snowball keeps its trail
rgb=load(H+'gemini/pieces_v2.png');Hh,Ww=rgb.shape[:2];j=0
for idx in range(6):
    rr,cc=idx//3,idx%3;cell=rgb[rr*Hh//2:(rr+1)*Hh//2,cc*Ww//3:(cc+1)*Ww//3]
    a,cs=comps(cell,40);cs.sort(key=lambda c:-c[0])
    if idx==5: keep=[c for c in cs if c[0]>40]
    else: keep=cs[:1]
    m=np.zeros(a.shape,bool)
    for c in keep:m|=c[5]
    rgba,_=crop(rgba_of(cell,(m*255).astype(np.uint8)),2);save(fit(rgba,256),O+'sp_milk%d.webp'%j);j+=1
# H. the user's shout lettering
rgb=load(H+'gemini/shout_milk_cookies.png');al=alpha_from(rgb,thr=232,minblob=30);rgba,_=crop(rgba_of(rgb,al),2);save(fit(rgba,1000),O+'ss_milk.webp')
# I. sleigh silhouettes
for i in range(6):
    r=np.array(Image.open(H+'cut/slf_%d.png'%i).convert('RGBA'));save(fit(r,700),O+'slf_%d.webp'%i)
json.dump(INFO,open(O+'info.json','w'),indent=1,default=float)
for k,v in INFO.items():print(k,v)
# huh eye anchor
a=np.array(Image.open(O+'c_grum_huh.webp').convert('RGBA')).astype(int);r_,g_,b_,al_=[a[...,q] for q in range(4)]
mm=(r_>200)&(g_>120)&(g_<200)&(b_<80)&(al_>200);lab,n=nd.label(mm);sz=nd.sum(mm,lab,range(1,n+1));idx=np.argsort(sz)[-2:]+1
cs=[nd.center_of_mass(mm,lab,q) for q in idx];xs=[c[1] for c in cs];ys=[c[0] for c in cs]
sep=abs(xs[0]-xs[1]);print('huh',a.shape,'eye frac',np.mean(xs)/a.shape[1],np.mean(ys)/a.shape[0],'p2',.5465*sep/72.616)
