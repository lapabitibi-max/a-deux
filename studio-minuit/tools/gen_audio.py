#!/usr/bin/env python3
"""Génère les sons et musiques originaux de STUDIO MINUIT par synthèse.

Aucun échantillon externe : toutes les ondes sont calculées ici (numpy),
ce qui rend les ressources audio libres de droits pour la commercialisation.

Usage : python3 tools/gen_audio.py   (depuis le dossier studio-minuit)
Sorties : assets/audio/sfx/*.wav  et  assets/audio/music/*.ogg
"""
import os
import numpy as np
import soundfile as sf

SR = 44100
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(1234)


def t_axis(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, d=0.1, s=0.0, r=0.05, total=None):
    """Enveloppe ADSR simple (en secondes)."""
    total = total or n / SR
    t = np.arange(n) / SR
    e = np.ones(n)
    e = np.where(t < a, t / max(a, 1e-6), e)
    dec = (t >= a) & (t < a + d)
    e = np.where(dec, 1 - (1 - s) * (t - a) / max(d, 1e-6), e)
    e = np.where(t >= a + d, s, e)
    if s == 0:
        e = np.where(t >= a + d, 0, e)
    rel = t > total - r
    e = np.where(rel, e * np.clip((total - t) / max(r, 1e-6), 0, 1), e)
    return e


def tone(freq, d, kind="sine", harm=(1.0,), vib=0.0):
    t = t_axis(d)
    f = freq * (1 + vib * np.sin(2 * np.pi * 5 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros_like(t)
    for i, h in enumerate(harm):
        out += h * np.sin(ph * (i + 1))
    if kind == "tri":
        out = 2 / np.pi * np.arcsin(np.sin(ph))
    return out


def lowpass(x, cutoff):
    # filtre passe-bas à un pôle
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def reverb(x, mix=0.25, delays=(0.031, 0.047, 0.071, 0.097), fb=0.45):
    y = np.copy(x)
    for d in delays:
        k = int(d * SR)
        buf = np.zeros(len(x) + k * 6)
        buf[: len(x)] += x
        for rep in range(1, 6):
            buf[k * rep : k * rep + len(x)] += x * (fb ** rep)
        y = y + mix * buf[: len(x)] / len(delays)
    return y


def norm(x, peak=0.8):
    m = np.max(np.abs(x)) or 1
    return x / m * peak


def save_wav(name, x, peak=0.8):
    x = norm(x, peak)
    # fondu de sortie pour éviter les clics
    f = min(len(x), int(0.01 * SR))
    x[-f:] *= np.linspace(1, 0, f)
    sf.write(os.path.join(ROOT, "sfx", name + ".wav"), x.astype(np.float32), SR, subtype="PCM_16")


def pad(x, d):
    n = int(SR * d)
    out = np.zeros(max(n, len(x)))
    out[: len(x)] = x
    return out


def mix_at(base, x, start):
    i = int(start * SR)
    end = min(len(base), i + len(x))
    base[i:end] += x[: end - i]
    return base


# ---------------------------------------------------------------- effets UI
def sfx():
    # tap : petite bulle douce
    d = 0.09
    t = t_axis(d)
    f = 900 * np.exp(-t * 18) + 380
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), 0.002, 0.08)
    save_wav("tap", x, 0.55)

    # select : deux notes rondes
    x = np.zeros(int(SR * 0.22))
    for i, fr in enumerate((659.25, 987.77)):
        n = tone(fr, 0.14, harm=(1, 0.3, 0.1)) * env(int(SR * 0.14), 0.003, 0.13)
        mix_at(x, n, i * 0.06)
    save_wav("select", reverb(x, 0.2), 0.6)

    # back : note descendante
    d = 0.14
    t = t_axis(d)
    f = 620 - 260 * t / d
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), 0.003, 0.13)
    save_wav("back", x, 0.5)

    # whoosh : bruit filtré en balayage
    d = 0.42
    n = rng.standard_normal(int(SR * d))
    e = np.sin(np.pi * np.linspace(0, 1, len(n))) ** 2
    x = lowpass(n, 1800) * e
    save_wav("whoosh", x, 0.45)

    # coin : ding-ding brillant
    x = np.zeros(int(SR * 0.45))
    for i, fr in enumerate((1318.5, 1975.5)):
        n = tone(fr, 0.32, harm=(1, 0.5, 0.25, 0.1)) * env(int(SR * 0.32), 0.002, 0.3)
        mix_at(x, n, i * 0.07)
    save_wav("coin", reverb(x, 0.25), 0.55)

    # chime : arpège doux (validation)
    x = np.zeros(int(SR * 1.0))
    for i, fr in enumerate((523.25, 659.25, 783.99, 1046.5)):
        n = tone(fr, 0.6, harm=(1, 0.35, 0.12)) * env(int(SR * 0.6), 0.004, 0.55)
        mix_at(x, n, i * 0.08)
    save_wav("chime", reverb(x, 0.35), 0.6)

    # levelup : fanfare synthétique
    x = np.zeros(int(SR * 1.6))
    notes = (392.0, 523.25, 659.25, 783.99, 1046.5)
    for i, fr in enumerate(notes):
        n = tone(fr, 0.5, harm=(1, 0.6, 0.3, 0.15)) * env(int(SR * 0.5), 0.004, 0.45)
        mix_at(x, n, i * 0.09)
    chord = sum(tone(f, 0.9, harm=(1, 0.4, 0.2)) for f in (523.25, 659.25, 783.99)) * env(int(SR * 0.9), 0.01, 0.85)
    mix_at(x, chord, 0.5)
    save_wav("levelup", reverb(x, 0.4), 0.7)

    # error : boop grave et doux
    d = 0.25
    x = tone(220, d, harm=(1, 0.2)) * env(int(SR * d), 0.005, 0.2)
    x += tone(196, d, harm=(1, 0.2)) * env(int(SR * d), 0.005, 0.2) * 0.6
    save_wav("error", x, 0.45)

    # publish : montée + accord
    d = 0.5
    t = t_axis(d)
    f = 300 + 900 * (t / d) ** 2
    rise = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.linspace(0.2, 1, len(t)) * 0.4
    x = pad(rise, 1.5)
    chord = sum(tone(f, 0.9, harm=(1, 0.4, 0.15)) for f in (783.99, 987.77, 1174.66)) * env(int(SR * 0.9), 0.004, 0.85)
    mix_at(x, chord, 0.48)
    save_wav("publish", reverb(x, 0.35), 0.65)

    # heart : pop + petite note
    x = np.zeros(int(SR * 0.3))
    pop = tone(880, 0.08) * env(int(SR * 0.08), 0.001, 0.07)
    mix_at(x, pop, 0)
    mix_at(x, tone(1396.9, 0.2, harm=(1, 0.3)) * env(int(SR * 0.2), 0.002, 0.18), 0.05)
    save_wav("heart", x, 0.5)

    # shutter : clic d'appareil photo
    n = rng.standard_normal(int(SR * 0.12))
    e = np.exp(-np.arange(len(n)) / (SR * 0.012))
    x = n * e
    x2 = np.roll(n * np.exp(-np.arange(len(n)) / (SR * 0.01)), int(SR * 0.05))
    save_wav("shutter", lowpass(x + 0.7 * x2, 5000), 0.5)

    # keyboard : rafale de touches
    x = np.zeros(int(SR * 0.6))
    for k in range(7):
        click = rng.standard_normal(int(SR * 0.02)) * np.exp(-np.arange(int(SR * 0.02)) / (SR * 0.003))
        mix_at(x, click * rng.uniform(0.5, 1), k * 0.07 + rng.uniform(0, 0.02))
    save_wav("keyboard", lowpass(x, 3500), 0.4)

    # bark : petit « wouf » doux de Toby (glissando + formant)
    d = 0.22
    t = t_axis(d)
    f0 = 520 * np.exp(-t * 4) + 300
    ph = 2 * np.pi * np.cumsum(f0) / SR
    voiced = np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph)
    breath = lowpass(rng.standard_normal(len(t)), 2500) * 0.3
    x = (voiced + breath) * env(len(t), 0.01, 0.2)
    x = lowpass(x, 2200)
    xx = pad(x, 0.5)
    mix_at(xx, x * 0.8, 0.26)
    save_wav("bark", xx, 0.55)

    # yip : jappement joyeux court
    d = 0.12
    t = t_axis(d)
    f0 = 700 + 300 * np.sin(np.pi * t / d)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    x = (np.sin(ph) + 0.4 * np.sin(2 * ph)) * env(len(t), 0.005, 0.11)
    save_wav("yip", lowpass(x, 3000), 0.5)

    # door : porte qui s'ouvre (grincement doux + choc)
    d = 0.9
    t = t_axis(d)
    f = 180 + 60 * np.sin(2 * np.pi * 1.2 * t)
    creak = np.sin(2 * np.pi * np.cumsum(f) / SR) * (rng.uniform(0.6, 1, len(t))) * np.sin(np.pi * t / d) * 0.3
    save_wav("door", lowpass(creak, 1200), 0.4)

    # switch : interrupteur / allumage des lumières
    x = np.zeros(int(SR * 0.5))
    click = rng.standard_normal(int(SR * 0.015)) * np.exp(-np.arange(int(SR * 0.015)) / (SR * 0.002))
    mix_at(x, click, 0)
    hum = tone(110, 0.45, harm=(1, 0.5)) * np.linspace(0.3, 0, int(SR * 0.45)) * 0.3
    mix_at(x, hum, 0.02)
    save_wav("switch", x, 0.45)

    # step : pas feutré
    n = rng.standard_normal(int(SR * 0.08))
    x = lowpass(n, 600) * env(len(n), 0.004, 0.07)
    save_wav("step", x, 0.35)

    # sparkle : scintillement (récompense)
    x = np.zeros(int(SR * 0.9))
    for k in range(9):
        fr = rng.choice([1567.98, 1760.0, 2093.0, 2349.3, 2637.0])
        mix_at(x, tone(fr, 0.25) * env(int(SR * 0.25), 0.002, 0.24) * rng.uniform(0.4, 1), k * 0.07)
    save_wav("sparkle", reverb(x, 0.4), 0.45)

    # purchase : caisse enregistreuse douce
    x = np.zeros(int(SR * 0.7))
    mix_at(x, tone(1046.5, 0.15, harm=(1, 0.4)) * env(int(SR * 0.15), 0.002, 0.14), 0)
    mix_at(x, tone(1568, 0.4, harm=(1, 0.5, 0.2)) * env(int(SR * 0.4), 0.002, 0.38), 0.08)
    save_wav("purchase", reverb(x, 0.3), 0.55)

    # pop : apparition d'interface
    d = 0.07
    t = t_axis(d)
    f = 400 + 1200 * t / d
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), 0.001, 0.06)
    save_wav("pop", x, 0.45)


# ------------------------------------------------------------- musique lofi
def rhodes(freq, d):
    t = t_axis(d)
    x = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 3)
    x += 0.12 * np.sin(2 * np.pi * freq * 3 * t) * np.exp(-t * 6)
    trem = 1 + 0.08 * np.sin(2 * np.pi * 4.5 * t)
    return x * trem * env(len(t), 0.01, d * 0.9, 0.0, 0.1)


def drums(beats, bpm, swing=0.08):
    spb = 60 / bpm
    n = int(SR * beats * spb)
    x = np.zeros(n)
    for b in range(beats):
        # kick sur 1 et 3, caisse claire douce sur 2 et 4, charleston en croches
        if b % 2 == 0:
            d = 0.25
            t = t_axis(d)
            f = 110 * np.exp(-t * 20) + 45
            k = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 12)
            mix_at(x, k * 0.9, b * spb)
        else:
            sn = lowpass(rng.standard_normal(int(SR * 0.18)), 2500) * np.exp(-t_axis(0.18) * 18)
            mix_at(x, sn * 0.35, b * spb)
        for h in range(2):
            off = h * spb / 2 + (swing * spb if h == 1 else 0)
            hat = rng.standard_normal(int(SR * 0.04))
            hat = (hat - lowpass(hat, 6000)) * np.exp(-t_axis(0.04) * 80)
            mix_at(x, hat * 0.18, b * spb + off)
    return x


def song(name, bpm, progression, bass_oct=0.5, bars_per_chord=1, crackle=True, mood_lp=4200, reps=2):
    spb = 60 / bpm
    bar = 4 * spb
    total_bars = len(progression) * bars_per_chord * reps
    n = int(SR * total_bars * bar)
    x = np.zeros(n)
    for r in range(reps):
        for ci, chord in enumerate(progression):
            start = (r * len(progression) + ci) * bars_per_chord * bar
            for f in chord:
                mix_at(x, rhodes(f, bar * bars_per_chord) * 0.22, start)
            # basse
            root = chord[0] * bass_oct
            for bb in range(bars_per_chord * 2):
                bt = rhodes(root, bar / 2) * 0.35
                mix_at(x, lowpass(bt, 400), start + bb * bar / 2)
            # petite mélodie arpégée
            for k in range(8 * bars_per_chord):
                if rng.random() < 0.55:
                    f = chord[rng.integers(0, len(chord))] * 2
                    nd = spb / 2
                    note = tone(f, nd * 1.5, harm=(1, 0.2))
                    note = note * env(len(note), 0.005, nd * 1.4) * 0.09
                    mix_at(x, note, start + k * spb / 2)
    beat_len = int(SR * 4 * spb)
    d = drums(4, bpm)
    for b in range(0, n, beat_len):
        mix_at(x, d * 0.7, b / SR)
    x = lowpass(x, mood_lp)
    if crackle:
        c = np.zeros(n)
        idx = rng.integers(0, n, size=n // 4000)
        c[idx] = rng.uniform(-0.15, 0.15, size=len(idx))
        x += lowpass(c, 3000)
    x = reverb(x, 0.2)
    x = norm(x, 0.6)
    # boucle sans couture : fondu croisé fin/début
    f = int(0.05 * SR)
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    stereo = np.stack([x, np.roll(x, int(0.012 * SR)) * 0.95], axis=1)
    sf.write(os.path.join(ROOT, "music", name + ".ogg"), stereo.astype(np.float32), SR, format="OGG", subtype="VORBIS")


def ambience():
    # ambiance nocturne : ville lointaine + pluie fine, boucle 20 s
    d = 20.0
    n = int(SR * d)
    hum = lowpass(rng.standard_normal(n), 180) * 2.5
    rain = rng.standard_normal(n)
    rain = rain - lowpass(rain, 1500)
    rain = lowpass(rain, 7000) * 0.25
    x = hum + rain
    f = int(1.0 * SR)
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    x = norm(x, 0.35)
    stereo = np.stack([x, np.roll(x, 2000)], axis=1)
    sf.write(os.path.join(ROOT, "music", "ambience_night.ogg"), stereo.astype(np.float32), SR, format="OGG", subtype="VORBIS")


def hz(name):
    names = {"C": -9, "C#": -8, "D": -7, "D#": -6, "E": -5, "F": -4, "F#": -3, "G": -2, "G#": -1, "A": 0, "A#": 1, "B": 2}
    note, octv = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((names[note] + 12 * (octv - 4)) / 12)


# ------------------------------------------------- ambiances par ville (V4)
# Boucles parfaitement raccordées : le bruit est filtré dans le domaine
# fréquentiel (convolution circulaire) et les événements sont ajoutés « en
# anneau », donc la fin rejoint exactement le début.
arng = np.random.default_rng(4242)


def fft_filter(x, lo=None, hi=None, order=2):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    H = np.ones_like(f)
    if hi:
        H *= 1 / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo:
        H *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * order))
    return np.fft.irfft(X * H, n=len(x))


def ring_add(base, x, start):
    idx = (int(start * SR) + np.arange(len(x))) % len(base)
    np.add.at(base, idx, x)


def save_loop(name, L, R, peak):
    m = max(np.max(np.abs(L)), np.max(np.abs(R))) or 1
    st = np.stack([L / m * peak, R / m * peak], axis=1)
    os.makedirs(os.path.join(ROOT, "ambience"), exist_ok=True)
    sf.write(os.path.join(ROOT, "ambience", name + ".ogg"), st.astype(np.float32), SR, format="OGG", subtype="VORBIS")


def amb_city():
    # circulation : grondement lointain + voitures qui passent de gauche à droite
    d = 16.0
    n = int(SR * d)
    t = np.arange(n) / SR
    rumble = fft_filter(arng.standard_normal(n), hi=150) * 1.2
    hum = fft_filter(arng.standard_normal(n), lo=220, hi=900) * 0.22 * (0.75 + 0.25 * np.sin(2 * np.pi * t / d * 2))
    L = rumble + hum
    R = np.roll(rumble, 900) + hum
    for k, start in enumerate([0.7, 4.6, 8.9, 12.4]):
        cd = 3.4
        ct = np.arange(int(SR * cd)) / SR
        e = np.exp(-((ct - cd / 2) / (cd / 5)) ** 2)
        tire = fft_filter(arng.standard_normal(len(ct)), lo=300, hi=2200) * 0.5
        f0 = (82 + 14 * k) * (1.05 - 0.1 * ct / cd)
        eng = np.sin(2 * np.pi * np.cumsum(f0) / SR) + 0.4 * np.sin(4 * np.pi * np.cumsum(f0) / SR)
        car = (tire + eng * 0.35) * e
        pan = ct / cd if k % 2 == 0 else 1 - ct / cd
        ring_add(L, car * (1 - pan) * 0.9, start)
        ring_add(R, car * pan * 0.9, start)
    save_loop("amb_city", L, R, 0.33)


def amb_rain():
    d = 16.0
    n = int(SR * d)
    t = np.arange(n) / SR
    flutter = 0.85 + 0.15 * np.sin(2 * np.pi * t / d * 3)
    hiss = fft_filter(arng.standard_normal(n), lo=1100, hi=5200) * 0.6 * flutter
    body = fft_filter(arng.standard_normal(n), lo=160, hi=1100) * 0.55
    L = hiss + body
    R = np.roll(hiss, 1700) + body
    for _ in range(160):
        dt = 0.03
        ct = np.arange(int(SR * dt)) / SR
        f = arng.uniform(1400, 4200)
        drop = np.sin(2 * np.pi * f * ct * (1 - ct * 6)) * np.exp(-ct * 160) * arng.uniform(0.15, 0.5)
        pan = arng.uniform(0, 1)
        st = arng.uniform(0, d)
        ring_add(L, drop * (1 - pan), st)
        ring_add(R, drop * pan, st)
    save_loop("amb_rain", L, R, 0.3)


def amb_waves():
    # vagues : houle qui monte puis se brise en écume, trois vagues par boucle
    d = 24.0
    n = int(SR * d)
    wash = fft_filter(arng.standard_normal(n), lo=90, hi=900) * 0.18
    L = wash.copy()
    R = np.roll(wash, 2500)
    for k, start in enumerate([0.0, 8.2, 16.3]):
        wd = 7.2
        ct = np.arange(int(SR * wd)) / SR
        surge = np.clip(ct / 3.2, 0, 1) ** 2 * np.exp(-np.clip(ct - 3.2, 0, None) * 0.9)
        crash = np.where(ct > 3.0, np.exp(-(ct - 3.0) * 0.75), 0) * np.clip((ct - 3.0) / 0.25, 0, 1)
        low = fft_filter(arng.standard_normal(len(ct)), lo=60, hi=650) * surge * 1.5
        foam = fft_filter(arng.standard_normal(len(ct)), lo=700, hi=3600) * crash * 0.4
        w = low + foam
        pan = 0.35 + 0.3 * k / 2
        ring_add(L, w * (1 - pan) * 1.4, start)
        ring_add(R, w * pan * 1.4, start)
    save_loop("amb_waves", L, R, 0.32)


def amb_birds():
    d = 20.0
    n = int(SR * d)
    t = np.arange(n) / SR
    breeze = fft_filter(arng.standard_normal(n), lo=90, hi=550) * 0.16 * (0.7 + 0.3 * np.sin(2 * np.pi * t / d * 2))
    L = breeze.copy()
    R = np.roll(breeze, 1300)
    for _ in range(24):
        kind = arng.integers(0, 3)
        if kind == 0:      # série de petites notes montantes
            parts = []
            for _q in range(arng.integers(3, 6)):
                nd = arng.uniform(0.05, 0.08)
                ct = np.arange(int(SR * nd)) / SR
                f = np.linspace(3100, 4500, len(ct)) * (1 + 0.02 * np.sin(2 * np.pi * 32 * ct))
                parts.append(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * ct / nd))
                parts.append(np.zeros(int(SR * 0.035)))
            c = np.concatenate(parts)
        elif kind == 1:    # « tui-tui » descendant
            parts = []
            for _q in range(2):
                nd = 0.15
                ct = np.arange(int(SR * nd)) / SR
                f = np.linspace(2700, 1900, len(ct))
                parts.append(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * ct / nd) ** 2)
                parts.append(np.zeros(int(SR * 0.09)))
            c = np.concatenate(parts)
        else:              # trille
            nd = 0.4
            ct = np.arange(int(SR * nd)) / SR
            c = np.sin(2 * np.pi * 4900 * ct) * (0.5 + 0.5 * np.sin(2 * np.pi * 22 * ct)) * np.sin(np.pi * ct / nd)
        c = c * arng.uniform(0.05, 0.16)
        c = c + 0.25 * np.concatenate([np.zeros(int(SR * 0.09)), c])[: len(c)]
        pan = arng.uniform(0.1, 0.9)
        st = arng.uniform(0, d)
        ring_add(L, c * (1 - pan), st)
        ring_add(R, c * pan, st)
    save_loop("amb_birds", L, R, 0.28)


def amb_night():
    # nuit : grillons (deux voix) + ville très lointaine
    d = 16.0
    n = int(SR * d)
    t = np.arange(n) / SR
    hum = fft_filter(arng.standard_normal(n), hi=200) * 0.5
    L = hum.copy()
    R = np.roll(hum, 1100)
    for f, rate, pan, amp in [(4300, 0.58, 0.3, 0.09), (4950, 0.73, 0.75, 0.07)]:
        st = arng.uniform(0, 0.3)
        while st < d:
            for p in range(3):
                pd = 0.018
                ct = np.arange(int(SR * pd)) / SR
                pulse = np.sin(2 * np.pi * f * ct) * np.sin(np.pi * ct / pd) * amp
                ring_add(L, pulse * (1 - pan), st + p * 0.032)
                ring_add(R, pulse * pan, st + p * 0.032)
            st += rate * arng.uniform(0.9, 1.1)
    save_loop("amb_night", L, R, 0.26)


def toby_sfx():
    # halètement joyeux : souffles courts filtrés (voyelle « ha »)
    x = np.zeros(int(SR * 1.2))
    for k in range(6):
        nd = 0.09
        ct = np.arange(int(SR * nd)) / SR
        b = fft_filter(arng.standard_normal(len(ct)), lo=700, hi=2600) * np.sin(np.pi * ct / nd) ** 1.5
        mix_at(x, b * (1.0 if k % 2 == 0 else 0.7), 0.05 + k * 0.17)
    save_wav("toby_pant", x, 0.35)
    # petit ronflement doux (sieste)
    d = 1.6
    t = t_axis(d)
    inh = fft_filter(arng.standard_normal(len(t)), lo=60, hi=420) * (0.6 + 0.4 * np.sin(2 * np.pi * 28 * t)) * np.sin(np.pi * np.clip(t / 0.9, 0, 1)) * (t < 0.9)
    exh = fft_filter(arng.standard_normal(len(t)), lo=200, hi=1200) * 0.35 * np.sin(np.pi * np.clip((t - 1.0) / 0.5, 0, 1)) * (t >= 1.0)
    save_wav("toby_snore", inh + exh, 0.3)


def ambiences_v4():
    amb_city()
    amb_rain()
    amb_waves()
    amb_birds()
    amb_night()
    toby_sfx()


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "sfx"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "music"), exist_ok=True)
    import sys
    if "v4" in sys.argv:
        ambiences_v4()      # seulement les ambiances V4 (n'écrase pas le reste)
        print("audio v4 ok")
        raise SystemExit(0)
    sfx()
    # Thème cosy (studio) : Fmaj7 - Em7 - Dm7 - Cmaj7
    prog = [[hz(n) for n in c] for c in (("F3", "A3", "C4", "E4"), ("E3", "G3", "B3", "D4"), ("D3", "F3", "A3", "C4"), ("C3", "E3", "G3", "B3"))]
    song("theme_cosy", 78, prog, reps=2)
    # Thème nuit (onboarding / nuit) : Am9 - Fmaj7 - Cmaj7 - G6
    prog2 = [[hz(n) for n in c] for c in (("A2", "C4", "E4", "B4"), ("F3", "A3", "C4", "E4"), ("C3", "E3", "G3", "B3"), ("G2", "B3", "D4", "E4"))]
    song("theme_night", 70, prog2, reps=2, mood_lp=3200)
    # Thème célébration : I - V - vi - IV en Sol, plus rapide
    prog3 = [[hz(n) for n in c] for c in (("G3", "B3", "D4"), ("D3", "F#3", "A3"), ("E3", "G3", "B3"), ("C3", "E3", "G3"))]
    song("theme_celebration", 100, prog3, reps=1, crackle=False, mood_lp=6000)
    ambiences_v4()
    print("audio ok")
