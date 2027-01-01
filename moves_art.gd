extends RefCounted
# Расписание боевых приёмов (art/moves/data.json, пишет tools/moveset/bake.py): кто где стоит в каждом кадре.
# Отсюда берут кадры hero3d.gd, moves.gd и окно станции.
const PATH := "res://art/moves/data.json"
static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var d = null
		if FileAccess.file_exists(PATH):
			d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		elif ResourceLoader.exists(PATH):
			d = (load(PATH) as JSON).data      # в собранной игре
		_data = d if d is Dictionary else {"moves": {}, "hands": {}, "foes": {}}
	return _data


static func move(id: String) -> Dictionary:
	return data()["moves"].get(id, {})


# ладони вора по сторонам, как в art/hero/grips.gd
static func hands(anim: String) -> Dictionary:
	return data()["hands"].get(anim, {})


# сколько кадров в полосе стражника
static func foe_frames(anim: String) -> int:
	return int(data()["foes"].get(anim, 0))
