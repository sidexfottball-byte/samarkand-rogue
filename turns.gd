extends RefCounted
# Разворот вещей. В стройке R крутит то, что в руке, что ставим, или вещь под курсором.
# Положение лежит в lot["turns"][клетка]: 0 — лицом к нам, 1 — влево, 2 — спиной, 3 — вправо. Нет записи — 0.
const Pix := preload("res://pix.gd")
const Art := preload("res://turns_art.gd")

const FOUR := ["divan", "divan_blue", "cupboard", "books", "dishes", "chest_blue", "chest_iron"]      # все четыре стороны
const ACROSS := ["table_long", "bench", "screen", "beshik", "tahta"]      # как было и поперёк
const MIRROR := ["kurpacha", "kurpacha_blue", "table_low", "stool", "chess", "cushion", "workbench", "anvil", "lotok", "larder", "trough", "tub", "sushila",      # боком — зеркально
	"yaxchal", "sandal", "vase_blue", "hum", "lemon", "dutar", "samovar", "cage", "fountain", "brass", "brazier", "candles", "plant", "urn", "lantern", "sunduk", "dastarkhan", "jug"]

static var hand := 0             # как повёрнуто то, что держим или ставим
static var hand_id := ""
static var was := false          # кнопка была нажата в прошлом кадре


static func faces(id: String) -> int:
	if id in ["fence", "gate"]:      # сам к соседям, поперёк, вдоль
		return 3
	if id in ["vine", "bush"]:
		return 2
	if id in FOUR:
		return 4
	if id in ACROSS or id in MIRROR or not load("res://furnish.gd").size_of(id).is_empty():
		return 2
	return 1


static func of(lot: Dictionary, k: String) -> int:
	return int(lot.get("turns", {}).get(k, 0))


static func mark(lot: Dictionary, k: String, turn: int) -> void:
	if turn == 0:
		lot.get("turns", {}).erase(k)
		return
	if not lot.has("turns"):
		lot["turns"] = {}
	lot["turns"][k] = turn


static func held(id: String) -> int:
	return hand if hand_id == id else 0


static func take_up(id: String, turn: int) -> void:
	hand_id = id
	hand = turn


static func next(id: String, turn: int) -> int:
	return (turn + 1) % faces(id)


# нажали только что: кнопку держат, а крутим один раз
static func pressed(g) -> bool:
	var down: bool = g.inp.get("torch", false)
	var yes := down and not was
	was = down
	return yes


# из сохранения или от друга: только то, что стоит и умеет так поворачиваться
static func clean(d, blocks: Dictionary) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in d:
			if blocks.has(str(k)) and (d[k] is int or d[k] is float) and int(d[k]) > 0 and int(d[k]) < faces(str(blocks[str(k)][0])):
				out[str(k)] = int(d[k])
	return out


# ширина и высота ковра с учётом разворота
static func size(wide: Array, turn: int) -> Array:
	return [wide[1], wide[0]] if turn == 1 and wide.size() == 2 else wide


# вещь, повёрнутая не лицом: низ по середине в foot
static func draw(c: CanvasItem, id: String, foot: Vector2, turn: int, mod := Color.WHITE) -> void:
	var B = load("res://blocks.gd")
	if id in ["divan", "divan_blue"]:      # у дивана сняты все четыре стороны
		Pix.spr(c, "divan", foot, 3, (4 if id == "divan_blue" else 0) + turn, false, mod)
		return
	if id == "tahta" and turn == 1:
		Pix.spr(c, "f_tahta_side", foot, 3, 0, false, mod)
		return
	var flip := false
	var t: Texture2D = null
	if id in FOUR or id in ACROSS:
		t = Art.tex(id, 2 if turn == 2 else 1)
		flip = turn == 3
	if t == null:
		t = B.tex(id)
		flip = turn % 2 == 1
	var s: Vector2 = t.get_size() * B.K
	var at := (foot - Vector2(s.x * 0.5, s.y)).round()
	c.draw_texture_rect(t, Rect2(at, Vector2(-s.x if flip else s.x, s.y)), false, mod)      # минус отражает на месте


# подсказка над тем, что ставим
static func hint(g, c: CanvasItem, foot: Vector2) -> void:
	var word: String = g.Opt.key_name(g.Opt.code("torch")) + " — повернуть"
	var font := ThemeDB.fallback_font
	var at := foot + Vector2(-font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5, 16.0)
	c.draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color("2a1a16"))
	c.draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffe7a8"))
