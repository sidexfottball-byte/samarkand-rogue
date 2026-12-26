extends RefCounted
# Мелочи 26 декабря: --scn --district=city --only=trifles_test
# Любая еда возвращает сердечки, кошка не убивает стражу, у каждого оружия своя атака и прочность, броня с наковальни.
const City := preload("res://tools/city_test.gd")
static var g


static func _ok(n: String, yes: bool, more = "") -> void:
	City._say(n, yes, more)


static func _foe(off: Vector2, type := "guard"):
	var e = g._enemy(type, 0.0, 0.0, [])
	e.pos = g.hero.pos + off
	e.state = "chase"
	e.alert = 1.0
	e.stun = 999.0
	return e


static func _forge(id: String) -> bool:
	for r in g.smithy.todo(g):
		if r["id"] == id and not r.has("temper") and not r.has("armor"):
			if not g.smithy.start(g, r):
				return false
			for k in g.smithy.HITS:
				g.smithy.strike(g, true)
			return true
	return false


static func run(game) -> String:
	g = game
	City.g = g
	City.bad = []
	City._fresh("registan")
	var M = g.Mettle
	var h = g.hero
	h.max_hp = 6
	_food(h)
	_cat(h)
	_arms(M, h)
	_armour()
	_nets()
	M.restore(null)
	g.city_on = false
	g._new_run()
	return "trifles ok=%s bad=%s" % [City.bad.is_empty(), str(City.bad)]


# ---------- еда ----------

static func _food(h) -> void:
	for id in g.GOODS:
		if g.GOODS[id]["kind"] != "food":
			continue
		h.hp = 1
		g.hunger = 100.0          # сытый, но раненый: всё равно лечит
		g._eat(id, false)
		_ok("лечит " + id, h.hp == mini(6, 1 + int(g.GOODS[id]["heal"])) and h.hp > 1, h.hp)
		_ok("вспыхнуло " + id, int(g.Meals.mended.get("to", 0)) == h.hp)
		g.Meals.stop(g)
	h.hp = 1
	g._eat("plov", true)
	_ok("тухлое не лечит", h.hp == 1)
	g.Meals.stop(g)
	h.sick_t = 0.0
	# X: из сумки
	h.hp = 2
	h.inv = [{"k": "food", "id": "samsa", "bad": false}]
	_ok("X из сумки", g.Meals.bite(g) and h.hp == 3, h.hp)
	g.Meals.stop(g)
	# чайхана: сел за стол
	h.hp = 2
	h.coins = 200
	g.Dishes.serve(g, "shurpa")
	_ok("чайхана", h.hp == 5, h.hp)
	g.Meals.stop(g)
	# миска с подноса, чужой стол, запасы, овощ из сумки, лепёшка из чужого сундука
	for what in ["tray", "table", "pantry", "pouch", "bundle"]:
		h.hp = 2
		g.hunger = 40.0
		g.Meals.crumbs = 0.0
		var p: Dictionary
		match what:
			"tray":
				p = g._prop("grapes_plate", 9.0, 9.0, [], false, "snack", {"label": "Блюдо", "food": "Инжир", "fill": 12, "time": 0.6})
				g._take_prop(p)
			"table":
				p = g._prop("grapes_plate", 9.0, 9.0, [], false, "snack", {"label": "Плов", "food": "Плов", "fill": 0, "time": 0.9, "meal": "plov", "eat": true})
				g._take_prop(p)
				g.Meals.stop(g)
			"pantry":
				g.pantry = [{"id": "piyoz", "day": g.day_n}]
				g._eat_pantry()
			"pouch":
				g.Pouch.give(g, "herb:sabzi")
				g.Pouch.eat(g, "sabzi")
			"bundle":
				g.hunger = 1.0
				h.snack = 1
				g._update_hunger(0.01)
		_ok("сердечко " + what, h.hp >= 3, h.hp)
	# мелочь копится: лимон и яблоко с ветки
	h.hp = 2
	g.Meals.crumbs = 0.0
	for k in 3:
		g.Meals.feed(g, 4.0)
	_ok("крошки складываются", h.hp == 3, h.hp)
	h.hp = 6
	g.hunger = 100.0
	_ok("сыт и цел", g.Meals.full(g) and g.Meals.feed(g, 20.0) == 0 and h.hp == 6)


# ---------- кошка и стража ----------

static func _cat(h) -> void:
	g.live = true
	h.weapon = null
	h.blade_on = ""
	_ok("здоровье стражи", ["guard", "archer", "watch", "shield"].map(func(t): return _foe(Vector2(900, 900), t).hp) == [6, 4, 7, 7])
	for lv in [1, 2, 3]:
		var e = _foe(Vector2(60, 0))
		var a := {"kind": "cat", "lv": lv, "pos": h.pos, "st": "leap", "glad": 9.0, "foe": e}
		g.Pets._ready_pet(a)
		g.Dishes.on = "shashlik"
		g.Dishes.left = 50.0
		for k in 2:
			g.Pets._bite(g, a, e, Vector2.RIGHT)
		_ok("два взмаха %d" % lv, e.hp >= 5, e.hp)
		for k in 60:
			g.Pets._bite(g, a, e, Vector2.RIGHT)
		_ok("не убивает %d" % lv, e.hp == 1 and not e.dead, e.hp)
		e.gone = true
		e.dead = true
	g.Dishes.restore(null)
	# тихо со спины: одним ударом при любом здоровье
	for type in ["guard", "archer", "watch", "shield"]:
		for q in g.enemies:
			q.dead = true
		var e = _foe(Vector2(40, 0), type)
		e.state = "patrol"
		e.alert = 0.0
		e.stun = 0.0
		e.face = 0.0
		h.face = 0.0
		g.kit = "knife"
		_ok("со спины " + type, g._quiet_takedown(62.0) and e.dead)


# ---------- оружие ----------

static func _arms(M, h) -> void:
	for w in g.WEAPONS:
		_ok("атака " + w, M.ATK.has(w) and int(M.ATK[w]) / 10 == int(g.WEAPONS[w]["dmg"]), M.ATK.get(w, 0))
		if w != "fist":
			_ok("прочность " + w, M.life(w) > 0 and (int(g.WEAPONS[w]["max"]) > 0 or M.LIFE.has(w)))
	# десятые копятся: дерево 14, пять ударов — семь жизней
	for q in g.enemies:
		q.dead = true
	g.runes.restore({})
	g.smithy.restore({})
	g.up = {}
	h.holster = false
	var hits := func(id: String, n: int) -> int:
		h.weapon = {"id": id, "dur": 99, "max": 99, "src": ""}
		var e = _foe(Vector2(50, 0), "archer")
		e.hp = 200
		e.armed = false
		g.fx.by = "cut"
		for k in n:
			g._hurt_enemy(e, int(g.WEAPONS[id]["dmg"]), Vector2.RIGHT, 0.0)
		g.fx.by = ""
		var lost: int = 200 - e.hp
		e.dead = true
		return lost
	for id in ["wood_sabre", "stone_sabre", "sabre", "spear", "dagger", "axe"]:
		_ok("десять ударов " + id, hits.call(id, 10) == int(M.ATK[id]), hits.call(id, 10))
	# чужое ломается, своё тупится и бьёт вполовину
	M.restore(null)
	h.weapon = {"id": "sabre", "dur": 2, "max": 30, "src": ""}
	g._use_weapon()
	g._use_weapon()
	_ok("чужое сломалось", h.weapon == null)
	g.kits_own = ["knife", "warhammer"]
	g.kit = "warhammer"
	for k in M.life("warhammer") + 5:
		g._use_weapon()
	_ok("своё затупилось", M.dull(g) and M.left("warhammer") == 0 and g.kit == "warhammer")
	var foe = _foe(Vector2(50, 0), "archer")
	foe.hp = 100
	foe.armed = false
	g.fx.by = "blunt"
	g._hurt_enemy(foe, 3, Vector2.RIGHT, 0.0)
	g.fx.by = ""
	_ok("тупое вполовину", foe.hp == 98, foe.hp)
	foe.dead = true
	var saved = JSON.parse_string(JSON.stringify(M.data()))
	M.restore(saved)
	_ok("запомнилось", M.dull(g))
	_ok("в сумке видно", "удар 39" in g.pause.Carry.about(g, g.pause.entries(g)[0]) and g.pause.Carry.life(g, g.pause.entries(g)[0]) == 0.0, g.pause.Carry.about(g, g.pause.entries(g)[0]))
	# кузнец и свой горн точат
	var it: Dictionary = M.offer(g, 40.0)
	_ok("кузнец точит", it.get("price", 0) == 40, it)
	it["act"].call()
	_ok("наточил", not M.dull(g) and M.left("warhammer") == M.life("warhammer") and M.offer(g, 40.0).is_empty())
	M.worn["warhammer"] = 100
	h.inv = [{"k": "weapon", "id": "axe", "dur": 3, "max": 24, "src": ""}]
	g.Yard.res = {"wood": 40, "clay": 0, "brick": 0, "stone": 40}
	g.smithy.iron = 60
	var B = g.pause.Bench
	for key in ["fix:w:warhammer", "fix:j:0"]:
		B.open(g, "horn", Vector2.ZERO)
		_ok("разложил " + key, B.lay(g, key))
		_ok("взял " + key, B.take(g))
		B.close_up()
		g.pause.open = ""
	_ok("горн наточил", M.left("warhammer") == M.life("warhammer") and h.inv[0]["dur"] == 24 and g.smithy.iron == 58, [M.worn, h.inv, g.smithy.iron])
	h.inv = []


# ---------- броня на наковальне ----------

static func _armour() -> void:
	var S = g.smithy
	g.clothes_own = []
	g.worn = {"body": "", "head": ""}
	var B = g.pause.Bench
	B.open(g, "anvil", Vector2.ZERO)
	var seen := {}
	for r in B.recipes(g):
		if r["key"].begins_with("+"):
			continue
		var key := str(B._corner(r["plan"]))
		var back := str(B._corner(B._flip(B._corner(r["plan"]))))
		_ok("свой чертёж " + r["key"], not seen.has(key) and not seen.has(back), seen.get(key, ""))
		seen[key] = r["key"]
		seen[back] = r["key"]
	for r in S.ARMOR:
		_ok("рисунок " + r["id"], B.lay(g, r["id"]) and B.made(g).get("key", "") == r["id"])
		for m in ["iron", "wood", "stone"]:
			_ok("материал %s %s" % [r["id"], m], B.grid.count(m) == int(r.get(m, 0)), B.grid)
	B.close_up()
	g.pause.open = ""
	S.iron = 100
	var n := 0
	for r in S.ARMOR:
		_ok("сковал " + r["id"], _forge(r["id"]) and r["id"] in g.clothes_own)
		n += int(r["iron"])
	_ok("железо ушло", S.iron == 100 - n, S.iron)
	_ok("первая сразу на плечах", g.worn["body"] == S.ARMOR[0]["id"], g.worn)
	_ok("второй раз не куют", not S.todo(g).any(func(r): return r.has("suit")))
	_ok("дальше укрепляют", S.todo(g).any(func(r): return r["id"] == "mail" and r.has("armor")))
	g.clothes_own = []
	g.worn = {"body": "", "head": ""}


# ---------- адреса для игры с другом ----------

static func _nets() -> void:
	var N = g.net.get_script()
	N.pretend = ["127.0.0.1", "192.168.0.14", "169.254.3.3", "fe80:0:0:0:0:0:0:1"]
	_ok("дома", N.near_ip("192.168.0.20") and N.near_ip("10.1.1.1") and N.my_ips() == ["192.168.0.14"], N.my_ips())
	_ok("без Hamachi чужих не пускаем", not N.near_ip("25.10.20.30") and not N.near_ip("26.1.2.3") and not N.near_ip("8.8.8.8") and N._nets() == "")
	N.pretend = ["127.0.0.1", "192.168.0.14", "25.10.20.30"]
	_ok("с Hamachi", N.near_ip("25.99.1.1") and N.near_ip("::ffff:25.99.1.1") and not N.near_ip("26.1.2.3") and N.my_ips() == ["25.10.20.30", "192.168.0.14"], N.my_ips())
	_ok("хозяину видно", "Hamachi: 25.10.20.30" in g.net._city_text() and "Wi-Fi: 192.168.0.14" in g.net._city_text(), g.net._city_text())
	N.pretend = ["26.5.6.7"]
	_ok("Radmin", N.near_ip("26.200.1.1") and not N.near_ip("25.1.1.1") and N.vpn("26.5.6.7") == "Radmin VPN" and N._nets() == " и в сети Radmin VPN")
	N.pretend = ["100.70.1.1"]
	_ok("Tailscale", N.near_ip("100.101.1.1") and not N.near_ip("100.5.1.1") and not N.near_ip("100.200.1.1"))
	N.pretend = []
