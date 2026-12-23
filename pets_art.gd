extends RefCounted
# Кошки и собаки. Каждый кадр собирается из позы: куда поставлены лапы, как согнута спина, что делает хвост.
# Имя картинки: pet:<dog|cat>:<ступень 1..3>:<движение>
const F := preload("res://fine.gd")
const More := preload("res://pets_more.gd")
const W := 60
const H := 48
const GROUND := 44.0
# сколько кадров в каждом движении
const FRAMES := {"idle": 6, "sit": 6, "walk": 8, "run": 8, "wind": 2, "leap": 3, "bite": 4, "bark": 2, "happy": 4, "down": 2, "sleep": 4}
const COAT := {
	"dog": {"fur": Color("b8703a"), "pale": Color("f3e6cc"), "dark": Color("6e3f22"), "eye": Color("2a1a12")},
	"cat": {"fur": Color("9a96a8"), "pale": Color("f4f0e8"), "dark": Color("5c5868"), "eye": Color("8cf0a0")},
}


static func make(name: String, frame: int) -> Image:
	var parts := name.split(":")
	if parts[1] in ["monkey", "falcon"]:
		return More.make(parts[1], int(parts[2]), parts[3], frame % int(FRAMES[parts[3]]), int(FRAMES[parts[3]]))
	return F.rim(_beast(parts[1], int(parts[2]), pose(parts[1], parts[3], frame % int(FRAMES[parts[3]]))))


# dy — спина вниз, nose — грудь выше таза, feet — [дальняя передняя, дальняя задняя, ближняя передняя, ближняя задняя]
static func pose(kind: String, anim: String, f: int) -> Dictionary:
	var p := {"dy": 0.0, "nose": 0.0, "head": Vector2.ZERO, "tail": 0.0, "mouth": 0, "shut": false, "feet": [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], "lie": false, "sit": false}
	var n: int = FRAMES[anim]
	var a := TAU * f / n
	match anim:
		"idle":
			p["dy"] = 0.6 * sin(a)
			p["head"] = Vector2(0, 0.7 * sin(a - 0.6))
			p["tail"] = 0.5 * sin(a * (2.0 if kind == "dog" else 1.0))
			p["mouth"] = 1 if kind == "dog" and f % 2 == 0 else 0
			p["shut"] = f == 4
		"sit":
			p["sit"] = true
			p["tail"] = 0.8 * sin(a * (2.0 if kind == "dog" else 1.0))
			p["head"] = Vector2(0, 0.6 * sin(a))
			p["shut"] = f == 3 or kind == "cat" and f == 4
			p["mouth"] = 1 if kind == "dog" and f < 3 else 0
		"walk":
			for k in 4:
				var q: float = a + [0.0, PI, PI, 0.0][k]
				p["feet"][k] = Vector2(cos(q) * 4.0, -maxf(0.0, sin(q)) * 2.6)
			p["dy"] = 0.6 * sin(a * 2.0)
			p["head"] = Vector2(0, 0.8 * sin(a * 2.0 + 0.8))
			p["tail"] = 0.35 * sin(a)
		"run":
			# галоп: сжался, вытянулся
			for k in 4:
				var q: float = a + [0.5, PI + 0.4, 0.0, PI][k]
				p["feet"][k] = Vector2(cos(q) * 9.0, -maxf(0.0, sin(q)) * 6.0 - 1.5 * maxf(0.0, sin(a)))
			p["dy"] = -2.0 * maxf(0.0, sin(a)) + 1.0
			p["nose"] = 2.6 * sin(a + 0.6)
			p["head"] = Vector2(1.5 * cos(a), 1.2 * sin(a + 1.4))
			p["tail"] = -0.5 + 0.35 * sin(a + 1.0)
			p["mouth"] = 1 if kind == "dog" else 0
		"wind":
			p["dy"] = 5.0 + 0.5 * f
			p["nose"] = -3.0
			p["head"] = Vector2(1.0, 4.0)
			p["feet"] = [Vector2(4, 0), Vector2(-1, 0), Vector2(5, 0), Vector2(1, 0)]
			p["tail"] = -0.9 + 0.5 * f
			p["mouth"] = 1
		"leap":
			p["dy"] = -3.0
			p["nose"] = [4.0, 1.0, -3.0][f]
			p["feet"] = [Vector2(11, -9 + f * 3), Vector2(-9, -3 - f * 2), Vector2(13, -7 + f * 3), Vector2(-12, -2 - f * 2)]
			p["head"] = Vector2(3, 0)
			p["tail"] = -0.8
			p["mouth"] = 2
		"bite":
			p["head"] = Vector2(3 + f % 2 * 2, 1 - f % 2 * 3)
			p["dy"] = 2.0
			p["mouth"] = 1 + f % 2
			p["tail"] = 0.7 * sin(f * 3.0)
			if kind == "cat":
				# удар лапой наотмашь
				p["nose"] = 3.0
				p["feet"][2] = [Vector2(5, -17), Vector2(13, -13), Vector2(14, -6), Vector2(8, -2)][f]
				p["feet"][0] = Vector2(4, -5)
			else:
				p["feet"] = [Vector2(3, 0), Vector2(-3, 0), Vector2(5, 0), Vector2(-4, 0)]
		"bark":
			p["head"] = Vector2(1, -3 if f == 0 else 1)
			p["mouth"] = 2 if f == 0 else 0
			p["nose"] = 2.0 if f == 0 else 0.0
			p["tail"] = 0.5
		"happy":
			p["nose"] = 7.0 * absf(sin(a * 0.5))
			p["feet"][0] = Vector2(4, -9.0 * absf(sin(a * 0.5)))
			p["feet"][2] = Vector2(6, -11.0 * absf(sin(a * 0.5)))
			p["tail"] = 0.9 * sin(f * PI + 0.5)
			p["mouth"] = 1
			p["shut"] = kind == "cat"
		"down":
			p["lie"] = true
			p["shut"] = true
			p["mouth"] = 1
			p["dy"] = 0.6 * f
		"sleep":
			p["lie"] = true
			p["shut"] = true
			p["dy"] = 0.7 * sin(a)
			p["tail"] = 0.6
	return p


static func _beast(kind: String, lv: int, p: Dictionary) -> Image:
	var i := F.blank(W, H)
	var dog := kind == "dog"
	var c: Dictionary = COAT[kind]
	var fur: Color = c["fur"]
	var k: float = [0.82, 1.0, 1.14][lv - 1] if dog else [0.74, 0.86, 0.96][lv - 1]
	var at := func(x: float, y: float) -> Vector2: return Vector2(29.0 + (x - 29.0) * k, GROUND + (y - GROUND) * k)
	var fat := 1.0 if dog else 0.82
	var tall := 0.0 if dog else 2.0
	var hip := Vector2(18, 28 + tall + p["dy"] + p["nose"] * 0.4)
	var chest := Vector2(34, 27 + tall + p["dy"] - p["nose"])
	if p["sit"]:
		hip = Vector2(20, 36)
		chest = Vector2(31, 26 + tall)
	elif p["lie"]:
		hip = Vector2(18, 38.5 + p["dy"] * 0.4)
		chest = Vector2(33, 38 + p["dy"] * 0.4)
	# хвост
	var tail: Array = []
	var way := (-2.25 if dog else -2.0) + float(p["tail"]) * 0.6
	var tip: Vector2 = hip + Vector2(-5, -3)
	if p["lie"]:
		way = 2.6
	for n in (8 if dog else 12):
		tail.append(tip)
		tip += Vector2.from_angle(way) * (2.0 if dog else 2.1)
		way += (0.42 if dog else (0.16 if n < 6 else 0.5 * signf(float(p["tail"]) + 0.01))) * (0.4 if p["lie"] else 1.0)
	for n in tail.size():
		var w := (2.6 if dog else 1.9) * (1.0 - 0.05 * n) * k
		var hue := F.tone(fur, -0.05)
		if not dog and n % 3 == 2:
			hue = c["dark"]
		elif n > tail.size() - 3:
			hue = c["pale"]
		F.ell(i, at.call(tail[n].x, tail[n].y).x, at.call(tail[n].x, tail[n].y).y, w, w, hue)
	# дальние лапы, туловище, ближние лапы
	_leg(i, at, p, 0, chest + Vector2(1, 3), 37.0, F.tone(fur, -0.32), F.tone(c["pale"], -0.3), true, k, fat)
	_leg(i, at, p, 1, hip + Vector2(3, 2), 21.0, F.tone(fur, -0.32), F.tone(c["pale"], -0.3), false, k, fat)
	for n in 13:
		var t := n / 12.0
		var v: Vector2 = hip.lerp(chest, t)
		# грудь глубже, живот подтянут
		var r := (6.4 + 1.6 * t - 1.5 * sin(t * PI)) * fat
		v.y -= 0.8 * sin(t * PI)
		var q: Vector2 = at.call(v.x, v.y)
		F.ell(i, q.x, q.y, r * k, r * k, fur)
	for n in 13:
		var t := n / 12.0
		var v: Vector2 = hip.lerp(chest, t)
		var q: Vector2 = at.call(v.x, v.y - 2.9 * fat)
		F.ell(i, q.x, q.y, 4.6 * k * fat, 2.6 * k * fat, F.tone(fur, 0.17))
		q = at.call(v.x, v.y + 4.6 * fat)
		F.ell(i, q.x, q.y, 3.4 * k * fat, 1.5 * k * fat, F.tone(fur, -0.2) if t < 0.62 else c["pale"])
	# рисунок шерсти
	for n in 4:
		var v: Vector2 = hip.lerp(chest, 0.12 + n * 0.23)
		var q: Vector2 = at.call(v.x, v.y - 5.4 * fat)
		if dog:
			if n < 2:
				F.ell(i, q.x + 2, q.y + 2, 3.4 * k, 2.2 * k, F.tone(c["dark"], 0.1))
		else:
			F.line(i, q, q + Vector2(-1.0, 5.5 * k), 1, c["dark"])
	if lv == 3:
		_blanket(i, at, hip, chest, dog)
	_leg(i, at, p, 2, chest + Vector2(-1, 3), 34.0, fur, c["pale"], true, k, fat)
	_leg(i, at, p, 3, hip + Vector2(0, 2), 17.0, F.tone(fur, 0.03), c["pale"], false, k, fat)
	# шея и голова
	var head: Vector2 = chest + (Vector2(9, -10) if dog else Vector2(7, -9)) + p["head"]
	if p["lie"]:
		head = chest + Vector2(10, 0.5)
	elif p["sit"]:
		head = chest + Vector2(6, -10) + p["head"]
	var hq: Vector2 = at.call(head.x, head.y)
	var cq: Vector2 = at.call(chest.x + 1, chest.y - 1)
	F.line(i, cq, hq, int(round((8.0 if dog else 6.0) * k)), fur)
	F.line(i, cq + Vector2(2, 2) * k, hq + Vector2(1, 4) * k, int(round(4.0 * k)), c["pale"])
	var neck := cq.lerp(hq, 0.5)
	_collar(i, neck, (hq - cq).angle(), k, lv)
	if dog:
		_dog_head(i, hq, k, c, p, lv)
	else:
		_cat_head(i, hq, k, c, p)
	return i


static func _leg(i: Image, at: Callable, p: Dictionary, n: int, top: Vector2, x: float, fur: Color, paw: Color, front: bool, k: float, fat: float) -> void:
	var foot := Vector2(x, GROUND - 1.0) + (p["feet"][n] as Vector2)
	var knee := top.lerp(foot, 0.52) + Vector2(1.2 if front else -2.6, 0)
	if p["sit"]:
		foot = Vector2(33 + n * 1.2, GROUND - 1.0) if front else Vector2(26 + n * 0.8, GROUND - 1.0)
		knee = top.lerp(foot, 0.5) + (Vector2(0.6, 0) if front else Vector2(2.5, -3))
	elif p["lie"]:
		foot = Vector2(43 - n * 1.5, GROUND - 1.0) if front else Vector2(24 - n * 0.8, GROUND - 1.0)
		knee = top.lerp(foot, 0.5) + Vector2(0, 1.5)
	var a: Vector2 = at.call(top.x, top.y)
	var b: Vector2 = at.call(knee.x, knee.y)
	var c: Vector2 = at.call(foot.x, foot.y)
	if not front:
		# бедро
		F.ell(i, a.x, a.y + 1.0, 4.6 * k * fat, 5.4 * k * fat, F.tone(fur, 0.05))
	F.line(i, a, b, maxi(2, int(round(5.0 * k * fat))), fur)
	F.line(i, b, c, maxi(2, int(round(3.4 * k * fat))), fur)
	F.line(i, a + Vector2(-1, 0), b + Vector2(-1, 0), 1, F.tone(fur, 0.2))
	F.ell(i, c.x + 1.0, c.y, 2.8 * k * fat, 1.7 * k, paw)
	F.box(i, int(c.x + 1.0), int(c.y), 1, 1, F.tone(paw, -0.35))


# ступень видно по ошейнику: красный с бубенцом, серебряный, золотой
static func _collar(i: Image, at: Vector2, ang: float, k: float, lv: int) -> void:
	var hue: Color = [Color("c8352e"), Color("c4d2de"), Color("f0bc3c")][lv - 1]
	var side := Vector2.from_angle(ang + PI / 2.0) * 4.4 * k
	F.line(i, at - side, at + side, 3, hue)
	F.line(i, at - side, at, 1, F.tone(hue, 0.35))
	var bell := at + side * (1.25 if side.y > 0.0 else -1.25)
	F.ell(i, bell.x, bell.y, 1.9, 1.9, Color("ffd76a") if lv < 3 else Color("38c0c8"))
	if lv > 1:
		for n: float in [-0.6, 0.0, 0.6]:
			F.px(i, int(at.x + side.x * n), int(at.y + side.y * n), Color("fff8e0"))


# третья ступень носит вышитую попону
static func _blanket(i: Image, at: Callable, hip: Vector2, chest: Vector2, dog: bool) -> void:
	var red := Color("a8283c")
	for n in 15:
		var v: Vector2 = hip.lerp(chest, 0.16 + n * 0.045)
		var q: Vector2 = at.call(v.x, v.y - (7.4 if dog else 6.0))
		var long := 10 if dog else 8
		F.box(i, int(q.x), int(q.y), 2, long, red)
		F.box(i, int(q.x), int(q.y), 2, 1, F.tone(red, 0.3))
		F.box(i, int(q.x), int(q.y) + long - 1, 2, 2, Color("f0bc3c") if n % 2 else Color("2f8f9a"))
		if n in [4, 10]:
			F.ell(i, q.x, q.y + long * 0.5, 2.0, 2.0, Color("f4e6c0"))
			F.px(i, int(q.x), int(q.y + long * 0.5), Color("2f8f9a"))


static func _dog_head(i: Image, h: Vector2, k: float, c: Dictionary, p: Dictionary, lv: int) -> void:
	var fur: Color = c["fur"]
	var open: int = p["mouth"]
	# нижняя челюсть и язык
	if open > 0:
		F.box(i, int(h.x + 3 * k), int(h.y + 3 * k), int(6 * k), 2 + open, Color("4a1218"))
		F.box(i, int(h.x + 3 * k), int(h.y + 4 * k) + open, int(6 * k), 2, F.tone(c["pale"], -0.15))
		if open == 1:
			F.box(i, int(h.x + 6 * k), int(h.y + 4 * k), 2, 4, Color("ee7a86"))
	F.ell(i, h.x, h.y, 6.4 * k, 5.8 * k, fur)
	F.ell(i, h.x - 1, h.y - 2 * k, 4.6 * k, 2.8 * k, F.tone(fur, 0.17))
	# белая проточина и морда
	F.box(i, int(h.x + 2 * k), int(h.y - 5 * k), 2, int(6 * k), c["pale"])
	F.box(i, int(h.x + 3 * k), int(h.y - 1 * k), int(8 * k), int(4 * k), c["pale"])
	F.box(i, int(h.x + 4 * k), int(h.y - 2 * k), int(6 * k), 1, F.tone(c["pale"], 0.1))
	F.box(i, int(h.x + 3 * k), int(h.y + 3 * k) - 1, int(8 * k), 1, F.tone(c["pale"], -0.3))
	F.box(i, int(h.x + 10 * k), int(h.y - 2 * k), 3, 3, F.INK)
	F.px(i, int(h.x + 10 * k), int(h.y - 2 * k), Color("8a8494"))
	if open == 2:
		F.box(i, int(h.x + 5 * k), int(h.y + 3 * k), 1, 2, Color("fffaf0"))
		F.box(i, int(h.x + 8 * k), int(h.y + 3 * k), 1, 2, Color("fffaf0"))
	_eye(i, Vector2(h.x + 1.0 * k, h.y - 2.0 * k), p["shut"], Color("2a1a12"), false)
	# ухо: у щенка висит, у волкодава стоит коротким
	if lv < 3:
		F.ell(i, h.x - 3.6 * k, h.y - 0.4 * k, 2.6 * k, 4.6 * k, c["dark"])
		F.ell(i, h.x - 4.2 * k, h.y - 2.0 * k, 1.6 * k, 2.4 * k, F.tone(c["dark"], 0.2))
	else:
		F.line(i, h + Vector2(-3, -3) * k, h + Vector2(-6, -7) * k, 4, c["dark"])
		F.line(i, h + Vector2(0, -4) * k, h + Vector2(-1, -8) * k, 3, F.tone(c["dark"], 0.15))


static func _cat_head(i: Image, h: Vector2, k: float, c: Dictionary, p: Dictionary) -> void:
	var fur: Color = c["fur"]
	for q: Array in [[-4.6, -0.12], [3.2, 0.05]]:
		# ушко уголком
		for n in 5:
			var w := maxi(1, int(round((5.6 - n * 1.2) * k)))
			F.box(i, int(h.x + q[0] * k - w * 0.5), int(h.y - (4.4 + n) * k), w, 2, F.tone(fur, q[1]))
		F.box(i, int(h.x + q[0] * k), int(h.y - 6.6 * k), 1, 2, Color("ee9aa4"))
	F.ell(i, h.x, h.y, 7.4 * k, 6.2 * k, fur)
	F.ell(i, h.x - 1, h.y - 2.4 * k, 5.0 * k, 2.6 * k, F.tone(fur, 0.17))
	for n in 3:
		F.box(i, int(h.x - 2 * k + n * 2.4 * k), int(h.y - 6 * k), 1, int(3 * k), c["dark"])
	F.ell(i, h.x + 3.4 * k, h.y + 2.4 * k, 3.6 * k, 2.6 * k, c["pale"])
	var open: int = p["mouth"]
	if open > 0:
		F.box(i, int(h.x + 3 * k), int(h.y + 3 * k), int(3 * k), 1 + open, Color("5a1420"))
		F.px(i, int(h.x + 3 * k), int(h.y + 3 * k), Color("fffaf0"))
	F.box(i, int(h.x + 4.6 * k), int(h.y + 0.6 * k), 2, 2, Color("e8828e"))
	_eye(i, Vector2(h.x + 0.2 * k, h.y - 1.4 * k), p["shut"], c["eye"], true)
	_eye(i, Vector2(h.x + 5.0 * k, h.y - 1.4 * k), p["shut"], c["eye"], true)
	for n in 2:
		F.box(i, int(h.x - 3.4 * k), int(h.y + (1.6 + n * 1.8) * k), int(2.6 * k), 1, F.tone(c["pale"], -0.12))


static func _eye(i: Image, at: Vector2, shut: bool, hue: Color, cat: bool) -> void:
	if shut:
		F.box(i, int(at.x), int(at.y) + 1, 3, 1, F.INK)
		return
	F.box(i, int(at.x), int(at.y), 3 if cat else 2, 3, hue)
	if cat:
		F.box(i, int(at.x) + 1, int(at.y), 1, 3, F.INK)
	F.px(i, int(at.x), int(at.y), Color("fffaf0"))
