extends CanvasLayer

const FILMS := {
	"prologue": {"duration":67.0, "parts":17, "sha":"097bfdc86facc2418ee070a1242cc3a02107ce8631cdc3fba713a93dcfa2b599"},
}
var story_id: String
var duration: float
var movie_path: String
var player: VideoStreamPlayer
var hint: Label
var age := 0.0
var paused_audio: Array[AudioStreamPlayer] = []
var last_position := 0.0
var stalled := 0.0
var win: Window
var was_scale := 0

# VideoStreamTheora читает непрерывный файл. Части .res входят и в экспорт Godot.
func prepare() -> bool:
	var data: Dictionary = FILMS[story_id]
	duration = data.duration
	var digest: String = data.sha
	movie_path = "user://%s-%s.ogv" % [story_id, digest.left(8)]
	if FileAccess.file_exists(movie_path) and FileAccess.get_sha256(movie_path) == digest:
		return true
	var tmp := movie_path + ".tmp"
	var output := FileAccess.open(tmp, FileAccess.WRITE)
	if output == null: return false
	for i in int(data.parts):
		var path := "res://cinema/%s_%02d.res" % [story_id, i]
		if not ResourceLoader.exists(path): break
		var part := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if part == null or not part.has_meta("bytes"): break
		if not output.store_buffer(part.get_meta("bytes")): break
	output.close()
	var dir := DirAccess.open("user://")
	if FileAccess.get_sha256(tmp) == digest and dir.rename(tmp, movie_path) == OK:
		for old in dir.get_files():      # прошлая сборка ролика больше не нужна
			if old.begins_with(story_id + "-") and old.ends_with(".ogv") and "user://" + old != movie_path:
				dir.remove(old)
		return true
	dir.remove(tmp)
	return false

func start(game, id: String) -> bool:
	story_id = id
	if not prepare(): return false
	var stream := VideoStreamTheora.new()
	stream.file = movie_path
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
	player.material = _crisp()
	add_child(player)
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win = game.get_window()      # «Чёткость» выключена: игра рисуется в 1280x720 и тянется. Ролику это ни к чему, он и так готовая картинка
	if win != null:
		was_scale = win.content_scale_mode
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	player.play()
	if not player.is_playing():
		if win != null: win.content_scale_mode = was_scale as Window.ContentScaleMode
		return false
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

# на экране больше 1920 точка ролика остаётся точкой: сглажен только шов между соседними. Один к одному картинка не меняется
func _crisp() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type canvas_item;
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = UV * size;
	vec2 wide = max(fwidth(at), vec2(0.0001));
	vec2 seam = floor(at + 0.5);
	vec2 near = seam + clamp((at - seam) / wide, -0.5, 0.5);
	vec2 k = step(wide, vec2(0.999));
	COLOR = vec4(texture(TEXTURE, mix(at, near, k) / size).rgb, 1.0);
}"""
	return m

func tick(dt: float) -> bool:
	age += dt
	hint.modulate.a = 0.85 * (1.0 - smoothstep(2.5, 3.2, age))
	var pos := player.stream_position
	stalled = stalled + dt if is_equal_approx(pos, last_position) else 0.0
	last_position = maxf(last_position, pos)
	return player.is_playing() and stalled < 4.0 and last_position < duration

func close():
	player.stop()
	if win != null: win.content_scale_mode = was_scale as Window.ContentScaleMode
	for node in paused_audio:
		if is_instance_valid(node): node.stream_paused = false
	hide()
	queue_free()
