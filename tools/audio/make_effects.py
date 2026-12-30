"""Calculates the short sounds of the game: the throw, what the shoe lands on, the crowd's verdict, and the buttons.
Nothing is recorded or sampled, so there is no licence to track. Needs numpy.
usage: make_effects.py"""
import wave
from pathlib import Path
import numpy as np

OUT = Path(__file__).resolve().parents[2] / 'game/audio/effects'
RATE = 32000
rng = np.random.default_rng(11)


def clock(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(t):
    return rng.standard_normal(len(t))


def fade(t, attack, release):
    return np.clip(np.minimum(t / attack, (t[-1] - t) / release), 0, 1)


def tone(freq):
    """A sine whose frequency may change from sample to sample."""
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def shaped(x, gain):
    """Filter: gain is a function of frequency. The silence behind the sound keeps its end from wrapping around."""
    n = len(x) + RATE // 4
    return np.fft.irfft(np.fft.rfft(x, n) * gain(np.fft.rfftfreq(n, 1 / RATE)), n)[:len(x)]


def peak(centre, width):
    return lambda f: 1 / (1 + ((f - centre) / width) ** 2)


def sweep(t, x, centre, width):
    """Noise through a filter that moves: slices, each shaped on its own, overlapping by half."""
    size, out = 1024, np.zeros(len(x) + 2048)
    window = np.hanning(size)
    for at in range(0, len(x) - size, size // 2):
        out[at:at + size] += np.fft.irfft(np.fft.rfft(x[at:at + size] * window) * peak(centre[at], width[at])(np.fft.rfftfreq(size, 1 / RATE)), size)
    return out[:len(x)]


def ring(t, modes):
    """Something struck: (frequency, loudness, seconds until it is gone)."""
    return sum(gain * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-6.9 * t / gone) for f, gain, gone in modes)


def room(x, seconds=.5, wet=.22):
    """The street answers."""
    t = clock(seconds)
    tail = shaped(noise(t) * np.exp(-6.9 * t / seconds), lambda f: 1 / (1 + (f / 2500) ** 2))
    n = len(x) + len(tail)
    echo = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(tail, n), n)
    return np.append(x, np.zeros(len(tail))) + wet * echo * np.abs(x).max() / np.abs(echo).max()


def swish(seconds, low, high, top):
    """Air around something quick: brightest at `top`, a share of the length."""
    t = clock(seconds)
    s = t / seconds
    hump = np.exp(-((s - top) / .23) ** 2)
    return sweep(t, noise(t), low + (high - low) * hump, 180 + 500 * hump) * hump * fade(t, .01, .05)


def slap(t, centre, gone):
    return shaped(noise(t), peak(centre, centre * .7)) * np.exp(-6.9 * t / gone)


def crowd(seconds, people, first, second, glide, spread):
    """Many throats on one vowel. glide is the pitch over time, first and second are the vowel's formants."""
    t = clock(seconds)
    total = np.zeros(len(t))
    for _ in range(people):
        late, stop = rng.uniform(0, spread), rng.uniform(.65, 1)
        base = rng.choice((118, 150, 205, 245, 290)) * rng.uniform(.88, 1.14)
        s = np.clip((t - late) / (seconds - late), 0, 1)
        pitch = base * glide(s) * (1 + .018 * np.sin(2 * np.pi * rng.uniform(4, 7) * t + rng.uniform(0, 6)))
        phase = 2 * np.pi * np.cumsum(pitch) / RATE
        a, b = first * rng.uniform(.9, 1.12), second * rng.uniform(.92, 1.1)
        voice = sum(np.sin(h * phase + h) / h ** .6 * (peak(a, 110)(h * base) + .55 * peak(b, 170)(h * base) + .03) for h in range(1, 22) if h * base < 5200)
        breath = shaped(noise(t), peak(b, 500)) * .22
        total += (voice + breath) * np.clip((t - late) / .09, 0, 1) * np.clip((stop - s) / .3, 0, 1) * rng.uniform(.5, 1)
    return total


def claps(seconds, count):
    t = clock(seconds)
    total = np.zeros(len(t))
    for _ in range(count):
        at = int(rng.uniform(.05, .85) ** 1.2 * len(t))
        part = clock(.05)[:len(t) - at]
        total[at:at + len(part)] += slap(part, rng.uniform(900, 2300), .05) * rng.uniform(.3, 1)
    return total


def notes(steps, gone, colour=5):
    """Brass-like stabs: (start, seconds, frequencies)."""
    out = np.zeros(int((max(a + n for a, n, _ in steps) + .1) * RATE))
    for at, length, chord in steps:
        t = clock(length)
        for f in chord:
            tune = sum(np.sin(2 * np.pi * f * k * t * d) / k ** 1.1 * np.exp(-k * t * 1.2) for k in range(1, colour + 1) for d in (.997, 1.003))
            i = int(at * RATE)
            out[i:i + len(t)] += tune * fade(t, .012, .05) * np.exp(-t / gone)
    return out


def unit(x):
    return x / np.abs(x).max()


def save(name, x, drive=1.0):
    x = np.tanh(unit(x - x.mean()) * drive)
    x = unit(x) * .9
    x[-200:] *= np.linspace(1, 0, 200)
    with wave.open(str(OUT / (name + '.wav')), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype('<i2').tobytes())
    print(f'{name:9} {len(x) / RATE:.2f} s  loudness {np.sqrt(np.mean(x * x)):.3f}')


def throwing():
    # Rubber under tension: creaks that repeat. It loops, and the game raises the pitch with the power.
    n = RATE * 6 // 10
    t = np.arange(n) / RATE
    creak = np.exp(-((t * 40) % 1) * 5)
    spectrum = np.fft.rfft(creak * (1 + .25 * np.sin(2 * np.pi * 5 * t)) * (1 + .4 * rng.standard_normal(n)))
    f = np.fft.rfftfreq(n, 1 / RATE)
    stretch = np.fft.irfft(spectrum * (f > 250) * (peak(520, 160)(f) + .4 * peak(1350, 240)(f)), n)
    stretch = unit(stretch) * .9
    with wave.open(str(OUT / 'stretch.wav'), 'wb') as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((stretch * 32767).astype('<i2').tobytes())
    print('stretch   0.60 s, loops')
    save('throw', swish(.42, 300, 1900, .32), 1.6)
    t = clock(1.7)
    deep = tone(280 - 130 * t / 1.7) * np.exp(-2.2 * t) * .7
    save('slow', unit(swish(1.7, 160, 900, .4)) + deep * fade(t, .03, .2), 1.5)
    t = clock(.16)
    save('ready', ring(t, ((1568, 1, .14), (2349, .7, .12), (3136, .25, .07))) * fade(t, .002, .02))


def landing():
    t = clock(.5)
    # On the head: a hollow coconut, with a bend in it. Nobody is hurt.
    hollow = tone(620 + 190 * np.exp(-t * 26)) * np.exp(-t * 17) + .45 * tone(1240 + 300 * np.exp(-t * 26)) * np.exp(-t * 26)
    boing = tone(250 + 90 * t + 45 * np.sin(2 * np.pi * 11 * t)) * np.exp(-t * 8) * np.clip(t / .05, 0, 1) * .42
    save('bonk', room(hollow + boing + .5 * unit(slap(t, 1700, .025))), 1.5)
    t = clock(.3)
    save('helmet', room(ring(t, ((390, 1, .09), (905, .8, .07), (1720, .5, .05))) + unit(slap(t, 1900, .04)), .35), 1.5)
    # Cloth: air is pressed out, no ring at all, then the ribs click.
    puff = slap(t, 380, .2) * np.clip(t / .008, 0, 1)
    ribs = sum(np.append(np.zeros(int(a * RATE)), ring(t, ((2600 + 500 * i, .16, .03),)))[:len(t)] for i, a in enumerate((.05, .08, .12)))
    save('umbrella', room(unit(puff) + ribs, .3), 1.4)
    # A tray of little plastic bags: a soft thud, crackling foil, and three things that fall.
    t = clock(.75)
    foil = noise(t) * np.repeat(np.random.default_rng(8).random(len(t) // 180 + 1) ** 5, 180)[:len(t)]
    crackle = sweep(t, foil, np.full(len(t), 4300.), np.full(len(t), 2600.)) * np.clip(t / .01, 0, 1) * np.exp(-t * 6)
    drops = sum(np.append(np.zeros(int(a * RATE)), slap(t, c, .03))[:len(t)] * v for a, c, v in ((.24, 900, .5), (.33, 1300, .4), (.47, 1050, .3)))
    save('goods', room(unit(slap(t, 300, .09)) + .8 * unit(crackle) + drops, .3), 1.5)


def people():
    up = crowd(1.7, 34, 760, 1500, lambda s: 1 + .42 * np.sin(np.pi * np.clip(s * .9 + .1, 0, 1)), .16)
    save('cheer', room(unit(up) + .55 * unit(claps(1.7, 90)), .7, .3), 1.7)
    down = crowd(1.25, 26, 340, 780, lambda s: 1.12 - .32 * s, .14)
    save('boo', room(down, .6, .28), 1.6)
    # Cars go by close: tyres and wind, and the engine sinks as it leaves.
    t = clock(2.4)
    near = np.exp(-((t - 1) / .42) ** 2)
    tyres = sweep(t, noise(t), 350 + 750 * near, 260 + 520 * near)
    engine = tone(124 - 28 * np.clip((t - 1) / .5, 0, 1))
    save('pass', (unit(tyres) + .3 * np.tanh(4 * engine)) * near * fade(t, .1, .3), 1.4)


def verdict():
    c, e, g, high = 523.25, 659.25, 783.99, 1046.5
    win = notes([(0, .13, (c, e)), (.13, .13, (e, g)), (.26, .13, (g, high)), (.42, .75, (c, e, g, high))], .5)
    save('win', room(win, .6), 1.3)
    # The trombone of a joke that failed.
    lose = np.zeros(int(1.75 * RATE))
    for at, length, f in ((0, .3, 311.1), (.34, .3, 293.7), (.68, .3, 277.2), (1.02, .7, 261.6)):
        t = clock(length)
        bend = f * (1 - .07 * np.clip(t - .25, 0, 1) / .45 + .022 * np.sin(2 * np.pi * 6.5 * t) * (length > .5))
        phase = 2 * np.pi * np.cumsum(bend) / RATE
        wah = 500 + 900 * np.sin(np.pi * np.clip(t / length, 0, 1))
        i = int(at * RATE)
        lose[i:i + len(t)] += sum(np.sin(k * phase) / k ** .5 * peak(wah, 420)(k * f) for k in range(1, 11)) * fade(t, .03, .06)
    save('lose', room(lose, .5), 1.3)
    t = clock(.07)
    save('tap', ring(t, ((880, 1, .05), (1760, .35, .03))) + .35 * unit(slap(t, 2400, .012)))


def spread(modes, by=.05):
    """The same thing struck at another spot: every partial moves a little."""
    return tuple((f * rng.uniform(1 - by, 1 + by), g * rng.uniform(.7, 1.3), gone * rng.uniform(.8, 1.2)) for f, g, gone in modes)


def knocks():
    """What a shoe strikes, three of each. The game picks one, and sets loudness and pitch from the impulse and the mass."""
    for i in range(1, 4):
        t = clock(.42)
        door = ring(t, spread(((92, 1.5, .2), (183, 1.2, .27), (305, .8, .3), (520, .5, .26), (850, .35, .2), (1310, .22, .15), (2150, .12, .08))))
        dent = unit(slap(t, rng.uniform(950, 1250), .045))
        rattle = np.zeros(len(t))
        for n, at in enumerate(np.cumsum(rng.uniform(.018, .04, 5)) + .03):
            k = int(at * RATE)
            rattle[k:] += slap(t[:len(t) - k], 1500, .03) * .72 ** n
        save(f'paint_{i}', room(door + 1.3 * dent + .35 * unit(rattle), .35), 2.0)
        t = clock(.34)
        # Laminated glass is stiff and well damped: a hard click, a short high ring, the frame below it.
        pane = ring(t, spread(((210, .9, .12), (640, .8, .12), (1480, .7, .1), (2650, .5, .07), (4100, .25, .045))))
        save(f'glass_{i}', room(pane + .9 * unit(slap(t, rng.uniform(2600, 3300), .012)), .3), 1.6)
        t = clock(.3)
        save(f'rubber_{i}', room(ring(t, spread(((74, 1.4, .14), (128, .9, .11), (236, .3, .07)))) + .5 * unit(slap(t, rng.uniform(320, 460), .05)), .25), 1.5)
        t = clock(.3)
        sole = unit(slap(t, rng.uniform(760, 980), .04)) + .8 * unit(slap(t, rng.uniform(190, 240), .075))
        grit = shaped(noise(t) * (rng.random(len(t)) > .985), peak(3600, 2200)) * np.exp(-t * 22)
        save(f'asphalt_{i}', room(sole + .5 * unit(grit), .3), 1.7)


def bodies():
    """What people make: soles, hands, clothes and breath. Quiet, and each only when the picture shows it."""
    for i in range(1, 5):
        t = clock(.2)
        heel = slap(t, rng.uniform(150, 210), .05)
        ball = np.append(np.zeros(int(rng.uniform(.045, .07) * RATE)), slap(t, rng.uniform(420, 640), .06))[:len(t)]
        grit = shaped(noise(t) * (rng.random(len(t)) > .97), peak(3200, 1800)) * np.exp(-((t - .07) / .04) ** 2)
        save(f'step_{i}', unit(heel) + .55 * unit(ball) + .3 * unit(grit), 1.2)
    for i in range(1, 4):
        t = clock(.12)
        save(f'clap_{i}', room(slap(t, rng.uniform(1100, 1900), .035) + .5 * slap(t, rng.uniform(600, 800), .03), .25, .15), 1.3)
        t = clock(.34)
        brush = np.exp(-((t - .13) / .07) ** 2) + .5 * np.exp(-((t - .24) / .05) ** 2)
        save(f'cloth_{i}', sweep(t, noise(t), 1700 + 1500 * brush, np.full(len(t), 1500.)) * brush, 1.1)
    # A sharp breath in, and a tired one out: only air on the shape of a mouth.
    t = clock(.38)
    rise = np.clip(t / .22, 0, 1) ** 2 * np.clip((.36 - t) / .06, 0, 1)
    save('gasp', shaped(noise(t), lambda f: peak(900, 260)(f) + .8 * peak(2100, 420)(f) + .3 * peak(3400, 700)(f)) * rise, 1.1)
    t = clock(.8)
    fall = np.clip(t / .12, 0, 1) * np.exp(-3.4 * t) * np.clip((.78 - t) / .2, 0, 1)
    save('breath', shaped(noise(t), lambda f: peak(620, 260)(f) + .5 * peak(1500, 420)(f)) * fall, 1.1)


def save_loop(name, x, drive=1.0):
    """No fades: the end meets the start."""
    x = unit(np.tanh(unit(x - x.mean()) * drive)) * .8
    with wave.open(str(OUT / (name + '.wav')), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype('<i2').tobytes())
    print(f'{name:9} {len(x) / RATE:.2f} s  loops')


def round_noise(n, gain):
    """Noise without a seam."""
    f = np.fft.rfftfreq(n, 1 / RATE)
    return np.fft.irfft(gain(f) * np.exp(1j * rng.uniform(0, 2 * np.pi, len(f))), n)


def engine(beats, cylinders, body, hiss):
    """One second at a steady speed: beats firings per second, uneven from cylinder to cylinder."""
    n = RATE
    t = np.arange(n) / RATE
    strokes = np.zeros(n)
    strength = 1 + rng.uniform(-.16, .16, cylinders)
    for k in range(beats):
        strokes[int(k * n / beats)] += strength[k % cylinders]
    f = np.fft.rfftfreq(n, 1 / RATE)
    gain = sum(g * peak(c, w)(f) for c, w, g in body)
    tune = np.fft.irfft(np.fft.rfft(strokes) * gain, n)
    air = round_noise(n, lambda f: peak(1500, 1100)(f) * (f > 200)) * (1 + .8 * np.sin(2 * np.pi * beats * t))
    return unit(tune) + hiss * unit(air)


def running():
    """Loops that the game bends with revolutions, slip and speed. The firing rates belong to Reactor.LOOP_RPM."""
    save_loop('engine', engine(50, 4, ((62, 40, 1.4), (130, 60, 1), (290, 120, .5), (700, 300, .16)), .10), 1.6)       # four cylinders, 1500 rpm
    save_loop('engine_bike', engine(75, 6, ((95, 50, 1), (210, 80, 1), (520, 200, .5), (1300, 500, .2)), .10), 1.6)    # six cylinders, 1500 rpm
    save_loop('engine_scooter', engine(25, 1, ((80, 35, 1.2), (190, 70, 1), (430, 160, .6), (1100, 500, .22)), .14), 1.8)  # one cylinder, 3000 rpm
    n = RATE
    t = np.arange(n) / RATE
    # Tyres that let go: a howl with a rough edge.
    howl = sum(g * np.sin(2 * np.pi * h * t + 1.6 * np.sin(2 * np.pi * 7 * t) + p) for h, g, p in ((840, 1, 0), (1130, .6, 1), (1685, .35, 2)))
    save_loop('skid', howl * (1 + .5 * unit(round_noise(n, lambda f: (f > 0) * (f < 60) * 1.))) + 1.1 * unit(round_noise(n, peak(1500, 900))), 1.4)
    crumbs = unit(round_noise(n, lambda f: (f > 0) * (f < 90) * 1.)) ** 2
    save_loop('scrape', unit(round_noise(n, lambda f: peak(2300, 1300)(f) * (f > 300))) * (.35 + crumbs), 1.4)
    save_loop('air', unit(round_noise(n, lambda f: peak(620, 420)(f) * (f > 120))) * (1 + .5 * np.sin(2 * np.pi * 4 * t)), 1.1)


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    throwing()
    landing()
    people()
    verdict()
    knocks()
    running()
    bodies()
