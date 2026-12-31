extends RefCounted
# Рисунок и имя своего оружия у друга (31.12). В позе и на вещах едет только отпечаток карточки (svoe_card.gd).
# Встретили незнакомый — просим карточку раз в три секунды, пока не придёт. Берём только то, что просили, и только целое.
const Card := preload("res://svoe_card.gd")
const AGAIN := 3.0
const TRIES := 6
var net
var left := {}            # отпечаток -> сколько раз ещё просить
var gave := 0.0           # не чаще десяти ответов в секунду
var t := 0.0


func _init(n) -> void:
	net = n


func tick(_g, dt: float) -> void:
	t += dt
	gave = maxf(0.0, gave - dt * 10.0)
	for key: String in Card.lost:
		if t - float(Card.lost[key]) < AGAIN and float(Card.lost[key]) >= 0.0 or int(left.get(key, TRIES)) <= 0:
			continue
		Card.lost[key] = t
		left[key] = int(left.get(key, TRIES)) - 1
		var p = net.Pen.new(net.Msg.CARD)
		p.s.put_u8(0)
		p.text(key)
		net.say(p)


func on_card(g, l) -> bool:
	var how: int = l.u8()
	var key: String = l.text(10)
	if how > 1 or not Card.is_key(key):
		return false
	if how == 0:
		if not l.done():
			return false
		if Card.book.has(key) and gave < 10.0:
			gave += 1.0
			var c: Dictionary = Card.book[key]
			var p = net.Pen.new(net.Msg.CARD)
			p.s.put_u8(1)
			p.text(key)
			p.text(c["n"])
			p.text(c["k"])
			for part in ["p", "d"]:
				var raw: PackedByteArray = String(c[part]).to_ascii_buffer()
				p.s.put_u16(raw.size())
				p.s.put_data(raw)
			net.say(p)
		return true
	var got := {"n": l.text(Card.NAME), "k": l.text(8)}
	for part in ["p", "d"]:
		got[part] = l.long(4000)
	if not l.done():
		return false
	if not Card.lost.has(key):
		return true            # не просили: не берём, но и не ссоримся, письмо могло прийти дважды
	if not Card.add(got, key):
		return false
	for q in g.props:      # вещь на земле уже подписана прежним именем
		if q.get("bag_kind", "") == "weapon" and g.Svoe.card(q["bag_item"]) == key:
			q["label"] = g.Svoe.name_of(g, q["wid"], q["bag_item"])
	return true
