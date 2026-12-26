extends RefCounted
# Караван между районами: быстрый путь по городу. У восьми мест стоят два верблюда и караванбаши.
# E открывает карту, на ней выбираешь стоянку, где уже бывал. Дорога стоит монет и времени, ночью вдвое дороже.
# С погоней за спиной или с телом на плечах не берут.
const TS := 48.0
const Mob := preload("res://mob3d.gd")
const Pix := preload("res://pix.gd")
const Caravan := preload("res://caravan.gd")

# стоянка: клетка города, у стены широкой улицы, в стороне от обходов
const STOPS := {
	"village": Vector2(32.0, 19.5), "observatory": Vector2(258.0, 57.5), "koksaray": Vector2(77.0, 120.5), "bazaar": Vector2(195.0, 101.5),
	"registan": Vector2(131.0, 181.5), "caravan": Vector2(280.0, 180.5), "gur": Vector2(67.0, 245.5), "home": Vector2(221.0, 210.5),
}
const FARE := 4                  # за посадку
const PER := 3                   # и за каждые сорок клеток пути
const LEG := 40.0
const HOUR := 50.0               # секунд игры в одном часе на часах

var here := ""                   # с какой стоянки открыта карта; пусто — обычная карта


static func at(id: String) -> Vector2:
	return STOPS[id] * TS


static func legs(a: String, b: String) -> int:
	return maxi(1, int(round(STOPS[a].distance_to(STOPS[b]) / LEG)))


# столько секунд игры пройдёт за эти минуты на часах: ночью и на заре часы идут иначе, чем днём
static func seconds(g, mins: int) -> float:
	var was: float = g.clock
	var from: float = g._clock_hours()
	var sec := 0.0
	while sec < 2000.0:
		sec += 1.0
		g.clock = fposmod(was + sec, g.CYCLE)
		if fposmod(g._clock_hours() - from, 24.0) * 60.0 >= mins:
			break
	g.clock = was
	return sec


static func price(g, a: String, b: String) -> int:
	return (FARE + PER * legs(a, b)) * (1 if g._clock_is_day() else 2)


# сколько минут на часах займёт дорога
static func minutes(a: String, b: String) -> int:
	return 10 + 10 * legs(a, b)


# ---------- стоянка ----------

static func fill(g, id: String) -> void:
	if not STOPS.has(id):
		return
	var s: Vector2 = STOPS[id] - g.build_off
	var load := Caravan.index(g.day_n)
	for side in [-1.0, 1.0]:
		var p: Dictionary = g._prop("camel_load", s.x + side * 1.75, s.y - 0.35, [[Vector2(-10, -8), 18.0], [Vector2(12, -8), 16.0]], false, "deco")
		p["draw"] = func(c, q): _camel(g, c, q, load, side)
	var man: Dictionary = g._prop("convoy", s.x, s.y - 0.25, [[Vector2(0, -4), 12.0]], false, "use", {"label": "Караван: ехать в другой район", "time": 0.0, "stop": id})
	man["use"] = func(gm, q): gm.convoy.ask(gm, q["stop"])
	man["draw"] = func(c, q): _man(g, c, q, load)


static func _camel(g, c: CanvasItem, q: Dictionary, load: int, side: float) -> void:
	Pix.shadow(c, q["pos"] + Vector2(0, -4), 40.0, 0.4)
	if not Mob.draw(c, "camel", "load%d" % load, int(g.time * 4.0 + q["pos"].x), q["pos"], Vector2(-side, 0.0)):
		Pix.spr(c, "camel_load", q["pos"], 3, load, side > 0.0)


# караванбаши и вымпел цвета того каравана, что сегодня в городе
static func _man(g, c: CanvasItem, q: Dictionary, load: int) -> void:
	var p: Vector2 = q["pos"]
	var pole := p + Vector2(26, -6)
	c.draw_rect(Rect2(pole + Vector2(-2, -104), Vector2(4, 104)), Color("4a2f1e"))
	var pts := PackedVector2Array([pole + Vector2(2, -102)])
	for k in 4:
		pts.append(pole + Vector2(12 + k * 10, -101 + sin(g.time * 3.0 + k) * 2.5 + k * 3))
	for k in 4:
		pts.append(pole + Vector2(42 - k * 10, -84 + sin(g.time * 3.0 + 3 - k) * 2.5 - (3 - k) * 2))
	pts.append(pole + Vector2(2, -82))
	c.draw_colored_polygon(pts, Caravan.cloth(load))
	var to: Vector2 = g.hero.pos - p
	Pix.shadow(c, p + Vector2(0, -3), 22.0, 0.5)
	g._spr_rig("elder", to.angle() if to.length() < 260.0 else PI / 2.0, "breathe", int(g.time * 5.0) % 16, p)


# ---------- поездка ----------

# почему не везут прямо сейчас; пусто — можно ехать
func refuse(g) -> String:
	if g.wanted or g.enemies.any(func(e): return not e.dead and not g._is_civ(e) and not e.far and e.state == "chase"):
		return "«За тобой погоня! Иди отсюда, не губи мне караван»"
	if g.hero_drag != null:
		return "«С мёртвым грузом не беру»"
	return ""


func ask(g, id: String) -> void:
	var no := refuse(g)
	if no != "":
		g._say(no, 3.5)
		return
	if not places(g).any(func(x): return x != id):
		g._say("«Сперва дойди куда-нибудь пешком, тогда отвезу»", 4.0)
		return
	g.pause.open_map(g)
	here = id


# стоянки, где вор уже бывал
static func places(g) -> Array:
	return STOPS.keys().filter(func(id): return id in g.places_seen and g.Road.open(g, id))


func hint(g, id: String) -> String:
	if id == here:
		return "Ты здесь. Выбери, куда ехать"
	if not STOPS.has(id):
		return "Караван сюда не ходит"
	if not id in g.places_seen or not g.Road.open(g, id):
		return "Сначала дойди туда пешком"
	var cost := price(g, here, id)
	return g.Opt.say("E  ехать за %d, в пути %d минут") % [cost, minutes(here, id)] if g._means() >= cost else "Просят %d. Не хватает монет" % cost


# true — поехали, карта закрывается
func go(g, id: String) -> bool:
	if id == here or not id in places(g) or refuse(g) != "":
		return false
	var cost := price(g, here, id)
	if g._means() < cost:
		g._sfx("scrape", null, -4.0)
		return false
	var spent := minutes(here, id)
	g._spend(cost)
	here = ""
	var h = g.hero
	h.steal = null
	h.pick = null
	h.kb = Vector2.ZERO
	h.pos = at(id) + Vector2(0, 40)
	h.face = PI / 2.0
	for k in h.pets.size():
		h.pets[k]["pos"] = g.Pets.beside(g, h.pos, k)
	if g.p2 != null:
		g.p2["pos"] = h.pos + Vector2(40, 6)
	if g.friend != null:
		g.friend["pos"] = h.pos + Vector2(-50, 10)
		g.friend["go"] = null
	# вдвоём часы общие: из-за одного седока время не мотаем
	if not g.net.with_friend() and not g.foreign:
		var sec := seconds(g, spent)
		g._tick_clock(sec)
		g._update_hunger(sec * 0.5)
	g.town.tick = 0.0
	g.town.last_at = Vector2(-1e6, -1e6)
	g.town.still_t = 0
	g.town.stream(g, 0.0)
	g.town.ready_now(g)
	g.cam_f = h.pos - Vector2(640, 380)
	g._update_cam(1.0)
	g.blink = 2.6
	g._sfx("camel", null, -2.0)
	g._say("Караван пришёл: %s. Дорога заняла %d минут." % [g.DTEXT[id]["name"], spent], 4.5)
	return true
