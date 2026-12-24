extends RefCounted
# Лук, арбалет, ружьё, мушкетон и праща в руках вора. Для каждого кадра снят готовый слой: оружие стоит между настоящими ладонями,
# тетива тянется рукой, шомпол ходит, ремни пращи качаются, а то, что закрыли тело и рука, уже вырезано (tools/blender/hold.py).
# Слой есть и в покое. Прицел между сторонами: пять поворотов через 10 градусов. Прежний вор (F2) рисуется по-старому в game.gd.
const Pix := preload("res://pix.gd")
const Hero3D := preload("res://hero3d.gd")
const Feats := preload("res://feats.gd")
const TABLES := {
	"matchlock": preload("res://art/hold/matchlock.gd"), "scatter": preload("res://art/hold/scatter.gd"), "crossbow": preload("res://art/hold/crossbow.gd"),
	"bow": preload("res://art/hold/bow.gd"), "sling": preload("res://art/hold/sling.gd"),
}
const PAIR := ["matchlock", "scatter", "crossbow"]            # несёт обеими руками: своя походка у верха тела
const TURNED := ["fire", "gun_low", "blast", "hip", "loose", "drawbow", "bow_low"]
const LOAD := ["reload", "prime", "span"]
const FACE := {"right": 0.0, "se": 45.0, "down": 90.0, "ne": -45.0, "up": -90.0}
const LONG := {"matchlock": 33.0, "scatter": 21.0, "crossbow": 24.0, "bow": 18.0}      # от ладони до дула, точек картинки
static var _art := {}
static var _texs := {}


static func id(g) -> String:
	var w: String = Feats.id(g)
	return w if TABLES.has(w) and Hero3D.on else ""


static func idle(g) -> bool:
	var h = g.hero
	return h.carry == null and h.steal == null and h.pick == null and not g.houses.bare()


# ружья и арбалет в покое и на ходу держит двумя руками. С факелом в левой руке не выйдет
static func ported(g) -> bool:
	return id(g) in PAIR and idle(g) and g.hero.torch != 2 and g.hero_drag == null


static func port(g) -> Array:
	var h = g.hero
	if h.sneaking and not h.moving:
		return ["port_low", int(h.t * 1.5) % 2]
	return ["port", int(h.t * 4.0) % 8]


# ---------- раскрутка пращи ----------

static func whirling(g) -> bool:
	var h = g.hero
	return h.charge > 0.0 and h.atk_t <= 0.0 and id(g) == "sling" and not Feats.LIST.has("sling")


static func tick(g, dt: float) -> void:
	var h = g.hero
	if whirling(g):
		var was: int = int(h.spun) / 12
		h.spun = (h.spun if h.charge > dt * 1.5 else 3.0) + dt * (22.0 + 30.0 * h.charge / Feats.FULL)
		if int(h.spun) / 12 != was:
			g._sfx("sw_light", null, -14.0 + 8.0 * h.charge / Feats.FULL, 0.1)
	elif id(g) == "sling":
		h.spun = 0.0


# ---------- рисунок ----------

static func _entry(g) -> Array:
	var w := id(g)
	if w == "":
		return []
	var look: Array = g.hero_look
	var anim := String(look[1]).trim_prefix("upper_")
	var smooth := anim.begins_with("smooth_")
	anim = anim.trim_prefix("smooth_")
	var table: Dictionary = TABLES[w].AT
	if not table.has(anim):
		return []
	var df: Array = Pix.Thief.facing(Vector2.from_angle(look[3]))
	var all: PackedInt32Array = table[anim]
	var wide := 5 if anim in TURNED else 1
	var n := all.size() / (30 * wide)
	var i := Hero3D.DIRS.find(df[0]) * n + (roundi(look[2] / 24.0 * (n - 1)) if smooth else posmod(look[2], n))
	if wide > 1:
		var aim: Vector2 = g._shot_dir()
		if aim.is_zero_approx():
			aim = Vector2.from_angle(look[3])
		if df[1]:
			aim.x = -aim.x
		var off := clampi(roundi(-angle_difference(deg_to_rad(FACE[df[0]]), aim.angle()) / deg_to_rad(10.0)), -2, 2)
		i = i * 5 + 2 + off
		if all[i * 6 + 2] == 0:
			i += -off            # прицел ещё не поднят: такой кадр один
	return [w, all.slice(i * 6, i * 6 + 6), df[1]]


# это оружие сейчас ведёт готовый слой
static func mine(g) -> bool:
	var h = g.hero
	if id(g) == "" or h.kick_t > 0.0 or h.throwing:
		return false
	if h.atk_t <= 0.0 and not Feats.charging(g) and not whirling(g) and not idle(g):
		return false
	return not _entry(g).is_empty()


static func draw(g, mod: Color) -> void:
	var q := _entry(g)
	if q.is_empty() or q[1][2] == 0:
		return
	var r: PackedInt32Array = q[1]
	var h = g.hero
	if h.charge > 0.0 and h.atk_t <= 0.0:
		h.tip = muzzle(g, g._hand(g.hero_look[0], g.hero_look[1], g.hero_look[2], g.hero_look[3], h.pos), g._shot_dir())
	if h.fired and h.atk_cd > 0.0 and h.atk_t <= 0.0 and q[0] == "matchlock":
		# сколько осталось до выстрела: у ног
		g.world.draw_rect(Rect2(h.pos + Vector2(-20, 5), Vector2(40, 4)), Color("281d2a"))
		g.world.draw_rect(Rect2(h.pos + Vector2(-20, 5), Vector2(40 * g._reload_phase(), 4)), Color("ffcf78"))
	var lift: Color = g._skin_light(g.hero.pos)
	mod = Color(mod.r * lift.r, mod.g * lift.g, mod.b * lift.b, mod.a)
	var at: Vector2 = g.hero.pos
	var x := roundf(at.x - 46.5)
	var y := roundf(at.y - 90.0) + r[5] * 1.5
	var t := _tex(q[0], r)
	if q[2]:
		g.world.draw_texture_rect(t, Rect2(x + 93.0 - (r[4] + r[2]) * 1.5, y, -r[2] * 1.5, r[3] * 1.5), false, mod)
	else:
		g.world.draw_texture_rect(t, Rect2(x + r[4] * 1.5, y, r[2] * 1.5, r[3] * 1.5), false, mod)


static func _tex(w: String, r: PackedInt32Array) -> Texture2D:
	var key := "%s:%d:%d:%s" % [w, r[0], r[1], Hero3D.lit]
	if not _texs.has(key):
		if not _art.has(w):
			_art[w] = Hero3D._read("res://art/hold/%s.webp" % w, true)
		var im: Image = _art[w]
		var box := Rect2i(r[0], r[1], r[2], r[3])
		_texs[key] = Pix._relief(im.get_region(box), im.get_region(Rect2i(box.position + Vector2i(0, im.get_height() / 2), box.size)) if Hero3D.lit else null)
	return _texs[key]


# где дуло или нос стрелы: ствол, что смотрит на нас или от нас, на экране короче
static func muzzle(g, hand: Vector2, dir: Vector2) -> Vector2:
	return hand + dir * float(LONG.get(id(g), 20.0)) * 1.5 * lerpf(0.66, 1.0, dir.x * dir.x)
