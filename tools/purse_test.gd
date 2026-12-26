extends RefCounted
# Деньги одни дома и на улице, днём и ночью; пропасть может только добытое. --scn --district=city --only=purse_test
const City := preload("res://tools/city_test.gd")


static func run(g) -> String:
	City.g = g
	City.bad = []
	var ok := City._say
	g.save_path = "user://purse_test.json"
	City._fresh("home")
	for q in [[1500, true], [1500, false], [40, false], [0, true]]:
		g.bank = q[0]
		g.hero.coins = 0
		g.clock = 300.0 if q[1] else g.NIGHT_START + 10.0
		g.daytime = q[1]
		g.dest = "home"
		g._new_run()
		ok.call("на улице столько же %s" % [q], g._means() == q[0] and g.bank == q[0] and g.hero.coins == 0, [g.hero.coins, g.bank])
	# платит из дома, а сперва тем, что при себе
	g.bank = 650
	g._new_run()
	g.hero.coins = 30
	ok.call("всего вместе", g._means() == 680)
	g._pay(100)
	ok.call("30 своих и 70 из дома", g.hero.coins == 0 and g.bank == 580, [g.hero.coins, g.bank])
	# вернулся с добычей
	g.hero.coins = 20
	g.mode = "play"
	g.enemies.clear()
	g.go_home()
	ok.call("дома 600 и премия за чистый выход", g.bank == 606 and g.mode in ["lair", "win"], [g.bank, g.mode])
	return "purse ok=%s bad=%s" % [str(City.bad.is_empty()), str(City.bad)]
