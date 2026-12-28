"""Makes the notes of the tap sounds players can choose: assets/sounds/taps/.

Run from the project folder: python3 tool/tap_sounds.py

lib/application/tap_sound.dart decides which note each tap plays; a note it
uses needs a file here. Numbers in file names are MIDI numbers (72 is the C
above middle C).
"""

import math
import os
import struct
import wave

RATE = 44100
FOLDER = 'assets/sounds/taps'

# Overtones: times the pitch, loudness, share of the ring time.
PLAIN = [(1, 1, 1), (2, 0.3, 1)]
BRIGHT = [(1, 1, 1), (2, 0.3, 0.8), (2.76, 0.12, 0.3), (5.4, 0.06, 0.12)]
GLASS = [(1, 1, 1), (2.76, 0.35, 0.4), (5.4, 0.18, 0.15)]
WOOD = [(1, 1, 1), (3.93, 0.28, 0.25), (9.2, 0.07, 0.1)]
DEEP = [(1, 1, 1), (2, 0.4, 0.6), (3, 0.15, 0.4)]

# Marimba notes on their own, and those that come with a bass note.
MARIMBA = [72, 74, 76, 79, 81, 83, 84, 86, 89]
MARIMBA_BASS = [
    (72, 60), (79, 60), (71, 55), (79, 55), (69, 57), (76, 57), (77, 53), (84, 53),
]
TUNE = [69, 71, 72, 74, 76, 77, 79, 81, 83, 84, 86]
MUSIC_BOX = [72, 74, 76, 79, 81, 84, 86, 88, 91, 93]
TICKS = 4


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def save(name, seconds, notes, volume=1.0):
    """Mixes notes of (start, Hz, loudness, ring time, overtones)."""
    samples = [0.0] * math.ceil(RATE * seconds)
    for start, pitch, loudness, ring, overtones in notes:
        first = int(start * RATE)
        for i in range(first, len(samples)):
            t = (i - first) / RATE
            samples[i] += loudness * min(1.0, t / 0.0015) * sum(
                level * math.exp(-t / (ring * share))
                * math.sin(2 * math.pi * pitch * times * t)
                for times, level, share in overtones
            )
    # Ends in silence, without a click.
    release = int(RATE * 0.02)
    for i in range(release):
        samples[-1 - i] *= i / release
    # Every sound is equally strong over its loudest 50 ms.
    window = int(RATE * 0.05)
    power = loudest = 0.0
    for i, s in enumerate(samples):
        power += s * s - (samples[i - window] ** 2 if i >= window else 0)
        loudest = max(loudest, power)
    gain = 0.16 / math.sqrt(loudest / window)
    gain = min(gain, 0.8 / max(abs(s) for s in samples)) * volume
    with wave.open(f'{FOLDER}/{name}.wav', 'wb') as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(
            b''.join(struct.pack('<h', round(s * gain * 32767)) for s in samples)
        )


os.makedirs(FOLDER, exist_ok=True)
for m in MARIMBA:
    save(f'marimba_{m}', 0.35, [(0, hz(m), 1, 0.075, WOOD)])
for m, bass in MARIMBA_BASS:
    save(
        f'marimba_{m}_{bass}',
        0.55,
        [(0, hz(m), 1, 0.075, WOOD), (0, hz(bass), 0.8, 0.16, DEEP)],
    )
for m in TUNE:
    save(f'tune_{m}', 0.4, [(0, hz(m), 1, 0.09, BRIGHT)])
for m in MUSIC_BOX:
    save(f'box_{m}', 0.5, [(0, hz(m), 1, 0.13, GLASS)])
for k in range(TICKS):
    save(
        f'tick_{k + 1}',
        0.05,
        [(0, 2300 + k * 170, 1, 0.005, GLASS), (0, 900 + k * 60, 0.5, 0.006, PLAIN)],
        volume=0.35,
    )
save(
    'tenth',
    0.6,
    [
        (0, 988, 1, 0.05, PLAIN),
        (0.07, 1319, 1, 0.16, BRIGHT),
        (0.07, 1976, 0.35, 0.12, PLAIN),
    ],
)
