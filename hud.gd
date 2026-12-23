extends Node2D
# Слой интерфейса: рисуется поверх игры, содержимое задаёт main.gd.

var main


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if main:
		main.draw_hud(self)
		if main.Opt.v["count"]:
			main._ink(self, ThemeDB.fallback_font, Vector2(0, 714), "%d" % Engine.get_frames_per_second(), HORIZONTAL_ALIGNMENT_RIGHT, 1270.0, 14, Color("9be8a0"))
