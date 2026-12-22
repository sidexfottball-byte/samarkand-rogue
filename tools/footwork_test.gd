extends RefCounted

static func run(g) -> bool:
	for dir in ["right","up","down","se","ne"]:
		for action in ["stride","dash","prowl","smooth_stab","smooth_slash","smooth_return_cut","smooth_kick","smooth_pivot","smooth_brace","smooth_fire","smooth_reload","smooth_takedown","smooth_throw","smooth_loose","smooth_span","smooth_crush","smooth_hook","smooth_haul","smooth_blast","smooth_prime","smooth_sweep","smooth_toss","smooth_drawbow","smooth_retreat","smooth_tumble","smooth_sidestep"]:
			var poses := []
			var moving: bool = not action.begins_with("smooth_")
			for i in [0,2,4,6,8,10]:
				var f: int = i if moving else i*2
				var artist = g.Pix.Thief.new()
				var image: Image = artist.paint("guard",dir,action,f)
				var boots := image.get_region(Rect2i(0,48,62,12))
				if boots.is_empty() or boots.get_used_rect().size.x<7: return false
				var pixels := boots.get_data()
				if not poses.has(pixels): poses.append(pixels)
				var top = g.Pix.Thief.new()
				top.paint("guard",dir,"upper_"+action,f)
				if top.grip!=artist.grip: return false
			if poses.size()<3:
				print("Frozen feet ",dir," ",action)
				return false
		for gait in ["feet_stride","feet_dash","feet_prowl"]:
			for f in 12:
				var feet: Image = g.Pix.Thief.new().paint("hero",dir,gait,f)
				if feet.get_used_rect().position.y<29 or feet.get_used_rect().end.y<53: return false
	return true
