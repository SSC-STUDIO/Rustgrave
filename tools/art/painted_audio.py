"""Rebuild the original Rustgrave preview sound design without sample libraries.

Run with Python, NumPy, SciPy and FFmpeg (libvorbis). The six cues have tails,
the three 32-second stereo beds join inside a two-second equal-power overlap.
"""
from pathlib import Path
import subprocess
import numpy as np
from scipy import signal

RATE = 48000
DEST = Path(__file__).resolve().parents[2] / "assets" / "painted" / "audio"
RNG = np.random.default_rng(301275)
rand = RNG.uniform
TAU = np.pi * 2


def clock(seconds):
    return np.arange(round(RATE * seconds)) / RATE


def air(t, low, high):
    sos = signal.butter(2, [low, high], "band", fs=RATE, output="sos")
    track = signal.sosfilt(sos, RNG.standard_normal(t.size))
    return track / np.std(track)


def curve(t, rise, decay):
    return (1 - np.exp(-t / rise)) * np.exp(-t / decay)


def put(bus, source, seconds, gain, pan=0):
    start = round(seconds * RATE)
    length = min(len(bus) - start, len(source))
    if length > 0:
        phi = (pan + 1) * np.pi / 4
        bus[start:start + length, 0] += source[:length] * gain * np.cos(phi)
        bus[start:start + length, 1] += source[:length] * gain * np.sin(phi)


def metal(hz, decay, attack=.001):
    """An inharmonic iron resonator. Slightly different partials on each strike."""
    t = clock(5.5 * decay)
    mix = .32 * air(t, 370, 7400) * curve(t, .0005, .009)
    for j, mult in enumerate([1, 1.48, 2.04, 2.72, 4.26, 5.77, 8.16]):
        if mult * hz < RATE / 2:
            gain = rand(.74, 1.10) / (1 + .36 * j)
            f = hz * mult * rand(.998, 1.002)
            mix += gain * curve(t, attack, decay / (1 + j * .35)) * np.sin(TAU * f * t)
    return mix


def thunk(hz, decay):
    t = clock(6 * decay)
    phase = TAU * hz * (t + .026 * (1 - np.exp(-60 * t)))
    return (np.sin(phase) + .6 * air(t, hz, hz * 3.5)) * curve(t, .002, decay)


def drip(hz):
    t = clock(.16)
    phase = TAU * hz * (t - .019 * (1 - np.exp(-36 * t)))
    return (np.sin(phase) * curve(t, .001, .017)
            + .27 * air(t, 1800, 10500) * curve(t, .0007, .009))


def room_echo(bus, rt60, wet):
    """Tapered high-frequency decay plus sparse early wall reflections."""
    t = clock(rt60)
    for ch in range(2):
        echo = (air(t, 150, 2100) + .33 * air(t, 2100, 7300) * np.exp(-8 * t / rt60))
        echo *= curve(t, .04, rt60 / 6.9)
        echo[t < .023] = 0
        echo *= wet / np.linalg.norm(echo)
        for dt, gain in [(.041, .45), (.073, .34), (.097, .25), (.163, .18)]:
            echo[round(RATE * (dt + rand(-.004, .004)))] += gain * wet
        excitation = bus[:, ch] * .63 + bus[:, 1 - ch] * .37
        bus[:, ch] += signal.oaconvolve(excitation, echo)[:len(bus)]


def finish(key, bus, peak, target, loop=False):
    bus = signal.sosfilt(signal.butter(2, 26, "high", fs=RATE, output="sos"), bus, axis=0)
    if loop:
        n = RATE * 2
        phase = np.linspace(0, np.pi / 2, n)[:, None]
        bus[:n] = np.sin(phase) * bus[:n] + np.cos(phase) * bus[-n:]
        bus = bus[:-n]
    else:
        bus[:96] *= np.linspace(0, 1, 96)[:, None]
        bus[-9600:] *= np.linspace(1, 0, 9600)[:, None]
    bus /= np.std(bus)
    # Gently restrain the sharpest transients without flattening the bed.
    bus = peak * np.tanh(bus * target / peak)
    print(f"{key:15} peak {20*np.log10(np.max(np.abs(bus))):.1f} dB   "
          f"RMS {20*np.log10(np.std(bus)):.1f} dB", flush=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2",
                    "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "5", str(DEST / (key + ".ogg"))],
                   input=bus.astype("<f4").tobytes(), check=True)


def furnace(bus, t):
    put(bus, air(t, 32, 103) * (1 + .2 * np.cos(1.37 * t)), 0, .52)
    for side in [-.85, .85]:
        fire = air(t, 125, 580) * (.68 + .23 * np.sin(2.5 * t + side) + .12 * np.cos(4.7 * t))
        put(bus, fire, 0, .31, side)
        put(bus, air(t, 1100, 3600), 0, .038, side)
    for at in np.arange(.2, 34, 1.79):
        put(bus, thunk(57, .18), at, .91, -.37)
        put(bus, metal(146, .36), at + .018, .44, -.32)
        put(bus, thunk(88, .097), at + .35, .35, -.41)
        for j in range(3):
            put(bus, metal(rand(413, 507), .08), at + .6 + .13 * j, .088, .59)
    for at in [3.45, 14.35, 25.13]:
        s = clock(3)
        put(bus, air(s, 710, 5400) * curve(s, .049, .61), at, .24, .63)
        put(bus, metal(87, .72), at + .91, .66, -.48)
    for _ in range(480):
        s = clock(.045)
        put(bus, air(s, 1040, 7700) * curve(s, .00025, rand(.001, .006)),
            rand(0, 34), rand(.011, .24), rand(-1, 1))


def drain(bus, t):
    put(bus, air(t, 29, 98), 0, .4)
    for side in [-.83, .83]:
        put(bus, air(t, 97, 560) * (.75 + .19 * np.sin(1.67 * t + side)), 0, .44, side)
        put(bus, air(t, 730, 5900) * (.8 + .18 * np.cos(4.92 * t + side)), 0, .11, side)
    for _ in range(76):
        s = clock(1.43)
        put(bus, air(s, rand(350, 700), rand(1090, 2700)) * curve(s, .081, .32),
            rand(0, 34), rand(.08, .27), rand(-1, 1))
    for _ in range(980):
        put(bus, drip(rand(140, 1370)), rand(0, 34), rand(.015, .21), rand(-.95, .95))
    for at in [1.37, 1.64, 4.89, 11.54, 14.3, 19.08, 19.51, 23.87, 26.67, 30.33]:
        put(bus, drip(rand(650, 1810)), at, rand(.65, 1.5), rand(-.74, .74))
    for at in [2.88, 17.16, 27.5]:
        put(bus, creak(92, 1.7), at, .34, -.46)
        put(bus, metal(219, .63), at + 1.26, .21, -.4)


def nave(bus, t):
    # Breath-like, gently detuned voices with a warm fifth under the glass.
    put(bus, air(t, 55, 96), 0, .16)
    for side in [-.82, .82]:
        put(bus, air(t, 240, 860), 0, .037, side)
        for freq in [73.42, 110, 146.83, 220, 293.66, 440]:
            phi = rand(0, TAU)
            amp = .53 + .43 * np.sin(rand(.18, .68) * t + phi)
            phase = TAU * (freq * rand(.9993, 1.0007) * t + .082 * np.sin(t * 2.95 + phi))
            voice = np.sin(phase) + .21 * np.sin(phase * 2) + .09 * np.sin(phase * 5)
            put(bus, amp * voice, 0, .26 * (120 / freq)**.5, side)
    for at, hz in [(1.12, 293.66), (5.22, 440), (9.25, 523.25), (12.14, 349.23),
                   (17.23, 220), (21.94, 293.66), (22.04, 440), (29.29, 146.83)]:
        put(bus, metal(hz, 1.38, .043), at, .162, rand(-.73, .73))
    for _ in range(20):
        put(bus, drip(rand(760, 1800)), rand(0, 34), rand(.23, .77), rand(-.94, .94))


def creak(hz, length):
    s = clock(length)
    freq = hz * (1 + .36 * np.sin(np.pi * s / length) + .024 * np.sin(89 * s))
    phase = TAU * np.cumsum(freq) / RATE
    rasp = .22 * air(s, 610, 1920)
    for octave in [1, 2, 4, 7, 9]:
        rasp += np.sin(octave * phase) / octave**.67
    return rasp * np.sin(np.pi * s / length)**1.7 * (.58 + .35 * np.cos(173 * s))


def winch(bus, key, span):
    put(bus, metal(280, .092), .01, .58)
    put(bus, thunk(117, .096), .065, .78)
    put(bus, creak({"hoist": 119, "bridge": 69, "chain": 207}[key], span), .095, .52)
    for i, at in enumerate(np.arange(.105, span, .095 if key != "chain" else .068)):
        put(bus, metal(rand(490, 760), .073), at, rand(.13, .27), .11 * np.sin(i * 1.27))
    put(bus, metal(173, .42), span, .45, .18)
    put(bus, thunk(76, .19), span + .013, .96, .12)


def effect(key):
    bus = np.zeros((round(RATE * {"hoist": 11.15, "bridge": 5.4, "chain": 4.95}.get(key, 3.6)), 2))
    if key in {"hoist", "bridge", "chain"}:
        winch(bus, key, {"hoist": 2.3, "bridge": 3.25, "chain": 2.8}[key])
        # The suspended bier travels 234 units from 2.5 to 6.4 s, then settles at 9 s.
        if key == "hoist":
            s = clock(3.9)
            speed = np.sin(s * np.pi / 3.9)
            roll = (.39 * air(s, 49, 165) + .13 * air(s, 310, 1300)) * speed
            put(bus, roll * (1 - s / 3.9), 2.5, .7, -.31)
            put(bus, roll * (s / 3.9), 2.5, .7, .46)
            for i in range(18):
                part = np.arccos(1 - 2 * ((i + .5) / 18)) / np.pi
                put(bus, metal(rand(192, 285), .13), 2.5 + 3.9 * part, .145, part - .51)
            put(bus, metal(153, .33), 6.4, .46, .31)
            put(bus, creak(83, 2.2), 6.8, .32, .31)
            put(bus, thunk(63, .21), 9, 1.31, .31)
            put(bus, metal(157, .26), 9.026, .39, .31)
    elif key == "splash":
        put(bus, thunk(79, .077), .011, .81)
        s = clock(1.1)
        for side in [-.76, .76]:
            put(bus, air(s, 224, 5600) * curve(s, .027, .16), .019, .47, side)
        for _ in range(210):
            at = .015 + RNG.exponential(.24)
            put(bus, drip(rand(320, 3000)), at, .21 * np.exp(-at), rand(-.88, .88))
    elif key == "collapse":
        # Cracks warn for 740 ms before the three stones lose contact.
        for at in [.003, .111, .304, .601]:
            put(bus, air(clock(.13), 1060, 6100) * curve(clock(.13), .0005, .021), at, .33)
        for at in [.741, 1.041, 1.341]:
            put(bus, thunk(rand(62, 120), .174), at, .93, rand(-.3, .3))
            put(bus, air(clock(.36), 350, 4900) * curve(clock(.36), .001, .076), at, .37)
        for _ in range(85):
            at = .75 + RNG.exponential(.43)
            put(bus, thunk(rand(381, 1350), .015), at,
                rand(.085, .42) * np.exp(-at), rand(-.77, .77))
    elif key == "pickup":
        for i, hz in enumerate([293.66, 440, 587.33, 880]):
            s = clock(2.81)
            glass = np.sin(TAU * hz * s) + .28 * np.sin(TAU * hz * 2.007 * s)
            put(bus, glass * curve(s, .013, .46), .012 + i * .127, .71 - .078 * i, -.33 + .22 * i)
        put(bus, metal(1174, .18), .391, .15, .12)
    room_echo(bus, 1.9, .25)
    finish(key, bus, .48, .051)


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for title, build, rt60, wet in [("foundry", furnace, 1.7, .24),
                                     ("drain", drain, 2.82, .46),
                                     ("nave", nave, 4.91, .5)]:
        timeline = clock(34)
        bed = np.zeros((len(timeline), 2))
        build(bed, timeline)
        room_echo(bed, rt60, wet)
        finish(title, bed, .23, .041, loop=True)
    for name in ["hoist", "bridge", "chain", "splash", "collapse", "pickup"]:
        effect(name)
