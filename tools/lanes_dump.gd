extends RefCounted
# Полы всех мест в файл для tools/lanes.py: --scn --only=lanes_dump пишет user://places.json

static func run(g) -> String:
	var out := {}
	var Town = load("res://town.gd")
	for row in Town.GRID:
		for id in row:
			var d: Dictionary = g.lvl.map_of(id)
			out[id] = {"rooms": d["rooms"], "halls": d["halls"], "links": d.get("links", Town.LINKS.get(id, []))}
	var f := FileAccess.open("user://places.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	return ProjectSettings.globalize_path("user://places.json")
