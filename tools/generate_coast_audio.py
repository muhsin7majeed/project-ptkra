"""Generate the placeholder coastal audio loops (requires ffmpeg)."""

import math
import random
import struct
import subprocess
from pathlib import Path


RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio" / "coast"


def noise_pair(seconds, seed):
    rng = random.Random(seed)
    white = [rng.uniform(-1, 1) for _ in range(RATE * seconds)]
    slow, fast = 0.0, 0.0
    result = []
    for value in white * 2:
        slow += 0.028 * (value - slow)
        fast += 0.18 * (value - fast)
        result.append((slow, fast - slow))
    return result[len(white):]


def encode(name, samples):
    pcm = b"".join(struct.pack("<h", int(max(-1, min(1, sample)) * 32767)) for sample in samples)
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-",
         "-c:a", "libvorbis", "-q:a", "4", str(OUT / f"{name}.ogg")],
        input=pcm,
        check=True,
    )


def engine():
    for i, (low, high) in enumerate(noise_pair(2, 19)):
        t = i / RATE
        turn = math.tau * t
        pulse = sum(math.sin(turn * 50 * h + h * 1.7) * gain
                    for h, gain in enumerate((0.0, .30, .16, .085, .055, .038, .022, .02)))
        yield pulse * (.83 + .1 * math.sin(25 * turn)) + .26 * low + .1 * high


def surf():
    for i, (low, high) in enumerate(noise_pair(24, 81)):
        phase = math.tau * i / (RATE * 24)
        swell = (.5 + .5 * math.sin(phase * 4 + .6 * math.sin(phase * 3))) ** 1.6
        foam = (.5 + .5 * math.sin(phase * 4 - .8)) ** 2.0
        yield low * (.54 + 2.5 * swell) + high * (.09 + 1.55 * foam)


def door():
    for i, (low, high) in enumerate(noise_pair(1, 92)[: RATE // 4]):
        t = i / RATE
        slam = (math.sin(math.tau * 79 * t) * .5 + low + .5 * high) * math.exp(-42 * t)
        click_time = t - .028
        latch = .48 * high * math.exp(-125 * click_time) if click_time > 0 else 0.0
        yield (slam + latch) * min(1.0, t * 1200.0)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    encode("door", door())
    encode("engine", engine())
    encode("surf", surf())
    encode("tire", (1.7 * low + 1.2 * high for low, high in noise_pair(6, 43)))
    encode("gravel", (1.3 * low + 2.4 * high * (1.0 + .45 * math.sin(math.tau * 17 * i / RATE))
                      for i, (low, high) in enumerate(noise_pair(6, 64))))
