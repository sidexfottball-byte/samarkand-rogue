extends RefCounted
# Экран без лишних плашек: лицо вора в кольце опыта, рядом сердца, еда и вода, внизу слева тонкие полоски без рамок.
# То, что сейчас ни о чём не говорит, не показываем: шум в тишине, тепло вне зимы, целую броню.
const Pix := preload("res://pix.gd")
const Frame := preload("res://frame.gd")
const Skills := preload("res://skills.gd")

const FACE := Vector2(52, 50)       # середина лица
const R := 27.0
const FIRST := Vector2(104, 28)     # первое сердце
const STEP := 20                    # между сердцами
const COINS := Vector2(38, 104)
const ROW := {"warm": 662.0, "light": 682.0, "noise": 702.0}      # у каждой полоски своё место, чтобы не прыгали
const INK := Color(0.07, 0.05, 0.05, 0.85)
const NOTE := Color("f6e6c4")

static var _pics := {}
static var _soft: GradientTexture2D
static var _quiet := 0.0            # сколько ещё показывать шум после тишины
static var _seen := 0.0


# рядом со всеми деньгами: мешочек и сколько из них при себе (попадёшься — пропадут). Возвращает, где надпись кончилась
static func pocket(g, c: CanvasItem, f: Font, x: float) -> float:
	var n: int = g.hero.coins
	if n <= 0:
		return x
	var o := Vector2(roundf(x) + 22.0, COINS.y)
	c.draw_circle(o + Vector2(0, 2), 8.5, INK)
	c.draw_rect(Rect2(o + Vector2(-5, -10), Vector2(10, 7)), INK)
	c.draw_circle(o + Vector2(0, 2), 6.5, Color("a8602a"))
	c.draw_rect(Rect2(o + Vector2(-3, -8), Vector2(6, 4)), Color("c98a4a"))
	c.draw_rect(Rect2(o + Vector2(-4, -5), Vector2(8, 2)), Color("ffd34e"))
	g._ink(c, f, o + Vector2(13, 6), str(n), HORIZONTAL_ALIGNMENT_LEFT, 72.0, 15, NOTE)
	return o.x + 13.0 + f.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x

# мягкая тень в углу вместо плашки: буквы видны и на снегу, и на кирпиче
static func shade(c: CanvasItem, at: Vector2, half: Vector2, a := 0.5) -> void:
	if _soft == null:
		var gr := Gradient.new()
		gr.colors = PackedColorArray([Color(0.06, 0.04, 0.06, 1), Color(0.06, 0.04, 0.06, 0.75), Color(0.06, 0.04, 0.06, 0)])
		gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_soft = GradientTexture2D.new()
		_soft.gradient = gr
		_soft.width = 128
		_soft.height = 128
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
	c.draw_texture_rect(_soft, Rect2(at - half, half * 2.0), false, Color(1, 1, 1, a))


static func shades(c: CanvasItem) -> void:
	shade(c, FACE + Vector2(20, 0), Vector2(260, 120), 0.45)
	shade(c, Vector2(1230, 40), Vector2(260, 120), 0.5)
	shade(c, Vector2(60, 690), Vector2(210, 80), 0.4)


static func text(c: CanvasItem, at: Vector2, s: String, size: int, col := NOTE, side := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var f := ThemeDB.fallback_font
	c.draw_string_outline(f, at, s, side, w, size, 5, INK)
	c.draw_string(f, at, s, side, w, size, col)


# голова того же вора, что бегает по городу: одежда и шапка на ней те же
static func face(g) -> Texture2D:
	var style: String = g._hero_style().trim_suffix("_torch")
	if not _pics.has(style):
		var im: Image = Pix.detailed("rig:%s:down:breathe" % style, 0).get_image().get_region(Rect2i(17, 4, 28, 28))
		im.convert(Image.FORMAT_RGBA8)
		im.resize(56, 56, Image.INTERPOLATE_NEAREST)
		for y in 56:
			for x in 56:
				if Vector2(x - 27.5, y - 27.5).length() > 27.0:
					im.set_pixel(x, y, Color(0, 0, 0, 0))
		if _pics.size() > 24:
			_pics.clear()
		_pics[style] = ImageTexture.create_from_image(im)
	return _pics[style]


# лицо, вокруг кольцо опыта, на краю уровень
static func medal(g, c: CanvasItem, o := FACE) -> void:
	c.draw_circle(o, R + 7.0, Color("140f18"))
	c.draw_circle(o, R + 1.0, Color("2f5560"))
	c.draw_texture_rect(face(g), Rect2(o - Vector2(28, 28), Vector2(56, 56)), false)
	c.draw_arc(o, R + 4.0, 0.0, TAU, 64, Color("5a4632"), 4.0, true)
	var k := clampf(float(Skills.xp) / Skills.cost(Skills.level), 0.0, 1.0)
	if k > 0.0:
		c.draw_arc(o, R + 4.0, -PI / 2.0, -PI / 2.0 + TAU * k, 64, Color("7fd06a").lerp(Color.WHITE, clampf(Skills.flash, 0.0, 1.0) * 0.6), 4.0, true)
	c.draw_arc(o, R + 1.5, 0.0, TAU, 64, Color("e2b765"), 1.5, true)
	var b := o + Vector2(23, 23)
	c.draw_circle(b, 11.0, Color("140f18"))
	c.draw_circle(b, 9.5, Color("e2b765"))
	c.draw_circle(b, 8.0, Color("3a2a26"))
	var n := str(Skills.level)
	c.draw_string(ThemeDB.fallback_font, b + Vector2(-12, 5), n, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 13 if n.length() < 3 else 10, Color("ffedc5"))


# броня: только когда побита или ещё не отошла от удара
static func coat(g, c: CanvasItem) -> void:
	if not g.Suits.KINDS.has(g.worn.body):
		return
	var firm: float = g.Suits.life(g.worn.body)
	var plate: float = g.Suits.plate(g)
	var ready: float = clampf(1.0 - g.hero.armor_cd / plate, 0.0, 1.0) if plate > 0.0 else 1.0
	if firm >= 0.5 and ready >= 1.0:
		return
	var at := FIRST + Vector2(g.hero.max_hp * STEP + 14 + (30 if g.Needs.skin else 0), 14)
	Pix.spr_center(c, "cl_" + g.dress.coat if g.worn.body == "uniform" else "c_" + g.worn.body, at, 2)
	if ready < 1.0 and firm > 0.0:
		rail(c, Rect2(at.x - 15, at.y + 20, 30, 4), ready, Color("6fe4d2"))
	if firm < 0.5:
		rail(c, Rect2(at.x - 15, at.y + 27, 30, 4), firm, Color("eabf5a") if firm > 0.22 else Color("f06954"))


static func rail(c: CanvasItem, r: Rect2, k: float, col: Color, a := 1.0) -> void:
	var h := r.size.y / 2.0
	_pill(c, r.grow(1.5), Color(0.07, 0.05, 0.07, 0.9 * a))
	_pill(c, r, Color(0.24, 0.2, 0.26, a))
	var w := r.size.x * clampf(k, 0.0, 1.0)
	if w >= r.size.y * 0.5:
		_pill(c, Rect2(r.position, Vector2(maxf(w, r.size.y), r.size.y)), Color(col, a))
		c.draw_rect(Rect2(r.position + Vector2(h, 1), Vector2(maxf(0.0, w - h * 2.0), 1.5)), Color(col.lightened(0.45), a))


static func _pill(c: CanvasItem, r: Rect2, col: Color) -> void:
	var h := r.size.y / 2.0
	c.draw_rect(Rect2(r.position + Vector2(h, 0), Vector2(maxf(0.0, r.size.x - r.size.y), r.size.y)), col)
	c.draw_circle(r.position + Vector2(h, h), h, col)
	c.draw_circle(Vector2(r.end.x - h, r.position.y + h), h, col)


static func row(c: CanvasItem, y: float, name_: String, k: float, col: Color, a := 1.0) -> void:
	var f := ThemeDB.fallback_font
	c.draw_string_outline(f, Vector2(48, y + 5), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(INK, INK.a * a))
	c.draw_string(f, Vector2(48, y + 5), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(NOTE, a))
	rail(c, Rect2(98, y - 3, 84, 7), k, col, a)


# задание внутри сценки (stage.gd): игрок сам ведёт вора, значит полоски те же, что на улице
static func quest(g, c: CanvasItem, light: float) -> void:
	shades(c)
	medal(g, c)
	g.draw_vitals(c, FIRST)
	coat(g, c)
	Pix.spr_center(c, "coin", COINS, 2)
	var f := ThemeDB.fallback_font
	var sum := str(g._means())
	g._ink(c, f, COINS + Vector2(14, 6), sum, HORIZONTAL_ALIGNMENT_LEFT, 72.0, 17, Color("f4d03f"))
	var end := pocket(g, c, f, COINS.x + 14.0 + f.get_string_size(sum, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
	g.Dishes.draw(g, c, Vector2(maxf(116.0, end + 24.0), 98))
	var clock: String = g._clock_text()
	g._ink(c, f, Vector2(0, 34), clock, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 15, Color("ffe08a"))
	c.draw_set_transform(Vector2(1234.0 - f.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 29), 0.0, Vector2(0.62, 0.62))
	g._draw_sun_icon(c, Vector2.ZERO)
	c.draw_set_transform(Vector2.ZERO)
	senses(g, c, light, g.noise_vis)


# где кончаются сердца: цель задания не заходит на них
static func edge(g) -> float:
	return FIRST.x + g.hero.max_hp * STEP + (40.0 if g.Needs.skin else 12.0)


# внизу слева: свет всегда, шум, пока слышно
static func senses(g, c: CanvasItem, light: float, noise: float) -> void:
	g.Oils.Art.hud(g, c, g.Oils)
	Frame.icon(c, Frame.LAMP, Vector2(26, ROW["light"] - 8))
	row(c, ROW["light"], "Свет", light, Color("f0bd45"))
	var dt := clampf(g.time - _seen, 0.0, 0.1)
	_seen = g.time
	_quiet = 1.5 if noise > 0.03 else maxf(0.0, _quiet - dt)
	if _quiet > 0.0:
		var a := clampf(_quiet / 0.6, 0.0, 1.0)
		c.draw_set_transform(Vector2.ZERO)
		if a >= 1.0:
			Frame.icon(c, Frame.EAR, Vector2(26, ROW["noise"] - 8))
		row(c, ROW["noise"], "Шум", noise, Color("e8704a"), a)
