extends RefCounted
# Сборка для друга: картинки читаются из .ctex без видеокарты (hero3d._packed) и совпадают с исходными файлами.
#   godot --headless --fixed-fps 60 --path . -- --scn --district=city --only=packed_test
const City := preload("res://tools/city_test.gd")
const Hero3D := preload("res://hero3d.gd")
const DIRS := ["people", "hero", "hero/dress", "arms", "arms/icons", "houses", "stalls", "fx", "mobs", "props", "hold", "wonders"]
const STEP := 4        # из каждой папки каждую четвёртую: все тысячи разбирать долго


static func run(game) -> String:
	City.g = game
	City.bad = []
	var seen := 0
	for d in DIRS:
		var files := Array(DirAccess.get_files_at("res://art/" + d)).filter(func(f): return f.ends_with(".webp") or f.ends_with(".png"))
		for i in range(0, files.size(), STEP):
			var path := "res://art/%s/%s" % [d, files[i]]
			if not FileAccess.file_exists(path + ".import"):
				continue
			var a := Hero3D._packed(path)
			var raw := FileAccess.get_file_as_bytes(path)
			var b := Image.new()
			if path.ends_with(".webp"):
				b.load_webp_from_buffer(raw)
			else:
				b.load_png_from_buffer(raw)
			seen += 1
			if a == null or not _same(a, b):
				City._say("картинка " + path, false, "не читается" if a == null else "другая")
				if City.bad.size() > 5:
					return "packed ok=false bad=%s" % " | ".join(City.bad)
	City._say("есть что сравнивать", seen > 60, str(seen))
	return "packed ok=%s bad=%s" % [City.bad.is_empty(), " | ".join(City.bad)]


# при импорте под прозрачными точками цвет меняют: сравниваем то, что видно
static func _same(a: Image, b: Image) -> bool:
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	if a.get_size() != b.get_size():
		return false
	var x := a.get_data()
	var y := b.get_data()
	for i in range(0, x.size(), 4):
		if x[i + 3] != y[i + 3] or x[i + 3] > 0 and (x[i] != y[i] or x[i + 1] != y[i + 1] or x[i + 2] != y[i + 2]):
			return false
	return true
