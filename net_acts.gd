extends RefCounted
# Что вор сделал разом и громко: супер, выстрел, пинок, рывок с оружием, удар по нему. Друг видит то же самое, теми же картинками.
# Зовёт tell() сама картинка (feats_art.gd, game.gd), на другой стороне play() рисует её от имени друга. Урон сюда не входит: его везут net_men и net_deep.
# Добавить своё: имя в конец DEEDS, tell() там, где это происходит, и ветка в play(). Подробно: docs/NET.md.
const Feats := preload("res://feats.gd")
const Art := preload("res://feats_art.gd")
const Holds := preload("res://holds.gd")
const Combos := preload("res://combos.gd")
const DEEDS := ["ready", "whirl", "ring", "star", "quake", "line", "one", "reap", "lasso", "tug", "dash", "cut", "claws", "crack", "hurl", "caught", "fire", "kick", "hurt", "clash", "sochki", "flung", "fork", "gale", "glare", "trip", "gong", "hook", "hook_off", "roof", "hatch", "sneeze", "coat", "oil"]
const FAR := 1700.0          # дальше друг этого не увидит
const TS := 48.0

var net
var played := {}            # сколько чего показали: смотрят проверки


func _init(n) -> void:
	net = n


# w — чьё оружие (Feats.LIST), at — где, k — размах, длина или угол, on — попал ли, или супер ли это
func tell(g, what: String, w := "", at := Vector2.ZERO, k := 0.0, on := false) -> void:
	if net.swapped or not net.seen_by(g) or net.ghost.pos.distance_to(g.hero.pos) > FAR:
		return
	var p = net.Pen.new(net.Msg.DEED)
	p.s.put_u8(DEEDS.find(what))
	p.s.put_u8(Feats.LIST.keys().find(w) + 1)
	p.s.put_u8(1 if on else 0)
	p.s.put_float(wrapf(g.hero.face, -PI, PI))
	p.s.put_float(at.x)
	p.s.put_float(at.y)
	p.s.put_float(clampf(k, -1000.0, 1000.0))
	net.say(p)


func on_deed(g, l) -> bool:
	var side: float = maxf(net.Lanes.SIZE.x, net.Lanes.SIZE.y) * TS
	var what: int = l.u8()
	var arm: int = l.u8()
	var on: bool = l.u8() == 1
	var face: float = l.num(-4.0, 4.0)
	var at := Vector2(l.num(-500.0, side), l.num(-500.0, side))
	var k: float = l.num(-1000.0, 1000.0)
	if not l.done() or what >= DEEDS.size() or arm > Feats.LIST.size():
		return false
	if not net.seen_by(g) or net.ghost.dead:
		return true
	var w: String = Feats.LIST.keys()[arm - 1] if arm > 0 else Feats.LIST.keys()[0]
	played[DEEDS[what]] = int(played.get(DEEDS[what], 0)) + 1
	net.as_ghost(g, func():
		var was: float = g.hero.face
		g.hero.face = face
		play(g, DEEDS[what], w, at, k, on)
		g.hero.face = was)
	return true


func play(g, what: String, w: String, at: Vector2, k: float, on: bool) -> void:
	var h = g.hero
	var f: Dictionary = Feats.LIST[w]
	var dir := Vector2.from_angle(h.face)
	var foe = {"pos": at} if on else null
	k = clampf(k, -400.0, 400.0)
	match what:
		"ready":
			Art.ready(g, w)
			g._sfx("charged", null, -6.0)
		"whirl": Combos.whirl(g, h, w, 60.0, clampf(k, 0.1, 1.0))
		"ring":
			Art.ring(g, w, clampf(k, 20.0, 260.0), f)
			_swish(g)
		"star": Art.star(g, at)
		"quake":
			Art.quake(g, at, clampf(k, 20.0, 260.0))
			_swish(g)
		"line":
			Art.line(g, w, f, clampf(k, 20.0, 320.0))
			_swish(g)
		"one":
			Art.one(g, w, f, foe)
			_swish(g)
		"reap":
			Art.reap(g, Feats.LIST["sickle"])
			_swish(g)
		"lasso":
			Art.lasso(g, Feats.LIST["whip"], foe)
			g._sfx("whip", null, 2.0)
		"tug": Art.tug(g, at)
		"dash":
			Art.dash(g, w, Feats.dict({"far": 150.0}, f), Vector2.from_angle(k))
			_swish(g)
		"cut": Art.cut(g, w, at, Vector2.from_angle(k))
		"claws": Art.claw_land(g)
		"crack":
			Art.crack(g)
			g._sfx("whip", null, 0.0)
		"hurl":
			h.hurl = {"dir": dir, "t": 0.0, "dur": 0.42, "far": clampf(k, 22.0, 260.0), "hit": null, "at": h.pos}
			g._sfx("chain", null, 1.0)
			Art.hurl(g, h.hurl)
		"caught":
			if not h.hurl.is_empty():
				h.hurl["far"] = clampf(k, 22.0, 260.0)
				h.hurl["t"] = h.hurl["dur"] * 0.5
			g.juice.star(at + Vector2(0, -26), 44.0, Color("ffd890"))
		"fire": Art.fire(g, Vector2.from_angle(k), on)
		"kick":
			g.fx.smear.swing(g, h, "boot", g.KICK_RANGE, h.face, 2.2, 1.0 if dir.x >= 0.0 else -1.0, 0.18, 14.0)
			g._sfx("sw_kick", null, 0.0)
		"hurt":
			# вспыхивает сам друг; красные края экрана — только у того, кого ударили (pain.gd)
			h.flash = 0.25
			g._sfx("hurt", null, -2.0)
			g._fx_burst(h.pos + Vector2(0, -50), 8, Color("ff6a5a"), 140.0, 0.35)
			g.juice.star(h.pos + Vector2(0, -46), 30.0, Color("ff9a80"))
			g.fx.hurt(g, at)
		"clash": g._clash(at, k)
		"flung": g.NewArms.show(g, w, at, k, on)
		"fork":
			if w == "zulfikar": g.NewArms.fork_look(g, w, f)
		"gale":
			if w == "war_fan": g.NewArms.gale_look(g, w, f)
		"glare":
			if f["how"] == what: g.Copper.glare_look(g, w, f, k)
		"trip":
			if f["how"] == what: g.Copper.trip_look(g, w, f)
		"gong":
			if f["how"] == what: g.Copper.gong_look(g, w, f)
		"hook": g.Grapple.mate_on(g, at, k, on)
		"hook_off": g.Grapple.mate_off()
		"sneeze": g.Chill.burst(g, at, g.hero.face, k)
		"coat": g.Oils.mate_coat(k)
		"oil": g.Oils.mate_hit(g, at, k)
		"hatch": g.Rooftops.mate_go(g, k)
		"roof": g.Grapple.mate_perch = k      # на какой высоте стоит друг: край крыши или мостовая
		"sochki": g.Sochki.friend(g, at)


func _swish(g) -> void:
	g._sfx(g.ears.swing(g._weapon_def()), null, 0.0, 0.08)


# каждый кадр: летящая гиря, кнут, круги цепа, пыль и след переката
func tick(g, dt: float) -> void:
	var h = net.ghost
	h.flash = maxf(0.0, h.flash - dt)
	if not h.hurl.is_empty():
		h.hurl["t"] += dt
		h.hurl["at"] = Feats.hurl_at(h)
		if h.hurl["t"] >= h.hurl["dur"]:
			h.hurl = {}
	net.as_ghost(g, func():
		if Holds.id(g) == "sling": Holds.tick(g, dt)
		else: h.spun = h.spun + dt if Feats.full(h) else 0.0)
	if not net.seen_by(g):
		return
	net.as_ghost(g, func():
		Art.alive(g, dt)
		if Feats.full(h) and Feats.id(g) == "flail" and int(h.spun / 0.34) != int((h.spun - dt) / 0.34):
			g._sfx("sw_heavy", null, -5.0, 0.08)
		g.fx.rolling(g, dt))
