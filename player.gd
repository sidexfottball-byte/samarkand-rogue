extends CharacterBody2D
# Герой: вор в бирюзовой куртке. Удар, кинжал, рывок.

signal died

var main
var max_hp := 6
var hp := 6
var damage := 2
var speed := 260.0
var facing := Vector2.RIGHT
var attack_cd := 0.0
var throw_cd := 0.0
var swing_t := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.RIGHT
var invuln := 0.0
var alive := true
var god := false

# Управление ботом для автоматических проверок (--autotest).
var bot := false
var bot_move := Vector2.ZERO
var bot_aim := Vector2.RIGHT
var bot_attack := false
var bot_throw := false
var bot_dash := false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 13.0
	cs.shape = sh
	add_child(cs)
	add_to_group("player")
	z_index = 5


func _physics_process(delta: float) -> void:
	if not alive:
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	throw_cd = maxf(0.0, throw_cd - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	swing_t = maxf(0.0, swing_t - delta)
	invuln = maxf(0.0, invuln - delta)

	var move: Vector2 = bot_move if bot else Input.get_vector("left", "right", "up", "down")
	var aim: Vector2 = bot_aim if bot else (get_global_mouse_position() - global_position)
	if aim.length() > 4.0:
		facing = aim.normalized()

	var want_dash: bool = bot_dash if bot else Input.is_action_just_pressed("dash")
	if dash_t > 0.0:
		dash_t -= delta
		velocity = dash_dir * 760.0
	else:
		velocity = move * speed
		if want_dash and dash_cd <= 0.0:
			dash_dir = move.normalized() if move != Vector2.ZERO else facing
			dash_t = 0.16
			dash_cd = 0.8
			invuln = maxf(invuln, 0.24)
	move_and_slide()

	var want_attack: bool = bot_attack if bot else Input.is_action_pressed("attack")
	var want_throw: bool = bot_throw if bot else Input.is_action_pressed("throw")
	if want_attack and attack_cd <= 0.0 and dash_t <= 0.0:
		_attack()
	if want_throw and throw_cd <= 0.0:
		_throw()
	queue_redraw()


func _attack() -> void:
	attack_cd = 0.34
	swing_t = 0.14
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = e.position - position
		var d := to.length()
		if d <= 84.0 + e.radius:
			var ang := absf(facing.angle_to(to))
			if ang <= 1.05 or d < 30.0:
				e.hurt(damage, to.normalized())


func _throw() -> void:
	throw_cd = 0.55
	main.spawn_projectile(position + facing * 18.0, facing * 640.0, 1, true)


func take_damage(n: int) -> void:
	if not alive or invuln > 0.0:
		return
	if god:
		invuln = 0.5
		return
	hp -= n
	invuln = 0.8
	if hp <= 0:
		hp = 0
		alive = false
		died.emit()


func heal(n: int) -> void:
	hp = mini(max_hp, hp + n)


func _draw() -> void:
	var blink := invuln > 0.0 and int(invuln * 20.0) % 2 == 0
	var body := Color("1f8a8a")
	if blink:
		body = body.lightened(0.6)
	draw_circle(Vector2(0, 4), 15.0, Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, 14.0, body)
	draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, Color("0e4f55"), 2.0)
	draw_rect(Rect2(-14, -2, 28, 5), Color("d9a441"))
	draw_circle(facing * 4.0, 8.5, Color("2a1b14"))
	draw_circle(facing * 7.0, 4.0, Color("c98f62"))
	if dash_t > 0.0:
		draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 20, Color(1, 1, 1, 0.5), 2.0)
	if swing_t > 0.0:
		var a := facing.angle()
		draw_arc(Vector2.ZERO, 70.0, a - 1.05, a + 1.05, 18, Color(1, 1, 1, swing_t / 0.14), 7.0)
