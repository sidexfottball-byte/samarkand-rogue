extends CanvasLayer

const FILM := "user://prologue-44adfe32.ogv"
const DIGEST := "44adfe32e9d151c32f4b2430a2fcaaafd95beb2d810646dbd23508fa40135309"
const LENGTH := 36.0
var player: VideoStreamPlayer
var hint: Label
var age := 0.0
var paused_audio: Array[AudioStreamPlayer] = []
var last_position := 0.0
var stalled := 0.0

# VideoStreamTheora читает непрерывный файл. Части .res входят и в экспорт Godot.
func prepare() -> bool:
	if FileAccess.file_exists(FILM) and FileAccess.get_sha256(FILM) == DIGEST:
		return true
	var tmp := FILM + ".tmp"
	var output := FileAccess.open(tmp, FileAccess.WRITE)
	if output == null: return false
	for i in 4:
		var path := "res://cinema/prologue_%02d.res" % i
		if not ResourceLoader.exists(path): break
		var part := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if part == null or not part.has_meta("bytes"): break
		if not output.store_buffer(part.get_meta("bytes")): break
	output.close()
	var dir := DirAccess.open("user://")
	if FileAccess.get_sha256(tmp) == DIGEST and dir.rename(tmp, FILM) == OK:
		return true
	dir.remove(tmp)
	return false

func start(game) -> bool:
	if not prepare(): return false
	var stream := VideoStreamTheora.new()
	stream.file = FILM
	layer = 100
	game.add_child(self)
	var background := ColorRect.new()
	background.color = Color.BLACK
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player = VideoStreamPlayer.new()
	player.expand = true
	player.bus = "Music"
	player.stream = stream
	player.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(player)
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.play()
	if not player.is_playing(): return false
	for node in game.get_children():
		if node is AudioStreamPlayer and node.playing and not node.stream_paused:
			node.stream_paused = true
			paused_audio.append(node)
	hint = Label.new()
	add_child(hint)
	hint.text = "Esc  ·  Пропустить"
	hint.add_theme_font_size_override("font_size", 15)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position -= Vector2(26, 16)
	return true

func tick(dt: float) -> bool:
	age += dt
	hint.modulate.a = 0.85 * (1.0 - smoothstep(2.5, 3.2, age))
	var pos := player.stream_position
	stalled = stalled + dt if is_equal_approx(pos, last_position) else 0.0
	last_position = maxf(last_position, pos)
	return player.is_playing() and stalled < 4.0 and last_position < LENGTH

func close():
	player.stop()
	for node in paused_audio:
		if is_instance_valid(node): node.stream_paused = false
	hide()
	queue_free()
