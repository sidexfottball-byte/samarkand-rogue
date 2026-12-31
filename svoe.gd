extends RefCounted
# Своё оружие (31.12, пункт 14): клинок, рукоять, навершие, узор и цвет выбирает игрок у наковальни (svoe_page.gd), потом куёт в такт (kovka.gd).
# Собирают из меди и железа: нож, саблю, копьё, булаву и топор. Вид записан шестью знаками и едет вместе с вещью: src = "craft:2~120304"
# (клинок, рукоять, навершие, узор, цвет клинка, цвет рукояти). Так его помнят сумка, сундук, прилавок и земля, и так его видит друг.
# Рисунок собирается здесь по точкам в тех же размерах, что у обычных вещей. Удар меняют клинок, рукоять и навершие, узор и цвет только красят.
# У каждой части есть цена: выиграл в одном, уступил в другом. Удар не выше следующего материала (made.gd).
# Своё не ломается: стёрлось до нуля — затупилось и бьёт вполовину, пока не наточишь. Проверка: tools/svoe_test.gd
const F := preload("res://fine.gd")
const Card := preload("res://svoe_card.gd")      # рисунок и имя от самого игрока
const KIND := {"dagger": "dagger", "sword": "sabre", "spear": "spear", "mace": "mace", "axe": "axe"}      # картинка -> вид
const METALS := ["copper", ""]
const ZERO := "000000"
const DIGITS := "0123456789abcdefghijklmnopqrstuvwxyz"
const ROWS := ["blade", "grip", "end", "sign", "dye", "wrap"]
# что меняет часть: reach, arc, cd — множители, atk — доля удара, stun — секунды, noise — множитель. need — сверх рецепта, X — сам металл
const PARTS := {
	"blade": [
		{},
		{"reach": 1.10, "arc": 0.78, "tip": "достаёт дальше, но взмах уже"},
		{"atk": 0.06, "cd": 1.05, "need": {"X": 1}, "tip": "бьёт сильнее, но медленнее"},
		{"arc": 1.18, "cd": 0.97, "atk": -0.09, "tip": "задевает шире, но слабее"}],
	"grip": [
		{"name": "Деревянная"},
		{"name": "Короткая", "cd": 0.92, "reach": 0.94, "tip": "рука быстрее, но ближе"},
		{"name": "Длинная", "reach": 1.06, "cd": 1.06, "need": {"wood": 1}, "tip": "достаёт дальше, но медленнее"},
		{"name": "Обмотанная", "noise": 0.65, "arc": 0.95, "tip": "удар тише, взмах чуть уже"}],
	"end": [
		{"name": "Простое"},
		{"name": "Шар", "stun": 0.15, "cd": 1.04, "need": {"stone": 1}, "tip": "оглушает дольше, но тяжелее"},
		{"name": "Кольцо", "cd": 0.96, "noise": 1.25, "tip": "удар быстрее, но звенит"},
		{"name": "Кисть", "arc": 1.07, "reach": 0.97, "tip": "взмах шире, но ближе"}],
	"sign": [
		{"name": "Гладкий"},
		{"name": "Насечка", "need": {"copper": 1}, "tip": "только вид"},
		{"name": "Бирюза", "need": {"stone": 1}, "tip": "только вид"},
		{"name": "Дол", "tip": "только вид"}],
}
const BLADES := {
	"sabre": ["Кривой", "Прямой", "Широкий", "Волнистый"],
	"dagger": ["Прямой", "Узкий", "Широкий", "Волнистый"],
	"spear": ["Лист", "Игла", "Широкий", "Крылатый"],
	"mace": ["Шар", "Гранёная", "Перья", "Шипы"],
	"axe": ["Полумесяц", "Узкий", "Широкий", "Двойной"],
}
const CALL := {      # слово к имени вещи: «Широкая медная сабля»
	"sabre": ["Кривая", "Прямая", "Широкая", "Волнистая"], "dagger": ["Прямой", "Узкий", "Широкий", "Волнистый"], "spear": ["Листовое", "Узкое", "Широкое", "Крылатое"],
	"mace": ["Круглая", "Гранёная", "Пернатая", "Шипастая"], "axe": ["Лунный", "Узкий", "Широкий", "Двойной"]}
const TYPES := {"sabre": "Сабля", "dagger": "Нож", "spear": "Копьё", "mace": "Булава", "axe": "Топор"}
const PLAIN := {"sabre": "железная сабля", "dagger": "железный нож", "spear": "железное копьё", "mace": "железная булава", "axe": "железный топор"}
const DYES := ["", "c23a34", "e0702c", "f0b830", "7fb23a", "2f8a4e", "2f9a92", "3aa0d8", "3458b8", "6a45a8", "b0468e", "f0e6d4", "8a5a34", "3a3440"]      # 0 — цвет самого металла или дерева
const DYE_NAMES := ["Без краски", "Красный", "Рыжий", "Жёлтый", "Травяной", "Зелёный", "Бирюзовый", "Небесный", "Синий", "Лиловый", "Розовый", "Белый", "Бурый", "Чёрный"]
const RAMP := {"copper": ["6a2418", "a8482a", "d8743a", "f4a868", "ffe6bc"], "": ["3c4460", "6f7d98", "a4b4c8", "d2dee8", "f8fcff"]}
const GOLD := ["7a4420", "c07c30", "efbe55", "ffe6a0"]
const WOOD := ["3c2026", "6a3b30", "8a5638", "b07a4c"]
const INK := Color("2a1d38")

static var _defs := {}
static var _names := {}


# ---------- запись ----------

static func fits(g, id: String) -> bool:
	return g.WEAPONS.has(id) and g.Tiers.mat(id) in METALS and g.Tiers.base(id) in BLADES and (g.Tiers.mat(id) != "" or g.Tiers.IRON.has(id))


# чужое письмо или испорченное сохранение вида не ломают: лишнее становится нулём
static func clean(code: String) -> String:
	if code.length() != ZERO.length():
		return ""
	var out := ""
	for i in ROWS.size():
		var n := DIGITS.find(code[i])
		out += code[i] if n >= 0 and n < size(ROWS[i]) else "0"
	return out


static func size(row: String) -> int:
	return DYES.size() if row in ["dye", "wrap"] else PARTS[row].size()


static func at(code: String, row: String) -> int:
	return maxi(0, DIGITS.find(code[ROWS.find(row)]))


static func put(code: String, row: String, n: int) -> String:
	code[ROWS.find(row)] = DIGITS[posmod(n, size(row))]
	return code


# вид вещи; "" — обычная
static func of(it) -> String:
	var src := String(it.get("src", "")) if it is Dictionary else ""
	return clean(src.get_slice("~", 1)) if src.begins_with("craft:") and "~" in src else ""


static func mine(g, it) -> bool:
	return it is Dictionary and of(it) != "" and fits(g, String(it.get("id", "")))


# карточка вещи: рисунок и имя (svoe_card.gd). "" — без них
static func card(it) -> String:
	var key := String(it.get("src", "")).get_slice("~", 2) if of(it) != "" else ""
	return key if Card.is_key(key) else ""


static func src(fine: int, code: String, key := "") -> String:
	return "craft:%d%s" % [fine, "" if code == "" else "~" + code + ("" if key == "" else "~" + key)]


# чем красить картинку: "copper~120304", с рисунком "copper~120304~0a1b2c3d4e". Для обычной вещи — просто материал, как раньше
static func mat(g, id: String, it) -> String:
	var m: String = g.Tiers.mat(id)
	if not mine(g, it):
		return m
	var key := card(it)
	return (m if m != "" else "iron") + "~" + of(it) + ("~" + key if Card.painted(key, String(g.WEAPONS[id]["spr"]).get_slice("@", 0)) else "")


# ---------- удар ----------

static func parts(code: String) -> Array:
	return ["blade", "grip", "end"].map(func(r): return PARTS[r][at(code, r)])


static func mul(code: String, key: String) -> float:
	var k := 1.0
	for p in parts(code):
		k *= float(p.get(key, 1.0))
	return k


static func sum(code: String, key: String) -> float:
	var k := 0.0
	for p in parts(code):
		k += float(p.get(key, 0.0))
	return k


# описание оружия с поправками частей. Имя прежнее: по нему ищут след удара (smear.gd)
static func def(g, id: String, code: String) -> Dictionary:
	var key := id + code
	if not _defs.has(key):
		var w: Dictionary = g.WEAPONS[id].duplicate()
		w["range"] = float(w["range"]) * mul(code, "reach")
		w["arc"] = float(w["arc"]) * mul(code, "arc")
		w["cd"] = float(w["cd"]) * mul(code, "cd")
		w["dur"] = float(w["dur"]) * mul(code, "cd")
		w["noise"] = float(w["noise"]) * mul(code, "noise")
		w["stun"] = float(w.get("stun", 0.16)) + sum(code, "stun") if w.has("stun") or sum(code, "stun") > 0.0 else 0.0
		if w["stun"] <= 0.0:
			w.erase("stun")
		w["own"] = code
		_defs[key] = w
	return _defs[key]


# в десятых удара, как ATK в mettle.gd
static func atk(g, id: String, code: String) -> int:
	return roundi(int(g.Mettle.ATK.get(id, 10)) * sum(code, "atk"))


# сверх рецепта: материал -> сколько
static func need(g, id: String, code: String) -> Dictionary:
	var out := {}
	for r in PARTS:
		var more: Dictionary = PARTS[r][at(code, r)].get("need", {})
		for m in more:
			var what: String = m if m != "X" else ("copper" if g.Tiers.mat(id) == "copper" else "iron")
			out[what] = int(out.get(what, 0)) + int(more[m])
	return out


# попал: сборка стёрлась на один удар, но не ломается
static func wear(g, it: Dictionary) -> void:
	var n := int(it["dur"])
	if n <= 0:
		return
	it["dur"] = n - 1
	if n == 1:
		g._sfx("scrape", null, 0.0)
		g._float("Затупилось!", g.hero.pos + Vector2(-50, -118), Color("ff9a7a"))
		g._say("%s: оружие затупилось и бьёт вполовину. Наточи в своём горне или у кузнеца." % name_of(g, it["id"], it), 6.0)
	elif n - 1 == int(int(it.get("max", n)) * 0.2):
		g._say("%s скоро затупится: осталось %d. Наточи в своём горне или у кузнеца." % [name_of(g, it["id"], it), n - 1], 5.0)


static func title(g, id: String, code: String) -> String:
	var kind: String = g.Tiers.base(id)
	return "%s %s" % [CALL[kind][at(code, "blade")], PLAIN[kind] if g.Tiers.mat(id) == "" else String(g.WEAPONS[id]["name"]).to_lower()]


# имя любой вещи из сумки
static func name_of(g, id: String, it) -> String:
	if not mine(g, it):
		return String(g.WEAPONS[id]["name"])
	var own := Card.called(card(it))
	return own if own != "" else title(g, id, of(it))


# то же посреди фразы: имя от игрока с большой буквы, обычное с маленькой
static func low(g, id: String, it) -> String:
	return name_of(g, id, it) if mine(g, it) and Card.called(card(it)) != "" else name_of(g, id, it).to_lower()


# ---------- рисунок ----------

static func _ramp(list: Array) -> Array:
	return list.map(func(q): return Color(q))


# краска: от тени к блику вокруг выбранного цвета
static func _dye(n: int, plain: Array) -> Array:
	if n <= 0:
		return plain
	var c := Color(DYES[n])
	return [c.lerp(Color("1c1238"), 0.62), c.lerp(Color("2a1840"), 0.3), c, c.lerp(Color("fff2cc"), 0.34), c.lerp(Color("fffdf0"), 0.72)]


# краски маха (smear.gd): тело и тень в цвет клинка, древко в цвет рукояти
static func ink(q: Array, code: String, key := "") -> Array:
	if key != "" and Card.has(key) and Card.book[key]["d"] != "":
		var tint := Card.tone(key)
		q = q.duplicate()
		q[1] = tint.to_html(false)
		q[2] = tint.lerp(Color("1c1238"), 0.55).to_html(false)
		return q
	if code == "" or at(code, "dye") + at(code, "wrap") == 0:
		return q
	q = q.duplicate()
	if at(code, "dye") > 0:
		var c := Color(DYES[at(code, "dye")])
		q[1] = c.lerp(Color("fff2cc"), 0.12).to_html(false)
		q[2] = c.lerp(Color("1c1238"), 0.55).to_html(false)
	if at(code, "wrap") > 0:
		q[3] = DYES[at(code, "wrap")]
	return q


# base — картинка обычной вещи, m — "copper~120304"
static func art(base: String, m: String) -> Image:
	var im := _bare(base, m)
	return _ink(im) if im != null else null


static func _bare(base: String, m: String) -> Image:
	var kind: String = KIND.get(base, "")
	var code := clean(m.get_slice("~", 1))
	if kind == "" or code == "":
		return null
	if Card.painted(m.get_slice("~", 2) if m.count("~") > 1 else "", base):      # нарисовал сам
		return Card.image(m.get_slice("~", 2))
	var metal := _ramp(RAMP["copper" if m.begins_with("copper") else ""])
	var blade := _dye(at(code, "dye"), metal)
	var wrap := _dye(at(code, "wrap"), _ramp(WOOD))
	var im: Image
	match kind:
		"sabre", "dagger": im = _sword(kind == "dagger", code, metal, blade, wrap)
		"spear": im = _spear(code, metal, blade, wrap)
		"mace": im = _mace(code, metal, blade, wrap)
		"axe": im = _axe(code, metal, blade, wrap)
	return im


# в руке: поворот по точкам, без размытия, обводка поверх. Рука держит середину картинки. Вернёт, где остриё
const TURNS := 33
const SIZE := 0.76            # в руке меньше, чем в сумке, как у всех (Pix.ARM)
static var _raw := {}
static var _turned := {}

static func turned(c: CanvasItem, base: String, m: String, at: Vector2, ang: float) -> float:
	var id := base + m
	if not _raw.has(id):
		_raw[id] = _bare(base, m)
	return turned_im(c, _raw[id], id, base, at, ang)


static var oil := ""      # смазка на клинке, который сейчас рисуют (pix.gd piece)


static func turned_im(c: CanvasItem, im: Image, id: String, base: String, at: Vector2, ang: float) -> float:
	if im == null:
		return 20.0
	var far := (im.get_width() - hold(base) - 4.0) * SIZE
	var left := cos(ang) < -0.01
	var a := wrapf(PI - ang if left else ang, -PI, PI)
	var k := clampi(roundi((a / PI + 0.5) * (TURNS - 1)), 0, TURNS - 1)
	var key := "%s:%d%s" % [id, k, oil]
	if not _turned.has(key):
		if _turned.size() > 400:
			_turned.clear()
		var a_ := (float(k) / (TURNS - 1) - 0.5) * PI
		var made_ := _turn(im, hold(base), a_)
		_turned[key] = ImageTexture.create_from_image(made_ if oil == "" else load("res://oils_art.gd").dab(made_, a_, base, oil))
	var t: Texture2D = _turned[key]
	var side := t.get_width() * 1.5
	c.draw_texture_rect(t, Rect2(roundf(at.x - side * 0.5), roundf(at.y - side * 0.5), -side if left else side, side), false)
	return far * 1.5


static func _turn(im: Image, grip: float, a: float) -> Image:
	var w := im.get_width()
	var h := im.get_height()
	var o := Vector2(grip + 0.5, _axis(h) + 0.5)
	var reach := 0.0
	for p: Vector2 in [Vector2.ZERO, Vector2(w, 0), Vector2(0, h), Vector2(w, h)]:
		reach = maxf(reach, p.distance_to(o))
	var half := ceili(reach * SIZE) + 1
	var out := F.blank(half * 2, half * 2)
	var spots := []
	var back := Transform2D(-a, Vector2.ZERO)
	for y in half * 2:
		for x in half * 2:
			var v := back * Vector2(x + 0.5 - half, y + 0.5 - half) / SIZE + o
			if v.x < -1.0 or v.y < -1.0 or v.x > w + 1.0 or v.y > h + 1.0:
				continue
			var n := 0
			var c := Color(0, 0, 0, 0)
			for d: Vector2 in [Vector2.ZERO, Vector2(-0.33, -0.33), Vector2(0.33, -0.33), Vector2(-0.33, 0.33), Vector2(0.33, 0.33)]:
				var q := Vector2i((v + d).floor())
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
					var p := im.get_pixelv(q)
					if p.a > 0.5:
						n += 1
						if c.a == 0.0:
							c = p
			if n >= 3:
				out.set_pixel(x, y, c)
				spots.append(Vector2i(x, y))
	for p: Vector2i in spots:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := p + d
			if q.x >= 0 and q.y >= 0 and q.x < half * 2 and q.y < half * 2 and out.get_pixelv(q).a < 0.5:
				out.set_pixelv(q, INK)
	return out


# где по высоте идёт рукоять
static func _axis(h: int) -> float:
	return {30: 18.0, 26: 13.0, 28: 14.0, 34: 13.0}[h]


# тёмная обводка по краю
static func _ink(im: Image) -> Image:
	var out: Image = im.duplicate()
	for y in im.get_height():
		for x in im.get_width():
			if im.get_pixel(x, y).a > 0.5:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p := Vector2i(x, y) + d
				if p.x >= 0 and p.y >= 0 and p.x < im.get_width() and p.y < im.get_height() and im.get_pixelv(p).a > 0.5:
					out.set_pixel(x, y, INK)
					break
	return out


# где рука держит: точки картинки от левого края (pix.gd, held)
static func hold(base: String) -> float:
	return {"dagger": 11.0, "sword": 12.0, "spear": 25.0, "mace": 13.0, "axe": 14.0}[base]


# столбик клинка: сверху свет, снизу лезвие голым металлом
static func _slice(im: Image, x: int, top: float, bottom: float, body: Array, metal: Array, edge := true) -> void:
	var y0 := roundi(top)
	var y1 := maxi(y0, roundi(bottom))
	for y in range(y0, y1 + 1):
		var t := float(y - y0) / maxf(1.0, y1 - y0)
		var c: Color = body[3] if t < 0.3 else (body[2] if t < 0.72 else body[1])
		if y1 - y0 >= 3 and edge and y == y1:
			c = metal[3]
		elif y1 - y0 >= 3 and edge and y == y1 - 1:
			c = metal[1]
		F.px(im, x, y, c)
	if x % 7 < 3 and y1 - y0 >= 3:
		F.px(im, x, y0 + 1, body[4])


static func _grip(im: Image, x0: int, x1: int, mid: int, half: int, kind: int, wrap: Array) -> void:
	for x in range(x0, x1 + 1):
		for y in range(mid - half, mid + half + 1):
			var t := float(y - mid + half) / (half * 2.0)
			var c: Color = wrap[3] if t < 0.25 else (wrap[2] if t < 0.7 else wrap[1])
			if kind == 3:      # кожаная обмотка наискось
				c = wrap[0] if posmod(x + y, 4) == 0 else c
			F.px(im, x, y, c)
	if kind != 3 and x1 - x0 >= 8:      # заклёпки
		for x in [x0 + 3, x1 - 3]:
			F.px(im, x, mid, Color(GOLD[3]))
			F.px(im, x, mid + 1, wrap[0])


static func _pommel(im: Image, x: int, mid: int, kind: int, wrap: Array) -> void:
	var gold := _ramp(GOLD)
	match kind:
		0:
			F.box(im, x - 2, mid - 2, 3, 5, gold[1])
			F.box(im, x - 2, mid - 2, 3, 2, gold[2])
		1:
			F.ell(im, x - 3, mid, 3.4, 3.4, gold[1])
			F.ell(im, x - 3.4, mid - 0.6, 2.4, 2.4, gold[2])
			F.box(im, x - 5, mid - 2, 2, 1, gold[3])
		2:
			F.ell(im, x - 3, mid, 3.4, 3.4, gold[2])
			F.box(im, x - 4, mid - 1, 3, 3, Color(0, 0, 0, 0))
			F.box(im, x - 5, mid - 2, 2, 1, gold[3])
			F.box(im, x - 5, mid + 3, 5, 1, gold[1])
		3:
			F.box(im, x - 2, mid - 2, 3, 5, gold[2])
			var tint: Color = wrap[2] if wrap[2] != Color(WOOD[2]) else Color("c23a34")
			for k in 4:      # нити свисают
				F.line(im, Vector2(x - 2, mid + 1), Vector2(x - 6 + k, mid + 6 + k % 2), 1, tint if k % 2 else tint.darkened(0.25))
			F.box(im, x - 4, mid + 2, 3, 1, gold[3])


# узор по клинку: path — середина клинка по столбцам
static func _sign(im: Image, kind: int, xs: Array, path: Callable, body: Array) -> void:
	match kind:
		1:
			for i in xs.size():
				var x: int = xs[i]
				var y := roundi(path.call(x))
				if i % 6 in [1, 2]: F.px(im, x, y, Color(GOLD[2]))
				if i % 6 == 3: F.px(im, x, y - 1, Color(GOLD[3]))
				if i % 6 == 0: F.px(im, x, y + 1, Color(GOLD[2]))
		2:
			for k: float in [0.22, 0.5, 0.76]:
				var x: int = xs[int(k * (xs.size() - 1))]
				var y := roundi(path.call(x))
				F.box(im, x - 1, y - 1, 3, 3, Color(GOLD[1]))
				F.box(im, x - 1, y - 1, 2, 2, Color("3fc0b4"))
				F.px(im, x - 1, y - 1, Color("c8fff4"))
		3:
			for x in xs.slice(1, int(xs.size() * 0.72)):
				var y := roundi(path.call(x))
				F.px(im, x, y, body[0])
				F.px(im, x, y + 1, body[3])


static func _sword(small: bool, code: String, metal: Array, body: Array, wrap: Array) -> Image:
	var grip := at(code, "grip")
	var shape := at(code, "blade")
	var x0 := 8                                            # здесь кончается навершие
	var gx: int = x0 + (6 if small else 8) + [0, -2, 5, 0][grip]      # гарда
	var long: int = (15 if small else 33) + ([0, 4, 0, 0] if small else [0, 4, 0, 0])[shape]
	var W := gx + long + 6
	var im := F.blank(W, 30)
	var mid := 18
	_grip(im, x0, gx - 1, mid, 2, grip, wrap)
	_pommel(im, x0, mid, at(code, "end"), wrap)
	var full: float = 2.2 if small else 3.0
	var path := func(x: float) -> float:
		var u: float = clampf((x - gx) / long, 0.0, 1.0)
		if small:
			return mid + (sin(u * TAU * 1.5) * 1.2 if shape == 3 else 0.0)
		return mid - [9.0 * u * u, 0.0, 7.0 * pow(u, 1.6), 0.0][shape] + (sin(u * TAU * 2.0) * 1.7 if shape == 3 else 0.0)
	var half := func(u: float) -> float:
		match shape:
			1: return full * 0.72 * minf(1.0, (1.0 - u) * 7.0)
			2: return full * (1.02 + 0.42 * smoothstep(0.35, 0.8, u)) * minf(1.0, pow((1.0 - u) * 4.2, 0.75))
			3: return full * 0.95 * minf(1.0, (1.0 - u) * 4.0)
		return full * minf(1.0, pow((1.0 - u) * 2.6, 0.7))
	var xs := []
	for x in range(gx + 2, gx + long + 1):
		var u := float(x - gx) / long
		var hh: float = half.call(u)
		var y: float = path.call(x)
		var up: float = hh * (0.55 if shape in [0, 2] and u > 0.7 else 1.0)      # к острию спинка сходит на лезвие
		_slice(im, x, y - up, y + hh, body, metal)
		if hh >= 1.8: xs.append(x)
	_sign(im, at(code, "sign"), xs, path, body)
	# гарда
	var gold := _ramp(GOLD)
	var tall := 4 if small else 6
	F.box(im, gx, mid - tall, 2, tall * 2 + 1, gold[2])
	F.box(im, gx + 1, mid - tall + 1, 1, tall * 2, gold[1])
	F.box(im, gx - 1, mid - 2, 4, 5, gold[1])
	F.box(im, gx - 1, mid - 2, 4, 2, gold[2])
	F.px(im, gx, mid - tall, gold[3])
	F.box(im, gx, mid - 1, 2, 2, Color("3fc0b4") if at(code, "sign") == 2 else gold[3])
	return im


static func _shaft(im: Image, x0: int, x1: int, mid: int, half: int, code: String, wrap: Array) -> void:
	var wood := _ramp(WOOD)
	for x in range(x0, x1 + 1):
		for y in range(mid - half, mid + half + 1):
			F.px(im, x, y, wood[3] if y == mid - half else (wood[1] if y == mid + half else wood[2]))
	var a := x0 + 3
	var b: int = mini(x1 - 3, a + [9, 7, 12, 13][at(code, "grip")])
	_grip(im, a, b, mid, half, 3 if at(code, "grip") == 3 else 2, wrap)
	for x in [a - 1, b + 1]:
		F.box(im, x, mid - half, 1, half * 2 + 1, Color(GOLD[2]))
	_pommel(im, x0, mid, at(code, "end"), wrap)


static func _spear(code: String, metal: Array, body: Array, wrap: Array) -> Image:
	var shape := at(code, "blade")
	var x0 := 8
	var hx: int = x0 + 42 + [0, -5, 7, 0][at(code, "grip")]
	var long: int = [16, 21, 17, 15][shape]
	var im := F.blank(hx + long + 5, 26)
	var mid := 13
	_shaft(im, x0, hx, mid, 1, code, wrap)
	var path := func(_x): return float(mid)
	var xs := []
	for x in range(hx, hx + long + 1):
		var u := float(x - hx) / long
		var hh: float = [3.6 * sin(PI * pow(u, 0.62)), 2.0 * minf(1.0, (1.0 - u) * 2.2), 5.4 * sin(PI * pow(u, 0.5)), 2.6 * minf(1.0, (1.0 - u) * 3.0)][shape]
		_slice(im, x, mid - hh, mid + hh, body, metal)
		F.px(im, x, mid, body[1])
		if hh >= 1.8: xs.append(x)
	if shape == 3:      # крылья загнуты назад
		for k in 5:
			for s in [-1, 1]:
				F.box(im, hx + 3 - k / 2, mid + s * (3 + k), 3, 1, body[3] if s < 0 else body[1])
	_sign(im, at(code, "sign"), xs, path, body)
	F.box(im, hx - 3, mid - 2, 4, 5, Color(GOLD[1]))
	F.box(im, hx - 3, mid - 2, 4, 2, Color(GOLD[2]))
	var tint: Color = wrap[2] if at(code, "wrap") > 0 else Color("c23a34")
	F.line(im, Vector2(hx - 5, mid + 2), Vector2(hx - 8, mid + 7), 2, tint)      # лента под наконечником
	F.box(im, hx - 6, mid - 1, 2, 3, tint)
	return im


static func _mace(code: String, metal: Array, body: Array, wrap: Array) -> Image:
	var shape := at(code, "blade")
	var x0 := 8
	var hx: int = x0 + 21 + [0, -3, 6, 0][at(code, "grip")]
	var im := F.blank(hx + 20, 28)
	var mid := 14
	_shaft(im, x0, hx, mid, 1, code, wrap)
	var o := Vector2(hx + 7, mid)
	match shape:
		0:
			F.ell(im, o.x, o.y, 6.0, 6.0, body[1])
			F.ell(im, o.x - 0.6, o.y - 0.8, 5.0, 4.8, body[2])
			F.ell(im, o.x - 1.6, o.y - 2.2, 2.6, 2.2, body[3])
			F.box(im, int(o.x) - 3, int(o.y) - 4, 2, 1, body[4])
		1:
			for x in range(-7, 8):      # гранёный камень
				var r := 7 - maxi(0, absi(x) - 2)
				for y in range(-r, r + 1):
					F.px(im, int(o.x) + x, int(o.y) + y, body[3] if y < -x * 0.4 - 2 else (body[2] if y < 2 else body[1]))
			F.line(im, o + Vector2(-6, 0), o + Vector2(6, 0), 1, body[4])
		2:
			for y in [-6, -3, 0, 3, 6]:      # перья
				var w: int = 6 - absi(y) / 3
				F.box(im, int(o.x) - w, int(o.y) + y - 1, w * 2, 2, body[3] if y < 0 else (body[2] if y < 3 else body[1]))
				F.px(im, int(o.x) + w, int(o.y) + y - 1, metal[4])
			F.box(im, int(o.x) - 6, int(o.y) - 1, 13, 1, body[4])
			F.box(im, int(o.x) - 1, int(o.y) - 7, 2, 15, body[1])
		3:
			for k in 8:
				var v := Vector2.from_angle(k * TAU / 8.0)
				F.line(im, o + v * 4.0, o + v * 8.4, 2 if k % 2 == 0 else 1, metal[3] if v.y < 0.3 else metal[1])
			F.ell(im, o.x, o.y, 5.0, 5.0, body[1])
			F.ell(im, o.x - 0.6, o.y - 0.8, 4.0, 3.8, body[2])
			F.box(im, int(o.x) - 3, int(o.y) - 3, 3, 2, body[3])
	_sign(im, at(code, "sign"), range(int(o.x) - 5, int(o.x) + 6), func(_x): return o.y + 1.0, body)
	F.box(im, hx - 1, mid - 2, 3, 5, Color(GOLD[1]))
	F.box(im, hx - 1, mid - 2, 3, 2, Color(GOLD[2]))
	return im


static func _axe(code: String, metal: Array, body: Array, wrap: Array) -> Image:
	var shape := at(code, "blade")
	var x0 := 8
	var hx: int = x0 + 25 + [0, -3, 6, 0][at(code, "grip")]
	var im := F.blank(hx + 16, 34)
	var mid := 13
	_shaft(im, x0, hx + 3, mid, 1, code, wrap)
	# лезвие смотрит вниз от древка, как у топора в руке; у двойного второе такое же сверху
	var span: Array = [[7.0, 9.0], [4.0, 12.0], [9.5, 11.0], [6.5, 9.0]][shape]      # полширины у кромки, длина
	for side in ([1, -1] if shape == 3 else [1]):
		var deep := int(span[1])
		for k in deep + 1:
			var u := float(k) / deep
			var hh := lerpf(2.4, span[0], pow(u, 1.5))
			var dip := 1.6 * u      # кромка выгнута: по краям короче
			for x in range(roundi(-hh), roundi(hh) + 1):
				var bow := pow(absf(x) / maxf(1.0, span[0]), 2.0) * dip * 2.0
				if k > deep - bow: continue
				var rim: bool = k > deep - bow - 2.0
				var c: Color = metal[4] if rim and k > deep - bow - 1.0 else (metal[2] if rim else (body[3] if x < -hh * 0.35 else (body[2] if x < hh * 0.45 else body[1])))
				F.px(im, hx - 1 + x, mid + side * (1 + k), c)
	if shape != 3:      # обух
		F.box(im, hx - 3, mid - 4, 5, 3, body[2])
		F.box(im, hx - 3, mid - 4, 5, 1, body[3])
	var low := mid + 6
	match at(code, "sign"):
		1:
			for x in range(-3, 4):
				F.px(im, hx - 1 + x, low - absi(x) % 2, Color(GOLD[2]))
		2:
			F.box(im, hx - 2, low - 1, 3, 3, Color(GOLD[1]))
			F.box(im, hx - 2, low - 1, 2, 2, Color("3fc0b4"))
			F.px(im, hx - 2, low - 1, Color("c8fff4"))
		3:
			F.box(im, hx - 2, mid + 3, 1, 5, body[0])
			F.box(im, hx, mid + 3, 1, 5, body[0])
	F.box(im, hx - 4, mid - 1, 1, 3, Color(GOLD[2]))
	F.box(im, hx + 2, mid - 1, 1, 3, Color(GOLD[2]))
	return im
