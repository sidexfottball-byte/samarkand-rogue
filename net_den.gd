extends RefCounted
# Общее логово и зиндан вдвоём. Логово хозяйское: сундук (g.bank), покупки и мебель меняет только его компьютер,
# друг просит письмом ASK и получает готовое состояние письмом DEN. Кошелёк (g.own_purse) и сумка у каждого свои.
const TS := 48.0
const REST := 1.0              # чаще не сохраняем, сколько бы просьб ни пришло
const SENTENCE := 90.0         # столько секунд сидят вдвоём за каждый день срока: общие часы ради одного не мотаем
const HAUL := 4.0              # столько тянут верёвку
const REACH := 110.0
const PIT := Vector2(10.5, 17.0)      # решётка над ямой: темница во дворце
const MINE := ["exit", "kit", "upgrade", "chest", "cloth", "table", "mirror"]     # чем в чужом логове пользуется друг
const CARRIED := ["coins", "purse0", "bag", "inv", "weapon", "holster", "furn", "found", "new_clothes", "letters"]
enum Ask {PUT, TAKE, UP, KIT, CLOTH, FURN, BLADE, CLOTHES, PURSE, FOOD}

var net
var sent := PackedByteArray()  # что друг уже знает о логове
var send_t := 0.0
var save_t := -1.0
var told := -1                 # какой кошелёк хозяин записал за гостем
var loot = null                # вор, каким его взяли: добыча вернётся, если вытащит друг
var haul := -1.0               # тянем друга из ямы: сколько уже секунд
var haul_at := Vector2.ZERO
var free_t := 0.0              # уже вытащил: пока друг вылезает, второй раз не предлагаем


func _init(n) -> void:
	net = n


func drop() -> void:
	sent = PackedByteArray()
	told = -1
	loot = null
	haul = -1.0
	send_t = 0.0


# вдвоём ли играем: тогда сундук общий, а кошелёк свой
func on(g) -> bool:
	return g.foreign or net.there


func tick(g, dt: float) -> void:
	if save_t >= 0.0:
		save_t -= dt
		if save_t < 0.0:
			g._save()
	if net.role == net.HOST:
		send_t -= dt
		if send_t <= 0.0:
			send_t = 0.2
			var now := _state(g)
			if now != sent:
				sent = now
				var p = net.Pen.new(net.Msg.DEN)
				p.s.put_data(now)
				net.say(p)
	elif g.own_purse != told:
		told = g.own_purse
		_ask(Ask.PURSE, told)
	free_t = maxf(0.0, free_t - dt)
	_pull(g, dt)


# друг ушёл: своё из кошелька возвращается в сундук
func alone(g) -> void:
	if g.own_purse > 0 and not on(g) and g.mode == "lair":
		g.bank += g.own_purse
		g.own_purse = 0
		g._save()


# ---------- сундук и покупки ----------

func _ask(what: int, n: int) -> void:
	var p = net.Pen.new(net.Msg.ASK)
	p.s.put_u8(what)
	p.s.put_u32(maxi(0, n))
	net.say(p)


# просьба друга. Цены и место в сундуке считает хозяин, лишнего друг не возьмёт
func on_ask(g, l) -> bool:
	var what: int = l.u8()
	var n: int = l.u32()
	if not l.done() or net.role != net.HOST:
		return false
	match what:
		Ask.PUT:
			if n > 100000:
				return false
			var put := clampi(g._bank_cap() - g.bank, 0, n)
			g.bank += put
			if put < n:
				_give(n - put)
			if put > 0:
				_news(g, "%s положил в общий сундук %d." % [net.friend_name, put])
		Ask.TAKE:
			var take := mini(mini(n, 50), g.bank)
			g.bank -= take
			if take > 0:
				_give(take)
				_news(g, "%s взял из общего сундука %d." % [net.friend_name, take])
		Ask.UP:
			if n >= g.UPGRADES.size():
				return false
			var u: Dictionary = g.UPGRADES[n]
			var cost: int = g._up_cost(u["id"])
			if cost < 0 or g.bank < cost:
				return true
			g.bank -= cost
			g.up[u["id"]] = g._up(u["id"]) + 1
			_news(g, "%s купил в логово: %s." % [net.friend_name, String(u["name"]).to_lower()])
		Ask.KIT:
			if n >= g.KIT_ORDER.size():
				return false
			var id: String = g.KIT_ORDER[n]
			if id in g.kits_own or g.KITS[id].has("forged") or g.bank < int(g.KITS[id]["cost"]):
				return true
			g.bank -= int(g.KITS[id]["cost"])
			g.kits_own.append(id)
			_news(g, "%s купил в логово: %s." % [net.friend_name, String(g.KITS[id]["name"]).to_lower()])
		Ask.CLOTH, Ask.CLOTHES:
			if n >= g.CLOTHES.size():
				return false
			var id: String = g.CLOTHES.keys()[n]
			if id in g.clothes_own:
				return true
			if what == Ask.CLOTH:
				var price := int(g.CLOTHES[id]["price"])
				if price < 0 or g.bank < price:
					return true
				g.bank -= price
			g.clothes_own.append(id)
			_news(g, "%s принёс в логово: %s." % [net.friend_name, String(g.CLOTHES[id]["name"]).to_lower()])
		Ask.FURN:
			if n >= g.FURN.size():
				return false
			var id: String = g.FURN.keys()[n]
			if int(g.furn_stock.get(id, 0)) >= 20:
				return true
			g.furn_stock[id] = int(g.furn_stock.get(id, 0)) + 1
			g.hot_stock[id] = int(g.hot_stock.get(id, 0)) + 1
			_news(g, "%s принёс в логово: %s." % [net.friend_name, String(g.FURN[id]["name"]).to_lower()])
		Ask.BLADE:
			if n >= g.BLADES.size():
				return false
			var id: String = g.BLADES.keys()[n]
			if g.blades_own.has(id):
				return true
			g.blades_own[id] = {"read": false, "days": -1}
			_news(g, "%s принёс в логово: %s." % [net.friend_name, String(g.BLADES[id]["name"]).to_lower()])
		Ask.FOOD:
			if n >= g.INGREDIENTS.size():
				return false
			var id: String = g.INGREDIENTS.keys()[n]
			if int(g.larder.get(id, 0)) < 1000:
				g.larder[id] = int(g.larder.get(id, 0)) + 1
		Ask.PURSE:
			if n > 100000:
				return false
			if g.guests.size() >= 20 and not g.guests.has(net.friend_name):
				g.guests.erase(g.guests.keys()[0])
			g.guests[net.friend_name] = n
		_:
			return false
	if save_t < 0.0:
		save_t = REST
	return true


func _news(g, text: String) -> void:
	if g.mode == "lair":
		g._lair_say(text)
	else:
		g._say(text, 4.0)


func _give(n: int) -> void:
	var p = net.Pen.new(net.Msg.GIVE)
	p.s.put_u32(n)
	net.say(p)


func on_give(g, l) -> bool:
	var n: int = l.u32()
	if not l.done() or n > 100000 or net.role != net.GUEST:
		return false
	g.own_purse += n
	return true


# логово письмом: деньги, покупки, комнаты, мебель
func _state(g) -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_u32(clampi(g.bank, 0, 1000000))
	for u in g.UPGRADES:
		s.put_u8(g._up(u["id"]))
	s.put_u32(_mask(g.KIT_ORDER, g.kits_own))
	s.put_u32(_mask(g.CLOTHES.keys(), g.clothes_own))
	s.put_u32(_mask(g.ROOMS.map(func(r): return r["id"]), g.rooms_open))
	var keys: Array = g.den.SLOTS.keys()
	s.put_u32(_mask(keys, g.placed.keys()))
	for key in keys:
		if g.placed.has(key):
			_spot(s, g.den.spot(g, key, g.den.SLOTS[key]), int(g.furn_pos[key][2]) if g.furn_pos.has(key) else 0)
	var list: Array = g.decor.slice(0, 60)
	s.put_u8(list.size())
	for d in list:
		s.put_u8(g.den.DECOR.keys().find(d["id"]))
		_spot(s, Vector2(d["x"], d["y"]), int(d.get("turn", 0)))
	var ids: Array = g.museum.ITEMS.map(func(it): return it[0])
	for st in [g.museum.WAITS, g.museum.SHOWN]:
		s.put_u16(_mask(ids, ids.filter(func(id): return g.museum.state.get(id, 0) == st)))
	return s.data_array


func _spot(s: StreamPeerBuffer, at: Vector2, turn: int) -> void:
	s.put_u16(clampi(int(at.x), 0, 4000))
	s.put_u16(clampi(int(at.y), 0, 4000))
	s.put_u8(turn & 3)


static func _mask(all: Array, own: Array) -> int:
	var m := 0
	for i in all.size():
		if all[i] in own:
			m |= 1 << i
	return m


static func _pick(all: Array, m: int) -> Array:
	return range(all.size()).filter(func(i): return m & (1 << i) != 0).map(func(i): return all[i])


func on_den(g, l) -> bool:
	if net.role != net.GUEST:
		return false
	var money: int = l.u32()
	var ups := {}
	for u in g.UPGRADES:
		ups[u["id"]] = mini(l.u8(), u["costs"].size())
	var kits := _pick(g.KIT_ORDER, l.u32())
	var clothes := _pick(g.CLOTHES.keys(), l.u32())
	var rooms := _pick(g.ROOMS.map(func(r): return r["id"]), l.u32())
	var has := _pick(g.den.SLOTS.keys(), l.u32())
	var stand := {}
	for key in has:
		stand[key] = [float(l.u16()), float(l.u16()), l.u8() & 3]
	var things := []
	for k in l.u8():
		var i: int = l.u8()
		var it := {"x": float(l.u16()), "y": float(l.u16()), "turn": l.u8() & 3}
		if not l.ok or i >= g.den.DECOR.size():
			return false
		it["id"] = g.den.DECOR.keys()[i]
		things.append(it)
	var ids: Array = g.museum.ITEMS.map(func(it): return it[0])
	var shelf := {}
	for st in [g.museum.WAITS, g.museum.SHOWN]:
		for id in _pick(ids, l.u16()):
			shelf[id] = st
	if not l.done() or money > 1000000:
		return false
	g.bank = money
	g.up = ups
	g.kits_own = kits
	if not g.kit in kits:
		g.kit = "sling"
	g.clothes_own = clothes
	g.rooms_open = rooms
	g.placed = {}
	g.furn_pos = {}
	for key in has:
		var room := String(key).get_slice(":", 0)
		for r in g.ROOMS:
			if r["id"] == room and int(String(key).get_slice(":", 1)) < r["slots"].size():
				g.placed[key] = r["slots"][int(String(key).get_slice(":", 1))]
				g.furn_pos[key] = stand[key]
	g.decor = things
	g.museum.state = shelf
	return true


# что из чужого рюкзака ложится в общее логово, а не в карман: мебель, клинки, одежда
func bring(g) -> void:
	if not g.foreign:
		return
	for it in [[Ask.FURN, g.hero.furn, g.FURN.keys()], [Ask.BLADE, g.hero.found, g.BLADES.keys()], [Ask.CLOTHES, g.hero.new_clothes, g.CLOTHES.keys()]]:
		for id in it[1]:
			if id in it[2]:
				_ask(it[0], it[2].find(id))
	g.hero.furn = []
	g.hero.found = []


# еда, которую гость купил или стащил, нужна там, где готовят
func food(g, id: String) -> void:
	_ask(Ask.FOOD, g.INGREDIENTS.keys().find(id))


# добыча после дела: в свой кошелёк. Друг о ней не узнает
func pocket(g, amount: int) -> void:
	g.own_purse = mini(g.own_purse + amount, 100000)
	g.bank_overflow = 0


# вещи логова, когда вас двое: сундук общий, у гостя остаётся только его дело
func objects(g, out: Array) -> void:
	for o in out:
		var kind: String = o["kind"]
		if kind == "chest":
			o["verb"] = "положить в общий сундук 50"
			o["info"] = "у тебя %d, в сундуке %d из %d" % [g.own_purse, g.bank, g._bank_cap()]
			o["act"] = func(): return _put(g)
			o["done"] = "В сундуке"
			o["fail"] = "Кошелёк пуст" if g.own_purse <= 0 else "Сундук полон"
			o["alt"] = "взять 50"
			o["alt_act"] = func(): _take(g)
		elif not g.foreign:
			continue
		elif not kind in MINE:
			o["act"] = func(): return false
			o["fail"] = "Здесь решает хозяин"
			for k in ["alt", "sell", "sell_price", "sale_item", "cover", "price", "keep"]:
				o.erase(k)
		elif kind == "upgrade" and int(o["price"]) >= 0:
			o["act"] = func(): return _buy(g, Ask.UP, g.UPGRADES.map(func(u): return u["id"]).find(o["id"]), int(o["price"]))
		elif kind == "kit" and int(o["price"]) >= 0:
			o["act"] = func(): return _buy(g, Ask.KIT, g.KIT_ORDER.find(o["id"]), int(o["price"]))
		elif kind == "cloth":
			o.erase("alt")
			if int(o["price"]) >= 0:
				o["act"] = func(): return _buy(g, Ask.CLOTH, g.CLOTHES.keys().find(o["id"]), int(o["price"]))


func _buy(g, what: int, n: int, price: int) -> bool:
	if g.bank < price:
		return false
	g.bank -= price        # тут же поправит письмо хозяина
	_ask(what, n)
	return true


func _put(g) -> bool:
	var n := mini(mini(50, g.own_purse), g._bank_cap() - g.bank)
	if n <= 0:
		return false
	g.own_purse -= n
	g.bank += n
	if g.foreign:
		_ask(Ask.PUT, n)
	g._save()
	return true


func _take(g) -> void:
	var n := mini(50, g.bank)
	if n <= 0:
		g._lair_say("В сундуке пусто.")
		return
	g.bank -= n
	if g.foreign:
		_ask(Ask.TAKE, n)      # монеты придут ответом
	else:
		g.own_purse += n
	g._save()


# ---------- друг рядом в логове ----------

func friend_here(g) -> bool:
	return net.with_friend() and net.ghost_at["place"] == net.Place.LAIR and g.mode == "lair" and g.jail == null


func draw_friend(g, c) -> void:
	var h = net.ghost
	net.as_ghost(g, func():
		if g.Meals.HOW.has(h.show.get("thing", "")) and h.show.get("move", "") != "":
			g.Meals.at_home(g, c, h.pos, g._has_furn("dastarkhan"), PI / 2.0 - 0.5, h.show["thing"], int(h.show["frame"]) % g.Meals.FRAMES, h.show["part"])
			return
		g.streets.person(c, g._hero_style(), h.pos, Vector2.from_angle(h.face), g.time, not h.moving, h.gait))
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(net.friend_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	g._ink(c, f, h.pos + Vector2(-w * 0.5, -96), net.friend_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color("7ee0ff"))


# ---------- зиндан ----------

# попался: что было при нём, лежит у стражи, пока друг не вытащит
func caught(g) -> void:
	loot = null
	if on(g) and g.hero != null:
		loot = {"trophies": g.trophies}
		for k in CARRIED:
			loot[k] = g.hero.get(k)


func sentence(g) -> void:
	if on(g):
		g.jail["left"] = SENTENCE * int(g.jail["days"])


# сидят вдвоём по общим часам: ни спать, ни мотать время нельзя
func jail(g, dt: float) -> bool:
	if not on(g):
		return false
	g.jail["left"] = float(g.jail.get("left", SENTENCE)) - dt
	if g.jail["left"] <= 0.0:
		g._jail_free("Отпустили. Добыча осталась у стражи.", false)
		return true
	return false


func jail_objects(g, out: Array) -> Array:
	if not on(g):
		return out
	return out.filter(func(o): return not o["kind"] in ["bed", "window", "hole"])


func jail_act(g, k: int, roll: float) -> bool:
	if k == 2:
		var cost: int = g._jail_bribe_cost()
		if g.own_purse < cost:
			g._lair_say("Мало монет: в кошельке %d." % g.own_purse)
			return false
		g.own_purse -= cost
		if roll < 0.7:
			g._jail_free("Надзиратель взял %d и открыл дверь. Добыча осталась у стражи." % cost, true)
			return true
		g.jail["left"] += 30.0
		g._lair_say("Взял монеты и донёс: сидеть дольше.")
	elif k == 3:
		g.jail["left"] += 30.0
		g._lair_say("Проснулся! Сидеть дольше.")
	return false


func jail_title(g) -> String:
	var s := int(ceilf(g.jail.get("left", 0.0)))
	return "Отпустят: %d:%02d" % [s / 60, s % 60]


func jail_hint() -> String:
	if friend_caught():
		return "%s тоже в зиндане. Кто выйдет первым, может вытащить другого" % net.friend_name
	return "%s может вытащить тебя: темница во дворце. Тогда добыча останется при тебе" % net.friend_name


# яма с решёткой в темнице дворца
func pit_pos(g) -> Vector2:
	return (g.town.cell_off("palace") + PIT) * TS


func friend_caught() -> bool:
	return net.with_friend() and net.ghost_at["place"] == net.Place.JAIL


func pit_target(g) -> Dictionary:
	if not friend_caught() or haul >= 0.0 or free_t > 0.0 or g.town == null or net._where(g) != net.Place.STREET:
		return {}
	var at := pit_pos(g)
	if g.hero.pos.distance_to(at) > REACH:
		return {}
	return {"type": "use", "obj": {"pos": at, "use": func(gm, _p): _start(gm)}, "label": "Вытащить: %s" % net.friend_name}


func _start(g) -> void:
	haul = 0.0
	haul_at = g.hero.pos
	g._sfx("dig", null, -2.0)


func _pull(g, dt: float) -> void:
	if haul < 0.0:
		return
	if not friend_caught() or g.hero.dead or g.hero.hurt_t > 0.0 or g.hero.pos.distance_to(haul_at) > 14.0:
		haul = -1.0
		return
	var was := haul
	haul += dt
	if int(haul) != int(was):
		g._noise(g.hero.pos, 3.0, true)       # решётка скрежещет: стража рядом услышит
		g._sfx("dig", null, 0.0)
	if haul >= HAUL:
		haul = -1.0
		free_t = 10.0
		net.say(net.Pen.new(net.Msg.RESCUE))
		g._float("Вытащил!", pit_pos(g) + Vector2(-34, -90), Color("7ee0a0"))


# друг вытащил: вылезаем рядом с ним, добыча при себе
func on_rescue(g, l) -> bool:
	if not l.done():
		return false
	if g.jail == null or g.mode != "lair" or net.ghost_at.get("place", -1) != net.Place.STREET:
		return true
	var mine = loot
	loot = null
	g._jail_free("", true)
	g.daytime = g._clock_is_day()
	g._new_run()
	g.own_purse += g.hero.coins       # кошелёк на базар сейчас ни к чему
	g.hero.coins = 0
	if mine != null:
		for k in CARRIED:
			g.hero.set(k, mine[k])
		g.trophies = mine["trophies"]
	g.deep._place_hero(g, pit_pos(g) + Vector2(0, 40))
	g.town.tick = 0.0
	g.town.still_t = 0
	g.town.stream(g, 1.0)
	g.town.ready_now(g)              # пол дворца сразу, а не через пару секунд
	g.blink = 1.0
	g._say("%s вытащил тебя из зиндана. Добыча при тебе, уходите!" % net.friend_name, 6.0)
	return true


func draw_pit(g) -> void:
	var c: CanvasItem = g.world
	var at := pit_pos(g)
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
	c.draw_circle(Vector2.ZERO, 50.0, Color("5d4a38"))
	c.draw_circle(Vector2.ZERO, 44.0, Color("31251c"))
	c.draw_circle(Vector2(0, 5), 40.0, Color("0b0807"))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in range(-2, 3):
		var x := k * 16.0
		var h := sqrt(maxf(0.0, 44.0 * 44.0 - x * x)) * 0.62
		c.draw_rect(Rect2(at.x + x - 2, at.y - h, 5, h * 2.0), Color("5e5e6b"))
		c.draw_rect(Rect2(at.x + x - 2, at.y - h, 2, h * 2.0), Color("9a9aaa"))
	for y in [-12.0, 10.0]:
		var w := sqrt(maxf(0.0, 44.0 * 44.0 - pow(y / 0.62, 2.0)))
		c.draw_rect(Rect2(at.x - w, at.y + y, w * 2.0, 4), Color("6d6d7a"))
	if haul >= 0.0:
		c.draw_line(at, g.hero.pos + Vector2(0, -34), Color("c9a552"), 3.0)
		c.draw_rect(Rect2(at.x - 32, at.y - 74, 64, 9), Color(0, 0, 0, 0.75))
		c.draw_rect(Rect2(at.x - 30, at.y - 72, 60.0 * haul / HAUL, 5), Color("7ee0a0"))
