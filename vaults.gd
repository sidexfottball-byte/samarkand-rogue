extends RefCounted
# Тайники мастера: пять подземных ходов с ловушками. Пройти можно только паркуром, слов внутри нет, всё видно глазами.
# Приз на дне — слабость одного из пяти боссов (bosses.gd): с ней его берут хитростью.
#   Пробел у края провала — прыжок. Далёкий край или перекладина — вор повисает, Пробел ещё раз — лезет или прыгает дальше.
#   Ошибся — минус сердце, но не последнее, и снова у начала комнаты.
# Комнаты набраны буквами, 9 строк; комната может уходить и глубже вниз (shaft), остальным под неё подложится стена. '.' пол, '#' стена, 'o' провал, 'S' отсюда начинают снова, '1'–'3' шипы по очереди,
# 'X' пресс, 'b' маятник над полом, 'd' над плитой, 'p' над провалом, 'c' плита сыплется, 'B' перекладина, 'q'…'Q' шар,
# 'L' рычаг, 'G' решётка, 'W' камень, 'P' плита под камень, 'E' свет, 'M' зеркало, 'C' кристалл, '=' канат над провалом, 'r' канат под маятником, 'H' перекладина, на ней качаются (swing.gd), 'h' гнилая, 'J' на цепях, 'O' столб (pole.gd), 'z' канат для ската и 'Z' балка под ним (reel.gd), 'x' чужой знак, 'y' верный, 'R' образец.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Art := preload("res://vault_art.gd")
const Places := preload("res://places.gd")
const Leaps := preload("res://leaps.gd")
const Talk := preload("res://talk.gd")
const Acro := preload("res://acro.gd")
const Under := preload("res://under.gd")
const Deeps := preload("res://deeps.gd")
const MORE := [preload("res://skids.gd"), preload("res://hides.gd"), Under, Deeps]      # приёмы со своими комнатами и буквами: ROOMS и cell()
const ROWS := 9
const DOOR := [4, 5]                # строки прохода между комнатами
const LEAP := 200.0                 # дальше не перепрыгнуть
const GRAB := 252.0                 # до такого края допрыгивает руками
const REACH := 226.0                # до перекладины
const SPIKES := 2.7                 # круг шипов
const PRESS := 3.0
const HOLD := 6.0                   # столько открыта решётка от рычага
const BACK := 4                     # через сколько дней на дне снова лежат монеты
const ROOMS := {
	"spikes": [
		"#################",
		"#################",
		"..111..222..333..",
		"..111..222..333..",
		"S.111..222..333..",
		"..111..222..333..",
		"..111..222..333..",
		"#################",
		"#################"],
	"leaps": [
		"##################",
		"##################",
		"..oo..ooo...oooo..",
		"..oo..ooo...oooo..",
		"S.oo..ooo.S.oooo..",
		"..oo..ooo...oooo..",
		"..oo..ooo...oooo..",
		"##################",
		"##################"],
	"lever": [
		"#################",
		"#################",
		"..oo.....oo...#..",
		"..oo.....oo...#..",
		"S.oo..oo.oo...G..",
		"..oo..oo.oo...G..",
		"L.oo..oo.oo...#..",
		"#################",
		"#################"],
	"blades": [
		"##################",
		"##################",
		"..oooooooooooooo..",
		"..oooooooooooooo..",
		"S....b....b....b..",
		"..................",
		"..oooooooooooooo..",
		"..oooooooooooooo..",
		"##################"],
	"weight": [
		"################",
		"################",
		"........P...#...",
		"...W........#...",
		"S...........G...",
		"......W.....G...",
		"...P........#...",
		"################",
		"################"],
	"crush": [
		"##################",
		"##################",
		"..XX...XX...XX....",
		"..XX...XX...XX....",
		"S.XX...XX...XX....",
		"..XX...XX...XX....",
		"..XX...XX...XX....",
		"##################",
		"##################"],
	"crumb": [
		"################",
		"#####q####q#####",
		"..ooo.oooo.ooo..",
		"..ooo.oooo.ooo..",
		"S.ccc.cccc.ccc..",
		"..ccc.cccc.ccc..",
		"..ooo.oooo.ooo..",
		"#####Q####Q#####",
		"################"],
	"bars": [
		"################",
		"################",
		"..ooooooooooo...",
		"..ooooooooooo...",
		"S.oooBoooBooo...",
		"..ooooooooooo...",
		"..ooooooooooo...",
		"################",
		"################"],
	"signs": [
		"#R###########",
		"#R###########",
		"..xxyyyxxx...",
		"..xxyxyxxx...",
		"S.yyyxyxyy...",
		"..xxxxyyyx...",
		"..xxxxxxxx...",
		"#############",
		"#############"],
	"mirrors": [
		"#################",
		"#################",
		"...........M.C#..",
		"E....M........#..",
		"S.............G..",
		"..............G..",
		".....M.....M..#..",
		"#################",
		"#################"],
	"barblades": [
		"################",
		"################",
		"..ooooooooooo...",
		"..ooooooooooo...",
		"S.oooBopoBooo...",
		"..ooooooooooo...",
		"..ooooooooooo...",
		"################",
		"################"],
	"moons": [
		"#R#############",
		"#R#############",
		"..yyyxxyyyyy...",
		"..yxyxxyxxxy...",
		"S.yxyyyyxyyy...",
		"..xxxxxxxyxx...",
		"..xxxxxxxyyy...",
		"###############",
		"###############"],
	"crushpikes": [
		"####################",
		"####################",
		"..XX..111..XX..222..",
		"..XX..111..XX..222..",
		"S.XX..111..XX..222..",
		"..XX..111..XX..222..",
		"..XX..111..XX..222..",
		"####################",
		"####################"],
	"bladecrumb": [
		"##################",
		"##################",
		"..ooooooo.oooooo..",
		"..ooooooo.oooooo..",
		"S.cccdccc.ccdccc..",
		"..ccccccc.cccccc..",
		"..ooooooo.oooooo..",
		"..ooooooo.oooooo..",
		"##################"],
	"deepmirrors": [
		"##################",
		"##################",
		"...M......M....#..",
		"...............#..",
		"S......M.......G..",
		"...............G..",
		"E..M...M..M..C.#..",
		"##################",
		"##################"],
	"swings": [
		"#################",
		"#################",
		"..ooooooooooo....",
		"..ooooooooooo....",
		"S.oooHoooHooo....",
		"..ooooooooooo....",
		"..ooooooooooo....",
		"#################",
		"#################"],
	"rotbars": [
		"#####################",
		"#####################",
		"..ooooooooooooooo....",
		"..ooooooooooooooo....",
		"S.ooohoooJooohooo....",
		"..ooooooooooooooo....",
		"..ooooooooooooooo....",
		"#####################",
		"#####################"],
	"poles": [
		"#####R#######R##########",
		"#####R#######R##########",
		"..oooooooyyooooooxxooo..",
		"..oooooooyyooooooxxooo..",
		"S.oooOoooooooOoooooooo..",
		"..oooooooxxooooooyyooo..",
		"..oooooooxxooooooyyooo..",
		"########################",
		"########################"],
	"reel": [
		"##############################",
		"##############################",
		"...ooooooooooooooooooooooo....",
		"...ooooooooooooooooooooooo....",
		"S..zzzzzzzZzzzzzZzzzzZzzzz....",
		"...ooooooooooooooooooooooo....",
		"...ooooooooooooooooooooooo....",
		"##############################",
		"##############################"],
	"shaft": [
		"#################",
		"#################",
		"......####.......",
		"......####.......",
		"S.....####.......",
		"..#...####...#...",
		"###ooo####ooo####",
		"###oooo##oooo####",
		"###oooo##oooo####",
		"###ooo####ooo####",
		"##oooo####oooo###",
		"##oooo####oooo###",
		"###ooo####ooo####",
		"###...####...####",
		"###...S...S..####",
		"###...S......####",
		"#################",
		"#################"],
	"great": [
		"###############################################################",
		"###############################################################",
		".....#..oooooooooooooooDD......#####################...........",
		".....#..oooooooooooooooDD......#####################...........",
		"S....g..oooOoooHoookoooDD.S....#####################...........",
		".....g..oooooooooooooooDD.#...########################...#.....",
		".....#..oooooooooooooooDD.#ooo########################ooo#.....",
		"###########################oooo######################oooo######",
		"###########################oooo######################oooo######",
		"###########################ooo########################ooo######",
		"##########################oooo########################oooo#####",
		"##########################oooo########################oooo#####",
		"###########################ooo########################ooo######",
		"###########################...########################...######",
		"###########################.S..ooooooooooooooooooooo.S...######",
		"###########################.S..zzzzzzZzzzzZzzzzZzzzz.S...######",
		"###########################.S..ooooooooooooooooooooo.S...######",
		"###############################################################"],
	"line": [
		"##################",
		"##################",
		"..oooooo..oooooo..",
		"..oooooo..oooooo..",
		"S.======S.======..",
		"..oooooo..oooooo..",
		"..oooooo..oooooo..",
		"##################",
		"##################"],
	"lineblades": [
		"################",
		"################",
		"..ooooooooooo...",
		"..ooooooooooo...",
		"S.==r=====r==...",
		"..ooooooooooo...",
		"..ooooooooooo...",
		"################",
		"################"],
	"end": [
		"###########",
		"###########",
		"##.......##",
		"#.........#",
		"S....T....#",
		"..........#",
		"#.......U.#",
		"###########",
		"###########"],
}
# mir — как стоят зеркала вначале: 'a' это /, 'b' это \ . Верное положение в good
const SETS := {
	"bazaar": {"name": "Подвал менялы", "rooms": ["spikes", "leaps", "slip", "line", "swings", "lever"], "at": Vector2(15.2, 36.6), "item": "book", "what": "Тайный счёт менялы", "tip": "В ней видно, как Абдулла-бай обсчитывал своих нукеров. Покажи её им."},
	"registan": {"name": "Ход под площадью", "rooms": ["blades", "weight", "poles", "skinmix", "lineblades", "crush"], "at": Vector2(9.0, 29.4), "item": "order", "what": "Приказ с печатью эмира", "tip": "Начальник стражи не спорит с печатью. Покажи ему приказ."},
	"slums": {"name": "Нора атамана", "rooms": ["crumb", "line", "bars", "rotbars", "signs"], "at": Vector2(56.0, 36.6), "item": "share", "what": "Утаённая доля", "tip": "Атаман прятал её от своей шайки. Покажи её разбойникам."},
	"observatory": {"name": "Подземный круг", "rooms": ["mirrors", "barblades", "skins", "shaft", "moons"], "at": Vector2(23.0, 34.0), "item": "lens", "what": "Кривая линза", "tip": "Поставь её в прибор звездочёта, и луч ударит по нему самому."},
	"palace": {"name": "Ход под троном", "rooms": ["crushpikes", "bladecrumb", "slipmix", "reel", "deepmirrors", "lineblades"], "at": Vector2(10.0, 15.4), "item": "hook", "what": "Крюк от люстры", "tip": "Им отпирают лебёдку над троном. Дождись, пока Зулмат-бек встанет под люстрой."},
	"caravan": {"name": "Большой лаз", "rooms": ["great"], "at": Vector2(30.0, 34.0), "item": "cup", "what": "Кубок канатоходца", "tip": "Его поднимали только те, кто прошёл здесь всё подряд. Теперь и ты.", "pay": 200},
}
const LOOK := {
	"bazaar": {"void": Color("0a0708"), "wall1": Color("a8764c"), "wall2": Color("966841"), "mortar": Color("5e3e28"), "cornice": Color("8a5a3a"), "band1": Color("7a4a30"), "band2": Color("c89a5a"), "trim": Color("9a6a40"), "niche": false},
	"registan": {"void": Color("07090d"), "wall1": Color("8d8470"), "wall2": Color("7f7663"), "mortar": Color("4e483c"), "cornice": Color("9a917c"), "band1": Color("2a5a86"), "band2": Color("b8ae92"), "trim": Color("7a7260"), "niche": false},
	"slums": {"void": Color("090707"), "wall1": Color("7d5d44"), "wall2": Color("6d503b"), "mortar": Color("402c20"), "cornice": Color("6e4c36"), "band1": Color("5a3a2a"), "band2": Color("a88058"), "trim": Color("7a5638"), "niche": false},
	"observatory": {"void": Color("05080e"), "wall1": Color("7c8798"), "wall2": Color("6d7888"), "mortar": Color("424c5a"), "cornice": Color("93a0b2"), "band1": Color("24507c"), "band2": Color("a8b8cc"), "trim": Color("6a7a90"), "niche": false},
	"caravan": {"void": Color("070a09"), "wall1": Color("b08a5c"), "wall2": Color("9e7a4f"), "mortar": Color("5c452c"), "cornice": Color("2f7f78"), "band1": Color("23605e"), "band2": Color("e0c088"), "trim": Color("a87a48"), "niche": false},
	"village": {"void": Color("04090a"), "wall1": Color("7f9484"), "wall2": Color("6c8274"), "mortar": Color("3a4e48"), "cornice": Color("5a7a5c"), "band1": Color("245a56"), "band2": Color("a8c8a0"), "trim": Color("5e7e6a"), "niche": false},
	"rich": {"void": Color("0a0a10"), "wall1": Color("d8cbb0"), "wall2": Color("c6b796"), "mortar": Color("8c7c60"), "cornice": Color("e8d8a8"), "band1": Color("6a2a4a"), "band2": Color("e0b860"), "trim": Color("c09a50"), "niche": false},
	"koksaray": {"void": Color("090506"), "wall1": Color("5e5a62"), "wall2": Color("504c55"), "mortar": Color("26222a"), "cornice": Color("6e3a30"), "band1": Color("7a2418"), "band2": Color("e08a40"), "trim": Color("7a4030"), "niche": false},
	"palace": {"void": Color("0b0508"), "wall1": Color("8c4a42"), "wall2": Color("7a3e38"), "mortar": Color("4a2222"), "cornice": Color("a8584a"), "band1": Color("5a2028"), "band2": Color("d8a850"), "trim": Color("b88038"), "niche": false},
}

static var got := {}               # что вынес со дна: ключ места -> true
static var last := {}              # день, когда там забирал монеты
static var run := {}               # идёт ли вор по ходу сейчас


static func restore(d) -> void:
	got = {}
	last = {}
	run = {}
	Acro.restore(d.get("acro") if d is Dictionary else null)
	Under.fresh()
	if d is Dictionary:
		for k: Variant in d.get("got", []):
			if SETS.has(str(k)):
				got[str(k)] = true
		for k in d.get("last", {}):
			if SETS.has(str(k)):
				last[str(k)] = int(d["last"][k])
		Under.restore(d.get("under"), got)


static func data() -> Dictionary:
	return {"got": got.keys(), "last": last, "acro": Acro.skill, "under": Under.data()}


# ---------- карта ----------

static func room(name: String) -> Array:
	if ROOMS.has(name):
		return ROOMS[name]
	for m in MORE:
		if m.ROOMS.has(name):
			return m.ROOMS[name]
	return []


# вся полоса одной картинкой из букв: комнаты через стену с проходом
static func rows(key: String) -> Array:
	var out := []
	var list := chain(key)
	for y in list.map(func(r): return room(r).size()).max():
		out.append("")
	for k in list.size():
		var part: Array = room(list[k])
		for y in out.size():
			if k > 0:
				out[y] += "." if y in DOOR else "#"
			out[y] += String(part[y]) if y < part.size() else "#".repeat(String(part[0]).length())
	if Under.has(key):
		var st := starts(key)
		return Under.rails(key, out, st[Under.base(key).size()], st[-1])
	return out


# комнаты лаза по порядку. За призом может быть дорога дальше (under.gd)
static func chain(key: String) -> Array:
	return Under.chain(key, Under.base(key)) if Under.has(key) else SETS[key]["rooms"] + ["end"]


# с какой клетки начинается комната
static func starts(key: String) -> Array:
	var out := []
	var x := 0
	for r in chain(key):
		out.append(x)
		x += String(room(r)[0]).length() + 1
	return out


# прямоугольники пола для level.gd
static func boxes(key: String) -> Array:
	var map := rows(key)
	var w := String(map[0]).length()
	var used := {}
	var out := []
	for y in map.size():
		for x in w:
			if map[y][x] in ["#", "R"] or used.has(Vector2i(x, y)):
				continue
			var ww := 1
			while x + ww < w and not map[y][x + ww] in ["#", "R"] and not used.has(Vector2i(x + ww, y)):
				ww += 1
			var hh := 1
			while y + hh < map.size() and range(ww).all(func(i): return not map[y + hh][x + i] in ["#", "R"] and not used.has(Vector2i(x + i, y + hh))):
				hh += 1
			for j in hh:
				for i in ww:
					used[Vector2i(x + i, y + j)] = true
			out.append([x, y, ww, hh])
	return out


static func org(g) -> Vector2i:
	return g.houses.plan.vault_at


static func at(g, x: float, y: float) -> Vector2:
	return (Vector2(org(g)) + Vector2(x, y)) * TS


static func on(g) -> bool:
	return not run.is_empty() and g.houses.on


# ---------- вход из города ----------

static func fill(g, id: String) -> void:
	if not SETS.has(id):
		return
	var s: Dictionary = SETS[id]
	var spot := preload("res://fest.gd")._free(g, s["at"].x, s["at"].y, 26.0)
	if spot.x < 0.0:
		return
	var p := Places._use(g, "vault_hatch", spot.x, spot.y, [], "Старый лаз: %s" % s["name"], func(gm, q): go(gm, id, q["pos"] + Vector2(0, 26)))
	p["draw"] = func(c, q): Art.spr(c, "hatch", q["pos"] + Vector2(0, 14))
	p["glow"] = func(): return [p["pos"], 90.0, 0.5 + 0.08 * sin(g.time * 5.0), Color(1.0, 0.72, 0.4)]


static func go(g, key: String, back: Vector2, stop := "") -> void:
	if Under.has(key):
		Under.lay(g, key)
	g.houses.enter(g, {"id": "vault_" + key, "cell": key, "seed": 3, "kind": "vault", "trade": key, "at": back, "site": [], "painted": false, "base": back, "stop": stop if stop != "" else key})
	if Under.on(g):
		Under.enter(g, stop)


static func enter(g) -> void:
	var key: String = g.houses.home["trade"]
	var map := rows(key)
	g.houses.run["parkour"] = g.parkour
	g.parkour = g.Parkour.new()
	g.parkour.home = g.lvl
	g.parkour.live = true
	run = {"key": key, "map": map, "starts": starts(key), "t": 0.0, "room": -1, "pits": {}, "spikes": [], "blades": [], "press": [], "crumbs": {}, "signs": {}, "bars": [], "balls": [],
		"levers": [], "gates": {}, "blocks": [], "plates": [], "mirrors": [], "lights": [], "gems": [], "beam": [], "open": {}, "stand": Vector2.ZERO, "push": 0.0, "hush": 0.0}
	Acro.clear()
	MORE[1].clear(MORE[1].DEEP)
	for y in map.size():
		for x in String(map[y]).length():
			_cell(g, map[y][x], x, y)
	_presses()
	_ready_press(g)
	g.lamps.append_array(lamps_of(key, org(g)))
	if Under.has(key):
		Under.build(g)
	_beam(g)
	_room(g, 0)
	if not Under.has(key):
		g._say(SETS[key]["name"] + ".", 3.0)


# лампы: по две на комнату, в провалах темно
static func lamps_of(key: String, from: Vector2i) -> Array:
	var out := []
	var st := starts(key)
	var list := chain(key)
	for k in st.size():
		var wide: int = String(room(list[k])[0]).length()
		for u in [0.28, 0.76]:
			out.append(Vector4((from.x + st[k] + wide * u) * TS, (from.y + 2.0) * TS, 430.0, 1.0))
	if Under.has(key):
		out.append_array(Under.lamps_of(key, from))
	return out


static func leave(g) -> void:
	if g.houses.run.has("parkour"):
		g.parkour = g.houses.run["parkour"]
	if g.hero.ride != null and g.hero.ride.get("how", "") in ["hang", "line", "acro", "skin", "shelf"]:
		g.hero.ride = null
	Acro.clear()
	MORE[1].clear(MORE[1].DEEP)
	run = {}


static func _cell(g, ch: String, x: int, y: int) -> void:
	var c := Vector2i(x, y)
	var mid := at(g, x + 0.5, y + 0.5)
	var u := Vector2(org(g)) + Vector2(x + 0.5, y + 0.5)
	for m in MORE:
		if m.cell(g, ch, c, u):
			return
	match ch:
		"o": _pit(g, c, true)
		"=", "r":
			_pit(g, c, true)
			if ch == "r":
				_blade(g, c, mid, u)
				run["blades"][-1]["rope"] = true
			if not run["map"][y][x - 1] in ["=", "r"]:
				var far := x
				while run["map"][y][far] in ["=", "r"]:
					far += 1
				g.Lines.add(g, at(g, x, y + 0.5), at(g, far, y + 0.5))
		"H", "h", "J":
			_pit(g, c, true)
			var top := y
			while run["map"][top - 1][x] != "#":
				top -= 1
			Acro.Swing.add(g, mid, ch, at(g, 0, top).y)
		"z", "Z":
			_pit(g, c, true)
			if not run["map"][y][x - 1] in ["z", "Z"]:
				var far := x
				var beams := []
				while run["map"][y][far] in ["z", "Z"]:
					if run["map"][y][far] == "Z":
						beams.append(at(g, far + 0.5, 0).x)
					far += 1
				Acro.Reel.add(g, at(g, x, y + 0.5), at(g, far, y + 0.5), beams)
		"O":
			_pit(g, c, true)
			Acro.Pole.add(g, mid)
		"B":
			_pit(g, c, true)
			run["bars"].append(mid)
			var p: Dictionary = g._prop("vault_bar", u.x, u.y + 0.3, [], false, "deco")
			p["draw"] = func(cv, q):
				Art.spr(cv, "bar", q["pos"] + Vector2(roundf(sin(g.time * 1.6 + q["pos"].x) * 2.0), -58))
				for side in [-24.0, 26.0]:
					Art.eye(cv, q["pos"] + Vector2(side, -170))
		"p":
			_pit(g, c, true)
			_blade(g, c, mid, u)
		"d":
			run["crumbs"][c] = -1.0
			_blade(g, c, mid, u)
		"b": _blade(g, c, mid, u)
		"c": run["crumbs"][c] = -1.0
		"x": run["signs"][c] = {"good": false, "t": -1.0, "look": ["leaf", "fish"][(x * 3 + y) % 2] if (x + y * 2) % 3 else _odd()}
		"y": run["signs"][c] = {"good": true, "t": -1.0, "look": _right()}
		"1", "2", "3": run["spikes"].append({"c": c, "at": mid, "n": int(ch) - 1})
		"q":
			var low := y
			while run["map"][low][x] != "Q":
				low += 1
			run["balls"].append({"a": mid, "b": at(g, x + 0.5, low + 0.5), "every": 3.2 if run["balls"].size() % 2 == 0 else 2.7, "shift": run["balls"].size() * 1.1, "was": mid, "roll": 0.0})
			var p: Dictionary = g._prop("vault_ball", u.x, u.y, [], false, "deco")
			run["balls"][-1]["prop"] = p
			p["draw"] = func(cv, q):
				Pix.shadow(cv, q["pos"] + Vector2(0, -2), 30.0, 0.5)
				Pix.spr(cv, "ball", q["pos"] + Vector2(0, 10), 3, posmod(int(q.get("roll", 0.0) / 14.0), 4))
		"L":
			var k: int = _room_of(x)
			var p := Places._use(g, "vault_lever", u.x, u.y, [[Vector2(0, -4), 12.0]], "Потянуть рычаг", func(gm, q): _pull(gm, k, q))
			run["levers"].append({"room": k, "t": 0.0, "prop": p})
			p["draw"] = func(cv, q): Art.spr(cv, "lever:on" if run.get("open", {}).get(k, 0.0) > 0.0 else "lever:off", q["pos"] + Vector2(0, 12))
		"G":
			var k: int = _room_of(x)
			var p: Dictionary = g._prop("vault_gate", u.x, u.y, [[Vector2(-8, 0), 21.0], [Vector2(8, 0), 21.0]], false, "deco")
			p["up"] = 0.0
			if not run["gates"].has(k):
				run["gates"][k] = []
			run["gates"][k].append(p)
			p["draw"] = func(cv, q): _draw_gate(cv, q)
		"W":
			var p: Dictionary = g._prop("vault_block", u.x, u.y, [[Vector2.ZERO, 21.0]], false, "deco")
			run["blocks"].append({"c": c, "home": c, "at": mid, "prop": p, "room": _room_of(x)})
			p["draw"] = func(cv, q):
				Pix.shadow(cv, q["pos"] + Vector2(0, 16), 28.0, 0.4)
				Art.spr(cv, "block", q["pos"] + Vector2(0, 26))
		"P": run["plates"].append({"c": c, "at": mid, "room": _room_of(x), "down": false})
		"E":
			run["lights"].append({"c": c, "dir": Vector2i.RIGHT, "room": _room_of(x)})
			var p: Dictionary = g._prop("vault_light", u.x, u.y, [[Vector2.ZERO, 18.0]], false, "deco")
			p["draw"] = func(cv, q): Art.spr(cv, "emitter", q["pos"] + Vector2(0, 24))
			p["glow"] = func(): return [mid, 170.0, 0.9, Color(1.0, 0.92, 0.66)]
		"M":
			var m := {"c": c, "how": "b" if run["mirrors"].size() % 2 == 0 else "a", "room": _room_of(x), "spin": 0.0}
			if _solved_at(c):
				m["how"] = "a" if _good(c) == "b" else "b"
			run["mirrors"].append(m)
			var p := Places._use(g, "vault_mirror", u.x, u.y, [[Vector2(0, 4), 15.0]], "Повернуть зеркало", func(gm, _q): _turn(gm, m))
			p["draw"] = func(cv, q):
				Pix.shadow(cv, q["pos"] + Vector2(0, 14), 18.0, 0.4)
				Art.spr(cv, "mirror:" + m["how"], q["pos"] + Vector2(0, 24))
		"C":
			run["gems"].append({"c": c, "room": _room_of(x), "on": false})
			var gem: Dictionary = run["gems"][-1]
			var p: Dictionary = g._prop("vault_gem", u.x, u.y, [[Vector2(0, 4), 14.0]], false, "deco")
			p["draw"] = func(cv, q): Art.spr(cv, "crystal:on" if gem["on"] else "crystal:off", q["pos"] + Vector2(0, 24))
			p["glow"] = func(): return [mid, 200.0, 0.9, Color(1.0, 0.9, 0.55)] if gem["on"] else []
		"T": _stand(g, u)
		"U": Places._use(g, "rope", u.x, u.y, [], "Подняться наверх", func(gm, _p): gm.houses.leave(gm))


static func _odd() -> String:
	return "moon" if _right() == "sun" else "sun"


static func _right() -> String:
	return "moon" if run["key"] == "observatory" else "sun"


static func _pit(g, c: Vector2i, yes: bool) -> void:
	var t := org(g) + c
	if yes:
		g.parkour.tiles[t] = true
		run["pits"][c] = true
	else:
		g.parkour.tiles.erase(t)
		run["pits"].erase(c)


static func _room_of(x: int) -> int:
	var k := 0
	for s in run["starts"]:
		if x >= s:
			k += 1
	return maxi(0, k - 1)


# ---------- приз ----------

static func _stand(g, u: Vector2) -> void:
	var key: String = run["key"]
	var s: Dictionary = SETS[key]
	var p := Places._use(g, "vault_stand", u.x, u.y, [[Vector2(0, 2), 20.0]], "", func(gm, q): _prize(gm, q))
	p["draw"] = func(cv, q):
		Pix.shadow(cv, q["pos"] + Vector2(0, 14), 32.0, 0.4)
		Art.spr(cv, "stand", q["pos"] + Vector2(0, 22))
		if not got.has(key):
			Art.spr(cv, s["item"], q["pos"] + Vector2(0, -18 + roundf(sin(g.time * 2.4) * 3.0)))
		elif q["kind"] == "use":
			Pix.spr(cv, "coinpile", q["pos"] + Vector2(0, -14), 3)
	p["glow"] = func(): return [p["pos"] + Vector2(0, -30), 230.0, 0.95, Color(1.0, 0.86, 0.5)] if p["kind"] == "use" else []
	p["label"] = "Взять: " + s["what"] if not got.has(key) else "Взять монеты"
	if got.has(key) and (Under.has(key) or g.day_n - int(last.get(key, -99)) < BACK):
		p["kind"] = "deco"


static func _prize(g, p: Dictionary) -> void:
	var key: String = run["key"]
	var s: Dictionary = SETS[key]
	var first := not got.has(key)
	got[key] = true
	last[key] = g.day_n
	p["kind"] = "deco"
	var pay: int = s.get("pay", 40) if first else 25
	g.hero.coins += pay
	g._fx_coins(g.hero.pos)
	g._sfx("good" if first else "coins", null, 0.0)
	g._float(s["what"] if first else "+%d" % pay, g.hero.pos + Vector2(-60, -110), Color("ffe08a"))
	if first:
		g._say("%s. %s" % [s["what"], s["tip"]], 8.0)
	g._save()


# ---------- прыжки ----------

static func _hole(g, p: Vector2) -> bool:
	return g.parkour.at(p)


static func _solid(g, p: Vector2) -> bool:
	return g._blocked(p, 12.0) or g._prop_pen(p, 12.0) > 0.0


# Пробел: у края провала прыжок, на перекладине или на краю — дальше. true — вышло
static func gap(g, dir: Vector2) -> bool:
	if not on(g):
		return false
	var h = g.hero
	var hung: bool = h.ride != null
	if not hung and Acro.Swing.jump(g, dir):      # впереди балка: прыгает к ней, а не в яму
		return true
	var hole := 0.0 if hung else -1.0
	# до перекладины, если летит в её сторону и пол не ближе
	var bar := Vector2.INF
	for b: Vector2 in run["bars"]:
		var v: Vector2 = b - h.pos
		if v.length() > 40.0 and v.length() < REACH and v.normalized().dot(dir) > 0.9:
			if bar == Vector2.INF or v.length() < h.pos.distance_to(bar):
				bar = b
	for k in range(2, 30):
		var d := k * 9.0
		var p: Vector2 = h.pos + dir * d
		if g._blocked(p, 12.0):
			break
		if _hole(g, p):
			if hole < 0.0:
				hole = d
			continue
		if hole < 0.0:
			continue
		if hole > 64.0:
			return false              # до края ещё идти
		if d < LEAP and not _solid(g, p + dir * 24.0) and not _hole(g, p + dir * 24.0):
			_fly(g, dir, p + dir * 24.0, {})
			return true
		if d < LEAP and not _solid(g, p + dir * 6.0):
			_fly(g, dir, p + dir * 6.0, {})
			return true
		if bar == Vector2.INF and d < GRAB and not _solid(g, p + dir * 20.0):
			_fly(g, dir, p - dir * 12.0, {"lip": p + dir * 20.0, "dir": dir})
			return true
		break
	if bar != Vector2.INF and hole >= 0.0 and hole <= 64.0:
		_fly(g, dir, bar, {"bar": bar, "dir": dir})
		return true
	if hole >= 0.0 and hole <= 64.0:
		# не достать: прыгнул и сорвался
		var to: Vector2 = h.pos + dir * 150.0
		if not g._blocked(to, 12.0) and _hole(g, to):
			_fly(g, dir, to, {})
			return true
	return false


static func _fly(g, dir: Vector2, to: Vector2, grab: Dictionary) -> void:
	var h = g.hero
	var breath: float = h.breath
	h.ride = null
	Leaps._go(g, "somersault", dir, to, 78.0)
	h.breath = breath                 # прыжок через провал дыхания не тратит
	h.roll_cd = 0.05
	h.inv_t = minf(h.inv_t, 0.12)      # в полёте маятник достанет
	if not grab.is_empty():
		h.leap["grab"] = grab
		h.leap["down"] = true          # не приземляется: пыли и стука нет


# долетел до края или перекладины: повис. Зовёт игра сразу после шага вора
static func catch(g) -> bool:
	if not on(g):
		return false
	var h = g.hero
	if h.ride != null:
		return true
	if h.roll_t > 0.0 and h.leap.has("grab") and Leaps.u(h) > 0.78:
		var w: Dictionary = h.leap["grab"]
		if w.has("acro"):
			return Acro.caught(g, w)
		h.roll_t = 0.0
		h.leap = {}
		h.pos = w.get("bar", h.pos)
		h.face = (w["dir"] as Vector2).angle()
		h.ride = {"how": "hang", "t": 0.0, "bar": w.has("bar"), "to": w.get("lip", Vector2.ZERO), "dir": w["dir"]}
		g._sfx("rope" if w.has("bar") else "body", null, -4.0)
		return true
	return h.roll_t > 0.0 and h.dodge == "somersault" and Leaps.u(h) < 0.78      # летит: яма под ним не в счёт


# висит: Пробел или клавиша в сторону края — вперёд. Зовёт tricks.ride
static func hang(g, dt: float) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	r["t"] += dt
	h.moving = false
	h.sneaking = false
	h.inv_t = 0.0
	var move: Vector2 = g.inp["move"]
	if r["bar"]:
		if g.inp["roll"] and r["t"] > 0.1:
			var dir: Vector2 = move.normalized() if move.length() > 0.1 else r["dir"]
			g.inp["roll"] = false
			gap(g, dir)
		elif move.length() > 0.1:
			h.face = move.angle()
		return
	if r["t"] > 0.12 and (g.inp["roll"] or move.length() > 0.1 and move.normalized().dot(r["dir"]) > 0.5):
		g.inp["roll"] = false
		h.ride = null
		h.pos = r["to"]
		h.inv_t = 0.15
		g._sfx("step_stone", null, 0.0)
		g.juice.dust(h.pos, 6, Vector2.ZERO, 1.0, g._dust_col(h.pos))
	elif r["t"] > 2.6 and not Under.gift("bazaar"):                # пальцы не держат
		h.ride = null
		h.pos -= r["dir"] * 16.0


static func draw_hang(g) -> void:
	var h = g.hero
	var r: Dictionary = h.ride
	var c: CanvasItem = g.world
	if r["bar"]:
		var sway := sin(r["t"] * 3.4) * 8.0 * maxf(0.25, 1.0 - r["t"] * 0.4)
		Pix.shadow(c, h.pos + Vector2(0, 4), 12.0, 0.3)
		g._spr_rig(g._hero_style(), h.face, "climb", int(r["t"] * 1.5) % 2, h.pos + Vector2(roundf(sway), 32))
		return
	# на краю: видно голову и руки, остальное ниже пола
	var shake := roundf(sin(r["t"] * 40.0) * 2.0) if r["t"] > 1.6 and not Under.gift("bazaar") else 0.0
	g._spr_rig(g._hero_style(), h.face, "climb", int(r["t"] * 3.0) % 2, h.pos + Vector2(shake, 34.0))


# ---------- ошибка ----------

static func fail(g, from: Vector2) -> void:
	var h = g.hero
	if h.dead or h.faint_t > 0.0 or h.inv_t > 0.0 or g.god:
		return
	h.ride = null
	h.roll_t = 0.0
	h.leap = {}
	h.kb = Vector2.ZERO
	h.grip = false
	g._leave_everything()
	g.fx.hurt(g, from)
	g.parkour.out(g)


static func _room(g, k: int) -> void:
	run["room"] = k
	var x0: int = run["starts"][k]
	for y: int in run["map"].size():
		if run["map"][y][x0] == "S":
			g.parkour.safe = at(g, x0 + 0.6, y + 0.5)


# ---------- каждый кадр ----------

static func spike_state(n: int, t: float) -> int:
	var u := fposmod(t - n * SPIKES / 3.0, SPIKES)
	return 3 if u < 0.8 else (2 if u < 0.9 else (1 if u > SPIKES - 0.45 else 0))


const HANG := 3.6        # лезвие над канатом: столько от взмаха до взмаха
const SWEEP := 0.6       # столько летит
const WARN := 0.8        # столько дрожит перед взмахом
const EDGE := 100.0      # ближе к лезвию на канате не ждут: здесь повязаны красные ленты

# сейчас сорвётся или уже летит
static func warns(b: Dictionary, t: float) -> bool:
	return fposmod(t + b["shift"], HANG) > HANG - SWEEP - WARN


# где лезвие: -1..1 вдоль размаха
static func swing(b: Dictionary, t: float) -> float:
	if b.get("rope", false):      # над канатом: висит сбоку, дрожит, пролетает и снова висит. Прошло — иди шагом
		var v := fposmod(t + b["shift"], HANG * 2.0)
		var w := fposmod(v, HANG)
		var side := 1.0 if v < HANG else -1.0
		if w < HANG - SWEEP:
			return side * (1.0 - (0.07 * absf(sin(w * 34.0)) if warns(b, t) else 0.0))
		return side * (1.0 - 2.0 * smoothstep(HANG - SWEEP, HANG, w))
	return sin((t + b["shift"]) * TAU / b["every"])


# 0 — поднят, 1 — на полу
static func press_down(q: Dictionary, t: float) -> float:
	var u := fposmod(t + q["shift"], PRESS)
	if u < 0.45:
		return 0.06 * absf(sin(u * 40.0))     # дрожит, сейчас упадёт
	if u < 0.62:
		return smoothstep(0.45, 0.62, u)
	if u < 1.05:
		return 1.0
	return 1.0 - smoothstep(1.05, 1.75, u)


static func ball_at(b: Dictionary, t: float) -> Vector2:
	return (b["a"] as Vector2).lerp(b["b"], 0.5 - 0.5 * cos((t + b["shift"]) * TAU / b["every"]))


# что в это мгновение бьёт стоящего здесь; INF — ничего
static func danger(p: Vector2, t: float, low := true) -> Vector2:
	for s in run["spikes"]:
		if low and absf(p.x - s["at"].x) < 24.0 and absf(p.y - s["at"].y) < 24.0 and spike_state(s["n"], t) >= 2:
			return s["at"]
	for b in run["blades"]:      # внизу размаха лезвие у самого пола
		var u := swing(b, t)
		if absf(u) < 0.62 and absf(p.x - b["at"].x - u * b["wide"]) < 40.0 and absf(p.y - b["at"].y) < 58.0:
			return blade_at(b, t)
	for q in run["press"]:
		var d := press_down(q, t)
		if d > 0.3 and absf(p.x - q["x"]) < q["wide"] * 0.5 + 8.0 and p.y - 8.0 < lerpf(q["top"], q["low"], d):
			return Vector2(q["x"], q["top"])
	for b in run["balls"]:
		if low and p.distance_to(ball_at(b, t)) < 38.0:
			return ball_at(b, t)
	return Deeps.danger(run.get("deep", {}), p, t, low)


static func update(g, dt: float) -> void:
	if not on(g):
		return
	var h = g.hero
	run["t"] += dt * (0.8 if Under.gift("observatory") else 1.0)      # песочные часы
	run["hush"] = maxf(0.0, run["hush"] - dt)
	var t: float = run["t"]
	var cell := Vector2i(((h.pos - at(g, 0, 0)) / TS).floor())
	var k := _room_of(cell.x)
	if k != run["room"] and k < run["starts"].size() and cell.x >= run["starts"][k]:
		_room(g, k)
	elif cell.x >= 0 and cell.y >= 0 and cell.y < run["map"].size() and cell.x < String(run["map"][0]).length() and cell.x > run["starts"][k] and run["map"][cell.y][cell.x] != "#":
		# вторая метка посреди комнаты
		if cell.y >= ROWS:
			if run["map"][cell.y][cell.x] == "S":
				g.parkour.safe = at(g, cell.x + 0.5, cell.y + 0.5)
		for x in range(run["starts"][k] + 1, cell.x + 1) if cell.y < ROWS else []:
			if run["map"][4][x] == "S":
				g.parkour.safe = at(g, x + 0.5, 4.5)
	var low: bool = h.ride == null and Leaps.lift(h) < 24.0
	var near := func(p: Vector2) -> bool: return absf(p.x - h.pos.x) < 720.0
	var hit := danger(h.pos, t, low)
	if hit != Vector2.INF:
		fail(g, hit)
	# шипы
	for n in 3:
		if spike_state(n, t) >= 2 and spike_state(n, t - dt) < 2 and run["spikes"].any(func(s): return s["n"] == n and near.call(s["at"])):
			g._sfx("sw_blade", null, -13.0, 0.1)
	# маятники: внизу размаха лезвие у самого пола
	for b in run["blades"]:
		var u := swing(b, t)
		if signf(u) != signf(swing(b, t - dt)) and near.call(b["at"]):
			g._sfx("sw_heavy", b["at"], -6.0, 0.1)
	# прессы
	for q in run["press"]:
		var d := press_down(q, t)
		if d > 0.95 and press_down(q, t - dt) <= 0.95 and near.call(Vector2(q["x"], h.pos.y)):
			g._sfx("slam", Vector2(q["x"], q["low"]), -4.0, 0.1)
			g.shake = maxf(g.shake, 0.12)
	# шары
	for b in run["balls"]:
		var p := ball_at(b, t)
		b["prop"]["roll"] = b["prop"].get("roll", 0.0) + p.y - b["was"].y
		b["was"] = p
		b["prop"]["pos"] = p
	Acro.Swing.update(g, dt)
	MORE[0].tick(g, dt)
	_crumble(g, cell, low, dt)
	Deeps.tick(g, dt)
	Under.tick(g, dt)
	if not on(g):
		return
	_gates(g, dt)
	_shove(g, cell, dt)


static func _blade(g, _c: Vector2i, mid: Vector2, u: Vector2) -> void:
	var n: int = run["blades"].size()
	var b := {"at": mid + Vector2(0, TS * 0.5), "every": [2.6, 3.0, 2.3][n % 3], "shift": n * 0.9, "wide": 1.6 * TS}
	run["blades"].append(b)
	var p: Dictionary = g._prop("vault_blade", u.x, u.y + 1.2, [], false, "deco")
	p["draw"] = func(cv, _q): _draw_blade(g, cv, b)


static func blade_at(b: Dictionary, t: float) -> Vector2:
	var u := swing(b, t)
	return b["at"] + Vector2(u * b["wide"], -70.0 * u * u)


# соседние клетки X — один пресс на всю высоту прохода
static func _presses() -> void:
	var seen := {}
	for y: int in run["map"].size():
		for x in String(run["map"][y]).length():
			if run["map"][y][x] != "X" or seen.has(x):
				continue
			var w := 1
			while run["map"][y][x + w] == "X":
				w += 1
			for i in w:
				seen[x + i] = true
			var low := y
			while run["map"][low + 1][x] == "X":
				low += 1
			run["press"].append({"x0": x, "w": w, "y0": y, "y1": low, "shift": run["press"].size() * PRESS * 0.36})


static func _ready_press(g) -> void:
	for q in run["press"]:
		if q.has("x"):
			continue
		q["x"] = at(g, q["x0"] + q["w"] * 0.5, 0).x
		q["wide"] = q["w"] * TS
		q["top"] = at(g, 0, q["y0"]).y
		q["low"] = at(g, 0, q["y1"] + 1).y
		var u: Vector2 = Vector2(org(g)) + Vector2(q["x0"] + q["w"] * 0.5, q["y1"] + 1.0)
		var p: Dictionary = g._prop("vault_press", u.x, u.y, [], false, "deco")
		p["draw"] = func(cv, _q): _draw_press(cv, q)


# плиты под ногой: треснула, ушла вниз, через время встаёт на место
static func _crumble(g, cell: Vector2i, low: bool, dt: float) -> void:
	var list: Dictionary = run["crumbs"]
	for c in list:
		if list[c] < 0.0:
			if c == cell and low:
				list[c] = 0.0
				g._sfx("plank", null, -8.0, 0.15)
			continue
		var was: float = list[c]
		list[c] += dt
		if was < 0.62 and list[c] >= 0.62:
			_pit(g, c, true)
			g._sfx("brick", null, -8.0, 0.15)
			g.juice.dust(at(g, c.x + 0.5, c.y + 0.5), 3, Vector2.ZERO, 0.8)
		elif list[c] > 4.0:
			_pit(g, c, false)
			list[c] = -1.0
	for c in run["signs"]:
		var s: Dictionary = run["signs"][c]
		if s["good"]:
			continue
		if s["t"] < 0.0:
			if c == cell and low and g.hero.pos.distance_to(at(g, c.x + 0.5, c.y + 0.5)) < 26.0:
				s["t"] = 0.0
				g._sfx("plank", null, -4.0, 0.15)
			continue
		var was: float = s["t"]
		s["t"] += dt
		if was < 0.24 and s["t"] >= 0.24:
			_pit(g, c, true)
			g._sfx("brick", null, -4.0, 0.15)
		elif s["t"] > 3.0:
			_pit(g, c, false)
			s["t"] = -1.0


# ---------- рычаг, решётка, камни, свет ----------

static func _pull(g, k: int, _p: Dictionary) -> void:
	run["open"][k] = HOLD
	g._sfx("lever", null, 0.0)
	g._sfx("bars", null, -4.0)


static func _gates(g, dt: float) -> void:
	for k in run["gates"]:
		var free := false
		if run["open"].get(k, 0.0) > 0.0:
			var was: float = run["open"][k]
			run["open"][k] = was - dt
			free = true
			if int(was * 2.0) != int(run["open"][k] * 2.0):
				g._sfx("click", null, -8.0 if was > 2.0 else -2.0)
		var plates: Array = run["plates"].filter(func(p): return p["room"] == k)
		if not plates.is_empty():
			for p in plates:
				var down: bool = run["blocks"].any(func(b): return b["c"] == p["c"]) or Vector2i(((g.hero.pos - at(g, 0, 0)) / TS).floor()) == p["c"]
				if down != p["down"]:
					p["down"] = down
					g._sfx("slab", p["at"], 0.0)
			free = plates.all(func(p): return p["down"])
		var gems: Array = run["gems"].filter(func(q): return q["room"] == k)
		if not gems.is_empty():
			free = gems.all(func(q): return q["on"])
		for p in run["gates"][k]:
			var was: float = p["up"]
			# на того, кто стоит в проёме, решётка не падает
			if not free and p["cols"].is_empty() and absf(g.hero.pos.x - p["pos"].x) < 40.0 and absf(g.hero.pos.y - p["pos"].y) < 60.0:
				continue
			p["up"] = move_toward(was, 1.0 if free else 0.0, dt * (3.0 if free else 1.5))
			p["cols"] = [] if p["up"] > 0.6 else [[Vector2(-8, 0), 21.0], [Vector2(8, 0), 21.0]]
			if free and was == 0.0 or not free and was > 0.0 and p["up"] == 0.0:
				g._sfx("bars", p["pos"], -2.0)


# толкает камень плечом: упёрся и держит клавишу
static func _shove(g, _cell: Vector2i, dt: float) -> void:
	var h = g.hero
	var move: Vector2 = g.inp["move"]
	for b in run["blocks"]:
		var goal := at(g, b["c"].x + 0.5, b["c"].y + 0.5)
		b["prop"]["pos"] = (b["prop"]["pos"] as Vector2).move_toward(goal, 150.0 * dt)
	if move.length() < 0.5 or h.roll_t > 0.0 or h.ride != null:
		run["push"] = 0.0
		return
	var dir := Vector2i(int(signf(move.x)), 0) if absf(move.x) > absf(move.y) else Vector2i(0, int(signf(move.y)))
	for b in run["blocks"]:
		var goal := at(g, b["c"].x + 0.5, b["c"].y + 0.5)
		if b["prop"]["pos"] != goal:
			continue
		var v: Vector2 = goal - h.pos
		var side := absf(v.y) if dir.x != 0 else absf(v.x)
		if v.length() > 46.0 or v.normalized().dot(Vector2(dir)) < 0.75 or side > 22.0:
			continue
		run["push"] += dt
		h.face = Vector2(dir).angle()
		if run["push"] > 0.22:
			run["push"] = 0.0
			var to: Vector2i = b["c"] + dir
			var ch: String = run["map"][to.y][to.x]
			if ch in [".", "P", "W", "S"] and not run["blocks"].any(func(o): return o["c"] == to):
				b["c"] = to
				g._sfx("scrape", null, -2.0, 0.1)
				g.juice.dust(goal + Vector2(0, 16), 4, -Vector2(dir), 0.9)
			else:
				_unstick(g, b)
		return
	run["push"] = 0.0


# камень загнали в угол: через миг он уезжает на своё место
static func _unstick(g, b: Dictionary) -> void:
	var walls := 0
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var q: Vector2i = b["c"] + d
		if not run["map"][q.y][q.x] in [".", "P", "W", "S"]:
			walls += 1
	if walls >= 2 and run["map"][b["c"].y][b["c"].x] != "P":
		b["c"] = b["home"]
		g._sfx("slab", null, 0.0)


# верные положения считаются один раз: какой набор зеркал доводит луч до кристалла
static func _good(c: Vector2i) -> String:
	var all := _answer(_room_of(c.x))
	return all.get(c, "")


static func _solved_at(c: Vector2i) -> bool:
	return _good(c) != ""


static func _answer(k: int) -> Dictionary:
	var key := "answer%d" % k
	if run.has(key):
		return run[key]
	var list := []
	var from := Vector2i(-1, -1)
	var gem := Vector2i(-1, -1)
	for y: int in run["map"].size():
		for x in String(run["map"][y]).length():
			if _room_of(x) == k:
				match run["map"][y][x]:
					"M": list.append(Vector2i(x, y))
					"E": from = Vector2i(x, y)
					"C": gem = Vector2i(x, y)
	run[key] = {}
	for bits in 1 << list.size():
		var how := {}
		for i in list.size():
			how[list[i]] = "a" if bits >> i & 1 else "b"
		var path := _trace(from, how)
		if path[-1] == gem:
			var used := {}
			for q in path:
				if how.has(q):
					used[q] = how[q]
			if used.size() > run[key].size():
				run[key] = used
	return run[key]


static func _trace(from: Vector2i, how: Dictionary) -> Array:
	var path := [from]
	var dir := Vector2i.RIGHT
	var c := from
	for n in 60:
		c += dir
		if c.y < 0 or c.y >= run["map"].size() or c.x < 0 or c.x >= String(run["map"][0]).length() or run["map"][c.y][c.x] in ["#", "R", "G"]:
			path.append(c - dir)
			return path
		if how.has(c):
			path.append(c)
			dir = Vector2i(-dir.y, -dir.x) if how[c] == "a" else Vector2i(dir.y, dir.x)
		elif run["map"][c.y][c.x] in ["C", "E"]:
			path.append(c)
			return path
	path.append(c)
	return path


static func _turn(g, m: Dictionary) -> void:
	m["how"] = "a" if m["how"] == "b" else "b"
	g._sfx("creak", null, -4.0)
	_beam(g)


static func _beam(g) -> void:
	var how := {}
	for m in run["mirrors"]:
		how[m["c"]] = m["how"]
	run["beam"] = []
	for gem in run["gems"]:
		var was: bool = gem["on"]
		gem["on"] = false
		for l in run["lights"]:
			if l["room"] != gem["room"]:
				continue
			var path := _trace(l["c"], how)
			run["beam"].append(path)
			gem["on"] = path[-1] == gem["c"]
		if gem["on"] and not was:
			g._sfx("rune", null, 0.0)


# ---------- рисунок ----------

static func draw_low(g, c: CanvasItem) -> void:
	if not on(g):
		return
	MORE[1].draw_low(g, c)
	Deeps.draw_low(g, c)
	Under.draw_low(g, c)
	var t: float = run["t"]
	for s in run["spikes"]:
		if g._in_view(s["at"], 60.0):
			Art.flat(c, "holes", s["at"])
			var st := spike_state(s["n"], t)
			if st > 0:
				Art.flat(c, "spike:%d" % st, s["at"] + Vector2(0, -3))
	for q in run["press"]:
		c.draw_rect(Rect2(q["x"] - q["wide"] * 0.5, q["top"], q["wide"], q["low"] - q["top"]), Color(0, 0, 0, 0.16 + 0.3 * press_down(q, t)))
		for y in range(0, int((q["low"] - q["top"]) / 72.0) + 1):
			for x in q["w"]:
				Art.flat(c, "rail", Vector2(q["x"] - q["wide"] * 0.5 + (x + 0.5) * TS, minf(q["top"] + 36.0 + y * 72.0, q["low"] - 36.0)), Color(1, 1, 1, 0.35))
	for s in run["crumbs"]:
		var w: float = run["crumbs"][s]
		if w < 0.62:
			Art.flat(c, "crumb:%d" % (0 if w < 0.0 else 1), at(g, s.x + 0.5, s.y + 0.5) + Vector2(roundf(sin(t * 70.0) * 2.0) if w >= 0.0 else 0.0, 0))
	for s in run["signs"]:
		var q: Dictionary = run["signs"][s]
		if q["t"] < 0.24:
			Art.flat(c, "sign:" + q["look"], at(g, s.x + 0.5, s.y + 0.5) + Vector2(roundf(sin(t * 70.0) * 2.0) if q["t"] >= 0.0 else 0.0, 0))
	for p in run["plates"]:
		Art.flat(c, "plate:down" if p["down"] else "plate:up", p["at"])
	for b in run["balls"]:
		c.draw_line(b["a"], b["b"], Color(0, 0, 0, 0.3), 26.0)
		c.draw_line(b["a"] + Vector2(-15, 0), b["b"] + Vector2(-15, 0), Color(0.75, 0.68, 0.55, 0.25), 3.0)
		c.draw_line(b["a"] + Vector2(15, 0), b["b"] + Vector2(15, 0), Color(0.75, 0.68, 0.55, 0.25), 3.0)
	for y in 2:
		for x in String(run["map"][y]).length():
			if y == 1 and run["map"][y][x] == "R":
				Art.flat(c, "relief:" + _right(), at(g, x + 0.5, y + 0.05), Color(1, 1, 1, 0.92 + 0.08 * sin(g.time * 3.0)))


const RING := 212.0      # кольцо маятника: балка на карнизе стены

static func _draw_blade(g, c: CanvasItem, b: Dictionary) -> void:
	var t: float = run["t"]
	var p := blade_at(b, t)
	var u := swing(b, t)
	# верёвка, рукоять и лезвие лежат на одной прямой от кольца в стене
	var hook: Vector2 = b["at"] + Vector2(0, -RING)
	var mid := p + Vector2(0, -26)
	var tilt := (hook - mid).angle() + PI * 0.5
	var tx := Art.tex("blade")
	var s: Vector2 = tx.get_size() * Art.K
	var haft := mid + Vector2(0, -s.y * 0.72 + 5.0).rotated(tilt)
	Pix.shadow(c, Vector2(p.x, b["at"].y + 6.0), 34.0 - 12.0 * absf(u), 0.45 - 0.2 * absf(u))
	if b.get("rope", false):
		_draw_ribbons(g, c, b, t)
	Art.rope(c, hook, haft)
	Art.ring(c, hook)
	c.draw_set_transform(mid, tilt, Vector2.ONE)
	c.draw_texture_rect(tx, Rect2(-s.x * 0.5, -s.y * 0.72, s.x, s.y), false)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if absf(u) < 0.62 and g.hero.pos.distance_to(b["at"]) < 260.0:
		c.draw_arc(Vector2(p.x, b["at"].y + 6.0), 30.0, 0.0, TAU, 18, Color(1.0, 0.4, 0.3, 0.16), 3.0)


# между лентами ждать нельзя; перед взмахом канат там краснеет
static func _draw_ribbons(g, c: CanvasItem, b: Dictionary, t: float) -> void:
	var y: float = b["at"].y - TS * 0.5 + 8.0
	if warns(b, t):
		c.draw_line(Vector2(b["at"].x - EDGE, y), Vector2(b["at"].x + EDGE, y), Color(1.0, 0.25, 0.18, 0.45 + 0.35 * absf(sin(t * 14.0))), 7.0)
	for side: float in [-1.0, 1.0]:
		var o := Vector2(b["at"].x + side * EDGE, y)
		var sway := roundf(sin(g.time * 2.2 + side) * 2.0)
		c.draw_rect(Rect2(o + Vector2(-5, -5), Vector2(10, 9)), Color("5a1420"))
		c.draw_rect(Rect2(o + Vector2(-3, -4), Vector2(6, 7)), Color("e0453a"))
		c.draw_rect(Rect2(o + Vector2(-5 + sway, 4), Vector2(4, 15)), Color("c4342e"))
		c.draw_rect(Rect2(o + Vector2(1 + sway, 4), Vector2(4, 11)), Color("e8604a"))


static func _draw_press(c: CanvasItem, q: Dictionary) -> void:
	var d := press_down(q, run["t"])
	if d <= 0.0:
		d = 0.0
	var low := lerpf(q["top"] + 10.0, q["low"], d)
	var x0: float = q["x"] - q["wide"] * 0.5
	var tx := Art.tex("press")
	var face := 72.0
	# сверху плита уходит в стену, видна только та часть, что вышла
	var body := Rect2(x0, q["top"] - 60.0, q["wide"], low - q["top"] + 60.0 - face)
	if body.size.y > 0.0:
		c.draw_rect(body, Color("6d6656"))
		c.draw_rect(Rect2(body.position, Vector2(4, body.size.y)), Color("8f8676"))
		c.draw_rect(Rect2(body.end.x - 4, body.position.y, 4, body.size.y), Color("453f35"))
	c.draw_texture_rect(tx, Rect2(x0, low - face, q["wide"], face), false)
	if d > 0.02 and d < 1.0:
		c.draw_rect(Rect2(x0, low, q["wide"], 10.0), Color(0, 0, 0, 0.3))


static func _draw_gate(c: CanvasItem, p: Dictionary) -> void:
	var up: float = p["up"] * 62.0
	var o: Vector2 = p["pos"] + Vector2(-24, 24)
	for k in 4:
		var x := o.x + 5.0 + k * 11.0
		c.draw_rect(Rect2(x, o.y - 84.0 - up * 0.2, 6, 84.0 - up), Color("2a2622"))
		c.draw_rect(Rect2(x + 1, o.y - 84.0 - up * 0.2, 3, 82.0 - up), Color("8a8f98"))
	for y in [22.0, 56.0]:
		if y > up:
			c.draw_rect(Rect2(o.x + 2, o.y - y - up * 0.2, 44, 6), Color("5a5f68"))


static func draw_high(g, c: CanvasItem) -> void:
	if not on(g):
		return
	# луч: от зеркала к зеркалу
	for path in run["beam"]:
		for k in path.size() - 1:
			var a := at(g, path[k].x + 0.5, path[k].y + 0.5) + Vector2(0, -14)
			var b := at(g, path[k + 1].x + 0.5, path[k + 1].y + 0.5) + Vector2(0, -14)
			c.draw_line(a, b, Color(1.0, 0.9, 0.5, 0.16 + 0.04 * sin(g.time * 7.0)), 16.0)
			c.draw_line(a, b, Color(1.0, 0.95, 0.7, 0.55), 6.0)
			c.draw_line(a, b, Color(1, 1, 1, 0.9), 2.0)
	Deeps.draw_high(g, c)
	Acro.draw_high(g, c)
	if Under.riding(g):
		Under.hint(g, c)
		return
	for m in MORE:
		m.hint(g, c)
	# первый раз клавиша над краем: пока ни одного тайника не прошёл
	if got.is_empty() and g.hero.ride != null and g.hero.ride.get("how", "") == "hang":
		preload("res://school.gd").keycap(c, ThemeDB.fallback_font, g.hero.pos + Vector2(-42, 66), "ПРОБЕЛ", 0.5 + 0.5 * sin(g.time * 5.0))
	elif got.is_empty() and run["room"] == 1 and run["key"] == "bazaar" and g.hero.pos.x < at(g, run["starts"][1] + 2.4, 0).x:
		preload("res://school.gd").keycap(c, ThemeDB.fallback_font, at(g, run["starts"][1] + 1.6, 3.0), "ПРОБЕЛ", 0.5 + 0.5 * sin(g.time * 5.0))
