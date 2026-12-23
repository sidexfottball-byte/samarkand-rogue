extends RefCounted
# Звуки игры, сгенерированные кодом: ни одного чужого файла, лицензия та же, что у кода игры.
# Каждый звук — формула: шум, синусы, пила, фильтры и огибающая. Частота 22050 Гц, 16 бит, моно.
# Шаги, плеск арыка, звон монет, крик «Эй!», колокол тревоги, удары, взлом, листва, фон дня и ночи.

const RATE := 22050

static var _cache := {}
static var _seed := 1


static func get_stream(name: String) -> AudioStreamWAV:
	if not _cache.has(name):
		_cache[name] = _make(name)
	return _cache[name]


# все имена звуков (для проверок)
const NAMES := ["step", "step_soft", "splash", "coin", "shout", "bell", "hit", "hurt", "whoosh", "click", "scrape", "thud", "rustle", "hatch", "eat", "camel", "smash", "roar", "amb_night", "amb_day", "amb_lair"]


static func _rnd() -> float:
	# свой генератор: звуки одинаковые от запуска к запуску
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed) / float(0x7fffffff) * 2.0 - 1.0


static func _make(name: String) -> AudioStreamWAV:
	_seed = 7 + name.hash() % 1000
	var s := PackedFloat32Array()
	var loop := false
	match name:
		"step":
			s = _noise_burst(0.07, 0.35, 0.18, 0.3)
		"step_soft":
			s = _noise_burst(0.06, 0.12, 0.08, 0.35)
		"splash":
			s = _splash(0.38)
		"coin":
			s = _coin()
		"shout":
			s = _shout()
		"bell":
			s = _bell()
		"hit":
			s = _hit()
		"hurt":
			s = _sweep(0.22, 320.0, 110.0, 0.32, true)
		"whoosh":
			s = _whoosh(0.2)
		"click":
			s = _tone(0.035, 3200.0, 0.25, 90.0)
		"roar":
			s = _roar()
		"scrape":
			s = _scrape(0.26)
		"thud":
			s = _sweep(0.16, 110.0, 55.0, 0.5, false)
		"rustle":
			s = _rustle(0.45)
		"hatch":
			s = _hatch()
		"eat":
			s = _eat()
		"camel":
			s = _camel()
		"smash":
			s = _smash()
		"amb_night":
			s = _amb_night(6.0)
			loop = true
		"amb_day":
			s = _amb_day(6.0)
			loop = true
		"amb_lair":
			s = _amb_lair(5.0)
			loop = true
	return _to_wav(s, loop)


static func _to_wav(s: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		var v := int(clampf(s[i], -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w


static func _buf(sec: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(sec * RATE))
	return s


# шаг: короткий шлепок низкого шума
static func _noise_burst(sec: float, amp: float, lp: float, decay: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var y := 0.0
	var n := s.size()
	for i in n:
		var t := float(i) / float(n)
		y += lp * (_rnd() - y)
		s[i] = y * amp * 3.0 * exp(-t / decay * 3.0) * minf(1.0, t * 40.0)
	return s


# плеск: шум воды и булькающие пузырьки
static func _splash(sec: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var n := s.size()
	var lo := 0.0
	var lo2 := 0.0
	for i in n:
		var t := float(i) / RATE
		lo += 0.35 * (_rnd() - lo)
		lo2 += 0.08 * (lo - lo2)
		s[i] = (lo - lo2) * 0.9 * exp(-t * 9.0)
	for b in 4:
		var start := int((0.02 + 0.06 * float(b)) * RATE)
		var f0 := 500.0 + 180.0 * float(b)
		var ph := 0.0
		for k in int(0.07 * RATE):
			var i := start + k
			if i >= n:
				break
			var tt := float(k) / RATE
			ph += TAU * (f0 + tt * 5000.0) / RATE
			s[i] += sin(ph) * 0.22 * exp(-tt * 40.0)
	return s


# звон монет: два коротких металлических удара
static func _coin() -> PackedFloat32Array:
	var s := _buf(0.32)
	var n := s.size()
	for hit in [[0.0, 1.0], [0.065, 0.7]]:
		var st := int(float(hit[0]) * RATE)
		for k in n - st:
			var t := float(k) / RATE
			var e := exp(-t * 18.0) * float(hit[1])
			s[st + k] += (sin(TAU * 1980.0 * t) * 0.5 + sin(TAU * 2970.0 * t) * 0.3 + sin(TAU * 4410.0 * t) * 0.15) * e * 0.5
	return s


# крик «Эй!»: пила с изменением высоты через два формантных фильтра
# рёв дэва: низкая пила, что ползёт вниз и дрожит
static func _roar() -> PackedFloat32Array:
	var n := int(RATE * 1.5)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var soft := 0.0
	for i in n:
		var t := float(i) / n
		ph += (96.0 - 44.0 * t + 7.0 * sin(t * 70.0)) / RATE
		var saw := fposmod(ph, 1.0) * 2.0 - 1.0
		soft += ((saw * 0.75 + _rnd() * 0.5) - soft) * 0.16
		s[i] = soft * minf(1.0, t * 9.0) * pow(1.0 - t, 1.1) * (0.8 + 0.2 * sin(t * 150.0)) * 0.95
	return s


static func _shout() -> PackedFloat32Array:
	var s := _buf(0.42)
	var n := s.size()
	var ph := 0.0
	var f1 := _bq_band(650.0, 5.0)
	var f2 := _bq_band(1750.0, 6.0)
	for i in n:
		var t := float(i) / float(n)
		var f0 := 230.0 + 120.0 * sin(t * PI * 0.9)
		ph += f0 / RATE
		var saw := 2.0 * (ph - floorf(ph)) - 1.0
		var v := _bq(f1, saw) * 0.8 + _bq(f2, saw) * 0.5
		var env := minf(1.0, t * 14.0) * clampf((1.0 - t) * 3.0, 0.0, 1.0)
		s[i] = v * env * 0.9
	return s


# колокол тревоги: негармоничные обертоны с разным затуханием
static func _bell() -> PackedFloat32Array:
	var s := _buf(2.4)
	var parts := [[0.5, 0.35, 1.2], [1.0, 0.5, 1.8], [1.19, 0.3, 2.6], [1.56, 0.25, 3.0], [2.0, 0.2, 3.6], [2.51, 0.15, 4.5], [3.0, 0.1, 6.0]]
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for p in parts:
			v += sin(TAU * 520.0 * float(p[0]) * t) * float(p[1]) * exp(-t * float(p[2]))
		s[i] = v * 0.42 * minf(1.0, t * 300.0)
	return s


# удар: глухой низкий толчок со щелчком
static func _hit() -> PackedFloat32Array:
	var s := _sweep(0.14, 150.0, 60.0, 0.6, false)
	for i in int(0.012 * RATE):
		s[i] += _rnd() * 0.5 * (1.0 - float(i) / (0.012 * RATE))
	return s


static func _sweep(sec: float, fa: float, fb: float, amp: float, square: bool) -> PackedFloat32Array:
	var s := _buf(sec)
	var n := s.size()
	var ph := 0.0
	for i in n:
		var t := float(i) / float(n)
		ph += TAU * lerpf(fa, fb, t) / RATE
		var v := sin(ph)
		if square:
			v = clampf(v * 3.0, -1.0, 1.0) * 0.6
		s[i] = v * amp * (1.0 - t) * minf(1.0, t * 50.0)
	return s


static func _tone(sec: float, f: float, amp: float, decay: float) -> PackedFloat32Array:
	var s := _buf(sec)
	for i in s.size():
		var t := float(i) / RATE
		s[i] = sin(TAU * f * t) * amp * exp(-t * decay)
	return s


# свист клинка или ножа: шум, фильтр которого быстро поднимается
static func _whoosh(sec: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var n := s.size()
	var lo := 0.0
	var lo2 := 0.0
	for i in n:
		var t := float(i) / float(n)
		var a := lerpf(0.04, 0.5, t)
		lo += a * (_rnd() - lo)
		lo2 += a * 0.3 * (lo - lo2)
		s[i] = (lo - lo2) * 0.8 * sin(t * PI)
	return s


# отмычка соскочила: скрежет
static func _scrape(sec: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var n := s.size()
	var ph := 0.0
	for i in n:
		var t := float(i) / float(n)
		ph += (90.0 + 30.0 * sin(t * 40.0)) / RATE
		var saw := 2.0 * (ph - floorf(ph)) - 1.0
		s[i] = (saw * 0.25 + _rnd() * 0.18) * (1.0 - t) * minf(1.0, t * 30.0)
	return s


# листва: шуршание с дрожью
static func _rustle(sec: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var n := s.size()
	var lo := 0.0
	for i in n:
		var t := float(i) / float(n)
		var x := _rnd()
		lo += 0.3 * (x - lo)
		var hp := x - lo
		s[i] = hp * 0.35 * (0.5 + 0.5 * sin(t * 70.0)) * sin(t * PI)
	return s


# люк: деревянный стук и скрип
static func _hatch() -> PackedFloat32Array:
	var s := _sweep(0.3, 180.0, 90.0, 0.4, false)
	var ph := 0.0
	for i in s.size():
		var t := float(i) / float(s.size())
		ph += (380.0 + 200.0 * t) / RATE
		s[i] += (2.0 * (ph - floorf(ph)) - 1.0) * 0.08 * sin(t * PI)
	return s


# хруст: несколько коротких щелчков шума
static func _eat() -> PackedFloat32Array:
	var s := _buf(0.3)
	for b in 3:
		var st := int((0.02 + 0.09 * float(b)) * RATE)
		for k in int(0.04 * RATE):
			var t := float(k) / (0.04 * RATE)
			s[st + k] += _rnd() * 0.35 * (1.0 - t)
	return s


# ночь: тихий ветер и сверчки
static func _amb_night(sec: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var n := s.size()
	var lo := 0.0
	for i in n:
		var t := float(i) / RATE
		lo += 0.01 * (_rnd() - lo)
		# ветер: целое число волн за петлю, чтобы стык был незаметен
		var gust := 0.6 + 0.4 * sin(TAU * t * 2.0 / sec)
		s[i] = lo * 1.4 * gust
	# сверчки: тройные трели
	var at := 0.3
	while at < sec - 0.4:
		var f := 4200.0 + 300.0 * _rnd()
		for k in 3:
			var st := int((at + 0.06 * float(k)) * RATE)
			for j in int(0.035 * RATE):
				var tt := float(j) / RATE
				s[st + j] += sin(TAU * f * tt) * 0.05 * sin(PI * tt / 0.035)
		at += 0.45 + 0.35 * absf(_rnd())
	return s


# день на базаре: гул голосов (шум через полосы голоса) и далёкие возгласы
static func _amb_day(sec: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var n := s.size()
	var bands := [_bq_band(320.0, 2.0), _bq_band(560.0, 2.5), _bq_band(900.0, 3.0)]
	for i in n:
		var t := float(i) / RATE
		var x := _rnd()
		var v := 0.0
		for k in 3:
			var m := 0.5 + 0.5 * sin(TAU * t * float(k + 2) / sec + float(k))
			v += _bq(bands[k], x) * m
		s[i] = v * 0.16
	# далёкие возгласы торговцев
	var at := 0.4
	while at < sec - 0.6:
		var st := int(at * RATE)
		var ph := 0.0
		var f1 := _bq_band(700.0, 4.0)
		for j in int(0.3 * RATE):
			var tt := float(j) / (0.3 * RATE)
			ph += (180.0 + 60.0 * sin(tt * PI)) / RATE
			var saw := 2.0 * (ph - floorf(ph)) - 1.0
			s[st + j] += _bq(f1, saw) * 0.06 * sin(tt * PI)
		at += 1.3 + 0.8 * absf(_rnd())
	return s


# логово: треск огня в очаге
static func _amb_lair(sec: float) -> PackedFloat32Array:
	var s := _buf(sec)
	var n := s.size()
	var lo := 0.0
	for i in n:
		lo += 0.02 * (_rnd() - lo)
		s[i] = lo * 1.2
	var at := 0.05
	while at < sec - 0.05:
		var st := int(at * RATE)
		var amp := 0.1 + 0.15 * absf(_rnd())
		for j in int(0.006 * RATE):
			s[st + j] += _rnd() * amp
		at += 0.05 + 0.3 * absf(_rnd())
	return s


# двухполюсный полосовой фильтр (biquad): [b0, b2, a1, a2, x1, x2, y1, y2]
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


# верблюд: низкая хриплая пила, которая ползёт вверх и срывается
static func _camel() -> PackedFloat32Array:
	var s := _buf(0.9)
	var ph := 0.0
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var f := 92.0 + 60.0 * sin(minf(1.0, t / 0.7) * PI) + 7.0 * sin(t * 130.0)
		ph = fposmod(ph + f / RATE, 1.0)
		lp += ((ph * 2.0 - 1.0) + _rnd() * 0.25 - lp) * 0.16
		s[i] = lp * 0.6 * minf(1.0, t / 0.06) * minf(1.0, (0.9 - t) / 0.25)
	return s


# посуда вдребезги: треск и несколько звонких осколков
static func _smash() -> PackedFloat32Array:
	var s := _noise_burst(0.5, 0.4, 0.7, 0.07)
	for k in 7:
		var at := int((0.01 + 0.035 * k) * RATE)
		var f := 2300.0 + absf(_rnd()) * 2900.0
		for i in mini(int(0.12 * RATE), s.size() - at):
			var t := float(i) / RATE
			s[at + i] += sin(TAU * f * t) * exp(-t * 38.0) * 0.16
	return s
