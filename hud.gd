extends Node2D
# Слой интерфейса: рисуется поверх игры, содержимое задаёт main.gd.

var main


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if main:
		main.draw_hud(self)
