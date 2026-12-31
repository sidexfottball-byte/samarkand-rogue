extends RefCounted
# Логово растёт по сюжету (новая игра): сначала лежанка, сундук, наковальня, стойки и стол мастера. Потом своё приносит каждый босс:
#   Базар — верстак, Трущобы — мастерская с горном, Регистан — кухня, Обсерватория — комната трофеев.
# Проходы на кухню и в мастерскую до поры заколочены. Не терпится — доски отдирают за монеты раньше, босс тогда ничего не добавит.
# Старое сохранение: всё, что стояло, стоит; прибавляется только комната трофеев. Проверка: tools/nest_test.gd
const Pix := preload("res://pix.gd")
const WALL := Color("c98f5e")
# id, чей босс, сколько стоит раньше срока, что сказать
const STAGES := [
	{"id": "bench", "boss": "bazaar", "say": "Верстак из лавки Абдуллы-бая теперь твой: мастери мебель и механизмы."},
	{"id": "workshop", "boss": "slums", "cost": 250, "name": "мастерская", "say": "Доски долой! Мастерская: горн и точильный камень атамана, наковальня рядом."},
	{"id": "kitchen", "boss": "registan", "cost": 250, "name": "кухня", "say": "Доски долой! Кухня: казан, тандыр и полки из караульни."},
	{"id": "trophies", "boss": "observatory", "say": "Открылась комната трофеев. На подставках память о каждой победе."}]
# что стоит с первого дня и что приходит с этапом
const FIRST := [["rack", Vector2i(0, 0)], ["armor", Vector2i(2, 0)], ["master", Vector2i(8, 6)], ["kurpacha", Vector2i(2, 6)], ["anvil", Vector2i(4, 6)], ["jug", Vector2i(0, 2)]]      # наковальня нужна сразу: первая сабля (first_arm.gd)
const COMES := {
	"bench": [["workbench", Vector2i(0, 6)]],
	"workshop": [["horn", Vector2i(13, 0)], ["anvil", Vector2i(15, 0)], ["stone", Vector2i(19, 3)]],
	"kitchen": [["kazan", Vector2i(-7, 0)], ["tandir", Vector2i(-5, 0)], ["larder", Vector2i(-3, 0)]]}
# вещи, что жили в зале, пока не было своей комнаты
const MOVES := {"workshop": [["master", Vector2i(8, 6), Vector2i(18, 0)], ["anvil", Vector2i(4, 6), Vector2i(15, 0)], ["workbench", Vector2i(0, 6), Vector2i(15, 3)]], "kitchen": [["jug", Vector2i(0, 2), Vector2i(-8, 2)]]}
const LAMPS := {"workshop": [Vector2i(12, 5), Vector2i(19, 5)], "kitchen": [Vector2i(-2, 5)]}
const HALL := {"workshop": "planks", "kitchen": "tiles"}
const GAP := {"workshop": Vector2i(11, 3), "kitchen": Vector2i(-1, 3)}
const PRIZES := [
	{"boss": "bazaar", "name": "Кошель Абдуллы-бая", "info": "полный обманом нажитых монет", "at": Vector2i(11, -8)},
	{"boss": "slums", "name": "Клык Кара-Бурана", "info": "человеком он только притворялся", "at": Vector2i(13, -8)},
	{"boss": "registan", "name": "Цепь стражника-зверя", "info": "он порвал её сам", "at": Vector2i(15, -8)},
	{"boss": "observatory", "name": "Перо Звездочёта", "info": "в темноте на нём видны звёзды", "at": Vector2i(17, -8)}]

static var done: Array = []        # что уже есть; WHOLE — старая игра, где всё было сразу
static var host: Array = []         # боссы, которых победил хозяин логова
static var force := false          # для проверки: растёт и в тестах
static var wait := -1.0
static var _tex := {}


static func U():
	return load("res://burrow.gd")


static func all() -> Array:
	return ["bench", "workshop", "kitchen"]


static func fresh() -> void:
	done = []
	wait = -1.0


static func has(id: String) -> bool:
	return U().Rooms.done(id) if id == "trophies" else id in done


# d — запись логова. Нет строки nest — игра начата до 31.12, там всё уже стоит
static func restore(d: Dictionary, ready: bool) -> void:
	done = all() if ready else []
	host = d["won"] if d.get("won") is Array else []
	if d.get("nest") is Array:
		done = all().filter(func(id): return id in d["nest"])


static func grows(g) -> bool:
	return force or not g.scn and not g.autotest


# новая игра: пустая комната и самое нужное
static func start(g) -> void:
	done = []
	for q in FIRST:
		U()._place(g, q[0], q[1])


static func stage(id: String) -> Dictionary:
	for s in STAGES:
		if s["id"] == id:
			return s
	return {}


# побеждён босс, а его доли в логове ещё нет
static func due(g) -> String:
	if g.foreign or not grows(g) or not U().ready:
		return ""
	for s in STAGES:
		if g.Bosses.beaten.has(s["boss"]) and not has(s["id"]) and (s["id"] != "trophies" or U().Rooms.LIST.any(func(r): return r["id"] == "trophies")):
			return s["id"]
	return ""


# вошёл: сперва вылез из трубы и огляделся, потом на его глазах падают доски
static func enter() -> void:
	wait = 1.3


static func tick(g, dt: float) -> void:
	if wait < 0.0 or g.Yard.building or g.Talk.on != null or not g.Stage.on.is_empty():
		return
	wait -= dt
	if wait > 0.0:
		return
	wait = -1.0
	var id := due(g)
	if id == "":
		return
	open(g, id)
	wait = 4.2 if due(g) != "" else -1.0


static func open(g, id: String) -> void:
	var u = U()
	if id == "trophies":
		u.Rooms.give(g, id)
	else:
		if HALL.has(id):
			_dig(g, id)
		done.append(id)
		for m in MOVES.get(id, []):      # стояло на своём месте нетронутым — переезжает
			if u.lot["blocks"].get(u.key(m[1]), [""])[0] == m[0] and not u.lot["blocks"].has(u.key(m[2])):
				u.lot["blocks"][u.key(m[2])] = u.lot["blocks"][u.key(m[1])]
				u.lot["blocks"].erase(u.key(m[1]))
		for q in COMES[id]:
			if not u._place(g, q[0], q[1]):      # занято — ждёт в запасе стройки
				g.Yard.crates[q[0]] = int(g.Yard.crates.get(q[0], 0)) + 1
		u.rebuild()
	var spot: Vector2 = u.foot(COMES[id][0][1]) if id == "bench" else _mouth(id)
	g._sfx("crash", null, -2.0)
	u._spray(spot - Vector2(0, 20), 26)
	g._lair_say(stage(id)["say"])
	g.lair_msg_t = 6.0
	g._save()


static func _mouth(id: String) -> Vector2:
	var u = U()
	if id == "trophies":
		return u.foot(u.Rooms.LIST.filter(func(r): return r["id"] == id)[0]["way"].end - Vector2i(1, 1))
	return u.foot(GAP[id])


static func _dig(g, id: String) -> void:
	var u = U()
	for r: Rect2i in u.HALLS[HALL[id]]:
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				var k: String = u.key(Vector2i(x, y))
				u.unhang(g, k)
				u.lot["dug"][k] = true
				if not u.lot["floors"].has(k):
					u.lot["floors"][k] = HALL[id]
	for c: Vector2i in LAMPS[id]:
		if not u.lot["blocks"].has(u.key(c)):
			u.lot["blocks"][u.key(c)] = ["lantern", int(u.B.LIST["lantern"]["hp"])]


# ---------- доски на проходах ----------

static func shut() -> Array:
	return HALL.keys().filter(func(id): return U().ready and not has(id))


static func doors(g) -> Array:
	var u = U()
	return shut().map(func(id):
		var s := stage(id)
		var left: bool = id == "kitchen"
		var b: Rect2 = u.box(GAP[id])
		return {"kind": "room", "id": id, "side": "left" if left else "right", "short": true, "pos": b.position + Vector2(44 if left else 4, 46), "r": 66.0, "keep": true,
			"verb": "открыть: " + String(s["name"]), "price": int(s["cost"]), "info": "или после босса: " + String(g.Road.WHERE[s["boss"]]), "act": func(): return buy(g, id), "done": String(s["name"]).capitalize()})


static func buy(g, id: String) -> bool:
	var cost: int = stage(id)["cost"]
	if has(id) or g.bank < cost:
		return false
	g.bank -= cost
	open(g, id)
	return true


# ---------- трофеи боссов ----------

static func prizes(g) -> Array:
	if not has("trophies"):
		return []
	var u = U()
	return PRIZES.filter(func(p): return u.open(p["at"]) and not u.lot["blocks"].has(u.key(p["at"]))).map(func(p):
		var won: bool = p["boss"] in host if g.foreign else g.Bosses.beaten.has(p["boss"])
		var at: Vector2 = u.foot(p["at"]) - Vector2(0, 8)
		return {"kind": "prize", "id": p["boss"], "won": won, "pos": at, "near": at + Vector2(0, 34), "r": 60.0, "keep": true, "fail": "", "solid": Rect2(at + Vector2(-20, -14), Vector2(40, 18)),
			"verb": "посмотреть", "info": p["name"] if won else "пусто", "act": func():
				if not won:
					return false
				g._lair_say("%s: %s." % [p["name"], p["info"]])
				return true})


# рисунки 16 на 16: буква — цвет
const INK := {"k": "2a1822", "r": "a8323e", "R": "d2525a", "g": "f0b83c", "G": "ffe89a", "w": "f4e6c8", "W": "ffffff", "b": "cbb48c", "i": "5d6478", "I": "9aa6bd", "n": "1f2a56", "N": "35508e", "s": "ffe9a0", "d": "6e1f2e"}
const DRAWN := {
	"bazaar": ["................", "......kkkk......", ".....kRrrRk.....", "......kggk......", ".....kGggGk.....", "....kkrrrrkk....", "...krRRrrrrrk...", "..krRRrrrrrrdk..", "..krRrrggrrrdk..", ".krRrrgGggrrrdk.", ".krRrrggggrrrdk.", ".krrrrrggrrrddk.", "..krrrrrrrrddk..", "..kkddddddddkkk.", "...kkkkkkkkkgGgk", "............kgk."],
	"slums": ["...........kk...", "..........kwbk..", ".........kwwbk..", "........kWwwbk..", ".......kWwwbk...", "......kWwwwbk...", ".....kWwwwbk....", "....kWwwwbbk....", "...kWwwwwbk.....", "...kWwwwbbk.....", "..kWwwwwbk......", "..kwwwwbbk......", ".krrRrrrdk......", ".krdrdrddk......", ".kkgkgkgkk......", "..kkkkkkk......."],
	"registan": ["................", "..kkkk..........", ".kIIiik.........", ".kIkkikkkk......", ".kIkkIIiiik.....", ".kiiIkkkkik.....", "..kkIkkkkikkk...", "...kIiiIIiiik...", "....kkkIkkkkik..", "......kIkkkkik..", "......kiiiIIikk.", ".......kkkIkkkik", "..........Ikk.ik", "..........kiiik.", "...........kkk..", "................"],
	"observatory": ["............kkk.", "..........kkNNk.", ".........kNNnNk.", "........kNnnsNk.", ".......kNNnnNk..", "......kNsnnNNk..", ".....kNnnnNNk...", ".....kNnnNsk....", "....kNnnNNnk....", "....kNsnNnk.....", "...kNnnNnkk.....", "...knnNkk.......", "...knwkk........", "..kwkk..........", ".kwk............", ".kk............."]}


static func _pic(id: String) -> Texture2D:
	if not _tex.has(id):
		var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var ch: String = DRAWN[id][y][x]
				if INK.has(ch):
					im.set_pixel(x, y, Color(INK[ch]))
		_tex[id] = ImageTexture.create_from_image(im)
	return _tex[id]


# деревянная подставка с красной подушкой, на ней вещь
static func draw_prize(g, c: CanvasItem, o: Dictionary) -> void:
	var at: Vector2 = o["pos"].round()
	Pix.shadow(c, at + Vector2(0, 2), 24.0, 0.45)
	for q in [[-21, -33, 42, 36, "2a1822"], [-18, -30, 36, 30, "7a4a2a"], [-18, -30, 36, 3, "b57a45"], [-12, -21, 24, 15, "5c3620"], [-12, -21, 24, 3, "472818"], [-21, -36, 42, 6, "2a1822"], [-18, -36, 36, 3, "c98f5e"],
			[-15, -42, 30, 9, "2a1822"], [-12, -42, 24, 6, "a8323e"], [-12, -42, 24, 3, "d2525a"]]:
		c.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color(q[4]))
	if o["won"]:
		var bob := roundf(sin(g.time * 1.6 + at.x) * 1.4)
		c.draw_circle(at + Vector2(0, -64), 26.0 + bob, Color(1.0, 0.85, 0.5, 0.10))
		c.draw_texture_rect(_pic(o["id"]), Rect2(at + Vector2(-24, -88 + bob), Vector2(48, 48)), false)
