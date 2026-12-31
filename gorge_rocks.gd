extends RefCounted
# Из чего сделано ущелье дэва (gorge.gd): скалы, пол, небо, туман, лампады, краски следа и искр. Всё строится кодом.
const TALL := 19.0
static var _made := {}


static func _shader(code: String) -> Shader:
	if not _made.has(code):
		var s := Shader.new()
		s.code = code
		_made[code] = s
	return _made[code]


static func _paint(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(code)
	return m


static func build(stage: Node, hall: Rect2i, floor_tex: Texture2D) -> Dictionary:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2a1a30")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a78b0")
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color("5a3a48")
	env.fog_density = 0.028
	env.fog_sky_affect = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("a8b8ff")
	moon.light_energy = 0.55
	moon.rotation_degrees = Vector3(-58, 35, 0)
	stage.add_child(moon)
	var o := Vector3(hall.position.x, 0, hall.position.y)
	var w := float(hall.size.x)
	var d := float(hall.size.y)
	# пол
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	fl.mesh = pm
	fl.position = o + Vector3(w, 0, d) * 0.5
	var fm := _paint("shader_type spatial;\nrender_mode diffuse_lambert, specular_disabled;\nuniform sampler2D pic : source_color, filter_nearest;\nvoid fragment(){ vec3 c = texture(pic, UV).rgb; float hot = smoothstep(0.12, 0.4, c.r - max(c.g, c.b) * 1.25); ALBEDO = c * vec3(1.25, 1.1, 1.05); EMISSION = c * hot * 1.5; }")
	fm.set_shader_parameter("pic", floor_tex)
	fl.material_override = fm
	stage.add_child(fl)
	# камень вокруг зала: когда вор у стены, камера отъезжает за край, и там не должно быть пустоты
	var skirt := MeshInstance3D.new()
	var sm := PlaneMesh.new()
	sm.size = Vector2(w, d) + Vector2(30, 30)
	skirt.mesh = sm
	skirt.position = fl.position + Vector3(0, -0.04, 0)
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = Color("4a2e38")
	dirt.roughness = 1.0
	skirt.material_override = dirt
	stage.add_child(skirt)
	var rock := _rock()
	var rays: Array = []
	var up := Node3D.new()      # всё высокое: при спуске камеры растёт из пола (gorge.gd)
	stage.add_child(up)
	# четыре скалы лицом внутрь: снаружи их не видно, и камера за стеной не слепнет
	_cliff(up, o, Vector3(w, 0, 0), Vector3(0, 0, -1), rock, 1)
	_cliff(up, o + Vector3(w, 0, 0), Vector3(0, 0, d), Vector3(1, 0, 0), rock, 2)
	_cliff(up, o + Vector3(w, 0, d), Vector3(-w, 0, 0), Vector3(0, 0, 1), rock, 3)
	_cliff(up, o + Vector3(0, 0, d), Vector3(0, 0, -d), Vector3(-1, 0, 0), rock, 4)
	# огни у стен: зал длинный, иначе дальний край тонет
	for q in [[0.12, 0.04], [0.5, 0.04], [0.88, 0.04], [0.3, 0.96], [0.7, 0.96]]:
		var l := OmniLight3D.new()
		l.light_color = Color("ff9a4a")
		l.light_energy = 2.6
		l.omni_range = 11.0
		l.position = o + Vector3(w * q[0], 2.6, d * q[1])
		stage.add_child(l)
	# лучи сверху, из щели
	for q in [[0.32, 0.45, 2.6], [0.55, 0.3, 1.7], [0.74, 0.6, 2.2]]:
		var n := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = q[2] * 0.45
		cy.bottom_radius = q[2]
		cy.height = TALL
		cy.cap_top = false
		cy.cap_bottom = false
		cy.radial_segments = 16
		n.mesh = cy
		n.position = o + Vector3(w * q[0], TALL * 0.5 - 0.5, d * q[1])
		n.rotation_degrees = Vector3(0, 0, 9)
		n.material_override = _paint("shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nuniform float a = 1.0;\nvoid fragment(){ float e = pow(abs(dot(NORMAL, VIEW)), 2.5); ALBEDO = vec3(1.0, 0.82, 0.55); ALPHA = a * e * 0.10 * smoothstep(1.0, 0.45, UV.y) ; }")
		rays.append(n.material_override)
		up.add_child(n)
	_embers(stage, o, w, d)
	return {"grow": up, "air": env, "rays": rays}


# стены вокруг зала, как их рисует вид сверху: видны, пока камера не опустилась
static func plan(stage: Node, tex: Texture2D, size: Vector2) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	n.mesh = pm
	n.position = Vector3(size.x * 0.5, -0.02, size.y * 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(n)
	return n


# слоистый камень: крупные точки, рыжие и сизые пласты
static var stone: StandardMaterial3D = null


# скалы ближе этого тают точками: у стены камера стоит за ней, и камень закрывал бы бой
static func melt(near: float) -> void:
	if stone != null:
		stone.distance_fade_min_distance = near
		stone.distance_fade_max_distance = near + 2.5


static func _rock() -> StandardMaterial3D:
	if not _made.has("rock"):
		var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for y in 64:
			for x in 64:
				var v := 0.86 + rng.randf_range(-0.10, 0.10)
				if (y + (x / 9 * 5) % 7) % 16 < 2:
					v *= 0.72
				if (x + (y / 16 * 23) % 31) % 32 < 1:
					v *= 0.75
				im.set_pixel(x, y, Color(v, v, v))
		_made["rock"] = ImageTexture.create_from_image(im)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _made["rock"]
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	stone = m
	melt(1.5)
	return m


static func _cliff(stage: Node, from: Vector3, along: Vector3, out: Vector3, mat: Material, sd: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 40 + sd
	noise.frequency = 0.16
	noise.fractal_octaves = 3
	var long := along.length()
	var way := along / long
	var nx := int(long / 0.9)
	var ny := int(TALL / 0.95)
	var pts := []
	for y in ny + 1:
		var row := []
		for x in nx + 1:
			var u := long * x / nx
			var up := TALL * y / ny
			var n := noise.get_noise_2d(u * 2.2, up * 1.1)
			var ledge := floorf(up / 3.4) * 0.55                  # уступы
			var bulge := maxf(0.0, n + 0.25) * 2.6 + ledge
			if y == 0:
				bulge = 0.0
			var edge := minf(u, long - u)
			bulge = minf(bulge, edge * 1.2) if y > 0 else 0.0      # в углах стены сходятся
			row.append(from + way * u + out * (0.25 + bulge) + Vector3(0, up + (noise.get_noise_2d(u * 5.0, 90.0) * 2.4 if y == ny else 0.0), 0))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var bands := [Color("6a4038"), Color("8a5a44"), Color("5a4458"), Color("7a4c3c"), Color("4c3c54"), Color("946a4c")]
	for y in ny:
		for x in nx:
			var up := TALL * y / ny
			var col: Color = bands[int(up / 1.9 + noise.get_noise_2d(x * 3.0, 7.0) * 0.8 + 6.0) % bands.size()]
			col = col.darkened(clampf(0.25 - up * 0.02, 0.0, 0.3)) if y < 2 else col
			for k in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				st.set_color(col)
				st.set_uv(Vector2((x + k[0]) * 0.9, -(y + k[1]) * 0.95) * 0.42)
				st.add_vertex(pts[y + k[1]][x + k[0]])
	st.generate_normals()
	var mesh := st.commit()
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	stage.add_child(n)


# ---------- картинка, что стоит на полу ----------

static func card(tex: Texture2D, part: Rect2, soft: bool) -> ShaderMaterial:
	var m := _paint("shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled%s;\nuniform sampler2D pic : source_color, filter_nearest;\nuniform vec4 part;\nuniform float lay = 0.0;\nuniform float size = 1.0;\nuniform float lift = 0.0;\nvoid vertex(){ vec3 r = INV_VIEW_MATRIX[0].xyz; vec3 up = normalize(mix(vec3(0.0,1.0,0.0), INV_VIEW_MATRIX[1].xyz, lay)); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(r * size, 0.0), vec4(up * size, 0.0), vec4(normalize(cross(r, up)), 0.0), MODEL_MATRIX[3] + vec4(INV_VIEW_MATRIX[2].xyz * lift, 0.0)); }\nvoid fragment(){ vec4 c = texture(pic, part.xy + UV * part.zw); ALBEDO = c.rgb; %s }" % [", depth_draw_opaque" if soft else "", "ALPHA = c.a;" if soft else "ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.45;"])
	m.set_shader_parameter("pic", tex)
	m.set_shader_parameter("part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
	return m


# ---------- золотой след ----------

# полумесяц радиусом 1 перед собой: UV.x вдоль взмаха, UV.y от тупья к лезвию
static func blade() -> ArrayMesh:
	if not _made.has("blade"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 28
		for i in n:
			var q := []
			for k in 2:
				var u := float(i + k) / n
				var a := lerpf(-1.75, 1.75, u)
				var thick := 0.62 * sin(PI * clampf(u * 0.9 + 0.08, 0.0, 1.0))
				q.append([Vector3(cos(a), 0, sin(a)) * (1.0 - thick), Vector2(u, 0)])
				q.append([Vector3(cos(a), 0, sin(a)), Vector2(u, 1)])
			for j in [0, 1, 3, 0, 3, 2]:
				st.set_uv(q[j][1])
				st.add_vertex(q[j][0])
		_made["blade"] = st.commit()
	return _made["blade"]


static func gold() -> ShaderMaterial:
	return _paint("shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;\nuniform float p = 0.0;\nfloat h(vec2 v){ return fract(sin(dot(v, vec2(12.9, 78.2))) * 43758.5); }\nvoid fragment(){ float head = min(p * 3.2, 1.15); float d = head - UV.x; float body = step(0.0, d) * exp(-d * 1.3); float rag = h(floor(vec2(UV.x * 46.0, UV.y * 7.0))); float burn = smoothstep(p * 1.5 - 0.45, p * 1.5 - 0.2, rag * 0.55 + UV.y * 0.6); vec3 c = mix(vec3(0.85, 0.32, 0.06), vec3(1.0, 0.72, 0.2), UV.y); c = mix(c, vec3(1.0, 0.97, 0.8), smoothstep(0.72, 0.95, UV.y)); ALBEDO = c * 1.25; ALPHA = body * burn * smoothstep(0.0, 0.5, UV.y) * (1.0 - p * p); }")


# ---------- искры, пыль, туман ----------

# у самой камеры тает: иначе искра в пол-экрана
static func _near(m: BaseMaterial3D, from: float, to: float) -> void:
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = from
	m.distance_fade_max_distance = to

static func sparks(stage: Node, bright: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.075, 0.075) if bright else Vector2(0.34, 0.34)
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if bright:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_near(m, 1.5, 3.5)
	p.material_override = m
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.75 if bright else 0.9
	p.direction = Vector3.UP
	p.spread = 85.0 if bright else 88.0
	p.gravity = Vector3(0, -9.0, 0) if bright else Vector3(0, 0.6, 0)
	p.damping_min = 0.5 if bright else 5.0
	p.damping_max = 1.5 if bright else 8.0
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0.15) if bright else Vector2(1, 1.5))
	c.max_value = 2.0
	p.scale_amount_curve = c
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1.0 if bright else 0.5))
	gr.set_color(1, Color(1, 0.6, 0.4, 0.0) if bright else Color(1, 1, 1, 0.0))
	p.color_ramp = gr
	stage.add_child(p)
	return p


static func _embers(stage: Node, o: Vector3, w: float, d: float) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color("ffb050")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_near(m, 2.5, 5.0)
	p.material_override = m
	p.amount = 90
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(w * 0.5, 2.0, d * 0.5)
	p.position = o + Vector3(w * 0.5, 2.0, d * 0.5)
	p.direction = Vector3(0.3, 1, 0)
	p.spread = 40.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.9
	stage.add_child(p)


static func fog(stage: Node, hall: Rect2i) -> Array:
	var out := []
	if not _made.has("fog"):
		var n := FastNoiseLite.new()
		n.frequency = 0.035
		n.fractal_octaves = 3
		var im := Image.create(96, 48, false, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 96:
				var v := Vector2((x - 47.5) / 48.0, (y - 23.5) / 24.0)
				im.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - v.length(), 0.0, 1.0) * clampf(0.65 + n.get_noise_2d(x, y * 2.0), 0.0, 1.0)))
		_made["fog"] = ImageTexture.create_from_image(im)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 16:
		var c := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(8, 13), rng.randf_range(1.8, 3.2))
		c.mesh = q
		var m := StandardMaterial3D.new()
		m.albedo_texture = _made["fog"]
		m.albedo_color = Color(0.72, 0.58, 0.66, 0.30)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		_near(m, 3.0, 8.0)
		c.material_override = m
		var home := Vector3(hall.position.x + rng.randf() * hall.size.x, rng.randf_range(0.7, 1.3), hall.position.y + rng.randf() * hall.size.y)
		c.position = home
		stage.add_child(c)
		out.append({"node": c, "home": home, "k": float(i) * 1.7})
	return out


static func disc() -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = Vector2(2, 2)
	return p


static func ring_paint() -> ShaderMaterial:
	return _paint("shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;\nuniform float a = 1.0;\nvoid fragment(){ float r = length(UV - 0.5) * 2.0; float k = smoothstep(0.62, 0.93, r) * (1.0 - smoothstep(0.93, 1.0, r)); ALBEDO = vec3(1.0, 0.66, 0.28); ALPHA = k * a; }")
