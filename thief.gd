extends RefCounted
# Персонаж 38×56 с полями для оружия. Опора ног и экранный масштаб прежние.
const Rig = preload("res://rig.gd")
const Ink = Color("20192c")
const Silk = Color("36cfc3")
const Jade = Color("138987")
const Deep = Color("115064")
const Gold = Color("f6bc55")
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

static func facing(v: Vector2) -> Array:
	var sector := posmod(roundi(v.angle()*4.0/PI),8)
	return [["right",false],["se",false],["down",false],["se",true],["right",true],["ne",true],["up",false],["ne",false]][sector]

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

func head(x: int,y: int,dir: String,hat: bool,blink: bool,glance: int,whiskers := false):
	var side := dir=="right"
	var back := dir in ["ne","up"]
	var dx := 5 if side else (3 if dir in ["se","ne"] else 0)
	oval(x,y,10,11,Hair)
	oval(x-1,y-2,9,8,Lock)
	for i in 5:
		box(x-8+i*3,y-6+(i%3),2,3,Glint)
	if dir!="up":
		oval(x+dx,y+2,7 if side else 9,9,shade)
		oval(x+dx+1,y+1,6 if side else 8,8,complexion)
		box(x+dx+2,y,4,2,Sun)
		if back:
			oval(x-2,y,10,10,Hair)
			oval(x-3,y-2,8,8,Lock)
		else:
			var eyes := [x+8] if side else [x+dx-4,x+dx+4]
			for eye in eyes:
				box(eye-2,y,5,1,Hair)
				box(eye-1,y+1,3,1,Lock)
				box(eye-1,y+3,3,1 if blink else 3,Ink)
				if not blink:
					box(eye+glance,y+3,1,1,Color("fff0be"))
			var nose := x+12 if side else x+dx
			box(nose,y+4,2,2,Sun)
			box(nose,y+6,2,1,shade)
			# в профиль рот и щетина не выходят за край лица
			var mouth := x+7 if side else nose-3
			if whiskers:
				box(mouth,y+8,4,1,Lock)
				for k in (3 if side else 4):
					box(mouth-2+k*2,y+9+k%2,1,1,Lock)
			else:
				# без усов и щетины: только маленький светлый рот
				box(mouth+1,y+8,2,1,shade)
		oval(x+dx-8,y+3,2,3,shade)
		box(x+dx-9,y+1,2,3,complexion)
		box(x+dx-8,y+5,1,2,Gold)
		box(x+dx-7,y-4,2,7,Hair)
	if hat:
		oval(x,y-6,11,6,Deep)
		box(x-10,y-7,21,6,Color("123646"))
		box(x-10,y-2,21,1,Gold)
		for k in 5:
			box(x-9+4*k,y-5,3,1,Linen)
			box(x-8+4*k,y-6,1,3,Silk)
	else:
		oval(x-1,y-6,10,5,Hair)
		for i in 6:
			var xx := x-10+i*3
			var yy := y-8+(i*7)%4
			stroke(Vector2i(xx,yy),Vector2i(xx+2,yy+4),3,Hair)
			box(xx,yy,2,2,Lock)
			box(xx+1,yy-1,2,1,Glint)
		box(x-3,y-12,6,2,Lock)
		box(x+2,y-13,3,2,Hair)
		box(x-9,y-9,3,2,Glint)

func headdress(st: Dictionary,style: String,x: int,y: int,dir: String):
	var side := dir=="right"
	var back := dir in ["up","ne"]
	var dx := 5 if side else (3 if dir=="se" else 0)
	var trim: Color = st.trim
	var cap: Color = st.get("hatc",st.hair)
	var low: Color = st.get("hatc2",st.hair2)
	if st.hat=="turban":
		oval(x,y-6,12,7,low)
		oval(x-1,y-7,11,5,cap)
		for j in 4:
			box(x-10+j*5,y-6-j,6,2,low)
			box(x-10+j*5,y-7-j,5,1,cap.lightened(0.35))
		box(x-9,y-2,19,2,low)
		if not back:
			oval(x+dx,y-4,2,3,trim)
			box(x+dx-1,y-5,3,3,st.get("gem",st.robe))
			box(x+dx,y-5,1,1,Linen)
	elif st.hat=="hood":
		oval(x,y-6,11,6,cap)
		for d in [-1,1]:
			if side and d==1: continue
			for i in 16:
				var u: int = x+d*(8+i/5)
				box(u-2,y-6+i,5,1,low)
				box(u-1,y-6+i,3,1,cap)
				if i%4==0: box(u,y-6+i,1,2,trim)
		if back: oval(x-2,y,10,11,cap)
		box(x-8,y-7,16,2,low)
	elif st.hat=="doppi":
		oval(x,y-6,11,6,low)
		box(x-10,y-8,21,6,cap)
		for j in 5:
			box(x-9+4*j,y-6,3,1,trim)
			box(x-8+4*j,y-7,1,3,Linen)
	if back: return
	if style in ["elder","watch"]:
		for u in ([x+8] if side else [x+dx-4,x+dx+4]):
			box(u-2,y,5,1,st.hair)
			box(u-1,y+1,3,1,st.hair2)
	elif style=="captain":
		box(x+dx+4,y-1,1,3,shade)
		box(x+dx+5,y+5,1,2,shade)
	elif style=="citizen2":
		box(x-9,y-5,20,2,st.sash)
		box(x-11,y-4,4,3,st.sash2)
	var nose := x+12 if side else x+dx
	if st.mustache:
		var col: Color = st.must
		var lip := x+6 if side else nose-4
		box(lip,y+7,5 if side else 7,2,col)
		box(lip-1,y+8,2,2,col)
		if not side: box(nose+3,y+8,2,2,col)
		if style in ["elder","merchant","emir","smith"]:
			for j in (8 if style=="elder" else 5):
				var r := (4 if side else 5)-j/2
				if r<=0: continue
				# сбоку передний край бороды идёт под подбородком
				box(x+11-2*r if side else nose-r-1,y+10+j,2*r,1,col)
				box(x+9-r if side else nose-2,y+10+j,1,1,col.lightened(0.2))
	elif st.hat=="hood":
		if side:
			box(x+7,y+8,4,1,Color("933843"))
			box(x+5,y+9,5,1,complexion)
		else:
			box(nose-2,y+8,4,1,Color("933843"))
			box(nose-3,y+9,7,2,complexion)

func paint(style: String,dir: String,anim: String,frame: int) -> Image:
	# Одежда и ноги кэшируются раздельно, без произведения всех фаз шага и удара.
	var upper := anim.begins_with("upper_")
	var feet := anim.begins_with("feet_")
	anim = anim.trim_prefix("upper_").trim_prefix("feet_")
	var blend := 0.0
	if anim.begins_with("smooth_"):
		anim = anim.trim_prefix("smooth_")
		var phase := clampf(frame/8.0,0,3)
		frame = int(phase)
		blend = smoothstep(0.0,1.0,phase-frame)
	var leg_action := anim
	if anim=="pivot": anim = "slash"
	if anim=="brace": anim = "return_cut"
	var st: Dictionary = Rig.STYLES[style]
	var hero := style.begins_with("hero")
	if not hero:
		complexion = st.skin
		shade = st.skin2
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
	var crouch := int(pose.crouch)*2
	var bob := -roundi(absf(wave)*(3 if running else 2)) if walking else int(pose.by)*2
	if idle:
		bob = -1 if frame in [2,3,4,5,10,11,12,13] else 0
	var lean := int(pose.lean)*2 if side or diag else 0
	var x := 31+lean
	var y := 27+bob+crouch
	var robe := Color("206474") if coat else Color("384478")
	var dark := Color("133548") if coat else Color("202442")
	var sleeve := robe if coat else Linen
	if not hero:
		robe = st.robe
		dark = st.robe2
		sleeve = robe.lightened(0.1)
	if not upper:
		_legs(dir,leg_action,frame,blend,y,t,walking,running)
	if feet:
		return _finish(false)
	var fw := 1 if diag else 0
	var w := 6 if side else (7 if diag else 8)
	var hem := y+(19 if coat else 15)
	for j in range(y,hem):
		var mid := roundi(lerpf(x,31.0,float(j-y)/(hem-y)))
		var width := w+(2 if coat and j>y+11 else 0)
		box(mid-width,j,2*width+1,1,dark)
		box(mid-width+2,j,2*width-4,1,robe)
		box(mid-width+2,j,1,1,robe.lightened(0.24))
		box(mid+width-3,j,2,1,robe.darkened(0.21))
		if coat and j>y+12:
			for d in [-1,1]:
				box(mid+d*6,j,1,1,st.trim if j%3==0 else dark)
		if j>y+11:
			box(mid-4,j,2,1,dark)
			box(mid+2,j,1,1,robe.lightened(0.18))
	box(31-w,hem-2,2*w+1,1,st.trim)
	for j in range(31-w+1,31+w,4):
		box(j,hem-3,2,1,st.trim)
	if hero and not back:
		for i in 2:
			var seam := x+(4 if side else fw*2)+i*4-2
			box(seam,y+1,1,10,Gold)
			for j in 3:
				box(seam-1,y+3+3*j,3,1,Gold)
	if not hero and style in ["trader_w","citizen_w","emir","changer","elder","merchant"]:
		for d in [-1,1]:
			var u: int = x+4*d
			box(u,y+2,1,7,st.trim)
			for row in [4,7,14]:
				box(u-1,y+row,3,1,st.trim)
				box(u,y+row,1,1,Linen)
		if not back:
			oval(x+fw*2,y+5,2,2,st.trim)
			box(x+fw*2,y+4,1,2,Color("3bf3c6"))
	if hero:
		# Ремень через плечо и застёжка дорожной сумки.
		for j in 11:
			var u := x+(3 if side else 6)-j
			box(u,y+j,3,1,Boot)
			box(u,y+j,1,1,Edge)
		box(x,y+5,4,3,Gold)
		box(x+1,y+6,2,1,Boot)
	elif style in ["cook","smith"] and not back:
		box(x-5,y+3,11,14,Linen if style=="cook" else Boot)
		box(x-3,y+11,7,3,Edge)
	elif style in ["guard","captain","shield","watch"]:
		for j in 4:
			box(x-w,y+2+j*2,w*2,1,Color("503948"))
			for q in 4: box(x-w+q*3+j%2,y+2+j*2,2,1,Color("a7b3b1"))
	if style in ["captain","guard","shield","watch"]:
		for d in [-1,1]:
			var u: int = x+d*(w-2)
			box(u-2,y+1,5,8,st.trim)
			box(u-1,y+1,3,7,st.robe2)
			box(u,y+2,1,4,st.robe)
	box(31-w,y+9,w*2+1,4,Color("a32d39") if hero else st.sash2)
	box(31-w,y+9,w*2+1,1,Color("f45f43") if hero else st.sash)
	box(30+fw*3,y+10,4,3,Gold)
	if hero:
		var drop := y+10+roundi(wave)
		box(22,drop,8,7,Ink)
		box(23,drop,6,6,Boot)
		box(23,drop,6,2,Edge)
		box(25,drop+2,2,2,Gold)
		if back:
			stroke(Vector2i(x+4,y+9),Vector2i(x+9,y+17),3,Boot)
			box(x+2,y+8,6,2,Gold)
	elif style=="merchant":
		oval(26,y+13,3,4,Edge)
		box(24,y+10,5,1,Gold)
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
		stroke(sh,hand,6,dark)
		stroke(sh,hand,4,sleeve)
		var cuff := Vector2(hand).lerp(sh,0.28).round()
		box(int(cuff.x)-2,int(cuff.y),5,1,st.trim)
		box(int(cuff.x)-2,int(cuff.y)-1,4,1,sleeve.darkened(0.32))
		if not hero:
			box(sh.x-2,sh.y,4,2,st.trim)
			box(sh.x-1,sh.y+2,2,1,st.robe2)
		box(hand.x-2,hand.y-2,5,2,Edge if hero else st.trim)
		box(hand.x-2,hand.y,5,3,complexion)
		if signum==1 and pose.arm!=null:
			var item: String = pose.arm.get("item","")
			# в ударе клинок рисует сама игра, иначе их в руке было бы два
			if item in ["dagger","sabre","pick"] and not anim in ["stab","slash"]:
				var end := hand+Vector2i(11 if item=="sabre" else 7,-8 if item!="pick" else -2)
				stroke(hand,end,2,Color("bddeeb"))
				box(hand.x+1,hand.y-3,2,5,Gold)
			elif item=="spoon":
				oval(hand.x+4,hand.y-9,3,3,Edge)
				stroke(hand,hand+Vector2i(4,-9),2,Boot)
			elif item=="dutar":
				oval(hand.x-2,hand.y,5,6,Edge)
				stroke(hand,hand+Vector2i(12,-15),3,Boot)
				stroke(hand,hand+Vector2i(12,-15),1,Gold)
			elif item=="sling":
				stroke(hand,hand+Vector2i(6,-8),1,Boot)
				oval(hand.x+6,hand.y-8,2,2,Edge)
			elif item in ["purse","non"]:
				oval(hand.x+3,hand.y+3,3,3,Gold)
	head(x,y-12+(0 if idle or walking else int(pose.hd)),dir,"doppi" in style,(idle and frame==7) or anim=="doze" or pose.has("lie"),-1 if idle and frame in [11,12,13] else 0,st.mustache)
	if not hero:
		headdress(st,style,x,y-12+(0 if idle or walking else int(pose.hd)),dir)

	else:
		var scarf := y+1
		for j in 13:
			var flap := roundi(sin(j*0.44+frame*(TAU/12))*j/9.0)
			var sy := scarf+flap+(j/4 if walking else j/2)
			box(x-6-j,sy,1,4,Deep)
			box(x-6-j,sy,1,2,Silk if j%6==0 else Jade)
		oval(x,scarf,9,3,Deep)
		box(x-8,scarf-2,17,3,Jade)
		box(x-6,scarf-2,12,1,Silk)
		box(x-2,scarf,7,1,Silk)
		box(x-7,scarf+1,2,3,Gold)
	return _finish(pose.has("lie"))


func _finish(lying: bool) -> Image:
	var art := im.duplicate() as Image
	for iy in range(1,59):
		for ix in range(1,61):
			if im.get_pixel(ix,iy).a==0 and (im.get_pixel(ix-1,iy).a+im.get_pixel(ix+1,iy).a+im.get_pixel(ix,iy-1).a+im.get_pixel(ix,iy+1).a)>0:
				art.set_pixel(ix,iy,Ink)
	if lying:
		art.rotate_90(COUNTERCLOCKWISE)
		var r := art.get_used_rect()
		var result := Image.create(62,60,false,Image.FORMAT_RGBA8)
		result.blit_rect(art,r,Vector2i((62-r.size.x)/2,59-r.size.y))
		art = result
	art.resize(93,90,Image.INTERPOLATE_NEAREST)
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
				"slash","return_cut","stab","throw","takedown","fire","reload","kick":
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
				"play","search","beckon","eat","crouch","doze","idle","breathe":
					var shift := sin(frame*TAU/16) if anim=="breathe" else float(frame%2)
					bend += (3 if low else 0)+foot*shift
					if anim in ["play","search","beckon"] and lead:
						lift = 2*shift
						reach = 3*shift
		var bx := 31+foot*(3 if side else 5)+roundi(reach*forward+foot*spread)
		var by := 56-roundi(lift)+roundi(clampf(reach*depth*0.35,-4,2))
		var hip := Vector2i(31+foot*3,mini(y+12,42))
		var ankle := Vector2i(bx,by-4)
		var knee := Vector2i(Vector2(hip).lerp(ankle,0.5).round())
		knee.x += roundi(bend*(forward+foot*(1.0-forward)*0.55))
		knee.y -= roundi(lift*0.35)
		for width in [6,4]:
			var cloth := Ink if width==6 else (Color("40435b") if foot==1 else Color("31324b"))
			stroke(hip,knee,width,cloth)
			stroke(knee,ankle,width,cloth)
		box(knee.x-1,knee.y-1,3,1,Color("63627b"))
		box(bx-3,by-6,7,7,Boot)
		box(bx-3,by-6,7,1,Edge)
		var toe := bx-3 if side or dir in ["ne","se"] else bx-4
		box(toe,by-1,9,2,Ink)
		box(toe+1,by-2,8,2,Boot)
		box(toe+5,by-2,3,1,Edge)
