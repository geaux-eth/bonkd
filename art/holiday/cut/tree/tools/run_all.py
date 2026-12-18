import sys,json,math;sys.path.insert(0,'/home/claude/work/tree')
from run_hold import *
import numpy as np
INFO={}
rgb=load(SRC+'tl_hold_empty.png');rgba,an,f=make(rgb,'h_tree');s,m,info=finish(rgba,an,f)
save(s,'out/c_todd_h_tree.webp');INFO['h_tree']=info;Image.fromarray(m).save('out/mouth_h_tree.png')
K=info['k']*info['eye'][2]
rgb=load(SRC+'tl_walk_empty.png');H,W=rgb.shape[:2];i=0
for r in range(2):
  for c in range(3):
    cell=rgb[r*H//2:(r+1)*H//2,c*W//3:(c+1)*W//3]
    a=alpha_from(cell,thr=228,minblob=400);rgba,_=crop(rgba_of(cell,a),2)
    an=analyse(rgba[...,:3],rgba[...,3]);e=an['eyes'];ed=math.hypot(e[1][0]-e[0][0],e[1][1]-e[0][1])
    f=1.0;k=K/41.75
    # finish with a fixed k
    s=rgba;e_px=1.6/k;s2=sticker(s,e_px);pad=int(e_px)+3
    P=lambda x,y:(x+pad,y+pad)
    cr=P(*an['crown']);ft=an['feet']+pad;e1=P(*e[0]);e2=P(*e[1]);mb=an['mbox']
    mouth=np.pad(an['mouth'].astype(np.uint8)*255,((pad,pad),(pad,pad)))
    INFO['w_tree_%d'%i]=dict(k=round(k,4),crown=[round(cr[0],1),round(cr[1])],feet=round(ft),
      eye=[round((e1[0]+e2[0])/2,1),round((e1[1]+e2[1])/2,1),round(math.hypot(e2[0]-e1[0],e2[1]-e1[1]),1),round(math.atan2(e2[1]-e1[1],e2[0]-e1[0]),3)],
      hole=[mb[0]+pad,mb[1]+pad,mb[2]+pad,mb[3]+pad])
    save(s2,'out/c_todd_w_tree_%d.webp'%i);Image.fromarray(mouth).save('out/mouth_w_tree_%d.png'%i);i+=1
json.dump(INFO,open('out/info.json','w'),indent=1,default=float)
for k,v in INFO.items():print(k,v)
