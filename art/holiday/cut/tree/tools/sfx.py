import numpy as np,subprocess
from scipy.io import wavfile
from scipy.signal import butter,sosfilt
SR=44100;rng=np.random.default_rng(7)
def T(d):return np.arange(int(SR*d))/SR
def env(t,a,d):return np.minimum(1,t/max(a,1e-4))*np.exp(-t/d)
def bp(x,lo,hi,o=2):return sosfilt(butter(o,[lo,hi],'bandpass',fs=SR,output='sos'),x)
def lp(x,f):return sosfilt(butter(2,f,'lowpass',fs=SR,output='sos'),x)
def hp(x,f):return sosfilt(butter(2,f,'highpass',fs=SR,output='sos'),x)
def place(buf,x,t0,g=1):
    i=int(t0*SR);n=min(len(x),len(buf)-i)
    if n>0:buf[i:i+n]+=x[:n]*g
def bell(f=None,d=None):
    f=f or rng.uniform(2300,3900);d=d or rng.uniform(.06,.16);t=T(d*4)
    x=sum(a*np.sin(2*np.pi*f*r*t+rng.uniform(0,6))*np.exp(-t/(d/r**.5)) for r,a in[(1,1),(1.47,.6),(2.09,.45),(2.76,.3),(3.6,.2)])
    x+=hp(rng.standard_normal(len(t)),4000)*np.exp(-t/.004)*.5
    return x
def jingle(buf,t0,dur,dens=90,g=.5):
    n=int(dur*dens)
    for i in range(n):
        tt=t0+(i/n)*dur+rng.uniform(-.01,.01)
        place(buf,bell(),tt,g*np.exp(-(tt-t0)/(dur*.6))*rng.uniform(.5,1))
def thump(buf,t0,f0=140,f1=45,d=.22,g=1):
    t=T(d*3);ph=2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-t/(d*.35)))/SR
    place(buf,np.sin(ph)*env(t,.002,d),t0,g)
def pop(buf,t0,f0=380,f1=900,d=.06,g=.7):
    t=T(d*2);ph=2*np.pi*np.cumsum(np.linspace(f0,f1,len(t)))/SR
    place(buf,np.sin(ph)*env(t,.001,d*.6),t0,g)
def noise(buf,t0,d,lo,hi,g,a=.002):
    t=T(d*3);place(buf,bp(rng.standard_normal(len(t)),lo,hi)*env(t,a,d),t0,g)
def write(buf,name):
    buf=buf/np.max(np.abs(buf))*.89
    wavfile.write('/tmp/%s.wav'%name,SR,(buf*32767).astype(np.int16))
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/%s.wav'%name,'-ac','1','-b:a','64k','out/%s.mp3'%name],check=True)
# fire: tube POP + thump + air whoosh + a big jingle
b=np.zeros(int(SR*1.0))
pop(b,0,300,700,.07,.9);thump(b,0,150,48,.18,1.0);noise(b,.0,.18,300,1400,.5,.01);jingle(b,.03,.6,80,.35)
write(b,'treeFire')
# hit: crunch + glass shatter pings + bells
b=np.zeros(int(SR*1.0))
thump(b,0,120,40,.16,.9);noise(b,0,.1,150,2500,.9);noise(b,.01,.06,2500,9000,.5)
for i in range(40):
    tt=rng.uniform(0,.35)**1.6;place(b,bell(rng.uniform(4200,8000),rng.uniform(.02,.06)),tt,.35*rng.uniform(.4,1))
jingle(b,.02,.45,60,.25)
write(b,'treeHit')
# load: ka-CHUNK + a little jingle (the ornaments settle)
b=np.zeros(int(SR*.7))
noise(b,0,.012,1500,5000,.6);thump(b,.0,300,200,.03,.3)
noise(b,.09,.02,800,3000,.8);thump(b,.09,120,60,.08,.8)
jingle(b,.11,.35,45,.22)
write(b,'treeLoad')
# get: bright bell arpeggio + jingle
b=np.zeros(int(SR*1.0))
for i,f in enumerate([1046.5,1318.5,1568,2093]):
    t=T(.6);place(b,(np.sin(2*np.pi*f*t)+.4*np.sin(2*np.pi*f*2.76*t))*np.exp(-t/.25),i*.08,.5)
jingle(b,.05,.7,70,.3)
write(b,'treeGet')
