extends RefCounted
# Арба (cart.gd): настоящей кнопкой доезжаем до далёкой цели. И окошки после побочных (news.gd).
#   godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=cart_test
const City := preload("res://tools/city_test.gd")
const Cart := preload("res://cart.gd")
const News := preload("res://news.gd")
const Ch := preload("res://chapter.gd")
const TS := 48.0

static var g


static func _frame(n := 1) -> void:
	for k in n:
		g.time += 1.0 / 30.0
		if g.mode == "lair":
			g._update_lair(1.0 / 30.0, false)
		else:      # эти два в игре зовёт тот же кадр, что и _update_play
			g._update_play(1.0 / 30.0)
			Cart.tick(g, 1.0 / 30.0)
			News.tick(g)


# нажать настоящую клавишу арбы
static func _press() -> void:
	var code: int = g.Opt.code("cart")
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		g._poll_input()
		_frame(2)


static func _near(name: String) -> void:
	var q: Dictionary = g.Goals.now(g)
	var to: Vector2 = g.Goals.spot(g, q)
	var t: Vector2i = g.town.tile_of(g.hero.pos)
	City._say(name, g.mode == "play" and g.hero.pos.distance_to(to) < 12.0 * TS and g.town.is_floor(t.x, t.y) and not g._blocked(g.hero.pos, 14.0), [q.get("id", ""), g.mode, g.lvl.key, int(g.hero.pos.distance_to(to) / TS)])


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	var was: Dictionary = g.story.duplicate(true)
	var pick: String = g.Goals.pick
	g.save_path = "user://cart_test.json"
	g.story = {"seen": ["prologue"], "letters": [], "fence": "spare", "friend": true, "keys": true, "ending": "", "scenes": ["bazaar", "weight", "belt", "shard", "lavka", "remont"], "beast": false}
	g.Bosses.restore(null)
	g.Bosses.beaten["bazaar"] = "sly"
	g.Yard.fresh()
	g.Goals.pick = ""
	g.inp["sneak"] = false
	g.inp["move"] = Vector2.ZERO
	City._fresh("bazaar")
	g.Guides.force = true
	g.enemies = []
	_frame(3)
	var q: Dictionary = g.Goals.now(g)
	City._say("цель в другом районе", not q.is_empty() and Cart.far(g), [q.get("id", ""), g.lvl.key])
	City._say("объяснение висит, пока не ездил", not g.Guides.done(g, "cart"))
	# погоня не пускает
	var from: Vector2 = g.hero.pos
	g.wanted = true
	City._say("в розыске арбакеш не везёт", Cart.why(g) != "" and not Cart.ride(g) and g.hero.pos == from, Cart.why(g))
	g.wanted = false
	g.hero.carry = {"kind": "sack"}
	City._say("с ношей не везёт", Cart.why(g) != "")
	g.hero.carry = null
	_press()
	_near("N довезла к цели")
	City._say("район сменился", g.lvl.key != "bazaar", g.lvl.key)
	City._say("арба выучена", g.Guides.done(g, "cart"))
	City._say("рядом уже не предлагает", not Cart.far(g), g.hero.pos.distance_to(g.Goals.spot(g, g.Goals.now(g))) / TS)
	# ко всем целям, что есть, можно доехать и встать на пол
	g.story["scenes"] = g.story["scenes"] + ["kuznya_hello"]
	for k: Dictionary in g.Goals.left(g):
		g.Goals.pick = k["id"]
		g.hero.pos = (g.town.cell_off("home") + Vector2(30.0, 20.0)) * TS
		g.town.stream(g, 1.0)
		g.enemies = []
		g.wanted = false
		if Cart.far(g):
			City._say("доехал к цели " + str(k["id"]), Cart.ride(g))
			g.enemies = []
			_near("стоит у цели " + str(k["id"]))
	g.Goals.pick = ""
	# из логова
	g._enter_lair()
	g.scene = null
	g.Talk.close()
	City._say("из логова тоже зовёт", g.mode == "lair" and Cart.far(g), g.mode)
	_press()
	_near("из логова довезла")
	# окошко после побочного задания
	g.enemies = []
	g.Talk.close()
	News.after(g, "kuznya")
	News.after(g, "weight")
	City._say("записано только про побочное", g.story["news"] == ["kuznya"], g.story.get("news"))
	_frame(2)
	City._say("открылось и объясняет крюк", g.Talk.on != null and g.story["news"].is_empty() and "ПКМ" in News.words(g, "kuznya")[2], g.Talk.on != null)
	g.Talk.close()
	for id in ["karvon", "kishlak", "gilam", "mozaika", "kitob"]:
		City._say("есть объяснение: " + id, News.words(g, id).size() == 3)
	# в проверках и в гостях окошек и арбы нет
	g.Guides.force = false
	News.after(g, "karvon")
	City._say("проверкам не мешает", g.story["news"].is_empty(), g.story["news"])
	g.Goals.pick = pick
	g.story = was
	return "cart ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]
