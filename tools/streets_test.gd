extends RefCounted

static func run(g) -> bool:
	var s = g.streets
	g.inp.move = Vector2.ZERO
	g.inp.interact = false
	g.inp.roll = false
	s.restore({})
	var old: bool = s.job == -1 and s.rep == 0
	var route := true
	var loot := true
	var alarm := true
	var guild := true
	var errands := true
	for area in ["bazaar","mahalla"]:
		g.start_district = g.DISTRICTS.find(area)
		g.dest = area
		g.daytime = false
		g._new_run()
		route = route and s.doors.size()==3
		for i in 3:
			s.index = i
			route = route and not g._blocked(s.doors[i],20) and g._prop_pen(s.doors[i],20)==0 and s.near_door(s.doors[i])==i
			s.roof()
			if i<2:
				s.pos.x += 130
				s.start_jump()
				for n in 10:
					s.tick_inside(g,0.05)
				route = route and s.index == i+1 and s.ROOFS[i+1].has_point(s.pos)
				s.pos.x = s.ROOFS[i+1].position.x+30
				s.start_jump()
				for n in 10:
					s.tick_inside(g,0.05)
				route = route and s.index == i
			s.enter(g,false)
			route = route and reachable(s)
			route = route and s.blocked_by(s.walls[0],Vector2(s.split-55,213),Vector2(s.split+55,213))
			route = route and not s.blocked_by(s.walls[0],Vector2(s.split-55,s.aisle),Vector2(s.split+55,s.aisle))
			s.enter(g,true)
			route = route and s.pos.distance_to(s.window_pos)<75
			s.pos = s.screen_pos
			g.inp.interact = true
			s.tick_inside(g,0.05)
			route = route and s.hidden
			g.inp.interact = false
			s.tick_inside(g,0.05)
			route = route and s.notice==0
			g.inp.interact = true
			s.tick_inside(g,0.05)
			g.inp.interact = false
			route = route and not s.hidden
			s.resident = s.route[0]
			s.pos = s.resident
			s.awake = true
			for n in 35:
				s.tick_room(g,0.05)
			alarm = alarm and s.exposed[i]
			s.leave(g)
			route = route and g.hero.pos == s.doors[i]
		s.event = 0
		var r: int = s.rep
		s.resolve_event(g,true)
		errands = errands and s.rep==r+1 and s.event_time==0
		s.event = 1
		g.hunger = 85
		s.resolve_event(g,true)
		errands = errands and g.hunger==70
		s.event = 2
		g.heat = 3
		g.hero.coins = 20
		s.resolve_event(g,true)
		errands = errands and g.heat==1 and g.hero.coins==10
		s.job = s.sector
		g._new_run()
		s.index = 0
		s.roof()
		s.rival = s.ROOFS[0].get_center()
		s.tick_rival(g,0.05)
		guild = guild and s.rival_state=="flee" and s.taken[0]
		g.inp.interact = true
		s.pos = s.rival
		s.tick_inside(g,0.05)
		g.inp.interact = false
		guild = guild and s.cargo and s.rival_state=="gone"
		g._new_run()
		loot = loot and not s.cargo and s.job==s.sector
		s.collect(g,0)
		var prev: int = s.delivered
		g._escape()
		loot = loot and s.delivered==prev+1 and s.job==-1 and s.finish(g)==0
	s.job = 4
	g._save()
	s.job = -1
	g._load_save()
	old = old and s.job==4 and s.delivered==2
	s.walking = true
	g.inp.move = Vector2.RIGHT
	g.inp.tab = false
	s.lair(g,0.05)
	var home: bool = s.home.x>372
	for n in 6:
		s.home = s.STATIONS[n]
		home = home and s.station()==n
	print("STREETS routes=",route," alarms=",alarm," orders=",loot," guild=",guild," events=",errands," save=",old," home=",home)
	return route and alarm and loot and guild and errands and old and home

static func reachable(s) -> bool:
	var pending := [s.window_pos,s.screen_pos,s.bed,s.chest(),s.table_pos]
	var q := [s.door]
	var seen := {s.door:true}
	while not q.is_empty():
		var p: Vector2 = q.pop_back()
		for i in range(pending.size()-1,-1,-1):
			if p.distance_to(pending[i])<58:
				pending.remove_at(i)
		if pending.is_empty():
			return true
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var v: Vector2 = s.walk(p,d*14,s.ROOM_BOUNDS,s.blocks)
			if not seen.has(v):
				seen[v] = true
				q.append(v)
	print("Нет пути ",s.sector+s.index," ",pending)
	return false
