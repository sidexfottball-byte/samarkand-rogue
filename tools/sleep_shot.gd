extends SceneTree
# Снимок спящих вблизи: все облики на постели, два ряда. xvfb-run godot … -s res://tools/sleep_shot.gd -- --district=city:home --out=файл.png
const STYLES := ["elder", "citizen_w", "citizen", "smith", "merchant", "trader_w", "cook", "citizen2"]


func _initialize() -> void:
	var g = load("res://game.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	_go.call_deferred(g)


func _go(g) -> void:
	for k in 30: await process_frame
	g.houses.demo(g, "poor", "night")
	for k in 5: await process_frame
	var H = g.houses
	var e = H.folk[0]
	e.job["step"] = "sleep"
	var beds: Array = g.props.filter(func(p): return p["name"] == "bed")
	for q in H.folk.slice(1): q.gone = true
	var out := "/tmp/sleep.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	var all := Image.create(4 * 480, 2 * 330, false, Image.FORMAT_RGBA8)
	for i in STYLES.size():
		e.style = STYLES[i]
		g.hero.pos = e.pos + Vector2(110, 60)
		g.clock = 900.0
		for k in 25: await process_frame
		await RenderingServer.frame_post_draw
		var im: Image = root.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		var at: Vector2 = (e.pos + Vector2(0, -38) - g.cam_view) * g.zoom
		var cut := im.get_region(Rect2i(Vector2i(at) - Vector2i(80, 55), Vector2i(160, 110)))
		cut.resize(480, 330, Image.INTERPOLATE_NEAREST)
		all.blit_rect(cut, Rect2i(0, 0, 480, 330), Vector2i(i % 4 * 480, i / 4 * 330))
	all.save_png(out)
	print("SLEEP ok ", beds.size())
	quit()
