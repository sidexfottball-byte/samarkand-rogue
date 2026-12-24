extends RefCounted
# Удар по вору: края экрана вспыхивают красным и гаснут за полсекунды. Сильнее с той стороны, откуда били.
# Настройка «Вспышки» действует и здесь: слабые — вполсилы, нет — ничего.
const LONG := 0.55
static var t := 0.0
static var side := Vector2.ZERO
static var rect: ColorRect = null


static func hit(g, from: Vector2) -> void:
	t = LONG
	var to: Vector2 = from - g.hero.pos
	side = to.normalized() if to.length() > 4.0 else Vector2.ZERO


static func power() -> float:
	return pow(clampf(t / LONG, 0.0, 1.0), 1.4)


static func screen(g) -> void:
	if rect == null or not is_instance_valid(rect):
		rect = ColorRect.new()
		rect.size = Vector2(1280, 720)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.z_index = 57
		var m := ShaderMaterial.new()
		m.shader = load("res://pain.gdshader")
		rect.material = m
		rect.visible = false
		g.add_child.call_deferred(rect)
	if g.mode != "play":
		t = 0.0
	t = maxf(0.0, t - minf(0.1, g.get_process_delta_time()))
	var k: float = power() * float(g.Opt.v["flash"])
	rect.visible = k > 0.01
	if rect.visible:
		var m: ShaderMaterial = rect.material
		m.set_shader_parameter("k", k)
		m.set_shader_parameter("side", side)
		m.set_shader_parameter("deep", 1.0 if g.hero.hp <= 1 else 0.0)
