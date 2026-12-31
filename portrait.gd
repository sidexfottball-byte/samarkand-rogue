extends RefCounted
# Крупные портреты в духе восточной миниатюры: ниша с побегами, тонкий контур, миндалевидные глаза.
# make(кто, настроение) рисует 150×150; настроение: calm, glad, sad, angry, fear, sly.
const F := preload("res://fine.gd")
const W := 150
const INK := Color("241520")
const GOLD := Color("e6b84e")
const IVORY := Color("f6ead0")

# облик: кожа, волосы, глаза, наряд, головной убор, борода и поле ниши
const LOOK := {
	"hero": {"skin": Color("e2a777"), "hair": Color("33202a"), "gloss": Color("7d4535"), "eye": Color("3f8f7c"), "robe": Color("3a4680"), "trim": GOLD, "cloth": "vest", "hat": "hair", "field": Color("1f5a63"), "young": true, "scarf": Color("2fb9b0")},
	"hero_chapan": {"like": "hero", "robe": Color("22687a"), "cloth": "quilt"},
	"hero_doppi": {"like": "hero", "hat": "doppi", "cap": Color("125064"), "gem": GOLD},
	"hero_chapan_doppi": {"like": "hero", "robe": Color("22687a"), "cloth": "quilt", "hat": "doppi", "cap": Color("125064"), "gem": GOLD},
	"hero_uniform": {"like": "hero", "robe": Color("b8392b"), "cloth": "mail", "hat": "turban", "cap": Color("efe2c0"), "gem": Color("2ec4d6")},
	"merchant": {"skin": Color("d39a6c"), "hair": Color("2c1b16"), "eye": Color("6a4326"), "robe": Color("2f7a4a"), "trim": Color("f2c230"), "cloth": "stripe", "hat": "doppi", "cap": Color("1b1420"), "gem": IVORY, "beard": "full", "stout": 1, "field": Color("6b2f2a")},
	"smith": {"skin": Color("bf8458"), "hair": Color("1d120e"), "eye": Color("5a3a22"), "robe": Color("5a3a28"), "trim": Color("a8703a"), "cloth": "leather", "hat": "turban", "cap": Color("d8c9a0"), "gem": Color("b8392b"), "beard": "full", "stout": 1, "field": Color("3b3f4a"), "stern": true},
	"cook": {"skin": Color("dba475"), "hair": Color("2c1b16"), "eye": Color("6a4326"), "robe": Color("efe6d4"), "trim": Color("b8392b"), "cloth": "plain", "hat": "doppi", "cap": Color("1b1420"), "gem": IVORY, "beard": "mustache", "stout": 2, "field": Color("8a5a1e")},
	"elder": {"skin": Color("c8946a"), "hair": Color("ddd5c6"), "eye": Color("6a5a3a"), "robe": Color("6a5a8a"), "trim": Color("e0b040"), "cloth": "stripe", "hat": "turban", "cap": Color("f4efe6"), "gem": Color("2a8a6a"), "beard": "long", "old": true, "field": Color("23476a")},
	"trader_w": {"skin": Color("e2b189"), "hair": Color("2c1b1a"), "eye": Color("5a7a3a"), "robe": Color("c0306a"), "trim": Color("f2c230"), "cloth": "ikat", "hat": "veil", "cap": Color("f4efe6"), "woman": true, "field": Color("2a5a4a")},
	"citizen": {"skin": Color("d8a072"), "hair": Color("2c1b16"), "eye": Color("6a4326"), "robe": Color("2d5f9a"), "trim": Color("efe2c0"), "cloth": "stripe", "hat": "doppi", "cap": Color("1b1420"), "gem": IVORY, "young": true, "field": Color("6a4a1e")},
	"citizen2": {"skin": Color("c48a5c"), "hair": Color("20130f"), "eye": Color("7a5a2a"), "robe": Color("8a5a2e"), "trim": Color("e0b040"), "cloth": "vest", "hat": "band", "cap": Color("2a8a6a"), "gem": GOLD, "beard": "mustache", "young": true, "field": Color("7a3a24")},
	"citizen_w": {"skin": Color("dfad84"), "hair": Color("2c1b1a"), "eye": Color("4a6fa0"), "robe": Color("2a8a6a"), "trim": Color("d0583a"), "cloth": "ikat", "hat": "veil", "cap": Color("35639f"), "woman": true, "field": Color("5a2a4a")},
	"changer": {"skin": Color("dca577"), "hair": Color("2a1a12"), "eye": Color("5a3a1a"), "robe": Color("2f7a4a"), "trim": Color("f2c230"), "cloth": "brocade", "hat": "turban", "cap": Color("f4efe6"), "gem": Color("2fd08a"), "beard": "goatee", "stout": 2, "field": Color("5a1f3a")},
	"captain": {"skin": Color("c08860"), "hair": Color("1a1210"), "eye": Color("4a2a1a"), "robe": Color("7a1f2a"), "trim": Color("f2c230"), "cloth": "mail", "hat": "turban", "cap": Color("1d4f8f"), "gem": Color("e6b422"), "feather": true, "beard": "mustache", "stern": true, "scar": true, "field": Color("2a2438")},
	"emir": {"skin": Color("c48a66"), "hair": Color("140c0c"), "eye": Color("a8701e"), "robe": Color("f0e8d0"), "trim": Color("e6b422"), "cloth": "brocade", "hat": "turban", "cap": Color("1f6a3a"), "gem": Color("c0282a"), "feather": true, "beard": "goatee", "stern": true, "field": Color("4a0f18")},
	"father": {"skin": Color("d6a27a"), "hair": Color("c4beb4"), "eye": Color("3f8f7c"), "robe": Color("a89a7a"), "trim": Color("a8843a"), "cloth": "brocade", "hat": "band", "cap": Color("3f7f7a"), "gem": Color("a8843a"), "beard": "full", "old": true, "field": Color("2a2038")},
	"guard": {"skin": Color("d39a6c"), "hair": Color("2a1a12"), "eye": Color("5a3a22"), "robe": Color("b8392b"), "trim": Color("f2c230"), "cloth": "mail", "hat": "turban", "cap": Color("efe2c0"), "gem": Color("2ec4d6"), "beard": "mustache", "stern": true, "field": Color("2a3a4a")},
	"ali": {"skin": Color("e6b288"), "hair": Color("2a1a12"), "eye": Color("6a4326"), "robe": Color("4f8a8c"), "trim": Color("d8c49a"), "cloth": "vest", "hat": "doppi", "cap": Color("5a3a5e"), "gem": IVORY, "young": true, "field": Color("3a4a6a")},
	"boy": {"like": "ali", "skin": Color("e2ae84"), "robe": Color("d8922a"), "trim": Color("b8392b"), "cloth": "vest", "cap": Color("2f4f7a"), "field": Color("3a5a6a"), "kid": true},
	"girl": {"like": "trader_w", "skin": Color("e6b48c"), "hair": Color("2a1a14"), "eye": Color("6a4326"), "robe": Color("c84870"), "trim": Color("f2d048"), "cap": Color("b02a4a"), "hat": "doppi", "gem": Color("f2d048"), "young": true, "field": Color("5a3048"), "kid": true, "braids": true},
	"suvchi": {"like": "elder", "skin": Color("c48a5c"), "eye": Color("5a4a3a"), "robe": Color("5c86a4"), "trim": Color("d9ccaa"), "cloth": "quilt", "cap": Color("e2d8c0"), "gem": Color("e2d8c0"), "field": Color("5a3426")},
	"bandit": {"skin": Color("c08a62"), "hair": Color("1a1210"), "eye": Color("5a3a22"), "robe": Color("5a4636"), "trim": Color("8a6a3a"), "cloth": "leather", "hat": "turban", "cap": Color("5f5a4c"), "gem": Color("8a6a3a"), "beard": "mustache", "stern": true, "scarf": Color("7a2a24"), "field": Color("3a2a2a")},
	"prikaz": {"like": "citizen2", "skin": Color("cd9465"), "robe": Color("5a3a6e"), "trim": Color("e0a83c"), "cap": Color("e0a83c"), "field": Color("3a2a4a")},
	"xaridor": {"like": "citizen_w", "eye": Color("6a4326"), "cap": Color("35639f"), "trim": Color("f2e4bc")},
	"bahrom": {"like": "citizen2", "skin": Color("c98f62"), "robe": Color("d04434"), "trim": Color("f2c230"), "cloth": "stripe", "cap": Color("2a8a8a"), "field": Color("2f4a7a")},
	"shogird": {"like": "ali", "skin": Color("e2b088"), "eye": Color("4a6fa0"), "robe": Color("35508a"), "trim": Color("d8c06a"), "cap": Color("2a3a6a"), "gem": Color("e8eef8"), "field": Color("3a2a5a")},
	"yulduzchi": {"like": "elder", "hair": Color("ece8de"), "eye": Color("b8862e"), "robe": Color("2c2f6a"), "trim": Color("d8b04a"), "cloth": "brocade", "cap": Color("3a3f82"), "gem": Color("6ad0e0"), "stern": true, "field": Color("1f3a4a")},
	"mentor": {"like": "elder", "skin": Color("dcb088"), "hair": Color("b9b2a6"), "eye": Color("3f6f8c"), "robe": Color("3a4436"), "trim": Color("a8843a"), "cloth": "quilt", "cap": Color("4a5a48"), "gem": Color("a8843a"), "beard": "goatee", "field": Color("4a2a1e")},
	"zebo": {"like": "trader_w", "skin": Color("d8a072"), "hair": Color("3a2418"), "eye": Color("5a7a3a"), "robe": Color("2f7a5a"), "trim": Color("f2c230"), "cap": Color("e0b040"), "stout": 1, "field": Color("5a3426")},
	"mother": {"like": "trader_w", "robe": Color("3f5fa0"), "cap": Color("e9eef6"), "eye": Color("3f8f7c"), "trim": GOLD, "field": Color("5a2a1e")},
	"maid": {"like": "trader_w", "robe": Color("6a3f8a"), "cap": Color("e79ab0"), "eye": Color("6a4326"), "field": Color("24484a")},
	# торговцы: наряд тот же, что у фигурки, а лицо у каждого своё
	"otabek": {"like": "citizen", "robe": Color("2d5f9a"), "trim": Color("efe2c0"), "cap": Color("1b1420"), "field": Color("5a3a22"), "beard": "mustache", "young": false},      # отец Жасура
	"zhasur": {"like": "ali", "skin": Color("e6b48c"), "robe": Color("e9e0cc"), "trim": Color("a8382c"), "cloth": "vest", "cap": Color("2f4f7a"), "field": Color("3a5a6a"), "kid": true},
	"nuriddin": {"like": "merchant"},      # смотритель Гур-Эмира
	"stranger": {"like": "citizen2"},
	"kamol": {"like": "elder"},      # мастер изразцов
	"mehri": {"like": "trader_w", "young": true},      # вдова: то же лицо и наряд, что в сценке
	"Сосед Акмаль": {"like": "citizen"},      # в окне выбора то же лицо, что в сценке
	"Оружейник Карим": {"like": "merchant", "skin": Color("b97d50"), "hair": Color("1a100d"), "eye": Color("4a3420"), "beard": "mustache", "stout": 0, "stern": true, "field": Color("5a2320")},
	"Сабельник Искандар": {"like": "merchant", "skin": Color("e0ab7c"), "hair": Color("6a3a20"), "eye": Color("3f7f8c"), "beard": "goatee", "stout": 0, "stern": true, "field": Color("24405a")},
	"Ткач Шерзод": {"like": "merchant", "skin": Color("e2b088"), "hair": Color("3a2418"), "eye": Color("5a7a3a"), "beard": "", "stout": 0, "young": true, "field": Color("5a2a4a")},
	"Шёлковник Мирзо": {"like": "merchant", "skin": Color("d8a072"), "hair": Color("cfc6b6"), "eye": Color("5a5a4a"), "beard": "goatee", "stout": 1, "old": true, "field": Color("3a2f6a")},
	"Халвачи Навруз": {"like": "merchant", "skin": Color("dca577"), "hair": Color("4a2a1a"), "eye": Color("7a5a2a"), "beard": "mustache", "stout": 2, "field": Color("8a5a1e")},
	"Щитник Тахир": {"like": "smith", "skin": Color("d39a6c"), "hair": Color("7a3f20"), "eye": Color("3f7f6c"), "stout": 2, "field": Color("24405a")},
	"Ножовщик из Чуста": {"like": "smith", "skin": Color("c98f62"), "hair": Color("20130f"), "eye": Color("4a6fa0"), "beard": "mustache", "stout": 0, "stern": true, "field": Color("2a5a4a")},
	# важные люди (kin.gd)
	"Уста Рахим": {"like": "smith", "skin": Color("d39a6c"), "hair": Color("9a9288"), "eye": Color("4a6a7a"), "robe": Color("7a5a3a"), "trim": Color("e0b040"), "cap": Color("e6dcc0"), "gem": Color("2a8a6a"), "beard": "goatee", "stout": 2, "stern": false, "field": Color("2f5a3a")},
	"Лола Кошка": {"like": "trader_w", "skin": Color("d8a072"), "hair": Color("1a100d"), "eye": Color("4f9a5a"), "robe": Color("24304a"), "trim": Color("7ec8d0"), "cloth": "vest", "cap": Color("34405e"), "young": true, "field": Color("5a1f3a")},
	"Гончар Мумин": {"like": "smith", "skin": Color("b97d50"), "hair": Color("d8d0c0"), "eye": Color("6a5a3a"), "beard": "long", "stout": 0, "old": true, "field": Color("6a3a1e")},
	"Пекарь Тургун": {"like": "cook", "skin": Color("e2b189"), "hair": Color("5a3420"), "eye": Color("5a7a3a"), "beard": "full", "stout": 2, "field": Color("5a2320")},
	"Шашлычник Гулям": {"like": "cook", "skin": Color("b97d50"), "hair": Color("1a100d"), "eye": Color("4a3420"), "beard": "goatee", "stout": 0, "young": true, "field": Color("24484a")},
	"Книжник Сабир": {"like": "elder", "skin": Color("e0b48a"), "hair": Color("8a8478"), "eye": Color("4a6fa0"), "beard": "goatee", "stout": 0, "field": Color("1f4a5a")},
	"Свечник Ориф": {"like": "elder", "skin": Color("b98058"), "hair": Color("f0ece2"), "eye": Color("7a5a2a"), "beard": "full", "stout": 1, "field": Color("6a4a1e")},
	"Зухра-опа": {"like": "trader_w", "skin": Color("cf9668"), "hair": Color("1a100d"), "eye": Color("6a4326"), "stout": 1, "field": Color("5a2a4a")},
	"Ковровщица Ойдин": {"like": "trader_w", "skin": Color("d8a47a"), "hair": Color("b8b0a4"), "eye": Color("5a5a4a"), "old": true, "field": Color("6b2f1e")},
	"Пряничная Саодат": {"like": "trader_w", "skin": Color("ecc09a"), "hair": Color("7a3f20"), "eye": Color("3f7f8c"), "young": true, "stout": 1, "field": Color("8a5a1e")},
	"Водонос Хуршида": {"like": "trader_w", "skin": Color("c48a5c"), "hair": Color("20130f"), "eye": Color("3f8f7c"), "young": true, "field": Color("1f4a5a")},
}
const WHO := {"Мать": "mother", "Ходжа Салим": "merchant", "Мирзо-домла": "elder", "Карим": "citizen2", "Нигора": "maid", "Зулмат-бек": "emir", "Отец": "father", "Наставник": "mentor", "Кухарка Зебо": "zebo"}
static var _cache := {}


static func tex(who: String, mood := "calm", blink := false) -> ImageTexture:
	var key := "%s|%s|%s" % [who, mood, blink]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(make(who, "sad" if mood == "rest" else mood, blink or mood == "rest"))      # rest — глаза закрыты
	return _cache[key]


# торговец со своим лицом или общий облик его наряда
static func face_of(nm: String, style: String) -> String:
	if style.begins_with("me:"):      # вор говорит сам с собой
		return style.substr(3)
	return nm if LOOK.has(nm) else (style if style == "father" else style + "/" + nm)


# приезжий купец: наряд его, а кожа, волосы, глаза и борода выпадают по имени, всегда одни и те же
static func _guest(who: String) -> Dictionary:
	var l: Dictionary = look(who.get_slice("/", 0)).duplicate()
	var n := absi(hash(who.get_slice("/", 1)))
	l["skin"] = [Color("e2b189"), Color("d39a6c"), Color("c08458"), Color("a86e46"), Color("e8bb92")][n % 5]
	l["eye"] = [Color("6a4326"), Color("3f7f6c"), Color("4a6fa0"), Color("4a3420"), Color("7a5a2a")][n / 5 % 5]
	l["field"] = [Color("24405a"), Color("5a2a4a"), Color("24484a"), Color("6a3a1e"), Color("3a2f6a")][n / 25 % 5]
	if not l.get("old", false):
		l["hair"] = [Color("1a100d"), Color("3a2418"), Color("5a3420"), Color("2c1b16")][n / 125 % 4]
	if not l.get("woman", false):
		l["beard"] = ["full", "mustache", "goatee", "long"][n / 500 % 4]
		l["stout"] = n / 2000 % 3
	return l


# вор в наряде по сюжету (dress.gd): своё платье, шарф и шапка
const DRESS := {
	"rags": {"robe": Color("7a5c42"), "trim": Color("a8875a"), "cloth": "plain", "hat": "band", "cap": Color("8a5242"), "scarf": Color("8a5242"), "field": Color("4a3a30")},
	"night": {"robe": Color("26283c"), "trim": Color("8f97a8"), "cloth": "plain", "hat": "band", "cap": Color("2b2c42"), "scarf": Color("5a1f30"), "field": Color("1a1c30")},
	"guest": {"robe": Color("2f8a52"), "trim": Color("f2c851"), "cloth": "stripe", "hat": "doppi", "cap": Color("1b1722"), "gem": IVORY, "scarf": Color("eab850"), "field": Color("6a4a1e")},
	"noble": {"robe": Color("7c2140"), "trim": Color("ffd56a"), "cloth": "brocade", "hat": "turban", "cap": Color("f6efe0"), "gem": Color("2ec4a6"), "feather": true, "scarf": Color("d8607a"), "field": Color("24405a")},
	"emir": {"robe": Color("efe4c8"), "trim": Color("e6b422"), "cloth": "brocade", "hat": "turban", "cap": Color("1f8a56"), "gem": Color("d8283a"), "feather": true, "scarf": Color("3fae70"), "field": Color("4a0f18")},
	"farmer": {"robe": Color("8d9a5a"), "trim": Color("e9e2cc"), "cloth": "plain", "hat": "doppi", "cap": Color("3a3a44"), "gem": IVORY, "scarf": Color("c9b98e"), "field": Color("4a5230")},
	"water": {"robe": Color("5a88a0"), "trim": Color("d9d2bc"), "cloth": "plain", "hat": "band", "cap": Color("d9d2bc"), "scarf": Color("d9d2bc"), "field": Color("24405a")},
	"trader": {"robe": Color("7a3f86"), "trim": Color("f0c458"), "cloth": "stripe", "hat": "turban", "cap": Color("f0ead8"), "gem": GOLD, "scarf": Color("e0a83c"), "field": Color("5a3418")},
	"dervish": {"robe": Color("8a7352"), "trim": Color("a8583c"), "cloth": "quilt", "hat": "turban", "cap": Color("7a8a6a"), "gem": Color("a8583c"), "scarf": Color("8a7a5c"), "field": Color("3a4438")},
	"bath": {"robe": Color("f2ecdc"), "trim": Color("c0483a"), "cloth": "plain", "hat": "hair", "scarf": Color("fbf6ea"), "field": Color("2f7f8a")},      # в бане: полотенце на плечах
	# чужие халаты с верёвки (robe.gd)
	"linered": {"robe": Color("a8323a"), "trim": Color("e8b850"), "cloth": "stripe", "hat": "hair", "scarf": Color("e6d6b0"), "field": Color("5e1c34")},
	"lineblue": {"robe": Color("2f4f8f"), "trim": Color("d8c89c"), "cloth": "quilt", "hat": "hair", "scarf": Color("b8c4d0"), "field": Color("22386a")},
	"linegold": {"robe": Color("c98a2e"), "trim": Color("7a3a30"), "cloth": "ikat", "hat": "hair", "scarf": Color("efe4c8"), "field": Color("7a3a30")},
}
static func _dressed(who: String) -> Dictionary:
	var bits := who.get_slice("@", 1).split("_")
	var m := look("hero").duplicate()
	m.merge(DRESS.get(bits[0], {}), true)
	if "doppi" in bits and not bits[0] in ["guest", "farmer"]:
		m.merge({"hat": "doppi", "cap": Color("125064"), "gem": GOLD}, true)
	return m


static func look(who: String) -> Dictionary:
	if "@" in who:
		return _dressed(who)
	if "/" in who:
		return _guest(who)
	var l: Dictionary = LOOK.get(who, LOOK["citizen"])
	if l.has("like"):
		var m: Dictionary = (LOOK[l["like"]] as Dictionary).duplicate()
		m.merge(l, true)
		return m
	return l


# настроение реплики по её словам
static func mood_of(line: String, who: String) -> String:
	var s := line.to_lower()
	for w in ["тише", "беги", "не дыши", "осторожн", "ищут", "опасн"]:
		if w in s: return "fear"
	for w in ["убил", "умер", "погиб", "прости", "жаль", "мать", "сирот", "больше нет", "искуп", "нищ"]:
		if w in s: return "sad"
	for w in ["предал", "вор!", "держи", "казн", "смерть", "отдай"]:
		if w in s: return "angry"
	for w in ["друг", "добро пожаловать", "ассалому", "молодец", "ха", "рад", "удач", "спасибо"]:
		if w in s: return "glad"
	return "sly" if who in ["merchant", "emir", "changer"] else "calm"


# ---------- кисть ----------

# слой по контуру [y, лево, право]; paint(x, y, u -1..1, v 0..1) -> Color; свой тёмный контур
static func _layer(im: Image, rows: Array, paint: Callable, line := 0.5) -> void:
	var y0: int = rows[0][0]
	var y1: int = rows[-1][0]
	var lay := Image.create(W, W, false, Image.FORMAT_RGBA8)
	var i := 0
	for y in range(y0, mini(W - 1, y1) + 1):
		while i < rows.size() - 2 and y > rows[i + 1][0]:
			i += 1
		var t := float(y - rows[i][0]) / maxf(1.0, rows[i + 1][0] - rows[i][0])
		t = lerpf(t, smoothstep(0.0, 1.0, t), 0.35)
		var a := roundi(lerpf(rows[i][1], rows[i + 1][1], t))
		var b := roundi(lerpf(rows[i][2], rows[i + 1][2], t))
		var half := maxf(1.0, (b - a) * 0.5)
		for x in range(maxi(0, a), mini(W - 1, b) + 1):
			lay.set_pixel(x, y, paint.call(x, y, (x - a) / half - 1.0, float(y - y0) / (y1 - y0)))
	if line > 0.0:
		var src := lay.duplicate() as Image
		for y in range(maxi(0, y0), mini(W - 1, y1) + 1):
			for x in W:
				var c := src.get_pixel(x, y)
				if c.a < 0.5: continue
				if (x > 0 and src.get_pixel(x - 1, y).a < 0.5) or (x < W - 1 and src.get_pixel(x + 1, y).a < 0.5) or (y > 0 and src.get_pixel(x, y - 1).a < 0.5) or (y < W - 1 and src.get_pixel(x, y + 1).a < 0.5):
					lay.set_pixel(x, y, F.tone(c, -line).lerp(INK, 0.35))
	im.blend_rect(lay, Rect2i(0, 0, W, W), Vector2i.ZERO)


# мазок, толстый в середине: брови, усы, пряди
static func _hair(im: Image, a: Vector2, m: Vector2, b: Vector2, w: float, c: Color, gloss := 0.0) -> void:
	var n := int(a.distance_to(m) + m.distance_to(b)) * 2
	for k in n + 1:
		var t := float(k) / n
		var p := a.lerp(m, t).lerp(m.lerp(b, t), t)
		var r := w * (0.35 + 0.65 * sin(PI * clampf(t * 0.9 + 0.08, 0, 1)))
		for y in range(floori(p.y - r), ceili(p.y + r) + 1):
			for x in range(floori(p.x - r), ceili(p.x + r) + 1):
				if Vector2(x, y).distance_to(p) <= r:
					F.px(im, x, y, F.tone(c, gloss if y < p.y - r * 0.2 else 0.0))


static func _dot(im: Image, x: float, y: float, r: float, c: Color) -> void:
	F.ell(im, x, y, r, r, c)


# ---------- ниша ----------

static func _niche(im: Image, l: Dictionary) -> void:
	var f: Color = l["field"]
	for y in W:
		for x in W:
			var d := Vector2(x - 75, (y - 70) * 0.9).length() / 95.0
			im.set_pixel(x, y, F.tone(f, 0.16 - 0.55 * d * d))
	# золотые побеги с цветами
	for s: int in [-1, 1]:
		for q in 4:
			var o := Vector2(75 + s * (44 + (q % 2) * 16), 34 + q * 27)
			for k in 90:
				var t := k / 90.0
				var a := t * 7.6 + q
				var p := o + Vector2.from_angle(a * s) * (13.0 * (1.0 - t * 0.86))
				F.px(im, int(p.x), int(p.y), Color(GOLD).lerp(f, 0.35))
				if k % 15 == 7:
					_dot(im, p.x + cos(a) * 2.5, p.y + sin(a) * 2.5, 1.4, Color("5c9a6c").lerp(f, 0.25))
			for j in 5:
				_dot(im, o.x + cos(j * TAU / 5) * 2.4, o.y + sin(j * TAU / 5) * 2.4, 1.5, Color("e77a6a") if q % 2 else Color("f0d6e0"))
			_dot(im, o.x, o.y, 1.0, GOLD)
	# килевидная арка: угловые тимпаны с гирихом
	var tile := F.tone(f, 0.30).lerp(Color("2f8f96"), 0.55)
	for y in 62:
		var k := F.keel(y + 1, 58, 66) if y < 58 else 67
		for x in W:
			if absi(x - 75) > k:
				var st := F.star((x % 16) - 8, (y % 16) - 8)
				im.set_pixel(x, y, GOLD if st > 5.2 and st < 6.4 else (IVORY if st < 1.8 else F.tone(tile, -0.12 if st > 6.4 else 0.10)))
			elif absi(x - 75) > k - 2:
				im.set_pixel(x, y, GOLD)
			elif absi(x - 75) > k - 4:
				im.set_pixel(x, y, F.tone(f, -0.55))
	for i in W:
		for j in 3:
			var c := GOLD if j != 1 else F.tone(f, -0.5)
			im.set_pixel(i, j, c); im.set_pixel(i, W - 1 - j, c)
			im.set_pixel(j, i, c); im.set_pixel(W - 1 - j, i, c)


# ---------- одежда ----------

static func _cloth(l: Dictionary, x: int, y: int, u: float) -> Color:
	var c: Color = l["robe"]
	var tr: Color = l["trim"]
	var s := absi(x - 75)
	match l["cloth"]:
		"stripe":
			var q := posmod(int(s + (y - 104) * 0.28), 14)
			if q < 5: c = F.tone(c, 0.22)
			if q == 0 or q == 5: c = tr
		"ikat":
			var z := absi(posmod(x + 12, 24) - 12) * 1.3 + absi(posmod(y, 30) - 15)
			if z < 6: c = IVORY
			elif z < 9: c = tr
			elif z < 13: c = F.tone(c, -0.35)
			elif z > 23: c = Color("2f8f8c")
		"brocade":
			var st := F.star(posmod(x, 18) - 9, posmod(y + (x / 18) * 9, 18) - 9)
			if st < 2.6: c = tr
			elif st > 3.6 and st < 4.8: c = F.tone(tr, -0.12)
		"quilt":
			if posmod(x + y, 14) == 0 or posmod(x - y, 14) == 0: c = F.tone(c, -0.35)
			elif posmod(x + y, 14) == 1: c = F.tone(c, 0.2)
			if posmod(x, 14) == 7 and posmod(y, 14) == 7: c = tr
		"mail":
			if s < 32:
				var q := posmod(x + (y / 3 % 2) * 2, 4)
				c = Color("8f9cae") if q < 2 else Color("5f6b80")
				if y % 3 == 0: c = F.tone(c, -0.25)
		"leather":
			if posmod(x * 3 + y, 23) == 0: c = F.tone(c, 0.18)
	return F.tone(c, 0.12 - 0.34 * maxf(0.0, u + 0.1) + 0.07 * sin(x * 0.35 + y * 0.06))


static func _bust(im: Image, l: Dictionary) -> void:
	var wide: int = int(l.get("stout", 0)) * 4
	var paint := func(x: int, y: int, u: float, _v: float) -> Color: return _cloth(l, x, y, u)
	var kid: bool = l.get("kid", false)      # у ребёнка плечи уже и ниже
	_layer(im, [[99, 64, 86], [105, 52, 98], [114, 40, 110], [130, 32, 118], [149, 27, 123]] if kid else [[101, 62, 88], [106, 44 - wide, 106 + wide], [114, 27 - wide, 123 + wide], [128, 15 - wide, 135 + wide], [149, 8 - wide, 142 + wide]], paint)
	var tr: Color = l["trim"]
	# вырез: рубаха и отвороты
	for y in range(100 if kid else 102, W):
		var k := int((y - (100 if kid else 102)) * (0.24 if kid else 0.34)) + 1
		if l["cloth"] != "mail":
			for x in range(75 - mini(k, 11) * 13 / 10, 75 + mini(k, 11) * 13 / 10 + 1):
				F.px(im, x, y, F.tone(IVORY, -0.05 - 0.16 * absf(x - 75) / maxf(1, k) - (0.25 if y < 108 else 0.0)))
		var e := mini(k, 11) + (0 if y < 132 else 0)
		for s: int in [-1, 1]:
			for j in 5:
				var q := F.tone(tr, 0.15 if j == 0 else (-0.35 if j == 4 else 0.0))
				if j in [1, 2, 3] and posmod(y + j * s, 6) < 2: q = F.tone(l["robe"], -0.25)
				F.px(im, 75 + s * (int(e * 1.3) + 1 + j), y, q)
	if l.has("scarf"):
		var sc: Color = l["scarf"]
		_layer(im, [[96, 58, 93], [101, 50, 101], [109, 47, 105], [115, 54, 98], [119, 64, 88]], func(x, y, u, _v): return F.tone(sc, 0.20 - 0.35 * maxf(0, u) + (0.16 if posmod(y * 2 + int(6 * sin(x * 0.12)), 11) < 3 else 0.0) - (0.25 if posmod(y * 2 + int(6 * sin(x * 0.12)), 11) == 5 else 0.0)))
		_layer(im, [[113, 84, 97], [128, 88, 104], [142, 90, 108], [146, 90, 107]], func(x, y, u, _v): return GOLD if y > 138 and y < 141 else F.tone(sc, 0.08 - 0.3 * u + 0.1 * sin(x * 0.9)))
	if l.get("woman", false) and not kid:
		# ожерелье: монеты и бирюза
		for k in 9:
			var a := PI * (0.12 + 0.76 * k / 8.0)
			var p := Vector2(75, 100) + Vector2(cos(a) * 20, sin(a) * 17)
			_dot(im, p.x, p.y, 2.2, F.tone(GOLD, -0.4))
			_dot(im, p.x - 0.4, p.y - 0.5, 1.5, GOLD if k % 2 else Color("35b0a8"))


# ---------- лицо ----------

static func _face(im: Image, l: Dictionary, mood: String, blink: bool) -> void:
	var skin: Color = l["skin"]
	var shade := F.tone(skin, -0.34).lerp(Color("8a3f34"), 0.22)
	var woman: bool = l.get("woman", false)
	var fat: int = l.get("stout", 0)
	var kid: bool = l.get("kid", false)      # ребёнок: круглые щёки, короткий подбородок, большие глаза, маленький нос
	# шея
	_layer(im, [[86, 66, 85], [101, 65, 86], [104, 68, 83]] if kid else [[88, 64, 87], [104, 62, 89], [108, 66, 85]], func(x, y, u, v): return skin.lerp(shade, clampf(0.55 + 0.3 * u - v * 0.35, 0, 1)), 0.25)
	# уши
	for s: int in [-1, 1]:
		var e := 75 + s * (27 + fat) + (1 if s < 0 else 0)
		var ear := 75 if kid else 71
		F.ell(im, e, ear, 3.4, 6.4, F.tone(shade, -0.25))
		F.ell(im, e - s * 0.5, ear, 2.6, 5.4, skin.lerp(shade, 0.25 if s < 0 else 0.6))
		F.ell(im, e, ear + 1, 1.0, 3.0, shade)
	var jaw := 0 if woman or l.get("young", false) else 2
	var rows := [[34, 56, 93], [44, 50 - fat, 99 + fat], [58, 48 - fat, 101 + fat], [70, 49 - fat, 100 + fat], [80, 52 - fat - jaw, 98 + fat + jaw], [88, 57 - fat * 2 - jaw, 92 + fat * 2 + jaw], [95, 65 - fat * 2 - jaw, 84 + fat * 2 + jaw], [99, 71 - fat, 78 + fat]]
	if kid:
		rows = [[36, 57, 93], [46, 50, 100], [60, 48, 102], [72, 48, 102], [81, 50, 100], [87, 55, 95], [91, 62, 88], [94, 70, 80]]
	var blush := Color("d8604e")
	_layer(im, rows, func(x: int, y: int, u: float, _v: float) -> Color:
		var k := clampf((u - 0.15) * 0.62 + (0.35 if y < 50 else 0.0) * (50 - y) / 10.0, 0.0, 0.85)
		k += maxf(0.0, (y - 88) * 0.03)
		var c := skin.lerp(F.tone(skin, 0.22), clampf(0.7 - Vector2(x - 66, (y - 60) * 0.9).length() / 22.0, 0, 1))
		c = c.lerp(shade, k)
		for cx: int in [59, 91]:
			var d := Vector2(x - cx, (y - (81 if kid else 79)) * 1.3).length()
			if d < 9.0: c = c.lerp(blush, (0.42 if kid else 0.34 if woman else 0.20) * (1.0 - d / 9.0))
		return c, 0.45)
	var hair: Color = l["hair"]
	var tense: bool = mood == "angry" or (l.get("stern", false) and mood in ["calm", "sly"])
	# глазницы и глаза
	for s: int in [-1, 1]:
		var ex := 75.5 + s * 12.0
		for k in 13:
			for j in 4:
				var x := int(ex) - 6 + k
				var c := im.get_pixel(x, (65 if kid else 60) + j)
				im.set_pixel(x, (65 if kid else 60) + j, c.lerp(shade, (0.08 if kid else 0.16) + 0.05 * j))
		_eye(im, l, ex, 72.0 if kid else 67.0, s, mood, blink, hair)
		# брови
		var thick := 1.2 if kid else 1.3 if woman else (2.3 if l.get("stern", false) or int(l.get("stout", 0)) > 0 else 1.9)
		var inn := 57.5
		var out := 57.5
		var mid := 53.5
		match mood:
			"angry": inn = 61.0; mid = 54.0; out = 55.5
			"sad", "fear": inn = 53.5; mid = 53.5; out = 59.5
			"glad": mid = 51.0
			"sly": mid = 51.0 if s > 0 else 55.0; inn = 57.0 if s > 0 else 59.0
		if tense and mood != "angry": inn += 2.0
		if kid:
			inn += 3.0; mid += 4.0; out += 3.0
		_hair(im, Vector2(75.5 + s * 5.0, inn), Vector2(75.5 + s * 12.0, mid), Vector2(75.5 + s * 20.5, out), thick, F.tone(hair, -0.05) if hair.v < 0.6 else F.tone(hair, -0.28), 0.16)
	if tense:
		F.box(im, 73, 57, 1, 5, F.tone(shade, -0.15))
		F.box(im, 77, 57, 1, 5, F.tone(shade, -0.15))
	# нос: длинный, тень справа, блик, ноздри
	if kid:      # маленький курносый нос
		F.box(im, 77, 77, 1, 3, im.get_pixel(77, 78).lerp(shade, 0.35))
		F.ell(im, 75.5, 80.5, 2.8, 1.8, skin.lerp(shade, 0.14))
		F.ell(im, 75, 80, 1.5, 1.1, F.tone(skin, 0.34))
		F.box(im, 73, 82, 2, 1, F.tone(shade, -0.30))
		F.box(im, 77, 82, 2, 1, F.tone(shade, -0.30))
	else:
		for y in range(62, 82):
			var t := (y - 62) / 20.0
			var x := 77 + int(t * 2.2)
			F.box(im, x, y, 2, 1, im.get_pixel(x, y).lerp(shade, 0.35 + 0.35 * t))
			F.px(im, 74 + int(t), y, F.tone(skin, 0.30))
		F.ell(im, 76, 81, 4.2, 2.6, skin.lerp(shade, 0.18))
		F.ell(im, 75, 80, 2.0, 1.5, F.tone(skin, 0.34))
		F.box(im, 71, 83, 3, 1, F.tone(shade, -0.45))
		F.box(im, 78, 83, 3, 1, F.tone(shade, -0.45))
		F.px(im, 70, 82, shade)
		F.px(im, 81, 82, F.tone(shade, -0.2))
	if l.get("old", false):
		for s: int in [-1, 1]:
			for k in 3:
				_hair(im, Vector2(75 + s * 21, 66 + k * 2), Vector2(75 + s * 23, 66 + k * 3), Vector2(75 + s * 25, 66 + k * 4), 0.6, shade)
			_hair(im, Vector2(75 + s * 7, 73), Vector2(75 + s * 12, 76), Vector2(75 + s * 18, 73), 0.6, shade)
			_hair(im, Vector2(75 + s * 6, 82), Vector2(75 + s * 10, 86), Vector2(75 + s * 11, 91), 0.6, shade)
		for k in 2:
			_hair(im, Vector2(62, 49 + k * 4), Vector2(75, 47 + k * 4), Vector2(88, 49 + k * 4), 0.6, shade.lerp(skin, 0.3))
	if l.get("scar", false):
		_hair(im, Vector2(91, 60), Vector2(90, 72), Vector2(86, 84), 0.9, Color("e8b49c"))
	_mouth(im, l, mood, shade)
	_beard(im, l, hair)


static func _eye(im: Image, l: Dictionary, ex: float, ey: float, s: int, mood: String, blink: bool, hair: Color) -> void:
	var open: float = {"calm": 1.0, "glad": 0.72, "sad": 0.82, "angry": 0.86, "fear": 1.32, "sly": 0.70}.get(mood, 1.0)
	if l.get("old", false): open *= 0.82
	var lash := INK if hair.v < 0.6 else Color("4a3630")
	var kid: bool = l.get("kid", false)
	var woman: bool = l.get("woman", false) and not kid
	if kid: open *= 1.3
	if blink:
		_hair(im, Vector2(ex - 7, ey + 1), Vector2(ex, ey + 4), Vector2(ex + 7, ey + 1), 1.1, lash)
		return
	var iris: Color = l["eye"]
	var gx := ex + (0.0 if mood != "sly" else 2.2)
	for x in range(-7, 8):
		var t := x / 7.0
		# внешний угол чуть приподнят: миндаль
		var tilt := -1.2 * t * s
		var up := ey + tilt - 4.6 * open * pow(maxf(0, 1.0 - t * t), 0.62)
		var dn := ey + tilt + 3.0 * minf(1.0, open) * pow(maxf(0, 1.0 - t * t), 0.8)
		for y in range(roundi(up), roundi(dn) + 1):
			var c := Color("f7eee2") if y > up + 1.6 else Color("d8c6bc")
			var d := Vector2(ex + x - gx, (y - ey + 0.4) * 1.02).length()
			var big := 1.18 if kid else 1.0
			if d < 3.9 * big: c = F.tone(iris, -0.38)
			if d < 3.1 * big: c = F.tone(iris, 0.10 if y > ey else -0.12)
			if d < 1.7 * big: c = Color("140c12")
			F.px(im, int(ex) + x, y, c)
		F.box(im, int(ex) + x, roundi(up) - 1, 1, 2, lash)
		F.px(im, int(ex) + x, roundi(dn) + 1, F.tone(l["skin"], -0.40))
	# стрелка у внешнего угла
	for k in (6 if woman else 0 if kid else 3):
		F.box(im, int(ex) + s * (7 + k), roundi(ey - 1.4 - k * 0.5), 1, 2 if k < 2 else 1, lash)
	F.box(im, int(gx) - 2, roundi(ey) - 2, 2, 2, Color.WHITE)
	F.px(im, int(gx) + 1, roundi(ey) + 2, F.tone(iris, 0.5))
	if mood == "sad":
		F.box(im, int(ex) - s * 5, roundi(ey) + 4, 2, 1, Color("dff2ff"))


static func _mouth(im: Image, l: Dictionary, mood: String, shade: Color) -> void:
	var kid: bool = l.get("kid", false)
	var woman: bool = l.get("woman", false) and not kid
	var base_y := 87.0 if kid else 89.0
	var red: Color = Color("b23a40") if woman else l["skin"].lerp(Color("8e3a34"), 0.62)
	var bend: float = {"glad": 2.6, "sad": -2.2, "angry": -1.8, "fear": -0.8, "sly": 1.0}.get(mood, 0.4)
	var half := 5 if kid else 7 if woman else 8
	for x in range(-half, half + 1):
		var t := float(x) / half
		var skew := (1.6 * t if mood == "sly" else 0.0)
		var y := base_y - bend * (t * t - 0.35) - skew
		var up := (1.3 if kid else 2.0) * (1.0 - absf(t)) + (0.0 if absf(t) > 0.18 else -0.8)
		var dn := (1.8 if kid else 2.6) * (1.0 - t * t)
		for k in range(0, ceili(up)):
			F.px(im, 75 + x, roundi(y) - 1 - k, F.tone(red, -0.18))
		for k in range(0, ceili(dn)):
			F.px(im, 75 + x, roundi(y) + 1 + k, F.tone(red, 0.16 if absi(x + 2) < 3 and k == 1 else 0.0))
		F.px(im, 75 + x, roundi(y), Color("4a1a20"))
		if mood == "glad" and absf(t) < 0.62 or mood == "fear" and absf(t) < 0.45:
			F.px(im, 75 + x, roundi(y) + 1, Color("fff6ea") if mood == "glad" else Color("3a1218"))
	if not kid:
		F.box(im, 72, 95, 7, 1, shade.lerp(l["skin"], 0.35))


static func _beard(im: Image, l: Dictionary, hair: Color) -> void:
	var kind: String = l.get("beard", "")
	if kind == "":
		return
	var fat: int = l.get("stout", 0)
	var strands := func(x: int, y: int, u: float, v: float) -> Color:
		var k := 0.16 * sin(x * 0.95 + sin(y * 0.16) * 2.4) + 0.10 * sin(x * 2.3 + y * 0.35)
		return F.tone(hair, k + 0.10 - 0.26 * maxf(0.0, u) - 0.10 * v)
	if kind in ["full", "long"]:
		var low := 112 if kind == "full" else 136
		var lay := Image.create(W, W, false, Image.FORMAT_RGBA8)
		_layer(lay, [[70, 48 - fat, 101 + fat], [82, 50 - fat, 100 + fat], [92, 55 - fat, 95 + fat], [102, 60 - fat, 90 + fat], [low, 71, 79]], strands)
		# вырез под щёки и рот
		for y in range(66, 96):
			var t := (y - 66) / 30.0
			var k := lerpf(24.5 + fat, 13.0, smoothstep(0.35, 0.95, t))
			for x in W:
				if absf(x - 75) < k and y < 86 or Vector2((x - 75) / 9.0, (y - 90) / 4.0).length() < 1.0:
					lay.set_pixel(x, y, Color.TRANSPARENT)
		im.blend_rect(lay, Rect2i(0, 0, W, W), Vector2i.ZERO)
	elif kind == "goatee":
		_layer(im, [[94, 68, 83], [99, 66, 85], [108, 69, 81], [116, 74, 77]], strands)
		for s: int in [-1, 1]:
			_hair(im, Vector2(75 + s * 25, 72), Vector2(75 + s * 24, 86), Vector2(75 + s * 12, 98), 1.4, hair, 0.12)
	# усы
	var len := 17 if kind == "mustache" else 13
	var tip := 84.0 if l.get("stern", false) else 91.0
	for s: int in [-1, 1]:
		_hair(im, Vector2(75 + s * 1.5, 85), Vector2(75 + s * 9, 84), Vector2(75 + s * len, tip), 2.5, hair, 0.18)
		_hair(im, Vector2(75 + s * 2, 87), Vector2(75 + s * 8, 86), Vector2(75 + s * (len - 3), tip + 1.5), 1.2, F.tone(hair, -0.12))


# ---------- волосы и уборы ----------

static func _mane(im: Image, l: Dictionary) -> void:
	var h: Color = l["hair"]
	var g: Color = l.get("gloss", F.tone(h, 0.25))
	_layer(im, [[17, 62, 88], [24, 50, 101], [36, 44, 106], [48, 43, 107], [60, 45, 104], [70, 47, 102]], func(x, y, u, _v): return h.lerp(g, clampf(0.35 - absf(u + 0.35) * 0.8 + 0.25 * sin(x * 0.5 + y * 0.12), 0, 0.6)))


static func _fringe(im: Image, l: Dictionary) -> void:
	var h: Color = l["hair"]
	var g: Color = l.get("gloss", F.tone(h, 0.25))
	for q in [[58, 20, 46, 34, 47, 62], [66, 18, 52, 34, 55, 55], [74, 17, 62, 32, 64, 52], [82, 17, 76, 32, 73, 50], [88, 18, 90, 32, 84, 54], [94, 22, 101, 36, 97, 58], [98, 28, 107, 42, 103, 64], [70, 20, 60, 14, 50, 17], [84, 19, 92, 11, 102, 15], [76, 18, 76, 10, 69, 7]]:
		_hair(im, Vector2(q[0], q[1]), Vector2(q[2], q[3]), Vector2(q[4], q[5]), 4.6, h)
		_hair(im, Vector2(q[0], q[1]) + Vector2(-1, 0), Vector2(q[2], q[3]) + Vector2(-1, -1), Vector2(q[4], q[5]) + Vector2(-1, -3), 1.1, g)


static func _turban(im: Image, l: Dictionary) -> void:
	var c: Color = l["cap"]
	var big := 4 if l.get("beard", "") in ["long", "goatee"] or l.get("feather", false) else 0
	# макушка
	F.ell(im, 75, 17 - big / 2, 13, 9, F.tone(l["gem"], -0.30))
	F.ell(im, 74, 16 - big / 2, 11, 7, l["gem"])
	_layer(im, [[12 - big, 60, 90], [17 - big, 47, 103], [26, 37 - big, 113 + big], [36, 36 - big, 114 + big], [45, 41, 109], [51, 49, 101]], func(x: int, y: int, u: float, v: float) -> Color:
		var s := 1.0 if x < 75 else -1.0
		var w := y * 0.50 + s * (x - 75) * -0.30 + (3.0 if x > 75 else 0.0)
		var f := w / 3.6 - floorf(w / 3.6)
		var k := 0.20 - f * 0.34 - 0.24 * maxf(0.0, u) - 0.12 * v
		if f > 0.86: k -= 0.26
		if f < 0.16: k += 0.10
		return F.tone(c, k))
	# брошь
	if l["gem"] != l["cap"]:      # у бедняка её нет
		_dot(im, 75, 31, 7.0, F.tone(GOLD, -0.42))
		_dot(im, 75, 30.6, 6.0, GOLD)
		for k in 8:
			var a := k * PI / 4
			_dot(im, 75 + cos(a) * 4.8, 30.6 + sin(a) * 4.8, 0.9, IVORY)
		_dot(im, 75, 30.6, 3.2, F.tone(l["gem"], -0.2))
		_dot(im, 74.2, 29.6, 1.5, F.tone(l["gem"], 0.55))
	if l.get("feather", false):
		for k in 26:
			var t := k / 26.0
			var p := Vector2(75, 24).lerp(Vector2(84, -2), t) + Vector2(sin(t * PI) * -7.0, 0)
			var w := 4.5 * sin(PI * minf(1.0, t * 0.8 + 0.15))
			F.box(im, int(p.x - w), int(p.y), int(w * 2), 1, F.tone(Color("f6f0e4"), -0.10 * (k % 3)))
			F.px(im, int(p.x), int(p.y), GOLD)
		# нить жемчуга
		for k in 15:
			var t := k / 14.0
			_dot(im, lerpf(44, 106, t), 40 + 6 * sin(t * PI), 1.4, Color("fbf6ea"))
			F.px(im, int(lerpf(44, 106, t)), int(41 + 6 * sin(t * PI)), Color("b8aca0"))


static func _cap(im: Image, l: Dictionary) -> void:
	var c: Color = l["cap"]
	var g: Color = l["gem"]
	_layer(im, [[17, 60, 91], [21, 53, 98], [32, 48, 103], [44, 47, 104], [47, 49, 102]], func(x: int, y: int, u: float, v: float) -> Color:
		var k := 0.26 - 0.34 * absf(u + 0.3) - 0.08 * v
		if absi(x - 74) < 1 or absi(absi(x - 74) - 19 - int(v * 6)) < 1: k -= 0.3
		return F.tone(c, k))
	# «калампир»: стручки перца и пояс арочек
	for s: int in [-1, 1]:
		for q in 2:
			var o := Vector2(75 + s * (9 + q * 17), 29 + q * 2)
			_hair(im, o + Vector2(-5 * s, 4), o + Vector2(0, -7), o + Vector2(6 * s, 2), 2.1, g)
			_hair(im, o + Vector2(-2 * s, 1), o + Vector2(0, -3), o + Vector2(3 * s, 1), 0.7, F.tone(c, -0.1))
	for k in 11:
		var x := 50 + k * 5
		F.box(im, x, 41, 3, 1, g); F.px(im, x - 1, 42, g); F.px(im, x + 3, 42, g)
	F.box(im, 49, 45, 54, 1, g)
	# виски
	var h: Color = l["hair"]
	for s: int in [-1, 1]:
		_hair(im, Vector2(75 + s * 26, 47), Vector2(75 + s * 26.5, 56), Vector2(75 + s * 25, 66), 1.9, h, 0.15)


static func _veil(im: Image, l: Dictionary, front: bool) -> void:
	var c: Color = l["cap"]
	var tr: Color = l["trim"]
	var fold := func(x: int, y: int, u: float, v: float) -> Color:
		return F.tone(c, 0.10 - 0.26 * maxf(0.0, u) + 0.12 * sin(x * 0.42 + sin(y * 0.05) * 3.0) - 0.08 * v)
	if not front:
		_layer(im, [[12, 60, 90], [18, 46, 104], [32, 36, 114], [56, 32, 118], [90, 28, 122], [122, 24, 126], [140, 30, 120]], func(x, y, u, v): return F.tone(fold.call(x, y, u, v), -0.20))
		return
	var h: Color = l["hair"]
	for s: int in [-1, 1]:
		# пробор и пряди у висков
		_hair(im, Vector2(75, 39), Vector2(75 + s * 16, 40), Vector2(75 + s * 26, 62), 5.0, h, 0.16)
		_hair(im, Vector2(75 + s * 25, 60), Vector2(75 + s * 27, 76), Vector2(75 + s * 22, 92), 2.0, h, 0.16)
	_layer(im, [[11, 61, 89], [17, 47, 103], [27, 41, 109], [34, 40, 110], [37, 44, 106]], fold)
	for s: int in [-1, 1]:
		var a := 75 + s * 29
		_layer(im, [[30, mini(a, a + s * 8), maxi(a, a + s * 8)], [60, mini(a + s, a + s * 14), maxi(a + s, a + s * 14)], [96, mini(a - s * 2, a + s * 20), maxi(a - s * 2, a + s * 20)], [130, mini(a - s * 4, a + s * 24), maxi(a - s * 4, a + s * 24)], [140, mini(a, a + s * 18), maxi(a, a + s * 18)]], fold)
		for y in range(36, 138):
			var x := roundi(lerpf(a + s, a - s * 3, clampf((y - 60) / 60.0, 0, 1)))
			F.box(im, x, y, 2, 1, tr if y % 5 else F.tone(tr, -0.4))
	# налобник: чеканка с подвесками
	for x in range(47, 104):
		var y := 38 + int(pow((x - 75) / 28.0, 2) * 5.0)
		F.box(im, x, y, 1, 4, GOLD if posmod(x, 4) else F.tone(GOLD, -0.4))
		F.px(im, x, y, IVORY)
		if posmod(x - 75, 7) == 0:
			F.box(im, x, y + 4, 1, 2, F.tone(GOLD, -0.3))
			_dot(im, x, y + 7, 1.5, GOLD if posmod(x - 75, 14) else Color("35b0a8"))
	_dot(im, 75, 40, 3.4, F.tone(GOLD, -0.3))
	_dot(im, 75, 40, 2.2, Color("d23a4a"))
	for s: int in [-1, 1]:
		F.box(im, 75 + s * 27, 77, 1, 4, GOLD)
		_dot(im, 75 + s * 27, 83, 2.4, GOLD)
		_dot(im, 75 + s * 27, 83, 1.1, Color("35b0a8"))


static func _band(im: Image, l: Dictionary) -> void:
	var c: Color = l["cap"]
	for x in range(46, 105):
		var y := 41 + int(pow((x - 75) / 29.0, 2) * 4.0)
		for j in 7:
			F.px(im, x, y + j, F.tone(c, 0.20 - j * 0.09 - 0.2 * maxf(0, (x - 80) / 30.0) + (0.2 if posmod(x + j * 2, 9) < 2 else 0.0)))
		F.px(im, x, y + 7, F.tone(c, -0.6))


static func make(who: String, mood := "calm", blink := false) -> Image:
	var l := look(who)
	var im := Image.create(W, W, false, Image.FORMAT_RGBA8)
	_niche(im, l)
	var hat: String = l["hat"]
	if hat == "veil":
		_veil(im, l, false)
	elif hat in ["hair", "band"] or l.get("young", false):
		_mane(im, l)
	else:
		# волосы за ушами
		var h: Color = l["hair"]
		_layer(im, [[40, 46, 104], [70, 45, 105], [86, 50, 100]], func(x, _y, u, _v): return F.tone(h, -0.1 + 0.1 * sin(x * 0.8) - 0.1 * u))
	_bust(im, l)
	_face(im, l, mood, blink)
	if l.get("braids", false):      # две косички, как у фигурки
		var hr: Color = l["hair"]
		for s: float in [-1.0, 1.0]:
			for k in 9:
				var c := Vector2(75 + s * (29.0 + sin(k * 0.35) * 3.0), 76 + k * 6.4)
				F.ell(im, c.x, c.y, 6.0 - k * 0.3, 4.8, F.tone(hr, -0.15 if k % 2 else 0.12))
				F.ell(im, c.x - 1.0, c.y - 1.0, 2.0, 1.6, F.tone(hr, 0.3))
			F.ell(im, 75 + s * 30.0, 134, 4.0, 2.6, l["trim"])
	match hat:
		"hair": _fringe(im, l)
		"band":
			_fringe(im, l)
			_band(im, l)
		"turban": _turban(im, l)
		"doppi": _cap(im, l)
		"veil": _veil(im, l, true)
	return im
