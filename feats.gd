extends RefCounted
# Приёмы оружия: у каждого своя повадка в обычном ударе и свой супер-удар.
# Щёлкнул — ударил сразу. Держишь кнопку дальше — копишь, отпустил полную — супер.
# Стрельба копится с самого нажатия (щёлкнул и отпустил — простой выстрел), крадучись — тоже: можно готовить супер в тишине.
# Кистень, цеп и кнут остаются в руке, ничего метательного здесь нет.
# Ум и урон здесь, облик (кнут, цепи, гиря, вторая рука) в feats_art.gd.
const Art := preload("res://feats_art.gd")
const Combos := preload("res://combos.gd")
const Leaps := preload("res://leaps.gd")
const Pix := preload("res://pix.gd")
const R := 13.0
const FULL := 0.6                    # hero.charge полон, как у пращи
const SLOW := 0.62                   # шаг, пока копишь
# how: вид супера. far, r — докуда достаёт, need — сколько копить, over — щит не мешает, tint — цвет вспышки
const LIST := {
	# новое
	"whip": {"name": "Подсечка", "how": "lasso", "need": 0.55, "far": 215.0, "tip": "Обвивает ноги и валит", "tint": "ffd28a"},
	"flail": {"name": "Раскрутка", "how": "whirl", "need": 0.45, "tip": "Держи: крутится всё шире", "tint": "ffb060"},
	"twin": {"name": "Сквозь врага", "how": "dash", "need": 0.5, "far": 196.0, "dmg": 2, "cuts": 2, "tip": "Рывок насквозь, два удара", "tint": "8ff0ff"},
	"kard": {"name": "Глубокий укол", "how": "one", "need": 0.6, "far": 96.0, "dmg": 3, "over": true, "bleed": 4, "tip": "Враг слабеет и теряет здоровье", "tint": "ff6a5a"},
	"kisten": {"name": "Во всю цепь", "how": "hurl", "need": 0.55, "far": 232.0, "dmg": 2, "stun": 1.9, "tip": "Гиря сбивает с ног издалека", "tint": "ffc070"},
	"staff": {"name": "Круг дервиша", "how": "ring", "need": 0.5, "r": 146.0, "dmg": 1, "stun": 1.1, "push": 620.0, "tip": "Держишь: отбивает стрелы. Отпустил: разбросал всех", "tint": "ffe6a0"},
	"chekan": {"name": "Пролом", "how": "one", "need": 0.75, "far": 92.0, "dmg": 6, "over": true, "stun": 0.8, "tip": "Один страшный удар сверху", "tint": "ffb060"},
	"claws": {"name": "Прыжок барса", "how": "pounce", "need": 0.5, "far": 210.0, "dmg": 3, "stun": 1.2, "tip": "Прыгает на врага. Не заметил: падает без звука", "tint": "9affc8"},
	# своё и краденое
	"dagger": {"name": "Длинный выпад", "how": "dash", "need": 0.45, "far": 124.0, "dmg": 3, "cuts": 1, "tip": "Бросок с ножом вперёд", "tint": "cfe8ff"},
	"kit_sabre": {"name": "Двойной круг", "how": "ring", "need": 0.6, "r": 118.0, "dmg": 3, "push": 420.0, "tip": "Режет всех вокруг", "tint": "fff0c0"},
	"sabre": {"name": "Двойной круг", "how": "ring", "need": 0.6, "r": 114.0, "dmg": 3, "push": 420.0, "tip": "Режет всех вокруг", "tint": "fff0c0"},
	"shamshir": {"name": "Режущий проход", "how": "dash", "need": 0.55, "far": 230.0, "dmg": 3, "cuts": 1, "tip": "Проносится мимо и режет", "tint": "8effea"},
	"bulat": {"name": "Рассечение", "how": "line", "need": 0.65, "far": 196.0, "wide": 44.0, "dmg": 4, "crack": true, "tip": "Режет щиты и всех на пути", "tint": "cfe0ff"},
	"mace": {"name": "Удар по земле", "how": "quake", "need": 0.7, "r": 172.0, "dmg": 2, "stun": 1.6, "tip": "Волна валит всех вокруг", "tint": "ffd890"},
	"my_mace": {"name": "Удар по земле", "how": "quake", "need": 0.65, "r": 178.0, "dmg": 2, "stun": 1.6, "tip": "Волна валит всех вокруг", "tint": "ffd890"},
	"warhammer": {"name": "Трещина", "how": "rift", "need": 0.75, "far": 268.0, "wide": 46.0, "dmg": 4, "stun": 1.3, "tip": "Земля лопается до самого врага", "tint": "ffb878"},
	"spear": {"name": "Бросок копья", "how": "throw", "need": 0.55, "far": 640.0, "wide": 30.0, "dmg": 4, "push": 340.0, "tip": "Летит сквозь всех и втыкается. E поднять", "tint": "ffe6b8"},
	"my_spear": {"name": "Бросок найзы", "how": "throw", "need": 0.55, "far": 640.0, "wide": 30.0, "dmg": 5, "push": 340.0, "tip": "Летит сквозь всех и втыкается. E поднять", "tint": "9fe8e0"},
	"halberd": {"name": "Большой круг", "how": "ring", "need": 0.65, "r": 158.0, "dmg": 3, "push": 560.0, "tip": "Длинный взмах кругом", "tint": "ffc880"},
	"sickle": {"name": "Жатва", "how": "reap", "need": 0.55, "far": 176.0, "arc": 2.5, "dmg": 2, "tip": "Стягивает всех к себе", "tint": "7ff0dc"},
	"axe": {"name": "Раскол", "how": "one", "need": 0.65, "far": 96.0, "dmg": 5, "crack": true, "over": true, "stun": 0.7, "tip": "Раскалывает щит вместе с хозяином", "tint": "ffb060"},
	"my_axe": {"name": "Раскол", "how": "one", "need": 0.6, "far": 104.0, "dmg": 6, "crack": true, "over": true, "stun": 0.8, "tip": "Раскалывает щит вместе с хозяином", "tint": "ffb060"},
	"shield": {"name": "Таран", "how": "dash", "need": 0.5, "far": 190.0, "dmg": 1, "cuts": 1, "ram": true, "stun": 1.7, "tip": "Сносит всех щитом", "tint": "cfe8ff"},
	"pchak": {"name": "Тихий удар", "how": "hush", "need": 0.5, "far": 88.0, "dmg": 4, "tip": "Почти без шума", "tint": "7ee0ff"},
	"my_pchak": {"name": "Тихий удар", "how": "hush", "need": 0.45, "far": 94.0, "dmg": 4, "tip": "Почти без шума", "tint": "7ee0ff"},
	"blade_pchak": {"name": "Тихая вязь", "how": "hush", "need": 0.4, "far": 100.0, "dmg": 6, "tip": "Почти без шума", "tint": "ffd76a"},
	"blade_zinda": {"name": "Удар обухом", "how": "hush", "need": 0.4, "far": 100.0, "dmg": 4, "tip": "Почти без шума", "tint": "8effea"},
	"blade_sabre": {"name": "Огненная вязь", "how": "ring", "need": 0.6, "r": 150.0, "dmg": 4, "stun": 0.9, "push": 380.0, "glow": "ffce54", "tip": "Буквы загораются кругом", "tint": "ffce54"},
	"blade_star": {"name": "Звездопад", "how": "stars", "need": 0.65, "r": 200.0, "dmg": 3, "stun": 1.3, "glow": "d8ccff", "tip": "Звёзды падают на врагов рядом", "tint": "d8ccff"},
	# стрельба
	"bow": {"name": "Сквозная стрела", "how": "shot", "need": 0.7, "dmg": 4, "goes": 4, "tip": "Пробивает насквозь", "tint": "ffe6b8"},
	"crossbow": {"name": "Гвоздь", "how": "shot", "need": 0.7, "dmg": 5, "goes": 1, "stun": 2.0, "push": 700.0, "over": true, "tip": "Пробивает щит и отбрасывает к стене", "tint": "6fd0c4"},
	"matchlock": {"name": "Двойной заряд", "how": "shot", "need": 0.8, "dmg": 7, "goes": 3, "over": true, "tip": "Пуля сквозь троих", "tint": "ffb747"},
	"scatter": {"name": "Полный ствол", "how": "shot", "need": 0.7, "dmg": 1, "goes": 1, "push": 420.0, "tip": "Семь дробин, отдача кидает назад", "tint": "ffb747"},
	# новое (26.12): newarms.gd
	"zulfikar": {"name": "Два языка", "how": "fork", "need": 0.7, "far": 250.0, "wide": 38.0, "dmg": 4, "stun": 0.9, "over": true, "tip": "Земля лопается двумя дорогами", "tint": "ffd27a"},
	"chakra": {"name": "От врага к врагу", "how": "shot", "need": 0.6, "dmg": 3, "tip": "Кольцо скачет между врагами", "tint": "bfeaff"},
	"throwing": {"name": "Пять сразу", "how": "shot", "need": 0.5, "dmg": 2, "tip": "Пять ножей веером", "tint": "e8f4ff"},
	"fire_pot": {"name": "Стена огня", "how": "shot", "need": 0.7, "dmg": 1, "tip": "Три горшка в ряд", "tint": "ff9a3a"},
	"blowpipe": {"name": "Сонный дым", "how": "shot", "need": 0.7, "dmg": 1, "tip": "Облако усыпляет всех рядом", "tint": "c8b0ff"},
	"war_fan": {"name": "Вихрь", "how": "gale", "need": 0.5, "r": 205.0, "dmg": 1, "stun": 0.8, "push": 900.0, "tip": "Сдувает всех, стрелы летят назад", "tint": "9ff0e0"},
	# медное (31.12): copper.gd. Только в конец: по номеру друг узнаёт, чей супер
	"copper_dagger": {"name": "Укол и назад", "how": "one", "need": 0.45, "far": 92.0, "dmg": 3, "tip": "Уколол и отскочил, пока не ответили", "tint": "ffcf8a"},
	"copper_sabre": {"name": "Солнечный зайчик", "how": "glare", "need": 0.6, "far": 230.0, "arc": 1.5, "dmg": 3, "stun": 1.7, "tip": "Блик слепит всех впереди. В темноте не выйдет", "tint": "fff0c0"},
	"copper_spear": {"name": "Подсечка древком", "how": "trip", "need": 0.55, "far": 142.0, "arc": 2.6, "dmg": 1, "stun": 1.6, "tip": "Сбивает с ног всех впереди", "tint": "ffcf8a"},
	"copper_mace": {"name": "Медный гул", "how": "gong", "need": 0.7, "r": 165.0, "dmg": 3, "stun": 1.3, "tip": "Гул глушит всех рядом и роняет щиты. Очень громко", "tint": "ffb060"},
	"copper_axe": {"name": "Зацеп", "how": "one", "need": 0.6, "far": 104.0, "dmg": 4, "over": true, "tip": "Цепляет врага и дёргает к себе, щит срывает", "tint": "ffb060"},
	# древнее (31.12): relics.gd. Только в конец
	"akinak": {"name": "Три укола подряд", "how": "one", "need": 0.45, "far": 96.0, "dmg": 2, "over": true, "tip": "Три быстрых укола в одно место, щит не спасёт", "tint": "ffe6a0"},
	"orlat": {"name": "Сквозь строй", "how": "dash", "need": 0.65, "far": 214.0, "dmg": 4, "cuts": 1, "over": true, "long": 0.36, "tip": "Выпад с мечом в двух руках, проходит всех на пути", "tint": "cfe8ff"},
	"mahayra": {"name": "Выбить оружие", "how": "one", "need": 0.6, "far": 108.0, "dmg": 4, "tip": "Рубит сверху, оружие врага летит на землю", "tint": "e8f4ff"},
	"gurz": {"name": "На рога", "how": "one", "need": 0.75, "far": 104.0, "dmg": 5, "over": true, "tip": "Поддевает рогами и бросает на спину", "tint": "ffcf7a"},
	"baktra": {"name": "Сорвать щит", "how": "one", "need": 0.6, "far": 106.0, "dmg": 4, "over": true, "tip": "Цепляет бородкой, щит улетает", "tint": "ffd890"},
}
const LOOSE := ["bow", "crossbow", "gun", "scatter", "disc", "knives", "pot", "pipe"]      # у стрельбы копится сразу
const PCHAK := ["pchak", "my_pchak"]
const CHAIN := ["whip", "flail", "kisten"]                 # гибкое: рисуется цепью, а не одной картинкой
const STEP := 9.0                                          # толчок вслед за врагом
const FLAIL_R := [82.0, 158.0]
const FLAIL_LONG := 2.2                                    # за сколько раскрутится во всю ширь
const FLAIL_MAX := 3.6                                     # дольше голова закружится


# ключ оружия в руке
static func id(g) -> String:
	var h = g.hero
	if g._stolen_active() and LIST.has(h.weapon["id"]):
		return h.weapon["id"]            # у медного свои удары
	return h.blade_on if g._blade_active() else (g.Tiers.base(h.weapon["id"]) if g._stolen_active() else g.KITS[g.kit]["wid"])


static func on(g) -> bool:
	return g.live and LIST.has(id(g))


static func full(h) -> bool:
	return h.charge >= FULL


static func charging(g) -> bool:
	return g.hero.charge > 0.06 and g.hero.atk_t <= 0.0 and LIST.has(id(g))


static func loose(g) -> bool:
	return g.hero.sneaking or g._weapon_def()["kind"] in LOOSE


# ---------- кнопка ----------

# true — кадр занят ударом
static func press(g, dt: float, aim: Vector2) -> bool:
	var h = g.hero
	if g.inp["left_click"] and h.charge <= 0.0:
		h.primed = false
	var w := id(g)
	if h.atk_t > 0.0:
		# удар уже прошёл, а кнопка всё ещё внизу: замах копится сразу
		if not g.inp["attack"]:
			h.charge = 0.0
			h.primed = false
		elif h.primed and h.atk_hit and not g._weapon_def()["kind"] in LOOSE:
			h.charge = minf(FULL * 0.95, h.charge + dt * FULL / float(LIST[w]["need"]))
		return false
	if g.inp["attack"]:
		if h.kick_t > 0.0:
			return false
		if not h.primed:
			if h.atk_cd > 0.0:
				return false
			if not loose(g):
				g._start_attack(aim)          # бьёт сразу, супер копится следом
				return true
			h.primed = true
			h.atk_hit = false
			h.fired = false
		elif g._weapon_def()["kind"] in LOOSE and (h.atk_cd > 0.0 or h.fired):
			return false                      # выстрел уже ушёл: сперва отпусти
		var was: float = h.charge
		h.charge = minf(FULL, was + dt * FULL / float(LIST[w]["need"]))
		h.face = (aim - h.pos).angle()
		if was < FULL and h.charge >= FULL:
			g._sfx("charged", null, 0.0)
			h.spun = 0.0
			h.lash_t = 0.0
			Art.ready(g, w)
		if h.charge >= FULL:
			_hold(g, w, dt)
		return false
	var held: float = h.charge
	var first: bool = held > 0.0 and loose(g)
	h.charge = 0.0
	h.primed = false
	if held >= FULL:
		release(g, aim)
		return true
	if first:
		g._start_attack(aim)
		h.primed = false
		return true
	return false


# полный замах отпущен
static func release(g, aim: Vector2) -> void:
	var h = g.hero
	var w := id(g)
	var f: Dictionary = LIST[w]
	g.stat["feats"] = int(g.stat.get("feats", 0)) + 1
	h.feat = w
	h.feat_hit = []
	h.face = (aim - h.pos).angle()
	g._float(f["name"], h.pos + Vector2(-8.0 * String(f["name"]).length() * 0.5, -112), Color(f["tint"]))
	match f["how"]:
		"dash": _dash(g, w, f, aim)
		"pounce": _pounce(g, w, f, aim)
		"whirl": _whirl_end(g)
		_:
			g._start_attack(aim)
			h.feat = w
			Combos.stop(h)
			Combos.finale(h, w)
			h.primed = false
			h.atk_dur *= {"quake": 1.15, "rift": 1.1, "fork": 1.1, "one": 1.1, "throw": 1.25}.get(f["how"], 1.0)
			h.atk_t = h.atk_dur * (0.79 if f["how"] == "throw" else 1.0)      # рука с копьём уже отведена: сразу шаг и бросок
			h.atk_cd = maxf(h.atk_cd, h.atk_dur + 0.12) + (0.35 if f["how"] == "shot" else 0.0)
			h.combo = 0
			h.spin = f["how"] in ["ring", "stars"]
			h.reverse_cut = false
			if f["how"] in ["one", "hush"]:
				# враг отлетел от первого удара: вор делает шаг за ним
				var e = _front(g, float(f["far"]) + 64.0)
				if e != null:
					h.kb = h.pos.direction_to(e.pos) * clampf((h.pos.distance_to(e.pos) - 56.0) * STEP, 0.0, 700.0)


# удар, бросок или обморок сбивают замах
static func drop(g) -> void:
	var h = g.hero
	if h.charge > 0.0 and LIST.has(id(g)):
		h.charge = 0.0
		h.primed = true
	h.feat = ""
	h.streak = 0


# шаг, пока копишь
static func drag(g) -> float:
	return SLOW if charging(g) else 1.0


# ---------- обычный удар ----------

# темп: парные кинжалы с каждым попаданием быстрее
static func pace(g) -> void:
	var h = g.hero
	h.feat = ""
	h.primed = true
	if id(g) == "twin" and h.streak > 0:
		var k := maxf(0.52, 1.0 - 0.12 * h.streak)
		h.atk_dur *= k
		h.atk_t = h.atk_dur
		h.atk_cd *= k


# прибавка к урону до самого удара
static func sharp(g, dmg: int) -> int:
	var h = g.hero
	match id(g):
		"shamshir":
			if h.run_t > 0.55 or h.after_t > 0.0 or h.slid > 0.0:
				g._float("С разбега!", h.pos + Vector2(-44, -110), Color("8effea"))
				return dmg + 1
	return dmg


# из-за угла: гиря на цепочке огибает край стены
static func corner(g, e) -> bool:
	if id(g) != "kisten":
		return false
	var h = g.hero
	var side: Vector2 = h.pos.direction_to(e.pos).orthogonal() * 30.0
	return g.lvl.los(h.pos + side, e.pos) and not g._blocked(h.pos + side, 6.0) or g.lvl.los(h.pos - side, e.pos) and not g._blocked(h.pos - side, 6.0)


# издали со спины тихо не убить: кнут и гиря не нож
static func long_arm(g) -> bool:
	return id(g) in CHAIN


# своя повадка попадания. true — урон уже посчитан здесь
static func touch(g, e, dmg: int, to: Vector2) -> bool:
	var h = g.hero
	var dir := to.normalized()
	var w := id(g)
	var civ: bool = g._is_civ(e)
	match w:
		"whip":
			if g._shield_blocks(e, dir):
				return false
			g._hurt_enemy(e, dmg, dir, 0.0)
			if not civ and not e.dead:
				_disarm(g, e)
			return true
		"flail":
			land(g, e, dmg, dir, {"over": true, "stun": 0.3, "push": 240.0})
			return true
		"kisten":
			land(g, e, dmg, dir, {"over": true, "stun": 0.45, "push": 200.0})
			return true
		"kard":
			land(g, e, dmg + (1 if e.type in ["shield", "watch"] else 0), dir, {"over": true, "push": 120.0})
			return true
		"chekan":
			if g._shield_blocks(e, dir):
				e.brk_t = 9.0                # клюв цепляет край щита и рвёт его в сторону
				e.kb = -dir * 220.0
				e.stagger_t = 0.3
				g._clash(e.pos + Vector2(0, -40) - dir * 16.0, dir.angle())
				g._float("Щит сорван!", e.pos + Vector2(-44, -104), Color("ffd08a"))
				if e.state != "chase":
					g._set_chase(e)
				return true
		"claws":
			var dark: bool = g._light_at(h.pos) < 0.32
			g._hurt_enemy(e, dmg * 2 if dark else dmg, dir, 0.0)
			if dark:
				g._float("Из темноты!", e.pos + Vector2(-40, -112), Color("9affc8"))
			return true
		"staff":
			var third: bool = Combos.last(h)      # подсекает третий мах серии: тот, что метёт по ногам
			g._hurt_enemy(e, dmg, dir, 1.0 if third else 0.25)
			if third and not e.dead:
				g._float("Подсечка!", e.pos + Vector2(-36, -104), Color("ffe6a0"))
				g.fx.ring_dust(e.pos, 6, 130.0, g.fx._dusty(g, e.pos))
			return true
		"pchak", "my_pchak":
			# ударил в миг чужого замаха: отбил и сразу ответил
			if e.windup > 0.0 and e.armed and not civ and not g._shield_blocks(e, dir):
				g._clash(h.pos + to * 0.5 + Vector2.UP * 42, h.face)
				e.windup = 0.0
				e.stun = maxf(e.stun, 0.7)
				h.inv_t = maxf(h.inv_t, 0.3)
				g._float("Отбил!", h.pos + Vector2(-26, -108), Color("ffe199"))
				g._hurt_enemy(e, dmg + 2, dir, 0.7)
				return true
		"mace", "my_mace":
			# доспех мнётся: каждый следующий удар булавы больнее
			if not civ:
				var dent := int(e.job.get("dent", 0))
				e.job["dent"] = mini(2, dent + 1)
				if e.type == "shield":
					e.brk_t = 2.5
				if dent > 0:
					g._hurt_enemy(e, dmg + dent, dir, float(g._weapon_def().get("stun", 0.0)))
					if not e.dead:
						e.kb = dir * 280.0
					return true
		"akinak", "mahayra", "gurz", "baktra": return g.Relics.touch(g, w, e, dmg, dir)
	return false


# после удара: серия кинжалов, кнут по прилавку и по добыче
static func after(g, hit: bool) -> void:
	var h = g.hero
	match id(g):
		"twin":
			h.streak = mini(4, h.streak + 1) if hit else 0
			h.streak_t = 1.1
		"war_fan": g.NewArms.turn_back(g, 96.0, 2.6)
		"whip":
			g._sfx("whip", null, 0.0)
			Art.crack(g)
			if not hit:
				_snatch(g)


static func _disarm(g, e, sure := false) -> void:
	if not e.armed or e.job.has("bossy") or e.job.has("brain") or e.type in ["hound", "shield"] or e.straw:
		return
	e.job["slack"] = int(e.job.get("slack", 0)) + 1
	if not sure and e.windup <= 0.0 and int(e.job["slack"]) < 2:
		return
	e.windup = 0.0
	e.stun = maxf(e.stun, 0.6)
	e.armed = false
	var wid: String = g.Tiers.arm(g, e)
	var top: int = g.FoeArms.dur(g, wid)
	var p: Dictionary = g._prop("sack", 0.0, 0.0, [], false, "drop", {"wid": wid, "dur": top / 2 + 1, "label": g.WEAPONS[wid]["name"], "time": 0.4})
	p["name"] = "weapon_drop"
	p["pos"] = g._slide(e.pos, (g.hero.pos - e.pos) * 0.55, 10.0)
	g._float("Выбил из рук!", e.pos + Vector2(-50, -112), Color("ffd28a"))
	g.fx.ring(e.pos + Vector2(0, -44), 8.0, 40.0, Color("ffe0a0"), 0.2, 4.0)


# кнут стягивает товар с прилавка и подтаскивает добычу с пола
static func _snatch(g) -> void:
	var h = g.hero
	var reach: float = float(g._weapon_def()["range"]) + 22.0
	var best = null
	for p in g.props:
		if p["taken"] or not p["kind"] in ["trade", "loot", "drop"]:
			continue
		if p["kind"] == "trade" and (p["goods"] as Array).is_empty() or p["kind"] == "loot" and not (p["cols"] as Array).is_empty():
			continue
		var to: Vector2 = p["pos"] - h.pos
		if to.length() > reach or to.length() < 46.0 or absf(angle_difference(h.face, to.angle())) > 0.32 + 18.0 / to.length():
			continue
		if not g.lvl.los(h.pos, p["pos"]):
			continue
		if best == null or to.length() < best["pos"].distance_to(h.pos):
			best = p
	if best == null:
		return
	if best["kind"] != "trade":
		best["pos"] = g._slide(h.pos, h.pos.direction_to(best["pos"]) * 26.0, 8.0)
		Art.tug(g, best["pos"])
		return
	var m = best.get("m")
	var seen := false
	if m != null and not m.dead and m.stun <= 0.0 and m.state == "watch":
		var to: Vector2 = h.pos - m.pos
		seen = to.length() < 320.0 and absf(angle_difference(m.face, to.angle())) < 1.15 and g._los(m.pos, h.pos)
	Art.tug(g, best["pos"])
	h.steal = {"kind": "stall", "obj": best, "m": m, "id": best["goods"][0], "t": 0.0, "total": 0.3, "notice": 1.0 if seen else 0.0}
	g._update_stall_theft(0.0)
	h.steal = null


# ---------- супер-удары ----------

static func strike(g) -> bool:
	var h = g.hero
	if h.feat == "":
		return false
	var w: String = h.feat
	var f: Dictionary = LIST[w]
	var def: Dictionary = g._weapon_def()
	var dmg: int = int(f.get("dmg", 1)) + g.smithy.edge(g)
	if g._starving():
		dmg = maxi(1, dmg - 1)
	g.fx.by = g.fx.way(def)
	g.fx.fine = true
	if f["how"] != "hush":
		g._noise(h.pos, float(def["noise"]) * 1.3, true)
	var dir := Vector2.from_angle(h.face)
	var hits := 0
	match f["how"]:
		"throw":
			g.Javelin.cast(g, w, dmg)
			g.fx.by = ""
			g.fx.fine = false
			return true
		"ring", "stars", "quake":
			var r: float = f["r"]
			for e in _near(g, r):
				var to: Vector2 = e.pos - h.pos
				if f["how"] == "stars":
					Art.star(g, e.pos)
				land(g, e, dmg, to.normalized(), dict(f, {"over": f["how"] != "ring" or f.has("glow"), "push": f.get("push", 260.0)}))
				hits += 1
			if f["how"] == "quake":
				Art.quake(g, h.pos + dir * 40.0, r)
				g._noise(h.pos, 7.0, true)
			else:
				Art.ring(g, w, r, f)
			g._smash_around(r * 0.8, 6.3)
		"line", "rift":
			for e in _lane(g, float(f["far"]), float(f["wide"])):
				if f.has("crack") and e.type == "shield":
					e.brk_t = 6.0
				land(g, e, dmg, dir, dict(f, {"over": f["how"] == "rift"}))
				hits += 1
			Art.line(g, w, f, _clear(g, dir, float(f["far"])))
			g._smash_around(float(f["far"]), 0.5)
			if f["how"] == "rift":
				g._noise(h.pos + dir * 120.0, 7.0, true)
		"one", "hush":
			var e = _front(g, float(f["far"]))
			Art.one(g, w, f, e)
			if e != null:
				hits = 1
				var full: int = e.hp
				if f.has("crack") and e.type == "shield":
					e.brk_t = 6.0
				if f["how"] == "hush" and e.state != "chase" and not g._is_civ(e) and not e.job.has("brain"):
					_silent(g, e, dir)
				else:
					land(g, e, dmg, dir, dict(f, {"over": f.get("over", false)}))
				if f.has("bleed") and e.hp < full and not e.dead and not g._is_civ(e):
					e.job["bleed"] = [int(f["bleed"]), 0.9]
			else:
				g._smash_around(float(f["far"]), 1.2)
			g.Copper.after(g, w, e, dir)
			g.Relics.after(g, w, e, dir)
		"reap":
			for e in _near(g, float(f["far"])):
				var to: Vector2 = e.pos - h.pos
				if absf(angle_difference(h.face, to.angle())) > float(f["arc"]) * 0.5:
					continue
				land(g, e, dmg, to.normalized(), {"over": true, "stun": 0.6})
				if not e.dead and not e.job.get("big", false):
					e.kb = -to.normalized() * minf(980.0, maxf(0.0, to.length() - 44.0) * 9.5)
				hits += 1
			Art.reap(g, f)
		"lasso":
			var e = _first(g, float(f["far"]), 34.0)
			Art.lasso(g, f, e)
			g._sfx("whip", null, 2.0)
			if e != null:
				hits = 1
				land(g, e, 1, dir, {"over": true, "stun": 2.3})
				if not e.dead and not e.job.get("big", false):
					e.windup = 0.0
					e.kb = -dir * minf(620.0, maxf(0.0, e.pos.distance_to(h.pos) - 60.0) * 6.0)
					e.job["felled"] = 2.3
					g._float("Свалил!", e.pos + Vector2(-30, -104), Color("ffd28a"))
				_disarm(g, e)
		"hurl":
			h.hurl = {"dir": dir, "t": 0.0, "dur": 0.42, "far": _clear(g, dir, float(f["far"])), "hit": null, "at": h.pos}
			g._sfx("chain", null, 1.0)
			Art.hurl(g, h.hurl)
		"glare", "trip", "gong": hits = g.Copper.strike(g, w, f, dmg)
		"fork", "gale": hits = g.NewArms.super_strike(g, w, f, dmg)
		"shot":
			if not g.NewArms.shoot(g, dmg, true):
				_shoot(g, w, f, dmg)
			hits = 0
	if hits > 0:
		g._impact({"quake": 0.07, "rift": 0.08, "fork": 0.08, "gong": 0.07, "one": 0.07, "stars": 0.05}.get(f["how"], 0.045))
		g.shake = maxf(g.shake, 0.3)
	if f["how"] != "hurl":
		g._use_weapon()
	g.fx.by = ""
	g.fx.fine = false
	h.feat = ""
	return true


static func dict(a: Dictionary, b: Dictionary) -> Dictionary:
	var c := a.duplicate()
	c.merge(b, true)
	return c


# попадание супера: со спины по тому, кто не ждёт, по-прежнему сразу насмерть
static func land(g, e, dmg: int, dir: Vector2, o: Dictionary) -> void:
	var h = g.hero
	var to: Vector2 = e.pos - h.pos
	if h.feat != "" and e.state != "chase" and e.alert < 0.95 and not g._is_civ(e) and not e.job.has("brain") and absf(angle_difference(e.face, to.angle())) < g._behind_angle() and not long_arm(g):
		_silent(g, e, dir)
		return
	var over: bool = o.get("over", false) and g._shield_blocks(e, dir)
	g._hurt_enemy(e, dmg, Vector2.ZERO if over else dir, 0.0)
	if over:
		e.kb = dir * 260.0
		g.fx.hit(g, e, dmg, dir)
	elif g._shield_blocks(e, dir):
		return
	if e.dead:
		return
	if float(o.get("stun", 0.0)) > 0.0 and not e.job.get("bossy", false):
		e.stun = maxf(e.stun, float(o["stun"]))
		e.windup = 0.0
	if float(o.get("push", 0.0)) > 0.0:
		e.kb = dir * float(o["push"])


static func _silent(g, e, dir: Vector2) -> void:
	g.stat["backstab"] += 1
	g._float("Тихо!", e.pos + Vector2(0, -90), Color("7ee0ff"))
	g._kill_enemy(e, true)
	g.Hush.sink(g, e)
	g._noise(e.pos, 0.4, true)
	g._fx_burst(e.pos + Vector2(0, -40), 5, Color(0.6, 0.1, 0.1, 0.8), 60.0, 0.5)


static func _reach(g, e) -> bool:
	var h = g.hero
	return not e.dead and (h.pos.distance_to(e.pos) < 30.0 or g.lvl.los(h.pos, e.pos) and not g._pillared(h.pos, e.pos)) and not (g.night.on and g.night.spares(g, e, 100.0))


static func _near(g, r: float) -> Array:
	return g.enemies.filter(func(e): return e.pos.distance_to(g.hero.pos) < r + 14.0 and _reach(g, e))


# все на прямой
static func _lane(g, far: float, wide: float) -> Array:
	var h = g.hero
	var dir := Vector2.from_angle(h.face)
	return g.enemies.filter(func(e):
		var to: Vector2 = e.pos - h.pos
		var k := to.dot(dir)
		return k > -6.0 and k < far + 14.0 and minf(absf(to.cross(dir)), absf((to + Vector2(0, -30)).cross(dir))) < wide + 12.0 and _reach(g, e))


static func _first(g, far: float, wide: float):
	var all := _lane(g, far, wide)
	all.sort_custom(func(a, b): return a.pos.distance_to(g.hero.pos) < b.pos.distance_to(g.hero.pos))
	return null if all.is_empty() else all[0]


# тот, кто прямо перед вором
static func _front(g, far: float):
	var best = null
	for e in _near(g, far):
		var to: Vector2 = e.pos - g.hero.pos
		if to.length() > 28.0 and absf(angle_difference(g.hero.face, to.angle())) > 0.85:
			continue
		if best == null or to.length() < best.pos.distance_to(g.hero.pos):
			best = e
	return best


# докуда по прямой нет стены
static func _clear(g, dir: Vector2, far: float) -> float:
	var h = g.hero
	var k := 20.0
	while k < far and g.lvl.los(h.pos, h.pos + dir * (k + 8.0)):
		k += 8.0
	return minf(k, far)


# --- рывки ---

static func _dash(g, w: String, f: Dictionary, aim: Vector2) -> void:
	var h = g.hero
	var dir: Vector2 = h.pos.direction_to(aim)
	if dir.is_zero_approx():
		dir = Vector2.from_angle(h.face)
	var breath: float = h.breath
	Leaps._go(g, "rush", dir, h.pos, 0.0)
	h.breath = breath
	h.leap["far"] = float(f["far"])
	if f.has("long"):
		h.dodge_duration = f["long"]
		h.roll_t = f["long"]
	h.inv_t = maxf(h.inv_t, 0.26)
	h.dash = {"w": w, "past": [], "from": h.pos, "cut": []}
	h.atk_cd = float(g._weapon_def()["cd"]) + 0.15
	h.primed = false
	g._sfx(g.ears.swing(g._weapon_def()), null, 0.0, 0.08)
	Art.dash(g, w, f, dir)


static func _dash_step(g, dt: float) -> void:
	var h = g.hero
	var q: Dictionary = h.dash
	var f: Dictionary = LIST[q["w"]]
	var dmg: int = int(f["dmg"]) + g.smithy.edge(g)
	g.fx.by = g.fx.way(g._weapon_def())
	g.fx.fine = true
	h.feat = q["w"]
	var mine: Array = q["past"]
	for e in _near(g, 46.0):
		if e in mine:
			continue
		mine.append(e)
		var dir: Vector2 = h.roll_dir
		if f.get("ram", false):
			land(g, e, dmg, dir, {"over": true, "stun": f["stun"], "push": 640.0})
			g._sfx("block", e.pos)
		else:
			land(g, e, dmg, dir, {"push": 60.0, "over": f.get("over", false)})
			if int(f["cuts"]) > 1 and not e.dead:
				(q["cut"] as Array).append([e, 0.13])
		Art.cut(g, q["w"], e.pos, dir)
		g._impact(0.04)
		g._use_weapon()
	h.feat = ""
	for c in q["cut"]:
		c[1] -= dt
		if c[1] <= 0.0 and not c[0].dead:
			g._hurt_enemy(c[0], dmg, Vector2.ZERO, 0.0)
			Art.cut(g, q["w"], c[0].pos, h.roll_dir.rotated(1.2))
	q["cut"] = (q["cut"] as Array).filter(func(c): return c[1] > 0.0)
	g.fx.by = ""
	g.fx.fine = false
	if h.roll_t <= 0.0 and (q["cut"] as Array).is_empty() or h.dead:
		h.dash = {}
		h.slid = 0.4


static func _pounce(g, w: String, f: Dictionary, aim: Vector2) -> void:
	var h = g.hero
	h.feat = ""
	h.primed = false
	var prey = null
	for e in _near(g, float(f["far"])):
		var to: Vector2 = e.pos - h.pos
		if absf(angle_difference(h.face, to.angle())) < 0.6 and not g._is_civ(e) and (prey == null or to.length() < prey.pos.distance_to(h.pos)):
			prey = e
	var dir: Vector2 = h.pos.direction_to(prey.pos if prey != null else aim)
	var to := Vector2.INF
	var want: float = clampf(h.pos.distance_to(prey.pos) - 22.0, 20.0, 260.0) if prey != null else 150.0
	while want >= 20.0:
		if Leaps._way(g, h.pos, h.pos + dir * want):
			to = h.pos + dir * want
			break
		want -= 14.0
	if not to.is_finite():
		g._start_attack(aim)
		return
	var breath: float = h.breath
	Leaps._go(g, "somersault", dir, to, 58.0)
	h.breath = breath
	h.dodge_duration = 0.40
	h.roll_t = 0.40
	h.pounce = {"e": prey, "w": w}
	h.atk_cd = 0.6


static func _pounce_land(g) -> void:
	var h = g.hero
	var f: Dictionary = LIST[h.pounce["w"]]
	var e = h.pounce["e"]
	h.pounce = {}
	Art.claw_land(g)
	if e == null or e.dead or e.pos.distance_to(h.pos) > 92.0:
		return
	var dir: Vector2 = h.pos.direction_to(e.pos)
	h.face = dir.angle()
	if e.state != "chase" and e.alert < 0.95 and not e.job.has("brain"):
		_silent(g, e, dir)
	else:
		g.fx.by = "cut"
		land(g, e, int(f["dmg"]) + g.smithy.edge(g), dir, {"over": true, "stun": f["stun"], "push": 160.0})
		g.fx.by = ""
	g._impact(0.05)
	g._use_weapon()


# --- пока держит полную ---

static func _hold(g, w: String, dt: float) -> void:
	var h = g.hero
	h.spun += dt
	match w:
		"flail":
			h.lash_t -= dt
			if h.lash_t <= 0.0:
				h.lash_t = 0.34
				g._sfx("sw_heavy", null, -3.0, 0.08)
				g._sfx("chain", null, -4.0)
				g._noise(h.pos, 3.4, true)
				_whirl_hit(g, whirl_r(h), 1, 150.0)
			if h.spun > FLAIL_MAX:
				h.charge = 0.0
				h.primed = true
				h.numb_t = maxf(h.numb_t, 1.1)
				g._float("Голова кругом…", h.pos + Vector2(-60, -108), Color("ffd08a"))
		"staff":
			for p in g.projs:
				if p["own"] == "enemy" and p["pos"].distance_to(h.pos) < 74.0:
					p["own"] = "hero"
					p["vel"] = -p["vel"] * 1.15
					p["dmg"] = 2
					p["life"] = 1.2
					g._clash(p["pos"] + Vector2(0, -26), h.face)
					g._float("Отбил!", h.pos + Vector2(-26, -112), Color("ffe6a0"))


static func whirl_r(h) -> float:
	return lerpf(FLAIL_R[0], FLAIL_R[1], smoothstep(0.0, 1.0, h.spun / FLAIL_LONG))


static func _whirl_hit(g, r: float, dmg: int, push: float) -> void:
	var h = g.hero
	g.fx.by = "blunt"
	for e in _near(g, r):
		land(g, e, dmg + (g.smithy.edge(g) if dmg > 1 else 0), h.pos.direction_to(e.pos), {"over": true, "push": push, "stun": 0.25 if dmg == 1 else 0.9})
		g._use_weapon()
	g.fx.by = ""
	g._smash_around(r * 0.8, 6.3)


static func _whirl_end(g) -> void:
	var h = g.hero
	var r := whirl_r(h)
	h.feat = ""
	h.primed = false
	h.atk_cd = 0.7
	g._sfx("sw_heavy", null, 0.0, 0.05)
	g._noise(h.pos, 5.0, true)
	_whirl_hit(g, r + 10.0, 2, 560.0)
	Art.ring(g, "flail", r + 10.0, LIST["flail"])
	g.shake = maxf(g.shake, 0.3)


# --- гиря на цепи: туда и обратно ---

static func hurl_at(h) -> Vector2:
	var q: Dictionary = h.hurl
	var u: float = clampf(q["t"] / q["dur"], 0.0, 1.0)
	var k: float = smoothstep(0.0, 0.42, u) if u < 0.5 else 1.0 - smoothstep(0.5, 1.0, u)
	return h.pos + q["dir"] * (22.0 + (float(q["far"]) - 22.0) * k)


static func _hurl_step(g, dt: float) -> void:
	var h = g.hero
	var q: Dictionary = h.hurl
	q["t"] += dt
	var at := hurl_at(h)
	var f: Dictionary = LIST["kisten"]
	if q["hit"] == null and q["t"] < q["dur"] * 0.6:
		for e in g.enemies:
			if e.dead or minf(e.pos.distance_to(at), (e.pos + Vector2(0, -26)).distance_to(at)) > 30.0:
				continue
			q["hit"] = e
			q["far"] = maxf(30.0, at.distance_to(h.pos))
			q["t"] = q["dur"] * 0.5
			g.net.acts.tell(g, "caught", "kisten", at, q["far"])
			g.fx.by = "blunt"
			g.fx.fine = true
			land(g, e, int(f["dmg"]) + g.smithy.edge(g), q["dir"], {"over": true, "stun": f["stun"], "push": 420.0})
			if not e.dead and not e.job.get("big", false):
				e.job["felled"] = f["stun"]
			g.fx.by = ""
			g.fx.fine = false
			g._impact(0.06)
			g.juice.star(at + Vector2(0, -26), 44.0, Color("ffd890"))
			g._use_weapon()
			break
	q["at"] = at
	if q["t"] >= q["dur"]:
		h.hurl = {}


# --- выстрелы ---

static func _shoot(g, w: String, f: Dictionary, dmg: int) -> void:
	var h = g.hero
	var dir: Vector2 = g._shot_dir()
	if dir.is_zero_approx():
		dir = Vector2.from_angle(h.face)
	h.fired = true
	Art.fire(g, dir, true)
	var lift: float = g.SHOT_LIFT
	var shot := func(d: Vector2, kind: String, fast: float, life: float) -> void:
		g.projs.append({"pos": h.pos + d * 16.0, "vel": d * fast, "dmg": dmg, "own": "hero", "kind": kind, "life": life, "lift": lift, "feat": w, "past": [], "pierced": null})
	match w:
		"bow":
			shot.call(dir, "arrow", 1080.0, 1.3)
		"crossbow":
			shot.call(dir, "bolt", 1120.0, 1.1)
		_:
			var wide: bool = w == "scatter"
			h.kb = -dir * (520.0 if wide else 220.0)
			if wide:
				for n in 7:
					shot.call(dir.rotated((n - 3) * 0.13), "ball", 820.0, 0.36)
			else:
				shot.call(dir, "ball", 1300.0, 0.9)


# попал снарядом супера; true — летит дальше
static func flies(g, p: Dictionary, e) -> bool:
	var f: Dictionary = LIST[p["feat"]]
	var dir: Vector2 = p["vel"].normalized()
	(p["past"] as Array).append(e)
	land(g, e, int(p["dmg"]), dir, f)
	g._impact(0.03)
	if p["past"].size() < int(f["goes"]):
		return true
	p["life"] = 0.0
	return false


# стрела из темноты в того, кто не ждёт, бьёт вдвое
static func hidden(g, p: Dictionary, e, unaware: bool) -> int:
	if p["kind"] == "arrow" and unaware and not g._is_civ(e) and g._light_at(g.hero.pos) < 0.32:
		g._float("Из темноты!", e.pos + Vector2(-40, -112), Color("9affc8"))
		return int(p["dmg"]) * 2
	return int(p["dmg"])


# раскрученный камень отскакивает в соседа
static func hop(g, p: Dictionary, e) -> void:
	if not p.get("hop", false):
		return
	var next = null
	for o in g.enemies:
		if o != e and not o.dead and not g._is_civ(o) and o.pos.distance_to(e.pos) < 230.0 and g.lvl.los(e.pos, o.pos) and (next == null or o.pos.distance_to(e.pos) < next.pos.distance_to(e.pos)):
			next = o
	if next == null:
		return
	var dir: Vector2 = e.pos.direction_to(next.pos)
	g.projs.append({"pos": e.pos + dir * 30.0, "vel": dir * 700.0, "dmg": 1, "own": "hero", "kind": "stone", "life": 0.5, "stun": 1.2, "lift": g.SHOT_LIFT})
	g._float("Рикошет!", e.pos + Vector2(-34, -118), Color("f0e6d0"))
	g.fx.ring(e.pos + Vector2(0, -40), 6.0, 34.0, Color("f0e6d0"), 0.18, 4.0)


# ---------- каждый кадр ----------

static func tick(g, dt: float) -> void:
	var h = g.hero
	h.slid = maxf(0.0, h.slid - dt)
	h.streak_t -= dt
	if h.streak_t <= 0.0 and h.streak > 0 and id(g) == "twin":
		h.streak = 0
	h.run_t = h.run_t + dt if h.moving and not h.sneaking and h.charge <= 0.0 else (h.run_t if h.atk_t > 0.0 else 0.0)
	if not h.dash.is_empty():
		_dash_step(g, dt)
	g.Relics.tick(g, dt)
	if not h.pounce.is_empty() and h.roll_t <= 0.0:
		_pounce_land(g)
	if not h.hurl.is_empty():
		_hurl_step(g, dt)
	for e in g.enemies:
		if e.dead:
			continue
		if e.job.has("felled"):
			e.job["felled"] -= dt
			if e.job["felled"] <= 0.0 or e.stun <= 0.0:
				e.job.erase("felled")
		if e.job.has("bleed"):
			_bleed(g, e, dt)
	Art.tick(g, dt)


# глубокая рана: теряет здоровье, замах медленнее
static func _bleed(g, e, dt: float) -> void:
	var q: Array = e.job["bleed"]
	q[1] -= dt
	if e.windup > 0.0:
		e.windup += dt * 0.35
	if q[1] > 0.0:
		return
	q[0] -= 1
	q[1] = 1.0
	if q[0] <= 0:
		e.job.erase("bleed")
	e.flash = 0.12
	g._fx_burst(e.pos + Vector2(0, -44), 5, Color("c8323c"), 70.0, 0.5)
	g._float("-10", e.pos + Vector2(8, -84), Color("ff8a80"))
	e.hp -= 1
	if e.hp <= 0:
		g._kill_enemy(e, false)
