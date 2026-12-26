extends RefCounted
# Руда, уголь и медь: что лежит в сумке между жилой и слитком. Сама плавка в smelt.gd.
# Железо и медь идут одной дорогой: руда → (дроблёная) → чистая → слиток. Каждый шаг по желанию, но прибавляет слитков:
# сырой или дроблёной руды на слиток надо два куска, чистой один; из двух кусков руды выходит три дроблёных.
const F := preload("res://fine.gd")
const ALL := ["ore", "grit", "pure", "ore_cu", "grit_cu", "pure_cu", "copper", "coal"]
const PRICE := {"ore": ["Железная руда", 3], "grit": ["Дроблёная руда", 2], "pure": ["Чистая руда", 6], "ore_cu": ["Медная руда", 4], "grit_cu": ["Дроблёная медная руда", 3], "pure_cu": ["Чистая медная руда", 7], "copper": ["Медь", 13], "coal": ["Древесный уголь", 2]}
const METAL := {"ore": "iron", "grit": "iron", "pure": "iron", "ore_cu": "copper", "grit_cu": "copper", "pure_cu": "copper"}
const NEED := {"ore": 2, "grit": 2, "pure": 1, "ore_cu": 2, "grit_cu": 2, "pure_cu": 1}      # кусков на слиток
const WASHED := {"ore": "pure", "grit": "pure", "ore_cu": "pure_cu", "grit_cu": "pure_cu"}
const GROUND := {"ore": "grit", "ore_cu": "grit_cu"}      # дробят два, выходит три
const PER_COAL := 3          # слитков на один уголь; полена хватает на один


static func is_ore(r: String) -> bool:
	return METAL.has(r)


# сколько топлива уйдёт на n слитков
static func fuel(what: String, n: int) -> int:
	return ceili(n / float(PER_COAL)) if what == "coal" else n


# где взять, если нет
static func where(r: String) -> String:
	match r:
		"ore": return "Железная руда: жилы в подземелье, вход в колодце на старом кладбище"
		"ore_cu": return "Медная руда: зелёные жилы в подземелье под старым кладбищем"
		"grit", "grit_cu": return "Дроблёная руда: раздроби руду прессом, из двух кусков выйдет три"
		"pure", "pure_cu": return "Чистая руда: промой руду в лотке. Лоток делают на верстаке"
		"copper": return "Медь: выплавь из зелёной медной руды или купи у Салима на Базаре"
		"coal": return "Древесный уголь: пережги дерево в горне"
	return ""


# ---------- рисунки 26×26 для сеток и сумки ----------

static func icon(id: String) -> Image:
	var i := F.blank(26, 26)
	var cu: bool = METAL.get(id, "") == "copper"
	var vein := Color("58d0a0") if cu else Color("e07a3c")
	match id:
		"ore", "ore_cu":      # глыба с жилами
			var rock := Color("6c6660") if cu else Color("75645c")
			F.ell(i, 12.5, 15.5, 10, 7.4, F.tone(rock, -0.3))
			F.ell(i, 11.6, 14, 9, 6.4, rock)
			F.ell(i, 9.4, 11.4, 5, 3, F.tone(rock, 0.24))
			for q in [[6, 13, 11, 16], [13, 9, 18, 13], [12, 18, 17, 17]]:
				F.line(i, Vector2(q[0], q[1]), Vector2(q[2], q[3]), 2, vein)
				F.px(i, q[0], q[1], F.tone(vein, 0.5))
				F.px(i, q[0] + 1, q[1], F.tone(vein, 0.5))
		"grit", "grit_cu":      # горка крошки
			for k in 34:
				var row := int(sqrt(k * 1.6))
				var x := 12.5 + (F.h(k, 3, 71) - 0.5) * 2.6 * (row + 1)
				var y := 8.0 + row * 1.9
				var c := vein if k % 4 == 1 else F.tone(Color("7a6a62"), F.h(k, 5, 7) * 0.4 - 0.2)
				F.box(i, int(x) - 1, int(y), 3, 3, F.tone(c, -0.3))
				F.box(i, int(x) - 1, int(y), 2, 2, c)
		"pure", "pure_cu":      # тёмные зёрна с блеском
			var deep := Color("2f6a64") if cu else Color("4a4456")
			for q in [[8, 17, 5], [17, 17, 5], [12, 11, 5], [13, 19, 5]]:
				F.ell(i, q[0], q[1], q[2], q[2] * 0.8, F.tone(deep, -0.35))
				F.ell(i, q[0] - 0.6, q[1] - 1, q[2] - 1, q[2] * 0.62, deep)
				F.box(i, q[0] - 3, q[1] - 3, 3, 1, F.tone(deep, 0.62))
				F.px(i, q[0] + 1, q[1] - 1, Color("9ff0d0") if cu else Color("e4e0f4"))
		"copper":
			for y in 9:
				F.box(i, 5 - y / 3, 9 + y, 16 + (y / 3) * 2, 1, F.tone(Color("d07a3c"), 0.1 - y * 0.05))
			F.box(i, 6, 7, 14, 3, Color("ffc08a"))
			F.box(i, 7, 7, 8, 1, Color("fff0d8"))
			F.box(i, 9, 12, 8, 2, Color("a2552a"))
		"coal":
			for q in [[3, 14, 9, 7], [12, 15, 10, 7], [7, 7, 11, 8]]:
				F.box(i, q[0], q[1], q[2], q[3], Color("26222c"))
				F.box(i, q[0] + 1, q[1], q[2] - 2, 2, Color("6a6474"))
				F.line(i, Vector2(q[0] + 3, q[1] + 2), Vector2(q[0] + 2, q[1] + q[3] - 1), 1, Color("4a4452"))
				F.px(i, q[0] + q[2] - 3, q[1] + 3, Color("8a8496"))
		_:
			return null
	return i


# жила в стене подземелья: медная зелёная (blocks.gd рисует железную)
static func specks(im: Image, cu: bool) -> void:
	for k in 6:
		var at := Vector2(9 + F.h(k, 1, 9) * 20, 9 + F.h(k, 6, 9) * 16)
		F.box(im, int(at.x), int(at.y), 4, 2, Color("2f8f74") if cu else Color("b4562c"))
		F.box(im, int(at.x), int(at.y), 2, 1, Color("9af0c8") if cu else Color("ffb070"))
