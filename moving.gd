extends RefCounted
# Переезд из прежнего большого логова на свой участок. Старое сохранение читается один раз:
# вся утварь, мебель и грядки ложатся в запас участка (yard.gd, crates) и ставятся там даром,
# а вору с обжитым логовом и без участка первый участок маклер отдаёт без денег.
const Yard := preload("res://yard.gd")
const ALWAYS := {"horn": 1, "anvil": 1, "rack": 1, "armor": 1, "mirror": 1, "master": 1, "stone": 1, "jug": 1}      # стояло в зале у всех
const ROOM := {"kitchen": {"tandir": 1, "larder": 1}, "garden": {"bed": 3}, "pen": {"trough": 1}, "trophy": {"trophy": 4}}


static func put(id: String, n := 1) -> void:
	if n > 0:
		Yard.crates[id] = mini(99, int(Yard.crates.get(id, 0)) + n)


# d: сохранение целиком. Вернёт true, если было что перевозить
static func out(g, d: Dictionary) -> bool:
	if d.get("moved", false) or not (d.get("rooms") is Array or d.get("placed") is Dictionary):
		return false
	var rooms: Array = d.get("rooms", []) if d.get("rooms") is Array else []
	for id in ALWAYS:
		put(id, ALWAYS[id])
	if not g.Guide.own.is_empty():
		put("gifts")
	for r in rooms:
		for id in ROOM.get(String(r), {}):
			put(id, ROOM[String(r)][id])
	# расставленная мебель возвращается в запас, краденая остаётся краденой
	var placed: Dictionary = d["placed"] if d.get("placed") is Dictionary else {}
	for k in placed:
		var id := String(placed[k])
		if not g.FURN.has(id) or not String(k).get_slice(":", 0) in rooms and String(k).get_slice(":", 0) != "living":
			continue
		g.furn_stock[id] = int(g.furn_stock.get(id, 0)) + 1
		if k in d.get("hot_slots", []):
			g.hot_stock[id] = int(g.hot_stock.get(id, 0)) + 1
	for it in (d["decor"] if d.get("decor") is Array else []):
		if it is Dictionary and g.den.DECOR.has(it.get("id", "")):
			put(DECOR_AS.get(it["id"], it["id"]))
	# грядки: что посажено, собрано раньше срока, но не пропало
	for b in (d["beds"] if d.get("beds") is Array else []):
		if b is Dictionary and g.CROPS.has(String(b.get("crop", ""))) and not b.get("rot", false):
			g.pantry.append({"id": String(b["crop"]), "day": g.day_n})
	if Yard.lots.is_empty() and (rooms.size() > 1 or not placed.is_empty()):
		Yard.gift = true
	return true


const DECOR_AS := {"f_kovyor_floor": "kovyor"}
