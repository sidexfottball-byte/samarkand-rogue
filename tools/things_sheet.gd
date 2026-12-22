extends SceneTree
# Доска предметов мелким пикселем: Godot --headless --path . --script res://tools/things_sheet.gd -- файл.png [масштаб] [имена через запятую]
const Pix = preload("res://pix.gd")
const ALL := "barrel,hbarrel,crate,urn,kumgan,pillar,sack,stall,stall:5,awning:0,awning:9,fountain,plant,table,cushion,chest,f_sunduk,torch,flame,flame:3,tut,anar,lampstand,lantern,lantern:1,hatch,coin,coinpile:1,coinpile:3,heart,heart0,candle,scrolls,throne,sagana,tandir,kazan,astrolabe,aivan,darvoza,divan,divan:6,f_tahta,f_dastarkhan,kovyor_roll,f_kovyor_floor,kurpacha,suzani,atlas,lagan,plov,non,samsa,melon,grapes,grapes_plate,armor,shield,a_dog,a_camel,a_cat,c_chapan,c_uniform,c_doppi,letter,keyscroll,cotton:2,cotton:7,sword,shamshir,bl_sabre,bl_star,bl_pchak,pchak,dagger,spear,mace,axe,bow,matchlock,sling,bread,keyring,ring,ic_hp,ic_quiet,ic_knives,ic_edge,ic_picks,ic_fingers,ic_scribe"

func _initialize():
	var args := OS.get_cmdline_user_args()
	var names := (args[2] if args.size() > 2 else ALL).split(",")
	var sheet := Image.create(520, 520, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("8a6550"))
	var at := Vector2i(4, 4)
	var row := 0
	for n in names:
		var q := n.split(":")
		var im := Pix.fine(q[0], int(q[1]) if q.size() > 1 else 0)
		if at.x + im.get_width() > 516:
			at = Vector2i(4, at.y + row + 4)
			row = 0
		sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), at)
		at.x += im.get_width() + 4
		row = maxi(row, im.get_height())
	sheet = sheet.get_region(Rect2i(0, 0, 520, mini(520, at.y + row + 4)))
	var s := int(args[1]) if args.size() > 1 else 3
	sheet.resize(sheet.get_width() * s, sheet.get_height() * s, Image.INTERPOLATE_NEAREST)
	quit(sheet.save_png(args[0]))
