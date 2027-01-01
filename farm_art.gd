extends RefCounted
# Огородная утварь (farm.gd), нарисованная кодом: значки полосы, пугало и поливалка. Свет слева сверху.
const F := preload("res://fine.gd")

static var _tex := {}


static func tex(name: String) -> Texture2D:
	if load("res://props.gd").has("fm_" + name):      # объёмные из Blender
		return load("res://pix.gd").tex("fm_" + name)
	if not _tex.has(name):
		var i: Image
		match name:
			"hoe": i = _hoe()
			"can": i = _can()
			"navoz": i = _sack(Color("6a4a2a"), Color("3a2416"))
			"kul": i = _sack(Color("9a9aa4"), Color("5a5a66"))
			"sprinkler": i = sprinkler()
			_: i = scarecrow()
		_tex[name] = ImageTexture.create_from_image(i)
	return _tex[name]


static func _hoe() -> Image:
	var i := F.blank(20, 20)
	F.line(i, Vector2(3, 17), Vector2(14, 5), 2, Color("9a5c38"))
	F.box(i, 10, 2, 7, 4, Color("8a94a8"))
	F.box(i, 14, 5, 4, 6, Color("8a94a8"))
	F.box(i, 10, 2, 7, 1, Color("d0d8e4"))
	return F.rim(i)


static func _can() -> Image:
	var i := F.blank(20, 20)
	var cu := Color("b8743a")
	F.ell(i, 9, 12, 6.4, 5.8, F.tone(cu, -0.15))
	F.ell(i, 8.4, 11.4, 5.4, 4.8, cu)
	F.box(i, 6, 4, 6, 3, F.tone(cu, 0.15))
	F.box(i, 5, 12, 9, 2, Color("2f8f9a"))
	F.line(i, Vector2(14, 12), Vector2(18, 6), 2, cu)
	F.px(i, 6, 9, Color("f8d0a0"))
	return F.rim(i)


static func _sack(body: Color, dark: Color) -> Image:
	var i := F.blank(20, 20)
	F.ell(i, 10, 13, 7.2, 6.0, F.tone(Color("c8a868"), -0.2))
	F.ell(i, 9.4, 12.4, 6.2, 5.2, Color("d8bc80"))
	F.box(i, 7, 5, 6, 3, Color("c8a868"))
	F.box(i, 7, 7, 6, 1, Color("7a4a2a"))
	F.ell(i, 10, 13, 3.6, 2.8, body)
	for k in 5:
		F.px(i, 8 + k, 12 + k % 3, dark)
	return F.rim(i)


static func sprinkler() -> Image:
	var i := F.blank(20, 20)
	var cu := Color("c87840")
	F.ell(i, 10, 15, 6.5, 3.2, Color("5f6878"))
	F.ell(i, 10, 14, 5.4, 2.4, Color("8a94a8"))
	F.box(i, 9, 6, 2, 8, cu)
	F.box(i, 4, 6, 12, 2, F.tone(cu, 0.2))
	F.box(i, 9, 3, 2, 4, cu)
	for p in [[3, 4], [16, 4], [10, 1], [2, 8], [17, 8]]:
		F.box(i, p[0], p[1], 2, 2, Color("7fd4f4"))
	return F.rim(i)


static func scarecrow() -> Image:
	var i := F.blank(24, 36)
	F.box(i, 11, 12, 2, 22, Color("7a4a2a"))
	F.box(i, 3, 15, 18, 2, Color("9a5c38"))
	F.box(i, 7, 15, 10, 11, Color("a8283c"))
	F.box(i, 7, 15, 3, 11, F.tone(Color("a8283c"), 0.25))
	F.box(i, 11, 15, 2, 11, Color("e6b84e"))
	for x in [2, 20]:
		for k in 3:
			F.box(i, x + k % 2, 17 + k, 1, 3, Color("e0bc54"))
	F.ell(i, 12, 10, 4.6, 4.4, Color("d8bc80"))
	F.px(i, 10, 9, Color("2a1a16"))
	F.px(i, 13, 9, Color("2a1a16"))
	F.box(i, 10, 12, 4, 1, Color("7a4a2a"))
	F.box(i, 6, 5, 12, 2, Color("1d3f5c"))
	F.box(i, 8, 1, 8, 5, Color("1d3f5c"))
	F.px(i, 10, 3, Color("f4e6c0"))
	F.px(i, 13, 3, Color("f4e6c0"))
	return F.rim(i)
