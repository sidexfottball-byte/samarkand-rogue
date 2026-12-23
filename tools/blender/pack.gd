extends SceneTree
# Кадры из Blender → art/hero: ужатые картинки и файл с ладонями.
# Одно-два движения проще добавить так: python3 tools/blender/pack_crowd.py hero <папка с кадрами>
# godot --headless --path . -s tools/blender/pack.gd -- <папка с кадрами>
func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	var code := "extends RefCounted\n# Где ладонь в каждом кадре. Пишет tools/blender/pack.gd, руками не править.\nconst HAND := {\n"
	var names := []
	for f in DirAccess.get_files_at(from):
		if f.ends_with(".json"):
			names.append(f.get_basename())
	names.sort()
	for n in names:
		var im := Image.load_from_file(from.path_join(n + ".png"))
		im.convert(Image.FORMAT_RGBA8)
		im.save_png("res://art/hero/%s.png" % n)
		code += "\t\"%s\": %s,\n" % [n, FileAccess.get_file_as_string(from.path_join(n + ".json")).strip_edges()]
	for look in ["doppi", "chapan", "lamellar", "leather"]:
		DirAccess.make_dir_recursive_absolute("res://art/hero/" + look)
		for n in names:
			var im := Image.load_from_file(from.path_join(look).path_join(n + ".png"))
			if im == null: continue
			im.convert(Image.FORMAT_RGBA8)
			im.save_webp("res://art/hero/%s/%s.webp" % [look, n])
	FileAccess.open("res://art/hero/grips.gd", FileAccess.WRITE).store_string(code + "}\n")
	print("packed ", names.size())
	quit()