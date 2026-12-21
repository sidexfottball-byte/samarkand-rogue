extends RefCounted
const Pix = preload("res://pix.gd")
const GOLD = Color("efbd75")
const DARK = Color("221b2c")
const TONES = [Color("ab4934"),Color("226a77"),Color("a53752"),Color("663c85"),Color("335c95"),Color("377057")]
const STOCK = [["urn","kumgan","lagan","urn"],["coinpile","scrolls","keyscroll","coinpile"],["plov","kumgan","non","melon"],["atlas","suzani","kovyor_roll","atlas"],["scrolls","keyscroll","astrolabe","scrolls"],["plant","grapes","melon","plant"]]

static func block(c,x,y,w,h,tint):
	c.draw_rect(Rect2(round(x),round(y),w,h),tint)

static func gem(c,x,y,s,tint):
	for k in range(-s,s+1):
		var n: int = s-absi(k)
		block(c,x-3*n,y+3*k,3+6*n,3,tint)

static func rug(c,p: Vector2,w: int,h: int,tone: Color):
	var x := int(p.x-w/2)
	var y := int(p.y-h/2)
	for k in range(5,w,9):
		block(c,x+k,y-6,4,h+12,Color("be9560"))
	block(c,x,y,w,h,tone.darkened(0.52))
	for k in [4,12,17]:
		c.draw_rect(Rect2(x+k,y+k,w-2*k,h-2*k),GOLD if k!=12 else tone,false,2)
	block(c,x+20,y+20,w-40,h-40,tone)
	for i in range(32,w-23,26):
		for j in [30,h-33]:
			gem(c,x+i,y+j,2,GOLD)
	for i in [-1,0,1]:
		var a: float = p.x+i*w*0.25
		gem(c,a,p.y,9 if i==0 else 6,tone.darkened(0.54))
		gem(c,a,p.y,7 if i==0 else 4,GOLD)
		gem(c,a,p.y,5 if i==0 else 2,tone)
		gem(c,a,p.y,1,Color("ffeac1"))

static func glow(c,p: Vector2,r: int,t: float):
	for k in range(7,0,-1):
		c.draw_circle(p,r*k/7.0*(1.0+sin(t*4.2)*0.024),Color(1.0,0.65,0.22,0.024+0.006*(7-k)))

static func partition(c,r: Rect2):
	c.draw_rect(r.grow(5),DARK)
	c.draw_rect(r,Color("512d32"))
	c.draw_rect(r.grow(-5),Color("976047"))
	for k in range(int(r.position.y+7),int(r.end.y)-4,15):
		block(c,r.position.x+5,k,r.size.x-10,3,Color("6b4141"))
	block(c,r.position.x,r.position.y,r.size.x,5,GOLD)
	block(c,r.position.x,r.position.y,4,r.size.y,Color("c08253"))
	gem(c,r.get_center().x,r.position.y+13,2,GOLD)

static func interior(s,g,c,day: bool):
	var id: int = s.sector+s.index
	var tone: Color = TONES[id]
	var base := Color("bd875a") if day else Color("865241")
	block(c,101,108,1078,497,Color("342033"))
	for j in 17:
		for i in 22:
			var x := 120+i*48
			var y := 181+j*24
			var shade := base.darkened(0.025*((i*23+j*7+i*j)%6))
			block(c,x,y,47,23,shade)
			block(c,x,y,47,2,shade.lightened(0.1))
			block(c,x+5+(i*j%11),y+9,17,2,shade.darkened(0.07))
	for edge in [99,1156]:
		block(c,edge,110,24,490,Color("4b2932"))
		for y in range(119,592,24):
			block(c,edge+3,y,17,21,Color("946044"))
	for k in 6:
		block(c,123,181+k*5,1033,5,Color(0.1,0.05,0.15,0.29-k*0.04))
	var left := int(s.split)
	rug(c,Vector2((left+120)/2,390),mini(left-201,412),[206,253,218,285,195,245][id],tone)
	rug(c,Vector2((left+1156)/2,385),mini(1080-left,364),[245,180,302,214,254,201][id],tone.darkened(0.16))
	# Деревянный фриз с расписными нишами.
	block(c,107,105,1066,88,Color("543331"))
	for i in 26:
		var x := 122+i*40
		block(c,x,116,37,63,tone.darkened(0.55))
		block(c,x+5,126,27,52,tone)
		gem(c,x+17,145,4,GOLD)
		gem(c,x+17,145,2,tone.darkened(0.6))
		block(c,x+4,169,30,4,GOLD)
	for y in [105,181,190]:
		block(c,106,y,1068,4,Color("c38c56"))
	var wx: float = s.window_pos.x
	block(c,wx-52,109,104,89,DARK)
	for i in 5:
		block(c,wx-44+18*i,122,14,66,Color("f7ce86") if day else Color("4385a3"))
	for j in [135,157,179]:
		block(c,wx-44,j,86,4,DARK)
	for i in 8:
		block(c,wx-42+i*10,115-3*mini(i,7-i),15,7,GOLD)
	for i in 5:
		block(c,wx-42+i*18,197,13,72,Color(1,0.86,0.54,0.17) if day else Color(0.36,0.73,1,0.13))
	var sx := 755 if wx<610 else 272
	block(c,sx-10,186,258,23,Color("452532"))
	block(c,sx-14,183,266,6,GOLD)
	for i in 4:
		Pix.spr(c,STOCK[id][i],Vector2(sx+22+i*61,184),2)
	for r in s.walls:
		partition(c,r)
	for p in [Vector2(149,190),Vector2(1130,190)]:
		Pix.spr(c,"lantern",p,3)
		glow(c,p-Vector2(0,22),128,g.time+p.x)
	workshop(c,id,g.time)
	var dx: float = s.door.x
	block(c,103,581,1076,21,Color("4b2d32"))
	block(c,dx-61,565,122,37,DARK)
	for i in 4:
		block(c,dx-57,567+i*9,114,6,Color("be8751"))
	for p in [s.table_pos,s.bed,s.chest()]:
		Pix.shadow(c,p,54,0.42)
	Pix.spr(c,"kurpacha",s.bed,4)
	Pix.spr(c,"cushion",s.bed+Vector2(39,-24),2)
	Pix.spr(c,"table",s.table_pos,4)
	Pix.spr(c,"kumgan",s.table_pos+Vector2(-30,-36),2)
	if not s.searched[s.index]:
		Pix.spr(c,"non",s.table_pos+Vector2(16,-38),2)
	for k in 3:
		var p: Vector2 = s.screen_pos+Vector2(-48+32*k,-75+5*(k%2))
		c.draw_rect(Rect2(p,Vector2(32,85)),tone.darkened(0.4))
		c.draw_rect(Rect2(p,Vector2(32,85)),GOLD,false,3)
		for y in [17,41,65]:
			gem(c,p.x+15,p.y+y,3,GOLD)
			gem(c,p.x+15,p.y+y,1,tone)
	if not s.taken[s.index]:
		Pix.spr(c,"chest",s.chest(),3)
		gem(c,s.chest().x,s.chest().y-59+sin(g.time*3)*3,2,GOLD)
	else:
		Pix.spr(c,"sack",s.chest(),2)
	if not day:
		block(c,121,194,1034,384,Color(0.05,0.08,0.23,0.23))
		glow(c,s.table_pos,143,g.time)
		Pix.spr(c,"candle",s.table_pos+Vector2(0,-39),2)
	for k in 10:
		block(c,wx-41+(k*71)%89+sin(g.time+k)*6,197+fmod(k*53+g.time*9,87),3,3,Color(1,0.94,0.7,0.5))

static func skyline(c,day: bool,t: float,pan: float=0.0):
	for i in 36:
		block(c,0,100+i*15,1280,15,(Color("6299a9") if day else Color("1b2547")).lerp(Color("f0b77b") if day else Color("865062"),minf(i/16.0,1)))
	if not day:
		for k in 62:
			block(c,(k*937)%1278,104+(k*43)%162,3,3,Color(1,0.91,0.8,0.6+0.32*sin(k+t)))
	c.draw_circle(Vector2(815,165),36,Color("ffe7b0"))
	for layer in 2:
		for i in range(-4,46):
			var xx := i*32-roundi(pan*(0.012+layer*0.016))
			var yy := roundi(238+layer*35+sin(i*0.46+layer)*25+cos(i*0.88)*10)
			block(c,xx,yy,32,220,Color("947570") if day else Color("423953").darkened(layer*0.13))
	for k in range(-2,29):
		var y := 285+(73*k)%94
		block(c,k*51-roundi(pan*0.05),y,53,370,Color("303047"))
		for j in 3:
			block(c,k*51-roundi(pan*0.05)+10+j*12,y+15,6,14,Color("bb7c56"))
	for tower in [46,438,862,1232]:
		var x: int = tower-roundi(pan*0.035)
		for i in 10:
			block(c,x-11-i,195+21*i,22+i*2,22,Color("473651"))
			block(c,x-11-i,195+21*i,22+i*2,4,Color("996354"))
		block(c,x-19,180,38,25,Color("205064"))
		block(c,x-23,198,46,5,GOLD)
		for i in 6:
			block(c,x-3*i,151+5*i,i*6+3,5,Color("377688"))
	for dome in [126,303,985,1140]:
		var x: int = dome-roundi(pan*0.061)
		for k in 13:
			var w := roundi(sqrt(k/12.0)*62)
			block(c,x-w,185+k*6,w*2,6,Color("236076"))
			block(c,x-w+4,185+k*6,w/2,6,Color("368c94"))
		block(c,x-2,155,4,34,GOLD)
		block(c,x-63,260,126,120,Color("443249"))
		block(c,x-64,260,128,6,GOLD)

const BENCHES = [Vector2(797,522),Vector2(232,270),Vector2(1011,382),Vector2(378,533),Vector2(391,282),Vector2(570,541)]

static func workshop(c,id: int,t: float):
	var p: Vector2 = BENCHES[id]
	var x := p.x
	var y := p.y
	var wood := Color("a9683e")
	var rim := Color("633943")
	Pix.shadow(c,p,84,0.5)
	match id:
		0:
			# Обжиг керамики.
			block(c,x-25,y-125,50,53,rim)
			for k in 6:
				block(c,x-21,y-121+8*k,42,6,wood)
			for k in 10:
				var w := mini(62,34+7*k)
				block(c,x-w-4,y-94+10*k,w*2+8,12,rim)
				block(c,x-w,y-92+10*k,w*2,8,Color("c2764a"))
			block(c,x-32,y-49,64,54,DARK)
			block(c,x-22,y-59,44,12,DARK)
			for k in 7:
				var h := 20+roundi(sin(k*23+t*7)*9)+mini(k,6-k)*5
				block(c,x-28+k*8,y-h,8,h,Color("f45f21"))
				block(c,x-28+k*8,y-h/2,8,h/2,Color("ffcf5a"))
			glow(c,p-Vector2(0,27),146,t)
			Pix.spr(c,"urn",p+Vector2(-74,8),3)
			Pix.spr(c,"kumgan",p+Vector2(63,11),3)
		1:
			block(c,x-76,y-28,152,34,rim)
			block(c,x-79,y-32,158,13,wood)
			block(c,x-3,y-100,6,72,GOLD)
			block(c,x-51,y-91,102,5,GOLD)
			gem(c,x,y-99,3,GOLD)
			for side in [-1,1]:
				for k in 8:
					for d in [-1,1]:
						block(c,x+side*47+k*d*2,y-87+k*4,2,5,GOLD)
				block(c,x+side*47-20,y-55,40,5,GOLD)
				block(c,x+side*47-13,y-50,26,4,wood)
				Pix.spr(c,"coinpile",p+Vector2(side*42,-27),2,2)
		2:
			for k in 4:
				block(c,x-78,y-50+k*14,154,12,wood if k%2==0 else rim)
			Pix.spr(c,"kazan",p+Vector2(0,-39),4)
			for k in 9:
				var v := fmod(k*7+t*16,60)
				block(c,x+sin(v*0.15+k)*19,y-80-v,5,6,Color(1,1,1,0.6-v/100))
			for side in [-1,1]:
				Pix.spr(c,"kumgan",p+Vector2(side*57,-35),2)
		3:
			for i in 28:
				block(c,x-68+i*5,y-113,3,111,Color("d9b685"))
			for k in 13:
				block(c,x-68,y-70+5*k,140,5,[Color("bf4660"),GOLD,Color("307584"),Color("753457")][k%4])
			for i in [-1,1]:
				block(c,x+i*73-6,y-127,12,133,rim)
				block(c,x+i*73-5,y-126,5,132,wood)
			for i in [9,78,115]:
				block(c,x-82,y-i,164,9,wood)
				block(c,x-82,y-i,164,3,GOLD)
			for i in 5:
				gem(c,x-54+i*27,y-43,3,GOLD)
		4:
			block(c,x-86,y-105,172,111,rim)
			for j in 3:
				for k in 12:
					var height := 20+(k*7+j*3)%11
					block(c,x-77+k*13,y-35*j-height,10,height,TONES[(k+3*j)%6])
					block(c,x-77+k*13,y-35*j-8,10,2,GOLD)
				block(c,x-88,y-35*j,176,6,wood)
			Pix.spr(c,"scrolls",p+Vector2(55,9),3)
		5:
			for k in 5:
				var at := p+Vector2(35*k-70,5*(k%2))
				Pix.spr(c,"plant",at,3+k%2)
				for j in 3:
					gem(c,at.x-9+j*9,at.y-53-5*(j%2),1,GOLD if k%2 else Color("ee8080"))
			for k in 3:
				block(c,x-90,y-20+k*10,180,8,wood)
			for k in [-83,0,83]:
				block(c,x+k,y-24,6,36,rim)
