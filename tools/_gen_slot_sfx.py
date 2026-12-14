# One-shot SFX synthesizer for Lucky Slot mini-game.
import math
import os
import struct
import wave

OUT_DIR = os.path.join(
    os.path.dirname(__file__),
    '..',
    'assets',
    'sounds',
    'games',
    'slot',
)


def write_wav(path, samples, rate=22050):
    with wave.open(path, 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        frames = b''.join(
            struct.pack(
                '<h',
                max(-32767, min(32767, int(s * 32767))),
            )
            for s in samples
        )
        w.writeframes(frames)


def env(i, n, a=0.02, r=0.25):
    t = i / max(1, n - 1)
    if t < a:
        return t / a
    if t > 1 - r:
        return max(0.0, (1 - t) / r)
    return 1.0


def tone(freq, dur, vol=0.35, rate=22050, bend=0.0):
    n = int(rate * dur)
    out = []
    for i in range(n):
        f = freq * (1 + bend * (i / max(1, n - 1)))
        out.append(math.sin(2 * math.pi * f * i / rate) * vol * env(i, n))
    return out


def noise(dur, vol=0.2, rate=22050):
    n = int(rate * dur)
    out = []
    x = 1234567
    for i in range(n):
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        s = ((x / 0x7FFFFFFF) * 2 - 1) * vol * env(i, n, 0.01, 0.4)
        out.append(s)
    return out


def mix(*seqs):
    m = max(len(s) for s in seqs)
    out = [0.0] * m
    for s in seqs:
        for i, v in enumerate(s):
            out[i] += v
    peak = max(1e-6, max(abs(v) for v in out))
    return [v / peak * 0.85 for v in out]


def later(samples, delay, rate=22050):
    return [0.0] * int(rate * delay) + samples


def reel_ticks():
    """حلقهٔ کوتاهِ کلیکِ ریل — با loop صدای چرخش واقعی می‌دهد."""
    rate = 22050
    out = []
    for i in range(5):
        out += tone(980 + (i % 2) * 180, 0.008, 0.16)
        out += tone(240, 0.014, 0.1, bend=-0.45)
        out += [0.0] * int(rate * 0.032)
    return out


def main():
    out_dir = os.path.abspath(OUT_DIR)
    os.makedirs(out_dir, exist_ok=True)
    sounds = {
        'ambient.wav': mix(
            tone(110, 1.8, 0.12),
            tone(165, 1.8, 0.08),
            tone(220, 1.8, 0.06),
        ),
        'spin_start.wav': mix(
            tone(180, 0.14, 0.28, bend=0.6),
            noise(0.1, 0.14),
            tone(90, 0.18, 0.2),
        ),
        'reel_spin.wav': reel_ticks(),
        'reel_stop.wav': mix(
            tone(220, 0.035, 0.4, bend=-0.25),
            noise(0.03, 0.22),
            tone(110, 0.08, 0.24, bend=-0.35),
        ),
        'result.wav': mix(
            tone(523, 0.08, 0.22),
            later(tone(659, 0.12, 0.2), 0.07),
        ),
        'win.wav': mix(
            tone(523, 0.1, 0.3),
            later(tone(659, 0.1, 0.28), 0.09),
            later(tone(784, 0.12, 0.26), 0.18),
            later(tone(1046, 0.26, 0.24), 0.28),
        ),
        'big_win.wav': mix(
            tone(392, 0.12, 0.26),
            later(tone(523, 0.12, 0.26), 0.1),
            later(tone(659, 0.12, 0.24), 0.2),
            later(tone(784, 0.14, 0.24), 0.3),
            later(tone(1046, 0.28, 0.22), 0.42),
            later(tone(1318, 0.22, 0.16), 0.55),
        ),
        'lose.wav': mix(
            tone(392, 0.12, 0.2, bend=-0.04),
            later(tone(311, 0.14, 0.18, bend=-0.06), 0.11),
            later(tone(247, 0.22, 0.16, bend=-0.08), 0.22),
        ),
        'click.wav': mix(tone(660, 0.05, 0.28), tone(880, 0.04, 0.16)),
        'lever.wav': mix(
            tone(150, 0.16, 0.25, bend=0.35),
            noise(0.1, 0.12),
        ),
        'ui.wav': mix(tone(520, 0.05, 0.22), tone(780, 0.04, 0.14)),
    }
    for name, samples in sounds.items():
        write_wav(os.path.join(out_dir, name), samples)
        print('wrote', name)


if __name__ == '__main__':
    main()
