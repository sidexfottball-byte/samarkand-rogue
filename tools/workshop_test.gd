extends RefCounted

static func run(g) -> bool:
	g._enter_lair()
	for i in g.den.PLACE_CELLS.size():
		var size := ThemeDB.fallback_font.get_string_size(g.den.PLACE_LABELS[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18)
		var cell: Rect2 = g.den.PLACE_CELLS[i]
		if not cell.grow(-5).encloses(Rect2(cell.get_center()-size/2,size)): return false
	g.rooms_open = ["living","kitchen"]
	g.bank = 200
	g.hero.coins = 0
	g.hero.inv.clear()
	g.larder.clear()
	g.pantry.clear()
	for id in g.den.RECIPES.plov.need:
		g._buy_grocery({"good":id,"pos":g.hero.pos})
	if g.bank!=174 or not g.den.can_cook(g,"plov"): return false
	for i in g.pause.CAP: g.pause.store_food(g,"samsa",false)
	g.den.start_cook(g,"plov")
	if not g.den.cook.is_empty() or not g.den.can_cook(g,"plov"): return false
	g.hero.inv.clear()
	if not g.den.start_cook(g,"plov"): return false
	g.den.finish_cook(g,true)
	g.hunger = 20
	if g.hero.inv.size()!=2 or g.den.have(g,"oil")!=0 or not g._lair_meal(): return false
	if g.bank!=174 or g.hunger!=80 or g.hero.inv.size()!=1: return false
	g.decor=[{"id":"divan","x":720,"y":648,"turn":1}]
	g.furn_pos={"tandir":[96,480,3]}
	g._save()
	g.decor=[]
	g.furn_pos={}
	g._load_save()
	if g.den._turn(g,"d0")!=1 or g.den._turn(g,"tandir")!=3: return false
	g.den._take(g,"d0")
	var item={"key":"d0","id":"divan","kind":"decor","pos":Vector2(720,672)}
	if not g.den.valid_placement(g,[item]): return false
	item.pos=Vector2(450,495)
	if g.den.valid_placement(g,[item]): return false
	g.den.carry=""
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
