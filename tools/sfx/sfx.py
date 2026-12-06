import numpy as np, wave, os
SR=22050
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'audio', 'sfx')
rng=np.random.default_rng(42)
def t(d): return np.arange(int(SR*d))/SR
def noise(d): return rng.uniform(-1,1,int(SR*d))
def env(n, a, d_, curve=3.0):
    x=np.arange(n)/SR; e=np.minimum(x/max(a,1e-4),1.0)*np.exp(-np.maximum(x-a,0)*curve/max(d_,1e-4)); return e
def onepole_lp(x, fc):
    fc=np.broadcast_to(np.asarray(fc,float),x.shape); y=np.zeros_like(x); s=0.0
    a=1-np.exp(-2*np.pi*fc/SR)
    for i in range(len(x)): s+=a[i]*(x[i]-s); y[i]=s
    return y
def bandpass(x, fc, q=2.0):
    fc=np.broadcast_to(np.asarray(fc,float),x.shape); y=np.zeros_like(x); x1=x2=y1=y2=0.0
    for i in range(len(x)):
        w=2*np.pi*fc[i]/SR; al=np.sin(w)/(2*q); c=np.cos(w)
        b0=al; b2=-al; a0=1+al; a1=-2*c; a2=1-al
        yi=(b0*x[i]+b2*x2-a1*y1-a2*y2)/a0
        x2=x1; x1=x[i]; y2=y1; y1=yi; y[i]=yi
    return y
def hp(x,fc): return x-onepole_lp(x,fc)
def sweep(f0,f1,d,shape=1.0):
    k=np.linspace(0,1,int(SR*d))**shape; f=f0+(f1-f0)*k; return np.sin(2*np.pi*np.cumsum(f)/SR), f
def save(name,x,gain=0.9):
    x=np.asarray(x,float); m=np.max(np.abs(x)) or 1; x=x/m*gain
    fade=min(200,len(x)); x[-fade:]*=np.linspace(1,0,fade)
    with wave.open(os.path.join(OUT,name+'.wav'),'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
# fireball cast: whoosh
d=0.55; n=int(SR*d); k=np.linspace(0,1,n)
fc=300+1500*np.sin(np.pi*np.minimum(k*1.3,1))**2
x=bandpass(noise(d),fc,1.2)*env(n,0.05,0.45,2.5)+0.35*np.sin(2*np.pi*70*t(d))*env(n,0.02,0.3,3)
save('fireball_cast',x,0.8)
# fireball hit: poof
d=0.45; n=int(SR*d); x=onepole_lp(noise(d),900)*env(n,0.005,0.35,4)+0.8*np.sin(2*np.pi*np.cumsum(np.linspace(120,40,n))/SR)*env(n,0.003,0.25,5)
save('fireball_hit',x,0.85)
# bolt charge: rising magic hum
d=1.3; n=int(SR*d); k=np.linspace(0,1,n); f=180+520*k**1.5; vib=1+0.02*np.sin(2*np.pi*7*t(d))
ph=2*np.pi*np.cumsum(f*vib)/SR
x=(np.sin(ph)+0.4*np.sin(2*ph)+0.2*np.sin(3.01*ph))*np.minimum(k*4,1)*0.8+0.15*bandpass(noise(d),f*4,4)
save('bolt_charge',x,0.6)
# bolt fire: zap
d=0.4; n=int(SR*d); s,f=sweep(2200,250,d,0.4); mod=np.sin(2*np.pi*np.cumsum(f*1.5)/SR)
x=np.sin(2*np.pi*np.cumsum(f*(1+0.6*mod))/SR)*env(n,0.002,0.35,4)+0.4*hp(noise(d),3000)*env(n,0.001,0.05,6)
save('bolt_fire',x,0.85)
# bottle throw: swish
d=0.3; n=int(SR*d); k=np.linspace(0,1,n); x=bandpass(noise(d),900+2000*np.sin(np.pi*k),1.5)*np.sin(np.pi*k)**2
save('bottle_throw',x,0.6)
# glass shatter
d=0.8; n=int(SR*d); x=hp(noise(d),2500)*env(n,0.001,0.12,5)
tt=t(d)
for i in range(28):
    st=rng.uniform(0,0.35); fr=rng.uniform(2200,7000); dec=rng.uniform(0.05,0.3)
    e=np.where(tt>=st,np.exp(-(tt-st)/dec),0); x+=0.35*rng.uniform(0.3,1)*np.sin(2*np.pi*fr*tt)*e
x+=0.4*onepole_lp(noise(d),500)*env(n,0.001,0.08,5)
save('glass_shatter',x,0.85)
# jump: soft hup + cloth
d=0.22; n=int(SR*d); x=bandpass(noise(d),np.linspace(700,1100,n),2.5)*env(n,0.02,0.16,3)+0.4*bandpass(noise(d),2500,1)*env(n,0.01,0.1,4)
save('jump',x,0.55)
# double jump: magic whoosh + chime
d=0.9; n=int(SR*d); k=np.linspace(0,1,n); x=bandpass(noise(d),400+3000*k,1.5)*env(n,0.05,0.5,3)*0.7
for i,fr in enumerate([1046,1318,1568,2093]):
    st=0.05+i*0.07; e=np.where(tt[:n]>=st,np.exp(-(t(d)-st)/0.25),0) if False else np.where(t(d)>=st,np.exp(-(t(d)-st)/0.25),0)
    x+=0.35*np.sin(2*np.pi*fr*t(d))*e
save('double_jump',x,0.7)
# land: thud
d=0.2; n=int(SR*d); x=onepole_lp(noise(d),400)*env(n,0.002,0.12,5)+0.7*np.sin(2*np.pi*np.cumsum(np.linspace(90,45,n))/SR)*env(n,0.002,0.1,5)
save('land',x,0.6)
# huffs: breathy exhale, 2 variants
for i,fc in enumerate((850,1050)):
    d=0.32; n=int(SR*d); k=np.linspace(0,1,n); x=bandpass(noise(d),fc+300*np.sin(np.pi*k),1.8)*(np.sin(np.pi*k**0.6)**2)
    save(f'huff_{i+1}',x,0.5)
# goblin hurt: squeak
d=0.28; n=int(SR*d); k=np.linspace(0,1,n); f=700+500*np.sin(np.pi*k)-200*k; vib=1+0.05*np.sin(2*np.pi*30*t(d)); ph=2*np.pi*np.cumsum(f*vib)/SR
x=(np.sin(ph)+0.5*np.sin(2*ph)+0.25*np.sin(3*ph))*env(n,0.01,0.25,2.5)
save('goblin_hurt',x,0.7)
# goblin die: slide whistle up (yeet)
d=0.7; n=int(SR*d); s,f=sweep(350,1700,d,1.6); ph=2*np.pi*np.cumsum(f*(1+0.01*np.sin(2*np.pi*6*t(d))))/SR
x=(np.sin(ph)+0.15*np.sin(2*ph))*np.minimum(np.linspace(0,8,n),1)*np.linspace(1,0.3,n)+0.05*bandpass(noise(d),f,6)
save('goblin_die',x,0.6)
# pickup chime
d=0.5; x=np.zeros(int(SR*d))
for st,fr in ((0,1318),(0.09,1976)):
    e=np.where(t(d)>=st,np.exp(-(t(d)-st)/0.15),0); x+=np.sin(2*np.pi*fr*t(d))*e+0.3*np.sin(2*np.pi*fr*2*t(d))*e
save('pickup',x,0.6)
# brew success: bubbles + sparkle arpeggio
d=1.4; n=int(SR*d); x=np.zeros(n)
for i in range(30):
    st=rng.uniform(0,0.8); f0=rng.uniform(250,600); dd=rng.uniform(0.04,0.09)
    m=(t(d)>=st)&(t(d)<st+dd); tt2=t(d)-st; x+=np.where(m,np.sin(2*np.pi*(f0+f0*3*tt2/dd)*tt2)*np.sin(np.pi*np.clip(tt2/dd,0,1)),0)*0.5
for i,fr in enumerate([784,988,1175,1568,1976]):
    st=0.6+i*0.08; e=np.where(t(d)>=st,np.exp(-(t(d)-st)/0.3),0); x+=0.4*np.sin(2*np.pi*fr*t(d))*e
save('brew',x,0.7)
# drink: gulps
d=0.9; n=int(SR*d); x=np.zeros(n)
for st in (0.05,0.33,0.6):
    e=np.where(t(d)>=st,np.exp(-(t(d)-st)/0.06),0)*(t(d)>=st)
    x+=(onepole_lp(noise(d),700)*0.6+np.sin(2*np.pi*(160-60*np.clip(t(d)-st,0,1))*t(d)))*e
x+=0.3*bandpass(noise(d),1800,3)*env(n,0.75,0.12,4)*(t(d)>0.75)
save('drink',x,0.6)
# cauldron bubble loop (2s, wraps)
d=2.0; n=int(SR*d); x=np.zeros(n)
for i in range(26):
    st=rng.uniform(0,d); f0=rng.uniform(180,450); dd=rng.uniform(0.05,0.12)
    tt2=(t(d)-st)%d; m=tt2<dd; x+=np.where(m,np.sin(2*np.pi*(f0+f0*2.5*tt2/dd)*tt2)*np.sin(np.pi*np.clip(tt2/dd,0,1)),0)*rng.uniform(0.3,0.8)
x+=0.08*onepole_lp(noise(d),300)
with wave.open(os.path.join(OUT,'cauldron_loop.wav'),'wb') as w:
    x=x/np.max(np.abs(x))*0.6; w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
# ui click
d=0.06; n=int(SR*d); x=np.sin(2*np.pi*1800*t(d))*env(n,0.001,0.03,6)+0.3*hp(noise(d),4000)*env(n,0.001,0.01,6)
save('ui_click',x,0.5)
# geeked: wobbly dreamy swell
d=2.4; n=int(SR*d); k=np.linspace(0,1,n); x=np.zeros(n)
for fr in (220,277,330,415):
    wob=1+0.03*np.sin(2*np.pi*0.8*t(d)+fr)
    x+=np.sin(2*np.pi*np.cumsum(fr*wob)/SR)
x*=np.sin(np.pi*k)**1.5; x+=0.2*bandpass(noise(d),600+400*np.sin(2*np.pi*0.5*t(d)),3)*np.sin(np.pi*k)
save('geeked',x,0.6)
# player hurt: oof
d=0.3; n=int(SR*d); ph=2*np.pi*np.cumsum(np.linspace(220,140,n))/SR
x=(np.sin(ph)+0.5*np.sin(2*ph)+0.3*np.sin(3*ph))*env(n,0.01,0.22,3)*0.7+0.5*onepole_lp(noise(d),500)*env(n,0.002,0.08,5)
save('player_hurt',x,0.7)
print(sorted(os.listdir(OUT)))
