/* ---------- 'TIS THE SEASON (holiday weapon; Booster drops it through Jan 6) ----------
   a wrapping-paper crate launcher on Todd's shoulder that fires WHOLE Christmas trees (5 per pickup).
   The tree art is plain; the game hangs the decorations on it (TREE_DECO), and they jiggle in flight
   and again when the next tree locks, loads and settles in the barrel. */
const TREE_TIL=Date.UTC(2027,0,7),treeSeason=()=>Date.now()<TREE_TIL;
const TREE_W=420,TREE_H=209;
/* [sprite, x, y on the 420x209 tree art, size (largest side, tree px), pivot u, v, phase]; the star rides the tip, the rest hang straight down */
const TREE_DECO=[['tr_star',396,97,92,.5,.96,0],['tr_gift',104,30,60,.5,.05,1.3],['tr_orn_r',150,104,70,.5,.03,2.1],['tr_cane',240,40,66,.38,.05,3.4],['tr_orn_b',338,82,52,.5,.03,4.6]];
const TREE_HP=__HP__;
function treeArt(o,slot,amp,ang,f,res,stick,deco){/* the decorated tree, level, in an offscreen canvas (res canvas px per tree px), ornaments hanging toward world-down for a tree drawn at angle ang (flip f) */
  const T=SPR.tr_tree;if(!T)return null;const m=80,cw=Math.ceil((TREE_W+2*m)*res),ch=Math.ceil((TREE_H+2*m)*res),key='tc'+slot;
  let c=o[key];if(!c){c=o[key]=document.createElement('canvas');c.a=document.createElement('canvas')}
  for(const cv of[c,c.a])if(cv.width!==cw||cv.height!==ch){cv.width=cw;cv.height=ch}
  const a=c.a.getContext('2d');a.setTransform(1,0,0,1,0,0);a.clearRect(0,0,cw,ch);a.setTransform(res,0,0,res,m*res,m*res);
  a.drawImage(T.img,0,0,TREE_W,TREE_H);
  if(deco!==false)for(const [k,x,y,sz,u,v,ph] of TREE_DECO){const D=SPR[k];if(!D)continue;const w=D.r>=1?sz:sz*D.r,h=D.r>=1?sz/D.r:sz,j=Math.sin(now*11+ph*1.7)*amp;
    a.save();a.translate(x,y);if(k==='tr_star')a.rotate(Math.PI/2+j*.25);else a.rotate((j-ang)*f);a.drawImage(D.img,-u*w,-v*h,w,h);a.restore()}
  const g=c.getContext('2d');g.setTransform(1,0,0,1,0,0);g.clearRect(0,0,cw,ch);
  if(stick){const e=Math.max(1,stick*res);g.globalCompositeOperation='source-over';for(let i=0;i<12;i++){const t=i/12*TAU;g.drawImage(c.a,Math.cos(t)*e,Math.sin(t)*e)}
    g.globalCompositeOperation='source-in';g.fillStyle='#ffffff';g.fillRect(0,0,cw,ch);g.globalCompositeOperation='source-over'}
  g.drawImage(c.a,0,0);return{c,m,res}}
/* draw a treeArt canvas centred on the tree's middle, sc game px per tree px */
function treeBlit(c2,A,sc){const s=sc/A.res;c2.drawImage(A.c,(-A.m*A.res-TREE_W/2*A.res)*s,(-A.m*A.res-TREE_H/2*A.res)*s,A.c.width*s,A.c.height*s)}
function treeAmp(w){return .05+.75*Math.exp(-Math.max(0,now-(w.jt||-9))/.5)}
let TRB=null;
/* the loaded tree in the barrel: back end deep inside the dark mouth (r_m_ mask), the rest out in front of it (everything right of the mouth's middle) */
function treeBarrel(key,b,P){const w=b.weapon,hb=T2HOLE[key],M=SPR['m_'+key];if(!w||w.type!=='tree'||!hb||!M||!(w.ammo>0)||!(w.load>0))return;
  const hh=hb[3]-hb[1],sc=hh*.98/TREE_H,L=TREE_W*sc,ang=hb[4]||-.25,cx=(hb[0]+hb[2])/2,cy=(hb[1]+hb[3])/2,
    q=w.load,e=q<1?1+2.7*Math.pow(q-1,3)+1.7*Math.pow(q-1,2):1,d=L*.3-(1-e)*L*.8,
    R=[Math.floor(hb[0]-L*.6),Math.floor(hb[1]-hh*1.6),Math.ceil(L*2.1),Math.ceil(hh*4.2)];
  if(!TRB){TRB=document.createElement('canvas');TRB.d=document.createElement('canvas')}
  const res=Math.min(2,Math.max(.5,P.k*S*(window.devicePixelRatio||1)*1.2));
  for(const cv of[TRB,TRB.d])if(cv.width!==Math.ceil(R[2]*res)||cv.height!==Math.ceil(R[3]*res)){cv.width=Math.ceil(R[2]*res);cv.height=Math.ceil(R[3]*res)}
  const f=b.faceS||b.face||1,amp=treeAmp(w),wa=ang*f; /* world angle of the tree as drawn (Todd mirrored when facing left) */
  const put=(cv,stick,mask)=>{const c=cv.getContext('2d');c.setTransform(1,0,0,1,0,0);c.globalCompositeOperation='source-over';c.clearRect(0,0,cv.width,cv.height);
    c.setTransform(res,0,0,res,-R[0]*res,-R[1]*res);c.save();c.translate(cx+Math.cos(ang)*d,cy+Math.sin(ang)*d);c.rotate(ang);
    const A=treeArt(w,stick?'f':'b',amp,wa,f,Math.min(1,res*sc*1.3),stick?1.6/(sc*P.k):0);if(A)treeBlit(c,A,sc);c.restore();
    c.globalCompositeOperation='destination-in';
    if(mask==='in')c.drawImage(M.img,hb[0],hb[1],M.img.naturalWidth,M.img.naturalHeight);else{c.fillStyle='#000';c.fillRect(cx,R[1],R[0]+R[2]-cx,R[3])}
    c.globalCompositeOperation='source-over';return c};
  put(TRB,0,'in');const c2=put(TRB.d,1,'out');
  const c=TRB.getContext('2d');c.setTransform(1,0,0,1,0,0);c.drawImage(TRB.d,0,0);
  ctx.drawImage(TRB,P.x0+R[0]*P.k,P.y0+R[1]*P.k,R[2]*P.k,R[3]*P.k)}
/* firing: the tree leaves the barrel aimed once at where Grumble will be, then flies straight (v60), tip first */
function fireTree(){const w=bear.weapon;if(!w||w.type!=='tree'||!(w.load>=1)||!(w.ammo>0))return;
  const m=muzzlePos()||headPos(),f=bear.faceS||bear.face||1;
  /* user rule: no aiming at Grumble. The tree leaves along the barrel, the way Todd is pointing it, and flies straight */
  const key=todd2Key(bear,Math.min(1,Math.abs(bear.vx)/250)),hb=T2HOLE[key]||T2HOLE.h_tree,a=hb[4]||-.25,v=1700*S;
  shots.push({kind:'tree',x:m.x+f*Math.cos(a)*14*S,y:m.y+Math.sin(a)*14*S,vx:f*Math.cos(a)*v,vy:Math.sin(a)*v,aimed:1,dmg:3.5,speed:1700,rot:0,left:1,cool:0,t0:now,f});
  bear.kick=.16;w.ammo--;w.load=0;w.lt=0;w.jt=now;snd('treeFire');shake=Math.max(shake,.25);hitImpact(.03,.25);
  pop(['FWOOMP!','HO HO HO!','TIMBER!'][Math.floor(Math.random()*3)],m.x,m.y-40*S,'#ffffff',30,.6);
  if(w.ammo<=0)bear.weapon=null}
/* lock and load: a beat after each shot the next tree slides out of the crate and settles (ka-chunk), ornaments jiggling */
function treeTick(w,dt){if(w.load>=1||!(w.ammo>0))return;w.lt=(w.lt||0)+dt;if(w.lt<.3)return;w.load=Math.min(1,w.load+dt/.22);if(w.load>=1){w.jt=now;snd('treeLoad')}}
/* one flying tree: grows a little as it leaves the barrel, the ornaments swing the whole way */
function drawTreeShot(s){const age=now-s.t0,g=Math.min(1,age/.18),sc=(36/TREE_H)*(1+.7*g),dir=s.vx<0?-1:1,ang=Math.atan2(s.vy,s.vx*dir);
  ctx.save();ctx.rotate(-s.rot);ctx.scale(dir,1);ctx.rotate(ang);
  const A=treeArt(s,'s',.45+.2*Math.sin(age*7),ang*dir,dir,Math.min(1,sc*S*(window.devicePixelRatio||1)*1.2),1.6/sc);if(A)treeBlit(ctx,A,sc);ctx.restore()}
/* the crash: the bare tree tumbles off Grumble, each decoration bursts into its own broken pieces (the hit fx sheet, piece by piece), needles and bark chips fly */
let treeFx=[];
function treeCrash(s){const dir=s.vx<0?-1:1,ang=Math.atan2(s.vy,s.vx*dir),sc=(36/TREE_H)*1.7;
  treeFx.push({k:'tree',x:s.x,y:s.y,vx:-dir*rnd(200,320)*S,vy:-rnd(380,520)*S,g:1500*S,rot:ang*dir,vr:-dir*rnd(7,10),dir,sc,age:0,life:.9});
  const ca=Math.cos(ang),sa=Math.sin(ang);
  for(const [k,x,y,sz] of TREE_DECO){const n=k.slice(3),H=TREE_HP[n],img=SPR['tr_hp_'+n];if(!H||!img)continue;
    const lx=(x-TREE_W/2)*sc,ly=(y-TREE_H/2)*sc,px=s.x+dir*(lx*ca-ly*sa)*S,py=s.y+(lx*sa+ly*ca)*S,bs=sz*sc/48;
    for(const r of H){const d=Math.hypot(r[4],r[5])||1,sp=rnd(220,520)*(r[6]?.6:1);
      treeFx.push({k:'hp',img,r,x:px+r[4]*.35*bs*S,y:py+r[5]*.35*bs*S,vx:(r[4]/d*sp+rnd(-60,60))*S,vy:(r[5]/d*sp-rnd(120,260))*S,g:900*S,rot:0,vr:rnd(-9,9)*(r[6]?.4:1),sc:bs,age:0,life:rnd(.5,.75)})}}
  for(let i=0;i<9;i++){const k=i<6?'tr_sprig'+Math.floor(Math.random()*8):'tr_chip'+(i-6),a=rnd(0,TAU),sp=rnd(300,640);
    treeFx.push({k:'bit',key:k,x:s.x,y:s.y,vx:Math.cos(a)*sp*S,vy:(Math.sin(a)*sp-200)*S,g:1100*S,rot:rnd(0,TAU),vr:rnd(-10,10),sc:rnd(.22,.3),age:0,life:rnd(.55,.8)})}}
function updTreeFx(dt){for(const p of treeFx){p.age+=dt;p.vy+=p.g*dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.rot+=p.vr*dt}treeFx=treeFx.filter(p=>p.age<p.life)}
function drawTreeFx(){for(const p of treeFx){const a=Math.min(1,(p.life-p.age)/.25);ctx.save();ctx.globalAlpha=a;ctx.translate(p.x,p.y);ctx.scale(S,S);ctx.rotate(p.rot);
  if(p.k==='tree'){ctx.scale(p.dir,1);const A=treeArt(p,'t',0,0,1,Math.min(1,p.sc*S*(window.devicePixelRatio||1)*1.2),1.6/p.sc,false);if(A)treeBlit(ctx,A,p.sc)}
  else if(p.k==='hp'){const r=p.r,s=p.sc*(1+Math.min(1,p.age/.12)*.25);ctx.drawImage(p.img.img,r[0],r[1],r[2],r[3],-r[2]/2*s,-r[3]/2*s,r[2]*s,r[3]*s)}
  else{const B=SPR[p.key];if(B){const w=B.img.naturalWidth*p.sc,h=B.img.naturalHeight*p.sc;ctx.drawImage(B.img,-w/2,-h/2,w,h)}}
  ctx.restore()}}
