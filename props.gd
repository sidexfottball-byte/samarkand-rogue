extends RefCounted
# Предметы из Blender (tools/blender/props.py): сундуки, бочки, деревья, фонтаны, мебель. Кадры лежат в art/props,
# верхняя половина файла — цвет, нижняя — карта света. Чего здесь нет, рисует прежний код (things.gd, stuff.gd, house_art.gd).
const Hero3D := preload("res://hero3d.gd")
const Info := preload("res://art/props/info.gd")
const Pix := preload("res://pix.gd")
const WAVES := 8                     # положений кроны на ветру
const LIDS := {"chest": 6, "f_sunduk": 6, "h_casket": 6, "darvoza": 4, "chest_iron": 6, "chest_dark": 6}      # что открывается; у шести кадров последний — пустой
static var _strips := {}
static var _shards := {}


static func has(name: String) -> bool:
	return Hero3D.on and Info.ALL.has(_place(name, 0)[0])


# сколько кадров снято; было — сколько их у рисунка кодом
static func count(name: String, was := 1) -> int:
	return Info.ALL[name][2] if Hero3D.on and Info.ALL.has(name) else was


# имя и кадр в игре → файл и столбец
static func _place(name: String, frame: int) -> Array:
	match name:
		"coinpile": return ["coinpile%d" % clampi(frame, 0, 3), 0]
		"divan": return ["divan_side" if frame % 2 else "divan", frame / 2]
		"tut", "anar": return [name, clampi(frame, 0, 3) * WAVES]      # дерево без ветра: кадр — время года
		"tut~", "anar~": return [name.left(-1), frame]
	return [name, frame]


static func _cut(name: String, frame: int, row: int) -> Image:
	if not Hero3D.on:
		return null
	var at := _place(name, frame)
	if not Info.ALL.has(at[0]):
		return null
	var size: Array = Info.ALL[at[0]]
	if not _strips.has(at[0]):
		_strips[at[0]] = Hero3D._read("res://art/props/%s.webp" % at[0], true)
	var strip: Image = _strips[at[0]]
	return null if strip == null else strip.get_region(Rect2i(posmod(at[1], size[2]) * size[0], row * size[1], size[0], size[1]))


static func image(name: String, frame: int) -> Image:
	return _cut(name, frame, 0)


# куда повёрнута каждая точка (people.gdshader): с ней бок у факела теплеет, как у людей
static func map(name: String, frame: int) -> Image:
	return _cut(name, frame, 1) if Hero3D.lit else null


# F2: прежний рисунок и обратно
static func forget(all: Array) -> void:
	for d: Dictionary in all:
		for k in d.keys():
			var n := String(k).get_slice("#", 0)
			if Info.ALL.has(n) or Info.ALL.has("h_" + n) or n in ["coinpile", "divan", "tut~", "anar~"]:
				d.erase(k)


# ---------- движение ----------

# дерево или куст: крона перебирает листьями, порыв клонит её целиком
static func green(c: CanvasItem, name: String, pos: Vector2, season: int, t: float, bend: float, mod := Color.WHITE) -> void:
	if not has(name):
		Pix.sway(c, name, pos, 3, season, bend, mod)
	elif name == "plant":
		Pix.spr(c, name, pos, 3, int(t * 4.0 + pos.x * 0.017) % 4, false, mod)
	else:
		Pix.sway(c, name + "~", pos, 3, season * WAVES + int(t * 5.0 + pos.x * 0.013) % WAVES, bend * 0.6, mod)


# крышка или створки: пока вещь цела — закрыто; взяли — откидывается, блеснёт добыча, потом пусто
static func lid(p: Dictionary, name: String, t: float) -> int:
	if not Hero3D.on or not LIDS.has(name):
		return 0
	if not p["taken"]:
		p["lid"] = -1.0
		return 0
	var last: int = LIDS[name] - 1
	if not p.has("lid"):
		return last                  # открыли давно, ещё до того, как вор это увидел
	if p["lid"] < 0.0:
		p["lid"] = t
	var gone: float = t - float(p["lid"])
	if last == 5:
		return 5 if gone > 1.0 else mini(4, 1 + int(gone * 14.0))
	return mini(last, 1 + int(gone * 9.0))


# вор лезет в укрытие: створки шкафа и крышка сундука расходятся и смыкаются за ним
static func nook(hd: Dictionary, k: float, name: String) -> int:
	var wide := sin(clampf(k, 0.0, 1.0) * PI)
	if name == "cupboard":
		return clampi(1 + roundi(wide * 3.4), 1, 4)
	return clampi(roundi(wide * 4.4), 0, 4) if name == "chest" else 0


# разбитая вещь: её же картинка, расколотая на куски
static func shards(name: String) -> Array:
	if not has(name):
		return []
	if not _shards.has(name):
		var im := image(name, 0)
		var w := im.get_width()
		var h := im.get_height()
		var seeds := []
		for k in 9:
			seeds.append(Vector2((k % 3 + 0.15 + 0.7 * Pix._h(k, 1, 77)) / 3.0 * w, (k / 3 + 0.15 + 0.7 * Pix._h(k, 2, 77)) / 3.0 * h))
		var out := []
		for k in 9:
			var bit := Image.create(w, h, false, Image.FORMAT_RGBA8)
			for y in h:
				for x in w:
					var q := im.get_pixel(x, y)
					if q.a < 0.5:
						continue
					var best := 0
					var near := INF
					var next := INF
					for j in 9:
						var d: float = (seeds[j] as Vector2).distance_to(Vector2(x, y))
						if d < near:
							next = near
							near = d
							best = j
						else:
							next = minf(next, d)
					if best == k:
						bit.set_pixel(x, y, q.darkened(0.45) if next - near < 1.1 else q)      # скол темнее
			var used := bit.get_used_rect()
			if used.size.x > 2 and used.size.y > 2:
				out.append([ImageTexture.create_from_image(bit.get_region(used)), (Vector2(used.get_center()) - Vector2(w * 0.5, h)) * 1.5])
		_shards[name] = out
	return _shards[name]
