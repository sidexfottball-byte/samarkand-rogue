extends RefCounted
# Движения и вещи друга (net_show.gd): один делает, другой каждый кадр записывает, что видит. Часть show в tools/net_test.gd.
const Meals := preload("res://meals.gd")
var t                    # сам net_test.gd
var g


func _init(test) -> void:
	t = test
	g = test.g


# что показано за это время: {движение: [самый ранний кадр, самый поздний, прыжков назад]}
func watch(secs: float, note := Callable()) -> Dictionary:
	var seen := {}
	var end := Time.get_ticks_msec() + int(secs * 1000)
	var before := ["", 0]
	while Time.get_ticks_msec() < end:
		await t.process_frame
		if g.net.ghost == null:
			continue
		var act := []
		g.net.as_ghost(g, func(): act.assign(g._hero_pose(g._hero_style())))
		var name := String(act[0])
		if not seen.has(name):
			seen[name] = [act[1], act[1], 0]
		seen[name][0] = mini(seen[name][0], act[1])
		seen[name][1] = maxi(seen[name][1], act[1])
		if before[0] == name and name.begins_with("smooth_") and act[1] < int(before[1]):
			seen[name][2] += 1
		before = act
		if note.is_valid():
			note.call()
	return seen


# гость надел тюбетейку: он в городе и уже смотрит
func ready_() -> void:
	t._ok("friend_looks", await t._until(func(): return g.net.ghost_at.get("worn", {}).get("head", "") == "doppi", 30.0))
	await t._wait(0.3)


func look() -> void:
	g.worn["head"] = "doppi"


# испорченные позы: ни одна не роняет игру и не выводит за таблицы
func junk() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var good: PackedByteArray = g.net.pose(g)
	var took := 0
	for k in 3000:
		var b := good.duplicate()
		for n in rng.randi_range(1, 3):
			b[rng.randi_range(1, b.size() - 1)] = rng.randi() & 255
		if k % 7 == 0:
			b.resize(rng.randi_range(1, b.size()))
		var l = g.net.Letter.new(b)
		l.u8()
		if g.net._on_pose(g, l):
			took += 1
			g.net.as_ghost(g, func(): g._hero_pose(g._hero_style()))
	g.net.trail = []
	print("NET_JUNK принято %d из 3000" % took)
	return took > 100 and took < 2900


func show_host() -> void:
	var h = g.hero
	await ready_()
	g._kick(h.pos + Vector2(100, 0))      # вместе с ним идёт и время удара
	await t._wait(0.8)
	h.td_t = 0.42
	await t._wait(0.8)
	Meals.begin(g, "shurpa")
	await t._wait(Meals.STAND + 0.4)
	h.carry = {"id": "lamp" if g.GOODS.has("lamp") else g.GOODS.keys()[0], "m": null}
	await t._wait(0.6)
	h.carry = null
	h.hurt_t = 0.25
	await t._wait(3.0)


func show_guest() -> void:
	var dishes := []
	var carried := {}
	look()
	var seen: Dictionary = await watch(8.4, func():
		var h = g.net.ghost
		if h.carry != null:
			carried[h.carry["id"]] = true
		if h.show.get("move", "") == "sup":
			g.net.as_ghost(g, func(): dishes.append(g.net.show.dish(g))))
	print("NET_SHOW ", seen)
	t._ok("kick", seen.has("smooth_kick") and seen["smooth_kick"][1] >= 20 and seen["smooth_kick"][2] == 0, seen)
	t._ok("takedown", seen.has("smooth_takedown") and seen["smooth_takedown"][1] >= 20 and seen["smooth_takedown"][2] == 0, seen)
	t._ok("eats", seen.has("sup") and seen["sup"][1] - seen["sup"][0] >= 7, seen)
	t._ok("dish", not dishes.is_empty() and dishes[0][0] == "shurpa" and dishes[0][1] < 0.2 and dishes[-1][1] > 0.85, dishes.slice(0, 1) + dishes.slice(-1))
	t._ok("carries", carried.size() == 1, carried)
	t._ok("hurt", seen.has("hurt"), seen)
	t._ok("empty_after", g.net.ghost.carry == null and g.net.ghost.show["move"] == "", g.net.ghost.show)
	t._ok("bad_poses", junk())
	await t._wait(0.3)


# ---------- бой ----------

const DT := 1.0 / 60.0
var aim := Vector2(170, -10)
var film := ""           # папка кадров: оба окна идут кадр в кадр и ждут друг друга
var frame := 0
var every := 2


func _press(button: bool) -> void:
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = button
	m.position = (g.hero.pos + aim - g.cam_view) * g.zoom
	Input.parse_input_event(m)


func _point() -> void:
	t.root.warp_mouse((g.hero.pos + aim - g.cam_view) * g.zoom)


func run(secs: float) -> void:
	if film == "":
		var end := Time.get_ticks_msec() + int(secs * 1000)
		while Time.get_ticks_msec() < end:
			_point()
			await t.process_frame
		return
	for k in maxi(1, roundi(secs / DT)):
		_point()
		await _pair()


# кадр съёмки: дождаться второго окна, прожить кадр, снять
func _pair() -> void:
	frame += 1
	var f := FileAccess.open("%s/%s.at" % [film, t.who], FileAccess.WRITE)
	f.store_32(frame)
	f.close()
	var other := "%s/%s.at" % [film, "guest" if t.who == "host" else "host"]
	var stop := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < stop:
		var o := FileAccess.open(other, FileAccess.READ)
		if o != null and o.get_length() == 4 and o.get_32() >= frame - 1:
			break
		OS.delay_msec(1)
	g.net.pace = frame * DT
	await t.process_frame
	if frame % every == 0:
		await RenderingServer.frame_post_draw
		t.root.get_texture().get_image().save_png("%s/%s_%05d.png" % [film, t.who, frame / every])


# шаги: hit — щёлкнуть, super сек — держать и отпустить, arm/kit/blade — что в руке, aim x,y, key клавиши сек, wait сек
func play(line: String) -> void:
	for step in line.split(";", false):
		var w := step.strip_edges().split(" ", false)
		match w[0]:
			"arm": g.hero.weapon = {"id": w[1], "dur": 99, "max": 99, "src": "film"}
			"kit":
				g.hero.weapon = null
				g.kits_own = [w[1]]
				g.kit = w[1]
			"aim": aim = Vector2(float(w[1].get_slice(",", 0)), float(w[1].get_slice(",", 1)))
			"wait": await run(float(w[1]))
			"hit":
				_press(true)
				await run(0.06)
				_press(false)
				await run(float(w[1]))
			"super":
				_press(true)
				await run(float(w[1]))
				_press(false)
				await run(float(w[2]))
			"key":
				for k in w[1].split("+"): t._press(OS.find_keycode_from_string(k), true)
				await run(float(w[2]))
				for k in w[1].split("+"): t._press(OS.find_keycode_from_string(k), false)
			"hurt": g._hurt_hero(1, g.hero.pos + Vector2(-60, 0))
			"eat": Meals.begin(g, w[1])


const FIGHT := {
	"sabre": "arm sabre; wait .3; hit .5; hit .5; hit .7; super 1.1 .7",
	"twin": "kit twin; wait .4; hit .34; hit .34; hit .6; super 1.0 .8",
	"mace": "arm mace; wait .4; hit .9; hit .9; hit .9; super 1.4 .8",
	"whip": "kit whip; wait .4; hit .66; hit .66; hit .8; super 1.1 .8",
	"kisten": "kit kisten; wait .4; hit .7; hit .7; hit .8; super 1.1 .8",
	"flail": "kit flail; wait .4; super 1.9 .9",
	"claws": "kit claws; wait .4; hit .38; hit .38; hit .6; super 1.0 1.0",
	"axe": "arm axe; wait .4; hit .8; hit .8; hit .9; super 1.3 .8",
	"spear": "arm spear; wait .4; hit .7; super 1.1 .8",
	"bow": "arm bow; wait .4; hit .9; hit 1.0; super 1.2 .8",
	"matchlock": "kit matchlock; wait .4; hit 2.6",
	"akinak": "kit akinak; wait .4; hit .34; hit .34; hit .6; super 1.0 .9",
	"orlat": "kit orlat; wait .4; hit .84; hit .84; hit .9; super 1.4 .9",
	"mahayra": "kit mahayra; wait .4; hit .66; hit .66; hit .8; super 1.2 .9",
	"gurz": "kit gurz; wait .4; hit 1.0; hit 1.0; hit 1.0; super 1.6 1.0",
	"baktra": "kit baktra; wait .4; hit .84; hit .84; hit .9; super 1.3 .9",
}
# что друг обязан увидеть: сколько разных ударов и какие супер-удары
const WANT := {"sabre": [3, ["ring"]], "twin": [3, ["dash"]], "mace": [3, ["quake"]], "whip": [3, ["lasso", "crack"]], "kisten": [3, ["hurl"]], "flail": [0, ["ring"]], "claws": [3, []],
	"axe": [3, ["one"]], "spear": [1, []], "bow": [2, ["fire"]], "matchlock": [1, ["fire"]],
	"akinak": [3, ["one"]], "orlat": [3, ["dash"]], "mahayra": [3, ["one"]], "gurz": [3, ["one"]], "baktra": [4, ["one"]]}


func fight_host() -> void:
	await ready_()
	g.god = false
	# руна в оружии: друг видит огненную дугу и знак
	g.kits_own = ["sling", "sabre"]
	g.kit = "sabre"
	g.smithy.temper = {g.kit: 1}
	g.runes.arms = {g.kit: ["ot"]}
	g.runes.sync(g, true)
	await play("wait .3; hit .6; hit .6")
	t._ok("rune_mine", g.hero.runes.has("ot"), [g.kit, g.runes.data()])
	g.runes.arms = {}
	g.runes.sync(g, true)
	g.kit = "sling"
	for id in FIGHT:
		await play(FIGHT[id])
	g._kick(g.hero.pos + Vector2(100, 0))
	await run(0.8)
	g.hero.inv_t = 0.0
	g.Pain.t = 0.0
	await play("hurt; wait .15")
	t._ok("my_screen_red", g.Pain.t > 0.2, g.Pain.t)
	await run(4.0)


func fight_guest() -> void:
	look()
	var seen := {}         # оружие -> {удар: дуга}
	var red := [0.0]
	var blush := [0.0]
	var full := {}
	var lit := [false, false]
	var flew := [false]          # полный замах копья это бросок (net_life.gd)
	await watch(86.0, func():
		if not g.net.life.spear.is_empty(): flew[0] = true
		var h = g.net.ghost
		lit[0] = lit[0] or h.runes.has("ot")
		lit[1] = lit[1] or g.runes.arcs().signs.any(func(q): return q["id"] == "ot")
		if h.weapon != null or g.net.ghost_at.has("kit"):
			g.net.as_ghost(g, func():
				var id: String = g.Feats.id(g)
				if h.atk_t > 0.0 and h.move != "":
					if not seen.has(id): seen[id] = {}
					seen[id][h.move] = true
				if g.Feats.full(h): full[id] = true)
		red[0] = maxf(red[0], g.Pain.t)
		blush[0] = maxf(blush[0], h.flash))
	var did: Dictionary = g.net.acts.played
	print("NET_FIGHT ", seen, " ", did, " ", full.keys())
	for id in WANT:
		t._ok("%s_moves" % id, seen.get(id, {}).size() >= WANT[id][0], seen.get(id, {}))
		for what in WANT[id][1]:
			t._ok("%s_%s" % [id, what], did.has(what), did)
		t._ok("%s_charge" % id, full.has(id) or id == "matchlock", full)
	t._ok("spear_flew", flew[0])
	t._ok("rune_seen", lit[0] and lit[1] and g.net.ghost.runes.is_empty(), lit)
	t._ok("kick_seen", did.has("kick"), did)
	t._ok("hurt_seen", did.has("hurt") and blush[0] > 0.0, did)
	t._ok("not_my_pain", red[0] == 0.0, red)


# ---------- съёмка двух экранов рядом ----------
# Две копии под xvfb с --fixed-fps 60, кадры ложатся в одну папку (переменная FILM), части duet_host и duet_guest не входят в проверки.

const DUET := {
	"host": "arm sabre; wait .3; hit .45; hit .45; hit .6; super 1.0 .8; kit twin; wait .2; hit .34; hit .34; hit .5; super 1.0 .8; kit sling; super .8 .7; kit matchlock; wait .4; hit 1.3; key A+space .1; wait .7; hurt; wait .7",
	"guest": "arm mace; aim -170,-10; wait .3; hit .8; hit .8; super 1.3 .9; kit kisten; wait .2; hit .6; super 1.1 .8; kit whip; wait .2; hit .6; super 1.0 .9; hurt; wait .7",
}


# чистое место поближе: девять плиток на пять без стен и вещей. Долго считать нельзя: друг решит, что связь пропала
func _open_place() -> Vector2:
	var at := Vector2i(g.hero.pos / 48.0)
	for ring in range(0, 30, 2):
		for a in range(0, 360, 20):
			var c := at + Vector2i(Vector2.from_angle(deg_to_rad(a)) * ring)
			if _clear(c): return g.lvl.center_of(c)
		await t.process_frame
	return g.hero.pos


func _clear(c: Vector2i) -> bool:
	for dy in range(-2, 3):
		for dx in range(-4, 5):
			if not g.lvl.is_floor(c.x + dx, c.y + dy) or g._prop_pen(g.lvl.center_of(c + Vector2i(dx, dy)), 14.0) > 0.0:
				return false
	return true


# после каждого шага игры: прохожих рядом нет, вор не бледнеет в толпе
class Calm extends Node:
	var g
	func _process(_dt) -> void:
		g.folk.kids.clear()
		g.enemies.assign(g.enemies.filter(func(e): return e.pos.distance_to(g.hero.pos) > 900.0))
		for h in [g.hero, g.net.ghost]:
			if h != null: h.crowd = false


func duet() -> void:
	film = OS.get_environment("FILM")
	var calm := Calm.new()
	calm.g = g
	calm.process_priority = 1000
	g.add_child(calm)
	g.god = false
	g.title_t = 0.0
	g.air.forced = 0
	if t.who == "host":
		await ready_()
		g.clock = 400.0
		g.hero.pos = await _open_place() + Vector2(-90, 20)
		g.hero.face = 0.0
	else:
		look()
		await t._wait(3.0)
	await t._until(func(): return g.net.ghost != null, 10.0)
	await t._wait(3.0)
	if t.who == "guest":
		g.hero.pos = g.net.ghost.pos + Vector2(150, 0)
		g.hero.face = PI
		aim = Vector2(-170, -10)
	await t._wait(2.0)
	g.hero.hp = 5
	g.title_t = 0.0
	var turn := ["host", "guest"]
	for who in turn:
		var done := "%s/%s.done" % [film, who]
		if who == t.who:
			await play(DUET[who])
			FileAccess.open(done, FileAccess.WRITE).store_8(1)
			await run(0.3)
		else:
			while not FileAccess.file_exists(done): await run(DT)
			await run(0.2)
	t._ok("filmed", frame > 100, frame)
