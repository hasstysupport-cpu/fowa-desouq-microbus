"""Synthesize original mono vehicle sounds for Godot. Run from project root."""
import wave
import numpy as np

hz = 24000
rng = np.random.default_rng(417)
def write(name,y):
    with wave.open("assets/sfx/"+name+".wav","wb") as f:
        f.setparams((1,2,hz,0,"NONE","NONE"))
        f.writeframes((y/np.max(np.abs(y))*29500).astype("<i2").tobytes())

t=np.arange(hz*2)/hz
noise=rng.normal(size=len(t))
def filtered(width):
    return np.mean([np.roll(noise,i) for i in range(width)],axis=0)
write("rolling",filtered(20)+.32*filtered(3)+.14*noise)
for name,hz0,rough in [("diesel",44,.43),("carry",53,.24),("rickshaw",29,.64)]:
    phase=2*np.pi*hz0*t+.08*np.sin(5*np.pi*t)
    pulse=np.maximum(0,np.cos(phase))**10
    tone=sum(np.sin(phase*k+.4*k*k)/k**.95 for k in range(1,12))
    write(name,tone+.38*np.sin(phase*.5)+rough*pulse*(1.5*filtered(5)+np.sin(phase*8)))
for name,freq,decay in [("knock",69,10),("shift",215,39)]:
    y=np.zeros_like(t)
    for start,amp in [(0,1),(.075,.52),(.139,.21)]:
        u=np.maximum(0,t-start)
        y+=amp*(np.sin(2*np.pi*freq*u)+.58*np.sin(2*np.pi*1.53*freq*u)+noise*np.exp(-22*u))*np.exp(-u*decay)*(u>0)
    write(name,y[:hz//2])
