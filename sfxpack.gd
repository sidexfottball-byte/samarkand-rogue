extends RefCounted
# Записанные шаги, клинки и погода (audio/, собирает tools/sounds/pack.py). Заменяют одноимённые звуки из sounds/;
# где и как громко звучать, по-прежнему решают sounds/list.gd и ears.gd.
# Грязь, лужи, песок, листья, наст и слякоть подменяют обычный шаг по погоде у вора под ногами.
const COUNT := {"step_stone": 3, "step_dirt": 3, "step_wood": 3, "step_rug": 3, "step_grass": 13, "step_snow": 6,
	"step_puddle": 6, "step_mud": 6, "step_sand": 8, "step_leaves": 8, "step_crust": 12, "step_slush": 11,
	"clash": 10, "block": 5, "thunder": 3, "lp_rain": 1, "lp_wind": 1}

static var wet := false
static var snowy := false
static var night := false
static var sandy := false
static var autumn := false
static var _cache := {}


# под крышей и внизу погоды нет
static func look(g) -> void:
	var out: bool = g.lvl != null and g.lvl.key != "deep" and not g.houses.on and g.air.outside(g, g.hero.pos)
	wet = out and g.air.wet > 0.35
	snowy = out and g.air.snowy
	night = not g._is_day()
	sandy = out and g.air.sand > 0.3
	autumn = out and g.season() == 2


static func swap(name: String) -> String:
	if not name.begins_with("step_"):
		return name
	if name == "step_snow":
		return "step_slush" if wet else ("step_crust" if night else name)
	if name in ["step_stone", "step_dirt"]:
		if wet:
			return "step_mud" if name == "step_dirt" else "step_puddle"
		if sandy:
			return "step_sand"
	if autumn and name in ["step_dirt", "step_grass"]:
		return "step_leaves"
	return name


static func has(name: String) -> bool:
	return COUNT.has(name)


static func takes(name: String) -> Array:
	if not _cache.has(name):
		var list := []
		for k in COUNT[name]:
			var st: AudioStreamOggVorbis = load("res://audio/%s_%d.ogg" % [name, k + 1])
			st.loop = name.begins_with("lp_")
			list.append(st)
		_cache[name] = list
	return _cache[name]
