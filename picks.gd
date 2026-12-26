extends RefCounted
# Отмычки (26.12): расходник. Без отмычки сундук не вскрыть, вскрыл или сломал — одной меньше.
# Куют у наковальни (железо и дерево, выходит три), покупают у гильдии, скупщика и Джуры-уста.
# Набор можно улучшить дважды: стальные служат на два замка и берут на штырь меньше, мастерские на три.
const START := 5
const MADE := 3
const TOP := 2
const NAMES := ["простые", "стальные", "мастерские"]
const UP := [
	{"id": "picks_up", "iron": 3, "stone": 1, "plan": ["iii", ".s.", "..."], "name": "Стальные отмычки", "tip": "Одна на два замка, на штырь меньше"},
	{"id": "picks_up", "iron": 5, "stone": 2, "plan": ["iii", "sis", ".i."], "name": "Мастерские отмычки", "tip": "Одна на три замка, зелёная полоса шире"},
]
const ROWS := ["..####....", ".#....#...", ".#....#...", "..####....", "....#.....", "....#.....", "....#.....", "....#.....", "....#..#..", "....####.."]


# на уроке и в старых районах без города отмычка бесконечная
static func endless(g) -> bool:
	return g.town == null and (g.lvl == null or g.lvl.key != "deep") and g.streets.place == "street"


static func ready(g) -> bool:
	return endless(g) or g.Yard.picks > 0


static func none(g) -> void:
	g._say("Нет отмычек. Скуй на наковальне или купи.", 3.0)
	g._sfx("scrape", null, -8.0)


static func level(g) -> int:
	return clampi(int(g.Yard.pick_lv), 0, TOP)


static func pins(g, n: int) -> int:
	return maxi(1, n - int(level(g) > 0))


static func wide(g) -> float:
	return 0.02 * int(level(g) > 1)


# замок открыт: отмычка стёрлась
static func used(g) -> void:
	if endless(g):
		return
	g.Yard.pick_wear += 1
	if g.Yard.pick_wear > level(g):
		lose(g)


# сломалась или стёрлась
static func lose(g) -> void:
	if endless(g):
		return
	g.Yard.pick_wear = 0
	g.Yard.picks = maxi(0, g.Yard.picks - 1)
	g._float("Отмычек: %d" % g.Yard.picks, g.hero.pos + Vector2(-50, -126), Color("9fe0ff") if g.Yard.picks > 0 else Color("ff9a8a"))


# что предложить у наковальни
static func todo(g) -> Array:
	var out := [{"id": "picks", "iron": 1, "wood": 1, "plan": ["iw.", "...", "..."], "name": "Отмычки, %d шт." % MADE, "tip": "Без отмычки сундук не вскрыть. Сейчас: %d" % g.Yard.picks, "make": true}]
	if level(g) < TOP:
		var r: Dictionary = UP[level(g)].duplicate(true)
		r["make"] = true
		out.append(r)
	return out


static func icon(c: CanvasItem, mid: Vector2, s: float, lv := 0) -> void:
	var col: Color = [Color("c2ccd8"), Color("8fd4ff"), Color("ffd46a")][clampi(lv, 0, TOP)]
	var o := (mid - Vector2(5, 5) * s).round()
	for pass_ in 2:
		for y in ROWS.size():
			for x in 10:
				if ROWS[y][x] == "#":
					c.draw_rect(Rect2(o + Vector2(x, y) * s + (Vector2(s, s) * 0.5 if pass_ == 0 else Vector2.ZERO), Vector2(s, s)), Color("15101f") if pass_ == 0 else (col if y > 2 else col.darkened(0.25)))
