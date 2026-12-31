extends RefCounted
# Дома города изнутри. Дверь есть у каждого фасада, внутри своя маленькая карта (house_plans.gd), мебель в house_art.gd.
# Пока вор в доме, город стоит на месте и ждёт: как у подземелья, поэтому кадр не тяжелеет.
# Хозяева днём ходят по дому, ночью спят и просыпаются от шума. Крикнут — войдёт стража и заглянет в укрытия.
# Совесть: у каждого места города память (trust). Обокрал бедняка — минус, подкинул монет — плюс.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Art := preload("res://house_art.gd")
const Motes := preload("res://motes.gd")
const Plans := preload("res://house_plans.gd")
const Places := preload("res://places.gd")
const Tricks := preload("res://tricks.gd")
const Strangers := preload("res://strangers.gd")
const Alleys := preload("res://alleys.gd")
const Caravan := preload("res://caravan.gd")
const Yard := preload("res://yard.gd")
const Shop := preload("res://shop.gd")
const Works := preload("res://works.gd")
const Guild := preload("res://guild.gd")
const Bath := preload("res://bath.gd")
const Vaults := preload("res://vaults.gd")
const Bosses := preload("res://bosses.gd")
const Sneaks := preload("res://sneaks.gd")
const Siab := preload("res://siab.gd")
const Doves := preload("res://doves.gd")

const NAMES := {"poor": "Дом бедняка", "upper": "Дом с балаханой", "rich": "Дом богача", "tea": "Чайхана", "bath": "Баня", "mine": "Твоя лавка", "site": "Стройка", "ruin": "Разбитый дом", "guild": "Дом гильдии воров", "roofs": "Крыши Трущоб", "vault": "Старый лаз", "boss": "Зал"}
# вид дома может задать фасад (city.gd: kind, door): тогда снаружи и внутри одно и то же, а дверь уже нарисована
const LOOKS := {"poor": "poor", "balahana": "upper", "town": "upper", "rich": "rich", "tea": "tea", "bath": "bath"}
const DOORS := {"poor": "door_poor", "rich": "door_rich", "tea": "door_tea", "bath": "door_bath"}
# сколько из десяти домов бедные и богатые, остальные с балаханой
const MIX := {"rich": [0, 7], "slums": [10, 0], "village": [8, 0], "oldgrave": [8, 0], "craft": [4, 1], "bazaar": [2, 3], "registan": [2, 3], "gur": [5, 2], "caravan": [5, 1]}
const SHUT := ["palace"]           # за этими фасадами не дома: дворцовый сад
const NO_ROOM := ["garden", "square", "entrance"]
const REST := 4                    # через сколько дней обчищенный дом снова полон
const GIFT := 5
const COP_WAIT := 6.0
const LIMIT := 5

# что помнит город: уходит в сохранение
var trust := {}                    # место -> от -5 до 5
var robbed := {}                   # дом -> день, когда обчистили
var dropped := {}                  # дом -> что вор выбросил здесь за эту вылазку
var opened := {}                   # тайник дома -> день
var gave := {}                     # дом -> день подарка
var tips := {}                     # дом, о котором проболтались в чайхане
var heard := {}                    # чайхана -> день, когда подслушал

var doors: Array = []              # {id, cell, kind, trade, at, site}
var near_map := {}
var on := false
var run := {}                      # что осталось снаружи
var home := {}                     # дом, где вор сейчас
var plan = null
var hides: Array = []
var stripped := {}                   # что из мебели унесли: "дом|вещь|место" -> день, хозяева заведут новое через REST дней
var loots: Array = []
var folk: Array = []               # хозяева и гости
var cops: Array = []
var cop_t := -1.0
var cover_t := -1.0                # соседи прикрывают: сколько осталось до «ушли»
var raised := false                # здесь уже кричали
var stole := false
var in_t := 0.0
var creaks: Array = []
var steam: Array = []
var flat: Array = []


func data() -> Dictionary:
	return {"trust": trust, "robbed": robbed, "opened": opened, "gave": gave, "tips": tips, "heard": heard, "stripped": stripped}


func restore(d) -> void:
	if not d is Dictionary:
		d = {}
	for k in ["trust", "robbed", "opened", "gave", "tips", "heard", "stripped"]:
		var got = d.get(k, {})
		var out := {}
		if got is Dictionary:
			for id in got:
				out[String(id)] = clampi(int(got[id]), -LIMIT, LIMIT) if k == "trust" else int(got[id])
		set(k, out)


# новый выход или выход в меню: дома больше нет
func reset() -> void:
	if on and run.has("town"):
		run["town"].finish_work()
	on = false
	run = {}
	home = {}
	plan = null
	_forget()
	doors = []
	near_map = {}
	dropped = {}


func _forget() -> void:
	hides = []
	loots = []
	folk = []
	cops = []
	creaks = []
	steam = []
	flat = []
	cop_t = -1.0
	cover_t = -1.0
	raised = false
	stole = false
	in_t = 0.0


# ---------- двери по всему городу ----------

static func _spot_key(p: Vector2) -> Vector2i:
	return Vector2i((p / 400.0).floor())


# зовётся один раз, когда город собран и двери с заказами уже стоят
func settle(g) -> void:
	doors = []
	near_map = {}
	var town = g.town
	var crowd := {}                 # предметы по клеткам: искать соседей быстро
	for p in g.props:
		if p["cols"].is_empty() and p["kind"] == "deco":
			continue
		var k := _spot_key(p["pos"])
		if not crowd.has(k):
			crowd[k] = []
		crowd[k].append(p["pos"])
	for t: Vector2 in town.torches_all:
		var k := _spot_key(t + Vector2(0, 75))
		if not crowd.has(k):
			crowd[k] = []
		crowd[k].append(t + Vector2(0, 75))
	var sites := []
	for id in town.cells.map(func(c): return c["id"]):
		var yard: Dictionary = g.streets.yards.get(id, {})
		for i in yard.get("doors", []).size():
			sites.append([yard["doors"][i], id, i, int(yard["sector"]) + i])
			sites.append([yard["ladders"][i], id, -1, 0])
	var by_cell := {}
	for f: Dictionary in town.fronts_all:
		var base := Vector2(f["p"]) * 3.0
		var tile := Vector2i(f["p"]) / 16
		var c: Dictionary = town.cells[town.cell_at(base + Vector2(96, 24))]
		if c["id"] in SHUT and town.room_name_at(tile.x, tile.y) == "garden" or town.room_name_at(tile.x, tile.y) in NO_ROOM:
			continue
		var d := {"id": "%d_%d" % [f["p"].x, f["p"].y], "cell": c["id"], "seed": int(f["seed"]), "kind": "", "trade": "", "at": Vector2.ZERO, "site": [], "painted": false, "base": base}
		for s in sites:
			if s[2] >= 0 and absf(s[0].y - base.y - 24.0) < 30.0 and s[0].x > base.x and s[0].x < base.x + 192.0:
				d["at"] = s[0]
				d["site"] = [s[1], s[2]]
				d["trade"] = Plans.TRADES[s[3]]
				d["kind"] = {"coins": "rich", "tea": "tea", "garden": "poor"}.get(d["trade"], "upper")
		d["kind"] = LOOKS.get(f.get("kind", ""), d["kind"])
		if d["site"].is_empty():
			var best := -1.0
			for n in range(-1 if f.has("door") else 0, 3):
				var k := (n + int(f["seed"])) % 3
				var at := base + Vector2(38 + 57 * k if n >= 0 else int(float(f["door"]) * 1.5), 24)
				var room := 90.0
				for s in sites:
					room = minf(room, absf(s[0].x - at.x) * 0.9 if absf(s[0].y - at.y) < 40.0 else 90.0)
				var q := _spot_key(at)
				for y in range(-1, 2):
					for x in range(-1, 2):
						for p: Vector2 in crowd.get(q + Vector2i(x, y), []):
							room = minf(room, ((p - at) * Vector2(1.0, 0.8)).length())
				if g._blocked(at, 14.0):
					room = -1.0
				if room > best + 4.0:
					best = room
					d["at"] = at
					d["painted"] = n < 0
				if n < 0 and room >= 26.0:
					break                 # к нарисованной двери можно подойти: она и есть вход
			if best < 26.0:
				continue
		if not by_cell.has(c["id"]):
			by_cell[c["id"]] = []
		by_cell[c["id"]].append(d)
	for id in by_cell:
		_share(id, by_cell[id])
	Yard.mark(g, doors)
	Guild.mark(doors)
	Works.mark(g, doors)
	for d in doors:
		var k := _spot_key(d["at"])
		if not near_map.has(k):
			near_map[k] = []
		near_map[k].append(d)


# кому какой дом: в каждом месте одна чайхана и одна баня, остальное по достатку квартала
func _share(id: String, list: Array) -> void:
	var free := list.filter(func(d): return d["kind"] == "")
	free.sort_custom(func(a, b): return hash(a["id"]) < hash(b["id"]))
	if not list.any(func(d): return d["kind"] == "tea") and free.size() > 3:
		free.pop_back()["kind"] = "tea"
	if not list.any(func(d): return d["kind"] == "bath") and free.size() > 3:
		free.pop_back()["kind"] = "bath"
	var mix: Array = MIX.get(id, [5, 1])
	for k in free.size():
		# доли соблюдаются точно, а кто где, решает зерно: список уже перемешан
		var part := float(k) / free.size() * 10.0
		free[k]["kind"] = "rich" if part < mix[1] else ("poor" if part < mix[1] + mix[0] else "upper")
	doors.append_array(list)


# дверь, у которой стоит вор
func near(p: Vector2, reach: float, g = null) -> Dictionary:
	if on or near_map.is_empty():
		return {}
	var best := minf(44.0, reach)
	var got := {}
	var q := _spot_key(p)
	for y in range(-1, 2):
		for x in range(-1, 2):
			for d in near_map.get(q + Vector2i(x, y), []):
				if d["site"].is_empty() and d["at"].distance_to(p) < best:
					best = d["at"].distance_to(p)
					got = d
	return {} if got.is_empty() else {"type": "house_access", "house": got, "label": _door_label(got, g)}


func _door_label(d: Dictionary, g) -> String:
	if d["kind"] == "mine":
		return Yard.label(d, g)
	if d["kind"] in ["site", "ruin"]:
		return Works.label(d)
	return "Войти: " + NAMES[d["kind"]].to_lower()


func draw_street(g, c: CanvasItem) -> void:
	if on:
		return
	var a := _spot_key(g.cam - Vector2(100, 100))
	var b := _spot_key(g.cam + Vector2(1380, 960))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			for d in near_map.get(Vector2i(x, y), []):
				var foot := Vector2(d["at"].x, floorf(d["at"].y / TS) * TS + 5.0)
				if d["site"].is_empty() and not d["painted"]:
					if DOORS.has(d["kind"]):
						Art.spr(c, DOORS[d["kind"]], foot)
					else:
						Pix.spr(c, "house_door", foot, 3)
				if d["kind"] == "mine":
					Yard.draw_door(g, c, d, foot)
				elif d["kind"] == "guild":
					Guild.draw_door(c, foot)
				elif d["kind"] in ["site", "ruin"]:
					Works.draw_door(g, c, d, foot)
				if d["kind"] == "bath" and Pix.Props.has("puff"):
					Motes.plume(c, foot + Vector2(0, -90), 5, 66.0, 16.0, Color(0.92, 0.96, 0.97, 0.42), g.air.wind, 0.30)
				elif d["kind"] == "bath":
					for k in 4:
						var ph := fmod(g.time * 0.3 + k * 0.25, 1.0)
						c.draw_circle(foot + Vector2(sin(ph * 5.0 + k) * 9.0, -96.0 - ph * 60.0), 6.0 + ph * 12.0, Color(0.9, 0.95, 0.96, (1.0 - ph) * 0.3))
				if tips.has(d["id"]):
					# меловой знак наводчика
					var m := foot + Vector2(38, -58)
					for r: float in [9.0, 5.0]:
						c.draw_arc(m, r, 0.0, TAU, 12, Color(0.95, 0.95, 0.9, 0.85), 2.0)


# ---------- вход и выход ----------

func title(g = null) -> String:
	if on and home["kind"] == "vault":
		return Vaults.Under.title(g) if g != null and Vaults.Under.on(g) else Vaults.SETS[home["trade"]]["name"]
	if on and home["kind"] == "siab":
		return "Ущелье Сиаб"
	if on and home["kind"] == "doves":
		return "Голубятня"
	if on and home["kind"] == "sneak":
		return Sneaks.MAPS[home["trade"]]["name"]
	if on and home["kind"] == "boss":
		if home["trade"] == "palace" and (Bosses.F.get("man", false) or Bosses.F.get("beast", false)):
			return "Покои Зулмат-бека" if Bosses.F.get("man", false) else "За железной дверью"
		return Bosses.LIST[home["trade"]]["hall"]
	return NAMES[home["kind"]] if on else ""


func _chasers(g, r := 420.0, at := Vector2.INF) -> Array:
	var from: Vector2 = g.hero.pos if at == Vector2.INF else at
	return g.enemies.filter(func(e): return not e.dead and not e.gang and not g._is_civ(e) and e.state == "chase" and not e.far and e.pos.distance_to(from) < r)


func enter_site(g, index: int, by_roof := false) -> void:
	for d in doors:
		if d["site"] == [g.streets.area, index]:
			enter(g, d, by_roof)
			return


func liked(id := "") -> int:
	return int(trust.get(home.get("cell", "") if id == "" else id, 0))


func enter(g, d: Dictionary, by_roof := false) -> void:
	if g.town == null or on or d["kind"] == "mine" and Yard.offer(g, d) or Works.door(g, d) or Guild.door(g, d):
		return
	var h = g.hero
	var after := _chasers(g, 420.0, d["at"] if by_roof else Vector2.INF)
	if not after.is_empty() and d["kind"] in ["poor", "upper"] and liked(d["cell"]) < 0:
		g._float("Уходи, вор!", d["at"] + Vector2(-50, -90), Color("ff9a7a"))
		g._say("Махалля помнит обиду: дверь не открыли.", 3.0)
		g._sfx("latch", null, 0.0)
		return
	var town = g.town
	var s = g.streets
	var order: bool = not d["site"].is_empty() and s.ordered(d["site"][1]) and not s.cargo
	s._store()
	run = {"town": town, "at": d["at"], "props": g.props, "enemies": g.enemies, "traps": g.traps, "lamps": g.lamps, "projs": g.projs,
		"chasers": after, "light": g.light_img, "weapon": null, "bath": false}
	for k in ["world", "baked", "solid"]:
		run[k] = g.light_mat.get_shader_parameter(k)
	# мелочь улицы откладываем как есть: на выходе она вернётся без пересчёта
	run["kept"] = []
	for q in [[g.air, ["shade", "birds", "patches", "fruit_trees", "marks", "rows"]], [g.folk, ["kids", "tea", "steam", "walkers"]], [g.streets, ["doors", "ladders", "event_time"]]]:
		for f in q[1]:
			var was = q[0].get(f)
			run["kept"].append([q[0], f, was])
			q[0].set(f, 0.0 if was is float else ({} if was is Dictionary else town._typed(was, [])))
	run["pud"] = _puddle_state(g)
	home = d
	on = true
	_forget()
	plan = Plans.new()
	Plans.lot = Yard.lot_of(d["id"]) if d["kind"] == "mine" else {}
	plan.draft(d["kind"], int(d["seed"]), d["trade"])
	plan.season = town.season
	plan.build()
	g.town = null
	g.lvl = plan
	g._leave_everything()
	g.props = []
	g.enemies = []
	g.traps = []
	g.lamps = []
	g.projs = []
	g.build_off = Vector2.ZERO
	_furnish(g, order)
	g.props.append_array(dropped.get(d["id"], []))
	g.net.world.stamp(g, g.props, d["id"], g.day_n)
	_people(g)
	_clean(g)
	var at: Vector2 = plan.exit_at * TS + Vector2(0, -26)
	if by_roof:
		for p in g.props:
			if p["name"] == "out":
				at = p["pos"] + Vector2(0, 44)
	_place(g, at, -PI / 2.0)
	g.title_t = 0.0
	if d["kind"] == "mine":
		Yard.enter(g)
	elif d["kind"] == "guild":
		Guild.enter(g)
	elif d["kind"] == "vault":
		Vaults.enter(g)
	elif d["kind"] == "boss":
		Bosses.enter(g)
	elif d["kind"] == "sneak":
		Sneaks.enter(g)
	elif d["kind"] == "siab":
		Siab.enter(g)
	elif d["kind"] == "doves":
		Doves.enter(g)
	g._bake_light()
	_dry(g)
	g._sfx("door", null, 0.0)
	var angry := liked() < 0
	if not after.is_empty():
		if d["kind"] in ["poor", "upper"] and liked() > 0:
			cover_t = 6.5
			_host_says(g, "Прячься, брат! Я скажу, что никого нет.")
		else:
			if d["kind"] == "vault" and Vaults.Under.on(g):      # в темноту за вором не лезут
				g._say("Стража осталась наверху. Уходи под городом.", 4.0)
			else:
				cop_t = 3.0
				g._say("Стража видела, куда ты нырнул!", 3.0)
	elif d["kind"] in ["mine", "guild", "roofs", "vault", "boss", "sneak", "siab", "doves"]:
		pass
	elif d["kind"] == "bath":
		g._say("В бане все без оружия: банщик забрал твоё.", 3.5)
	elif d["kind"] == "tea" and g._clock_is_day():
		g._say("Садись рядом с гостями и слушай.", 3.0)
	elif angry and d["kind"] in ["poor", "upper"]:
		g._say("Тут тебя знают и не любят.", 3.0)
	elif not g._clock_is_day():
		g._say("Хозяева спят. Скрипучие половицы обходи.", 3.0)
	if d["kind"] == "bath":
		run["weapon"] = h.weapon
		run["bath"] = true
		h.weapon = null


# лавку расширили или открыли новую комнату, а вор внутри: карта рисуется заново, люди и вещи на местах
func redraw(g) -> void:
	if not on or home["kind"] != "mine":
		return
	var next = Plans.new()
	Plans.lot = Yard.here(g)
	next.draft("mine", int(home["seed"]), home["trade"])
	next.season = plan.season
	next.build()
	plan = next
	g.lvl = next
	Yard.rebuild(g)


func _place(g, at: Vector2, face: float) -> void:
	g.deep._place_hero(g, at)
	g.hero.face = face
	g._update_cam(1.0)
	g.cam_f = g.cam
	g.blink = 1.0


func _clean(g) -> void:
	g.floaters = []
	g.strikes = []
	g.msgs = []


# лужи: маска города остаётся на видеокарте, в доме просто сухо
func _puddle_state(g) -> Dictionary:
	var p = g.puddles
	var out := {"spots": p.spots, "forever": p.forever, "STEP": p.STEP, "keys": {}}
	for k in ["world", "mask", "open"]:
		out["keys"][k] = p.mat.get_shader_parameter(k)
	return out


func _dry(g) -> void:
	var p = g.puddles
	var none := Image.create(4, 4, false, Image.FORMAT_R8)
	var t := ImageTexture.create_from_image(none)
	p.spots = [] as Array[Rect2]
	p.forever = [] as Array[Rect2]
	p.list.clear()
	p._give("world", Vector2(plan.W, plan.H) * TS)
	p._give("mask", t)
	p._give("open", t)


# обратно на улицу. to — где окажется вор, если не у двери; quiet — без тревоги (арест, проверка)
func leave(g, to := Vector2.INF, quiet := false) -> void:
	if not on:
		return
	var town = run["town"]
	var h = g.hero
	Bath.dress(g)
	if run["bath"] and run["weapon"] != null:
		# взятое в бане из сумки возвращается в сумку, банщик отдаёт сданное
		if h.weapon != null and not g.pause.store_weapon(g, h.weapon):
			var spare: Dictionary = h.weapon.duplicate(true)
			spare["k"] = "weapon"
			h.inv.append(spare)
		h.weapon = run["weapon"]
	g._leave_everything()
	Vaults.leave(g)
	Bosses.leave(g)
	Sneaks.leave(g)
	Siab.leave(g)
	Doves.leave(g)
	Yard.building = false
	dropped[home["id"]] = g.props.filter(func(p): return p.get("bag_kind", "") != "" and not p["taken"])
	g.town = town
	g.lvl = town
	g.props = run["props"]
	g.enemies = run["enemies"]
	g.traps = run["traps"]
	g.lamps = run["lamps"]
	g.projs = run["projs"]
	for k in run["kept"]:
		k[0].set(k[1], k[2])
	var pud: Dictionary = run["pud"]
	for k in ["spots", "forever", "STEP"]:
		g.puddles.set(k, pud[k])
	for k in pud["keys"]:
		g.puddles._give(k, pud["keys"][k])
	for k in ["world", "baked", "solid"]:
		g.light_mat.set_shader_parameter(k, run[k])
	g.light_img = run["light"]
	var hunted: bool = cop_t >= 0.0 or not cops.is_empty() or raised
	var at: Vector2 = run["at"] if to == Vector2.INF else to
	# погоня, что осталась на улице: потеряла след, если вор отсиделся или соседи прикрыли
	for e in run["chasers"]:
		if not e.dead and e.state == "chase" and (in_t > 5.0 and not hunted):
			e.state = "patrol"
			e.alert = 0.0
	on = false
	run = {}
	home = {}
	plan = null
	_forget()
	_clean(g)
	_place(g, at, PI / 2.0)
	town.tick = 0.0
	town.still_t = 0
	town.stream(g, 0.0)
	town.ready_now(g)
	g._sfx("door", null, 0.0)
	if hunted and not quiet:
		g._alarm(at, 9.0)
		g._say("Жильцы подняли тревогу!", 3.0)


# ---------- вещи ----------

# что лежит на полу: рисуется раньше всех, по нему ходят и в нём сидят
const BED := Vector2(0, -14)         # постель, спящий и одеяло относительно места жильца (sleep_test)
const LIE := Vector2(0, -14)
const OVER := Vector2(14, -14)
const FLAT := ["sill", "cloth", "bed", "rug", "board", "pool", "hauz"]

func draw_low(g, c: CanvasItem) -> void:
	if home["kind"] == "mine":
		Yard.draw_floor(g, c)
	Guild.draw_low(g, c)
	Vaults.draw_low(g, c)
	Bosses.draw_low(g, c)
	Sneaks.draw_low(g, c)
	Siab.draw_low(g, c)
	g.Grapple.draw_low(g, c)
	for f in flat:
		Art.spr(c, f[1], f[0]["pos"] + Vector2(0, f[2]), int(f[0].get("frame", 0)))
		if f[1] in ["pool", "hauz"]:
			var full: Vector2 = Art.tex(f[1]).get_size() * 1.5
			var rim := Vector2(26, 34) if f[1] == "pool" else Vector2(14, 14)
			Motes.pool(c, Rect2(f[0]["pos"] + Vector2(-full.x * 0.5, f[2] - full.y) + rim, full - rim * 2.0), g.time)


func _own(g, art: String, x: float, y: float, cols: Array, kind := "deco", extra := {}, los := false) -> Dictionary:
	var p: Dictionary = g._prop(art, x, y, cols, los, kind, extra)
	var frame := int(extra.get("frame", 0))
	if art in FLAT:
		flat.append([p, art, 0.0])
		p["draw"] = _nothing
	elif not p.has("draw"):
		p["draw"] = func(c, q): _draw_thing(g, c, q, art, frame)
	return p


func _nothing(_c, _p) -> void:
	pass


func _draw_thing(g, c: CanvasItem, p: Dictionary, art: String, frame: int) -> void:
	if not art in ["window", "shelf", "out"]:
		Pix.shadow(c, p["pos"] + Vector2(0, -3), 30.0 if art in ["cupboard", "hearth", "bench"] else 18.0, 0.4)
	var hid: bool = g.hero.hide != null and g.hero.hide["p"] == p
	if hid:
		frame = 1 if fmod(g.time, 2.4) < 1.9 and g.hero.hide["phase"] == "inside" else 0
		if art == "cupboard" and Pix.Props.has("h_cupboard") and g.hero.hide["phase"] != "inside":
			frame = Pix.Props.nook(g.hero.hide, _slip(g), art)
	Art.spr(c, art, p["pos"], frame)
	if p["kind"] in ["loot", "chest"] and not p["taken"]:
		_glint(g, c, p["pos"] + Vector2(0, -34))
	if hid:
		_draw_hidden(g, p)


func _glint(g, c: CanvasItem, at: Vector2) -> void:
	var k := 0.5 + 0.5 * sin(g.time * 4.0 + at.x * 0.01)
	c.draw_rect(Rect2(at.x - 9, at.y - 1, 18, 2), Color(1, 0.9, 0.4, 0.35 * k))
	c.draw_rect(Rect2(at.x - 1, at.y - 9, 2, 18), Color(1, 0.9, 0.4, 0.35 * k))


# насколько вор уже забрался: 0 снаружи, 1 внутри
func _slip(g) -> float:
	var hd: Dictionary = g.hero.hide
	return clampf(float(hd["t"]) / (g.HIDE_IN if hd["phase"] == "in" else g.HIDE_OUT), 0.0, 1.0)


# вор лезет в шкаф, в сундук или под топчан: присел и пропал в щели
func _draw_hidden(g, p: Dictionary) -> void:
	var hd: Dictionary = g.hero.hide
	if hd["phase"] == "inside":
		return
	var k := clampf(float(hd["t"]) / (g.HIDE_IN if hd["phase"] == "in" else g.HIDE_OUT), 0.0, 1.0)
	if hd["phase"] == "out":
		k = 1.0 - k
	var at: Vector2 = (hd["from"] as Vector2).lerp(p["pos"] + Vector2(0, 2), k)
	g._spr_rig(g._hero_style(), (p["pos"] - hd["from"]).angle(), "sneak", int(g.time * 9.0) % 4, at, Color(1, 1, 1, 1.0 - k * k))


func _take_time(id: String) -> bool:
	return robbed.has(id) and g_day - int(robbed[id]) < REST


var g_day := 0

func _loot(g, name: String, x: float, y: float, label: String, value: int, time := 0.8, cols := []) -> Dictionary:
	var p: Dictionary = g._prop(name, x, y, cols, false, "loot", {"label": label, "value": value, "time": time, "vanish": true})
	loots.append(p)
	return p


# лампу, полку, посуду можно унести в логово. Только из жилых домов и чайханы: ни в бане, ни в тайных местах
func nab(g, p: Dictionary, id: String, label: String, x: float, y: float) -> Dictionary:
	if not home["kind"] in ["poor", "upper", "rich", "tea"]:
		return p
	p.merge({"kind": "furn", "furn": id, "label": label, "time": 1.4, "spot": _bare(id, x, y)}, true)
	loots.append(p)
	return p


func _bare(id: String, x: float, y: float) -> String:
	return "%s|%s|%d,%d" % [home["id"], id, roundi(x * 4.0), roundi(y * 4.0)]


func _gone(g, id: String, x: float, y: float) -> bool:
	var k := _bare(id, x, y)
	if stripped.has(k) and g.day_n - int(stripped[k]) >= REST:
		stripped.erase(k)
	return stripped.has(k)


# на Базаре и у ремесленников днём у прилавка стоит вещь на продажу: унести можно прямо из-под носа.
# У мечетей, мавзолеев и на кладбище ничего такого нет
const STAND := {"Медник": [["brass", "Светильник медника"], ["samovar", "Самовар медника"]], "Гончар": [["vase_blue", "Ваза гончара"]], "Книжник": [["books", "Книги с прилавка"]]}


func wares(g, dk: String) -> void:
	if not dk in ["bazaar", "craft"]:
		return
	for e in g.enemies.duplicate():
		if e.type != "merchant" or e.dead or not e.stall is Dictionary:
			continue
		for it in STAND.get(String(e.nm).get_slice(" ", 0), []):
			for u: Vector2 in [Vector2(-70, 6), Vector2(118, 6), Vector2(-70, 44), Vector2(118, 44), Vector2(-104, 20), Vector2(150, 20)]:
				var at: Vector2 = e.stall["pos"] + u
				if g._blocked(at, 16.0) or g._prop_pen(at, 18.0) > 0.0:
					continue
				var q: Vector2 = at / TS - g.build_off
				var id: String = it[0]
				var p: Dictionary = g._prop("st_" + id, q.x, q.y, g._circ(14), false, "furn", {"furn": id, "label": it[1], "time": 1.4})
				p["draw"] = func(c, w):
					Pix.shadow(c, w["pos"] + Vector2(0, -3), 16.0, 0.4)
					var t := _pic(id)
					c.draw_texture_rect(t, Rect2(w["pos"] - Vector2(t.get_width(), t.get_height() * 2.0), t.get_size() * 2.0), false)
					_glint(g, c, w["pos"] + Vector2(0, -44))
				break


static var _pics := {}


static func _pic(id: String) -> Texture2D:
	if not _pics.has(id):
		_pics[id] = ImageTexture.create_from_image(preload("res://furn_art.gd").thing(id))
	return _pics[id]


func _nook(g, art: String, x: float, y: float, cols: Array, label: String) -> Dictionary:
	var p := _own(g, art, x, y, cols, "hide", {"hide": "nook", "label": label})
	hides.append(p)
	return p


func _lamp(g, at: Vector2, r: float, k: float) -> void:
	g.lamps.append(Vector4(at.x, at.y, r, k))


func _furnish(g, order: bool) -> void:
	g_day = g.day_n
	var day: bool = g._clock_is_day()
	var kind: String = home["kind"]
	var empty: bool = _take_time(home["id"])
	var rng: RandomNumberGenerator = plan.rng
	var ware: Array = []
	var garb := false
	Bath.reset()
	_exit(g)
	for t in plan.things:
		var x: float = t[1]
		var y: float = t[2]
		match t[0]:
			"hearth":
				var p := _own(g, "hearth", x, y, [[Vector2(-14, -8), 20.0], [Vector2(14, -8), 20.0]], "use", {"label": "Пошарить за печкой", "use": _feel, "time": 0.0, "spot": "hearth"})
				p["draw"] = func(c, q): _draw_thing(g, c, q, "hearth", int(g.time * 7.0) % Pix.Props.count("h_hearth", 2))
				p["glow"] = func(): return [p["pos"] + Vector2(0, 30), 330.0, (0.5 if g._clock_is_day() else 1.0) + 0.06 * sin(g.time * 9.0), Color(1.0, 0.58, 0.26)]
				_lamp(g, p["pos"] + Vector2(0, 26), 330.0, 0.8)
			"cupboard": _nook(g, "cupboard", x, y, [[Vector2(0, -8), 22.0]], "Спрятаться в шкафу")
			"chest_hide":
				var p := _nook(g, "chest", x, y, g._circ(20), "Залезть в сундук")
				p["draw"] = func(c, q):
					Pix.shadow(c, q["pos"] + Vector2(0, -3), 20.0, 0.4)
					var hid: bool = g.hero.hide != null and g.hero.hide["p"] == q
					var ajar: bool = hid and Pix.Props.has("chest")
					Pix.spr(c, "chest", q["pos"], 3, (mini(3, Pix.Props.nook(g.hero.hide, _slip(g), "chest")) if g.hero.hide["phase"] != "inside" else 0) if ajar else 0)
					if g.hero.hide != null and g.hero.hide["p"] == q:
						if g.hero.hide["phase"] == "inside" and fmod(g.time, 2.4) < 1.9:
							c.draw_rect(Rect2(q["pos"] + Vector2(-12, -27), Vector2(24, 5)), Color("120c16"))
							for s: int in [-5, 3]:
								c.draw_rect(Rect2(q["pos"] + Vector2(s, -26), Vector2(3, 3)), Color("fff3c8"))
						_draw_hidden(g, q)
			"topchan": _nook(g, "topchan", x, y, [[Vector2(-34, -16), 24.0], [Vector2(0, -16), 24.0], [Vector2(34, -16), 24.0]], "Залезть под топчан")
			"barrel":
				Places._hide(g, x, y)
				hides.append(g.props[-1])
			"tray":
				var p := _own(g, "tray", x, y, [])
				p["draw"] = func(c, q): Art.spr(c, "tray", q["pos"] + Vector2(0, -39 if Pix.Props.has("h_tray") else -32))
				if kind == "tea" and day and not empty and y < 5.0 + plan.rooms[0][1]:      # у гостей на столе горячее: можно стащить, пока они отвернулись
					var id: String = g.Meals.TABLE[posmod(hash(home["id"]) + g.day_n + int(x), g.Meals.TABLE.size())]
					var q: Dictionary = g._prop("grapes_plate", x, y + 0.01, [], false, "snack", {"label": "Стащить у гостей: " + String(g.GOODS[id]["name"]), "food": g.GOODS[id]["name"], "fill": 0, "time": 0.9, "meal": id, "guests": true, "laid": true})
					q["draw"] = func(c, w): Pix.spr(c, id, w["pos"] + Vector2(0, -48), 2)
			"shelf":
				if not _gone(g, "dishes", x, y):
					nab(g, _wall(g, "shelf", x, y, -44.0, int(t[3]) if t[3] != null else 0), "dishes", "Полка с посудой", x, y)
			"window":
				_wall(g, "window", x, y, -28.0, 1 if day else 0)
				if day:
					_lamp(g, Vector2(x, y + 0.9) * TS, 300.0, 0.9)
			"suzani":
				if empty:
					continue
				var p: Dictionary = g._prop("suzani", x, y + 0.02, [], false, "loot", {"label": "Сюзане со стены", "value": 24, "time": 1.0, "vanish": true})
				p["pos"].y -= 0.0
				p["draw"] = func(c, q): Pix.spr(c, "suzani", q["pos"] + Vector2(0, -22), 3)
				loots.append(p)
			"urn": g._prop("urn", x, y, [], false, "heart", {"label": "Прохладная вода", "time": 0.0})
			"sack": g._prop("sack", x, y, g._circ(14))
			"grain":
				if not empty:
					_loot(g, "sack", x, y, "Мешок муки", 4 if kind == "poor" else 9, 1.0, g._circ(14))
			"plant":
				if not _gone(g, "plant", x, y):
					nab(g, g._prop("plant", x, y, g._circ(14)), "plant", "Цветок в горшке", x, y)
			"tut": g._prop("tut", x, y, [[Vector2(0, -8), 16.0]], true)
			"pillar": g._prop("pillar", x, y, [[Vector2(0, -6), 18.0]], true)
			"lamp":
				if _gone(g, "brass", x, y):
					continue
				var p := nab(g, g._prop("lampstand", x, y, [[Vector2(0, -4), 10.0]], true), "brass", "Светильник", x, y)
				_lamp(g, Vector2(x, y) * TS + Vector2(0, -84), 310.0, 1.0)
				p["lit"] = g.lamps[-1]
			"loom": g._prop("loom", x, y, [[Vector2(0, -8), 24.0]])
			"wheel": _own(g, "wheel", x, y, [[Vector2(0, -8), 22.0]])
			"scrolls":
				if not _gone(g, "books", x, y):
					nab(g, g._prop("scrolls", x, y, [[Vector2(0, -8), 24.0]]), "books", "Полка с книгами", x, y)
			"kazan": g._prop("kazan", x, y, g._circ(18))
			"samovar":
				_own(g, "samovar", x, y, g._circ(18), "use", {"label": "Пиала чая: %d монеты" % g.Needs.TEA, "use": g.Needs.tea, "time": 0.0} if not empty else {}) if kind == "tea" else null
				if kind != "tea" and not _gone(g, "samovar", x, y):
					nab(g, _own(g, "samovar", x, y, g._circ(18)), "samovar", "Самовар", x, y)
			"cloth":
				_own(g, "cloth", x, y, [])
				if kind != "rich":
					Places._snack(g, x - 0.35, y - 0.18, "Лепёшка", "Лепёшка", 14 if kind == "poor" else 20, true)
					g.props[-1]["draw"] = func(c, q): Pix.spr(c, "non", q["pos"] + Vector2(0, -8), 2)
			"food":
				Places._snack(g, x, y, "Плов на подносе", "Плов", 24)
			"bowl": _bowl(g, x, y)
			"order":      # стол чайханщика: горячее на заказ (dishes.gd)
				var p := Places._use(g, "order", x, y, [[Vector2(-12, -8), 16.0], [Vector2(12, -8), 16.0]], "Заказать горячее", g.Dishes.order)
				p["draw"] = func(c, q):
					Pix.shadow(c, q["pos"] + Vector2(0, -3), 30.0, 0.4)
					Pix.spr(c, "table", q["pos"], 3)
					Pix.spr(c, "shurpa", q["pos"] + Vector2(-13, -25), 2)
					Pix.spr(c, "shashlik", q["pos"] + Vector2(17, -26), 2)
				steam.append(p["pos"] + Vector2(-13, -34))
			"bed":
				var p := _own(g, "bed", x, y, [], "deco", {"frame": int(t[3])})
				p["pos"] += BED
			"rug": _own(g, "rug", x, y, [], "use", {"label": "Заглянуть под ковёр", "use": _feel, "time": 0.0, "spot": "rug"})
			"board":
				var p := _own(g, "board", x, y, [])
				creaks.append([p["pos"] + Vector2(0, -10), false])
			"coins":
				if not empty:
					_loot(g, "coin", x, y, "Горсть медяков", 3 + rng.randi() % 5, 0.4)
			"ware":
				if ware.is_empty():
					ware = Alleys.LOOT.duplicate()
				var it: Array = ware.pop_at(rng.randi() % ware.size())
				if not empty:
					_loot(g, it[0], x, y, it[1], it[2] - 4, 1.0)
			"chest", "till":
				var v := 26 + rng.randi() % 16
				var p := Places._chest(g, x, y, "Сундук хозяина" if t[0] == "chest" else "Касса чайханы", v, 2)
				_lock(p, empty)
			"casket":
				var p: Dictionary = g._prop("casket", x, y, g._circ(18), false, "chest", {"locked": true, "pins": 4, "value": 75 + rng.randi() % 40, "label": "Шкатулка богача", "time": 0.0, "speed": 1.2})
				p["draw"] = func(c, q):
					Pix.shadow(c, q["pos"] + Vector2(0, -3), 18.0, 0.4)
					Art.spr(c, "casket", q["pos"], Pix.Props.lid(q, "h_casket", g.time), Color(0.6, 0.6, 0.6) if q["taken"] and not Pix.Props.has("h_casket") else Color.WHITE)
					if not q["taken"]:
						_glint(g, c, q["pos"] + Vector2(0, -50))
				_lock(p, empty)
			"pool":
				var p := _own(g, "pool", x, y, [])
				for u: float in [-96.0, -48.0, 0.0, 48.0, 96.0]:
					for v: float in [-118.0, -78.0, -38.0]:
						if absf(u) < 90.0 or v == -78.0:
							p["cols"].append([Vector2(u, v), 28.0])
				_mark_solid(g, p)
				Bath.pool(g, self, x, y)
				for k in 14:
					steam.append(Vector2(x * TS + randf_range(-200, 200), (y - 1.6) * TS + randf_range(-90, 110)))
			"undress": Bath.furnish(g, self, x, y)
			"hauz":
				_own(g, "hauz", x, y, [[Vector2(-54, -44), 34.0], [Vector2(0, -44), 34.0], [Vector2(54, -44), 34.0]])
			"bench": _own(g, "bench", x, y, [[Vector2(-30, -10), 18.0], [Vector2(0, -10), 18.0], [Vector2(30, -10), 18.0]])
			"bundle":
				if not empty:
					var p := _loot(g, "bundle", x, y + 0.24, "Узелок купальщика", 6 + rng.randi() % 9, 0.7)
					var n := int(t[3])
					p["garb"] = kind == "bath" and not garb and randf() < 0.3
					garb = garb or p["garb"]
					p["draw"] = func(c, q):
						if not q["taken"]:
							Art.spr(c, "bundle", q["pos"] + Vector2(0, -24), n)
							_glint(g, c, q["pos"] + Vector2(0, -46))
			"ladder": Places._use(g, "ladder", x, y, [], "Подняться в балахану", _climb)
			"down": Places._use(g, "ladder_top", x, y, [], "Спуститься вниз", _climb)
			"out":
				var p := Places._use(g, "out", x, y, [], "Вылезти в окно", _window)
				p["draw"] = func(c, q): Art.spr(c, "window", q["pos"] + Vector2(0, -34), 1 if g._clock_is_day() else 0)
				if day:
					_lamp(g, p["pos"] + Vector2(0, 20), 320.0, 1.0)
	if order:
		_order(g)
	# вечером без своего огня темно: свеча на скатерти, а днём свет из двери
	_lamp(g, plan.exit_at * TS, 260.0 if day else 150.0, 0.9 if day else 0.35)
	if kind in ["poor", "upper"] and not day:
		var r: Array = plan.rooms[-1]
		_lamp(g, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.4) * TS, 190.0, 0.45)
	_free_way(g)


func _lock(p: Dictionary, empty: bool) -> void:
	if empty:
		p["taken"] = true
		p["done"] = true
	loots.append(p)


func _wall(g, art: String, x: float, y: float, up: float, frame: int) -> Dictionary:
	var p := _own(g, art, x, y + 0.02, [], "deco", {"frame": frame})
	p["draw"] = func(c, q): Art.spr(c, art, q["pos"] + Vector2(0, up), frame)
	return p


func _mark_solid(g, p: Dictionary) -> void:
	for q in p["cols"]:
		var at: Vector2 = p["pos"] + q[0]
		var t: Vector2i = g.lvl.tile_of(at)
		for y in range(t.y - 1, t.y + 2):
			for x in range(t.x - 1, t.x + 2):
				if g.lvl.center_of(Vector2i(x, y)).distance_to(at) < float(q[1]) + 20.0:
					g.lvl.astar.set_point_solid(Vector2i(x, y), true)


# в проёмах всегда можно пройти
func _free_way(g) -> void:
	for r in plan.halls:
		for y in range(r[1] - 1, r[1] + r[3] + 1):
			for x in range(r[0], r[0] + r[2]):
				if plan.is_floor(x, y) and g._prop_pen(plan.center_of(Vector2i(x, y)), 12.0) <= 0.0:
					g.lvl.astar.set_point_solid(Vector2i(x, y), false)


func _exit(g) -> void:
	if home["kind"] == "roofs":
		Places._use(g, "ladder_top", plan.exit_at.x, plan.exit_at.y, [], "Спуститься в переулок", func(gm, _p): Guild.down(gm, true))
		return
	if home["kind"] == "vault":
		Places._use(g, "rope", plan.exit_at.x, plan.exit_at.y, [], "Подняться наверх", func(gm, _p): leave(gm))
		return
	if home["kind"] in ["siab", "doves"]:
		return
	var p := Places._use(g, "sill", plan.exit_at.x, plan.exit_at.y + 0.2, [], "Выйти на улицу", func(gm, _p): leave(gm))
	p["draw"] = _nothing
	flat.append([p, "sill", 2.0])


# заказ с доски лежит в своём сундуке
func _order(g) -> void:
	var s = g.streets
	var r: Array = plan.rooms[-1] if home["kind"] in ["upper", "tea"] else plan.rooms[0]
	var spot := Vector2(r[0] + r[2] - 0.8, r[1] + r[3] - 0.6)
	for v: Vector2 in [spot, Vector2(r[0] + 0.8, r[1] + r[3] - 0.6), Vector2(r[0] + r[2] - 0.8, r[1] + 1.9)]:
		if g._prop_pen(v * TS, 22.0) <= 0.0:
			spot = v
			break
	var p := Places._chest(g, spot.x, spot.y, "Заказ: " + String(s.GOODS[s.job]), 0, 3)
	p["order"] = true
	loots.append(p)


# лестница внутри дома: две комнаты, два конца
func _climb(g, p: Dictionary) -> void:
	for q in g.props:
		if q["name"] in ["ladder", "ladder_top"] and q != p:
			_place(g, q["pos"] + Vector2(0, 40), PI / 2.0)
			g._noise(g.hero.pos, 1.6 * g._quiet_k(), true)
			g._sfx("ladder", null, 0.0)
			for e in cops:
				if e.state == "chase":
					e.job["climb"] = 1.6
			return


# окно балаханы: вниз на улицу за углом, мимо стражи у двери
func _window(g, _p: Dictionary) -> void:
	var door: Vector2 = home["at"]
	var loud: bool = raised
	leave(g, Vector2.INF, true)
	var best := Vector2.INF
	for k in 40:
		var at := door + Vector2((k % 2 * 2 - 1) * (150.0 + 12.0 * (k / 4)), [0.0, 40.0][k / 2 % 2])
		if not g._blocked(at, 15.0) and g._prop_pen(at, 15.0) <= 0.0 and not g.parkour.at(at) and not g.lvl.path(door, at).is_empty():
			best = at
			break
	if best != Vector2.INF:
		g.hero.pos = best
	g.juice.dust(g.hero.pos, 6, Vector2.ZERO, 1.0)
	g._sfx("step_dirt", null, 3.0)
	if loud:
		g._alarm(door, 7.0)


# под ковром и за печкой: у кого-то тайник, у кого-то пыль
func _feel(g, p: Dictionary) -> void:
	p["kind"] = "deco"
	var id: String = home["id"]
	var has: bool = _stash_at(id, home["kind"]) == p["spot"] and not (opened.has(id) and g.day_n - int(opened[id]) < REST * 3)
	if has:
		for q in g.props:
			if q.get("spot", "") == p["spot"] and q != p and q["pos"].y < p["pos"].y:
				has = false          # тайник один: под верхним ковром
	g._noise(p["pos"], 1.2 * g._quiet_k(), true)
	if p["spot"] == "rug":
		p["frame"] = 1 if has else 2
	if not has:
		g._sfx("rustle", null, 0.0)
		g._float(["Пыль", "Пусто", "Ничего"][randi() % 3], p["pos"] + Vector2(-20, -60), Color("c9b9a0"))
		return
	var n: int = {"poor": 14, "upper": 34, "rich": 70, "tea": 30}.get(home["kind"], 20) + hash(id) % 12
	if tips.has(id):
		n += 25
		tips.erase(id)
	opened[id] = g.day_n
	n = g.runes.coins(g, n)
	g.hero.coins += n
	g.stat["loot"] += 1
	g._fx_coins(p["pos"])
	g._sfx("coins", null, 0.0)
	g._float("Тайник: +%d" % n, p["pos"] + Vector2(-40, -70), Color("f4d03f"))
	_took(g, 1)


func _stash_at(id: String, kind: String) -> String:
	if kind == "bath":
		return ""
	if tips.has(id) or posmod(hash(id + "s"), 100) < 40:
		return "rug" if kind in ["rich", "tea"] or posmod(hash(id), 2) == 0 else "hearth"
	return ""


# ---------- совесть ----------

func _bowl(g, x: float, y: float) -> void:
	var p := _own(g, "bowl", x, y, [], "use", {"label": "Подкинуть %d монет" % GIFT, "use": _give, "time": 0.0})
	if gave.get(home["id"], -9) == g.day_n:
		_fill_bowl(g, p)


func _fill_bowl(_g, p: Dictionary) -> void:
	p["kind"] = "deco"
	p["draw"] = func(c, q): Art.spr(c, "bowl", q["pos"], 1)


func _give(g, p: Dictionary) -> void:
	if g._means() < GIFT:
		g._float("Нужно %d монет" % GIFT, p["pos"] + Vector2(-60, -60), Color("ff9a5a"))
		return
	g._pay(GIFT)
	gave[home["id"]] = g.day_n
	_fill_bowl(g, p)
	g._sfx("coin", null, 0.0)
	g._fx_coins(p["pos"])
	_change(g, 1)
	for e in folk:
		if not e.dead and e.job["step"] in ["walk", "stand"] and g._los(e.pos, g.hero.pos):
			g._float("Дай бог тебе здоровья!", e.pos + Vector2(-90, -110), Color("9fe08a"))
			break


func _change(g, n: int) -> void:
	var id: String = home["cell"]
	var was := liked()
	trust[id] = clampi(was + n, -LIMIT, LIMIT)
	var now := liked()
	if now > 0 and was <= 0:
		g._say("Соседи запомнят добро: теперь они прикроют тебя от стражи.", 5.0)
	elif now < 0 and was >= 0:
		g._say("Ты обобрал бедняка. Махалля больше тебя не прячет.", 5.0)
	elif n > 0:
		g._float("Уважение махалли +1", g.hero.pos + Vector2(-80, -110), Color("9fe08a"))
	else:
		g._float("Махалля злится", g.hero.pos + Vector2(-60, -130), Color("ff9a7a"))


# взял чужое: дом помнит день, бедняка помнит вся махалля
func _took(g, extra := 0) -> void:
	var first := not stole
	stole = true
	robbed[home["id"]] = g.day_n
	if home["kind"] == "poor" and (first or extra > 0):
		_change(g, -1)


func _count_loot(g) -> void:
	for p in loots:
		if p["taken"] and not p.get("done", false):
			p["done"] = true
			if p.has("furn"):
				stripped[p["spot"]] = g.day_n
				if p.has("lit"):
					g.lamps.erase(p["lit"])      # унёс светильник: в углу стало темно
			if p.get("order", false):
				var s = g.streets
				s._cargo_job = s.job
				g._say("Заказ у тебя. Вынеси добычу домой.", 4.0)
				stole = true
			else:
				_took(g)
				Bath.looted(g, p)


# ---------- хозяева и гости ----------

func _man(g, style: String, at: Vector2, step: String, role: String):
	var e = g._civ("citizen", style, at * TS)
	e.robbed = true
	e.offer = {"done": true}
	e.face = PI / 2.0
	e.job = {"run": _live, "draw": _draw_man, "step": step, "role": role, "t": randf() * 3.0, "bed": at * TS, "wi": randi() % 7, "goal": at * TS, "cry": 0.0, "say": randf_range(2.0, 6.0)}
	folk.append(e)
	return e


func _people(g) -> void:
	if home["kind"] in ["mine", "guild", "roofs", "vault", "boss", "sneak", "siab", "doves"]:
		return
	var day: bool = g._clock_is_day()
	var kind: String = home["kind"]
	var rng: RandomNumberGenerator = plan.rng
	var faces: Array = {"poor": ["elder", "citizen_w"], "upper": ["smith" if plan.trade == "clay" else "citizen", "citizen_w"], "rich": ["merchant", "trader_w"], "tea": ["cook"], "bath": ["citizen2"]}[kind]
	for k in mini(faces.size(), maxi(1, plan.beds.size())):
		if day and not plan.spots.is_empty():
			var s: Array = plan.spots[(k * 2 + rng.randi()) % plan.spots.size()]
			if k == 0 and kind in ["poor", "upper"]:      # первый хозяин днём за скатертью
				for q in plan.spots:
					if absf(sin(q[1])) < 0.4 and plan.things.any(func(t): return t[0] == "cloth" and Vector2(t[1], t[2]).distance_to(q[0]) < 2.0):
						s = q
						break
			var e = _man(g, faces[k], s[0], "stand", "host")
			e.face = s[1]
			e.job["bed"] = (plan.beds[k] if k < plan.beds.size() else s[0]) * TS
		else:
			_man(g, faces[k], plan.beds[k] if k < plan.beds.size() else plan.spots[0][0], "sleep", "host")
	if not day and kind == "bath":
		folk[0].job["step"] = "stand"          # банщик топит баню и ночью
	if kind in ["bath", "tea"] and not folk.is_empty():      # хозяина видно по подписи
		folk[0].nm = "Банщик" if kind == "bath" else "Чайханщик"
		folk[0].job["title"] = true
	folk_day = day
	if kind == "tea" and not day or kind == "bath" and not day:
		return
	_guests(g, rng)


var folk_day := false


# рассвело или стемнело, пока вор в чайхане: гости приходят и расходятся
func _reseat(g) -> void:
	folk_day = g._clock_is_day()
	for e in folk.filter(func(e): return e.job["role"] == "tea"):
		folk.erase(e)
		g.enemies.erase(e)
	g.props = g.props.filter(func(p): return p["name"] != "ear")
	if folk_day:
		_guests(g, plan.rng)


func _guests(g, rng: RandomNumberGenerator) -> void:
	var kind: String = home["kind"]
	var guests := ["elder", "citizen", "merchant", "citizen2", "elder", "smith", "citizen"]
	for k in plan.seats.size():
		var q: Array = plan.seats[k]
		if q[1] == "tea" and (k == 1 or k % 2 == 1 and rng.randf() < 0.25):      # место 1 всегда свободно: туда сядет вор
			continue
		var e = _man(g, guests[(k + rng.randi() % 3) % guests.size()], q[0], "sit", q[1])
		e.face = 0.25 if k % 2 == 0 else PI - 0.25
		if q[1] == "dry":
			e.face = PI / 2.0 - 0.7 if k % 2 else PI / 2.0 + 0.7
		e.kb = Vector2.ZERO
		e.job["seat"] = e.pos
		e.job["side"] = e.face
	if kind == "tea":
		_ear(g)


func _awake_step(e) -> String:
	return "sit" if e.job["role"] in ["tea", "bath", "dry"] else "stand"


# человек в доме: стоит у дела, ходит, спит, просыпается, ищет, кто шумел, и кричит
func _live(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	j["cry"] = maxf(0.0, j["cry"] - dt)
	if j["step"] == "sneak":
		Bath.sneak(g, self, e, dt)
		return
	j["t"] -= dt
	if e.state == "flee":              # его ударили
		e.state = "idle"
		_shout(g, e, "Убивают! Стража!")
	match j["step"]:
		"row":
			g.Scandal.live(g, e, dt)
			return
		"sleep":
			if g._clock_is_day():
				j["step"] = "stand"
				j["t"] = 1.0
			return
		"wake":
			if j["t"] <= 0.0:
				j["step"] = "check"
				j["t"] = 7.0
		"check":
			var there: bool = g._follow(e, j["goal"], 74.0, dt)
			if there or j["t"] <= 0.0:
				j["step"] = "look"
				j["t"] = 2.6
		"look":
			e.face += sin(g.time * 2.4) * dt * 2.4
			if j["t"] <= 0.0:
				g._float("Показалось...", e.pos + Vector2(-50, -110), Color("c9d6e6"))
				j["step"] = "back"
				j["t"] = 9.0
		"back":
			if g._follow(e, j["bed"], 60.0, dt) or j["t"] <= 0.0:
				j["step"] = "stand" if g._clock_is_day() else "sleep"
				j["t"] = 2.0
				if j["step"] == "sleep":
					e.pos = j["bed"]
		"stand":
			if j["t"] <= 0.0 and plan.spots.size() > 1:
				j["wi"] += 1
				j["step"] = "walk"
				j["t"] = 14.0
				if not g._clock_is_day() and home["kind"] != "bath":
					j["step"] = "back"
		"walk":
			var s: Array = plan.spots[int(j["wi"]) % plan.spots.size()]
			if g._follow(e, s[0] * TS, 56.0, dt) or j["t"] <= 0.0:
				j["step"] = "stand"
				j["t"] = randf_range(3.5, 7.0)
				e.face = s[1]
		"sit":
			e.pos = j["seat"]
			e.kb = Vector2.ZERO
			_chat(g, e, dt)
			if j["role"] == "tea":
				j["away"] = g.Meals.away(g, e.pos)
				if j["away"]:
					e.face = -PI / 2.0 + (0.5 if cos(float(j["side"])) > 0.0 else -0.5)
				elif cos(e.face) * cos(float(j["side"])) <= 0.2:
					e.face = j["side"]
		"panic":
			if j["cry"] <= 0.0:
				j["cry"] = 4.5
				g._float(["Воры!", "Стража!", "Держи вора!"][randi() % 3], e.pos + Vector2(-34, -110), Color("ff6a5a"))
				g._sfx("shout", e.pos, 0.0)
			if e.pos.distance_to(h.pos) < 230.0 and not j.has("seat"):
				var v: Vector2 = (e.pos - h.pos).normalized() * 120.0 * dt
				var was: Vector2 = e.pos
				e.pos = g._slide(e.pos, v, 13.0)
				e.moving = e.pos.distance_to(was) > 0.2
				e.face = (h.pos - e.pos).angle() if not e.moving else v.angle()
			else:
				e.face = (h.pos - e.pos).angle()
			return
	_watch(g, e, dt)


# видит ли вора и что об этом думает
func _watch(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	var h = g.hero
	var see: float = 0.0 if j.get("away", false) else g._vision(e)
	var crime: bool = g._crime_now()
	var rate := 0.0
	if see > 0.0:
		if crime:
			rate = 2.6
			if j["role"] == "tea" and e.pos.distance_to(h.pos) > 100.0:      # за своим столом заняты едой
				rate = 0.5
		elif private(g):
			var warm := liked()
			if warm > 0 and not stole and g._clock_is_day() and home["kind"] != "rich":
				if j["cry"] <= 0.0 and e.pos.distance_to(h.pos) < 170.0:
					j["cry"] = 25.0
					e.face = (h.pos - e.pos).angle()
					g._float(["Заходи, сынок!", "Гость в дом!", "Здравствуй, брат!"][randi() % 3], e.pos + Vector2(-60, -110), Color("9fe08a"))
			else:
				rate = 0.85 if g._clock_is_day() else 1.5
				if warm < 0:
					rate *= 1.6
				if h.sneaking and not h.moving:
					rate *= 0.6
	if rate > 0.0:
		if j["step"] == "stand" and e.notice > 0.05:      # уже присматривается: по своим делам не пойдёт
			j["t"] = maxf(j["t"], 0.5)
		if e.notice < 0.4 and e.notice + see * rate * dt >= 0.4:
			if j["cry"] <= 0.0:
				j["cry"] = 3.0
				g._float("Ты кто такой?" if not crime else "Эй! Положи!", e.pos + Vector2(-60, -110), Color("ffd08a"))
			# спросил — и ждёт ответа: не уходит по своим делам, повернувшись к чужаку спиной
			if j["step"] in ["walk", "back", "stand"]:
				j["t"] = maxf(j["t"], 2.6) if j["step"] == "stand" else 2.6
				j["step"] = "stand"
		e.notice += see * rate * dt
		e.face = lerp_angle(e.face, (h.pos - e.pos).angle(), minf(1.0, dt * 6.0))
		if e.notice >= 1.0:
			_shout(g, e)
	else:
		e.notice = maxf(0.0, e.notice - dt * 0.35)


func _shout(g, e, line := "Воры! Стража!") -> void:
	var j: Dictionary = e.job
	if j["role"] == "tea" and g.Scandal.caught(g, e):      # тянулся к чужому блюду: ругаются свои, стража ни к чему
		return
	e.notice = 0.0
	e.jump = 0.45
	j["step"] = "panic"
	j["cry"] = 4.5
	g._float(line, e.pos + Vector2(-60, -112), Color("ff6a5a"))
	g._sfx("thief", e.pos, 0.0)
	g.stat["caught"] += 1
	for o in folk:
		if o != e and not o.dead and o.job["step"] in ["sleep", "stand", "walk", "back"]:
			o.jump = 0.45
			o.job["step"] = "wake"
			o.job["t"] = 0.8
			o.job["goal"] = g.hero.pos
	if not raised:
		raised = true
		g.heat += 1
		g.ever_chase = true
		g.streets.report_crime(g)
	cover_t = -1.0
	if g._clock_is_day():
		g.wanted = true
		g.wanted_t = 12.0
	if cop_t < 0.0 and cops.is_empty():
		cop_t = COP_WAIT
		g._say("Стража услышала крик. Уходи или прячься!", 3.0)


# шум в доме: спящие просыпаются, остальные идут посмотреть
func hear(g, at: Vector2, tiles: float) -> void:
	if not on:
		return
	Sneaks.hear(g, at, tiles)
	for e in folk:
		if e.dead or e.job["step"] in ["wake", "panic", "sit", "sneak"]:
			continue
		var d: float = e.pos.distance_to(at)
		if absf(e.pos.y - at.y) > 420.0:
			d *= 1.6                      # другой этаж
		if not g.lvl.los(e.pos, at):
			d *= 1.5
		var asleep: bool = e.job["step"] == "sleep"
		if d > tiles * TS * (1.0 if asleep else 0.8) or d < 1.0:
			continue
		if not asleep and g._clock_is_day() and tiles < 4.0:
			continue                      # днём в доме и так шумно
		e.job["goal"] = at
		if asleep:
			e.job["step"] = "wake"
			e.job["t"] = 0.9
			e.jump = 0.45
			g._float("А? Кто здесь?", e.pos + Vector2(-50, -100), Color("ffd08a"))
		elif e.job["step"] != "check":
			e.job["step"] = "check"
			e.job["t"] = 6.0


# чужой ли это дом прямо сейчас: чайхана и баня днём для всех
func private(g) -> bool:
	return not home["kind"] in ["mine", "guild", "roofs", "vault", "boss", "sneak", "siab", "doves"] and not (home["kind"] == "bath" or home["kind"] == "tea" and g._clock_is_day())


func _host_says(g, line: String) -> void:
	for e in folk:
		if e.job["role"] == "host" and not e.dead:
			if e.job["step"] == "sleep":
				e.job["step"] = "stand"
				e.job["t"] = 9.0
			g._float(line, e.pos + Vector2(-110, -112), Color("9fe08a"))
			return


# ---------- чайхана: слухи ----------

func _ear(g) -> void:
	var seat: Array = plan.seats[0]
	var p := Places._use(g, "ear", seat[0].x + 0.95, seat[0].y + 1.1, [], "Подслушать разговор", _listen)
	p["draw"] = func(_c, _q): pass


const TALK := ["Чай остыл...", "Опять подати подняли", "Дождя бы", "Зулмат-бек лютует", "Внук женится", "Плов сегодня хорош", "Стража совсем обнаглела"]

func _chat(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	j["say"] -= dt
	if j["say"] <= 0.0 and not raised and not g.Scandal.on():
		j["say"] = randf_range(9.0, 18.0)
		if e.pos.distance_to(g.hero.pos) < 420.0:
			var list: Array = TALK if j["role"] == "tea" else ["Ох, хорошо...", "Горячо!", "Поддай пару!"]
			g._float(list[randi() % list.size()], e.pos + Vector2(-50, -84), Color("e8d2a0"))


func _listen(g, p: Dictionary) -> void:
	p["kind"] = "deco"
	if heard.get(home["id"], -9) == g.day_n:
		g._say("Сегодня тут больше ничего нового.", 3.0)
		return
	heard[home["id"]] = g.day_n
	g._sfx("hmm", null, -6.0)
	g._say("«%s»" % _rumour(g), 9.0)


# слух всегда правда: про дом с тайником, камень дервиша или караван
func _rumour(g) -> String:
	var n: int = posmod(hash(home["id"]) + g.day_n, 3)
	if n == 1 and Strangers.found != g.day_n:
		return "Дервиш опять бормотал: " + String(Strangers.stash_of(g.day_n)[2])
	if n == 2:
		return "Пришёл караван из %s. %s" % [Caravan.today(g)["from"], Caravan.today(g)["tip"]]
	var best := {}
	var far := INF
	for d in doors:
		var q: float = d["at"].distance_to(home["at"])
		if d["kind"] in ["poor", "upper", "rich"] and not tips.has(d["id"]) and not opened.has(d["id"]) and q > 300.0 and q < far and (d["kind"] != "poor"):
			far = q
			best = d
	if best.is_empty():
		return "Скучно стало в городе."
	tips[best["id"]] = 1
	var v: Vector2 = best["at"] - home["at"]
	var side: String = ("на востоке" if v.x > 0.0 else "на западе") if absf(v.x) > absf(v.y) else ("южнее" if v.y > 0.0 else "севернее")
	return "%s отсюда есть %s. Хозяин прячет деньги %s. Я там мелом кружок оставил." % [side.capitalize(), String(NAMES[best["kind"]]).to_lower(), "под ковром" if _stash_at(best["id"], best["kind"]) == "rug" else "за печкой"]


# ---------- стража в доме ----------

func _bring_cops(g) -> void:
	var n := 2 if g.heat >= 3 or home["kind"] == "rich" else 1
	var bare: bool = home["kind"] == "bath"
	for k in n:
		var at: Vector2 = plan.exit_at + Vector2(-0.35 + k * 0.7, -0.35)
		var e = g._enemy("guard", at.x, at.y, [at], -PI / 2.0)
		e.job = {"cop": true, "todo": _to_check(g, k), "peek": 0.0, "org": at * TS, "climb": 0.0}
		e.alert = 0.5
		e.state = "patrol"
		if bare:
			e.armed = false
		cops.append(e)
	g.ever_chase = true
	g._sfx("shout", null, 0.0)
	g._float("Оружие оставили у входа!" if bare else "Именем бека! Обыск!", plan.exit_at * TS + Vector2(-90, -120), Color("ffd08a"))


# куда заглянут: два укрытия наугад; если махалля злая, хозяин сам покажет, где вор
func _to_check(g, k: int) -> Array:
	var list := hides.duplicate()
	list.shuffle()
	var out := list.slice(k * 2, k * 2 + 2)
	var hd = g.hero.hide
	if hd != null and hd["p"] in hides and liked() < 0 and home["kind"] in ["poor", "upper"]:
		for e in folk:
			if not e.dead and e.job["role"] == "host":
				g._float("Он там, хватайте!", e.pos + Vector2(-70, -112), Color("ff9a7a"))
				out = [hd["p"]]
				break
	return out


# в бане все без оружия: клинок остался у банщика
func bare() -> bool:
	return on and home.get("kind", "") == "bath"


# вора ещё ищут в этом доме: стража идёт, стучит или обыскивает
func sought() -> bool:
	return cop_t >= 0.0 or cover_t >= 0.0 or cops.any(func(e): return not e.gone and not e.dead)


func _search(g, e, dt: float) -> void:
	var j: Dictionary = e.job
	if e.dead or e.stun > 0.0:
		return
	if e.state == "chase":
		j["lost"] = true
		# вор убежал по лестнице: стражник лезет следом
		if j["climb"] > 0.0:
			j["climb"] -= dt
			if j["climb"] <= 0.0 and absf(e.pos.y - g.hero.pos.y) > 300.0:
				e.pos = g.hero.pos + Vector2(0, 6)
				for q in g.props:
					if q["name"] in ["ladder", "ladder_top"] and absf(q["pos"].y - g.hero.pos.y) < 300.0:
						e.pos = q["pos"] + Vector2(0, 30)
				e.path_goal = Vector2i(-1, -1)
		return
	if not e.state in ["patrol", "look"]:
		# шум за шкафом: до точки не дойти, постоит и вернётся к обыску
		j["idle"] = float(j.get("idle", 0.0)) + dt
		if e.state != "suspicious" and j["idle"] > 6.0:
			j["idle"] = 0.0
			e.state = "patrol"
			e.alert = 0.0
		return
	j["idle"] = 0.0
	var todo: Array = j["todo"]
	if j.get("lost", false):
		# упустил вора из виду: заглянет ещё в пару укрытий
		j["lost"] = false
		j["peek"] = 0.0
		todo = hides.duplicate()
		todo.shuffle()
		todo = todo.slice(0, 2)
		j["todo"] = todo
	if todo.is_empty():
		e.wps = [j["org"]]
		if e.pos.distance_to(j["org"]) < 34.0:
			e.gone = true
		else:
			e.state = "patrol"
			g._follow(e, j["org"], 50.0, dt)
		return
	var p: Dictionary = todo[0]
	var goal: Vector2 = _beside(g, p)
	if goal == Vector2.INF or absf(goal.y - e.pos.y) > 420.0 and g.lvl.path(e.pos, goal).is_empty():
		# укрытие на другом этаже: поднимется по лестнице
		var up = null
		var there = null
		for q in g.props:
			if q["name"] in ["ladder", "ladder_top"]:
				if absf(q["pos"].y - e.pos.y) < 400.0:
					up = q
				else:
					there = q
		if goal == Vector2.INF or up == null or there == null:
			todo.pop_front()
			return
		if e.pos.distance_to(up["pos"] + Vector2(0, 40)) < 40.0:
			e.pos = there["pos"] + Vector2(0, 34)
			e.path_goal = Vector2i(-1, -1)
			j["org"] = e.pos if todo.size() == 1 else j["org"]
			return
		goal = up["pos"] + Vector2(0, 40)
	e.wps = [goal]
	if e.pos.distance_to(goal) > 34.0:
		e.state = "patrol"
		j["peek"] = 0.0
		g._follow(e, goal, 46.0, dt)
		return
	if j["peek"] == 0.0:
		g._float(["А тут что?", "Загляну-ка сюда", "Кто там сопит?"][randi() % 3], e.pos + Vector2(-60, -110), Color("ffd08a"))
	j["peek"] += dt
	e.state = "look"
	e.wait = 0.4
	e.face = (p["pos"] - e.pos).angle()
	e.base_face = e.face
	if j["peek"] > 1.5:
		j["peek"] = 0.0
		todo.pop_front()
		g._sfx("lid", p["pos"], 2.0)
		if g.hero.hide != null and g.hero.hide["p"] == p and g.hero.hide["phase"] != "out":
			g._leave_hide(false)
			g._float("Вот ты где!", e.pos + Vector2(-50, -112), Color("ff6a5a"))
			g._set_chase(e)
		else:
			g._float("Пусто", e.pos + Vector2(-20, -110), Color("c9b9a0"))


# свободное место рядом с вещью, куда дойдёт стражник
func _beside(g, p: Dictionary) -> Vector2:
	var t: Vector2i = g.lvl.tile_of(p["pos"])
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 2), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, -1), Vector2i(0, -2)]:
		var q := t + d
		if g.lvl.is_floor(q.x, q.y) and not g.lvl.astar.is_point_solid(q):
			return g.lvl.center_of(q)
	return Vector2.INF


# ---------- кадр ----------

func update(g, dt: float) -> void:
	if on and home.get("kind", "") == "tea" and not raised and g._clock_is_day() != folk_day:
		_reseat(g)
	in_t += dt
	if home.get("kind", "") == "mine":
		Shop.update(g, dt)
	Guild.update(g, dt)
	Vaults.update(g, dt)
	Bosses.update(g, dt)
	Sneaks.update(g, dt)
	Siab.update(g, dt)
	Doves.update(g, dt)
	if home.is_empty():
		return
	var h = g.hero
	g.hero.hush = g.hero.calm * g.runes.hush(g)
	g.runes.update(g, dt)
	if home["kind"] == "bath":
		Bath.update(g, self, dt)
		h.atk_cd = maxf(h.atk_cd, 0.3)
		h.charge = 0.0
	_count_loot(g)
	if h.hide != null and h.hide["kind"] == "barrel" and not h.hide.has("roomy"):
		h.hide["roomy"] = true
		h.hide["left"] = 25.0         # обыск долгий: домашняя бочка просторнее уличной
	for q in creaks:
		var by: bool = h.hide == null and h.moving and h.pos.distance_to(q[0]) < 26.0
		if by and not q[1]:
			g._noise(q[0], (2.0 if h.sneaking else 5.0) * g._quiet_k(), true)
			g._sfx("creak", q[0], -8.0 if h.sneaking else 0.0)
			g._float("скрип", q[0] + Vector2(-20, -30), Color("ffd08a"))
		q[1] = by
	if cover_t >= 0.0:
		var was := cover_t
		cover_t -= dt
		if was > 4.0 and cover_t <= 4.0:
			g._sfx("knock", plan.exit_at * TS)
			g._float("Тук-тук! Стража!", plan.exit_at * TS + Vector2(-60, -60), Color("ff9a7a"))
		elif was > 2.0 and cover_t <= 2.0:
			_host_says(g, "Нет тут никого, начальник!")
		elif cover_t < 0.0:
			for e in run["chasers"]:
				e.state = "patrol"
				e.alert = 0.0
			g.wanted = false
			g._say("Стража ушла. Соседи тебя прикрыли.", 4.0)
	if cop_t >= 0.0:
		cop_t -= dt
		if cop_t < 0.0:
			_bring_cops(g)
	for e in cops:
		_search(g, e, dt)
	if not cops.is_empty() and cops.all(func(e): return e.gone or e.dead):
		if cops.any(func(e): return e.gone):
			g._say("Стража ушла.", 3.0)
			raised = false
			for e in folk:
				if e.job["step"] == "panic":
					e.job["step"] = _awake_step(e)
					e.job["t"] = 3.0
		cops = []
	g.enemies = g.enemies.filter(func(e): return not e.gone)


# ---------- рисование ----------

func _draw_man(g, e) -> void:
	var j: Dictionary = e.job
	var c: CanvasItem = g.world
	if j["role"] in ["bath", "dry"] and not e.dead:
		_draw_bather(g, e)
		return
	if j["step"] == "row":
		g.Scandal.draw(g, e)
		return
	if e.dead or e.stun > 0.0 or e.moving or e.jump > 0.0 or e.stagger_t > 0.0 or not j["step"] in ["sleep", "sit"] and not (j["step"] == "stand" and (_busy(e) or _dines(g, e))):
		j.erase("draw")
		g._draw_enemy(e)
		j["draw"] = _draw_man
		if home["kind"] == "bath" and j["role"] == "host" and not e.dead:
			Bath.keeper(g, e)
		return
	if j["step"] == "sleep":
		# постель стоит на 14 выше ног: голова на подушке, одеяло от шеи до края
		g._spr_rig(e.style, 0.0, "die", 2, e.pos + LIE)
		Art.spr(c, "blanket", e.pos + OVER - Vector2(0, roundf(sin(g.time * 1.8 + e.pos.x))), int(e.pos.x) % 5)
		var ph := fmod(g.time * 0.5 + e.pos.x, 1.0)
		c.draw_string(ThemeDB.fallback_font, e.pos + Vector2(-26 + ph * 12.0, -62 - ph * 26.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 14 + int(ph * 8.0), Color(0.8, 0.95, 1.0, 1.0 - ph))
		return
	if j["step"] == "sit":
		g.Meals.guest(g, c, e, g.Meals.dish_of(e), e.pos + Vector2(0, -16), e.pos.y - 36.0, int(g.time * 9.0 + e.pos.x))
		return
	Pix.shadow(c, e.pos + Vector2(0, -3), 22.0, 0.45)
	if not _busy(e):      # у скатерти: сидит на подушке и ест
		g.Meals.guest(g, c, e, g.Meals.dish_of(e, ["plov", "lagman", "manty", "non"]), e.pos + Vector2(0, 10), e.pos.y - 4.0, int(g.time * 9.0 + e.pos.x))
		Pix.spr(c, "cushion", e.pos + Vector2(0, 10), 3)
		return
	g._spr_rig(e.style, e.face, "steal", int(g.time * 5.0 + e.pos.x) % 4, e.pos)


# посетитель бани: в воде или рядом, всегда в полотенце, даже когда кричит «Воры!»
func _draw_bather(g, e) -> void:
	var c: CanvasItem = g.world
	var old: bool = e.style in ["elder", "merchant", "changer"]
	var who: String = ("bather2" if old else "bather") if Pix.Hero3D.on else e.style      # без одежды сняты только в Blender
	var anim := "breathe" if Pix.Hero3D.on else "idle"
	var hop: float = absf(sin(g.time * 9.0)) * 5.0 if e.job["step"] == "panic" else 0.0
	if e.job["role"] == "dry":
		var beat := int(g.time * 6.0 + e.pos.x) % 60
		Pix.shadow(c, e.pos + Vector2(0, -3), 22.0, 0.45)
		g._spr_rig(who, PI / 2.0 if e.job["step"] == "panic" else e.face, "sip" if beat < 20 and hop == 0.0 and Pix.Hero3D.on else anim, beat if Pix.Hero3D.on else beat % 2, e.pos + Vector2(0, -hop))
		return
	# в воде видны голова и плечи, на плечах полотенце
	Bath.ring(g, e.pos)
	var bob: float = 38.0 + 2.0 * sin(g.time * 1.5 + e.pos.x) - hop
	g._spr_rig_clip(who, PI / 2.0, anim, int(g.time * 5.0) % 16, e.pos + Vector2(0, bob), e.pos.y)
	Bath.shawl(c, e.pos + Vector2(0, bob - 38.0), Color("2f8fa8") if old else Color("c84b38"))


# хозяин за скатертью: днём ест
func _dines(g, e) -> bool:
	return home["kind"] in ["poor", "upper"] and g._clock_is_day() and e.notice <= 0.0 and e.job["role"] == "host" and flat.any(func(f): return f[1] == "cloth" and f[0]["pos"].distance_to(e.pos) < 96.0) and absf(sin(e.face)) < 0.4


# хозяин у печи или у станка работает руками
func _busy(e) -> bool:
	return absf(angle_difference(e.face, -PI / 2.0)) < 0.3


func draw_high(g, c: CanvasItem) -> void:
	if home["kind"] == "mine":
		Yard.draw_high(g, c)
	Guild.draw_high(g, c)
	Vaults.draw_high(g, c)
	Bosses.draw_high(g, c)
	Sneaks.draw_high(g, c)
	Siab.draw_high(g, c)
	g.Grapple.draw_high(g, c)
	Doves.draw_high(g, c)
	if home["kind"] != "bath":
		return
	if Pix.Props.has("puff"):
		for at: Vector2 in steam:
			Motes.plume(c, at, 3, 120.0, 60.0, Color(0.93, 0.97, 0.98, 0.22), 0.0, 0.14, 4.5)
		return
	for k in steam.size():
		var ph := fmod(g.time * 0.16 + k * 0.137, 1.0)
		var at: Vector2 = steam[k] + Vector2(sin(ph * 4.0 + k) * 26.0, -ph * 120.0)
		c.draw_circle(at, 26.0 + ph * 46.0, Color(0.93, 0.97, 0.98, 0.10 * sin(ph * PI)))


# снимок: --demo=house:вид[:что], несколько через плюс: night+up
func demo(g, kind: String, what := "", skip := 0) -> void:
	if "night" in what:
		g.clock = 900.0
		g.air.update(g, 0.0)
	for d in doors:
		if d["kind"] == kind and d["site"].is_empty():
			if skip > 0:
				skip -= 1
				continue
			enter(g, d)
			break
	g.msgs = []
	match what.get_slice("+", what.get_slice_count("+") - 1):
		"up":
			for p in g.props:
				if p["name"] == "ladder":
					_climb(g, p)
					break
		"hall":
			var r: Array = plan.rooms[1]
			_place(g, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] - 0.9) * TS, -PI / 2.0)
		"out":
			leave(g)
		"cops":
			_bring_cops(g)
		"hide":
			for p in hides:
				if p.get("hide", "") == "nook":
					g.hero.pos = _beside(g, p)
					g._enter_hide(p)
					break
			_bring_cops(g)
