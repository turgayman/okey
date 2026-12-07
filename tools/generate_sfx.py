#!/usr/bin/env python3
"""Okey taşı ses efektlerini üretir (assets/sfx/*.wav).

Gerçek bir okey taşı (sert melamin/plastik blok) ahşaba çarptığında duyulan ses üç parçadan oluşur:
  1. Temas anı: çok kısa, keskin bir "tık" (geniş bantlı gürültü, ~1 ms)
  2. Taşın kendi titreşimi: 2-8 kHz arası, çabuk sönen birkaç rezonans ("tak" rengini veren kısım)
  3. Ahşabın (masa/ıstaka) gövde rezonansı: 120-900 Hz arası, biraz daha uzun sönen "tok" ses
Taş genelde yere oturmadan önce bir kez daha hafifçe sekiyor (10-25 ms sonra ikinci, daha zayıf vuruş).
Her ses için birkaç varyasyon üretilir; oyunda rastgele seçilip perdesi hafifçe değiştirilir, böylece
aynı ses tekrar tekrar çalınıyormuş gibi (makine sesi) duyulmaz.

Kullanım: python3 tools/generate_sfx.py
"""
import os
import wave

import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sfx")


def one_pole_lp(x, cutoff):
    a = np.exp(-2.0 * np.pi * cutoff / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def one_pole_hp(x, cutoff):
    return x - one_pole_lp(x, cutoff)


def modes(t, freqs, amps, decays, rng, detune=0.04, split=3, spread=0.035):
    """Sönümlü rezonanslar. Her mod birkaç yakın frekansa bölünür (gerçek cisimlerde modlar tam tek
    frekans değildir); bu, sesin 'saf ton / elektronik' duyulmasını engeller."""
    out = np.zeros_like(t)
    for f, a, d in zip(freqs, amps, decays):
        f = f * (1 + rng.uniform(-detune, detune))
        for _ in range(split):
            fk = f * (1 + rng.uniform(-spread, spread))
            ph = rng.uniform(0, 2 * np.pi)
            dk = d * rng.uniform(0.7, 1.2)
            out += (a / split) * np.sin(2 * np.pi * fk * t + ph) * np.exp(-t / dk)
    return out


def impact(n, rng, tile_f, tile_a, tile_d, body_f, body_a, body_d, click_amt=0.8, click_tau=0.0007,
           tile_gain=1.0, wood_gain=0.6):
    t = np.arange(n) / SR
    # 1) temas: yüksek geçiren filtreli gürültü patlaması
    noise = rng.standard_normal(n)
    click = one_pole_hp(noise, 1800) * np.exp(-t / click_tau) * click_amt
    # 2) taş rezonansları
    tile = modes(t, tile_f, tile_a, tile_d, rng)
    # 3) ahşap gövde
    body = modes(t, body_f, body_a, body_d, rng, detune=0.06)
    # gövdeye biraz da filtrelenmiş gürültü (ahşabın "doku" sesi)
    wood_noise = one_pole_hp(one_pole_lp(noise, 1400), 250) * np.exp(-t / (body_d[0] * 0.5)) * wood_gain
    att = np.minimum(1.0, t / 0.0003)  # tıklama yapmaması için çok kısa yükselme
    return (click + tile * tile_gain + body + wood_noise) * att


def room(x, rng, length=0.07, level=0.06):
    """Çok kısa oda yankısı: masa başında oynuyormuş hissi."""
    n = int(SR * length)
    t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-t / (length / 5))
    ir = one_pole_lp(ir, 3500)
    ir[: int(SR * 0.004)] = 0  # ilk yansıma ~4 ms sonra
    ir *= level / (np.abs(ir).max() + 1e-9)
    wet = np.convolve(x, ir)[: len(x)]
    return x + wet


def finish(x, peak=0.89, fade=0.01):
    x = one_pole_lp(x, 11000)
    nf = int(SR * fade)
    x[-nf:] *= np.linspace(1, 0, nf)
    m = np.abs(x).max()
    return x * (peak / m) if m > 0 else x


def place_at(buf, sig, start):
    end = min(len(buf), start + len(sig))
    buf[start:end] += sig[: end - start]


def discard(rng):
    """Taşı masaya atma: dolgun 'TAK' + küçük sekme."""
    n = int(SR * 0.26)
    hit = lambda scale: impact(
        n, rng,
        tile_f=[1650, 2450, 3300, 4400, 5900], tile_a=[0.8, 1.0, 0.8, 0.6, 0.4],
        tile_d=[0.010, 0.008, 0.006, 0.0045, 0.0035],
        body_f=[260, 430, 650, 900], body_a=[0.22, 0.3, 0.32, 0.25], body_d=[0.03, 0.022, 0.016, 0.012],
        click_amt=1.6, tile_gain=1.0, wood_gain=0.9,
    ) * scale
    buf = np.zeros(n)
    place_at(buf, hit(1.0), 0)
    place_at(buf, hit(rng.uniform(0.12, 0.22)), int(SR * rng.uniform(0.014, 0.024)))
    return finish(room(buf, rng), 0.9)


def place(rng):
    """Istakada taş yerleştirme: daha hafif, daha tiz 'tık' (ıstaka ahşabı daha ince)."""
    n = int(SR * 0.16)
    hit = lambda scale: impact(
        n, rng,
        tile_f=[2100, 3000, 4100, 5500], tile_a=[0.8, 1.0, 0.7, 0.45], tile_d=[0.007, 0.0055, 0.0042, 0.0032],
        body_f=[650, 980, 1400], body_a=[0.3, 0.3, 0.22], body_d=[0.014, 0.011, 0.008],
        click_amt=1.4, click_tau=0.0005, tile_gain=0.9, wood_gain=0.6,
    ) * scale
    buf = np.zeros(n)
    place_at(buf, hit(1.0), 0)
    if rng.random() < 0.6:
        place_at(buf, hit(rng.uniform(0.08, 0.16)), int(SR * rng.uniform(0.009, 0.016)))
    return finish(room(buf, rng, level=0.04), 0.7)


def draw(rng):
    """Taş çekme: taşın keçe/ahşap üstünde kısa kayması + ıstakaya oturma tıkı."""
    slide_len = rng.uniform(0.07, 0.10)
    n = int(SR * (slide_len + 0.16))
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    band = one_pole_lp(one_pole_hp(noise, 1200), 4500)
    env = np.clip(t / slide_len, 0, 1) ** 0.6 * np.clip((slide_len - t) / (slide_len * 0.35), 0, 1)
    slide = band * env * 0.22
    buf = slide.copy()
    click = place(rng)
    place_at(buf, click * 0.95, int(SR * slide_len * 0.92))
    return finish(room(buf, rng, level=0.04), 0.75)


def ui_click(rng):
    """Düğme sesi: yumuşak, kısa 'pop' (taş sesiyle karışmasın)."""
    n = int(SR * 0.07)
    t = np.arange(n) / SR
    f0 = 900 * rng.uniform(0.97, 1.03)
    f = f0 * (1 + 0.6 * np.exp(-t / 0.006))  # hafif aşağı kayan perde
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-t / 0.012)
    click = one_pole_hp(rng.standard_normal(n), 3000) * np.exp(-t / 0.0006) * 0.25
    att = np.minimum(1.0, t / 0.0008)
    return finish((body + click) * att, 0.5)


def shuffle(rng):
    """El başında dağıtım: art arda birkaç hafif taş sesi."""
    n = int(SR * 0.75)
    buf = np.zeros(n)
    pos = 0.0
    for _ in range(9):
        s = place(rng) * rng.uniform(0.35, 0.75)
        place_at(buf, s, int(SR * pos))
        pos += rng.uniform(0.045, 0.075)
    return finish(room(buf, rng, level=0.05), 0.7)


def save(name, x):
    os.makedirs(OUT, exist_ok=True)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def main():
    for kind, fn, count in [("discard", discard, 4), ("place", place, 4), ("draw", draw, 3),
                            ("click", ui_click, 2), ("shuffle", shuffle, 1)]:
        for i in range(count):
            rng = np.random.default_rng(1000 * len(kind) + i * 17 + 3)
            save("%s_%d" % (kind, i + 1), fn(rng))
    print("ok ->", OUT)


if __name__ == "__main__":
    main()
