extends RefCounted
# Вор из Blender: 3D-модель снята в пиксели (tools/blender), здесь кадры достаются из полос.
# Чего в полосах нет (другая одежда, редкие сценки), рисует прежний thief.gd.

const Thief := preload("res://thief.gd")
const Rig := preload("res://rig.gd")
const Grips := preload("res://art/hero/grips.gd")
const DIRS := ["down", "se", "right", "ne", "up"]
const W := 62
const H := 60

const LOOKS := ["chapan", "lamellar", "leather", "doppi"]      # одежда поверх голого вора, шапка последней
static var on := true           # F2 в игре: новый вор или прежний
const SAME := {"walk": ["stride", 3], "run": ["stride", 3], "sneak": ["prowl", 3]}      # короткие походки: каждый третий кадр
static var _strips := {}


# [картинка, ладонь] или пусто, если такого кадра нет
static func frame(style: String, dir: String, anim: String, f: int) -> Array:
	if not on or not style.begins_with("hero"):
		return []
	var looks := style.split("_").slice(1)
	for l in looks:
		if not l in LOOKS:
			return []
	var part := 0
	if anim.begins_with("upper_"):
		part = 1
	elif anim.begins_with("feet_"):
		part = 2
	anim = anim.trim_prefix("upper_").trim_prefix("feet_")
	var smooth := anim.begins_with("smooth_")
	anim = anim.trim_prefix("smooth_")
	if SAME.has(anim):
		f = f % 4 * int(SAME[anim][1])
		anim = SAME[anim][0]
	if not Grips.HAND.has(anim):
		return []
	var hands: Array = Grips.HAND[anim][dir]
	var n := hands.size()
	var i := roundi(f / 24.0 * (n - 1)) if smooth else posmod(f, n)
	var row := part * 5 + DIRS.find(dir)
	var strip := _strip(anim)
	if strip == null or (row + 1) * H > strip.get_height():
		return []
	var art := strip.get_region(Rect2i(i * W, row * H, W, H))
	var hand := Vector2(hands[i][0], hands[i][1])
	for l in LOOKS:
		if l in looks:
			var over := _strip(l + "/" + anim)
			if over == null:
				return []
			_wear(art, over, i * W, row * H)
	if part != 2 and not (dir in ["up", "ne"] and anim in ["sip", "eat", "play"]):
		_hold(art, anim, clampi(int(f / 8.0), 0, 3) if smooth else f, hand)
	return [art, hand]


# нож, отмычка, кошелёк и лепёшка те же, что у прежнего вора
static func _hold(art: Image, anim: String, f: int, hand: Vector2) -> void:
	if not anim in ["takedown", "steal", "pick", "eat", "sip", "play", "dig"]:
		return
	var arm = Rig._pose(anim, f).arm
	if arm != null and arm.get("item", "") != "":
		var painter = Thief.new()
		painter.im = art
		painter.tool(arm.item, anim, Vector2i(hand))


# в полосе одежды только отличия; почти прозрачная точка значит «стереть»
static func _wear(art: Image, over: Image, x0: int, y0: int) -> void:
	for y in H:
		for x in W:
			var c := over.get_pixel(x0 + x, y0 + y)
			if c.a > 0.5:
				art.set_pixel(x, y, c)
			elif c.a > 0.04:
				art.set_pixel(x, y, Color(0, 0, 0, 0))


static func _strip(anim: String) -> Image:
	if not _strips.has(anim):
		var cloth := anim.contains("/")
		var path := "res://art/hero/%s.%s" % [anim, "webp" if cloth else "png"]
		var im: Image = null
		if FileAccess.file_exists(path):
			im = Image.new()
			var raw := FileAccess.get_file_as_bytes(path)
			if cloth:
				im.load_webp_from_buffer(raw)
			else:
				im.load_png_from_buffer(raw)
		elif not ResourceLoader.exists(path):
			return null
		else:
			im = (load(path) as Texture2D).get_image()      # в собранной игре лежит только импорт
		im.convert(Image.FORMAT_RGBA8)
		_strips[anim] = im
	return _strips[anim]


# сменить вора на лету: забываем нарисованные кадры
static func toggle(texs: Dictionary, grips: Dictionary) -> void:
	on = not on
	for k in texs.keys():
		if String(k).begins_with("fine:rig:hero"):
			texs.erase(k)
			grips.erase(k)