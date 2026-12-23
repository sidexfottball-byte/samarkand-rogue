extends RefCounted
# Гильдия воров: доля, ссора, толпа, круг, побег по крышам: --scn --district=city --only=guild_test
static func run(g) -> String:
	var bad := []
	var ok := func(what: String, good: bool, more = "") -> void:
		if not good:
			bad.append("%s %s" % [what, str(more)])
	var G = g.Guild
	G.restore(null)
	g.save_path = "user://guild_test.json"
	g.city_on = true
	g.dest = "home"
	g.day_n = 6
	g.daytime = true
	g.clock = 300.0
	g.jail = null
	g.houses.reset()
	g._new_run()
	g.mode = "play"
	seed(11)
	var h = g.hero
	h.pets = []
	var d: Dictionary = G.home(g)
	ok.call("дома гильдии нет", not d.is_empty() and d["cell"] == "slums")
	g.houses.enter(g, d)
	ok.call("чужого пустили", not g.houses.on)
	# ---- доля
	g.enemies = []
	h.coins = 100
	ok.call("не пришёл", G.come(g))
	var e = G.hunt["e"]
	for k in 900:
		if G.hunt.get("step", "") != "come":
			break
		G.street(g, 0.03)
	ok.call("не подошёл", G.hunt.get("step", "") == "talk" and g.Talk.on != null, [G.hunt.get("step", ""), e.pos.distance_to(h.pos)])
	g.Talk.on["opts"][0]["act"].call()
	g.Talk.close()
	ok.call("доля", h.coins == 80 and G.respect == 1, [h.coins, G.respect])
	G.hunt = {}
	# ---- ссора: оглушил вовремя
	g.enemies = []
	G.come(g)
	G._quarrel(g)
	ok.call("бежит", G.hunt["step"] == "run" and G.respect == 0)
	G.hunt["e"].stun = 1.0
	G.street(g, 0.03)
	ok.call("обезвредил", G.hunt.is_empty() and G.mob.is_empty() and G.respect == 1)
	# ---- ссора: не успел — толпа, последний удар хватает
	g.enemies = []
	G.come(g)
	e = G.hunt["e"]
	var was: Vector2 = e.pos
	G._quarrel(g)
	for k in 400:
		if G.hunt.is_empty():
			break
		G.street(g, 0.03)
	ok.call("убежал и свистнул", not G.mob.is_empty() and G.mob["foes"].size() >= 7 and was.distance_to(e.pos) > 60.0, G.mob.get("foes", []).size())
	h.hp = 1
	h.inv_t = 0.0
	h.hurt_t = 0.0
	g.god = false
	g._hurt_hero(1, h.pos + Vector2(30, 0))
	ok.call("не схватили", G.mob.has("grab") and h.hp == 1 and not h.dead)
	h.coins = 70
	h.weapon = {"id": "sabre", "dur": 9, "max": 9, "src": ""}
	for k in 100:
		G.street(g, 0.03)
		if g.houses.on:
			break
	ok.call("не привели", g.houses.on and g.houses.home["kind"] == "guild" and not G.show.is_empty() and h.weapon == null and h.hp >= 3)
	if not g.houses.on:
		return "guild ok=false " + " | ".join(bad)
	ok.call("дверь заперта", g.props.all(func(p): return p["name"] != "sill" or p["kind"] == "deco"))
	ok.call("толпа", G.fans.size() > 30)
	# ---- круг: гильдия сама дерётся за кубок, кубок не залёживается
	g.inp["left_click"] = false
	g.inp["interact"] = false
	h.pos = G.at(g, 7.2, 14.2)
	var hands := {}
	for k in 2200:
		for m in G.show["men"]:
			g._update_enemy(m, 0.03)
		G._duel(g, 0.03)
		if G.show["who"] is Object:
			hands[G.show["who"].nm if G.show["who"] != h else "я"] = true
		if G.show["end"]:
			break
		h.inv_t = 1.0
	var sum := 0.0
	for m in G.show["men"]:
		sum += m.job["held"]
		ok.call("вылетел из круга " + m.nm, G._inside(g, m.pos) or Rect2(G.at(g, 6, 5), Vector2(18, 10) * 48.0).has_point(m.pos), m.pos)
	ok.call("кубок переходит из рук в руки", hands.size() >= 3, hands)
	ok.call("держали", sum > 30.0, sum)
	ok.call("проиграл", G.show["end"] and G.losses == 1 and g.Talk.on != null)
	# ---- всё пропало, побег по крышам
	h.bag = [{"id": "kumgan", "from": ""}]
	g.Talk.close()                  # ушёл, не ответив: итог тот же, в запертом круге не остаёшься
	G.update(g, 0.03)
	ok.call("обобрали", h.coins == 0 and h.bag.is_empty() and h.weapon == null)
	ok.call("на крыше", g.houses.on and g.houses.home["kind"] == "roofs" and not G.flee.is_empty())
	# через каждый проулок можно перепрыгнуть, а шагом нельзя
	for k in G.ROOFS.size() - 1:
		var r: Rect2 = G.roof_rect(g, k)
		var q: Rect2 = G.roof_rect(g, k + 1)
		h.roll_t = 0.0
		h.pos = Vector2(r.end.x - 24.0, clampf(r.get_center().y, q.position.y + 40.0, q.end.y - 30.0))
		ok.call("шагом через проулок %d" % k, g._slide(h.pos, Vector2(90, 0), 13.0).x < q.position.x)
		ok.call("прыжок %d" % k, G.gap(g, Vector2.RIGHT))
		for t in 60:
			if h.roll_t <= 0.0:
				break
			g.Leaps.advance(g, 0.02)
		ok.call("долетел %d" % k, G.roof_of(g, h.pos) == k + 1, [G.roof_of(g, h.pos), h.pos])
	h.roll_t = 0.0
	# погоня тоже прыгает
	h.inv_t = 9.0
	for k in 1600:
		for m in G.flee["men"]:
			g._update_enemy(m, 0.03)
	ok.call("погоня застряла", G.flee["men"].any(func(m): return G.roof_of(g, m.pos) >= 5), G.flee["men"].map(func(m): return G.roof_of(g, m.pos)))
	var up: Dictionary = g.props.filter(func(p): return p["name"] == "ladder_top")[0]
	ok.call("лестница", h.pos.distance_to(up["pos"]) < 330.0)
	up["use"].call(g, up)
	ok.call("в городе", g.town != null and not g.houses.on and G.flee.is_empty() and h.weapon == null)
	# ---- свой: впускают, круг по ставке, победа
	G.respect = 3
	g.enemies = []
	h.coins = 50
	g.houses.enter(g, d)
	ok.call("своего не пустили", g.houses.on)
	G.duel(g, false)
	G.show["t"] = 1.0
	h.pos = G.show["cup"]
	h.hurt_t = 0.0
	for m in G.show["men"]:
		m.pos = G.at(g, 7.5, 6.5)
	G._duel(g, 0.03)
	ok.call("взял кубок", G.has_cup(g) and G.drag(g) < 1.0)
	# выбили: удар бросает кубок
	h.inv_t = 0.0
	h.roll_t = 0.0
	G._bump(g, h, h.pos + Vector2(20, 0))
	ok.call("выбили", G.show["who"] == null and h.hp > 0 and G.show["fly"] > 0.0)
	# со спины выхватывает, спереди получает сдачи
	var m0 = G.show["men"][0]
	G._take(g, m0)
	m0.face = 0.0
	h.hurt_t = 0.0
	h.pos = m0.pos + Vector2(-40, 0)
	g.inp["interact"] = true
	G.input(g, 0.03)
	ok.call("со спины", G.has_cup(g))
	G._take(g, m0)
	h.inv_t = 0.0
	h.pos = m0.pos + Vector2(40, 0)
	g.inp["interact"] = true
	G.input(g, 0.03)
	ok.call("спереди", not G.has_cup(g))
	G.show["me"] = 40.0
	G.show["t"] = 99.0
	G._duel(g, 0.03)
	ok.call("победа", G.wins == 1 and g.Talk.on != null)
	var coins: int = h.coins
	g.Talk.on["opts"][0]["act"].call()
	g.Talk.close()
	ok.call("добыча", h.coins > coins and h.bag.size() == 1 and G.show.is_empty() and G.respect == 4, [h.coins, h.bag.size(), G.respect])
	ok.call("дверь открыта", g.props.any(func(p): return p["name"] == "sill" and p["kind"] == "use"))
	g.houses.leave(g, Vector2.INF, true)
	var back: Dictionary = JSON.parse_string(JSON.stringify(G.data()))
	G.restore(back)
	ok.call("сохранение", G.respect == 4 and G.wins == 1 and G.losses == 1)
	G.restore(null)
	h.bag = []
	return "guild ok=%s %s" % [str(bad.is_empty()), " | ".join(bad)]
