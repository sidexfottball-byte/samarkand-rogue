extends RefCounted
# Обезьянка и сокол. Рисуются кодом, как кошка с собакой (pets_art.gd), в той же сетке 60×48 и с теми же движениями.
# Обезьянка: красная жилетка бродячего фокусника. Сокол: кожаные путцы с бубенцом. Ступень видно по жилетке и путцам.
const F := preload("res://fine.gd")
const W := 60
const H := 48
const GROUND := 44.0
const RANK := [Color("c8352e"), Color("c4d2de"), Color("f0bc3c")]


static func make(kind: String, lv: int, anim: String, f: int, n: int) -> Image:
	return F.rim(_monkey(lv, anim, f, n) if kind == "monkey" else _falcon(lv, anim, f, n))


static func _monkey(lv: int, anim: String, f: int, n: int) -> Image:
	var i := F.blank(W, H)
	var fur := Color("9a6b42")
	var pale := Color("f0cfa4")
	var dark := Color("5e3b26")
	var a := TAU * f / n
	var k: float = [0.82, 0.92, 1.0][lv - 1]
	var hip := Vector2(24, 35)
	var chest := Vector2(27, 26)
	var hands := [Vector2(34, 34), Vector2(22, 34)]
	var feet := [Vector2(31, GROUND - 1), Vector2(22, GROUND - 1)]
	var tail := -2.0
	var curl := 0.34
	var shut := false
	var grin := false
	match anim:
		"idle", "sit":
			hip.y = 38
			chest = Vector2(27, 29 + 0.5 * sin(a))
			hands = [Vector2(35, 37 + sin(a)), Vector2(24, 40)]
			if anim == "sit" and f in [2, 3]:
				hands[0] = Vector2(35, 23)          # чешет ухо
			tail = -1.9 + 0.25 * sin(a)
			shut = f == 4
		"walk", "run":
			# на четырёх, спина дугой
			var big := 1.0 if anim == "walk" else 1.9
			hip = Vector2(18, 31 + sin(a * 2.0))
			chest = Vector2(33, 30 - big * absf(sin(a)))
			hands = [Vector2(38 + cos(a) * 5.0 * big, GROUND - 1 - maxf(0.0, sin(a)) * 3.0 * big), Vector2(34 - cos(a) * 5.0 * big, GROUND - 1 - maxf(0.0, -sin(a)) * 3.0 * big)]
			feet = [Vector2(20 - cos(a) * 5.0 * big, GROUND - 1 - maxf(0.0, -sin(a)) * 3.0 * big), Vector2(15 + cos(a) * 5.0 * big, GROUND - 1 - maxf(0.0, sin(a)) * 3.0 * big)]
			tail = -2.2 + 0.2 * sin(a)
			curl = 0.22
		"wind":
			hip = Vector2(20, 38)
			chest = Vector2(29, 34)
			hands = [Vector2(37, GROUND - 2), Vector2(32, GROUND - 1)]
			tail = -1.5
		"leap":
			hip = Vector2(17, 32 - f)
			chest = Vector2(30, 25 - f)
			hands = [Vector2(44, 17), Vector2(41, 22)]
			feet = [Vector2(11, 38), Vector2(7, 34)]
			tail = -2.9
			grin = true
		"bite":
			# сидит на чужой голове, закрывает глаза и колотит кулачком
			hip.y = 38
			chest = Vector2(26, 28)
			hands = [Vector2(36, 30 + (f % 2) * 9), Vector2(19, 39 - (f % 2) * 9)]
			tail = -1.7 + 0.5 * sin(a)
			grin = true
		"bark":
			chest.y = 25
			hands = [Vector2(38, 14 + f * 3), Vector2(14, 14 + f * 3)]
			grin = true
		"happy":
			chest.y = 25 - absf(sin(a)) * 3.0
			hip.y = 34 - absf(sin(a)) * 3.0
			hands = [Vector2(37, 15 + 3.0 * sin(a)), Vector2(15, 15 - 3.0 * sin(a))]
			grin = true
			shut = true
		"down", "sleep":
			hip = Vector2(19, 39)
			chest = Vector2(30, 39 + 0.5 * sin(a))
			hands = [Vector2(40, 43), Vector2(34, 43)]
			feet = [Vector2(14, 43), Vector2(11, 42)]
			tail = 2.8
			curl = 0.3
			shut = true
	var at := func(v: Vector2) -> Vector2: return Vector2(29.0 + (v.x - 29.0) * k, GROUND + (v.y - GROUND) * k)
	# хвост длинный, крючком
	var q: Vector2 = hip + Vector2(-4, 0)
	var way := tail
	for m in 13:
		var z: Vector2 = at.call(q)
		F.ell(i, z.x, z.y, 1.5 * k, 1.5 * k, F.tone(fur, -0.12) if m < 10 else dark)
		q += Vector2.from_angle(way) * 2.0
		way += curl * (0.35 if m < 6 else 1.4)
	_limb(i, at.call(chest + Vector2(0, 0)), at.call(hands[1]), k, F.tone(fur, -0.28), F.tone(pale, -0.25), -1.5)
	_limb(i, at.call(hip + Vector2(1, 1)), at.call(feet[1]), k, F.tone(fur, -0.28), F.tone(pale, -0.25), 2.5)
	for m in 9:
		var v: Vector2 = at.call(hip.lerp(chest, m / 8.0))
		F.ell(i, v.x, v.y, (5.6 - 0.8 * m / 8.0) * k, (5.8 - 0.6 * m / 8.0) * k, fur)
	# жилетка
	for m in 6:
		var v: Vector2 = at.call(hip.lerp(chest, 0.42 + m * 0.12))
		F.ell(i, v.x - 0.5, v.y, 5.2 * k, 4.6 * k, Color("b0302e"))
	var trim: Color = RANK[lv - 1] if lv > 1 else Color("f0bc3c")
	var belly: Vector2 = at.call(hip.lerp(chest, 0.7))
	F.line(i, belly + Vector2(3, -5) * k, belly + Vector2(3.6, 5) * k, 1, trim)
	F.line(i, belly + Vector2(-4, 5) * k, belly + Vector2(4, 5) * k, 1, trim)
	_limb(i, at.call(hip + Vector2(2, 2)), at.call(feet[0]), k, fur, pale, 2.5)
	_limb(i, at.call(chest + Vector2(2, 1)), at.call(hands[0]), k, F.tone(fur, 0.06), pale, -1.5)
	# голова: круглые уши, светлое личико, хохолок
	var head := chest + (Vector2(6, -8) if not anim in ["idle", "sit", "bite", "bark", "happy"] else Vector2(2.5, -10))
	if anim in ["down", "sleep"]:
		head = chest + Vector2(8, -1)
	var hq: Vector2 = at.call(head)
	F.ell(i, hq.x - 5.6 * k, hq.y, 2.6 * k, 2.8 * k, F.tone(fur, -0.15))
	F.ell(i, hq.x - 5.4 * k, hq.y, 1.4 * k, 1.6 * k, pale)
	F.ell(i, hq.x, hq.y, 6.0 * k, 5.6 * k, fur)
	F.ell(i, hq.x, hq.y - 3.6 * k, 4.4 * k, 2.2 * k, F.tone(fur, 0.16))
	F.ell(i, hq.x + 2.0 * k, hq.y + 0.4 * k, 3.9 * k, 3.7 * k, pale)
	F.ell(i, hq.x + 3.2 * k, hq.y + 2.8 * k, 2.8 * k, 2.0 * k, F.tone(pale, 0.12))
	F.line(i, hq + Vector2(-1, -5.4) * k, hq + Vector2(1.6, -8.0) * k, 1, dark)
	var eye := Color("20140e")
	for x: float in [0.8, 4.2]:
		var e := hq + Vector2(x, -0.4) * k
		if shut:
			F.box(i, int(e.x) - 1, int(e.y), 3, 1, dark)
		else:
			F.box(i, int(e.x), int(e.y) - 1, 2, 3, eye)
			F.px(i, int(e.x) + 1, int(e.y) - 1, Color.WHITE)
	if grin:
		F.box(i, int(hq.x + 1.6 * k), int(hq.y + 3.0 * k), 4, 2, Color("7a2a26"))
		F.box(i, int(hq.x + 1.6 * k), int(hq.y + 3.0 * k), 4, 1, Color("fff4e4"))
	else:
		F.box(i, int(hq.x + 2.2 * k), int(hq.y + 3.2 * k), 3, 1, dark)
	if lv == 3:
		# феска фокусника с кистью
		F.box(i, int(hq.x - 3), int(hq.y - 9.5 * k), 6, 5, Color("a8283c"))
		F.box(i, int(hq.x - 3), int(hq.y - 5.2 * k), 6, 1, Color("f0bc3c"))
		F.line(i, hq + Vector2(0, -9.5) * k, hq + Vector2(-5, -6) * k, 1, Color("f0bc3c"))
	return i


static func _limb(i: Image, a: Vector2, b: Vector2, k: float, fur: Color, paw: Color, bend: float) -> void:
	var m := a.lerp(b, 0.5) + Vector2(bend, 0.0) * k
	F.line(i, a, m, maxi(2, int(round(3.4 * k))), fur)
	F.line(i, m, b, maxi(2, int(round(2.8 * k))), fur)
	F.ell(i, b.x + 0.5, b.y, 2.0 * k, 1.6 * k, paw)


static func _falcon(lv: int, anim: String, f: int, n: int) -> Image:
	var i := F.blank(W, H)
	var a := TAU * f / n
	var back := Color("6a6f82") if lv < 3 else Color("e6e4e0")       # кречет белый
	var bar := Color("3c4052") if lv < 3 else Color("8a8c98")
	var chest := Color("f2e4cc")
	var foot := Color("f0b83a")
	var k: float = [0.8, 0.92, 1.04][lv - 1]
	if anim in ["walk", "run", "wind", "leap", "bite"]:
		# в воздухе: тело лежит, крылья машут
		var beat := sin(a) if anim in ["walk", "run"] else (0.9 if anim == "wind" else (-0.2 if anim == "leap" else sin(f * PI)))
		var body := Vector2(29, 25 - beat * 1.5)
		var dive := 0.5 if anim in ["leap", "bite"] else 0.0
		var ahead := Vector2.from_angle(dive)
		_wing(i, body + Vector2(1, -2), beat * 0.86, k, F.tone(back, -0.25), F.tone(bar, -0.2), -1.0)
		# хвост веером
		for m in 3:
			F.line(i, body - ahead * 6.0 * k, body - ahead * 15.0 * k + Vector2(0, (m - 1) * 2.2), 2, back if m != 1 else bar)
		F.line(i, body - ahead * 14.0 * k + Vector2(0, -2), body - ahead * 14.0 * k + Vector2(0, 3), 1, bar)
		for m in 7:
			var v := body + ahead * (m - 3.0) * 2.2 * k
			F.ell(i, v.x, v.y, 3.6 * k, 3.6 * k, back)
			F.ell(i, v.x, v.y + 1.8 * k, 3.0 * k, 2.2 * k, chest)
			if m % 2 == 0:
				F.px(i, int(v.x), int(v.y + 2.0 * k), bar)
		if anim in ["wind", "bite", "leap"]:
			for m in 2:
				F.line(i, body + Vector2(1 + m * 3, 3) * k, body + Vector2(5 + m * 3, 9) * k, 1, foot)
				F.box(i, int(body.x + (5 + m * 3) * k), int(body.y + 9 * k), 2, 2, foot)
		_beak(i, body + ahead * 9.0 * k + Vector2(0, -1.5), k, back, bar, chest, foot, lv, false)
		_wing(i, body + Vector2(-1, -1), beat, k, back, bar, 1.0)
		return i
	# сидит столбиком
	var low := 4.0 if anim in ["sleep", "down"] else 0.0
	var up := 1.5 * absf(sin(a)) if anim == "happy" else 0.0
	var c := Vector2(29, 32 + low * 0.7 - up + 0.4 * sin(a))
	for m in 3:
		F.line(i, c + Vector2(-3, 4) * k, c + Vector2(-9 + m, 12 - low) * k, 2, back if m != 1 else bar)
	if anim in ["bark", "happy"]:
		_wing(i, c + Vector2(-2, -3), 0.7 if f % 2 == 0 else 0.2, k * 0.8, F.tone(back, -0.2), bar, -1.0)
	for m in 9:
		var v := c + Vector2(0, (m - 4) * 1.7) * k
		var r := (5.4 - 0.16 * (m - 5) * (m - 5)) * k
		F.ell(i, v.x, v.y, r, 2.6 * k, back)
		F.ell(i, v.x + 1.8 * k, v.y, r * 0.72, 2.2 * k, chest)
	for m in 4:
		for x in 3:
			F.px(i, int(c.x + (x * 2.2 - 0.4 + (m % 2)) * k), int(c.y + (m * 2.8 - 3.0) * k), bar)
	# сложенное крыло
	for m in 8:
		var v := c + Vector2(-2.6 - m * 0.35, -4.0 + m * 1.9) * k
		F.ell(i, v.x, v.y, (3.0 - m * 0.2) * k, 2.0 * k, F.tone(back, -0.08))
	F.line(i, c + Vector2(-4, 2) * k, c + Vector2(-7, 11) * k, 1, bar)
	for m in 2:
		var x := c.x + (m * 4.0 - 1.0) * k
		F.line(i, Vector2(x, c.y + 7 * k), Vector2(x, GROUND - 1), 2, foot)
		F.box(i, int(x) - 1, int(GROUND) - 1, 4, 2, foot)
		F.box(i, int(x) - 1, int(GROUND) - 4, 3, 2, RANK[lv - 1])        # путцы
	F.ell(i, c.x + 4.5 * k, GROUND - 4.0, 1.4, 1.4, Color("ffd76a"))
	_beak(i, c + Vector2(1.5, -10.5 + low * 0.4) * k, k, back, bar, chest, foot, lv, anim in ["sleep", "down"] or f == 4)
	return i


static func _beak(i: Image, at: Vector2, k: float, back: Color, bar: Color, chest: Color, foot: Color, lv: int, shut: bool) -> void:
	F.ell(i, at.x, at.y, 4.6 * k, 4.4 * k, back)
	F.ell(i, at.x + 1.2 * k, at.y + 1.6 * k, 3.2 * k, 2.4 * k, chest)
	F.box(i, int(at.x + 1.0 * k), int(at.y + 0.6 * k), 2, int(4 * k), bar)      # соколиный ус
	F.box(i, int(at.x + 4.0 * k), int(at.y), 3, 2, foot)
	F.box(i, int(at.x + 5.6 * k), int(at.y + 1.6), 1, 2, Color("2a2230"))
	if shut:
		F.box(i, int(at.x + 0.6), int(at.y - 0.6), 3, 1, bar)
	else:
		F.box(i, int(at.x + 0.8), int(at.y - 1.6), 2, 2, Color("1c1420"))
		F.px(i, int(at.x + 1.8), int(at.y - 1.6), Color("ffe08a"))
	if lv == 3:
		F.line(i, at + Vector2(-3, -4) * k, at + Vector2(-6, -7) * k, 1, Color("c8352e"))


# крыло: плечо, кисть и пять маховых. beat 1 — вверх, −1 — вниз
static func _wing(i: Image, at: Vector2, beat: float, k: float, col: Color, bar: Color, side: float) -> void:
	var elbow := at + Vector2(-3.0, -7.0 * beat) * k
	var tip := elbow + Vector2(-7.0, -9.0 * beat + (2.0 if side < 0.0 else 0.0)) * k
	for m in 7:
		var t := m / 6.0
		var root := at.lerp(elbow, minf(1.0, t * 2.0)) if t < 0.5 else elbow.lerp(tip, (t - 0.5) * 2.0)
		var end := root + Vector2(-5.0 - 2.0 * t, 4.0 + 2.0 * absf(beat) - 3.0 * t) * k
		F.line(i, root, end, 3, F.tone(col, -0.05 * (m % 2)))
		F.px(i, int(end.x), int(end.y), bar)
	F.line(i, at, elbow, 3, F.tone(col, 0.12))
	F.line(i, elbow, tip, 2, F.tone(col, 0.12))
