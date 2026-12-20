extends Node2D
# Кинжал героя и стрела лучника.

var main
var vel := Vector2.ZERO
var damage := 1
var friendly := false
var life := 2.5


func _ready() -> void:
	add_to_group("transient")
	z_index = 6


func _physics_process(delta: float) -> void:
	position += vel * delta
	life -= delta
	if life <= 0.0 or main.is_blocked(position):
		queue_free()
		return
	if friendly:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.position.distance_to(position) < e.radius + 6.0:
				e.hurt(damage, vel.normalized())
				queue_free()
				return
	else:
		var pl = main.player
		if is_instance_valid(pl) and pl.position.distance_to(position) < 18.0:
			pl.take_damage(damage)
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var c := Color("f3e3b0") if friendly else Color("c0392b")
	var n := vel.normalized()
	draw_line(-n * 12.0, n * 8.0, c, 4.0)
	draw_circle(n * 8.0, 3.5, c.lightened(0.3))
