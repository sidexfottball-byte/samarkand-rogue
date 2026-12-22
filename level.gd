extends RefCounted
# Карта района: комнаты и коридоры, запекание большой картинки, проходимость, поиск пути.
# Мир: плитка 16 пикселей арта, на экране x3, то есть 48 мировых пикселей.

const Pix := preload("res://pix.gd")
const TILE := 16
const TS := 48.0
const W := 64
const H := 44

# Районы: комнаты (x, y, ширина, высота, шаг факелов, название), коридоры (x, y, ширина, высота),
# ковры (x, y, ширина, высота, зерно), ворота на выход (плитка верхнего левого угла арки),
# старт героя, место подкрепления по колоколу, пол из кирпича, пештаки (порталы медресе).
const DISTRICTS := {
	"bazaar": {
		"rooms": [
			[4, 30, 14, 9, 6, "yard"],
			[22, 22, 26, 17, 6, "market"],
			[52, 26, 9, 10, 6, "tea"],
			[22, 10, 26, 6, 12, "alley"],
			[6, 8, 12, 8, 8, "vault"],
			[52, 8, 10, 10, 6, "gate"],
		],
		"halls": [[18, 34, 4, 2], [48, 30, 4, 2], [24, 16, 3, 6], [44, 16, 3, 6], [18, 11, 4, 2], [48, 11, 4, 2], [56, 18, 2, 8]],
		"carpets": [[53, 27, 7, 8, 3], [8, 10, 8, 4, 5]],
		"gate": Vector2i(56, 6),
		"start": Vector2(6.5, 35.5),
		"bell": Vector2(20.5, 34.6),
		"brick": [],
		"pish": [],
	},
	# Регистан: площадь, три медресе (Улугбек на западе, Шердор на востоке, Тилля-Кори на севере),
	# библиотека Улугбека, галереи, южный въезд с люком в кяриз.
	"registan": {
		"rooms": [
			[26, 38, 12, 5, 6, "south"],
			[18, 20, 28, 16, 7, "square"],
			[3, 18, 12, 14, 6, "ulugbek"],
			[3, 6, 12, 8, 6, "library"],
			[22, 6, 20, 8, 6, "tillakori"],
			[49, 7, 12, 7, 6, "gallery"],
			[49, 18, 12, 14, 6, "shirdor"],
		],
		"halls": [[30, 36, 4, 2], [15, 26, 3, 3], [46, 26, 3, 3], [4, 14, 3, 4], [15, 9, 7, 3], [24, 14, 3, 6], [37, 14, 3, 6], [42, 9, 7, 3], [50, 14, 3, 4]],
		"carpets": [[6, 9, 7, 3, 4], [27, 9, 10, 3, 6]],
		"gate": Vector2i(31, 4),
		"start": Vector2(32.0, 41.3),
		"bell": Vector2(31.0, 39.6),
		"brick": ["square", "south"],
		# пештаки: центр по x в пикселях арта, ряд лицевой стены (плитка), ширина, узор
		"pish": [[152, 16, 72, "stars"], [888, 16, 72, "tiger"], [512, 4, 80, "gold"]],
		"medallion": [512, 448, 34],
	},
	# Махалля на окраине: хлопковое поле и тутовый сад на юге, длинная улица с арыком,
	# дом сборщика податей с айваном, двор мечети Ходжа Ахрор Вали с хаузом, гузар с чайханой и воротами.
	"mahalla": {
		"rooms": [
			[3, 31, 27, 11, 0, "fields"],
			[34, 31, 27, 11, 0, "orchard"],
			[3, 21, 58, 6, 8, "street"],
			[3, 5, 19, 11, 6, "house"],
			[25, 4, 15, 12, 7, "mosque"],
			[43, 5, 18, 11, 6, "guzar"],
		],
		"halls": [[12, 27, 3, 4], [48, 27, 3, 4], [30, 35, 4, 2], [11, 16, 3, 5], [31, 16, 3, 5], [51, 16, 3, 5]],
		"carpets": [[45, 7, 6, 3, 2]],
		"gate": Vector2i(51, 3),
		"start": Vector2(6.5, 39.5),
		"bell": Vector2(32.0, 24.0),
		"brick": ["mosque"],
		"soil": ["fields"],
		"grass": ["orchard"],
		"pish": [[520, 2, 80, "stars"]],
		# арыки (плитки x, y, ширина, высота) и мостики через них
		"ariks": [[3, 26, 58, 1], [20, 31, 1, 11], [34, 38, 27, 1]],
		"bridges": [[12, 26, 3, 1], [48, 26, 3, 1], [20, 35, 1, 2], [40, 38, 2, 1]],
	},
	# Шахи-Зинда: площадь у ворот внизу, лестница, узкая улица мавзолеев с усыпальницами по обе стороны,
	# старые кладбища на западе и востоке (обходные тропы). Выход — арка в северном конце улицы.
	"shahizinda": {
		"rooms": [
			[24, 36, 16, 7, 6, "entrance"],
			[29, 30, 6, 6, 0, "stairs"],
			[28, 6, 8, 24, 5, "avenue"],
			[18, 22, 8, 6, 6, "m_w1"],
			[18, 13, 8, 6, 6, "m_w2"],
			[18, 5, 8, 5, 6, "m_w3"],
			[38, 22, 8, 6, 6, "m_e1"],
			[38, 13, 8, 6, 6, "m_e2"],
			[38, 5, 8, 5, 6, "m_e3"],
			[4, 10, 12, 28, 0, "graves_w"],
			[48, 10, 12, 28, 0, "graves_e"],
		],
		"halls": [[26, 24, 2, 2], [26, 15, 2, 2], [26, 7, 2, 2], [36, 24, 2, 2], [36, 15, 2, 2], [36, 7, 2, 2],
			[10, 38, 14, 2], [40, 38, 14, 2], [16, 15, 2, 2], [46, 15, 2, 2], [16, 24, 2, 2], [46, 24, 2, 2]],
		"carpets": [],
		"gate": Vector2i(31, 4),
		"start": Vector2(32.0, 41.0),
		"bell": Vector2(32.0, 38.0),
		"brick": ["avenue", "m_w1", "m_w2", "m_w3", "m_e1", "m_e2", "m_e3", "entrance"],
		"grass": ["graves_w", "graves_e"],
		"stairs": ["stairs"],
		"pish": [[352, 11, 64, "stars"], [672, 11, 64, "stars"], [352, 20, 64, "tiger"], [672, 20, 64, "tiger"]],
		# плиты-ловушки в усыпальницах (плитки)
		"traps": [[22, 25], [21, 16], [23, 8], [42, 25], [41, 16], [43, 8], [40, 15], [24, 26]],
	},
	# Дворец эмира: вор входит через калитку гарема (юго-запад), сад-чорбог в центре, казна на юго-востоке,
	# подземелье на западе, внутренний двор, тронный зал на севере, ворота выхода в зале стражи на северо-востоке.
	"palace": {
		"rooms": [
			[4, 30, 16, 11, 5, "harem"],
			[22, 28, 20, 13, 6, "garden"],
			[46, 30, 14, 10, 8, "treasury"],
			[4, 8, 12, 16, 0, "dungeon"],
			[26, 18, 12, 10, 6, "court"],
			[18, 4, 28, 11, 12, "throne"],
			[50, 4, 10, 9, 8, "guardhall"],
		],
		"halls": [[20, 34, 2, 3], [42, 33, 4, 2], [8, 24, 3, 6], [16, 9, 2, 2], [30, 15, 4, 3], [46, 8, 4, 2], [53, 13, 2, 17]],
		"carpets": [[29, 5, 6, 10, 3], [6, 32, 8, 6, 5], [29, 19, 6, 8, 4]],
		"gate": Vector2i(54, 2),
		"start": Vector2(6.5, 38.5),
		"bell": Vector2(32.0, 22.0),
		"brick": ["dungeon"],
		"grass": [],
		"pish": [[480, 2, 64, "stars"]],
	},
}

static var _tex_cache := {}   # запечённые картинки районов: не печём заново при каждом забеге

var key := "bazaar"
var route_variant := 0
var city := preload("res://city.gd").new()
var rooms: Array = []
var halls: Array = []
var grid: Array = []
var torches: Array = []       # Vector2, мировые координаты пламени
var texture: ImageTexture
var astar: AStarGrid2D
var gate_tile := Vector2i(56, 6)
var gate_pos := Vector2(57.0 * 48.0, 9.4 * 48.0)
var start_pos := Vector2(6.5, 35.5)
var bell_pos := Vector2(20.5, 34.6)


func build() -> void:
	var d: Dictionary = DISTRICTS[key]
	rooms = d["rooms"]
	halls = d["halls"].duplicate()
	if route_variant==1:
		if key=="bazaar": halls.append([34,16,2,6])
		if key=="mahalla": halls.append([18,16,2,5])
	elif route_variant==2:
		if key=="bazaar": halls.append([48,34,4,2])
		if key=="mahalla": halls.append([44,16,2,5])
	var cache_id := key+str(route_variant)
	gate_tile = d["gate"]
	gate_pos = Vector2((gate_tile.x + 1) * TS, (gate_tile.y + 3.4) * TS)
	start_pos = d["start"]
	bell_pos = d["bell"]
	grid = []
	for y in H:
		var row := []
		row.resize(W)
		row.fill(0)
		grid.append(row)
	for r in rooms:
		_carve(r[0], r[1], r[2], r[3])
	for r in halls:
		_carve(r[0], r[1], r[2], r[3])
	city.plan(self)
	if _tex_cache.has(cache_id):
		texture = _tex_cache[cache_id][0]
		torches = _tex_cache[cache_id][1]
	else:
		_bake()
		_tex_cache[cache_id] = [texture, torches]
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
	for r in rooms:
		if x >= r[0] and y >= r[1] and x < r[0] + r[2] and y < r[1] + r[3]:
			return r[5]
	return ""


# в арыке (не на мостике): шаги плещут
func in_arik(p: Vector2) -> bool:
	var d: Dictionary = DISTRICTS[key]
	var t := tile_of(p)
	for b in d.get("bridges", []):
		if t.x >= b[0] and t.y >= b[1] and t.x < b[0] + b[2] and t.y < b[1] + b[3]:
			return false
	for a in d.get("ariks", []):
		if t.x >= a[0] and t.y >= a[1] and t.x < a[0] + a[2] and t.y < a[1] + a[3]:
			return true
	return false


func room_step_at(x: int, y: int) -> int:
	for r in rooms:
		if x >= r[0] and y >= r[1] and x < r[0] + r[2] and y < r[1] + r[3]:
			return r[4]
	return 0


func _bake() -> void:
	var p: Dictionary = Pix.PAL[key]
	var d: Dictionary = DISTRICTS[key]
	var im := Image.create(W * TILE, H * TILE, false, Image.FORMAT_RGBA8)
	im.fill(p["void"])
	# пол
	for y in H:
		for x in W:
			if is_floor(x, y):
				var rn := room_name_at(x, y)
				if rn in d["brick"]:
					_brick_tile(im, p, x, y)
				elif rn in d.get("soil", []):
					_soil_tile(im, x, y)
				elif rn in d.get("grass", []):
					_grass_tile(im, x, y)
				elif rn in d.get("stairs", []):
					_stairs_tile(im, p, x, y)
				else:
					_floor_tile(im, p, x, y)
	# арыки и мостики
	for a in d.get("ariks", []):
		for yy in range(a[1], a[1] + a[3]):
			for xx in range(a[0], a[0] + a[2]):
				_arik_tile(im, xx, yy, a[2] >= a[3])
	for b in d.get("bridges", []):
		for yy in range(b[1], b[1] + b[3]):
			for xx in range(b[0], b[0] + b[2]):
				_bridge_tile(im, xx, yy)
	# ковры
	for cp in d["carpets"]:
		Pix._carpet(im, p, Rect2i(cp[0] * TILE, cp[1] * TILE, cp[2] * TILE, cp[3] * TILE), cp[4])
	# звезда, выложенная в мостовой площади
	if d.has("medallion"):
		var m: Array = d["medallion"]
		Pix._medallion(im, p, m[0], m[1], m[2])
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
			if x >= gate_tile.x - 2 and x <= gate_tile.x + 3 and y == gate_tile.y + 1:
				continue
			var in_pish := false
			for ps in d["pish"]:
				if y == ps[1] + 1 and absf(float(x * TILE + 8 - int(ps[0]))) < float(ps[2]) / 2.0 + 6.0:
					in_pish = true
			if in_pish:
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
	_lattice(im,torch_cells)
	city.bake(im)
	# порталы медресе поверх лицевых стен
	for ps in d["pish"]:
		Pix._pishtaq(im, p, ps[0], ps[1] * TILE, ps[2], ps[3], ps[1] == gate_tile.y)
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
			if key=="bazaar":
				if (ly==7 and (tx*7+ty)%6==0) or (lx==8 and ly<7 and (tx*7+ty)%6==0):
					base = base.darkened(0.19)
				if ly in [2,13] and lx in [2,13] and (tx+3*ty)%5==0:
					base = base.lerp(p["hi"],0.7)
				if not is_floor(tx,ty-1):
					base = base.darkened(0.38*(1-ly/16.0))
			# Полоса глазурованной плитки вдоль стен.
			if ly<4 and not is_floor(tx,ty-1):
				var tile: Color = {"bazaar":Color("357e80"),"mahalla":Color("a15e39"),"registan":Color("375697"),"shahizinda":Color("177e91"),"palace":Color("903d50")}.get(key,base)
				base = Color("d7ac66") if ly==3 or absi(lx%8-4)==ly else tile.darkened(0.28)
			if lx == TILE - 1 or ly == TILE - 1:
				base = p["grout"]
			elif lx == 0 or ly == 0:
				base = base.lerp(p["hi"], 0.55)
			im.set_pixel(gx, gy, base)


# мостовая площади: кирпич ёлочкой-плетёнкой (пары кирпичей 8x4, повёрнутые через одну)
func _brick_tile(im: Image, p: Dictionary, tx: int, ty: int) -> void:
	for ly in TILE:
		for lx in TILE:
			var gx := tx * TILE + lx
			var gy := ty * TILE + ly
			var horiz := ((gx / 8) + (gy / 8)) % 2 == 0
			var seam := false
			var bid := 0
			if horiz:
				seam = gy % 4 == 3 or gx % 8 == 7
				bid = (gx / 8) * 131 + (gy / 4) * 17
			else:
				seam = gx % 4 == 3 or gy % 8 == 7
				bid = (gx / 4) * 29 + (gy / 8) * 113
			var hb: float = Pix._h(bid, 3, 19)
			var base: Color = p["floor1"] if hb > 0.5 else p["floor2"]
			if hb > 0.9:
				base = base.lightened(0.08)
			elif hb < 0.1:
				base = base.darkened(0.1)
			var n: float = Pix._h(gx, gy, 7)
			if n < 0.07:
				base = base.darkened(0.14)
			if seam:
				base = p["grout"]
			elif (horiz and gy % 4 == 0) or (not horiz and gx % 4 == 0):
				base = base.lerp(p["hi"], 0.4)
			im.set_pixel(gx, gy, base)


# хлопковое поле: рыхлая земля бороздами и кусты с белыми коробочками
func _soil_tile(im: Image, tx: int, ty: int) -> void:
	for ly in TILE:
		for lx in TILE:
			var gx := tx * TILE + lx
			var gy := ty * TILE + ly
			var row := gy % 8
			var base := Color("5a3e26") if row < 5 else Color("4a321e")
			if row == 0:
				base = Color("6e4e30")
			var n: float = Pix._h(gx, gy, 7)
			if n < 0.08:
				base = base.darkened(0.15)
			im.set_pixel(gx, gy, base)
	# кусты хлопчатника по бороздам
	for k in 2:
		var bx := tx * TILE + 4 + k * 8 + (2 if ty % 2 == 0 else 0)
		var by := ty * TILE + 3 + k * 8
		if Pix._h(bx, by, 41) < 0.15:
			continue
		for dy in range(-3, 3):
			for dx in range(-4, 5):
				if absi(dx) + absi(dy) <= 4 and bx + dx >= 0 and by + dy >= 0:
					im.set_pixel(bx + dx, by + dy, Color("2f5a2a") if (dx + dy) % 2 == 0 else Color("3d6e32"))
		for w in [[-2, -2], [1, -2], [3, 0], [-3, 0], [0, 1], [-1, -1]]:
			im.set_pixel(bx + w[0], by + w[1], Color("f4efe6"))
		im.set_pixel(bx + 1, by - 1, Color("d8d0c0"))


# тутовый сад: трава с проплешинами
func _grass_tile(im: Image, tx: int, ty: int) -> void:
	for ly in TILE:
		for lx in TILE:
			var gx := tx * TILE + lx
			var gy := ty * TILE + ly
			var n: float = Pix._h(gx, gy, 7)
			var m: float = Pix._h(gx / 6, gy / 6, 23)
			var base := Color("3e5a2a") if m > 0.3 else Color("5a4a30")
			if n < 0.12:
				base = base.darkened(0.18)
			elif n > 0.9:
				base = base.lightened(0.12)
			im.set_pixel(gx, gy, base)


# лестница: ступени поперёк, каждая с тенью
func _stairs_tile(im: Image, p: Dictionary, tx: int, ty: int) -> void:
	for ly in TILE:
		for lx in TILE:
			var gx := tx * TILE + lx
			var gy := ty * TILE + ly
			var st := gy % 8
			var base: Color = Color(p["floor1"]).lightened(0.06) if st < 5 else Color(p["floor2"]).darkened(0.18)
			if st == 0:
				base = Color(p["hi"])
			if Pix._h(gx, gy, 7) < 0.06:
				base = base.darkened(0.12)
			im.set_pixel(gx, gy, base)


# арык: глиняные берега и вода; горизонтальный или вертикальный
func _arik_tile(im: Image, tx: int, ty: int, horiz: bool) -> void:
	for ly in TILE:
		for lx in TILE:
			var gx := tx * TILE + lx
			var gy := ty * TILE + ly
			var a := ly if horiz else lx
			var along := lx if horiz else ly
			var c: Color
			if a < 3 or a > 12:
				continue
			elif a < 5 or a > 10:
				c = Color("6a4a2c") if a == 3 or a == 12 else Color("4a3420")
			else:
				c = Color("1f4a5e")
				if (along + a * 3 + tx * 5 + ty * 7) % 11 == 0:
					c = Color("5a9ab4")
				elif a == 5:
					c = Color("17384a")
			im.set_pixel(gx, gy, c)


# мостик из досок через арык
func _bridge_tile(im: Image, tx: int, ty: int) -> void:
	for ly in range(2, 14):
		for lx in TILE:
			var gx := tx * TILE + lx
			var gy := ty * TILE + ly
			var c := Color("8a5a30") if (lx / 4) % 2 == 0 else Color("7a4e28")
			if lx % 4 == 3 or ly == 2 or ly == 13:
				c = Color("4a2e18")
			im.set_pixel(gx, gy, c)


# ворота на выход: арка в северной стене двора
func _gate(im: Image, p: Dictionary) -> void:
	var x0 := gate_tile.x * TILE
	var y0 := gate_tile.y * TILE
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

# Запекаем деревянные решётки и глазурованную кайму один раз на район.
func _lattice(im: Image,torches_at: Array):
	var glaze: Color = {"bazaar":Color("27877c"),"mahalla":Color("ac6036"),"registan":Color("395394"),"shahizinda":Color("168396"),"palace":Color("91364a")}.get(key,Color("277473"))
	for y in range(2,H-1):
		for x in range(2,W-2):
			if (x+2*y+route_variant)%4!=0 or Vector2i(x,y) in torches_at: continue
			if not is_floor(x,y+1) or not is_floor(x-1,y+1) or not is_floor(x+1,y+1): continue
			if is_floor(x,y) or is_floor(x,y-1): continue
			var u := x*TILE+8
			var v := y*TILE-9
			for j in 20:
				var half := mini(6,1+j)
				Pix._r(im,u-half,v+j,half*2+1,1,Color("473038"))
				if j<2: continue
				for q in range(1-half,half):
					var col := Color("292338")
					if absi(q)==half-1: col=glaze
					elif (j+q)%5==0 or (j-q)%5==0: col=Color("c08954")
					elif (j+q)%5==1: col=Color("6d4240")
					Pix._p(im,u+q,v+j,col)
			Pix._r(im,u-7,v+20,15,2,Color("673c2e"))
			Pix._r(im,u-7,v+20,15,1,Color("eabe72"))
