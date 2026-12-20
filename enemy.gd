extends CharacterBody2D
# Враги базара: стражник (ближний бой), лучник и начальник стражи (босс).

var main
var kind := "guard"
var hp := 4
var max_hp := 4
var speed := 120.0
var radius := 14.0
var hit_cd := 0.0
var shoot_cd := 1.2
var knock := Vector2.ZERO
var flash := 0.0
var phase := "walk"
var phase_t := 2.0
var charge_dir := Vector2.RIGHT
var summoned := false
var spawn_t := 0.5


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("transient")
	collision_layer = 4
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	z_index = 4
	match kind:
		"guard":
			hp = 4
			speed = 125.0
			radius = 14.0
		"archer":
			hp = 3
			speed = 105.0
			radius = 13.0
		"boss":
			hp = 30
			speed = 95.0
			radius = 26.0
	max_hp = hp
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = radius - 2.0
	cs.shape = sh
	add_child(cs)


func _physics_process(delta: float) -> void:
	var pl = main.player
	if not is_instance_valid(pl):
		return
	spawn_t = maxf(0.0, spawn_t - delta)
	flash = maxf(0.0, flash - delta)
	hit_cd = maxf(0.0, hit_cd - delta)
	knock = knock.move_toward(Vector2.ZERO, 900.0 * delta)
	if spawn_t > 0.0 or not pl.alive:
		velocity = Vector2.ZERO
		queue_redraw()
		return

	var to: Vector2 = pl.position - position
	var d := to.length()
	var dir := to.normalized() if d > 0.01 else Vector2.ZERO
	var move := Vector2.ZERO

	match kind:
		"guard":
			move = dir * speed
			_contact(pl, d, 1)
		"archer":
			if d > 360.0:
				move = dir * speed
			elif d < 230.0:
				move = -dir * speed * 0.9
			else:
				move = dir.orthogonal() * speed * 0.5
			shoot_cd -= delta
			if shoot_cd <= 0.0 and d < 620.0:
				shoot_cd = 1.9
				main.spawn_projectile(position + dir * 18.0, dir * 320.0, 1, false)
		"boss":
			move = _boss(delta, pl, d, dir)

	velocity = move + knock
	move_and_slide()
	queue_redraw()


func _boss(delta: float, pl, d: float, dir: Vector2) -> Vector2:
	var move := Vector2.ZERO
	phase_t -= delta
	if phase == "walk":
		move = dir * speed
		_contact(pl, d, 1)
		if phase_t <= 0.0:
			phase = "windup"
			phase_t = 0.7
	elif phase == "windup":
		charge_dir = dir
		if phase_t <= 0.0:
			phase = "charge"
			phase_t = 0.55
	else:
		move = charge_dir * 560.0
		_contact(pl, d, 2)
		if phase_t <= 0.0:
			phase = "walk"
			phase_t = 2.2
	if not summoned and hp <= max_hp / 2:
		summoned = true
		main.spawn_enemy("guard", position + Vector2(-90, -40))
		main.spawn_enemy("guard", position + Vector2(-90, 40))
		main.show_message("Начальник стражи зовёт подмогу!")
	return move


func _contact(pl, d: float, dmg: int) -> void:
	if hit_cd <= 0.0 and d < radius + 16.0:
		pl.take_damage(dmg)
		hit_cd = 0.9


func hurt(dmg: int, dir: Vector2) -> void:
	hp -= dmg
	flash = 0.12
	knock = dir * (320.0 if kind != "boss" else 90.0)
	if hp <= 0:
		remove_from_group("enemies")
		remove_from_group("transient")
		main.on_enemy_died(self)
		queue_free()


func _draw() -> void:
	var a := 1.0
	if spawn_t > 0.0:
		a = 0.35 + 0.65 * (1.0 - spawn_t / 0.5)
	var body := Color("8b3a2b")
	var head := Color("e8d9b5")
	match kind:
		"archer":
			body = Color("3d6b3a")
			head = Color("d6c28a")
		"boss":
			body = Color("3b2a5a")
			head = Color("d9a441")
	if flash > 0.0:
		body = Color.WHITE
	body.a = a
	head.a = a
	draw_circle(Vector2(0, 4), radius + 1.0, Color(0, 0, 0, 0.25 * a))
	draw_circle(Vector2.ZERO, radius, body)
	draw_circle(Vector2(0, -radius * 0.25), radius * 0.62, head)
	if kind == "archer":
		draw_arc(Vector2(radius * 0.8, 0), radius * 0.8, -1.2, 1.2, 10, Color("5a3a1a"), 2.5)
	if kind == "boss":
		draw_arc(Vector2.ZERO, radius + 4.0, 0.0, TAU, 28, Color("d9a441"), 3.0)
		if phase == "windup":
			draw_arc(Vector2.ZERO, radius + 12.0, 0.0, TAU, 28, Color(1, 0.2, 0.1, 0.9), 4.0)
			draw_line(Vector2.ZERO, charge_dir * 240.0, Color(1, 0.2, 0.1, 0.35), 3.0)
	if hp < max_hp:
		var w := radius * 2.0
		draw_rect(Rect2(-w * 0.5, -radius - 12.0, w, 4.0), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w * 0.5, -radius - 12.0, w * float(hp) / float(max_hp), 4.0), Color("e74c3c"))
