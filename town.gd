extends "res://level.gd"
# Весь Самарканд одной картой. 16 кусков разного размера: внутри каждого место (старое из level.gd или новое
# из places.gd), между ними кривые улочки, тупики и дворы из lanes.gd (их рисует tools/lanes.py).
# Сетка пола общая, поэтому по городу идёшь без загрузок.
# Картинка пола печётся кусками в фоне и хранится на диске; вещи и люди живут все сразу,
# но в игру попадают только ближайшие (stream), чтобы кадр не тяжелел.

const Places := preload("res://places.gd")
const Self := preload("res://level.gd")
const Lightmap := preload("res://lightmap.gd")
const Lanes := preload("res://lanes.gd")
const Strangers := preload("res://strangers.gd")
const Alleys := preload("res://alleys.gd")
const GRID := [
	["village", "craft", "shahizinda", "observatory"],
	["koksaray", "bibi", "bazaar", "oldgrave"],
	["palace", "registan", "mahalla", "caravan"],
	["gur", "rich", "home", "slums"],
]
const NEAR := Vector2(1500, 1150)    # что живёт вокруг вора, мировые пиксели от него
const KEEP := 2                      # картинки дальше стольких кусков выгружаются
const VERSION := 7                   # поменялась рисовка мостовой — поднять, и кэш обновится
# проходы старых районов на улицы (координаты района)
const LINKS := {
	"bazaar": [[-1, 33, 5, 3], [32, 39, 4, 7], [61, 30, 4, 3], [56, -2, 2, 10], [33, -2, 3, 12]],
	"registan": [[30, 43, 4, 3], [20, 36, 4, 10], [40, 36, 4, 10], [31, -2, 2, 8]],
	"mahalla": [[-1, 22, 4, 4], [61, 22, 4, 4], [51, -2, 2, 7], [15, 42, 3, 4], [46, 42, 3, 4]],
	"shahizinda": [[30, 43, 4, 3], [31, -2, 2, 8], [-1, 22, 5, 3], [60, 22, 5, 3]],
	"palace": [[-1, 34, 5, 2]],
}
# куда вору днём нельзя: увидят — тревога
const CLOSED := {
	"bazaar": ["vault"], "registan": ["library"], "mahalla": ["house"], "shahizinda": ["m_e3"],
	"palace": ["harem", "garden", "treasury", "dungeon", "court", "throne", "guardhall"],
}

var cells: Array = []                # куски: см. _make_cell
var room_ids := PackedInt32Array()   # номер комнаты в каждой клетке, -1 — без имени
var now := -1                        # кусок, где сейчас вор
var props_all: Array = []
var people_all: Array = []
var known := {}
var lamps_all: Array = []
var torches_all: Array = []
var fronts_all: Array = []
var extra := {}                      # полные списки мелочи: тени, голуби, деревья, купола
var ariks_all: Array = []
var bridges_all: Array = []
var closed := {}
var next_id := 1
var tick := 0.0
var last_at := Vector2(-1e6, -1e6)
var still_t := 0
var still_at := Vector2(-1e6, -1e6)
var light_im: Image
var light_tex: ImageTexture
var job := -1                        # задача пула, что сейчас печёт
var job_cell := -1
var headless := false
var baked_n := 0
var was_day := true
var day := 0
var gone := {}                       # цели, уже взятые в этом выходе
var mark := ""                       # метка на карте
var shown := {}                      # места, чьё имя уже показали в этом выходе


func cell_of(id: String) -> Dictionary:
	for c in cells:
		if c["id"] == id:
			return c
	return {}


func cell_off(id: String) -> Vector2:
	return cell_of(id).get("org", Vector2.ZERO)


func cell_at(p: Vector2) -> int:
	var t := tile_of(p)
	var row := 0
	while row < 3 and t.y >= Lanes.CELLS[row * 4 + 4][1].position.y:
		row += 1
	var n := row * 4
	while n < row * 4 + 3 and t.x >= Lanes.CELLS[n + 1][1].position.x:
		n += 1
	return n


# кусок в мировых точках
static func area(c: Dictionary) -> Rect2:
	return Rect2(Vector2(c["base"]) * TS, Vector2(c["size"]) * TS)


# ---------- карта ----------

func build() -> void:
	headless = DisplayServer.get_name() == "headless"
	if not headless:
		sweep_cache()
	W = Lanes.SIZE.x
	H = Lanes.SIZE.y
	key = "home"
	def = {"ariks": [], "bridges": [], "soil": [], "grass": [], "pish": [], "brick": [], "carpets": []}
	rooms = []
	halls = []
	for n in Lanes.CELLS.size():
		cells.append(_make_cell(n))
	grid = []
	for row in 4:
		for y in int(cells[row * 4]["size"].y):
			var line := []
			for col in 4:
				line.append_array(cells[row * 4 + col]["sub"].grid[y])
			grid.append(line)
	for c in cells:
		# соседи уже известны: теперь у каждого куска верные стены по краям, можно ставить фасады и огни
		var sub = c["sub"]
		sub.outer = grid
		sub.corner = c["base"]
		sub.city.plan(sub)
		for t in sub._torch_spots():
			sub.torches.append(flame_at(t))
	room_ids.resize(W * H)
	room_ids.fill(-1)
	for c in cells:
		var shift: Vector2i = c["base"]
		for r in c["sub"].rooms:
			var g := [r[0] + shift.x, r[1] + shift.y, r[2], r[3], r[4], r[5]]
			rooms.append(g)
			for y in range(g[1], g[1] + g[3]):
				for x in range(g[0], g[0] + g[2]):
					if room_ids[y * W + x] < 0:
						room_ids[y * W + x] = rooms.size() - 1
		for f in c["sub"].city.fronts:
			var copy: Dictionary = f.duplicate()
			copy["p"] = f["p"] + shift * 16
			fronts_all.append(copy)
		for t: Vector2 in c["sub"].torches:
			torches_all.append(t + Vector2(shift) * TS)
		for a in c["sub"].def.get("ariks", []):
			ariks_all.append([a[0] + shift.x, a[1] + shift.y, a[2], a[3]])
		for b in c["sub"].def.get("bridges", []):
			bridges_all.append([b[0] + shift.x, b[1] + shift.y, b[2], b[3]])
		for k in ["soil", "grass", "brick"]:
			def[k].append_array(c["sub"].def.get(k, []))
		for n in c["sub"].def.get("closed", CLOSED.get(c["id"], [])):
			closed[n] = true
	def["ariks"] = ariks_all
	def["bridges"] = bridges_all
	torches = torches_all
	city.fronts.assign(fronts_all)
	gate_tile = Vector2i(-9, -9)
	gate_pos = Vector2(-9999, -9999)
	_find_way()


func _make_cell(n: int) -> Dictionary:
	var id: String = Lanes.CELLS[n][0]
	var box: Rect2i = Lanes.CELLS[n][1]
	var pad: Vector2i = Lanes.CELLS[n][2]
	var sub := Self.new()
	sub.key = id
	sub.W = box.size.x
	sub.H = box.size.y
	sub.open_edge = true
	sub.season = season
	sub.route_variant = n
	sub.pad = pad
	var plan := map_of(id)
	if id == "bazaar":
		plan = load("res://bazaar.gd").grow(plan)     # ряды Большого Базара
	sub.def = _compose(plan, id, box, pad)
	sub.look = sub.def["look"]
	sub.rooms = sub.def["rooms"]
	sub.halls = sub.def["halls"]
	sub.gate_tile = Vector2i(-9, -9)
	sub.gate_pos = Vector2(-9999, -9999)
	sub.start_pos = sub.def["start"]
	sub._dig()
	var d := map_of(id)
	var org := Vector2(box.position + pad)
	return {"id": id, "n": n, "base": box.position, "size": box.size, "org": org, "sub": sub, "tiles": [], "state": "", "lit": false,
		"start": d["start"] + org, "bell": d["bell"] + org, "stale": false}


# карта места внутри куска: всё сдвинуто на pad, вокруг улочки, проходы на них открыты
func _compose(d: Dictionary, id: String, box: Rect2i, pad: Vector2i) -> Dictionary:
	var out := d.duplicate(true)
	out["look"] = d.get("look", id)
	for k in ["rooms", "halls", "carpets", "ariks", "bridges"]:
		for r in out.get(k, []):
			r[0] += pad.x
			r[1] += pad.y
	for r in out["pish"]:
		r[0] += pad.x * 16
		r[1] += pad.y
	if out.has("medallion"):
		out["medallion"][0] += pad.x * 16
		out["medallion"][1] += pad.y * 16
	for r in links_of(id):
		out["halls"].append([r[0] + pad.x, r[1] + pad.y, r[2], r[3]])
	out["start"] = d["start"] + Vector2(pad)
	out["bell"] = d["bell"] + Vector2(pad)
	out["gate"] = Vector2i(-9, -9)
	var nook := 0
	for q in Lanes.LANES:
		var name := "road"
		if q[4] == "nook":
			name = Alleys.floor_of(nook)
			nook += 1
		var r := Rect2i(q[0], q[1], q[2], q[3]).intersection(box)
		if r.has_area():
			out["rooms"].append([r.position.x - box.position.x, r.position.y - box.position.y, r.size.x, r.size.y, 9, name])
	out["grass"] = out.get("grass", []) + ["nook_green"]
	return out


# проходы места на улочки, кроме тех, что упёрлись бы в городскую стену
static func links_of(id: String) -> Array:
	var out := []
	for r in map_of(id).get("links", LINKS.get(id, [])):
		var side := [id, -1 if r[0] < 0 else (1 if r[0] + r[2] > 64 else 0), 0]
		var side2 := [id, 0, -1 if r[1] < 0 else (1 if r[1] + r[3] > 44 else 0)]
		if side in Lanes.SHUT and side[1] != 0 or side2 in Lanes.SHUT and side2[2] != 0:
			continue
		out.append(r)
	return out


func room_name_at(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= W or y >= H:
		return ""
	var i := room_ids[y * W + x]
	return "" if i < 0 else rooms[i][5]


func free_tiles(at: Vector2, r: int) -> void:
	var c := tile_of(at)
	for y in range(c.y - r - 1, c.y + r):
		for x in range(c.x - r, c.x + r + 1):
			if is_floor(x, y):
				astar.set_point_solid(Vector2i(x, y), false)


# ---------- вещи и люди ----------

# расставить всё по местам. Каждое место строится своими же функциями, только со сдвигом
func fill(g) -> void:
	was_day = g._clock_is_day()
	day = g.day_n
	g.Spent.sweep(g)
	for c in cells:
		_fill_cell(g, c)
	_join(g)


func _fill_cell(g, c: Dictionary) -> void:
	_set_place(g, c)
	var today: int = g.day_n
	c["day"] = g.net.world.cell_day(g, c["n"])
	g.day_n = c["day"]          # место помнит свой день: у двоих по сети вещи встанут одинаково
	g.props = []
	g.enemies = []
	g.traps = []
	g.lamps = []
	g.build_off = c["org"]
	g._fill_place(c["id"])
	Strangers.fill(g, c["id"])
	g.Masters.fill(g, c["id"])
	g.Goals.Kin.fill(g, c["id"])
	preload("res://fest.gd").fill(g, c)
	preload("res://dwellers.gd").fill(g, c["id"])
	preload("res://guide.gd").fill(g, c["id"])
	Alleys.fill(g, self, c)
	preload("res://convoy.gd").fill(g, c["id"])
	g.bounty.fill(g, self, c)
	preload("res://band.gd").fill(g, self, c)
	g.Mourn.fill(g, c["id"])
	preload("res://works.gd").fill(g, c["id"])
	preload("res://vaults.gd").fill(g, c["id"])
	g.Under.fill(g, c["id"])
	preload("res://sneaks.gd").fill(g, c["id"])
	preload("res://siab.gd").fill(g, c["id"])
	preload("res://fishing.gd").fill(g, c["id"])
	preload("res://signs.gd").fill(g, c["id"])
	preload("res://doves.gd").fill(g, c["id"])
	preload("res://bosses.gd").fill(g, c["id"])
	preload("res://ropes.gd").fill(g, c)
	g.Rooftops.fill(g, c)
	g.Road.fill(g, c)
	preload("res://chapter.gd").fill(g, c["id"])
	preload("res://gear_path.gd").fill(g, c["id"])
	g.Robe.fill(g, self, c)
	preload("res://tents.gd").fill(g, c)
	preload("res://orchard.gd").fill(g, c["id"])
	preload("res://hides.gd").fill(g, c)
	preload("res://herd.gd").fill(g, c["id"])
	g.day_n = today
	g.build_off = Vector2.ZERO
	c["props"] = g.props
	c["people"] = g.enemies
	c["traps"] = g.traps
	c["lamps"] = g.lamps
	for p in g.props:
		p["uid"] = next_id
		p["cell"] = c["n"]
		next_id += 1
	g.net.world.stamp(g, g.props, c["id"], c["day"])
	g.FoeArms.deal(g.enemies, c["id"])
	g.net.men.stamp(g, g.enemies, c["id"], c["day"])
	g.Spent.fill(g, self, c)


# собрать общие списки из кусков
func _join(g) -> void:
	props_all = []
	people_all = []
	lamps_all = []
	known = {}
	g.traps = []
	for c in cells:
		props_all.append_array(c["props"])
		people_all.append_array(c["people"])
		lamps_all.append_array(c["lamps"])
		g.traps.append_array(c["traps"])
		_unblock(c["people"])
	_clear_holes()
	for e in people_all:
		known[e] = true
	g.props = props_all
	g.enemies = people_all
	g.lamps = lamps_all


# у лаза всегда можно встать, что бы рядом ни стояло
func _clear_holes() -> void:
	for h in Lanes.HOLES:
		astar.set_point_solid(Vector2i(h[0], h[1]), false)
		astar.set_point_solid(Vector2i(h[2], h[3]), false)


# точка обхода попала на бочку или дерево: сдвинуть на ближайшую свободную клетку
func _unblock(list: Array) -> void:
	for e in list:
		for k in e.wps.size():
			var t := tile_of(e.wps[k])
			if not is_floor(t.x, t.y) or not astar.is_point_solid(t):
				continue
			var best := INF
			for y in range(-3, 4):
				for x in range(-3, 4):
					var q := t + Vector2i(x, y)
					var d := Vector2(x, y).length()
					if d < best and is_floor(q.x, q.y) and not astar.is_point_solid(q):
						best = d
						e.wps[k] = center_of(q)


# чьи дома стоят у этой клетки: места или улочки
func look_near(x: int, y: int) -> String:
	for r in range(1, 6):
		for d in [Vector2i(0, -r), Vector2i(0, r), Vector2i(-r, 0), Vector2i(r, 0)]:
			if is_floor(x + d.x, y + d.y):
				if room_name_at(x + d.x, y + d.y) in ["road", "nook", "nook_green"]:
					return "bazaar"
				return cells[cell_at(Vector2(x, y) * 48.0)]["sub"].look
	return "bazaar"


# прохожие на улицах и открытых дворах места
func people(g, c: Dictionary, n: int) -> void:
	var tries := 0
	n = g.Winter.folk(g, n)
	while n > 0 and tries < 60:
		tries += 1
		var spot := street_spot(c)
		if spot.x < 0.0 or spot.distance_to(g.hero.pos) < 800.0:
			continue
		n -= 1
		var e = g._civ("citizen", ["elder", "citizen_w", "citizen", "citizen2"][(n + int(c["n"])) % 4], spot)
		e.cyc = randf_range(0.5, 3.0)
		e.face = randf() * TAU


# случайная точка на улице или в открытом дворе куска
func street_spot(c: Dictionary) -> Vector2:
	var list: Array = c["sub"].rooms.filter(func(r): return r[5] in ["road", "nook", "nook_green"] or not closed.has(r[5]) and not r[5] in Places.COVER)
	for k in 20:
		var r: Array = list[randi() % list.size()]
		var t := Vector2i(randi_range(r[0], r[0] + r[2] - 1), randi_range(r[1], r[1] + r[3] - 1)) + Vector2i(c["base"])
		if is_floor(t.x, t.y) and not astar.is_point_solid(t):
			return center_of(t)
	return Vector2(-1, -1)


# ---------- что рядом с вором ----------

func _close(p: Vector2, at: Vector2, k := 1.0) -> bool:
	return absf(p.x - at.x) < NEAR.x * k and absf(p.y - at.y) < NEAR.y * k


func stream(g, dt: float) -> void:
	tick -= dt
	var at: Vector2 = g.hero.pos
	if tick > 0.0 and at.distance_to(last_at) < 200.0:
		_bake_step(g)
		return
	tick = 0.2
	last_at = at
	# новое, что появилось за это время: выпавшее оружие, подкрепление
	for p in g.props:
		if not p.has("uid"):
			p["uid"] = next_id
			p["cell"] = cell_at(p["pos"])
			next_id += 1
			props_all.append(p)
			cells[p["cell"]]["props"].append(p)
	for e in g.enemies:
		if not known.has(e):
			known[e] = true
			people_all.append(e)
	var n := cell_at(at)
	if now >= 0 and n != now and area(cells[now]).grow(60.0).has_point(at):
		n = now           # посреди улицы имя места не мигает туда-сюда
	if n != now:
		_enter(g, n)
	_day_turn(g)
	var things := []
	for c in cells:
		# запас: второй конец лаза может стоять в соседнем куске
		if area(c).grow_individual(NEAR.x + 700.0, NEAR.y + 700.0, NEAR.x + 700.0, NEAR.y + 700.0).has_point(at):
			for p in c["props"]:
				if absf(p["pos"].x - at.x) < NEAR.x and absf(p["pos"].y - at.y) < NEAR.y and not p.get("gone", false):
					things.append(p)
	g.props = things
	var crowd := []
	var left := []
	for e in people_all:
		if e.gone:
			known.erase(e)
			continue
		left.append(e)
		if _close(e.pos, at) or not e.dead and e.state == "chase" and _close(e.pos, at, 1.6) or (e.job.has("ends") or e.job.has("cell")) and _close(e.pos, at, 2.2):
			crowd.append(e)
		elif e.state in ["chase", "search", "investigate", "suspicious"] and not g.net.men.hands_over(e):
			e.state = "patrol"
			e.alert = 0.0
	people_all = left
	g.enemies = crowd
	# неподвижное меняется реже: у него запас по расстоянию
	still_t -= 1
	if still_t > 0 and at.distance_to(still_at) < 150.0:
		_bake_step(g)
		return
	still_t = 8
	still_at = at
	torches = torches_all.filter(func(t): return _close(t, at, 1.2))
	g.lamps = lamps_all.filter(func(l): return _close(Vector2(l.x, l.y), at, 1.2))
	city.fronts.assign(fronts_all.filter(func(f): return _close(Vector2(f["p"]) * 3.0, at, 1.2)))
	for k in extra:
		var it: Array = extra[k]
		it[0].set(it[1], _typed(it[0].get(it[1]), it[2].filter(it[3].bind(at))))
	_bake_step(g)


# мелочь соседних систем (тени навесов, голуби, купола) тоже отбирается по расстоянию
func watch(name: String, owner, field: String, where: Callable) -> void:
	extra[name] = [owner, field, owner.get(field).duplicate(), where]


static func _typed(was: Array, list: Array) -> Array:
	var out := was.duplicate()
	out.clear()
	out.append_array(list)
	return out


func _set_place(g, c: Dictionary) -> void:
	key = c["id"]
	look = c["sub"].look
	start_pos = c["start"]
	bell_pos = c["bell"]
	g.district = g.DISTRICTS.find(key)


func _enter(g, n: int) -> void:
	var first := now < 0
	now = n
	_set_place(g, cells[n])
	g.enter_place(first)


# рассвет и закат: ночью прохожие уходят, утром город расставляется заново там, где вора нет
func _day_turn(g) -> void:
	var sun: bool = g._clock_is_day()
	if sun != was_day:
		was_day = sun
		if sun and season != g.season():
			_reseason(g)
		if sun:
			for c in cells:
				c["stale"] = true
			for e in g.enemies:
				if e.type == "merchant":
					e.doze = false
			people(g, cells[now], 3)
			if not g.net.world.pinned:      # вор ещё здесь: утром выходят и свои, и гид
				g.build_off = cells[now]["org"]
				preload("res://dwellers.gd").fill(g, cells[now]["id"])
				preload("res://guide.gd").fill(g, cells[now]["id"])
				g.build_off = Vector2.ZERO
			preload("res://caravan.gd").news(g)
		else:
			# те, кто на виду, идут домой сами (game._civs_home), остальных просто уже нет на улице
			for e in people_all:
				if e.type == "citizen" and not e in g.enemies and not e.job.has("run"):
					if e.job.has("hand"):
						preload("res://caravan.gd")._drop(e)
					e.gone = true
				elif e.job.has("day") and not e in g.enemies:
					e.job["run"].call(g, e, 0.0)
				elif e.type == "merchant" and cells[cell_at(e.pos)]["id"] != "shahizinda":
					e.doze = true
	if g.net.world.pinned:
		return          # вдвоём утро в каждом месте объявляет хозяин (net_world.gd)
	for c in cells:
		if not c["stale"] or c["n"] == now:
			continue
		if area(c).grow_individual(NEAR.x, NEAR.y, NEAR.x, NEAR.y).has_point(g.hero.pos):
			continue
		c["stale"] = false
		_refill(g, c)
		return


func _refill(g, c: Dictionary) -> void:
	var keep := [g.props, g.enemies, g.lamps, g.traps, g.district, key]
	for e in c["people"]:
		if not e.state == "chase":
			e.gone = true
	props_all = props_all.filter(func(p): return p["cell"] != c["n"])
	lamps_all = lamps_all.filter(func(l): return not l in c["lamps"])
	var traps: Array = g.traps.filter(func(t): return not t in c["traps"])
	for y in range(c["base"].y, c["base"].y + c["size"].y):
		for x in range(c["base"].x, c["base"].x + c["size"].x):
			if is_floor(x, y):
				astar.set_point_solid(Vector2i(x, y), false)
	_fill_cell(g, c)
	if gone.has(c["id"]):
		for p in c["props"]:
			if p["kind"] == "keychest":
				p["taken"] = true
				p["locked"] = false
	props_all.append_array(c["props"])
	lamps_all.append_array(c["lamps"])
	_clear_holes()
	_unblock(c["people"])
	for e in c["people"]:
		known[e] = true
		people_all.append(e)
	c["lit"] = false
	c["state"] = "" if c["state"] == "" else c["state"]
	g.props = keep[0]
	g.enemies = keep[1]
	g.lamps = keep[2]
	g.traps = traps + c["traps"]
	_set_place(g, cells[now])


# ---------- картинка ----------

# на рассвете наступило новое время года: картинки улиц перерисовываются
func _reseason(g) -> void:
	finish_work()
	season = g.season()
	for c in cells:
		c["sub"].season = season
		for k in ["parts", "out", "unsaved"]:
			c.erase(k)
		c["tiles"] = []
		c["state"] = ""
		c["lit"] = false
	g.air.setup(g)
	ready_now(g)


# прошлый выход был в тот же сезон: готовые картинки берём оттуда
func adopt(old) -> void:
	for n in cells.size():
		if old.cells[n]["state"] == "ready" and not old.cells[n].has("parts"):
			cells[n]["tiles"] = old.cells[n]["tiles"]
			cells[n]["state"] = "ready"


func _distance(n: int) -> int:
	return maxi(absi(n % 4 - now % 4), absi(n / 4 - now / 4))


# печь по одному куску в фоне: сперва тот, что ближе к вору
func _bake_step(g) -> void:
	if headless:
		return
	for c in cells:
		if c.has("parts"):
			_upload(c)
			return
	if job >= 0:
		if not WorkerThreadPool.is_task_completed(job):
			return
		WorkerThreadPool.wait_for_task_completion(job)
		job = -1
		_take(g, cells[job_cell])
		return
	for c in cells:
		if c["state"] == "ready" and not c.has("parts") and _distance(c["n"]) > KEEP:
			c["tiles"] = []
			c["state"] = ""
	var best := -1
	var least := INF
	for c in cells:
		if c["state"] == "ready" and c["lit"] or _distance(c["n"]) > KEEP:
			continue
		var d := area(c).get_center().distance_to(g.hero.pos)
		if d < least:
			least = d
			best = c["n"]
	if best < 0:
		for c in cells:
			if c.has("unsaved"):
				var im: Image = c["unsaved"]
				c.erase("unsaved")
				job_cell = c["n"]
				job = WorkerThreadPool.add_task(_store.bind(im, "user://city/%d_%d_%s.webp" % [VERSION, season, c["id"]]), true)
				return
	if best >= 0:
		job_cell = best
		var snap := _snapshot(cells[best])
		job = WorkerThreadPool.add_task(_work.bind(cells[best], snap), true)


# всё, что видно с этой точки, должно быть готово сразу: при входе в город ждём
func ready_now(g) -> void:
	if headless:
		return
	if job >= 0:
		WorkerThreadPool.wait_for_task_completion(job)
		job = -1
		_take(g, cells[job_cell])
	var near := []
	for c in cells:
		if area(c).grow_individual(680, 420, 680, 420).has_point(g.hero.pos):
			near.append(c)
	var tasks := []
	for c in near:
		if c["state"] != "ready" or not c["lit"]:
			tasks.append(WorkerThreadPool.add_task(_work.bind(c, _snapshot(c), false), true))
	for t in tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	for c in near:
		_take(g, c)
		while c.has("parts"):
			_upload(c)


func _upload(c: Dictionary) -> void:
	c["tiles"].append(ImageTexture.create_from_image(c["parts"].pop_front()))
	if c["parts"].is_empty():
		c.erase("parts")


# картинки от прошлой рисовки больше не нужны
static func sweep_cache() -> void:
	for f in DirAccess.get_files_at("user://city") if DirAccess.dir_exists_absolute("user://city") else PackedStringArray():
		if f.ends_with(".webp") and not f.begins_with("%d_" % VERSION):
			DirAccess.remove_absolute("user://city/" + f)


func finish_work() -> void:
	if job >= 0:
		WorkerThreadPool.wait_for_task_completion(job)
		job = -1


# огни и высокие предметы вокруг куска: копия для фонового потока
func _snapshot(c: Dictionary) -> Dictionary:
	var box := area(c).grow(400.0)
	var posts := []
	for p in props_all:
		if (p["los"] or p["name"] in ["fountain", "tut"]) and box.has_point(p["pos"]):
			posts.append({"pos": p["pos"], "name": p["name"], "los": p["los"], "cols": p["cols"].duplicate(true)})
	return {"torches": torches_all.filter(func(t): return box.has_point(t)), "lamps": lamps_all.filter(func(l): return box.has_point(Vector2(l.x, l.y))),
		"fronts": fronts_all.filter(func(f): return box.has_point(Vector2(f["p"]) * 3.0)), "props": posts, "trees": extra.get("trees", [null, "", []])[2].filter(func(t): return box.has_point(t))}


func _work(c: Dictionary, snap: Dictionary, save := true) -> void:
	var out := {}
	if c["state"] != "ready":
		var path := "user://city/%d_%d_%s.webp" % [VERSION, season, c["id"]]
		var im: Image = null
		if FileAccess.file_exists(path):
			im = Image.load_from_file(path)
		if im == null or im.is_empty() or im.get_width() != c["size"].x * F.T:
			c["sub"].astar = null
			c["sub"]._find_way()
			im = c["sub"].paint_alone()
			var shift := Vector2(c["base"]) * TS
			var trees: Array[Vector2] = []
			for t in snap["trees"]:
				trees.append(t - shift)
			preload("res://seasons.gd").scatter(im, c["sub"], trees)
			if save:
				DirAccess.make_dir_recursive_absolute("user://city")
				im.save_webp(path)
			else:
				c["unsaved"] = im      # при входе в город не ждём записи на диск, запишем потом в фоне
		im.convert(Image.FORMAT_RGB8)
		out["parts"] = []
		var half := Vector2i(im.get_width() / 2, im.get_height() / 2)
		for k in 4:
			out["parts"].append(im.get_region(Rect2i(Vector2i(k % 2, k / 2) * half, half)))
	if not c["lit"]:
		out["light"] = Lightmap.new().region(self, Rect2i(c["base"], c["size"]), snap)
	c["out"] = out


func _store(im: Image, path: String) -> void:
	DirAccess.make_dir_recursive_absolute("user://city")
	im.save_webp(path)


func _take(g, c: Dictionary) -> void:
	var got: Dictionary = c.get("out", {})
	c.erase("out")
	if got.has("parts"):
		c["tiles"] = []
		c["parts"] = got["parts"]      # на видеокарту по четверти за кадр, чтобы игра не дёргалась
		c["state"] = "ready"
		baked_n += 1
	if got.has("light"):
		var im: Image = got["light"]
		light_im.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(c["base"]) * 4)
		light_tex.update(light_im)
		c["lit"] = true


# карта света всего города: сперва просто открытое небо, куски проявляются по мере готовности
func start_light() -> Dictionary:
	light_im = Image.create(W * 4, H * 4, false, Image.FORMAT_RGBA8)
	light_im.fill(Color(0, 0, 0, 1))
	light_tex = ImageTexture.create_from_image(light_im)
	return {"map": light_tex, "solid": Lightmap.new()._solid_texture(self)}


func draw_floor(g, c: CanvasItem) -> void:
	for cell in cells:
		var half := Vector2(cell["size"]) * TS * 0.5
		var base := Vector2(cell["base"]) * TS
		if not Rect2(g.cam - Vector2(80, 80), Vector2(1440, 880)).intersects(Rect2(base, half * 2.0)):
			continue
		if cell["tiles"].is_empty():
			c.draw_rect(Rect2(base, half * 2.0), Color("3a2a22"))
		for k in cell["tiles"].size():
			var at := base + Vector2(k % 2, k / 2) * half
			if Rect2(g.cam - Vector2(80, 80), Vector2(1440, 880)).intersects(Rect2(at, half)):
				c.draw_texture_rect(cell["tiles"][k], Rect2(at, half), false)
