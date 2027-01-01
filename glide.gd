extends RefCounted
# Обход угла. Вор идёт прямо и упёрся краем в вещь: сам смещается вбок, как только рядом есть проход.
# Раньше он вставал намертво, и приходилось делать большой шаг в сторону (гиря на Базаре, ключ у бека).

const REACH := 72.0      # дальше проход не ищем: вдоль длинной стены или ряда прилавков не поведёт
const BACK := 14.0       # застрял в ложбинке между двумя вещами: чуть отступает и тогда обходит
const AHEAD := 12.0      # настолько вперёд должно стать свободно
const NEED := 0.5        # прошёл меньше этой доли шага: считаем, что упёрся


# move: (откуда, шаг) -> где окажется; free: (откуда, куда) -> можно ли там стоять
static func go(p: Vector2, d: Vector2, move: Callable, free: Callable) -> Vector2:
	var to: Vector2 = move.call(p, d)
	var far := d.length()
	if far < 0.01:
		return to
	var dir := d / far
	if (to - p).dot(dir) >= far * NEED:
		return to
	var side := dir.orthogonal()
	for back: float in [0.0, BACK]:
		var from := p - dir * back
		if back > 0.0 and not free.call(p, from):
			break
		var open := [true, true]
		var off := 4.0
		while off <= REACH:
			for k in 2:
				if not open[k]:
					continue
				var way: Vector2 = side if k == 0 else -side
				var at := from + way * off
				if not free.call(p, at):
					open[k] = false
				elif free.call(p, at + dir * (AHEAD + back)):
					return move.call(p, (way if back == 0.0 else (way - dir * 0.6).normalized()) * minf(far, off))
			off += 4.0
	return to


# вор в городе и в домах: стены, вещи и края провалов те же, что у обычного шага (game._slide)
static func hero(g, p: Vector2, d: Vector2, r: float) -> Vector2:
	return go(p, d, func(from, step): return g._slide(from, step, r), func(from, at):
		return not g._walled(from, at, r) and g._prop_pen(at, r) <= g._prop_pen(from, r) + 0.001 and (g.parkour.tiles.is_empty() or not g.parkour.at(at)))
