extends RefCounted
# Чудища и животные из Blender (tools/blender/mobs.py). Одна картинка на движение: строки — стороны, столбцы — кадры.
# F2 возвращает прежние рисунки: тогда draw() отвечает «нет», и зовущий рисует по-старому.
const Pix := preload("res://pix.gd")
const DIRS := ["down", "se", "right", "ne", "up"]
# ширина, высота, сколько точек под ногами
const SIZE := {
	"irbis":[268,208,43], "ashshah":[310,226,38], "quill":[110,82,16],
	"frostwing":[122,124,22], "gaoler":[192,122,28], "cinder":[136,74,26],
	"bones": [96, 78, 7], "spark": [62, 72, 6], "calf": [128, 112, 17], "dev": [208, 184, 28], "marid": [116, 136, 8], "golem": [184, 180, 38], "golem_top": [72, 56, 0], "jinn": [104, 124, 6], "hound": [248, 204, 44], "owl": [304, 176, 24], "buran": [296, 196, 34], "zulmat": [336, 256, 44], "captive": [380, 316, 88], "ajdaha": [284, 272, 72], "ajseg": [76, 72, 20], "knight": [264, 232, 44], "arena": [120, 124, 18], "demon": [416, 336, 34], "ajdaha2": [284, 272, 72], "ajseg2": [76, 72, 20],
	"drummer": [96, 78, 7], "bat": [76, 60, 8], "beetle": [72, 60, 8], "ghoul": [96, 84, 10], "spider": [104, 72, 14], "ajina": [84, 88, 8],
	"donkey": [96, 100, 10], "rug": [72, 56, 14], "taz": [40, 44, 6], "horse": [96, 100, 12], "camel": [84, 84, 14], "sheep": [44, 40, 7], "goat": [56, 56, 9], "goatw": [56, 56, 9], "goose": [56, 48, 9], "pheasant": [60, 48, 14], "rabbit": [40, 40, 8], "donkey_f": [96, 100, 18], "horse_f": [96, 100, 18], "camel_f": [100, 96, 20], "donkey_s": [96, 100, 10], "horse_s": [96, 100, 12], "camel_s": [84, 84, 14], "cow": [92, 76, 12], "hen": [32, 32, 6], "cock": [36, 36, 6], "kite": [40, 60, 5]}
static var _strips := {}


static func strip(kind: String, anim: String) -> Texture2D:
	var key := kind + "/" + anim
	if not _strips.has(key):
		var im: Image = Pix.Hero3D._read("res://art/mobs/%s.webp" % key, true)
		_strips[key] = null if im == null else Pix._relief(im, Pix.Hero3D._read("res://art/mobs/%s/n/%s.webp" % [kind, anim], true) if Pix.Hero3D.lit else null)
	return _strips[key]


static func frames(kind: String, anim: String) -> int:
	return strip(kind, anim).get_width() / int(SIZE[kind][0])


# тяжёлые картинки читаем заранее, пока чудище ещё не вышло
static func warm(kind: String) -> void:
	if not DirAccess.dir_exists_absolute("res://art/mobs/" + kind):
		return          # сундук-оборотень нарисован предметом
	for f in DirAccess.get_files_at("res://art/mobs/" + kind):
		strip(kind, f.get_basename().get_basename() if f.ends_with(".import") else f.get_basename())


# at — где стоит; look — куда смотрит; loop — крутить по кругу или застыть на последнем кадре; low — только то, что ниже этой высоты над землёй
static func draw(c: CanvasItem, kind: String, anim: String, f: int, at: Vector2, look := Vector2.DOWN, mod := Color.WHITE, loop := true, k := 1.0, low := -1.0) -> bool:
	if not Pix.Hero3D.on and kind not in ["irbis","ashshah","quill","frostwing","gaoler","cinder"]:
		return false
	var t := strip(kind, anim)
	if t == null:
		return false
	var w: int = SIZE[kind][0]
	var h: int = SIZE[kind][1]
	var n := t.get_width() / w
	var side: Array = Pix.Thief.facing(look) if look != Vector2.ZERO else ["down", false]
	var row := DIRS.find(side[0]) if t.get_height() > h else 0
	var flip: bool = side[1]
	var i := posmod(f, n) if loop else clampi(f, 0, n - 1)
	var s := 1.5 * k
	var r := Rect2(roundf(at.x - w * s * 0.5), roundf(at.y - (h - int(SIZE[kind][2]) + 4) * s), w * s, h * s)
	var cut := 0.0
	if low >= 0.0:
		cut = clampf(roundf((at.y - low - r.position.y) / s), 0.0, h - 1.0)
		r = Rect2(r.position.x, r.position.y + cut * s, r.size.x, r.size.y - cut * s)
	if flip:
		r.size.x = -r.size.x
	c.draw_texture_rect_region(t, r, Rect2(i * w, row * h + cut, w, h - cut), mod)
	return true
