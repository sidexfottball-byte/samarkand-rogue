extends RefCounted
# Фасады улиц из Blender (tools/blender/houses.py). Картинка ложится в рисунок пола один раз, поверх живут окна, фонари, дым и пар.
const Info = preload("res://art/houses/info.gd")
const Hero3D = preload("res://hero3d.gd")
const W := 128
const H := 134
const FOOT := H - 5                  # строка картинки, где стена встаёт на мостовую
# какие дома стоят в каком месте: чем чаще вид в списке, тем его больше
const LAND := {
	"road": ["poor", "balahana", "town", "poor", "balahana", "rich", "poor", "tea", "bath"],
	"nook": ["poor", "balahana", "poor", "town"], "sl": ["poor", "poor", "poor", "balahana"], "vl": ["poor", "poor", "balahana"],
	"rc": ["rich", "rich", "balahana", "rich", "town"], "cr": ["town", "poor", "balahana", "town"], "cv": ["town", "tea", "town"], "hm": ["town", "balahana", "tea", "rich"],
	"tea": ["tea"], "market": ["town", "balahana", "tea", "town", "bath"], "square": ["town", "balahana", "rich", "bath", "tea"], "": ["town", "balahana", "poor", "rich", "tea", "town", "bath"]}
# большие здания поверх стены: место в клетках и размер картинки (их ставит Tricks.wonder)
const BIG := {"bibi": [32.0, 3.9, 300, 214], "craft": [30.0, 4.9, 250, 150], "oldgrave": [51.5, 5.9, 196, 170], "gur": [32.0, 5.2, 268, 226], "observatory": [32.0, 3.9, 272, 168], "rich": [32.0, 4.9, 256, 134], "slums": [39.0, 3.9, 172, 150], "village": [31.5, 5.0, 172, 150]}
static var sheets := {}              # вид → [картинка для пола, текстура для ночных огней]


static func have() -> bool:
	return Hero3D.on and not sheet("town").is_empty()


static func sheet(kind: String) -> Array:
	if not sheets.has(kind):
		var im := Hero3D._read("res://art/houses/%s.webp" % kind, true)
		sheets[kind] = [] if im == null else [im, ImageTexture.create_from_image(im.get_region(Rect2i(W * 2, 0, W, im.get_height())))]
	return sheets[kind]


# вид дома по месту; соседи в одном ряду не повторяются, чайхана и баня в ряду одна
static func pick(room: String, n: int, row: Array) -> Dictionary:
	var land: Array = LAND.get(room, LAND.get(room.get_slice("_", 0), LAND[""]))
	var out := {}
	for k in 7:
		var kind: String = land[posmod(n / 3 + k, land.size())]
		var v: int = posmod(n / 7 + k, Info.ALL[kind].size())
		out = {"kind": kind, "v": v}
		if row.is_empty() or not (row.back()["kind"] == kind and row.back()["v"] == v) and not (kind in ["tea", "bath"] and row.any(func(o): return o["kind"] == kind)):
			break
	out["pic"] = "%s%d" % [out["kind"], out["v"]]
	out["door"] = Info.ALL[out["kind"]][out["v"]]["door"]
	out["high"] = out["kind"] in ["town", "balahana", "rich"]
	return out


static func bake(im: Image, f: Dictionary) -> void:
	im.blend_rect(sheet(f["kind"])[0], Rect2i(0, f["v"] * H, W, H), Vector2i(f["p"].x * 2, f["p"].y * 2 - FOOT))


static func snow(im: Image, f: Dictionary) -> void:
	im.blend_rect(sheet(f["kind"])[0], Rect2i(0, f["v"] * H, W, 40), Vector2i(f["p"].x * 2, f["p"].y * 2 - FOOT))      # верх дома снова поверх снега на стене
	im.blend_rect(sheet(f["kind"])[0], Rect2i(W, f["v"] * H, W, H), Vector2i(f["p"].x * 2, f["p"].y * 2 - FOOT))


# середина нарисованной двери у самой стены, в точках мира
static func door(f: Dictionary) -> Vector2:
	return Vector2(f["p"]) * 3.0 + Vector2(f["door"] * 1.5, 0)


# здесь на фасаде уже есть своя дверь
static func painted(fronts: Array, at: Vector2) -> bool:
	return fronts.any(func(f): return f.has("door") and door(f).distance_to(at) < 6.0)


# проём, где стоит дверь, и два соседних: сюда игра ставит вход и лестницу
static func bays(f: Dictionary) -> Array:
	var out := [38.0, 95.0, 152.0]
	if f.has("door"):
		var d := float(f["door"]) * 1.5
		var k := 0
		for j in 3:
			if absf(out[j] - d) < absf(out[k] - d):
				k = j
		out[k] = d
	return out


# где на этом доме висеть факелу, в точках мелкого рисунка от левого края карты
static func sconces(f: Dictionary) -> Array:
	var x0: int = f["p"].x * 2
	return (Info.ALL[f["kind"]][f["v"]]["torch"] if f.has("pic") else [44, 82]).map(func(x): return x0 + int(x))


static func draw(c, f: Dictionary, a) -> void:
	var base := Vector2(f["p"]) * 3.0
	var inf: Dictionary = Info.ALL[f["kind"]][f["v"]]
	var n: int = f["seed"]
	var night: float = 1.0 - a.sun
	if night > 0.02:
		var tex: Texture2D = sheet(f["kind"])[1]
		var wins: Array = inf["win"]
		for j in wins.size():
			if (n + j) % 3 == 0 and wins.size() > 1:
				continue                       # здесь спят
			var at := Vector2(wins[j][0], FOOT - wins[j][1])
			var shine: float = night * (0.80 + 0.07 * sin(3 * a.elapsed + n + j * 2))
			var r := Rect2(clampf(at.x - 14, 0, W - 28), at.y - 20, 28, 40)
			c.draw_texture_rect_region(tex, Rect2(base + Vector2(r.position.x, r.position.y - FOOT) * 1.5, r.size * 1.5), Rect2(r.position + Vector2(0, f["v"] * H), r.size), Color(1, 1, 1, shine))
			var p := base + Vector2(at.x, at.y - FOOT) * 1.5
			for k in 3:
				c.draw_circle(p, 18 + k * 9, Color(1, 0.5, 0.17, shine * 0.075))
		var from: Vector2 = door(f) - Vector2(0, 2)
		c.draw_polygon(PackedVector2Array([from - Vector2(14, 0), from + Vector2(14, 0), from + Vector2(40, 62), from + Vector2(-40, 62)]), PackedColorArray([Color(1, 0.62, 0.21, 0.17 * night), Color(1, 0.62, 0.21, 0.17 * night), Color.TRANSPARENT, Color.TRANSPARENT]))
		if f["kind"] in ["tea", "bath"]:       # фонарики чайханы и глазки в куполах бани горят все сразу
			var y0 := 60 if f["kind"] == "tea" else 0
			var band := 40 if f["kind"] == "tea" else 52
			c.draw_texture_rect_region(tex, Rect2(base + Vector2(0, y0 - FOOT) * 1.5, Vector2(W, band) * 1.5), Rect2(0, f["v"] * H + y0, W, band), Color(1, 1, 1, night * (0.85 + 0.08 * sin(a.elapsed * 2.3 + n))))
	if inf["smoke"].is_empty():
		return
	var steam: bool = f["kind"] != "town"
	if preload("res://props.gd").has("puff"):
		preload("res://motes.gd").plume(c, base + Vector2(inf["smoke"][0], -inf["smoke"][1]) * 1.5, 4 if f["kind"] == "tea" else 6, 36.0 if f["kind"] == "tea" else 88.0, 12.0 if f["kind"] == "tea" else 20.0, Color(0.96, 0.95, 0.94, 0.44) if steam else Color(0.80, 0.73, 0.70, 0.46), a.wind, 0.36 if steam else 0.24)
		return
	for k in (5 if f["kind"] == "tea" else 7):
		var t := fposmod(a.elapsed * (0.42 if steam else 0.30) + k / 7.0 + n * 0.13, 1.0)
		var big: float = 0.5 if f["kind"] == "tea" else 1.0
		var p := base + Vector2(inf["smoke"][0], -inf["smoke"][1]) * 1.5 + Vector2(t * (a.wind * 21 + 14) + sin(t * 9 + n) * 5, -66 * t) * big
		c.draw_rect(Rect2((p / 1.5).round() * 1.5, (Vector2(6 + 9 * t, 5 + 7 * t) * big).round() * 1.5), Color(0.96, 0.95, 0.94, (1 - t) * 0.30) if steam else Color(0.95, 0.87, 0.77, (1 - t) * 0.26))


# ---------- лавки ----------
const SOFT := ["atlas", "suzani", "gilam", "karakul", "sobol", "star_rug", "star_fur"]
const FRUIT := ["melon", "grapes"]
static var _stalls := {}


static func _shop(name: String) -> Image:
	if not _stalls.has(name):
		_stalls[name] = Hero3D._read("res://art/stalls/%s.webp" % name, true)
	return _stalls[name]


# какой картинкой рисовать лавку: ряд по товару (0 фрукты, 1 ткани, 2 оружие, 3 съестное, 4 медь), краска по месту. −1: по-старому
static func stall(p: Dictionary, dye: int) -> int:
	if not Hero3D.on or _shop("stalls") == null:
		return -1
	if p.has("shut"):          # траур или накрыто до утра (mourn.gd)
		return 28 + int(p["shut"])
	if not p.has("row"):
		var votes := [0.0, 0.0, 0.0, 0.0, 0.0]
		var all: Array = p.get("def", {}).get("goods", p.get("goods", []))
		for id: String in all:
			var kind: String = load("res://game.gd").GOODS[id]["kind"]
			votes[1 if id in SOFT else (0 if id in FRUIT else (2 if kind in ["weapon", "armor"] else (3 if kind == "food" or id in ["spice", "chai"] else 4)))] += 1.0
		var label := String(p.get("label", "")).to_lower()
		p["row"] = votes.find(votes.max()) if not all.is_empty() else (1 if "шёлк" in label else (4 if "менял" in label else 0))
	return 8 + int(p["row"]) * 4 + posmod(dye, 4)


static func stall_image(frame: int) -> Image:
	if frame >= 28:
		return _shop("shut").get_region(Rect2i((frame - 28) * 76, 0, 76, 66))
	var im := _shop("stalls")
	return im.get_region(Rect2i((frame - 8) % 4 * 76, (frame - 8) / 4 * 66, 76, 66))


# навес: краска × 8 + положение; низ картинки на 20 точек выше земли
static func awning_image(frame: int) -> Image:
	if frame >= 32:
		return _shop("awning_black").get_region(Rect2i(frame % 8 * 80, 0, 80, 48))
	return _shop("awnings").get_region(Rect2i(frame % 8 * 80, frame / 8 % 4 * 48, 80, 48))
