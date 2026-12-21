extends SceneTree
const Pix = preload("res://pix.gd")
func _initialize():
	var args := OS.get_cmdline_user_args()
	var dst := args[0] if args.size() else "user://"
	var sheet := Image.create(12*100,6*100,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("1d2232"))
	for row in 6:
		for i in 12:
			var dir: String = ["down","se","right","ne","up","right"][row]
			var style: String = ["hero","hero_doppi","hero_chapan","hero_chapan_doppi"][i/3] if row==0 else "hero"
			var pose := "stride" if row>0 else "breathe"
			if row==5:
				pose = "vault" if i<6 else "prowl"
			var pic := Pix.costume("rig:%s:%s:%s"%[style,dir,pose],i)
			if pic.get_size()!=Vector2i(93,90) or pic.get_used_rect().size.y<54:
				quit(1)
				return
			sheet.blend_rect(pic,Rect2i(0,0,93,90),Vector2i(i*100+3,row*100+5))
	for i in 8:
		var look := Pix.Thief.facing(Vector2.from_angle(i*PI/4))
		var im := Pix.costume("rig:hero:%s:breathe"%look[0],0)
		if look[1]: im.flip_x()
		im.save_png(dst.path_join("look%d.png"%i))
	for style in ["hero","hero_doppi","hero_chapan","hero_chapan_doppi"]:
		Pix.costume("rig:%s:down:breathe"%style,0).save_png(dst.path_join(style+".png"))
	for anim in Pix.Rig.FRAMES:
		for k in Pix.Rig.FRAMES[anim]:
			Pix.costume("rig:hero:right:"+anim,k)
	quit(sheet.save_png(dst.path_join("poses.png")))
