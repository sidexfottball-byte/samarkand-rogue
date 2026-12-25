extends RefCounted
# Снимки нижних ярусов: --district=city:oldgrave --demo=depths:foes — все новые чудища в своих движениях;
# --demo=depths:bat|beetle|ghoul|drummer|spider|ajina[:ярус] — живой бой с одним видом; --demo=depths:floor:ЯРУС[:комната] — ярус как есть.
const TS := 48.0
const ALL := [["bat", -330, -70, "walk", 0.1, 1.0], ["bat", -230, -120, "swoop", 0.3, 0.4], ["beetle", -330, 80, "walk", 0.0, 0.3], ["beetle", -200, 60, "roll", 0.3, 0.6], ["beetle", -90, 110, "flip", 0.6, 0.9],
	["ghoul", 60, -120, "wind", 0.3, 0.8], ["ghoul", 180, -130, "under", 0.3, 1.6], ["ghoul", 290, -120, "rise", 0.2, 2.2], ["drummer", -80, -130, "beat", 0.4, 1.2], ["spider", 160, 40, "walk", 0.3, 2.6], ["spider", 320, 60, "spit", 0.4, 2.2],
	["ajina", -330, 220, "stand", 0.3, 0.8], ["ajina", 80, 210, "run", 0.3, 2.6], ["ajina", 230, 210, "strike", 0.35, 2.4]]


static func start(g, name: String, more: String) -> void:
	var D = g.deep
	g.hero.coins = 0
	D.enter(g)
	g.god = true
	if name == "halt":
		# --demo=depths:halt[:ярус|место по x, клеток от левой стены|зерно]
		var w := more.split("|")
		D.floor_n = int(w[0]) if more != "" else 1
		seed(int(w[2]) if w.size() > 2 else 3)
		g.Talents.points = 4
		D.rest(g)
		if w.size() > 3:
			g.hero.coins = 300
			D.Halt.traits = {"zor": 2, "chid": 1}
			D.Halt.skills = ["echo", "skin"]
			D.Halt.Stars.sips = 1
			var who: Dictionary = g.props.filter(func(p): return p["name"] == w[3])[0]
			if w[3] == "sage": D.Halt.Stars._chat(g, who)
			elif w[3] == "smith_below": D.Strata._chat(g, who)
		if w.size() > 1:
			g.hero.pos = (Vector2(D.Halt.BOX.position) + Vector2(float(w[1]), 7.4)) * TS
			g.cam_f = g.hero.pos - Vector2(640, 420)
			g.cam = g.cam_f.round()
		g.title_t = 0.0
		return
	if name == "floor":
		var q := more.split("|")
		D.floor_n = int(q[0])
		seed(int(q[2]) if q.size() > 2 else 3)
		D._open(g)
		if q.size() > 1:
			var k := int(q[1])
			D.rooms[k]["step"] = "open"
			g.hero.pos = (Vector2(D.rooms[k]["box"].position) + Vector2(D.rooms[k]["box"].size) * 0.5) * TS + Vector2(0, 60)
			g.cam_f = g.hero.pos - Vector2(640, 380)
			g.cam = g.cam_f.round()
			g.title_t = 0.0
		return
	D.floor_n = 5 if name == "boxes" else 3
	D._open(g)
	D.rooms[-1]["step"] = "open"
	var b: Rect2i = D.rooms[-1]["box"]
	var mid := (Vector2(b.position) + Vector2(b.size) * 0.5) * TS
	g.hero.pos = mid + Vector2(0, 60)
	g.hero.torch = 0
	g.cam_f = g.hero.pos - Vector2(640, 380)
	g.cam = g.cam_f.round()
	g.title_t = 0.0
	if name == "boxes":
		# --demo=depths:boxes[:open] — все сундуки в ряд; open — уже вскрыты
		var r: Dictionary = D.rooms[-1]
		var seen := {}
		for k in 400:
			seed(k)
			var c: Dictionary = D.Strata.chest(g, mid.x / TS - 4.0 + seen.size() * 2.6, mid.y / TS - 0.6, "Сундук", 30, 1, r)
			if seen.has(c["name"]):
				g.props.erase(c)
			else:
				seen[c["name"]] = c
		if more == "open":
			for c in seen.values():
				if c["name"] == "mimic": D.Strata._wake(g, c)
				elif c["name"] != "chest_dark": g._open_chest(c)
		return
	if name == "foes":
		for q in ALL:
			var e = D.Foes.make(g, q[0], mid + Vector2(q[1], q[2]), 1)
			e.job["step"] = q[3]
			e.job["t"] = q[4]
			e.job["life"] = 9.0
			e.job["dir"] = Vector2.from_angle(q[5])
			e.job["to"] = e.pos + Vector2(-90, 60)
			e.face = q[5]
			e.moving = q[3] in ["walk", "run", "under"]
			e.job["brain"] = func(_g, x, _dt): x.moving = q[3] in ["walk", "run", "under"]
		D.Foes.Depths.web(g, mid + Vector2(230, 120))
		return
	g.god = false
	for k in (3 if name == "bat" else 1):
		D.Foes.make(g, name, mid + Vector2(230 - 60 * k, -40 + 60 * k), maxi(1, int(more)))
	if name == "drummer":
		for k in 2:
			D.Foes.make(g, "bones", mid + Vector2(-200, -60 + 120 * k), 1)
