extends RefCounted
# Награда за голову вора и плакаты с его лицом на стенах города.
# Чем больше унёс, тем выше награда; кто попался на глаза, за того дают вдвое больше.
# Плакаты висят по ступеням: на каждой ступени на один больше в каждом из 16 мест. Сорвал плакат — награда меньше.
# С третьей ступени стража узнаёт вора днём в лицо. Тюбетейка, толпа, форма стражи и песчаная буря спасают.
# Поймали — награду выплатили, счёт с нуля.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Portrait := preload("res://portrait.gd")
const Atmo := preload("res://atmosphere.gd")

const STEPS := [1, 100, 300, 700]          # с какой награды начинается ступень
const RANK := ["тебя не ищут", "воришка", "ловкий вор", "опасный вор", "гроза Самарканда"]
const TOP := 5000
const QUIET := 0.2                         # доля унесённого, если никто не видел
const SEEN := 0.4                          # и если видели
const TORN := 0.05                         # сорванный плакат сбавляет награду на пять сотых
const ESCAPE := 60                         # за побег из зиндана
const KNOW := 2.2                          # столько секунд стражник вглядывается в лицо
const PER := 4                             # плакатов в месте на верхней ступени

var gold := 0
var torn := {}                             # «место:номер» -> день, когда сорвал
var on := true                             # общие проверки (SCN) идут без награды: у них свои расчёты
var gain := 0                              # сколько прибавила последняя вылазка: для итога


func data() -> Dictionary:
	return {"gold": gold, "torn": torn}


# в старом сохранении награды нет: считаем её по розыску, как писали прежние листовки
func restore(d, heat: int) -> void:
	gold = clampi(heat, 0, 40) * 25
	torn = {}
	gain = 0
	if not d is Dictionary or not d.has("gold"):
		return
	gold = clampi(int(d["gold"]), 0, TOP)
	var t = d.get("torn", {})
	if t is Dictionary:
		for k in t:
			torn[String(k)] = int(t[k])


func level() -> int:
	var n := 0
	for s in STEPS:
		if gold >= s:
			n += 1
	return n


# вернулся с добычей: stolen — сколько унёс, seen — видели ли его
func grow(stolen: int, seen: bool, k := 1.0) -> void:
	gain = 0
	if not on or stolen <= 0:
		return
	var was := gold
	gold = mini(TOP, gold + int(ceil(stolen * (SEEN if seen else QUIET) * k)))
	gain = gold - was


func escaped() -> void:
	if on:
		gold = mini(TOP, gold + ESCAPE)


# награду за вора выплатили; возвращает, сколько
func paid() -> int:
	var was := gold
	gold = 0
	torn = {}
	return was


# ---------- плакаты ----------

# места на голых стенах куска: где факел, дверь, окно или большое здание — нельзя
static func _walls(town, c: Dictionary) -> Array:
	if c.has("walls"):
		return c["walls"]
	var sub = c["sub"]
	var lit: Array = sub._torch_spots()
	var out := []
	for y in sub.H - 1:
		for x in range(2, sub.W - 2):
			if sub.is_floor(x, y) or not sub.is_floor(x, y + 1) or sub.is_floor(x - 1, y) or sub.is_floor(x + 1, y):
				continue
			var name: String = town.room_name_at(x + int(c["base"].x), y + 1 + int(c["base"].y))
			if name == "" or name in Atmo.COVER or town.closed.has(name):
				continue
			var at: int = sub._sconce(x * 32 + 16, y)
			if at < 0 or absi(at - x * 32 - 16) > 14:
				continue
			if lit.any(func(t): return t.y == y and absi(t.x - at) < 40):
				continue
			out.append(Vector2(at * 1.5, (y + 1) * TS + 2.0) + Vector2(c["base"]) * TS)
	c["walls"] = out
	return out


# зовётся, когда место расставлено. Висят все четыре места, лишние для этой награды скрыты:
# так у двоих по сети вещи совпадают
func fill(g, town, c: Dictionary) -> void:
	var free: Array = _walls(town, c)
	var picks := []
	for gap in [620.0, 380.0, 200.0]:
		var order := free.duplicate()
		order.sort_custom(func(a, b): return hash([a, c["n"]]) < hash([b, c["n"]]))
		for p: Vector2 in order:
			if picks.size() >= PER:
				break
			if picks.any(func(q): return q.distance_to(p) < gap):
				continue
			if g.props.any(func(o): return absf(o["pos"].x - p.x) < 58.0 and o["pos"].y > p.y - 20.0 and o["pos"].y < p.y + 90.0):
				continue
			var under: Vector2i = town.tile_of(p + Vector2(0, 24))
			if town.astar.is_point_solid(under) or town.astar.is_point_solid(under + Vector2i(0, 1)):
				continue
			picks.append(p)
	var n := level()
	for k in picks.size():
		var key := "%s:%d" % [c["id"], k]
		var at: Vector2 = picks[k] / TS - g.build_off
		var p: Dictionary = g._prop("poster", at.x, at.y, [], false, "poster", {"label": "Плакат", "time": 0.8, "key": key})
		p["gone"] = k >= n
		p["taken"] = torn.get(key, -1) == g.day_n
		p["draw"] = func(canvas, q): _hang(canvas, q)


func _hang(c: CanvasItem, p: Dictionary) -> void:
	var at: Vector2 = p["pos"] + Vector2(0, -34)
	if p["taken"]:
		# остались углы под гвоздями
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(-17, -24), at + Vector2(3, -24), at + Vector2(-6, -15), at + Vector2(-13, -17), at + Vector2(-17, -9)]), Color("cfae78"))
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(17, -24), at + Vector2(8, -23), at + Vector2(17, -14)]), Color("c29e68"))
		return
	paper(c, at + Vector2(0, -6), gold, 1.3, float(int(p["pos"].x) % 5 - 2) * 0.015)


# сам плакат: лицо вора, сколько дают. s = 1 на стене, больше — вблизи
static func paper(c: CanvasItem, at: Vector2, reward: int, s := 1.0, tilt := 0.0, base := Transform2D.IDENTITY) -> void:
	c.draw_set_transform_matrix(base * Transform2D(tilt, Vector2(s, s), 0.0, at))
	c.draw_rect(Rect2(-18, -25, 37, 53), Color(0.05, 0.03, 0.05, 0.45))
	c.draw_rect(Rect2(-18, -26, 36, 52), Color("6a4a2c"))
	c.draw_rect(Rect2(-17, -25, 34, 50), Color("e6c792"))
	c.draw_rect(Rect2(-17, 21, 34, 4), Color("cfa973"))
	c.draw_rect(Rect2(-14, -22, 28, 5), Color("8a1f1f"))
	c.draw_texture_rect(Portrait.tex("hero", "sly"), Rect2(-13, -15, 26, 26), false, Color(1.0, 0.86, 0.66))
	c.draw_rect(Rect2(-13, -15, 26, 26), Color("6a4a2c"), false, 1.0)
	var f := ThemeDB.fallback_font
	c.draw_string(f, Vector2(-17, 21), str(reward), HORIZONTAL_ALIGNMENT_CENTER, 34.0, 10, Color("4a1712"))
	for x in [-15, 14]:
		c.draw_rect(Rect2(x, -24, 2, 2), Color("3b3038"))
	c.draw_set_transform_matrix(base)


func label(p: Dictionary) -> String:
	return "Сорвать плакат: награда −%d" % _cut()


func _cut() -> int:
	return mini(gold, maxi(3, int(round(gold * TORN))))


func rip(g, p: Dictionary) -> void:
	p["taken"] = true
	torn[p["key"]] = g.day_n
	var less := _cut()
	gold -= less
	g._sfx("paper", null, 0.0)
	g._noise(g.hero.pos, 1.0, true)
	g._float("Награда −%d" % less, g.hero.pos + Vector2(-50, -100), Color("7ee0a0"))
	if gold <= 0:
		g._say("Последний плакат сорван. Тебя больше не ищут.", 4.0)


# ---------- узнали в лицо ----------

func _masked(g) -> bool:
	return g._wearing("doppi") or g._wearing("uniform") and not g.hero.burned or g.hero.crowd or g.air.sand > 0.4


# день, вор ничего не крадёт, а стражник смотрит прямо на него. true — погнался
func known(g, e, see: float, dt: float) -> bool:
	if not on or g.net.swapped or level() < 3 or preload("res://dwellers.gd").lie_day == g.day_n:
		return false
	if see <= 0.0 or _masked(g) or e.pos.distance_to(g.hero.pos) > 150.0:
		e.recog = maxf(0.0, e.recog - dt * 0.7)
		return false
	if e.recog == 0.0:
		g._float("Лицо знакомое…", e.pos + Vector2(-60, -100), Color("ffd08a"))
	e.recog += dt
	e.alert = maxf(e.alert, 0.3 + 0.55 * e.recog / KNOW)
	e.face = lerp_angle(e.face, (g.hero.pos - e.pos).angle(), minf(1.0, dt * 4.0))
	if e.recog < KNOW:
		return false
	e.recog = 0.0
	g._float("Это он, с плаката!", e.pos + Vector2(-80, -100), Color("ff6a5a"))
	g._say("Стражник узнал тебя по плакату. Днём спасает тюбетейка или толпа.", 4.0)
	g.wanted = true
	g.wanted_t = 12.0
	g._set_chase(e)
	return true


# ---------- логово и экран ----------

func objects(g, out: Array) -> void:
	var n := level()
	var next := "" if n >= STEPS.size() else ", ещё плакаты с %d" % STEPS[n]
	out.append({"kind": "bounty", "pos": Vector2(1218, 132), "r": 34.0, "verb": "награда за твою голову: %d" % gold, "info": RANK[n] + next,
		"keep": true, "act": func(): g._lair_say(["Плакатов с твоим лицом нет.", "Плакаты висят по городу. Сорвёшь один, и награда упадёт на пять сотых.", "Плакатов стало больше. Унёс добычу тихо, прибавят вдвое меньше.", "Днём стража узнаёт тебя вблизи. Надень тюбетейку или держись толпы.", "Тебя знает весь город. Днём без тюбетейки не ходи."][n])})


func text() -> String:
	return "Награда за тебя %d" % gold if gold > 0 else ""
