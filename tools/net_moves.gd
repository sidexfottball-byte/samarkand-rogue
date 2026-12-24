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
