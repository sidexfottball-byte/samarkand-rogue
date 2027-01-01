extends RefCounted
# Игра с другом по одному Wi-Fi. План и что дальше: docs/NET.md.
# Город живёт у хозяина (HOST), друг заходит гостем (GUEST). Каждый компьютер сам считает то, что рядом с его вором.
# Объект один на всю программу (static в game.gd): он переживает пересборку сцены, когда гость входит в чужой город.
# Всё, что пришло по сети, считаем чужим и непроверенным: длина, числа и границы проверяются в Letter и _on_*.
const Lanes := preload("res://lanes.gd")
const Lvl := preload("res://level.gd")
const TS := 48.0
const PROTO := 39              # поменялись письма: поднять, старые копии не войдут
static var port := 27431       # игра (ENet); проверки берут другие, чтобы идти рядом
static var seek_port := 27432  # «есть кто?» от друга
const RATE := 0.05             # своя поза уходит 20 раз в секунду
const LAG := 0.1               # друга рисуем с таким запасом: движение ровное, даже если письмо опоздало
const NAME_MAX := 14
const LETTER_MAX := 4096
const FLOOD := 300             # больше писем в секунду честная игра не шлёт
const BAD_MAX := 20
const LOADING := 40.0          # друг предупредил, что собирает город: столько его ждём
const QUIET := 8.0             # столько друг может молчать: дальше считаем, что его нет
enum {OFF, HOST, GUEST}
enum Msg {HELLO = 1, WELCOME, REFUSE, READY, POSE, PROP, THING, HOME, CELL, MEN, STRIKE, REACH, NOISE, SHOT, DEN, ASK, GIVE, RESCUE, ROOM, SPARK, YARD, LIFE, DEED, BOSS, ROPE, PAUSE, MOURN, UNDER, CARD}
enum Why {NONE, VERSION, BUSY, CLOSED}
enum Place {STREET, HOUSE, DEEP, LAIR, AWAY, JAIL}
const DIFFS := ["pickpocket", "shadow", "base"]
const WORN := ["", "chapan", "uniform", "lamellar", "leather", "mail", "heavy", "black", "spike", "mirror", "dev", "pocket", "felt", "postin"]
const DODGES := ["tumble", "sidestep", "retreat", "rush", "somersault", "wallflip", "landing", "wallrun", "wallup", "walloff", "plunge", "slide"]
# что делает друг: биты позы
enum Bit {MOVING = 1, SNEAK = 2, DEAD = 4, HIDDEN = 8, STEAL = 16, PICK = 32, DOPPI = 64, REVERSE = 128, SPIN = 256, FIRED = 512, LIE = 1024, FAINT = 2048, THROW = 4096, HURT = 8192, OWN = 16384, WANTED = 32768, BURNED = 65536, CROWD = 131072, TORCH = 262144, RIDE = 524288, MOVE_1 = 1048576, MOVE_2 = 2097152, MOVE_3 = 4194304}

var role := OFF
var wire: ENetConnection = null
var far: ENetPacketPeer = null     # друг, которого впустили (у гостя — хозяин)
var seek: PacketPeerUDP = null     # хозяин слушает вопросы, гость их задаёт
var token := 0
var found: Array = []              # гость: [{"id", "ip", "port", "name", "busy", "t"}]
var seek_t := 0.0
var my_id := 0
var answers := 0                   # сколько раз ответили за эту секунду
var second := 0.0
var patience := 0.0
var heard := 0                     # писем от друга за эту секунду
var bad := 0
var joined := false                # гость внутри чужого города
var there := false                 # друг уже ходит по городу
var welcome := {}
var friend_name := ""
var ghost = null                   # чужой вор: обычный Hero, ходит по точкам trail
var ghost_at := {}                 # place, home, worn
var trail: Array = []
var last_street := Vector2.ZERO
var send_t := 0.0
var swings := 0                    # счётчик своих ударов: друг увидит дугу
var ghost_swings := -1
var host_time := -1.0              # сколько прожил город хозяина, секунды
var news := ""                     # что сказать в главном меню после пересборки сцены
var pace := -1.0
var wait_t := 0.0
var quiet := 0.0
var knock := {}                    # кто подключился, но ещё не назвался: сколько ему ждать
var men = preload("res://net_men.gd").new(self)          # общая стража
var deep = preload("res://net_deep.gd").new(self)        # общее подземелье
var den = preload("res://net_den.gd").new(self)          # общее логово, сундук и зиндан
var yard = preload("res://net_yard.gd").new(self)        # дворы и лавки
var show = preload("res://net_show.gd").new(self)        # движения друга и вещи в его руках
var acts = preload("res://net_acts.gd").new(self)        # супер, выстрелы, пинок и боль друга
var cards = preload("res://net_card.gd").new(self)       # рисунок и имя своего оружия у друга
var life = preload("res://net_life.gd").new(self)        # люди в скандале, их слова, брошенное копьё, баня и мухи
var boss = preload("res://net_boss.gd").new(self)        # зал босса на двоих
var ropes = preload("res://net_ropes.gd").new(self)      # канаты между крышами
var me = null                      # свой вор, пока на его месте чужой
var swapped := false               # сейчас на месте своего вора стоит чужой
var world = preload("res://net_world.gd").new(self)      # общие вещи, дома и утро
var _ear: TCPServer = null
static var _map := 0


# Windows спрашивает про доступ к сети, когда программа первый раз начинает слушать порт.
# Слушаем несколько секунд при запуске: спросит сразу, а не посреди игры с другом
func ask_firewall(g) -> void:
	if _ear != null or OS.get_name() != "Windows" or DisplayServer.get_name() == "headless":
		return
	_ear = TCPServer.new()
	if _ear.listen(port) == OK:
		g.get_tree().create_timer(20.0).timeout.connect(_ear.stop)


# ---------- письма ----------

# читалка чужого письма: за край не выйдет, испорченное помечает
class Letter:
	var b: PackedByteArray
	var at := 0
	var ok := true

	func _init(data: PackedByteArray) -> void:
		b = data

	func _has(n: int) -> bool:
		if at + n > b.size():
			ok = false
			return false
		at += n
		return true

	func u8() -> int:
		return b[at - 1] if _has(1) else 0

	func u16() -> int:
		return b.decode_u16(at - 2) if _has(2) else 0

	func u32() -> int:
		return b.decode_u32(at - 4) if _has(4) else 0

	func u64() -> int:
		return b.decode_s64(at - 8) if _has(8) else 0

	# число в границах: не число и бесконечность — письмо испорчено
	func num(lo: float, hi: float) -> float:
		if not _has(4):
			return lo
		var x := b.decode_float(at - 4)
		if not is_finite(x) or x < lo or x > hi:
			ok = false
			return lo
		return x

	# короткое число: половина точности и половина места
	func half(lo: float, hi: float) -> float:
		if not _has(2):
			return lo
		var x := b.decode_half(at - 2)
		if not is_finite(x) or x < lo or x > hi:
			ok = false
			return lo
		return x

	func text(longest: int) -> String:
		var n := u8()
		if n > longest * 4 or not _has(n):
			ok = false
			return ""
		return b.slice(at - n, at).get_string_from_utf8()

	# длинная строка из простых знаков: рисунок оружия
	func long(longest: int) -> String:
		var n := u16()
		if n > longest or not _has(n):
			ok = false
			return ""
		return b.slice(at - n, at).get_string_from_ascii()

	func done() -> bool:
		return ok and at == b.size()


class Pen:
	var s := StreamPeerBuffer.new()

	func _init(kind: int) -> void:
		s.put_u8(kind)

	func text(t: String) -> void:
		var raw := t.to_utf8_buffer()
		s.put_u8(raw.size())
		s.put_data(raw)


# имя из чужих рук: только буквы, цифры, пробел и дефис
static func clean_name(t: String) -> String:
	var out := ""
	for ch in t:
		if out.length() < NAME_MAX and (ch == " " or ch == "-" or ch.to_upper() != ch.to_lower() or ch.is_valid_int()):
			out += ch
	out = out.strip_edges()
	return out if out != "" else "Друг"


# отпечаток карты: у обоих должен быть один и тот же город
static func map_mark(g) -> int:
	if _map == 0:
		var all := [Lanes.SIZE, Lanes.CELLS, Lanes.SHUT, Lanes.LANES, Lanes.ARCHES, Lanes.HOLES]
		for c in Lanes.CELLS:
			all.append(Lvl.map_of(c[0]))
		_map = var_to_str(all).hash() & 0xffffffff
	return (_map ^ preload("res://net_show.gd").mark(g)) & 0xffffffff


# сети-программы, что соединяют друзей из разных домов: первое число адреса и имя
const VPN := {25: "Hamachi", 26: "Radmin VPN", 100: "Tailscale"}
static var pretend: Array = []       # для проверок: свои адреса
static var _own: Array = []
static var _own_t := -9999


static func locals() -> Array:
	if not pretend.is_empty():
		return pretend
	if Time.get_ticks_msec() - _own_t > 2000:
		_own_t = Time.get_ticks_msec()
		_own = Array(IP.get_local_addresses())
	return _own


# чья это сеть: "Hamachi", "Radmin VPN" или "" для домашней
static func vpn(ip: String) -> String:
	var p := ip.trim_prefix("::ffff:").split(".")
	if p.size() != 4 or not VPN.has(int(p[0])) or int(p[0]) == 100 and (int(p[1]) < 64 or int(p[1]) > 127):
		return ""
	return VPN[int(p[0])]


# только домашняя сеть, этот же компьютер и Hamachi с Radmin VPN. Последние две — только если и у самого есть такой адрес:
# без программы это чужие адреса в большом интернете, отвечать им нельзя
static func near_ip(ip: String) -> bool:
	var p := ip.trim_prefix("::ffff:").split(".")
	if p.size() != 4:
		return false
	if vpn(ip) != "":
		return locals().any(func(q): return vpn(q) == vpn(ip))
	var a := int(p[0])
	var b := int(p[1])
	return a in [10, 127] or a == 192 and b == 168 or a == 172 and b >= 16 and b <= 31 or a == 169 and b == 254


# ---------- открыть, найти, зайти, закрыть ----------

func open_city() -> String:
	close()
	wire = ENetConnection.new()
	# второе место нужно, чтобы вежливо отказать третьему
	if wire.create_host_bound("0.0.0.0", port, 2, 3) != OK:
		close()
		return "Не вышло: город уже открыт в другой копии игры."
	seek = PacketPeerUDP.new()
	if seek.bind(seek_port, "0.0.0.0") != OK:
		close()
		return "Не вышло: порт занят другой программой."
	role = HOST
	my_id = randi() | 1
	return ""


func look_around() -> void:
	close()
	found = []
	seek_t = 0.0
	token = randi() | 1
	seek = PacketPeerUDP.new()
	seek.bind(0, "0.0.0.0")
	seek.set_broadcast_enabled(true)


func join(ip: String, at: int, nm: String) -> void:
	close()
	wire = ENetConnection.new()
	if not near_ip(ip) or wire.create_host(1, 3) != OK:
		_lost("Не вышло подключиться.")
		return
	far = wire.connect_to_host(ip, at, 3)
	role = GUEST
	wait_t = 8.0
	friend_name = nm


func close() -> void:
	if wire != null:
		for p in wire.get_peers():
			if p.is_active():          # пропавшего без вести уже сбросили
				p.peer_disconnect_now()
		wire.flush()
		wire.destroy()
	if seek != null:
		seek.close()
	wire = null
	seek = null
	knock = {}
	role = OFF
	joined = false
	host_time = -1.0
	_forget_friend()


func _forget_friend() -> void:
	far = null
	there = false
	ghost = null
	ghost_at = {}
	trail = []
	quiet = 0.0
	ghost_swings = -1
	friend_name = ""
	bad = 0
	world.drop()
	men.drop()
	den.drop()
	deep.drop()
	yard.drop()
	life.drop()
	boss.drop()


func guest() -> bool:
	return role == GUEST and joined


# письмо, которое обязано дойти
func say(p: Pen) -> void:
	if far != null and there:
		far.send(0, p.s.data_array, ENetPacketPeer.FLAG_RELIABLE)


# точка вора на улице: и когда он в доме или под землёй
func street_pos(g) -> Vector2:
	if g.houses.on:
		return g.houses.run["at"]
	if not g.deep.run.is_empty():
		return g.deep.run["pos"]
	return g.hero.pos


func with_friend() -> bool:
	return there and ghost != null


# связь кончилась. Гость вернётся в главное меню, хозяин играет дальше
func _lost(text: String) -> void:
	news = text
	close()


# ---------- каждый кадр ----------

func tick(g, dt: float) -> void:
	if role == OFF and seek == null:
		_tell(g)
		return
	second += dt
	if second >= 1.0:
		second = 0.0
		answers = 0
		heard = 0
	if role == HOST:
		_answer_seekers(g)
		for p in knock.keys():
			knock[p] -= dt
			if knock[p] <= 0.0:        # молчит: место нужно другу
				knock.erase(p)
				p.reset()
		if far != null and not there:
			wait_t -= dt
			if wait_t <= 0.0:          # постучался и пропал: место освобождаем
				far.peer_disconnect_now()
				_forget_friend()
	elif role == OFF:
		_seek(g, dt)
	deep.note_ride(g)
	if there and men.arena(g):
		men.strikes(g)        # свои удары прошлого кадра: раньше, чем их затрёт присланное
	var was_in := joined
	if wire != null:
		_listen(g)
	if role == HOST and g.menu.page == "ask" and g.menu.ask.get("city", there) != there:
		g.menu.ask["city"] = there
		g.menu.ask["text"] = _city_text()
	if role == GUEST and not joined:
		wait_t -= dt
		if wait_t <= 0.0:
			_lost("Город не отвечает. Проверь, что вы в одном Wi-Fi или в одной сети Hamachi, и что Windows пускает игру в сеть.")
	if was_in and role == OFF:
		g._restart({})        # чужого города больше нет: своя игра читается заново
		return
	if not there:
		boss.widow(g)
		deep.widow(g)
		_tell(g)
		return
	quiet += minf(dt, 0.25)
	if quiet > QUIET + patience:
		_vanished(g)
		return
	send_t -= dt
	if send_t <= 0.0:
		send_t = RATE
		far.send(1, pose(g), 0)
	_move_ghost(g, dt)
	world.tick(g, dt)
	cards.tick(g, dt)
	deep.tick(g)
	men.tick(g, dt)
	den.tick(g, dt)
	yard.tick(g, dt)
	life.tick(g, dt)
	boss.tick(g, dt)
	if far == null:
		return
	if guest():
		_follow_time(g)
	_tell(g)


func _tell(g) -> void:
	if news == "" or g.menu.waiting:
		return
	if g.mode in ["play", "lair"]:
		if g.mode == "lair":
			g._lair_say(news)
		else:
			g._say(news, 6.0)
		news = ""
	elif g.mode == "title":
		g.menu.question("ИГРА С ДРУГОМ", news, [["ПОНЯТНО", Callable()]])
		news = ""


# ---------- список игр ----------

func _question() -> PackedByteArray:
	var p := Pen.new(63)                    # «?»
	p.s.put_u32(0x4b524d53)
	p.s.put_u16(PROTO)
	p.s.put_u32(token)
	var pad := PackedByteArray()
	pad.resize(64)
	p.s.put_data(pad)   # вопрос не короче ответа: через нас не усилить чужой поток
	return p.s.data_array


func _answer_seekers(g) -> void:
	for k in 16:
		if seek.get_available_packet_count() <= 0:
			return
		var l := Letter.new(seek.get_packet())
		var ip := seek.get_packet_ip()
		var back := seek.get_packet_port()
		if l.b.size() != 75 or not near_ip(ip) or answers >= 20 or l.u8() != 63 or l.u32() != 0x4b524d53:
			continue
		l.u16()              # чужую версию тоже покажем в списке: при входе скажем, что она другая
		answers += 1
		var p := Pen.new(33)                # «!»
		p.s.put_u32(l.u32())
		p.s.put_u32(my_id)
		p.s.put_u16(port)
		p.s.put_u8(1 if far != null else 0)
		p.text(clean_name(g.hero_name))
		seek.set_dest_address(ip, back)
		seek.put_packet(p.s.data_array)


func _seek(g, dt: float) -> void:
	seek_t -= dt
	if seek_t <= 0.0:
		seek_t = 1.0
		var to := {"255.255.255.255": true, "127.0.0.1": true}
		for ip: String in locals():
			if near_ip(ip) and not ip.begins_with("127."):
				if vpn(ip) in ["Hamachi", "Radmin VPN"]:
					to[ip.get_slice(".", 0) + ".255.255.255"] = true      # у них одна сеть на всё первое число
				to[ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2) + ".255"] = true
		for ip in to:
			seek.set_dest_address(ip, seek_port)
			seek.put_packet(_question())
	for k in 32:
		if seek.get_available_packet_count() <= 0:
			break
		var l := Letter.new(seek.get_packet())
		var ip := seek.get_packet_ip()
		if l.b.size() > 80 or not near_ip(ip) or l.u8() != 33 or l.u32() != token:
			continue
		var it := {"id": l.u32(), "ip": ip, "port": l.u16(), "busy": l.u8() != 0, "name": clean_name(l.text(NAME_MAX)), "t": 3.5}
		if not l.done():
			continue
		var known := found.filter(func(f): return f["id"] == it["id"])
		if known.is_empty():
			if found.size() < 5:
				found.append(it)
		else:
			known[0]["t"] = 3.5
			known[0]["busy"] = it["busy"]
	for f in found:
		f["t"] -= dt
	found = found.filter(func(f): return f["t"] > 0.0)
	if g.menu.page == "ask" and g.menu.ask.has("live"):
		_show_found(g)


# ---------- связь ----------

func _listen(g) -> void:
	for k in 128:
		if wire == null:
			return
		var ev := wire.service(0)
		var peer: ENetPacketPeer = ev[1]
		match int(ev[0]):
			ENetConnection.EVENT_CONNECT:
				# город у гостя собирается несколько секунд, и всё это время он молчит
				peer.set_timeout(32, 25000, 40000)
				peer.throttle_configure(5000, 32, 0)      # после рывка (загрузка картинок) ENet сам выбрасывает часть поз: пинок друга пропадал целиком
				if role == HOST:
					if not near_ip(peer.get_remote_address()):
						peer.peer_disconnect_now()
					else:
						knock[peer] = 5.0
				else:
					var p := Pen.new(Msg.HELLO)
					p.s.put_u16(PROTO)
					p.s.put_u32(map_mark(g))
					p.text(clean_name(g.hero_name))
					peer.send(0, p.s.data_array, ENetPacketPeer.FLAG_RELIABLE)
			ENetConnection.EVENT_DISCONNECT:
				knock.erase(peer)
				if peer != far:
					continue
				if role == HOST:
					_gone_friend()
				else:
					_lost({Why.VERSION: "У вас разные версии игры. Обновите обе.", Why.BUSY: "В этом городе уже двое."}.get(int(ev[2]), "Связь с городом пропала." if joined else "Не вышло зайти в город."))
				return
			ENetConnection.EVENT_RECEIVE:
				_read(g, peer, peer.get_packet())
			_:
				return


func _gone_friend() -> void:
	if there:
		news = "%s ушёл из города." % friend_name
	_forget_friend()


# компьютер друга выключили или Wi-Fi пропал: прощального письма не будет
func _vanished(g) -> void:
	far.reset()
	if role == HOST:
		_gone_friend()
		return
	_lost("Связь с городом пропала.")
	g._restart({})


func _read(g, peer: ENetPacketPeer, data: PackedByteArray) -> void:
	heard += 1
	if peer == far:
		quiet = 0.0
		patience = 0.0
	if data.size() > LETTER_MAX or heard > FLOOD:
		_blame(peer, BAD_MAX)
		return
	var l := Letter.new(data)
	var kind := l.u8()
	var good := false
	if role == HOST and kind == Msg.HELLO and peer != far:
		good = _on_hello(g, peer, l)
	elif peer == far:
		match kind:
			Msg.WELCOME:
				good = role == GUEST and not joined and _on_welcome(g, l)
			Msg.READY:
				good = role == HOST and not there and l.done()
				if good:
					there = true
					world.catch_up(g)
					men.catch_up(g)
					ropes.catch_up(g)
					peer.set_timeout(32, 25000, 40000)
					news = "%s пришёл в город." % friend_name
			Msg.POSE:
				good = there and _on_pose(g, l)
			Msg.PROP:
				good = there and world.on_prop(g, l)
			Msg.THING:
				good = there and world.on_thing(g, l)
			Msg.HOME:
				good = there and world.on_home(g, l)
			Msg.CELL:
				good = there and world.on_cell(g, l)
			Msg.MEN:
				good = there and men.on_men(g, l)
			Msg.STRIKE:
				good = there and men.on_strike(g, l)
			Msg.REACH:
				good = there and men.on_reach(g, l)
			Msg.NOISE:
				good = there and men.on_noise(g, l)
			Msg.SHOT:
				good = there and men.on_shot(g, l)
			Msg.DEN:
				good = there and den.on_den(g, l)
			Msg.ASK:
				good = there and den.on_ask(g, l)
			Msg.GIVE:
				good = there and den.on_give(g, l)
			Msg.ROOM:
				good = there and deep.on_room(g, l)
			Msg.SPARK:
				good = there and deep.on_spark(g, l)
			Msg.DEED:
				good = there and acts.on_deed(g, l)
			Msg.RESCUE:
				good = there and den.on_rescue(g, l)
			Msg.YARD:
				good = there and yard.on_yard(g, l)
			Msg.LIFE:
				good = there and life.on_life(g, l)
			Msg.BOSS:
				good = there and boss.on_boss(g, l)
			Msg.ROPE:
				good = there and ropes.on_rope(g, l)
			Msg.MOURN:
				good = there and world.on_mourn(g, l)
			Msg.CARD:
				good = there and cards.on_card(g, l)
			Msg.UNDER:
				good = there and g.Under.heard(g, l)
			Msg.PAUSE:
				good = there and l.done()
				patience = LOADING
	if not good:
		_blame(peer, 1)


# испорченное письмо просто выбрасываем; если их много, связь рвём
func _blame(peer: ENetPacketPeer, n: int) -> void:
	bad += n
	if bad < BAD_MAX and peer == far:
		return
	peer.peer_disconnect()
	if peer == far and role == GUEST:
		_lost("Город прислал непонятное. Связь оборвана.")
	elif peer == far:
		_forget_friend()


func _on_hello(g, peer: ENetPacketPeer, l: Letter) -> bool:
	var proto := l.u16()
	var map := l.u32()
	var nm := clean_name(l.text(NAME_MAX))
	if proto != PROTO or map != map_mark(g):
		peer.peer_disconnect_later(Why.VERSION)
		return true
	if not l.done():
		return false
	if far != null:
		peer.peer_disconnect_later(Why.BUSY)
		return true
	_forget_friend()
	far = peer
	knock.erase(peer)
	wait_t = 60.0
	friend_name = nm
	world.pin(g)
	var p := Pen.new(Msg.WELCOME)
	p.s.put_u32(world.salt)
	for n in 16:
		p.s.put_u16(world.days[n])
	p.text(clean_name(g.hero_name))
	p.s.put_u16(g.day_n)
	p.s.put_float(g.clock)
	p.s.put_u8(maxi(0, DIFFS.find(g.difficulty)))
	p.s.put_u16(mini(g.runs, 65535))
	p.s.put_u32(clampi(int(g.guests.get(nm, 0)), 0, 100000))      # что осталось в кошельке с прошлого раза
	p.s.put_u16(clampi(g.bounty.gold, 0, g.bounty.TOP))      # чьё лицо на плакатах: город хозяина, и награда его
	var seen: Array = g.story["seen"].slice(0, 80)
	p.s.put_u8(seen.size())
	for id in seen:
		p.text(String(id).left(24))
	world.write_mourn(g, p)
	p.s.put_u8(g.Seasons.shift)
	peer.send(0, p.s.data_array, ENetPacketPeer.FLAG_RELIABLE)
	return true


func _on_welcome(g, l: Letter) -> bool:
	var salt := l.u32()
	var days := []
	for n in 16:
		days.append(l.u16())
	var w := {"salt": salt, "days": days, "host": clean_name(l.text(NAME_MAX)), "day": l.u16(), "clock": l.num(0.0, g.CYCLE), "diff": DIFFS[mini(l.u8(), DIFFS.size() - 1)], "runs": l.u16(), "purse": l.u32(), "bounty": l.u16(), "seen": [], "name": clean_name(g.hero_name)}
	var known: Array = g.STORY_SCENES.keys() + g.Dress.SETS.values().map(func(q): return q.get("old", "")).filter(func(q): return q != "")      # и старые сцены: по ним наряды
	for k in l.u8():
		var id := l.text(24)
		if not l.ok:
			return false
		if id in known:
			w["seen"].append(id)
	w["mourn"] = world.read_mourn(l)
	w["year"] = l.u8() % g.Seasons.YEAR
	if not l.done():
		return false
	welcome = w
	friend_name = w["host"]
	joined = true
	g.menu.page = ""
	g._restart({})
	return true


# ---------- гость в чужом городе ----------

# вместо своего сохранения: чистый вор и время хозяина
func dress(g) -> void:
	g.foreign = true          # это состояние никогда не ляжет в сохранение гостя
	g.hero_name = welcome["name"]
	g.day_n = maxi(1, welcome["day"])
	g.Seasons.shift = int(welcome.get("year", 0))
	g.clock = fposmod(welcome["clock"], g.CYCLE)
	g.difficulty = welcome["diff"]
	g.runs = welcome["runs"]
	g.own_purse = clampi(welcome["purse"], 0, 100000)
	g.bounty.gold = clampi(welcome["bounty"], 0, g.bounty.TOP)
	g.story["seen"] = welcome["seen"]
	g.Mourn.restore(null)
	g.Mourn.unpack(welcome["mourn"][0], welcome["mourn"][1])
	g.tutor.done = true
	g.tutor.schooled = true
	g.garden_day = g.day_n
	g.dest = "home"
	g.city_on = true
	g.start_lair = false
	host_time = _life(g)
	world.salt = welcome["salt"]
	world.days = welcome["days"].duplicate()
	world.pinned = true


func arrived(g) -> void:
	there = true
	far.set_timeout(32, 25000, 40000)
	far.send(0, Pen.new(Msg.READY).s.data_array, ENetPacketPeer.FLAG_RELIABLE)
	g._say("Ты в городе вора по имени %s. Своя игра ждёт дома нетронутой." % friend_name, 7.0)


# сейчас надолго замолчу: город собирается несколько секунд
func hush() -> void:
	if not there:
		return
	say(Pen.new(Msg.PAUSE))
	wire.flush()


static func _life(g) -> float:
	return g.day_n * g.CYCLE + g.clock


# сутки ведёт хозяин. На улице ход времени идёт через _tick_clock (люди расходятся по домам), дома просто ставим
func _follow_time(g) -> void:
	if host_time >= 0.0 and (g.mode != "play" or host_time - _life(g) > 5.0):
		g.day_n = int(host_time / g.CYCLE)
		g.clock = fposmod(host_time, g.CYCLE)


func clock_step(g, dt: float) -> float:
	if not guest() or host_time < 0.0:
		return dt
	return clampf(host_time - _life(g), 0.0, 5.0)


# ---------- поза ----------

func _where(g) -> int:
	if g.mode == "lair":
		return Place.LAIR if g.jail == null else Place.JAIL
	if not g.mode in ["play", "dead", "win"] or g.school.active or g.streets.place != "street":
		return Place.AWAY
	if g.lvl.key == "deep":
		return Place.DEEP
	if g.houses.on:
		return Place.HOUSE
	return Place.STREET if g.town != null else Place.AWAY


func _home(g) -> int:
	if g.lvl != null and g.lvl.key == "deep":
		return deep.floor_of(g)
	return String(g.houses.home["id"]).hash() & 0xffffffff if g.houses.on else 0


func pose(g) -> PackedByteArray:
	var h = g.hero
	var p := Pen.new(Msg.POSE)
	var place := _where(g)
	var at: Vector2 = g.den.pos if place == Place.LAIR else h.pos      # дома вор ходит по логову, а не по карте
	p.s.put_u8(place)
	p.s.put_u32(_home(g))
	p.s.put_u16(g.day_n)
	p.s.put_float(g.clock)
	p.s.put_float(at.x)
	p.s.put_float(at.y)
	p.s.put_float(wrapf(g.den.face.angle() if place == Place.LAIR else h.face, -PI, PI))
	var step: Vector2 = h.step_dir.limit_length(20.0)
	p.s.put_float(step.x)
	p.s.put_float(step.y)
	p.s.put_u8(int(g.den.gait if place == Place.LAIR else h.gait) % 12)
	var bits := 0
	for it in [[g.den.motion.length() > 0.0 if place == Place.LAIR else h.moving, Bit.MOVING], [h.sneaking, Bit.SNEAK], [h.dead, Bit.DEAD], [h.hide != null, Bit.HIDDEN], [h.steal != null, Bit.STEAL],
			[h.pick != null, Bit.PICK], [g._wearing("doppi"), Bit.DOPPI], [h.reverse_cut, Bit.REVERSE], [h.spin, Bit.SPIN], [h.fired, Bit.FIRED],
			[h.cover_t > 0.0, Bit.LIE], [h.faint_t > 0.0, Bit.FAINT], [h.throwing, Bit.THROW], [h.hurt_t > 0.0, Bit.HURT],
			[not g._stolen_active() and not g._blade_active(), Bit.OWN], [g.wanted, Bit.WANTED], [h.burned, Bit.BURNED], [h.crowd, Bit.CROWD], [h.torch == 2, Bit.TORCH], [h.ride != null and h.ride.has("golem"), Bit.RIDE]]:
		if it[0]:
			bits |= int(it[1])
	p.s.put_u32(bits | g.Combos.code(h) * Bit.MOVE_1)      # каким по счёту ударом серии бьёт
	p.s.put_u8(clampi(h.hp, 0, 99))
	p.s.put_u8(maxi(0, WORN.find("" if g.Bath.on or g.Robe.on != "" else String(g.worn["body"]))) | (g.Taken.KINDS.keys().find(g.dress.coat) if g.Taken.suit(g) != "" and not g.Bath.on and g.Robe.on == "" else maxi(0, g.Dress.SETS.keys().find("bath" if g.Bath.on else (g.Robe.on if g.Robe.on != "" else g.dress.on)))) << 4)      # одежда и наряд
	p.s.put_u8(g.WEAPONS.keys().find(g.Mettle.hand(g)))
	p.text(g.Mettle.look(g))      # своя сборка: друг видит её такой же
	p.text(g.Mettle.card(g))      # рисунок и имя: только отпечаток (net_card.gd)
	p.s.put_float(clampf(h.atk_t, 0.0, 5.0))
	p.s.put_float(clampf(h.atk_dur, 0.05, 5.0))
	p.s.put_u8(maxi(0, DODGES.find(h.dodge)))
	p.s.put_float(clampf(h.roll_t, 0.0, 5.0))
	p.s.put_float(clampf(h.dodge_duration, 0.05, 5.0))
	# полёт и бег по стене: высота, начало, стена
	var l: Dictionary = h.leap if h.roll_t > 0.0 else {}
	p.s.put_half(clampf(l.get("high", 0.0), 0.0, 400.0))
	p.s.put_half(clampf(l.get("drop", l.get("start", l.get("top", 0.0))), 0.0, 400.0))
	p.s.put_half((l.get("n", Vector2.RIGHT) as Vector2).angle())
	p.s.put_half((l.get("t", Vector2.RIGHT) as Vector2).angle())
	p.s.put_half(clampf(l.get("land", 0.0), 0.0, 400.0))
	p.s.put_half(clampf(l.get("k", 0.0), 0.0, 5.0))
	p.s.put_half(clampf(l.get("dist", 0.0), 0.0, 2000.0))
	p.s.put_u8(swings & 255)
	show.write(g, p.s)
	p.s.put_u8(runes_of(g) | (128 if g.Mask.on else 0))      # руны в его оружии: ими окрашены удары
	life.write(g, p.s)
	if bits & Bit.RIDE:
		deep.write_ride(p.s, h.ride)
	return p.s.data_array


static func runes_of(g) -> int:
	var b := 0
	for k in g.runes.ARMS.size():
		b |= 1 << k if int(g.hero.runes.get(g.runes.ARMS[k], 0)) > 0 else 0
	return b


func _on_pose(g, l: Letter) -> bool:
	var place := l.u8()
	var home := l.u32()
	var life := l.u16() * float(g.CYCLE) + l.num(0.0, g.CYCLE)
	var side := maxf(Lanes.SIZE.x, Lanes.SIZE.y) * TS
	var pos := Vector2(l.num(-side, side), l.num(-side, side))
	var face := l.num(-7.0, 7.0)
	var step := Vector2(l.num(-20.0, 20.0), l.num(-20.0, 20.0))
	var gait := l.u8()
	var bits := l.u32()
	var hp := l.u8()
	var coat := l.u8()
	var gown := coat >> 4
	coat &= 15
	var arm := l.u8()
	var made: String = g.Svoe.clean(l.text(6))
	var card: String = l.text(10)
	var atk := [l.num(0.0, 5.0), l.num(0.05, 5.0)]
	var dodge := l.u8()
	var roll := [l.num(0.0, 5.0), l.num(0.05, 5.0)]
	var fly := {"high": l.half(0.0, 401.0), "drop": l.half(0.0, 401.0), "n": Vector2.from_angle(l.half(-3.2, 3.2)), "t": Vector2.from_angle(l.half(-3.2, 3.2)), "land": l.half(0.0, 401.0), "k": l.half(0.0, 5.1), "dist": l.half(0.0, 2001.0)}
	var swung := l.u8()
	var act: Dictionary = show.read(g, l)
	var lit := l.u8()
	var veil := lit & 128 != 0
	lit &= 127
	var thrown: Dictionary = self.life.read(l)
	var ride: Dictionary = deep.read_ride(l) if bits & Bit.RIDE else {}
	if not l.done() or place > Place.JAIL or gait > 11 or coat >= WORN.size() or gown >= (g.Taken.KINDS if WORN[mini(coat, WORN.size() - 1)] == "uniform" else g.Dress.SETS).size() or arm >= g.WEAPONS.size() or dodge >= DODGES.size() or act.is_empty() or thrown.is_empty() or lit >= 1 << g.runes.ARMS.size():
		return false
	if role == GUEST:
		host_time = maxf(host_time, life)
	if ghost == null:
		ghost = g.Hero.new()
	var h = ghost
	if ghost_at.get("place", -1) != place or ghost_at.get("home", 0) != home:
		trail = []            # вошёл в дверь: не тянуть его через весь город
	ghost_at = {"place": place, "home": home, "worn": {"body": WORN[coat], "head": "doppi" if bits & Bit.DOPPI else ""}, "dress": g.Dress.SETS.keys()[gown] if WORN[coat] != "uniform" else "thief", "coat": g.Taken.KINDS.keys()[gown] if WORN[coat] == "uniform" else "guard", "mask": veil}
	trail.append([now(), pos, face])
	if trail.size() > 40:
		trail.pop_front()
	if place == Place.STREET:
		last_street = pos
	h.step_dir = step
	h.gait = gait
	h.hp = hp
	h.moving = bits & Bit.MOVING != 0
	h.sneaking = bits & Bit.SNEAK != 0
	if h.dead != (bits & Bit.DEAD != 0):
		h.dead = not h.dead
		h.dead_t = 0.0
	h.hide = {"kind": "barrel", "phase": "inside", "p": {}, "t": 0.0, "left": 9.0, "from": pos} if bits & Bit.HIDDEN else null
	h.burned = bits & Bit.BURNED != 0
	h.crowd = bits & Bit.CROWD != 0
	h.runes = {}
	for k in g.runes.ARMS.size():
		if lit & 1 << k:
			h.runes[g.runes.ARMS[k]] = 1
	h.torch = 2 if bits & Bit.TORCH else 0
	ghost_at["wanted"] = bits & Bit.WANTED != 0
	h.steal = {"t": 0.5, "total": 1.0} if bits & Bit.STEAL else null
	h.pick = {} if bits & Bit.PICK else null
	h.reverse_cut = bits & Bit.REVERSE != 0
	h.spin = bits & Bit.SPIN != 0
	g.Combos.decode(g, h, g.WEAPONS.keys()[arm], bits / Bit.MOVE_1 & 7)
	h.fired = bits & Bit.FIRED != 0
	h.throwing = bits & Bit.THROW != 0
	h.cover_t = 1.0 if bits & Bit.LIE else 0.0
	h.faint_t = 1.0 if bits & Bit.FAINT else 0.0
	h.hurt_t = 0.1 if bits & Bit.HURT else 0.0
	# своё оружие на поясе не видно, чужое торчит за спиной
	var wid: String = g.WEAPONS.keys()[arm]
	h.weapon = {"id": wid, "dur": 1, "max": 1, "src": g.Svoe.src(0, made, card) if made != "" else ""}
	ghost_at["kit"] = "sling"
	if bits & Bit.OWN:
		for k in g.KITS:
			if g.KITS[k]["wid"] == wid:
				h.weapon = null
				ghost_at["kit"] = k
	h.atk_t = atk[0]
	h.atk_dur = atk[1]
	h.dodge = DODGES[dodge]
	deep.seat(g, h, ride)
	show.put(g, h, act)
	self.life.put(g, h, thrown)
	if roll[0] > h.roll_t or h.leap.is_empty() or h.dodge == "wallrun":
		h.leap = {"from": pos, "to": pos, "high": fly["high"], "tail": []}
		h.leap.merge({"n": fly["n"], "t": fly["t"], "k": fly["k"], "dist": fly["dist"]} if h.dodge == "wallrun" else {{"landing": "drop", "somersault": "top"}.get(h.dodge, "start"): fly["drop"]})
		if fly["land"] > 0.0:
			h.leap["land"] = fly["land"]
	h.roll_t = roll[0]
	h.dodge_duration = roll[1]
	h.roll_dir = Vector2.from_angle(face)
	if ghost_swings >= 0 and swung != ghost_swings and seen_by(g) and not self.life.swing:      # у броска копья свой след
		as_ghost(g, func():
			g._strike_fx(g._weapon_def(), h.spin)
			g._sfx(g.ears.swing(g.WEAPONS["staff"] if g.Combos.clubbing(h) else g._weapon_def()), null, 0.0, 0.08))
	ghost_swings = swung
	return true


# часы для точек друга. Съёмка двух окон кадр в кадр ведёт их сама (tools/net_moves.gd)
func now() -> float:
	return pace if pace >= 0.0 else Time.get_ticks_msec() * 0.001


func _move_ghost(g, dt: float) -> void:
	if ghost == null or trail.is_empty():
		return
	var h = ghost
	h.t += dt
	show.tick(h, dt)
	h.atk_t = maxf(0.0, h.atk_t - dt)
	h.roll_t = maxf(0.0, h.roll_t - dt)
	if h.dead:
		h.dead_t += dt
	var at := now() - LAG
	while trail.size() > 1 and trail[1][0] <= at:
		trail.pop_front()
	if h.roll_t > 0.0 and h.dodge == "rush":
		h.leap["tail"].push_front(h.pos)
		h.leap["tail"].resize(mini(8, h.leap["tail"].size()))
	var a: Array = trail[0]
	if trail.size() > 1 and at > a[0] and a[1].distance_to(trail[1][1]) < 400.0:
		var b: Array = trail[1]
		var k: float = (at - a[0]) / maxf(0.001, b[0] - a[0])
		h.pos = a[1].lerp(b[1], k)
		h.face = lerp_angle(a[2], b[2], k)
	else:
		h.pos = a[1]
		h.face = a[2]
	acts.tick(g, dt)
	# шаги друга слышно, если он рядом
	if h.moving and not h.sneaking and seen_by(g) and int(h.t * 3.0) != int((h.t - dt) * 3.0):
		as_ghost(g, func(): g.ears.hero_step(g))


# ---------- рисование ----------

# друг в том же месте, где ты
func seen_by(g) -> bool:
	if deep.with_me(g):
		return true
	return with_friend() and ghost_at["place"] in [Place.STREET, Place.HOUSE] and ghost_at["place"] == _where(g) and ghost_at["home"] == _home(g)


# на время дела чужой вор встаёт на место своего: весь код рисования вора годится и для него
func as_ghost(g, what: Callable) -> void:
	var mine := [g.hero, g.worn, g.hero_look, g.hero_drag, g.aim_at, g.kit, g.wanted, g.wanted_t, g.ever_chase, g.shake, g.noise_vis, g.juice.kick, g.hit_pause, g.Mask.on, g.dress.coat, g.dress.on]
	swapped = true
	me = g.hero
	g.wanted = ghost_at.get("wanted", false)
	g.hero = ghost
	g.worn = ghost_at["worn"]
	g.dress.on = ghost_at.get("dress", "thief")
	g.dress.coat = ghost_at.get("coat", "guard")
	g.Mask.on = ghost_at.get("mask", false)
	g.kit = ghost_at["kit"]
	g.hero_look = ghost.show.get("look", g.hero_look)
	g.hero_drag = null
	g.aim_at = ghost.pos + Vector2.from_angle(ghost.face) * 300.0
	what.call()
	g.hero = mine[0]
	g.worn = mine[1]
	g.dress.on = mine[-1]
	g.dress.coat = mine[-2]
	g.hero_look = mine[2]
	g.hero_drag = mine[3]
	g.aim_at = mine[4]
	g.kit = mine[5]
	g.wanted = mine[6]
	g.wanted_t = mine[7]
	g.ever_chase = mine[8]
	g.shake = mine[9]
	g.noise_vis = mine[10]
	g.juice.kick = mine[11]
	g.hit_pause = mine[12]
	g.Mask.on = mine[13]
	swapped = false


# все воры, кого здесь видно: для теней и крыш, что прячут людей
func friends(g) -> Array:
	return [ghost] if seen_by(g) and ghost.hide == null else []


# факел в руке друга светит и мне, и на меня
func lights(g, list: Array) -> void:
	if seen_by(g) and ghost.torch == 2:
		list.append([Vector4(ghost.pos.x - g.cam_view.x, ghost.pos.y - g.cam_view.y - 44.0, g.torch.HAND[0], g.torch.HAND[1] * (0.95 + 0.05 * sin(g.time * 11.0))), Color(g.torch.FIRE, 1.0)])


func light_at(g, p: Vector2) -> float:
	return g.torch._pool(p, ghost.pos, g.torch.HAND[0], g.torch.HAND[1]) if seen_by(g) and ghost.torch == 2 else 0.0


func bodies(g) -> Array:
	return ([g.hero] if g.hero.hide == null else []).map(func(h): return h.pos) + friends(g).map(func(h): return h.pos)


func ents(g, list: Array) -> void:
	if seen_by(g):
		list.append([ghost.pos.y, "net", ghost])
	life.ents(g, list)
	if there and _where(g) == Place.STREET and den.pit_pos(g).distance_to(g.hero.pos) < 1400.0:
		list.append([den.pit_pos(g).y - 60.0, "net", Vector2.ZERO])


func draw_ghost(g) -> void:
	life.draw_friend(g)


func draw_over(g, c: CanvasItem) -> void:
	if not seen_by(g):
		return
	as_ghost(g, func(): g.Feats.Art.marks(g, c))
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(friend_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	g._ink(c, f, ghost.pos + Vector2(-w * 0.5, (-104 if ghost.ride == null else -216) - (ghost.rope["up"] if ghost.rope != null else 0.0)), friend_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color("7ee0ff"))


# строка под часами: где друг. Стрелку к нему рисует _draw_way
func way(g) -> Array:
	if not with_friend():
		return []
	var tail: String = {Place.HOUSE: " (в доме)", Place.DEEP: " (в подземелье)", Place.LAIR: " (в логове)", Place.AWAY: " (отошёл)", Place.JAIL: " (в зиндане)"}.get(ghost_at["place"], "")
	if ghost_at["place"] == Place.JAIL and g.town != null:
		return [friend_name + tail, den.pit_pos(g)]
	return [friend_name + tail, last_street if ghost_at["place"] != Place.STREET and not deep.with_me(g) else ghost.pos]


# ---------- окна ----------

# хозяин: из паузы
func host_menu(g) -> void:
	if guest():
		g.menu.question("ИГРА С ДРУГОМ", "Ты в гостях, город открыл %s." % friend_name, [["НАЗАД", Callable()]])
	elif role == HOST:
		var items := [["ЗАКРЫТЬ ГОРОД", close], ["НАЗАД", Callable()]]
		if not my_ips().is_empty():
			items.push_front(["СКОПИРОВАТЬ АДРЕС", func(): _copy(g)])
		g.menu.question("ИГРА С ДРУГОМ", _city_text(), items)
		g.menu.ask["city"] = there               # окно живое: друг мог прийти или уйти, пока оно открыто
	else:
		g.menu.question("ИГРА С ДРУГОМ", "Друг в том же Wi-Fi увидит твой город и зайдёт. Живёт в другом доме? Включите оба Hamachi или Radmin VPN, войдите в одну сеть и открывай.\n\nСохраняется только твоя игра. Windows спросит про доступ к сети: разреши и для частных, и для общедоступных.",
			[["ОТКРЫТЬ ГОРОД", func(): _opened(g)], ["НАЗАД", Callable()]])


func _city_text() -> String:
	if there:
		return "В городе вместе с тобой: %s." % friend_name
	var out := "Город открыт, друга пока нет.\n\nПусть друг выберет в главном меню «Играть с другом»."
	if my_ips().is_empty():
		return out
	return out + " Не видит города? Пусть нажмёт «Ввести адрес». Твой:\n" + "\n".join(my_ips().map(func(ip): return "%s: %s" % [vpn(ip) if vpn(ip) != "" else "один Wi-Fi", ip]))


# для друга из другого дома нужен адрес Hamachi, он первый
func _copy(g) -> void:
	DisplayServer.clipboard_set(my_ips()[0])
	host_menu(g)
	g.menu.ask["text"] = "Скопировал: %s. Отправь другу.\n\n" % my_ips()[0] + _city_text()


func _opened(g) -> void:
	var err := open_city()
	if err != "":
		g.menu.question("ИГРА С ДРУГОМ", err, [["НАЗАД", Callable()]])
	else:
		host_menu(g)


# гость: из главного меню
func guest_menu(g) -> void:
	look_around()
	_show_found(g)
	g.menu.ask["live"] = true


# окно живое: города появляются и пропадают, выбранная строка остаётся выбранной
func _show_found(g) -> void:
	var items := []
	for f in found:
		items.append(["%s%s" % [String(f["name"]).to_upper(), "  (УЖЕ ДВОЕ)" if f["busy"] else ""], _enter.bind(g, f)])
	items.append(["ВВЕСТИ АДРЕС", _address_menu.bind(g)])
	items.append(["НАЗАД", close])
	var text := "Ищу города в этом Wi-Fi%s.\n\nПусть друг откроет свой: Esc, «Играть с другом», «Открыть город»." % _nets() if found.is_empty() else "Выбери город. Твоя собственная игра останется как есть."
	if g.menu.page != "ask" or not g.menu.ask.has("live"):
		g.menu.question("ИГРА С ДРУГОМ", text, items)
		return
	var was: int = g.menu.ask["items"].size()
	var sel: int = g.menu.ask["sel"]
	g.menu.ask["items"] = items
	g.menu.ask["text"] = text
	if was == 2 and items.size() > 2:
		sel = 0                                  # нашёлся первый город: Enter сразу ведёт в него
	elif sel >= was - 1:
		sel = items.size() - 1
	g.menu.ask["sel"] = clampi(sel, 0, items.size() - 1)


# список пуст (роутер прячет игры друг от друга): адрес хозяина цифрами
func _address_menu(g) -> void:
	close()
	var mine := my_ips()
	var lead := "Адрес друг видит у себя: Esc, «Играть с другом». Ctrl+V вставит скопированный. Из другого дома: оба включите Hamachi или Radmin VPN."
	g.menu.question("АДРЕС ГОРОДА", "", [["ЗАЙТИ", func(): _by_address(g)], ["НАЗАД", guest_menu.bind(g)]])
	g.menu.ask["sel"] = 0
	g.menu.ask["lead"] = lead
	var last: String = g.Opt.v["peer"]
	g.menu.ask["typed"] = last if last != "" else ("192.168." if mine.is_empty() else (mine[0].get_slice(".", 0) + "." if vpn(mine[0]) != "" else mine[0].left(mine[0].rfind(".") + 1)))
	g.menu.ask["text"] = "%s\n\n%s_" % [lead, g.menu.ask["typed"]]


func _by_address(g) -> void:
	var ip: String = g.menu.ask["typed"]
	if not ip.is_valid_ip_address() or not near_ip(ip):
		var why := "Это не адрес домашней сети. Он похож на 192.168.1.5, у Hamachi на 25.1.2.3, у Radmin VPN на 26.1.2.3."
		if ip.is_valid_ip_address() and vpn(ip) != "":
			why = "Это адрес %s, а у тебя %s не включён. Запусти его, войди в одну сеть с другом и попробуй ещё раз." % [vpn(ip), vpn(ip)]
		g.menu.question("АДРЕС ГОРОДА", why, [["ЕЩЁ РАЗ", _address_menu.bind(g)], ["НАЗАД", Callable()]])
		return
	g.Opt.put("peer", ip)
	g.Opt.write()
	_enter(g, {"ip": ip, "port": port, "name": ip})


# свои адреса для друга: сперва Hamachi и Radmin VPN, потом домашняя сеть
static func my_ips() -> Array:
	var out := []
	for ip: String in locals():
		if near_ip(ip) and not ip.begins_with("127.") and not ip.begins_with("169.") and not ":" in ip:
			if vpn(ip) != "":
				out.push_front(ip)
			else:
				out.append(ip)
	return out.slice(0, 3)


static func _nets() -> String:
	var seen := []
	for ip in my_ips():
		if vpn(ip) != "" and not vpn(ip) in seen:
			seen.append(vpn(ip))
	return "" if seen.is_empty() else " и в сети " + ", ".join(seen)


func _enter(g, f: Dictionary) -> void:
	join(f["ip"], f["port"], f["name"])
	if role == GUEST:
		g.menu.question("ИГРА С ДРУГОМ", "Стучусь в город: %s." % f["name"], [["ОТМЕНА", close]])
