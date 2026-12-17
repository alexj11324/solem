#!/usr/bin/env python3
"""
Synthesizes and mixes the 60-second 48 kHz stereo soundtrack for Solem's
Remotion launch film, blending an original minimal Apple-style score,
frame-accurate UI foley, and real bundled Clair de Lune + Light Rain excerpts.
"""

from pathlib import Path
import subprocess
import wave
import numpy as np

RATE = 48000
DURATION = 60.0
SAMPLES = int(RATE * DURATION)
ROOT = Path(__file__).resolve().parents[3]
OUT_DIR = ROOT / "marketing" / "film" / "public"
rng = np.random.default_rng(20261215)


def zeros():
    return np.zeros((SAMPLES, 2), dtype=np.float64)


pad_bus, rhythm_bus, bass_bus, melody_bus, foley_bus, real_bus = (zeros() for _ in range(6))


def time_arr(sec):
    return np.arange(max(1, round(sec * RATE))) / RATE


def midi_hz(m):
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def filtered_noise(n, lo=0.0, hi=20000.0, slope=2):
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1.0 / RATE)
    lp = 1.0 / np.sqrt(1.0 + (f / max(hi, 1.0)) ** (2 * slope))
    hp = 1.0 if lo <= 0 else 1.0 / np.sqrt(1.0 + (lo / np.maximum(f, 1.0)) ** (2 * slope))
    s = np.fft.irfft(spec * lp * hp, n=n)
    return s / max(1e-4, float(s.std()))


def env_ar(t, attack=0.004, release=0.04, gate=None):
    if gate is None:
        gate = max(0.0, float(t[-1]) - release)
    a = np.minimum(1.0, t / max(attack, 1e-5))
    r = np.clip(1.0 - np.maximum(0.0, t - gate) / max(release, 1e-5), 0.0, 1.0) ** 2
    return a * r


def add_stereo(bus, at_sec, sig, gain=1.0, pan=0.0):
    start = int(round(at_sec * RATE))
    if start >= SAMPLES:
        return
    if start < 0:
        sig = sig[-start:]
        start = 0
    end = min(SAMPLES, start + len(sig))
    seg = sig[: end - start]
    if seg.ndim == 1:
        lr = np.sqrt(np.array([1.0 - pan, 1.0 + pan]) * 0.5)
        bus[start:end] += seg[:, None] * (gain * lr)
    else:
        bus[start:end] += seg * gain


def load_audio_excerpt(path: Path, start_sec: float, duration_sec: float) -> np.ndarray:
    cmd = [
        "ffmpeg", "-v", "error",
        "-ss", f"{start_sec:.3f}",
        "-t", f"{duration_sec:.3f}",
        "-i", str(path),
        "-ac", "2", "-ar", str(RATE),
        "-f", "f32le", "-",
    ]
    raw = subprocess.check_output(cmd)
    data = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)
    return data


# --- Instruments ---

def warm_pad(at, notes, dur, gain=0.14):
    t = time_arr(dur + 1.2)
    env = env_ar(t, attack=0.75, release=1.4, gate=dur)
    out = np.zeros((len(t), 2), dtype=np.float64)
    for idx, m in enumerate(notes):
        f = midi_hz(m)
        detune = 0.0018 * (idx - (len(notes) - 1) / 2.0)
        l = (
            np.sin(2 * np.pi * f * (1.0 - detune) * t)
            + 0.28 * np.sin(2 * np.pi * f * 2.0 * (1.0 + detune) * t + 0.4)
            + 0.08 * np.sin(2 * np.pi * f * 3.0 * t + 1.1)
        )
        r = (
            np.sin(2 * np.pi * f * (1.0 + detune) * t + 0.3)
            + 0.28 * np.sin(2 * np.pi * f * 2.0 * (1.0 - detune) * t + 0.9)
            + 0.08 * np.sin(2 * np.pi * f * 3.0 * t + 2.0)
        )
        shimmer = 0.88 + 0.12 * np.sin(2 * np.pi * (0.22 + 0.07 * idx) * t)
        out[:, 0] += l * shimmer
        out[:, 1] += r * shimmer
    out /= max(1, len(notes))
    add_stereo(pad_bus, at, out * env[:, None], gain)


def soft_kick(at, vel=1.0):
    t = time_arr(0.26)
    phase = (45.0 + 3.0 * vel) * t + 68.0 * 0.020 * (1.0 - np.exp(-t / 0.020))
    body = np.tanh(1.3 * np.sin(2 * np.pi * phase)) * np.exp(-t * 14.5)
    click = filtered_noise(len(t), 400, 2600) * np.exp(-t * 170.0)
    sig = (body + 0.07 * click) * env_ar(t, 0.0012, 0.03)
    add_stereo(rhythm_bus, at, sig, 0.50 * vel, 0.0)


def rim_click(at, vel=1.0, pan=0.0):
    t = time_arr(0.11)
    ring = (
        0.55 * np.sin(2 * np.pi * 680.0 * t) * np.exp(-t * 58.0)
        + 0.30 * np.sin(2 * np.pi * 1420.0 * t) * np.exp(-t * 95.0)
        + 0.25 * filtered_noise(len(t), 1400, 6500) * np.exp(-t * 140.0)
    )
    add_stereo(rhythm_bus, at, ring * env_ar(t, 0.0006, 0.02), 0.19 * vel, pan)


def soft_hat(at, vel=1.0, opened=False, pan=0.25):
    t = time_arr(0.16 if opened else 0.055)
    air = filtered_noise(len(t), 6200, 16500) * np.exp(-t * (19.0 if opened else 78.0))
    add_stereo(rhythm_bus, at, air * env_ar(t, 0.001, 0.015), 0.068 * vel, pan)


def sub_bass(at, note, dur, vel=1.0):
    t = time_arr(dur + 0.14)
    f = midi_hz(note)
    c = 2 * np.pi * f * t
    sig = (
        0.82 * np.sin(c)
        + 0.24 * np.sin(2 * c + 0.1) * np.exp(-t * 3.5)
        + 0.08 * np.sin(3 * c) * np.exp(-t * 6.0)
    )
    sig = np.tanh(sig * 1.15) * env_ar(t, 0.012, 0.11, dur)
    add_stereo(bass_bus, at, sig, 0.30 * vel, 0.0)


def glass_bell(at, note, gain=0.14, pan=0.0, dur=0.9, bus=None):
    if bus is None:
        bus = melody_bus
    t = time_arr(dur)
    f = midi_hz(note)
    modes = [(1.0, 0.72, 2.8), (2.0, 0.30, 6.4), (2.756, 0.15, 11.5), (4.07, 0.08, 19.0)]
    ring = sum(
        a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * d)
        for k, a, d in modes
        if f * k < 18000
    )
    ring += 0.04 * filtered_noise(len(t), 2600, 8000) * np.exp(-t * 190.0)
    ring *= env_ar(t, 0.0025, min(0.18, dur * 0.38))
    add_stereo(bus, at, ring, gain, pan)
    # Subtle stereo shimmer echo
    add_stereo(bus, at + 0.055, ring * np.exp(-t * 3.2), gain * 0.14, -pan * 0.75)


def rhodes_pluck(at, note, dur, gain=0.11, pan=0.0):
    t = time_arr(dur + 0.35)
    f = midi_hz(note)
    c = 2 * np.pi * f * t
    tine = 0.22 * np.sin(4 * c) * np.exp(-t * 16.0)
    body = np.sin(c + 0.15 * np.sin(2 * c) * np.exp(-t * 8.0)) + 0.18 * np.sin(2 * c) * np.exp(-t * 4.5)
    sig = (body + tine) * env_ar(t, 0.005, 0.28, dur) * np.exp(-t * 1.4)
    add_stereo(melody_bus, at, sig, gain, pan)


def ui_tap(at, gain=0.22, pan=0.0, pitch=1.0):
    t = time_arr(0.10)
    thump = 0.55 * np.sin(2 * np.pi * (165.0 * pitch) * t) * np.exp(-t * 62.0)
    click = 0.35 * np.sin(2 * np.pi * (980.0 * pitch) * t) * np.exp(-t * 190.0)
    air = 0.20 * filtered_noise(len(t), 1500, 7500) * np.exp(-t * 170.0)
    add_stereo(foley_bus, at, (thump + click + air) * env_ar(t, 0.0007, 0.02), gain, pan)


def ruler_tick(at, gain=0.13, pan=0.0, major=False):
    t = time_arr(0.05)
    f = 1350.0 if major else 1850.0
    sig = (
        np.sin(2 * np.pi * f * t) * np.exp(-t * 160.0)
        + 0.4 * np.sin(2 * np.pi * 320.0 * t) * np.exp(-t * 110.0)
        + 0.25 * filtered_noise(len(t), 2000, 9000) * np.exp(-t * 210.0)
    )
    add_stereo(foley_bus, at, sig * env_ar(t, 0.0005, 0.01), gain * (1.25 if major else 0.78), pan)


def soft_whoosh(at, dur=0.38, gain=0.11, pan_start=-0.5, pan_end=0.5):
    t = time_arr(dur)
    p = t / dur
    low_a = filtered_noise(len(t), 240, 1600)
    hi_a = filtered_noise(len(t), 1800, 6800)
    sweep = (low_a * (1.0 - 0.7 * p) + hi_a * (p ** 1.4)) * (np.sin(np.pi * p) ** 1.3)
    pan = np.linspace(pan_start, pan_end, len(t))
    lr = np.sqrt(np.stack([1.0 - pan, 1.0 + pan], axis=1) * 0.5)
    add_stereo(foley_bus, at, sweep[:, None] * lr, gain)


# =============================================================================
# 1. HARMONIC PADS (E major / C# minor — calm, luminous, architectural)
# =============================================================================
chords = [
    (0.0,  [52, 59, 64, 68], 6.0, 0.13),   # Act 1: Emaj9 open
    (6.0,  [49, 56, 61, 64], 4.0, 0.12),   # Act 2a: C#m7
    (10.0, [45, 52, 57, 64], 4.0, 0.12),   # Act 2b: Amaj7
    (14.0, [47, 54, 59, 63], 2.0, 0.12),   # Act 2c: Badd9 lift
    (16.0, [52, 59, 64, 68], 4.0, 0.11),   # Act 3a: Emaj7
    (20.0, [49, 56, 61, 63], 4.0, 0.11),   # Act 3b: C#m9 -> leads smoothly to Db (C#) Clair de Lune!
    # 24.0 - 31.8: Real Clair de Lune + Light Rain shine cleanly!
    (32.0, [49, 56, 61, 68], 4.5, 0.12),   # Act 5a: Deep flow C#m9
    (36.5, [45, 52, 59, 64], 4.5, 0.12),   # Act 5b: Live Activity Amaj9
    (41.0, [52, 59, 64, 66], 4.0, 0.12),   # Act 6a: Stats Emaj9
    (45.0, [47, 54, 59, 64], 4.0, 0.12),   # Act 6b: Sync & Health Bsus4
    (49.0, [45, 52, 57, 64, 68], 3.5, 0.14), # Act 7a: 13 Awards Amaj9
    (52.5, [47, 54, 59, 66], 3.0, 0.13),   # Act 7b: Share card Badd9
    (55.5, [52, 59, 64, 68], 4.2, 0.14),   # Act 8: Finale Emaj9 resolve
]
for at, notes, dur, gain in chords:
    warm_pad(at, notes, dur, gain)

# =============================================================================
# 2. MINIMAL 120 BPM PULSE & SUB BASS (Active in motion acts, breathes in calm acts)
# =============================================================================
bar_bass = {
    1:  [(0.0, 40, 1.4)],
    2:  [(0.0, 40, 1.4)],
    3:  [(0.0, 37, 0.75), (1.0, 37, 0.65), (1.75, 40, 0.25)],
    4:  [(0.0, 37, 0.75), (1.0, 40, 0.65), (1.75, 44, 0.25)],
    5:  [(0.0, 45, 0.75), (1.0, 45, 0.65), (1.75, 44, 0.25)],
    6:  [(0.0, 45, 0.75), (1.0, 44, 0.65), (1.75, 42, 0.25)],
    7:  [(0.0, 47, 0.85), (1.0, 47, 0.85)],
    8:  [(0.0, 40, 0.85), (1.0, 40, 0.75)],
    9:  [(0.0, 40, 0.85), (1.0, 44, 0.75)],
    10: [(0.0, 37, 0.85), (1.0, 37, 0.75)],
    11: [(0.0, 37, 0.85), (1.0, 44, 0.80)],
    # Bars 12-15 (24s-32s): Silent bass — Clair de Lune & Light Rain carry the harmony
    16: [(0.0, 37, 1.6)],   # 32-34s: Spacious deep flow
    17: [(0.0, 37, 1.6)],   # 34-36s
    18: [(0.5, 45, 1.3)],   # 36.5-38s: Live Activity
    19: [(0.0, 45, 0.85), (1.0, 47, 0.85)],
    20: [(0.5, 40, 0.75), (1.5, 40, 0.45)],  # 41s: Stats groove returns
    21: [(0.0, 40, 0.75), (1.0, 44, 0.65), (1.75, 45, 0.25)],
    22: [(0.0, 47, 0.75), (1.0, 47, 0.65), (1.75, 44, 0.25)],
    23: [(0.0, 47, 0.85), (1.0, 44, 0.75)],
    24: [(0.5, 45, 1.4)],   # 49s: Awards bloom
    25: [(0.0, 45, 1.4)],
    26: [(0.0, 47, 1.4)],
    27: [(0.0, 47, 1.2)],
}

for bar in range(30):
    t0 = bar * 2.0
    if bar in bar_bass:
        for off, note, dur in bar_bass[bar]:
            sub_bass(t0 + off, note, dur, 0.92)

    # Rhythm pattern tailored to each chapter's energy
    if bar in (3, 4, 5, 6, 7, 8, 9, 10, 11, 20, 21, 22, 23):
        # Crisp modern Apple-keynote minimal pulse
        energy = 1.0 if bar in (3, 4, 5, 6, 7, 21, 22, 23) else 0.78
        if bar == 20:
            # Stats starts at 41.0s (halfway through bar 20)
            soft_kick(t0 + 1.0, 0.95)
            rim_click(t0 + 1.5, 0.85, -0.18)
            soft_hat(t0 + 1.25, 0.75, False, 0.22)
            soft_hat(t0 + 1.75, 0.85, True, 0.28)
            continue
        soft_kick(t0 + 0.0, 0.95 * energy)
        soft_kick(t0 + 0.75, 0.62 * energy)
        soft_kick(t0 + 1.0, 0.88 * energy)
        if bar in (4, 6, 9, 22):
            soft_kick(t0 + 1.75, 0.58 * energy)
        rim_click(t0 + 0.5, 0.85 * energy, -0.15)
        rim_click(t0 + 1.5, 0.92 * energy, 0.16)
        for step_i, sub in enumerate([0.25, 0.5, 0.75, 1.25, 1.5, 1.75]):
            soft_hat(t0 + sub, (0.55 if step_i % 2 == 0 else 0.82) * energy, step_i == 5, 0.24 if step_i % 2 == 0 else -0.22)
    elif bar in (16, 17, 18, 19):
        # Act 5 (32-40s): Calm half-time heartbeat during immersive focus & Live Activity
        if bar == 16:
            soft_kick(t0 + 0.6, 0.75)  # Synced with Play tap at 32.6s!
            soft_hat(t0 + 1.5, 0.45, False, 0.18)
        else:
            soft_kick(t0 + 0.0, 0.72)
            rim_click(t0 + 1.0, 0.55, 0.12)
            soft_hat(t0 + 0.5, 0.42, False, 0.22)
            soft_hat(t0 + 1.5, 0.50, True, -0.20)
    elif bar in (24, 25, 26):
        # Act 7 (48-54s): Spacious celebratory lift for sculpted awards
        if bar == 24:
            soft_kick(t0 + 1.0, 0.85)  # 49.0s completion bloom
        else:
            soft_kick(t0 + 0.0, 0.78)
            rim_click(t0 + 1.0, 0.68, -0.12)
            soft_hat(t0 + 0.5, 0.50, False, 0.25)
            soft_hat(t0 + 1.5, 0.58, True, -0.25)

# =============================================================================
# 3. MELODIC RHODES / GLASS MOTIFS (Restrained, memorable)
# =============================================================================
melodic_notes = [
    # Act 2 (6-16s): Gentle shimmering pulse chords
    (6.0, 68, 0.4, 0.10, -0.35), (6.5, 71, 0.4, 0.09, 0.30), (7.5, 64, 0.5, 0.10, -0.20),
    (8.5, 68, 0.4, 0.10, 0.32), (9.5, 73, 0.5, 0.11, -0.30),
    (10.5, 71, 0.4, 0.10, 0.28), (11.5, 68, 0.5, 0.10, -0.25),
    (12.0, 76, 0.6, 0.12, 0.0), (12.5, 73, 0.5, 0.10, -0.35), (13.0, 71, 0.5, 0.10, 0.35),
    (14.0, 75, 0.6, 0.11, -0.25), (14.5, 71, 0.5, 0.10, 0.25), (15.0, 76, 0.6, 0.11, 0.0),
    # Act 3 (16-24s): Light tactile punctuations
    (16.0, 76, 0.5, 0.10, -0.30), (18.0, 73, 0.5, 0.09, 0.30),
    (20.0, 71, 0.5, 0.10, -0.25), (22.0, 75, 0.6, 0.10, 0.25),
    # Act 5 (36.5-41s): Live Activity glance
    (36.5, 76, 0.6, 0.11, -0.25), (37.5, 73, 0.5, 0.10, 0.25), (39.0, 71, 0.6, 0.10, 0.0),
    # Act 6 (41-49s): Stats bars ascending arpeggio!
    (42.0, 64, 0.35, 0.11, -0.45),
    (42.35, 68, 0.35, 0.11, -0.22),
    (42.70, 71, 0.35, 0.11, 0.0),
    (43.05, 73, 0.35, 0.12, 0.22),
    (43.40, 76, 0.50, 0.13, 0.45),
    (45.5, 71, 0.55, 0.11, -0.28),
    (46.2, 76, 0.65, 0.12, 0.28),
]
for at, n, dur, gain, pan in melodic_notes:
    rhodes_pluck(at, n, dur, gain, pan)

# =============================================================================
# 4. REAL SOLEM BUNDLED AUDIO IN ACT 4 (24.0s - 31.9s)
# =============================================================================
clair_path = ROOT / "Solem" / "Sounds" / "sound-pianoClair.m4a"
rain_path = ROOT / "Solem" / "Sounds" / "sound-lightRain.m4a"

clair = load_audio_excerpt(clair_path, start_sec=5.55, duration_sec=5.4)
t_c = np.arange(len(clair)) / RATE
c_env = np.minimum(1.0, t_c / 0.35) * np.clip((5.4 - t_c) / 1.35, 0.0, 1.0) ** 1.5
# Normalize gently so piano sounds rich and present
clair = clair / max(1e-4, float(np.max(np.abs(clair)))) * 0.42
add_stereo(real_bus, 24.15, clair * c_env[:, None], 1.0)

rain = load_audio_excerpt(rain_path, start_sec=4.0, duration_sec=4.3)
t_r = np.arange(len(rain)) / RATE
r_env = np.minimum(1.0, t_r / 0.70) * np.clip((4.3 - t_r) / 0.85, 0.0, 1.0) ** 1.4
rain = rain / max(1e-4, float(np.max(np.abs(rain)))) * 0.24
add_stereo(real_bus, 27.65, rain * r_env[:, None], 1.0)

# =============================================================================
# 5. FRAME-ACCURATE UI FOLEY & SIGNATURE MNEMONICS
# =============================================================================
# Act 1: Two orbs -> colon -> iPhone reveal
glass_bell(0.25, 76, 0.13, -0.55, 0.7, foley_bus)
glass_bell(0.65, 83, 0.12, 0.55, 0.7, foley_bus)
ui_tap(1.60, 0.20, 0.0, 1.0)
glass_bell(1.62, 76, 0.15, 0.0, 0.9, foley_bus)
soft_whoosh(2.45, 0.55, 0.10, -0.4, 0.4)

# Act 2: Horizontal theme swipes (7.2, 8.4, 9.6, 10.8) & 14-theme wall (12.0)
for i, sw in enumerate([7.2, 8.4, 9.6, 10.8]):
    soft_whoosh(sw - 0.12, 0.32, 0.095, 0.45, -0.45)
    ui_tap(sw + 0.04, 0.16, -0.15 if i % 2 == 0 else 0.15, 1.05 + i * 0.04)
    glass_bell(sw + 0.06, [76, 80, 83, 88][i], 0.08, 0.25 if i % 2 == 0 else -0.25, 0.45, foley_bus)
soft_whoosh(11.95, 0.65, 0.12, -0.5, 0.5)
glass_bell(12.10, 83, 0.12, 0.0, 0.85, foley_bus)

# Act 3: Tactile minute ruler opening (16.8s), scrubbing 25->45 & 45->infinity, Tag & Auto-Repeat
ui_tap(16.80, 0.22, 0.0, 0.95)
for idx, tk in enumerate(np.linspace(17.45, 18.75, 11)):
    ruler_tick(float(tk), 0.12, -0.25 + 0.05 * idx, major=(idx % 5 == 0))
for idx, tk in enumerate(np.linspace(19.25, 20.45, 12)):
    ruler_tick(float(tk), 0.12, 0.25 - 0.045 * idx, major=(idx % 5 == 0))
# Reaching infinity (20.55s)
glass_bell(20.55, 88, 0.14, 0.0, 1.0, foley_bus)
# Tag chip (21.2s) & Auto-Repeat toggle (22.3s)
ui_tap(21.25, 0.20, -0.35, 1.1)
ui_tap(22.35, 0.22, 0.35, 1.18)
glass_bell(22.38, 83, 0.10, 0.35, 0.55, foley_bus)

# Act 4: Soundscape sheet open & tab switches
ui_tap(24.02, 0.20, 0.0, 0.92)
ui_tap(27.80, 0.18, 0.15, 1.05)
ui_tap(30.00, 0.18, 0.30, 1.12)

# Act 5: Play button tap (32.6s) -> quiet focus -> Live Activity lift (36.5s)
ui_tap(32.60, 0.34, 0.0, 0.82)
glass_bell(32.63, 76, 0.14, 0.0, 0.85, foley_bus)
soft_whoosh(36.35, 0.48, 0.10, -0.3, 0.3)
glass_bell(36.55, 83, 0.13, 0.0, 0.75, foley_bus)

# Act 6: Stats transition (41.0s) + Sync & Health cards (45.5s, 46.2s)
soft_whoosh(40.90, 0.42, 0.09, 0.4, -0.4)
ui_tap(45.50, 0.18, -0.25, 1.05)
ui_tap(46.20, 0.18, 0.25, 1.15)

# Act 7: Completion harmonic chime (49.0s) & Share card lift (52.5s)
for off, note, amp, pan in [
    (0.00, 64, 0.12, -0.22),
    (0.04, 71, 0.15, 0.20),
    (0.09, 76, 0.17, 0.00),
    (0.16, 80, 0.12, -0.30),
    (0.24, 83, 0.11, 0.32),
]:
    glass_bell(49.00 + off, note, amp, pan, 1.45, foley_bus)
soft_whoosh(52.40, 0.45, 0.10, -0.35, 0.35)
ui_tap(52.55, 0.18, 0.0, 1.02)

# Act 8: Solem iconic 3-note ascending glass brand mnemonic (57.5s)
ui_tap(57.50, 0.24, 0.0, 0.90)
glass_bell(57.52, 64, 0.19, -0.12, 1.10, foley_bus)
glass_bell(57.80, 71, 0.20, 0.12, 1.35, foley_bus)
glass_bell(58.08, 76, 0.25, 0.00, 1.85, foley_bus)

# =============================================================================
# 6. MASTER MIXING & DYNAMICS
# =============================================================================
def envelope_pairs(pairs):
    xs, ys = np.array(pairs, dtype=np.float64).T
    return np.interp(np.arange(SAMPLES) / RATE, xs, ys)[:, None]


# Music ducking curve: breathes gracefully around Clair de Lune/Rain, Play tap, and Finale
music_duck = envelope_pairs([
    (0.0, 0.85), (2.5, 1.0),
    (23.5, 1.0), (24.15, 0.12), (31.5, 0.12), (32.2, 0.85),
    (32.5, 0.35), (32.75, 0.88), (36.5, 1.0),
    (48.7, 0.95), (49.0, 0.65), (49.6, 1.0),
    (55.2, 1.0), (57.2, 0.45), (58.2, 0.15), (59.8, 0.0), (60.0, 0.0),
])

master = (
    (pad_bus * 0.95 + rhythm_bus * 0.90 + bass_bus * 0.95 + melody_bus * 1.0) * music_duck
    + real_bus * 1.05
    + foley_bus * 0.92
)

# Gentle warm saturation and clean peak normalization
master = np.tanh(master * 1.12) / np.tanh(1.12)
fade = envelope_pairs([(0.0, 0.0), (0.04, 1.0), (59.55, 1.0), (59.98, 0.0), (60.0, 0.0)])
master *= fade
peak = float(np.max(np.abs(master)))
if peak > 0:
    master *= 0.88 / peak

wav_path = OUT_DIR / "soundtrack.wav"
m4a_path = OUT_DIR / "soundtrack.m4a"

pcm = np.round(master * 8388607.0).astype(np.int32).ravel()
bytes24 = np.column_stack([pcm & 255, (pcm >> 8) & 255, (pcm >> 16) & 255]).astype(np.uint8).tobytes()
with wave.open(str(wav_path), "wb") as wf:
    wf.setnchannels(2)
    wf.setsampwidth(3)
    wf.setframerate(RATE)
    wf.writeframes(bytes24)

subprocess.check_call([
    "ffmpeg", "-y", "-v", "error",
    "-i", str(wav_path),
    "-c:a", "aac", "-b:a", "320k", "-movflags", "+faststart",
    str(m4a_path),
])
wav_path.unlink()
print(f"Composed 60s stereo soundtrack -> {m4a_path} ({m4a_path.stat().st_size // 1024} KB)")
