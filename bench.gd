extends RefCounted
# Верстак: у наковальни, горна, казана и тандыра вещь собирают руками в сетке три на три.
# Слева книга рецептов, справа сетка и то, что выйдет, внизу запасы. Мышь как в Майнкрафте: левая берёт и кладёт всю стопку,
# правая берёт половину и кладёт по одной; ведёшь левой по клеткам — делит поровну, правой — по одной в каждую.
# Щелчок по рецепту раскладывает его сам, ещё щелчок — ещё на одну вещь, Shift — на всё, что есть.
# Клетки держат только метки: материал уходит, когда откуёшь или сваришь (smithy.gd, den.gd), поэтому закрыть окно можно всегда.
const B := preload("res://blocks.gd")
const Art := preload("res://bench_art.gd")
const Estate := preload("res://estate.gd")
const Pix := preload("res://pix.gd")
const Smelt := preload("res://smelt.gd")        # горн: руда и уголь
const Own := preload("res://svoe_page.gd")      # своё оружие из частей
const Joiner := preload("res://joiner.gd")      # верстак: что мастерят руками
const Unlock := preload("res://unlock.gd")      # что уже открыто
# чертежи: i железо, w дерево, s камень, * сама вещь. Лежать могут в любом месте сетки и в обе стороны
const PLANS := {
	"my_pchak": [".i.", ".i.", ".w."],
	"my_axe": ["iiw", "iw.", ".w."],
	"bulat": ["..i", "sii", "iis"],
	"my_mace": [".is", "wii", "w.."],
	"my_spear": [".ii", "wwi", "ww."],
	"kard": [".i.", ".i.", "is."],
	"twin": ["i.i", "i.i", ".w."],
	"claws": ["i.i", "isi", "..."],
	"kisten": ["iii", "w.i", "..."],
	"chekan": ["iii", ".wi", ".w."],
	"flail": ["iii", "wwi", "wwi"],
	# броня: у неё плечи наверху
	"lamellar": ["i.i", "iwi", ".i."],
	"mail": ["i.i", "iii", ".i."],
	"spike": ["s.s", "iii", "iii"],
	"mirror": ["i.i", "isi", "iii"],
	"heavy": ["iwi", "iii", "iii"],
}
const STEPS := [["...", "i*i", "..."], [".i.", "i*i", ".i."], ["iii", ".*.", "iii"]]      # закалка и броня: 2, 4, 6 железа
const LETTER := {"i": "iron", "w": "wood", "s": "stone", "c": "copper"}
const KITCHEN := {"meva": ["Фрукты", "Фрукты: собери с любого дерева, подойдут всякие"], "sut": ["Молоко", "Молоко: подои корову или козу в хлеву"], "tuxum": ["Яйца", "Яйца: собери у кур в хлеву"],
	"qovoq": ["Тыква", "Тыква: вырасти на грядке. Семена меняешь правой кнопкой"]}
const GAP := ["", "", "", "", "", "", "", "", ""]
const TITLES := {"anvil": "НАКОВАЛЬНЯ", "horn": "ГОРН", "kazan": "КАЗАН", "tandir": "ТАНДЫР", "bench": "ВЕРСТАК"}
const BOX := Rect2(90, 54, 1100, 612)
const BOOK := Rect2(112, 128, 372, 516)
const ROW := 46.0
const ROWS := 10
const CELL := 84.0
const GRID := Vector2(540, 134)
const OUT := Rect2(900, 208, 116, 116)
const STOCK := Vector2(516, 472)
const SLOT := 74.0
const IN_ROW := 8

static var kind := ""           # у чего стоим
static var at := Vector2.ZERO
static var grid: Array = GAP.duplicate()
static var num: Array = [0, 0, 0, 0, 0, 0, 0, 0, 0]      # сколько лежит в каждой клетке
static var held := ""             # что в руке
static var held_n := 0          # и сколько
static var spread: Array = []   # клетки, по которым ведут левой: стопка разделится поровну
static var sprinkle := false    # ведут правой: по одной в клетку
static var dragging := false    # несёт, не отпуская кнопку
static var from := Vector2.ZERO
static var last_cell := -1
static var look := {}           # kind -> какой рецепт открыт в книге
static var top := 0
static var wheel := 0
static var note := ""
static var note_t := 0.0
static var t := 0.0


static func open(g, what: String, spot: Vector2) -> bool:
	close_up()
	kind = what
	at = spot
	var list := recipes(g)
	if not list.is_empty() and g.Lesson.want(g, kind) != "":      # на уроке книга открывается на нужном
		look[kind] = list[0]["key"]
	if not list.any(func(r): return r["key"] == look.get(kind, "")):
		look[kind] = "" if list.is_empty() else list[0]["key"]
	for i in list.size():
		if list[i]["key"] == look[kind]:
			top = clampi(i - ROWS / 2, 0, maxi(0, list.size() - ROWS))
	g.pause.open = "craft"
	g._sfx("ui_ok", null, -8.0)
	return true


static func close_up() -> void:
	Own.shut()
	clear()
	_drop()
	dragging = false
	top = 0
	note = ""
	note_t = 0.0
	t = 0.0


# сетка пуста: всё вернулось в запасы
static func clear() -> void:
	grid = GAP.duplicate()
	num = [0, 0, 0, 0, 0, 0, 0, 0, 0]


# из руки в запасы
static func _drop() -> void:
	held = ""
	held_n = 0
	spread = []
	sprinkle = false


static func cnt(i: int) -> int:
	return 0 if grid[i] == "" else maxi(1, num[i])


static func total(id: String) -> int:
	var n := 0
	for i in 9:
		if grid[i] == id:
			n += cnt(i)
	return n


# ---------- что умеем и что есть ----------

# рецепт: key, name, plan (девять клеток), n (сколько выйдет), tip, off (почему нельзя)
static func recipes(g) -> Array:
	var out := []
	match kind:
		"bench":
			return Unlock.shelf(g, Joiner.recipes(g))
		"kazan", "tandir":
			for id in (g.Dishes.POT if kind == "kazan" else g.Dishes.OVEN):
				var r: Dictionary = g.den.RECIPES[id]
				var plan := GAP.duplicate()
				var row := []
				for q in r["need"]:
					for k in int(r["need"][q]):
						row.append(q)
				var spots := [3, 4, 5, 1, 7, 0, 2]
				for i in row.size():
					plan[spots[i]] = row[i]
				var tip: String = g.Dishes.MEALS[id]["use"] if g.Dishes.MEALS.has(id) else "перекус в дорогу"
				out.append({"key": id, "name": String(g.GOODS[id]["name"]), "plan": plan, "n": int(r["count"]), "tip": tip.substr(0, 1).to_upper() + tip.substr(1), "loose": true})
		"anvil":
			for r in g.smithy.todo(g):
				var again: bool = r.has("temper") or r.has("armor")
				var id: String = r["id"]
				var rows: Array = STEPS[int(r["iron"]) / 2 - 1] if again else r.get("plan", PLANS.get(id, []))
				var plan := []
				for line: String in rows:
					for ch in line:
						plan.append(thing(r) if ch == "*" else LETTER.get(ch, ""))
				var nm: String = g.CLOTHES[id]["name"] if r.has("armor") else r.get("name", g.runes.title(g, id))
				out.append({"key": ("+" if again else "") + id, "name": nm, "plan": plan, "n": 1, "tip": r["tip"].substr(0, 1).to_upper() + r["tip"].substr(1), "raw": r,
					"stars": int(r.get("stars", 0)), "off": "Нужен чертёж из Обсерватории" if r.has("secret") and not g.smithy.plan else ""})
			out = out.filter(func(r): return not r["key"].begins_with("+")) + out.filter(func(r): return r["key"].begins_with("+"))      # сперва новое, потом закалка
			out = Unlock.shelf(g, out)      # закрытое до поры: серым или совсем не видно
			var want: String = g.Lesson.want(g, kind)      # нужное уроку стоит первым, искать не надо
			if want != "":
				var mine := func(r): return r["key"] == want or want == "+" and r["key"].begins_with("+")
				out = out.filter(mine) + out.filter(func(r): return not mine.call(r))
		"horn":
			out.append_array(Smelt.recipes(g))
			for q in edges(g):
				var plan := GAP.duplicate()
				plan[4] = q[0]
				plan[7] = "iron" if g.Yard.Burrow.Grow.plus("plant") < 1 else ""      # в хорошем цехе чинят без железа
				out.append({"key": "fix:" + q[0], "name": q[1], "plan": plan, "n": 1, "tip": "Наточить: прочность %d из %d" % [q[2], q[3]], "fix": q[0], "loose": true})
			for id in torn(g):
				var plan := GAP.duplicate()
				plan[4] = "c:" + id
				plan[7] = "iron" if g.Yard.Burrow.Grow.plus("plant") < 1 else ""      # в хорошем цехе чинят без железа
				out.append({"key": "fix:" + id, "name": g.CLOTHES[id]["name"], "plan": plan, "n": 1, "tip": "Залатать: броня станет как новая", "fix": id, "loose": true})
	return out


# метка вещи, которую закаляют: "k:" оружие, "c:" броня
static func thing(r: Dictionary) -> String:
	return ("c:" if r.has("armor") else "k:") + String(r["id"])


# чужое оружие при воре: каждое отдельной вещью
static func junk(g) -> Array:
	var out := []
	var h = g.hero
	if h.weapon != null and not g.runes.mine(g, h.weapon["id"]):
		out.append({"key": "j:-2", "i": -2, "id": h.weapon["id"], "it": h.weapon, "name": g.Svoe.name_of(g, h.weapon["id"], h.weapon)})
	for i in h.inv.size():
		if h.inv[i].get("k", "") == "weapon" and not g.runes.mine(g, h.inv[i]["id"]):
			out.append({"key": "j:%d" % i, "i": i, "id": h.inv[i]["id"], "it": h.inv[i], "name": g.Svoe.name_of(g, h.inv[i]["id"], h.inv[i])})
	return out


# стёршееся оружие: [метка, имя, сколько осталось, сколько было]
static func edges(g) -> Array:
	var out := []
	for w in g.Mettle.blunt(g):
		out.append(["w:" + w, g.WEAPONS[w]["name"], g.Mettle.left(w), g.Mettle.life(w)])
	for q in junk(g):
		var it: Dictionary = g.hero.weapon if q["i"] == -2 else g.hero.inv[q["i"]]
		if int(it.get("dur", 0)) < int(it.get("max", 0)) and not g.Mettle.forged(it):
			out.append([q["key"], q["name"], int(it.get("dur", 0)), int(it["max"])])
	return out


static func torn(g) -> Array:
	return g.CLOTHES.keys().filter(func(id): return id in g.clothes_own and g.Suits.life(id) >= 0.0 and g.Suits.life(id) < 1.0)


# всё, что можно взять в руку у этого места
static func stock(g) -> Array:
	match kind:
		"bench":
			return Joiner.GOODS
		"kazan", "tandir":
			return g.INGREDIENTS.keys() + ["fish"] + KITCHEN.keys()
		"horn":
			return ["ore", "grit", "pure", "ore_cu", "grit_cu", "pure_cu"].filter(func(r): return r == "ore" or g.Yard.have(g, r) > 0) + ["wood", "coal"] + junk(g).map(func(q): return q["key"]) + g.Mettle.blunt(g).map(func(w): return "w:" + w) + torn(g).map(func(id): return "c:" + id) + ["iron"]
	var out := ["iron", "copper", "wood", "stone"]
	for r in g.smithy.todo(g):
		if r.has("temper") or r.has("armor"):
			out.append(thing(r))
	return out


static func have(g, id: String) -> int:
	if ":" in id:
		return 1
	if kind == "bench":
		return Joiner.have(g, id)
	return g.den.have(g, id) if g.INGREDIENTS.has(id) or id == "fish" or KITCHEN.has(id) else g.Yard.have(g, id)


# сколько лежит в запасах: без того, что в сетке и в руке
static func left(g, id: String) -> int:
	return have(g, id) - total(id) - (held_n if held == id else 0)


static func title(g, id: String) -> String:
	if id.begins_with("j:"):
		for q in junk(g):
			if q["key"] == id:
				return q["name"]
		return ""
	if id.begins_with("c:"):
		return g.CLOTHES[id.substr(2)]["name"]
	if id.begins_with("w:"):
		return g.WEAPONS[id.substr(2)]["name"]
	if id.begins_with("k:"):
		return g.runes.title(g, id.substr(2))
	if id == "fish":
		return "Рыба"
	if id == "jun":
		return "Шерсть"
	if KITCHEN.has(id):
		return KITCHEN[id][0]
	if g.INGREDIENTS.has(id):
		return g.INGREDIENTS[id][0]
	var s: String = B.RES[id]
	return s.substr(0, 1).to_upper() + s.substr(1)


static func where(g, id: String) -> String:
	if Joiner.where(id) != "":
		return Joiner.where(id)
	if id == "iron":
		return "Железо: расплавь в горне руду из подземелья или купи у кузнеца"
	if Smelt.Ore.where(id) != "":
		return Smelt.Ore.where(id)
	if Estate.FROM.has(id):
		return "%s: %s" % [title(g, id), String(Estate.FROM[id][0]).to_lower()]
	if id == "fish":
		return "Сазан: поймай у воды. Камень с удочкой есть у мастеров, в Кишлаке и в ущелье Сиаб"
	if KITCHEN.has(id):
		return KITCHEN[id][1]
	if id in ["sabzi", "piyoz"]:
		return "%s: купи на Базаре или вырасти на грядке" % title(g, id)
	return "%s: купи на Базаре" % title(g, id)


# ---------- что сложилось ----------

# прижать рисунок к левому верхнему углу
static func _corner(cells: Array) -> Array:
	var c := cells.duplicate()
	while c != GAP and c[0] == "" and c[1] == "" and c[2] == "":
		c = c.slice(3) + ["", "", ""]
	while c != GAP and c[0] == "" and c[3] == "" and c[6] == "":
		c = [c[1], c[2], "", c[4], c[5], "", c[7], c[8], ""]
	return c


static func _flip(c: Array) -> Array:
	return [c[2], c[1], c[0], c[5], c[4], c[3], c[8], c[7], c[6]]


static func same(cells: Array, r: Dictionary) -> bool:
	if r.get("loose", false):
		var a := cells.duplicate()
		var b: Array = r["plan"].duplicate()
		a.sort()
		b.sort()
		return a == b
	var plan := _corner(r["plan"])
	return _corner(cells) == plan or _corner(_flip(cells)) == plan


static func made(g) -> Dictionary:
	if grid == GAP:
		return {}
	if kind == "horn":
		var hot := _smelted(g)
		if not hot.is_empty():
			return hot
	for r in recipes(g):
		if not r.has("smelt") and same(grid, r):
			return r
	return {}


# горн: сколько руды и топлива положили, столько слитков и выйдет
static func _smelted(g) -> Dictionary:
	var ids := []
	for id in grid:
		if id != "" and not id in ids:
			ids.append(id)
	var what := ""
	var fire := ""
	for id in ids:
		if Smelt.Ore.METAL.has(id) and what == "":
			what = id
		elif id in ["wood", "coal"] and fire == "":
			fire = id
		else:
			return {}
	if fire == "":
		return {}
	var n: int = total(fire) / 2 * 2 if what == "" else Smelt.yields(what, total(what), fire, total(fire))
	if n <= 0 or what == "" and fire != "wood":
		return {}
	for r in recipes(g):
		if r.get("smelt", "") == (what if what != "" else "wood"):
			return r.merged({"n": n, "fire": fire}, true)
	return {}


# на сколько вещей хватит того, что в сетке
static func sets(r: Dictionary) -> int:
	if r.is_empty() or r.has("smelt") or r.has("fix") or kind == "anvil":
		return 1
	var n := 999
	for i in 9:
		if grid[i] != "":
			n = mini(n, cnt(i))
	return n


# почему готовую вещь пока не взять
static func why(g, r: Dictionary) -> String:
	if r.get("off", "") != "":
		return r["off"]
	if int(r.get("stars", 0)) > g.Talents.points:
		return "Мало талантов: нужно %d, есть %d" % [r["stars"], g.Talents.points]
	if r.has("raw") and r["raw"].has("make") and not g.Tiers.room(g, r["raw"]["id"]):
		return "Освободи место в сумке"
	if kind in ["kazan", "tandir"] and not g.pause.fits(g, "food", String(r["key"]), false, int(r["n"]) * sets(r)):
		return "Освободи место в сумке"
	return ""


# взять готовое: дальше молот или черпак. На верстаке щелчок делает одну вещь, all — все, на сколько хватит
static func take(g, all := false) -> bool:
	var r := made(g)
	if r.is_empty():
		return false
	var no := why(g, r)
	if no != "" or grid.any(func(id): return id != "" and left(g, id) < 0):
		say(no if no != "" else "Не хватает материала")
		g._sfx("scrape", null, -6.0)
		return false
	g.Guides.did(g, "craft:" + kind)
	if kind == "bench":
		look[kind] = r["key"]
		var many := sets(r) if all else 1
		var done := 0
		var word := ""
		while done < many:
			word = Joiner.make(g, r, false)
			done += 1
			_use_one()
			var next := made(g)      # бурдюк или топор второй раз не сделать
			if next.get("key", "") != r["key"] or why(g, next) != "":
				break
			r = next
		g._sfx("stick", null, 0.0)
		g._sfx("gear", null, -6.0)
		g._save()
		say(word if done == 1 else "%s: сделал %d" % [r["name"], done * int(r["n"])])
		return true
	if r.has("smelt"):
		look[kind] = r["key"]
		if not Smelt.start(g, r["smelt"], at, r["n"], r["fire"]):
			say("Не хватает руды или дров")
			return false
		return _to_work(g)
	if r.has("fix"):
		clear()
		g.smithy.patch(g, r["fix"])
		say("%s: %s" % [r["name"], "снова острое" if ":" in String(r["fix"]) else "как новая"])
		return true
	look[kind] = r["key"]
	var ok = g.smithy.start(g, r["raw"], at) if kind == "anvil" else g.den.start_cook(g, r["key"], sets(r))
	if not (ok is bool and ok):
		say("Не хватает материала")
		return false
	return _to_work(g)


# одна вещь сделана: из каждой клетки ушло по одной
static func _use_one() -> void:
	for i in 9:
		if grid[i] != "":
			num[i] = cnt(i) - 1
			if num[i] <= 0:
				grid[i] = ""
				num[i] = 0


# окно закрылось, вор встал к огню или к наковальне
static func _to_work(g) -> bool:
	g.pause.open = ""
	close_up()
	g.pause._consume_modal_input(g, true)
	if g.mode == "play":
		g.Stead.stand(g, at)
	else:
		g.Stead.spot = at
		if kind in ["anvil", "horn"]:
			g.den.pos = g.den.Burrow.beside(at, g.den.pos)
		g.den.face = g.den.pos.direction_to(at)
	return true


static func say(s: String) -> void:
	note = s
	note_t = 3.0


# разложить рецепт из запасов на k вещей. false — не хватает и на одну: лежит бледный рисунок
static func lay(g, key: String, k := 1) -> bool:
	for r in recipes(g):
		if r["key"] == key:
			_drop()
			clear()
			if fill(g, r, k) > 0:
				return true
			grid = r["plan"].duplicate()
			return false
	return false


# щелчок по книге. Вернёт, на сколько вещей разложил
static func fill(g, r: Dictionary, k: int) -> int:
	clear()
	var plan: Array = r["plan"]
	var ids := []
	for id in plan:
		if id != "" and not id in ids:
			ids.append(id)
	if r.has("smelt") and r["key"] != "coal":
		var what: String = r["smelt"]
		var fire: String = Smelt.fuel(g)
		k = mini(k, Smelt.yields(what, left(g, what), fire, left(g, fire)))
		if k <= 0:
			return 0
		var spots := range(9).filter(func(i): return plan[i] == what)
		var ore: int = k * int(Smelt.Ore.NEED[what])
		for i in spots:
			grid[i] = what
			num[i] = ore / spots.size()
		grid[plan.find(fire)] = fire
		num[plan.find(fire)] = Smelt.Ore.fuel(fire, k)
		return k
	if r.has("fix") or kind == "anvil":
		k = mini(k, 1)
	for id in ids:
		k = mini(k, left(g, id) / plan.count(id))
	if k <= 0:
		return 0
	grid = plan.duplicate()
	for i in 9:
		num[i] = k if grid[i] != "" else 0
	return k


static func _book(g, r: Dictionary, all: bool) -> void:
	var now := made(g)
	var k := 1
	if now.get("key", "") == r["key"]:
		k += (int(now["n"]) / 2 if r["key"] == "coal" else int(now["n"])) if r.has("smelt") else sets(now)
	look[kind] = r["key"]
	_drop()
	if fill(g, r, 999 if all else k) < k and not all:
		if k > 1:
			fill(g, r, k - 1)
			say("Больше не из чего")
	g._sfx("rustle" if grid != GAP else "ui_move", null, -10.0)


# ---------- мышь ----------

static func cell_box(i: int) -> Rect2:
	return Rect2(GRID + Vector2(i % 3, i / 3) * (CELL + 6.0), Vector2(CELL, CELL))


static func cell_at(p: Vector2) -> int:
	for i in 9:
		if cell_box(i).has_point(p):
			return i
	return -1


static func stock_box(i: int) -> Rect2:
	return Rect2(STOCK + Vector2(i % IN_ROW, i / IN_ROW) * (SLOT + 8.0), Vector2(SLOT, SLOT))


static func stock_at(g, p: Vector2) -> int:
	for i in mini(stock(g).size(), IN_ROW * 2):
		if stock_box(i).has_point(p):
			return i
	return -1


static func row_box(i: int) -> Rect2:
	return Rect2(BOOK.position + Vector2(8, 38 + i * ROW), Vector2(BOOK.size.x - 16, ROW - 4.0))


# положить из руки n штук. Чужое в клетке меняется с рукой местами
static func put(g, i: int, n := 999) -> bool:
	if held == "" or i < 0:
		return false
	n = mini(n, held_n)
	if grid[i] != "" and grid[i] != held:
		var was: String = grid[i]
		var had := cnt(i)
		grid[i] = held
		num[i] = held_n
		held = was
		held_n = had
	else:
		num[i] = cnt(i) + n
		grid[i] = held
		held_n -= n
	g._sfx("rustle", null, -8.0)
	if held_n <= 0:
		_drop()
	return true


static func pick(g, i: int, half := false) -> void:
	var n := cnt(i)
	if n <= 0:
		return
	held = grid[i]
	held_n = (n + 1) / 2 if half else n
	num[i] = n - held_n
	if num[i] <= 0:
		grid[i] = ""
	g._sfx("rustle", null, -10.0)


static func _from_stock(g, id: String, half: bool) -> void:
	var n := left(g, id)
	if n <= 0:
		say(where(g, id) if have(g, id) <= 0 else "Всё уже в сетке")
		return
	held = id
	held_n = (n + 1) / 2 if half else n
	g._sfx("rustle", null, -10.0)


static func _takes(i: int) -> bool:
	return i >= 0 and (grid[i] == "" or grid[i] == held)


# по сколько ляжет в каждую клетку, по которой провели
static func share() -> int:
	return held_n / maxi(1, spread.size())


# кадр окна. ev: press, release, hold — левая; right, rhold — правая; shift. Возвращает false, если окно закрыли
static func frame(g, mouse: Vector2, ev: Dictionary, dt := 0.0) -> bool:
	t += dt
	note_t = maxf(0.0, note_t - dt)
	if Own.on:
		return Own.frame(g, mouse, ev)
	if kind == "anvil" and ev.get("press", false) and Own.DOOR.has_point(mouse) and not Own.recipe(g).is_empty():
		Own.open(g)
		return true
	if kind == "anvil" and ev.get("press", false) and Own.DOOR2.has_point(mouse) and not Own.candidates(g).is_empty():
		Own.again(g, 0)
		return true
	var cell := cell_at(mouse)
	var list := recipes(g)
	if wheel != 0:
		top = clampi(top + wheel, 0, maxi(0, list.size() - ROWS))
		wheel = 0
	if held != "" and left(g, held) < 0:      # запас ушёл мимо окна
		_drop()
	if grid.any(func(id): return id != "" and left(g, id) < 0):
		clear()
	if ev.get("right", false):
		var s := stock_at(g, mouse)
		last_cell = cell
		spread = []
		if held == "":
			if cell >= 0:
				pick(g, cell, true)
			elif s >= 0:
				_from_stock(g, stock(g)[s], true)
		elif cell >= 0:
			sprinkle = _takes(cell)
			put(g, cell, 1)
		elif s >= 0 and stock(g)[s] == held and held_n > 1:
			held_n -= 1                # одну назад
		else:
			_drop()
		return true
	if sprinkle and ev.get("rhold", false):
		if cell != last_cell and held != "" and _takes(cell):
			put(g, cell, 1)
		last_cell = cell
	elif sprinkle:
		sprinkle = false
	if ev.get("press", false):
		last_cell = cell
		from = mouse
		spread = []
		var s := stock_at(g, mouse)
		if cell >= 0:
			if held == "":
				pick(g, cell)
				dragging = held != ""
			elif _takes(cell):
				spread = [cell]        # ляжет, когда отпустит кнопку
			else:
				put(g, cell)
		elif s >= 0:
			var id: String = stock(g)[s]
			var again := held == id
			_drop()
			if not again:
				_from_stock(g, id, false)
				dragging = held != ""
		elif OUT.has_point(mouse):
			take(g, ev.get("shift", false))
			return g.pause.open == "craft"
		else:
			_drop()
			for i in mini(ROWS, list.size() - top):
				if row_box(i).has_point(mouse):
					_book(g, list[top + i], ev.get("shift", false))
			if not BOX.has_point(mouse):
				return false
	elif ev.get("hold", false) and not spread.is_empty() and cell >= 0 and not cell in spread and _takes(cell) and spread.size() < held_n:
		spread.append(cell)
	if ev.get("release", false):
		if dragging:
			dragging = false
			if mouse.distance_to(from) > 8.0:
				if _takes(cell):
					put(g, cell)
				elif cell >= 0:
					put(g, cell)
					_drop()            # что лежало в клетке, вернулось в запасы
				else:
					_drop()            # бросил мимо: вернулось в запасы
		elif not spread.is_empty():
			var each := share()
			for i in spread.duplicate():
				put(g, i, each)
			spread = []
	return true


# ---------- рисование ----------

static func icon(g, c: CanvasItem, id: String, mid: Vector2, s := 2, tint := Color.WHITE) -> void:
	if id.begins_with("c:"):
		Pix.spr_center(c, "c_" + id.substr(2), mid, s + 1)
	elif ":" in id:
		var w: String = id.substr(2)
		var it = null
		if id.begins_with("j:"):
			for q in junk(g):
				if q["key"] == id:
					w = q["id"]
					it = q["it"]
		elif id.begins_with("k:"):
			it = _own_look(g, w)
		_blade(g, c, w, mid, 22.0 * s, it)
	else:
		Art.icon(c, id, mid, s, tint)


# закаляют ту вещь, что при воре: если собрал её сам, на картинке она же
static func _own_look(g, id: String):
	for it in Own.candidates(g):
		if it["id"] == id:
			return it
	return null


static func _blade(g, c: CanvasItem, id: String, mid: Vector2, room: float, it = null) -> void:
	var wid: String = g.KITS[id]["wid"] if g.KITS.has(id) else id
	if not g.WEAPONS.has(wid):
		return
	var tex: Texture2D = Pix.tex(g.Tiers.spr(g, wid, it))
	var k := minf(5.0, room * 1.3 / maxf(1.0, Pix.size_of(tex).x)) * 0.5
	c.draw_set_transform(mid, -PI / 4.0, Vector2(k, k))
	c.draw_texture(tex, -tex.get_size() / 2.0)
	c.draw_set_transform(Vector2.ZERO)


# что выйдет: оружие, броня, блюдо или слиток
static func _result(g, c: CanvasItem, r: Dictionary, mid: Vector2, big: bool) -> void:
	if r.has("raw"):
		if r["raw"].has("armor") or r["raw"].has("suit"):
			Pix.spr_center(c, "c_" + String(r["raw"]["id"]), mid, 4 if big else 2)
		elif String(r["raw"]["id"]).begins_with("tool_"):
			var t: Texture2D = g.Copper.tex(String(r["raw"]["id"]).substr(5))
			var s := t.get_size() * (2.4 if big else 0.95)
			c.draw_set_transform(mid, -PI / 4.0)
			c.draw_texture_rect(t, Rect2(-s * 0.5, s), false)
			c.draw_set_transform(Vector2.ZERO)
		elif String(r["raw"]["id"]).begins_with("picks"):
			g.Picks.icon(c, mid, 6.0 if big else 2.5, g.Picks.level(g) + int(r["raw"]["id"] == "picks_up"))
		else:
			_blade(g, c, r["raw"]["id"], mid, 70.0 if big else 32.0, _own_look(g, r["raw"]["id"]) if r["raw"].has("temper") else null)
	elif r.has("block"):
		var t: Texture2D = B.tex("door:shut" if r["block"] == "door" else r["block"])
		var room := 84.0 if big else 34.0
		var s := t.get_size() * minf(room / t.get_width(), room / t.get_height())
		c.draw_texture_rect(t, Rect2(mid - s * 0.5, s), false)
	elif r.has("oil"):
		g.Oils.Art.icon(c, r["oil"], mid, 7.0 if big else 3.0)
	elif r.has("spr"):
		Pix.spr_center(c, r["spr"], mid, 4 if big else 2)
	elif r.has("icon"):
		Art.icon(c, r["icon"], mid, 3 if big else 1)
	elif r.has("fix") and ":" in String(r["fix"]):
		icon(g, c, r["fix"], mid, 3 if big else 1)
	elif r.has("fix"):
		Pix.spr_center(c, "c_" + String(r["fix"]), mid, 4 if big else 2)
	else:
		Pix.spr_center(c, g.GOODS[r["key"]]["spr"], mid, 5 if big else 2)


static func draw(bag, g, c) -> void:
	var mouse: Vector2 = g.get_viewport().get_mouse_position()
	var list := recipes(g)
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.013, 0.023, 0.03, 0.64))
	bag._inv_bevel(c, BOX.grow(6), 16, Color(0.01, 0.02, 0.02, 0.62), Color(0, 0, 0, 0))
	bag._inv_bevel(c, BOX, 15, bag.PANEL, bag.COPPER)
	bag._inv_bevel(c, BOX.grow(-6), 12, Color.TRANSPARENT, Color("253e43"))
	var head: String = ("РИСУНОК" if Own.Draw.on else "СВОЁ ОРУЖИЕ") if Own.on else TITLES[kind]
	c.draw_string(bag.TitleArt.MOSAIC, Vector2(116, 108), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, bag.IVORY)
	c.draw_string(bag.TitleArt.TILE_INLAY, Vector2(116, 108), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("41948c"))
	bag._inv_label(c, Vector2(1040, 92), "Esc  закрыть", 15, bag.MUTED, 126.0, HORIZONTAL_ALIGNMENT_RIGHT)
	if Own.on:
		Own.draw(bag, g, c, mouse)
		return
	_draw_book(bag, g, c, list, mouse)
	var want := {}
	for r in list:
		if r["key"] == look.get(kind, ""):
			want = r
	# сетка. Пустые клетки показывают чертёж из книги бледно
	var ghost: Array = want["plan"] if not want.is_empty() and (grid == GAP or _fits(want["plan"])) else GAP
	for i in 9:
		var b := cell_box(i)
		var over := b.has_point(mouse)
		bag._inv_bevel(c, b, 5, Color("243e42") if over else bag.SLOT, bag.GLAZE if over else bag.STROKE)
		bag._inv_line(c, b.position + Vector2(8, 5), b.position + Vector2(CELL - 8, 5), Color("294249"))
		var id: String = grid[i]
		var n := cnt(i)
		if i in spread and held != "":      # сюда ляжет доля
			id = held
			n += share()
		if id != "":
			icon(g, c, id, b.get_center(), 2)
			_num(bag, c, b, n)
		elif ghost[i] != "":
			icon(g, c, ghost[i], b.get_center(), 2, Color(1, 1, 1, 0.22))
			if ":" in ghost[i]:
				c.draw_rect(b.grow(-6), Color(bag.SLOT, 0.72))
	var ready := made(g)
	_draw_out(bag, g, c, ready, mouse)
	_draw_page(bag, g, c, want)
	if kind == "anvil" and not Own.recipe(g).is_empty():
		Own.door(bag, g, c, mouse)
	if kind == "anvil" and not Own.candidates(g).is_empty():
		Own.door2(bag, c, mouse)
	# запасы
	var goods := stock(g)
	bag._inv_label(c, STOCK + Vector2(2, -14), "Запасы", 18, bag.IVORY)
	for i in mini(goods.size(), IN_ROW * 2):
		var b := stock_box(i)
		var n := left(g, goods[i])
		var over := b.has_point(mouse)
		bag._inv_bevel(c, b, 4, Color("243e42") if over else bag.SLOT, bag.GLAZE if over else bag.STROKE)
		icon(g, c, goods[i], b.get_center() + Vector2(0, -3), 2, Color(1, 1, 1, 1.0 if n > 0 else 0.25))
		if ":" in goods[i]:
			if n <= 0:
				c.draw_rect(b.grow(-5), Color(bag.SLOT, 0.72))
		else:
			bag._inv_label(c, b.position + Vector2(1, SLOT - 5), str(n), 17, Color("0a1216"), SLOT - 6, HORIZONTAL_ALIGNMENT_RIGHT)
			bag._inv_label(c, b.position + Vector2(0, SLOT - 6), str(n), 17, bag.IVORY if n > 0 else Color("f06954"), SLOT - 6, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_hint(bag, g, c, goods, mouse, ready)
	if held != "":
		icon(g, c, held, mouse + Vector2(6, 6), 2)
		_num(bag, c, Rect2(mouse - Vector2(30, 30), Vector2(72, 72)), held_n - share() * spread.size())


# число в углу стопки
static func _num(bag, c: CanvasItem, b: Rect2, n: int) -> void:
	if n > 1:
		bag._inv_label(c, b.position + Vector2(1, b.size.y - 5), str(n), 18, Color("0a1216"), b.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)
		bag._inv_label(c, b.position + Vector2(0, b.size.y - 6), str(n), 18, bag.IVORY, b.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)


# лежащее в сетке не спорит с чертежом
static func _fits(plan: Array) -> bool:
	for i in 9:
		if grid[i] != "" and grid[i] != plan[i]:
			return false
	return true


static func _enough(g, r: Dictionary) -> bool:
	return r["plan"].all(func(id): return id == "" or have(g, id) >= r["plan"].count(id)) and r.get("off", "") == "" and int(r.get("stars", 0)) <= g.Talents.points


static func _draw_book(bag, g, c, list: Array, mouse: Vector2) -> void:
	bag._inv_bevel(c, BOOK, 6, bag.INSET, bag.STROKE)
	bag._inv_label(c, BOOK.position + Vector2(14, 26), "Книга рецептов", 19, bag.SAND)
	if list.is_empty():
		var none := "Плавить и чинить нечего. Принеси руду или порванную броню." if kind == "horn" else "Всё сковано, закалено и укреплено."
		c.draw_multiline_string(ThemeDB.fallback_font, BOOK.position + Vector2(14, 66), none, HORIZONTAL_ALIGNMENT_LEFT, BOOK.size.x - 28, 17, 4, bag.MUTED)
		return
	for i in mini(ROWS, list.size() - top):
		var r: Dictionary = list[top + i]
		var b := row_box(i)
		var on: bool = r["key"] == look.get(kind, "")
		if on or b.has_point(mouse):
			bag._inv_bevel(c, b, 4, Color("243e42"), bag.GLAZE if on else bag.STROKE)
		_result(g, c, r, b.position + Vector2(26, b.size.y / 2.0), false)
		var ok := _enough(g, r)
		var again: bool = r["key"].begins_with("+")
		bag._inv_label(c, b.position + Vector2(54, 18 if again else 27), r["name"], 17, bag.IVORY if ok else bag.MUTED, b.size.x - 92)
		if again:
			var raw: Dictionary = r["raw"]
			bag._inv_label(c, b.position + Vector2(54, 35), "%s, ступень %d" % ["укрепить" if raw.has("armor") else "закалить", int(raw["iron"]) / 2], 13, bag.SAND, b.size.x - 92)
		if ok:
			c.draw_circle(b.position + Vector2(b.size.x - 18, b.size.y / 2.0), 5.0, Color("6fd08a"))
		elif r.get("off", "") != "":
			bag._inv_label(c, b.position + Vector2(b.size.x - 24, 28), "?", 19, bag.SAND)
	if list.size() > ROWS:
		var track := Rect2(BOOK.end.x - 6, BOOK.position.y + 40, 3, ROWS * ROW)
		c.draw_rect(track, Color("1c3036"))
		c.draw_rect(Rect2(track.position + Vector2(0, track.size.y * top / list.size()), Vector2(3, track.size.y * ROWS / list.size())), bag.SAND)


static func _draw_out(bag, g, c, r: Dictionary, mouse: Vector2) -> void:
	var mid := GRID.y + (CELL * 3 + 12.0) / 2.0
	var tint: Color = bag.SAND if not r.is_empty() else Color("355256")
	c.draw_rect(Rect2(824, mid - 5, 34, 10), tint)
	c.draw_colored_polygon(PackedVector2Array([Vector2(856, mid - 16), Vector2(876, mid), Vector2(856, mid + 16)]), tint)
	var box := OUT
	var over: bool = box.has_point(mouse) and not r.is_empty()
	bag._inv_bevel(c, box, 7, Color("243e42") if over else bag.SLOT, bag.SAND if not r.is_empty() else bag.STROKE)
	if r.is_empty():
		return
	if why(g, r) == "":
		c.draw_rect(box.grow(-5), Color(1.0, 0.8, 0.4, 0.07 + 0.05 * sin(t * 5.0)))
	_result(g, c, r, box.get_center(), true)
	var many := sets(r)
	var out: int = int(r["n"]) * (many if kind != "bench" else 1)
	if out > 1:
		bag._inv_label(c, box.position + Vector2(0, box.size.y - 10), str(out), 22, bag.IVORY, box.size.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)
	var act: String = {"anvil": "Возьми и куй", "horn": "Чини" if r.has("fix") else ("Обжигай" if r["key"] == "coal" else "Плавь"), "kazan": "Возьми и вари", "tandir": "Возьми и пеки", "bench": "Забери"}[kind]
	bag._inv_label(c, Vector2(box.position.x - 20, box.end.y + 24), act, 16, bag.GLAZE, box.size.x + 40, HORIZONTAL_ALIGNMENT_CENTER)
	if kind == "bench" and many > 1:
		bag._inv_label(c, Vector2(box.position.x - 20, box.end.y + 46), "Shift  все %d" % (many * int(r["n"])), 15, bag.SAND, box.size.x + 40, HORIZONTAL_ALIGNMENT_CENTER)


# страница рецепта справа от сетки: что это, чего сколько
static func _draw_page(bag, g, c, r: Dictionary) -> void:
	if r.is_empty():
		return
	var x := 1040.0
	bag._inv_label(c, Vector2(x, 146), r.get("short", r["name"]), 17, bag.IVORY, 136.0)
	c.draw_multiline_string(ThemeDB.fallback_font, Vector2(x, 168), r["tip"], HORIZONTAL_ALIGNMENT_LEFT, 134.0, 13, 5, bag.MUTED)
	var y := 262.0
	var seen := []
	for id in r["plan"]:
		if id == "" or id in seen or ":" in id:
			continue
		seen.append(id)
		var need: int = r["plan"].count(id)
		icon(g, c, id, Vector2(x + 13, y), 1)
		bag._inv_label(c, Vector2(x + 34, y + 6), "%d из %d" % [mini(have(g, id), need), need], 16, bag.IVORY if have(g, id) >= need else Color("f06954"))
		y += 30.0
	if int(r.get("stars", 0)) > 0:
		g.Talents.star(c, Vector2(x + 13, y), 8.0)
		bag._inv_label(c, Vector2(x + 34, y + 6), "%d из %d" % [mini(g.Talents.points, r["stars"]), r["stars"]], 16, bag.IVORY if g.Talents.points >= int(r["stars"]) else Color("f06954"))


# одна строка внизу: что делать или чего не хватает
static func hint(g) -> String:
	if note_t > 0.0:
		return note
	var ready := made(g)
	if not ready.is_empty():
		var no := why(g, ready)
		return no if no != "" else "Готово: возьми %s справа." % ("слиток и плавь" if ready.has("smelt") else "вещь" if kind in ["anvil", "horn", "bench"] else "блюдо")
	for r in recipes(g):
		if r["key"] == look.get(kind, ""):
			if r.get("off", "") != "":
				return r["off"]
			for id in r["plan"]:
				if id != "" and have(g, id) < r["plan"].count(id):
					return where(g, id)
	if held != "":
		return "ЛКМ: положить всё, ПКМ: одну. Веди ЛКМ по клеткам: разделит поровну."
	if grid != GAP:
		return "Подложи дров или угля." if kind == "horn" and grid.any(func(id): return Smelt.Ore.METAL.has(id)) and total("wood") + total("coal") == 0 else "ЛКМ: взять всё, ПКМ: половину. Клади по бледному рисунку."
	return "Щёлкни рецепт: разложит сам. Ещё щелчок: больше. Shift: на всё."


static func _draw_hint(bag, g, c, goods: Array, mouse: Vector2, _ready: Dictionary) -> void:
	bag._inv_label(c, Vector2(516, 652), hint(g), 16, bag.SAND, 650.0)
	var name := ""
	var s := stock_at(g, mouse)
	if s >= 0:
		name = title(g, goods[s])
	elif cell_at(mouse) >= 0:
		name = title(g, grid[cell_at(mouse)]) if grid[cell_at(mouse)] != "" else ""
	if name != "" and held == "":
		var w := ThemeDB.fallback_font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18.0
		var at_ := Vector2(minf(mouse.x + 16, 1270 - w), mouse.y - 34)
		bag._inv_bevel(c, Rect2(at_, Vector2(w, 26)), 4, bag.INSET, bag.SAND)
		bag._inv_label(c, at_ + Vector2(9, 18), name, 15, bag.IVORY)
