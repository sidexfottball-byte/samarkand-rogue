extends RefCounted
# Ярусы подземелья не похожи друг на друга: у каждого пласта свой камень, цвет, вещи, препятствия и жители.
# Порядок: склепы, кяриз, логово дэва, рудник, паучьи ходы, чертог марида, соляные пещеры, огненная жила, снова дэв — и дальше по кругу, но злее.
# Здесь же колодец, разные сундуки (окованный, проклятый, оборотень) и кузнец Джура-уста: он ждёт на привале за хозяином логова (halt.gd).
# Предметы: tools/blender/props.py, третья партия. Чудища: depths.gd.
const TS := 48.0
const T := 32
const F := preload("res://fine.gd")
const M := preload("res://masonry.gd")
const Pix := preload("res://pix.gd")
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")
const Talk := preload("res://talk.gd")
const Masters := preload("res://masters.gd")
const Yard := preload("res://yard.gd")
const Depths := preload("res://depths.gd")
const Arenas := preload("res://arenas.gd")

const ORDER := ["crypt", "kariz", "mine", "webs", "salt", "ember"]
# who — кого здесь больше; new — кто главный на этом пласте и выйдет обязательно
const LIST := {
	"crypt": {"name": "Склепы под кладбищем", "look": "deep", "who": ["bones", "bones", "spark", "bat"], "new": "bat",
		"pal": {"c": ["0c1716", "2a4a40", "7d9a78", "e4ecc8"], "fog": "8fc0a0", "mist": [0.34, 0.34], "k": [0.78, 0.78], "mix": 0.0, "air": [1.30, 1.42, 1.14]}},
	"kariz": {"name": "Старый кяриз", "look": "deep_kariz", "who": ["bones", "spark", "beetle", "bat", "thug"], "new": "beetle",
		"pal": {"c": ["06141f", "0d4356", "3f97a0", "d2f2e6"], "fog": "7ad0d8", "mist": [0.40, 0.40], "k": [0.80, 0.80], "mix": 0.0, "air": [1.12, 1.40, 1.44]}},
	"mine": {"name": "Заброшенный рудник", "look": "deep_mine", "who": ["thug", "beetle", "calf", "ghoul", "bat"], "new": "ghoul",
		"pal": {"c": ["1a120c", "5a3c1e", "c08a44", "ffe6ac"], "fog": "e0b070", "mist": [0.20, 0.20], "k": [0.78, 0.78], "mix": 0.10, "air": [1.56, 1.24, 0.94]}},
	"webs": {"name": "Паучьи ходы", "look": "deep_webs", "who": ["spider", "bones", "bones", "drummer", "bat"], "new": "spider",
		"pal": {"c": ["120c1c", "3c2c4e", "8c7a9c", "ece2f4"], "fog": "b8a0d0", "mist": [0.36, 0.36], "k": [0.80, 0.80], "mix": 0.0, "air": [1.34, 1.22, 1.48]}},
	"salt": {"name": "Соляные пещеры", "look": "deep_salt", "who": ["ajina", "ghoul", "spark", "shield", "beetle"], "new": "ajina",
		"pal": {"c": ["101a34", "3f5a8c", "a4bcdc", "ffffff"], "fog": "cfe0ff", "mist": [0.26, 0.26], "k": [0.76, 0.76], "mix": 0.0, "air": [1.30, 1.38, 1.60]}},
	"ember": {"name": "Огненная жила", "look": "deep_ember", "who": ["spark", "calf", "beetle", "drummer", "bones", "golem"], "new": "drummer",
		"pal": {"c": ["16080c", "5c1c1c", "c0542c", "ffd48c"], "fog": "ff8a4a", "mist": [0.24, 0.24], "k": [0.82, 0.82], "mix": 0.0, "air": [1.66, 1.18, 1.00]}},
	"dev": {"name": "Логово дэва", "look": "deep_dev", "who": ["bones", "calf", "thug"], "new": "",
		"pal": {"c": ["1e0a10", "6a2420", "c8683a", "ffdc9c"], "fog": "ff9a5b", "mist": [0.24, 0.24], "k": [0.80, 0.80], "mix": 0.0, "air": [1.62, 1.22, 1.02]}},
	"marid": {"name": "Чертог марида", "look": "deep_marid", "who": ["spark", "bones", "ajina"], "new": "",
		"pal": {"c": ["071426", "0f4a66", "3fa0b4", "d6f6f4"], "fog": "7ad0e8", "mist": [0.36, 0.36], "k": [0.82, 0.82], "mix": 0.0, "air": [1.16, 1.40, 1.44]}},
	"ajdaha": {"name": "Гнездо Аждахи", "look": "deep_nest", "who": ["spider", "beetle"], "new": "",
		"pal": {"c": ["120a10", "4a2230", "c0602c", "ffdc8c"], "fog": "ff9040", "mist": [0.30, 0.30], "k": [0.80, 0.80], "mix": 0.0, "air": [1.60, 1.26, 1.04]}},
	"knight": {"name": "Зал четырёхрукого", "look": "deep_knight", "who": ["bones", "shield", "golem"], "new": "",
		"pal": {"c": ["0c0e18", "2c3450", "8a7a86", "ffd9a0"], "fog": "c08a70", "mist": [0.26, 0.26], "k": [0.80, 0.80], "mix": 0.0, "air": [1.36, 1.26, 1.30]}},
	"demon": {"name": "Зал алых нитей", "look": "deep_witch", "who": ["bones", "spark", "ajina"], "new": "",
		"pal": {"c": ["0e0814", "3a1c40", "a04a6a", "ffc8d0"], "fog": "c06080", "mist": [0.28, 0.28], "k": [0.80, 0.80], "mix": 0.0, "air": [1.42, 1.16, 1.36]}},
	"halt": {"name": "Привал: здесь безопасно", "look": "deep", "who": [], "new": "",
		"pal": {"c": ["1c100e", "5e3a2a", "c89a5c", "fff0c8"], "fog": "ffcf90", "mist": [0.12, 0.12], "k": [0.72, 0.72], "mix": 0.0, "air": [1.62, 1.40, 1.16]}},
}
const GOODS := {      # полки кузнеца: что, цена, подпись
	"heal": [26, "Горячий отвар"], "iron": [24, "2 слитка железа"], "picks": [20, "3 отмычки"], "rune": [85, "Руна"]}


const HOSTS := ["dev", "marid", "ajdaha", "knight", "demon"]      # хозяева третьего, шестого, девятого, двенадцатого и пятнадцатого ярусов


static func id_of(n: int) -> String:
	if n % 3 == 0:
		return HOSTS[(n / 3 - 1) % HOSTS.size()]
	return ORDER[(n - n / 3 - 1) % ORDER.size()]


static func at(n: int) -> Dictionary:
	return LIST[id_of(maxi(1, n))]


# ---------- кто выйдет ----------

# чем глубже, тем хитрее, а не толпой: главный житель пласта выходит всегда, остальные из своих
static func crowd(n: int, last: bool) -> Array:
	var d := at(n)
	var pool := []
	for k: String in d["who"]:
		if not Depths.FROM.has(k) or n >= int(Depths.FROM[k]):
			pool.append(k)
	if n >= 10:
		pool += ["ajina", "drummer", "spider"]
	var out := []
	var many := 2 + mini(3, n / 3 + randi() % 2)
	var star: String = d["new"]
	if star != "" and n >= int(Depths.FROM.get(star, 1)) and (last or randf() < 0.75):
		out.append(star)
	var once := {"calf": 1, "drummer": 1, "ajina": 1 if n < 10 else 2, "golem": 1, "spider": 2, "ghoul": 2}
	for tries in 40:
		if out.size() >= many:
			break
		var k: String = pool[randi() % pool.size()]
		if out.count(k) < int(once.get(k, 9)):
			out.append(k)
	if "drummer" in out and out.count("bones") == 0:
		out.append("bones")                 # барабанщику нужны слушатели
	if "bat" in out:
		out.append("bat")                   # мыши летают парами
	return out


# ---------- очертания комнат ----------

# что не вырублено: углы, выступы и столбы скалы посреди комнаты. Двери и путь к ним свободны
static func rocks(n: int, r: Dictionary) -> Array:
	var id := id_of(n)
	if r["kind"] == "boss" and id != "dev":
		return Arenas.rocks(id, r["box"])
	if id in ["crypt", "kariz", "marid"] or not r["kind"] in ["fight", "end", "start", "loot", "boss"]:
		return []
	var b: Rect2i = r["box"]
	var out := []
	var m := b.position + b.size / 2
	if r["kind"] == "boss":
		return [[b.position.x, b.end.y - 2, 2, 2], [b.end.x - 2, b.end.y - 2, 2, 2]]
	var how: int = randi() % 3
	if id in ["webs", "ember"] or how == 0:
		# срезанные нижние углы
		var w := 2 + randi() % 2
		out.append([b.position.x, b.end.y - 2, w, 2])
		if randf() < 0.7:
			out.append([b.end.x - w, b.end.y - 2, w, 2])
		if randf() < 0.6:
			out.append([b.position.x if randf() < 0.5 else b.end.x - 1, b.end.y - 3, 1, 1])
	if r["kind"] in ["fight", "end"] and b.size.x >= 13 and b.size.y >= 10 and (id in ["mine", "salt"] or how == 1):
		# столб невыбранной породы: за ним можно укрыться
		var left := randf() < 0.5
		out.append([m.x - 5 if left else m.x + 3, m.y + (1 if randf() < 0.5 else -2) + 1, 2, 1])
	return out


static func solid(list: Array, x: float, y: float) -> bool:
	for q in list:
		if Rect2(q[0], q[1], q[2], q[3]).grow(0.35).has_point(Vector2(x, y)):
			return true
	return false


# вода кяриза: жёлоб вдоль комнаты
static func streams(n: int, rooms: Array) -> Array:
	var out := []
	if not id_of(n) in ["kariz", "marid"]:
		return out
	for r in rooms:
		if not r["kind"] in ["fight", "end", "rune", "calm", "start"]:
			continue
		var b: Rect2i = r["box"]
		var y: int = b.position.y + b.size.y / 2 + 3
		if y < b.end.y - 1:
			out.append([b.position.x, y, b.size.x, 1])
	return out


# ---------- пол и стены ----------

static func paint(im: Image, lvl, id: String) -> void:
	var p: Dictionary = Pix.PAL[lvl.look]
	for y in lvl.H:
		for x in lvl.W:
			if lvl.is_floor(x, y):
				_tile(im, p, id, x, y)
	for r in lvl.rooms:
		var b := Rect2i(r[0], r[1], r[2], r[3])
		if b.size.x > 30 and id != "dev":
			Arenas.paint(im, lvl, id, b)
			continue
		match id:
			"mine": _rails(im, lvl, b)
			"ember": _cracks(im, lvl, b, Color("ff5a14"), Color("ffc050"), 5)
			"webs": _strands(im, lvl, b)
			"salt": _crust(im, lvl, b)
			"dev": _straw(im, lvl, b)
			"crypt": _graves(im, lvl, b)


static func _tile(im: Image, p: Dictionary, id: String, x: int, y: int) -> void:
	match id:
		"mine", "dev": F.clay(im, p, x, y)
		"marid": F.marble(im, p, x, y)
		"kariz": F.bricks(im, p, x, y, F.tone(p["trim"], 0.0), 0)
		"webs", "salt", "ember", "ajdaha": _raw(im, p, x, y)
		_: F.flagstones(im, p, x, y)


# дикая порода: крупные сколы без швов
static func _raw(im: Image, p: Dictionary, tx: int, ty: int) -> void:
	var x := tx * T
	var y := ty * T
	var b: Color = p["floor1"]
	for j in 8:
		for i in 8:
			var u := tx * 8 + i
			var v := ty * 8 + j
			var q := 0.55 * F.h((u + v / 3) / 5, (v - u / 4) / 4, 811) + 0.30 * F.h(u / 2, v / 2, 812) + 0.15 * F.h(u, v, 813)
			F.box(im, x + i * 4, y + j * 4, 4, 4, F.tone(b, (q - 0.5) * 0.62))
	for k in 4:
		if F.h(tx * 4 + k, ty, 814) < 0.5:
			var u := x + int(F.h(tx, ty * 4 + k, 815) * 22)
			var v := y + 4 + int(F.h(tx * 4 + k, ty * 3, 816) * 22)
			F.line(im, Vector2(u, v), Vector2(u + 5 + k * 2, v + 3 - k * 2), 1, F.tone(b, -0.34))
			F.line(im, Vector2(u, v + 1), Vector2(u + 5 + k * 2, v + 4 - k * 2), 1, F.tone(b, 0.24))
	if F.h(tx, ty, 817) < 0.4:
		F.pebble(im, x + 3 + int(F.h(tx, ty, 818) * 24), y + 5 + int(F.h(ty, tx, 819) * 22), F.tone(b, 0.12))


static func _on(lvl, x: float, y: float) -> bool:
	return lvl.is_floor(floori(x / T), floori(y / T))


# рельсы через комнату, со шпалами
static func _rails(im: Image, lvl, b: Rect2i) -> void:
	var y := (b.position.y + b.size.y / 2) * T + 20
	for x in range(b.position.x * T, b.end.x * T):
		if not _on(lvl, x, y):
			continue
		if posmod(x, 14) < 5:
			F.box(im, x, y - 4, 1, 26, F.tone(Color("6a4a30"), 0.12 if posmod(x, 14) == 0 else (F.h(x / 14, 3, 821) - 0.5) * 0.3))
		for q in [0, 16]:
			F.px(im, x, y + q - 1, Color("c8ccd8"))
			F.px(im, x, y + q, Color("8a8e9c"))
			F.px(im, x, y + q + 1, Color("3c3640"))


# светящиеся трещины
static func _cracks(im: Image, lvl, b: Rect2i, hot: Color, core: Color, n: int) -> void:
	for k in n:
		var at := Vector2(b.position.x + 1.0 + F.h(b.position.x + k, b.position.y, 831) * (b.size.x - 2.0), b.position.y + 1.2 + F.h(b.position.y, k, 832) * (b.size.y - 2.0)) * T
		var a := F.h(k, b.position.x, 833) * TAU
		for s in 7:
			var to := at + Vector2.from_angle(a) * (8.0 + F.h(k, s, 834) * 12.0) * Vector2(1.0, 0.7)
			if not _on(lvl, to.x, to.y) or not _on(lvl, at.x, at.y):
				break
			var w := 5 - s / 2
			F.line(im, at + Vector2(0, -1), to + Vector2(0, -1), w + 2, Color("1c0c10"))
			F.line(im, at, to, w, hot.darkened(0.15 * (s % 2)))
			F.line(im, at, to, maxi(1, w - 3), core)
			a += (F.h(s, k, 835) - 0.5) * 1.9
			at = to


# обрывки паутины по углам и на полу
static func _strands(im: Image, lvl, b: Rect2i) -> void:
	for c: Vector2 in [Vector2(b.position.x, b.position.y), Vector2(b.end.x, b.position.y), Vector2(b.position.x, b.end.y), Vector2(b.end.x, b.end.y)]:
		var o := c * T
		var inn := Vector2(1.0 if c.x == b.position.x else -1.0, 1.0 if c.y == b.position.y else -1.0)
		var tips := []
		for k in 6:
			var a := k * PI / 10.0
			var far := 66.0 + 26.0 * F.h(int(c.x), k, 841)
			tips.append(Vector2(cos(a) * inn.x, sin(a) * inn.y) * far)
			_silk(im, lvl, o, o + tips[k])
		for q: float in [0.35, 0.6, 0.86]:
			for k in 5:
				_silk(im, lvl, o + tips[k] * q, o + (tips[k] + tips[k + 1]) * 0.5 * q * 0.86)
				_silk(im, lvl, o + (tips[k] + tips[k + 1]) * 0.5 * q * 0.86, o + tips[k + 1] * q)


static func _silk(im: Image, lvl, a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b))
	for k in n + 1:
		var q := a.lerp(b, float(k) / maxf(1.0, n))
		if _on(lvl, q.x, q.y):
			var was := im.get_pixel(int(q.x), int(q.y))
			im.set_pixel(int(q.x), int(q.y), was.lerp(Color("f4f0fc"), 0.72))


# соль проступила пятнами
static func _crust(im: Image, lvl, b: Rect2i) -> void:
	for k in 9:
		var c := Vector2(b.position.x + F.h(k, b.position.x, 851) * b.size.x, b.position.y + F.h(b.position.y, k, 852) * b.size.y) * T
		var r := 14.0 + 26.0 * F.h(k, 7, 853)
		for y in range(int(c.y - r * 0.6), int(c.y + r * 0.6)):
			for x in range(int(c.x - r), int(c.x + r)):
				var d := Vector2((x - c.x) / r, (y - c.y) / (r * 0.6)).length() + 0.34 * (F.h(x / 3, y / 3, 854) - 0.5)
				if d < 0.92 and _on(lvl, x, y):
					im.set_pixel(x, y, im.get_pixel(x, y).lerp(Color("f6f8ff"), 0.62 if d < 0.6 else 0.34))


static func _straw(im: Image, lvl, b: Rect2i) -> void:
	for k in 130:
		var u := (b.position.x + F.h(k, b.position.x, 861) * b.size.x) * T
		var v := (b.position.y + F.h(b.position.y, k, 862) * b.size.y) * T
		var to := Vector2(u, v) + Vector2.from_angle(F.h(k, 3, 863) * TAU) * 8.0
		if _on(lvl, u, v) and _on(lvl, to.x, to.y):
			F.line(im, Vector2(u, v), to, 1, Color("d8b264") if k % 3 else Color("9a7434"))


# плиты старых могил в полу
static func _graves(im: Image, lvl, b: Rect2i) -> void:
	for k in 5:
		var x := int((b.position.x + 1 + F.h(k, b.position.x, 871) * (b.size.x - 3)) * T)
		var y := int((b.position.y + 1.5 + F.h(b.position.y, k, 872) * (b.size.y - 4)) * T)
		if not (_on(lvl, x, y) and _on(lvl, x + 40, y + 26)):
			continue
		var c: Color = F.tone(Pix.PAL["deep"]["hi"], -0.12 + 0.1 * F.h(k, 9, 873))
		F.box(im, x - 2, y - 2, 46, 30, Color("22202a"))
		F.box(im, x, y, 42, 26, c)
		F.box(im, x, y, 42, 1, F.tone(c, 0.35))
		F.box(im, x + 3, y + 3, 36, 20, F.tone(c, -0.14))
		F.box(im, x + 4, y + 4, 34, 18, F.tone(c, 0.04))
		for q in 3:
			F.box(im, x + 9, y + 8 + q * 4, 24 - q * 5, 1, F.tone(c, -0.4))


# стена пещеры: не кладка с окнами, а порода; у рудника — крепь
static func wall(im: Image, p: Dictionary, w: int, id: String, torch_xs: Array) -> void:
	if id in ["crypt", "kariz", "marid", "halt", "knight", "demon"]:
		M.wall_face(im, p, w, torch_xs, "girih")
		if id == "kariz":
			for k in w / 90:
				var x := 30 + k * 90 + int(F.h(k, 1, 881) * 30)
				F.ell(im, x, 44, 10, 10, Color("0a0f16"))
				F.ell(im, x, 44, 8, 8, Color("16303c"))
				F.box(im, x - 5, 48, 10, 16, Color("3f8ea0"))
				F.box(im, x - 3, 47, 2, 17, Color("a8e0e4"))
		return
	var a: Color = p["wall1"]
	var b: Color = p["wall2"]
	for y in 64:
		for x in w / 2:
			var u := x + int(3.0 * sin(y * 0.19 + x * 0.05))
			var q := 0.5 * F.h(u / 9, y / 11, 882) + 0.3 * F.h(u / 4, (y + u / 3) / 5, 883) + 0.2 * F.h(x, y / 2, 884)
			var c := F.tone(a.lerp(b, q), (q - 0.5) * 0.7 - 0.34 * clampf((y - 44) / 20.0, 0.0, 1.0) + 0.20 * clampf((10 - y) / 10.0, 0.0, 1.0))
			F.box(im, x * 2, y, 2, 1, c)
	for k in w / 22:
		var x := k * 22 + int(F.h(k, 2, 885) * 14)
		var h := 10 + int(F.h(k, 3, 886) * 30)
		F.line(im, Vector2(x, 6), Vector2(x + 5 - int(F.h(k, 4, 887) * 10), 6 + h), 1, F.tone(b, -0.5))
		F.line(im, Vector2(x + 1, 6), Vector2(x + 6 - int(F.h(k, 4, 887) * 10), 6 + h), 1, F.tone(a, 0.22))
	F.box(im, 0, 0, w, 2, F.tone(a, 0.34))
	F.box(im, 0, 61, w, 3, F.tone(b, -0.6))
	match id:
		"mine":
			F.box(im, 0, 7, w, 7, Color("7a5030"))
			F.box(im, 0, 7, w, 1, Color("a87848"))
			F.box(im, 0, 13, w, 1, Color("40281c"))
			for k in w / 76 + 1:
				F.box(im, k * 76 + 6, 3, 8, 59, Color("8a5a38"))
				F.box(im, k * 76 + 6, 3, 2, 59, Color("b07e4c"))
				F.box(im, k * 76 + 12, 3, 2, 59, Color("4a2e20"))
		"salt":
			for k in w / 26:
				var x := k * 26 + int(F.h(k, 5, 888) * 16)
				var h := 8 + int(F.h(k, 6, 889) * 18)
				for j in h:
					var q := maxi(1, int(5.0 * (1.0 - float(j) / h)))
					F.box(im, x - q / 2, 62 - j if k % 2 else 3 + j, q, 1, Color("dfeaff"))
					F.px(im, x - q / 2, 62 - j if k % 2 else 3 + j, Color.WHITE)
		"ember":
			for k in w / 58:
				var o := Vector2(k * 58 + F.h(k, 7, 890) * 30.0, 60)
				for s in 5:
					var to := o + Vector2((F.h(k, s, 891) - 0.5) * 16.0, -9.0 - F.h(s, k, 892) * 4.0)
					F.line(im, o, to, 3, Color("d8501c"))
					F.line(im, o, to, 1, Color("ffd070"))
					o = to
		"webs":
			for k in w / 54:
				var o := Vector2(k * 54 + F.h(k, 8, 893) * 20.0, 4)
				for s in 5:
					F.line(im, o, o + Vector2(-24 + s * 12, 34.0 - 5.0 * absf(s - 2)), 1, Color("cfc4dc"))
				for q in 3:
					for s in 4:
						F.line(im, o + Vector2(-24 + s * 12, 34.0 - 5.0 * absf(s - 2)) * (0.4 + q * 0.28), o + Vector2(-12 + s * 12, 34.0 - 5.0 * absf(s - 1)) * (0.4 + q * 0.28), 1, Color("cfc4dc"))


# вместо городских крыш над головой порода
static func roof(im: Image, lvl) -> void:
	var p: Dictionary = Pix.PAL[lvl.look]
	var b := F.tone(p["wall2"], -0.62)
	for y in lvl.H * 4:
		for x in lvl.W * 4:
			if not lvl.is_floor(x / 4, y / 4):
				F.box(im, x * 8, y * 8, 8, 8, F.tone(b, (0.6 * F.h(x / 3, y / 2, 895) + 0.4 * F.h(x, y, 896) - 0.5) * 0.34))


# ---------- вещи яруса ----------

static func _col(g, name: String, x: float, y: float, cols: Array, frame := 0, los := false, tall := 0.0) -> Dictionary:
	var p: Dictionary = g._prop(name, x, y, cols, los, "deco")
	p["draw"] = func(c, q):
		var mod := Color.WHITE
		if tall > 0.0 and g.hero.pos.y < q["pos"].y and g.hero.pos.y > q["pos"].y - tall and absf(g.hero.pos.x - q["pos"].x) < 34.0:
			mod.a = 0.45
		Pix.shadow(c, q["pos"] + Vector2(0, -3), 22.0, 0.42)
		Pix.spr(c, name, q["pos"], 3, frame, false, mod)
	return p


static func _shine(g, p: Dictionary, up: float, r: float, k: float, col: Color, beat := 0.0) -> void:
	p["glow"] = func(): return [p["pos"] + Vector2(0, -up), r, k + beat * sin(g.time * 7.0 + p["pos"].x), col]


static func crystal(g, x: float, y: float, k: int) -> void:
	var p := _col(g, "crystal", x, y, [[Vector2(0, -6), 14.0 if k != 1 else 9.0]], k, false, 50.0)
	_shine(g, p, 24.0, 150.0 if k != 1 else 90.0, 0.62, Color(0.80, 0.90, 1.0))


static func spike(g, x: float, y: float, k: int) -> void:
	var p := _col(g, "spike_rock", x, y, [[Vector2(0, -6), 17.0 if k == 0 else 13.0]], k, k == 0, 58.0)
	_shine(g, p, 20.0, 130.0, 0.62, Color(1.0, 0.56, 0.26), 0.07)


static func timber(g, x: float, y: float) -> void:
	var p := _col(g, "timber", x, y, [[Vector2(-28, -4), 7.0], [Vector2(28, -4), 7.0]], 0, false, 84.0)
	_shine(g, p, 62.0, 200.0, 0.72, Color(1.0, 0.74, 0.40), 0.05)


# вагонетка катится по рельсам туда и обратно: тот же каменный шар, только на колёсах
static func cart(g, b: Rect2i, y: float, every: float) -> void:
	var p := Tricks.ball(g, Vector2(b.position.x + 1.4, y), Vector2(b.end.x - 1.4, y), every)
	p["cart"] = true
	p["draw"] = func(c, q):
		Pix.shadow(c, q["pos"] + Vector2(0, -2), 28.0, 0.5)
		Pix.spr(c, "ore_cart", q["pos"] + Vector2(0, 8 + int(g.time * 16.0 + q["pos"].x * 0.1) % 2), 3)


# чем занята боевая комната на этом пласте. Вернёт «нет» — тогда ставит прежние заготовки deep.gd
static func shape(g, r: Dictionary, n: int) -> bool:
	var b: Rect2i = r["box"]
	var c := Vector2(b.position) + Vector2(b.size) * 0.5
	var how := randi() % 3
	match id_of(n):
		"crypt":
			if how == 0:
				return false
			for v: Vector2 in [Vector2(-3.6, -1.4), Vector2(3.4, -1.4), Vector2(-3.4, 2.2), Vector2(3.6, 2.3)]:
				_col(g, "slab_tomb", c.x + v.x, c.y + v.y, [[Vector2(-20, -8), 15.0], [Vector2(20, -8), 15.0], [Vector2(0, -8), 15.0]], int(randf() < 0.4))
			if how == 2:
				Tricks.fire(g, c.x, c.y + 0.2, 0.0, 3.0)
		"kariz":
			if how == 0:
				g.deep._pillar(g, c + Vector2(-3.2, -1.6))
				g.deep._pillar(g, c + Vector2(3.2, -1.6))
				Tricks.ball(g, Vector2(b.position.x + 1.4, c.y + 0.6), Vector2(b.end.x - 1.4, c.y + 0.6), 5.0)
			elif how == 1:
				for v: Vector2 in [Vector2(-4, 0.6), Vector2(0.2, -1.8), Vector2(4, 0.8)]:
					_col(g, "big_jug", c.x + v.x, c.y + v.y, g._circ(15), 1, false, 58.0)
			else:
				return false
		"mine":
			timber(g, c.x - 3.6, c.y - 1.8)
			timber(g, c.x + 3.6, c.y - 1.8)
			if how != 2:
				cart(g, b, floorf(c.y) + 1.05, 5.4)
			else:
				_col(g, "ore_cart", c.x + 1.8, c.y + 1.2, [[Vector2(-14, -8), 13.0], [Vector2(14, -8), 13.0]])
				g.torch.jar(g, c.x - 2.2, c.y + 1.6)
		"webs":
			for v: Vector2 in [Vector2(-4.2, -1.8), Vector2(4.0, -2.0), Vector2(4.4, 1.9), Vector2(-3.8, 2.0)]:
				if randf() < 0.75:
					_col(g, "cocoon", c.x + v.x, c.y + v.y, g._circ(14), int(randf() < 0.4), false, 56.0)
			for v: Vector2 in ([Vector2(-1.8, 0.9), Vector2(2.0, -0.8)] if how else [Vector2(0.2, 1.7)]):
				Depths.lay(Vector2(c.x + v.x, c.y + v.y) * TS)
		"salt":
			for v: Vector2 in [Vector2(-4.4, -1.8), Vector2(4.2, -1.6), Vector2(-3.4, 2.4), Vector2(3.8, 2.2)]:
				crystal(g, c.x + v.x + randf_range(-0.4, 0.4), c.y + v.y, randi() % 3)
			if how == 0:
				crystal(g, c.x, c.y - 0.6, 2)
		"ember":
			for v: Vector2 in [Vector2(-4.2, -1.7), Vector2(4.2, -1.7)]:
				spike(g, c.x + v.x, c.y + v.y, randi() % 2)
			if how == 0:
				for k in 5:
					Tricks.fire(g, c.x - 4.0 + k * 2.0, c.y + 0.6, k * 0.5, 2.8)
			elif how == 1:
				for v: Vector2 in [Vector2(-2.6, 1.6), Vector2(0.4, -0.8), Vector2(2.9, 1.9), Vector2(-0.4, 2.4)]:
					Tricks.coals(g, c.x + v.x, c.y + v.y)
			else:
				for k in 4:
					Tricks.fire(g, c.x + [-3.0, 3.0, 3.0, -3.0][k], c.y + [-0.6, -0.6, 2.2, 2.2][k], k * 0.65, 2.6)
				spike(g, c.x, c.y + 0.8, 0)
		_:
			return false
	return true


# мелочь по углам: чтобы пласт узнавался и в пустой комнате
static func trim(g, r: Dictionary, n: int) -> void:
	var b: Rect2i = r["box"]
	if r["kind"] == "boss" and id_of(n) != "dev":
		return
	if id_of(n) == "ember":
		# трещины в полу светят: те же места, что в _cracks
		for k in 5:
			var v := Vector2(b.position.x + 1.0 + F.h(b.position.x + k, b.position.y, 831) * (b.size.x - 2.0), b.position.y + 1.2 + F.h(b.position.y, k, 832) * (b.size.y - 2.0))
			var q: Dictionary = g._prop("lava", v.x, v.y, [], false, "deco")
			q["draw"] = func(_c, _q): pass
			q["glow"] = func(): return [q["pos"], 120.0, 0.72 + 0.10 * sin(g.time * 1.7 + k * 2.0), Color(1.0, 0.46, 0.18)]
	var spots := [Vector2(b.position.x + 1.0, b.end.y - 1.0), Vector2(b.end.x - 1.0, b.end.y - 1.1), Vector2(b.position.x + 3.1, b.position.y + 1.2), Vector2(b.end.x - 3.1, b.position.y + 1.2)]
	for v: Vector2 in spots:
		if randf() < 0.35 or g._prop_pen(v * TS, 26.0) > 0.0 or not g.lvl.is_floor(floori(v.x), floori(v.y)):
			continue
		match id_of(n):
			"crypt": g._prop("bones", v.x, v.y, [], false, "deco")
			"kariz", "marid": _col(g, "big_jug", v.x, v.y, g._circ(15), int(id_of(n) == "kariz" and randf() < 0.6), false, 58.0)
			"mine": _col(g, "bricks" if randf() < 0.3 else "ore_cart", v.x, v.y, [[Vector2(-12, -8), 13.0], [Vector2(12, -8), 13.0]])
			"webs": _col(g, "cocoon", v.x, v.y, g._circ(13), randi() % 2, false, 56.0)
			"salt": crystal(g, v.x, v.y, randi() % 2)
			"ember": spike(g, v.x, v.y, 1)
			"dev": g._prop("bones" if randf() < 0.5 else "hay", v.x, v.y, [], false, "deco")


# вещь попала в невыбранную породу: убрать
static func tidy(g) -> void:
	g.props = g.props.filter(func(p):
		if p["name"] in ["weak_wall", "spikes"] or p.has("bar"):
			return true
		var t: Vector2i = g.lvl.tile_of(p["pos"] + Vector2(0, -2))
		return g.lvl.is_floor(t.x, t.y))


# ---------- колодец ----------

static func well(g, x: float, y: float) -> void:
	var p := Places._use(g, "well", x, y, g._circ(26), "Колодец: напиться", _sip)
	p["name"] = "well"
	p["fresh"] = true
	_shine(g, p, 16.0, 120.0, 0.55, Color(0.55, 0.85, 1.0), 0.05)


static func _sip(g, p: Dictionary) -> void:
	if g.hero.eat_t > 0.0:
		return
	if not g.Needs.wants() and not p["fresh"]:
		g._say("Пить не хочется.", 2.0)
		return
	g.Needs.drink(g, "Студёная вода")
	if p["fresh"] and g.hero.hp < g.hero.max_hp:
		p["fresh"] = false            # первый глоток бодрит: одно сердце с колодца
		g.hero.hp += 1
		g._float("+1", g.hero.pos + Vector2(-8, -118), Color("ff9a9a"))


# ---------- сундуки ----------

# какой сундук выпадет: чем глубже, тем чаще непростой
static func box_kind(n: int, rich: int) -> String:
	if rich > 2:
		return "chest"
	var q := randf()
	if n >= 4 and q < 0.18:
		return "mimic"
	if n >= 2 and q < 0.42:
		return "chest_dark"
	if n >= 2 and q < 0.72:
		return "chest_iron"
	return "chest"


static func chest(g, x: float, y: float, label: String, value: int, rich: int, r = null) -> Dictionary:
	var n: int = g.deep.floor_n
	var kind := box_kind(n, rich) if r != null or rich > 2 else ("chest_iron" if n >= 2 and randf() < 0.5 else "chest")
	var p: Dictionary
	match kind:
		"chest_iron":
			p = Places._chest(g, x, y, "Окованный сундук" if r != null else label, value * 3 / 2, 4)
			p["name"] = "chest_iron"
		"chest_dark":
			p = Places._use(g, "chest_dark", x, y, g._circ(20), "Проклятый сундук: открыть", func(gm, q): _curse(gm, q, r))
			p["value"] = value * 2
			_shine(g, p, 16.0, 120.0, 0.55, Color(1.0, 0.36, 0.42), 0.10)
			p["draw"] = func(c, q):
				Pix.shadow(c, q["pos"] + Vector2(0, -3), 24.0, 0.4)
				Pix.spr(c, "chest_dark", q["pos"], 3, Pix.Props.lid(q, "chest_dark", g.time))
		"mimic":
			p = Places._use(g, "mimic", x, y, g._circ(20), "Взломать: Сундук", _wake)
			p["draw"] = func(c, q):
				Pix.shadow(c, q["pos"] + Vector2(0, -3), 24.0, 0.4)
				# если приглядеться, он то моргнёт, то вздохнёт
				var t := fmod(g.time + q["pos"].x, 5.0)
				var at: Vector2 = q["pos"] + Vector2(0, roundf(sin(g.time * 2.2)) if t < 2.2 else 0.0)
				Pix.spr(c, "mimic", at, 3, 1 if t > 4.55 or g.deep.Halt.has(g, "nose") else 0)
			return p
		_:
			p = Places._chest(g, x, y, label, value, 1 + rich)
	p["spill"] = rich
	p["sort"] = kind
	return p


# открыл проклятый: решётки падают, выходят те, кто его стерёг
static func _curse(g, p: Dictionary, r: Dictionary) -> void:
	if p["taken"]:
		return
	p["kind"] = "deco"
	p["label"] = ""
	g._open_chest(p)
	g._float("Сундук был проклят!", p["pos"] + Vector2(-86, -96), Color("ff8aa0"))
	g._sfx("jinn_laugh", p["pos"])
	g.shake = 0.4
	if r["step"] == "open" and Rect2(r["box"]).has_point(g.hero.pos / TS):
		r["waves"] = 1
		r["cursed"] = true
		g.deep._shut(g, r)


static func _wake(g, p: Dictionary) -> void:
	if p["taken"]:
		return
	p["taken"] = true
	p["gone"] = true
	p["cols"] = []
	g.props.erase(p)
	var e = g.deep.Foes.make(g, "mimic", p["pos"], g.deep.floor_n)
	g.deep.Foes._to(e, "wind")
	e.job["dir"] = (g.hero.pos - e.pos).normalized()
	g._float("Это не сундук!", p["pos"] + Vector2(-64, -100), Color("ffd08a"))
	g._sfx("roar", p["pos"], -8.0)


# что ещё лежит внутри, кроме монет и еды (spoils.gd зовёт после неё)
static func burst(g, p: Dictionary) -> void:
	var sort: String = p.get("sort", "chest")
	var at: Vector2 = p["pos"]
	var n: int = g.deep.floor_n
	var list := []
	match sort:
		"chest_iron": list = [["arm"], ["gem", "gem", "gem", "rune"], ["iron", "picks"]]
		"chest_dark": list = [["arm", "iron", "rune"], ["gem"], ["arm", "gem", "iron"]]
		"mimic": list = [["gem"], ["iron", "iron", "iron", "rune"], ["picks", "arm"]]
		_: list = [["iron", "picks", "stone", "gem", "herb"]]
	for one: Array in list:
		drop(g, at, one[randi() % one.size()], n)


static func drop(g, at: Vector2, what: String, n: int) -> void:
	var to: Vector2 = g.Spoils.spot(g, at)
	match what:
		"arm": g.Spoils.arm(g, at, n)
		"rune": g.runes.drop(g, to)
		"iron": Tricks.iron(g, to.x / TS - g.build_off.x, to.y / TS - g.build_off.y)
		"gem":
			var id: String = ["star_ruby", "star_dagger", "star_pearl", "star_rug"][randi() % 4]
			var p: Dictionary = g._prop("lagan", 0.0, 0.0, [], false, "loot", {"label": g.GOODS[id]["name"], "value": 0, "good": id, "time": 0.4, "vanish": true})
			p["pos"] = to
			p["name"] = g.GOODS[id]["spr"]
		"picks": _thing(g, to, "keyscroll", "Отмычки", func(gm): Yard.picks += 2; gm._float("+2 отмычки", gm.hero.pos + Vector2(-60, -100), Color("9fe0ff")))
		"stone": _thing(g, to, "bricks", "Тёсаный камень", func(gm): Yard.bag["stone"] = int(Yard.bag.get("stone", 0)) + 3; gm._float("+3 камня", gm.hero.pos + Vector2(-34, -100), Color("cfd8e8")))
		"herb": _thing(g, to, "urn", "Целебный кувшин", func(gm): gm.hero.hp = mini(gm.hero.max_hp, gm.hero.hp + 2); gm._float("+2", gm.hero.pos + Vector2(-10, -100), Color("ff9a9a")))


static func _thing(g, at: Vector2, spr: String, label: String, get: Callable) -> Dictionary:
	var p := Places._use(g, "find", 0.0, 0.0, [], "Взять: " + label, func(gm, q):
		q["taken"] = true
		q["gone"] = true
		gm.props.erase(q)
		gm._sfx("coin", null, -4.0)
		get.call(gm))
	p["pos"] = at
	p["draw"] = func(c, q):
		c.draw_circle(q["pos"] + Vector2(0, -6), 18.0, Color(1, 0.9, 0.5, 0.1 + 0.08 * sin(g.time * 5.0)))
		Pix.spr(c, spr, q["pos"], 2 if spr in ["bricks", "urn"] else 3)
	return p


# ---------- кузнец Джура-уста ----------

static func smith(g, r: Dictionary) -> void:
	var b: Rect2i = r["box"]
	var c := Vector2(b.position) + Vector2(b.size) * 0.5
	var fx: float = c.x - 0.2
	var fy: float = b.position.y + 2.7
	var f: Dictionary = g._prop("forge", fx, fy, [[Vector2(-34, -8), 20.0], [Vector2(30, 0), 20.0]], false, "deco", {"label": "", "hot": true})
	f["draw"] = func(cv, it): Masters._draw_forge(g, cv, it["pos"])
	f["glow"] = func(): return [f["pos"] + Vector2(-34, -20), 230.0, 0.95 + 0.08 * sin(g.time * 6.0), Color(1.0, 0.66, 0.32)]
	var p := Places._use(g, "smith_below", fx + 0.05, fy + 0.75, [[Vector2(0, -4), 12.0]], "Джура-уста: закалить и починить", _chat)
	p["draw"] = func(cv, q):
		var look: Vector2 = g.hero.pos - q["pos"]
		var near := look.length() < 190.0
		var beat := fmod(g.time, 1.1)
		if not near and beat < 0.12 and not q.get("rang", false):
			q["rang"] = true
			if look.length() < 700.0:
				g._sfx("anvil", q["pos"], -10.0)
				g.juice.sparks(q["pos"] + Vector2(26, -34), -1.2, 5, Color("ffc36a"), 0.7)
		elif beat > 0.5:
			q["rang"] = false
		Pix.shadow(cv, q["pos"] + Vector2(0, -3), 22.0, 0.45)
		g._spr_rig("smith", look.angle() if near else 0.35, "breathe" if near else "smooth_slash", int(g.time * 5.0) % 16 if near else int(beat / 1.1 * 24.0), q["pos"])
	# три полки: оружие, отвар и что нашлось
	var pool := ["iron", "picks", "rune"]
	_shelf(g, c.x - 3.0, c.y + 1.7, "arm")
	_shelf(g, c.x, c.y + 2.1, "heal")
	_shelf(g, c.x + 3.0, c.y + 1.7, pool[randi() % 3])


static func _shelf(g, x: float, y: float, what: String) -> void:
	var d := {"what": what}
	if what == "arm":
		var pool: Array = g.Spoils.RARE if g.deep.floor_n >= 5 or randf() < 0.5 else g.Spoils.ARMS
		d["wid"] = pool[randi() % pool.size()]
		d["price"] = 34 + 6 * mini(8, g.deep.floor_n)
		d["name"] = g.WEAPONS[d["wid"]]["name"]
	else:
		d["price"] = GOODS[what][0]
		d["name"] = GOODS[what][1]
		if what == "rune":
			var ids: Array = g.runes.offer(g, 1)
			if ids.is_empty():
				_shelf(g, x, y, "iron")        # все руны уже полны
				return
			d["rune"] = ids[0]
			d["name"] = "Руна: %s, %s" % [g.runes.LIST[ids[0]]["name"], g.runes.LIST[ids[0]]["tip"]]
	var p := Places._use(g, "deep_shelf", x, y, g._circ(17), "%s: %d монет" % [d["name"], d["price"]], _buy)
	p["ware"] = d
	p["draw"] = func(c, q): _draw_shelf(g, c, q)
	_shine(g, p, 26.0, 90.0, 0.5, Color(1.0, 0.86, 0.6))


static func _draw_shelf(g, c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"]
	var d: Dictionary = p["ware"]
	Pix.shadow(c, at + Vector2(0, -3), 24.0, 0.42)
	Pix.spr(c, "crate", at, 3)
	c.draw_rect(Rect2(at + Vector2(-22, -44), Vector2(44, 10)), Color("8a2432"))
	c.draw_rect(Rect2(at + Vector2(-22, -36), Vector2(44, 2)), Color("e6b048"))
	if p["taken"]:
		return
	var up := at + Vector2(0, -44.0 - 3.0 * sin(g.time * 2.4 + at.x))
	match d["what"]:
		"arm": Pix.weapon(c, g.Tiers.spr(g, d["wid"]), up + Vector2(-20, -4), -0.5, 3)
		"heal": Pix.spr(c, "kumgan", up, 2)
		"iron": Pix.spr(c, "ingots", up + Vector2(0, 4), 2)
		"picks": Pix.spr(c, "keyscroll", up, 3)
		"rune":
			c.draw_circle(up + Vector2(0, -14), 22.0, Color(g.runes.LIST[d["rune"]]["hue"], 0.18))
			Pix.spr(c, "rune_" + String(d["rune"]), up + Vector2(0, -2), 4)
	var ok: bool = g._means() >= int(d["price"])
	var tag := str(d["price"])
	c.draw_string(ThemeDB.fallback_font, at + Vector2(-20, 14), tag, HORIZONTAL_ALIGNMENT_CENTER, 34.0, 15, Color("ffe08a") if ok else Color("ff9a8a"))
	Pix.spr(c, "coin", at + Vector2(16, 14), 2)


static func _buy(g, p: Dictionary) -> void:
	var d: Dictionary = p["ware"]
	var h = g.hero
	if p["taken"]:
		return
	if g._means() < int(d["price"]):
		g._float("Нужно %d монет" % int(d["price"]), h.pos + Vector2(-60, -110), Color("ffb0a0"))
		return
	if d["what"] == "heal" and h.hp >= h.max_hp:
		g._float("Ты и так цел", h.pos + Vector2(-50, -110), Color("ffd08a"))
		return
	g._pay(int(d["price"]))
	p["taken"] = true
	p["kind"] = "deco"
	p["label"] = ""
	g._sfx("coins", null, 0.0)
	match d["what"]:
		"arm":
			var w: Dictionary = g.Spoils.arm(g, p["pos"], g.deep.floor_n)
			w["wid"] = d["wid"]
			w["dur"] = int(g.WEAPONS[d["wid"]]["max"])
			w["label"] = d["name"]
		"heal":
			h.hp = h.max_hp
			h.eat_t = 0.8
			g._float("Как заново родился", h.pos + Vector2(-70, -110), Color("ff9a9a"))
		"iron":
			g.smithy.bag += 2
			g._float("+2 железо", h.pos + Vector2(-40, -100), Color("cfe0f0"))
		"picks":
			Yard.picks += 3
			g._float("+3 отмычки", h.pos + Vector2(-60, -100), Color("9fe0ff"))
		"rune": g.runes.give(g, d["rune"])


static func _chat(g, p: Dictionary) -> void:
	var m := talk(g)
	Talk.open(g, null, "Джура-уста", "smith", m["line"], m["opts"])
	g.hero.face = (p["pos"] - g.hero.pos).angle()


# платят тем, что с собой: тайник отсюда далеко
static func talk(g, line := "", about := "") -> Dictionary:
	var h = g.hero
	var list: Array = g.smithy.own(g)
	var w: String = about if about in list else String(list[0])      # первым идёт то, что в руке
	var opts := []
	var step := int(g.smithy.temper.get(w, 0))
	if step < g.smithy.TOP:
		var iron: int = g.smithy.STEP_IRON[step]
		var price: int = g.smithy.STEP_COINS[step]
		var it := {"t": "Закалить: %s, ступень %d" % [String(g.runes.title(g, w)).to_lower(), step + 1], "sub": "%d монет, железо %d/%d" % [price, Masters._steel(g), iron], "act": func():
			g._pay(price)
			Masters._spend_iron(g, iron)
			g.smithy.temper[w] = step + 1
			g._sfx("quench", null, 0.0)
			g.runes.sync(g, true)
			return talk(g, "Готово. Удар стал сильнее, и слот под руну открыт.", w)}
		if Masters._steel(g) < iron:
			it["off"] = "Железа мало: нужно %d. Поищи рудные жилы на этом же ярусе." % iron
		elif g._means() < price:
			it["off"] = "Монет мало. В долг под землёй не дают."
		opts.append(it)
	if list.size() + g.Talents.suits(g).size() > 1:
		opts.append({"t": "Выбрать другую вещь", "act": func(): return Masters.Hone.choose(g, _show.bind(g), talk.bind(g))})
	var edge: Dictionary = g.Mettle.offer(g, 30.0)
	if not edge.is_empty():
		opts.append(_fix(edge["t"], edge["price"], g, edge["act"]))
	var torn: String = g.Suits.torn(g)
	if torn != "":
		opts.append(_fix("Починить: %s" % String(g.CLOTHES[torn]["name"]).to_lower(), g.Suits.mend_price(g, torn), g, func(): g.Suits.mend(g, torn)))
	opts.append({"t": "Что там, ниже?", "act": func(): return talk(g, below(g.deep.floor_n + 1))})
	opts.append({"t": "Уйти"})
	if line == "":
		line = "Наверху шумно, а тут железо поёт. Бери с полок, цена на ящике. Или давай сюда клинок."
	return {"line": line, "opts": opts}


static func _show(id: String, g) -> Dictionary:
	if g.Suits.KINDS.has(id):
		return Masters.Hone.suit(g, id, func(price, iron, done):
			g._pay(price)
			Masters._spend_iron(g, iron)
			done.call(), talk.bind(g), true)
	return talk(g, "", id)


static func _fix(text: String, price: int, g, what: Callable) -> Dictionary:
	var it := {"t": text, "sub": str(price), "act": func():
		g._pay(price)
		what.call()
		g._sfx("anvil", null, -2.0)
		return talk(g, "Держи, как новое.")}
	if g._means() < price:
		it["off"] = "Монет мало. В долг под землёй не дают."
	return it


static func below(n: int) -> String:
	if id_of(n) == "ajdaha":
		return "Ниже Аждаха, огненный змей. Чешую мечом не взять. Запрыгни ему на спину, когда проползает мимо, и бей в загривок."
	if id_of(n) == "knight":
		return "Ниже рыцарь о четырёх руках. Латы не пробить. Жди, пока промажет и застрянет, и лезь прямо на него."
	if id_of(n) == "demon":
		return "Ниже она сама, Нигора. Не стой под ней. Пролетит низко, хватай за хвост. А тени её режь по нитям."
	if id_of(n) == "marid":
		return "Ниже марид. Три раза наколдует и лезет в кувшин отдыхать. Вот по кувшину и бей."
	return "Ниже дэв. Сильный, да глупый: пусть врежется лбом или упадёт в яму. С такими и вино помогает."
