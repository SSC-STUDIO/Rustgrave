#!/usr/bin/env python3
"""Synthesize the opening cutscene's ambient score: a slow D-minor pad over a low
pulse, with a sparse bell motif. 60 s, seamless because the reverb tail is folded
back into the loop start. Writes assets/story/intro_ambience.ogg.

    python3 tools/gen_intro_ambience.py
"""
from __future__ import annotations

import math
import os
import subprocess
import tempfile
import wave

import numpy as np

RATE = 22050
SECONDS = 60.0
CHORD_SECONDS = 3.0
CHORDS = [
    [50.0, 146.83, 174.61, 220.0],   # Dm
    [46.25, 116.54, 146.83, 174.61],  # Bb
    [43.65, 174.61, 220.0, 261.63],   # F
    [65.41, 130.81, 164.81, 196.0],   # C
]
BELLS = [587.33, 880.0, 523.25, 698.46]


def main() -> None:
    n = int(RATE * SECONDS)
    t = np.arange(n, dtype=np.float64) / RATE
    out = np.zeros(n, dtype=np.float64)
    beat = SECONDS / (len(CHORDS) * 5)
    for bar in range(20):
        start = bar * beat
        chord = CHORDS[bar % len(CHORDS)]
        length = beat * 2.4
        idx = np.arange(int(RATE * start), min(n, int(RATE * (start + length))))
        if idx.size == 0:
            continue
        tt = t[idx] - start
        env = np.minimum(1.0, tt / 0.9) * np.exp(-tt * 0.55) * np.minimum(1.0, (length - tt) / 0.8)
        pad = np.zeros(idx.size)
        for k, f in enumerate(chord):
            detune = 1.0 + 0.0025 * (k - 1)
            pad += np.sin(2 * math.pi * f * detune * tt + k * 0.7) * (0.32 / (k + 1))
        out[idx] += pad * env
    # low pulse on every chord change
    for bar in range(20):
        start = bar * beat
        idx = np.arange(int(RATE * start), min(n, int(RATE * (start + 0.9))))
        if idx.size == 0:
            continue
        tt = t[idx] - start
        out[idx] += np.sin(2 * math.pi * 36.7 * tt) * np.exp(-tt * 3.2) * 0.5
    # sparse bells: one every 3 bars, decaying
    for bar in range(2, 20, 3):
        start = bar * beat + beat * 0.25
        idx = np.arange(int(RATE * start), min(n, int(RATE * (start + 4.0))))
        if idx.size == 0:
            continue
        tt = t[idx] - start
        f = BELLS[(bar // 3) % len(BELLS)]
        bell = (np.sin(2 * math.pi * f * tt) + 0.4 * np.sin(2 * math.pi * f * 2.01 * tt)) * np.exp(-tt * 1.6)
        out[idx] += bell * 0.22
    # soft noise bed (loop-safe: whole number of cycles would click; keep it very low)
    rng = np.random.default_rng(0x52555354)
    noise = rng.standard_normal(n) * 0.012
    kernel = np.ones(64) / 64.0
    noise = np.convolve(noise, kernel, mode="same")
    out += noise
    # fold the tail back into the head so the loop is seamless
    tail = int(RATE * 1.2)
    out[:tail] += out[-tail:] * np.linspace(1.0, 0.0, tail)
    out = out[: n - tail]
    peak = float(np.max(np.abs(out))) or 1.0
    out = out / peak * 0.30
    pcm = (np.clip(out, -1.0, 1.0) * 32767.0).astype(np.int16)
    tmp = os.path.join(tempfile.gettempdir(), "intro_ambience.wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    dst = "assets/story/intro_ambience.ogg"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", dst], check=True)
    print("wrote", dst, os.path.getsize(dst), "bytes")


if __name__ == "__main__":
    main()
