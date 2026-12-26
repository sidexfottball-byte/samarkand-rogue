extends RefCounted
# Карта города: настоящий план всех мест в уменьшенном виде. Дома — выбрать, откуда выйти;
# в городе (M) — посмотреть, где вор, что уже взято и куда поставить метку.

const Town := preload("res://town.gd")
const Lvl := preload("res://level.gd")
const Lanes := preload("res://lanes.gd")
const Convoy := preload("res://convoy.gd")
const K := 1.64                        # точек экрана на плитку
const ORIGIN := Vector2(238, 142)
const INK := Color("3b3028")
const SPACE := {"bazaar": "Базар", "registan": "Регистан", "mahalla": "Махалля", "shahizinda": "Шахи-Зинда", "palace": "Дворец эмира"}
# что там делать, одной строкой
const ABOUT := {
	"home": "Твоя дверь и соседи. Сюда несут добычу.",
	"bazaar": "Ткани, оружие, камни, еда и скот. У каждого ряда своя хитрость.",
	"registan": "Три медресе вокруг площади. Стража глазастая.",
	"mahalla": "Поле, сад и улица. Дом сборщика податей.",
	"shahizinda": "Улица мавзолеев. Плиты под ногами бьют дротиками.",
	"palace": "Дом Зулмат-бека.",
	"koksaray": "Цитадель и темница. Выпусти узника, и он поможет.",
	"gur": "Усыпальница. В склепе под колодцем стоят каменные воины.",
	"bibi": "Стройка. Канаты над охраной и грузы на блоках.",
	"observatory": "Каменная дверь с тремя кругами. А во дворе Семь разбойников: пройди по звёздам.",
	"craft": "Кузница и мельницы. Шум воды глушит шаги, а шлюз её останавливает.",
	"caravan": "Купцы, склад и тюки, в которых можно спрятаться.",
	"rich": "Бек ходит проверять своё золото. Берегись павлинов.",
	"slums": "Стражи нет. Заплати разбойникам или беги по крышам.",
	"village": "Отара ходит прямо во двор старосты.",
	"oldgrave": "Колодец с красным светом ведёт в подземелье.",
}


static func places() -> Array:
	var out := []
	for row in 4:
		for col in 4:
			var id: String = Town.GRID[row][col]
			out.append([id, SPACE[id] if SPACE.has(id) else load("res://places.gd").NAMES[id][0], box(out.size()).get_center()])
	return out


static func box(i: int) -> Rect2:
	var c: Array = Lanes.CELLS[i]
	return Rect2(ORIGIN + Vector2(c[1].position + c[2]) * K, Vector2(64, 44) * K).grow(3)


# мировая точка на карте
static func at(p: Vector2) -> Vector2:
	return ORIGIN + p / 48.0 * K


static func draw(g, c: CanvasItem, list: Array, sel: int, open: Array) -> void:
	var f := ThemeDB.fallback_font
	g.Way.shut = list.map(func(q): return q[0]).filter(func(q): return not g.Road.open(g, q))
	g.Way.extra = g.Yard.Estate.sights(g) + g.Supply.sights(g) + g.Korvon.sight(g) + g.Goals.Kin.sights(g)
	var all := Rect2(ORIGIN, Vector2(Lanes.SIZE) * K)
	c.draw_rect(all.grow(5), Color("6b4a30"))
	c.draw_rect(all, Color("b98d5c"))
	for r in Lanes.LANES:
		c.draw_rect(Rect2(ORIGIN + Vector2(r[0], r[1]) * K, Vector2(r[2], r[3]) * K), Color("ecd29a") if r[4] != "nook" else Color("d8b070"))
	var play: bool = g.mode == "play"
	for i in list.size():
		var id: String = list[i][0]
		var b := box(i)
		var known: bool = id in g.places_seen
		var d: Dictionary = Lvl.map_of(id)
		var o := b.position + Vector2(3, 3)
		var room := Color("f8e8c0") if known else Color("cba36c")
		var rects: Array = d["rooms"] + d["halls"] + Town.links_of(id)
		for r in rects:
			var hue := room
			if known and r.size() > 5:
				if r[5] in d.get("grass", []): hue = Color("a8b872")
				elif r[5] in d.get("soil", []): hue = Color("c9a06a")
			c.draw_rect(Rect2(o + Vector2(r[0], r[1]) * K, Vector2(r[2], r[3]) * K), hue)
		if known:
			for a in d.get("ariks", []):
				c.draw_rect(Rect2(o + Vector2(a[0], a[1]) * K, Vector2(a[2], a[3]) * K), Color("5f9fa8"))
		if id in g.Way.shut:
			g.Road.draw_lock(c, b)
		if i == sel:
			c.draw_rect(b.grow(-1), Color("315d56"), false, 3.0)
		if g.town != null and play and g.town.gone.has(id):
			c.draw_circle(b.end - Vector2(17, 17), 8.0, Color("2f7a4a"))
			c.draw_polyline(PackedVector2Array([b.end - Vector2(21, 17), b.end - Vector2(18, 13), b.end - Vector2(13, 21)]), Color.WHITE, 2.0)
	for i in list.size():
		var id: String = list[i][0]
		var b := box(i)
		var name: String = list[i][1]
		var w := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var mid := b.get_center() + Vector2(0, 4)
		for s in g.Way.in_cell(id):      # значок не закрывает имя
			var o: Vector2 = g.Way.at(s)
			if Rect2(mid.x - w / 2 - 5, mid.y - 13, w + 10, 18).grow(13).has_point(o):
				mid.y = o.y - 20.0
		c.draw_rect(Rect2(mid.x - w / 2 - 5, mid.y - 13, w + 10, 18), Color(0.96, 0.86, 0.64, 0.92))
		c.draw_string(f, Vector2(mid.x - w / 2, mid.y), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	# стоянки каравана
	for id in Convoy.STOPS:
		if not id in g.places_seen or not play:
			continue
		var p := at(Convoy.at(id))
		var lit: bool = g.convoy.here != ""
		if lit and id == list[sel][0]:
			c.draw_circle(p, 13.0, Color("f8e8c0"))
		c.draw_circle(p, 9.0 if lit else 6.5, Color("8a3a24"))
		# верблюжий горб двумя дугами
		var k := 1.0 if lit else 0.7
		c.draw_arc(p + Vector2(-2.5, 1.5) * k, 3.0 * k, PI, TAU, 8, Color("f8e8c0"), 2.0)
		c.draw_arc(p + Vector2(3.0, 1.5) * k, 3.0 * k, PI, TAU, 8, Color("f8e8c0"), 2.0)
	g.Travel.draw(g, c, list)
	g.Under.draw_city(g, c)
	g.Goals.draw_map(g, c)
	g.Way.draw_map(g, c)
	# дом, метка и вор
	var home := ORIGIN + (Vector2(Lanes.CELLS[14][1].position + Lanes.CELLS[14][2]) + Vector2(40, 14)) * K
	c.draw_colored_polygon(PackedVector2Array([home + Vector2(-9, 0), home + Vector2(0, -9), home + Vector2(9, 0)]), Color("a8352f"))
	c.draw_rect(Rect2(home + Vector2(-6, 0), Vector2(12, 7)), Color("a8352f"))
	if play and g.town != null:
		if g.town.mark != "":
			for i in list.size():
				if list[i][0] == g.town.mark:
					var m := box(i).position + Vector2(18, 24)
					c.draw_line(m, m - Vector2(0, 16), INK, 2.0)
					c.draw_colored_polygon(PackedVector2Array([m - Vector2(0, 16), m + Vector2(12, -12), m - Vector2(0, 7)]), Color("d8432f"))
		g.night.draw_map(g, c, at(g.night.spot))
		g.Guide.draw_map(g, c, at)
		var job: Vector2 = g.Dwellers.spot(g)
		if job.x >= 0.0:          # поручение
			var j := at(job)
			c.draw_circle(j, 9.0, Color("f8e8c0"))
			c.draw_circle(j, 7.0, Color("2f6a4a"))
			c.draw_string(f, j + Vector2(-3, 5), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("fff6dc"))
		var me := at(g.hero.pos)
		var beat := 0.5 + 0.5 * sin(g.time * 5.0)
		c.draw_circle(me, 9.0 + 3.0 * beat, Color(0.1, 0.5, 0.55, 0.35))
		c.draw_circle(me, 5.0, Color("fff6dc"))
		c.draw_circle(me, 3.5, Color("0f7a86"))
	# справа: что за место выбрано
	var side := Rect2(all.end.x + 22, all.position.y, 1050 - all.end.x - 22, all.size.y)
	var id: String = list[sel][0]
	var seen: bool = id in g.places_seen
	c.draw_multiline_string(f, side.position + Vector2(0, 24), list[sel][1], HORIZONTAL_ALIGNMENT_LEFT, side.size.x, 23, 2, Color("5a2a20"))
	if id in g.Way.shut:
		c.draw_multiline_string(f, side.position + Vector2(0, 84), g.Road.about(g, id), HORIZONTAL_ALIGNMENT_LEFT, side.size.x, 16, 14, INK)
		return
	c.draw_multiline_string(f, side.position + Vector2(0, 84), (ABOUT[id] + ("\n" + preload("res://caravan.gd").board(g) if id == "caravan" else "\n" + preload("res://koksaray.gd").board(g) if id == "koksaray" else "")), HORIZONTAL_ALIGNMENT_LEFT, side.size.x, 16, 8, INK)
	var y := side.position.y + 232 - 44.0 * maxi(0, g.Way.in_cell(id).size() - 1)
	g.Way.draw_side(c, id, Vector2(side.position.x, y + 92), side.size.x)
	if seen and id != "home":
		var prize := int(g.GOAL_VALUE[id])
		var got: bool = play and g.town != null and g.town.gone.has(id)
		c.draw_string(f, Vector2(side.position.x, y), "Главная добыча", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("8a5a34"))
		c.draw_multiline_string(f, Vector2(side.position.x, y + 22), "%s  %d%s" % [g.DTEXT[id]["goal"], prize, "\nуже у тебя" if got else ""], HORIZONTAL_ALIGNMENT_LEFT, side.size.x, 17, 3, Color("2f6a4a") if got else INK)


static func hint(g, id: String, open: Array) -> String:
	if g.convoy.here != "" and g.mode == "play":
		return g.convoy.hint(g, id)
	if g.mode == "play":
		var s: Dictionary = g.Way.hit(g.get_viewport().get_mouse_position())
		if not s.is_empty():
			return "%s: щёлкни, и стрелка доведёт" % s["name"]
		if id in g.Way.shut:
			return g.Opt.say("Место закрыто стражей      M  закрыть")
		return g.Opt.say("E  снять метку" if g.town.mark == id else "E  поставить метку      M  закрыть")
	if id in g.Way.shut:
		return "Место закрыто стражей"
	if id == "palace" and id in g.places_seen and not (id in open):
		return "Дворец закрыт: нужен свой человек внутри"
	return g.Opt.say("E или щелчок: перейти сюда") if id in open else "Сначала дойди туда пешком, потом ход откроется"
