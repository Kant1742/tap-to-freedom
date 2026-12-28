"""Makes the tap sounds, assets/sounds/tap_1.wav to tap_6.wav.

Run from the project folder: python3 tool/tap_sounds.py

A coin: a quick low note, then the higher one it is remembered by. Players
hear it several times a second for hours, so the first note is only a light
touch, both start softly, and the metal shimmer that makes it crisp is gone
within a few hundredths of a second. The six differ slightly in pitch.
"""

import math
import struct
import sys
import wave

RATE = 44100
SECONDS = 0.24
RELEASE = 0.04  # Ends in silence, without a click.
PEAK = 0.36
CENTS = [-45, -27, -9, 9, 27, 45]

# Note: start in seconds, pitch in Hz, loudness, ring time in seconds.
NOTES = [(0.0, 880.0, 0.4, 0.018), (0.042, 1174.7, 1.0, 0.045)]
# Overtone: times the pitch, loudness, share of the ring time. The last two
# are not whole numbers, which is what makes it metal and not a beep.
OVERTONES = [(1, 1.0, 1.0), (2, 0.14, 0.5), (2.76, 0.12, 0.3), (5.4, 0.06, 0.12)]
ATTACK = 0.0025


def coin(cents, lower=1.0):
    tune = 2 ** (cents / 1200) * lower
    samples = [0.0] * int(RATE * SECONDS)
    for start, hz, loudness, ring in NOTES:
        first = int(start * RATE)
        for i in range(first, len(samples)):
            t = (i - first) / RATE
            rise = 1.0 if t >= ATTACK else 0.5 - 0.5 * math.cos(math.pi * t / ATTACK)
            for times, level, share in OVERTONES:
                samples[i] += (
                    rise * loudness * level * math.exp(-t / (ring * share))
                    * math.sin(2 * math.pi * hz * tune * times * t)
                )
    for i in range(len(samples)):
        samples[i] *= min(1.0, (len(samples) - 1 - i) / RATE / RELEASE)
    loudest = max(abs(s) for s in samples)
    return [s * PEAK / loudest for s in samples]


def save(folder, lower=1.0):
    for number, cents in enumerate(CENTS, start=1):
        with wave.open(f'{folder}/tap_{number}.wav', 'wb') as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes(
                b''.join(
                    struct.pack('<h', round(s * 32767)) for s in coin(cents, lower)
                )
            )


if __name__ == '__main__':
    save(sys.argv[1] if len(sys.argv) > 1 else 'assets/sounds')
