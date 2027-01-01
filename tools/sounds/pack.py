# Звуки и музыка из присланных наборов → audio/ и ost/.
# python tools/sounds/pack.py <распакованный Audio-Claude> <распакованный OST-Full>
# Громкость каждого набора подгоняется под тот звук игры, который он заменяет (по самым громким 50 мс),
# поэтому новые шаги, клинки и погода не громче прежних. Таблицу вариантов читает sfxpack.gd.
import glob, os, shutil, subprocess, sys
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FFMPEG = os.environ.get("FFMPEG", "ffmpeg")
AUDIO, OST = sys.argv[1], sys.argv[2]
SA = os.path.join(AUDIO, "samarkand_audio")

# новое имя -> (откуда, под чью громкость, насколько тише или громче неё в дБ)
SETS = {
    "step_stone": (["steps/stone/*"], "step_stone", 0), "step_dirt": (["steps/dirt/*"], "step_dirt", 0),
    "step_wood": (["steps/wood/*"], "step_wood", 0), "step_rug": (["steps/rug/*"], "step_rug", 0),
    "step_grass": (["steps/grass/*"], "step_grass", 0), "step_snow": (["steps/snow/*"], "step_snow", 0),
    "step_puddle": (["steps/puddle/*"], "step_stone", 0), "step_mud": (["steps/mud/*"], "step_dirt", 0),
    "step_sand": (["steps/sand/*"], "step_dirt", 0), "step_leaves": (["steps/leaves/*"], "step_grass", 0),
    "step_crust": (["steps/crust/*"], "step_snow", 0), "step_slush": (["steps/slush/*"], "step_snow", 0),
    "clash": (["blades/parry/*", "blades/heavy/*"], "clash", 0), "block": (["blades/guard/*"], "block", 0),
    "thunder": (["weather/thunder/*"], "thunder", 0),
    "lp_rain": (["weather/loops/05_downpour*"], "lp_rain", 0), "lp_wind": (["weather/loops/08_sandstorm*"], "lp_wind", 0),
}


def samples(path):
    raw = subprocess.run([FFMPEG, "-v", "error", "-i", path, "-ac", "1", "-ar", "24000", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32)


def level(paths, loop):
    """средняя по файлам громкость: у петли вся целиком, у щелчка — самые громкие 50 мс; и самый высокий пик"""
    db, peak = [], 1e-6
    for p in paths:
        s = samples(p)
        peak = max(peak, float(np.abs(s).max()))
        win = len(s) if loop else min(len(s), 1200)
        power = np.convolve(s.astype(np.float64) ** 2, np.ones(win) / win, "valid") if not loop else np.array([np.mean(s.astype(np.float64) ** 2)])
        db.append(10 * np.log10(power.max() + 1e-12))
    return float(np.mean(db)), 20 * np.log10(peak)


def loop14(src, dst, gain):
    """петля ровно в 14 с: хвост плавно перетекает в начало, шва не слышно (игра не держит звуки длиннее 15 с)"""
    raw = subprocess.run([FFMPEG, "-v", "error", "-i", src, "-ac", "2", "-ar", "48000", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    s = np.frombuffer(raw, np.float32).reshape(-1, 2)
    n, x = 48000 * 14, 48000
    out = s[:n].copy()
    k = np.linspace(0, np.pi / 2, x)[:, None]
    out[:x] = s[:x] * np.sin(k) + s[n:n + x] * np.cos(k)
    subprocess.run([FFMPEG, "-v", "error", "-y", "-f", "f32le", "-ar", "48000", "-ac", "2", "-i", "-", "-af", f"volume={gain:.2f}dB",
                    "-c:a", "libvorbis", "-q:a", "4", dst], input=out.astype(np.float32).tobytes(), check=True)


out = os.path.join(ROOT, "audio")
os.makedirs(out, exist_ok=True)
for name, (globs, like, shift) in SETS.items():
    src = [f for g in globs for f in sorted(glob.glob(os.path.join(SA, g))) if f.endswith((".wav", ".ogg"))]
    old = sorted(glob.glob(os.path.join(ROOT, "sounds", like + ".ogg")) + glob.glob(os.path.join(ROOT, "sounds", like + "_[0-9]*.ogg")))
    if not src or not old:
        sys.exit("нет файлов для " + name)
    loop = name.startswith("lp_")
    new_db, peak = level(src, loop)
    gain = min(level(old, loop)[0] + shift - new_db, -1.0 - peak)      # не выше потолка
    for k, f in enumerate(src):
        if loop:
            loop14(f, os.path.join(out, f"{name}_{k + 1}.ogg"), gain)
            continue
        subprocess.run([FFMPEG, "-v", "error", "-y", "-i", f, "-af", f"volume={gain:.2f}dB", "-c:a", "libvorbis", "-q:a", "4",
                        os.path.join(out, f"{name}_{k + 1}.ogg")], check=True)
    print(f"{name}: {len(src)} шт, {gain:+.1f} дБ")

out = os.path.join(ROOT, "ost")
shutil.rmtree(out, ignore_errors=True)
os.makedirs(out, exist_ok=True)
for f in glob.glob(os.path.join(OST, "Godot", "sr_audio", "music", "*.ogg")) + glob.glob(os.path.join(SA, "battle", "loop", "*.ogg")):
    name = os.path.basename(f).replace("_loop", "")
    name = "fight_" + name[3:] if name[:2].isdigit() else name      # 01_alley -> fight_alley: имена боевых тем не спорят с музыкой боссов
    if name == "fight_duel.ogg":      # для поединка есть тема начальника стражи
        continue
    shutil.copyfile(f, os.path.join(out, name))
    print("ost/" + name)
