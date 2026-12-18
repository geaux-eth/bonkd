import numpy as np, cv2
from PIL import Image
from scipy import ndimage as nd
def load(p): return np.array(Image.open(p).convert('RGB'))
def bgmask(rgb,thr=232):
    """True where background: near-white connected to the image border"""
    m=(rgb.min(2)>thr)&((rgb.max(2).astype(int)-rgb.min(2))<20)
    lab,n=nd.label(m)
    edge=set(np.unique(np.r_[lab[0],lab[-1],lab[:,0],lab[:,-1]]))-{0}
    return np.isin(lab,list(edge))
def alpha_from(rgb,thr=232,minblob=0):
    a=~bgmask(rgb,thr)
    # light fringe pixels next to bg: soften
    a=a.astype(np.uint8)*255
    if minblob:
        lab,n=nd.label(a>0);sz=nd.sum(np.ones_like(lab),lab,range(1,n+1))
        keep=np.isin(lab,[i+1 for i,s in enumerate(sz) if s>=minblob]);a=a*keep
    return a
def sticker(rgba,edge):
    """add a plain white sticker border of `edge` px around the opaque art"""
    a=rgba[...,3]
    pad=int(edge)+3
    rgba=np.pad(rgba,((pad,pad),(pad,pad),(0,0)))
    a=rgba[...,3]
    d=cv2.distanceTransform((a<128).astype(np.uint8),cv2.DIST_L2,5)
    ring=np.clip(edge+.5-d,0,1)  # antialiased
    out=np.zeros_like(rgba,dtype=np.float32)
    w=np.dstack([np.full(a.shape,255.)]*3)
    fa=a/255.
    col=rgba[...,:3]*fa[...,None]+w*(1-fa[...,None])
    al=np.maximum(fa,ring)
    out[...,:3]=col;out[...,3]=al*255
    return out.clip(0,255).astype(np.uint8)
def crop(rgba,pad=0):
    ys,xs=np.where(rgba[...,3]>8);y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
    return rgba[max(0,y0-pad):y1+pad,max(0,x0-pad):x1+pad],(x0,y0)
def rgba_of(rgb,a): return np.dstack([rgb,a])
def resize(rgba,f):
    h,w=rgba.shape[:2]
    # premultiply
    p=rgba.astype(np.float32);p[...,:3]*=p[...,3:4]/255
    p=cv2.resize(p,(max(1,round(w*f)),max(1,round(h*f))),interpolation=cv2.INTER_AREA)
    a=p[...,3:4];p[...,:3]=np.where(a>0,p[...,:3]*255/np.maximum(a,1e-3),0)
    return p.clip(0,255).astype(np.uint8)
def save(rgba,p,q=92):
    Image.fromarray(rgba,'RGBA').save(p,quality=q,method=6) if p.endswith('webp') else Image.fromarray(rgba,'RGBA').save(p)
