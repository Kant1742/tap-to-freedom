"""Makes the tap sounds, assets/sounds/tap_1.wav to tap_6.wav.

Run from the project folder: python3 tool/tap_sounds.py

Players hear these several times a second for hours, so each one is a short,
soft, low "pop": no melody, no ring and almost nothing above 2 kHz, where the
ear tires fastest. The six differ slightly in pitch, less than a melody needs.
"""

import math
import struct
import wave

RATE = 44100
SECONDS = 0.11
ATTACK = 0.004  # A soft start: an instant one clicks.
RELEASE = 0.02  # Ends in silence, so the end does not click either.
DECAY = 0.022
PEAK = 0.5
BASE_HZ = 520
SEMITONES = [-1.8, -1.0, -0.3, 0.4, 1.1, 1.9]


def pop(hz):
    samples = []
    phase = 0.0
    count = int(RATE * SECONDS)
    for i in range(count):
        t = i / RATE
        # The pitch drops quickly at the start, which makes it a pop, not a beep.
        phase += 2 * math.pi * hz * (1 + 0.35 * math.exp(-t / 0.012)) / RATE
        level = math.exp(-t / DECAY)
        if t < ATTACK:
            level *= 0.5 - 0.5 * math.cos(math.pi * t / ATTACK)
        left = SECONDS - t
        if left < RELEASE:
            level *= left / RELEASE
        # The quiet octave keeps it audible on small phone speakers.
        samples.append(level * (math.sin(phase) + 0.2 * math.sin(2 * phase)))
    loudest = max(abs(s) for s in samples)
    return [s * PEAK / loudest for s in samples]


for number, semitones in enumerate(SEMITONES, start=1):
    samples = pop(BASE_HZ * 2 ** (semitones / 12))
    with wave.open(f'assets/sounds/tap_{number}.wav', 'wb') as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(
            b''.join(struct.pack('<h', round(s * 32767)) for s in samples)
        )
