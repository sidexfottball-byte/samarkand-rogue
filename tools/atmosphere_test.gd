extends RefCounted

static func run(g) -> bool:
	g.start_district = 0
	g.dest = "bazaar"
	g.clock = 390.0
	g.daytime = true
	var day: int = g.day_n
	g.day_n = 2            # весна: зимой вместо дождя снег
	g._new_run()
	var a = g.air
	var p := Vector2(26*48,26.8*48+35)
	var indoor := Vector2(11*48,12*48)
	var street := Vector2(34*48,29*48)
	a.forced = 0
	a.update(g,0.1)
	var ok: bool = a.shade_at(p) and not a.shade_at(street) and g._light_at(p)<g._light_at(street)
	for i in range(1,5):
		a.forced = i
		a.update(g,0.1)
		ok = ok and a.vision(g,street)<1.0 and a.vision(g,indoor)==1.0 and a.steps(g,indoor)==1.0
		if i in [1,3]:
			ok = ok and a.steps(g,street)<0.6
		else:
			ok = ok and a.steps(g,street)==1.0
	# песчаная буря: видно вдвое хуже, погоня теряет вора втрое быстрее
	var lose := []
	for k in [0,3]:
		a.forced = k
		a.update(g,0.1)
		g.enemies = []
		g._reset_actor(Vector2(34,29),false)
		var e = g._enemy("guard",40.0,29.0,[],0.0)
		e.state = "chase"
		e.last_seen = e.pos
		e.wps = []
		var t := 0.0
		while e.state=="chase" and t<9.0:
			e.pos = Vector2(40,29)*48.0
			e.face = 0.0
			g._update_chase(e,0.1,0.0)
			t += 0.1
		lose.append(t)
	ok = ok and lose[0]>3.9 and lose[1]<1.6 and a.vision(g,street)<=0.5
	# жара: голод сильнее, фонтан и тень спасают
	a.forced = 4
	a.cool = 0.0
	g._reset_actor(Vector2(34,29),false)
	a.update(g,0.1)
	ok = ok and a.sweat(g)>0.9 and a.dust(g,street)==0.0
	a.cool = a.COOL
	ok = ok and a.sweat(g)==0.0
	if not ok: print("ATMO ",lose," ",a.vision(g,street)," ",a.sweat(g))
	a.forced = 0
	g.clock = 120
	a.update(g,0)
	var morning: Vector2 = a.delta(100)
	g.clock = 710
	a.update(g,0)
	ok = ok and morning.x*a.delta(100).x<0 and a.amber>0.5
	g.clock = 905
	a.update(g,0)
	ok = ok and a.beam==0
	for k in 8:
		var frame: Image = preload("res://pix.gd").costume("rig:hero:right:stride",k)
		ok = ok and frame.get_used_rect().size.y>23
	var fronts: Array = g.lvl.city.fronts
	if fronts.is_empty(): return false
	for f in fronts:
		var origin: Vector2i = f.p / 16
		for x in range(origin.x,origin.x+4):
			for y in range(origin.y-4,origin.y):
				if g.lvl.is_floor(x,y): return false
	var lights := []
	var cam := Vector2(fronts[0].p)*3
	g.lvl.city.lighting(cam,1.0,lights)
	if not lights.is_empty(): return false
	g.lvl.city.lighting(cam,0.0,lights)
	ok = ok and not lights.is_empty()
	a.forced = -1
	g.day_n = day
	return ok
