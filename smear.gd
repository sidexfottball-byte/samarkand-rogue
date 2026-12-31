extends RefCounted
# Махи: оружие на пару кадров становится толстой дугой своего цвета, потом рвётся на лохмотья.
# Дуга всегда по мерке удара: радиус — докуда достаёт, раствор — кого заденет. На урон не влияет.
#   g.fx.smear.swing(кто, "axe", радиус, куда, раствор, куда идёт клинок)   дуга
#   g.fx.smear.chop(кто, "mace", радиус, куда, раствор)                       сверху через голову, а по полу тонкая волна во весь раствор
#   g.fx.smear.stab(кто, "spear", длина, куда)                                укол или толчок
#   Smear.baked(c, "dev", "lift", t, место, взгляд)                           дуга, снятая с модели в Blender (tools/blender/smear.py)
#   g.fx.smear.streak(g, снаряд, "arrow")                                   хвост за стрелой, камнем
# У каждого оружия своя строка в LOOK: край, тело, тень, древко, толщина, швы, доля головы, дальше что особенного:
#   trait 1 узор булата, 2 вязь, 3 звёзды, 4 зубья, 5 дол, 6 огонь; gem — цвет вязи и звёзд; split — рассечена на полосы; grain — лохмотья мельче или крупнее.
# DUST: что летит с дуги — клубы пыли, камешки, искры и их цвет.
const Combos := preload("res://combos.gd")
const Arcs := preload("res://rune_arcs.gd")
const Glory := preload("res://glory.gd")
const PX := 1.5
const POOL := 26
const SOLID := 0.095                # столько дуга цельная
const Pix := preload("res://pix.gd")
const FINE := Vector2(0.34, 0.022)  # длинные нити
const CLOD := Vector2(0.13, 0.055)  # крупные клочья
const LOOK := {
	# своё оружие вора
	"dagger": ["f4fbff", "b4c4d2", "566680", "74452c", 12.0, 0.0, 0.0, {"grain": FINE}],
	"kit_sabre": ["fffdf0", "c2cfda", "5e6c86", "9a3038", 24.0, 0.0, 0.0, {"trait": 5}],
	"shamshir": ["e4fff8", "84d8d0", "2c6a7a", "1f5a66", 21.0, 0.0, 0.0, {"trait": 5, "grain": FINE}],
	"bulat": ["f0f6fa", "8794a4", "2e3444", "7a3a2c", 27.0, 0.0, 0.0, {"trait": 1}],
	"my_pchak": ["f6fbff", "c4d2d8", "2f7a72", "2f7a72", 15.0, 0.0, 0.0, {"grain": FINE}],
	"my_axe": ["f2f6f4", "9aa9b0", "5a4438", "a45a34", 42.0, 6.0, 0.60, {"trait": 4, "grain": CLOD}],
	"my_mace": ["fff0c4", "b8b0a4", "6a4a34", "2f7a72", 40.0, 6.0, 0.62, {"trait": 4, "grain": CLOD}],
	"my_spear": ["f4fbff", "a8c4c4", "2f5a66", "a45a34", 20.0, 0.0, 0.0, {"trait": 5, "grain": FINE}],
	"sickle": ["d8fff6", "6fd8cc", "2f7f86", "a8683a", 19.0, 0.0, 0.0, {"trait": 4, "grain": FINE}],
	"warhammer": ["e6edf4", "8a9cb8", "3e4a6a", "a8683a", 48.0, 5.0, 0.70, {"grain": CLOD}],
	"halberd": ["eef6fa", "8fa6ba", "4d5f86", "b06c3c", 38.0, 7.0, 0.66, {"split": 2.0}],
	"sling": ["f0e0b8", "a88452", "5e4228", "5e4228", 10.0, 0.0, 0.0, {"grain": FINE}],
	# новое (24.12)
	"whip": ["fff0c8", "d08a48", "6a3424", "6a3424", 15.0, 0.0, 0.0, {"grain": FINE}],
	"flail": ["f6e2b4", "a8683c", "4e2c2a", "56627e", 36.0, 6.0, 0.52, {"trait": 4, "grain": CLOD}],
	"twin": ["f4ffff", "7fd8d4", "1f6a74", "1f7f86", 13.0, 0.0, 0.0, {"grain": FINE}],
	"kard": ["fffbe8", "c4ccd4", "a07a34", "efe2c0", 23.0, 0.0, 0.0, {"trait": 5, "grain": FINE}],
	"kisten": ["eef4ff", "7a8cb4", "33415e", "56627e", 30.0, 5.0, 0.58, {"trait": 4}],
	"staff": ["fff2d0", "c08a50", "5e3a26", "2f9fa8", 17.0, 0.0, 0.0, {}],
	"chekan": ["f4fafc", "8ea4bc", "3c4a66", "2fb8a0", 26.0, 0.0, 0.46, {}],
	"claws": ["f4fffa", "a8d8c8", "3a6a5c", "7a4326", 26.0, 0.0, 0.0, {"split": 4.0, "grain": FINE}],
	# новое (26.12)
	"zulfikar": ["fffaf0", "b8c8d8", "4a5a78", "2a5a46", 44.0, 0.0, 0.0, {"split": 2.0, "trait": 5}],
	"chakra": ["f4ffff", "9fd8ea", "2f6a8a", "2f6a8a", 13.0, 0.0, 0.0, {"grain": FINE}],
	"war_fan": ["f0fff8", "7fd8c8", "a83a44", "a83a44", 25.0, 0.0, 0.0, {"split": 5.0, "grain": FINE}],
	# медное (31.12)
	"copper_dagger": ["fff2dc", "e8935a", "7a3020", "7a3020", 13.0, 0.0, 0.0, {"grain": FINE}],
	"copper_sabre": ["fff6e4", "e88a4c", "7a2c1c", "7a2c1c", 26.0, 0.0, 0.0, {"trait": 5}],
	"copper_spear": ["fff2dc", "e09058", "7a3a24", "a45a34", 20.0, 0.0, 0.0, {"trait": 5, "grain": FINE}],
	"copper_mace": ["ffe8c4", "d8743a", "6a2418", "74452c", 40.0, 6.0, 0.62, {"trait": 4, "grain": CLOD}],
	"copper_axe": ["fff0d8", "d87c44", "6a281a", "74452c", 38.0, 6.0, 0.60, {"grain": CLOD}],
	# древнее (31.12)
	"akinak": ["fffbe8", "d8c48a", "6a5430", "8c7444", 15.0, 0.0, 0.0, {"trait": 5, "grain": FINE}],
	"orlat": ["f6fcff", "a8bccc", "44566e", "39485f", 34.0, 0.0, 0.0, {"trait": 5}],
	"mahayra": ["f8fbff", "b4c4cc", "566270", "465260", 32.0, 3.0, 0.30, {"trait": 5}],
	"gurz": ["ffe9b8", "c89a4c", "5e3c20", "4c3020", 44.0, 6.0, 0.64, {"split": 2.0, "grain": CLOD}],
	"baktra": ["fff0cc", "d0a458", "6a4a24", "74452c", 38.0, 6.0, 0.60, {"grain": CLOD}],
	# краденое
	"sabre": ["f4f8fc", "a4b2c4", "52607c", "8a2a34", 25.0, 0.0, 0.0, {}],
	"pchak": ["f4fbff", "b9c8d4", "7a3440", "4a2c34", 14.0, 0.0, 0.0, {}],
	"axe": ["eaf0f4", "93a4b4", "4a566e", "8a5434", 38.0, 6.0, 0.58, {"grain": CLOD}],
	"mace": ["ffeeb0", "e2aa3c", "8a5a24", "74452c", 38.0, 6.0, 0.66, {"grain": CLOD}],
	"spear": ["f4fbff", "c8a070", "7a4a2c", "a8683a", 18.0, 0.0, 0.0, {"grain": FINE}],
	"shield": ["eef6fa", "c04a4c", "6a2834", "74452c", 52.0, 0.0, 0.0, {}],
	# зачарованные
	"blade_pchak": ["fffbe0", "a8dcd0", "245a66", "24406e", 17.0, 0.0, 0.0, {"trait": 2, "gem": "ffd76a"}],
	"blade_sabre": ["fff4c4", "8fcfd0", "1f4a72", "24406e", 29.0, 0.0, 0.0, {"trait": 2, "gem": "ffce54"}],
	"blade_zinda": ["fff0d0", "d8b488", "7a5a3c", "7a5a3c", 24.0, 0.0, 0.0, {}],      # бьёт обухом: не порез, а глухой толчок
	"blade_star": ["f0ecff", "6a6cc8", "24205e", "24406e", 30.0, 0.0, 0.0, {"trait": 3, "gem": "fff6c0"}],
	"boot": ["ffc890", "c87848", "7a4032", "7a4032", 17.0, 0.0, 0.0, {}],
	# чужое: сталь темнее, край тёплый, тень красная — видно, что бьют тебя
	"foe_spear": ["ffe6c4", "c08a5c", "7a2f2c", "8a4a30", 21.0, 0.0, 0.0, {"grain": FINE}],
	"foe_sabre": ["ffe8d0", "a8a4b8", "74303c", "8a2a34", 27.0, 0.0, 0.0, {}],
	"foe_axe": ["ffdcb0", "b8889a", "7a2f2c", "8a4a30", 42.0, 6.0, 0.58, {"grain": CLOD}],
	"foe_flail": ["ffdca0", "b0603c", "6a2430", "56363e", 36.0, 6.0, 0.52, {"trait": 4, "grain": CLOD}],
	"foe_twin": ["ffe8d0", "c89aa0", "74303c", "7a2f2c", 15.0, 0.0, 0.0, {"grain": FINE}],
	"foe_whip": ["ffe0b0", "c86a3c", "6a2430", "6a2430", 15.0, 0.0, 0.0, {"grain": FINE}],
	"foe_mace": ["ffdc90", "c8802c", "7a3422", "74452c", 40.0, 6.0, 0.66, {"grain": CLOD}],
	"foe_shamshir": ["ffe0c0", "b89a8c", "6a2a4a", "5a2a3a", 23.0, 0.0, 0.0, {"trait": 5}],
	"foe_knife": ["ffe8d8", "b8a8b0", "74303c", "5a2a2a", 13.0, 0.0, 0.0, {"grain": FINE}],
	"fist": ["ffd8a8", "d8905c", "8a4a38", "8a4a38", 27.0, 4.0, 0.0, {}],
	"claw": ["fff4e0", "e0c8a8", "8a4a40", "7a5a48", 24.0, 0.0, 0.0, {"split": 3.0, "grain": FINE}],
	# боссы (boss_arcs.gd): кошель на золотой цепи, холодная сабля стражи, рваный клинок атамана, звёзды, вязь эмира и её тень
	"boss_purse": ["fff6c4", "f0b83c", "8a4a1c", "c88a34", 42.0, 7.0, 0.62, {"trait": 4, "grain": CLOD}],
	"boss_hound": ["fff4dc", "a89cc8", "2a2148", "3a2c5a", 40.0, 0.0, 0.0, {"split": 4.0, "grain": FINE}],
	"boss_fang": ["fff8e8", "e8c8a0", "6a2430", "4a1a24", 24.0, 0.0, 0.0, {"split": 3.0, "grain": FINE}],
	"run_hound": ["ffd890", "7a6ca8", "2a2148", "1c1630", 62.0, 0.0, 0.0, {"split": 3.0}],
	"boss_captain": ["fff0d8", "8fa8d4", "34386a", "2a2c4a", 34.0, 0.0, 0.0, {"trait": 5}],
	"boss_ataman": ["ffdcae", "dc5c38", "6a1a2c", "4a1a24", 31.0, 0.0, 0.0, {"split": 2.0, "grain": FINE}],
	"boss_buran": ["fff6dc", "e0a45c", "6a4636", "3a2630", 38.0, 0.0, 0.0, {"split": 3.0, "grain": FINE}],
	"run_buran": ["ffe8b8", "c8884a", "5a3a34", "3a2630", 66.0, 0.0, 0.0, {"split": 3.0, "grain": CLOD}],
	"boss_star": ["fffbe0", "8fa4ff", "2c2a78", "40308a", 30.0, 0.0, 0.0, {"trait": 3, "gem": "fff2b8"}],
	"boss_emir": ["ffe9b0", "7a50b0", "20143c", "1a1030", 37.0, 0.0, 0.0, {"trait": 2, "gem": "ffc94a"}],
	"run_captain": ["fff0d8", "9fb8e4", "4a5490", "2a2c4a", 50.0, 0.0, 0.0, {}],
	"run_ataman": ["ffdcae", "e8683c", "8a2434", "4a1a24", 48.0, 0.0, 0.0, {}],
	"run_emir": ["fff0c0", "7a50b0", "2a1850", "1a1030", 54.0, 0.0, 0.0, {"trait": 2, "gem": "ffc94a"}],
	"boss_shade": ["d0bcff", "5a3f8c", "1c1230", "1c1230", 26.0, 0.0, 0.0, {"split": 3.0, "grain": FINE}],
	"boss_bag": ["fff0c0", "c89a4c", "6a4424", "6a4424", 19.0, 0.0, 0.0, {"grain": CLOD}],
	# рывок дэва и телёнка, огонь джиннов
	"dev_rush": ["fff0c8", "ff9448", "a8341e", "a8341e", 78.0, 0.0, 0.0, {"split": 5.0, "trait": 6, "gem": "ffd070"}],
	"flame": ["fff2c0", "ff9a38", "a02c20", "a02c20", 21.0, 0.0, 0.0, {"trait": 6, "gem": "ffe08a"}],
	"flame_blue": ["f0ffff", "5ac8f4", "1f4a9a", "1f4a9a", 21.0, 0.0, 0.0, {"trait": 6, "gem": "d8fff0"}],
	"knight": ["ffffff", "b4c4dc", "4a5878", "8a2a34", 40.0, 0.0, 0.0, {"trait": 5}],
	"bones": ["f2ffff", "8fd0e4", "2f5f8a", "5a7a8a", 27.0, 0.0, 0.0, {"trait": 6, "gem": "d8fff0"}],
	"gold": ["fffbe0", "ffc83c", "c8641c", "c8641c", 15.0, 0.0, 0.0, {"grain": FINE}],      # золото за любым клинком (glory.gd)
	# хвосты за тем, что летит
	"arrow": ["fff2d8", "c89a64", "7a4a2c", "7a4a2c", 7.0, 0.0, 0.0, {"grain": FINE}],
	"bolt": ["e0fff8", "6fd0c4", "2a6a74", "2a6a74", 9.0, 0.0, 0.0, {"grain": FINE}],
	"stone": ["f0e8d8", "b0a290", "6a5e54", "6a5e54", 12.0, 0.0, 0.0, {"grain": CLOD}],
	"ball": ["fff0c0", "f0a040", "8a3a24", "8a3a24", 10.0, 0.0, 0.0, {}],
	# те же снаряды от супер-удара: втрое толще и длиннее
	"arrow_big": ["fffbe8", "ffc870", "a0522c", "a0522c", 21.0, 0.0, 0.0, {"grain": FINE}],
	"bolt_big": ["f0fffc", "6fe0d4", "1f6a7a", "1f6a7a", 24.0, 0.0, 0.0, {"grain": FINE}],
	"ball_big": ["fff6d0", "ffa83c", "9a3420", "9a3420", 26.0, 0.0, 0.0, {"trait": 6, "gem": "ffe08a"}],
	"throw": ["f4fbff", "a8b8cc", "566680", "566680", 9.0, 0.0, 0.0, {"grain": FINE}],
	"wave": ["fff6e0", "d8ccb4", "8a7c74", "8a7c74", 10.0, 0.0, 0.0, {}],
}
const DUST := {
	"akinak": [0, 0, 2, "ffe6a0"], "orlat": [3, 0, 3, "cfe0ff"], "mahayra": [2, 0, 3, "e8f4ff"], "gurz": [3, 3, 3, "ffcf7a"], "baktra": [3, 2, 3, "ffd890"],
	"copper_dagger": [0, 0, 2, "ffcf8a"], "copper_sabre": [2, 0, 4, "ffcf8a"], "copper_spear": [3, 0, 2, "ffcf8a"], "copper_mace": [2, 2, 6, "ffb060"], "copper_axe": [3, 2, 3, "ffb060"],
	"zulfikar": [4, 2, 4, "ffe0a0"], "war_fan": [2, 0, 3, "9ff0e0"],
	"dagger": [0, 0, 0, ""], "kit_sabre": [2, 0, 0, ""], "shamshir": [1, 0, 4, "8effea"], "bulat": [2, 0, 5, "cfe0ff"], "my_pchak": [0, 0, 3, "7fe0d0"], "my_axe": [3, 3, 0, ""], "my_mace": [2, 2, 4, "ffd890"], "my_spear": [2, 0, 4, "9fe8e0"],
	"sickle": [1, 0, 3, "7ff0dc"], "warhammer": [2, 2, 0, ""], "halberd": [4, 1, 3, "ffc880"], "sabre": [2, 0, 0, ""], "pchak": [0, 0, 3, "ffe6c0"], "axe": [3, 3, 0, ""], "mace": [2, 1, 5, "ffd060"], "spear": [2, 0, 3, "ffe6b8"],
	"shield": [4, 0, 0, ""], "blade_pchak": [0, 0, 5, "ffd76a"], "blade_sabre": [2, 0, 8, "ffce54"], "blade_star": [1, 0, 8, "d8ccff"], "blade_zinda": [2, 0, 0, ""],
	"whip": [0, 0, 3, "ffd28a"], "flail": [4, 3, 2, "ffb060"], "twin": [0, 0, 3, "8ff0ff"], "kard": [0, 0, 3, "ffe6a8"], "kisten": [2, 1, 4, "cfe0ff"], "staff": [3, 0, 0, ""], "chekan": [2, 2, 3, "ffd890"], "claws": [0, 0, 4, "9affc8"], "fist": [2, 1, 0, ""]}
const LONG := {"arrow_big": 170.0, "bolt_big": 180.0, "ball_big": 200.0, "arrow": 84.0, "bolt": 96.0, "stone": 54.0, "ball": 90.0}
static var _names := {}

var list: Array = []                # живые махи: {node, who, off, t, life…}
var free: Array = [[], []]          # листы, что ждут: в сцене под светом и поверх темноты
var home: Node2D = null
var game = null
var off := false
var rune := ""                       # руна, что красит мах вора (rune_arcs.gd)
var turn := 0                       # который удар вора
var rng := RandomNumberGenerator.new()


# ключ оружия по его описанию
static func of(g, w: Dictionary) -> String:
	if _names.is_empty():
		for id: String in g.WEAPONS:
			_names[g.WEAPONS[id]["name"]] = id if LOOK.has(id) else g.Tiers.base(id)
	var id: String = _names.get(w.get("name", ""), "sabre")
	return id if LOOK.has(id) else "sabre"


# удар вора: радиус и раствор берём у самого оружия
func hero(g, w: Dictionary, spin: bool) -> void:
	var h = g.hero
	rune = Arcs.which(g, turn + 1)
	_hero(g, w, spin)
	Glory.trail(g, self, w, spin)
	if rune != "":
		Arcs.sign(g, rune, float(w["range"]))
	rune = ""


func _hero(g, w: Dictionary, spin: bool) -> void:
	var h = g.hero
	if Combos.club_smear(g, self):
		return
	var id := of(g, w)
	var reach := float(w["range"])
	var arc := float(w["arc"])
	var way := 1.0 if cos(h.face) >= -0.01 else -1.0
	turn += 1
	if spin:
		swing(g, h, id, reach, h.face + PI, TAU, 1.0, 0.25)
	elif id == "blade_zinda":
		stab(g, h, id, reach, h.face, 0.2)
	elif not Combos.smear(g, self, id, reach, arc):
		match id:
			"spear", "my_spear", "shield": stab(g, h, id, reach, h.face)
			"kard", "whip": stab(g, h, id, reach, h.face, 0.21 if id == "kard" else 0.16)
			"chekan": chop(g, h, id, reach, h.face, arc)
			"flail", "kisten", "staff": swing(g, h, id, reach, h.face, arc, -way if h.reverse_cut else way, 0.24)
			"twin":
				swing(g, h, id, reach, h.face, arc, -way if h.reverse_cut else way, 0.17)
				if h.streak >= 2:
					swing(g, h, id, reach * 0.84, h.face, arc * 0.9, way if h.reverse_cut else -way, 0.17, 38.0, 0.04)
			"claws": swing(g, h, id, reach, h.face, arc, -way if h.reverse_cut else way, 0.19)
			"warhammer", "mace", "my_mace": chop(g, h, id, reach, h.face, arc)
			"axe", "my_axe":
				if turn % 2 == 1:
					chop(g, h, id, reach, h.face, arc)
				else:
					swing(g, h, id, reach, h.face, arc, way, 0.24)
			"halberd": swing(g, h, id, reach, h.face, arc, way, 0.25)
			"sickle": swing(g, h, id, reach, h.face, arc, -way)
			"dagger":
				swing(g, h, id, reach, h.face, arc, -1.0 if h.combo == 2 else 1.0, 0.18)
				if h.combo == 0 and g.kit == "knife":
					stab(g, h, id, reach, h.face, 0.2)                     # третий удар — выпад
			"pchak", "my_pchak":
				swing(g, h, id, reach, h.face, arc, 1.0, 0.18)
				swing(g, h, id, reach * 0.86, h.face, arc * 0.8, -1.0, 0.18, 34.0, 0.06)      # второй укол следом
			_: swing(g, h, id, reach, h.face, arc, -1.0 if h.reverse_cut else 1.0, 0.18 if id == "blade_pchak" else 0.22)
	_spray(g, h, id, reach, h.face, TAU if spin else arc)


# с дуги срывается своё: пыль с пола, камешки, искры
func _spray(g, h, id: String, reach: float, a: float, arc: float) -> void:
	var q: Array = DUST.get(id, [0, 0, 0, ""])
	var fx = g.fx
	for i in int(q[0]):
		var d := Vector2.from_angle(a + rng.randf_range(-0.5, 0.5) * arc)
		fx.puff(h.pos + d * reach * rng.randf_range(0.7, 0.95), d.orthogonal() * rng.randf_range(20, 60) + Vector2(0, -10), 0.45, fx._dusty(g, h.pos), false)
	if q[1] > 0:
		var d := Vector2.from_angle(a)
		fx.stones(h.pos + d * reach * 0.8, q[1], fx.ground(g, h.pos + d * reach * 0.8), 0.4, d, 1.6)
	for i in int(q[2]):
		var d := Vector2.from_angle(a + rng.randf_range(-0.5, 0.5) * arc)
		fx.embers(h.pos + Vector2(0, -28) + d * reach * rng.randf_range(0.75, 1.0), 1, Color(q[3]), 24.0, 0.5, 14.0, d.orthogonal() * 70.0)


# хвост за снарядом: растёт из ствола или тетивы, не длиннее пути
func streak(g, p: Dictionary) -> void:
	var kind: String = p["kind"]
	if p.has("feat") and p["feat"] != "scatter":
		kind += "_big"
	if not LONG.has(kind):
		return
	_start(g, p, kind, 1, LONG[kind], (p["vel"] as Vector2).angle(), 1.0, 1.0, 0.30, float(p.get("lift", 0.0)), 0.0)
	if not list.is_empty() and list[-1]["who"] is Dictionary and list[-1]["who"].get("vel") == p["vel"]:
		list[-1]["from"] = p["pos"]


# хвост за тем, кто летит или мчится: растёт от места старта. У летящего по дуге в who есть dir
func trail(g, who, kind: String, long: float, dir: Vector2, life: float, up := 0.0) -> void:
	_start(g, who, kind, 6, long, dir.angle(), 1.0, 1.0 if dir.x >= 0.0 else -1.0, life, up, 0.0)
	if not list.is_empty() and is_same(list[-1]["who"], who) and list[-1]["t"] == 0.0:
		list[-1]["from"] = who.pos
		list[-1]["solid"] = maxf(SOLID, life * 0.62)
		list[-1]["way"] = 0.0
		if who is Object:
			# хвост начинается за спиной, а не поверх лица: бегущему вниз тело закрывает след
			list[-1]["back"] = 10.0 + 46.0 * maxf(0.0, dir.y)


# волна от удара: рваное кольцо
func blast(g, at: Vector2, from: float, to: float, col: Color, life: float, wide: float, wait: float) -> void:
	_start(g, {"pos": at}, "wave", 4, maxf(from, to), 0.0, 1.0, 1.0, life, 0.0, wait, col, wide * 2.3, from if from < to else to)


# росчерк в точке удара
func gash(g, at: Vector2, a: float, long: float, wide: float, col: Color, life: float, slip: float, wait: float) -> void:
	_start(g, {"pos": at}, "wave", 5, long, a, 1.0, 1.0, life, 0.0, wait, col, wide * 1.5)
	if not list.is_empty():
		list[-1]["slip"] = Vector2.from_angle(a) * slip


# чем машет стражник или разбойник: то же, что нарисовано у него в руке
static func arm(e) -> String:
	if e.type == "hound":
		return "claw"
	if not e.armed:
		return "fist"
	if e.type == "shield":
		return "mace"
	if e.gang:
		return {"dagger": "knife", "mace": "mace"}.get(e.wid, "shamshir")
	return "spear" if e.type == "guard" and e.wid != "sabre" else "sabre"


# удар стражника. half — половина раствора, в котором он задевает
func foe(g, e, reach: float, half: float) -> void:
	var a: float = (e.atk_dir as Vector2).angle()
	var kind := arm(e)
	if LOOK.has("foe_" + kind):
		kind = "foe_" + kind
	var way := 1.0 if cos(a) >= -0.01 else -1.0
	match form(e):
		"stab": stab(g, e, kind, reach, a)
		"chop": chop(g, e, kind, reach, a, half * 2.0)
		"back": swing(g, e, kind, reach, a, half * 2.0, -way)
		_: swing(g, e, kind, reach, a, half * 2.0, way)
	e.cut += 1


# каким ударом занят сейчас: пока машет, счётчик уже показывает на следующий
static func now(e) -> String:
	var row: Array = TURNS[arm(e)]
	return row[posmod(int(e.cut) - (1 if e.swing > 0.0 else 0), row.size())]


# удары одного бойца идут по очереди и выглядят по-разному: сбоку, обратно, сверху, укол. Урон и зона у всех одни
const TURNS := {"spear": ["stab", "stab", "side"], "sabre": ["side", "back", "chop"], "shamshir": ["side", "back"], "knife": ["stab", "side", "back"], "mace": ["chop", "side"], "fist": ["stab", "side"], "claw": ["side", "back"]}
static func form(e) -> String:
	var row: Array = TURNS[arm(e)]
	return row[int(e.cut) % row.size()]


func _node(g, top: bool) -> Node2D:
	if home != g.world:
		home = g.world
		free = [[], []]
		list = []
	while list.size() >= POOL:
		_drop(0)
	var pile: Array = free[int(top)]
	if not pile.is_empty():
		return pile.pop_back()
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.use_parent_material = false
	var m := ShaderMaterial.new()
	m.shader = load("res://smear.gdshader")
	n.material = m
	n.draw.connect(func():
		var s: float = n.get_meta("size", 0.0)
		n.draw_rect(Rect2(-s, -s, s * 2.0, s * 2.0), n.get_meta("tint", Color.WHITE)))
	(g.world_top if top else g.world).add_child(n)
	return n


func _start(g, who, kind: String, mode: int, reach: float, a: float, span: float, sense: float, life: float, up: float, wait: float, paint := Color(0, 0, 0, 0), wide := 0.0, inner := 0.0) -> void:
	if off or who == null or not g._in_view(who.pos, 60.0):
		return
	game = g
	var top := mode in [4, 5]                 # знак удара светится, оружие лежит под светом
	var n := _node(g, top)
	var q: Array = LOOK.get(kind, LOOK["sabre"])
	if is_same(who, g.hero) and mode in [0, 1, 3, 7] and not kind in ["wave", "boot", "fist", "gold", "shield"]:
		q = g.Svoe.ink(q, g.Mettle.look(g), g.Mettle.card(g))      # крашеный клинок машет своим цветом
	var more: Dictionary = q[7]
	var m: ShaderMaterial = n.material
	for k in 4:
		m.set_shader_parameter(["rim", "body", "deep", "haft"][k], Color(q[k]) if paint.a <= 0.0 else [paint.lightened(0.45), paint, paint.darkened(0.35), paint][k])
	# супер-удары и снаряды вора красит та же руна
	var by := rune
	if by == "" and mode in [0, 1, 3, 7] and not kind in ["wave", "boot", "fist", "gold"] and (is_same(who, g.hero) or who is Dictionary and str(who.get("own", "")) == "hero"):
		by = Arcs.which(g, turn)
	if by != "" and mode in [0, 1, 3, 7]:      # и волна пыли под рубящим ударом тоже в цвет
		var ink := Arcs.tones(by, q)
		for k in 4:
			m.set_shader_parameter(["rim", "body", "deep", "haft"][k], ink[k])
	elif mode in [0, 1, 3, 7] and not kind in ["wave", "boot", "fist", "gold"] and is_same(who, g.hero) and not g.Oils.look(g).is_empty():
		var hue: Color = g.Oils.tone(g)
		for k in 4:
			m.set_shader_parameter(["rim", "body", "deep", "haft"][k], [hue.lightened(0.62), Color(q[1]).lerp(hue, 0.7), hue.darkened(0.45), Color(q[3]).lerp(hue, 0.3)][k])
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("band", float(q[4]) if wide <= 0.0 else maxf(wide, 5.0))
	m.set_shader_parameter("inner", inner)
	m.set_shader_parameter("trait", int(more.get("trait", 0)))
	m.set_shader_parameter("gem", Color(more.get("gem", "ffd76a")))
	m.set_shader_parameter("split", float(more.get("split", 1.0)))
	m.set_shader_parameter("grain", more.get("grain", Vector2(0.22, 0.035)))
	m.set_shader_parameter("mid", a)
	m.set_shader_parameter("span", span)
	m.set_shader_parameter("sense", sense)
	m.set_shader_parameter("segs", float(q[5]) * (span / 2.0 if mode in [0, 3, 7] else 1.0))
	m.set_shader_parameter("head", float(q[6]))
	m.set_shader_parameter("seed", rng.randf_range(0.0, 9.0))
	m.set_shader_parameter("own", is_same(who, g.hero))
	n.set_meta("size", ceilf((reach + 4.0) / PX) * PX)
	list.append({"node": n, "top": top, "who": who, "up": up, "t": -wait, "life": life, "kind": kind, "mode": mode, "reach": reach, "a": a, "span": span})
	_place(list[-1])
	n.queue_redraw()


# дуга вокруг бьющего. sense 1 — по часовой, -1 — обратно
func swing(g, who, kind: String, reach: float, a: float, span: float, sense := 1.0, life := 0.21, up := 28.0, wait := 0.0) -> void:
	_start(g, who, kind, 0, reach, a, minf(span, TAU * 0.98), sense, life, up, wait)


# удар сверху: оружие идёт через голову и падает впереди. Кого заденет сбоку, показывает волна пыли
func chop(g, who, kind: String, reach: float, a: float, span: float, life := 0.24, up := 28.0, lean := 0.0) -> void:
	swing(g, who, "wave", reach, a, span, 1.0, 0.16, 8.0, 0.05)
	_start(g, who, kind, 3, reach, a, 2.5, lean if lean != 0.0 else (1.0 if cos(a) >= 0.0 else -1.0), life, up, 0.0)


# снизу вверх: из-под колена через цель и за голову
func rise(g, who, kind: String, reach: float, a: float, span: float, life := 0.24, up := 28.0, lean := 0.0) -> void:
	swing(g, who, "wave", reach, a, span, 1.0, 0.16, 8.0, 0.05)
	_start(g, who, kind, 7, reach, a, 2.3, lean if lean != 0.0 else (1.0 if cos(a) >= 0.0 else -1.0), life, up, 0.0)


# прямой мах: копьё, нога, щит
func stab(g, who, kind: String, reach: float, a: float, life := 0.19, up := 30.0, wait := 0.0) -> void:
	_start(g, who, kind, 2 if kind in ["shield", "boot", "fist", "blade_zinda"] else 1, reach, a, 1.0, 1.0, life, up, wait)


func _place(q: Dictionary) -> void:
	var n: Node2D = q["node"]
	var m: ShaderMaterial = n.material
	var t: float = q["t"]
	var at: Vector2 = q["who"].pos - Vector2(0, q["up"]) + q.get("slip", Vector2.ZERO) * maxf(t, 0.0)
	if q["who"] is Dictionary and q["who"].has("dir"):
		q["a"] = (q["who"]["dir"] as Vector2).angle()
		m.set_shader_parameter("mid", q["a"])
	if q.has("from"):
		# хвост летит за снарядом и не длиннее его пути
		var path: Vector2 = q["who"].pos - q["from"]
		var long := clampf(q.get("way", path.length()) - float(q.get("back", 0.0)), 6.0, q["reach"])
		m.set_shader_parameter("reach", long)
		at -= Vector2.from_angle(q["a"]) * (long + float(q.get("back", 0.0)))
	n.position = (at / PX).round() * PX
	if game != null:
		m.set_shader_parameter("thief", game.hero.pos + Vector2(0, -34) - n.position)
	n.visible = t >= 0.0
	m.set_shader_parameter("grow", 1.0 if q.has("from") else clampf(0.62 + t / 0.045 * 0.38, 0.62, 1.0))
	# сперва цельная, потом рвётся
	var solid: float = q.get("solid", SOLID)
	m.set_shader_parameter("ph", clampf(t / q["life"], 0.0, 1.0) if q["mode"] in [4, 5] else 0.42 * t / solid if t < solid else 0.42 + 0.58 * (t - solid) / maxf(0.01, float(q["life"]) - solid))


func step(dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var q: Dictionary = list[i]
		q["t"] += dt
		if q.has("solid"):
			# влетел или встал: хвост тут же рвётся
			var here: Vector2 = q["who"].pos
			var gone: float = here.distance_to(q.get("last", here))
			q["way"] += gone
			q["still"] = int(q.get("still", 0)) + 1 if gone < 0.4 else 0
			q["last"] = here
			if q["still"] == 3:
				q["solid"] = minf(q["solid"], q["t"])
				q["life"] = minf(q["life"], q["t"] + 0.16)
		if q["t"] >= q["life"]:
			_drop(i)
		else:
			_place(q)


func clear() -> void:
	while not list.is_empty():
		_drop(0)


func _drop(i: int) -> void:
	var q: Dictionary = list[i]
	q["node"].visible = false
	free[int(q["top"])].append(q["node"])
	list.remove_at(i)


# ---------- дуга, снятая с самой модели ----------
# рядом с полосой движения лежит art/fx/smear_<кто>_<движение>.webp: пять сторон, шесть кадров
const CELL := {
	"irbis_rake":[280,210,50], "ashshah_sunder":[324,260,62], "ashshah_reap":[324,260,62],
	"quill_salvo":[132,110,24], "frostwing_fan":[144,122,22], "gaoler_whip":[212,136,35], "cinder_lash":[142,100,30],
	"dev_lift": [300, 270, 62], "calf_lift": [186, 166, 38], "golem_slam": [270, 250, 76]}
const FRAMES := 6
const SHOW := 0.24                  # столько дуга живёт
static var _sheets := {}


static func sheet(key: String) -> Texture2D:
	if not _sheets.has(key):
		var im: Image = Pix.Hero3D._read("res://art/fx/smear_%s.webp" % key, true)
		_sheets[key] = null if im == null else ImageTexture.create_from_image(im)
	return _sheets[key]


# замах: быстро поднял, долго держит над головой, рухнул. t из dur секунд — кадр полосы "lift"
static func raise(t: float, dur: float) -> int:
	var u := t / dur
	return int(u / 0.30 * 3.0) if u < 0.30 else (3 if u < 0.92 else 4)


# t — сколько прошло с удара
static func baked(c: CanvasItem, kind: String, anim: String, t: float, at: Vector2, look: Vector2) -> void:
	var key := kind + "_" + anim
	if t < 0.0 or t >= SHOW or not Pix.Hero3D.on or not CELL.has(key) or sheet(key) == null:
		return
	var w: int = CELL[key][0]
	var h: int = CELL[key][1]
	var side: Array = Pix.Thief.facing(look)
	var row := ["down", "se", "right", "ne", "up"].find(side[0])
	var to := Rect2(roundf(at.x - w * PX * 0.5), roundf(at.y - (h - int(CELL[key][2]) + 4) * PX), w * PX, h * PX)
	if side[1]:
		to.size.x = -to.size.x
	c.draw_texture_rect_region(sheet(key), to, Rect2(int(t / SHOW * FRAMES) * w, row * h, w, h), Color(1.28, 1.22, 1.12))
