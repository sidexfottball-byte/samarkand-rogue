extends RefCounted
# Карточка своего оружия (31.12): рисунок, что игрок сделал сам, и имя. Вещь носит только отпечаток карточки: src = "craft:2~120304~0a1b2c3d4e",
# а сами карточки лежат здесь, в книге, и в сохранении (made.gd). У друга по сети карточку просят один раз (net_card.gd).
# Рисунок — точки по листу своего вида: краски списком (до 52) и строка, где буква — краска, точка — пусто, число перед знаком — сколько подряд.
# Всё, что пришло из файла или из сети, проверяет good(): кривую карточку не берём, вещь остаётся с видом из частей.
# На удар рисунок и имя не влияют: их считают от частей (svoe.gd).
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
const BOX := {"dagger": Vector2i(44, 30), "sword": Vector2i(64, 30), "spear": Vector2i(83, 26), "mace": Vector2i(55, 28), "axe": Vector2i(55, 34)}      # лист: самая длинная вещь вида
const NAME := 16              # букв в имени
const LEAST := 40             # точек, чтобы вещь было видно
const NEAR := 4.0             # рисунок обязан касаться ладони
const MANY := 400             # карточек в книге

static var book := {}         # отпечаток -> {n имя, k картинка вида, p краски, d точки}
static var lost := {}         # чего у нас нет: отпечаток -> когда просили (net_card.gd)
static var _pics := {}
static var _tones := {}


# ---------- имя ----------

static func letter(ch: String) -> bool:
	return ch.length() == 1 and (ch in " -‘’ʼ" or ch.is_valid_int() or ch.to_upper() != ch.to_lower())


# буквы, цифры, пробел, дефис и узбекский знак: oʻ, gʻ
static func name_of(t: String) -> String:
	var out := ""
	for ch in t:
		if ch in "'ʻ`´":
			ch = "‘"
		if letter(ch) and out.length() < NAME and not (ch == " " and (out == "" or out.ends_with(" "))):
			out += ch
	return out.strip_edges()


# ---------- рисунок ----------

static func key_of(c: Dictionary) -> String:
	return "\n".join([c["n"], c["k"], c["p"], c["d"]]).md5_text().left(10)


static func is_key(t: String) -> bool:
	return t.length() == 10 and t.is_valid_hex_number() and t == t.to_lower()


# лист -> [краски, точки]. Красок больше 52: редкие уходят в ближайшую
static func pack(im: Image) -> Array:
	var many := {}
	for y in im.get_height():
		for x in im.get_width():
			var p := im.get_pixel(x, y)
			if p.a > 0.5:
				var h := p.to_html(false)
				many[h] = int(many.get(h, 0)) + 1
	var inks: Array = many.keys()
	inks.sort_custom(func(a, b): return many[a] > many[b] or many[a] == many[b] and a < b)
	inks = inks.slice(0, LETTERS.length())
	var as_ := {}
	for h: String in many:
		var best := inks.find(h)
		if best < 0:
			var far := 9.0
			for i in inks.size():
				var a := Color(inks[i])
				var b := Color(h)
				var d := absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
				if d < far:
					far = d
					best = i
		as_[h] = LETTERS[best]
	var out := ""
	var last := ""
	var run := 0
	for y in im.get_height():
		for x in im.get_width():
			var p := im.get_pixel(x, y)
			var ch: String = as_[p.to_html(false)] if p.a > 0.5 else "."
			if ch != last:
				out += (str(run) if run > 1 else "") + last
				last = ch
				run = 0
			run += 1
	return ["".join(inks), out + (str(run) if run > 1 else "") + last]


# null — кривая запись
static func unpack(k: String, p: String, d: String) -> Image:
	if not BOX.has(k) or p.length() % 6 != 0 or p.length() / 6 > LETTERS.length() or d.length() > BOX[k].x * BOX[k].y:
		return null
	var inks := []
	for i in p.length() / 6:
		var h := p.substr(i * 6, 6)
		for ch in h:
			if not ch in "0123456789abcdef":
				return null
		inks.append(Color(h))
	var w: int = BOX[k].x
	var all: int = w * BOX[k].y
	var im := Image.create(w, BOX[k].y, false, Image.FORMAT_RGBA8)
	var at := 0
	var n := 0
	for ch in d:
		if ch in "0123456789":
			n = n * 10 + int(ch)
			if n > all:
				return null
			continue
		var i := LETTERS.find(ch)
		if i >= inks.size() or i < 0 and ch != "." or at + maxi(1, n) > all:
			return null
		for q in maxi(1, n):
			if i >= 0:
				im.set_pixel(at % w, at / w, inks[i])
			at += 1
		n = 0
	return im if at == all and n == 0 else null


# почему рисунок не годится; "" — хорош
static func why(k: String, im: Image) -> String:
	var hand := Vector2(_svoe().hold(k), _svoe()._axis(im.get_height()))
	var n := 0
	var near := false
	for y in im.get_height():
		for x in im.get_width():
			if im.get_pixel(x, y).a > 0.5:
				n += 1
				near = near or Vector2(x, y).distance_to(hand) <= NEAR
	if n < LEAST:
		return "Нарисуй побольше: такую вещь не разглядеть"
	return "" if near else "Рукоять должна доставать до ладони: закрась точки в кружке"


static func _svoe():
	return load("res://svoe.gd")


# ---------- книга ----------

# имя и рисунок в книгу. im null — только имя. Вернёт отпечаток, "" — записывать нечего
static func keep(k: String, title: String, im) -> String:
	var q: Array = pack(im) if im != null else ["", ""]
	var c := {"n": name_of(title), "k": k, "p": q[0], "d": q[1]}
	if c["n"] == "" and c["d"] == "":
		return ""
	var key := key_of(c)
	book[key] = c
	return key


static func good(c, key: String) -> bool:
	if not c is Dictionary or not ["n", "k", "p", "d"].all(func(q): return c.get(q) is String) or not BOX.has(c["k"]) or not is_key(key):
		return false
	if c["n"] != name_of(c["n"]) or c["n"] == "" and c["d"] == "" or c["d"].length() > 4000 or c["p"].length() > 400 or key_of(c) != key:
		return false
	if c["d"] == "":
		return c["p"] == ""
	var im := unpack(c["k"], c["p"], c["d"])
	return im != null and why(c["k"], im) == ""


static func add(c, key: String) -> bool:
	if book.size() >= MANY and not book.has(key) or not good(c, key):
		return false
	book[key] = {"n": c["n"], "k": c["k"], "p": c["p"], "d": c["d"]}
	lost.erase(key)
	return true


# есть ли карточка; нет — запомним, что её надо попросить у друга
static func has(key: String) -> bool:
	if key == "":
		return false
	if book.has(key):
		return true
	if is_key(key) and not lost.has(key) and lost.size() < 64:
		lost[key] = -99.0
	return false


static func painted(key: String, k: String) -> bool:
	return has(key) and book[key]["d"] != "" and book[key]["k"] == k


static func called(key: String) -> String:
	return String(book[key]["n"]) if has(key) else ""


# лист целиком, как на холсте
static func sheet(key: String) -> Image:
	return unpack(book[key]["k"], book[key]["p"], book[key]["d"])


# вещь: лист, обрезанный справа. Левый край и высота на месте, по ним её держит рука
static func image(key: String) -> Image:
	if not _pics.has(key):
		_pics[key] = trim(sheet(key))
	return _pics[key]


static func trim(im: Image) -> Image:
	return im.get_region(Rect2i(0, 0, clampi(im.get_used_rect().end.x + 4, 24, im.get_width()), im.get_height()))


# цвет маха: чем закрашена дальняя половина
static func tone(key: String) -> Color:
	if not _tones.has(key):
		var im := image(key)
		var many := {}
		var best := Color.WHITE
		for y in im.get_height():
			for x in range(im.get_width() / 2, im.get_width()):
				var p := im.get_pixel(x, y)
				if p.a > 0.5 and p.v > 0.25:
					many[p] = int(many.get(p, 0)) + 1
					if many[p] > int(many.get(best, 0)):
						best = p
		_tones[key] = best
	return _tones[key]


# ---------- сохранение ----------

# all — всё сохранение: карточки вещей, которых больше нет, не берём
static func restore(d, all: Dictionary) -> void:
	if not d is Dictionary or d.is_empty():
		return
	var rest := all.duplicate()
	rest["made"] = rest.get("made", {}).duplicate()
	rest["made"].erase("cards")
	var text := JSON.stringify(rest)
	for key in d:
		if str(key) in text:
			add(d[key], str(key))
