extends RefCounted
# Пиксельная рисовка в духе Enter the Gungeon: тёмное подземелье, вид 3/4,
# стены с видимой лицевой стороной, факелы, большеголовые герои, круглые пули.
# Один пиксель арта = SCALE пикселей экрана. Спрайты герои рисуются из строк, остальное кодом.

const K := Color("14101c")
const TILE := 16
const Thief = preload("res://thief.gd")
const Rig := preload("res://rig.gd")

static var _imgs := {}
static var _texs := {}
static var last_torches: Array = []

const PAL := {
	"bazaar": {
		"name": "Базар", "void": Color("120c10"), "floor1": Color("a37351"), "floor2": Color("996949"),
		"grout": Color("74503e"), "hi": Color("d69c69"), "wall1": Color("7a4a2e"), "wall2": Color("6b3f27"),
		"mortar": Color("4a2a18"), "cornice": Color("a06a3a"), "band1": Color("b8392b"), "band2": Color("f0dcb0"),
		"trim": Color("e0b040"), "carpet": Color("8a2f2f"), "carpet2": Color("b8392b"), "gold": Color("e0b040"),
		"glow": Color(1.0, 0.62, 0.25), "niche": true,
	},
	"registan": {
		"name": "Регистан", "void": Color("0b0d1a"), "floor1": Color("46506e"), "floor2": Color("3f4964"),
		"grout": Color("2a3048"), "hi": Color("5c6788"), "wall1": Color("b9a982"), "wall2": Color("a8986f"),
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
		"name": "Обсерватория Улугбека", "void": Color("070914"), "floor1": Color("2f3a70"), "floor2": Color("2a3466"),
		"grout": Color("1c2348"), "hi": Color("4553a0"), "wall1": Color("26306a"), "wall2": Color("202a5c"),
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
		"ic_knives":
			# пояс с ножами
			var i := _img(12, 12)
			_r(i, 0, 6, 12, 3, Color("7a4a2a"))
			_r(i, 5, 6, 2, 3, Color("f2c230"))
			for k in 3:
				_r(i, 1 + k * 4, 0, 1, 6, Color("dfe6ea"))
				_r(i, 1 + k * 4, 9, 1, 3, Color("6b3f22"))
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
	return _img(1, 1)


static func img(name: String, frame: int = 0) -> Image:
	var key := "%s#%d" % [name, frame]
	if not _imgs.has(key):
		_imgs[key] = _make(name, frame)
	return _imgs[key]


static func tex(name: String, frame: int = 0) -> ImageTexture:
	var key := "%s#%d" % [name, frame]
	if not _texs.has(key):
		_texs[key] = ImageTexture.create_from_image(img(name, frame))
	return _texs[key]


# ---------- рисование спрайтов на экране ----------

# Деталь в масштабе экрана, только для нужных кадров. Размер силуэта и точка опоры прежние.
static func costume(name: String,frame: int) -> Image:
	var parts := name.split(":")
	return Thief.new().paint(parts[1],parts[2],parts[3],frame)

static func detailed(name: String,frame: int) -> ImageTexture:
	var key := "fine:%s#%d"%[name,frame]
	if not _texs.has(key):
		var parts := name.split(":")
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
const GRIP_X := {"matchlock": 5.0, "shamshir": 2.0, "dagger": 1.5, "pchak": 2.5, "sword": 2.0, "spear": 11.0, "mace": 2.5, "axe": 3.0, "bow": 5.0, "sling": 1.5, "bl_pchak": 2.5, "bl_sabre": 2.0, "bl_star": 2.5, "shield": 6.0}
static func held(c: CanvasItem, name: String, hand: Vector2, ang: float, skin: Color = Color("e6a16c"), grip := -1.0) -> void:
	var t := tex(name, 0)
	# влево смотрящее оружие переворачиваем, чтобы клинок не оказался вверх ногами
	var side := 3.0 if cos(ang) >= -0.01 else -3.0
	c.draw_set_transform(hand, ang, Vector2(3.0, side))
	c.draw_texture(t, Vector2(-(grip if grip >= 0.0 else float(GRIP_X.get(name, 2.0))), -t.get_height() / 2.0))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	fist(c, hand, skin)


# пальцы поверх рукояти
static func fist(c: CanvasItem, hand: Vector2, skin: Color) -> void:
	c.draw_rect(Rect2(hand.x - 4.0, hand.y - 4.0, 8.0, 8.0), Color("20192c"))
	c.draw_rect(Rect2(hand.x - 3.0, hand.y - 3.0, 6.0, 6.0), skin)
	c.draw_rect(Rect2(hand.x - 3.0, hand.y + 1.0, 6.0, 2.0), skin.darkened(0.28))

static func spr(c: CanvasItem, name: String, pos: Vector2, s: int = 3, frame: int = 0, flip: bool = false, mod: Color = Color.WHITE) -> void:
	# pos: низ по центру спрайта (ноги)
	var fine := s>=3 and name.begins_with("rig:")
	var t := detailed(name,frame) if fine else tex(name,frame)
	var sz := Vector2(t.get_width(), t.get_height()) * (s/3.0 if fine else float(s))
	if name == "a_cat":
		sz = Vector2(t.get_width(), t.get_height()) * (s * 0.5)   # подробный спрайт того же роста
	var x := roundf(pos.x - sz.x / 2.0)
	var y := roundf(pos.y - sz.y)
	if flip:
		# Godot отражает картинку при отрицательной ширине, но левый край оставляет на месте
		c.draw_texture_rect(t, Rect2(x, y, -sz.x, sz.y), false, mod)
	else:
		c.draw_texture_rect(t, Rect2(x, y, sz.x, sz.y), false, mod)


static func spr_center(c: CanvasItem, name: String, pos: Vector2, s: int = 3, frame: int = 0) -> void:
	var t := tex(name, frame)
	var sz := Vector2(t.get_width(), t.get_height()) * float(s)
	c.draw_texture_rect(t, Rect2(floorf((pos.x - sz.x / 2.0) / s) * s, floorf((pos.y - sz.y / 2.0) / s) * s, sz.x, sz.y), false)


static func weapon(c: CanvasItem, name: String, pos: Vector2, ang: float, s: int = 3) -> void:
	var t := tex(name, 0)
	c.draw_set_transform(pos, ang, Vector2(s, s))
	c.draw_texture(t, Vector2(0, -t.get_height() / 2.0))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func shadow(c: CanvasItem, pos: Vector2, rx: float, a: float = 0.4) -> void:
	# мягкая тень из трёх слоёв
	c.draw_set_transform(pos, 0.0, Vector2(1.0, 0.4))
	var k := a / 0.4
	c.draw_circle(Vector2.ZERO, rx * 1.25, Color(0.02, 0.01, 0.06, 0.12 * k))
	c.draw_circle(Vector2.ZERO, rx * 0.95, Color(0.02, 0.01, 0.06, 0.16 * k))
	c.draw_circle(Vector2.ZERO, rx * 0.65, Color(0.02, 0.01, 0.06, 0.22 * k))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Длинная тень от высоких предметов: свет идёт от факелов на северной стене, тень падает на юг.
static func cast_shadow(c: CanvasItem, pos: Vector2, w: float, length: float, a: float = 0.42) -> void:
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


# ---------- комната: пол, стены, ковёр, факелы ----------

static func _floor(im: Image, p: Dictionary, r: Rect2i, seed: int) -> void:
	for y in r.size.y:
		for x in r.size.x:
			var ix := x / TILE
			var iy := y / TILE
			var lx := x % TILE
			var ly := y % TILE
			var base: Color = p["floor1"] if (ix + iy) % 2 == 0 else p["floor2"]
			if _h(ix, iy, seed + 5) > 0.82:
				base = base.darkened(0.07)
			var n := _h(x, y, seed)
			if n < 0.09:
				base = base.darkened(0.14)
			elif n > 0.95:
				base = base.lightened(0.1)
			if lx == TILE - 1 or ly == TILE - 1:
				base = p["grout"]
			elif lx == 0 or ly == 0:
				base = base.lerp(p["hi"], 0.55)
			im.set_pixel(r.position.x + x, r.position.y + y, base)
	# трещины
	for k in maxi(2, r.size.x * r.size.y / 4000):
		var cx := int(_h(k, 1, seed + 9) * r.size.x)
		var cy := int(_h(k, 2, seed + 9) * r.size.y)
		var dir := Vector2i(1, 0) if _h(k, 3, seed) > 0.5 else Vector2i(0, 1)
		for st in 14:
			var gx := r.position.x + cx
			var gy := r.position.y + cy
			if gx > 0 and gy > 0 and gx < im.get_width() and gy < im.get_height():
				im.set_pixel(gx, gy, Color(p["grout"]).darkened(0.2))
			cx += dir.x + (1 if _h(st, k, seed + 4) > 0.7 else 0) * dir.y
			cy += dir.y + (1 if _h(st, k, seed + 6) > 0.7 else 0) * dir.x
			if cx < 0 or cy < 0 or cx >= r.size.x or cy >= r.size.y:
				break


static func _carpet(im: Image, p: Dictionary, r: Rect2i, seed: int) -> void:
	for y in r.size.y:
		for x in r.size.x:
			var col: Color = p["carpet"]
			var edge := mini(mini(x, r.size.x - 1 - x), mini(y, r.size.y - 1 - y))
			if edge == 0:
				col = Color(p["gold"]).darkened(0.25)
			elif edge <= 2:
				col = p["carpet2"]
			elif edge == 3:
				col = p["gold"]
			elif edge == 4:
				col = Color(p["carpet"]).darkened(0.25)
			else:
				if posmod(x + y, 8) == 0 or posmod(x - y, 8) == 0:
					col = p["carpet2"]
				if posmod(x, 8) == 4 and posmod(y, 8) == 4:
					col = p["gold"]
			if _h(x, y, seed + 2) < 0.07:
				col = col.darkened(0.15)
			im.set_pixel(r.position.x + x, r.position.y + y, col)


static func _medallion(im: Image, p: Dictionary, cx: int, cy: int, rad: int) -> void:
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var d := sqrt(float(dx * dx + dy * dy))
			var ang := atan2(float(dy), float(dx))
			var sr := float(rad) * (0.55 + 0.45 * absf(cos(4.0 * ang)))
			if d <= sr:
				var col: Color = p["carpet2"]
				if d > sr - 1.6:
					col = p["gold"]
				elif d < float(rad) * 0.2:
					col = p["gold"]
				elif d < float(rad) * 0.38:
					col = Color(p["carpet"]).darkened(0.2)
				elif d < float(rad) * 0.55:
					col = Color(p["band2"]) if p["band2"] is Color else col
				_p(im, cx + dx, cy + dy, col)
			elif absf(d - float(rad) * 0.98) < 0.8:
				_p(im, cx + dx, cy + dy, Color(p["gold"]).darkened(0.3))


static func _wall_face(im: Image, p: Dictionary, x0: int, y0: int, w: int, seed: int, torch_xs: Array) -> void:
	for x in w:
		for ly in 32:
			var gx := x0 + x
			var col: Color
			if ly == 0:
				col = Color(p["cornice"]).lightened(0.25)
			elif ly <= 3:
				col = Color(p["cornice"]).darkened(0.08 * float(ly - 1))
			elif ly == 4:
				col = p["trim"]
			elif ly <= 10:
				var chk := ((gx / 6) + ((ly - 5) / 3)) % 2
				col = p["band1"] if chk == 0 else p["band2"]
				if ly == 5 or ly == 10:
					col = col.darkened(0.28)
			elif ly == 11:
				col = Color(p["trim"]).darkened(0.3)
			elif ly <= 29:
				var course := (ly - 12) / 6
				var yy := (ly - 12) % 6
				var off := (course % 2) * 8
				var bx := (gx + off) % 16
				var bi := (gx + off) / 16
				col = p["wall1"] if _h(bi, course, seed + x0) > 0.5 else p["wall2"]
				if yy == 0:
					col = col.lightened(0.1)
				if yy == 5 or bx == 0:
					col = p["mortar"]
				elif _h(gx, ly, seed) < 0.08:
					col = col.darkened(0.1)
			elif ly == 30:
				col = p["mortar"]
			else:
				col = Color(p["wall2"]).darkened(0.45)
			im.set_pixel(gx, y0 + ly, col)
	if p["niche"]:
		var cx := x0 + 24
		while cx < x0 + w - 12:
			var is_torch := false
			for tx in torch_xs:
				if absi(tx - cx) < 8:
					is_torch = true
			if not is_torch:
				for dx in range(-7, 8):
					var top := 14 + int(pow(absf(float(dx)) / 7.0, 1.6) * 6.0)
					for ly in range(top, 30):
						var gx := cx + dx
						var col: Color = Color(p["wall2"]).darkened(0.62 - 0.012 * float(ly - 14))
						if absi(dx) == 7 or ly == top:
							col = Color(p["trim"]).darkened(0.25)
						elif ly == top + 1 or absi(dx) == 6:
							col = Color(p["wall2"]).darkened(0.75)
						im.set_pixel(gx, y0 + ly, col)
			cx += 48


static func _side_wall(im: Image, p: Dictionary, x0: int, y0: int, h: int, left: bool, seed: int) -> void:
	for x in TILE:
		for y in h:
			var col: Color = Color(p["wall2"]).darkened(0.35)
			if (y + 4) % 8 == 0:
				col = Color(p["mortar"]).darkened(0.2)
			elif _h(x, y, seed + 11) < 0.1:
				col = col.darkened(0.12)
			var inner := x == (TILE - 1 if left else 0)
			if inner:
				col = Color(p["cornice"]).darkened(0.1)
			elif x == (TILE - 2 if left else 1):
				col = Color(p["wall1"]).darkened(0.2)
			im.set_pixel(x0 + x, y0 + y, col)


static func _bottom_wall(im: Image, p: Dictionary, x0: int, y0: int, w: int, seed: int) -> void:
	for x in w:
		for y in TILE:
			var col: Color = Color(p["wall1"]).lightened(0.12)
			if y == 0:
				col = Color(p["cornice"]).lightened(0.3)
			elif y == 1:
				col = p["cornice"]
			elif (x + (8 if (y / 8) % 2 == 1 else 0)) % 16 == 0 or y == 8 or y == 15:
				col = p["mortar"]
			elif _h(x, y, seed + 21) < 0.09:
				col = col.darkened(0.1)
			im.set_pixel(x0 + x, y0 + y, col)


static func _darken(im: Image, x0: int, y0: int, w: int, h: int, amount: Callable) -> void:
	for y in h:
		for x in w:
			var gx := x0 + x
			var gy := y0 + y
			if gx < 0 or gy < 0 or gx >= im.get_width() or gy >= im.get_height():
				continue
			var a: float = amount.call(x, y)
			if a > 0.0:
				im.set_pixel(gx, gy, im.get_pixel(gx, gy).lerp(Color(0.02, 0.01, 0.05), a))


static func _glow(im: Image, p: Dictionary, cx: int, cy: int, rad: int, k: float) -> void:
	var gc: Color = p["glow"]
	for y in range(cy - rad, cy + rad + 1):
		for x in range(cx - rad, cx + rad + 1):
			if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height():
				continue
			var d := sqrt(float((x - cx) * (x - cx) + (y - cy) * (y - cy) * 2))
			if d < rad:
				var t := 1.0 - d / float(rad)
				im.set_pixel(x, y, im.get_pixel(x, y).lerp(gc, t * t * k))


static func _blob(im: Image, cx: int, cy: int, rx: int, ry: int, col: Color, alpha: float, seed: int) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height():
				continue
			var dx := float(x - cx) / float(rx)
			var dy := float(y - cy) / float(ry)
			var d := dx * dx + dy * dy
			if d <= 1.0 and _h(x, y, seed) > 0.25 * d:
				im.set_pixel(x, y, im.get_pixel(x, y).lerp(col, alpha))


static func _floor_decor(im: Image, p: Dictionary, fr: Rect2i, cr: Rect2i, seed: int) -> void:
	var nx := fr.size.x / TILE
	var ny := fr.size.y / TILE
	var area := fr.size.x * fr.size.y
	# звёздные вставки в плитку
	for ix in nx:
		for iy in ny:
			var cx := fr.position.x + ix * TILE + 8
			var cy := fr.position.y + iy * TILE + 8
			if _h(ix, iy, seed + 31) > 0.9 and not cr.grow(10).has_point(Vector2i(cx, cy)):
				for dy in range(-4, 5):
					for dx in range(-4, 5):
						var m := absi(dx) + absi(dy)
						if m <= 4:
							_p(im, cx + dx, cy + dy, p["band1"] if m >= 3 else (p["band2"] if m >= 1 else p["gold"]))
						elif (absi(dx) <= 0 or absi(dy) <= 0) and m <= 6:
							_p(im, cx + dx, cy + dy, p["band2"])
	# пятна, лужи, мусор
	for k in area / 7000 + 2:
		var bx := fr.position.x + 10 + int(_h(k, 1, seed + 40) * (fr.size.x - 20))
		var by := fr.position.y + 8 + int(_h(k, 2, seed + 40) * (fr.size.y - 16))
		if not cr.has_point(Vector2i(bx, by)):
			_blob(im, bx, by, 6 + int(_h(k, 3, seed) * 8), 3 + int(_h(k, 4, seed) * 4), Color(0.03, 0.02, 0.05), 0.28, seed + k)
	for k in area / 20000 + 1:
		var bx := fr.position.x + 20 + int(_h(k, 5, seed + 41) * (fr.size.x - 40))
		var by := fr.position.y + 12 + int(_h(k, 6, seed + 41) * (fr.size.y - 24))
		if not cr.grow(4).has_point(Vector2i(bx, by)):
			_blob(im, bx, by, 9, 4, Color("3a5a8a"), 0.5, seed + 60 + k)
			_blob(im, bx - 1, by - 1, 5, 2, Color("8ab4e0"), 0.35, seed + 70 + k)
			_p(im, bx - 3, by - 1, Color("d0e8ff"))
			_p(im, bx - 2, by - 1, Color("d0e8ff"))
	for k in area / 1100:
		var rx := fr.position.x + 2 + int(_h(k, 7, seed + 42) * (fr.size.x - 4))
		var ry := fr.position.y + 2 + int(_h(k, 8, seed + 42) * (fr.size.y - 4))
		if cr.has_point(Vector2i(rx, ry)):
			continue
		var base: Color = p["floor1"]
		_p(im, rx, ry + 1, Color(0.03, 0.02, 0.05))
		_p(im, rx + 1, ry + 1, Color(0.03, 0.02, 0.05))
		_p(im, rx, ry, base.lightened(0.22))
		_p(im, rx + 1, ry, base.lightened(0.1))
		if _h(k, 9, seed) > 0.6:
			_p(im, rx + 2, ry + 1, base.darkened(0.2))
	# бахрома ковра и потёртости
	for y in range(cr.position.y + 2, cr.end.y - 2, 2):
		_p(im, cr.position.x - 1, y, p["gold"])
		_p(im, cr.position.x - 2, y, Color(p["carpet2"]).darkened(0.1))
		_p(im, cr.end.x, y, p["gold"])
		_p(im, cr.end.x + 1, y, Color(p["carpet2"]).darkened(0.1))
	for k in cr.size.x * cr.size.y / 500:
		var wx := cr.position.x + 6 + int(_h(k, 11, seed + 50) * (cr.size.x - 12))
		var wy := cr.position.y + 6 + int(_h(k, 12, seed + 50) * (cr.size.y - 12))
		im.set_pixel(wx, wy, im.get_pixel(wx, wy).darkened(0.18))
		if wx + 1 < im.get_width():
			im.set_pixel(wx + 1, wy, im.get_pixel(wx + 1, wy).darkened(0.1))


static func _banner(im: Image, p: Dictionary, cx: int, top: int) -> void:
	for x in range(cx - 7, cx + 8):
		_p(im, x, top, Color(p["gold"]).darkened(0.15))
		_p(im, x, top + 1, p["gold"])
	_p(im, cx - 8, top, p["gold"])
	_p(im, cx + 8, top, p["gold"])
	for y in range(top + 2, top + 26):
		var notch := 0
		if y > top + 20:
			notch = y - (top + 20)
		for x in range(cx - 5, cx + 6):
			if absi(x - cx) < notch and y > top + 20:
				continue
			var edge := absi(x - cx) == 5 or y == top + 2 or y == top + 25 - notch
			var col: Color = p["trim"] if edge else Color(p["band1"]).darkened(0.12)
			if x == cx + 4 and not edge:
				col = col.darkened(0.25)
			_p(im, x, y, col)
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var m := absi(dx) + absi(dy)
			if m <= 3:
				_p(im, cx + dx, top + 11 + dy, p["band2"] if m >= 1 else p["gold"])


static func _wall_decor(im: Image, p: Dictionary, w: int, seed: int, big: bool, banner_xs: Array) -> void:
	for bx in banner_xs:
		_banner(im, p, bx, 4)
	# трещины и потёки
	for k in (7 if big else 2):
		var x := 20 + int(_h(k, 1, seed + 80) * (w - 40))
		var y := 13 + int(_h(k, 2, seed + 80) * 5)
		for st in 11:
			if x > 0 and x < w - 1 and y < 30:
				im.set_pixel(x, y, Color(p["mortar"]).darkened(0.45))
			y += 1
			x += int(_h(st, k, seed + 81) * 3.0) - 1
	for k in (9 if big else 3):
		var x := 12 + int(_h(k, 3, seed + 82) * (w - 24))
		var len := 8 + int(_h(k, 4, seed + 82) * 14)
		for y in range(12, 12 + len):
			if x > 0 and x < w - 1 and y < 30:
				im.set_pixel(x, y, im.get_pixel(x, y).lerp(Color(0.03, 0.02, 0.05), 0.28 * (1.0 - float(y - 12) / float(len))))
	if p.get("vines", false):
		for k in (14 if big else 5):
			var x := 10 + int(_h(k, 5, seed + 83) * (w - 20))
			var len := 6 + int(_h(k, 6, seed + 83) * 16)
			for y in range(4, 4 + len):
				if x < w and y < 30:
					im.set_pixel(x, y, Color("2f6e38"))
					if y % 3 == 0:
						_p(im, x + 1, y, Color("57a85a"))
						_p(im, x - 1, y + 1, Color("3f8a45"))


# tw, th: размер пола в плитках. Размер картинки: (tw+2)*16 на (th+3)*16.
# Пол начинается в точке (16, 32). Позиции факелов остаются в last_torches (пиксели картинки).
# glow_k: сила запечённого света факелов (в игре основной свет даёт шейдер, там ставим меньше).
static func bake_room(key: String, tw: int, th: int, seed: int = 1, glow_k: float = 0.34) -> Image:
	var p: Dictionary = PAL[key]
	var w := (tw + 2) * TILE
	var h := (th + 3) * TILE
	var big := tw >= 10
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(p["void"])
	var floor_r := Rect2i(TILE, 2 * TILE, tw * TILE, th * TILE)
	if key=="lair":
		_wood(im,floor_r,seed)
	else:
		_floor(im, p, floor_r, seed)
	var mx := (4 if big else 2) if key=="lair" else (1 if tw < 10 else 3)
	var carpet_r := Rect2i(TILE + mx * TILE, 2 * TILE + TILE, (tw - 2 * mx) * TILE, (th - 2) * TILE)
	_carpet(im, p, carpet_r, seed)
	var mrad := mini(carpet_r.size.y / 2 - 6, 38)
	if mrad >= 10:
		_medallion(im, p, carpet_r.position.x + carpet_r.size.x / 2, carpet_r.position.y + carpet_r.size.y / 2, mrad)
	_floor_decor(im, p, floor_r, carpet_r, seed)
	var torch_xs := []
	var tx := TILE + 48
	while tx < w - TILE - 24:
		torch_xs.append(tx)
		tx += 96
	if tw < 10:
		torch_xs = [TILE + 40, w - TILE - 40]
	var banner_xs := []
	if big:
		for t in torch_xs:
			if t + 48 < w - TILE - 20:
				banner_xs.append(t + 48)
	_wall_face(im, p, 0, 0, w, seed, torch_xs + banner_xs)
	_wall_decor(im, p, w, seed, big, banner_xs)
	_side_wall(im, p, 0, 2 * TILE, h - 2 * TILE, true, seed)
	_side_wall(im, p, w - TILE, 2 * TILE, h - 2 * TILE, false, seed)
	_bottom_wall(im, p, 0, 2 * TILE + th * TILE, w, seed)
	# тени от стен на пол
	_darken(im, TILE, 2 * TILE, tw * TILE, 12, func(x, y): return 0.62 * pow(1.0 - float(y) / 12.0, 1.4))
	_darken(im, TILE, 2 * TILE, 9, th * TILE, func(x, y): return 0.5 * pow(1.0 - float(x) / 9.0, 1.4))
	_darken(im, w - TILE - 9, 2 * TILE, 9, th * TILE, func(x, y): return 0.5 * pow(float(x) / 9.0, 1.4))
	_darken(im, TILE, 2 * TILE + th * TILE - 5, tw * TILE, 5, func(x, y): return 0.3 * (float(y) / 5.0))
	# затемнение углов
	var corners := [Vector2i(TILE, 2 * TILE), Vector2i(w - TILE - 22, 2 * TILE), Vector2i(TILE, 2 * TILE + th * TILE - 22), Vector2i(w - TILE - 22, 2 * TILE + th * TILE - 22)]
	for k in 4:
		var cx: float = 0.0 if k % 2 == 0 else 22.0
		var cy: float = 0.0 if k < 2 else 22.0
		_darken(im, corners[k].x, corners[k].y, 22, 22, func(x, y): return 0.4 * clampf(1.0 - Vector2(float(x) - cx, float(y) - cy).length() / 22.0, 0.0, 1.0))
	# свет факелов
	last_torches = []
	for t in torch_xs:
		_glow(im, p, t, 22, 52, glow_k)
		last_torches.append(Vector2(t, 12))
	# кронштейны факелов
	var tb := img("torch")
	for t in torch_xs:
		im.blend_rect(tb, Rect2i(0, 0, tb.get_width(), tb.get_height()), Vector2i(t - 2, 12))
	return im


# ---------- Регистан: пештак (портал медресе) ----------

# Портал с аркой, рамкой из майолики и тонкими колоннами-гулдаста по бокам.
# cx: центр по x, top: верх лицевой стены (пиксели картинки), w: ширина.
# Портал выше стены на 28 пикселей (в виде 3/4 он заслоняет то, что за ним). motif: tiger (Шердор), stars (Улугбек), gold (Тилля-Кори).
# gate: в арке будут ворота, дверь не рисуем.
static func _pishtaq(im: Image, p: Dictionary, cx: int, top: int, w: int, motif: String, gate: bool) -> void:
	var x0 := cx - w / 2
	var x1 := x0 + w - 1
	var yt := top - 28
	var yb := top + 30
	var b1: Color = p["band1"]
	var b2: Color = p["band2"]
	var trim: Color = p["trim"]
	var white := Color("f2efe4")
	var dark := Color(p["mortar"]).darkened(0.55)
	var field: Color = b1.darkened(0.18)
	if motif == "gold":
		field = Color("b8860f")
	# колонны-гулдаста
	for side in [x0 - 4, x1 + 1]:
		for y in range(yt - 5, yb + 1):
			for k in 4:
				var col: Color = b2 if ((y + k) / 2) % 2 == 0 else b1
				if k == 0 or k == 3:
					col = col.darkened(0.3)
				if y < yt - 2:
					col = trim if y > yt - 5 else trim.darkened(0.3)
				_p(im, side + k, y, col)
		_p(im, side + 1, yt - 6, trim)
		_p(im, side + 2, yt - 6, trim)
		_p(im, side + 1, yt - 7, trim.lightened(0.3))
	# рамка и поле
	for y in range(yt, yb + 1):
		for x in range(x0, x1 + 1):
			var e := mini(mini(x - x0, x1 - x), y - yt)
			var col: Color
			if e == 0:
				col = dark
			elif e == 1:
				col = trim
			elif e <= 5:
				if y - yt <= 5 and y - yt == e:
					col = white
				elif y - yt <= 5 and x - x0 > 5 and x1 - x > 5:
					# полоса надписи: белое поле, синяя вязь
					col = white
					var q := (x * 7 + (y - yt) * 3) % 9
					if q == 0 or q == 4 or ((y - yt) == 4 and x % 3 != 0) or (x % 11 == 0 and y - yt >= 2):
						col = b1
				else:
					col = b1
					if posmod(x - y, 4) == 0 or posmod(x + y, 4) == 0:
						col = b2
					if posmod(x - y, 8) == 0 and posmod(x + y, 8) == 0:
						col = trim
			elif e == 6:
				col = trim.darkened(0.25)
			else:
				col = field
				if motif == "gold":
					if _h(x, y, 61) > 0.8:
						col = Color("f2c230")
					elif posmod(x + y * 2, 7) == 0:
						col = Color("8a5a08")
				elif posmod(x, 4) == 0 and posmod(y, 4) == 0:
					col = b2.darkened(0.2)
			_p(im, x, y, col)
	# арка
	var hw := (w - 20) / 2
	var ya := yt + 14
	var ys := yt + 32
	for x in range(cx - hw, cx + hw + 1):
		var t := absf(float(x - cx) + 0.5) / float(hw)
		var atop := ya + int(float(ys - ya) * pow(minf(t, 1.0), 1.5))
		for y in range(atop, yb + 1):
			var col: Color = b1.darkened(0.62 - 0.25 * float(y - atop) / float(maxi(1, yb - atop)))
			var inner := y - atop
			if inner == 0:
				col = trim
			elif inner == 1:
				col = b2
			elif inner <= 6 and posmod(x + (inner / 2) * 2, 4) < 2:
				# сталактиты-мукарнасы под сводом
				col = Color(p["cornice"]).darkened(0.15 + 0.08 * float(inner))
			if absi(x - cx) == hw or absi(x - cx) == hw - 1:
				col = trim if absi(x - cx) == hw else b2
			_p(im, x, y, col)
	# дверь в глубине арки
	if not gate:
		for y in range(yb - 13, yb + 1):
			for x in range(cx - 6, cx + 7):
				var col := Color("4a2a16")
				if absi(x - cx) == 6 or y == yb - 13:
					col = trim.darkened(0.2)
				elif x == cx:
					col = Color("2a160a")
				elif (x - cx + 6) % 4 == 2 and (y - yb) % 4 == 0:
					col = trim
				_p(im, x, y, col)
	# узоры в паддугах над аркой
	match motif:
		"tiger":
			_tiger(im, x0 + 8, yt + 9, false)
			_tiger(im, x1 - 23, yt + 9, true)
			_sun(im, cx, yt + 9)
		"stars":
			_star8(im, p, x0 + 15, yt + 14, 5)
			_star8(im, p, x1 - 15, yt + 14, 5)
			_star8(im, p, cx, yt + 9, 3)
		"gold":
			for sx in [x0 + 14, x1 - 14]:
				for k in 6:
					var a := float(k) * TAU / 6.0
					_p(im, sx + int(round(cos(a) * 4.0)), yt + 14 + int(round(sin(a) * 4.0)), Color("fff0a0"))
					_p(im, sx + int(round(cos(a) * 2.0)), yt + 14 + int(round(sin(a) * 2.0)), Color("fff0a0"))
				_p(im, sx, yt + 14, b1)


# тигр (лев) с порталов Шердора: идёт к центру, на спине солнце
static func _tiger(im: Image, x: int, y: int, flip: bool) -> void:
	var rows := [
		"O............OO.",
		".O.......OOOOOOO",
		"..OOOOOOOOOsOkOO",
		"..OsOOsOOsOOOOOw",
		"..OOOOOOOOOOOOw.",
		"..OO.OO...OO.OO.",
		"..ss.ss...ss.ss.",
	]
	var pal := {"O": Color("e8862a"), "s": Color("5a2a10"), "k": Color("14101c"), "w": Color("f4efe6")}
	for ry in rows.size():
		var row: String = rows[ry]
		for rx in row.length():
			var ch := row[rx]
			if pal.has(ch):
				var px := x + (15 - rx if flip else rx)
				_p(im, px, y + ry, pal[ch])


# солнце с лицом
static func _sun(im: Image, cx: int, cy: int) -> void:
	var rows := ["....r....", ".r.....r.", "...GGG...", "..GkGkG..", "r.GGGGG.r", "..GGkGG..", "...GGG...", ".r.....r.", "....r...."]
	var pal := {"r": Color("fff0a0"), "G": Color("f2c230"), "k": Color("9a4a10")}
	for ry in 9:
		for rx in 9:
			var ch: String = rows[ry][rx]
			if pal.has(ch):
				_p(im, cx - 4 + rx, cy - 4 + ry, pal[ch])


# восьмиконечная звезда (гирих Улугбека)
static func _star8(im: Image, p: Dictionary, cx: int, cy: int, r: int) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var a := absi(dx)
			var b := absi(dy)
			if maxi(a, b) <= r - 1 or a + b <= r:
				var col: Color = p["trim"]
				if maxi(a, b) <= 1:
					col = p["band2"]
				elif maxi(a, b) == r - 1 or a + b == r:
					col = Color(p["trim"]).darkened(0.2)
				_p(im, cx + dx, cy + dy, col)


static func texture(im: Image) -> ImageTexture:
	return ImageTexture.create_from_image(im)
static func _wood(im: Image,r: Rect2i,seed: int):
	for y in range(r.position.y,r.end.y):
		var row := y/8
		for x in range(r.position.x,r.end.x):
			var u := x+(row%3)*13
			var b := Color("ba7849").darkened(_h(u/40,row,seed)*0.24)
			var knot := absi(u%40-16)+absi(y%8-4)*3
			if u%40==0 or y%8==7: b = Color("603834")
			elif y%8==0: b = b.lightened(0.18)
			elif knot in [1,4,8] or _h(u/8,y,seed)<0.19: b = b.darkened(0.1)
			elif u%40 in [2,38] and y%8 in [2,5]: b = Color("704437")
			im.set_pixel(x,y,b)
