extends RefCounted
# Махи: оружие на пару кадров становится толстой дугой своего цвета, потом рвётся на лохмотья.
# Дуга всегда по мерке удара: радиус — докуда достаёт, раствор — кого заденет. На урон не влияет.
#   g.fx.smear.swing(кто, "axe", радиус, куда, раствор, куда идёт клинок)   дуга
#   g.fx.smear.chop(кто, "mace", радиус, куда, раствор)                       сверху через голову, а по полу тонкая волна во весь раствор
#   g.fx.smear.stab(кто, "spear", длина, куда)                                укол или толчок
#   Smear.baked(c, "dev", "lift", t, место, взгляд)                           дуга, снятая с модели в Blender (tools/blender/smear.py)
# Своё оружие добавь строкой в LOOK: край, тело, тень, древко, толщина, швы, доля головы.
const PX := 1.5
const POOL := 14
const SOLID := 0.095                # столько дуга цельная
const Pix := preload("res://pix.gd")
const LOOK := {
	"knife": ["f4fbff", "aebfce", "5a6a86", "74452c", 13.0, 0.0, 0.0],
	"pchak": ["f4fbff", "b9c8d4", "4a2c34", "4a2c34", 16.0, 0.0, 0.0],
	"sabre": ["f6fcff", "aebfce", "5a6a86", "8a2a34", 25.0, 0.0, 0.0],
	"shamshir": ["dffcf4", "7fd8d0", "2f6f7c", "1f5a66", 23.0, 0.0, 0.0],
	"blade": ["fff0b8", "9fdcd8", "2f5f8a", "24406e", 27.0, 0.0, 0.0],
	"axe": ["eef6fa", "9fb2c2", "4f5f7a", "8a5434", 40.0, 6.0, 0.62],
	"halberd": ["eef6fa", "8fa6ba", "4d6a86", "a8683a", 36.0, 7.0, 0.62],
	"mace": ["ffe9a0", "e0a838", "8a5a24", "74452c", 38.0, 6.0, 0.66],
	"hammer": ["dfeaf2", "8a9cb8", "465474", "a8683a", 46.0, 5.0, 0.68],
	"sickle": ["d8fff6", "6fd8cc", "2f7f86", "a8683a", 21.0, 0.0, 0.0],
	"spear": ["f4fbff", "c8a070", "7a4a2c", "a8683a", 17.0, 0.0, 0.0],
	"shield": ["eef6fa", "c04a4c", "6a2834", "74452c", 52.0, 0.0, 0.0],
	"boot": ["e8b07a", "a86444", "5a3030", "4a4e6b", 30.0, 0.0, 0.0],
	"fist": ["ffd8a8", "d8905c", "8a4a38", "8a4a38", 26.0, 4.0, 0.0],
	"claw": ["fff4e0", "d8c8b0", "7a5a48", "7a5a48", 15.0, 0.0, 0.0],
	"wave": ["fff6e0", "d8ccb4", "8a7c74", "8a7c74", 9.0, 0.0, 0.0],
	"bones": ["f2ffff", "a8d8e4", "3f6f8a", "9a4a2c", 28.0, 0.0, 0.0],
}
const OF := {"dagger": "knife", "pchak": "pchak", "bl_pchak": "pchak", "sword": "sabre", "shamshir": "shamshir", "bl_sabre": "blade", "bl_star": "blade", "axe": "axe", "halberd": "halberd", "mace": "mace",
	"warhammer": "hammer", "sickle": "sickle", "spear": "spear", "shield": "shield"}

var list: Array = []                # живые махи: {node, who, off, t, life…}
var free: Array = []                # листы, что ждут
var home: Node2D = null
var off := false
var turn := 0                       # который удар вора
var rng := RandomNumberGenerator.new()


# удар вора: радиус и раствор берём у самого оружия
func hero(g, w: Dictionary, spin: bool) -> void:
	var h = g.hero
	var kind := of(String(w["spr"]))
	var reach := float(w["range"])
	var arc := float(w["arc"])
	var way := 1.0 if cos(h.face) >= -0.01 else -1.0
	turn += 1
	if spin:
		swing(g, h, kind, reach, h.face + PI, TAU, 1.0, 0.24)
	elif kind in ["spear", "shield"]:
		stab(g, h, kind, reach, h.face)
	elif kind in ["hammer", "mace"] or kind == "axe" and turn % 2 == 1:
		chop(g, h, kind, reach, h.face, arc)
	elif kind in ["halberd", "axe"]:
		swing(g, h, kind, reach, h.face, arc, way, 0.24)
	elif kind == "sickle":
		swing(g, h, kind, reach, h.face, arc, -way)
	elif kind == "knife" and h.combo == 0 and g.kit == "knife":
		swing(g, h, kind, reach, h.face, arc, 1.0, 0.18)
		stab(g, h, "knife", reach, h.face, 0.2)                     # третий удар — выпад
	else:
		swing(g, h, kind, reach, h.face, arc, -1.0 if h.reverse_cut or kind == "knife" and h.combo == 2 else 1.0, 0.18 if kind in ["knife", "pchak"] else 0.21)
		if w.has("double") or w["spr"] == "pchak":
			swing(g, h, kind, reach * 0.86, h.face, arc * 0.8, 1.0 if h.reverse_cut else -1.0, 0.18, 34.0, 0.06)      # второй укол следом


# чем машет стражник или разбойник: то же, что нарисовано у него в руке
static func arm(e) -> String:
	if e.type == "hound":
		return "claw"
	if not e.armed:
		return "fist"
	if e.type == "shield":
		return "mace"
	if e.gang:
		return {"dagger": "knife", "mace": "mace"}.get(e.wid, "shamshir")
	return "spear" if e.type == "guard" and e.wid != "sabre" else "sabre"


# удар стражника. half — половина раствора, в котором он задевает
func foe(g, e, reach: float, half: float) -> void:
	var a: float = (e.atk_dir as Vector2).angle()
	var kind := arm(e)
	var way := 1.0 if cos(a) >= -0.01 else -1.0
	match form(e):
		"stab": stab(g, e, kind, reach, a)
		"chop": chop(g, e, kind, reach, a, half * 2.0)
		"back": swing(g, e, kind, reach, a, half * 2.0, -way)
		_: swing(g, e, kind, reach, a, half * 2.0, way)
	e.cut += 1


# каким ударом занят сейчас: пока машет, счётчик уже показывает на следующий
static func now(e) -> String:
	var row: Array = TURNS[arm(e)]
	return row[posmod(int(e.cut) - (1 if e.swing > 0.0 else 0), row.size())]


# удары одного бойца идут по очереди и выглядят по-разному: сбоку, обратно, сверху, укол. Урон и зона у всех одни
const TURNS := {"spear": ["stab", "stab", "side"], "sabre": ["side", "back", "chop"], "shamshir": ["side", "back"], "knife": ["stab", "side", "back"], "mace": ["chop", "side"], "fist": ["stab", "side"], "claw": ["side", "back"]}
static func form(e) -> String:
	var row: Array = TURNS[arm(e)]
	return row[int(e.cut) % row.size()]


# чем бьёт: по картинке оружия
static func of(spr: String) -> String:
	return OF.get(spr, "sabre")


func _node(g) -> Node2D:
	if home != g.world:
		home = g.world
		free = []
		list = []
	if not free.is_empty():
		return free.pop_back()
	if list.size() >= POOL:
		var old: Dictionary = list.pop_front()
		return old["node"]
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.use_parent_material = false
	var m := ShaderMaterial.new()
	m.shader = load("res://smear.gdshader")
	n.material = m
	n.draw.connect(func():
		var s: float = n.get_meta("size", 0.0)
		n.draw_rect(Rect2(-s, -s, s * 2.0, s * 2.0), n.get_meta("tint", Color.WHITE)))
	home.add_child(n)
	return n


func _start(g, who, kind: String, mode: int, reach: float, a: float, span: float, sense: float, life: float, up: float, wait: float) -> void:
	if off or who == null or not g._in_view(who.pos, 60.0):
		return
	var n := _node(g)
	var q: Array = LOOK.get(kind, LOOK["sabre"])
	var m: ShaderMaterial = n.material
	for k in 4:
		m.set_shader_parameter(["rim", "body", "deep", "haft"][k], Color(q[k]))
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("band", float(q[4]))
	m.set_shader_parameter("mid", a)
	m.set_shader_parameter("span", span)
	m.set_shader_parameter("sense", sense)
	m.set_shader_parameter("segs", float(q[5]) * (span / 2.0 if mode in [0, 3] else 1.0))
	m.set_shader_parameter("head", float(q[6]))
	m.set_shader_parameter("seed", rng.randf_range(0.0, 9.0))
	n.set_meta("size", ceilf((reach + 4.0) / PX) * PX)
	list.append({"node": n, "who": who, "up": up, "t": -wait, "life": life, "kind": kind, "mode": mode, "reach": reach, "a": a, "span": span})
	_place(list[-1])
	n.queue_redraw()


# дуга вокруг бьющего. sense 1 — по часовой, -1 — обратно
func swing(g, who, kind: String, reach: float, a: float, span: float, sense := 1.0, life := 0.21, up := 28.0, wait := 0.0) -> void:
	_start(g, who, kind, 0, reach, a, minf(span, TAU * 0.98), sense, life, up, wait)


# удар сверху: оружие идёт через голову и падает впереди. Кого заденет сбоку, показывает волна пыли
func chop(g, who, kind: String, reach: float, a: float, span: float, life := 0.24, up := 28.0) -> void:
	swing(g, who, "wave", reach, a, span, 1.0, 0.16, 8.0, 0.05)
	_start(g, who, kind, 3, reach, a, 2.5, 1.0 if cos(a) >= 0.0 else -1.0, life, up, 0.0)


# прямой мах: копьё, нога, щит
func stab(g, who, kind: String, reach: float, a: float, life := 0.19, up := 30.0, wait := 0.0) -> void:
	_start(g, who, kind, 2 if kind in ["shield", "boot", "fist"] else 1, reach, a, 1.0, 1.0, life, up, wait)


func _place(q: Dictionary) -> void:
	var n: Node2D = q["node"]
	n.position = (((q["who"].pos as Vector2) - Vector2(0, q["up"])) / PX).round() * PX
	var m: ShaderMaterial = n.material
	var t: float = q["t"]
	n.visible = t >= 0.0
	m.set_shader_parameter("grow", clampf(0.62 + t / 0.045 * 0.38, 0.62, 1.0))
	# сперва цельная, потом рвётся
	m.set_shader_parameter("ph", 0.42 * t / SOLID if t < SOLID else 0.42 + 0.58 * (t - SOLID) / maxf(0.01, float(q["life"]) - SOLID))


func step(dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var q: Dictionary = list[i]
		q["t"] += dt
		if q["t"] >= q["life"]:
			q["node"].visible = false
			free.append(q["node"])
			list.remove_at(i)
		else:
			_place(q)


func clear() -> void:
	for q in list:
		q["node"].visible = false
		free.append(q["node"])
	list = []


# ---------- дуга, снятая с самой модели ----------
# рядом с полосой движения лежит art/fx/smear_<кто>_<движение>.webp: пять сторон, шесть кадров
const CELL := {"dev_lift": [300, 270, 62], "calf_lift": [186, 166, 38], "golem_slam": [270, 250, 76]}
const FRAMES := 6
const SHOW := 0.24                  # столько дуга живёт
static var _sheets := {}


static func sheet(key: String) -> Texture2D:
	if not _sheets.has(key):
		var im: Image = Pix.Hero3D._read("res://art/fx/smear_%s.webp" % key, true)
		_sheets[key] = null if im == null else ImageTexture.create_from_image(im)
	return _sheets[key]


# замах: быстро поднял, долго держит над головой, рухнул. t из dur секунд — кадр полосы "lift"
static func raise(t: float, dur: float) -> int:
	var u := t / dur
	return int(u / 0.30 * 3.0) if u < 0.30 else (3 if u < 0.92 else 4)


# t — сколько прошло с удара
static func baked(c: CanvasItem, kind: String, anim: String, t: float, at: Vector2, look: Vector2) -> void:
	var key := kind + "_" + anim
	if t < 0.0 or t >= SHOW or not Pix.Hero3D.on or not CELL.has(key) or sheet(key) == null:
		return
	var w: int = CELL[key][0]
	var h: int = CELL[key][1]
	var side: Array = Pix.Thief.facing(look)
	var row := ["down", "se", "right", "ne", "up"].find(side[0])
	var to := Rect2(roundf(at.x - w * PX * 0.5), roundf(at.y - (h - int(CELL[key][2]) + 4) * PX), w * PX, h * PX)
	if side[1]:
		to.size.x = -to.size.x
	c.draw_texture_rect_region(sheet(key), to, Rect2(int(t / SHOW * FRAMES) * w, row * h, w, h), Color(1.28, 1.22, 1.12))
