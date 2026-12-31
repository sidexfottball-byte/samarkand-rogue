extends RefCounted
# Наряды по сюжету: от оборванца к эмиру. Только вид, пользы от них нет: доспех, чапан и форма надеваются поверх.
# Новый наряд приходит после своей сцены и сразу надет, пока игрок сам не выбрал другой. Сменить: зеркало в логове.
# Ткани меняет hero3d.gd по таблицам art/hero/dress (tools/blender/dress.py), стиль пишется как «hero@night_wrap».
const Pix := preload("res://pix.gd")
const Suits := preload("res://suits.gd")
const Plain := preload("res://plain.gd")
const Taken := preload("res://taken.gd")

# порядок виден сети и сохранению: новые наряды только в конец. top — что надето поверх, from — после какой сцены
const SETS := {
	"thief": {"name": "Наряд вора", "from": "school_done", "top": "", "tale": "Бирюзовый шарф и красный кушак: так одет тот, кто сдал последний урок."},
	"rags": {"name": "Лохмотья сироты", "from": "", "top": "patch", "tale": "Мешковина и заплаты. С этого всё началось."},
	"night": {"name": "Ночная тень", "from": "maid", "old": "seal", "top": "wrap", "tale": "Тёмный платок до глаз. Вор лица не показывает."},
	"guest": {"name": "Гость базара", "from": "friend", "top": "chapan_doppi", "tale": "Зелёный чапан и тюбетейка: Карим принёс, чтобы ты сошёл за купца."},
	"noble": {"name": "Бекзода", "from": "palace", "old": "letter_shahizinda", "top": "turban", "tale": "Бордовый шёлк и белая чалма. Так одеваются сыновья беков."},
	"emir": {"name": "Халат эмира", "from": "end", "top": "chapan_turban", "tale": "Парча и чалма с рубином. Зулмат-беку они больше не нужны."},
	# простая одежда с базара: в своих местах вора узнаёт меньше людей (plain.gd)
	"farmer": {"name": "Одежда дехканина", "from": "shop", "top": "doppi", "tale": "Льняная рубаха и старая тюбетейка."},
	"water": {"name": "Одежда водоноса", "from": "shop", "top": "patch", "tale": "Синяя рубаха, повязка и бурдюк за спиной."},
	"trader": {"name": "Одежда купца", "from": "shop", "top": "chapan_turban", "tale": "Полосатый халат из бекасама и белая чалма."},
	"dervish": {"name": "Хирка дервиша", "from": "shop", "top": "chapan_turban", "tale": "Халат из лоскутов и зелёная чалма."},
	"bath": {"name": "Полотенце", "from": "bath", "top": "", "tale": "Только в бане (bath.gd)."},      # не наряд: так вора видно в бане и другу по сети
	# чужие халаты с бельевой верёвки: тоже не наряды, их носят до первой встречи вплотную (robe.gd)
	"linered": {"name": "Полосатый халат", "from": "line", "top": "chapan", "tale": ""},
	"lineblue": {"name": "Стёганый халат", "from": "line", "top": "chapan", "tale": ""},
	"linegold": {"name": "Халат из адраса", "from": "line", "top": "chapan", "tale": ""},
}
const RISE := ["rags", "thief", "night", "guest", "noble", "emir"]      # от оборванца к эмиру

var coat := "guard"
var on := "thief"
var picked := false          # игрок выбрал сам: новый наряд не надеваем за него
var bought := []             # простая одежда с базара
var marks := {}              # одежда -> день, до которого её помнят


static func style(id: String, body: String, doppi: bool, masked := false) -> String:
	if body == "uniform":
		return "guard"
	var top: Array = [] if id == "thief" else Array(String(SETS[id]["top"]).split("_", false))
	if body != "":
		top.erase("chapan")
		top.append(body)
	if doppi:
		top = top.filter(func(k): return not k in ["turban", "wrap"])
		if not "doppi" in top:
			top.append("doppi")
	if masked:
		top = top.filter(func(k): return k != "turban")
		if not "wrap" in top:
			top.append("wrap")
	var name := "hero" if id == "thief" and not masked else "hero@" + id
	for l in Pix.Hero3D.LOOKS:
		if l in top:
			name += "_" + l
	return name


# вид без наряда: для прежнего рисовальщика и портретов
static func plain(look: String) -> String:
	look = look.trim_prefix("as_")
	if not "@" in look:
		return "_".join(Array(look.split("_")).map(func(l): return Suits.base(l)))
	var bits := look.get_slice("@", 1).split("_")
	bits.remove_at(0)
	var name := "hero"
	for l in bits:
		l = Suits.base(l)
		if l in ["chapan", "lamellar", "leather", "doppi"]:
			name += "_" + l
	return name


func has(g, id: String) -> bool:
	match String(SETS[id]["from"]):
		"":
			return true
		"shop":
			return id in bought
		"bath", "line":
			return false
		"school_done":
			return g.runs > 0 or g.tutor.done or g.tutor.schooled or g.tutor.legacy or g._story_seen("school_done")
		"end":
			return ["end_road", "end_throne", "end_rob"].any(func(id): return g._story_seen(id))
		var from:      # old — прежняя сцена: у кого наряд уже есть, тот его не теряет
			return g._story_seen(from) or SETS[id].has("old") and g._story_seen(SETS[id]["old"])


func owned(g) -> Array:
	return (RISE + Plain.KINDS.keys()).filter(func(id): return has(g, id))


# сцена закрыта: пришёл ли с ней наряд
func after(g, scene: String) -> void:
	for id in RISE:
		var from: String = SETS[id]["from"]
		if from != "" and (from == scene or from == "end" and scene.begins_with("end_")):
			if not picked:
				on = id
			g._say("Новый наряд: %s. %s" % [String(SETS[id]["name"]).to_lower(), "Сменить можно дома, у стойки с одеждой." if on == id else "Он ждёт дома, у стойки с одеждой."], 6.0)


func turn(g, way: int) -> bool:
	var all := owned(g)
	if all.size() < 2:
		return false
	on = all[posmod(all.find(on) + way, all.size())]
	picked = true
	g._sfx("rustle", null, -4.0)
	g._lair_say("%s. %s" % [SETS[on]["name"], "%s Узнаёт меньше людей: %s." % [SETS[on]["tale"], Plain.note(g, on)] if Plain.KINDS.has(on) and not Plain.marked(g, on) else (Plain.note(g, on) if Plain.KINDS.has(on) else SETS[on]["tale"])])
	g._save()
	return true


func object(g) -> Dictionary:
	var all := owned(g)
	var many := all.size() > 1
	var info := "%s · %d из %d" % [SETS[on]["name"], all.size(), RISE.size() + Plain.KINDS.size()]
	if Plain.KINDS.has(on):
		info = "%s · %s" % [SETS[on]["name"], Plain.note(g, on)]
	elif bought.is_empty():
		info += " · простую продаёт Ойша на Базаре"
	var o := {"kind": "mirror", "pos": Vector2(606, 650), "r": 58.0, "verb": "другой наряд" if many else "зеркало", "info": info,
		"act": func(): return turn(g, 1), "keep": true, "fail": "Новые наряды приходят с историей", "solid": Rect2(582, 634, 48, 18)}
	if many:
		o["alt"] = "предыдущий"
		o["alt_act"] = func(): return turn(g, -1)
	return o


func draw(g, c: CanvasItem, p: Vector2) -> void:
	# зеркало в резной раме, в нём сам вор
	Pix.shadow(c, p + Vector2(0, -2), 28.0, 0.45)
	c.draw_rect(Rect2(p.x - 33, p.y - 110, 66, 108), Color("3a2016"))
	c.draw_rect(Rect2(p.x - 30, p.y - 107, 60, 102), Color("8a5a2e"))
	for k in 9:
		for s: float in [-1.0, 1.0]:
			c.draw_rect(Rect2(p.x + s * 27.0 - 1.5, p.y - 102 + k * 11, 3, 5), Color("e0a848"))
	c.draw_rect(Rect2(p.x - 24, p.y - 102, 48, 92), Color("24384a"))
	c.draw_rect(Rect2(p.x - 24, p.y - 32, 48, 22), Color("3c3240"))
	var me := Pix.detailed("rig:%s:down:breathe" % g._hero_style().trim_suffix("_torch"), int(g.time * 5.0) % 16)
	c.draw_texture_rect_region(me, Rect2(p.x - 24, p.y - 98, 48, 87), Rect2((me.get_width() - 32) / 2.0, me.get_height() - 60, 32, 58), Color(0.80, 0.90, 1.0))
	c.draw_line(p + Vector2(-16, -70), p + Vector2(4, -98), Color(1, 1, 1, 0.22), 3.0)
	c.draw_line(p + Vector2(-16, -56), p + Vector2(12, -96), Color(1, 1, 1, 0.12), 2.0)
	c.draw_rect(Rect2(p.x - 36, p.y - 6, 72, 6), Color("5a3418"))
	c.draw_rect(Rect2(p.x - 32, p.y - 116, 64, 7), Color("5a3418"))


func data() -> Dictionary:
	return {"on": on, "coat": coat, "picked": picked, "bought": bought, "marks": marks}


# торговец отнял одежду с прилавка
func give_back(g, id: String) -> bool:
	if not id in bought:
		return false
	bought.erase(id)
	if on == id:
		on = "thief" if has(g, "thief") else "rags"
	return true


func restore(g, d) -> void:
	coat = "guard"
	if d is Dictionary and Taken.KINDS.has(String(d.get("coat", ""))):
		coat = String(d["coat"])
	on = "thief"
	picked = false
	bought = []
	marks = {}
	if d is Dictionary:
		for id in Array(d.get("bought", [])):
			if Plain.KINDS.has(str(id)) and not str(id) in bought:
				bought.append(str(id))
		var m = d.get("marks", {})
		if m is Dictionary:
			for id in m:
				if Plain.KINDS.has(str(id)):
					marks[str(id)] = int(m[id])
		picked = bool(d.get("picked", false))
		if SETS.has(String(d.get("on", ""))):
			on = String(d["on"])
	elif g.runs == 0 and not has(g, "thief"):
		on = "rags"
	if not has(g, on):
		on = "rags"
