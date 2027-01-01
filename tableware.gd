extends RefCounted
# Посуда, чай и уют в логове. Всё как руками: ПКМ взял, ЛКМ поставил или воспользовался.
# Что где стоит: lot["top"][клетка] = [вещь, …], вещь {"id", "s": место, …}. Чего нет на столах — то в шкафу
# (сколько там, считается от CAP), поэтому вещи не пропадают, если стол разобрали.
# Чай: чайник под воду (кувшин, фонтан) и на огонь, или кипяток из самовара; заварка из чайницы; настоялся — наливай.
const Turns := preload("res://turns.gd")
const Art := preload("res://tableware_art.gd")

const ORDER := ["piala", "choynak", "choy", "lyagan", "sham", "guldon", "kitob"]
const NAMES := {"piala": "Пиала", "choynak": "Чайник", "choy": "Чайница", "lyagan": "Ляган", "sham": "Свеча", "guldon": "Тюльпаны", "kitob": "Книга"}
const CAP := {"piala": 6, "choynak": 2, "choy": 1, "lyagan": 2, "sham": 3, "guldon": 2, "kitob": 2}
const TABLES := ["table_low", "table_long", "dastarkhan"]
const FIRES := ["brazier", "sandal", "kazan", "tandir"]
const WATER := ["jug", "fountain"]
const SEEDS := {"table_low": ["choynak", "piala", "piala"], "table_long": ["guldon", "choy", "piala"]}      # что уже стоит на новом столе
const SIPS := 4           # глотков в пиале
const CUPS := 4           # пиал в чайнике
const WARM := 120.0       # столько секунд чай горячий
const BOIL := 6.0
const STEEP := 4.0
const REACH := 112.0
const K := 1.5            # размер точки
# уют: столько очков даёт вещь в логове; набрал NEED — после сна +1 сердце на вылазку
const NEED := 20
const COZY := {"divan": 3, "divan_blue": 3, "tahta": 2, "bed": 2, "kurpacha": 1, "kurpacha_blue": 1, "cushion": 1, "bench": 1, "stool": 1, "table_low": 2, "table_long": 2, "dastarkhan": 1,
	"cupboard": 1, "books": 2, "dishes": 1, "screen": 2, "beshik": 1, "chess": 1, "dutar": 2, "samovar": 2, "sandal": 2, "brazier": 1, "candles": 1, "lamp": 1, "lantern": 1, "wall_lamp": 1,
	"vase_blue": 1, "hum": 1, "lemon": 2, "plant": 1, "urn": 1, "cage": 1, "fountain": 3, "brass": 1, "suz_red": 2, "suz_blue": 2, "plates": 1, "shield": 1, "mask": 1, "mirror": 1}
const ITEM_COZY := {"piala": 1, "choynak": 2, "choy": 1, "lyagan": 2, "sham": 1, "guldon": 2, "kitob": 1}
const STRIP := Rect2(418, 572, 444, 64)      # ниже идут сообщения дома

static var hand := {}      # что держим: вещь или пусто
static var told := ""


static func reset() -> void:
	hand = {}
	told = ""


# ---------- данные ----------

static func slots(id: String) -> int:
	return 3 if id in TABLES else (1 if id in FIRES else 0)


static func block(lot: Dictionary, k: String) -> String:
	return String(lot["blocks"][k][0]) if lot.get("blocks", {}).has(k) else ""


static func on(lot: Dictionary, k: String) -> Array:
	return lot.get("top", {}).get(k, [])


static func fresh_item(id: String, s := 0) -> Dictionary:
	var it := {"id": id, "s": s}
	match id:
		"choynak": it.merge({"water": 0, "brew": false, "cups": 0, "steep": 0.0, "warm": 0.0, "heat": 0.0})
		"piala": it.merge({"sips": 0, "warm": 0.0})
		"lyagan": it["bread"] = 0
		"sham": it["lit"] = true
	return it


static func count(lot: Dictionary, id: String) -> int:
	var n := 0
	for k in lot.get("top", {}):
		if lot["blocks"].has(k):
			n += lot["top"][k].filter(func(q): return q["id"] == id).size()
	return n


# сколько ещё в шкафу
static func stock(lot: Dictionary, id: String) -> int:
	return int(CAP[id]) - count(lot, id) - (1 if hand.get("id", "") == id else 0)


static func taken(lot: Dictionary, k: String, s: int) -> bool:
	return on(lot, k).any(func(q): return q["s"] == s)


static func put(lot: Dictionary, k: String, s: int) -> bool:
	var n := slots(block(lot, k))
	if hand.is_empty() or s < 0 or s >= n or taken(lot, k, s) or n == 1 and hand["id"] != "choynak":
		return false
	hand["s"] = s
	if not lot.has("top"):
		lot["top"] = {}
	if not lot["top"].has(k):
		lot["top"][k] = []
	lot["top"][k].append(hand)
	hand = {}
	return true


static func take(lot: Dictionary, k: String, item: Dictionary) -> void:
	lot["top"][k].erase(item)
	hand = item


# новому столу сразу ставим посуду — один раз: убрал, она не вернётся
static func seed_tables(lot: Dictionary) -> void:
	for k in lot["blocks"]:
		var id := block(lot, k)
		if not SEEDS.has(id) or lot.get("top", {}).has(k):
			continue
		if not lot.has("top"):
			lot["top"] = {}
		lot["top"][k] = []
		var list: Array = SEEDS[id]
		for s in list.size():
			if stock(lot, list[s]) > 0:
				lot["top"][k].append(fresh_item(list[s], s))


static func clean(d, blocks: Dictionary) -> Dictionary:
	var out := {}
	var have := {}
	if not d is Dictionary:
		return out
	for k in d:
		var n := slots(String(blocks[str(k)][0])) if blocks.has(str(k)) else 0
		if n == 0 or not d[k] is Array:
			continue
		var list := []
		var used := {}
		for q in d[k]:
			if not q is Dictionary or not CAP.has(str(q.get("id", ""))):
				continue
			var id := str(q["id"])
			var s := clampi(int(q.get("s", 0)), 0, n - 1)
			if used.has(s) or int(have.get(id, 0)) >= int(CAP[id]):
				continue
			used[s] = true
			have[id] = int(have.get(id, 0)) + 1
			var it := fresh_item(id, s)
			for key in it:
				if key != "id" and key != "s" and q.has(key):
					if it[key] is bool:
						it[key] = bool(q[key])
					elif it[key] is int:
						it[key] = clampi(int(q[key]), 0, 9)
					else:
						it[key] = clampf(float(q[key]), 0.0, WARM)
			list.append(it)
		out[str(k)] = list
	return out


static func score(lot: Dictionary) -> int:
	var n := 0
	for k in lot["blocks"]:
		var id := block(lot, k)
		n += int(COZY.get(id, 3 if id.begins_with("rug") or id == "kovyor" or id == "path_red" else 0))
		for q in on(lot, k):
			n += int(ITEM_COZY[q["id"]])
	return n


# поспал дома: уютно — на вылазке будет лишнее сердце
static func slept(g) -> String:
	var lot: Dictionary = g.Yard.Burrow.lot
	var n := score(lot)
	if n < NEED:
		return " Уют дома %d из %d." % [n, NEED]
	lot["snug"] = true
	return " Дома уютно (%d): +1 сердце на вылазку." % n


static func heart(g, leaving: bool) -> int:
	var lot: Dictionary = g.Yard.Burrow.lot
	if not leaving or not lot.get("snug", false):
		return 0
	lot.erase("snug")
	return 1


# ---------- где на экране ----------

static func foot(g, k: String) -> Vector2:
	return g.Yard.Burrow.foot(g.Yard.Burrow.cell(k))


# место на столе: где стоит низ вещи
static func spot(g, lot: Dictionary, k: String, s: int) -> Vector2:
	var at := foot(g, k)
	var x := (s - 1) * 19.0
	match block(lot, k):
		"table_low": return at + Vector2(x, -19.0 if s == 1 else -22.0)
		"table_long":
			if Turns.of(lot, k) % 2 == 1:
				return at + Vector2(0, -60.0 + s * 18.0)
			return at + Vector2(x * 1.08, -27.0)
		"dastarkhan": return at + Vector2(x, -17.0)
		"brazier": return at + Vector2(0, -25.0)
		"sandal": return at + Vector2(0, -27.0)
		"kazan": return at + Vector2(0, -36.0)
		"tandir": return at + Vector2(0, -42.0)
	return at


static func tex(q: Dictionary) -> Texture2D:
	match String(q["id"]):
		"piala": return Art.tex("piala_full" if q.get("sips", 0) > 0 else "piala")
		"lyagan": return Art.tex("lyagan_%d" % clampi(int(q.get("bread", 0)), 0, 3))
	return Art.tex(String(q["id"]))


static func rect(g, lot: Dictionary, k: String, q: Dictionary) -> Rect2:
	var s: Vector2 = tex(q).get_size() * K
	return Rect2(spot(g, lot, k, int(q["s"])) - Vector2(s.x * 0.5, s.y), s)


static func near(g, k: String) -> bool:
	return g.den.pos.distance_to(foot(g, k) - Vector2(0, 20)) < REACH


# вещь под курсором: {"k", "q"} или пусто
static func item_at(g, lot: Dictionary, mouse: Vector2) -> Dictionary:
	var best := {}
	var d := 22.0
	for k in lot.get("top", {}):
		if slots(block(lot, k)) == 0:
			continue
		for q in lot["top"][k]:
			var r := rect(g, lot, k, q)
			if r.grow(3.0).has_point(mouse) and r.get_center().distance_to(mouse) < d:
				d = r.get_center().distance_to(mouse)
				best = {"k": k, "q": q}
	return best


# свободное место на столе или огне под курсором: {"k", "s"} или пусто
static func place_at(g, lot: Dictionary, mouse: Vector2) -> Dictionary:
	var best := {}
	var d := 34.0
	for k in lot["blocks"]:
		for s in slots(block(lot, k)):
			if taken(lot, k, s) or slots(block(lot, k)) == 1 and hand.get("id", "") != "choynak":
				continue
			var at := spot(g, lot, k, s) - Vector2(0, 7)
			if at.distance_to(mouse) < d:
				d = at.distance_to(mouse)
				best = {"k": k, "s": s}
	return best


static func block_at(g, lot: Dictionary, mouse: Vector2, kinds: Array) -> String:
	for k in lot["blocks"]:
		if block(lot, k) in kinds and Rect2(foot(g, k) - Vector2(26, 54), Vector2(52, 58)).has_point(mouse):
			return k
	return ""


static func shown(g) -> bool:
	if g.mode != "lair" or g.jail != null or g.inspect != null or g.Yard.building or not g.Stage.on.is_empty() or g.pause.open != "" or g.Talk.on != null:
		return false
	if not hand.is_empty():
		return true
	var lot: Dictionary = g.Yard.Burrow.lot
	return lot["blocks"].keys().any(func(k): return (block(lot, k) in TABLES or not on(lot, k).is_empty()) and near(g, k))


static func strip_box(i: int) -> Rect2:
	return Rect2(STRIP.position.x + 8 + i * 62.0, STRIP.position.y + 8, 56, 48)


static func strip_at(mouse: Vector2) -> int:
	for i in ORDER.size():
		if strip_box(i).has_point(mouse):
			return i
	return -1


# ---------- что делают ----------

static func _pop(g, text: String, at: Vector2) -> void:
	g.den.pop(text, at + Vector2(0, -34))


static func describe(q: Dictionary) -> String:
	var name: String = NAMES[q["id"]]
	match String(q["id"]):
		"choynak":
			if q["brew"]:
				return "%s: %s, пиал %d" % [name, "настаивается" if q["steep"] > 0.0 else ("горячий чай" if q["warm"] > 0.0 else "чай остыл"), q["cups"]]
			return name + ": " + ["пустой, набери воды", "вода холодная, на огонь", "кипяток, брось заварку"][int(q["water"])]
		"piala":
			return name + (": %s, глотков %d" % ["горячий чай" if q["warm"] > 0.0 else "чай остыл", q["sips"]] if q["sips"] > 0 else ": пустая")
		"lyagan":
			return name + (": лепёшка, кусков %d" % q["bread"] if q["bread"] > 0 else ": пустой")
		"sham":
			return name + (": горит" if q["lit"] else ": погашена")
	return name


# налить из чайника в пиалу
static func pour(g, pot: Dictionary, cup: Dictionary, at: Vector2) -> bool:
	if not pot["brew"] or pot["cups"] <= 0:
		_pop(g, ["Чайник пустой", "Вода холодная", "Нужна заварка"][int(pot["water"])] if not pot["brew"] else "Чайник пустой", at)
		return false
	if pot["steep"] > 0.0:
		_pop(g, "Ещё настаивается", at)
		return false
	if cup["sips"] > 0:
		_pop(g, "Пиала полная", at)
		return false
	cup["sips"] = SIPS
	cup["warm"] = pot["warm"]
	pot["cups"] -= 1
	if pot["cups"] <= 0:
		pot["brew"] = false
		pot["water"] = 0
	g._sfx("splash", null, -12.0)
	_pop(g, "Налил чаю", at)
	return true


static func drink(g, cup: Dictionary, at: Vector2) -> bool:
	if cup["sips"] <= 0:
		_pop(g, "Пиала пустая", at)
		return false
	var hot: bool = cup["warm"] > 0.0
	cup["sips"] -= 1
	g.Needs.gain(g, 8.0 if hot else 5.0)
	g.hero.eat_t = 0.6
	g._sfx("drink", null, -4.0)
	if not (hot and g.Chill.cure(g, "Горячий чай. Простуда прошла")):
		_pop(g, "Горячий, хорошо!" if hot else "Остыл…", at)
	return true


static func brew(g, pot: Dictionary, at: Vector2) -> bool:
	if pot["brew"]:
		_pop(g, "Уже заварен", at)
		return false
	if pot["water"] < 2:
		_pop(g, "Сначала кипяток", at)
		return false
	pot["brew"] = true
	pot["cups"] = CUPS
	pot["steep"] = STEEP
	pot["warm"] = WARM
	g._sfx("rustle", null, -6.0)
	_pop(g, "Заварил", at)
	return true


# чайник над водой или у самовара
static func fill(g, lot: Dictionary, mouse: Vector2) -> bool:
	if hand.get("id", "") != "choynak":
		return false
	var k := block_at(g, lot, mouse, ["samovar"])
	var hot := k != ""
	if not hot:
		k = block_at(g, lot, mouse, WATER)
	if k == "":
		return false
	if not near(g, k):
		_pop(g, "Подойди ближе", foot(g, k))
	elif hand["brew"]:
		_pop(g, "В чайнике чай", foot(g, k))
	elif hand["water"] >= (2 if hot else 1):
		_pop(g, "Чайник полный", foot(g, k))
	else:
		hand["water"] = 2 if hot else 1
		hand["heat"] = 0.0
		g._sfx("splash", null, -8.0)
		_pop(g, "Кипяток из самовара" if hot else "Набрал воды", foot(g, k))
	return true


# пустой рукой по вещи
static func use(g, lot: Dictionary, k: String, q: Dictionary) -> void:
	var at := spot(g, lot, k, int(q["s"]))
	match String(q["id"]):
		"piala":
			drink(g, q, at)
		"choynak":
			var cups := []
			for other in lot["top"]:
				if near(g, other):
					cups.append_array(lot["top"][other].filter(func(c): return c["id"] == "piala" and c["sips"] == 0).map(func(c): return [other, c]))
			cups.sort_custom(func(a, b): return spot(g, lot, a[0], a[1]["s"]).distance_to(at) < spot(g, lot, b[0], b[1]["s"]).distance_to(at))
			if not q["brew"]:
				_pop(g, describe(q).get_slice(": ", 1), at)
			elif cups.is_empty():
				_pop(g, "Нет пустой пиалы", at)
			else:
				pour(g, q, cups[0][1], spot(g, lot, cups[0][0], cups[0][1]["s"]))
		"choy":
			_pop(g, "Возьми ПКМ и насыпь в чайник", at)
		"lyagan":
			if q["bread"] > 0:
				q["bread"] -= 1
				g.Meals.feed(g, 8.0)
				g.hero.eat_t = 0.6
				g._sfx("rustle", null, -6.0)
				_pop(g, "Вкусная лепёшка", at)
			else:
				var i: int = g.hero.inv.find(g.hero.inv.filter(func(it): return it["k"] == "food" and it["id"] == "non" and not it.get("bad", false)).pop_front())
				var spare: int = g.stock_inv.find(g.stock_inv.filter(func(it): return it["k"] == "food" and it["id"] == "non" and not it.get("bad", false)).pop_front())
				if i >= 0:
					g.hero.inv.remove_at(i)
				elif spare >= 0:
					g.stock_inv.remove_at(spare)
				else:
					_pop(g, "Лепёшки нет: купи на Базаре", at)
					return
				q["bread"] = 3
				g._sfx("rustle", null, -6.0)
				_pop(g, "Положил лепёшку", at)
		"sham":
			q["lit"] = not q["lit"]
			g._sfx("ui_move", null, -6.0)
		"guldon":
			_pop(g, "Пахнет весной", at)
		"kitob":
			g._sfx("paper", null, -2.0)
			g.Cosy.page += 1
			g._lair_say(g.Cosy.SAYINGS[g.Cosy.page % g.Cosy.SAYINGS.size()])


# щелчки по посуде; true — щелчок ушёл на неё
static func click(g, lot: Dictionary, lmb: bool, rmb: bool, mouse: Vector2, screen: Vector2) -> bool:
	var took := _click(g, lot, lmb, rmb, mouse, screen)
	if took and g.foreign:      # в гостях: посуда общая, пусть хозяин увидит
		g.net.yard.op({"op": "top", "top": lot.get("top", {})})
	return took


static func _click(g, lot: Dictionary, lmb: bool, rmb: bool, mouse: Vector2, screen: Vector2) -> bool:
	if not lmb and not rmb or g.Yard.building or g.inspect != null or g.Talk.on != null or not g.Stage.on.is_empty():
		return false
	var i := strip_at(screen) if shown(g) else -1
	if i >= 0:
		var id: String = ORDER[i]
		var same: bool = hand.get("id", "") == id
		hand = {}      # что было в руке, уходит в шкаф
		if not same and stock(lot, id) > 0:
			hand = fresh_item(id)
		g._sfx("ui_move", null, -8.0)
		return true
	if shown(g) and STRIP.has_point(screen):
		return true
	var it := item_at(g, lot, mouse)
	if hand.is_empty():
		if it.is_empty():
			return false
		if not near(g, it["k"]):
			_pop(g, "Подойди ближе", foot(g, it["k"]))
		elif rmb:
			take(lot, it["k"], it["q"])
			g._sfx("rustle", null, -10.0)
		else:
			use(g, lot, it["k"], it["q"])
			g._save()
		return true
	if rmb:      # убрать в шкаф
		hand = {}
		g._sfx("ui_move", null, -8.0)
		return true
	if not it.is_empty() and near(g, it["k"]):
		var at := spot(g, lot, it["k"], int(it["q"]["s"]))
		if hand["id"] == "choynak" and it["q"]["id"] == "piala":
			pour(g, hand, it["q"], at)
			return true
		if hand["id"] == "choy" and it["q"]["id"] == "choynak":
			brew(g, it["q"], at)
			return true
	if fill(g, lot, mouse):
		return true
	var free := place_at(g, lot, mouse)
	if free.is_empty():
		return not it.is_empty()
	if not near(g, free["k"]):
		_pop(g, "Подойди ближе", foot(g, free["k"]))
	else:
		put(lot, free["k"], free["s"])
		g._sfx("stick", null, -12.0)
		g._save()
	return true


static func tick(g, dt: float) -> void:
	var lot: Dictionary = g.Yard.Burrow.lot
	if g.Yard.building:
		reset()
	if not g.foreign:
		_welcome(g, lot)
	seed_tables(lot)
	var all := []
	for k in lot.get("top", {}):
		if slots(block(lot, k)) == 0:
			continue
		var fire: bool = block(lot, k) in FIRES and not lot.get("off", {}).has(k)
		for q in lot["top"][k]:
			all.append(q)
			if fire and q["id"] == "choynak" and q["water"] == 1:
				q["heat"] += dt
				if q["heat"] >= BOIL:
					q["water"] = 2
					q["heat"] = 0.0
					g._sfx("splash", null, -10.0)
					_pop(g, "Закипел!", spot(g, lot, k, int(q["s"])))
	if not hand.is_empty():
		all.append(hand)
	for q in all:
		for key in ["warm", "steep"]:
			if q.has(key):
				q[key] = maxf(0.0, q[key] - dt)


# первый раз: стол и самовар даром и сразу стоят в логове, в сумку не попадают.
# Кому подарок раньше выдали в сумку, тому ставим оттуда же, один раз.
static func _welcome(g, lot: Dictionary) -> void:
	if lot.get("tea_put", false):
		return
	var B = g.Yard.Burrow
	var all := true
	for want in [["table_low", TABLES, [Vector2i(9, 5), Vector2i(5, 4), Vector2i(5, 1)]], ["samovar", ["samovar"], [Vector2i(10, 6), Vector2i(9, 6), Vector2i(5, 5), Vector2i(5, 2)]]]:
		if lot["blocks"].values().any(func(b): return b[0] in want[1]):
			continue
		if lot.get("tea_set", false) and g.Yard.stock(g, want[0]) <= 0:      # убрал и продал: второй раз не дарим
			continue
		all = B._place_at(g, want[0], want[2]) and all
	lot["tea_set"] = true
	if all:
		lot["tea_put"] = true
		B.rebuild()
		g._save()


# ---------- рисунок ----------

static func draw_table(c: CanvasItem, id: String, at: Vector2, turn: int, mod: Color) -> void:
	var t: Texture2D = Art.tex("table_side" if id == "table_long" and turn % 2 == 1 else id)
	var s: Vector2 = t.get_size() * K
	c.draw_texture_rect(t, Rect2((at - Vector2(s.x * 0.5, s.y)).round(), s), false, mod)


static func draw_on(g, c: CanvasItem, lot: Dictionary, k: String) -> void:
	var list: Array = on(lot, k).duplicate()
	if list.is_empty():
		return
	list.sort_custom(func(a, b): return spot(g, lot, k, a["s"]).y < spot(g, lot, k, b["s"]).y)
	var mouse: Vector2 = g.den.mouse(g)
	var hot := item_at(g, lot, mouse)
	for q in list:
		var r := rect(g, lot, k, q)
		var t := tex(q)
		r.position = r.position.round()
		if not hot.is_empty() and is_same(hot["q"], q):
			c.draw_rect(Rect2(r.position.x - 1, r.end.y - 1, r.size.x + 2, 3), Color("ffe7a8"))
		c.draw_texture_rect(t, r, false)
		if q["id"] == "sham" and q["lit"]:
			var tip := Vector2(r.get_center().x, r.position.y + 2.0)
			var w := sin(g.time * 13.0 + tip.x) * 0.8
			c.draw_circle(tip, 11.0, Color(1.0, 0.72, 0.28, 0.16))
			c.draw_circle(tip + Vector2(w * 0.5, 0), 3.2, Color("ff9a3a"))
			c.draw_circle(tip + Vector2(0, 1.2), 1.6, Color("fff2b0"))
		if float(q.get("warm", 0.0)) > 0.0 and (int(q.get("sips", 0)) > 0 or q.get("brew", false)) or q["id"] == "choynak" and int(q.get("water", 0)) == 2:
			for n in 2:
				var ph := fposmod(g.time * 0.6 + n * 0.5, 1.0)
				c.draw_circle(Vector2(r.get_center().x + sin(ph * 6.0 + n * 3.0) * 3.0, r.position.y - ph * 16.0), 1.6 + ph * 1.6, Color(1, 1, 1, 0.34 * (1.0 - ph)))


# полоса посуды внизу и вещь в руке
static func draw_hud(g, c: CanvasItem) -> void:
	if not shown(g):
		return
	var lot: Dictionary = g.Yard.Burrow.lot
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	var font := ThemeDB.fallback_font
	c.draw_rect(STRIP, Color(0.06, 0.1, 0.12, 0.92))
	c.draw_rect(STRIP, Color("8a6b55"), false, 1.5)
	for i in ORDER.size():
		var id: String = ORDER[i]
		var r := strip_box(i)
		var left := stock(lot, id)
		var lit: bool = r.has_point(mouse) or hand.get("id", "") == id
		c.draw_rect(r, Color("243e42") if lit else Color("192b31"))
		c.draw_rect(r, Color("8ed3c7") if lit else Color("385758"), false, 1.0)
		var t := tex(fresh_item(id))
		var s: Vector2 = t.get_size() * 2.0
		c.draw_texture_rect(t, Rect2((r.get_center() - s * 0.5 - Vector2(0, 2)).round(), s), false, Color.WHITE if left > 0 else Color(0.35, 0.38, 0.4))
		c.draw_string(font, r.position + Vector2(r.size.x - 14, r.size.y - 4), str(maxi(left, 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fff0d4"))
	var word := ""
	var i := strip_at(mouse)
	var it := item_at(g, lot, g.den.mouse(g))
	if i >= 0:
		word = "%s: в шкафу %d   ·   ЛКМ взять" % [NAMES[ORDER[i]], maxi(stock(lot, ORDER[i]), 0)]
	elif not hand.is_empty():
		word = describe(hand) + "   ·   " + String({"choynak": "ЛКМ поставить, налить, набрать воды", "choy": "ЛКМ по чайнику — заварить"}.get(hand["id"], "ЛКМ поставить на стол")) + "   ·   ПКМ в шкаф"
	elif not it.is_empty():
		word = describe(it["q"]) + "   ·   ЛКМ пользоваться   ·   ПКМ взять"
	else:
		var n := score(lot)
		word = "Дома уютно: после сна +1 сердце" if n >= NEED else "Уют дома %d из %d" % [n, NEED]
	c.draw_string_outline(font, Vector2(0, STRIP.position.y - 10), word, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 17, 5, Color("1b1014"))
	c.draw_string(font, Vector2(0, STRIP.position.y - 10), word, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 17, Color("ffe7a8"))
	if not hand.is_empty():
		var t := tex(hand)
		var s: Vector2 = t.get_size() * 2.0
		c.draw_texture_rect(t, Rect2(mouse - s * 0.5, s), false)
