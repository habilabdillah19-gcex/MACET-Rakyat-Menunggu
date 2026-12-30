import numpy as np
import wave, pathlib
p=pathlib.Path("assets/audio/fx")
sr=22050
rng=np.random.default_rng(921)
def make(name,y):
    y=np.clip(y,-.98,.98)
    with wave.open(str(p/(name+".wav")),"wb") as w:
        w.setparams((1,2,sr,0,"NONE","not compressed"))
        w.writeframes(np.int16(y*32767).tobytes())
def t(d): return np.arange(int(d*sr))/sr
def noise(n,alpha):
    x=rng.normal(0,1,n); a=np.exp(-np.arange(200)/alpha);a/=a.sum()
    z=np.convolve(x,a,mode='same');return z/max(abs(z))
# Integer periodic harmonic loops; small cyclic noise window to avoid discontinuity.
for name,base in [('van_engine',42),('bike_engine',72),('traffic',55)]:
    x=t(2); y=0*x
    for i in range(1,10):
        y+=.40/i*np.sin(2*np.pi*base*i*x+(i*.91))
    make(name,y+.12*noise(len(x),4)*np.sin(np.pi*x/2)**2)
x=t(2);make('wind',.67*noise(len(x),7)*(.8+.2*np.sin(2*np.pi*x)**2)*np.sin(np.pi*x/2)**.15)
x=t(1);make('squeal',.22*np.sin(2*np.pi*820*x+4*np.sin(2*np.pi*13*x))+.17*np.sin(2*np.pi*1370*x)+.24*noise(len(x),2))
x=t(.25);make('shift',(.52*noise(len(x),4)+.22*np.sin(2*np.pi*(95*x-80*x*x)))*np.exp(-18*x)*np.minimum(1,x*110))
x=t(.48);make('impact',(.64*noise(len(x),7)+.31*np.sin(2*np.pi*(65*x-31*x*x)))*np.exp(-8*x)*np.minimum(1,x*220))
# Nonmusical low heartbeat-like tension pulse; no melody or music.
x=t(.33);make('tension',.55*np.sin(2*np.pi*(58*x-25*x*x))*np.exp(-11*x)*np.minimum(1,x*100))
x=t(.22);make('alert',.24*np.sin(2*np.pi*580*x)*np.exp(-16*x)*np.minimum(1,x*100))
for material in ['metal','plastic','rubber']:
    for variant in range(3):
        x=t(.45 if material=='metal' else .32)
        if material=='metal':
            tone=.26*np.sin(2*np.pi*(380+variant*37)*x)+.15*np.sin(2*np.pi*(870+83*variant)*x)
            y=(.55*noise(len(x),2)+tone)*np.exp(-11*x)
        elif material=='plastic':
            y=(.62*noise(len(x),5)+.30*np.sin(2*np.pi*(140+variant*13)*x))*np.exp(-16*x)
        else:
            y=(.53*noise(len(x),18)+.37*np.sin(2*np.pi*(49+variant*6)*x))*np.exp(-12*x)
        make('impact_'+material+'_'+str(variant),y*np.minimum(1,x*250))
