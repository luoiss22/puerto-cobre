from pathlib import Path
import wave
import numpy as np

out = Path(__file__).resolve().parents[1] / 'assets' / 'radio'
out.mkdir(exist_ok=True)
sr = 22050

def compose(name, bpm, roots, melody, night):
    rng = np.random.default_rng(770 if night else 319)
    beat = 60 / bpm
    length = round(sr * beat * 64)
    mix = np.zeros((length, 2))
    def add(start, duration, midi, voice, gain, pan=0):
        t = np.arange(round(duration * sr * beat))/sr
        fade = np.minimum(1, (len(t)/sr - t)/.03)
        phase = 2*np.pi*440*2**((midi-69)/12)*t
        if voice == 'kick':
            y = np.sin(2*np.pi*(49*t+2.8*(1-np.exp(-37*t))))*np.exp(-12*t)
        elif voice in ('hat','snare'):
            noise = rng.normal(0,.38,len(t))
            y = (noise - np.roll(noise,1)*.84)*np.exp(-58*t)
            if voice=='snare':
                y = (noise+.28*np.sin(2*np.pi*185*t))*np.exp(-19*t)
        elif voice=='bass':
            y = (np.sin(phase)+.22*np.sin(phase*2)+.09*np.sin(phase*3))*np.exp(-2.6*t)
        elif voice=='keys':
            y = np.sin(phase+.8*np.sin(phase*2)*np.exp(-11*t))*np.exp(-4*t)
        elif voice=='pad':
            y = (np.sin(phase*1.003)+np.sin(phase*.998))*.5*np.minimum(t*6,1)*np.exp(-.6*t)
        else:
            y = (np.sin(phase+.08*np.sin(t*32))+.26*np.sin(phase*2)+.15*np.sin(phase*3))*np.exp(-3*t)
        y *= np.minimum(1,t*340)*fade*gain
        idx = (round(start*sr*beat)+np.arange(len(t)))%length
        mix[idx] += y[:,None]*np.array([1-pan,1+pan])
    for bar in range(16):
        base=4*bar
        root,third=roots[bar%len(roots)]
        for j,tone in enumerate((0,third,7,10 if third==3 else 11,14)):
            add(base,4,root+12+tone,'pad',.068,(j-2)*.24)
            for off in ([.5,2.5,3.5] if night else [.75,1.5,2.75,3.5]):
                add(base+off,.44,root+12+tone,'keys',.059,(2-j)*.19)
        for off,interval in ([(0,0),(.75,12),(1.5,0),(2,0),(2.75,7),(3.5,12)] if night else [(0,0),(1.5,7),(2.5,12),(3.25,7)]):
            add(base+off,.65,root+interval,'bass',.32)
        for off in ([0,1,2,3] if night else [0,1.75,2.5]):
            add(base+off,.56,0,'kick',.57)
        for off in (1,3):
            add(base+off,.42,0,'snare',.43)
        for i in range(8):
            add(base+i*.5,.23,0,'hat',.10 if i%2 else .05,(-1)**i*.34)
        if bar%8 in (3,7):
            for off in (3.25,3.75):
                add(base+off,.2,0,'snare',.18,.25)
        phrase=melody[(bar+(2 if bar>=8 else 0))%4]
        for i,note in enumerate(phrase):
            if note==0:continue
            when=base+[0,.75,1.5,2.25,2.75,3.5][i]
            pitch=note+(12 if bar in (6,14) else 0)
            voice='lead' if night else 'keys'
            add(when,.76,pitch,voice,.153,-.12)
            add(when+.75,.64,pitch,voice,.046,.54)
            add(when+1.5,.5,pitch,voice,.019,-.45)
    mix=np.tanh(mix*1.14)
    with wave.open(str(out/(name+'.wav')),'wb') as stream:
        stream.setparams((2,2,sr,0,'NONE','NONE'))
        stream.writeframes((mix*29200).astype('<i2').tobytes())

compose('brisa',96,[(41,4),(40,3),(38,3),(36,4)],
        [[69,0,72,76,74,72],[67,71,0,69,67,0],[65,69,72,0,69,64],[67,0,64,62,60,0]],False)
compose('neon',120,[(33,3),(41,4),(36,4),(43,4)],
        [[76,72,69,0,72,76],[77,0,76,72,69,0],[67,72,76,79,0,76],[74,71,0,67,71,74]],True)
