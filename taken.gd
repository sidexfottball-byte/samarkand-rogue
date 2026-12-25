extends RefCounted
# Одежда с тела: что было на человеке, то вор и наденет, и лицо останется своё (art/people/as_*, tools/blender/people.py).
# На воре одна чужая одежда: id «uniform», чья она — в dress.coat. Лишняя лежит в сумке добычей cl_*: её носят, прячут и продают в своей лавке.
# places — где в ней сойдёшь за своего (правила те же, что у простой одежды, plain.gd). guard — форма стражи.
const KINDS := {
	"guard": {"name": "Форма стражника", "who": "стражника", "guard": true},
	"watch": {"name": "Форма дозорного", "who": "дозорного", "guard": true},
	"shield": {"name": "Форма щитоносца", "who": "щитоносца", "guard": true},
	"archer": {"name": "Форма лучника", "who": "лучника", "guard": true},
	"captain": {"name": "Форма сотника", "who": "сотника", "guard": true},
	"bandit": {"name": "Одежда разбойника", "who": "разбойника", "places": ["slums", "oldgrave"], "gang": true},
	"merchant": {"name": "Халат купца", "who": "купца", "places": ["bazaar", "caravan", "rich"]},
	"smith": {"name": "Одежда кузнеца", "who": "кузнеца", "places": ["craft", "bazaar"]},
	"cook": {"name": "Одежда повара", "who": "повара", "places": ["bazaar", "mahalla", "home"]},
	"elder": {"name": "Халат аксакала", "who": "аксакала", "places": ["mahalla", "home", "village", "registan"]},
	"changer": {"name": "Парча менялы", "who": "менялы", "places": ["rich", "bazaar", "registan"]},
	"citizen": {"name": "Халат горожанина", "who": "горожанина", "places": ["home", "mahalla", "registan", "bibi"]},
	"citizen2": {"name": "Одежда подмастерья", "who": "подмастерья", "places": ["craft", "mahalla", "home"]},
	"dervish": {"name": "Хирка с тела", "who": "дервиша", "places": ["registan", "shahizinda", "gur", "bibi", "oldgrave"]},
	"saqqo": {"name": "Одежда водоноса", "who": "водоноса", "places": ["craft", "slums", "observatory"]},
	"dorboz": {"name": "Костюм канатоходца", "who": "канатоходца", "places": ["registan", "bazaar"]},
}


static func suit(g) -> String:
	return g.dress.coat if g.worn.get("body", "") == "uniform" else ""


static func guard(g) -> bool:
	return KINDS.get(suit(g), {}).has("guard")


static func style_of(e) -> String:
	return e.style if KINDS.has(e.style) else (e.type if e.style == "" and KINDS.has(e.type) else "")


static func near(g, at: Vector2) -> Dictionary:
	for e in g.enemies:
		if e.dead and not e.stripped and not e.straw and e.type != "hound" and e.boss == "" and not e.job.has("brain") and not e.body_hidden and e.pos.distance_to(at) < 70.0:
			var who := style_of(e)
			if who != "":
				return {"type": "strip", "obj": e, "label": "Переодеться: " + String(KINDS[who]["name"]).to_lower()}
	return {}


# снял с тела и сразу надел; прежняя чужая одежда уходит в сумку
static func strip(g, e) -> void:
	var who := style_of(e)
	if who == "":
		return
	e.stripped = true
	bare(g, e)
	wear(g, who)
	g._noise(g.hero.pos, 1.2 * g._quiet_k(), true)
	g._float(String(KINDS[who]["name"]) + "!", g.hero.pos + Vector2(-60, -100), Color("f4d03f"))
	g._say("Надето: %s. %s" % [String(KINDS[who]["name"]).to_lower(), use(who)], 5.0)


# раздетый лежит в нижней рубахе
static func bare(g, e) -> void:
	if g.Pix.Hero3D.on and g.Pix.Hero3D.Crowd.HAND.has("shirt"):
		e.style = "shirt"


static func use(who: String) -> String:
	var k: Dictionary = KINDS[who]
	if k.has("guard"):
		return "Стража издали примет за своего."
	return "Разбойники не тронут первыми." if k.has("gang") else "На своём месте на тебя меньше смотрят."


static func wear(g, who: String) -> void:
	var h = g.hero
	if has(g):
		pack(g, g.dress.coat)
	if not "uniform" in g.clothes_own and not "uniform" in h.new_clothes:
		h.new_clothes.append("uniform")
	g.Bodies.dressed(g)
	g.Robe.shed(g)
	g.dress.coat = who
	if g.worn["body"] != "uniform":
		g.Suits.fit(g, g.worn["body"], "uniform")
	g.worn["body"] = "uniform"
	h.burned = false
	h.cover_t = 0.0


static func has(g) -> bool:
	return g.Bodies._has_uniform(g)


static func pack(g, who: String) -> void:
	g.hero.bag.append({"id": "cl_" + who, "from": ""})


# чужую одежду, что на воре или при нём, сложить в сумку товаром
static func fold(g) -> bool:
	if not has(g):
		return false
	var who: String = g.dress.coat
	if g.worn["body"] == "uniform":
		g.Bodies.swap(g, "body")
	g.hero.new_clothes.erase("uniform")
	g.clothes_own.erase("uniform")
	pack(g, who)
	return true


# из сумки на себя
static func from_bag(g, i: int) -> bool:
	if g.Bath.on or i < 0 or i >= g.hero.bag.size():
		return false
	var id: String = g.hero.bag[i]["id"]
	if not id.begins_with("cl_") or not KINDS.has(id.substr(3)):
		return false
	var it: Dictionary = g.hero.bag[i]
	g.hero.bag.remove_at(i)
	g._carry_release(it)
	wear(g, id.substr(3))
	return true


# разбойник видит своего
static func kin(g, e) -> bool:
	return e.gang and suit(g) == "bandit" and not g.hero.burned and not g.wanted


static func fits(g, place: String) -> bool:
	return place in KINDS.get(suit(g), {}).get("places", [])


static func style(g) -> String:
	var who: String = g.dress.coat
	return "as_" + who if g.Pix.Hero3D.on and g.Pix.Hero3D.Crowd.HAND.has("as_" + who) else who


# значок: халат и шапка тех же красок, что на человеке
static func icon(who: String) -> Image:
	var st: Dictionary = preload("res://rig.gd").STYLES[who]
	return preload("res://fine.gd").rim(preload("res://things.gd")._robe(st["robe"], st["trim"], st["sash"], true, st.get("hatc", Color("f4efe6"))))
