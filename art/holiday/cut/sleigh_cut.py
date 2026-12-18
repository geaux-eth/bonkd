import numpy as np, cv2
from PIL import Image
im=np.array(Image.open('/home/claude/bonkd/art/holiday/gemini/sleigh_sheet.png').convert('L'))
H,W=im.shape; cw,ch=W//2,H//3
frames=[];info=[]
for r in range(3):
  for c in range(2):
    cell=im[r*ch:(r+1)*ch, c*cw:(c+1)*cw]
    m=(cell<110).astype(np.uint8)
    col=m.sum(0)
    xs=np.where(col>0)[0]; x1=xs.max()
    dense=col>12
    # walk left from the right edge: front pair (dense), reins gap, pair 4
    x=x1
    while x>0 and not dense[x]: x-=1
    while x>0 and (dense[x] or dense[max(0,x-6):x].any()): x-=1   # through pair 5
    gap_end=x
    while x>0 and not dense[x]: x-=1   # reins between pair 4 and 5
    cut=x+2
    m2=m.copy(); m2[:,cut:]=0
    col2=m2.sum(0); d=np.where(col2>12)[0].max()
    # strip the rein stubs that poke out past the new lead pair: open away thin lines near the front
    zone=m2[:,d-40:].copy()
    op=cv2.morphologyEx(zone,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(7,7)))
    keep=cv2.dilate(op,np.ones((5,5),np.uint8))&zone
    # keep anything left of the zone that connects; inside the zone keep only the thick parts (bodies, antlers)
    m2[:,d-40:]=keep
    a=(m2*255).astype(np.uint8)
    rgba=np.zeros((ch,cw,4),np.uint8); rgba[...,3]=cv2.GaussianBlur(a,(3,3),0)
    frames.append(rgba); info.append((r,c,cut,x1))
print(info)
for i,f in enumerate(frames): Image.fromarray(f).save(f'sl_{i}.png')
