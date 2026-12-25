extends RefCounted
# Музыка игры, сгенерированная кодом: дутар и дойра. Ни одного чужого файла и ни одной чужой мелодии:
# ноты записаны здесь же, звук струны — модель Карплуса — Стронга (щипок шума в линии задержки),
# дойра — синус с падающей высотой (дум), полосовой шум (так) и звон колечек (шум повыше).
# Лады: дорийский от ре (день, логово) и хиджаз от ре (ночь, погоня). Частота 22050 Гц, 16 бит, моно.

const RATE := 22050
static var TITLE: AudioStream = preload("res://music/title.ogg")      # главное меню: записана tools/sounds/theme.py, звучит сразу, без сборки
const NAMES := ["mus_day", "mus_night", "mus_chase", "mus_lair", "mus_shz", "mus_palace", "mus_end"]
const DORIAN := [0, 2, 3, 5, 7, 9, 10]
const HIJAZ := [0, 1, 4, 5, 7, 8, 10]
const PHRYG := [0, 1, 3, 5, 7, 8, 10]
const RAST := [0, 2, 4, 5, 7, 9, 10]        # светлый лад с мягкой седьмой
const MINOR := [0, 2, 3, 5, 7, 8, 10]
const MAJOR := [0, 2, 4, 5, 7, 9, 11]
const BASE := 146.83   # ре малой октавы

# Своя музыка в каждом районе: mel — ступени лада восьмыми (-1 пауза), beat — долей в такте, doira — рисунок такта,
# low — бурдон на сильную долю, pair — второй голос на столько ступеней ниже. Ночью та же мелодия играется тише и медленнее.
const TUNES := {
	"home": {"bpm": 92, "mode": RAST, "beat": 6, "ring": 1.4, "amp": 0.42, "doira": "D..t.t", "loud": 0.26, "low": [-7, -3], "mel": [
		4, -1, 5, 7, -1, 5, 4, 3, 2, 4, -1, -1, 2, -1, 3, 4, 5, 4, 2, 1, 0, 2, -1, -1,
		7, -1, 8, 9, 8, 7, 5, 7, 5, 4, -1, -1, 3, 4, 3, 2, 1, 2, 0, -1, -1, 0, -1, -1]},
	"registan": {"bpm": 76, "mode": RAST, "beat": 8, "ring": 1.8, "amp": 0.46, "doira": "D...t.D.t...D.tc", "loud": 0.40, "low": [-7, -3], "pair": 4, "mel": [
		7, -1, -1, 8, 9, -1, 11, -1, 10, 9, 8, -1, 7, -1, -1, -1, 9, -1, 10, 11, 12, -1, 11, 9, 10, 9, 8, 7, 8, -1, -1, -1,
		11, -1, 13, 12, 11, -1, 9, -1, 10, 9, 8, 9, 7, -1, -1, -1, 4, -1, 5, 7, 8, 7, 5, 4, 5, 4, 3, 2, 0, -1, -1, -1]},
	"mahalla": {"bpm": 116, "mode": DORIAN, "beat": 6, "ring": 0.9, "amp": 0.46, "doira": "D.tDt.", "loud": 0.42, "low": [-7, -3], "mel": [
		4, 5, 4, 7, -1, 5, 4, 3, 2, 4, -1, -1, 5, 7, 5, 8, -1, 7, 5, 4, 3, 5, -1, -1,
		7, 8, 7, 9, 8, 7, 8, 7, 5, 7, -1, 4, 5, 4, 3, 2, 3, 1, 0, 2, 1, 0, -1, -1]},
	"koksaray": {"bpm": 84, "mode": PHRYG, "beat": 8, "ring": 1.1, "amp": 0.44, "doira": "D..D..t.D..Dt.t.", "loud": 0.58, "low": [-7, -7], "mel": [
		0, -1, 0, 1, 0, -1, 4, -1, 3, -1, 1, -1, 0, -1, -1, -1, 0, -1, 0, 1, 3, -1, 5, 4, 3, 4, 3, 1, 0, -1, -1, -1,
		7, -1, 7, 8, 7, -1, 5, -1, 4, 5, 4, 3, 1, -1, -1, -1, 4, -1, 3, 1, 3, -1, 1, 0, 1, -1, 0, -1, 0, -1, -1, -1]},
	"gur": {"bpm": 58, "mode": MINOR, "beat": 6, "ring": 3.0, "amp": 0.42, "doira": "D.....", "loud": 0.26, "low": [-7, -3], "mel": [
		7, -1, -1, 4, -1, 5, 7, -1, 8, 7, -1, -1, 9, -1, -1, 8, 7, 5, 4, -1, -1, -1, -1, -1,
		3, -1, 4, 5, -1, 4, 2, -1, 3, 4, -1, -1, 1, -1, 2, 3, 2, 1, 0, -1, -1, -1, -1, -1]},
	"bibi": {"bpm": 104, "mode": MAJOR, "beat": 8, "ring": 0.8, "amp": 0.46, "doira": "D.ttD.t.D.ttDtDt", "loud": 0.46, "low": [-7, -3], "mel": [
		0, 2, 4, 2, 4, 5, 4, -1, 5, 4, 2, 4, 1, -1, 1, -1, 0, 2, 4, 5, 7, -1, 5, 4, 5, 4, 2, 1, 2, -1, -1, -1,
		7, 7, 5, 7, 8, -1, 7, 5, 4, 4, 2, 4, 5, -1, 4, 2, 0, 2, 4, 2, 1, 2, 1, -1, 0, -1, 0, -1, 0, -1, -1, -1]},
	"observatory": {"bpm": 66, "mode": MAJOR, "beat": 6, "ring": 2.8, "amp": 0.38, "doira": "c.....", "loud": 0.22, "low": [-7, -3], "mel": [
		7, 9, 11, 14, -1, 11, 8, 10, 12, 15, -1, 12, 9, 11, 13, 11, 9, 8, 7, -1, -1, -1, -1, -1,
		5, 7, 9, 12, -1, 9, 4, 7, 9, 11, -1, 9, 3, 5, 7, 5, 4, 1, 0, -1, -1, -1, -1, -1]},
	"craft": {"bpm": 124, "mode": DORIAN, "beat": 8, "ring": 0.45, "amp": 0.44, "doira": "T.t.T.ttT.t.TtTt", "loud": 0.52, "low": [-7, -7], "mel": [
		0, 0, 4, 0, 5, 4, 2, -1, 0, 0, 4, 5, 7, 5, 4, -1, 7, 7, 5, 7, 8, 7, 5, 4, 5, 4, 2, 4, 1, -1, 1, -1,
		0, 0, 4, 0, 5, 4, 2, -1, 3, 3, 5, 3, 6, 5, 3, -1, 4, 5, 4, 2, 1, 2, 1, -1, 0, -1, 0, 0, 0, -1, -1, -1]},
	"caravan": {"bpm": 96, "mode": HIJAZ, "beat": 8, "ring": 1.2, "amp": 0.44, "doira": "D.tcD.t.D.tcD.tt", "loud": 0.44, "low": [-7, -3], "mel": [
		4, -1, 5, 4, 2, 1, 2, -1, 4, 5, 7, 5, 4, -1, -1, -1, 7, -1, 8, 7, 5, 4, 5, -1, 4, 2, 1, 2, 0, -1, -1, -1,
		2, 4, 5, -1, 7, 8, 9, -1, 8, 7, 5, 7, 4, -1, -1, -1, 5, 4, 2, -1, 4, 2, 1, -1, 2, 1, 0, 1, 0, -1, -1, -1]},
	"rich": {"bpm": 88, "mode": MAJOR, "beat": 6, "ring": 1.7, "amp": 0.42, "doira": "D.c.tc", "loud": 0.30, "low": [-7, -3], "pair": 2, "mel": [
		9, -1, 8, 7, 8, 9, 11, -1, 9, 8, -1, -1, 7, -1, 5, 4, 5, 7, 8, -1, 5, 7, -1, -1,
		11, 12, 11, 9, 8, 9, 10, 11, 10, 8, -1, 7, 9, 8, 7, 5, 4, 5, 7, -1, -1, -1, -1, -1]},
	"slums": {"bpm": 100, "mode": PHRYG, "beat": 7, "ring": 0.7, "amp": 0.44, "doira": "D.tt.D.tD.t.tc", "loud": 0.42, "low": [-7, -3], "mel": [
		4, -1, 3, 1, 0, 1, -1, 3, 4, 5, 4, 3, -1, 1, 0, -1, 1, 3, 4, 3, 1, 0, -1, -1, 0, -1, -1, -1,
		7, 5, 4, 5, 3, 4, -1, 5, 4, 3, 4, 1, 3, -1, 4, 3, 1, 3, 0, 1, -1, 0, -1, 0, -1, -1, -1, -1]},
	"village": {"bpm": 108, "mode": RAST, "beat": 6, "ring": 1.0, "amp": 0.46, "doira": "D.tD.c", "loud": 0.36, "low": [-7, -3], "mel": [
		7, 5, 4, 5, -1, 4, 2, 4, 5, 4, -1, -1, 7, 8, 7, 9, 8, 7, 5, 7, 5, 4, -1, -1,
		2, 4, 5, 7, 5, 4, 5, 4, 2, 1, -1, -1, 0, 2, 4, 5, 4, 2, 1, 2, 1, 0, -1, -1]},
	"oldgrave": {"bpm": 50, "mode": HIJAZ, "beat": 6, "ring": 3.4, "amp": 0.40, "doira": "......", "loud": 0.2, "low": [-7, -6], "mel": [
		0, -1, -1, 1, -1, -1, 4, -1, 3, 1, -1, -1, 0, -1, -1, 5, -1, 4, 1, -1, -1, -1, -1, -1,
		7, -1, -1, 8, -1, 7, 4, -1, 5, 4, -1, -1, 1, -1, 3, 1, -1, 0, 0, -1, -1, -1, -1, -1]},
	# чайхана: дутар и дойра вживую, дойра громче всех
	"tea": {"bpm": 120, "mode": RAST, "beat": 6, "ring": 0.8, "amp": 0.52, "doira": "D.tDtcD.tDcc", "loud": 0.62, "low": [-7, -3], "mel": [
		4, 4, 5, 7, 5, 4, 5, 4, 2, 4, -1, 2, 1, 1, 2, 4, 2, 1, 2, 1, 0, 0, -1, -1,
		7, 7, 8, 9, 8, 7, 8, 7, 5, 7, -1, 5, 4, 5, 4, 2, 4, 2, 1, 2, 1, 0, -1, -1]},
	# праздник: плясовая
	"fest": {"bpm": 138, "mode": MAJOR, "beat": 6, "ring": 0.6, "amp": 0.5, "doira": "D.TDtTD.TDTc", "loud": 0.66, "low": [-7, -3], "pair": 2, "mel": [
		7, 9, 7, 11, -1, 9, 7, 9, 7, 8, -1, 7, 5, 7, 5, 9, -1, 7, 5, 4, 5, 7, -1, -1,
		11, 11, 12, 11, 9, 11, 10, 10, 11, 10, 8, 10, 9, 11, 9, 7, 8, 5, 7, -1, 7, 7, -1, -1]},
}

static var _cache := {}
static var _seed := 1


static func get_stream(name: String) -> AudioStream:
	if name == "mus_title":
		TITLE.loop = true
		return TITLE
	if not _cache.has(name):
		_cache[name] = _make(name)
	return _cache[name]


# готова ли пьеса; если нет, собирается в фоне по одной (щипки считаются секунду-две)
static var _job := -1
static var _doing := ""
static func ready(name: String) -> bool:
	if name == "mus_title":
		return true
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job):
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
	if _job >= 0:
		return _cache.has(name) and name != _doing
	if not _cache.has(name):
		_doing = name
		_job = WorkerThreadPool.add_task(get_stream.bind(name))
		return false
	return true


static func finish() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1


static func _rnd() -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed) / float(0x7fffffff) * 2.0 - 1.0


# ступень лада (0 = ре малой октавы, 7 = ре первой) в герцы
static func _freq(deg: int, mode: Array) -> float:
	var oct := floori(float(deg) / 7.0)
	var st: int = mode[posmod(deg, 7)] + oct * 12
	return BASE * pow(2.0, float(st) / 12.0)


static func _make(name: String) -> AudioStreamWAV:
	_seed = 11 + name.hash() % 997
	var s := PackedFloat32Array()
	match name:
		"mus_day":
			s = _day()
		"mus_night":
			s = _night()
		"mus_chase":
			s = _chase()
		"mus_lair":
			s = _lair()
		"mus_shz":
			s = _shz()
		"mus_palace":
			s = _palace()
		"mus_end":
			s = _end()
		_:
			var where := name.trim_prefix("mus_at_")
			s = _tune(TUNES[where.trim_suffix("_n")], where.ends_with("_n"))
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = s.size()
	return w


# ---------- инструменты ----------

# щипок дутара: линия задержки с шумом, усреднение соседних отсчётов гасит верха, как у жильной струны.
# Хвост, вылезающий за конец петли, заворачивается в начало: шва при повторе не слышно.
static func _pluck(s: PackedFloat32Array, at: int, f: float, dur: float, amp: float, bright: float = 0.5) -> void:
	var n := maxi(2, int(float(RATE) / f))
	var line := PackedFloat32Array()
	line.resize(n)
	var prev := 0.0
	for k in n:
		# шум чуть сглажен: удар медиатором, а не щелчок
		var v := _rnd()
		prev = prev * (1.0 - bright) + v * bright
		line[k] = prev
	var len := int(dur * float(RATE))
	var total := s.size()
	var idx := 0
	var decay := 0.4985 + 0.0012 * clampf(220.0 / f, 0.0, 1.0)
	for i in len:
		var a := line[idx]
		var b := line[(idx + 1) % n]
		line[idx] = (a + b) * decay
		idx = (idx + 1) % n
		var env := 1.0 if i > 60 else float(i) / 60.0
		var fade := 1.0 if i < len - 400 else float(len - i) / 400.0
		var o := (at + i) % total
		s[o] += a * amp * env * fade


# дойра: «дум» — низкий удар в центр, «так» — сухой щелчок у обода, «чак» — звон колечек
static func _dum(s: PackedFloat32Array, at: int, amp: float) -> void:
	var len := int(0.32 * RATE)
	var ph := 0.0
	var total := s.size()
	for i in len:
		var t := float(i) / RATE
		var f := 52.0 + 60.0 * exp(-t * 30.0)
		ph += TAU * f / RATE
		var v := sin(ph) * exp(-t * 11.0) + _rnd() * 0.15 * exp(-t * 60.0)
		s[(at + i) % total] += v * amp


static func _tak(s: PackedFloat32Array, at: int, amp: float) -> void:
	var len := int(0.07 * RATE)
	var bp := _bq_band(2600.0, 1.6)
	var total := s.size()
	for i in len:
		var t := float(i) / RATE
		s[(at + i) % total] += _bq(bp, _rnd()) * exp(-t * 70.0) * amp * 2.2


static func _chak(s: PackedFloat32Array, at: int, amp: float) -> void:
	var len := int(0.2 * RATE)
	var bp := _bq_band(6800.0, 3.0)
	var total := s.size()
	for i in len:
		var t := float(i) / RATE
		var shimmer := 0.7 + 0.3 * sin(t * 180.0)
		s[(at + i) % total] += _bq(bp, _rnd()) * exp(-t * 22.0) * amp * shimmer * 1.6


# ритм дойры по сетке: D — дум, t — так, c — звон, . — пауза
static func _doira(s: PackedFloat32Array, pat: String, step: float, bars: int, amp: float) -> void:
	var n := pat.length()
	for b in bars:
		for k in n:
			var at := int((float(b * n + k) * step) * RATE)
			match pat[k]:
				"D":
					_dum(s, at, amp)
				"t":
					_tak(s, at, amp * 0.55)
				"c":
					_chak(s, at, amp * 0.3)
				"T":
					_tak(s, at, amp * 0.8)
					_chak(s, at, amp * 0.25)


# мелодия: ступени по долям (-1 — пауза, нота звучит до следующей)
static func _melody(s: PackedFloat32Array, notes: Array, step: float, mode: Array, amp: float, ring: float) -> void:
	for k in notes.size():
		var d: int = notes[k]
		if d < 0:
			continue
		var at := int(float(k) * step * RATE)
		# небольшая неровность во времени и силе щипка: живая рука
		at += int(_rnd() * 0.006 * RATE)
		_pluck(s, maxi(0, at), _freq(d, mode), ring, amp * (0.9 + 0.1 * _rnd()), 0.55)


static func _norm(s: PackedFloat32Array, peak: float) -> void:
	var m := 0.0001
	for v in s:
		m = maxf(m, absf(v))
	var k := peak / m
	# мягкий потолок: громкие удары не режутся
	for i in s.size():
		s[i] = tanh(s[i] * k * 1.2) / tanh(1.2)


# ---------- пьесы ----------

# пьеса района; ночью медленнее, без звонких ударов и второго голоса
static func _tune(t: Dictionary, night: bool) -> PackedFloat32Array:
	var step := 60.0 / float(t["bpm"]) / 2.0 * (1.28 if night else 1.0)
	var mel: Array = t["mel"]
	var beat: int = t["beat"]
	var bars := mel.size() / beat
	var s := PackedFloat32Array()
	s.resize(int(step * mel.size() * RATE))
	var ring := float(t["ring"]) * (1.7 if night else 1.0)
	_melody(s, mel, step, t["mode"], float(t["amp"]) * (0.85 if night else 1.0), ring)
	if t.has("pair") and not night:
		_melody(s, mel.map(func(d): return d - int(t["pair"]) if d >= 0 else -1), step, t["mode"], float(t["amp"]) * 0.5, ring)
	var half := beat / 2
	for b in bars:
		_pluck(s, int(float(b * beat) * step * RATE), _freq(t["low"][0], t["mode"]), step * beat, 0.30, 0.32)
		if not night or b % 2 == 1:
			_pluck(s, int(float(b * beat + half) * step * RATE), _freq(t["low"][1], t["mode"]), step * half, 0.20, 0.32)
	var pat: String = t["doira"]
	if night:
		pat = pat.replace("T", "t").replace("c", ".")
	var cell := step * beat / float(pat.length())      # рисунок занимает такт, как бы мелко он ни был записан
	_doira(s, pat, cell, bars, float(t["loud"]) * (0.5 if night else 1.0))
	_norm(s, 0.62 if night else 0.8)
	return s


# день: дорийский лад, 110 ударов, четыре фразы по два такта, дойра с колечками
static func _day() -> PackedFloat32Array:
	var step := 60.0 / 110.0 / 2.0
	var bars := 8
	var s := PackedFloat32Array()
	s.resize(int(step * 8.0 * bars * RATE))
	var mel := [7, 7, 8, 9, 8, 7, 6, 7, 5, 5, 6, 7, 6, 5, 4, -1,
		9, 9, 10, 11, 10, 9, 8, 9, 7, 8, 7, 6, 5, 4, 5, -1,
		4, 5, 6, 7, 8, 7, 6, 5, 4, 3, 2, 3, 4, -1, 4, -1,
		7, 6, 5, 4, 3, 2, 1, 2, 0, -1, 0, 1, 0, -1, -1, -1]
	_melody(s, mel, step, DORIAN, 0.5, 0.9)
	# второй струной — бурдон: ре и ля на сильные доли
	for b in bars:
		_pluck(s, int(float(b * 8) * step * RATE), _freq(-7, DORIAN), 1.6, 0.32, 0.35)
		_pluck(s, int(float(b * 8 + 4) * step * RATE), _freq(-3, DORIAN), 1.2, 0.22, 0.35)
	_doira(s, "D.t.tDt.D.tctDtc", step / 2.0, bars, 0.42)
	_norm(s, 0.8)
	return s


# ночь: хиджаз, медленно и редко, дойра едва слышна
static func _night() -> PackedFloat32Array:
	var step := 60.0 / 132.0
	var bars := 8
	var s := PackedFloat32Array()
	s.resize(int(step * 6.0 * bars * RATE))
	var mel := [7, -1, -1, 8, -1, -1, 9, -1, 8, 7, -1, -1,
		8, -1, -1, 7, 6, -1, 7, -1, -1, -1, -1, -1,
		4, -1, 5, 6, -1, -1, 7, -1, 8, 9, -1, 8,
		7, -1, 6, 5, -1, 4, 1, -1, -1, 0, -1, -1]
	_melody(s, mel, step, HIJAZ, 0.42, 2.2)
	for b in bars:
		_pluck(s, int(float(b * 6) * step * RATE), _freq(-7, HIJAZ), 2.6, 0.3, 0.3)
		if b % 2 == 1:
			_pluck(s, int(float(b * 6 + 3) * step * RATE), _freq(-3, HIJAZ), 2.0, 0.18, 0.3)
	_doira(s, "D..t..", step, bars, 0.22)
	_norm(s, 0.7)
	return s


# погоня: хиджаз, 150 ударов, остинато шестнадцатыми и плотная дойра
static func _chase() -> PackedFloat32Array:
	var step := 60.0 / 150.0 / 4.0
	var bars := 8
	var s := PackedFloat32Array()
	s.resize(int(step * 16.0 * bars * RATE))
	var ost := [0, 7, 4, 7, 0, 7, 4, 7, 1, 7, 4, 7, 0, 7, 4, 7]
	var notes := []
	for b in bars:
		for k in 16:
			notes.append(ost[k] - 7 if k % 4 != 0 else ost[k] - 7)
	_melody(s, notes, step, HIJAZ, 0.34, 0.35)
	var top := [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
		-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
		9, 8, 7, 8, 9, 10, 9, 8, 7, 8, 7, 5, 4, 5, 1, 0,
		11, 10, 9, 10, 11, 12, 11, 10, 9, 8, 7, 8, 9, -1, 7, -1]
	_melody(s, top, step * 4.0, HIJAZ, 0.48, 0.5)
	_doira(s, "D.ttT.ttD.ttTtcT", step, bars, 0.5)
	_norm(s, 0.85)
	return s


# логово: дорийский лад, тихие переборы без дойры
static func _lair() -> PackedFloat32Array:
	var step := 60.0 / 80.0 / 2.0
	var bars := 4
	var s := PackedFloat32Array()
	s.resize(int(step * 8.0 * bars * RATE))
	var mel := [0, 4, 7, 4, 9, 7, 4, 2,
		3, 5, 8, 5, 10, 8, 5, 3,
		1, 4, 6, 4, 8, 6, 4, 1,
		0, 4, 7, 9, 7, -1, -1, -1]
	_melody(s, mel, step, DORIAN, 0.4, 1.6)
	_norm(s, 0.6)
	return s


# Шахи-Зинда: фригийский лад, долгие ноты над бурдоном, только колечки дойры
static func _shz() -> PackedFloat32Array:
	var step := 60.0 / 60.0
	var bars := 6
	var s := PackedFloat32Array()
	s.resize(int(step * 4.0 * bars * RATE))
	var mel := [7, -1, 8, -1, 9, -1, 8, 7,
		10, -1, 9, -1, 8, -1, -1, -1,
		7, 8, 9, -1, 11, 10, 9, -1,
		8, -1, 7, -1, 5, -1, -1, -1,
		4, -1, 5, 7, 8, -1, 7, -1,
		5, 4, 1, -1, 0, -1, -1, -1]
	_melody(s, mel, step / 2.0, PHRYG, 0.4, 2.8)
	for b in bars:
		_pluck(s, int(float(b * 4) * step * RATE), _freq(-7, PHRYG), 4.0, 0.3, 0.25)
		_pluck(s, int(float(b * 4 + 2) * step * RATE), _freq(-3, PHRYG), 3.0, 0.16, 0.25)
	_doira(s, "c...", step, bars, 0.25)
	_norm(s, 0.6)
	return s


# дворец: торжественный хиджаз, мелодия квинтами, тяжёлый «дум»
static func _palace() -> PackedFloat32Array:
	var step := 60.0 / 96.0 / 2.0
	var bars := 8
	var s := PackedFloat32Array()
	s.resize(int(step * 8.0 * bars * RATE))
	var mel := [7, -1, 7, 8, 9, -1, 8, 7, 8, -1, 7, 5, 4, -1, -1, -1,
		7, -1, 9, 10, 11, -1, 10, 9, 10, -1, 9, 8, 7, -1, -1, -1,
		4, 5, 7, -1, 8, 7, 5, -1, 4, 5, 4, 1, 0, -1, -1, -1,
		7, -1, 7, 8, 9, 8, 7, 5, 4, 5, 7, 5, 4, 1, 0, -1]
	_melody(s, mel, step, HIJAZ, 0.45, 0.8)
	var low := []
	for d in mel:
		low.append(d - 4 if d >= 0 else -1)
	_melody(s, low, step, HIJAZ, 0.25, 0.8)
	_doira(s, "D...D.t.D...DttT", step / 2.0, bars, 0.55)
	_norm(s, 0.8)
	return s


# финал: светлый дорийский лад, всё вместе
static func _end() -> PackedFloat32Array:
	var step := 60.0 / 100.0 / 2.0
	var bars := 8
	var s := PackedFloat32Array()
	s.resize(int(step * 8.0 * bars * RATE))
	var mel := [0, 4, 7, 9, 11, -1, 9, 7, 8, 7, 6, 7, 9, -1, -1, -1,
		7, 9, 11, 12, 13, -1, 12, 11, 12, 11, 9, 11, 7, -1, -1, -1,
		9, -1, 8, 7, 6, -1, 7, 8, 9, 11, 9, 8, 7, -1, -1, -1,
		4, 5, 7, 9, 8, 7, 5, 4, 3, 4, 2, 1, 0, -1, -1, -1]
	_melody(s, mel, step, DORIAN, 0.5, 1.0)
	for b in bars:
		_pluck(s, int(float(b * 8) * step * RATE), _freq(-7, DORIAN), 1.8, 0.3, 0.35)
		_pluck(s, int(float(b * 8 + 4) * step * RATE), _freq(-3, DORIAN), 1.4, 0.2, 0.35)
	_doira(s, "D.tcD.tctDtcD.tc", step / 2.0, bars, 0.45)
	_norm(s, 0.8)
	return s


# ---------- фильтр ----------

static func _bq_band(f: float, q: float) -> Array:
	var w := TAU * f / RATE
	var alpha := sin(w) / (2.0 * q)
	var a0 := 1.0 + alpha
	return [alpha / a0, -alpha / a0, -2.0 * cos(w) / a0, (1.0 - alpha) / a0, 0.0, 0.0, 0.0, 0.0]


static func _bq(f: Array, x: float) -> float:
	var y: float = float(f[0]) * x + float(f[1]) * float(f[5]) - float(f[2]) * float(f[6]) - float(f[3]) * float(f[7])
	f[5] = f[4]
	f[4] = x
	f[7] = f[6]
	f[6] = y
	return y
