"""Synthesise the game's four sound effects as small mono WAV files.

Written rather than downloaded: no licensing question, tiny files, and the
exact character of each sound is reproducible from this script.
"""
import math, struct, wave

RATE = 22050
PEAK = 0.45  # headroom, so nothing clips or sounds harsh on a phone speaker


def normalise(samples, target):
    """Scale to a fixed peak, so relative loudness is a deliberate choice
    rather than a side effect of how each sound happens to be built."""
    peak = max(abs(s) for s in samples)
    if peak == 0:
        return samples
    gain = target / peak
    return [s * gain for s in samples]


def write(path, samples):
    frames = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s))
        frames += struct.pack('<h', int(v * 32767))
    with wave.open(path, 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(bytes(frames))


def n_samples(ms):
    return int(RATE * ms / 1000)


def fade(i, total, attack_ms=3):
    """Short attack, exponential decay: no click at either end."""
    attack = max(1, n_samples(attack_ms))
    a = min(1.0, i / attack)
    return a * math.exp(-4.0 * i / total)


def move():
    """A soft, very short tick. It plays on every swipe, so it must not nag."""
    total = n_samples(70)
    out = []
    seed = 12345
    low = 0.0
    for i in range(total):
        # Deterministic pseudo-noise, so the file is byte-identical each run.
        seed = (1103515245 * seed + 12345) % (2 ** 31)
        noise = (seed / 2 ** 30) - 1.0
        # One-pole lowpass whose cutoff falls over the burst: a dull "thp".
        k = 0.30 * (1.0 - 0.7 * i / total)
        low += k * (noise - low)
        body = 0.5 * math.sin(2 * math.pi * 180 * i / RATE)
        out.append(PEAK * 0.55 * fade(i, total) * (low * 1.6 + body))
    return out


def merge():
    """A bright bell for a merge: the reward sound, so it carries further."""
    total = n_samples(220)
    base = 523.25  # C5
    partials = ((1.0, 1.0), (2.0, 0.42), (3.0, 0.18), (4.02, 0.08))
    out = []
    for i in range(total):
        t = i / RATE
        # A touch of upward pitch at the onset gives it a struck feel.
        bend = 1.0 + 0.06 * math.exp(-60 * t)
        v = sum(a * math.sin(2 * math.pi * base * m * bend * t)
                for m, a in partials)
        out.append(PEAK * fade(i, total, attack_ms=2) * v / 1.68)
    return out


def game_over():
    """Three falling notes. Resigned, not punishing."""
    notes = (392.00, 311.13, 261.63)  # G4, Eb4, C4
    each = n_samples(200)
    out = [0.0] * (each * len(notes))
    for index, freq in enumerate(notes):
        start = index * each
        for i in range(each):
            t = i / RATE
            v = (math.sin(2 * math.pi * freq * t)
                 + 0.3 * math.sin(2 * math.pi * freq * 2 * t))
            out[start + i] += PEAK * 0.8 * fade(i, each, attack_ms=12) * v / 1.3
    return out


def milestone():
    """Three rising notes: the mirror of game_over, and heard far less
    often, so it is allowed to be the brightest thing in the game."""
    notes = (523.25, 659.25, 783.99)  # C5, E5, G5
    each = n_samples(130)
    total = each * len(notes) + n_samples(160)  # room for the last to ring
    out = [0.0] * total
    for index, freq in enumerate(notes):
        start = index * each
        # Each note rings on past the next, so the three stack into a chord
        # rather than reading as three separate pings.
        length = total - start
        for i in range(length):
            t = i / RATE
            v = (math.sin(2 * math.pi * freq * t)
                 + 0.35 * math.sin(2 * math.pi * freq * 2 * t)
                 + 0.12 * math.sin(2 * math.pi * freq * 3 * t))
            out[start + i] += PEAK * 0.7 * fade(i, length, attack_ms=4) * v / 1.5
    return out


BASE = '/Users/stephane/Documents/mobile-dev/twenty-forty-eight/assets/audio'
# The tick is deliberately the quietest: it plays on every single swipe.
write(f'{BASE}/move.wav', normalise(move(), 0.34))
write(f'{BASE}/merge.wav', normalise(merge(), 0.78))
write(f'{BASE}/game_over.wav', normalise(game_over(), 0.62))
write(f'{BASE}/milestone.wav', normalise(milestone(), 0.80))
print('written')
