"""Generate the original Hollow Crown theme: dark Romantic piano + low strings.
This is an original composition, not a recording or transcription of Chopin."""
import math, wave, struct
import numpy as np
from pathlib import Path
SR=22050; BPM=72; beat=60/BPM; bars=16; duration=bars*4*beat
N=int(SR*duration); t=np.arange(N,dtype=np.float64)/SR
mix=np.zeros(N,dtype=np.float64)
# C minor / Ab / Eb / G harmonic cycle with a descending, nocturne-like bass.
progressions=[([48,55,60,63,67],[36,43]),([44,51,56,60,63],[32,39]),([39,46,51,55,58],[27,34]),([43,50,55,59,62],[31,38])]

def add_note(start,dur,midi,amp,kind='piano'):
    i0=max(0,int(start*SR)); i1=min(N,int((start+dur)*SR))
    if i1<=i0:return
    tt=np.arange(i1-i0)/SR
    f=440*2**((midi-69)/12)
    if kind=='piano':
        # inharmonic-ish partials and fast hammer attack / long natural decay
        env=(1-np.exp(-tt*65))*np.exp(-tt*(1.35+max(0,midi-60)*.012))
        sig=(np.sin(2*np.pi*f*tt)+.48*np.sin(2*np.pi*f*2.003*tt)+.19*np.sin(2*np.pi*f*3.01*tt)+.08*np.sin(2*np.pi*f*4.02*tt))
    elif kind=='strings':
        env=np.minimum(1,tt*5)*np.exp(-tt*.38)
        sig=np.sin(2*np.pi*f*tt)+.3*np.sin(2*np.pi*f*2*tt)+.12*np.sin(2*np.pi*f*3*tt)
        sig=np.tanh(sig*1.25)
    else:
        env=np.minimum(1,tt*20)*np.exp(-tt*1.0)
        sig=np.sin(2*np.pi*f*tt)+.2*np.sin(2*np.pi*f*2*tt)
    mix[i0:i1] += amp*env*sig

# Slow sustained cello-like chord bed, two notes per bar.
for bar in range(bars):
    chord,bass=progressions[bar%4]
    st=bar*4*beat
    for n in (chord[0],chord[2],chord[4]): add_note(st,4*beat,n,.055,'strings')
    add_note(st,2*beat,bass[0],.12,'bass'); add_note(st+2*beat,2*beat,bass[1],.10,'bass')
    # Broken-chord piano: rolling 8ths with a rising then falling shape.
    pattern=[0,2,4,2,1,2,3,2]
    for k,idx in enumerate(pattern):
        note=chord[idx]
        add_note(st+k*.5*beat,1.05*beat,note,.20,'piano')
# Original plaintive melody, phrases with rests and falling answers.
melody=[(0,72),(1,75),(2,79),(3,75),(4,72),(5,70),(6,68),(7,None),
        (8,68),(9,72),(10,75),(11,80),(12,79),(13,75),(14,72),(15,None),
        (16,70),(17,75),(18,79),(19,82),(20,80),(21,79),(22,75),(23,None),
        (24,74),(25,72),(26,70),(27,67),(28,68),(29,70),(30,72),(31,None),
        (32,72),(33,75),(34,79),(35,84),(36,82),(37,79),(38,75),(39,None),
        (40,80),(41,79),(42,75),(43,72),(44,70),(45,68),(46,67),(47,None),
        (48,74),(49,77),(50,80),(51,84),(52,82),(53,80),(54,77),(55,None),
        (56,79),(57,75),(58,72),(59,70),(60,68),(61,67),(62,63),(63,None)]
for step,note in melody:
    if note is not None:
        start=step*.5*beat
        add_note(start,.88*beat,note,.16,'piano')
# Gentle stereo echo/reverb, no harsh clipping.
left=mix.copy(); right=mix.copy()
for delay,gain in ((.19,.20),(.37,.12),(.61,.07)):
    d=int(delay*SR); left[d:]+=mix[:-d]*gain; right[d:]+=mix[:-d]*gain*.82
# Fade edges and normalize safely.
f=max(1,int(.8*SR)); fade=np.ones(N); fade[:f]=np.linspace(0,1,f); fade[-f:]=np.linspace(1,0,f)
left*=fade; right*=fade
peak=max(np.max(np.abs(left)),np.max(np.abs(right)),1e-9); left=left/peak*.82; right=right/peak*.82
stereo=np.stack((left,right),axis=1)
out=Path(__file__).with_name('The_Hollow_Crown_Main_Theme.wav')
with wave.open(str(out),'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((stereo*32767).astype('<i2').tobytes())
print(out, duration)
