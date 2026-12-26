extends RefCounted

static func run(g) -> bool:
	g._enter_lair()
	g.bank = 200
	g.hero.coins = 0
	g.hero.inv.clear()
	g.larder.clear()
	g.pantry.clear()
	for id in g.den.RECIPES.plov.need:
		g._buy_grocery({"good":id,"pos":g.hero.pos})
	if g.bank!=174 or not g.den.can_cook(g,"plov"): return false
	for i in g.pause.CAP: g.pause.store_weapon(g,{"id":"wood_axe","dur":5,"max":5,"src":""})
	g.den.start_cook(g,"plov")
	if not g.den.cook.is_empty() or not g.den.can_cook(g,"plov"): return false
	g.hero.inv.clear()
	if not g.den.start_cook(g,"plov"): return false
	g.den.finish_cook(g,true)
	g.hunger = 20
	if g.hero.inv.size()!=2 or g.den.have(g,"oil")!=0 or not g._lair_meal(): return false
	if g.bank!=174 or g.hunger!=80 or g.hero.inv.size()!=1: return false
	for anim in ["slash","stab","throw"]:
		for k in 25:
			var painter=g.Pix.Thief.new()
			var pic=painter.paint("hero","right","smooth_"+anim,k)
			if pic.get_used_rect().size.y<45 or painter.grip==Vector2.ZERO: return false
	g.hero.blade_on=""
	g.hero.weapon=null
	g.kit="matchlock"
	g.projs.clear()
	g._start_attack(g.hero.pos+Vector2.RIGHT*300)
	g._hero_strike()
	return g.projs.size()==1 and g.projs[0].kind=="ball" and g.hero.atk_cd>2
