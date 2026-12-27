"""Calculates the two street loops of the game. Nothing is recorded or sampled, so there is no licence to track.
Needs numpy and ffmpeg. Every layer wraps around, so the loops have no seam.
usage: make_street_sound.py [street] [convoy]"""
import subprocess, sys
from pathlib import Path
import numpy as np

OUT = Path(__file__).resolve().parents[2] / 'game/audio'
RATE = 32000
rng = np.random.default_rng(4)


def shaped(x, gain):
    """Circular filter: gain is a function of frequency."""
    return np.fft.irfft(np.fft.rfft(x) * gain(np.fft.rfftfreq(len(x), 1 / RATE)), len(x))


def level(x, rms):
    return x * rms / (np.sqrt(np.mean(x * x)) + 1e-9)


def slow(n, points, lo, hi):
    """Smooth random curve that ends where it starts."""
    k = rng.uniform(lo, hi, points)
    at = np.linspace(0, points, n, endpoint=False)
    i = at.astype(int)
    f = (1 - np.cos((at - i) * np.pi)) / 2
    return k[i] * (1 - f) + k[(i + 1) % points] * f


def add(mix, sound, at, pan, gain):
    i = (int(at * RATE) + np.arange(len(sound))) % mix.shape[1]
    mix[0, i] += sound * gain * np.cos((pan + 1) * np.pi / 4)
    mix[1, i] += sound * gain * np.sin((pan + 1) * np.pi / 4)


def edges(n, attack, release):
    t = np.arange(n) / RATE
    return np.clip(np.minimum(t / attack, (n / RATE - t) / release), 0, 1)


def engine(n, rpm_lo, rpm_hi, revs):
    """A small single: one thump per firing through a rattling body."""
    rate = slow(n, 12, rpm_lo, rpm_hi)
    push = np.zeros(n)
    for _ in range(revs):
        a, w = rng.integers(n), int(rng.uniform(.5, 1.3) * RATE)
        push[(a + np.arange(w)) % n] = np.maximum(push[(a + np.arange(w)) % n], np.sin(np.linspace(0, np.pi, w)) ** 1.5)
    rate = rate * (1 + 2.2 * push)
    phase = np.cumsum(rate) / RATE
    phase *= round(phase[-1]) / phase[-1]
    beat = np.exp(-(phase % 1) * 7) * (.8 + .4 * rng.random(int(phase[-1]) + 2)[phase.astype(int)])
    sound = beat * (rng.standard_normal(n) * .5 + 1)
    c = rng.uniform(130, 210)
    sound = shaped(sound - sound.mean(), lambda f: 1 / (1 + ((f - c) / 90) ** 2) + .35 / (1 + ((f - 3.1 * c) / 160) ** 2) + .12 / (1 + ((f - 1900) / 700) ** 2))
    return level(sound * (1 + 1.6 * push), .1)


def horn(notes, beeps, length, gap):
    parts = []
    for _ in range(beeps):
        n = int(length * rng.uniform(.85, 1.15) * RATE)
        t = np.arange(n) / RATE
        tone = sum(np.tanh(2.5 * np.sin(2 * np.pi * f * t + rng.uniform(0, 6))) for f in notes)
        parts += [tone * edges(n, .012, .03), np.zeros(int(gap * RATE))]
    return np.concatenate(parts) / len(notes)


def voices(n, count):
    """People grumbling: buzz through moving vowel shapes, no words."""
    vowels = np.array([(730, 1090), (270, 2290), (300, 870), (530, 1840), (570, 840), (660, 1720)])
    total = np.zeros(n)
    for _ in range(count):
        f0 = rng.uniform(105, 230)
        at = 0
        track = np.zeros(n)
        while at < n:
            m = int(rng.uniform(.10, .26) * RATE)
            if rng.random() < .24:
                at += m * 3
                continue
            t = np.arange(m) / RATE
            f = f0 * rng.uniform(.88, 1.18) * (1 + .12 * np.linspace(1, -1, m))
            ph = 2 * np.pi * np.cumsum(f) / RATE
            a, b = vowels[rng.integers(6)] * rng.uniform(.92, 1.1)
            s = np.zeros(m)
            for h in range(1, 18):
                fh = h * f0
                s += np.sin(h * ph) / h * (1 / (1 + ((fh - a) / 90) ** 2) + .5 / (1 + ((fh - b) / 130) ** 2) + .04)
            idx = (at + np.arange(m)) % n
            track[idx] += s * edges(m, .03, .05) * rng.uniform(.5, 1)
            at += m
        total += track * slow(n, 6, .2, 1)
    return total


def whistle():
    parts = []
    for length in (.16, .16, .55):
        n = int(length * RATE)
        t = np.arange(n) / RATE
        trill = 1 + .035 * np.sin(2 * np.pi * 32 * t)
        s = np.sin(2 * np.pi * np.cumsum(2650 * trill) / RATE) * (.65 + .35 * np.sin(2 * np.pi * 32 * t)) + .10 * rng.standard_normal(n)
        parts += [s * edges(n, .01, .03), np.zeros(int(.07 * RATE))]
    return np.concatenate(parts)


def echo(mix, seconds, wet):
    n = mix.shape[1]
    out = []
    for ch in mix:
        tail = rng.standard_normal(n) * np.exp(-np.arange(n) / RATE * 6.9 / seconds)
        tail = shaped(tail, lambda f: 1 / (1 + (f / 2600) ** 2))
        w = np.fft.irfft(np.fft.rfft(ch) * np.fft.rfft(tail), n)
        out.append(ch + wet * level(w, np.sqrt(np.mean(ch * ch)) + 1e-9))
    return np.array(out)


def save(name, mix, peak, kbps):
    mix = np.tanh(mix / np.percentile(np.abs(mix), 99.7) * 1.1) * peak
    mix = np.array([shaped(ch, lambda f: f > 25) for ch in mix])      # lopsided waves would push the speaker off its centre
    data = (mix.T * 32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(RATE), '-ac', str(len(mix)), '-i', '-', '-map_metadata', '-1',
                    '-c:a', 'libvorbis', '-b:a', f'{kbps}k', str(OUT / (name + '.ogg'))], input=data, check=True)


def street():
    n = 28 * RATE
    mix = np.zeros((2, n))
    for ch in mix:
        ch += level(shaped(rng.standard_normal(n), lambda f: 1 / (1 + (f / 110) ** 2) * (f > 28)), .022)
        ch += level(shaped(rng.standard_normal(n), lambda f: 1 / (1 + ((f - 900) / 700) ** 2)), .012) * slow(n, 14, .5, 1.5)
    for i in range(9):                                      # motorbikes in the queue, some impatient
        add(mix, engine(n, rng.uniform(19, 25), rng.uniform(26, 34), rng.integers(2, 6)), 0, rng.uniform(-.9, .9), rng.uniform(.35, .8))
    for i in range(2):                                      # buses
        add(mix, engine(n, 11, 14, 1), 0, (-.6, .7)[i], .7)
    crowd = level(voices(n, 12), .085)
    add(mix, crowd, 0, -.35, .8)
    add(mix, level(voices(n, 8), .070), 0, .5, .8)
    kinds = ((415, 523), (440, 554), (370, 466), (349, 440), (523, 659), (311, 392, 494), (233, 294))
    for i in range(38):
        notes = np.array(kinds[rng.integers(len(kinds))]) * rng.uniform(.96, 1.05)
        beeps, length = ((1, .7), (2, .13), (3, .10), (2, .22), (1, 1.4), (5, .09))[rng.integers(6)]
        far = rng.uniform(0, 1)
        s = shaped(np.append(horn(notes, beeps, length, .07), np.zeros(4000)), lambda f: 1 / (1 + (f / (4200 - 3000 * far)) ** 2))
        add(mix, s, i * 28 / 38 + rng.uniform(-.4, .4), rng.uniform(-1, 1), .30 - .20 * far)
    for at, pan in ((5.2, .5), (13.8, -.4), (22.5, .2)):
        add(mix, whistle(), at, pan, .11)
    # phone speakers have no bass, so the bite sits in the middle
    mix = np.array([shaped(ch, lambda f: .45 + 2.6 / (1 + (900 / np.maximum(f, 1)) ** 3)) for ch in mix])
    save('street', echo(mix, 1.1, .35), .80, 96)


def driver(x):
    """A clipped amplifier into a 200 W horn loudspeaker: nothing below 400 Hz, a hard middle, little above 4 kHz."""
    x = np.tanh(2.2 * x)
    return shaped(x, lambda f: (1 / (1 + (420 / np.maximum(f, 1)) ** 6)) / (1 + (f / 4300) ** 4)
                  * (.55 + .9 / (1 + ((f - 1150) / 420) ** 2) + .7 / (1 + ((f - 2600) / 600) ** 2)))


def reed(f, duty):
    """The narrow pulses of an electronic siren, as the sum of their overtones. A sine would sound like a flute."""
    phase = np.cumsum(f) / RATE
    return sum(np.sin(np.pi * h * duty) / h * np.cos(2 * np.pi * h * phase) * np.clip((12000 - h * f) / 2000, 0, 1) for h in range(1, 24))


def tot(seconds):
    """The air horn button, pressed for a moment: 600 and 1200 Hz, a little apart so they growl."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    dip = 1 - .06 * np.exp(-t / .018)                       # the pitch settles after the button closes
    a, b, c = (f * dip for f in (300, 604, 1213))
    return (.5 * reed(a, .3) + reed(b, .38) + .55 * reed(c, .45)) * edges(n, .006, .022) * (1 + .25 * np.sin(2 * np.pi * 47 * t))


def sweep(seconds, lo, hi, per_second, rise=.62, start=0.):
    """Up and down between two notes. About three a second is the yelp, one in four seconds the wail."""
    n = int(seconds * RATE)
    at = (np.arange(n) / RATE * per_second + start) % 1
    up = np.where(at < rise, at / rise, (1 - at) / (1 - rise))
    f = lo * (hi / lo) ** (up ** .85)
    return reed(f, .42) * edges(n, .008, .03)


def wuk(times):
    """One press of the yelp: every sweep is a "wuk", cut short by the thumb."""
    return np.concatenate([np.append(sweep(.235, 725, 1600, 1 / .235, .7), np.zeros(int(.055 * RATE))) for _ in range(times)])


def convoy():
    """The escort that people in Jakarta call "tot tot wuk wuk": blips of the air horn, chirps of the yelp, now and then
    a wail, all pressed by hand and never twice the same. Notes and speeds are those of common police sirens (yelp 725 to
    1600 Hz at 150 to 250 a minute, horn 600 and 1200 Hz). A second motorbike farther off answers."""
    n = 12 * RATE
    near, far = np.zeros((2, n)), np.zeros((2, n))
    song = [(tot, .15, .09), (tot, .15, .14), (wuk, 2, .30), (tot, .13, .08), (tot, .13, .08), (tot, .24, .16), (wuk, 3, .42),
            (tot, .15, .09), (tot, .17, .12), (wuk, 2, .22), (tot, .42, .20), (sweep, 2.3, .35), (tot, .14, .08), (tot, .14, .12),
            (wuk, 4, .35), (tot, .16, .10), (tot, .30, 0)]
    at = .05
    for make, much, gap in song:
        sound = sweep(much, 725, 1500, .42, .55) if make is sweep else make(much)
        add(near, sound, at, -1, .5)
        at += len(sound) / RATE + gap
    assert at < 12, at
    for at, sound in ((1.3, sweep(1.9, 650, 1350, .5)), (4.6, wuk(3)), (6.1, tot(.2)), (6.4, tot(.2)), (9.6, sweep(1.6, 690, 1420, 3.1))):
        add(far, sound, at, -1, .5)
    near, far = driver(near[0]), driver(far[0])
    far = shaped(far, lambda f: 1 / (1 + (f / 1500) ** 2))
    walls = sum(g * np.roll(near, int(s * RATE)) for s, g in ((.061, .22), (.118, .15), (.197, .10)))
    mix = near + shaped(walls, lambda f: 1 / (1 + (f / 2400) ** 2)) + .28 * far
    save('convoy', echo(mix[None], 1.3, .22), .80, 72)


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    for make in (street, convoy):
        if make.__name__ in sys.argv[1:] or not sys.argv[1:]:
            rng = np.random.default_rng(4)
            make()
