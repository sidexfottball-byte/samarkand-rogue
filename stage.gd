extends RefCounted
# Сюжетные сценки прямо в городе: играют те же люди, что ходят по улицам, движения сняты тем же способом (tools/blender/moves.py, drama).
#   start(g, "bazaar") — запустить; пока on не пусто, город стоит, вора ведёт сценка.
#   E, пробел или щелчок — дальше; пробел держать — пропустить. Посмотреть: --district=city:bazaar --day --demo=stage:bazaar
# Масштаб только 4/3, 2 и 8/3: тогда точка рисунка ложится ровно в 2, 3 и 4 точки экрана.
const TS := 48.0
const Pix := preload("res://pix.gd")
const Portrait := preload("res://portrait.gd")
const Art := preload("res://stage_art.gd")
const Weight := preload("res://weight.gd")
const Belt := preload("res://belt.gd")
const Shard := preload("res://shard.gd")
const Water := preload("res://water.gd")
const Bone := preload("res://bone.gd")
const Wire := preload("res://tightrope.gd")
const Barrack := preload("res://barrack.gd")
const Rings := preload("res://rings.gd")
const Moon := preload("res://moon.gd")
const Tray := preload("res://tray.gd")
const Lamps := preload("res://lamps.gd")
const Lavka := preload("res://lavka.gd")
const Kuznya := preload("res://kuznya.gd")
const Karvon := preload("res://karvon.gd")
const Kishlak := preload("res://kishlak.gd")
const Mahalla := preload("res://mahalla.gd")
const Gilam := preload("res://gilam.gd")
const Mozaika := preload("res://mozaika.gd")
const Kitob := preload("res://kitob.gd")
const Zinda := preload("res://zinda.gd")
const Kit := preload("res://quest_kit.gd")
const Vitals := preload("res://vitals.gd")
const QUESTS := {"weight": Weight, "belt": Belt, "shard": Shard, "water": Water, "bone": Bone, "wire": Wire, "barrack": Barrack, "rings": Rings, "moon": Moon, "tray": Tray, "lamps": Lamps, "remont": Lavka, "kuznya": Kuznya, "karvon": Karvon, "kishlak": Kishlak, "mahalla": Mahalla, "gilam": Gilam, "mozaika": Mozaika, "kitob": Kitob, "zinda": Zinda}      # задания внутри сценки: шаг play отдаёт вора игроку, пока задание не сделано
const NEAR := 2.0
const CLOSE := 8.0 / 3.0
const WIDE := 4.0 / 3.0
const BAR := 46.0

static var on := {}


# ---------- сценарии ----------
# шаг: [что, …]. wait сек | cam место масштаб сек | go кто куда [скорость] | act кто движение кадров/с [один раз] | face кто угол | say кто строка настроение | end
const PLAYS := {
	"bazaar": {
		"cast": {
			"abdulla": ["abdulla", Vector2(35.45, 27.95), PI / 2, "gloat", 12.0],
			"ali": ["ali", Vector2(33.9, 28.75), PI, "trudge", 0.0],
			"hero": ["", Vector2(28.15, 32.35), -0.9, "breathe", 5.0],
			"m1": ["citizen", Vector2(27.1, 32.0), -0.5, "breathe", 5.0],
			"m2": ["citizen_w", Vector2(29.3, 32.75), -1.2, "breathe", 5.4],
			"m3": ["elder", Vector2(26.6, 32.9), -0.6, "breathe", 4.4],
			"c1": ["citizen2", Vector2(37.35, 28.75), -2.7, "breathe", 5.0],
			"c2": ["citizen_w", Vector2(38.35, 28.3), PI, "breathe", 4.6],
			"p1": ["citizen", Vector2(39.5, 30.3), PI, "stride", 0.0],
			"p2": ["cook", Vector2(25.5, 28.2), 0.0, "stride", 0.0],
		},
		"clear": Rect2(23.0, 25.6, 16.2, 8.0),
		"props": {"table": Vector2(35.45, 28.52)},
		"script": [
			["cam", Vector2(34.4, 28.6), WIDE, 0.0],
			["go", "p1", Vector2(20.0, 29.6), 66.0], ["go", "p2", Vector2(33.6, 25.4), 58.0],
			["wait", 0.9],
			["go", "ali", Vector2(30.6, 29.7), 34.0],
			["cam", Vector2(32.4, 28.7), NEAR, 3.0],
			["wait", 1.2], ["face", "c1", 2.7], ["wait", 1.6],
			["cam", Vector2(30.7, 29.2), CLOSE, 2.8],
			["until", "ali"],
			["face", "ali", 1.1], ["act", "ali", "unload", 13.0, true], ["wait", 0.95],
			["act", "ali", "weep", 15.0], ["wait", 2.3],
			["act", "ali", "sniff", 13.0, true], ["wait", 0.9],
			["say", "ali", "Я же заплатил за полный мешок… А тут и половины нет!", "sad"],
			["act", "ali", "weep", 15.0], ["wait", 0.5],
			["cam", Vector2(35.45, 27.5), CLOSE, 1.6], ["wait", 1.9],
			["glint", "abdulla"], ["wait", 1.0],
			["act", "abdulla", "laugh", 17.0], ["haha", "abdulla", 6], ["wait", 1.0],
			["say", "abdulla", "Весы не врут, малыш! Мала ладошка, мал и мешок. Ха-ха-ха!", "glad"],
			["cam", Vector2(29.0, 30.7), NEAR, 1.8], ["wait", 1.0],
			["act", "abdulla", "gloat", 12.0], ["wait", 1.1],
			["step", "hero", Vector2(28.35, 31.5), 46.0], ["until", "hero"], ["face", "hero", 0.1], ["wait", 0.5],
			["say", "hero", "Сейчас взвесим по-честному.", "angry"],
			["face", "hero", 0.9], ["cam", Vector2(28.7, 30.9), CLOSE, 1.1],
			["act", "hero", "veil", 11.0, true], ["veil", 0.62], ["wait", 1.5],
			["face", "hero", 0.15], ["wait", 0.9],
			["go", "hero", Vector2(33.0, 30.2), 120.0], ["wait", 1.2],
			["end"],
		],
	},
	"weight": {
		"cell": "bazaar",
		"cast": {
			"abdulla": ["abdulla", Vector2(35.45, 27.95), PI / 2, "weigh", 11.0],
			"hero": ["", Vector2(28.9, 30.9), 0.0, "breathe", 5.0],
			"ali": ["ali", Vector2(30.05, 30.8), 3.0, "breathe", 5.0],
			"c1": ["citizen2", Vector2(34.55, 29.45), -1.1, "breathe", 5.0],
			"c2": ["citizen_w", Vector2(36.4, 29.5), -2.1, "breathe", 4.6],
			"w1": ["citizen", Vector2(28.95, 32.65), -0.4, "breathe", 5.0],
			"w2": ["citizen_w", Vector2(30.6, 32.3), -2.6, "breathe", 5.3],
			"w3": ["elder", Vector2(29.8, 33.25), -1.2, "breathe", 4.4],
			"w4": ["trader_w", Vector2(31.4, 32.9), -2.8, "breathe", 5.1],
			"b1": ["citizen", Vector2(39.5, 30.9), -1.6, "breathe", 4.7],
			"b2": ["elder", Vector2(40.4, 30.75), -2.0, "breathe", 4.2],
			"b3": ["citizen_w", Vector2(40.6, 30.0), 2.9, "breathe", 5.0],
			"p1": ["prikaz", Vector2(33.4, 28.75), 1.3, "breathe", 5.0],
			"p2": ["prikaz", Vector2(41.8, 24.95), 2.9, "breathe", 5.0],
		},
		"clear": Rect2(21.0, 22.0, 26.0, 13.0),
		"props": {"table": Vector2(35.45, 28.52), "sack": Vector2(34.3, 29.02), "stool": Weight.STOOL, "box0": Weight.BOXES[0], "box1": Weight.BOXES[1], "box2": Weight.BOXES[2], "box3": Weight.BOXES[3]},
		"script": [
			["cam", Vector2(29.5, 30.3), CLOSE, 0.0], ["wait", 0.9],
			["act", "ali", "heft", 8.0], ["wait", 0.8],
			["say", "ali", "Это дедова гиря. Она честная!", "calm"],
			["say", "hero", "Дай сюда. Я подменю её у менялы.", "sly"],
			["act", "hero", "lend", 9.0, true], ["wait", 0.55], ["act", "ali", "breathe", 5.0], ["wait", 0.9], ["act", "hero", "breathe", 5.0],
			["face", "hero", -0.35], ["cam", Vector2(36.4, 27.6), NEAR, 2.0], ["wait", 3.2],
			["cam", Vector2(32.0, 29.6), WIDE, 1.2], ["wait", 1.2],
			["play"],
			["dark"], ["wait", 0.5],
			["hide", "p1"], ["hide", "p2"], ["set", "tip", 0.0, 0.0],
			["place", "hero", Vector2(32.7, 30.0), -0.5], ["act", "hero", "breathe", 5.0], ["place", "w1", Vector2(31.5, 29.7), -0.4], ["place", "w2", Vector2(32.1, 30.7), -0.9], ["place", "w3", Vector2(31.0, 30.6), -0.5], ["place", "w4", Vector2(30.5, 29.9), -0.4],
			["place", "ali", Vector2(31.9, 28.9), 0.0], ["act", "ali", "trudge", 0.0],
			["place", "abdulla", Vector2(35.45, 27.95), 1.57], ["act", "abdulla", "weigh", 11.0],
			["place", "c1", Vector2(37.0, 28.95), 2.9], ["place", "c2", Vector2(36.2, 29.6), -2.1],
			["cam", Vector2(33.8, 28.9), NEAR, 0.0], ["wait", 0.5],
			["go", "ali", Vector2(34.0, 28.95), 36.0], ["until", "ali"], ["face", "ali", -0.5], ["act", "ali", "unload", 13.0, true], ["wait", 1.0],
			["say", "ali", "Взвесьте мой мешок ещё раз, дяденька.", "calm"],
			["cam", Vector2(35.3, 27.7), CLOSE, 1.2], ["act", "abdulla", "laugh", 17.0], ["haha", "abdulla", 4], ["wait", 1.1],
			["say", "abdulla", "Хоть сто раз, малыш! Весы не врут!", "glad"],
			["act", "abdulla", "weigh", 11.0], ["wait", 0.8],
			["set", "tip", 1.0, 0.7], ["wait", 0.75], ["thud", "table"], ["wait", 0.25],
			["act", "abdulla", "gasp", 13.0, true], ["wait", 1.2],
			["cam", Vector2(36.2, 28.2), NEAR, 1.2], ["face", "c1", -2.7], ["wait", 0.6],
			["say", "c1", "Глядите! В мешке и половины нет!", "angry"],
			["say", "c2", "Он нас всех обманывал!", "angry"],
			["go", "w1", Vector2(32.6, 29.2), 90.0], ["go", "w2", Vector2(33.4, 30.2), 80.0], ["go", "w3", Vector2(32.2, 30.1), 80.0], ["go", "w4", Vector2(31.7, 29.5), 80.0], ["wait", 0.7],
			["cry", "w1", "Обманщик!"], ["wait", 0.45], ["cry", "w3", "Стыд какой!"], ["wait", 0.45], ["cry", "c2", "Верни деньги!"], ["wait", 0.7],
			["act", "abdulla", "breathe", 8.0],
			["say", "abdulla", "Это… это не моя гиря!", "fear"],
			["go", "abdulla", Vector2(37.7, 26.9), 118.0], ["wait", 0.35], ["cam", Vector2(38.6, 27.4), NEAR, 1.1], ["until", "abdulla"], ["glint", "abdulla"], ["cry", "abdulla", "Дзынь"], ["go", "abdulla", Vector2(46.5, 28.6), 128.0], ["wait", 1.9],
			["cam", Vector2(33.9, 28.5), CLOSE, 1.6], ["step", "hero", Vector2(33.2, 29.5), 60.0], ["go", "w1", Vector2(30.4, 30.3), 60.0], ["go", "w4", Vector2(29.6, 30.6), 60.0], ["go", "w3", Vector2(30.6, 31.4), 60.0], ["go", "w2", Vector2(36.9, 31.0), 60.0], ["face", "ali", 2.7], ["act", "ali", "hop", 15.0], ["wait", 1.7],
			["say", "ali", "Весы сказали правду! Спасибо!", "glad"],
			["face", "hero", 0.0], ["wait", 0.5],
			["say", "hero", "А на поясе у него ключ. Значит, есть что прятать.", "sly"],
			["wait", 0.3], ["end"],
		],
	},
	"belt": {
		"cell": "bazaar",
		"cast": {
			"abdulla": ["abdulla", Vector2(38.4, 24.1), PI, "breathe", 5.0],
			"hero": ["", Vector2(41.6, 24.0), PI, "breathe", 5.0],
			"p1": ["prikaz", Vector2(36.3, 24.2), PI, "breathe", 5.0],
			"a1": ["citizen", Vector2(35.8, 22.75), 0.6, "breathe", 5.0], "a2": ["citizen_w", Vector2(36.9, 22.9), 2.5, "breathe", 4.7], "a3": ["elder", Vector2(36.5, 22.45), 1.6, "breathe", 4.4],
			"b1": ["citizen2", Vector2(30.0, 25.35), -0.5, "breathe", 5.1], "b2": ["trader_w", Vector2(31.2, 25.25), -2.6, "breathe", 4.8], "b3": ["citizen", Vector2(30.6, 25.75), -1.6, "breathe", 4.5],
			"d1": ["citizen2", Vector2(28.6, 14.6), 2.9, "breathe", 5.0], "d2": ["citizen", Vector2(28.4, 15.35), -2.8, "breathe", 4.6], "d3": ["elder", Vector2(27.7, 14.25), 1.4, "breathe", 4.3],
		},
		"clear": Rect2(16.0, 8.0, 32.0, 20.0),
		"bare": Rect2(34.0, 24.4, 3.0, 0.8),
		"props": {"box0": Belt.BOXES[0], "box1": Belt.BOXES[1]},
		"script": [
			["cam", Vector2(38.2, 23.4), CLOSE, 0.0], ["act", "abdulla", "gasp", 14.0, true], ["wait", 1.4],
			["say", "abdulla", "Домой, скорей домой! Там моё сокровище!", "fear"],
			["go", "abdulla", Vector2(37.6, 24.1), 60.0], ["go", "p1", Vector2(35.4, 24.2), 60.0], ["wait", 0.5], ["glint", "abdulla"],
			["cam", Vector2(41.0, 23.4), CLOSE, 1.3], ["wait", 1.4],
			["say", "hero", "Вот и ключ. Пойду следом.", "sly"],
			["cam", Vector2(39.6, 24.0), WIDE, 1.0], ["wait", 1.0],
			["play"],
			["dark"], ["wait", 0.5],
			["place", "abdulla", Vector2(20.8, 12.35), -1.7], ["act", "abdulla", "breathe", 5.0], ["place", "p1", Vector2(22.0, 12.6), 2.9], ["act", "p1", "breathe", 5.0],
			["place", "hero", Vector2(27.6, 15.0), 3.0], ["act", "hero", "breathe", 5.0],
			["cam", Vector2(21.6, 11.4), CLOSE, 0.0], ["wait", 0.9],
			["act", "abdulla", "weigh", 14.0], ["wait", 1.0],
			["face", "abdulla", 0.6], ["act", "abdulla", "gasp", 13.0, true], ["wait", 0.8],
			["say", "abdulla", "Ключ! Где мой ключ?!", "fear"],
			["say", "p1", "Может, у весов обронили, хозяин?", "calm"],
			["act", "abdulla", "breathe", 8.0], ["cam", Vector2(24.4, 13.4), NEAR, 1.4],
			["go", "p1", Vector2(25.7, 14.0), 140.0], ["wait", 0.3], ["go", "abdulla", Vector2(25.3, 13.8), 128.0], ["until", "p1"], ["go", "p1", Vector2(25.6, 23.5), 140.0], ["until", "abdulla"], ["go", "abdulla", Vector2(25.4, 23.5), 128.0], ["wait", 1.7],
			["go", "hero", Vector2(21.2, 12.5), 118.0], ["cam", Vector2(21.4, 11.6), CLOSE, 2.0], ["until", "hero"], ["face", "hero", -2.2], ["wait", 0.4],
			["say", "hero", "Пусть ищет. А я пока в гости.", "sly"],
			["step", "hero", Vector2(20.5, 12.0), 50.0], ["until", "hero"], ["face", "hero", -1.57], ["act", "hero", "steal", 6.0], ["wait", 0.9],
			["end"],
		],
	},
	"shard": {
		"hall": true,
		"night": 0.07,
		"cast": {
			"hero": ["", Vector2(11.0, 11.0), -PI / 2, "breathe", 5.0],
			"p1": ["prikaz", Vector2(6.4, 3.0), 0.0, "breathe", 5.0],
			"p2": ["prikaz", Vector2(13.1, 3.0), PI / 2, "doze", 1.2],
			"abdulla": ["abdulla", Vector2(12.9, 11.0), -PI / 2, "breathe", 5.0],
		},
		"clear": Rect2(0.0, 0.0, 1.0, 1.0),
		"props": {"casket": Shard.BOX, "piece": Vector2(11.0, 11.9), "box0": Shard.BOXES[0], "box1": Shard.BOXES[1], "box2": Shard.BOXES[2], "box3": Shard.BOXES[3]},
		"script": [
			["hide", "abdulla"],
			["cam", Vector2(11.0, 3.6), NEAR, 0.0], ["wait", 2.2],
			["cam", Vector2(11.0, 5.9), WIDE, 1.6], ["wait", 1.7],
			["play"],
			["hide", "p1"], ["hide", "p2"],
			["set", "got", 1.0, 0.0], ["step", "hero", Vector2(11.0, 5.4), 66.0], ["cam", Vector2(11.0, 4.0), CLOSE, 0.9], ["until", "hero"], ["face", "hero", 1.57], ["set", "up", 1.0, 1.0], ["wait", 1.9],
			["say", "hero", "Первый кусок скрижали!", "glad"],
			["set", "up", 0.0, 0.4], ["wait", 0.4],
			["show", "abdulla"], ["slam", Vector2(12.9, 11.3)], ["cam", Vector2(12.0, 9.9), CLOSE, 0.45], ["wait", 0.5], ["face", "abdulla", 3.0], ["act", "abdulla", "gasp", 13.0, true], ["wait", 1.1], ["act", "abdulla", "breathe", 8.0],
			["say", "abdulla", "Так вот кто подменил мою гирю!", "angry"],
			["step", "abdulla", Vector2(12.4, 10.4), 70.0], ["until", "abdulla"], ["face", "abdulla", -2.4], ["wait", 0.5],
			["cam", Vector2(11.0, 4.9), NEAR, 1.0], ["wait", 1.0],
			["say", "hero", "И ключ тоже я.", "sly"],
			["wait", 0.3], ["end", Vector2(11.0, 5.2)],
		],
	},
	"lavka": {
		"door": true,
		"cast": {
			"hero": ["", Vector2(-0.2, 4.2), 0.0, "breathe", 5.0],
			"salim": ["merchant", Vector2(2.1, 4.2), PI, "breathe", 5.0],
		},
		"clear": Rect2(-7.0, -1.0, 12.0, 6.0),
		"props": {"ruin": Lavka.STALL},
		"script": [
			["cam", Vector2(0.7, 3.4), NEAR, 0.0], ["wait", 0.7],
			["go", "salim", Vector2(1.2, 4.2), 62.0], ["until", "salim"], ["face", "salim", PI], ["wait", 0.3],
			["say", "salim", "Видел, как ты Абдулла-бая на чистую воду вывел.", "glad"],
			["say", "salim", "Есть у меня на примете лавка. Давно пустует.", "calm"],
			["go", "salim", Vector2(-2.0, 4.15), 80.0], ["wait", 0.35], ["step", "hero", Vector2(-0.9, 4.35), 70.0], ["cam", Vector2(-2.6, 3.1), NEAR, 1.8], ["until", "salim"], ["until", "hero"],
			["face", "salim", -2.4], ["face", "hero", -2.8], ["wait", 1.3],
			["say", "salim", "Прилавок сгнил, навес порван. Починишь, и лавка твоя.", "calm"],
			["face", "hero", -2.9],
			["say", "hero", "А дерево где взять?", "calm"],
			["face", "salim", 0.15],
			["say", "salim", "Сруби вон те тополя. Дерева нужно восемь.", "calm"],
			["say", "hero", "Схожу.", "sly"],
			["wait", 0.3], ["end"],
		],
	},
	"remont": {
		"door": true,
		"cast": {
			"hero": ["", Vector2(-2.0, 4.25), -2.5, "breathe", 5.0],
			"salim": ["merchant", Vector2(-0.6, 4.1), PI, "breathe", 5.0],
			"buyer": ["citizen_w", Vector2(1.9, 4.3), PI, "breathe", 5.0],
		},
		"clear": Rect2(-7.0, -1.0, 12.0, 6.0),
		"props": {"stall": Lavka.STALL},
		"script": [
			["hide", "buyer"],
			["cam", Vector2(-2.5, 3.2), NEAR, 0.0], ["wait", 0.8],
			["say", "salim", "Дерево принёс? Теперь поработай руками.", "calm"],
			["say", "hero", "Будет как новая.", "glad"],
			["go", "salim", Vector2(0.9, 4.3), 70.0], ["wait", 0.6],
			["play"],
			["dark"], ["wait", 0.5],
			["place", "hero", Vector2(-2.3, 3.55), 2.6], ["act", "hero", "breathe", 5.0], ["place", "salim", Vector2(-0.9, 4.0), PI], ["act", "salim", "breathe", 5.0],
			["show", "buyer"], ["place", "buyer", Vector2(0.9, 4.35), PI], ["cam", Vector2(-2.4, 3.2), NEAR, 0.0], ["wait", 0.5],
			["go", "buyer", Vector2(-3.55, 4.15), 62.0], ["until", "buyer"], ["face", "buyer", -1.57], ["face", "hero", 2.8], ["cam", Vector2(-3.0, 3.1), CLOSE, 1.2], ["wait", 0.5],
			["say", "buyer", "Новая лавка? Почём пиала?", "calm"],
			["say", "hero", "Двадцать монет. Целая, без трещин.", "sly"],
			["say", "buyer", "Беру. Красивая.", "glad"],
			["act", "hero", "lend", 9.0, true], ["wait", 0.6], ["set", "sold", 1.0, 0.0], ["cry", "buyer", "Дзынь!"], ["act", "hero", "breathe", 5.0], ["wait", 0.9],
			["go", "buyer", Vector2(1.9, 4.35), 62.0], ["cam", Vector2(-2.2, 3.3), NEAR, 1.4], ["wait", 1.8],
			["face", "salim", -2.8], ["face", "hero", 0.4],
			["say", "salim", "Первая монета! Теперь это твоя лавка.", "glad"],
			["say", "salim", "Прилавок внутри. Выкладывай товар и торгуй.", "calm"],
			["say", "hero", "Своя лавка…", "glad"],
			["wait", 0.4], ["end"],
		],
	},
	"kuznya_hello": {
		"cell": "craft",
		"cast": {
			"ravshan": ["smith", Vector2(46.78, 22.14), PI, "breathe", 5.0],
			"hero": ["", Vector2(50.2, 23.9), PI, "breathe", 5.0],
		},
		"clear": Rect2(41.0, 19.0, 11.0, 7.0),
		"script": [
			["cam", Vector2(46.4, 22.2), NEAR, 0.0], ["wait", 0.4],
			["act", "ravshan", "slash", 14.0, true], ["wait", 0.35], ["thud", ""], ["wait", 0.45], ["act", "ravshan", "slash", 14.0, true], ["wait", 0.35], ["thud", ""], ["wait", 0.5],
			["act", "ravshan", "breathe", 5.0], ["go", "hero", Vector2(48.3, 22.8), 62.0], ["until", "hero"], ["face", "hero", 3.4],
			["say", "ravshan", "Эх, без помощника мехи не дышат…", "sad"],
			["face", "ravshan", 0.4], ["act", "ravshan", "point", 7.0, true], ["wait", 0.7],
			["say", "ravshan", "Эй, парень! Ты, гляжу, по крышам лазаешь.", "calm"],
			["say", "ravshan", "Помоги у горна, скую тебе крюк с верёвкой.", "glad"],
			["act", "ravshan", "breathe", 5.0],
			["say", "hero", "Крюк? Это дело.", "glad"],
			["say", "ravshan", "Приходи, как будешь готов.", "calm"],
			["wait", 0.3], ["end"],
		],
	},
	"kishlak_hello": {
		"cell": "village",
		"cast": {
			"umid": ["citizen2", Vector2(23.6, 21.4), PI / 2.0, "breathe", 5.0],
			"hero": ["", Vector2(27.8, 20.6), PI, "breathe", 5.0],
		},
		"clear": Rect2(14.0, 17.0, 14.0, 8.0),
		"script": [
			["cam", Vector2(24.2, 20.7), NEAR, 0.0], ["wait", 0.6],
			["say", "umid", "Эх… поле сохнет. Арык пустой, хлопок вянет.", "sad"],
			["face", "umid", 0.0], ["go", "hero", Vector2(25.6, 21.2), 62.0], ["until", "hero"], ["face", "hero", 2.9],
			["say", "hero", "А вода где?", "calm"],
			["act", "umid", "point", 7.0, true], ["wait", 0.6],
			["say", "umid", "Наверху, за тремя заслонками. Мне их не поднять.", "calm"],
			["act", "umid", "breathe", 5.0],
			["say", "hero", "Я подниму.", "glad"],
			["say", "umid", "Вот это дело! Будешь готов, скажи.", "glad"],
			["wait", 0.3], ["end"],
		],
	},
	"kishlak": {
		"cell": "village",
		"cast": {
			"hero": ["", Vector2(19.0, 30.2), PI, "breathe", 5.0],
			"umid": ["citizen2", Vector2(20.6, 30.2), PI, "breathe", 5.0],
			"f1": ["citizen", Vector2(23.6, 32.2), PI, "breathe", 5.0],
			"f2": ["citizen_w", Vector2(24.8, 31.6), PI, "breathe", 5.0],
		},
		"clear": Rect2(3.0, 3.0, 58.0, 40.0),
		"props": {},
		"script": [
			["hide", "f1"], ["hide", "f2"], ["cam", Vector2(17.6, 29.8), NEAR, 0.0], ["wait", 0.6],
			["say", "umid", "Вот эта у поля. Выше по арыку ещё две.", "calm"],
			["play"],
			["dark"], ["wait", 0.5],
			["place", "hero", Vector2(17.9, 31.9), PI], ["act", "hero", "breathe", 5.0], ["place", "umid", Vector2(16.5, 32.3), 0.2], ["act", "umid", "breathe", 5.0],
			["show", "f1"], ["show", "f2"], ["place", "f1", Vector2(19.6, 32.0), PI], ["place", "f2", Vector2(20.8, 31.0), PI],
			["cam", Vector2(14.6, 31.9), NEAR, 0.0], ["wait", 0.6],
			["go", "f1", Vector2(12.9, 32.4), 70.0], ["go", "f2", Vector2(11.0, 31.6), 70.0],
			["say", "umid", "Ожило! Всё поле в хлопке.", "glad"],
			["until", "f1"], ["face", "f1", 1.9], ["act", "f1", "gather", 9.0], ["until", "f2"], ["face", "f2", 1.2], ["act", "f2", "gather", 9.0], ["wait", 0.8],
			["say", "f1", "Теперь и мы тебе поможем.", "glad"],
			["say", "f2", "На твоих грядках всё будет расти вдвое быстрее.", "glad"],
			["say", "hero", "Вот это по-хозяйски.", "glad"],
			["say", "umid", "Заходи на дыни, как поспеют.", "glad"],
			["wait", 0.4], ["end"],
		],
	},
	"mahalla": {
		"cell": "mahalla",
		"night_clock": true,
		"cast": {
			"hero": ["", Vector2(50.6, 23.5), 0.0, "breathe", 5.0],
			"mom": ["citizen_w", Vector2(52.6, 23.4), PI, "breathe", 5.0],
			"aziz": ["boy", Vector2(53.45, 23.4), PI, "hold", 4.0],
			"girl": ["girl", Vector2(54.3, 23.4), PI, "hold", 4.0],
			"m1": ["bandit", Vector2(40.0, 32.4), PI / 2.0, "breathe", 5.0],
			"m2": ["bandit", Vector2(24.0, 33.2), PI / 2.0, "breathe", 5.0],
			"m3": ["bandit", Vector2(14.6, 38.4), 0.0, "breathe", 5.0],
			"m4": ["bandit", Vector2(10.6, 23.6), PI, "breathe", 5.0],
			"akmal": ["citizen", Vector2(6.3, 23.1), 0.0, "breathe", 5.0],
		},
		"clear": Rect2(2.0, 17.0, 60.0, 26.0),
		"bare": Rect2(2.0, 17.0, 60.0, 26.0),
		"props": {"lamp0": Vector2(51.8, 22.3)},
		"script": [
			["hide", "m1"], ["hide", "m2"], ["hide", "m3"], ["hide", "m4"], ["hide", "akmal"], ["cam", Vector2(51.8, 23.4), NEAR, 0.0], ["wait", 0.7],
			["say", "mom", "Добрый человек… темно, а на нашей улице чужие. Дети боятся.", "sad"],
			["say", "hero", "Где ваш дом?", "calm"],
			["say", "mom", "За садом и за полем, на том краю махалли. В темноту они не пойдут.", "sad"],
			["say", "aziz", "Дядя, а фонари зажжёшь?", "sad"],
			["say", "hero", "Зажгу. Идите от огня к огню, я впереди.", "glad"],
			["wait", 0.3],
			["play"],
			["dark"], ["wait", 0.5],
			["place", "hero", Vector2(10.3, 23.4), PI], ["act", "hero", "breathe", 5.0], ["place", "mom", Vector2(8.5, 23.2), PI], ["act", "mom", "breathe", 5.0],
			["place", "aziz", Vector2(9.0, 23.6), PI], ["act", "aziz", "breathe", 5.0], ["place", "girl", Vector2(9.4, 22.9), PI], ["act", "girl", "breathe", 5.0],
			["show", "akmal"], ["cam", Vector2(8.6, 23.2), NEAR, 0.0], ["wait", 0.6],
			["say", "akmal", "Дилором-опа! Дети с вами! Я весь вечер на улицу выглядывал.", "glad"],
			["say", "mom", "Этот человек нас довёл. От огня к огню.", "glad"],
			["say", "akmal", "Соседи мне как родные. Брат, я у тебя в долгу. Возьми меня в работники.", "glad"],
			["say", "girl", "Спасибо за огонь!", "glad"],
			["say", "hero", "Приходи. Работа найдётся.", "glad"],
			["wait", 0.4], ["end"],
		],
	},
	"gilam": {
		"cell": "rich",
		"night_clock": true,
		"cast": {
			"hero": ["", Vector2(47.6, 23.2), 0.0, "breathe", 5.0],
			"widow": ["trader_w", Vector2(49.8, 22.9), PI, "breathe", 5.0],
			"g1": ["guard", Vector2(39.4, 33.3), 0.0, "breathe", 5.0],
			"g2": ["guard", Vector2(50.6, 32.9), PI / 2.0, "breathe", 5.0],
		},
		"clear": Rect2(2.0, 17.0, 60.0, 26.0),
		"bare": Rect2(2.0, 17.0, 60.0, 26.0),
		"props": {},
		"script": [
			["cam", Vector2(48.7, 23.2), NEAR, 0.0], ["wait", 0.6],
			["say", "widow", "Долг я отдала ещё весной. А мамин ковёр бай Мансур так и не вернул.", "sad"],
			["say", "hero", "Какой он?", "calm"],
			["say", "widow", "Красный, а по кайме синие гранаты. Ворота у него заперты изнутри.", "sad"],
			["say", "widow", "Его стена у улицы обвалилась. В пролом налегке пролезешь.", "sad"],
			["say", "hero", "Жди здесь. Принесу.", "glad"],
			["wait", 0.3],
			["play"],
			["dark"], ["wait", 0.5],
			["place", "hero", Vector2(48.2, 23.4), 0.0], ["act", "hero", "breathe", 5.0], ["place", "widow", Vector2(50.4, 23.3), PI], ["act", "widow", "breathe", 5.0],
			["cam", Vector2(49.3, 23.8), NEAR, 0.0], ["wait", 0.6],
			["say", "widow", "Мамины гранаты… Каждый она ткала по вечерам.", "sad"],
			["say", "hero", "Держи. Он твой.", "glad"],
			["say", "widow", "Я тку для богатых домов. Расскажу им, где твоя лавка и что вещи у тебя стоящие.", "glad"],
			["say", "widow", "Они не торгуются: платят, сколько просишь.", "glad"],
			["say", "hero", "Пусть приходят.", "glad"],
			["wait", 0.4], ["end"],
		],
	},
	"mozaika": {
		"cell": "bibi",
		"cast": {
			"hero": ["", Vector2(32.0, 29.0), -PI / 2.0, "breathe", 5.0],
			"master": ["elder", Vector2(32.0, 18.6), PI / 2.0, "breathe", 5.0],
		},
		"clear": Rect2(10.0, 11.0, 44.0, 26.0),
		"bare": Rect2(10.0, 11.0, 44.0, 26.0),
		"props": {},
		"script": [
			["place", "hero", Vector2(32.0, 21.2), -PI / 2.0], ["cam", Vector2(32.0, 18.7), NEAR, 0.0], ["wait", 0.6],
			["say", "master", "Салом, сынок. Этот узор складывал ещё мой учитель.", "calm"],
			["say", "master", "Плитки разнесли по двору, а часть строители унесли на леса.", "sad"],
			["say", "hero", "Я соберу.", "glad"],
			["say", "master", "Их девять. По доскам ходи осторожно, а потом сложим вместе.", "calm"],
			["wait", 0.3],
			["play"],
			["dark"], ["wait", 0.5],
			["place", "hero", Vector2(34.0, 20.6), -2.5], ["act", "hero", "breathe", 5.0], ["place", "master", Vector2(30.0, 18.4), 0.0], ["act", "master", "breathe", 5.0],
			["cam", Vector2(32.0, 18.2), NEAR, 0.0], ["wait", 1.0],
			["say", "master", "Смотри, встал на место. Будто и не пропадал.", "glad"],
			["say", "hero", "Красиво.", "glad"],
			["say", "master", "Ты помог мечети. Я украшу твой прилавок такими же изразцами.", "glad"],
			["say", "master", "И людям расскажу, чьи руки мне помогли. Много не обещаю.", "calm"],
			["say", "hero", "Спасибо, уста.", "glad"],
			["wait", 0.4], ["end"],
		],
	},
	"kitob": {
		"cell": "gur",
		"cast": {
			"hero": ["", Vector2(38.0, 31.6), PI, "breathe", 5.0],
			"keeper": ["merchant", Vector2(37.4, 28.8), PI / 2.0, "breathe", 5.0],
			"man": ["citizen2", Vector2(35.0, 29.6), PI, "breathe", 5.0],
			"p0": ["citizen", Vector2(33.6, 32.8), PI, "breathe", 5.0],
			"p1": ["citizen_w", Vector2(34.4, 33.2), PI, "breathe", 5.0],
		},
		"clear": Rect2(0.0, 4.0, 46.0, 34.0),
		"bare": Rect2(0.0, 4.0, 46.0, 34.0),
		"props": {},
		"script": [
			["place", "hero", Vector2(38.6, 30.4), -2.3], ["cam", Vector2(36.8, 28.7), NEAR, 0.0], ["wait", 0.6],
			["say", "keeper", "Тише, брат. Здесь покой, голос не поднимают.", "calm"],
			["say", "keeper", "Видишь того, в коричневом халате? Он унёс книгу смотрителей из ниши.", "sad"],
			["say", "hero", "Забрать?", "calm"],
			["say", "keeper", "Не здесь: тут не место для ссор. Проследи, и за стенами забери.", "calm"],
			["say", "hero", "Он меня и не заметит.", "glad"],
			["wait", 0.3],
			["hide", "keeper"],
			["play"],
			["dark"], ["wait", 0.5],
			["show", "keeper"], ["hide", "man"], ["place", "keeper", Vector2(4.8, 13.6), PI], ["act", "keeper", "breathe", 5.0],
			["place", "hero", Vector2(3.0, 13.6), 0.0], ["act", "hero", "breathe", 5.0], ["cam", Vector2(3.9, 12.7), NEAR, 0.0], ["wait", 0.6],
			["say", "keeper", "Цела. Спасибо, брат. Эти страницы старше нас обоих.", "glad"],
			["say", "keeper", "Под кварталом есть старый ход: от твоего дома прямо к ремесленникам.", "calm"],
			["say", "keeper", "Мне его показал дед, а я показываю тебе. Пользуйся с умом.", "glad"],
			["say", "hero", "Пригодится. Спасибо.", "glad"],
			["wait", 0.4], ["end"],
		],
	},
	"zinda": {
		"cell": "shahizinda",
		"clock": 735.0,
		"cast": {
			"hero": ["", Vector2(33.6, 39.9), PI, "breathe", 5.0],
			"dad": ["citizen", Vector2(31.4, 39.2), 0.0, "breathe", 5.0],
			"kid": ["boy", Vector2(43.6, 16.8), PI, "quake", 9.0],
		},
		"clear": Rect2(24.0, 35.0, 16.0, 9.0),
		"props": {},
		"script": [
			["hide", "kid"], ["cam", Vector2(32.5, 38.4), NEAR, 0.0], ["wait", 0.6],
			["say", "dad", "Брат, помоги. Сын пропал: пошёл за смотрителем к дальним плитам и не вернулся.", "sad"],
			["say", "dad", "Темнеет. Кричу, а тут одно эхо, не пойму, откуда.", "sad"],
			["say", "hero", "Как его зовут?", "calm"],
			["say", "dad", "Жасур. Голос у него звонкий и целый, а эхо глухое и рвётся на куски.", "calm"],
			["say", "hero", "Здесь тихо, слышно всё. Найду. Жди у ворот.", "glad"],
			["wait", 0.3],
			["hide", "dad"],
			["play"],
			["dark"], ["wait", 0.5],
			["show", "dad"], ["show", "kid"], ["place", "dad", Vector2(31.4, 39.3), 0.0], ["act", "dad", "breathe", 5.0],
			["place", "kid", Vector2(32.5, 39.5), PI], ["act", "kid", "breathe", 5.0],
			["place", "hero", Vector2(34.0, 39.7), PI], ["act", "hero", "breathe", 5.0], ["cam", Vector2(32.6, 38.5), NEAR, 0.0], ["wait", 0.6],
			["say", "kid", "Дада! Я звал, а мне стены отвечали.", "sad"],
			["act", "dad", "gather", 2.0], ["face", "dad", 0.0],
			["say", "dad", "Всё, всё. Нашёлся.", "glad"],
			["say", "dad", "Ты вернул мне сына, брат. Возьми: это пчак моего отца.", "calm"],
			["set", "blade", 1.0, 0.5], ["wait", 0.8],
			["say", "dad", "На клинке вязь. Что она значит, я так и не разобрал.", "calm"],
			["say", "dad", "Уста Равшан в квартале мастеров прочтёт и покажет, как с ним обращаться.", "calm"],
			["set", "blade", 0.0, 0.4], ["wait", 0.5],
			["say", "hero", "Спасибо. Зайду к нему.", "glad"],
			["wait", 0.4], ["end"],
		],
	},
	"pchak": {
		"cell": "craft",
		"cast": {
			"ravshan": ["smith", Vector2(46.78, 22.14), PI, "breathe", 5.0],
			"hero": ["", Vector2(50.2, 23.6), PI, "breathe", 5.0],
		},
		"clear": Rect2(41.0, 19.0, 11.0, 7.0),
		"props": {"stake": Vector2(47.9, 23.2)},
		"script": [
			["cam", Vector2(47.6, 22.4), NEAR, 0.0], ["wait", 0.4],
			["act", "ravshan", "slash", 14.0, true], ["wait", 0.35], ["thud", ""], ["wait", 0.5],
			["act", "ravshan", "breathe", 5.0], ["go", "hero", Vector2(49.0, 23.2), 62.0], ["until", "hero"], ["face", "hero", 3.4],
			["say", "hero", "Уста, что на нём написано?", "calm"],
			["go", "ravshan", Vector2(46.9, 23.1), 62.0], ["until", "ravshan"], ["face", "ravshan", 0.0], ["act", "ravshan", "breathe", 5.0],
			["set", "blade", 1.0, 0.5], ["wait", 0.8],
			["say", "ravshan", "Хм. Это не узор, это слова мастера: «Защищай, а не калечь».", "calm"],
			["say", "ravshan", "Бей не остриём, а обухом: тихо, без крови, и человек рухнет без сил.", "calm"],
			["set", "blade", 0.0, 0.4], ["wait", 0.5],
			["say", "ravshan", "Смотри.", "calm"],
			["act", "ravshan", "slash", 11.0, true], ["wait", 0.55], ["thud", ""], ["wait", 0.6], ["act", "ravshan", "breathe", 5.0], ["wait", 0.4],
			["say", "ravshan", "Теперь ты.", "glad"],
			["go", "hero", Vector2(48.95, 23.2), 40.0], ["until", "hero"], ["face", "hero", PI],
			["act", "hero", "slash", 11.0, true], ["wait", 0.55], ["thud", ""], ["wait", 0.7], ["act", "hero", "breathe", 5.0],
			["say", "ravshan", "Вот так. Теперь пчак тебя слушается.", "glad"],
			["say", "hero", "Спасибо, уста.", "glad"],
			["wait", 0.4], ["end"],
		],
	},
	"karvon_hello": {
		"cell": "caravan",
		"cast": {
			"sardor": ["merchant", Vector2(31.4, 26.4), PI / 2.0, "breathe", 5.0],
			"hero": ["", Vector2(35.0, 28.2), PI, "breathe", 5.0],
		},
		"clear": Rect2(26.0, 22.0, 13.0, 9.0),
		"bare": Rect2(29.0, 24.5, 8.0, 5.0),
		"script": [
			["cam", Vector2(32.4, 26.6), NEAR, 0.0], ["wait", 0.5],
			["say", "sardor", "Эх… три верблюда, а вести некому.", "sad"],
			["face", "sardor", 0.5], ["go", "hero", Vector2(33.0, 27.2), 62.0], ["until", "hero"], ["face", "hero", 3.6],
			["act", "sardor", "point", 7.0, true], ["wait", 0.6],
			["say", "sardor", "Эй, парень! Доведёшь мой караван от западной площади?", "calm"],
			["act", "sardor", "breathe", 5.0],
			["say", "hero", "А что в тюках?", "calm"],
			["say", "sardor", "Специи. Дороже моей лавки. В переулках смотри в оба.", "calm"],
			["say", "hero", "Доведу.", "glad"],
			["say", "sardor", "Будешь готов, скажи.", "glad"],
			["wait", 0.3], ["end"],
		],
	},
	"karvon": {
		"cell": "caravan",
		"cast": {
			"hero": ["", Vector2(16.2, 43.0), 0.0, "leadstand", 0.0],
			"thief": ["bandit", Vector2(23.2, 42.2), PI / 2.0, "breathe", 5.0],
			"sardor": ["merchant", Vector2(43.9, 20.2), PI, "breathe", 5.0],
		},
		"clear": Rect2(8.0, 17.0, 50.0, 36.0),
		"props": {"stand": Karvon.STAND, "cover1": Vector2(9.0, 45.55), "cover2": Vector2(5.6, 45.55)},
		"script": [
			["hide", "thief"], ["cam", Vector2(14.0, 43.0), NEAR, 0.0], ["wait", 0.5],
			["say", "hero", "Ну, пошли, длинношеие.", "glad"],
			["play"],
			["dark"], ["wait", 0.5],
			["hide", "thief"], ["place", "hero", Vector2(42.8, 20.9), -0.5], ["act", "hero", "breathe", 5.0], ["place", "sardor", Vector2(43.9, 20.2), PI],
			["cam", Vector2(40.4, 20.2), NEAR, 0.0], ["wait", 0.7],
			["act", "sardor", "point", 7.0, true], ["wait", 0.5],
			["say", "sardor", "Все три пришли. И тюк цел!", "glad"],
			["act", "sardor", "breathe", 5.0],
			["say", "sardor", "Буду возить в твою лавку редкий товар. Раз в три дня.", "calm"],
			["say", "hero", "Договорились.", "glad"],
			["wait", 0.3], ["end"],
		],
	},
	"kuznya": {
		"cell": "craft",
		"cast": {
			"ravshan": ["smith", Vector2(48.55, 22.75), PI, "breathe", 5.0],
			"hero": ["", Vector2(47.6, 22.9), PI, "breathe", 5.0],
		},
		"clear": Rect2(41.0, 19.0, 11.0, 7.0),
		"props": {"bellows": Kuznya.BELLOWS, "bucket": Kuznya.BUCKET, "iron": Vector2(45.4, 22.5), "tool": Vector2(45.4, 23.9), "give": Vector2(45.4, 24.0)},
		"script": [
			["cam", Vector2(45.6, 22.2), NEAR, 0.0], ["wait", 0.6],
			["act", "ravshan", "point", 7.0, true], ["wait", 0.5],
			["say", "ravshan", "Мехи качай ровно: жар держи в зелёном.", "calm"],
			["say", "ravshan", "Раскалится, клади на наковальню и бей в такт.", "calm"],
			["act", "ravshan", "breathe", 5.0],
			["play"],
			["dark"], ["wait", 0.5],
			["place", "hero", Vector2(47.0, 22.75), 2.6], ["act", "hero", "breathe", 5.0], ["place", "ravshan", Vector2(45.35, 23.2), -0.4], ["act", "ravshan", "breathe", 5.0],
			["cam", Vector2(46.4, 22.0), CLOSE, 0.0], ["wait", 0.6],
			["act", "ravshan", "point", 7.0, true], ["wait", 0.4],
			["say", "ravshan", "Крепкий вышел. Держи, твой.", "glad"],
			["act", "ravshan", "breathe", 5.0], ["act", "hero", "lend", 8.0, true], ["set", "give", 1.0, 0.6], ["wait", 0.5], ["cry", "hero", "Крюк с верёвкой!"], ["wait", 1.3],
			["say", "hero", "Теперь скалы в Сиабе мои.", "sly"],
			["set", "give", 0.0, 0.4], ["act", "hero", "breathe", 5.0],
			["say", "ravshan", "Понадобится медь или железо, приходи. Продам.", "calm"],
			["wait", 0.3], ["end"],
		],
	},
	"slums": {
		"cast": {
			"old": ["suvchi", Vector2(28.9, 36.1), 0.0, "lug", 0.0],
			"b1": ["bandit", Vector2(34.3, 36.0), PI, "breathe", 5.0],
			"b2": ["bandit", Vector2(35.0, 36.5), PI, "breathe", 4.6],
			"b3": ["bandit", Vector2(35.5, 35.5), PI, "breathe", 5.4],
			"hero": ["", Vector2(26.6, 35.3), 0.3, "breathe", 5.0],
		},
		"clear": Rect2(25.0, 34.8, 13.0, 3.2),
		"props": {"yoke": Vector2(29.6, 35.5)},
		"script": [
			["cam", Vector2(30.6, 35.4), WIDE, 0.0],
			["go", "old", Vector2(32.3, 36.1), 36.0], ["wait", 1.0],
			["cam", Vector2(32.3, 35.7), NEAR, 2.8], ["wait", 2.0],
			["step", "b1", Vector2(33.62, 36.1), 52.0], ["go", "b2", Vector2(33.2, 35.3), 46.0],
			["until", "old"], ["cam", Vector2(32.8, 35.6), CLOSE, 1.2], ["until", "b2"], ["face", "b2", 2.5], ["wait", 0.5],
			["say", "b1", "Стой, дед. Тут за воду платят Кара-Бурану.", "angry"],
			["say", "old", "Так я же вчера платил…", "sad"],
			["act", "b1", "slash", 15.0, true], ["wait", 0.28],
			["smash", "old", Vector2(33.0, 36.6)], ["act", "old", "flinch", 12.0, true], ["wait", 0.75],
			["act", "old", "quake", 14.0], ["wait", 0.5],
			["act", "b2", "steal", 14.0, true], ["wait", 0.7],
			["go", "b2", Vector2(34.6, 36.75), 80.0], ["until", "b2"], ["face", "b2", 2.7], ["act", "b2", "toss_up", 20.0], ["act", "b1", "laugh", 17.0], ["act", "b3", "laugh", 15.0], ["haha", "b1", 5], ["wait", 1.1],
			["say", "b1", "Вчера было вчера! Ха-ха-ха!", "glad"],
			["wait", 0.4],
			["go", "b2", Vector2(43.0, 36.2), 64.0], ["wait", 0.25], ["go", "b1", Vector2(43.0, 35.7), 62.0], ["go", "b3", Vector2(43.0, 35.2), 66.0], ["wait", 0.9],
			["act", "old", "sink", 10.0, true], ["wait", 1.3],
			["face", "old", 0.5], ["act", "old", "gather", 12.0], ["pick", 3], ["wait", 2.6],
			["go", "hero", Vector2(31.22, 36.12), 112.0], ["until", "hero"], ["face", "hero", 0.0], ["wait", 0.5],
			["say", "hero", "Вставай, отец. Держись за меня.", "calm"],
			["face", "old", PI], ["wait", 0.35],
			["act", "hero", "lend", 9.0, true], ["act", "old", "helped", 9.0, true], ["wait", 1.9],
			["act", "hero", "breathe", 5.0], ["act", "old", "breathe", 4.5], ["wait", 0.5],
			["say", "old", "Спасибо, сынок. Только не лезь к ним: и тебя побьют.", "sad"],
			["say", "hero", "Мне нужен их атаман. Говорят, у него кусок скрижали.", "calm"],
			["say", "old", "Той самой, от дворцовой двери? Зачем она тебе?", "calm"],
			["say", "hero", "За той дверью мой отец.", "calm"],
			["wait", 0.8],
			["say", "old", "Отца ищешь… Тогда помогу, чем могу.", "calm"],
			["say", "old", "Где берлога, я не знаю. Но водоноса они не замечают и болтают при нём обо всём.", "calm"],
			["say", "old", "Возьми мой халат и коромысло. Стой рядом и слушай.", "calm"],
			["face", "old", 2.5], ["act", "old", "offer", 11.0, true], ["wait", 1.9],
			["wear", "hero", "as_saqqo", "yoke"], ["wait", 0.5],
			["act", "old", "breathe", 4.5], ["place", "hero", Vector2(33.3, 36.3), 0.1], ["face", "old", 0.1], ["cam", Vector2(33.0, 35.6), CLOSE, 0.0], ["wait", 1.4],
			["go", "hero", Vector2(39.4, 35.5), 58.0], ["cam", Vector2(34.4, 35.5), NEAR, 2.6], ["wait", 2.9],
			["end"],
		],
	},
	"water": {
		"cell": "slums",
		"cast": {
			"hero": ["as_saqqo", Vector2(43.6, 35.2), 0.1, "yoke", 0.0],
			"b1": ["bandit", Vector2(51.0, 36.0), 0.0, "breathe", 5.0], "b2": ["bandit", Vector2(52.5, 36.1), PI, "breathe", 4.6],
			"b3": ["bandit", Vector2(56.4, 20.6), PI, "breathe", 5.0], "b4": ["bandit", Vector2(57.6, 20.9), PI, "breathe", 4.7],
		},
		"clear": Rect2(26.0, 16.0, 36.0, 25.0),
		"props": {"jugs": Vector2(32.9, 21.6)},
		"script": [
			["cam", Vector2(51.6, 35.6), CLOSE, 0.0], ["wait", 1.1],
			["say", "b1", "Ну и жара. Где этот водонос ходит?", "angry"],
			["cam", Vector2(45.4, 34.9), NEAR, 1.4], ["wait", 1.5],
			["say", "hero", "Иду, иду. Воды на всех хватит.", "sly"],
			["cam", Vector2(47.0, 35.4), WIDE, 0.9], ["wait", 0.9],
			["play"],
			["dark"], ["wait", 0.5],
			["hide", "b1"], ["hide", "b2"], ["hide", "b3"], ["hide", "b4"],
			["wear", "hero", "", "breathe"], ["place", "hero", Vector2(37.4, 24.5), -2.4], ["act", "hero", "crouch", 5.0],
			["place", "b1", Vector2(29.1, 19.3), PI / 2], ["show", "b1"], ["place", "b2", Vector2(32.1, 19.2), 2.6], ["show", "b2"],
			["cam", Vector2(30.6, 18.3), CLOSE, 0.0], ["wait", 1.1],
			["cam", Vector2(34.0, 21.6), WIDE, 1.4], ["wait", 1.5],
			["say", "hero", "Вот он, красный ковёр. Берлога за ним, а у двери сторожа.", "sly"],
			["wait", 0.3], ["end"],
		],
	},
	"bone": {
		"cell": "slums",
		"night": 0.30,
		"cast": {
			"hero": ["", Vector2(37.4, 24.5), -2.4, "crouch", 5.0],
			"b1": ["bandit", Vector2(29.1, 19.3), PI / 2, "breathe", 5.0], "b2": ["bandit", Vector2(32.1, 19.2), 2.6, "breathe", 4.6],
		},
		"clear": Rect2(26.0, 16.0, 36.0, 25.0),
		"bare": Rect2(29.0, 19.4, 7.0, 6.0),
		"props": {"dog": Bone.LAIR, "box0": Bone.BOXES[0], "box1": Bone.BOXES[1], "box2": Bone.BOXES[2], "box3": Bone.BOXES[3], "box4": Bone.BOXES[4], "box5": Bone.BOXES[5], "jug1": Bone.JUGS["b1"], "jug2": Bone.JUGS["b2"]},
		"script": [
			["cam", Vector2(30.6, 18.3), CLOSE, 0.0], ["wait", 1.2],
			["say", "b1", "Смотри в оба. Атаман никого не ждёт.", "angry"],
			["face", "b2", PI / 2], ["cam", Vector2(36.8, 22.9), CLOSE, 1.5], ["wait", 1.6],
			["say", "hero", "Двое и пёс. Кость у меня есть, праща тоже.", "sly"],
			["act", "hero", "breathe", 5.0], ["cam", Vector2(33.0, 20.8), WIDE, 1.0], ["wait", 1.0],
			["play"],
			["cam", Vector2(30.9, 18.4), CLOSE, 0.8], ["step", "hero", Vector2(30.9, 19.15), 66.0], ["until", "hero"], ["face", "hero", -PI / 2], ["act", "hero", "steal", 7.0], ["wait", 0.7],
			["act", "hero", "breathe", 5.0],
			["slam", Vector2(30.8, 18.4)], ["wait", 0.6],
			["end"],
		],
	},
	"ataman": {
		"hall": true,
		"cell": "slums",
		"night": 0.05,
		"cast": {
			"hero": ["", Vector2(11.0, 11.0), -PI / 2, "breathe", 5.0],
			"kara": ["bandit", Vector2(11.0, 4.6), PI / 2, "breathe", 4.0],
		},
		"clear": Rect2(0.0, 0.0, 1.0, 1.0),
		"script": [
			["cam", Vector2(11.0, 3.9), CLOSE, 0.0], ["wait", 1.0], ["act", "kara", "sip", 7.0], ["wait", 1.2],
			["cam", Vector2(11.0, 5.4), WIDE, 1.3], ["step", "hero", Vector2(11.0, 8.4), 72.0], ["until", "hero"], ["act", "kara", "breathe", 4.0], ["wait", 0.5],
			["say", "kara", "Ты не из моих. Кто пустил?", "calm"],
			["cam", Vector2(11.0, 7.6), CLOSE, 0.8], ["wait", 0.8],
			["say", "hero", "Сам прошёл. Мне нужен твой кусок скрижали.", "calm"],
			["cam", Vector2(11.0, 3.9), CLOSE, 0.7], ["wait", 0.7], ["act", "kara", "laugh", 15.0], ["haha", "kara", 4], ["wait", 1.5],
			["act", "kara", "breathe", 4.0], ["say", "kara", "Так подойди и возьми.", "angry"], ["cam", Vector2(11.0, 6.0), WIDE, 0.8], ["wait", 0.8],
			["end"],
		],
	},
	"registan": {
		"cast": {
			"g1": ["guard", Vector2(58.5, 19.55), PI / 2, "breathe", 5.0],
			"g2": ["guard", Vector2(60.4, 19.5), PI / 2, "breathe", 4.6],
			"bahrom": ["bahrom", Vector2(50.7, 22.62), 0.0, "balance", 0.0],
			"c1": ["citizen", Vector2(50.4, 24.3), -1.0, "look", 2.0],
			"c2": ["citizen_w", Vector2(51.6, 24.75), -0.9, "look", 1.7],
			"c3": ["citizen2", Vector2(52.75, 24.3), -1.1, "look", 2.2],
			"hero": ["", Vector2(55.9, 21.9), -0.4, "breathe", 5.0],
		},
		"clear": Rect2(48.0, 17.0, 14.0, 10.0),
		"script": [
			["lift", "bahrom", ROPE, 0.0],
			["cam", Vector2(57.0, 20.9), WIDE, 0.0],
			["go", "hero", Vector2(59.35, 20.75), 74.0], ["wait", 0.8],
			["cam", Vector2(59.2, 20.0), NEAR, 1.9], ["until", "hero"], ["face", "hero", -1.5],
			["step", "g1", Vector2(58.95, 19.85), 40.0], ["wait", 0.35], ["face", "g1", 1.15], ["face", "g2", 2.0], ["act", "g1", "halt", 15.0, true], ["wait", 0.8],
			["say", "g1", "Стой! Посторонним вход запрещён!", "angry"],
			["step", "hero", Vector2(58.8, 21.35), 48.0], ["until", "hero"], ["face", "hero", -1.2], ["wait", 0.8],
			["act", "g1", "breathe", 5.0],
			["go", "bahrom", Vector2(54.5, 22.62), 44.0],
			["cam", Vector2(53.4, 21.7), NEAR, 2.6], ["wait", 0.9], ["face", "hero", 2.9], ["until", "bahrom"],
			["act", "bahrom", "teeter", 11.0], ["wait", 1.5],
			["act", "bahrom", "topple", 17.0, true], ["wait", 0.2], ["drop", "bahrom", 0.42], ["wait", 0.42], ["thud", "bahrom"], ["wait", 0.7],
			["act", "bahrom", "ankle", 14.0], ["face", "bahrom", 0.5], ["cry", "c2", "Ах!"], ["face", "c1", 0.0], ["face", "c2", -0.5], ["face", "c3", -0.4], ["act", "c1", "breathe", 5.0], ["act", "c2", "breathe", 5.0], ["act", "c3", "breathe", 5.0],
			["cam", Vector2(54.8, 22.0), CLOSE, 1.6], ["wait", 1.2],
			["say", "bahrom", "Ай, нога! А вечером моё выступление…", "sad"],
			["go", "hero", Vector2(55.72, 22.95), 104.0], ["until", "hero"], ["face", "hero", 3.0], ["wait", 0.4],
			["act", "bahrom", "beg", 14.0], ["wait", 0.5],
			["say", "bahrom", "Друг, выйди вместо меня! Этот канат ведёт прямо к крыше караульни.", "calm"],
			["face", "hero", -0.6], ["cam", Vector2(59.0, 19.9), NEAR, 1.7], ["wait", 2.5],
			["cam", Vector2(54.9, 22.0), CLOSE, 1.3], ["wait", 1.3], ["face", "hero", 3.0], ["wait", 0.3],
			["say", "hero", "К крыше караульни, говоришь? Давай костюм.", "glad"],
			["act", "hero", "lend", 9.0, true], ["act", "bahrom", "helped", 9.0, true], ["wait", 1.9],
			["act", "hero", "breathe", 5.0], ["act", "bahrom", "offer", 11.0, true], ["wait", 1.5],
			["wear", "hero", "as_dorboz", "tight"], ["wait", 0.46],
			["place", "hero", Vector2(55.3, 22.62), 0.0], ["lift", "hero", ROPE, 0.0], ["dress", "bahrom", "shirt"], ["place", "bahrom", Vector2(53.4, 23.55), -0.7], ["act", "bahrom", "breathe", 4.6],
			["act", "c1", "look", 2.0], ["act", "c2", "look", 1.7], ["act", "c3", "look", 2.2],
			["cam", Vector2(55.6, 21.4), NEAR, 0.0], ["wait", 0.7],
			["go", "hero", Vector2(60.4, 22.62), 46.0], ["cam", Vector2(58.8, 20.6), NEAR, 4.6], ["wait", 4.6],
			["end", Vector2(58.8, 21.4)],
		],
	},
	"wire": {
		"cell": "registan",
		"night": 0.12,
		"cast": {
			"hero": ["as_dorboz", Vector2(50.0, 29.3), 0.0, "tight", 0.0],
			"bahrom": ["shirt", Vector2(50.9, 31.4), -1.8, "breathe", 4.6],
			"g1": ["guard", Vector2(58.5, 19.7), PI / 2, "breathe", 5.0], "g2": ["guard", Vector2(60.4, 19.5), PI / 2, "breathe", 4.6],
			"c1": ["citizen", Wire.CROWD["c1"], -PI / 2, "look", 1.8], "c2": ["citizen_w", Wire.CROWD["c2"], -PI / 2, "look", 2.0], "c3": ["citizen2", Wire.CROWD["c3"], -PI / 2, "look", 1.7],
			"c4": ["citizen_w", Wire.CROWD["c4"], -PI / 2, "look", 1.6], "c5": ["citizen", Wire.CROWD["c5"], -PI / 2, "look", 2.1], "c6": ["citizen2", Wire.CROWD["c6"], -PI / 2, "look", 1.9], "c7": ["citizen_w", Wire.CROWD["c7"], -PI / 2, "look", 1.8],
		},
		"clear": Rect2(48.0, 17.0, 14.0, 15.0),
		"bare": Rect2(50.5, 22.5, 8.9, 0.22),
		"props": {"wire0": Vector2(55.0, 29.25), "wire0a": Vector2(49.5, 29.35), "wire0b": Vector2(60.5, 29.35), "wire1": Vector2(55.0, 25.95), "wire1a": Vector2(49.5, 26.05), "wire1b": Vector2(60.5, 26.05), "wire2": Vector2(55.0, 22.57), "window": Vector2(60.5, 17.2)},
		"script": [
			["lift", "hero", ROPE, 0.0],
			["cam", Vector2(51.6, 28.6), NEAR, 0.0], ["wait", 1.3],
			["say", "bahrom", "Держи шест ровно. А заскучают, удиви их!", "glad"],
			["cam", Vector2(54.0, 27.7), WIDE, 1.5], ["wait", 1.5],
			["play"],
			["cam", Vector2(58.8, 16.4), NEAR, 0.7], ["face", "hero", -1.7], ["wait", 0.5],
			["act", "hero", "somersault", 21.0, true], ["go", "hero", Vector2(59.4, 17.4), 290.0], ["lift", "hero", 58.0, 0.45], ["wait", 0.95], ["act", "hero", "crouch", 5.0], ["face", "hero", 0.3], ["slam", Vector2(59.4, 16.2)], ["wait", 0.7],
			["say", "hero", "Вот и крыша караульни. Окно открыто.", "sly"],
			["wait", 0.2], ["end", Vector2(58.8, 21.4)],
		],
	},
	"barrack": {
		"hall": true,
		"cell": "registan",
		"night": 0.24,
		"cast": {
			"hero": ["", Vector2(2.4, 10.4), 0.0, "breathe", 5.0],
			"s1": ["guard", Barrack.BEDS["s1"][0], 0.0, "die", 60.0, true], "s2": ["guard", Barrack.BEDS["s2"][0], PI, "die", 60.0, true], "s3": ["guard", Barrack.BEDS["s3"][0], 0.0, "die", 60.0, true], "s4": ["guard", Barrack.BEDS["s4"][0], 0.0, "die", 60.0, true], "s5": ["guard", Barrack.BEDS["s5"][0], 0.0, "die", 60.0, true], "s6": ["guard", Barrack.BEDS["s6"][0], PI, "die", 60.0, true], "s7": ["guard", Barrack.BEDS["s7"][0], 0.0, "die", 60.0, true], "s8": ["guard", Barrack.BEDS["s8"][0], PI, "die", 60.0, true], "s9": ["guard", Barrack.BEDS["s9"][0], 0.0, "die", 60.0, true],
		},
		"clear": Rect2(0.0, 0.0, 1.0, 1.0),
		"props": {"key": Barrack.KEY, "cage": Barrack.CAGE, "piece3": Vector2(11.0, 11.9), "eyes": Vector2(11.0, 10.6)},
		"script": [
			["lift", "hero", 260.0, 0.0], ["cam", Vector2(3.6, 9.0), NEAR, 0.0], ["wait", 0.9], ["drop", "hero", 0.5], ["act", "hero", "crouch", 5.0], ["wait", 0.5], ["thud", "hero"], ["wait", 0.9],
			["cam", Vector2(8.6, 7.6), NEAR, 1.6], ["wait", 1.6],
			["say", "hero", "Спят… А храпит-то как! Под такой храп хоть пляши.", "sly"],
			["act", "hero", "breathe", 5.0], ["cam", Vector2(18.4, 1.8), NEAR, 1.4], ["wait", 2.1], ["cam", Vector2(11.0, 1.8), NEAR, 1.0], ["wait", 1.6],
			["cam", Vector2(8.4, 4.85), 1.2, 1.0], ["wait", 1.0],
			["play"],
			["set", "cage", 1.0, 0.7], ["cam", Vector2(11.0, 1.3), CLOSE, 0.8], ["act", "hero", "steal", 6.0], ["wait", 1.0],
			["set", "got", 1.0, 0.0], ["step", "hero", Vector2(12.4, 1.7), 66.0], ["until", "hero"], ["face", "hero", 1.57], ["act", "hero", "breathe", 5.0], ["set", "up", 1.0, 1.0], ["wait", 1.6],
			["say", "hero", "Третий кусок!", "glad"],
			["set", "up", 0.0, 0.4], ["wait", 0.5], ["slam", Vector2(11.0, 11.0)], ["wait", 0.5], ["act", "hero", "alert", 10.0, true],
			["dark"], ["wait", 0.5], ["hide", "s1"], ["hide", "s2"], ["hide", "s3"], ["hide", "s4"], ["hide", "s5"], ["hide", "s6"], ["hide", "s7"], ["hide", "s8"], ["hide", "s9"], ["set", "beds", 1.0, 0.0], ["set", "eyes", 1.0, 0.8], ["cam", Vector2(11.0, 8.8), NEAR, 0.0], ["wait", 1.5], ["slam", Vector2(11.0, 10.6)], ["wait", 0.8],
			["say", "hero", "Вся стража разбежалась… Так вот какой у них начальник!", "fear"],
			["cam", Vector2(11.0, 6.8), WIDE, 0.8], ["wait", 0.8], ["set", "eyes", 0.0, 0.3], ["wait", 0.3],
			["end"],
		],
	},
	"observatory": {
		"night": 0.07,
		"cast": {
			"star": ["yulduzchi", Vector2(30.75, 5.4), 2.7, "breathe", 4.4],
			"boy": ["shogird", Vector2(29.3, 5.8), -0.3, "breathe", 5.4],
			"hero": ["", Vector2(35.6, 9.8), -2.2, "breathe", 5.0],
		},
		"clear": Rect2(24.0, 2.0, 16.0, 12.0),
		"props": {"stardoor": Vector2(32.0, 3.92), "map": Vector2(29.2, 7.05)},
		"script": [
			["set", "gate", 1.0, 0.0],
			["cam", Vector2(31.2, 6.6), WIDE, 0.0], ["wait", 0.6],
			["cam", Vector2(30.6, 5.5), NEAR, 1.8], ["wait", 1.5],
			["say", "star", "Опять все звёзды перепутал! Бездарь!", "angry"],
			["act", "star", "rip", 13.0, true], ["wait", 0.55], ["set", "rip", 1.0, 1.5], ["step", "boy", Vector2(28.7, 6.05), 50.0], ["wait", 0.9],
			["act", "star", "banish", 14.0, true], ["face", "boy", -0.3], ["wait", 0.35],
			["say", "star", "Вон отсюда!", "angry"],
			["go", "star", Vector2(32.0, 4.12), 52.0], ["until", "star"], ["hide", "star"], ["wait", 0.25],
			["set", "gate", 0.0, 0.22], ["wait", 0.2], ["slam", Vector2(32.0, 4.0)], ["wait", 0.9],
			["cam", Vector2(28.9, 5.9), CLOSE, 1.8], ["go", "boy", Vector2(28.0, 6.4), 26.0], ["until", "boy"], ["face", "boy", 0.5], ["act", "boy", "wail", 14.0], ["wait", 2.6],
			["act", "boy", "scrape", 12.0], ["wait", 2.0],
			["go", "hero", Vector2(30.4, 6.5), 86.0], ["wait", 0.6],
			["say", "boy", "Он порвал мою карту… и запер дверь.", "sad"],
			["until", "hero"], ["face", "hero", 2.9], ["wait", 0.5],
			["say", "hero", "Не плачь. Сложим её вместе.", "calm"],
			["act", "hero", "kneel", 4.0], ["wait", 0.7], ["set", "mend", 1.0, 2.8], ["wait", 2.7],
			["set", "glow", 1.0, 0.9], ["act", "boy", "breathe", 5.4], ["wait", 1.4],
			["act", "hero", "breathe", 5.0], ["face", "hero", -2.5], ["wait", 0.3],
			["say", "boy", "Целая! Смотри, такие же круги есть и на небе!", "glad"],
			["face", "boy", 0.2], ["act", "boy", "aim_up", 12.0, true], ["wait", 0.5], ["set", "sky", 1.0, 1.6], ["cam", Vector2(29.4, 4.6), NEAR, 2.2], ["wait", 2.6],
			["say", "boy", "Поставь круги как на небе, и дверь откроется.", "calm"],
			["wait", 1.0], ["set", "sky", 0.0, 1.1], ["act", "boy", "breathe", 5.4], ["wait", 0.7],
			["cam", Vector2(31.4, 5.2), NEAR, 1.6], ["go", "hero", Vector2(32.05, 4.75), 64.0], ["until", "hero"], ["face", "hero", -1.57], ["wait", 1.3],
			["end"],
		],
	},
	"rings": {
		"cell": "observatory",
		"night": 0.07,
		"cast": {
			"hero": ["", Vector2(28.1, 11.9), -0.6, "breathe", 5.0],
			"boy": ["shogird", Rings.BOY, 0.3, "breathe", 5.4],
		},
		"clear": Rect2(23.0, 3.0, 18.0, 12.0),
		"bare": Rect2(23.0, 5.0, 18.0, 9.0),
		"props": {"stardoor": Vector2(32.0, 3.92)},
		"script": [
			["cam", Vector2(29.6, 9.4), NEAR, 0.0], ["wait", 0.8], ["act", "boy", "aim_up", 12.0, true], ["wait", 0.7],
			["cam", Rings.EYE, WIDE, 1.5], ["slam", Vector2(30.2, 9.2)], ["slam", Vector2(33.8, 9.4)], ["set", "rise", 1.0, 1.3], ["wait", 1.7],
			["say", "hero", "Прямо в полу! Вот это круги…", "sly"],
			["act", "boy", "breathe", 5.4],
			["say", "boy", "Начни с большого, он тянет за собой средний!", "glad"],
			["wait", 0.2],
			["play"],
			["dark"], ["wait", 0.45], ["set", "gate", 0.0, 0.0], ["cam", Vector2(32.0, 5.6), NEAR, 0.0], ["place", "hero", Vector2(31.2, 7.4), -1.2], ["act", "hero", "breathe", 5.0], ["place", "boy", Vector2(30.2, 7.3), -0.9], ["wait", 1.0],
			["set", "gate", 1.0, 1.2], ["slam", Vector2(32.0, 4.4)], ["wait", 1.3],
			["act", "boy", "aim_up", 12.0, true],
			["say", "boy", "Открылась! Ты читаешь небо лучше него!", "glad"],
			["act", "boy", "breathe", 5.4], ["face", "hero", 2.9], ["wait", 0.4],
			["say", "hero", "Жди тут, малыш. Дальше я сам.", "calm"],
			["go", "hero", Vector2(32.0, 4.2), 72.0], ["until", "hero"], ["wait", 0.2],
			["end", Vector2(32.0, 5.2)],
		],
	},
	"moon": {
		"hall": true,
		"cell": "observatory",
		"night": 0.3,
		"cast": {
			"hero": ["", Vector2(12.6, 11.5), -PI / 2, "breathe", 5.0],
			"star": ["yulduzchi", Vector2(11.0, 8.4), 0.6, "breathe", 4.4],
		},
		"clear": Rect2(0.0, 0.0, 1.0, 1.0),
		"bare": Rect2(0.5, 1.2, 21.0, 10.0),
		"props": {"window": Moon.WINDOW, "mirror0": Moon.MIRRORS[0], "mirror1": Moon.MIRRORS[1], "mirror2": Moon.MIRRORS[2], "mirror3": Moon.MIRRORS[3], "globe": Moon.GLOBE, "scope": Moon.SCOPE, "trunk": Moon.CHEST, "perch": Moon.OWL, "slab4": Moon.GOAL, "piece4": Vector2(11.0, 11.9)},
		"script": [
			["hide", "star"], ["cam", Vector2(11.4, 8.4), NEAR, 0.0], ["wait", 0.8], ["go", "hero", Moon.START, 60.0], ["until", "hero"], ["wait", 0.4],
			["cam", Vector2(5.2, 1.7), NEAR, 1.6], ["wait", 2.2], ["cam", Vector2(11.0, 2.2), NEAR, 1.2], ["wait", 1.7],
			["say", "hero", "Скрижаль! Закрыта, как бутон. Ей нужен свет.", "calm"],
			["cam", Vector2(15.4, 3.8), NEAR, 1.2], ["wait", 1.8],
			["say", "hero", "А эту птичку лучше не будить.", "sly"],
			["cam", Moon.EYE, Moon.FAR, 1.0], ["wait", 1.0],
			["play"],
			["dark"], ["wait", 0.5], ["place", "hero", Vector2(12.3, 2.7), 2.9], ["act", "hero", "breathe", 5.0], ["cam", Vector2(11.4, 1.5), CLOSE, 0.0], ["wait", 0.7],
			["set", "bloom", 1.0, 1.2], ["wait", 1.6],
			["act", "hero", "steal", 6.0], ["wait", 0.7], ["set", "got", 1.0, 0.0], ["face", "hero", 1.57], ["act", "hero", "breathe", 5.0], ["set", "up", 1.0, 1.0], ["wait", 1.4],
			["say", "hero", "Четвёртый! Теперь все части мои.", "glad"],
			["set", "up", 0.0, 0.4], ["wait", 0.4],
			["cam", Vector2(15.2, 3.4), NEAR, 0.8], ["set", "owl", 1.0, 0.0], ["slam", Vector2(15.2, 4.8)], ["wait", 1.4],
			["cam", Vector2(11.4, 6.0), WIDE, 0.9], ["set", "fly", 1.0, 1.3], ["act", "hero", "alert", 10.0, true], ["wait", 1.3], ["slam", Vector2(11.0, 7.4)], ["wait", 0.6],
			["say", "star", "Угу-у! Кто трогал мою луну?!", "angry"],
			["say", "hero", "Так звездочёт и есть сова!", "fear"],
			["wait", 0.2], ["end"],
		],
	},
	"palace": {
		"cast": {
			"emir": ["emir", Vector2(32.0, 6.5), PI / 2, "toast", 13.0],
			"s1": ["citizen2", Vector2(20.0, 13.6), 0.0, "tray", 0.0],
			"s2": ["citizen2", Vector2(44.0, 8.55), PI, "tray", 0.0],
			"q1": ["merchant", Vector2(27.55, 9.55), 1.2, "sip", 5.0],
			"q2": ["changer", Vector2(28.7, 9.5), 1.5, "sip", 4.2],
			"q3": ["citizen", Vector2(29.85, 9.55), 1.0, "sip", 4.7],
			"q4": ["citizen", Vector2(34.15, 9.55), 2.1, "sip", 4.4],
			"q5": ["cook", Vector2(35.3, 9.5), 1.6, "sip", 5.1],
			"q6": ["captain", Vector2(36.45, 9.55), 1.9, "sip", 4.0],
			"hero": ["", Vector2(32.0, 20.6), -1.57, "breathe", 5.0],
		},
		"clear": Rect2(18.0, 2.0, 28.0, 21.0),
		"props": {"biggate": Vector2(32.0, 16.1), "slab": Vector2(32.0, 18.45), "feast1": Vector2(28.7, 10.25), "feast2": Vector2(35.3, 10.25)},
		"script": [
			["lift", "emir", 15.0, 0.0], ["cam", Vector2(32.0, 17.2), WIDE, 0.0],
			["go", "hero", Vector2(32.0, 18.45), 62.0], ["wait", 0.7],
			["cam", Vector2(32.0, 16.6), NEAR, 2.0], ["until", "hero"], ["wait", 0.5],
			["set", "four", 1.0, 2.0], ["wait", 2.9],
			["set", "join", 1.0, 1.3], ["wait", 1.28], ["slam", Vector2(32.0, 16.2)], ["set", "flash", 1.0, 0.8], ["set", "hum", 1.0, 0.5], ["wait", 1.7],
			["set", "big", 1.0, 1.9], ["wait", 0.4], ["cam", Vector2(32.0, 14.4), NEAR, 2.4], ["wait", 1.9], ["set", "hum", 0.0, 0.6],
			["wear", "hero", "as_citizen2", "tray_hold"], ["wait", 0.46],
			["place", "hero", Vector2(24.1, 12.6), 0.0], ["set", "nogate", 1.0, 0.0], ["go", "s1", Vector2(43.0, 13.6), 48.0], ["go", "s2", Vector2(22.0, 8.55), 44.0],
			["cam", Vector2(32.0, 8.4), WIDE, 0.0], ["wait", 1.6], ["go", "hero", Vector2(28.6, 12.2), 44.0],
			["cam", Vector2(32.0, 6.9), CLOSE, 2.4], ["wait", 2.3], ["haha", "emir", 5], ["wait", 0.7],
			["say", "emir", "Пейте, гости! Весь Самарканд у моих ног! Ха-ха-ха!", "glad"],
			["until", "hero"], ["face", "hero", 0.05], ["act", "hero", "tray_hold", 5.0], ["cam", Vector2(29.3, 11.7), CLOSE, 1.7], ["wait", 2.0],
			["act", "hero", "tray_hold", 22.0], ["cry", "hero", "дзынь…"], ["wait", 1.5],
			["say", "hero", "Вот ты где.", "angry"],
			["wait", 0.6], ["cam", Vector2(31.4, 6.3), NEAR, 1.4], ["wait", 1.2],
			["say", "emir", "Эй, слуга! Чай остыл. Живо неси свежий!", "sly"],
			["act", "hero", "tray", 0.0], ["go", "hero", Vector2(22.6, 12.2), 62.0], ["cam", Vector2(27.0, 9.6), WIDE, 2.2], ["wait", 2.4],
			["end", Vector2(32.0, 12.0)],
		],
	},
	"tray": {
		"cell": "palace",
		"cast": {
			"emir": ["emir", Vector2(32.0, 6.5), PI / 2, "toast", 13.0],
			"hero": ["as_citizen2", Vector2(20.7, 9.3), PI, "tray_hold", 5.0],
			"cook": ["cook", Vector2(19.2, 9.2), 0.0, "breathe", 5.0],
			"g1": ["guard", Tray.EYES["g1"][0], -PI / 2, "breathe", 5.0], "g2": ["guard", Tray.EYES["g2"][0], 2.2, "breathe", 4.6], "cap": ["captain", Tray.EYES["cap"][0], 0.5, "breathe", 4.8],
			"tipsy": ["merchant", Tray.WALKERS["tipsy"][0], PI / 2, "breathe", 5.0], "s1": ["citizen2", Tray.WALKERS["s1"][0], 0.0, "tray", 0.0], "juggler": ["dorboz", Tray.WALKERS["juggler"][0], 0.0, "beckon", 5.0],
			"m1": ["dervish", Vector2(25.4, 8.0), 1.2, "breathe", 5.0], "m2": ["elder", Vector2(27.5, 7.9), PI / 2, "breathe", 4.6], "m3": ["citizen", Vector2(28.7, 8.1), 1.8, "breathe", 5.2],
			"q1": ["merchant", Vector2(25.5, 9.95), 1.2, "sip", 5.0], "q2": ["changer", Vector2(26.7, 9.9), 1.6, "sip", 4.2], "q3": ["citizen", Vector2(27.9, 9.95), 1.9, "sip", 4.7],
			"q4": ["elder", Vector2(29.3, 9.9), 1.3, "sip", 4.1], "q5": ["cook", Vector2(30.5, 9.95), 1.6, "sip", 5.1], "q6": ["citizen", Vector2(33.4, 9.95), 1.4, "sip", 4.4],
			"q7": ["changer", Vector2(34.6, 9.9), 1.7, "sip", 4.9], "q8": ["merchant", Vector2(36.3, 9.95), 1.3, "sip", 4.3], "q9": ["elder", Vector2(37.5, 9.9), 1.5, "sip", 5.2], "q10": ["citizen", Vector2(38.7, 9.95), 1.9, "sip", 4.6],
		},
		"clear": Rect2(16.0, 2.0, 32.0, 21.0),
		"bare": Rect2(18.2, 4.6, 2.0, 1.4),
		"props": {"feast1": Tray.TABLES["feast1"], "feast2": Tray.TABLES["feast2"], "feast3": Tray.TABLES["feast3"], "feast4": Tray.TABLES["feast4"], "dutar": Vector2(25.4, 8.02), "doira": Vector2(27.5, 7.92), "dutar2": Vector2(28.7, 8.12)},
		"script": [
			["lift", "emir", 15.0, 0.0], ["cam", Vector2(21.0, 8.5), CLOSE, 0.0], ["wait", 1.1],
			["act", "cook", "point", 5.0], ["wait", 0.5],
			["say", "cook", "Пиалы полные до краёв. Неси ровно, не беги!", "calm"],
			["face", "hero", 0.3], ["act", "cook", "breathe", 5.0], ["cam", Vector2(32.0, 7.6), WIDE, 2.4], ["wait", 2.8],
			["cam", Vector2(21.4, 8.6), CLOSE, 1.2], ["wait", 1.2],
			["say", "hero", "Ровно так ровно. Лишь бы стража не пригляделась.", "sly"],
			["cam", Vector2(27.0, 9.4), WIDE, 0.8], ["wait", 0.8],
			["play"],
			["act", "cap", "breathe", 5.0], ["cam", Vector2(32.6, 5.9), CLOSE, 0.9], ["go", "hero", Vector2(32.75, 8.0), 46.0], ["until", "hero"], ["face", "hero", -2.75], ["act", "hero", "tray_hold", 5.0], ["wait", 0.6],
			["act", "emir", "sip", 5.0], ["wait", 1.6],
			["say", "emir", "Донёс! Прежний и половины не доносил.", "glad"],
			["act", "emir", "breathe", 5.0], ["face", "cap", 2.8], ["wait", 0.4],
			["say", "emir", "Капитан! После пира ко мне в покои никого не пускать.", "calm"],
			["cam", Vector2(32.4, 6.6), CLOSE, 0.6], ["face", "hero", 1.2], ["wait", 0.6],
			["say", "hero", "В покои, значит…", "sly"],
			["wait", 0.3], ["end", Vector2(32.0, 12.0)],
		],
	},
	"lamps": {
		"cell": "palace",
		"cast": {
			"hero": ["", Vector2(18.9, 9.2), 0.0, "crouch", 5.0],
			"n1": ["watch", Vector2(24.6, 6.4), 0.0, "breathe", 5.0], "n2": ["watch", Vector2(32.0, 13.6), PI, "breathe", 4.6], "n3": ["watch", Vector2(45.3, 9.0), PI, "breathe", 4.8],
		},
		"clear": Rect2(16.0, 2.0, 32.0, 21.0),
		"bare": Rect2(18.2, 4.6, 27.0, 1.1),
		"props": {"feast1": Lamps.TABLES["feast1"], "feast2": Lamps.TABLES["feast2"], "lamp0": Lamps.LAMPS[0], "lamp1": Lamps.LAMPS[1], "lamp2": Lamps.LAMPS[2], "lamp3": Lamps.LAMPS[3], "lamp4": Lamps.LAMPS[4], "lamp5": Lamps.LAMPS[5]},
		"script": [
			["cam", Vector2(44.0, 8.0), CLOSE, 0.0], ["wait", 1.3],
			["say", "n3", "Гости разошлись. К беку в покои никого!", "calm"],
			["cam", Vector2(32.0, 8.6), WIDE, 2.6], ["wait", 2.7],
			["cam", Vector2(21.4, 8.4), CLOSE, 1.4], ["step", "hero", Vector2(19.5, 9.2), 40.0], ["wait", 1.5], ["act", "hero", "crouch", 5.0],
			["say", "hero", "Светло, как днём… Ничего, это поправимо.", "sly"],
			["cam", Vector2(27.4, 9.5), WIDE, 0.8], ["wait", 0.8],
			["play"],
			["cam", Vector2(44.4, 8.2), CLOSE, 0.7], ["go", "hero", Vector2(47.4, 9.0), 70.0], ["wait", 1.0], ["hide", "hero"], ["wait", 0.3], ["slam", Vector2(47.0, 8.8)], ["wait", 0.6],
			["end", Vector2(45.0, 9.0)],
		],
	},
	"chamber": {
		"hall": true,
		"cell": "palace",
		"night": 0.05,
		"cast": {
			"hero": ["", Vector2(11.0, 11.0), -PI / 2, "breathe", 5.0],
			"emir": ["emir", Vector2(11.0, 4.4), -PI / 2, "breathe", 4.0],
		},
		"clear": Rect2(0.0, 0.0, 1.0, 1.0),
		"script": [
			["cam", Vector2(13.4, 3.0), NEAR, 0.0], ["wait", 1.6],
			["cam", Vector2(11.0, 5.0), WIDE, 1.5], ["step", "hero", Vector2(11.0, 7.4), 60.0], ["until", "hero"], ["wait", 0.4],
			["say", "emir", "Я же велел никого не пускать.", "angry"],
			["cam", Vector2(11.0, 6.4), CLOSE, 0.8], ["wait", 0.8],
			["face", "hero", -0.35], ["wait", 0.2],
			["say", "hero", "Чай принёс. Свежий, как просили.", "sly"],
			["cam", Vector2(11.0, 3.8), CLOSE, 0.8], ["face", "emir", PI / 2], ["face", "hero", -PI / 2], ["wait", 1.2],
			["step", "emir", Vector2(11.0, 5.0), 34.0], ["until", "emir"], ["wait", 0.5],
			["say", "emir", "Постой… Я знаю эти глаза. Ты её сын!", "fear"],
			["cam", Vector2(11.0, 6.4), CLOSE, 0.8], ["wait", 0.8],
			["face", "hero", -0.35], ["wait", 0.2],
			["say", "hero", "Где мой отец?", "angry"],
			["cam", Vector2(11.0, 3.8), CLOSE, 0.7], ["wait", 0.7], ["face", "hero", -PI / 2], ["act", "emir", "toast", 13.0], ["haha", "emir", 5], ["wait", 1.5],
			["say", "emir", "Отец? Спроси у моей сабли!", "glad"],
			["act", "emir", "breathe", 4.0], ["cam", Vector2(11.0, 6.0), WIDE, 0.7], ["wait", 0.7],
			["end"],
		],
	},
	"nigora": {
		"cell": "palace",
		"night": 0.14,
		"cast": {
			"emir": ["emir", Vector2(34.4, 9.3), 2.6, "die", 60.0, true],
			"nigora": ["nigora", Vector2(36.6, 4.75), PI / 2, "breathe", 5.0],
			"hero": ["", Vector2(32.6, 8.7), 0.3, "breathe", 6.0],
		},
		"clear": Rect2(18.0, 2.0, 28.0, 21.0),
		"props": {"curtain": Vector2(36.6, 4.9), "irondoor": Vector2(30.0, 4.12)},
		"script": [
			["act", "emir", "die", 40.0, true],
			["cam", Vector2(33.4, 7.6), WIDE, 0.0], ["wait", 1.5],
			["set", "curtain", 1.0, 0.5], ["wait", 0.6], ["face", "hero", -0.9], ["cam", Vector2(35.4, 6.4), NEAR, 1.6], ["wait", 1.0],
			["step", "nigora", Vector2(36.6, 5.35), 30.0], ["until", "nigora"], ["set", "curtain", 0.12, 0.9], ["face", "nigora", 2.3], ["act", "nigora", "plead", 13.0], ["wait", 1.4],
			["go", "nigora", Vector2(35.2, 6.7), 40.0], ["until", "nigora"], ["face", "nigora", 2.6], ["act", "nigora", "plead", 13.0],
			["step", "hero", Vector2(33.6, 7.0), 46.0], ["cam", Vector2(34.5, 6.5), CLOSE, 1.7], ["until", "hero"], ["face", "hero", -0.15], ["wait", 0.7],
			["act", "nigora", "bared", 10.0, true], ["wait", 1.3],
			["say", "nigora", "Нас тут держат взаперти и бьют…", "sad"],
			["act", "nigora", "plead", 13.0], ["wait", 0.5],
			["say", "nigora", "Помоги нам, спаси нас!", "sad"],
			["face", "nigora", -2.7], ["act", "nigora", "point", 8.0, true], ["wait", 0.5], ["face", "hero", -2.5],
			["cam", Vector2(30.6, 5.6), NEAR, 1.4], ["wait", 1.3], ["set", "rattle", 1.0, 0.0], ["slam", Vector2(30.0, 4.3)], ["set", "rattle", 0.0, 0.7], ["wait", 1.0],
			["set", "rattle", 1.0, 0.0], ["slam", Vector2(30.0, 4.3)], ["set", "rattle", 0.0, 0.9], ["wait", 1.2],
			["cam", Vector2(34.4, 6.6), CLOSE, 1.2], ["act", "nigora", "plead", 13.0], ["wait", 1.1], ["face", "hero", -0.15], ["wait", 0.3],
			["say", "hero", "Жди здесь. Я открою эту дверь.", "calm"],
			["go", "hero", Vector2(30.0, 4.75), 70.0], ["face", "nigora", PI], ["wait", 0.8], ["cam", Vector2(35.0, 6.2), CLOSE, 1.6], ["wait", 1.9],
			["act", "nigora", "breathe", 5.0], ["wait", 0.8],
			["big", "maid", [["sad", 1.7], ["calm", 1.0], ["sly", 2.3]]], ["wait", 5.0],
			["face", "nigora", 1.9], ["act", "nigora", "smirk", 9.0], ["set", "iron", 1.0, 1.0], ["cam", Vector2(33.0, 6.4), NEAR, 2.0], ["wait", 1.4], ["step", "hero", Vector2(30.0, 4.2), 40.0], ["wait", 0.9], ["hide", "hero"], ["wait", 1.2],
			["end", Vector2(31.0, 6.4)],
		],
	},
	"father": {
		"cell": "palace",
		"night": 0.30,
		"cast": {
			"father": ["father", Vector2(8.6, 15.4), 0.3, "kneel", 4.0],
			"hero": ["", Vector2(12.3, 15.7), PI, "breathe", 8.0],
		},
		"clear": Rect2(3.0, 7.0, 14.0, 18.0),
		"bare": Rect2(9.0, 13.0, 2.2, 3.4),
		"props": {"beast": Vector2(8.6, 15.5), "sword": Vector2(12.0, 16.1), "motes": Vector2(8.4, 15.6)},
		"script": [
			["hide", "father"],
			["cam", Vector2(10.4, 15.2), WIDE, 0.0], ["wait", 1.0], ["cam", Vector2(9.8, 14.1), NEAR, 2.2], ["wait", 1.6],
			["set", "beast", 1.0, 0.0], ["set", "fell", 1.0, 1.3], ["wait", 0.9], ["thud", "father"], ["wait", 1.0],
			["set", "ash", 1.0, 3.4], ["wait", 1.5], ["show", "father"], ["wait", 2.0],
			["face", "hero", PI], ["act", "hero", "breathe", 4.0], ["cam", Vector2(9.0, 15.0), CLOSE, 1.8], ["wait", 1.7],
			["act", "father", "fade", 9.0, true], ["wait", 0.5],
			["cam", Vector2(10.9, 15.2), CLOSE, 1.0], ["wait", 0.9],
			["say", "hero", "…Отец?", "fear"],
			["set", "sword", 1.0, 0.65], ["act", "hero", "alert", 8.0, true], ["wait", 0.85],
			["go", "hero", Vector2(7.95, 15.3), 128.0], ["cam", Vector2(8.4, 14.9), CLOSE, 1.3], ["until", "hero"], ["face", "hero", 0.0], ["act", "hero", "cradle", 6.0], ["wait", 0.25],
			["place", "father", Vector2(8.62, 15.45), 0.0], ["act", "father", "cradled", 7.0], ["set", "motes", 1.0, 2.5], ["wait", 1.8],
			["say", "hero", "Отец… Это же ты… Прости меня…", "sad"],
			["wait", 0.7],
			["say", "father", "Ты вырос, сынок…", "calm"],
			["wait", 1.2], ["act", "father", "lapse", 6.0, true], ["wait", 2.6],
			["act", "hero", "mourn", 12.0], ["wait", 2.4], ["cam", Vector2(8.6, 15.2), WIDE, 6.0], ["wait", 5.2],
			["end", Vector2(10.4, 15.8)],
		],
	},
	"power": {
		"cell": "palace",
		"night": 0.26,
		"cast": {
			"father": ["father", Vector2(8.62, 17.05), 0.0, "lapse", 60.0],
			"hero": ["", Vector2(7.95, 16.9), 0.0, "mourn", 12.0],
			"nigora": ["nigora", Vector2(10.0, 22.4), -1.57, "stride", 5.0],
		},
		"clear": Rect2(3.0, 7.0, 14.0, 18.0),
		"bare": Rect2(9.0, 13.0, 2.2, 3.4),
		"props": {"irondoor": Vector2(10.0, 8.12), "shades": Vector2(10.0, 11.0), "motes": Vector2(8.4, 17.2)},
		"script": [
			["act", "father", "lapse", 60.0, true], ["set", "motes", 1.0, 0.0], ["set", "red", 0.35, 0.0],
			["cam", Vector2(8.6, 16.6), CLOSE, 0.0], ["wait", 1.9],
			["go", "nigora", Vector2(10.9, 17.4), 52.0], ["cam", Vector2(9.6, 16.9), NEAR, 2.2], ["until", "nigora"], ["face", "nigora", 3.0], ["wait", 0.4], ["act", "nigora", "smirk", 9.0], ["act", "hero", "cradle", 6.0], ["wait", 0.7],
			["say", "nigora", "Спасибо, воришка. Сама бы я его не одолела.", "sly"],
			["say", "hero", "Ты… знала, кто он?!", "fear"],
			["go", "nigora", Vector2(10.0, 11.3), 74.0], ["cam", Vector2(10.0, 11.0), NEAR, 2.6], ["set", "iron", 1.0, 1.6], ["set", "red", 1.0, 2.4], ["until", "nigora"], ["face", "nigora", 1.57], ["wait", 0.6],
			["cam", Vector2(10.0, 9.7), NEAR, 2.0], ["act", "nigora", "rise", 12.0], ["lift", "nigora", 58.0, 1.9], ["wait", 1.0], ["set", "wings", 1.0, 1.1], ["wait", 0.75], ["slam", Vector2(10.0, 11.4)], ["set", "motes", 0.0, 0.5], ["wait", 1.2],
			["say", "nigora", "Теперь вся сила моя! Вставайте, слуги!", "sly"],
			["cam", Vector2(10.0, 12.6), WIDE, 1.4], ["set", "shades", 1.0, 1.9], ["wait", 0.6], ["slam", Vector2(7.0, 11.6)], ["wait", 0.7], ["slam", Vector2(13.0, 11.6)], ["wait", 1.3],
			["act", "hero", "breathe", 8.0], ["act", "father", "fade", 60.0, true], ["face", "hero", -1.2], ["wait", 0.5], ["go", "hero", Vector2(9.9, 14.2), 150.0], ["until", "hero"], ["act", "hero", "slash", 16.0, true], ["wait", 0.22],
			["set", "blast", 1.0, 0.0], ["slam", Vector2(10.0, 13.6)], ["set", "blast", 0.0, 0.7], ["knock", "hero", Vector2(10.6, 19.6), 0.62], ["wait", 0.62], ["thud", "hero"], ["act", "hero", "die", 9.0, true], ["wait", 1.4],
			["set", "shaft", 1.0, 0.7], ["wait", 3.0],
			["end", Vector2(10.4, 18.0)],
		],
	},
	"finale": {
		"lair": true,
		"cast": {"hero": ["", Vector2(7.083, 3.292), PI / 2, "breathe", 5.0]},
		"clear": Rect2(0.0, 0.0, 1.0, 1.0),
		"props": {"teatable": Vector2(4.292, 6.792), "bedroll": Vector2(4.417, 5.125)},
		"script": [
			["cam", Vector2(6.875, 5.417), WIDE, 0.0], ["go", "hero", Vector2(7.083, 4.708), 62.0], ["until", "hero"], ["wait", 0.5],
			["say", "hero", "Наставник? Я вернулся…", "sad"],
			["face", "hero", 0.3], ["wait", 0.9], ["face", "hero", 2.9], ["wait", 0.8],
			["cam", Vector2(4.625, 5.583), CLOSE, 1.8], ["wait", 2.6],
			["cam", Vector2(4.708, 6.167), CLOSE, 1.6], ["go", "hero", Vector2(5.583, 6.750), 56.0], ["until", "hero"], ["face", "hero", 2.9], ["wait", 0.9],
			["say", "hero", "Чай ещё тёплый…", "calm"],
			["set", "taken", 1.0, 0.0], ["act", "hero", "note", 8.0], ["wait", 1.1],
			["letter", ["Спасибо, что открыл мне дверь.", "Не ищи меня."]], ["wait", 5.6],
			["act", "hero", "crumple", 9.0, true], ["wait", 2.0],
			["big", "hero", [["sad", 1.0], ["angry", 1.7]]], ["wait", 2.9],
			["act", "hero", "breathe", 5.0], ["go", "hero", Vector2(7.083, 3.125), 92.0], ["wait", 0.9],
			["set", "road", 1.0, 1.4], ["wait", 3.4], ["set", "title", 1.0, 1.4], ["wait", 4.4],
			["end"],
		],
	},
}
const ROPE := 102.0      # высота каната над мостовой Регистана
# с ношей ходят особым шагом: [точек пути на кадр, чем стоит, на каком кадре замер]
const LOAD := {"trudge": [31.0 / 24.0, "unload", 0], "lug": [33.0 / 24.0, "lug", 6], "yoke": [43.0 / 24.0, "yoke", 6], "balance": [5.5, "balance", 0], "tight": [5.5, "tight", 0], "tray": [38.0 / 24.0, "tray_hold", 0], "carry": [5.0, "breathe", 0], "porter": [5.0, "porterstand", 0]}
const FACES := {"ravshan": "smith", "salim": "merchant", "buyer": "xaridor", "kara": "bandit", "ali": "ali", "abdulla": "changer", "old": "suvchi", "b1": "bandit", "bahrom": "bahrom", "g1": "guard", "n3": "guard", "star": "yulduzchi", "boy": "shogird", "emir": "emir", "nigora": "maid", "cook": "cook", "c1": "citizen2", "p1": "prikaz", "c2": "xaridor", "father": "father", "sardor": "merchant", "umid": "citizen2", "f1": "citizen", "f2": "citizen_w", "mom": "citizen_w", "aziz": "boy", "girl": "girl", "akmal": "citizen", "widow": "mehri", "master": "kamol", "keeper": "nuriddin", "man": "stranger", "dad": "otabek", "kid": "zhasur", "m1": "bandit", "m2": "bandit", "m3": "bandit", "m4": "bandit"}
const NAMES := {"ravshan": "Равшан-уста", "salim": "Ходжа Салим", "buyer": "Покупательница", "kara": "Атаман Кара-Буран", "p1": "Приказчик", "c1": "Покупатель", "c2": "Покупательница", "ali": "Али", "abdulla": "Меняла Абдулла-бай", "hero": "Вор", "old": "Старый водонос", "b1": "Человек Кара-Бурана", "bahrom": "Канатоходец Бахром", "g1": "Стражник", "n3": "Стражник", "star": "Звездочёт", "boy": "Ученик", "emir": "Зулмат-бек", "nigora": "Нигора", "cook": "Повар", "father": "Отец", "sardor": "Караванщик Сардор", "umid": "Садовник Умид", "f1": "Дехканин", "f2": "Дехканка", "mom": "Дилором", "aziz": "Азиз", "girl": "Зарина", "akmal": "Сосед Акмаль", "widow": "Мехри", "master": "Уста Камол", "keeper": "Смотритель Нуриддин", "man": "Незнакомец", "dad": "Отабек", "kid": "Жасур"}


static func start(g, id: String) -> void:
	var play: Dictionary = PLAYS[id]
	var off: Vector2 = Vector2(g.houses.plan.vault_at) if play.get("hall", false) else Lavka.origin(g) if play.get("door", false) else g.town.cell_off(play.get("cell", id)) if g.town != null and not play.get("lair", false) else Vector2.ZERO
	Bone.q = {}
	Wire.q = {}
	Barrack.q = {}
	Rings.q = {}
	Moon.q = {}
	Tray.q = {}
	Lamps.q = {}
	Lamps.off()
	Lavka.reset()
	Kuznya.reset()
	Karvon.reset()
	Kishlak.reset()
	Mahalla.reset()
	Gilam.reset()
	Mozaika.reset()
	Kitob.reset()
	Zinda.reset()
	if id == "lamps":
		Lamps.ready({"off": off})
	if id == "moon":
		Moon.ready({"off": off})
	var men := {}
	for k in play["cast"]:
		var q: Array = play["cast"][k]
		men[k] = {"style": q[0], "pos": (q[1] + off) * TS, "face": q[2], "anim": q[3], "fps": q[4], "t": absf(hash(k) % 7) if q[3] == "breathe" else 0.0, "gait": 0.0, "to": null, "once": q.size() > 5, "speed": 0.0}
	var clear: Rect2 = play["clear"]
	var no: Rect2 = play.get("bare", Rect2())
	on = {"play": null, "open": 0.0, "bare": Rect2((no.position + off) * TS, no.size * TS), "v": {}, "face": {}, "note": {}, "runs": [], "jolt": 0.0, "id": id, "men": men, "off": off, "i": 0, "wait": 0.0, "t": 0.0, "line": {}, "fx": [], "until": "", "zoom": WIDE, "at": Vector2.ZERO, "cut": {}, "out": 0.0, "veiled": g.Mask.on, "veil_at": -1.0, "props": play.get("props", {}).duplicate(), "dip": -1.0, "wear": [], "jug": {},
		"clear": Rect2((clear.position + off) * TS, clear.size * TS)}
	g.hero.moving = false
	g.Pain.t = 0.0      # красные края от удара не застывают на всю сценку
	if is_instance_valid(g.Pain.rect):
		g.Pain.rect.visible = false
	if not play.get("lair", false):
		g.hero.pos = men["hero"]["pos"]
	if g.town != null and not play.get("lair", false):      # вещи и дома вокруг сценки, а не там, где вор стоял раньше
		g.town.stream(g, 1.0)
		g.town.ready_now(g)
	_run(g)


# ---------- ход ----------

static func _run(g) -> void:
	var script: Array = PLAYS[on["id"]]["script"]
	while on["i"] < script.size() and on["play"] == null and on["wait"] <= 0.0 and on["line"].is_empty() and on["until"] == "":
		var s: Array = script[on["i"]]
		on["i"] += 1
		var m: Dictionary = on["men"].get(s[1], {}) if s.size() > 1 and s[1] is String else {}
		match s[0]:
			"wait": on["wait"] = s[1]
			"play":
				on["play"] = QUESTS[on["id"]]
				on["play"].begin(g, on)
				return
			"dark": on["dip"] = 0.0
			"cam":
				var to: Vector2 = (s[1] + on["off"]) * TS
				on["cut"] = {"a": on["at"] if s[3] > 0.0 else to, "b": to, "za": on["zoom"] if s[3] > 0.0 else s[2], "zb": s[2], "t": 0.0, "len": s[3]}
			"go", "step":
				m["to"] = (s[2] + on["off"]) * TS
				m["speed"] = s[3]
			"until": on["until"] = s[1]
			"face": m["turn"] = s[2]
			"act":
				m["anim"] = s[2]
				m["fps"] = s[3]
				m["once"] = s.size() > 4
				m["t"] = 0.0
			"say": on["line"] = {"who": s[1], "text": s[2], "mood": s[3], "t": 0.0, "bye": -1.0}
			"glint": on["fx"].append({"k": "glint", "who": s[1], "t": 0.0})
			"haha":
				for n in s[2]:
					on["fx"].append({"k": "ha", "who": s[1], "t": -0.34 * n, "n": n})
			"veil": on["veil_at"] = s[1]
			"smash":
				on["jug"] = {"t": 0.0, "a": m["pos"] + Vector2(6, 0), "b": (s[2] + on["off"]) * TS, "gone": 0.0, "pick": 0, "hit": false}
				g._sfx("block", null, -4.0)
			"pick": on["jug"]["pick"] = s[1]
			"wear":      # темнеет, и он уже переодет
				on["dip"] = 0.0
				on["wear"] = s
			"place":
				m["pos"] = (s[2] + on["off"]) * TS
				m["face"] = s[3]
				m["to"] = null
				m["walk"] = false
				m.erase("turn")
			"lift", "drop":      # высота над землёй: на канате, в полёте; drop — падает
				m["zz"] = [m.get("z", 0.0), s[2] if s[0] == "lift" else 0.0, 0.0, s[3] if s[0] == "lift" else s[2], s[0] == "drop"]
				if m["zz"][3] <= 0.0:
					m["z"] = m["zz"][1]
			"dress": m["style"] = s[2]
			"big":
				on["face"] = {"who": s[1], "moods": s[2], "t": 0.0, "len": s[2].reduce(func(a, q): return a + q[1], 0.0)}
			"letter": on["note"] = {"lines": s[1], "t": 0.0, "len": 5.4}
			"knock":      # отлетает от удара
				m["to"] = null
				m["fly"] = [m["pos"], (s[2] + on["off"]) * TS, 0.0, s[3]]
				m["anim"] = "hurt"
				m["fps"] = 0.0
				m["once"] = true
			"hide": m["gone"] = true
			"show": m.erase("gone")
			"set":
				on["runs"].append([s[1], on["v"].get(s[1], 0.0), s[2], 0.0, s[3]])
				if s[3] <= 0.0:
					on["v"][s[1]] = s[2]
			"slam":
				g.juice.dust((s[1] + on["off"]) * TS, 9, Vector2.ZERO, 0.9)
				on["jolt"] = 0.3
			"thud":
				if on["id"] == "pchak":      # обухом по чурбаку
					on["fx"].append({"k": "tuk", "who": "ravshan", "at": (on["props"]["stake"] + on["off"]) * TS + Vector2(0, -44), "t": 0.0})
					g._sfx("block", null, -10.0)
				if not m.is_empty():
					g.juice.dust(m["pos"], 7, Vector2.ZERO, 0.8)
				on["jolt"] = 0.35
			"cry": on["fx"].append({"k": "cry", "who": s[1], "text": s[2], "t": 0.0})
			"end":
				if on["out"] <= 0.0:      # пробел уже гасит экран
					on["out"] = 0.001
				if s.size() > 1:
					on["exit"] = (s[1] + on["off"]) * TS


static func count(style: String, anim: String) -> int:
	var hand: Dictionary = Pix.Hero3D.Grips.HAND if style.begins_with("hero") else Pix.Hero3D.Crowd.HAND.get(style, {})
	if not hand.has(anim):
		return 16
	return (hand[anim]["down"] as Array).size() if style.begins_with("hero") else (hand[anim] as PackedByteArray).size() / 10


# дальше по разговору: E, пробел, Enter или щелчок мыши
static func _pressed(g) -> bool:
	return g.inp.get("interact", false) or g.inp.get("roll", false) or g.inp.get("left_click", false) or g.inp.get("trade_enter", false)


static func tick(g, dt: float) -> void:
	on["t"] += dt
	on["wait"] -= dt
	if on["veil_at"] > 0.0:
		on["veil_at"] -= dt
		if on["veil_at"] <= 0.0:
			on["veiled"] = true
			g._sfx("rustle", null, -2.0)
	if on["dip"] >= 0.0:
		on["dip"] += dt
		if on["dip"] > 0.45 and not on["wear"].is_empty():
			var w: Array = on["wear"]
			var who: Dictionary = on["men"][w[1]]
			who["style"] = w[2]
			who["anim"] = w[3]
			who["fps"] = 0.0
			on["props"].erase(w[3])
			on["wear"] = []
			g._sfx("rustle", null, -2.0)
		if on["dip"] > 1.0:
			on["dip"] = -1.0
	var j: Dictionary = on["jug"]
	if not j.is_empty():
		j["t"] += dt
		if j["t"] > FALL and not j["hit"]:
			j["hit"] = true
			g._sfx("smash", null, 0.0)
			g.juice.dust(j["b"], 3, Vector2.ZERO, 0.5)
		if j["gone"] < j["pick"]:
			j["gone"] += dt * 0.9
	on["open"] = move_toward(on["open"], 1.0 if on["play"] != null else 0.0, dt * 2.0)
	for k in on["men"]:
		_move(g, k, on["men"][k], dt)
	if on["play"] != null:
		if on["play"].tick(g, on, dt):
			on["play"] = null
		else:
			_steps(g)
	if on["until"] != "" and on["men"][on["until"]]["to"] == null:
		on["until"] = ""
	var l: Dictionary = on["line"]
	if not l.is_empty():
		l["t"] += dt
		var said: float = String(l["text"]).length() / 32.0 + 0.35
		if l["bye"] >= 0.0:
			l["bye"] += dt
			if l["bye"] > 0.22:
				on["line"] = {}
		# в игре реплика сама не закрывается: ждёт кнопку. Сама идёт только в проверках и записях
		elif l["t"] > said + 1.5 and (g.scn or g.autotest or g.shot != "") or l["t"] > 0.3 and _pressed(g):
			if l["t"] < said:
				l["t"] = said      # первое нажатие дописывает строку
			else:
				l["bye"] = 0.0
	for r in on["runs"]:
		r[3] += dt
		on["v"][r[0]] = lerpf(r[1], r[2], smoothstep(0.0, 1.0, clampf(r[3] / maxf(r[4], 0.001), 0.0, 1.0)))
	on["runs"] = on["runs"].filter(func(r): return r[3] < r[4])
	on["jolt"] = maxf(0.0, on["jolt"] - dt)
	if not on["face"].is_empty():
		on["face"]["t"] += dt
		if on["face"]["t"] > on["face"]["len"]:
			on["face"] = {}
	if not on["note"].is_empty():
		on["note"]["t"] += dt
		if on["note"]["t"] > on["note"]["len"]:
			on["note"] = {}
	for f in on["fx"]:
		f["t"] += dt
	on["fx"] = on["fx"].filter(func(f): return f["t"] < 1.3)
	var q: Dictionary = on["cut"]
	if not q.is_empty():
		q["t"] += dt
		var u := 1.0 if q["len"] <= 0.0 else smoothstep(0.0, 1.0, clampf(q["t"] / q["len"], 0.0, 1.0))
		on["at"] = (q["a"] as Vector2).lerp(q["b"], u)
		on["zoom"] = lerpf(q["za"], q["zb"], u)
	for e in g.enemies:      # соседи за прилавками дышат, но с места не сходят
		e.t += dt
		e.moving = false
	g.air.update(g, dt)
	g.air.rain = 0.0      # в сценках сухо: отражения в лужах путают картинку
	g.air.wet = 0.0
	g.Skies.calm()
	g._update_fx(dt)
	# пропустить сценку — только если пробел держат: одно нажатие лишь листает реплику
	var down: bool = g.Opt.down("roll")
	on["held"] = on.get("held", 0.0) + dt if down else 0.0
	var skip: bool = g.inp["roll"] if g.scn or g.autotest or g.shot != "" else on["held"] > 0.9
	if skip and on["t"] > 0.5 and on["out"] <= 0.0 and on["play"] == null:
		on["held"] = -1000.0      # пока не отпустит, второй раз не пропускаем
		var go := _to_play()
		if go < 0:
			_catch_up(PLAYS[on["id"]]["script"].size())
			on["out"] = 0.001
		elif on["dip"] < 0.0:      # перед заданием пропускается только разговор
			_catch_up(go)
			on["i"] = go
			on["wait"] = 0.0
			on["until"] = ""
			on["line"] = {}
			on["face"] = {}
			on["dip"] = 0.4
	if on["out"] > 0.0:
		on["out"] += dt
		if on["out"] > 0.9:
			close(g)
			return
	_run(g)


# разговор пропустили: всё, что он успел бы поставить (пол, двери, кто где стоит, где выйти), ставим сразу.
# Без этого «Звёздные круги» открывались без самих кругов (02.01)
static func _catch_up(go: int) -> void:
	var script: Array = PLAYS[on["id"]]["script"]
	for n in range(on["i"], go):
		var s: Array = script[n]
		if s[0] == "set":
			on["runs"] = on["runs"].filter(func(r): return r[0] != s[1])
			on["v"][s[1]] = s[2]
		elif s[0] == "end" and s.size() > 1:
			on["exit"] = (s[1] + on["off"]) * TS
		elif s.size() > 1 and s[1] is String and on["men"].has(s[1]):
			var m: Dictionary = on["men"][s[1]]
			match s[0]:
				"hide": m["gone"] = true
				"show": m.erase("gone")
				"dress": m["style"] = s[2]
				"wear":
					m["style"] = s[2]
					m["anim"] = s[3]
					m["fps"] = 0.0
					on["props"].erase(s[3])
				"place", "go", "step":
					m["pos"] = (s[2] + on["off"]) * TS
					m["to"] = null
					m["walk"] = false
					m.erase("turn")
					if s[0] == "place":
						m["face"] = s[3]
				"face":
					m["face"] = s[2]
					m.erase("turn")


# номер шага play, если задание ещё впереди
static func _to_play() -> int:
	var script: Array = PLAYS[on["id"]]["script"]
	for n in range(on["i"], script.size()):
		if script[n][0] == "play":
			return n
	return -1


static func draw_low(g, c: CanvasItem) -> void:
	if on["id"] == "shard":
		Shard.draw_floor(on, c)
	if on["id"] == "barrack":
		Barrack.draw_floor(on, c)
	if on["id"] == "rings":
		Rings.draw_floor(on, c)
	if on["id"] == "moon":
		Moon.draw_floor(on, c)
	if on["id"] == "tray":
		Tray.draw_floor(on, c)
	if on["play"] != null:
		on["play"].draw_low(g, on, c)


static func close(g) -> void:
	var h: Dictionary = on["men"]["hero"]
	Lamps.off()
	Mahalla.off_shade()
	if PLAYS[on["id"]].get("lair", false):
		g.den.pos = h["pos"]
		g.Mask.on = on["veiled"]
		on = {}
		return
	g.hero.pos = g._slide(on.get("exit", h["pos"]), Vector2.ZERO, 12.0)
	g.hero.face = h["face"]
	g.Mask.on = on["veiled"]
	on = {}
	g.cam_f = g.hero.pos - Vector2(640, 380)
	g.blink = 1.0


static func _move(g, k: String, m: Dictionary, dt: float) -> void:
	m["t"] += dt
	if m.has("zz"):
		var z: Array = m["zz"]
		z[2] += dt
		var u := clampf(z[2] / maxf(z[3], 0.001), 0.0, 1.0)
		m["z"] = lerpf(z[0], z[1], u * u if z[4] else smoothstep(0.0, 1.0, u))
		if u >= 1.0:
			m.erase("zz")
	if m.has("fly"):
		var y: Array = m["fly"]
		y[2] += dt
		var w := clampf(y[2] / y[3], 0.0, 1.0)
		m["pos"] = (y[0] as Vector2).lerp(y[1], 1.0 - pow(1.0 - w, 2))
		m["z"] = 34.0 * sin(w * PI)
		if w >= 1.0:
			m.erase("fly")
	if m.has("turn"):
		m["face"] = rotate_toward(m["face"], m["turn"], 9.0 * dt)
	if m["to"] == null:
		return
	var v: Vector2 = m["to"] - m["pos"]
	var step: float = m["speed"] * dt
	m.erase("turn")
	m["face"] = rotate_toward(m["face"], v.angle(), 9.0 * dt)
	var sad: bool = LOAD.has(m["anim"])
	if m["anim"] == "trudge":      # шаг рваный: качнулся, подтянул ногу
		step *= 0.75 + 0.5 * absf(sin(m["gait"] / 24.0 * TAU))
	if v.length() <= step:
		m["pos"] = m["to"]
		m["to"] = null
		if not sad:
			m["anim"] = "breathe"
			m["fps"] = 5.0
		else:
			m["anim"] = LOAD[m["anim"]][1]
			m["fps"] = 0.0
			m["t"] = 0.0
		return
	m["pos"] += v.normalized() * step
	if not sad:
		m["anim"] = "dash" if m["speed"] > 100.0 else "stride"
	m["gait"] = fposmod(m["gait"] + step / (LOAD[m["anim"]][0] if sad else 5.0), 24.0 if sad else 12.0)
	if k == "hero" and m["speed"] > 100.0 and randf() < dt * 8.0:
		g.juice.dust(m["pos"], 1, Vector2.ZERO, 0.5)


# ---------- камера ----------

static func camera(g) -> void:
	var z: float = on["zoom"]
	var eye: Vector2 = on["at"]
	var low := 0.0      # говорят: люди выше, чтобы окно их не закрыло
	if not on["line"].is_empty():
		var l: Dictionary = on["line"]
		low = smoothstep(0.0, 0.35, l["t"]) * (1.0 - smoothstep(0.0, 0.22, l["bye"]) if l["bye"] >= 0.0 else 1.0)
	on["low"] = lerpf(on.get("low", 0.0), low, 0.14)
	eye.y += 52.0 * on["low"]
	if on["jolt"] > 0.0:
		eye.y += 5.0 * sin(on["t"] * 60.0) * on["jolt"] / 0.35
	g.zoom = z
	g.cam_view = ((eye - Vector2(640, 360) / z) * z).round() / z
	g.cam = g.cam_view
	g.cam_f = g.cam
	g.world.position = -(g.cam_view * z).round()
	for n: Node2D in [g.world, g.world_top, g.floor_layer, g.puddles.node]:
		n.position = g.world.position
		n.scale = Vector2(z, z)


# ---------- рисунок ----------

# кого из города оставить в кадре: торговцев и тех, кто далеко от сценки
static func hidden(e) -> bool:
	if e is Dictionary:
		return false
	return e.type != "merchant" or (on["clear"] as Rect2).has_point(e.pos) and e.style == "changer" or on["id"] in ["karvon", "kishlak", "mahalla", "gilam", "mozaika", "kitob"] and (on["bare"] as Rect2).has_point(e.pos) or on["id"] == "zinda"


# чего в сценке не видно: старый лаз посреди пола и подобное
static func bare(p: Dictionary) -> bool:
	if on["id"] == "zinda" and p.get("kind", "") in Zinda.HIDE:      # святое место: добычу и лавки не показываем
		return true
	return on["bare"].size.x > 0.0 and on["bare"].has_point(p["pos"]) and not (on["id"] == "kishlak" and p["name"] == "tut")      # тутовники у улицы остаются


static func ents(g, list: Array) -> void:
	for k in on["men"]:
		var m: Dictionary = on["men"][k]
		if not m.has("gone") and g._in_view(m["pos"], 160.0):
			list.append([m["pos"].y, "stage", k])
	for k in on["props"]:
		list.append([(on["props"][k].y + on["off"].y) * TS, "stage", k])
	if on["id"] == "rings":
		Rings.ents(on, list)
	if not on["jug"].is_empty():
		list.append([on["jug"]["b"].y - 96.0, "stage", "wet"])
		list.append([on["jug"]["b"].y - 6.0 if on["jug"]["hit"] else on["jug"]["b"].y + 20.0, "stage", "jug"])


static func draw(g, k: String) -> void:
	match k:
		"table":
			_table(g, (on["props"][k] + on["off"]) * TS)
			return
		"ruin":
			Lavka.art(g, g.world, (on["props"][k] + on["off"]) * TS, [0.0, 0.0, 0.0], 0)
			return
		"yoke":
			_yoke(g, (on["props"][k] + on["off"]) * TS)
			return
		"wet", "jug":
			_jug(g, k == "wet")
			return
	if k.begins_with("post"):
		Rings.post(g, int(k.substr(4)))
		return
	if k == "stake":      # чурбак, на котором мастер показывает удар
		var at: Vector2 = (on["props"][k] + on["off"]) * TS
		var shake: float = sin(on["t"] * 55.0) * on["jolt"] * 14.0
		Pix.shadow(g.world, at + Vector2(0, -2), 16.0, 0.45)
		g.world.draw_rect(Rect2(at.x - 9 + shake, at.y - 44, 18, 44), Color("2a1a18"))
		g.world.draw_rect(Rect2(at.x - 7 + shake, at.y - 42, 14, 40), Color("9a6a3c"))
		g.world.draw_rect(Rect2(at.x - 7 + shake, at.y - 42, 14, 6), Color("c89c6a"))
		for y: float in [-28.0, -15.0]:
			g.world.draw_line(Vector2(at.x - 7 + shake, at.y + y), Vector2(at.x + 7 + shake, at.y + y), Color("6e4628"), 2.0)
		return
	if on["props"].has(k) and QUESTS.has(on["id"]):
		QUESTS[on["id"]].draw_thing(g, k, (on["props"][k] + on["off"]) * TS)
		return
	if on["props"].has(k):
		Art.draw(g, k, (on["props"][k] + on["off"]) * TS, on["v"], on["t"])
		return
	if on["id"] == "mahalla" and Mahalla.holding(k):      # приём: вор и чужой рисуются вместе
		if k != "hero":
			Mahalla.pair(g, on)
		return
	var m: Dictionary = on["men"][k]
	var style: String = m["style"]
	if style == "":
		var was: bool = g.Mask.on
		g.Mask.on = on["veiled"]
		style = g._hero_dress()
		g.Mask.on = was
	var n := count(style, m["anim"])
	var f := int(m["t"] * m["fps"])
	if m["to"] != null or m.get("walk", false):
		f = int(m["gait"])
	elif m["fps"] == 0.0 and LOAD.has(m["anim"]):      # стоит с ношей
		f = LOAD[m["anim"]][2]
	elif m["once"]:
		f = mini(f, n - 1)
	elif n == 8 and m["anim"] == "breathe":
		n = 16
	Pix.shadow(g.world, m["pos"] + Vector2(0, -3), 17.0 if style == "ali" else 22.0, 0.5)
	var foot: Vector2 = m["pos"] - Vector2(0, roundf(m.get("z", 0.0)))
	if k == "nigora":
		Art.wings(g.world, foot, on["v"].get("wings", 0.0), on["t"])
	if k == "kara":      # атаман на голову выше своих людей, как и в бою
		Pix.big = 1.3
		Pix.foot = foot
	var tray: bool = on["id"] in ["tray", "palace"] and String(m["anim"]).begins_with("tray")
	if tray:
		Tray.carry(g.world, m, foot, true, k == "hero")
	if k == "hero" and on["id"] == "mahalla":
		Mahalla.hero(g, m, f, foot)      # факел в левой руке и пламя
	elif k == "hero" and on["id"] == "gilam":
		Gilam.hero(g, m, style, f % maxi(1, n), foot)      # ковёр на плече
	else:
		g._spr_rig(style, m["face"], m["anim"], f % maxi(1, n), foot)
	if on["id"] == "kitob" and not Kitob.q.is_empty():      # у кого книга
		# в конце вор отдаёт книгу смотрителю (пока экран тёмный)
		var back: bool = Kitob.q["got"] and on["men"].has("keeper") and Kitob._tile(on["men"]["keeper"]["pos"]).x < 10.0
		if k == "man" and not Kitob.q["got"]:
			Kitob.book(g.world, foot, m["face"], m["anim"] == "gather")
		elif k == ("keeper" if back else "hero") and Kitob.q["got"]:
			Kitob.book(g.world, foot, m["face"])
	if on["id"] == "pchak" and m["anim"] == "slash" and k in ["ravshan", "hero"] and on["v"].get("blade", 0.0) <= 0.0:      # пчак обухом вперёд
		var swing: float = clampf(float(f % maxi(1, n)) / maxf(1.0, n - 1), 0.0, 1.0)
		var side: float = 1.0 if cos(m["face"]) >= 0.0 else -1.0
		var blade: Texture2D = Pix.tex("bl_pchak", 0)      # перевёрнут: обухом вниз, лезвием вверх
		var hand: Vector2 = foot + Vector2(side * (12.0 + 14.0 * swing), -60.0 + 14.0 * swing)
		var turn: float = lerpf(-1.3, 0.15, swing)
		if m["t"] > 0.95:      # ударил и опустил руку
			hand = foot + Vector2(side * 9.0, -30.0)
			turn = 0.9
		g.world.draw_set_transform(hand, (0.0 if side > 0.0 else PI) + side * turn, Vector2(1.5, -1.5 if side > 0.0 else 1.5))
		g.world.draw_texture(blade, Vector2(0, -blade.get_height() / 2.0))
		g.world.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if Karvon.LAYER.has(m["anim"]) and on["id"] != "gilam":
		Karvon.bale(g.world, m["anim"], m["face"], f % maxi(1, n), foot)
	if tray:
		Tray.carry(g.world, m, foot, false, k == "hero")
	Pix.big = 1.0
	if m["anim"] in ["balance", "teeter"]:
		_pole(g, m, style, f % maxi(1, n), foot)


static func _pole(g, m: Dictionary, style: String, f: int, foot: Vector2) -> void:      # шест канатоходца
	var c: CanvasItem = g.world
	var hand: Vector2 = foot + Vector2(0, -33.0 if m["anim"] == "balance" else -40.0)
	var tilt: float = sin(m["t"] * 2.2) * 0.07 if m["anim"] == "balance" else sin(m["t"] * 8.6) * 0.42
	var way := Vector2.from_angle(tilt) * 81.0
	c.draw_line(hand - way, hand + way, Color("20192c"), 6.0)
	c.draw_line(hand - way, hand + way, Color("d04434"), 3.0)
	for s in [-1.0, 1.0]:
		c.draw_line(hand + way * s * 0.8, hand + way * s, Color("f2c230"), 3.0)


# ---------- кувшин водоноса ----------
const FALL := 0.36
const JUG := [".oooooo.", ".occcco.", "..odco..", "..occo..", ".occcco.", "obbbbbbo", "ommmmmmo", "ocLccccd", "ocLcccdo", ".occcdo.", "..oddo..", "..oooo.."]
const INK := {"o": "2a1420", "c": "d07a44", "L": "eda070", "d": "9a4e2c", "b": "2f9a98", "m": "f2e4c4", "w": "8a5a34", "h": "b8804a"}
const SHARDS := [[-19, 4, ".oooo..|oLccco.|occcddo|.oooooo"], [-9, -7, "ooooo..|obbbbo.|ommmmmo|.occcdo|..oooo."], [5, 6, ".ooooo.|oLcccco|occcddo|.ocddo.|..ooo.."], [17, -5, "..ooo.|.occdo|occddo|oooooo"], [25, 3, ".oooo|obbbo|ommmo|ooooo"], [-27, -4, ".ooo.|occdo|ooooo"], [9, -10, "oooooo|occcco|ocoodo|oo..oo"], [-7, 3, "..oo.|.occo|occdo|oooo."]]


static func _dots(c: CanvasItem, p: Vector2, rows: Array) -> void:      # p — левый верх, точка 1,5
	for y in rows.size():
		for x in String(rows[y]).length():
			var ch: String = rows[y][x]
			if INK.has(ch):
				c.draw_rect(Rect2((p + Vector2(x, y) * 1.5).snapped(Vector2(1.5, 1.5)), Vector2(1.5, 1.5)), Color(INK[ch]))


static func _yoke(g, p: Vector2) -> void:      # коромысло лежит на двух кувшинах
	var c: CanvasItem = g.world
	for x in [-21.0, 21.0]:
		Pix.shadow(c, p + Vector2(x, -1), 10.0, 0.45)
		_dots(c, p + Vector2(x - 6.0, -18.0), JUG)
	for x in 44:
		var y := -21.0 - (1.5 if x > 9 and x < 34 else 0.0)
		c.draw_rect(Rect2((p + Vector2(-33.0 + x * 1.5, y)).snapped(Vector2(1.5, 1.5)), Vector2(1.5, 6.0)), Color(INK["o"]))
		c.draw_rect(Rect2((p + Vector2(-33.0 + x * 1.5, y + 1.5)).snapped(Vector2(1.5, 1.5)), Vector2(1.5, 1.5)), Color(INK["h"]))
		c.draw_rect(Rect2((p + Vector2(-33.0 + x * 1.5, y + 3.0)).snapped(Vector2(1.5, 1.5)), Vector2(1.5, 1.5)), Color(INK["w"]))


static func _jug(g, wet: bool) -> void:
	var c: CanvasItem = g.world
	var j: Dictionary = on["jug"]
	var t: float = j["t"]
	var b: Vector2 = j["b"]
	if t < FALL:      # летит кувырком
		if not wet:
			var u := t / FALL
			var p: Vector2 = (j["a"] as Vector2).lerp(b, u) - Vector2(0, lerpf(30.0, 0.0, u * u) + 14.0 * sin(u * PI))
			Pix.shadow(c, (j["a"] as Vector2).lerp(b, u), 10.0, 0.35)
			var rows := JUG
			if int(t * 16.0) % 2 == 1:      # на боку
				rows = []
				for x in 8:
					var row := ""
					for y in JUG.size():
						row += JUG[y][x]
					rows.append(row)
			_dots(c, p + Vector2(-6, -15), rows)
		return
	var u := t - FALL
	if wet:      # лужа растекается
		var k := 1.0 - pow(1.0 - clampf(u / 1.6, 0.0, 1.0), 3)
		for y in range(-9, 10):
			var edge := sqrt(maxf(0.0, 1.0 - pow(y / (9.5 * maxf(k, 0.15)), 2)))
			if edge <= 0.0:
				continue
			var lx := snappedf(33.0 * k * edge * (1.0 + 0.10 * sin(y * 0.55 + 1.0)), 1.5)
			var rx := snappedf(33.0 * k * edge * (1.0 + 0.12 * sin(y * 0.45 + 3.6)), 1.5)
			var q := (b + Vector2(0, y * 1.5)).snapped(Vector2(1.5, 1.5))
			c.draw_rect(Rect2(q - Vector2(lx + 3.0, 0), Vector2(lx + rx + 6.0, 1.5)), Color("4a2418"))
			if absi(y) < 8 and lx > 6.0 and k > 0.3:
				c.draw_rect(Rect2(q - Vector2(lx, 0), Vector2(lx + rx, 1.5)), Color("3c6f84") if y > -3 else Color("335c72"))
			if y in [-6, -1, 4] and lx > 20.0:
				c.draw_rect(Rect2(q + Vector2(snappedf(-lx * 0.55 + (y + 6) * 2.4 + 2.0 * sin(on["t"] * 1.6 + y), 1.5), 0), Vector2(15 - y, 1.5)), Color("9fd6e8"))
		return
	for n in SHARDS.size() - int(j["gone"]):
		var s: Array = SHARDS[n]
		var k := clampf(u / (0.3 + 0.03 * n), 0.0, 1.0)
		var hop := 15.0 * sin(k * PI) + (3.0 * sin(clampf((u - 0.33) / 0.14, 0.0, 1.0) * PI))
		_dots(c, b + Vector2(s[0], s[1]) * 1.5 * k - Vector2(1.5, hop + 3.0), String(s[2]).split("|"))
	if u < 0.5:      # брызги
		for n in 14:
			var a := n * TAU / 14.0
			var p := b + Vector2(cos(a) * 60.0, sin(a) * 26.0) * u * 2.0 - Vector2(0, (16.0 + 9.0 * (n % 3)) * sin(u * TAU))
			c.draw_rect(Rect2(p.snapped(Vector2(1.5, 1.5)), Vector2(3, 3) if n % 2 else Vector2(1.5, 3)), Color("bfe8ee", 1.0 - u * 1.6))


# стол менялы: весы, мешочки с монетами, гири мал мала меньше
static var _art: ImageTexture
static func _table(g, p: Vector2) -> void:
	if _art == null:
		var im := Image.create(66, 40, false, Image.FORMAT_RGBA8)
		var r := func(x: int, y: int, w: int, h: int, c: String): im.fill_rect(Rect2i(x, y, w, h), Color(c))
		r.call(3, 16, 60, 23, "2a1420")
		r.call(4, 17, 58, 6, "a8683a")
		r.call(4, 17, 58, 1, "d99a58")
		r.call(4, 22, 58, 1, "6e3c26")
		r.call(4, 23, 58, 15, "8f2436")
		for x in 58:      # складки и золотая кайма скатерти
			if x % 9 == 4: r.call(4 + x, 24, 1, 11, "6a1828")
			if x % 9 == 7: r.call(4 + x, 24, 1, 11, "b23a48")
			if x % 4 < 2: r.call(4 + x, 36, 1, 1, "f2c851")
		r.call(4, 34, 58, 1, "e0a83c")
		for q in [[13, 28], [33, 28], [53, 28]]:      # узор
			r.call(q[0] - 2, q[1], 5, 1, "f2c851")
			r.call(q[0], q[1] - 2, 1, 5, "f2c851")
			r.call(q[0], q[1], 1, 1, "2fb9a0")
		for q in [[8, 5], [14, 3]]:      # столбики монет
			for h in q[1]:
				r.call(q[0], 17 - h * 2, 5, 2, "c8862a")
				r.call(q[0], 17 - h * 2, 5, 1, "ffe08a")
		for q in [[24, 5], [30, 4], [35, 3]]:      # честные гири остались на столе
			r.call(q[0], 18 - q[1], q[1] - 1, q[1], "4a5266")
			r.call(q[0], 18 - q[1], q[1] - 1, 1, "8a94a8")
			r.call(q[0] + 1, 17 - q[1], maxi(1, q[1] - 3), 1, "e0a83c")
		_art = ImageTexture.create_from_image(im)
	var c: CanvasItem = g.world
	Pix.shadow(c, p + Vector2(0, -2), 44.0, 0.45)
	c.draw_texture_rect(_art, Rect2(p + Vector2(-49.5, -58.5), Vector2(99, 60)), false)
	var t: float = on["t"]      # весы: левая чаша с зерном перевешена, чуть качаются
	var u: float = on["v"].get("tip", 0.0)      # 1: честная гиря, чаша с мешком взлетела
	var tip := lerpf(4.5, -12.0, u) + 1.5 * sin(t * 2.1)
	var o := p + Vector2(27.0, -34.5)
	var dot := func(x: float, y: float, w: float, h: float, col: String): c.draw_rect(Rect2((o + Vector2(x, y)).snapped(Vector2(1.5, 1.5)), Vector2(w, h)), Color(col))
	dot.call(-7.5, -3, 18, 4.5, "2a1420")
	dot.call(-6, -3, 15, 3, "e0a83c")
	dot.call(0, -33, 4.5, 30, "8a5a1c")
	dot.call(0, -33, 1.5, 30, "ffe08a")
	for x in range(-13, 14):
		var y := -31.5 + tip * x / 13.0
		dot.call(x * 1.5 + 1.5, y, 1.5, 3, "e0a83c" if x % 3 else "ffe08a")
	for side in [-1, 1]:
		var x: float = side * 19.5 + 1.5
		var y: float = -30.0 + tip * side
		for h in 9:
			dot.call(x - h * 0.75, y + h * 1.5, 1.5, 1.5, "c8862a")
			dot.call(x + h * 0.75, y + h * 1.5, 1.5, 1.5, "c8862a")
		dot.call(x - 9, y + 13.5, 19.5, 3, "2a1420")
		dot.call(x - 7.5, y + 13.5, 16.5, 1.5, "ffd56a")
		if side < 0:
			dot.call(x - 4.5, y + 10.5, 10.5, 3, "e8c070")
			dot.call(x - 1.5, y + 9, 4.5, 1.5, "f6dc9a")


# поверх света: блик на гире и «ха»
static func draw_top(g) -> void:
	var c: CanvasItem = g.world_top
	if on["id"] == "moon":
		Moon.beam(on, c)
	if on["play"] != null:
		on["play"].draw_top(g, on, c)
	for f in on["fx"]:
		if f["t"] < 0.0:
			continue
		var m: Dictionary = on["men"][f["who"]]
		if f["k"] == "tuk":      # глухой удар: кольцо, звёздочки и слово
			var u: float = clampf(f["t"] / 0.45, 0.0, 1.0)
			var at: Vector2 = f["at"]
			if u < 1.0:
				c.draw_arc(at, 8.0 + 30.0 * u, 0.0, TAU, 32, Color(0.12, 0.08, 0.05, 0.6 * (1.0 - u)), 8.0)
				c.draw_arc(at, 8.0 + 30.0 * u, 0.0, TAU, 32, Color(1.0, 0.9, 0.62, 1.0 - u), 4.0)
				for n in 7:
					var d := Vector2.from_angle(TAU * n / 7.0 - 1.4)
					c.draw_line(at + d * (14.0 + 26.0 * u), at + d * (24.0 + 32.0 * u), Color(1.0, 0.96, 0.8, 1.0 - u), 3.0)
			Kit.caption(c, at + Vector2(0, -46 - 10.0 * u), "Тук!", Color(1.0, 0.9, 0.62, clampf((1.3 - f["t"]) * 2.5, 0.0, 1.0)), 18)
		elif f["k"] == "glint":
			var u: float = clampf(f["t"] / 0.7, 0.0, 1.0)
			var r := roundf(9.0 * sin(u * PI)) * 1.5
			var p: Vector2 = m["pos"] + Vector2(-10.5, -46.5)
			for v: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
				c.draw_rect(Rect2(p - v * r - Vector2(0.75, 0.75), v * r * 2.0 + Vector2(1.5, 1.5)), Color(1, 0.95, 0.7, 0.95))
			c.draw_rect(Rect2(p - Vector2(2.25, 2.25), Vector2(4.5, 4.5)), Color(1, 1, 1, sin(u * PI)))
		elif f["k"] == "cry":
			var w: float = f["t"] / 1.2
			Kit.caption(c, m["pos"] + Vector2(0.0, -76.0 - 22.0 * w), f["text"], Color(1.0, 0.94, 0.8, 1.0 - smoothstep(0.6, 1.0, w)), 13)
		else:
			var u: float = f["t"] / 1.2
			var side := -1.0 if int(f["n"]) % 2 else 1.0
			var p: Vector2 = m["pos"] + Vector2(side * (26.0 + 16.0 * u) - 10.0, -66.0 - 34.0 * u)
			g._ink(c, ThemeDB.fallback_font, p, "Ха!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.86, 0.5, 1.0 - smoothstep(0.6, 1.0, u)))


# ---------- экран ----------

static func draw_hud(g, c: CanvasItem) -> void:
	var t: float = on["t"]
	var out: float = on["out"]
	if on["id"] == "lamps":
		Lamps.gloom(g, on)
	if on["id"] == "mahalla":
		Mahalla.gloom(g, on)
	var bar := BAR * smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(0.0, 1.0, on["open"]))
	if on["id"] == "zinda" and on["play"] == null:
		Zinda.dusk(c)
	var night: float = PLAYS[on["id"]].get("night", 0.0)
	if night > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.05, 0.22, night))
	Art.sky(c, on["v"].get("sky", 0.0), t)
	if not on["face"].is_empty():
		Art.face(c, on["face"])
	if not on["note"].is_empty():
		Art.letter(c, on["note"])
	Art.road(g, c, on["v"].get("road", 0.0), t, g._hero_dress(), on["v"].get("title", 0.0))
	if on["v"].get("blast", 0.0) > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(1.0, 0.35, 0.4, 0.75 * on["v"]["blast"]))
	Art.shaft(g, c, on["v"].get("shaft", 0.0), t, g._hero_dress())
	c.draw_rect(Rect2(0, 0, 1280, bar), Color("120a10"))
	c.draw_rect(Rect2(0, 720 - bar, 1280, bar), Color("120a10"))
	var bars: bool = on["play"] != null and on["open"] > 0.6 and on["line"].is_empty() and on["out"] <= 0.0      # вора ведёт игрок: сердца, еда, вода, свет и шум на месте
	Kit.edge = Vitals.edge(g) if bars else 0.0
	if bars and not on["id"] in ["rings", "zinda"]:
		Vitals.quest(g, c, _light(g))
	if on["play"] != null:
		on["play"].draw_hud(g, on, c)
	if bars and on["id"] in ["rings", "zinda"]:      # небо и сумерки рисуются раньше полосок
		Vitals.quest(g, c, _light(g))
	if on["id"] in ["zinda", "pchak"] and on["v"].get("blade", 0.0) > 0.0:
		Zinda.draw_close(g, c, on["v"]["blade"], on["t"])
	if not on["line"].is_empty():
		_window(g, c, on["line"])
	var dark := maxf(1.0 - smoothstep(0.1, 0.9, t), smoothstep(0.0, 0.8, out))
	if on["dip"] >= 0.0:
		dark = maxf(dark, smoothstep(0.0, 0.4, on["dip"]) * (1.0 - smoothstep(0.5, 1.0, on["dip"])))
	if dark > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.04, dark))


static func _light(g) -> float:
	var p: Vector2 = on["men"]["hero"]["pos"]
	if on["id"] == "lamps":      # во дворце светло только у горящих светильников
		return 0.85 if Lamps.bright(p) else 0.12
	return g._light_at(p)


# шаги вора в задании слышно так же, как на улице
static func _steps(g) -> void:
	if on["id"] == "barrack":
		g.noise_vis = maxf(g.noise_vis, Barrack.q.get("noise", 0.0))
	var m: Dictionary = on["men"]["hero"]
	var was: Vector2 = on.get("trod", m["pos"])
	on["trod"] = m["pos"]
	if was.distance_to(m["pos"]) > 0.6:
		g.noise_vis = maxf(g.noise_vis, (0.9 if g.inp["sneak"] else 3.4) * g._quiet_k() * g.Suits.val(g, "noise", 1.0) / 6.0)


# окошко разговора: сюзане по краю, арка с портретом, буквы по одной
static func _window(g, c: CanvasItem, l: Dictionary) -> void:
	var u := clampf(l["t"] / 0.34, 0.0, 1.0)
	var pop := 1.0 + 2.4 * pow(u - 1.0, 3) + 1.4 * pow(u - 1.0, 2)      # выпрыгивает и мягко садится
	if l["bye"] >= 0.0:
		pop = 1.0 - smoothstep(0.0, 0.2, l["bye"])
	var box := Rect2(150, 476 + 260.0 * (1.0 - pop), 980, 196)
	var f := ThemeDB.fallback_font
	var right: bool = l["who"] == "hero"
	var red := Color("b8322e")
	c.draw_rect(Rect2(box.position + Vector2(4, 8), box.size), Color(0, 0, 0, 0.35))
	c.draw_rect(box.grow(3), Color("2a1118"))
	c.draw_rect(box, red)
	c.draw_rect(box.grow(-10), Color("2a1118"))
	c.draw_rect(box.grow(-12), Color("f6e6bd"))
	c.draw_rect(Rect2(box.position + Vector2(12, box.size.y - 40), Vector2(box.size.x - 24, 28)), Color("ead09a"))
	for x in range(int(box.position.x) + 24, int(box.end.x) - 24, 20):
		c.draw_rect(Rect2(x, box.position.y + 18, 11, 3), Color("2f8a86"))
		c.draw_rect(Rect2(x, box.end.y - 24, 11, 3), Color("2f8a86"))
	for p: Vector2 in [box.position, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y), box.end]:
		c.draw_circle(p, 17, Color("2a1118"))
		c.draw_circle(p, 14, Color("f6e6bd"))
		for q in 8:
			c.draw_circle(p + Vector2.from_angle(q * TAU / 8.0) * 8.0, 4.0, red)
		c.draw_circle(p, 4, Color("2f8a86"))
	# портрет
	var face := smoothstep(0.08, 0.4, l["t"])
	var sway := 2.0 * sin(l["t"] * 2.2)
	var at := Vector2(870 if right else 164, box.position.y - 246 + 60.0 * (1.0 - face) + sway)
	var arch := PackedVector2Array()
	var uv := PackedVector2Array()
	for q in 25:
		var a := PI + PI * q / 24.0
		arch.append(Vector2(128 + 128 * cos(a), 100 + 100 * sin(a)))
	arch.append(Vector2(256, 256))
	arch.append(Vector2(0, 256))
	for v in arch:
		uv.append(v / 256.0)
	var rim := PackedVector2Array()
	for v in arch:
		rim.append(at + Vector2(128, 128) + (v - Vector2(128, 128)) * 1.055)
	c.draw_colored_polygon(rim, Color(Color("2a1118"), face))
	rim.clear()
	for v in arch:
		rim.append(at + Vector2(128, 128) + (v - Vector2(128, 128)) * 1.035)
	c.draw_colored_polygon(rim, Color(Color("e6b84e"), face))
	rim.clear()
	for v in arch:
		rim.append(at + v)
	var who: String = FACES.get(l["who"], g._portrait_who("Вор"))
	var blink := fmod(on["t"] + 1.3, 3.1) < 0.13
	c.draw_polygon(rim, PackedColorArray([Color(1, 1, 1, face)]), uv, Portrait.tex(who, l["mood"], blink))
	if l["who"] == "ali" and l["mood"] == "sad":      # слеза ползёт по щеке
		for q in 2:
			var w := fmod(l["t"] * 0.55 + 0.5 * q, 1.0)
			var p := at + Vector2(105 if q == 0 else 152, 126 + 34 * w)
			c.draw_circle(p, 4.5, Color(0.62, 0.86, 1.0, 0.9 * face * (1.0 - smoothstep(0.8, 1.0, w))))
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-3.5, -2), p + Vector2(3.5, -2), p + Vector2(0, -10)]), Color(0.62, 0.86, 1.0, 0.9 * face * (1.0 - smoothstep(0.8, 1.0, w))))
			c.draw_circle(p + Vector2(-1.5, -1), 1.5, Color(1, 1, 1, face * (1.0 - smoothstep(0.8, 1.0, w))))
	# имя
	var nm: String = g.hero_name if l["who"] == "hero" and g.hero_name.strip_edges() != "" else NAMES[l["who"]]
	var wide := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 44.0
	var tag := Rect2(850 - wide if right else 436, box.position.y - 30, wide, 42)
	c.draw_rect(tag.grow(3), Color("2a1118"))
	c.draw_rect(tag, Color("1f7672"))
	c.draw_rect(tag.grow(-4), Color("e6b84e"), false, 1.5)
	c.draw_string(f, tag.position + Vector2(22, 30), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("fdf4d8"))
	# слова
	var n := int(maxf(0.0, l["t"] - 0.35) * 32.0)
	var y := box.position.y + 62.0
	var row := ""
	var left := n
	for word in String(l["text"]).split(" "):
		var more := word if row == "" else row + " " + word
		if f.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x > box.size.x - 90.0:
			c.draw_string(f, Vector2(box.position.x + 44, y), row.left(maxi(0, left)), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("33191c"))
			left -= row.length() + 1
			y += 40.0
			row = word
		else:
			row = more
	c.draw_string(f, Vector2(box.position.x + 44, y), row.left(maxi(0, left)), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("33191c"))
	if n > String(l["text"]).length():
		c.draw_string(f, Vector2(box.end.x - 320, box.end.y - 22), g.Opt.say("E или ПРОБЕЛ — дальше · держи ПРОБЕЛ, чтобы пропустить"), HORIZONTAL_ALIGNMENT_RIGHT, 240.0, 17, Color("7a4a3a"))
		var p := Vector2(box.end.x - 52, box.end.y - 30 + 3.0 * sin(on["t"] * 6.0))
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -6), p + Vector2(10, -6), p + Vector2(0, 7)]), red)
