extends RefCounted
# Дворы и лавки вдвоём. Все дворы лежат у хозяина города: свои с пустым own, друга — с его именем, и ждут его до следующего раза.
# Хозяин шлёт все дворы целиком (STATE), друг присылает свой двор целиком, когда что-то поменял (LOT). Кто стоит во дворе один, тот его и считает.
# Общий ли двор, решает хозяин города: клавиша 5 в стройке. Порознь — соперники: люди идут туда, где дешевле и где слава лучше.
# В чужую лавку днём заходят покупателем, ночью — вором. Поймал хозяин — сам решает, что с другом делать.
const TS := 48.0
const PART := 3000             # столько байт в одном письме
const PARTS := 40
const BIG := 400000
enum What {STATE, LOT, OP}

var net
var got := {}                  # куски письма, что собираем: вид -> [всего, {номер: кусок}]
var last := {}                 # двор -> отпечаток, о котором друг уже знает
var last_res := 0
var bought := {}             # земля, которую только что купил: цена и прежний двор
var last_all := 0
var base_was := ""
var carts_was := "-"            # что друг уже знает о вагонетках
var t := 0.0
var swiped: Array = []         # что стянул у друга за этот заход
var alarm := 0.0               # мою лавку грабят
var alarm_id := ""


func _init(n) -> void:
	net = n


func drop() -> void:
	got = {}
	last = {}
	last_all = 0
	last_res = 0
	bought = {}
	base_was = ""
	swiped = []
	alarm = 0.0
	carts_was = "-"
	load("res://rails.gd").pal = null


# имя, под которым числится двор: у хозяина города пустое
func me() -> String:
	return net.clean_name(net.welcome.get("name", "")) if net.role == net.GUEST else ""


func mine(g, lot: Dictionary) -> bool:
	return lot.is_empty() == false and (lot["own"] == me() or g.Yard.shared and g.net.den.on(g))


func rival(g) -> Dictionary:
	if not g.net.den.on(g) or g.Yard.shared:
		return {}
	for l in g.Yard.lots:
		if l["own"] != me():
			return l
	return {}


# друг сейчас в этом дворе
func friend_in(lot: Dictionary) -> bool:
	return net.there and net.ghost_at.get("place", -1) == net.Place.HOUSE and net.ghost_at.get("home", 0) == String(lot["id"]).hash() & 0xffffffff


# этот ли компьютер считает покупателей и продажи двора
func boss(g, lot: Dictionary) -> bool:
	if not g.net.den.on(g):
		return true
	var inside: bool = g.Yard.here(g) == lot
	if net.role == net.GUEST:
		return inside and mine(g, lot) and not (friend_in(lot) and lot["own"] == "")
	return inside and mine(g, lot) or not friend_in(lot) or lot["own"] == "" and not g.Yard.shared


# ---------- письма ----------

func tick(g, dt: float) -> void:
	alarm = maxf(0.0, alarm - dt)
	if net.role == net.HOST and last_all != 0:
		var Rails: Script = g.Yard.Burrow.Gears.Rails
		Rails.check(g)
		var now: String = Rails.mark() if Rails.guest_home(g) else "-"
		if now != carts_was:
			carts_was = now
			if now != "-":
				op({"op": "carts", "list": Rails.brief()})
	t -= dt
	if t > 0.0:
		return
	t = 0.7
	if net.role == net.HOST:
		var d := {"lots": g.Yard.lots, "shared": g.Yard.shared, "ruins": g.Works.ruins, "res": g.Yard.wards.get(net.friend_name, {}), "cut": g.Orchard.cuts(g), "base": g.Yard.Burrow.data().merged({"mach": g.Yard.Burrow.Gears.brief()}, true)}
		var raw := JSON.stringify(d)
		if raw.hash() != last_all:
			last_all = raw.hash()
			_send(What.STATE, raw)
	else:
		if last_all != 0 and not g.Yard.lots.any(func(l): return mine(g, l)):      # земли ещё нет, а материал уже носит: его тоже помнит город
			var raw := JSON.stringify(_res(g))
			if raw.hash() != last_res:
				last_res = raw.hash()
				op({"op": "res", "res": _res(g)})
		for l in g.Yard.lots:
			if mine(g, l):
				var raw := JSON.stringify(l)
				if last.get(l["id"], 0) != raw.hash():
					last[l["id"]] = raw.hash()
					_send(What.LOT, JSON.stringify({"lot": l, "res": _res(g), "ids": g.Yard.lots.filter(func(q): return q["own"] == me()).map(func(q): return q["id"])}))


# что меняет карту двора: постройки, полы и купленная земля
static func _shape(lot: Dictionary) -> String:
	return JSON.stringify([lot["blocks"], lot["floors"], lot.get("land", [])])


func _res(g) -> Dictionary:
	var r: Dictionary = g.Yard.res.duplicate()
	r["iron"] = g.smithy.iron
	return r


func _send(what: int, raw: String) -> void:
	var data := raw.to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)
	var n := ceili(data.size() / float(PART))
	if n > PARTS:
		return
	for i in n:
		var p = net.Pen.new(net.Msg.YARD)
		p.s.put_u8(what)
		p.s.put_u8(i)
		p.s.put_u8(n)
		p.s.put_data(data.slice(i * PART, mini(data.size(), (i + 1) * PART)))
		net.say(p)


func op(d: Dictionary) -> void:
	if net.there:
		_send(What.OP, JSON.stringify(d))


func on_yard(g, l) -> bool:
	var what: int = l.u8()
	var i: int = l.u8()
	var n: int = l.u8()
	if not l.ok or n < 1 or n > PARTS or i >= n or what > What.OP or what == What.STATE and net.role != net.GUEST or what == What.LOT and net.role != net.HOST:
		return false
	if i == 0 or not got.has(what) or got[what][0] != n:
		got[what] = [n, {}]
	got[what][1][i] = l.b.slice(l.at)
	if got[what][1].size() < n:
		return true
	var all := PackedByteArray()
	for k in n:
		all.append_array(got[what][1][k])
	got.erase(what)
	var raw := all.decompress_dynamic(BIG, FileAccess.COMPRESSION_DEFLATE)
	var d = JSON.parse_string(raw.get_string_from_utf8()) if not raw.is_empty() else null
	if not d is Dictionary:
		return false
	match what:
		What.STATE: return _on_state(g, d)
		What.LOT: return _on_lot(g, d)
	return _on_op(g, d)


# у гостя: дворы города как есть, кроме того, что он сам только что поменял
func _on_state(g, d: Dictionary) -> bool:
	if not d.get("lots") is Array or d["lots"].size() > 64:
		return false
	var first: bool = last_all == 0
	last_all = 1
	if first:
		g.Yard.Burrow.Gears.Rails.fresh()      # свои вагонетки остались в своём логове
	var out := []
	var seen := {}
	for q in d["lots"]:
		var lot: Dictionary = g.Yard.clean(q)
		if lot.is_empty():
			return false
		seen[lot["id"]] = true
		var old: Dictionary = g.Yard.lot_of(lot["id"])
		if old.is_empty() and lot["own"] == me() and not first and last.has(lot["id"]):
			continue                      # уже продал, а хозяин ещё не знает
		if not old.is_empty():
			_settle(old, lot)
		if not old.is_empty() and mine(g, old) and (boss(g, old) or last.get(lot["id"], 0) != JSON.stringify(old).hash()):
			out.append(old)               # своё свежее
			continue
		if not old.is_empty():
			# те же словари: двор, где стоишь, не должен подмениться под ногами
			var shape := _shape(old)
			old.merge(lot, true)
			lot = old
			if g.Yard.here(g) == lot and shape != _shape(lot):
				g.Yard.rebuild(g)
		last[lot["id"]] = JSON.stringify(lot).hash()
		out.append(lot)
	for l in g.Yard.lots:
		if not seen.has(l["id"]) and l["own"] == me() and not first:
			out.append(l)                 # купил, а хозяин ещё не знает
	g.Yard.lots = out
	g.Yard.shared = bool(d.get("shared", false))
	if d.get("base") is Dictionary and JSON.stringify(d["base"]) != base_was:
		base_was = JSON.stringify(d["base"])
		g.Yard.Burrow.restore(d["base"])      # логово хозяина, каким он его выкопал и обставил
	if first and d.get("res") is Dictionary:
		for r in g.Yard.res:
			g.Yard.res[r] = clampi(int(d["res"].get(r, 0)), 0, 9999)
		g.smithy.iron = clampi(int(d["res"].get("iron", 0)), 0, 999)
	g.Yard.claim(g.houses.doors)
	if first:
		g.Orchard.st["cut"] = {}      # деревья тут хозяйские, свои пни остались дома
	if d.get("cut") is Dictionary:
		g.Orchard.cut_by_friend(g, d["cut"])
	return true


# касса одна на двоих: выручку, которую уже выдали (paid), из запоздалого письма второй раз не взять.
# list — чья касса поправляется, fresh — где записано, сколько выдано
static func _settle(late: Dictionary, fresh: Dictionary) -> void:
	var a: Dictionary = late["shop"]
	var n := int(fresh["shop"].get("paid", 0)) - int(a.get("paid", 0))
	if n > 0:
		a["till"] = maxi(0, int(a["till"]) - n)
		a["paid"] = int(fresh["shop"]["paid"])


# склад гостя хранит город хозяина
func _ward(g, res) -> void:
	if not res is Dictionary:
		return
	var r := {}
	for k in g.Pouch.MATS:
		r[k] = clampi(int(res.get(k, 0)), 0, 9999)
	g.Yard.wards[net.friend_name] = r


# купили разом одну землю: она у хозяина города, гостю возвращаются деньги и прежний двор
func _undo(g, id: String) -> void:
	var q: Dictionary = bought.get(id, {})
	if q.is_empty():
		return
	bought.erase(id)
	last.erase(id)
	g.Yard.lots = g.Yard.lots.filter(func(l): return not (l["id"] == id and l["own"] == me()))
	if q.has("old"):
		q["old"]["shop"] = q["shop"]
		g.Shop.settle(q["old"])
		g.Yard.lots.append(q["old"])
		last.erase(q["old"]["id"])
	g.own_purse += int(q["price"])
	if g.houses.on and String(g.houses.home.get("id", "")) == id:
		g.houses.leave(g, Vector2.INF, true)
	g._say("%s купил эту землю раньше тебя. Монеты вернулись: %d." % [net.friend_name, int(q["price"])], 5.0)


# у хозяина: друг прислал свой двор или общий
func _on_lot(g, d: Dictionary) -> bool:
	var lot: Dictionary = g.Yard.clean(d.get("lot"))
	if lot.is_empty():
		return false
	_ward(g, d.get("res"))
	if d.get("ids") is Array:      # что из своего гость оставил: проданное при переезде уходит
		g.Yard.lots = g.Yard.lots.filter(func(l): return l["own"] != net.friend_name or l["id"] in d["ids"])
	var old: Dictionary = g.Yard.lot_of(lot["id"])
	if old.is_empty():
		if lot["own"] != net.friend_name or not lot["id"] in d.get("ids", []) or g.Yard.lots.size() >= 60:
			return false
		g.Yard.lots.append(lot)
		g.Yard.claim(g.houses.doors)
		g._say("%s купил двор, место «%s»." % [net.friend_name, g.DTEXT[lot["cell"]]["name"]], 5.0)
	elif old["own"] != net.friend_name and lot["own"] == net.friend_name:
		op({"op": "taken", "id": lot["id"]})
	elif old["own"] == net.friend_name or g.Yard.shared:
		var own: String = old["own"]
		_settle(lot, old)
		var shape := _shape(old)
		old.merge(lot, true)
		old["own"] = own
		if g.Yard.here(g) == old and shape != _shape(old):
			g.Yard.rebuild(g)
	net.den.save_t = maxf(net.den.save_t, 0.0) if net.den.save_t >= 0.0 else net.den.REST
	return true


# ---------- чужая лавка: купить, украсть, поймать ----------

func _on_op(g, d: Dictionary) -> bool:
	var lot: Dictionary = g.Yard.lot_of(String(d.get("id", "")))
	match String(d.get("op", "")):
		"cart":            # друг у вагонетки: сесть, сойти, толкнуть
			if net.role == net.HOST:
				g.Yard.Burrow.Gears.Rails.answer(g, d)
			return true
		"carts":
			return net.role == net.GUEST and g.Yard.Burrow.Gears.Rails.apply(g, d.get("list"))
		"cash":            # друг просит выручку: выдаёт только хозяин города
			if net.role == net.HOST and not lot.is_empty() and (lot["own"] == net.friend_name or g.Yard.shared):
				op({"op": "paid", "id": lot["id"], "coins": g.Shop.empty_till(lot)})
			return true
		"top":             # друг переставил посуду или пил чай в моём логове
			if net.role == net.HOST:
				var lair: Dictionary = g.Yard.Burrow.lot
				lair["top"] = g.Tableware.clean(d.get("top"), lair["blocks"])
				net.den.save_t = maxf(net.den.save_t, 0.0) if net.den.save_t >= 0.0 else net.den.REST
			return true
		"cut":             # друг срубил дерево в городе
			g.Orchard.cut_by_friend(g, {String(d.get("tid", "")): d.get("day")}, true)
			if net.role == net.HOST:
				net.den.save_t = maxf(net.den.save_t, 0.0) if net.den.save_t >= 0.0 else net.den.REST
			return true
		"res":
			if net.role == net.HOST:
				_ward(g, d.get("res"))
				net.den.save_t = maxf(net.den.save_t, 0.0) if net.den.save_t >= 0.0 else net.den.REST
			return true
		"taken":
			if net.role == net.GUEST:
				_undo(g, String(d.get("id", "")))
			return true
		"paid":
			if net.role == net.GUEST:
				g.Shop.pour(g, clampi(int(d.get("coins", 0)), 0, 99999))
			return true
		"buy", "steal":
			if lot.is_empty():
				return true
			var good := _pull(lot, String(d.get("good", "")))
			if good.is_empty():
				return true
			var nm: String = g.GOODS[good["id"]]["name"]
			if d["op"] == "buy":
				lot["shop"]["till"] += g.Shop.price(g, lot, good)
				g.Shop.note(g, lot, "%s купил: %s" % [net.friend_name, nm.to_lower()])
				g._say("%s купил у тебя: %s." % [net.friend_name, nm.to_lower()], 4.0)
			else:
				g.Shop.note(g, lot, "ночью украли: %s" % nm.to_lower())
				if bool(d.get("heard", false)):
					alarm = 90.0
					alarm_id = lot["id"]
					g._sfx("bark" if int(lot["dog"]) > 0 else "bell", null, -4.0)
					g._say("Твою лавку грабят! Место «%s». Успеешь — поймаешь: E рядом с вором." % g.DTEXT[lot["cell"]]["name"], 7.0)
			return true
		"back":
			if not lot.is_empty() and d.get("goods") is Array:
				for id in d["goods"].slice(0, 40):
					if g.GOODS.has(String(id)):
						g.Shop.add(lot, g.Shop.ware(g, String(id), false))
			if int(d.get("coins", 0)) > 0:
				g.hero.coins += clampi(int(d["coins"]), 0, 5000)
				g._sfx("coins", null, 0.0)
			return true
		"judge":
			_judged(g, lot, int(d.get("how", 3)))
			return true
	return false


func _pull(lot: Dictionary, id: String) -> Dictionary:
	var goods: Array = lot["shop"]["goods"]
	for i in goods.size():
		if goods[i]["id"] == id:
			return goods.pop_at(i)
	return {}


# прилавок чужой лавки
func counter(g, lot: Dictionary) -> void:
	var goods: Array = g.Shop.shown(lot)
	if goods.is_empty():
		g._say("Прилавок пуст.", 2.0)
		return
	if not g._is_day():
		var good: Dictionary = goods.pick_random()
		lot["shop"]["goods"].erase(good)
		g.Wares.hand(g, good)
		swiped.append(good["id"])
		# пёс лает сразу, без пса шум слышно через раз
		var heard: bool = int(lot["dog"]) > 0 or randf() < 0.45
		op({"op": "steal", "id": lot["id"], "good": good["id"], "heard": heard})
		g._sfx("rustle", null, 0.0)
		g._float("Стянул: %s" % String(g.GOODS[good["id"]]["name"]).to_lower(), g.hero.pos + Vector2(-60, -110), Color("f4d03f"))
		if heard:
			g._sfx("bark" if int(lot["dog"]) > 0 else "creak", null, 0.0)
			g._say("Услышали! %s уже знает. Уноси ноги." % net.friend_name, 4.0)
		return
	var opts := []
	var shown := {}
	for x in goods:
		if shown.size() < 5 and not shown.has(x["id"]):
			shown[x["id"]] = true
			var cost: int = g.Shop.price(g, lot, x)
			opts.append({"t": String(g.GOODS[x["id"]]["name"]), "sub": "%d" % cost, "act": func():
				if g._means() < cost:
					return "Монет не хватает."
				if _pull(lot, x["id"]).is_empty():
					return "Уже купили."
				g._pay(cost)
				g.Wares.hand(g, x)
				lot["shop"]["till"] += cost
				op({"op": "buy", "id": lot["id"], "good": x["id"]})
				g._sfx("coins", null, 0.0)
				return "Бери, хорошая вещь."})
	opts.append({"t": "Уйти", "act": func(): return ""})
	g.Talk.open(g, null, "Лавка: %s" % net.friend_name, "merchant", "Что возьмёшь?", opts)


# хозяин лавки рядом с вором
func target(g) -> Dictionary:
	if alarm <= 0.0 or net.ghost == null or not net.with_friend() or g.hero.pos.distance_to(net.ghost.pos) > 74.0:
		return {}
	return {"type": "use", "obj": {"pos": net.ghost.pos, "use": func(gm, _p): caught(gm)}, "label": "Схватить вора: %s" % net.friend_name}


func caught(g) -> void:
	alarm = 0.0
	var say := func(how: int):
		op({"op": "judge", "id": alarm_id, "how": how})
		return ""
	g.Talk.open(g, null, net.friend_name, "citizen2", "Попался у твоего прилавка. Что с ним делать?", [
		{"t": "Сдать страже", "sub": "зиндан", "act": func(): return say.call(0)},
		{"t": "Отнять всё и треть монет", "act": func(): return say.call(1)},
		{"t": "Выгнать с позором", "sub": "товар назад", "act": func(): return say.call(2)},
		{"t": "Отпустить: друг всё-таки", "act": func(): return say.call(3)}])


# меня поймали: хозяин решил
func _judged(g, lot: Dictionary, how: int) -> void:
	if how != 3 and not lot.is_empty():
		var back := []
		for id in swiped:
			for i in g.hero.bag.size():
				if g.hero.bag[i]["id"] == id:
					g.hero.bag.remove_at(i)
					back.append(id)
					break
		var coins := 0
		if how == 1:
			coins = g.hero.coins / 3
			g._pay(coins)
		op({"op": "back", "id": lot["id"], "goods": back, "coins": coins})
	swiped = []
	g._say(["%s сдал тебя страже.", "%s забрал товар и треть монет.", "%s выгнал тебя взашей и забрал товар.", "%s отпустил тебя. Запомни это."][clampi(how, 0, 3)] % net.friend_name, 6.0)
	if how == 0 and g.mode == "play":
		g._arrest("%s сдал тебя страже." % net.friend_name)
	elif how == 2 and g.houses.on:
		g.houses.leave(g, Vector2.INF, true)


# ---------- кто лучше торгует ----------

static func score(lot: Dictionary) -> float:
	return (float(lot["shop"]["rep"]) + 25.0) * [1.35, 1.0, 0.65][clampi(int(lot["shop"]["rate"]), 0, 2)]


func share(g, lot: Dictionary) -> float:
	for q in g.Yard.lots:
		if q["own"] != lot["own"] and g.Shop.stage(q) == 2 and g.net.den.on(g) and not g.Yard.shared:
			return clampf(2.0 * score(lot) / (score(lot) + score(q)), 0.45, 1.55)
	return 1.0
