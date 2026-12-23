# Кирпичики для make.py: шум, фильтры, звон, голос, свист, эхо. Чужих записей нет, всё считается здесь.
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(1)


def seed(n):
    global rng
    rng = np.random.default_rng(n)


def u(a, b):
    return float(rng.uniform(a, b))


def N(sec):
    return max(8, int(sec * SR))


def T(sec):
    return np.arange(N(sec)) / SR


def noise(sec):
    return rng.standard_normal(N(sec)) * 0.4


def pink(sec):
    n = N(sec)
    f = np.fft.rfft(rng.standard_normal(n))
    k = np.arange(len(f)); k[0] = 1
    y = np.fft.irfft(f / np.sqrt(k), n)
    return y / (np.std(y) + 1e-9) * 0.4


def lp(x, f, o=2):
    return signal.sosfilt(signal.butter(o, min(f, SR * 0.45), 'low', fs=SR, output='sos'), x)


def hp(x, f, o=2):
    return signal.sosfilt(signal.butter(o, f, 'high', fs=SR, output='sos'), x)


def bp(x, a, b, o=2):
    return signal.sosfilt(signal.butter(o, [a, min(b, SR * 0.45)], 'band', fs=SR, output='sos'), x)


# затухание: a — разгон, d — за сколько секунд падает в e раз
def env(sec, d, a=0.002):
    t = T(sec)
    return np.minimum(1.0, t / max(a, 1e-5)) * np.exp(-np.maximum(0, t - a) / d) * fade_out(sec)


def fade_out(sec, tail=0.15):
    n = N(sec); y = np.ones(n); k = max(4, int(n * tail))
    y[-k:] = np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return y


def curve(sec, pts):
    x = np.linspace(0, 1, N(sec))
    return np.interp(x, [p[0] for p in pts], [p[1] for p in pts])


def mix(*parts):
    """части: массив или (секунда, массив, громкость)"""
    ps = [(p if isinstance(p, tuple) else (0.0, p, 1.0)) for p in parts]
    n = max(int(at * SR) + len(x) for at, x, _ in ps)
    y = np.zeros(n)
    for at, x, g in ps:
        i = int(at * SR)
        y[i:i + len(x)] += x * g
    return y


def norm(x, to=1.0):
    return x / (np.max(np.abs(x)) + 1e-9) * to


def sat(x, k=2.0):
    return np.tanh(norm(x) * k) / np.tanh(k)


# звенящее тело: каждая частота затухает сама
def modal(sec, parts, spread=0.0):
    t = T(sec); y = np.zeros(len(t))
    for f, a, d in parts:
        f *= 1 + u(-spread, spread)
        if f < SR * 0.45:
            y += a * np.sin(2 * np.pi * f * t + u(0, 6.28)) * np.exp(-t / d)
    return y * np.minimum(1, t / 0.0006) * fade_out(sec)


# падающий тон: удар по большому и тяжёлому
def boom(sec, f0, f1, d, bend=0.05):
    t = T(sec)
    f = f1 + (f0 - f1) * np.exp(-t / bend)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(sec, d, 0.003)


# фильтр, который меняется по ходу: gain(частоты, доля времени 0..1) -> таблица
def shape(x, gain, win=1024):
    f, t, z = signal.stft(x, SR, nperseg=win, noverlap=win * 3 // 4)
    z *= gain(f[:, None], (t / max(t[-1], 1e-9))[None, :])
    _, y = signal.istft(z, SR, nperseg=win, noverlap=win * 3 // 4)
    return np.pad(y, (0, max(0, len(x) - len(y))))[:len(x)]


# свист предмета в воздухе: полоса шума едет по высоте. pts — [(доля, Гц)], peak — где громче всего
def swish(sec, pts, peak=0.45, width=0.5, sharp=2.4, flutter=0.0):
    fr = lambda u_: np.exp(np.interp(u_, [p[0] for p in pts], [np.log(p[1]) for p in pts]))
    y = shape(noise(sec), lambda f, k: np.exp(-(np.log2(np.maximum(f, 20) / fr(k)) / width) ** 2), 512)
    x = np.linspace(0, 1, len(y))
    e = np.where(x < peak, x / peak, (1 - x) / (1 - peak)) ** sharp
    if flutter:
        e *= 1 - flutter * (0.5 + 0.5 * np.sin(2 * np.pi * u(22, 30) * np.arange(len(y)) / SR))
    return norm(y * e)


# голос: связки (гармоники) плюс дыхание через резонансы рта
VOW = {'a': (730, 1150, 2500), 'e': (520, 1800, 2550), 'o': (480, 850, 2450), 'u': (330, 720, 2300), 'y': (320, 1300, 2400), 'i': (300, 2250, 3000), 'm': (250, 1000, 2100)}


def voice(sec, f0, vow, size=1.0, breath=0.12, rough=0.0, loud=None, tilt=1.1):
    n = N(sec); x = np.linspace(0, 1, n)
    f = np.interp(x, [p[0] for p in f0], [p[1] for p in f0])
    jit = lp(rng.standard_normal(n), 30, 1); jit = jit / (np.std(jit) + 1e-9)
    f = f * (1 + 0.012 * jit * (1 + 5 * rough))
    ph = 2 * np.pi * np.cumsum(f) / SR
    top = int(min(60, 9000 / max(np.min(f), 30)))
    s = np.zeros(n)
    for k in range(1, top + 1):
        s += np.sin(k * ph + 0.4 * k) * k ** -tilt * (k * f < 11000)
    if rough:
        s *= 1 - rough * (0.5 + 0.5 * np.sin(ph * 0.5 + jit)) * 0.9
        s += rough * 0.8 * bp(rng.standard_normal(n), 200, 3000) * (0.5 + 0.5 * np.sin(ph))
    s = norm(s) + breath * rng.standard_normal(n)
    ks = [v[0] for v in vow]; fs = [[VOW[v[1]][i] * size for v in vow] for i in range(3)]

    def g(fq, k):
        out = np.zeros((fq.shape[0], k.shape[1]))
        for i, (bw, am) in enumerate(((90, 1.0), (120, 0.75), (190, 0.42))):
            c = np.interp(k[0], ks, fs[i])[None, :]
            bw = bw * max(size, 0.6)
            out += am / np.sqrt(1 + ((fq - c) / bw) ** 2)
        c4 = 3600 * size
        return out + 0.16 / np.sqrt(1 + ((fq - c4) / 300) ** 2) + 0.02
    y = shape(s, g)
    e = np.interp(x, *zip(*(loud or [(0, 0), (0.08, 1), (0.6, 0.9), (1, 0)])))
    return norm(y * e)


# короткое эхо помещения
def room(x, sec=0.25, wet=0.18, top=4500):
    ir = lp(rng.standard_normal(N(sec)), top) * np.exp(-np.arange(N(sec)) / SR / (sec / 4.5))
    ir[:int(0.004 * SR)] = 0
    y = signal.fftconvolve(x, ir / np.sqrt(np.sum(ir ** 2)))
    out = np.zeros(len(y)); out[:len(x)] += x
    return (out + y * wet) * np.concatenate([np.ones(len(x)), np.linspace(1, 0, len(y) - len(x)) ** 2])


# россыпь: много мелких звуков в случайные мгновения. make(k) делает k-й
def scatter(sec, n, make, power=1.6, fall=2.0):
    parts = [(0.0, np.zeros(N(sec)), 0.0)]
    for k in range(n):
        q = u(0, 1) ** power
        parts.append((q * sec * 0.9, make(k), (1 - q) ** (fall * 0.5) * u(0.35, 1.0)))
    return mix(*parts)


# сшить конец с началом, чтобы петля шла без щелчка
def loop(x, fade=0.6):
    k = N(fade); a = np.linspace(0, np.pi / 2, k)
    y = x[:-k].copy()
    y[:k] = y[:k] * np.sin(a) + x[-k:] * np.cos(a)
    return y


# громкость, как её слышит ухо: низ и самый верх ослаблены, самое громкое окно
def loud(x, win=0.125):
    y = np.concatenate([x, np.zeros(N(win))])
    y = hp(y, 90, 2) + 0.35 * hp(y, 1800, 1)
    p = np.convolve(y ** 2, np.ones(N(win)) / N(win), 'valid')
    return 10 * np.log10(np.max(p) + 1e-12)


# прижать пики, чтобы громкий удар не хрипел: чем выше want, тем плотнее звук
def squeeze(x, want):
    for k in (1.0, 1.5, 2.2, 3.2, 4.6, 6.5, 9.0):
        y = np.tanh(norm(x) * k) if k > 1 else norm(x)
        y = norm(y, 0.84)
        if loud(y) >= want:
            break
    return y
