extends RefCounted
# Уши вора: что звучит, откуда и насколько громко. Сами звуки лежат в sounds/ (sfx.gd).
# Сторона слышна (левее, правее), за стеной глухо, вдали тише. Шаги, замахи и «Хм?» стражи сначала слышно, а уже потом видно.
# На игру звук не влияет: что слышат стражники, решает _noise в game.gd.
const Sfx := preload("res://sfx.gd")
const Lvl := preload("res://level.gd")
const Places := preload("res://places.gd")
const TS := 48.0

const VOICES := 24                   # сколько звуков сразу
const SIDES := [-0.85, -0.42, 0.0, 0.42, 0.85]
const WIDE := 560.0                  # на таком расстоянии вбок звук уходит в одно ухо
const ECHO := ["tomb", "vault", "dungeon", "treasury", "library", "tillakori", "mosque", "gr_tomb", "gr_crypt", "bb_main", "ob_vault", "ob_hall", "og_chapel", "og_kariz", "og_cave", "ks_prison", "ks_hall", "ks_treasury", "throne"]
const LOOPS := ["lp_fountain", "lp_water", "lp_mill", "lp_fire", "lp_rain", "lp_wind", "lp_steam", "lp_snore", "lp_heap"]
const FIRES := ["tandir", "hearth", "kiln", "forge", "f_kazan"]
const SWING := {"dagger": "sw_light", "pchak": "sw_light", "bl_pchak": "sw_light", "sickle": "sw_light", "sword": "sw_blade", "shamshir": "sw_blade", "bl_sabre": "sw_blade", "bl_star": "sw_blade",
	"spear": "sw_spear", "sling": "sling", "bow": "bow_draw", "crossbow": "gear", "matchlock": "gear", "scatter": "gear",
	"whip": "whip_swing", "kisten": "chain", "twin": "sw_light", "kard": "sw_light", "claws": "claws", "staff": "sw_spear", "zulfikar": "sw_heavy", "war_fan": "flap", "chakra": "sw_light", "throwing": "sw_light", "fire_pot": "sw_light", "blowpipe": "bow_draw",
	"akinak": "sw_light", "orlat": "sw_heavy", "mahayra": "sw_blade", "gurz": "sw_heavy", "baktra": "sw_heavy"}

class Voice:
	var p: AudioStreamPlayer
	var name := ""
	var pos = null
	var vol := 0.0                    # громкость без расстояния
	var far := 0.0
	var weight := 0
	var at := 0

var voices: Array[Voice] = []
var loops := {}                      # имя -> проигрыватель
var aim := {}                        # имя петли -> [громкость, где]
var bed: AudioStreamPlayer = null    # фон места
var bed_name := ""
var bed_vol := -60.0
var tick := 0.0
var dull := false                    # под водой всё глухо
var born := {}                       # в каком кадре имя звучало последним
var ui := []                         # что было выбрано в меню кадром раньше
var soft := {}                       # имя комнаты -> чем покрыт пол


# ---------- дорожки ----------

static func _bus(id: String, to: String, fx: Array) -> void:
	if AudioServer.get_bus_index(id) >= 0:
		return
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, id)
	AudioServer.set_bus_send(i, to)
	for e in fx:
		AudioServer.add_bus_effect(i, e)


# Sounds (ползунок в настройках) <- Hall (эхо склепов и подземелья) <- S0..S4 (сторона) и W0..W4 (то же за стеной)
func setup(g) -> void:
	var echo := AudioEffectReverb.new()
	echo.room_size = 0.72
	echo.damping = 0.55
	echo.wet = 0.20
	echo.dry = 0.95
	echo.hipass = 0.12
	_bus("Hall", "Sounds", [echo])
	for k in SIDES.size():
		for wall in ["S", "W"]:
			var pan := AudioEffectPanner.new()
			pan.pan = SIDES[k]
			var chain: Array = [pan]
			if wall == "W":
				var low := AudioEffectLowPassFilter.new()
				low.cutoff_hz = 750.0
				low.resonance = 0.4
				chain.push_front(low)
			_bus("%s%d" % [wall, k], "Hall", chain)
	for k in VOICES:
		var v := Voice.new()
		v.p = _player(g, "S2")
		voices.append(v)
	for n in LOOPS:
		loops[n] = _player(g, "S2")
	bed = _player(g, "Hall")


func _player(g, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	g.add_child(p)
	return p


# ---------- сыграть ----------

func _way(g, pos, d: float) -> String:
	if pos == null:
		return "W2" if dull else "S2"
	var at: Vector2 = pos
	var k := clampi(roundi((at.x - g.hero.pos.x) / WIDE * 2.0) + 2, 0, 4)
	var wall: bool = dull or d > 80.0 and g.lvl != null and not g._los(g.hero.pos, at) and not g._los(g.hero.pos, at + Vector2(0, 40))
	return ("W" if wall else "S") + str(k)


static func fade(d: float, far: float) -> float:
	return 0.0 if far <= 0.0 else -24.0 * pow(d / far, 1.35)


func play(g, name: String, pos = null, vol := 0.0, pv := 0.06) -> void:
	name = Sfx.OLD.get(name, name)
	if not Sfx.LIST.has(name):
		push_warning("Нет такого звука: " + name)
		return
	var row: Array = Sfx.LIST[name]
	if voices.is_empty() or not g.sfx_ready:
		return
	var far := float(row[2])
	var d := 0.0
	var v: float = vol + float(row[1])
	if pos != null:
		d = (pos as Vector2).distance_to(g.hero.pos)
		if far > 0.0 and d > far:
			return
		v += fade(d, far)
	# одно и то же в один миг — это один звук, а не каша
	var now := Engine.get_process_frames()
	if now - int(born.get(name, -9)) < 2:
		return
	var same: Array[Voice] = []
	var best: Voice = null
	for x in voices:
		if not x.p.playing:
			if best == null:
				best = x
		elif x.name == name:
			same.append(x)
	if same.size() >= int(row[4]):
		same.sort_custom(func(a, b): return a.p.volume_db < b.p.volume_db or a.p.volume_db == b.p.volume_db and a.at < b.at)
		if same[0].p.volume_db > v + 3.0:
			return                          # громкие такие же уже звучат
		best = same[0]
	if best == null:
		# мест нет: уступает самый неважный и тихий
		for x in voices:
			if best == null or x.weight * 100.0 + x.p.volume_db < best.weight * 100.0 + best.p.volume_db:
				best = x
		if best.weight > int(row[3]):
			return
	born[name] = now
	best.name = name
	best.pos = pos
	best.vol = vol + float(row[1])
	best.far = far
	best.weight = int(row[3])
	best.at = now
	best.p.stop()
	best.p.stream = Sfx.pick(name)
	best.p.bus = _way(g, pos, d)
	best.p.volume_db = v - (5.0 if best.p.bus.begins_with("W") and pos != null else 0.0)
	best.p.pitch_scale = 1.0 + randf_range(-pv, pv)
	best.p.play()


# ---------- чем звучит удар ----------

static func swing(w: Dictionary) -> String:
	return SWING.get(w.get("spr", ""), "sw_heavy")


# по кому попали: кость сухая, кирпич крошится, джинн шипит
static func flesh(e, way: String) -> String:
	match String(e.job.get("kind", "jinn" if e.job.has("jug") else "")):
		"bones", "drummer": return "hit_bone"
		"golem": return "hit_brick"
		"spark", "marid", "jinn", "ajina": return "hit_smoke"
	if way in ["blunt", "shield", "stone"]:
		return "hit_blunt"
	return "hit_pierce" if way in ["pierce", "ball"] else "hit_cut"


# ---------- пол ----------

func _learn_floors() -> void:
	for d: Dictionary in Lvl.DISTRICTS.values() + Places.MAPS.values():
		for pair in [["soil", "dirt"], ["grass", "grass"], ["planks", "wood"]]:
			for n in d.get(pair[0], []):
				soft[n] = pair[1]
		if d.get("look", "") in ["mahalla", "caravan"]:
			for r in d["rooms"]:
				if not soft.has(r[5]):
					soft[r[5]] = "dirt"
	for n in ["road", "nook", "nook_green", "bz_stock"]:
		soft[n] = "dirt"


func floor_at(g, at: Vector2) -> String:
	if g.houses.on:
		var plan = g.houses.plan
		for k in plan.rooms.size():
			var r: Array = plan.rooms[k]
			if Rect2(r[0], r[1], r[2], r[3]).has_point(at / TS):
				return {"planks": "wood", "carpet": "rug", "grass": "grass", "clay": "dirt"}.get(plan.floors[k], "stone")
		return "wood"
	if g.air.snowy and g.air.outside(g, at):
		return "snow"
	if g.lvl.key == "deep":
		return "stone"
	var t: Vector2i = g.lvl.tile_of(at)
	for c in g.lvl.def.get("carpets", []):
		if t.x >= c[0] and t.y >= c[1] and t.x < c[0] + c[2] and t.y < c[1] + c[3]:
			return "rug"
	if soft.is_empty():
		_learn_floors()
	return soft.get(g.lvl.room_name_at(t.x, t.y), "stone")


# шаг самого вора: крадётся — почти не слышно, но пол угадывается
func hero_step(g) -> void:
	var h = g.hero
	var ground := floor_at(g, h.pos)
	if g._wearing("mail") and not h.sneaking:
		g._sfx("latch", null, -9.0, 0.2)      # кольца звенят
	if g._wearing("black") and not h.sneaking:
		g._sfx("step_soft", null, 0.0, 0.12)
		return
	if h.sneaking:
		g._sfx("step_soft", null, 0.0, 0.12)
		if ground in ["snow", "grass", "wood"]:
			g._sfx("step_" + ground, null, -13.0, 0.1)
	else:
		g._sfx("step_" + ground, null, 0.0, 0.07)
		if g.air.wet > 0.35 and not g.air.snowy and g.air.outside(g, h.pos):
			g._sfx("splash", null, -13.0, 0.2)


# ---------- кто ходит и замахивается ----------

func _beast(e) -> String:
	return String(e.job.get("kind", "")) if e.job.has("step") else ""


func _walker(g, e, d: float) -> void:
	var foot := int(e.gait / 6.0)
	var kind := _beast(e)
	if foot == int(e.heard.get("foot", foot)) or not e.moving:
		e.heard["foot"] = foot
		return
	e.heard["foot"] = foot
	if kind in ["golem", "spark", "marid", "bat", "ajina", "beetle", "mimic"] or e.job.has("jug"):
		return                              # голем топает сам (golem.gd), джинны летают
	if kind == "dev" or kind == "calf":
		if kind == "calf" or foot == 0:     # шаг у дэва вдвое шире
			g._sfx("dev_step", e.pos, 0.0 if kind == "dev" else -8.0, 0.08)
		return
	if kind in ["ghoul", "spider"]:
		if e.job["step"] == "walk":
			g._sfx("paw", e.pos, 1.0, 0.2)
		return
	if kind in ["bones", "drummer"]:
		g._sfx("bone_step", e.pos, 0.0, 0.1)
		return
	if d > 950.0:
		return
	if e.type == "hound":
		g._sfx("paw", e.pos, 0.0, 0.1)
		return
	var ground := floor_at(g, e.pos)
	if g._is_civ(e):
		if d < 330.0:
			g._sfx("step_" + ground, e.pos, -7.0, 0.12)
		return
	var run: bool = e.state in ["chase", "flee"]
	if ground in ["stone", "wood"]:
		g._sfx("boot_run" if run else "boot", e.pos, 0.0, 0.07)
	else:
		g._sfx("step_" + ground, e.pos, 5.0 if run else 2.0, 0.08)      # мягкий пол глушит и стражу
		if d < 420.0:
			g._sfx("boot_run" if run else "boot", e.pos, -9.0, 0.07)


# замах чудовища слышно в тот же миг, как он начался: вор успевает уйти по звуку
const STEPS := {
	"bones": {"wind": "bone_draw"},
	"spark": {"wind": "jinn_draw"},
	"bat": {"wind": "squeak"},
	"ghoul": {"wind": "dev_draw"},
	"spider": {"wind": "bone_draw"},

	"marid": {"wind": "jinn_draw"},
	"calf": {"lift": "dev_draw"},
	"dev": {"lift": "dev_draw", "drink": "drink", "fall": "dev_hurt"},
}


func _fighter(g, e) -> void:
	var was: Dictionary = e.heard
	var kind := _beast(e)
	if STEPS.has(kind):
		var step := String(e.job["step"])
		if step != was.get("step", step) and STEPS[kind].has(step):
			g._sfx(STEPS[kind][step], e.pos)
		if kind in ["dev", "calf"] and e.hp < int(was.get("hp", e.hp)) and e.hp > 0 and not e.dead:
			g._sfx("dev_hurt", e.pos, 0.0, 0.1 if kind == "dev" else 0.2)
		was["step"] = step
		was["hp"] = e.hp
	var man: bool = kind == "" and not e.job.has("jug") and not e.straw
	if man and not g._is_civ(e):
		var wary: bool = e.state in ["suspicious", "investigate"]
		if wary and not was.get("wary", false) and was.get("state", "") != "chase" and not e.dead:
			if e.type == "hound":
				g._sfx("whine", e.pos, -6.0, 0.1)
			else:
				g._sfx("hmm", e.pos, 0.0, 0.08)
		was["wary"] = wary
	if e.windup > 0.0 and float(was.get("wind", 0.0)) <= 0.0 and man:
		if e.type == "archer" and e.armed and e.wid in ["bow", "crossbow"]:
			g._sfx("bow_draw", e.pos)
		elif e.type != "hound":
			g._sfx("gear", e.pos, 5.0)
	if e.swing > 0.0 and float(was.get("swing", 0.0)) <= 0.0 and man:
		if e.type == "archer" and e.armed and e.wid in ["bow", "crossbow"]:
			g._sfx("bow", e.pos)
		elif e.type == "hound":
			g._sfx("sw_light", e.pos, -3.0)
		else:
			g._sfx(swing(g.WEAPONS[e.wid]) if e.armed else "sw_kick", e.pos)
	if e.dead and not was.get("dead", e.dead) and man and not e.gone:
		g._sfx("body", e.pos)
	was["wind"] = e.windup
	was["swing"] = e.swing
	was["dead"] = e.dead
	was["state"] = e.state


# ---------- петли ----------

func _want(name: String, at, vol := 0.0) -> void:
	aim[name] = [vol, at]


func _nearest(g, spots: Array):
	var best = null
	for at: Vector2 in spots:
		if best == null or at.distance_squared_to(g.hero.pos) < (best as Vector2).distance_squared_to(g.hero.pos):
			best = at
	return best


func _look_round(g) -> void:
	aim = {}
	var h: Vector2 = g.hero.pos
	var air = g.air
	var out: bool = not g.houses.on and air.outside(g, h)
	if air.rain > 0.02 and not air.snowy:
		_want("lp_rain", null, linear_to_db(air.rain) - (0.0 if out else 12.0))
	if air.sand > 0.02:
		_want("lp_wind", null, linear_to_db(air.sand) - (0.0 if out else 11.0))
	var found := {"lp_fountain": [], "lp_fire": [], "lp_mill": []}
	for p in g.props:
		var nm: String = p["name"]
		if nm in ["fountain", "hauz"]:
			if not air.snowy or g.houses.on:
				found["lp_fountain"].append(p["pos"])
		elif nm == "mill":
			if not p.has("gate") or p["gate"]["open"]:
				found["lp_mill"].append(p["pos"])
		elif nm in FIRES:
			found["lp_fire"].append(p["pos"])
	for t: Vector2 in g.lvl.torches:
		if absf(t.x - h.x) < 340.0 and absf(t.y - h.y) < 340.0:
			found["lp_fire"].append(t + Vector2(0, 60))
	for n in found:
		var at = _nearest(g, found[n])
		if at != null:
			_want(n, at)
	if not air.snowy and not g.houses.on:
		var bank := []
		for a in g.lvl.def.get("ariks", []):
			var box := Rect2(a[0], a[1], a[2], a[3])
			bank.append(h.clamp(box.position * TS, box.end * TS))
		if not bank.is_empty():
			_want("lp_water", _nearest(g, bank))
	if g.houses.on and String(g.houses.home.get("kind", "")) == "bath":
		_want("lp_steam", null)
	var naps := []
	var heaps := []
	for e in g.enemies:
		if e.dead or e.gone:
			continue
		var step := String(e.job.get("step", ""))
		if step == "sleep":
			naps.append(e.pos)
		elif step == "heap":
			heaps.append(e.pos)
	if not naps.is_empty():
		_want("lp_snore", _nearest(g, naps))
	if not heaps.is_empty():
		_want("lp_heap", _nearest(g, heaps))


func _run_loops(g, dt: float, live: bool) -> void:
	for n in LOOPS:
		var p: AudioStreamPlayer = loops[n]
		var row: Array = Sfx.LIST[n]
		var to := -60.0
		if live and aim.has(n):
			var at = aim[n][1]
			var d := 0.0 if at == null else (at as Vector2).distance_to(g.hero.pos)
			if at == null or d < float(row[2]):
				to = float(row[1]) + float(aim[n][0]) + (fade(d, float(row[2])) if at != null else 0.0)
				if not p.playing:
					p.stream = Sfx.takes(n)[0]
					p.volume_db = -60.0
					p.bus = _way(g, at, d)
					p.play(randf() * p.stream.get_length())
				elif p.volume_db < -46.0 or tick <= 0.0:
					var bus := _way(g, at, d)
					if bus != p.bus:
						p.bus = bus
		if p.playing:
			p.volume_db = move_toward(p.volume_db, to, dt * (70.0 if to > p.volume_db else 45.0))
			if p.volume_db <= -59.0:
				p.stop()


func _bed_want(g) -> String:
	if g.mode == "lair":
		return "amb_lair"
	if g.mode in ["play", "dead", "win"] and g.lvl != null:
		if g.houses.on:
			return "amb_house"
		if g.lvl.key == "deep":
			return "amb_deep"
	if g._is_day():
		return "amb_day"
	return "amb_winter" if g.air.snowy else "amb_night"


func _run_bed(g, dt: float) -> void:
	var want := _bed_want(g)
	if want != bed_name:
		bed_vol -= dt * 70.0
		if bed_vol <= -58.0 or not bed.playing:
			bed_name = want
			bed_vol = -58.0
			bed.stream = Sfx.takes(want)[0]
			bed.play(randf() * bed.stream.get_length())
	else:
		var to := float(Sfx.LIST[want][1])
		if want in ["amb_day", "amb_night", "amb_winter"] and g.mode == "play" and g.air.shelter:
			to -= 7.0                       # под крышей улица глуше
		if dull:
			to -= 14.0
		bed_vol = move_toward(bed_vol, to, dt * 45.0)
	bed.volume_db = bed_vol


# ---------- кадр ----------

func update(g, dt: float) -> void:
	var live: bool = g.mode == "play" and g.lvl != null and g.streets.place == "street"
	if live:
		for e in g.enemies:
			var d: float = e.pos.distance_to(g.hero.pos)
			if d < 1200.0:
				_walker(g, e, d)
				_fighter(g, e)
	if voices.is_empty() or not g.sfx_ready:
		return
	tick -= dt
	if live and tick <= 0.0:
		Sfx.Pack.look(g)
		_look_round(g)
		dull = g.hero.hide != null and g.hero.hide["kind"] == "fountain" and g.hero.hide["phase"] == "inside"
		var t: Vector2i = g.lvl.tile_of(g.hero.pos)
		var echo: bool = g.lvl.key == "deep" or not g.houses.on and g.lvl.room_name_at(t.x, t.y) in ECHO or aim.has("lp_steam")
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Hall"), 0, echo)
	elif not live:
		dull = false
		if g.mode != "play":      # эхо склепа не тянется в меню и логово
			AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Hall"), 0, false)
	_run_loops(g, dt, live)
	if tick <= 0.0:
		tick = 0.25
	_run_bed(g, dt)
	# долгий звук остаётся на своём месте, а вор идёт мимо
	for v in voices:
		if v.pos != null and v.p.playing:
			var d: float = (v.pos as Vector2).distance_to(g.hero.pos)
			v.p.bus = _way(g, v.pos, d)
			v.p.volume_db = v.vol + fade(d, v.far) - (5.0 if v.p.bus.begins_with("W") else 0.0)


# меню: щёлкает, когда выбор сдвинулся. Зовётся каждый кадр, на паузе тоже
func menus(g) -> void:
	var page: Array = [g.mode, g.pause.open, g.menu.ask.is_empty()]
	var now: Array = page + [g.title_screen.focused_item, g.menu.row, g.menu.tab, g.pause.sel]
	if ui.size() == now.size() and ui != now:
		if ui.slice(0, 3) == page:
			if g.mode in ["title", "settings", "name", "diff"] or g.pause.open != "" or not page[2]:
				g._sfx("ui_move", null, 0.0, 0.03)
		elif g.pause.open != "" and ui[1] == "" or not page[2] and ui[2]:
			g._sfx("ui_ok")
		elif g.pause.open == "" and ui[1] != "" or page[2] and not ui[2]:
			g._sfx("ui_back")
		elif g.mode in ["settings", "name", "diff"] and ui[0] != g.mode:
			g._sfx("ui_ok")
		elif g.mode == "title":
			g._sfx("ui_back")
	ui = now
