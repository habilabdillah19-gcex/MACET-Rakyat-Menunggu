"""Calculates the player's horn: two tones a third apart, as on a real scooter or car, pushed close to full scale so it
cuts through the street. Nothing is recorded or sampled. Needs numpy.
usage: make_horn.py"""
import wave
from pathlib import Path
import numpy as np

OUT = Path(__file__).resolve().parents[2] / 'game/audio/horn.wav'
RATE, SECONDS = 32000, .52
t = np.arange(int(RATE * SECONDS)) / RATE
sound = np.zeros_like(t)
for note, gain in ((415, 1.0), (523, .9)):
    # A horn plate starts a little low and buzzes: strong upper harmonics up to where phone speakers are loudest.
    phase = 2 * np.pi * note * (t - .004 * np.exp(-t * 45) / 45 * 45 * .12)
    for k in range(1, 13):
        sound += gain * np.sin(k * phase + k * k * .6) * (1.0 if k < 7 else .55) / k ** .55
sound /= np.abs(sound).max()
sound = np.tanh(sound * 3.2)       # the plate hits its stop, which is what makes it loud
sound *= np.clip(np.minimum(t / .006, (SECONDS - t) / .05), 0, 1)
sound *= .97 / np.abs(sound).max()
with wave.open(str(OUT), 'wb') as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(RATE)
    f.writeframes((sound * 32767).astype('<i2').tobytes())
print('loudness', round(float(np.sqrt(np.mean(sound ** 2))), 3), 'of full scale')
