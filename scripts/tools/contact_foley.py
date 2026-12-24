"""Rebuild dry contact sounds from the tracked ElevenLabs takes with NumPy."""
from pathlib import Path
import wave

import numpy as np

SFX = Path(__file__).resolve().parents[2] / "assets/sfx"
OUT = SFX / "contacts"
RATE = 44100


def take(name, seconds, low, high, speed=1.0):
    with wave.open(str(SFX / (name + ".wav"))) as stream:
        assert stream.getnchannels() == 1 and stream.getsampwidth() == 2
        raw = np.frombuffer(stream.readframes(stream.getnframes()), "<i2").astype(float)
        ratio = speed * stream.getframerate() / RATE
    start = max(0, np.argmax(abs(raw) > 0.08 * abs(raw).max()) - 100)
    data = np.interp(start + np.arange(round(seconds * RATE)) * ratio,
                     np.arange(len(raw)), raw, right=0)
    # Broad bands only. Pad before filtering to avoid wrapping the attack.
    n = 2 * len(data)
    f = np.fft.rfftfreq(n, 1 / RATE)
    gain = (1 - np.exp(-(f / low)**2)) / (1 + (f / high)**4)
    data = np.fft.irfft(np.fft.rfft(data, n) * gain)[:len(data)]
    data[:44] *= np.linspace(0, 1, 44)
    data[-len(data)//3:] *= np.linspace(1, 0, len(data[-len(data)//3:]))
    return data / max(1, abs(data).max())


def mix(name, *layers):
    data = np.zeros(RATE)
    end = 0
    for delay, gain, samples in layers:
        i = round(delay * RATE)
        data[i:i+len(samples)] += gain * samples
        end = max(end, i + len(samples))
    data = data[:end]
    data *= min(.84 / abs(data).max(), .105 / np.sqrt(np.mean(data**2)))
    with wave.open(str(OUT / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        stream.writeframes((data * 32767).astype("<i2").tobytes())


def targets():
    # Short board slap, with a second low contact when the base lands.
    board = take("hits/hit_01", .105, 140, 3200, 1.08)
    base = take("impacts/floor_02", .175, 56, 840)
    shoe = take("steps/step_08", .125, 530, 3800)
    mix("range_target", (0, 1, board), (.009, .8, base), (.037, .25, shoe))
    mix("range_target_fall", (0, 1, base), (.022, .67, board), (.085, .5, shoe),
        (.142, .44, base), (.217, .2, board))


def flesh():
    # Short wet transients over a pitch-dropping chest thump.
    rng = np.random.default_rng(763)
    for i, name in enumerate(("flesh", "flesh_1", "flesh_2")):
        t = np.arange(round(.21 * RATE)) / RATE
        low = np.sin(2*np.pi*((59+i*5)*t + 1.9*(1-np.exp(-56*t)))) * np.exp(-24*t)
        wet = np.convolve(rng.normal(size=len(t)), np.hanning(12), mode="same")
        wet *= sum(np.exp(-((t-at)/.003)**2) for at in rng.uniform(.009, .062, 7))
        mix(name, (0, .85, take(f"hits/hit_0{i+1}", .17, 100, 3100, .73)),
            (.005, .73, low), (.002, .33, wet / abs(wet).max()),
            (.025, .48, take("impacts/floor_02", .19, 62, 650, .78)))
    mix("flesh_fall", (0, 1, take("impacts/floor_02", .27, 45, 600, .78)),
        (.062, .54, take("hits/hit_01", .19, 92, 1020, .65)),
        (.111, .28, take("steps/step_08", .24, 200, 1900, .64)))


def build():
    OUT.mkdir(exist_ok=True)
    targets()
    flesh()
    # A muted tread for rubber, a clean heel for tile, short hardware on steel.
    click = take("gun/dry_fire", .06, 800, 4900, .76)
    for i, index in enumerate((2, 3, 9, 10)):
        boot = f"steps/step_{index:02}"
        for mat, high in (("concrete", 3300), ("tile", 5600), ("steel", 4100), ("rubber", 870)):
            layers = [(0, 1, take(boot, .19, 65, high))]
            if mat == "steel":
                layers.append((.012, .22, click))
            if mat == "tile":
                layers.append((.023, .16, take(boot, .08, 1300, 6800)))
            mix(f"{mat}_{i}", *layers)
    for name, padded in (("office_chair", True), ("plastic_chair", False)):
        body = take("impacts/floor_02", .21, 60, 680 if padded else 1700)
        frame = take("hits/hit_01", .12, 180 if padded else 360, 3000)
        scrape = take("steps/step_08", .24, 470, 2400, .72)
        hit = [(0, .94 if padded else .58, body), (.015, .42 if padded else .9, frame)]
        if padded:
            hit.extend([(.068, .21, click), (.105, .13, click)])
        else:
            hit.append((.041, .21, scrape))
        mix(name, *hit)
        mix(name + "_fall", *hit, (.052, .38, scrape), (.118, .51, frame),
            (.213, .24, body), (.264, .11, click))


if __name__ == "__main__":
    build()
