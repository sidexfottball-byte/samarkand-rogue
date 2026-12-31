extends RefCounted
# Серии обычных ударов: у каждого оружия два-три разных движения подряд, у каждого свой замах, шаг, путь клинка и дуга.
# Урон, радиус, темп и особые повадки живут в WEAPONS и feats.gd, отсюда на них ничего не влияет.
# Тело: tools/blender/moves.py (BLOWS). Где левая ладонь: art/hero/palms.gd. Удар приходится на половину движения.
const Pix := preload("res://pix.gd")
const Feats := preload("res://feats.gd")
const Hero3D := preload("res://hero3d.gd")
const SKIN := Color("e6a16c")
const WAIT := 0.75                     # столько серия помнит прошлый удар после того, как рука снова свободна

# Серия оружия. m — движение; how — какая дуга: chop сверху, rise снизу, wide вбок, low по ногам, stab прямо, round кругом, cross две навстречу, rip две наружу.
# shot — выстрел: здесь только тело, ствол и тетиву рисует game.gd. club — удар ложей: в серию не входит, им бьют вплотную, пока ствол пуст
const LIST := {
	"whip": [{"m": "toss", "how": "stab"}, {"m": "low", "how": "low"}, {"m": "twirl", "how": "lash", "pre": 58.0}],
	"flail": [{"m": "chop", "how": "chop"}, {"m": "rise", "how": "rise"}, {"m": "wheel", "how": "round"}],
	"twin": [{"m": "twin_r", "how": "wide"}, {"m": "twin_l", "how": "back"}, {"m": "twin_x", "how": "cross"}],
	"kard": [{"m": "stab", "how": "stab"}, {"m": "rise", "how": "rise"}, {"m": "chop", "how": "chop", "path": "ice"}],
	"kisten": [{"m": "slash", "how": "wide"}, {"m": "chop", "how": "chop"}, {"m": "twirl", "how": "wide", "pre": 62.0}],
	"staff": [{"m": "smash", "how": "chop"}, {"m": "butt", "how": "rise"}, {"m": "low", "how": "low"}],
	"chekan": [{"m": "chop", "how": "chop"}, {"m": "slash", "how": "wide"}, {"m": "tear", "how": "stab"}],
	"claws": [{"m": "rake", "how": "chop"}, {"m": "rake_up", "how": "rise"}, {"m": "rip", "how": "rip"}],
	# новое (26.12): newarms.gd
	"zulfikar": [{"m": "sweep", "how": "wide"}, {"m": "wheel", "how": "round"}, {"m": "smash", "how": "chop"}],
	"war_fan": [{"m": "twin_r", "how": "wide"}, {"m": "twin_l", "how": "back"}, {"m": "rip", "how": "rip"}],
	"chakra": [{"m": "twin_r", "how": "shot"}, {"m": "rise", "how": "shot"}],
	"throwing": [{"m": "toss", "how": "shot"}, {"m": "twin_r", "how": "shot"}, {"m": "stab", "how": "shot"}],
	"fire_pot": [{"m": "throw", "how": "shot"}, {"m": "lob", "how": "shot"}],
	"blowpipe": [{"m": "fire", "how": "shot"}, {"m": "gun_low", "how": "shot"}],
	# своё
	"dagger": [{"m": "twin_r", "how": "wide"}, {"m": "rise", "how": "rise"}, {"m": "stab", "how": "stab"}],
	"kit_sabre": [{"m": "slash", "how": "wide"}, {"m": "rise", "how": "rise"}, {"m": "pivot"}],      # третий у своей сабли круговой, его рисует game.gd
	"shamshir": [{"m": "slash", "how": "wide"}, {"m": "rise", "how": "rise"}, {"m": "wheel", "how": "round"}],
	"bulat": [{"m": "chop", "how": "chop"}, {"m": "slash", "how": "wide"}, {"m": "rise", "how": "rise"}],
	"my_pchak": [{"m": "twin_r", "how": "wide"}, {"m": "stab", "how": "stab"}, {"m": "rise", "how": "rise"}],
	"my_axe": [{"m": "smash", "how": "chop"}, {"m": "sweep", "how": "wide"}, {"m": "rise", "how": "rise"}],
	"my_mace": [{"m": "slash", "how": "wide"}, {"m": "chop", "how": "chop"}, {"m": "wheel", "how": "round"}],
	"my_spear": [{"m": "poke", "how": "stab"}, {"m": "sweep", "how": "wide"}, {"m": "smash", "how": "chop"}],
	"sickle": [{"m": "hook", "how": "wide"}, {"m": "chop", "how": "chop"}, {"m": "twin_r", "how": "wide"}],
	"warhammer": [{"m": "crush", "how": "chop"}, {"m": "sweep", "how": "wide"}, {"m": "heave", "how": "rise"}],
	"halberd": [{"m": "sweep", "how": "wide"}, {"m": "poke", "how": "stab"}, {"m": "smash", "how": "chop"}],
	# краденое
	"sabre": [{"m": "slash", "how": "wide"}, {"m": "chop", "how": "chop"}, {"m": "stab", "how": "stab"}],
	"pchak": [{"m": "stab", "how": "stab"}, {"m": "twin_r", "how": "wide"}, {"m": "chop", "how": "chop", "path": "ice"}],
	"axe": [{"m": "chop", "how": "chop"}, {"m": "slash", "how": "wide"}, {"m": "rise", "how": "rise"}],
	"mace": [{"m": "chop", "how": "chop"}, {"m": "slash", "how": "wide"}, {"m": "smash", "how": "chop"}],
	"spear": [{"m": "poke", "how": "stab"}, {"m": "low", "how": "low"}, {"m": "butt", "how": "rise"}],
	"shield": [{"m": "stab", "how": "stab"}, {"m": "slash", "how": "wide"}, {"m": "chop", "how": "chop"}],
	# медное (copper.gd)
	"copper_dagger": [{"m": "rise", "how": "rise"}, {"m": "chop", "how": "chop", "path": "ice"}, {"m": "stab", "how": "stab"}],
	"copper_sabre": [{"m": "return_cut", "how": "wide"}, {"m": "slash", "how": "wide"}, {"m": "wheel", "how": "round"}],
	"copper_spear": [{"m": "sweep", "how": "wide"}, {"m": "butt", "how": "rise"}, {"m": "poke", "how": "stab"}],
	"copper_mace": [{"m": "rise", "how": "rise"}, {"m": "wheel", "how": "round"}, {"m": "smash", "how": "chop"}],
	"copper_axe": [{"m": "sweep", "how": "wide"}, {"m": "chop", "how": "chop"}, {"m": "wheel", "how": "round"}],
	# древнее (relics.gd)
	"akinak": [{"m": "ak_jab", "how": "stab"}, {"m": "ak_over", "how": "stab"}, {"m": "ak_drive", "how": "stab"}],
	"orlat": [{"m": "or_wide", "how": "wide"}, {"m": "or_back", "how": "wide"}, {"m": "or_fall", "how": "chop"}],
	"mahayra": [{"m": "mh_chop", "how": "chop"}, {"m": "mh_rip", "how": "wide"}, {"m": "mh_hew", "how": "chop"}],
	"gurz": [{"m": "gz_haul", "how": "wide"}, {"m": "gz_fall", "how": "chop"}, {"m": "gz_gore", "how": "rise"}],
	"baktra": [{"m": "bk_chop", "how": "chop"}, {"m": "bk_poll", "how": "rise"}, {"m": "sweep", "how": "wide"}],
	# вязь
	"blade_pchak": [{"m": "stab", "how": "stab"}, {"m": "rise", "how": "rise"}, {"m": "twin_r", "how": "wide"}],
	"blade_sabre": [{"m": "rise", "how": "rise"}, {"m": "slash", "how": "wide"}, {"m": "chop", "how": "chop"}],
	"blade_star": [{"m": "slash", "how": "wide"}, {"m": "rise", "how": "rise"}, {"m": "wheel", "how": "round"}],
	# стрельба: стоя, с колена или от бедра, и ложей вплотную
	"bow": [{"m": "drawbow", "how": "shot"}, {"m": "bow_low", "how": "shot"}, {"m": "twin_l", "how": "back", "club": true}],
	"crossbow": [{"m": "loose", "how": "shot"}, {"m": "gun_low", "how": "shot"}, {"m": "butt", "how": "rise", "club": true}],
	"matchlock": [{"m": "fire", "how": "shot"}, {"m": "gun_low", "how": "shot"}, {"m": "butt", "how": "rise", "club": true}],
	"scatter": [{"m": "blast", "how": "shot"}, {"m": "hip", "how": "shot"}, {"m": "butt", "how": "rise", "club": true}],
	"sling": [{"m": "throw", "how": "shot"}, {"m": "lob", "how": "shot"}, {"m": "chop", "how": "chop", "club": true}],
}
# у древнего оружия (relics.gd) и у супера своё движение. В серию не входит: h.move_i = LAST
const LAST := 9
const SUPER := {
	"akinak": {"m": "ak_drive", "how": "stab"}, "orlat": {"m": "or_lunge", "how": "stab"}, "mahayra": {"m": "mh_hew", "how": "chop"},
	"gurz": {"m": "gz_gore", "how": "rise"}, "baktra": {"m": "bk_hook", "how": "low"},
}
# Куда смотрит оружие: [время, вбок, вверх] в градусах. Вбок плюс — к правой руке, вверх больше 90 — за спину.
# slim — сбоку важнее, что рука идёт сверху или снизу, а не вбок.
# r правая рука, l левая. lead — какая рука бьёт. both — обе ладони на древке, угол берём по ним
const PATH := {
	"toss": {"r": [[.26, 12, 135], [.42, 6, 70], [.52, 0, 2], [.72, -8, -28]]},
	"slash": {"r": [[.20, -125, 24], [.36, -80, 14], [.50, 0, 2], [.62, 62, -6], [.78, 104, -14]], "fair": true},
	"return_cut": {"r": [[.20, 125, 10], [.36, 80, 8], [.50, 0, 2], [.62, -62, 4], [.78, -104, 12]], "fair": true},
	"stab": {"r": [[.26, 16, 4], [.42, 4, 0], [.70, 0, 0]], "out": 9.0},
	"chop": {"r": [[.27, 14, 122], [.40, 8, 86], [.50, 0, 6], [.60, -4, -34], [.72, -6, -44]]},
	"ice": {"r": [[.27, 4, 14], [.40, 2, -12], [.50, 0, -44], [.62, 0, -66], [.74, -4, -84]]},      # обратный хват: кулак сверху, клинок вниз
	"rise": {"r": [[.27, 12, -128], [.40, 6, -66], [.50, 0, 0], [.60, -4, 62], [.72, -8, 98]]},
	"twin_r": {"r": [[.22, 70, 62], [.38, 50, 30], [.50, 0, 0], [.62, -70, -18], [.74, -112, -26]], "l": [[.22, -18, 40], [.74, -34, 26]], "slim": true},
	"twin_l": {"l": [[.22, -72, -48], [.38, -46, -30], [.50, 0, 4], [.62, 58, 30], [.74, 96, 48]], "r": [[.22, 20, 30], [.74, 62, -24]], "lead": "l", "slim": true},
	"twin_x": {"r": [[.26, 104, 48], [.40, 60, 22], [.50, 4, 0], [.62, -66, -16], [.74, -104, -28]], "l": [[.26, -104, 48], [.40, -60, 22], [.50, -4, 0], [.62, 66, -16], [.74, 104, -28]], "slim": true},
	"rake": {"r": [[.24, 26, 112], [.38, 16, 72], [.50, 0, 0], [.62, -22, -50], [.72, -40, -78]], "l": [[.24, -20, 24], [.72, -40, 0]]},
	"rake_up": {"l": [[.24, -24, -118], [.38, -14, -64], [.50, 0, 2], [.62, 18, 56], [.72, 34, 92]], "r": [[.24, 14, 20], [.72, 50, -30]], "lead": "l"},
	"rip": {"r": [[.27, 6, 104], [.46, -16, -12], [.54, 18, -4], [.66, 86, 4], [.74, 108, 8]], "l": [[.27, -6, 104], [.46, 16, -12], [.54, -18, -4], [.66, -86, 4], [.74, -108, 8]]},
	"low": {"r": [[.27, 118, 2], [.40, 74, -10], [.50, 0, -14], [.62, -72, -12], [.76, -122, -4]]},
	"twirl": {"r": [[.05, 40, 30], [.12, 150, 14], [.40, 700, 12], [.51, 722, 2], [.62, 660, -8], [.76, 608, -16]], "even": true},
	"wheel": {"r": [[.12, -30, 6], [.24, 70, 4], [.35, 170, 2], [.44, 290, 0], [.50, 362, 0], [.60, 424, -4], [.76, 398, -20]], "even": true},
	"smash": {"r": [[.27, 6, 128], [.40, 4, 84], [.50, 0, 4], [.60, 0, -30], [.72, 0, -40]], "both": true},
	"butt": {"r": [[.25, 0, 30], [.50, 170, 40], [.70, 175, 28]], "both": true},
	"tear": {"r": [[.24, 18, 116], [.38, 8, 70], [.46, 0, -4], [.56, 4, -16], [.74, 26, 12]]},
	"poke": {"r": [[.26, 8, 4], [.44, 0, 0], [.70, 0, 0]], "both": true},
	"sweep": {"r": [[.25, 116, 12], [.40, 70, 4], [.50, 0, 0], [.62, -64, 0], [.76, -112, 4]]},
	"crush": {"r": [[.27, 4, 124], [.42, 2, 84], [.52, 0, 6], [.62, 0, -26], [.72, 0, -32]]},
	"heave": {"r": [[.28, 14, -132], [.41, 8, -70], [.50, 0, -2], [.60, -4, 58], [.72, -8, 104]]},
	# древнее
	"ak_jab": {"r": [[.22, 14, 10], [.42, 4, 2], [.70, 0, 0]], "out": 10.0},
	"ak_over": {"r": [[.24, 8, 40], [.42, 3, 10], [.55, 0, -12], [.72, 0, -16]], "out": 8.0},
	"ak_drive": {"r": [[.28, 6, -6], [.44, 0, 0], [.74, 0, 0]], "out": 14.0},
	"or_wide": {"r": [[.26, 130, 14], [.40, 78, 6], [.50, 0, 0], [.62, -70, -4], [.76, -122, -4]]},
	"or_back": {"r": [[.24, -122, -30], [.38, -74, -16], [.50, 0, 4], [.62, 66, 30], [.74, 112, 52]]},
	"or_fall": {"r": [[.28, 2, 138], [.41, 0, 88], [.50, 0, 6], [.60, 0, -28], [.74, 0, -36]]},
	"or_lunge": {"r": [[.20, 10, 4], [.42, 0, 0], [.80, 0, 0]], "out": 6.0},
	"mh_chop": {"r": [[.28, 38, 128], [.40, 22, 84], [.50, 0, 4], [.62, -34, -36], [.74, -52, -46]]},
	"mh_rip": {"r": [[.25, -118, 50], [.38, -70, 24], [.50, 0, 0], [.62, 66, -16], [.74, 104, -20]]},
	"mh_hew": {"r": [[.30, 6, 146], [.42, 2, 92], [.50, 0, -4], [.60, 0, -46], [.74, 0, -56]]},
	"gz_haul": {"r": [[.30, 136, -24], [.42, 80, -14], [.52, 0, 0], [.64, -66, 28], [.76, -108, 44]]},
	"gz_fall": {"r": [[.32, 6, 150], [.43, 3, 90], [.52, 0, 0], [.60, 0, -44], [.76, 0, -50]]},
	"gz_gore": {"r": [[.30, 4, -62], [.42, 2, -34], [.50, 0, -4], [.60, 0, 56], [.72, 0, 112]]},
	"bk_chop": {"r": [[.27, 16, 130], [.40, 9, 86], [.50, 0, 4], [.60, -10, -34], [.74, -26, -44]]},
	"bk_poll": {"r": [[.24, -110, -60], [.38, -62, -32], [.50, 0, 2], [.62, 46, 54], [.74, 78, 88]]},
	"bk_hook": {"r": [[.28, 40, 60], [.42, 12, 20], [.52, 0, 0], [.64, 0, -6], [.78, 20, 30]]},
	"hook": {"r": [[.22, 74, 4], [.38, 44, 2], [.50, 8, 0], [.62, -40, 0], [.74, -48, 0]]},
}
# кнут длинный: ремень метёт уже руки и дольше держит цель
const LASH := {"low": [[.27, 84, 0], [.40, 48, 0], [.52, 0, 0], [.68, -40, 0], [.82, -70, 0]], "twirl": [[.05, 40, 0], [.12, 150, 0], [.38, 640, 0], [.50, 718, 0], [.68, 712, 0], [.82, 680, 0]]}
# вторая рука на древке: на сколько точек от первой; и как древко скользит в ладони: [в покое, в ударе, когда бьют пяткой]
const TWO := {"orlat": -9.0, "gurz": 10.0, "copper_spear": 14.0, "copper_axe": 11.0, "zulfikar": -9.0, "warhammer": 10.0, "halberd": 15.0, "spear": 14.0, "my_spear": 14.0, "my_axe": 11.0, "crossbow": 11.0, "matchlock": 13.0, "scatter": 11.0}
const SLIDE := {"copper_spear": [11.0, 2.0, 21.0], "staff": [13.0, 5.0, 23.0], "spear": [11.0, 2.0, 21.0], "my_spear": [11.0, 2.0, 21.0], "halberd": [8.0, 3.0, 16.0], "crossbow": [6.0, 6.0, 12.0], "matchlock": [5.0, 5.0, 13.0], "scatter": [4.0, 4.0, 9.0]}
const REST := {"spear": -1.45, "mace": 0.9, "axe": 0.9, "shamshir": 0.28, "sword": 0.28, "sickle": 0.28, "warhammer": 0.28, "halberd": 0.28}
const RUN := {"bk_poll": 420.0, "ak_drive": 300.0, "or_fall": 240.0, "mh_hew": 260.0, "gz_gore": 380.0}
const CLUB := {"reach": 64.0, "arc": 2.0, "dmg": 1, "stun": 0.35, "push": 300.0, "dur": 0.34, "noise": 1.6}
const PAIR := ["twin", "claws", "war_fan"]


# ---------- серия ----------

# новый удар: следующий в серии, если рука не остыла
static func next(g) -> void:
	var h = g.hero
	var w: String = Feats.id(g)
	if not LIST.has(w):
		stop(h)
		return
	var row: Array = LIST[w]
	var n := row.filter(func(q): return not q.get("club", false)).size()
	h.move_i = (h.move_i + 1) % n if h.move_w == w and h.move_t > 0.0 and h.move_i < n else 0
	if w in ["dagger", "kit_sabre"]:
		h.move_i = (h.combo - 1) % n          # третий удар у них особый: выпад и круговой, его считает game.gd
	h.move_w = w
	h.move = row[h.move_i]["m"]
	h.move_t = maxf(h.atk_dur, h.atk_cd) + WAIT
	h.reverse_cut = false
	if RUN.has(h.move) and g.live and h.ride == null:      # третий удар догоняет: враг уже отшатнулся
		h.kb = Vector2.from_angle(h.face) * RUN[h.move]
	if h.move == "pivot":
		h.move = ""
		return
	h.spin = false
	var pre: float = row[h.move_i].get("pre", 0.0)
	if pre > 0.0:
		whirl(g, h, w, pre, h.atk_dur)


# что рисуем сейчас: удар серии или супер древнего оружия
static func cue(h) -> Dictionary:
	return SUPER[h.move_w] if h.move_i == LAST else LIST[h.move_w][h.move_i]


# супер древнего оружия: своё тело и свой путь клинка
static func finale(h, w: String) -> void:
	if SUPER.has(w):
		h.move_w = w
		h.move_i = LAST
		h.move = SUPER[w]["m"]
		h.move_t = 0.0


# замах перед супером. true — оружие нарисовано здесь
static func wind(g, t: float, hand: Vector2) -> bool:
	var w: String = Feats.id(g)
	if not SUPER.has(w):
		return false
	_lay(g, w, SUPER[w]["m"], t * 1.4, hand, 0.0)
	return true


# оружие по пути движения m: для замаха и для выпада на бегу (leaps.gd)
static func _lay(g, w: String, m: String, t: float, hand: Vector2, out: float) -> void:
	var h = g.hero
	var rest: float = g._side_ang(h.face, Feats.Art.REST.get(w, 0.6))
	var a := lerp_angle(rest, angle(h, at(PATH[m]["r"], t), side(h, m)), smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.86, 1.0, t)))
	Pix.held(g.world, w, hand + Vector2.from_angle(h.face) * out, a, SKIN)
	if TWO.has(w):
		Pix.fist(g.world, hand + Vector2.from_angle(h.face) * out + Vector2.from_angle(a) * TWO[w], SKIN)
	h.tip = Pix.tip


# супер, пинок и прочее рисуются по-своему; серия начнётся заново
static func stop(h) -> void:
	h.move = ""
	h.move_t = 0.0


static func tick(h, dt: float) -> void:
	h.move_t = maxf(0.0, h.move_t - dt)


# сейчас идёт удар из серии
static func on(g) -> bool:
	var h = g.hero
	return h.move != "" and h.atk_t > 0.0 and not h.throwing and not h.parried and h.hooked_enemy == null and Hero3D.on


# оружие в руке ведёт этот файл; при выстреле — game.gd
static func mine(g) -> bool:
	return on(g) and cue(g.hero)["how"] != "shot"


# бьёт ли в землю: пыль и камни из-под молота летят только от удара сверху
static func ground(h) -> bool:
	return h.move == "" or not LIST.has(h.move_w) or cue(h)["how"] == "chop"


# ---------- ложей вплотную ----------

# ствол пуст, тетива не натянута, а враг уже рядом: щелчок бьёт прикладом. Перезарядка идёт своим чередом
static func club(g, aim: Vector2) -> bool:
	var h = g.hero
	var w: String = Feats.id(g)
	if not g.live or not g.inp["left_click"] or h.atk_t > 0.0 or h.atk_cd <= 0.05 or h.charge > 0.0 or h.kick_t > 0.0 or not LIST.has(w) or not LIST[w][-1].get("club", false):
		return false
	var dir: Vector2 = h.pos.direction_to(aim)
	if not g.enemies.any(func(e): return _near(g, e, dir)):
		return false
	h.face = dir.angle()
	h.atk_dur = CLUB["dur"]
	h.atk_t = h.atk_dur
	h.atk_cd = maxf(h.atk_cd, h.atk_dur + 0.1)
	h.atk_hit = false
	h.hooked_enemy = null
	h.throwing = false
	h.parried = false
	h.reverse_cut = false
	h.spin = false
	h.primed = true
	h.feat = ""
	h.move_w = w
	h.move_i = LIST[w].size() - 1
	h.move = LIST[w][-1]["m"]
	h.move_t = 0.0
	g._sfx(g.ears.swing(g.WEAPONS["staff"]), null, 0.0, 0.08)
	return true


static func _near(g, e, dir: Vector2) -> bool:
	if e.dead or g._is_civ(e):
		return false
	var to: Vector2 = e.pos - g.hero.pos
	return to.length() <= CLUB["reach"] + 14.0 and (absf(dir.angle_to(to)) <= CLUB["arc"] * 0.5 or to.length() < 26.0) and g.lvl.los(g.hero.pos, e.pos) and (to.length() < 30.0 or not g._pillared(g.hero.pos, e.pos))


static func clubbing(h) -> bool:
	return h.move != "" and LIST.has(h.move_w) and cue(h).get("club", false)


# true — удар ложей нанесён здесь
static func strike(g) -> bool:
	var h = g.hero
	if not clubbing(h):
		return false
	var dir := Vector2.from_angle(h.face)
	g._noise(h.pos, CLUB["noise"], true)
	club_smear(g, g.fx.smear)
	g.net.swings += 1
	for e in g.enemies:
		if not _near(g, e, dir):
			continue
		var to: Vector2 = h.pos.direction_to(e.pos)
		g._hurt_enemy(e, CLUB["dmg"], to, CLUB["stun"])
		if not e.dead and not g._shield_blocks(e, to):
			e.kb = to * CLUB["push"]
	step(g)
	return true


static func club_smear(g, sm) -> bool:
	if not clubbing(g.hero):
		return false
	_arc(g, sm, "staff", CLUB["reach"], CLUB["arc"])
	return true


# третий удар посоха подсекает ноги
static func last(h) -> bool:
	return LIST.has(h.move_w) and h.move_i == LIST[h.move_w].size() - 1


# по сети: номер удара плюс один, ноль — обычный мах, четыре — супер древнего оружия
static func code(h) -> int:
	return (4 if h.move_i == LAST else h.move_i + 1) if h.move != "" else 0


static func decode(g, h, w: String, n: int) -> void:
	h.move = ""
	if n == 4:
		finale(h, w)
	elif n > 0 and LIST.has(w) and n <= LIST[w].size():
		h.move_i = n - 1
		h.move_w = w
		h.move = LIST[w][n - 1]["m"]


# ---------- путь ----------

static func row_of(h) -> Array:
	return Pix.Thief.facing(Vector2.from_angle(h.face))


static func path(h) -> Dictionary:
	return PATH[cue(h).get("path", h.move)]


# в какую сторону на экране идёт «к правой руке»: лицом к нам поза зеркальная
static func side(h, move: String) -> float:
	var df := row_of(h)
	return (-1.0 if df[1] else 1.0) * (-1.0 if df[0] in ["down", "se"] and not PATH[move].get("fair", false) else 1.0)


static func at(keys: Array, t: float, even := false) -> Vector2:
	if t <= keys[0][0]:
		return Vector2(keys[0][1], keys[0][2])
	for i in range(1, keys.size()):
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		if t <= b[0]:
			var k: float = (t - a[0]) / (b[0] - a[0])
			if i == 1 and not even:
				k = k * k * (2.0 - k)          # разгоняется
			return Vector2(lerpf(a[1], b[1], k), lerpf(a[2], b[2], k))
	return Vector2(keys[-1][1], keys[-1][2])


# направление в мире → угол на экране. Когда вор смотрит на нас или от нас, «вверх» чуть отклонено наружу: иначе замаха не видно
static func angle(h, q: Vector2, s: float) -> float:
	var a: float = h.face + deg_to_rad(q.x) * s
	var up := deg_to_rad(q.y)
	var df := row_of(h)
	var lean := 0.42 * absf(sin(h.face)) * (-1.0 if df[1] else 1.0)
	var v := Vector2(cos(a), sin(a) * 0.9) * cos(up) + Vector2(lean, -0.95) * sin(up)
	return v.angle()


# угол оружия в этот миг: из покоя в замах, по пути удара и обратно
static func turn(g, hand: String, t: float, rest: float) -> float:
	var h = g.hero
	var q := path(h)
	var keys: Array = q.get(hand, q["r"])
	var to := at(keys, t, q.get("even", false))
	if q.get("slim", false) and row_of(h)[0] in ["right", "ne"]:
		to.x *= 0.3
	var a := angle(h, to, side(h, h.move))
	return lerp_angle(rest, a, smoothstep(0.0, minf(0.16, float(keys[0][0]) * 0.8), t) * (1.0 - smoothstep(0.80, 1.0, t)))


# левая ладонь на экране и что ближе к нам: [где, левая спереди, правая спереди]
static func left(g) -> Array:
	var h = g.hero
	var look: Array = g.hero_look
	var df := Pix.Thief.facing(Vector2.from_angle(look[3]))
	var q := Hero3D.palm(df[0], look[1], look[2])
	if q.is_empty():
		return []
	var off := (Vector2(q[0], q[1]) + Vector2(0.5, 0.5)) * 1.5 - Vector2(46.5, 90.0)
	if df[1]:
		off.x = -off.x
	return [h.pos + off, q[2] & 1 == 1, q[2] & 2 == 2]


# ---------- рисунок ----------

# зовут дважды: до тела и после. front — слой перед телом
static func draw(g, front: bool) -> void:
	var h = g.hero
	if not mine(g) or h.kick_t > 0.0:
		return
	var c: CanvasItem = g.world
	var w: String = h.move_w
	var spr := String(g._weapon_def()["spr"])
	var t := clampf(1.0 - h.atk_t / h.atk_dur, 0.0, 1.0)
	var hand: Vector2 = g._hand(g.hero_look[0], g.hero_look[1], g.hero_look[2], g.hero_look[3], h.pos)
	var two := left(g)
	var rest: float = g._side_ang(h.face, Feats.Art.REST.get(w, REST.get(spr, 0.75))) if not w in PAIR else Feats.Art.pair(g, false)
	var way := path(h)
	var near: bool = two[2] if not two.is_empty() else true
	if w in PAIR and not two.is_empty() and h.torch != 2 and two[1] == front:
		Pix.held(c, spr, two[0], turn(g, "l", t, Feats.Art.pair(g, true)))
		if way.get("lead", "") == "l":
			h.tip = Pix.tip
	if near != front:
		return
	var a := turn(g, "r", t, rest)
	if way.get("both", false) and not two.is_empty():
		# обе ладони на древке: угол древка тот, что между ними
		var gap: Vector2 = two[0] - hand
		var k := clampf(gap.length() / 9.0, 0.0, 1.0) * smoothstep(0.02, 0.2, t) * (1.0 - smoothstep(0.80, 1.0, t))
		k *= 0.25 + 0.75 * absf(cos(h.face))          # лицом и спиной древко уходит вглубь экрана: верим пути, а не ладоням
		a = lerp_angle(a, gap.angle(), k)
	match w:
		"whip": _whip(g, c, hand, t, a)
		"flail", "kisten": _chain(g, c, w, hand, t, a, rest)
		"sling": _pouch(c, hand, turn(g, "r", maxf(0.0, t - 0.06), rest))
		_:
			var out := float(way.get("out", 0.0)) * sin(t * PI)
			var hold := -1.0
			if SLIDE.has(w):
				# древко скользит в ладонях: к удару бьющий конец выходит вперёд
				var far := smoothstep(0.30, 0.50, t) * (1.0 - smoothstep(0.70, 0.95, t))
				var q: Array = SLIDE[w]
				hold = lerpf(q[0], q[2] if h.move == "butt" else q[1], far)
			Pix.held(c, spr, hand + Vector2.from_angle(h.face) * out, a, SKIN, hold)
			if way.get("both", false) and not two.is_empty() and absf(cos(h.face)) > 0.6:
				Pix.fist(c, two[0], SKIN)
			elif w == "staff" or TWO.has(w) and (not w in ["my_axe", "copper_axe"] or h.move == "sweep"):
				Pix.fist(c, hand + Vector2.from_angle(a) * (-11.0 if h.move == "butt" else TWO.get(w, 13.0)), SKIN)
			if h.move == "butt":
				Pix.tip = hand - Vector2.from_angle(a) * 40.0
	if way.get("lead", "") != "l":
		h.tip = Pix.tip


# цепь и груз: на замахе отстают от руки, на ударе вытягиваются, потом повисают
static func _chain(g, c: CanvasItem, w: String, hand: Vector2, t: float, a: float, rest: float) -> void:
	var h = g.hero
	Pix.held(c, w, hand, a)
	var long: float = Feats.Art.LONG[w]
	var end_ := hand + Vector2.from_angle(a) * (27.0 if w == "flail" else 13.0)
	var lag := 0.10 * (1.0 - smoothstep(0.42, 0.60, t))
	var b := turn(g, "r", maxf(0.0, t - lag), rest)
	var loose := 1.0 - smoothstep(0.04, 0.20, t) + smoothstep(0.74, 0.98, t)
	b = lerp_angle(b, PI / 2.0, clampf(loose, 0.0, 1.0))
	var pull := smoothstep(0.10, 0.48, t) - smoothstep(0.66, 0.98, t)
	var end := end_ + Vector2.from_angle(b) * long * lerpf(0.62 if w == "kisten" else 0.9, 1.25 if w == "kisten" else 1.1, pull)
	Feats.Art.chain(c, end_, end, 0.0)
	Feats.Art._head(c, w, end, b)
	Pix.tip = end


# праща в кулаке: ремень с камнем вместо дубинки
static func _pouch(c: CanvasItem, hand: Vector2, a: float) -> void:
	var end := hand + Vector2.from_angle(a) * 24.0
	Feats.Art.rope(c, Feats.Art.curve(func(u: float) -> Vector2: return hand.lerp(end, u), 24.0), 1.5, 1.5, Feats.Art.LEATHER)
	c.draw_rect(Rect2(Feats.Art.snap(end - Vector2(4.5, 4.5)), Vector2(9, 9)), Color("2a2430"))
	c.draw_rect(Rect2(Feats.Art.snap(end - Vector2(3, 3)), Vector2(6, 6)), Color("8a8478"))
	c.draw_rect(Rect2(Feats.Art.snap(end - Vector2(3, 3)), Vector2(3, 3)), Color("b0a898"))
	Pix.fist(c, hand, SKIN)
	Pix.tip = end


# кнут: рукоять ведёт, ремень бежит за ней волной
static func _whip(g, c: CanvasItem, hand: Vector2, t: float, a: float) -> void:
	var h = g.hero
	Pix.held(c, "whip", hand, a)
	if not h.lash.is_empty():
		Feats.Art._lasso(c, h, hand)
		return
	var far := float(g._weapon_def()["range"])
	if h.move == "toss":
		var crack := smoothstep(0.24, 0.50, t) * (1.0 - smoothstep(0.60, 0.98, t))
		Feats.Art._whip(c, h, hand, h.pos + Vector2(0, -28) + Vector2.from_angle(h.face) * far, crack, t)
		return
	var keys: Array = LASH[h.move]
	var s := side(h, h.move)
	var low: bool = h.move == "low"
	# вытягивается к удару и стягивается обратно; над головой ходит кольцом вчетверо короче
	var out := smoothstep(0.30, 0.50, t) * (1.0 - smoothstep(0.66, 0.98, t))
	var reach := lerpf(58.0 if low else 66.0, far, out)
	var ground: Vector2 = h.pos + Vector2(0, -8 if low else -28)
	var pts: PackedVector2Array = Feats.Art.curve(func(u: float) -> Vector2:
		var q := at(keys, clampf(t + 0.05 - u * lerpf(0.20, 0.09, out), 0.0, 1.0), true)
		var yaw: float = h.face + deg_to_rad(q.x) * s
		var flat := Vector2(cos(yaw), sin(yaw) * lerpf(0.5, 1.0, out)) * reach * u
		var p := hand.lerp(ground, u * out) + flat
		if not low:
			p.y -= 26.0 * u * (1.0 - out)
		return p + Vector2(0, sin(u * 11.0 - t * 22.0) * 5.0 * u * (1.0 - out * 0.7)), maxf(90.0, reach))
	Feats.Art.rope(c, pts, 4.5, 1.5, Feats.Art.LEATHER)
	Pix.tip = pts[-1]


# ---------- дуги ----------

# оружие раскручивают над головой: два лёгких кольца до самого удара
static func whirl(g, h, w: String, r: float, dur: float) -> void:
	g.net.acts.tell(g, "whirl", w, Vector2.ZERO, dur)
	var s := side(h, "twirl")
	for i in 2:
		g.fx.smear.swing(g, h, w, r, h.face + i * PI, TAU * 0.8, s, dur * 0.34, 62.0, dur * (0.08 + 0.17 * i))


# дуга удара вора или друга. true — нарисовано здесь
static func smear(g, sm, id: String, reach: float, arc: float) -> bool:
	var h = g.hero
	if h.move == "" or not LIST.has(id) or h.move_w != id:
		return false
	_arc(g, sm, id, reach, arc)
	if id in ["pchak", "my_pchak"]:
		var back := -1.0 if cos(h.face) >= -0.01 else 1.0
		sm.swing(g, h, id, reach * 0.86, h.face, arc * 0.8, back, 0.18, 34.0, 0.06)      # второй укол следом
	return true


static func _arc(g, sm, id: String, reach: float, arc: float) -> void:
	var h = g.hero
	var a: float = h.face
	var s := side(h, h.move)
	var q: Dictionary = cue(h)
	var df := row_of(h)
	var lean := 1.0 if df[1] else -1.0
	# у кого раствор узкий, дугу вбок всё равно рисуем широкой: рука прошла весь путь
	var wide := maxf(arc, 1.9)
	var aside: bool = df[0] in ["right", "ne"]
	var way := -1.0 if df[1] else 1.0
	match q["how"]:
		"stab": sm.stab(g, h, id, reach, a, 0.20)
		"lash":
			sm.swing(g, h, id, reach, a, 1.7, -s, 0.20, 34.0)
			sm.swing(g, h, id, reach * 0.62, a, 1.3, -s, 0.16, 34.0, 0.02)
		"chop": sm.chop(g, h, id, reach, a, arc, 0.24, 28.0, lean)
		"rise": sm.rise(g, h, id, reach, a, arc, 0.24, 28.0, lean)
		"wide": sm.swing(g, h, id, reach, a, wide, s if h.move in ["slash", "return_cut", "or_back", "mh_rip"] else (way if aside and h.move == "twin_r" else -s), 0.20)
		"back": sm.swing(g, h, id, reach, a, wide, -way if aside else s, 0.20)
		"low": sm.swing(g, h, id, reach, a, maxf(arc, 2.2), -s, 0.22, 9.0)
		"round": sm.swing(g, h, id, reach, a, TAU * 0.92, s, 0.27, 24.0)
		"cross":
			sm.swing(g, h, id, reach, a, wide, 1.0, 0.20, 32.0)
			sm.swing(g, h, id, reach * 0.94, a, wide, -1.0, 0.20, 24.0, 0.03)
		"rip":
			for k in [-1.0, 1.0]:
				sm.swing(g, h, id, reach, a + 0.62 * k, 1.5, k, 0.20, 28.0)


# короткий шаг за ударом: ноги уже шагнули, тело доезжает
static func step(g) -> void:
	var h = g.hero
	if g.live and h.move != "" and h.kb.length() < 40.0 and h.ride == null:
		h.kb = Vector2.from_angle(h.face) * {"ak_jab": 90.0, "ak_over": 90.0, "ak_drive": 260.0, "or_wide": 80.0, "or_fall": 150.0, "mh_hew": 150.0, "gz_haul": 60.0, "gz_fall": 120.0, "low": 60.0, "tear": -90.0, "wheel": 120.0, "twin_x": 170.0, "rip": 170.0, "poke": 130.0}.get(h.move, 100.0)
