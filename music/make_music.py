"""Makes the music of RakettiKisut: three slow, warm pieces over a soft lofi beat.

Everything is calculated here, no recordings are used. Needs Python with numpy, and
Windows for the last step (its own MP3 encoder, to_mp3.ps1):

    python make_music.py            all three pieces, about half a minute
    python make_music.py hill       only the pieces whose names begin like this

Each piece: the beat alone, then the chords twice (with a low hum from the third
chord on), each time ending at home, and then it rings out. The silences between
the pieces, and which of them comes next, are up to the game (scripts/music.gd).
"""
import multiprocessing
import os
import subprocess
import sys
import wave

import numpy as np

RATE = 44100
TONE = RATE // 4              # notes are calculated at this rate: quicker, and they are dark anyway
BPM = 72
BEAT = 60.0 / BPM
BAR = 4 * BEAT
STEP = BAR / 16               # a sixteenth note
LEAD = 0.5                    # quiet before the first beat
DRUM_BARS = 4                 # the drums are alone this long
TIMES = 2                     # the chords are played this many times
BARS = DRUM_BARS + TIMES * 16
LENGTH = LEAD + BARS * BAR + 6.5
SAMPLES = int(LENGTH * TONE) * 4

# Chords: name, length in bars, bass note, the four notes above it (MIDI numbers,
# 60 = C4). Most notes stay where they are, the others move one step.
#
# The last three chords bring it home: the bass goes to the fifth of the key and
# falls to the root, the note below the root climbs into it, the note above it
# sinks into it, and the last chord is plain, with the root at both ends.
SONGS = {
    "home": [                   # walking home: falls step by step
        ("B♭maj9", 2, 46, (53, 60, 62, 69)),
        ("Fmaj7/A", 2, 45, (53, 60, 64, 69)),
        ("Gm9", 2, 43, (53, 58, 62, 69)),
        ("Fadd9", 2, 41, (53, 57, 60, 67)),
        ("Dm7", 2, 38, (53, 57, 60, 65)),
        ("B♭maj7", 2, 46, (53, 58, 62, 69)),
        ("C9sus4", 1, 48, (53, 58, 62, 67)),
        ("C9", 1, 48, (52, 58, 62, 67)),
        ("F", 2, 41, (53, 57, 60, 65)),
    ],
    "hill": [                   # up the hill and back: the bass climbs and returns
        ("Dadd9", 2, 38, (54, 57, 62, 64)),
        ("Em7", 2, 40, (55, 59, 62, 64)),
        ("D/F♯", 2, 42, (54, 57, 62, 64)),
        ("G6maj7", 2, 43, (54, 59, 62, 64)),
        ("D/F♯", 2, 42, (54, 57, 62, 64)),
        ("Em7", 2, 40, (55, 59, 62, 64)),
        ("Asus4", 1, 45, (52, 57, 62, 64)),
        ("A7", 1, 45, (52, 55, 61, 64)),
        ("D", 2, 38, (50, 54, 57, 62)),
    ],
    "photo": [                  # an old photograph: the wistful fourth chord
        ("A♭maj7", 2, 44, (51, 55, 60, 63)),
        ("Cm7", 2, 48, (51, 55, 58, 63)),
        ("D♭maj9", 2, 49, (53, 56, 60, 63)),
        ("D♭m6", 2, 49, (52, 56, 58, 63)),
        ("A♭add9/C", 2, 48, (51, 58, 63, 68)),
        ("Fm7", 2, 41, (56, 60, 63, 72)),
        ("D♭m6", 1, 49, (56, 61, 64, 70)),
        ("E♭7", 1, 51, (55, 61, 63, 70)),
        ("A♭", 2, 44, (56, 60, 63, 68)),
    ],
}


def timed(song):
    """Every chord of the piece: its number in the song, whether it is home (the last
    one of the song) and the end of the whole piece, when it starts, its length in
    seconds, its bass and its notes."""
    at = LEAD + DRUM_BARS * BAR
    for time in range(TIMES):
        for i, (_, bars, bass, notes) in enumerate(song):
            home = i == len(song) - 1
            yield i, home, home and time == TIMES - 1, at, bars * BAR, bass, notes
            at += bars * BAR


# --- tools ---------------------------------------------------------------

def hertz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def decibels(value):
    return 10 ** (value / 20)


def low(f, corner, order=2):
    return 1 / np.sqrt(1 + (f / corner) ** (2 * order))


def high(f, corner, order=2):
    return 1 / np.sqrt(1 + (corner / np.maximum(f, 1e-6)) ** (2 * order))


def shape(x, curve, pad=8192, rate=RATE):
    """Filters a sound (the last axis is time) with any frequency curve."""
    n = x.shape[-1] + pad
    size = 1 << int(np.ceil(np.log2(n)))
    f = np.fft.rfftfreq(size, 1 / rate)
    return np.fft.irfft(np.fft.rfft(x, size) * curve(f), size)[..., :x.shape[-1]]


def add(track, sound, at, rate=RATE):
    """Mixes a sound into a track, starting at a time in seconds."""
    start = int(round(at * rate))
    if start < 0:
        sound, start = sound[..., -start:], 0
    end = min(track.shape[-1], start + sound.shape[-1])
    if end > start:
        track[..., start:end] += sound[..., :end - start]


def full_rate(track):
    """From the rate of the notes to the rate of the finished sound."""
    part = np.fft.rfft(track)
    part[..., -1] = 0
    full = np.zeros(part.shape[:-1] + (SAMPLES // 2 + 1,), complex)
    full[..., :part.shape[-1]] = part
    return np.fft.irfft(full, SAMPLES) * 4


def rise(t, seconds):
    """A soft start without a corner."""
    return np.sin(np.clip(t / seconds, 0, 1) * np.pi / 2) ** 2


def slow_noise(rng, n, every, rate=RATE):
    """A value that wanders smoothly between -1 and 1."""
    points = rng.uniform(-1, 1, int(n / rate / every) + 4)
    x = np.arange(n) / rate / every
    i = x.astype(int)
    mix = (1 - np.cos((x - i) * np.pi)) / 2
    return points[i] * (1 - mix) + points[i + 1] * mix


def room(rng, seconds, bands, before=0.012):
    """The echo of a room: noise that dies away, the high part soonest."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    echo = np.zeros((2, n))
    for bottom, top, dying, level in bands:
        noise = shape(rng.standard_normal((2, n)), lambda f: high(f, bottom) * low(f, top))
        noise /= np.sqrt(np.mean(noise ** 2))
        echo += noise * level * np.exp(-6.9 * t / dying)
    echo *= rise(t, 0.02)
    echo = np.concatenate([np.zeros((2, int(before * RATE))), echo], axis=1)
    return echo / np.sqrt(np.sum(echo ** 2, axis=1, keepdims=True))


def in_room(x, echo, amount):
    """Dry sound plus its echo."""
    size = 1 << int(np.ceil(np.log2(x.shape[-1] + echo.shape[-1])))
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(echo, size), size)[..., :x.shape[-1]]
    return x + wet * amount


def evened(echo, amount):
    """How strongly to play each note so that the room favours none of them.

    A room swallows some pitches and swells others, by luck. Without this the
    home note can be the weakest one in the chord that should land on it.
    """
    size = 1 << 19
    heard = np.mean(np.abs(1 + amount * np.fft.rfft(echo, size)) ** 2, axis=0)
    strength = {}
    for note in range(36, 76):
        edges = hertz(note) * 2 ** (np.array([-9, 9]) / 1200) * size / RATE
        strength[note] = np.mean(heard[int(edges[0]):int(edges[1]) + 2]) ** -0.5
    middle = np.median(list(strength.values()))
    return {note: np.clip(value / middle, 0.4, 2.5) for note, value in strength.items()}


def wobble(rng, x, wow=7.0, flutter=1.5):
    """Old tape: the pitch sways by a few cents. Slow sway and fast tremble."""
    n = x.shape[-1]
    t = np.arange(n) / RATE
    cents = wow * (0.6 * np.sin(2 * np.pi * 0.43 * t + 1) + 0.7 * slow_noise(rng, n, 1.1))
    cents += flutter * (0.6 * np.sin(2 * np.pi * 6.3 * t) + 0.6 * slow_noise(rng, n, 0.09))
    place = np.cumsum(2 ** (cents / 1200)) - 1
    place *= (n - 1) / place[-1]
    return np.stack([np.interp(place, np.arange(n), side) for side in x])


def loudness(x):
    """Loudness as people hear it (ITU-R BS.1770, in LUFS)."""
    def ear(f):
        shelf = 1 + (decibels(4.0) - 1) * high(f, 1500, 1) ** 2
        return shelf * high(f, 38, 2)
    heard = shape(x, ear)
    block, hop = int(0.4 * RATE), int(0.1 * RATE)
    power = np.cumsum(np.concatenate([[0], np.sum(heard ** 2, axis=0)]))
    blocks = (power[block::hop] - power[:-block:hop][:len(power[block::hop])]) / block
    blocks = blocks[blocks > 10 ** ((-70 + 0.691) / 10)]
    if not len(blocks):
        return -99.0
    gate = np.mean(blocks) * 0.1
    return -0.691 + 10 * np.log10(np.mean(blocks[blocks > gate]))


def level(x, wanted):
    """The wanted loudness, with the two sides equally strong."""
    x = x / np.sqrt(np.mean(x ** 2, axis=1, keepdims=True))
    return x * decibels(wanted - loudness(x))


def fade_ends(x):
    """Every file begins and ends at exactly zero."""
    n = int(0.02 * RATE)
    tail = int(1.5 * RATE)
    x[..., :n] *= rise(np.arange(n), n)
    x[..., -tail:] *= 1 - rise(np.arange(tail), tail)
    return x


def save(name, x):
    data = np.clip(x, -1, 1).T * 32767
    data += np.random.default_rng(1).triangular(-1, 0, 1, data.shape) * 0.5
    with wave.open(name, "wb") as file:
        file.setnchannels(2)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(np.round(data).astype("<i2").tobytes())


# --- drums ---------------------------------------------------------------

def kick(rng, force):
    t = np.arange(int(0.6 * RATE)) / RATE
    pitch = 52 + 74 * np.exp(-t / 0.026) + 10 * np.exp(-t / 0.12)
    body = np.sin(2 * np.pi * np.cumsum(pitch) / RATE)
    body *= rise(t, 0.0025) * (0.75 * np.exp(-t / 0.11) + 0.25 * np.exp(-t / 0.2))
    felt = shape(rng.standard_normal(len(t)), lambda f: high(f, 250) * low(f, 1500))
    felt *= np.exp(-t / 0.007) * rise(t, 0.001) * 1.2
    return np.tanh((body + felt * 0.3) * 1.7) * 0.85 * force


def snare(rng, force):
    t = np.arange(int(0.6 * RATE)) / RATE
    pitch = 178 + 46 * np.exp(-t / 0.014)
    body = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / 0.062)
    body += 0.45 * np.sin(2 * np.pi * np.cumsum(pitch * 1.72) / RATE) * np.exp(-t / 0.036)
    wires = shape(rng.standard_normal(len(t)), lambda f: high(f, 800) * low(f, 3400, 1.5))
    wires *= 0.75 * np.exp(-t / 0.065) + 0.25 * np.exp(-t / 0.16)
    paper = shape(rng.standard_normal(len(t)), lambda f: high(f, 280) * low(f, 1100))
    paper *= np.exp(-t / 0.04)
    hit = 0.62 * body + (0.30 + 0.25 * force) * wires * 1.7 + 0.5 * paper * 2.0
    hit *= rise(t, 0.0018 + 0.004 * (1 - force))
    return np.tanh(hit * 1.2) * 0.62 * force


def hat(rng, force, length=0.038):
    t = np.arange(int(max(0.15, length * 7) * RATE)) / RATE
    metal = sum(np.sign(np.sin(2 * np.pi * f * 1.02 * t + rng.uniform(0, 6)))
                for f in (2053, 3044, 3693, 5227, 5400, 8001)) / 6
    noise = rng.standard_normal(len(t)) * 0.5
    sound = shape(0.45 * metal + noise, lambda f: high(f, 5200, 2) * low(f, 8800, 2))
    return sound * np.exp(-t / length) * rise(t, 0.0025) * 0.62 * force


# One bar is sixteen steps. The kicks, the snares and the hats of each kind of bar, with
# their strength from 0 to 1. No fills, few hats, and the snare stays soft.
BEAT_BARS = {
    "full": ({0: 1.0, 10: 0.7}, {4: 0.46, 12: 0.5}, {6: 0.2, 14: 0.17}),
    "less": ({0: 1.0}, {4: 0.46, 12: 0.5}, {14: 0.17}),
    "land": ({0: 0.9}, {}, {}),             # one kick under the home chord
    "rest": ({}, {}, {}),
}
PLAN = ["less", "less", "full", "less"] + TIMES * (7 * ["full", "less"] + ["land", "rest"])


def drum_hits(rng):
    track = np.zeros((2, SAMPLES))

    def put(sound, bar, step, late, loose, side=0.0):
        at = LEAD + bar * BAR + step * STEP + late + rng.normal(0, loose)
        add(track, np.stack([sound * (1 - side), sound * (1 + side)]), at)

    for bar, kind in enumerate(PLAN):
        kicks, snares, hats = BEAT_BARS[kind]
        for step, force in kicks.items():
            put(kick(rng, force * rng.uniform(0.94, 1.0)), bar, step, 0.002, 0.003)
        for step, force in snares.items():
            put(snare(rng, force * rng.uniform(0.93, 1.06)), bar, step, 0.019, 0.004, 0.03)
        for step, force in hats.items():
            put(hat(rng, force * rng.uniform(0.8, 1.15), rng.uniform(0.026, 0.038)), bar, step, 0.008, 0.005, 0.14)
    return track


def crush(x, rate, bits, drive):
    """An old sampler: few samples a second, few steps of loudness."""
    peak = np.max(np.abs(x))
    x = np.tanh(x / peak * drive) / np.tanh(drive)
    n = x.shape[-1]
    held = (np.floor(np.arange(n) * rate / RATE) * RATE / rate).astype(int)
    x = x[..., np.minimum(held, n - 1)]
    steps = 2 ** (bits - 1)
    return np.round(x * steps) / steps


def dust(rng):
    """The small clicks and the breath of an old record."""
    t = np.arange(SAMPLES) / RATE
    track = np.zeros((2, SAMPLES))
    count = rng.poisson(5.5 * LENGTH)
    where = rng.integers(0, SAMPLES, count)
    size = rng.lognormal(-1.1, 0.75, count) * rng.choice([-1, 1], count)
    side = rng.uniform(0.35, 0.65, count)
    track[0, where] += size * (1 - side)
    track[1, where] += size * side
    track = shape(track, lambda f: high(f, 700) * low(f, 4200))
    hiss = shape(rng.standard_normal((2, SAMPLES)), lambda f: high(f, 300, 1) * low(f, 2600, 1))
    track = track * 0.16 + hiss * 0.0011
    end = LEAD + (len(PLAN) - 1) * BAR
    return track * rise(t, 2.0) * (1 - rise(t - end + 1.0, 3.5))


def drums():
    rng = np.random.default_rng(80)
    hits = drum_hits(rng)
    box = room(rng, 0.5, [(180, 900, 0.34, 1.0), (900, 4500, 0.26, 0.8)], 0.004)
    hits = in_room(hits, box, 0.28)
    x = crush(hits, 26040, 10, 1.3)
    x = shape(x, lambda f: high(f, 32) * low(f, 6800, 1.5))
    # the steps of the old sampler must not be heard when nothing plays
    size = int(0.03 * RATE)
    strength = np.convolve(np.max(np.abs(hits), axis=0), np.ones(size) / size, "same")
    x = x * rise(strength / np.max(strength), 0.006)
    x *= 0.39 / np.max(np.abs(x))
    return fade_ends(x + dust(rng))


# --- the warm sounds -----------------------------------------------------

def felt_note(rng, note, seconds, force):
    """A piano with felt between the hammers and the strings."""
    n = int((seconds + 0.9) * TONE)
    t = np.arange(n) / TONE
    base = hertz(note)
    sound = np.zeros((2, n))
    place = np.clip((note - 57) / 60, -0.3, 0.3)
    phases = rng.uniform(0, 6.28, 11)
    for string, share in ((-0.5, 1.35), (0.6, 0.65)):
        for k in range(1, 11):
            f = base * 2 ** (string / 1200) * k * np.sqrt(1 + 0.00035 * k * k)
            loud = decibels(-6.8 * (k - 1)) * low(f, 1500, 1) * rng.uniform(0.85, 1.15) * share
            dying = 15 * (220 / base) ** 0.5 / (1 + 0.4 * (k - 1))
            shape_ = 0.65 * np.exp(-6.9 * t / (dying * 0.45)) + 0.35 * np.exp(-6.9 * t / (dying * 1.3))
            tone = np.sin(2 * np.pi * f * t + phases[k]) * shape_ * loud
            sound[0] += tone * (1 - place)
            sound[1] += tone * (1 + place)
    thump = shape(rng.standard_normal(n), lambda f: high(f, 120) * low(f, 600), rate=TONE) * np.exp(-t / 0.028)
    sound = sound * rise(t, 0.014) + thump * rise(t, 0.004) * 0.22
    return sound * force * (1 - rise(t - seconds, 0.85))


def piano(song, rng):
    echo = room(rng, 2.6, [(150, 700, 2.3, 1.0), (700, 3000, 1.5, 0.7)], 0.02)
    even = evened(echo, 0.42)
    track = np.zeros((2, SAMPLES // 4))
    for i, home, last, at, length, bass, notes in timed(song):
        hold = length + (4.5 if last else 0.1)
        late = 0.008
        for k, note in enumerate((bass,) + notes):
            force = (0.62, 0.62, 0.66, 0.66, 0.6)[k] * rng.uniform(0.92, 1.06) * even[note]
            add(track, felt_note(rng, note, hold, force), at + late, TONE)
            late += rng.uniform(0.016, 0.034) * (1.6 if home else 1)
        if length > BAR:                # the same chord once more, quieter
            again = at + BAR + (2 if i % 2 and not home else 0) * BEAT
            late = 0.012
            for note in notes[1:]:
                force = (0.24 if home else 0.33) * rng.uniform(0.85, 1.1) * even[note]
                add(track, felt_note(rng, note, at + hold - again, force), again + late, TONE)
                late += rng.uniform(0.014, 0.03)
    track = in_room(wobble(rng, full_rate(track), 4.0, 0.8), echo, 0.42)
    return shape(track, lambda f: high(f, 45) * low(f, 2600, 1.5))


def pad(song, rng):
    """Slow strings from an old synthesizer: no strike, they only swell."""
    echo = room(rng, 3.0, [(180, 700, 2.8, 1.0), (700, 2800, 1.8, 0.6)], 0.03)
    even = evened(echo, 0.5)
    track = np.zeros((2, SAMPLES // 4))
    for i, home, last, at, length, bass, notes in timed(song):
        early = 0.55
        hold = length + (2.4 if last else 0.15)
        fall = 3.2 if last else 1.9
        n = int((early + hold + fall) * TONE)
        t = np.arange(n) / TONE
        slow = t[::64]
        corner = 430 + 420 * rise(slow, 3.2) - 260 * rise(slow - 3.4, 3.0)
        chord = np.zeros((2, n))
        for k, note in enumerate((bass,) + notes):
            base = hertz(note)
            force = (0.75, 1.0, 0.95, 0.85, 0.75)[k] * even[note]
            for cents, side in ((-6.0, -0.55), (0.5, 0.0), (5.5, 0.55)):
                sway = cents + 2.5 * slow_noise(rng, n, 1.7, TONE)
                turn = 2 * np.pi * np.cumsum(base * 2 ** (sway / 1200)) / TONE + rng.uniform(0, 6.28)
                voice = np.zeros(n)
                step = np.exp(1j * turn)
                partial = np.ones(n, complex)
                for h in range(1, 13):
                    if base * h > 3500:
                        break
                    partial *= step
                    strength = low(base * h, corner, 2) / h ** 1.15
                    voice += (partial * np.exp(0.7j * h)).imag * np.interp(t, slow, strength)
                chord[0] += voice * force * (1 - side)
                chord[1] += voice * force * (1 + side)
        chord *= rise(t, 1.7) * (1 - rise(t - early - hold, fall))
        add(track, chord, at - early, TONE)
    track = full_rate(track)
    track = np.tanh(track / np.max(np.abs(track)) * 1.1)
    track = in_room(wobble(rng, track, 4.0, 0.5), echo, 0.5)
    return shape(track, lambda f: high(f, 45) * low(f, 2400, 1.5))


def key_note(rng, note, seconds, force):
    """An electric piano: bell-like for a moment, then round."""
    n = int((seconds + 0.6) * TONE)
    t = np.arange(n) / TONE
    base = hertz(note) * 2 ** (rng.uniform(-2, 2) / 1200)
    turn = 2 * np.pi * base * t
    bright = (1.5 * np.exp(-t / 0.6) + 0.5) * force * (200 / base) ** 0.3
    sound = np.sin(turn + bright * np.sin(turn + 0.4))
    sound += 0.035 * np.sin(turn * 5.02) * np.exp(-t / 0.07) * force
    dying = 14 * (220 / base) ** 0.4
    sound *= rise(t, 0.009) * (0.5 * np.exp(-6.9 * t / (dying * 0.5)) + 0.5 * np.exp(-6.9 * t / (dying * 1.5)))
    return sound * force * (1 - rise(t - seconds, 0.55))


def keys(song, rng):
    echo = room(rng, 2.2, [(160, 800, 1.8, 1.0), (800, 3000, 1.2, 0.7)], 0.018)
    even = evened(echo, 0.3)
    track = np.zeros((2, SAMPLES // 4))
    for i, home, last, at, length, bass, notes in timed(song):
        hold = length + (4.5 if last else 0.05)
        late = 0.022
        for k, note in enumerate((bass,) + notes):
            force = (0.6, 0.62, 0.62, 0.6, 0.55)[k] * rng.uniform(0.93, 1.06)
            add(track, np.tile(key_note(rng, note, hold, force) * even[note], (2, 1)), at + late, TONE)
            late += rng.uniform(0.004, 0.011)
        if length > BAR and not home:   # a lazy answer between the beats
            again = at + BAR + (6 if i % 2 else 10) * STEP
            for note in notes:
                add(track, np.tile(key_note(rng, note, at + hold - again, 0.3 * rng.uniform(0.85, 1.1)) * even[note], (2, 1)),
                    again + 0.02 + rng.uniform(0, 0.012), TONE)
    track = full_rate(track)
    t = np.arange(SAMPLES) / RATE
    sway = 0.13 * np.sin(2 * np.pi * 3.2 * t)
    track = np.tanh(track / np.max(np.abs(track)) * 1.6)
    track = np.stack([track[0] * (1 + sway), track[1] * (1 - sway)])
    track = in_room(wobble(rng, track, 9.0, 2.2), echo, 0.3)
    return shape(track, lambda f: high(f, 45) * low(f, 2600, 1.5))


# Which sound plays which song, and the seed of its small accidents.
SOUNDS = {"home": (piano, 11), "hill": (pad, 22), "photo": (keys, 33)}


def hum(song):
    """One low, round note under each chord. It comes in later than the chords."""
    rng = np.random.default_rng(7)
    track = np.zeros((2, SAMPLES // 4))
    for i, _, last, at, length, bass, _ in timed(song):
        if i < 2:
            continue
        hold = length - 0.12 + (2.0 if last else 0)
        n = int((hold + 1.6) * TONE)
        t = np.arange(n) / TONE
        sway = 3.0 * np.sin(2 * np.pi * 4.6 * t) * rise(t - 0.8, 1.5) + 3 * slow_noise(rng, n, 0.9, TONE)
        turn = 2 * np.pi * np.cumsum(hertz(bass) * 2 ** (sway / 1200)) / TONE
        tone = np.sin(turn) + 0.42 * np.sin(2 * turn + 0.5) + 0.16 * np.sin(3 * turn + 1.1) + 0.05 * np.sin(4 * turn)
        tone *= rise(t, 0.22) * (0.72 + 0.28 * np.exp(-t / 1.5)) * (1 - rise(t - hold, 1.4 if last else 0.3))
        add(track, np.tile(tone, (2, 1)), at + 0.01, TONE)
    track = np.tanh(full_rate(track) * 0.8)
    return shape(track, lambda f: high(f, 40) * low(f, 520, 1.5))


# -------------------------------------------------------------------------

HERE = os.path.dirname(os.path.abspath(__file__))


def render(name):
    """One whole piece: the chords, the hum and the drums together."""
    make, seed = SOUNDS[name]
    x = fade_ends(level(make(SONGS[name], np.random.default_rng(seed)), -21.0))
    x += fade_ends(level(hum(SONGS[name]), -25.0))
    x += drums()
    path = os.path.join(HERE, name + ".wav")
    save(path, x)
    return path, "%-6s %.1f s, loudness %.1f LUFS, peak %.2f" % (name, LENGTH, loudness(x), np.max(np.abs(x)))


def main():
    words = tuple(sys.argv[1:])
    names = [name for name in SONGS if not words or name.startswith(words)]
    with multiprocessing.Pool(len(names)) as pool:
        made = pool.map(render, names)
    for _, about in made:
        print(about)
    subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
                    os.path.join(HERE, "to_mp3.ps1"), "-Folder", HERE, "-Kbps", "128"], check=True)
    for path, _ in made:
        os.remove(path)


if __name__ == "__main__":
    main()
