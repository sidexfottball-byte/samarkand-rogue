extends RefCounted
# Мебель логова сверх старой: список, большие ковры на несколько клеток, вещи на стену и перестановка любой вещи.
# Вещи не покупают: их крафтят или крадут (hoard.gd). В стройке (B) ЛКМ по вещи берёт её, второй ЛКМ ставит. Пока вещь в руке, она числится на старом месте: ничего не теряется.
# Ковёр, сундучок и чучело, что были в логове с начала, тоже переставляются: сдвиг лежит в lot["spots"].
const Art := preload("res://furn_art.gd")
const Turns := preload("res://turns.gd")        # разворот вещей
# box — сундук со своими ячейками; light — светит; hang — висит на северной стене; rug — ковёр [ширина, высота] в клетках
const LIST := {
	"kurpacha": {"name": "Стопка курпачей", "cost": {"coins": 15}, "hp": 1, "low": true},
	"kurpacha_blue": {"name": "Синие курпачи", "cost": {"coins": 15}, "hp": 1, "low": true},
	"table_low": {"name": "Столик с чаем", "cost": {"wood": 2, "coins": 10}, "hp": 2, "solid": true, "low": true},
	"table_long": {"name": "Резной стол", "cost": {"wood": 4, "coins": 15}, "hp": 2, "solid": true, "low": true},
	"stool": {"name": "Табурет", "cost": {"wood": 1}, "hp": 1, "solid": true, "low": true},
	"chess": {"name": "Шахматный столик", "cost": {"wood": 2, "coins": 25}, "hp": 1, "solid": true, "low": true},
	"beshik": {"name": "Бешик", "cost": {"wood": 3, "coins": 20}, "hp": 1, "solid": true, "low": true},
	"workbench": {"name": "Верстак: мастерить всё для дома", "cost": {"wood": 5, "stone": 1}, "hp": 3, "solid": true, "low": true},
	"yaxchal": {"name": "Яхчал: ледник, еда лежит втрое дольше", "cost": {"clay": 3, "brick": 4, "coins": 40}, "hp": 4, "solid": true, "box": true, "one": true},
	"sushila": {"name": "Сушильня: фрукты и рыба впрок", "cost": {"wood": 4}, "hp": 2, "solid": true, "one": true},
	"sandal": {"name": "Сандал: столик с жаром, греет комнату", "cost": {"wood": 3, "clay": 1, "coins": 15}, "hp": 2, "solid": true, "low": true, "light": true},
	"kigiz": {"name": "Войлок на стену: держит тепло", "cost": {"coins": 20}, "hp": 1, "low": true, "hang": true},
	"lotok": {"name": "Промывочный лоток: мыть руду", "cost": {"wood": 5}, "hp": 2, "solid": true, "low": true},
	"tub": {"name": "Купель: мыться дома даром", "cost": {"wood": 6, "iron": 1}, "hp": 3, "solid": true, "low": true},
	"cupboard": {"name": "Расписной шкаф для вещей", "cost": {"wood": 5, "coins": 25}, "hp": 3, "solid": true, "box": true},
	"chest_blue": {"name": "Бирюзовый сундук для вещей", "cost": {"wood": 3, "coins": 20}, "hp": 3, "solid": true, "low": true, "box": true},
	"chest_iron": {"name": "Кованый сундук для вещей", "cost": {"wood": 2, "iron": 2}, "hp": 5, "solid": true, "low": true, "box": true},
	"books": {"name": "Полка с книгами", "cost": {"wood": 4, "coins": 20}, "hp": 2, "solid": true},
	"dishes": {"name": "Полка с посудой", "cost": {"wood": 3, "clay": 3}, "hp": 2, "solid": true},
	"screen": {"name": "Резная ширма", "cost": {"wood": 4, "coins": 10}, "hp": 1, "solid": true},
	"vase_blue": {"name": "Ваза с тюльпанами", "cost": {"clay": 2, "coins": 10}, "hp": 1, "solid": true, "low": true},
	"hum": {"name": "Большой хум", "cost": {"clay": 4}, "hp": 1, "solid": true, "low": true},
	"lemon": {"name": "Лимон в кадке", "cost": {"wood": 2, "coins": 20}, "hp": 1, "solid": true},
	"dutar": {"name": "Дутар на подставке", "cost": {"wood": 2, "coins": 25}, "hp": 1, "solid": true, "low": true},
	"samovar": {"name": "Самовар", "cost": {"copper": 1, "coins": 25}, "hp": 2, "solid": true, "low": true},
	"cage": {"name": "Перепёлка в клетке", "cost": {"wood": 1, "coins": 25}, "hp": 1, "solid": true},
	"fountain": {"name": "Фонтан", "cost": {"stone": 6, "coins": 30}, "hp": 4, "solid": true, "low": true},
	"brass": {"name": "Медный светильник", "cost": {"copper": 1, "coins": 15}, "hp": 1, "solid": true, "low": true, "light": true},
	"brazier": {"name": "Жаровня", "cost": {"iron": 2}, "hp": 2, "solid": true, "low": true, "light": true},
	"candles": {"name": "Подсвечник", "cost": {"coins": 18}, "hp": 1, "solid": true, "low": true, "light": true},
	"shelf_tools": {"name": "Полка с инструментом", "cost": {"wood": 2, "iron": 1}, "hp": 1, "low": true, "hang": true},
	"suz_red": {"name": "Красное сюзане", "cost": {"coins": 25}, "hp": 1, "low": true, "hang": true},
	"suz_blue": {"name": "Синее сюзане", "cost": {"coins": 25}, "hp": 1, "low": true, "hang": true},
	"plates": {"name": "Ляганы на стену", "cost": {"clay": 3}, "hp": 1, "low": true, "hang": true},
	"shield": {"name": "Щит и сабли", "cost": {"iron": 2, "wood": 1}, "hp": 1, "low": true, "hang": true},
	"mask": {"name": "Маска дэва", "cost": {"wood": 2, "coins": 15}, "hp": 1, "low": true, "hang": true},
	"wall_lamp": {"name": "Настенный фонарь", "cost": {"iron": 1, "coins": 5}, "hp": 1, "low": true, "hang": true, "light": true},
	"rug_medal": {"name": "Бухарский ковёр", "cost": {"coins": 60}, "hp": 1, "low": true, "rug": [5, 3]},
	"rug_blue": {"name": "Синий ковёр", "cost": {"coins": 60}, "hp": 1, "low": true, "rug": [5, 3]},
	"rug_green": {"name": "Зелёный ковёр", "cost": {"coins": 60}, "hp": 1, "low": true, "rug": [5, 3]},
	"rug_guls": {"name": "Текинский ковёр", "cost": {"coins": 70}, "hp": 1, "low": true, "rug": [6, 4]},
	"rug_suzani": {"name": "Ковёр-сюзане", "cost": {"coins": 70}, "hp": 1, "low": true, "rug": [6, 4]},
	"rug_stripes": {"name": "Полосатый килим", "cost": {"coins": 40}, "hp": 1, "low": true, "rug": [4, 3]},
	"path_red": {"name": "Ковровая дорожка", "cost": {"coins": 35}, "hp": 1, "low": true, "rug": [2, 5]},
}
const FLOORS := {
	"rug_b": {"name": "Синий ковёр по клеткам", "cost": {"coins": 6}},
	"rug_g": {"name": "Зелёный ковёр по клеткам", "cost": {"coins": 6}},
	"rug_s": {"name": "Песочный ковёр по клеткам", "cost": {"coins": 6}},
	"marble": {"name": "Каменные плиты", "cost": {"stone": 1}},
	"mosaic": {"name": "Мозаика", "cost": {"brick": 1, "coins": 2}},
}
const CHESTS := ["sunduk", "cupboard", "chest_blue", "chest_iron", "yaxchal"]
const TABS := [["Хозяйство", ["horn", "anvil", "lotok", "workbench", "kazan", "tandir", "larder", "yaxchal", "sushila", "tub", "trough", "trophy"]],
	["Дом", ["rack", "armor", "mirror", "master", "jug", "gifts", "tahta", "kovyor", "dastarkhan", "sunduk"]],
	["Мебель", ["divan", "divan_blue", "bench", "cushion", "kurpacha", "kurpacha_blue", "table_low", "table_long", "stool", "chess", "beshik"]],
	["Полки", ["cupboard", "chest_blue", "chest_iron", "books", "dishes", "screen", "lantern", "lamp", "brass", "brazier", "candles"]],
	["Уют", ["plant", "pot", "urn", "vase_blue", "hum", "lemon", "dutar", "samovar", "cage", "fountain", "sandal"]],
	["На стену", ["suz_red", "suz_blue", "plates", "shield", "mask", "wall_lamp", "shelf_tools", "kigiz"]],
	["Комнаты", ["annex", "widen", "grade", "clay_wall", "wood_wall", "brick_wall", "stone_wall", "door"]],
	["Полы", ["planks", "tiles", "marble", "mosaic", "rug", "rug_b", "rug_g", "rug_s", "rug_medal", "rug_blue", "rug_green", "rug_guls", "rug_suzani", "rug_stripes", "path_red"]],
	["Механизмы", preload("res://gears.gd").TAB]]
# клетки, что занимают вещи из первой комнаты, и ковёр целиком
const FIXED := {"trunk": Rect2i(7, 2, 3, 1), "lessons": Rect2i(9, 5, 1, 1), "rug": Rect2i(2, 3, 3, 2)}
const WHOLE := {"trunk": Rect2i(7, 2, 3, 1), "lessons": Rect2i(9, 5, 1, 1), "rug": Rect2i(1, 3, 5, 3)}
const TUNNEL := Rect2i(5, 0, 2, 3)
const UP := Vector2i.UP

static var carry := ""           # что взяли: клетка вещи или "@сундучок"


# ---------- прямо с места: держи B у вещи ----------

const HOLD := 0.3
static var at_hand := {}         # что рядом, когда нажали B
static var want := ""            # вещь, у которой нажали B
static var want_t := 0.0
static var fresh := ""           # новая вещь в руке: из сумки, ещё нигде не стояла (hoard.gd)
static var quick := false        # взял без стройки: поставил — и стройка сама закрылась


# что стоит у вора под рукой: клетка или "@сундучок"
static func by_hand(near: Dictionary) -> String:
	var kind: String = near.get("kind", "")
	if kind == "" or kind in ["exit", "room", "animal", "petshop", "friend"]:
		return ""
	if FIXED.has(kind):
		return "@" + kind
	var u = U()
	return near.get("cell", under(u.lot, u.at(near["pos"])))


# B нажали: стройка открылась; не отпустил — вещь уже в руках
static func press(near: Dictionary) -> void:
	want = by_hand(near)
	want_t = 0.0
	quick = false


static func hold(g, dt: float) -> void:
	if want == "":
		return
	if not g.inp.get("build_hold", false):
		want = ""
		return
	want_t += dt
	if want_t >= HOLD:
		carry = want
		want = ""
		quick = true
		g._sfx("stick", null, -6.0)


static func U():
	return load("res://burrow.gd")


# ---------- места ----------

static func shift(name: String) -> Vector2i:
	var s = U().lot.get("spots", {}).get(name)
	return Vector2i(int(s[0]), int(s[1])) if s is Array and s.size() == 2 else Vector2i.ZERO


static func move_of(name: String) -> Vector2:
	return Vector2(shift(name)) * 48.0


static func zone(name: String, whole := false) -> Rect2i:
	var r: Rect2i = WHOLE[name] if whole else FIXED[name]
	return Rect2i(r.position + shift(name), r.size)


static func fixed_at(c: Vector2i) -> String:
	for name in FIXED:
		if zone(name).has_point(c):
			return name
	return ""


static func clean_spots(d) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for name in FIXED:
			var s = d.get(name)
			if s is Array and s.size() == 2 and (s[0] is float or s[0] is int) and (s[1] is float or s[1] is int):
				var by := Vector2i(int(s[0]), int(s[1]))
				var r: Rect2i = WHOLE[name]
				if by != Vector2i.ZERO and _all_open(Rect2i(r.position + by, r.size)) and not Rect2i(FIXED[name].position + by, FIXED[name].size).intersects(TUNNEL):
					out[name] = [by.x, by.y]
	return out


static func _all_open(r: Rect2i) -> bool:
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			if not U().open(Vector2i(x, y)):
				return false
	return true


# встанет ли сундучок, чучело или ковёр с тайником, если сдвинуть его на by клеток от первого места
static func fixed_fits(g, name: String, by: Vector2i) -> bool:
	var u = U()
	var whole: Rect2i = WHOLE[name]
	var own: Rect2i = FIXED[name]
	own.position += by
	if not _all_open(Rect2i(whole.position + by, whole.size)) or own.intersects(TUNNEL):
		return false
	for other in FIXED:
		if other != name and zone(other).intersects(own):
			return false
	for x in range(own.position.x, own.end.x):
		for y in range(own.position.y, own.end.y):
			if u.lot["blocks"].has(u.key(Vector2i(x, y))):
				return false
	return name == "rug" or not Rect2(u.box(own.position).position, Vector2(own.size) * 48.0).grow(8.0).has_point(g.den.pos)


# ---------- стена и ковёр ----------

# вещь на стену: можно целиться и в верх стены, и в пол под ней
static func snap(c: Vector2i, id: String) -> Vector2i:
	if not LIST.get(id, {}).has("hang"):
		return c
	var u = U()
	if u.open(c) and not u.open(c + UP):
		return c + UP
	if not u.open(c) and not u.open(c - UP) and u.open(c - UP * 2):
		return c - UP
	return c


static func hang_ok(c: Vector2i) -> bool:
	return not U().open(c) and U().open(c - UP) and not (c.y == -1 and c.x in [3, 4, 5, 6, 7, 9])      # там туннель и факелы


# вещь под курсором: в клетке, а на стене и клеткой ниже
static func under(lot: Dictionary, c: Vector2i) -> String:
	var u = U()
	for q: Vector2i in [c, c - UP]:
		var k: String = u.key(q)
		if lot["blocks"].has(k) and (q == c or LIST.get(lot["blocks"][k][0], {}).has("hang")):
			return k
	return ""


# где лежит ковёр: растёт от своей клетки в стороны, а у стены сдвигается туда, где есть пол
static func spread(c: Vector2i, size: Array) -> Rect2i:
	var r := Rect2i(c, Vector2i.ONE)
	for axis in [1, 0]:
		var side := 0
		var stuck := 0
		while r.size[axis] < int(size[axis]) and stuck < 2:
			var step := Rect2i(r.position, r.size)
			step.size[axis] = 1
			step.position[axis] = r.end[axis] if side == 0 else r.position[axis] - 1
			if _all_open(step):
				r = r.merge(step)
				stuck = 0
			else:
				stuck += 1
			side = 1 - side
	return r


static func size_of(id: String) -> Array:
	return [5, 3] if id == "kovyor" else LIST.get(id, {}).get("rug", [])


static func draw_rug(c: CanvasItem, id: String, r: Rect2i, mod := Color.WHITE, turned := false) -> void:
	var px := Rect2(U().box(r.position).position, Vector2(r.size) * 48.0).grow_individual(-9.0, -6.0, -9.0, -6.0)
	if turned:       # поперёк: бахрома сверху и снизу
		var across := load("res://turns_art.gd").carpet("rug_medal" if id == "kovyor" else id, Vector2i(px.size / 1.5)) as Texture2D
		c.draw_texture_rect(across, Rect2(px.position - Vector2(0, 6), across.get_size() * 1.5), false, mod)
		return
	var t := Art.carpet("rug_medal" if id == "kovyor" else id, Vector2i(px.size / 1.5))
	c.draw_texture_rect(t, Rect2(px.position - Vector2(6, 0), t.get_size() * 1.5), false, mod)


# ковровый пол: край только там, где ковёр кончается
static func draw_tile(c: CanvasItem, floors: Dictionary, cell: Vector2i, kind: String, r: Rect2) -> void:
	var mask := 0
	for k in 4:
		var q: Vector2i = cell + [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][k]
		if floors.get("%d,%d" % [q.x, q.y], "") != kind:
			mask |= 1 << k
	c.draw_texture_rect(Art.rug_tile(kind, mask), r, false)


# ---------- перестановка ----------

static func drop_all() -> void:
	carry = ""
	want = ""
	quick = false
	fresh = ""


# взять вещь под курсором. true — что-то взял
static func grab(g, c: Vector2i) -> bool:
	var u = U()
	var k := under(u.lot, c)
	if k != "":
		carry = k
	else:
		var name := fixed_at(c)
		if name == "":
			return false
		carry = "@" + name
	if k != "":
		Turns.take_up(u.lot["blocks"][k][0], Turns.of(u.lot, k))      # берёт так, как стояла
	g._sfx("stick", null, -6.0)
	return true


static func holding() -> String:
	if carry == "" or carry.begins_with("@"):
		return ""
	return U().lot["blocks"].get(carry, [""])[0]


# куда встанет то, что в руке
static func goal(c: Vector2i) -> Vector2i:
	if carry.begins_with("@"):
		var r: Rect2i = FIXED[carry.substr(1)]
		return c - r.position - r.size / 2
	return snap(c, holding())


static func can_drop(g, c: Vector2i) -> bool:
	var u = U()
	var to := goal(c)
	if holding() in u.Gears.BY_WALL and u.open(to + UP):
		return false
	if carry.begins_with("@"):
		return fixed_fits(g, carry.substr(1), to)
	if u.key(to) == carry:
		return true
	var b: Array = u.lot["blocks"][carry]
	u.lot["blocks"].erase(carry)
	var ok: bool = u.fits(g, [b[0], to, false])
	u.lot["blocks"][carry] = b
	return ok


# поставить на новое место вместе с тем, что внутри
static func drop(g, c: Vector2i) -> bool:
	var u = U()
	if not can_drop(g, c):
		return false
	var to := goal(c)
	var turn := Turns.held(holding()) if holding() != "" else 0
	if holding() != "" and u.key(to) == carry:
		Turns.mark(u.lot, carry, turn)
	if carry.begins_with("@"):
		if not u.lot.has("spots"):
			u.lot["spots"] = {}
		u.lot["spots"][carry.substr(1)] = [to.x, to.y]
	elif u.key(to) != carry:
		for part in ["blocks", "boxes", "beds", "top"]:
			if u.lot.get(part, {}).has(carry):
				u.lot[part][u.key(to)] = u.lot[part][carry]
				u.lot[part].erase(carry)
		u.lot.get("turns", {}).erase(carry)
		Turns.mark(u.lot, u.key(to), turn)
		u.Gears.Rails.moved(carry, u.key(to))
		if u.Gears.st.has(carry):      # заряд, рост и направление едут вместе с вещью
			u.Gears.st[u.key(to)] = u.Gears.st[carry]
			u.Gears.st.erase(carry)
	carry = ""
	g._sfx("thud", null, -4.0)
	u._spray(u.foot(u.at(u.pointer(g))), 4)
	u.rebuild()
	u.dirty = 2.0
	return true


static func draw_ghost(g, c: CanvasItem, hot: Vector2i) -> void:
	var u = U()
	var ok := can_drop(g, hot)
	var tint := Color(0.75, 1.0, 0.75, 0.75) if ok else Color(1.0, 0.5, 0.45, 0.6)
	var to := goal(hot)
	if carry.begins_with("@"):
		var name := carry.substr(1)
		var r: Rect2i = FIXED[name]
		c.draw_rect(Rect2(u.box(r.position + to).position, Vector2(r.size) * 48.0), Color(tint, 0.35))
		if name == "rug":
			g.den.Masonry.rug(c, g.den.RUG + Vector2(to) * 48.0, g.den.RUG_SIZE, Color("903448") if ok else Color("c03030"))
		else:
			g.den._draw_object(g, c, {"kind": name, "pos": (g.den.TRUNK if name == "trunk" else g.den.DUMMY) + Vector2(to) * 48.0})
		return
	show(g, c, holding(), to, tint)


# призрак вещи: ковёр во всю ширину, картина на стене, остальное на полу
static func show(g, c: CanvasItem, id: String, to: Vector2i, tint: Color) -> void:
	var u = U()
	c.draw_rect(u.box(to), Color(tint, 0.25))
	var turn := Turns.held(id)
	if not size_of(id).is_empty() and u.open(to):
		draw_rug(c, id, spread(to, Turns.size(size_of(id), turn)), tint, turn == 1)
	elif turn != 0:
		Turns.draw(c, id, u.foot(to), turn, tint)
	else:
		u.B.spr(c, id, u.foot(to) - Vector2(0, 16 if LIST.get(id, {}).has("hang") else 0), tint)
	if Turns.faces(id) > 1:
		Turns.hint(g, c, u.foot(to))
