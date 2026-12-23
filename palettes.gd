extends RefCounted
# Палитры мест, как в Dead Cells: у каждого квартала свой цвет, у границ они плавно переходят друг в друга.
# c — четыре цвета от тени к свету; fog — туман; mist и k — сколько тумана и как сильно красить [днём, ночью];
# mix — насколько пестрят плиты; air — оттенок ночного воздуха (им красится и всё живое).
const ALL := {
	"koksaray": {"c": ["0a0e2c", "18386f", "4a86bf", "d2eef8"], "fog": "8cb8f0", "mist": [0.05, 0.28], "k": [0.62, 0.88], "mix": 0.0, "air": [0.86, 1.0, 1.22]},      # холодная синяя крепость
	"bazaar": {"c": ["2e1220", "8e3b30", "d99344", "ffe7ab"], "fog": "ffc27a", "mist": [0.03, 0.12], "k": [0.62, 0.74], "mix": 0.55, "air": [1.55, 1.02, 0.70]},          # пёстрый и тёплый
	"registan": {"c": ["082c40", "17808a", "e0a53c", "fff0b4"], "fog": "9fe0d8", "mist": [0.03, 0.12], "k": [0.70, 0.92], "mix": 0.10, "air": [1.42, 1.28, 0.86]},        # золото с бирюзой
	"oldgrave": {"c": ["0b1a1a", "24483a", "6f9464", "dceabf"], "fog": "a9d3ae", "mist": [0.26, 0.62], "k": [0.70, 0.90], "mix": 0.0, "air": [0.86, 1.18, 0.82]},        # зелёное кладбище в тумане
	"shahizinda": {"c": ["071c2c", "10596a", "46b0ae", "defaec"], "fog": "9be8e0", "mist": [0.05, 0.24], "k": [0.60, 0.80], "mix": 0.0, "air": [0.86, 1.16, 1.02]},       # бирюзовые гробницы
	"slums": {"c": ["1c1014", "6c3220", "c26a34", "f2c684"], "fog": "c98a5a", "mist": [0.08, 0.20], "k": [0.76, 0.92], "mix": 0.18, "air": [1.66, 1.02, 0.66]},           # ржавые трущобы
	"palace": {"c": ["230a20", "6e1c3a", "c07a5c", "fbe2c0"], "fog": "f0a0a0", "mist": [0.02, 0.12], "k": [0.60, 0.78], "mix": 0.12, "air": [1.42, 0.86, 0.92]},          # гранат и слоновая кость
	"mahalla": {"c": ["241f1a", "8a7236", "dcbc5e", "fdf0b8"], "fog": "e8e0a0", "mist": [0.04, 0.12], "k": [0.56, 0.80], "mix": 0.15, "air": [1.50, 1.26, 0.64]},         # солома и мёд
	"craft": {"c": ["15151f", "473c42", "a9714c", "f4cd98"], "fog": "b0a0a0", "mist": [0.10, 0.24], "k": [0.70, 0.84], "mix": 0.10, "air": [1.26, 0.98, 0.82]},            # сажа и медь
	"rich": {"c": ["231a34", "705a80", "d3a4a8", "fff0e4"], "fog": "f0c0dc", "mist": [0.03, 0.14], "k": [0.60, 0.78], "mix": 0.10, "air": [1.18, 0.94, 1.12]},            # розовый мрамор и сирень
	"village": {"c": ["1a2114", "50602c", "a6a052", "f0e6a8"], "fog": "d0e0a0", "mist": [0.05, 0.20], "k": [0.56, 0.72], "mix": 0.12, "air": [1.02, 1.18, 0.74]},         # оливы и охра
	"caravan": {"c": ["252a4a", "8c7484", "eac27a", "fff4d2"], "fog": "f4d8a0", "mist": [0.08, 0.16], "k": [0.66, 0.90], "mix": 0.08, "air": [1.46, 1.18, 0.78]},          # песок пустыни, тени лиловые
	"bibi": {"c": ["2d1a36", "8e4a5c", "e59d7c", "ffebd0"], "fog": "ffc8b0", "mist": [0.05, 0.16], "k": [0.62, 0.86], "mix": 0.08, "air": [1.66, 1.02, 0.84]},            # коралловый кирпич стройки
	"gur": {"c": ["0d1d1a", "245646", "b19c5a", "f8ecba"], "fog": "a8d8b8", "mist": [0.03, 0.20], "k": [0.62, 0.82], "mix": 0.0, "air": [0.98, 1.16, 0.88]},              # тёмный нефрит и золото
	"observatory": {"c": ["0f0b2e", "3b2a7a", "8f7cc4", "f2e8ff"], "fog": "b8a0ff", "mist": [0.05, 0.26], "k": [0.56, 0.84], "mix": 0.0, "air": [1.06, 0.92, 1.20]},      # звёздная фиолетовая
	"home": {"c": ["22171c", "6e4934", "cc9a66", "fdeabf"], "fog": "ffd8a0", "mist": [0.03, 0.12], "k": [0.50, 0.62], "mix": 0.15, "air": [1.26, 1.02, 0.84]},             # свой квартал: глина и тёплый свет
	"road": {"c": ["241a22", "6b5044", "b89670", "f2e2ba"], "fog": "d8c8b8", "mist": [0.05, 0.18], "k": [0.46, 0.60], "mix": 0.12, "air": [1.10, 1.02, 0.92]}}            # улочки между ними, спокойные
# ярусы подземелья: по три этажа на цвет
const DEEP := [
	{"c": ["0c1716", "2a4a40", "7d9a78", "e4ecc8"], "fog": "8fc0a0", "mist": [0.34, 0.34], "k": [0.78, 0.78], "mix": 0.0, "air": [1.30, 1.42, 1.14]},                      # склепы: мох и кость
	{"c": ["071426", "0f4a66", "3fa0b4", "d6f6f4"], "fog": "7ad0e8", "mist": [0.36, 0.36], "k": [0.82, 0.82], "mix": 0.0, "air": [1.16, 1.40, 1.44]},                      # вода марида
	{"c": ["1e0a10", "6a2420", "c8683a", "ffdc9c"], "fog": "ff9a5a", "mist": [0.24, 0.24], "k": [0.80, 0.80], "mix": 0.0, "air": [1.62, 1.22, 1.02]},                      # логово огня
	{"c": ["140a2a", "4a2470", "a868c0", "f8dcff"], "fog": "d890ff", "mist": [0.32, 0.32], "k": [0.82, 0.82], "mix": 0.0, "air": [1.46, 1.20, 1.50]}]                      # джинны
const PLAIN := {"c": ["000000", "555555", "aaaaaa", "ffffff"], "fog": "ffffff", "mist": [0.0, 0.0], "k": [0.0, 0.0], "mix": 0.0, "air": [1.0, 1.0, 1.0]}


static func of(lvl) -> Dictionary:
	if lvl.key == "deep":
		return PLAIN
	return ALL.get(lvl.key, PLAIN)


# что пишем в карту: цвет слоя, а в прозрачности лежат сила, туман и пестрота
static func _texel(p: Dictionary, layer: int) -> Color:
	var c := Color(p["fog"] if layer == 4 else p["c"][layer])
	c.a = [p["k"][0], p["k"][1], p["mist"][0], p["mist"][1], p["mix"]][layer]
	return c


# одно место на всю карту: подземелье, отдельные районы, логово
static func flat(p: Dictionary) -> Texture2DArray:
	var layers: Array[Image] = []
	for k in 5:
		var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		im.set_pixel(0, 0, _texel(p, k))
		layers.append(im)
	var out := Texture2DArray.new()
	out.create_from_images(layers)
	return out


# карта цвета большого города: клетка знает, чья она, а края размыты на несколько клеток
static var _town_map: Texture2DArray
static var _town_layers: Array[Image] = []
static func town_map(town) -> Texture2DArray:
	if _town_map != null:
		return _town_map
	var layers: Array[Image] = []
	for k in 5:
		layers.append(Image.create(town.W, town.H, false, Image.FORMAT_RGBA8))
		layers[k].fill(_texel(ALL["road"], k))
	for c in town.cells:
		var sub = c["sub"]
		if sub.own.is_empty():
			sub._mark_own()
		var at: Vector2i = c["base"]
		var paint := []
		for k in 5:
			paint.append(_texel(ALL.get(c["id"], ALL["road"]), k))
		for y in c["size"].y:
			for x in c["size"].x:
				if sub.own.is_empty() or sub.own[y * sub.W + x] == 1:
					for k in 5:
						layers[k].set_pixel(at.x + x, at.y + y, paint[k])
	for im in layers:
		var w := im.get_width()
		var h := im.get_height()
		im.resize(w / 4, h / 4, Image.INTERPOLATE_LANCZOS)
		im.resize(w, h, Image.INTERPOLATE_CUBIC)
	_town_layers = layers
	_town_map = Texture2DArray.new()
	_town_map.create_from_images(layers)
	return _town_map


# фасады держат свои краски: на их клетках красим слабее
static func house_mask(town) -> ImageTexture:
	var im := Image.create(town.W, town.H, false, Image.FORMAT_L8)
	for f in town.fronts_all:
		im.fill_rect(Rect2i(Vector2i(f["p"]) / 16 - Vector2i(0, 4), Vector2i(4, 4)), Color.WHITE)
	return ImageTexture.create_from_image(im)
