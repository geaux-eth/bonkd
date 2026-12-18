import sys;sys.path.insert(0,'/home/claude/work/tree')
from cutlib import *;from cut_fx import comps,cut
import numpy as np,json
S='/home/claude/bonkd/art/holiday/'
rgb=load(S+'gemini/hitfx_v1.png');H,W=rgb.shape[:2]
cells=[rgb[r*H//2:(r+1)*H//2,c*W//3:(c+1)*W//3] for r in range(2) for c in range(3)]
fxn=['crash','orn_r','cane','orn_b','gift','star']
SC=.42;META={}
for nm,cell in zip(fxn,cells):
    a,cs=comps(cell,25)
    cs.sort(key=lambda c:-c[0])
    if nm=='crash':cs=cs[1:]  # drop the big decorated tree + flash
    # cell centre = centroid of the alpha
    ys,xs=np.where(a>0);cx,cy=xs.mean(),ys.mean()
    pieces=[];x=2;hmax=0
    for c in cs:
        r=cut(cell,c[5],c[1:5],pad=1);r=resize(r,SC)
        if r.shape[0]<3 or r.shape[1]<3:continue
        pcx=(c[1]+c[3])/2-cx;pcy=(c[2]+c[4])/2-cy
        pieces.append((r,pcx*SC,pcy*SC,c[0]))
    Wt=sum(p[0].shape[1]+2 for p in pieces)+2;Ht=max(p[0].shape[0] for p in pieces)+4
    atlas=np.zeros((Ht,Wt,4),np.uint8);rects=[];x=2
    for r,px,py,sz in pieces:
        h,w=r.shape[:2];atlas[2:2+h,x:x+w]=r;rects.append([x,2,w,h,round(px,1),round(py,1),int(sz>3000)]);x+=w+2
    save(atlas,'out/hp_%s.webp'%nm);META[nm]=rects;print(nm,len(rects),atlas.shape)
json.dump(META,open('out/hp.json','w'))
