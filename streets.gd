extends RefCounted
# Дополнительные маршруты. В сохранение попадает только прогресс между делами.
const Pix = preload("res://pix.gd")
const SITES = {
	"bazaar": [Vector2(10,32), Vector2(30,24), Vector2(55,28)],
	"mahalla": [Vector2(8,23), Vector2(28,23), Vector2(54,23)]
}
const HOMES = ["Гончар", "Меняла", "Чайханщик", "Ткачиха", "Писец", "Садовник"]
const PEOPLE = ["smith","merchant","cook","trader_w","elder","citizen"]
const GOODS = ["лазурную чашу","счётную книгу","серебряный чайник","шёлковый пояс","печать судьи","яшмовую шкатулку"]
const CLIENTS = ["Нигора","Ходжа Салим","Карим","Мирзо-домла","Нигора","Карим"]
const FEES = [55,85,65,75,95,60]
const ROOFS = [Rect2(64,265,330,274),Rect2(472,190,330,300),Rect2(880,263,330,276)]
const DOOR = Vector2(510,556)
const WINDOW = Vector2(202,225)
const TABLE = Vector2(392,360)
const BED = Vector2(966,277)
const WALLS = [Rect2(595,154,60,159),Rect2(595,431,60,172),Rect2(325,307,130,73),Rect2(900,219,129,75)]
const STATIONS = [Vector2(200,380),Vector2(150,458),Vector2(540,350),Vector2(640,410),Vector2(373,535),Vector2(110,528)]
const ACTIONS = ["Открыть тайник","Спать","Поесть","Поговорить с писцом","Выйти на дело","Заказы"]
var rep := 0
var job := -1
var delivered := 0
var cargo := false
var area := ""
var doors: Array[Vector2] = []
var sector := 0
var taken := []
var searched := []
var exposed := []
var rooms := []
var hidden := false
const SCREEN = Vector2(1060,350)
var place := "street"
var index := 0
var pos := Vector2.ZERO
var motion := Vector2.ZERO
var face := Vector2.DOWN
var jump := 0.0
var origin := Vector2.ZERO
var landing := Vector2.ZERO
var notice := 0.0
var resident := Vector2.ZERO
var patrol := 0
var awake := false
var progress := 0.0
var rival := Vector2.ZERO
var rival_state := ""
var target := 0
var event := 0
var event_pos := Vector2.ZERO
var event_time := 0.0
var board := false
var walking := false
var home := Vector2(372,470)
var selected := 0
var note := ""
var note_time := 0.0
var reported := false

func data() -> Dictionary:
	return {"rep":rep,"job":job,"delivered":delivered}

func restore(d) -> void:
	if not d is Dictionary:
		d = {}
	rep = clampi(int(d.get("rep",0)), -10, 10)
	job = clampi(int(d.get("job",-1)), -1, 5)
	delivered = maxi(0,int(d.get("delivered",0)))

func reset_run() -> void:
	cargo = false
	reported = false
	walking = false
	board = false
	place = "street"

func arrive(g) -> void:
	area = g.lvl.key
	doors.clear()
	place = "street"
	note_time = 0
	if not SITES.has(area):
		return
	sector = 0 if area == "bazaar" else 3
	for tile in SITES[area]:
		var base: Vector2 = tile * 48.0
		doors.append(clear_point(g,base))
	taken = [false,false,false]
	searched = [false,false,false]
	exposed = [false,false,false]
	rooms = [{},{},{}]
	event = randi_range(0,2)
	event_time = 100.0
	event_pos = clear_point(g,doors[0]+Vector2(145,60))
	target = job-sector if job >= sector and job < sector+3 else randi_range(0,2)
	rival_state = "approach"
	rival = Vector2(637,380)
	if target == 1:
		rival.x = 78
	if not g.scn and not g.autotest and not g.clean_shot:
		g._say("Лестницы у домов • X на крышу, Z войти. На улице — " + event_name() + ".",6.0)

func clear_point(g,base: Vector2) -> Vector2:
	for radius in range(0,241,24):
		for n in 12:
			var p := base + Vector2.RIGHT.rotated(n*PI/6)*radius
			if not g._blocked(p,20) and g._prop_pen(p,20) <= 0:
				return p.round()
	return g.lvl.start_pos

func event_name() -> String:
	return ["потерянный кошелёк","голодный путник","осведомитель"][event]

func finish(g) -> int:
	if not cargo or job < 0:
		return 0
	var fee: int = FEES[job] + maxi(rep,0)*3
	delivered += 1
	rep = mini(10,rep+2)
	cargo = false
	job = -1
	g._say("Заказ выполнен • +%d монет, уважение горожан растёт." % fee,5.0)
	return fee

func report_crime(g) -> void:
	if not reported:
		reported = true
		rep = maxi(-10,rep-1)

func near_door(p: Vector2) -> int:
	for i in doors.size():
		if doors[i].distance_to(p) < 82:
			return i
	return -1

func street(g,dt: float) -> bool:
	note_time -= dt
	if g.wanted or g.bell_done or g.ever_chase:
		report_crime(g)
	if doors.is_empty():
		return false
	if place != "street":
		tick_inside(g,dt)
		return true
	event_time -= dt
	var x: bool = g._jp(KEY_X)
	var z: bool = g._jp(KEY_Z)
	var h = g.hero
	if h.hide != null or h.trade != null or h.sell != null or h.steal != null or h.pick != null or h.faint_t > 0 or h.roll_t > 0 or h.cover_t > 0 or g.hero_drag != null or h.atk_t > 0:
		return false
	if event_time > 0 and h.pos.distance_to(event_pos) < 80 and (x or z):
		resolve_event(g,x)
		return false
	var i := near_door(h.pos)
	if i >= 0 and (x or z):
		index = i
		jump = 0
		if x:
			roof()
		else:
			enter(g,false)
		return true
	return false

func resolve_event(g,help: bool) -> void:
	if help:
		if event == 1:
			if g.hunger < 25:
				g._say("Сначала поешь сам.")
				return
			g.hunger -= 15
		if event == 2:
			if g.hero.coins < 10:
				g._say("Осведомитель просит 10 монет.")
				return
			g.hero.coins -= 10
			g.heat = maxi(0,g.heat-2)
			rival_state = "gone" if rival_state == "approach" else rival_state
		rep = mini(10,rep+1)
		g._say(["Кошелёк вернулся хозяину. Уважение +1","Путник сыт. Уважение +1","Осведомитель отвлёк гильдию и снял до двух отметок розыска."][event])
	else:
		g.hero.coins += 20
		rep = maxi(-10,rep-2)
		g.heat += 1
		g._alarm(event_pos,8.0)
		g._say("Забрал 20 монет. Свидетели зовут стражу!")
	event_time = 0

func roof() -> void:
	place = "roof"
	pos = ROOFS[index].get_center()+Vector2(0,80)
	motion = Vector2.ZERO
	jump = 0

func enter(g,window: bool) -> void:
	hidden = false
	place = "room"
	pos = WINDOW+Vector2(0,40) if window else DOOR
	awake = g._clock_is_day() or exposed[index]
	resident = Vector2(830,380) if awake else BED
	patrol = 0
	if not rooms[index].is_empty():
		var memory: Dictionary = rooms[index]
		awake = awake or memory.awake
		resident = memory.pos
		patrol = memory.patrol
	notice = 0
	progress = 0
	motion = Vector2.ZERO

func leave(g) -> void:
	place = "street"
	g.hero.pos = doors[index]
	g.hero.kb = Vector2.ZERO
	if g.p2 != null:
		g.p2["pos"] = g.hero.pos
	g.cam_f = g.hero.pos-Vector2(640,380)
	if exposed.has(true):
		g._alarm(g.hero.pos,10.0)
		g._say("Жильцы подняли тревогу!")
	g._update_cam(1.0)

func walk(p: Vector2,step: Vector2,bounds: Rect2,blocks: Array) -> Vector2:
	for axis in [Vector2(step.x,0),Vector2(0,step.y)]:
		var q: Vector2 = p+axis
		var ok := bounds.has_point(q)
		for block in blocks:
			if block.has_point(q):
				ok = false
		if ok:
			p = q
	return p

func tick_inside(g,dt: float) -> void:
	var x: bool = g._jp(KEY_X)
	var z: bool = g._jp(KEY_Z)
	motion = g.inp.move.limit_length(1)
	if g.hero.faint_t > 0:
		motion = Vector2.ZERO
		x = false
		z = false
	if motion != Vector2.ZERO:
		face = motion
	var step := motion * (112 if g.inp.sneak else 225) * dt
	if place == "roof":
		tick_rival(g,dt)
		if jump > 0:
			jump = maxf(0,jump-dt)
			pos = origin.lerp(landing,1-jump/0.42)
			return
		pos = walk(pos,step,ROOFS[index].grow(-18),[])
		if x:
			leave(g)
		elif z and pos.distance_to(ROOFS[index].get_center()) < 72:
			enter(g,true)
		elif g.inp.interact and rival_state in ["approach","flee"] and pos.distance_to(rival) < 72:
			if rival_state == "flee":
				collect(g,target)
			rival_state = "gone"
			message("Вор из «Чёрной нити» отступил.")
		elif g.inp.roll and g.hero.faint_t <= 0:
			start_jump()
	else:
		if hidden:
			tick_room(g,dt)
			if g.inp.interact:
				hidden = false
			return
		if pos.distance_to(SCREEN)<61 and g.inp.interact and notice<0.7:
			hidden = true
			notice = 0
			return
		pos = walk(pos,step,Rect2(145,202,990,383),WALLS)
		if x and pos.distance_to(DOOR) < 80:
			leave(g)
		elif z and pos.distance_to(WINDOW) < 75:
			roof()
		else:
			tick_room(g,dt)

func start_jump() -> void:
	var side := 1 if pos.x > ROOFS[index].get_center().x else -1
	var next := index+side
	if next < 0 or next > 2 or absf(pos.x-ROOFS[index].get_center().x) < 100:
		message("Подойди к боковому краю соседней крыши.")
		return
	origin = pos
	index = next
	var r: Rect2 = ROOFS[index]
	landing = Vector2(r.get_center().x-side*130,clampf(pos.y,r.position.y+26,r.end.y-26))
	jump = 0.42

func tick_rival(g,dt: float) -> void:
	if rival_state == "approach":
		if taken[target]:
			rival_state = "gone"
			return
		var goal: Vector2 = ROOFS[target].get_center()
		rival = rival.move_toward(goal,dt*34)
		if rival == goal:
			taken[target] = true
			rival_state = "flee"
			message("«Чёрная нить» забрала добычу! Догони вора и нажми E.")
	elif rival_state == "flee":
		rival = rival.move_toward(Vector2(1190 if target != 2 else 78,380),dt*74)
		if rival.x >= 1190 or rival.x <= 78:
			rival_state = "gone"
			message("Вор скрылся. Добычу можно вернуть в следующем забеге.")

func chest() -> Vector2:
	return [Vector2(293,258),Vector2(1045,486),Vector2(756,254)][(index+sector)%3]

func collect(g,i: int) -> void:
	taken[i] = true
	if job == sector+i:
		cargo = true
		message("Заказ у тебя. Вынеси добычу через ворота или люк.")
	else:
		g.hero.coins += 24
		message("В сундуке 24 монеты.")

func tick_room(g,dt: float) -> void:
	var d := resident.distance_to(pos)
	if not awake and not hidden and ((not g.inp.sneak and motion.length()>0 and d<245) or d<85 or g._clock_is_day()):
		awake = true
		message("Хозяин проснулся!")
	if awake:
		var route := [Vector2(841,371),Vector2(490,371),Vector2(480,493),Vector2(491,371),Vector2(995,371)]
		var goal: Vector2 = route[patrol]
		resident = resident.move_toward(goal,dt*78)
		if resident == goal:
			patrol = (patrol+1)%route.size()
		var visible := not hidden and d < (165 if g.inp.sneak else 275)
		for wall in WALLS.slice(0,2):
			if blocked_by(wall,pos,resident):
				visible = false
		notice = clampf(notice+dt*(0.78 if visible else -0.5),0,1)
		if notice >= 1 and not exposed[index]:
			exposed[index] = true
			g.heat += 1
			g.ever_chase = true
			report_crime(g)
			message("Тебя узнали! У выхода будут ждать стражники.")
	rooms[index] = {"awake":awake,"pos":resident,"patrol":patrol}
	if hidden or g.hero.faint_t > 0:
		progress = 0
		return
	if pos.distance_to(chest()) < 76 and not taken[index] and Input.is_key_pressed(KEY_E):
		progress += dt
		if progress >= 1.15:
			collect(g,index)
			awake = true
			progress = 0
	else:
		progress = 0
	if pos.distance_to(TABLE)<85 and g.inp.interact and not searched[index]:
		searched[index] = true
		g.hunger = minf(100,g.hunger+18)
		message("Лепёшка • сытость +18")

func message(s: String) -> void:
	note = s
	note_time = 3.5

func station() -> int:
	var result := -1
	var dist := 72.0
	for i in STATIONS.size():
		var d := home.distance_to(STATIONS[i])
		if d < dist:
			dist = d
			result = i
	return result

func lair(g,dt: float) -> bool:
	var j: bool = g._jp(KEY_J)
	var h: bool = g._jp(KEY_H)
	if j:
		board = not board
		if board:
			selected = maxi(0,job)
		return true
	if board:
		if g._jp(KEY_ESCAPE):
			board = false
		elif g._jp(KEY_W) or g._jp(KEY_UP):
			selected = (selected+5)%6
		elif g._jp(KEY_S) or g._jp(KEY_DOWN):
			selected = (selected+1)%6
		elif g.inp.interact:
			if job == selected:
				job = -1
			else:
				job = selected
				g.dest = "bazaar" if selected < 3 else "mahalla"
			g._save()
			board = false
		return true
	if h:
		walking = not walking
		g.lair_tab = "masters"
		motion = Vector2.ZERO
		return true
	if not walking:
		return false
	if g.inp.tab:
		walking = false
		return false
	motion = g.inp.move.limit_length(1)
	if motion.length()>0:
		face = motion
	home = walk(home,motion*176*dt,Rect2(104,282,550,266),[Rect2(485,300,108,63),Rect2(169,342,62,47),Rect2(102,282,68,49),Rect2(598,491,58,50),Rect2(608,365,45,58)])
	if g.inp.interact:
		match station():
			0:
				walking = false
				g.lair_tab = "stash"
			1: g._sleep()
			2: g._lair_meal()
			3: g._scribe()
			4:
				g.daytime = g._clock_is_day()
				g._new_run()
			5: board = true
	return true

const GOLD = Color("f5cd7f")
const TEAL = Color("86e5d1")
const INK = Color("111825")
const PAPER = Color("f9ebce")

func label(c,p: Vector2,s: String,size:=18,col:=PAPER,width:=0) -> void:
	c.draw_string(ThemeDB.fallback_font,p,s,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width if width>0 else -1,size,col)

func panel(c,r: Rect2) -> void:
	c.draw_rect(r,INK)
	c.draw_rect(r.grow(-3),Color("936946"),false,2)

func person(c,style: String,p: Vector2,v: Vector2,t: float,still:=false) -> void:
	Pix.shadow(c,p,22,0.42)
	var f := face if v == Vector2.ZERO else v
	var dir := "right" if absf(f.x)>absf(f.y) else ("down" if f.y>=0 else "up")
	var moving := v.length()>0 and not still
	Pix.spr(c,"rig:%s:%s:%s"%[style,dir,"walk" if moving else "idle"],p.round(),3,int(t*(9 if moving else 2))%(4 if moving else 2),f.x<0 and dir=="right")

func draw_home(g,c) -> void:
	if walking:
		c.draw_rect(Rect2(326,530,94,12),GOLD)
		for p in STATIONS:
			c.draw_circle(p+Vector2(0,-68),5,GOLD)
	person(c,g._hero_style(),home if walking else Vector2(372,470),motion if walking else Vector2.ZERO,g.time)

func status(g) -> String:
	return "Уважение %+d    Розыск %d    Награда за голову %d" % [rep,g.heat,g.heat*25]

func home_hud(g,c) -> void:
	if board:
		c.draw_rect(Rect2(0,0,1280,720),Color(0,0,0,0.75))
		panel(c,Rect2(178,55,924,610))
		label(c,Vector2(218,112),"Заказы на кражу",32,GOLD)
		label(c,Vector2(218,150),status(g)+"    •    Выполнено %d"%delivered,18,TEAL)
		for i in 6:
			var y := 185+62*i
			if selected == i:
				c.draw_rect(Rect2(203,y-7,875,56),Color("294644"))
			label(c,Vector2(218,y+18),CLIENTS[i],19,TEAL if job == i else GOLD)
			label(c,Vector2(425,y+18),"Достань "+GOODS[i],19)
			label(c,Vector2(425,y+40),("Базар" if i<3 else "Махалля")+"   /   "+HOMES[i],15,TEAL)
			label(c,Vector2(942,y+18),"%d мон."%(FEES[i]+maxi(rep,0)*3),18,GOLD)
			if job == i:
				label(c,Vector2(218,y+40),"В работе",14,TEAL)
		label(c,Vector2(218,594),"W/S   Выбор       E   %s       J   Назад"%("Отказаться" if selected == job else ("Сменить заказ" if job>=0 else "Взять заказ")),19)
		label(c,Vector2(218,632),"Оплата после побега через ворота или люк. Можно взять один заказ.",17,GOLD)
		return
	if walking:
		panel(c,Rect2(747,130,480,425))
		label(c,Vector2(782,188),"Свой угол",32,GOLD)
		label(c,Vector2(782,234),"WASD   Ходить      H   К меню",19)
		label(c,Vector2(782,278),"J   Заказы             Tab   Дом",19)
		label(c,Vector2(782,332),status(g),15,TEAL)
		label(c,Vector2(782,380),"Выход • "+g.DEST_NAMES[g.dest],17)
		var k := station()
		label(c,Vector2(782,460),"E   "+ACTIONS[k] if k>=0 else "Подойди к золотой метке",22,GOLD)
		if job>=0:
			label(c,Vector2(782,507),"Заказ • "+HOMES[job],18,TEAL)
	else:
		label(c,Vector2(42,138),"H   Ходить по логову     J   Заказы     Уважение %+d     Розыск %d"%[rep,g.heat],17,TEAL)

func draw_street(g,c) -> void:
	for i in doors.size():
		var p := doors[i]
		var col := TEAL if sector+i==job else GOLD
		# Деревянная приставная лестница с навесом.
		c.draw_rect(Rect2(p-Vector2(29,98),Vector2(58,98)),Color("382531"))
		c.draw_rect(Rect2(p-Vector2(34,104),Vector2(68,10)),col)
		for s in [-1,1]:
			c.draw_rect(Rect2(p+Vector2(17*s-3,-92),Vector2(6,94)),Color("a76939"))
		for k in 6:
			c.draw_rect(Rect2(p+Vector2(-19,-87+k*15),Vector2(38,5)),Color("e0b270"))
		if g.heat>0:
			var paper := p+Vector2(37,-92)
			c.draw_rect(Rect2(paper,Vector2(64,88)),Color("e1bb83"))
			Pix.spr(c,"rig:hero:down:idle",paper+Vector2(32,58),2,0,false,Color("815035"))
			label(c,paper+Vector2(0,79),"%d"% (25*g.heat),15,INK,64)
	if event_time>0 and not doors.is_empty():
		person(c,["citizen_w","citizen2","elder"][event],event_pos,Vector2.ZERO,g.time)
		label(c,event_pos+Vector2(-5,-87),"!",25,TEAL)

func street_hud(g,c) -> void:
	var prompt := ""
	var i := near_door(g.hero.pos)
	if i>=0:
		prompt = HOMES[sector+i]+"     X   Крыша     Z   Войти"
	if not doors.is_empty() and event_time>0 and event_pos.distance_to(g.hero.pos)<80:
		prompt = event_name().capitalize()+"    X   "+["Вернуть","Поделиться едой","Заплатить 10"][event]+"     Z   Обокрасть"
	if prompt != "":
		panel(c,Rect2(282,81,716,48))
		label(c,Vector2(282,112),prompt,18,GOLD,716)
	if job>=0 or g.heat>0:
		panel(c,Rect2(952,118,298,66))
		label(c,Vector2(966,143),"Уважение %+d     Розыск %d"%[rep,g.heat],16,GOLD)
		var task := "За голову %d монет"%(g.heat*25)
		if job>=0:
			task = "Вынеси заказ из района" if cargo else ("Базар" if job<3 else "Махалля")+" • "+HOMES[job]
		label(c,Vector2(966,168),task,16,TEAL)

func tiles(c,r: Rect2,a: Color,b: Color) -> void:
	c.draw_rect(r,a)
	for y in range(int(r.position.y),int(r.end.y)-19,24):
		for x in range(int(r.position.x),int(r.end.x)-36,40):
			c.draw_rect(Rect2(x+2,y+2,37,21),b.lightened(0.018*((x*3+y*7)%5)))

func draw_inside(g,c) -> void:
	var day: bool = g._clock_is_day()
	c.draw_rect(Rect2(0,0,1280,720),Color("2b3c58") if day else INK)
	var heading: String = HOMES[sector+index]
	var hint := ""
	if place == "roof":
		for k in 30:
			var x := k*47
			var y := 174+(k*73)%148
			c.draw_rect(Rect2(x,y,46,500),Color("1c2738"))
			c.draw_rect(Rect2(x+12,y+18,10,16),Color("996342"))
		for i in 3:
			var r: Rect2 = ROOFS[i]
			c.draw_rect(Rect2(r.position,r.size+Vector2(0,65)),Color("5b3940"))
			tiles(c,r,Color("80574d"),Color("bb865c") if day else Color("895e51"))
			c.draw_rect(r,Color("e2ad75"),false,7)
			for k in 8:
				c.draw_rect(Rect2(r.position+Vector2(42*k,-12),Vector2(25,15)),Color("d79d67"))
			var center := r.get_center()
			c.draw_rect(Rect2(center-Vector2(36,24),Vector2(72,48)),INK)
			c.draw_rect(Rect2(center-Vector2(36,24),Vector2(72,48)),TEAL if job==sector+i else GOLD,false,4)
			Pix.spr(c,"urn",r.position+Vector2(55,69),3)
			Pix.spr(c,"plant",r.position+Vector2(280,70),3)
			panel(c,Rect2(center.x-113,r.position.y-61,226,40))
			label(c,Vector2(center.x-113,r.position.y-34),HOMES[sector+i],18,TEAL if job==sector+i else GOLD,226)
		if rival_state in ["approach","flee"]:
			person(c,"citizen2",rival,Vector2.RIGHT,g.time)
			label(c,rival+Vector2(-85,-87),"Чёрная нить",17,Color("ff9880"),170)
			if rival_state == "flee":
				Pix.spr(c,"sack",rival+Vector2(19,-22),2)
		heading = "Крыши  /  "+heading
		hint = "Пробел у края   Прыжок      Z у люка   В окно      X   Спуститься      E   Перехватить вора"
	else:
		panel(c,Rect2(96,107,1088,501))
		tiles(c,Rect2(121,175,1038,408),Color("604237"),Color("815946"))
		var rug := Color("913b42") if index==0 else (Color("2d6264") if index==1 else Color("534367"))
		for x in [220,732]:
			var r := Rect2(x,304,330,204)
			c.draw_rect(r,rug)
			c.draw_rect(r.grow(-8),GOLD,false,3)
			c.draw_rect(r.grow(-18),GOLD,false,2)
			for k in 10:
				for y in [333,479]:
					var p := Vector2(x+31+30*k,y)
					c.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*6,p+Vector2.RIGHT*6,p+Vector2.DOWN*6,p+Vector2.LEFT*6]),GOLD)
		for wall in WALLS.slice(0,2):
			c.draw_rect(wall,Color("392832"))
			c.draw_rect(wall.grow(-5),Color("916448"))
		c.draw_rect(Rect2(151,140,100,58),TEAL)
		for k in 5:
			c.draw_rect(Rect2(158+k*19,140,6,58),INK)
		c.draw_rect(Rect2(455,565,111,30),GOLD)
		label(c,Vector2(455,587),"X  Выход",16,INK,111)
		label(c,Vector2(267,166),"Z  Окно",17,TEAL)
		for k in 4:
			Pix.spr(c,["urn","coinpile","kumgan","atlas","scrolls","plant"][sector+index],Vector2(350+58*k,211),3)
		Pix.spr(c,"suzani",Vector2(810,193),3)
		for k in 3:
			var panel_pos := SCREEN+Vector2(-48+32*k,-75+5*(k%2))
			c.draw_rect(Rect2(panel_pos,Vector2(32,85)),rug)
			c.draw_rect(Rect2(panel_pos,Vector2(32,85)),GOLD,false,3)
		label(c,SCREEN+Vector2(-60,32),"E  Ширма",16,GOLD,120)
		Pix.spr(c,"kurpacha",BED,4)
		Pix.spr(c,"table",TABLE,4)
		if not searched[index]:
			Pix.spr(c,"non",TABLE-Vector2(0,40),2)
		if not taken[index]:
			Pix.spr(c,"chest",chest(),3)
			c.draw_rect(Rect2(chest()+Vector2(-39,5),Vector2(78,5)),GOLD)
		if awake:
			person(c,PEOPLE[sector+index],resident,Vector2.LEFT,g.time)
		else:
			Pix.spr(c,"rig:%s:down:die"%PEOPLE[sector+index],BED,3,2)
			label(c,BED+Vector2(28,-49),"Zzz",16,TEAL)
		c.draw_rect(Rect2(812,54,300,9),Color("493d46"))
		c.draw_rect(Rect2(812,54,300*notice,9),Color("f67259"))
		label(c,Vector2(812,42),"Тревога!" if exposed[index] else ("Житель на ногах" if awake else "Житель спит"),16,GOLD)
		hint = "Shift   Красться      E   Поесть у стола      Удерживай E у сундука      X   Дверь      Z   Окно"
		if progress>0:
			c.draw_rect(Rect2(chest().x-42,chest().y-76,84*progress/1.15,7),TEAL)
		heading = "Дом  /  "+heading
	if place=="room" and hidden:
		hint = "За ширмой тебя не видно. E   Выйти"
	else:
		person(c,g._hero_style(),pos-Vector2(0,80*sin(PI*jump/0.42)),motion,g.time)
	label(c,Vector2(66,56),heading,28,GOLD)
	label(c,Vector2(67,86),g._clock_text()+"     "+status(g),16)
	panel(c,Rect2(38,640,1204,60))
	label(c,Vector2(38,677),hint,19,PAPER,1204)
	if note_time>0:
		label(c,Vector2(0,629),note,19,TEAL,1280)

func blocked_by(r: Rect2,a: Vector2,b: Vector2) -> bool:
	var corners := [r.position, Vector2(r.end.x,r.position.y), r.end, Vector2(r.position.x,r.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4]) != null:
			return true
	return false
