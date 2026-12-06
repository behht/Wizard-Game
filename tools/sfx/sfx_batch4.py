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

# ---- batch 4: witches + being drunk ----
# hiccup: short pitched-up gulp
d = 0.22; n = int(SR * d)
s1, _ = sweep(260, 520, d, 0.5)
x = s1 * env(n, 0.005, 0.12, 4) + 0.3 * bandpass(noise(d), 900, 3) * env(n, 0.002, 0.05, 6)
save('hiccup', x, 0.7)
# witch cackle: "heh heh heh HEHHH" from pitched, gritty bursts
parts = []
for i, (f, dur) in enumerate(((620, 0.11), (680, 0.11), (720, 0.11), (780, 0.12), (840, 0.34))):
    nn = int(SR * dur)
    tt = np.arange(nn) / SR
    vib = 1 + 0.08 * np.sin(2 * np.pi * 26 * tt)
    ph = 2 * np.pi * np.cumsum(f * vib * np.linspace(1.0, 1.1 if i < 4 else 0.7, nn)) / SR
    voice = np.sign(np.sin(ph)) * 0.4 + np.sin(ph * 2) * 0.3 + np.sin(ph * 3) * 0.2
    voice = bandpass(voice + 0.4 * noise(dur), np.full(nn, 1400.0), 1.5)
    parts.append(voice * env(nn, 0.01, dur * 0.8, 2.5))
    parts.append(np.zeros(int(SR * 0.05)))
save('witch_cackle', np.concatenate(parts), 0.75)
# broom whoosh: long airy pass-by
d = 1.6; n = int(SR * d); k = np.linspace(0, 1, n)
fc = 400 + 1600 * np.sin(np.pi * k) ** 2
x = bandpass(noise(d), fc, 0.8) * np.sin(np.pi * k) ** 1.5
save('broom_whoosh', x, 0.6)
# witch hit: shriek
d = 0.5; n = int(SR * d)
s1, _ = sweep(1400, 700, d, 0.7)
x = (np.sign(s1) * 0.3 + s1 * 0.5) * env(n, 0.01, 0.4, 2.0)
x = bandpass(x + 0.2 * noise(d), np.full(n, 1800.0), 1.2)
save('witch_hit', x, 0.7)
