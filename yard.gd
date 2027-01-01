extends RefCounted
# Свой участок. В каждом месте города продаются два: дверь с вывеской «Продаётся». Внутри своя карта (houses.gd, вид «mine»):
# готовая лавка (shop.gd) и строитель у ворот. Он ставит готовые постройки: estate.gd. B на участке открывает разговор с ним.
# В логове B — расстановка по клеткам: ЛКМ поставить, ПКМ убрать, колесо или Q выбрать деталь, цифры — разделы.
# Материал носишь на себе, осёл и конь берут больше. Дошёл до двора или до дома — он на складе; поймали — пропал.
const TS := 48.0
const Pix := preload("res://pix.gd")
const B := preload("res://blocks.gd")
const Places := preload("res://places.gd")
const Shop := preload("res://shop.gd")
const Talk := preload("res://talk.gd")
const Stead := preload("res://stead.gd")
const Turns := preload("res://turns.gd")        # разворот вещей
const Tableware := preload("res://tableware.gd")
const Land := preload("res://land.gd")
const Burrow := preload("res://burrow.gd")
const Market := preload("res://market.gd")
const Estate := preload("res://estate.gd")
const Wing := preload("res://wing.gd")
const Ore := preload("res://ore.gd")
const Smelt := preload("res://smelt.gd")
const Ferma := preload("res://ferma.gd")
const FIX := 3                # монет за сломанное: то же, что берёт строитель
const GATE := Vector2i(12, 14)            # проход у ворот две клетки, его застраивать нельзя
const PER_CELL := 2
const PRICE := {"village": 600, "slums": 600, "oldgrave": 630, "craft": 780, "mahalla": 780, "home": 780, "caravan": 870, "koksaray": 840, "observatory": 870, "gur": 930,
	"shahizinda": 930, "bibi": 990, "rich": 1080, "registan": 1140, "bazaar": 1170}      # на первый дом копят несколько вылазок; тайник без сундуков вмещает 1500 (BANK_BASE)
const CARRY := 128                        # столько каждого материала на себе: целая стопка
const BEASTS := {"donkey": 20, "horse": 34, "camel": 44}

static var lots: Array = []               # свои дворы: {id, cell, blocks, floors, shop, dog}
static var shared := false                # вдвоём: двор на двоих, решает хозяин города
static var wards := {}                    # склад друга ждёт его по имени
static var res := none()                      # склад: общий на все дворы и логово
static var picks := 5                     # отмычки: picks.gd
static var pick_lv := 0
static var pick_wear := 0                # сколько замков взяла та, что в руке
static var crates := {}                   # что уже своё и стоит даром: вид -> сколько (вещи из старого логова)
static var gift := false                 # первый участок даром: вору, у которого было обжитое логово
static var bag := {}                      # что вор несёт сейчас
static var building := false
static var tab := 0
static var pick := 0
static var roofed := {}                   # закрытые клетки: крыша над ними
static var mended := 0.0
static var hot := Vector2i(-1, -1)


static func none() -> Dictionary:
	var out := {"wood": 0, "clay": 0, "brick": 0, "stone": 0}
	for r in Ore.ALL:
		out[r] = 0
	return out


static func fresh() -> void:
	lots = []
	res = none()
	bag = {}
	crates = {}
	gift = false
	picks = 5
	pick_lv = 0
	pick_wear = 0
	shared = false
	wards = {}
	building = false
	Market.fresh()
	Burrow.fresh()


static func data() -> Dictionary:
	return {"lots": lots, "res": res, "crates": crates, "gift": gift, "picks": picks, "pick_lv": pick_lv, "pick_wear": pick_wear, "shared": shared, "wards": wards, "wait": Market.wait, "base": Burrow.data()}


static func restore(d) -> void:
	fresh()
	if not d is Dictionary:
		return
	picks = clampi(int(d.get("picks", 0)), 0 if d.has("pick_lv") else 5, 999)      # до 26.12 отмычка была бесконечной
	pick_lv = clampi(int(d.get("pick_lv", 0)), 0, 2)
	pick_wear = maxi(0, int(d.get("pick_wear", 0)))
	gift = bool(d.get("gift", false))
	if d.get("res") is Dictionary:
		for r in res:
			res[r] = maxi(0, int(d["res"].get(r, 0)))
	if d.get("crates") is Dictionary:
		for id in d["crates"]:
			if B.LIST.has(String(id)) and int(d["crates"][id]) > 0:
				crates[String(id)] = mini(int(d["crates"][id]), 99)
	shared = bool(d.get("shared", false))
	for n in d.get("wards", {}):
		if d["wards"][n] is Dictionary:
			wards[String(n)] = d["wards"][n]
	for l in d.get("lots", []):
		var lot := clean(l)
		if not lot.is_empty():
			if Estate.old(l):
				Estate.spare(l, lot)
			lots.append(lot)
	Market.restore(d.get("wait"))
	Burrow.restore(d.get("base"))
	if not d.has("base"):
		Burrow.take_home(lots, crates)
	Burrow.news += Estate.spared
	Estate.spared = 0


# двор из сохранения или из письма друга: всё лишнее и битое отбрасываем. Пусто — это не двор
static func clean(l) -> Dictionary:
	if not l is Dictionary or not l.get("id") is String or not PRICE.has(String(l.get("cell", ""))) or not l.get("blocks", {}) is Dictionary or not l.get("floors", {}) is Dictionary:
		return {}
	var lot := make(String(l["id"]).left(24), String(l["cell"]), String(l.get("own", "")).left(56))
	if Estate.old(l):      # участок с пустырём: теперь это комнаты
		lot["dog"] = clampi(int(l.get("dog", 0)), 0, 3)
		lot["shop"] = Shop.restore(l.get("shop", null))
		Estate.renew(lot, l)
		Shop.fill(lot)
		lot["boxes"] = load("res://coffer.gd").clean(l.get("boxes"), lot["blocks"])
		return lot
	lot["land"] = Land.clean(l.get("land"))
	lot["lvl"] = Estate.level(l)
	for id in Wing.ROOMS:
		if id in lot["land"]:
			lot["big"][id] = Estate.size(l, id)
	for k in l.get("blocks", {}):
		var b = l["blocks"][k]
		if b is Array and b.size() == 2 and String(b[0]) != "sign" and B.LIST.has(String(b[0])) and Land.owns(lot, cell(String(k))) and lot["blocks"].size() < 1600:
			lot["blocks"][key(cell(String(k)))] = [String(b[0]), clampi(int(b[1]), 0, int(B.LIST[String(b[0])]["hp"]))]
	for k in l.get("floors", {}):
		if B.FLOORS.has(String(l["floors"][k])) and Land.owns(lot, cell(String(k))):
			lot["floors"][key(cell(String(k)))] = String(l["floors"][k])
	for k in l.get("beds", {}):
		if whole(lot, String(k)) and lot["blocks"][String(k)][0] in ["bed", "arable", "vine", "orch"]:
			lot["beds"][String(k)] = Stead.clean_bed(l["beds"][k])
	lot["dog"] = clampi(int(l.get("dog", 0)), 0, 3)
	lot["shop"] = Shop.restore(l.get("shop", null))
	lot["boxes"] = load("res://coffer.gd").clean(l.get("boxes"), lot["blocks"])
	lot["turns"] = Turns.clean(l.get("turns"), lot["blocks"])
	# что игрок обустроил сам и что убрал в запас
	for q in (l["mine"] if l.get("mine") is Array else []):
		if String(q) in Ferma.ROOMS and not String(q) in lot["mine"]:
			lot["mine"].append(String(q))
	if l.get("stock") is Dictionary:
		for q in l["stock"]:
			if Ferma.known(str(q)) and int(l["stock"][q]) > 0:
				lot["stock"][str(q)] = mini(int(l["stock"][q]), 999)
	if l.has("herd"):      # кто живёт в комнате животных: видит друг
		lot["herd"] = load("res://zoo.gd").clean(load("res://herd.gd").KIND, l["herd"], 12)
	Estate.clean(lot, l)
	if not (l.get("shop") is Dictionary and l["shop"].get("show") is Dictionary):      # запись до мест на витрине
		Shop.fill(lot)
	Shop.settle(lot)
	return lot


static func make(id: String, c: String, own := "") -> Dictionary:
	return {"mine": [], "stock": {}, "id": id, "cell": c, "own": own, "land": [Land.START], "big": {}, "blocks": {}, "floors": {}, "beds": {}, "dog": 0, "boxes": {}, "shop": Shop.fresh(), "lvl": 0, "adds": [], "work": {}}


static func lot_of(id: String) -> Dictionary:
	for l in lots:
		if l["id"] == id:
			return l
	return {}


# двор, где вор сейчас
static func here(g) -> Dictionary:
	if g.mode == "lair":
		return Burrow.lot
	return lot_of(g.houses.home["id"]) if g.houses.on and g.houses.home.get("kind", "") == "mine" else {}


# сколько дворов можно держать: Зулмат-бека нет, запрещать некому
static func limit(g) -> int:
	return 32 if String(g.story.get("ending", "")) != "" or g._story_seen("end_road") or g._story_seen("end_throne") else 1


# ---------- двери на улице ----------

# два двора на место: из простых домов, порядок по зерну двери, чтобы у всех игроков он был один
static func mark(g, doors: Array) -> void:
	var by := {}
	for d in doors:
		if d["site"].is_empty() and d["kind"] in ["poor", "upper"]:
			if not by.has(d["cell"]):
				by[d["cell"]] = []
			by[d["cell"]].append(d)
	for c in by:
		var list: Array = by[c]
		list.sort_custom(func(a, b): return hash(a["id"] + "yard") < hash(b["id"] + "yard"))
		for d in list.slice(0, PER_CELL):
			d["was"] = d["kind"]
			d["kind"] = "mine"
	claim(doors)


# купленный двор остаётся двором, даже если карта сдвинула порядок
static func claim(doors: Array) -> void:
	for l in lots:
		for d in doors:
			if d["id"] == l["id"] and d["kind"] != "mine":
				d["was"] = d.get("was", d["kind"])
				d["kind"] = "mine"


static func own(g) -> Array:
	return lots.filter(func(l): return g.net.yard.mine(g, l))


static func label(d: Dictionary, g) -> String:
	var lot := lot_of(d["id"])
	if not lot.is_empty():
		return "Войти: своя лавка" if g == null or lot["own"] == g.net.yard.me() or shared else "Войти: лавка, хозяин %s" % (lot["own"] if lot["own"] != "" else g.net.friend_name)
	if g != null and g.Lavka.locked(g):
		return g.Lavka.label(g, d)
	if g != null and own(g).is_empty() and ask(d["cell"]) > 0:
		return "Место под лоток: %d монет" % Market.cost(d["cell"])
	return "Лавка: %d монет" % cost(d["cell"]) if ask(d["cell"]) > 0 else "Лавка твоя за старое логово: войди и забери"


static func cost(cell: String) -> int:
	return int(PRICE.get(cell, 280))


# чужой пустырь: предложить купить. true — внутрь не пускать
static func ask(cell: String) -> int:
	return 0 if gift and lots.is_empty() else cost(cell)


static func offer(g, d: Dictionary) -> bool:
	if not lot_of(d["id"]).is_empty():
		if not g.houses._chasers(g).is_empty():
			g._say("Погоня! Не веди её к своему двору.", 3.0)
			return true
		return false
	if g.Lavka.locked(g):
		return g.Lavka.offer(g, d)
	var name: String = g.DTEXT[d["cell"]]["name"] if g.DTEXT.has(d["cell"]) else ""
	var opts := [{"t": "Забрать лавку за старое логово" if ask(d["cell"]) == 0 else "Купить лавку", "sub": "%d" % ask(d["cell"]), "act": func(): return _buy(g, d)}, {"t": "Уйти", "act": func(): return ""}]
	if own(g).is_empty() and ask(d["cell"]) > 0:
		opts.push_front({"t": "Поставить лоток под навесом", "sub": "%d" % Market.cost(d["cell"]), "act": func(): return _buy(g, d, true)})
	var have_lots: Array = lots.filter(func(l): return l["own"] == g.net.yard.me())
	if have_lots.size() >= limit(g):
		var old: Dictionary = have_lots[0]
		opts[0] = {"t": "Переехать сюда, старую лавку продать", "sub": "%d" % maxi(0, cost(d["cell"]) - Market.worth(old) / 2), "act": func(): return _move(g, d, old)}
	var words := "Место «%s». Хочешь дёшево, бери пустую комнату с лотком, расширишь потом. Есть монеты, бери сразу с лавкой. %s" if opts.size() > 2 else "Земля с готовой лавкой, место «%s». Клади товар и торгуй, а строитель у ворот расширит её за монеты и материал. %s"
	Talk.open(g, null, "Маклер Собир", "merchant", words % [name, Shop.place_says(d["cell"])], opts)
	Talk.on["purse"] = func(): return have(g, "coins")
	return true


static func _pay(g, n: int) -> bool:
	if have(g, "coins") < n:
		return false
	var from: int = mini(g.hero.coins, n)
	g._pay(from)
	if g.net.den.on(g):
		g.own_purse -= n - from       # вдвоём каждый платит своими
	else:
		g.bank -= n - from
	g._sfx("coins", null, 0.0)
	return true


static func _buy(g, d: Dictionary, stall := false) -> String:
	var sum := Market.cost(d["cell"]) if stall else ask(d["cell"])
	if not lot_of(d["id"]).is_empty():
		return "Опоздал: эту лавку только что купили."
	if not _pay(g, sum):
		return "Не хватает: беру и из сумки, и из твоего тайника."
	g.net.yard.bought[d["id"]] = {"price": sum}
	var lot := make(d["id"], d["cell"], g.net.yard.me())
	lots.append(Market.set_up(lot) if stall else ready(lot))
	gift = false
	var brought := Market.flush(g)
	g._say(("Лоток твой! " if stall else "Лавка твоя! ") + ("Вещи из дома уже здесь: %d. E у прилавка, цены и выручка там же." % brought if brought > 0 else "Подойди к прилавку, нажми E и выложи товар. Строитель у ворот скажет, что можно улучшить."), 6.0)
	g._save()
	return ""


# купленный дом — уже лавка: стены, четыре прилавка, касса и вывеска стоят
static func ready(lot: Dictionary) -> Dictionary:
	Estate.lay(lot, "shop")
	return lot


static func _move(g, d: Dictionary, old: Dictionary) -> String:
	if not lot_of(d["id"]).is_empty():
		return "Опоздал: эту лавку только что купили."
	if not _pay(g, maxi(0, cost(d["cell"]) - Market.worth(old) / 2)):
		return "Не хватает: беру и из сумки, и из твоего тайника."
	# что строил сам по клеткам, разбирается: половина материала возвращается. Готовые постройки ставят и на новом месте
	var self_made: bool = int(old.get("lvl", 0)) == 0 and not old.get("stall", false)
	if self_made:
		for k in old["blocks"]:
			for r in B.LIST[old["blocks"][k][0]]["cost"]:
				gain(g, r, int(B.LIST[old["blocks"][k][0]]["cost"][r]) / 2)
	for k in old["blocks"]:
		g.Orchard.saved(old, k)      # деревья выкопал с корнем
	var fresh_lot := make(d["id"], d["cell"], old["own"])
	fresh_lot["shop"] = old["shop"]
	fresh_lot["dog"] = old["dog"]
	ready(fresh_lot)
	for id in Estate.LIST:      # LIST стоит по порядку: сначала комната, потом её шаги
		if id != "shop" and Estate.has(old, id):
			Estate.set_up(g, fresh_lot, id)
	fresh_lot["work"] = old.get("work", {})
	Shop.settle(fresh_lot)
	if has(old, "trough") and not has(fresh_lot, "trough"):
		crates["trough"] = mini(99, int(crates.get("trough", 0)) + 1)      # кормушку увозит с собой: ставится даром
	g.net.yard.bought[d["id"]] = {"price": maxi(0, cost(d["cell"]) - Market.worth(old) / 2), "old": old, "shop": old["shop"]}
	lots[lots.find(old)] = fresh_lot
	g._say("Переехал. Товар, касса, люди и постройки с тобой.", 6.0)
	g._save()
	return ""


# вывеска над дверью
static func draw_door(g, c: CanvasItem, d: Dictionary, foot: Vector2) -> void:
	var lot := lot_of(d["id"])
	var at := foot + Vector2(0, -92)
	if lot.is_empty() and g.Lavka.locked(g):
		for k in 2:      # заколочено досками крест-накрест
			c.draw_line(foot + Vector2(-24, -62 + k * 40), foot + Vector2(24, -22 - k * 40), Color("2a1420"), 9.0)
			c.draw_line(foot + Vector2(-24, -62 + k * 40), foot + Vector2(24, -22 - k * 40), Color("8a5a34"), 5.0)
		return
	if lot.is_empty():
		c.draw_rect(Rect2(at + Vector2(-42, -12), Vector2(84, 22)), Color("3a2418"))
		c.draw_rect(Rect2(at + Vector2(-40, -10), Vector2(80, 18)), Color("d9b06a"))
		c.draw_string(ThemeDB.fallback_font, at + Vector2(-37, 4), "Продаётся", HORIZONTAL_ALIGNMENT_CENTER, 74, 13, Color("4a2414"))
		return
	B.spr(c, "sign", foot + Vector2(34, 2))
	if Shop.stage(lot) > 0 and g._is_day():
		# полосатый навес: лавка открыта
		for k in 6:
			c.draw_rect(Rect2(foot + Vector2(-33 + k * 11, -96 + absf(k - 2.5) * 0.0), Vector2(11, 20)), Color("a8283c") if k % 2 == 0 else Color("f4e6c0"))
		c.draw_rect(Rect2(foot + Vector2(-33, -98), Vector2(66, 3)), Color("6a3b30"))


# ---------- материал ----------

static func cap(g) -> int:
	var n := CARRY
	for a in g.hero.pets:
		n += int(BEASTS.get(a["kind"], 0))
	return n


# сколько ещё этого материала влезет
static func free_for(g, r: String) -> int:
	return maxi(0, cap(g) - g.Pouch.carried(g, r))


static func load_n() -> int:
	var n := 0
	for r in bag:
		n += int(bag[r])
	return n


# добыл в городе: на себя, сколько влезет. Вернёт, сколько взял
static func grab(g, r: String, n: int, at := Vector2.INF) -> int:
	var got := clampi(free_for(g, r), 0, n)
	if got <= 0:
		g._float("Больше не унести: %d" % cap(g), g.hero.pos + Vector2(-60, -110), Color("ffb07a"))
		return 0
	if r == "iron":
		g.smithy.bag += got
	else:
		bag[r] = int(bag.get(r, 0)) + got
	Smelt.hint(g, r)
	g._float("+%d %s" % [got, B.RES[r]], (g.hero.pos if at == Vector2.INF else at) + Vector2(-30, -100), B.TINT[r])
	return got


static func gain(g, r: String, n: int) -> void:
	if r == "coins":
		# в тайник, сколько влезет, остальное на руки
		var fit := clampi(g._bank_cap() - g.bank, 0, n) if g.mode == "play" else n
		g.bank += fit
		g.hero.coins += n - fit
	elif r == "iron":
		g.smithy.iron += n
	else:
		res[r] = int(res.get(r, 0)) + n


static func have(g, r: String) -> int:
	if r == "coins":
		return g.hero.coins + (g.own_purse if g.net.den.on(g) else g.bank)
	return g.Pouch.have(g, r)


static func can(g, need: Dictionary) -> bool:
	for r in need:
		if have(g, r) < int(need[r]):
			return false
	return true


static func spend(g, need: Dictionary) -> void:
	for r in need:
		if r == "coins":
			_pay(g, int(need[r]))
		else:
			g.Pouch.pay(g, r, int(need[r]))


# донёс: всё с плеч на склад
static func unload(g, say := true) -> void:
	var n := load_n()
	if n <= 0 and g.smithy.bag <= 0:
		return
	for r in bag:
		res[r] = int(res.get(r, 0)) + int(bag[r])
	bag = {}
	g.smithy.iron += g.smithy.bag
	g.smithy.bag = 0
	if say:
		g._say("Материал на складе: %s." % stock_text(g), 4.0)


static func drop_all() -> void:
	bag = {}
	building = false


static func stock_text(g) -> String:
	return "дерево %d, глина %d, кирпич %d, камень %d, железо %d" % [have(g, "wood"), have(g, "clay"), have(g, "brick"), have(g, "stone"), have(g, "iron")]


# ---------- карта двора ----------

static func org(g) -> Vector2i:
	if g.mode == "lair":
		return Burrow.ORG
	return Wing.ORG


static func key(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


static func cell(k: String) -> Vector2i:
	return Vector2i(int(k.get_slice(",", 0)), int(k.get_slice(",", 1)))


static func foot(g, c: Vector2i) -> Vector2:
	return (Vector2(org(g) + c) + Vector2(0.5, 1.0)) * TS


static func whole(lot: Dictionary, k: String) -> bool:
	return lot["blocks"].has(k) and int(lot["blocks"][k][1]) > 0


static func inside(lot: Dictionary, c: Vector2i) -> bool:
	if lot["id"] == "lair":
		return Burrow.open(c)
	return Land.owns(lot, c)


static func gate(c: Vector2i) -> bool:
	return c.x >= GATE.x and c.x <= GATE.x + 1 and c.y >= GATE.y - 1


# расставить всё, что построено. Зовётся на входе и после каждой перемены
static func rebuild(g, light := true) -> void:
	if g.mode == "lair":
		Burrow.rebuild()
		return
	var lot := here(g)
	if lot.is_empty():
		return
	if g.houses.plan.made != Wing.mark(lot):      # открыли комнату или расширили, своими руками или у друга
		g.houses.redraw(g)
		return
	var plan = g.houses.plan
	var o := org(g)
	g.props = g.props.filter(func(p): return not p.has("block"))
	g.lamps = g.lamps.filter(func(l): return l.w != 0.77)
	for y in Wing.SIZE.y:
		for x in Wing.SIZE.x:
			var q := Vector2i(x, y) + Land.MIN
			var my := Land.owns(lot, q)
			plan.grid[o.y + q.y][o.x + q.x] = 1 if my else 0      # за межой бурьян: туда не ходят, пока не купил
			plan.astar.set_point_solid(o + q, not my)
	Estate.site(g, lot)
	for k in lot["blocks"]:
		var c := cell(k)
		var id: String = lot["blocks"][k][0]
		var d: Dictionary = B.LIST[id]
		var alive := whole(lot, k)
		if alive and id in ["horn", "kazan", "tandir"]:
			g.lamps.append(Vector4(foot(g, c).x, foot(g, c).y - 30.0, 230.0, 0.77))
		var p := {"name": "block", "block": k, "id": id, "pos": foot(g, c) - Vector2(0, 2), "cols": [], "los": false, "kind": "deco", "taken": false, "t": 0.0, "label": ""}
		if alive and d.get("solid", false):
			plan.astar.set_point_solid(o + c, true)
			if d.get("wall", false):
				plan.grid[o.y + c.y][o.x + c.x] = 0
			else:
				p["cols"] = [[Vector2(0, -20), 21.0]]
		p["draw"] = func(cv, q): _draw_block(g, cv, q)
		if alive and id == "lamp":
			g.lamps.append(Vector4(p["pos"].x, p["pos"].y - 20.0, 300.0, 0.77))
			p["glow"] = func(): return [p["pos"] + Vector2(0, -50), 250.0, 0.3 + 0.7 * (1.0 - g.air.sun), Color(1.0, 0.78, 0.45)]
		if alive:
			_use(g, lot, p, id)
		elif g.net.yard.mine(g, lot):
			p["kind"] = "use"
			p["label"] = "Сломано: %s. Починить за %d" % [String(d["name"]).get_slice(":", 0).to_lower(), FIX]
			p["use"] = func(gm, _q): fix(gm, lot, k)
		g.props.append(p)
	g.props += Stead.extras(g, lot)
	roofed = closed(lot)
	if light:
		g._bake_light()


static func _use(g, lot: Dictionary, p: Dictionary, id: String) -> void:
	if not g.net.yard.mine(g, lot):
		if id in ["counter", "shelf"]:
			p["kind"] = "use"
			p["label"] = "Купить" if g._is_day() else "Стянуть с прилавка"
			p["use"] = func(gm, _q): gm.net.yard.counter(gm, lot)
		return
	match id:
		"counter", "shelf":
			p["kind"] = "use"
			p["label"] = "Разложить товар" if Shop.all_at_once(lot) else "Прилавок: товар и цена"
			p["use"] = func(gm, _q): Shop.counter(gm, lot, p["block"])
		"till":
			p["kind"] = "use"
			p["label"] = "Касса: %d" % int(lot["shop"]["till"])
			p["use"] = func(gm, _q):
				if int(lot["shop"]["till"]) > 0:
					Shop.cash(gm, lot)
				else:
					Shop.menu(gm, lot)
		"chest":
			p["kind"] = "use"
			p["label"] = "Открыть сундук"
			p["use"] = func(gm, _q):
				gm.pause.Coffer.open(gm, lot, String(p["block"]))
		"cellar":
			p["kind"] = "use"
			p["label"] = "Спуститься в логово"
			p["use"] = func(gm, _q): down(gm)
		"kennel":
			p["kind"] = "use"
			p["label"] = "Забрать пса" if int(lot["dog"]) > 0 else "Посадить пса сторожить"
			p["use"] = func(gm, _q): dog(gm, lot)


# пёс из загона или тот, что идёт следом
static func dog(g, lot: Dictionary) -> void:
	if int(lot["dog"]) > 0:
		g.hero.pets.append({"kind": "dog", "owner": "", "hid": -1, "lv": int(lot["dog"]), "own": true, "mine": true, "with": true, "pos": g.hero.pos})
		lot["dog"] = 0
	else:
		for list in [g.hero.pets, g.pen]:
			for a in list:
				if a["kind"] == "dog" and int(lot["dog"]) == 0:
					lot["dog"] = clampi(int(a.get("lv", 1)), 1, 3)
					list.erase(a)
					break
		if int(lot["dog"]) == 0:
			g._say("Пса нет ни рядом, ни в загоне.", 3.0)
			return
		g._sfx("bark", null, 0.0)
		g._say("Пёс сторожит двор: воры обходят его стороной.", 4.0)
	rebuild(g, false)
	g._save()


static func down(g) -> void:
	if not here(g).is_empty() and not g.houses._chasers(g).is_empty():
		return
	g.houses.leave(g, Vector2.INF, true)
	g.go_home(true)


# какие клетки закрыты стенами со всех сторон: туда с улицы не попасть, минуя дверь
static func closed(lot: Dictionary) -> Dictionary:
	var open := {}
	var todo := [Vector2i(GATE.x, GATE.y)]
	open[key(todo[0])] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			var k := key(n)
			if not inside(lot, n) or open.has(k) or whole(lot, k) and B.LIST[lot["blocks"][k][0]].get("wall", false):
				continue
			open[k] = true
			todo.append(n)
	var out := {}
	for c: Vector2i in Land.cells(lot):
		var k := key(c)
		if not open.has(k) and not (whole(lot, k) and B.LIST[lot["blocks"][k][0]].get("wall", false)):
			out[k] = true
	return out


static func has(lot: Dictionary, id: String) -> bool:
	return count(lot, id) > 0


static func count(lot: Dictionary, id: String) -> int:
	var n := 0
	for k in lot["blocks"]:
		if lot["blocks"][k][0] == id and int(lot["blocks"][k][1]) > 0:
			n += 1
	return n


# вошёл
static func enter(g) -> void:
	building = false
	Ferma.off()
	rebuild(g, false)
	if not g.net.yard.mine(g, here(g)):
		g.net.yard.swiped = []
		return
	g.Pouch.home(g)          # донёс до своей земли: записано, но лежит по-прежнему в сумке. На склад только сам (сундук, погреб)
	Shop.arrive(g, here(g))
	Land.hand(g, here(g))
	Estate.people(g, here(g))


# ---------- стройка ----------

static func tabs() -> Array:
	return Burrow.TABS


static var owned := {}           # вещи, что есть: вид -> сколько. Обновляет look()
static var last := ""            # последняя выбранная: кончилась — ещё видна, чтобы под рукой не оказалась чужая


# что лежит в сумке и в сундуках
static func look(g) -> void:
	owned = {}
	for id in g.Pouch.Hoard.kinds():
		var n: int = stock(g, id)
		if n > 0:
			owned[id] = n


# что видно в разделе: стены, полы и комнаты всегда, вещи — только те, что скрафтил или украл
static func shelf(i := -1) -> Array:
	var Hoard = load("res://hoard.gd")
	return tabs()[(tab if i < 0 else i) % tabs().size()][1].filter(func(id): return owned.has(id) or id == last or not Hoard.is_thing(id))


static func chosen() -> String:
	var list := shelf()
	return "" if list.is_empty() else list[pick % list.size()]


# открыть раздел, где лежит эта вещь, и выбрать её
static func show(id: String) -> void:
	for i in tabs().size():
		if id in tabs()[i][1]:
			tab = i
			last = id
			pick = maxi(0, shelf().find(id))


# вещь для логова не строят из материала: нет её — и ставить нечего
static func only_own(lot: Dictionary, id: String) -> bool:
	return lot.get("id", "") == "lair" and load("res://hoard.gd").is_thing(id)


static func aim_cell(g) -> Vector2i:
	var at: Vector2 = g.inp.get("aim", g.hero.pos) if g.mode != "lair" else Burrow.pointer(g)
	return Vector2i((at / TS).floor()) - org(g)


# что изменится: список [вид, клетка, пол ли]
static func ghost(c: Vector2i, id: String) -> Array:
	if B.KITS.has(id):
		var off := c - Vector2i(int(B.KITS[id]["w"]) / 2, int(B.KITS[id]["h"]) / 2)
		var out := []
		for q in B.kit_floor(id):
			out.append([q[0], off + Vector2i(q[1], q[2]), true])
		for q in B.kit_cells(id):
			out.append([q[0], off + Vector2i(q[1], q[2]), false])
		return out
	return [[id, Burrow.Furnish.snap(c, id), B.FLOORS.has(id)]]


# сколько таких деталей уже своих: украденная мебель и вещи из старого логова ставятся даром
static func stock(g, id: String) -> int:
	return g.Pouch.Hoard.all(g, id)


static func _use_stock(g, id: String) -> bool:
	return g.Pouch.Hoard.spend(g, id)


# что спросят за список деталей
static func bill(g, list: Array) -> Dictionary:
	var need := {}
	var left := {}
	for q in list:
		if not left.has(q[0]):
			left[q[0]] = stock(g, q[0])
		if left[q[0]] > 0:
			left[q[0]] -= 1
		else:
			B._add(need, (B.FLOORS if q[2] else B.LIST)[q[0]]["cost"])
	return need


static func fits(g, lot: Dictionary, q: Array) -> bool:
	if lot["id"] == "lair":
		return Burrow.fits(g, q)
	var c: Vector2i = q[1]
	if not inside(lot, c) or (gate(c) or Wing.clear(lot, c)) and not q[2]:
		return false
	var k := key(c)
	if q[2]:
		return lot["floors"].get(k, "") != q[0]
	if lot["blocks"].has(k):
		return false
	if B.LIST[q[0]].get("one", false) and lot["blocks"].values().any(func(b): return b[0] == q[0]):
		return false
	if B.LIST[q[0]].get("solid", false):
		for man in [g.hero] + g.enemies:
			if Rect2(foot(g, c) - Vector2(24, 48), Vector2(48, 48)).grow(13.0).has_point(man.pos):
				return false
	return true


static func put(g, lot: Dictionary, c: Vector2i, id: String) -> bool:
	var k := key(c)
	# сломанное: починить за половину
	if B.LIST.has(id) and lot["blocks"].has(k) and int(lot["blocks"][k][1]) < int(B.LIST[lot["blocks"][k][0]]["hp"]):
		return mend(g, lot, k)
	if id == "":
		return false
	if only_own(lot, id) and stock(g, id) <= 0:
		g._float("Сделай на верстаке" + (" или укради" if g.FURN.has(id) else ""), foot(g, c) + Vector2(-90, -60), Color("ffb07a"))
		return false
	var list := ghost(c, id).filter(func(q): return fits(g, lot, q))
	if list.is_empty() and id in Burrow.Gears.BY_WALL and not lot["blocks"].has(k):
		g._float("Ставь у дальней стены комнаты", foot(g, c) + Vector2(-90, -60), Color("ffb07a"))
	if list.is_empty() or B.KITS.has(id) and list.any(func(q): return not inside(lot, q[1])):
		return false
	if B.KITS.has(id) and list.filter(func(q): return not q[2]).size() < B.kit_cells(id).size():
		g._float("Тут тесно", foot(g, c) + Vector2(-30, -60), Color("ffb07a"))
		return false
	if id == "cart":      # не деталь, а вещь на рельсах
		_use_stock(g, id)
		Burrow.Gears.Rails.put(g, c)
		g._save()
		return true
	var need := bill(g, list)
	if not can(g, need):
		g._float("Не хватает: " + lack(g, need), foot(g, c) + Vector2(-60, -60), Color("ffb07a"))
		return false
	spend(g, need)
	for q in list:
		_use_stock(g, q[0])
		if q[2]:
			lot["floors"][key(q[1])] = q[0]
		else:
			lot["blocks"][key(q[1])] = [q[0], int(B.LIST[q[0]]["hp"])]
			Turns.mark(lot, key(q[1]), Turns.held(q[0]))
	if g.mode == "lair":
		g._sfx("thud", null, -4.0)
		Burrow._spray(foot(g, c), 5)
	else:
		g._sfx("thud", foot(g, c), -4.0)
		g.juice.dust(foot(g, c), 5)
	rebuild(g)
	return true


static func lack(g, need: Dictionary) -> String:
	var out := []
	for r in need:
		if have(g, r) < int(need[r]):
			out.append("%s %d" % [B.RES[r], int(need[r]) - have(g, r)])
	return ", ".join(out)


# E у сломанного: чиним на месте за монеты, без разговора со строителем
static func fix(g, lot: Dictionary, k: String) -> bool:
	if whole(lot, k) or not lot["blocks"].has(k):
		return false
	if not _pay(g, FIX):
		g._say("Починка стоит %d монет." % FIX, 3.0)
		return false
	var id: String = lot["blocks"][k][0]
	lot["blocks"][k][1] = int(B.LIST[id]["hp"])
	g._sfx("anvil", foot(g, cell(k)), -8.0)
	g._say("Починил: %s." % String(B.LIST[id]["name"]).get_slice(":", 0).to_lower(), 3.0)
	rebuild(g)
	g._save()
	return true


static func mend(g, lot: Dictionary, k: String) -> bool:
	var id: String = lot["blocks"][k][0]
	var need := {}
	for r in B.LIST[id]["cost"]:
		need[r] = maxi(1, int(B.LIST[id]["cost"][r]) / 2)
	if not can(g, need):
		g._float("Не хватает: " + lack(g, need), foot(g, cell(k)) + Vector2(-60, -60), Color("ffb07a"))
		return false
	spend(g, need)
	lot["blocks"][k][1] = int(B.LIST[id]["hp"])
	g._sfx("anvil", foot(g, cell(k)), -8.0)
	rebuild(g)
	return true


# разобрать: материал возвращается целиком, от сломанного ничего
static func take(g, lot: Dictionary, c: Vector2i) -> bool:
	var k := key(c)
	if lot["id"] == "lair" and not Burrow.Gears.Rails.at(k).is_empty():      # сперва вагонетка, потом рельс
		Burrow.Gears.Rails.lift(g, Burrow.Gears.Rails.at(k))
		g._sfx("stick", null, -4.0)
		return true
	if lot["id"] == "lair" and not lot["blocks"].has(k) and Burrow.Furnish.under(lot, c) != "":
		k = Burrow.Furnish.under(lot, c)      # картина на стене
	if lot["blocks"].has(k):
		var b: Array = lot["blocks"][k]
		var no: String = Stead.keeps(g, lot, b[0])
		if no != "":
			g._float(no, foot(g, c) + Vector2(-70, -60), Color("ffb07a"))
			return false
		if load("res://coffer.gd").full(lot, k):
			g._float("Сперва освободи сундук", foot(g, c) + Vector2(-80, -60), Color("ffb07a"))
			return false
		if (B.LIST[b[0]].get("furn", false) or only_own(lot, b[0])) and int(b[1]) < int(B.LIST[b[0]]["hp"]):
			g._float("Сперва почини", foot(g, c) + Vector2(-50, -60), Color("ffb07a"))
			return false
		if lot["id"] == "lair":
			Burrow.Gears.empty(g, k)
		Stead.gone(lot, k)
		lot.get("off", {}).erase(k)
		lot.get("turns", {}).erase(k)
		lot.get("top", {}).erase(k)
		if b[0] == "kennel" and int(lot["dog"]) > 0:
			dog(g, lot)
		if B.LIST[b[0]].get("furn", false) or only_own(lot, b[0]):
			g.Pouch.Hoard.add(g, b[0])      # вещь снова в сумке, целая
		elif int(b[1]) > 0:
			for r in B.LIST[b[0]]["cost"]:
				gain(g, r, int(B.LIST[b[0]]["cost"][r]))
		lot["blocks"].erase(k)
	elif lot["floors"].has(k):
		for r in B.FLOORS[lot["floors"][k]]["cost"]:
			gain(g, r, int(B.FLOORS[lot["floors"][k]]["cost"][r]))
		lot["floors"].erase(k)
	else:
		return false
	g._sfx("stick", null if g.mode == "lair" else foot(g, c), -4.0)
	rebuild(g)
	return true


# удар по детали: разбойник, дэв или стража. true — сломана
static func hit(g, lot: Dictionary, k: String, n := 1) -> bool:
	if not whole(lot, k):
		return false
	lot["blocks"][k][1] = maxi(0, int(lot["blocks"][k][1]) - n)
	if here(g) == lot:
		var at := foot(g, cell(k))
		g._sfx("stone_hit", at, 0.0)
		g.juice.chips(at + Vector2(0, -30), 6, [Color("c98a5a"), Color("8a5a34")], Vector2.DOWN, 0.8, 8.0)
		if int(lot["blocks"][k][1]) <= 0:
			g._sfx("crash", at, -4.0)
			g.juice.dust(at, 9, Vector2.ZERO, 1.3)
			if lot["blocks"][k][0] == "kennel":
				lot["dog"] = 0 if randf() < 0.3 else lot["dog"]
			rebuild(g)
	return int(lot["blocks"][k][1]) <= 0


# клавиши стройки. true — вор занят, остальным кнопки не достаются
static func input(g, dt: float) -> bool:
	var lot := here(g)
	if lot.is_empty() or Talk.on != null or not g.net.yard.mine(g, lot):
		building = false
		Ferma.off(g)
		return false
	if g.mode != "lair":
		building = Ferma.input(g, lot, dt)      # в огороде и хлеву B включает обустройство
		if building:
			return true
		if g.inp.get("build", false):
			Estate.open(g, lot)
		return false
	mended = maxf(0.0, mended - dt)
	if g.inp.get("build", false):
		building = not building
		g.Annex.reset()
		Burrow.Furnish.drop_all()
		last = ""
		look(g)
		if building:
			if shelf().is_empty():      # открываем там, где есть что ставить
				for i in tabs().size():
					if tabs()[i][1].any(func(id): return owned.has(id)):
						show(tabs()[i][1].filter(func(id): return owned.has(id))[0])
						break
			Burrow.Furnish.press(Burrow.Furnish.at_hand)
		g._sfx("ui_ok" if building else "ui_back", null, -6.0)
		if not building:
			g._save()
	if not building:
		return false
	look(g)
	Burrow.Furnish.hold(g, dt)
	if Turns.pressed(g):
		_turn(g, lot)
	g.inp["torch"] = false        # в стройке эта кнопка крутит вещи, а не зажигает факел
	if Burrow.Furnish.fresh != "":
		hot = aim_cell(g)
		_from_bag(g, lot)
		for k in ["attack", "throw", "switch", "kick", "steal2", "left_click", "interact"]:
			g.inp[k] = false
		g.inp["num"] = 0
		return true
	if g.inp["num"] > 0 and g.inp["num"] <= tabs().size():
		tab = g.inp["num"] - 1
		pick = 0
		last = ""
		g._sfx("ui_move", null, -8.0)
	if g.inp["switch"] or g.inp.get("wheel", 0) != 0:
		pick = posmod(pick + (1 if g.inp["switch"] else int(g.inp["wheel"])), maxi(1, shelf().size()))
		var now := chosen()
		last = ""
		pick = maxi(0, shelf().find(now))
		g._sfx("ui_move", null, -8.0)
	if _panel_click(g):
		for k in ["attack", "left_click"]:
			g.inp[k] = false
	hot = aim_cell(g)
	if chosen() in ["annex", "widen", "grade"] and Burrow.Furnish.carry == "":
		if chosen() == "annex":
			g.Annex.input(g, hot)
		else:
			g.Annex.reset()
			Burrow.Grow.input(g, hot, chosen())
		for k in ["attack", "throw", "switch", "kick", "steal2", "left_click"]:
			g.inp[k] = false
		g.inp["num"] = 0
		return true
	g.Annex.reset()
	if _shuffle(g, lot):
		for k in ["attack", "throw", "switch", "kick", "steal2", "left_click"]:
			g.inp[k] = false
		g.inp["num"] = 0
		return true
	var id := chosen()
	last = id
	if g.inp["attack"] and mended <= 0.0 and (g.inp["left_click"] or not B.KITS.has(id)):
		if not lot["blocks"].has(key(hot)) or g.inp["left_click"]:
			if put(g, lot, hot, id):
				mended = 0.08
			elif g.inp["left_click"]:
				mended = 0.25
	if g.inp.get("throw", false):
		take(g, lot, hot)
	for k in ["attack", "throw", "switch", "kick", "steal2"]:
		g.inp[k] = false
	g.inp["num"] = 0
	g.inp["left_click"] = false
	return true


# R: крутим то, что в руке; иначе вещь под курсором; иначе то, что собрались ставить
static func _turn(g, lot: Dictionary) -> void:
	var Hand := Burrow.Furnish
	var id: String = Hand.holding() if Hand.carry != "" else Hand.fresh
	if id == "":
		var at := aim_cell(g)
		var k: String = Hand.under(lot, at) if lot["id"] == "lair" else key(at)
		if k != "" and lot["blocks"].has(k) and Turns.faces(lot["blocks"][k][0]) > 1:
			Turns.mark(lot, k, Turns.next(lot["blocks"][k][0], Turns.of(lot, k)))
			g._sfx("stick", null, -6.0)
			rebuild(g)
			g._save()
			return
		id = chosen()
	if Turns.faces(id) > 1:
		Turns.take_up(id, Turns.next(id, Turns.held(id)))
		g._sfx("ui_move", null, -8.0)


# перестановка: ЛКМ по вещи берёт её, ЛКМ по свободному месту ставит, ПКМ возвращает. true — рука занята этим
static func _shuffle(g, lot: Dictionary) -> bool:
	var Hand := Burrow.Furnish
	if Hand.carry != "" and not Hand.carry.begins_with("@") and Hand.holding() == "":
		Hand.drop_all()
	if Hand.carry != "":
		if g.inp.get("throw", false):
			Hand.carry = ""
			g._sfx("ui_back", null, -6.0)
			_put_down(g)
		elif g.inp["left_click"] and Hand.drop(g, hot):
			_put_down(g)
		elif g.inp["left_click"]:
			g._float("Сюда не встанет", foot(g, hot) + Vector2(-60, -60), Color("ffb07a"))
		mended = 0.2
		return true
	if not g.inp["left_click"]:
		return false
	var k: String = Hand.under(lot, hot)
	if k != "" and int(lot["blocks"][k][1]) < int(B.LIST[lot["blocks"][k][0]]["hp"]):
		return false                # сломанное сперва чинят
	if chosen() == "cart" and stock(g, "cart") > 0 and Burrow.Gears.Rails.can_put(hot):
		return false                # вагонетка встаёт на рельс
	if B.FLOORS.has(chosen()) and lot["floors"].get(key(hot), "") != chosen() and Burrow.open(hot):
		return false                # стелем пол под вещами
	if not Hand.grab(g, hot):
		return false
	mended = 0.2
	return true


# вещь взята из сумки: ПКМ или ЛКМ ставит, Q убирает назад. Осталась ещё такая же — она уже в руке
static func _from_bag(g, lot: Dictionary) -> void:
	var Hand := Burrow.Furnish
	var id: String = Hand.fresh
	if mended <= 0.0 and (g.inp.get("throw", false) or g.inp["left_click"]):
		mended = 0.12
		if (Hand.under(lot, hot) == "" or id == "cart") and put(g, lot, hot, id):
			look(g)
			if stock(g, id) <= 0 or B.LIST[id].get("one", false):
				_put_down(g)
		elif Hand.under(lot, hot) != "" or not id in Burrow.Gears.BY_WALL:
			g._float("Сюда не встанет", foot(g, hot) + Vector2(-60, -60), Color("ffb07a"))
	elif g.inp["switch"]:
		g._sfx("ui_back", null, -6.0)
		_put_down(g)


# вещь брали прямо с места: поставил — и дальше по делам
static func _put_down(g) -> void:
	if Burrow.Furnish.quick:
		Burrow.Furnish.drop_all()
		building = false
		g._save()


# ---------- рисование ----------

static func draw_floor(g, c: CanvasItem) -> void:
	var lot := here(g)
	if lot.is_empty():
		return
	for k in lot["floors"]:
		var at := foot(g, cell(k))
		if String(lot["floors"][k]).begins_with("rug"):
			Burrow.Furnish.draw_tile(c, lot["floors"], cell(k), lot["floors"][k], Rect2(at - Vector2(24, 48), Vector2(48, 48)))
			continue
		c.draw_texture_rect(B.tex("floor:" + lot["floors"][k]), Rect2(at - Vector2(24, 48), Vector2(48, 48)), false)
	Stead.draw_floor(g, c, lot)


# сломанное видно тем, чем было: вещь лежит на боку, потемневшая и треснувшая, вокруг щепки (31.12: горстка пикселей была непонятна)
static func _draw_wreck(c: CanvasItem, id: String, at: Vector2, k: String) -> void:
	B.spr(c, "rubble", at + Vector2(-12, 4))
	var own: bool = Stead.OWN.has(id)      # вещи уюта рисуются своими картинками
	if (B.PICS.has(id) if own else not Burrow.Gears.LIST.has(id) and not B.LIST[id].get("wall", false) and not B.LIST[id].has("rug") and id != "cellar") and not id in ["bed", "kovyor", "arable", "water"]:
		var tilt := 0.6 if posmod(hash(k), 2) == 0 else -0.6
		c.draw_set_transform(at + Vector2(0, -2), tilt, Vector2(1.0, 0.8))
		if own:
			Pix.spr(c, B.PICS[id][0], Vector2.ZERO, 3, B.PICS[id][1], false, Color(0.62, 0.52, 0.5))
		else:
			B.spr(c, id, Vector2.ZERO, Color(0.62, 0.52, 0.5))
		for q in [[-12, -30], [2, -18]]:
			var from := Vector2(q[0], q[1])
			c.draw_polyline(PackedVector2Array([from, from + Vector2(6, 8), from + Vector2(2, 15), from + Vector2(9, 22)]), Color(0.14, 0.08, 0.1, 0.85), 2.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	B.spr(c, "rubble", at + Vector2(16, 6))


static func _draw_block(g, c: CanvasItem, p: Dictionary) -> void:
	var lot := here(g)
	if lot.is_empty() or not lot["blocks"].has(p["block"]):
		return
	var id: String = p["id"]
	var at: Vector2 = p["pos"] + Vector2(0, 2)
	var hp: int = lot["blocks"][p["block"]][1]
	if hp <= 0:
		_draw_wreck(c, id, at, p["block"])
		return
	var mod := Color.WHITE
	var d: Dictionary = B.LIST[id]
	var turn := Turns.of(lot, p["block"])
	if d.has("rug"):
		return                     # ковры стелет burrow.gd вместе с полом
	if lot["id"] == "lair" and Burrow.Furnish.carry == p["block"]:
		mod = Color(1, 1, 1, 0.35)
	if hp > 0 and id in ["sunduk", "chest_blue", "chest_iron"]:
		var two: Array = load("res://coffer.gd").pair(lot, p["block"])
		if not two.is_empty() and Turns.of(lot, two[0]) + Turns.of(lot, two[1]) == 0 and not (lot["id"] == "lair" and Burrow.Furnish.carry in two):      # повёрнутые не срастаются
			if p["block"] == two[0]:      # два рядом: один большой сундук
				Pix.shadow(c, at + Vector2(24, -4), 46.0, 0.4)
				B.spr(c, "wide_" + id, at + Vector2(24, 0))
			return
	if Burrow.Gears.LIST.has(id):
		if mod.a < 1.0:
			B.spr(c, id, at, mod)
		elif not id in Burrow.Gears.FLAT:
			Pix.shadow(c, at + Vector2(0, -4), 24.0 if id != "waterwheel" else 44.0, 0.4)
			Burrow.Gears.Art.stand(g, c, p["block"], at, id)
		return
	if lot.get("off", {}).has(p["block"]):
		mod = Color(0.42, 0.42, 0.52)      # погашен
	if d.has("hang"):
		B.spr(c, id, at - Vector2(0, 16), mod)
		return
	if d.get("wall", false):
		var glass := Color(1, 1, 1, 0.22) if _under(g, lot, p["block"]) else Color.WHITE
		var face := "window" if id == "window" else ("door:open" if id == "door" and _near(g, at) else ("door:shut" if id == "door" else "face:" + id))
		c.draw_texture_rect(B.tex("cap:" + _top(lot, p["block"], id)), Rect2(at + Vector2(-24, -B.TALL * B.K - 48.0), Vector2(48, 48)), false, glass)
		c.draw_texture_rect(B.tex(face), Rect2(at + Vector2(-24, -B.TALL * B.K), Vector2(48, B.TALL * B.K)), false, glass)
	else:
		var side := id == "fence" and _side(lot, p["block"])
		if not id in ["cellar", "bed", "kovyor", "arable", "water", "fence", "gate", "vine"] and not side or lot["id"] == "lair" and id == "fence" and not side:
			Pix.shadow(c, at + Vector2(0, -4), 24.0 if not id in ["stable", "trough", "byre"] else 40.0, 0.4)
		if lot["id"] != "lair" and id != "vine" and Ferma.has_art(id):
			Ferma.draw(g, c, lot, cell(p["block"]), id, at, turn, mod)
		elif side:
			B.spr(c, "fence_side", at + Vector2(0, 7), mod)
		elif lot["id"] == "lair" and id in ["table_low", "table_long"]:      # стол пустой: на нём то, что поставил вор
			Tableware.draw_table(c, id, at, turn, mod)
		elif not Stead.OWN.has(id):
			if turn != 0:
				Turns.draw(c, id, at, turn, mod)
			else:
				B.spr(c, id, at, mod)
		Stead.draw_on(g, c, lot, p["block"], at, id)
		if lot["id"] == "lair" and mod.a == 1.0:
			Tableware.draw_on(g, c, lot, p["block"])
		if id in ["counter", "shelf"]:
			Shop.draw_goods(g, c, lot, p["block"], at, id)
		elif id == "till":
			var sum := int(lot["shop"]["till"])
			if p["kind"] == "use":
				p["label"] = "Касса: %d" % sum if sum > 0 else "Касса пуста"
			for n in mini(12, ceili(sum / 25.0)):      # чем больше выручка, тем выше горка
				c.draw_rect(Rect2(at + Vector2(-15 + n % 5 * 6 + n / 5 * 3, -34 - n / 5 * 4), Vector2(6, 4)), Color("8a5a18"))
				c.draw_rect(Rect2(at + Vector2(-15 + n % 5 * 6 + n / 5 * 3, -34 - n / 5 * 4), Vector2(6, 2)), Color("f4d03f"))
		elif id == "kennel" and int(lot["dog"]) > 0:
			g.Pets.sprite(c, "dog", int(lot["dog"]), "sleep" if not Shop.raided(g, lot) else "bark", int(g.time * 4.0), at + Vector2(26, 6), 3, false)
	if hp < int(d["hp"]):
		# трещины
		for k in int(d["hp"]) - hp:
			var q := at + Vector2(-14 + k * 9, -20 - (k * 13) % 30)
			c.draw_polyline(PackedVector2Array([q, q + Vector2(5, 7), q + Vector2(1, 13), q + Vector2(7, 20)]), Color(0.14, 0.08, 0.1, 0.75), 2.0)


# верх над окном и дверью того же цвета, что стена рядом
static func _top(lot: Dictionary, k: String, id: String) -> String:
	for q in [id, lot["blocks"].get(key(cell(k) + Vector2i.LEFT), [""])[0], lot["blocks"].get(key(cell(k) + Vector2i.RIGHT), [""])[0]]:
		if String(q).ends_with("_wall"):
			return q
	return "clay_wall"


# вор в комнате: передняя стена прозрачна, чтобы было видно прилавки и людей за ней
static func _under(g, lot: Dictionary, k: String) -> bool:
	if g.mode == "lair" or building or not roofed.has(key(cell(k) + Vector2i.UP)):
		return false
	var me := key(Vector2i((g.hero.pos / TS).floor()) - org(g))
	return roofed.has(me) or lot["blocks"].get(me, ["", 0])[0] == "door"


# плетень идёт вверх-вниз, а по бокам никого
static func _side(lot: Dictionary, k: String) -> bool:
	var c := cell(k)
	var has_f := func(d: Vector2i) -> bool: return lot["blocks"].get(key(c + d), ["", 0])[0] == "fence"
	return has_f.call(Vector2i.UP) and not has_f.call(Vector2i.LEFT) and not has_f.call(Vector2i.RIGHT)


static func _near(g, at: Vector2) -> bool:
	if g.mode == "lair":
		return g.den.pos.distance_to(at + Vector2(0, -20)) < 58.0
	for man in [g.hero] + g.enemies:
		if not man.dead and man.pos.distance_to(at + Vector2(0, -20)) < 58.0:
			return true
	return false


# крыша поверх людей: пока вор не под ней
static func draw_high(g, c: CanvasItem) -> void:
	var lot := here(g)
	if lot.is_empty():
		return
	var me := key(Vector2i((g.hero.pos / TS).floor()) - org(g))
	var mine: bool = roofed.has(me) or lot["blocks"].get(me, ["", 0])[0] == "door"
	if not mine and not building:
		for k in roofed:
			var at := foot(g, cell(k)) + Vector2(-24, -48.0 - B.TALL * B.K)
			c.draw_texture_rect(B.tex("roof"), Rect2(at, Vector2(48, 48)), false)
	Shop.draw_marks(g, c, lot)
	Stead.draw_high(g, c)
	Estate.draw_high(g, c, lot)
	if g.mode == "play":
		Ferma.draw_world(g, c, lot)


static func _draw_ghost(g, c: CanvasItem, lot: Dictionary) -> void:
	if Burrow.Furnish.carry != "":
		Burrow.Furnish.draw_ghost(g, c, hot)
		return
	var id := Burrow.Furnish.fresh if Burrow.Furnish.fresh != "" else chosen()
	if id == "":
		if Burrow.Furnish.under(lot, hot) != "":
			c.draw_rect(Rect2(foot(g, cell(Burrow.Furnish.under(lot, hot))) - Vector2(24, 48), Vector2(48, 48)), Color("ffe08a"), false, 3.0)
		return
	if chosen() == "annex":
		g.Annex.draw(g, c, hot)
		return
	if chosen() in ["widen", "grade"]:
		Burrow.Grow.draw(g, c, hot, chosen())
		return
	if Burrow.Furnish.under(lot, hot) != "" or Burrow.Furnish.fixed_at(hot) != "":
		var spot := cell(Burrow.Furnish.under(lot, hot)) if Burrow.Furnish.under(lot, hot) != "" else hot
		c.draw_rect(Rect2(foot(g, spot) - Vector2(24, 48), Vector2(48, 48)), Color("ffe08a"), false, 3.0)      # эту вещь можно взять
		if not B.FLOORS.has(chosen()) and not (id == "cart" and Burrow.Gears.Rails.can_put(hot)):
			return
	var list := ghost(hot, id)
	var need := bill(g, list)
	var rich: bool = stock(g, id) > 0 if only_own(lot, id) else can(g, need)
	for q in list:
		var at := foot(g, q[1])
		var ok: bool = rich and fits(g, lot, q)
		var tint := Color(0.75, 1.0, 0.75, 0.6) if ok else Color(1.0, 0.5, 0.45, 0.5)
		c.draw_rect(Rect2(at - Vector2(24, 48), Vector2(48, 48)), Color(tint, 0.25))
		if q[2]:
			c.draw_texture_rect(B.tex("floor:" + q[0]), Rect2(at - Vector2(24, 48), Vector2(48, 48)), false, tint)
		elif B.LIST[q[0]].get("wall", false):
			c.draw_texture_rect(B.tex("window" if q[0] == "window" else ("door:shut" if q[0] == "door" else "face:" + q[0])), Rect2(at + Vector2(-24, -B.TALL * B.K), Vector2(48, B.TALL * B.K)), false, tint)
		else:
			Burrow.Furnish.show(g, c, q[0], q[1], tint)


const PANEL := Rect2(262, 548, 860, 160)


const ROW := 11              # столько деталей видно разом


# с какой детали начинается видимый ряд
static func first() -> int:
	var n: int = shelf().size()
	return clampi(pick % maxi(1, n) - ROW / 2, 0, maxi(0, n - ROW))


# мышь на панели выбирает раздел и деталь, а не строит за ней. true — щелчок достался панели
static func _panel_click(g) -> bool:
	if not g.live or not g.inp.get("attack", false):
		return false
	var at: Vector2 = g.get_viewport().get_mouse_position()
	if not PANEL.has_point(at):
		return false
	if g.inp.get("left_click", false):
		var tx := PANEL.position.x + 22.0
		for i in tabs().size():
			var w := ThemeDB.fallback_font.get_string_size("%d %s" % [i + 1, tabs()[i][0]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			if Rect2(tx - 8, PANEL.position.y + 6, w + 16, 30).has_point(at):
				tab = i
				pick = 0
				last = ""
				g._sfx("ui_move", null, -8.0)
			tx += w + 20.0
		var row := shelf()
		for i in row.size():
			if i >= first() and i < first() + ROW and Rect2(PANEL.position + Vector2(16 + (i - first()) * 76, 40), Vector2(70, 56)).has_point(at):
				last = ""
				pick = maxi(0, shelf().find(row[i]))
				g._sfx("ui_move", null, -8.0)
	return true


# панель внизу экрана
static func draw_hud(g, c: CanvasItem, f: Font) -> void:
	Smelt.draw_hud(g, c)
	if g.mode == "play" and not here(g).is_empty():
		Ferma.draw_hud(g, c, f, here(g))
		return
	if not building:
		return
	if Burrow.Furnish.quick:      # несёт одну вещь: вся панель ни к чему
		var name_: String = B.name_of(Burrow.Furnish.holding()).get_slice(":", 0) if Burrow.Furnish.holding() != "" else {"trunk": "Сундучок", "lessons": "Чучело", "rug": "Ковёр с тайником"}.get(Burrow.Furnish.carry.substr(1), "")
		var strip := Rect2(390, 640, 500, 58)
		Talk.Frame.panel(c, strip, 1.1)
		if Burrow.Furnish.fresh != "":
			name_ = "%s: %d" % [g.Pouch.Hoard.title(Burrow.Furnish.fresh), stock(g, Burrow.Furnish.fresh)]
		c.draw_string(f, strip.position + Vector2(0, 25), name_, HORIZONTAL_ALIGNMENT_CENTER, strip.size.x, 17, Color("ffe08a"))
		c.draw_string(f, strip.position + Vector2(0, 46), g.Opt.say("ПКМ поставить     Q убрать в сумку", false) if Burrow.Furnish.fresh != "" else "ЛКМ поставить сюда     ПКМ оставить как было", HORIZONTAL_ALIGNMENT_CENTER, strip.size.x, 14, Color("fff4d8"))
		return
	var r := PANEL
	if tabs()[tab % tabs().size()][0] == "Механизмы":      # как это собирать, коротко
		var tip := Rect2(r.position.x, r.position.y - 60, r.size.x, 54)
		Talk.Frame.panel(c, tip, 1.0)
		for i in 2:
			c.draw_string(f, tip.position + Vector2(0, 22 + i * 20), Burrow.Gears.HINT[(12 if chosen() in Burrow.Gears.HELP else 8 if chosen() in ["rail", "stop", "cart", "winch"] else 10 if chosen() in ["cauldron", "mixer"] else 6 if chosen() in Burrow.Gears.VOLTS else 4 if chosen() in ["press", "vat", "fan", "furnace", "engine"] else (2 if chosen() in Burrow.Gears.STORE else 0)) + i], HORIZONTAL_ALIGNMENT_CENTER, tip.size.x, 15, Color("fff4d8") if i == 0 else Color("cfe0f0"))
	Talk.Frame.panel(c, r, 1.1)
	var tx := 22.0
	for i in tabs().size():
		var on := i == tab
		c.draw_string(f, r.position + Vector2(tx, 28), "%d %s" % [i + 1, tabs()[i][0]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe08a") if on else Color(1, 1, 1, 0.5))
		tx += f.get_string_size("%d %s" % [i + 1, tabs()[i][0]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20.0
	c.draw_string(f, Vector2(r.position.x + 22, r.position.y + 146), "" if g.Pouch.Hoard.is_thing(chosen()) or chosen() == "" else stock_text(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("d8e4f0"))
	var list := shelf()
	if list.is_empty():
		c.draw_string(f, r.position + Vector2(0, 76), "Здесь пока пусто", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("ffe08a"))
		c.draw_string(f, r.position + Vector2(0, 102), "Вещи для дома делают на верстаке или крадут: ковёр, кровать, дастархан, казан и сундук стоят в чужих домах", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color("fff4d8"))
		c.draw_string(f, Vector2(r.position.x, r.position.y + 146), g.Opt.say("ЛКМ взять вещь  ПКМ убрать в сумку  B готово", false), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 22, 14, Color(1, 1, 1, 0.7))
		return
	if list.size() > ROW:      # длинный раздел листается: стрелки по краям
		for way in [[first() > 0, 7.0, -1.0], [first() + ROW < list.size(), r.size.x - 7.0, 1.0]]:
			if way[0]:
				var p: Vector2 = r.position + Vector2(way[1], 68)
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(5.0 * way[2], 0), p + Vector2(-4.0 * way[2], -8), p + Vector2(-4.0 * way[2], 8)]), Color("ffe08a"))
	for i in list.size():
		if i < first() or i >= first() + ROW:
			continue
		var id: String = list[i]
		var box := Rect2(r.position + Vector2(16 + (i - first()) * 76, 40), Vector2(70, 56))
		var on := i == pick % list.size()
		c.draw_rect(box, Color(0.94, 0.79, 0.46, 0.25) if on else Color(0, 0, 0, 0.25))
		c.draw_rect(box, Color("e6b84e") if on else Color(1, 1, 1, 0.18), false, 2.0 if on else 1.0)
		var pic: String = {"room": "face:clay_wall", "shop": "counter", "house": "face:brick_wall", "yard": "fence", "door": "door:shut", "smithy": "horn", "kitchen": "kazan", "garden": "bed", "pen": "trough", "byre": "trough", "field": "arable", "pond": "water", "hands": "cot"}.get(id, id)
		if B.FLOORS.has(id):
			pic = "floor:" + id
		elif B.LIST.has(id) and pic.ends_with("_wall"):
			pic = "face:" + id
		var t := B.tex(pic)
		var k: float = minf(60.0 / t.get_width(), 48.0 / t.get_height())
		var s: Vector2 = t.get_size() * k
		c.draw_texture_rect(t, Rect2(box.get_center() - s * 0.5, s), false, Color.WHITE if stock(g, id) > 0 or not g.Pouch.Hoard.is_thing(id) and can(g, B.price(id)) else Color(0.6, 0.5, 0.5))
		if stock(g, id) > 0:
			c.draw_string(f, box.position + Vector2(4, 15), "×%d" % stock(g, id), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("9fe08a"))
	var id := chosen()
	var words := []
	var need := B.price(id)
	for q in need:
		words.append("%s %d" % [B.RES[q], int(need[q])])
	if id in ["annex", "widen", "grade"]:
		c.draw_string(f, r.position + Vector2(22, 122), g.Annex.words(g) if id == "annex" else Burrow.Grow.words(g, id), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff4d8"))
	elif g.Pouch.Hoard.is_thing(id):
		c.draw_string(f, r.position + Vector2(22, 122), "%s. %s" % [B.name_of(id), "Есть: %d" % stock(g, id) if stock(g, id) > 0 else "Кончилось: сделай ещё на верстаке"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff4d8") if stock(g, id) > 0 else Color("ffb0a0"))
	else:
		c.draw_string(f, r.position + Vector2(22, 122), "%s: %s" % [B.name_of(id), "есть в запасе" if stock(g, id) > 0 else ", ".join(words)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff4d8") if stock(g, id) > 0 or can(g, need) else Color("ffb0a0"))
	c.draw_string(f, Vector2(r.position.x, r.position.y + 146), g.Opt.say("ЛКМ растянуть  ПКМ отменить  B готово", false) if id == "annex" else g.Opt.say("ЛКМ раздвинуть  Q другое  B готово" if id == "widen" else "ЛКМ улучшить  Q другое  B готово", false) if id in ["widen", "grade"] else "ЛКМ поставить сюда  ПКМ оставить как было" if Burrow.Furnish.carry != "" else g.Opt.say("ЛКМ поставить или взять  ПКМ убрать  Q другое  B готово", false), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 22, 14, Color(1, 1, 1, 0.7))
