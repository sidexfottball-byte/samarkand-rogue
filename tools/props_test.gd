extends RefCounted
# Предметы из Blender: --scn --only=props_test. Кадры на месте, низ у земли, крышки ходят, вещь бьётся на куски, без картинок рисует код.
const Pix = preload("res://pix.gd")
const Props = preload("res://props.gd")
const Info = preload("res://art/props/info.gd")

static func run(g) -> String:
	var bad := []
	for name: String in Info.ALL:
		var size: Array = Info.ALL[name]
		for f in size[2]:
			var id := name + "~" if name in ["tut", "anar"] else name
			var art := Props._cut(id, f * 2 if name == "divan" else f, 0)
			var map := Props._cut(id, f * 2 if name == "divan" else f, 1)
			if art == null or map == null or art.get_size() != Vector2i(size[0], size[1]) or map.get_size() != art.get_size():
				bad.append("frame_%s_%d" % [name, f])
				continue
			var used := art.get_used_rect()
			# качаются и висят над землёй: бельё, шёлк, поворот дивана; у забора и калитки кадры привязаны к середине клетки; остальное стоит ровно на нижней строке
			if not name in ["puff", "leaf", "pigeon", "fm_fence", "fm_gate"] and (used.end.y < size[1] - (4 if size[2] > 1 else 0) or used.size.x < 4):
				bad.append("foot_%s_%d" % [name, f])
			for x in range(0, size[0], 3):
				for y in range(0, size[1], 3):
					if (art.get_pixel(x, y).a > 0.5) != (map.get_pixel(x, y).a > 0.5) and not "map_" + name in bad:
						bad.append("map_" + name)
	# ширина и точка опоры как у рисунка кодом: предмет не должен разрастись на соседнюю клетку
	for name: String in ["barrel", "hbarrel", "crate", "sack", "urn", "chest", "lampstand", "pillar", "fountain", "tut", "well", "table", "plant"]:
		var now := Props.image(name, 0).get_size()
		Pix.Hero3D.on = false
		var was: Vector2i = Pix.Things.make(name, 0).get_size()
		Pix.Hero3D.on = true
		if absi(now.x - was.x) > 6 or now.y - was.y > 10 or now.y < was.y - 2:
			bad.append("size_%s_%s_%s" % [name, now, was])
	# крышка: закрыта, идёт вверх, блестит, пустеет
	var p := {"taken": false, "kind": "chest", "name": "chest"}
	var way := [Props.lid(p, "chest", 5.0)]
	p["taken"] = true
	for t: float in [5.1, 5.2, 5.4, 6.0, 7.0]:
		way.append(Props.lid(p, "chest", t))
	if way != [0, 1, 2, 4, 4, 5]:
		bad.append("lid_%s" % [way])
	if Props.lid({"taken": true}, "chest", 9.0) != 5: bad.append("lid_old")
	for name: String in ["crate", "barrel", "urn", "plant"]:
		var bits := Props.shards(name)
		if bits.size() < 6: bad.append("shards_%s_%d" % [name, bits.size()])
	# F2: рисунок кодом на месте и возвращается
	Pix.Hero3D.on = false
	if Props.has("chest") or Props.image("chest", 0) != null or Things_size("chest") != Vector2i(38, 30): bad.append("old")
	Pix.Hero3D.on = true
	if not Props.has("chest") or not Props.has("tut~") or not Props.has("coinpile"): bad.append("back")
	return "props ok=%s %s" % [str(bad.is_empty()), bad]

static func Things_size(name: String) -> Vector2i:
	return Pix.Things.make(name, 0).get_size()
