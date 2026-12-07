#!/usr/bin/env python3
"""Okey taşı ses efektlerini üretir (assets/sfx/*.wav). Gereken: numpy, scipy.

Fiziksel model (çarpma sesi = temas darbesi * yüzeyin darbe tepkisi):

* Temas darbesi: Taş yüzeye çarptığı anda kısa bir kuvvet darbesi oluşur. Darbenin süresi (Tc)
  malzemelerin sertliğine bağlıdır. Taşla ahşap arasında ~0,3-0,5 ms, taşla taş arasında ~0,1 ms
  sürer. Darbe ne kadar kısaysa ses o kadar "tıkırtılı" (tiz) olur. Darbe yarım sinüs biçimindedir.
* Yüzey tepkisi: Okey taşı küçük ve kalın olduğu için kendi titreşimleri duyulabilir aralığın
  üstündedir. Asıl sesi, çarptığı ahşap (ıstaka ya da masa) verir. Ahşap levhanın titreşim
  frekansları sık ve düzensizdir; her biri 1/(pi*f*eta) sürede söner (eta = kayıp katsayısı,
  ahşapta ~0,02-0,05). Yani tiz bileşenler pes olanlardan çok daha hızlı söner. Bu, gerçek
  "tok/tak" rengini veren kısımdır. Saf sinüsler yerine onlarca rastgele mod kullanıldığı için
  ses elektronik değil, doğal duyulur.
* Taş yere oturmadan önce bir iki kez sekebilir: 8-25 ms sonra daha zayıf ve daha kısa vuruşlar.
* Çok kısa bir oda yankısı eklenir (masa başı hissi).

Her ses için birkaç varyasyon üretilir. Oyun her çalışta birini rastgele seçer, perdesini ve
sesini hafifçe değiştirir.

Kullanım: python3 tools/generate_sfx.py
"""
import os
import wave

import numpy as np
from scipy import signal

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sfx")


# ----------------------------------------------------------------------------- yapı taşları
def contact_pulse(tc, rng, hardness_noise=0.15):
    """Yarım sinüs kuvvet darbesi (süre tc saniye) + yüzey pürüzü için çok az gürültü."""
    n = max(3, int(round(tc * SR)))
    p = np.sin(np.pi * np.arange(n) / (n - 1))
    p += rng.standard_normal(n) * hardness_noise * p
    return p / p.sum()


def surface_ir(rng, dur, f_lo, f_hi, n_modes, eta, tilt=-3.0, low_modes=(), low_amp=1.0):
    """Ahşap levhanın darbe tepkisi: sık, rastgele modlar; frekansa bağlı sönüm."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    # levhada mod yoğunluğu frekansla yaklaşık sabittir -> düzgün dağılım (log biraz daha doğal)
    f = np.exp(rng.uniform(np.log(f_lo), np.log(f_hi), n_modes))
    a = rng.rayleigh(1.0, n_modes) * (f / 1000.0) ** (tilt / 6.02)  # oktav başına tilt dB
    tau = 1.0 / (np.pi * f * eta * rng.uniform(0.7, 1.4, n_modes))
    ph = rng.uniform(0, 2 * np.pi, n_modes)
    ir = (a[:, None] * np.sin(2 * np.pi * f[:, None] * t + ph[:, None]) * np.exp(-t / tau[:, None])).sum(0)
    # belirgin "tok" modları (levhanın en pes, en güçlü titreşimleri)
    for lf in low_modes:
        lf *= rng.uniform(0.94, 1.06)
        lt = 1.0 / (np.pi * lf * eta * 0.8)
        ir += low_amp * np.sin(2 * np.pi * lf * t + rng.uniform(0, 6.28)) * np.exp(-t / lt)
    return ir / (np.abs(ir).max() + 1e-12)


def impact(rng, ir, tc, gain=1.0, click=0.25):
    """Tek vuruş: darbe * yüzey tepkisi + çok kısa doğrudan 'tık' (taşın kenarı)."""
    pulse = contact_pulse(tc, rng)
    body = signal.fftconvolve(ir, pulse)[: len(ir)]
    body /= np.abs(body).max() + 1e-12
    n = len(ir)
    t = np.arange(n) / SR
    tick = rng.standard_normal(n) * np.exp(-t / (tc * 0.8))
    b, a = signal.butter(2, [2500 / (SR / 2), 9000 / (SR / 2)], "band")
    tick = signal.lfilter(b, a, tick)
    tick /= np.abs(tick).max() + 1e-12
    return (body + tick * click) * gain


def room(x, rng, length=0.08, level=0.05, predelay=0.005):
    n = int(SR * length)
    t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-t / (length / 5.0))
    b, a = signal.butter(2, 3000 / (SR / 2))
    ir = signal.lfilter(b, a, ir)
    ir[: int(SR * predelay)] = 0
    ir *= level / (np.abs(ir).max() + 1e-12)
    return x + signal.fftconvolve(x, ir)[: len(x)]


def finish(x, peak):
    # telefon hoparlörü 200 Hz altını zaten veremez; çamurlaşmasın diye kes
    b, a = signal.butter(2, 120 / (SR / 2), "high")
    x = signal.lfilter(b, a, x)
    b, a = signal.butter(2, 12000 / (SR / 2))
    x = signal.lfilter(b, a, x)
    nf = int(SR * 0.008)
    x[-nf:] *= np.linspace(1, 0, nf)
    m = np.abs(x).max()
    return x * (peak / m) if m > 0 else x


def add(buf, sig, start_s, gain=1.0):
    s = int(start_s * SR)
    e = min(len(buf), s + len(sig))
    if s < len(buf):
        buf[s:e] += sig[: e - s] * gain


# ----------------------------------------------------------------------------- ses türleri
def table_ir(rng, dur):
    """Masa: kalın ahşap tabla, keçe kaplı değil; dolgun, orta-pes 'tak'."""
    return surface_ir(rng, dur, 300, 7000, 90, eta=0.03, tilt=4.0, low_modes=(340, 560, 830), low_amp=0.22)


def rack_ir(rng, dur):
    """Istaka: ince, küçük ahşap levha; daha tiz ve kuru 'tık'."""
    return surface_ir(rng, dur, 600, 9000, 70, eta=0.04, tilt=5.0, low_modes=(780, 1250), low_amp=0.18)


def discard(rng):
    dur = 0.24
    buf = np.zeros(int(SR * dur))
    ir = table_ir(rng, dur)
    add(buf, impact(rng, ir, tc=rng.uniform(0.00022, 0.0003), click=0.55), 0.0)
    # sekme(ler)
    t1 = rng.uniform(0.010, 0.020)
    add(buf, impact(rng, table_ir(rng, dur), tc=0.00028, click=0.3), t1, rng.uniform(0.18, 0.3))
    if rng.random() < 0.6:
        add(buf, impact(rng, table_ir(rng, dur), tc=0.00025, click=0.25), t1 + rng.uniform(0.008, 0.014),
            rng.uniform(0.06, 0.12))
    return finish(room(buf, rng), 0.92)


def place(rng):
    dur = 0.16
    buf = np.zeros(int(SR * dur))
    add(buf, impact(rng, rack_ir(rng, dur), tc=rng.uniform(0.00016, 0.00024), click=0.6), 0.0)
    if rng.random() < 0.7:  # komşu taşa hafifçe değme ("tık-tık")
        add(buf, impact(rng, rack_ir(rng, dur), tc=0.00012, click=0.6), rng.uniform(0.007, 0.015),
            rng.uniform(0.12, 0.22))
    return finish(room(buf, rng, level=0.035), 0.72)


def draw(rng):
    """Taş çekme: taşın çuha üstünde kayması (fırça gibi yumuşak hışırtı) + ıstakaya oturma."""
    slide = rng.uniform(0.06, 0.09)
    dur = slide + 0.16
    n = int(SR * dur)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    b, a = signal.butter(2, [700 / (SR / 2), 3800 / (SR / 2)], "band")
    hiss = signal.lfilter(b, a, noise)
    env = np.clip(t / (slide * 0.4), 0, 1) * np.clip((slide - t) / (slide * 0.6), 0, 1)
    env *= 1 + 0.35 * np.sin(2 * np.pi * rng.uniform(25, 40) * t)  # kumaş dokusundan gelen titreme
    buf = hiss / (np.abs(hiss).max() + 1e-12) * env * 0.16
    add(buf, place(rng), slide * 0.9, 0.95)
    return finish(buf, 0.75)


def shuffle(rng):
    """El başı dağıtım: taşlar art arda ıstakaya diziliyor."""
    dur = 0.8
    buf = np.zeros(int(SR * dur))
    pos = 0.0
    for _ in range(10):
        add(buf, place(rng), pos, rng.uniform(0.35, 0.8))
        pos += rng.uniform(0.04, 0.07)
    return finish(room(buf, rng, level=0.04), 0.7)


def ui_click(rng):
    """Düğme: kısa, yumuşak 'tok' (taş sesiyle karışmasın)."""
    dur = 0.06
    ir = surface_ir(rng, dur, 500, 4000, 30, eta=0.07, tilt=2.0, low_modes=(700,), low_amp=0.4)
    return finish(impact(rng, ir, tc=0.0006, click=0.15), 0.5)


def whoosh(rng):
    """El sonu sinematiği: hızlı 'vuuş' geçişi."""
    dur = 0.55
    n = int(SR * dur)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    out = np.zeros(n)
    # zamanla yükselen bant geçiren süpürme
    seg = 256
    for i in range(0, n, seg):
        fc = 300 + 2600 * (i / n) ** 1.5
        b, a = signal.butter(2, [fc * 0.6 / (SR / 2), min(0.99, fc * 1.6 / (SR / 2))], "band")
        out[i:i + seg] = signal.lfilter(b, a, noise[max(0, i - 512):i + seg])[-len(out[i:i + seg]):]
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 2
    return finish(out * env, 0.55)


def slam(rng):
    """Bitiren taşın masaya vurulması: güçlü, dolgun 'TAK!' + kısa titreşim."""
    dur = 0.45
    buf = np.zeros(int(SR * dur))
    ir = surface_ir(rng, dur, 200, 6000, 110, eta=0.025, tilt=2.0, low_modes=(240, 380, 600), low_amp=0.35)
    add(buf, impact(rng, ir, tc=0.00035, click=0.5), 0.0)
    add(buf, impact(rng, table_ir(rng, dur), tc=0.0003, click=0.3), 0.016, 0.25)
    return finish(room(buf, rng, length=0.25, level=0.12), 0.95)


def sparkle(rng):
    """Kazanma pırıltısı: rastgele zamanlanmış yüksek, çan gibi tınılar (şıngırtı)."""
    dur = 1.2
    n = int(SR * dur)
    t = np.arange(n) / SR
    buf = np.zeros(n)
    notes = [1568.0, 1760.0, 2093.0, 2349.0, 2637.0, 3136.0]  # pentatonik
    pos = 0.0
    while pos < 0.8:
        f = notes[rng.integers(len(notes))] * rng.uniform(0.995, 1.005)
        s = int(pos * SR)
        tt = t[: n - s]
        tone = (np.sin(2 * np.pi * f * tt) + 0.4 * np.sin(2 * np.pi * f * 2.76 * tt) * np.exp(-tt / 0.05)) \
            * np.exp(-tt / rng.uniform(0.12, 0.25))
        buf[s:] += tone * rng.uniform(0.25, 0.6)
        pos += rng.uniform(0.04, 0.09)
    return finish(room(buf, rng, length=0.35, level=0.18), 0.45)


def coins(rng):
    """Çip/jeton yağmuru: hızlı metalik şıkırtılar."""
    dur = 0.9
    n = int(SR * dur)
    buf = np.zeros(n)
    pos = 0.0
    while pos < 0.7:
        ir = surface_ir(rng, 0.12, 3000, 12000, 25, eta=0.004, tilt=0.0)
        add(buf, impact(rng, ir, tc=0.00008, click=0.3), pos, rng.uniform(0.3, 0.8))
        pos += rng.uniform(0.025, 0.06)
    return finish(room(buf, rng, level=0.06), 0.5)


def save(name, x):
    os.makedirs(OUT, exist_ok=True)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def main():
    for kind, fn, count in [("discard", discard, 5), ("place", place, 5), ("draw", draw, 3),
                            ("click", ui_click, 2), ("shuffle", shuffle, 1), ("whoosh", whoosh, 1),
                            ("slam", slam, 1), ("sparkle", sparkle, 1), ("coins", coins, 1)]:
        for i in range(count):
            rng = np.random.default_rng(7919 * len(kind) + i * 31 + 11)
            save("%s_%d" % (kind, i + 1), fn(rng))
    print("ok ->", OUT)


if __name__ == "__main__":
    main()
