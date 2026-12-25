#!/usr/bin/env python3
# Музыка главного меню: music/title.ogg. Ни чужих записей, ни чужих мелодий: ноты здесь же, инструменты считаются.
#   python3 tools/sounds/theme.py
# Кто играет: дутар (щипок, две струны), най (дыхание и вибрато), гиджак (смычок), чанг (молоточки), дойра и низкий гул.
# Как идёт: вступление (ночь, один дутар) — тема у ная — ответ гиджака, входит дойра — тема вместе — затихает и снова.
# Петля без шва: хвосты звуков и эхо с конца заворачиваются в начало.
import os, subprocess, sys, wave
import numpy as np
from scipy import signal
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
SR = 44100
rng = np.random.default_rng(1417)
BPM = 74.0
E = 60.0 / BPM / 2                       # восьмая
BARS = 34
LEN = int(BARS * 8 * E * SR)
HIJ = [0, 1, 4, 5, 7, 8, 10]              # хиджаз от ре: ночной Самарканд
MIN = [0, 2, 3, 5, 7, 8, 10]              # ответ светлее и теплее
D4 = 293.66


def hz(deg, mode, base=D4):
    return base * 2 ** ((mode[deg % 7] + 12 * (deg // 7)) / 12)


class Track:
    def __init__(s): s.x = np.zeros((LEN, 2))
    def put(s, t, y, amp=1.0, pan=0.0):
        """t — в восьмых; хвост заворачивается в начало петли"""
        i = (int(t * E * SR) + np.arange(len(y))) % LEN
        a = (pan + 1) * np.pi / 4
        np.add.at(s.x, (i, 0), y * amp * np.cos(a) * 1.414); np.add.at(s.x, (i, 1), y * amp * np.sin(a) * 1.414)


def bp(x, a, b, o=2): return signal.sosfilt(signal.butter(o, [a, min(b, 20000)], "band", fs=SR, output="sos"), x)
def lp(x, f, o=2): return signal.sosfilt(signal.butter(o, f, "low", fs=SR, output="sos"), x)
def hp(x, f, o=2): return signal.sosfilt(signal.butter(o, f, "high", fs=SR, output="sos"), x)


def string(f, sec, bright, keep):
    """струна: круг задержки с потерей верхов, дробная длина — чтобы строила"""
    n = int(sec * SR); per = SR / f - 0.5; k = int(per); q = per - k
    x = np.zeros(n); burst = rng.standard_normal(k + 1)
    burst = signal.lfilter([bright], [1, -(1 - bright)], burst); burst -= burst.mean()
    # щипок у подставки: гребёнка гасит часть обертонов
    p = max(2, int(k * 0.17)); burst[p:] -= 0.7 * burst[:-p]
    x[:k + 1] = burst
    a = np.zeros(k + 3); a[0] = 1; g = keep
    a[k] -= g * 0.5 * (1 - q); a[k + 1] -= g * 0.5; a[k + 2] -= g * 0.5 * q
    y = signal.lfilter([1.0], a, x)
    y[-2000:] *= np.linspace(1, 0, 2000)
    return y / (np.abs(y[:4000]).max() + 1e-9)


def dutar(f, sec=2.2, soft=0.5):
    y = string(f, sec, soft, .9965) + .75 * np.roll(string(f * 1.0022, sec, soft * .8, .9960), int(.006 * SR))
    body = bp(y, 170, 420) * .55 + bp(y, 700, 1300) * .35
    return lp(y * .7 + body, 5200) * .6


def chang(f, sec=2.4):
    t = np.arange(int(sec * SR)) / SR; y = np.zeros_like(t)
    for k, a, d in ((1, 1, 1.0), (2.003, .55, .7), (3.01, .3, .45), (4.03, .16, .3), (5.42, .09, .16), (6.8, .05, .1)):
        for q in (.9988, 1.0013): y += a * np.sin(2 * np.pi * f * k * q * t + rng.uniform(0, 6)) * np.exp(-t / d)
    y[:60] *= np.linspace(0, 1, 60); y[-3000:] *= np.linspace(1, 0, 3000)
    return y * .22


def line(notes, slide=.07):
    """кривая высоты и силы для долгих голосов: notes = [(начало, длина, герцы)] в восьмых"""
    end = max(a + b for a, b, _ in notes) + 1.5; n = int(end * E * SR); f = np.zeros(n); g = np.zeros(n); at = notes[0][2]
    for k, (a, b, h) in enumerate(notes):
        i, j = int(a * E * SR), int((a + b) * E * SR); m = j - i; t = np.arange(m) / SR
        near = k and abs(notes[k - 1][0] + notes[k - 1][1] - a) < .01
        f[i:] = h
        if near: s = min(m, int(slide * SR)); f[i:i + s] = at * (h / at) ** (.5 - .5 * np.cos(np.linspace(0, np.pi, s)))
        swell = .72 + .28 * np.sin(np.pi * np.clip(t / (m / SR), 0, 1) ** .7)
        if not near: r = min(m, int(.09 * SR)); swell[:r] *= np.linspace(0, 1, r) ** 1.4
        else: r = min(m, int(.05 * SR)); swell[:r] *= np.linspace(.62, 1, r)
        g[i:j] = swell
        last = k == len(notes) - 1 or abs(notes[k + 1][0] - a - b) > .01
        if last: r = min(n - j, int(.35 * SR)); g[j:j + r] = swell[-1] * np.linspace(1, 0, r) ** 2
        # вибрато просыпается на долгих нотах
        v = np.clip((t - .22) / .5, 0, 1); f[i:j] *= 1 + .0062 * v * np.sin(2 * np.pi * (5.1 * t + .03 * np.sin(2 * np.pi * .7 * t)))
        at = h
    return f, signal.sosfiltfilt(signal.butter(1, 30, "low", fs=SR, output="sos"), g)


def nay(notes):
    f, g = line(notes); ph = 2 * np.pi * np.cumsum(f) / SR; y = np.zeros(len(f))
    wob = 1 + .05 * lp(rng.standard_normal(len(f)), 9) * 40
    for k, a in ((1, 1), (2, .34), (3, .20), (4, .06), (5, .035)): y += a * np.sin(k * ph + .3 * k)
    air = rng.standard_normal(len(f)); air = bp(air, 500, 4200) * .035 + bp(air, 900, 2100) * .05
    return hp((y * .5 * np.clip(wob, .8, 1.2) + air) * g, 180)


def gijak(notes):
    f, g = line(notes, .10); ph = 2 * np.pi * np.cumsum(f) / SR; y = np.zeros(len(f))
    for k in range(1, 26):
        m = np.clip((15000 - f * k) / 3000, 0, 1); y += np.sin(k * ph + k * .7) / k ** 1.05 * m
    y = y + rng.standard_normal(len(f)) * .035
    y = bp(y, 260, 560) * .9 + bp(y, 900, 1500) * .75 + bp(y, 2300, 3400) * .32 + lp(y, 3800) * .25
    return y * g * .42


def dum(k=1.0):
    t = np.arange(int(.9 * SR)) / SR; f = 58 + 62 * np.exp(-t * 26)
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 5.2) + bp(rng.standard_normal(len(t)), 200, 900) * .35 * np.exp(-t * 60)) * k
def tak():
    t = np.arange(int(.22 * SR)) / SR; return bp(rng.standard_normal(len(t)), 1300, 4200) * np.exp(-t * 46) + np.sin(2 * np.pi * 410 * t) * np.exp(-t * 60) * .3
def rings(sec=.5):
    t = np.arange(int(sec * SR)) / SR; y = np.zeros_like(t)
    for _ in range(14): y += np.sin(2 * np.pi * rng.uniform(5200, 11500) * t + rng.uniform(0, 6)) * np.exp(-t * rng.uniform(9, 26)) * rng.uniform(.3, 1)
    y += hp(rng.standard_normal(len(t)), 7000) * .8 * np.exp(-t * 22); y[:200] *= np.linspace(0, 1, 200)
    return y * .10


def seq(text, start, mode, up=0, base=D4):
    """«4:3» — ступень и длина в восьмых, «-:2» — пауза"""
    out = []; t = start
    for w in text.split():
        d, l = w.split(":"); l = float(l)
        if d != "-": out.append((t, l, hz(int(d) + up, mode, base)))
        t += l
    return out


def phrases(notes):
    """режем на вдохи: между паузами"""
    part = []; out = []
    for n in notes:
        if part and abs(part[-1][0] + part[-1][1] - n[0]) > .01: out.append(part); part = []
        part.append(n)
    return out + [part]


A = "4:3 5:1 4:2 3:2  2:3 3:1 4:3 -:1  5:2 6:1 7:3 6:1 5:1  4:6 -:2  7:3 8:1 7:2 6:2  5:2 6:1 5:1 4:3 -:1  3:2 4:1 3:1 2:2 1:2  0:6 -:2"
B = "7:2 9:3 8:1 7:2  8:3 7:1 6:3 -:1  5:2 7:3 6:1 5:2  4:7 -:1  9:2 11:3 10:1 9:2  10:2 9:1 8:1 7:3 -:1  6:2 7:1 8:1 7:2 5:2  4:7 -:1"
C = "4:3 5:1 4:2 3:2  2:3 3:1 4:3 -:1  5:2 6:1 7:3 8:1 9:1  8:6 -:2  11:3 10:1 9:2 8:2  9:2 8:1 7:1 8:3 -:1  5:2 6:1 5:1 4:2 3:2  1:2 0:5 -:1"
# бас по тактам: ступени лада (ре внизу)
LOW_A = [0, 0, 3, 0, 0, 3, 1, 0]
LOW_B = [0, 6, 5, 4, 5, 3, 6, 4]
LOW_C = [0, 0, 3, 1, 0, 1, 3, 0]
# разбивка: 5 вступление, 8 тема, 8 ответ, 8 вместе, 5 затихает
AT = {"in": 0, "a": 5, "b": 13, "c": 21, "out": 29}


def compose():
    dry = Track(); wet = Track(); low = Track()
    # дутар: перебор под всем; рука живая — время и сила гуляют
    def pick(bar, root, mode, amp, full):
        pat = [0, 4, 7, 9 if full else 8, 7, 4, 8 if full else 7, 4] if full else [0, -1, 4, 7, -1, 4, 8, -1]
        for k, d in enumerate(pat):
            if d < 0: continue
            v = amp * (1.0 if k == 0 else .66 if k == 4 else .5) * rng.uniform(.86, 1.08)
            t = bar * 8 + k + rng.uniform(-.02, .03)
            y = dutar(hz(root + d, mode, D4 / 2), 2.6 if not full else 1.9, .42)
            dry.put(t, y, v, -.28); wet.put(t, y, v * .5, -.2)
    plan = [(AT["in"] + 1, [0, 0, 3, 0], HIJ, .95, False), (AT["a"], LOW_A, HIJ, .50, False), (AT["b"], LOW_B, MIN, .52, True), (AT["c"], LOW_C, HIJ, .58, True), (AT["out"], [0, 3, 0], HIJ, .85, False)]
    for start, roots, mode, amp, full in plan:
        for k, r in enumerate(roots): pick(start + k, r, mode, amp, full)
    # одинокий голос дутара во вступлении и в конце
    for text, start in (("7:3 8:1 7:2 5:2  4:6 -:2", 2), ("4:2 5:1 4:1 3:2 1:2  0:7 -:1", 30)):
        for t, l, h in seq(text, start * 8, HIJ):
            for q in range(1 if l < 3 else int(l * 2)):          # долгая нота — дрожью
                y = dutar(h, 1.7, .55); a = (.95 if q == 0 else .30) * rng.uniform(.9, 1.1); dry.put(t + q * .5, y, a, .1); wet.put(t + q * .5, y, a * .7, .1)
    # най ведёт тему
    for text, bar, mode, up, a in ((A, AT["a"], HIJ, 0, .36), (C, AT["c"], HIJ, 0, .36)):
        for p in phrases(seq(text, bar * 8, mode, up)):
            t0 = p[0][0]; y = nay([(t - t0, l, h) for t, l, h in p]); dry.put(t0, y, a * .62, .16); wet.put(t0, y, a, .22)
    # гиджак отвечает, потом играет тему октавой ниже
    for text, bar, mode, up, a in ((B, AT["b"], MIN, 0, .52), (C, AT["c"], HIJ, -7, .42)):
        for p in phrases(seq(text, bar * 8, mode, up)):
            t0 = p[0][0]; y = gijak([(t - t0, l, h) for t, l, h in p]); dry.put(t0, y, a * .7, -.12); wet.put(t0, y, a * .75, -.2)
    # чанг: искры тремоло на концах фраз и в ответе
    def spark(t, h, n, a, pan):
        for q in range(n): wet.put(t + q * .25 + rng.uniform(-.01, .01), chang(h), a * (.5 + .5 * np.sin(np.pi * (q + 1) / (n + 1))), pan); dry.put(t + q * .25, chang(h), a * .25, pan)
    for bar, d, mode in ((8, 11, HIJ), (12, 7, HIJ), (16, 11, MIN), (20, 11, MIN), (24, 12, HIJ), (28, 7, HIJ)): spark(bar * 8 + 2, hz(d, mode, D4), 20, .13, .5)
    for bar in range(AT["b"], AT["out"]):
        root = (LOW_B + LOW_C)[bar - AT["b"]]; mode = MIN if bar < AT["c"] else HIJ
        for k, d in ((1.5, 14), (3.5, 16), (5.5, 18), (7, 16)): wet.put(bar * 8 + k, chang(hz(root + d - 7, mode, D4), 1.4), .085, .55); dry.put(bar * 8 + k, chang(hz(root + d - 7, mode, D4), 1.0), .05, .55)
    # дойра
    def drum(bar, pat, a):
        for k, c in enumerate(pat):
            t = bar * 8 + k * .5 + rng.uniform(-.008, .012)
            if c == "D": low.put(t, dum(), a); wet.put(t, dum(), a * .22)
            if c in "tT": y = tak(); dry.put(t, y, a * (.42 if c == "T" else .24), .12); wet.put(t, y, a * .20, .12)
            if c in "cT": y = rings(); dry.put(t, y, a * .8, .2); wet.put(t, y, a * .5, .2)
    for bar in range(AT["a"] + 4, AT["b"]): drum(bar, "D.......c......." if bar % 2 else "D...........t...", .42)
    for bar in range(AT["b"], AT["c"]): drum(bar, "D...t.D...t.c.t." if bar < AT["c"] - 1 else "D...t.D.t.tTtTtT", .55)
    for bar in range(AT["c"], AT["out"]): drum(bar, "D..tT.D.D.ttT.tc" if bar % 4 < 3 else "D..tT.D.D.tTttTT", .66)
    drum(AT["out"], "D...............", .6); drum(AT["out"] + 2, "D.......c.......", .3)
    # бас и гул: ре и ля дышат под всем
    for start, roots, mode, a in ((AT["a"], LOW_A, HIJ, .16), (AT["b"], LOW_B, MIN, .30), (AT["c"], LOW_C, HIJ, .34)):
        for k, r in enumerate(roots):
            h = hz(r, mode, D4 / 4); h = h * 2 if h < 60 else h; t = np.arange(int(8.3 * E * SR)) / SR
            y = (np.sin(2 * np.pi * h * t) + .4 * np.sin(4 * np.pi * h * t) + .12 * np.sin(6 * np.pi * h * t)) * np.minimum(1, t / .05) * np.exp(-t / 1.9); y[-4000:] *= np.linspace(1, 0, 4000)
            low.put((start + k) * 8, y, a)
    t = np.arange(LEN) / LEN; s = np.arange(LEN) / SR; pad = np.zeros((LEN, 2))
    for h, a in ((D4 / 4, .5), (D4 / 2, .5), (D4 / 2 * 1.5, .32), (D4, .16)):
        for side in (0, 1):
            for q in (-1, 1):
                w = round((h * (1 + q * .0016 + side * .0007)) * LEN / SR) / (LEN / SR)      # целое число волн: шва нет
                for k in range(1, 7): pad[:, side] += a / k ** 1.7 * np.sin(2 * np.pi * w * k * s + rng.uniform(0, 6))
    breath = .75 + .25 * np.sin(2 * np.pi * 9 * t); wind = np.fft.irfft(np.fft.rfft(rng.standard_normal(LEN)) * np.exp(-((np.fft.rfftfreq(LEN, 1 / SR) - 420) / 260) ** 2), LEN)
    gust = .5 + .5 * np.sin(2 * np.pi * 5 * t + 1) * np.sin(2 * np.pi * 2 * t)
    x = dry.x + low.x + pad * breath[:, None] * .042
    # эхо большого двора: считаем по кругу, хвост сам уходит в начало
    n = int(3.6 * SR); tt = np.arange(n) / SR; ir = np.zeros((LEN, 2))
    for c in (0, 1):
        q = rng.standard_normal(n) * np.exp(-tt / .62); q = .6 * lp(q, 2600) + .4 * lp(q * np.exp(-tt / .4), 7000); q[:int(.018 * SR)] = 0; ir[:n, c] = q / np.sqrt((q ** 2).sum())
    send = wet.x + (wind * gust / np.abs(wind).max() * .05)[:, None] + pad * .012
    x += np.fft.irfft(np.fft.rfft(send, axis=0) * np.fft.rfft(ir, axis=0), LEN, axis=0) * .62
    x -= x.mean(axis=0); x /= np.abs(x).max(); x = np.tanh(x * 1.55) / np.tanh(1.55) * .84
    return x


if __name__ == "__main__":
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "music", "title.ogg")
    x = compose(); tmp = "/tmp/title.wav"
    with wave.open(tmp, "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5", out], check=True)
    r = lambda a, b: float(20 * np.log10(np.sqrt((x[int(a * 8 * E * SR):int(b * 8 * E * SR)] ** 2).mean())))
    print("%.1f с" % (LEN / SR), {k: round(r(a, b), 1) for k, a, b in (("in", 0, 5), ("a", 5, 13), ("b", 13, 21), ("c", 21, 29), ("out", 29, 34))}, "шов", np.abs(x[0] - x[-1]).max())
