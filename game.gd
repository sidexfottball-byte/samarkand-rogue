extends Node2D
# Тень Самарканда: Базар. Вор, скрытность, кража, бой.
# Управление: WASD ходьба, Shift красться, Пробел перекат, ЛКМ удар, ПКМ нож,
# E украсть или взять, Q сменить оружие, R заново.
# Между забегами: логово вора (mode = "lair"), где добыча тратится на улучшения.
# Тест: Godot --headless --fixed-fps 60 --path . -- --autotest
# Снимок: Godot --path . -- --shot=файл.png --tp=6,35 --wait=1.0

const Pix := preload("res://pix.gd")
const Rig := preload("res://rig.gd")
const Lvl := preload("res://level.gd")
const TS := 48.0
const HERO_R := 13.0
const SAVE := "user://save.json"

const WEAPONS := {
	"dagger": {"name": "Кинжал", "spr": "dagger", "range": 64.0, "arc": 2.0, "dmg": 1, "dur": 0.30, "cd": 0.36, "noise": 2.5, "max": -1, "kind": "melee"},
	"spear": {"name": "Копьё", "spr": "spear", "range": 150.0, "arc": 0.7, "dmg": 2, "dur": 0.42, "cd": 0.6, "noise": 3.0, "max": 12, "kind": "melee"},
	"mace": {"name": "Булава", "spr": "mace", "range": 86.0, "arc": 2.2, "dmg": 3, "dur": 0.6, "cd": 0.9, "noise": 5.0, "max": 10, "stun": 1.3, "kind": "melee"},
	"sabre": {"name": "Сабля", "spr": "sword", "range": 96.0, "arc": 2.4, "dmg": 2, "dur": 0.36, "cd": 0.46, "noise": 3.5, "max": 12, "kind": "melee"},
	"bow": {"name": "Лук", "spr": "bow", "range": 0.0, "arc": 0.0, "dmg": 2, "dur": 0.35, "cd": 0.62, "noise": 1.5, "max": 14, "kind": "bow"},
}

# улучшения вора в логове: id, название, мастер, описание, цены уровней
const UPGRADES := [
	{"id": "hp", "name": "Стёганый чапан", "who": "Портниха с Сиаба", "desc": "Ватный халат держит удар: +1 сердце за уровень.", "costs": [60, 140, 260]},
	{"id": "quiet", "name": "Мягкие ичиги", "who": "Сапожник из махалли", "desc": "Сапожки из мягкой кожи: шаги и перекат тише на 20% за уровень.", "costs": [50, 120, 220]},
	{"id": "knives", "name": "Пояс метателя", "who": "Кузнец у Железных ворот", "desc": "+1 метательный нож в начале забега за уровень.", "costs": [40, 90, 170]},
	{"id": "edge", "name": "Точильный камень", "who": "Точильщик с базара", "desc": "Украденное оружие служит на 30% дольше за уровень.", "costs": [70, 160]},
	{"id": "picks", "name": "Отмычки мастера", "who": "Старый взломщик Юсуф", "desc": "Зелёная зона замка шире, и одна лишняя попытка за уровень.", "costs": [60, 150]},
	{"id": "fingers", "name": "Ловкие пальцы", "who": "Фокусник с площади", "desc": "Крадёшь на 20% быстрее, кошельки дают +5 монет за уровень.", "costs": [70, 170]},
]
const LAIR_O := Vector2(36, 150)   # где на экране лежит картинка логова (масштаб 3)

const STALLS := [["Пряности", 18], ["Ткани", 24], ["Лампы", 14], ["Фрукты", 10], ["Украшения", 34]]

# добыча, которую уносят целиком (после кражи её не видно)
const PORTABLE := ["kumgan", "candle", "suzani"]

# районы забега по порядку: ворота одного ведут в следующий, ворота последнего — домой с победой
const DISTRICTS := ["bazaar", "registan"]
const GOAL_VALUE := {"bazaar": 100, "registan": 200}   # сколько стоит цель района при сдаче
const DTEXT := {
	"bazaar": {
		"name": "Базар", "sub": "Ночной базар Сиаб",
		"intro": ["Ночь на Базаре. Достань золотой ключ из хранилища: он открывает северные ворота в Регистан.", "Люк во дворе ведёт в логово: через него можно унести добычу без ключа."],
		"got": "Золотой ключ у тебя! Северные ворота ведут в Регистан.", "got_float": "Ключ!",
		"hud": "Золотой ключ: к воротам!", "gate_open": "Пройти в Регистан", "gate_locked": "Ворота заперты: нужен ключ",
		"gate_msg": "Ворота заперты. Нужен золотой ключ из хранилища.", "goal": "Ключ", "left": "Ключ остался в хранилище",
	},
	"registan": {
		"name": "Регистан", "sub": "Площадь трёх медресе",
		"intro": ["Регистан. Астролябия Улугбека хранится в библиотеке его медресе, на западе площади.", "Ночные дозорные носят фонари: в их свете тебя видно издалека.", "Уходи через ворота мечети Тилля-Кори на севере. Люк в кяриз у южного въезда унесёт добычу без астролябии."],
		"got": "Астролябия Улугбека у тебя! Уходи через ворота Тилля-Кори.", "got_float": "Астролябия!",
		"hud": "Астролябия: к воротам Тилля-Кори!", "gate_open": "Уйти с астролябией", "gate_locked": "Без астролябии не уйти",
		"gate_msg": "Ради астролябии Улугбека и шли. Без неё через ворота не уходи.", "goal": "Астролябия", "left": "Астролябия осталась в медресе",
	},
}


class Hero:
	var pos := Vector2.ZERO
	var face := 0.0
	var hp := 5
	var max_hp := 5
	var inv_t := 0.0
	var roll_t := 0.0
	var roll_cd := 0.0
	var roll_dir := Vector2.RIGHT
	var atk_t := 0.0
	var atk_dur := 0.3
	var atk_hit := true
	var atk_cd := 0.0
	var combo := 0
	var combo_t := 0.0
	var steal = null
	var pick = null
	var knives := 4
	var weapon = null
	var coins := 0
	var key := false
	var dead := false
	var dead_t := 0.0
	var t := 0.0
	var moving := false
	var sneaking := false
	var kb := Vector2.ZERO
	var step_t := 0.0
	var flash := 0.0
	var holster := false


class Enemy:
	var type := "guard"
	var pos := Vector2.ZERO
	var face := 0.0
	var hp := 4
	var state := "patrol"
	var alert := 0.0
	var wps: Array = []
	var wpi := 0
	var wait := 0.0
	var path: Array = []
	var path_i := 0
	var path_goal := Vector2i(-1, -1)
	var repath := 0.0
	var last_seen := Vector2.ZERO
	var unseen := 0.0
	var look_t := 0.0
	var stun := 0.0
	var windup := 0.0
	var swing := 0.0
	var cd := 0.0
	var armed := true
	var wid := "spear"
	var flash := 0.0
	var t := 0.0
	var jump := 0.0
	var dead := false
	var dead_t := 0.0
	var moving := false
	var base_face := 0.0
	var robbed := false
	var atk_dir := Vector2.ZERO
	var noise_pos := Vector2.ZERO
	var kb := Vector2.ZERO


var lvl: Lvl
var hero: Hero
var enemies: Array = []
var props: Array = []
var projs: Array = []
var floaters: Array = []
var msgs: Array = []
var world: Node2D
var light_mat: ShaderMaterial
var lights_cache: Array = []
var cam := Vector2.ZERO
var cam_f := Vector2.ZERO
var shake := 0.0
var time := 0.0
var mode := "play"          # lair, play, dead, win
var mode_t := 0.0
var bank := 0
var runs := 0
var chase_time := 0.0
var bell_done := false
var ever_chase := false
var stat := {"kills": 0, "backstab": 0, "pickpocket": 0, "disarm": 0, "loot": 0, "hits": 0, "bell": 0, "picks": 0}
var win_info := {}
var inp := {"move": Vector2.ZERO, "sneak": false, "roll": false, "attack": false, "throw": false, "interact": false, "switch": false, "aim": Vector2.ZERO}
var prev_keys := {}
var hint_t := 14.0
var autotest := false
var god := false
var shot := ""
var shot_wait := 1.0
var shot_tp := Vector2(-1, -1)
var bot := {}
var noise_vis := 0.0
var lamps: Array = []
var scn := false
var shotdir := ""
var shot_seen := {}
var save_path := SAVE
var up := {}                 # купленные улучшения: id -> уровень
var lair_tex: ImageTexture
var lair_torches: Array = []  # экранные позиции пламени в логове
var lair_sel := 0
var lair_msg := ""
var lair_msg_t := 0.0
var lmb_prev := false
var start_lair := true
var district := 0             # номер района в DISTRICTS
var start_district := 0       # с какого района начинать (для проверок и снимков: --district=registan)
var trophies := 0             # цели прошлых районов этого забега (ключ Базара), сдаются вместе с добычей
var title_t := 0.0            # заставка с названием района
var clean_shot := false       # --clean: снимок без подсказок, сообщений и заставки


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	randomize()
	for a in OS.get_cmdline_user_args():
		if a == "--scn":
			scn = true
			god = false
		if a == "--autotest":
			autotest = true
			god = true
		if a.begins_with("--shot="):
			shot = a.substr(7)
		if a.begins_with("--shotdir="):
			shotdir = a.substr(10)
		if a.begins_with("--wait="):
			shot_wait = float(a.substr(7))
		if a == "--clean":
			clean_shot = true
		if a.begins_with("--district="):
			start_district = maxi(0, DISTRICTS.find(a.substr(11)))
		if a.begins_with("--tp="):
			var parts := a.substr(5).split(",")
			shot_tp = Vector2(float(parts[0]), float(parts[1]))
	# тесты и снимки не трогают настоящее сохранение игрока
	if autotest or scn or shot != "" or shotdir != "":
		save_path = "user://save_test.json"
		start_lair = false
	else:
		_load_save()
	for a in OS.get_cmdline_user_args():
		if a == "--lair":
			start_lair = true
		if a.begins_with("--bank="):
			bank = int(a.substr(7))
		if a.begins_with("--sel="):
			lair_sel = int(a.substr(6))
		if a.begins_with("--up="):
			for kv in a.substr(5).split(","):
				var pr := kv.split(":")
				if pr.size() == 2:
					up[pr[0]] = int(pr[1])
	world = Node2D.new()
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.draw.connect(_draw_world)
	add_child(world)
	var cr := ColorRect.new()
	cr.size = Vector2(1280, 720)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light_mat = ShaderMaterial.new()
	light_mat.shader = load("res://light.gdshader")
	cr.material = light_mat
	cr.z_index = 50
	add_child(cr)
	var hud := Node2D.new()
	hud.set_script(load("res://hud.gd"))
	hud.main = self
	hud.z_index = 60
	add_child(hud)
	_prewarm()
	_bake_lair()
	_new_run()
	if start_lair:
		var keep := lair_sel
		_enter_lair()
		lair_sel = keep
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--demo="):
			var parts := a.substr(7).split(":")
			hero.coins = int(parts[1]) if parts.size() > 1 else 0
			if parts[0] == "escape":
				_escape()
			elif parts[0] == "win":
				hero.key = true
				_win()
	if scn:
		call_deferred("_run_scenarios")


func _prewarm() -> void:
	for st in ["hero", "guard", "archer", "watch"]:
		for d in ["right", "down", "up"]:
			for an in Rig.FRAMES.keys():
				for f in Rig.FRAMES[an]:
					Pix.tex("rig:%s:%s:%s" % [st, d, an], f)
	for n in ["barrel", "crate", "sack", "plant", "urn", "stall", "pillar", "fountain", "table", "cushion", "chest", "coin", "heart", "heart0", "dagger", "spear", "bow", "mace", "sword", "kumgan", "scrolls", "candle", "suzani", "astrolabe", "lampstand", "lantern"]:
		Pix.tex(n)
	Pix.tex("astrolabe", 1)
	Pix.tex("lantern", 1)


func _load_save() -> void:
	if FileAccess.file_exists(save_path):
		var f := FileAccess.open(save_path, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			bank = int(d.get("bank", 0))
			runs = int(d.get("runs", 0))
			up = {}
			var u = d.get("up", {})
			if u is Dictionary:
				for k in u.keys():
					up[String(k)] = int(u[k])


func _save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"bank": bank, "runs": runs, "up": up}))


# ---------- улучшения ----------

func _up(id: String) -> int:
	return int(up.get(id, 0))


func _up_def(id: String) -> Dictionary:
	for u in UPGRADES:
		if u["id"] == id:
			return u
	return {}


# цена следующего уровня; -1, если улучшение уже на максимуме
func _up_cost(id: String) -> int:
	var costs: Array = _up_def(id)["costs"]
	var lv := _up(id)
	return int(costs[lv]) if lv < costs.size() else -1


func _buy(id: String) -> bool:
	var cost := _up_cost(id)
	var u := _up_def(id)
	if cost < 0:
		_lair_say("%s: уже лучше не бывает." % u["name"])
		return false
	if bank < cost:
		_lair_say("Не хватает монет: нужно %d, в тайнике %d." % [cost, bank])
		return false
	bank -= cost
	up[id] = _up(id) + 1
	_save()
	_lair_say("Куплено: %s, уровень %d." % [u["name"], _up(id)])
	return true


func _quiet_k() -> float:
	return 1.0 - 0.2 * float(_up("quiet"))


func _edge_k() -> float:
	return 1.0 + 0.3 * float(_up("edge"))


func _steal_k() -> float:
	return 1.0 - 0.2 * float(_up("fingers"))


# ---------- запуск забега ----------

func _new_run() -> void:
	mode = "play"
	mode_t = 0.0
	# нажатие, которым вышли из логова, не должно сработать в забеге
	inp["roll"] = false
	inp["interact"] = false
	ever_chase = false
	trophies = 0
	stat = {"kills": 0, "backstab": 0, "pickpocket": 0, "disarm": 0, "loot": 0, "hits": 0, "bell": 0, "picks": 0}
	hint_t = 14.0
	hero = Hero.new()
	hero.face = 0.0
	hero.weapon = null
	hero.max_hp = 5 + _up("hp")
	hero.hp = hero.max_hp
	hero.knives = 4 + _up("knives")
	district = start_district
	_load_district()
	bot = {"stage": 0, "t": 0.0, "stuck": 0.0, "last": Vector2.ZERO}


# загрузка района: карта, предметы, стража, свет. Герой и его добыча переходят как есть.
func _load_district() -> void:
	var dk: String = DISTRICTS[district]
	lvl = Lvl.new()
	lvl.key = dk
	lvl.build()
	RenderingServer.set_default_clear_color(Pix.PAL[dk]["void"])
	enemies = []
	props = []
	projs = []
	floaters = []
	msgs = []
	chase_time = 0.0
	bell_done = false
	hero.key = false
	hero.steal = null
	hero.pick = null
	hero.pos = lvl.start_pos * TS
	hero.face = -PI / 2.0 if dk == "registan" else 0.0
	if dk == "registan":
		_props_registan()
		_enemies_registan()
	else:
		_props_bazaar()
		_enemies_bazaar()
	lamps = []
	for p in props:
		if p["name"] == "stall":
			lamps.append(Vector4(p["pos"].x, p["pos"].y - 55.0, 250.0, 0.8))
		elif p["name"] == "fountain":
			lamps.append(Vector4(p["pos"].x, p["pos"].y - 30.0, 280.0, 0.6))
		elif p["name"] == "lampstand":
			lamps.append(Vector4(p["pos"].x, p["pos"].y - 84.0, 310.0, 1.0))
		elif p["name"] == "astrolabe":
			lamps.append(Vector4(p["pos"].x, p["pos"].y - 40.0, 170.0, 0.5))
	if dk == "registan":
		lamps.append(Vector4(32.0 * TS, 8.6 * TS, 240.0, 0.6))
		lamps.append(Vector4(32.0 * TS, 40.0 * TS, 200.0, 0.45))
	else:
		lamps.append(Vector4(56.5 * TS, 31.0 * TS, 260.0, 0.7))
		lamps.append(Vector4(12.0 * TS, 11.8 * TS, 300.0, 0.8))
		lamps.append(Vector4(57.0 * TS, 12.5 * TS, 260.0, 0.6))
		lamps.append(Vector4(7.0 * TS, 34.5 * TS, 200.0, 0.5))
	if shot_tp.x >= 0.0:
		hero.pos = shot_tp * TS
	cam_f = hero.pos - Vector2(640, 360)
	cam = cam_f.round()
	for line in DTEXT[dk]["intro"]:
		_say(line, 7.0)
	title_t = 3.2 if district > 0 or start_district > 0 else 0.0
	if clean_shot:
		msgs = []
		title_t = 0.0
		hint_t = 0.0


# ворота пройдены: цель района становится трофеем, вор идёт в следующий район
func _next_district() -> void:
	trophies += int(GOAL_VALUE[DISTRICTS[district]])
	district += 1
	_load_district()
	if not autotest:
		hint_t = 0.0


func _prop(name: String, tx: float, ty: float, cols: Array, los_block: bool = false, kind: String = "deco", extra: Dictionary = {}) -> Dictionary:
	var p := {"name": name, "pos": Vector2(tx, ty) * TS, "cols": cols, "los": los_block, "kind": kind, "taken": false, "t": 0.0}
	p.merge(extra, true)
	props.append(p)
	for c in cols:
		var cp: Vector2 = p["pos"] + c[0]
		var rr: float = c[1] + 10.0
		var t0 := lvl.tile_of(cp - Vector2(rr, rr))
		var t1 := lvl.tile_of(cp + Vector2(rr, rr))
		for yy in range(t0.y, t1.y + 1):
			for xx in range(t0.x, t1.x + 1):
				var cc := lvl.center_of(Vector2i(xx, yy))
				if cc.distance_to(cp) < rr + 14.0 and lvl.astar.is_in_boundsv(Vector2i(xx, yy)):
					lvl.astar.set_point_solid(Vector2i(xx, yy), true)
	return p


func _circ(r: float) -> Array:
	return [[Vector2.ZERO, r]]


func _props_bazaar() -> void:
	# двор
	_prop("barrel", 5.5, 31.4, _circ(16))
	_prop("barrel", 6.6, 31.3, _circ(16))
	_prop("crate", 15.5, 31.6, _circ(20))
	_prop("sack", 16.4, 32.7, _circ(14))
	_prop("crate", 5.5, 37.6, _circ(20))
	_prop("plant", 16.5, 37.9, _circ(14))
	_prop("barrel", 10.0, 31.3, _circ(16))
	_prop("urn", 12.5, 37.8, _circ(12), false, "deco")
	_prop("sack", 12.6, 36.0, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	_prop("hatch", 8.5, 33.4, [], false, "hatch", {"time": 0.0, "label": "Люк в подземный ход"})
	# рынок: лавки
	var sx := [26.0, 31.0, 40.0, 45.0]
	for k in 4:
		var kind := "loot"
		var ex := {}
		if k == 1:
			kind = "weapon"
			ex = {"wid": "sabre", "label": "Сабля", "time": 0.7}
		else:
			var st = STALLS[(k * 2 + 1) % STALLS.size()]
			ex = {"label": st[0], "value": st[1] + randi() % 8, "time": 0.9}
		_prop("stall", sx[k], 26.8, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, kind, ex)
	var sx2 := [26.5, 32.0, 40.0, 45.0]
	for k in 4:
		var kind := "loot"
		var ex := {}
		if k == 2:
			kind = "weapon"
			ex = {"wid": "mace", "label": "Булава", "time": 0.7}
		else:
			var st = STALLS[(k * 3 + 2) % STALLS.size()]
			ex = {"label": st[0], "value": st[1] + randi() % 8, "time": 0.9}
		_prop("stall", sx2[k], 36.2, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, kind, ex)
	_prop("fountain", 34.5, 32.0, [[Vector2(0, -22), 66.0]])
	_prop("pillar", 27.5, 31.5, [[Vector2(0, -6), 18.0]], true)
	_prop("pillar", 41.5, 31.5, [[Vector2(0, -6), 18.0]], true)
	for bp in [Vector2(23.4, 23.6), Vector2(24.5, 23.5), Vector2(46.6, 23.6), Vector2(23.5, 37.6), Vector2(46.5, 37.7)]:
		_prop("barrel", bp.x, bp.y, _circ(16))
	_prop("crate", 23.5, 28.6, _circ(20))
	_prop("crate", 46.4, 30.0, _circ(20))
	_prop("sack", 46.6, 24.8, _circ(14))
	# чайхана
	_prop("table", 55.0, 29.8, [[Vector2(0, -8), 30.0]])
	_prop("table", 58.2, 32.0, [[Vector2(0, -8), 30.0]])
	_prop("cushion", 54.0, 33.2, [], false, "deco")
	_prop("cushion", 59.3, 28.6, [], false, "deco")
	_prop("chest", 59.4, 27.5, _circ(20), false, "chest", {"locked": true, "pins": 2, "value": 48, "label": "Сундучок чайханщика", "time": 0.0, "speed": 1.0})
	_prop("sack", 53.6, 34.8, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	# переулок
	_prop("barrel", 30.0, 11.6, _circ(16))
	_prop("barrel", 31.1, 11.5, _circ(16))
	_prop("crate", 38.0, 14.8, _circ(20))
	_prop("barrel", 44.5, 14.7, _circ(16))
	_prop("sack", 36.0, 14.4, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	# хранилище
	_prop("chest", 12.0, 9.3, _circ(22), false, "keychest", {"locked": true, "pins": 4, "label": "Сундук с золотым ключом", "time": 0.0, "speed": 1.25})
	_prop("chest", 8.3, 9.3, _circ(20), false, "chest", {"locked": true, "pins": 2, "value": 60, "label": "Сундук с монетами", "time": 0.0, "speed": 1.0})
	_prop("plant", 6.8, 14.8, _circ(14))
	_prop("plant", 17.0, 14.8, _circ(14))
	_prop("urn", 16.4, 14.3, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	# двор у ворот
	_prop("crate", 53.6, 16.6, _circ(20))
	_prop("crate", 60.0, 16.6, _circ(20))
	_prop("barrel", 53.5, 9.8, _circ(16))
	_prop("barrel", 60.3, 9.8, _circ(16))
	_prop("plant", 58.9, 9.6, _circ(14))


func _enemy(type: String, tx: float, ty: float, wps: Array, face: float = 0.0) -> Enemy:
	var e := Enemy.new()
	e.type = type
	e.pos = Vector2(tx, ty) * TS
	e.face = face
	e.base_face = face
	e.hp = {"guard": 4, "archer": 3, "watch": 5}[type]
	e.wid = {"guard": "spear", "archer": "bow", "watch": "sabre"}[type]
	for w in wps:
		e.wps.append(Vector2(w) * TS)
	enemies.append(e)
	return e


func _enemies_bazaar() -> void:
	# рынок
	_enemy("guard", 24.5, 30.5, [Vector2(24.5, 30.5), Vector2(30, 24.2), Vector2(39, 24.2), Vector2(45.5, 30.5), Vector2(39, 33.2), Vector2(30, 33.2)])
	_enemy("guard", 24.0, 37.5, [Vector2(24, 37.5), Vector2(45, 37.5)])
	# чайхана
	_enemy("archer", 54.5, 28.5, [Vector2(54.5, 28.5), Vector2(58, 28.5), Vector2(58, 33.8), Vector2(54.5, 33.8)])
	# переулок
	_enemy("guard", 25.0, 12.5, [Vector2(25, 12.5), Vector2(45, 12.5)])
	_enemy("guard", 46.0, 12.4, [Vector2(46, 12.4)], PI)
	# хранилище
	_enemy("guard", 8.0, 13.5, [Vector2(8, 13.5), Vector2(16, 13.5), Vector2(16, 11.4), Vector2(8, 11.4)])
	# ворота
	_enemy("guard", 55.0, 13.0, [Vector2(55, 13), Vector2(60, 13)])
	_enemy("archer", 57.0, 15.6, [Vector2(57, 15.6)], -PI / 2.0)


# Регистан: площадь, медресе Улугбека с библиотекой, Тилля-Кори, галерея, Шердор
func _props_registan() -> void:
	# южный въезд: здесь вор входит с Базара
	_prop("hatch", 28.5, 40.4, [], false, "hatch", {"time": 0.0, "label": "Люк в кяриз"})
	_prop("crate", 26.8, 38.8, _circ(20))
	_prop("barrel", 36.4, 38.7, _circ(16))
	_prop("barrel", 37.2, 39.6, _circ(16))
	_prop("sack", 35.8, 41.9, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	# площадь: фонари на столбах, менялы, звезда в мостовой
	for lp in [Vector2(24.0, 24.0), Vector2(40.0, 24.0), Vector2(24.0, 32.6), Vector2(40.0, 32.6)]:
		_prop("lampstand", lp.x, lp.y, [[Vector2(0, -4), 10.0]], true)
	_prop("stall", 21.5, 28.6, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "loot", {"label": "Лавка менялы", "value": 30 + randi() % 8, "time": 0.9})
	_prop("stall", 43.0, 28.6, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "loot", {"label": "Бухарский шёлк", "value": 26 + randi() % 8, "time": 0.9})
	_prop("kumgan", 19.0, 35.4, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Медный кумган", "value": 22, "time": 0.7})
	_prop("crate", 44.8, 21.2, _circ(20))
	_prop("barrel", 19.0, 21.0, _circ(16))
	_prop("barrel", 44.9, 35.0, _circ(16))
	# медресе Улугбека: двор с хаузом и деревьями
	_prop("fountain", 9.0, 25.6, [[Vector2(0, -22), 66.0]])
	for tp in [Vector2(3.8, 24.6), Vector2(13.5, 19.8), Vector2(13.6, 30.9)]:
		_prop("plant", tp.x, tp.y, _circ(14))
	_prop("chest", 4.3, 30.6, _circ(20), false, "chest", {"locked": true, "pins": 2, "value": 52, "label": "Сундук мударриса", "time": 0.0, "speed": 1.05})
	_prop("kumgan", 12.4, 20.0, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Медный кумган", "value": 24, "time": 0.7})
	# библиотека Улугбека: астролябия на подставке, стеллажи звёздных таблиц
	_prop("astrolabe", 9.0, 8.5, _circ(22), false, "keychest", {"locked": true, "pins": 5, "label": "Астролябия Улугбека", "time": 0.0, "speed": 1.35})
	_prop("scrolls", 4.6, 7.8, [[Vector2(0, -8), 22.0]], true, "loot", {"label": "Звёздные таблицы", "value": 38, "time": 1.1})
	_prop("scrolls", 13.4, 7.8, [[Vector2(0, -8), 22.0]], true, "loot", {"label": "Трактат об астрономии", "value": 34, "time": 1.1})
	_prop("urn", 13.6, 12.8, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	_prop("plant", 4.4, 12.9, _circ(14))
	# Тилля-Кори: золочёная мечеть, ряд колонн, ворота на выход в северной стене
	for cx in [24.5, 28.0, 36.0, 39.5]:
		_prop("pillar", cx, 11.2, [[Vector2(0, -6), 18.0]], true)
	_prop("candle", 23.4, 7.4, [[Vector2(0, -4), 10.0]], false, "loot", {"label": "Золочёный подсвечник", "value": 44, "time": 0.9})
	_prop("chest", 40.3, 7.6, _circ(20), false, "chest", {"locked": true, "pins": 3, "value": 70, "label": "Сундук с пожертвованиями", "time": 0.0, "speed": 1.15})
	# галерея между Тилля-Кори и Шердором
	for cx in [51.5, 55.0, 58.5]:
		_prop("pillar", cx, 10.8, [[Vector2(0, -6), 18.0]], true)
	_prop("kumgan", 59.6, 8.3, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Медный кумган", "value": 22, "time": 0.7})
	_prop("sack", 59.6, 13.2, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	# медресе Шердор
	_prop("fountain", 55.0, 25.6, [[Vector2(0, -22), 66.0]])
	for tp in [Vector2(53.2, 19.8), Vector2(59.6, 19.8), Vector2(50.0, 30.9)]:
		_prop("plant", tp.x, tp.y, _circ(14))
	_prop("suzani", 51.4, 30.8, [[Vector2(0, -4), 14.0]], false, "loot", {"label": "Сюзане", "value": 32, "time": 1.0})
	_prop("chest", 59.4, 30.6, _circ(20), false, "chest", {"locked": true, "pins": 3, "value": 64, "label": "Сундук казначея", "time": 0.0, "speed": 1.15})


func _enemies_registan() -> void:
	# площадь: стражник по кругу, дозорный с фонарём поперёк
	_enemy("guard", 20.5, 22.0, [Vector2(20.5, 22.0), Vector2(43.5, 22.0), Vector2(43.5, 34.4), Vector2(20.5, 34.4)])
	_enemy("watch", 27.0, 27.0, [Vector2(27.0, 27.0), Vector2(37.0, 27.0)])
	# двор Улугбека и библиотека
	_enemy("guard", 6.0, 22.5, [Vector2(6.0, 22.5), Vector2(12.0, 22.5)])
	_enemy("watch", 5.0, 11.6, [Vector2(5.0, 11.6), Vector2(13.0, 11.6)])
	# Тилля-Кори
	_enemy("archer", 37.6, 8.2, [Vector2(37.6, 8.2)], PI / 2.0)
	_enemy("guard", 25.0, 12.8, [Vector2(25.0, 12.8), Vector2(39.0, 12.8)])
	# галерея
	_enemy("guard", 50.4, 8.8, [Vector2(50.4, 8.8), Vector2(58.8, 8.8)])
	# Шердор
	_enemy("watch", 51.0, 21.5, [Vector2(51.0, 21.5), Vector2(58.5, 21.5), Vector2(58.5, 29.0), Vector2(51.0, 29.0)])
	_enemy("archer", 60.0, 24.0, [Vector2(60.0, 24.0)], PI)


# ---------- ввод ----------

func _jp(code: int) -> bool:
	var down := Input.is_key_pressed(code)
	var was: bool = prev_keys.get(code, false)
	prev_keys[code] = down
	return down and not was


func _poll_input() -> void:
	if autotest:
		_bot_step()
		return
	var mv := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		mv.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		mv.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		mv.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		mv.y += 1.0
	inp["move"] = mv
	inp["sneak"] = Input.is_key_pressed(KEY_SHIFT)
	inp["roll"] = _jp(KEY_SPACE)
	inp["interact"] = _jp(KEY_E)
	inp["switch"] = _jp(KEY_Q)
	inp["attack"] = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	inp["throw"] = rmb and not prev_keys.get("rmb", false)
	prev_keys["rmb"] = rmb
	inp["aim"] = get_viewport().get_mouse_position() + cam


# ---------- главный цикл ----------

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	time += dt
	mode_t += dt
	_poll_input()
	var key_r := _jp(KEY_R)
	var key_enter := _jp(KEY_ENTER)
	if mode == "lair":
		_update_lair(dt, key_enter)
	elif mode == "play" and key_r and not autotest:
		_new_run()
	elif mode in ["dead", "win"] and not autotest and mode_t > 1.0 and (key_r or key_enter or inp["interact"]):
		_enter_lair()
	if mode == "lair":
		pass
	elif mode == "play":
		_update_play(dt)
	else:
		hero.t += dt
		if hero.dead:
			hero.dead_t += dt
		_update_fx(dt)
		if autotest:
			_finish_autotest()
	_update_cam(dt)
	_update_lights()
	world.queue_redraw()
	if shotdir != "":
		_event_shots()
	if shot != "" and time > shot_wait:
		get_viewport().get_texture().get_image().save_png(shot)
		print("SHOT ", shot)
		get_tree().quit()


func _update_play(dt: float) -> void:
	hint_t -= dt
	title_t = maxf(0.0, title_t - dt)
	_update_hero(dt)
	for e: Enemy in enemies:
		_update_enemy(e, dt)
	_update_projs(dt)
	_update_fx(dt)
	# колокол: если долго гоняют, приходит подкрепление
	var chasing := false
	for e: Enemy in enemies:
		if not e.dead and e.state == "chase":
			chasing = true
	if chasing:
		chase_time += dt
	elif chase_time > 0.0:
		chase_time = maxf(0.0, chase_time - dt * 0.5)
	if chase_time > 9.0 and not bell_done:
		_ring_bell()


func _ring_bell() -> void:
	bell_done = true
	stat["bell"] += 1
	_say("Колокол! Вся стража бежит к тебе.", 4.0)
	shake = 0.5
	for e: Enemy in enemies:
		if not e.dead and e.state != "chase":
			e.state = "search"
			e.last_seen = hero.pos
			e.alert = 1.0
			e.look_t = 4.0
			e.path_goal = Vector2i(-1, -1)
	for k in 2:
		var ne := _enemy("guard", lvl.bell_pos.x, lvl.bell_pos.y + k * 0.9, [])
		ne.state = "chase"
		ne.alert = 1.0
		ne.last_seen = hero.pos


func _say(text: String, t: float = 3.0) -> void:
	msgs.append({"text": text, "t": t})
	if msgs.size() > 4:
		msgs.pop_front()


func _float(text: String, pos: Vector2, col: Color = Color.WHITE) -> void:
	floaters.append({"text": text, "pos": pos, "t": 1.1, "col": col})


func _update_fx(dt: float) -> void:
	for m in msgs:
		m["t"] -= dt
	msgs = msgs.filter(func(m): return m["t"] > 0.0)
	for f in floaters:
		f["t"] -= dt
		f["pos"] += Vector2(0, -26) * dt
	floaters = floaters.filter(func(f): return f["t"] > 0.0)
	shake = maxf(0.0, shake - dt * 2.5)
	noise_vis = maxf(0.0, noise_vis - dt * 1.5)


func _update_cam(dt: float) -> void:
	if mode == "lair":
		cam = Vector2.ZERO
		cam_f = cam
		world.position = Vector2.ZERO
		return
	var target := hero.pos - Vector2(640, 380)
	target.x = clampf(target.x, 0.0, Lvl.W * TS - 1280.0)
	target.y = clampf(target.y, 0.0, Lvl.H * TS - 720.0)
	cam_f = cam_f.lerp(target, minf(1.0, dt * 7.0))
	cam = cam_f.round()
	world.position = -cam + (Vector2(randf() - 0.5, randf() - 0.5) * shake * 14.0).round()


# ---------- столкновения ----------

func _blocked(p: Vector2, r: float) -> bool:
	var x0 := floori((p.x - r) / TS)
	var x1 := floori((p.x + r) / TS)
	var y0 := floori((p.y - r) / TS)
	var y1 := floori((p.y + r) / TS)
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			if not lvl.is_floor(tx, ty):
				return true
	return false


# насколько круг героя вдавлен в предметы (0 — не касается)
func _prop_pen(p: Vector2, r: float) -> float:
	var worst := 0.0
	for pr in props:
		for c in pr["cols"]:
			var cp: Vector2 = pr["pos"] + c[0]
			var pen: float = r + float(c[1]) - p.distance_to(cp)
			if pen > worst:
				worst = pen
	return worst


# движение по осям: шаг принимается, только если не упирается в стену
# и не вдавливается глубже в предмет (никаких выталкиваний и рывков)
func _slide(p: Vector2, d: Vector2, r: float) -> Vector2:
	var base_pen := _prop_pen(p, r)
	var np := p + Vector2(d.x, 0.0)
	var pen1 := _prop_pen(np, r)
	if _blocked(np, r) or pen1 > base_pen + 0.001:
		np.x = p.x
		pen1 = base_pen
	var np2 := np + Vector2(0.0, d.y)
	if _blocked(np2, r) or _prop_pen(np2, r) > pen1 + 0.001:
		np2.y = np.y
	return np2

func _los(a: Vector2, b: Vector2) -> bool:
	if not lvl.los(a, b):
		return false
	var d := b - a
	var dist := d.length()
	if dist < 1.0:
		return true
	var dir := d / dist
	for pr in props:
		if not pr["los"]:
			continue
		for c in pr["cols"]:
			var cp: Vector2 = pr["pos"] + c[0]
			var t := clampf((cp - a).dot(dir), 0.0, dist)
			var closest := a + dir * t
			if closest.distance_to(cp) < float(c[1]) * 0.8:
				return false
	return true


func _light_at(p: Vector2) -> float:
	var l := 0.0
	for tp: Vector2 in lvl.torches:
		var d := ((p - tp) * Vector2(1.0, 1.3)).length()
		var t := clampf(1.0 - d / 330.0, 0.0, 1.0)
		l += t * t * 1.0
	for lp: Vector4 in lamps:
		var d2 := ((p - Vector2(lp.x, lp.y)) * Vector2(1.0, 1.3)).length()
		var t2 := clampf(1.0 - d2 / lp.z, 0.0, 1.0)
		l += t2 * t2 * lp.w
	for e: Enemy in enemies:
		if e.type == "watch" and not e.dead:
			var d3 := ((p - _lantern_pos(e)) * Vector2(1.0, 1.3)).length()
			var t3 := clampf(1.0 - d3 / 230.0, 0.0, 1.0)
			l += t3 * t3 * 0.9
	return clampf(l + 0.08, 0.0, 1.0)


# ---------- шум ----------

func _noise(pos: Vector2, radius_tiles: float, source_hero: bool = false) -> void:
	if source_hero:
		noise_vis = maxf(noise_vis, clampf(radius_tiles / 6.0, 0.0, 1.0))
	var r := radius_tiles * TS
	for e: Enemy in enemies:
		if e.dead or e.stun > 0.0:
			continue
		if e.state == "chase":
			continue
		var d := e.pos.distance_to(pos)
		if d < r:
			e.noise_pos = pos
			e.alert = maxf(e.alert, 0.45)
			if e.state != "investigate" and e.state != "search":
				e.state = "investigate"
				e.path_goal = Vector2i(-1, -1)
				e.look_t = 0.0


# ---------- герой ----------

func _angle_diff(a: float, b: float) -> float:
	return absf(angle_difference(a, b))


func _stolen_active() -> bool:
	return hero.weapon != null and not hero.holster


func _weapon_def() -> Dictionary:
	if _stolen_active():
		return WEAPONS[hero.weapon["id"]]
	return WEAPONS["dagger"]


func _update_hero(dt: float) -> void:
	var h := hero
	if h.dead:
		h.dead_t += dt
		return
	h.t += dt
	h.inv_t = maxf(0.0, h.inv_t - dt)
	h.roll_cd = maxf(0.0, h.roll_cd - dt)
	h.atk_cd = maxf(0.0, h.atk_cd - dt)
	h.flash = maxf(0.0, h.flash - dt)
	h.combo_t -= dt
	if h.combo_t <= 0.0:
		h.combo = 0
	var mv: Vector2 = inp["move"]
	h.sneaking = bool(inp["sneak"])
	h.moving = false
	var rooted := h.steal != null or h.pick != null
	if h.kb.length() > 5.0:
		h.pos = _slide(h.pos, h.kb * dt, HERO_R)
		h.kb *= maxf(0.0, 1.0 - dt * 9.0)
	if h.roll_t > 0.0:
		h.roll_t -= dt
		h.pos = _slide(h.pos, h.roll_dir * 460.0 * dt, HERO_R)
		h.moving = true
	elif rooted:
		if mv.length() > 0.1:
			_cancel_action("Прервал.")
		else:
			_update_steal(dt)
			_update_pick(dt)
	else:
		var speed := 215.0
		if h.sneaking:
			speed = 105.0
		if h.atk_t > 0.0:
			speed *= 0.45
		if mv.length() > 0.1:
			var v := mv.normalized() * speed
			h.pos = _slide(h.pos, v * dt, HERO_R)
			h.moving = true
			if h.atk_t <= 0.0:
				h.face = v.angle()
			h.step_t -= dt
			if h.step_t <= 0.0:
				h.step_t = 0.4 if not h.sneaking else 0.5
				_noise(h.pos, (0.9 if h.sneaking else 3.4) * _quiet_k(), true)
		_actions(dt)
	if h.atk_t > 0.0:
		h.atk_t -= dt
		if not h.atk_hit and h.atk_t <= h.atk_dur * 0.5:
			h.atk_hit = true
			_hero_strike()


func _cancel_action(msg: String) -> void:
	if hero.steal != null or hero.pick != null:
		_say(msg, 1.5)
	hero.steal = null
	hero.pick = null


func _actions(_dt: float) -> void:
	var h := hero
	var aim: Vector2 = inp["aim"]
	if inp["roll"] and h.roll_cd <= 0.0 and h.atk_t <= 0.0:
		var d: Vector2 = inp["move"]
		if d.length() < 0.1:
			d = Vector2.from_angle(h.face)
		h.roll_dir = d.normalized()
		h.face = h.roll_dir.angle()
		h.roll_t = 0.3
		h.roll_cd = 0.75
		h.inv_t = maxf(h.inv_t, 0.3)
		_noise(h.pos, 3.0 * _quiet_k(), true)
		return
	if inp["attack"] and h.atk_cd <= 0.0 and h.atk_t <= 0.0:
		_start_attack(aim)
		return
	if inp["throw"] and h.knives > 0 and h.atk_t <= 0.0:
		h.knives -= 1
		h.face = (aim - h.pos).angle()
		var dir := Vector2.from_angle(h.face)
		projs.append({"pos": h.pos + dir * 20.0, "vel": dir * 720.0, "dmg": 1, "own": "hero", "kind": "knife", "life": 1.2})
		h.atk_t = 0.2
		h.atk_dur = 0.2
		h.atk_hit = true
		h.atk_cd = 0.25
		return
	if inp["switch"] and h.weapon != null:
		h.holster = not h.holster
		_say("Достал кинжал." if h.holster else "Взял %s." % String(WEAPONS[h.weapon["id"]]["name"]).to_lower(), 1.5)
	if inp["interact"]:
		_interact()


func _start_attack(aim: Vector2) -> void:
	var h := hero
	var w := _weapon_def()
	h.face = (aim - h.pos).angle()
	h.atk_dur = float(w["dur"])
	h.atk_t = h.atk_dur
	h.atk_hit = false
	h.atk_cd = float(w["cd"])
	if not _stolen_active():
		h.combo += 1
		h.combo_t = 0.7


func _hero_strike() -> void:
	var h := hero
	var w := _weapon_def()
	var dmg: int = int(w["dmg"])
	if not _stolen_active() and h.combo >= 3:
		dmg += 1
		h.combo = 0
	_noise(h.pos, float(w["noise"]), true)
	if w["kind"] == "bow":
		var dir := Vector2.from_angle(h.face)
		projs.append({"pos": h.pos + dir * 24.0, "vel": dir * 780.0, "dmg": dmg, "own": "hero", "kind": "arrow", "life": 1.4})
		_use_weapon()
		return
	var hit_any := false
	for e: Enemy in enemies:
		if e.dead:
			continue
		var to: Vector2 = e.pos - h.pos
		var d := to.length()
		if d > float(w["range"]) + 14.0:
			continue
		if _angle_diff(h.face, to.angle()) > float(w["arc"]) * 0.5 and d > 26.0:
			continue
		hit_any = true
		var unaware: bool = e.state != "chase" and e.alert < 0.95
		var behind := _angle_diff(e.face, to.angle()) < 1.2
		if unaware and behind:
			stat["backstab"] += 1
			_float("Тихо!", e.pos + Vector2(0, -90), Color("7ee0ff"))
			_kill_enemy(e, true)
			_noise(e.pos, 1.5, true)
		else:
			_hurt_enemy(e, dmg, to.normalized(), float(w.get("stun", 0.0)))
	if hit_any:
		_use_weapon()
		shake = maxf(shake, 0.12)


func _use_weapon() -> void:
	if not _stolen_active():
		return
	hero.weapon["dur"] -= 1
	if hero.weapon["dur"] <= 0:
		_say("%s сломалось!" % WEAPONS[hero.weapon["id"]]["name"], 2.5)
		hero.weapon = null


func _hurt_enemy(e: Enemy, dmg: int, dir: Vector2, stun: float) -> void:
	e.hp -= dmg
	e.flash = 0.18
	e.kb = dir * 260.0
	if stun > 0.0:
		e.stun = stun
		e.windup = 0.0
	if e.hp <= 0:
		_kill_enemy(e, false)
		return
	_float("-%d" % dmg, e.pos + Vector2(0, -80), Color("ffd0d0"))
	if e.state != "chase":
		_set_chase(e)
	_noise(e.pos, 5.0)


func _kill_enemy(e: Enemy, silent: bool) -> void:
	e.dead = true
	e.dead_t = 0.0
	e.state = "dead"
	e.windup = 0.0
	stat["kills"] += 1
	if e.armed:
		var wid := e.wid
		var dur: int = int(WEAPONS[wid]["max"]) / 2 + randi() % 3
		var p := _prop("sack", 0.0, 0.0, [], false, "drop", {"wid": wid, "dur": dur, "label": WEAPONS[wid]["name"], "time": 0.4})
		p["pos"] = e.pos + Vector2(26, 6)
		p["name"] = "weapon_drop"
		e.armed = false
	if not silent:
		_noise(e.pos, 4.0)


func _set_chase(e: Enemy) -> void:
	if e.state != "chase":
		e.state = "chase"
		e.jump = 0.45
		e.alert = 1.0
		e.unseen = 0.0
		e.path_goal = Vector2i(-1, -1)
		ever_chase = true
		# соседи слышат тревогу
		for o: Enemy in enemies:
			if o != e and not o.dead and o.state in ["patrol", "look", "suspicious"]:
				if o.pos.distance_to(e.pos) < 7.0 * TS:
					o.state = "investigate"
					o.noise_pos = hero.pos
					o.alert = maxf(o.alert, 0.5)
					o.path_goal = Vector2i(-1, -1)
	e.last_seen = hero.pos


func _hurt_hero(dmg: int, from: Vector2) -> void:
	var h := hero
	if h.inv_t > 0.0 or h.dead:
		return
	stat["hits"] += 1
	if god:
		h.inv_t = 0.6
		return
	h.hp -= dmg
	h.inv_t = 0.9
	h.flash = 0.25
	h.kb = (h.pos - from).normalized() * 320.0
	shake = 0.6
	if h.hp <= 0:
		h.dead = true
		h.dead_t = 0.0
		h.hp = 0
		mode = "dead"
		mode_t = 0.0
		runs += 1
		_save()
		_say("Тебя схватили. Вся несданная добыча потеряна.", 6.0)


# ---------- действия: кража, взлом, подбор ----------

func _interact_target() -> Dictionary:
	var h := hero
	# обезоружить: стражник замахивается рядом
	for e: Enemy in enemies:
		if e.dead or not e.armed:
			continue
		if e.windup > 0.0 and e.pos.distance_to(h.pos) < 110.0:
			return {"type": "disarm", "obj": e, "label": "Обезоружить"}
	# карманная кража со спины
	for e: Enemy in enemies:
		if e.dead or e.robbed or e.state == "chase" or e.alert > 0.8:
			continue
		var to := h.pos - e.pos
		if to.length() < 78.0 and _angle_diff(e.face, to.angle()) > 1.9:
			return {"type": "pickpocket", "obj": e, "label": "Обокрасть"}
	var best = null
	var bd := 90.0
	for p in props:
		if p["taken"]:
			continue
		var k: String = p["kind"]
		if k in ["deco"]:
			continue
		var d: float = h.pos.distance_to(p["pos"])
		if p["name"] == "stall":
			d = h.pos.distance_to(p["pos"] + Vector2(0, 14)) - 30.0
		if d < bd:
			bd = d
			best = p
	if best != null:
		var lab: String = best.get("label", "Взять")
		if best["kind"] == "hatch":
			if h.coins + trophies > 0:
				return {"type": "hatch", "obj": best, "label": "Уйти в логово с добычей (%d)" % (h.coins + trophies)}
			return {"type": "hatch", "obj": best, "label": "Люк в логово: пока нечего унести"}
		if best["kind"] in ["chest", "keychest"]:
			return {"type": "chest", "obj": best, "label": "Взломать: " + lab}
		if best["kind"] == "loot":
			return {"type": "prop", "obj": best, "label": "Своровать: " + lab}
		return {"type": "prop", "obj": best, "label": "Взять: " + lab}
	if h.pos.distance_to(lvl.gate_pos) < 110.0:
		var dgt: Dictionary = DTEXT[DISTRICTS[district]]
		return {"type": "gate", "obj": null, "label": dgt["gate_open"] if h.key else dgt["gate_locked"]}
	return {}


func _interact() -> void:
	var tg := _interact_target()
	if tg.is_empty():
		return
	var h := hero
	match tg["type"]:
		"disarm":
			var e: Enemy = tg["obj"]
			e.armed = false
			e.stun = 1.4
			e.windup = 0.0
			e.swing = 0.0
			stat["disarm"] += 1
			_give_weapon(e.wid, int(WEAPONS[e.wid]["max"]) * 3 / 4)
			_float("Обезоружен!", e.pos + Vector2(0, -90), Color("ffe08a"))
			_noise(e.pos, 3.0, true)
			if e.state != "chase":
				_set_chase(e)
		"pickpocket":
			var pt := 0.9 * _steal_k()
			h.steal = {"kind": "enemy", "obj": tg["obj"], "t": pt, "total": pt}
			h.face = (tg["obj"].pos - h.pos).angle()
		"prop":
			var p: Dictionary = tg["obj"]
			if float(p.get("time", 0.0)) <= 0.0:
				_take_prop(p)
			else:
				var st := float(p["time"]) * _steal_k()
				h.steal = {"kind": "prop", "obj": p, "t": st, "total": st}
				h.face = (p["pos"] - h.pos).angle()
		"chest":
			var p: Dictionary = tg["obj"]
			h.pick = {"obj": p, "pins": int(p["pins"]), "cur": 0, "pos": 0.0, "dir": 1.0, "speed": float(p["speed"]), "zone": randf_range(0.3, 0.7), "fails": 0, "flash": 0.0}
			h.face = (p["pos"] - h.pos).angle()
		"hatch":
			if h.coins + trophies > 0:
				_escape()
			else:
				_say("Пустым в логово? Сначала укради что-нибудь.", 2.5)
		"gate":
			if h.key and district < DISTRICTS.size() - 1:
				_next_district()
			elif h.key:
				_win()
			else:
				_say(DTEXT[DISTRICTS[district]]["gate_msg"], 3.0)


func _give_weapon(wid: String, dur: int) -> void:
	if hero.weapon != null:
		_say("%s заменило %s." % [WEAPONS[wid]["name"], WEAPONS[hero.weapon["id"]]["name"].to_lower()], 2.0)
	var d2 := maxi(int(round(float(dur) * _edge_k())), 3)
	hero.weapon = {"id": wid, "dur": d2, "max": maxi(int(round(float(WEAPONS[wid]["max"]) * _edge_k())), d2)}
	hero.holster = false
	_say("Новое оружие: %s (прочность %d)" % [WEAPONS[wid]["name"], hero.weapon["dur"]], 3.0)


func _take_prop(p: Dictionary) -> void:
	var h := hero
	match p["kind"]:
		"loot":
			p["taken"] = true
			if p["name"] in PORTABLE:
				p["cols"] = []
			h.coins += int(p["value"])
			stat["loot"] += 1
			_float("+%d" % int(p["value"]), h.pos + Vector2(0, -90), Color("f4d03f"))
		"weapon":
			p["taken"] = true
			_give_weapon(p["wid"], int(WEAPONS[p["wid"]]["max"]))
		"drop":
			p["taken"] = true
			_give_weapon(p["wid"], int(p["dur"]))
		"knives":
			p["taken"] = true
			h.knives += int(p["amount"])
			_float("+%d ножа" % int(p["amount"]), h.pos + Vector2(0, -90), Color("cfe8ff"))
		"heart":
			p["taken"] = true
			h.hp = mini(h.max_hp, h.hp + 2)
			_float("+здоровье", h.pos + Vector2(0, -90), Color("ff9a9a"))


func _update_steal(dt: float) -> void:
	var h := hero
	if h.steal == null:
		return
	var s: Dictionary = h.steal
	s["t"] -= dt
	if s["kind"] == "enemy":
		var e: Enemy = s["obj"]
		var to := h.pos - e.pos
		if e.dead or e.state == "chase" or e.alert > 0.85 or to.length() > 105.0:
			h.steal = null
			_say("Заметил!", 1.5)
			if not e.dead and e.state != "chase":
				e.alert = 1.0
				_set_chase(e)
			return
		if s["t"] <= 0.0:
			h.steal = null
			e.robbed = true
			stat["pickpocket"] += 1
			var gain := 8 + randi() % 12 + 5 * _up("fingers")
			h.coins += gain
			_float("+%d" % gain, h.pos + Vector2(0, -90), Color("f4d03f"))
			if e.armed and randf() < 0.65:
				e.armed = false
				_give_weapon(e.wid, int(WEAPONS[e.wid]["max"]) * 3 / 4)
			else:
				_say("Кошелёк у тебя.", 1.5)
	else:
		if s["t"] <= 0.0:
			h.steal = null
			_take_prop(s["obj"])
			_noise(h.pos, 1.0, true)


func _update_pick(dt: float) -> void:
	var h := hero
	if h.pick == null:
		return
	var pk: Dictionary = h.pick
	pk["pos"] += pk["dir"] * dt * pk["speed"] * 1.1
	if pk["pos"] > 1.0:
		pk["pos"] = 1.0
		pk["dir"] = -1.0
	elif pk["pos"] < 0.0:
		pk["pos"] = 0.0
		pk["dir"] = 1.0
	pk["flash"] = maxf(0.0, pk["flash"] - dt)
	if inp["interact"]:
		var width := 0.075 + 0.02 * float(_up("picks"))
		if absf(pk["pos"] - pk["zone"]) < width:
			pk["cur"] += 1
			pk["flash"] = 0.2
			pk["zone"] = randf_range(0.15, 0.85)
			if pk["cur"] >= pk["pins"]:
				var p: Dictionary = pk["obj"]
				h.pick = null
				p["taken"] = true
				p["locked"] = false
				stat["picks"] += 1
				if p["kind"] == "keychest":
					h.key = true
					var dgt: Dictionary = DTEXT[DISTRICTS[district]]
					_say(dgt["got"], 5.0)
					_float(dgt["got_float"], h.pos + Vector2(0, -90), Color("f4d03f"))
				else:
					h.coins += int(p["value"])
					_float("+%d" % int(p["value"]), h.pos + Vector2(0, -90), Color("f4d03f"))
		else:
			pk["fails"] += 1
			pk["pos"] = 0.0
			pk["dir"] = 1.0
			_noise(h.pos, 3.5, true)
			_float("Скрежет!", h.pos + Vector2(0, -90), Color("ffb08a"))
			if pk["fails"] >= 3 + _up("picks"):
				h.pick = null
				_say("Отмычка сломалась. Попробуй снова.", 2.0)


# сдача добычи: всё, что вор вынес из района, переходит в тайник логова
func _bank_loot(amount: int) -> void:
	bank += amount
	runs += 1
	_save()


# ворота последнего района: добыча, трофеи прошлых районов, цель этого района и бонус за тишину
func _win() -> void:
	var total := hero.coins
	var bonus := 0
	if not ever_chase:
		bonus = int(total * 0.3)
	var dk: String = DISTRICTS[district]
	var goal := int(GOAL_VALUE[dk])
	_bank_loot(total + bonus + trophies + goal)
	win_info = {"coins": total, "bonus": bonus, "key": trophies, "goal": goal, "district": dk, "bank": bank, "escaped": false}
	mode = "win"
	mode_t = 0.0
	_say("Ты ушёл с добычей!", 4.0)


# уход через люк: добыча и трофеи прошлых районов сданы, но без цели района и без бонусов
func _escape() -> void:
	var total := hero.coins
	_bank_loot(total + trophies)
	win_info = {"coins": total, "bonus": 0, "key": trophies, "goal": 0, "district": DISTRICTS[district], "bank": bank, "escaped": true}
	mode = "win"
	mode_t = 0.0
	_say("Ты нырнул в подземный ход.", 4.0)


# ---------- враги ----------

func _fov_half(e: Enemy) -> float:
	return 0.95 if e.type == "watch" else 0.78


# дальность зрения: дозорный с фонарём видит дальше
func _sight(e: Enemy) -> float:
	return 470.0 if e.type == "watch" else 400.0


# стража Регистана бдительнее: тревога растёт быстрее
func _vig() -> float:
	return 1.25 if DISTRICTS[district] == "registan" else 1.0


# где фонарь дозорного: в руке сбоку, на высоте пояса
func _lantern_pos(e: Enemy) -> Vector2:
	var side := Vector2.from_angle(e.face + PI / 2.0)
	return e.pos + side * 18.0 + Vector2(0, -26)


func _vision(e: Enemy) -> float:
	if hero.dead:
		return 0.0
	var to := hero.pos - e.pos
	var d := to.length()
	var light := _light_at(hero.pos)
	var vis := lerpf(0.32, 1.0, clampf(light * 1.5, 0.0, 1.0))
	if hero.sneaking and hero.moving:
		vis *= 0.8
	elif hero.sneaking:
		vis *= 0.65
	if hero.roll_t > 0.0:
		vis *= 1.2
	var rng := _sight(e) * vis
	var near := d < 80.0
	var ang := _angle_diff(e.face, to.angle())
	if near and ang > 2.5 and hero.sneaking:
		return 0.0
	if d > rng and not near:
		return 0.0
	if not near and ang > _fov_half(e):
		return 0.0
	if not _los(e.pos, hero.pos):
		return 0.0
	return clampf((1.0 - d / maxf(rng, 1.0) * 0.6) * (0.5 + vis * 0.5), 0.15, 1.0)


func _update_enemy(e: Enemy, dt: float) -> void:
	e.t += dt
	e.flash = maxf(0.0, e.flash - dt)
	e.jump = maxf(0.0, e.jump - dt)
	if e.kb.length() > 5.0:
		e.pos = _slide(e.pos, e.kb * dt, 13.0)
		e.kb *= maxf(0.0, 1.0 - dt * 10.0)
	if e.dead:
		e.dead_t += dt
		return
	e.cd = maxf(0.0, e.cd - dt)
	e.moving = false
	if e.stun > 0.0:
		e.stun -= dt
		return
	var see := _vision(e)
	# чутьё на близкого героя в погоне
	if e.state == "chase":
		_update_chase(e, dt, see)
		return
	if see > 0.0:
		e.alert = minf(1.2, e.alert + see * dt * 1.9 * _vig())
		e.last_seen = hero.pos
		if e.alert >= 1.0:
			_set_chase(e)
			return
		if e.alert >= 0.35 and e.state in ["patrol", "look"]:
			e.state = "suspicious"
			e.look_t = 0.0
	else:
		e.alert = maxf(0.0, e.alert - dt * (0.3 if e.state == "patrol" else 0.12))
	match e.state:
		"patrol":
			_patrol(e, dt)
		"look":
			e.wait -= dt
			if e.wps.size() <= 1:
				e.face = e.base_face + sin(e.t * 0.7) * 0.9
			if e.wait <= 0.0:
				e.state = "patrol"
		"suspicious":
			var want := (e.last_seen - e.pos).angle()
			e.face = lerp_angle(e.face, want, minf(1.0, dt * 5.0))
			if see <= 0.0:
				e.look_t += dt
				if e.look_t > 2.2:
					e.state = "patrol"
					e.alert = 0.0
			else:
				e.look_t = 0.0
				if e.alert > 0.6:
					_follow(e, e.last_seen, 85.0, dt)
		"investigate":
			if e.look_t > 0.0:
				e.look_t -= dt
				e.face += sin(e.t * 2.2) * dt * 1.6
				if e.look_t <= 0.0:
					e.state = "patrol"
					e.alert = 0.0
			else:
				var arrived := _follow(e, e.noise_pos, 100.0, dt)
				if arrived:
					e.look_t = 2.2
		"search":
			if e.look_t > 0.0 and e.pos.distance_to(e.last_seen) < 60.0:
				e.look_t -= dt
				e.face += dt * 1.8
				if e.look_t <= 0.0:
					e.state = "patrol"
					e.alert = 0.0
			else:
				_follow(e, e.last_seen, 105.0, dt)
				if e.pos.distance_to(e.last_seen) < 60.0 and e.look_t <= 0.0:
					e.look_t = 3.5


func _patrol(e: Enemy, dt: float) -> void:
	if e.wps.size() == 0:
		return
	if e.wps.size() == 1:
		if e.pos.distance_to(e.wps[0]) > 20.0:
			_follow(e, e.wps[0], 62.0, dt)
		else:
			e.state = "look"
			e.wait = 99.0
			e.base_face = e.base_face
		return
	var target: Vector2 = e.wps[e.wpi]
	var arrived := _follow(e, target, 62.0, dt)
	if arrived:
		e.wpi = (e.wpi + 1) % e.wps.size()
		e.state = "look"
		e.wait = 1.2 + randf() * 0.8


# движение по пути к точке; true, если пришёл
func _follow(e: Enemy, target: Vector2, speed: float, dt: float) -> bool:
	if e.pos.distance_to(target) < 22.0:
		return true
	var goal := lvl.tile_of(target)
	e.repath -= dt
	if goal != e.path_goal or e.repath <= 0.0:
		e.path = lvl.path(e.pos, target)
		e.path_i = 1
		e.path_goal = goal
		e.repath = 0.8
	var dest := target
	if e.path.size() > 1 and e.path_i < e.path.size():
		dest = lvl.center_of(e.path[e.path_i])
		if e.pos.distance_to(dest) < 14.0:
			e.path_i += 1
			if e.path_i < e.path.size():
				dest = lvl.center_of(e.path[e.path_i])
			else:
				dest = target
	var dir := (dest - e.pos)
	if dir.length() < 1.0:
		return false
	dir = dir.normalized()
	var np := _slide(e.pos, dir * speed * dt, 13.0)
	e.moving = e.pos.distance_to(np) > 0.05
	e.pos = np
	e.face = lerp_angle(e.face, dir.angle(), minf(1.0, dt * 9.0))
	return false


func _update_chase(e: Enemy, dt: float, see: float) -> void:
	var to := hero.pos - e.pos
	var d := to.length()
	if see > 0.0 or d < 110.0:
		e.last_seen = hero.pos
		e.unseen = 0.0
	else:
		e.unseen += dt
		if e.unseen > 4.0:
			e.state = "search"
			e.look_t = 0.0
			e.alert = 0.6
			e.path_goal = Vector2i(-1, -1)
			return
	if e.windup > 0.0:
		e.windup -= dt
		e.face = lerp_angle(e.face, e.atk_dir.angle(), minf(1.0, dt * 4.0))
		if e.windup <= 0.0:
			_enemy_strike(e)
		return
	if e.swing > 0.0:
		e.swing -= dt
		return
	if e.type == "archer" and e.armed:
		var los_ok := _los(e.pos, hero.pos)
		if d < 190.0 and los_ok:
			var away := (e.pos - hero.pos).normalized()
			var np := _slide(e.pos, away * 120.0 * dt, 13.0)
			e.moving = e.pos.distance_to(np) > 0.05
			e.pos = np
			e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 9.0))
		elif d > 440.0 or not los_ok:
			_follow(e, e.last_seen, 125.0, dt)
		else:
			e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 9.0))
		if los_ok and d < 480.0 and e.cd <= 0.0:
			e.windup = 0.7
			e.atk_dir = to.normalized()
			e.cd = 1.6
		return
	var reach := (108.0 if e.type == "watch" else 120.0) if e.armed else 62.0
	if d < reach and _los(e.pos, hero.pos) and e.cd <= 0.0:
		e.windup = 0.5 if e.armed else 0.32
		e.atk_dir = to.normalized()
		e.cd = 1.0
		return
	_follow(e, e.last_seen if see <= 0.0 else hero.pos, 148.0, dt)


func _enemy_strike(e: Enemy) -> void:
	e.swing = 0.3
	if e.type == "archer" and e.armed:
		projs.append({"pos": e.pos + e.atk_dir * 22.0 + Vector2(0, -20), "vel": e.atk_dir * 440.0, "dmg": 1, "own": "enemy", "kind": "arrow", "life": 1.6})
		return
	var reach := (116.0 if e.type == "watch" else 130.0) if e.armed else 70.0
	var to := hero.pos - e.pos
	if to.length() < reach + 12.0 and _angle_diff(e.atk_dir.angle(), to.angle()) < (0.6 if e.armed else 0.9):
		_hurt_hero(1, e.pos)


func _update_projs(dt: float) -> void:
	for p in projs:
		p["pos"] += p["vel"] * dt
		p["life"] -= dt
		var t := lvl.tile_of(p["pos"])
		if not lvl.is_floor(t.x, t.y):
			p["life"] = 0.0
			if p["kind"] == "knife":
				_noise(p["pos"], 2.0)
			continue
		if p["own"] == "hero":
			for e: Enemy in enemies:
				if e.dead:
					continue
				if (e.pos + Vector2(0, -22)).distance_to(p["pos"]) < 20.0:
					p["life"] = 0.0
					var unaware: bool = e.state != "chase" and e.alert < 0.95
					if p["kind"] == "knife" and unaware:
						_float("Тихо!", e.pos + Vector2(0, -90), Color("7ee0ff"))
						_kill_enemy(e, true)
						stat["backstab"] += 1
					else:
						_hurt_enemy(e, int(p["dmg"]), p["vel"].normalized(), 0.0)
					break
		else:
			if (hero.pos + Vector2(0, -22)).distance_to(p["pos"]) < 18.0 and hero.roll_t <= 0.0:
				p["life"] = 0.0
				_hurt_hero(int(p["dmg"]), p["pos"] - p["vel"])
	projs = projs.filter(func(p): return p["life"] > 0.0)


# ---------- свет ----------

func _update_lights() -> void:
	var arr := PackedVector4Array()
	if mode == "lair":
		_lair_lights()
		return
	# факелы, фонари и фонари дозорных; если их больше, чем влезает в шейдер, берём ближние к центру экрана
	var cands := []
	var i := 0
	for tp in lvl.torches:
		var sp: Vector2 = tp - cam
		if sp.x > -450.0 and sp.x < 1730.0 and sp.y > -450.0 and sp.y < 1170.0:
			var fl := 0.9 + 0.1 * sin(time * 9.0 + float(i) * 2.1) + 0.05 * sin(time * 23.0 + float(i))
			cands.append(Vector4(sp.x, sp.y + 12.0, 330.0, 1.0 * fl))
		i += 1
	for lp: Vector4 in lamps:
		var lsp := Vector2(lp.x, lp.y) - cam
		if lsp.x > -350.0 and lsp.x < 1630.0 and lsp.y > -350.0 and lsp.y < 1070.0:
			var fl2 := 0.92 + 0.08 * sin(time * 7.0 + lp.x * 0.01)
			cands.append(Vector4(lsp.x, lsp.y, lp.z, lp.w * fl2))
	for e: Enemy in enemies:
		if e.type == "watch" and not e.dead:
			var lsp2 := _lantern_pos(e) - cam
			if lsp2.x > -300.0 and lsp2.x < 1580.0 and lsp2.y > -300.0 and lsp2.y < 1020.0:
				cands.append(Vector4(lsp2.x, lsp2.y, 230.0, 0.8 * (0.94 + 0.06 * sin(time * 11.0 + e.pos.x))))
	if cands.size() > 21:
		cands.sort_custom(func(a, b): return Vector2(a.x, a.y).distance_squared_to(Vector2(640, 360)) < Vector2(b.x, b.y).distance_squared_to(Vector2(640, 360)))
		cands.resize(21)
	for cv in cands:
		arr.append(cv)
	var hp := hero.pos - cam + Vector2(0, -30)
	arr.append(Vector4(hp.x, hp.y, 150.0, 0.42))
	for p in projs:
		if arr.size() >= 24:
			break
		var pp: Vector2 = p["pos"] - cam
		arr.append(Vector4(pp.x, pp.y, 70.0, 0.35))
	var n := arr.size()
	while arr.size() < 24:
		arr.append(Vector4(0, 0, 1, 0))
	light_mat.set_shader_parameter("lights", arr)
	light_mat.set_shader_parameter("light_count", n)


# ---------- рисование мира ----------

func _dir_flip(angle: float) -> Array:
	var v := Vector2.from_angle(angle)
	if absf(v.x) > absf(v.y):
		return ["right", v.x < 0.0]
	return ["down" if v.y > 0.0 else "up", false]


func _spr_rig(style: String, face: float, anim: String, frame: int, pos: Vector2, mod: Color = Color.WHITE) -> void:
	var df := _dir_flip(face)
	Pix.spr(world, "rig:%s:%s:%s" % [style, df[0], anim], pos, 3, frame, df[1], mod)


func _in_view(p: Vector2, margin: float = 120.0) -> bool:
	var sp := p - cam
	return sp.x > -margin and sp.x < 1280.0 + margin and sp.y > -margin - 120.0 and sp.y < 720.0 + margin + 120.0


func _draw_world() -> void:
	var c := world
	if mode == "lair":
		_draw_lair()
		return
	c.draw_texture_rect(lvl.texture, Rect2(Vector2.ZERO, Vector2(Lvl.W, Lvl.H) * TS), false)
	# пламя факелов
	for tp: Vector2 in lvl.torches:
		if _in_view(tp, 60.0):
			Pix.spr(c, "flame", tp, 3, int(time * 6.0 + tp.x) % 2)
			for k in 2:
				var ph := fmod(time * 0.9 + float(k) * 0.5 + tp.x * 0.01, 1.0)
				c.draw_rect(Rect2(tp.x + sin(ph * 6.0 + float(k)) * 8.0, tp.y - 20.0 - ph * 50.0, 3, 3), Color(1, 0.6, 0.2, 1.0 - ph))
	# метка ворот
	if hero.key:
		var g: Vector2 = lvl.gate_pos
		var a := 0.5 + 0.5 * sin(time * 4.0)
		c.draw_rect(Rect2(g.x - 48, g.y - 40, 96, 6), Color(1, 0.9, 0.3, 0.25 + a * 0.25))
	# конусы зрения
	for e: Enemy in enemies:
		if not e.dead and e.stun <= 0.0 and _in_view(e.pos, 500.0):
			_draw_cone(e)
	# список рисуемых: [y, kind, obj]
	var ents := []
	for p in props:
		if p["taken"] and (p["kind"] in ["drop", "knives", "heart"] or p["name"] in PORTABLE):
			continue
		if _in_view(p["pos"], 160.0):
			ents.append([p["pos"].y, "prop", p])
	for e: Enemy in enemies:
		if _in_view(e.pos, 160.0):
			ents.append([e.pos.y - (40.0 if e.dead else 0.0), "enemy", e])
	ents.append([hero.pos.y, "hero", hero])
	ents.sort_custom(func(a, b): return a[0] < b[0])
	for it in ents:
		match it[1]:
			"prop":
				_draw_prop(it[2])
			"enemy":
				_draw_enemy(it[2])
			"hero":
				_draw_hero()
	# снаряды
	for p in projs:
		_draw_proj(p)
	# подсказка у цели
	if mode == "play" and not hero.dead and hero.steal == null and hero.pick == null:
		var tg := _interact_target()
		if not tg.is_empty():
			var at: Vector2 = hero.pos + Vector2(0, -110)
			var txt := "E  " + String(tg["label"])
			var w := ThemeDB.fallback_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			c.draw_rect(Rect2(at.x - w / 2.0 - 8, at.y - 18, w + 16, 26), Color(0, 0, 0, 0.7))
			c.draw_string(ThemeDB.fallback_font, Vector2(at.x - w / 2.0, at.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffe9a0"))
	# взлом замка
	if hero.pick != null:
		_draw_pick()
	if hero.steal != null:
		var s: Dictionary = hero.steal
		var frac: float = 1.0 - float(s["t"]) / float(s["total"])
		var bp: Vector2 = hero.pos + Vector2(-30, -112)
		c.draw_rect(Rect2(bp.x - 2, bp.y - 2, 64, 12), Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(bp.x, bp.y, 60.0 * frac, 8), Color("f4d03f"))
	# всплывающие числа
	for f in floaters:
		var col: Color = f["col"]
		col.a = clampf(f["t"] * 2.0, 0.0, 1.0)
		c.draw_string(ThemeDB.fallback_font, f["pos"] + Vector2(-30, 0), f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
	# метки тревоги
	for e: Enemy in enemies:
		if not e.dead and _in_view(e.pos):
			_draw_mark(e)


func _draw_cone(e: Enemy) -> void:
	var half := _fov_half(e)
	var rng := _sight(e)
	var pts := PackedVector2Array([e.pos + Vector2(0, -6)])
	var n := 16
	for i in range(n + 1):
		var a := e.face - half + (2.0 * half) * float(i) / float(n)
		var dir := Vector2.from_angle(a)
		var r := 0.0
		while r < rng:
			var q: Vector2 = e.pos + dir * (r + 14.0)
			var t := lvl.tile_of(q)
			if not lvl.is_floor(t.x, t.y):
				break
			r += 14.0
		pts.append(e.pos + Vector2(0, -6) + dir * r)
	var col := Color(1.0, 0.92, 0.45, 0.13)
	if e.state == "chase":
		col = Color(1.0, 0.25, 0.2, 0.2)
	elif e.alert > 0.3 or e.state in ["suspicious", "investigate", "search"]:
		col = Color(1.0, 0.6, 0.2, 0.18)
	world.draw_colored_polygon(pts, col)


func _draw_mark(e: Enemy) -> void:
	var p := e.pos + Vector2(0, -92 - (sin(e.t * 8.0) * 3.0 if e.state == "chase" else 0.0))
	if e.state == "chase":
		world.draw_rect(Rect2(p.x - 5, p.y - 14, 12, 28), Color("14101c"))
		world.draw_rect(Rect2(p.x - 3, p.y - 12, 8, 17), Color("ff4a3a"))
		world.draw_rect(Rect2(p.x - 3, p.y + 8, 8, 8), Color("ff4a3a"))
	elif e.alert > 0.3 or e.state in ["suspicious", "investigate", "search"]:
		var fill := clampf(e.alert, 0.0, 1.0)
		world.draw_string(ThemeDB.fallback_font, p + Vector2(-8, 10), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0, 0, 0, 0.8))
		world.draw_string(ThemeDB.fallback_font, p + Vector2(-9, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.8 - 0.3 * fill, 0.2, 1.0))


func _draw_prop(p: Dictionary) -> void:
	var c := world
	var pos: Vector2 = p["pos"]
	var nm: String = p["name"]
	if nm == "weapon_drop":
		var wid: String = p["wid"]
		c.draw_circle(pos + Vector2(0, -6), 18.0, Color(1, 0.9, 0.5, 0.1 + 0.08 * sin(time * 5.0)))
		Pix.weapon(c, WEAPONS[wid]["spr"], pos + Vector2(-20, -8), 0.2, 3)
		return
	var tall := nm in ["pillar", "fountain", "stall", "lampstand"]
	var slim := nm in ["pillar", "lampstand"]
	if tall:
		Pix.cast_shadow(c, pos, 120.0 if not slim else 30.0, 70.0 if not slim else 90.0, 0.4 if nm != "lampstand" else 0.25)
		Pix.shadow(c, pos + Vector2(0, -3), 70.0 if not slim else 14.0, 0.45)
	elif nm not in ["cushion", "hatch"]:
		Pix.shadow(c, pos + Vector2(0, -3), 24.0, 0.4)
	var mod := Color.WHITE
	if p["kind"] in ["chest", "keychest"] and p["taken"]:
		mod = Color(0.6, 0.6, 0.6)
	if nm in ["stall", "scrolls"] and p["taken"]:
		mod = Color(0.7, 0.7, 0.75)
	if nm == "lampstand":
		# тёплое пятно света на мостовой
		c.draw_set_transform(pos + Vector2(0, -6), 0.0, Vector2(1.0, 0.55))
		for k in 3:
			c.draw_circle(Vector2.ZERO, 120.0 - k * 36.0, Color(1.0, 0.72, 0.3, 0.045))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if nm == "astrolabe":
		mod = Color.WHITE
		if not p["taken"]:
			c.draw_circle(pos + Vector2(0, -52), 30.0, Color(1, 0.85, 0.35, 0.07 + 0.05 * sin(time * 3.0)))
	Pix.spr(c, nm, pos, 3, 1 if (nm == "astrolabe" and p["taken"]) else 0, false, mod)
	if nm == "hatch" and hero.coins + trophies > 0:
		var kk := 0.5 + 0.5 * sin(time * 3.0)
		c.draw_rect(Rect2(pos.x - 27, pos.y - 36, 54, 36), Color(1, 0.85, 0.4, 0.06 + 0.08 * kk), false, 3.0)
	# блеск на добыче
	if not p["taken"] and p["kind"] in ["loot", "weapon", "chest", "keychest", "knives", "heart"]:
		var k := 0.5 + 0.5 * sin(time * 4.0 + pos.x * 0.01)
		var col := Color(1, 0.9, 0.4, 0.5 * k)
		if p["kind"] == "weapon":
			col = Color(0.6, 0.85, 1.0, 0.5 * k)
		if p["kind"] == "keychest":
			col = Color(1, 0.85, 0.2, 0.9 * k)
		var up := Vector2(0, {"stall": -52, "astrolabe": -78, "scrolls": -60, "candle": -58}.get(nm, -40))
		var sp := pos + up + Vector2(sin(time * 2.0) * 10.0, 0)
		c.draw_rect(Rect2(sp.x - 3, sp.y - 3, 6, 6), col)
		c.draw_rect(Rect2(sp.x - 9, sp.y - 1, 18, 2), Color(col, col.a * 0.6))
		c.draw_rect(Rect2(sp.x - 1, sp.y - 9, 2, 18), Color(col, col.a * 0.6))


func _draw_hero() -> void:
	var h := hero
	var c := world
	var style := "hero"
	var anim := "idle"
	var frame := 0
	var face := h.face
	if h.dead:
		anim = "die"
		frame = 0 if h.dead_t < 0.15 else (1 if h.dead_t < 0.45 else 2)
	elif h.roll_t > 0.0:
		anim = "sneak"
		frame = 0
	elif h.atk_t > 0.0:
		anim = "stab"
		frame = clampi(int((1.0 - h.atk_t / h.atk_dur) * 4.0), 0, 3)
	elif h.steal != null:
		anim = "steal"
		var s: Dictionary = h.steal
		frame = clampi(int((1.0 - float(s["t"]) / float(s["total"])) * 4.0), 0, 3)
	elif h.pick != null:
		anim = "pick"
		frame = int(h.t * 6.0) % 4
	elif h.moving:
		anim = "sneak" if h.sneaking else "walk"
		frame = int(h.t * (6.0 if h.sneaking else 10.0)) % 4
	else:
		anim = "sneak" if h.sneaking else "idle"
		frame = 0 if h.sneaking else int(h.t * 2.0) % 2
	var mod := Color.WHITE
	if h.flash > 0.0:
		mod = Color(1.6, 0.6, 0.6)
	elif h.inv_t > 0.0 and h.roll_t <= 0.0 and int(h.t * 20.0) % 2 == 0:
		mod = Color(1, 1, 1, 0.45)
	Pix.shadow(c, h.pos + Vector2(0, -3), 22.0, 0.5)
	if h.roll_t > 0.0:
		var prog := 1.0 - h.roll_t / 0.3
		var sgn := 1.0 if cos(h.face) >= 0.0 else -1.0
		var pivot := h.pos + Vector2(0, -34)
		c.draw_set_transform(pivot, prog * TAU * sgn, Vector2.ONE)
		_spr_rig(style, face, anim, frame, Vector2(0, 34), mod)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_spr_rig(style, face, anim, frame, h.pos, mod)
	if not h.dead and h.roll_t <= 0.0:
		_draw_hero_weapon()


func _draw_hero_weapon() -> void:
	var h := hero
	if h.atk_t <= 0.0:
		return
	var w := _weapon_def()
	var prog := 1.0 - h.atk_t / h.atk_dur
	var hand := h.pos + Vector2(0, -34)
	var dir := Vector2.from_angle(h.face)
	if w["kind"] == "bow":
		Pix.weapon(world, "bow", hand + dir * 18.0, h.face, 3)
		return
	var rng: float = float(w["range"])
	if _stolen_active() and h.weapon["id"] == "spear":
		var ext := sin(prog * PI) * 70.0
		Pix.weapon(world, "spear", hand + dir * (30.0 + ext) - dir * 30.0, h.face, 3)
		return
	var arc: float = float(w["arc"])
	var a0 := h.face - arc * 0.5 + arc * prog
	var spr := String(w["spr"])
	Pix.weapon(world, spr, hand + Vector2.from_angle(a0) * 14.0, a0, 3)
	var shown := clampf(prog * 1.3, 0.0, 1.0)
	world.draw_arc(hand, rng * 0.85, h.face - arc * 0.5, h.face - arc * 0.5 + arc * shown, 12, Color(1, 1, 1, 0.55), 5.0)
	world.draw_arc(hand, rng * 0.95, h.face - arc * 0.5, h.face - arc * 0.5 + arc * shown, 12, Color(0.8, 0.9, 1.0, 0.25), 8.0)


func _draw_enemy(e: Enemy) -> void:
	var c := world
	var style := e.type
	var anim := "idle"
	var frame := 0
	if e.dead:
		anim = "die"
		frame = 0 if e.dead_t < 0.15 else (1 if e.dead_t < 0.4 else 2)
	elif e.jump > 0.0:
		anim = "alert"
		frame = clampi(int((1.0 - e.jump / 0.45) * 3.0), 0, 2)
	elif e.windup > 0.0:
		anim = "stab"
		frame = 0
	elif e.swing > 0.0:
		anim = "stab"
		frame = clampi(1 + int((1.0 - e.swing / 0.3) * 3.0), 1, 3)
	elif e.stun > 0.0:
		anim = "idle"
		frame = int(e.t * 3.0) % 2
	elif e.moving:
		anim = "walk" if e.state != "chase" else "run"
		frame = int(e.t * (8.0 if e.state != "chase" else 12.0)) % 4
	else:
		frame = int(e.t * 2.0) % 2
	var mod := Color.WHITE
	if e.flash > 0.0:
		mod = Color(1.7, 1.7, 1.7)
	elif e.stun > 0.0:
		mod = Color(0.85, 0.85, 1.2)
	if not e.dead:
		Pix.shadow(c, e.pos + Vector2(0, -3), 22.0, 0.5)
	var lantern_back := e.type == "watch" and sin(e.face) < -0.3
	if e.type == "watch" and lantern_back and not e.dead:
		Pix.spr(c, "lantern", _lantern_pos(e) + Vector2(0, 14), 3, 0)
	_spr_rig(style, e.face, anim, frame, e.pos + Vector2(0, 0 if not e.dead else 8), mod)
	if e.type == "watch":
		if e.dead:
			Pix.spr(c, "lantern", e.pos + Vector2(30, 4), 3, 1)
		elif not lantern_back:
			Pix.spr(c, "lantern", _lantern_pos(e) + Vector2(0, 14), 3, 0)
	if e.dead or not e.armed:
		return
	var hand := e.pos + Vector2(0, -34)
	var dir := Vector2.from_angle(e.face)
	if e.windup > 0.0:
		var ad := e.atk_dir
		var tele := e.windup
		var maxw := 0.7 if e.type == "archer" else 0.5
		var a := clampf(1.0 - tele / maxw, 0.0, 1.0)
		var ln: float = {"guard": 140.0, "watch": 122.0, "archer": 460.0}[e.type]
		c.draw_line(e.pos, e.pos + ad * ln, Color(1, 0.2, 0.2, 0.15 + a * 0.5), 3.0 + a * 4.0)
		dir = ad
	if e.type == "guard":
		var ext := 0.0
		if e.swing > 0.0:
			ext = sin((1.0 - e.swing / 0.3) * PI) * 60.0
		elif e.windup > 0.0:
			ext = -14.0
		Pix.weapon(c, "spear", hand + dir * (28.0 + ext) - dir * 28.0, dir.angle(), 3)
	elif e.type == "watch":
		# сабля: в замахе отведена назад, в ударе проходит дугой
		var sa := dir.angle() + 0.9
		if e.windup > 0.0:
			sa = dir.angle() - 1.3
		elif e.swing > 0.0:
			sa = dir.angle() - 1.3 + 2.4 * (1.0 - e.swing / 0.3)
		Pix.weapon(c, "sword", hand + Vector2.from_angle(sa) * 6.0, sa, 3)
	else:
		Pix.weapon(c, "bow", hand + dir * 16.0, dir.angle(), 3)


func _draw_proj(p: Dictionary) -> void:
	var pos: Vector2 = p["pos"]
	var dir: Vector2 = p["vel"].normalized()
	if p["kind"] == "knife":
		world.draw_line(pos - dir * 8.0, pos + dir * 8.0, Color("e6eef6"), 3.0)
		world.draw_rect(Rect2(pos.x - 2, pos.y - 2, 4, 4), Color("ffffff"))
	else:
		var col := Color("d8c8a0") if p["own"] == "hero" else Color("ffb08a")
		world.draw_line(pos - dir * 18.0, pos + dir * 6.0, col, 3.0)
		world.draw_rect(Rect2(pos.x - 3, pos.y - 3, 6, 6), Color("f2f6fa"))


func _draw_pick() -> void:
	var pk: Dictionary = hero.pick
	var bp: Vector2 = hero.pos + Vector2(-90, -135)
	world.draw_rect(Rect2(bp.x - 6, bp.y - 6, 192, 46), Color(0, 0, 0, 0.78))
	world.draw_rect(Rect2(bp.x, bp.y + 14, 180, 14), Color("2a2438"))
	var zone: float = pk["zone"]
	world.draw_rect(Rect2(bp.x + 180.0 * (zone - 0.075), bp.y + 14, 180.0 * 0.15, 14), Color("49b36a"))
	var mx: float = bp.x + 180.0 * float(pk["pos"])
	world.draw_rect(Rect2(mx - 2, bp.y + 9, 5, 24), Color("ffe08a") if pk["flash"] <= 0.0 else Color("ffffff"))
	for i in int(pk["pins"]):
		var col := Color("f4d03f") if i < int(pk["cur"]) else Color("5a5470")
		world.draw_rect(Rect2(bp.x + i * 22, bp.y - 2, 16, 8), col)
	world.draw_string(ThemeDB.fallback_font, Vector2(bp.x, bp.y + 38), "E — когда метка в зелёном", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))


# ---------- интерфейс ----------

func draw_hud(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	if mode == "lair":
		_draw_lair_hud(c)
		return
	for k in hero.max_hp:
		Pix.spr_center(c, "heart" if k < hero.hp else "heart0", Vector2(52 + k * 38, 40), 3)
	c.draw_rect(Rect2(30, 66, 190, 40), Color(0, 0, 0, 0.6))
	Pix.spr_center(c, "coin", Vector2(52, 86), 3)
	c.draw_string(f, Vector2(72, 94), "%d" % hero.coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4d03f"))
	c.draw_string(f, Vector2(130, 94), "банк %d" % bank, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.55))
	var dtx: Dictionary = DTEXT[DISTRICTS[district]]
	if hero.key:
		var kw := f.get_string_size(dtx["hud"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		c.draw_rect(Rect2(30, 112, maxf(190.0, kw + 28.0), 34), Color(0, 0, 0, 0.6))
		c.draw_string(f, Vector2(44, 136), dtx["hud"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe08a"))
	# район и трофеи забега
	var dname: String = "%s  %d/%d" % [dtx["name"], district + 1, DISTRICTS.size()]
	c.draw_string(f, Vector2(0, 40), dname, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 18, Color("e8d2a0"))
	if trophies > 0:
		c.draw_string(f, Vector2(0, 64), "Ключ Базара: +%d при сдаче" % trophies, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 14, Color(1, 0.9, 0.5, 0.7))
	# заставка района
	if title_t > 0.0 and mode == "play":
		var ta := clampf(title_t, 0.0, 1.0) * clampf((3.2 - title_t) * 3.0, 0.0, 1.0)
		c.draw_rect(Rect2(0, 220, 1280, 120), Color(0, 0, 0, 0.55 * ta))
		c.draw_rect(Rect2(0, 220, 1280, 3), Color(0.9, 0.7, 0.13, 0.8 * ta))
		c.draw_rect(Rect2(0, 337, 1280, 3), Color(0.11, 0.69, 0.77, 0.8 * ta))
		c.draw_string(f, Vector2(0, 286), String(dtx["name"]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 52, Color(0.95, 0.76, 0.19, ta))
		c.draw_string(f, Vector2(0, 322), dtx["sub"], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 22, Color(1, 1, 1, 0.85 * ta))
	# оружие
	var wd := _weapon_def()
	c.draw_rect(Rect2(1000, 640, 250, 64), Color(0, 0, 0, 0.65))
	Pix.weapon(c, String(wd["spr"]), Vector2(1020, 664), -0.3, 4)
	c.draw_string(f, Vector2(1090, 662), String(wd["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.9))
	if _stolen_active():
		var mxd: int = int(hero.weapon.get("max", wd["max"]))
		var dd: int = int(hero.weapon["dur"])
		c.draw_rect(Rect2(1090, 672, 110, 8), Color("2a2438"))
		c.draw_rect(Rect2(1090, 672, 110.0 * float(dd) / float(mxd), 8), Color("e8a23a") if dd > 3 else Color("e0453a"))
	else:
		c.draw_string(f, Vector2(1090, 684), "бесконечный" if hero.weapon == null else "Q — достать %s" % String(WEAPONS[hero.weapon["id"]]["name"]).to_lower(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.5))
	c.draw_string(f, Vector2(1210, 664), "ножей %d" % hero.knives, HORIZONTAL_ALIGNMENT_RIGHT, -1, 13, Color("cfe8ff"))
	# заметность: свет и шум
	var light := _light_at(hero.pos)
	c.draw_rect(Rect2(30, 660, 210, 44), Color(0, 0, 0, 0.6))
	c.draw_string(f, Vector2(40, 678), "Свет", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
	c.draw_rect(Rect2(90, 668, 140, 8), Color("2a2438"))
	c.draw_rect(Rect2(90, 668, 140.0 * light, 8), Color("f4d03f"))
	c.draw_string(f, Vector2(40, 697), "Шум", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
	c.draw_rect(Rect2(90, 688, 140, 8), Color("2a2438"))
	c.draw_rect(Rect2(90, 688, 140.0 * clampf(noise_vis, 0.0, 1.0), 8), Color("e8704a"))
	# тревога
	var chasing := 0
	for e: Enemy in enemies:
		if not e.dead and e.state == "chase":
			chasing += 1
	if chasing > 0:
		c.draw_string(f, Vector2(0, 40), "ПОГОНЯ", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 26, Color("ff5a4a"))
	# сообщения
	var y := 560.0
	for m in msgs:
		var a := clampf(m["t"], 0.0, 1.0)
		c.draw_string(f, Vector2(0, y), m["text"], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color(1, 1, 1, a))
		y += 26.0
	if hint_t > 0.0 and mode == "play":
		var a2 := clampf(hint_t, 0.0, 1.0)
		var lines := ["WASD идти   Shift красться (тише и незаметнее)   Пробел перекат", "ЛКМ удар   ПКМ нож   E украсть, взломать, взять   R заново", "Удар в спину по ничего не подозревающему стражнику убивает тихо."]
		var yy := 150.0
		for l in lines:
			c.draw_string(f, Vector2(0, yy), l, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 18, Color(1, 1, 1, 0.8 * a2))
			yy += 24.0
	if mode == "dead":
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.3, 0, 0, clampf(mode_t * 0.5, 0.0, 0.55)))
		if mode_t > 1.0:
			c.draw_string(f, Vector2(0, 330), "Тебя поймали", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 44, Color("ff8a7a"))
			c.draw_string(f, Vector2(0, 372), "Несданная добыча потеряна. В тайнике осталось %d." % bank, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 22, Color(1, 1, 1, 0.9))
			c.draw_string(f, Vector2(0, 410), "E — вернуться в логово", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color(1, 1, 1, 0.7))
	if mode == "win":
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, clampf(mode_t * 0.6, 0.0, 0.75)))
		if mode_t > 0.8:
			var wdt: Dictionary = DTEXT[win_info.get("district", "bazaar")]
			if win_info.get("escaped", false):
				c.draw_string(f, Vector2(0, 250), "Ты ушёл подземным ходом", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 42, Color("f4d03f"))
				c.draw_string(f, Vector2(0, 310), "Сдано в тайник: %d   %s" % [int(win_info["coins"]) + int(win_info["key"]), wdt["left"]], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 24, Color(1, 1, 1, 0.95))
			else:
				var wt := "Ты ушёл с астролябией Улугбека!" if win_info.get("district", "") == "registan" else "Ты ушёл с добычей!"
				c.draw_string(f, Vector2(0, 250), wt, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 42, Color("f4d03f"))
				var parts := "Добыча: %d" % win_info["coins"]
				if int(win_info["key"]) > 0:
					parts += "   Ключ: +%d" % win_info["key"]
				parts += "   %s: +%d" % [wdt["goal"], win_info.get("goal", 0)]
				c.draw_string(f, Vector2(0, 310), parts, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 24, Color(1, 1, 1, 0.95))
			if win_info["bonus"] > 0:
				c.draw_string(f, Vector2(0, 345), "Бонус за тихое прохождение: +%d" % win_info["bonus"], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 24, Color("7ee0ff"))
			c.draw_string(f, Vector2(0, 392), "В логове теперь %d монет" % win_info["bank"], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 22, Color(1, 1, 1, 0.9))
			c.draw_string(f, Vector2(0, 430), "E — в логово", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color(1, 1, 1, 0.7))


# снимки в интересные моменты (для проверки внешнего вида)
func _event_shots() -> void:
	var ev := ""
	if hero.pick != null:
		ev = "pick"
	elif hero.steal != null:
		ev = "steal"
	elif hero.atk_t > 0.0 and hero.atk_hit == false:
		ev = "attack"
	elif mode == "win" and mode_t > 1.2:
		ev = "win"
	else:
		for e: Enemy in enemies:
			if not e.dead and e.state == "chase":
				ev = "chase"
			elif not e.dead and e.state == "suspicious" and not shot_seen.has("suspicious"):
				ev = "suspicious"
	if ev != "" and not shot_seen.has(ev):
		shot_seen[ev] = true
		get_viewport().get_texture().get_image().save_png("%s/ev_%s.png" % [shotdir, ev])
		print("EVSHOT ", ev)


# ---------- логово вора между забегами ----------

func _bake_lair() -> void:
	var im := Pix.bake_room("lair", 12, 6, 4, 0.34)
	lair_tex = Pix.texture(im)
	lair_torches = []
	for t: Vector2 in Pix.last_torches:
		lair_torches.append(LAIR_O + Vector2(t.x + 1.0, 15.0) * 3.0)


func _enter_lair() -> void:
	var came := mode
	mode = "lair"
	mode_t = 0.0
	lair_sel = 0
	msgs = []
	floaters = []
	shake = 0.0
	if came == "win":
		_lair_say("Добыча в тайнике. Мастера ждут твоих монет.")
	elif came == "dead":
		_lair_say("Еле унёс ноги. Отлежись и снова на дело.")
	else:
		_lair_say("Здесь стража тебя не найдёт. Загляни к мастерам или иди на дело.")


func _lair_say(text: String) -> void:
	lair_msg = text
	lair_msg_t = 4.0


func _lair_rows() -> Array:
	var rows := []
	for i in UPGRADES.size() + 1:
		rows.append(Rect2(744, 132 + i * 62, 504, 58))
	return rows


func _update_lair(dt: float, key_enter: bool) -> void:
	hero.t += dt
	lair_msg_t -= dt
	var n := UPGRADES.size() + 1
	if _jp(KEY_W) or _jp(KEY_UP):
		lair_sel = (lair_sel - 1 + n) % n
	if _jp(KEY_S) or _jp(KEY_DOWN):
		lair_sel = (lair_sel + 1) % n
	var mp := get_viewport().get_mouse_position()
	var lmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var click := lmb and not lmb_prev
	lmb_prev = lmb
	var on_row := false
	var rows := _lair_rows()
	if mp.distance_to(bot.get("mouse", mp)) > 0.5 or click:
		for i in rows.size():
			if rows[i].has_point(mp):
				lair_sel = i
				on_row = true
	bot["mouse"] = mp
	if inp["interact"] or key_enter or (click and on_row):
		_lair_activate()
	elif inp["roll"]:
		_new_run()


func _lair_activate() -> void:
	if lair_sel >= UPGRADES.size():
		_new_run()
	else:
		_buy(UPGRADES[lair_sel]["id"])


func _lair_lights() -> void:
	var arr := PackedVector4Array()
	var i := 0
	for tp: Vector2 in lair_torches:
		var fl := 0.9 + 0.1 * sin(time * 9.0 + float(i) * 2.1) + 0.05 * sin(time * 23.0 + float(i))
		arr.append(Vector4(tp.x, tp.y + 12.0, 330.0, 1.0 * fl))
		i += 1
	var fl2 := 0.92 + 0.08 * sin(time * 7.0)
	arr.append(Vector4(540.0, 300.0, 230.0, 0.75 * fl2))
	arr.append(Vector4(236.0, 360.0, 150.0 + 10.0 * _coin_tier(), 0.35 + 0.08 * _coin_tier()))
	arr.append(Vector4(372.0, 430.0, 150.0, 0.42))
	var n := arr.size()
	while arr.size() < 24:
		arr.append(Vector4(0, 0, 1, 0))
	light_mat.set_shader_parameter("lights", arr)
	light_mat.set_shader_parameter("light_count", n)


func _coin_tier() -> int:
	if bank <= 0:
		return -1
	if bank < 80:
		return 0
	if bank < 200:
		return 1
	if bank < 450:
		return 2
	return 3


func _draw_lair() -> void:
	var c := world
	var sz := Vector2(lair_tex.get_width(), lair_tex.get_height()) * 3.0
	c.draw_texture_rect(lair_tex, Rect2(LAIR_O, sz), false)
	for tp: Vector2 in lair_torches:
		Pix.spr(c, "flame", tp, 3, int(time * 6.0 + tp.x) % 2)
		for k in 2:
			var ph := fmod(time * 0.9 + float(k) * 0.5 + tp.x * 0.01, 1.0)
			c.draw_rect(Rect2(tp.x + sin(ph * 6.0 + float(k)) * 8.0, tp.y - 20.0 - ph * 50.0, 3, 3), Color(1, 0.6, 0.2, 1.0 - ph))
	# оружие на стене: то, что вор уже уносил с базара
	Pix.weapon(c, "bow", Vector2(138, 212), 0.0, 3)
	Pix.weapon(c, "sword", Vector2(586, 236), -PI / 2.0 + 0.55, 3)
	Pix.weapon(c, "mace", Vector2(648, 236), -PI / 2.0 - 0.55, 3)
	# дальний ряд
	for pr in [["barrel", Vector2(112, 300)], ["barrel", Vector2(146, 294)], ["sack", Vector2(122, 330)]]:
		Pix.shadow(c, pr[1] + Vector2(0, -3), 22.0, 0.4)
		Pix.spr(c, pr[0], pr[1], 3)
	# стол с чаем и подушками
	Pix.shadow(c, Vector2(540, 347), 40.0, 0.45)
	Pix.spr(c, "table", Vector2(540, 350), 3)
	Pix.spr(c, "cushion", Vector2(486, 404), 3)
	Pix.spr(c, "cushion", Vector2(596, 404), 3)
	# тайник: сундук и горка монет
	Pix.shadow(c, Vector2(200, 377), 28.0, 0.45)
	Pix.spr(c, "chest", Vector2(200, 380), 3)
	var tier := _coin_tier()
	if tier >= 0:
		Pix.shadow(c, Vector2(262, 391), 20.0 + tier * 6.0, 0.35)
		Pix.spr(c, "coinpile", Vector2(262, 394), 3, tier)
		for k in mini(tier + 1, 3):
			Pix.spr(c, "coin", Vector2(230 + k * 52, 412 - (k % 2) * 6), 3)
		var kk := 0.5 + 0.5 * sin(time * 4.0)
		var sp := Vector2(256 + sin(time * 1.7) * 10.0, 352 - tier * 8)
		c.draw_rect(Rect2(sp.x - 3, sp.y - 3, 6, 6), Color(1, 0.9, 0.4, 0.6 * kk))
		c.draw_rect(Rect2(sp.x - 9, sp.y - 1, 18, 2), Color(1, 0.9, 0.4, 0.35 * kk))
		c.draw_rect(Rect2(sp.x - 1, sp.y - 9, 2, 18), Color(1, 0.9, 0.4, 0.35 * kk))
	# ближний ряд
	for pr in [["crate", Vector2(110, 528)], ["urn", Vector2(632, 526)], ["sack", Vector2(600, 528)]]:
		Pix.shadow(c, pr[1] + Vector2(0, -3), 22.0, 0.4)
		Pix.spr(c, pr[0], pr[1], 3)
	# вор
	Pix.shadow(c, Vector2(372, 467), 22.0, 0.5)
	Pix.spr(c, "rig:hero:down:idle", Vector2(372, 470), 3, int(hero.t * 2.0) % 2)


func _draw_lair_hud(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var gold := Color("f4d03f")
	c.draw_string(f, Vector2(40, 72), "Логово вора", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, gold)
	c.draw_string(f, Vector2(42, 108), "Подвал под старой чайханой у базара Сиаб", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.7))
	# тайник
	c.draw_rect(Rect2(36, 600, 672, 54), Color(0, 0, 0, 0.55))
	Pix.spr_center(c, "coin", Vector2(62, 627), 4)
	c.draw_string(f, Vector2(88, 637), "В тайнике: %d монет" % bank, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, gold)
	c.draw_string(f, Vector2(36, 635), "Забегов: %d" % runs, HORIZONTAL_ALIGNMENT_RIGHT, 656.0, 16, Color(1, 1, 1, 0.55))
	if lair_msg_t > 0.0:
		c.draw_string(f, Vector2(36, 682), lair_msg, HORIZONTAL_ALIGNMENT_LEFT, 680.0, 18, Color(1, 0.95, 0.8, clampf(lair_msg_t, 0.0, 1.0)))
	c.draw_string(f, Vector2(36, 708), "W/S — выбор   E — купить   Пробел — выйти на дело", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.5))
	# мастера и улучшения
	c.draw_rect(Rect2(734, 70, 524, 640), Color(0.05, 0.03, 0.06, 0.82))
	c.draw_rect(Rect2(734, 70, 524, 640), Color("a06a3a"), false, 2.0)
	c.draw_rect(Rect2(734, 70, 524, 6), Color("1f6f78"))
	c.draw_string(f, Vector2(754, 116), "Мастера Самарканда", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e8d2a0"))
	var rows := _lair_rows()
	for i in rows.size():
		var r: Rect2 = rows[i]
		var sel := i == lair_sel
		if sel:
			c.draw_rect(r, Color(1, 0.85, 0.4, 0.12))
			c.draw_rect(r, gold, false, 2.0)
		if i < UPGRADES.size():
			var u: Dictionary = UPGRADES[i]
			var lv := _up(u["id"])
			var cost := _up_cost(u["id"])
			Pix.spr_center(c, "ic_" + String(u["id"]), Vector2(r.position.x + 32, r.position.y + 29), 3)
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 26), u["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.95))
			var nmax: int = u["costs"].size()
			for k in nmax:
				var pc := gold if k < lv else Color("3a3048")
				c.draw_rect(Rect2(r.position.x + 62 + k * 20, r.position.y + 37, 15, 8), pc)
			if cost < 0:
				c.draw_string(f, Vector2(r.position.x, r.position.y + 36), "МАКС", HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 18, Color("7ee0a0"))
			else:
				var cc := gold if bank >= cost else Color("c07060")
				c.draw_string(f, Vector2(r.position.x, r.position.y + 37), "%d" % cost, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 22, cc)
				var tw := f.get_string_size("%d" % cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
				Pix.spr_center(c, "coin", Vector2(r.position.x + r.size.x - 32 - tw, r.position.y + 29), 3)
		else:
			Pix.weapon(c, "dagger", Vector2(r.position.x + 14, r.position.y + 29), 0.0, 3)
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 26), "Выйти на дело", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe9a0"))
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 47), "Базар, потом Регистан", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.6))
	# описание выбранного
	var dy := 132 + rows.size() * 62 + 6
	if lair_sel < UPGRADES.size():
		var su: Dictionary = UPGRADES[lair_sel]
		c.draw_string(f, Vector2(754, dy + 18), su["who"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
		c.draw_multiline_string(f, Vector2(754, dy + 40), su["desc"], HORIZONTAL_ALIGNMENT_LEFT, 486.0, 16, -1, Color(1, 1, 1, 0.85))
	else:
		c.draw_string(f, Vector2(754, dy + 18), "Ночь на Базаре и в Регистане", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
		c.draw_multiline_string(f, Vector2(754, dy + 40), "Ключ Базара открывает путь в Регистан, где ждёт астролябия Улугбека. Добыча твоя, только когда унёс её в логово: через люк в любом районе или через ворота Тилля-Кори с астролябией.", HORIZONTAL_ALIGNMENT_LEFT, 486.0, 16, -1, Color(1, 1, 1, 0.85))


# ---------- автотест: бот проходит уровень ----------

func _bot_goto(goal: Vector2, speed_sneak: bool = false) -> bool:
	var h := hero
	if h.pos.distance_to(goal) < 30.0:
		inp["move"] = Vector2.ZERO
		return true
	var path := lvl.path(h.pos, goal)
	var dest := goal
	if path.size() > 2:
		dest = lvl.center_of(path[1])
		if h.pos.distance_to(dest) < 16.0 and path.size() > 2:
			dest = lvl.center_of(path[2])
	var d := dest - h.pos
	inp["move"] = d.normalized() if d.length() > 4.0 else Vector2.ZERO
	inp["sneak"] = speed_sneak
	return false


func _bot_step() -> void:
	var h := hero
	inp["move"] = Vector2.ZERO
	inp["sneak"] = false
	inp["roll"] = false
	inp["attack"] = false
	inp["throw"] = false
	inp["interact"] = false
	inp["switch"] = false
	if mode != "play" or h.dead:
		return
	bot["t"] += get_process_delta_time()
	# дерёмся с теми, кто рядом и в погоне
	for e: Enemy in enemies:
		if not e.dead and e.state == "chase" and e.pos.distance_to(h.pos) < 100.0:
			inp["attack"] = true
			inp["aim"] = e.pos
			if randf() < 0.01:
				inp["roll"] = true
			return
	if district == 1 and int(bot["stage"]) < 4:
		bot["stage"] = 4
	var st: int = bot["stage"]
	var tick := int(bot["t"] * 10.0)
	match st:
		0:
			# сабля с лавки
			if _bot_goto(Vector2(31, 28.2) * TS, true):
				if h.weapon != null:
					bot["stage"] = 1
				elif h.steal == null:
					inp["interact"] = true
		1:
			# карманная кража: подходим к первому стражнику сзади
			var e: Enemy = enemies[0]
			if e.robbed or e.dead or bot["t"] > 70.0:
				bot["stage"] = 2
				return
			var behind: Vector2 = e.pos - Vector2.from_angle(e.face) * 52.0
			_bot_goto(behind, true)
			if h.pos.distance_to(e.pos) < 78.0 and h.steal == null:
				inp["interact"] = true
		2:
			# к сундуку с ключом
			if _bot_goto(Vector2(12.0, 10.6) * TS, true):
				if h.key:
					bot["stage"] = 3
				elif h.pick == null:
					inp["interact"] = true
				else:
					var pk: Dictionary = h.pick
					if absf(pk["pos"] - pk["zone"]) < 0.035:
						inp["interact"] = true
		3:
			if _bot_goto(Vector2(57.0, 10.6) * TS):
				inp["interact"] = true
		4:
			# Регистан: астролябия в библиотеке Улугбека
			if _bot_goto(Vector2(9.0, 10.0) * TS, true):
				if h.key:
					bot["stage"] = 5
				elif h.pick == null:
					inp["interact"] = true
				else:
					var pk4: Dictionary = h.pick
					if absf(pk4["pos"] - pk4["zone"]) < 0.035:
						inp["interact"] = true
		5:
			# ворота Тилля-Кори
			if _bot_goto(Vector2(32.0, 8.6) * TS):
				inp["interact"] = true
	# застревание
	if h.pos.distance_to(bot["last"]) < 2.0 and inp["move"] != Vector2.ZERO:
		bot["stuck"] += get_process_delta_time()
		if bot["stuck"] > 2.0:
			inp["roll"] = true
			bot["stuck"] = 0.0
	else:
		bot["stuck"] = 0.0
	bot["last"] = h.pos
	if tick < 0:
		pass


func _finish_autotest() -> void:
	if mode_t > 0.5:
		print("AUTOTEST_RESULT mode=%s time=%.1f stage=%d district=%s stats=%s coins=%d bank=%d" % [mode, time, bot["stage"], DISTRICTS[district], str(stat), hero.coins, bank])
		get_tree().quit()


func _physics_process(_dt: float) -> void:
	if autotest and mode == "play" and time > 400.0:
		var es := []
		for e: Enemy in enemies:
			es.append("%s:%s:%s" % [e.type, e.state, str(lvl.tile_of(e.pos))])
		print("AUTOTEST_RESULT timeout district=%s stage=%d stats=%s pos=%s hp=%d coins=%d pick=%s steal=%s enemies=%s" % [DISTRICTS[district], bot["stage"], str(stat), str(lvl.tile_of(hero.pos)), hero.hp, hero.coins, str(hero.pick), str(hero.steal != null), str(es)])
		get_tree().quit()


# ---------- сценарные проверки механик ----------

func _step(sec: float) -> void:
	var n := int(sec / 0.02)
	for i in n:
		time += 0.02
		_update_play(0.02)


func _reset_actor(pos_t: Vector2, sneak: bool = true) -> void:
	hero.pos = pos_t * TS
	hero.hp = 5
	hero.dead = false
	hero.inv_t = 0.0
	hero.steal = null
	hero.pick = null
	hero.sneaking = sneak
	inp["sneak"] = sneak
	inp["move"] = Vector2.ZERO
	inp["interact"] = false
	inp["attack"] = false
	mode = "play"


func _run_scenarios() -> void:
	var out := []
	# 1. карманная кража со спины
	enemies = []
	var a := _enemy("guard", 30.0, 24.2, [Vector2(30, 24.2)], 0.0)
	_reset_actor(Vector2(28.8, 24.2))
	var tg := _interact_target()
	out.append("1 pickpocket target=%s" % str(tg.get("type", "none")))
	_interact()
	_step(1.5)
	out.append("1 result coins=%d robbed=%s armed=%s weapon=%s state=%s" % [hero.coins, str(a.robbed), str(a.armed), str(hero.weapon), a.state])
	# 2. удар в спину
	enemies = []
	var b := _enemy("guard", 36.0, 24.2, [Vector2(36, 24.2)], 0.0)
	_reset_actor(Vector2(34.8, 24.2))
	hero.weapon = null
	_start_attack(b.pos)
	_step(0.6)
	var chasing := 0
	for e: Enemy in enemies:
		if e.state == "chase":
			chasing += 1
	out.append("2 backstab dead=%s backstab_stat=%d chasing=%d" % [str(b.dead), stat["backstab"], chasing])
	# 3. обезоружить замахнувшегося
	enemies = []
	var c := _enemy("guard", 30.0, 33.0, [])
	c.state = "chase"
	c.windup = 0.4
	c.atk_dir = Vector2(-1, 0)
	c.face = PI
	_reset_actor(Vector2(28.4, 33.0), false)
	hero.weapon = null
	var tg3 := _interact_target()
	out.append("3 disarm target=%s" % str(tg3.get("type", "none")))
	_interact()
	out.append("3 result armed=%s weapon=%s stun=%.1f" % [str(c.armed), str(hero.weapon), c.stun])
	# 4. зрение: свет и тень
	for spot in [["dark yard", Vector2(10, 35), Vector2(5.5, 35)], ["lit market", Vector2(34, 24.2), Vector2(29, 24.2)]]:
		enemies = []
		var g := _enemy("guard", spot[1].x, spot[1].y, [])
		g.face = PI if spot[1].x > spot[2].x else 0.0
		g.face = PI
		g.base_face = PI
		g.state = "look"
		g.wait = 99.0
		_reset_actor(Vector2(spot[2].x, spot[2].y), false)
		var tt := 0.0
		while tt < 8.0 and g.state != "chase":
			_step(0.1)
			tt += 0.1
		out.append("4 %s light=%.2f time_to_chase=%.1f alert=%.2f state=%s" % [spot[0], _light_at(hero.pos), tt, g.alert, g.state])
	# 5. красться в тени
	enemies = []
	var s := _enemy("guard", 10.0, 35.0, [])
	s.face = PI
	s.base_face = PI
	s.state = "look"
	s.wait = 99.0
	_reset_actor(Vector2(5.5, 35.0), true)
	var t5 := 0.0
	while t5 < 8.0 and s.state != "chase":
		_step(0.1)
		t5 += 0.1
	out.append("5 sneak in dark yard time_to_chase=%.1f alert=%.2f state=%s" % [t5, s.alert, s.state])
	out.append(_cam_test(true))
	out.append(_cam_test(false))
	# 6. упор в лавку: не должно быть рывков
	enemies = []
	_reset_actor(Vector2(30.0, 28.5), false)
	var last := hero.pos
	var max_jump := 0.0
	var flips := 0
	var prev_dx := 0.0
	for dirv in [Vector2(0.6, -1.0), Vector2(-0.6, -1.0), Vector2(1.0, -0.2), Vector2(0.0, -1.0)]:
		_reset_actor(Vector2(31.0, 28.6), false)
		last = hero.pos
		prev_dx = 0.0
		for i in 120:
			inp["move"] = dirv
			time += 0.0167
			_update_play(0.0167)
			var step := hero.pos - last
			max_jump = maxf(max_jump, step.length())
			if step.x * prev_dx < -0.01:
				flips += 1
			if absf(step.x) > 0.01:
				prev_dx = step.x
			last = hero.pos
	inp["move"] = Vector2.ZERO
	out.append("6 stall pushing max_step=%.1f flips=%d (ok: step<=4, flips=0)" % [max_jump, flips])
	# 8. сдача добычи через люк, покупка улучшений, сохранение
	bank = 0
	runs = 0
	up = {}
	_new_run()
	_reset_actor(Vector2(8.5, 33.0), false)
	hero.coins = 57
	var tg8 := _interact_target()
	_interact()
	var ok_bank: bool = tg8.get("type", "") == "hatch" and bank == 57 and mode == "win" and bool(win_info.get("escaped", false))
	out.append("8 bank target=%s mode=%s bank=%d ok=%s" % [str(tg8.get("type", "none")), mode, bank, str(ok_bank)])
	_enter_lair()
	var poor := _buy("hp")
	bank = 200
	var b1 := _buy("quiet")
	var b2 := _buy("hp")
	_new_run()
	var ok_buy: bool = (not poor) and b1 and b2 and bank == 90 and hero.max_hp == 6 and hero.hp == 6 and is_equal_approx(_quiet_k(), 0.8) and mode == "play"
	out.append("8 buy poor=%s quiet=%s hp=%s bank=%d max_hp=%d quiet_k=%.2f ok=%s" % [str(poor), str(b1), str(b2), bank, hero.max_hp, _quiet_k(), str(ok_buy)])
	_save()
	bank = 0
	runs = 0
	up = {}
	_load_save()
	var ok_save: bool = bank == 90 and runs == 1 and _up("quiet") == 1 and _up("hp") == 1
	out.append("8 save bank=%d runs=%d up=%s ok=%s" % [bank, runs, str(up), str(ok_save)])
	# 9. Регистан: переход через ворота Базара, дозорный с фонарём, победа с астролябией, люк
	bank = 0
	start_district = 0
	_new_run()
	_reset_actor(Vector2(57.0, 10.6), false)
	hero.key = true
	hero.coins = 40
	_interact()
	var ok_tr: bool = district == 1 and lvl.key == "registan" and hero.coins == 40 and trophies == 100 and not hero.key and mode == "play" and lvl.is_floor(lvl.tile_of(hero.pos).x, lvl.tile_of(hero.pos).y)
	out.append("9 transit district=%s coins=%d trophies=%d enemies=%d props=%d ok=%s" % [lvl.key, hero.coins, trophies, enemies.size(), props.size(), str(ok_tr)])
	# фонарь освещает вора рядом с дозорным
	enemies = []
	var wt := _enemy("watch", 27.0, 39.6, [Vector2(27.0, 39.6)], 0.0)
	var lit_near := _light_at(wt.pos + Vector2(60, 0))
	wt.dead = true
	var lit_off := _light_at(wt.pos + Vector2(60, 0))
	out.append("9 lantern near=%.2f off=%.2f sight=%.0f ok=%s" % [lit_near, lit_off, _sight(wt), str(lit_near > lit_off + 0.25)])
	# цель района: взлом астролябии даёт ключ района, ворота дают победу
	enemies = []
	var astro: Dictionary = {}
	for p in props:
		if p["name"] == "astrolabe":
			astro = p
	_reset_actor(Vector2(9.0, 10.0), false)
	var tga := _interact_target()
	var astro_ok: bool = tga.get("type", "") == "chest" and tga.get("obj") == astro
	hero.key = true
	_reset_actor(Vector2(32.0, 8.6), false)
	var tgg := _interact_target()
	_interact()
	var ok_win: bool = astro_ok and tgg.get("type", "") == "gate" and mode == "win" and bank == 40 + 100 + 200 + 12 and win_info.get("goal", 0) == 200
	out.append("9 registan_win astro_target=%s gate=%s mode=%s bank=%d ok=%s" % [str(astro_ok), str(tgg.get("type", "none")), mode, bank, str(ok_win)])
	# люк в кяриз: добыча и ключ Базара сданы, астролябии нет
	bank = 0
	start_district = 1
	_new_run()
	trophies = 100
	hero.coins = 25
	_reset_actor(Vector2(28.5, 39.8), false)
	var tgh := _interact_target()
	_interact()
	var ok_h: bool = tgh.get("type", "") == "hatch" and bank == 125 and mode == "win" and bool(win_info.get("escaped", false))
	out.append("9 registan_hatch target=%s bank=%d ok=%s" % [str(tgh.get("type", "none")), bank, str(ok_h)])
	start_district = 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	for l in out:
		print("SCN ", l)
	get_tree().quit()

# ровность движения героя на экране (камера + прижатие спрайта к пикселям)
func _cam_test(even: bool) -> String:
	enemies = []
	_reset_actor(Vector2(26.0, 30.0), false)
	cam_f = hero.pos - Vector2(640, 380)
	cam = cam_f.round()
	var prev := 0.0
	var mx := 0.0
	var back := 0.0
	for i in 150:
		var dtv := 0.0167 if even else (0.008 if i % 2 == 0 else 0.026)
		inp["move"] = Vector2(1, 0)
		time += dtv
		var hx0 := hero.pos.x
		_update_play(dtv)
		_update_cam(dtv)
		var sx := roundf(hero.pos.x) - cam.x
		var blocked_now := hero.pos.x - hx0 < 215.0 * dtv * 0.95
		if i > 40 and not blocked_now:
			mx = maxf(mx, absf(sx - prev))
			back = maxf(back, prev - sx)
		prev = sx
	inp["move"] = Vector2.ZERO
	return "7 screen_x %s dt: max_abs_step=%.1f max_backward=%.1f" % ["even" if even else "uneven", mx, back]
