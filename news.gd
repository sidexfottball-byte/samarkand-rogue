extends RefCounted
# После побочного задания: что открылось и как этим пользоваться. Окошко не исчезает само, в отличие от строки внизу.
# Ждёт, пока вор освободится; не показанное помнит сохранение: g.story["news"]. Проверка: tools/cart_test.gd
const Talk := preload("res://talk.gd")


# id сценки -> [кто говорит, портрет, что говорит]
static func words(g, id: String) -> Array:
	var rmb: String = g.Opt.key_name(g.Opt.code("throw"))
	var use: String = g.Opt.key_name(g.Opt.code("interact"))
	var build: String = g.Opt.key_name(g.Opt.code("build"))
	match id:
		"kuznya":
			return ["Мастер Равшан", "smith", "Крюк твой! Наведи мышь на железное кольцо на стене и держи %s: взлетишь наверх. Кольца есть на стенах города и в ущелье Сиаб. А у меня теперь можно купить медь и железо для наковальни." % rmb]
		"karvon":
			return ["Караванщик Сардор", "merchant", "Раз в три дня буду привозить в твою лавку редкую вещь. Она ляжет в запас: открой прилавок (%s), выстави её и назначь цену." % use]
		"kishlak":
			return ["Садовник Умид", "citizen2", "Теперь на твоих грядках всё растёт вдвое быстрее. Грядку ставят клавишей %s, нужны дерево и глина. Подойди к ней и жми %s: посадить, полить, собрать. Семена меняются кнопкой %s." % [build, use, rmb]]
		"gilam":
			return ["Мехри", "trader_w", "Раз в день к тебе зайдёт богатый покупатель и возьмёт самую дорогую вещь. Держи на прилавке что-нибудь ценное, но больше двух обычных цен не проси."]
		"mozaika":
			return ["Уста Камол", "elder", "Изразцы на прилавке прибавили твоей лавке славы. Чем больше славы, тем чаще заходят покупатели."]
		"kitob":
			return ["Смотритель", "merchant", "Тайный ход теперь твой: в логове у выхода жми %s, и выйдешь прямо в квартале мастеров." % g.Opt.key_name(g.Opt.code("cover"))]
	return []


# сценка кончилась (tale.gd)
static func after(g, id: String) -> void:
	if not g.Guides.wanted(g) or words(g, id).is_empty():
		return
	if not g.story.get("news") is Array:
		g.story["news"] = []
	if not id in g.story["news"]:
		g.story["news"].append(id)
		g._save()


static func tick(g) -> void:
	var list = g.story.get("news")
	if not list is Array or list.is_empty() or not g.Guides.wanted(g) or g.foreign or g.net.swapped:
		return
	if Talk.on != null or g.pause.open != "" or g.scene != null or not g.Stage.on.is_empty() or not g.mode in ["play", "lair"] or not g.smithy.work.is_empty():
		return
	if g.mode == "play" and g.enemies.any(func(e): return not e.dead and e.state == "chase" and e.pos.distance_to(g.hero.pos) < 900.0):
		return
	var w := words(g, str(list.pop_front()))
	if not w.is_empty():
		Talk.open(g, null, w[0], w[1], w[2], [{"t": "Понял", "act": func(): return ""}])
	g._save()
