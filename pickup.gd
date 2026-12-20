extends Node2D
# Монета или сердце, выпавшие из врага.

var main
var kind := "coin"
var t := 0.0


func _ready() -> void:
	add_to_group("transient")
	z_index = 3


func _physics_process(delta: float) -> void:
	t += delta
	var pl = main.player
	if not is_instance_valid(pl) or not pl.alive:
		return
	var d: float = pl.position.distance_to(position)
	if kind == "heart" and pl.hp >= pl.max_hp:
		return
	if (d < 120.0 or main.doors_open) and t > 0.3:
		position += (pl.position - position).normalized() * 340.0 * delta
	if d < 20.0 and t > 0.3:
		if kind == "coin":
			main.coins_run += 1
		else:
			pl.heal(1)
		queue_free()
	queue_redraw()


func _draw() -> void:
	if kind == "coin":
		draw_circle(Vector2.ZERO, 6.0, Color("e0b000"))
		draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 12, Color("8a6a00"), 1.5)
	else:
		var red := Color("d9342b")
		draw_circle(Vector2(-4, -2), 5.0, red)
		draw_circle(Vector2(4, -2), 5.0, red)
		draw_colored_polygon(PackedVector2Array([Vector2(-8.5, 0), Vector2(8.5, 0), Vector2(0, 11)]), red)
