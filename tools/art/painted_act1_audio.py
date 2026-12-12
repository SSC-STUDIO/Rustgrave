"""Render the ten Act I rooms and four actions, using painted_audio's instruments.

Run python tools/art/painted_act1_audio.py [room or cue ...] with NumPy, SciPy
and FFmpeg (libvorbis). No samples. A per-clip seed permits independent rebuilds.
The beds wrap their transients and reverberation across an exact number of bars.
"""
from pathlib import Path
import re
import subprocess
import sys

import numpy as np
from scipy import signal

from painted_audio import RATE, RNG, TAU, air, clock, creak, curve, drip, metal, put, rand, room_echo, thunk

DEST = Path(__file__).resolve().parents[2] / "assets" / "painted" / "audio"
# Seconds, resonant pitch, mid-frequency wind band, RT60, reflected gain.
ROOMS = {
    "a2": (20, 55,  (130, 520),  1.6, .21),
    "a3": (24, 73,  (270, 660),  3.6, .42),
    "a4": (22, 49,  (130, 960),  1.9, .27),
    "a5": (24, 55,  (160, 340),  3.1, .43),
    "a6": (24, 73,  (110, 320),  2.7, .31),
    "b1": (20, 49,  (130, 450),  1.5, .16),
    "b2": (21, 65,  (210, 650),  1.9, .21),
    "b3": (24, 55,  (155, 730),  2.3, .31),
    "b4": (22, 82,  (230, 480),  2.6, .36),
    "b5": (26, 73,  (340, 820),  3.2, .37),
}
CUES = {"trigger": 1.3, "brake": 2.5, "awaken": 3.9, "redeem": 5.2}


def breath(t, low, high):
    """Non-tonal loop with decorrelated ends joined at constant power."""
    n = RATE // 2
    wave = air(np.empty(len(t) + n), low, high)
    phase = np.linspace(0, np.pi / 2, n)
    wave[:n] = np.cos(phase) * wave[-n:] + np.sin(phase) * wave[:n]
    return wave[:-n]


def bowed(hz, duration, attack=.22):
    """A slightly detuned pair of strings with a glassy third partial."""
    t = clock(duration)
    phase = TAU * hz * t + .06 * np.sin(31 * t)
    chord = np.sin(phase) + .72 * np.sin(phase * 1.0023) + .19 * np.sin(phase * 3.001)
    return chord * curve(t, attack, duration / 3.9) * np.minimum(1, (duration - t) / .26)


def scrape(hz, duration):
    """Stick-slip against uneven ribs. Both friction and pitch slow near the end."""
    t = clock(duration)
    u = t / duration
    pressure = np.sin(np.pi * u)**.55 * (.7 + .3 * np.sin(93 * (2 - u) * u))
    phase = TAU * np.cumsum(hz * (1.26 - .56 * u + .037 * np.sin(t * 39))) / RATE
    grit = .53 * air(t, 420, 1850) + .09 * air(t, 2300, 5100)
    for ratio, gain in [(1, .81), (2.08, .48), (3.23, .21), (5.11, .09)]:
        grit += gain * np.sin(ratio * phase)
    return pressure * grit


def spray(bus, start, span, count, gain, band):
    for _ in range(count):
        t = clock(.086)
        grain = air(t, *band) * curve(t, .0006, rand(.002, .012))
        put(bus, grain, start + rand(0, span), gain * rand(.17, 1), rand(-.88, .88))


def room(key):
    seconds, hz, band, rt60, wet = ROOMS[key]
    t = clock(seconds)
    # Longest event is 5 s. Fold any tail before processing the room acoustics.
    bus = np.zeros((len(t) + 5 * RATE, 2))
    beat = TAU * t / seconds
    put(bus, breath(t, 35, 105), 0, .19)
    put(bus, np.sin(TAU * hz * t) * (.21 + .08 * np.cos(beat * 3)), 0, 1)
    for side in (-.86, .86):
        swell = .8 + .23 * np.sin(beat * 4 + side) + .12 * np.cos(beat * 9)
        put(bus, breath(t, *band) * swell, 0, .19, side)
        put(bus, breath(t, 1300, 4800) * swell, 0, .022, side)
    if key == "a2":  # Interlocking sprockets on the loading incline.
        for i in range(16):
            at = i * 1.25 + .12
            put(bus, thunk(78, .135), at, .43 if i % 4 else .82, -.43)
            put(bus, metal(173, .22), at + .023, .26, -.51)
            for j in range(3):
                put(bus, metal(rand(393, 440), .065), at + .49 + j * .117, .085, .53)
        for at in [3.6, 14.1]:
            put(bus, creak(93, 1.62), at, .4, .53)
    elif key == "a3":  # Hollow outer gallery. Distant, slow attacks leave parries clear.
        for at, note, pan in [(1.1, 147, -.64), (4.7, 220, .58), (10.4, 110, .15),
                              (14.3, 165, -.4), (19.7, 147, .66), (22.3, 110, -.44)]:
            put(bus, bowed(note, 4.6), at, .34, pan)
            put(bus, metal(note, .55, .027), at + .38, .18, pan)
        for _ in range(17):
            put(bus, drip(rand(590, 1050)), rand(0, seconds), .29, rand(-.85, .85))
    elif key == "a4":  # Hot slag below the suspended crossing.
        spray(bus, 0, seconds, 350, .21, (1330, 6700))
        for _ in range(126):
            put(bus, drip(rand(130, 490)), rand(0, seconds), rand(.12, .31), rand(-.8, .8))
        for at, side in [(1, -.6), (7, .4), (11, -.12), (18, .65)]:
            s = clock(3.6)
            put(bus, air(s, 54, 650) * curve(s, .32, .74), at, .71, side)
            put(bus, air(s, 1120, 4110) * curve(s, .14, .48), at + .57, .18, side)
    elif key == "a5":  # A heavy iron edge dragged in the hall beyond the arena.
        for at, duration, side in [(.84, 2.2, .73), (8.6, 1.67, .45), (18.8, 3.32, .68)]:
            put(bus, thunk(61, .2), at, .47, side)
            put(bus, scrape(127, duration), at + .18, .29, side)
            put(bus, metal(110, .64), at + duration + .16, .32, side)
            put(bus, thunk(57, .23), at + duration + .17, .7, side)
        put(bus, bowed(110, 5), 4.1, .38, -.48)
        put(bus, bowed(116.54, 5), 14.1, .31, -.48)
    elif key == "a6":  # Eight measures, with the last pair of beats left empty.
        for i in range(16):
            if i == 15:
                continue
            at = 1.5 * i + .14
            put(bus, thunk(49, .19), at, .89, -.09)
            put(bus, thunk(72, .15), at + .27, .52, .14)
            if i % 4 == 0:
                put(bus, metal(110, .8, .023), at, .24, .38)
                put(bus, bowed(73.42, 5), at, .42, -.33)
                put(bus, bowed(77.78, 4.3), at + .54, .23, .46)
    elif key == "b1":  # Loaded rollers pass left to right over rail joints.
        for at in [.52, 6.83, 13.92]:
            s = clock(4.6)
            roll = air(s, 53, 205) * np.sin(np.pi * s / 4.6)
            put(bus, roll * (1 - s / 4.6), at, .66, -.77)
            put(bus, roll * (s / 4.6), at, .66, .77)
            for u in np.linspace(.06, .96, 11):
                pan = 1.5 * u - .75
                put(bus, thunk(128, .06), at + 4.6 * u, .51, pan)
                put(bus, metal(241, .09), at + 4.6 * u + .086, .18, pan)
            spray(bus, at, 4.6, 71, .19, (620, 3400))
    elif key == "b2":  # Twin bellows alternate the intake and exhaust.
        s = clock(3.4)
        for i in range(6):
            at, side = .21 + 3.5 * i, .68 if i % 2 else -.68
            put(bus, creak(91, 1.4), at, .39, side)
            put(bus, air(s, 130, 590) * curve(s, .38, .65), at, .68, side)
            put(bus, thunk(92, .126), at + 1.58, .64, side)
            put(bus, air(s, 680, 3620) * curve(s, .08, .51), at + 1.64, .26, -side)
    elif key == "b3":  # Heavy streams of metal hit the cooling basin in batches.
        for at in [1.2, 9.6, 16.2]:
            s = clock(4.6)
            put(bus, metal(155, .38), at, .36, -.33)
            put(bus, air(s, 87, 840) * curve(s, .2, 1.16), at + .26, .61, -.21)
            put(bus, air(s, 890, 6000) * curve(s, .5, 1.04), at + .63, .19, .51)
            spray(bus, at + 1, 3.4, 82, .21, (1070, 7100))
            for _ in range(75):
                put(bus, drip(rand(340, 1150)), at + rand(.6, 3.25), .18, rand(-.53, .61))
    elif key == "b4":  # Empty mess hall. Bowls shiver as the presses strike outside.
        for at in [1.34, 4.96, 12.17, 15.8, 19.43]:
            put(bus, thunk(58, .29), at, .71, .5)
            for k in range(7):
                put(bus, metal(rand(350, 520), .114), at + .13 + .067 * k, .19 / (1 + k), -.58)
        for at in [3.64, 9.98, 17.91]:
            put(bus, creak(154, .84), at, .18, -.12)
    elif key == "b5":  # Ledger: the unresolved fragment that returns in 'redeem'.
        for at, hz in [(1.3, 220), (2.4, 293.66), (5.5, 329.63), (12.5, 146.83),
                       (15.6, 220), (16.7, 293.66), (20.2, 329.63)]:
            put(bus, bowed(hz, 4.92), at, .27, -.39)
            put(bus, metal(hz, .67, .03), at + .16, .13, .48)
        for at in [7.16, 7.77, 19.22, 23.14]:
            put(bus, air(clock(1.6), 570, 3210) * curve(clock(1.6), .19, .27), at, .17, .31)

    bus[:5 * RATE] += bus[len(t):]
    return acoustic(bus[:len(t)], rt60, wet, loop=True)


def action(key):
    bus = np.zeros((round(CUES[key] * RATE), 2))
    if key == "trigger":  # A catch lifts, three teeth advance, then the pawl locks.
        put(bus, metal(430, .076), .005, .64, -.14)
        for i in range(3):
            put(bus, metal(267 + 26 * i, .065), .068 + i * .053, .33, .13)
        put(bus, thunk(99, .122), .233, 1.3)
        put(bus, metal(166, .196), .244, .46, -.09)
    elif key == "brake":
        put(bus, metal(260, .16), .006, .72, -.14)
        put(bus, scrape(351, 1.15), .03, .57, .29)
        for u in np.linspace(0, 1, 10):
            at = .081 + 1.04 * (1 - np.sqrt(1 - u))
            put(bus, thunk(139 - 53 * u, .069), at, .79 - .28 * u, .33 - .31 * u)
        put(bus, thunk(61, .25), 1.16, 1.62)
        put(bus, metal(152, .24), 1.19, .45)
        spray(bus, 1.2, .43, 55, .27, (550, 3100))
    elif key == "awaken":
        put(bus, scrape(96, 1.22), .012, .59, -.12)
        for i, note in enumerate([220, 293.66, 311.13]):
            put(bus, metal(note / 2, .65), .045 + .39 * i, .51, .17 - i * .18)
        put(bus, thunk(51, .31), .83, 1.46)
        put(bus, bowed(73.42, 3.01, .08), .84, .8)
        put(bus, bowed(77.78, 2.65), 1.09, .4, .5)
    elif key == "redeem":
        put(bus, thunk(67, .148), .006, .72)
        put(bus, metal(147, .46), .024, .36, -.27)
        for i, note in enumerate([220, 293.66, 329.63, 293.66]):
            at = [.29, .71, 1.15, 1.92][i]
            put(bus, bowed(note, 3.2, .088), at, .37, -.34 + .23 * i)
            put(bus, metal(note * 2, .53, .03), at, .16, .27 - .18 * i)
        put(bus, bowed(146.83, 3.1), 1.9, .47, -.16)
    return acoustic(bus, 2.8 if key in ("awaken", "redeem") else 1.4, .26, loop=False)


def acoustic(bus, rt60, wet, loop):
    # Feed the impulse response and high-pass filter with the end of the loop.
    length = len(bus)
    if loop:
        bus = np.vstack((bus[-round((rt60 + .5) * RATE):], bus))
    room_echo(bus, rt60, wet)
    hp = signal.butter(2, 30, "high", fs=RATE, output="sos")
    bus = signal.sosfilt(hp, bus, axis=0)[-length:]
    if not loop:
        bus[:96] *= np.linspace(0, 1, 96)[:, None]
        bus[-9600:] *= np.linspace(1, 0, 9600)[:, None]
    return bus


def ffmpeg(bus, *args):
    return subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-y", "-f", "f32le",
                           "-ar", str(RATE), "-ac", "2", "-i", "pipe:0", *args],
                          input=bus.astype("<f4").tobytes(), stderr=subprocess.PIPE,
                          check=True).stderr.decode()


def render(key):
    RNG.bit_generator.state = np.random.default_rng(int.from_bytes(key.encode(), "little")).bit_generator.state
    if key in ROOMS:
        mix, target, ceiling = room(key), -27.0, .19
    else:
        mix, target, ceiling = action(key), -21.0, .37
    report = ffmpeg(mix, "-af", "ebur128", "-f", "null", "-")
    loudness = float(re.findall(r"I:\s*(-?[\d.]+) LUFS", report)[-1])
    gain = 10 ** ((target - loudness) / 20)
    out = ceiling * np.tanh(mix * (gain / ceiling))
    ffmpeg(out, "-c:a", "libvorbis", "-q:a", "5", "-fflags", "+bitexact", "-flags:a", "+bitexact",
           str(DEST / (key + ".ogg")))
    print(f"{key:8} {len(out)/RATE:4.1f} s   peak {20*np.log10(np.max(np.abs(out))):.1f} dBFS", flush=True)


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for clip in sys.argv[1:] or [*ROOMS, *CUES]:
        render(clip)
