extends SceneTree
# Сохранить музыку игры в WAV-файлы (послушать вне игры):
# godot --headless --script res://tools/music_render.gd -- --out=/tmp/mus
const Mus := preload("res://music.gd")


func _init() -> void:
	var out := "/tmp/mus"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var all: Array = Mus.NAMES.duplicate()
	for k in Mus.TUNES:
		all.append_array(["mus_at_" + k, "mus_at_" + k + "_n"])
	for n in all:
		var t0 := Time.get_ticks_msec()
		var w: AudioStreamWAV = Mus.get_stream(n)
		w.save_to_wav(out + "/" + n + ".wav")
		print("MUS %s %.1f s, built in %d ms" % [n, float(w.data.size() / 2) / float(Mus.RATE), Time.get_ticks_msec() - t0])
	quit()
