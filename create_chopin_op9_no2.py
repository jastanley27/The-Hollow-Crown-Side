#!/usr/bin/env python3
"""Render a game-ready piano arrangement of Chopin's public-domain Nocturne Op.9 No.2.
The notes are encoded as a MIDI arrangement; rendering uses a local GM piano soundfont.
"""
from pathlib import Path
import pretty_midi, ctypes, ctypes.util, wave, numpy as np

ROOT=Path(__file__).resolve().parent
pm=pretty_midi.PrettyMIDI(initial_tempo=90, resolution=480)
piano=pretty_midi.Instrument(program=0, name='Concert grand piano')
# 12/8, E-flat major. Durations are eighth-note units; melody follows the opening
# theme and its characteristic pickup, long-note contour and cadential turns.
# A game-length arrangement presents the theme, a contrasting phrase and return.
E=0.5 # quarter-note beats per eighth
bar=6.0 # six quarter beats = 12 eighths
# Harmony for the 16-bar game arrangement (E-flat major nocturne language).
chords=[('Eb', [51,55,58,63]),('Bb7',[46,50,53,56]),('Eb',[51,55,58,63]),('Bb7',[46,50,53,56]),
        ('Ab',[44,48,51,56]),('Eb/G',[43,46,51,55]),('Fm7',[41,44,48,51]),('Bb7',[46,50,53,56]),
        ('Eb',[51,55,58,63]),('Cm7',[48,51,55,58]),('Fm7',[41,44,48,51]),('Bb7',[46,50,53,56]),
        ('Ab',[44,48,51,56]),('Eb/Bb',[46,51,55,58]),('Bb7',[46,50,53,56]),('Eb',[51,55,58,63])]
# Top line approximates the famous opening theme in concert pitch; notes are MIDI.
melody=[
 [(70,1),(79,3),(77,2),(75,2),(74,1),(72,1),(70,2)],
 [(72,2),(75,2),(82,2),(80,2),(79,2),(77,2)],
 [(75,3),(74,1),(72,2),(70,2),(67,2),(70,2)],
 [(75,2),(79,2),(77,2),(75,2),(74,2),(72,2)],
 [(68,3),(77,2),(75,1),(73,2),(72,2),(68,2)],
 [(70,2),(74,2),(77,2),(75,2),(74,2),(70,2)],
 [(69,2),(72,2),(77,2),(76,2),(74,2),(72,2)],
 [(70,3),(74,2),(77,1),(82,2),(80,2),(79,2)],
 [(79,3),(77,1),(75,2),(74,2),(72,2),(70,2)],
 [(72,2),(75,2),(79,2),(82,2),(80,2),(79,2)],
 [(77,3),(76,1),(74,2),(72,2),(69,2),(72,2)],
 [(74,2),(77,2),(82,2),(80,2),(79,2),(77,2)],
 [(75,3),(79,2),(82,1),(80,2),(79,2),(77,2)],
 [(75,2),(74,2),(72,2),(70,2),(74,2),(77,2)],
 [(79,2),(82,2),(80,2),(79,2),(77,2),(74,2)],
 [(75,4),(74,1),(72,1),(70,6)],
]
# The piece is deliberately played as a nocturne: flexible phrase gaps, gentle dynamics,
# and small overlapping notes rather than quantized staccato game music.
for bi, seq in enumerate(melody):
    t=bi*bar
    cursor=t
    for ni,(pitch,dur8) in enumerate(seq):
        dur=dur8*E
        # Slight expressive rubato at phrase ends; maintain an unhurried pulse.
        start=cursor + (0.025 if ni else 0.0)
        end=cursor+dur*0.94
        vel=74 if bi not in (7,15) else 82
        piano.notes.append(pretty_midi.Note(velocity=vel,pitch=pitch,start=start,end=end))
        # Grace-note ornament on selected phrase turns, in Chopin's style.
        if ni in (1,4) and dur8>=2 and bi in (1,3,7,11,14):
            gp=pitch+2
            piano.notes.append(pretty_midi.Note(velocity=48,pitch=gp,start=start+0.035,end=min(start+0.13,end)))
        cursor += dur
# Rolling left-hand broken-chord accompaniment, 12 eighth notes per bar.
for bi,(_, chord) in enumerate(chords):
    t=bi*bar
    root=chord[0]-12
    # Root + upper chord tones in a gently rocking 3+3+3+3 pattern.
    arp=[root, chord[1]-12, chord[2]-12, chord[3]-12, chord[2]-12, chord[1]-12,
         root+12, chord[1], chord[2], chord[3], chord[2], chord[1]]
    for j,pitch in enumerate(arp):
        st=t+j*E
        dur=E*0.88
        vel=43 if j%3 else 52
        piano.notes.append(pretty_midi.Note(velocity=vel,pitch=pitch,start=st,end=st+dur))
# Soft inner harmony on downbeats to add depth without obscuring the melody.
for bi,(_, chord) in enumerate(chords):
    st=bi*bar
    for p in chord[1:3]:
        piano.notes.append(pretty_midi.Note(velocity=25,pitch=p+12,start=st,end=st+1.25))
pm.instruments.append(piano)
midi_path=ROOT/'Chopin_Nocturne_Op9_No2_Game_Arrangement.mid'
pm.write(str(midi_path))

# Render the MIDI through the system's General MIDI concert-piano soundfont.
libname=ctypes.util.find_library('fluidsynth')
if not libname: raise RuntimeError('libfluidsynth not found; MIDI was written but WAV render unavailable')
fs=ctypes.CDLL(libname)
# C signatures
fs.new_fluid_settings.restype=ctypes.c_void_p
fs.new_fluid_synth.restype=ctypes.c_void_p
fs.fluid_settings_setnum.argtypes=[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_double]
fs.fluid_settings_setint.argtypes=[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_int]
fs.fluid_synth_sfload.argtypes=[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_int]; fs.fluid_synth_sfload.restype=ctypes.c_int
fs.fluid_synth_program_select.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_int,ctypes.c_int]
fs.fluid_synth_noteon.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_int]
fs.fluid_synth_noteoff.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int]
fs.fluid_synth_write_float.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_void_p,ctypes.c_int,ctypes.c_int]
settings=fs.new_fluid_settings(); rate=44100
fs.fluid_settings_setnum(settings,b'synth.sample-rate',rate)
fs.fluid_settings_setnum(settings,b'synth.gain',0.7)
fs.fluid_settings_setnum(settings,b'synth.reverb.active',1)
fs.fluid_settings_setnum(settings,b'synth.chorus.active',0)
fs.fluid_settings_setint(settings,b'synth.polyphony',128)
synth=fs.new_fluid_synth(settings)
sf='/usr/share/sounds/sf2/TimGM6mb.sf2'
sfid=fs.fluid_synth_sfload(synth,sf.encode(),1)
if sfid<0: raise RuntimeError('Could not load General MIDI soundfont')
fs.fluid_synth_program_select(synth,0,sfid,0,0)
# events in seconds; note-offs before note-ons at the same timestamp
Evs=[]
for n in piano.notes:
    Evs.append((n.start,1,n.pitch,n.velocity)); Evs.append((n.end,0,n.pitch,0))
Evs.sort(key=lambda x:(x[0],x[1]))
endtime=max(n.end for n in piano.notes)+3.0
N=int(endtime*rate)
left=np.zeros(N,dtype=np.float32); right=np.zeros(N,dtype=np.float32)
li=ri=0; pos=0
for tm,on,pitch,vel in Evs:
    target=min(N,int(tm*rate))
    if target>pos:
        count=target-pos
        l=np.zeros(count,dtype=np.float32); r=np.zeros(count,dtype=np.float32)
        fs.fluid_synth_write_float(synth,count,l.ctypes.data,0,1,r.ctypes.data,0,1)
        left[pos:target]=l; right[pos:target]=r; pos=target
    if on: fs.fluid_synth_noteon(synth,0,pitch,vel)
    else: fs.fluid_synth_noteoff(synth,0,pitch)
if pos<N:
    count=N-pos; l=np.zeros(count,dtype=np.float32); r=np.zeros(count,dtype=np.float32)
    fs.fluid_synth_write_float(synth,count,l.ctypes.data,0,1,r.ctypes.data,0,1)
    left[pos:]=l; right[pos:]=r
# Normalize with headroom; export 16-bit stereo PCM.
a=np.column_stack((left,right)); peak=np.max(np.abs(a)) or 1.0; a=np.clip(a*(0.88/peak),-1,1)
with wave.open(str(ROOT/'Chopin_Nocturne_Op9_No2_Game_Arrangement.wav'),'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(rate); w.writeframes((a*32767).astype('<i2').tobytes())
print('Rendered',len(a)/rate,'seconds; peak',peak,'sfid',sfid)
