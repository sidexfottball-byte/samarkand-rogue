extends RefCounted
# Фасады занимают только непроходимые клетки. Размеры в пикселях исходного арта.
const Pix = preload("res://pix.gd")
const Fine = preload("res://fine.gd")
const Facades = preload("res://facades.gd")      # дома из Blender
const INK = Color("322635")
const BEAM = Color("683835")
const OAK = Color("a15c39")
const TRIM = Color("efbe75")
const IVORY = Color("ffe6ac")
const TILES = [Color("177c80"),Color("24569a"),Color("a33d3a"),Color("176661"),Color("614282")]
const PLASTER = [Color("deaa72"),Color("cc8256"),Color("e2b68a"),Color("c7906a")]
const BAYS = ["road","nook","nook_green","hm_square","hm_yard","cr_street","cr_kilns","rc_street","rc_yard1","rc_yard2","rc_yard3","vl_street","vl_yard1","vl_yard2","sl_lane","sl_yard2","sl_yard4","sl_buyer","cv_court","market","yard","tea","alley","street","house","guzar","square","entrance","court","garden"]
var fronts: Array[Dictionary] = []

func plan(level):
	fronts.clear()
	for room in level.rooms:
		if room[5] not in BAYS: continue
		var y: int = room[1]
		if y < 4: continue      # у городской стены фасаду не хватает высоты
		var x: int = room[0]
		var near: Array = []
		while x+4<=room[0]+room[2]:
			var clear := true
			for col in range(x,x+4):
				for row in range(y-4,y):
					if level.is_floor(col,row): clear = false
			clear = clear and not fronts.any(func(f): return f["p"].y == y*16 and absi(f["p"].x/16-x) < 4)      # комнаты заходят друг на друга: дома не внахлёст
			if not clear:
				x += 1
				continue
			var seed_value: int = x*73+y*37+level.route_variant*13
			var style: int = {"registan":1,"palace":4,"shahizinda":0}.get(level.key,(seed_value/3)%4)
			fronts.append({"p":Vector2i(x*16,y*16),"seed":seed_value,"style":style,"high":(x/4+y)%3!=0})
			if Facades.have():
				near.append(Facades.pick(room[5],seed_value,near))
				fronts.back().merge(near.back(),true)
			x += 4

func bake(im: Image):
	for f in fronts:
		if f.has("pic"): Facades.bake(im,f)
		else: Fine.facade(im,f,TILES,PLASTER)

func lighting(cam: Vector2,sun: float,lights: Array):
	if sun>=0.98: return
	for f in fronts:
		var p := Vector2(f.p)*3+Vector2(96,-56)-cam
		if Rect2(-130,-120,1540,960).has_point(p):
			lights.append(Vector4(p.x,p.y,173,(1-sun)*0.8))

func draw(g,c,a):
	for f in fronts:
		var base := Vector2(f.p)*3
		if not g._in_view(base,230): continue
		if f.has("pic"):
			Facades.draw(c,f,a)
			continue
		var n: int = f.seed
		var top := base.y-(153 if f.high else 123)
		var night: float = 1-a.sun
		if night>0.02:
			for j in 3:
				if (n+j)%3==0: continue
				var p := Vector2(base.x+37+j*60,top+44)
				var shine: float = night*(0.77+0.06*sin(3*a.elapsed+n+j))
				for k in 4:
					var w := 3+k*3
					c.draw_rect(Rect2(p.x-w,p.y-9+k*3,2*w,3),Color(1,0.64,0.22,shine))
				for d in [-1,1]:
					c.draw_rect(Rect2(p.x+2+d*12-(10 if d>0 else 0),p.y+3,10,16),Color(1,0.78,0.32,shine))
				for k in 3: c.draw_circle(p,21+k*10,Color(1,0.47,0.15,shine*0.1))
			var origin := base+Vector2(95,-2)
			c.draw_polygon(PackedVector2Array([origin-Vector2(27,0),origin+Vector2(27,0),origin+Vector2(60,81),origin+Vector2(-40,81)]),PackedColorArray([Color(1,0.62,0.21,0.19*night),Color(1,0.62,0.21,0.19*night),Color.TRANSPARENT,Color.TRANSPARENT]))
		if n%3==1:
			for k in 7:
				var t := fposmod(a.elapsed*0.32+k/7.0,1)
				var p := Vector2(base.x+40+t*(a.wind*21+18)+sin(t*9)*6,top-35-69*t)
				c.draw_rect(Rect2(p.round(),Vector2(10+16*t,8+11*t)),Color(0.95,0.87,0.77,(1-t)*0.26))
		if n%2==0:
			for k in 11:
				var p := Vector2(base.x+17+k*15,top+18+roundi(sin(k*PI/10)*15))
				c.draw_rect(Rect2(p,Vector2(16,2)),Color("593534"))
			for k: int in [2,5,8]:
				var hook := Vector2(base.x+17+k*15,top+20+roundi(sin(k*PI/10)*15))
				g.folk.drape(c,(k+n)%15,hook-Vector2(4,0),a.gust(hook)*4.5,Color.WHITE.lerp(Color(0.92,0.86,0.96),night))

# Отражения в арыке прерываются на мостиках. Тонкие полосы дают рябь без второго прохода камеры.
func canal(g,c,a):
	var level = g.lvl
	var data: Dictionary = level.def
	for r in data.get("ariks",[]):
		if mini(r[2],r[3])>1:
			_river(g,c,a,Rect2(r[0],r[1],r[2],r[3]))
			continue
		for k in maxi(r[2],r[3]):
			var origin := Vector2(r[0]+(k if r[2]>1 else 0),r[1]+(k if r[3]>1 else 0))*48
			if not g._in_view(origin) or not level.in_arik(origin+Vector2(24,24)): continue
			var t: float = a.elapsed*2+k*1.71
			for j in 4:
				var width := 4+roundi(7*(1+cos(t+j*3)))
				var u := fposmod(t*6+13*j,20.0)
				var hue := Color("ffd481") if (k+2)%5==0 and j!=2 else Color("87d4da")
				c.draw_rect(Rect2((origin+Vector2(u+4,8+8*j)).round(),Vector2(width,2)),Color(hue,0.32+0.18*sin(t+j)))
			if a.rain>0.05:
				var phase := fposmod(a.elapsed*1.6+k*0.38,1)
				c.draw_arc(origin+Vector2(23,24),phase*13,0,TAU,10,Color(0.8,0.92,1,(1-phase)*a.rain*0.7),1.5)
			var foot: Vector2 = g.hero.pos
			if Rect2(origin,Vector2(48,48)).has_point(foot) and g.hero.hide==null:
				for j in 6:
					var u := 4+roundi(sin(j+t)*2)
					var ref := foot+Vector2(-u,3+j*3)
					if level.in_arik(ref) and level.in_arik(ref+Vector2(u*2,0)):
						c.draw_rect(Rect2(ref,Vector2(2*u,3)),Color(0.09,0.1,0.23,0.42))

# течение широкой реки: светлые чёрточки плывут по воде, у мостов прячутся
func _river(g,c,a,r: Rect2):
	for y in range(int(r.position.y),int(r.end.y)):
		for x in range(int(r.position.x),int(r.end.x)):
			var o := Vector2(x,y)*48
			if not g._in_view(o,60) or not g.lvl.in_arik(o+Vector2(24,24)): continue
			for j in 2:
				var u := fposmod(a.elapsed*22+x*31+y*57+j*24,48.0)
				var fade := sin(u/48.0*PI)
				c.draw_rect(Rect2((o+Vector2(u,11+j*20+3*sin(a.elapsed+x+j))).round(),Vector2(9+(x*7+y*3+j)%8,3)),Color(Color("a6dfe6") if (x+y+j)%4 else Color("ffd481"),0.34*fade))

static func sheen(c,p: Vector2,wet: float,sun: float,t: float):
	var hue := Color("ffb34c").lerp(Color("b3d9f5"),sun)
	for j in 12:
		var w := 7+int(5*sin(p.x+t*2+j*5)+j*0.55)
		var v := p+Vector2(roundi(sin(t+j*2)*5)-w,7+4*j)
		c.draw_rect(Rect2(v,Vector2(w*2,3)),Color(hue,wet*(1-j/12.0)*(0.45-0.26*sun)))

static func treeshade(c,at: Vector2,d: Vector2,power: float,wind: float):
	var tip := at+d*0.83
	c.draw_line(at,tip,Color(0.10,0.05,0.13,power*0.66),10)
	for i in 32:
		var theta := i*2.4
		var v := Vector2(cos(theta)*50,sin(theta)*29)*sqrt(i/32.0)
		var p := (tip+v+Vector2(wind*(i%4),0)).round()
		c.draw_rect(Rect2(p-Vector2(9,5),Vector2(21,13)),Color(0.06,0.05,0.16,power*0.42))

static func rooftop(c,r: Rect2,t: float,day: bool,id: int):
	# Кошка гуляет между кувшином и цветами: ниже таблички с именем дома и выше люка.
	var walk := t*0.49+id*3.0
	var p := (r.position+Vector2(164+60*sin(walk),50)).round()
	if id%2==0:
		# та же кошка, что ходит за вором (pets_art.gd). У края садится и смотрит на город
		var going := cos(walk)
		var far := 60*sin(walk)*signf(going)
		Pix.shadow(c,p+Vector2(0,-3),14,0.38)
		if absf(going)>0.3:
			Pix.spr(c,"pet:cat:2:walk",p,3,posmod(floori(far/5.0),8),going<0)
		else:
			Pix.spr(c,"pet:cat:2:sit",p,3,int(t*5)%6,sin(walk)<0)
	else:
		for j in 4:
			Pix.spr(c,"plant",r.position+Vector2(47+j*20,17),2)
	for k in 4:
		var x := r.position.x+18+k*88
		for j in 6:
			var q := Vector2(x+sin(t+j*0.52)*3,r.end.y+j*5)
			c.draw_rect(Rect2(q.round(),Vector2(3,6)),Color("414f33"))
			c.draw_rect(Rect2((q+Vector2(7*(j%2)-5,1)).round(),Vector2(7,4)),Color("8faa46") if day else Color("3a6555"))
			if j==4: c.draw_rect(Rect2(q.round(),Vector2(5,7)),Color("982d54"))
