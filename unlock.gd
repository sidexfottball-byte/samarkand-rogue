extends RefCounted
# Что когда открывается (01.01, договорились с хозяином игры): дерево сразу, камень после менялы, медь с мастерской
# (после атамана), закалка после Регистана, железо и булат после отца. На наковальне и верстаке видно открытое и,
# серым, следующий шаг. Только новой игре: в старом сохранении открыто всё. Проверка: tools/unlock_test.gd
const ORDER := ["stone", "copper", "temper", "iron"]
const OFF := {"stone": "Откроется после менялы", "copper": "Откроется после атамана", "temper": "Откроется после Регистана", "iron": "Откроется после отца"}


static func gated(g) -> bool:
	return g.Chapter.wanted(g) and g.story.has("ch1") and not g.foreign


static func open(g, what: String) -> bool:
	if not gated(g):
		return true
	match what:
		"stone":
			return g.Bosses.beaten.has("bazaar")
		"copper":
			return load("res://nest.gd").has("workshop")
		"temper":
			return g.Bosses.beaten.has("registan")
		"iron":
			return g.Bosses.beaten.has("palace") or String(g.story.get("ending", "")) != ""
	return true


# к какому шагу относится рецепт; "" — есть с самого начала
static func tier(g, r: Dictionary) -> String:
	var id := String(r.get("id", ""))
	if r.has("temper") or r.has("armor"):
		return "temper"
	if id.begins_with("picks"):
		return ""
	if id.begins_with("tool_"):
		return "copper"
	if r.has("make"):
		return {"wood": "", "stone": "stone", "copper": "copper"}.get(g.Tiers.mat(id), "iron")
	return "iron"      # комплекты и железная броня


# почему рецепт пока закрыт; "" — открыт
static func why(g, r: Dictionary) -> String:
	var t := tier(g, r)
	return "" if t == "" or open(g, t) else String(OFF[t])


# строки книги рецептов (bench.gd): открытые как были, следующий шаг в конце с подписью, дальнее не показываем
static func shelf(g, rows: Array) -> Array:
	if not gated(g):
		return rows
	var ahead := ""
	for what in ORDER:
		if not open(g, what):
			ahead = what
			break
	var out := []
	var later := []
	for row: Dictionary in rows:
		var t := tier(g, row["raw"]) if row.has("raw") else ""
		if t == "" or open(g, t):
			out.append(row)
		elif t == ahead:
			row["off"] = OFF[t]
			later.append(row)
	return out + later
