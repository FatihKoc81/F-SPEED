#!/usr/bin/env python3
"""F-SPEED özgün synthwave müzikleri (3.2.0). Kodla üretilir, örnek/telifli ses yoktur.

Kullanım: python3 godot/tools/make_music.py  → godot/assets/music/{menu,race,race2}.ogg
Döngüler kusursuz: filtre ve yankı dairesel (FFT) uygulanır, notaların kuyruğu başa sarılır.
"""
import os
import subprocess
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "music")
RNG = np.random.default_rng(81)

NOTE = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(name, octave):
    return 440.0 * 2 ** ((NOTE[name] + 12 * (octave - 4) - 9) / 12.0)


def chord(root, kind, octave=3):
    base = NOTE[root] + 12 * (octave - 4) - 9
    iv = {"m": [0, 3, 7, 12], "M": [0, 4, 7, 12], "m7": [0, 3, 7, 10], "M7": [0, 4, 7, 11]}[kind]
    return [440.0 * 2 ** ((base + i) / 12.0) for i in iv]


class Track:
    def __init__(self, bpm, bars):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.n = int(round(bars * 4 * self.beat * SR))
        self.L = np.zeros(self.n)
        self.R = np.zeros(self.n)

    def add(self, start_s, sig, pan=0.0, gain=1.0):
        i0 = int(start_s * SR) % self.n
        idx = (np.arange(len(sig)) + i0) % self.n
        gl = gain * np.sqrt(0.5 * (1 - pan))
        gr = gain * np.sqrt(0.5 * (1 + pan))
        np.add.at(self.L, idx, sig * gl)
        np.add.at(self.R, idx, sig * gr)


def env(n, a, d, s, r, sus_len):
    t = np.arange(n) / SR
    e = np.zeros(n)
    e = np.where(t < a, t / max(a, 1e-4), e)
    m = (t >= a) & (t < a + d)
    e = np.where(m, 1 - (1 - s) * (t - a) / max(d, 1e-4), e)
    m = (t >= a + d) & (t < sus_len)
    e = np.where(m, s, e)
    m = t >= sus_len
    e = np.where(m, s * np.exp(-(t - sus_len) / max(r, 1e-4)), e)
    return e


def saw(f, n, detune=0.0, phase=0.0):
    t = np.arange(n) / SR
    ff = f * (1 + detune)
    return 2 * ((t * ff + phase) % 1.0) - 1


def square(f, n, pw=0.5):
    t = np.arange(n) / SR
    return np.where((t * f) % 1.0 < pw, 1.0, -1.0)


def lowpass_fft(x, cutoff, q=0.7):
    """Dairesel (döngü dostu) alçak geçiren filtre: frekans uzayında yumuşak eğri."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    h = 1.0 / np.sqrt(1 + (f / cutoff) ** 4)
    return np.fft.irfft(X * h, len(x))


def highpass_fft(x, cutoff):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    h = (f / cutoff) ** 2 / np.sqrt(1 + (f / cutoff) ** 4)
    return np.fft.irfft(X * h, len(x))


def reverb(x, seconds=2.2, mix=0.25, seed=0):
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / (SR * seconds / 6.0))
    ir = lowpass_fft(np.pad(ir, (0, len(x) - n)) if len(x) > n else ir[: len(x)], 5000)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    wet = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, len(x)), len(x))
    return x * (1 - mix) + wet * mix * 1.6


def kick(n=None):
    n = n or int(0.45 * SR)
    t = np.arange(n) / SR
    f = 45 + 110 * np.exp(-t * 28)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-t * 7.5) + 0.25 * np.sin(ph * 2) * np.exp(-t * 30)


def snare():
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    noise = highpass_fft(RNG.standard_normal(n), 1200) * np.exp(-t * 13)
    tone = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25)
    return 0.7 * noise + 0.5 * tone


def hat(open_=False):
    n = int((0.18 if open_ else 0.05) * SR)
    t = np.arange(n) / SR
    return highpass_fft(RNG.standard_normal(n), 7000) * np.exp(-t * (14 if open_ else 70))


def pad_note(freqs, dur, bright=1800):
    n = int((dur + 1.2) * SR)
    sig = np.zeros(n)
    for f in freqs:
        for d in (-0.006, 0.0, 0.007):
            sig += saw(f, n, d, RNG.random())
    sig = lowpass_fft(sig, bright)
    return sig * env(n, 0.35, 0.4, 0.8, 0.9, dur) / (len(freqs) * 3)


def pluck(f, dur, bright=3200, kind="saw"):
    n = int((dur + 0.4) * SR)
    sig = saw(f, n, 0.0) + 0.6 * saw(f, n, 0.005) if kind == "saw" else square(f, n, 0.35)
    sig = lowpass_fft(sig, bright)
    return sig * env(n, 0.003, 0.12, 0.35, 0.12, dur)


def bass(f, dur):
    n = int((dur + 0.08) * SR)
    sig = saw(f, n) + 0.5 * square(f / 2, n)
    sig = lowpass_fft(sig, 700)
    return sig * env(n, 0.004, 0.08, 0.7, 0.04, dur)


def lead(f, dur):
    n = int((dur + 0.6) * SR)
    t = np.arange(n) / SR
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t * 3, 0, 1)
    ph = np.cumsum(f * vib) / SR
    sig = 2 * (ph % 1.0) - 1 + 0.5 * (2 * ((ph * 1.005) % 1.0) - 1)
    sig = lowpass_fft(sig, 4200)
    return sig * env(n, 0.02, 0.2, 0.75, 0.3, dur)


def master(tr, name, gain=0.9):
    L, R = highpass_fft(tr.L, 28), highpass_fft(tr.R, 28)
    peak = max(np.max(np.abs(L)), np.max(np.abs(R)), 1e-9)
    L, R = np.tanh(L / peak * 1.4) * gain, np.tanh(R / peak * 1.4) * gain
    pcm = np.stack([L, R], axis=1)
    raw = (pcm * 32767).astype("<i2").tobytes()
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", path], input=raw, check=True)
    print(name, f"{len(L) / SR:.1f} s", os.path.getsize(path) // 1024, "KB")


def drive(name, bpm, prog, melody, seed_off=0, bright=1.0):
    """Yarış müziği: dört vuruş kick, 16'lık oktav bas, arpej, pad, son yarıda lead."""
    bars = len(prog) * 4
    tr = Track(bpm, bars)
    b = tr.beat
    six = b / 4
    drums_l = np.zeros(tr.n)
    for bar in range(bars):
        root, kind = prog[bar % len(prog)]
        ch = chord(root, kind, 3)
        t0 = bar * 4 * b
        tr.add(t0, pad_note([c * 2 for c in ch[:3]], 4 * b * 0.98, 1600 * bright), 0.0, 0.55)
        for s in range(16):
            ts = t0 + s * six
            f = ch[0] / 2 * (2 if s % 2 else 1)
            tr.add(ts, bass(f, six * 0.85), 0.0, 0.8)
            arp = ch[[0, 1, 2, 3, 2, 1, 0, 2][s % 8]] * 4
            tr.add(ts + (six * 0.5 if bar % 2 else 0), pluck(arp, six * 0.7, 2600 * bright), 0.45 if s % 2 else -0.45, 0.22)
        for q in range(4):
            tr.add(t0 + q * b, kick(), 0.0, 1.0)
            if q in (1, 3):
                tr.add(t0 + q * b, snare(), 0.0, 0.5 if bar >= 2 else 0.0)
            for h in range(2):
                tr.add(t0 + q * b + h * b / 2 + b / 4, hat(h == 1 and q == 3), 0.25, 0.14)
    for i, (note, octv, beat_pos, length) in enumerate(melody):
        if note is None:
            continue
        start = (bars // 2) * 4 * b + beat_pos * b
        tr.add(start, lead(hz(note, octv), length * b), -0.1, 0.32)
        tr.add(start + 3 * six, lead(hz(note, octv), length * b) * 0.3, 0.6, 0.25)  # eko
    tr.L = reverb(tr.L, 2.0, 0.22, 1 + seed_off)
    tr.R = reverb(tr.R, 2.0, 0.22, 2 + seed_off)
    master(tr, name)


def menu():
    prog = [("A", "m7"), ("F", "M7"), ("C", "M7"), ("E", "m7")]
    bpm = 92
    bars = 16
    tr = Track(bpm, bars)
    b = tr.beat
    for bar in range(bars):
        root, kind = prog[bar % 4]
        ch = chord(root, kind, 3)
        t0 = bar * 4 * b
        tr.add(t0, pad_note([c * 2 for c in ch], 4 * b * 0.99, 1300), 0.0, 0.7)
        tr.add(t0, bass(ch[0] / 2, 4 * b * 0.9), 0.0, 0.5)
        for s in range(8):
            arp = ch[[0, 2, 1, 3, 2, 1, 3, 2][s]] * 4
            tr.add(t0 + s * b / 2, pluck(arp, b * 0.4, 2000, "sq"), 0.5 if s % 2 else -0.5, 0.16)
        if bar >= 4:
            for q in range(4):
                tr.add(t0 + q * b, kick(), 0.0, 0.55)
                tr.add(t0 + q * b + b / 2, hat(), 0.3, 0.1)
                if q in (1, 3) and bar >= 8:
                    tr.add(t0 + q * b, snare(), 0.0, 0.3)
    tr.L = reverb(tr.L, 3.0, 0.35, 11)
    tr.R = reverb(tr.R, 3.0, 0.35, 12)
    master(tr, "menu", 0.8)


if __name__ == "__main__":
    menu()
    # Gece koşusu: Am F C G, 128 BPM
    mel1 = [("E", 5, 0, 1.5), ("D", 5, 1.5, 0.5), ("C", 5, 2, 2), ("A", 4, 4, 2), ("C", 5, 6, 1), ("D", 5, 7, 1),
            ("E", 5, 8, 1.5), ("G", 5, 9.5, 0.5), ("E", 5, 10, 2), ("D", 5, 12, 3), ("B", 4, 15, 1),
            ("C", 5, 16, 1.5), ("D", 5, 17.5, 0.5), ("E", 5, 18, 2), ("A", 5, 20, 2), ("G", 5, 22, 2),
            ("E", 5, 24, 1), ("D", 5, 25, 1), ("C", 5, 26, 2), ("B", 4, 28, 2), ("A", 4, 30, 2)]
    drive("race", 128, [("A", "m"), ("F", "M"), ("C", "M"), ("G", "M")], mel1, 0)
    # Neon otoban: Dm Bb F C, 136 BPM, daha parlak
    mel2 = [("A", 5, 0, 1), ("F", 5, 1, 1), ("D", 5, 2, 2), ("C", 5, 4, 1.5), ("D", 5, 5.5, 0.5), ("F", 5, 6, 2),
            ("A", 5, 8, 1), ("C", 6, 9, 1), ("A#", 5, 10, 2), ("A", 5, 12, 2), ("G", 5, 14, 2),
            ("F", 5, 16, 1), ("G", 5, 17, 1), ("A", 5, 18, 2), ("D", 6, 20, 2), ("C", 6, 22, 2),
            ("A#", 5, 24, 1), ("A", 5, 25, 1), ("G", 5, 26, 2), ("E", 5, 28, 2), ("D", 5, 30, 2)]
    drive("race2", 136, [("D", "m"), ("A#", "M"), ("F", "M"), ("C", "M")], mel2, 5, 1.25)
