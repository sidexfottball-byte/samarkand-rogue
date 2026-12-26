extends RefCounted
# Добыча и огород, чтобы было видно без догадок: что где берут, сколько уже есть и зачем оно нужно.
# Страница «Добыча» на карте (M, потом Q или кнопка), таблички у деревьев и глины, строка про грядки под часами, урожай на свой прилавок и цели.
const TS := 48.0
const Pix := preload("res://pix.gd")
const B := preload("res://blocks.gd")
const Way := preload("res://way.gd")
const TAB := Rect2(898, 74, 152, 30)            # кнопка в шапке карты
const TOP := 172.0
const ROW := 25.2
const SHORT := {"ore": "Руда", "ore_cu": "Руда меди", "coal": "Уголь"}      # столбик узкий
# что: зачем. Где — у материала в estate.gd, у урожая здесь
const RES := ["wood", "clay", "brick", "stone", "ore", "iron", "ore_cu", "copper", "coal"]
const WHY := {
	"wood": "Стройки и оружие на верстаке",
	"clay": "Огород и дом работника. В печи станет кирпичом",
	"brick": "Большая лавка и торговый дом",
	"stone": "Хауз, склад, оружие на верстаке",
	"iron": "Оружие, броня, закалка, механизмы",
	"ore": "Два куска на слиток, мытой руды один",
	"ore_cu": "Плавят в медь, как железную",
	"copper": "Провода, динамо, шпиль, самовар",
	"coal": "Один уголь плавит три слитка",
	"sabzi": "Плов и шурпа. Корзина в лавке",
	"piyoz": "Все блюда на кухне. Корзина в лавке",
	"qovun": "Сытость и вода. Корзина в лавке",
	"poliz": "Дыня и арбуз поят, тыква в самсу. Корзины в лавке",
	"chorva": "Молоко и яйца на кухню, шерсть в лавку",
	"turp": "Растёт быстро. Корзина в лавке",
	"tarvuz": "Напоит и накормит. Корзина в лавке самая дорогая",
	"qovoq": "Самса с тыквой. Лежит дольше всего",
	"uzum": "Перекус. Корзина в лавке",
	"un": "Самса, манты и лагман",
	"meva": "Сытость и вода. Корзины в лавке, из дерева доски"}
const PLACE := {"wood": "Тополя в махалле", "clay": "Берег, мастера", "brick": "Печь, мастера", "stone": "Старое кладбище", "iron": "Горн дома, из руды", "ore": "Подземелье, жилы", "ore_cu": "Подземелье, реже", "copper": "Горн дома, из руды", "coal": "Горн дома, из дерева",
	"sabzi": "Грядка или Базар", "piyoz": "Грядка или Базар", "poliz": "Грядка", "chorva": "Хлев", "uzum": "Своя лоза", "un": "Своё поле или Базар", "meva": "Город и свой сад"}
const NAME := {"sabzi": "Морковь", "piyoz": "Лук", "poliz": "Бахча", "chorva": "Скотина", "uzum": "Виноград", "un": "Мука", "meva": "Фрукты"}
const PIC := {"sabzi": "sabzi", "piyoz": "piyoz", "poliz": "b_tarvuz", "chorva": "b_tuxum", "uzum": "grapes", "meva": "b_olma"}
const BUILD := {"sabzi": "garden", "piyoz": "garden", "poliz": "garden", "uzum": "vines", "un": "field", "chorva": "byre"}
# урожай на своём прилавке: вид → товар
const GOOD := {"sabzi": "h_sabzi", "piyoz": "h_piyoz", "qovun": "h_qovun", "turp": "h_turp", "tarvuz": "h_tarvuz", "qovoq": "h_qovoq", "sut": "h_sut", "tuxum": "h_tuxum", "jun": "h_jun", "uzum": "h_uzum", "olma": "h_olma", "orik": "h_orik", "gilos": "h_gilos", "shaftoli": "h_shaftoli", "anor": "h_anor", "tut": "h_tut"}
const LIST := [
	{"id": "farm:dig", "text": "Добудь материал: сруби тополь", "pay": 20},
	{"id": "farm:land", "text": "Купи землю с лавкой: на ней будет огород", "pay": 30},
	{"id": "farm:garden", "text": "Построй огород: закажи его строителю у своей лавки", "pay": 40},
	{"id": "farm:crop", "text": "Собери первый урожай: посади и поливай каждый день", "pay": 40},
	{"id": "farm:sell", "text": "Продай корзину урожая в своей лавке", "pay": 50},
	{"id": "farm:tree", "text": "Посади дерево: саженцы продаёт садовод на Базаре", "pay": 40},
	{"id": "farm:fruit", "text": "Собери плоды со своего дерева: поливай, пока растёт", "pay": 50}]

static var on := false              # страница открыта
static var did := {}                # dig, crop, sell: сделано хоть раз
static var _hot := -1
static var _near := {}              # что искали недавно: [где, когда]: каждый кадр город не обходим


static func data() -> Dictionary:
	return did


static func restore(d) -> void:
	did = {}
	on = false
	if d is Dictionary:
		for k in ["dig", "crop", "sell", "tree", "fruit"]:
			if bool(d.get(k, false)):
				did[k] = true


static func ids() -> Array:
	return RES + BUILD.keys() + ["meva"]


static func title(id: String) -> String:
	if NAME.has(id):
		return NAME[id]
	var s: String = B.RES[id]
	return s.substr(0, 1).to_upper() + s.substr(1)


static func have(g, id: String) -> int:
	if id == "meva":
		return g.pantry.filter(func(it): return it["id"] in g.Orchard.TREES).size()
	if id == "poliz":
		return g.pantry.filter(func(it): return it["id"] in ["turp", "qovun", "tarvuz", "qovoq"]).size()
	if id == "chorva":
		return g.pantry.filter(func(it): return it["id"] in ["sut", "tuxum", "jun"]).size()
	if id in RES:
		return g.Yard.have(g, id)
	return g.den.have(g, id) if g.INGREDIENTS.has(id) else g.pantry.filter(func(it): return it["id"] == id).size()


# ---------- цели ----------

static func built(g, id: String) -> bool:
	return g.Yard.own(g).any(func(l): return g.Yard.Estate.has(l, id)) or id == "garden" and not g.Stead.beds(g).is_empty()


static func done(g, id: String) -> bool:
	var k := id.get_slice(":", 1)
	if k == "land":
		return not g.Yard.own(g).is_empty()
	return built(g, "garden") if k == "garden" else did.has(k)


# по одной: следующая видна, когда готова прежняя
static func goals(g) -> Array:
	for q in LIST:
		if not q["id"] in g.Goals.paid and not done(g, q["id"]):
			return [q]
	return []


static func spot(g, id: String) -> Vector2:
	if id == "farm:dig":
		return nearest(g, "wood")
	if id == "farm:tree" and g.Orchard.pocket().is_empty():
		return g.Orchard.seller(g)
	return home(g)


# дверь своей лавки, а пока её нет, ближайшая земля на продажу
static func home(g) -> Vector2:
	for lot in g.Yard.own(g):
		for d in g.houses.doors:
			if d["id"] == lot["id"]:
				return d["at"]
	var best: Vector2 = g.town.cell_of("home")["start"] * TS
	var far := INF
	for d in g.houses.doors:
		if d["kind"] == "mine" and g.hero.pos.distance_to(d["at"]) < far:
			far = g.hero.pos.distance_to(d["at"])
			best = d["at"]
	return best


# ---------- куда идти ----------

# ближайшее, где сейчас есть что взять; всё выбрано — то место, где вырастет скорее
static func nearest(g, r: String) -> Vector2:
	var E = g.Yard.Estate
	var back: Vector2 = (Way.off(E.FROM[r][1]) + E.FROM[r][2]) * TS
	if g.town == null or r in ["iron", "ore", "ore_cu", "copper"]:
		return back
	var old: Array = _near.get(r, [])
	if not old.is_empty() and old[2] == g.town and absf(g.time - old[1]) < 0.7:
		return old[0]
	var best := back
	var far := INF
	for p in g.town.props_all:
		var hit: bool = p["name"] == "kiln" if r == "brick" else p.has("node") and g.Works.KIND[p["node"]]["res"] == r
		if not hit or not g.Road.open(g, g.town.cells[p["cell"]]["id"]):
			continue
		var d: float = p["pos"].distance_to(g.hero.pos) + (1e6 * wait(g, p) if p.get("bare", false) else 0.0)
		if d < far:
			far = d
			best = p["pos"]
	_near[r] = [best, g.time, g.town]
	return best


# сколько дней ждать, пока место снова даст материал
static func wait(g, p: Dictionary) -> int:
	return maxi(1, int(g.Works.KIND[p["node"]]["back"]) - (g.day_n - int(g.Works.taken.get(p["nid"], g.day_n))))


# куда вести за этой строкой: {name, at}
static func target(g, id: String) -> Dictionary:
	if id == "coal":
		id = "wood"
	if id in RES:
		return {"name": g.Yard.Estate.FROM[id][3], "at": nearest(g, id)}
	if id == "meva":
		return g.Orchard.where(g)
	if built(g, BUILD[id]) or not g.INGREDIENTS.has(id):
		return {"name": "Земля с лавкой" if g.Yard.own(g).is_empty() else "Твой участок", "at": home(g)}
	return {"name": "Продукты на Базаре", "at": grocer(g)}


static func grocer(g) -> Vector2:
	for p in g.town.cell_of("bazaar").get("props", []):
		if p.get("kind", "") == "grocery":
			return p["pos"]
	return g.town.cell_of("bazaar")["start"] * TS


# значки материала на карте: видны всегда; нужное стройке рисуется крупнее (way.gd)
static func sights(g) -> Array:
	var out := []
	var need := []
	for lot in g.Yard.own(g):
		var left: Dictionary = g.Yard.Estate.left(lot)
		need.append_array(left.keys().filter(func(r): return g.Yard.Estate.mine(g, r) < int(left[r])))
	for r in ["wood", "clay", "brick", "stone"]:
		var s: Dictionary = g.Yard.Estate._spot(r)
		s["what"] = "Нужно твоей стройке" if r in need else "Материал: %s" % B.RES[r]
		s["small"] = not r in need
		out.append(s)
	return out


# ---------- грядки ----------

# {dry, ripe, rot, free}: сколько чего ждёт вора на своей земле
static func beds(g) -> Dictionary:
	var out := {"dry": 0, "ripe": 0, "rot": 0, "free": 0}
	for lot in g.Yard.own(g):
		for k in lot.get("beds", {}):
			if not g.Yard.whole(lot, k):
				continue
			var id: String = lot["blocks"][k][0]
			var b: Dictionary = lot["beds"][k]
			match g._bed_state(b):
				"ripe" when id == "orch": out["ripe"] += int(g.Orchard.ripe(g, b))
				"ripe": out["ripe"] += 1
				"grow" when id == "orch": out["dry"] += int(g.Orchard.dry(g, b))
				"rot": out["rot"] += 1
				"empty": out["free"] += 1 if id == "bed" else 0
				"grow": out["dry"] += 1 if id != "vine" and int(b["watered"]) < g.day_n and not g.Yard.Land.wet(g, lot, k) else 0
	return out


static func line(g) -> String:
	if g.net.swapped or g.foreign or g.lvl.key == "school" or g.Yard.own(g).is_empty() or helped(g):
		return ""
	var n := beds(g)
	var words := []
	if n["ripe"] > 0:
		words.append("собери урожай %d" % n["ripe"])
	if n["dry"] > 0:
		words.append("полей %d" % n["dry"])
	if n["rot"] > 0:
		words.append("выкопай гниль %d" % n["rot"])
	var beasts: Array = g.Herd.line(g)
	return "" if words.is_empty() and beasts.is_empty() else ("Огород: " if beasts.is_empty() else "Хозяйство: ") + ", ".join(words + beasts)


# за огородом смотрит дехканин: напоминать вору незачем
static func helped(g) -> bool:
	return g.Yard.own(g).any(func(l): return g.Yard.has(l, "cot"))


# что сказать у грядки
static func bed_info(g, b: Dictionary, st: String) -> String:
	if st == "empty":
		return g.Garden.info(g, g.seed_pick)
	if st == "rot":
		return "сгнило: два дня без воды"
	var name: String = String(g.CROPS[b["crop"]]["name"])
	if st == "ripe":
		return "%s %s" % [name, "созрел" if b["crop"] in g.Garden.HE else "созрела"]
	var left: int = int(g.CROPS[b["crop"]]["days"]) - int(b["grow"])
	if int(b["watered"]) < g.day_n:
		return "%s сохнет, ещё %s%s" % [name, g._days(left), " · завтра сгниёт" if int(b["dry"]) > 0 else ""]
	return "%s, ещё %s" % [name, g._days(left)]


# ---------- урожай на прилавок ----------

static func crates(g) -> int:
	return g.pantry.filter(func(it): return GOOD.has(it["id"])).size()


# всё из запасов в лавку. Вернёт, сколько корзин
static func sell(g, lot: Dictionary) -> int:
	var goods: Array = lot["shop"]["goods"]
	var n := 0
	for it in g.pantry.duplicate():
		if GOOD.has(it["id"]) and goods.size() < g.Shop.FULL:
			goods.append(g.Shop.ware(g, GOOD[it["id"]], false))
			g.pantry.erase(it)
			n += 1
	if n > 0:
		g._sfx("chest", null, -4.0)
		g._save()
	return n


static func basket(id: String) -> bool:
	return id in GOOD.values()


# ---------- табличка у дерева, глины и камня ----------

static func plate(g, p: Dictionary) -> void:
	if g.hero == null or p["pos"].distance_to(g.hero.pos) > 170.0:
		return
	var d: Dictionary = g.Works.KIND[p["node"]]
	if not p.get("bare", false):
		if p["pos"].distance_to(g.hero.pos) > 74.0:      # вплотную то же самое говорит подсказка ЛКМ
			g.price_tags.append([p["pos"], "%s +%d" % [B.RES[d["res"]], int(d["n"])]])
	elif p["nid"] != "":
		g.price_tags.append([p["pos"] + Vector2(0, -52), "снова через %s" % g._days(wait(g, p))])


# ---------- страница на карте ----------

static func row_at(i: int) -> Rect2:
	return Rect2(234, TOP + i * ROW, 812, ROW - 3.0)


# вернёт: "" — ничего, "stay" — страница забрала ввод, "go" — выбрал, куда идти, карту закрыть
static func input(g, mouse: Vector2, click: bool) -> String:
	var turn: bool = g.inp.get("switch", false) or click and TAB.has_point(mouse)
	if turn:
		on = not on
		g._sfx("ui_move", null, 0.0)
		return "stay"
	if not on:
		return ""
	_hot = -1
	for i in ids().size():
		if row_at(i).has_point(mouse):
			_hot = i
	if not click or _hot < 0:
		return "stay"
	var id: String = ids()[_hot]
	var t := target(g, id)
	Way.used = true
	g.town.mark = ""
	Way.pin = {"key": "res:" + id, "name": t["name"], "at": t["at"]}
	g._sfx("ui_ok", null, 0.0)
	on = false
	return "go"


static func draw_tab(g, c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var lit := TAB.has_point(g.get_viewport().get_mouse_position())
	c.draw_rect(TAB, Color("315d56") if not lit else Color("3f7a70"))
	c.draw_rect(TAB, Color("d9b56a"), false, 2.0)
	c.draw_string(f, TAB.position + Vector2(0, 21), g.Opt.say("Q  Карта" if on else "Q  Добыча"), HORIZONTAL_ALIGNMENT_CENTER, TAB.size.x, 17, Color("fff2cf"))


static func pic(c: CanvasItem, id: String, o: Vector2) -> void:
	if PIC.has(id):
		Pix.spr_center(c, PIC[id], o, 2)
	elif id == "un":
		# миска с горкой муки
		c.draw_circle(o + Vector2(0, -2), 9.0, Color("8a6a44"))
		c.draw_circle(o + Vector2(0, -2), 7.5, Color("fff8e8"))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-13, 0), o + Vector2(13, 0), o + Vector2(7, 11), o + Vector2(-7, 11)]), Color("5a3a20"))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-11, 2), o + Vector2(11, 2), o + Vector2(6, 9), o + Vector2(-6, 9)]), Color("c0824a"))
	else:
		var hue: Color = B.TINT[id]
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -11), o + Vector2(11, 0), o + Vector2(0, 11), o + Vector2(-11, 0)]), hue.darkened(0.5))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -8), o + Vector2(8, 0), o + Vector2(0, 8), o + Vector2(-8, 0)]), hue)


static func draw(g, c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var ink := Color("3b3028")
	var dim := Color("8a5a34")
	for h in [["Что", 272.0], ["Есть", 388.0], ["Где взять", 446.0], ["Зачем", 640.0]]:
		c.draw_string(f, Vector2(h[1], TOP - 8), h[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, dim)
	for i in ids().size():
		var id: String = ids()[i]
		var r := row_at(i)
		var n := have(g, id)
		c.draw_rect(r, Color(0.35, 0.2, 0.1, 0.22 if i == _hot else (0.09 if i % 2 == 0 else 0.04)))
		if i == RES.size():
			c.draw_line(r.position - Vector2(0, 2), Vector2(r.end.x, r.position.y - 2), dim, 2.0)
		pic(c, id, r.position + Vector2(18, 12))
		var y := r.position.y + 18.0
		c.draw_string(f, Vector2(272, y), SHORT.get(id, title(id)), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("5a2a20"))
		c.draw_string(f, Vector2(388, y), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("2f6a4a") if n > 0 else Color("a8352f"))
		var from: String = PLACE[id]
		if BUILD.has(id) and not g.INGREDIENTS.has(id) and not built(g, BUILD[id]):
			from = "Построй: %s" % String(g.Yard.Estate.LIST[BUILD[id]]["name"]).to_lower()
		c.draw_string(f, Vector2(446, y), from, HORIZONTAL_ALIGNMENT_LEFT, 190.0, 15, ink)
		c.draw_string(f, Vector2(640, y), WHY[id], HORIZONTAL_ALIGNMENT_LEFT, 402.0, 15, ink)


static func hint(g) -> String:
	if _hot < 0:
		return g.Opt.say("Щёлкни строку, и стрелка доведёт      Q  карта")
	var id: String = ids()[_hot]
	if BUILD.has(id) and not built(g, BUILD[id]) and not g.INGREDIENTS.has(id):
		return "Сначала купи землю с лавкой у маклера" if g.Yard.own(g).is_empty() else "Сначала закажи у строителя: %s" % String(g.Yard.Estate.LIST[BUILD[id]]["name"]).to_lower()
	return "%s: щёлкни, и стрелка доведёт" % title(id)
