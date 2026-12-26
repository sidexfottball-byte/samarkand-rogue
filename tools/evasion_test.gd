extends RefCounted

static func run(g) -> bool:
	g.start_district = 0
	g.dest = "bazaar"
	g._new_run()
	var h = g.hero
	h.weapon = null
	h.blade_on = ""
	g.enemies.clear()
	g.bank = 920
	g.kits_own = ["sling"]
	for id in ["crossbow","sickle","warhammer"]:
		if not g._arms_act(g.KIT_ORDER.find(id)) or g.kit!=id: return false
		if g.Pix.img(id).get_used_rect().size.x<16: return false
	if g.bank!=0: return false
	g._load_save()
	if g.kit!="warhammer" or not "sickle" in g.kits_own: return false
	var enemy = g.Enemy.new()
	enemy.face = PI
	enemy.state = "chase"
	enemy.hp = 12
	enemy.pos = h.pos+Vector2.RIGHT*84
	g.enemies.append(enemy)
	g.kit = "sickle"
	g._start_attack(enemy.pos)
	g._hero_strike()
	if enemy.kb.x>=0 or enemy.hp!=11: return false
	enemy.type = "shield"
	enemy.kb = Vector2.ZERO
	g._start_attack(enemy.pos)
	g._hero_strike()
	if enemy.kb!=Vector2.ZERO or enemy.hp!=11: return false
	enemy.chip = 0      # доли прошлых ударов: здесь меряем один
	g.kit = "warhammer"
	g._start_attack(enemy.pos)
	g._hero_strike()
	if enemy.hp!=8 or enemy.stun<=0 or enemy.brk_t<=0: return false
	g.props.clear()
	h.kb = Vector2.ZERO
	var origin := Vector2(30,30)*48
	g.enemies.clear()
	g.projs.clear()
	h.pos = origin
	g.kit = "crossbow"
	for i in 3:
		var target = g.Enemy.new()
		target.state = "chase"
		target.hp = 10
		target.pos = origin+Vector2.RIGHT*(50+46*i)
		g.enemies.append(target)
	g._start_attack(origin+Vector2.RIGHT*300)
	g._hero_strike()
	g._update_projs(0.24)
	if g.enemies[0].hp!=7 or g.enemies[1].hp!=8 or g.enemies[2].hp!=10 or not g.projs.is_empty(): return false
	g.enemies[0].type = "shield"
	g.enemies[0].face = PI
	g._start_attack(origin+Vector2.RIGHT*300)
	g._hero_strike()
	g._update_projs(0.24)
	if g.enemies[0].hp!=7 or g.enemies[1].hp!=8 or not g.projs.is_empty(): return false
	for dir in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.ZERO]:
		for fps in [30,60,144]:
			h.pos = origin
			g._begin_dodge(dir,origin+Vector2.RIGHT*100)
			var mode := "sidestep" if dir==Vector2.UP else ("retreat" if dir==Vector2.LEFT else "tumble")
			if h.dodge!=mode: return false
			for i in fps:
				if h.roll_t<=0: break
				g._advance_dodge(1.0/fps)
			if absf(h.pos.distance_to(origin)-h.dodge_distance)>0.1: return false
	return true
