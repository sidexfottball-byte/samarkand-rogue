extends RefCounted
# Указатели на выходах из районов: куда ведёт улица. Доски стоят у самого прохода, с этой стороны.
# Куда ведёт каждый проход, посчитано по карте улочек (ближайшие места). Менялись lanes.gd или проходы — tools/signs_test.gd скажет.
const TS := 48.0
const Pix := preload("res://pix.gd")
# место -> проход по счёту -> куда
const TO := {
	"village": [["craft"], ["craft"]],
	"craft": [["village"], ["shahizinda"], ["koksaray", "bibi"]],
	"shahizinda": [["bazaar"], ["craft"], ["observatory", "bazaar"]],
	"observatory": [["bazaar", "oldgrave"], ["shahizinda", "bazaar"], ["oldgrave"]],
	"koksaray": [["bibi", "registan"], ["bibi", "registan"]],
	"bibi": [["registan"], ["koksaray", "registan"], ["bazaar", "registan"]],
	"bazaar": [["bibi", "registan"], ["mahalla", "caravan"], ["oldgrave", "observatory"], ["observatory"], ["observatory", "shahizinda"]],
	"oldgrave": [["bazaar"], ["observatory"]],
	"palace": [["gur"]],
	"registan": [["rich"], ["rich", "gur"], ["mahalla"], ["bibi", "koksaray"]],
	"mahalla": [["registan", "rich"], ["caravan", "home"], ["bazaar", "caravan"], ["home"], ["home", "caravan"]],
	"caravan": [["slums"], ["mahalla", "home"]],
	"gur": [["palace"], ["palace"], ["rich", "registan"]],
	"rich": [["gur"], ["home"], ["registan"]],
	"home": [["mahalla", "caravan"], [], [], ["rich"], ["slums", "caravan"]],
	"slums": [["home", "caravan"], ["caravan"]]}
const SHORT := {"village": "Кишлак", "craft": "Мастера", "shahizinda": "Шахи-Зинда", "observatory": "Обсерватория", "koksaray": "Кок-Сарай", "bibi": "Биби-Ханым",
	"bazaar": "Базар", "oldgrave": "Старое кладбище", "palace": "Дворец", "registan": "Регистан", "mahalla": "Махалля", "caravan": "Караван-сарай", "gur": "Гур-Эмир",
	"rich": "Богатый квартал", "home": "Дом", "slums": "Трущобы"}


static func side_of(r: Array) -> Vector2:
	if r[0] < 0 or r[0] + r[2] > 64:
		return Vector2(-1 if r[0] < 0 else 1, 0)
	return Vector2(0, -1 if r[1] < 0 else 1)


static func fill(g, id: String) -> void:
	if not TO.has(id):
		return
	var links: Array = g.town.links_of(id)
	for k in mini(links.size(), TO[id].size()):
		if TO[id][k].is_empty():
			continue
		var r: Array = links[k]
		var side := side_of(r)
		# справа от прохода, если смотреть на выход, и чуть внутрь района
		var want := Vector2(4.6 if side.x < 0 else 59.4, r[1] - 0.2)
		if side.x == 0.0:
			want = Vector2(r[0] + r[2] + 0.7, r[1] + r[3] + 0.9 if side.y < 0 else r[1] - 0.5)
		var spot := preload("res://fest.gd")._free(g, want.x, want.y, 4.0)
		if spot.x < 0.0 or spot.distance_to(want) > 5.0:
			continue
		var p: Dictionary = g._prop("signpost", spot.x, spot.y, g._circ(7), false, "deco")
		p["towns"] = TO[id][k]
		p["side"] = side
		p["draw"] = func(c, q): _draw(g, c, q)
		p["glow"] = func(): return [p["pos"] + Vector2(0, -50), 90.0, 0.35, Color(1.0, 0.85, 0.55)]


static func _draw(g, c: CanvasItem, p: Dictionary) -> void:
	var o: Vector2 = p["pos"]
	var f := ThemeDB.fallback_font
	var n: int = p["towns"].size()
	var tall := 46.0 + n * 25.0
	Pix.shadow(c, o + Vector2(0, -2), 13.0, 0.4)
	c.draw_rect(Rect2(o + Vector2(-5, -tall), Vector2(10, tall)), Color("20192c"))
	c.draw_rect(Rect2(o + Vector2(-3, -tall + 2), Vector2(6, tall - 4)), Color("7a4c28"))
	c.draw_rect(Rect2(o + Vector2(-3, -tall + 2), Vector2(2, tall - 4)), Color("a2703e"))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-8, 0), o + Vector2(-5, -6), o + Vector2(6, -6), o + Vector2(9, 0)]), Color("6f6a70"))
	var side: Vector2 = p["side"]
	for k in n:
		var id: String = p["towns"][k]
		var shut: bool = not g.Road.open(g, id)
		var word: String = SHORT[id]
		var w: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 34.0
		var y := -tall + 6.0 + k * 25.0
		var way := side.x if side.x != 0.0 else 0.0
		# доска остриём туда, куда идти; для «вверх» и «вниз» стрелка нарисована слева
		var x0 := -w * 0.5 + way * w * 0.22
		var a := o + Vector2(x0, y)
		var b := a + Vector2(w, 20)
		var pts := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
		if way > 0.0:
			pts = PackedVector2Array([a, Vector2(b.x - 10, a.y), Vector2(b.x + 2, a.y + 10), Vector2(b.x - 10, b.y), Vector2(a.x, b.y)])
		elif way < 0.0:
			pts = PackedVector2Array([Vector2(a.x + 10, a.y), Vector2(b.x, a.y), b, Vector2(a.x + 10, b.y), Vector2(a.x - 2, a.y + 10)])
		var board := Color("c9a066") if not shut else Color("8d7a62")
		c.draw_colored_polygon(pts, board)
		c.draw_line(Vector2(a.x + 10, a.y + 2), Vector2(b.x - 10, a.y + 2), board.lightened(0.25), 2.0)
		c.draw_line(Vector2(a.x + 10, b.y - 2), Vector2(b.x - 10, b.y - 2), board.darkened(0.22), 2.0)
		var ring := pts.duplicate()
		ring.append(pts[0])
		c.draw_polyline(ring, Color("20192c"), 3.0)
		var ink := Color("2a1712") if not shut else Color("4d4238")
		var tx := a.x + 17.0
		if way == 0.0:
			var m := Vector2(a.x + 13.0, a.y + 10.0)
			for q in [Vector2(-5, 0), Vector2(5, 0)]:
				c.draw_line(m + Vector2(0, side.y * 5.0), m + Vector2(q.x, -side.y * 1.0), ink, 3.0)
			c.draw_line(m + Vector2(0, side.y * 4.0), m + Vector2(0, -side.y * 6.0), ink, 3.0)
			tx = a.x + 25.0
		c.draw_string(f, Vector2(tx, a.y + 15), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)
