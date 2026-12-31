extends RefCounted
# Любую комнату логова можно раздвинуть и улучшить. Стройка (B), раздел «Комнаты»: наведи на стену и щёлкни — она отъедет на клетку,
# наведи на комнату и щёлкни — станет ступенью выше: стены, свет и польза. Размер лежит в lot["grown"], ступень в lot["grades"],
# свои комнаты (annex.gd) в lot["mine"]. Рисунок стен ступеней здесь же.
const F := preload("res://fine.gd")
const Art := preload("res://furn_art.gd")
const TS := 48.0
const TOP := 3
const MOST := Vector2i(18, 14)
const FEE := [{"coins": 120, "wood": 6, "brick": 8}, {"coins": 300, "stone": 10, "iron": 3}]
const SIDES := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const NAMES := {"hall": "зал", "kitchen": "кухня", "workshop": "мастерская"}
# что даёт вторая и третья ступень
const GOOD := {
	"hall": ["тайник вмещает ещё 250 монет", "тайник вмещает ещё 500 монет"],
	"kitchen": ["в казане и тандыре выходит на порцию больше", "выходит на две порции больше"],
	"workshop": ["ковать легче: зелёное кольцо шире", "кольцо ещё шире"],
	"bed": ["сон отнимает вдвое меньше сытости и воды", "после сна не хочется ни есть, ни пить"],
	"guest": ["гости оставляют 8 монет каждое утро", "гости оставляют 20 монет каждое утро"],
	"vault": ["тайник вмещает ещё 500 монет", "тайник вмещает ещё 1000 монет"],
	"garden": ["каждое утро зреет плод", "каждое утро зреют два плода"],
	"music": ["еда дома сытнее на 10", "еда дома сытнее на 20"],
	"store": ["запасы лежат на день дольше", "запасы лежат на два дня дольше"],
	"bath": ["чистота держится на 2 дня дольше", "чистота держится на 4 дня дольше"],
	"machine": ["на верстаке выходит на отмычку больше", "на две отмычки больше"],
	"plant": ["точить и чинить можно без железа", "и с каждой плавки на слиток больше"],
	"trophies": ["гости платят за каждую редкость на 2 монеты больше", "гости платят на 4 монеты больше"],
	"boiler": ["на верстаке выходит на 2 кирпича больше", "на 4 кирпича больше"],
}
static var _tex := {}


static func U():
	return load("res://burrow.gd")


# ---------- какие есть комнаты ----------

static func base(id: String) -> Rect2i:
	var u = U()
	match id:
		"hall": return u.ROOM
		"kitchen": return u.HALLS["tiles"][0]
		"workshop": return u.HALLS["planks"][0]
	for r in u.Rooms.LIST:
		if r["id"] == id:
			return r["room"]
	return _rect(u.lot.get("mine", {}).get(id))


static func _rect(a) -> Rect2i:
	return Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3])) if a is Array and a.size() == 4 else Rect2i()


static func rect(id: String) -> Rect2i:
	var g_ = U().lot.get("grown", {}).get(id)
	return _rect(g_) if g_ != null else base(id)


static func grade(id: String) -> int:
	return int(U().lot.get("grades", {}).get(id, 1))


# ступень комнаты, которой нет, — первая. Польза считается от неё
static func plus(id: String) -> int:
	return grade(id) - 1


static func title(id: String) -> String:
	if NAMES.has(id):
		return NAMES[id]
	for r in U().Rooms.LIST:
		if r["id"] == id:
			return r["name"]
	return "своя комната"


static func ids() -> Array:
	var u = U()
	var out := ["hall"]
	if u.halls:
		out.append_array(["kitchen", "workshop"].filter(func(id): return u.Nest.has(id)))
	for r in u.Rooms.LIST:
		if u.Rooms.done(r["id"]):
			out.append(r["id"])
	return out + u.lot.get("mine", {}).keys()


# комната под клеткой или та, чья стена рядом
static func at(c: Vector2i) -> String:
	for far in [0, 1, 2]:
		for id in ids():
			if rect(id).grow(far).has_point(c):
				return id
	return ""


# ---------- сохранение ----------

static func data() -> Dictionary:
	var lot: Dictionary = U().lot
	return {"grown": lot.get("grown", {}), "grades": lot.get("grades", {}), "mine": lot.get("mine", {})}


static func _sound(a) -> bool:
	if not a is Array or a.size() != 4 or not a.all(func(v): return v is float or v is int):
		return false
	var r := _rect(a)
	return r.size.x >= 1 and r.size.y >= 1 and r.size.x <= MOST.x and r.size.y <= MOST.y and U().Furnish._all_open(r)


static func restore(d: Dictionary) -> void:
	var lot: Dictionary = U().lot
	for part in ["mine", "grown", "grades"]:
		lot[part] = {}
	if d.get("mine") is Dictionary:
		for id in d["mine"]:
			if String(id).begins_with("my") and _sound(d["mine"][id]):
				lot["mine"][String(id)] = d["mine"][id].map(func(v): return int(v))
	if d.get("grown") is Dictionary:
		for id in d["grown"]:
			if base(String(id)).has_area() and _sound(d["grown"][id]) and _rect(d["grown"][id]).encloses(base(String(id))):
				lot["grown"][String(id)] = d["grown"][id].map(func(v): return int(v))
	if d.get("grades") is Dictionary:
		for id in d["grades"]:
			if base(String(id)).has_area() and (d["grades"][id] is float or d["grades"][id] is int):
				lot["grades"][String(id)] = clampi(int(d["grades"][id]), 1, TOP)


# вырыл свою комнату мышью: теперь её тоже можно растить
static func mine(r: Rect2i) -> void:
	var lot: Dictionary = U().lot
	if r.size.x < 2 or r.size.y < 2 or ids().any(func(id): return rect(id).intersects(r)):
		return
	if not lot.has("mine"):
		lot["mine"] = {}
	var n := 0
	while lot["mine"].has("my%d" % n):
		n += 1
	lot["mine"]["my%d" % n] = [r.position.x, r.position.y, r.size.x, r.size.y]


# ---------- раздвинуть ----------

static func strip(r: Rect2i, side: Vector2i) -> Rect2i:
	match side:
		Vector2i.LEFT: return Rect2i(r.position.x - 1, r.position.y, 1, r.size.y)
		Vector2i.RIGHT: return Rect2i(r.end.x, r.position.y, 1, r.size.y)
		Vector2i.UP: return Rect2i(r.position.x, r.position.y - 1, r.size.x, 1)
	return Rect2i(r.position.x, r.end.y, r.size.x, 1)


# к какой стене ближе мышь
static func side_at(id: String, p: Vector2) -> Vector2i:
	var r := rect(id)
	var a: Vector2 = U().box(r.position).position
	var b: Vector2 = U().box(r.end - Vector2i.ONE).end
	var far := [p.x - a.x, b.x - p.x, p.y - a.y, b.y - p.y]
	return SIDES[far.find(far.min())]


static func price(id: String, side: Vector2i) -> Dictionary:
	return load("res://annex.gd").price(load("res://annex.gd").cells(strip(rect(id), side)).size())


# "" — можно, иначе почему нет
static func tight(g, id: String, side: Vector2i) -> String:
	var u = U()
	var s := strip(rect(id), side)
	var all := rect(id).merge(s)
	if all.size.x > MOST.x or all.size.y > MOST.y:
		return "Больше свод не удержит"
	for x in range(s.position.x, s.end.x):
		for y in range(s.position.y, s.end.y):
			if not u.RANGE.has_point(Vector2i(x, y)):
				return "Дальше скала"
			if u.PIPE.has_point(Vector2i(x, y)):
				return "Туннель обвалится"
	for o in ids() + u.Rooms.LIST.filter(func(r): return not u.Rooms.done(r["id"])).map(func(r): return r["id"]):
		if o != id and rect(o).grow(1).intersects(s):
			return "За стеной " + title(o)
	var need := price(id, side)
	return "" if g.Yard.can(g, need) else "Не хватает: " + g.Yard.lack(g, need)


static func widen(g, id: String, side: Vector2i) -> bool:
	var u = U()
	var s := strip(rect(id), side)
	var no := tight(g, id, side)
	if no != "":
		g._float(no, u.foot(s.get_center()) + Vector2(-60, -40), Color("ffb07a"))
		g._sfx("ui_back", null, -4.0)
		return false
	g.Yard.spend(g, price(id, side))
	var lot: Dictionary = u.lot
	for x in range(s.position.x, s.end.x):
		for y in range(s.position.y, s.end.y):
			var c := Vector2i(x, y)
			var k: String = u.key(c)
			var up: String = u.key(c + Vector2i.UP)
			if lot["blocks"].has(k) and u.B.LIST[lot["blocks"][k][0]].has("hang") and side == Vector2i.UP and not u.open(c + Vector2i.UP) and not lot["blocks"].has(up):
				lot["blocks"][up] = lot["blocks"][k]       # картина отъезжает вместе со стеной
				lot["blocks"].erase(k)
			elif not u.open(c):
				u.unhang(g, k)
			u.cracks.erase(k)
			lot["dug"][k] = true
			var by: String = u.key(c - side)
			if not lot["floors"].has(k) and lot["floors"].has(by):
				lot["floors"][k] = lot["floors"][by]
			elif not lot["floors"].has(k) and id == "hall":
				lot["floors"][k] = "planks"
			u._spray(u.box(c).get_center(), 3)
	var r := rect(id).merge(s)
	if not lot.has("grown"):
		lot["grown"] = {}
	lot["grown"][id] = [r.position.x, r.position.y, r.size.x, r.size.y]
	u.rebuild()
	g._sfx("crash", null, -4.0)
	g._save()
	return true


# сколько клеток вырыто вместе с комнатами: киркой тут не махали
static func cells() -> int:
	var n := 0
	for id in ids():
		n += rect(id).get_area() - base(id).get_area()
		if String(id).begins_with("my"):
			n += base(id).get_area()
	return n


# ---------- улучшить ----------

static func gives(id: String, lv: int) -> String:
	return GOOD[id][lv - 2] if GOOD.has(id) else ["стены из кирпича и свет", "изразцы и ещё больше света"][lv - 2]


static func poor(g, id: String) -> String:
	if grade(id) >= TOP:
		return "Лучше уже некуда"
	var need: Dictionary = FEE[grade(id) - 1]
	return "" if g.Yard.can(g, need) else "Не хватает: " + g.Yard.lack(g, need)


static func better(g, id: String) -> bool:
	var u = U()
	var mid: Vector2 = u.box(rect(id).get_center()).get_center()
	var no := poor(g, id)
	if no != "":
		g._float(no, mid + Vector2(-60, -40), Color("ffb07a"))
		g._sfx("ui_back", null, -4.0)
		return false
	g.Yard.spend(g, FEE[grade(id) - 1])
	if not u.lot.has("grades"):
		u.lot["grades"] = {}
	u.lot["grades"][id] = grade(id) + 1
	u.rebuild()
	for k in 24:
		u._spray(mid + Vector2(randf_range(-90, 90), randf_range(-70, 40)), 1)
	g._sfx("anvil", null, -4.0)
	g._sfx("good", null, -2.0)
	g.den.pop("%s: ступень %d" % [_cap(title(id)), grade(id)], mid + Vector2(0, -60))
	g._save()
	return true


# утро в логове: гости и зимний сад
static func morning(g) -> void:
	var tip: int = [0, 8, 20][plus("guest")]
	if tip > 0:
		g.bank = maxi(g.bank, mini(g.bank + tip, g._bank_cap()))
	for i in plus("garden"):
		g.pantry.append({"id": ["anor", "olma", "nok"][(g.garden_day + i) % 3], "day": g.garden_day})


# ---------- мышь в стройке ----------

static func input(g, to: Vector2i, what: String) -> void:
	if not g.inp.get("left_click", false):
		return
	var id := at(to)
	if id == "":
		return
	if what == "widen":
		widen(g, id, side_at(id, U().pointer(g)))
	else:
		better(g, id)


static func bill(g, need: Dictionary) -> String:
	return ", ".join(need.keys().map(func(r): return "%s %d" % [g.Yard.B.RES[r], need[r]])) if need.values().any(func(n): return n > 0) else "даром"


static func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


static func words(g, what: String) -> String:
	var id := at(g.Yard.hot)
	if id == "":
		return "Наведи на стену комнаты: она отъедет на клетку" if what == "widen" else "Наведи на комнату"
	var nm := _cap(title(id))
	if what == "widen":
		var side := side_at(id, U().pointer(g))
		var no := tight(g, id, side)
		return "%s: %s" % [nm, no if no != "" and not no.begins_with("Не хватает") else bill(g, price(id, side))]
	if grade(id) >= TOP:
		return "%s: ступень 3, лучше некуда. %s" % [nm, _cap(gives(id, TOP))]
	return "%s, ступень %d: %s, зимой теплее. %s" % [nm, grade(id) + 1, gives(id, grade(id) + 1), _cap(bill(g, FEE[grade(id) - 1]))]


static func draw(g, c: CanvasItem, to: Vector2i, what: String) -> void:
	var u = U()
	var id := at(to)
	if id == "":
		return
	var r := rect(id)
	var px := Rect2(u.box(r.position).position, Vector2(r.size) * TS)
	if what == "grade":
		var ok := poor(g, id) == ""
		var tint := Color("9fe08a") if ok else (Color("ffe08a") if grade(id) >= TOP else Color("ff8a70"))
		c.draw_rect(px, Color(tint, 0.10))
		c.draw_rect(px, tint, false, 3.0)
		for k in TOP:
			_star(c, px.get_center() + Vector2((k - 1) * 40, 0), 13.0, Color("ffd86a") if k < grade(id) else Color(0, 0, 0, 0.45))
		return
	var side := side_at(id, u.pointer(g))
	var no := tight(g, id, side)
	var s := strip(r, side)
	var col := Color("9fe08a") if no == "" else Color("ff8a70")
	c.draw_rect(px, Color(1, 0.95, 0.8, 0.5), false, 2.0)
	var spx := Rect2(u.box(s.position).position, Vector2(s.size) * TS)
	c.draw_rect(spx, Color(col, 0.35))
	c.draw_rect(spx, col, false, 3.0)
	var mid := spx.get_center()      # стрелка наружу
	var v := Vector2(side)
	c.draw_colored_polygon(PackedVector2Array([mid + v * 18, mid - v * 8 + v.orthogonal() * 15, mid - v * 8 - v.orthogonal() * 15]), Color("fff4d8"))


static func _star(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 16:
		pts.append(p + Vector2.from_angle(k * TAU / 16.0 - PI / 2.0) * (r if k % 2 == 0 else r * 0.66))
	c.draw_colored_polygon(pts, Color("2a1a16"))
	for k in 16:
		pts[k] = p + (pts[k] - p) * 0.8
	c.draw_colored_polygon(pts, col)


# ---------- как выглядит ступень ----------

# стена комнаты: вторая ступень — кирпич с поясом, третья — штукатурка с изразцами
static func _wall(lv: int, n: int) -> Texture2D:
	var key := "wall%d%d" % [lv, n]
	if not _tex.has(key):
		var im := Image.create(16, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 16:
				var row := y / 4
				var q := (x + row % 2 * 4) / 8
				var col: Color = Art.BRICK[(q * 5 + row * 3 + n) % 4]
				if y % 4 == 3 or (x + row % 2 * 4) % 8 == 7:
					col = Color("4a2c20")
				if lv >= 3 and y > 10 and y < 27:      # тёплая штукатурка и ниша
					col = Color("d9b98c").darkened(0.05 * int(F.h(x, y, n + 3) > 0.7)).darkened(maxf(0.0, (y - 18) * 0.012))
					var d := Vector2(x - 7.5, minf(0.0, y - 19.0))
					if n == 0 and y < 26 and d.length() < 5.0:
						col = Color("6a4432") if d.length() > 4.0 else Color("8a5a40").darkened(0.12 * (y - 14) / 10.0)
				if y < 2:
					col = Color("c08a54") if y == 0 else Color("3a2116")
				elif lv >= 3 and y in range(4, 11):      # пояс из звёзд
					var a := absi((x % 8) - 4) + absi(y - 7)
					col = Art.IVORY if a == 3 else (F.GOLD if a == 0 else (Art.SKY if a < 3 else Art.BLUE))
				elif lv == 2 and y in [6, 7, 8]:
					col = [Color("d08a58"), Color("e8b880"), Color("d08a58")][y - 6] if (x / 2 + y) % 2 == 0 else Color("7a422c")
				if y >= 27:
					col = Art.BLUE.darkened(0.2 * (y % 2)) if lv >= 3 and y < 30 else Color("5a3424").darkened(0.12 if x % 5 == 0 else 0.0)
				if y == 31:
					col = Color("24140f")
				im.set_pixel(x, y, col)
		_tex[key] = ImageTexture.create_from_image(im)
	return _tex[key]


static func _edge(c: CanvasItem, r: Rect2, side: Vector2i, lv: int) -> void:
	var a: Color = Art.BRICK[2] if lv == 2 else Art.SKY
	var b: Color = Art.BRICK[1] if lv == 2 else Art.BLUE
	if side == Vector2i.DOWN:
		c.draw_rect(Rect2(r.position.x, r.end.y, 48, 18), Color("3d2219"))
		for k in 2:
			c.draw_rect(Rect2(r.position.x + k * 24, r.end.y, 22, 9), a)
			c.draw_rect(Rect2(r.position.x + k * 24 + 3, r.end.y + 10, 18, 5), b)
		return
	var x := r.position.x - 15 if side == Vector2i.LEFT else r.end.x
	c.draw_rect(Rect2(x, r.position.y, 15, 48), Color("3d2219"))
	for k in 2:
		c.draw_rect(Rect2(x + 1.5, r.position.y + k * 24, 12, 22), a if (k + int(r.position.y / 48.0)) % 2 else b)


static func draw_ground(c: CanvasItem, view: Rect2) -> void:
	var u = U()
	for id in ids():
		var lv := grade(id)
		if lv < 2:
			continue
		var r := rect(id)
		for x in range(r.position.x, r.end.x):
			var top := Vector2i(x, r.position.y)
			if view.has_point(u.box(top).position) and not u.open(top + Vector2i.UP):
				var b: Rect2 = u.box(top + Vector2i.UP)
				var t := _wall(lv, posmod(x, 2))
				if id == "hall":            # тут кладка своя, туннель и факелы: только пояс поверху
					if x < 4 or x > 7:
						c.draw_texture_rect_region(t, Rect2(b.position - Vector2(0, 48), Vector2(48, 36)), Rect2(0, 0, 16, 12))
					continue
				if not u.open(top + Vector2i.UP * 2):
					c.draw_texture_rect(t, Rect2(b.position - Vector2(0, 48), Vector2(48, 96)), false)
				else:
					c.draw_texture_rect_region(t, b, Rect2(0, 16, 16, 16))
				c.draw_rect(Rect2(b.position.x, b.end.y, 48, 10), Color(0.05, 0.02, 0.08, 0.3))
			var low := Vector2i(x, r.end.y - 1)
			if view.has_point(u.box(low).position) and not u.open(low + Vector2i.DOWN):
				_edge(c, u.box(low), Vector2i.DOWN, lv)
		for y in range(r.position.y, r.end.y):
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
				var q := Vector2i(r.position.x if side == Vector2i.LEFT else r.end.x - 1, y)
				if view.has_point(u.box(q).position) and not u.open(q + side):
					_edge(c, u.box(q), side, lv)


static func lamps() -> Array:
	var out := []
	for id in ids():
		if grade(id) > 1:
			var r := rect(id)
			var p: Vector2 = U().box(r.position).position + Vector2(r.size) * TS * 0.5
			out.append(Vector4(p.x, p.y, 300.0 + 90.0 * grade(id), 0.5))
	return out
