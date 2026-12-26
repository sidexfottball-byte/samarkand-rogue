extends RefCounted
# Ловушки ходов под городом (under.gd): у каждого хода свои. Комнаты набраны буквами, как в vaults.gd.
# 'f' водосток: по нему справа налево несётся вал, ждать на каменном островке. '4' и '5' звёздные плиты: гаснут по очереди, под ними яма.
# 'Y' бойница в стене: дротик летит вниз через проход. '~' зыбучий песок: стоишь — засасывает. 'V' первая будит стену с шипами, вторая её останавливает.
# 'F' решётка с огнём: пламя бежит слева направо, беги следом. 'A' каменный страж: рубит, если под ним задержаться.
# Всё, что бьёт, отвечает на danger(где, когда): по нему игра ранит, и по нему же проходит проверочный бот.
const TS := 48.0
const Pix := preload("res://pix.gd")
const F := preload("res://fine.gd")
const Leaps := preload("res://leaps.gd")
const WAVE := 430.0                # точек в секунду
const TIDE := 4.8                  # от вала до вала
const STARS := 3.2
const GLOW := 2.4                  # столько горит звёздная плита
const DART := 430.0
const VOLLEY := 1.15
const HUNT := 168.0                # чуть медленнее вора
const LEAD := 3.6                  # на сколько клеток стена сзади, когда проснулась
const BURN := 0.85
const FLAME := 3.4                 # клеток в секунду
const FIRES := 3.4
const CHOP := [0.62, 0.86]         # страж: через сколько после шага бьёт и до каких пор опасно
const ROOMS := {
	# --- Кишлак: старая мельница, вода
	"flood": [
		"############################",
		"############################",
		"..ffffffffffffffffffffff.m..",
		"..ffffff...ffffff...ffff....",
		"S.ffffff...ffffff...ffff....",
		"..ffffff...ffffff...ffff....",
		"..ffffffffffffffffffffff....",
		"############################",
		"############################"],
	"mill": [
		"##########################",
		"##########################",
		"..oooooooooooooooooooooo..",
		"..oooooooooooooooooooooo..",
		"S....b...fffffff...b......",
		".........fffffff..........",
		"..oooooooooooooooooooooo..",
		"..oooooooooooooooooooooo..",
		"##########################"],
	"floodbox": [
		"##########################",
		"##########################",
		"..fffffff...K...fffffff...",
		"..fffffff.......fffffff...",
		"S.fffffff.......fffffff...",
		"..fffffff.......fffffff...",
		"..fffffffffffffffffffff...",
		"##########################",
		"##########################"],
	"floodpits": [
		"############################",
		"############################",
		"..ffff..ooo..fffff..ooo.....",
		"..ffff..ooo..fffff..ooo.....",
		"S.ffff..ooo..fffff..ooo.....",
		"..ffff..ooo..fffff..ooo.....",
		"..ffff..ooo..fffff..ooom....",
		"############################",
		"############################"],
	# --- Обсерватория: звёздный круг
	"stars": [
		"#############################",
		"#############################",
		"..oooooooooooooooooooooooo...",
		"..oooooo..oooooo..oooooooo...",
		"S.444555..555444..44455444...",
		"..444555..555444..44455444...",
		"..oooooo..oooooo..oooooooo.m.",
		"#############################",
		"#############################"],
	"starbox": [
		"########################",
		"########################",
		"..oooooo...K...oooooo...",
		"..oooooo.......oooooo...",
		"S.444555.......555444...",
		"..444555.......555444...",
		"..oooooo.......oooooo...",
		"########################",
		"########################"],
	"starblades": [
		"############################",
		"############################",
		"..oooooo...........oooooo...",
		"..oooooo...........oooooo...",
		"S.444555.....b.....444555...",
		"..444555...........444555...",
		"..oooooom..........oooooo...",
		"############################",
		"############################"],
	# --- Трущобы: бойницы атамана
	"darts": [
		"###########################",
		"###########################",
		"..Y.Y.Y.Y....Y.Y.Y.Y.Y.....",
		"...........................",
		"S..........................",
		"...........................",
		"..........m................",
		"###########################",
		"###########################"],
	"dartcrumb": [
		"##########################",
		"##########################",
		"..ooYoYoo....ooYooYooo....",
		"..ooooooo....ooooooooo....",
		"S.ccccccc....ccccccccc....",
		"..ccccccc....ccccccccc....",
		"..ooooooo.m..ooooooooo....",
		"##########################",
		"##########################"],
	"dartbox": [
		"#########################",
		"#########################",
		"..Y.Y.Y...K...Y.Y.Y......",
		".........................",
		"S........................",
		".........................",
		".........................",
		"#########################",
		"#########################"],
	# --- Караван-сарай: пески
	"sands": [
		"############################",
		"############################",
		"..~~~~~~~~~~~~~~~~~~~~~~....",
		"..~~~~~~..~~~~~~..~~~~~~....",
		"S.~~~~~~..~~~~~~..~~~~~~....",
		"..~~~~~~..~~~~~~..~~~~~~....",
		"..~~~~~~~~~~~~~~~~~~~~~~..m.",
		"############################",
		"############################"],
	"sandballs": [
		"#############################",
		"##########q########q#########",
		"..~~~~~........~........~~...",
		"..~~~~~........~........~~...",
		"S.~~~~~........~........~~...",
		"..~~~~~........~........~~...",
		"..~~~~~.......m~........~~...",
		"##########Q########Q#########",
		"#############################"],
	"sandbox": [
		"########################",
		"########################",
		"..~~~~~~...K...~~~~~~...",
		"..~~~~~~.......~~~~~~...",
		"S.~~~~~~.......~~~~~~...",
		"..~~~~~~.......~~~~~~...",
		"..~~~~~~~~~~~~~~~~~~~...",
		"########################",
		"########################"],
	# --- Дома беков: стена с шипами
	"chase": [
		"#################################",
		"#################################",
		".......oo.....ooo.....oo.........",
		".......oo.....ooo.....oo.........",
		"S...V..oo.....ooo.....oo....V....",
		".......oo.....ooo.....oo.........",
		".......oo.....ooo.....oo.......m.",
		"#################################",
		"#################################"],
	"pressbox": [
		"########################",
		"########################",
		"..XX......K......XX.....",
		"..XX.............XX.....",
		"S.XX.............XX.....",
		"..XX.............XX.....",
		"..XX.............XX.....",
		"########################",
		"########################"],
	"chasecrumb": [
		"###################################",
		"###################################",
		".......oooo......oo......ooo.......",
		".......oooo......oo......ooo.......",
		"S...V..cccc......oo......ccc...V...",
		".......cccc......oo......ccc.......",
		".......oooo......oo......ooo.....m.",
		"###################################",
		"###################################"],
	# --- Кок-Сарай: огонь
	"fire": [
		"##########################",
		"##########################",
		"..FFFFFFFFFFFFFFFFFFFF....",
		"..FFFFFFFFFFFFFFFFFFFF....",
		"S.FFFFFFFFFFFFFFFFFFFF....",
		"..FFFFFFFFFFFFFFFFFFFF....",
		"..FFFFFFFFFFFFFFFFFFFF..m.",
		"##########################",
		"##########################"],
	"firebox": [
		"##########################",
		"##########################",
		"..FFFFFFF...K...FFFFFFF...",
		"..FFFFFFF.......FFFFFFF...",
		"S.FFFFFFF.......FFFFFFF...",
		"..FFFFFFF.......FFFFFFF...",
		"..FFFFFFF.......FFFFFFF...",
		"##########################",
		"##########################"],
	"firepits": [
		"#############################",
		"#############################",
		"..FFFFF..ooo..FFFFFF..oo.....",
		"..FFFFF..ooo..FFFFFF..oo.....",
		"S.FFFFF..ooo..FFFFFF..oo.....",
		"..FFFFF..ooo..FFFFFF..oo.....",
		"..FFFFF..ooo..FFFFFF..oo..m..",
		"#############################",
		"#############################"],
	# --- Дворец: каменные стражи
	"guards": [
		"############################",
		"############################",
		"...A...A...A...A...A...A....",
		"............................",
		"S...........................",
		"............................",
		"..........................m.",
		"############################",
		"############################"],
	"palacebox": [
		"##########################",
		"##########################",
		"...A..A.....K.....A..A....",
		"..........................",
		"S.........................",
		"..........................",
		"..........................",
		"##########################",
		"##########################"],
	"starfire": [
		"###############################",
		"###############################",
		"..oooooo...FFFFFFFF...oooooo...",
		"..oooooo...FFFFFFFF...oooooo...",
		"S.444555...FFFFFFFF...555444...",
		"..444555...FFFFFFFF...555444...",
		"..oooooo.m.FFFFFFFF...oooooo...",
		"###############################",
		"###############################"],
	"guardchase": [
		"####################################",
		"####################################",
		"........A...oo...A....A...oo........",
		"............oo............oo........",
		"S...V.......oo............oo....V...",
		"............oo............oo........",
		"............oo............oo......m.",
		"####################################",
		"####################################"],
}

static var cache := {}


static func _d(g) -> Dictionary:
	var run: Dictionary = g.Vaults.run
	if not run.has("deep"):
		run["deep"] = {"o": g.Vaults.at(g, 0, 0), "wave": {}, "seas": {}, "star": {}, "dart": [], "sand": {}, "sink": 0.0, "was": Vector2.INF, "hunt": {}, "fire": {}, "axe": []}
	return run["deep"]


static func cell(g, ch: String, c: Vector2i, u: Vector2) -> bool:
	if not ch in ["f", "4", "5", "Y", "~", "V", "F", "A"]:
		return false
	var D := _d(g)
	var V = g.Vaults
	var k: int = V._room_of(c.x)
	match ch:
		"f":
			D["wave"][c] = k
			var s: Array = D["seas"].get(k, [c.x, c.x])
			D["seas"][k] = [mini(s[0], c.x), maxi(s[1], c.x)]
		"4", "5": D["star"][c] = int(ch) - 4
		"~": D["sand"][c] = true
		"F":
			var x0: int = c.x
			while V.run["map"][c.y][x0 - 1] == "F":
				x0 -= 1
			D["fire"][c] = x0
		"V":
			if not D["hunt"].has(k):
				D["hunt"][k] = {"a": u.x * TS, "b": u.x * TS, "t0": -1.0, "top": V.at(g, 0, 2).y, "low": V.at(g, 0, 7).y}
				var h: Dictionary = D["hunt"][k]
				var p: Dictionary = g._prop("deep_wall", u.x, V.at(g, 0, 7).y / TS, [], false, "deco")
				h["prop"] = p
				p["draw"] = func(cv, _q): _draw_hunt(g, cv, h)
			else:
				D["hunt"][k]["b"] = u.x * TS
		"Y":
			if V.run["map"][c.y][c.x - 1] == "o" or V.run["map"][c.y][c.x + 1] == "o":
				V._pit(g, c, true)
			D["dart"].append({"x": u.x * TS, "top": V.at(g, 0, 1.4).y, "low": V.at(g, 0, 7).y, "shift": c.x * 0.19})
			var q: Dictionary = D["dart"][-1]
			var p: Dictionary = g._prop("deep_slot", u.x, u.y - 0.4, [], false, "deco")
			p["draw"] = func(cv, _q): _draw_slot(g, cv, q)
		"A":
			var a := {"x": u.x * TS, "y": u.y * TS, "t0": -9.0}
			D["axe"].append(a)
			var p: Dictionary = g._prop("deep_guard", u.x, u.y, [[Vector2(0, -2), 17.0]], false, "deco")
			p["draw"] = func(cv, _q): _draw_guard(g, cv, a)
	return true


# ---------- когда и где бьёт ----------

static func front(s: Array, k: int, t: float) -> float:
	return (s[1] + 2.0) * TS - fposmod(t + k * 1.3, TIDE) * WAVE


static func star_on(n: int, t: float) -> float:      # сколько ещё гореть
	return GLOW - fposmod(t - n * 0.7, STARS)


static func dart_y(q: Dictionary, t: float) -> float:
	return q["top"] + fposmod(t - q["shift"], VOLLEY) * DART


static func hunt_x(h: Dictionary, t: float) -> float:
	return minf(h["a"] - LEAD * TS + (t - h["t0"]) * HUNT, h["b"] - 20.0)


static func burning(c: Vector2i, x0: int, t: float) -> bool:
	return fposmod(t - (c.x - x0) / FLAME, FIRES) < BURN


static func danger(D: Dictionary, p: Vector2, t: float, low: bool) -> Vector2:
	if D.is_empty():
		return Vector2.INF
	var o: Vector2 = D["o"]
	var c := Vector2i(((p - o) / TS).floor())
	if low and D["wave"].has(c):
		var k: int = D["wave"][c]
		if absf(p.x - o.x - front(D["seas"][k], k, t)) < 30.0:
			return p + Vector2(40, 0)
	if low and D["star"].has(c) and star_on(D["star"][c], t) <= 0.0:
		return p + Vector2(0, 20)
	if D["fire"].has(c) and burning(c, D["fire"][c], t):
		return p + Vector2(0, 20)
	if low:
		for q in D["dart"]:
			if absf(p.x - q["x"]) < 22.0 and absf(p.y - 14.0 - dart_y(q, t)) < 26.0:
				return Vector2(q["x"], p.y - 40.0)
	for a in D["axe"]:
		var u: float = t - a["t0"]
		if u > CHOP[0] and u < CHOP[1] and absf(p.x - a["x"]) < 30.0:
			return Vector2(a["x"], a["y"])
	for k in D["hunt"]:
		var h: Dictionary = D["hunt"][k]
		if h["t0"] >= 0.0 and t >= h["t0"]:
			var x := hunt_x(h, t)
			if p.x < x + 22.0 and p.x > x - 90.0:
				return Vector2(x, p.y)
	return Vector2.INF


static func tick(g, dt: float) -> void:
	var D: Dictionary = g.Vaults.run.get("deep", {})
	if D.is_empty():
		return
	var h = g.hero
	var t: float = g.Vaults.run["t"]
	var o: Vector2 = D["o"]
	var c := Vector2i(((h.pos - o) / TS).floor())
	var low: bool = h.ride == null and Leaps.lift(h) < 24.0
	var near := func(x: float) -> bool: return absf(x - h.pos.x) < 640.0
	# песок держит за ноги; встал — засасывает
	if D["sand"].has(c) and low and h.roll_t <= 0.0:
		var was: Vector2 = D["was"]
		if was != Vector2.INF and was.distance_to(h.pos) < 20.0:
			h.pos = was.lerp(h.pos, 0.72)
		D["sink"] += dt * (0.36 if h.moving else 0.85)
		if h.moving and int(t * 7.0) != int((t - dt) * 7.0):
			g._sfx("step_soft", null, -10.0, 0.2)
		if D["sink"] >= 1.0:
			D["sink"] = 0.0
			g.Vaults.fail(g, h.pos + Vector2(0, 20))
	else:
		D["sink"] = maxf(0.0, D["sink"] - dt * 2.5)
	D["was"] = h.pos if D["sand"].has(c) else Vector2.INF
	for k in D["seas"]:
		var x: float = o.x + front(D["seas"][k], k, t)
		if fposmod(t + k * 1.3, TIDE) < fposmod(t - dt + k * 1.3, TIDE) and near.call(x):
			g._sfx("splash", Vector2(x, h.pos.y), -4.0, 0.1)
	for q in D["dart"]:
		if absf(q["x"] - h.pos.x) < 300.0 and fposmod(t - q["shift"], VOLLEY) < fposmod(t - dt - q["shift"], VOLLEY):
			g._sfx("throw", Vector2(q["x"], q["top"]), -14.0, 0.15)
	for a in D["axe"]:
		var u: float = t - a["t0"]
		if (u < 0.0 or u > 1.5) and absf(h.pos.x - a["x"]) < 62.0 and h.pos.y - a["y"] < 260.0 and h.pos.y > a["y"] and not h.dead:
			a["t0"] = t
			g._sfx("creak", Vector2(a["x"], a["y"]), -6.0, 0.1)
		elif u > CHOP[0] and u - dt <= CHOP[0]:
			g._sfx("slam", Vector2(a["x"], a["y"]), -8.0, 0.1)
			g.shake = maxf(g.shake, 0.08)
			g.juice.dust(Vector2(a["x"], a["y"] + 128.0), 5, Vector2.ZERO, 1.0)
	for k in D["hunt"]:
		var q: Dictionary = D["hunt"][k]
		var mine: bool = c.y < 8 and g.Vaults._room_of(c.x) == k
		if q["t0"] < 0.0:
			if mine and h.pos.x > q["a"] and h.pos.x < q["a"] + 90.0:
				q["t0"] = t
				g._sfx("slab", h.pos, 0.0)
				g.shake = maxf(g.shake, 0.2)
			continue
		if h.pos.x < q["a"] - 30.0 or not mine or t - q["t0"] > (q["b"] - q["a"]) / HUNT + LEAD * TS / HUNT + 1.4:
			q["t0"] = -1.0
			continue
		if int(t * 5.0) != int((t - dt) * 5.0):
			g._sfx("scrape", Vector2(hunt_x(q, t), h.pos.y), -8.0, 0.1)
			g.shake = maxf(g.shake, 0.05)


# ---------- рисунок ----------

static func tex(name: String) -> Texture2D:
	if not cache.has(name):
		cache[name] = ImageTexture.create_from_image(_make(name))
	return cache[name]


static func _flat(c: CanvasItem, name: String, at: Vector2, mod := Color.WHITE) -> void:
	c.draw_texture_rect(tex(name), Rect2(at.round(), tex(name).get_size() * 1.5), false, mod)


static func _spr(c: CanvasItem, name: String, foot: Vector2, mod := Color.WHITE) -> void:
	var s: Vector2 = tex(name).get_size() * 1.5
	c.draw_texture_rect(tex(name), Rect2((foot - Vector2(s.x * 0.5, s.y)).round(), s), false, mod)


static func _make(name: String) -> Image:
	var b := name.split(":")
	var n := int(b[1]) if b.size() > 1 else 0
	match b[0]:
		"wet":      # желоб: мокрые плиты с зеленью в швах
			var i := F.blank(32, 32)
			for y in 32:
				for x in 32:
					var c := Color("2f6670").lerp(Color("27545f"), F.h(x / 8, y / 8, 7))
					if y % 16 == 15 or (x + (y / 16) * 13) % 32 == 31:
						c = Color("1f4650")
					F.px(i, x, y, c)
			for k in 4:      # струйки бегут влево
				var x := posmod(k * 11 - n * 8, 32)
				for d in 7 - k:
					F.px(i, posmod(x + d, 32), 3 + k * 8, Color("5fa0a6") if d else Color("a8dcdc"))
			return i
		"isle":     # сухой камень над водой
			var i := F.blank(32, 38)
			F.box(i, 0, 32, 32, 6, Color("4a463c"))
			F.box(i, 0, 32, 32, 1, Color("2e2b26"))
			for y in 32:
				for x in 32:
					F.px(i, x, y, F.tone(Color("a89c80"), (F.h(x / 3, y / 3, 31 + n) - 0.5) * 0.2 - (0.3 if y % 16 == 15 or (x + (y / 16) * 9) % 17 == 0 else 0.0)))
			return i
		"wave":     # гребень вала, клетка на клетку, четыре кадра
			var i := F.blank(96, 32)
			for y in 32:
				var edge := int(8.0 + 4.0 * sin((y + n * 8) * TAU / 32.0) + 2.0 * sin((y * 2 + n * 8) * TAU / 32.0))
				for x in range(edge, 96):
					var d := x - edge
					var a := 0.94 if d < 50 else 0.94 * (1.0 - (d - 50) / 46.0)
					var c := Color("eef8f6") if d < 3 else (Color("b8e0e0") if d < 7 else Color("4aa0ac").lerp(Color("2a6a80"), clampf(d / 60.0, 0.0, 1.0)))
					if d > 8 and F.h((x + n * 5) / 5, y / 2, 3) > 0.84:
						c = Color("cdeeee")
					c.a = a
					i.set_pixel(x, y, c)
			return i
		"star":     # звёздная плита: синий камень, золотая восьмиконечная звезда
			var i := F.blank(32, 32)
			var on := n > 0
			F.box(i, 1, 1, 30, 30, Color("101c3a"))
			F.box(i, 2, 2, 28, 27, Color("2a4a8c") if on else Color("22386a"))
			F.box(i, 2, 2, 28, 1, Color("6f9ae0"))
			F.box(i, 2, 28, 28, 2, Color("16264a"))
			var gold := Color("ffe48c") if n == 2 else (Color("f0c050") if on else Color("8a7040"))
			for y in range(3, 28):
				for x in range(3, 29):
					var v := Vector2(x - 15.5, y - 15.0)
					var a := fposmod(v.angle(), TAU / 8.0) - TAU / 16.0      # восемь лучей, острые концы
					var edge := lerpf(5.4, 11.8, pow(absf(a) / (TAU / 16.0), 1.6))
					if v.length() < edge:
						F.px(i, x, y, F.tone(gold, 0.16 if v.y < v.x * 0.4 - 1.0 else -0.1))
					elif v.length() < edge + 1.0:
						F.px(i, x, y, Color("14244a"))
			F.ell(i, 15.5, 15.0, 2.2, 2.2, Color("fff6d0") if on else F.tone(gold, -0.2))
			for q in [[5, 5], [26, 6], [6, 25], [25, 24]]:
				F.px(i, q[0], q[1], Color("dfe9ff"))
			return i
		"sand":
			var i := F.blank(32, 32)
			for y in 32:
				for x in 32:
					var w := sin((y + 3.0 * sin(x * TAU / 32.0 + n * TAU / 4.0)) * TAU / 16.0)
					var c := Color("c79c5a").lerp(Color("d9b271"), 0.5 + 0.5 * w)
					if F.h(x, y, 5) > 0.9:
						c = F.tone(c, -0.14)
					F.px(i, x, y, F.tone(c, 0.12) if w > 0.94 else c)
			for k in 2:      # пузыри: песок дышит
				var r := 1.0 + float((n + k * 2) % 4)
				F.ell(i, 9 + k * 14, 10 + k * 13, r, r * 0.6, Color("a97f42"))
				F.ell(i, 9 + k * 14, 9.5 + k * 13, r * 0.6, r * 0.3, Color("ecd090"))
			return i
		"dart":
			var i := F.blank(5, 20)
			F.box(i, 2, 0, 1, 14, Color("9a6a3c"))
			F.box(i, 1, 0, 3, 5, Color("c8543a"))
			F.box(i, 2, 0, 1, 5, Color("f0a080"))
			F.box(i, 1, 13, 3, 3, Color("aab4c0"))
			F.box(i, 2, 16, 1, 3, Color("e6eef6"))
			return F.rim(i)
		"slot":     # бойница: железная рама, внутри темно и видно наконечник
			var i := F.blank(20, 22)
			F.box(i, 0, 0, 20, 22, Color("241a16"))
			F.box(i, 1, 1, 18, 20, Color("6a5a4a"))
			F.box(i, 1, 1, 18, 2, Color("9a8468"))
			F.box(i, 4, 5, 12, 13, Color("0c0808"))
			F.box(i, 9, 9, 2, 7, Color("aab4c0") if n > 0 else Color("3a3030"))
			for q in [[2, 2], [16, 2], [2, 18], [16, 18]]:
				F.box(i, q[0], q[1], 2, 2, Color("c0a878"))
			return i
		"hunt":     # стена из брёвен с железными шипами, одна клетка
			var i := F.blank(48, 32)
			for y in 32:
				for x in 34:
					var r := absf((x % 11) - 5.0)
					F.px(i, x, y, F.tone(Color("7a4e30"), 0.18 - r * 0.08 + (F.h(x / 11, y / 5, 9) - 0.5) * 0.18))
			for y in [5, 21]:
				F.box(i, 0, y, 34, 4, Color("4c5560"))
				F.box(i, 0, y, 34, 1, Color("98a4b2"))
			for y in [6, 17, 28]:
				for k in 13:
					var hh := maxi(1, 7 - k / 2)
					F.box(i, 34 + k, y - hh / 2, 1, hh, F.tone(Color("aab4c0"), -0.1 + 0.03 * k))
					F.px(i, 34 + k, y - hh / 2, Color("eef4fa"))
			F.box(i, 33, 0, 1, 32, Color("20140f"))
			return i
		"grate":
			var i := F.blank(32, 32)
			F.box(i, 1, 1, 30, 30, Color("1c1412"))
			F.box(i, 3, 3, 26, 26, Color("38100c"))
			for y in 5:
				F.box(i, 3, 4 + y * 5, 26, 2, Color("4c4644"))
				F.box(i, 3, 4 + y * 5, 26, 1, Color("7c7470"))
			for x in [3, 27]:
				F.box(i, x, 3, 2, 26, Color("5a5250"))
			return i
		"fire":     # язык пламени, шесть кадров
			var i := F.blank(30, 40)
			for y in 40:
				var u := (39.0 - y) / 39.0
				var mid := 15.0 + 3.6 * sin(u * 5.0 + n * TAU / 6.0) * u
				var w := 12.0 * pow(1.0 - u, 0.62) * (0.86 + 0.14 * sin(u * 11.0 - n * TAU / 6.0))
				for x in 30:
					var d := absf(x + 0.5 - mid)
					if d < w:
						var c := Color("fff2b0") if d < w * 0.34 and u < 0.62 else (Color("ffc23c") if d < w * 0.66 and u < 0.82 else (Color("f07a24") if d < w * 0.88 else Color("b83a1c")))
						i.set_pixel(x, y, c)
			return i
		"guard":     # каменный страж в нише: шлем плоский, доспех пластинами
			var i := F.blank(30, 50)
			var s := Color("9a8f80")
			F.box(i, 3, 44, 24, 6, F.tone(s, -0.4))
			F.box(i, 3, 44, 24, 1, F.tone(s, 0.05))
			for x in [8, 17]:
				F.box(i, x, 34, 6, 10, F.tone(s, -0.18))
				F.box(i, x, 34, 2, 10, F.tone(s, 0.08))
			F.box(i, 5, 17, 20, 18, F.tone(s, -0.05))
			F.box(i, 5, 17, 3, 18, F.tone(s, 0.2))
			F.box(i, 22, 17, 3, 18, F.tone(s, -0.35))
			for y in 4:
				for x in 5:
					F.box(i, 7 + x * 3 + y % 2, 19 + y * 4, 2, 3, F.tone(s, -0.2 + 0.05 * x))
			F.box(i, 5, 30, 20, 3, Color("b88038"))
			F.box(i, 5, 30, 20, 1, Color("e8c070"))
			F.box(i, 9, 5, 12, 12, F.tone(s, 0.02))
			F.box(i, 9, 5, 2, 12, F.tone(s, 0.2))
			F.box(i, 8, 3, 14, 4, Color("8a6a34"))
			F.box(i, 8, 3, 14, 1, Color("d8b060"))
			for x in [11, 16]:
				F.box(i, x, 9, 3, 2, Color("ff8a3c") if n > 0 else Color("2a2420"))
			F.box(i, 12, 13, 6, 1, F.tone(s, -0.5))
			return F.rim(i)
	return F.blank(8, 8)


static func draw_low(g, c: CanvasItem) -> void:
	var D: Dictionary = g.Vaults.run.get("deep", {})
	if D.is_empty():
		return
	var o: Vector2 = D["o"]
	var t: float = g.Vaults.run["t"]
	var seen := func(q: Vector2i) -> bool: return absf(o.x + q.x * TS - g.hero.pos.x) < 900.0
	for q: Vector2i in D["star"]:
		if not seen.call(q):
			continue
		var at := o + Vector2(q) * TS
		var left := star_on(D["star"][q], t)
		c.draw_rect(Rect2(at, Vector2(TS, TS)), Color("05070f"))
		if left > 0.0:
			var rise := clampf((GLOW - left) / 0.15, 0.0, 1.0)
			var shiver := 0.0 if left > 0.45 else roundf(sin(t * 70.0) * 1.5)
			_flat(c, "star:%d" % (2 if left > 0.45 else 1), at + Vector2(shiver, (1.0 - rise) * 10.0), Color(1, 1, 1, rise) if left > 0.45 or int(t * 12.0) % 2 else Color(0.75, 0.75, 0.85))
		else:      # где загорится: тусклые точки по углам
			for v in [Vector2(8, 8), Vector2(38, 8), Vector2(8, 38), Vector2(38, 38)]:
				c.draw_rect(Rect2(at + v, Vector2(3, 3)), Color(0.55, 0.68, 1.0, 0.35 + 0.25 * sin(t * 4.0 + v.x)))
	for q: Vector2i in D["sand"]:
		if seen.call(q):
			_flat(c, "sand:%d" % (int(t * 3.0) % 4), o + Vector2(q) * TS)
	for q: Vector2i in D["fire"]:
		if seen.call(q):
			var at := o + Vector2(q) * TS
			_flat(c, "grate", at)
			var u := fposmod(t - (q.x - int(D["fire"][q])) / FLAME, FIRES)
			if u > FIRES - 0.5:      # сейчас полыхнёт: решётка краснеет
				c.draw_rect(Rect2(at + Vector2(4, 4), Vector2(40, 40)), Color(1.0, 0.35, 0.1, 0.55 * (u - FIRES + 0.5) / 0.5))
	if D["wave"].is_empty():
		return
	for q: Vector2i in D["wave"]:
		if not seen.call(q):
			continue
		var at := o + Vector2(q) * TS
		_flat(c, "wet:%d" % ((int(t * 6.0) + q.y * 3) % 4), at)
	for q: Vector2i in D["wave"]:
		if not seen.call(q):
			continue
		var k: int = D["wave"][q]
		var x: float = o.x + front(D["seas"][k], k, t)
		var a := o + Vector2(q) * TS
		var tx := tex("wave:%d" % (int(t * 9.0) % 4))
		var from := maxf(a.x, x - 12.0)
		var to := minf(a.x + TS, x + 132.0)
		if to > from:      # вал режется по клеткам, островки остаются сухими
			c.draw_texture_rect_region(tx, Rect2(from, a.y, to - from, TS), Rect2((from - x + 12.0) / 1.5, 0, (to - from) / 1.5, 32))
	# островки: сухой камень там, где рядом вода
	var map: Array = g.Vaults.run["map"]
	for k in D["seas"]:
		for x in range(D["seas"][k][0], D["seas"][k][1]):
			for y in range(2, 7):
				if map[y][x] in [".", "K"] and seen.call(Vector2i(x, y)):
					var at := o + Vector2(x, y) * TS + Vector2(0, -4)
					_flat(c, "isle:%d" % ((x * 5 + y) % 4), at)
					if map[y - 1][x] in ["f", "#"]:
						c.draw_rect(Rect2(at, Vector2(TS, 2)), Color("ded2b2"))


static func draw_high(g, c: CanvasItem) -> void:
	var D: Dictionary = g.Vaults.run.get("deep", {})
	if D.is_empty():
		return
	var o: Vector2 = D["o"]
	var t: float = g.Vaults.run["t"]
	for q: Vector2i in D["fire"]:
		var at := o + (Vector2(q) + Vector2(0.5, 1.0)) * TS
		if absf(at.x - g.hero.pos.x) < 760.0 and burning(q, D["fire"][q], t):
			var u := fposmod(t - (q.x - int(D["fire"][q])) / FLAME, FIRES) / BURN
			var k := minf(1.0, minf(u / 0.12, (1.0 - u) / 0.25))
			var tx := tex("fire:%d" % posmod(int(t * 13.0) + q.x * 2 + q.y, 6))
			var s := tx.get_size() * 1.5 * Vector2(1.0, k)
			c.draw_texture_rect(tx, Rect2((at - Vector2(s.x * 0.5, s.y + 2.0)).round(), s), false)
	for q in D["dart"]:
		var y := dart_y(q, t)
		if y < q["low"] and absf(q["x"] - g.hero.pos.x) < 760.0:
			c.draw_line(Vector2(q["x"], y - 40.0), Vector2(q["x"], y - 14.0), Color(1, 1, 1, 0.28), 2.0)
			_spr(c, "dart", Vector2(q["x"], y + 8.0))
	if D["sink"] > 0.04 and D["was"] != Vector2.INF:      # ноги в песке
		var at: Vector2 = g.hero.pos + Vector2(0, 6)
		var r: float = 15.0 + 9.0 * D["sink"]
		c.draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
		c.draw_circle(Vector2(0, -14.0 * D["sink"]), r, Color("c2974f"))
		c.draw_arc(Vector2(0, -14.0 * D["sink"]), r - 1.0, 0.0, TAU, 20, Color("e8c884"), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_slot(g, c: CanvasItem, q: Dictionary) -> void:
	_spr(c, "slot:%d" % int(fposmod(g.Vaults.run["t"] - q["shift"], VOLLEY) > VOLLEY - 0.35), Vector2(q["x"], q["top"] + 14.0))


static func _draw_hunt(g, c: CanvasItem, h: Dictionary) -> void:
	var t: float = g.Vaults.run["t"]
	if h["t0"] < 0.0:      # ждёт в стене: видна щель и полозья
		return
	var x := hunt_x(h, t)
	var up := clampf((t - h["t0"]) / 0.18, 0.0, 1.0)
	c.draw_rect(Rect2(x + 14.0, h["top"], 26, h["low"] - h["top"]), Color(0, 0, 0, 0.3))
	for y in 5:
		var at := Vector2(x - 51.0 + roundf(sin(t * 60.0 + y) * 1.0), h["top"] - 30.0 * up + y * TS)
		c.draw_texture_rect(tex("hunt"), Rect2(at.round(), Vector2(72, 48)), false, Color(1, 1, 1, up))
	# нижний торец, чтобы стена стояла
	c.draw_rect(Rect2(x - 51.0, h["low"] - 30.0, 51, 28), Color("3e2618"))
	c.draw_rect(Rect2(x - 51.0, h["low"] - 30.0, 51, 3), Color("9a6a40"))


static func _draw_guard(g, c: CanvasItem, a: Dictionary) -> void:
	var foot := Vector2(a["x"], a["y"] + 16.0)
	var u: float = g.Vaults.run["t"] - a["t0"]
	var hot := u < 1.5 and u >= 0.0
	Pix.shadow(c, foot, 24.0, 0.45)
	_spr(c, "guard:%d" % int(hot), foot)
	# алебарда: поднята, замах, удар в пол, назад
	var tilt := 0.0
	if hot:
		if u < 0.45:
			tilt = -0.35 * smoothstep(0.0, 0.45, u)
		elif u < CHOP[0]:
			tilt = lerpf(-0.35, 1.0, pow((u - 0.45) / (CHOP[0] - 0.45), 2.0))
		elif u < 0.95:
			tilt = 1.0
		else:
			tilt = 1.0 - smoothstep(0.95, 1.5, u)
	var hand := foot + Vector2(16, -34)
	var tip := foot + (Vector2(20, -96).lerp(Vector2(2, 104), clampf(tilt, 0.0, 1.0)) if tilt >= 0.0 else Vector2(20, -96) + Vector2(10, -6) * tilt)
	var butt := hand - (tip - hand).normalized() * 26.0
	if hot and u < CHOP[0] + 0.25:
		c.draw_rect(Rect2(a["x"] - 26.0, foot.y + 8.0, 52, 190), Color(1.0, 0.3, 0.15, 0.10 + 0.08 * sin(u * 30.0)))
	c.draw_line(butt, tip, Color("1c1210"), 8.0)
	c.draw_line(butt, tip, Color("8a5a34"), 5.0)
	c.draw_line(butt, tip, Color("b98050"), 2.0)
	var d := (tip - butt).normalized()
	var s := d.orthogonal()
	var m := tip - d * 14.0
	c.draw_colored_polygon(PackedVector2Array([m - d * 16.0 - s * 3.0, m - d * 20.0 - s * 24.0, m - s * 30.0, m + d * 16.0 - s * 24.0, m + d * 10.0 - s * 3.0]), Color("1c1f26"))
	c.draw_colored_polygon(PackedVector2Array([m - d * 13.0 - s * 4.0, m - d * 16.0 - s * 21.0, m - s * 26.0, m + d * 12.0 - s * 21.0, m + d * 8.0 - s * 4.0]), Color("a4aebc"))
	c.draw_line(m - d * 16.0 - s * 22.0, m - s * 27.0, Color("eef4fa"), 3.0)
	c.draw_line(m - s * 27.0, m + d * 12.0 - s * 22.0, Color("eef4fa"), 3.0)
	c.draw_colored_polygon(PackedVector2Array([tip - s * 5.0, tip + d * 16.0, tip + s * 5.0]), Color("d8e0ea"))
	if u > CHOP[0] and u < CHOP[1]:
		c.draw_arc(tip, 24.0, 0.0, TAU, 18, Color(1, 1, 1, 0.5 * (CHOP[1] - u) / 0.24), 3.0)


static func hint(_g, _c: CanvasItem) -> void:
	pass
