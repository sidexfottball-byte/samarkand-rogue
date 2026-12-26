extends RefCounted
# Как едят: вор, гости чайханы, люди на Базаре и дома. Плов и манты берут рукой с блюда, шурпу пьют из косы, лагман тянут из косы,
# шашлык и лепёшку кусают. Движения dine, sup, gnaw сняты в Blender (tools/blender/moves.py), сама еда рисуется здесь по ладони.
# Любую готовую еду можно съесть сразу (J), унести в сумке или стащить с чужого стола, прилавка и подноса.
const HOW := {"plov": "dine", "manty": "dine", "lagman": "pull", "shurpa": "sup", "shashlik": "gnaw", "samsa": "gnaw", "baliq": "gnaw", "qsamsa": "gnaw", "kompot": "sup", "shirguruch": "sup", "barak": "dine", "non": "gnaw", "melon": "gnaw", "grapes": "gnaw", "quruq": "gnaw", "yongoq": "gnaw", "tuzbaliq": "gnaw"}
const STAND := 3.4          # секунд на ногах
const SEATED := 6.6         # за столом
const FPS := 9.0
const FRAMES := 10
const QUICK := 8.0          # столько держится подсказка «X съесть»
const NAMES := {"Лепёшка": "non", "Лепёшка погонщика": "non", "Виноград": "grapes", "Дыня": "melon", "Плов": "plov"}
const TABLE := ["plov", "manty", "lagman", "shashlik"]      # что стоит у гостей чайханы
const AWAY := [8.0, 5.0]    # гости за столом: круг и когда отвернутся

static var now := {}        # что вор ест: id, t, total, seat, back, view
static var quick := {}      # последняя взятая еда: it, t
static var plates := {}     # кто из людей что ест


static func restore() -> void:
	crumbs = 0.0
	mended = {}
	now = {}
	quick = {}
	plates = {}


static func on() -> bool:
	return not now.is_empty()


static func seated() -> bool:
	return on() and now["seat"] != Vector2.INF


# ---------- сытость и сердечки ----------

# Любая еда лечит. Всё, что вор ест, идёт сюда: сытость, вода и сердечки разом, иначе где-нибудь опять забудут полечить.
# heal меньше нуля — перекус без своей силы (миска с подноса, яблоко, морковь): каждые CRUMB сытости дают сердце
const CRUMB := 10.0
static var crumbs := 0.0
static var mended := {}     # какие сердца только что наполнились: from, to, t


static func feed(g, fill: float, heal := -1, wet := 0.0) -> int:
	var h = g.hero
	g.hunger = minf(100.0, g.hunger + fill + (10.0 * g.Yard.Burrow.Grow.plus("music") if g.mode == "lair" else 0.0))
	if wet > 0.0:
		g.Needs.water = minf(100.0, g.Needs.water + wet)
	h.faint_cd = maxf(h.faint_cd, g.Needs.WARN + 4.0)
	if h.hp >= h.max_hp or h.dead:
		crumbs = 0.0
		return 0
	if heal < 0:
		crumbs += fill
		heal = int(crumbs / CRUMB)
		crumbs -= heal * CRUMB
	var n := mini(heal, h.max_hp - h.hp)
	if n > 0:
		h.hp += n
		mended = {"from": h.hp - n, "to": h.hp, "t": 0.9}
	return n


# хвост подписи: сколько сердечек вернулось
static func hearts(n: int) -> String:
	return "  +%d ♥" % n if n > 0 else ""


# сытый, но раненый поесть может: ради сердечек
static func full(g) -> bool:
	return g.hunger >= 99.0 and g.hero.hp >= g.hero.max_hp


# ---------- вор ест ----------

# seat — место за столом: вор садится, back — куда встанет
static func begin(g, id: String, seat := Vector2.INF, view := 0.25) -> void:
	var h = g.hero
	var sit := seat != Vector2.INF
	now = {"id": id, "t": 0.0, "total": SEATED if sit else STAND, "seat": seat, "back": h.pos, "view": view}
	h.eat_t = now["total"]
	if sit:
		h.pos = seat
		g._sfx("rustle", null, -8.0)


static func stop(g) -> void:
	if not on():
		return
	if seated() and g.mode == "play":
		g.hero.pos = now["back"]
	now = {}
	g.hero.eat_t = 0.0


static func tick(g, dt: float) -> void:
	auto(g, dt)
	if not mended.is_empty():
		mended["t"] -= dt
		if mended["t"] <= 0.0:
			mended = {}
	if not quick.is_empty():
		quick["t"] -= dt
		if quick["t"] <= 0.0 or not quick["it"] in g.hero.inv:
			quick = {}
	if not on():
		return
	var h = g.hero
	var was: int = int(now["t"] * FPS / FRAMES)
	now["t"] += dt
	if int(now["t"] * FPS / FRAMES) != was and now["t"] < now["total"] - 0.3:
		g._sfx("eat", null, -7.0)
	var act: bool = h.atk_t > 0.0 or h.roll_t > 0.0 or h.hurt_t > 0.0 or h.dead or h.faint_t > 0.0 or h.steal != null or h.pick != null
	if seated():
		h.pos = now["seat"]
		h.kb = Vector2.ZERO
		h.moving = false
		h.face = now["view"]
		act = act or now["t"] > 0.4 and (g.inp["move"].length() > 0.3 or g.inp["interact"])
	if act or now["t"] >= now["total"]:
		stop(g)


static func beat() -> int:
	return int(now["t"] * FPS) % FRAMES if on() else 0


# какое движение снято для этой еды
static func anim(id: String, b: int) -> String:
	var how: String = HOW.get(id, "gnaw")
	if how == "pull":
		return "dine"
	return how


static func hero_anim() -> String:
	return anim(now["id"], 0)


# вор в доме за столом: видно по пояс, как гостей. true — нарисован
static func draw_hero(g) -> bool:
	if not g.Pix.Hero3D.on:
		return false
	if g.net.swapped:                 # друг за чужим столом
		var q: Dictionary = g.hero.show
		if not q.get("seated", false) or not HOW.has(q.get("thing", "")):
			return false
		person(g, g.world, g._hero_style(), g.hero.face, q["thing"], int(q["frame"]) % FRAMES, g.hero.pos + Vector2(0, -16), g.hero.pos.y - 36.0, q["part"])
		return true
	if not seated():
		return false
	var at: Vector2 = now["seat"] + Vector2(0, -16)
	person(g, g.world, g._hero_style(), now["view"], now["id"], beat(), at, now["seat"].y - 36.0, now["t"] / now["total"])
	return true


# человек с едой целиком: тело, блюдо и кусок. clip — ниже этой черты не видно (скатерть)
static func person(g, c: CanvasItem, style: String, face: float, id: String, b: int, at: Vector2, clip := INF, done := 0.0) -> void:
	var move := anim(id, b)
	var far: bool = String(g.Pix.Thief.facing(Vector2.from_angle(face))[0]) in ["ne", "up"]
	if far:
		food(g, c, style, move, b, face, at, id, done)
	if clip == INF:
		g._spr_rig(style, face, move, b, at)
	else:
		g._spr_rig_clip(style, face, move, b, at, clip)
	if not far:
		food(g, c, style, move, b, face, at, id, done)


# ---------- еда в руках ----------

# левая ладонь под блюдом: точка кадра по сторонам
const PLATE := {"down": Vector2(31, 36), "se": Vector2(41, 35), "right": Vector2(44, 34), "ne": Vector2(41, 33), "up": Vector2(31, 33)}

static func food(g, c: CanvasItem, style: String, move: String, b: int, face: float, at: Vector2, id: String, done := 0.0) -> void:
	var df: Array = g.Pix.Thief.facing(Vector2.from_angle(face))
	var dir: String = df[0]
	var side := -1.0 if df[1] else 1.0
	var hand: Vector2 = g._hand(style, move, b, face, at)
	var left := 0 if done < 0.4 else (1 if done < 0.75 else 2)
	match move:
		"dine":
			var p: Vector2 = PLATE[dir]
			var dish := at + Vector2((p.x - 31.0) * 1.5 * side, p.y * 1.5 - 90.0)
			art(c, ("bowl_" if id == "lagman" else "plate_") + id, dish, left, side < 0.0)
			if b < 2 or b > 6 or dir in ["ne", "up"]:
				return
			if id == "lagman":           # лапша тянется из косы ко рту
				var top := hand + Vector2(side * 1.5, 1.5)
				var n := maxi(1, int((dish.y - 6.0 - top.y) / 1.5))
				for k in n:
					var q := top.lerp(dish + Vector2(0, -6), float(k) / n) + Vector2(sin(k * 0.9 + b) * 1.2, 0)
					dot(c, q, Color("f6dfa0") if k % 3 else Color("d9b060"))
					dot(c, q + Vector2(3.0, 1.5), Color("eccb80"))
				return
			var bit := {"plov": [Color("f2b544"), Color("d9822e"), Color("fbe3a0")], "manty": [Color("fbf0dc"), Color("e2c9a4"), Color("fbf0dc")]}
			var cs: Array = bit.get(id, bit["plov"])
			dot(c, hand + Vector2(-1.5, -3.0), cs[0]); dot(c, hand + Vector2(0, -3.0), cs[2]); dot(c, hand + Vector2(1.5, -1.5), cs[1]); dot(c, hand + Vector2(-1.5, -1.5), cs[1]); dot(c, hand + Vector2(0, -1.5), cs[0])
		"sup":
			var mid: Vector2 = hand + {"down": Vector2(-5.5 * side, 0), "se": Vector2(-4.0 * side, 0), "right": Vector2(1.5 * side, 0)}.get(dir, Vector2(-5.0 * side, -2))
			if dir == "up" or dir == "ne":
				return
			var up := b in [4, 5, 6, 7]
			art(c, "bowl_up" if up else "bowl_" + id, mid + Vector2(0, 4.5 if not up else 3.0), left, side < 0.0)
			if not up:
				for k in 2:              # пар
					var ph := fmod(g.time * 0.9 + k * 0.5, 1.0)
					dot(c, mid + Vector2(-3 + k * 6 + sin(ph * 6.0) * 2.0, -9.0 - ph * 13.0), Color(1, 1, 1, 0.55 * (1.0 - ph)))
		"gnaw":
			if dir == "up" or dir == "ne":
				return
			if id == "shashlik":
				stick(c, hand, side, dir, b, done)
			else:
				art(c, "bite_" + id, hand + Vector2(-3.0 * side, 0), left, side < 0.0)


static func dot(c: CanvasItem, p: Vector2, col: Color, w := 1.5) -> void:
	c.draw_rect(Rect2((p / 1.5).floor() * 1.5, Vector2(w, 1.5)), col)


# шампур: держат за кольцо, мясо у рта, куски убывают
static func stick(c: CanvasItem, hand: Vector2, side: float, dir: String, b: int, done: float) -> void:
	var up := b in [3, 4, 5, 6, 7]
	var v := Vector2(-side, -0.12).normalized()          # куда смотрит остриё
	var from := hand - v * 4.5
	if dir == "right":
		v = Vector2(-side, -0.45).normalized() if up else Vector2(side * 0.45, -1.0).normalized()
		from = hand - v * (21.0 if up else 4.5)
	elif not up:
		v = Vector2(side * 0.3, -1.0).normalized()
		from = hand - v * 4.5
	for k in 21:
		dot(c, from + v * k * 1.5, Color("4a4652") if k in [0, 20] else Color("d6d9e2"))
	var left := 4 - int(done * 4.0)
	for k in left:
		var at := from + v * (10.5 + k * 5.6)
		at = (at / 1.5).round() * 1.5
		var meat := k % 2 == 0 or k == 3
		c.draw_rect(Rect2(at + Vector2(-3, -3), Vector2(6, 6)), Color("2c1716"))
		c.draw_rect(Rect2(at + Vector2(-1.5, -3), Vector2(4.5, 4.5)), Color("8a4326") if meat else Color("f0dcae"))
		c.draw_rect(Rect2(at + Vector2(-1.5, -3), Vector2(3, 1.5)), Color("c87443") if meat else Color("fff6dc"))


# ---------- маленькая посуда в ладони: точка — полтора пикселя экрана ----------

const INK := {"K": "3a2a3a", "W": "fbf6ea", "w": "d9cdbd", "b": "3f74b4", "r": "c8503c", "t": "2f8f8a",
	"y": "f2b544", "o": "d9822e", "i": "fbe3a0", "m": "7a4028", "M": "b0693e", "g": "5f9a48", "s": "c8763a", "S": "e8a04c", "d": "f8ead0", "D": "e0c49c", "n": "d99a48", "N": "f0c070", "p": "5a3a7a", "P": "8a62ac", "u": "f2a03c", "G": "7fae52"}
const SHAPES := {
	"plate_plov": ["......mMMm......", "....yoyMiyoy....", "...yiyoyyiyoyy..", ".KWWoyyoyyoyWWK.", "KWbWWyoyyoyWWbWK", ".KKwWbWWWWbWwKK.", "...KKKKKKKKKK..."],
	"plate_manty": ["......dDd.......", "....dDd.dDdD....", "...dddDdddDdd...", ".KWWDDdDDDdDWWK.", "KWtWWgWWWgWWWtWK", ".KKwWtWWWWtWwKK.", "...KKKKKKKKKK..."],
	"plate_shashlik": ["................", "...mMmdmMmdmM...", "...MmmDMmmDMm...", ".KWWgWWWgWWWWWK.", "KWrWWWWWWWWWWrWK", ".KKwWrWWWWrWwKK.", "...KKKKKKKKKK..."],
	"bowl_lagman": ["....mMggm.....", ".KKiyiriyiKKK.", "KWiyiyyriyiyWK", "KWWWWWWWWWWWwK", "KWrWrWrWrWrWwK", ".KWWWWWWWWWwK.", "..KKWWWWWwKK..", "....KKKKKK...."],
	"bowl_shurpa": ["......mM......", ".KKSssgsSsKKK.", "KWSsSssusSssWK", "KWWWWWWWWWWWwK", "KWbWbWbWbWbWwK", ".KWWWWWWWWWwK.", "..KKWWWWWwKK..", "....KKKKKK...."],
	"bowl_kompot": ["..............", ".KKrrrurrrKKK.", "KWrrurrrrurrWK", "KWWWWWWWWWWWwK", "KWbWbWbWbWbWwK", ".KWWWWWWWWWwK.", "..KKWWWWWwKK..", "....KKKKKK...."],
	"bowl_shirguruch": ["......yy......", ".KKddidddiKKK.", "KWdidddiddidWK", "KWWWWWWWWWWWwK", "KWtWtWtWtWtWwK", ".KWWWWWWWWWwK.", "..KKWWWWWwKK..", "....KKKKKK...."],
	"plate_barak": ["................", "....iyi..iyi....", "...diyid.iyid...", ".KWdiiiddiiidWK.", "KWtWWgWWWgWWWtWK", ".KKwWtWWWWtWwKK.", "...KKKKKKKKKK..."],
	"bowl_up": ["...KKKKKKKK...", ".KKWWWWWWWWKK.", "KWWWWWWWWWWWwK", "KWbWbWbWbWbWwK", "KWWWWWWWWWWwwK", ".KWWKKKKKKwwK.", "..KKwwwwwwKK..", "....KKKKKK...."],
	"bite_quruq": ["..KKKK..", ".KyrKyK.", "KyyKryyK", "KrKyyKrK", ".KKKKKK."],
	"bite_yongoq": ["..KKKK..", ".KnoinK.", "KniooinK", "KnoionnK", ".KKKKKK."],
	"bite_tuzbaliq": [".KKKK..K", "KWwWwKKw", "KKwWwWww", "KWwWwKKw", ".KKKK..K"],
	"bite_non": ["..KKKK..", ".KNNNNK.", "KNiNiNnK", "KNNnNNnK", ".KnnnnK.", "..KKKK.."],
	"bite_samsa": ["...KK...", "..KNnK..", ".KNnNnK.", "KNnNnnoK", "KKKKKKKK"],
	"bite_qsamsa": ["...KK...", "..KNnK..", ".KuunNK.", "KuonNnNK", "KKKKKKKK"],
	"bite_baliq": [".KKKK..K", "KNnnnKKn", "KiNoNonn", "KNnnnKKn", ".KKKK..K"],
	"bite_melon": ["KK....KK", "KuKKKKuK", "KuiuuiuK", ".KGuuGK.", "..KKKK.."],
	"bite_grapes": ["...g....", "..KKKK..", ".KPpPpK.", ".KpPpPK.", "..KPpK..", "...KK..."],
}
static var _tex := {}


static func art(c: CanvasItem, name: String, at: Vector2, left := 0, flip := false) -> void:
	if not SHAPES.has(name):
		name = "plate_plov"
	var key := "%s/%d" % [name, left]
	if not _tex.has(key):
		_tex[key] = ImageTexture.create_from_image(shape(name, left))
	var t: Texture2D = _tex[key]
	var sz := t.get_size() * 1.5
	var p := ((at - Vector2(sz.x * 0.5, sz.y * 0.55)) / 1.5).round() * 1.5
	c.draw_texture_rect(t, Rect2(p, Vector2(-sz.x if flip else sz.x, sz.y)), false)


# left: 0 полное, 1 половина съедена, 2 на донышке
static func shape(name: String, left: int) -> Image:
	var rows: Array = SHAPES[name]
	var w: int = rows[0].length()
	var im := Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in w:
			var ch: String = rows[y][x]
			if ch == ".":
				continue
			if left > 0 and not name in ["bowl_up"]:
				if name.begins_with("plate") and y < 5 and not ch in "KWwbrt":
					# горка тает сверху и сбоку
					if y < left + 1:
						continue
					if x > w - 5 - left * 2:
						if y < 3:
							continue
						ch = "W"
				elif name.begins_with("bowl") and y == 0:
					continue
				elif name.begins_with("bowl") and y == 1 and left == 2 and ch != "K":
					ch = "w"
				elif name.begins_with("bite") and x > w - 2 - left * 2:
					continue
			im.set_pixel(x, y, Color(INK[ch]))
	return im


# ---------- съесть, унести, стащить ----------

static func fresh(g, it: Dictionary) -> void:
	quick = {"it": it, "t": QUICK}


# еда из ячейки «Еда»: проголодался, рядом не гонятся — ест сам (27.12)
const PECKISH := 55.0
static var wait := 0.0


static func auto(g, dt: float) -> void:
	wait -= dt
	if wait > 0.0 or g.hunger > PECKISH or on():
		return
	wait = 1.0
	var h = g.hero
	if h.trade != null or g.Talk.on != null or not h.inv.any(func(it): return it["k"] == "food" and it.get("pin", false) and not it.get("bad", false)):
		return
	if g.Bosses.on(g) or g.enemies.any(func(e): return e.state == "chase" and not e.dead and not e.gone and not e.far):
		return
	quick = {}
	bite(g)


# X: съесть только что взятое, а нет его, так лучшее из сумки
static func bite(g) -> bool:
	var h = g.hero
	if on() or h.dead or h.faint_t > 0.0 or h.hide != null or h.steal != null or h.pick != null or h.atk_t > 0.0 or h.roll_t > 0.0 or g.Bath.on and g.Bath.soak >= 0.0:
		return false
	var it = quick.get("it", null)
	if it == null or not it in h.inv:
		it = null
		for q in h.inv:
			if q["k"] == "food" and q.get("pin", false):      # из ячейки «Еда» в сумке
				it = q
	if it == null:
		for q in h.inv:
			if q["k"] == "food" and (it == null or bool(it.get("bad", false)) and not bool(q.get("bad", false)) or bool(it.get("bad", false)) == bool(q.get("bad", false)) and g.GOODS[q["id"]]["fill"] > g.GOODS[it["id"]]["fill"]):
				it = q
	if it == null:
		if g.mode == "lair":
			g._lair_say("В сумке нет еды.")
		else:
			g._float("В сумке нет еды", h.pos + Vector2(-60, -96), Color("cfc4b0"))
		return false
	for i in h.inv.size():
		if is_same(h.inv[i], it):
			h.inv.remove_at(i)
			break
	g._carry_release(it)
	if it.has("took") and g.deep.run.has("eaten"):
		g.deep.run["eaten"].append(int(it["took"]))
	quick = {}
	g._eat(it["id"], bool(it.get("bad", false)))
	return true


# поднос: E забрал в сумку, X съел на месте
static func grab(g, p: Dictionary) -> void:
	var id: String = p["meal"]
	var h = g.hero
	p["taken"] = true
	if p.get("guests", false):
		g.houses._took(g)
	if not p.get("eat", false) and g.pause.store_food(g, id, false):
		g._float("+ %s" % g.GOODS[id]["name"], h.pos + Vector2(-40, -90), Color("7ee0a0"))
		g._sfx("rustle", null, -4.0)
		fresh(g, h.inv[-1])
		g.Scandal.taken(g, p, id, h.inv[-1])
		return
	g._eat(id, false)
	g.Scandal.taken(g, p, id, null)


# логово: у дастархана садится, иначе ест стоя
static func home(g, den) -> void:
	if on():
		return
	var h = g.hero
	if h == null:
		return
	if not bite(g):
		return
	now["view"] = PI / 2.0 - 0.5
	if g._has_furn("dastarkhan"):
		now["total"] = SEATED
		now["low"] = true
	den.pop(g.GOODS[now["id"]]["name"], den.pos + Vector2(0, -110))


static func tick_home(g, dt: float) -> void:
	if not on():
		return
	now["t"] += dt
	if now["t"] >= now["total"] or now["t"] > 0.4 and g.inp["move"].length() > 0.1:
		now = {}
		g.hero.eat_t = 0.0


static func draw_home(g, c: CanvasItem, at: Vector2) -> void:
	var low: bool = now.get("low", false)
	at_home(g, c, at, low, now["view"], now["id"], beat(), now["t"] / now["total"])


static func at_home(g, c: CanvasItem, at: Vector2, low: bool, view: float, id: String, b: int, done: float) -> void:
	g.Pix.shadow(c, at, 22, 0.42)
	person(g, c, g._hero_style(), view, id, b, at + Vector2(0, 10 if low else 0), at.y - 4.0 if low else INF, done)
	if low:
		g.Pix.spr(c, "cushion", at + Vector2(0, 10), 3)


static func label(p: Dictionary) -> String:
	return ("" if p.get("guests", false) else "Унести: ") + "%s    X  съесть здесь" % p["label"]


# ---------- люди ----------

# место человека: по нему он тот же самый и в городе друга. Ноль — прохожий, у друга такого нет
static func place(e) -> Vector2:
	return e.job.get("bed", e.home)


static func dish_of(e, list: Array = TABLE) -> String:
	var at := place(e)
	return list[posmod(hash("%d:%d" % [int(at.x), int(at.y)] if at != Vector2.ZERO else str(e.get_instance_id())), list.size())]


# за скатертью: поест, запьёт чаем, поговорит. seat — низ гостя, clip — край стола
static func guest(g, c: CanvasItem, e, id: String, at: Vector2, clip: float, beat_n: int) -> void:
	var b := posmod(beat_n, 70)
	if b < 40 and has(g, e.style, anim(id, 0)):
		person(g, c, e.style, e.face, id, b % FRAMES, at, clip, 0.25 + 0.2 * (b / 14))
	elif b < 56:
		g._spr_rig_clip(e.style, e.face, "sip", (b - 40) % 8, at, clip)
	else:
		g._spr_rig_clip(e.style, e.face, "breathe", b % 16, at, clip)


static func has(g, style: String, move: String) -> bool:
	var H = g.Pix.Hero3D
	return H.on and H.Crowd.HAND.has(style) and H.Crowd.HAND[style].has(move)


# прохожий у прилавка с едой жуёт купленное: что ест или ""
static func snack(g, e) -> String:
	if e.type != "citizen" or e.moving or e.dead or e.stun > 0.0 or e.anim != "" or e.state in ["flee", "perform", "listen", "chase"] or e.job.has("draw") or not g._is_day():
		return ""
	var key: int = e.get_instance_id()
	var was: Array = plates.get(key, [Vector2.INF, ""])
	if e.pos.distance_to(was[0]) > 24.0:
		was = [e.pos, ""]
		for p in g.props:
			if p["kind"] == "trade" and e.pos.distance_to(p["pos"]) < 190.0:
				for id in p["goods"]:
					if HOW.has(id) and posmod(hash(key), 3) != 0:
						was[1] = id
						break
		if plates.size() > 300:
			plates = {}
		plates[key] = was
	return was[1] if was[1] != "" and has(g, e.style, anim(was[1], 0)) else ""


# гости отвернулись от стола: самое время тянуть руку
static func away(g, seat: Vector2) -> bool:
	return fmod(g.time + floorf(seat.y / 48.0) * 2.7, AWAY[0]) > AWAY[1]


# ---------- подсказка ----------

static func hint(g) -> String:
	if quick.is_empty() or on() or g.hero.trade != null or g.Talk.on != null:
		return ""
	return "X  съесть: %s" % g.GOODS[quick["it"]["id"]]["name"]
