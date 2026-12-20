extends RefCounted
# Карта района: комнаты и коридоры, запекание большой картинки, проходимость, поиск пути.
# Мир: плитка 16 пикселей арта, на экране x3, то есть 48 мировых пикселей.

const Pix := preload("res://pix.gd")
const TILE := 16
const TS := 48.0
const W := 64
const H := 44

# комнаты: x, y, ширина, высота, шаг факелов (0 — без факелов), название
const ROOMS := [
	[4, 30, 14, 9, 6, "yard"],
	[22, 22, 26, 17, 6, "market"],
	[52, 26, 9, 10, 6, "tea"],
	[22, 10, 26, 6, 12, "alley"],
	[6, 8, 12, 8, 8, "vault"],
	[52, 8, 10, 10, 6, "gate"],
]
# коридоры между комнатами: x, y, ширина, высота
const HALLS := [
	[18, 34, 4, 2],
	[48, 30, 4, 2],
	[24, 16, 3, 6],
	[44, 16, 3, 6],
	[18, 11, 4, 2],
	[48, 11, 4, 2],
	[56, 18, 2, 8],
]

var key := "bazaar"
var grid: Array = []
var torches: Array = []       # Vector2, мировые координаты пламени
var texture: ImageTexture
var astar: AStarGrid2D
var gate_pos := Vector2(57.0 * 48.0, 9.4 * 48.0)


func build() -> void:
	grid = []
	for y in H:
		var row := []
		row.resize(W)
		row.fill(0)
		grid.append(row)
	for r in ROOMS:
		_carve(r[0], r[1], r[2], r[3])
	for r in HALLS:
		_carve(r[0], r[1], r[2], r[3])
	_bake()
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, W, H)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in H:
		for x in W:
			if not is_floor(x, y):
				astar.set_point_solid(Vector2i(x, y), true)


func _carve(x: int, y: int, w: int, h: int) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			grid[yy][xx] = 1


func is_floor(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= W or y >= H:
		return false
	return grid[y][x] == 1


func tile_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TS), floori(p.y / TS))


func center_of(t: Vector2i) -> Vector2:
	return (Vector2(t) + Vector2(0.5, 0.5)) * TS


func room_name_at(x: int, y: int) -> String:
	for r in ROOMS:
		if x >= r[0] and y >= r[1] and x < r[0] + r[2] and y < r[1] + r[3]:
			return r[5]
	return ""


func room_step_at(x: int, y: int) -> int:
	for r in ROOMS:
		if x >= r[0] and y >= r[1] and x < r[0] + r[2] and y < r[1] + r[3]:
			return r[4]
	return 0


func _bake() -> void:
	var p: Dictionary = Pix.PAL[key]
	var im := Image.create(W * TILE, H * TILE, false, Image.FORMAT_RGBA8)
	im.fill(p["void"])
	# пол
	for y in H:
		for x in W:
			if is_floor(x, y):
				_floor_tile(im, p, x, y)
	# ковры: чайхана и хранилище
	Pix._carpet(im, p, Rect2i(53 * TILE, 27 * TILE, 7 * TILE, 8 * TILE), 3)
	Pix._carpet(im, p, Rect2i(8 * TILE, 10 * TILE, 8 * TILE, 4 * TILE), 5)
	# факелы: по лицевым стенам
	var torch_cells := []
	for y in H:
		for x in range(1, W - 1):
			if is_floor(x, y) or not is_floor(x, y + 1):
				continue
			if is_floor(x - 1, y) or is_floor(x + 1, y):
				continue
			var st := room_step_at(x, y + 1)
			if st == 0 or x % st != st / 2:
				continue
			if x >= 54 and x <= 59 and y == 7:
				continue
			torch_cells.append(Vector2i(x, y))
	var torch_xs := []
	for c in torch_cells:
		torch_xs.append(c.x * TILE + 8)
	# лицевая стена одной полосой
	var strip := Image.create(W * TILE, 32, false, Image.FORMAT_RGBA8)
	strip.fill(Color(0, 0, 0, 0))
	Pix._wall_face(strip, p, 0, 0, W * TILE, 7, torch_xs)
	for y in H:
		for x in W:
			if is_floor(x, y):
				continue
			var px := x * TILE
			var py := y * TILE
			if is_floor(x, y + 1):
				im.blit_rect(strip, Rect2i(px, 16, TILE, 16), Vector2i(px, py))
			elif is_floor(x, y + 2):
				im.blit_rect(strip, Rect2i(px, 0, TILE, 16), Vector2i(px, py))
			elif is_floor(x, y - 1):
				Pix._bottom_wall(im, p, px, py, TILE, 7)
			elif is_floor(x + 1, y) or is_floor(x - 1, y):
				Pix._side_wall(im, p, px, py, TILE, is_floor(x + 1, y), 7)
			elif _near_floor(x, y):
				_cap_tile(im, p, x, y)
	# тени стен на пол
	for y in H:
		for x in W:
			if not is_floor(x, y):
				continue
			var px := x * TILE
			var py := y * TILE
			if not is_floor(x, y - 1):
				Pix._darken(im, px, py, TILE, 12, func(_x, yy): return 0.62 * pow(1.0 - float(yy) / 12.0, 1.4))
			if not is_floor(x - 1, y):
				Pix._darken(im, px, py, 9, TILE, func(xx, _y): return 0.5 * pow(1.0 - float(xx) / 9.0, 1.4))
			if not is_floor(x + 1, y):
				Pix._darken(im, px + TILE - 9, py, 9, TILE, func(xx, _y): return 0.5 * pow(float(xx) / 9.0, 1.4))
			if not is_floor(x, y + 1):
				Pix._darken(im, px, py + TILE - 5, TILE, 5, func(_x, yy): return 0.3 * (float(yy) / 5.0))
	# кронштейны факелов и позиции света
	torches = []
	var tb := Pix.img("torch")
	for c in torch_cells:
		var cx: int = c.x * TILE + 8
		var top: int = (c.y - 1) * TILE
		im.blend_rect(tb, Rect2i(0, 0, tb.get_width(), tb.get_height()), Vector2i(cx - 2, top + 12))
		torches.append(Vector2(cx + 1, top + 15) * 3.0)
	_gate(im, p)
	texture = ImageTexture.create_from_image(im)


func _near_floor(x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if is_floor(x + dx, y + dy):
				return true
	return false


func _cap_tile(im: Image, p: Dictionary, x: int, y: int) -> void:
	var base: Color = Color(p["wall2"]).darkened(0.5)
	for ly in TILE:
		for lx in TILE:
			var c := base
			if Pix._h(x * TILE + lx, y * TILE + ly, 31) < 0.12:
				c = c.darkened(0.15)
			im.set_pixel(x * TILE + lx, y * TILE + ly, c)


func _floor_tile(im: Image, p: Dictionary, tx: int, ty: int) -> void:
	var parity := (tx + ty) % 2 == 0
	var dark_tile: bool = Pix._h(tx, ty, 12) > 0.82
	for ly in TILE:
		for lx in TILE:
			var base: Color = p["floor1"] if parity else p["floor2"]
			if dark_tile:
				base = base.darkened(0.07)
			var gx := tx * TILE + lx
			var gy := ty * TILE + ly
			var n: float = Pix._h(gx, gy, 7)
			if n < 0.09:
				base = base.darkened(0.14)
			elif n > 0.95:
				base = base.lightened(0.1)
			if lx == TILE - 1 or ly == TILE - 1:
				base = p["grout"]
			elif lx == 0 or ly == 0:
				base = base.lerp(p["hi"], 0.55)
			im.set_pixel(gx, gy, base)


# ворота на выход: арка в северной стене двора
func _gate(im: Image, p: Dictionary) -> void:
	var x0 := 56 * TILE
	var y0 := 6 * TILE
	var gold: Color = p["gold"]
	var frame := Color(gold).darkened(0.2)
	for yy in range(4, 32):
		for xx in range(0, 32):
			var edge := xx < 3 or xx > 28 or yy < 7
			var arch_cut := false
			var dx := absf(float(xx) - 15.5) / 12.5
			var top := 5.0 + (1.0 - sqrt(maxf(0.0, 1.0 - dx * dx))) * 9.0
			if float(yy) < top:
				arch_cut = true
			if arch_cut:
				continue
			var col: Color = frame if (xx < 4 or xx > 27 or float(yy) < top + 2.0) else Color("1a1228")
			if col == Color("1a1228") and (xx % 5 == 2):
				col = Color("2b2142")
			if col == Color("1a1228") and yy > 14 and yy < 17:
				col = Color("3a2c5a")
			Pix._p(im, x0 + xx, y0 + yy, col)
	# замок
	Pix._r(im, x0 + 14, y0 + 17, 4, 5, Color("f2c230"))
	Pix._r(im, x0 + 15, y0 + 18, 2, 2, Color("14101c"))


func path(from: Vector2, to: Vector2) -> Array:
	var a := tile_of(from)
	var b := tile_of(to)
	if not astar.is_in_boundsv(a) or not astar.is_in_boundsv(b):
		return []
	if astar.is_point_solid(a):
		return []
	if astar.is_point_solid(b):
		return []
	return astar.get_id_path(a, b)


func los(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(d.length() / 14.0) + 1
	for i in range(1, n):
		var q := a + d * (float(i) / float(n))
		var t := tile_of(q)
		if not is_floor(t.x, t.y):
			return false
	return true
