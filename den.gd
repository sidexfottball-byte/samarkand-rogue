extends RefCounted
# Логово без меню, как в Soul Knight: большой зал и комнаты вокруг него.
# E или ЛКМ у вещи, ПКМ для второго действия.
# Что происходит при нажатии, решают прежние функции game.gd; здесь только комнаты и предметы.

const Pix = preload("res://pix.gd")
const Masonry = preload("res://masonry.gd")

# комната: палитра, левый верхний угол картинки, ширина и высота пола в клетках
const DECOR := {"divan": ["бордовый диван", 45], "divan_blue": ["бирюзовый диван", 45], "plant": ["цветок", 15], "lantern": ["фонарь", 20], "cushion": ["подушка", 10], "urn": ["кувшин", 25], "f_kovyor_floor": ["коврик", 40]}
const RECIPES := {"plov": {"need": {"ris": 1, "oil": 1, "gosht": 1, "sabzi": 1, "piyoz": 1}, "count": 2, "name": "плов"}, "samsa": {"need": {"un": 1, "gosht": 1, "piyoz": 1}, "count": 3, "name": "самсу"},
	"shurpa": {"need": {"gosht": 1, "sabzi": 1, "piyoz": 1}, "count": 2, "name": "шурпу"}, "lagman": {"need": {"un": 1, "gosht": 1, "oil": 1, "piyoz": 1}, "count": 2, "name": "лагман"},
	"manty": {"need": {"un": 1, "gosht": 1, "piyoz": 2}, "count": 3, "name": "манты"}, "shashlik": {"need": {"gosht": 2, "piyoz": 1}, "count": 3, "name": "шашлык"}}
var decor_pick := 0
const Pets := preload("res://pets.gd")
const Mob := preload("res://mob3d.gd")
var pet_pick := 0
var glad := {}               # кого погладили: {id, t}
const FOR_SALE := {"dog": ["щенка", 60], "cat": ["котёнка", 40], "monkey": ["обезьянку", 90], "falcon": ["соколёнка", 110], "donkey": ["осла под груз", 90], "horse": ["вьючного коня", 190]}
const ROOM_ART := {
	"living": ["lair", Vector2(432, 0), 16, 13],
	"bedroom": ["lair", Vector2(0, 0), 7, 4],
	"kitchen": ["lair", Vector2(0, 336), 7, 4],
	"trophy": ["palace", Vector2(1296, 0), 7, 4],
	"garden": ["mahalla", Vector2(1296, 336), 7, 4],
	"pen": ["caravan", Vector2(432, 768), 16, 4],
}
# проёмы между залом и комнатами
const DOORS := {
	"bedroom": Rect2(376, 160, 112, 96),
	"kitchen": Rect2(376, 456, 112, 96),
	"trophy": Rect2(1240, 160, 112, 96),
	"garden": Rect2(1240, 456, 112, 96),
	"pen": Rect2(816, 712, 96, 160),
}
const SIZE := Vector2(1728, 1104)
const START := Vector2(864, 228)
const SPEED := 230.0
const GOLD := Color("f5cd7f")
const INK := Color("111825")
const ORDER_REVEAL := 0.22
const SALE_REARM_SECONDS := 0.45
const SALE_REAIM_SQ := 144.0

var pos := START
var face := Vector2.DOWN
var motion := Vector2.ZERO
var gait := 0.0
var used := false          # вор хоть раз что-то сделал в этот заход (для обучения)
var pops: Array = []       # короткие всплывающие слова
var tex := {}
var torches := {}
var turn := 0
var pending_price := 0
var carry := ""           # какую вещь сейчас переставляем
var cook := {}            # полоска готовки
var _order_reveal := 0.0
var _sale_target: Dictionary = {}
var _sale_origin := Vector2.INF
var _sale_rearm_t := 0.0


func enter() -> void:
	pos = START
	motion = Vector2.ZERO
	face = Vector2.DOWN
	pops = []
	used = false
	carry = ""
	pending_price = 0
	cook = {}
	_order_reveal = 0.0
	_sale_target = {}
	_sale_origin = Vector2.INF
	_sale_rearm_t = 0.0


# для демо-снимков: встать у нужных вещей
func show(g, what: String) -> void:
	var spot: Dictionary = {"arms": Vector2(624, 200), "stash": Vector2(600, 570), "home": Vector2(864, 560)}
	if what in ["garden", "pen"]:
		if not is_open(g, what):
			g.rooms_open.append(what)
		spot = {"garden": Vector2(1420, 550), "pen": Vector2(750, 994)}
	pos = spot.get(what, pos)


func bake() -> void:
	for id in ROOM_ART:
		var a: Array = ROOM_ART[id]
		tex[id] = Pix.texture(Pix.bake_room(a[0], a[2], a[3], 4, 0.34))
		var list := []
		for t: Vector2 in Pix.last_torches:
			list.append(a[1] + Vector2(t.x + 1.0, 15.0) * 3.0)
		torches[id] = list


func floor_of(id: String) -> Rect2:
	var a: Array = ROOM_ART[id]
	return Rect2(a[1] + Vector2(48, 96), Vector2(a[2], a[3]) * 48.0)


func is_open(g, id: String) -> bool:
	return id in g.rooms_open


# ---------- ходьба ----------

func can_stand(g, p: Vector2) -> bool:
	for corner in [Vector2(-14, -8), Vector2(14, -8), Vector2(-14, 4), Vector2(14, 4)]:
		var q: Vector2 = p + corner
		var ok := false
		for id in ROOM_ART:
			if is_open(g, id) and floor_of(id).has_point(q):
				ok = true
				break
			if DOORS.has(id) and is_open(g, id) and DOORS[id].has_point(q):
				ok = true
				break
		if not ok:
			return false
	return true


func walk(g, from: Vector2, step: Vector2, solids: Array) -> Vector2:
	var p := from
	for axis in [Vector2(step.x, 0), Vector2(0, step.y)]:
		var next: Vector2 = p + axis
		if not can_stand(g, next):
			continue
		var hit := false
		for r: Rect2 in solids:
			if r.has_point(next) and not r.has_point(p):
				hit = true
				break
		if not hit:
			p = next
	return p


func cam(g) -> Vector2:
	if g.mode == "play":
		return -g.world.position      # свой участок: те же вещи на карте города (stead.gd)
	if g.inspect != null:
		return Vector2(410, 0)   # зал виден слева от вопросов стражи
	var t := pos - Vector2(640, 400)
	return Vector2(clampf(t.x, 0.0, SIZE.x - 1280.0), clampf(t.y, 0.0, SIZE.y - 720.0)).round()


func mouse(g) -> Vector2:
	return g.world.get_local_mouse_position() if g.mode == "play" else g.get_viewport().get_mouse_position() + cam(g)


func lights(g, time: float) -> PackedVector4Array:
	var off := cam(g)
	var arr := PackedVector4Array()
	var i := 0
	for id in ROOM_ART:
		if not is_open(g, id):
			continue
		for t: Vector2 in torches.get(id, []):
			var fl := 0.9 + 0.1 * sin(time * 9.0 + float(i) * 2.1)
			arr.append(Vector4(t.x - off.x, t.y + 12.0 - off.y, 330.0, fl))
			i += 1
	arr.append(Vector4(pos.x - off.x, pos.y - 40.0 - off.y, 260.0, 0.6))
	for spot: Vector2 in [Vector2(864, 340), Vector2(600, 470), Vector2(1130, 470), Vector2(864, 650)]:
		arr.append(Vector4(spot.x - off.x, spot.y - off.y, 360.0, 0.72))
	return arr


# ---------- предметы ----------

func _home_index(g, room: String, slot: int) -> int:
	var ent: Array = g._home_entries()
	for i in ent.size():
		if ent[i].has("room") and ent[i]["room"]["id"] == room and int(ent[i]["slot"]) == slot:
			return i
	return -1


func _stash_index(g, type: String, id: String) -> int:
	var ent: Array = g._stash_entries()
	for i in ent.size():
		if ent[i].has("type") and ent[i]["type"] == type and ent[i]["id"] == id:
			return i
	return -1


# всё, с чем можно взаимодействовать прямо сейчас
func objects(g) -> Array:
	var out := []
	_hall(g, out)
	_rooms(g, out)
	_kitchen(g, out)
	_decor(g, out)
	_pets(g, out)
	g.smithy.objects(g, out)
	g.runes.objects(g, out)
	g.bounty.objects(g, out)
	g.museum.objects(g, out)
	if g.net.den.on(g):
		g.net.den.objects(g, out)
	return out


# ---------- кухня ----------

func have(g, id: String) -> int:
	var n := int(g.larder.get(id, 0))
	for it in g.pantry:
		if it["id"] == id:
			n += 1
	return n


func _need_text(g, rec: String) -> String:
	var parts := []
	var need: Dictionary = RECIPES[rec]["need"]
	for id in need:
		parts.append("%s %d/%d" % [String(g.INGREDIENTS[id][0]).to_lower(), mini(have(g, id), need[id]), need[id]])
	return "  ".join(parts)


func can_cook(g, rec: String) -> bool:
	var need: Dictionary = RECIPES[rec]["need"]
	for id in need:
		if have(g, id) < int(need[id]):
			return false
	return true


func start_cook(g, rec: String):
	if g.hero.inv.size()+int(RECIPES[rec].count)>g.pause.CAP:
		pop("Освободи место в сумке",pos-Vector2(0,80))
		return
	if not can_cook(g, rec):
		return false
	cook = {"rec": rec, "cur": 0, "pos": 0.0, "dir": 1.0, "zone": randf_range(0.35, 0.7), "fails": 0, "flash": 0.0}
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
					if g.pantry[i]["id"] == id:
						g.pantry.remove_at(i)
						break


func finish_cook(g, ok: bool) -> void:
	var rec: String = cook["rec"]
	cook = {}
	_spend(g, rec)
	if not ok:
		pop("Пригорело!", pos + Vector2(0, -110))
		g._sfx("scrape", null, 0.0)
		g._save()
		return
	var made := 0
	for k in int(RECIPES[rec]["count"]):
		if g.pause.store_food(g, rec, false):
			made += 1
	pop("Готово: %d.  J съесть" % made if made > 0 else "Сумка полна", pos + Vector2(0, -110))
	if made > 0:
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


# вор в логове: идёт, стоит или ест
func _draw_me(g, c: CanvasItem) -> void:
	if g.Meals.on():
		g.Meals.draw_home(g, c, pos)
		return
	g.streets.person(c, g._hero_style(), pos, motion if motion.length() > 0.0 else face, g.time, motion.length() == 0.0, gait)


func _kitchen(g, out: Array) -> void:
	if not is_open(g, "kitchen"):
		return
	var oven := stove(g, spot(g, "tandir", Vector2(96, 480)), false)
	oven["key"] = "tandir"
	oven["alt"] = "переставить"
	oven["alt_act"] = func(): _take(g,"tandir")
	out.append(oven)
	var list := []
	for id in g.INGREDIENTS:
		list.append("%s %d" % [String(g.INGREDIENTS[id][0]).to_lower(), have(g, id)])
	out.append({"kind": "larder", "pos": Vector2(330, 462), "r": 56.0, "verb": "казан: " + String(g.GOODS[g.Dishes.pot]["name"]).to_lower(), "info": "  ".join(list), "keep": true, "act": func(): return g.Dishes.turn(g, true),
		"alt": "тандыр: " + String(g.GOODS[g.Dishes.oven]["name"]).to_lower(), "alt_act": func(): return g.Dishes.turn(g, false)})


# казан (pot) или тандыр: E готовить, ПКМ другое блюдо
func stove(g, at: Vector2, pot: bool) -> Dictionary:
	var rec: String = g.Dishes.pot if pot else g.Dishes.oven
	return {"kind": "kazan" if pot else "tandir", "pos": at, "r": 70.0, "verb": ("варить " if pot else "печь ") + String(RECIPES[rec]["name"]), "info": _need_text(g, rec),
		"act": func(): return start_cook(g, rec), "fail": "Нет продуктов", "alt": "другое блюдо", "alt_act": func(): return g.Dishes.turn(g, pot)}


func spot(g, key: String, dflt: Vector2) -> Vector2:
	if carry == key:
		return _cursor(g)
	var v = g.furn_pos.get(key, null)
	return Vector2(v[0], v[1]) if v != null else dflt


func _cursor(g) -> Vector2:
	return (g.get_viewport().get_mouse_position()+cam(g)).snapped(Vector2(12,12))

func _turn(g,key: String) -> int:
	if key==carry: return turn
	if key.begins_with("d"): return int(g.decor[int(key.substr(1))].get("turn",0))
	var v: Array = g.furn_pos.get(key,[])
	return int(v[2]) if v.size()>2 else 0

# бросил расставлять: купленное, но не поставленное, возвращается в лавку
func cancel(g) -> void:
	if pending_price > 0:
		g.bank += pending_price
		g.decor.remove_at(int(carry.substr(1)))
		pending_price = 0
		g._save()
	carry = ""


func _take(g,key: String):
	turn = _turn(g,key)
	carry = key

func _foot(g,o: Dictionary) -> Rect2:
	var id: String = o.get("id","")
	var size := Vector2(48,30)
	if id in ["divan","divan_blue"]: size = Vector2(120,54)
	elif id in ["tahta","kovyor","dastarkhan","f_kovyor_floor"]: size = Vector2(100,56)
	elif o.kind in ["furn","tandir"]: size = Vector2(66,48)
	if _turn(g,o.get("key",""))%2==1: size = Vector2(size.y,size.x)
	return Rect2(o.pos-Vector2(size.x/2,size.y-6),size)

func valid_placement(g,list: Array) -> bool:
	var area := Rect2()
	for o in list:
		if o.get("key","")==carry:
			area = _foot(g,o)
			break
	if not area.has_area(): return false
	var inside := false
	for id in ROOM_ART:
		if is_open(g,id) and floor_of(id).encloses(area): inside = true
	if not inside: return false
	for d in DOORS.values():
		if area.intersects(d.grow(10)): return false
	for o in list:
		if o.get("key","")==carry: continue
		var other: Rect2 = o.get("solid",Rect2(o.pos-Vector2(24,30),Vector2(48,40)))
		if o.has("key"): other = _foot(g,o)
		elif o.kind=="slot": other = Rect2(o.pos-Vector2(50,50),Vector2(100,56))
		if area.intersects(other.grow(4)): return false
	return true

func drop(g) -> void:
	if not valid_placement(g,objects(g)):
		pop("Место занято",pos-Vector2(0,100))
		return
	var at := _cursor(g)
	if carry.begins_with("d"):
		var dc: Dictionary = g.decor[int(carry.substr(1))]
		dc.x = at.x
		dc.y = at.y
		dc.turn = turn
	else:
		g.furn_pos[carry] = [at.x,at.y,turn]
	carry = ""
	pending_price = 0
	g._sfx("ui_ok", null, 0.0)
	g._save()

const PLACE_CELLS := [Rect2(351,594,226,40),Rect2(577,594,213,40),Rect2(790,594,139,40)]
const PLACE_LABELS := ["ЛКМ / E   поставить","ПКМ   повернуть","Отмена  ×"]

func _preview(g,c,list: Array):
	var ok := valid_placement(g,list)
	var dye := Color("78ecc3") if ok else Color("ff775d")
	for o in list:
		if o.get("key","")!=carry: continue
		var r := _foot(g,o)
		c.draw_rect(r,Color(dye,0.22))
		c.draw_rect(r,dye,false,3)
		for j in range(12,int(r.size.x),12):
			c.draw_rect(Rect2(r.position+Vector2(j,0),Vector2(1,r.size.y)),Color(dye,0.45))
		for j in range(12,int(r.size.y),12):
			c.draw_rect(Rect2(r.position+Vector2(0,j),Vector2(r.size.x,1)),Color(dye,0.45))
		var a := r.get_center()
		var v := Vector2.DOWN.rotated(turn*PI/2)
		c.draw_colored_polygon(PackedVector2Array([a+v*16,a-v*4+v.orthogonal()*7,a-v*4-v.orthogonal()*7]),dye)
	var off := cam(g)
	var font := ThemeDB.fallback_font
	for i in PLACE_CELLS.size():
		var cell: Rect2 = PLACE_CELLS[i]
		cell.position += off
		c.draw_rect(cell,Color("542b35") if i==2 else INK)
		c.draw_rect(cell.grow(-1),Color("ad794d"),false,2)
		var baseline := roundf((font.get_ascent(18)-font.get_descent(18))*0.5)
		_text(c,PLACE_LABELS[i],cell.get_center()+Vector2(0,baseline),18,Color("ffdfad") if i==2 else dye)

func _piece(g,c,o: Dictionary,sprite: String):
	var facing := _turn(g,o.key)
	var frame := 0
	if sprite in ["divan","divan_blue"]:
		frame = facing+int(sprite=="divan_blue")*4
		Pix.spr(c,"divan",o.pos,3,frame)
		return
	var area := _foot(g,o)
	if facing==0 or sprite in ["plant","urn","lantern","f_kazan","f_sunduk"]:
		Pix.spr(c,sprite,o.pos,3,0,facing in [1,2])
		if sprite in ["f_sunduk","f_kazan"]:
			var v := Vector2.DOWN.rotated(facing*PI/2)
			c.draw_rect(Rect2(o.pos+Vector2(-4,-15)+v*12,Vector2(8,4)),GOLD)
		return
	c.draw_set_transform(area.get_center(),facing*PI/2)
	Pix.spr_center(c,sprite,Vector2.ZERO,3)
	c.draw_set_transform(Vector2.ZERO)


func _decor(g, out: Array) -> void:
	var ids: Array = DECOR.keys()
	var id: String = ids[decor_pick % ids.size()]
	out.append({"kind": "shop", "id": id, "pos": Vector2(1150, 428), "r": 62.0, "verb": "купить: " + String(DECOR[id][0]), "price": int(DECOR[id][1]),
		"act": func():
			if g.bank < int(DECOR[id][1]) or g.decor.size() >= 40:
				return false
			pending_price = int(DECOR[id][1])
			g.bank -= pending_price
			g.decor.append({"id": id, "x": pos.x, "y": pos.y})
			_take(g,"d%d" % (g.decor.size() - 1))
			return true,
		"alt": "другое", "alt_act": func(): decor_pick += 1})
	for i in g.decor.size():
		var dc: Dictionary = g.decor[i]
		var key := "d%d" % i
		var at := Vector2(dc["x"], dc["y"])
		if carry == key:
			at = _cursor(g)
		out.append({"kind": "decor", "key":key, "id": dc["id"], "pos": at, "r": 40.0, "verb": "переставить", "act": func(): _take(g,key)})


# оружие на своём участке или у оружейника: всё одной стойкой
func kit_rack(g, at: Vector2) -> Dictionary:
	var list: Array = g.KIT_ORDER.filter(func(id): return id in g.kits_own or not g.KITS[id].has("forged"))
	var id: String = list[posmod(rack_pick, list.size())]
	var kd: Dictionary = g.KITS[id]
	var own: bool = id in g.kits_own
	return {"kind": "kit", "id": id, "pos": at, "r": 78.0, "keep": true, "price": -1 if own else int(kd["cost"]),
		"info": "сейчас в руке" if g.kit == id else String(kd["desc"]), "verb": ("взять" if own else "купить") + ": " + String(kd["name"]).to_lower(),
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
	o["alt"] = "другое"
	o["alt_act"] = func(): cloth_pick += 1
	return o


# стол мастера: шесть улучшений по очереди
var craft_pick := 0
func master(g, at: Vector2) -> Dictionary:
	var u: Dictionary = g.UPGRADES[posmod(craft_pick, g.UPGRADES.size())]
	var id: String = u["id"]
	var cost: int = g._up_cost(id)
	return {"kind": "upgrade", "id": id, "pos": at, "r": 78.0, "lv": g._up(id), "max": u["costs"].size(), "verb": String(u["name"]).to_lower(), "price": cost,
		"info": "%s · %d из %d" % [SHORT.get(id, ""), g._up(id), u["costs"].size()], "act": func(): return g._buy(id), "done": SHORT.get(id, "Готово"), "fail": "Больше некуда",
		"alt": "другое умение", "alt_act": func(): craft_pick += 1}


# стойка с новым оружием (feats.gd): E берёт или покупает, F листает
const RACK := Vector2(526, 556)
var rack_pick := 0
func _rack(g, out: Array) -> void:
	var list: Array = g.KIT_ORDER.filter(func(id): return g.KITS[id].has("rack"))
	var id: String = list[rack_pick % list.size()]
	var kd: Dictionary = g.KITS[id]
	var own: bool = id in g.kits_own
	out.append({"kind": "rack", "id": id, "list": list, "pos": RACK, "r": 66.0, "solid": Rect2(RACK + Vector2(-34, -14), Vector2(68, 16)), "keep": true,
		"info": kd["desc"], "verb": ("взять" if own else "купить") + ": " + String(kd["name"]).to_lower(), "price": -1 if own else int(kd["cost"]),
		"act": func(): return g._arms_act(g.KIT_ORDER.find(id)), "done": "С собой",
		"alt": "другое", "alt_act": func(): rack_pick += 1})


func _draw_rack(g, c, o: Dictionary) -> void:
	var p: Vector2 = o["pos"]
	Pix.shadow(c, p + Vector2(0, -2), 44.0, 0.45)
	for x: float in [-36.0, 33.0]:
		c.draw_rect(Rect2(p.x + x - 1.5, p.y - 87, 9, 88), Color("20192c"))
		c.draw_rect(Rect2(p.x + x, p.y - 85.5, 6, 85), Color("7a4a2c"))
		c.draw_rect(Rect2(p.x + x, p.y - 85.5, 1.5, 85), Color("b87a44"))
	for y: float in [-76.0, -22.0]:
		c.draw_rect(Rect2(p.x - 42, p.y + y - 1.5, 87, 9), Color("20192c"))
		c.draw_rect(Rect2(p.x - 40.5, p.y + y, 84, 6), Color("8a5632"))
		c.draw_rect(Rect2(p.x - 40.5, p.y + y, 84, 1.5), Color("c98a50"))
	var list: Array = o["list"]
	for i in list.size():
		var id: String = list[i]
		var here: bool = id == o["id"]
		var at := p + Vector2(-31.0 + i * 9.0, -18.0 - (5.0 if here else 0.0))
		Pix.weapon(c, g.WEAPONS[id]["spr"], at, -PI / 2.0 + (0.05 if i % 2 else -0.05), 2)
		if g.kit == id:
			c.draw_rect(Rect2(at.x - 4, p.y - 12, 9, 4), Color("7ee0a0"))
	# выбранное лежит крупно над стойкой
	var t: Texture2D = Pix.tex(g.WEAPONS[o["id"]]["spr"])
	var size := t.get_size() * 1.5
	var top := p + Vector2(-size.x * 0.5, -132.0 - size.y * 0.5 + sin(g.time * 2.2) * 2.0)
	c.draw_circle(p + Vector2(0, -132), 40.0, Color(1.0, 0.8, 0.45, 0.07))
	c.draw_texture_rect(t, Rect2(top.round(), size), false)


func _hall(g, out: Array) -> void:
	out.append({"kind": "exit", "pos": Vector2(864, 132), "r": 66.0, "verb": "на дело", "info": g.DTEXT[g.dest]["name"],
		"act": func():
			g.daytime = g._clock_is_day()
			g._new_run(),
		"alt": "карта", "alt_key": "M", "alt_act": func(): g.pause.open_map(g)})
	for i in g.KIT_ORDER.size():
		var id: String = g.KIT_ORDER[i]
		var kd: Dictionary = g.KITS[id]
		var own: bool = id in g.kits_own
		if kd.has("forged") and not own or kd.has("rack"):
			continue            # своё сначала надо сковать (smithy.gd), новое висит на стойке
		out.append({"kind": "kit", "id": id, "pos": Vector2(494 + i * 44, 128) if i<8 else Vector2([520,620,706,1006,1076,1146,1206][i-8],218), "r": 72.0 if i<8 else 52.0,
			"info": kd.desc if id in ["sickle","warhammer","crossbow","scatter","halberd"] else "", "verb": ("взять" if own else "купить") + ": " + String(kd["name"]).to_lower(), "price": -1 if own else int(kd["cost"]),
			"act": func(): return g._arms_act(i), "done": "С собой"})
	_rack(g, out)
	var k := 0
	for b in g.BLADES.keys():
		if g.blades_own.has(b):
			var idx := _stash_index(g, "blade", b)
			var hid: bool = g._stash_has("blade", b)
			out.append({"kind": "blade", "id": b, "pos": Vector2(958 + k * 50, 128), "r": 64.0, "hid": hid,
				"verb": "достать клинок" if hid else "спрятать клинок",
				"act": func(): return g._stash_activate(idx), "done": "Готово", "fail": "Под полом нет места"})
			k += 1
	# чучело: пройти уроки Ходжи Салима ещё раз
	out.append({"kind": "lessons", "pos": Vector2(800, 672), "r": 60.0, "verb": "повторить уроки вора", "info": "пять комнат, ничего не теряешь",
		"act": func(): g.school.start(g), "keep": true, "solid": Rect2(782, 654, 36, 20)})
	out.append(g.dress.object(g))
	out.append(g.Suits.object(g))
	out.append(preload("res://works.gd").fence(g))
	if not g.Guide.own.is_empty():
		out.append(g.Guide.shelf(g))
	var job: int = g.streets.job
	out.append({"kind": "board", "pos": Vector2(1140, 132), "r": 76.0,
		"verb": "взять заказ" if job < 0 else "другой заказ",
		"info": "" if job < 0 else "%s · %s · %d" % [g.streets.HOMES[job], g.streets.GOODS[job], g.streets.FEES[job] + maxi(g.streets.rep, 0) * 3],
		"act": func():
			g.streets.job = (g.streets.job + 1) % 6
			g.dest = "bazaar" if g.streets.job < 3 else "mahalla"
			g._save(),
		"alt": "" if job < 0 else "отказаться", "alt_act": func():
			g.streets.job = -1
			g._save()})
	# писец читает вязь на клинках
	var sb: String = g._scribe_blade()
	var scribe := {"kind": "scribe", "pos": Vector2(1140, 330), "r": 60.0, "verb": "писец", "info": "читает вязь на клинках",
		"act": func(): return g._scribe(), "keep": true, "solid": Rect2(1118, 310, 44, 28)}
	if sb != "":
		var days := int(g.blades_own[sb]["days"])
		scribe["verb"] = "прочесть надпись" if days < 0 else "ждать день"
		scribe["price"] = g.SCRIBE_COST if days < 0 else g.SCRIBE_WAIT
		scribe["info"] = "" if days < 0 else "ещё %s" % g._days(days)
	out.append(scribe)
	out.append({"kind": "jug", "pos": Vector2(668, 300), "r": 46.0, "verb": "напиться", "info": g.Needs.note(), "act": func(): return g.Needs.jug(g), "keep": true, "done": "Напился", "fail": "Пить не хочется", "solid": Rect2(654, 290, 28, 14)})
	out.append({"kind": "table", "pos": Vector2(590, 300), "r": 70.0, "verb": "поесть",
		"act": func(): return g._lair_meal(), "done": "Поел", "keep":true, "solid": Rect2(550, 274, 80, 34)})
	# улучшения: шесть подставок посреди зала
	for i in g.UPGRADES.size():
		var u: Dictionary = g.UPGRADES[i]
		var cost: int = g._up_cost(u["id"])
		var at := Vector2(756 + (i % 3) * 108, 318 + (i / 3) * 112)
		out.append({"kind": "upgrade", "id": u["id"], "pos": at, "r": 62.0, "lv": g._up(u["id"]), "max": u["costs"].size(),
			"verb": String(u["name"]).to_lower(), "price": cost, "info": SHORT.get(u["id"], ""),
			"act": func(): return g._buy(u["id"]), "done": SHORT.get(u["id"], "Готово"), "fail": "Больше некуда",
			"solid": Rect2(at.x - 20, at.y - 18, 40, 22)})
	out.append({"kind": "chest", "pos": Vector2(600, 530), "r": 62.0, "verb": "спрятать 50 под пол", "info": "под полом: %d" % g.stash["coins"],
		"act": func(): return g._stash_activate(0), "done": "Спрятано", "fail": "Нечего прятать",
		"alt": "достать", "alt_act": func(): return g._stash_activate(1), "solid": Rect2(570, 506, 60, 30)})
	var cx := 0
	for cid in g.CLOTHES.keys():
		var cd: Dictionary = g.CLOTHES[cid]
		var own: bool = cid in g.clothes_own
		if not own and int(cd["price"]) < 0 or cid in g.Suits.NEW:
			continue      # новая броня висит на стойке (suits.gd)
		var worn: bool = g._wearing(cid)
		var o := {"kind": "cloth", "id": cid, "pos": Vector2(678 + cx * 55, 534), "r": 46.0, "worn": worn,
			"hid": g._stash_has("cloth", cid), "info": cd.use if cid in ["lamellar","leather"] else "",
			"verb": ("снять" if worn else "надеть") if own else "купить: " + String(cd["name"]).to_lower(),
			"price": -1 if own else int(cd["price"]),
			"act": func(): return g._cloth_activate(cid)}
		if own and cid == "uniform":
			var idx := _stash_index(g, "cloth", cid)
			o["alt"] = "достать из-под пола" if o["hid"] else "спрятать под пол"
			o["alt_act"] = func(): return g._stash_activate(idx)
		out.append(o)
		cx += 1
	out.append({"kind": "bed", "pos": Vector2(1110, 530), "r": 66.0, "verb": "спать", "info": "до вечера" if g._clock_is_day() else "до утра",
		"act": func(): g._sleep(), "done": "Выспался"})


const SHORT := {"hp": "+1 сердце", "quiet": "тише шаги", "wind": "дыхание быстрее", "edge": "оружие крепче", "picks": "замки легче", "fingers": "крадёшь быстрее"}
# где стоит мебель в комнатах
const SLOTS := {
	"living:0": Vector2(980, 540), "bedroom:0": Vector2(200, 230), "kitchen:0": Vector2(140, 540), "kitchen:1": Vector2(300, 540),
	"trophy:0": Vector2(1400, 230), "trophy:1": Vector2(1512, 230), "trophy:2": Vector2(1624, 230),
}


func _rooms(g, out: Array) -> void:
	for r in g.ROOMS:
		var id: String = r["id"]
		if not is_open(g, id):
			if not DOORS.has(id):
				continue
			var d: Rect2 = DOORS[id]
			var idx := _home_index(g, id, -1)
			# подходим к двери из зала: точка у самого порога
			var hall := floor_of("living")
			var near := Vector2(clampf(d.get_center().x, hall.position.x + 14.0, hall.end.x - 14.0), clampf(d.get_center().y + 30.0, hall.position.y, hall.end.y - 6.0))
			out.append({"kind": "door", "id": id, "pos": d.get_center() + Vector2(0, 30), "near": near, "r": 70.0,
				"verb": "открыть: " + String(r["name"]).to_lower(), "price": int(r["cost"]),
				"act": func(): return g._home_activate(idx), "done": "Открыто"})
			continue
		for i in r["slots"].size():
			var key := "%s:%d" % [id, i]
			var want: String = r["slots"][i]
			var at: Vector2 = SLOTS[key]
			var fd: Dictionary = g.FURN[want]
			var idx := _home_index(g, id, i)
			if g.placed.has(key):
				var there := spot(g, key, at)
				var fo := {"kind": "furn", "id": want, "key": key, "pos": there, "r": 58.0, "verb": "переставить", "act": func(): _take(g,key)}
				if want == "tahta":
					fo["verb"] = "спать"
					fo["act"] = func(): g._sleep()
					fo["done"] = "Выспался"
					fo["alt"] = "переставить"
					fo["alt_act"] = func(): _take(g,key)
				elif want == "kazan":
					fo["verb"] = "варить " + String(RECIPES[g.Dishes.pot]["name"])
					fo["info"] = _need_text(g, g.Dishes.pot)
					fo["act"] = func(): return start_cook(g, g.Dishes.pot)
					fo["fail"] = "Нет продуктов"
					fo["alt"] = "переставить"
					fo["alt_act"] = func(): _take(g,key)
				out.append(fo)
				continue
			var stock := int(g.furn_stock.get(want, 0))
			out.append({"kind": "slot", "id": want, "pos": at, "r": 58.0,
				"verb": ("поставить: " if stock > 0 else "купить: ") + String(fd["name"]).to_lower(),
				"price": -1 if stock > 0 else int(fd["price"]),
				"act": func(): return g._home_activate(idx), "done": "Готово"})
	if is_open(g, "garden"):
		g._ensure_beds()
		for i in g.BEDS:
			out.append(garden_bed(g, g.beds[i], Vector2(1420 + i * 112, 500)))
		out.append({"kind": "seeds", "pos": Vector2(1400, 608), "r": 48.0, "verb": "другие семена",
			"info": g.CROPS[g.seed_pick]["name"],
			"act": func(): next_seed(g)})
		out.append({"kind": "pantry", "pos": Vector2(1660, 608), "r": 48.0, "verb": "поесть из запасов", "count": g.pantry.size(),
			"act": func(): return g._garden_act(g.BEDS), "done": "Вкусно", "fail": "Пусто или сыт"})


func next_seed(g) -> void:
	var order := ["sabzi", "piyoz", "qovun"]
	g.seed_pick = order[(order.find(g.seed_pick) + 1) % 3]


# грядка в логове или на своём участке
func garden_bed(g, b: Dictionary, at: Vector2) -> Dictionary:
	var st: String = g._bed_state(b)
	var o := {"kind": "bed_plot", "pos": at, "r": 58.0, "state": st, "dry": int(b["watered"]) < g.day_n,
		"crop": b["crop"], "grow": b["grow"], "act": func(): return g._bed_act(b)}
	match st:
		"empty":
			o["verb"] = "посадить: " + String(g.CROPS[g.seed_pick]["name"]).to_lower()
			o["price"] = int(g.CROPS[g.seed_pick]["seed"])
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
	return o


func _pets(g, out: Array) -> void:
	var open := is_open(g, "pen")
	out.append(pet_shop(g, Vector2(1150, 974) if open else Vector2(540, 408)))
	for i in g.pen.size():
		# звери не стоят столбом: переступают туда-сюда
		out.append(beast(g, i, Vector2(580 + i * 150 + sin(g.time * 0.7 + i * 2.0) * 34.0, 994) if open else [Vector2(668, 414), Vector2(700, 470), Vector2(640, 470), Vector2(716, 414)][i % 4]))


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
			glad = {"id": i, "t": g.time}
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
		"sell": func(): g._pen_sell(i), "sell_price": int(an["price"]), "sale_item": a}
	if not own and int(a["hid"]) == 0:
		o["cover"] = an["cover"]
		o["cover_act"] = func(): g._pen_hide_mark(i)
	return o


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
	pops = [{"text": text, "pos": at, "t": 1.4}]


func use(g, o: Dictionary, alt: bool = false) -> void:
	var cb: Callable = o["alt_act"] if alt else o["act"]
	var price: int = o.get("price", -1)
	var before: int = g.bank
	g.lair_msg_t = 0.0
	var ok = cb.call()
	used = true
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


func update(g, dt: float) -> void:
	for p in pops:
		p["t"] -= dt
		p["pos"].y -= 20.0 * dt
	pops = pops.filter(func(p): return p["t"] > 0.0)
	var list := objects(g)
	var solids := []
	for o in list:
		if o.has("solid"):
			solids.append(o["solid"])
	motion = g.inp["move"].limit_length(1.0)
	g.Meals.tick_home(g, dt)
	if not g.smithy.work.is_empty():
		motion = Vector2.ZERO
		_order_reveal = 0.0
		_sale_target = {}
		g.smithy.update(g, dt)
		return
	if not cook.is_empty():
		motion = Vector2.ZERO
		_order_reveal = 0.0
		_sale_target = {}
		_tick_cook(g, dt)
		return
	if motion.length() > 0.0:
		face = motion
		var before := pos
		pos = walk(g, pos, motion * SPEED * dt, solids)
		gait = fposmod(gait+pos.distance_to(before)/5.0,12.0)
		motion = before.direction_to(pos)
	if carry != "":
		_order_reveal = 0.0
		_sale_target = {}
		if g.inp.get("throw",false):
			turn = (turn+1)%4
		elif g.inp.get("left_click",false) and PLACE_CELLS[2].has_point(g.get_viewport().get_mouse_position()):
			cancel(g)
		elif g.inp["interact"] or g.inp.get("left_click",false):
			drop(g)
		return
	if g.inp.get("bite", false):
		g.Meals.home(g, self)
		return
	var near := nearest(list)
	var pointer: Vector2 = g.get_viewport().get_mouse_position()
	_sale_rearm_t = maxf(0.0, _sale_rearm_t - dt)
	if _sale_origin.distance_squared_to(pointer) > SALE_REAIM_SQ:
		_sale_origin = Vector2.INF
		_sale_rearm_t = 0.0
	var repeats_sale: bool = _sale_origin.is_finite() and (_sale_rearm_t > 0.0 or g.inp.get("left_double", false))
	var prev_sale := _sale_target
	_sale_target = near.get("sale_item", {})
	if near.is_empty():
		_order_reveal = 0.0
		return
	if near.has("sell") and is_same(prev_sale, _sale_target) and g.inp.get("left_click", false) and not repeats_sale and _sale_box(g, near).has_point(pointer + cam(g)):
		near["sell"].call()
		# Следующий зверь может занять ту же точку. Повтор по тому же месту не
		# обращаем в продажу другого зверя, пока жест не закончился.
		_sale_target = {}
		_sale_origin = pointer
		_sale_rearm_t = SALE_REARM_SECONDS
		used = true
		g.lair_msg_t = 3.0
	elif near["kind"] == "exit" and g.inp.get("map", false):
		use(g, near, true)
	elif g.inp["interact"] or (g.inp.get("left_click",false) and not near.has("sell") and (pointer+cam(g)).distance_to(near.pos-Vector2(0,22))<52):
		use(g, near)
	elif (g.inp.get("throw",false) or (g.inp["steal2"] and near["kind"]!="exit")) and near.get("alt","")!="":
		use(g, near, true)
	elif g.inp["cover"] and near.has("cover"):
		near["cover_act"].call()
		g.lair_msg_t = 3.0
	# Когда уже принят заказ, предыдущая плашка не остаётся даже на кадр.
	if g.mode == "lair" and _unclaimed_order_focused(g, near):
		_order_reveal = minf(_order_reveal + dt / ORDER_REVEAL, 1.0)
	else:
		_order_reveal = 0.0


func _unclaimed_order_focused(g, near: Dictionary) -> bool:
	return carry == "" and cook.is_empty() and near.get("kind", "") == "board" and g.streets.job < 0


# ---------- рисование ----------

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


func draw(g, c) -> void:
	c.draw_rect(Rect2(cam(g), Vector2(1280, 720)), Color("0b0710"))
	for id in ROOM_ART:
		var at: Vector2 = ROOM_ART[id][1]
		c.draw_texture_rect(tex[id], Rect2(at, tex[id].get_size() * 1.5), false)
	for id in DOORS:
		var d: Rect2 = DOORS[id]
		if is_open(g, id):
			c.draw_rect(d, Color("5a4334"))
			c.draw_rect(d, Color("2a1c14"), false, 4.0)
			for k in range(4,int(d.size.y)-6,12):
				c.draw_rect(Rect2(d.position+Vector2(3,k),Vector2(d.size.x-6,10)),Color("825035").lightened(0.04*(k%5)))
				c.draw_rect(Rect2(d.position+Vector2(4,k),Vector2(d.size.x-8,2)),Color("b67943"))
			for dx in [6,d.size.x-10]:
				c.draw_rect(Rect2(d.position+Vector2(dx,3),Vector2(4,d.size.y-6)),GOLD)
		else:
			# комната заперта: темно, в проёме дверь
			var a: Array = ROOM_ART[id]
			c.draw_rect(Rect2(a[1], Vector2(a[2] + 2, a[3] + 3) * 48.0), Color(0.03, 0.02, 0.07, 0.72))
			var door := Rect2(d.get_center() - Vector2(30, 46), Vector2(60, 84))
			c.draw_rect(door.grow(4), Color("20130c"))
			c.draw_rect(door, Color("7a4a28"))
			for k in 3:
				c.draw_rect(Rect2(door.position.x + 14 + k * 16, door.position.y + 4, 3, door.size.y - 8), Color("5a3418"))
			c.draw_rect(Rect2(door.position.x + 4, door.position.y + 20, 52, 6), Color("8a8a96"))
			c.draw_rect(Rect2(door.get_center() + Vector2(-7, 4), Vector2(14, 13)), Color("f2c230"))
	for id in ROOM_ART:
		if is_open(g, id):
			for t: Vector2 in torches.get(id, []):
				Pix.spr(c, "flame", t + Vector2(0, 9), 3, int(g.time * 11.0 + t.x) % 8)
	if is_open(g, "trophy"):
		g.museum.draw(g, c)
	# ковры зала
	Masonry.rug(c,Vector2(864,387),Vector2(324,252),Color("903448"))
	if is_open(g,"kitchen"):
		for i in 4:
			var p := Vector2(55+i*78,386)
			c.draw_rect(Rect2(p,Vector2(76,41)),Color("533026"))
			c.draw_rect(Rect2(p+Vector2(4,4),Vector2(68,31)),Color("92563c"))
			c.draw_rect(Rect2(p+Vector2(8,7),Vector2(60,3)),GOLD)
			Pix.spr(c,["lagan","kumgan","non","urn"][i],p+Vector2(38,39),2)
		c.draw_rect(Rect2(54,427,313,6),Color("cb8847"))

	Masonry.rug(c,Vector2(864,627),Vector2(440,120),Color("276268"))
	var list := objects(g)
	var order := list.duplicate()
	if g.net.den.friend_here(g):
		order.append({"kind": "friend", "pos": g.net.ghost.pos})
	order.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	var near := nearest(list)
	# №14 — доска только до принятия. №15 и другие подсказки рисуются точно прежним путём.
	var preview_order := _unclaimed_order_focused(g, near)
	var hero_done := false
	for o in order:
		if not hero_done and o["pos"].y > pos.y:
			_draw_me(g, c)
			hero_done = true
		if preview_order and o["kind"] == "board":
			_draw_unclaimed_orders(g, c, o["pos"])
		else:
			_draw_object(g, c, o)
	if not hero_done:
		_draw_me(g, c)
	for o in list:
		var price: int = o.get("price", -1)
		if price > 0 and o["kind"] != "scribe" and o["kind"] != "table":
			_tag(g, c, o["pos"] + Vector2(0, 20 if o.kind!="kit" else (20 if g.KIT_ORDER.find(o.id)%2 else 0)), price)
	if preview_order:
		_draw_unclaimed_order_prompt(g, c, near)
	elif carry == "" and cook.is_empty() and g.smithy.work.is_empty():
		_draw_prompt(g, c, near)
	elif carry != "":
		_preview(g,c,list)
	if not cook.is_empty():
		draw_cook(g, c)
	for p in pops:
		_text(c, p["text"], p["pos"], 18, Color(1, 0.93, 0.7, clampf(p["t"], 0.0, 1.0)))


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


func _draw_unclaimed_orders(_g, c, at: Vector2) -> void:
	var b := Vector2(at.x,64)
	c.draw_rect(Rect2(b+Vector2(-54,-36),Vector2(108,76)),Color("130f14"))
	c.draw_rect(Rect2(b+Vector2(-51,-34),Vector2(102,70)),Color("5f3d2c"))
	c.draw_rect(Rect2(b+Vector2(-48,-31),Vector2(96,64)),Color("9e6d44"),false,2)
	c.draw_rect(Rect2(b+Vector2(-44,-27),Vector2(88,56)),Color("584333"))
	for y in [-22,-3,15]:
		c.draw_line(b+Vector2(-43,y),b+Vector2(43,y),Color("433229"))
	for k in range(3):
		var r := Rect2(b+Vector2(-40+k*27,-20+(k%2)*7),Vector2(22,34))
		c.draw_rect(r.grow(1),Color("302521"))
		c.draw_rect(r,Color("eacb8d").darkened(k*0.06))
		c.draw_line(r.position+Vector2(3,8),r.position+Vector2(18,8),Color("94724a"))
		for j in range(3):
			var sy := 13.0+j*5.0
			c.draw_line(r.position+Vector2(3,sy),r.position+Vector2(15-j%2*4,sy),Color("a2835c"))
		c.draw_circle(r.position+Vector2(10,2),2,Color("a9623d"))
	c.draw_circle(b+Vector2(29,12),4,Color("9b5146"))
	for x in [-47,47]:
		for y in [-30,30]:
			c.draw_rect(Rect2(b+Vector2(x-2,y-2),Vector2(4,4)),Color("75a49a"))


func _draw_unclaimed_order_prompt(g, c, o: Dictionary) -> void:
	var t := smoothstep(0.0, 1.0, _order_reveal)
	if t <= 0.0:
		return
	var at: Vector2 = o["pos"]
	var off: Vector2 = cam(g)
	var width := 298.0
	var top := at.y+36.0-7.0*(1.0-t)
	var x := clampf(at.x-width*0.5,off.x+8.0,off.x+1272.0-width)
	var r := Rect2(x,top,width,84)
	var cut := 8.0
	var outline := PackedVector2Array([r.position+Vector2(cut,0),Vector2(r.end.x-cut,r.position.y),Vector2(r.end.x,r.position.y+cut),
		Vector2(r.end.x,r.end.y-cut),r.end-Vector2(cut,0),Vector2(r.position.x+cut,r.end.y),Vector2(r.position.x,r.end.y-cut),r.position+Vector2(0,cut)])
	c.draw_rect(r.grow(3),Color(0.05,0.03,0.05,0.45*t))
	c.draw_colored_polygon(outline,Color(Color("152328"),t))
	outline.append(outline[0])
	c.draw_polyline(outline,Color(Color("ba9466"),t),1.0,true)
	c.draw_line(Vector2(x+10,top+41),Vector2(x+width-10,top+41),Color(Color("365758"),t))
	var f: Font = g.title_screen.MOSAIC
	var mf: Font = g.title_screen.TILE_INLAY
	var title := "ДОСКА ЗАКАЗОВ"
	var headline := Vector2(x+width*0.5-f.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x*0.5,top+31)
	c.draw_string(f,headline,title,HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color(Color("fff0d4"),t))
	c.draw_string(mf,headline,title,HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color(Color("54998f"),t))
	var body := ThemeDB.fallback_font
	var verb: String = o["verb"]
	var w := body.get_string_size(verb,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var tx := x+(width-w)*0.5+17.0
	var keybox := Rect2(tx-31,top+51,22,23)
	c.draw_rect(keybox,Color(Color("2b5556"),t))
	c.draw_rect(keybox,Color(Color("8ebbb0"),t),false,1)
	c.draw_string(body,keybox.position+Vector2(0,17),"E",HORIZONTAL_ALIGNMENT_CENTER,22,15,Color(Color("fff0d4"),t))
	c.draw_string(body,Vector2(tx,top+69),verb,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(Color("fff0d4"),t))


func _sale_box(g, o: Dictionary) -> Rect2:
	var at: Vector2 = o["pos"]
	var off := cam(g)
	return Rect2(clampf(at.x - 78.0, off.x + 8.0, off.x + 1116.0), at.y - 74.0, 156.0, 28.0)


func _draw_sale(g, c, o: Dictionary) -> void:
	var r := _sale_box(g, o)
	var hover := r.has_point(mouse(g))
	var ink := Color("ffe9a0")
	c.draw_rect(r, Color("2b5556") if hover else Color("152328"))
	c.draw_rect(r, Color("a6c5a6") if hover else Color("906e4e"), false, 1.0)
	var label := "Продать · %d" % int(o["sell_price"])
	_text(c, label, r.get_center() + Vector2(0,6), 16, ink)


func _draw_prompt(g, c, o: Dictionary) -> void:
	if o.is_empty():
		return
	var f := ThemeDB.fallback_font
	var line := "E  " + String(o["verb"])
	if o.get("alt", "") != "":
		line += "     %s  %s" % ["ПКМ", o["alt"]]
	if o.has("cover"):
		line += "     C  " + String(o["cover"])
	var price: int = o.get("price", -1)
	var info: String = o.get("info", "")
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
	var top := at.y + 34.0 if at.y < 225.0 and g.mode == "lair" else at.y - 108.0 - height + 28.0
	if g.mode == "play":
		top = maxf(cam(g).y + 70.0, at.y - float(o.get("up", 66.0)) - height)
	var x := at.x - width / 2.0
	var off := cam(g)
	x = clampf(x, off.x + 8.0, off.x + 1272.0 - width)
	c.draw_rect(Rect2(x, top, width, height), Color(0.04, 0.03, 0.08, 0.9))
	c.draw_rect(Rect2(x, top, width, height), Color(0.96, 0.8, 0.5, 0.7), false, 2.0)
	c.draw_string(f, Vector2(x + 9, top + 20), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9a0"))
	if price > 0:
		Pix.spr_center(c, "coin", Vector2(x + 9 + w + 5, top + 13), 2)
		c.draw_string(f, Vector2(x + 9 + w + 18, top + 20), str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, GOLD if g.bank >= price else Color("d07060"))
	if info != "":
		c.draw_string(f, Vector2(x + 9, top + 39), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.65))
	if o.has("sell"):
		_draw_sale(g, c, o)


func _draw_object(g, c, o: Dictionary) -> void:
	var p: Vector2 = o["pos"]
	match o["kind"]:
		"friend":
			g.net.den.draw_friend(g, c)
		"exhibit":
			g.museum.draw_item(g, c, o, absf(pos.x - p.x) < 15.0 and pos.distance_to(p) < 44.0)
		"bounty":
			if g.bounty.gold > 0:
				g.bounty.paper(c, p + Vector2(0, -68), g.bounty.gold, 1.15, 0.03)
		"elder_stone":
			g.runes.draw_home(g, c, p)
		"anvil", "melt":
			g.smithy.draw(g, c, o)
		"lessons":
			Pix.shadow(c, p, 22.0, 0.4)
			Pix.spr(c, "straw", p + Vector2(0, 4), 3)
		"exit":
			# лестница наверх в северной стене
			c.draw_rect(Rect2(p.x - 40, 14, 80, 92), Color("20130c"))
			c.draw_rect(Rect2(p.x - 34, 20, 68, 86), Color("0d0a14"))
			for k in 6:
				c.draw_rect(Rect2(p.x - 30 + k * 2, 96 - k * 14, 60 - k * 4, 6), Color("d8a860").darkened(k * 0.11))
			c.draw_rect(Rect2(p.x - 40, 10, 80, 8), GOLD)
		"kit":
			var kd: Dictionary = g.KITS[o["id"]]
			c.draw_rect(Rect2(p.x - 21, p.y-95, 42, 67), Color(0.1, 0.05, 0.03, 0.55))
			Pix.weapon(c, String(g.WEAPONS[kd["wid"]]["spr"]), Vector2(p.x, p.y-38), -PI / 2.0 + 0.12, 2 if o.id in ["crossbow","warhammer","sickle","halberd"] else 3)
			if g.kit == o["id"]:
				c.draw_rect(Rect2(p.x - 22, p.y-28, 44, 5), Color("7ee0a0"))
		"rack":
			_draw_rack(g, c, o)
		"blade":
			if not o["hid"]:
				if g._blade_known(o["id"]):
					c.draw_circle(p + Vector2(0, -52), 24.0, Color(0.45, 1.0, 0.9, 0.12))
				Pix.weapon(c, g.WEAPONS[o["id"]]["spr"], Vector2(p.x, 90), -PI / 2.0 + 0.12, 3)
			else:
				c.draw_rect(Rect2(p.x - 14, 108, 28, 6), Color("7ee0a0"))
		"board":
			c.draw_rect(Rect2(p.x - 46, 30, 92, 68), Color("20130c"))
			c.draw_rect(Rect2(p.x - 42, 34, 84, 60), Color("8a5a30"))
			for k in 3:
				c.draw_rect(Rect2(p.x - 36 + k * 27, 40 + (k % 2) * 6, 20, 26), Color("e8d4a8"))
				c.draw_rect(Rect2(p.x - 33 + k * 27, 47 + (k % 2) * 6, 14, 2), Color("6a4a2a"))
			if g.streets.job >= 0:
				c.draw_circle(Vector2(p.x + 36, 36), 7.0, Color("e0453a"))
		"scribe":
			var writing: bool = g._scribe_blade() != "" and int(g.blades_own[g._scribe_blade()]["days"]) > 0
			Pix.shadow(c, p + Vector2(0, -3), 22.0, 0.5)
			Pix.spr(c, "rig:elder:right:%s" % ("steal" if writing else "idle"), p, 3, int(g.time * (5.0 if writing else 2.0)) % (4 if writing else 2), true)
			Pix.spr(c, "keyscroll", p + Vector2(-44, -30), 2)
		"table":
			Pix.shadow(c, p + Vector2(0, -3), 40.0, 0.45)
			Pix.spr(c, "cushion", p + Vector2(-54, 24), 3)
			Pix.spr(c, "cushion", p + Vector2(54, 24), 3)
			Pix.spr(c, "table", p, 3)
			Pix.spr_center(c, "lagan", p + Vector2(0, -34), 2)
		"upgrade":
			# подставка с вещью мастера и метки купленных уровней
			Pix.shadow(c, p + Vector2(0, -2), 24.0, 0.45)
			c.draw_rect(Rect2(p.x - 22, p.y - 22, 44, 22), Color("3a2c3c"))
			c.draw_rect(Rect2(p.x - 26, p.y - 28, 52, 8), Color("8a6a7a"))
			Pix.spr_center(c, "ic_" + String(o["id"]), p + Vector2(0, -46 - absf(sin(g.time * 2.0 + p.x)) * 3.0), 3)
			var n: int = o["max"]
			for k in n:
				c.draw_rect(Rect2(p.x - n * 6 + k * 12 + 1, p.y - 14, 9, 6), GOLD if k < int(o["lv"]) else Color("1c1422"))
		"chest":
			Pix.shadow(c, p + Vector2(0, -3), 28.0, 0.45)
			Pix.spr(c, "chest", p, 3)
			var tier: int = g._coin_tier()
			if tier >= 0:
				Pix.spr(c, "coinpile", p + Vector2(-52, 14), 3, tier)
		"cloth":
			Pix.shadow(c, p + Vector2(0, -2), 18.0, 0.4)
			c.draw_rect(Rect2(p.x - 3, p.y - 44, 6, 44), Color("5a3418"))
			c.draw_rect(Rect2(p.x - 16, p.y - 4, 32, 6), Color("5a3418"))
			if not o["hid"]:
				Pix.spr_center(c, "c_" + String(o["id"]), p + Vector2(0, -44), 2)
			if o["worn"]:
				c.draw_rect(Rect2(p.x - 14, p.y + 4, 28, 5), Color("7ee0a0"))
		"mirror":
			g.dress.draw(g, c, p)
		"suits":
			g.Suits.draw_stand(g, c, p)
		"jug":
			Pix.shadow(c, p + Vector2(0, -2), 16.0, 0.45)
			Pix.spr(c, "urn", p, 3)
		"gifts":
			g.Guide.draw_shelf(c, p)
		"bed":
			Pix.shadow(c, p + Vector2(0, -3), 40.0, 0.35)
			Pix.spr(c, "kurpacha", p, 3)
		"furn":
			Pix.shadow(c, p + Vector2(0, -3), 40.0, 0.35)
			_piece(g,c,o,"f_"+String(o.id))
		"tandir":
			# глиняная печь с огнём внутри
			Pix.shadow(c, p + Vector2(0, -3), 34.0, 0.45)
			c.draw_circle(p + Vector2(0, -24), 30.0, Color("b07048"))
			c.draw_circle(p + Vector2(0, -30), 22.0, Color("c88a5a"))
			var mouth := p + Vector2(0,-29)+Vector2.DOWN.rotated(_turn(g,"tandir")*PI/2)*10
			c.draw_circle(mouth,13,Color("3a1c10"))
			c.draw_circle(mouth, 7.0 + sin(g.time * 8.0) * 1.5, Color("ff9a30"))
		"larder":
			Pix.shadow(c, p + Vector2(0, -3), 26.0, 0.4)
			Pix.spr(c, "crate", p, 3)
			Pix.spr(c, "sack", p + Vector2(30, 4), 2)
		"shop":
			Pix.shadow(c, p + Vector2(0, -3), 24.0, 0.4)
			Pix.spr(c, "crate", p, 3)
			Pix.spr(c,"divan" if o.id=="divan_blue" else o.id,p+Vector2(0,-34),2,4 if o.id=="divan_blue" else 0)
		"decor":
			_piece(g,c,o,o.id)
		"slot":
			# пустое место: пунктир и бледная вещь
			var r := Rect2(p.x - 40, p.y - 44, 80, 46)
			for k in 6:
				c.draw_rect(Rect2(r.position.x + k * 15, r.position.y, 8, 3), Color(1, 0.9, 0.6, 0.6))
				c.draw_rect(Rect2(r.position.x + k * 15, r.end.y, 8, 3), Color(1, 0.9, 0.6, 0.6))
			Pix.spr(c, "f_" + String(o["id"]), p, 3, 0, false, Color(1, 1, 1, 0.3))
		"bed_plot":
			var soil := Rect2(p.x - 40, p.y - 40, 80, 46)
			c.draw_rect(soil.grow(4), Color("3a2410"))
			c.draw_rect(soil, Color("5a3a1c") if o["state"] != "grow" or o["dry"] else Color("40260f"))
			var st: String = o["state"]
			if st in ["grow", "ripe"]:
				var frac: float = float(o["grow"]) / float(g.CROPS[o["crop"]]["days"])
				for k in 3:
					var bx := p.x - 22 + k * 22
					var hgt := 8.0 + 22.0 * frac
					c.draw_rect(Rect2(bx - 2, p.y - 8 - hgt, 4, hgt), Color("4a8a45"))
					if st == "ripe":
						c.draw_circle(Vector2(bx, p.y - 8 - hgt), 6.0, Color("e8a23a") if o["crop"] != "qovun" else Color("e0d050"))
				if st == "grow" and o["dry"]:
					c.draw_circle(Vector2(p.x, p.y - 56), 6.0, Color("5ac8f0"))
			elif st == "rot":
				c.draw_rect(Rect2(p.x - 24, p.y - 18, 48, 8), Color("2a2418"))
		"seeds":
			Pix.shadow(c, p + Vector2(0, -3), 20.0, 0.4)
			Pix.spr(c, "sack", p, 3)
		"pantry":
			Pix.shadow(c, p + Vector2(0, -3), 20.0, 0.4)
			Pix.spr(c, "crate", p, 3)
			if int(o["count"]) > 0:
				_text(c, "x%d" % o["count"], p + Vector2(0, -44), 16, GOLD)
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
				var mood := "walk" if absf(turn) > 0.45 else "sit"
				if not g._clock_is_day(): mood = "sleep"
				if o["glad"]: mood = "happy"
				Pets.sprite(c, o["id"], o["lv"], mood, int(g.time * (2.0 if mood == "sleep" else 9.0)), p, 3, turn < 0.0)
			if o.get("with", false):
				c.draw_circle(p + Vector2(0, -64), 4.0, Color("7ee0a0"))
		"fence":
			Pix.shadow(c, p + Vector2(0, -3), 22.0, 0.45)
			g._spr_rig(o["id"], PI / 2.0, "breathe", int(g.time * 5.0) % 16, p)
		"petshop":
			Pix.shadow(c, p + Vector2(0, -3), 24.0, 0.4)
			Pix.spr(c, "crate", p, 3)
			if o["id"] in ["donkey", "horse"]:
				if not Mob.draw(c, o["id"], "idle", int(g.time * 4.0), p, Vector2.RIGHT):
					g.Strangers.ass(c, "idle", int(g.time * 4.0), p, Vector2.RIGHT)
			else:
				Pets.sprite(c, o["id"], 1, "sit", int(g.time * 6.0), p + Vector2(0, -30), 3, false)
		"door":
			pass   # дверь нарисована вместе с проёмом
