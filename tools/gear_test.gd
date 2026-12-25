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
	g.dress.on="thief"      # сюжетные проверки до этой могли переодеть вора
	g.bank=1340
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
	h.inv.append({"k":"weapon","id":"spear","dur":6})
	h.inv.append({"k":"weapon","id":"mace","dur":8})
	var wheel=g.arsenal
	var was_live=g.live
	g.live=true
	g.inp.attack=true
	g.inp.left_click=true
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.position=wheel.CENTER
	click.pressed=true
	g._input(click)
	wheel.update(g,0.016)
	if not g.inp.attack or not g.inp.left_click or g._weapon_def().spr!="halberd": return false
	g.inp.attack=false
	g.inp.left_click=false
	wheel.cycle(g,1)
	if h.weapon==null or g._weapon_def().spr!="axe": return false
	wheel.update(g,0.12)
	if not is_equal_approx(wheel.progress,0.5) or wheel.previous!="halberd": return false
	wheel.cycle(g,1)
	wheel.update(g,0.13)
	if g._weapon_def().spr!="spear": return false
	wheel.update(g,0.25)
	for expected in ["mace","halberd","axe","spear"]:
		wheel.cycle(g,1)
		wheel.update(g,0.25)
		if g._weapon_def().spr!=expected: return false
	wheel.cycle(g,-1)
	if g._weapon_def().spr!="axe": return false
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_4
	g._input(key)
	var direct=g._weapon_def().spr=="mace"
	key.keycode=KEY_9
	g._input(key)
	direct=direct and g._weapon_def().spr=="mace"
	key.keycode=KEY_1
	g._input(key)
	wheel.update(g,0.25)
	var scroll=InputEventMouseButton.new()
	scroll.pressed=true
	scroll.button_index=MOUSE_BUTTON_WHEEL_UP
	g._input(scroll)
	direct=direct and g._weapon_def().spr=="mace"
	wheel.update(g,0.25)
	scroll.button_index=MOUSE_BUTTON_WHEEL_DOWN
	g._input(scroll)
	g.live=was_live
	if not direct or g._weapon_def().spr!="halberd" or h.inv.size()!=2: return false
	wheel.update(g,0.25)
	h.atk_t=0.1
	wheel.cycle(g,1)
	h.atk_t=0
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
