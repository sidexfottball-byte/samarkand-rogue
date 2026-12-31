extends RefCounted
# Общий город для двоих (net.gd): что украдено, открыто, разбито, что лежит на земле, какие дома обчистили.
# Каждый компьютер сам следит за вещами вокруг своего вора. Вещь изменилась не по сети — значит, это сделал свой вор: шлём другу.
# Имя вещи (p["net"]) у обоих одно: место, день, название и точка, где её поставили.
# Город у пары один до утра: выйти из логова заново и собрать добычу ещё раз нельзя. Утром место наполняет хозяин,
# и только когда рядом нет ни одного из двоих.
const TS := 48.0
const SCAN := 0.2
const KINDS := ["deco", "chest", "use", "loot", "keychest", "hide", "trade", "drop", "heart", "keyring", "ring", "weapon", "treat", "snack", "furn", "animal", "letter", "keyscroll", "grocery", "npc", "poster", "robe"]
const FALLEN := ["drop", "loot", "keyring", "heart"]     # что может появиться на земле посреди игры
const FALLEN_NAMES := ["sack", "weapon_drop", "bag_drop", "coin", "coinpile", "keyring", "urn"]
const HOUSE := ["trust", "robbed", "opened", "gave", "stripped"]
enum Has {TAKEN = 1, BROKEN = 2, GONE = 4, OPEN = 8, LOCKED = 16, BARE = 32, HIGH = 64, DONE = 128}

var net
var pinned := false          # город общий: расстановку и дни держим, пока друг не ушёл
var salt := 0
var days: Array = []         # какой день стоит в каждом из 16 кусков
var ledger := {}             # вещь -> запись о ней: что с ней сделали
var things := {}             # упавшее на землю -> запись
var homes := {}              # что уже сказали другу о домах
var by_name := {}            # вещь города по имени
var town = null
var scan_t := 0.0
var home_t := 0.0
var spot := 0                # где сейчас вещи: 0 улица, иначе дом


func _init(n) -> void:
	net = n


# ---------- расстановка ----------

# перед каждым выходом в город: чем сеять случайное
func pick_salt() -> int:
	if not pinned:
		salt = randi()
		days = []
	return salt


func cell_day(g, n: int) -> int:
	return int(days[n]) if pinned and days.size() == 16 else int(g.day_n)


# своя случайность для вещи места: у обоих выпадет одно и то же
func luck(g, tag: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([salt, g.day_n, tag])
	return r


# место расставлено: дать вещам имена и вспомнить, что с ними уже сделали
func stamp(g, list: Array, where: String, day: int) -> void:
	var twins := {}
	for p in list:
		var at := Vector2i((p["pos"] / 8.0).round())
		var name := "%s|%d|%s|%d,%d" % [where, day, p["name"], at.x, at.y]
		twins[name] = int(twins.get(name, 0)) + 1
		p["net"] = ("%s|%d" % [name, twins[name]]).hash() & 0xffffffff
		p["cols0"] = p["cols"]
		p["sig"] = _sig(p)
		p["sig0"] = p["sig"]      # каким место расставили
		by_name[p["net"]] = p
		if pinned and ledger.has(p["net"]):
			_put(g, p, ledger[p["net"]])


func _sig(p: Dictionary) -> Array:
	var b := 0
	for it in [["taken", Has.TAKEN], ["broken", Has.BROKEN], ["gone", Has.GONE], ["locked", Has.LOCKED], ["done", Has.DONE], ["los", Has.HIGH]]:
		var x = p.get(it[0], false)
		if x is bool and x:
			b |= int(it[1])
	if p.get("open", false) is bool and p.get("open", false):
		b |= Has.OPEN
	if p["cols"].is_empty() and not (p.get("cols0", []) as Array).is_empty():
		b |= Has.BARE
	return [b, int(p["sign"]) if p.get("sign") is int else 0, (p["goods"] as Array).hash() if p.get("goods") is Array else 0]


# ---------- свои перемены ----------

func tick(g, dt: float) -> void:
	var here: int = net._where(g)
	if here == net.Place.STREET and g.town != town:
		town = g.town
		net.men.rebuilt()
		_unlay(0)             # город собран заново: упавшее положим ещё раз
	if here == net.Place.HOUSE and net._home(g) != spot:
		_unlay(net._home(g))
	if here in [net.Place.STREET, net.Place.LAIR]:
		_mornings(g)
	if here in [net.Place.STREET, net.Place.HOUSE]:
		spot = net._home(g)
		_lay(g)
	scan_t -= dt
	if scan_t <= 0.0:
		scan_t = SCAN
		if here in [net.Place.STREET, net.Place.HOUSE]:
			_scan(g, g.props)
	home_t -= dt
	if home_t <= 0.0:
		home_t = 0.5
		_tell_homes(g)


# упало посреди игры и ещё без имени
static func fallen(p: Dictionary) -> bool:
	return not p.has("net") and p["kind"] in FALLEN and p["name"] in FALLEN_NAMES and not p.has("use") and not p.has("draw") and not p["taken"]


func _scan(g, list: Array) -> void:
	for p in list:
		if not p.has("net"):
			if fallen(p):
				_fell(g, p)
			continue
		var now := _sig(p)
		if now != p["sig"]:
			p["sig"] = now
			_note(g, p)


func _note(g, p: Dictionary) -> void:
	var r := {"id": p["net"], "cell": int(p.get("cell", 255)), "bits": p["sig"][0], "sign": p["sig"][1], "kind": p["kind"], "goods": (p["goods"] as Array).duplicate() if p.get("goods") is Array else []}
	ledger[p["net"]] = r
	things.erase(p["net"]) if p["taken"] else null
	_send_prop(r)


func _send_prop(r: Dictionary) -> void:
	var p = net.Pen.new(net.Msg.PROP)
	p.s.put_u32(r["id"])
	p.s.put_u8(r["cell"])
	p.s.put_u8(r["bits"])
	p.s.put_u8(clampi(r["sign"], 0, 255))
	p.s.put_u8(maxi(0, KINDS.find(r["kind"])))
	p.s.put_u8(mini(r["goods"].size(), 12))
	for id in r["goods"].slice(0, 12):
		p.text(String(id))
	net.say(p)


# ---------- чужие перемены ----------

func on_prop(g, l) -> bool:
	var r := {"id": l.u32(), "cell": l.u8(), "bits": l.u8(), "sign": l.u8(), "kind": l.u8(), "goods": []}
	for k in l.u8():
		var id: String = l.text(24)
		if not l.ok or not g.GOODS.has(id):
			return false
		r["goods"].append(id)
	if not l.done() or r["kind"] >= KINDS.size() or r["goods"].size() > 12 or r["sign"] > 15 or ledger.size() > 20000:
		return false
	r["kind"] = KINDS[r["kind"]]
	ledger[r["id"]] = r
	if r["bits"] & Has.TAKEN:
		things.erase(r["id"])
	var p = by_name.get(r["id"])
	if p != null:
		_put(g, p, r)
	return true


func _put(g, p: Dictionary, r: Dictionary) -> void:
	var was: Array = p["sig"]
	var had: bool = p["taken"]
	var b: int = r["bits"]
	for it in [["taken", Has.TAKEN], ["broken", Has.BROKEN], ["gone", Has.GONE], ["locked", Has.LOCKED], ["done", Has.DONE], ["los", Has.HIGH], ["open", Has.OPEN]]:
		if p.has(it[0]) and not p[it[0]] is bool:
			continue
		if p.has(it[0]) or b & int(it[1]):
			p[it[0]] = b & int(it[1]) != 0
	if p.get("sign") is int:
		p["sign"] = r["sign"]
	if p.get("goods") is Array:
		p["goods"] = r["goods"].duplicate()
	if p["kind"] != r["kind"] and (r["kind"] == "deco" or p["kind"] == "deco"):
		p["kind"] = r["kind"]
	if b & Has.BARE and not p["cols"].is_empty():
		p["cols"] = []
		if g.town != null and by_name.get(p["net"]) == p:
			g.town.free_tiles(p["pos"], 2)
	elif not b & Has.BARE and p["cols"].is_empty():
		p["cols"] = p.get("cols0", [])
	p["sig"] = _sig(p)
	if had and not was[0] & Has.TAKEN and not net.guest():      # взяли разом, а я ещё не успел сказать: скажу
		p["sig"] = was
	if p["kind"] == "keychest" and p["taken"] and town != null and p.has("cell"):
		town.gone[town.cells[p["cell"]]["id"]] = true
	if p["taken"] and had and p["name"] == "line" and net.guest():
		g.Robe.lost(g, p)
	# взял из-под руки: своё дело с этой вещью кончено
	var h = g.hero
	if p["taken"] and not was[0] & Has.TAKEN and net.role != net.OFF:
		if h.steal != null and h.steal.get("obj") is Dictionary and is_same(h.steal["obj"], p) or h.pick != null and h.pick.get("obj") is Dictionary and is_same(h.pick["obj"], p):
			h.steal = null
			h.pick = null
			g._say("%s забрал это раньше тебя." % net.friend_name, 2.5)


# ---------- упавшее на землю ----------

func _fell(g, p: Dictionary) -> void:
	var id := randi()
	p["net"] = id
	p["cols0"] = p["cols"]
	p["sig"] = _sig(p)
	by_name[id] = p
	var r := {"id": id, "spot": spot, "cell": 255 if town == null or spot != 0 else town.cell_at(p["pos"]), "name": p["name"], "kind": p["kind"], "pos": p["pos"], "label": String(p.get("label", "")),
		"spr": String(p.get("spr", "")), "wid": String(p.get("wid", "")), "dur": int(p.get("dur", 0)), "value": int(p.get("value", 0)), "amount": int(p.get("amount", 0)), "time": float(p.get("time", 0.3)), "bag": String(p.get("bag_kind", "")), "item": p.get("bag_item", {})}
	things[id] = r
	_send_thing(r)


func _send_thing(r: Dictionary) -> void:
	var p = net.Pen.new(net.Msg.THING)
	p.s.put_u32(r["id"])
	p.s.put_u32(r["spot"])
	p.s.put_u8(r["cell"])
	p.s.put_u8(maxi(0, KINDS.find(r["kind"])))
	p.s.put_float(r["pos"].x)
	p.s.put_float(r["pos"].y)
	p.s.put_u16(clampi(r["dur"], 0, 999))
	p.s.put_u16(clampi(r["value"], 0, 999))
	p.s.put_u8(clampi(r["amount"], 0, 20))
	p.s.put_float(clampf(r["time"], 0.0, 5.0))
	for k in ["name", "label", "spr", "wid", "bag"]:
		p.text(String(r[k]).left(40))
	var it: Dictionary = r["item"]
	for k in ["k", "id", "from", "src"]:
		p.text(String(it.get(k, "")).left(40))
	p.s.put_u16(clampi(int(it.get("dur", 0)), 0, 999))
	p.s.put_u16(clampi(int(it.get("max", 0)), 0, 999))
	p.s.put_u8(1 if it.get("bad", false) else 0)
	net.say(p)


func on_thing(g, l) -> bool:
	var side: float = maxf(net.Lanes.SIZE.x, net.Lanes.SIZE.y) * TS
	var r := {"id": l.u32(), "spot": l.u32(), "cell": l.u8(), "kind": l.u8(), "pos": Vector2(l.num(0.0, side), l.num(0.0, side)), "dur": l.u16(), "value": l.u16(), "amount": l.u8(), "time": l.num(0.0, 5.0)}
	for k in ["name", "label", "spr", "wid", "bag"]:
		r[k] = l.text(40)
	var it := {}
	for k in ["k", "id", "from", "src"]:
		it[k] = l.text(40)
	it["dur"] = l.u16()
	it["max"] = l.u16()
	it["bad"] = l.u8() == 1
	if not l.done() or r["kind"] >= KINDS.size() or not KINDS[r["kind"]] in FALLEN or things.size() > 400 or r["dur"] > 999 or r["value"] > 999 or r["amount"] > 20:
		return false
	r["kind"] = KINDS[r["kind"]]
	# только то, что игра знает сама: чужое название картинки или вещи не примем
	if not r["name"] in FALLEN_NAMES:
		return false
	if r["bag"] != "":
		var id: String = it["id"]
		if r["kind"] != "drop" or r["bag"] == "weapon" and (not g.WEAPONS.has(id) or id in g.BLADES or it["k"] != "weapon") or r["bag"] in ["food", "loot"] and not g.GOODS.has(id) or not r["bag"] in ["weapon", "food", "loot"]:
			return false
		var info: Dictionary = g.WEAPONS[id] if r["bag"] == "weapon" else g.GOODS[id]
		r["label"] = g.Svoe.name_of(g, id, it) if r["bag"] == "weapon" else info["name"]
		r["spr"] = info["spr"]
		r["wid"] = id
		r["item"] = {"k": "weapon", "id": id, "dur": it["dur"], "max": it["max"], "src": it["src"]} if r["bag"] == "weapon" else ({"k": "food", "id": id, "bad": it["bad"]} if r["bag"] == "food" else {"id": id, "from": it["from"]})
	else:
		r["spr"] = ""
		r["item"] = {}
		if r["kind"] == "drop" and (not g.WEAPONS.has(r["wid"]) or r["wid"] in g.BLADES):
			return false
	things[r["id"]] = r
	return true


func _unlay(where: int) -> void:
	for id in things:
		if things[id]["spot"] == where:
			by_name.erase(id)


# положить на землю то, что друг уронил здесь же
func _lay(g, here := -1) -> void:
	if here < 0:
		here = net._home(g)
	for id in things:
		if by_name.has(id) or things[id]["spot"] != here:
			continue
		var r: Dictionary = things[id]
		var extra := {"pos": r["pos"], "label": r["label"], "time": r["time"], "net": id}
		if r["wid"] != "":
			extra["wid"] = r["wid"]
			extra["dur"] = r["dur"]
		if r["spr"] != "":
			extra["spr"] = r["spr"]
		if r["value"] > 0:
			extra["value"] = r["value"]
		if r["amount"] > 0:
			extra["amount"] = r["amount"]
		if r["bag"] != "":
			extra["bag_kind"] = r["bag"]
			extra["bag_item"] = r["item"].duplicate(true)
		var p: Dictionary = g._prop(r["name"], 0.0, 0.0, [], false, r["kind"], extra)
		p["cols0"] = []
		p["sig"] = _sig(p)
		by_name[id] = p


# ---------- дома ----------

func _tell_homes(g) -> void:
	for k in HOUSE:
		var d: Dictionary = g.houses.get(k)
		for id in d:
			var key := "%s/%s" % [k, id]
			if homes.get(key) == int(d[id]):
				continue
			homes[key] = int(d[id])
			var p = net.Pen.new(net.Msg.HOME)
			p.s.put_u8(HOUSE.find(k))
			p.text(String(id).left(24))
			p.s.put_u16(clampi(int(d[id]) + 1000, 0, 65535))
			net.say(p)


func on_home(g, l) -> bool:
	var k: int = l.u8()
	var id: String = l.text(24)
	var x: int = l.u16() - 1000
	if not l.done() or k >= HOUSE.size() or x < -1000 or g.houses.get(HOUSE[k]).size() > 4000:
		return false
	if HOUSE[k] == "trust":
		x = clampi(x, -g.houses.LIMIT, g.houses.LIMIT)
	g.houses.get(HOUSE[k])[id] = x
	homes["%s/%s" % [HOUSE[k], id]] = x
	return true


# ---------- утро ----------

# рядом с куском кто-то из двоих
func _watched(g, c: Dictionary) -> bool:
	var box: Rect2 = town.area(c).grow_individual(town.NEAR.x, town.NEAR.y, town.NEAR.x, town.NEAR.y)
	if net._where(g) != net.Place.LAIR and box.has_point(net.street_pos(g)):
		return true
	return net.with_friend() and net.ghost_at["place"] != net.Place.LAIR and box.has_point(net.last_street)


func _mornings(g) -> void:
	if town == null or days.size() != 16:
		return
	var live: bool = net._where(g) == net.Place.STREET
	for c in town.cells:
		var n: int = c["n"]
		if net.role == net.HOST and days[n] < g.day_n and g._clock_is_day() and not _watched(g, c):
			days[n] = g.day_n
			_forget(n)
			var p = net.Pen.new(net.Msg.CELL)
			p.s.put_u8(n)
			p.s.put_u16(g.day_n)
			net.say(p)
		if live and int(c.get("day", 0)) != int(days[n]) and n != town.now:
			town._refill(g, c)
			return


func on_cell(_g, l) -> bool:
	var n: int = l.u8()
	var day: int = l.u16()
	if net.role != net.GUEST or not l.done() or n > 15 or days.size() != 16:
		return false
	days[n] = day
	_forget(n)
	return true


# утром в куске всё новое: старые записи о нём не нужны
func _forget(n: int) -> void:
	for d in [ledger, things]:
		for id in d.keys():
			if d[id]["cell"] == n:
				d.erase(id)
				by_name.erase(id)


# ---------- начало и конец ----------

# хозяин: друг стучится, город с этой минуты общий
func pin(g) -> void:
	if pinned:
		return
	ledger = {}
	things = {}
	homes = {}
	town = null
	if net._where(g) == net.Place.STREET:
		town = g.town
	elif g.houses.on:
		town = g.houses.run["town"]
	elif not g.deep.run.is_empty():
		town = g.deep.run["town"]
	if town == null:
		salt = randi()         # хозяин дома: в город оба выйдут в новую расстановку
		days = []
		for n in 16:
			days.append(g.day_n)
	else:
		days = town.cells.map(func(c): return int(c["day"]))
		by_name = {}
		for p in town.props_all:
			if p.has("sig0"):
				by_name[p["net"]] = p
				p["sig"] = p["sig0"]      # друг уходил и вернулся: всё, что тут изменилось, расскажем заново
			elif p.has("net"):
				p.erase("net")            # и уроненное тоже
		for e in town.people_all:
			if e.net != 0:
				net.men.by_id[e.net] = e
	pinned = true


# хозяин: друг вошёл, рассказать ему всё, что уже случилось
func catch_up(g) -> void:
	for r in ledger.values():
		_send_prop(r)
	for r in things.values():
		_send_thing(r)
	if town != null:
		spot = 0
		_scan(g, town.props_all)
	homes = {}
	_tell_homes(g)


func drop() -> void:
	pinned = false
	ledger = {}
	things = {}
	homes = {}
	by_name = {}
	town = null


# ---------- убитые торговцы (mourn.gd) ----------

func write_mourn(g, p) -> void:
	var all: Array = g.Mourn.pack().slice(0, 60)
	p.s.put_u8(all.size())
	for q in all:
		p.text(String(q[0]).left(40))
		p.s.put_u16(clampi(q[1], 0, 65535))
		p.s.put_u8(q[2])
		p.s.put_u8(q[3])
	var days: Array = g.Mourn.log.slice(-20)
	p.s.put_u8(days.size())
	for d in days:
		p.s.put_u16(clampi(d, 0, 65535))


func read_mourn(l) -> Array:
	var all := []
	for k in l.u8():
		var q := [l.text(40), l.u16(), clampi(l.u8(), 1, 99), l.u8() & 3]
		if not l.ok:
			return [[], []]
		all.append(q)
	var days := []
	for k in l.u8():
		days.append(l.u16())
	return [all, days]


# id — кого только что убили, пусто — заплатили или узнали
func mourn(g, id: String) -> void:
	if net.role == net.OFF or not net.there:
		return
	var p = net.Pen.new(net.Msg.MOURN)
	p.text(id.left(40))
	write_mourn(g, p)
	net.say(p)


func on_mourn(g, l) -> bool:
	var id: String = l.text(40)
	var got := read_mourn(l)
	if not l.done():
		return false
	g.Mourn.unpack(got[0], got[1])
	if id != "":
		g.Mourn.gone(g, id)
	return true
