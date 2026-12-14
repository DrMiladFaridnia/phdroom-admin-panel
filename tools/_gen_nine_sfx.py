# One-shot SFX synthesizer for Nine Cards mini-game.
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


def main():
    out_dir = os.path.abspath(OUT_DIR)
    os.makedirs(out_dir, exist_ok=True)
    sounds = {
        'enter.wav': mix(
            tone(220, 0.18, 0.25),
            tone(330, 0.22, 0.22),
            tone(440, 0.28, 0.18),
        ),
        'deal.wav': mix(tone(520, 0.08, 0.28, bend=-0.12), noise(0.05, 0.08)),
        'select.wav': mix(tone(660, 0.07, 0.32), tone(990, 0.05, 0.18)),
        'deselect.wav': mix(tone(420, 0.06, 0.22, bend=-0.2)),
        'ready.wav': mix(
            tone(392, 0.12, 0.25),
            tone(523, 0.14, 0.22),
            tone(659, 0.16, 0.18),
        ),
        'flip_start.wav': mix(
            tone(180, 0.12, 0.22, bend=0.4),
            noise(0.08, 0.12),
        ),
        'flip.wav': mix(tone(300, 0.16, 0.25, bend=0.55), noise(0.06, 0.1)),
        'reveal.wav': mix(tone(523, 0.1, 0.28), tone(784, 0.12, 0.2)),
        'reward.wav': mix(
            tone(523, 0.12, 0.25),
            tone(659, 0.14, 0.22),
            tone(784, 0.18, 0.2),
            tone(1046, 0.22, 0.16),
        ),
        'big_win.wav': mix(
            tone(392, 0.18, 0.22),
            tone(523, 0.2, 0.22),
            tone(659, 0.22, 0.2),
            tone(784, 0.28, 0.18),
            tone(1046, 0.35, 0.16),
        ),
        'lose.wav': mix(
            tone(330, 0.18, 0.22, bend=-0.25),
            tone(247, 0.22, 0.18, bend=-0.15),
        ),
        'finish.wav': mix(tone(440, 0.1, 0.2), tone(554, 0.12, 0.16)),
        'click.wav': mix(tone(880, 0.04, 0.22), noise(0.02, 0.05)),
    }
    for name, samples in sounds.items():
        path = os.path.join(out_dir, name)
        write_wav(path, samples)
        print(name, len(samples))
    print('done', len(sounds), '->', out_dir)


if __name__ == '__main__':
    main()
