extends RefCounted
# Лужи и отражения. Маска луж считается один раз на район; дождь поднимает уровень воды,
# после дождя лужи медленно сохнут, а у фонтана мокро всегда.
const Pix = preload("res://pix.gd")
const Opt := preload("res://options.gd")
var STEP := 3.0                     # мировых пикселей на точку маски
const SKY_NIGHT := Color("8a94b4")
const SKY_DAY := Color("9fc6dc")

var node: Node2D                      # отражения
var pool: Node2D                      # сама вода, под ними
var mat: ShaderMaterial
var pool_mat: ShaderMaterial
var spots: Array[Rect2] = []          # где искать воду, мировые прямоугольники
var forever: Array[Rect2] = []        # не высыхают
var list: Array = []                  # что отражается: [имя, место, масштаб, кадр, зеркало, цвет]
var g


func start(game) -> Node2D:
	g = game
	node = Node2D.new()
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mat = ShaderMaterial.new()
	mat.shader = load("res://puddle.gdshader")
	node.material = mat
	node.draw.connect(_draw)
	pool = Node2D.new()
	pool_mat = mat.duplicate()
	pool_mat.set_shader_parameter("gloss", 0.0)
	pool.material = pool_mat
	pool.show_behind_parent = true
	pool.draw.connect(_draw_pool)
	node.add_child(pool)
	return node


func _give(key: String, v) -> void:
	mat.set_shader_parameter(key, v)
	pool_mat.set_shader_parameter(key, v)


func fill() -> void:
	spots.clear()
	forever.clear()
	list.clear()
	var lvl = g.lvl
	STEP = 3.0 if g.town == null else 6.0      # на целый город хватает маски вдвое грубее
	_give("world", Vector2(lvl.W, lvl.H) * float(g.TS))
	var w := int(lvl.W * g.TS / STEP)
	var h := int(lvl.H * g.TS / STEP)
	var data := PackedByteArray()
	data.resize(w * h)
	var open := Image.create(lvl.W, lvl.H, false, Image.FORMAT_R8)
	for y in lvl.H:
		for x in lvl.W:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5) * float(g.TS)
			if g.air.outside(g, p) and not lvl.in_arik(p):
				open.set_pixel(x, y, Color.WHITE)
	var seed_n: int = hash(lvl.key) % 9973
	for p: Vector2 in g.air.patches:
		_blob(data, w, h, p + Vector2(0, 12), 74.0, 1.0, seed_n)
	# у стен под огнями и у лавок вода стоит чаще: там отражения красивее всего
	for t: Vector2 in lvl.torches:
		_wet(data, w, h, t + Vector2(20.0 * Pix._h(int(t.x), seed_n, 8) - 10.0, 104), 56.0, 0.94, seed_n)
	for l: Vector4 in g.lamps:
		_wet(data, w, h, Vector2(l.x + 14.0, l.y + 108.0), 58.0, 0.96, seed_n)
	for k in (90 if g.town == null else 900):
		var p: Vector2 = Vector2(Pix._h(k, seed_n, 3) * lvl.W, Pix._h(k, seed_n, 4) * lvl.H) * float(g.TS)
		if g.air.outside(g, p) and k % 2 == 0:
			_blob(data, w, h, p, 26.0 + 46.0 * Pix._h(k, seed_n, 5), 0.62 + 0.38 * Pix._h(k, seed_n, 6), seed_n + k)
	for pr in g.props:
		if pr["name"] == "fountain" and g.air.outside(g, pr["pos"]):
			for s in [-1, 1]:
				var p: Vector2 = pr["pos"] + Vector2(s * 78, 12 + 8 * s)
				_blob(data, w, h, p, 44.0, 1.5, seed_n + s)
				forever.append(Rect2(p - Vector2(60, 40), Vector2(120, 80)))
	_give("mask", ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_R8, data)))
	_give("open", ImageTexture.create_from_image(open))


func _wet(data: PackedByteArray, w: int, h: int, p: Vector2, r: float, deep: float, n: int) -> void:
	if g.air.outside(g, p):
		_blob(data, w, h, p, r, deep, n)


# лужа неправильной формы: овал, край которого гуляет, внутри глубже
func _blob(data: PackedByteArray, w: int, h: int, c: Vector2, r: float, deep: float, n: int) -> void:
	spots.append(Rect2(c - Vector2(r, r * 0.6) * 1.3, Vector2(r, r * 0.6) * 2.6))
	var cx := c.x / STEP
	var cy := c.y / STEP
	var rx := r / STEP
	var ry := rx * 0.5
	var a := Pix._h(n, int(cx), 1) * TAU
	var b := Pix._h(n, int(cy), 2) * TAU
	for y in range(maxi(0, int(cy - ry * 1.4)), mini(h, int(cy + ry * 1.4) + 1)):
		for x in range(maxi(0, int(cx - rx * 1.4)), mini(w, int(cx + rx * 1.4) + 1)):
			var v := Vector2((x - cx) / rx, (y - cy) / ry)
			var ang := v.angle()
			var edge := 1.0 + 0.20 * sin(ang * 3.0 + a) + 0.12 * sin(ang * 5.0 + b)
			var k := deep * (1.0 - pow(v.length() / edge, 2.0) * 0.8) if v.length() < edge * 1.1 else 0.0
			var i := y * w + x
			data[i] = maxi(data[i], int(clampf(k / 1.5, 0.0, 1.0) * 255.0))


# есть ли у ног вода, в которой видно отражение
var close: Array[Rect2] = []          # те, что сейчас в кадре
func near(p: Vector2) -> bool:
	if not Opt.v["water"]:
		return false
	if g.air.wet > 0.04:
		return true
	for r in close:
		if r.has_point(p) or r.has_point(p + Vector2(0, 40)):
			return true
	return false


func add(name: String, p: Vector2, s: int, frame: int, flip: bool, mod: Color) -> void:
	list.append([name, p, s, frame, flip, mod])


func refresh() -> void:
	node.visible = Opt.v["water"] and g.mode != "lair" and g.mode != "title" and (g.air.wet > 0.02 or not forever.is_empty())
	if not node.visible:
		return
	_give("wet", clampf(g.air.wet, 0.0, 1.0))
	_give("rain", g.air.rain)
	_give("time", fmod(g.air.elapsed, 600.0))
	node.queue_redraw()
	pool.queue_redraw()


func _draw_pool() -> void:
	var c := pool
	var wet: float = g.air.wet
	var sun: float = g.air.sun
	# вода берёт цвет неба: дальний край светлее, у ног темнее
	var sky := SKY_NIGHT.lerp(SKY_DAY, sun).lerp(Color("f0a468"), g.air.amber * 0.7)
	for r in (spots if wet > 0.02 else forever):
		if g._in_view(r.get_center(), 140.0):
			var far := Color(sky, 0.62)
			var close := Color(sky.darkened(0.62), 0.58)
			c.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([far, far, close, close]))


func _draw() -> void:
	var c := node
	var wet: float = g.air.wet
	var sun: float = g.air.sun
	# дрожащие дорожки от огней тянутся по воде к зрителю
	var hot := 1.0 - 0.75 * sun
	if wet > 0.02:
		for t: Vector2 in g.lvl.torches:
			if g._in_view(t, 220.0):
				_streak(c, t + Vector2(0, 60), 190.0, 24.0, Color(1.0, 0.66, 0.30, 1.0 * hot), t.x)
	for l: Vector4 in g.lamps:
		var p := Vector2(l.x, l.y + 70.0)
		if g._in_view(p, 220.0) and near(p):
			_streak(c, p, 170.0, 20.0, Color(1.0, 0.82, 0.48, 1.0 * hot), l.x)
	for m in list:
		var t: Texture2D = Pix.detailed(m[0], m[3]) if m[0].begins_with("rig:") else Pix.tex(m[0], m[3])
		var sz: Vector2 = t.get_size() * (m[2] * 0.5)
		var x := roundf(m[1].x - sz.x * 0.5)
		c.draw_texture_rect(t, Rect2(x, m[1].y - 3.0, -sz.x if m[4] else sz.x, -sz.y), false, m[5])


func _streak(c: Node2D, p: Vector2, long: float, w: float, col: Color, seed_x: float) -> void:
	var n := int(long / 6.0)
	for k in n:
		var f := float(k) / n
		var wide := w * (1.0 - f * 0.45) * (0.62 + 0.38 * sin(k * 2.3 + seed_x + g.air.elapsed * 5.0))
		var dx := sin(k * 1.3 + g.air.elapsed * 2.4 + seed_x) * 3.0
		c.draw_rect(Rect2(((p + Vector2(dx - wide, k * 6)) / 1.5).round() * 1.5, Vector2(wide * 2.0, 4.5)), Color(col, col.a * (1.0 - f) * (1.0 - f * 0.4)))
