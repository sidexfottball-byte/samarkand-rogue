extends "res://level.gd"
# Дом изнутри: маленькая карта. Комнаты собираются из заготовок по зерну дома, поэтому у каждого дома свой план,
# и он не меняется от захода к заходу. Список вещей лежит в things, расставляет и оживляет их houses.gd.
# Записи в things: [что, x, y, прочее] в клетках этой карты.
const OPEN := "hovli_bog"           # сад под открытым небом
const IN := "hovli"                 # под крышей (есть в atmosphere.gd COVER)
const WALLS := {
	"poor": {"void": Color("0b0809"), "wall1": Color("b98a5e"), "wall2": Color("a87a52"), "mortar": Color("7a5538"), "cornice": Color("8a5a3a"), "band1": Color("8f4a34"), "band2": Color("d8b98a"), "trim": Color("9a6a40"), "niche": false},
	"upper": {"void": Color("0b0809"), "wall1": Color("c99a6a"), "wall2": Color("b8895c"), "mortar": Color("835d3e"), "cornice": Color("a86c40"), "band1": Color("1f7f7d"), "band2": Color("ead9b0"), "trim": Color("d9a040"), "niche": true},
	"rich": {"void": Color("090a12"), "wall1": Color("dccdae"), "wall2": Color("cfbf9f"), "mortar": Color("9c8c70"), "cornice": Color("e6d8b4"), "band1": Color("1d5fa8"), "band2": Color("2fb0c0"), "trim": Color("e6b422"), "niche": true},
	"tea": {"void": Color("0b0809"), "wall1": Color("a8683f"), "wall2": Color("985c37"), "mortar": Color("6a3d26"), "cornice": Color("c08a50"), "band1": Color("b8392b"), "band2": Color("f0dcb0"), "trim": Color("e0b040"), "niche": true},
	"bath": {"void": Color("070c10"), "wall1": Color("9fb9bd"), "wall2": Color("8faab0"), "mortar": Color("5d7a84"), "cornice": Color("cfe0de"), "band1": Color("1f6f9a"), "band2": Color("e8f2ee"), "trim": Color("59b9c4"), "niche": false},
}
const MINE := {"void": Color("0b0809"), "wall1": Color("c0905f"), "wall2": Color("ad7f54"), "mortar": Color("7a5538"), "cornice": Color("94623e"), "band1": Color("8f4a34"), "band2": Color("d8b98a"), "trim": Color("a87444"), "niche": false}
const LAIR := {"void": Color("090608"), "wall1": Color("6e4a3a"), "wall2": Color("5e3e32"), "mortar": Color("3a2620"), "cornice": Color("7a5240"), "band1": Color("8f2f34"), "band2": Color("c89a5a"), "trim": Color("a87444"), "niche": false}
const TRADES := ["clay", "coins", "tea", "loom", "books", "garden"]     # ремесло: порядок как в streets.HOMES

var kind := "poor"
var trade := ""
var things: Array = []
var beds: Array = []                # где спят
var spots: Array = []               # где хозяин занят днём: [место, куда смотрит]
var seats: Array = []               # гости: [место, кто: tea или bath]
var exit_at := Vector2.ZERO         # клетка порога
var vault_at := Vector2i.ZERO       # левый верхний угол тайника (vaults.gd)
var floors: Array = []              # чем выложен пол каждой комнаты
var rng := RandomNumberGenerator.new()
var made := []                      # размер и комнаты лавки, по которым нарисован план (wing.gd)
var looks: Array = []               # своя лавка: стены каждой комнаты (wing.gd)
static var lot := {}                # чья лавка сейчас открывается


# ---------- план ----------

func draft(what: String, seed_n: int, work := "") -> void:
	kind = what
	trade = work
	key = "house"
	look = "mahalla"
	rng.seed = seed_n * 7919 + 13
	if trade == "":
		trade = ["loom", "clay", "books"][rng.randi() % 3]
	rooms = []
	halls = []
	match kind:
		"poor": _poor()
		"upper": _upper()
		"rich": _rich()
		"tea": _tea()
		"bath": _bath()
		"mine": _yard()
		"guild": _lair()
		"roofs": _roofs()
		"vault": _vault()
		"boss": _hall()
		"sneak": _quiet()
		"siab": _gorge()
		"doves": _dovecote()
	_settle()
	def = {"rooms": rooms, "halls": halls, "carpets": [], "gate": Vector2i(-9, -9), "start": exit_at, "bell": Vector2(-9, -9), "brick": [], "pish": []}


func _room(x: int, y: int, w: int, h: int, floor_kind: String, name := IN) -> Rect2i:
	rooms.append([x, y, w, h, 0, name])
	floors.append(floor_kind)
	return Rect2i(x, y, w, h)


func _put(what: String, x: float, y: float, more = null) -> void:
	things.append([what, x, y, more])


# вещи вдоль верхней стены: перемешать и расставить с просветами; gap — проём, который нельзя закрыть
func _row(r: Rect2i, list: Array, gap := Vector2(-99, -99)) -> void:
	var order := list.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	var x := r.position.x + 0.1
	var end := r.end.x - 0.1
	var sum := 0.0
	for it in order:
		sum += WIDE.get(it[0], 1.0)
	var free := maxf(0.0, end - x - sum - (gap.y - gap.x if gap.x > 0.0 else 0.0))
	for it in order:
		var w: float = WIDE.get(it[0], 1.0)
		var step := rng.randf() * free * 0.5
		free -= step
		x += step
		if x + w > gap.x and x < gap.y:
			x = gap.y
		if x + w > end + 0.05:
			break
		var at := x + w * 0.5
		_put(it[0], at, r.position.y + (0.72 if not it[0] in ["shelf", "window", "suzani"] else 0.0), it[1] if it.size() > 1 else null)
		if it[0] in ["hearth", "loom", "wheel", "scrolls", "samovar", "cupboard", "anvil"]:
			spots.append([Vector2(at, r.position.y + 1.75), -PI / 2.0])
		x += w

const WIDE := {"hearth": 1.6, "cupboard": 1.4, "chest": 1.3, "casket": 1.3, "shelf": 1.6, "window": 1.4, "suzani": 1.3, "barrel": 1.1, "urn": 0.7, "sack": 0.9, "loom": 1.8, "wheel": 1.5, "scrolls": 1.7,
	"samovar": 1.4, "lamp": 0.8, "ware": 1.1, "coins": 0.9, "food": 1.1, "ladder": 1.2, "kazan": 1.1, "grain": 0.9, "plant": 0.9}


func _bed_at(x: float, y: float) -> void:
	_put("bed", x, y, rng.randi() % 5)
	beds.append(Vector2(x, y))


# боковая комната: слева (-1) или справа (1) от главной, дверь в две клетки
func _side(m: Rect2i, dir: int, w: int, h: int, floor_kind: String) -> Rect2i:
	var y := m.position.y + rng.randi_range(0, maxi(0, m.size.y - h))
	var r := _room(m.position.x - 1 - w if dir < 0 else m.end.x + 1, y, w, h, floor_kind)
	var top := maxi(y + 1, m.position.y + 1)
	var low := mini(y + h, m.end.y) - 2
	halls.append([m.position.x - 1 if dir < 0 else m.end.x, rng.randi_range(top, maxi(top, low)), 1, 2])
	return r


func _door(m: Rect2i, x := -1) -> void:
	if x < 0:
		x = m.position.x + rng.randi_range(1, m.size.x - 3)
	halls.append([x, m.end.y, 2, 1])
	exit_at = Vector2(x + 1.0, m.end.y + 0.72)


# свой двор: пустырь за забором, остальное построит вор (yard.gd)
func _yard() -> void:
	load("res://wing.gd").plan(self, lot)


# логово гильдии: один большой зал, круг и толпу ставит guild.gd
func _lair() -> void:
	_room(0, 0, 30, 19, "clay")
	halls.append([14, 19, 2, 1])
	exit_at = Vector2(15.0, 19.72)


# побег: крыши через проулки, спуск на последней
func _roofs() -> void:
	for r in load("res://guild.gd").ROOFS:
		_room(r[0], r[1], r[2], r[3], "roof", OPEN)
	exit_at = Vector2(rooms[-1][0] + 6.4, rooms[-1][1] + 2.6)


# тайник: пол вырезан по буквам из vaults.gd
func _vault() -> void:
	for r in load("res://vaults.gd").boxes(trade):
		_room(r[0], r[1], r[2], r[3], "vault")
	exit_at = Vector2(0.95, 6.3)


# зал босса: одна большая комната, дверь внизу посередине
func _hall() -> void:
	_room(0, 0, 22, 12, load("res://bosses.gd").LIST[trade]["floor"])
	halls.append([10, 12, 2, 1])
	exit_at = Vector2(11.0, 12.72)


# тихая вылазка: двор, сад и залы из sneaks.gd
func _quiet() -> void:
	var m: Dictionary = load("res://sneaks.gd").MAPS[trade]
	for r in m["rooms"]:
		_room(r[0], r[1], r[2], r[3], r[4], OPEN if r[5] else IN)
	for r in m["halls"]:
		halls.append(r.duplicate())
	exit_at = m["exit"]


# крыша с голубятней, рисует doves.gd
func _dovecote() -> void:
	_room(0, 0, 18, 9, "roof", OPEN)
	exit_at = Vector2(2.0, 7.9)


# ущелье Сиаб: всё под небом, рисует siab_paint.gd
func _gorge() -> void:
	for r in load("res://siab.gd").boxes():
		_room(r[0], r[1], r[2], r[3], "siab", OPEN)
	exit_at = Vector2(3.2, 5.0)


# глиняный дом: одна комната с печью и, может быть, чулан или спальня
func _poor() -> void:
	var m := _room(0, 0, rng.randi_range(7, 9), rng.randi_range(5, 6), "clay")
	_door(m)
	var row := [["hearth"], ["shelf", rng.randi() % 5]]
	var hide: String = ["barrel", "cupboard", "chest_hide"][rng.randi() % 3]
	row.append([hide])
	row.append([["urn"], ["sack"], ["window"]][rng.randi() % 3])
	_row(m, row)
	var c := Vector2(m.get_center()) + Vector2(rng.randf_range(-0.6, 0.6), 0.6)
	_put("cloth", c.x, c.y + 0.4, "poor")
	_put("bowl", c.x + 0.9, c.y + 0.95)
	spots.append([c + Vector2(-1.5, 0.2), 0.0])
	var dir := -1 if rng.randf() < 0.5 else 1
	var bed_room := m
	if rng.randf() < 0.75:
		var s := _side(m, dir, 4, rng.randi_range(4, 5), "clay")
		if rng.randf() < 0.55:
			bed_room = s
			_row(s, [["coins"], ["cupboard"]] if hide != "cupboard" else [["coins"], ["barrel"]])
		else:
			_row(s, [["grain"], ["barrel"], ["coins"]])
			_put("sack", s.position.x + 0.7, s.end.y - 0.5)
	else:
		_put("coins", m.position.x + 0.6 if dir < 0 else m.end.x - 0.6, m.position.y + 1.9)
	var two := rng.randf() < 0.6
	var bx := bed_room.position.x + 1.15 if bed_room != m or dir > 0 else bed_room.end.x - 1.15
	_bed_at(bx, bed_room.position.y + 2.75)
	if two:
		_bed_at(bx, bed_room.position.y + 3.75)
	_put("rug", (m.position.x if bx > c.x else m.end.x) + (1.3 if bx > c.x else -1.3), m.end.y - 0.5)
	_boards(2)


# дом с балаханой: внизу мастерская, наверху спальня с окном на крышу
func _upper() -> void:
	var m := _room(0, 0, rng.randi_range(9, 11), 6, "planks")
	_door(m)
	var tool: String = {"loom": "loom", "clay": "wheel", "books": "scrolls", "garden": "plant", "coins": "scrolls", "tea": "samovar"}[trade]
	_row(m, [["ladder"], [tool], ["hearth"], ["shelf", rng.randi() % 5], [["cupboard"], ["barrel"]][rng.randi() % 2]])
	var c := Vector2(m.get_center()) + Vector2(rng.randf_range(-1.2, 1.2), 0.9)
	_put("cloth", c.x, c.y + 0.3, "upper")
	spots.append([c + Vector2(1.5, 0.1), PI])
	_put("rug", m.position.x + 1.4 if c.x > m.get_center().x else m.end.x - 1.4, m.end.y - 0.6)
	if rng.randf() < 0.7:
		var s := _side(m, -1 if rng.randf() < 0.5 else 1, 5, 5, "clay")
		_row(s, [["ware"], ["barrel"], ["grain"]])
		_put("ware", s.position.x + 0.7, s.end.y - 0.6)
	# верхний этаж лежит выше на карте, туда ведёт лестница
	var u := _room(rng.randi_range(0, 2), -10, rng.randi_range(7, 9), 5, "planks")
	_row(u, [["down"], ["out"], ["chest"], ["cupboard"]])
	var bx := u.end.x - 1.2 if rng.randf() < 0.5 else u.position.x + 1.2
	_bed_at(bx, u.position.y + 2.7)
	_bed_at(bx, u.position.y + 3.8)
	_put("lamp", u.position.x + 0.5 if bx > u.get_center().x else u.end.x - 0.5, u.end.y - 0.4)
	spots.append([Vector2(u.get_center().x, u.position.y + 1.9), -PI / 2.0])
	_boards(3)


# дом богача: сад с хаузом, айван на колоннах, спальня и сокровищница
func _rich() -> void:
	var g := _room(0, 0, 14, 6, "grass", OPEN)
	_door(g, 6)
	_put("hauz", 3.2 if rng.randf() < 0.5 else 10.8, 4.2)
	var hx: float = things[-1][1]
	_put("tut", 14.0 - hx + rng.randf_range(-1.0, 1.0), 2.4)
	_put("plant", 0.6, 0.7)
	_put("plant", 13.4, 0.7)
	_put("lamp", 5.4, 0.7)
	_put("lamp", 8.6, 0.7)
	spots.append([Vector2(hx + (2.6 if hx < 7.0 else -2.6), 3.6), PI if hx < 7.0 else 0.0])
	var m := _room(0, -10, 14, 7, "marble")
	halls.append([5, -3, 4, 3])
	for x: float in [3.4, 10.6]:
		for y: float in [-7.4, -4.4]:
			_put("pillar", x, y)
	var dir := -1 if rng.randf() < 0.5 else 1
	_row(m, [["suzani"], ["cupboard"], ["shelf", 3], ["ware"], ["scrolls"], ["window"], ["lamp"]])
	_put("topchan", 7.0, -6.4)
	_put("tray", 7.0, -6.35)
	_put("rug", 1.6 if rng.randf() < 0.5 else 12.4, -3.6)
	spots.append([Vector2(7.0, -4.9), -PI / 2.0])
	var a := _side(m, dir, 6, 6, "carpet")            # спальня
	_row(a, [["cupboard"], ["window"], ["ware"], ["lamp"]])
	_bed_at(a.get_center().x + 0.5, a.position.y + 2.9)
	_bed_at(a.get_center().x + 0.5, a.position.y + 4.1)
	var b := _side(m, -dir, 5, 5, "carpet")           # сокровищница
	_row(b, [["casket"], ["lamp"], ["ware"]])
	_put("chest_hide", b.position.x + 0.8, b.end.y - 0.6)
	_put("rug", b.get_center().x + 0.7, b.position.y + 3.0)
	_boards(3)


# чайхана: помосты с гостями, самовар, кухня
func _tea() -> void:
	var m := _room(0, 0, rng.randi_range(13, 15), 8, "planks")
	_door(m, m.size.x / 2 - 1)
	var dir := -1 if rng.randf() < 0.5 else 1
	_row(m, [["samovar"], ["hearth"], ["shelf", 0], ["shelf", 2], ["window"], ["suzani"], ["lamp"]])
	var xs := [2.2, m.size.x - 2.2]
	var tops := [Vector2(xs[0], 3.6), Vector2(xs[1], 3.6), Vector2(xs[0], 6.8), Vector2(xs[1], 6.8)]
	for k in tops.size():
		var t: Vector2 = tops[k]
		_put("topchan", t.x, t.y, k)
		_put("tray", t.x, t.y + 0.01)      # гости поверх подноса: их коса перед ним
		if k != 3 or rng.randf() < 0.5:
			seats.append([t + Vector2(-0.9, 0.03), "tea"])
			seats.append([t + Vector2(0.9, 0.03), "tea"])
	_put("food", m.size.x * 0.5 - 1.1, 4.4)
	_put("order", m.size.x * 0.5 + 0.4, 2.9)
	_put("rug", m.size.x * 0.5 + 1.0, 4.9)
	var s := _side(m, dir, 5, 5, "clay")
	_row(s, [["till"], ["kazan"], ["barrel"]])
	_put("grain", s.position.x + 0.7, s.end.y - 0.5)
	_bed_at(s.get_center().x + 0.6, s.position.y + 3.4)
	_boards(2)


# баня: раздевалка с узелками, над бассейном купол, комната восьмигранная
func _bath() -> void:
	var g := _room(0, 0, 11, 5, "brick")
	_door(g, 4)
	for x: float in [2.0, 8.6]:
		_put("bench", x, 0.95)
		for k in 2:
			_put("bundle", x - 0.45 + k * 0.9, 0.75, rng.randi() % 5)
	_put("cupboard", 10.3, 2.5)
	_put("urn", 0.6, 2.4)
	_put("lamp", 0.6, 4.4)
	spots.append([Vector2(4.6, 2.2), PI / 2.0])
	_room(1, -14, 11, 11, "tile")
	_room(-1, -12, 15, 7, "tile")
	halls.append([5, -3, 2, 3])
	_put("undress", 8.6, 4.5)
	_put("pool", 6.5, -6.4)
	for v: Vector2 in [Vector2(-0.3, -10.6), Vector2(13.3, -10.6), Vector2(-0.3, -5.8), Vector2(13.3, -5.8)]:
		_put("lamp", v.x, v.y)
	_put("bench", 4.0, -13.05)
	_put("bench", 9.4, -13.05)
	_put("bundle", 9.0, -13.25, 2)
	_put("barrel", 11.4, -13.3)
	for v: Vector2 in [Vector2(5.0, -8.3), Vector2(7.9, -8.0), Vector2(6.3, -7.3)]:
		seats.append([v, "bath"])
	for v: Vector2 in [Vector2(2.7, -6.2), Vector2(10.6, -8.9)]:
		seats.append([v, "dry"])          # отдыхают у воды в полотенцах
	spots.append([Vector2(9.5, 3.4), 0.0])          # банщик остаётся в раздевалке: в зале у воды все в полотенцах


# скрипучие половицы: в проёмах и у добычи, где пройдёшь наверняка
func _boards(n: int) -> void:
	var list := []
	for h in halls:
		if h[2] == 1:
			list.append(Vector2(h[0] + 0.5, h[1] + 1.1))
	for t in things:
		if t[0] in ["chest", "casket", "coins", "ware", "till"]:
			list.append(Vector2(t[1], ceilf(t[2]) + 0.9))
	for b: Vector2 in beds:
		list.append(b + Vector2(1.6 if rng.randf() < 0.5 else -1.6, 0.0))
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = list[i]
		list[i] = list[j]
		list[j] = t
	for v: Vector2 in list:
		var inside := false
		for r in rooms + halls:
			if Rect2(r[0], r[1], r[2], r[3]).grow(-0.3).has_point(v):
				inside = true
		if inside and n > 0:
			n -= 1
			_put("board", v.x, v.y)


# сдвинуть дом в середину карты; карта не меньше экрана, вокруг темнота
func _settle() -> void:
	if kind == "mine":      # комнаты лавки стоят на своих местах
		return
	var box := Rect2i(rooms[0][0], rooms[0][1], 1, 1)
	for r in rooms + halls:
		box = box.merge(Rect2i(r[0], r[1], r[2], r[3]))
	W = maxi(28, box.size.x + 6)
	H = maxi(17, box.size.y + 8)
	var d := Vector2i((W - box.size.x) / 2, (H - box.size.y) / 2 + 1) - box.position
	for r in rooms + halls:
		r[0] += d.x
		r[1] += d.y
	for t in things:
		t[1] += d.x
		t[2] += d.y
	for k in beds.size():
		beds[k] += Vector2(d)
	for s in spots + seats:
		s[0] += Vector2(d)
	exit_at += Vector2(d)
	vault_at += d


# ---------- карта и картинка ----------

func build() -> void:
	gate_tile = Vector2i(-9, -9)
	gate_pos = Vector2(-9999, -9999)
	start_pos = exit_at
	bell_pos = exit_at
	_dig()
	city.fronts.clear()
	_find_way()
	torches = []
	floor_im = _paint() if kind != "vault" else load("res://under.gd").floor_of(self)
	texture = ImageTexture.create_from_image(floor_im)


func _paint() -> Image:
	if kind == "siab":
		return load("res://siab_paint.gd").paint(self)
	if kind == "doves":
		return load("res://doves.gd").paint(self)
	_busy.lock()
	var N := F.T
	var p: Dictionary = MINE if kind == "mine" else (LAIR if kind in ["guild", "roofs"] else (load("res://vaults.gd").LOOK[trade] if kind in ["vault", "boss"] else WALLS["rich" if kind == "sneak" else kind]))
	var im := Image.create(W * N, H * N, false, Image.FORMAT_RGBA8)
	im.fill(p["void"])
	if kind == "roofs":
		_paint_roofs(im)
		_busy.unlock()
		return im
	for k in rooms.size():
		var r: Array = rooms[k]
		var px := Rect2i(r[0] * N, r[1] * N, r[2] * N, r[3] * N)
		if floors[k] == "planks":
			M.planks(im, px, int(rng.seed % 97))
			continue
		for y in range(r[1], r[1] + r[3]):
			for x in range(r[0], r[0] + r[2]):
				_tile(im, floors[k], p, x, y)
		if floors[k] == "carpet":
			M.carpet(im, Pix.PAL["palace"], px.grow(-20))
	for r in halls:
		var kind_here: String = floors[0] if r[1] + r[3] > rooms[0][1] else "clay"
		if kind == "mine":
			kind_here = "planks" if r[1] > rooms[0][1] and floors[0] == "planks" else "clay"
		for y in range(r[1], r[1] + r[3]):
			for x in range(r[0], r[0] + r[2]):
				if room_name_at(x, y) == "":
					if kind_here == "planks":
						M.planks(im, Rect2i(x * N, y * N, N, N), 5)
					else:
						_tile(im, "marble" if kind == "rich" else ("tile" if kind == "bath" else "clay"), p, x, y)
	var strip := Image.create(W * N, 64, false, Image.FORMAT_RGBA8)
	if kind in ["poor", "mine"]:
		_mud(strip, p)
	else:
		M.wall_face(strip, p, W * N, [], "check" if kind in ["upper", "bath"] else "girih")
	var faces := {}
	for y in H:
		for x in W:
			if is_floor(x, y):
				continue
			if kind == "mine" and _near_wall(x, y):
				p = load("res://wing.gd").side(self, x, y)
				if not faces.has(p):
					faces[p] = Image.create(W * N, 64, false, Image.FORMAT_RGBA8)
					if p["face"] == "mud":
						_mud(faces[p], p)
					else:
						M.wall_face(faces[p], p, W * N, [], p["face"])
				strip = faces[p]
			if is_floor(x, y + 1):
				im.blit_rect(strip, Rect2i(x * N, 32, N, 32), Vector2i(x, y) * N)
			elif is_floor(x, y + 2):
				im.blit_rect(strip, Rect2i(x * N, 0, N, 32), Vector2i(x, y) * N)
			elif is_floor(x, y - 1):
				M.bottom_wall(im, p, x * N, y * N)
			elif is_floor(x + 1, y) or is_floor(x - 1, y):
				M.side_wall(im, p, x * N, y * N, is_floor(x + 1, y))
			elif _near_floor(x, y) or is_floor(x + 1, y + 2) or is_floor(x - 1, y + 2):
				M.cap(im, p, x * N, y * N)
	_wall_shadows(im)
	if kind == "mine":
		load("res://greenroom.gd").dress(self, im)
	_busy.unlock()
	return im


func _near_wall(x: int, y: int) -> bool:
	for v in range(y - 1, y + 3):
		for u in range(x - 1, x + 2):
			if is_floor(u, v):
				return true
	return false


# ночные крыши: плоская глина с бортиком, под ней тёмный фасад с окнами, внизу проулок
func _paint_roofs(im: Image) -> void:
	var N := F.T
	for y in H * N:
		F.box(im, 0, y, W * N, 1, Color("1a1826").lerp(Color("2a2230"), float(y) / (H * N)))
	for k in rooms.size():
		var r: Array = rooms[k]
		var a := Vector2i(r[0], r[1]) * N
		var s := Vector2i(r[2], r[3]) * N
		var tone: Color = [Color("b08458"), Color("a87a50"), Color("b88c62")][k % 3]
		# фасад вниз до самого проулка
		F.box(im, a.x, a.y + s.y, s.x, H * N - a.y - s.y, F.tone(tone, -0.42))
		F.box(im, a.x, a.y + s.y, s.x, 5, F.tone(tone, -0.2))
		for w in range(a.x + 18, a.x + s.x - 22, 40):
			F.box(im, w, a.y + s.y + 24, 16, 24, Color("1c1420"))
			F.box(im, w + 2, a.y + s.y + 26, 12, 20, Color("e8a04a") if (w + k) % 3 == 0 else Color("2c2434"))
			F.box(im, w + 7, a.y + s.y + 26, 2, 20, Color("1c1420"))
		for y in range(a.y, a.y + s.y):
			for x in range(a.x, a.x + s.x):
				var n := F.h(x / 3, y / 2, 21 + k) * 0.6 + F.h(x, y, 4) * 0.4
				im.set_pixel(x, y, F.tone(tone, (n - 0.5) * 0.12))
		# бортик
		F.box(im, a.x, a.y, s.x, 6, F.tone(tone, 0.16))
		F.box(im, a.x, a.y + 6, s.x, 3, F.tone(tone, -0.26))
		for x in [a.x, a.x + s.x - 5]:
			F.box(im, x, a.y, 5, s.y, F.tone(tone, 0.12))
		F.box(im, a.x, a.y + s.y - 6, s.x, 6, F.tone(tone, 0.2))
		F.box(im, a.x + 20, a.y + 18, 26, 18, F.tone(tone, -0.3))       # лаз на крышу
		F.box(im, a.x + 22, a.y + 20, 22, 14, Color("241a22"))
		# торцы балок под краем, осыпавшаяся глина
		for x in range(a.x + 8, a.x + s.x - 6, 14):
			F.box(im, x, a.y + s.y + 6, 5, 5, F.tone(F.BEAM, -0.05))
			F.box(im, x, a.y + s.y + 11, 5, 2, F.tone(tone, -0.6))
		for n in 5:
			var bx := a.x + 10 + int(F.h(n, k, 7) * (s.x - 30))
			var by := a.y + s.y + 56 + int(F.h(k, n, 9) * 40)
			for q in 3:
				F.box(im, bx + (q % 2) * 4, by + q * 4, 9, 3, F.tone(tone, -0.3))
		_roof_stuff(im, a, s, k, tone)


# что сушат и держат на крыше: ковёр, урюк на ткани, дрова, глиняные трещины. Через всё можно бежать
func _roof_stuff(im: Image, a: Vector2i, s: Vector2i, k: int, tone: Color) -> void:
	for n in 3:
		var x := a.x + 20 + int(F.h(n, k, 31) * (s.x - 50))
		var y := a.y + 40 + int(F.h(k, n, 33) * (s.y - 60))
		for q in 9:
			im.set_pixel(x + q, y + int(F.h(q, n, k) * 3.0), F.tone(tone, -0.3))
	var p := a + Vector2i(s.x - 58, 16)
	match k % 3:
		0:      # ковёр
			F.box(im, p.x, p.y, 40, 26, Color("5a2226"))
			F.box(im, p.x + 2, p.y + 2, 36, 22, Color("a8383a"))
			F.box(im, p.x + 5, p.y + 5, 30, 16, Color("2f5a72"))
			for q in 4:
				F.box(im, p.x + 8 + q * 7, p.y + 10, 4, 6, Color("e0b458"))
			for q in 10:
				F.box(im, p.x + q * 4, p.y + 26, 2, 2, Color("e8dcc0"))
		1:      # урюк сохнет на ткани
			F.box(im, p.x, p.y, 38, 24, F.tone(Color("d8ccb0"), -0.25))
			F.box(im, p.x, p.y, 37, 23, Color("d8ccb0"))
			for u in 8:
				for v in 5:
					if F.h(u, v, k) > 0.18:
						var c := Color("e08a34").lerp(Color("c8642a"), F.h(v, u, 5))
						F.box(im, p.x + 3 + u * 4, p.y + 3 + v * 4, 3, 3, c)
						im.set_pixel(p.x + 3 + u * 4, p.y + 3 + v * 4, F.tone(c, 0.3))
		2:      # дрова на зиму
			for v in 3:
				for u in 5 - v:
					F.box(im, p.x + u * 8 + v * 4, p.y + 16 - v * 7, 7, 7, Color("4a2e1e"))
					F.box(im, p.x + u * 8 + v * 4 + 1, p.y + 17 - v * 7, 5, 5, Color("a87848"))
					F.box(im, p.x + u * 8 + v * 4 + 3, p.y + 19 - v * 7, 2, 2, Color("6a4428"))


func _tile(im: Image, what: String, p: Dictionary, x: int, y: int) -> void:
	match what:
		"grass": F.meadow(im, x, y)
		"lush": load("res://greenroom.gd").floor_tile(im, x, y)      # комната земледелия
		"vault": _flags(im, load("res://vaults.gd").LOOK[trade], x, y)
		"yard": F.clay(im, Pix.PAL["mahalla"], x, y)
		"marble", "carpet": F.marble(im, Pix.PAL["palace"], x, y)
		"brick": F.bricks(im, Pix.PAL["shahizinda"], x, y, Color("2f7fa3"), 4)
		"tile": F.marble(im, Pix.PAL["shahizinda"], x, y)
		_:
			F.clay(im, Pix.PAL["mahalla"], x, y)
			# в доме трава не растёт
			for v in range(y * F.T, y * F.T + F.T):
				for u in range(x * F.T, x * F.T + F.T):
					var c := im.get_pixel(u, v)
					if c.g > c.r:
						im.set_pixel(u, v, F.tone(Pix.PAL["mahalla"]["floor1"], 0.02))


# каменные плиты тайника: крупные, сбитые, с тёмными швами. Кусок 15 на 9 клеток красится один раз, пол набирается из него:
# в ходах под городом клеток тысячи, по точкам вход занимал бы секунды
const SLAB := Vector2i(15, 9)
static var _slabs := {}
static func _flags(im: Image, p: Dictionary, x: int, y: int) -> void:
	var c: Color = F.tone(p["wall2"], -0.34)
	if not _slabs.has(c):
		_slabs[c] = _slab(c)
	im.blit_rect(_slabs[c], Rect2i(posmod(x, SLAB.x) * F.T, posmod(y, SLAB.y) * F.T, F.T, F.T), Vector2i(x, y) * F.T)


static func _slab(c: Color) -> Image:
	var im := Image.create(SLAB.x * F.T, SLAB.y * F.T, false, Image.FORMAT_RGBA8)
	for gy in SLAB.y * F.T:
		for gx in SLAB.x * F.T:
			var row := gy / 24
			var col := (gx + (row % 2) * 15) / 30
			var edge := gy % 24 == 0 or (gx + (row % 2) * 15) % 30 == 0
			var lit := gy % 24 == 1 or (gx + (row % 2) * 15) % 30 == 1
			var n := F.h(col, row, 41) * 0.16 + F.h(gx / 3, gy / 2, 43) * 0.08 - 0.12
			im.set_pixel(gx, gy, F.tone(c, -0.38 if edge else n + (0.1 if lit else 0.0)))
	return im


# голая глиняная стена с балками наверху
static func _mud(im: Image, p: Dictionary) -> void:
	var w := im.get_width()
	for k in w / 64 + 1:
		F.plaster(im, Rect2i(k * 64, 0, mini(64, w - k * 64), 64) if k * 64 < w else Rect2i(0, 0, 1, 1), p["wall1"], 11 + k)
	F.box(im, 0, 0, w, 7, F.tone(F.BEAM, -0.1))
	F.box(im, 0, 0, w, 1, F.tone(F.WOOD, 0.3))
	for k in w / 20:
		F.ell(im, 8 + k * 20, 10, 4, 4, F.tone(F.WOOD, -0.25))
		F.ell(im, 8 + k * 20, 9.5, 3, 3, F.tone(F.WOOD, 0.1))
	for x in w:
		F.soft(im, x, 7, -0.4)
		F.soft(im, x, 8, -0.2)
	F.box(im, 0, 58, w, 6, F.tone(p["wall2"], -0.25))
	F.box(im, 0, 58, w, 1, F.tone(p["wall1"], 0.15))
