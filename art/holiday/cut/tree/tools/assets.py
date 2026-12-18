import sys,json,base64,io,numpy as np;sys.path.insert(0,'/home/claude/work/tree')
from cutlib import *
from PIL import Image
info=json.load(open('out/info.json'));A={}
def uri(p): 
    b=open(p,'rb').read();return 'data:image/webp;base64,'+base64.b64encode(b).decode()
def enc(rgba,lossless=False,q=90):
    bio=io.BytesIO();Image.fromarray(rgba,'RGBA').save(bio,'WEBP',quality=q,method=6,lossless=lossless);return 'data:image/webp;base64,'+base64.b64encode(bio.getvalue()).decode()
for k in info:
    im=np.array(Image.open('out/c_todd_%s.webp'%k).convert('RGBA'));A['c_todd_'+k]=enc(im,q=92)
    m=np.array(Image.open('out/mouth_%s.png'%k));x0,y0,x1,y1=[int(v) for v in info[k]['hole']]
    c=m[y0:y1+1,x0:x1+1];rgba=np.dstack([np.full(c.shape,255,np.uint8)]*3+[c]);A['m_'+k]=enc(rgba,lossless=True)
A['tr_tree']=enc(np.array(Image.open('out/tree_raw.webp').convert('RGBA')),q=92)
for n in ['star','orn_r','cane','orn_b','gift']:A['tr_'+n]=enc(np.array(Image.open('out/dc_%s.webp'%n).convert('RGBA')),q=92)
# drop: red ornament with sticker for ~30 game units
o=np.array(Image.open('out/dc_orn_r.webp').convert('RGBA'));o=resize(o,128/o.shape[1]);x=sticker(o,1.6*128/30);A['x_tree']=enc(x,q=92)
al=x[...,3];ys,xs=np.where(al>128);print('x_tree',x.shape,'top row',ys.min(),xs[ys==ys.min()].min(),xs[ys==ys.min()].max())
# burst atlases
for n in ['orn_r','cane','orn_b','gift','star']:A['tr_hp_'+n]=enc(np.array(Image.open('out/hp_%s.webp'%n).convert('RGBA')),q=90)
for i in range(8):A['tr_sprig%d'%i]=enc(np.array(Image.open('out/hb_sprig%d.webp'%i).convert('RGBA')),q=90)
for i in range(3):A['tr_chip%d'%i]=enc(np.array(Image.open('out/hb_chip%d.webp'%i).convert('RGBA')),q=90)
for n in ['treeFire','treeHit','treeLoad','treeGet']:A['snd_'+n]=base64.b64encode(open('out/%s.mp3'%n,'rb').read()).decode()
json.dump(A,open('out/assets.json','w'))
print(len(A),sum(len(v) for v in A.values())//1024,'KB')
