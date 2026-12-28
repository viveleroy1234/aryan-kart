"""Generate an original instrumental arcade loop and read the map's own captions.
Requires Python+numpy and ffmpeg built with libflite. No sampled music is used.
"""
from pathlib import Path
import math
import re
import subprocess
import tempfile
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
RATE = 44100
BPM = 112
BEAT = 60 / BPM
BARS = 16
N = round(BARS * 4 * BEAT * RATE)
rng = np.random.default_rng(4137)
mix = np.zeros((N, 2), dtype=np.float64)

def pitch(n):
    return 440 * 2 ** ((n - 69) / 12)

def note(n, start, duration, volume, pan, kind):
    t = np.arange(max(1, round(duration * RATE))) / RATE
    f = pitch(n)
    phase = 2*np.pi*f*t
    attack = np.minimum(t / 0.035, 1)
    release = np.minimum((duration-t)/0.10, 1)
    env = np.maximum(0, attack*release)
    if kind == "pad":
        wav = 0.58*np.sin(phase) + 0.26*np.sin(phase*1.003) + .1*np.sin(phase*2)
        env *= np.minimum(t/.19, 1)
    elif kind == "bass":
        wav = 0.68*np.sin(phase)+0.22*np.sin(phase*2)+0.1*np.sin(phase*3)
        env *= np.exp(-t*1.6)
    else:
        wav = np.sin(phase)+.28*np.sin(phase*2)+.09*np.sin(phase*3)
        env *= np.exp(-t*3.4)
    signal = wav*env*volume
    idx = (round(start*RATE) + np.arange(len(t))) % N
    mix[idx, 0] += signal * math.sqrt((1-pan)/2)
    mix[idx, 1] += signal * math.sqrt((1+pan)/2)

def hit(start, kind):
    length = .20 if kind == "kick" else .13
    t = np.arange(round(length*RATE))/RATE
    if kind == "kick":
        snd = np.sin(2*np.pi*(44*t+42*(1-np.exp(-t*45))/45))*np.exp(-t*22)*.20
    else:
        raw = rng.standard_normal(len(t))
        hp = np.r_[raw[0], np.diff(raw)]
        snd = hp*np.exp(-t*(32 if kind=="snare" else 60))*(.04 if kind=="snare" else .018)
    idx = (round(start*RATE)+np.arange(len(t))) % N
    pan = .84 if kind=="hat" else 1
    mix[idx,0] += snd*pan
    mix[idx,1] += snd

# Distinct original progression and melody, composed for this project.
chords = [
    (38,[50,57,60,64]), (41,[53,57,60,67]), (36,[48,55,59,62]), (43,[50,55,58,65]),
    (38,[50,57,60,64]), (46,[53,58,62,69]), (41,[53,57,60,67]), (43,[50,55,58,65]),
    (36,[48,55,59,62]), (41,[53,57,60,67]), (38,[50,57,60,64]), (43,[50,55,58,65]),
    (46,[53,58,62,69]), (41,[53,57,60,67]), (43,[50,55,58,65]), (38,[50,57,60,64])]
phrases = [
    (0,69,0.65),(1.5,72,.5),(2.5,67,.8),
    (4.25,65,.65),(5.5,69,.65),(7,62,.7),
    (8,64,.55),(9.25,67,.7),(11,71,.65),
    (12.5,70,.7),(14,65,.7),(15,62,.85)]
for bar,(root,chord) in enumerate(chords):
    base = bar*4*BEAT
    for j,n in enumerate(chord):
        note(n,base,3.98*BEAT,.052,(-.5+j*.33),"pad")
    for step,n in enumerate([root,root+12,root+7,root]):
        note(n,base+step*BEAT,.76*BEAT,.12,0,"bass")
    for offset in (0,2,2.75):
        hit(base+offset*BEAT,"kick")
    for offset in (1,3):
        hit(base+offset*BEAT,"snare")
    for off in range(8):
        hit(base+off*.5*BEAT,"hat")
for block in range(4):
    for offset,n,duration in phrases:
        note(n if block%2==0 else n-2, (block*16+offset)*BEAT,duration*BEAT,.076,-.20,"lead")
        note(n if block%2==0 else n-2, (block*16+offset+.35)*BEAT,duration*BEAT,.026,.55,"lead")
mix = np.tanh(mix*1.25)
mix *= .88/max(1e-8, np.max(np.abs(mix)))
with tempfile.TemporaryDirectory() as tmp:
    source=Path(tmp)/"music.wav"
    with wave.open(str(source),"wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((mix*32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg","-v","error","-y","-i",str(source),"-c:a","libmp3lame","-q:a","4",str(GAME/"fiume.mp3")],check=True)
    story = (GAME/"fiume.gd").read_text().split("const STORY = [",1)[1].split("\n]",1)[0]
    lines=re.findall(r'\["[^"]+","([^"]+)"\]',story)
    if len(lines)!=7:
        raise RuntimeError(f"Expected 7 captions; got {len(lines)}")
    output=GAME/"fiume_voice"
    output.mkdir(exist_ok=True)
    for i,line in enumerate(lines):
        textfile=Path(tmp)/"caption.txt";textfile.write_text(line,encoding="utf-8")
        subprocess.run(["ffmpeg","-v","error","-y","-f","lavfi","-i",f"flite=textfile={textfile}:voice=rms",
                        "-af","highpass=f=85,lowpass=f=4600,volume=1.8,apad=pad_dur=0.15",
                        "-ac","1","-ar","22050","-c:a","libvorbis","-q:a","3",str(output/f"{i:02}.ogg")],check=True)
