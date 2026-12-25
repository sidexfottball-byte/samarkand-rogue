#!/usr/bin/env python3
# Все звуки игры. Каждый — формула в fight.py, town.py или joke.py, ни одной чужой записи.
#   python3 tools/sounds/make.py            собрать всё: sounds/*.ogg и таблицу sounds/list.gd
#   python3 tools/sounds/make.py hit_ step  только те, чьё имя так начинается
# Нужны numpy, scipy и ffmpeg. Игре они не нужны: ей хватает готовых файлов.
import multiprocessing, os, subprocess, sys, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.setdefault("make", sys.modules[__name__])
import numpy as np

ALL = {}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "sounds")


def s(name, count, level, far=1000, weight=2, cap=3):
    """имя, сколько вариантов (0 — петля), громкость для уха в дБ, докуда слышно (точек мира), важность 1..3, сколько сразу"""
    def keep(f):
        ALL[name] = {"n": count, "level": level, "far": far, "weight": weight, "cap": cap, "make": f}
        return f
    return keep


def save(path, x, rate, q):
    raw = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", "44100", "-ac", "1", "-i", "-", "-ar", str(rate), "-c:a", "libvorbis", "-q:a", str(q),
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-serial_offset", str(zlib.crc32(os.path.basename(path).encode()) & 0xffff), path], input=raw, check=True)


def one(name):
    import dsp
    d = ALL[name]
    takes = []
    for k in range(max(1, d["n"])):
        dsp.seed(zlib.crc32(name.encode()) % 100000 + k * 7)
        x = np.asarray(d["make"](k), float)
        x = dsp.hp(x - np.mean(x), 28)
        if d["n"]:
            hush = np.max(np.abs(x)) * 0.0015          # хвост тише слышимого отрезаем
            x = x[:np.nonzero(np.abs(x) > hush)[0][-1] + 1]
            end = min(len(x), 220)
            x[-end:] *= np.linspace(1, 0, end)
        takes.append(dsp.squeeze(x, d["level"]))
    # варианты равны по громкости; файл громкий, а сколько убавить, записано в таблице
    takes = [t * 10 ** (-dsp.loud(t) / 20) for t in takes]
    peak = max(np.max(np.abs(t)) for t in takes)
    # короткий щелчок не должен бить по ушам пиком: у мелочи запас больше, чем у грохота дэва
    gain = min(round(d["level"] + 20 * np.log10(peak / 0.84), 1), -1.0 if d["weight"] > 2 else -5.0)
    low = name.startswith(("amb_", "lp_"))
    for k, t in enumerate(takes):
        save(os.path.join(OUT, name + ("_%d" % (k + 1) if d["n"] > 1 else "") + ".ogg"), t / peak * 0.84, 32000 if low else 44100, 1 if low else 2)
    return name, gain, "%-12s x%d  %5.2f c  усиление %6.1f дБ%s" % (name, d["n"], np.mean([len(t) for t in takes]) / 44100, gain, "  ПИК ВЫШЕ НУЛЯ" if gain > 1.5 else "")


def main(only):
    import fight, town, joke
    os.makedirs(OUT, exist_ok=True)
    gains = {}
    table = os.path.join(OUT, "list.gd")
    if only and os.path.exists(table):
        import re
        for m in re.finditer(r'"(\w+)": \[\d+, (-?[\d.]+)', open(table).read()):
            gains[m[1]] = float(m[2])
    names = [n for n in ALL if not only or any(n.startswith(o) for o in only)]
    with multiprocessing.Pool() as pool:
        for name, gain, line in pool.imap(one, names):
            gains[name] = gain
            print(line)
    rows = "".join('\t"%s": [%d, %s, %d, %d, %d],\n' % (n, d["n"], gains[n], d["far"], d["weight"], d["cap"]) for n, d in ALL.items())
    open(table, "w").write("extends RefCounted\n# Таблицу пишет tools/sounds/make.py, руками не править.\n# имя: [вариантов (0 — петля), громкость в дБ, докуда слышно (0 — везде), важность 1..3, сколько сразу]\nconst LIST := {\n" + rows + "}\n")


if __name__ == "__main__":
    main(sys.argv[1:])
