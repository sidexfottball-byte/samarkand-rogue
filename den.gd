extends RefCounted
# Логово, с которого вор начинает: комната под землёй, ковёр, под ним деньги, и сундучок. Вход и выход туннелем.
# Всё остальное вор копает и строит вокруг сам (burrow.gd, клавиша B), Салим и писец живут в городе (masters.gd).
# E или ЛКМ у вещи, ПКМ для второго действия. Вещи хозяйства описаны тоже здесь: stove, garden_bed, beast, kit_rack, master.
# Что происходит при нажатии, решают прежние функции game.gd; здесь только комнаты и предметы.

const Pix = preload("res://pix.gd")
const Masonry = preload("res://masonry.gd")
const Art = preload("res://den_art.gd")
const Burrow := preload("res://burrow.gd")
const Bench := preload("res://bench.gd")

# мебель из прежних сохранений: на участке это обычные детали
const DECOR := {"divan": ["бордовый диван", 45], "divan_blue": ["бирюзовый диван", 45], "plant": ["цветок", 15], "lantern": ["фонарь", 20], "cushion": ["подушка", 10], "urn": ["кувшин", 25], "f_kovyor_floor": ["коврик", 40]}
const RECIPES := {"plov": {"need": {"ris": 1, "oil": 1, "gosht": 1, "sabzi": 1, "piyoz": 1}, "count": 2, "name": "плов"}, "samsa": {"need": {"un": 1, "gosht": 1, "piyoz": 1}, "count": 3, "name": "самсу"},
	"shurpa": {"need": {"gosht": 1, "sabzi": 1, "piyoz": 1}, "count": 2, "name": "шурпу"}, "lagman": {"need": {"un": 1, "gosht": 1, "oil": 1, "piyoz": 1}, "count": 2, "name": "лагман"},
	"manty": {"need": {"un": 1, "gosht": 1, "piyoz": 2}, "count": 3, "name": "манты"}, "shashlik": {"need": {"gosht": 2, "piyoz": 1}, "count": 3, "name": "шашлык"},
	"baliq": {"need": {"fish": 1, "oil": 1}, "count": 2, "name": "рыбу"},
	"kompot": {"need": {"meva": 3}, "count": 2, "name": "компот"}, "qsamsa": {"need": {"un": 1, "qovoq": 1, "piyoz": 1}, "count": 3, "name": "самсу с тыквой"},
	"shirguruch": {"need": {"ris": 1, "sut": 2}, "count": 2, "name": "ширгуруч"}, "barak": {"need": {"un": 1, "tuxum": 2, "oil": 1}, "count": 3, "name": "тухум-барак"}}
const Pets := preload("res://pets.gd")
const Mob := preload("res://mob3d.gd")
var pet_pick := 0
var glad := {}               # кого погладили: {id, t}
const FOR_SALE := {"dog": ["щенка", 60], "cat": ["котёнка", 40], "monkey": ["обезьянку", 90], "falcon": ["соколёнка", 110], "donkey": ["осла под груз", 90], "horse": ["вьючного коня", 190]}
const ART := ["lair", 11, 7]      # палитра, ширина и высота пола в клетках
const FLOOR := Rect2(48, 96, 528, 336)
const MOUTH := Vector2(340, 108)  # устье туннеля в северной стене
const START := Vector2(340, 150)
const RUG := Vector2(206, 296)
const TRUNK := Vector2(446, 236)
const RUG_SIZE := Vector2(228, 150)
const DUMMY := Vector2(500, 372)
const PETS_AT := [Vector2(108, 180), Vector2(330, 396), Vector2(250, 182), Vector2(400, 330)]
const CRAWL := 0.7                # столько вор вылезает из туннеля
const SPEED := 230.0
const GOLD := Color("f5cd7f")
var pos := START
var face := Vector2.DOWN
var motion := Vector2.ZERO
var gait := 0.0
var used := false          # вор хоть раз что-то сделал в этот заход (для обучения)
var pops: Array = []       # короткие всплывающие слова
var tex: Texture2D = null
var torches: Array = []
var crawl := 0.0
var leaving := -1.0        # ползёт обратно в туннель
var secret := false         # уходит тайным ходом к мастерам
var hide_pick := 0         # какой клинок или форму прячем под ковёр следующими
var lift := 0.0            # угол ковра отогнут
var cook := {}            # полоска готовки
var view := Vector2(-328, -112)      # откуда смотрит камера в логове



func enter() -> void:
	pos = START
	preload("res://cosy.gd").reset()
	preload("res://tub.gd").reset()
	motion = Vector2.ZERO
	face = Vector2.DOWN
	pops = []
	used = false
	cook = {}
	load("res://smelt.gd").job = {}
	crawl = CRAWL
	Burrow.Nest.enter()
	leaving = -1.0
	view = _look()


func bake() -> void:
	tex = Pix.texture(Pix.bake_room(ART[0], ART[1], ART[2], 4, 0.34))
	torches = []
	for t: Vector2 in Pix.last_torches:
		torches.append(Vector2(t.x + 1.0, 15.0) * 3.0)


# ---------- ходьба ----------

func can_stand(p: Vector2) -> bool:
	return Burrow.can_stand(p)


func walk(from: Vector2, step: Vector2, solids: Array) -> Vector2:
	var p := from
	for axis in [Vector2(step.x, 0), Vector2(0, step.y)]:
		var next: Vector2 = p + axis
		if can_stand(next) and not solids.any(func(r): return r.has_point(next) and not r.has_point(p)):
			p = next
	return p


# куда смотреть: пока логово меньше экрана, оно стоит посередине, а большое едет за вором
func _look(building := false) -> Vector2:
	var a: Rect2 = Burrow.area
	var out := a.get_center() - Vector2(640, 376)
	if a.size.x > 1060.0:
		out.x = clampf(pos.x - 640.0, a.position.x - 110.0, a.end.x - 1170.0)
	if a.size.y > 440.0:
		out.y = clampf(pos.y - 376.0, a.position.y - 170.0, a.end.y - 610.0)
	if building:
		out.y += 96.0          # внизу панель стройки: логово приподнимается над ней
	return out.round()


# при обыске комната слева от вопросов стражи
func cam(g) -> Vector2:
	if not g.Stage.on.is_empty():
		return g.cam_view             # сюжетная сценка ведёт камеру сама
	if g.mode == "play":
		return -g.world.position      # свой участок: те же вещи на карте города (stead.gd)
	return Vector2(-90, -120) if g.inspect != null else view.round()


func mouse(g) -> Vector2:
	return g.world.get_local_mouse_position() if g.mode == "play" else g.get_viewport().get_mouse_position() / g.zoom + cam(g) + g.Lounge.shift


func lights(g, time: float) -> PackedVector4Array:
	var off := cam(g)
	var arr := PackedVector4Array()
	for i in torches.size():
		if Burrow.open(Burrow.at(torches[i] + Vector2(0, 30))) or Burrow.open(Burrow.at(torches[i])):
			continue            # стену под факелом срыли
		arr.append(Vector4(torches[i].x - off.x, torches[i].y + 12.0 - off.y, 330.0, 0.9 + 0.1 * sin(time * 9.0 + float(i) * 2.1)))
	arr.append(Vector4(pos.x - off.x, pos.y - 40.0 - off.y, 260.0, 0.6))
	for spot: Vector2 in [Vector2(200, 300), Vector2(430, 300)]:
		arr.append(Vector4(spot.x - off.x, spot.y - off.y, 340.0, 0.72))
	var far: Array = Burrow.lamps + Burrow.Gears.lamps()
	far.sort_custom(func(a, b): return Vector2(a.x, a.y).distance_to(pos) < Vector2(b.x, b.y).distance_to(pos))
	for v: Vector4 in far.slice(0, 14):
		arr.append(Vector4(v.x - off.x, v.y - off.y, v.z, v.w + 0.06 * sin(time * 8.0 + v.x)))
	return arr


# ---------- предметы ----------

func objects(g) -> Array:
	var out := [_exit(g), _rug(g), _trunk(g),
		{"kind": "lessons", "pos": DUMMY + Burrow.Furnish.move_of("lessons"), "r": 58.0, "verb": "попробовать новое оружие", "info": "шесть новых, всё бесплатно",
			"act": func(): g.school.start(g, true), "keep": true, "alt": "уроки вора", "alt_act": func(): g.school.start(g), "solid": Rect2(DUMMY + Burrow.Furnish.move_of("lessons") + Vector2(-18, -18), Vector2(36, 20))}]
	# пока загона нет, звери живут здесь
	if not g.Stead.has(g, "trough"):
		for i in mini(g.pen.size(), PETS_AT.size()):
			out.append(beast(g, i, PETS_AT[i] + stroll(g, i, 14.0)))
	out.append_array(g.Stead.objects(g, Burrow.lot))
	out.append_array(Burrow.Rooms.doors(g))
	out.append_array(Burrow.Nest.prizes(g))
	out.append_array(Burrow.Gears.Rails.objects(g))
	if g.net.den.on(g):
		g.net.den.objects(g, out)
	return out


# туннель: на дело и домой одной дорогой
func _exit(g) -> Dictionary:
	var o := {"kind": "exit", "pos": MOUTH + Vector2(0, 20), "r": 62.0, "verb": "на дело", "info": "через свою дверь" if g._use_city() else g.DTEXT[g.dest]["name"], "keep": true,
		"act": func(): leaving = 0.0, "alt": "ходы под городом", "alt_key": "M", "alt_act": func(): g.pause.open_map(g)}
	if g._use_city() and g.story.get("hod", false):      # ход, что показал смотритель Гур-Эмира
		o["cover"] = "тайный ход к мастерам"
		o["cover_act"] = func():
			secret = true
			leaving = 0.0
	return o


# под ковром половицы, под половицами тайник: деньги, клинки и форма, там же склад материала
func _rug(g) -> Dictionary:
	var o := {"kind": "rug", "pos": RUG + Burrow.Furnish.move_of("rug"), "r": 74.0, "keep": true, "verb": "спрятать 50", "info": "под ковром монет %d" % g.stash["coins"],
		"act": func(): return g._stash_activate(0), "fail": "Нечего прятать", "alt": "достать 50", "alt_act": func(): return g._stash_activate(1)}
	var things: Array = g._stash_entries().slice(2)
	if not things.is_empty():
		var i := posmod(hide_pick, things.size())
		var e: Dictionary = things[i]
		var name: String = g.BLADES[e["id"]]["name"] if e["type"] == "blade" else g.CLOTHES[e["id"]]["name"]
		o["cover"] = ("достать " if g._stash_has(e["type"], e["id"]) else "спрятать ") + ("клинок" if e["type"] == "blade" else "форму")
		if things.size() > 1:
			o["info"] += " · %s" % name.to_lower()
		o["cover_act"] = func():
			g._stash_activate(i + 2)
			hide_pick += 1
	return o


# сундук логова: склад и ящик для всего. Что несёт вор, кладут сюда мышью (coffer.gd, pouch.gd)
func _trunk(g) -> Dictionary:
	var spot := TRUNK + Burrow.Furnish.move_of("trunk")
	var info: String = g.Pouch.trunk_info(g, Burrow.lot)
	return {"kind": "trunk", "pos": spot, "r": 66.0, "keep": true, "solid": Rect2(spot + Vector2(-30, -22), Vector2(60, 26)),
		"info": info if info != "" else "сюда кладут всё из сумки", "verb": "открыть сундук", "act": func():
			g.pause.Coffer.open(g, Burrow.lot, g.Pouch.TRUNK)
			return true}

# ---------- кухня ----------

func have(g, id: String) -> int:
	var n := int(g.larder.get(id, 0))
	for it in g.pantry:
		if g.Garden.same(g, it["id"], id):
			n += 1
	return n


func can_cook(g, rec: String) -> bool:
	var need: Dictionary = RECIPES[rec]["need"]
	for id in need:
		if have(g, id) < int(need[id]):
			return false
	return true


# x — сколько порций разом
func start_cook(g, rec: String, x := 1):
	if not g.pause.fits(g, "food", rec, false, int(RECIPES[rec].count) * x):
		pop("Освободи место в сумке",pos-Vector2(0,80))
		return
	var need: Dictionary = RECIPES[rec]["need"]
	if not can_cook(g, rec) or need.keys().any(func(id): return have(g, id) < int(need[id]) * x):
		return false
	cook = {"x": x, "rec": rec, "cur": 0, "pos": 0.0, "dir": 1.0, "zone": randf_range(0.35, 0.7), "fails": 0, "flash": 0.0}
	return true


# продукты ушли в дело (удачно или пригорело)
func _spend(g, rec: String) -> void:
	var need: Dictionary = RECIPES[rec]["need"]
	for id in need:
		for k in int(need[id]):
			if int(g.larder.get(id, 0)) > 0:
				g.larder[id] = int(g.larder[id]) - 1
			else:
				for i in g.pantry.size():
					if g.Garden.same(g, g.pantry[i]["id"], id):
						g.pantry.remove_at(i)
						break


func finish_cook(g, ok: bool) -> void:
	var rec: String = cook["rec"]
	var x: int = int(cook.get("x", 1)) if ok else 1      # пригорела только одна порция
	cook = {}
	for i in x:
		_spend(g, rec)
	if not ok:
		pop("Пригорело!", pos + Vector2(0, -110))
		g._sfx("scrape", null, 0.0)
		g._save()
		return
	var made := 0
	for k in (int(RECIPES[rec]["count"]) + Burrow.Grow.plus("kitchen")) * x:
		if g.pause.store_food(g, rec, false):
			made += 1
	pop("Готово: %d.  X съесть" % made if made > 0 else "Сумка полна", pos + Vector2(0, -110))
	if made > 0:
		for i in x:
			g.Goals.Kin.count(g, "cook")
			g.Skills.add(g, g.Skills.COOK)
		g.Meals.fresh(g, g.hero.inv[-1])
	g._sfx("good", null, 0.0)
	g._save()


func _tick_cook(g, dt: float) -> void:
	if g.inp["move"].length() > 0.1:
		cook = {}
		return
	cook["pos"] += cook["dir"] * dt * 0.9
	if cook["pos"] > 1.0 or cook["pos"] < 0.0:
		cook["pos"] = clampf(cook["pos"], 0.0, 1.0)
		cook["dir"] = -cook["dir"]
	cook["flash"] = maxf(0.0, cook["flash"] - dt)
	if not g.inp["interact"] and not g.inp.get("left_click",false):
		return
	if absf(cook["pos"] - cook["zone"]) < 0.09:
		cook["cur"] += 1
		cook["flash"] = 0.2
		cook["zone"] = randf_range(0.15, 0.85)
		g._sfx("pin", null, 0.0)
		if cook["cur"] >= 3:
			finish_cook(g, true)
	else:
		cook["fails"] += 1
		g._sfx("scrape", null, 0.0)
		if cook["fails"] >= 2:
			finish_cook(g, false)


# казан (pot) или тандыр: E открывает сетку (bench.gd)
func stove(g, at: Vector2, pot: bool) -> Dictionary:
	return {"kind": "kazan" if pot else "tandir", "pos": at, "r": 70.0, "verb": "готовить" if pot else "печь", "info": "плов, шурпа, лагман, манты" if pot else "самса и шашлык",
		"act": func(): return Bench.open(g, "kazan" if pot else "tandir", at)}


# оружие на своём участке или у оружейника: всё одной стойкой
func kit_rack(g, at: Vector2) -> Dictionary:
	var list: Array = g.KIT_ORDER.filter(func(id): return (id in g.kits_own or not g.KITS[id].has("forged")) and not (id == "sling" and g.Crew.gone(g)))
	var id: String = list[posmod(rack_pick, list.size())]
	var kd: Dictionary = g.KITS[id]
	var own: bool = id in g.kits_own
	return {"kind": "kit", "id": id, "pos": at, "r": 78.0, "keep": true, "price": -1 if own else int(kd["cost"]),
		"info": (g.Mettle.about(g, kd["wid"]) if own else g.Mettle.fresh(g, kd["wid"], true)) + (" · сейчас в руке" if g.kit == id else (" · " + String(kd["desc"]) if not own else "")), "verb": ("взять" if own else "купить") + ": " + String(kd["name"]).to_lower(),
		"act": func(): return g._arms_act(g.KIT_ORDER.find(id)), "done": "С собой", "alt": "другое", "alt_act": func(): rack_pick += 1}


# броня и одежда одной стойкой: новая броня по правилам suits.gd, остальное как раньше
var cloth_pick := 0
func cloth_rack(g, at: Vector2) -> Dictionary:
	var list: Array = g.CLOTHES.keys().filter(func(q): return q in g.clothes_own or int(g.CLOTHES[q]["price"]) >= 0)
	var id: String = list[posmod(cloth_pick, list.size())]
	var cd: Dictionary = g.CLOTHES[id]
	var own: bool = id in g.clothes_own
	var worn: bool = g._wearing(id)
	var o := {"kind": "cloth", "id": id, "worn": worn, "info": String(cd.get("short", cd["use"])), "price": -1 if own else int(cd["price"]),
		"verb": ("снять: " if worn else "надеть: ") + String(cd["name"]).to_lower() if own else "купить: " + String(cd["name"]).to_lower(),
		"act": func(): return g._cloth_activate(id), "keep": true}
	if id in g.Suits.NEW:
		g.Suits.pick = id
		o = g.Suits.object(g)
		o["kind"] = "cloth"
		o["id"] = id
	o.erase("solid")
	o["pos"] = at
	if g.Talents.lv(id) > 0:
		o["info"] = "крепость %d · %s" % [g.Talents.lv(id), o["info"]]
	o["alt"] = "другое"
	o["alt_act"] = func(): cloth_pick += 1
	if g.dress.owned(g).size() > 1:
		o["cover"] = "другой наряд"
		o["cover_act"] = func(): g.dress.turn(g, 1)
	return o


# стол мастера: древо навыков (skills.gd). На столе лежит то, что можно взять прямо сейчас
func master(g, at: Vector2) -> Dictionary:
	var free: Array = g.UPGRADES.filter(func(u): return g.Skills.why(g, u["id"]) == "")
	var n: int = g.Talents.points
	return {"kind": "upgrade", "id": free[0]["id"] if not free.is_empty() else "quiet", "pos": at, "r": 78.0, "verb": "древо навыков", "ready": not free.is_empty(),
		"info": "уровень %d · %d %s" % [g.Skills.level, n, g.Talents.word(n)], "act": func(): return load("res://station.gd").show(g, 0), "keep": true}


var rack_pick := 0


func next_seed(g) -> void:
	g.seed_pick = g.Garden.next(g.seed_pick)


# грядка в логове или на своём участке
func garden_bed(g, b: Dictionary, at: Vector2) -> Dictionary:
	var st: String = g._bed_state(b)
	var o := {"kind": "bed_plot", "pos": at, "r": 58.0, "state": st, "dry": int(b["watered"]) < g.day_n,
		"crop": b["crop"], "grow": b["grow"], "act": func(): return g._bed_act(b)}
	match st:
		"empty":
			o["verb"] = "посадить: " + String(g.CROPS[g.seed_pick]["name"]).to_lower() + ("" if g.mode == "lair" or g.Farm.in_season(g, g.seed_pick) else " (не сезон)")
			o["price"] = g.Garden.cost(g, g.seed_pick)
			o["done"] = "Посажено"
		"grow":
			o["verb"] = "полить" if o["dry"] else "растёт"
			o["done"] = "Полито"
			o["fail"] = "Уже полито"
		"ripe":
			o["verb"] = "собрать"
			o["done"] = "Собрано"
		"rot":
			o["verb"] = "выкопать"
			o["done"] = "Чисто"
	o["info"] = g.Supply.bed_info(g, b, st)
	return o


# кого можно купить
func pet_shop(g, at: Vector2) -> Dictionary:
	var keys: Array = FOR_SALE.keys()
	var sale: String = keys[pet_pick % keys.size()]
	return {"kind": "petshop", "id": sale, "pos": at, "r": 64.0,
		"verb": "купить " + String(FOR_SALE[sale][0]), "price": int(FOR_SALE[sale][1]),
		"act": func():
			if g.bank < int(FOR_SALE[sale][1]) or g.pen.size() >= g._pen_cap():
				return false
			g.bank -= int(FOR_SALE[sale][1])
			g.pen.append({"kind": sale, "owner": "", "hid": -1, "lv": 1, "own": true, "with": not sale in ["dog", "cat", "monkey", "falcon"] or g.pen.filter(func(x): return x.get("with", false) and Pets.fighter(x)).size() < Pets.TEAM})
			g._save()
			return true,
		"fail": "Некуда: нужен загон", "alt": "другой", "alt_act": func(): pet_pick += 1}


# зверь в загоне: погладить, научить, взять с собой, продать
func beast(g, i: int, at: Vector2) -> Dictionary:
	var a: Dictionary = g.pen[i]
	var an: Dictionary = g.ANIMALS[a["kind"]]
	var own: bool = a.get("own", false)
	var fights: bool = Pets.fighter(a)
	var fee: int = Pets.cost(a) if fights else 0
	var o := {"kind": "animal", "id": a["kind"], "pos": at, "r": 66.0, "verb": "учить " + String(Pets.STATS[a["kind"]]["learn"][Pets.lv(a) - 1]) if fee > 0 else "погладить",
		"info": (Pets.title(a) if fights else String(an["name"])) + (" · идёт с тобой" if a.get("with", false) else ""), "lv": Pets.lv(a),
		"with": a.get("with", false), "price": fee if fee > 0 else -1,
		"act": func():
			if fee > 0 and not Pets.teach(g, a):
				return false
			glad = {"id": i, "t": g.time, "at": at}
			face = pos.direction_to(at)
			hearts(at)
			g._sfx("coin", null, -6.0)
			return true,
		"alt": "оставить" if a.get("with", false) else "взять с собой", "alt_act": func():
			if not a.get("with", false) and Pets.fighter(a) and g.pen.filter(func(x): return x.get("with", false) and Pets.fighter(x)).size() >= Pets.TEAM:
				pop("С тобой дерутся только двое", at + Vector2(-70, -136))
				return
			a["with"] = not a.get("with", false)
			g._save(),
		"glad": glad.get("id", -1) == i and g.time - float(glad.get("t", -9.0)) < 1.6, "n": i,
		"sell": func(): g._pen_sell(i), "sell_price": int(an["price"]) if not g.Yard.Market.shop(g).is_empty() else 0, "sale_item": a}
	if not own and int(a["hid"]) == 0:
		o["cover"] = an["cover"]
		o["cover_act"] = func(): g._pen_hide_mark(i)
	return o


# мелкие гуляют туда-сюда, крупные и птица стоят: иначе едут по полу, не шагая
func stroll(g, i: int, far: float) -> Vector2:
	if i >= g.pen.size() or not g.pen[i]["kind"] in ["dog", "cat", "monkey"] or not g._clock_is_day():
		return Vector2.ZERO
	var u := sin(g.time * 0.7 + i * 2.0)
	return Vector2(u * far, 0)


func hearts(at: Vector2) -> void:
	for k in 3:
		pops.append({"text": "♥", "pos": at + Vector2(-24 + k * 24, -60 - k * 10), "t": 1.0 + 0.2 * k})


func nearest(list: Array) -> Dictionary:
	var best := {}
	var bd := 1.0
	for o in list:
		var r: float = o.get("r", 0.0)
		if r <= 0.0:
			continue
		var d: float = pos.distance_to(o.get("near", o["pos"])) / r
		if o["kind"] == "door":
			d *= 0.8            # у закрытой двери важнее дверь, а не оружие рядом
		if d < bd:
			bd = d
			best = o
	return best


func pop(text: String, at: Vector2) -> void:
	pops = [{"text": load("res://options.gd").say(text), "pos": at, "t": 1.4}]


func use(g, o: Dictionary, alt: bool = false) -> void:
	var cb: Callable = o["alt_act"] if alt else o["act"]
	var price: int = o.get("price", -1)
	var before: int = g.bank
	var was := pos
	g.lair_msg_t = 0.0
	var ok = cb.call()
	used = true
	if g.Stead.busy(g):
		# встал к печи или к наковальне: лицом к ней и не в стену
		g.Stead.spot = o["pos"]
		pos = Burrow.beside(o["pos"], was) if not g.smithy.work.is_empty() or g.Yard.Smelt.on() else was
		face = pos.direction_to(o["pos"])
	if g.mode != "lair":
		return
	if not o.get("keep", false):
		g.lair_msg_t = 0.0
	var text := ""
	if ok is bool and not ok:
		text = "Не хватает монет" if price > before else String(o.get("fail", ""))
		if text == "":
			g.lair_msg_t = 3.0
	elif not alt:
		text = o.get("done", "")
	if text != "":
		pop(text, o["pos"] + Vector2(0, 104.0 if o["pos"].y < 210.0 else -136.0))


# ---------- рисование ----------

func update(g, dt: float) -> void:
	for p in pops:
		p["t"] -= dt
		p["pos"].y -= 20.0 * dt
	pops = pops.filter(func(p): return p["t"] > 0.0)
	motion = Vector2.ZERO
	crawl = maxf(0.0, crawl - dt)
	if leaving >= 0.0 and g.Chapter.Lair.on(g):      # урок в логове не доделан
		leaving = -1.0
		secret = false
		g._lair_say("Сперва разберись в логове: что делать, написано сверху.")
	if leaving >= 0.0:
		leaving += dt
		if leaving >= CRAWL:
			leaving = -1.0
			g.Yard.building = false
			Burrow.leave(g)
			g.daytime = g._clock_is_day()
			if g._use_city():      # пешком только через свою дверь, дальше везёт вагонетка
				g.dest = "home"
			g._new_run()
			if secret:
				secret = false
				g.Under.way = ""
				g.Kitob.arrive(g)
			else:
				g.Under.depart(g)
		return
	Burrow.tick(g, dt)
	g.Annex.tick(g, dt)
	if g.mode == "lair":
		g.Tableware.tick(g, dt)
	var to := _look(g.Yard.building)
	view = view.lerp(to, minf(1.0, dt * 9.0)) if view.distance_to(to) > 1.0 else to
	if crawl > 0.0:
		return
	if g.Stead.busy(g):
		if g.Yard.Smelt.on():
			g.Yard.Smelt.update(g, dt)
		elif not cook.is_empty():
			_tick_cook(g, dt)
		else:
			g.smithy.update(g, dt)
		return
	var list := objects(g)
	Burrow.Gears.Rails.folk = list.filter(func(o): return o["kind"] == "animal").map(func(o): return o["pos"])
	motion = g.inp["move"].limit_length(1.0)
	if g.mode == "lair" and g.Tableware.click(g, Burrow.lot, g.inp.get("left_click", false), g.inp.get("throw", false), mouse(g), g.get_viewport().get_mouse_position()):
		for k in ["left_click", "left_double", "attack", "throw"]:      # щелчок ушёл на посуду
			g.inp[k] = false
	if g.Tub.tick(g, dt) or g.Cosy.tick(g, dt):
		motion = Vector2.ZERO
		return
	g.Meals.tick_home(g, dt)
	if motion.length() > 0.0:
		face = motion
		var before := pos
		var solids: Array = list.filter(func(o): return o.has("solid")).map(func(o): return o["solid"]) + Burrow.solids
		pos = preload("res://glide.gd").go(pos, motion * SPEED * dt, walk.bind(solids),      # упёрся краем: обходит сам
			func(from, at): return can_stand(at) and not solids.any(func(r): return r.has_point(at) and not r.has_point(from)))
		gait = fposmod(gait + pos.distance_to(before) / 5.0, 12.0)
		motion = before.direction_to(pos)
	if g.inp.get("bite", false):
		g.Meals.home(g, self)
		return
	g.Stead.near = {}
	Burrow.Furnish.at_hand = nearest(list) if g.inp.get("build", false) else {}
	if g.net.yard.mine(g, Burrow.lot) and g.Yard.input(g, dt):
		Burrow.hot = Burrow.NONE
		return
	var near := nearest(list)
	g.Stead.near = near
	var pointer: Vector2 = mouse(g)
	Burrow.dig_input(g, near, not near.is_empty() and pointer.distance_to(near["pos"] - Vector2(0, 22)) < 52.0)
	if near.is_empty():
		return
	if near["kind"] == "exit" and g.inp.get("map", false):
		use(g, near, true)
	elif near.has("sell") and g.inp.get("left_click", false) and not g.inp.get("left_double", false) and _sale_box(g, near).has_point(pointer):
		near["sell"].call()
		used = true
		g.lair_msg_t = 3.0
	elif g.inp["interact"] or (g.inp.get("left_click", false) and not near.has("sell") and pointer.distance_to(near["pos"] - Vector2(0, 22)) < 52.0):
		use(g, near)
	elif (g.inp.get("throw", false) or (g.inp["steal2"] and near["kind"] != "exit")) and near.get("alt", "") != "":
		use(g, near, true)
	elif g.inp["cover"] and near.has("cover"):
		near["cover_act"].call()
		used = true
		g.lair_msg_t = 3.0


# ---------- рисование ----------

func draw(g, c) -> void:
	c.draw_rect(Rect2(cam(g), Vector2(1280, 720)), Color("0b0710"))
	Art.earth(c, cam(g), Burrow.area)
	c.draw_texture_rect(tex, Rect2(Vector2.ZERO, tex.get_size() * 1.5), false)
	Burrow.draw_ground(g, c)
	Art.pipe(c, MOUTH, g.time)
	for t: Vector2 in torches:
		if (absf(t.x - MOUTH.x) > 70.0 and not (t.x > MOUTH.x and Burrow.Rooms.near().any(func(r): return r["id"] == "trophies"))) and not Burrow.open(Burrow.at(t + Vector2(0, 30))) and not Burrow.open(Burrow.at(t)):
			Pix.spr(c, "flame", t + Vector2(0, 9), 3, int(g.time * 11.0 + t.x) % 8)
	var list := objects(g)
	var near := nearest(list) if g.Stage.on.is_empty() and crawl <= 0.0 and not g.Cosy.on() and not g.Tub.on() and leaving < 0.0 and not g.Yard.building and not g.Stead.busy(g) and g.Talk.on == null else {}
	lift = move_toward(lift, 1.0 if near.get("kind", "") == "rug" else 0.0, 0.12)
	var rug_at := RUG + Burrow.Furnish.move_of("rug")
	Masonry.rug(c, rug_at, RUG_SIZE, Color("903448"))
	Art.under_rug(c, rug_at, RUG_SIZE, lift, int(g.stash["coins"]), g.stash["items"].size())
	var order := list.filter(func(o): return not o["kind"] in ["exit", "rug", "room"])
	if g.net.den.friend_here(g) and Burrow.Gears.Rails.pal == null:      # в вагонетке его рисует rails.gd
		order.append({"kind": "friend", "pos": g.net.ghost.pos})
	if g.Stage.on.is_empty():
		order.append({"kind": "me", "pos": pos})
	else:
		var men := []
		g.Stage.ents(g, men)
		for m in men:
			order.append({"kind": "stage", "pos": Vector2(0, m[0]), "who": m[2]})
	order.append_array(Burrow.things)
	order.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	for o in order:
		if o["kind"] == "me":
			_draw_me(g, c)
		elif o["kind"] == "stage":
			g.Stage.draw(g, o["who"])
		elif o["kind"] == "arch":
			Burrow.Rooms.Art.arch(c, o["pos"])
		elif o["kind"] == "cart":
			Burrow.Gears.Rails.draw(g, c, o["cart"])
		elif o["kind"] == "block":
			g.Yard._draw_block(g, c, o)
		else:
			_draw_object(g, c, o)
	Burrow.draw_over(c)
	if g.Yard.building:
		g.Yard._draw_ghost(g, c, Burrow.lot)
	if g.Yard.Smelt.on():
		g.Yard.Smelt.draw(g, c)
	elif not g.smithy.work.is_empty():
		g.smithy.draw_work(g, c, g.smithy.at + Vector2(0, 14))
	elif not cook.is_empty():
		draw_cook(g, c)
	_draw_prompt(g, c, near)
	for p in pops:
		_text(c, p["text"], p["pos"], 18, Color(1, 0.93, 0.7, clampf(p["t"], 0.0, 1.0)))


# вор в логове: вылезает из трубы, идёт, стоит, ест или уползает обратно
func _draw_me(g, c: CanvasItem) -> void:
	var u := crawl / CRAWL if crawl > 0.0 else maxf(0.0, leaving / CRAWL)
	if u > 0.0:
		# сперва виден в глубине трубы, потом спрыгивает на пол
		var at := pos.lerp(MOUTH + Vector2(0, -20), smoothstep(0.0, 0.75, u)) - Vector2(0, sin(minf(u * 1.35, 1.0) * PI) * 6.0)
		var deep := smoothstep(0.55, 1.0, u)
		c.draw_set_transform(at, 0.0, Vector2.ONE * lerpf(1.0, 0.68, smoothstep(0.2, 0.8, u)))
		g.streets.person(c, g._hero_style(), Vector2.ZERO, Vector2.DOWN if crawl > 0.0 else Vector2.UP, g.time, false, u * 24.0)
		c.draw_set_transform(Vector2.ZERO)
		Art.pipe_dark(c, MOUTH, deep)
		return
	if g.Tub.on():
		g.Tub.draw(g, c)
		return
	if g.Cosy.on():
		g.Cosy.draw(g, c)
		return
	if g.Meals.on():
		g.Meals.draw_home(g, c, pos)
		return
	if g.time - float(glad.get("t", -9.0)) < 1.6 and motion.length() < 0.1:      # гладит зверя
		var who: Array = Pix.Thief.facing(face)
		Pix.shadow(c, pos, 22, 0.42)
		Pix.spr(c, "rig:%s:%s:dig" % [g._hero_style(), who[0]], pos.round(), 3, [0, 1, 2, 1][int(g.time * 7.0) % 4], who[1])
		return
	if g.Stead.busy(g) or Burrow.swing > 0.0:
		# молот, шумовка или кирка: та же поза, что и на улице
		var style: String = g._hero_style()
		var ang := face.angle()
		var look: Array = Pix.Thief.facing(face)
		var hit := Burrow.swing / Burrow.BEAT
		var pose: Array = g.Stead.pose(g) if g.Stead.busy(g) else ["chop", int(lerpf(7.0, 2.0, hit))]
		Pix.shadow(c, pos, 22, 0.42)
		Pix.spr(c, "rig:%s:%s:%s" % [style, look[0], pose[0]], pos.round(), 3, pose[1], look[1])
		var hand: Vector2 = g._hand(style, pose[0], pose[1], ang, pos)
		if g.Stead.busy(g):
			g.hero.face = ang
			g.Stead.tool(g, c, hand)
		else:
			Burrow.Art.pick(c, hand, hit, 1.0 if face.x >= 0.0 else -1.0, g.Copper.has("pick"))
			Pix.fist(c, hand, Color("e6a16c"))
		return
	g.streets.person(c, g._hero_style(), pos, motion if motion.length() > 0.0 else face, g.time, motion.length() == 0.0, gait)


func _text(c, s: String, at: Vector2, size: int, col: Color) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	c.draw_string(f, Vector2(roundf(at.x - w / 2.0), at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _tag(g, c, at: Vector2, price: int) -> void:
	var f := ThemeDB.fallback_font
	var s := str(price)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 22.0
	c.draw_rect(Rect2(at.x - w / 2.0 - 5, at.y - 14, w + 10, 19), Color(0, 0, 0, 0.65))
	Pix.spr_center(c, "coin", Vector2(at.x - w / 2.0 + 7, at.y - 5), 2)
	c.draw_string(f, Vector2(at.x - w / 2.0 + 20, at.y + 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD if g.bank >= price else Color("d07060"))


func draw_cook(g, c) -> void:
	var bp := pos + Vector2(-90, -130)
	bp.x = clampf(bp.x,cam(g).x+14,cam(g).x+1080)
	bp.y = maxf(bp.y,cam(g).y+100)
	c.draw_rect(Rect2(bp.x - 6, bp.y - 6, 192, 36), Color(0, 0, 0, 0.8))
	c.draw_rect(Rect2(bp.x, bp.y + 10, 180, 14), Color("2a2438"))
	c.draw_rect(Rect2(bp.x + 180.0 * (cook["zone"] - 0.09), bp.y + 10, 180.0 * 0.18, 14), Color("49b36a"))
	c.draw_rect(Rect2(bp.x + 180.0 * cook["pos"] - 2, bp.y + 5, 5, 24), Color("ffe08a") if cook["flash"] <= 0.0 else Color.WHITE)
	for k in 3:
		c.draw_rect(Rect2(bp.x + k * 22, bp.y - 4, 16, 8), Color("f4d03f") if k < int(cook["cur"]) else Color("5a5470"))
	# пар над котлом
	for k in 5:
		var ph := fmod(g.time * 0.8 + k * 0.2, 1.0)
		c.draw_circle(pos + face.normalized() * 30.0 + Vector2(sin(ph * 7.0 + k) * 10.0, -30.0 - ph * 46.0), 5.0 + ph * 6.0, Color(1, 1, 1, 0.3 * (1.0 - ph)))


func _sale_box(g, o: Dictionary) -> Rect2:
	var at: Vector2 = o["pos"]
	var off := cam(g)
	return Rect2(clampf(at.x - 78.0, off.x + 8.0, off.x + 1116.0), _under(g, o) + (46.0 if o.get("info", "") != "" else 28.0) + 4.0, 156.0, 28.0)


# плашки зверя лежат под лапами: морду и его движения не закрывают
func _under(g, o: Dictionary) -> float:
	return minf(o["pos"].y + 16.0, cam(g).y + 634.0)


func _draw_sale(g, c, o: Dictionary) -> void:
	var r := _sale_box(g, o)
	var hover := r.has_point(mouse(g))
	var ink := Color("ffe9a0")
	c.draw_rect(r, Color("2b5556") if hover else Color("152328"))
	c.draw_rect(r, Color("a6c5a6") if hover else Color("906e4e"), false, 1.0)
	var shut: bool = int(o["sell_price"]) <= 0
	var label: String = g.Yard.Market.NEED if shut else "В лавку · %d" % int(o["sell_price"])
	_text(c, label, r.get_center() + Vector2(0,5), 13 if shut else 16, Color(ink, 0.75) if shut else ink)


func _draw_prompt(g, c, o: Dictionary) -> void:
	if o.is_empty():
		return
	var f := ThemeDB.fallback_font
	var line := "E  " + String(o["verb"])
	if o.get("alt", "") != "":
		line += "     %s  %s" % ["ПКМ", o["alt"]]
	if o.has("cover"):
		line += "     V  " + String(o["cover"])
	line = g.Opt.say(line, g.mode == "play")
	var stars: int = o.get("stars", 0)
	var price: int = stars if stars > 0 else int(o.get("price", -1))
	var info: String = g.Opt.say(o.get("info", ""), g.mode == "play")
	var w := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	if price > 0:
		line += "  "
		w = f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var pw := f.get_string_size(str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 20.0 if price > 0 else 0.0
	var iw := f.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x if info != "" else 0.0
	var width := maxf(w + pw, iw) + 18.0
	var height := 46.0 if info != "" else 28.0
	var at: Vector2 = o["pos"]
	# у северной стены подсказка под предметом, чтобы не уезжать за экран
	var top := at.y + 34.0 if at.y < 170.0 and g.mode == "lair" else at.y - 108.0 - height + 28.0
	if g.mode == "play":
		top = maxf(cam(g).y + 70.0, at.y - float(o.get("up", 66.0)) - height)
	var x := at.x - width / 2.0
	var off := cam(g)
	x = clampf(x, off.x + 8.0, off.x + 1272.0 - width)
	if g.mode == "lair" and width < Burrow.area.end.x + 40.0:
		x = clampf(x, maxf(off.x + 8.0, Burrow.area.position.x - 44.0), minf(off.x + 1272.0, Burrow.area.end.x + 44.0) - width)      # за стеной темно: подсказка держится в комнате
	if o["kind"] == "animal":
		top = _under(g, o)
	# подсказка не закрывает вору лицо: если легла на голову, поднимается выше неё
	var me: Vector2 = g.hero.pos if g.mode == "play" else pos
	if o["kind"] == "prize":      # трофей разглядывают: слова под ногами
		top = me.y + 14.0
	if o["kind"] != "animal" and Rect2(x, top, width, height).intersects(Rect2(me + Vector2(-20, -72), Vector2(40, 56))):
		top = maxf(off.y + 4.0, me.y - 78.0 - height)
	c.draw_rect(Rect2(x, top, width, height), Color(0.04, 0.03, 0.08, 0.9))
	c.draw_rect(Rect2(x, top, width, height), Color(0.96, 0.8, 0.5, 0.7), false, 2.0)
	c.draw_string(f, Vector2(x + 9, top + 20), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9a0"))
	if stars > 0:
		g.Talents.star(c, Vector2(x + 9 + w + 5, top + 14), 6.0)
		c.draw_string(f, Vector2(x + 9 + w + 18, top + 20), str(stars), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, g.Talents.TINT if g.Talents.points >= stars else Color("d07060"))
	elif price > 0:
		Pix.spr_center(c, "coin", Vector2(x + 9 + w + 5, top + 13), 2)
		c.draw_string(f, Vector2(x + 9 + w + 18, top + 20), str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, GOLD if (g.Yard.have(g, "coins") if g.mode == "play" else g.bank) >= price else Color("d07060"))
	if info != "":
		c.draw_string(f, Vector2(x + 9, top + 39), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.65))
	if o.has("sell"):
		_draw_sale(g, c, o)


func _draw_object(g, c, o: Dictionary) -> void:
	var p: Vector2 = o["pos"]
	match o["kind"]:
		"friend":
			g.net.den.draw_friend(g, c)
		"lessons":
			Pix.shadow(c, p, 22.0, 0.4)
			Pix.spr(c, "straw", p + Vector2(0, 4), 3)
		"prize": Burrow.Nest.draw_prize(g, c, o)
		"trunk":
			Art.trunk(c, g, p, pos.distance_to(p) < 66.0)
		"animal":
			Pix.shadow(c, p + Vector2(0, -3), 34.0 if o["id"] == "camel" else 18.0, 0.4)
			if o["id"] == "camel":
				if not Mob.draw(c, "camel", "lie", int(g.time * 3.0), p, Vector2.RIGHT):
					Pix.spr(c, "a_camel", p, 3, 0, cos(g.time * 0.7 + p.x * 0.01) < 0.0)
			elif o["id"] == "horse" and Mob.draw(c, "horse", "idle", int(g.time * 4.0), p, Vector2(cos(g.time * 0.5 + int(o["n"])), 0.0)):
				pass
			elif o["id"] in ["donkey", "horse"]:
				g.Strangers.ass(c, "idle", int(g.time * 4.0), p, Vector2(cos(g.time * 0.5 + int(o["n"])), 0.0))
			else:
				# гуляют, садятся, ночью спят
				var turn := cos(g.time * 0.7 + int(o["n"]) * 2.0)
				var mood := "walk" if absf(turn) > 0.45 and o["id"] != "falcon" else "sit"
				if not g._clock_is_day(): mood = "sleep"
				if o["glad"]: mood = "happy"
				Pets.sprite(c, o["id"], o["lv"], mood, int(g.time * (2.0 if mood == "sleep" else 9.0)), p, 3, turn < 0.0)
			if o.get("with", false):
				c.draw_circle(p + Vector2(0, -64), 4.0, Color("7ee0a0"))
