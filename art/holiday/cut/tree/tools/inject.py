import json,sys
P=sys.argv[1]
s=open(P).read()
A=json.load(open('/home/claude/work/tree/out/assets.json'));info=json.load(open('/home/claude/work/tree/out/info.json'))
HP=json.load(open('/home/claude/work/tree/out/hp.json'))
ANG={'h_tree':-.214,'w_tree_0':-.294,'w_tree_1':-.304,'w_tree_2':-.308,'w_tree_3':-.293,'w_tree_4':-.304,'w_tree_5':-.291}
def rep(old,new,cnt=1):
    global s
    assert s.count(old)==cnt,(old[:80],s.count(old));s=s.replace(old,new)
js=open('/home/claude/work/tree/tree.js').read().replace('__HP__',json.dumps({k:v for k,v in HP.items() if k!='crash'}))
T2A={k:[v['k'],round(v['crown'][0]+1.5,1),v['feet']] for k,v in info.items()}
CR={k:v['crown'] for k,v in info.items()}
BK={k:v['eye'] for k,v in info.items()}
HO={k:[int(x) for x in v['hole']]+[ANG[k]] for k,v in info.items()}
MZ={k:[round((v['hole'][0]+v['hole'][2])/2,1),round((v['hole'][1]+v['hole'][3])/2,1)] for k,v in info.items()}
tables=("/* 'TIS THE SEASON: Todd's hold and walk art (cut from the Canva art by the session's tree/run_all.py) */\n"
 "Object.assign(T2A,%s);Object.assign(CROWN,%s);Object.assign(BKEYE,%s);Object.assign(T2HOLE,%s);T2MZ.tree=%s;Object.assign(T2MZK,%s);\n"%(
 json.dumps(T2A),json.dumps(CR),json.dumps(BK),json.dumps(HO),json.dumps(MZ['h_tree']),json.dumps({k:v for k,v in MZ.items() if k!='h_tree'})))
loads="".join("loadSprite('%s','%s');"%(k,v) for k,v in A.items() if not k.startswith('snd_'))
rep("const HERO_FMT=1",tables+loads+"\n"+js+"\nconst HERO_FMT=1")
snds=",".join('"%s":"%s"'%(k[4:],v) for k,v in A.items() if k.startswith('snd_'))
rep("function loadSfx(){","Object.assign(SFXB64,{%s});function loadSfx(){"%snds)
rep("const HAND={pie:1","const HAND={tree:1,pie:1")
rep("const HELP={snail:1","const HELP={tree:1,snail:1")
rep("&&!(PW[k].unlock&&level<=PW[k].unlock&&!isCleared())","&&!(PW[k].unlock&&level<=PW[k].unlock&&!isCleared())&&(k!=='tree'||treeSeason())")
rep("  beans:{name:'MEGA BEANS',color:'#d64b3e',w:7,tier:'unbearable'},","  beans:{name:'MEGA BEANS',color:'#d64b3e',w:7,tier:'unbearable'},\n  tree:{name:\"'TIS THE SEASON\",color:'#3f9a4a',w:14}, /* holiday weapon (Booster's drops through Jan 6) */")
rep("if(type==='zooka'){const q=ANIMALS","if(type==='tree'){bear.weapon={type:'tree',ammo:5,load:1,jt:now};snd('treeGet')}\n  if(type==='zooka'){const q=ANIMALS")
rep("if(w&&w.type==='zooka'){fireAnimal(x,y)","if(w&&w.type==='tree'){fireTree();return}\n  if(w&&w.type==='zooka'){fireAnimal(x,y)")
rep("else if(w.type==='zooka'){lbl='FIRE'","else if(w.type==='tree'){lbl='FIRE';n='×'+w.ammo}\n    else if(w.type==='zooka'){lbl='FIRE'")
rep("||w.type==='zooka'||w.type==='paddle'","||w.type==='zooka'||w.type==='tree'||w.type==='paddle'")
rep("else s.rot+=(s.kind==='banana'","else if(s.kind!=='tree')s.rot+=(s.kind==='banana'")
rep("else if(s.kind!=='bun'){pop('OOF!'","else if(s.kind==='tree'){treeCrash(s);pop(['TANNEN-BONK!','FA-LA-LA-BONK!','DECK THE HALLS!','TIMBERRR!'][Math.floor(Math.random()*4)],ghost.x,gy-80*GK*S,'#3f9a4a',40,1);snd('treeHit')}\n  else if(s.kind!=='bun'){pop('OOF!'")
rep("  shots=shots.filter(s=>!s.gone);","  shots=shots.filter(s=>!s.gone);\n  if(bear.weapon&&bear.weapon.type==='tree')treeTick(bear.weapon,dt);updTreeFx(dt);")
rep("  for(const s of shots)drawShot(s);","  for(const s of shots)drawShot(s);\n  drawTreeFx();")
rep("function drawShot(s){\n  ctx.save();ctx.translate(s.x,s.y);ctx.scale(S,S);ctx.rotate(s.rot);\n","function drawShot(s){\n  ctx.save();ctx.translate(s.x,s.y);ctx.scale(S,S);ctx.rotate(s.rot);\n  if(s.kind==='tree'){drawTreeShot(s);ctx.restore();return}\n")
rep("const WALKSHEET={","const WALKSHEET={tree:1,")
rep("function todd2Ammo(key,b){const w=b.weapon,hb=T2HOLE[key],M=SPR['m_'+key],N=SPR['n_'+key];if(!w||!hb||!M)return null;","function todd2Ammo(key,b){const w=b.weapon,hb=T2HOLE[key],M=SPR['m_'+key],N=SPR['n_'+key];if(!w||!hb||!M||w.type==='tree')return null;")
rep("{const L=todd2Ammo(key,b);if(L)ctx.drawImage(L,P.x0,P.y0,L.width*P.k,L.height*P.k)}","{const L=todd2Ammo(key,b);if(L)ctx.drawImage(L,P.x0,P.y0,L.width*P.k,L.height*P.k)}\n  if(key.includes('_tree'))treeBarrel(key,b,P);")
rep("const GIFT_W={g_porcupine:72","const GIFT_W={x_tree:36,g_porcupine:72")
rep("const GIFT_ATTACH={","const GIFT_ATTACH={tree:[[0.44,0.04],[0.56,0.04]],")
i=s.index(".chip.t-zooka i{");j=s.index("}",i)+1
s=s[:j]+".chip.t-tree i{animation:cJig .8s ease-in-out infinite;animation-delay:calc(var(--n)*.06s)}@keyframes cJig{0%,100%{transform:rotate(0) translateY(0)}25%{transform:rotate(-14deg) translateY(-3px)}50%{transform:rotate(0) translateY(1px)}75%{transform:rotate(14deg) translateY(-2px)}}"+s[j:]
open(P,'w').write(s);print('ok',len(s))
