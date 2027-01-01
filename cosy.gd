extends RefCounted
# Мебель логова живая: на курпачах спят, на диване и табурете сидят, за столом едят, свет гасят, дутар звенит.
# Сюда добавляют новую вещь: вид в USE и строку в object(). Кровать, дастархан и сундуки остаются в stead.gd.
const Pix := preload("res://pix.gd")
const Turns := preload("res://turns.gd")
const Lounge := preload("res://lounge.gd")      # чай, курпача, кот и крупный план
const USE := {"kurpacha": "sleep", "kurpacha_blue": "sleep",
	"divan": "sit", "divan_blue": "sit", "bench": "sit", "cushion": "sit", "stool": "sit",
	"table_low": "table", "table_long": "table", "samovar": "tea", "chess": "chess", "dutar": "dutar", "books": "books",
	"beshik": "beshik", "cage": "cage", "fountain": "water", "hum": "water", "lemon": "lemon", "plant": "green", "vase_blue": "green", "pot": "green", "screen": "screen",
	"lantern": "light", "lamp": "light", "brass": "light", "brazier": "light", "candles": "light", "wall_lamp": "light", "sandal": "light"}
const HIGH := {"divan": 15.0, "divan_blue": 15.0, "bench": 13.0, "stool": 13.0, "cushion": 3.0}      # высота сиденья
const SAYINGS := ["Дерево красит листва, человека — труд.", "Друг познаётся в дороге.", "Сначала подумай, потом говори.", "Гость в доме — радость в доме.",
	"Капля за каплей — будет озеро.", "Знание светит как лампа.", "Семь раз отмерь, один отрежь.", "У терпеливого и из зелёного винограда выйдет халва."]

static var seat := {}            # где сидит: at, back, id, t, face, low
static var picked := -1          # в какой день сорвал лимон
static var page := 0


static func on() -> bool:
	return not seat.is_empty()


static func reset() -> void:
	seat = {}
	Lounge.reset()
	load("res://tableware.gd").reset()


static func object(g, lot: Dictionary, k: String, id: String, at: Vector2) -> Dictionary:
	if not USE.has(id):
		return {}
	var kind: String = USE[id]
	if g.mode != "lair" and kind in ["sit", "light", "chess"]:
		return {}
	var o := {"kind": "cosy", "id": id, "pos": at, "near": at, "r": 60.0, "keep": true, "fail": ""}
	match kind:
		"sleep":
			o["r"] = 72.0
			o["verb"] = "спать"
			o["info"] = "до вечера" if g._clock_is_day() else "до утра"
			o["act"] = func(): return g.Stead._rest(g)
		"sit":
			o["verb"] = "сесть"
			o["act"] = func(): return sit(g, id, at, Turns.of(lot, k))
		"table":
			o["r"] = 72.0
			o["verb"] = "сесть и поесть"
			o["act"] = func(): return dine(g, at)
		"tea":
			o["verb"] = "выпить чаю"
			o["info"] = g.Needs.note()
			o["act"] = func():
				if g.Chill.cure(g, "Чай горячий. Простуда прошла"):
					g._sfx("drink", null, 0.0)
					g.Needs.water = 100.0
					g._save()
					return true
				return drink(g, "Чай горячий")
		"water":
			o["verb"] = "напиться"
			o["info"] = g.Needs.note()
			o["act"] = func(): return drink(g, "Напился")
		"chess":
			o["verb"] = "сыграть партию"
			o["act"] = func():
				g._sfx("stick", null, -8.0)
				g.den.pop(["Мат! Обыграл сам себя", "Ничья", "Ферзь потерян"][randi() % 3], at + Vector2(0, -70))
				return true
		"dutar":
			o["verb"] = "сыграть на дутаре"
			o["act"] = func():
				g._sfx("rune", null, -4.0)
				g.den.pops = []
				for n in 5:
					g.den.pops.append({"text": "♪" if n % 2 else "♫", "pos": at + Vector2(-30 + n * 15, -46 - n % 2 * 16), "t": 0.9 + 0.2 * n})
				return true
		"books":
			o["verb"] = "почитать"
			o["act"] = func():
				page += 1
				g._sfx("paper", null, -2.0)
				g._lair_say(SAYINGS[page % SAYINGS.size()])
				return true
		"beshik":
			o["verb"] = "покачать"
			o["act"] = func():
				g._sfx("creak", null, -10.0)
				g.den.pop("Алла-алла…", at + Vector2(0, -60))
				return true
		"cage":
			o["verb"] = "покормить перепёлку"
			o["act"] = func():
				g._sfx("rustle", null, -6.0)
				g.den.hearts(at)
				return true
		"lemon":
			var ripe: bool = picked != g.day_n
			o["verb"] = "сорвать лимон" if ripe else "лимон ещё растёт"
			o["act"] = func():
				if picked == g.day_n:
					return false
				picked = g.day_n
				g.Meals.feed(g, 5.0, -1, 10.0)
				g._sfx("rustle", null, -4.0)
				g.den.pop("Кислый!", at + Vector2(0, -80))
				return true
		"green":
			o["verb"] = "полить"
			o["r"] = 52.0
			o["act"] = func():
				g._sfx("splash", null, -10.0)
				g.den.pop("Зеленеет", at + Vector2(0, -70))
				return true
		"screen":
			o["verb"] = "переодеться"
			o["act"] = func(): return g.dress.turn(g, 1)
			o["fail"] = "Новые наряды приходят с историей"
		"light":
			var out: bool = lot.get("off", {}).has(k)
			o["r"] = 42.0
			o["verb"] = "зажечь" if out else "погасить"
			o["act"] = func():
				if not lot.has("off"):
					lot["off"] = {}
				if out:
					lot["off"].erase(k)
				else:
					lot["off"][k] = true
				g.Yard.Burrow.rebuild()
				g._sfx("ui_move", null, -6.0)
				g._save()
				return true
	return o


static func drink(g, word: String) -> bool:
	if g.Needs.jug(g):
		g.lair_msg_t = 0.0
		g.den.pop(word, g.den.pos + Vector2(0, -100))
	return true


# ---------- сидит ----------

static func sit(g, id: String, at: Vector2, turn := 0) -> bool:
	# повернули вещь — вор смотрит туда же, куда её лицо
	seat = {"id": id, "at": at + Vector2(0, 15), "back": g.den.pos, "t": 0.0, "view": [PI / 2.0, PI, -PI / 2.0, 0.0][turn], "high": HIGH.get(id, 0.0), "tea": false, "turn": turn}
	g.den.pos = seat["at"]
	g._sfx("rustle", null, -8.0)
	return true


# за столом: есть еда — ест, нет — пьёт чай
static func dine(g, at: Vector2) -> bool:
	if g.mode != "lair":
		return g._lair_meal()
	var was: Vector2 = g.den.pos
	if not g.Meals.full(g):
		g._lair_meal()
	if g.Meals.on():
		g.Meals.now["total"] = g.Meals.SEATED
	# садится за дальний край, лицом к нам; тесно — там, где стоит
	var to := at + Vector2(0, -20)
	var free: bool = g.den.can_stand(to)
	seat = {"id": "table" if free else "cushion", "at": to if free else was, "back": was, "t": 0.0, "view": PI / 2.0 if free else was.angle_to_point(at), "high": 0.0, "tea": true, "turn": 0}
	g.den.pos = seat["at"]
	g._sfx("rustle", null, -8.0)
	return true


static func rise(g) -> void:
	if on():
		g.den.pos = seat["back"]
		seat = {}


# true — вор сидит, остальное в логове ждёт
static func tick(g, dt: float) -> bool:
	if not on():
		return false
	if seat["id"] == "cart":
		return g.Yard.Burrow.Gears.Rails.ride_tick(g, dt)
	seat["t"] += dt
	Lounge.tick(seat)
	g.Meals.tick_home(g, dt)
	if g.inp.get("bite", false):
		g.Meals.home(g, g.den)
	if seat["t"] > 0.3 and (g.inp["move"].length() > 0.1 or g.inp.get("interact", false) or g.inp.get("left_click", false)):
		g.Meals.now = {}
		rise(g)
		for k in ["interact", "left_click", "attack"]:
			g.inp[k] = false          # этим же нажатием не садится обратно
		return false
	return true


static func draw(g, c: CanvasItem) -> void:
	if seat["id"] == "cart":
		return            # его рисует вагонетка (rails.gd)
	var at: Vector2 = seat["at"]
	var up: float = seat["high"]
	var style: String = g._hero_style()
	var body := at + Vector2(0, 14.0 - up)
	var cut := at.y - 4.0 - up
	if seat["id"] == "cushion":
		Pix.shadow(c, at, 22, 0.42)
	if g.Meals.on():
		var m: Dictionary = g.Meals.now
		g.Meals.person(g, c, style, seat["view"], m["id"], g.Meals.beat(), body, cut, m["t"] / m["total"])
	elif seat["tea"]:
		g._spr_rig_clip(style, seat["view"], "sip", int(g.time * 5.0) % 8, body, cut)
	else:
		g._spr_rig_clip(style, seat["view"], "breathe", int(g.time * 8.0) % 16, body, cut)
	var turn: int = seat.get("turn", 0)
	if up > 0.0:
		if turn == 0:
			legs(c, Vector2(at.x, cut), up)
		elif turn != 2:
			Lounge.side_legs(c, Vector2(at.x, cut), up, -1.0 if turn == 1 else 1.0)
	elif seat["id"] == "cushion":
		Pix.spr(c, "cushion", at + Vector2(0, 10), 3)
	Lounge.draw(g, c, seat)


# ноги со скамьи: колени вперёд, сапоги на полу
static func legs(c: CanvasItem, top: Vector2, up: float) -> void:
	for s: float in [-1.0, 1.0]:
		var x := roundf(top.x + s * 7.0 - 5.0)
		c.draw_rect(Rect2(x - 1.5, top.y - 4.5, 12, 9), Color("1d1622"))
		c.draw_rect(Rect2(x, top.y - 3, 9, 6), Color("4c4258"))
		c.draw_rect(Rect2(x, top.y - 3, 9, 1.5), Color("665a74"))
		c.draw_rect(Rect2(x, top.y + 3, 9, up - 3.0), Color("1d1622"))
		c.draw_rect(Rect2(x + 1.5, top.y + 3, 6, up - 4.5), Color("3b3346"))
		c.draw_rect(Rect2(x - 1.5, top.y + up - 1.5, 12, 6), Color("1d1622"))
		c.draw_rect(Rect2(x, top.y + up - 1.5, 9, 4.5), Color("7a4a2c"))
