#!/usr/bin/env python3
"""Synthesize VetAware UI tones (no external samples). 44.1kHz 16-bit mono WAV.
Regenerate: python3 tool/generate_sounds.py
Assets are bundled for a future audio player; SoundService currently uses
SystemSound + HapticFeedback (no extra dependency), see sound_service.dart."""
import math, os, struct, wave
SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sounds")

def tone(freq, dur, vol=0.5, attack=0.008, decay=None):
    n = int(SR * dur); decay = decay or dur
    return [vol * math.sin(2*math.pi*freq*i/SR) * min(1, i/(SR*attack)) * math.exp(-3*i/(SR*decay)) for i in range(n)]

def seq(*parts):
    out = []
    for p in parts: out += p
    return out

def mix(*tracks):
    n = max(len(t) for t in tracks)
    return [sum(t[i] if i < len(t) else 0 for t in tracks) for i in range(n)]

def sweep(f0, f1, dur, vol=0.45):
    n=int(SR*dur); phase=0.0; out=[]
    for i in range(n):
        f=f0+(f1-f0)*i/n; phase+=2*math.pi*f/SR
        out.append(vol*math.sin(phase)*min(1,i/(SR*0.01))*math.exp(-2.2*i/n))
    return out

# Distinct original tone per notification event (iPhone-style: short,
# melodic, recognisable). No sampled/Apple sounds — pure synthesis.
SOUNDS = {
    "doctor_reply.wav": seq(tone(587.33,0.11,0.45), tone(880,0.20,0.45)),
    "ai_response.wav": seq(tone(1046.5,0.08,0.4), tone(1318.5,0.08,0.4), tone(1760,0.18,0.4)),
    "report_sent.wav": sweep(500, 1200, 0.28),
    "report_received.wav": seq(sweep(1200, 700, 0.18), tone(987.77,0.16,0.4)),
    "appointment.wav": mix(tone(1568,0.45,0.35,decay=0.3), tone(2093,0.45,0.18,decay=0.25)),
    "order.wav": seq(tone(784,0.09,0.45), tone(784,0.09,0.45), tone(1174.7,0.18,0.45)),
    "payment.wav": seq(tone(1318.5,0.09,0.4), tone(1760,0.22,0.45)),
    "security.wav": seq(tone(329.63,0.13,0.45), tone(329.63,0.20,0.45)),
    "tap.wav":     tone(880, 0.07, 0.35),
    "pop.wav":     tone(520, 0.10, 0.45, decay=0.05),
    "success.wav": seq(tone(659.25, 0.12, 0.45), tone(987.77, 0.22, 0.45)),
    "error.wav":   seq(tone(220, 0.14, 0.4), tone(174.61, 0.20, 0.4)),
    "chime.wav":   mix(tone(1318.5, 0.5, 0.3, decay=0.35), tone(1975.5, 0.5, 0.15, decay=0.3)),
    "message.wav": seq(tone(1046.5, 0.09, 0.4), tone(1568, 0.16, 0.4)),
}
os.makedirs(OUT, exist_ok=True)
for name, samples in SOUNDS.items():
    peak = max(1e-6, max(abs(s) for s in samples))
    frames = b"".join(struct.pack("<h", int(max(-1, min(1, s/peak*0.85)) * 32767)) for s in samples)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(frames)
    print(name, len(samples), "samples")
