extends RefCounted

static func run(g) -> bool:
	g.start_district=0
	g.dest="bazaar"
	g._new_run()
	g.enemies.clear()
	g.props.clear()
	g.kits_own=["sling"]
	g.clothes_own=[]
	g.worn={"body":"","head":""}
	g.bank=670
	var h=g.hero
	h.weapon=null
	h.blade_on=""
	h.blades.clear()
	h.inv.clear()
	h.pos=Vector2(1440,1440)
	for id in ["scatter","halberd"]:
		if not g._arms_act(g.KIT_ORDER.find(id)) or g.kit!=id: return false
		if g.Pix.img(id).get_used_rect().size.x<16: return false
		g._start_attack(h.pos+Vector2.RIGHT*240)
		if id=="scatter":
			g._hero_strike()
			if g.projs.size()!=3 or g.projs[0].vel.y>=0 or g.projs[2].vel.y<=0: return false
			g.projs.clear()
		else:
			var e=g.Enemy.new()
			e.pos=h.pos+Vector2.RIGHT*119
			e.state="chase"
			e.hp=8
			g.enemies.append(e)
			g._hero_strike()
			if e.hp!=6 or e.kb.x<450 or e.stagger_t<=0: return false
	g.enemies.clear()
	g.kit="crossbow"
	g._start_attack(h.pos+Vector2.RIGHT*240)
	g.props.append({"name":"crate","kind":"deco","pos":h.pos+Vector2.RIGHT*70})
	g._hero_strike()
	g._update_projs(0.13)
	if not g.projs.is_empty() or g.scars.is_empty(): return false
	g.props.clear()
	g.kit="halberd"
	h.atk_t=0
	h.atk_cd=0
	h.inv.append({"k":"weapon","id":"axe","dur":4})
	g.inp.attack=true
	g.inp.left_click=true
	g.arsenal.handle(g,g.arsenal.cell(1).get_center())
	if g.inp.attack or h.weapon==null or g._weapon_def().spr!="axe": return false
	g.inp.left_click=true
	g.arsenal.handle(g,g.arsenal.cell(0).get_center())
	if g._weapon_def().spr!="halberd": return false
	if not g._cloth_activate("leather") or g._hero_style()!="hero_leather": return false
	g._begin_dodge(Vector2.LEFT,h.pos+Vector2.RIGHT*50)
	if not is_equal_approx(h.roll_cd,0.5): return false
	if not g._cloth_activate("lamellar") or g._hero_style()!="hero_lamellar": return false
	h.inv_t=0
	var hp=h.hp
	g._hurt_hero(1,h.pos+Vector2.RIGHT*40)
	if h.hp!=hp or h.armor_cd<=0 or g.bank!=0: return false
	g._load_save()
	return g.worn.body=="lamellar" and "scatter" in g.kits_own
