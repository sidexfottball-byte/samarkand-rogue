extends RefCounted

static func run(g) -> bool:
	g.start_district = 0
	g.dest = "bazaar"
	g._new_run()
	var h = g.hero
	h.weapon = null
	h.blade_on = ""
	g.kit = "sabre"
	var e = g.Enemy.new()
	e.pos = h.pos+Vector2.RIGHT*68
	e.atk_dir = Vector2.LEFT
	var hp: int = h.hp
	g._start_attack(e.pos)
	if h.reverse_cut or h.spin: return false
	h.atk_t -= 0.09
	g._enemy_strike(e)
	if hp!=h.hp or e.stun<0.6 or g.strikes.back().k!="clash": return false
	h.inv_t = 0
	e.stun = 0
	g._start_attack(e.pos)
	if g._atk_anim()=="slash" or h.spin: return false      # второй удар серии другим движением (combos.gd)
	h.atk_t -= 0.15
	if g._parry(e): return false
	g._start_attack(h.pos+Vector2.LEFT*80)
	if not h.spin or g._parry(e): return false
	g.kit = "matchlock"
	g._start_attack(e.pos)
	if g._parry(e) or h.combo!=1 or h.spin: return false
	h.atk_cd = 0.93
	if absf(g._reload_phase()-0.5)>0.001: return false
	for face in [0.0,PI]:
		if absf(angle_difference(g._fire_angle(face,face,0.5),face))>0.001: return false
	for anim in ["return_cut","fire","reload","loose","span","crush","hook","haul","blast","prime","sweep"]:
		for dir in ["right","up","down","se","ne"]:
			for frame in 25:
				var artist = g.Pix.Thief.new()
				var pic = artist.paint("hero",dir,"smooth_"+anim,frame)
				if not Rect2i(Vector2i.ZERO,pic.get_size()).has_point(Vector2i(artist.grip)): return false
				if pic.get_pixelv(Vector2i(artist.grip)).a==0: return false
	return true
