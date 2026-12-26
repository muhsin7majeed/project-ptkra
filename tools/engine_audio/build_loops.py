"""Cuts steady engine loops out of recordings of real engines sweeping their revs.

Usage: python build_loops.py <folder with the Freesound previews> <output folder> [car ...]
Needs numpy, scipy and ffmpeg. Sources are listed in assets/audio/engines/SOURCE.md.

For each car: follow the firing frequency through the recording, stretch time so
the revs hold still, then join pieces of whole engine cycles into a loop. Every
loop starts at the same point of the cycle, so the game can blend neighbours
without them cancelling out.
"""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.ndimage import gaussian_filter1d
from scipy.signal import butter, correlate, sosfiltfilt

RATE = 44100
CYCLE = 4  # Firings in one engine cycle, two turns of a four-cylinder engine.
STEP = 1.19  # Each loop's revs over the last one's.

# Freesound number of the recording; stretches with the engine pulling and with
# the throttle shut, as (seconds, hertz) points along the firing frequency; and a
# steady idle as (from, to, hertz).
CARS = {
    # Renault 19, 1.4 litres, under the bonnet.
    "ace": {"file": "141240",
            "on": [[(41.6, 116), (42.4, 160), (43.3, 203)], [(44.6, 125), (47, 160), (49.4, 195)], [(57, 82), (61, 83), (65, 87), (69, 84), (73.6, 81)], [(75.8, 95), (78, 82), (81.5, 70)]],
            "off": [[(7.8, 232), (8.6, 170), (9.5, 105), (10.6, 40)], [(16.0, 212), (17, 145), (18.3, 45)], [(25.4, 68), (26.6, 32)]], "idle": (0.2, 2.9, 26.5)},
    # Renault Duster, 2 litres, behind the exhaust.
    "kiri": {"file": "380719",
             "on": [[(1.6, 55), (2.3, 54), (3, 82), (4.8, 128)], [(10.2, 62), (11.5, 95), (13.0, 141)], [(20.8, 58), (21.6, 62), (22.5, 102), (23.6, 146)]],
             "off": [[(4.9, 128), (5.8, 90), (6.9, 48)], [(13.2, 141), (14.3, 93), (15.2, 52)], [(23.9, 146), (25.0, 92), (26.0, 53)]], "idle": (17, 19.6, 25)},
    # Mini Cooper S, microphones on the engine block, driven hard.
    "urban": {"file": "669622",
              "on": [[(1.3, 31), (2.1, 58), (2.5, 60), (3.4, 102), (3.8, 106), (4.4, 145), (5.25, 213)], [(5.85, 141), (6.6, 172), (7.7, 205)]],
              "off": [[(14.8, 184), (15.35, 122)], [(8.4, 135), (9.5, 130), (11.4, 113)], [(15.6, 120), (19, 115), (23.4, 108)]], "idle": (0.1, 1.1, 30)},
    # Mercedes Sprinter diesel, in front of the engine.
    "eugene": {"file": "873236",
               "on": [[(0.65, 27), (1.0, 60), (1.35, 90)], [(6.95, 27), (7.55, 58)], [(8.3, 40), (8.85, 82)]],
               "off": [[(1.45, 89), (2.3, 60), (3.2, 28)], [(8.95, 81), (9.7, 53), (10.5, 27)]], "idle": (3.6, 5.9, 26)},
    # Subaru WRX, behind the exhaust: the uneven beat of a boxer.
    "carter": {"file": "273334",
               "on": [[(9.65, 30), (9.95, 90), (10.2, 150)], [(22.3, 40), (22.6, 105), (22.9, 160)], [(24.7, 118), (25.05, 146)]],
               "off": [[(10.3, 150), (11.4, 110)], [(16.5, 145), (17.6, 84)], [(25.2, 144), (26.0, 110), (27.2, 65)], [(27.8, 45), (29.5, 30)]], "idle": (1, 6.5, 26)},
    # Scion FR-S, sold elsewhere as the Toyota 86, on a rolling road.
    "kiri86": {"file": "183654",
               "on": [[(4.6, 65), (7, 87), (10, 119), (13, 146), (17, 187), (20, 220), (23, 247)]],
               # Its idle is the WRX's: both are Subaru flat fours. Shutting the throttle leaves mostly the noise of the rollers.
               "off": [], "idle": (1, 6.5, 26), "idle_from": "273334"},
}


def load(folder, name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(Path(folder) / f"{name}.mp3"), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(float)


def follow(sound, points, room=0.15):
    """Firing frequency every 8 ms, near the given points: the pitch at which the
    sound best repeats itself after one firing, half a cycle and a whole cycle."""
    start, end = points[0][0], points[-1][0]
    places = np.arange(start, end, 0.008)
    guide = np.exp(np.interp(places, [p[0] for p in points], np.log([p[1] for p in points])))
    shifts = np.exp(np.linspace(-room, room, 151))
    rate = RATE // 4
    slow = sosfiltfilt(butter(4, 1500, "lowpass", fs=RATE, output="sos"), sound)[::4]
    padded = np.pad(slow, rate)
    scores = []
    for t, f in zip(places, guide):
        longest = int(CYCLE * rate / f / shifts[0]) + 2
        span = int(np.clip(1.6 * CYCLE / f, 0.05, 0.25) * rate)
        begin = int(t * rate) + rate - (span + longest) // 2
        piece = padded[begin:begin + span + longest]
        head = piece[:span]
        size = 2 ** int(np.ceil(np.log2(len(piece) + span)))
        match = np.fft.irfft(np.fft.rfft(piece, size) * np.conj(np.fft.rfft(head, size)), size)[:longest]
        energy = np.concatenate([[0], np.cumsum(piece ** 2)])
        match = match / (np.sqrt((energy[span:span + longest] - energy[:longest]) * energy[span]) + 1e-9)
        score = np.zeros(len(shifts))
        for firings, weight in ((4, 1.0), (3, 0.25), (2, 0.5), (1, 0.35)):
            score += weight * np.interp(firings * rate / (f * shifts), np.arange(longest), match)
        scores.append(score)
    scores = np.array(scores)
    # The best path through all of it; engines can't jump.
    best, back = scores[0], []
    slide = np.arange(-4, 5)
    index = np.arange(len(shifts))
    for row in scores[1:]:
        options = np.stack([np.where((index - s >= 0) & (index - s < len(index)), best[np.clip(index - s, 0, len(index) - 1)], -1e9) - 0.035 * abs(s) for s in slide])
        back.append(slide[options.argmax(0)])
        best = options.max(0) + row
    k = int(best.argmax())
    path = [k]
    for step in reversed(back):
        k -= int(step[k])
        path.append(k)
    return places, gaussian_filter1d(guide * shifts[np.array(path[::-1])], 6)


def hold(sound, places, revs, target, spread):
    """The parts near the target revs, stretched to sit exactly on it."""
    near = np.abs(np.log(revs / target)) < spread
    pieces, i = [], 0
    while i < len(near):
        if not near[i]:
            i += 1
            continue
        j = i
        while j < len(near) and near[j]:
            j += 1
        if (places[j - 1] - places[i]) * target > CYCLE * 3:
            t = np.arange(places[i], places[j - 1], 1 / RATE)
            turned = np.concatenate([[0], np.cumsum(np.interp(t, places, revs))[:-1] / RATE])
            even = np.arange(0, turned[-1], target / RATE)
            wave = np.interp(np.interp(even, turned, t) * RATE, np.arange(len(sound)), sound)
            # Level out the swell of the sweep, but keep each cycle's own life.
            level = np.sqrt(gaussian_filter1d(wave ** 2, RATE * 5 / target)) + 1e-5
            pieces.append(wave / level)
        i = j
    return pieces


def running(wave, size):
    """The strength of every stretch of this size."""
    total = np.concatenate([[0], np.cumsum(wave ** 2)])
    return np.sqrt(np.maximum(total[size:] - total[:-size], 1e-12))


def fold(wave, cycle, points=256):
    """The average cycle."""
    count = int(len(wave) / cycle)
    return np.interp(np.arange(count * points) * cycle / points, np.arange(len(wave)), wave).reshape(count, points).mean(0)


def in_step(pieces, cycle):
    """Trims the pieces so that all start at the same point of the engine cycle."""
    pieces = sorted(pieces, key=len, reverse=True)
    model = fold(pieces[0], cycle)
    result = [pieces[0]]
    for piece in pieces[1:]:
        mine = fold(piece, cycle)
        fit = np.fft.irfft(np.conj(np.fft.rfft(model)) * np.fft.rfft(mine))
        if fit.max() * 256 / 256 < 0.35 * np.linalg.norm(model) * np.linalg.norm(mine):
            continue
        result.append(piece[int(round(fit.argmax() / 256 * cycle)):])
    return result


def join(pieces, target, seconds, rng):
    """A loop of whole cycles, from runs of cycles that fit each other."""
    cycle = CYCLE * RATE / target
    count = max(6, round(seconds * RATE / cycle))
    total = round(count * cycle)
    fade = int(cycle)
    reach = int(cycle * 0.07)
    pieces = in_step(pieces, cycle)
    longest = max(len(p) for p in pieces) / cycle
    turns = int(min(9, max(2, longest - 2.3)))
    run = int(round(turns * cycle))
    pieces = [p for p in pieces if len(p) > run + fade + cycle * 0.2 + reach]
    out = np.zeros(total + 8 * fade + run * 3)
    ramp = np.sin(np.linspace(0, np.pi / 2, fade)) ** 2
    done, used = 0, []
    while done * run < total + 4 * fade + cycle:
        place = done * run
        options = []
        for index, piece in enumerate(pieces):
            for k in range(int((len(piece) - run - fade - reach) / cycle) + 1):
                start = int(round(k * cycle))
                if (index, k) in used:
                    continue
                if place == 0:
                    options.append((rng.random(), start, index, k))
                    continue
                tail = out[place:place + fade]
                low = max(0, start - reach)
                source = piece[low:start + reach + fade]
                fit = correlate(source, tail, "valid", "fft") / (np.linalg.norm(tail) * running(source, fade) + 1e-9)
                best = low + int(fit.argmax())
                if best + run + fade <= len(piece):
                    options.append((fit.max(), best, index, k))
        if not options:
            if not used:
                raise ValueError("too little sound")
            used = used[len(used) // 2 + 1:]
            continue
        # Any of the best few, so the loop doesn't repeat one stretch.
        options.sort(reverse=True)
        _, start, index, k = options[int(rng.integers(min(3, len(options))))]
        used = (used + [(index, k + d) for d in range(-1, 2)])[-3 * max(1, int(sum(len(p) for p in pieces) / cycle / 6)):]
        grain = pieces[index][start:start + run + fade].copy()
        if place > 0:
            grain[:fade] *= ramp
            out[place:place + fade] *= 1 - ramp
        out[place:place + len(grain)] += grain
        done += 1
    # Close the circle where the sound best matches its own beginning, then
    # stretch the little that is left over so the loop is whole cycles long.
    reach = int(cycle * 0.12)
    begin = fade
    head = out[begin:begin + 2 * fade]
    area = out[begin + total - reach:begin + total + reach + 2 * fade]
    fit = correlate(area, head, "valid", "fft") / (running(area, 2 * fade) + 1e-9)
    length = total - reach + int(fit.argmax())
    loop = out[begin:begin + length].copy()
    ahead = out[begin - fade:begin]
    loop[-fade:] = loop[-fade:] * (1 - ramp) + ahead * ramp
    loop = np.interp(np.arange(total) * length / total, np.arange(length + 1), np.append(loop, loop[0]))
    return loop, count


def tilt(loop, hertz, gain):
    """Raises or lowers everything above this pitch, gently and without a delay."""
    parts = np.fft.rfft(loop)
    pitch = np.fft.rfftfreq(len(loop), 1 / RATE)
    share = pitch ** 2 / (pitch ** 2 + hertz ** 2)
    return np.fft.irfft(parts * (1 + (gain - 1) * share), len(loop))


def pull(loop, target):
    """An engine working hard: denser, with more bite."""
    loop = loop / np.sqrt((loop ** 2).mean())
    return tilt(np.tanh(loop * 1.1) + 0.12 * np.tanh(loop * 1.1) ** 2 - 0.05, target * 5, 1.7)


def coast(loop, target):
    """The same engine with the throttle shut: hollow and soft."""
    return tilt(loop, target * 4, 0.42)


def likeness(wave, cycle):
    """How alike neighbouring cycles are, one figure for each pair."""
    whole = [wave[round(k * cycle):round(k * cycle) + int(cycle)] for k in range(int(len(wave) / cycle))]
    return np.array([np.dot(a, b) / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-9) for a, b in zip(whole, whole[1:] + whole[:1])])


def shape(loop, count, points=256):
    """One average cycle, to compare phases."""
    place = np.arange(count * points) * len(loop) / (count * points)
    return np.interp(place, np.arange(len(loop)), loop).reshape(count, points).mean(0)


def build(folder, out, car):
    spec = CARS[car]
    sound = load(folder, spec["file"])
    sound = sosfiltfilt(butter(2, 28, "highpass", fs=RATE, output="sos"), sound)
    rng = np.random.default_rng(7)
    made = {"idle": [], "on": [], "off": []}
    begin, end, hertz = spec["idle"]
    still = sound if "idle_from" not in spec else sosfiltfilt(butter(2, 28, "highpass", fs=RATE, output="sos"), load(folder, spec["idle_from"]))
    lines = [follow(still, [(begin, hertz), (end, hertz)], 0.16)]
    target = float(np.median(lines[0][1]))
    loop, count = join([p for places, revs in lines for p in hold(still, places, revs, target, 0.2)], target, 3.0, rng)
    made["idle"].append((target, loop, count))
    settled = shape(loop, count)
    print(f"  {car} idle: cycles alike {np.median(likeness(loop, CYCLE * RATE / target)):.2f}")
    for side in ("on", "off"):
        lines = [follow(sound, points) for points in spec[side]]
        if not lines:
            continue
        low, high = min(r.min() for _, r in lines), max(r.max() for _, r in lines)
        target = max(low * 1.05, made["idle"][0][0] * 1.25)
        before = settled
        while target < high * 1.02:
            pieces = []
            for spread in (0.05, 0.08, 0.12, 0.17):
                pieces = [p for places, revs in lines for p in hold(sound, places, revs, target, spread)]
                if pieces and max(len(p) for p in pieces) * target / RATE / CYCLE > 5.6 and sum(len(p) for p in pieces) > RATE * 0.9:
                    break
            if pieces and max(len(p) for p in pieces) * target / RATE / CYCLE > 5.4:
                pieces.sort(key=len, reverse=True)
                kept = None
                # Mixed stretches don't always agree; then the longest one does.
                for some in (pieces, pieces[:1], pieces[1:2]):
                    try:
                        loop, count = join(some, target, 2.0, rng)
                    except (ValueError, IndexError):
                        continue
                    alike = likeness(loop, CYCLE * RATE / target)
                    worth = np.median(alike) + 0.5 * min(0.0, alike.min())
                    if kept is None or worth > kept[0] + 0.05:
                        kept = (worth, loop, count, np.median(alike), alike.min())
                    if worth > 0.6:
                        break
                if kept is None or kept[0] < 0.2:
                    target *= STEP
                    continue
                _, loop, count, usual, worst = kept
                source = np.median(np.concatenate([likeness(p, CYCLE * RATE / target)[:-1] for p in pieces]))
                print(f"  {car} {side} {target * 30:5.0f} rpm: cycles alike {source:.2f} recorded, {usual:.2f} in the loop, {worst:.2f} at worst")
                now = shape(loop, count)
                if before is not None:
                    fit = np.fft.irfft(np.fft.rfft(before) * np.conj(np.fft.rfft(now)))
                    turn = int(fit.argmax()) / 256 * len(loop) / count
                    loop = np.roll(loop, int(round(turn)))
                    now = shape(loop, count)
                before = now if before is None else 0.5 * before / np.linalg.norm(before) + now / np.linalg.norm(now)
                made[side].append((target, loop, count))
            target *= STEP
    # Where one side has no recording, its tone is made from the other's.
    for side, other, change in (("on", "off", pull), ("off", "on", coast)):
        have = [t for t, _, _ in made[side]]
        extra = [(t, change(loop, t), n) for t, loop, n in made[other] if all(max(t / h, h / t) > 1.13 for h in have)]
        made[side] = sorted(made[side] + extra, key=lambda entry: entry[0])
    Path(out).mkdir(parents=True, exist_ok=True)
    # Off-throttle loops line up with the pulling ones too.
    listing = {}
    for side in made:
        listing[side] = []
        for target, loop, count in made[side]:
            loop = loop / np.sqrt((loop ** 2).mean()) * 0.16
            peak = np.abs(loop).max()
            if peak > 0.97:
                loop = np.tanh(loop / 0.9) * 0.9
            rpm = round(target * 30)
            name = f"{car}_{side}_{rpm}.wav"
            wavfile.write(Path(out) / name, RATE, (np.clip(loop, -1, 1) * 32767).astype(np.int16))
            listing[side].append([rpm, count])
        print(car, side, listing[side])
    return listing


if __name__ == "__main__":
    folder, out = sys.argv[1:3]
    cars = sys.argv[3:] or list(CARS)
    path = Path(out) / "loops.json"
    known = json.loads(path.read_text()) if path.exists() else {}
    for car in cars:
        known[car] = build(folder, out, car)
    path.write_text(json.dumps(known, indent="\t") + "\n")
