extends RefCounted
# Где вор продаёт: только у себя в лавке. Торговцы и прохожие краденого не берут, зверей и редкости тоже продаёт лавка.
# Пока лавки нет, добыча лежит дома и ждёт. Первая лавка дешёвая: лоток под навесом на той же земле, что продаёт маклер.
# Лоток это участок с lot["stall"], уровень 0. Стены и дверь ставит строитель (estate.gd, постройка «shop»).
const Shop := preload("res://shop.gd")
const Way := preload("res://way.gd")
const FULL := 2000                # столько вещей ждёт дома
const SETUP := [["counter", 11, 11], ["till", 12, 9], ["sign", 10, 14], ["crate", 17, 9]]
const NEED := "Сначала построй лавку"

static var wait: Array = []       # добыча без лавки: товары, как на складе shop.gd
static var led = null             # город, где стрелка к лотку уже показана


static func Y():
	return load("res://yard.gd")


static func fresh() -> void:
	wait = []
	led = null


static func restore(d) -> void:
	wait = Shop._goods(d).slice(0, FULL)


# сколько стоит лоток: четверть цены земли, в бедных кварталах 150
static func cost(cell: String) -> int:
	return roundi(Y().cost(cell) / 40.0) * 10


# во сколько ценится участок при переезде
static func worth(lot: Dictionary) -> int:
	return cost(lot["cell"]) if lot.get("stall", false) else Y().cost(lot["cell"])


static func cheapest() -> int:
	return Y().PRICE.keys().map(func(c): return cost(c)).min()


# лавка, через которую продаём; пусто — продавать негде
static func shop(g) -> Dictionary:
	return Shop.any(g)


static func refuse(g) -> void:
	var t := "%s. Лоток стоит от %d монет: ищи дверь с вывеской «Продаётся»." % [NEED, cheapest()]
	if g.Lavka.locked(g):
		t = "Своей лавки пока нет: добыча подождёт дома. Салим на Базаре про лавки всё знает."
	if g.mode == "lair":
		g._lair_say(t)
	else:
		g._say(t, 5.0)
	g._sfx("latch", null, -4.0)


# деньги за проданное ложатся в кассу лавки
static func earn(g, lot: Dictionary, what: String, sum: int) -> void:
	var s: Dictionary = lot["shop"]
	s["till"] = int(s["till"]) + sum
	s["earned"] = int(s["earned"]) + sum
	s["sold"] = int(s["sold"]) + 1
	s["week"] = int(s["week"]) + sum
	s["due_from"] = int(s.get("due_from", 0)) + sum
	Shop.note(g, lot, "продано: %s, %d" % [what.to_lower(), sum])
	g.Goals.Kin.count(g, "sold")


# ---------- добыча дома ----------

# пришёл с дела: вещи в лавку, а без неё ждут дома. Монеты за них сразу не дают
static func home(g) -> void:
	Shop.take_bag(g)
	var n := 0
	while not g.hero.bag.is_empty() and wait.size() < FULL:
		wait.append(Shop.from_bag(g, g.hero.bag.pop_front()))
		n += 1
	if n > 0 and shop(g).is_empty():
		g.scribe_news = (g.scribe_news + " " if g.scribe_news != "" else "") + "Дома ждут продажи вещей: %d. Продать их можно только в своей лавке%s." % [wait.size(), "" if g.Lavka.locked(g) else ", лоток стоит от %d монет" % cheapest()]
	flush(g)


# лавка появилась или освободилось место: всё, что ждало, едет туда
static func flush(g) -> int:
	var lot := shop(g)
	if lot.is_empty() or wait.is_empty():
		return 0
	var n: int = mini(wait.size(), maxi(0, Shop.FULL - lot["shop"]["goods"].size()))
	for x in wait.slice(0, n):
		Shop.add(lot, x)
	wait = wait.slice(n)
	Shop.settle(lot)
	return n


# накопил на лоток, а продавать негде: стрелка ведёт к ближайшей земле. Один раз за выход
static func lead(g) -> void:
	if led == g.town or g.town == null or g.Lavka.locked(g):
		return
	led = g.town
	if wait.is_empty() or not Way.pin.is_empty() or not Y().own(g).is_empty() or Y().have(g, "coins") < cheapest():
		return
	Way.pin = {"key": "stall", "name": "Место под лоток", "at": g.Supply.home(g)}


# ---------- лоток ----------

static func set_up(lot: Dictionary) -> Dictionary:
	lot["stall"] = true
	lot["lvl"] = 0
	for q in SETUP:
		lot["blocks"][Y().key(Vector2i(q[1], q[2]))] = [q[0], int(Y().B.LIST[q[0]]["hp"])]
	return lot
