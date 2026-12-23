extends RefCounted
# Эффекты боя: пол проламывается под дэвом, летят камни и кости, горит огонь джиннов, у каждого оружия свой след.
# Картинки сняты в Blender (tools/blender/fx.py → art/fx), серые красятся под пол района. Мелочь рисует код.
# Только картинка: на урон, шум и случайность игры не влияет. Рядом с вором пыль прозрачнее, чтобы его было видно.
# Слои: marks — на полу под людьми, low — в сцене под светом, high — светится поверх темноты.
const TS := 48.0
const PX := 1.5
const Pix := preload("res://pix.gd")
const Opt := preload("res://options.gd")
var smear = preload("res://smear.gd").new()      # толстые дуги махов
const CAP := 240                    # частиц в слое, не больше
const MARKS := 14                   # проломов и пятен на полу
const CELL := {"rock": [20, 20], "bone": [22, 22], "crater": [168, 134], "crater_s": [116, 92], "crack": [100, 80], "scorch": [60, 44], "puff": [40, 40], "puff_s": [22, 22],
	"boom": [72, 72], "boom_s": [38, 38], "flame": [56, 88], "orb": [26, 26], "muzzle": [96, 96], "rubble": [76, 56]}
const FOOT := {"flame": 12, "rubble": 18}        # сколько точек ниже места
const EARTH := Color(0.86, 0.76, 0.64)
const SMOKE := Color(0.50, 0.46, 0.52)
const BLUE := Color("8fe0ff")
enum {PUFF, SHOT, STONE, EMBER, PULL, LENS, RING}

class Bit:
	var k := 0
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var z := 0.0
	var vz := 0.0
	var t := 1.0
	var life := 1.0
	var wait := 0.0
	var col := Color.WHITE
	var art := ""
	var row := 0
	var spin := 0.0                 # фаза вращения или угол
	var turn := 0.0
	var size := 1.0
	var wide := 1.0
	var drag := 0.0
	var home := Vector2.ZERO

static var _sheets := {}
var rng := RandomNumberGenerator.new()
var low: Array[Bit] = []
var high: Array[Bit] = []
var marks: Array = []               # {p, art, row, flip, t, life, tint, bits}
var ghosts: Array = []              # тени переката: [поза, место, сколько осталось]
var by := ""                        # чем сейчас бьёт вор: "cut", "pierce", "blunt"…
var fine := false                   # удар завершает серию
var lvl = null
var rolled := 0.0
var tick := 0.0
var off := false                    # замер скорости: всё считается как без эффектов


func _init() -> void:
	rng.seed = 23


static func sheet(art: String) -> Texture2D:
	if not _sheets.has(art):
		var im: Image = Pix.Hero3D._read("res://art/fx/%s.webp" % art, true)
		_sheets[art] = null if im == null else ImageTexture.create_from_image(im)
	return _sheets[art]


static func frames(art: String) -> int:
	return sheet(art).get_width() / int(CELL[art][0])


static func rows(art: String) -> int:
	return sheet(art).get_height() / int(CELL[art][1])


func clear() -> void:
	smear.clear()
	low.clear()
	high.clear()
	marks.clear()
	ghosts.clear()


func r(a: float, b: float) -> float:
	return rng.randf_range(a, b)


func _bit(list: Array[Bit], k: int, at: Vector2, life: float) -> Bit:
	var b := Bit.new()
	b.k = k
	b.p = at
	b.t = life
	b.life = life
	if list.size() < CAP and not off:
		# настройка «Частицы»: редеют пыль, камни и угли, знаки удара остаются
		if Opt.v["bits"] >= 1.0 or not k in [PUFF, STONE, EMBER] or rng.randf() < Opt.v["bits"]:
			list.append(b)
	return b


# ---------- кирпичики ----------

# клуб пыли или дыма: растёт, рвётся и тает
func puff(at: Vector2, v := Vector2.ZERO, life := 0.7, col := EARTH, big := true, wait := 0.0) -> Bit:
	var b := _bit(low, PUFF, at, life)
	b.v = v
	b.drag = 3.4
	b.col = col
	b.art = "puff" if big else "puff_s"
	b.row = rng.randi() % 3
	b.size = -1.0 if rng.randf() < 0.5 else 1.0
	b.wait = wait
	return b


# камни, плиты и кости: подлетают, кувыркаются, стукаются и лежат
func stones(at: Vector2, n: int, tint: Color, power := 1.0, dir := Vector2.ZERO, stay := 5.0, art := "rock", spread := 14.0) -> void:
	for i in n:
		if low.size() >= CAP:
			return
		var a := r(0, TAU)
		var out := Vector2.from_angle(a)
		var b := _bit(low, STONE, at + out * r(0.2, 1.0) * spread, stay * r(0.7, 1.0))
		b.v = (out * r(50, 190) * Vector2(1.0, 0.8) + dir * r(60, 220)) * power
		b.z = r(4, 16)
		b.vz = r(130, 330) * sqrt(power)
		b.art = art
		b.row = rng.randi() % rows(art)
		if art == "rock" and power < 0.8 and b.row in [0, 1, 3]:
			b.row = 2 if b.row < 3 else 5
		b.spin = r(0, 8)
		b.turn = r(9, 19) * (1.0 if b.v.x > 0.0 else -1.0)
		b.col = _chip(tint)


# осколок светлее пола, иначе его не видно
func _chip(c: Color) -> Color:
	return Color(c.r * 1.42, c.g * 1.38, c.b * 1.32)


# сыплется с потолка
func rain(at: Vector2, n: int, tint: Color, wide: float) -> void:
	for i in n:
		var b := _bit(low, STONE, at + Vector2(r(-wide, wide), r(-wide, wide) * 0.7), r(2.0, 3.5))
		b.wait = r(0.12, 0.75)
		b.z = r(230, 330)
		b.vz = -60.0
		b.art = "rock"
		b.row = [2, 5, 4][rng.randi() % 3]
		b.spin = r(0, 8)
		b.turn = r(-12, 12)
		b.col = _chip(tint)


# кольцо пыли бежит от удара
func ring_dust(at: Vector2, n: int, speed: float, col := EARTH) -> void:
	for i in n:
		var d := Vector2.from_angle(TAU * i / n + r(-0.12, 0.12)) * Vector2(1.0, 0.78)
		puff(at + d * 16.0, d * speed * r(0.8, 1.15), r(0.55, 0.85), col, i % 3 > 0)


func embers(at: Vector2, n: int, col: Color, speed := 120.0, life := 0.7, up := 60.0, dir := Vector2.ZERO) -> void:
	for i in n:
		var b := _bit(high, EMBER, at + Vector2(r(-5, 5), r(-5, 5)), life * r(0.5, 1.0))
		b.v = Vector2.from_angle(r(0, TAU)) * speed * r(0.2, 1.0) + dir * r(0.3, 1.0) + Vector2(0, -up)
		b.drag = 2.6
		b.col = col
		b.size = 3.0 if i % 3 else 4.5
		b.spin = r(0, TAU)


# кадры подряд: взрыв, язык огня, вспышка ствола
func shot(art: String, row: int, at: Vector2, life: float, wait := 0.0, flip := false) -> Bit:
	var b := _bit(high, SHOT, at, life)
	b.art = art
	b.row = row
	b.wait = wait
	b.size = -1.0 if flip else 1.0
	return b


# росчерк в точке удара
func lens(at: Vector2, ang: float, len: float, wide: float, col: Color, life := 0.15, slip := 0.0, wait := 0.0) -> void:
	var b := _bit(high, LENS, at, life)
	b.spin = ang
	b.size = len
	b.wide = wide
	b.col = col
	b.v = Vector2.from_angle(ang) * slip
	b.wait = wait


func ring(at: Vector2, from: float, to: float, col: Color, life := 0.28, wide := 4.0, wait := 0.0) -> void:
	var b := _bit(high, RING, at, life)
	b.size = from
	b.spin = r(0, TAU)
	b.turn = to
	b.wide = wide
	b.col = col
	b.wait = wait


# слетается к месту: кости в скелет, дым в кувшин
func pull(at: Vector2, home: Vector2, life: float, art: String, row: int, col: Color, z := 0.0) -> void:
	var b := _bit(low, PULL, at, life)
	b.home = home
	b.art = art
	b.row = row
	b.col = col
	b.z = z
	b.turn = r(-14, 14)
	b.spin = r(0, 8)
	b.size = 1.0 if rng.randf() < 0.5 else -1.0
	b.wide = r(-60, 60)


# след на полу. Рисуется только на полу: стена и вода остаются целыми
func mark(g, art: String, at: Vector2, tint := Color.WHITE, life := 90.0) -> void:
	if sheet(art) == null or off:
		return
	while marks.size() >= MARKS:
		marks.pop_front()
	var w: int = CELL[art][0]
	var h: int = CELL[art][1]
	var from := ((at - Vector2(w, h) * PX * 0.5) / PX).round() * PX
	var flip := rng.randf() < 0.5
	var bits := []
	var a := Vector2i((from / TS).floor())
	var z := Vector2i(((from + Vector2(w, h) * PX) / TS).floor())
	for y in range(a.y, z.y + 1):
		for x in range(a.x, z.x + 1):
			if not g.lvl.is_floor(x, y):
				continue
			var q := Rect2(from, Vector2(w, h) * PX).intersection(Rect2(x * TS, y * TS, TS, TS))
			if q.has_area():
				var u := Rect2((q.position - from) / PX, q.size / PX)
				if flip:
					u.position.x = w - u.end.x
				bits.append([q, u])
	marks.append({"p": at, "art": art, "row": rng.randi() % rows(art), "flip": flip, "t": 0.0, "life": life, "tint": tint, "bits": bits})


# цвет пола под ногами, чтобы обломки были из того же камня
func ground(g, at: Vector2) -> Color:
	var id: String = g.lvl.key
	if g.town != null:
		id = g.town.cells[g.town.cell_at(at)]["id"]
	var f: Color = Pix.PAL.get(id, Pix.PAL["deep"])["floor1"]
	return Color(f.r * 1.45, f.g * 1.45, f.b * 1.45)


func _dusty(g, at: Vector2) -> Color:
	var c := ground(g, at).lerp(Color(1.0, 0.94, 0.86), 0.45)
	return Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0), 0.78)


# ---------- дэв ----------

# присел: пол под ним дрожит, подпрыгивает мелочь
func crouch(g, at: Vector2) -> void:
	stones(at, 1, ground(g, at), 0.32, Vector2.ZERO, 0.7, "rock", 46.0)
	if rng.randf() < 0.5:
		puff(at + Vector2(r(-44, 44), r(-8, 10)), Vector2(r(-20, 20), -12), 0.5, _dusty(g, at), false)


func leap(g, at: Vector2, big: bool) -> void:
	mark(g, "crack", at, ground(g, at), 40.0)
	ring_dust(at, 12 if big else 8, 170.0 if big else 120.0, _dusty(g, at))
	stones(at, 6 if big else 3, ground(g, at), 0.7)
	for i in 4:
		puff(at + Vector2(r(-16, 16), -14.0 - i * 22.0), Vector2(r(-14, 14), -50), 0.5 + i * 0.05, _dusty(g, at), i < 2, i * 0.03)
	g.shake = maxf(g.shake, 0.25)


# приземлился: пол проломлен
func land(g, at: Vector2, big: bool) -> void:
	var tint := ground(g, at)
	mark(g, "crater" if big else "crater_s", at, tint, 240.0)
	ring_dust(at, 22 if big else 13, 430.0 if big else 290.0, _dusty(g, at))
	stones(at, 24 if big else 12, tint, 1.15 if big else 0.85, Vector2.ZERO, 7.0, "rock", 60.0 if big else 34.0)
	ring_dust(at, 12 if big else 7, 210.0 if big else 140.0, _dusty(g, at))
	for i in 12 if big else 6:
		puff(at + Vector2(r(-66, 66), r(-30, 30)) * (1.0 if big else 0.6), Vector2(r(-26, 26), r(-150, -40)), r(0.7, 1.2), _dusty(g, at), true, r(0.0, 0.14))
	ring(at, 30.0, 150.0 if big else 100.0, Color(1.0, 0.93, 0.78, 0.8), 0.2, 9.0 if big else 6.0)
	if g.town == null or not g.air.outside(g, at):
		rain(at, 12 if big else 5, tint, 260.0)
	g.shake = maxf(g.shake, 1.0 if big else 0.55)
	g.juice.bump(Vector2(0, 1), 9.0 if big else 5.0)
	g._impact(0.07 if big else 0.04)


# удар дубиной или молотом
func slam(g, at: Vector2, big: bool, n := 9) -> void:
	var tint := ground(g, at)
	mark(g, "crack", at, tint, 60.0)
	ring(at, 12.0, 96.0 if big else 48.0, Color(1.0, 0.93, 0.78, 0.7), 0.16, 6.0 if big else 4.0)
	ring_dust(at, 14 if big else 7, 300.0 if big else 170.0, _dusty(g, at))
	stones(at, n, tint, 0.85 if big else 0.6, Vector2.ZERO, 4.0)


func stomp(g, at: Vector2, dir: Vector2, big: bool) -> void:
	puff(at + Vector2(r(-12, 12), r(-4, 4)), -dir * r(50, 110) + Vector2(0, -14), 0.6, _dusty(g, at), big)
	puff(at + Vector2(r(-20, 20), r(-4, 6)), -dir * r(20, 60), 0.5, _dusty(g, at), false)
	if big:
		stones(at, 2, ground(g, at), 0.45, -dir * 0.8, 1.6)


# лбом в стену или колонну
func crash(g, at: Vector2, dir: Vector2) -> void:
	var tint := ground(g, at)
	stones(at + dir * 26.0, 11, tint, 0.9, -dir * 0.9, 5.0)
	for i in 8:
		puff(at + dir * 30.0 + Vector2(r(-26, 26), r(-90, 10)), -dir * r(20, 110) + Vector2(r(-30, 30), r(-30, 10)), r(0.5, 0.9), _dusty(g, at))
	ring(at + dir * 22.0 + Vector2(0, -70), 12.0, 74.0, Color("fff0c8"), 0.22, 6.0)
	rain(at, 8, tint, 180.0)
	g.juice.bump(dir, 9.0)


# колонна рухнула: барабаны на полу, столб пыли
func pillar(g, at: Vector2) -> void:
	mark(g, "rubble", at + Vector2(0, -6), Color(1.0, 0.95, 0.86), 240.0)
	stones(at, 13, Color(1.0, 0.95, 0.86), 1.0, Vector2.ZERO, 7.0)
	for i in 9:
		puff(at + Vector2(r(-22, 22), -i * 15.0), Vector2(r(-50, 50), r(-10, 40)), r(0.6, 1.0), Color(0.95, 0.90, 0.82, 0.8), true, i * 0.02)


func fall(g, at: Vector2) -> void:
	ring_dust(at, 12, 150.0, _dusty(g, at))
	stones(at, 16, ground(g, at), 0.9, Vector2.ZERO, 6.0, "rock", 46.0)
	for i in 6:
		puff(at + Vector2(r(-40, 40), r(-14, 14)), Vector2(r(-14, 14), r(-150, -60)), r(0.7, 1.1), _dusty(g, at), true, r(0.05, 0.3))


# рёв: воздух дрожит кольцами, с пола подскакивает сор
func roar(g, at: Vector2) -> void:
	for i in 3:
		ring(at + Vector2(0, -120), 20.0, 210.0 + i * 20.0, Color(1.0, 0.72, 0.42, 0.55), 0.55, 5.0, i * 0.14)
	stones(at, 8, ground(g, at), 0.5, Vector2.ZERO, 1.5, "rock", 130.0)
	rain(at, 8, ground(g, at), 280.0)
	g.shake = maxf(g.shake, 0.5)


# ---------- джинны и кости ----------

func fire_hit(at: Vector2, blue: bool) -> void:
	shot("boom_s", 1 if blue else 0, at, 0.34)
	embers(at, 9, BLUE if blue else Color("ffb84a"), 190.0, 0.5, 40.0)


func pillar_fire(g, at: Vector2, blue: bool) -> void:
	shot("flame", 1 if blue else 0, at, 0.55)
	for s: float in [-1.0, 1.0]:
		shot("flame", 1 if blue else 0, at + Vector2(s * r(26, 34), r(-14, 14)), 0.42, r(0.03, 0.09), s < 0.0)
	mark(g, "scorch", at, Color(0.8, 0.9, 1.3) if blue else Color.WHITE, 30.0)
	embers(at + Vector2(0, -30), 12, BLUE if blue else Color("ffb84a"), 110.0, 0.8, 130.0)
	ring(at, 14.0, 62.0, Color(BLUE if blue else Color("ffb84a"), 0.7), 0.22, 4.0)


# воин рассыпался: череп и кости разлетелись
func bones_fall(at: Vector2, dir := Vector2.ZERO, n := 9) -> void:
	stones(at + Vector2(0, -2), n, Color.WHITE, 0.7, dir * 0.5, 4.3, "bone", 10.0)
	for i in 4:
		puff(at + Vector2(r(-16, 16), r(-30, 0)), Vector2(r(-40, 40), -20), 0.5, Color(0.92, 0.88, 0.78, 0.7), i == 0)


# и собрался: кости ползут назад, холодный свет
func bones_rise(at: Vector2) -> void:
	var back := 0
	for b in low:
		if b.k == STONE and b.art == "bone" and b.p.distance_to(at) < 150.0 and b.wait <= 0.0:
			b.k = PULL
			b.home = at + Vector2(0, -r(8, 44))
			b.t = r(0.28, 0.5)
			b.life = b.t
			b.wide = r(-50, 50)
			b.size = 1.0
			back += 1
	for i in maxi(0, 7 - back):
		pull(at + Vector2.from_angle(r(0, TAU)) * r(50, 90), at + Vector2(0, -r(8, 44)), r(0.28, 0.5), "bone", i % 4, Color.WHITE)
	embers(at + Vector2(0, -20), 12, Color("bff2ff"), 60.0, 0.9, 80.0)
	ring(at + Vector2(0, -4), 46.0, 10.0, Color("bff2ff"), 0.35, 3.0)


# копит огонь в ладонях: искры стягиваются в точку
func gather(at: Vector2, dt: float, blue: bool) -> void:
	if rng.randf() > dt * (46.0 if blue else 30.0):
		return
	var d := Vector2.from_angle(r(0, TAU)) * (90.0 if blue else 46.0)
	var b := _bit(high, EMBER, at + d, 0.32)
	b.v = -d / 0.34
	b.col = BLUE if blue else Color("ffb84a")
	b.size = 4.5


func cast(at: Vector2, blue: bool) -> void:
	ring(at, 8.0, 96.0 if blue else 44.0, BLUE if blue else Color("ffc870"), 0.24, 6.0)
	embers(at, 14 if blue else 6, BLUE if blue else Color("ffb84a"), 240.0 if blue else 150.0, 0.5, 20.0)


func smoke(at: Vector2, n: int, col: Color, wide := 20.0, up := 60.0) -> void:
	for i in n:
		puff(at + Vector2(r(-wide, wide), r(-wide, wide) * 0.5), Vector2(r(-30, 30), -up * r(0.5, 1.2)), r(0.6, 1.1), col, true, r(0.0, 0.15))


# появление: у каждого своё
func arrive(g, kind: String, at: Vector2) -> void:
	match kind:
		"bones":
			fall_in(g, at)
			bones_rise(at)
		"spark":
			fire_hit(at + Vector2(0, -30), false)
		"marid":
			jug_out(g, at)
		_:
			ring_dust(at, 9, 150.0, _dusty(g, at))


func fall_in(g, at: Vector2) -> void:
	mark(g, "crack", at, ground(g, at), 25.0)
	stones(at, 5, ground(g, at), 0.5, Vector2.ZERO, 2.0)
	ring_dust(at, 6, 90.0, _dusty(g, at))


# марид уходит в кувшин и выходит из него
func jug_in(at: Vector2) -> void:
	for i in 14:
		pull(at + Vector2(r(-70, 70), r(-150, -40)), at + Vector2(0, -44), r(0.35, 0.8), "puff", rng.randi() % 3, Color(0.50, 0.78, 1.0, 0.75))
	embers(at + Vector2(0, -90), 14, BLUE, 130.0, 0.7, 10.0)


func jug_out(g, at: Vector2) -> void:
	shot("boom", 1, at + Vector2(0, -50), 0.45)
	smoke(at + Vector2(0, -50), 12, Color(0.48, 0.74, 1.0, 0.75), 26.0, 130.0)
	embers(at + Vector2(0, -50), 22, BLUE, 260.0, 0.9, 60.0)
	ring(at + Vector2(0, -40), 16.0, 120.0, BLUE, 0.32, 6.0)
	g.shake = maxf(g.shake, 0.3)


# гибель чудища
func perish(g, kind: String, at: Vector2) -> void:
	match kind:
		"bones":
			bones_fall(at, Vector2.ZERO, 11)
		"spark":
			shot("boom", 0, at + Vector2(0, -36), 0.42)
			embers(at + Vector2(0, -36), 18, Color("ffb84a"), 230.0, 0.8, 60.0)
			mark(g, "scorch", at, Color.WHITE, 30.0)
			smoke(at + Vector2(0, -30), 4, Color(SMOKE, 0.7), 12.0, 70.0)
		"marid":
			for i in 6:
				shot("boom", 1, at + Vector2(r(-50, 50), r(-150, -20)), 0.42, i * 0.09)
			stones(at, 14, Color(0.55, 0.85, 1.15), 1.0, Vector2.ZERO, 7.0)
			smoke(at + Vector2(0, -70), 16, Color(0.48, 0.74, 1.0, 0.75), 46.0, 150.0)
			embers(at + Vector2(0, -80), 40, BLUE, 330.0, 1.3, 60.0)
			ring(at + Vector2(0, -70), 20.0, 230.0, BLUE, 0.5, 7.0)
		_:
			# великан рухнул
			land(g, at, kind == "dev")
			embers(at + Vector2(0, -80), 26 if kind == "dev" else 12, Color("ffd27a"), 240.0, 1.1, 90.0)
			smoke(at + Vector2(0, -60), 9 if kind == "dev" else 5, Color(0.62, 0.40, 0.36, 0.75), 44.0, 90.0)


# ---------- вор ----------

const WAY := {"spear": "pierce", "crossbow": "pierce", "bow": "pierce", "halberd": "axe", "axe": "axe", "my_axe": "axe", "mace": "blunt", "warhammer": "blunt", "shield": "shield", "sickle": "hook",
	"knife": "pierce", "arrow": "pierce", "bolt": "pierce", "stone": "stone", "ball": "ball"}


static func way(w: Dictionary) -> String:
	return WAY.get(w.get("spr", ""), "cut")


# попал: у клинка росчерк, у копья прокол, у молота волна, у серпа рывок
func hit(g, e, dmg: int, dir: Vector2) -> void:
	var at: Vector2 = e.pos + Vector2(0, -46)
	var a := dir.angle()
	var k := 1.3 if fine or e.hp <= 0 else 1.0
	match by:
		"cut":
			var side: float = 1.0 if g.hero.combo % 2 else -1.0
			lens(at, a + side * 1.05, 84.0 * k, 9.0 * k, Color("fff4d0"), 0.16)
			if fine:
				lens(at, a - side * 0.7, 96.0, 8.0, Color("ffd27a"), 0.2, 0.0, 0.04)
			g.juice.sparks(at, a + side * 0.9, 5, Color("ffe6a8"), 0.9)
		"pierce":
			lens(at + dir * 14.0, a, 104.0 * k, 7.0, Color("fff8e4"), 0.14, 220.0)
			ring(at - dir * 8.0, 4.0, 20.0, Color("ffe0a0"), 0.14, 3.0)
			g.juice.sparks(at + dir * 16.0, a, 5, Color("ffe6a8"), 1.2)
		"axe":
			lens(at, a + 1.2, 78.0 * k, 17.0, Color("fff0d0"), 0.15)
			lens(at, a - 0.25, 60.0 * k, 12.0, Color("ffb86a"), 0.2, 0.0, 0.03)
			stones(at + Vector2(0, 40), 3, Color(0.9, 0.7, 0.5), 0.5, dir, 1.2)
		"blunt":
			ring(at, 10.0, 62.0 * k, Color("fff0c8"), 0.2, 7.0)
			ring(at, 4.0, 36.0 * k, Color("ffb86a"), 0.26, 4.0, 0.04)
			ring_dust(e.pos, 6, 150.0, _dusty(g, e.pos))
		"shield":
			ring(at - dir * 12.0, 14.0, 50.0, Color("cfe8ff"), 0.18, 6.0)
			ring_dust(e.pos, 4, 110.0, _dusty(g, e.pos))
		"hook":
			lens(at, a + 2.6, 70.0, 9.0, Color("8effea"), 0.18, 120.0)
			lens(at, a - 2.6, 70.0, 7.0, Color("5fe0cc"), 0.18, 120.0, 0.03)
			embers(at, 5, Color("8effea"), 130.0, 0.35, 0.0, -dir * 160.0)
		"stone":
			ring(at, 6.0, 30.0, Color("f0e6d0"), 0.16, 4.0)
			stones(at + Vector2(0, 44), 3, Color(0.95, 0.92, 0.85), 0.45, -dir * 0.6, 1.0)
		"ball":
			shot("boom_s", 0, at - dir * 6.0, 0.22)
			embers(at, 8, Color("ffb84a"), 160.0, 0.4, 20.0, dir * 200.0)
			puff(at + dir * 16.0, dir * 90.0, 0.5, Color(SMOKE, 0.6), false)
	# из кого что летит
	match e.job.get("kind", ""):
		"bones":
			if e.job["step"] != "bones":
				stones(e.pos, 2 + dmg, Color.WHITE, 0.5, dir, 1.3, "bone", 8.0)
		"spark": embers(at, 8, Color("ffb84a"), 190.0, 0.5, 20.0, dir * 130.0)
		"marid":
			embers(at, 10, BLUE, 200.0, 0.6, 20.0, dir * 130.0)
			puff(at, dir * 70.0, 0.5, Color(0.48, 0.74, 1.0, 0.7), false)
	if e.hp <= 0 and by != "" and not e.job.has("kind"):
		# добивающий удар
		for i in 5:
			lens(at, a + (i - 2) * 0.42, 76.0, 6.0, Color("ffe6a8"), 0.22, 260.0, 0.02)
		ring(at, 8.0, 54.0, Color("fff4d0"), 0.24, 5.0)
		for i in 4:
			puff(e.pos + Vector2(r(-14, 14), 0), dir * r(40, 120) + Vector2(0, -16), 0.6, _dusty(g, e.pos), i < 2)


# клинок в клинок или в щит
func clash(at: Vector2, a: float) -> void:
	ring(at, 6.0, 46.0, Color("fff4c8"), 0.16, 4.0)
	lens(at, a + PI * 0.5, 92.0, 7.0, Color("fffbe4"), 0.13)
	embers(at, 10, Color("ffd27a"), 170.0, 0.7, -10.0)


# щит принял удар: дуга перед вором
func block(at: Vector2, a: float) -> void:
	for k in 3:
		lens(at + Vector2.from_angle(a) * (4.0 + k * 9.0), a + PI * 0.5, 66.0 - k * 14.0, 6.0, Color("bfe4ff"), 0.16, 0.0, k * 0.03)


# чужой удар: выпад копья или взмах
func jab(g, e, reach: float) -> void:
	var d: Vector2 = e.atk_dir
	if not g._in_view(e.pos) or d.is_zero_approx():
		return
	smear.foe(g, e, reach, 0.6 if e.armed else 0.9)
	puff(e.pos, d * 40.0, 0.4, _dusty(g, e.pos), false)


# вору досталось
func hurt(g, from: Vector2) -> void:
	var at: Vector2 = g.hero.pos + Vector2(0, -42)
	var a: float = (g.hero.pos - from).angle()
	lens(at, a + 0.9, 92.0, 9.0, Color("ff8a6a"), 0.18)
	lens(at, a - 0.6, 70.0, 6.0, Color("ffc0a0"), 0.2, 0.0, 0.03)
	ring(at, 10.0, 58.0, Color(1.0, 0.45, 0.34, 0.9), 0.22, 5.0)
	for i in 3:
		puff(g.hero.pos + Vector2(r(-8, 8), 0), Vector2.from_angle(a + r(-0.5, 0.5)) * r(50, 120), 0.45, _dusty(g, g.hero.pos), false)


# третий удар саблей по кругу
func whirl(g, at: Vector2, reach: float) -> void:
	ring_dust(at, 11, reach * 2.6, _dusty(g, at))
	ring(at + Vector2(0, -24), reach * 0.5, reach + 10.0, Color("fff0c0"), 0.24, 4.0)


func roll(g) -> void:
	var h = g.hero
	for i in 4:
		puff(h.pos + Vector2(r(-8, 8), r(-3, 2)), -h.roll_dir * r(30, 100) + Vector2(0, -10), 0.5, _dusty(g, h.pos), false)
	stones(h.pos, 2, ground(g, h.pos), 0.35, -h.roll_dir, 0.8)
	tick = 0.0


# выстрел: язык огня по стволу и дым, что долго висит
func muzzle(at: Vector2, a: float, wide: bool) -> void:
	var d := Vector2.from_angle(a)
	var up := absf(d.y)
	var row := clampi(roundi(rad_to_deg(atan2(up, absf(d.x))) / 22.5), 0, 4) + (5 if wide else 0)
	var b := shot("muzzle", row, at, 0.17, 0.0, d.x < 0.0)
	b.wide = -1.0 if d.y > 0.0 else 1.0
	for i in 11 if wide else 8:
		var s := d.rotated(r(-0.55, 0.55) if wide else r(-0.22, 0.22))
		puff(at + s * r(4, 30), s * r(60, 260), r(0.7, 1.4), Color(0.86, 0.84, 0.86, 0.62), i % 3 > 0, r(0.02, 0.1))
	embers(at, 9, Color("ffb84a"), 60.0, 0.5, 0.0, d * 330.0)


# тетива щёлкнула
func twang(at: Vector2, a: float) -> void:
	lens(at, a + PI * 0.5, 54.0, 4.0, Color("fff4d0"), 0.1)
	lens(at + Vector2.from_angle(a) * 20.0, a, 60.0, 4.0, Color(1, 1, 1, 0.7), 0.12, 300.0)
	puff(at, Vector2.from_angle(a) * 50.0, 0.35, Color(0.9, 0.88, 0.84, 0.5), false)


# пуля, стрела или нож ударили в стену
func wall(g, p: Dictionary) -> void:
	var d: Vector2 = (p["vel"] as Vector2).normalized()
	var at: Vector2 = p["pos"] + Vector2(0, -float(p.get("lift", 0.0))) - d * 10.0
	if not g._in_view(at):
		return
	match p["kind"]:
		"ball":
			g.juice.chips(at, 6, [Color("b1a696"), Color("87796d")], -d, 0.7, 2.0)
			g.juice.sparks(at, (-d).angle(), 8, Color("ffc36a"), 0.8)
			puff(at, -d * 60.0, 0.55, _dusty(g, at), false)
		"knife", "arrow":
			g.juice.sparks(at, (-d).angle(), 5, Color("ffe6a8"), 0.6)
			puff(at, -d * 40.0, 0.4, _dusty(g, at), false)


# ---------- каждый кадр ----------

func step(g, dt: float) -> void:
	if lvl != g.lvl:
		lvl = g.lvl
		clear()
	smear.off = off
	smear.step(dt)
	_trails(g, dt)
	for m in marks:
		m["t"] += dt
	if not marks.is_empty():
		marks = marks.filter(func(m): return m["t"] < m["life"])
	if not ghosts.is_empty():
		for q in ghosts:
			q[2] -= dt
		ghosts = ghosts.filter(func(q): return q[2] > 0.0)
	_move(g, low, dt)
	_move(g, high, dt)


func _move(g, list: Array[Bit], dt: float) -> void:
	var n := list.size()
	var i := 0
	while i < n:
		var b := list[i]
		if b.wait > 0.0:
			b.wait -= dt
			i += 1
			continue
		b.t -= dt
		if b.t <= 0.0:
			n -= 1
			list[i] = list[n]
			list.resize(n)
			continue
		i += 1
		match b.k:
			STONE:
				if b.z <= 0.0 and b.vz == 0.0:
					continue
				b.vz -= 760.0 * dt
				b.z += b.vz * dt
				b.spin += b.turn * dt
				if b.z <= 0.0:
					b.z = 0.0
					b.vz = -b.vz * 0.34 if b.vz < -90.0 else 0.0
					b.v *= 0.5
					b.turn *= 0.5
				if b.v.length_squared() > 1.0:
					var to := b.p + b.v * dt
					if g._open_at(to):
						b.p = to
					else:
						b.v *= -0.35
			PULL:
				pass
			_:
				b.v *= maxf(0.0, 1.0 - dt * b.drag)
				b.p += b.v * dt
				if b.k == EMBER:
					b.p.x += sin(b.t * 9.0 + b.spin) * 22.0 * dt


# то, что тянется следом: перекат, летящий огонь, пули
func _trails(g, dt: float) -> void:
	tick -= dt
	var h = g.hero
	if h.roll_t > 0.0:
		if tick <= 0.0:
			tick = 0.045
			puff(h.pos + Vector2(r(-6, 6), r(-2, 3)), -h.roll_dir * r(10, 40), 0.42, _dusty(g, h.pos), false)
			ghosts.append([g.hero_look.duplicate(), h.pos, 0.16])
	elif rolled > 0.0 and not h.dead:
		ring_dust(h.pos, 5, 80.0, _dusty(g, h.pos))
	rolled = h.roll_t
	if g.lvl.key == "deep":
		for f in g.deep.fires:
			if rng.randf() < dt * 26.0:
				embers(f["pos"] + Vector2(0, -20), 1, BLUE if f.get("blue", false) else Color("ffb84a"), 30.0, 0.5, 16.0, -(f["vel"] as Vector2) * 0.3)
	for p in g.projs:
		if rng.randf() < dt * 34.0 and p["kind"] in ["ball", "stone", "knife", "bolt"]:
			var at: Vector2 = p["pos"] + Vector2(0, -float(p.get("lift", 0.0)))
			if p["kind"] == "ball":
				puff(at, Vector2.ZERO, 0.4, Color(0.86, 0.84, 0.86, 0.5), false)
			else:
				embers(at, 1, Color("8effea") if p["kind"] == "bolt" else Color("f4ead0"), 14.0, 0.25, 0.0)


# ---------- рисование ----------

func draw_marks(g, c: CanvasItem) -> void:
	for m in marks:
		if not g._in_view(m["p"], 150.0):
			continue
		var t := sheet(m["art"])
		var n := frames(m["art"])
		var f := clampi(int(m["t"] / 0.05), 0, n - 1)
		var w: int = CELL[m["art"]][0]
		var from := Vector2(f * w, int(m["row"]) * int(CELL[m["art"]][1]))
		var tint: Color = m["tint"]
		tint.a *= clampf((float(m["life"]) - float(m["t"])) / 3.0, 0.0, 1.0)
		for q in m["bits"]:
			var u: Rect2 = q[1]
			u.position += from
			var to: Rect2 = q[0]
			if m["flip"]:
				to.size.x = -to.size.x
			c.draw_texture_rect_region(t, to, u, tint)


# тени переката стоят под людьми
func draw_ghosts(g, c: CanvasItem) -> void:
	for q in ghosts:
		var look: Array = q[0]
		var df: Array = Pix.Thief.facing(Vector2.from_angle(look[3]))
		Pix.spr(c, "rig:%s:%s:%s" % [look[0], df[0], look[1]], q[1], 3, look[2], df[1], Color(0.55, 0.85, 1.0, 0.55 * float(q[2]) / 0.16))


func _cell(c: CanvasItem, art: String, row: int, f: int, at: Vector2, col: Color, flip := false, tip := false) -> void:
	var w: int = CELL[art][0]
	var h: int = CELL[art][1]
	var foot: float = FOOT.get(art, h * 0.5)
	var to := Rect2(((at - Vector2(w * 0.5, h - foot) * PX) / PX).round() * PX, Vector2(w, h) * PX)
	if flip:
		to.size.x = -to.size.x
	if tip:
		to.size.y = -to.size.y
	c.draw_texture_rect_region(sheet(art), to, Rect2(f * w, row * h, w, h), col)


func draw_low(g, c: CanvasItem) -> void:
	if sheet("puff") == null:
		return
	var eye: Vector2 = g.hero.pos + Vector2(0, -28)
	# сперва лежащее и летящее, пыль сверху
	for b in low:
		if b.k != STONE or b.wait > 0.0 or not g._in_view(b.p, 40.0):
			continue
		var fade := minf(1.0, b.t * 1.6)
		if b.z > 2.0:
			c.draw_rect(Rect2((b.p / PX).round() * PX - Vector2(6, 1.5), Vector2(12, 4.5)), Color(0.05, 0.02, 0.08, 0.34))
		_cell(c, b.art, b.row, posmod(int(b.spin), 8), b.p - Vector2(0, b.z + 6.0), Color(b.col, fade))
	for b in low:
		if b.k == STONE or b.wait > 0.0 or not g._in_view(b.p, 60.0):
			continue
		var u := 1.0 - b.t / b.life
		var n := frames(b.art)
		if b.k == PULL:
			var q := b.p.lerp(b.home, u * u) + (b.home - b.p).orthogonal().normalized() * b.wide * sin(u * PI)
			var f := posmod(int(b.spin + u * b.turn), 8) if b.art == "bone" else clampi(int((1.0 - u) * 4.0), 1, n - 1)
			_cell(c, b.art, b.row, f, q - Vector2(0, sin(u * PI) * 26.0), b.col, b.size < 0.0)
			continue
		var col := b.col
		col.a *= lerpf(0.30, 1.0, smoothstep(24.0, 74.0, b.p.distance_to(eye)))
		_cell(c, b.art, b.row, mini(int(u * n), n - 1), b.p, col, b.size < 0.0)


func draw_high(g, c: CanvasItem) -> void:
	if sheet("boom") == null:
		return
	for b in high:
		if b.wait > 0.0 or not g._in_view(b.p, 130.0):
			continue
		var left := b.t / b.life
		match b.k:
			SHOT:
				var n := frames(b.art)
				_cell(c, b.art, b.row, mini(int((1.0 - left) * n), n - 1), b.p, Color.WHITE, b.size < 0.0, b.wide < 0.0)
			EMBER:
				var s := b.size if left > 0.35 else 1.5
				c.draw_rect(Rect2((b.p / PX).round() * PX, Vector2(s, s)), Color(b.col.lerp(Color.WHITE, maxf(0.0, left - 0.6)), minf(1.0, left * 2.2)))
			LENS:
				# острый с двух концов, тает к середине
				var d := Vector2.from_angle(b.spin)
				var side := d.orthogonal() * b.wide * 0.5 * left
				var half := d * b.size * 0.5 * (1.12 - 0.25 * left)
				# примитив, а не многоугольник: совсем тонкий росчерк Godot не может разбить на треугольники
				var hue := Color(b.col, b.col.a * minf(1.0, left * 1.7))
				c.draw_primitive(PackedVector2Array([b.p - half, b.p - half * 0.2 + side, b.p + half, b.p - half * 0.2 - side]), PackedColorArray([hue, hue, hue, hue]), PackedVector2Array())
				c.draw_line(b.p - half * 0.8, b.p + half * 0.85, Color(1, 1, 1, minf(1.0, left * 1.7)), 1.5)
			RING:
				var u := 1.0 - left
				# волна: четыре серпа, острые с концов
				var rad := lerpf(b.size, b.turn, 1.0 - left * left)
				var fat := b.wide * 1.7 * (1.0 - u * 0.75)
				if rad < 5.0:
					continue
				var col := Color(b.col, b.col.a * minf(1.0, left * 1.5))
				for q in 4:
					var a0 := TAU * 0.25 * q + b.spin + 0.35 * sin(q * 2.7 + b.spin)
					var long := TAU * 0.25 * (0.96 - 0.4 * u)
					var pts := PackedVector2Array()
					for i in 8:
						pts.append(b.p + Vector2.from_angle(a0 + long * i / 7.0) * rad)
					for i in range(6, 0, -1):
						pts.append(b.p + Vector2.from_angle(a0 + long * i / 7.0) * maxf(rad - fat * sin(PI * i / 7.0), rad * 0.3))
					c.draw_colored_polygon(pts, col)


# летящий огонь джинна
func orb(g, c: CanvasItem, at: Vector2, blue: bool) -> bool:
	if sheet("orb") == null:
		return false
	_cell(c, "orb", 1 if blue else 0, int(g.time * 14.0 + at.x * 0.01) % 6, at, Color.WHITE)
	return true
