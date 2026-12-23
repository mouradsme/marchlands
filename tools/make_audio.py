"""Synthesises every sound and the music from scratch (numpy + ffmpeg). No samples are used."""
import numpy as np, subprocess, os, wave, sys
R=32000; rng=np.random.default_rng(7)
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','audio')
def t(d): return np.arange(int(d*R))/R
def env(d,a=.005,k=5): x=t(d); return np.minimum(x/a,1)*np.exp(-k*x/d)
def noise(d): return rng.uniform(-1,1,int(d*R))
def lp(x,f):
    n=1<<int(np.ceil(np.log2(len(x)+1))); X=np.fft.rfft(x,n); q=np.fft.rfftfreq(n,1/R); return np.fft.irfft(X/np.sqrt(1+(q/f)**6),n)[:len(x)]
def hp(x,f): return x-lp(x,f)
def bp(x,a,b): return hp(lp(x,b),a)
def tone(f,d,h=(1,),k=4,a=.005): return sum(v*np.sin(2*np.pi*f*(i+1)*t(d)) for i,v in enumerate(h))*env(d,a,k)
def sweep(f0,f1,d,k=4): x=t(d); f=f0*(f1/f0)**(x/d); return np.sin(2*np.pi*np.cumsum(f)/R)*env(d,.004,k)
def bell(f,d,k=5): return sum(v*np.sin(2*np.pi*f*r*t(d))*np.exp(-k*r**.6*t(d)/d) for r,v in [(1,1),(2.01,.6),(2.76,.45),(4.07,.25),(5.4,.18)])*np.minimum(t(d)/.003,1)
def brass(f,d,a=.05):
    x=t(d); e=np.minimum(x/a,1)*np.minimum((d-x)/.12,1); vib=1+.004*np.sin(2*np.pi*5*x)*np.minimum(x/.4,1); ph=2*np.pi*np.cumsum(f*vib)/R
    return lp(sum(np.sin(ph*n)/n**.9 for n in range(1,9)),f*5)*e*.5
def drum(f=70,d=.5): return sweep(f*2.2,f,d,6)+.25*lp(noise(d),900)*env(d,.001,22)
def pluck(f,d,b=.5): # string model
    n=int(R/f); buf=lp(np.concatenate([rng.uniform(-1,1,n)]*3),4500)[n:2*n]; out=np.empty(int(d*R)); damp=.996
    i=0
    while i<len(out):
        m=min(n,len(out)-i); out[i:i+m]=buf[:m]; i+=n; buf=damp*(b*buf+(1-b)*np.roll(buf,1))
    return out*np.minimum((d-t(d))/.05,1)
def flute(f,d):
    x=t(d); e=np.minimum(x/.07,1)*np.minimum((d-x)/.1,1); ph=2*np.pi*np.cumsum(f*(1+.006*np.sin(2*np.pi*5.2*x)*np.minimum(x/.5,1)))/R
    return (np.sin(ph)+.25*np.sin(2*ph)+.08*np.sin(3*ph)+.05*bp(noise(d),f,f*4))*e
def mix(d,parts):
    o=np.zeros(int(d*R))
    for at,x,v in parts:
        i=int(at*R); m=min(len(x),len(o)-i)
        if m>0: o[i:i+m]+=x[:m]*v
    return o
def save(n,x,peak=.8):
    x=x/max(1e-6,np.abs(x).max())*peak; f=int(.004*R); x[-f:]*=np.linspace(1,0,f)
    with wave.open(f'{OUT}/{n}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes())
save('ui',mix(.09,[(0,tone(900,.08,(1,.3),6),1),(0,hp(noise(.02),3000)*env(.02),.3)]),.35)
save('select',mix(.16,[(0,tone(520,.12,(1,.4),6),1),(.05,tone(780,.1,(1,.3),6),.8)]),.4)
save('order',mix(.2,[(0,drum(150,.15),1),(.06,tone(660,.12,(1,.3),6),.4)]),.5)
save('attack',mix(.35,[(0,drum(110,.3),1),(0,brass(220,.3,.02),.4)]),.6)
save('deny',mix(.25,[(0,tone(190,.12,(1,.6,.4),4),1),(.11,tone(150,.13,(1,.6,.4),4),1)]),.45)
save('place',mix(.3,[(0,drum(120,.25),1),(.03,bp(noise(.2),400,2500)*env(.2,.002,8),.5)]),.6)
save('built',mix(.8,[(0,bp(noise(.05),900,4000)*env(.05),.7),(.13,bp(noise(.05),900,4000)*env(.05),.7),(.26,bell(523,.5),.5),(.36,bell(784,.44),.5)]),.55)
save('ready',mix(.35,[(0,pluck(392,.3),1),(.08,pluck(587,.27),1)]),.45)
save('coin',mix(.4,[(0,bell(1900,.25,7),1),(.07,bell(2500,.3,7),.8)]),.4)
save('sword',mix(.28,[(0,bell(2300,.25,9),.6),(0,bell(3170,.2,9),.4),(0,hp(noise(.06),2500)*env(.06),.8)]),.55)
save('arrow',mix(.25,[(0,bp(noise(.22),1500,6000)*env(.22,.03,7),1),(0,sweep(300,120,.08),.6)]),.5)
save('gun',mix(.35,[(0,hp(noise(.3),500)*env(.3,.001,16),1),(0,sweep(260,60,.15,6),1)]),.6)
save('cannon',mix(1.0,[(0,sweep(170,38,.7,6),1.2),(0,lp(noise(.9),1400)*env(.9,.001,9),1)]),.8)
save('catapult',mix(.5,[(0,drum(90,.3),1),(.02,bp(noise(.35),300,1800)*env(.35,.03,6),.6)]),.65)
save('boom',mix(1.2,[(0,sweep(130,30,.9,5),1.1),(0,lp(noise(1.1),900)*env(1.1,.002,7),1.2)]),.8)
save('collapse',mix(1.8,[(i*.11,lp(noise(.7),1200-i*70)*env(.7,.004,8),1-.06*i) for i in range(10)]+[(0,sweep(90,30,1.2,5),1)]),.75)
save('bell',mix(1.6,[(0,bell(440,1.2),1),(.4,bell(440,1.2),1)]),.6)
save('alarm',mix(1.1,[(0,brass(311,.3,.02),1),(.33,brass(311,.3,.02),1),(.66,brass(392,.42,.02),1),(0,drum(80,.4),.7),(.66,drum(80,.4),.7)]),.65)
save('horn',mix(1.6,[(0,brass(147,.6,.08),1),(.5,brass(220,1.0,.08),1),(0,drum(60,.6),.6)]),.7)
save('tech',mix(1.0,[(i*.09,bell(f,.7),.7) for i,f in enumerate([523,659,784])]),.5)
def fan(ns,step,last): return mix(step*(len(ns)-1)+last,[(i*step,sum(brass(f,last if i==len(ns)-1 else step*1.05,.03) for f in c),.5) for i,c in enumerate(ns)]+[(i*step,drum(75,.5),.6) for i in range(len(ns))])
save('age',fan([(262,330),(330,392),(392,523,659)],.28,1.6),.75)
save('victory',fan([(262,330,392),(262,330,392),(349,440,523),(392,494,587),(523,659,784)],.34,2.4),.8)
save('defeat',fan([(220,262,330),(196,233,294),(175,208,262),(147,175,220)],.6,2.0),.7)
# music: slow modal piece, 88 s, loops
if len(sys.argv)<2:
    bpm=80; b=60/bpm; bars=30; L=bars*4*b; P=[]
    D=293.66; sc=[0,2,3,5,7,9,10]
    def nt(d,o=0): return D*2**((sc[d%7]+12*(d//7+o))/12)
    prog=[0,0,3,4, 0,5,3,4, 2,6,3,0]
    mel=[[(0,4,1.5),(1.5,5,.5),(2,4,1),(3,2,1)],[(0,3,2),(2,2,1),(3,1,1)],[(0,2,1.5),(1.5,3,.5),(2,5,2)],[(0,4,3),(3,2,1)],[(0,7,1.5),(1.5,6,.5),(2,5,1),(3,4,1)],[(0,5,2),(2,3,2)],[(0,2,1),(1,3,1),(2,1,2)],[(0,0,3.5)]]
    for k in range(bars):
        r=prog[k%len(prog)]; at=k*4*b
        for i,d in enumerate([0,2,4,2,7,4,2,4]): P.append((at+i*b/2,pluck(nt(r+d,-1),1.6),.34 if i%2 else .42))
        for d in (0,4): P.append((at,lp(brass(nt(r+d,-2),4*b+.3,.7),500),.34))
        if k>=4 and k%15!=14: P+= [(at,drum(58,.7),.5),(at+2.5*b,drum(80,.4),.24),(at+3*b,drum(80,.4),.3)]
        if 4<=k<12 or 16<=k<28:
            f=flute if k<20 else (lambda q,d:brass(q,d,.08)*.8)
            for o,d,l in mel[(k-4)%8]: P.append((at+o*b,f(nt(d,0 if k<20 else -1),l*b+.08),.26))
    x=mix(L+3,P); n=int(L*R); x[:len(x)-n]+=x[n:]; x=x[:n]
    X=x+.22*np.roll(x,3001)+.16*np.roll(x,7102)+.1*np.roll(x,12403) # echoes that wrap, so the loop has no seam
    save('music',X,.7)
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f'{OUT}/music.wav','-c:a','libvorbis','-q:a','2',f'{OUT}/music.ogg'],check=True); os.remove(f'{OUT}/music.wav')
