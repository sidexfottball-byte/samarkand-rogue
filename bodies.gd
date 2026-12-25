extends RefCounted
# Поверженного можно обыскать (E) и утащить (F), кто бы он ни был: стражник, прохожий, торговец.
# Форму стражника снимают следующим нажатием, а снять её с себя можно в сумке: клик по ячейке «Корпус».
const SLOTS := {"body": Rect2(190, 333, 88, 88), "head": Rect2(190, 230, 88, 88)}
const PLAIN := ["uniform", "chapan"]      # броню надевают и снимают в логове: у неё свои сердца

static var under := ""       # что было надето под формой


static func near(g) -> Dictionary:
	if g.hero_drag != null:
		return {}
	for e in g.enemies:
		if e.dead and not e.searched and not e.straw and e.type != "hound" and e.boss == "" and not e.job.has("brain") and e.pos.distance_to(g.hero.pos) < 70.0:
			return {"type": "use", "label": "Обыскать    F  тащить", "obj": {"use": _search, "m": e, "pos": e.pos}}
	return {}


static func _search(g, p: Dictionary) -> void:
	var e = p["m"]
	if e.searched:
		return
	e.searched = true
	g._noise(g.hero.pos, 0.8 * g._quiet_k(), true)
	var at: Vector2 = g.hero.pos + Vector2(-40, -90)
	if e.robbed:      # кошелёк вытащили ещё раньше
		g._float("Пусто", at, Color("c9b9a0"))
		return
	e.robbed = true
	var gain: int = {"merchant": 12, "citizen": 4}.get(e.type, 7) + randi() % 9
	g.hero.coins += gain
	g._sfx("coin", null, -2.0)
	g._float("+%d" % gain, at, Color("f4d03f"))
	if randf() < 0.3:
		g.hero.treats += 1
		g._float("Лепёшка", at + Vector2(0, -24), Color("7ee0a0"))


# ---------- снять с себя ----------

static func dressed(g) -> void:
	if g.worn["body"] != "uniform":
		under = g.worn["body"]


# клик в сумке по ячейке одежды; true — клик пошёл в дело
static func click(g, mouse: Vector2) -> bool:
	for slot: String in SLOTS:
		if SLOTS[slot].has_point(mouse):
			return swap(g, slot)
	return false


static func can(g, slot: String) -> String:
	var on: String = g.worn[slot]
	if on != "":
		return "снять" if slot == "head" or on in PLAIN else ""
	return "надеть" if slot == "body" and _has_uniform(g) else ""


# чужая одежда при воре
static func _has_uniform(g) -> bool:
	return "uniform" in g.hero.new_clothes or "uniform" in g.clothes_own and not g._stash_has("cloth", "uniform")


static func swap(g, slot: String) -> bool:
	match can(g, slot):
		"снять":
			var was: String = g.worn[slot]
			g.worn[slot] = under if was == "uniform" and (under in g.clothes_own or under in g.hero.new_clothes) else ""
			under = ""
		"надеть":
			g.worn[slot] = "uniform"
		_:
			return false
	g._sfx("rustle", null, -2.0)
	return true


static func draw(g, bag, c) -> void:
	for slot: String in SLOTS:
		var word := can(g, slot)
		if word != "":
			var box: Rect2 = SLOTS[slot]
			var hot: bool = box.has_point(g.get_viewport().get_mouse_position())
			bag._inv_label(c, Vector2(box.position.x, box.end.y + 22), word, 13, Color("7ee0d0") if hot else Color("d8b878"), 88.0, HORIZONTAL_ALIGNMENT_CENTER)
