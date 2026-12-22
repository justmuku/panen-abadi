import numpy as np, subprocess, sys, os
from scipy.signal import fftconvolve, butter, sosfilt
SR=32000; R=np.random.default_rng(7)
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','suara'); os.makedirs(OUT,exist_ok=True)
def f(m): return 440*2**((m-69)/12)
def T(d): return np.arange(int(d*SR))/SR
def lp(x,c,o=2): return sosfilt(butter(o,c,'low',fs=SR,output='sos'),x)
def hp(x,c,o=2): return sosfilt(butter(o,c,'high',fs=SR,output='sos'),x)
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def fade(x,a=.004,r=.03):
    n=int(a*SR); m=int(r*SR); x[:n]*=np.linspace(0,1,n); x[-m:]*=np.linspace(1,0,m); return x
# --- alat musik ---
def kalimba(m,d,v):
    t=T(1.6); q=f(m); y=np.sin(2*np.pi*q*t)*np.exp(-t*3.2)+.28*np.sin(2*np.pi*q*2.01*t)*np.exp(-t*5)+.16*np.sin(2*np.pi*q*5.42*t)*np.exp(-t*22)
    return fade(y,.002)*v*.5
def gitar(m,d,v):
    t=T(max(1.2,min(d*1.6,2.6))); q=f(m); y=0
    for n in range(1,12):
        if q*n>13000: break
        y=y+np.sin(2*np.pi*q*n*(1+.00015*n*n)*t)*abs(np.sin(n*np.pi*.19))/n**1.05*np.exp(-t*(1.3+.75*n))
    return fade(y,.002,.12)*v*.55
def uku(m,d,v):
    t=T(.8); q=f(m); y=0
    for n in range(1,9): y=y+np.sin(2*np.pi*q*n*t)*abs(np.sin(n*np.pi*.27))/n**1.1*np.exp(-t*(5+1.6*n))
    return fade(y,.002,.05)*v*.5
def suling(m,d,v):
    d=max(d*.98,.18); t=T(d+.12); q=f(m); vib=1+.0045*np.clip((t-.25)*3,0,1)*np.sin(2*np.pi*5.1*t)
    ph=2*np.pi*q*np.cumsum(vib)/SR
    y=np.sin(ph)+.22*np.sin(2*ph)+.09*np.sin(3*ph)+.03*np.sin(4*ph)
    br=bp(R.standard_normal(len(t)),q*.9,min(q*2.4,14000))*.07
    e=np.minimum(1,t/.07)*np.where(t<d,1,np.exp(-(t-d)*40))*(.86+.14*np.exp(-t*4))
    return fade((y+br)*e,.004,.04)*v*.3
def kotak(m,d,v):  # kotak musik
    t=T(2.2); q=f(m); y=np.sin(2*np.pi*q*t)*np.exp(-t*2.1)+.35*np.sin(2*np.pi*q*3.0*t)*np.exp(-t*4.5)+.2*np.sin(2*np.pi*q*6.3*t)*np.exp(-t*12)
    return fade(y,.001,.1)*v*.36
def bonang(m,d,v):
    t=T(1.8); q=f(m); y=0
    for r,a,k in [(1,1,2.6),(1.52,.34,5),(2.0,.4,4),(2.76,.22,8),(4.1,.1,14)]: y=y+a*np.sin(2*np.pi*q*r*t)*np.exp(-t*k)
    return fade(y,.002,.1)*v*.36
def gong(m,d,v):
    t=T(4.5); q=f(m); y=0
    for r,a,k in [(1,1,.8),(1.005,.7,.9),(2.02,.35,1.6),(2.7,.2,2.5)]: y=y+a*np.sin(2*np.pi*q*r*t)*np.exp(-t*k)
    return fade(y,.012,.3)*v*.42
def marimba(m,d,v):
    t=T(.9); q=f(m); y=np.sin(2*np.pi*q*t)*np.exp(-t*6)+.3*np.sin(2*np.pi*q*3.95*t)*np.exp(-t*18)
    return fade(y,.002)*v*.55
def pad(m,d,v):
    t=T(d+1.2); q=f(m); y=0
    for dt in (-.0025,.0,.0028):
        for n in range(1,6): y=y+np.sin(2*np.pi*q*n*(1+dt)*t+n*dt*900)/n**1.9
    e=np.minimum(1,t/1.0)*np.where(t<d,1,np.maximum(0,1-(t-d)/1.2))
    return y*e*v*.085
def bas(m,d,v):
    t=T(d*.95+.1); q=f(m); y=np.sin(2*np.pi*q*t)+.3*np.sin(4*np.pi*q*t)*np.exp(-t*5)+.1*np.sin(6*np.pi*q*t)*np.exp(-t*8)
    return fade(y*np.exp(-t*1.1),.006,.08)*v*.42
def kocok(m,d,v): t=T(.09); return hp(R.standard_normal(len(t)),6000)*np.exp(-t*55)*np.minimum(1,t/.012)*v*.13
def kendang(m,d,v):
    t=T(.35); lo=m<50; q=(92 if lo else 210)*(1+.6*np.exp(-t*38)); y=np.sin(2*np.pi*np.cumsum(q)/SR)*np.exp(-t*(10 if lo else 19))
    return fade(y+bp(R.standard_normal(len(t)),300,2600)*np.exp(-t*80)*.35,.001)*v*.55
def tepuk(m,d,v): t=T(.16); return bp(R.standard_normal(len(t)),900,3800)*(np.exp(-t*40)+.6*np.exp(-np.abs(t-.014)*170))*v*.2
# --- partitur ---
MAJ=[0,2,4,5,7,9,11]; MIN=[0,2,3,5,7,8,10]; DOR=[0,2,3,5,7,9,10]; PEL=[0,1,3,7,8]
def deg(root,sc,d): n=len(sc); d-=1; return root+12*(d//n)+sc[d%n]
def parse(s):  # "5:1 6:.5 -:1 8:2"
    out=[];b=0
    for w in s.replace('|',' ').split():
        a,l=w.split(':'); l=float(l); out.append((None if a=='-' else int(a),b,l)); b+=l
    return out,b
def ir(sec=1.6,seed=3):
    r=np.random.default_rng(seed); n=int(sec*SR); t=np.arange(n)/SR; e=np.exp(-t*4.2); e[:int(.012*SR)]=0
    h=np.stack([lp(r.standard_normal(n),5200)*e,lp(r.standard_normal(n),5200)*e]); return h/np.sqrt((h**2).sum(1,keepdims=True))
IR=ir()
class Lagu:
    def __init__(s,bpm,beats): s.b=60/bpm; s.n=int(beats*s.b*SR); s.dry=np.zeros((2,s.n+6*SR)); s.wet=np.zeros((2,s.n+6*SR))
    def main(s,ins,m,b,l,v=1,pan=0,wet=.25,hum=.008):
        y=ins(m,l*s.b,v*(1+R.uniform(-.08,.08))); i=max(0,int(b*s.b*SR+R.uniform(0,hum)*SR)); y=y[:s.dry.shape[1]-i]
        g=np.array([[np.cos((pan+1)*np.pi/4)],[np.sin((pan+1)*np.pi/4)]])*y
        s.dry[:,i:i+len(y)]+=g; s.wet[:,i:i+len(y)]+=g*wet
    def simpan(s,nama,target=-17,q=2):
        w=np.stack([fftconvolve(s.wet[c],IR[c]) for c in (0,1)])[:,:s.dry.shape[1]]
        x=s.dry+w; y=x[:,:s.n].copy(); t=x[:,s.n:]; k=min(t.shape[1],s.n); y[:,:k]+=t[:,:k]   # ekor menyambung ke awal
        y=np.stack([hp(np.concatenate([c[-SR:],c]),35)[SR:] for c in y])
        r=np.sqrt((y**2).mean()); y*=10**(target/20)/r; y=np.tanh(y*1.05)/1.05
        tulis(nama,y,q)
def tulis(nama,y,q=2,wav=False):
    y=np.atleast_2d(y); pk=np.abs(y).max(); 
    if pk>.97: y=y*.97/pk
    raw=(y.T*32767).astype('<i2').tobytes(); p=f'{OUT}/{nama}.'+('wav' if wav else 'ogg')
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(SR),'-ac',str(y.shape[0]),'-i','-']+(['-c:a','pcm_s16le'] if wav else ['-c:a','libvorbis','-q:a',str(q)])+['-map_metadata','-1','-fflags','+bitexact',p],input=raw,check=True)
    print(f'{nama:12s} {y.shape[1]/SR:6.1f}s puncak={pk:.2f} rms={20*np.log10(np.sqrt((y**2).mean())+1e-9):.1f} {os.path.getsize(p)//1024}KB')
def chord(root,sc,d,sev=False): return [deg(root,sc,d+k) for k in ((0,2,4,6) if sev else (0,2,4))]
def arp(L,ins,root,sc,prog,pola,v,pan,b0=0,per=4,wet=.25):
    for i,c in enumerate(prog):
        ch=chord(root,sc,c); ch=ch+[ch[0]+12,ch[1]+12]
        for (k,b,l) in pola: L.main(ins,ch[k],b0+i*per+b,l,v*(1.12 if b==0 else 1),pan,wet)
def garis(L,ins,root,sc,s,b0,v,pan=0,wet=.35):
    o,_=parse(s)
    for d,b,l in o:
        if d is not None: L.main(ins,deg(root,sc,d),b0+b,l,v,pan,wet)
A8=[(0,0,1),(2,.5,1),(3,1,1),(2,1.5,1),(4,2,1),(3,2.5,1),(2,3,1),(3,3.5,1)]
# Tema utama desa: 5 6 8 9 | 10 ... dipakai ulang di beberapa lagu
TEMA_A="5:.5 6:.5 8:1 9:1 10:1 | 9:1.5 8:.5 6:2 | 5:.5 6:.5 8:1 10:1 12:1 | 10:1 9:2 -:1"
TEMA_B="5:.5 6:.5 8:1 9:1 10:1 | 12:1.5 10:.5 9:1 8:1 | 6:1 8:1 9:1 6:1 | 8:3 -:1"
TEMA_C="13:1 12:1 10:2 | 9:1 10:1 8:2 | 6:1 8:1 9:1 10:1 | 9:3 -:1"
def semi():
    L=Lagu(94,128); P=[1,5,6,4,1,5,4,1,6,4,1,5,4,5,1,1]
    for r in (0,64):
        arp(L,gitar,55,MAJ,P,A8,.52,-.35,r)
        for i,c in enumerate(P): L.main(bas,deg(31,MAJ,c),r+i*4,2,.8,0,.05); L.main(bas,deg(31,MAJ,c+4 if c<4 else c),r+i*4+2,2,.55,0,.05)
        ins,v=(suling,.8) if r==0 else (kalimba,.95)
        for j,s in enumerate([TEMA_A,TEMA_B,TEMA_C,TEMA_B]): garis(L,ins,67,MAJ,s,r+j*16,v,.15)
        if r: 
            for j,s in enumerate(["-:4 | 5:4 | 6:4 | 5:4","3:4 | 5:4 | 6:2 5:2 | 5:4","6:4 | 5:4 | 3:4 | 7:4","4:4 | 5:4 | 5:4 | 5:4"]): garis(L,suling,67,MAJ,s,r+j*16,.36,-.2)
            for b in range(0,64): L.main(kocok,0,r+b+.5,1,.7,.4,.1)
        for i,c in enumerate(P):
            for m in chord(55,MAJ,c): L.main(pad,m,r+i*4,4,.5,.1,.4)
    L.simpan('lagu_semi')
def panas():
    L=Lagu(108,128); P=[1,4,5,1,6,4,5,5,1,4,5,1,1,4,5,1]; S=[(0,.3),(1,.7),(1.5,.45),(2.5,.7),(3,.5),(3.5,.45)]
    m=["10:.5 9:.5 8:.5 9:.5 10:1 12:1 | 13:1 12:.5 10:.5 8:2 | 9:.5 10:.5 9:.5 8:.5 7:1 9:1 | 8:3 -:1","13:.5 12:.5 13:.5 15:.5 13:1 10:1 | 11:1 10:.5 9:.5 8:2 | 9:.5 9:.5 10:.5 11:.5 12:1 11:1 | 9:3 -:1"]
    for r in (0,64):
        for i,c in enumerate(P):
            ch=chord(62,MAJ,c)
            for b,v in S:
                for k,n in enumerate(ch): L.main(uku,n,r+i*4+b+k*.03,.5,v*.6,-.35,.15)
            for b,d in ((0,c),(1.5,c),(2,c+4),(3,c+2)): L.main(bas,deg(38 if True else 0,MAJ,d)-(12 if d>5 else 0),r+i*4+b,1,.75,0,.04)
        for j in range(4): garis(L,marimba if r==0 else suling,62,MAJ,m[0] if j in (0,2) else m[1] if j==1 else m[0].replace('8:3','8:1 10:1 8:1'),r+j*16,.85 if r==0 else .62,.2)
        for b in np.arange(0,64,.5): L.main(kocok,0,r+b,.5,.95 if b%1 else .5,.45,.1)
        for b in range(0,64,2): L.main(kendang,40,r+b,1,.4,0,.1); L.main(tepuk,0,r+b+1,1,.55,.1,.3)
    L.simpan('lagu_panas')
def gugur():
    L=Lagu(82,128); P=[1,6,3,7,1,6,4,5,6,7,1,3,4,5,1,1]
    m=["8:1.5 9:.5 10:2 | 10:1 9:1 8:1 6:1 | 5:2 7:1 9:1 | 7:3 -:1","8:1.5 9:.5 10:1 12:1 | 13:2 12:1 10:1 | 11:1 10:1 8:1 6:1 | 7:3 -:1","13:2 12:1 10:1 | 9:2 11:2 | 10:1.5 9:.5 8:1 5:1 | 7:3 -:1","6:1 8:1 11:1 10:1 | 9:1 7:1 5:2 | 8:4 | -:4"]
    for r in (0,64):
        arp(L,gitar,57,MIN,P,[(0,0,2),(2,1,1),(3,1.5,1),(4,2,1.5),(3,3,1),(2,3.5,1)],.6,-.25,r)
        for i,c in enumerate(P):
            L.main(bas,deg(33,MIN,c),r+i*4,3.5,.75,0,.05)
            for n in chord(57,MIN,c): L.main(pad,n,r+i*4,4,.6,.15,.45)
        for j,s in enumerate(m): garis(L,suling if r==0 else kalimba,69,MIN,s,r+j*16,.72 if r==0 else .9,.2,.45)
    L.simpan('lagu_gugur',-18)
def dingin():
    L=Lagu(72,96); P=[1,3,4,1,6,3,4,5,4,3,2,1]
    m="5:1 8:1 10:2 | 9:1 7:1 5:2 | 6:1 8:1 11:1 10:1 | 8:3 -:1 | 10:1 9:1 8:1 6:1 | 7:1 5:1 3:2 | 4:1 6:1 8:1 6:1 | 9:3 -:1 | 11:1 10:1 8:2 | 10:1 9:1 7:2 | 6:1 9:1 8:1 6:1 | 8:3 -:1"
    for r in (0,48):
        for i,c in enumerate(P):
            for n in chord(53,MAJ,c,True): L.main(pad,n,r+i*4,4,.75,-.1,.6)
            L.main(bas,deg(29,MAJ,c)+12,r+i*4,4,.45,0,.1)
            ch=chord(65,MAJ,c)
            for k,b in ((0,.5),(1,1.5),(2,2.5),(1,3.5)): L.main(kotak,ch[k]+12,r+i*4+b,1,.32,-.45,.7)
        garis(L,kotak if r==0 else suling,65+(12 if r==0 else 0),MAJ,m,r,.9 if r==0 else .6,.15,.7)
    L.simpan('lagu_dingin',-19)
def malam():
    L=Lagu(60,64); P=[1,6,4,5,1,3,4,1]
    for i in range(16):
        c=P[i%8]
        for n in chord(48,MAJ,c,True): L.main(pad,n+(12 if n<50 else 0),i*4,4,.8,(-1)**i*.2,.7)
        L.main(bas,deg(36,MAJ,c),i*4,4,.42,0,.1)
    m="5:2 8:2 | 9:1 8:1 6:2 | -:2 6:1 8:1 | 9:4 | 10:2 9:1 8:1 | 7:2 5:2 | 6:1 8:1 9:1 8:1 | 8:4 | -:4 | 12:2 10:2 | 9:1 10:1 8:2 | 9:4 | -:2 5:1 6:1 | 9:2 7:2 | 6:3 5:1 | 5:4"
    garis(L,kalimba,72,MAJ,m,0,.62,.2,.9)
    for b,d in ((6,15),(19,17),(37,19),(51,15),(60,17)): L.main(kotak,deg(72,MAJ,d),b+.5,1,.22,-.6,1)
    L.simpan('lagu_malam',-21)
def festival():
    L=Lagu(126,128)
    pol=[[1,3,4,3,1,3,5,4],[1,3,4,5,6,5,4,3],[4,5,6,5,4,3,1,3],[3,4,3,1,3,4,5,1]]
    for bar in range(32):
        p=pol[bar%4]; b0=bar*4
        for i,d in enumerate(p):
            L.main(bonang,deg(62,PEL,d),b0+i*.5,.5,.6,-.3,.3)
            if bar>=8: L.main(bonang,deg(74,PEL,d),b0+i*.5+.25,.25,.34,.4,.3)
        for b in (0,2): L.main(bonang,deg(50,PEL,p[int(b*2)]),b0+b,2,.8,.1,.3)
        for b,mm,v in ((0,40,.95),(.75,60,.5),(1.5,60,.7),(2,40,.7),(2.5,40,.6),(3,60,.8),(3.5,60,.5)): L.main(kendang,mm,b0+b,.5,v*.8,.05,.12)
        for b in (1,3): L.main(tepuk,0,b0+b,1,.6,.2,.3)
        if bar%4==0: L.main(gong,38,b0,8,1.0,0,.4)
        elif bar%4==2: L.main(gong,45,b0,4,.5,0,.4)
    m="6:1 8:.5 9:.5 8:1 6:1 | 5:1 6:.5 5:.5 4:1 3:1 | 4:.5 5:.5 6:1 8:1 9:1 | 8:3 -:1 | 11:1 10:.5 9:.5 8:1 9:1 | 6:1 8:.5 6:.5 5:1 4:1 | 3:.5 4:.5 5:1 6:.5 5:.5 4:1 | 6:3 -:1"
    for r in (16,48,96): garis(L,suling,62,PEL,m if r!=48 else m,r+ (0),.72,.15,.4)
    L.simpan('lagu_festival',-17)
def pulau():
    L=Lagu(112,128); P=[1,1,4,5,1,6,2,5,4,5,3,6,2,5,1,1]
    for r in (0,64):
        for i,c in enumerate(P):
            ch=chord(60,MAJ,c)
            for b,v in ((.5,.6),(1.5,.6),(2,.35),(2.5,.6),(3.5,.6)):
                for k,n in enumerate(ch): L.main(uku,n,r+i*4+b+k*.025,.5,v*.6,-.4,.2)
            for b,d in ((0,c),(1.5,c+4),(3,c+2)): L.main(bas,deg(36,MAJ,d)-(12 if d>6 else 0),r+i*4+b,1.3,.8,0,.05)
            for b in (0,1.5,3): L.main(kendang,60,r+i*4+b,.5,.42,.3,.15)
        for b in np.arange(0,64,.5): L.main(kocok,0,r+b,.5,.8 if b%1 else .45,.5,.1)
        m="8:1 10:.5 12:1 10:.5 12:1 | 13:.5 12:.5 10:1 8:2 | 11:1 13:.5 11:1 10:.5 9:1 | 9:2.5 10:.5 9:1 | 8:1 10:.5 12:1 10:.5 12:1 | 13:1.5 15:.5 13:1 12:1 | 11:.5 10:.5 9:1 11:1 9:1 | 7:3 -:1 | 11:1 11:.5 13:1.5 11:1 | 12:1 12:.5 14:1.5 12:1 | 10:1 9:.5 10:.5 12:2 | 13:1 12:.5 10:.5 8:2 | 9:1 11:.5 13:1 11:.5 9:1 | 12:1 11:.5 9:.5 7:1 9:1 | 8:4 | -:4"
        garis(L,marimba if r==0 else kalimba,60,MAJ,m,r,.95,.2,.25)
        if r: garis(L,suling,60,MAJ,"-:32 | 4:4 | 5:4 | 7:4 | 6:4 | 9:4 | 7:4 | 8:4 | -:4",r,.4,-.2)
    L.simpan('lagu_pulau')
def rumah():
    L=Lagu(88,96); P=[1,6,4,5,3,6,2,5,4,5,3,6,2,5,1,1]
    m="10:2 9:1 | 8:2 6:1 | 6:1 8:1 9:1 | 9:3 | 10:2 12:1 | 13:2 12:1 | 11:1 10:1 9:1 | 9:3 | 13:2 11:1 | 12:2 9:1 | 10:1 9:1 7:1 | 8:2 6:1 | 6:1 9:1 11:1 | 10:1 9:1 7:1 | 8:3 | -:3"
    for r in (0,48):
        for i,c in enumerate(P):
            ch=chord(55,MAJ,c); L.main(bas,deg(43,MAJ,c)-12,r+i*3,2,.6,0,.05)
            for b in (1,2):
                for k,n in enumerate(ch): L.main(gitar,n,r+i*3+b+k*.02,1,.34,-.3,.25)
        garis(L,kalimba if r==0 else gitar,67,MAJ,m,r,.85,.2,.4)
    L.simpan('lagu_rumah',-19)
def tema():
    L=Lagu(84,64); P=[1,5,6,4,1,5,4,1,6,4,1,5,4,5,1,1]
    arp(L,gitar,55,MAJ,P,A8,.5,-.3)
    for i,c in enumerate(P):
        L.main(bas,deg(31,MAJ,c),i*4,3.6,.7,0,.05)
        for n in chord(55,MAJ,c): L.main(pad,n,i*4,4,.9,.1,.5)
    for j,s in enumerate([TEMA_A,TEMA_B,TEMA_C,TEMA_B]): garis(L,kalimba if j<2 else suling,67,MAJ,s,j*16,.9 if j<2 else .72,.15,.5)
    L.simpan('lagu_tema',-18)
# --- efek ---
def N(d): return R.standard_normal(int(d*SR))
def sfx():
    def e(d,k,a=.003): t=T(d); return np.minimum(1,t/a)*np.exp(-t*k)
    W=lambda n,y,g=.8: tulis('sfx_'+n,fade(y/np.abs(y).max()*g,.001,.01),wav=True)
    for i in range(3):
        W(f'rumput{i}',(bp(N(.16),1200+i*250,5200)*e(.16,34,.02)+.5*lp(N(.16),260)*e(.16,45)),.5)
        W(f'tanah{i}',(lp(N(.13),700+i*120)*e(.13,42)+.25*bp(N(.13),1500,4000)*e(.13,70)),.55)
        W(f'papan{i}',(np.sin(2*np.pi*(170+i*22)*T(.15))*e(.15,38)+.5*bp(N(.15),400,1800)*e(.15,60)),.55)
        W(f'pasir{i}',(bp(N(.2),900,6500)*e(.2,20,.035)),.4)
    W('cangkul',lp(N(.3),1100)*e(.3,20)+.6*np.sin(2*np.pi*95*T(.3))*e(.3,24)+.4*bp(N(.3),2000,6000)*e(.3,26,.03))
    t=T(.32); W('tebang',np.sin(2*np.pi*230*t*(1-.15*t))*e(.32,22)+.8*bp(N(.32),500,2600)*e(.32,48)+.3*np.sin(2*np.pi*610*t)*e(.32,40))
    y=np.zeros(int(1.5*SR)); 
    for i in range(22): p=int((.05+.9*(i/22)**1.4)*SR); s=bp(N(.09),700,4200)*e(.09,60)*(.3+i/22); y[p:p+len(s)]+=s
    s=lp(N(.45),420)*e(.45,9)*2.6; p=int(.98*SR); y[p:p+len(s)]+=s; W('tumbang',y)
    t=T(.5); W('tambang',sum(a*np.sin(2*np.pi*q*t)*np.exp(-t*k) for q,a,k in ((1870,.6,16),(2790,.45,20),(4310,.3,28),(760,.5,30)))+.7*bp(N(.5),900,5000)*e(.5,60))
    t=T(.85); y=np.zeros_like(t); 
    for i in range(46): p=R.uniform(0,.68); q=R.uniform(700,2300); d=.05; tt=T(d); s=np.sin(2*np.pi*q*(1+tt*5)*tt)*np.sin(np.pi*tt/d)*R.uniform(.3,1); k=int(p*SR); y[k:k+len(s)]+=s
    W('siram',y+bp(N(.85),2500,8000)*np.sin(np.pi*t/.85)*.9,.5)
    t=T(.55); W('cebur',lp(N(.55),2600)*e(.55,9,.01)+.7*np.sin(2*np.pi*(420*np.exp(-t*7)+140)*t)*e(.55,11))
    t=T(.2); W('ambil',np.sin(2*np.pi*(620+900*t/.2)*t)*e(.2,16)+.3*np.sin(2*np.pi*(1240+1800*t/.2)*t)*e(.2,22),.55)
    t=T(.45); W('koin',np.sin(2*np.pi*1319*t)*e(.45,18)*(t<.075)+np.where(t>=.07,np.sin(2*np.pi*1760*t)*np.exp(-np.maximum(t-.07,0)*9),0)+.3*np.where(t>=.07,np.sin(2*np.pi*3520*t)*np.exp(-np.maximum(t-.07,0)*14),0),.5)
    t=T(.06); W('klik',np.sin(2*np.pi*760*t)*e(.06,70)+.4*np.sin(2*np.pi*1500*t)*e(.06,110),.42)
    t=T(.12); W('ketik',np.sin(2*np.pi*430*t)*e(.12,60),.25)
    def mel(ns,ins=kalimba,g=.11,d=1.6):
        y=np.zeros(int((len(ns)*g+d+.8)*SR))
        for i,m in enumerate(ns):
            for mm in (m if isinstance(m,tuple) else (m,)): s=ins(mm,.4,1); k=int(i*g*SR); y[k:k+len(s)]+=s[:len(y)-k]
        w=fftconvolve(y,IR[0])[:len(y)]*.3; return y+w
    W('misi',mel([67,71,74,79,(83,86,91)]),.75); W('bab',mel([(55,62),67,71,74,(79,83)],gitar,.2,2.2),.75)
    W('hati',mel([76,81,(85,88)],kotak,.12),.6); W('pagi',mel([67,69,71,74,(79,83)],kotak,.16),.6); W('tidur',mel([79,74,71,67,(62,55)],kotak,.22),.55)
    W('gagal',mel([64,62,59],marimba,.14,.8),.5); W('dapat_ikan',mel([72,76,79,(84,88)],marimba,.08,.9),.65); W('naik',mel([60,64,67,72,(76,79,84)],bonang,.09,1.2),.6)
    t=T(.38); W('pintu',lp(N(.38),900)*e(.38,26)*.9+np.sin(2*np.pi*(240+120*np.sin(t*22))*t)*np.exp(-((t-.16)/.09)**2)*.22+.8*np.where(t>.26,lp(N(.38),500)*np.exp(-np.maximum(t-.26,0)*45),0))
    t=T(.35); W('taruh',np.sin(2*np.pi*140*t)*e(.35,20)+.6*lp(N(.35),900)*e(.35,34))
    t=T(.28); W('lompat',np.sin(2*np.pi*(260+520*t)*t)*e(.28,13,.01)*.8+.2*bp(N(.28),800,3000)*e(.28,16),.35)
    t=T(.25); W('umpan',np.sin(2*np.pi*(880-900*t)*t)*e(.25,18)+.5*lp(N(.25),1800)*e(.25,24),.6)
    t=T(.12); W('gulung',bp(N(.12),2200,7000)*(np.sin(2*np.pi*42*t)>.2)*e(.12,8),.35)
    # hewan
    def suara(fr,d,h,br=.05,form=None):
        t=T(d); q=np.interp(t,np.linspace(0,d,len(fr)),fr); ph=2*np.pi*np.cumsum(q)/SR; y=sum(np.sin(n*ph)/n**h for n in range(1,16))+br*N(d)*3
        if form: y=sum(bp(y,a,b)*g for a,b,g in form)
        return y*np.sin(np.pi*np.linspace(0,1,len(t)))**.6
    y=np.zeros(int(1.0*SR)); 
    for i,(p,fr) in enumerate([(0,[430,520,410]),(.2,[430,510,400]),(.4,[450,700,820,560])]): s=suara(fr,.12 if i<2 else .34,.8,.1,[(500,1500,1),(1900,3300,.7)]); k=int(p*SR); y[k:k+len(s)]+=s
    W('ayam',y,.5); W('sapi',suara([118,150,146,128,104],1.35,.75,.04,[(150,600,1),(700,1200,.5)]),.6)
    W('kucing',suara([520,760,820,700,470],.62,.95,.03,[(600,1500,1),(2200,3400,.55)]),.5)
    y=np.zeros(int(.62*SR))
    for p in (0,.27): s=suara([300,470,250],.15,.6,.25,[(350,1200,1),(1300,2600,.6)]); k=int(p*SR); y[k:k+len(s)]+=s
    W('anjing',y,.6)
    t=T(1.1); y=suara([620,1050,980,900,760,520,340],1.1,.8,.08,[(700,1700,1),(2000,3600,.6)])*(1+.45*np.sin(2*np.pi*13*t)); W('kuda',y,.5)
    for i in range(2): W(f'derap{i}',np.sin(2*np.pi*(150+i*36)*T(.12))*e(.12,45)+.6*bp(N(.12),500,2200)*e(.12,60),.6)
    t=T(.5); W('peluit',np.sin(2*np.pi*(1700+700*np.sin(np.pi*np.clip(t/.42,0,1)))*t*1.0)*np.sin(np.pi*np.clip(t/.48,0,1))**.5+.05*N(.5),.35)
def loop(y,x=1.0):
    k=int(x*SR); a=y[:-k].copy(); w=np.linspace(0,1,k); a[:k]=a[:k]*np.sqrt(w)+y[-k:]*np.sqrt(1-w); return a
def ambien():
    W=lambda n,y,g=.5: tulis('alam_'+n,y/np.abs(y).max()*g,1)
    d=24; y=.012*lp(N(d),900)
    for _ in range(34):
        p=R.uniform(0,d-2.4); q=R.uniform(2300,4700); kind=R.integers(3); g=R.uniform(.12,.6)
        for j in range(R.integers(2,7)):
            l=R.uniform(.05,.13); t=T(l); sw={0:1+.25*t/l,1:1-.22*t/l,2:1+.12*np.sin(2*np.pi*t/l*2)}[int(kind)]
            s=np.sin(2*np.pi*q*np.cumsum(sw*np.ones_like(t))/SR)*np.sin(np.pi*t/l)**1.3*g; k=int((p+j*(l+.05))*SR); y[k:k+len(s)]+=s
    W('burung',loop(y),.35)
    d=16; t=T(d); y=np.zeros_like(t)
    for q,rate,ph,g in ((4150,2.1,0,.7),(4620,1.7,.35,.5),(3820,2.6,.6,.35)): 
        c=(t*rate+ph)%1; y+=np.sin(2*np.pi*q*t)*np.clip(np.sin(2*np.pi*31*t),0,1)*(c<.42)*np.sin(np.pi*np.clip(c/.42,0,1))*g
    W('jangkrik',loop(y+.01*lp(N(d),600)),.2)
    y=bp(N(14),700,9000,1)*.6+lp(N(14),500)*.25; W('hujan',loop(y),.42)
    y=lp(N(14),1500,1)+.5*bp(N(14),1500,6500,1)*(1+.2*lp(N(14),3)*40); W('air',loop(y),.45)
    d=22; t=T(d); env=.22+.78*np.clip(np.sin(2*np.pi*t/7.0-.6),0,1)**1.6; y=lp(N(d),900,1)*env+.35*bp(N(d),1200,7000,1)*np.roll(env,int(.5*SR))**2; W('laut',loop(y),.5)
    d=12; y=.15*lp(N(d),400)
    for _ in range(150): p=int(R.uniform(0,d-.05)*SR); s=bp(N(.03),900,6000)*np.exp(-T(.03)*180)*R.uniform(.2,1.6); y[p:p+len(s)]+=s
    W('api',loop(y),.35)
for n in (sys.argv[1:] or 'semi panas gugur dingin malam festival pulau rumah tema sfx ambien'.split()): globals()[n]()
