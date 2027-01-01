extends RefCounted
# Записанная музыка (ost/) и плавные переходы. Что должно звучать по смыслу, по-прежнему решает game._music_want;
# здесь это превращается в дорожку и переливается из одной в другую, без обрывов и без скачков.
# Районы, чайхана, праздник, дворец и финал играют свои прежние пьесы из music.gd.
const Mus := preload("res://music.gd")
const DIR := "res://ost/"

# громкость в дБ: записи ровные между собой (около −21), боевые темы на 2 дБ громче
const VOL := {"bazaar": -9.0, "roofs": -10.0, "home": -10.0, "deep": -10.0, "chase": -8.0,
	"changer": -7.0, "duel": -7.0, "buran": -7.0, "stars": -7.0, "zulmat": -7.0,
	"fight_alley": -10.0, "fight_guards": -9.0, "fight_boss": -9.0}
const HALLS := {"bazaar": "changer", "registan": "duel", "slums": "buran", "observatory": "stars", "palace": "zulmat"}
const FIGHTS := ["chase", "changer", "duel", "buran", "stars", "zulmat", "fight_alley", "fight_guards", "fight_boss"]

const IN_FIGHT := 0.9        # за столько секунд вступает бой
const OUT_FIGHT := 4.0       # и за столько уходит
const EASE := 2.6            # обычная смена места или времени суток
const SETTLE := 1.2          # спокойная музыка меняется, только если новое место держится столько секунд

var main: AudioStreamPlayer
var other: AudioStreamPlayer
var cur := ""                # дорожка, что звучит или вступает
var old := ""                # та, что уходит
var gain := 0.0              # 0..1 у новой и у уходящей
var old_gain := 0.0
var fade := EASE
var wait := 0.0
var asked := ""
var seen_mode := ""
var places := {}             # дорожка -> где остановилась: спокойная музыка продолжается, а не начинается заново


func setup(first: AudioStreamPlayer) -> void:
	main = first
	other = AudioStreamPlayer.new()
	other.bus = first.bus
	first.get_parent().add_child(other)


static func stream(name: String) -> AudioStream:
	if not VOL.has(name):
		return Mus.get_stream(name)
	var s: AudioStreamOggVorbis = load(DIR + name + ".ogg")
	s.loop = true
	return s


# какая дорожка отвечает пьесе, которую просит игра
func track(g, want: String) -> String:
	if want in ["", "mus_title", "mus_end"]:
		return want
	if g.mode != "lair" and g.houses.on and not g.Bosses.F.is_empty() and g.Bosses.F.get("over", "") == "":
		return HALLS.get(g.Bosses.F.get("key", ""), "fight_boss")
	if want == "mus_lair":
		return "home"
	var under: bool = g.lvl != null and g.lvl.key == "deep"
	if want == "mus_chase":
		var near := 0
		var boss := ""
		for e in g.enemies:
			if not e.dead and not g._is_civ(e) and e.state == "chase" and not e.far:
				near += 1
				if e.job.get("boss", false):
					boss = "duel" if e.job.get("kind", "") in ["calf", "dev"] else "fight_boss"
		if boss != "":
			return boss
		# начатую тему погони не меняем на соседнюю: только толпа стражи добавляет напора
		if cur in ["fight_alley", "fight_guards"] or cur == "chase" and (near < 3 or under):
			return cur
		if under:
			return "fight_alley"
		return "fight_guards" if near >= 3 else "chase"
	if under and want in ["mus_day", "mus_night"]:
		return "deep"
	if want == "mus_night" or want.ends_with("_n"):
		return "roofs"
	if want in ["mus_day", "mus_at_bazaar"]:
		return "bazaar"
	return want


func _loud(g, name: String) -> float:
	return VOL[name] if VOL.has(name) else g._mus_loud(name)


func update(g, want: String, dt: float) -> void:
	var next := track(g, want)
	if next != asked:
		asked = next
		wait = 0.0
	wait += dt
	var moved: bool = g.mode != seen_mode
	seen_mode = g.mode
	# в бой и из меню переключаемся сразу, спокойные места сперва должны устояться
	var sure: bool = next in FIGHTS or cur == "" or next == "" or moved or wait >= SETTLE
	if next != cur and sure and (next == "" or VOL.has(next) or next == "mus_title" or g.mus_ready and Mus.ready(next)):
		_switch(next)
	gain = move_toward(gain, 1.0 if cur != "" else 0.0, dt / fade)
	old_gain = move_toward(old_gain, 0.0, dt / fade)
	if cur != "":
		main.volume_db = _loud(g, cur) + linear_to_db(maxf(sin(gain * PI / 2.0), 0.0001))
	if old != "":
		other.volume_db = _loud(g, old) + linear_to_db(maxf(sin(old_gain * PI / 2.0), 0.0001))
		if old_gain <= 0.0:
			_keep(old, other)
			other.stop()
			old = ""


func _keep(name: String, p: AudioStreamPlayer) -> void:
	if p.playing and not name in FIGHTS:
		places[name] = p.get_playback_position()


func _switch(next: String) -> void:
	fade = IN_FIGHT if next in FIGHTS else (OUT_FIGHT if cur in FIGHTS else EASE)
	# вернулись, пока прежняя ещё не стихла: переливаем обратно с того же места
	var back := next != "" and next == old
	if not back:
		if old != "":
			_keep(old, other)
		other.stop()
	var was := main
	main = other
	other = was
	var was_gain := gain
	gain = old_gain if back else 0.0
	old_gain = was_gain
	old = cur
	cur = next
	if cur != "" and not back:
		main.stream = stream(cur)
		main.volume_db = -60.0
		main.play(0.0 if cur in FIGHTS else places.get(cur, 0.0))
