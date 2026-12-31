extends RefCounted
# Пиксельная рисовка в духе Enter the Gungeon: тёмное подземелье, вид 3/4,
# стены с видимой лицевой стороной, факелы, большеголовые герои, круглые пули.
# Один пиксель арта = SCALE пикселей экрана. Спрайты герои рисуются из строк, остальное кодом.

const K := Color("14101c")
const TILE := 16
const Thief = preload("res://thief.gd")
const Hero3D = preload("res://hero3d.gd")
const Rig := preload("res://rig.gd")

static var Oil = load("res://oils_art.gd")
static var _door := Mutex.new()      # мостовая города печётся в фоне и тоже берёт отсюда картинки
static var _imgs := {}
static var _texs := {}
static var last_torches: Array = []

const PAL := {
	"deep": {
		"name": "Подземелье", "void": Color("08070c"), "floor1": Color("6f7078"), "floor2": Color("65666f"),
		"grout": Color("44454e"), "hi": Color("8f9098"), "wall1": Color("5c5866"), "wall2": Color("504c5a"),
		"mortar": Color("36323e"), "cornice": Color("7a7484"), "band1": Color("2f5f6a"), "band2": Color("9a9484"),
		"trim": Color("a8864a"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.62, 0.30), "niche": true,
	},
	"deep_kariz": {
		"name": "Подземелье", "void": Color("08070c"), "floor1": Color("5f6c74"), "floor2": Color("56636c"),
		"grout": Color("333e48"), "hi": Color("8a9aa2"), "wall1": Color("56646c"), "wall2": Color("4a5862"),
		"mortar": Color("2c363e"), "cornice": Color("72848c"), "band1": Color("2f7f7e"), "band2": Color("9aa89c"),
		"trim": Color("6aa0a0"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.62, 0.30), "niche": false,
	},
	"deep_mine": {
		"name": "Подземелье", "void": Color("08070c"), "floor1": Color("7a6650"), "floor2": Color("6e5a46"),
		"grout": Color("4a3a2e"), "hi": Color("a48c6c"), "wall1": Color("6a5644"), "wall2": Color("5c4a3a"),
		"mortar": Color("32261e"), "cornice": Color("7e6850"), "band1": Color("6a4a30"), "band2": Color("9a7a50"),
		"trim": Color("a8864a"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.62, 0.30), "niche": false,
	},
	"deep_webs": {
		"name": "Подземелье", "void": Color("08070c"), "floor1": Color("5a5464"), "floor2": Color("524c5c"),
		"grout": Color("322c3a"), "hi": Color("7e788a"), "wall1": Color("4c4658"), "wall2": Color("423c4c"),
		"mortar": Color("28222e"), "cornice": Color("625c6e"), "band1": Color("4a3a5a"), "band2": Color("8a80a0"),
		"trim": Color("8a7a9a"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.62, 0.30), "niche": false,
	},
	"deep_salt": {
		"name": "Подземелье", "void": Color("08070c"), "floor1": Color("8a92a4"), "floor2": Color("7e8698"),
		"grout": Color("565e70"), "hi": Color("c0c8d8"), "wall1": Color("7a8498"), "wall2": Color("6c7688"),
		"mortar": Color("404858"), "cornice": Color("98a2b6"), "band1": Color("6a7a9a"), "band2": Color("c8d0e0"),
		"trim": Color("b8c4d8"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.62, 0.30), "niche": false,
	},
	"deep_ember": {
		"name": "Подземелье", "void": Color("08070c"), "floor1": Color("4e4448"), "floor2": Color("463c40"),
		"grout": Color("2a2024"), "hi": Color("6e6064"), "wall1": Color("463a40"), "wall2": Color("3c3036"),
		"mortar": Color("20181c"), "cornice": Color("5a4c50"), "band1": Color("6a2a20"), "band2": Color("9a5a3a"),
		"trim": Color("c8703a"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.62, 0.30), "niche": false,
	},
	"deep_dev": {
		"name": "Подземелье", "void": Color("08070c"), "floor1": Color("6e5648"), "floor2": Color("64503e"),
		"grout": Color("42342a"), "hi": Color("96785e"), "wall1": Color("5c4438"), "wall2": Color("503a30"),
		"mortar": Color("2c201c"), "cornice": Color("74584a"), "band1": Color("6a3a28"), "band2": Color("9a7a50"),
		"trim": Color("a8764a"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.62, 0.30), "niche": false,
	},
	"deep_knight": {
		"name": "Подземелье", "void": Color("07070c"), "floor1": Color("5e6070"), "floor2": Color("545566"),
		"grout": Color("32323f"), "hi": Color("868a9e"), "wall1": Color("4c4e60"), "wall2": Color("424456"),
		"mortar": Color("262632"), "cornice": Color("6c6e84"), "band1": Color("6e2230"), "band2": Color("a08050"),
		"trim": Color("9a8a68"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.62, 0.30), "niche": false,
	},
	"deep_witch": {
		"name": "Подземелье", "void": Color("08050a"), "floor1": Color("54465c"), "floor2": Color("4a3c52"),
		"grout": Color("2a2030"), "hi": Color("7c6a86"), "wall1": Color("46384e"), "wall2": Color("3a2e44"),
		"mortar": Color("201826"), "cornice": Color("64506e"), "band1": Color("6e1c38"), "band2": Color("b06a80"),
		"trim": Color("a8764a"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.50, 0.44), "niche": false,
	},
	"deep_nest": {
		"name": "Подземелье", "void": Color("0a0608"), "floor1": Color("5c4442"), "floor2": Color("513a3a"),
		"grout": Color("32201f"), "hi": Color("8a6a5c"), "wall1": Color("56403e"), "wall2": Color("443030"),
		"mortar": Color("241616"), "cornice": Color("6e504a"), "band1": Color("6a3a28"), "band2": Color("9a7a50"),
		"trim": Color("a8764a"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.56, 0.24), "niche": false,
	},
	"deep_marid": {
		"name": "Подземелье", "void": Color("08070c"), "floor1": Color("6a7884"), "floor2": Color("5e6c78"),
		"grout": Color("3a4650"), "hi": Color("9aaab4"), "wall1": Color("56666f"), "wall2": Color("4a5a66"),
		"mortar": Color("2c3840"), "cornice": Color("7a8e98"), "band1": Color("2b62a0"), "band2": Color("d8dcd0"),
		"trim": Color("d0a850"), "carpet": Color("5a2630"), "carpet2": Color("7a3440"), "gold": Color("a8864a"),
		"glow": Color(1.0, 0.62, 0.30), "niche": true,
	},
	"bazaar": {
		"name": "Базар", "void": Color("120c10"), "floor1": Color("a37351"), "floor2": Color("996949"),
		"grout": Color("74503e"), "hi": Color("d69c69"), "wall1": Color("7a4a2e"), "wall2": Color("6b3f27"),
		"mortar": Color("4a2a18"), "cornice": Color("a06a3a"), "band1": Color("b8392b"), "band2": Color("f0dcb0"),
		"trim": Color("e0b040"), "carpet": Color("8a2f2f"), "carpet2": Color("b8392b"), "gold": Color("e0b040"),
		"glow": Color(1.0, 0.62, 0.25), "niche": true,
	},
	"registan": {
		"name": "Регистан", "void": Color("0b0d1a"), "floor1": Color("aca397"), "floor2": Color("9c9388"),
		"grout": Color("6a625c"), "hi": Color("d0c7b7"), "wall1": Color("b9a982"), "wall2": Color("a8986f"),
		"mortar": Color("7d6f50"), "cornice": Color("d8c9a0"), "band1": Color("1d5fa8"), "band2": Color("17b0c4"),
		"trim": Color("e6b422"), "carpet": Color("17508f"), "carpet2": Color("1d86b8"), "gold": Color("e6b422"),
		"glow": Color(1.0, 0.7, 0.35), "niche": true,
	},
	"roofs": {
		"name": "Крыши и дворы", "void": Color("1a0f0e"), "floor1": Color("a8613f"), "floor2": Color("9b5738"),
		"grout": Color("6e3a24"), "hi": Color("bd7551"), "wall1": Color("d9c7a0"), "wall2": Color("c7b38a"),
		"mortar": Color("9a8460"), "cornice": Color("ecdcb8"), "band1": Color("3f7d4e"), "band2": Color("e8d9b0"),
		"trim": Color("e0b040"), "carpet": Color("7a3128"), "carpet2": Color("a8453a"), "gold": Color("e0b040"),
		"glow": Color(1.0, 0.66, 0.3), "niche": false, "vines": true,
	},
	"mahalla": {
		"name": "Махалля", "void": Color("0f0c0a"), "floor1": Color("8a6a48"), "floor2": Color("836344"),
		"grout": Color("5e4630"), "hi": Color("9c7c58"), "wall1": Color("b08a5c"), "wall2": Color("a07c50"),
		"mortar": Color("7a5a38"), "cornice": Color("c8a070"), "band1": Color("2f7fa3"), "band2": Color("e8d9b0"),
		"trim": Color("e0b040"), "carpet": Color("7a3128"), "carpet2": Color("a8453a"), "gold": Color("e0b040"),
		"glow": Color(1.0, 0.66, 0.3), "niche": false, "vines": true,
	},
	"caravan": {
		"name": "Караван-сарай", "void": Color("0e0a08"), "floor1": Color("6b5240"), "floor2": Color("614a39"),
		"grout": Color("3e2d20"), "hi": Color("7d6350"), "wall1": Color("5e3a24"), "wall2": Color("52321f"),
		"mortar": Color("3a2214"), "cornice": Color("7d5236"), "band1": Color("d9782a"), "band2": Color("3e2314"),
		"trim": Color("f0b040"), "carpet": Color("6e2630"), "carpet2": Color("913a3f"), "gold": Color("f0b040"),
		"glow": Color(1.0, 0.55, 0.2), "niche": true,
	},
	"observatory": {
		"name": "Обсерватория Улугбека", "void": Color("070914"), "floor1": Color("6a769e"), "floor2": Color("616c93"),
		"grout": Color("434c70"), "hi": Color("8b97bd"), "wall1": Color("26306a"), "wall2": Color("202a5c"),
		"mortar": Color("161d44"), "cornice": Color("3b4a96"), "band1": Color("0f1536"), "band2": Color("e6c35a"),
		"trim": Color("f0d070"), "carpet": Color("141c44"), "carpet2": Color("2a3a8a"), "gold": Color("f0d070"),
		"glow": Color(0.7, 0.8, 1.0), "niche": true,
	},
	"shahizinda": {
		"name": "Шахи-Зинда", "void": Color("08141a"), "floor1": Color("9fc4cc"), "floor2": Color("92b8c1"),
		"grout": Color("5d8893"), "hi": Color("b4d4da"), "wall1": Color("2f7fa3"), "wall2": Color("276f92"),
		"mortar": Color("1b5470"), "cornice": Color("5ab0cf"), "band1": Color("f2f6f4"), "band2": Color("2ec4d6"),
		"trim": Color("e6b422"), "carpet": Color("20507a"), "carpet2": Color("2f78a8"), "gold": Color("e6b422"),
		"glow": Color(0.8, 0.95, 1.0), "niche": true,
	},
	"palace": {
		"name": "Дворец эмира", "void": Color("0c0708"), "floor1": Color("d8cdb8"), "floor2": Color("cfc3ac"),
		"grout": Color("a89a80"), "hi": Color("e8dfcc"), "wall1": Color("8a2a2a"), "wall2": Color("7a2222"),
		"mortar": Color("561616"), "cornice": Color("c04a3a"), "band1": Color("e6b422"), "band2": Color("1f5a8a"),
		"trim": Color("f2c230"), "carpet": Color("7a1424"), "carpet2": Color("a8283a"), "gold": Color("f2c230"),
		"glow": Color(1.0, 0.75, 0.35), "niche": true,
	},
	"guremir": {
		"name": "Гур-Эмир", "void": Color("07050d"), "floor1": Color("2a2440"), "floor2": Color("241e38"),
		"grout": Color("151126"), "hi": Color("3a3258"), "wall1": Color("1f7f8f"), "wall2": Color("186b7a"),
		"mortar": Color("0f4d5a"), "cornice": Color("2fa8b8"), "band1": Color("e6b422"), "band2": Color("0f3a45"),
		"trim": Color("f2c230"), "carpet": Color("4a1230"), "carpet2": Color("7a1f48"), "gold": Color("f2c230"),
		"glow": Color(1.0, 0.8, 0.3), "niche": true,
	},
	"lair": {
		"name": "Логово", "void": Color("0c0809"), "floor1": Color("4a3a30"), "floor2": Color("43342b"),
		"grout": Color("2c211b"), "hi": Color("5c4a3d"), "wall1": Color("6a4a36"), "wall2": Color("5c3f2e"),
		"mortar": Color("3a261a"), "cornice": Color("8a6444"), "band1": Color("1f6f78"), "band2": Color("e8d2a0"),
		"trim": Color("e0b040"), "carpet": Color("5a1f3a"), "carpet2": Color("8a2f4a"), "gold": Color("e0b040"),
		"glow": Color(1.0, 0.6, 0.25), "niche": true,
	},
}
const ORDER := ["bazaar", "registan", "roofs", "caravan", "observatory", "shahizinda", "guremir"]

const HERO_PAL := {"N": Color("b87f55"), "M": Color("9a4a3a"), "G": Color("fff0a0"), "B": Color("0f5a66"), "R": Color("a8281f"), "k": K, "h": Color("2b1a12"), "H": Color("5a3a28"), "s": Color("dca77a"), "r": Color("d63a2f"), "a": Color("20a6a6"), "b": Color("157680"), "g": Color("f2c230"), "p": Color("2d3f94"), "f": Color("6b3f22")}
const GUARD_PAL := {"N": Color("b07a50"), "M": Color("9a4a3a"), "G": Color("fff0a0"), "B": Color("5a1810"), "k": K, "w": Color("efe2c0"), "v": Color("c9b88e"), "t": Color("2ec4d6"), "m": Color("2a1a12"), "s": Color("d39a6c"), "a": Color("b8392b"), "b": Color("7f2418"), "g": Color("f2c230"), "p": Color("3a2a2a"), "f": Color("3a2616")}
const ARCHER_PAL := {"N": Color("b07a50"), "M": Color("9a4a3a"), "B": Color("224a28"), "k": K, "G": Color("2f5a2d"), "s": Color("d39a6c"), "a": Color("4a8a45"), "b": Color("2f6a38"), "g": Color("d9b45a"), "p": Color("4a3a2a"), "f": Color("3a2616")}
const BOSS_PAL := {"N": Color("b07a50"), "M": Color("9a4a3a"), "G": Color("fff0a0"), "B": Color("2e1c58"), "k": K, "w": Color("efe2c0"), "v": Color("c9b88e"), "t": Color("2ec4d6"), "g": Color("f2c230"), "s": Color("d39a6c"), "m": Color("1b1420"), "a": Color("6a3fa8"), "b": Color("442a78"), "p": Color("2a2050"), "f": Color("1b1420")}


# ---------- вспомогательное рисование в Image ----------

static func _img(w: int, h: int) -> Image:
	var i := Image.create(w, h, false, Image.FORMAT_RGBA8)
	i.fill(Color(0, 0, 0, 0))
	return i


static func _p(i: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < i.get_width() and y < i.get_height():
		i.set_pixel(x, y, c)


static func _r(i: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	i.fill_rect(Rect2i(x, y, w, h), c)


static func _ell(i: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			var dx := float(x - cx) / float(rx)
			var dy := float(y - cy) / float(ry)
			if dx * dx + dy * dy <= 1.0:
				_p(i, x, y, c)


static func _outline(i: Image, col: Color = K) -> Image:
	var w := i.get_width() + 2
	var h := i.get_height() + 2
	var o := _img(w, h)
	o.blit_rect(i, Rect2i(0, 0, i.get_width(), h - 2), Vector2i(1, 1))
	var r: Image = o.duplicate()
	for y in h:
		for x in w:
			if o.get_pixel(x, y).a < 0.5:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h and o.get_pixel(nx, ny).a > 0.5:
						var nc: Color = o.get_pixel(nx, ny)
						r.set_pixel(x, y, col.lerp(nc.darkened(0.6), 0.5))
						break
	return r


static func _empty(i: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= i.get_width() or y >= i.get_height():
		return true
	var c := i.get_pixel(x, y)
	return c.a < 0.5 or c.is_equal_approx(K)


# Объём: свет сверху-слева. Края справа и снизу темнее, сверху и слева светлее.
static func _shade(i: Image) -> Image:
	var r: Image = i.duplicate()
	for y in i.get_height():
		for x in i.get_width():
			var c := i.get_pixel(x, y)
			if c.a < 0.5 or c.is_equal_approx(K):
				continue
			var o := c
			if _empty(i, x + 1, y):
				o = o.darkened(0.27)
			elif _empty(i, x, y + 1):
				o = o.darkened(0.2)
			elif _empty(i, x + 2, y) or _empty(i, x, y + 2):
				o = o.darkened(0.08)
			if _empty(i, x, y - 1):
				o = o.lightened(0.22)
			elif _empty(i, x - 1, y):
				o = o.lightened(0.12)
			r.set_pixel(x, y, o)
	return r


static func _h(x: int, y: int, s: int) -> float:
	var n := (x * 73856093) ^ (y * 19349663) ^ (s * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	return float(n & 0xffff) / 65535.0


# ---------- люди ----------

static func _sym(pad: int, edge: String, inner: String) -> String:
	var rev := ""
	for i in range(edge.length() - 1, -1, -1):
		rev += edge[i]
	return ".".repeat(pad) + edge + inner + rev + ".".repeat(pad)


static func _rows(list: Array, width: int, who: String) -> Array:
	var out := []
	for k in list.size():
		var r: String = list[k]
		if r.length() != width:
			print("SPRITE ", who, " row ", k, " has ", r.length(), " need ", width)
		out.append(r)
	return out


static func _from_rows(rows: Array, pal: Dictionary) -> Image:
	var h := rows.size()
	var w: int = rows[0].length()
	var i := _img(w, h)
	for y in h:
		var r: String = rows[y]
		for x in mini(r.length(), w):
			var ch := r[x]
			if ch != "." and pal.has(ch):
				i.set_pixel(x, y, pal[ch])
	return i


static func _legs(frame: int, wide: bool) -> Array:
	if wide:
		return [_sym(4, "k", "ppppppkkpppppp"), _sym(4, "k", "ppppppkkpppppp"), _sym(4, "", "kffffffkkffffffk")]
	if frame == 0:
		return ["...kppk..kppk...", "...kppk..kppk...", "..kffffkkffffk.."]
	return ["..kppk....kppk..", "..kppk....kppk..", ".kffffk..kffffk."]


static func _body16(head_scarf: bool) -> Array:
	var rows := []
	if head_scarf:
		rows.append(_sym(3, "k", "rrrrrrrr"))
		rows.append(_sym(2, "k", "rrrrRRrrrr"))
		rows.append(_sym(1, "k", "aaaarrrraaaa"))
		rows.append(_sym(0, "k", "aaaaarrrraaaaa"))
	else:
		rows.append(_sym(3, "k", "bbbbbbbb"))
		rows.append(_sym(2, "k", "aaaaaaaaaa"))
		rows.append(_sym(1, "k", "aaaaaaaaaaaa"))
		rows.append(_sym(0, "k", "aaaaaaaaaaaaaa"))
	rows.append(_sym(0, "k", "aaaaaaaaaaaaaa"))
	rows.append(_sym(0, "k", "aabaaaaaaaabaa"))
	rows.append(_sym(0, "ks", "aaggGGggggaa"))
	rows.append(_sym(1, "k", "bbbbbbbbbbbb"))
	rows.append(_sym(1, "k", "bbbBbbbbBbbb"))
	rows.append(_sym(1, "k", "bbbbbbbbbbbb"))
	return rows


static func _char_rows(name: String, frame: int) -> Array:
	var rows := []
	match name:
		"hero":
			rows = [_sym(5, "", "kkkkkk"), _sym(3, "k", "hHHHhhhh"), _sym(2, "k", "hhHHHHhhhh"), _sym(1, "k", "hhhhHHhhhhhh"),
				_sym(1, "k", "hhhhhhhhhhhh"), _sym(1, "kh", "ssssssssss"), _sym(1, "kh", "ssssssssss"), _sym(1, "kh", "ssksssskss"),
				_sym(1, "kh", "sssssNssss"), _sym(2, "k", "ssssMMssss"), _sym(3, "k", "ssssssss")]
			rows = rows + _body16(true)
		"guard":
			rows = [_sym(5, "", "kkkkkk"), _sym(3, "k", "wwwwwwww"), _sym(2, "k", "wwwwttwwww"), _sym(1, "k", "wwwwwwwwwwww"),
				_sym(1, "k", "vvwwwwwwwwvv"), _sym(1, "k", "vvvvvvvvvvvv"), _sym(1, "k", "ssssssssssss"), _sym(1, "k", "ssksssssskss"),
				_sym(1, "k", "sssssNssssss"), _sym(1, "k", "ssmmmmmmmmss"), _sym(2, "k", "ssssssssss")]
			rows = rows + _body16(false)
		"archer":
			rows = [_sym(5, "", "kkkkkk"), _sym(3, "k", "GGGGGGGG"), _sym(2, "k", "GGGGGGGGGG"), _sym(1, "k", "GGGGGGGGGGGG"),
				_sym(1, "kG", "ssssssssss"), _sym(1, "kG", "ssksssskss"), _sym(1, "kG", "sssssNssss"), _sym(1, "kG", "ssssMMssss"),
				_sym(2, "kG", "ssssssss"), _sym(2, "k", "GGGGGGGGGG"), _sym(2, "k", "GGGGGGGGGG"), _sym(3, "k", "GGGGGGGG")]
			rows = rows + _body16(false).slice(1)
		_:
			return []
	rows = rows + _legs(frame, false)
	return _rows(rows, 16, name)


static func _boss_rows() -> Array:
	var rows := [
		_sym(8, "", "kkkkkkkk"), _sym(6, "k", "wwwwwwwwww"), _sym(4, "k", "wwwwwwttwwwwww"), _sym(3, "k", "wwwwwwwwwwwwwwww"),
		_sym(2, "k", "wwwwwwwwwwwwwwwwww"), _sym(2, "k", "vvvvvvvvvvvvvvvvvv"), _sym(2, "k", "gggggggggggggggggg"), _sym(2, "k", "ssssssssssssssssss"),
		_sym(2, "k", "ssssksssssssskssss"), _sym(2, "k", "ssssssssNNssssssss"), _sym(2, "k", "mmmssssssssssssmmm"), _sym(2, "k", "mmmmssssssssssmmmm"),
		_sym(3, "k", "mmmmmmmmmmmmmmmm"), _sym(4, "k", "mmmmmmmmmmmmmm"), _sym(3, "k", "bbbbbbbbbbbbbbbb"), _sym(2, "k", "ggaaaaaaaaaaaaaagg"),
		_sym(1, "k", "aaaaaaaaaaaaaaaaaaaa"), _sym(0, "k", "aaaaaaaaaaaaaaaaaaaaaa"), _sym(0, "k", "aaaaaaaaaggggaaaaaaaaa"), _sym(0, "k", "aaaaaaaaaaggaaaaaaaaaa"),
		_sym(0, "k", "aaaaaaaaaaaaaaaaaaaaaa"), _sym(0, "k", "aabaaaaaaaaaaaaaaaabaa"), _sym(0, "kss", "a" + "g".repeat(16) + "a"), _sym(1, "k", "bbbbbbbbbbbbbbbbbbbb"),
		_sym(1, "k", "bbbBbbbbbbbbbbBbbbbb"), _sym(2, "k", "bbbbbbbbbbbbbbbbbb"), _sym(2, "k", "bbbbbbbbbbbbbbbbbb"),
	]
	rows = rows + _legs(0, true)
	return _rows(rows, 24, "boss")

# ---------- предметы и оружие ----------

const SkillArt := preload("res://skill_art.gd")
static func _make(name: String, frame: int) -> Image:
	if name.begins_with("rig:"):
		var parts := name.split(":")
		return Rig.make(parts[1], parts[2], parts[3], frame)
	match name:
		"hero", "guard", "archer":
			var pal: Dictionary = HERO_PAL if name == "hero" else (GUARD_PAL if name == "guard" else ARCHER_PAL)
			return _shade(_from_rows(_char_rows(name, frame), pal))
		"boss":
			return _shade(_from_rows(_boss_rows(), BOSS_PAL))
		"barrel":
			var i := _img(10, 13)
			_r(i, 0, 2, 10, 9, Color("8a5a2e"))
			_ell(i, 5, 2, 5, 2, Color("b88444"))
			_ell(i, 5, 10, 5, 2, Color("6e4521"))
			_r(i, 0, 4, 10, 1, Color("3a2a22"))
			_r(i, 0, 8, 10, 1, Color("3a2a22"))
			_r(i, 8, 3, 2, 8, Color("6e4521"))
			_r(i, 1, 5, 1, 3, Color("b88444"))
			return _outline(_shade(i))
		"crate":
			var i := _img(14, 14)
			_r(i, 0, 0, 14, 14, Color("9a6a36"))
			_r(i, 0, 0, 14, 4, Color("c08a4a"))
			_r(i, 0, 4, 14, 1, Color("5a3a1c"))
			for k in 10:
				_p(i, 2 + k, 4 + k, Color("5a3a1c"))
				_p(i, 11 - k, 4 + k, Color("5a3a1c"))
			_r(i, 0, 4, 2, 10, Color("7a4f26"))
			_r(i, 12, 4, 2, 10, Color("7a4f26"))
			_r(i, 0, 12, 14, 2, Color("7a4f26"))
			return _outline(_shade(i))
		"urn":
			var i := _img(10, 14)
			var prof := [3, 3, 2, 2, 4, 6, 8, 10, 10, 10, 8, 6, 5, 4]
			for y in prof.size():
				var w: int = prof[y]
				_r(i, 5 - w / 2, y, w, 1, Color("b0562f"))
			_r(i, 0, 7, 10, 1, Color("f2c230"))
			_r(i, 0, 8, 10, 1, Color("7a3318"))
			_r(i, 3, 2, 4, 1, Color("f2c230"))
			_p(i, 2, 6, Color("d9825a"))
			_p(i, 2, 7, Color("d9825a"))
			_r(i, 3, 0, 4, 1, Color("7a3318"))
			return _outline(_shade(i))
		"pillar":
			var i := _img(12, 34)
			_r(i, 1, 0, 10, 4, Color("d8c9a0"))
			_r(i, 0, 3, 12, 2, Color("e6b422"))
			_r(i, 2, 5, 8, 25, Color("c9b88e"))
			_r(i, 2, 5, 2, 25, Color("e6dcbc"))
			_r(i, 8, 5, 2, 25, Color("9a8a66"))
			for y in range(8, 28, 6):
				_r(i, 2, y, 8, 2, Color("1d5fa8"))
				_p(i, 5, y, Color("17b0c4"))
				_p(i, 6, y, Color("17b0c4"))
			_r(i, 0, 30, 12, 4, Color("a8986f"))
			_r(i, 0, 30, 12, 1, Color("d8c9a0"))
			return _outline(_shade(i))
		"halberd":
			var i := _img(39,15)
			_r(i,0,6,37,3,Color("3a2330"))
			_r(i,1,7,36,1,Color("ca8052"))
			for x in [1,6,12,23,26,30]:
				_r(i,x,6,2,3,Color("edbf68"))
			for x in 9:
				var tall := 6-absi(x-4)
				_r(i,25+x,6-tall,1,tall,Color("4b526a"))
				_r(i,25+x,6-tall,1,2,Color("cbe8ee"))
				_r(i,25+x,6-tall,1,1,Color("fff9d8"))
			for x in 6:
				_r(i,27+x,9,1,6-x,Color("508ca2"))
				_r(i,32+x,6+x/3,1,3-2*(x/3),Color("e1faff"))
			_r(i,24,9,2,5,Color("b53839"))
			return i
		"scatter":
			var i := _img(18,13)
			for x in 5:
				_r(i,1+x,8-x/2,4,5,Color("482534"))
				_r(i,2+x,8-x/2,2,4,Color("ac5631"))
			_r(i,2,4,15,5,Color("352638"))
			_r(i,3,5,14,2,Color("b8d5db"))
			_r(i,14,3,4,6,Color("c68238"))
			_r(i,14,4,4,1,Color("ffe190"))
			_r(i,3,2,2,4,Color("f8c962"))
			_r(i,6,7,5,2,Color("e59a41"))
			return i
		"crossbow":
			var i := _img(26,23)
			_r(i,0,9,25,5,Color("3c2330"))
			_r(i,1,10,23,3,Color("a05a33"))
			_r(i,7,11,18,1,Color("d8b576"))
			for k in [1,5,8,16,22]:
				_r(i,k,9,1,5,Color("f6c662"))
			for side: int in [-1,1]:
				for j in 11:
					var x := 22-roundi(j*j/30.0)
					_r(i,x-1,11+side*j,4,1,Color("352239"))
					_r(i,x,11+side*j,2,1,Color("76b6bc") if j<9 else Color("ffc264"))
			_r(i,6,14,2,2,Color("8b6138"))
			return i
		"warhammer":
			var i := _img(26,15)
			_r(i,0,6,25,4,Color("422437"))
			_r(i,1,7,23,2,Color("a26039"))
			for x in [1,4,7,10,16]:
				_r(i,x,6,1,4,Color("e1a14a"))
			_r(i,17,1,8,13,Color("231e33"))
			_r(i,18,2,6,11,Color("56647b"))
			for y in [1,10]:
				_r(i,16,y,10,4,Color("242139"))
				_r(i,17,y+1,8,2,Color("b1cada"))
				_r(i,18,y+1,4,1,Color("fff1cb"))
			_r(i,19,5,4,5,Color("e1a14a"))
			_r(i,20,6,2,3,Color("208482"))
			return i
		"sickle":
			var i := _img(23,15)
			_r(i,0,6,16,4,Color("392138"))
			_r(i,1,7,14,2,Color("b06536"))
			for x in [1,5,9,13]:
				_r(i,x,6,1,4,Color("f4c368"))
			for k in 28:
				var a := lerpf(-2.7,1.76,k/27.0)
				var x := 15+roundi(cos(a)*5)
				var y := 6+roundi(sin(a)*5)
				_r(i,x-1,y-1,3,3,Color("586b87"))
				_p(i,x+roundi(cos(a)),y+roundi(sin(a)),Color("effcfa"))
			_r(i,13,7,4,5,Color("dd9747"))
			_r(i,14,8,2,3,Color("29cfa4"))
			return i
		"matchlock":
			var i := _img(26,9)
			_r(i,0,4,8,3,Color("713a2d"))
			_r(i,0,5,4,3,Color("aa6234"))
			_r(i,6,3,17,3,Color("a25a31"))
			_r(i,6,2,20,2,Color("435265"))
			_r(i,7,2,18,1,Color("b1c8cc"))
			for q in [1,8,14,21,24]:
				_r(i,q,3 if q==1 else 2,1,4,Color("f4be60"))
			_r(i,6,0,1,3,Color("edc875"))
			_p(i,7,0,Color("ff6937"))
			_r(i,7,6,2,1,Color("583027"))
			return i
		"sword","shamshir":
			var i := _img(25,9)
			_r(i,0,3,6,3,Color("693330"))
			for q in [0,2,4]: _p(i,q,4,Color("fac477"))
			_r(i,5,1,1,7,Color("deb050"))
			_r(i,4,3,3,3,Color("ffdf80"))
			_p(i,5,4,Color("268989"))
			for q in range(7,25):
				var y := 3-int(pow((q-7)/17.0,3)*(3 if name=="shamshir" else 2))
				_r(i,q,y,1,3 if q<23 else 1,Color("63788e"))
				_p(i,q,y,Color("f4f6db"))
				if q<23: _p(i,q,y+1,Color("73d6cf") if name=="shamshir" else Color("b0c7d7"))
			return i
		"divan":
			var i := _img(38,20)
			var tone := Color("913349") if frame<4 else Color("166669")
			for q in [2,33]: _r(i,q,14,3,6,Color("58312a"))
			_r(i,1,1,36,16,Color("723723"))
			_r(i,2,0,34,2,Color("d89550"))
			_r(i,3,2,32,12,tone.darkened(0.28))
			for q in 3:
				var x := 4+q*10
				_r(i,x,3,9,7,tone.lightened(0.14))
				_r(i,x+1,3,7,1,Color("fac982"))
				_r(i,x+3,6,3,1,Color("ffd790"))
				_r(i,x+4,5,1,3,Color("ffd790"))
				_r(i,x,10,9,4,tone)
				_r(i,x,10,9,1,tone.lightened(0.4))
			for q in [0,34]:
				_r(i,q,7,4,8,Color("9d5534"))
				_r(i,q,7,4,2,Color("ffca73"))
			for q in range(3,36,4): _r(i,q,15,2,1,Color("edb065"))
			if frame%4==2:
				_r(i,1,1,36,13,Color("7c412d"))
				for q in 7: _r(i,2+q*5,2,4,11,tone)
				_r(i,1,1,36,2,Color("d8944d"))
			if frame%2==1:
				i.rotate_90(CLOCKWISE if frame%4==1 else COUNTERCLOCKWISE)
			return _outline(i)
		"stall":
			var i := _img(30,26)
			var dye: Color = [Color("ad3736"),Color("167778"),Color("70447c"),Color("305e89")][frame%4]
			for x in [1,27]:
				_r(i,x,5,2,21,Color("6d3b27"))
				_r(i,x,6,1,19,Color("d5935a"))
				_r(i,x-1,12,4,2,Color("f2bb61"))
			_r(i,3,17,24,9,Color("683229"))
			for j in 6:
				_r(i,3+4*j,19,3,6,Color("a3673e"))
				_p(i,4+4*j,20,Color("f8c573"))
			_r(i,1,16,28,2,Color("edaa5b"))
			_r(i,10,17,10,8,dye)
			for j in 5:
				_r(i,10+2*j,24,1,2,Color("ffd68e"))
				_p(i,10+2*j,19+mini(j,4-j),Color("ffde8e"))
			for j in 3:
				var col: Color = [Color("d44827"),Color("70a249"),Color("ec9630"),Color("8d5799")][(j+frame)%4]
				for k in 3:
					var u := 5+j*8+k*2
					_ell(i,u,15-k%2,1,1,col)
					_p(i,u,14-k%2,col.lightened(0.45))
			for q in 6:
				var color := dye if q%2==0 else Color("edd4a1")
				var x := q*5
				_r(i,x,1,5,8,color)
				_r(i,x,2,1,6,color.lightened(0.24))
				_r(i,x+4,2,1,6,color.darkened(0.23))
				_r(i,x,8,5,2,color.darkened(0.28))
				_r(i,x+1,10,3,1,color)
				_p(i,x+2,11,Color("ffd170"))
			_r(i,0,0,30,1,Color("75452c"))
			return _outline(_shade(i))
		"fountain":
			var i := _img(52, 38)
			_ell(i, 26, 28, 25, 9, Color("8a7a58"))
			_ell(i, 26, 26, 25, 9, Color("d8c9a0"))
			_ell(i, 26, 26, 21, 7, Color("2a9fd0"))
			_ell(i, 26, 27, 17, 5, Color("58c4ec"))
			for k in 4:
				_p(i, 14 + k * 8, 27, Color("c8f0ff"))
				_p(i, 18 + k * 7, 25, Color("c8f0ff"))
			_r(i, 23, 8, 6, 17, Color("c9b88e"))
			_r(i, 23, 8, 2, 17, Color("e6dcbc"))
			_ell(i, 26, 8, 8, 3, Color("d8c9a0"))
			_ell(i, 26, 8, 6, 2, Color("58c4ec"))
			_r(i, 25, 0, 2, 7, Color("c8f0ff"))
			_p(i, 24, 2, Color("c8f0ff"))
			_p(i, 27, 3, Color("c8f0ff"))
			return _outline(_shade(i))
		"sack":
			var i := _img(11, 12)
			var prof := [3, 5, 5, 7, 9, 11, 11, 11, 11, 11, 10, 8]
			for y in prof.size():
				var w: int = prof[y]
				_r(i, 5 - w / 2, y, w, 1, Color("c9b27a"))
			_r(i, 3, 2, 5, 1, Color("8a6a3a"))
			_r(i, 5, 7, 1, 4, Color("a8905a"))
			_p(i, 2, 6, Color("e8d6a0"))
			return _outline(_shade(i))
		"plant":
			var i := _img(14, 18)
			_ell(i, 4, 6, 3, 5, Color("3f8a45"))
			_ell(i, 10, 5, 3, 5, Color("3f8a45"))
			_ell(i, 7, 4, 3, 4, Color("57a85a"))
			_ell(i, 7, 7, 5, 3, Color("2f6e38"))
			for j in 15:
				var u := 2+(j*7)%11
				var v := 2+(j*3+u)%8
				_r(i,u-1,v,2,1,Color("88b451") if j%2 else Color("246249"))
				if j%4==0: _p(i,u,v-1,Color("f49e5f"))
			_r(i, 2, 11, 10, 2, Color("c0703f"))
			_r(i, 3, 13, 8, 5, Color("b0562f"))
			_r(i, 3, 14, 8, 1, Color("f2c230"))
			_r(i, 3, 11, 8, 1, Color("3a2616"))
			return _outline(_shade(i))
		"table":
			var i := _img(26, 18)
			_r(i, 3, 10, 2, 8, Color("5a3a1c"))
			_r(i, 21, 10, 2, 8, Color("5a3a1c"))
			_r(i, 12, 12, 2, 6, Color("4a2e17"))
			_ell(i, 13, 8, 12, 5, Color("6e4521"))
			_ell(i, 13, 7, 12, 5, Color("a8723a"))
			_ell(i, 13, 7, 9, 3, Color("b8843f"))
			_ell(i, 9, 5, 2, 2, Color("e8e0d0"))
			_p(i, 12, 5, Color("e8e0d0"))
			_p(i, 7, 4, Color("e8e0d0"))
			_r(i, 15, 5, 2, 2, Color("2a6fb0"))
			_r(i, 18, 6, 2, 2, Color("2a6fb0"))
			return _outline(_shade(i))
		"cushion":
			var i := _img(16, 8)
			_ell(i, 8, 4, 7, 3, Color("b8392b"))
			_ell(i, 8, 3, 6, 2, Color("d9564a"))
			_p(i, 5, 4, Color("f2c230"))
			_p(i, 8, 3, Color("f2c230"))
			_p(i, 11, 4, Color("f2c230"))
			_p(i, 0, 6, Color("f2c230"))
			_p(i, 15, 6, Color("f2c230"))
			return _outline(_shade(i))
		"chest":
			var i := _img(18, 14)
			_r(i, 0, 5, 18, 9, Color("7a4f26"))
			_r(i, 0, 1, 18, 5, Color("9a6a36"))
			_ell(i, 9, 2, 9, 2, Color("b88444"))
			_r(i, 3, 1, 2, 13, Color("e0b040"))
			_r(i, 13, 1, 2, 13, Color("e0b040"))
			_r(i, 8, 5, 2, 4, Color("f2c230"))
			_r(i, 0, 12, 18, 2, Color("5a3a1c"))
			return _outline(_shade(i))
		"shield":
			var i := _img(9, 9)
			_ell(i, 4, 4, 4, 4, Color("c9a23a"))
			_ell(i, 4, 4, 3, 3, Color("b8392b"))
			_ell(i, 4, 4, 1, 1, Color("f2c230"))
			return _outline(i)
		"torch":
			var i := _img(5, 12)
			_r(i, 2, 5, 1, 7, Color("5a3a1c"))
			_r(i, 0, 4, 5, 2, Color("8a8a96"))
			_r(i, 0, 3, 1, 2, Color("8a8a96"))
			_r(i, 4, 3, 1, 2, Color("8a8a96"))
			return _outline(_shade(i))
		"flame":
			var i := _img(5, 7)
			var o := 1 if frame % 2 == 0 else 0
			_ell(i, 2, 4, 2, 2, Color("e0561a"))
			_r(i, 2, 1 + o, 1, 3, Color("e0561a"))
			_ell(i, 2, 4, 1, 2, Color("ffb030"))
			_p(i, 2, 5, Color("fff0a0"))
			return i
		"coin":
			var i := _img(6, 6)
			_ell(i, 3, 3, 2, 2, Color("f2c230"))
			_r(i, 2, 0, 2, 6, Color("f2c230"))
			_r(i, 0, 2, 6, 2, Color("f2c230"))
			_p(i, 2, 2, Color("fff0a0"))
			_p(i, 3, 3, Color("c08a10"))
			return _outline(_shade(i))
		"bread", "bread_low", "bread_sick":
			# Самаркандская лепёшка с узорной серединкой. Кадр — число заполненных половин.
			var base := Color("e49a43") if name=="bread" else (Color("ce5538") if name=="bread_low" else Color("94ad45"))
			var bread := _from_rows(["..aaa..",".ahhha.","ahbbbaa","ahbabba","aabbbba",".aaaaa.","..bbb.."],{"a":base,"h":base.lightened(0.55),"b":base.darkened(0.36)})
			for y in 7:
				for x in 7:
					if bread.get_pixel(x,y).a>0 and (frame==0 or (frame==1 and x>=4)):
						bread.set_pixel(x,y,Color("524251") if x in [0,6] or y in [0,6] else Color("302736"))
			return _outline(bread)
		"heart", "heart0":
			var c := Color("e04545") if name == "heart" else Color("3a1a22")
			var rows := [".rr.rr.", "rwrrrrr", "rrrrrrr", ".rrrrr.", "..rrr..", "...r..."]
			var pal := {"r": c, "w": Color("ff9a9a") if name == "heart" else Color("5a2a34")}
			return _outline(_from_rows(rows, pal))
		"bullet_r", "bullet_c":
			var i := _img(5, 5)
			var c1 := Color("e8412a") if name == "bullet_r" else Color("f0e6c8")
			var c2 := Color("ffb08a") if name == "bullet_r" else Color("ffffff")
			_ell(i, 2, 2, 2, 2, c1)
			_p(i, 1, 1, c2)
			return _outline(_shade(i))
		"dagger":
			var i := _img(12, 3)
			_r(i, 0, 1, 3, 1, Color("6b3f22"))
			_r(i, 3, 0, 1, 3, Color("f2c230"))
			_r(i, 4, 1, 8, 1, Color("f2f6fa"))
			_r(i, 4, 0, 6, 1, Color("aab4c0"))
			_r(i, 4, 2, 6, 1, Color("aab4c0"))
			return i
		"spear":
			# листовидный наконечник с красной кистью
			var i := _img(33, 5)
			_r(i, 0, 2, 24, 1, Color("c98a45"))
			_r(i, 0, 3, 24, 1, Color("3a2012"))
			_r(i, 23, 1, 2, 3, Color("b8392b"))
			_r(i, 25, 2, 1, 1, Color("8a98ab"))
			_r(i, 26, 1, 2, 3, Color("aab4c0"))
			_r(i, 28, 1, 2, 2, Color("f2f6fa"))
			_r(i, 27, 0, 2, 5, Color("aab4c0"))
			_r(i, 27, 1, 3, 2, Color("f2f6fa"))
			_r(i, 30, 2, 3, 1, Color("f2f6fa"))
			return i
		"bow":
			var i := _img(8, 20)
			_r(i, 1, 1, 1, 18, Color(0.9, 0.9, 0.85, 0.5))
			for y in 20:
				var d := absf(float(y) - 9.5) / 9.5
				var bx := 1 + int((1.0 - d * d) * 4.4)
				_p(i, bx, y, Color("c98a45"))
				_p(i, bx + 1, y, Color("3a2012"))
			_r(i, 5, 8, 2, 4, Color("b8392b"))
			return i
		"mace":
			var i := _img(18, 7)
			_r(i, 0, 3, 12, 1, Color("8a5a2e"))
			# круглая головка с шипом на конце
			_r(i, 12, 2, 1, 3, Color("c08a10"))
			_r(i, 13, 1, 3, 5, Color("f2c230"))
			_r(i, 12, 2, 5, 3, Color("f2c230"))
			_r(i, 13, 5, 3, 1, Color("c08a10"))
			_p(i, 13, 2, Color("fff0a0"))
			_p(i, 17, 3, Color("dfe6ea"))
			return i
		"kumgan":
			# медный кумган с длинным носиком
			var i := _img(12, 16)
			var prof := [2, 2, 3, 2, 2, 4, 6, 8, 8, 8, 8, 7, 6, 4, 4, 6]
			for y in prof.size():
				var w: int = prof[y]
				_r(i, 6 - w / 2, y, w, 1, Color("c07a3a"))
			_r(i, 2, 8, 8, 1, Color("f2c230"))
			_r(i, 4, 1, 4, 1, Color("e8a050"))
			_p(i, 3, 7, Color("f0c080"))
			_p(i, 3, 9, Color("f0c080"))
			for k in 4:
				_p(i, 9 + k / 2, 9 - k, Color("a8622a"))
			_p(i, 11, 5, Color("c07a3a"))
			_r(i, 1, 6, 1, 5, Color("8a4a1c"))
			_p(i, 2, 5, Color("8a4a1c"))
			_p(i, 2, 11, Color("8a4a1c"))
			_r(i, 4, 15, 4, 1, Color("8a4a1c"))
			return _outline(_shade(i))
		"scrolls":
			# стеллаж со свитками звёздных таблиц
			var i := _img(16, 18)
			_r(i, 0, 0, 16, 18, Color("5a3a1c"))
			_r(i, 1, 1, 14, 16, Color("2a1a10"))
			for row in 3:
				var yy := 2 + row * 5
				_r(i, 1, yy + 4, 14, 1, Color("7a4f26"))
				for k in 4:
					var col: Color = [Color("f0dcb0"), Color("e8d2a0"), Color("d8c090"), Color("f4e6c4")][(k + row) % 4]
					_ell(i, 3 + k * 3, yy + 2, 1, 1, col)
					_p(i, 3 + k * 3, yy + 2, Color("a8282a") if (k + row) % 3 == 0 else Color("1d5fa8"))
			_r(i, 0, 0, 16, 1, Color("9a6a36"))
			return _outline(_shade(i))
		"candle":
			# золочёный подсвечник из Тилля-Кори
			var i := _img(10, 18)
			_r(i, 4, 0, 2, 3, Color("f4efe6"))
			_p(i, 4, 0, Color("fff0a0"))
			_r(i, 2, 3, 6, 1, Color("f2c230"))
			_r(i, 4, 4, 2, 9, Color("e0a820"))
			_r(i, 4, 4, 1, 9, Color("fff0a0"))
			_ell(i, 5, 8, 2, 1, Color("f2c230"))
			_r(i, 2, 13, 6, 2, Color("e0a820"))
			_r(i, 1, 15, 8, 3, Color("c88c10"))
			_r(i, 1, 15, 8, 1, Color("f2c230"))
			return _outline(_shade(i))
		# ---------- товары дневной ярмарки ----------
		"axe":
			var i := _img(18, 9)
			_r(i, 0, 4, 14, 1, Color("6b4a2b"))
			_r(i, 0, 5, 13, 1, Color("4a3020"))
			_r(i, 12, 1, 3, 7, Color("aab4c0"))
			_r(i, 15, 0, 2, 9, Color("dfe6ea"))
			_p(i, 17, 1, Color("f2f6fa"))
			_p(i, 17, 7, Color("f2f6fa"))
			_r(i, 12, 3, 1, 3, Color("8a98ab"))
			_p(i, 1, 4, Color("f2c230"))
			return i
		"bl_pchak":
			# пчак с персидской вязью: широкий клинок, золотая вязь по долу, рукоять из рога
			var i := _img(18, 5)
			_r(i, 0, 1, 5, 3, Color("3a1c2a"))
			_p(i, 1, 2, Color("e8d2a0"))
			_p(i, 3, 2, Color("e8d2a0"))
			_r(i, 5, 0, 1, 5, Color("f2c230"))
			_r(i, 6, 1, 10, 2, Color("dfe6ea"))
			_r(i, 6, 3, 9, 1, Color("8a98ab"))
			_p(i, 16, 1, Color("dfe6ea"))
			_p(i, 17, 1, Color("aab4c0"))
			for k in 4:
				_p(i, 7 + k * 2, 2 - (k % 2), Color("f2c230"))
			return i
		"bl_sabre":
			# сабля с арабской вязью: изогнутый клинок, золотая надпись у пяты
			var i := _img(25, 6)
			_r(i, 0, 3, 4, 1, Color("2a1a12"))
			_r(i, 0, 2, 4, 1, Color("5a2a1a"))
			_r(i, 4, 0, 1, 6, Color("f2c230"))
			_r(i, 5, 3, 12, 1, Color("f2f6fa"))
			_r(i, 5, 2, 11, 1, Color("aab4c0"))
			_r(i, 16, 2, 5, 1, Color("f2f6fa"))
			_r(i, 17, 1, 5, 1, Color("aab4c0"))
			_r(i, 21, 0, 3, 1, Color("f2f6fa"))
			_p(i, 24, 0, Color("aab4c0"))
			for k in 5:
				_p(i, 6 + k * 2, 2 + (k % 2), Color("f2c230"))
			_p(i, 15, 3, Color("17b0c4"))
			return i
		"bl_star":
			# клинок звёздной вязи: прямой, бирюзовая звезда на пяте, вязь со звёздами
			var i := _img(27, 5)
			_r(i, 0, 1, 5, 3, Color("1d3f6a"))
			_r(i, 1, 2, 3, 1, Color("f2c230"))
			_r(i, 5, 0, 1, 5, Color("f2c230"))
			_r(i, 6, 1, 18, 3, Color("dfe6ea"))
			_r(i, 6, 3, 17, 1, Color("8a98ab"))
			_r(i, 24, 2, 2, 1, Color("dfe6ea"))
			_p(i, 26, 2, Color("aab4c0"))
			_p(i, 7, 2, Color("2ec4d6"))
			_p(i, 8, 1, Color("2ec4d6"))
			_p(i, 8, 3, Color("2ec4d6"))
			for k in 6:
				_p(i, 10 + k * 2, 2 - (k % 2), Color("f2c230"))
			return i
		"f_kovyor", "kovyor_roll":
			# свёрнутый ковёр (значок и предмет для кражи)
			var i := _img(18, 8)
			_r(i, 1, 1, 16, 6, Color("a8282a"))
			_r(i, 1, 1, 16, 1, Color("c84a3a"))
			for k in 4:
				_r(i, 3 + k * 4, 2, 1, 4, Color("e0a820"))
			_ell(i, 1, 4, 1, 3, Color("6e1a1a"))
			_ell(i, 1, 4, 0, 1, Color("f0dcb0"))
			_r(i, 16, 1, 2, 6, Color("1d5fa8"))
			return _outline(_shade(i))
		"f_kovyor_floor":
			# небольшой ковёр на полу у входа
			var i := _img(30, 10)
			_r(i, 0, 0, 30, 10, Color("1d5fa8"))
			_r(i, 2, 1, 26, 8, Color("a8282a"))
			_r(i, 4, 3, 22, 4, Color("e0a820"))
			_r(i, 6, 4, 18, 2, Color("a8282a"))
			for k in 6:
				_p(i, 3 + k * 5, 0, Color("f0dcb0"))
				_p(i, 3 + k * 5, 9, Color("f0dcb0"))
			return _outline(i)
		"f_tahta":
			# сандал-тахта: деревянный помост с курпачой и подушками
			var i := _img(28, 14)
			_r(i, 0, 6, 28, 8, Color("6e4521"))
			_r(i, 0, 6, 28, 2, Color("9a6a36"))
			for k in 4:
				_r(i, 2 + k * 7, 8, 1, 6, Color("4a2e17"))
			_r(i, 1, 3, 26, 3, Color("1d5fa8"))
			_r(i, 1, 2, 26, 1, Color("2d6fc8"))
			for k in 6:
				_p(i, 3 + k * 4, 4, Color("e0a820"))
			_ell(i, 4, 2, 3, 2, Color("a8282a"))
			_ell(i, 23, 2, 3, 2, Color("a8282a"))
			return _outline(_shade(i))
		"f_dastarkhan":
			# низкий столик с дастарханом: лепёшки, пиалы, фрукты
			var i := _img(22, 10)
			_ell(i, 11, 5, 11, 4, Color("f0dcb0"))
			_ell(i, 11, 5, 9, 3, Color("e8d2a0"))
			_r(i, 1, 7, 20, 3, Color("6e4521"))
			_ell(i, 6, 4, 2, 1, Color("d8a050"))
			_ell(i, 15, 4, 2, 1, Color("d8a050"))
			_p(i, 10, 3, Color("1d5fa8"))
			_p(i, 12, 4, Color("1d5fa8"))
			_p(i, 9, 6, Color("a8282a"))
			_p(i, 13, 6, Color("4a8a45"))
			return _outline(_shade(i))
		"tut","anar":
			var i := _img(42,46)
			for j in 25:
				var u := 17+roundi(sin(j*0.22)*2)
				_r(i,u,21+j,7,1,Color("522b2b"))
				_r(i,u+1,21+j,3,1,Color("945635"))
				_p(i,u+2+j%2,21+j,Color("bc7c46"))
			for d in [-1,1]:
				for j in 13:
					_r(i,19+j*d,31-j,4,3,Color("673929"))
					_r(i,19+j*d,43+j/6,4,1,Color("65382a"))
			var green := [Color("193e39"),Color("255643"),Color("347343"),Color("65963c"),Color("98b44b")]
			for layer in 3:
				for j in 8:
					var u := 20+roundi(cos(j*2.4)*(15-layer*3))
					var v := 20+roundi(sin(j*2.4)*7)-layer*5
					_ell(i,u,v,6,6,green[layer])
					_ell(i,u-1,v-2,5,4,green[layer+1])
					for leaf in 6:
						_r(i,u-4+((j+leaf*5)%8),v-5+((j*3+leaf)%5),2,1,green[layer+2])
			for j in 11:
				var u := 5+(j*7)%31
				var v := 11+(j*11)%15
				if name=="anar":
					_ell(i,u,v,2,2,Color("822e2c"))
					_r(i,u-1,v-1,3,2,Color("d94b2d"))
					_p(i,u-1,v-1,Color("ffbc54"))
					_p(i,u,v-3,Color("b3362b"))
				else:
					_r(i,u,v,2,3,Color("512346"))
					_p(i,u,v,Color("f2c1a6"))
			return _outline(_shade(i))
		"aivan":
			# айван: терраса на резных столбах под виноградным навесом, на ней тахта
			var i := _img(58, 40)
			_r(i, 0, 34, 58, 6, Color("8a6a48"))
			_r(i, 0, 34, 58, 1, Color("b8946a"))
			for cx in [3, 20, 36, 53]:
				_r(i, cx, 10, 3, 24, Color("7a4e28"))
				_r(i, cx, 10, 1, 24, Color("a8703a"))
				_r(i, cx - 1, 30, 5, 4, Color("5a3a1c"))
				_r(i, cx - 1, 10, 5, 2, Color("5a3a1c"))
			_r(i, 0, 7, 58, 3, Color("6e4521"))
			# виноградная лоза и гроздья
			for k in 30:
				var vx := (k * 13) % 58
				var vy := (k * 7) % 9
				_ell(i, vx, vy + 2, 3, 2, Color("3d6e32") if k % 2 else Color("2f5a2a"))
			for gx in [8, 27, 44]:
				_r(i, gx, 10, 3, 2, Color("5a2a5a"))
				_r(i, gx + 1, 12, 2, 2, Color("6e3a6e"))
				_p(i, gx + 1, 14, Color("6e3a6e"))
			# тахта с курпачой
			_r(i, 9, 26, 40, 5, Color("6e4521"))
			_r(i, 9, 24, 40, 2, Color("a8282a"))
			_r(i, 11, 24, 6, 2, Color("e0b040"))
			_r(i, 30, 24, 6, 2, Color("1d5fa8"))
			_r(i, 10, 31, 2, 3, Color("4a2e17"))
			_r(i, 46, 31, 2, 3, Color("4a2e17"))
			return _outline(_shade(i))
		"darvoza":
			# дарвоза: резная деревянная калитка в глиняной стене
			var i := _img(22, 30)
			_r(i, 0, 0, 22, 30, Color("b08a5c"))
			_r(i, 2, 3, 18, 27, Color("6e4521"))
			_ell(i, 11, 4, 9, 3, Color("6e4521"))
			_r(i, 3, 5, 7, 24, Color("8a5a30"))
			_r(i, 12, 5, 7, 24, Color("8a5a30"))
			for yy in [8, 15, 22]:
				_r(i, 4, yy, 5, 4, Color("6e4521"))
				_r(i, 13, yy, 5, 4, Color("6e4521"))
				_p(i, 6, yy + 1, Color("c08a4a"))
				_p(i, 15, yy + 1, Color("c08a4a"))
			_r(i, 10, 5, 2, 24, Color("4a2e17"))
			_r(i, 8, 16, 2, 2, Color("e0b040"))
			_r(i, 12, 16, 2, 2, Color("e0b040"))
			_r(i, 0, 0, 22, 1, Color("c8a070"))
			return _outline(_shade(i))
		"sling":
			# праща: два ремня и кожаный кармашек с камнем
			var i := _img(16, 6)
			_r(i, 0, 2, 6, 1, Color("8a6a40"))
			_r(i, 10, 2, 6, 1, Color("8a6a40"))
			_ell(i, 8, 2, 2, 2, Color("6e4521"))
			_p(i, 8, 2, Color("b0a898"))
			_r(i, 0, 1, 2, 3, Color("5a3a1c"))
			return _outline(_shade(i))
		"letter":
			# сложенная старая бумага с печатью
			var i := _img(12, 9)
			_r(i, 0, 1, 12, 8, Color("e8d6a8"))
			_r(i, 0, 1, 12, 1, Color("f4e6c0"))
			_r(i, 2, 3, 8, 1, Color("8a6a40"))
			_r(i, 2, 5, 6, 1, Color("8a6a40"))
			_r(i, 8, 5, 3, 3, Color("a8282a"))
			return _outline(_shade(i))
		"keyring":
			# связка ключей на кольце
			var i := _img(12, 10)
			_ell(i, 4, 3, 3, 3, Color("c8a040"))
			_ell(i, 4, 3, 2, 2, Color(0, 0, 0, 0))
			_r(i, 5, 4, 6, 1, Color("e0c060"))
			_r(i, 9, 5, 1, 2, Color("e0c060"))
			_r(i, 3, 5, 1, 5, Color("b0b0b8"))
			_r(i, 3, 9, 3, 1, Color("b0b0b8"))
			_r(i, 6, 4, 1, 5, Color("909098"))
			_r(i, 6, 8, 2, 1, Color("909098"))
			return _outline(_shade(i))
		"grapes_plate":
			# гроздь винограда на блюде
			var i := _img(12, 10)
			_ell(i, 6, 8, 6, 2, Color("d8c8a0"))
			_ell(i, 6, 7, 5, 1, Color("1d5fa8"))
			for k in [[4, 2], [6, 2], [8, 2], [5, 4], [7, 4], [6, 6], [3, 4], [9, 4]]:
				_r(i, k[0], k[1], 2, 2, Color("6e3a6e"))
			_p(i, 5, 2, Color("a86aa8"))
			_r(i, 6, 0, 1, 2, Color("4a8a45"))
			return _outline(_shade(i))
		"throne":
			# трон эмира: золотая спинка-арка, красные подушки, львы на подлокотниках
			var i := _img(28, 30)
			var g := Color("e6b422")
			var g2 := Color("b8860b")
			_r(i, 3, 18, 22, 10, g2)
			_ell(i, 14, 9, 11, 9, g)
			_ell(i, 14, 10, 8, 7, Color("8a1424"))
			_ell(i, 14, 10, 5, 4, Color("a8283a"))
			_p(i, 14, 3, Color("2ec4d6"))
			_r(i, 6, 17, 16, 5, Color("a8283a"))
			_r(i, 6, 21, 16, 2, Color("7a1424"))
			_r(i, 1, 15, 5, 10, g)
			_r(i, 22, 15, 5, 10, g)
			_p(i, 2, 15, Color("6a4a10"))
			_p(i, 25, 15, Color("6a4a10"))
			_r(i, 4, 28, 20, 2, g2)
			return _outline(_shade(i))
		"ring":
			# перстень Зулмат-бека: золото и чёрный камень
			var i := _img(9, 9)
			_ell(i, 4, 5, 4, 3, Color("e6b422"))
			_ell(i, 4, 5, 2, 1, Color(0, 0, 0, 0))
			_r(i, 3, 0, 3, 3, Color("1a1418"))
			_p(i, 4, 1, Color("6a5a7a"))
			return _outline(i)
		"sagana":
			# сагана: ступенчатое надгробие из светлого камня, на лицевой стороне полоса голубой плитки
			var i := _img(22, 17)
			_r(i, 0, 13, 22, 4, Color("9a917c"))
			_r(i, 2, 6, 18, 8, Color("bdb39d"))
			_r(i, 2, 4, 18, 3, Color("e2dccb"))
			_r(i, 5, 1, 12, 3, Color("ece7da"))
			_r(i, 8, 0, 6, 1, Color("f6f2e8"))
			for k in 8:
				var tc := Color("2f7fa3") if k % 2 == 0 else Color("6cc4dc")
				_r(i, 3 + k * 2, 8, 2, 2, tc)
				_r(i, 3 + k * 2, 10, 2, 1, Color("e6b422") if k % 2 == 1 else Color("1b5470"))
			_r(i, 0, 16, 22, 1, Color("6e6656"))
			return _outline(i)
		"tandir":
			# тандыр: глиняная печь для лепёшек
			var i := _img(18, 18)
			_ell(i, 9, 10, 8, 7, Color("c08a5a"))
			_ell(i, 9, 7, 6, 3, Color("8a5a38"))
			_ell(i, 9, 7, 4, 2, Color("2a1a10"))
			_ell(i, 9, 7, 2, 1, Color("e07030"))
			_r(i, 2, 14, 14, 3, Color("a07048"))
			return _outline(_shade(i))
		"a_dog":
			# пёс чайханщика: рыжий, белое пятно на морде, на верёвке
			var i := _img(16, 11)
			var fur := Color("a8622a")
			_r(i, 3, 3, 9, 4, fur)
			var st := 1 if frame % 2 == 1 else 0
			_r(i, 3 + st, 7, 2, 4, fur)
			_r(i, 10 - st, 7, 2, 4, fur)
			_r(i, 0, 2 - st, 3, 1, fur)
			_r(i, 11, 1, 4, 4, fur)
			_p(i, 11, 0, Color("6e3a18"))
			_p(i, 14, 0, Color("6e3a18"))
			_r(i, 13, 2, 3, 2, Color("f4efe6"))
			_p(i, 15, 2, K)
			_p(i, 12, 2, K)
			_r(i, 0, 2, 3, 1, fur)
			_r(i, 4, 3, 7, 1, Color("c07a3a"))
			_p(i, 11, 5, Color("c0392b"))
			return _outline(_shade(i))
		"a_cat":
			# кошка медника: серая в полоску, белые грудка и лапки, ошейник с колокольчиком
			# нарисована вдвое подробнее и выводится в половинном масштабе (см. spr)
			var i := _img(26, 22)
			var g := Color("8d8a98")
			var dk := Color("56535f")
			var hi := Color("b4b1be")
			var wh := Color("f1ede4")
			var pink := Color("e08b92")
			var eye := Color("8cf0a0")
			var cs := 1 if frame % 2 == 1 else 0
			# хвост трубой
			for q in [Vector2i(5, 13), Vector2i(4, 12), Vector2i(3, 11), Vector2i(2, 10), Vector2i(2, 9), Vector2i(2, 8), Vector2i(2, 7), Vector2i(3, 6), Vector2i(4, 5), Vector2i(5, 5)]:
				var sway := cs if q.y < 8 else 0
				_r(i, q.x + sway, q.y, 2, 2, g)
			_r(i, 2, 8, 2, 1, dk)
			_r(i, 2, 11, 2, 1, dk)
			_r(i, 5 + cs, 5, 2, 2, wh)
			# дальние лапы темнее
			_r(i, 7 - cs, 15, 2, 5, dk)
			_r(i, 14 + cs, 15, 2, 5, dk)
			# туловище
			_ell(i, 10, 13, 6, 4, g)
			_r(i, 6, 10, 7, 1, hi)
			for x in [6, 9, 12]:
				_r(i, x, 9, 1, 4, dk)
			_ell(i, 15, 14, 2, 3, wh)
			# ближние лапы с белыми носочками
			for x in [5 + cs, 12 - cs, 16 - cs]:
				_r(i, x, 15, 2, 5, g)
				_r(i, x, 19, 3, 2, wh)
			# голова
			_ell(i, 17, 8, 5, 4, g)
			for k in 4:
				_r(i, 13 + (k + 1) / 2, 4 - k, maxi(1, 4 - k), 1, g)
				_r(i, 18 + (k + 1) / 2, 4 - k, maxi(1, 4 - k), 1, g)
			_r(i, 15, 3, 1, 2, pink)
			_r(i, 20, 3, 1, 2, pink)
			_r(i, 17, 4, 1, 3, dk)
			_r(i, 15, 5, 1, 1, dk)
			_r(i, 19, 5, 1, 1, dk)
			# глаза со зрачком и бликом
			for x in [14, 19]:
				_r(i, x, 7, 3, 2, eye)
				_r(i, x + 1, 7, 1, 2, K)
				_p(i, x, 7, wh)
			# мордочка, нос, усы
			_r(i, 16, 10, 5, 2, wh)
			_r(i, 18, 9, 2, 1, pink)
			_p(i, 18, 11, dk)
			# ошейник и колокольчик
			_r(i, 13, 12, 7, 1, Color("c0392b"))
			_r(i, 16, 13, 2, 2, Color("f2c230"))
			_p(i, 16, 13, Color("fff0a0"))
			var o := _outline(_shade(i))
			# усы тонкие, поверх контура (картинка с контуром на пиксель шире)
			_r(o, 23, 10, 3, 1, wh)
			_r(o, 23, 12, 2, 1, hi)
			_r(o, 13, 11, 3, 1, hi)
			return o
		"a_camel":
			# верблюд караванщика: два горба, клеймо на боку
			var i := _img(24, 22)
			var cm := Color("c8a060")
			_r(i, 4, 7, 14, 6, cm)
			_ell(i, 8, 6, 3, 2, cm)
			_ell(i, 14, 6, 3, 2, cm)
			_r(i, 17, 4, 2, 6, cm)
			_r(i, 18, 1, 5, 3, cm)
			_p(i, 21, 1, K)
			_r(i, 22, 3, 2, 1, Color("8a6a3a"))
			var ms := 1 if frame % 2 == 1 else 0
			for x in [5, 7, 14, 16]:
				var xo: int = x + (ms if x in [5, 14] else -ms)
				_r(i, xo, 13, 2, 9, cm)
				_r(i, xo, 20, 2, 2, Color("8a6a3a"))
			_r(i, 2, 8, 2, 1, cm)
			_r(i, 10, 9, 3, 3, Color("6e3a18"))
			_p(i, 11, 10, cm)
			_r(i, 6, 6, 10, 1, Color("a8282a"))
			_r(i, 4, 7, 14, 1, Color("dcb878"))
			return _outline(_shade(i))
		"f_kazan", "kazan":
			# чугунный казан для плова
			var i := _img(14, 11)
			_ell(i, 7, 6, 7, 5, Color("2a2a30"))
			_ell(i, 7, 3, 6, 2, Color("4a4a54"))
			_ell(i, 7, 3, 5, 1, Color("c8a050"))
			_r(i, 0, 3, 1, 2, Color("2a2a30"))
			_r(i, 13, 3, 1, 2, Color("2a2a30"))
			_p(i, 4, 7, Color("6a6a76"))
			return _outline(_shade(i))
		"f_sunduk":
			var i := _img(12, 10)
			_r(i, 0, 2, 12, 8, Color("8a4a1c"))
			_r(i, 0, 2, 12, 3, Color("a8622a"))
			_r(i, 0, 5, 12, 1, Color("e0a820"))
			_r(i, 5, 4, 2, 3, Color("f2c230"))
			_r(i, 1, 0, 10, 2, Color("c07a3a"))
			return _outline(_shade(i))
		"c_lamellar","c_leather","c_mail","c_heavy","c_black","c_spike","c_mirror","c_dev","c_pocket","c_felt":
			var i := _img(18,18)
			var metal := name in ["c_lamellar","c_mail","c_heavy","c_mirror"]
			_r(i,1,1,16,6,K)
			_r(i,4,3,10,14,K)
			for k in [2,12]:
				_r(i,k,2,4,4,Color("a4c5c6") if metal else Color("d18a44"))
			for j in 4:
				for k in 3:
					_r(i,5+k*3,5+j*3,2,2,Color("82a6b0") if metal else Color("ae6133"))
					_p(i,5+k*3,5+j*3,Color("eee3ba"))
			_r(i,4,12,10,2,Color("713829"))
			_r(i,8,12,3,2,Color("efbb60"))
			_r(i,6,0,6,4,Color.TRANSPARENT)
			return i
		"c_chapan":
			# чапан до пят: полосатый стёганый халат
			var i := _img(14, 16)
			_r(i, 3, 0, 8, 16, Color("2a5a6a"))
			_r(i, 0, 2, 4, 9, Color("2a5a6a"))
			_r(i, 10, 2, 4, 9, Color("2a5a6a"))
			for x in [4, 7, 10]:
				_r(i, x, 1, 1, 15, Color("e0b040"))
			_r(i, 6, 0, 2, 16, Color("1a3a48"))
			_r(i, 3, 7, 8, 1, Color("c0392b"))
			return _outline(_shade(i))
		"c_doppi":
			# тюбетейка: чёрная с белым узором «калампир»
			var i := _img(12, 8)
			_r(i, 1, 2, 10, 6, Color("1b1420"))
			_r(i, 2, 1, 8, 1, Color("1b1420"))
			for k in 4:
				_p(i, 2 + k * 3, 4, Color("f4efe6"))
				_p(i, 3 + k * 3, 5, Color("f4efe6"))
			_r(i, 1, 7, 10, 1, Color("3a3048"))
			return _outline(_shade(i))
		"c_uniform":
			# форма стражника: красный халат и белая чалма
			var i := _img(14, 16)
			_ell(i, 7, 3, 5, 3, Color("efe2c0"))
			_p(i, 7, 2, Color("2ec4d6"))
			_r(i, 3, 6, 8, 10, Color("b8392b"))
			_r(i, 0, 7, 3, 6, Color("b8392b"))
			_r(i, 11, 7, 3, 6, Color("b8392b"))
			_r(i, 3, 10, 8, 1, Color("f2c230"))
			_r(i, 6, 6, 2, 10, Color("7f2418"))
			return _outline(_shade(i))
		"kurpacha":
			# курпача: стопка стёганых одеял на полу с подушкой
			var i := _img(26, 10)
			var cols := [Color("a8282a"), Color("1d5fa8"), Color("e0a820")]
			for k in 3:
				_r(i, 1, 2 + k * 2, 24, 3, cols[k])
				for j in 6:
					_p(i, 3 + j * 4, 3 + k * 2, Color(cols[k]).lightened(0.35))
			_r(i, 1, 8, 24, 2, Color("6e2a1a"))
			_ell(i, 5, 2, 4, 2, Color("f0dcb0"))
			_p(i, 5, 2, Color("d8c090"))
			return _outline(_shade(i))
		"hbarrel":
			# большая пустая бочка без крышки: в неё можно залезть
			var i := _img(16, 21)
			_r(i, 0, 3, 16, 15, Color("8a5a2e"))
			_ell(i, 8, 17, 8, 3, Color("6e4521"))
			for k in 5:
				_r(i, 1 + k * 3, 4, 1, 14, Color("7a4c26"))
			_r(i, 0, 7, 16, 2, Color("3a2a22"))
			_r(i, 0, 14, 16, 2, Color("3a2a22"))
			_r(i, 13, 4, 3, 14, Color("6e4521"))
			_r(i, 2, 9, 2, 5, Color("b88444"))
			_ell(i, 8, 3, 8, 3, Color("b88444"))
			_ell(i, 8, 3, 7, 2, Color("1a100c"))
			_r(i, 3, 3, 10, 1, Color("0e0806"))
			return _outline(_shade(i))
		"keyscroll":
			# свиток-ключ к вязи: свёрнутая бумага, золотые торцы, бирюзовая лента
			var i := _img(12, 7)
			_r(i, 1, 1, 10, 5, Color("f0dcb0"))
			_r(i, 1, 1, 10, 1, Color("fff4d8"))
			_r(i, 1, 5, 10, 1, Color("d8c090"))
			_r(i, 0, 1, 1, 5, Color("e0a820"))
			_r(i, 11, 1, 1, 5, Color("e0a820"))
			_r(i, 5, 0, 2, 7, Color("17b0c4"))
			_p(i, 3, 3, Color("8a5a2e"))
			_p(i, 8, 3, Color("8a5a2e"))
			_p(i, 9, 2, Color("8a5a2e"))
			return _outline(_shade(i))
		"ic_scribe":
			# калам и чернильница писца
			var i := _img(12, 12)
			_r(i, 1, 8, 6, 4, Color("1d3f6a"))
			_r(i, 1, 8, 6, 1, Color("f2c230"))
			_r(i, 2, 7, 4, 1, Color("0a0a12"))
			for k in 8:
				_p(i, 4 + k, 7 - k, Color("c9a26a"))
			_p(i, 11, 0, Color("6b3f22"))
			_p(i, 8, 11, Color("f0dcb0"))
			_r(i, 8, 9, 4, 3, Color("f0dcb0"))
			return _outline(_shade(i))
		"pchak":
			# узбекский нож пчак: тёмная рукоять с костяными вставками
			var i := _img(15, 4)
			_r(i, 0, 1, 5, 2, Color("2a1a12"))
			_p(i, 1, 1, Color("efe2c0"))
			_p(i, 3, 2, Color("efe2c0"))
			_r(i, 5, 0, 1, 4, Color("f2c230"))
			_r(i, 6, 1, 8, 1, Color("f2f6fa"))
			_r(i, 6, 2, 7, 1, Color("aab4c0"))
			_p(i, 14, 1, Color("aab4c0"))
			return i
		"shield":
			var i := _img(13, 13)
			_ell(i, 6, 6, 6, 6, Color("8a98ab"))
			_ell(i, 6, 6, 5, 5, Color("7a4a2a"))
			_ell(i, 6, 6, 3, 3, Color("a06a3a"))
			for q in [Vector2i(6, 2), Vector2i(6, 10), Vector2i(2, 6), Vector2i(10, 6)]:
				_p(i, q.x, q.y, Color("dfe6ea"))
			_ell(i, 6, 6, 1, 1, Color("f2c230"))
			return _outline(i)
		"armor":
			# кольчуга
			var i := _img(12, 12)
			_r(i, 2, 1, 8, 11, Color("8a98ab"))
			_r(i, 0, 1, 2, 5, Color("8a98ab"))
			_r(i, 10, 1, 2, 5, Color("8a98ab"))
			_r(i, 4, 0, 4, 2, Color(0, 0, 0, 0))
			for y in range(0, 12):
				for x in range(0, 12):
					if (x + y) % 2 == 0 and i.get_pixel(x, y).a > 0.0:
						_p(i, x, y, Color("c4ccd6"))
			_r(i, 2, 7, 8, 1, Color("7a4a2a"))
			_p(i, 6, 7, Color("f2c230"))
			return _outline(_shade(i))
		"plov":
			# плов горкой на риштанском лягане
			var i := _img(16, 9)
			_ell(i, 8, 6, 7, 2, Color("1d5fa8"))
			_ell(i, 8, 6, 6, 1, Color("f4efe6"))
			_ell(i, 8, 4, 5, 3, Color("e8b040"))
			for q in [Vector2i(5, 4), Vector2i(8, 3), Vector2i(11, 5), Vector2i(7, 5), Vector2i(10, 3)]:
				_p(i, q.x, q.y, Color("e8702a"))
			for q in [Vector2i(6, 3), Vector2i(9, 5), Vector2i(4, 5), Vector2i(12, 4)]:
				_p(i, q.x, q.y, Color("f8e0a0"))
			_r(i, 7, 1, 3, 2, Color("6b3f22"))
			_p(i, 7, 1, Color("9a6038"))
			_r(i, 2, 7, 12, 1, Color("1d5fa8"))
			_r(i, 4, 8, 8, 1, Color("143a6a"))
			return _outline(_shade(i))
		"non":
			# лепёшка с узором в середине
			var i := _img(12, 7)
			_ell(i, 6, 3, 5, 3, Color("c8803a"))
			_ell(i, 6, 3, 3, 1, Color("e8c070"))
			for q in [Vector2i(5, 3), Vector2i(7, 3), Vector2i(6, 2), Vector2i(6, 4)]:
				_p(i, q.x, q.y, Color("8a5020"))
			_r(i, 3, 1, 3, 1, Color("e8a860"))
			return _outline(_shade(i))
		"samsa":
			var i := _img(10, 7)
			var ws := [2, 4, 6, 8, 10, 10, 8]
			for y in ws.size():
				var w: int = ws[y]
				_r(i, 5 - w / 2, y, w, 1, Color("d89a48"))
			_r(i, 1, 5, 8, 1, Color("b07028"))
			for q in [Vector2i(4, 2), Vector2i(6, 3), Vector2i(3, 4), Vector2i(7, 4)]:
				_p(i, q.x, q.y, Color("fff0c8"))
			return _outline(_shade(i))
		"melon":
			var i := _img(13, 8)
			_ell(i, 6, 4, 6, 3, Color("e8c84a"))
			for x in [3, 6, 9]:
				_r(i, x, 2, 1, 5, Color("b89a30"))
			_r(i, 2, 4, 9, 1, Color("c8aa38"))
			_r(i, 3, 1, 3, 1, Color("f8e890"))
			_p(i, 12, 4, Color("6a8a35"))
			return _outline(_shade(i))
		"grapes":
			var i := _img(8, 10)
			for q in [Vector2i(2, 3), Vector2i(5, 3), Vector2i(3, 5), Vector2i(6, 5), Vector2i(2, 7) - Vector2i(-1, 0), Vector2i(4, 8), Vector2i(1, 5)]:
				_ell(i, q.x, q.y, 1, 1, Color("7a3a8a"))
				_p(i, q.x - 1, q.y - 1, Color("b070c0"))
			_r(i, 4, 0, 1, 2, Color("6b4a2b"))
			_r(i, 5, 1, 2, 1, Color("4a8a45"))
			return _outline(_shade(i))
		"atlas":
			# рулон хан-атласа с узором абр (икат)
			var i := _img(14, 8)
			var cols := [Color("f2c230"), Color("c0306a"), Color("2a8a6a"), Color("1d5fa8"), Color("f4efe6")]
			for x in 12:
				for y in 8:
					var k := (x + absi(y - 4)) / 2 % cols.size()
					_p(i, x + 2, y, cols[k])
			_ell(i, 2, 4, 2, 4, Color("e0b040"))
			_ell(i, 2, 4, 1, 2, Color("8a2050"))
			return _outline(_shade(i))
		"lagan":
			# риштанское блюдо: синий узор по белому
			var i := _img(14, 7)
			_ell(i, 7, 3, 7, 3, Color("1d5fa8"))
			_ell(i, 7, 3, 6, 2, Color("f4efe6"))
			_ell(i, 7, 3, 3, 1, Color("1d86b8"))
			for q in [Vector2i(2, 3), Vector2i(12, 3), Vector2i(7, 1), Vector2i(7, 5)]:
				_p(i, q.x, q.y, Color("17508f"))
			_p(i, 7, 3, Color("f2c230"))
			return _outline(_shade(i))
		"suzani":
			# стопка сюзане: вышитые покрывала
			var i := _img(16, 10)
			var cols := [Color("a8282a"), Color("f0dcb0"), Color("1d5fa8")]
			for k in 3:
				_r(i, 1, 1 + k * 3, 14, 3, cols[k])
				_r(i, 1, 1 + k * 3, 14, 1, Color(cols[k]).lightened(0.2))
				for j in 4:
					_p(i, 3 + j * 3, 2 + k * 3, Color("f2c230") if k != 0 else Color("2a7a3a"))
			_r(i, 0, 1, 1, 9, Color("8a1f22"))
			return _outline(_shade(i))
		"astrolabe":
			# астролябия Улугбека на каменной подставке (кадр 1: подставка пуста)
			var i := _img(18, 24)
			_r(i, 2, 20, 14, 4, Color("a8986f"))
			_r(i, 2, 20, 14, 1, Color("d8c9a0"))
			_r(i, 5, 13, 8, 7, Color("c9b88e"))
			_r(i, 5, 13, 2, 7, Color("e6dcbc"))
			_r(i, 5, 15, 8, 1, Color("1d5fa8"))
			_r(i, 5, 17, 8, 1, Color("17b0c4"))
			_r(i, 3, 12, 12, 2, Color("d8c9a0"))
			if frame == 0:
				_ell(i, 9, 6, 6, 6, Color("c88c10"))
				_ell(i, 9, 6, 5, 5, Color("f2c230"))
				_ell(i, 9, 6, 3, 3, Color("e0a820"))
				for k in 8:
					var a := float(k) * TAU / 8.0
					_p(i, 9 + int(round(cos(a) * 4.0)), 6 + int(round(sin(a) * 4.0)), Color("fff0a0"))
				_r(i, 9, 2, 1, 8, Color("7a4a10"))
				_r(i, 6, 6, 7, 1, Color("7a4a10"))
				_r(i, 8, 0, 3, 1, Color("f2c230"))
				_p(i, 7, 4, Color("fffbe0"))
			return _outline(_shade(i))
		"lampstand":
			# фонарь на столбе у площади
			var i := _img(9, 32)
			_r(i, 1, 29, 7, 3, Color("4a3a30"))
			_r(i, 3, 9, 3, 20, Color("3a2a22"))
			_r(i, 3, 9, 1, 20, Color("6a5040"))
			_r(i, 1, 0, 7, 1, Color("c88c10"))
			_r(i, 0, 1, 9, 1, Color("f2c230"))
			_r(i, 1, 2, 7, 6, Color("ffd070"))
			_r(i, 1, 2, 1, 6, Color("c88c10"))
			_r(i, 7, 2, 1, 6, Color("c88c10"))
			_r(i, 4, 2, 1, 6, Color("c88c10"))
			_r(i, 2, 3, 2, 3, Color("fff0c0"))
			_r(i, 1, 8, 7, 1, Color("f2c230"))
			return _outline(i)
		"lantern":
			# ручной фонарь дозорного (кадр 1: погас)
			var i := _img(6, 9)
			var lit := frame == 0
			_r(i, 2, 0, 2, 1, Color("8a8a96"))
			_r(i, 1, 1, 4, 1, Color("c88c10"))
			_r(i, 1, 2, 4, 5, Color("ffd070") if lit else Color("3a3040"))
			if lit:
				_r(i, 2, 3, 2, 3, Color("fff6d0"))
			_r(i, 1, 2, 1, 5, Color("c88c10"))
			_r(i, 4, 2, 1, 5, Color("c88c10"))
			_r(i, 0, 7, 6, 2, Color("a87010"))
			return _outline(i)
		"hatch":
			# люк подземного хода в полу
			var i := _img(18, 12)
			_r(i, 0, 0, 18, 12, Color("2a1a12"))
			_r(i, 1, 1, 16, 10, Color("7a4f26"))
			for k in 4:
				_r(i, 1 + k * 4, 1, 1, 10, Color("5a3a1c"))
				_r(i, 2 + k * 4, 1, 1, 10, Color("9a6a36"))
			_r(i, 1, 3, 16, 1, Color("6a6a76"))
			_r(i, 1, 8, 16, 1, Color("6a6a76"))
			_ell(i, 9, 6, 2, 2, Color("b0b0bc"))
			_ell(i, 9, 6, 1, 1, Color("5a3a1c"))
			return _outline(_shade(i))
		"coinpile":
			# горка монет в тайнике: frame 0..3 — размер
			var sz: int = [3, 5, 7, 9][clampi(frame, 0, 3)]
			var i := _img(sz * 2 + 4, sz + 4)
			for y in sz:
				var w: int = int(float(sz * 2) * (float(y + 1) / float(sz)))
				_r(i, sz + 2 - w / 2, 2 + y, w, 1, Color("e0a820") if y % 2 == 0 else Color("c88c10"))
			for k in sz:
				_p(i, 3 + (k * 5) % (sz * 2), 2 + sz - 1 - (k % 3), Color("fff0a0"))
			_p(i, sz + 2, 1, Color("f2c230"))
			_p(i, sz + 2, 2, Color("fff0a0"))
			return _outline(_shade(i))
		"ic_hp":
			# стёганый чапан
			var i := _img(12, 12)
			_r(i, 3, 1, 6, 11, Color("2d3f94"))
			_r(i, 1, 2, 3, 7, Color("2d3f94"))
			_r(i, 8, 2, 3, 7, Color("2d3f94"))
			for y in range(2, 12, 2):
				_r(i, 3, y, 6, 1, Color("4a62c0"))
			_r(i, 5, 1, 2, 11, Color("f2c230"))
			_r(i, 1, 8, 3, 1, Color("f2c230"))
			_r(i, 8, 8, 3, 1, Color("f2c230"))
			return _outline(_shade(i))
		"ic_quiet":
			# мягкие ичиги
			var i := _img(12, 12)
			_r(i, 3, 0, 5, 9, Color("6b3f22"))
			_r(i, 3, 8, 8, 3, Color("6b3f22"))
			_r(i, 4, 1, 2, 7, Color("8a5a30"))
			_r(i, 3, 0, 5, 1, Color("b8392b"))
			_r(i, 3, 11, 9, 1, Color("3a2616"))
			_p(i, 10, 9, Color("8a5a30"))
			return _outline(_shade(i))
		"ic_speed":
			# сапог с крылом
			var i := _img(12, 12)
			_r(i, 4, 1, 4, 8, Color("a8482e"))
			_r(i, 4, 8, 7, 3, Color("a8482e"))
			_r(i, 5, 2, 1, 6, Color("d8744a"))
			_r(i, 4, 1, 4, 1, Color("f2c230"))
			_r(i, 4, 11, 8, 1, Color("3a2616"))
			for k in 3:
				_r(i, k, 3 + k * 2, 4 - k, 1, Color("f2f6fa"))
			return _outline(_shade(i))
		"ic_wind":
			# пояс канатоходца: концы кушака летят по ветру
			var i := _img(12, 12)
			_r(i, 0, 2, 7, 3, Color("2ec7bf"))
			_r(i, 0, 4, 7, 1, Color("1b8f8c"))
			_r(i, 5, 1, 2, 5, Color("f2c230"))
			_r(i, 7, 3, 4, 2, Color("2ec7bf"))
			_r(i, 9, 2, 3, 1, Color("2ec7bf"))
			_r(i, 6, 6, 3, 2, Color("1b8f8c"))
			_r(i, 8, 8, 4, 1, Color("1b8f8c"))
			_r(i, 1, 8, 4, 1, Color("dfe6ea"))
			_r(i, 0, 10, 6, 1, Color("dfe6ea"))
			return _outline(_shade(i))
		"ic_edge":
			# точильный камень и искры
			var i := _img(12, 12)
			_r(i, 0, 7, 12, 4, Color("7a8090"))
			_r(i, 0, 7, 12, 1, Color("a0a8b8"))
			_r(i, 2, 2, 9, 1, Color("f2f6fa"))
			_r(i, 1, 3, 2, 1, Color("6b3f22"))
			_p(i, 9, 5, Color("fff0a0"))
			_p(i, 11, 4, Color("ffb030"))
			_p(i, 10, 6, Color("ffb030"))
			return _outline(_shade(i))
		"ic_picks":
			# связка отмычек
			var i := _img(12, 12)
			_ell(i, 3, 3, 3, 3, Color("c9a23a"))
			_ell(i, 3, 3, 1, 1, Color(0, 0, 0, 0))
			_r(i, 5, 5, 6, 1, Color("d4dde8"))
			_r(i, 5, 7, 5, 1, Color("d4dde8"))
			_r(i, 4, 9, 6, 1, Color("d4dde8"))
			_p(i, 11, 4, Color("d4dde8"))
			_p(i, 10, 8, Color("d4dde8"))
			_p(i, 10, 10, Color("d4dde8"))
			return _outline(_shade(i))
		"ic_fingers":
			# ловкая рука с монетой
			var i := _img(12, 12)
			_r(i, 2, 5, 7, 6, Color("dca77a"))
			for k in 4:
				_r(i, 2 + k * 2, 1 + (k % 2), 1, 5, Color("dca77a"))
			_r(i, 9, 6, 2, 2, Color("dca77a"))
			_r(i, 2, 11, 7, 1, Color("2d3f94"))
			_ell(i, 9, 2, 2, 2, Color("f2c230"))
			_p(i, 9, 2, Color("fff0a0"))
			return _outline(_shade(i))
	if SkillArt.MAP.has(name):
		return _outline(_shade(SkillArt.make(name)))
	return _img(1, 1)


static func img(name: String, frame: int = 0) -> Image:
	var key := "%s#%d" % [name, frame]
	_door.lock()
	if not _imgs.has(key):
		_imgs[key] = _make(name, frame)
	var i: Image = _imgs[key]
	_door.unlock()
	return i


# Предмет мелким пикселем: точка вдвое мельче старой, размер на экране прежний (size_of).
const Matter := preload("res://matter.gd")
static var mat := ""              # из чего оружие, которое сейчас рисуют в руке
const Fine := preload("res://fine.gd")
const Things := preload("res://things.gd")
const PetsArt := preload("res://pets_art.gd")
const Svoe := preload("res://svoe.gd")
const Props = preload("res://props.gd")         # предметы из Blender
static var _fines := {}
static func fine(name: String, frame: int = 0) -> Image:
	if "~" in name:      # своё оружие, собранное у наковальни
		var own: Image = Svoe.art(name.get_slice("@", 0), name.get_slice("@", 1))
		return own if own != null else fine(name.get_slice("~", 0).trim_suffix("@iron"), frame)
	if "@" in name:
		return Matter.paint(fine(name.get_slice("@", 0), frame), name.get_slice("@", 1))
	var key := "%s#%d" % [name, frame]
	_door.lock()
	if not _fines.has(key):
		var i: Image = Props.image(name, frame)
		if i == null:
			i = PetsArt.make(name, frame) if name.begins_with("pet:") else Things.make(name, frame)
		if i == null:
			i = Hero3D.Plain.Dishes.art(name)
		if i == null:
			i = preload("res://fishing.gd").art(name)
		var arm: Image = Hero3D.icon(name)
		if arm != null:
			i = arm
		if name == "waterskin":
			i = Hero3D.Plain.bag()
		if name.begins_with("cl_"):
			i = load("res://taken.gd").icon(name.substr(3))
		if name.begins_with("c_") and Hero3D.Plain.KINDS.has(name.substr(2)) and Hero3D.on:
			i = Hero3D.Plain.icon(name.substr(2))
		if name.begins_with("c_") and Hero3D.Suits.KINDS.has(name.substr(2)) and Hero3D.on:
			i = Hero3D.Suits.icon(name.substr(2))
		if i == null:
			i = img(name, frame)
			if name != "a_cat":
				i = Fine.refine(i)
		_fines[key] = i
	var done: Image = _fines[key]
	_door.unlock()
	return done


# имя → кадр → картинка: складывать строку-ключ на каждый рисунок каждого кадра дорого
static var _quick := {}
static var _quick_fine := {}
static func forget_quick() -> void:
	_quick.clear()
	_quick_fine.clear()


static func tex(name: String, frame: int = 0) -> Texture2D:
	var row = _quick.get(name)
	if row == null:
		row = {}
		_quick[name] = row
	var t = row.get(frame)
	if t == null:
		t = _tex(name, frame)
		row[frame] = t
	return t


static func _tex(name: String, frame: int) -> Texture2D:
	var key := "%s#%d" % [name, frame]
	if not _texs.has(key):
		var art := fine(name, frame)
		_door.lock()
		var map: Image = null if "~" in name else Props.map(name.get_slice("@", 0), frame)
		_door.unlock()
		_texs[key] = _relief(art, map)
	return _texs[key]


# размер спрайта в старых точках: на него умножают масштаб
static func size_of(t: Texture2D) -> Vector2:
	return t.get_size() * 0.5


# ---------- рисование спрайтов на экране ----------

# Деталь в масштабе экрана, только для нужных кадров. Размер силуэта и точка опоры прежние.
static func costume(name: String,frame: int) -> Image:
	var parts := name.split(":")
	return Thief.new().paint(parts[1],parts[2],parts[3],frame)

# картинка вместе с картой нормалей
static func _relief(art: Image, map: Image) -> Texture2D:
	var t := ImageTexture.create_from_image(art)
	if map == null:
		return t
	var both := CanvasTexture.new()
	both.diffuse_texture = t
	both.normal_texture = ImageTexture.create_from_image(map)
	both.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return both


static func detailed(name: String,frame: int) -> Texture2D:
	var row = _quick_fine.get(name)
	if row == null:
		row = {}
		_quick_fine[name] = row
	var t = row.get(frame)
	if t == null:
		t = _detailed(name, frame)
		row[frame] = t
	return t


static func _detailed(name: String,frame: int) -> Texture2D:
	var key := "fine:%s#%d"%[name,frame]
	if not _texs.has(key):
		var parts := name.split(":")
		var shot: Array = Hero3D.frame(parts[1],parts[2],parts[3],frame)
		if not shot.is_empty():
			_texs[key] = _relief(shot[0], shot[2] if shot.size() > 2 else null)
			_grips[key] = shot[1]
			return _texs[key]
		var painter = Thief.new()
		_texs[key] = ImageTexture.create_from_image(painter.paint(parts[1],parts[2],parts[3],frame))
		_grips[key] = painter.grip
	return _texs[key]


# где на экране ладонь персонажа в этом кадре (pos — ноги, как у spr)
static var _grips := {}
static func hand_of(name: String, frame: int, pos: Vector2, flip: bool) -> Vector2:
	detailed(name, frame)
	var g: Vector2 = _grips["fine:%s#%d"%[name,frame]]
	var off := (g + Vector2(0.5, 0.5)) * 1.5 - Vector2(46.5, 90.0)
	if flip:
		off.x = -off.x
	return pos + off


# оружие в ладони: hx — за какое место держат (пиксели картинки от рукояти)
const GRIP_X := {"halberd":8.0,"scatter":4.0,"crossbow":6.0,"warhammer":4.0,"sickle":3.0,"matchlock": 5.0, "shamshir": 2.0, "dagger": 1.5, "pchak": 2.5, "sword": 2.0, "spear": 11.0, "mace": 2.5, "axe": 3.0, "bow": 5.0, "sling": 1.5, "bl_pchak": 2.5, "bl_sabre": 2.0, "bl_star": 2.5, "shield": 6.0,
	"whip": 2.0, "flail": 3.5, "kisten": 2.0, "twin": 1.5, "kard": 2.0, "staff": 12.0, "chekan": 3.0, "claws": 0.5, "zulfikar": 3.0, "chakra": 1.0, "throwing": 1.5, "fire_pot": 7.0, "blowpipe": 3.0, "war_fan": 0.5,
	"akinak": 1.5, "orlat": 3.0, "mahayra": 2.0, "gurz": 2.5, "baktra": 3.0}
# в руках оружие меньше, чем в сумке и на прилавке: длина клинка — две трети человека. Урон и дальность тут ни при чём
const ARM := 0.76
static func arm_tex(name: String) -> ImageTexture:
	if mat != "" and name in Matter.METAL:
		name += "@" + mat
	var key := "arm:" + name
	if not _texs.has(key):
		var im: Image = fine(name, 0).duplicate()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(maxi(1, roundi(im.get_width() * ARM)), maxi(1, roundi(im.get_height() * ARM)), Image.INTERPOLATE_BILINEAR)
		for y in im.get_height():
			for x in im.get_width():
				var q := im.get_pixel(x, y)
				im.set_pixel(x, y, Color(q, 1.0) if q.a > 0.42 else Color(0, 0, 0, 0))
		_texs[key] = ImageTexture.create_from_image(im)
	return _texs[key]


static func held(c: CanvasItem, name: String, hand: Vector2, ang: float, skin: Color = Color("e6a16c"), grip := -1.0) -> void:
	var home := float(GRIP_X.get(name, 2.0))
	if "~" in mat and Svoe.KIND.has(name) and grip < 0.0:
		piece(c, name, hand, ang)
		fist(c, hand, skin)
		return
	if not piece(c, name, hand + Vector2.from_angle(ang) * (home - (grip if grip >= 0.0 else home)) * 3.0 * ARM, ang):
		var t := arm_tex(name)
		# влево смотрящее оружие переворачиваем, чтобы клинок не оказался вверх ногами
		var side := 3.0 if cos(ang) >= -0.01 else -3.0
		c.draw_set_transform(hand, ang, Vector2(1.5, side * 0.5))
		c.draw_texture(t, Vector2(-2.0 * ARM * (grip if grip >= 0.0 else home), -t.get_height() / 2.0))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	fist(c, hand, skin)


static var coat := {}                    # смазка на оружии вора, пока его рисуют: {k, lit} (oils.gd)
static var coat_t := 0.0
static var tip := Vector2.ZERO           # где сейчас остриё последнего нарисованного оружия (искра замаха)

# оружие или его часть под любым углом, без ладони. false — такой картинки нет
static func piece(c: CanvasItem, name: String, at: Vector2, ang: float) -> bool:
	if "~" in mat and Svoe.KIND.has(name):
		Svoe.oil = coat.get("k", "") if not coat.get("lit", false) else ""
		tip = at + Vector2.from_angle(ang) * Svoe.turned(c, name, mat, at, ang)
		Svoe.oil = ""
		if not coat.is_empty():
			Oil.over(c, at, tip, coat, coat_t)
		return true
	var strip := Hero3D.arm(name)
	if strip == null:
		return false
	# снято со всех сторон: берём ближайший поворот, влево смотрит зеркало
	var left := cos(ang) < -0.01
	var a := wrapf(PI - ang if left else ang, -PI, PI)
	var k := clampi(roundi((a / PI + 0.5) * (Hero3D.TURNS - 1)), 0, Hero3D.TURNS - 1)
	var of := mat.get_slice("~", 0).replace("iron", "") if name in Matter.METAL else ""
	var oil: String = coat.get("k", "") if not coat.get("lit", false) else ""
	var key := "arm:%s:%d%s%s" % [name, k, of, oil]
	var n := strip.get_height() / 2
	if not _texs.has(key):
		var map: Image = strip.get_region(Rect2i(k * n, n, n, n)) if Hero3D.lit else null
		var bare_: Image = Matter.paint(strip.get_region(Rect2i(k * n, 0, n, n)), of)
		_texs[key] = _relief(bare_ if oil == "" else Oil.dab(bare_, (float(k) / (Hero3D.TURNS - 1) - 0.5) * PI, name, oil), map)
	var side_ := n * 1.5
	c.draw_texture_rect(_texs[key], Rect2(roundf(at.x - side_ * 0.5), roundf(at.y - side_ * 0.5), -side_ if left else side_, side_), false)
	tip = at + Vector2.from_angle(ang) * (n * 0.75 - 5.0)
	if not coat.is_empty():
		Oil.over(c, at, tip, coat, coat_t)
	return true


# пальцы поверх рукояти
# великан: пока big больше 1, люди и оружие рисуются крупнее от точки foot (боссы, bosses.gd)
static var big := 1.0
static var foot := Vector2.ZERO

static func fist(c: CanvasItem, hand: Vector2, skin: Color) -> void:
	if big != 1.0:
		hand = foot + (hand - foot) * big
	c.draw_rect(Rect2(hand.x - 4.0, hand.y - 4.0, 8.0, 8.0), Color("20192c"))
	c.draw_rect(Rect2(hand.x - 3.0, hand.y - 3.0, 6.0, 6.0), skin)
	c.draw_rect(Rect2(hand.x - 3.0, hand.y + 1.0, 6.0, 2.0), skin.darkened(0.28))

static func spr(c: CanvasItem, name: String, pos: Vector2, s: int = 3, frame: int = 0, flip: bool = false, mod: Color = Color.WHITE) -> void:
	# pos: низ по центру спрайта (ноги)
	var fine := s>=3 and name.begins_with("rig:")
	var t := detailed(name,frame) if fine else tex(name,frame)
	var sz := t.get_size() * (s * 0.5)
	if big != 1.0:
		sz *= big
		pos = foot + (pos - foot) * big
	var x := roundf(pos.x - sz.x / 2.0)
	var y := roundf(pos.y - sz.y)
	if flip:
		# Godot отражает картинку при отрицательной ширине, но левый край оставляет на месте
		c.draw_texture_rect(t, Rect2(x, y, -sz.x, sz.y), false, mod)
	else:
		c.draw_texture_rect(t, Rect2(x, y, sz.x, sz.y), false, mod)


# спрайт на ветру: полосы сдвигаются тем сильнее, чем они выше; корень стоит на месте
static func sway(c: CanvasItem, name: String, pos: Vector2, s: float, frame: int, bend: float, mod := Color.WHITE, flip := false) -> void:
	var t := tex(name, frame)
	var w := t.get_width()
	var hh := t.get_height()
	var k := s * 0.5
	var x := roundf(pos.x - w * k / 2.0)
	var y := roundf(pos.y - hh * k)
	var y0 := 0
	while y0 < hh:
		var n := mini(6, hh - y0)
		var up := 1.0 - (y0 + n * 0.5) / hh
		var dx := roundf(bend * up * up / 1.5) * 1.5
		var r := Rect2(x + dx, y + y0 * k, -w * k if flip else w * k, n * k)
		c.draw_texture_rect_region(t, r, Rect2(0, y0, w, n), mod)
		y0 += n


static func spr_center(c: CanvasItem, name: String, pos: Vector2, s: int = 3, frame: int = 0) -> void:
	var t := tex(name, frame)
	var sz := size_of(t) * float(s)
	c.draw_texture_rect(t, Rect2(floorf((pos.x - sz.x / 2.0) / s) * s, floorf((pos.y - sz.y / 2.0) / s) * s, sz.x, sz.y), false)


static func weapon(c: CanvasItem, name: String, pos: Vector2, ang: float, s: int = 3) -> void:
	var t := tex(name, 0)
	if big != 1.0:
		pos = foot + (pos - foot) * big
	c.draw_set_transform(pos, ang, Vector2(s, s) * 0.5 * big)
	c.draw_texture(t, Vector2(0, -t.get_height() / 2.0))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static var _blot: ImageTexture
static var bare := false            # в ущелье дэва тени лежат на полу отдельно (gorge.gd)
static func shadow(c: CanvasItem, pos: Vector2, rx: float, a: float = 0.4) -> void:
	if bare:
		return
	# мягкая тень из трёх слоёв, запечённых в одну картинку: круги по одному тормозили людные места
	if _blot == null:
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var d := Vector2(x - 63.5, y - 63.5).length() / 64.0 * 1.25
				var clear := 1.0
				for ring: Array in [[1.25, 0.12], [0.95, 0.16], [0.65, 0.22]]:
					clear *= 1.0 - ring[1] * clampf((ring[0] - d) * 51.2 + 0.5, 0.0, 1.0)
				im.set_pixel(x, y, Color(1, 1, 1, 1.0 - clear))
		_blot = ImageTexture.create_from_image(im)
	var r := Vector2(rx, rx * 0.4) * 1.25
	c.draw_texture_rect(_blot, Rect2(pos - r, r * 2.0), false, Color(0.02, 0.01, 0.06, a / 0.4))


# Длинная тень от высоких предметов: свет идёт от факелов на северной стене, тень падает на юг.
static func cast_shadow(c: CanvasItem, pos: Vector2, w: float, length: float, a: float = 0.42) -> void:
	if bare:
		return
	var dark := Color(0.02, 0.01, 0.06, a)
	var clear := Color(0.02, 0.01, 0.06, 0.0)
	c.draw_polygon(PackedVector2Array([pos + Vector2(-w * 0.5, -2), pos + Vector2(w * 0.5, -2), pos + Vector2(w * 0.5 + length * 0.18, length), pos + Vector2(-w * 0.5 + length * 0.18, length)]), PackedColorArray([dark, dark, clear, clear]))


static func vignette(c: CanvasItem, rect: Rect2, strength: float = 0.55) -> void:
	var d := 150.0
	var dark := Color(0.02, 0.01, 0.05, strength)
	var clear := Color(0.02, 0.01, 0.05, 0.0)
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.end.x
	var y1 := rect.end.y
	c.draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y0 + d), Vector2(x0, y0 + d)]), PackedColorArray([dark, dark, clear, clear]))
	c.draw_polygon(PackedVector2Array([Vector2(x0, y1 - d), Vector2(x1, y1 - d), Vector2(x1, y1), Vector2(x0, y1)]), PackedColorArray([clear, clear, dark, dark]))
	c.draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x0 + d, y0), Vector2(x0 + d, y1), Vector2(x0, y1)]), PackedColorArray([dark, clear, clear, dark]))
	c.draw_polygon(PackedVector2Array([Vector2(x1 - d, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x1 - d, y1)]), PackedColorArray([clear, dark, dark, clear]))


# ---------- комната ----------

# tw, th: размер пола в плитках. Картинка (tw+2)*32 на (th+3)*32, на экране масштаб 1,5.
# Позиции факелов остаются в last_torches (в старых точках, 16 на плитку).
static func bake_room(key: String, tw: int, th: int, _seed: int = 1, glow_k: float = 0.34) -> Image:
	var r: Dictionary = load("res://masonry.gd").bake_room(PAL[key], key, tw, th, glow_k, fine("torch"))
	last_torches = r["torches"]
	return r["im"]


static func texture(im: Image) -> ImageTexture:
	return ImageTexture.create_from_image(im)
