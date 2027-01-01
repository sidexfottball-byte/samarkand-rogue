extends RefCounted
# Зелёная комната земледелия: сочная трава вместо утоптанной земли, лианы и цветущие кусты по стенам.
# Всё это house_plans.gd впечатывает в картинку дома один раз. Заборы и прочее игрок ставит сам (ferma.gd).
# Картинки лиан и кустов из Blender (tools/blender/farm_props.py).
const F := preload("res://fine.gd")
const Props := preload("res://props.gd")
const GRASS := [Color("4c8a34"), Color("5a9c3a"), Color("68ac42")]
const BLADE := [Color("7cc04a"), Color("94d25a"), Color("3c7230"), Color("b0dc68")]
const BLOOM := [Color("f4f0e0"), Color("f6d452"), Color("f08aa8"), Color("c89ae8")]


# клетка пола 32×32 в картинке дома
static func floor_tile(im: Image, tx: int, ty: int) -> void:
	var x := tx * F.T
	var y := ty * F.T
	for j in 8:
		for i in 8:
			var m := F.sweep((tx * 8 + i) / 11.0, (ty * 8 + j) / 9.0, 211)
			var c: Color = GRASS[0].lerp(GRASS[1], smoothstep(0.0, 0.12, m)).lerp(GRASS[2], smoothstep(0.16, 0.34, m))
			F.box(im, x + i * 4, y + j * 4, 4, 4, F.tone(c, (F.h(tx * 8 + i, ty * 8 + j, 212) - 0.5) * 0.09))
	for k in 42:      # травинки
		var u := x + 1 + int(F.h(x + k, y, 213) * 29)
		var v := y + 3 + int(F.h(x, y + k, 214) * 28)
		var c: Color = BLADE[k % 4]
		F.box(im, u, v - 2, 1, 3, c)
		if k % 3 == 0:
			F.px(im, u + 1, v - 3, F.tone(c, 0.18))
			F.px(im, u - 1, v - 1, F.tone(c, -0.18))
	for k in 2:       # клевер
		if F.h(tx + k, ty, 215) < 0.5:
			var u := x + 4 + int(F.h(tx, ty + k, 216) * 23)
			var v := y + 4 + int(F.h(tx + k, ty, 217) * 23)
			for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
				F.box(im, u + d.x * 2 - 1, v + d.y * 2 - 1, 2, 2, Color("86c858"))
			F.px(im, u, v, Color("2f6428"))
	if F.h(tx, ty, 218) < 0.3:
		var u := x + 5 + int(F.h(tx, ty, 219) * 20)
		var v := y + 6 + int(F.h(tx, ty, 220) * 20)
		var c: Color = BLOOM[(tx * 3 + ty) % 4]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			F.px(im, u + d.x, v + d.y, c)
		F.px(im, u, v, Color("e89a2a"))


static func _stamp(im: Image, name: String, frame: int, at: Vector2i, cut := 0) -> void:
	var art: Image = Props.image(name, frame)
	if art == null:
		return
	var h := art.get_height() if cut == 0 else mini(cut, art.get_height())
	im.blend_rect(art, Rect2i(0, 0, art.get_width(), h), at)


# после стен: лианы свисают с верха, под стеной кусты, по бокам плети. Только комнаты с "green" в wing.gd
static func dress(plan, im: Image) -> void:
	if not Props.has("fm_liana"):
		return
	var n := F.T
	for k in mini(plan.rooms.size(), plan.looks.size()):
		if not plan.looks[k].get("green", false):
			continue
		var r: Array = plan.rooms[k]
		var left: int = r[0] * n
		var right: int = (r[0] + r[2]) * n
		var top: int = r[1] * n
		var i := 0
		for x in range(left, right - 24, 47):
			_stamp(im, "fm_liana", i % 3, Vector2i(mini(x, right - 46), top - 62 - (i % 2) * 2))
			i += 1
		i = 0
		for x in range(left + 10, right - 34, 96):
			_stamp(im, "fm_bush", i % 2, Vector2i(x + (i % 3) * 8, top - 21))
			i += 1
		for side in [[r[0] - 1, left - 30], [r[0] + r[2], right - 16]]:      # боковые стены, мимо проходов
			for y in range(r[1], r[1] + r[3] - 1, 2):
				if not plan.is_floor(side[0], y) and not plan.is_floor(side[0], y + 1):
					_stamp(im, "fm_liana", (y + side[0]) % 3, Vector2i(side[1], y * n - 6), 52)
