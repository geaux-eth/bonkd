/* ---------- MILK & COOKIES (store super, 20,000 waffles, on sale through Jan 6 2027, owned forever) ----------
   Todd kneels and sets the plate down, Grumble goes "HUH?", sleigh bells and the sleigh crosses the sky (bells only in the lair),
   then the super: a North Pole blizzard, Franky as Santa leans in yelling YOU'RE ON THE NAUGHTY LIST!, the MILK & COOKIES!! shout,
   and 8 reindeer charge Grumble from every side, one hit each, the 8th the big last hit (50 damage in all). */
const milkSale=()=>Date.now()<TREE_TIL;
const MILK_T={kneel:1.5,huh:1.4,sleigh:1.9,sup:4.4},MILK_PLATE=__PLATE__;
let milkSeq=null,milkPlate=null,milkSky=null,milkDeer=[],milkBig=null,milkFace=1;
const milkLock=()=>!!milkSeq||!!(superBG&&superBG.k==='milk'&&!superBG.ended&&superBG.t<superBG.life);
function startMilk(){faceTo(ghost.x);bear.faceS=bear.face;bear.weapon=null;bear.jello=null;bear.tx=bear.x;
  for(const it of items)fxPlay('spark',it.x,it.y,.9,0,1);items=[];strike=null;milkFace=bear.face||1;milkSeq={t:0,f:milkFace};milkPlate=null}
function milkUpdate(dt){
  if(milkSky){milkSky.t+=dt;if(milkSky.t>milkSky.d)milkSky=null}
  if(ghost.huhT>0)ghost.huhT-=dt;
  if(milkPlate&&!superBG&&!milkSeq)milkPlate=null;
  const m=milkSeq;if(!m)return;if(state!=='play'){milkSeq=null;milkPlate=null;return}m.t+=dt;
  bear.tx=bear.x;bear.vx=0;ghost.throwT=Math.max(ghost.throwT,1.2);zapT=Math.max(zapT,2);strike=null;
  if(!m.drop&&m.t>=MILK_T.kneel*.55){m.drop=1;snd('plateDrop',.8)}
  if(!m.pl&&m.t>=MILK_T.kneel){m.pl=1;const P=todd2Place('kneel_5'),f=m.f;milkPlate={x:bear.x+(P.x0+MILK_PLATE[0]*P.k)*S*f,y:GY+4*S+(P.y0+MILK_PLATE[1]*P.k)*S,w:MILK_PLATE[2]*P.k}}
  if(!m.huh&&m.t>=MILK_T.huh){m.huh=1;ghost.huhT=1.7;pop('HUH?',ghost.x,ghost.y+ghost.yOff-96*GK*S,'#9cffb0',46,1.4,true)}
  if(!m.bell&&m.t>=MILK_T.sleigh){m.bell=1;snd('sleighPass',.9);if(!bossMode&&SPR.slf_0)milkSky={t:0,d:2.9}}
  if(m.t>=MILK_T.sup){milkSeq=null;milkDeer=[];if(milkPlate)fxPlay('spark',milkPlate.x,milkPlate.y-20*S,1,0,1);milkPlate=null;startSuper('milk',SPR.x_milk,'milk')}} /* the plate goes when the super starts (the milk & cookies fly across the band instead) */
function milkKneelKey(){const m=milkSeq;if(!m||!SPR.c_todd_kneel_0||m.t>MILK_T.kneel+.25)return null;const c=[.12,.24,.52,.64,.76];let i=0;while(i<5&&m.t>=c[i])i++;return 'kneel_'+i} /* quick reach down, a beat while he sets the plate on the ground, quick back up (was 6 even .25 s steps: slow and robotic) */
function drawMilkPlate(){const p=milkPlate,A=SPR.x_milk;if(!p||!A)return;const w=p.w/.82*S,h=w/A.r;ctx.drawImage(A.img,p.x-w*.6,p.y-h*.98,w,h)}
/* the little dark sleigh team crossing the level's sky (no glowing red nose anywhere) */
function drawMilkSky(){const s=milkSky;if(!s)return;const F=SPR['slf_'+(Math.floor(s.t*11)%6)];if(!F)return;const k=s.t/s.d,w=300*S*(PHONE?1.2:1),h=w/F.r,
  x=-w+(W+w*2)*k,y=Math.max(hudBottom()+20*S,H*.14)+Math.sin(k*Math.PI)*-12*S;ctx.save();ctx.globalAlpha=Math.min(1,s.t/.3)*Math.min(1,(s.d-s.t)/.3)*.9;ctx.drawImage(F.img,x,y,w,h);ctx.restore()}
/* the reindeer charges: one every half second after the slam, from every side in turn, straight at Grumble; the 8th is bigger */
const DEER_FROM=[[-.14,.55],[1.14,.3],[-.14,.25],[1.14,.62],[-.14,.4],[1.14,.45],[-.14,.68],[1.14,.4]]; /* from the sides only, so each one reads as a galloping reindeer */
function milkSuperUpdate(dt){const B=superBG;if(!B||B.k!=='milk')return;
  if(!B.ended&&state==='play'&&!ghost.ko){B.dn=B.dn||0;while(B.dn<8&&B.t>=(B.dn<7?1.05+B.dn*.6:5.3)){const i=B.dn++,fr=DEER_FROM[i],last=i===7,gx=ghost.x,gy=ghost.y+ghost.yOff,
      x0=fr[0]*W,y0=Math.max(hudBottom(),0)+fr[1]*(GY-Math.max(hudBottom(),0)),d=last?.9:.75;
      milkDeer.push({i,last,x0,y0,x:x0,y:y0,tx:gx,ty:gy,t:0,d,hit:0});clip('gallop',last?.8:.5);if(i%3===0||last)clip('snort',.6,.1)}}
  for(const r of milkDeer){r.t+=dt;const k=Math.min(1,r.t/r.d);
    if(!r.hit){r.x=r.x0+(r.tx-r.x0)*k;r.y=r.y0+(r.ty-r.y0)*k;if(k>=1){r.hit=1;r.vx=((r.tx-r.x0)<0?1:-1)*2400*S;r.vy=-380*S;
      if(!ghost.ko&&state==='play'){const tot=superHit('milk');hitGhost({kind:'super',sup:1,last:r.last,dmg:r.last?tot*.4:tot*.6/7,x:r.tx,y:r.ty});fxPlay('spark',r.tx,r.ty,r.last?2.2:1.3,rnd(-.4,.4),1)}
      if(r.last){clip('thudB',.9);hitImpact(.22,1);flashT=Math.max(flashT,.14);shake=Math.max(shake,.9);haptic([90,40,160])}else{clip('thudS',.7);hitImpact(.05,.4);haptic(18)}}}
    else{r.x+=r.vx*dt;r.y+=r.vy*dt;r.vy+=900*S*dt}} /* after the hit it bounces off and gallops back out the way it came, upright (no spinning) */
  milkDeer=milkDeer.filter(r=>(!r.hit||r.t<r.d+.7)&&superBG&&superBG.k==='milk'&&superBG.t<superBG.life)} /* every reindeer is gone by the time the super ends */
function drawMilkDeer(){if(!superBG||superBG.k!=='milk')return;for(const r of milkDeer){const F=SPR['rd_'+(Math.floor(r.t*14+r.i)%6)];if(!F)continue;
  const dir=(r.hit?-1:1)*((r.tx-r.x0)<0?-1:1),w=(r.last?330:250)*S,h=w/F.r,ang=r.hit?-.18:clamp(Math.atan2(r.ty-r.y0,Math.abs(r.tx-r.x0)),-.2,.2),a=r.hit?Math.max(0,Math.min(1,(r.d+.7-r.t)/.25)):1;
  ctx.save();ctx.globalAlpha=a;ctx.translate(r.x,r.y);ctx.scale(dir,1);ctx.rotate(ang);ctx.drawImage(F.img,-w*.62,-h*.45,w,h);ctx.restore()}}
/* Franky as Santa, big and angry like the LIGHT-M-UP hero Todd, leaning in from the bottom corner on the side away from Grumble */
function drawBigFranky(){const B=superBG;if(!B||B.k!=='milk'||B.ended||superFx){milkBig=null;return}
  if(!milkBig){const gx=camPt(ghost.x,ghost.y+ghost.yOff).x;milkBig={t0:now,side:gx<W*.485?1:-1}}
  const el=B.t-.85;if(el<0)return;const fi=Math.min(4,Math.floor(el/.32)),F=SPR['fs_'+fi];if(!F)return;
  const hgt=Math.min(H*.64,(H-Math.max(hudBottom(),0))*.76),w=hgt*F.r,left=B.life-B.t,ease=u=>1-Math.pow(1-u,3),sl=(1-ease(Math.min(1,el/.3)))+(left<.4?1-ease(Math.max(0,left/.4)):0),
    side=milkBig.side,jit=fi===4?rnd(-1.5,1.5)*S:0;
  const x=side<0?-w*.12-sl*w:W+w*.12+sl*w,y=H-hgt+hgt*.04+jit;
  ctx.save();ctx.translate(x,y);if(side>0)ctx.scale(-1,1);ctx.drawImage(F.img,0,0,w,hgt);ctx.restore();
  if(el>.64){const RR=Math.min(3,DPR*1.3),px=Math.max(28,52*TS),u=Math.min(1,(el-.64)/.18),a=Math.min(1,(left)/.4);
    for(const [i,t] of[[0,"YOU'RE ON THE"],[1,'NAUGHTY LIST!']]){const g=glossWord(t,i?'#ff3b3b':'#ffffff',px*(i?1.25:1)*RR),gw=g.c.width/RR,gh=g.c.height/RR,
      cx=side<0?clamp(w*.62,gw/2+10*S,W-gw/2-10*S):clamp(W-w*.62,gw/2+10*S,W-gw/2-10*S),cy=y-gh*(1.9-i*1.05);
      ctx.save();ctx.globalAlpha=a;ctx.translate(cx,cy);ctx.rotate(-.05*side);const sc=.6+.4*u+(i?Math.sin(now*20)*.015:0);ctx.scale(sc,sc);ctx.drawImage(g.c,-gw/2,-gh/2,gw,gh);ctx.restore()}}}
