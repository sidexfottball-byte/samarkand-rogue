extends SceneTree
# Кадр каждого задания в сценке: видны ли полоски вора. xvfb-run -a godot --rendering-driver opengl3 --path . -s res://tools/bars_shot.gd -- --district=city:bazaar --out=папка [--ids=weight,belt] [--secs=2.5]
var g
func _initialize() -> void:
	g = load("res://game.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	_go.call_deferred()
func _go() -> void:
	var out := "/tmp"
	var ids: Array = []
	var secs := 2.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--ids="): ids = Array(a.substr(6).split(","))
		if a.begins_with("--secs="): secs = float(a.substr(7))
	for k in 30: await process_frame
	var S = g.Stage
	for id in S.PLAYS:
		if not S.QUESTS.has(id) or not ids.is_empty() and not id in ids: continue
		if S.PLAYS[id].get("hall", false):
			g.Bosses.go(g, S.PLAYS[id].get("cell", "bazaar"), g.hero.pos)
		g.hero.max_hp = 7
		g.hero.hp = 5
		g.hunger = 60.0
		g.Needs.water = 45.0
		S.start(g, id)
		for k in 900:
			if S.on.is_empty(): break
			S.on["t"] += 0.0
			if S.on["play"] != null and S.on["open"] >= 1.0: break
			g.inp["roll"] = S.on["play"] == null
			S.tick(g, 1.0 / 30.0)
			g.inp["roll"] = false
		for k in int(secs * 60.0):
			await process_frame
			if S.on.is_empty(): break
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, id])
		print("SHOT ", id, " ", not S.on.is_empty())
		S.on = {}
		g.houses.on = false
	quit()
