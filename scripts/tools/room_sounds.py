"""Rebuild the original periodic ambience and short contact layers with NumPy."""
from pathlib import Path
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[2] / "assets/sfx/surfaces"
RATE = 24000
rng = np.random.default_rng(457)
tau = 2 * np.pi


def save(name, y, peak):
    y = (y - y.mean()) * peak / np.max(np.abs(y))
    with wave.open(str(OUT / (name + ".wav")), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        file.writeframes(np.rint(y * 32767).astype("<i2").tobytes())


def band(t, center, width):
    freq = np.fft.rfftfreq(len(t), 1 / RATE)
    spectrum = np.fft.rfft(rng.standard_normal(len(t)))
    y = np.fft.irfft(spectrum * np.exp(-0.5 * ((freq - center) / width)**2))
    return y / y.std()


def build():
    OUT.mkdir(exist_ok=True)
    # All oscillators and modulation complete whole cycles in eight seconds.
    t = np.arange(8 * RATE) / RATE
    def tone(hz):
        return np.sin(tau * hz * t)
    for name, fundamental, air, hiss in [
        ("vent", 83, 295, 990), ("motor", 49, 135, 655),
        ("server", 182, 540, 2650), ("fluid", 65, 225, 1480)
    ]:
        bed = band(t, air, air * .45) * (.54 + .08 * tone(.25))
        bed += band(t, hiss, hiss * .31) * (.17 + .045 * tone(.375))
        bed += (.48 * tone(fundamental) + .21 * tone(fundamental * 2 + .25)
                + .12 * tone(fundamental * 3)) * (1 + .11 * tone(.625))
        if name == "motor":
            bed += .5 * tone(98) + .37 * band(t, 480, 190) * (.5 + .5 * tone(8))
        if name == "fluid":
            for _ in range(90):
                dt = (t - rng.uniform(0, 8)) % 8
                f = rng.uniform(280, 1190)
                bed += .7 * np.exp(-dt * 36) * np.sin(tau * f * dt * (1 + dt * 1.8))
        save(name, bed, .63)

    # Modal ringing and a brief textured strike, layered under existing footsteps.
    t = np.arange(RATE // 2) / RATE
    for name, partials, decay, noise in [
        ("steel", (264, 593, 983, 1791, 3072), .109, 2600),
        ("tile", (855, 1614, 2788, 4273), .032, 3750),
        ("concrete", (162, 312, 511), .035, 1430),
        ("rubber", (100, 146, 216), .055, 325),
        ("wood", (148, 281, 455, 823), .076, 1100),
        ("plastic", (391, 607, 1031), .049, 2040),
        ("cardboard", (96, 182), .029, 680),
        ("weight", (65, 89, 143), .097, 185)
    ]:
        strike = band(t, noise, noise * .52) * np.exp(-t / (.028 if name == "cardboard" else .009))
        for i, f in enumerate(partials):
            strike += np.sin(tau * t * f) * np.exp(-t * (1 + .23 * i) / decay) / (1 + .4 * i)
        save(name, strike * (1 - np.exp(-t * 4200)) * np.minimum(1, (.5 - t) * 55), .82)


if __name__ == "__main__":
    build()
