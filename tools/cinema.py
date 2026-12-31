#!/usr/bin/env python3
# Ролик игры: готовый .ogv режется на части cinema/ИМЯ_NN.res (prologue.gd склеивает их у игрока).
# python3 tools/cinema.py prologue ролик.ogv ПУТЬ_К_GODOT      печатает строку для FILMS
# Как сжимать: рисовать кадры без потерь, потом один раз
#   ffmpeg -i кадры.mkv -vf "scale=in_range=full:out_range=tv:out_color_matrix=bt601,format=yuv444p" -r 60 -c:v libtheora -qscale:v 6 -g 256 ролик.ogv
# yuv444p: цвет не теряется, для пикселей это главное. Сжатый mp4 исходником не брать: потери складываются, пиксели мылятся.
import sys, os, glob, hashlib, subprocess, tempfile
name, film, godot = sys.argv[1:4]
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
data = open(film, "rb").read(); PART = 4200000
for old in glob.glob(os.path.join(root, "cinema", name + "_*.res")): os.remove(old)
code = '''extends SceneTree
func _init():
	var f := FileAccess.open("%s", FileAccess.READ)
	var i := 0
	while f.get_position() < f.get_length():
		var r := Resource.new()
		r.set_meta("bytes", f.get_buffer(%d))
		ResourceSaver.save(r, "res://cinema/%s_%%02d.res" %% i)
		i += 1
	print("parts ", i)
	quit()
''' % (os.path.abspath(film), PART, name)
with tempfile.NamedTemporaryFile("w", suffix=".gd", delete=False) as t: t.write(code)
print(subprocess.run([godot, "--headless", "--path", root, "-s", t.name], capture_output=True, text=True).stdout.strip().splitlines()[-1]); os.remove(t.name)
n = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", film], capture_output=True, text=True).stdout)
print('"%s": {"duration":%.1f, "parts":%d, "sha":"%s"},' % (name, n - .1, -(-len(data) // PART), hashlib.sha256(data).hexdigest()))
