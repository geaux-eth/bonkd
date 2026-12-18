import sys;sys.path.insert(0,'/home/claude/work/tree')
from cutlib import *
from scipy import ndimage as nd
import numpy as np,json
S='/home/claude/bonkd/art/holiday/'
def comps(rgb,minsz=300,thr=228):
    a=alpha_from(rgb,thr=thr);lab,n=nd.label(a>0)
    out=[]
    for i in range(1,n+1):
        m=lab==i;sz=m.sum()
        if sz<minsz:continue
        ys,xs=np.where(m);out.append((sz,xs.min(),ys.min(),xs.max()+1,ys.max()+1,m))
    return a,out
def cut(rgb,m,box,pad=2):
    x0,y0,x1,y1=box;a=(m[y0:y1,x0:x1]*255).astype(np.uint8)
    r=rgba_of(rgb[y0:y1,x0:x1],a);return np.pad(r,((pad,pad),(pad,pad),(0,0)))
def fit(r,maxs):
    f=maxs/max(r.shape[:2]);return resize(r,f) if f<1 else r
# decorations: 2 rows x 3, keep the 5 pieces
rgb=load(S+'a3_decorations.png');a,cs=comps(rgb,2000)
cs.sort(key=lambda c:(c[2]//300,c[1]))
names=['star','orn_r','cane','orn_b','gift']
print([(c[0],c[1],c[2]) for c in cs])
for nm,c in zip(names,cs):
    r=cut(rgb,c[5],c[1:5]);r=fit(r,140)
    save(r,'out/dc_%s.webp'%nm)  # black outline only (the sheet's white sticker was eaten by the bg fill)
# the drop: the red ornament
# plain tree
rgb=load(S+'tree_plain.png');a,cs=comps(rgb,5000);c=max(cs,key=lambda c:c[0]);r=cut(rgb,c[5],c[1:5]);print('tree',r.shape)
save(fit(r,420),'out/tree_raw.webp')
# hit fx sheet
rgb=load(S+'gemini/hitfx_v1.png');H,W=rgb.shape[:2]
cells=[rgb[r*H//2:(r+1)*H//2,c*W//3:(c+1)*W//3] for r in range(2) for c in range(3)]
fxn=['crash','orn_r','cane','orn_b','gift','star']
for nm,cell in zip(fxn,cells):
    a,cs=comps(cell,30)
    al=(a>0).astype(np.uint8)*255;r=rgba_of(cell,al);r,_=crop(r,2);save(fit(r,256),'out/hx_%s.webp'%nm)
# crash cell bits: everything but the biggest component (tree + flash)
a,cs=comps(cells[0],150);cs.sort(key=lambda c:-c[0]);bits=[]
for j,c in enumerate(cs[1:]):
    r=cut(cells[0],c[5],c[1:5]);
    g=cells[0][c[5]];col=g.mean(0)
    kind='sprig' if col[1]>col[0] else 'chip'
    bits.append((kind,r))
print('bits',[(b[0],b[1].shape) for b in bits])
import collections;cnt=collections.Counter()
for kind,r in bits:
    if max(r.shape[:2])<20 or r.shape[0]*r.shape[1]<500:continue
    save(fit(r,90),'out/hb_%s%d.webp'%(kind,cnt[kind]));cnt[kind]+=1
print(cnt)
