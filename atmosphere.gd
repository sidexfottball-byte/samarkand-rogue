extends RefCounted
const City = preload("res://city.gd")
# Один цикл неба для света, осадков, звуков шагов и обзора.
const Pix = preload("res://pix.gd")
const Motes = preload("res://motes.gd")
const Opt := preload("res://options.gd")
const NAMES = ["Ясно","Дождь","Туман","Песчаная буря","Жара"]
const KEYS = ["clear","rain","fog","sand","heat"]
# что погода меняет в игре: говорится один раз, когда она начинается
const NEWS = ["","Гроза: шаги почти не слышны, а под гром не слышно ничего.","Туман: стража видит недалеко.","Песчаная буря! Шаги тонут в ветре, стража быстро тебя теряет.","Жара: на солнце напечёт. Держись тени, пей, окунись в фонтан."]
const OMEN = ["","Тучи сходятся: скоро гроза.","Тянет сыростью: скоро туман.","Небо на краю порыжело: идёт песчаная буря.",""]
const SOON = ["","скоро гроза","скоро туман","скоро буря",""]
const SLOT := 150.0          # погода держится столько секунд с нарастанием и спадом
const COOL := 90.0           # столько секунд помогает фонтан
const SHADE = {"stall":Vector2(124,104),"pillar":Vector2(38,107),"fountain":Vector2(120,74),"lampstand":Vector2(27,95),"tut":Vector2(112,113)}
const COVER = ["deep","vault","library","house","mosque","tillakori","tomb","throne","treasury","dungeon","harem","gallery","guardhall","m_w1","m_w2","m_w3","m_e1","m_e2","m_e3","s_dark","s_shop","s_cellar","s_exam",
	"ks_hall","ks_guard","ks_treasury","ks_prison","ks_barracks","ks_stores","gr_tomb","gr_crypt","gr_medrese","gr_khanaka","bb_main","bb_west","bb_east",
	"ob_hall","ob_books","ob_tools","ob_vault","cr_forge","cr_weavers","cv_cell1","cv_cell2","cv_cell3","cv_stable","cv_store","cv_owner","rc_house","hm_shop","sl_den","og_chapel","og_kariz","og_cave","hovli"]
const SNOW_TRACK := 45.0      # сколько секунд виден след вора на снегу
var forced := -1
var kind := 0
var strength := 0.0
var rain := 0.0
var mist := 0.0
var sand := 0.0
var hot := 0.0
var cool := 0.0              # ещё столько вору не жарко
var told := -1               # о какой погоде уже сказали
var wet := 0.0
var snowy := false
var sun := 0.0
var amber := 0.0
var slant := 0.0
var beam := 0.0
var wind := 0.0
var elapsed := 0.0
var flap := 0.0                 # как далеко ушёл взмах навесов: копится, поэтому порыв ветра не дёргает полотно
var shade: Array[Rect2] = []
var marks: Array[Vector3] = []
var birds: Array[Dictionary] = []
var fruit_trees: Array[Vector2] = []
var patches: Array[Vector2] = []
var foot := 1
var rows := {}   # кусты хлопка по рядам: y -> [x, вид, наклон]
var sky := Color.WHITE
var shelter := false

func outside(g,p: Vector2) -> bool:
	var tile: Vector2i = g.lvl.tile_of(p)
	return g.lvl.is_floor(tile.x,tile.y) and not g.lvl.room_name_at(tile.x,tile.y) in COVER

# Дерево растёт в простенке: на стыке домов, иначе у внутренней колонны. Двери и калитки не закрывает.
func tree_spot(g,f: Dictionary) -> Vector2:
	var entries: Array = g.streets.doors+g.streets.ladders
	for pr in g.props:
		if pr.name=="darvoza": entries.append(pr.pos)
	for u: int in [192,0,70,127]:
		var side: int = f.p.x/16+(4 if u==192 else -1)
		if u in [192,0] and g.lvl.is_floor(side,f.p.y/16-1): continue
		if f.has("pic") and (u in [70,127] or g.lvl.city.fronts.any(func(o): return o.p==f.p+Vector2i(64 if u==192 else -64,0))): continue   # дома из Blender деревом не заслоняем
		var at := Vector2(f.p)*3+Vector2(u,-3)
		var clear := true
		for e: Vector2 in entries:
			if absf(e.x-at.x)<62 and absf(e.y-at.y)<150: clear = false
		if clear: return at
	return Vector2.INF

func setup(g):
	shade.clear()
	marks.clear()
	birds.clear()
	patches.clear()
	fruit_trees.clear()
	for f in g.lvl.city.fronts:
		if g.town==null and f.seed%3==0:      # в городе деревья у стен не растут (trees.gd)
			var spot := tree_spot(g,f)
			if spot!=Vector2.INF: fruit_trees.append(spot)
	preload("res://seasons.gd").carpet(g.lvl,fruit_trees)
	for pr in g.props:
		var nm: String = pr.name
		if SHADE.has(nm) and outside(g,pr.pos):
			shade.append(Rect2(pr.pos,SHADE[nm]))
	var streets := 0
	for room in g.lvl.rooms:
		if room[5] in COVER:
			continue
		if room[5]=="road":
			streets += 1
			if streets%5!=0: continue      # кусков улочек много: голуби не на каждом
		for i in 4:
			var p := Vector2(room[0]+room[2]*(0.17+0.21*i),room[1]+room[3]*(0.24+0.16*((i*3)%4)))*48
			patches.append(p)
		var center := Vector2(room[0]+room[2]*0.33,room[1]+room[3]*0.54)*48
		for i in 6:
			birds.append({"p":center+Vector2(17*i+9*sin(i*2.1),13*(i%3)+4*cos(i*1.7)),"fly":-1.0,"side":1 if i%3!=1 else -1,"seed":i*5+int(center.x)%7})
	plant_cotton(g)
	update(g,0.0)

func plant_cotton(g):
	rows.clear()
	for room in g.lvl.rooms:
		if not room[5] in g.lvl.def.get("soil",[]):
			continue
		var y: float = room[1]*48+38
		while y<(room[1]+room[3])*48-6:
			var list := []
			var n := int(y/36)
			var x: float = room[0]*48+22+(18 if n%2 else 0)
			while x<(room[0]+room[2])*48-14:
				var p := Vector2(x+Pix._h(int(x),n,5)*10-5,y)
				var free: bool = g.lvl.is_floor(int(p.x/48),int(p.y/48)) and not g.lvl.in_arik(p) and not g.lvl.in_arik(p+Vector2(20,0)) and not g.lvl.in_arik(p-Vector2(20,0)) and Pix._h(int(x),n,6)>0.08
				for b in g.lvl.def.get("bridges",[]):
					if Rect2(b[0]*48-60,b[1]*48-40,b[2]*48+120,b[3]*48+80).has_point(p): free = false
				for pr in g.props:
					if absf(pr.pos.x-p.x)<46 and absf(pr.pos.y-p.y)<40: free = false
				if p.distance_to(g.hero.pos)<70: free = false
				if free: list.append([p.x,int(Pix._h(n,int(x),7)*3),0.0])
				x += 36
			rows[y] = list
			y += 36

# ряд кустов: ветер качает волной, а от прохожего кусты клонятся в стороны
func bushes(g,c,y: float):
	var walkers := [g.hero.pos]
	for e in g.enemies:
		if not e.dead and absf(e.pos.y-y)<40: walkers.append(e.pos)
	for b in rows[y]:
		var p := Vector2(b[0],y)
		if not g._in_view(p,40): continue
		var push := gust(p)*0.9
		for w: Vector2 in walkers:
			var d: Vector2 = p-w
			if absf(d.x)<44 and absf(d.y)<30:
				push += signf(d.x+0.01)*2.4*(1-absf(d.x)/44.0)
		b[2] = lerpf(b[2],push,0.18)
		c.draw_rect(Rect2(p.x-15,p.y-4,30,4.5),Color(0.08,0.04,0.12,0.38))
		var thirst: int = g.Kishlak.bush(g, p)      # кишлак: поле без воды стоит сухим, с водой оживает
		if thirst < 2:
			c.draw_texture_rect(g.Kishlak.cotton(thirst), Rect2(p+Vector2(-18+b[2]*1.5,-34),Vector2(36,39)), false)
			continue
		Pix.spr(c,"cotton",p,3,b[1]*5+clampi(roundi(b[2])+2,0,4))

# какая погода стоит в этот час. Одно и то же у хозяина и у друга
static func plan(clock: float,day: int) -> int:
	return [0,1,0,3,0,2,1,2][(int(clock/SLOT)+day*3+5)%8]

func update(g,dt: float):
	elapsed += dt
	var clock: float = g.clock
	sun = g._sun_seen()
	slant = clampf((390.0-clock)/345.0,-1,1) if sun>0 else 0.19
	amber = smoothstep(0.5,1.0,absf(slant))*smoothstep(0,0.5,sun)
	wind = sin(elapsed*1.3)+0.4*sin(elapsed*3.1)
	flap += dt*(2.4+absf(wind)*1.2)
	var phase := fposmod(clock,SLOT)
	kind = plan(clock,int(g.day_n))
	strength = smoothstep(5,20,phase)*(1.0-smoothstep(128,146,phase))
	if kind==0 and g.season()==1 and clock>g.DAWN_END and clock<g.DAY_END:
		kind = 4          # летом ясный день это жара
	if g.autotest or g.scn:
		kind = 0
	if forced>=0:
		kind = forced
		strength = 1
	if kind==0:
		strength = 0
	rain = strength if kind==1 else 0
	mist = strength if kind==2 else 0
	sand = strength if kind==3 else 0
	hot = strength if kind==4 else 0
	cool = maxf(0.0,cool-dt)
	if kind==0 or strength<0.05: told = -1
	elif told!=kind and strength>0.3:
		told = kind
		if g.live and g.mode=="play" and g.town!=null and outside(g,g.hero.pos): g._say("Снегопад: видно хуже, а следы скоро заметёт." if snowy and kind==1 else NEWS[kind],5.0)
	snowy = g.lvl != null and g.lvl.season==3
	wet = 0.0 if snowy else move_toward(wet,rain,dt*(0.25 if rain>wet else 0.007))
	if forced>=0 and not snowy:
		wet = rain
	beam = sun*(1.0-strength*(0.91 if kind!=4 else 0.0))
	sky = Color("98b4ed").lerp(Color("ffdfaa"),sun).lerp(Color("ff9750"),amber)
	shelter = not outside(g,g.hero.pos)
	Motes.step(g,elapsed)
	for i in range(marks.size()-1,-1,-1):
		if elapsed-marks[i].z>(SNOW_TRACK if snowy else 4.5):
			marks.remove_at(i)
	for b in birds:
		if b.fly<0 and b.p.distance_to(g.hero.pos)<(62 if g.hero.sneaking else 145):
			b.fly = 0.0
			b.side = 1 if b.p.x>g.hero.pos.x else -1
			g.juice.dust(b.p,1,Vector2.ZERO,0.4)
			if int(b.seed)%3==0: g._sfx("flap",b.p)
			if int(b.seed)%4==0: Motes.note("feather",b.p,int(b.seed)%6)
		if b.fly>=0:
			b.fly += dt
			if b.fly>24 and b.p.distance_to(g.hero.pos)>790:
				b.fly = -1.0

func cycle(g):
	forced = (forced+2)%6-1
	g._say("Погода по часам" if forced<0 else "Погода • "+NAMES[forced],2.0)

func vision(g,p: Vector2) -> float:
	if strength<0.001 or not outside(g,p):
		return 1.0
	return 1.0-0.31*mist-0.5*sand-0.06*rain-0.12*hot

# насколько вокруг этой точки метёт песок: 0 в доме, 1 в самой буре
func dust(g,p: Vector2) -> float:
	return sand if sand>0.0 and outside(g,p) else 0.0

# вору жарко: на солнце, не под навесом и не после купания
func sweat(g) -> float:
	return hot if hot>0.0 and cool<=0.0 and not shelter and not shade_at(g.hero.pos) else 0.0

func steps(g,p: Vector2) -> float:
	return 1.0-(0.34 if snowy else 0.6)*rain-0.5*sand if rain+sand>0 and outside(g,p) else 1.0

func trail(g,p: Vector2):
	if not outside(g,p):
		return
	foot = -foot
	if wet>0.1 or g.puddles.forever.any(func(r): return r.grow(-14.0).has_point(p)): Motes.note("splash",p+Vector2(foot*5,0))
	marks.append(Vector3(p.x+foot*5,p.y-2,elapsed))
	if marks.size()>(90 if snowy else 15):
		marks.pop_front()

func delta(height: float) -> Vector2:
	return Vector2(slant*1.34,0.52+absf(slant)*0.46)*height

func shade_at(p: Vector2) -> bool:
	for item in shade:
		var v := p-item.position
		var d := delta(item.size.y)
		if v.y>=0 and v.y<=d.y and absf(v.x-d.x*v.y/d.y)<item.size.x*0.5:
			return true
	return false

func cloud_center() -> Vector2:
	return Vector2(360+fposmod(elapsed*23+1000,4040)-620,1380+sin(elapsed*0.12)*194)

# ночью тень человека падает от ближних огней: чем ближе огонь, тем она гуще
# тени людей копятся и ложатся одним рисунком: сорок отдельных лоскутов тормозили площадь
var _sh_pts := PackedVector2Array()
var _sh_cols := PackedColorArray()
var _sh_idx := PackedInt32Array()
func _patch(pts: PackedVector2Array,cols: PackedColorArray):
	var from := _sh_pts.size()
	_sh_pts.append_array(pts)
	_sh_cols.append_array(cols)
	for i in range(1,pts.size()-1):
		_sh_idx.append(from)
		_sh_idx.append(from+i)
		_sh_idx.append(from+i+1)

func _spill(c):
	if not _sh_idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_sh_idx,_sh_pts,_sh_cols)
	_sh_pts.clear()
	_sh_cols.clear()
	_sh_idx.clear()

# огни у экрана: перебирать на каждого человека все факелы города незачем
var _fire: Array[Vector4] = []
func _fires(g):
	_fire.clear()
	for t: Vector2 in g.lvl.torches:
		if g._in_view(t,460): _fire.append(Vector4(t.x,t.y+70,330.0,1.0))
	for l: Vector4 in g.lamps:
		if l.w>0.0 and g._in_view(Vector2(l.x,l.y),l.z+130): _fire.append(Vector4(l.x,l.y+60,l.z,l.w))

func fire_shadow(p: Vector2):
	var best := []
	for f in _fire: _weigh(best,p,Vector2(f.x,f.y),f.z,f.w)
	best.sort_custom(func(m,n): return m[0]>n[0])
	for k in mini(2,best.size()):
		var way: Vector2 = (best[k][1]*Vector2(1,0.62)).normalized()*Vector2(1,0.7)
		var far: float = 46.0+22.0*(1.0-best[k][0])
		var side := Vector2(-way.y,way.x)*Vector2(9,6)+Vector2(4*absf(way.y),0)
		var dark := Color(0.05,0.02,0.10,0.50*minf(1.0,best[k][0]*1.6)*(1.0-beam))
		var at := p+Vector2(0,-3)
		_patch(PackedVector2Array([at-side,at+side,at+way*far+side*1.5,at+way*far*1.12,at+way*far-side*1.5]),PackedColorArray([dark,dark,Color(dark,dark.a*0.25),Color(dark,0.0),Color(dark,dark.a*0.25)]))

func _weigh(best: Array,p: Vector2,at: Vector2,r: float,w: float):
	var d := p-at
	var t := 1.0-(d*Vector2(1,1.3)).length()/r
	if t>0.06 and d.length()>12: best.append([t*w,d])

func daylight(p: Vector2) -> float:
	var dist := ((p-cloud_center())*Vector2(1,1.9)).length()
	var cloud := (1.0-smoothstep(130,470,dist))*0.28*beam
	return (0.33 if shade_at(p) else 1.0)*(1.0-0.38*(strength-hot))*(1.0-cloud)

func _lay(p: Vector2,w: float,h: float,power: float):
	var d := delta(h)
	var side := Vector2(w*0.5,0)
	var a := Color(0.07,0.035,0.15,power)
	var b := Color(0.11,0.08,0.2,power*0.63)
	_patch(PackedVector2Array([p-side,p+side,p+d+side,p+d-side]),PackedColorArray([a,a,b,b]))

func shadow(c,p: Vector2,w: float,h: float,power: float):
	var d := delta(h)
	var side := Vector2(w*0.5,0)
	var a := Color(0.07,0.035,0.15,power)
	var b := Color(0.11,0.08,0.2,power*0.63)
	c.draw_polygon(PackedVector2Array([p-side,p+side,p+d+side,p+d-side]),PackedColorArray([a,a,b,b]))

const Stamp := preload("res://stamp.gd")      # что не меняется, рисуется одним вызовом
func _mosaic(c):
	for i in 64:
		var v := Vector2.from_angle(i*TAU/64)*Vector2(1,0.7)
		for k in 3:
			var d := 128+12*k+20*cos(i*PI*0.25)
			c.draw_rect(Rect2((v*d).round(),Vector2(10,8)),Color("38989a") if k==1 else Color("be9151"))
	for i in 8:
		var v := Vector2.from_angle(i*TAU/8)*Vector2(183,125)
		c.draw_rect(Rect2(v.round(),Vector2(12,9)),Color("eed496"))

func ground(g,c):
	g.lvl.city.draw(g,c,self)
	g.lvl.city.canal(g,c,self)
	g.Kishlak.ground(g,c)      # заслонки и хлопок; пока поле сохнет, арык пустой
	for at in fruit_trees:
		if not g._in_view(at,180): continue
		City.treeshade(c,at,delta(108),0.22+beam*0.27,wind)
		Pix.Props.green(c,"anar",at,g.lvl.season,elapsed,gust(at)*5.0)
	garlands(g,c)
	if beam>0 and g._in_view(cloud_center(),500):
		c.draw_set_transform(cloud_center(),0,Vector2(1,0.526))
		for k in 8:
			c.draw_circle(Vector2.ZERO,465-43*k,Color(0.13,0.12,0.23,0.021*beam))
		c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for item in shade:
		if g._in_view(item.position,260):
			if item.size==SHADE.tut:
				City.treeshade(c,item.position,delta(item.size.y),0.2+0.29*beam,wind)
			else:
				shadow(c,item.position,item.size.x,item.size.y,0.19+0.30*beam)
	if wet>0.02:
		Stamp.tend("sheen",4,func(s):
			for item in shade:
				if g._in_view(item.position,300): City.sheen(s,item.position,wet,sun,elapsed))
		Stamp.show(c,"sheen")
	if beam>0.02:
		for e in g.enemies:
			if not e.dead and g._in_view(e.pos,120) and outside(g,e.pos):
				_lay(e.pos,23,55,0.32*beam)
		if not shelter:
			for at in g.net.bodies(g): _lay(at,25,60,0.34*beam)
		_spill(c)
	if beam<0.6:
		_fires(g)
		for e in g.enemies:
			if not e.dead and g._in_view(e.pos,60): fire_shadow(e.pos)
		for at in g.net.bodies(g): fire_shadow(at)
		_spill(c)
	for m in marks:
		var age := elapsed-m.z
		if snowy:
			# след в снегу: вдавленная подошва и светлый край, со временем заметает
			var left: float = minf(1.0,(SNOW_TRACK-age)/15.0)
			c.draw_rect(Rect2(m.x-3,m.y-6,6,9),Color(0.42,0.49,0.67,0.62*left))
			c.draw_rect(Rect2(m.x-3,m.y+3,6,1.5),Color(0.96,0.98,1.0,0.7*left))
			continue
		c.draw_rect(Rect2(m.x-3,m.y-6,7,10),Color(0.09,0.055,0.08,0.35*(1-age/4.5)))
		if age<0.36:
			for i in 4:
				var pos := Vector2(m.x+(i-1.5)*age*35,m.y-age*(34+i*11))
				c.draw_rect(Rect2(pos,Vector2(4,4)),Color(0.94,0.76,0.48,(0.36-age)*(1-rain)))
	if g.lvl.key=="bazaar":
		# Восьмиконечная мозаика вокруг фонтана.
		var p := Vector2(34.5,31.5)*48
		if g._in_view(p,260):
			Stamp.draw(c,"mosaic",p,_mosaic)

func prop(c,nm: String,p: Vector2,g=null):
	if nm=="stall":
		var tent=g.Tents.at(p) if g!=null and g.town!=null else null      # полотно, на которое прыгает вор
		# полотняный навес: край качается, у каждого своя фаза
		var dye := int(p.x/48.0)%4
		var beat := int(flap+p.x*0.03)%8
		if preload("res://facades.gd").stall({"row":0},0)>=0: Pix.spr(c,"awning",p+Vector2(0,-30),3,32+dye*8+beat) if tent==null else g.Tents.cloth(g,c,p+Vector2(0,-30),64+beat if tent["prop"].get("shut",1)==0 else 32+dye*8+beat,tent)      # из Blender: провисает и дышит
		else: Pix.spr(c,"awning",p+Vector2(0,-33),3,dye*8+beat)
		var hook := p+Vector2(-47+roundi(wind*2),-34)
		c.draw_line(p+Vector2(-44,-60),hook-Vector2(0,26),Color("3a2530"),1.5)
		Pix.spr(c,"lantern",hook,2,1 if sun>0.72 else 0)
		if sun<=0.72:
			for k in 7:
				c.draw_circle(hook-Vector2(0,10),8+9*k,Color(1.0,0.57,0.16,(0.09-0.011*k)*(1-sun)*(0.94+0.06*sin(elapsed*7+p.x))))
	elif nm=="lampstand":
		if sun<0.4 and not snowy and rain<0.2: Motes.moths(c,p+Vector2(0,-80),elapsed,1.0-sun*2.5)
	elif nm=="tandir":
		Motes.embers(c,p+Vector2(0,-46),elapsed,5,44.0,wind)
	elif nm=="fountain" and Pix.Props.has(nm):
		jets(c,p)
	elif nm=="fountain":
		# струи падают из верхней чаши дугой, у воды расходятся круги
		for side in [-1,1]:
			for i in 26:
				var u := fposmod(elapsed*1.5+i*0.0385,1.0)
				var at := p+Vector2(side*(21+u*19),-88+u*u*56-sin(u*PI)*5)
				var wide := 1.5 if i%3 else 3.0
				c.draw_rect(Rect2((at/1.5).round()*1.5,Vector2(wide,4.5 if u>0.4 else 3.0)),Color(0.80,0.97,1,0.85-0.35*u))
			for j in 3:
				var r := fposmod(elapsed*15+j*6,18)
				c.draw_set_transform(p+Vector2(side*40,-31),0,Vector2(1,0.42))
				c.draw_arc(Vector2.ZERO,r,0,TAU,18,Color(0.83,0.98,1,(1-r/18)*0.7),1.5)
				c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		for k in 9:
			# блики гуляют по воде
			var f := fposmod(elapsed*0.6+k*0.37,1.0)
			var at := p+Vector2(sin(k*2.4)*48,-35+cos(k*1.9)*9)
			c.draw_rect(Rect2((at/1.5).round()*1.5,Vector2(3+3*(k%3),1.5)),Color(0.93,1,0.98,sin(f*PI)*0.8))

# фонтан из Blender: столбик из навершия, струи с края верхней чаши, где упали — брызги
func jets(c,p: Vector2):
	var puff := 1.0+0.22*sin(elapsed*2.3+p.x)
	for i in 14:
		var u := fposmod(elapsed*1.9+i/14.0,1.0)
		var side := -1.0 if i%2 else 1.0
		var at := p+Vector2(side*u*(9+i%3*3),-108-sin(u*PI*0.92)*15*puff)
		c.draw_rect(Rect2((at/1.5).round()*1.5,Vector2(1.5,3.0 if u<0.5 else 1.5)),Color(0.90,0.99,1,0.95-0.45*u))
	for s in 6:
		var a := s*TAU/6+0.52
		var rim := Vector2(cos(a)*26,sin(a)*9)
		var fall := p+Vector2(rim.x*1.5,-43+rim.y*1.25)      # куда ложится струя
		var from := p+Vector2(rim.x,-103+rim.y)
		for i in 11:
			var u := fposmod(elapsed*1.7+i/11.0+s*0.13,1.0)
			var at := Vector2(lerpf(from.x,fall.x,u),lerpf(from.y,fall.y,u*u))
			c.draw_rect(Rect2((at/1.5).round()*1.5,Vector2(1.5,6.0 if u>0.45 else 3.0)),Color(0.82,0.97,1,0.85-0.25*u) if i%3 else Color(1,1,1,0.9))
		for j in 3:
			var u := fposmod(elapsed*2.4+j/3.0+s*0.21,1.0)
			var at := fall+Vector2((j-1)*7*u,-9*sin(u*PI))
			c.draw_rect(Rect2((at/1.5).round()*1.5,Vector2(1.5,1.5)),Color(0.94,1,1,1-u))

# порыв ветра в точке: волна идёт по улице, деревья качаются по очереди
func gust(p: Vector2) -> float:
	return sin(elapsed*1.3-p.x*0.006)*0.7+0.45*sin(elapsed*3.1-p.x*0.013+p.y*0.004)

# полотна всех лучей кадра уходят на экран одним вызовом
var ray_pts := PackedVector2Array()
var ray_cols := PackedColorArray()
var ray_ids := PackedInt32Array()
func shaft(c,p: Vector2,offset: Vector2,w: float,amount: float):
	if amount<0.003:
		return
	var tint := Color("fff5bc").lerp(Color("ffae59"),amber)
	for j in 4:
		var v := Vector2(w*(1.1-0.21*j),0)
		var a := Color(tint,amount*(0.21 if j<3 else 0.34))
		var b := Color(tint,0)
		var n := ray_pts.size()
		ray_pts.append_array([p-v*0.31,p+v*0.31,p+offset+v,p+offset-v])
		ray_cols.append_array([a,a,b,b])
		ray_ids.append_array([n,n+1,n+2,n,n+2,n+3])
	for k in 13:
		var u := fposmod(k*0.618+elapsed*0.045,1)
		var at := p+offset*u+Vector2(sin(k*17+elapsed)*w*(0.15+u*0.5),0)
		# пылинка сторонится вора и вспыхивает, когда повернётся к солнцу
		var off := at-Motes.stir-Vector2(0,-34)
		if off.length_squared()<4900.0: at += off.normalized()*(70.0-off.length())*0.55
		var big := 3.0 if k%3 else 4.5
		c.draw_rect(Rect2((at/1.5).round()*1.5,Vector2(big,3)),Color(tint,minf(1,amount*2.7)*sin(u*PI)*(0.55+0.45*sin(elapsed*2.7+k*1.9))))

func sky_pass(g,c):
	var o: Vector2 = g.cam
	airborne(g,c,o)

func garlands(g,c):
	if g.lvl.key=="bazaar" and (g._in_view(Vector2(1640,1136),900) or g._in_view(Vector2(1640,1575),900)):
		# Гирлянды над торговыми рядами.
		Stamp.tend("garlands",4,_garlands)
		Stamp.show(c,"garlands")

func _garlands(c):
	for y in [1136,1575]:
		for i in 4:
			var p := Vector2(1115+285*i,y)
			for k in 15:
				var f := k/14.0
				var at := p+Vector2(19*k,42*f*(1-f)+3*sin(elapsed*1.7+f*2.8))
				c.draw_rect(Rect2(at.round(),Vector2(20,2)),Color("543638"))
				if k%2==1:
					var col: Color = [Color("c35e48"),Color("297b85"),Color("e3b967")][(i+k)%3]
					var flutter := Vector2(sin(elapsed*3+k)*4+wind*3,20+3*sin(k+elapsed*2))
					c.draw_colored_polygon(PackedVector2Array([at,at+Vector2(16,0),at+Vector2(8,0)+flutter]),col)
var tuts := []                  # шелковицы и комнаты под небом: список на весь район, а не поиск каждый кадр
var tuts_of := -1
var tuts_in := []
var open_rooms: Array[Rect2] = []
var open_of := -1
var open_lvl = null
func airborne(g,c,o: Vector2):
	Motes.draw(c,g._in_view)
	if Motes.on():
		for at in fruit_trees:
			if g._in_view(at,120): Motes.shed(c,at,true,g.lvl.season,elapsed,wind)
		if tuts_of!=g.props.size() or not is_same(tuts_in,g.props):
			tuts_of = g.props.size()
			tuts_in = g.props
			tuts = g.props.filter(func(q): return q.name=="tut")
		for pr in tuts:
			if g._in_view(pr.pos,120): Motes.shed(c,pr.pos,false,g.Orchard.seen(g),elapsed,wind)
	for b in birds:
		var f: float = b.fly
		if f>5:
			continue
		if Pix.Props.has("pigeon"):
			pigeon(g,c,b)
			continue
		var p: Vector2 = b.p
		if f>=0:
			p += Vector2(b.side*f*195,-f*195-65*sin(minf(f,1.0)*PI/2))
		if not g._in_view(p):
			continue
		var id := int(b.seed)
		var pose := 0
		if f>=0:
			pose = 3+int(elapsed*14.0+id)%3
		else:
			# ходит, клюёт, замирает
			var beat := fposmod(elapsed*0.9+id*0.37,4.0)
			pose = 1 if beat<1.4 and int(elapsed*5.0+id)%2==0 else (2 if beat>3.2 and int(elapsed*6.0)%2==0 else 0)
			if beat>3.2: p.x += (beat-3.2)*8.0*b.side
			c.draw_rect(Rect2(p+Vector2(-9,-2),Vector2(18,3)),Color(0.05,0.02,0.1,0.32))
		Pix.spr(c,"pigeon",(p/1.5).round()*1.5,3,(id%3)*6+pose,b.side<0)
	if shelter:
		return
	if beam>0.12 and Opt.v["weather"]:      # в ливень луч слабее одной сотой: его не видно, а стоил он как все прохожие
		ray_pts.clear()
		ray_cols.clear()
		ray_ids.clear()
		if open_of!=g.lvl.rooms.size() or open_lvl!=g.lvl:
			open_of = g.lvl.rooms.size()
			open_lvl = g.lvl
			open_rooms.clear()
			for room in g.lvl.rooms:
				if not room[5] in COVER: open_rooms.append(Rect2(room[0]*48,room[1]*48,room[2]*48,room[3]*48))
		for rect in open_rooms:
			if not rect.intersects(Rect2(o-Vector2(160,160),Vector2(1600,1040))):
				continue
			for i in range(0,int(rect.size.x),300):
				var high := minf(795,rect.size.y*1.04)
				var dx := slant*minf(448,rect.size.x*0.44)
				var x := rect.position.x+90+i+15*sin(elapsed*0.33+i)
				if x+dx<rect.position.x or x+dx>rect.end.x:
					continue
				var p := Vector2(x,rect.position.y-66)
				# луч за краем экрана не рисуем
				if p.y>o.y+760 or p.y+high<o.y-40 or maxf(x,x+dx)+210<o.x-40 or minf(x,x+dx)-125>o.x+1320:
					continue
				shaft(c,p,Vector2(dx,high),112,beam*0.47)
				shaft(c,p+Vector2(86,0),Vector2(dx,high*0.91),24,beam*0.33)
		if not ray_ids.is_empty():
			RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),ray_ids,ray_pts,ray_cols)
	weather_pass(c,o,g.lvl)
	drifting(g,c,o)

# голубь из Blender: стая срывается не разом, сначала бьёт крыльями, потом идёт дугой с плавным махом
func pigeon(g,c,b: Dictionary):
	var id := int(b.seed)
	var f: float = b.fly-(id%5)*0.09
	var p: Vector2 = b.p
	if not g._in_view(p,60.0+maxf(0.0,f)*330.0):
		return
	var pose := 0
	var faces: float = b.side
	if b.fly<0:
		# ходит, клюёт, замирает
		var beat := fposmod(elapsed*0.9+id*0.37,4.0)
		pose = 1+int(elapsed*6.0+id)%2 if beat<1.4 else (3 if beat>3.2 and int(elapsed*6.0)%2==0 else 0)
		if beat<1.4: p.x += (beat-0.7)*7.0*faces
		elif beat>3.2: p.x += (4.0-beat)*6.0*faces
		else: p.x += 4.9*faces*(1.0-(beat-1.4)/1.8)
	elif f<0:
		pose = 0
	else:
		var climb := 34.0*f+92.0*f*f
		p += Vector2(faces*(70.0*f+95.0*f*f)+sin(f*2.0+id)*9.0,-climb+sin(f*5.0+id)*4.0)
		pose = 4+(int(f*26.0+id)%8 if f<1.2 or fposmod(f+id*0.3,1.3)<0.7 else 2)
		if g._in_view(p+Vector2(0,climb),20):
			var w := maxf(6.0,18.0-climb*0.05)
			c.draw_rect(Rect2(((p+Vector2(-w*0.5,climb-2))/1.5).round()*1.5,Vector2(w,3)),Color(0.05,0.02,0.1,maxf(0.0,0.30-climb*0.0016)))
	if b.fly<0 or f<0:
		c.draw_rect(Rect2(p+Vector2(-9,-2),Vector2(18,3)),Color(0.05,0.02,0.1,0.32))
	Pix.spr(c,"pigeon",(p/1.5).round()*1.5,3,(id%3)*12+pose,faces<0)

# что несёт ветер: лепестки весной, пыль летом, листья осенью, снежинки зимой
func drifting(g,c,o: Vector2):
	var s: int = g.lvl.season
	if s in [0,2] and Motes.on() and Opt.v["weather"]:
		Motes.drift(c,o,s,elapsed)
		return
	var n: int = [26,14,30,90][s] if Opt.v["weather"] else [8,5,9,28][s]
	for i in n:
		var fall: float = [27.0,0.0,46.0,58.0+i%5*9][s]
		var blow: float = [30.0,23.0,26.0,16.0][s]+2*(i%9)
		var p := o+Vector2(fposmod(i*193+elapsed*blow+(14*sin(elapsed*1.6+i) if s!=1 else 0.0)-o.x*1.12,1340)-30,fposmod(i*73+elapsed*(31+fall)+22*sin(elapsed+i)-o.y*1.12,800)-40)
		p = (p/1.5).round()*1.5
		match s:
			0:
				var w := 3.0+1.5*(int(elapsed*3+i)%2)
				c.draw_rect(Rect2(p,Vector2(w,3)),Color("f6b9cb") if i%3 else Color("fff2f4"))
				c.draw_rect(Rect2(p+Vector2(1.5,3),Vector2(1.5,1.5)),Color("d07a98"))
			2:
				var dye: Color = [Color("d9862c"),Color("b9502a"),Color("e8b83c")][i%3]
				var flip := int(elapsed*4+i)%2
				c.draw_rect(Rect2(p,Vector2(7.5,3) if flip else Vector2(3,6)),dye)
				c.draw_rect(Rect2(p+(Vector2(6,1.5) if flip else Vector2(1.5,6)),Vector2(1.5,1.5)),dye.darkened(0.4))
			3:
				var q := 1.5*(1+i%3)
				c.draw_rect(Rect2(p,Vector2(q,q)),Color(0.94,0.97,1.0,0.85))
			_:
				c.draw_rect(Rect2(p.round(),Vector2(4+3*(i%3),4)),Color(0.94,0.66,0.26,0.38))

# жара: воздух желтее, над мостовой дрожат светлые струйки
func haze(c,o: Vector2):
	c.draw_rect(Rect2(o-Vector2(32,32),Vector2(1344,784)),Color(1.0,0.72,0.30,0.10*hot))
	if not Opt.v["weather"]: return
	for i in 26:
		var base := Vector2(fposmod(i*211-o.x,1360)-40,fposmod(i*137-o.y,800)-40)
		var life := fposmod(elapsed*0.35+i*0.37,1.0)
		var pts := PackedVector2Array()
		for k in 9:
			pts.append(o+base+Vector2(sin(elapsed*4.0+k*0.9+i)*3.0,-k*7.0-life*34.0))
		c.draw_polyline(pts,Color(1.0,0.93,0.72,0.20*hot*sin(life*PI)),3.0)

# песчаная буря: вокруг вора ещё видно, дальше стена песка; низом летят длинные струи и клубы
func storm(c,o: Vector2):
	var rich: bool = Opt.v["weather"]
	var dye := Color("cf9450")
	c.draw_rect(Rect2(o-Vector2(32,32),Vector2(1344,784)),Color(dye,0.20*sand))
	var mid := o+Vector2(640,350)
	var gust_k := 0.92+0.08*sin(elapsed*1.7)
	var ring := [[190.0,0.0],[260.0,0.10],[340.0,0.30],[430.0,0.54],[540.0,0.74],[680.0,0.85],[960.0,0.90]]
	for r in 6:
		for k in 24:
			var a := Vector2.from_angle(k*TAU/24.0)*Vector2(1.25,0.92)
			var b := Vector2.from_angle((k+1)*TAU/24.0)*Vector2(1.25,0.92)
			var near := Color(dye,ring[r][1]*sand*gust_k)
			var far := Color(dye.darkened(0.10),ring[r+1][1]*sand*gust_k)
			c.draw_polygon(PackedVector2Array([mid+a*ring[r][0],mid+b*ring[r][0],mid+b*ring[r+1][0],mid+a*ring[r+1][0]]),PackedColorArray([near,near,far,far]))
	for k in (260 if rich else 70):
		var rate := 0.75+(k%9)*0.09
		var p := Vector2(k*163,k*307)+Vector2(820,-46+30*sin(elapsed*0.9+k))*rate*elapsed-o*(1.0+0.07*(k%3))
		p = o+Vector2(fposmod(p.x,1420)-70,fposmod(p.y,810)-45)
		var long := 14.0+(k%6)*9.0
		c.draw_line(p.round(),(p+Vector2(long,-long*0.06)).round(),Color(Color("ffe2ac") if k%3 else Color("a8692e"),sand*(0.22+0.08*(k%4))),1.5+1.5*(k%2))
	if rich:
		for i in 12:
			var p := o+Vector2(fposmod(i*331+elapsed*(260+i%4*70)-o.x,1900)-300,fposmod(i*173-o.y*0.9+22*sin(elapsed+i),820)-50)
			c.draw_set_transform(p,-0.05,Vector2(1.0,0.26))
			for j in 5:
				c.draw_circle(Vector2.ZERO,230-j*40,Color(Color("e9b877"),0.045*sand))
			c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func weather_pass(c,o: Vector2,floor_of=null):
	if strength<0.01:
		return
	if hot>0:
		haze(c,o)
		return
	if sand>0:
		storm(c,o)
		return
	var color := Color("57719c") if rain>0 else (Color("abb9cb") if mist>0 else Color("e7a056"))
	c.draw_rect(Rect2(o-Vector2(32,32),Vector2(1344,784)),Color(color,rain*0.14+mist*0.18+sand*0.25))
	if rain>0 and snowy:
		# снегопад вместо ливня
		for k in (190 if Opt.v["weather"] else 60):
			var rate := 0.7+(k%7)*0.09
			var p := Vector2(k*163,k*307)+Vector2(-60+26*sin(elapsed*0.8+k),120)*rate*elapsed-o*(1.0+0.07*(k%3))
			var w := 1.5*(1+k%4)
			c.draw_rect(Rect2(((o+Vector2(fposmod(p.x,1370)-45,fposmod(p.y,810)-45))/1.5).round()*1.5,Vector2(w,w)),Color(0.95,0.98,1,strength*(0.55+0.1*(k%4))))
	elif rain>0:
		if rain>0 and Motes.on() and Opt.v["weather"]: Motes.rain(c,o,elapsed,rain,floor_of)
		var drops := PackedVector2Array()
		var tint := PackedColorArray()
		var dye := Color("b2d8fa") if rain>0 else Color("ffcd82")
		for k in (230 if Opt.v["weather"] else 70):
			var rate := 0.7+(k%7)*0.09
			var flow := Vector2(-210,620) if rain>0 else Vector2(510,-27)
			var p := Vector2(k*163,k*307)+flow*rate*elapsed-o*(1.0+0.07*(k%3))
			p = o+Vector2(fposmod(p.x,1370)-45,fposmod(p.y,810)-45)
			var v := Vector2(-6,18)*rate if rain>0 else Vector2(6+(k%4)*4,-2)
			drops.append(p.round())
			drops.append((p+v).round())
			tint.append(Color(dye,strength*(0.18+0.07*(k%4))))
			if rain>0 and k%9==0 and not Motes.on():
				var u := fposmod(elapsed*2+k*0.127,1)
				var q := o+Vector2(fposmod(k*127-o.x,1280),fposmod(k*221-o.y,720))
				c.draw_arc(q,u*12,0.14,3.0,9,Color(0.78,0.9,1,0.54*rain*(1-u)),2)
		c.draw_multiline_colors(drops,tint,2)      # ливень одним рисунком
	if mist+sand>0 and Opt.v["weather"]:
		for i in 9:
			var p := Vector2(fposmod(i*467+elapsed*(17+i*3)-o.x*0.68,2110)-415,fposmod(i*197-o.y*0.68,960)-120)
			c.draw_set_transform(o+p,0,Vector2(1,0.28))
			for j in 6:
				c.draw_circle(Vector2.ZERO,420-j*54,Color(color,0.024*strength))
			c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
