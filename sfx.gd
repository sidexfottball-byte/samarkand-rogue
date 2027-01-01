extends RefCounted
# Звуки игры: короткие файлы из sounds/. Их рисует код (tools/sounds/make.py), чужих записей нет.
# Таблица громкостей и вариантов — sounds/list.gd. Кто, где и когда звучит, решает ears.gd.

const LIST: Dictionary = preload("res://sounds/list.gd").LIST
const Pack := preload("res://sfxpack.gd")      # записанные шаги, клинки и погода вместо части этих звуков

# старые имена: если где-то остался прежний вызов, он не замолчит
const OLD := {"step": "step_stone", "hit": "hit_cut", "whoosh": "sw_blade", "draw": "dev_draw"}

static var NAMES: Array = LIST.keys()
static var _cache := {}              # имя -> варианты
static var _last := {}               # какой вариант звучал прошлым: подряд один и тот же не повторяем


static func takes(name: String) -> Array:
	if Pack.has(name):
		return Pack.takes(name)
	if not _cache.has(name):
		var n: int = LIST[name][0]
		var list := []
		for k in maxi(1, n):
			var st: AudioStreamOggVorbis = load("res://sounds/%s%s.ogg" % [name, "_%d" % (k + 1) if n > 1 else ""])
			if n == 0:
				st.loop = true
			list.append(st)
		_cache[name] = list
	return _cache[name]


static func pick(name: String) -> AudioStream:
	name = Pack.swap(name)
	var list := takes(name)
	var k := randi() % list.size()
	if list.size() > 1 and k == _last.get(name, -1):
		k = (k + 1) % list.size()
	_last[name] = k
	return list[k]
