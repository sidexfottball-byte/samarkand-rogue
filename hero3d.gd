extends RefCounted
# Люди из Blender: 3D-модели сняты в пиксели (tools/blender), здесь кадры достаются из полос.
# Вор лежит в art/hero, жители, стража и дети в art/people. Чего в полосах нет, рисует прежний thief.gd.

const Thief := preload("res://thief.gd")
const Rig := preload("res://rig.gd")
const Grips := preload("res://art/hero/grips.gd")
const Tips := preload("res://art/hero/tips.gd")
const Palms := preload("res://art/hero/palms.gd")
const Suits := preload("res://suits.gd")
const Plain := preload("res://plain.gd")
const Towel := preload("res://towel.gd")          # полотенце в бане
const MovesArt := preload("res://moves_art.gd")
const Crowd := preload("res://art/people/grips.gd")
const DIRS := ["down", "se", "right", "ne", "up"]
const W := 62
const H := 60

const LOOKS := ["patch", "chapan", "lamellar", "leather", "mail", "heavy", "black", "spike", "mirror", "dev", "pocket", "felt", "postin", "doppi", "turban", "wrap"]      # одежда поверх голого вора, шапка последней
const DRESSES := ["rags", "night", "guest", "noble", "emir", "farmer", "water", "trader", "dervish", "bath", "linered", "lineblue", "linegold"]      # строки таблиц art/hero/dress; последние четыре красит tools/plain_dye.py
static var lit := true          # живой свет на людях (people.gdshader)
static var on := true           # F2 в игре: люди из Blender или прежние
const SAME := {"walk": ["stride", 3], "run": ["stride", 3], "sneak": ["prowl", 3]}      # короткие походки: каждый третий кадр
const FLIPS := ["somersault", "wallflip", "wallup", "plunge", "tumble", "roll", "die"]      # тут вор вверх ногами
static var _strips := {}
const WALKS := {"idle": ["breathe", 8], "walk": ["stride", 3], "run": ["dash", 3], "sneak": ["prowl", 3]}
const SPAN := {"breathe": 16}  # у жителей дыхание снято через кадр
# чужая одежда снята не во всех ударах: чего нет, то бьёт самым похожим движением
const LIKE := {"chop": "crush", "smash": "crush", "plunge": "crush", "rake": "crush", "heave": "return_cut", "rise": "return_cut", "rake_up": "return_cut", "twin_l": "return_cut", "butt": "return_cut",
	"twin_r": "slash", "twin_x": "slash", "twirl": "slash", "rip": "slash", "low": "sweep", "poke": "stab", "tear": "stab", "drive": "stab", "wheel": "pivot", "whirl": "pivot",
	"bow_low": "drawbow", "gun_low": "loose", "hip": "blast", "lob": "throw", "port": "loose", "port_low": "loose", "mount": "brace", "spur": "brace", "cling": "brace", "dangle": "climb", "gouge": "stab", "tailgrab": "climb", "tailclimb": "climb", "tailhug": "climb", "tailtop": "brace"}
const KEEP := 90               # столько полос жителей держим развёрнутыми, остальные перечитаем
static var _crowd := {}


# [картинка, ладонь] или пусто, если такого кадра нет
static func frame(style: String, dir: String, anim: String, f: int) -> Array:
	if not on:
		return []
	if Crowd.HAND.has(style):
		return _citizen(style, dir, anim, f)
	if not style.begins_with("hero"):
		return []
	var looks := style.split("_").slice(1)
	var dress := style.get_slice("_", 0).get_slice("@", 1) if "@" in style else ""      # чьи ткани
	var torch := "torch" in looks            # факел в левой руке: отдельный слой поверх одежды
	if torch:
		looks.remove_at(looks.find("torch"))
	for l in looks:
		if not l in LOOKS:
			return []
	var part := 0
	if anim.begins_with("upper_"):
		part = 1
	elif anim.begins_with("feet_"):
		part = 2
	elif anim.begins_with("arms_"):      # одни руки, поверх того, кого держит (hush.gd): лежат во второй полосе
		part = 1
	anim = anim.trim_prefix("upper_").trim_prefix("feet_").trim_prefix("arms_")
	var smooth := anim.begins_with("smooth_")
	anim = anim.trim_prefix("smooth_")
	var empty := anim.ends_with("_bare")      # то же движение, но без вещи в кулаке (махалля: ножа нет)
	anim = anim.trim_suffix("_bare")
	if SAME.has(anim):
		f = f % 4 * int(SAME[anim][1])
		anim = SAME[anim][0]
	var held: Dictionary = Grips.HAND[anim] if Grips.HAND.has(anim) else MovesArt.hands(anim)      # боевые приёмы: moves.gd
	if held.is_empty():
		return []
	var hands: Array = held[dir]
	var n := hands.size()
	var i := roundi(f / 24.0 * (n - 1)) if smooth else posmod(f, n)
	var row := part * 5 + DIRS.find(dir)
	var strip := _strip(anim)
	if strip == null or (row + 1) * H > strip.get_height():
		return []
	var art := strip.get_region(Rect2i(i * W, row * H, W, H))
	var hand := Vector2(hands[i][0], hands[i][1])
	_dye(art, dress, "base")
	for l in looks:
		if Suits.base(l) != l:
			Suits.legs(art, strip, i * W, row * H, l, anim in FLIPS)
	for l in LOOKS:
		if l in looks:
			var b := Suits.base(l)
			var over := _strip(b + "/" + anim)
			if over == null:
				return []
			_wear(art, over, i * W, row * H, dress if b == l else "", l)
			if b != l:
				Suits.paint(art, over, i * W, row * H, l, dir, part)
	var hot := _torch(looks) + "/" + anim if torch and part != 2 and Tips.TIP.has(anim) else ""
	if hot != "":
		var over := _strip(hot)
		if over != null:
			_wear(art, over, i * W, row * H, dress, "chapan" if "chapan" in looks else "base")
			for l in looks:
				if Suits.base(l) != l:
					Suits.paint(art, over, i * W, row * H, l, dir, 2)      # рукав с факелом той же краски
	if dress == "bath":
		Towel.paint(art, strip, i * W, row * H, dir, part)
	if Plain.KINDS.has(dress) or Plain.LINE.INKS.has(dress):
		if dress == "dervish" and "turban" in looks:
			Plain.unplume(art, _strip("turban/" + anim), i * W, row * H)
		Plain.paint(art, strip, i * W, row * H, dress, dir, part, _strip("chapan/" + anim) if "chapan" in looks else null, anim in FLIPS)
	var map := _map(anim, i * W, row * H, looks, hot)
	if part != 2 and not empty and not (dir in ["up", "ne"] and anim in ["sip", "eat", "play"]):
		_hold(art, anim, clampi(int(f / 8.0), 0, 3) if smooth else f, hand, map)
	return [art, hand, map]


# куда повёрнута каждая точка кадра (для people.gdshader) или null, если карты не сняты
static func _map(anim: String, x: int, y: int, looks: Array, hot := "") -> Image:
	if not lit:
		return null
	var strip := _strip("n/" + anim)
	if strip == null:
		return null
	var map := strip.get_region(Rect2i(x, y, W, H))
	for l in LOOKS:
		if l in looks:
			var over := _strip("n/" + Suits.base(l) + "/" + anim)
			if over != null:
				_wear(map, over, x, y)
	if hot != "":
		var arm_ := _strip("n/" + hot)
		if arm_ != null:
			_wear(map, arm_, x, y)
	return map


# рукав у каждой одежды свой, поэтому и слой с факелом свой
static func _torch(looks: Array) -> String:
	for l in looks:
		if Suits.base(l) in ["chapan", "lamellar", "leather"]:
			return Suits.base(l) + "_torch"
	return "torch"


# где фитиль в этом кадре, или null, если с факелом такого не снято
static func tip(style: String, dir: String, anim: String, f: int):
	if not on or not style.ends_with("_torch"):
		return null
	anim = anim.trim_prefix("upper_").trim_prefix("feet_")
	var smooth := anim.begins_with("smooth_")
	anim = anim.trim_prefix("smooth_")
	if SAME.has(anim):
		f = f % 4 * int(SAME[anim][1])
		anim = SAME[anim][0]
	if not Tips.TIP.has(anim):
		return null
	var list: Array = Tips.TIP[anim][dir]
	var i := roundi(f / 24.0 * (list.size() - 1)) if smooth else posmod(f, list.size())
	return Vector2(list[i][0], list[i][1])


# левая ладонь вора в этом кадре: [x, y, что ближе к нам, чем грудь: 1 левая, 2 правая] или пусто
static func palm(dir: String, anim: String, f: int) -> Array:
	anim = anim.trim_prefix("upper_").trim_prefix("feet_")
	var smooth := anim.begins_with("smooth_")
	anim = anim.trim_prefix("smooth_")
	if SAME.has(anim):
		f = f % 4 * int(SAME[anim][1])
		anim = SAME[anim][0]
	if not on or not Palms.LEFT.has(anim):
		return []
	var all: PackedByteArray = Palms.LEFT[anim]
	var n := all.size() / 15
	var i := (DIRS.find(dir) * n + (roundi(f / 24.0 * (n - 1)) if smooth else posmod(f, n))) * 3
	return [all[i], all[i + 1], all[i + 2]]


# житель, стражник, ребёнок: [картинка, ладонь] или пусто
static func _citizen(who: String, dir: String, anim: String, f: int) -> Array:
	var part := 0
	if anim.begins_with("upper_"):
		part = 1
	elif anim.begins_with("feet_"):
		part = 2
	elif anim.begins_with("arms_"):      # одни руки, поверх того, кого держит (hush.gd): лежат во второй полосе
		part = 1
	anim = anim.trim_prefix("upper_").trim_prefix("feet_").trim_prefix("arms_")
	var smooth := anim.begins_with("smooth_")
	anim = anim.trim_prefix("smooth_")
	if anim.begins_with("mv_"):
		return _in_move(who, dir, anim, f)
	var step: String = WALKS[anim][0] if WALKS.has(anim) else anim
	if who in ["watch", "archer", "shield", "captain"] and not Crowd.HAND[who].has(step) and Crowd.HAND["guard"].has(step):
		who = "guard"         # такого движения этому стражу не сняли: берём у пешего
	var moves: Dictionary = Crowd.HAND[who]
	if WALKS.has(anim):
		f = f % 4 * int(WALKS[anim][1])
		anim = WALKS[anim][0]
	if not moves.has(anim) and who.begins_with("as_"):
		anim = LIKE.get(anim, anim)
	if not moves.has(anim):
		return []
	var row := maxi(0, DIRS.find(dir))
	var hands: PackedByteArray = moves[anim]
	var n := hands.size() / 10
	var span: int = SPAN.get(anim, n)
	var i := roundi(f / 24.0 * (n - 1)) if smooth else posmod(f, span) * n / span
	var strip := _people_strip(who + "/" + anim)
	if strip == null or ((part * 5 + row) + 1) * H > strip.get_height():
		return []
	var art := strip.get_region(Rect2i(i * W, (part * 5 + row) * H, W, H))
	var hand := Vector2(hands[(row * n + i) * 2], hands[(row * n + i) * 2 + 1])
	var map: Image = null
	if lit:
		var turned := _people_strip(who + "/n/" + anim)
		if turned != null and turned.get_height() == strip.get_height():
			map = turned.get_region(Rect2i(i * W, (part * 5 + row) * H, W, H))
	if part != 2 and not (dir in ["up", "ne"] and anim in ["sip", "eat", "play"]):
		_hold(art, anim, clampi(int(f / 8.0), 0, 3) if smooth else f, hand, map)
	return [art, hand, map]


# стражник внутри боевого приёма: полоса из пяти сторон
static func _in_move(who: String, dir: String, anim: String, f: int) -> Array:
	var n := MovesArt.foe_frames(anim)
	var strip := _people_strip(who + "/" + anim) if n > 0 else null
	if strip == null:
		return []
	var cut := Rect2i(posmod(f, n) * W, maxi(0, DIRS.find(dir)) * H, W, H)
	var map: Image = null
	if lit:
		var turned := _people_strip(who + "/n/" + anim)
		if turned != null and turned.get_height() == strip.get_height():
			map = turned.get_region(cut)
	return [strip.get_region(cut), Vector2(31, 40), map]


static func _people_strip(key: String) -> Image:
	if _crowd.has(key):
		var was: Image = _crowd[key]
		_crowd.erase(key)          # недавно нужные стоят в конце
		_crowd[key] = was
		return was
	if _coming.has(key):          # уже читается в стороне: дождаться быстрее, чем читать заново
		WorkerThreadPool.wait_for_task_completion(_coming[key])
		_coming.erase(key)
		_keep(key, _come(key))
	else:
		_keep(key, _read("res://art/people/%s.webp" % key, true))
	return _crowd[key]


static func _keep(key: String, im: Image) -> void:
	if _crowd.size() >= KEEP:
		_crowd.erase(_crowd.keys()[0])
	_crowd[key] = im


# человек подходит к кадру: его полосы читаются в стороне, чтобы на входе в толпу кадр не вздрагивал
static var _coming := {}           # полоса → работа
static var _came := {}
static var _warmed := {}
static var _lock := Mutex.new()
static func _come(key: String) -> Image:
	_lock.lock()
	var im: Image = _came.get(key)
	_came.erase(key)
	_lock.unlock()
	return im


static func warm(who: String, moves: Array) -> void:
	for key: String in _coming.keys():
		if WorkerThreadPool.is_task_completed(_coming[key]):
			WorkerThreadPool.wait_for_task_completion(_coming[key])
			_coming.erase(key)
			_keep(key, _come(key))
	if not on or not Crowd.HAND.has(who):
		return
	for m: String in moves:
		if not Crowd.HAND[who].has(m):
			continue
		for key: String in ([who + "/" + m, who + "/n/" + m] if lit else [who + "/" + m]):
			if _warmed.has(key) or _coming.size() >= 2:      # один раз за игру: дальше кадры уже нарисованы, а перечитывать по кругу дороже
				continue
			_warmed[key] = true
			if _crowd.has(key):
				continue
			_coming[key] = WorkerThreadPool.add_task(func():
				var im := _read("res://art/people/%s.webp" % key, true)
				_lock.lock()
				_came[key] = im
				_lock.unlock())


# нож, отмычка, кошелёк и лепёшка те же, что у прежнего вора
static func _hold(art: Image, anim: String, f: int, hand: Vector2, map: Image = null) -> void:
	if not anim in ["takedown", "steal", "pick", "eat", "sip", "play", "dig", "hush_gag"]:
		return
	var arm = Rig._pose(anim, f).arm
	if arm != null and arm.get("item", "") != "":
		var painter = Thief.new()
		painter.im = art
		var bare: Image = null if map == null else art.duplicate()
		painter.tool(arm.item, anim, Vector2i(hand))
		if map != null:
			for y in H:
				for x in W:
					if art.get_pixel(x, y) != bare.get_pixel(x, y):
						map.set_pixel(x, y, Color(0.5, 0.5, 0.0, 1.0))      # вещь поверх тела света не меняет


# в полосе одежды только отличия; почти прозрачная точка значит «стереть»
# таблица красок: столбец — цвет на полосе, строка — наряд (tools/blender/dress.py)
static var _dyes := {}
static func _inks(dress: String, layer: String) -> Dictionary:
	if dress == "" or layer in ["lamellar", "leather"]:
		return {}
	var key := dress + "/" + layer
	if not _dyes.has(key):
		var inks := {}
		var im := _read("res://art/hero/dress/%s.png" % layer, false)
		var row := DRESSES.find(dress) + 1
		if im != null and row > 0:
			for x in im.get_width():
				inks[im.get_pixel(x, 0).to_rgba32()] = im.get_pixel(x, row)
		_dyes[key] = inks
	return _dyes[key]


static func _dye(art: Image, dress: String, layer: String) -> void:
	var inks := _inks(dress, layer)
	if inks.is_empty():
		return
	for y in H:
		for x in W:
			var c := art.get_pixel(x, y)
			if c.a > 0.5:
				art.set_pixel(x, y, inks.get(c.to_rgba32(), c))


static func _wear(art: Image, over: Image, x0: int, y0: int, dress := "", layer := "") -> void:
	var inks := _inks(dress, layer)
	for y in H:
		for x in W:
			var c := over.get_pixel(x0 + x, y0 + y)
			if c.a > 0.5:
				art.set_pixel(x, y, inks.get(c.to_rgba32(), c) if not inks.is_empty() else c)
			elif c.a > 0.04:
				art.set_pixel(x, y, Color(0, 0, 0, 0))


static func _strip(anim: String) -> Image:
	if not _strips.has(anim):
		var cloth := anim.contains("/")          # одежда и карты света лежат в webp
		var im := _read("res://art/hero/%s.%s" % [anim, "webp" if cloth else "png"], cloth)
		if im == null:
			return null
		_strips[anim] = im
	return _strips[anim]


# оружие из Blender: полоса из 33 поворотов, сверху цвет, снизу карта света; null — такого нет
const TURNS := 33
static func arm(name: String) -> Image:
	if not on and not name in FRESH:
		return null
	var key := "arm/" + name
	if not _strips.has(key):
		_strips[key] = _read("res://art/arms/%s.webp" % name, true)
	return _strips[key]


# то же оружие лёжа: сумка, прилавок, земля
static func icon(name: String) -> Image:
	return _read("res://art/arms/icons/%s.webp" % name, true) if on and name in ICONS or name in FRESH else null
const FRESH := ["whip", "flail", "flail_bar", "twin", "kard", "kisten", "kisten_ball", "staff", "chekan", "claws", "zulfikar", "chakra", "throwing", "fire_pot", "blowpipe", "war_fan", "akinak", "orlat", "mahayra", "gurz", "baktra"]      # этих до Blender не было: рисунок один и для F2


const BUILT := ["gur_dome", "bibi_portal", "star_tower", "old_dome", "kiln", "balahana", "clay_hill"]      # большие здания (tools/blender/wonders.py)
const ICONS := ["dagger", "pchak", "sword", "shamshir", "spear", "mace", "axe", "bow", "crossbow", "matchlock", "scatter", "halberd", "warhammer", "sickle", "sling", "shield", "bl_pchak", "bl_sabre", "bl_star", "whip", "flail", "twin", "kard", "kisten", "staff", "chekan", "claws", "zulfikar", "chakra", "throwing", "fire_pot", "blowpipe", "war_fan"]
static func _read(path: String, webp: bool) -> Image:
	var im: Image = null
	if FileAccess.file_exists(path):
		im = Image.new()
		var raw := FileAccess.get_file_as_bytes(path)
		if webp:
			im.load_webp_from_buffer(raw)
		else:
			im.load_png_from_buffer(raw)
	elif not ResourceLoader.exists(path):
		return null
	else:
		im = _packed(path)      # в собранной игре лежит только импорт
		if im == null:
			im = (load(path) as Texture2D).get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im


# Картинку из сборки достаём сами из .ctex, без видеокарты: _read зовут и из фоновых потоков, а get_image() оттуда
# ждёт главный поток, который сам ждёт этот поток, — и игра встаёт намертво. null: лежит не в том виде (проверка packed_test)
static func _packed(path: String) -> Image:
	var info := ConfigFile.new()
	if info.load(path + ".import") != OK:
		return null
	var f := FileAccess.open(String(info.get_value("remap", "path", "")), FileAccess.READ)
	if f == null or f.get_buffer(4) != "GST2".to_ascii_buffer():
		return null
	f.seek(36)                 # дальше: вид данных, размер, мипы, формат, длина, сама картинка
	var kind := f.get_32()
	f.get_32()
	f.get_32()
	f.get_32()
	var data := f.get_buffer(f.get_32())
	if kind == 1 and data.slice(0, 4) == "PNG ".to_ascii_buffer():      # так помечены очень большие картинки
		data = data.slice(4)
	var im := Image.new()
	if kind == 1 and im.load_png_from_buffer(data) == OK or kind == 2 and im.load_webp_from_buffer(data) == OK:
		return im
	return null


# сменить людей на лету: забываем нарисованные кадры
static func toggle(texs: Dictionary, grips: Dictionary) -> void:
	on = not on
	for k in texs.keys():
		if String(k).begins_with("arm:") or String(k).get_slice("#", 0) in ICONS + BUILT:
			texs.erase(k)
		elif String(k).begins_with("fine:rig:"):
			texs.erase(k)
			grips.erase(k)