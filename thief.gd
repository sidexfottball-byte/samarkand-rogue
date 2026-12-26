extends RefCounted
# Персонаж 38×56 с полями для оружия. Опора ног и экранный масштаб прежние.
const Rig = preload("res://rig.gd")
const Ink = Color("20192c")
const Silk = Color("36cfc3")
const Jade = Color("138987")
const Deep = Color("115064")
const Gold = Color("f6bc55")
var pants := Color("40435b")   # цвет штанов и сапог берётся из стиля
var boot := Boot
var complexion = Color("e6a16c")
var shade = Color("b76747")
const Sun = Color("ffce91")
const Hair = Color("301f29")
const Lock = Color("563031")
const Glint = Color("884732")
const Boot = Color("693830")
const Edge = Color("af633b")
const Linen = Color("f1d8a4")
var im := Image.create(62,60,false,Image.FORMAT_RGBA8)
var grip := Vector2(31,40)   # где ближняя ладонь: сюда игра вкладывает оружие

const SIDES := [["right",false],["se",false],["down",false],["se",true],["right",true],["ne",true],["up",false],["ne",false]]
static func facing(v: Vector2) -> Array:
	var sector := posmod(roundi(v.angle()*4.0/PI),8)
	return SIDES[sector]

func box(x: int,y: int,w: int,h: int,c: Color):
	var r := Rect2i(x,y,w,h).intersection(Rect2i(0,0,62,60))
	if r.has_area():
		im.fill_rect(r,c)

func oval(x: int,y: int,w: int,h: int,c: Color):
	for j in range(-h,h+1):
		var r := roundi(w*sqrt(maxf(0,1.0-float(j*j)/float(h*h))))
		box(x-r,y+j,r*2+1,1,c)

func stroke(a: Vector2i,b: Vector2i,width: int,c: Color):
	var n := maxi(1,maxi(absi(a.x-b.x),absi(a.y-b.y)))
	for i in n+1:
		var p := Vector2(a).lerp(b,float(i)/n).round()
		box(int(p.x)-width/2,int(p.y)-width/2,width,width,c)

func dot(x: int,y: int,c: Color):
	if x>=0 and y>=0 and x<62 and y<60:
		im.set_pixel(x,y,c)

# Свет слева сверху: тени уходят в лиловый, света в охру.
static func lit(c: Color,k: float) -> Color:
	return c.lerp(Color(0.13,0.07,0.21),minf(1,-k)) if k<0 else c.lerp(Color(1.0,0.94,0.74),minf(1,k))

# Ткани: полосатый бекасам, икат, стёжка, парча, кольчуга, фартук. Возвращает цвет точки одежды.
const CLOTH = {"girl":"ikat","elder":"stripe","merchant":"stripe","citizen":"stripe","trader_w":"ikat","citizen_w":"ikat","changer":"brocade","emir":"brocade","hero_chapan":"quilt","hero_chapan_doppi":"quilt","guard":"mail","captain":"mail","shield":"mail","watch":"mail","cook":"apron","smith":"apron","archer":"leather","bandit":"leather"}
const LONG = {"boy":14,"girl":20,"elder":27,"trader_w":28,"citizen_w":28,"emir":28,"changer":27,"merchant":24,"watch":24,"captain":23,"guard":21,"shield":21,"citizen":23,"cook":22,"hero_chapan":24,"hero_chapan_doppi":24}
const STOUT = {"boy":-2,"girl":-2,"cook":2,"changer":2,"smith":1,"captain":1,"elder":-1,"citizen_w":-1,"trader_w":0,"archer":-1}

func cloth(kind: String,st: Dictionary,robe: Color,i: int,j: int,deep: int) -> Color:
	var trim: Color = st.trim
	match kind:
		"stripe":
			var m := posmod(i+40,6)
			return robe if m<3 else (lit(robe,-0.24) if m==3 else (lit(trim,-0.12) if m==4 else lit(robe,0.14)))
		"ikat":
			# «облачный» узор абр: ромбы с размытыми краями
			var u := absi(posmod(i+44,8)-4)
			var v := absi(posmod(j+(i&1),10)-5)
			var m := u+v
			if m<2: return Color("fff0c4")
			if m<4: return trim
			if m==4: return lit(robe,-0.35)
			if m>7: return st.sash if posmod(i+j,2)==0 else robe
			return robe
		"brocade":
			if posmod(i+42,6)==0 and posmod(j,6)==0: return trim
			if absi(posmod(i+42,6)-3)+absi(posmod(j,6)-3)<2: return lit(trim,-0.10)
			return robe
		"quilt":
			if posmod(i+j+60,6)==0 or posmod(i-j+60,6)==0: return lit(robe,-0.24)
			return robe
		"mail":
			if deep<9 and absi(i)<6:
				return Color("a9b8c0") if (i+j*2)&3 else Color("57606f")
			return robe
		"apron":
			if absi(i)<6 and deep>2:
				return lit(Linen if st.robe.v>0.7 else Color("8a5236"),-0.05)
			return robe
		"leather":
			return lit(robe,-0.2) if posmod(i-j+60,7)==0 else robe
	return robe

func eye(x: int,y: int,blink: bool,glance: int,side: bool,iris: Color,brow: Color,mood: int,lash: bool):
	# бровь: 0 спокойная, 1 суровая, 2 густая и опущенная
	var inner := -1 if x>31 else 1
	box(x-2,y,5,1,brow)
	if mood==1: dot(x+2*inner,y+1,brow)
	if mood==2:
		box(x-3,y,6,2,brow)
	if blink:
		box(x-1,y+4,3,1,Ink)
		return
	box(x-1,y+3,3,3,Ink)
	dot(x-1 if side else x-2*inner-(0 if inner<0 else 0),y+4,Color("f3e6d2"))
	box(x,y+4,2 if not side else 1,2,iris)
	dot(x+glance,y+3,Color("fff6d8"))
	dot(x-1,y+6,lit(shade,0.05))
	if lash:
		dot(x-2,y+2,Ink)
		dot(x+2,y+2,Ink)

func head(st: Dictionary,style: String,x: int,y: int,dir: String,blink: bool,glance: int,sway: float):
	var side := dir=="right"
	var back := dir in ["ne","up"]
	var hero := style.begins_with("hero")
	var woman: bool = st.hat=="hood" and style!="archer"
	var dx := 5 if side else (3 if dir in ["se","ne"] else 0)
	var hair: Color = Hair if hero else st.hair
	var lock: Color = Lock if hero else st.hair2
	var gloss: Color = Glint if hero else lit(st.hair2,0.18)
	var jaw := 1 if style in ["smith","captain","shield","cook","changer"] else 0
	oval(x,y,10,11,hair)
	oval(x-2,y-3,7,7,lock)
	for i in 7:
		stroke(Vector2i(x-9+i*3,y-7+i%3),Vector2i(x-10+i*3,y-2+i%2),1,gloss if i<3 else lock)
	if dir!="up":
		# шея, щека, свет на скуле
		box(x+dx-3,y+9,7,3,lit(shade,-0.2))
		oval(x+dx,y+2,(7 if side else 9)+jaw,9,lit(shade,-0.08))
		oval(x+dx-1,y+1,(6 if side else 8)+jaw,8,complexion)
		oval(x+dx-2,y,(4 if side else 5),5,lit(complexion,0.12))
		if back:
			oval(x-2,y,10,10,hair)
			oval(x-4,y-2,7,7,lock)
			for i in 5: stroke(Vector2i(x-8+i*3,y-4),Vector2i(x-9+i*3,y+4),1,gloss if i<2 else hair)
		else:
			var iris: Color = Color("3f8f7c") if hero else {"trader_w":Color("5a7a3a"),"citizen_w":Color("4a6fa0"),"watch":Color("4a6a7a"),"emir":Color("8a5a1e")}.get(style,Color("6a4326"))
			var mood: int = {"guard":1,"captain":2,"shield":2,"emir":1,"smith":2,"archer":1,"bandit":2}.get(style,0)
			var eyes := [x+8] if side else [x+dx-4,x+dx+4]
			for e in eyes:
				eye(e,y,blink,glance,side,iris,hair if st.hair.v<0.6 else st.hair2,mood,woman)
			var nose := x+12 if side else x+dx
			box(nose,y+4,2,2,lit(complexion,0.28))
			box(nose+(0 if side else -1),y+6,3 if not side else 2,1,shade)
			# румянец, морщины, шрам
			for e in eyes: box(e-2,y+7,3,1,complexion.lerp(Color("d9674f"),0.42 if woman else 0.24))
			if style in ["elder","watch"]:
				for e in eyes: dot(e+(2 if e>x+dx else -2),y+6,lit(shade,-0.15))
				box(x+dx-3,y-3,6,1,shade)
			if style=="captain": stroke(Vector2i(x+dx+5,y-2),Vector2i(x+dx+3,y+7),1,Color("e0a48c"))
			mouth(st,style,x,y,dx,side,woman,hero)
		# ухо с серьгой
		if not side or back:
			oval(x+dx-8-jaw,y+4,2,3,shade)
			box(x+dx-9-jaw,y+2,2,3,complexion)
			if woman or style in ["archer","changer"]:
				box(x+dx-9-jaw,y+7,2,2,Gold)
		else:
			oval(x-1,y+3,2,3,shade)
			box(x-2,y+2,2,3,complexion)
			if woman: box(x-1,y+6,1,2,Gold)
	if hero or st.hat=="hair":
		shag(x,y,dir,hair,lock,gloss,sway)

func mouth(st: Dictionary,style: String,x: int,y: int,dx: int,side: bool,woman: bool,hero: bool):
	var nose := x+12 if side else x+dx
	var lip := x+7 if side else nose-2
	if woman:
		box(lip,y+8,3 if side else 4,1,Color("b0383f"))
		box(lip+1,y+9,2,1,Color("d8655c"))
		return
	if not st.mustache:
		box(lip+1,y+8,3 if not hero else 2,1,lit(shade,-0.25))
		if hero: dot(lip+3,y+7,lit(shade,-0.25))
		return
	var must: Color = st.must
	var hi := lit(must,0.22)
	if style in ["elder","merchant","emir","smith","changer"]:
		# борода клином: у аксакала до груди
		var n: int = {"elder":12,"merchant":7,"emir":9,"smith":8,"changer":6}[style]
		for j in n:
			var r := roundi((5.0 if side else 7.0)*sqrt(maxf(0,1.0-pow(float(j)/n,1.6))))
			if r<=0: continue
			var x0 := (x+12-2*r if side else nose-r)
			box(x0,y+7+j,2*r+1,1,must)
			for q in r:
				if (q*3+j)%4==0: dot(x0+q*2,y+7+j,hi if q<r*0.6 else lit(must,-0.25))
		box(lip,y+9,3,1,Color("8d3b36"))
	else:
		box(lip+1,y+9,3,1,Color("9a463c"))
	var wide := 4 if style in ["captain","shield","guard"] else 3
	if side:
		box(lip,y+7,6,2,must)
		dot(lip-1,y+8,must)
		dot(lip+1,y+7,hi)
	else:
		for d in [-1,1]:
			box(nose+(0 if d>0 else -wide),y+7,wide+1,2,must)
			dot(nose+d*(wide+1),y+8 if style!="captain" else y+6,must)
			dot(nose+d*(wide),y+9,must)
		dot(nose-2,y+7,hi)

# вихры: пряди лежат вразнобой и чуть отстают от шага
func shag(x: int,y: int,dir: String,hair: Color,lock: Color,gloss: Color,sway: float):
	var s := roundi(sway)
	oval(x-1,y-6,10,5,hair)
	for i in 7:
		var u := x-10+i*3
		var v := y-8+(i*7)%4
		stroke(Vector2i(u,v),Vector2i(u+2-s,v+5),3,hair)
		stroke(Vector2i(u,v),Vector2i(u+1-s,v+3),1,lock)
		if i%2==0: dot(u+1,v,gloss)
	for i in 4:
		stroke(Vector2i(x-5+i*3,y-10),Vector2i(x-6+i*4-s,y-13+i%2),2,hair)
		dot(x-6+i*3-s,y-12+i%2,gloss)
	if not dir in ["up","ne"]:
		stroke(Vector2i(x-1,y-6),Vector2i(x-5,y-1),3,hair)
		stroke(Vector2i(x-2,y-6),Vector2i(x-5,y-2),1,gloss)
		stroke(Vector2i(x+5,y-6),Vector2i(x+7,y-2),2,hair)

func headdress(st: Dictionary,style: String,x: int,y: int,dir: String,sway: float):
	var side := dir=="right"
	var back := dir in ["up","ne"]
	var dx := 5 if side else (3 if dir=="se" else 0)
	var s := roundi(sway*1.6)
	var cap: Color = st.get("hatc",Deep)
	var low: Color = st.get("hatc2",Color("123646"))
	var trim: Color = st.trim
	match st.hat:
		"turban":
			var big := 1 if style in ["changer","emir","elder"] else 0
			# купол и витки ткани крест-накрест
			oval(x,y-10-big,6,4,st.get("gem",trim) if style!="shield" else Color("8f9aa8"))
			dot(x-2,y-13-big,Color("fff0c8"))
			for j in range(-13-big,-1):
				var t := (j+13.0+big)/(12.0+big)
				var half := roundi((8.0+(3+big)*sin(minf(1,t*1.15)*PI*0.62)) if j>-11 else 5.0)
				for i in range(-half,half+1):
					if j<-9 and absi(i)<5-(j+12): continue
					var u := float(i)/half
					var wrap := posmod(i+j*2+80,9)
					var k := 0.24-absf(u+0.34)*0.42-t*0.16
					if wrap==0: k -= 0.26
					elif wrap==1: k += 0.12
					dot(x+i,y+j,lit(cap,k))
			box(x-10-big,y-2,21+2*big,1,lit(low,-0.18))
			# хвост чалмы за плечом качается
			if back or style in ["elder","watch","captain","emir"]:
				var tx := x-9 if not back else x+3
				for j in 14:
					var u := tx+roundi(s*j/9.0)
					box(u-1,y-1+j,4,1,lit(cap,-0.12))
					dot(u-1,y-1+j,lit(cap,0.14))
					dot(u+2,y-1+j,lit(cap,-0.34))
				box(tx-1+s,y+12,4,1,trim)
			if not back:
				oval(x+dx,y-6,2,3,trim)
				box(x+dx-1,y-7,3,3,st.get("gem",st.robe))
				dot(x+dx-1,y-7,Color("fffbe8"))
				if style in ["captain","emir","shield"]:
					# перо и подвеска
					stroke(Vector2i(x+dx,y-9),Vector2i(x+dx-2-s,y-17),1,lit(trim,0.1))
					stroke(Vector2i(x+dx-1,y-12),Vector2i(x+dx-3-s,y-17),2,Color("f4efe2") if style!="shield" else Color("c0392b"))
		"hood":
			var veil := style!="archer"
			oval(x,y-6,11,6,lit(cap,-0.04))
			oval(x-2,y-8,8,4,lit(cap,0.18))
			var n := 19 if veil else 13
			for d in [-1,1]:
				if side and d==1: continue
				for i in n:
					var u: int = x+d*(8+i/6)+roundi(s*i/12.0)
					box(u-2,y-6+i,5,1,lit(cap,-0.02*d-0.10))
					dot(u-2,y-6+i,lit(cap,0.16) if d<0 else lit(cap,-0.12))
					dot(u+2,y-6+i,lit(cap,-0.34))
					if i%5==2: dot(u,y-6+i,trim)
				box(x+d*(8+n/6)-2+s,y-6+n,5,1,trim)
			if back:
				oval(x-1,y,10,11,cap)
				for i in 5: stroke(Vector2i(x-7+i*3,y-4),Vector2i(x-8+i*3+s,y+9),1,lit(cap,-0.2) if i%2 else lit(cap,0.14))
				box(x-9+s,y+11,17,1,trim)
			else:
				# налобная тесьма с подвесками
				box(x+dx-7,y-5,14,2,lit(cap,-0.2))
				if veil:
					for i in 5:
						dot(x+dx-6+i*3,y-3,Gold)
						dot(x+dx-6+i*3,y-4,trim)
					dot(x+dx,y-2,Color("e04a5a"))
		"doppi":
			doppi(st,style,x,y,cap,low,trim)
		"kulah":
			for j in range(-20,-3):
				var half := 9-roundi((-3-j)*0.32)
				for i in range(-half,half+1): dot(x+i,y+j,lit(cap,0.16-absf(float(i)/half+0.3)*0.34))
			box(x-10,y-4,21,2,low)
		"hair":
			if style=="citizen2":
				box(x-9,y-5,20,2,st.sash)
				box(x-9,y-5,20,1,lit(st.sash,0.25))
				if dir!="right": stroke(Vector2i(x-10,y-4),Vector2i(x-13+s,y+4),3,st.sash2)

# тюбетейка: четыре грани, белый «калампир», у вора бирюзовая с золотом
func doppi(st: Dictionary,style: String,x: int,y: int,cap: Color,low: Color,trim: Color):
	var hero := style.begins_with("hero")
	if hero:
		cap = Deep
		low = Color("0c3542")
		trim = Gold
	for j in range(-12,-2):
		var half := 10 if j>-7 else 10-(-6-j)
		if j<-10: half = 5-(-10-j)
		for i in range(-half,half+1):
			var k := 0.16-absf(float(i)/half+0.3)*0.34+(0.12 if j<-8 else 0.0)
			dot(x+i,y+j,lit(cap if j<-3 else low,k))
	stroke(Vector2i(x-1,y-12),Vector2i(x,y-7),1,lit(cap,0.32))
	for i in 5:
		var u := x-9+i*4
		var c: Color = Silk if hero else Color("f6f0e2")
		dot(u,y-7,c)
		box(u,y-6,2,1,c)
		dot(u+2,y-5,c)
		dot(u+1,y-5,c)
	box(x-10,y-3,21,1,trim if hero or style in ["merchant","cook"] else Color("f6f0e2"))
	for i in 10: dot(x-10+i*2,y-3,low)

func paint(style: String,dir: String,anim: String,frame: int) -> Image:
	# Одежда и ноги кэшируются раздельно, без произведения всех фаз шага и удара.
	var upper := anim.begins_with("upper_")
	var feet := anim.begins_with("feet_")
	var hug := anim.begins_with("arms_")      # одни руки: лягут поверх того, кого держит (hush.gd)
	anim = anim.trim_prefix("upper_").trim_prefix("feet_").trim_prefix("arms_")
	var blend := 0.0
	if anim.begins_with("smooth_"):
		anim = anim.trim_prefix("smooth_")
		var phase := clampf(frame/8.0,0,3)
		frame = int(phase)
		blend = smoothstep(0.0,1.0,phase-frame)
	var leg_action := anim
	if anim=="pivot": anim = "slash"
	if anim=="brace": anim = "return_cut"
	var plates := style.ends_with("_lamellar")
	var hide := style.ends_with("_leather")
	style = load("res://dress.gd").plain(style).trim_suffix("_lamellar").trim_suffix("_leather")
	var st: Dictionary = Rig.STYLES[style]
	var hero := style.begins_with("hero")
	if not hero:
		complexion = st.skin
		shade = st.skin2
	pants = Color("40435b") if hero else lit(st.pants,0.10)
	boot = Boot if hero else lit(st.boots,0.14)
	var coat: bool = st.skirt
	var side := dir=="right"
	var diag := dir in ["se","ne"]
	var back := dir in ["ne","up"]
	var running := anim in ["run","dash"]
	var walking := running or anim in ["walk","stride","sneak"]
	var loop := anim in ["stride","dash","prowl"]
	walking = walking or anim=="prowl"
	var k := frame%12 if loop else (frame%4)*3
	var t := TAU*k/12.0
	var idle := anim=="breathe"
	var pose := Rig._pose("sneak" if anim=="prowl" else ("idle" if idle else anim),k/3 if loop else frame)
	if blend>0:
		var upcoming := Rig._pose(anim,frame+1)
		for prop in ["lean","by","hd","crouch"]:
			pose[prop] = roundi(lerpf(pose[prop],upcoming[prop],blend))
		if pose.arm!=null and upcoming.arm!=null:
			for limb in ["near","far"]:
				for axis in 3:
					pose.arm[limb][axis] = lerpf(pose.arm[limb][axis],upcoming.arm[limb][axis],blend)
	var wave := sin(t) if walking else 0.0
	# ткань отстаёт от тела на четверть шага, стоя чуть дышит
	var drift := -cos(t)*(1.6 if running else 1.0) if walking else (sin(frame*TAU/16)*0.5 if idle else 0.0)
	var crouch := int(pose.crouch)*2
	var bob := -roundi(absf(wave)*(3 if running else 2)) if walking else int(pose.by)*2
	if idle:
		bob = -1 if frame in [2,3,4,5,10,11,12,13] else 0
	var lean := int(pose.lean)*2 if side or diag else 0
	var x := 31+lean
	var y := 27+bob+crouch+(8 if st.get("kid",false) else 0)
	var robe := Color("206474") if coat else Color("384478")
	var dark := Color("133548") if coat else Color("202442")
	var sleeve := robe if coat else Linen
	if not hero:
		robe = st.robe
		dark = st.robe2
		sleeve = lit(robe,0.06) if not st.get("vest",false) else st.get("sleeve",robe)
	if not upper:
		_legs(dir,leg_action,frame,blend,y,t,walking,running)
	if feet:
		return _finish(false)
	var fw := 1 if diag else 0
	var stout: int = STOUT.get(style,0)
	var w := (6 if side else (7 if diag else 8))+stout
	var kind: String = CLOTH.get(style,"plain")
	var hem := mini(56,y+int(LONG.get(style,19 if coat else 15)))
	# корпус: покатые плечи, талия под поясом, ниже полы расходятся и качаются
	for j in range(y,hem):
		var deep := j-y
		var mid := roundi(lerpf(x,31.0,clampf(float(deep)/16.0,0,1)))
		var half := w-2 if deep==0 else (w-1 if deep==1 else w)
		if deep>8 and deep<14: half = w-(1 if stout<1 else 0)
		if deep>13:
			half = w+int((deep-12)*(0.20 if coat else 0.0))
			mid += roundi(drift*(deep-13)/9.0)
		for i in range(-half,half+1):
			var u := float(i)/half
			var c := cloth(kind,st,robe,i,j-y,deep) if not back or not kind in ["mail","apron"] else robe
			var s := 0.17-absf(u+0.38)*0.40
			if deep<3: s += 0.08
			if deep>13:
				# складки подола
				var fold := sin(i*1.25+drift*0.8)
				s += 0.13*fold
				if absi(i)<1 and not back and not side: s -= 0.34
			elif deep==13: s -= 0.18
			if absi(i)==half: s -= 0.20
			dot(mid+i,j,lit(c,s))
		if coat and deep>13 and not back and not side:
			dot(mid-1,j,st.trim if not hero else Gold)
			dot(mid+1,j,lit(st.trim if not hero else Gold,-0.25))
	var hem_mid := 31+roundi(drift*(hem-y-13)/9.0) if hem-y>13 else 31
	var hem_w := w+int((hem-1-y-12)*(0.20 if coat else 0.0)) if hem-y>13 else w
	box(hem_mid-hem_w,hem-1,2*hem_w+1,1,lit(st.trim,-0.12))
	for j in range(hem_mid-hem_w+1,hem_mid+hem_w,3):
		dot(j,hem-2,st.trim)
	front(st,style,x,y,w,fw,side,back,hero,dark)
	# пояс-платок с узлом, конец качается
	var sash: Color = Color("b8323c") if hero else st.sash
	box(31-w,y+10,w*2+1,3,lit(sash,-0.14))
	box(31-w,y+10,w*2+1,1,lit(sash,0.22))
	for j in range(31-w,31+w,3): dot(j,y+12,lit(sash,-0.4))
	if not back:
		box(30+fw*3,y+10,4,3,Gold if hero else st.get("buckle",Gold))
		box(30+fw*3,y+12,4,1,lit(Gold,-0.35))
		if kind in ["stripe","ikat","quilt"] or hero:
			for j in 7: box(33+fw*3+roundi(drift*j/5.0),y+13+j,2,1,lit(sash,0.05 if j<5 else -0.3))
	if hero:
		var drop := y+10+roundi(wave)
		box(22,drop,8,7,Ink)
		box(23,drop,6,6,Boot)
		box(23,drop,6,2,Edge)
		box(23,drop+3,6,1,lit(Boot,-0.3))
		box(25,drop+2,2,2,Gold)
		if back:
			stroke(Vector2i(x+4,y+9),Vector2i(x+9,y+17),3,Boot)
			box(x+2,y+8,6,2,Gold)
	elif style=="merchant":
		oval(26,y+15,3,4,Edge)
		box(24,y+12,5,1,Gold)
	elif style=="captain":
		for i in 4: dot(24+i%2*2,y+13+i,Color("e8d27a"))
	if plates or hide:
		var cycle := wave if walking else (sin(PI*(frame+blend)/3) if not idle else sin(frame*TAU/16))
		var shift := roundi(cycle*2)
		for j in 4:
			var row := y+2+3*j
			var center := roundi(lerpf(x,31,j*0.25))
			var left := center-w
			box(left,row,w*2,3,Ink)
			if plates:
				for tile in range(0,w*2-2,3):
					var shine := absi(tile-w-shift*2)<3
					box(left+tile+1,row,2,2,Color("d4e4dc") if shine else Color("7795a7"))
					dot(left+tile+1,row+1,Color("be8d49"))
			else:
				box(left+1,row,w*2-2,2,Color("995432") if j%2==0 else Color("743622"))
				box(left+2+j*2,row,2,3,Gold)
		for signum in [-1,1]:
			var px: int = 31+signum*(w-3)+shift
			var py: int = y+14+signum*shift
			box(px-2,py,5,5,Ink)
			box(px-1,py,3,4,Color("7591a1") if plates else Color("b46035"))
			box(px-1,py+3,3,1,Gold)
		if hide:
			var tip := Vector2i(23+shift*2,y+21-abs(shift))
			stroke(Vector2i(28,y+12),tip,3,Color("713a2a"))
			box(tip.x-1,tip.y,3,2,Gold)
		sleeve=Color("657e93") if plates else Color("bb7345")
	if hug: im.fill(Color(0,0,0,0))
	arms(st,style,dir,anim,pose,x,y,w,t,wave,walking,side,diag,hero,dark,sleeve,robe,kind)
	if hug: return _finish(false)
	var hy := y-12+(0 if idle or walking else int(pose.hd))
	var gape: bool = anim=="yawn" and frame%8 in [2,3,4,5]
	head(st,style,x,hy,dir,(idle and frame==7) or gape or anim in ["doze","hush_limp"] or pose.has("lie"),-1 if idle and frame in [11,12,13] else 0,drift)
	if gape and not back:
		oval(x+(9 if side else (3 if dir=="se" else 0)),hy+9,1,2,Color("4a1a1c"))
	if anim=="sip" and not back:
		tool("piala",anim,Vector2i(grip))
	if style=="girl":
		# две косы с лентами качаются на бегу
		for d in ([-1,1] if not side else [-1]):
			for j in 11:
				var u: int = x+d*(9 if not side else 7)+roundi(drift*j/4.0)
				box(u-1,hy+3+j,3,1,lit(st.hair,0.18 if j%3==0 else 0.0))
			box(x+d*(9 if not side else 7)-1+roundi(drift*2.5),hy+13,3,2,st.trim)
	if not hero:
		headdress(st,style,x,hy,dir,drift)
	else:
		if "doppi" in style:
			doppi(st,style,x,hy,Deep,Deep,Gold)
		scarf(x,y+1,frame,walking)
	return _finish(pose.has("lie"))

# шарф вора: два конца бегут волной
func scarf(x: int,y: int,frame: int,walking: bool):
	for tail in 2:
		for j in (15 if tail==0 else 11):
			var flap := roundi(sin(j*0.44+frame*(TAU/12)+tail*1.1)*j/9.0)
			var sy := y+flap+(j/4 if walking else j/2)+tail*3
			box(x-6-j,sy,1,4 if j<11 else 3,Deep)
			box(x-6-j,sy,1,2,Silk if j%6==0 else (lit(Jade,0.18) if j%6<3 else Jade))
			if j==(14 if tail==0 else 10): box(x-7-j,sy,1,3,Gold)
	oval(x,y,9,3,Deep)
	box(x-8,y-2,17,3,Jade)
	box(x-6,y-2,12,1,Silk)
	for j in 4: stroke(Vector2i(x-6+j*4,y-1),Vector2i(x-4+j*4,y+1),1,lit(Jade,-0.3))
	box(x-2,y,7,1,Silk)
	box(x-7,y+1,2,3,Gold)

# застёжки, вышивка, доспех спереди
func front(st: Dictionary,style: String,x: int,y: int,w: int,fw: int,side: bool,back: bool,hero: bool,dark: Color):
	var c := x+fw*2+(2 if side else 0)
	if hero:
		if not back:
			# рубаха в вырезе жилета и золотая тесьма
			for j in 7: box(c-2+j/3,y+1+j,maxi(1,5-j*2/3),1,lit(Linen,0.0 if j<4 else -0.2))
			for d in [-1,1]:
				for j in 9:
					dot(c+d*(4-j/3),y+1+j,Gold)
					if j%3==1: dot(c+d*(5-j/3),y+1+j,lit(Gold,0.2))
		for j in 11:
			var u := x+(3 if side else 6)-j
			box(u,y+j,3,1,Boot)
			dot(u,y+j,Edge)
		box(x,y+5,4,3,Gold)
		box(x+1,y+6,2,1,Boot)
		return
	if style in ["guard","captain","shield","watch"]:
		for d in [-1,1]:
			if side and d<0: continue
			# наплечник с заклёпками
			var u: int = x+d*(w-2)
			oval(u,y+2,3,3,lit(st.trim,-0.1))
			box(u-2,y,4,1,lit(st.trim,0.35))
			dot(u,y+2,st.robe2)
		if not back:
			box(c-5,y+9,11,1,st.trim)
			oval(c,y+4,2,2,st.trim)
			dot(c-1,y+3,Color("fff6d8"))
			dot(c,y+4,st.robe2)
		return
	if back: return
	if style in ["trader_w","citizen_w","emir","changer"]:
		# монисто и вышитый ворот
		for i in 7:
			var u := i-3
			box(c+u*2,y+4-absi(u)/2+1,1,2,st.trim)
			dot(c+u*2,y+3-absi(u)/2+2,lit(st.trim,0.4))
		oval(c,y+7,2,2,st.trim)
		dot(c,y+7,Color("3bd0b4") if style!="emir" else Color("c0304a"))
	elif style in ["elder","merchant","citizen"]:
		for j in 8:
			box(c-1-(1 if j<4 else 0),y+1+j,3+(2 if j<4 else 0)-(1 if j>5 else 0),1,lit(Linen,-0.06))
		for d in [-1,1]:
			for j in 9: dot(c+d*(3-j/4),y+1+j,st.trim)
	elif style=="cook":
		for j in 3: box(c-4+j,y+13+j*2,2,2,Color("e6b04a"))   # пятна от плова
	elif style=="smith":
		box(c-3,y+13,7,3,lit(Color("8a5236"),-0.35))
		box(c-2,y+12,1,4,Color("b9c4cc"))

func arms(st: Dictionary,style: String,dir: String,anim: String,pose: Dictionary,x: int,y: int,w: int,t: float,wave: float,walking: bool,side: bool,diag: bool,hero: bool,dark: Color,sleeve: Color,robe: Color,kind: String):
	for signum in [-1,1]:
		if side and signum<0:
			continue
		var sh := Vector2i(x+(0 if side else signum*w),y+3)
		var hand := sh+Vector2i(signum,10)
		if walking:
			hand.x -= roundi(wave*signum*(7 if side or diag else 2))
			hand.y -= roundi(signum*cos(t)*2)
		if pose.arm!=null:
			var arm: Array = pose.arm.near if signum==1 else pose.arm.far
			hand = sh+Vector2i(roundi(arm[0]*2 if side or diag else signum*arm[2]),roundi(arm[1]*2))
		if signum==1: grip = Vector2(hand)
		var elbow := Vector2i((Vector2(sh)+Vector2(hand))*0.5)+Vector2i(signum if not side else -1,1)
		var tint := lit(sleeve,0.06 if signum<0 else -0.12)
		stroke(sh,elbow,6,lit(tint,-0.42))
		stroke(elbow,hand,6,lit(tint,-0.42))
		stroke(sh,elbow,4,tint)
		stroke(elbow,hand,4,tint)
		stroke(sh+Vector2i(-1,-1),elbow+Vector2i(-1,0),1,lit(tint,0.24))
		stroke(elbow+Vector2i(-1,0),hand+Vector2i(-1,-2),1,lit(tint,0.16))
		dot(elbow.x+1,elbow.y,lit(tint,-0.3))
		if kind in ["stripe","ikat"]:
			for q in 3:
				var p := Vector2(sh).lerp(hand,0.2+q*0.22).round()
				box(int(p.x)-1,int(p.y),3,1,lit(st.trim,-0.1))
		var cuff := Vector2(hand).lerp(sh,0.24).round()
		var band: Color = Edge if hero else st.trim
		box(int(cuff.x)-3,int(cuff.y),6,2,band)
		box(int(cuff.x)-3,int(cuff.y),6,1,lit(band,0.3))
		# ладонь: свет сверху, пальцы разделены
		box(hand.x-2,hand.y,5,3,complexion)
		box(hand.x-2,hand.y,4,1,lit(complexion,0.22))
		box(hand.x-1,hand.y+3,4,1,shade)
		dot(hand.x,hand.y+2,shade)
		dot(hand.x+2,hand.y+2,shade)
		if signum==1 and pose.arm!=null:
			tool(pose.arm.get("item",""),anim,hand)

func tool(item: String,anim: String,hand: Vector2i):
	# в ударе клинок рисует сама игра, иначе их в руке было бы два
	if item in ["dagger","sabre","pick"] and not anim in ["stab","slash"]:
		var end := hand+Vector2i(11 if item=="sabre" else 7,-8 if item!="pick" else -2)
		stroke(hand,end,2,Color("9fb6c8"))
		stroke(hand+Vector2i(0,-1),end+Vector2i(0,-1),1,Color("f4fbff"))
		box(hand.x+1,hand.y-3,2,5,Gold)
	elif item=="spoon":
		oval(hand.x+4,hand.y-9,3,3,Edge)
		stroke(hand,hand+Vector2i(4,-9),2,Boot)
	elif item=="piala":
		oval(hand.x,hand.y-2,3,2,Color("e9eef0"))
		box(hand.x-3,hand.y-4,7,1,Color("fdfdfa"))
		box(hand.x-2,hand.y-2,5,1,Color("2f6fb4"))
	elif item=="dutar":
		# дутар: корпус-груша, длинный гриф, две струны
		oval(hand.x-3,hand.y+1,6,6,Color("6d3a28"))
		oval(hand.x-4,hand.y,5,5,Color("c27a42"))
		oval(hand.x-5,hand.y-1,3,2,Color("e0a566"))
		stroke(hand,hand+Vector2i(13,-16),3,Boot)
		stroke(hand,hand+Vector2i(13,-16),1,Color("f2dca4"))
		box(hand.x+12,hand.y-18,3,3,Gold)
		oval(hand.x-4,hand.y,1,1,Ink)
	elif item=="sling":
		stroke(hand,hand+Vector2i(6,-8),1,Boot)
		oval(hand.x+6,hand.y-8,2,2,Edge)
	elif item in ["purse","non"]:
		oval(hand.x+3,hand.y+3,3,3,lit(Gold,-0.2))
		oval(hand.x+2,hand.y+2,2,2,Gold)


# Контур своим тёмным оттенком: мягче чёрного, а силуэт остаётся ясным.
func _finish(lying: bool) -> Image:
	var art := im.duplicate() as Image
	var box_used := im.get_used_rect().grow(1).intersection(Rect2i(0,0,62,60))
	for iy in range(box_used.position.y,box_used.end.y):
		for ix in range(box_used.position.x,box_used.end.x):
			if im.get_pixel(ix,iy).a>0: continue
			var near := Color(0,0,0,0)
			if iy<59 and im.get_pixel(ix,iy+1).a>0: near = im.get_pixel(ix,iy+1)
			elif iy>0 and im.get_pixel(ix,iy-1).a>0: near = im.get_pixel(ix,iy-1)
			elif ix<61 and im.get_pixel(ix+1,iy).a>0: near = im.get_pixel(ix+1,iy)
			elif ix>0 and im.get_pixel(ix-1,iy).a>0: near = im.get_pixel(ix-1,iy)
			if near.a>0: art.set_pixel(ix,iy,lit(near,-0.74))
	if lying:
		art.rotate_90(COUNTERCLOCKWISE)
		var r := art.get_used_rect()
		var result := Image.create(62,60,false,Image.FORMAT_RGBA8)
		result.blit_rect(art,r,Vector2i((62-r.size.x)/2,59-r.size.y))
		art = result
	return art


# Координаты в пикселях спрайта. Носок опорной ноги остаётся на земле.
func _legs(dir: String,anim: String,frame: int,blend: float,y: int,t: float,walking: bool,running: bool):
	var side := dir=="right"
	var forward := 1.0 if side else (0.65 if dir in ["ne","se"] else 0.0)
	var depth := (1.0-forward)*(-1 if dir in ["ne","up"] else 1)
	var low := anim in ["prowl","sneak","crouch"]
	var u := (frame+blend)/3.0
	for foot: int in [-1,1]:
		var reach := 0.0
		var lift := 0.0
		var spread := 0.0
		var bend := 1.0
		if walking:
			var stride := 11.0 if running else (6.0 if low else 9.0)
			var swing := maxf(0,cos(t)*foot)
			reach = sin(t)*foot*stride
			lift = swing*(7 if running else (3 if low else 5))
			bend += swing*4+(3 if low else 0)
		else:
			var lead := foot==1
			var pulse := sin(PI*u)
			match anim:
				"slash","return_cut","stab","throw","takedown","fire","reload","kick","drawbow","toss","loose","span","blast","prime":
					var recoil := anim in ["return_cut","fire","reload"]
					var step := lead!=recoil
					var power := 12.0 if anim=="stab" else (5.0 if anim in ["fire","reload"] else 9.0)
					var plant := smoothstep(0,0.42,u)-smoothstep(0.68,1,u)
					reach = (power if lead else -power)*plant if step else 0.0
					spread = plant*(3 if step else 1)
					lift = (sin(PI*clampf(u/0.42,0,1))*4+sin(PI*clampf((u-0.68)/0.32,0,1))*3) if step else 0.0
					bend += (4 if lead else 2)*pulse
					if anim=="kick" and lead:
						reach = 16*pulse
						lift = 14*pulse
				"crush","hook","haul","sweep":
					var heavy := anim=="crush"
					var plant := smoothstep(0.12,0.49,u)-smoothstep(0.64,1,u)
					reach = plant*((11 if heavy else 8) if lead else -3)
					lift = 5*sin(PI*clampf((u-0.1)/0.38,0,1)) if lead else 2*pulse
					bend += (5 if heavy else 3)*plant
					spread = (4 if heavy else 2)*plant
				"sidestep","retreat","tumble":
					var swing := sin(PI*clampf(1.5*u-(0.0 if lead else 0.5),0,1))
					if anim=="tumble":
						lift = pulse*(11 if lead else 8)
						reach = foot*pulse*5
					elif anim=="retreat":
						reach = -10*swing
						lift = (6 if lead else 4)*swing
						spread = 2*pulse
					else:
						reach = foot*7*pulse
						lift = swing*7
						spread = pulse*4
					bend += 4*pulse
				"pivot":
					# Одна стопа служит осью, другая описывает полукруг.
					if lead:
						reach = 10*pulse
						lift = 5*pulse
						spread = 3*pulse
					bend += 3*pulse
				"brace":
					if not lead:
						reach = -9*pulse
						lift = 3*sin(PI*clampf(u*2,0,1))
						spread = 4*pulse
					bend += 4*pulse
				"vault":
					reach = foot*[2,5,7,5,6,2][frame%6]
					lift = [0,4,8,7,3,0][frame%6]+(3 if lead and frame in [1,2,3] else 0)
					bend += 4
				"climb":
					lift = 9 if lead==(frame%2==0) else 0
					spread = lift*0.4
				"hurt","alert","die":
					var shift := 1.0 if frame==0 else 0.35
					reach = -8*shift if not lead else 0.0
					spread = shift*3
					lift = shift*3 if not lead else 0.0
					bend += (3 if anim=="die" else 2)
				"steal","pick","dig","drag":
					reach = (4+4*pulse) if lead else -2.0
					spread = 1+2*pulse
					bend += 3*pulse
					lift = 2 if not lead and frame in [1,2] else 0
				"hush_held":
					# пятки скребут землю
					lift = maxf(0.0,sin(u*TAU*1.5+(0.0 if lead else PI)))*5
					reach = foot*2+lift*0.6
					bend += lift*0.5
				"hush_gag","hush_lock","hush_clout","hush_lay":
					reach = 6.0 if lead else -5.0
					spread = 1
					bend += 2+2*pulse
				"hush_limp":
					reach = 4*u if lead else -5*u
					spread = 2*u
					bend += 5*u
				"hush_leap":
					lift = 9 if lead else 6
					reach = 5 if lead else -3
					bend += 5
				"yawn","warm","sip","point","play","search","beckon","eat","crouch","doze","idle","breathe":
					var shift := sin(frame*TAU/16) if anim=="breathe" else float(frame%2)
					bend += (3 if low else 0)+foot*shift
					if anim in ["play","search","beckon"] and lead:
						lift = 2*shift
						reach = 3*shift
		var bx := 31+foot*(3 if side else 5)+roundi(reach*forward+foot*spread)
		var by := 56-roundi(lift)+roundi(clampf(reach*depth*0.35,-4,2))
		var hip := Vector2i(31+foot*3,mini(y+12,45))
		var ankle := Vector2i(bx,by-4)
		var knee := Vector2i(Vector2(hip).lerp(ankle,0.5).round())
		knee.x += roundi(bend*(forward+foot*(1.0-forward)*0.55))
		knee.y -= roundi(lift*0.35)
		# шаровары: широкие у колена, собраны в голенище
		var leg := pants if foot==1 else lit(pants,-0.24)
		stroke(hip,knee,7,lit(leg,-0.45))
		stroke(knee,ankle,6,lit(leg,-0.45))
		stroke(hip,knee,5,leg)
		stroke(knee,ankle,4,leg)
		stroke(hip+Vector2i(-1,0),knee+Vector2i(-1,0),1,lit(leg,0.22))
		dot(knee.x+1,knee.y+1,lit(leg,-0.3))
		dot(knee.x,knee.y+2,lit(leg,-0.3))
		# сапоги-ичиги: отворот, блик на голенище, загнутый носок
		var b := boot if foot==1 else lit(boot,-0.16)
		box(bx-3,by-7,7,8,b)
		box(bx-3,by-7,2,7,lit(b,0.20))
		box(bx+2,by-6,2,6,lit(b,-0.28))
		box(bx-3,by-7,7,2,lit(b,0.34))
		box(bx-3,by-5,7,1,lit(b,-0.34))
		var toe := bx-3 if side or dir in ["ne","se"] else bx-4
		box(toe,by-1,9,2,lit(b,-0.62))
		box(toe+1,by-2,8,2,b)
		box(toe+3,by-3,4,1,b)
		box(toe+5,by-2,3,1,lit(b,0.36))
		if side or dir in ["ne","se"]: dot(toe+8,by-3,b)
