extends RefCounted
# Дополнительные маршруты. В сохранение попадает только прогресс между делами.
const Decor = preload("res://decor.gd")
const Pix = preload("res://pix.gd")
const Facades = preload("res://facades.gd")
const SITES = {
	"bazaar": [Vector2(10,32), Vector2(30,24), Vector2(55,28)],
	"mahalla": [Vector2(8,23), Vector2(28,23), Vector2(54,23)]
}
# в городе двери есть и в других местах; job — можно ли там выполнить заказ с доски
const TOWN = {
	"home": [Vector2(30,15), Vector2(36,32), Vector2(52,32)],
	"craft": [Vector2(15,21), Vector2(40,21), Vector2(57,21)],
	"rich": [Vector2(16,21), Vector2(38,21), Vector2(57,21)],
	"village": [Vector2(16,18), Vector2(38,18), Vector2(58,18)],
}
const HOMES = ["Гончар", "Меняла", "Чайханщик", "Ткачиха", "Писец", "Садовник"]
const PEOPLE = ["smith","merchant","cook","trader_w","elder","citizen"]
const GOODS = ["лазурную чашу","счётную книгу","серебряный чайник","шёлковый пояс","печать судьи","яшмовую шкатулку"]
const CLIENTS = ["Нигора","Ходжа Салим","Карим","Мирзо-домла","Нигора","Карим"]
const FEES = [55,85,65,75,95,60]
const ROOFS = [Rect2(64,265,330,274),Rect2(472,190,330,300),Rect2(880,263,330,276)]
# Центр простенка, проход, вход, окно, стол, курпача, ширма, сундук, боковая перегородка.
const PLANS = [
	[610,379,486,207,Vector2(350,462),Vector2(980,275),Vector2(1040,480),Vector2(362,260),Rect2(636,300,142,27)],
	[760,320,410,415,Vector2(575,480),Vector2(951,494),Vector2(212,462),Vector2(1060,242),Rect2(345,401,155,30)],
	[492,455,768,1018,Vector2(803,307),Vector2(254,271),Vector2(597,264),Vector2(306,510),Rect2(516,362,193,25)],
	[683,404,250,890,Vector2(437,278),Vector2(934,508),Vector2(221,285),Vector2(563,490),Rect2(710,324,156,28)],
	[542,334,870,272,Vector2(750,485),Vector2(326,490),Vector2(1045,484),Vector2(930,246),Rect2(566,409,163,26)],
	[808,434,362,626,Vector2(343,316),Vector2(1002,290),Vector2(728,313),Vector2(990,516),Rect2(499,155,28,193)]
]
const ROOM_BOUNDS = Rect2(145,202,990,383)
var door: Vector2
var window_pos: Vector2
var table_pos: Vector2
var bed: Vector2
var screen_pos: Vector2
var walls: Array[Rect2]
var blocks: Array[Rect2]
var route: Array[Vector2]
var gait := 0.0
var displaced := Vector2.ZERO
var resident_gait := 0.0
var velocity := Vector2.ZERO
var land_t := 0.0
var buffered := 0.0
var resident_dir := Vector2.LEFT
var jump_dir := 1
var split := 0
var aisle := 0

func configure() -> void:
	var plan: Array = PLANS[sector+index]
	split = plan[0]
	aisle = plan[1]
	door = Vector2(plan[2],553)
	window_pos = Vector2(plan[3],221)
	table_pos = plan[4]
	bed = plan[5]
	screen_pos = plan[6]
	walls = [Rect2(split-24,154,48,aisle-218),Rect2(split-24,aisle+64,48,534-aisle),plan[8]]
	blocks = walls.duplicate()
	blocks.append(Rect2(Decor.BENCHES[sector+index]-Vector2(87,44),Vector2(174,58)))
	blocks.append(Rect2(table_pos-Vector2(68,53),Vector2(136,70)))
	blocks.append(Rect2(bed-Vector2(61,41),Vector2(122,57)))
	route = [Vector2(bed.x,aisle),Vector2(247,aisle),Vector2(1040,aisle)]

var rep := 0
var job := -1
var delivered := 0
# Текущая заказная вещь живёт только в забеге, а не в сохранении.
var _cargo_job := -1
var cargo: bool:
	get:
		return job >= 0 and job < FEES.size() and _cargo_job == job
var area := ""
var doors: Array[Vector2] = []
var ladders: Array[Vector2] = []
var sector := 0
var yards := {}          # город: дома каждого места со всем, что в них уже взято
const YARD = ["doors","ladders","taken","searched","exposed","rooms","event","event_time","event_pos","sector"]
var taken := []
var searched := []
var exposed := []
var rooms := []
var hidden := false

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
var event := 0
var event_pos := Vector2.ZERO
var event_time := 0.0
var note := ""
var note_time := 0.0
var reported := false
var cops: Array = []      # стража с копьями внутри дома
var cop_t := -1.0         # через сколько секунд она войдёт; -1 — не идёт
var lock := {}            # полоска замка на сундуке хозяина
var grid: AStarGrid2D

# Короткая подсказка показывается один раз на сохранение, а не при каждой двери.
const HINTS := {
	"access": "E — войти у двери или подняться у лестницы",
	"room": "E у двери — на улицу, у окна — на крышу",
	"roof": "E — люк или лестница. Пробел — прыжок, S+Пробел у края — вниз",
	"chest": "E — открыть сундук",
	"lock": "Нажми E, когда метка в зелёной зоне",
	"table": "E — взять лепёшку",
	"screen": "E — спрятаться за ширмой или выйти",
}
var seen_hints := {}
var shown_hint := ""
var hint_left := 0.0

func update_hint(g, id: String, dt: float) -> void:
	if shown_hint != id:
		shown_hint = ""
		hint_left = 0.0
	if id.is_empty():
		return
	if not seen_hints.has(id):
		seen_hints[id] = true
		shown_hint = id
		hint_left = 4.0
		if g.live and not g.hero_name.strip_edges().is_empty() and g.shot == "" and g.shotdir == "":
			g._save()
	elif shown_hint == id:
		hint_left = maxf(0.0,hint_left-dt)
		if hint_left <= 0.0:
			shown_hint = ""

func data() -> Dictionary:
	return {"rep":rep,"job":job,"delivered":delivered,"hints":seen_hints.keys()}

func restore(d) -> void:
	_cargo_job = -1
	if not d is Dictionary:
		d = {}
	seen_hints.clear()
	shown_hint = ""
	var ids = d.get("hints",[])
	if ids is Array:
		for id in ids:
			if id is String and HINTS.has(id):
				seen_hints[id] = true
	rep = clampi(int(d.get("rep",0)), -10, 10)
	job = clampi(int(d.get("job",-1)), -1, 5)
	delivered = maxi(0,int(d.get("delivered",0)))

func reset_run() -> void:
	_cargo_job = -1
	reported = false
	place = "street"
	cops = []
	cop_t = -1.0
	lock = {}

func arrive(g) -> void:
	area = g.lvl.key
	doors.clear()
	ladders.clear()
	shown_hint = ""
	place = "street"
	note_time = 0
	if not SITES.has(area):
		return
	sector = 0 if area == "bazaar" else 3
	for tile in SITES[area]:
		var spot := house_spot(g,tile * 48.0)
		doors.append(spot[0])
		ladders.append(spot[1])
	_fresh(g)

# расставить двери по всему городу; дальше swap переключает место, где вор
func settle(g) -> void:
	yards = {}
	place = "street"
	shown_hint = ""
	note_time = 0
	for c in g.town.cells:
		var id: String = c.id
		var spots: Array = SITES.get(id,TOWN.get(id,[]))
		if spots.is_empty(): continue
		doors = [] as Array[Vector2]
		ladders = [] as Array[Vector2]
		area = id
		sector = 3 if id in ["mahalla","home","village"] else 0
		for tile in spots:
			var spot := house_spot(g,(tile+c.org)*48.0,id in SITES)
			if spot.is_empty(): continue
			doors.append(spot[0])
			ladders.append(spot[1])
		if doors.is_empty(): continue
		_fresh(g)
		var yard := {}
		for k in YARD: yard[k] = get(k)
		yards[id] = yard
	area = ""
	doors = [] as Array[Vector2]
	ladders = [] as Array[Vector2]

func swap(g) -> void:
	_store()
	area = g.lvl.key
	var yard: Dictionary = yards.get(area,{})
	if yard.is_empty():
		doors = [] as Array[Vector2]
		ladders = [] as Array[Vector2]
		return
	for k in YARD: set(k,yard[k])

func _store() -> void:
	if yards.has(area):
		for k in YARD: yards[area][k] = get(k)

# заказ с доски ждёт только в домах базара и махалли
func ordered(i: int) -> bool:
	return job==sector+i and area in SITES

func _fresh(g) -> void:
	taken = [false,false,false]
	searched = [false,false,false]
	exposed = [false,false,false]
	rooms = [{},{},{}]
	event = randi_range(0,2)
	event_time = 100.0
	event_pos = clear_point(g,ladders[0]+Vector2(145,60))

# Дверь стоит в стене дома, лестница прислонена рядом. Возвращает точки, где встаёт вор: [у двери, у лестницы].
func house_spot(g, base: Vector2, must := true) -> Array[Vector2]:
	var bays := []                      # свободные проёмы фасадов: [точка у стены, высокий ли дом, висит ли ткань]
	for f: Dictionary in g.lvl.city.fronts:
		for k in 3:
			var x: float = Facades.bays(f)[k]      # у дома из Blender дверь уже нарисована: вход встаёт прямо в неё
			var at := Vector2(f.p)*3+Vector2(x,24)
			var own: bool = f.has("door")
			if at.distance_to(base)<(720 if g.town==null else 1200) and bay_free(g,at):
				bays.append([at,f.high,not own and int(f.seed)%3==k,own and absf(x-f.door*1.5)<1])
	var best: Array[Vector2] = []
	var least := INF
	for d: Array in bays:
		for l: Array in bays:
			var gap := absf(d[0].x-l[0].x)
			if d[0].y!=l[0].y or gap<90 or gap>260 or not one_wall(g,d[0],l[0]):
				continue
			var cost: float = base.distance_to(d[0])+base.distance_to(l[0])*0.5+gap+(0 if d[1] else 120)+(90 if d[2] else 0)-(240 if d[3] else 0)+(200 if l[3] else 0)
			if cost<least:
				least = cost
				best = [d[0],l[0]]
	if best.is_empty() and must:
		push_error("Нет стены для двери: "+area)
		best = [clear_point(g,base),clear_point(g,base+Vector2(84,0))]
	return best

# между дверью и лестницей нет проулка: это стена одного квартала
func one_wall(g, a: Vector2, b: Vector2) -> bool:
	var row := floori(a.y/48)-1
	for x in range(floori(minf(a.x,b.x)/48),floori(maxf(a.x,b.x)/48)+1):
		if g.lvl.is_floor(x,row):
			return false
	return true

func bay_free(g, at: Vector2) -> bool:
	if g._blocked(at,20) or g._prop_pen(at,20)>0:
		return false
	for t: Vector2 in g.lvl.torches:
		if absf(t.x-at.x)<28 and absf(t.y-at.y)<150:
			return false
	for e: Vector2 in doors+ladders:
		if e.distance_to(at)<170:
			return false
	for p: Dictionary in g.props:
		if p.pos.distance_to(at)<66:
			return false
	return true

# линия, где стена дома встречается с мостовой
static func wall_foot(p: Vector2) -> Vector2:
	return Vector2(p.x,floorf(p.y/48)*48)

func clear_point(g,base: Vector2) -> Vector2:
	for radius in range(0,241,24):
		for n in 12:
			var p := base + Vector2.RIGHT.rotated(n*PI/6)*radius
			if not g._blocked(p,20) and g._prop_pen(p,20) <= 0 and not (doors+ladders).any(func(e): return e.distance_to(p)<84):
				return p.round()
	return g.lvl.start_pos

func event_name() -> String:
	return ["потерянный кошелёк","голодный путник","осведомитель"][event]

func finish(g) -> int:
	if not cargo:
		return 0
	var fee: int = FEES[job] + maxi(rep,0)*3
	delivered += 1
	rep = mini(10,rep+2)
	_cargo_job = -1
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

func access_target(p: Vector2, max_distance: float = 44.0) -> Dictionary:
	var dest := {}
	var best := minf(44.0,max_distance)
	for i in doors.size():
		for is_ladder in [false,true]:
			var at: Vector2 = ladders[i] if is_ladder else doors[i]
			var d := p.distance_to(at)
			if d < best:
				best = d
				dest = {"type":"house_access","index":i,"ladder":is_ladder,"label":""}
	return dest

func enter_from_street(g, tg: Dictionary) -> void:
	index = tg.index
	if tg.ladder:
		roof()
	elif g.town != null:
		g.houses.enter_site(g,index)      # в большом городе дом настоящий (houses.gd)
	else:
		enter(g,false)

func roof_ladder() -> Vector2:
	return ROOFS[index].get_center()+Vector2(0,104)

func street(g,dt: float) -> bool:
	note_time -= dt
	if g.wanted or g.bell_done or g.ever_chase:
		report_crime(g)
	if doors.is_empty():
		return false
	if place != "street":
		tick_inside(g,dt)
		if place != "street":
			update_hint(g,inside_hint(),dt)
		else:
			update_hint(g,"",dt)
		return true
	event_time -= dt
	var x: bool = g._jp(KEY_X)
	var z: bool = g._jp(KEY_Z)
	var h = g.hero
	if h.hide != null or h.trade != null or h.sell != null or h.steal != null or h.pick != null or h.faint_t > 0 or h.roll_t > 0 or h.cover_t > 0 or g.hero_drag != null or h.atk_t > 0 or h.dead:
		update_hint(g,"",dt)
		return false
	if not access_target(h.pos).is_empty() and g._interact_target(true).get("type","") == "house_access":
		update_hint(g,"access",dt)
	else:
		update_hint(g,"",dt)
	if event_time > 0 and h.pos.distance_to(event_pos) < 80 and (x or z):
		resolve_event(g,x)
		return false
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
		rep = mini(10,rep+1)
		g._say(["Кошелёк вернулся хозяину. Уважение +1","Путник сыт. Уважение +1","Осведомитель снял до двух отметок розыска."][event])
	else:
		g.hero.coins += 20
		rep = maxi(-10,rep-2)
		g.heat += 1
		g._alarm(event_pos,8.0)
		g._say("Забрал 20 монет. Свидетели зовут стражу!")
	event_time = 0

func roof() -> void:
	velocity = Vector2.ZERO
	cops = []
	cop_t = -1.0
	lock = {}
	land_t = 0
	buffered = 0
	place = "roof"
	pos = ROOFS[index].get_center()+Vector2(0,80)
	motion = Vector2.ZERO
	displaced = Vector2.ZERO
	jump = 0

func enter(g,window: bool) -> void:
	if g.town != null:
		var was := place
		place = "street"
		g.houses.enter_site(g,index,window)
		if was == "roof" and not g.houses.on:
			place = "roof"      # не пустили: вор так и стоит у люка
		return
	configure()
	velocity = Vector2.ZERO
	hidden = false
	place = "room"
	pos = window_pos+Vector2(0,40) if window else door
	awake = g._clock_is_day() or exposed[index]
	resident = route[0] if awake else bed
	patrol = 0
	if not rooms[index].is_empty():
		var memory: Dictionary = rooms[index]
		awake = awake or memory.awake
		resident = memory.pos
		patrol = memory.patrol
	notice = 0
	progress = 0
	motion = Vector2.ZERO
	displaced = Vector2.ZERO
	cops = []
	lock = {}
	cop_t = -1.0
	grid = null
	# стража идёт следом: за вором гнались, его здесь уже видели или он в розыске
	var chased := false
	for e in g.enemies:
		if not e.dead and e.state == "chase" and not e.far and e.pos.distance_to(g.hero.pos) < 420.0:
			chased = true
	if chased:
		cop_t = 2.0
		message("Стража видела, куда ты нырнул!")
	elif exposed[index]:
		cop_t = 6.0
	elif g.heat >= 2:
		cop_t = 12.0

func leave(g) -> void:
	var via_roof := place == "roof"
	place = "street"
	cops = []
	cop_t = -1.0
	lock = {}
	g.hero.pos = ladders[index] if via_roof else doors[index]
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
	var use: bool = g.inp.interact and g.hero.faint_t <= 0
	motion = g.inp.move.limit_length(1)
	if g.hero.faint_t > 0:
		motion = Vector2.ZERO
	displaced = Vector2.ZERO
	preload("res://leaps.gd").breathe(g, dt)
	if motion != Vector2.ZERO:
		face = motion
	# голод считает по тому, идёт ли вор сейчас, а не по тому, как он сюда вошёл
	g.hero.moving = motion != Vector2.ZERO
	g.hero.sneaking = bool(g.inp.sneak)
	var step := motion * (112 if g.inp.sneak else 225) * dt
	if place == "roof":
		land_t = maxf(0,land_t-dt)
		if jump > 0:
			jump = maxf(0,jump-dt)
			var u := 1.0-jump/0.42
			pos = origin.lerp(landing, u+0.12*u*(1-u)*(2*u-1))
			if jump <= 0:
				land_t = 0.14
				velocity = Vector2(jump_dir*155,0) if motion.x*jump_dir>0 else Vector2.ZERO
			return
		var sprint := 114 if g.inp.sneak else 265
		velocity = velocity.move_toward(motion*sprint,dt*(2100 if motion.length()>0 else 3000))
		var before := pos
		pos = walk(pos,velocity*dt,ROOFS[index].grow(-18),[])
		displaced = pos-before
		gait = fposmod(gait+displaced.length()/(4.0 if g.inp.sneak else 6.0),12.0)
		if g.inp.roll and g.hero.faint_t <= 0:
			buffered = 0.18
		buffered = maxf(0,buffered-dt)
		if use and pos.distance_to(ROOFS[index].get_center()) < 50:
			enter(g,true)
		elif use and pos.distance_to(roof_ladder()) < 48:
			leave(g)
		elif buffered>0 and motion.y>0.5 and pos.y>ROOFS[index].end.y-34:
			# к нижнему краю и Пробел: вниз, на улицу. С Shift тихо
			buffered = 0
			leave(g)
			preload("res://leaps.gd").drop(g, bool(g.inp.sneak))
		elif buffered>0 and absf(pos.x-ROOFS[index].get_center().x)>=100:
			if motion.x*(pos.x-ROOFS[index].get_center().x)>=0:
				start_jump()
			buffered = 0
	else:
		if hidden:
			tick_room(g,dt)
			if use:
				hidden = false
			return
		if pos.distance_to(screen_pos)<61 and use and notice<0.7 and lock.is_empty():
			hidden = true
			notice = 0
			lock = {}
			# спрятался на глазах у стражника — он пойдёт за ширму
			for cop in cops:
				cop.saw_hide = cop.sees
			return
		var before := pos
		pos = walk(pos,step,ROOM_BOUNDS,blocks)
		displaced = pos-before
		gait = fposmod(gait+displaced.length()/(4.0 if g.inp.sneak else 5.0),12.0)
		if use and lock.is_empty() and pos.distance_to(door) < 70:
			leave(g)
		elif use and lock.is_empty() and pos.distance_to(window_pos) < 65:
			roof()
			pos = ROOFS[index].get_center()
		else:
			tick_room(g,dt)

func start_jump() -> void:
	var side := 1 if pos.x > ROOFS[index].get_center().x else -1
	var next := index+side
	if next < 0 or next > 2 or absf(pos.x-ROOFS[index].get_center().x) < 100:
		return
	origin = pos
	jump_dir = side
	index = next
	var r: Rect2 = ROOFS[index]
	landing = Vector2(r.get_center().x-side*130,clampf(pos.y,r.position.y+26,r.end.y-26))
	jump = 0.42

func chest() -> Vector2:
	return PLANS[sector+index][7]

func collect(g,i: int) -> void:
	taken[i] = true
	if job >= 0 and job < FEES.size() and ordered(i):
		_cargo_job = job
		message("Заказ у тебя. Вынеси добычу через ворота или люк.")
	else:
		g.hero.coins += 24
		message("В сундуке 24 монеты.")

func tick_room(g,dt: float) -> void:
	var d := resident.distance_to(pos)
	if not awake and (g._clock_is_day() or (not hidden and ((not g.inp.sneak and motion.length()>0 and d<245) or d<85))):
		awake = true
		message("Хозяин проснулся!")
	if awake:
		resident_dir = resident.direction_to(route[patrol])
		var goal: Vector2 = route[patrol]
		var before := resident
		resident = resident.move_toward(goal,dt*78)
		resident_gait = fposmod(resident_gait+before.distance_to(resident)/5.0,12.0)
		if resident == goal:
			patrol = (patrol+1)%route.size()
		var visible := not hidden and d < (165 if g.inp.sneak else 275)
		for wall in walls:
			if blocked_by(wall,pos,resident):
				visible = false
		notice = clampf(notice+dt*(0.78 if visible else -0.5),0,1)
		if notice >= 1 and not exposed[index]:
			exposed[index] = true
			g.heat += 1
			g.ever_chase = true
			report_crime(g)
			if cop_t < 0.0 and cops.is_empty():
				cop_t = 4.0
			message("Тебя узнали! Хозяин зовёт стражу!")
	rooms[index] = {"awake":awake,"pos":resident,"patrol":patrol}
	if tick_cops(g,dt):
		return
	if hidden or g.hero.faint_t > 0:
		progress = 0
		return
	if tick_lock(g,dt):
		return
	if pos.distance_to(chest()) < 76 and not taken[index] and g.inp.interact:
		lock = {"cur":0,"pins":3,"pos":0.0,"dir":1.0,"zone":randf_range(0.35,0.7),"fails":0,"flash":0.0}
		return
	if pos.distance_to(table_pos)<85 and g.inp.interact and not searched[index]:
		searched[index] = true
		g.hunger = minf(100,g.hunger+18)
		message("Лепёшка • сытость +18")

func message(s: String) -> void:
	note = s
	note_time = 3.5

# замок сундука в доме: та же полоска, что и на улице
func tick_lock(g,dt: float) -> bool:
	if lock.is_empty():
		return false
	if motion.length() > 0.1:
		lock = {}
		return false
	lock.pos += lock.dir*dt*1.1
	if lock.pos > 1.0 or lock.pos < 0.0:
		lock.pos = clampf(lock.pos,0.0,1.0)
		lock.dir = -lock.dir
	lock.flash = maxf(0.0,lock.flash-dt)
	progress = 0.01      # поза взлома
	if g.inp.interact:
		if absf(lock.pos-lock.zone) < 0.075+0.02*float(g._up("picks")):
			lock.cur += 1
			lock.flash = 0.2
			lock.zone = randf_range(0.15,0.85)
			g._sfx("pin",null,0.0)
			if lock.cur >= lock.pins:
				lock = {}
				progress = 0
				collect(g,index)
				awake = true
		else:
			lock.fails += 1
			lock.pos = 0.0
			lock.dir = 1.0
			g._sfx("scrape",null,0.0)
			awake = true
			notice = clampf(notice+0.35,0,1)
			message("Скрежет!")
			if lock.fails >= 3+g._up("picks"):
				lock = {}
				progress = 0
				message("Отмычка сломалась.")
	return true

# ---------- стража в доме ----------

func build_grid() -> void:
	grid = AStarGrid2D.new()
	var cell := 20.0
	grid.region = Rect2i(0,0,int(ceil(ROOM_BOUNDS.size.x/cell)),int(ceil(ROOM_BOUNDS.size.y/cell)))
	grid.cell_size = Vector2(cell,cell)
	grid.offset = ROOM_BOUNDS.position+Vector2(cell,cell)/2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var p := grid.offset+Vector2(x,y)*cell
			for block in blocks:
				if block.grow(8).has_point(p):
					grid.set_point_solid(Vector2i(x,y),true)
					break

func free_cell(p: Vector2) -> Vector2i:
	var base := Vector2i(((p-ROOM_BOUNDS.position)/20.0).floor()).clamp(Vector2i.ZERO,grid.region.size-Vector2i.ONE)
	for r in 6:
		for dy in range(-r,r+1):
			for dx in range(-r,r+1):
				var c := base+Vector2i(dx,dy)
				if grid.region.has_point(c) and not grid.is_point_solid(c):
					return c
	return base

func sees_hero(from: Vector2) -> bool:
	if hidden or from.distance_to(pos) > 440.0:
		return false
	for wall in walls:
		if blocked_by(wall,pos,from):
			return false
	return true

# возвращает true, если вора схватили
func tick_cops(g,dt: float) -> bool:
	if cop_t >= 0.0:
		cop_t -= dt
		if cop_t < 0.0:
			build_grid()
			var n := 2 if g.heat >= 3 else 1
			for k in n:
				cops.append({"pos":door+Vector2(k*56-28*(n-1),-12),"seen":pos,"face":Vector2.UP,"lost":0.0,"sees":false,"saw_hide":false,"moving":false,"search":k,"wait":0.9})
			awake = true
			g.ever_chase = true
			g._sfx("shout",null,0.0)
			message("В дом вошла стража!")
	var gone: Array = []
	for cop in cops:
		cop.sees = sees_hero(cop.pos)
		# вошёл и осматривается: есть миг, чтобы рвануть прочь
		if cop.wait > 0.0:
			cop.wait -= dt
			continue
		var goal: Vector2 = cop.seen
		var speed := 100.0
		if cop.sees:
			cop.seen = pos
			cop.lost = 0.0
			goal = pos
			speed = 165.0
		elif cop.saw_hide and hidden:
			goal = screen_pos
			speed = 140.0
		else:
			cop.lost += dt
			if cop.lost > 9.0:
				goal = door
			elif cop.pos.distance_to(goal) < 24.0:
				cop.search = (int(cop.search)+1)%route.size()
				cop.seen = route[cop.search]
		var path := grid.get_point_path(free_cell(cop.pos),free_cell(goal),true)
		var next: Vector2 = goal if path.size() < 3 else path[1]
		var before: Vector2 = cop.pos
		cop.pos = cop.pos.move_toward(next,speed*dt)
		cop.moving = cop.pos.distance_to(before) > 0.1
		if cop.moving:
			cop.face = before.direction_to(cop.pos)
			cop.gait = fposmod(float(cop.get("gait",0))+before.distance_to(cop.pos)/5.0,12.0)
		if (not hidden or cop.saw_hide) and cop.pos.distance_to(pos) < 44.0 and g.hero.faint_t <= 0.0:
			arrest(g)
			return true
		if cop.lost > 9.0 and cop.pos.distance_to(door) < 30.0:
			gone.append(cop)
	for cop in gone:
		cops.erase(cop)
	if not gone.is_empty() and cops.is_empty():
		message("Стража ушла.")
	return false

func arrest(g) -> void:
	cops = []
	lock = {}
	cop_t = -1.0
	hidden = false
	place = "street"
	g.hero.pos = doors[index]
	g.cam_f = g.hero.pos-Vector2(640,380)
	g._update_cam(1.0)
	g._arrest("Тебя скрутили в доме и повели в зиндан.")

const GOLD = Color("f5cd7f")
const TEAL = Color("86e5d1")
const INK = Color("111825")
const PAPER = Color("f9ebce")

func label(c,p: Vector2,s: String,size:=18,col:=PAPER,width:=0) -> void:
	c.draw_string(ThemeDB.fallback_font,p,s,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width if width>0 else -1,size,col)

func panel(c,r: Rect2) -> void:
	c.draw_rect(r,INK)
	c.draw_rect(r.grow(-3),Color("936946"),false,2)

func person(c,style: String,p: Vector2,v: Vector2,t: float,still:=false,phase: float = -1.0) -> void:
	Pix.shadow(c,p,22,0.42)
	var f := face if v == Vector2.ZERO else v
	var look := Pix.Thief.facing(f)
	var moving := v.length()>0 and not still
	Pix.spr(c,"rig:%s:%s:%s"%[style,look[0],"stride" if moving else "breathe"],p.round(),3,int(phase if phase>=0 else t*24)%12 if moving else int(t*5)%16,look[1])

func status(g) -> String:
	return "Уважение %+d    Розыск %d    Награда за голову %d" % [rep,g.heat,g.heat*25]

func draw_street(g,c) -> void:
	if g.town!=null:
		# с улицы видны двери и соседних мест
		var here := area
		_store()
		for id in yards:
			if id==here or not (yards[id].doors as Array).any(func(d): return g._in_view(d,400)): continue
			area = id
			for k in YARD: set(k,yards[id][k])
			_doors_on(g,c)
		area = here
		if yards.has(here):
			for k in YARD: set(k,yards[here][k])
		else:
			doors = [] as Array[Vector2]
			ladders = [] as Array[Vector2]
	_doors_on(g,c)

func _doors_on(g,c) -> void:
	for i in doors.size():
		if not Facades.painted(g.lvl.city.fronts,wall_foot(doors[i])): Pix.spr(c,"house_door",wall_foot(doors[i])+Vector2(0,5),3)
		var p := wall_foot(ladders[i])
		var tall := false
		for f: Dictionary in g.lvl.city.fronts:
			if Rect2(Vector2(f.p)*3-Vector2(0,9),Vector2(192,18)).has_point(p):
				tall = f.high
		Pix.spr(c,"roof_ladder",p+Vector2(6,12),3,(1 if tall else 0)+(2 if ordered(i) else 0))
		if g.heat>0:
			# листовка: кого ищут и сколько дают
			var paper := p+Vector2(26 if doors[i].x<p.x else -72,-82)
			c.draw_rect(Rect2(paper-Vector2(2,2),Vector2(50,62)),INK)
			c.draw_rect(Rect2(paper,Vector2(46,58)),Color("e1bb83"))
			label(c,paper+Vector2(0,10),"РОЗЫСК",9,Color("8a1f1f"),46)
			c.draw_rect(Rect2(paper+Vector2(5,13),Vector2(36,1)),Color("8a1f1f"))
			Pix.spr(c,"rig:hero:down:idle",paper+Vector2(23,44),1,0,false,Color("815035"))
			label(c,paper+Vector2(0,55),"%d"%(25*g.heat),11,INK,46)
	if event_time>0 and not doors.is_empty() and not g.clean_shot:
		person(c,["citizen_w","citizen2","elder"][event],event_pos,Vector2.ZERO,g.time)
		label(c,event_pos+Vector2(-5,-87),"!",25,TEAL)

# подсказка у лестницы или события: показывается над героем
func prompt(g) -> String:
	if not doors.is_empty() and event_time>0 and event_pos.distance_to(g.hero.pos)<80:
		return "X  "+["Вернуть","Поделиться едой","Заплатить 10"][event]+"      Z  Обокрасть"
	if shown_hint == "access":
		return HINTS.access
	return ""

# строка заказа в углу экрана
func task() -> String:
	if job<0:
		return ""
	return "Заказ: вынеси из района" if cargo else "Заказ: "+HOMES[job]+("" if job<3 else " (Махалля)")
func tiles(c,r: Rect2,a: Color,b: Color) -> void:
	c.draw_rect(r,a)
	for y in range(int(r.position.y),int(r.end.y)-19,24):
		for x in range(int(r.position.x),int(r.end.x)-36,40):
			c.draw_rect(Rect2(x+2,y+2,37,21),b.lightened(0.018*((x*3+y*7)%5)))

func inside_hint() -> String:
	if place == "roof":
		return "roof"
	if hidden or pos.distance_to(screen_pos)<61:
		return "screen"
	if not lock.is_empty():
		return "lock"
	if pos.distance_to(chest())<76 and not taken[index]:
		return "chest"
	if pos.distance_to(table_pos)<85 and not searched[index]:
		return "table"
	return "room"

func draw_inside(g,c) -> void:
	var day: bool = g._clock_is_day()
	c.draw_rect(Rect2(0,0,1280,720),Color("2b3c58") if day else INK)
	var heading: String = HOMES[sector+index]
	if place == "roof":
		Decor.skyline(c,day,g.time,pos.x-640.0)
		for i in 3:
			var r: Rect2 = ROOFS[i]
			c.draw_rect(Rect2(r.position,r.size+Vector2(0,65)),Color("5b3940"))
			c.draw_texture_rect(Decor.roof_top(r.size,sector+i,day),Rect2(r.position,Vector2(r.size.x,r.size.y+24)),false)
			for k in 8:
				c.draw_rect(Rect2(r.position+Vector2(42*k,-12),Vector2(25,15)),Color("d79d67"))
			var center := r.get_center()
			c.draw_rect(Rect2(center-Vector2(36,24),Vector2(72,48)),INK)
			c.draw_rect(Rect2(center-Vector2(36,24),Vector2(72,48)),TEAL if ordered(i) else GOLD,false,4)
			Pix.spr(c,"urn",r.position+Vector2(55,69),3)
			Pix.spr(c,"plant",r.position+Vector2(280,70),3)
			for k in 3:
				Decor.block(c,center.x-26,center.y-13+k*12,52,4,Color("bd8850"))
			Decor.facade(c,r,sector+i,day)
			preload("res://city.gd").rooftop(c,r,g.time,day,sector+i)
			# Верх лестницы возле переднего края, отдельно от люка в дом.
			var lp := center + Vector2(0,104)
			for sx in [-18,18]:
				c.draw_rect(Rect2(lp+Vector2(sx-3,-14),Vector2(6,56)),Color("a76939"))
			for k in 4:
				c.draw_rect(Rect2(lp+Vector2(-18,-10+k*13),Vector2(36,4)),GOLD)
			Pix.spr(c,"lantern",r.position+Vector2(35,235),2)
			Decor.glow(c,r.position+Vector2(35,215),79,g.time)
			panel(c,Rect2(center.x-113,r.position.y-61,226,40))
			label(c,Vector2(center.x-113,r.position.y-34),HOMES[sector+i],18,TEAL if ordered(i) else GOLD,226)
		g.air.weather_pass(c,Vector2.ZERO)
		heading = "Крыши  /  "+heading
	else:
		Decor.interior(self,g,c,day)
		if day:
			var dx := clampf(g.air.slant*190,195-window_pos.x,1090-window_pos.x)
			for k in 3:
				g.air.shaft(c,window_pos+Vector2(k*30-30,-47),Vector2(dx,318),25,g.air.beam*0.36)
		for cop in cops:
			var cp: Vector2 = cop.pos
			person(c,"guard",cp,cop.face,g.time,not cop.moving,cop.get("gait",0))
			if cop.sees:
				Pix.weapon(c,"spear",cp+Vector2(0,-30),(pos-cp).angle(),3)
				label(c,cp+Vector2(-6,-92),"!",28,Color("ff6a5a"))
			else:
				Pix.weapon(c,"spear",cp+Vector2(18,-4),-PI/2.0,3)
		if awake:
			person(c,PEOPLE[sector+index],resident,resident_dir,g.time,false,resident_gait)
		else:
			Pix.spr(c,"rig:%s:down:die"%PEOPLE[sector+index],bed,3,2)
			label(c,bed+Vector2(28,-49+sin(g.time*2)*4),"Zzz",16,TEAL)
		c.draw_rect(Rect2(812,54,300,9),Color("493d46"))
		c.draw_rect(Rect2(812,54,300*notice,9),Color("f67259"))
		label(c,Vector2(812,42),"Тревога!" if exposed[index] else ("Житель на ногах" if awake else "Житель спит"),16,GOLD)
		if not lock.is_empty():
			var bp := chest()+Vector2(-90,-120)
			var half: float = 0.075+0.02*float(g._up("picks"))
			c.draw_rect(Rect2(bp.x-6,bp.y-6,192,36),Color(0,0,0,0.78))
			c.draw_rect(Rect2(bp.x,bp.y+10,180,14),Color("2a2438"))
			c.draw_rect(Rect2(bp.x+180.0*(lock.zone-half),bp.y+10,360.0*half,14),Color("49b36a"))
			c.draw_rect(Rect2(bp.x+180.0*lock.pos-2,bp.y+5,5,24),Color("ffe08a") if lock.flash<=0.0 else Color.WHITE)
			for k in int(lock.pins):
				c.draw_rect(Rect2(bp.x+k*22,bp.y-4,16,8),Color("f4d03f") if k<int(lock.cur) else Color("5a5470"))
		heading = "Дом  /  "+heading
	if not (place=="room" and hidden):
		draw_actor(g,c)
	label(c,Vector2(44,46),heading,26,GOLD)
	label(c,Vector2(45,76),g._clock_text()+("     Розыск %d"%g.heat if g.heat>0 else ""),15)
	g.draw_vitals(c, Vector2(513, 34))
	if not shown_hint.is_empty() and shown_hint != "access":
		var hint: String = HINTS[shown_hint]
		panel(c,Rect2(350,652,580,44))
		label(c,Vector2(350,680),hint,17,PAPER,580)
	if note_time>0:
		label(c,Vector2(0,627),note,19,TEAL,1280)

func blocked_by(r: Rect2,a: Vector2,b: Vector2) -> bool:
	var corners := [r.position, Vector2(r.end.x,r.position.y), r.end, Vector2(r.position.x,r.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4]) != null:
			return true
	return false

func draw_actor(g,c) -> void:
	var style: String = g._hero_style()
	var f := face if displaced.is_zero_approx() else displaced
	var dir := "right" if absf(f.x)>absf(f.y) else ("down" if f.y>=0 else "up")
	var flip := dir=="right" and f.x<0
	var anim := "idle"
	var frame := int(g.time*2)%2
	var lift := 0.0
	if place=="roof" and (jump>0 or land_t>0):
		var u := 1.0-jump/0.42
		lift = 4*u*(1-u)*87.0
		flip = jump_dir<0
		dir = "right"
		anim = "vault"
		frame = mini(4,int(u*5)) if jump>0 else 5
		if land_t>0:
			for i in 6:
				var dust := Vector2((i-2.5)*(5+80*(0.14-land_t)),-sin(land_t*22)*(6+i*2))
				c.draw_rect(Rect2(landing+dust,Vector2(5,4)),Color(0.94,0.78,0.51,land_t*5))
	elif place=="room" and progress>0:
		anim = "pick"
		frame = int(g.time*9)%4
	elif not displaced.is_zero_approx():
		anim = "sneak" if g.inp.sneak else ("run" if place=="roof" else "walk")
	if anim!="vault":
		var look := Pix.Thief.facing(f)
		dir = look[0]
		flip = look[1]
		if anim=="idle":
			anim = "breathe"
			frame = int(g.time*5)%16
		elif anim in ["run","walk","sneak"]:
			anim = "prowl" if anim=="sneak" else ("dash" if anim=="run" else "stride")
			frame = int(gait)
	Pix.shadow(c,pos,22-lift*0.1,0.48-lift*0.003)
	Pix.spr(c,"rig:%s:%s:%s"%[style,dir,anim],(pos-Vector2(0,lift)).round(),3,frame,flip)
