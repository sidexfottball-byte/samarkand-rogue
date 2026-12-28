extends RefCounted
# Что лежит в сундуках подземелья кроме монет: еда, чтобы дольше продержаться, и оружие, которое можно забрать.
# Сундук открылся — вещи легли вокруг него, бери что нужно. Еда кладётся в сумку, а полна сумка — съедается сразу.
const Meals := preload("res://meals.gd")
const TS := 48.0
const WET := ["melon", "grapes"]                                  # и пить
const DRY := ["non", "samsa", "plov", "shashlik", "manty"]
const ARMS := ["pchak", "sabre", "spear", "axe", "mace", "shield", "bow"]
const RARE := ["kard", "twin", "kisten", "chekan", "staff", "whip", "flail", "claws", "zulfikar", "chakra", "throwing", "fire_pot", "blowpipe", "war_fan"]      # с третьего яруса


# rich: 1 обычный сундук, 2 за провалом, 3 клад хозяина логова
static func burst(g, p: Dictionary) -> void:
	var rich: int = p["spill"]
	var at: Vector2 = p["pos"]
	food(g, at, WET[randi() % WET.size()])
	for k in 1 + int(rich > 2):
		food(g, at, DRY[randi() % DRY.size()])
	if rich > 1 or randf() < 0.6:
		arm(g, at, g.deep.floor_n)
	if rich < 3 and randf() < 0.06 and p.get("sort", "chest") == "chest":
		g.runes.drop(g, spot(g, at))      # у хозяина логова за руну свой бросок (deep.gd)
	if rich < 3:
		g.deep.Strata.burst(g, p)          # в разных сундуках разное (strata.gd)


static func food(g, at: Vector2, id: String) -> Dictionary:
	var d: Dictionary = g.GOODS[id]
	var p: Dictionary = g._prop("bag_drop", 0.0, 0.0, [], false, "snack", {"label": d["name"], "food": d["name"], "fill": d["fill"], "meal": id, "spr": d["spr"], "cloth": true, "time": 0.0, "spoil": true})      # на платке: на полу еда не лежит
	p["pos"] = spot(g, at)
	return p


static func arm(g, at: Vector2, deep: int) -> Dictionary:
	var pool := ARMS + RARE if deep >= 3 else ARMS
	var id: String = pool[randi() % pool.size()]
	if deep < 3 and randf() < 0.5 and g.WEAPONS.has("stone_" + id):
		id = "stone_" + id            # железо чаще глубже
	var w: Dictionary = g.WEAPONS[id]
	var p: Dictionary = g._prop("weapon_drop", 0.0, 0.0, [], false, "drop", {"wid": id, "dur": int(w["max"]), "label": w["name"], "time": 0.0, "src": "", "spoil": true})
	p["pos"] = spot(g, at)
	return p


# свободное место на полу рядом: не в яме, не в стене и не на другой вещи
static func spot(g, at: Vector2) -> Vector2:
	for far: float in [50.0, 74.0, 98.0]:
		for a: float in [0.5, 0.2, 0.8, 0.0, 1.0, 1.25, 1.75, 1.5]:
			var q := at + Vector2.from_angle(a * PI) * far
			if g._blocked(q, 12.0) or g._prop_pen(q, 10.0) > 0.0 or g.parkour.at(q) or not g._los(at + Vector2(0, 24), q):
				continue
			if g.props.any(func(p): return p["pos"].distance_to(q) < 36.0 and not p["taken"]):
				continue
			return q
	return g.hero.pos