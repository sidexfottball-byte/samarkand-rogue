extends RefCounted
# Своё оружие из частей у наковальни (31.12): --scn --district=city --only=svoe_test
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(what: String, good: bool, more = "") -> void:
	City._say(what, good, more)


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var V = g.Svoe
	var M = g.Mettle.Made
	var B = g.pause.Bench
	var P = B.Own
	# ---- запись вида
	_ok("чистим чужое письмо", V.clean("129x0z") == "120000" and V.clean("12") == "" and V.clean("13201d") == "13201d" and V.clean("абвгде") == V.ZERO, V.clean("129x0z"))
	_ok("вид и работа из одной строки", V.of({"src": "craft:2~120304"}) == "120304" and M.of({"src": "craft:2~120304"}) == 2 and V.of({"src": "craft:2"}) == "" and V.of({"src": "guard"}) == "" and V.of(null) == "" and M.of({"src": "craft:3"}) == 3)
	_ok("что собирают", ["copper_sabre", "sabre", "copper_dagger", "axe", "mace", "spear"].all(func(id): return V.fits(g, id)) and not ["wood_sabre", "stone_axe", "sling", "twin", "my_axe", "blade_sabre", "shamshir"].any(func(id): return V.fits(g, id)))
	# ---- удар: у каждой части своя цена, в пределах материала
	var worst := []
	for id: String in ["dagger", "sabre", "spear", "mace", "axe", "copper_dagger", "copper_sabre", "copper_spear", "copper_mace", "copper_axe"]:
		var base: Dictionary = g.WEAPONS[id]
		var up: String = M._next(g, id)
		for a in 4: for b in 4: for e in 4:
			var code := "%d%d%d000" % [a, b, e]
			var d: Dictionary = V.def(g, id, code)
			var k: float = float(base["cd"]) / float(d["cd"])
			for n in 4:
				var hit: int = g.Mettle.ATK[id] + M.atk(g, id, n, code)
				if up != "" and hit > maxi(int(g.Mettle.ATK[up]), g.Mettle.ATK[id] + 1): worst.append([id, code, n, hit])
				if hit < g.Mettle.ATK[id] * 0.88: worst.append([id, code, "слабо", hit])
			if k > 1.18 or k < 0.8 or d["range"] > base["range"] * 1.2 or d["range"] < base["range"] * 0.88 or d["name"] != base["name"] or d["kind"] != base["kind"]: worst.append([id, code, k])
	_ok("все 640 сборок в пределах", worst.is_empty(), worst.slice(0, 5))
	_ok("обычная сборка бьёт как обычная вещь", ["range", "arc", "cd", "dur", "noise", "dmg"].all(func(k): return is_equal_approx(float(V.def(g, "sabre", V.ZERO)[k]), float(g.WEAPONS["sabre"][k]))) and M.atk(g, "sabre", 0, V.ZERO) == 0)
	_ok("описание не портит общее", not g.WEAPONS["sabre"].has("own"))
	# ---- рисунки: разные, цельные, помещаются
	var seen := {}
	for s: String in V.KIND:
		for i in 4:
			for row in V.ROWS:
				var im: Image = V.art(s, "copper~" + V.put(V.ZERO, row, i))
				seen[hash(im.get_data())] = true
				_ok_quiet(im.get_used_rect().size.x > 20 and im.get_used_rect().size.x < 86, [s, row, i])
	_ok("виды разные", seen.size() == V.KIND.size() * (6 * 3 + 1), seen.size())
	# ---- окно: открыть, выбрать, ковать
	g.mode = "lair"
	g._enter_lair()
	var h = g.hero
	h.inv = []
	h.weapon = null
	for m in ["iron", "wood", "stone", "copper"]: g.Yard.spend(g, {m: g.Yard.have(g, m)})
	B.look["anvil"] = "wood_sabre"
	B.open(g, "anvil", Vector2(640, 480))
	_ok("дереву своего вида нет", P.recipe(g).is_empty())
	B.look["anvil"] = "copper_sabre"
	B.frame(g, P.DOOR.get_center(), {"press": true})
	_ok("страница открылась и без меди", P.on and P.id == "copper_sabre")
	for q in [["blade", 2], ["grip", 2], ["end", 1], ["sign", 2], ["dye", 1], ["wrap", 8]]:
		B.frame(g, P.box(q[0], q[1]).get_center(), {"press": true})
	_ok("выбор запомнен", P.code == "221218" and M.looks["sabre"] == "221218", P.code)
	B.frame(g, P.FORGE.get_center(), {"press": true})
	_ok("без меди не куётся", P.on and g.smithy.work.is_empty() and B.note != "", B.note)
	var r: Dictionary = P.order(g, P.code)
	var raw: Dictionary = P._raw(g)
	_ok("части стоят материала", r["copper"] == raw["copper"] + 1 and r["wood"] == raw["wood"] + 1 and r["stone"] == raw["stone"] + 2, r)
	for m in ["copper", "wood", "stone"]: _give(m, int(r[m]))
	B.frame(g, P.FORGE.get_center(), {"press": true})
	_ok("пошла ковка", not P.on and g.pause.open == "" and g.smithy.work.get("look", "") == "221218", g.smithy.work)
	_ok("в ковке своя картинка", g.smithy.Kovka.title(g) == "Широкая медная сабля" and g.smithy.Kovka.look(g)[0].get_size() == g.Pix.tex("sword@copper~221218").get_size(), g.smithy.Kovka.title(g))
	g.smithy.done(g)
	var it: Dictionary = h.inv[-1]
	_ok("вещь в сумке", it["id"] == "copper_sabre" and V.of(it) == "221218" and g.Tiers.spr(g, it["id"], it) == "sword@copper~221218", it)
	_ok("материал ушёл весь", ["copper", "wood", "stone"].all(func(m): return g.Yard.have(g, m) == 0))
	var e: Dictionary = g.pause.entries(g).filter(func(q): return q["k"] == "weapon")[0]
	_ok("сумка зовёт по-своему", e["name"] == "Широкая медная сабля" and e["spr"] == "sword@copper~221218", e["name"])
	# ---- в руке
	h.inv = []
	h.weapon = it
	h.holster = false
	_ok("в руке свой вид и удар", g._arm_mat() == "copper~221218" and g._weapon_def()["cd"] > g.WEAPONS["copper_sabre"]["cd"] and g.Mettle.look(g) == "221218" and g.Feats.id(g) == "copper_sabre", g._arm_mat())
	it["dur"] = 1
	g._use_weapon()
	g._use_weapon()
	_ok("не ломается, а тупится", h.weapon == it and it["dur"] == 0 and g.Mettle.dull(g) and "затупилось" in g.Mettle.about(g, it["id"], it), it)
	_ok("кузнец наточит", g.Mettle.offer(g, 60.0).get("price", 0) > 0)
	# ---- сохранение
	var d = JSON.parse_string(JSON.stringify(it))
	var kept: Dictionary = g.pause.Coffer._item("weapon", "copper_sabre", d, g)
	_ok("сундук помнит вид", V.of(kept) == "221218" and kept["dur"] == 0, kept)
	M.restore(JSON.parse_string(JSON.stringify(M.data())), g)
	_ok("выбор пережил сохранение", M.looks["sabre"] == "221218")
	M.restore({"looks": {"sabre": "zz", "junk": V.ZERO}}, g)
	_ok("испорченный выбор забыт", M.looks.is_empty(), M.looks)
	# ---- железная сборка
	h.weapon = {"id": "spear", "dur": 50, "max": 50, "src": "craft:0~300000"}
	_ok("железное копьё", g._arm_mat() == "iron~300000" and g.Tiers.spr(g, "spear", h.weapon) == "spear@iron~300000" and V.name_of(g, "spear", h.weapon) == "Крылатое железное копьё", V.name_of(g, "spear", h.weapon))
	h.weapon = {"id": "copper_sabre", "dur": 50, "max": 50, "src": "craft:2"}
	_ok("прежняя кованая без вида", g._arm_mat() == "copper" and g._weapon_def() == g.WEAPONS["copper_sabre"] and g.Mettle.look(g) == "")
	# ---- друг: бросок копья и чужая картинка
	var life = g.net.life
	g.Javelin.out = {"id": "spear", "mat": "copper~123045", "pos": Vector2(10, 20), "dir": Vector2.RIGHT, "t": 0.1, "lift": 10.0, "stuck": "", "swing": false}
	var s := StreamPeerBuffer.new()
	life.write(g, s)
	var got: Dictionary = life.read(g.net.Letter.new(s.data_array))
	_ok("брошенное копьё у друга такое же", got.get("mat", "") == "copper~123045", got)
	g.Javelin.out = {}
	_cards(h, got)
	h.weapon = null
	h.inv = []
	return "svoe ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


# ---------- рисунок и имя (svoe_card.gd, svoe_draw.gd)

static func _cards(h, _got) -> void:
	var V = g.Svoe
	var C = V.Card
	var M = g.Mettle.Made
	var B = g.pause.Bench
	var P = B.Own
	var D = P.Draw
	_ok("имя чистится", C.name_of("  Шер'  ғ\n[b]<x>%s Oʻtkir яяяяяяяяяяяяя") == "Шер‘ ғbxs O‘tkir" and C.name_of("\t\n") == "" and C.name_of("%d") == "d", C.name_of("  Шер'  ғ\n[b]<x>%s Oʻtkir яяяяяяяяяяяяя"))
	# лист вмещает любую сборку, запись точная
	for s: String in V.KIND:
		for a in 4: for b in 4: for e in 4:
			var im: Image = V.art(s, "copper~%d%d%d000" % [a, b, e])
			_ok_quiet(im.get_width() <= C.BOX[s].x and im.get_height() == C.BOX[s].y, ["лист", s, a, b, e, im.get_size()])
		D.open(s, V._bare(s, "iron~221218"), V._bare(s, "iron~221218"))
		var q: Array = C.pack(D.im)
		_ok_quiet(C.unpack(s, q[0], q[1]).get_data() == D.im.get_data() and C.why(s, D.im) == "", ["запись", s])
	var noise := Image.create(83, 26, false, Image.FORMAT_RGBA8)
	for y in range(1, 25): for x in range(1, 82): noise.set_pixel(x, y, Color(randf(), randf(), randf()))
	var nq: Array = C.pack(noise)
	_ok("пёстрый рисунок влезает", nq[0].length() <= 312 and nq[1].length() <= 2158 and C.good(C.book[C.keep("spear", "Ё", noise)], C.keep("spear", "Ё", noise)), [nq[0].length(), nq[1].length()])
	# пустой и мимо руки
	var none := Image.create(64, 30, false, Image.FORMAT_RGBA8)
	var off := none.duplicate()
	off.fill_rect(Rect2i(40, 2, 20, 8), Color.RED)
	_ok("пустой и мимо руки не берём", C.why("sword", none) != "" and C.why("sword", off) != "")
	# кривые карточки
	var key: String = C.keep("sword", "Молния", _sheet("sword"))
	var c: Dictionary = C.book[key]
	_ok("целая карточка годится", C.good(c, key))
	var evil := [{}, null, [1], {"n": 1, "k": "sword", "p": "", "d": ""}, c.merged({"d": "99999999999999999A"}, true), c.merged({"d": c["d"] + "A"}, true), c.merged({"d": c["d"].left(-3)}, true), c.merged({"p": "zzzzzz"}, true), c.merged({"p": c["p"].left(5)}, true),
		c.merged({"k": "gun"}, true), c.merged({"k": "axe"}, true), c.merged({"n": "a\nb"}, true), c.merged({"n": "я".repeat(99)}, true), c.merged({"d": "x".repeat(9999)}, true), c.merged({"d": "1920."}, true)]
	_ok("кривые не берём", not evil.any(func(e): return C.good(e, key) or e is Dictionary and e.has("d") and e["n"] is String and C.good(e, C.key_of(e))))
	# холст: кисть, заливка, ластик, отмена
	D.open("sword", V._bare("sword", "iron~000000"), V._bare("sword", "iron~000000"))
	var at := func(x: int, y: int) -> Vector2: return D.sheet().position + (Vector2(x, y) + Vector2(0.5, 0.5)) * D.zoom()
	var was: PackedByteArray = D.im.get_data()
	D.tool = "pen"
	D.wide = 1
	D.ink = Color("c23a34")
	D.frame(g, at.call(20, 4), {"press": true, "hold": true})
	D.frame(g, at.call(30, 4), {"hold": true})
	D.frame(g, at.call(30, 4), {"release": true})
	_ok("кисть ведёт без дыр", range(20, 31).all(func(x): return D.im.get_pixel(x, 4).is_equal_approx(Color("c23a34"))))
	D.frame(g, at.call(25, 4), {"right": true, "rhold": true})
	D.frame(g, at.call(25, 4), {})
	_ok("ПКМ стирает", D.im.get_pixel(25, 4).a == 0.0)
	D.step(true)
	D.step(true)
	_ok("отмена вернула всё", D.im.get_data() == was and D.next.size() == 2)
	D.step(false)
	_ok("и вперёд", D.im.get_pixel(25, 4).a == 1.0)
	D.frame(g, D.CLEAN.get_center(), {"press": true})
	D.frame(g, D.TOOLS["fill"][0].get_center(), {"press": true})
	D.frame(g, at.call(3, 3), {"press": true})
	_ok("заливка не лезет на край", D.im.get_pixel(1, 1).a == 1.0 and D.im.get_pixel(0, 5).a == 0.0 and D.im.get_pixel(63, 29).a == 0.0)
	# весь путь: назвать, нарисовать, сковать
	B.open(g, "anvil", Vector2(640, 480))
	B.look["anvil"] = "copper_sabre"
	P.open(g)
	P.title = ""
	P.pic = null
	P.frame(g, P.TITLE.get_center(), {"press": true})
	for ch in "Oʻt қилич  %!1":
		var e := InputEventKey.new()
		e.unicode = ch.unicode_at(0)
		e.pressed = true
		P.key(g, e)
	_ok("имя набирается", P.typing and P.title == "O‘t қилич 1", P.title)
	P.frame(g, P.PAINT.get_center(), {"press": true})
	_ok("холст открылся", D.on and not P.typing)
	D.im.fill_rect(Rect2i(20, 10, 30, 4), Color("3458b8"))
	P.frame(g, D.DONE.get_center(), {"press": true})
	_ok("рисунок принят", not D.on and P.pic != null)
	var r: Dictionary = P.order(g, P.code)
	for m in ["copper", "wood", "stone"]: _give(m, int(r.get(m, 0)))
	P.frame(g, P.FORGE.get_center(), {"press": true})
	_ok("куёт под своим именем", g.smithy.work.get("card", "") != "" and g.smithy.Kovka.title(g) == "O‘t қилич 1", g.smithy.work)
	g.smithy.done(g)
	var it: Dictionary = h.inv[-1]
	var pic: String = g.Tiers.spr(g, it["id"], it)
	_ok("в сумке свой рисунок", pic.count("~") == 2 and V.name_of(g, it["id"], it) == "O‘t қилич 1" and it["src"].length() <= 40 and g.Pix.fine(pic).get_pixel(30, 11).is_equal_approx(Color("3458b8")), [pic, it])
	_ok("удар от частей", M.atk(g, it["id"], 0, V.of(it)) == M.atk(g, it["id"], 0, P.code) and V.def(g, it["id"], V.of(it)) == V.def(g, "copper_sabre", P.code))
	# сохранение: карточка едет с вещью, лишние не едут
	var d := {"made": M.data(), "inv": [it]}
	d["made"]["last"] = {}
	var text := JSON.stringify(d)
	C.book = {}
	d = JSON.parse_string(text)
	M.restore(d["made"], g, d)
	_ok("сохранение помнит рисунок и имя", C.book.size() == 1 and g.Tiers.spr(g, it["id"], it) == pic and V.name_of(g, it["id"], it) == "O‘t қилич 1", C.book.keys())
	d["made"]["cards"][C.book.keys()[0]]["d"] = "испорчено"
	C.book = {}
	M.restore(d["made"], g, d)
	_ok("испорченный рисунок: вид из частей", C.book.is_empty() and g.Tiers.spr(g, it["id"], it).count("~") == 1 and V.name_of(g, it["id"], it).ends_with("медная сабля"), g.Tiers.spr(g, it["id"], it))
	C.lost = {}
	# перерисовать готовое
	h.inv = [{"k": "weapon", "id": "axe", "dur": 5, "max": 60, "src": "craft:2~120304"}, {"k": "weapon", "id": "axe", "dur": 9, "max": 40, "src": "craft:1"}]
	h.weapon = null
	B.open(g, "anvil", Vector2(640, 480))
	_ok("перерисовать можно только своё", P.candidates(g).size() == 1)
	var hit: int = g.Mettle.power(g, "axe", h.inv[0])
	B.frame(g, P.DOOR2.get_center(), {"press": true})
	D.im.fill_rect(Rect2i(30, 20, 12, 8), Color("7fb23a"))
	P.title = "Гром"
	B.frame(g, D.DONE.get_center(), {"press": true})
	_ok("перерисовал без выгоды", not P.on and V.name_of(g, "axe", h.inv[0]) == "Гром" and h.inv[0]["dur"] == 5 and h.inv[0]["max"] == 60 and M.of(h.inv[0]) == 2 and V.of(h.inv[0]) == "120304" and g.Mettle.power(g, "axe", h.inv[0]) == hit and "~" in g.Tiers.spr(g, "axe", h.inv[0]), h.inv[0])
	B.close_up()


static func _sheet(s: String) -> Image:
	g.pause.Bench.Own.Draw.open(s, g.Svoe._bare(s, "iron~221218"), g.Svoe._bare(s, "iron~221218"))
	return g.pause.Bench.Own.Draw.im


static func _ok_quiet(good: bool, more) -> void:
	if not good: City._say("рисунок", false, more)


static func _give(m: String, n: int) -> void:
	g.Pouch.pick(g, m, n) if m == "" else g.Pouch._store(g, m, n)
