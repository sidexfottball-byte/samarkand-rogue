extends RefCounted
# Постановка предметов и воздуха: --district=city:home --demo=air:СЦЕНА --film=N --shot=…
# yard — сундук, ящик, деревья, тандыр и голуби у вора; cost — стоимость кадра по часам (без снимков).
const TS := 48.0
var scene := ""
var mid := Vector2.ZERO
var box := {}
var frail: Array = []
var was := 0
var spent: Array = []
var calls := 0.0

static func start(g, name: String) -> void:
	var d = new()
	d.scene = "many" if name == "cost" else name
	g.fx_demo = d
	g.hero.coins = 0
	g.title_t = 0.0
	g.god = true
	if name == "cost":
		return
	d.mid = g.hero.pos
	g.props = g.props.filter(func(p): return p["pos"].distance_to(d.mid) > 330.0 or p["name"] == "lampstand")
	for q: Array in [["tut", -150, 60], ["chest", 70, -20], ["crate", -40, 74], ["urn", 40, 92], ["barrel", -78, 60], ["tandir", 176, -10], ["plant", 128, 80], ["hbarrel", -190, -34], ["fountain", 20, 210]]:
		var p := {"name": q[0], "pos": d.mid + Vector2(q[1], q[2]), "cols": [], "los": false, "kind": "chest" if q[0] == "chest" else "deco", "taken": false, "t": 0.0, "locked": false}
		g.props.append(p)
		if q[0] == "chest":
			d.box = p
		if q[0] in ["crate", "urn", "barrel"]:
			d.frail.append(p)
	for k in 9:
		g.air.birds.append({"p": d.mid + Vector2(-330 + (k % 3) * 40, 96 + (k / 3) * 26 + k * 3), "fly": -1.0, "side": 1 if k % 4 else -1, "seed": k * 3 + 1})
	g.hero.pos = d.mid + Vector2(-20, 24)

func film(g, n: int) -> void:
	if scene == "many":
		var now := Time.get_ticks_usec()
		if n > 10:
			spent.append((now - was) / 1000.0)
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		was = now
		if n == g.film - 1:
			spent.sort()
			print("SHOT AIR_COST кадр по часам: середина %.1f мс, медленные %.1f мс, вызовов рисования %d, картинки в видеопамяти %.0f МБ, память %.0f МБ" % [spent[spent.size() / 2], spent[int(spent.size() * 0.95)], calls / spent.size(), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, OS.get_static_memory_usage() / 1048576.0])
		return
	g.hero.pos = mid + Vector2(-20, 24)
	if n == 44:                      # грянуло: стая срывается
		for b in g.air.birds:
			if b["p"].distance_to(mid) < 420.0:
				b["fly"] = 0.0
				b["side"] = 1
				g.air.Motes.note("feather", b["p"], int(b["seed"]))
	if n == 10:
		box["taken"] = true
	if n in [30, 34, 38]:
		g._smash(frail[(n - 30) / 4], Vector2(-1, 0.2) if n == 30 else Vector2(0.7, 0.4))
