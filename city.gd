extends RefCounted
# Фасады занимают только непроходимые клетки. Размеры в пикселях исходного арта.
const Pix = preload("res://pix.gd")
const INK = Color("322635")
const BEAM = Color("683835")
const OAK = Color("a15c39")
const TRIM = Color("efbe75")
const IVORY = Color("ffe6ac")
const TILES = [Color("177c80"),Color("24569a"),Color("a33d3a"),Color("176661"),Color("614282")]
const PLASTER = [Color("deaa72"),Color("cc8256"),Color("e2b68a"),Color("c7906a")]
const BAYS = ["market","yard","tea","alley","street","house","guzar","square","entrance","court","garden"]
var fronts: Array[Dictionary] = []

func plan(level):
	fronts.clear()
	for room in level.rooms:
		if room[5] not in BAYS: continue
		var y: int = room[1]
		var x: int = room[0]
		while x+4<=room[0]+room[2]:
			var clear := true
			for col in range(x,x+4):
				for row in range(y-4,y):
					if level.is_floor(col,row): clear = false
			if not clear:
				x += 1
				continue
			var seed_value: int = x*73+y*37+level.route_variant*13
			var style: int = {"registan":1,"palace":4,"shahizinda":0}.get(level.key,(seed_value/3)%4)
			fronts.append({"p":Vector2i(x*16,y*16),"seed":seed_value,"style":style,"high":(x/4+y)%3!=0})
			x += 4

func bake(im: Image):
	for f in fronts:
		var x: int = f.p.x
		var y: int = f.p.y
		var n: int = f.seed
		var tile: Color = TILES[f.style]
		var wall: Color = PLASTER[(n/5)%4]
		var top := y-(51 if f.high else 41)
		var width := 64
		Pix._r(im,x,top,width,y-top,wall)
		Pix._r(im,x+54,top,10,y-top,wall.darkened(0.16))
		for k in 52:
			var u := x+1+(k*29+n)%59
			var v := top+1+((k*17+n)%(y-top-3))
			Pix._r(im,u,v,2+k%3,1,wall.darkened(0.08) if k%3 else wall.lightened(0.12))
		# Парапет со ступенчатыми зубцами и мозаичным поясом.
		for k in 8:
			var u := x+k*8
			Pix._r(im,u,top-4,6,5,wall.darkened(0.13))
			Pix._r(im,u+1,top-5,4,5,wall)
			Pix._r(im,u+1,top-5,4,1,IVORY)
		if n%3==1:
			Pix._r(im,x+10,top-10,7,11,BEAM)
			Pix._r(im,x+10,top-10,5,11,OAK)
			Pix._r(im,x+9,top-11,9,2,TRIM)
		Pix._r(im,x,top,64,8,BEAM)
		Pix._r(im,x,top,64,1,IVORY)
		Pix._r(im,x,top+1,64,5,tile)
		for k in 8:
			var u := x+4+k*8
			for j in range(-2,3):
				Pix._r(im,u-2+absi(j),top+3+j,5-2*absi(j),1,TRIM)
			Pix._r(im,u-1,top+3,3,1,tile)
			Pix._p(im,u,top+2,IVORY)
		for j in 3:
			var u := x+12+j*20
			arch(im,u,top+9,17,tile)
			if (n+j)%3==0:
				for d in [-1,1]:
					Pix._r(im,u+7*d-1,top+15,3,11,BEAM)
					for k in 3: Pix._r(im,u+7*d-1,top+16+k*3,3,1,OAK)
		var deck := top+27
		Pix._r(im,x,deck,64,4,BEAM)
		Pix._r(im,x,deck,64,1,TRIM)
		Pix._r(im,x+3,deck+4,58,y-deck-4,wall.darkened(0.32))
		for k in range(3,63,4):
			Pix._r(im,x+k,deck-5,2,5,BEAM)
			Pix._p(im,x+k,deck-3,TRIM)
		Pix._r(im,x,deck-6,64,2,OAK)
		Pix._r(im,x,deck-6,64,1,TRIM)
		for k in [3,22,41,60]:
			var u: int = x+k
			Pix._r(im,u-2,deck+3,5,y-deck-3,BEAM)
			Pix._r(im,u-1,deck+4,2,y-deck-4,OAK)
			Pix._r(im,u-3,deck+3,7,2,INK)
			Pix._r(im,u-2,deck+5,5,1,TRIM)
			Pix._r(im,u-3,y-3,7,3,BEAM)
		if f.high:
			for k in 3: arch(im,x+12+k*19,deck+4,18,tile.darkened(0.23))
		else:
			for k in 3:
				for j in 4: Pix._r(im,x+7+k*19,deck+4+j*2,12,1,BEAM)
		# Полотнища свисают только с балкона, не закрывая входы на улице.
		if n%3!=2:
			var u := x+5+(n%3)*20
			var silk: Color = TILES[(int(f.style)+2)%5]
			Pix._r(im,u,deck-6,14,15,silk.darkened(0.36))
			Pix._r(im,u+1,deck-5,12,13,silk)
			for j in range(-3,4):
				Pix._r(im,u+3+absi(j),deck+1+j,7-2*absi(j),1,TRIM)
			Pix._r(im,u+5,deck,3,3,silk)
			for j in 7: Pix._r(im,u+j*2,deck+9,1,2,IVORY)
		for k in 3:
			vine(im,x+7+(k*21+n)%50,top+6,6+(n+k*7)%12,n+k)

static func arch(im: Image,x: int,y: int,h: int,tile: Color):
	for j in h:
		var w := mini(6,j+1)
		Pix._r(im,x-w,y+j,w*2+1,1,tile)
		if j<2: continue
		Pix._r(im,x-w+1,y+j,2*w-1,1,TRIM)
		Pix._r(im,x-w+2,y+j,2*w-3,1,INK)
		if j>5:
			for i in range(-4,5):
				if (i+j)%4==0 or (i-j)%4==0: Pix._p(im,x+i,y+j,OAK)
	Pix._r(im,x-7,y+h,15,1,TRIM)

static func vine(im: Image,x: int,y: int,h: int,n: int):
	for j in h:
		var u := x+roundi(sin(n+j*0.46)*2)
		Pix._p(im,u,y+j,Color("544035"))
		if j%2==0:
			var d := 1 if j%4 else -1
			Pix._r(im,u+d*2-2,y+j,4,2,Color("295343"))
			Pix._r(im,u+d*2-1,y+j,3,1,Color("86a949") if j%6 else Color("b4be57"))
			if (n+j)%5==0:
				Pix._r(im,u-1,y+j+2,3,3,Color("663863"))
				Pix._p(im,u,y+j+2,Color("ce80a4"))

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
				if k in [2,5,8]:
					var dye: Color = TILES[(k+n)%5]
					for j in 6:
						var at := p+Vector2(roundi(j*a.wind*0.8)-4,2+4*j)
						c.draw_rect(Rect2(at,Vector2(22,4)),TRIM if j==4 else dye.lightened(0.12))
						c.draw_rect(Rect2(at+Vector2(5,0),Vector2(3,4)),Color(0,0,0,0.2))

# Отражения в арыке прерываются на мостиках. Тонкие полосы дают рябь без второго прохода камеры.
func canal(g,c,a):
	var level = g.lvl
	var data: Dictionary = level.DISTRICTS[level.key]
	for r in data.get("ariks",[]):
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

static func foliage(c,p: Vector2,wind: float,fruit: bool):
	for j in 19:
		var angle := j*2.4
		var v := Vector2(cos(angle)*46,sin(angle)*31)*sqrt((j+1)/20.0)
		var at := (p+Vector2(wind*(j%4),-96)+v).round()
		c.draw_rect(Rect2(at,Vector2(7,4)),Color("5a923b") if j%2 else Color("97b446"))
		if j%5==0:
			c.draw_rect(Rect2(at+Vector2(1,4),Vector2(7,8)),Color("c43d2a") if fruit else Color("67284b"))
			c.draw_rect(Rect2(at+Vector2(2,4),Vector2(3,3)),Color("ffad55") if fruit else Color("d488a0"))

static func rooftop(c,r: Rect2,t: float,day: bool,id: int):
	# Животные остаются на верхней кромке крыши, за пределами зоны люка.
	var walk := t*0.49+id*3.0
	var p := (r.position+Vector2(164+92*sin(walk),17)).round()
	if id%2==0:
		var step := int(t*7)%2 if absf(cos(walk))>0.18 else 0
		Pix.shadow(c,p,15,0.38)
		Pix.spr(c,"a_cat",p,3,step,cos(walk)<0)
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
