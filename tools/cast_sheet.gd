extends SceneTree

const Pix = preload("res://pix.gd")
const CAST = [
	"hero","hero_chapan_doppi","merchant","smith","elder",
	"cook","trader_w","citizen","citizen2","citizen_w",
	"guard","captain","shield","watch","archer",
	"changer","emir","hero_chapan","hero_doppi","hero"
]

func _initialize():
	var args := OS.get_cmdline_user_args()
	var sheet := Image.create(500,416,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("192331"))
	for i in CAST.size():
		var p := Vector2i(i%5*100+3,i/5*104+6)
		sheet.fill_rect(Rect2i(p.x-1,p.y-4,96,100),Color("27364a") if i%2 else Color("203144"))
		var name := "rig:%s:"%CAST[i]
		var pic := Pix.costume(name+("ne:stride" if i==19 else "down:breathe"),0)
		pic.resize(93,90,Image.INTERPOLATE_NEAREST)
		sheet.blend_rect(pic,Rect2i(0,0,93,90),p)
		for dir in ["right","down","se","ne","up"]:
			for anim in ["breathe","dash","die"]:
				var frame := Pix.costume(name+dir+":"+anim,2)
				if frame.get_used_rect().size.x<20 or frame.get_size()!=Vector2i(62,60):
					push_error(name+dir+":"+anim)
					quit(1)
					return
	sheet.resize(1500,1248,Image.INTERPOLATE_NEAREST)
	quit(sheet.save_png(args[0] if args.size() else "user://cast.png"))
