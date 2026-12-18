import json,base64,re,sys
P=sys.argv[1];s=open(P).read()
O='/home/claude/work/milk/out/';SF='/home/claude/bonkd/art/holiday/sfx/'
I=json.load(open(O+'info.json'))
def rep(o,n,c=1):
    global s
    assert s.count(o)==c,(o[:70],s.count(o));s=s.replace(o,n)
def u(f,q=None):
    b=open(O+f,'rb').read();return 'data:image/webp;base64,'+base64.b64encode(b).decode()
keys=['x_milk','c_grum_huh','ss_milk','sb_milk']+['c_todd_kneel_%d'%i for i in range(6)]+['fs_%d'%i for i in range(5)]+['rd_%d'%i for i in range(6)]+['sp_milk%d'%i for i in range(6)]+['slf_%d'%i for i in range(6)]
loads=''.join("loadSprite('%s','%s');"%(k,u(k+'.webp')) for k in keys)
K=[I['kneel_%d'%i] for i in range(6)];off=K[0]['crown'][0]-K[0]['heel']
T2A={'kneel_%d'%i:[v['k'],round(v['heel']+off,1),v['feet']] for i,v in enumerate(K)}
CR={'kneel_%d'%i:v['crown'] for i,v in enumerate(K)};BK={'kneel_%d'%i:v['eye'] for i,v in enumerate(K)}
pl=K[5]['plate'];plate=[round((pl[0]+pl[1])/2,1),pl[2],round(pl[1]-pl[0],1)]
tables=("/* MILK & COOKIES: Todd sets the plate down (kneel sheet, x anchored on his back heel so he doesn't slide) */\n"
 "Object.assign(T2A,%s);Object.assign(CROWN,%s);Object.assign(BKEYE,%s);\n"%(json.dumps(T2A),json.dumps(CR),json.dumps(BK)))
js=open('/home/claude/work/milk/milk.js').read().replace('__PLATE__',json.dumps(plate))
rep("const HERO_FMT=1",tables+loads+"\n"+js+"\nconst HERO_FMT=1")
snd={k:base64.b64encode(open(SF+k+'.mp3','rb').read()).decode() for k in ['plateDrop','sleighPass','blizzard','gallop','snort','thudS','thudB']}
rep("Object.assign(SFXB64,{","Object.assign(SFXB64,{"+''.join('"%s":"%s",'%(k,v) for k,v in snd.items()))
cue=base64.b64encode(open(SF+'cue_milk.mp3','rb').read()).decode()
rep("function superMusic(k,len){","CUEB64.milk='%s';\nfunction superMusic(k,len){"%cue)
rep("const SHIT={ivy:15,porcu:22,beam:30,beans:40};","const SHIT={ivy:15,porcu:22,beam:30,beans:40,milk:50};")
rep("const SUPER_BASE={effective:.45,omghost:.7,beam:.85,unbearable:1.1};","const SUPER_BASE={effective:.45,omghost:.7,beam:.85,unbearable:1.1,milk:1.3};\nSUPER.milk={price:20000,tier:'milk',label:'Legendary',desc:\"Leave Santa a snack. He'll handle the rest.\"}; /* on sale through Jan 6 (milkSale), owned forever */")
rep("  tree:{name:\"'TIS THE SEASON\",color:'#3f9a4a',w:14},","  tree:{name:\"'TIS THE SEASON\",color:'#3f9a4a',w:14},\n  milk:{name:'MILK & COOKIES',color:'#e8463f',w:7,tier:'milk'}, /* holiday store super */")
rep("if(type==='tree'){bear.weapon=","if(type==='milk')startMilk();\n  if(type==='tree'){bear.weapon=")
rep("const SUPERS={lmu:{","const SUPERS={milk:{col:'#e8463f',hold:5.6,mode:'wind',gnd:.866,fz:'supF3',sl:'supS2',shots:null},lmu:{")
rep("const SUPER_SND={beam:","const SUPER_SND={milk:()=>{clip('blizzard',.75)},beam:")
rep("  if(b.ko)return SPR.c_todd_ko_0?","  {const mk=milkKneelKey();if(mk)return mk}\n  if(b.ko)return SPR.c_todd_ko_0?")
rep("  if(g.ko)return 'poof';","  if(g.ko)return 'poof';\n  if(g.huhT>0&&SPR.c_grum_huh)return 'huh';")
rep("GP={float:[0.205,0.2926,0.5465],","GP={huh:[0.2645,0.3144,0.5996],float:[0.205,0.2926,0.5465],")
rep("treeTick(bear.weapon,dt);updTreeFx(dt);","treeTick(bear.weapon,dt);updTreeFx(dt);milkUpdate(dt);milkSuperUpdate(dt);")
rep("ghost.yOff<-30*S||!!superBG;","ghost.yOff<-30*S||!!superBG||!!milkSeq;")
rep("  if(!superBG){drawFlyers();if(flyers.length)drawWoodsFront()}","  if(!superBG){drawFlyers();if(flyers.length)drawWoodsFront()}\n  drawMilkSky();")
rep("  drawPicnic();\n","  drawPicnic();\n  drawMilkPlate();\n")
rep("  drawSuperBolts();\n","  drawSuperBolts();\n  drawMilkDeer();\n")
rep("  drawBigTodd();\n","  drawBigTodd();\n  drawBigFranky();\n")
rep("const tx=B.k==='lmu'?(","const tx=(B.k==='lmu'||B.k==='milk')?(")
rep("for(const k of['ivy','porcu','beam','beans']){const it=SUPER[k];","for(const k of['ivy','porcu','beam','beans'].concat(milkSale()||own.has('milk')?['milk']:[])){const it=SUPER[k];")
rep(".t-unbearable{background:var(--red);color:var(--paper)}",".t-unbearable{background:var(--red);color:var(--paper)}.t-milk{background:linear-gradient(90deg,#e8463f,#3f9a4a);color:var(--paper)}")
rep("const GIFT_W={x_tree:50,","const GIFT_W={x_milk:48,x_tree:50,")
rep("const GIFT_ATTACH={tree:","const GIFT_ATTACH={milk:[[0.24,0.05],[0.5,0.05]],tree:")
open(P,'w').write(s);print('ok',len(s))
