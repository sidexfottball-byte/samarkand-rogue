extends RefCounted
# Карта района: комнаты и коридоры, запекание большой картинки, проходимость, поиск пути.
# Мир: плитка 16 пикселей арта, на экране x3, то есть 48 мировых пикселей.

const Pix := preload("res://pix.gd")
const TILE := 16
const TS := 48.0
const Facades := preload("res://facades.gd")
var W := 64
var H := 44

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
	# Двор Ходжи Салима: обучение, шесть комнат подряд. Уроки и двери между комнатами — в school.gd.
	"school": {
		"look": "mahalla",
		"rooms": [
			[4, 29, 9, 11, 0, "yard"],
			[13, 33, 6, 3, 0, "yard"],
			[19, 29, 6, 11, 0, "yard"],
			[28, 31, 29, 7, 6, "s_dark"],
			[44, 15, 14, 11, 6, "s_shop"],
			[15, 14, 25, 12, 6, "s_cellar"],
			[2, 17, 12, 6, 6, "s_cellar"],
			[2, 14, 3, 3, 6, "s_cellar"],
			[2, 10, 12, 4, 6, "s_roofs"],
			[9, 4, 9, 6, 6, "s_roofs"],
			[20, 4, 31, 7, 6, "s_exam"],
			[54, 4, 8, 8, 0, "yard"],
		],
		"halls": [[25, 33, 3, 3], [51, 26, 3, 5], [40, 19, 4, 3], [14, 19, 1, 3], [18, 6, 2, 3], [51, 6, 3, 3]],
		"carpets": [[47, 19, 7, 4, 3]],
		"gate": Vector2i(57, 2),
		"start": Vector2(6.5, 36.5),
		"bell": Vector2(18.5, 7.5),
		"brick": [],
		"pish": [],
	},
}

static var _tex_cache := {}   # запечённые картинки районов: не печём заново при каждом забеге

var key := "bazaar"
var def := {}                 # описание карты: свой район из списка или кусок города из town.gd
var outer: Array = []            # пол всего города: за краем куска смотрим туда
var corner := Vector2i.ZERO      # где в городе угол этого куска
var own := PackedByteArray()     # 1 там, где стены и крыши красятся в цвета места, а не улочек
var open_edge := false         # кусок города: за краем картинки улица продолжается
var route_variant := 0
var city := preload("res://city.gd").new()
var rooms: Array = []
var halls: Array = []
var grid: Array = []
var pad := Vector2i.ZERO           # в большом городе карта места сдвинута внутри своего куска
var torches: Array = []       # Vector2, мировые координаты пламени
var texture: ImageTexture
var trodden := {}              # клетки, где ходят: зимой там утоптанный снег
var floor_im: Image            # картинка пола до расстановки деревьев: лепестки ложатся под них
var astar: AStarGrid2D
var gate_tile := Vector2i(56, 6)
var season := 1
var look := "bazaar"      # палитра и крыши: у школы и города свои районы, а краски — знакомые
var gate_pos := Vector2(57.0 * 48.0, 9.4 * 48.0)
var start_pos := Vector2(6.5, 35.5)
var bell_pos := Vector2(20.5, 34.6)


# описание района: старые лежат здесь, новые места города — в places.gd
static func map_of(id: String) -> Dictionary:
	if id == "deep":
		return load("res://deep.gd").plan
	return DISTRICTS[id] if DISTRICTS.has(id) else load("res://places.gd").MAPS[id]


func build() -> void:
	if def.is_empty():
		def = map_of(key)
	var d := def
	look = d.get("look", key)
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
	_dig()
	_find_way()
	if _tex_cache.has(cache_id):
		texture = _tex_cache[cache_id][0]
		torches = _tex_cache[cache_id][1]
	else:
		_bake()
		_tex_cache[cache_id] = [texture, torches]


# сетка пола и фасады, без картинки
func _dig() -> void:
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
	for r in def.get("solid", []):
		for y in range(r[1], r[1] + r[3]):
			for x in range(r[0], r[0] + r[2]):
				grid[y][x] = 0
	city.plan(self)


func _find_way() -> void:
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
		if not open_edge:
			return false
		if not outer.is_empty():
			var oy := corner.y + y
			var ox := corner.x + x
			return oy >= 0 and ox >= 0 and oy < outer.size() and ox < outer[0].size() and outer[oy][ox] == 1
		x = clampi(x, 0, W - 1)
		y = clampi(y, 0, H - 1)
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
	var d := def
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


# Карта печётся мелким пикселем: 32 точки арта на плитку (F.T). Позиции в DISTRICTS — в старых точках, их удваиваем.
const F := preload("res://fine.gd")
const M := preload("res://masonry.gd")
const GLAZE := {"bazaar":Color("2f7f7e"),"mahalla":Color("a15e39"),"registan":Color("375697"),"shahizinda":Color("177e91"),"palace":Color("903d50")}

static var _busy := Mutex.new()   # картинку печёт кто-то один: заготовки у рисовальщиков общие
func paint_alone() -> Image:
	_busy.lock()
	var im := _paint()
	_busy.unlock()
	return im


func _bake() -> void:
	floor_im = paint_alone()
	texture = ImageTexture.create_from_image(floor_im)


# факелы висят на лицевых стенах с шагом комнаты, но всегда в простенке: не на двери, окне, лавке или большом здании.
# Возвращает [середина в точках мелкого рисунка, ряд стены]
func _torch_spots() -> Array:
	var spots := []
	var last := Vector2i(-999, -1)
	for y in H:
		for x in range(1, W - 1):
			if is_floor(x, y) or not is_floor(x, y + 1):
				continue
			if is_floor(x - 1, y) or is_floor(x + 1, y):
				continue
			var st := room_step_at(x, y + 1)
			if st == 0 or x % st != st / 2:
				continue
			var at := _sconce(x * F.T + 16, y)
			if at < 0 or last.y == y and at - last.x < 60:
				continue
			last = Vector2i(at, y)
			spots.append(last)
	return spots


# ближайшее к задуманному место в простенке; −1, если рядом такого нет
func _sconce(cx: int, y: int) -> int:
	var best := -1
	var free := []
	var on_house := false
	for f in city.fronts:
		if f["p"].y == (y + 1) * TILE and cx + 90 > f["p"].x * 2 and cx - 90 < f["p"].x * 2 + 128:
			free.append_array(Facades.sconces(f))
			on_house = on_house or cx >= f["p"].x * 2 and cx < f["p"].x * 2 + 128
	if not on_house:
		free = range(cx - 64, cx + 65, 4)
	for at: int in free:
		if absi(at - cx) > 90 or best >= 0 and absi(at - cx) >= absi(best - cx):
			continue
		var ok := true
		for u in [at - 7, at + 7]:
			ok = ok and not is_floor(floori(u / 32.0), y) and is_floor(floori(u / 32.0), y + 1)
		if not on_house:
			ok = ok and not city.fronts.any(func(f): return f["p"].y == (y + 1) * TILE and at > f["p"].x * 2 - 5 and at < f["p"].x * 2 + 133)
		for hole in _holes(y):
			ok = ok and (at + 6 < hole[0] or at - 6 > hole[1])
		if ok:
			best = at
	return best


# что ещё закрывает стену в этом ряду: порталы, ворота, большие здания
func _holes(y: int) -> Array:
	var out := []
	for ps in def["pish"]:
		if y == ps[1] + 1:
			out.append([ps[0] * 2 - ps[2] - 6, ps[0] * 2 + ps[2] + 6])
	if y == gate_tile.y + 1:
		out.append([(gate_tile.x - 2) * F.T, (gate_tile.x + 4) * F.T])
	if Facades.BIG.has(key):
		var b: Array = Facades.BIG[key]
		var foot := (float(b[1]) + pad.y) * F.T
		if (y + 1) * F.T <= foot + 40.0 and (y + 1) * F.T > foot - b[3]:
			out.append([(b[0] + pad.x) * F.T - b[2] / 2.0, (b[0] + pad.x) * F.T + b[2] / 2.0])
	return out


# вся картинка района; работает и в фоновом потоке
func _paint() -> Image:
	var p: Dictionary = Pix.PAL[look]
	var town_pal: Dictionary = Pix.PAL["bazaar"]     # стены улочек общие для всего города
	_mark_own()
	var d := def
	var N := F.T
	var im := Image.create(W * N, H * N, false, Image.FORMAT_RGBA8)
	im.fill(p["void"] if own.is_empty() else town_pal["void"])
	var glaze: Color = GLAZE.get(look, Color("2f7f7e"))
	# пол
	for y in H:
		for x in W:
			if not is_floor(x, y):
				continue
			var rn := room_name_at(x, y)
			if rn == "road":
				F.flagstones(im, Pix.PAL["bazaar"], x, y)
			elif rn == "nook":
				F.clay(im, Pix.PAL["bazaar"], x, y)
			elif rn in d.get("soil", []):
				F.cotton(im, x, y)
			elif rn in d.get("grass", []):
				F.meadow(im, x, y)
			elif rn in d.get("stairs", []):
				F.steps(im, p, x, y)
			elif rn in d["brick"]:
				F.bricks(im, p, x, y, F.tone(glaze, 0.1), {"square": 4, "south": 4}.get(rn, 0))
			elif look == "palace":
				F.marble(im, p, x, y)
			elif look == "mahalla":
				F.clay(im, p, x, y)
			else:
				F.flagstones(im, p, x, y)
	if d.has("strata"):
		d["strata"].paint(im, self, d["layer"])
	# песок и пыль, наметённые к стенам
	for y in H:
		for x in W:
			if not is_floor(x, y) or key == "palace" or room_name_at(x, y) in d.get("soil", []) + d.get("grass", []) + d.get("stairs", []):
				continue
			var dust := F.tone((p if is_own(x, y) else town_pal)["hi"], 0.05)
			if not is_floor(x - 1, y):
				F.drift(im, x * N, y * N, Vector2i(1, 0), dust, 301)
			if not is_floor(x + 1, y):
				F.drift(im, x * N, y * N, Vector2i(-1, 0), dust, 303)
			if not is_floor(x, y + 1):
				F.drift(im, x * N, y * N, Vector2i(0, -1), dust, 305)
			if not is_floor(x, y - 1):
				F.drift(im, x * N, y * N + 6, Vector2i(0, 1), dust, 307)
				F.skirt(im, x, y, glaze if is_own(x, y) else GLAZE["bazaar"])
	if key != "palace":
		_trails(im, p)
	# арыки и мостики
	for a in d.get("ariks", []):
		if mini(a[2], a[3]) > 1:
			M.river(im, Rect2i(a[0], a[1], a[2], a[3]))
			continue
		for yy in range(a[1], a[1] + a[3]):
			for xx in range(a[0], a[0] + a[2]):
				M.arik(im, xx, yy, a[2] >= a[3])
	for b in d.get("bridges", []):
		for yy in range(b[1], b[1] + b[3]):
			for xx in range(b[0], b[0] + b[2]):
				M.bridge(im, xx, yy)
	# ковры
	for cp in d["carpets"]:
		M.carpet(im, p, Rect2i(cp[0] * N, cp[1] * N, cp[2] * N, cp[3] * N))
	# звезда, выложенная в мостовой площади
	if d.has("medallion"):
		var m: Array = d["medallion"]
		M.medallion(im, p, m[0] * 2, m[1] * 2, m[2] * 2)
	var torch_spots := _torch_spots()
	var torch_xs := []
	for c in torch_spots:
		torch_xs.append(c.x / 2)
	if d.has("strata"):
		d["strata"].roof(im, self)         # под землёй не крыши, а порода (strata.gd)
	else:
		preload("res://roofs.gd").paint(im, self)
	# лицевая стена одной полосой
	var strip := Image.create(W * N, 64, false, Image.FORMAT_RGBA8)
	if d.has("strata"):
		d["strata"].wall(strip, p, W * N, d["layer"], torch_xs)
	else:
		M.wall_face(strip, p, W * N, torch_xs, "check" if look == "mahalla" else "girih")
	var strip2 := strip
	if not own.is_empty():
		strip2 = Image.create(W * N, 64, false, Image.FORMAT_RGBA8)
		M.wall_face(strip2, town_pal, W * N, torch_xs, "girih")
	for y in H:
		for x in W:
			if is_floor(x, y):
				continue
			var px := x * N
			var py := y * N
			var mine := is_own(x, y)
			var q := p if mine else town_pal
			if is_floor(x, y + 1):
				im.blit_rect(strip if mine else strip2, Rect2i(px, 32, N, 32), Vector2i(px, py))
			elif is_floor(x, y + 2):
				im.blit_rect(strip if mine else strip2, Rect2i(px, 0, N, 32), Vector2i(px, py))
			elif is_floor(x, y - 1):
				M.bottom_wall(im, q, px, py)
			elif is_floor(x + 1, y) or is_floor(x - 1, y):
				M.side_wall(im, q, px, py, is_floor(x + 1, y))
	if not d.has("strata"):
		_lattice(im, torch_spots, glaze)
	city.bake(im)
	# порталы медресе поверх лицевых стен
	for ps in d["pish"]:
		M.portal(im, p, ps[0] * 2, ps[1] * N, ps[2] * 2, ps[3], ps[1] == gate_tile.y)
	_wall_shadows(im)
	# кронштейны факелов и позиции света
	torches = []
	var tb := Pix.fine("torch")
	for c in torch_spots:
		var cx: int = c.x
		var top: int = (c.y - 1) * N
		im.blend_rect(tb, Rect2i(Vector2i.ZERO, tb.get_size()), Vector2i(cx - 4, top + 24))
		torches.append(flame_at(c))
	if gate_tile.x >= 0:
		M.gate(im, p, gate_tile.x * N, gate_tile.y * N)
	preload("res://seasons.gd").paint(im, self, season)
	return im


# чья это стена: места (true) или улочки. Решает, чей пол ближе, поэтому цвет квартала
# обрывается на его же домах, а не по линейке между кусками города
func _mark_own() -> void:
	own = PackedByteArray()
	if outer.is_empty():
		return
	own.resize(W * H)
	var place := PackedByteArray()
	var way := PackedByteArray()
	place.resize(W * H)
	way.resize(W * H)
	place.fill(9)
	way.fill(9)
	for r in rooms + halls:
		var to := way if r.size() > 5 and r[5] in ["road", "nook", "nook_green"] else place
		for y in range(maxi(0, r[1] - 5), mini(H, r[1] + r[3] + 5)):
			var dy := maxi(r[1] - y, y - (r[1] + r[3] - 1))
			for x in range(maxi(0, r[0] - 5), mini(W, r[0] + r[2] + 5)):
				var d := maxi(maxi(r[0] - x, x - (r[0] + r[2] - 1)), maxi(dy, 0))
				if d < to[y * W + x]:
					to[y * W + x] = d
		if r.size() > 5 and r[5] in ["road", "nook", "nook_green"]:
			way = to
		else:
			place = to
	for i in W * H:
		own[i] = 1 if place[i] < 6 and place[i] <= way[i] else 0


func is_own(x: int, y: int) -> bool:
	return own.is_empty() or own[y * W + x] == 1


static func flame_at(c: Vector2i) -> Vector2:
	return Vector2(c.x * 1.5 + 3.0, ((c.y - 1) * TILE + 15) * 3.0)


# натоптанные дорожки: камень светлее и глаже там, где ходят от двора к двору
func _trails(im: Image, p: Dictionary) -> void:
	var spots := []
	for r in rooms:
		spots.append(Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.62) * TS)
	spots.append(start_pos * TS)
	spots.append(gate_pos)
	var dust := M.glow(34, F.tone(p["hi"], 0.16), 0.30)
	var done := {}
	trodden = done
	for i in spots.size():
		for j in range(i + 1, spots.size()):
			if spots[i].distance_to(spots[j]) > 1400.0:
				continue
			var way := path(spots[i], spots[j])
			for k in way.size():
				var t := Vector2i(way[k])
				if done.has(t):
					continue
				done[t] = true
				var at := Vector2(t * F.T) + Vector2(16, 16) + Vector2(sin(t.x * 1.7 + t.y) * 7.0, cos(t.y * 1.3 + t.x) * 6.0)
				im.blend_rect(dust, Rect2i(Vector2i.ZERO, dust.get_size()), Vector2i(at) - dust.get_size() / 2)


func _wall_shadows(im: Image) -> void:
	var N := F.T
	for y in H:
		for x in W:
			if not is_floor(x, y):
				continue
			var at := Vector2i(x * N, y * N)
			if not is_floor(x, y - 1):
				im.blend_rect(M.fade(N, 24, 0.62, Vector2i(0, 1)), Rect2i(0, 0, N, 24), at)
			if not is_floor(x - 1, y):
				im.blend_rect(M.fade(18, N, 0.5, Vector2i(1, 0)), Rect2i(0, 0, 18, N), at)
			if not is_floor(x + 1, y):
				im.blend_rect(M.fade(18, N, 0.5, Vector2i(-1, 0)), Rect2i(0, 0, 18, N), at + Vector2i(N - 18, 0))
			if not is_floor(x, y + 1):
				im.blend_rect(M.fade(N, 10, 0.3, Vector2i(0, -1)), Rect2i(0, 0, N, 10), at + Vector2i(0, N - 10))


func _near_floor(x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if is_floor(x + dx, y + dy):
				return true
	return false


func path(from: Vector2, to: Vector2) -> Array:
	var a := _way_tile(from)
	var b := _way_tile(to)
	if a.x < 0 or b.x < 0:
		return []
	return astar.get_id_path(a, b)


# Клетка рядом с бочкой или колонной для поиска пути закрыта целиком, хотя стоять там можно.
# Кто встал вплотную к вещи, до того путь ищем через соседнюю свободную клетку, а не «пути нет».
func _way_tile(p: Vector2) -> Vector2i:
	var t := tile_of(p)
	if not astar.is_in_boundsv(t):
		return Vector2i(-1, -1)
	if not astar.is_point_solid(t):
		return t
	var best := Vector2i(-1, -1)
	if not is_floor(t.x, t.y):
		return best
	var bd := 90.0
	for y in range(t.y - 1, t.y + 2):
		for x in range(t.x - 1, t.x + 2):
			var q := Vector2i(x, y)
			var d := center_of(q).distance_to(p)
			if d < bd and astar.is_in_boundsv(q) and not astar.is_point_solid(q) and los(p, center_of(q)):
				bd = d
				best = q
	return best


func los(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(d.length() / 14.0) + 1
	for i in range(1, n):
		var q := a + d * (float(i) / float(n))
		var t := tile_of(q)
		if not is_floor(t.x, t.y):
			return false
	return true

# Деревянные решётки на глухих стенах, один раз на район.
func _lattice(im: Image, torches_at: Array, glaze: Color) -> void:
	for y in range(2, H - 1):
		for x in range(2, W - 2):
			if (x + 2 * y + route_variant) % 4 != 0 or torches_at.any(func(c): return c.y == y and absi(c.x - x * F.T - 16) < 27):
				continue
			if not is_floor(x, y + 1) or not is_floor(x - 1, y + 1) or not is_floor(x + 1, y + 1):
				continue
			if is_floor(x, y) or is_floor(x, y - 1):
				continue
			M.lattice(im, x * F.T + 16, y * F.T - 18, glaze, x + y)
