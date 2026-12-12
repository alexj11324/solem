from pathlib import Path
import wave

import numpy as np

RATE = 48000
DURATION = 24
rng = np.random.default_rng(734916)


def zeros():
    return np.zeros((DURATION * RATE, 2), dtype=np.float64)


drums, low, music, screen = (zeros() for _ in range(4))


def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def tone(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def sin(cycles):
    return np.sin(2 * np.pi * cycles)


def noise(t, lo=0, hi=20000, slope=2):
    spectrum = np.fft.rfft(rng.standard_normal(len(t)))
    f = np.fft.rfftfreq(len(t), 1 / RATE)
    lowpass = 1 / np.sqrt(1 + (f / hi) ** (2 * slope))
    highpass = 1 if not lo else 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** (2 * slope))
    sound = np.fft.irfft(spectrum * lowpass * highpass, n=len(t))
    return sound / max(0.001, sound.std())


def shape(t, attack=0.001, release=0.018, gate=None):
    if gate is None:
        gate = t[-1] - release
    return np.minimum(1, t / attack) * np.clip(1 - (t - gate) / release, 0, 1) ** 2


def add(bus, second, signal, amp=1.0, pan=0.0):
    start = int(second * RATE)
    if start >= len(bus):
        return
    if start < 0:
        signal, start = signal[-start:], 0
    signal = signal[: len(bus) - start]
    lr = np.sqrt(np.array([1 - pan, 1 + pan]) / 2)
    if signal.ndim == 1:
        signal = signal[:, None]
    bus[start : start + len(signal)] += signal * amp * lr


def kick(at, velocity=1):
    t = time(0.29)
    phase = (47 + 4 * velocity) * t + 76 * 0.022 * (1 - np.exp(-t / 0.022))
    skin = np.tanh(1.4 * sin(phase) + 0.08 * sin(phase * 2.18)) * np.exp(-t * 16)
    knock = noise(t, 330, 2900) * np.exp(-t * 180)
    tick = sin(1715 * t) * np.exp(-t * 300)
    add(
        drums,
        at,
        (skin + 0.11 * knock + 0.085 * tick) * shape(t, 0.0009),
        0.73 * velocity,
    )


def snare(at, velocity=1, pan=0.0):
    t = time(0.34)
    snap = noise(t, 1660, 16000) * np.exp(-t * 38)
    wires = noise(t, 740, 6200) * np.exp(-t * 18) * (1 - 0.6 * np.exp(-t * 230))
    skin = 0.57 * sin(172 * t + 0.31 * (1 - np.exp(-t * 70))) * np.exp(-t * 31)
    skin += 0.22 * sin(371 * t) * np.exp(-t * 64) + 0.14 * sin(520 * t + 0.2) * np.exp(
        -t * 80
    )
    strike = (0.47 * snap + 0.45 * wires + skin) * shape(t, 0.00065, 0.032)
    add(drums, at, np.tanh(strike * 1.37), 0.38 * velocity, pan)
    add(drums, at + 0.019, strike * np.exp(-t * 9), 0.029 * velocity, -0.7)
    add(drums, at + 0.027, strike * np.exp(-t * 9), 0.032 * velocity, 0.7)


def hat(at, velocity=1, opened=False, pan=0.35):
    t = time(0.24 if opened else 0.087)
    top = noise(t, 5800, 18000) * 0.56 + noise(t, 3100, 12500) * 0.23
    metal = np.zeros_like(t)
    for f in [3071, 5273, 6967, 7561, 8939, 11131, 14509]:
        metal += sin(f * t + rng.random()) * np.exp(-t * rng.uniform(15, 53))
    struck = (
        (0.21 * metal + top)
        * shape(t, 0.0010, 0.021)
        * np.exp(-t * (16 if opened else 81))
    )
    add(drums, at, struck, 0.092 * velocity, pan)


def wood(at, strength, pan, base=650):
    t = time(0.12)
    ring = sum(
        amp * sin(base * f * t) * np.exp(-t * decay)
        for f, amp, decay in [
            (1.0, 0.38, 65),
            (1.59, 0.26, 134),
            (2.21, 0.18, 96),
            (4.02, 0.11, 221),
        ]
    )
    strike = 0.23 * noise(t, 1300, 6000) * np.exp(-t * 220) + ring
    add(drums, at, strike * shape(t, 0.001), strength, pan)


def bass(at, note, length, velocity=1.0, bend=0):
    t = time(length + 0.14)
    f = tone(note)
    cycles = t * f + f * (0.021 * bend + 0.004) * (1 - np.exp(-t / 0.031))
    body = sin(cycles - 0.016) + 0.23 * sin(2 * cycles + 0.08)
    grit = 0.51 * sin(2 * cycles + 0.18 + 0.08 * sin(t * 6.2))
    for k in range(3, 14):
        grit += (
            1.36 / k**1.34 * sin(cycles * k + 0.171 * k) * np.exp(-t * (k * 1.24 + 2))
        )
    grit = np.tanh(grit * (2.4 + 1.3 * np.exp(-t * 26)))
    pick = 0.071 * noise(t, 320, 2110) * np.exp(-t * 67)
    amp = shape(t, 0.0059, 0.091, length) * (0.77 + 0.23 * np.exp(-t * 5.2))
    add(low, at, (0.75 * body + 0.36 * grit + pick) * amp, 0.46 * velocity)
    edge = (
        (0.46 * sin(3 * cycles - 0.19) + 0.25 * sin(5.014 * cycles + 0.24))
        * amp
        * np.exp(-t * 7)
    )
    add(music, at + 0.008, edge, 0.09 * velocity, -0.62)
    add(music, at + 0.016, edge, 0.077 * velocity, 0.64)


def knock(at, note, length, strength, pan):
    t = time(length + 0.24)
    f = tone(note)
    cycles = t * f + f * 0.009 * (1 - np.exp(-t * 24))
    fmod = 0.54 * sin(cycles * 1.995 + 0.05) * np.exp(-t * 13)
    body = (
        sin(cycles + fmod)
        + 0.27 * sin(cycles * 1.498 + 0.13)
        + 0.08 * sin(cycles * 3.07)
    )
    soft = shape(t, 0.008, 0.19, length) * np.exp(-t * 3.5)
    dry = np.tanh(body * 1.13) * soft
    add(music, at, dry, 0.137 * strength, pan)
    add(music, at + 0.079, dry * np.exp(-t * 4), 0.042 * strength, -pan)
    add(music, at + 0.147, dry * np.exp(-t * 4), 0.032 * strength, pan * 0.68)


def clap(at, strength):
    for i, offset in enumerate([0, 0.011, 0.020, 0.030]):
        t = time(0.152 if i == 3 else 0.036)
        noise_burst = 0.72 * noise(t, 920, 4620) + 0.28 * noise(t, 4500, 11700)
        skin = sin(t * (538 + 22 * i)) * np.exp(-t * 113)
        env = shape(t, 0.0007, 0.017) * np.exp(-t * (27 if i == 3 else 135))
        slap = np.tanh((noise_burst + 0.22 * skin) * 0.82) * env
        add(
            drums,
            at + offset,
            slap,
            strength * (0.24 if i == 3 else 0.16),
            [-0.45, 0.40, -0.26, 0.27][i],
        )
        if i == 3:
            add(
                drums,
                at + offset + 0.006,
                slap * np.exp(-t * 9),
                strength * 0.094,
                -0.52,
            )


def breath(at, length, strength, pan, syllable):
    t = time(length + 0.019)
    p = t / length
    lips = noise(t, 410, 1300)
    air = noise(t, 2365, 6440)
    fringe = noise(t, 780, 3300)
    phase = 123 * t + 22 * t * p * syllable
    vowels = np.zeros_like(t)
    for n in range(2, 15):
        f = n * 125
        formant = 0.32 * np.exp(-(((f - 540 - syllable * 191) / 410) ** 2))
        formant += 0.48 * np.exp(-(((f - 1540 + syllable * 230) / 460) ** 2))
        vowels += (formant / n**0.69) * sin(phase * n + 0.067 * n)
    vowel_gesture = np.exp(-(((p - 0.39) / 0.24) ** 2))
    fuzz = 0.23 * air * np.exp(-p * 1.49) + 0.34 * fringe * (1 - np.exp(-p * 4.1))
    breath_shape = shape(t, 0.0041, 0.017, length)
    sound = (0.15 * lips + fuzz + 1.7 * vowels * vowel_gesture) * breath_shape
    add(music, at, np.tanh(sound * 1.4), 0.245 * strength, pan)
    add(music, at + 0.039, sound * np.exp(-p * 0.85), 0.034 * strength, -pan)


# Drums use a shared pocket but every bar has a separate kick pattern and fill.
kicks = [
    [0, 1.42, 2.27, 3.48],
    [0, 0.74, 2.00, 2.77, 3.50],
    [0, 0.74, 1.48, 2.28, 3.49],
    [0, 0.51, 1.46, 2.01, 2.77, 3.49],
    [0, 0.76, 1.51, 2.24, 3.52],
    [0, 0.75, 1.53, 2.49, 3.02],
    [0.75, 1.52, 2.04, 3.53],
    [0, 0.78, 1.48, 2.02, 2.82, 3.06],
    [0, 0.73, 1.51, 2.29, 3.51],
    [0, 0.74, 2.02, 2.77],
    [0, 0.76, 1.52, 2.28, 3.48],
    [0, 0.54],
]
for bar, hits in enumerate(kicks):
    origin = bar * 2
    for index, beat in enumerate(hits):
        amount = 1.0 if index == 0 else rng.uniform(0.64, 0.87)
        kick(origin + 0.5 * beat, amount)
    if bar == 11:
        snare(22.265, 0.54)
        break
    snare(origin + 0.511, 0.97 if bar > 0 else 0.82)
    if bar != 9:
        snare(origin + 1.515 + rng.uniform(-0.004, 0.004), rng.uniform(0.87, 0.99))
    if bar in (1, 2, 4, 6, 8, 10):
        snare(origin + 1.172, 0.28, -0.16)
    if bar in (3, 5, 7):
        for offset, v in [(1.62, 0.30), (1.74, 0.54), (1.865, 0.74)]:
            snare(origin + offset, v, -0.18)
    if bar in (1, 3, 4, 6, 8):
        wood(origin + 0.392, 0.153, -0.40)
        wood(origin + 1.648, 0.186, -0.30, 740)
    hatbeats = [0, 0.53, 0.78, 1.04, 1.52, 2.04, 2.55, 2.79, 3.06, 3.53, 3.80]
    for idx, beat in enumerate(hatbeats):
        if bar in (5, 7, 9) and beat > 3.55:
            continue
        if bar == 6 and beat < 0.73:
            continue
        if bar == 0 and beat < 1.1:
            continue
        strength = [1.0, 0.7, 0.42, 0.8, 0.96, 1.02, 0.60, 0.44, 0.72, 0.92, 0.39][idx]
        hat(
            origin + beat * 0.5 + rng.uniform(-0.005, 0.005),
            strength,
            idx in (4, 9),
            0.31 if idx % 3 != 2 else 0.15,
        )
        if idx in (1, 6, 9):
            hat(origin + beat * 0.5 + 0.019, strength * 0.43, False, -0.51)

# Low-register rhythmic hook with short changes in pitch and space around every phrase.
undertow = [
    (0.0, 40, 0.25, 1.0, 1),
    (0.374, 40, 0.085, 0.81, 0),
    (0.758, 47, 0.15, 0.82, -0.3),
    (1.13, 40, 0.28, 0.98, 0.58),
    (1.615, 38, 0.103, 0.79, 0.3),
    (1.75, 40, 0.16, 0.92, -0.5),
]
answer = [
    (0.0, 40, 0.173, 0.97, 1),
    (0.273, 40, 0.11, 0.74, 0),
    (0.754, 43, 0.16, 0.91, 0.7),
    (1.028, 38, 0.235, 0.92, 0.38),
    (1.53, 40, 0.126, 0.9, 0),
    (1.775, 35, 0.13, 0.85, -0.6),
]
for bar in range(11):
    for offset, note, dur, strength, bend in undertow if bar % 2 == 0 else answer:
        if (
            (bar == 0 and offset < 0.35)
            or (bar == 6 and offset < 0.29)
            or (bar == 9 and offset > 1.03)
        ):
            continue
        if bar == 3 and offset > 1.3:
            note += 5
        if bar == 7 and offset > 1.3:
            note += 7
        bass(bar * 2 + offset, note, dur, strength, bend)
bass(22.0, 40, 0.253, 1, 0.55)

# Sparse, slightly bent low-mid chords and cut-up mouth percussion answer the bass.
for at, note, length, strength, pan in [
    (0.79, 59, 0.071, 0.40, -0.59),
    (1.39, 55, 0.089, 0.57, 0.46),
    (2.25, 52, 0.125, 0.77, -0.30),
    (2.75, 55, 0.087, 0.71, 0.45),
    (3.37, 50, 0.116, 0.49, -0.46),
    (4.0, 52, 0.157, 0.89, -0.29),
    (4.013, 59, 0.12, 0.42, 0.47),
    (4.78, 55, 0.13, 0.71, 0.58),
    (5.0, 50, 0.206, 0.88, 0.42),
    (5.014, 57, 0.133, 0.39, -0.59),
    (5.745, 47, 0.119, 0.7, -0.6),
    (6.0, 52, 0.226, 0.82, -0.46),
    (7.0, 54, 0.178, 0.9, 0.59),
    (7.32, 57, 0.123, 0.58, -0.52),
    (8.0, 52, 0.23, 0.87, -0.42),
    (8.016, 59, 0.105, 0.36, 0.53),
    (8.745, 55, 0.151, 0.56, 0.46),
    (9.0, 50, 0.19, 0.83, 0.54),
    (10.0, 47, 0.17, 0.71, -0.40),
    (10.5, 50, 0.13, 0.69, 0.53),
    (11.0, 52, 0.139, 0.79, -0.53),
    (11.25, 54, 0.095, 0.64, 0.57),
    (11.5, 55, 0.09, 0.73, -0.47),
    (12.502, 52, 0.122, 0.63, 0.39),
    (13.00, 50, 0.13, 0.48, -0.43),
    (13.75, 52, 0.17, 0.69, -0.45),
    (14.132, 55, 0.107, 0.71, 0.52),
    (14.76, 57, 0.13, 0.68, -0.5),
    (15.26, 50, 0.09, 0.63, 0.43),
    (16.021, 52, 0.27, 0.85, -0.46),
    (16.14, 59, 0.096, 0.59, 0.51),
    (16.746, 50, 0.10, 0.58, 0.43),
    (17.38, 47, 0.09, 0.62, -0.55),
    (18.0, 52, 0.27, 0.81, -0.47),
    (18.011, 59, 0.17, 0.61, 0.49),
    (20.0, 52, 0.132, 0.85, -0.44),
    (20.508, 59, 0.12, 0.81, 0.42),
    (21.0, 50, 0.18, 0.74, -0.40),
    (21.53, 47, 0.104, 0.79, 0.49),
]:
    knock(at, note, length, strength, pan)

for at, length, strength, pan, syllable in [
    (0.181, 0.104, 0.47, -0.35, -0.4),
    (0.891, 0.106, 0.63, 0.49, 0.4),
    (1.265, 0.077, 0.57, -0.48, -0.7),
    (2.127, 0.098, 0.81, -0.57, -0.5),
    (2.615, 0.060, 0.58, 0.49, 0.74),
    (2.89, 0.098, 0.81, 0.52, 0.25),
    (3.246, 0.048, 0.52, -0.27, 0.12),
    (3.37, 0.083, 0.64, 0.45, -0.6),
    (4.145, 0.115, 0.86, -0.55, 0.03),
    (4.862, 0.096, 0.72, 0.52, 0.73),
    (5.63, 0.075, 0.61, -0.57, -0.85),
    (6.26, 0.093, 0.77, 0.40, 0.43),
    (6.65, 0.055, 0.69, -0.43, -0.25),
    (7.13, 0.097, 0.87, 0.49, -0.33),
    (7.62, 0.056, 0.77, -0.43, 0.5),
    (7.75, 0.045, 0.85, 0.49, 0.75),
    (7.87, 0.073, 0.93, 0.0, -0.4),
    (8.22, 0.107, 0.87, -0.40, -0.35),
    (8.87, 0.1, 0.72, 0.43, 0.54),
    (9.36, 0.094, 0.82, 0.51, -0.46),
    (10.126, 0.094, 0.84, -0.5, -0.65),
    (10.63, 0.077, 0.73, 0.51, 0.42),
    (11.64, 0.058, 0.65, -0.37, -0.56),
    (12.34, 0.047, 0.38, -0.39, 0.42),
    (12.86, 0.092, 0.66, 0.47, -0.17),
    (13.22, 0.078, 0.62, -0.41, 0.52),
    (14.40, 0.055, 0.64, 0.49, -0.51),
    (14.63, 0.064, 0.67, -0.49, 0.62),
    (15.13, 0.049, 0.66, 0.41, 0.11),
    (16.35, 0.093, 0.71, -0.47, 0.36),
    (16.88, 0.088, 0.61, 0.49, -0.41),
    (17.14, 0.071, 0.62, -0.45, 0.13),
    (20.27, 0.078, 0.68, 0.48, -0.30),
    (20.76, 0.068, 0.58, -0.46, 0.61),
    (21.239, 0.093, 0.78, 0.47, 0.40),
    (21.75, 0.061, 0.68, -0.45, -0.46),
]:
    breath(at, length, strength, pan, syllable)

for bar in range(11):
    clap(2 * bar + 0.497, 0.72 if bar in (0, 4, 6) else 0.89)
    if bar not in (5, 7, 9):
        clap(2 * bar + 1.498, 0.84)


def glass(at, note, level, pan=0.0, length=0.56):
    t = time(length)
    f = tone(note)
    modes = [
        (1.0, 0.69, 3.3),
        (1.998, 0.34, 7.9),
        (2.697, 0.21, 12.5),
        (4.07, 0.17, 22.0),
        (5.54, 0.10, 23.4),
        (8.21, 0.057, 28.0),
    ]
    ring = sum(
        a * sin(f * k * t + rng.uniform(-0.1, 0.1)) * np.exp(-t * d)
        for k, a, d in modes
        if f * k < 21000
    )
    ring += 0.09 * noise(t, 2800, 8900) * np.exp(-t * 220)
    ring *= shape(t, 0.0025, min(0.11, length * 0.4))
    add(screen, at, ring, level, pan)
    add(screen, at + 0.043, ring * np.exp(-t * 3.4), 0.145 * level, -0.70)
    add(screen, at + 0.063, ring * np.exp(-t * 3.4), 0.125 * level, 0.76)


def tap(at, level, pan, thuddy=0.5):
    t = time(0.152)
    thump = 0.56 * sin(159 * t + 0.22 * (1 - np.exp(-t * 80))) * np.exp(
        -t * 58
    ) + 0.25 * sin(406 * t + 0.14) * np.exp(-t * 115)
    top = 0.41 * noise(t, 1100, 8500) * np.exp(-t * 151)
    top += 0.29 * sin(1180 * t) * np.exp(-t * 195) + 0.13 * sin(2320 * t) * np.exp(
        -t * 230
    )
    add(screen, at, (thuddy * thump + top) * shape(t, 0.0008), level, pan)


def rush(at, duration, level, pan_start=0, pan_end=0, rising=True, wobble=0.0):
    t = time(duration)
    p = t / duration
    low_air = noise(t, 250, 2000)
    high_air = noise(t, 2000, 8500)
    if not rising:
        p = 1 - p
    moving = low_air * (1 - p * 0.84) + high_air * p**1.5
    pulse = 0.86 + 0.14 * sin((t * 6 + t * t * 20) * (1 + wobble))
    breath = np.sin(np.pi * np.clip(t / duration, 0, 1)) ** (0.95 if rising else 1.7)
    glide_f = 180 if rising else -180
    harmonics = 0.32 * sin(250 * t + glide_f / duration * t * t) + 0.21 * sin(
        429 * t + glide_f / duration * 1.73 * t * t
    )
    pan = np.linspace(pan_start, pan_end, len(p))
    wave_data = (0.57 * moving * pulse + harmonics) * breath * (0.3 + 0.7 * p)
    add(
        screen,
        at,
        wave_data[:, None] * np.sqrt(np.stack([1 - pan, 1 + pan], axis=1)),
        level,
    )


# Preserve the random stream for the original scored picture effects.
rng.bit_generator.state = {
    "bit_generator": "PCG64",
    "state": {
        "state": 223858264105845552376633582009940831833,
        "inc": 170620429216337363907540720311220353113,
    },
    "has_uint32": 0,
    "uinteger": 0,
}

# Orbs, the colon forming, then the timer falling away.
for at, n, amp, pan in [
    (0.085, 76, 0.195, -0.72),
    (0.265, 83, 0.179, 0.74),
    (0.675, 79, 0.109, -0.54),
    (1.015, 88, 0.091, 0.6),
    (1.337, 74, 0.105, -0.47),
    (1.75, 83, 0.115, 0.12),
    (2.0, 76, 0.185, 0.0),
]:
    glass(at, n, amp, pan, 0.40)
for at, duration, amp, start, end in [
    (0.106, 0.35, 0.069, -0.77, 0.61),
    (0.550, 0.44, 0.078, 0.68, -0.63),
    (1.385, 0.41, 0.095, -0.66, 0.37),
    (2.96, 0.77, 0.135, 0.42, -0.46),
]:
    rush(at, duration, amp, start, end, at < 2)
for at, p in [(1.754, -0.24), (1.814, 0.25), (2.0, 0), (2.254, 0.29)]:
    tap(at, 0.26 if at == 2 else 0.14, p, 0.9)

# The fanning gallery has separate pivots over a rising flutter of thin paper edges.
for i, at in enumerate([4.0, 5.0, 6.0, 7.0]):
    tap(at, 0.27 + 0.018 * i, [-0.27, 0.20, -0.12, 0.04][i], 0.96)
    glass(at + 0.013, [64, 69, 74, 78][i], 0.087, [-0.4, 0.5, -0.34, 0.42][i], 0.42)
    for j in range(4 + i):
        tap(
            at + 0.082 + 0.115 * j - 0.004 * j * j,
            (0.085 - j * 0.006) * (1 + i * 0.1),
            -0.64 + j * 0.21,
            0.20,
        )
    rush(
        at + 0.02,
        0.82 if i != 3 else 0.98,
        0.085 + i * 0.027,
        -0.65 if i % 2 == 0 else 0.61,
        0.69 if i % 2 == 0 else -0.61,
        True,
        0.23,
    )
rush(6.85, 1.18, 0.128, -0.13, 0.25, True, 0.38)
for idx, at in enumerate([8.0, 9.0, 10.0, 10.5, 11.0, 11.25, 11.5]):
    tap(
        at,
        0.30 if idx < 3 else 0.21,
        [-0.24, 0.18, -0.25, 0.12, -0.15, 0.23, 0][idx],
        0.65,
    )
    glass(
        at + 0.017,
        [76, 81, 83, 86, 88, 90, 91][idx],
        0.093,
        0.37 if idx % 2 == 0 else -0.42,
        0.25,
    )
    rush(
        at - 0.06,
        0.21 if idx < 4 else 0.14,
        0.055,
        0.43 if idx % 2 else -0.5,
        -0.26 if idx % 2 else 0.42,
    )

# Physical play button, tightening escapement, and a warm resolved orb chime.
rush(11.74, 0.26, 0.144, 0.22, 0.0)
tap(12.0, 0.69, 0.0, 1.14)
tap(12.088, 0.174, 0.04, 0.54)
for i, at in enumerate(
    [
        12.57,
        13.05,
        13.53,
        13.94,
        14.27,
        14.55,
        14.78,
        14.965,
        15.105,
        15.219,
        15.309,
        15.381,
        15.441,
        15.5,
    ]
):
    tap(at, 0.17 + i * 0.0061, -0.17 if i % 2 == 0 else 0.17, 0.08)
    glass(
        at + 0.009,
        76 + i // 3,
        0.043 + i * 0.0036,
        0.19 if i % 2 == 0 else -0.19,
        0.125,
    )
rush(14.66, 0.82, 0.084, -0.17, 0.17, True, 0.46)
tap(15.5, 0.245, 0.0, 0.75)
for at, note, amp, p in [
    (16.0, 64, 0.12, -0.16),
    (16.024, 71, 0.19, 0.17),
    (16.077, 76, 0.205, 0.04),
    (16.16, 78, 0.105, -0.32),
    (16.256, 83, 0.102, 0.39),
]:
    glass(at, note, amp, p, 1.06)

# Beads fan out and lock to a card. A short break leaves its held pose space.
for i, (at, note) in enumerate(
    [
        (16.62, 76),
        (16.88, 79),
        (17.08, 81),
        (17.24, 83),
        (17.38, 86),
        (17.51, 88),
        (17.619, 86),
        (17.720, 83),
        (17.828, 81),
    ]
):
    pos = 0.71 * np.cos(i * 2.05)
    glass(at, note, 0.097 + i * 0.007, pos, 0.34)
    tap(at - 0.002, 0.116, pos, 0.22)
for at, pan in [
    (18.0, -0.68),
    (18.086, 0.63),
    (18.176, -0.34),
    (18.263, 0.33),
    (18.388, 0.0),
]:
    tap(at, 0.247, pan, 0.73)
glass(18.39, 76, 0.160, 0.13, 0.64)
for i, at in enumerate([20.0, 20.53, 21.0, 21.51]):
    tap(at, 0.26, [-0.21, 0.22, -0.11, 0.11][i], 0.83)

# Three pitches, a small wood attack and a single warm sustained finish make the brand mnemonic.
tap(22.0, 0.38, 0, 0.88)
glass(22.02, 64, 0.251, -0.11, 0.76)
glass(22.28, 71, 0.247, 0.13, 1.02)
glass(22.53, 76, 0.321, 0.0, 1.47)
for at, note, gain in [(22.03, 52, 0.060), (22.29, 59, 0.059), (22.54, 64, 0.077)]:
    knock(at, note, 0.22 if note < 64 else 0.36, gain * 3.2, -0.29)


def envelope(pairs):
    xs, ys = np.array(pairs).T
    return np.interp(np.arange(DURATION * RATE) / RATE, xs, ys)[:, None]


# Pull the arrangement under the play click, last tick, and held share card.
lift = envelope(
    [
        (0, 0.72),
        (0.75, 0.90),
        (1.75, 0.87),
        (1.94, 0.88),
        (2.0, 1.0),
        (11.63, 1.0),
        (11.87, 0.55),
        (11.975, 0.027),
        (12.254, 0.025),
        (12.405, 0.83),
        (12.65, 1.0),
        (15.37, 0.97),
        (15.50, 0.075),
        (15.97, 0.03),
        (16.015, 0.84),
        (16.32, 1.0),
        (18.46, 0.96),
        (18.85, 0.13),
        (19.50, 0.077),
        (19.90, 0.11),
        (19.99, 0.96),
        (21.9, 0.99),
        (22.29, 0.63),
        (22.53, 0.02),
        (24.0, 0.0),
    ]
)
# Kick articulation clears a narrow window in the bass while preserving its sustain.
sidechain = np.ones(DURATION * RATE)
for i, hits in enumerate(kicks):
    for beat in hits:
        start = int((i * 2 + 0.5 * beat) * RATE)
        tt = time(0.13)
        sidechain[start : start + len(tt)] *= 1 - 0.33 * np.exp(-tt * 46)
track = (drums + low * sidechain[:, None] + music * 1.09) * lift + screen * 0.92
track = np.tanh(track * 1.19) / np.tanh(1.19)
track *= envelope([(0, 0.0), (0.009, 1), (23.74, 1), (23.995, 0), (24, 0)])
track *= 0.850 / np.max(np.abs(track))

pcm = np.round(track * 8388607).astype(np.int32).ravel()
bytes24 = (
    np.column_stack([pcm & 255, (pcm >> 8) & 255, (pcm >> 16) & 255])
    .astype(np.uint8)
    .tobytes()
)
with wave.open(str(Path(__file__).with_name("score.wav")), "wb") as output:
    output.setnchannels(2)
    output.setsampwidth(3)
    output.setframerate(RATE)
    output.writeframes(bytes24)
