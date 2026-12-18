import sys,json,numpy as np,cv2
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0,'.');from cutlib import *
SRC='/home/claude/bonkd/art/holiday/'
def analyse(rgb,a):
    H,W=a.shape
    op=a>0
    blk=(rgb.max(2)<70)&op
    pink=(rgb[...,0]>200)&(rgb[...,1]>120)&(rgb[...,1]<200)&(rgb[...,2]>140)&(rgb[...,2]<215)&op
    lab,n=nd.label(pink);sz=nd.sum(pink,lab,range(1,n+1))
    # ears: the two biggest pink blobs in the top 30%
    cands=[(s,i+1) for i,s in enumerate(sz) if nd.center_of_mass(pink,lab,i+1)[0]<H*.35]
    cands.sort(reverse=True);ears=[nd.center_of_mass(pink,lab,i) for s,i in cands[:2]]
    ex=sorted(e[1] for e in ears);cx=(ex[0]+ex[1])/2
    col=np.where(blk[:,int(cx)])[0];cy=col.min()
    feet=np.where(blk.any(1))[0].max()
    # eyes: enclosed white blobs in the head
    wh=(rgb.min(2)>225)&op
    lab,n=nd.label(wh);best=[]
    for i in range(1,n+1):
        ys,xs=np.where(lab==i)
        if ys.mean()<cy+(feet-cy)*.3 and len(ys)>200: best.append((len(ys),xs.mean(),ys.mean(),i))
    best.sort(reverse=True)
    if len(best)>=2 and best[1][0]>best[0][0]*.4: e=sorted(best[:2],key=lambda t:t[1]);e1,e2=(e[0][1],e[0][2]),(e[1][1],e[1][2])
    else:
        ys,xs=np.where(lab==best[0][3]);Z=np.float32(np.c_[xs,ys]);_,l,c=cv2.kmeans(Z,2,None,(3,20,.5),5,cv2.KMEANS_PP_CENTERS);c=sorted(c.tolist());e1,e2=c
    dark=(rgb[...,0]>60)&(rgb[...,0]<150)&(rgb[...,1]<40)&(rgb[...,2]<40)&op
    lab,n=nd.label(dark);sz=nd.sum(dark,lab,range(1,n+1));mi=int(np.argmax(sz))+1;mouth=lab==mi
    ys,xs=np.where(mouth)
    return dict(crown=(cx,cy),feet=feet,eyes=(e1,e2),mouth=mouth,mbox=(xs.min(),ys.min(),xs.max(),ys.max()))
