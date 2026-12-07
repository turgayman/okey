#!/usr/bin/env python3
"""Gerçek (CC0) kayıtlardan oyun seslerini üretir.

Kaynak: "SFX Kit by Wyzowl" (CC0 1.0), npm paketi @fastmotion/sfx içinde FLAC olarak gelir.
    mkdir -p /tmp/sfx && curl -sL https://registry.npmjs.org/@fastmotion/sfx/-/sfx-0.5.0.tgz | tar -xz -C /tmp/sfx
    python3 tools/import_sfx.py /tmp/sfx/package/sounds

Her ses birkaç kaydın katmanlanması, hafif perde kaydırma ve normalize ile hazırlanır;
taş atma/koyma için birden çok çeşitleme üretilir (oyun her çalışta rastgele birini seçer).
Gereken paketler: numpy, scipy, soundfile.
"""
import os
import sys

import numpy as np
import soundfile as sf
from scipy.io import wavfile
from scipy.signal import butter, resample_poly, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sfx")
SRC = ""


def load(rel: str) -> np.ndarray:
    x, sr = sf.read(os.path.join(SRC, rel), dtype="float64")
    if x.ndim > 1:
        x = x.mean(axis=1)
    if sr != SR:
        x = resample_poly(x, SR, sr)
    return x


def pitch(x: np.ndarray, factor: float) -> np.ndarray:
    """factor>1 tizleştirir (kayıt hızlanır)."""
    if abs(factor - 1.0) < 1e-3:
        return x
    up = 1000
    down = int(round(1000 * factor))
    return resample_poly(x, up, down)


def trim(x: np.ndarray, thresh: float = 0.02) -> np.ndarray:
    """Baştaki sessizliği at (ilk tepe noktasının 2 ms öncesine kadar)."""
    a = np.abs(x)
    idx = np.where(a > a.max() * thresh)[0]
    start = max(0, idx[0] - int(0.002 * SR)) if len(idx) else 0
    return x[start:]


def fade_out(x: np.ndarray, ms: float = 15.0) -> np.ndarray:
    n = min(len(x), int(ms / 1000 * SR))
    if n > 0:
        x = x.copy()
        x[-n:] *= np.linspace(1.0, 0.0, n) ** 2
    return x


def mix(length_s: float, layers) -> np.ndarray:
    """layers: (signal, t_offset_s, gain_db)"""
    out = np.zeros(int(length_s * SR))
    for sig, t, db in layers:
        i = int(t * SR)
        if i >= len(out):
            continue
        n = min(len(sig), len(out) - i)
        out[i:i + n] += sig[:n] * (10 ** (db / 20))
    return out


def hp(x: np.ndarray, hz: float) -> np.ndarray:
    return sosfilt(butter(2, hz, "highpass", fs=SR, output="sos"), x)


def lp(x: np.ndarray, hz: float) -> np.ndarray:
    return sosfilt(butter(2, hz, "lowpass", fs=SR, output="sos"), x)


def save(name: str, x: np.ndarray, peak_db: float = -3.0) -> None:
    # sondaki sessizliği kırp
    a = np.abs(x)
    idx = np.where(a > a.max() * 0.003)[0]
    if len(idx):
        x = x[: min(len(x), idx[-1] + int(0.01 * SR))]
    x = fade_out(x, 12)
    x = x / (np.abs(x).max() + 1e-9) * (10 ** (peak_db / 20))
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))
    print("  %-14s %.3fs" % (name, len(x) / SR))


def main() -> None:
    global SRC
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    SRC = sys.argv[1]
    os.makedirs(OUT, exist_ok=True)
    rng = np.random.default_rng(7)

    hard = trim(load("impacts/impact-light-hard.flac"))     # küçük sert nesne taşa düşer: tok "çat"
    firm = trim(load("impacts/impact-light-firm.flac"))     # masaya hafif tahta vuruş: gövde
    ptap = trim(load("foley/foley-plastic-touch.flac"))     # plastiğe oyuk vuruş
    card = trim(load("foley/foley-card-touch.flac"))        # kısa kuru "tak"
    pslide = trim(load("foley/foley-plastic-slide.flac"))   # plastik kayma
    wslide = trim(load("foley/foley-wood-slide.flac"))      # tahta üstünde sürtünme

    # --- Taş atma: masaya düşen melamin taş. Sert vuruş + tahta gövde + plastik tını,
    #     bazı çeşitlerde ufak bir sekme.
    print("discard")
    variants = [
        # (perde, gövde dB, plastik dB, sekme)
        (1.00, -5.0, -9.0, None),
        (0.95, -4.0, -10.0, (0.055, -17.0)),
        (1.05, -6.0, -8.0, None),
        (0.98, -5.0, -11.0, (0.045, -19.0)),
        (1.08, -7.0, -9.0, (0.065, -20.0)),
    ]
    for i, (pf, body_db, pl_db, bounce) in enumerate(variants, 1):
        layers = [
            (pitch(hard, pf), 0.0, 0.0),
            (pitch(firm, pf * 1.02), 0.0015, body_db),
            (pitch(ptap, pf * 1.1), 0.0008, pl_db),
        ]
        if bounce:
            t, db = bounce
            layers.append((pitch(hard, pf * 1.15), t, db))
            layers.append((pitch(ptap, pf * 1.2), t + 0.001, db - 4))
        save("discard_%d" % i, hp(mix(0.32, layers), 90))

    # --- Istakaya koyma: taş taşa/ıstakaya değer; daha hafif, kuru, plastik.
    print("place")
    for i, pf in enumerate([1.00, 0.94, 1.06, 0.97, 1.10], 1):
        layers = [
            (pitch(ptap, pf), 0.0, 0.0),
            (pitch(card, pf * 0.9), 0.0005, -6.0),
            (pitch(hard, pf * 1.25), 0.001, -14.0),
        ]
        if i in (2, 4):  # yandaki taşa hafif değme
            layers.append((pitch(ptap, pf * 1.3), 0.03 + 0.01 * i, -18.0))
        save("place_%d" % i, hp(mix(0.2, layers), 150))

    # --- Taş çekme: kısa plastik kayma, ardından elde yerine oturma.
    print("draw")
    for i, pf in enumerate([1.0, 0.95, 1.07], 1):
        sl = fade_out(pitch(pslide, pf)[: int(0.16 * SR)], 40)
        layers = [
            (sl, 0.0, -7.0),
            (pitch(ptap, pf * 1.05), 0.14, 0.0),
            (pitch(card, pf), 0.1405, -8.0),
        ]
        save("draw_%d" % i, hp(mix(0.34, layers), 150), -4.0)

    # --- Düğme tıklaması
    print("click")
    save("click_1", trim(load("interface/click-button-medium.flac")), -6.0)
    save("click_2", trim(load("interface/click-tap-firm.flac")), -6.0)

    # --- Karma: masada taşların karıştırılması (sürtünme + düzensiz taş tıkırtıları)
    print("shuffle")
    dur = 1.15
    layers = [(fade_out(np.tile(wslide, 3)[: int(dur * SR)], 200), 0.0, -9.0)]
    t = 0.02
    while t < dur - 0.12:
        src = hard if rng.random() < 0.55 else ptap
        layers.append((pitch(src, rng.uniform(0.9, 1.25)), t, rng.uniform(-20.0, -7.0)))
        t += rng.uniform(0.012, 0.05)
    save("shuffle_1", hp(mix(dur, layers), 120), -4.0)

    # --- Sinematik sesleri
    print("cinematic")
    save("whoosh_1", trim(load("whooshes/whoosh-medium-medium.flac")), -5.0)
    slam = mix(0.6, [
        (trim(load("impacts/impact-medium-hard.flac")), 0.0, 0.0),
        (pitch(hard, 0.9), 0.0, -3.0),
        (trim(load("impacts/impact-medium-firm.flac")), 0.002, -5.0),
    ])
    save("slam_1", slam, -2.0)
    sparkle = mix(1.4, [
        (trim(load("celebration/celebration-popper.flac")), 0.0, -2.0),
        (trim(load("shimmers/shimmer-medium-sparkle.flac")), 0.08, -4.0),
    ])
    save("sparkle_1", sparkle, -4.0)
    save("coins_1", trim(load("money/money-coins-pour.flac")), -4.0)

    # --- Ceza: "womp womp" + kahkahalar
    print("penalty")
    womp = mix(1.6, [
        (trim(load("notifications/notification-failure-wobble.flac")), 0.0, 0.0),
        (trim(load("notifications/notification-failure-deflate.flac")), 0.35, -4.0),
    ])
    save("womp_1", womp, -3.0)
    make_laughs()


# ------------------------------------------------------------------ Kahkaha (formant sentezi)
def _resonator(x: np.ndarray, f: float, bw: float) -> np.ndarray:
    """İkinci dereceden formant rezonatörü (Klatt)."""
    from scipy.signal import lfilter
    T = 1.0 / SR
    c = -np.exp(-2 * np.pi * bw * T)
    b = 2 * np.exp(-np.pi * bw * T) * np.cos(2 * np.pi * f * T)
    a = 1 - b - c
    return lfilter([a], [1, -b, -c], x)


def _vocal_tract(src: np.ndarray, formants) -> np.ndarray:
    y = src
    for f, bw in formants:
        y = _resonator(y, f, bw)
    return y


def laugh(rng, f0: float, n_syll: int, syl: float, gap: float, formants, breath: float = 0.12) -> np.ndarray:
    """'Ha-ha-ha' kahkahası: her hecede nefesli 'h' girişi + perdesi düşen 'a' sesi."""
    out = []
    for k in range(n_syll):
        d = syl * rng.uniform(0.85, 1.15)
        n = int(d * SR)
        t = np.arange(n) / SR
        # hece içinde perde: hafif yükselip düşer; kahkaha boyunca genel düşüş
        base = f0 * (1.0 - 0.05 * k) * rng.uniform(0.96, 1.04)
        contour = base * (1.12 - 0.30 * (t / d) + 0.06 * np.sin(np.pi * t / d))
        contour *= 1 + 0.012 * rng.standard_normal(n).cumsum() / np.sqrt(np.arange(1, n + 1))
        phase = 2 * np.pi * np.cumsum(contour) / SR
        # gırtlak darbesi yaklaşık: harmonikleri azalan testere
        src = np.zeros(n)
        for h in range(1, 40):
            if base * h > 5000:
                break
            src += np.sin(h * phase) / (h ** 1.2)
        # nefes (aspirasyon)
        noise = rng.standard_normal(n)
        h_len = int(0.045 * SR)
        voice_env = np.clip((np.arange(n) - h_len * 0.6) / (0.02 * SR), 0, 1)
        voice_env *= np.clip((n - np.arange(n)) / (0.06 * SR), 0, 1) ** 1.5
        h_env = np.exp(-np.arange(n) / (0.03 * SR)) * np.clip(np.arange(n) / (0.006 * SR), 0, 1)
        exc = src * voice_env * 0.9 + noise * (h_env * 0.55 + breath * voice_env)
        y = _vocal_tract(exc, formants)
        y *= (1.0 - 0.09 * k)
        out.append(y)
        out.append(np.zeros(int(gap * rng.uniform(0.7, 1.3) * SR)))
    y = np.concatenate(out)
    y = hp(y, 90)
    # küçük oda yankısı
    ir_n = int(0.18 * SR)
    ir = rng.standard_normal(ir_n) * np.exp(-np.arange(ir_n) / (0.04 * SR)) * 0.025
    ir[0] = 1.0
    from scipy.signal import fftconvolve
    return fftconvolve(y, ir)[: len(y) + ir_n]


def make_laughs() -> None:
    rng = np.random.default_rng(11)
    A_MALE = [(750, 90), (1150, 110), (2500, 170), (3400, 250)]
    A_HIGH = [(900, 110), (1400, 130), (2800, 190), (3800, 280)]
    print("laugh")
    save("laugh_1", laugh(rng, 135, 6, 0.17, 0.06, A_MALE), -3.0)        # kalın, gür kahkaha
    save("laugh_2", laugh(rng, 230, 7, 0.13, 0.045, A_HIGH, 0.16), -3.0)  # ince kahkaha
    save("laugh_3", laugh(rng, 300, 9, 0.085, 0.035, A_HIGH, 0.2), -4.0)  # kıkırdama


if __name__ == "__main__":
    main()
