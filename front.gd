extends RefCounted
# Передний план: купола и кроны, что поднимаются из-за нижних стен ближе к зрителю.
# Плывут чуть быстрее камеры, поэтому у улицы появляется глубина. Возле вора бледнеют.
const Pix = preload("res://pix.gd")
const Roofs = preload("res://roofs.gd")
const DRIFT := 0.12
var list: Array = []         # [место основания, текстура, верх над основанием]
var g


# куполов много, а видов мало: одинаковые рисуются один раз
static var _domes := {}
static func _dome(r: int, look: Array, snow: bool) -> Texture2D:
	var id := "%d:%s:%s" % [r, look[2], snow]
	if not _domes.has(id):
		var im := Image.create(r * 2 + 8, int(r * 2.2) + 14, false, Image.FORMAT_RGBA8)
		Roofs.dome(im, Vector2i(r + 4, im.get_height() - 1), r, look[2], look[3], snow)
		_domes[id] = ImageTexture.create_from_image(im)
	return _domes[id]


func fill(game) -> void:
	g = game
	list.clear()
	var lvl = g.lvl
	var look: Array = Roofs.LOOK.get(lvl.look, Roofs.LOOK["bazaar"])
	var last := -99
	for y in range(1, lvl.H - 3):
		last = -99
		for x in range(3, lvl.W - 3):
			if not lvl.is_floor(x, y - 1) or x - last < 7:
				continue
			var clear := true
			for i in range(-2, 3):
				for j in 4:
					if lvl.is_floor(x + i, mini(lvl.H - 1, y + j)): clear = false
			if not clear or Pix._h(x, y, 611) > 0.55:
				continue
			last = x
			var tex: Texture2D
			if g.town != null:
				look = Roofs.LOOK.get(g.town.look_near(x, y), Roofs.LOOK["bazaar"])
			if Pix._h(y, x, 612) < 0.62 or lvl.look in ["registan", "palace"]:
				tex = _dome(24 + int(Pix._h(x, y, 613) * 4.0) * 3, look, lvl.season == 3)
			else:
				tex = Pix.tex("tut", lvl.season)
			var high := tex.get_height() * 1.5
			list.append([Vector2((x + 0.5) * 48.0, y * 48.0 + high - 6.0), tex, high])


func draw(c: CanvasItem) -> void:
	var mid: Vector2 = g.cam + Vector2(640, 360)
	var big: Array = g.props.filter(func(p): return p.has("big"))
	for f in list:
		var at: Vector2 = f[0]
		at += (at - mid) * DRIFT
		if not g._in_view(at - Vector2(0, f[2] * 0.5), 140.0):
			continue
		var tex: Texture2D = f[1]
		var size := tex.get_size() * 1.5
		var box := Rect2((at - Vector2(size.x * 0.5, size.y)).round(), size)
		if big.any(func(p): return p["big"].intersects(box)):
			continue           # не заслонять Гур-Эмир и другие большие здания
		var still := Rect2(f[0] - Vector2(size.x * 0.5, size.y), size).grow(-10.0)
		if g.lvl.city.fronts.any(func(h): return h.has("pic") and still.intersects(Rect2(Vector2(h["p"]) * 3.0 - Vector2(0, 170), Vector2(192, 170)))):
			continue           # и дома из Blender
		var a := 1.0
		for e in [g.hero] + g.net.friends(g) + g.enemies:
			if box.grow(6.0).has_point(e.pos + Vector2(0, -20)) or box.has_point(e.pos + Vector2(0, -60)):
				a = 0.25
		c.draw_texture_rect(tex, box, false, Color(0.60, 0.58, 0.66, a))
