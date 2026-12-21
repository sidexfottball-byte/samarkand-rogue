extends Node2D
# Тень Самарканда: Базар. Вор, скрытность, кража, бой.
# Управление: WASD ходьба, Shift красться, Пробел перекат, ЛКМ удар, ПКМ нож,
# E украсть или взять, Q сменить оружие, R заново.
# Между забегами: логово вора (mode = "lair"), где добыча тратится на улучшения.
# Тест: Godot --headless --fixed-fps 60 --path . -- --autotest
# Снимок: Godot --path . -- --shot=файл.png --tp=6,35 --wait=1.0

const Pix := preload("res://pix.gd")
const Rig := preload("res://rig.gd")
const Lvl := preload("res://level.gd")
const Sfx := preload("res://sfx.gd")
const Mus := preload("res://music.gd")
const TS := 48.0
const HERO_R := 13.0
const SAVE := "user://save.json"

const WEAPONS := {
	# своё оружие вора (комплект выбирается в логове, вкладка «Оружие»)
	"sling": {"name": "Праща", "spr": "sling", "range": 56.0, "arc": 1.8, "dmg": 1, "dur": 0.32, "cd": 0.7, "noise": 0.6, "max": -1, "kind": "sling", "stun": 1.6},
	"kit_sabre": {"name": "Своя сабля", "spr": "sword", "range": 100.0, "arc": 2.5, "dmg": 2, "dur": 0.34, "cd": 0.44, "noise": 3.2, "max": -1, "kind": "melee"},
	"dagger": {"name": "Кинжал", "spr": "dagger", "range": 64.0, "arc": 2.0, "dmg": 1, "dur": 0.30, "cd": 0.36, "noise": 2.5, "max": -1, "kind": "melee"},
	"spear": {"name": "Копьё", "spr": "spear", "range": 150.0, "arc": 0.7, "dmg": 2, "dur": 0.42, "cd": 0.6, "noise": 3.0, "max": 12, "kind": "melee"},
	"mace": {"name": "Булава", "spr": "mace", "range": 86.0, "arc": 2.2, "dmg": 3, "dur": 0.6, "cd": 0.9, "noise": 5.0, "max": 10, "stun": 1.3, "kind": "melee"},
	"sabre": {"name": "Сабля", "spr": "sword", "range": 96.0, "arc": 2.4, "dmg": 2, "dur": 0.36, "cd": 0.46, "noise": 3.5, "max": 12, "kind": "melee"},
	"bow": {"name": "Лук", "spr": "bow", "range": 0.0, "arc": 0.0, "dmg": 2, "dur": 0.35, "cd": 0.62, "noise": 1.5, "max": 14, "kind": "bow"},
	# с прилавков дневной ярмарки
	"axe": {"name": "Топор", "spr": "axe", "range": 84.0, "arc": 2.4, "dmg": 3, "dur": 0.5, "cd": 0.75, "noise": 4.5, "max": 10, "stun": 0.6, "kind": "melee"},
	"pchak": {"name": "Пчак", "spr": "pchak", "range": 70.0, "arc": 2.0, "dmg": 2, "dur": 0.26, "cd": 0.3, "noise": 2.0, "max": 14, "kind": "melee"},
	"shield": {"name": "Щит", "spr": "shield", "range": 60.0, "arc": 2.0, "dmg": 1, "dur": 0.3, "cd": 0.5, "noise": 3.0, "max": 12, "stun": 1.4, "kind": "melee", "block": true},
	# зачарованные клинки (BLADES): не ломаются, бьют только когда надпись прочитана
	"blade_pchak": {"name": "Персидский пчак", "spr": "bl_pchak", "range": 76.0, "arc": 2.1, "dmg": 3, "dur": 0.24, "cd": 0.28, "noise": 1.0, "max": -1, "kind": "melee"},
	"blade_sabre": {"name": "Сабля с вязью", "spr": "bl_sabre", "range": 104.0, "arc": 2.6, "dmg": 4, "dur": 0.36, "cd": 0.46, "noise": 3.0, "max": -1, "stun": 0.5, "kind": "melee"},
	"blade_star": {"name": "Звёздный клинок", "spr": "bl_star", "range": 116.0, "arc": 3.0, "dmg": 3, "dur": 0.34, "cd": 0.42, "noise": 2.5, "max": -1, "stun": 0.8, "kind": "melee"},
}

# Зачарованные клинки: на клинке вязь (арабская или персидская), на нём чары.
# Пока надпись не прочитана, клинком нельзя биться совсем. Прочесть: писец в логове (деньги и дни)
# или свиток-ключ к этой вязи из медресе Регистана (сразу). Надписи рисуются как узор, без текста.
const BLADES := {
	"blade_pchak": {"name": "Пчак с персидской вязью", "script": "fa", "seed": 7, "where": "сундук с монетами в хранилище Базара", "desc": "Бьёт быстро и почти беззвучно."},
	"blade_sabre": {"name": "Сабля с арабской вязью", "script": "ar", "seed": 19, "where": "сундук казначея в медресе Шердор", "desc": "Тяжёлый удар: 4 урона, оглушает."},
	"blade_star": {"name": "Клинок звёздной вязи", "script": "ar", "seed": 31, "where": "сундук мударриса в медресе Улугбека", "desc": "Самый длинный и широкий взмах."},
}
const SCRIPTS := {"ar": "арабская вязь", "fa": "персидская вязь"}
const SCRIBE_COST := 90      # писец берётся за надпись
const SCRIBE_DAYS := 2       # столько забегов (дней) он читает
const SCRIBE_WAIT := 20      # подождать день у писца: еда и чай

# Укрытия: в бочке затекают ноги, в фонтане кончается воздух; потом вор вылезает сам.
# В толпе (только днём) можно стоять или красться среди прохожих.
const HIDE_TIME := {"barrel": 8.0, "fountain": 6.0, "tree": 12.0}
const HIDE_IN := 0.5
const HIDE_OUT := 0.4

# Голод: сытость 0..100 падает за забег (быстрее на бегу), хранится между забегами.
# Ниже HUNGRY урчит живот (слышно рядом), на нуле вор слабеет, медленнее и иногда падает в обморок.
# Еда на прилавках иногда несвежая (над ней мухи): от неё тошнит.
const HUNGER_DRAIN := 0.24    # в секунду: от полной до нуля примерно за 7 минут
const HUNGRY := 25.0
const LAIR_MEAL := 12         # плов с чаем в логове: сытость до полной

# Живые сутки, как в Minecraft: цикл 20 минут (clock, секунды 0..CYCLE, сохраняется).
# 0–90 рассвет, 90–690 день, 690–780 закат, 780–1200 ночь. Время идёт и в забеге, и в логове.
# Кровать в логове проспит до утра или до вечера.
const CYCLE := 1200.0
const DAWN_END := 90.0
const DAY_END := 690.0
const DUSK_END := 780.0
const DAY_START := 140.0      # выход «днём», если сейчас ночь: утро, 08:00
const NIGHT_START := 803.4    # выход «ночью», если сейчас день: вечер, 21:00

# Логово как дом: комнаты открываются за деньги, в каждой места под свою мебель.
# Мебель покупаешь в логове или крадёшь в забеге (донёс до логова — твоя) и ставишь сам.
const ROOMS := [
	{"id": "living", "name": "Гостиная", "cost": 0, "slots": ["kovyor"]},
	{"id": "bedroom", "name": "Спальня", "cost": 100, "slots": ["tahta"]},
	{"id": "kitchen", "name": "Кухня", "cost": 120, "slots": ["dastarkhan", "kazan"]},
	{"id": "trophy", "name": "Комната трофеев", "cost": 150, "slots": ["sunduk", "sunduk", "sunduk"]},
	{"id": "garden", "name": "Огород во дворике", "cost": 90, "slots": []},
	{"id": "pen", "name": "Загон", "cost": 110, "slots": []},
]

# Животные: на Базаре можно увести пса чайханщика, кошку с прилавка и верблюда из двора.
# У каждого примета, по ней хозяин и стража узнают своё. Скрыть: сменить ошейник (навсегда),
# постричь или перекрасить хной (на несколько дней, потом примета проступает). Продать можно скупщику.
const ANIMALS := {
	"dog": {"name": "Пёс", "price": 30, "mark": "белое пятно на морде", "cover": "постричь", "cover_days": 3, "cover_cost": 0, "use": "Лает на чужих: обыск реже на 10%."},
	"cat": {"name": "Кошка", "price": 15, "mark": "ошейник с колокольчиком", "cover": "сменить ошейник", "cover_days": -1, "cover_cost": 5, "use": "Ловит мышей: запасы с огорода лежат на день дольше."},
	"camel": {"name": "Верблюд", "price": 120, "mark": "клеймо на боку", "cover": "замазать хной", "cover_days": 3, "cover_cost": 8, "use": "Дорого стоит у скупщика, но клеймо проступает быстро."},
}
const PEN_CAP := 4

# Огород (открывается в «Доме», грядки на вкладке «Огород»): сажаешь, поливаешь каждый день.
# Не полил два дня подряд — урожай сгнил. Собранное лежит в запасах и портится (на дастархане дольше).
const CROPS := {
	"sabzi": {"name": "Морковь-сабзи", "seed": 3, "days": 2, "fill": 25},
	"piyoz": {"name": "Лук", "seed": 2, "days": 2, "fill": 15},
	"qovun": {"name": "Дыня", "seed": 6, "days": 4, "fill": 40},
}
const BEDS := 3
const PANTRY_DAYS := 3
const FURN := {
	"kovyor": {"name": "Ковёр", "price": 70, "use": "Уют и отдых: +1 сердце в каждом забеге."},
	"tahta": {"name": "Сандал-тахта", "price": 90, "use": "Кровать: сон почти без голода (−5), выспался — +2 ножа в следующий забег."},
	"dastarkhan": {"name": "Дастархан", "price": 60, "use": "Хранит еду: в забег берёшь узелок, вор съест его сам, когда проголодается (+40)."},
	"kazan": {"name": "Казан", "price": 80, "use": "Плов в логове вдвое дешевле: 6 монет."},
	"sunduk": {"name": "Сундук", "price": 60, "use": "Место под добычу: тайник вмещает ещё 400 монет."},
}
const BANK_BASE := 400        # столько вмещает тайник без сундуков

# Одежда (логово, «Дом»): наряды с пользой. Чапан до пят: C — лечь и спрятать голову (стража не видит,
# пока не наступит), в длинных рукавах крадёшь с прилавка незаметнее. Тюбетейка махалли: днём сливаешься
# с местными (хватит одного прохожего рядом, можно идти). Форма стражника: стража не трогает на вид, но
# вблизи присматривается и узнаёт лицо — тревога. Форму снимаешь с поверженного стражника.
const CLOTHES := {
	"chapan": {"name": "Чапан до пят", "price": 50, "slot": "body", "use": "C — лечь и спрятать голову в чапан: стража не видит, пока не наступит (до 10 с). В длинных рукавах крадёшь с прилавка незаметнее. Тяжёлый: чуть медленнее."},
	"doppi": {"name": "Тюбетейка махалли", "price": 30, "slot": "head", "use": "Днём сливаешься с местными: хватит одного прохожего рядом, и можно идти, а не только стоять."},
	"uniform": {"name": "Форма стражника", "price": -1, "slot": "body", "use": "Стража не трогает на вид даже ночью и пропускает посты. Вблизи стражник присматривается: узнал лицо — тревога. Сними форму с поверженного стражника (E у тела)."},
}
const COVER_TIME := 10.0

# Проверка стражи в логове: после шумных забегов растёт «розыск» (heat), и стража приходит с обыском.
# Спрашивает про всё, что на виду: клинки с вязью, форму стражника, краденую мебель, большие деньги.
# Тайник под полом: что там лежит, не найдут, но места мало (STASH_SLOTS вещи и STASH_COINS монет).
# Не оправдался — вещь заберут; форма стражника или два провала — зиндан.
const STASH_SLOTS := 2
const STASH_COINS := 150
const BIG_MONEY := 200       # столько монет на виду уже вызывает вопросы
# Зиндан: срок в днях. Пока сидишь, каждый день из тайника пропадает десятая часть, а голод растёт.
# Побег: подкупить надзирателя, ночью украсть ключ у уснувшего надзирателя или копать ложкой три ночи.
# Поймали на побеге — срок больше. Просидишь 4 дня и больше — логово обнесут (останется только тайник под полом).
const JAIL_ROB_DAY := 4
const DIG_NIGHTS := 3

# Оправдания при продаже узнанной вещи: у каждого свой шанс (_excuse_chance)
const EXCUSES := [
	{"id": "found", "text": "«Нашёл на дороге у арыка»"},
	{"id": "grandpa", "text": "«Наследство от деда»"},
	{"id": "bukhara", "text": "«Купил в Бухаре, на Лаби-хаузе»"},
]

# товары ярмарки: kind weapon (берёшь в руки), armor (+1 сердце на забег), food (лечит), valuable (добыча)
# price — цена у торговца; чем дороже вещь, тем дольше тянуть её с прилавка (_steal_time)
const GOODS := {
	"sabre": {"name": "Сабля", "kind": "weapon", "wid": "sabre", "spr": "sword", "price": 40, "mark": "клеймо оружейника Карима", "local": true},
	"axe": {"name": "Топор", "kind": "weapon", "wid": "axe", "spr": "axe", "price": 34},
	"pchak": {"name": "Пчак", "kind": "weapon", "wid": "pchak", "spr": "pchak", "price": 22, "mark": "клеймо чустских ножовщиков"},
	"spear": {"name": "Копьё", "kind": "weapon", "wid": "spear", "spr": "spear", "price": 30},
	"mace": {"name": "Булава", "kind": "weapon", "wid": "mace", "spr": "mace", "price": 36},
	"shield": {"name": "Щит", "kind": "weapon", "wid": "shield", "spr": "shield", "price": 30, "item": true},
	"armor": {"name": "Кольчуга", "kind": "armor", "spr": "armor", "price": 55, "item": true},
	"plov": {"name": "Плов", "kind": "food", "heal": 2, "fill": 60, "spr": "plov", "price": 12, "item": true},
	"samsa": {"name": "Самса", "kind": "food", "heal": 1, "fill": 30, "spr": "samsa", "price": 5, "item": true},
	"non": {"name": "Лепёшка", "kind": "food", "heal": 1, "fill": 22, "spr": "non", "price": 4, "item": true},
	"melon": {"name": "Дыня", "kind": "food", "heal": 1, "fill": 25, "spr": "melon", "price": 6, "item": true},
	"grapes": {"name": "Виноград", "kind": "food", "heal": 1, "fill": 15, "spr": "grapes", "price": 5, "item": true},
	"kumgan": {"name": "Медный кумган", "kind": "valuable", "value": 26, "spr": "kumgan", "price": 32, "item": true, "mark": "клеймо медника Анвар-ака", "local": true},
	"lagan": {"name": "Риштанский ляган", "kind": "valuable", "value": 22, "spr": "lagan", "price": 28, "item": true, "mark": "клеймо риштанского гончара"},
	"atlas": {"name": "Хан-атлас", "kind": "valuable", "value": 30, "spr": "atlas", "price": 38, "item": true},
	"suzani": {"name": "Сюзане", "kind": "valuable", "value": 34, "spr": "suzani", "price": 42, "item": true},
}

# торговцы Базара по прилавкам: верхний ряд слева направо, потом нижний.
# Днём торгуют все, ночью только двое последних (и те дремлют).
const STALL_TRADERS := [
	{"name": "Оружейник Карим", "style": "merchant", "goods": ["sabre", "pchak", "axe"]},
	{"name": "Кузнец Рустам", "style": "smith", "goods": ["shield", "armor", "spear"]},
	{"name": "Ошпаз Бахтиёр", "style": "cook", "goods": ["plov", "samsa", "non"]},
	{"name": "Медник Анвар-ака", "style": "elder", "goods": ["kumgan", "lagan", "mace"]},
	{"name": "Дильноза-опа", "style": "trader_w", "goods": ["melon", "grapes", "non"]},
	{"name": "Ткач Шерзод", "style": "merchant", "goods": ["atlas", "suzani", "pchak"]},
	{"name": "Ножовщик из Чуста", "style": "smith", "goods": ["pchak", "mace", "axe"]},
	{"name": "Зухра-опа", "style": "trader_w", "goods": ["samsa", "grapes", "melon"]},
]
const CIV_STYLES := ["merchant", "smith", "cook", "elder", "trader_w", "citizen", "citizen2", "citizen_w"]
const DAY_INTRO := [
	"День на базаре Сиаб: ярмарка. У прилавков покупай оружие, броню и еду, можно сбить цену.",
	"Красть можно, пока торговец отвернулся. Увидят торговец, стража или прохожие — поднимется крик.",
	"Прохожего стража не трогает. Золотой ключ всё так же в хранилище, ворота ведут в Регистан.",
]

# улучшения вора в логове: id, название, мастер, описание, цены уровней
const UPGRADES := [
	{"id": "hp", "name": "Стёганый чапан", "who": "Портниха с Сиаба", "desc": "Ватный халат держит удар: +1 сердце за уровень.", "costs": [60, 140, 260]},
	{"id": "quiet", "name": "Мягкие ичиги", "who": "Сапожник из махалли", "desc": "Сапожки из мягкой кожи: шаги и перекат тише на 20% за уровень.", "costs": [50, 120, 220]},
	{"id": "knives", "name": "Пояс метателя", "who": "Кузнец у Железных ворот", "desc": "+1 метательный нож в начале забега за уровень.", "costs": [40, 90, 170]},
	{"id": "edge", "name": "Точильный камень", "who": "Точильщик с базара", "desc": "Украденное оружие служит на 30% дольше за уровень.", "costs": [70, 160]},
	{"id": "picks", "name": "Отмычки мастера", "who": "Старый взломщик Юсуф", "desc": "Зелёная зона замка шире, и одна лишняя попытка за уровень.", "costs": [60, 150]},
	{"id": "fingers", "name": "Ловкие пальцы", "who": "Фокусник с площади", "desc": "Крадёшь на 20% быстрее, кошельки дают +5 монет за уровень.", "costs": [70, 170]},
]
const LAIR_O := Vector2(36, 150)   # где на экране лежит картинка логова (масштаб 3)

const STALLS := [["Пряности", 18], ["Ткани", 24], ["Лампы", 14], ["Фрукты", 10], ["Украшения", 34]]

# добыча, которую уносят целиком (после кражи её не видно)
const PORTABLE := ["kumgan", "candle", "suzani"]

# районы забега по порядку: ворота одного ведут в следующий, ворота последнего — домой с победой
const DISTRICTS := ["bazaar", "registan", "mahalla", "shahizinda", "palace"]
const GOAL_VALUE := {"bazaar": 100, "registan": 200, "mahalla": 150, "shahizinda": 180, "palace": 250}   # сколько стоит цель района при сдаче
const DTEXT := {
	"bazaar": {
		"name": "Базар", "sub": "Ночной базар Сиаб",
		"intro": ["Ночь на Базаре. Достань золотой ключ из хранилища: он открывает северные ворота в Регистан.", "Люк во дворе ведёт в логово: через него можно унести добычу без ключа."],
		"got": "Золотой ключ у тебя! Северные ворота ведут в Регистан.", "got_float": "Ключ!",
		"hud": "Золотой ключ: к воротам!", "gate_open": "Пройти в Регистан", "gate_locked": "Ворота заперты: нужен ключ",
		"gate_msg": "Ворота заперты. Нужен золотой ключ из хранилища.", "goal": "Ключ", "left": "Ключ остался в хранилище",
	},
	"registan": {
		"name": "Регистан", "sub": "Площадь трёх медресе",
		"intro": ["Регистан. Астролябия Улугбека хранится в библиотеке его медресе, на западе площади.", "Ночные дозорные носят фонари: в их свете тебя видно издалека.", "Уходи через ворота мечети Тилля-Кори на севере. Люк в кяриз у южного въезда унесёт добычу без астролябии."],
		"got": "Астролябия Улугбека у тебя! Уходи через ворота Тилля-Кори.", "got_float": "Астролябия!",
		"hud": "Астролябия: к воротам Тилля-Кори!", "gate_open": "Уйти с астролябией", "gate_locked": "Без астролябии не уйти",
		"gate_msg": "Ради астролябии Улугбека и шли. Без неё через ворота не уходи.", "goal": "Астролябия", "left": "Астролябия осталась в медресе",
	},
	"mahalla": {
		"name": "Махалля", "sub": "Окраина: поля, сады и арыки",
		"intro": ["Махалля на окраине. Сундук сборщика податей стоит у него в доме, у айвана на северо-западе.", "В хлопке, пригнувшись (Shift), тебя не видно. В арыке шаги плещут на всю округу.", "Уходи через ворота гузара на северо-востоке. Люк у поля унесёт добычу и без податей."],
		"got": "Сундук сборщика податей вскрыт! Уходи через ворота гузара.", "got_float": "Подати!",
		"hud": "Подати: к воротам гузара!", "gate_open": "Уйти с податями", "gate_locked": "Ворота гузара: сначала подати",
		"gate_msg": "Шли за податями. Без них через ворота гузара не уходи.", "goal": "Подати", "left": "Подати остались в сундуке",
	},
	"shahizinda": {
		"name": "Шахи-Зинда", "sub": "Улица мавзолеев",
		"intro": ["Шахи-Зинда. В пустом склепе на северо-востоке люди Зулмат-бека прячут серебро на подкуп.", "В усыпальницах плиты-ловушки: крадись (Shift), и увидишь их раньше, чем они тебя.", "Уходи через арку в конце улицы. Люк у ворот унесёт добычу и без тайника."],
		"day_intro": ["День на Шахи-Зинде: паломники идут вверх по лестнице, смотрители следят за порядком.", "Паломника стража не трогает. Хватают только того, кого заметили на краже.", "Тайник Зулмат-бека в склепе на северо-востоке. Плиты-ловушки в усыпальницах никуда не делись."],
		"got": "Тайник Зулмат-бека вскрыт! Уходи через арку в конце улицы.", "got_float": "Тайник!",
		"hud": "Серебро Зулмат-бека: к арке!", "gate_open": "Уйти с серебром", "gate_locked": "Арка: сначала тайник",
		"gate_msg": "Шли за серебром Зулмат-бека. Без него через арку не уходи.", "goal": "Тайник", "left": "Тайник остался в склепе",
	},
	"palace": {
		"name": "Дворец эмира", "sub": "Ночь перстня",
		"intro": ["Дворец эмира. Нигора открыла калитку гарема: дальше сад, казна, подземелье и тронный зал на севере.", "Зулмат-бек ходит по тронному залу. Перстень можно снять у него со спины или забрать в бою.", "С перстнем уходи через ворота зала стражи на северо-востоке."],
		"got": "Перстень Зулмат-бека у тебя! Уходи через ворота зала стражи.", "got_float": "Перстень!",
		"hud": "Перстень: к воротам зала стражи!", "gate_open": "Уйти с перстнем", "gate_locked": "Ворота: сначала перстень",
		"gate_msg": "Без перстня Зулмат-бека уходить незачем.", "goal": "Перстень", "left": "Перстень остался у Зулмат-бека",
	},
}


class Hero:
	var pos := Vector2.ZERO
	var face := 0.0
	var hp := 5
	var max_hp := 5
	var inv_t := 0.0
	var roll_t := 0.0
	var roll_cd := 0.0
	var roll_dir := Vector2.RIGHT
	var atk_t := 0.0
	var atk_dur := 0.3
	var atk_hit := true
	var atk_cd := 0.0
	var combo := 0
	var combo_t := 0.0
	var steal = null
	var pick = null
	var knives := 4
	var weapon = null
	var coins := 0
	var key := false
	var dead := false
	var dead_t := 0.0
	var t := 0.0
	var moving := false
	var sneaking := false
	var kb := Vector2.ZERO
	var stride_distance := 0.0
	var step_t := 0.0
	var flash := 0.0
	var holster := false
	var trade = null        # открытый прилавок: {"p": прилавок, "sel": номер товара}
	var carry = null        # краденое в руках: {"id": товар, "m": торговец}
	var purse0 := 0         # сколько монет взял из тайника на дневной базар
	var hide = null         # укрытие: {"kind": barrel|fountain, "p": предмет, "phase": in|inside|out, "t", "left", "from"}
	var crowd := false      # днём смешался с толпой
	var numb_t := 0.0       # затекли ноги после бочки: идёт медленно
	var wet_t := 0.0        # мокрый после фонтана
	var bag: Array = []     # краденые ценности: {"id": товар, "from": у кого украл}; сдаются по цене value или продаются
	var blades: Array = []  # зачарованные клинки с собой (из логова и найденные в этом забеге)
	var found: Array = []   # клинки, найденные в этом забеге: станут твоими, когда сдашь добычу
	var blade_on := ""      # какой клинок в руке ("" — нет)
	var faint_t := 0.0      # лежит в обмороке от голода
	var faint_cd := 20.0
	var sick_t := 0.0       # тошнит от несвежей еды
	var retch_cd := 0.0
	var growl_cd := 8.0
	var furn: Array = []    # украденная мебель: станет твоей, когда сдашь добычу
	var field := false      # пригнулся в хлопковом поле махалли
	var td_t := 0.0         # анимация тихого убийства
	var spin := false       # идёт круговой удар саблей
	var hurt_t := 0.0       # отшатнулся от удара
	var eat_t := 0.0        # жуёт
	var keyring := false    # связка ключей начальника стражи: замки Регистана открываются сразу
	var letters: Array = [] # найденные письма: прочтёшь в логове, когда сдашь добычу
	var pets: Array = []    # уведённые животные: идут следом, станут твоими, когда сдашь добычу
	var snack := 0          # узелок с едой с дастархана
	var treats := 0         # лепёшки для собак стражи
	var kick_t := 0.0       # пинок: идёт анимация
	var kick_cd := 0.0
	var cover_t := 0.0      # лежит, спрятав голову в чапан
	var burned := false     # в форме стражника опознали: в этом забеге она уже не обманет
	var new_clothes: Array = []   # снятая в забеге одежда: станет твоей, когда сдашь добычу
	var sell = null         # разговор о краденом: {"e": что продаём, "why": own|mark}


class Enemy:
	var type := "guard"
	var pos := Vector2.ZERO
	var face := 0.0
	var hp := 4
	var state := "patrol"
	var alert := 0.0
	var wps: Array = []
	var wpi := 0
	var wait := 0.0
	var path: Array = []
	var path_i := 0
	var path_goal := Vector2i(-1, -1)
	var repath := 0.0
	var last_seen := Vector2.ZERO
	var unseen := 0.0
	var look_t := 0.0
	var stun := 0.0
	var windup := 0.0
	var swing := 0.0
	var cd := 0.0
	var armed := true
	var wid := "spear"
	var flash := 0.0
	var t := 0.0
	var jump := 0.0
	var dead := false
	var dead_t := 0.0
	var moving := false
	var base_face := 0.0
	var robbed := false
	var atk_dir := Vector2.ZERO
	var noise_pos := Vector2.ZERO
	var kb := Vector2.ZERO
	# горожане дневного базара (type merchant, citizen)
	var style := ""
	var nm := ""
	var stall = null
	var home := Vector2.ZERO
	var home_face := 0.0
	var busy_face := -PI / 2.0
	var cyc := 0.0
	var mood := 1.0
	var refuse_t := 0.0
	var wary_t := 0.0
	var notice := 0.0
	var missing := false
	var doze := false
	var tug := 0.0
	var grab_t := 0.0
	var shout_cd := 0.0
	var alerted_n := 0
	var anim := ""
	var target := Vector2.ZERO
	var customer = null      # торговец: покупатель, на которого он отвлёкся
	var shop = null          # прохожий: прилавок, у которого он покупает
	var recog := 0.0         # стражник присматривается к вору в форме
	var stripped := false    # с поверженного стражника сняли форму
	var body_seen := false   # тело уже видела стража
	var body_hidden := false # тело спрятано в темноте или у укрытия
	var last_dir: Array = []  # сторона спрайта в прошлом кадре (без мигания у диагонали)
	var fed_t := 0.0         # пёс накормлен: не лает
	var bark_cd := 0.0
	var brk_t := 0.0         # щитоносец сбит пинком: щит опущен
	var chase_p2 := false    # гонится за вторым вором
	var boss := ""           # босс-цель кражи: changer (меняла Базара) или captain (начальник ночной стражи)


var lvl: Lvl
var hero: Hero
var enemies: Array = []
var props: Array = []
var projs: Array = []
var floaters: Array = []
var msgs: Array = []
var world: Node2D
var light_mat: ShaderMaterial
var lights_cache: Array = []
var cam := Vector2.ZERO
var cam_f := Vector2.ZERO
var shake := 0.0
# звук: пул проигрывателей, фон района, счётчик сыгранного (для проверок без звуковой карты)
var sfx_players: Array = []
var sfx_rr := 0
var amb_player: AudioStreamPlayer = null
var mus_player: AudioStreamPlayer = null
var mus_ready := false        # музыка собирается в фоне после звуков
var music_on := true          # M — включить или выключить музыку
var mus_cur := ""             # что играет сейчас
var mus_vol := -40.0          # текущая громкость (для плавной смены)
var mus_calm := 0.0
# кооп на одной клавиатуре: второй вор (Карим) на стрелках
var coop := false             # P в логове — включить второго игрока
var p2 = null                 # {pos, face, hp, down, cd, steal, whistle, t, moving, sneak}
var inp2 := {"move": Vector2.ZERO, "sneak": false, "strike": false, "use": false, "whistle": false}           # сколько секунд нет погони (музыка погони держится ещё немного)
var amb_name := ""
var sfx_log := {}
var sfx_ready := false        # звуки собираются в фоновом потоке при запуске
# частицы: пыль, брызги, искры, монеты; вспышка колокола на весь экран
var fx_parts: Array = []
var bell_flash := 0.0
var time := 0.0
var mode := "play"          # lair, play, dead, win
var mode_t := 0.0
var bank := 0
var runs := 0
var chase_time := 0.0
var bell_done := false
var ever_chase := false
var stat := {"kills": 0, "backstab": 0, "pickpocket": 0, "disarm": 0, "loot": 0, "hits": 0, "bell": 0, "picks": 0, "bought": 0, "stolen": 0, "caught": 0, "sold": 0}
var win_info := {}
var inp := {"move": Vector2.ZERO, "sneak": false, "roll": false, "attack": false, "throw": false, "interact": false, "switch": false, "aim": Vector2.ZERO, "steal2": false, "haggle": false, "num": 0, "tab": false, "cover": false}
var prev_keys := {}
var hint_t := 14.0
var autotest := false
var god := false
var shot := ""
var shot_wait := 1.0
var shot_tp := Vector2(-1, -1)
var bot := {}
var noise_vis := 0.0
var lamps: Array = []
var scn := false
var shotdir := ""
var shot_seen := {}
var save_path := SAVE
var up := {}                 # купленные улучшения: id -> уровень
var lair_tex: ImageTexture
var lair_torches: Array = []  # экранные позиции пламени в логове
var lair_sel := 0
var hero_name := ""
var kit := "knife"            # своё оружие: нож, праща или сабля
var kits_own: Array = ["knife"]
var hero_look := ["hero", "breathe", 0]   # что сейчас нарисовано: чтобы найти ладонь
var hero_drag = null          # тело, которое тащит вор
var alarm_t := 0.0            # нашли тело: стража настороже
var difficulty := "pickpocket"
# сложность выбирают при новой игре: «Карманник» мягче, «Тень» для хардкора
const DIFFS := {
	"pickpocket": {"name": "Карманник", "sight": 0.85, "gain": 0.8, "hp": 1, "jail": 1, "bank_loss": 0.0,
		"desc": "Стража видит ближе и замечает медленнее, у вора лишнее сердце. Схватили — день в зиндане."},
	# для автотестов: прежние числа без поправок
	"base": {"name": "Обычная", "sight": 1.0, "gain": 1.0, "hp": 0, "jail": 1, "bank_loss": 0.0, "desc": ""},
	"shadow": {"name": "Тень", "sight": 1.2, "gain": 1.25, "hp": 0, "jail": 2, "bank_loss": 0.2,
		"desc": "Стража видит дальше и замечает быстрее. Схватили — два дня в зиндане, и пятую часть тайника растащат."},
}
var name_buf := ""
var story := {"seen": [], "letters": [], "fence": "", "friend": false, "keys": false, "ending": ""}
var scene = null              # сцена сюжета на экране логова
var friend = null             # друг-сирота Карим в забеге
var friend_force := false     # для проверок и снимков: Карим всегда приходит
var scn_no_friend := false
const FRIEND_CHANCE := 0.55
const FRIEND_CD := 20.0
var lair_msg := ""
var lair_msg_t := 0.0
var lmb_prev := false
var start_lair := true
var district := 0             # номер района в DISTRICTS
var traps: Array = []         # плиты-ловушки Шахи-Зинды: {t, seen, sprung}
var start_district := 0       # с какого района начинать (для проверок и снимков: --district=registan)
var trophies := 0             # цели прошлых районов этого забега (ключ Базара), сдаются вместе с добычей
var title_t := 0.0            # заставка с названием района
var clean_shot := false       # --clean: снимок без подсказок, сообщений и заставки
var daytime := false          # выход днём: на Базаре ярмарка (Регистан всё равно ночью)
var wanted := false           # днём: вора ищут (после замеченной кражи), стража хватает его на глаз
var wanted_t := 0.0
var blades_own := {}          # клинки в логове: id -> {"read": прочитан писцом, "days": дней до конца чтения, -1 не начато}
var scripts: Array = []       # прочитанные свитки-ключи: "ar", "fa"
var scribe_news := ""         # что писец успел за забег (сказать в логове)
var blade_card := ""          # панель «на клинке вязь» после находки
var blade_card_t := 0.0
var lock_msg_t := 0.0
var bahshi: Enemy = null
var hunger := 100.0           # сытость вора (сохраняется)
var clock := 400.0            # время суток в секундах цикла (сохраняется)
var day_n := 1                # какой по счёту день
var was_day := false          # днём на ярмарке: заметить, когда сядет солнце
var sleep_t := 0.0            # затемнение, пока вор спит в логове
var rooms_open: Array = ["living"]   # открытые комнаты логова (сохраняется)
var furn_stock := {}          # мебель в запасе: id -> сколько
var placed := {}              # что стоит в комнатах: "комната:номер места" -> id мебели
var rested := false           # выспался на тахте: бонус в следующий забег
var lair_tab := "masters"     # правая панель логова: masters (мастера) или home (дом)
var home_sel := 0
var bank_overflow := 0        # сколько не влезло в тайник при последней сдаче
var clothes_own: Array = []   # купленная или снятая одежда (сохраняется)
var worn := {"body": "", "head": ""}   # что надето
var stash := {"coins": 0, "items": []}  # тайник под полом: монеты и вещи {"type": blade|cloth, "id"}
var heat := 0                 # насколько вора ищут: шумные забеги и побеги поднимают, тихие опускают
var hot_stock := {}           # краденая мебель в запасе: id -> сколько
var hot_slots: Array = []     # места в доме, где стоит краденая мебель
var inspect = null            # обыск: {"q": вопросы, "i": текущий, "fails": провалы, "log": итог}
var jail = null               # зиндан: {"days": осталось, "served": отсижено, "dig": ночей подкопа, "robbed": логово обнесли}
var stash_sel := 0
var beds: Array = []          # грядки: {"crop": "" или id, "grow": дней роста, "dry": дней без полива, "watered": последний день полива, "rot": сгнило}
var pantry: Array = []        # запасы с огорода: {"id": культура, "day": когда собрано}
var garden_day := 1           # до какого дня огород уже прожил
var garden_sel := 0
var seed_pick := "sabzi"
var pen: Array = []           # животные в загоне: {"kind", "owner", "hid": дней скрыта примета (-1 навсегда, 0 видна)}
var pen_sel := 0
var demo_sneak := false       # для снимков: вор всё время крадётся
var dest := "bazaar"          # куда выходить из логова: Базар (потом Регистан) или Махалля      # днём у фонтана играет бахши, вокруг толпа


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	randomize()
	if DisplayServer.get_name() != "headless":
		for k in 10:
			var ap := AudioStreamPlayer.new()
			add_child(ap)
			sfx_players.append(ap)
		amb_player = AudioStreamPlayer.new()
		add_child(amb_player)
		mus_player = AudioStreamPlayer.new()
		add_child(mus_player)
		WorkerThreadPool.add_task(_sfx_build)
	for a in OS.get_cmdline_user_args():
		if a == "--scn":
			scn = true
			god = false
		if a == "--coop":
			coop = true
		if a == "--autotest":
			autotest = true
			god = true
		if a.begins_with("--shot="):
			shot = a.substr(7)
		if a.begins_with("--shotdir="):
			shotdir = a.substr(10)
		if a.begins_with("--wait="):
			shot_wait = float(a.substr(7))
		if a == "--clean":
			clean_shot = true
		if a.begins_with("--weather="):
			air.forced = air.KEYS.find(a.substr(10))
		if a == "--day":
			daytime = true
		if a.begins_with("--district="):
			start_district = maxi(0, DISTRICTS.find(a.substr(11)))
		if a.begins_with("--tp="):
			var parts := a.substr(5).split(",")
			shot_tp = Vector2(float(parts[0]), float(parts[1]))
	# тесты и снимки не трогают настоящее сохранение игрока
	if autotest or scn or shot != "" or shotdir != "":
		save_path = "user://save_test.json"
		start_lair = false
	else:
		_load_save()
	for a in OS.get_cmdline_user_args():
		if a == "--lair":
			start_lair = true
		if a.begins_with("--bank="):
			bank = int(a.substr(7))
		if a.begins_with("--sel="):
			lair_sel = int(a.substr(6))
		if a.begins_with("--up="):
			for kv in a.substr(5).split(","):
				var pr := kv.split(":")
				if pr.size() == 2:
					up[pr[0]] = int(pr[1])
	world = Node2D.new()
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.draw.connect(_draw_world)
	add_child(world)
	var cr := ColorRect.new()
	cr.size = Vector2(1280, 720)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light_mat = ShaderMaterial.new()
	light_mat.shader = load("res://light.gdshader")
	cr.material = light_mat
	cr.z_index = 50
	add_child(cr)
	var hud := Node2D.new()
	hud.set_script(load("res://hud.gd"))
	hud.main = self
	hud.z_index = 60
	add_child(hud)
	_prewarm()
	_bake_lair()
	_new_run()
	if start_lair:
		var keep := lair_sel
		_enter_lair()
		lair_sel = keep
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--demo="):
			var parts := a.substr(7).split(":")
			hero.coins = int(parts[1]) if parts.size() > 1 else 0
			if parts[0] in ["room","roof","jump"] and not streets.doors.is_empty() and shot != "":
				streets.index = clampi(hero.coins,0,2)
				hero.coins = 0
				hunger = 75
				if parts[0] == "room":
					streets.enter(self,false)
				else:
					streets.roof()
					if parts[0] == "jump":
						streets.pos.x += 130
						streets.start_jump()
			elif parts[0] == "escape":
				_escape()
			elif parts[0] == "win":
				hero.key = true
				_win()
			elif parts[0] in ["trade", "steal", "caught"]:
				_demo_fair(parts[0])
			elif parts[0] in ["barrel", "fountain", "crowd", "sell", "blade", "scribe", "hunger", "meal", "dusk", "bed", "home", "kazan", "cover", "uniform", "wardrobe", "inspect", "jail", "garden", "pen", "pets", "field", "changer", "captain", "tree", "fx", "takedown", "stun", "hound", "kick", "coop"]:
				_demo_new(parts[0])
			elif parts[0] == "name":
				mode = "name"
				name_buf = "Тимур"
			elif parts[0] == "arms":
				_enter_lair()
				lair_tab = "arms"
				bank = 160
				kits_own = ["knife", "sling"]
				kit = "sling"
				arms_sel = 2
			elif parts[0] == "diff":
				mode = "diff"
				name_buf = "Тимур"
				difficulty = "shadow"
			elif parts[0] == "friend":
				story["friend"] = true
				friend_force = true
				_spawn_friend()
				_demo_new("friend")
			elif parts[0].begins_with("scene_"):
				if hero_name == "":
					hero_name = "Тимур"
				_enter_lair()
				msgs = []
				_story_play(parts[0].substr(6))
				if scene["choice"].size() > 0:
					scene["i"] = scene["lines"].size() - 1
				else:
					scene["i"] = mini(1, scene["lines"].size() - 1)
				if parts.size() > 1:
					scene["i"] = clampi(int(parts[1]), 0, scene["lines"].size() - 1)
			streets.walking = false   # демо-кадры логова показывают меню
	if shot != "":
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--clock="):
				clock = fposmod(float(arg.substr(8)),CYCLE)
				air.update(self,0)
	if scn or autotest:
		difficulty = "base"
	tutor.enabled = not scn and not autotest and shot == "" and shotdir == ""
	# первый запуск: сначала имя вора
	if hero_name == "" and not scn and not autotest and shot == "" and shotdir == "":
		mode = "name"
	if scn:
		call_deferred("_run_scenarios")


func _prewarm() -> void:
	for st in ["hero", "hero_chapan", "hero_doppi", "hero_chapan_doppi", "guard", "archer", "watch"] + CIV_STYLES:
		for d in ["right", "down", "up"]:
			for an in Rig.FRAMES.keys():
				for f in Rig.FRAMES[an]:
					Pix.tex("rig:%s:%s:%s" % [st, d, an], f)
	for n in ["c_chapan", "c_doppi", "c_uniform", "kurpacha", "f_kovyor", "kovyor_roll", "f_kovyor_floor", "f_tahta", "f_dastarkhan", "f_kazan", "kazan", "f_sunduk", "hbarrel", "keyscroll", "bl_pchak", "bl_sabre", "bl_star", "ic_scribe", "barrel", "crate", "sack", "plant", "urn", "stall", "pillar", "fountain", "table", "cushion", "chest", "coin", "heart", "heart0", "dagger", "spear", "bow", "mace", "sword", "kumgan", "scrolls", "candle", "suzani", "astrolabe", "lampstand", "lantern", "axe", "pchak", "shield", "armor", "plov", "samsa", "non", "melon", "grapes", "lagan", "atlas"]:
		Pix.tex(n)
	Pix.tex("astrolabe", 1)
	Pix.tex("lantern", 1)


func _load_save() -> void:
	if FileAccess.file_exists(save_path):
		var f := FileAccess.open(save_path, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			streets.restore(d.get("streets", {}))
			tutor.restore(d.get("tutor", {}))
			bank = int(d.get("bank", 0))
			runs = int(d.get("runs", 0))
			daytime = bool(d.get("day", false))
			hunger = clampf(float(d.get("hunger", 100.0)), 0.0, 100.0)
			clock = fposmod(float(d.get("clock", 400.0)), CYCLE)
			rooms_open = ["living"]
			for r in d.get("rooms", []):
				if not (String(r) in rooms_open):
					rooms_open.append(String(r))
			furn_stock = {}
			var fs = d.get("furn", {})
			if fs is Dictionary:
				for k in fs.keys():
					if FURN.has(String(k)):
						furn_stock[String(k)] = int(fs[k])
			placed = {}
			var pl = d.get("placed", {})
			if pl is Dictionary:
				for k in pl.keys():
					if FURN.has(String(pl[k])):
						placed[String(k)] = String(pl[k])
			rested = bool(d.get("rested", false))
			clothes_own = []
			for k in d.get("clothes", []):
				if CLOTHES.has(String(k)):
					clothes_own.append(String(k))
			var st = d.get("stash", {})
			stash = {"coins": 0, "items": []}
			if st is Dictionary:
				stash["coins"] = int(st.get("coins", 0))
				for it in st.get("items", []):
					if it is Dictionary:
						stash["items"].append({"type": String(it.get("type", "")), "id": String(it.get("id", ""))})
			heat = int(d.get("heat", 0))
			beds = []
			for b in d.get("beds", []):
				if b is Dictionary:
					beds.append({"crop": String(b.get("crop", "")), "grow": int(b.get("grow", 0)), "dry": int(b.get("dry", 0)), "watered": int(b.get("watered", 0)), "rot": bool(b.get("rot", false))})
			pantry = []
			for it in d.get("pantry", []):
				if it is Dictionary and CROPS.has(String(it.get("id", ""))):
					pantry.append({"id": String(it["id"]), "day": int(it.get("day", 1))})
			garden_day = int(d.get("garden_day", day_n))
			dest = String(d.get("dest", "bazaar"))
			if not (dest in DISTRICTS) or dest == "registan":
				dest = "bazaar"
			hero_name = String(d.get("name", ""))
			kits_own = ["knife"]
			for kk in d.get("kits", []):
				if KITS.has(String(kk)) and not (String(kk) in kits_own):
					kits_own.append(String(kk))
			kit = String(d.get("kit", "knife"))
			if not (kit in kits_own):
				kit = "knife"
			difficulty = String(d.get("diff", "pickpocket"))
			music_on = bool(d.get("music", true))
			if not DIFFS.has(difficulty):
				difficulty = "pickpocket"
			var sto = d.get("story", {})
			if sto is Dictionary:
				for k in story.keys():
					if sto.has(k):
						story[k] = sto[k]
			pen = []
			for a in d.get("pen", []):
				if a is Dictionary and ANIMALS.has(String(a.get("kind", ""))):
					pen.append({"kind": String(a["kind"]), "owner": String(a.get("owner", "")), "hid": int(a.get("hid", 0))})
			hot_stock = {}
			var hs = d.get("hot_stock", {})
			if hs is Dictionary:
				for k in hs.keys():
					hot_stock[String(k)] = int(hs[k])
			hot_slots = []
			for k in d.get("hot_slots", []):
				hot_slots.append(String(k))
			jail = null
			var jd = d.get("jail", null)
			if jd is Dictionary:
				jail = {"days": int(jd.get("days", 1)), "served": int(jd.get("served", 0)), "dig": int(jd.get("dig", 0)), "robbed": bool(jd.get("robbed", false))}
			worn = {"body": "", "head": ""}
			var wd = d.get("worn", {})
			if wd is Dictionary:
				for k in ["body", "head"]:
					var cid := String(wd.get(k, ""))
					if cid in clothes_own:
						worn[k] = cid
			day_n = int(d.get("day_n", 1))
			up = {}
			var u = d.get("up", {})
			if u is Dictionary:
				for k in u.keys():
					up[String(k)] = int(u[k])
			blades_own = {}
			var bl = d.get("blades", {})
			if bl is Dictionary:
				for k in bl.keys():
					if BLADES.has(String(k)) and bl[k] is Dictionary:
						blades_own[String(k)] = {"read": bool(bl[k].get("read", false)), "days": int(bl[k].get("days", -1))}
			scripts = []
			var sc = d.get("scripts", [])
			if sc is Array:
				for k in sc:
					if SCRIPTS.has(String(k)):
						scripts.append(String(k))


func _save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"streets": streets.data(), "tutor": tutor.data(), "bank": bank, "runs": runs, "up": up, "day": daytime, "blades": blades_own, "scripts": scripts, "hunger": hunger, "clock": clock, "day_n": day_n, "rooms": rooms_open, "furn": furn_stock, "placed": placed, "rested": rested, "clothes": clothes_own, "worn": worn, "stash": stash, "heat": heat, "hot_stock": hot_stock, "hot_slots": hot_slots, "jail": jail, "beds": beds, "pantry": pantry, "garden_day": garden_day, "pen": pen, "dest": dest, "name": hero_name, "story": story, "diff": difficulty, "kit": kit, "kits": kits_own, "music": music_on}))


# ---------- улучшения ----------

func _up(id: String) -> int:
	return int(up.get(id, 0))


func _up_def(id: String) -> Dictionary:
	for u in UPGRADES:
		if u["id"] == id:
			return u
	return {}


# цена следующего уровня; -1, если улучшение уже на максимуме
func _up_cost(id: String) -> int:
	var costs: Array = _up_def(id)["costs"]
	var lv := _up(id)
	return int(costs[lv]) if lv < costs.size() else -1


func _buy(id: String) -> bool:
	var cost := _up_cost(id)
	var u := _up_def(id)
	if cost < 0:
		_lair_say("%s: уже лучше не бывает." % u["name"])
		return false
	if bank < cost:
		_lair_say("Не хватает монет: нужно %d, в тайнике %d." % [cost, bank])
		return false
	bank -= cost
	up[id] = _up(id) + 1
	_save()
	_lair_say("Куплено: %s, уровень %d." % [u["name"], _up(id)])
	return true


func _quiet_k() -> float:
	return 1.0 - 0.2 * float(_up("quiet"))


func _edge_k() -> float:
	return 1.0 + 0.3 * float(_up("edge"))


func _steal_k() -> float:
	return 1.0 - 0.2 * float(_up("fingers"))


# ---------- запуск забега ----------

var air := preload("res://atmosphere.gd").new()
var streets = preload("res://streets.gd").new()
var tutor = preload("res://tutor.gd").new()
var pending_ending := ""


func _new_run() -> void:
	streets.reset_run()
	pending_ending = ""
	mode = "play"
	mode_t = 0.0
	# нажатие, которым вышли из логова, не должно сработать в забеге
	inp["roll"] = false
	inp["interact"] = false
	inp["steal2"] = false
	inp["haggle"] = false
	inp["num"] = 0
	ever_chase = false
	trophies = 0
	stat = {"kills": 0, "backstab": 0, "pickpocket": 0, "disarm": 0, "loot": 0, "hits": 0, "bell": 0, "picks": 0, "bought": 0, "stolen": 0, "caught": 0, "sold": 0}
	hint_t = 14.0
	hero = Hero.new()
	hero.face = 0.0
	hero.weapon = null
	hero.max_hp = 5 + _up("hp") + (1 if _has_furn("kovyor") else 0) + int(DIFFS[difficulty]["hp"])
	hero.hp = hero.max_hp
	hero.knives = 4 + _up("knives") + (2 if rested else 0)
	hero.snack = 1 if _has_furn("dastarkhan") else 0
	for k in ["body", "head"]:
		if worn[k] != "" and (not (worn[k] in clothes_own) or _stash_has("cloth", worn[k])):
			worn[k] = ""
	rested = false
	# прочитанные клинки из логова идут с вором; первый сразу в руке
	for b in BLADES.keys():
		if _blade_home(b) and _blade_known(b):
			hero.blades.append(b)
	if not hero.blades.is_empty():
		hero.blade_on = hero.blades[0]
		hero.holster = true
	# днём вор берёт из тайника кошелёк на покупки (при смерти пропадёт вместе с добычей)
	hero.purse0 = 0
	var to_d: int = start_district if start_district != 0 else maxi(0, DISTRICTS.find(dest))
	if not (DISTRICTS[to_d] in DAY_DISTRICTS):
		daytime = false
	if daytime:
		var purse := mini(bank, 60)
		bank -= purse
		hero.coins = purse
		hero.purse0 = purse
		_save()
	# выбор «днём» или «ночью» подводит часы: ночью до утра, днём до вечера
	if daytime and not _clock_is_day():
		_advance_clock_to(DAY_START)
	elif not daytime and _clock_is_day():
		_advance_clock_to(NIGHT_START)
	district = to_d
	_load_district()
	was_day = _is_day()
	if hero.purse0 > 0:
		_say("Взял из тайника кошелёк на базар: %d монет." % hero.purse0, 5.0)
	bot = {"stage": 0, "t": 0.0, "stuck": 0.0, "last": Vector2.ZERO}
	_spawn_friend()
	_spawn_p2()


# загрузка района: карта, предметы, стража, свет. Герой и его добыча переходят как есть.
func _load_district() -> void:
	var dk: String = DISTRICTS[district]
	# в Регистан вор приходит затемно: там пока только ночь
	var dusk_walk := dk in ["registan", "mahalla"] and _clock_is_day()
	if dusk_walk:
		_advance_clock_to(NIGHT_START)
	lvl = Lvl.new()
	lvl.key = dk
	lvl.build()
	RenderingServer.set_default_clear_color(Pix.PAL[dk]["void"])
	enemies = []
	props = []
	projs = []
	floaters = []
	msgs = []
	chase_time = 0.0
	bell_done = false
	wanted = false
	wanted_t = 0.0
	bahshi = null
	traps = []
	hero.key = false
	hero_drag = null
	alarm_t = 0.0
	hero.steal = null
	hero.pick = null
	for a in hero.pets:
		a["pos"] = lvl.start_pos * TS + Vector2(-40, 10)
	if friend != null:
		friend["pos"] = lvl.start_pos * TS + Vector2(-50, 20)
		friend["go"] = null
	if p2 != null:
		p2["pos"] = lvl.start_pos * TS + Vector2(50, 10)
	hero.trade = null
	hero.carry = null
	hero.hide = null
	hero.crowd = false
	hero.sell = null
	hero.pos = lvl.start_pos * TS
	hero.face = -PI / 2.0 if dk == "registan" else 0.0
	if dk == "registan":
		_props_registan()
		_enemies_registan()
	elif dk == "mahalla":
		_props_mahalla()
		_enemies_mahalla()
	elif dk == "shahizinda":
		_props_shahizinda()
		_enemies_shahizinda()
		_civs_shahizinda()
	elif dk == "palace":
		_props_palace()
		_enemies_palace()
	else:
		_props_bazaar()
		_enemies_bazaar()
		_merchants_bazaar()
	_place_hideouts(dk)
	_place_letter(dk)
	if dk == "bazaar":
		# мебель для логова, которую можно унести: казан чайханщика и свёрнутый ковёр во дворе
		_prop("kazan", 56.8, 34.8, [], false, "furn", {"furn": "kazan", "label": "Казан чайханщика", "time": 1.6})
		_prop("kovyor_roll", 14.0, 36.6, [], false, "furn", {"furn": "kovyor", "label": "Свёрнутый ковёр", "time": 1.4})
		# животные: пёс чайханщика, кошка у прилавков, верблюд во дворе
		# уведённое и не возвращённое хозяину животное на базар не вернётся
		if not _pen_has("dog"):
			_prop("a_dog", 59.6, 34.4, [], false, "animal", {"animal": "dog", "owner": "Чайханщик", "label": "пса чайханщика", "time": 1.3})
		if not _pen_has("cat"):
			_prop("a_cat", 40.6, 23.6, [], false, "animal", {"animal": "cat", "owner": "Медник Анвар-ака", "label": "кошку медника", "time": 0.9})
		# верблюд привязан у ворот, и в люк он не пролезет: уводить только через ворота
		if not _pen_has("camel"):
			_prop("a_camel", 59.8, 11.8, [], false, "animal", {"animal": "camel", "owner": "Караванщик", "label": "верблюда караванщика", "time": 2.2})
	lamps = []
	for p in props:
		if p["name"] == "stall":
			lamps.append(Vector4(p["pos"].x, p["pos"].y - 55.0, 250.0, 0.8))
		elif p["name"] == "fountain":
			lamps.append(Vector4(p["pos"].x, p["pos"].y - 30.0, 280.0, 0.6))
		elif p["name"] == "lampstand":
			lamps.append(Vector4(p["pos"].x, p["pos"].y - 84.0, 310.0, 1.0))
		elif p["name"] == "astrolabe":
			lamps.append(Vector4(p["pos"].x, p["pos"].y - 40.0, 170.0, 0.5))
	if dk == "registan":
		lamps.append(Vector4(32.0 * TS, 8.6 * TS, 240.0, 0.6))
		lamps.append(Vector4(32.0 * TS, 40.0 * TS, 200.0, 0.45))
	elif dk == "palace":
		lamps.append(Vector4(32.0 * TS, 6.0 * TS, 300.0, 0.8))
		lamps.append(Vector4(53.0 * TS, 34.0 * TS, 240.0, 0.6))
		lamps.append(Vector4(10.0 * TS, 34.0 * TS, 200.0, 0.55))
		lamps.append(Vector4(9.0 * TS, 14.0 * TS, 140.0, 0.4))
	elif dk == "shahizinda":
		lamps.append(Vector4(32.0 * TS, 6.6 * TS, 230.0, 0.6))
		lamps.append(Vector4(21.5 * TS, 6.4 * TS, 150.0, 0.5))
		lamps.append(Vector4(32.0 * TS, 39.0 * TS, 260.0, 0.6))
	elif dk == "mahalla":
		lamps.append(Vector4(32.5 * TS, 6.4 * TS, 240.0, 0.6))
		lamps.append(Vector4(48.0 * TS, 9.0 * TS, 260.0, 0.7))
		lamps.append(Vector4(12.5 * TS, 9.0 * TS, 220.0, 0.55))
		lamps.append(Vector4(6.5 * TS, 38.6 * TS, 200.0, 0.45))
	else:
		lamps.append(Vector4(56.5 * TS, 31.0 * TS, 260.0, 0.7))
		lamps.append(Vector4(12.0 * TS, 11.8 * TS, 300.0, 0.8))
		lamps.append(Vector4(57.0 * TS, 12.5 * TS, 260.0, 0.6))
		lamps.append(Vector4(7.0 * TS, 34.5 * TS, 200.0, 0.5))
	streets.arrive(self)
	air.setup(self)
	if shot_tp.x >= 0.0:
		hero.pos = shot_tp * TS
	cam_f = hero.pos - Vector2(640, 360)
	cam = cam_f.round()
	for line in ((DTEXT[dk].get("day_intro", DAY_INTRO) as Array) if _is_day() else DTEXT[dk]["intro"]):
		_say(line, 7.0)
	if dusk_walk:
		_say("Пока ты добирался до %s, стемнело." % ("Регистана" if dk == "registan" else "махалли"), 7.0)
	title_t = 3.2 if district > 0 or start_district > 0 or _is_day() else 0.0
	if clean_shot:
		msgs = []
		title_t = 0.0
		hint_t = 0.0


# ворота пройдены: цель района становится трофеем, вор идёт в следующий район
func _next_district() -> void:
	trophies += int(GOAL_VALUE[DISTRICTS[district]])
	district += 1
	_load_district()
	if not autotest:
		hint_t = 0.0


func _prop(name: String, tx: float, ty: float, cols: Array, los_block: bool = false, kind: String = "deco", extra: Dictionary = {}) -> Dictionary:
	var p := {"name": name, "pos": Vector2(tx, ty) * TS, "cols": cols, "los": los_block, "kind": kind, "taken": false, "t": 0.0}
	p.merge(extra, true)
	props.append(p)
	for c in cols:
		var cp: Vector2 = p["pos"] + c[0]
		var rr: float = c[1] + 10.0
		var t0 := lvl.tile_of(cp - Vector2(rr, rr))
		var t1 := lvl.tile_of(cp + Vector2(rr, rr))
		for yy in range(t0.y, t1.y + 1):
			for xx in range(t0.x, t1.x + 1):
				var cc := lvl.center_of(Vector2i(xx, yy))
				if cc.distance_to(cp) < rr + 14.0 and lvl.astar.is_in_boundsv(Vector2i(xx, yy)):
					lvl.astar.set_point_solid(Vector2i(xx, yy), true)
	return p


func _circ(r: float) -> Array:
	return [[Vector2.ZERO, r]]


func _props_bazaar() -> void:
	# двор
	_prop("barrel", 5.5, 31.4, _circ(16))
	_prop("barrel", 6.6, 31.3, _circ(16))
	_prop("crate", 15.5, 31.6, _circ(20))
	_prop("sack", 16.4, 32.7, _circ(14))
	_prop("crate", 5.5, 37.6, _circ(20))
	_prop("plant", 16.5, 37.9, _circ(14))
	_prop("barrel", 10.0, 31.3, _circ(16))
	_prop("urn", 12.5, 37.8, _circ(12), false, "deco")
	_prop("sack", 12.6, 36.0, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	_prop("hatch", 8.5, 33.4, [], false, "hatch", {"time": 0.0, "label": "Люк в подземный ход"})
	# рынок: лавки
	var sx := [26.0, 31.0, 40.0, 45.0]
	for k in 4:
		var kind := "loot"
		var ex := {}
		if _is_day():
			_trade_stall(sx[k], 26.8, STALL_TRADERS[k])
			continue
		if k == 1:
			kind = "weapon"
			ex = {"wid": "sabre", "label": "Сабля", "time": 0.7}
		else:
			var st = STALLS[(k * 2 + 1) % STALLS.size()]
			ex = {"label": st[0], "value": st[1] + randi() % 8, "time": 0.9}
		_prop("stall", sx[k], 26.8, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, kind, ex)
	var sx2 := [26.5, 32.0, 40.0, 45.0]
	for k in 4:
		var kind := "loot"
		var ex := {}
		# ночью торгуют только двое (дремлют у прилавков), днём все
		if _is_day() or k >= 2:
			_trade_stall(sx2[k], 36.2, STALL_TRADERS[4 + k])
			continue
		if k == 2:
			kind = "weapon"
			ex = {"wid": "mace", "label": "Булава", "time": 0.7}
		else:
			var st = STALLS[(k * 3 + 2) % STALLS.size()]
			ex = {"label": st[0], "value": st[1] + randi() % 8, "time": 0.9}
		_prop("stall", sx2[k], 36.2, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, kind, ex)
	_prop("fountain", 34.5, 32.0, [[Vector2(0, -22), 66.0]])
	_prop("pillar", 27.5, 31.5, [[Vector2(0, -6), 18.0]], true)
	_prop("pillar", 41.5, 31.5, [[Vector2(0, -6), 18.0]], true)
	for bp in [Vector2(23.4, 23.6), Vector2(24.5, 23.5), Vector2(46.6, 23.6), Vector2(23.5, 37.6), Vector2(46.5, 37.7)]:
		_prop("barrel", bp.x, bp.y, _circ(16))
	_prop("crate", 23.5, 28.6, _circ(20))
	_prop("crate", 46.4, 30.0, _circ(20))
	_prop("sack", 46.6, 24.8, _circ(14))
	# чайхана
	_prop("table", 55.0, 29.8, [[Vector2(0, -8), 30.0]])
	_prop("table", 58.2, 32.0, [[Vector2(0, -8), 30.0]])
	_prop("cushion", 54.0, 33.2, [], false, "deco")
	_prop("cushion", 59.3, 28.6, [], false, "deco")
	_prop("chest", 59.4, 27.5, _circ(20), false, "chest", {"locked": true, "pins": 2, "value": 48, "label": "Сундучок чайханщика", "time": 0.0, "speed": 1.0})
	_prop("sack", 53.6, 34.8, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	# переулок
	_prop("barrel", 30.0, 11.6, _circ(16))
	_prop("barrel", 31.1, 11.5, _circ(16))
	_prop("crate", 38.0, 14.8, _circ(20))
	_prop("barrel", 44.5, 14.7, _circ(16))
	_prop("sack", 36.0, 14.4, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	# хранилище
	_prop("chest", 12.0, 9.3, _circ(22), false, "keychest", {"locked": true, "pins": 4, "label": "Сундук с золотым ключом", "time": 0.0, "speed": 1.25})
	_prop("chest", 8.3, 9.3, _circ(20), false, "chest", {"locked": true, "pins": 2, "value": 60, "label": "Сундук с монетами", "time": 0.0, "speed": 1.0})
	_prop("plant", 6.8, 14.8, _circ(14))
	_prop("plant", 17.0, 14.8, _circ(14))
	_prop("urn", 16.4, 14.3, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	# двор у ворот
	_prop("crate", 53.6, 16.6, _circ(20))
	_prop("crate", 60.0, 16.6, _circ(20))
	_prop("barrel", 53.5, 9.8, _circ(16))
	_prop("barrel", 60.3, 9.8, _circ(16))
	_prop("plant", 58.9, 9.6, _circ(14))


func _enemy(type: String, tx: float, ty: float, wps: Array, face: float = 0.0) -> Enemy:
	var e := Enemy.new()
	e.type = type
	e.pos = Vector2(tx, ty) * TS
	e.face = face
	e.base_face = face
	e.hp = int({"guard": 4, "archer": 3, "watch": 5, "hound": 2, "shield": 5}[type])
	e.wid = String({"guard": "spear", "archer": "bow", "watch": "sabre", "hound": "dagger", "shield": "mace"}[type])
	if type == "hound":
		e.armed = false
	for w in wps:
		e.wps.append(Vector2(w) * TS)
	enemies.append(e)
	return e


func _enemies_bazaar() -> void:
	# рынок
	_enemy("guard", 24.5, 30.5, [Vector2(24.5, 30.5), Vector2(30, 24.2), Vector2(39, 24.2), Vector2(45.5, 30.5), Vector2(39, 33.2), Vector2(30, 33.2)])
	_enemy("guard", 24.0, 37.5, [Vector2(24, 37.5), Vector2(45, 37.5)])
	if _is_day():
		# днём на ярмарке больше стражи: у фонтана и вдоль западных прилавков
		_enemy("guard", 34.5, 29.0, [Vector2(34.5, 29.0)], PI / 2.0)
		_enemy("guard", 23.0, 33.0, [Vector2(23.0, 33.0), Vector2(23.0, 25.5)])
	# чайхана
	_enemy("archer", 54.5, 28.5, [Vector2(54.5, 28.5), Vector2(58, 28.5), Vector2(58, 33.8), Vector2(54.5, 33.8)])
	# переулок: главный меняла считает монеты, по бокам двое нукеров, патруль ходит у южной стены
	_enemy("guard", 25.0, 14.6, [Vector2(25, 14.6), Vector2(45, 14.6)])
	_enemy("guard", 46.0, 12.4, [Vector2(46, 12.4)], PI)
	_boss_changer()
	# хранилище
	# хранилище стережёт щитоносец: спереди его не взять
	_enemy("shield", 8.0, 13.5, [Vector2(8, 13.5), Vector2(16, 13.5), Vector2(16, 11.4), Vector2(8, 11.4)])
	# ворота
	_enemy("guard", 55.0, 13.0, [Vector2(55, 13), Vector2(60, 13)])
	_enemy("archer", 57.0, 15.6, [Vector2(57, 15.6)], -PI / 2.0)


# Регистан: площадь, медресе Улугбека с библиотекой, Тилля-Кори, галерея, Шердор
func _props_registan() -> void:
	# южный въезд: здесь вор входит с Базара
	_prop("hatch", 28.5, 40.4, [], false, "hatch", {"time": 0.0, "label": "Люк в кяриз"})
	_prop("crate", 26.8, 38.8, _circ(20))
	_prop("barrel", 36.4, 38.7, _circ(16))
	_prop("barrel", 37.2, 39.6, _circ(16))
	_prop("sack", 35.8, 41.9, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	# площадь: фонари на столбах, менялы, звезда в мостовой
	for lp in [Vector2(24.0, 24.0), Vector2(40.0, 24.0), Vector2(24.0, 32.6), Vector2(40.0, 32.6)]:
		_prop("lampstand", lp.x, lp.y, [[Vector2(0, -4), 10.0]], true)
	_prop("stall", 21.5, 28.6, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "loot", {"label": "Лавка менялы", "value": 30 + randi() % 8, "time": 0.9})
	_prop("stall", 43.0, 28.6, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "loot", {"label": "Бухарский шёлк", "value": 26 + randi() % 8, "time": 0.9})
	_prop("kumgan", 19.0, 35.4, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Медный кумган", "value": 22, "time": 0.7})
	_prop("crate", 44.8, 21.2, _circ(20))
	_prop("barrel", 19.0, 21.0, _circ(16))
	_prop("barrel", 44.9, 35.0, _circ(16))
	# медресе Улугбека: двор с хаузом и деревьями
	_prop("fountain", 9.0, 25.6, [[Vector2(0, -22), 66.0]])
	for tp in [Vector2(3.8, 24.6), Vector2(13.5, 19.8), Vector2(13.6, 30.9)]:
		_prop("plant", tp.x, tp.y, _circ(14))
	_prop("chest", 4.3, 30.6, _circ(20), false, "chest", {"locked": true, "pins": 2, "value": 52, "label": "Сундук мударриса", "time": 0.0, "speed": 1.05})
	_prop("kumgan", 12.4, 20.0, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Медный кумган", "value": 24, "time": 0.7})
	# библиотека Улугбека: астролябия на подставке, стеллажи звёздных таблиц
	_prop("astrolabe", 9.0, 8.5, _circ(22), false, "keychest", {"locked": true, "pins": 5, "label": "Астролябия Улугбека", "time": 0.0, "speed": 1.35})
	_prop("scrolls", 4.6, 7.8, [[Vector2(0, -8), 22.0]], true, "loot", {"label": "Звёздные таблицы", "value": 38, "time": 1.1})
	_prop("scrolls", 13.4, 7.8, [[Vector2(0, -8), 22.0]], true, "loot", {"label": "Трактат об астрономии", "value": 34, "time": 1.1})
	_prop("urn", 13.6, 12.8, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	_prop("plant", 4.4, 12.9, _circ(14))
	# Тилля-Кори: золочёная мечеть, ряд колонн, ворота на выход в северной стене
	for cx in [24.5, 28.0, 36.0, 39.5]:
		_prop("pillar", cx, 11.2, [[Vector2(0, -6), 18.0]], true)
	_prop("candle", 23.4, 7.4, [[Vector2(0, -4), 10.0]], false, "loot", {"label": "Золочёный подсвечник", "value": 44, "time": 0.9})
	_prop("chest", 40.3, 7.6, _circ(20), false, "chest", {"locked": true, "pins": 3, "value": 70, "label": "Сундук с пожертвованиями", "time": 0.0, "speed": 1.15})
	# галерея между Тилля-Кори и Шердором
	for cx in [51.5, 55.0, 58.5]:
		_prop("pillar", cx, 10.8, [[Vector2(0, -6), 18.0]], true)
	_prop("kumgan", 59.6, 8.3, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Медный кумган", "value": 22, "time": 0.7})
	_prop("sack", 59.6, 13.2, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	# медресе Шердор
	_prop("fountain", 55.0, 25.6, [[Vector2(0, -22), 66.0]])
	for tp in [Vector2(53.2, 19.8), Vector2(59.6, 19.8), Vector2(50.0, 30.9)]:
		_prop("plant", tp.x, tp.y, _circ(14))
	_prop("suzani", 51.4, 30.8, [[Vector2(0, -4), 14.0]], false, "loot", {"label": "Сюзане", "value": 32, "time": 1.0})
	_prop("chest", 59.4, 30.6, _circ(20), false, "chest", {"locked": true, "pins": 3, "value": 64, "label": "Сундук казначея", "time": 0.0, "speed": 1.15})


# Махалля на окраине: поле, тутовый сад, улица с арыком и калитками, дом сборщика податей, мечеть, гузар
func _props_mahalla() -> void:
	# хлопковое поле: здесь вор входит, рядом люк в кяриз
	_prop("hatch", 4.6, 40.2, [], false, "hatch", {"time": 0.0, "label": "Люк в кяриз"})
	_prop("sack", 8.5, 32.6, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	_prop("sack", 25.0, 33.5, _circ(14), false, "loot", {"label": "Мешок хлопка", "value": 12, "time": 1.0})
	_prop("sack", 15.5, 40.2, _circ(14), false, "loot", {"label": "Мешок хлопка", "value": 12, "time": 1.0})
	_prop("urn", 28.4, 40.6, _circ(12), false, "deco")
	# тутовый сад
	for tp in [Vector2(38.0, 34.6), Vector2(45.0, 33.8), Vector2(52.0, 35.2), Vector2(37.6, 41.4), Vector2(47.0, 41.4), Vector2(55.0, 41.4)]:
		_prop("tut", tp.x, tp.y, [[Vector2(0, -8), 16.0]], true)
	_prop("urn", 35.0, 32.4, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	_prop("grapes_plate", 50.0, 39.8, [], false, "snack", {"label": "Блюдо тутовника", "food": "Тутовник", "fill": 10, "time": 0.6})
	_prop("barrel", 59.0, 32.4, _circ(16))
	_prop("chest", 59.4, 40.8, _circ(20), false, "chest", {"locked": true, "pins": 2, "value": 30, "label": "Сундук садовника", "time": 0.0, "speed": 1.0})
	# улица махалли: калитки домов в северной стене, тутовники, арык вдоль южной стены
	for dx in [7.0, 19.0, 26.0, 38.0, 44.5, 57.0]:
		var gate_ex := {}
		match dx:
			19.0:
				gate_ex = {"locked": true, "pins": 2, "value": 34, "label": "Калитка дома гончара", "time": 0.0, "speed": 1.0}
			38.0:
				gate_ex = {"locked": true, "pins": 2, "value": 30, "label": "Калитка дома ткача", "time": 0.0, "speed": 1.0}
			57.0:
				gate_ex = {"locked": true, "pins": 3, "value": 40, "label": "Калитка дома кузнеца", "time": 0.0, "speed": 1.1}
		if gate_ex.is_empty():
			_prop("darvoza", dx, 21.3, [], false, "deco")
		else:
			_prop("darvoza", dx, 21.3, [], false, "chest", gate_ex)
	_prop("tut", 23.0, 25.2, [[Vector2(0, -8), 16.0]], true)
	_prop("tut", 55.0, 25.2, [[Vector2(0, -8), 16.0]], true)
	_prop("barrel", 29.5, 22.3, _circ(16))
	_prop("barrel", 46.3, 22.4, _circ(16))
	_prop("crate", 4.6, 22.6, _circ(20))
	# дом сборщика податей: айван с виноградом, тахта, сундук с податями
	_prop("aivan", 12.5, 8.8, [[Vector2(-58, -12), 16.0], [Vector2(0, -12), 30.0], [Vector2(58, -12), 16.0]])
	_prop("grapes_plate", 9.6, 9.8, [], false, "snack", {"label": "Виноград с айвана", "food": "Виноград", "fill": 15, "time": 0.6})
	_prop("chest", 19.6, 7.2, _circ(22), false, "keychest", {"locked": true, "pins": 4, "label": "Сундук сборщика податей", "time": 0.0, "speed": 1.25})
	_prop("suzani", 5.0, 13.8, [[Vector2(0, -4), 14.0]], false, "loot", {"label": "Сюзане", "value": 32, "time": 1.0})
	_prop("kumgan", 20.2, 13.4, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Медный кумган", "value": 22, "time": 0.7})
	_prop("barrel", 4.5, 7.0, _circ(16))
	_prop("tut", 17.0, 14.8, [[Vector2(0, -8), 16.0]], true)
	# двор мечети Ходжа Ахрор Вали: хауз и деревья; здесь не воруют, но стража стоит
	_prop("fountain", 32.5, 11.0, [[Vector2(0, -22), 66.0]], false, "deco")
	_prop("plant", 26.4, 14.8, _circ(14))
	_prop("plant", 38.6, 14.8, _circ(14))
	_prop("plant", 26.4, 6.6, _circ(14))
	_prop("plant", 38.6, 6.6, _circ(14))
	# гузар: чайхана на ковре, тандыр, касса, фонари у ворот
	_prop("table", 46.0, 9.2, [[Vector2(0, -8), 30.0]])
	_prop("cushion", 49.6, 9.6, [], false, "deco")
	_prop("tandir", 58.4, 8.4, _circ(20))
	_prop("chest", 59.4, 14.2, _circ(20), false, "chest", {"locked": true, "pins": 2, "value": 40, "label": "Касса чайханщика", "time": 0.0, "speed": 1.0})
	_prop("lampstand", 47.0, 13.0, [[Vector2(0, -4), 10.0]], true)
	_prop("lampstand", 56.0, 13.0, [[Vector2(0, -4), 10.0]], true)
	_prop("sack", 44.4, 14.6, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})


func _enemies_mahalla() -> void:
	# мираб с фонарём обходит поле и арыки
	_enemy("watch", 10.0, 36.0, [Vector2(10.0, 36.0), Vector2(27.0, 36.0), Vector2(27.0, 33.0), Vector2(10.0, 33.0)])
	# сад и пёс садовника
	_enemy("guard", 36.0, 36.6, [Vector2(36.0, 36.6), Vector2(59.0, 36.6)])
	_enemy("hound", 40.0, 37.6, [Vector2(40.0, 37.6), Vector2(57.0, 37.6)])
	_prop("non", 9.4, 37.4, [], false, "treat", {"label": "Лепёшка (для пса)", "time": 0.0})
	# улица
	_enemy("guard", 5.0, 23.6, [Vector2(5.0, 23.6), Vector2(59.0, 23.6)])
	_enemy("guard", 32.5, 20.0, [Vector2(32.5, 20.0)], PI / 2.0)
	# дом сборщика податей
	_enemy("guard", 5.0, 11.6, [Vector2(5.0, 11.6), Vector2(20.0, 11.6), Vector2(20.0, 14.6), Vector2(5.0, 14.6)])
	# гузар и ворота
	_enemy("archer", 52.0, 7.6, [Vector2(52.0, 7.6)], PI / 2.0)
	_enemy("guard", 45.0, 12.0, [Vector2(45.0, 12.0), Vector2(59.0, 12.0)])


# ---------- Шахи-Зинда: улица мавзолеев ----------
# Днём паломники и смотрители, ночью двое торговцев у ворот и редкие паломники.
# В пустых склепах прячут серебро люди Зулмат-бека и контрабандисты; гробницы вор не трогает.
# Плиты-ловушки в усыпальницах: наступил не крадучись — дротик из стены (1 сердце) и шум.
# Крадучись вор замечает плиту за полтора шага и обходит её.
const SHZ_TRADERS := [
	{"name": "Свечник Ориф", "style": "elder", "goods": ["non", "grapes", "samsa"]},
	{"name": "Водонос Хуршида", "style": "trader_w", "goods": ["melon", "non", "grapes"]},
]
const TRAP_SEE := 1.5


func _props_shahizinda() -> void:
	# площадь у ворот: люк в кяриз, ножи, фонари
	_prop("hatch", 25.4, 41.4, [], false, "hatch", {"time": 0.0, "label": "Люк в кяриз"})
	_prop("sack", 37.0, 37.4, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	_prop("lampstand", 29.0, 37.0, [[Vector2(0, -4), 10.0]], true)
	_prop("lampstand", 35.0, 37.0, [[Vector2(0, -4), 10.0]], true)
	_prop("barrel", 38.6, 41.2, _circ(16))
	if not _is_day():
		# ночью у ворот торгуют двое: свечи, лепёшки, вода для паломников
		_trade_stall(27.4, 39.8, SHZ_TRADERS[0])
		_trade_stall(36.6, 39.8, SHZ_TRADERS[1])
	# улица мавзолеев: светильники вдоль стен
	for y in [10.0, 18.0, 26.0]:
		_prop("lampstand", 28.6, y, [[Vector2(0, -4), 10.0]], true)
		_prop("lampstand", 35.4, y, [[Vector2(0, -4), 10.0]], true)
	_prop("urn", 34.8, 22.0, [], false, "heart", {"label": "Кувшин с водой", "time": 0.0})
	# усыпальницы запада: в первой свёртки контрабандистов, во второй сундук, в третьей могила матери
	_prop("sagana", 21.0, 24.8, _circ(16), false, "deco")
	_prop("sack", 19.4, 26.6, _circ(12), false, "loot", {"label": "Свёрток контрабандистов", "value": 22, "time": 1.0})
	_prop("sack", 23.6, 23.0, _circ(12), false, "loot", {"label": "Свёрток контрабандистов", "value": 18, "time": 1.0})
	_prop("sagana", 22.0, 15.4, _circ(16), false, "deco")
	_prop("chest", 19.2, 17.4, _circ(18), false, "chest", {"locked": true, "pins": 2, "value": 36, "label": "Сундук контрабандистов", "time": 0.0, "speed": 1.0})
	_prop("sagana", 21.6, 7.0, _circ(16), false, "deco")
	_prop("candle", 23.0, 7.4, [], false, "deco")
	# усыпальницы востока: серебро на подкуп, сундук, в дальней — тайник Зулмат-бека
	_prop("sagana", 42.0, 24.8, _circ(16), false, "deco")
	_prop("coin", 44.4, 26.4, [], false, "loot", {"label": "Серебро на подкуп", "value": 26, "time": 0.6})
	_prop("sagana", 43.6, 14.6, _circ(16), false, "deco")
	_prop("chest", 44.4, 17.2, _circ(18), false, "chest", {"locked": true, "pins": 3, "value": 44, "label": "Сундук мытаря", "time": 0.0, "speed": 1.1})
	_prop("chest", 44.0, 6.8, _circ(22), false, "keychest", {"locked": true, "pins": 4, "label": "Тайник Зулмат-бека", "time": 0.0, "speed": 1.25})
	_prop("kumgan", 39.4, 8.6, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Медный кумган", "value": 22, "time": 0.7})
	# старые кладбища: камни, тутовники, лепёшка паломника
	for gp in [Vector2(6.0, 13.0), Vector2(10.0, 14.0), Vector2(7.0, 19.0), Vector2(12.0, 21.0), Vector2(6.0, 26.0), Vector2(11.0, 28.0), Vector2(8.0, 33.0),
			Vector2(52.0, 13.0), Vector2(57.0, 15.0), Vector2(51.0, 20.0), Vector2(56.0, 23.0), Vector2(52.0, 29.0), Vector2(57.0, 31.0), Vector2(53.0, 35.0)]:
		_prop("sagana", gp.x, gp.y, _circ(14), false, "deco")
	_prop("tut", 13.6, 31.6, [[Vector2(0, -8), 16.0]], true)
	_prop("tut", 50.4, 25.4, [[Vector2(0, -8), 16.0]], true)
	_prop("barrel", 14.6, 11.0, _circ(16))
	_prop("barrel", 49.4, 36.6, _circ(16))
	_prop("grapes_plate", 9.0, 36.4, [], false, "snack", {"label": "Лепёшка паломника", "food": "Лепёшка", "fill": 12, "time": 0.6})
	_prop("sack", 57.6, 11.0, [], false, "knives", {"time": 0.0, "amount": 2, "label": "Метательные ножи"})
	for tr in Lvl.DISTRICTS["shahizinda"].get("traps", []):
		traps.append({"t": Vector2i(tr[0], tr[1]), "seen": false, "sprung": false})


func _enemies_shahizinda() -> void:
	# смотритель с фонарём ходит вверх-вниз по улице
	_enemy("watch", 31.0, 28.0, [Vector2(31.0, 28.0), Vector2(31.0, 9.0)])
	# у ворот и на лестнице
	_enemy("guard", 32.0, 33.0, [Vector2(32.0, 33.0), Vector2(32.0, 30.6)], PI / 2.0)
	# лучник под аркой
	_enemy("archer", 33.0, 7.4, [Vector2(33.0, 7.4)], PI / 2.0)
	# сторож тайника
	_enemy("shield", 40.0, 7.0, [Vector2(40.0, 7.0), Vector2(40.0, 8.6)], PI)
	_enemy("hound", 10.0, 16.0, [Vector2(10.0, 16.0), Vector2(10.0, 35.0)])
	_prop("non", 30.4, 41.2, [], false, "treat", {"label": "Лепёшка (для пса)", "time": 0.0})
	# кладбища
	_enemy("guard", 9.0, 12.0, [Vector2(9.0, 12.0), Vector2(9.0, 36.0)])
	_enemy("guard", 54.5, 36.0, [Vector2(54.5, 36.0), Vector2(54.5, 12.0)])
	if not _is_day():
		_enemy("guard", 40.0, 16.0, [Vector2(40.0, 16.0), Vector2(45.0, 16.0)])


func _civs_shahizinda() -> void:
	# торговцы встают у прилавков (ночью они не спят: паломники идут и ночью)
	for p in props:
		if p["kind"] != "trade":
			continue
		var d: Dictionary = p["def"]
		var m := _civ("merchant", d["style"], p["pos"] + Vector2(60, 8))
		m.home = m.pos
		m.home_face = (p["pos"] + Vector2(0, 40) - m.pos).angle()
		m.face = m.home_face
		m.nm = d["name"]
		m.stall = p
		m.doze = false
		m.cyc = randf_range(1.0, 4.0)
		p["m"] = m
	var n := 0
	var want := 9 if _is_day() else 2
	var tries := 0
	while n < want and tries < 200:
		tries += 1
		var t := _civ_spot()
		if t.x < 0.0:
			continue
		var c := _civ("citizen", ["elder", "citizen_w", "citizen", "citizen2"][n % 4], t)
		c.cyc = randf_range(0.5, 3.0)
		c.face = randf() * TAU
		n += 1


func _trap_at(t: Vector2i) -> Dictionary:
	for tr in traps:
		if tr["t"] == t and not tr["sprung"]:
			return tr
	return {}


func _update_traps() -> void:
	var h := hero
	if traps.is_empty() or h.dead or h.hide != null:
		return
	var ht := lvl.tile_of(h.pos)
	for tr in traps:
		if tr["sprung"]:
			continue
		var tc := lvl.center_of(tr["t"])
		if h.sneaking and not tr["seen"] and tc.distance_to(h.pos) < TRAP_SEE * TS:
			tr["seen"] = true
			_float("Плита-ловушка!", tc + Vector2(-60, -60), Color("ffd08a"))
			_sfx("click", tc, -10.0, 0.2)
		if tr["t"] == ht and h.roll_t <= 0.0:
			if h.sneaking:
				continue
			tr["sprung"] = true
			tr["seen"] = true
			stat["traps"] = int(stat.get("traps", 0)) + 1
			_sfx("click", tc, -2.0)
			_sfx("whoosh", tc, -4.0, 0.1)
			var side := Vector2(-1, 0) if lvl.is_floor(ht.x - 3, ht.y) == false else Vector2(1, 0)
			_fx_burst(h.pos + Vector2(0, -50), 6, Color("c9b48a"), 160.0, 0.3)
			_float("Дротик!", h.pos + Vector2(-30, -100), Color("ff8a6a"))
			_hurt_hero(1, h.pos + side * 60.0)
			_noise(tc, 6.0, true)


func _draw_traps(c: CanvasItem) -> void:
	for tr in traps:
		if not tr["seen"]:
			continue
		var tc := lvl.center_of(tr["t"])
		if not _in_view(tc, 60.0):
			continue
		var a := 0.55 if tr["sprung"] else 0.9
		c.draw_rect(Rect2(tc - Vector2(20, 20), Vector2(40, 40)), Color(0.35, 0.3, 0.25, a))
		c.draw_rect(Rect2(tc - Vector2(20, 20), Vector2(40, 40)), Color(0.15, 0.1, 0.08, a), false, 3.0)
		for k in 4:
			var o := Vector2(-9 + (k % 2) * 18, -9 + (k / 2) * 18)
			c.draw_circle(tc + o, 3.5, Color(0.08, 0.05, 0.04, a))
		if not tr["sprung"]:
			var pulse := 0.25 + 0.2 * sin(time * 5.0)
			c.draw_rect(Rect2(tc - Vector2(22, 22), Vector2(44, 44)), Color(1, 0.55, 0.3, pulse), false, 2.0)


# ---------- дворец эмира: финал ----------
# Вход через калитку гарема (её открывает Нигора). Зулмат-бек ходит по тронному залу с двумя нукерами.
# Перстень: снять со спины (2,4 с) — концовка «обчистил и ушёл из города»;
# убить и поднять — концовка «взял трон». Скупщик (пощажён или нет) меняет слова в финале.
func _props_palace() -> void:
	# гарем: калитка (выход в логово), Нигора, ковры и тахта
	_prop("hatch", 5.2, 39.6, [], false, "hatch", {"time": 0.0, "label": "Калитка гарема"})
	_prop("rig:trader_w:down:idle", 9.6, 36.4, _circ(14), false, "npc", {"label": "Поговорить: Нигора", "time": 0.0,
		"say": "Нигора: «Зулмат-бек ходит по тронному залу. Нукеры смотрят в двери, а не на трон. В казне на востоке ещё и серебро.»"})
	_prop("suzani", 16.4, 31.6, [[Vector2(0, -4), 14.0]], false, "loot", {"label": "Шёлковое сюзане", "value": 40, "time": 1.0})
	_prop("kumgan", 5.4, 31.4, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Серебряный кумган", "value": 34, "time": 0.7})
	_prop("cushion", 12.0, 34.4, [], false, "deco")
	_prop("grapes_plate", 17.6, 38.4, [], false, "snack", {"label": "Блюдо с инжиром", "food": "Инжир", "fill": 15, "time": 0.6})
	# сад-чорбог: хауз, деревья, лампы
	_prop("fountain", 32.0, 35.0, [[Vector2(0, -22), 66.0]], false, "deco")
	for tp in [Vector2(24.6, 30.4), Vector2(39.4, 30.4), Vector2(24.6, 39.4), Vector2(39.4, 39.4)]:
		_prop("tut", tp.x, tp.y, [[Vector2(0, -8), 16.0]], true)
	_prop("lampstand", 27.0, 29.0, [[Vector2(0, -4), 10.0]], true)
	_prop("lampstand", 37.0, 29.0, [[Vector2(0, -4), 10.0]], true)
	_prop("urn", 23.0, 35.0, [], false, "heart", {"label": "Целебный кувшин", "time": 0.0})
	_prop("sack", 41.0, 39.6, [], false, "knives", {"time": 0.0, "amount": 3, "label": "Метательные ножи"})
	_prop("barrel", 22.8, 40.2, _circ(16))
	# казна: сундуки и груды монет
	_prop("chest", 58.4, 31.4, _circ(20), false, "chest", {"locked": true, "pins": 4, "value": 120, "label": "Казна эмира", "time": 0.0, "speed": 1.3})
	_prop("chest", 48.0, 31.4, _circ(20), false, "chest", {"locked": true, "pins": 3, "value": 60, "label": "Сундук казначея дворца", "time": 0.0, "speed": 1.1})
	_prop("coinpile", 51.6, 38.4, [], false, "loot", {"label": "Груда серебра", "value": 30, "time": 1.0})
	_prop("coinpile", 56.4, 38.4, [], false, "loot", {"label": "Груда золота", "value": 45, "time": 1.2})
	_prop("crate", 47.0, 38.6, _circ(20))
	_prop("lampstand", 53.0, 31.0, [[Vector2(0, -4), 10.0]], true)
	# подземелье: решётки, сундук тюремщика, бочки
	_prop("chest", 5.6, 9.6, _circ(18), false, "chest", {"locked": true, "pins": 2, "value": 30, "label": "Сундук тюремщика", "time": 0.0, "speed": 1.0})
	_prop("barrel", 14.4, 9.4, _circ(16))
	_prop("barrel", 5.2, 22.6, _circ(16))
	_prop("crate", 14.0, 22.4, _circ(20))
	_prop("scrolls", 10.0, 9.4, _circ(14), false, "loot", {"label": "Списки узников", "value": 14, "time": 1.0})
	# внутренний двор
	_prop("plant", 27.0, 19.0, _circ(14))
	_prop("plant", 37.0, 19.0, _circ(14))
	_prop("plant", 27.0, 26.6, _circ(14))
	_prop("plant", 37.0, 26.6, _circ(14))
	# тронный зал: трон, колонны, лампы
	_prop("throne", 32.0, 6.4, [[Vector2(0, -14), 34.0]], true, "deco")
	for px in [21.5, 26.5, 37.5, 42.5]:
		_prop("pillar", px, 8.0, _circ(18), true)
		_prop("pillar", px, 12.6, _circ(18), true)
	_prop("lampstand", 29.0, 5.4, [[Vector2(0, -4), 10.0]], true)
	_prop("lampstand", 35.0, 5.4, [[Vector2(0, -4), 10.0]], true)
	_prop("kumgan", 19.0, 5.2, [[Vector2(0, -4), 12.0]], false, "loot", {"label": "Золотой кумган", "value": 40, "time": 0.7})
	# зал стражи
	_prop("table", 55.0, 7.0, [[Vector2(0, -8), 30.0]])
	_prop("sack", 58.6, 11.4, [], false, "knives", {"time": 0.0, "amount": 2, "label": "Метательные ножи"})


func _enemies_palace() -> void:
	if story.get("ending", "") == "":
		var z := _enemy("guard", 26.0, 10.2, [Vector2(26.0, 10.2), Vector2(38.0, 10.2)])
		z.boss = "zulmat"
		z.style = "emir"
		z.nm = "Зулмат-бек"
		z.hp = 10
		z.wid = "sabre"
		_enemy("shield", 30.0, 13.6, [Vector2(30.0, 13.6)], PI / 2.0)
		_enemy("shield", 34.0, 13.6, [Vector2(34.0, 13.6)], PI / 2.0)
	# псы дворца: в саду и у казны; Нигора оставила лепёшки
	_enemy("hound", 28.0, 31.0, [Vector2(28.0, 31.0), Vector2(36.0, 31.0)])
	_enemy("hound", 50.0, 33.0, [Vector2(50.0, 33.0), Vector2(57.0, 33.0)])
	_prop("non", 11.4, 38.6, [], false, "treat", {"label": "Лепёшка (для пса)", "time": 0.0})
	_prop("non", 13.0, 38.6, [], false, "treat", {"label": "Лепёшка (для пса)", "time": 0.0})
	# сад и гарем
	_enemy("watch", 26.0, 33.0, [Vector2(26.0, 33.0), Vector2(38.0, 33.0), Vector2(38.0, 37.6), Vector2(26.0, 37.6)])
	# казна
	_enemy("guard", 49.0, 35.0, [Vector2(49.0, 35.0), Vector2(58.0, 35.0)])
	_enemy("archer", 53.6, 26.0, [Vector2(53.6, 26.0)], PI / 2.0)
	# подземелье: тюремщик
	_enemy("guard", 10.0, 12.0, [Vector2(10.0, 12.0), Vector2(10.0, 21.0)])
	# двор и зал стражи
	_enemy("guard", 31.8, 22.4, [Vector2(31.8, 22.4)], PI / 2.0)
	_enemy("archer", 56.0, 9.0, [Vector2(56.0, 9.0)], PI)
	_enemy("guard", 51.0, 6.0, [Vector2(51.0, 6.0), Vector2(51.0, 11.0)])


# перстень у вора: открыты ворота, выбрана концовка
func _ring_taken(how: String) -> void:
	var h := hero
	h.key = true
	if story.get("ending", "") == "":
		pending_ending = how
	_sfx("coin", null, -2.0)
	_fx_coins(h.pos)
	_float("Перстень Зулмат-бека!", h.pos + Vector2(-100, -100), Color("f4d03f"))
	if how == "rob":
		_say("Перстень снят с пальца Зулмат-бека, а он и не заметил. Уходи через ворота зала стражи.", 5.0)
	else:
		_say("Перстень у тебя. Уходи через ворота зала стражи: дворец уже на ногах.", 5.0)


# ---------- новые стражники: пёс-ищейка, щитоносец; пинок ----------
# Пёс ходит с дозором и чует вора за два с половиной шага: в бочке, в толпе, в хлопке и в темноте.
# Учуял — лает, лай слышно далеко: стража идёт смотреть. Не чует только в воде (фонтан, арык)
# и на дереве. Лепёшка (E рядом) — пёс грызёт её полминуты и молчит. Убить можно, но визжит.
# Щитоносец спереди отбивает удары, ножи и камни; со спины или после пинка (V) щит опущен.
const HOUND_NOSE := 125.0
const KICK_RANGE := 78.0


func _hound_smells(e: Enemy) -> bool:
	var h := hero
	if h.dead or h.pos.distance_to(e.pos) > HOUND_NOSE:
		return false
	if h.hide != null and h.hide["kind"] in ["fountain", "tree"]:
		return false
	if lvl.in_arik(h.pos):
		return false
	return true


func _update_hound(e: Enemy, dt: float) -> void:
	e.bark_cd = maxf(0.0, e.bark_cd - dt)
	if e.fed_t > 0.0:
		e.fed_t -= dt
		if e.fed_t <= 0.0:
			e.state = "patrol"
		return
	var smell := _hound_smells(e)
	var see := _vision(e)
	if e.windup > 0.0:
		e.windup -= dt
		if e.windup <= 0.0:
			_enemy_strike(e)
		return
	if e.swing > 0.0:
		e.swing -= dt
		return
	if smell or see > 0.0:
		e.state = "chase"
		e.alert = 1.0
		e.unseen = 0.0
		e.last_seen = hero.pos
		if e.bark_cd <= 0.0:
			e.bark_cd = 1.3
			e.jump = 0.3
			_sfx("shout", e.pos, -2.0, 0.3)
			_float("Гав! Гав!", e.pos + Vector2(-34, -70), Color("ffd08a"))
			_noise(hero.pos, 7.0)
		var d := e.pos.distance_to(hero.pos)
		if d < 58.0 and e.cd <= 0.0 and not _in_cover():
			e.windup = 0.25
			e.atk_dir = (hero.pos - e.pos).normalized()
			e.cd = 1.1
			return
		if d > 40.0:
			_follow(e, hero.pos, 175.0, dt)
		else:
			e.face = (hero.pos - e.pos).angle()
		return
	if e.state == "chase":
		e.unseen += dt
		_follow(e, e.last_seen, 150.0, dt)
		if e.unseen > 3.0:
			e.state = "patrol"
			e.alert = 0.0
		return
	match e.state:
		"look":
			e.wait -= dt
			if e.wait <= 0.0:
				e.state = "patrol"
		_:
			e.state = "patrol"
			_patrol(e, dt)


func _shield_blocks(e: Enemy, dir: Vector2) -> bool:
	if e.type != "shield" or e.dead or e.stun > 0.0 or e.brk_t > 0.0 or e.swing > 0.0:
		return false
	# удар летит навстречу лицу щитоносца: dir от вора к нему
	return _angle_diff(e.face, (-dir).angle()) < 1.25


func _kick(aim: Vector2) -> void:
	var h := hero
	h.face = (aim - h.pos).angle()
	h.kick_t = 0.36
	h.kick_cd = 2.2
	h.atk_t = 0.25
	h.atk_dur = 0.25
	h.atk_hit = true
	_sfx("whoosh", null, -6.0, 0.2)
	_noise(h.pos, 3.0 * _quiet_k(), true)
	var best: Enemy = null
	var bd := KICK_RANGE
	for e: Enemy in enemies:
		if e.dead or _is_civ(e):
			continue
		var to := e.pos - h.pos
		if to.length() < bd and _angle_diff(h.face, to.angle()) < 1.1:
			bd = to.length()
			best = e
	if best == null:
		return
	var kd := (best.pos - h.pos).normalized()
	best.kb = kd * 420.0
	best.windup = 0.0
	best.stun = 2.0 if best.type == "hound" else 1.3
	best.flash = 0.12
	_sfx("thud", best.pos, -3.0)
	_fx_burst(best.pos + Vector2(0, -30), 6, Color(0.7, 0.6, 0.45, 0.7), 120.0, 0.3)
	if best.type == "shield":
		best.brk_t = 2.4
		_float("Щит выбит!", best.pos + Vector2(-50, -100), Color("ffe08a"))
	elif best.type == "hound":
		_float("Скулит!", best.pos + Vector2(-30, -70), Color("ffd08a"))
	else:
		_float("Пинок!", best.pos + Vector2(-30, -100), Color("ffe08a"))
	if best.state != "chase":
		best.alert = 1.0
		best.last_seen = h.pos
	stat["kicks"] = int(stat.get("kicks", 0)) + 1


func _draw_hound(e: Enemy) -> void:
	var c := world
	var fr := int(e.t * 10.0) % 2 if e.moving else 0
	var flip := cos(e.face) < 0.0
	var mod := Color(0.55, 0.45, 0.42)
	if e.flash > 0.0:
		mod = Color(1.6, 1.6, 1.6)
	var by := 0.0
	if e.dead:
		mod = Color(0.4, 0.35, 0.33)
	elif e.jump > 0.0:
		by = -6.0
	if not e.dead:
		Pix.shadow(c, e.pos + Vector2(0, -3), 20.0, 0.45)
	Pix.spr(c, "a_dog", e.pos + Vector2(0, by), 4, fr, flip, mod)
	# ошейник стражи
	if not e.dead:
		c.draw_rect(Rect2(e.pos + Vector2(14 if not flip else -22, -34 + by), Vector2(8, 4)), Color("c0392b"))
	# лай: облачко над мордой, пока пёс чует вора
	if not e.dead and e.state == "chase" and e.fed_t <= 0.0 and e.stun <= 0.0:
		var f := ThemeDB.fallback_font
		var bp := e.pos + Vector2(10 if not flip else -70, -62)
		c.draw_rect(Rect2(bp, Vector2(60, 24)), Color(1, 1, 1, 0.85))
		c.draw_string(f, bp + Vector2(6, 18), "Гав!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("2a1a12"))
	if e.fed_t > 0.0 and not e.dead:
		var hb := 0.5 + 0.5 * sin(time * 4.0)
		c.draw_circle(e.pos + Vector2(0, -58 - hb * 6.0), 5.0, Color(1, 0.4, 0.5, 0.8))
	elif e.stun > 0.0 and not e.dead:
		for k in 3:
			var sa := time * 5.0 + float(k) * TAU / 3.0
			c.draw_rect(Rect2(e.pos.x + cos(sa) * 14.0 - 2.0, e.pos.y - 50.0 + sin(sa) * 4.0, 4, 4), Color("ffe08a"))


# ---------- кооп: второй вор Карим ----------
# Второй игрок крадётся, крадёт со спины, берёт добычу в общий мешок, бьёт и свистит, отвлекая стражу.
# Сундуков не вскрывает и из района не уводит: уходит тот, у кого ключ, — первый вор.
# Схватили — Карим оглушён 8 секунд, потом догоняет первого. Отходить дальше экрана от первого нельзя.
const P2_SPEED := 205.0
const P2_LEASH := Vector2(560, 300)
const P2_AFK := 6.0   # столько секунд без нажатий — и Карим сам идёт следом, камера только на первом


func _p2_afk() -> bool:
	return p2 != null and float(p2["idle"]) > P2_AFK


# вторым вором никто не управляет: идёт за первым и не мешает
func _p2_follow(dt: float) -> void:
	p2["sneak"] = hero.sneaking
	p2["moving"] = false
	var pp: Vector2 = p2["pos"]
	var d := pp.distance_to(hero.pos)
	if d > 420.0:
		p2["pos"] = hero.pos
		return
	if d <= 60.0:
		return
	var aim := hero.pos
	if not lvl.los(pp, hero.pos):
		var way := lvl.path(pp, hero.pos)
		if way.size() > 1:
			aim = lvl.center_of(way[1])
	var dir := (aim - pp).normalized()
	var np: Vector2 = _slide(pp, dir * P2_SPEED * dt, 13.0)
	p2["moving"] = np.distance_to(pp) > 0.05
	p2["pos"] = np
	p2["face"] = dir.angle()


func _spawn_p2() -> void:
	if not coop:
		p2 = null
		return
	p2 = {"pos": hero.pos + Vector2(50, 10), "face": 0.0, "hp": 3, "down": 0.0, "cd": 0.0, "steal": null, "whistle": 0.0, "t": 0.0, "moving": false, "sneak": false, "strike_t": 0.0, "idle": 99.0}


func _vision_p2(e: Enemy) -> float:
	if p2 == null or _p2_afk() or float(p2["down"]) > 0.0 or e.type in ["merchant", "citizen"]:
		return 0.0
	var pp: Vector2 = p2["pos"]
	var to := pp - e.pos
	var d := to.length()
	var vis := lerpf(0.32, 1.0, clampf(_light_at(pp) * 1.5, 0.0, 1.0))
	if p2["sneak"]:
		vis *= 0.7
	var rng := _sight(e) * vis
	var near := d < 80.0
	var ang := _angle_diff(e.face, to.angle())
	if near and ang > 2.5 and p2["sneak"]:
		return 0.0
	if d > rng and not near:
		return 0.0
	if not near and ang > _fov_half(e):
		return 0.0
	if not _los(e.pos, pp):
		return 0.0
	return clampf((1.0 - d / maxf(rng, 1.0) * 0.6) * (0.5 + vis * 0.5), 0.15, 1.0)


func _update_p2(dt: float) -> void:
	if p2 == null:
		return
	p2["t"] = float(p2["t"]) + dt
	p2["cd"] = maxf(0.0, float(p2["cd"]) - dt)
	p2["whistle"] = maxf(0.0, float(p2["whistle"]) - dt)
	p2["strike_t"] = maxf(0.0, float(p2["strike_t"]) - dt)
	if float(p2["down"]) > 0.0:
		p2["down"] = float(p2["down"]) - dt
		if float(p2["down"]) <= 0.0:
			p2["hp"] = 3
			p2["pos"] = hero.pos + Vector2(40, 10)
			_float("Карим снова в деле", hero.pos + Vector2(-70, -110), Color("7ee0a0"))
		return
	# кража со спины или добыча: стоять рядом, пока не дотикает
	if p2["steal"] != null:
		var st: Dictionary = p2["steal"]
		st["t"] = float(st["t"]) - dt
		var ok := true
		if st["kind"] == "enemy":
			var se: Enemy = st["obj"]
			ok = not se.dead and se.state != "chase" and se.alert < 0.85 and se.pos.distance_to(p2["pos"]) < 105.0
		if not ok:
			p2["steal"] = null
			_float("Заметил!", p2["pos"] + Vector2(-30, -100), Color("ff6a5a"))
		elif float(st["t"]) <= 0.0:
			p2["steal"] = null
			_p2_finish(st)
		return
	var mv: Vector2 = inp2["move"]
	if mv.length() > 0.1 or inp2["sneak"] or inp2["strike"] or inp2["use"] or inp2["whistle"]:
		p2["idle"] = 0.0
	else:
		p2["idle"] = float(p2["idle"]) + dt
	if _p2_afk():
		_p2_follow(dt)
		return
	p2["sneak"] = inp2["sneak"]
	var spd := P2_SPEED * (0.5 if p2["sneak"] else 1.0) * (0.6 if _starving() else 1.0)
	var np: Vector2 = _slide(p2["pos"], mv * spd * dt, 13.0)
	# не уходить за край экрана от первого вора
	var off := np - hero.pos
	np = hero.pos + Vector2(clampf(off.x, -P2_LEASH.x, P2_LEASH.x), clampf(off.y, -P2_LEASH.y, P2_LEASH.y))
	if lvl.is_floor(lvl.tile_of(np).x, lvl.tile_of(np).y):
		p2["moving"] = np.distance_to(p2["pos"]) > 0.05
		p2["pos"] = np
	else:
		p2["moving"] = false
	# застрял за стеной и отстал — догоняет сразу, чтобы не держать камеру
	var gap: Vector2 = p2["pos"] - hero.pos
	if absf(gap.x) > P2_LEASH.x * 1.3 or absf(gap.y) > P2_LEASH.y * 1.3:
		p2["pos"] = hero.pos
	if mv.length() > 0.1:
		p2["face"] = mv.angle()
		if not p2["sneak"] and int(float(p2["t"]) * 3.0) != int((float(p2["t"]) - dt) * 3.0):
			_noise(p2["pos"], 2.2*air.steps(self,p2["pos"]))
	if inp2["whistle"] and float(p2["whistle"]) <= 0.0:
		p2["whistle"] = 6.0
		_noise(p2["pos"], 6.0)
		_sfx("shout", p2["pos"], -8.0, 0.4)
		_float("Фьюить!", p2["pos"] + Vector2(-30, -100), Color("cfe8ff"))
	if inp2["strike"] and float(p2["cd"]) <= 0.0:
		_p2_strike()
	if inp2["use"]:
		_p2_use()


func _p2_strike() -> void:
	p2["cd"] = 0.45
	p2["strike_t"] = 0.25
	_sfx("whoosh", p2["pos"], -6.0, 0.2)
	var pp: Vector2 = p2["pos"]
	for e: Enemy in enemies:
		if e.dead or _is_civ(e):
			continue
		var to := e.pos - pp
		if to.length() > 80.0 or _angle_diff(float(p2["face"]), to.angle()) > 1.2:
			continue
		var unaware: bool = e.state != "chase" and e.alert < 0.95
		if unaware and _angle_diff(e.face, to.angle()) < 1.5:
			_float("Тихо!", e.pos + Vector2(0, -90), Color("7ee0ff"))
			_kill_enemy(e, true)
			stat["backstab"] += 1
		else:
			_hurt_enemy(e, 1, to.normalized(), 0.0)
			if not e.dead:
				e.chase_p2 = true
		return


func _p2_use() -> void:
	var pp: Vector2 = p2["pos"]
	# со спины — кошелёк
	for e: Enemy in enemies:
		if e.dead or e.robbed or e.state == "chase" or e.alert > 0.8 or _is_civ(e) or e.type == "hound":
			continue
		var to := pp - e.pos
		if to.length() < 78.0 and _angle_diff(e.face, to.angle()) > 1.9:
			p2["steal"] = {"kind": "enemy", "obj": e, "t": 0.9}
			return
	var best = null
	var bd := 80.0
	for p in props:
		if p["taken"] or not (p["kind"] in ["loot", "knives", "heart", "snack", "treat"]):
			continue
		var d: float = pp.distance_to(p["pos"])
		if d < bd:
			bd = d
			best = p
	if best != null:
		p2["steal"] = {"kind": "prop", "obj": best, "t": maxf(0.2, float(best.get("time", 0.3)))}


func _p2_finish(st: Dictionary) -> void:
	if st["kind"] == "enemy":
		var e: Enemy = st["obj"]
		e.robbed = true
		var gain := 8 + randi() % 12
		hero.coins += gain
		stat["pickpocket"] += 1
		_sfx("coin", p2["pos"], -8.0)
		_float("Карим: +%d" % gain, p2["pos"] + Vector2(-30, -90), Color("f4d03f"))
		return
	var p: Dictionary = st["obj"]
	if p["taken"]:
		return
	match p["kind"]:
		"heart":
			p["taken"] = true
			p2["hp"] = mini(3, int(p2["hp"]) + 1)
			_float("Карим: +сердце", p2["pos"] + Vector2(-40, -90), Color("ff8a8a"))
		"knives":
			p["taken"] = true
			hero.knives += int(p.get("amount", 2))
			_float("Ножи — первому", p2["pos"] + Vector2(-40, -90), Color("cfe8ff"))
		_:
			# добыча идёт в общий мешок (у первого вора)
			_take_prop(p)


func _update_chase_p2(e: Enemy, dt: float) -> void:
	if p2 == null or float(p2["down"]) > 0.0:
		e.chase_p2 = false
		e.state = "search"
		e.look_t = 0.0
		e.alert = 0.6
		return
	var pp: Vector2 = p2["pos"]
	var to := pp - e.pos
	var d := to.length()
	if _vision_p2(e) > 0.0 or d < 110.0:
		e.last_seen = pp
		e.unseen = 0.0
	else:
		e.unseen += dt
		if e.unseen > 4.0:
			e.state = "search"
			e.look_t = 0.0
			e.alert = 0.6
			e.chase_p2 = false
			return
	if e.windup > 0.0:
		e.windup -= dt
		e.face = lerp_angle(e.face, e.atk_dir.angle(), minf(1.0, dt * 4.0))
		if e.windup <= 0.0:
			e.swing = 0.3
			var reach := 130.0 if e.armed else 70.0
			if (p2["pos"] - e.pos).length() < reach:
				_p2_hurt(e.pos)
		return
	if e.swing > 0.0:
		e.swing -= dt
		return
	if d < (120.0 if e.armed else 62.0) and _los(e.pos, pp) and e.cd <= 0.0:
		e.windup = 0.5
		e.atk_dir = to.normalized()
		e.cd = 1.0
		return
	_follow(e, e.last_seen, 118.0 if e.type == "shield" else 148.0, dt)


func _p2_hurt(from: Vector2) -> void:
	p2["hp"] = int(p2["hp"]) - 1
	p2["steal"] = null
	_sfx("hurt", p2["pos"], -4.0)
	_fx_burst(p2["pos"] + Vector2(0, -50), 8, Color("ff6a5a"), 140.0, 0.35)
	p2["pos"] = _slide(p2["pos"], (p2["pos"] - from).normalized() * 40.0, 13.0)
	if int(p2["hp"]) <= 0:
		p2["down"] = 8.0
		_float("Карима оглушили!", p2["pos"] + Vector2(-60, -100), Color("ff6a5a"))
		for e: Enemy in enemies:
			if e.chase_p2:
				e.chase_p2 = false
				e.state = "search"
				e.look_t = 0.0
				e.alert = 0.6


func _draw_p2() -> void:
	var pp: Vector2 = p2["pos"]
	var down: bool = float(p2["down"]) > 0.0
	Pix.shadow(world, pp + Vector2(0, -3), 20.0, 0.45)
	var anim := "idle"
	var fr := int(float(p2["t"]) * 2.0) % 2
	if down:
		anim = "die"
		fr = 2
	elif float(p2["strike_t"]) > 0.0:
		anim = "stab"
		fr = clampi(int((1.0 - float(p2["strike_t"]) / 0.25) * 4.0), 0, 3)
	elif p2["steal"] != null:
		anim = "steal"
		fr = int(float(p2["t"]) * 5.0) % 4
	elif p2["moving"]:
		anim = "sneak" if p2["sneak"] else "run"
		fr = int(float(p2["t"]) * (8.0 if p2["sneak"] else 12.0)) % 4
	_spr_rig("citizen2", float(p2["face"]), anim, fr, pp)
	# метка игрока 2 и его сердца
	var f := ThemeDB.fallback_font
	world.draw_string(f, pp + Vector2(-8, -108), "2", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("7ee0ff"))
	for k in 3:
		world.draw_rect(Rect2(pp.x - 17 + k * 12, pp.y - 128, 9, 8), Color("e05050") if k < int(p2["hp"]) else Color(0.3, 0.2, 0.2, 0.6))
	if p2["steal"] != null:
		var st: Dictionary = p2["steal"]
		world.draw_rect(Rect2(pp.x - 30, pp.y - 96, 60, 6), Color(0, 0, 0, 0.6))
		world.draw_rect(Rect2(pp.x - 30, pp.y - 96, 60.0 * clampf(1.0 - float(st["t"]) / 1.0, 0.0, 1.0), 6), Color("f4d03f"))


# ---------- боссы: цели кражи ----------
# Меняла на Базаре: сидит в переулке над счётной доской, по бокам нукеры. Обокрасть со спины (2 с) —
# тяжёлый кошель 120; заметил — кричит нукерам. Убить — кошель рвётся, на земле только 50.
# Начальник ночной стражи в Регистане: обходит площадь с фонарём. Обокрасть со спины (1,6 с) —
# связка ключей: все замки Регистана открываются сразу. Убить — ключи падают рядом, но бьют в колокол.
const CHANGER_PURSE := 120
const CHANGER_SPILL := 50


func _boss_changer() -> void:
	var c := _enemy("guard", 34.5, 11.6, [Vector2(34.5, 11.6)], PI / 2.0)
	c.boss = "changer"
	c.style = "changer"
	c.nm = "Меняла Абдулла-бай"
	c.hp = 6
	c.armed = false
	_prop("table", 34.5, 13.0, [[Vector2(0, -8), 30.0]])
	_enemy("guard", 32.2, 12.4, [Vector2(32.2, 12.4)], PI)
	_enemy("guard", 36.8, 12.4, [Vector2(36.8, 12.4)], 0.0)


func _boss_captain() -> void:
	var c := _enemy("watch", 20.5, 22.0, [Vector2(20.5, 22.0), Vector2(43.5, 22.0), Vector2(43.5, 34.4), Vector2(20.5, 34.4)])
	c.boss = "captain"
	c.style = "captain"
	c.nm = "Начальник ночной стражи"
	c.hp = 6


func _boss_robbed(e: Enemy) -> void:
	var h := hero
	_sfx("coin", null, -2.0)
	_fx_coins(h.pos)
	match e.boss:
		"zulmat":
			_ring_taken("rob")
		"changer":
			h.coins += CHANGER_PURSE
			_float("Кошель менялы! +%d" % CHANGER_PURSE, h.pos + Vector2(-90, -100), Color("f4d03f"))
			_say("Тяжёлый кошель главного менялы у тебя, а он и не заметил.", 4.0)
		"captain":
			h.keyring = true
			story["keys"] = true
			h.coins += 30
			_float("Связка ключей!", h.pos + Vector2(-70, -100), Color("f4d03f"))
			_say("Связка ключей начальника стражи: все замки Регистана теперь открываются сразу.", 5.0)


func _boss_down(e: Enemy) -> void:
	match e.boss:
		"zulmat":
			if not e.robbed:
				var rp := _prop("ring", 0.0, 0.0, [], false, "ring", {"label": "Перстень Зулмат-бека", "time": 0.3})
				rp["pos"] = e.pos + Vector2(-24, 12)
			_float("Зулмат-бек пал!", e.pos + Vector2(-70, -120), Color("ff6a5a"))
			if not bell_done:
				_ring_bell()
		"changer":
			if not e.robbed:
				var p := _prop("coin", 0.0, 0.0, [], false, "loot", {"label": "Рассыпанное серебро", "value": CHANGER_SPILL, "time": 0.6})
				p["pos"] = e.pos + Vector2(-20, 10)
				_say("Кошель менялы порвался в драке: серебро раскатилось по мостовой.", 4.0)
		"captain":
			if not e.robbed:
				var k := _prop("keyring", 0.0, 0.0, [], false, "keyring", {"label": "Связка ключей", "time": 0.3})
				k["pos"] = e.pos + Vector2(-24, 12)
			if not bell_done:
				_say("Начальник стражи пал!", 3.0)
				_ring_bell()


func _draw_boss_tag(e: Enemy) -> void:
	var f := ThemeDB.fallback_font
	var txt := e.nm
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var at := e.pos + Vector2(-w / 2.0, -146)
	world.draw_rect(Rect2(at.x - 6, at.y - 14, w + 12, 20), Color(0, 0, 0, 0.55))
	world.draw_string(f, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f4d03f"))


func _enemies_registan() -> void:
	# площадь: начальник ночной стражи обходит её по кругу, дозорный с фонарём поперёк
	_boss_captain()
	_enemy("watch", 27.0, 27.0, [Vector2(27.0, 27.0), Vector2(37.0, 27.0)])
	# двор Улугбека и библиотека
	_enemy("guard", 6.0, 22.5, [Vector2(6.0, 22.5), Vector2(12.0, 22.5)])
	# пёс-ищейка у двора Улугбека и лепёшка у южного въезда
	_enemy("hound", 7.0, 22.0, [Vector2(7.0, 22.0), Vector2(12.6, 22.0)])
	_prop("non", 33.4, 41.0, [], false, "treat", {"label": "Лепёшка (для пса)", "time": 0.0})
	_enemy("watch", 5.0, 11.6, [Vector2(5.0, 11.6), Vector2(13.0, 11.6)])
	# Тилля-Кори
	_enemy("archer", 37.6, 8.2, [Vector2(37.6, 8.2)], PI / 2.0)
	_enemy("guard", 25.0, 12.8, [Vector2(25.0, 12.8), Vector2(39.0, 12.8)])
	# галерея
	_enemy("guard", 50.4, 8.8, [Vector2(50.4, 8.8), Vector2(58.8, 8.8)])
	# Шердор
	_enemy("watch", 51.0, 21.5, [Vector2(51.0, 21.5), Vector2(58.5, 21.5), Vector2(58.5, 29.0), Vector2(51.0, 29.0)])
	_enemy("archer", 60.0, 24.0, [Vector2(60.0, 24.0)], PI)


# укрытия, редкие клинки и свитки-ключи раскладываются поверх обычных предметов района
const HIDE_BARRELS := {
	"bazaar": [Vector2(5.5, 31.4), Vector2(23.4, 23.6), Vector2(46.6, 23.6), Vector2(23.5, 37.6), Vector2(46.5, 37.7), Vector2(30.0, 11.6), Vector2(44.5, 14.7), Vector2(53.5, 9.8)],
	"registan": [Vector2(36.4, 38.7), Vector2(19.0, 21.0), Vector2(44.9, 35.0)],
	"mahalla": [Vector2(29.5, 22.3), Vector2(4.5, 7.0), Vector2(59.0, 32.4)],
	"shahizinda": [Vector2(38.6, 41.2), Vector2(14.6, 11.0), Vector2(49.4, 36.6)],
}
const BLADE_CHESTS := {"Сундук с монетами": "blade_pchak", "Сундук казначея": "blade_sabre", "Сундук мударриса": "blade_star"}


func _place_hideouts(dk: String) -> void:
	for p in props:
		var pt: Vector2 = p["pos"] / TS
		if p["name"] == "barrel":
			for bp: Vector2 in HIDE_BARRELS.get(dk, []):
				if pt.distance_to(bp) < 0.05:
					p["name"] = "hbarrel"
					p["cols"] = _circ(22)
					p["kind"] = "hide"
					p["hide"] = "barrel"
					p["label"] = "Залезть в бочку"
		elif p["name"] == "tut":
			# на тутовник можно залезть: сверху видны маршруты стражи
			p["kind"] = "hide"
			p["hide"] = "tree"
			p["label"] = "Залезть на тутовник"
		elif p["name"] == "fountain" and dk != "mahalla":
			p["kind"] = "hide"
			p["hide"] = "fountain"
			p["label"] = "Нырнуть в фонтан"
		elif p["kind"] == "chest" and BLADE_CHESTS.has(p.get("label", "")):
			var bid: String = BLADE_CHESTS[p["label"]]
			if not blades_own.has(bid) and not (bid in hero.found):
				p["blade"] = bid
	# свитки-ключи к вязи лежат в медресе Регистана
	if dk == "registan":
		if not ("ar" in scripts):
			_prop("keyscroll", 6.9, 8.6, [], false, "keyscroll", {"script": "ar", "label": "Свиток-ключ к арабской вязи", "time": 0.8})
		if not ("fa" in scripts):
			_prop("keyscroll", 56.8, 31.2, [], false, "keyscroll", {"script": "fa", "label": "Свиток-ключ к персидской вязи", "time": 0.8})


# ---------- ввод ----------

# второй игрок: стрелки — идти, Ctrl — красться, Enter — удар, / — украсть или взять, . — свист.
# Клавиши по месту на клавиатуре, раскладка не важна. Геймпад тоже: стик, A — взять, X — удар, Y — свист, LB — красться.
func _poll_p2() -> void:
	var mv := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT):
		mv.x -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT):
		mv.x += 1.0
	if Input.is_physical_key_pressed(KEY_UP):
		mv.y -= 1.0
	if Input.is_physical_key_pressed(KEY_DOWN):
		mv.y += 1.0
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy.length() > 0.3:
		mv += joy
	inp2["move"] = mv.limit_length(1.0)
	inp2["sneak"] = Input.is_physical_key_pressed(KEY_CTRL) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER)
	inp2["strike"] = _jp2("strike", Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_KP_ENTER) or Input.is_joy_button_pressed(0, JOY_BUTTON_X))
	inp2["use"] = _jp2("use", Input.is_physical_key_pressed(KEY_SLASH) or Input.is_joy_button_pressed(0, JOY_BUTTON_A))
	inp2["whistle"] = _jp2("whistle", Input.is_physical_key_pressed(KEY_PERIOD) or Input.is_joy_button_pressed(0, JOY_BUTTON_Y))


func _jp2(nm: String, down: bool) -> bool:
	var was: bool = prev_keys.get("p2_" + nm, false)
	prev_keys["p2_" + nm] = down
	return down and not was


func _jp(code: int) -> bool:
	var down := Input.is_key_pressed(code)
	var was: bool = prev_keys.get(code, false)
	prev_keys[code] = down
	return down and not was


func _poll_input() -> void:
	if autotest:
		_bot_step()
		return
	var mv := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or (Input.is_key_pressed(KEY_LEFT) and not coop):
		mv.x -= 1.0
	if Input.is_key_pressed(KEY_D) or (Input.is_key_pressed(KEY_RIGHT) and not coop):
		mv.x += 1.0
	if Input.is_key_pressed(KEY_W) or (Input.is_key_pressed(KEY_UP) and not coop):
		mv.y -= 1.0
	if Input.is_key_pressed(KEY_S) or (Input.is_key_pressed(KEY_DOWN) and not coop):
		mv.y += 1.0
	inp["move"] = mv
	inp["sneak"] = Input.is_key_pressed(KEY_SHIFT) or demo_sneak
	inp["roll"] = _jp(KEY_SPACE)
	inp["interact"] = _jp(KEY_E)
	inp["switch"] = _jp(KEY_Q)
	inp["steal2"] = _jp(KEY_F)
	inp["haggle"] = _jp(KEY_T)
	inp["tab"] = _jp(KEY_TAB)
	inp["cover"] = _jp(KEY_C)
	inp["call"] = _jp(KEY_G)
	inp["kick"] = _jp(KEY_V)
	if coop:
		_poll_p2()
	inp["num"] = 0
	for nk in 5:
		if _jp(KEY_1 + nk):
			inp["num"] = nk + 1
	inp["attack"] = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	inp["throw"] = rmb and not prev_keys.get("rmb", false)
	prev_keys["rmb"] = rmb
	inp["aim"] = get_viewport().get_mouse_position() + cam


# ---------- главный цикл ----------

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	time += dt
	mode_t += dt
	_poll_input()
	var key_r := _jp(KEY_R)
	var key_enter := _jp(KEY_ENTER)
	if mode in ["lair", "play"] and scene == null and _jp(KEY_P):
		coop = not coop
		if mode == "play":
			_spawn_p2()
		_say("Второй игрок: Карим на стрелках (Ctrl, Enter, /, .). P — убрать" if coop else "Второй игрок ушёл", 4.0)
	if mode != "name" and _jp(KEY_M):
		music_on = not music_on
		_say("Музыка включена" if music_on else "Музыка выключена", 2.0)
		_save()
	if mode == "lair":
		_update_lair(dt, key_enter)
	elif mode == "play" and key_r and not autotest:
		_new_run()
	elif mode in ["dead", "win"] and not autotest and mode_t > 1.0 and (key_r or key_enter or inp["interact"]):
		_enter_lair()
	if mode == "lair":
		pass
	elif mode == "play":
		_update_play(dt)
	else:
		hero.t += dt
		if hero.dead:
			hero.dead_t += dt
		_update_fx(dt)
		if autotest:
			_finish_autotest()
	tutor.update(self, dt)
	_update_cam(dt)
	_update_lights()
	_update_amb()
	_update_music(dt)
	world.queue_redraw()
	if shotdir != "":
		_event_shots()
	if shot != "" and time > shot_wait:
		get_viewport().get_texture().get_image().save_png(shot)
		print("SHOT ", shot)
		get_tree().quit()


func _sfx_build() -> void:
	for n in Sfx.NAMES:
		Sfx.get_stream(n)
	set_deferred("sfx_ready", true)
	for n in Mus.NAMES:
		Mus.get_stream(n)
	set_deferred("mus_ready", true)


# ---------- музыка: дутар и дойра ----------
# логово — тихие переборы, день — дорийский лад с дойрой, ночь — медленный хиджаз,
# погоня — быстрое остинато. Погоня держится ещё 3 секунды после того, как все отстали.
const MUS_VOL := {"mus_lair": -14.0, "mus_day": -13.0, "mus_night": -15.0, "mus_chase": -11.0, "mus_shz": -14.0, "mus_palace": -12.0, "mus_end": -11.0}


func _music_want() -> String:
	if not music_on:
		return ""
	if scene != null and String(scene["id"]).begins_with("end_"):
		return "mus_end"
	if mode in ["lair", "name", "diff"]:
		return "mus_lair"
	var chasing := false
	for e: Enemy in enemies:
		if not e.dead and not _is_civ(e) and e.state == "chase":
			chasing = true
	if chasing:
		mus_calm = 0.0
		return "mus_chase"
	if mus_cur == "mus_chase" and mus_calm < 3.0:
		return "mus_chase"
	if _is_day():
		return "mus_day"
	if lvl != null and lvl.key == "shahizinda":
		return "mus_shz"
	if lvl != null and lvl.key == "palace":
		return "mus_palace"
	return "mus_night"


func _update_music(dt: float) -> void:
	mus_calm += dt
	var want := _music_want()
	if mus_player == null or not mus_ready:
		mus_cur = want
		return
	var fast: bool = want == "mus_chase" or mus_cur == "mus_chase"
	if want != mus_cur:
		mus_vol -= dt * (60.0 if fast else 25.0)
		if mus_vol <= -38.0 or not mus_player.playing:
			mus_cur = want
			mus_vol = -38.0
			if want == "":
				mus_player.stop()
			else:
				mus_player.stream = Mus.get_stream(want)
				mus_player.play()
	elif want != "":
		mus_vol = minf(float(MUS_VOL[want]), mus_vol + dt * (40.0 if fast else 12.0))
	mus_player.volume_db = mus_vol


# сыграть звук; pos — где он раздался (тише вдали от вора), vol — громкость в децибелах
func _sfx(name: String, pos = null, vol: float = 0.0, pv: float = 0.08) -> void:
	sfx_log[name] = int(sfx_log.get(name, 0)) + 1
	if sfx_players.is_empty() or not sfx_ready:
		return
	var v := vol
	if pos != null:
		var d: float = (pos as Vector2).distance_to(hero.pos)
		if d > 1500.0:
			return
		v -= d / 90.0
	var ap: AudioStreamPlayer = null
	for p: AudioStreamPlayer in sfx_players:
		if not p.playing:
			ap = p
			break
	if ap == null:
		sfx_rr = (sfx_rr + 1) % sfx_players.size()
		ap = sfx_players[sfx_rr]
	ap.stream = Sfx.get_stream(name)
	ap.volume_db = v
	ap.pitch_scale = 1.0 + randf_range(-pv, pv)
	ap.play()


# фон: в логове треск очага, днём гул базара, ночью ветер и сверчки
func _update_amb() -> void:
	var want := "amb_lair" if mode == "lair" else ("amb_day" if _is_day() else "amb_night")
	if want == amb_name or not sfx_ready:
		return
	amb_name = want
	if amb_player == null:
		return
	amb_player.stream = Sfx.get_stream(want)
	amb_player.volume_db = {"amb_lair": -10.0, "amb_day": -6.0, "amb_night": -8.0}[want]
	amb_player.play()


func _update_play(dt: float) -> void:
	hint_t -= dt
	title_t = maxf(0.0, title_t - dt)
	_tick_clock(dt)
	if _jp(KEY_F6) and not autotest:
		air.cycle(self)
	air.update(self,dt)
	_update_hunger(dt)
	if not autotest and streets.street(self,dt):
		_update_fx(dt)
		return
	_update_hero(dt)
	for e: Enemy in enemies:
		_update_enemy(e, dt)
	_update_projs(dt)
	_update_fx(dt)
	# колокол: если долго гоняют, приходит подкрепление
	var chasing := false
	for e: Enemy in enemies:
		if not e.dead and e.state == "chase":
			chasing = true
	if chasing:
		chase_time += dt
	elif chase_time > 0.0:
		chase_time = maxf(0.0, chase_time - dt * 0.5)
	if chase_time > 9.0 and not bell_done:
		_ring_bell()
	# днём: когда стража перестала искать, вор снова просто прохожий
	if wanted:
		var hunting := false
		for e: Enemy in enemies:
			if not e.dead and not _is_civ(e) and e.state in ["chase", "search"]:
				hunting = true
		if hunting:
			wanted_t = 12.0
		else:
			wanted_t -= dt
			if wanted_t <= 0.0:
				wanted = false
				_say("Шум на базаре улёгся. Ты снова просто прохожий.", 3.0)


func _ring_bell() -> void:
	bell_done = true
	_sfx("bell", null, -2.0, 0.0)
	bell_flash = 1.0
	stat["bell"] += 1
	_say("Колокол! Вся стража бежит к тебе.", 4.0)
	shake = 0.5
	for e: Enemy in enemies:
		if not e.dead and e.state != "chase" and not _is_civ(e):
			e.state = "search"
			e.last_seen = hero.pos
			e.alert = 1.0
			e.look_t = 4.0
			e.path_goal = Vector2i(-1, -1)
	for k in 2:
		var ne := _enemy("guard", lvl.bell_pos.x, lvl.bell_pos.y + k * 0.9, [])
		ne.state = "chase"
		ne.alert = 1.0
		ne.last_seen = hero.pos


func _say(text: String, t: float = 3.0) -> void:
	msgs.append({"text": text, "t": t})
	if msgs.size() > 4:
		msgs.pop_front()


func _float(text: String, pos: Vector2, col: Color = Color.WHITE) -> void:
	floaters.append({"text": text, "pos": pos, "t": 1.1, "col": col})


func _update_fx(dt: float) -> void:
	for m in msgs:
		m["t"] -= dt
	msgs = msgs.filter(func(m): return m["t"] > 0.0)
	for f in floaters:
		f["t"] -= dt
		f["pos"] += Vector2(0, -26) * dt
	floaters = floaters.filter(func(f): return f["t"] > 0.0)
	shake = maxf(0.0, shake - dt * 2.5)
	noise_vis = maxf(0.0, noise_vis - dt * 1.5)
	bell_flash = maxf(0.0, bell_flash - dt * 1.2)
	alarm_t = maxf(0.0, alarm_t - dt)
	for p in fx_parts:
		p["t"] -= dt
		p["vel"] *= maxf(0.0, 1.0 - dt * float(p["drag"]))
		p["vel"].y += float(p["g"]) * dt
		p["pos"] += p["vel"] * dt
	fx_parts = fx_parts.filter(func(p): return p["t"] > 0.0)


# облачко частиц: пыль, брызги, искры
func _fx_burst(pos: Vector2, n: int, col: Color, speed: float, life: float) -> void:
	if fx_parts.size() > 260:
		return
	for k in n:
		var a := randf() * TAU
		var v := Vector2.from_angle(a) * speed * randf_range(0.4, 1.0)
		v.y *= 0.6
		v.y -= speed * 0.4
		fx_parts.append({"pos": pos, "vel": v, "t": life * randf_range(0.6, 1.0), "life": life, "col": col, "size": randf_range(4.0, 7.0), "g": speed * 2.0, "drag": 3.0})


# монеты: золотые искры подлетают и падают
func _fx_coins(pos: Vector2) -> void:
	for k in 9:
		var v := Vector2(randf_range(-90.0, 90.0), randf_range(-260.0, -150.0))
		fx_parts.append({"pos": pos + Vector2(0, -30), "vel": v, "t": randf_range(0.5, 0.8), "life": 0.8, "col": Color("f4d03f") if k % 3 else Color("fff4b0"), "size": 9.0, "g": 620.0, "drag": 0.5})


func _draw_fx(c: CanvasItem) -> void:
	for p in fx_parts:
		var a: float = clampf(float(p["t"]) / float(p["life"]), 0.0, 1.0)
		var col: Color = p["col"]
		var sz: float = p["size"]
		var r := Rect2(roundf(p["pos"].x - sz / 2.0), roundf(p["pos"].y - sz / 2.0), sz, sz)
		if sz >= 8.0:
			c.draw_rect(r.grow(1.0), Color(0.1, 0.06, 0.02, 0.6 * a))
		c.draw_rect(r, Color(col.r, col.g, col.b, col.a * a))


func _update_cam(dt: float) -> void:
	if mode == "lair":
		cam = Vector2.ZERO
		cam_f = cam
		world.position = Vector2.ZERO
		return
	var focus := hero.pos
	if p2 != null and not hero.dead and not _p2_afk():
		focus = (hero.pos + p2["pos"]) * 0.5
	var target := focus - Vector2(640, 380)
	target.x = clampf(target.x, 0.0, Lvl.W * TS - 1280.0)
	target.y = clampf(target.y, 0.0, Lvl.H * TS - 720.0)
	cam_f = cam_f.lerp(target, minf(1.0, dt * 7.0))
	cam = cam_f.round()
	world.position = -cam + (Vector2(randf() - 0.5, randf() - 0.5) * shake * 14.0).round()


# ---------- столкновения ----------

func _blocked(p: Vector2, r: float) -> bool:
	var x0 := floori((p.x - r) / TS)
	var x1 := floori((p.x + r) / TS)
	var y0 := floori((p.y - r) / TS)
	var y1 := floori((p.y + r) / TS)
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			if not lvl.is_floor(tx, ty):
				return true
	return false


# насколько круг героя вдавлен в предметы (0 — не касается)
func _prop_pen(p: Vector2, r: float) -> float:
	var worst := 0.0
	for pr in props:
		for c in pr["cols"]:
			var cp: Vector2 = pr["pos"] + c[0]
			var pen: float = r + float(c[1]) - p.distance_to(cp)
			if pen > worst:
				worst = pen
	return worst


# движение по осям: шаг принимается, только если не упирается в стену
# и не вдавливается глубже в предмет (никаких выталкиваний и рывков)
func _slide(p: Vector2, d: Vector2, r: float) -> Vector2:
	var base_pen := _prop_pen(p, r)
	var np := p + Vector2(d.x, 0.0)
	var pen1 := _prop_pen(np, r)
	if _blocked(np, r) or pen1 > base_pen + 0.001:
		np.x = p.x
		pen1 = base_pen
	var np2 := np + Vector2(0.0, d.y)
	if _blocked(np2, r) or _prop_pen(np2, r) > pen1 + 0.001:
		np2.y = np.y
	return np2

func _los(a: Vector2, b: Vector2) -> bool:
	if not lvl.los(a, b):
		return false
	var d := b - a
	var dist := d.length()
	if dist < 1.0:
		return true
	var dir := d / dist
	for pr in props:
		if not pr["los"]:
			continue
		for c in pr["cols"]:
			var cp: Vector2 = pr["pos"] + c[0]
			var t := clampf((cp - a).dot(dir), 0.0, dist)
			var closest := a + dir * t
			if closest.distance_to(cp) < float(c[1]) * 0.8:
				return false
	return true


func _light_at(p: Vector2) -> float:
	var l := 0.0
	for tp: Vector2 in lvl.torches:
		var d := ((p - tp) * Vector2(1.0, 1.3)).length()
		var t := clampf(1.0 - d / 330.0, 0.0, 1.0)
		l += t * t * 1.0
	for lp: Vector4 in lamps:
		var d2 := ((p - Vector2(lp.x, lp.y)) * Vector2(1.0, 1.3)).length()
		var t2 := clampf(1.0 - d2 / lp.z, 0.0, 1.0)
		l += t2 * t2 * lp.w
	for e: Enemy in enemies:
		if e.type == "watch" and not e.dead:
			var d3 := ((p - _lantern_pos(e)) * Vector2(1.0, 1.3)).length()
			var t3 := clampf(1.0 - d3 / 230.0, 0.0, 1.0)
			l += t3 * t3 * 0.9
	var sun := _sun_here()
	if sun > 0.0:
		# днём светло: тень только в переулке, а в хранилище полумрак; на рассвете и закате светлеет и темнеет
		var tt := lvl.tile_of(p)
		var rn := lvl.room_name_at(tt.x, tt.y)
		var direct := float({"vault":0.3,"alley":0.6}.get(rn,0.85))*sun
		if air.outside(self,p):
			l *= 1.0-0.64*sun
			direct *= air.daylight(p)
		l = maxf(l,direct)
	return clampf(l + 0.08, 0.0, 1.0)


# ---------- шум ----------

func _noise(pos: Vector2, radius_tiles: float, source_hero: bool = false) -> void:
	if source_hero:
		noise_vis = maxf(noise_vis, clampf(radius_tiles / 6.0, 0.0, 1.0))
	var r := radius_tiles * TS
	for e: Enemy in enemies:
		if e.dead or e.stun > 0.0 or _is_civ(e):
			continue
		if e.state == "chase":
			continue
		var d := e.pos.distance_to(pos)
		if d < r:
			e.noise_pos = pos
			e.alert = maxf(e.alert, 0.45)
			if e.state != "investigate" and e.state != "search":
				e.state = "investigate"
				e.path_goal = Vector2i(-1, -1)
				e.look_t = 0.0


# ---------- герой ----------

func _angle_diff(a: float, b: float) -> float:
	return absf(angle_difference(a, b))


func _stolen_active() -> bool:
	return hero.weapon != null and not hero.holster and hero.blade_on == ""


func _weapon_def() -> Dictionary:
	if _blade_active():
		return WEAPONS[hero.blade_on]
	if _stolen_active():
		return WEAPONS[hero.weapon["id"]]
	return WEAPONS[KITS[kit]["wid"]]


# ---------- бой: своё оружие, тихие убийства, тела ----------
# Нож: быстрый, третий удар сильнее, со спины убивает тихо даже вполоборота.
# Праща: камень летит далеко, оглушает на 1,6 с, о стену стучит — стража идёт на стук (отвлечь).
# Сабля: широкий взмах, третий удар — круговой, бьёт всех вокруг и отбрасывает. Убийство со спины громче.
# Тело стражника видят другие: тревога. Тело можно утащить (F) в темноту или к укрытию — там не найдут.
const KITS := {
	"knife": {"name": "Нож", "wid": "dagger", "cost": 0, "desc": "Быстрый, третий удар сильнее. Со спины убивает тихо, даже если стражник стоит вполоборота."},
	"sling": {"name": "Праща", "wid": "sling", "cost": 80, "desc": "Камень летит далеко и оглушает на 1,6 с. Стук о стену уводит стражу на звук. Вблизи слабая."},
	"sabre": {"name": "Сабля", "wid": "kit_sabre", "cost": 120, "desc": "Широкий взмах по 2 урона, третий удар — круговой по всем вокруг. Шумная, со спины убивает громко."},
}
const KIT_ORDER := ["knife", "sling", "sabre"]


var arms_sel := 0


# вкладка «Оружие»: купить или взять с собой нож, пращу или саблю
func _arms_act(i: int) -> bool:
	var id: String = KIT_ORDER[i]
	if id in kits_own:
		kit = id
		_save()
		_lair_say("Берёшь на дело: %s." % KITS[id]["name"].to_lower())
		return true
	var cost: int = int(KITS[id]["cost"])
	if bank < cost:
		_lair_say("%s стоит %d монет." % [KITS[id]["name"], cost])
		return false
	bank -= cost
	kits_own.append(id)
	kit = id
	_sfx("coin", null, -4.0)
	_save()
	_lair_say("Купил: %s. Берёшь её на дело." % KITS[id]["name"].to_lower())
	return true


func _update_arms() -> void:
	if _jp(KEY_W) or _jp(KEY_UP):
		arms_sel = (arms_sel + 2) % 3
	if _jp(KEY_S) or _jp(KEY_DOWN):
		arms_sel = (arms_sel + 1) % 3
	if inp["interact"]:
		_arms_act(arms_sel)
	elif inp["roll"]:
		daytime = _clock_is_day()
		_new_run()


func _draw_arms_panel(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var gold := Color("f4d03f")
	c.draw_rect(Rect2(734, 70, 524, 640), Color(0.05, 0.03, 0.06, 0.82))
	c.draw_rect(Rect2(734, 70, 524, 640), Color("a06a3a"), false, 2.0)
	c.draw_rect(Rect2(734, 70, 524, 6), Color("8a8a96"))
	c.draw_string(f, Vector2(754, 116), "Оружие вора", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e8d2a0"))
	c.draw_string(f, Vector2(734, 116), "Tab — мастера", HORIZONTAL_ALIGNMENT_RIGHT, 504.0, 14, Color(1, 1, 1, 0.5))
	for i in 3:
		var id: String = KIT_ORDER[i]
		var kd: Dictionary = KITS[id]
		var r := Rect2(744, 130 + i * 118, 504, 110)
		if i == arms_sel:
			c.draw_rect(r, Color(1, 0.85, 0.4, 0.12))
			c.draw_rect(r, gold, false, 2.0)
		Pix.weapon(c, String(WEAPONS[kd["wid"]]["spr"]), r.position + Vector2(20, 40), -0.4, 4)
		var st := "с собой" if kit == id else ("есть, E — взять" if id in kits_own else "E — купить за %d" % kd["cost"])
		c.draw_string(f, r.position + Vector2(96, 28), kd["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.95))
		c.draw_string(f, r.position + Vector2(96, 28), st, HORIZONTAL_ALIGNMENT_RIGHT, 396.0, 14, Color("7ee0a0") if kit == id else gold)
		c.draw_multiline_string(f, r.position + Vector2(96, 52), kd["desc"], HORIZONTAL_ALIGNMENT_LEFT, 396.0, 14, -1, Color(1, 1, 1, 0.7))
	c.draw_multiline_string(f, Vector2(754, 500), "Тихое убийство: подкрадись со спины к стражнику, который тебя не ищет, и бей (под ним появится подсказка). Тело другие увидят и поднимут тревогу. F у тела — тащить, F ещё раз — бросить: в темноте, в хлопке или у бочки тело не найдут.", HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.8))


func _behind_angle() -> float:
	return 1.6 if _weapon_def()["spr"] == "dagger" and not _stolen_active() and not _blade_active() else 1.2


# можно убрать тихо: стражник не в погоне, не насторожен, вор у него за спиной и достаёт
func _can_takedown(e: Enemy) -> bool:
	if e.dead or _is_civ(e) or e.state == "chase" or e.alert >= 0.95 or hero.dead:
		return false
	var w := _weapon_def()
	if w["kind"] != "melee":
		return false
	var to: Vector2 = e.pos - hero.pos
	if to.length() > float(w["range"]) + 14.0:
		return false
	return _angle_diff(e.face, to.angle()) < _behind_angle()


# стражник видит тело товарища: тревога, все вокруг настораживаются
func _check_bodies(e: Enemy) -> void:
	if e.type == "merchant" or e.type == "citizen" or e.state == "chase":
		return
	for b: Enemy in enemies:
		if not b.dead or b.body_seen or b.body_hidden or b == e or _is_civ(b) or b == hero_drag:
			continue
		var to: Vector2 = b.pos - e.pos
		if to.length() > _sight(e) * 0.8 or _angle_diff(e.face, to.angle()) > _fov_half(e) or not _los(e.pos, b.pos):
			continue
		b.body_seen = true
		alarm_t = 40.0
		e.state = "search"
		e.last_seen = b.pos
		e.alert = maxf(e.alert, 0.8)
		e.look_t = 0.0
		e.path_goal = Vector2i(-1, -1)
		_float("Убит! Здесь убийца!", e.pos + Vector2(-80, -100), Color("ff6a5a"))
		_sfx("shout", e.pos, 0.0, 0.1)
		for o: Enemy in enemies:
			if not o.dead and not _is_civ(o) and o != e and o.state != "chase" and o.pos.distance_to(e.pos) < 500.0:
				o.alert = maxf(o.alert, 0.6)
		return


# F у тела — взвалить и тащить, F ещё раз — бросить; в темноте или у укрытия тело не найдут
func _drag_toggle() -> bool:
	var h := hero
	if hero_drag != null:
		var b: Enemy = hero_drag
		hero_drag = null
		b.body_hidden = _hiding_place(b.pos)
		_float("Тело спрятано" if b.body_hidden else "Бросил тело", h.pos + Vector2(-50, -100), Color("cfe8ff") if b.body_hidden else Color("ffd08a"))
		_noise(h.pos, 0.8 * _quiet_k(), true)
		return true
	for e: Enemy in enemies:
		if e.dead and not _is_civ(e) and not e.body_hidden and e.pos.distance_to(h.pos) < 70.0:
			hero_drag = e
			e.body_seen = false
			_float("Тащишь тело", h.pos + Vector2(-40, -100), Color("cfe8ff"))
			return true
	return false


func _body_near() -> bool:
	for e: Enemy in enemies:
		if e.dead and not _is_civ(e) and not e.body_hidden and e.pos.distance_to(hero.pos) < 70.0:
			return true
	return false


func _hiding_place(p: Vector2) -> bool:
	if _light_at(p) < 0.3:
		return true
	for q in props:
		if q["kind"] == "hide" and q["pos"].distance_to(p) < 80.0:
			return true
	var t := lvl.tile_of(p)
	return lvl.key == "mahalla" and lvl.room_name_at(t.x, t.y) == "fields"


func _update_drag() -> void:
	if hero_drag == null:
		return
	var b: Enemy = hero_drag
	if hero.dead or hero.hide != null:
		hero_drag = null
		return
	var back := -Vector2.from_angle(hero.face)
	b.pos = b.pos.lerp(hero.pos + back * 34.0 + Vector2(0, 4), 0.35)


func _update_hero(dt: float) -> void:
	var h := hero
	if h.dead:
		h.dead_t += dt
		return
	h.t += dt
	h.inv_t = maxf(0.0, h.inv_t - dt)
	h.roll_cd = maxf(0.0, h.roll_cd - dt)
	h.atk_cd = maxf(0.0, h.atk_cd - dt)
	h.flash = maxf(0.0, h.flash - dt)
	h.numb_t = maxf(0.0, h.numb_t - dt)
	h.td_t = maxf(0.0, h.td_t - dt)
	h.hurt_t = maxf(0.0, h.hurt_t - dt)
	h.eat_t = maxf(0.0, h.eat_t - dt)
	h.wet_t = maxf(0.0, h.wet_t - dt)
	blade_card_t = maxf(0.0, blade_card_t - dt)
	lock_msg_t = maxf(0.0, lock_msg_t - dt)
	h.combo_t -= dt
	if h.combo_t <= 0.0:
		h.combo = 0
	if h.hide != null:
		h.moving = false
		h.crowd = false
		_update_hide(dt)
		return
	if h.faint_t > 0.0:
		h.moving = false
		h.crowd = false
		return
	if h.cover_t > 0.0:
		h.moving = false
		h.crowd = false
		_update_cover(dt)
		return
	var mv: Vector2 = inp["move"]
	h.sneaking = bool(inp["sneak"])
	h.moving = false
	var rooted := h.steal != null or h.pick != null or h.trade != null
	if h.kb.length() > 5.0:
		h.pos = _slide(h.pos, h.kb * dt, HERO_R)
		h.kb *= maxf(0.0, 1.0 - dt * 9.0)
	if h.roll_t > 0.0:
		h.roll_t -= dt
		h.pos = _slide(h.pos, h.roll_dir * 460.0 * dt, HERO_R)
		h.moving = true
	elif rooted:
		if mv.length() > 0.1:
			_cancel_action("Прервал.")
		else:
			_update_steal(dt)
			_update_pick(dt)
			if h.trade != null:
				_update_trade()
	else:
		var speed := 215.0
		if h.sneaking:
			speed = 105.0
		if h.numb_t > 0.0:
			speed *= 0.45
		if _starving():
			speed *= 0.75
		if h.sick_t > 0.0:
			speed *= 0.8
		if _wearing("chapan"):
			speed *= 0.93
		if hero_drag != null:
			speed *= 0.55
		var in_arik := lvl.in_arik(h.pos)
		if in_arik:
			speed *= 0.8
		if h.atk_t > 0.0:
			speed *= 0.45
		# торговец вцепился в вора и тянет товар к себе
		for e: Enemy in enemies:
			if e.type == "merchant" and not e.dead and e.state == "grab" and e.tug > 0.0:
				speed *= 0.45
				break
		if mv.length() > 0.1:
			var v := mv.normalized() * speed
			var old_pos := h.pos
			h.pos = _slide(h.pos,v*dt,HERO_R)
			h.stride_distance += h.pos.distance_to(old_pos)
			h.moving = true
			if h.atk_t <= 0.0:
				h.face = v.angle()
			h.step_t -= dt
			if h.step_t <= 0.0:
				h.step_t = 0.4 if not h.sneaking else 0.5
				# в арыке каждый шаг плещет, даже крадучись
				air.trail(self,h.pos)
				_noise(h.pos, air.steps(self,h.pos) * (0.9 if h.sneaking else 3.4) * _quiet_k() * (2.2 if in_arik else 1.0), true)
				if in_arik:
					_sfx("splash", null, -6.0, 0.15)
					_fx_burst(h.pos + Vector2(0, -4), 6, Color("9ad0ec"), 90.0, 0.4)
				else:
					_sfx("step_soft" if h.sneaking else "step", null, -8.0, 0.12)
					if not h.sneaking:
						_fx_burst(h.pos + Vector2(0, -2), 2, Color(0.7, 0.6, 0.45, 0.5), 30.0, 0.35)
				if in_arik and int(h.t * 2.0) % 3 == 0:
					_float("плюх", h.pos + Vector2(-16, -70), Color("9ad0ec"))
		_actions(dt)
	_update_crowd()
	_update_traps()
	h.kick_t = maxf(0.0, h.kick_t - dt)
	h.kick_cd = maxf(0.0, h.kick_cd - dt)
	_update_pets(dt)
	_update_friend(dt)
	_update_p2(dt)
	_update_drag()
	if h.atk_t > 0.0:
		h.atk_t -= dt
		if not h.atk_hit and h.atk_t <= h.atk_dur * 0.5:
			h.atk_hit = true
			_hero_strike()


func _cancel_action(msg: String) -> void:
	if hero.steal != null or hero.pick != null:
		_say(msg, 1.5)
	hero.steal = null
	hero.pick = null
	hero.trade = null
	hero.sell = null


func _actions(_dt: float) -> void:
	var h := hero
	var aim: Vector2 = inp["aim"]
	if inp["roll"] and h.roll_cd <= 0.0 and h.atk_t <= 0.0 and h.numb_t <= 0.0:
		var d: Vector2 = inp["move"]
		if d.length() < 0.1:
			d = Vector2.from_angle(h.face)
		h.roll_dir = d.normalized()
		h.face = h.roll_dir.angle()
		h.roll_t = 0.3
		h.roll_cd = 0.75
		h.inv_t = maxf(h.inv_t, 0.3)
		_noise(h.pos, 3.0 * _quiet_k(), true)
		_sfx("whoosh", null, -6.0)
		_fx_burst(h.pos, 6, Color(0.7, 0.6, 0.45, 0.6), 60.0, 0.45)
		return
	if inp["attack"] and h.atk_cd <= 0.0 and h.atk_t <= 0.0:
		_start_attack(aim)
		return
	if inp["throw"] and h.knives > 0 and h.atk_t <= 0.0:
		h.knives -= 1
		_sfx("whoosh", null, -4.0, 0.2)
		h.face = (aim - h.pos).angle()
		var dir := Vector2.from_angle(h.face)
		projs.append({"pos": h.pos + dir * 20.0, "vel": dir * 720.0, "dmg": 1, "own": "hero", "kind": "knife", "life": 1.2})
		h.atk_t = 0.2
		h.atk_dur = 0.2
		h.atk_hit = true
		h.atk_cd = 0.25
		return
	if inp.get("call", false) and friend != null:
		_friend_distract()
	if inp.get("kick", false) and h.kick_cd <= 0.0 and h.atk_t <= 0.0:
		_kick(aim)
		return
	if inp["cover"]:
		if _wearing("chapan"):
			h.cover_t = COVER_TIME
			h.crowd = false
			_noise(h.pos, 0.8 * _quiet_k(), true)
			_say("Лёг и спрятал голову в чапан. C или шаг — встать.", 2.5)
			return
		else:
			_say("Спрятаться под одеждой можно в длинном чапане: купи его в логове (Tab — дом).", 2.5)
	if inp["switch"] and (h.weapon != null or not h.blades.is_empty()):
		_cycle_weapon()
	if inp["steal2"] and (hero_drag != null or _body_near()):
		_drag_toggle()
		return
	if inp["steal2"]:
		var tgs := _interact_target()
		if tgs.get("type", "") in ["trade", "freestall"]:
			_start_stall_theft(tgs["obj"], 0)
			return
	if inp["interact"]:
		_interact()


func _start_attack(aim: Vector2) -> void:
	var h := hero
	var w := _weapon_def()
	h.face = (aim - h.pos).angle()
	h.atk_dur = float(w["dur"])
	h.atk_t = h.atk_dur
	h.atk_hit = false
	h.spin = kit == "sabre" and not _stolen_active() and not _blade_active() and h.combo >= 2
	_sfx("whoosh", null, -9.0, 0.2)
	h.atk_cd = float(w["cd"])
	if not _stolen_active() and not _blade_active():
		h.combo += 1
		h.combo_t = 0.7


func _hero_strike() -> void:
	var h := hero
	var w := _weapon_def()
	var dmg: int = int(w["dmg"])
	var spin: bool = kit == "sabre" and not _stolen_active() and not _blade_active() and h.combo >= 3
	if not _stolen_active() and not _blade_active() and h.combo >= 3:
		dmg += 1
		h.combo = 0
	if _starving():
		dmg = maxi(1, dmg - 1)
	_noise(h.pos, float(w["noise"]), true)
	if w["kind"] == "bow":
		var dir := Vector2.from_angle(h.face)
		projs.append({"pos": h.pos + dir * 24.0, "vel": dir * 780.0, "dmg": dmg, "own": "hero", "kind": "arrow", "life": 1.4})
		_use_weapon()
		return
	if w["kind"] == "sling":
		# праща: камень оглушает, о стену стучит
		var sd := Vector2.from_angle(h.face)
		projs.append({"pos": h.pos + sd * 20.0, "vel": sd * 640.0, "dmg": 1, "own": "hero", "kind": "stone", "life": 1.1, "stun": float(w["stun"])})
		return
	if spin:
		_float("Круговой!", h.pos + Vector2(-40, -110), Color("ffe08a"))
	var hit_any := false
	for e: Enemy in enemies:
		if e.dead:
			continue
		var to: Vector2 = e.pos - h.pos
		var d := to.length()
		if d > float(w["range"]) + 14.0:
			continue
		if spin:
			if d > float(w["range"]) + 24.0:
				continue
		elif _angle_diff(h.face, to.angle()) > float(w["arc"]) * 0.5 and d > 26.0:
			continue
		hit_any = true
		var unaware: bool = e.state != "chase" and e.alert < 0.95
		var behind := _angle_diff(e.face, to.angle()) < _behind_angle()
		if unaware and behind and not _is_civ(e):
			stat["backstab"] += 1
			var loud: bool = kit == "sabre" and not _stolen_active() and not _blade_active()
			_float("Тихо!" if not loud else "Со спины!", e.pos + Vector2(0, -90), Color("7ee0ff"))
			_kill_enemy(e, true)
			_noise(e.pos, 3.0 if loud else 0.6, true)
			h.td_t = 0.42
			h.face = to.angle()
			_fx_burst(e.pos + Vector2(0, -40), 5, Color(0.6, 0.1, 0.1, 0.8), 60.0, 0.5)
		else:
			_hurt_enemy(e, dmg, to.normalized(), float(w.get("stun", 0.0)))
			if spin:
				e.kb = to.normalized() * 420.0
	if hit_any:
		_use_weapon()
		shake = maxf(shake, 0.12)


func _use_weapon() -> void:
	if not _stolen_active():
		return
	hero.weapon["dur"] -= 1
	if hero.weapon["dur"] <= 0:
		_say("%s сломалось!" % WEAPONS[hero.weapon["id"]]["name"], 2.5)
		hero.weapon = null


func _hurt_enemy(e: Enemy, dmg: int, dir: Vector2, stun: float) -> void:
	if _is_civ(e):
		_hurt_civ(e, dmg, dir, stun)
		return
	if _shield_blocks(e, dir):
		e.flash = 0.08
		_sfx("hit", e.pos, -6.0, 0.4)
		_fx_burst(e.pos + Vector2.from_angle(e.face) * 22.0 + Vector2(0, -40), 6, Color("cfe8ff"), 180.0, 0.25)
		_float("Щит!", e.pos + Vector2(-20, -100), Color("cfe8ff"))
		hero.kb = dir * -160.0
		if e.state != "chase":
			_set_chase(e)
		return
	e.hp -= dmg
	e.flash = 0.18
	e.kb = dir * 260.0
	_sfx("hit", e.pos, -2.0, 0.15)
	_fx_burst(e.pos + Vector2(0, -50), 7, Color("ffe8a0"), 160.0, 0.3)
	if stun > 0.0:
		e.stun = stun
		e.windup = 0.0
	if e.hp <= 0:
		_kill_enemy(e, false)
		return
	_float("-%d" % dmg, e.pos + Vector2(0, -80), Color("ffd0d0"))
	if e.state != "chase":
		_set_chase(e)
	_noise(e.pos, 5.0)


func _kill_enemy(e: Enemy, silent: bool) -> void:
	_sfx("thud" if silent else "hit", e.pos, -3.0)
	_fx_burst(e.pos + Vector2(0, -20), 8, Color(0.6, 0.5, 0.4, 0.7), 70.0, 0.5)
	e.dead = true
	e.dead_t = 0.0
	e.state = "dead"
	e.windup = 0.0
	stat["kills"] += 1
	if e.armed:
		var wid := e.wid
		var dur: int = int(WEAPONS[wid]["max"]) / 2 + randi() % 3
		var p := _prop("sack", 0.0, 0.0, [], false, "drop", {"wid": wid, "dur": dur, "label": WEAPONS[wid]["name"], "time": 0.4})
		p["pos"] = e.pos + Vector2(26, 6)
		p["name"] = "weapon_drop"
		e.armed = false
	if not silent:
		_noise(e.pos, 4.0)
	if e.boss != "":
		_boss_down(e)


func _set_chase(e: Enemy) -> void:
	if _is_day() and not _is_civ(e):
		wanted = true
		wanted_t = 12.0
	e.chase_p2 = false
	if e.state != "chase":
		if not _is_civ(e):
			_sfx("shout", e.pos, 0.0, 0.12)
		e.state = "chase"
		e.jump = 0.45
		e.alert = 1.0
		e.unseen = 0.0
		e.path_goal = Vector2i(-1, -1)
		ever_chase = true
		# соседи слышат тревогу
		for o: Enemy in enemies:
			if o != e and not o.dead and not _is_civ(o) and o.state in ["patrol", "look", "suspicious"]:
				if o.pos.distance_to(e.pos) < 7.0 * TS:
					o.state = "investigate"
					o.noise_pos = hero.pos
					o.alert = maxf(o.alert, 0.5)
					o.path_goal = Vector2i(-1, -1)
	e.last_seen = hero.pos


func _hurt_hero(dmg: int, from: Vector2) -> void:
	var h := hero
	if h.inv_t > 0.0 or h.dead or _in_cover():
		return
	# щит в руке держит удар спереди
	if _stolen_active() and WEAPONS[h.weapon["id"]].get("block", false) and _angle_diff(h.face, (from - h.pos).angle()) < 1.0:
		h.inv_t = 0.4
		_float("Блок!", h.pos + Vector2(0, -90), Color("cfe8ff"))
		_use_weapon()
		return
	stat["hits"] += 1
	h.hurt_t = 0.28
	_sfx("hurt", null, -3.0)
	_fx_burst(h.pos + Vector2(0, -50), 8, Color("ff6a5a"), 140.0, 0.35)
	if god:
		h.inv_t = 0.6
		return
	h.hp -= dmg
	h.inv_t = 0.9
	h.flash = 0.25
	h.kb = (h.pos - from).normalized() * 320.0
	shake = 0.6
	if h.hp <= 0:
		h.dead = true
		h.dead_t = 0.0
		h.hp = 0
		mode = "dead"
		mode_t = 0.0
		runs += 1
		_scribe_day()
		_save()
		_say("Тебя схватили. Вся несданная добыча потеряна.", 6.0)


# ---------- действия: кража, взлом, подбор ----------

func _interact_target() -> Dictionary:
	var h := hero
	# обезоружить: стражник замахивается рядом
	for e: Enemy in enemies:
		if e.dead or not e.armed:
			continue
		if e.windup > 0.0 and e.pos.distance_to(h.pos) < 110.0:
			return {"type": "disarm", "obj": e, "label": "Обезоружить"}
	# собаке стражи — лепёшку: замолкает и машет хвостом
	if h.treats > 0:
		for e: Enemy in enemies:
			if e.type == "hound" and not e.dead and e.fed_t <= 0.0 and e.pos.distance_to(h.pos) < 110.0:
				return {"type": "feed", "obj": e, "label": "Кинуть лепёшку псу (%d)" % h.treats}
	# карманная кража со спины
	for e: Enemy in enemies:
		if e.dead or e.robbed or e.state == "chase" or e.alert > 0.8 or _is_civ(e) or e.type == "hound":
			continue
		var to := h.pos - e.pos
		if to.length() < 78.0 and _angle_diff(e.face, to.angle()) > 1.9:
			return {"type": "pickpocket", "obj": e, "label": "Обокрасть"}
	# снять форму с поверженного стражника
	for e: Enemy in enemies:
		if e.dead and not e.stripped and e.type in ["guard", "watch"] and e.pos.distance_to(h.pos) < 70.0:
			return {"type": "strip", "obj": e, "label": "Снять форму стражника"}
	var best = null
	var bd := 90.0
	for p in props:
		if p["taken"]:
			continue
		var k: String = p["kind"]
		if k in ["deco"]:
			continue
		var d: float = h.pos.distance_to(p["pos"])
		if p["name"] == "stall":
			d = h.pos.distance_to(p["pos"] + Vector2(0, 14)) - 30.0
		elif p["name"] == "fountain":
			d = h.pos.distance_to(p["pos"] + Vector2(0, -22)) - 52.0
		if d < bd:
			bd = d
			best = p
	if best != null:
		var lab: String = best.get("label", "Взять")
		if best["kind"] == "trade":
			var tm: Enemy = best["m"]
			var gl: Array = best["goods"]
			if gl.is_empty():
				if tm != null and not tm.dead and tm.refuse_t <= 0.0 and not _sell_list().is_empty():
					return {"type": "trade", "obj": best, "label": "Продать краденое: %s" % tm.nm}
				return {"type": "emptystall", "obj": best, "label": "Прилавок пуст"}
			if tm == null or tm.dead:
				return {"type": "freestall", "obj": best, "label": "Хозяина нет.  F  взять: %s" % GOODS[gl[0]]["name"]}
			if tm.refuse_t > 0.0:
				return {"type": "trade", "obj": best, "label": "%s не торгует с тобой.  F  украсть" % tm.nm}
			return {"type": "trade", "obj": best, "label": "Торговать: %s    F  украсть" % tm.nm}
		if best["kind"] == "hide":
			return {"type": "hide", "obj": best, "label": lab}
		if best["kind"] == "npc":
			return {"type": "prop", "obj": best, "label": lab}
		if best["kind"] == "hatch":
			if _loot_total() > 0 or not h.furn.is_empty() or not h.found.is_empty() or not h.pets.is_empty() or not h.letters.is_empty():
				return {"type": "hatch", "obj": best, "label": "Уйти в логово с добычей (%d)" % _loot_total()}
			return {"type": "hatch", "obj": best, "label": "%s: пока нечего унести" % lab}
		if best["kind"] in ["chest", "keychest"]:
			return {"type": "chest", "obj": best, "label": "Взломать: " + lab}
		if best["kind"] in ["loot", "furn", "animal"]:
			return {"type": "prop", "obj": best, "label": "Своровать: " + lab}
		return {"type": "prop", "obj": best, "label": "Взять: " + lab}
	if h.pos.distance_to(lvl.gate_pos) < 110.0:
		var dgt: Dictionary = DTEXT[DISTRICTS[district]]
		return {"type": "gate", "obj": null, "label": dgt["gate_open"] if h.key else dgt["gate_locked"]}
	return {}


func _interact() -> void:
	var tg := _interact_target()
	if tg.is_empty():
		return
	var h := hero
	match tg["type"]:
		"disarm":
			var e: Enemy = tg["obj"]
			e.armed = false
			e.stun = 1.4
			e.windup = 0.0
			e.swing = 0.0
			stat["disarm"] += 1
			_give_weapon(e.wid, int(WEAPONS[e.wid]["max"]) * 3 / 4, "guard")
			_float("Обезоружен!", e.pos + Vector2(0, -90), Color("ffe08a"))
			_noise(e.pos, 3.0, true)
			if e.state != "chase":
				_set_chase(e)
		"feed":
			var fe: Enemy = tg["obj"]
			h.treats -= 1
			fe.fed_t = 30.0
			fe.state = "fed"
			fe.alert = 0.0
			fe.windup = 0.0
			_sfx("eat", fe.pos, -6.0)
			_float("Пёс грызёт лепёшку", fe.pos + Vector2(-70, -60), Color("7ee0a0"))
		"pickpocket":
			var pe: Enemy = tg["obj"]
			var pt: float = float({"changer": 2.0, "captain": 1.6, "zulmat": 2.4}.get(pe.boss, 0.9) ) * _steal_k()
			h.steal = {"kind": "enemy", "obj": tg["obj"], "t": pt, "total": pt}
			h.face = (tg["obj"].pos - h.pos).angle()
		"prop":
			var p: Dictionary = tg["obj"]
			if float(p.get("time", 0.0)) <= 0.0:
				_take_prop(p)
			else:
				var st := float(p["time"]) * _steal_k()
				h.steal = {"kind": "prop", "obj": p, "t": st, "total": st}
				h.face = (p["pos"] - h.pos).angle()
		"chest":
			var p: Dictionary = tg["obj"]
			if h.keyring and lvl.key == "registan":
				_float("Ключ из связки подошёл", h.pos + Vector2(-80, -110), Color("ffe08a"))
				_noise(h.pos, 0.6 * _quiet_k(), true)
				_open_chest(p)
				return
			h.pick = {"obj": p, "pins": int(p["pins"]), "cur": 0, "pos": 0.0, "dir": 1.0, "speed": float(p["speed"]), "zone": randf_range(0.3, 0.7), "fails": 0, "flash": 0.0}
			h.face = (p["pos"] - h.pos).angle()
		"trade":
			_open_trade(tg["obj"])
		"hide":
			_enter_hide(tg["obj"])
		"strip":
			var se: Enemy = tg["obj"]
			se.stripped = true
			if not ("uniform" in clothes_own) and not ("uniform" in h.new_clothes):
				h.new_clothes.append("uniform")
			worn["body"] = "uniform"
			h.burned = false
			h.cover_t = 0.0
			_noise(h.pos, 1.2 * _quiet_k(), true)
			_float("Форма стражника!", h.pos + Vector2(-60, -100), Color("f4d03f"))
			_say("Надел форму стражника: стража не тронет на вид, но вблизи может узнать лицо.", 4.0)
		"freestall":
			_start_stall_theft(tg["obj"], 0)
		"hatch":
			if _loot_total() > 0 or not h.furn.is_empty() or not h.found.is_empty() or not h.pets.is_empty() or not h.letters.is_empty():
				for a in h.pets.duplicate():
					if a["kind"] == "camel":
						h.pets.erase(a)
						_say("Верблюд в люк не пролез и остался во дворе: его уводят только через ворота.", 4.0)
				_sfx("hatch", null, -3.0)
				_escape()
			else:
				_say("Пустым в логово? Сначала укради что-нибудь.", 2.5)
		"gate":
			if h.key and DISTRICTS[district] == "bazaar":
				_next_district()
			elif h.key:
				_win()
			else:
				_say(DTEXT[DISTRICTS[district]]["gate_msg"], 3.0)


func _give_weapon(wid: String, dur: int, src: String = "") -> void:
	if hero.weapon != null:
		_say("%s заменило %s." % [WEAPONS[wid]["name"], WEAPONS[hero.weapon["id"]]["name"].to_lower()], 2.0)
	var d2 := maxi(int(round(float(dur) * _edge_k())), 3)
	hero.weapon = {"id": wid, "dur": d2, "max": maxi(int(round(float(WEAPONS[wid]["max"]) * _edge_k())), d2), "src": src}
	hero.holster = false
	hero.blade_on = ""
	_say("Новое оружие: %s (прочность %d)" % [WEAPONS[wid]["name"], hero.weapon["dur"]], 3.0)


func _take_prop(p: Dictionary) -> void:
	var h := hero
	match p["kind"]:
		"npc":
			_say(String(p["say"]), 5.0)
			return
		"treat":
			p["taken"] = true
			h.treats += 1
			_sfx("rustle", null, -8.0)
			_float("Лепёшка для пса", h.pos + Vector2(-60, -90), Color("f4d03f"))
			return
		"ring":
			p["taken"] = true
			_ring_taken("throne")
		"loot":
			_sfx("coin", null, -4.0)
			_fx_coins(p["pos"])
			p["taken"] = true
			if p["name"] in PORTABLE:
				p["cols"] = []
			h.coins += int(p["value"])
			stat["loot"] += 1
			_float("+%d" % int(p["value"]), h.pos + Vector2(0, -90), Color("f4d03f"))
		"weapon":
			p["taken"] = true
			_give_weapon(p["wid"], int(WEAPONS[p["wid"]]["max"]), "stall:")
		"drop":
			p["taken"] = true
			_give_weapon(p["wid"], int(p["dur"]), "guard")
		"letter":
			p["taken"] = true
			h.letters.append(p["letter"])
			_sfx("rustle", null, -6.0)
			_float("Старая бумага: прочтёшь в логове", h.pos + Vector2(-110, -100), Color("f4d03f"))
		"keyring":
			p["taken"] = true
			h.keyring = true
			story["keys"] = true
			_float("Связка ключей!", h.pos + Vector2(-70, -100), Color("f4d03f"))
			_say("Ключи начальника стражи: все замки Регистана открываются сразу.", 4.0)
		"snack":
			h.eat_t = 0.8
			_sfx("eat", null, -4.0)
			p["taken"] = true
			hunger = minf(100.0, hunger + float(p["fill"]))
			_float("%s: сытость +%d" % [p["food"], int(p["fill"])], h.pos + Vector2(-60, -90), Color("7ee0a0"))
		"animal":
			p["taken"] = true
			h.pets.append({"kind": p["animal"], "owner": p["owner"], "pos": p["pos"]})
			_float("%s идёт за тобой" % ANIMALS[p["animal"]]["name"], h.pos + Vector2(-60, -90), Color("f4d03f"))
		"furn":
			p["taken"] = true
			h.furn.append(p["furn"])
			_float("%s: унесёшь в логово" % FURN[p["furn"]]["name"], h.pos + Vector2(-60, -90), Color("f4d03f"))
		"keyscroll":
			p["taken"] = true
			var sc: String = p["script"]
			if not (sc in scripts):
				scripts.append(sc)
				_save()
			var names := []
			for b in h.blades:
				if BLADES[b]["script"] == sc:
					names.append(BLADES[b]["name"])
			_float("Ключ к вязи!", h.pos + Vector2(-50, -100), Color("7ee0d0"))
			if names.is_empty():
				_say("По свитку ты разобрал %s. Клинки с такой надписью теперь будут тебя слушаться." % SCRIPTS[sc], 5.0)
			else:
				_say("По свитку ты разобрал %s: %s теперь слушается. Q — достать." % [SCRIPTS[sc], ", ".join(names)], 5.0)
		"knives":
			p["taken"] = true
			h.knives += int(p["amount"])
			_float("+%d ножа" % int(p["amount"]), h.pos + Vector2(0, -90), Color("cfe8ff"))
		"heart":
			p["taken"] = true
			h.hp = mini(h.max_hp, h.hp + 2)
			_float("+здоровье", h.pos + Vector2(0, -90), Color("ff9a9a"))


func _update_steal(dt: float) -> void:
	var h := hero
	if h.steal == null:
		return
	var s: Dictionary = h.steal
	s["t"] -= dt
	if s["kind"] == "enemy":
		var e: Enemy = s["obj"]
		var to := h.pos - e.pos
		if e.dead or e.state == "chase" or e.alert > 0.85 or to.length() > 105.0:
			h.steal = null
			_say("Заметил!", 1.5)
			if not e.dead and e.state != "chase":
				e.alert = 1.0
				_set_chase(e)
			if e.boss in ["changer", "zulmat"] and not e.dead:
				_float("Нукеры, держи вора!", e.pos + Vector2(-80, -110), Color("ff6a5a"))
				for o: Enemy in enemies:
					if not o.dead and o != e and not _is_civ(o) and o.pos.distance_to(e.pos) < 400.0:
						o.alert = 1.0
						o.last_seen = h.pos
						_set_chase(o)
			return
		if s["t"] <= 0.0:
			h.steal = null
			e.robbed = true
			stat["pickpocket"] += 1
			if e.boss != "":
				_boss_robbed(e)
				return
			var gain := 8 + randi() % 12 + 5 * _up("fingers")
			h.coins += gain
			_sfx("coin", null, -8.0)
			_float("+%d" % gain, h.pos + Vector2(0, -90), Color("f4d03f"))
			if e.armed and randf() < 0.65:
				e.armed = false
				_give_weapon(e.wid, int(WEAPONS[e.wid]["max"]) * 3 / 4, "guard")
			else:
				_say("Кошелёк у тебя.", 1.5)
	elif s["kind"] == "stall":
		_update_stall_theft(dt)
	else:
		if s["t"] <= 0.0:
			h.steal = null
			_take_prop(s["obj"])
			_noise(h.pos, 1.0, true)


func _update_pick(dt: float) -> void:
	var h := hero
	if h.pick == null:
		return
	var pk: Dictionary = h.pick
	pk["pos"] += pk["dir"] * dt * pk["speed"] * 1.1
	if pk["pos"] > 1.0:
		pk["pos"] = 1.0
		pk["dir"] = -1.0
	elif pk["pos"] < 0.0:
		pk["pos"] = 0.0
		pk["dir"] = 1.0
	pk["flash"] = maxf(0.0, pk["flash"] - dt)
	if inp["interact"]:
		var width := 0.075 + 0.02 * float(_up("picks"))
		if absf(pk["pos"] - pk["zone"]) < width:
			pk["cur"] += 1
			pk["flash"] = 0.2
			pk["zone"] = randf_range(0.15, 0.85)
			_sfx("click", null, -4.0)
			if pk["cur"] >= pk["pins"]:
				h.pick = null
				_open_chest(pk["obj"])
		else:
			pk["fails"] += 1
			pk["pos"] = 0.0
			pk["dir"] = 1.0
			_noise(h.pos, 3.5, true)
			_float("Скрежет!", h.pos + Vector2(0, -90), Color("ffb08a"))
			_sfx("scrape", null, -3.0)
			if pk["fails"] >= 3 + _up("picks"):
				h.pick = null
				_say("Отмычка сломалась. Попробуй снова.", 2.0)


func _open_chest(p: Dictionary) -> void:
	var h := hero
	_sfx("coin", null, -2.0)
	_fx_coins(p["pos"])
	p["taken"] = true
	p["locked"] = false
	stat["picks"] += 1
	if p["kind"] == "keychest":
		h.key = true
		var dgt: Dictionary = DTEXT[DISTRICTS[district]]
		_say(dgt["got"], 5.0)
		_float(dgt["got_float"], h.pos + Vector2(0, -90), Color("f4d03f"))
	else:
		h.coins += int(p["value"])
		_float("+%d" % int(p["value"]), h.pos + Vector2(0, -90), Color("f4d03f"))
	if String(p.get("blade", "")) != "":
		_find_blade(p["blade"])
		p["blade"] = ""


# сдача добычи: всё, что вор вынес из района, переходит в тайник логова
func _bank_loot(amount: int) -> void:
	var room := maxi(0, _bank_cap() - bank)
	bank_overflow = maxi(0, amount - room)
	bank += mini(amount, room)
	runs += 1
	for cl in hero.new_clothes:
		if not (cl in clothes_own):
			clothes_own.append(cl)
	hero.new_clothes = []
	# украденная мебель теперь в запасе логова
	for fid in hero.furn:
		furn_stock[fid] = int(furn_stock.get(fid, 0)) + 1
		hot_stock[fid] = int(hot_stock.get(fid, 0)) + 1
	hero.furn = []
	for a in hero.pets:
		if pen.size() < _pen_cap():
			pen.append({"kind": a["kind"], "owner": a["owner"], "hid": 0})
		else:
			scribe_news = (scribe_news + " " if scribe_news != "" else "") + "Животное некуда деть: %s убежал(а). Открой загон." % ANIMALS[a["kind"]]["name"].to_lower()
	hero.pets = []
	for lt in hero.letters:
		if not (lt in story["letters"]):
			story["letters"].append(lt)
	hero.letters = []
	# розыск: шумный забег поднимает, тихий опускает
	if ever_chase or int(stat.get("caught", 0)) > 0:
		heat += 1
	else:
		heat = maxi(0, heat - 1)
	# найденные клинки с вязью теперь твои: висят в логове, писец может их прочесть
	for b in hero.found:
		if not blades_own.has(b):
			blades_own[b] = {"read": false, "days": -1}
	hero.found = []
	_scribe_day()
	_save()


# ворота последнего района: добыча, трофеи прошлых районов, цель этого района и бонус за тишину
func _win() -> void:
	if lvl.key == "palace" and hero.key and pending_ending != "" and story.get("ending", "") == "":
		story["ending"] = pending_ending
	pending_ending = ""
	var total := hero.coins + _bag_value()
	var bonus := 0
	if not ever_chase:
		bonus = int(maxi(0, total - hero.purse0) * 0.3)
	var dk: String = DISTRICTS[district]
	var goal := int(GOAL_VALUE[dk])
	total += int(streets.finish(self))
	_bank_loot(total + bonus + trophies + goal)
	win_info = {"coins": total, "bonus": bonus, "key": trophies, "goal": goal, "district": dk, "bank": bank, "escaped": false}
	mode = "win"
	mode_t = 0.0
	_say("Ты ушёл с добычей!", 4.0)


# уход через люк: добыча и трофеи прошлых районов сданы, но без цели района и без бонусов
func _escape() -> void:
	var total := hero.coins + _bag_value()
	total += int(streets.finish(self))
	_bank_loot(total + trophies)
	win_info = {"coins": total, "bonus": 0, "key": trophies, "goal": 0, "district": DISTRICTS[district], "bank": bank, "escaped": true}
	mode = "win"
	mode_t = 0.0
	_say("Ты нырнул в подземный ход.", 4.0)


# ---------- враги ----------

func _fov_half(e: Enemy) -> float:
	if e.type == "merchant":
		return 1.0
	if e.type == "citizen":
		return 0.9
	return 0.95 if e.type == "watch" else 0.78


# дальность зрения: дозорный с фонарём видит дальше
func _sight(e: Enemy) -> float:
	if e.type == "merchant":
		return 150.0 if e.doze else 240.0
	if e.type == "citizen":
		return 230.0
	var base: float = {"watch": 470.0, "hound": 260.0, "shield": 380.0}.get(e.type, 400.0)
	return base * air.vision(self,e.pos) * float(DIFFS[difficulty]["sight"]) * (1.0 + 0.04 * mini(heat,5))


# стража Регистана бдительнее: тревога растёт быстрее
func _vig() -> float:
	return (1.25 if DISTRICTS[district] == "registan" else 1.0) * float(DIFFS[difficulty]["gain"]) * (1.3 if alarm_t > 0.0 else 1.0)


# где фонарь дозорного: в руке сбоку, на высоте пояса
func _lantern_pos(e: Enemy) -> Vector2:
	var side := Vector2.from_angle(e.face + PI / 2.0)
	return e.pos + side * 18.0 + Vector2(0, -26)


func _vision(e: Enemy) -> float:
	if hero.dead or _hero_hidden():
		return 0.0
	var to := hero.pos - e.pos
	var d := to.length()
	var light := _light_at(hero.pos)
	var vis := lerpf(0.32, 1.0, clampf(light * 1.5, 0.0, 1.0))
	if hero.sneaking and hero.moving:
		vis *= 0.8
	elif hero.sneaking:
		vis *= 0.65
	if hero.roll_t > 0.0:
		vis *= 1.2
	var rng := _sight(e) * vis
	var near := d < 80.0
	var ang := _angle_diff(e.face, to.angle())
	if near and ang > 2.5 and hero.sneaking:
		return 0.0
	if d > rng and not near:
		return 0.0
	if not near and ang > _fov_half(e):
		return 0.0
	if not _los(e.pos, hero.pos):
		return 0.0
	return clampf((1.0 - d / maxf(rng, 1.0) * 0.6) * (0.5 + vis * 0.5), 0.15, 1.0)


func _update_enemy(e: Enemy, dt: float) -> void:
	e.t += dt
	e.flash = maxf(0.0, e.flash - dt)
	e.jump = maxf(0.0, e.jump - dt)
	if e.kb.length() > 5.0:
		e.pos = _slide(e.pos, e.kb * dt, 13.0)
		e.kb *= maxf(0.0, 1.0 - dt * 10.0)
	if e.dead:
		e.dead_t += dt
		return
	e.cd = maxf(0.0, e.cd - dt)
	e.moving = false
	if e.stun > 0.0:
		e.stun -= dt
		return
	if e.type == "merchant":
		_update_merchant(e, dt)
		return
	if e.type == "citizen":
		_update_citizen(e, dt)
		return
	e.brk_t = maxf(0.0, e.brk_t - dt)
	if e.type == "hound":
		_update_hound(e, dt)
		return
	_check_bodies(e)
	var see := _vision(e)
	# чутьё на близкого героя в погоне
	if e.state == "chase":
		_update_chase(e, dt, see)
		return
	var gain := 1.9 * _vig()
	if _wearing("uniform") and not hero.burned and not wanted and not _crime_now():
		# в форме свой: стражник не поднимает тревогу на вид, но вблизи присматривается к лицу
		if see > 0.0 and e.pos.distance_to(hero.pos) < 120.0:
			e.recog += dt
			e.alert = maxf(e.alert, 0.35 + 0.5 * e.recog / 1.6)
			e.face = lerp_angle(e.face, (hero.pos - e.pos).angle(), minf(1.0, dt * 4.0))
			if e.recog >= 1.6:
				hero.burned = true
				_float("Ты не из наших! Держи!", e.pos + Vector2(-70, -100), Color("ff6a5a"))
				_say("Стражник узнал чужое лицо под формой. Тревога!", 3.0)
				_set_chase(e)
				return
		else:
			e.recog = maxf(0.0, e.recog - dt * 0.5)
		see = 0.0
	if _is_day():
		# днём вор для стражи прохожий: тревогу поднимает только кража или драка на глазах
		if not wanted and not _crime_now():
			see = 0.0
		else:
			gain *= 2.5
	# второй вор: если его видно лучше, стражник следит за ним
	e.chase_p2 = false
	var see2 := _vision_p2(e)
	if _is_day() and not wanted and (p2 == null or p2["steal"] == null):
		see2 = 0.0
	if see2 > see:
		see = see2
		e.chase_p2 = true
	if see > 0.0 and e.chase_p2:
		e.alert = minf(1.2, e.alert + see * dt * gain)
		e.last_seen = p2["pos"]
		if e.alert >= 1.0:
			_set_chase(e)
			e.chase_p2 = true
			return
		if e.alert >= 0.35 and e.state in ["patrol", "look"]:
			e.state = "suspicious"
			e.look_t = 0.0
		see = 0.0
	if see > 0.0:
		e.alert = minf(1.2, e.alert + see * dt * gain)
		e.last_seen = hero.pos
		if e.alert >= 1.0:
			_set_chase(e)
			return
		if e.alert >= 0.35 and e.state in ["patrol", "look"]:
			e.state = "suspicious"
			e.look_t = 0.0
	else:
		e.alert = maxf(0.0, e.alert - dt * (0.3 if e.state == "patrol" else 0.12))
	match e.state:
		"patrol":
			_patrol(e, dt)
		"look":
			e.wait -= dt
			if e.wps.size() <= 1:
				# меняла не вертит головой: уткнулся в счётную доску
				e.face = e.base_face + (sin(e.t * 0.7) * 0.9 if e.boss != "changer" else 0.0)
			if e.wait <= 0.0:
				e.state = "patrol"
		"suspicious":
			var want := (e.last_seen - e.pos).angle()
			e.face = lerp_angle(e.face, want, minf(1.0, dt * 5.0))
			if see <= 0.0:
				e.look_t += dt
				if e.look_t > 2.2:
					e.state = "patrol"
					e.alert = 0.0
			else:
				e.look_t = 0.0
				if e.alert > 0.6:
					_follow(e, e.last_seen, 85.0, dt)
		"investigate":
			if e.look_t > 0.0:
				e.look_t -= dt
				e.face += sin(e.t * 2.2) * dt * 1.6
				if e.look_t <= 0.0:
					e.state = "patrol"
					e.alert = 0.0
			else:
				var arrived := _follow(e, e.noise_pos, 100.0, dt)
				if arrived:
					e.look_t = 2.2
		"search":
			if e.look_t > 0.0 and e.pos.distance_to(e.last_seen) < 60.0:
				e.look_t -= dt
				e.face += dt * 1.8
				if e.look_t <= 0.0:
					e.state = "patrol"
					e.alert = 0.0
			else:
				_follow(e, e.last_seen, 105.0, dt)
				if e.pos.distance_to(e.last_seen) < 60.0 and e.look_t <= 0.0:
					e.look_t = 3.5


func _patrol(e: Enemy, dt: float) -> void:
	if e.wps.size() == 0:
		return
	if e.wps.size() == 1:
		if e.pos.distance_to(e.wps[0]) > 20.0:
			_follow(e, e.wps[0], 62.0, dt)
		else:
			e.state = "look"
			e.wait = 99.0
			e.base_face = e.base_face
		return
	var target: Vector2 = e.wps[e.wpi]
	var arrived := _follow(e, target, 62.0, dt)
	if arrived:
		e.wpi = (e.wpi + 1) % e.wps.size()
		e.state = "look"
		e.wait = 1.2 + randf() * 0.8


# движение по пути к точке; true, если пришёл
func _follow(e: Enemy, target: Vector2, speed: float, dt: float) -> bool:
	if e.pos.distance_to(target) < 22.0:
		return true
	var goal := lvl.tile_of(target)
	e.repath -= dt
	if goal != e.path_goal or e.repath <= 0.0:
		e.path = lvl.path(e.pos, target)
		e.path_i = 1
		e.path_goal = goal
		e.repath = 0.8
	var dest := target
	if e.path.size() > 1 and e.path_i < e.path.size():
		dest = lvl.center_of(e.path[e.path_i])
		if e.pos.distance_to(dest) < 14.0:
			e.path_i += 1
			if e.path_i < e.path.size():
				dest = lvl.center_of(e.path[e.path_i])
			else:
				dest = target
	var dir := (dest - e.pos)
	if dir.length() < 1.0:
		return false
	dir = dir.normalized()
	var np := _slide(e.pos, dir * speed * dt, 13.0)
	e.moving = e.pos.distance_to(np) > 0.05
	e.pos = np
	e.face = lerp_angle(e.face, dir.angle(), minf(1.0, dt * 9.0))
	return false


func _update_chase(e: Enemy, dt: float, see: float) -> void:
	if e.chase_p2:
		_update_chase_p2(e, dt)
		return
	var to := hero.pos - e.pos
	var d := to.length()
	var hidden := _hero_hidden()
	if see > 0.0 or (d < 110.0 and not hidden):
		e.last_seen = hero.pos
		e.unseen = 0.0
	else:
		e.unseen += dt
		# вор в укрытии: стражник быстро теряет его и начинает искать там, где видел
		if e.unseen > (1.6 if hidden else 4.0):
			e.state = "search"
			e.look_t = 0.0
			e.alert = 0.6
			e.path_goal = Vector2i(-1, -1)
			if hidden:
				_float(["Куда он делся?", "Где он?!", "Только что был здесь..."][randi() % 3], e.pos + Vector2(-60, -100), Color("ffd08a"))
			return
	if e.windup > 0.0:
		e.windup -= dt
		e.face = lerp_angle(e.face, e.atk_dir.angle(), minf(1.0, dt * 4.0))
		if e.windup <= 0.0:
			_enemy_strike(e)
		return
	if e.swing > 0.0:
		e.swing -= dt
		return
	if e.type == "archer" and e.armed:
		var los_ok := _los(e.pos, hero.pos)
		if d < 190.0 and los_ok:
			var away := (e.pos - hero.pos).normalized()
			var np := _slide(e.pos, away * 120.0 * dt, 13.0)
			e.moving = e.pos.distance_to(np) > 0.05
			e.pos = np
			e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 9.0))
		elif d > 440.0 or not los_ok:
			_follow(e, e.last_seen, 125.0, dt)
		else:
			e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 9.0))
		if los_ok and not hidden and d < 480.0 and e.cd <= 0.0:
			e.windup = 0.7
			e.atk_dir = to.normalized()
			e.cd = 1.6
		return
	var reach := (108.0 if e.type == "watch" else 120.0) if e.armed else 62.0
	if d < reach and not hidden and _los(e.pos, hero.pos) and e.cd <= 0.0:
		e.windup = 0.5 if e.armed else 0.32
		e.atk_dir = to.normalized()
		e.cd = 1.0
		return
	_follow(e, e.last_seen if see <= 0.0 else hero.pos, 118.0 if e.type == "shield" else 148.0, dt)


func _enemy_strike(e: Enemy) -> void:
	e.swing = 0.3
	if e.type == "archer" and e.armed:
		projs.append({"pos": e.pos + e.atk_dir * 22.0 + Vector2(0, -20), "vel": e.atk_dir * 440.0, "dmg": 1, "own": "enemy", "kind": "arrow", "life": 1.6})
		return
	var reach := (116.0 if e.type == "watch" else 130.0) if e.armed else 70.0
	var to := hero.pos - e.pos
	if to.length() < reach + 12.0 and _angle_diff(e.atk_dir.angle(), to.angle()) < (0.6 if e.armed else 0.9):
		_hurt_hero(1, e.pos)


func _update_projs(dt: float) -> void:
	for p in projs:
		p["pos"] += p["vel"] * dt
		p["life"] -= dt
		var t := lvl.tile_of(p["pos"])
		if not lvl.is_floor(t.x, t.y):
			p["life"] = 0.0
			if p["kind"] == "knife":
				_noise(p["pos"], 2.0)
			elif p["kind"] == "stone":
				# стук камня о стену: стража идёт проверить
				var back: Vector2 = p["pos"] - (p["vel"] as Vector2).normalized() * 30.0
				_noise(back, 5.0)
				_sfx("click", back, 2.0, 0.3)
				_fx_burst(back, 5, Color(0.7, 0.65, 0.55, 0.8), 70.0, 0.35)
			continue
		if p["own"] == "hero":
			for e: Enemy in enemies:
				if e.dead:
					continue
				if (e.pos + Vector2(0, -22)).distance_to(p["pos"]) < 20.0:
					p["life"] = 0.0
					var unaware: bool = e.state != "chase" and e.alert < 0.95
					if p["kind"] == "knife" and unaware:
						_float("Тихо!", e.pos + Vector2(0, -90), Color("7ee0ff"))
						_kill_enemy(e, true)
						stat["backstab"] += 1
					elif p["kind"] == "stone":
						# камень оглушает; в погоню стражник бросается, только если уже видел вора
						e.stun = float(p.get("stun", 1.6))
						e.windup = 0.0
						e.flash = 0.18
						_sfx("hit", e.pos, -6.0, 0.2)
						_float("Оглушён", e.pos + Vector2(-30, -90), Color("cfe8ff"))
						if not unaware:
							_hurt_enemy(e, 1, p["vel"].normalized(), float(p.get("stun", 1.6)))
						else:
							e.alert = maxf(e.alert, 0.5)
							e.last_seen = hero.pos
					else:
						_hurt_enemy(e, int(p["dmg"]), p["vel"].normalized(), 0.0)
					break
		else:
			if (hero.pos + Vector2(0, -22)).distance_to(p["pos"]) < 18.0 and hero.roll_t <= 0.0 and not _in_cover():
				p["life"] = 0.0
				_hurt_hero(int(p["dmg"]), p["pos"] - p["vel"])
	projs = projs.filter(func(p): return p["life"] > 0.0)


# ---------- свет ----------

func _update_lights() -> void:
	var arr := PackedVector4Array()
	var home := mode == "lair"
	light_mat.set_shader_parameter("ambient",0.52 if home else lerpf(0.48,0.085,air.sun)+0.06*air.strength)
	light_mat.set_shader_parameter("dark_color",Color("0a0515") if home else Color("101b40").lerp(Color("652845"),air.amber))
	light_mat.set_shader_parameter("warm",Color("ff9939") if home else Color("ffac56").lerp(Color("ff8545"),air.amber))
	light_mat.set_shader_parameter("sky_power",0.0 if home or air.shelter else air.sun*(0.058+0.12*air.amber)*(1-0.8*air.strength))
	light_mat.set_shader_parameter("sky_color",air.sky)
	if mode == "lair":
		_lair_lights()
		return
	# факелы, фонари и фонари дозорных; если их больше, чем влезает в шейдер, берём ближние к центру экрана
	var cands := []
	var i := 0
	for tp in lvl.torches:
		var sp: Vector2 = tp - cam
		if sp.x > -450.0 and sp.x < 1730.0 and sp.y > -450.0 and sp.y < 1170.0:
			var fl := 0.9 + 0.1 * sin(time * 9.0 + float(i) * 2.1) + 0.05 * sin(time * 23.0 + float(i))
			cands.append(Vector4(sp.x, sp.y + 12.0, 330.0, (1.0-0.66*air.sun)*fl))
		i += 1
	for lp: Vector4 in lamps:
		var lsp := Vector2(lp.x, lp.y) - cam
		if lsp.x > -350.0 and lsp.x < 1630.0 and lsp.y > -350.0 and lsp.y < 1070.0:
			var fl2 := 0.92 + 0.08 * sin(time * 7.0 + lp.x * 0.01)
			cands.append(Vector4(lsp.x, lsp.y, lp.z, lp.w * fl2*(1.0-0.66*air.sun)))
	for e: Enemy in enemies:
		if e.type == "watch" and not e.dead:
			var lsp2 := _lantern_pos(e) - cam
			if lsp2.x > -300.0 and lsp2.x < 1580.0 and lsp2.y > -300.0 and lsp2.y < 1020.0:
				cands.append(Vector4(lsp2.x, lsp2.y, 230.0, 0.8 * (0.94 + 0.06 * sin(time * 11.0 + e.pos.x))))
	if cands.size() > 21:
		cands.sort_custom(func(a, b): return Vector2(a.x, a.y).distance_squared_to(Vector2(640, 360)) < Vector2(b.x, b.y).distance_squared_to(Vector2(640, 360)))
		cands.resize(21)
	for cv in cands:
		arr.append(cv)
	var hp := hero.pos - cam + Vector2(0, -30)
	arr.append(Vector4(hp.x, hp.y, 150.0, 0.42))
	for p in projs:
		if arr.size() >= 24:
			break
		var pp: Vector2 = p["pos"] - cam
		arr.append(Vector4(pp.x, pp.y, 70.0, 0.35))
	var n := arr.size()
	while arr.size() < 24:
		arr.append(Vector4(0, 0, 1, 0))
	light_mat.set_shader_parameter("lights", arr)
	light_mat.set_shader_parameter("light_count", n)


# ---------- рисование мира ----------

# сторона спрайта с запасом у диагонали: у границы бок/верх-низ остаётся прежний, чтобы спрайт не мигал
func _face_dir(e) -> Array:
	var v := Vector2.from_angle(e.face)
	var df := _dir_flip(e.face)
	var prev: Array = e.last_dir
	if not prev.is_empty() and absf(absf(v.x) - absf(v.y)) < 0.25 and (prev[0] == "right") != (df[0] == "right"):
		if prev[0] == "right":
			df = ["right", v.x < 0.0]
		else:
			df = ["down" if v.y > 0.0 else "up", false]
	e.last_dir = df
	return df


func _dir_flip(angle: float) -> Array:
	var v := Vector2.from_angle(angle)
	if absf(v.x) > absf(v.y):
		return ["right", v.x < 0.0]
	return ["down" if v.y > 0.0 else "up", false]


func _spr_rig(style: String, face: float, anim: String, frame: int, pos: Vector2, mod: Color = Color.WHITE) -> void:
	var df := Pix.Thief.facing(Vector2.from_angle(face))
	Pix.spr(world, "rig:%s:%s:%s" % [style, df[0], anim], pos, 3, frame, df[1], mod)


func _in_view(p: Vector2, margin: float = 120.0) -> bool:
	var sp := p - cam
	return sp.x > -margin and sp.x < 1280.0 + margin and sp.y > -margin - 120.0 and sp.y < 720.0 + margin + 120.0


func _draw_world() -> void:
	var c := world
	if mode == "lair":
		_draw_lair()
		return
	c.draw_texture_rect(lvl.texture, Rect2(Vector2.ZERO, Vector2(Lvl.W, Lvl.H) * TS), false)
	air.ground(self,c)
	# пламя факелов
	for tp: Vector2 in lvl.torches:
		if _in_view(tp, 60.0):
			Pix.spr(c, "flame", tp, 3, int(time * 6.0 + tp.x) % 2)
			for k in 2:
				var ph := fmod(time * 0.9 + float(k) * 0.5 + tp.x * 0.01, 1.0)
				c.draw_rect(Rect2(tp.x + sin(ph * 6.0 + float(k)) * 8.0, tp.y - 20.0 - ph * 50.0, 3, 3), Color(1, 0.6, 0.2, 1.0 - ph))
	# метка ворот
	if hero.key:
		var g: Vector2 = lvl.gate_pos
		var a := 0.5 + 0.5 * sin(time * 4.0)
		c.draw_rect(Rect2(g.x - 48, g.y - 40, 96, 6), Color(1, 0.9, 0.3, 0.25 + a * 0.25))
	_draw_traps(c)
	# конусы зрения
	for e: Enemy in enemies:
		if not e.dead and e.stun <= 0.0 and _in_view(e.pos, 500.0) and e.type != "citizen":
			if e.type == "merchant" and e.state != "watch":
				continue
			_draw_cone(e)
	# с тутовника видны маршруты обходов стражи
	if _in_cover() and hero.hide["kind"] == "tree":
		for e: Enemy in enemies:
			if e.dead or _is_civ(e) or e.wps.size() < 2:
				continue
			var n := e.wps.size()
			for wi in n:
				var a: Vector2 = e.wps[wi]
				var b: Vector2 = e.wps[(wi + 1) % n]
				if n == 2 and wi == 1:
					break
				var segs := int(a.distance_to(b) / 18.0)
				for k in segs:
					if k % 2 == 0:
						c.draw_line(a.lerp(b, float(k) / float(segs)), a.lerp(b, float(k + 1) / float(segs)), Color(1, 0.75, 0.3, 0.55), 3.0)
			c.draw_circle(e.pos + Vector2(0, -4), 10.0, Color(1, 0.4, 0.3, 0.35))
	if not clean_shot:
		streets.draw_street(self,c)
	# список рисуемых: [y, kind, obj]
	var ents := []
	for p in props:
		if p["taken"] and (p["kind"] in ["drop", "knives", "heart", "keyscroll", "furn", "animal", "snack", "keyring", "letter", "ring", "treat"] or p["name"] in PORTABLE or p["name"] == "coin"):
			continue
		if _in_view(p["pos"], 160.0):
			ents.append([p["pos"].y, "prop", p])
	for e: Enemy in enemies:
		if _in_view(e.pos, 160.0):
			ents.append([e.pos.y - (40.0 if e.dead else 0.0), "enemy", e])
	ents.append([hero.pos.y, "hero", hero])
	for a in hero.pets:
		ents.append([a["pos"].y, "pet", a])
	if friend != null:
		ents.append([friend["pos"].y, "friend", friend])
	if p2 != null:
		ents.append([p2["pos"].y, "p2", p2])
	ents.sort_custom(func(a, b): return a[0] < b[0])
	for it in ents:
		match it[1]:
			"prop":
				_draw_prop(it[2])
			"enemy":
				_draw_enemy(it[2])
				if it[2].boss != "" and not it[2].dead:
					_draw_boss_tag(it[2])
				if mode == "play" and _can_takedown(it[2]):
					var tp: Vector2 = it[2].pos + Vector2(0, 30)
					world.draw_rect(Rect2(tp.x - 58, tp.y - 16, 116, 22), Color(0, 0, 0, 0.6))
					world.draw_string(ThemeDB.fallback_font, tp + Vector2(-52, 0), "ЛКМ — тихо убрать", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("7ee0ff"))
			"hero":
				_draw_hero()
			"pet":
				_draw_pet(it[2])
			"friend":
				_draw_friend()
			"p2":
				_draw_p2()
	air.sky_pass(self,c)
	_draw_fx(c)
	# снаряды
	for p in projs:
		_draw_proj(p)
	# подсказка у цели
	if mode == "play" and not hero.dead and hero.steal == null and hero.pick == null and hero.trade == null and hero.hide == null and hero.faint_t <= 0.0:
		var tg := _interact_target()
		if not tg.is_empty():
			var at: Vector2 = hero.pos + Vector2(0, -110)
			var txt := "E  " + String(tg["label"])
			var w := ThemeDB.fallback_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			c.draw_rect(Rect2(at.x - w / 2.0 - 8, at.y - 18, w + 16, 26), Color(0, 0, 0, 0.7))
			c.draw_string(ThemeDB.fallback_font, Vector2(at.x - w / 2.0, at.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffe9a0"))
	# взлом замка
	if hero.pick != null:
		_draw_pick()
	if hero.steal != null:
		var s: Dictionary = hero.steal
		var frac: float = 1.0 - float(s["t"]) / float(s["total"])
		var bp: Vector2 = hero.pos + Vector2(-30, -112)
		c.draw_rect(Rect2(bp.x - 2, bp.y - 2, 64, 12), Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(bp.x, bp.y, 60.0 * frac, 8), Color("f4d03f"))
		if s["kind"] == "stall":
			# сколько торговец успел заметить
			c.draw_rect(Rect2(bp.x - 2, bp.y + 12, 64, 10), Color(0, 0, 0, 0.7))
			c.draw_rect(Rect2(bp.x, bp.y + 14, 60.0 * clampf(float(s["notice"]), 0.0, 1.0), 6), Color("e0453a"))
			var sm: Enemy = s["m"]
			var stt := ("занят покупателем" if sm.customer != null else "отвернулся") if sm != null and sm.state == "busy" else ("смотрит!" if sm != null and not sm.dead else "")
			if sm != null and sm.doze and sm.state == "busy":
				stt = "дремлет"
			var stxt := "%s: %s" % [GOODS[s["id"]]["name"], stt]
			var sw := ThemeDB.fallback_font.get_string_size(stxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			c.draw_rect(Rect2(bp.x + 66, bp.y - 6, sw + 10, 22), Color(0, 0, 0, 0.7))
			c.draw_string(ThemeDB.fallback_font, Vector2(bp.x + 71, bp.y + 10), stxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ee0a0") if stt != "смотрит!" else Color("ff8a7a"))
	# всплывающие числа
	for f in floaters:
		var col: Color = f["col"]
		col.a = clampf(f["t"] * 2.0, 0.0, 1.0)
		c.draw_string(ThemeDB.fallback_font, f["pos"] + Vector2(-30, 0), f["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
	# метки тревоги
	for e: Enemy in enemies:
		if not e.dead and _in_view(e.pos):
			if _is_civ(e):
				_draw_civ_mark(e)
			else:
				_draw_mark(e)


func _draw_cone(e: Enemy) -> void:
	var half := _fov_half(e)
	var rng := _sight(e)
	var pts := PackedVector2Array([e.pos + Vector2(0, -6)])
	var n := 16
	for i in range(n + 1):
		var a := e.face - half + (2.0 * half) * float(i) / float(n)
		var dir := Vector2.from_angle(a)
		var r := 0.0
		while r < rng:
			var q: Vector2 = e.pos + dir * (r + 14.0)
			var t := lvl.tile_of(q)
			if not lvl.is_floor(t.x, t.y):
				break
			r += 14.0
		pts.append(e.pos + Vector2(0, -6) + dir * r)
	var col := Color(1.0, 0.92, 0.45, 0.13)
	if e.type == "merchant":
		col = Color(0.65, 0.9, 1.0, 0.11 + 0.25 * clampf(e.notice, 0.0, 1.0))
	elif e.state == "chase":
		col = Color(1.0, 0.25, 0.2, 0.2)
	elif e.alert > 0.3 or e.state in ["suspicious", "investigate", "search"]:
		col = Color(1.0, 0.6, 0.2, 0.18)
	world.draw_colored_polygon(pts, col)


func _draw_mark(e: Enemy) -> void:
	var p := e.pos + Vector2(0, -92 - (sin(e.t * 8.0) * 3.0 if e.state == "chase" else 0.0))
	if e.state == "chase":
		world.draw_rect(Rect2(p.x - 5, p.y - 14, 12, 28), Color("14101c"))
		world.draw_rect(Rect2(p.x - 3, p.y - 12, 8, 17), Color("ff4a3a"))
		world.draw_rect(Rect2(p.x - 3, p.y + 8, 8, 8), Color("ff4a3a"))
	elif e.alert > 0.3 or e.state in ["suspicious", "investigate", "search"]:
		var fill := clampf(e.alert, 0.0, 1.0)
		world.draw_string(ThemeDB.fallback_font, p + Vector2(-8, 10), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0, 0, 0, 0.8))
		world.draw_string(ThemeDB.fallback_font, p + Vector2(-9, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.8 - 0.3 * fill, 0.2, 1.0))


func _draw_prop(p: Dictionary) -> void:
	var c := world
	var pos: Vector2 = p["pos"]
	var nm: String = p["name"]
	if nm == "weapon_drop":
		var wid: String = p["wid"]
		c.draw_circle(pos + Vector2(0, -6), 18.0, Color(1, 0.9, 0.5, 0.1 + 0.08 * sin(time * 5.0)))
		Pix.weapon(c, WEAPONS[wid]["spr"], pos + Vector2(-20, -8), 0.2, 3)
		return
	var hiding: bool = hero.hide != null and hero.hide["p"] == p
	if hiding and nm == "hbarrel" and hero.hide["phase"] == "inside" and float(hero.hide["left"]) < 2.5:
		# ноги затекают: бочка ходит ходуном
		pos += Vector2(roundf(sin(time * 38.0) * 2.0), 0)
	var tall := nm in ["pillar", "fountain", "stall", "lampstand"]
	var slim := nm in ["pillar", "lampstand"]
	if tall:
		if not air.outside(self,pos):
			Pix.cast_shadow(c,pos,30 if slim else 120,80,0.34)
		Pix.shadow(c, pos + Vector2(0, -3), 70.0 if not slim else 14.0, 0.45)
	elif nm not in ["cushion", "hatch"]:
		Pix.shadow(c, pos + Vector2(0, -3), 24.0, 0.4)
	var mod := Color.WHITE
	if p["kind"] in ["chest", "keychest"] and p["taken"]:
		mod = Color(0.6, 0.6, 0.6)
	if nm in ["stall", "scrolls"] and p["taken"]:
		mod = Color(0.7, 0.7, 0.75)
	if nm == "lampstand":
		# тёплое пятно света на мостовой
		c.draw_set_transform(pos + Vector2(0, -6), 0.0, Vector2(1.0, 0.55))
		for k in 3:
			c.draw_circle(Vector2.ZERO, 120.0 - k * 36.0, Color(1.0, 0.72, 0.3, 0.045))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if nm == "astrolabe":
		mod = Color.WHITE
		if not p["taken"]:
			c.draw_circle(pos + Vector2(0, -52), 30.0, Color(1, 0.85, 0.35, 0.07 + 0.05 * sin(time * 3.0)))
	if tall and hero.pos.y<pos.y and hero.pos.y>pos.y-98 and absf(hero.pos.x-pos.x)<(21 if slim else 59):
		mod.a = 0.42
	Pix.spr(c, nm, pos, 3, 1 if (nm == "astrolabe" and p["taken"]) else 0, false, mod)
	if mod.a>0.8:
		air.prop(c,nm,pos)
	if hiding:
		_draw_hide_hero(p)
	if p["kind"] == "trade":
		# товар на прилавке
		var gl: Array = p["goods"]
		for k in mini(gl.size(), 3):
			var g: Dictionary = GOODS[gl[k]]
			var gp: Vector2 = pos + Vector2(-26 + k * 26, -31)
			if g.get("item", false):
				Pix.spr(c, g["spr"], gp, 2)
			else:
				Pix.weapon(c, g["spr"], gp + Vector2(-12, -6), -0.45, 2)
			if gl[k] in p.get("spoiled", []):
				# над несвежей едой вьются мухи
				for j in 3:
					var fa := time * (5.0 + float(j)) + float(j) * 2.1
					c.draw_rect(Rect2(gp.x + cos(fa) * 9.0 - 1.0, gp.y - 22.0 + sin(fa * 1.3) * 6.0, 3, 3), Color(0.08, 0.08, 0.1, 0.9))
	if nm == "hatch" and _loot_total() > 0:
		var kk := 0.5 + 0.5 * sin(time * 3.0)
		c.draw_rect(Rect2(pos.x - 27, pos.y - 36, 54, 36), Color(1, 0.85, 0.4, 0.06 + 0.08 * kk), false, 3.0)
	# блеск на добыче
	if not p["taken"] and p["kind"] in ["loot", "weapon", "chest", "keychest", "knives", "heart", "keyscroll", "furn"]:
		var k := 0.5 + 0.5 * sin(time * 4.0 + pos.x * 0.01)
		var col := Color(1, 0.9, 0.4, 0.5 * k)
		if p["kind"] == "weapon":
			col = Color(0.6, 0.85, 1.0, 0.5 * k)
		if p["kind"] == "keychest":
			col = Color(1, 0.85, 0.2, 0.9 * k)
		if p["kind"] == "keyscroll" or String(p.get("blade", "")) != "":
			col = Color(0.5, 1.0, 0.9, 0.9 * k)
		var up := Vector2(0, {"stall": -52, "astrolabe": -78, "scrolls": -60, "candle": -58}.get(nm, -40))
		var sp := pos + up + Vector2(sin(time * 2.0) * 10.0, 0)
		c.draw_rect(Rect2(sp.x - 3, sp.y - 3, 6, 6), col)
		c.draw_rect(Rect2(sp.x - 9, sp.y - 1, 18, 2), Color(col, col.a * 0.6))
		c.draw_rect(Rect2(sp.x - 1, sp.y - 9, 2, 18), Color(col, col.a * 0.6))


func _draw_hero() -> void:
	var h := hero
	var c := world
	if h.hide != null:
		return   # вор в укрытии: рисуется вместе с бочкой или фонтаном (_draw_hide_hero)
	var style := _hero_style()
	var anim := "idle"
	var frame := 0
	var face := h.face
	if h.dead:
		anim = "die"
		frame = 0 if h.dead_t < 0.15 else (1 if h.dead_t < 0.45 else 2)
	elif h.faint_t > 0.0:
		anim = "die"
		frame = 2 if h.faint_t > 0.4 else 1
	elif h.cover_t > 0.0:
		anim = "die"
		frame = 2
	elif h.roll_t > 0.0:
		anim = "sneak"
		frame = 0
	elif h.kick_t > 0.0:
		anim = "kick"
		frame = clampi(int((1.0 - h.kick_t / 0.36) * 4.0), 0, 3)
	elif h.td_t > 0.0:
		anim = "takedown"
		frame = clampi(int((1.0 - h.td_t / 0.42) * 4.0), 0, 3)
	elif h.hurt_t > 0.0:
		anim = "hurt"
		frame = 0 if h.hurt_t > 0.14 else 1
	elif h.atk_t > 0.0:
		anim = _atk_anim()
		frame = clampi(int((1.0 - h.atk_t / h.atk_dur) * 4.0), 0, 3)
	elif h.steal != null:
		anim = "steal"
		var s: Dictionary = h.steal
		frame = clampi(int((1.0 - float(s["t"]) / float(s["total"])) * 4.0), 0, 3)
	elif h.pick != null:
		anim = "pick"
		frame = int(h.t * 6.0) % 4
	elif hero_drag != null:
		anim = "drag"
		frame = int(h.t * 6.0) % 4 if h.moving else 0
	elif h.eat_t > 0.0:
		anim = "eat"
		frame = int(h.t * 5.0) % 2
	elif h.moving:
		anim = "sneak" if h.sneaking else "stride"
		if style.begins_with("hero"):
			anim = "prowl" if h.sneaking else "stride"
			frame = int(h.stride_distance/(5.4 if h.sneaking else 7.0))%12
		else:
			frame = int(h.stride_distance/16.0)%4 if h.sneaking else int(h.stride_distance/10.5)%8
	else:
		anim = "crouch" if h.sneaking else "idle"
		frame = int(h.t * 1.5) % 2
		if not h.sneaking and style.begins_with("hero"):
			anim = "breathe"
			frame = int(h.t*5)%16
	var mod := Color.WHITE
	if h.flash > 0.0:
		mod = Color(1.6, 0.6, 0.6)
	elif h.inv_t > 0.0 and h.roll_t <= 0.0 and int(h.t * 20.0) % 2 == 0:
		mod = Color(1, 1, 1, 0.45)
	elif h.crowd:
		mod = Color(0.82, 0.86, 0.95, 0.72)
	elif h.sick_t > 0.0:
		mod = Color(0.8, 1.05, 0.7)
	Pix.shadow(c, h.pos + Vector2(0, -3), 22.0, 0.5)
	hero_look = [style, anim, frame]
	# если вор смотрит от нас, оружие за телом
	var back_view: bool = String(Pix.Thief.facing(Vector2.from_angle(face))[0]) in ["up", "ne"]
	var rest_spear: bool = h.atk_t <= 0.0 and _stolen_active() and h.weapon["id"] == "spear" and h.carry == null
	var behind: bool = back_view or rest_spear
	if behind and not h.dead and h.roll_t <= 0.0 and h.cover_t <= 0.0:
		_draw_hero_weapon()
		_draw_hero_hold()
	if h.atk_t > 0.0 and h.spin:
		# круговой удар саблей: вор крутится на месте
		var sp := 1.0 - h.atk_t / h.atk_dur
		c.draw_set_transform(h.pos + Vector2(0, -34), sp * TAU, Vector2.ONE)
		_spr_rig(style, face, anim, frame, Vector2(0, 34), mod)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c.draw_arc(h.pos + Vector2(0, -34), 110.0, 0.0, TAU * sp, 24, Color(1, 1, 1, 0.5), 6.0)
	elif h.roll_t > 0.0:
		var prog := 1.0 - h.roll_t / 0.3
		var sgn := 1.0 if cos(h.face) >= 0.0 else -1.0
		var pivot := h.pos + Vector2(0, -34)
		c.draw_set_transform(pivot, prog * TAU * sgn, Vector2.ONE)
		_spr_rig(style, face, anim, frame, Vector2(0, 34), mod)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_spr_rig(style, face, anim, frame, h.pos, mod)
	if h.cover_t > 0.0:
		# голова спрятана в чапан: на полу просто полосатая куча
		c.draw_set_transform(h.pos + Vector2(0, -16), 0.0, Vector2(1.5, 0.6))
		c.draw_circle(Vector2.ZERO, 32.0, Color("1a3a48"))
		c.draw_circle(Vector2(-3, -3), 28.0, Color("2a5a6a"))
		for k in 4:
			c.draw_line(Vector2(-24 + k * 15, -24), Vector2(-20 + k * 15, 26), Color("e0b040"), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if not behind and not h.dead and h.roll_t <= 0.0:
		_draw_hero_weapon()
		_draw_hero_hold()
	elif rest_spear and not back_view and not h.dead and h.roll_t <= 0.0 and h.steal == null and h.pick == null:
		Pix.fist(c, _hand(style, anim, frame, face, h.pos), Color("e6a16c"))
	if h.wet_t > 0.0:
		# с мокрого халата капает
		for k in 4:
			var ph := fmod(time * 1.6 + float(k) * 0.27, 1.0)
			var dx := (-14.0 + float(k) * 9.0)
			c.draw_rect(Rect2(h.pos.x + dx, h.pos.y - 60.0 + ph * 56.0, 3, 4), Color(0.55, 0.85, 1.0, (1.0 - ph) * clampf(h.wet_t, 0.0, 1.0)))
	if h.numb_t > 0.0:
		c.draw_string(ThemeDB.fallback_font, h.pos + Vector2(-18, -96), "~ ~", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.85, 0.6, 0.8))


# анимация удара по оружию: рубящие — взмах, праща — раскрутка и бросок, остальное — укол
func _atk_anim() -> String:
	var w := _weapon_def()
	if w["kind"] == "sling":
		return "throw"
	if String(w["spr"]) in ["sword", "axe", "mace", "bl_sabre", "bl_star"]:
		return "slash"
	return "stab"


# ладонь персонажа в нужном кадре
func _hand(style: String, anim: String, frame: int, face: float, pos: Vector2) -> Vector2:
	var df := Pix.Thief.facing(Vector2.from_angle(face))
	return Pix.hand_of("rig:%s:%s:%s" % [style, df[0], anim], frame, pos, df[1])


# угол для стороны: a задан для взгляда вправо
func _side_ang(face: float, a: float) -> float:
	return a if cos(face) >= -0.01 else PI - a


func _draw_hero_weapon() -> void:
	var h := hero
	if h.atk_t <= 0.0:
		return
	var w := _weapon_def()
	var prog := 1.0 - h.atk_t / h.atk_dur
	var hand := _hand(hero_look[0], hero_look[1], hero_look[2], h.face, h.pos)
	var dir := Vector2.from_angle(h.face)
	if w["kind"] == "bow":
		Pix.held(world, "bow", hand, h.face)
		return
	if w["kind"] == "sling":
		# раскрутка пращи над головой
		var ra := prog * TAU * 2.0
		var tip := hand + Vector2(0, -16) + Vector2.from_angle(ra) * 22.0
		world.draw_line(hand, tip, Color("8a6a40"), 2.0)
		world.draw_circle(tip, 4.0, Color("8a8478"))
		return
	var rng: float = float(w["range"])
	if _stolen_active() and h.weapon["id"] == "spear":
		var ext := sin(prog * PI) * 70.0
		# древко скользит в ладони: копьё выходит вперёд, а рука остаётся на нём
		Pix.held(world, "spear", hand, h.face, Color("e6a16c"), maxf(0.0, 11.0 - ext * 0.2))
		return
	var arc: float = float(w["arc"])
	var a0 := h.face - arc * 0.5 + arc * prog
	var spr := String(w["spr"])
	Pix.held(world, spr, hand, a0)
	var shown := clampf(prog * 1.3, 0.0, 1.0)
	hand = h.pos + Vector2(0, -34)   # дуга удара идёт вокруг тела
	world.draw_arc(hand, rng * 0.85, h.face - arc * 0.5, h.face - arc * 0.5 + arc * shown, 12, Color(1, 1, 1, 0.55), 5.0)
	world.draw_arc(hand, rng * 0.95, h.face - arc * 0.5, h.face - arc * 0.5 + arc * shown, 12, Color(0.8, 0.9, 1.0, 0.25), 8.0)


func _draw_enemy(e: Enemy) -> void:
	var c := world
	if e.type == "hound":
		_draw_hound(e)
		return
	var style := e.style if e.style != "" else e.type
	var anim := "idle"
	var frame := 0
	if e.dead:
		anim = "die"
		frame = 0 if e.dead_t < 0.15 else (1 if e.dead_t < 0.4 else 2)
	elif e.jump > 0.0:
		anim = "alert"
		frame = clampi(int((1.0 - e.jump / 0.45) * 3.0), 0, 2)
	elif e.windup > 0.0:
		anim = "slash" if e.wid in ["sabre", "mace"] else "stab"
		frame = 0
	elif e.swing > 0.0:
		anim = "slash" if e.wid in ["sabre", "mace"] else "stab"
		frame = clampi(1 + int((1.0 - e.swing / 0.3) * 3.0), 1, 3)
	elif e.stun > 0.0:
		# оглушён: шатается, над головой кружат звёздочки
		anim = "hurt"
		frame = int(e.t * 3.0) % 2
		for k in 3:
			var sa := time * 5.0 + float(k) * TAU / 3.0
			c.draw_rect(Rect2(e.pos.x + cos(sa) * 16.0 - 2.0, e.pos.y - 96.0 + sin(sa) * 5.0, 4, 4), Color("ffe08a"))
	elif e.moving:
		var fast := e.state in ["chase", "grab", "flee"]
		anim = "dash" if fast else "stride"
		frame = int(e.t * (36.0 if fast else 24.0)) % 12
	elif e.anim == "steal":
		anim = "steal"
		frame = int(e.t * 5.0) % 4
	elif e.anim == "alert":
		anim = "alert"
		frame = int(e.t * 6.0) % 3
	elif e.anim == "doze":
		anim = "doze"
		frame = int(e.t * 0.8) % 2
	elif e.state == "perform":
		anim = "play"
		frame = int(e.t * 4.0) % 2
	elif e.state in ["search", "look", "investigate"] and not _is_civ(e) and e.alert > 0.3:
		anim = "search"
		frame = int(e.t * 1.2) % 2
	elif e.type == "merchant" and _is_day() and int(e.t * 0.4 + e.cyc) % 3 == 0:
		# торговец зазывает покупателей
		anim = "beckon"
		frame = int(e.t * 4.0) % 2
	else:
		anim = "breathe"
		frame = int(e.t * 5 + e.cyc * 7) % 16
	var mod := Color.WHITE
	if e.flash > 0.0:
		mod = Color(1.7, 1.7, 1.7)
	elif e.stun > 0.0:
		mod = Color(0.85, 0.85, 1.2)
	if not e.dead:
		Pix.shadow(c, e.pos + Vector2(0, -3), 22.0, 0.5)
	var lantern_back := e.type == "watch" and sin(e.face) < -0.3
	if e.type == "watch" and lantern_back and not e.dead:
		Pix.spr(c, "lantern", _lantern_pos(e) + Vector2(0, 14), 3, 0)
	# оружие: если стражник смотрит от нас, оно за телом
	var back_view: bool = String(Pix.Thief.facing(Vector2.from_angle(e.face))[0]) in ["up", "ne"]
	# копьё в дозоре стоит за плечом, чтобы древко не пересекало лицо
	var rest_spear: bool = e.type == "guard" and e.wid != "sabre" and e.armed and not e.dead and not (e.windup > 0.0 or e.swing > 0.0 or e.state == "chase")
	var behind: bool = back_view or rest_spear
	if behind:
		_draw_enemy_weapon(e, style, anim, frame)
	_spr_rig(style, e.face, anim, frame, e.pos + Vector2(0, 0 if not e.dead else 8), mod)
	if not behind:
		_draw_enemy_weapon(e, style, anim, frame)
	elif rest_spear and not back_view:
		Pix.fist(c, _hand(style, anim, frame, e.face, e.pos), Rig.STYLES[style]["skin"])
	if e.type == "watch":
		if e.dead:
			Pix.spr(c, "lantern", e.pos + Vector2(30, 4), 3, 1)
		elif not lantern_back:
			Pix.spr(c, "lantern", _lantern_pos(e) + Vector2(0, 14), 3, 0)


func _draw_enemy_weapon(e: Enemy, style: String, anim: String, frame: int) -> void:
	if e.dead or not e.armed:
		return
	var c := world
	var hand := _hand(style, anim, frame, e.face, e.pos)
	var skin: Color = Rig.STYLES[style]["skin"]
	var dir := Vector2.from_angle(e.face)
	if e.windup > 0.0:
		var ad := e.atk_dir
		var tele := e.windup
		var maxw := 0.7 if e.type == "archer" else 0.5
		var a := clampf(1.0 - tele / maxw, 0.0, 1.0)
		var ln: float = {"guard": 140.0, "watch": 122.0, "archer": 460.0, "shield": 110.0}.get(e.type, 120.0)
		c.draw_line(e.pos, e.pos + ad * ln, Color(1, 0.2, 0.2, 0.15 + a * 0.5), 3.0 + a * 4.0)
		dir = ad
	# в бою оружие наготове, в дозоре опущено
	var fight := e.windup > 0.0 or e.swing > 0.0 or e.state == "chase"
	var face := dir.angle()
	var sx := 1.0 if cos(face) >= -0.01 else -1.0
	var swing_k := 1.0 - e.swing / 0.3
	if e.type == "shield":
		# щит впереди (сбит пинком — опущен), булава в руке
		var ma := _side_ang(face, 0.85)
		if e.windup > 0.0:
			ma = face - 1.6 * sx
		elif e.swing > 0.0:
			ma = face + (-1.6 + 2.2 * swing_k) * sx
		Pix.held(c, "mace", hand, ma, skin)
		var sp := e.pos + dir * (20.0 if e.brk_t <= 0.0 else 8.0) + Vector2(0, -30 if e.brk_t <= 0.0 else -10)
		if sin(e.face) < -0.3:
			sp.y -= 4.0
		Pix.spr(c, "shield", sp + Vector2(0, 18), 3, 0, false, Color(0.8, 0.8, 0.8) if e.brk_t > 0.0 else Color.WHITE)
	elif e.type == "guard" and e.wid != "sabre":
		if fight:
			var ext := 0.0
			if e.swing > 0.0:
				ext = sin(swing_k * PI) * 40.0
			elif e.windup > 0.0:
				ext = -14.0
			Pix.held(c, "spear", hand, face, skin, maxf(0.0, 11.0 - ext / 3.0))
		else:
			# копьё стоймя, остриём вверх
			Pix.held(c, "spear", hand, -PI / 2.0 + 0.17 * sx, skin, 6.0)
	elif e.type == "watch" or e.wid == "sabre":
		# сабля: в замахе отведена назад, в ударе проходит дугой
		var sa := _side_ang(face, 0.75)
		if e.windup > 0.0:
			sa = face - 2.0 * sx
		elif e.swing > 0.0:
			sa = face + (-2.0 + 2.8 * swing_k) * sx
		Pix.held(c, "sword", hand, sa, skin)
	else:
		# лук: целится по выстрелу, в дозоре держит стоймя
		Pix.held(c, "bow", hand + (dir * 4.0 if fight else Vector2(sx * 9.0, 0.0)), face if fight else _side_ang(face, 0.0), skin)

func _draw_proj(p: Dictionary) -> void:
	var pos: Vector2 = p["pos"]
	var dir: Vector2 = p["vel"].normalized()
	if p["kind"] == "stone":
		world.draw_circle(pos, 5.0, Color("8a8478"))
		world.draw_circle(pos + Vector2(-1, -1), 2.5, Color("b0a898"))
		return
	if p["kind"] == "knife":
		world.draw_line(pos - dir * 8.0, pos + dir * 8.0, Color("e6eef6"), 3.0)
		world.draw_rect(Rect2(pos.x - 2, pos.y - 2, 4, 4), Color("ffffff"))
	else:
		var col := Color("d8c8a0") if p["own"] == "hero" else Color("ffb08a")
		world.draw_line(pos - dir * 18.0, pos + dir * 6.0, col, 3.0)
		world.draw_rect(Rect2(pos.x - 3, pos.y - 3, 6, 6), Color("f2f6fa"))


func _draw_pick() -> void:
	var pk: Dictionary = hero.pick
	var bp: Vector2 = hero.pos + Vector2(-90, -135)
	world.draw_rect(Rect2(bp.x - 6, bp.y - 6, 192, 46), Color(0, 0, 0, 0.78))
	world.draw_rect(Rect2(bp.x, bp.y + 14, 180, 14), Color("2a2438"))
	var zone: float = pk["zone"]
	world.draw_rect(Rect2(bp.x + 180.0 * (zone - 0.075), bp.y + 14, 180.0 * 0.15, 14), Color("49b36a"))
	var mx: float = bp.x + 180.0 * float(pk["pos"])
	world.draw_rect(Rect2(mx - 2, bp.y + 9, 5, 24), Color("ffe08a") if pk["flash"] <= 0.0 else Color("ffffff"))
	for i in int(pk["pins"]):
		var col := Color("f4d03f") if i < int(pk["cur"]) else Color("5a5470")
		world.draw_rect(Rect2(bp.x + i * 22, bp.y - 2, 16, 8), col)
	world.draw_string(ThemeDB.fallback_font, Vector2(bp.x, bp.y + 38), "E — когда метка в зелёном", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))


# ---------- интерфейс ----------

func draw_hud(c: CanvasItem) -> void:
	if mode == "play" and streets.place != "street":
		streets.draw_inside(self,c)
		return
	var f := ThemeDB.fallback_font
	if bell_flash > 0.0:
		# колокол: экран вспыхивает тревожным красно-золотым
		var bf := bell_flash * (0.6 + 0.4 * sin(time * 30.0))
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.9, 0.35, 0.15, 0.22 * bf))
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(1.0, 0.7, 0.3, 0.6 * bf), false, 10.0)
	if mode == "name":
		_draw_name(c)
		return
	if mode == "diff":
		_draw_diff(c)
		return
	if mode == "lair":
		_draw_lair_hud(c)
		tutor.draw(self, c)
		_draw_sleep(c)
		if scene != null:
			_draw_scene(c)
		return
	for k in hero.max_hp:
		Pix.spr_center(c, "heart" if k < hero.hp else "heart0", Vector2(42 + k * 24, 37), 2)
	c.draw_rect(Rect2(30, 66, 190, 40), Color(0, 0, 0, 0.6))
	Pix.spr_center(c, "coin", Vector2(52, 86), 3)
	c.draw_string(f, Vector2(72, 94), "%d" % hero.coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4d03f"))
	c.draw_string(f, Vector2(130, 94), "банк %d" % bank, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.55))
	if air.strength>0.05 and not air.shelter and not clean_shot:
		c.draw_string(f,Vector2(946,40),air.NAMES[air.kind],HORIZONTAL_ALIGNMENT_RIGHT,127,15,Color("d9edf9"))
	var dtx: Dictionary = DTEXT[DISTRICTS[district]]
	if hero.key:
		var kw := f.get_string_size(dtx["hud"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		c.draw_rect(Rect2(30, 112, maxf(190.0, kw + 28.0), 34), Color(0, 0, 0, 0.6))
		c.draw_string(f, Vector2(44, 136), dtx["hud"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe08a"))
	# район и трофеи забега
	var dname: String = "%s  %d/%d" % [dtx["name"], district + 1, 2] if district < 2 else String(dtx["name"])
	c.draw_string(f, Vector2(0, 40), dname, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 18, Color("e8d2a0"))
	if trophies > 0:
		c.draw_string(f, Vector2(0, 64), "Ключ Базара: +%d при сдаче" % trophies, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 14, Color(1, 0.9, 0.5, 0.7))
	# часы: солнце или луна, время суток
	var cy := 86.0 if trophies > 0 else 64.0
	var ctext: String = (("%s, паломники" if lvl.key == "shahizinda" else "%s, ярмарка") if _is_day() else "%s") % ("%s %s" % [_phase_name(), _clock_text()])
	# значок стоит левее надписи, какой бы длины она ни была
	_draw_sun_icon(c, Vector2(1250.0 - f.get_string_size(ctext, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x - 28.0, cy - 6))
	c.draw_string(f, Vector2(0, cy), ctext, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 15, Color("ffe08a"))
	if _is_day():
		if wanted:
			c.draw_string(f, Vector2(0, 108 if trophies > 0 else 86), "Тебя ищут!", HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 18, Color("ff6a5a"))
	# заставка района
	if title_t > 0.0 and mode == "play":
		var ta := clampf(title_t, 0.0, 1.0) * clampf((3.2 - title_t) * 3.0, 0.0, 1.0)
		c.draw_rect(Rect2(0, 220, 1280, 120), Color(0, 0, 0, 0.55 * ta))
		c.draw_rect(Rect2(0, 220, 1280, 3), Color(0.9, 0.7, 0.13, 0.8 * ta))
		c.draw_rect(Rect2(0, 337, 1280, 3), Color(0.11, 0.69, 0.77, 0.8 * ta))
		c.draw_string(f, Vector2(0, 286), String(dtx["name"]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 52, Color(0.95, 0.76, 0.19, ta))
		c.draw_string(f, Vector2(0, 322), dtx["sub"], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 22, Color(1, 1, 1, 0.85 * ta))
	# оружие
	var wd := _weapon_def()
	c.draw_rect(Rect2(1000, 640, 250, 64), Color(0, 0, 0, 0.65))
	Pix.weapon(c, String(wd["spr"]), Vector2(1020, 664), -0.3, 4)
	c.draw_string(f, Vector2(1090, 662), String(wd["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.9))
	if _stolen_active():
		var mxd: int = int(hero.weapon.get("max", wd["max"]))
		var dd: int = int(hero.weapon["dur"])
		c.draw_rect(Rect2(1090, 672, 110, 8), Color("2a2438"))
		c.draw_rect(Rect2(1090, 672, 110.0 * float(dd) / float(mxd), 8), Color("e8a23a") if dd > 3 else Color("e0453a"))
	elif _blade_active():
		c.draw_string(f, Vector2(1090, 684), "вязь прочитана, не ломается", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("7ee0d0"))
	else:
		c.draw_string(f, Vector2(1090, 684), ("своё, не ломается" if kit != "sling" else "камни не кончаются") if hero.weapon == null else "Q — достать %s" % String(WEAPONS[hero.weapon["id"]]["name"]).to_lower(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.5))
	c.draw_string(f, Vector2(1210, 664), "ножей %d" % hero.knives, HORIZONTAL_ALIGNMENT_RIGHT, -1, 13, Color("cfe8ff"))
	# клинки с вязью при себе: прочитанные достаются на Q, непрочитанные держат чары
	var by := 632.0
	for b in hero.blades:
		if b == hero.blade_on and _blade_active():
			continue
		var known := _blade_known(b)
		c.draw_rect(Rect2(1000, by - 22, 250, 26), Color(0, 0, 0, 0.6))
		Pix.weapon(c, WEAPONS[b]["spr"], Vector2(1008, by - 9), 0.0, 2)
		var bt: String = ("Q — " if known else "чары: ") + String(WEAPONS[b]["name"]).to_lower()
		var bc := Color("7ee0d0") if known else (Color("ff9a7a") if lock_msg_t > 0.0 and int(time * 6.0) % 2 == 0 else Color(1, 1, 1, 0.55))
		c.draw_string(f, Vector2(1062, by - 4), bt, HORIZONTAL_ALIGNMENT_LEFT, 186.0, 12, bc)
		by -= 30.0
	# краденое в мешке: красная метка — торговец узнает (клеймо)
	if not hero.bag.is_empty():
		var bw := 30.0 + 34.0 * hero.bag.size()
		c.draw_rect(Rect2(226, 66, bw, 40), Color(0, 0, 0, 0.6))
		for k in hero.bag.size():
			var gid: String = hero.bag[k]["id"]
			Pix.spr(c, GOODS[gid]["spr"], Vector2(250 + k * 34, 102), 2)
			if GOODS[gid].has("mark"):
				c.draw_rect(Rect2(260 + k * 34, 84, 5, 5), Color("e0453a"))
	# укрытие и толпа
	var hs := ""
	if hero.hide != null and hero.hide["phase"] == "inside":
		hs = {"barrel": "В бочке: ноги затекают", "tree": "На тутовнике: видны маршруты стражи, руки затекают"}.get(hero.hide["kind"], "Под водой: воздух кончается") + ".   E — вылезти"
	elif hero.crowd:
		hs = "В хлопке: стража не видит, пока не подойдёт вплотную" if hero.field else "В толпе: стража тебя не различает"
	elif hero.cover_t > 0.0:
		hs = "Под чапаном: стража не видит, пока не наступит (%d с)   C — встать" % int(ceil(hero.cover_t))
	elif _wearing("uniform") and not hero.burned:
		hs = "В форме стражника: не подходи к страже близко"
	if hs != "":
		var hw := f.get_string_size(hs, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		c.draw_rect(Rect2(640 - hw / 2.0 - 12, 76, hw + 24, 30), Color(0, 0, 0, 0.6))
		c.draw_string(f, Vector2(0, 98), hs, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 18, Color("cfe8ff"))
	if blade_card_t > 0.0 and blade_card != "":
		_draw_blade_card(c)
	# заметность: свет и шум
	var light := _light_at(hero.pos)
	c.draw_rect(Rect2(30, 636, 210, 68), Color(0, 0, 0, 0.6))
	streets.food(c,Vector2(43,652),hunger,hero.sick_t>0,2,time)
	c.draw_string(f, Vector2(40, 678), "Свет", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
	c.draw_rect(Rect2(90, 668, 140, 8), Color("2a2438"))
	c.draw_rect(Rect2(90, 668, 140.0 * light, 8), Color("f4d03f"))
	c.draw_string(f, Vector2(40, 697), "Шум", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
	c.draw_rect(Rect2(90, 688, 140, 8), Color("2a2438"))
	c.draw_rect(Rect2(90, 688, 140.0 * clampf(noise_vis, 0.0, 1.0), 8), Color("e8704a"))
	# тревога
	var chasing := 0
	for e: Enemy in enemies:
		if not e.dead and e.state == "chase":
			chasing += 1
	if chasing > 0:
		c.draw_string(f, Vector2(0, 40), "ПОГОНЯ", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 26, Color("ff5a4a"))
	# сообщения
	var y := 560.0
	for m in msgs:
		var a := clampf(m["t"], 0.0, 1.0)
		c.draw_string(f, Vector2(0, y), m["text"], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color(1, 1, 1, a))
		y += 26.0
	tutor.draw(self, c)
	if hint_t > 0.0 and mode == "play" and tutor.current(self) == "":
		var a2 := clampf(hint_t, 0.0, 1.0)
		var lines := ["WASD идти   Shift красться (тише и незаметнее)   Пробел перекат", "ЛКМ удар   ПКМ нож   V пинок   E украсть, взломать, взять   R заново", "Удар в спину по ничего не подозревающему стражнику убивает тихо."]
		if _is_day():
			lines = ["WASD идти   Пробел перекат   ЛКМ удар   ПКМ нож   R заново", "У прилавка: E торговать (1-3 выбор, E купить, T сбить цену)   F украсть", "Кради, пока торговец отвернулся. Стража хватает только того, кого заметили на краже."]
		var yy := 150.0
		for l in lines:
			c.draw_string(f, Vector2(0, yy), l, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 18, Color(1, 1, 1, 0.8 * a2))
			yy += 24.0
	if mode == "play" and hero.trade == null and hero.pick == null and hero.sell == null and not clean_shot:
		streets.street_hud(self,c)
	if hero.trade != null and mode == "play":
		_draw_trade(c)
	if mode == "dead":
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.3, 0, 0, clampf(mode_t * 0.5, 0.0, 0.55)))
		if mode_t > 1.0:
			c.draw_string(f, Vector2(0, 330), "Тебя поймали", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 44, Color("ff8a7a"))
			c.draw_string(f, Vector2(0, 372), "Несданная добыча потеряна. В тайнике осталось %d." % bank, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 22, Color(1, 1, 1, 0.9))
			c.draw_string(f, Vector2(0, 410), "E — вернуться в логово", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color(1, 1, 1, 0.7))
	if mode == "win":
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, clampf(mode_t * 0.6, 0.0, 0.75)))
		if mode_t > 0.8:
			var wdt: Dictionary = DTEXT[win_info.get("district", "bazaar")]
			if win_info.get("escaped", false):
				c.draw_string(f, Vector2(0, 250), "Ты ушёл подземным ходом", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 42, Color("f4d03f"))
				c.draw_string(f, Vector2(0, 310), "Сдано в тайник: %d   %s" % [int(win_info["coins"]) + int(win_info["key"]), wdt["left"]], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 24, Color(1, 1, 1, 0.95))
			else:
				var wt: String = {"registan": "Ты ушёл с астролябией Улугбека!", "mahalla": "Ты ушёл с податями махалли!", "shahizinda": "Ты ушёл с серебром Зулмат-бека!", "palace": "Перстень Зулмат-бека у тебя!"}.get(win_info.get("district", ""), "Ты ушёл с добычей!")
				c.draw_string(f, Vector2(0, 250), wt, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 42, Color("f4d03f"))
				var parts := "Добыча: %d" % win_info["coins"]
				if int(win_info["key"]) > 0:
					parts += "   Ключ: +%d" % win_info["key"]
				parts += "   %s: +%d" % [wdt["goal"], win_info.get("goal", 0)]
				c.draw_string(f, Vector2(0, 310), parts, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 24, Color(1, 1, 1, 0.95))
			if win_info["bonus"] > 0:
				c.draw_string(f, Vector2(0, 345), "Бонус за тихое прохождение: +%d" % win_info["bonus"], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 24, Color("7ee0ff"))
			c.draw_string(f, Vector2(0, 392), "В логове теперь %d монет" % win_info["bank"], HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 22, Color(1, 1, 1, 0.9))
			c.draw_string(f, Vector2(0, 430), "E — в логово", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color(1, 1, 1, 0.7))


# снимки в интересные моменты (для проверки внешнего вида)
func _event_shots() -> void:
	var ev := ""
	if hero.pick != null:
		ev = "pick"
	elif hero.steal != null:
		ev = "steal"
	elif hero.atk_t > 0.0 and hero.atk_hit == false:
		ev = "attack"
	elif mode == "win" and mode_t > 1.2:
		ev = "win"
	else:
		for e: Enemy in enemies:
			if not e.dead and e.state == "chase":
				ev = "chase"
			elif not e.dead and e.state == "suspicious" and not shot_seen.has("suspicious"):
				ev = "suspicious"
	if ev != "" and not shot_seen.has(ev):
		shot_seen[ev] = true
		get_viewport().get_texture().get_image().save_png("%s/ev_%s.png" % [shotdir, ev])
		print("EVSHOT ", ev)


# ---------- логово вора между забегами ----------

func _bake_lair() -> void:
	var im := Pix.bake_room("lair", 12, 6, 4, 0.34)
	lair_tex = Pix.texture(im)
	lair_torches = []
	for t: Vector2 in Pix.last_torches:
		lair_torches.append(LAIR_O + Vector2(t.x + 1.0, 15.0) * 3.0)


func _enter_lair() -> void:
	var came := mode
	mode = "lair"
	mode_t = 0.0
	lair_sel = 0
	streets.walk_again(self)
	streets.board = false
	streets.home = Vector2(372, 455)
	msgs = []
	floaters = []
	shake = 0.0
	if came == "win":
		_lair_say("Добыча в тайнике. Мастера ждут твоих монет.")
	elif came == "dead":
		_lair_say("Еле унёс ноги. Отлежись и снова на дело.")
	else:
		_lair_say("Здесь стража тебя не найдёт. Загляни к мастерам или иди на дело.")
	if scribe_news != "":
		_lair_say(scribe_news)
		scribe_news = ""
	if bank_overflow > 0 and came == "win":
		_lair_say("Тайник полон: %d монет не влезло. Поставь сундук в комнате трофеев (Tab — дом)." % bank_overflow)
		bank_overflow = 0
	if came == "dead":
		# схватили: стража отводит вора в зиндан
		heat += 1
		var jd: int = int(DIFFS[difficulty]["jail"])
		var lost := int(float(bank) * float(DIFFS[difficulty]["bank_loss"]))
		bank -= lost
		_to_jail(jd, "Стража схватила вора и бросила в зиндан на %s.%s" % ["день" if jd == 1 else _days(jd), (" Из тайника растащили %d монет." % lost) if lost > 0 else ""])
	elif came == "win" and not scn and randf() < _inspect_chance():
		_start_inspect()
	_story_check()


func _lair_say(text: String) -> void:
	lair_msg = text
	lair_msg_t = 4.0


# строки меню логова: улучшения, писец, выйти ночью, выйти днём
func _lair_rows() -> Array:
	var rows := []
	for i in UPGRADES.size() + 4:
		rows.append(Rect2(744, 124 + i * 47, 504, 44))
	return rows


func _update_lair(dt: float, key_enter: bool) -> void:
	if scene != null:
		_update_scene()
		return
	hero.t += dt
	sleep_t = maxf(0.0, sleep_t - dt)
	clock = fposmod(clock + dt, CYCLE)
	lair_msg_t -= dt
	_garden_sync()
	if jail != null:
		_update_jail()
		return
	if inspect != null:
		_update_inspect()
		return
	if streets.lair(self,dt):
		return
	if inp["tab"]:
		lair_tab = {"masters": "home", "home": "stash", "stash": "garden", "garden": "pen", "pen": "arms", "arms": "masters"}[lair_tab]
	if lair_tab == "home":
		_update_home()
		return
	if lair_tab == "stash":
		_update_stash()
		return
	if lair_tab == "garden":
		_update_garden()
		return
	if lair_tab == "pen":
		_update_pen()
		return
	if lair_tab == "arms":
		_update_arms()
		return
	var n := UPGRADES.size() + 4
	if _jp(KEY_W) or _jp(KEY_UP):
		lair_sel = (lair_sel - 1 + n) % n
	if _jp(KEY_S) or _jp(KEY_DOWN):
		lair_sel = (lair_sel + 1) % n
	var mp := get_viewport().get_mouse_position()
	var lmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var click := lmb and not lmb_prev
	lmb_prev = lmb
	var on_row := false
	var rows := _lair_rows()
	if mp.distance_to(bot.get("mouse", mp)) > 0.5 or click:
		for i in rows.size():
			if rows[i].has_point(mp):
				lair_sel = i
				on_row = true
	bot["mouse"] = mp
	if lair_sel == UPGRADES.size() + 2 and (_jp(KEY_A) or _jp(KEY_D) or _jp(KEY_LEFT) or _jp(KEY_RIGHT)):
		var dl := _dests()
		dest = dl[(dl.find(dest) + 1) % dl.size()]
		_save()
		_lair_say("Куда идти: %s." % DEST_NAMES[dest])
	if inp["interact"] or key_enter or (click and on_row):
		_lair_activate()
	elif inp["roll"]:
		daytime = _clock_is_day()
		_new_run()


const DEST_NAMES := {"bazaar": "Базар, потом Регистан", "mahalla": "Махалля на окраине", "shahizinda": "Шахи-Зинда, город мёртвых", "palace": "Дворец эмира"}


# куда можно выйти из логова: новые места открывает сюжет
func _dests() -> Array:
	var dl := ["bazaar", "mahalla"]
	if "shahizinda" in DISTRICTS and _story_seen("seal"):
		dl.append("shahizinda")
	if "palace" in DISTRICTS and _story_seen("palace"):
		dl.append("palace")
	if not (dest in dl):
		dest = "bazaar"
	return dl


func _lair_activate() -> void:
	var u := UPGRADES.size()
	if lair_sel == u:
		_scribe()
	elif lair_sel == u + 1:
		_lair_meal()
	elif lair_sel == u + 2:
		daytime = _clock_is_day()
		_new_run()
	elif lair_sel > u + 2:
		_sleep()
	else:
		_buy(UPGRADES[lair_sel]["id"])


func _lair_lights() -> void:
	var arr := PackedVector4Array()
	var i := 0
	for tp: Vector2 in lair_torches:
		var fl := 0.9 + 0.1 * sin(time * 9.0 + float(i) * 2.1) + 0.05 * sin(time * 23.0 + float(i))
		arr.append(Vector4(tp.x, tp.y + 12.0, 330.0, 1.0 * fl))
		i += 1
	var fl2 := 0.92 + 0.08 * sin(time * 7.0)
	arr.append(Vector4(540.0, 300.0, 230.0, 0.75 * fl2))
	arr.append(Vector4(236.0, 360.0, 150.0 + 10.0 * _coin_tier(), 0.35 + 0.08 * _coin_tier()))
	arr.append(Vector4(372.0, 430.0, 150.0, 0.42))
	var n := arr.size()
	while arr.size() < 24:
		arr.append(Vector4(0, 0, 1, 0))
	light_mat.set_shader_parameter("lights", arr)
	light_mat.set_shader_parameter("light_count", n)


func _coin_tier() -> int:
	if bank <= 0:
		return -1
	if bank < 80:
		return 0
	if bank < 200:
		return 1
	if bank < 450:
		return 2
	return 3


func _draw_lair() -> void:
	var c := world
	if jail != null:
		_draw_jail_room(c)
		return
	var sz := Vector2(lair_tex.get_width(), lair_tex.get_height()) * 3.0
	c.draw_texture_rect(lair_tex, Rect2(LAIR_O, sz), false)
	for tp: Vector2 in lair_torches:
		Pix.spr(c, "flame", tp, 3, int(time * 6.0 + tp.x) % 2)
		for k in 2:
			var ph := fmod(time * 0.9 + float(k) * 0.5 + tp.x * 0.01, 1.0)
			c.draw_rect(Rect2(tp.x + sin(ph * 6.0 + float(k)) * 8.0, tp.y - 20.0 - ph * 50.0, 3, 3), Color(1, 0.6, 0.2, 1.0 - ph))
	# оружие на стене: то, что вор уже уносил с базара
	Pix.weapon(c, "bow", Vector2(138, 212), 0.0, 3)
	Pix.weapon(c, "sword", Vector2(586, 236), -PI / 2.0 + 0.55, 3)
	Pix.weapon(c, "mace", Vector2(648, 236), -PI / 2.0 - 0.55, 3)
	# клинки с вязью на стене: прочитанные светятся бирюзой
	var bk := 0
	for b in BLADES.keys():
		if blades_own.has(b):
			var bpos := Vector2(318 + bk * 54, 250)
			if _blade_known(b):
				c.draw_circle(bpos + Vector2(4, -26), 26.0, Color(0.45, 1.0, 0.9, 0.08 + 0.04 * sin(time * 3.0 + float(bk))))
			Pix.weapon(c, WEAPONS[b]["spr"], bpos, -PI / 2.0 + 0.12, 3)
			bk += 1
	# дальний ряд
	for pr in [["barrel", Vector2(112, 300)], ["barrel", Vector2(146, 294)], ["sack", Vector2(122, 330)]]:
		Pix.shadow(c, pr[1] + Vector2(0, -3), 22.0, 0.4)
		Pix.spr(c, pr[0], pr[1], 3)
	# стол с чаем и подушками
	Pix.shadow(c, Vector2(540, 347), 40.0, 0.45)
	Pix.spr(c, "table", Vector2(540, 350), 3)
	Pix.spr(c, "cushion", Vector2(486, 404), 3)
	Pix.spr(c, "cushion", Vector2(596, 404), 3)
	# тайник: сундук и горка монет
	Pix.shadow(c, Vector2(200, 377), 28.0, 0.45)
	Pix.spr(c, "chest", Vector2(200, 380), 3)
	var tier := _coin_tier()
	if tier >= 0:
		Pix.shadow(c, Vector2(262, 391), 20.0 + tier * 6.0, 0.35)
		Pix.spr(c, "coinpile", Vector2(262, 394), 3, tier)
		for k in mini(tier + 1, 3):
			Pix.spr(c, "coin", Vector2(230 + k * 52, 412 - (k % 2) * 6), 3)
		var kk := 0.5 + 0.5 * sin(time * 4.0)
		var sp := Vector2(256 + sin(time * 1.7) * 10.0, 352 - tier * 8)
		c.draw_rect(Rect2(sp.x - 3, sp.y - 3, 6, 6), Color(1, 0.9, 0.4, 0.6 * kk))
		c.draw_rect(Rect2(sp.x - 9, sp.y - 1, 18, 2), Color(1, 0.9, 0.4, 0.35 * kk))
		c.draw_rect(Rect2(sp.x - 1, sp.y - 9, 2, 18), Color(1, 0.9, 0.4, 0.35 * kk))
	# ближний ряд
	for pr in [["crate", Vector2(110, 528)], ["urn", Vector2(632, 526)], ["sack", Vector2(600, 528)]]:
		Pix.shadow(c, pr[1] + Vector2(0, -3), 22.0, 0.4)
		Pix.spr(c, pr[0], pr[1], 3)
	_draw_lair_furniture(c)
	# курпача: стёганые одеяла, на них спит вор
	Pix.shadow(c, Vector2(150, 455), 40.0, 0.35)
	Pix.spr(c, "kurpacha", Vector2(150, 458), 3)
	# писец Мирзо-домла у стола: перо, чернильница, свиток (если есть что читать — пишет)
	Pix.shadow(c, Vector2(640, 407), 22.0, 0.5)
	var writing := _scribe_blade() != "" and int(blades_own[_scribe_blade()]["days"]) > 0
	Pix.spr(c, "rig:elder:right:%s" % ("steal" if writing else "idle"), Vector2(640, 410), 3, int(hero.t * (5.0 if writing else 2.0)) % (4 if writing else 2), true)
	Pix.spr(c, "keyscroll", Vector2(596, 362), 2)
	# вор
	streets.draw_home(self,c)


func _draw_lair_hud(c: CanvasItem) -> void:
	if jail != null:
		_draw_jail_panel(c)
		return
	var f := ThemeDB.fallback_font
	var gold := Color("f4d03f")
	c.draw_string(f, Vector2(40, 72), "Логово вора", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, gold)
	c.draw_string(f, Vector2(42, 108), "Подвал под старой чайханой у базара Сиаб", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.7))
	_draw_sun_icon(c, Vector2(560, 60))
	c.draw_string(f, Vector2(584, 66), "день %d, %s" % [day_n, _clock_text()], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.75))
	# тайник
	c.draw_rect(Rect2(36, 600, 672, 54), Color(0, 0, 0, 0.55))
	Pix.spr_center(c, "coin", Vector2(62, 627), 4)
	c.draw_string(f, Vector2(88, 637), "В тайнике: %d / %d" % [bank, _bank_cap()], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, gold)
	c.draw_string(f, Vector2(36, 635), "Забегов: %d" % runs, HORIZONTAL_ALIGNMENT_RIGHT, 656.0, 16, Color(1, 1, 1, 0.55))
	if lair_msg_t > 0.0:
		c.draw_string(f, Vector2(36, 682), lair_msg, HORIZONTAL_ALIGNMENT_LEFT, 680.0, 18, Color(1, 0.95, 0.8, clampf(lair_msg_t, 0.0, 1.0)))
	if scene == null and inspect == null:
		streets.home_hud(self,c)
		if streets.walking or streets.board:
			return
	c.draw_string(f, Vector2(36, 708), "W/S выбор   E действие   Tab — вкладки   Esc — ходить   Пробел выйти (%s)   P — %s" % [_phase_name(), "вдвоём" if coop else "один"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.5))
	if lair_tab == "home":
		_draw_home_panel(c)
	elif lair_tab == "stash":
		_draw_stash_panel(c)
	elif lair_tab == "garden":
		_draw_garden_panel(c)
	elif lair_tab == "pen":
		_draw_pen_panel(c)
	elif lair_tab == "arms":
		_draw_arms_panel(c)
	if inspect != null:
		_draw_inspect(c)
		return
	if lair_tab != "masters":
		return
	# мастера и улучшения
	c.draw_rect(Rect2(734, 70, 524, 640), Color(0.05, 0.03, 0.06, 0.82))
	c.draw_rect(Rect2(734, 70, 524, 640), Color("a06a3a"), false, 2.0)
	c.draw_rect(Rect2(734, 70, 524, 6), Color("1f6f78"))
	c.draw_string(f, Vector2(754, 116), "Мастера Самарканда", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e8d2a0"))
	c.draw_string(f, Vector2(734, 116), "Tab — дом", HORIZONTAL_ALIGNMENT_RIGHT, 504.0, 14, Color(1, 1, 1, 0.5))
	var rows := _lair_rows()
	for i in rows.size():
		var r: Rect2 = rows[i]
		var sel := i == lair_sel
		if sel:
			c.draw_rect(r, Color(1, 0.85, 0.4, 0.12))
			c.draw_rect(r, gold, false, 2.0)
		var u0 := UPGRADES.size()
		if i < u0:
			var u: Dictionary = UPGRADES[i]
			var lv := _up(u["id"])
			var cost := _up_cost(u["id"])
			Pix.spr_center(c, "ic_" + String(u["id"]), Vector2(r.position.x + 32, r.position.y + 25), 3)
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 23), u["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.95))
			var nmax: int = u["costs"].size()
			for k in nmax:
				var pc := gold if k < lv else Color("3a3048")
				c.draw_rect(Rect2(r.position.x + 62 + k * 20, r.position.y + 33, 15, 7), pc)
			if cost < 0:
				c.draw_string(f, Vector2(r.position.x, r.position.y + 32), "МАКС", HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 18, Color("7ee0a0"))
			else:
				var cc := gold if bank >= cost else Color("c07060")
				c.draw_string(f, Vector2(r.position.x, r.position.y + 33), "%d" % cost, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 22, cc)
				var tw := f.get_string_size("%d" % cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
				Pix.spr_center(c, "coin", Vector2(r.position.x + r.size.x - 32 - tw, r.position.y + 25), 3)
		elif i == u0:
			# писец: читает надписи на клинках
			Pix.spr_center(c, "ic_scribe", Vector2(r.position.x + 32, r.position.y + 25), 3)
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 21), "Писец Мирзо-домла", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.95))
			var sb := _scribe_blade()
			var sub := "Все надписи прочитаны" if not blades_own.is_empty() else "Принеси клинок с вязью"
			var price := -1
			if sb != "":
				var days := int(blades_own[sb]["days"])
				if days < 0:
					sub = "Прочесть: %s" % BLADES[sb]["name"].to_lower()
					price = SCRIBE_COST
				else:
					sub = "Читает: ещё %s. E — ждать день" % _days(days)
					price = SCRIBE_WAIT
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 38), sub, HORIZONTAL_ALIGNMENT_LEFT, 330.0, 14, Color("7ee0d0") if sb != "" else Color(1, 1, 1, 0.55))
			if price > 0:
				var cc2 := gold if bank >= price else Color("c07060")
				c.draw_string(f, Vector2(r.position.x, r.position.y + 33), "%d" % price, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 22, cc2)
				var tw2 := f.get_string_size("%d" % price, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
				Pix.spr_center(c, "coin", Vector2(r.position.x + r.size.x - 32 - tw2, r.position.y + 25), 3)
		elif i == u0 + 1:
			# дастархан: поесть перед делом
			Pix.spr_center(c, "plov", Vector2(r.position.x + 32, r.position.y + 24), 2)
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 21), "Дастархан: плов с чаем", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.95))
			streets.food(c,r.position+Vector2(67,34),hunger,false,1,time)
			c.draw_string(f, Vector2(r.position.x + 190, r.position.y + 38), "сытость %d" % int(hunger), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.55))
			var cc3 := gold if bank >= _meal_cost() else Color("c07060")
			c.draw_string(f, Vector2(r.position.x, r.position.y + 33), "%d" % _meal_cost(), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 22, cc3)
			var tw3 := f.get_string_size("%d" % _meal_cost(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			Pix.spr_center(c, "coin", Vector2(r.position.x + r.size.x - 32 - tw3, r.position.y + 25), 3)
		elif i == u0 + 2:
			_draw_sun_icon(c, Vector2(r.position.x + 30, r.position.y + 24))
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 21), "Выйти на дело: %s, %s" % ["ночь" if dest != "bazaar" else _phase_name(), _clock_text()], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe9a0"))
			var dsub := "Ярмарка: торговцы, толпа, много глаз" if _clock_is_day() else "Тьма и стража. Базар, потом Регистан"
			if dest != "bazaar":
				dsub = DEST_NAMES[dest]
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 38), dsub + ("   A/D — куда" if sel else ""), HORIZONTAL_ALIGNMENT_LEFT, 420.0, 15, Color(1, 1, 1, 0.6))
		else:
			Pix.spr_center(c, "kurpacha", Vector2(r.position.x + 32, r.position.y + 24), 2)
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 21), "Курпача: проспать %s" % ("до вечера" if _clock_is_day() else "до утра"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe9a0"))
			c.draw_string(f, Vector2(r.position.x + 62, r.position.y + 38), "Пропускает день или ночь, просыпаешься голоднее", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.6))
	# описание выбранного
	var dy: float = rows[rows.size() - 1].end.y + 2.0
	var u1 := UPGRADES.size()
	if lair_sel < u1:
		var su: Dictionary = UPGRADES[lair_sel]
		c.draw_string(f, Vector2(754, dy + 18), su["who"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
		c.draw_multiline_string(f, Vector2(754, dy + 40), su["desc"], HORIZONTAL_ALIGNMENT_LEFT, 486.0, 16, -1, Color(1, 1, 1, 0.85))
	elif lair_sel == u1:
		var sb2 := _scribe_blade()
		if sb2 != "":
			var bd: Dictionary = BLADES[sb2]
			c.draw_rect(Rect2(752, dy + 6, 170, 70), Color(0.1, 0.08, 0.06, 0.9))
			_draw_vyaz(c, Vector2(912, dy + 48), 148, 30, int(bd["seed"]), Color("e8c060"), 2.5, bd["script"] == "fa")
			c.draw_string(f, Vector2(934, dy + 22), "%s, чары" % _cap(SCRIPTS[bd["script"]]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
			c.draw_multiline_string(f, Vector2(934, dy + 42), "Писец берёт %d и читает %s. День ожидания — %d монет. Свиток-ключ из медресе прочтёт сразу." % [SCRIBE_COST, _days(SCRIBE_DAYS), SCRIBE_WAIT], HORIZONTAL_ALIGNMENT_LEFT, 306.0, 14, -1, Color(1, 1, 1, 0.85))
		else:
			c.draw_string(f, Vector2(754, dy + 18), "Старый писец из медресе", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
			c.draw_multiline_string(f, Vector2(754, dy + 40), "Читает арабскую и персидскую вязь на редких клинках. Пока надпись не прочитана, чары не пускают клинок в бой. Такие клинки лежат в сундуках Базара и Регистана.", HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.85))
	elif lair_sel == u1 + 1:
		c.draw_string(f, Vector2(754, dy + 18), "Сытость %d из 100" % int(hunger), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
		c.draw_multiline_string(f, Vector2(754, dy + 40), "Голод растёт за забег. Голодный вор урчит животом, на нуле слабеет, ходит медленнее и падает в обморок. В забеге ешь с прилавков: плов насыщает сильно, самса быстро, лепёшка дёшево.", HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.85))
	elif lair_sel > u1 + 2:
		c.draw_string(f, Vector2(754, dy + 18), "День %d, %s, %s" % [day_n, _phase_name(), _clock_text()], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
		c.draw_multiline_string(f, Vector2(754, dy + 40), "Сутки идут 20 минут: 10 минут день, 7 ночь, полторы минуты рассвет и закат. Сон до утра считается за день у писца. Проснёшься голоднее на 20.", HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.85))
	elif _clock_is_day():
		c.draw_string(f, Vector2(754, dy + 18), "День на Базаре, ночь в Регистане", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
		c.draw_multiline_string(f, Vector2(754, dy + 40), "Ярмарка: покупай и торгуйся у прилавков или кради, пока торговец отвернулся. Заметят — крик и стража. Берёшь из тайника кошелёк до 60 монет. Сядет солнце — стража станет строже.", HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.85))
	else:
		c.draw_string(f, Vector2(754, dy + 18), "Ночь на Базаре и в Регистане", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
		c.draw_multiline_string(f, Vector2(754, dy + 40), "Ключ Базара открывает путь в Регистан, где ждёт астролябия Улугбека. Добыча твоя, только когда унёс её в логово: через люк в любом районе или через ворота Тилля-Кори с астролябией.", HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.85))


func _draw_sleep(c: CanvasItem) -> void:
	if sleep_t <= 0.0:
		return
	var a := clampf(minf(sleep_t, 1.6 - sleep_t) * 3.0, 0.0, 1.0)
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.06, 0.92 * a))
	c.draw_string(ThemeDB.fallback_font, Vector2(0, 370), "z  z  z", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 40, Color(0.8, 0.9, 1.0, a))


# ---------- день на базаре: торговцы, прохожие, торговля, кража с прилавка ----------
# Днём (daytime и район Базар) вор для стражи прохожий. Тревогу поднимает только то, что видели:
# кража, взлом или драка. Торговец у прилавка то смотрит на покупателей, то отворачивается
# (раскладывает товар); красть надо в эти мгновения. Заметил: кричит, стража бежит;
# если стражи рядом нет, торговец сам догоняет и вырывает товар.

const DAY_DISTRICTS := ["bazaar", "shahizinda"]


func _is_day() -> bool:
	return daytime and DISTRICTS[district] in DAY_DISTRICTS and _clock_is_day()


func _is_civ(e: Enemy) -> bool:
	return e.type == "merchant" or e.type == "citizen"


# вор сейчас делает что-то, за что хватают: тянет товар, обчищает карман, взламывает, бьёт
func _crime_now() -> bool:
	var h := hero
	return h.steal != null or h.pick != null or h.atk_t > 0.0


func _trade_stall(tx: float, ty: float, d: Dictionary) -> void:
	# часть еды несвежая (ночью на прилавке пролежала дольше): над ней вьются мухи
	var bad := []
	for gid in d["goods"]:
		if GOODS[gid]["kind"] == "food" and randf() < (0.15 if _is_day() else 0.35):
			bad.append(gid)
	_prop("stall", tx, ty, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "trade", {"label": d["name"], "def": d, "goods": (d["goods"] as Array).duplicate(), "disc": {}, "m": null, "time": 0.0, "spoiled": bad})


func _civ(type: String, style: String, pos: Vector2) -> Enemy:
	var e := Enemy.new()
	e.type = type
	e.style = style
	e.pos = pos
	e.hp = 3 if type == "merchant" else 2
	e.armed = false
	e.wid = "dagger"
	e.state = "watch" if type == "merchant" else "idle"
	enemies.append(e)
	return e


# торговцы встают сбоку от своих прилавков, днём по рынку бродят прохожие
func _merchants_bazaar() -> void:
	for p in props:
		if p["kind"] != "trade":
			continue
		var d: Dictionary = p["def"]
		var m := _civ("merchant", d["style"], p["pos"] + Vector2(60, 8))
		m.home = m.pos
		m.home_face = (p["pos"] + Vector2(0, 40) - m.pos).angle()
		m.face = m.home_face
		m.nm = d["name"]
		m.stall = p
		m.doze = not _is_day()
		m.cyc = randf_range(1.0, 4.0)
		p["m"] = m
	if not _is_day():
		return
	_bahshi()
	var n := 0
	var tries := 0
	while n < 9 and tries < 200:
		tries += 1
		var t := _civ_spot()
		if t.x < 0.0:
			continue
		var c := _civ("citizen", ["citizen", "citizen2", "citizen_w", "elder"][n % 4], t)
		c.cyc = randf_range(0.5, 3.0)
		c.face = randf() * TAU
		n += 1


# где днём бродят прохожие: рыночная площадь Базара, улица и площадь у ворот Шахи-Зинды
const CIV_AREAS := {"bazaar": [Rect2i(23, 23, 24, 15)], "shahizinda": [Rect2i(28, 8, 8, 21), Rect2i(25, 37, 14, 5)]}


func _civ_spot() -> Vector2:
	var areas: Array = CIV_AREAS.get(lvl.key, CIV_AREAS["bazaar"])
	for k in 40:
		var ar: Rect2i = areas[randi() % areas.size()]
		var t := Vector2i(randi_range(ar.position.x, ar.end.x - 1), randi_range(ar.position.y, ar.end.y - 1))
		if lvl.is_floor(t.x, t.y) and not lvl.astar.is_point_solid(t):
			var w := lvl.center_of(t)
			if w.distance_to(hero.pos) > 3.0 * TS:
				return w
	return Vector2(-1, -1)


# крик «Вор!»: стража в радиусе бежит к вору; сколько стражников откликнулось
func _alarm(pos: Vector2, tiles: float) -> int:
	var n := 0
	for g: Enemy in enemies:
		if g.dead or _is_civ(g):
			continue
		if g.pos.distance_to(pos) < tiles * TS:
			if g.state != "chase":
				g.stun = 0.0
				_set_chase(g)
			n += 1
	if _is_day():
		wanted = true
		wanted_t = 12.0
	return n


func _update_merchant(e: Enemy, dt: float) -> void:
	e.cyc -= dt
	e.refuse_t = maxf(0.0, e.refuse_t - dt)
	e.wary_t = maxf(0.0, e.wary_t - dt)
	e.anim = ""
	var h := hero
	var own: bool = h.steal != null and h.steal.get("m") == e
	match e.state:
		"watch":
			var want := e.home_face
			if not h.dead and not _hero_hidden() and h.pos.distance_to(e.pos) < 260.0:
				want = (h.pos - e.pos).angle()
			e.face = lerp_angle(e.face, want, minf(1.0, dt * 6.0))
			# дневной торговец замечает и чужие кражи вокруг
			if not e.doze and not own:
				if _vision(e) > 0.0 and _crime_now():
					e.notice += dt * 2.0
					if e.notice >= 1.0:
						_merchant_alarm(e, "Вор! Держи вора!")
						return
				else:
					e.notice = maxf(0.0, e.notice - dt * 0.6)
			# подошёл покупатель: торговец отвлекается на него и отворачивается от прилавка
			var cu = e.customer
			if cu != null and not cu.dead and cu.state == "shop" and e.refuse_t <= 0.0:
				e.state = "busy"
				e.cyc = minf(cu.cyc, 2.0 if e.wary_t > 0.0 else 99.0)
			elif e.cyc <= 0.0 and e.refuse_t <= 0.0:
				e.state = "busy"
				e.busy_face = -PI / 2.0 + randf_range(-0.35, 0.35)
				var k := 0.5 if e.wary_t > 0.0 else 1.0
				e.cyc = (randf_range(3.0, 5.0) if e.doze else randf_range(1.2, 2.2)) * k
		"busy":
			# отвернулся: говорит с покупателем, раскладывает товар (ночью дремлет)
			var cb = e.customer
			if cb != null and not cb.dead and cb.state == "shop":
				e.busy_face = (cb.pos - e.pos).angle()
			e.face = lerp_angle(e.face, e.busy_face, minf(1.0, dt * 6.0))
			e.anim = "doze" if e.doze else "steal"
			if not own:
				e.notice = maxf(0.0, e.notice - dt)
			if e.cyc <= 0.0:
				e.state = "watch"
				var k2 := 1.8 if e.wary_t > 0.0 else 1.0
				e.cyc = (randf_range(2.0, 3.5) if e.doze else randf_range(4.0, 7.0)) * k2
				if e.missing:
					e.missing = false
					# обернулся, а товара нет: вор рядом и на виду — значит, он
					if not h.dead and h.pos.distance_to(e.pos) < 300.0 and _los(e.pos, h.pos):
						_merchant_alarm(e, "Это мой товар! Вор!")
						return
					_float("Где мой товар?..", e.pos + Vector2(-40, -100), Color("ffd08a"))
					e.wary_t = 25.0
		"shout":
			e.anim = "alert"
			e.face = lerp_angle(e.face, (h.pos - e.pos).angle(), minf(1.0, dt * 8.0))
			if e.cyc <= 0.0:
				if e.alerted_n == 0 and not h.dead:
					# стражи рядом нет: сам отнимет своё
					e.state = "grab"
					e.grab_t = 7.0
					e.unseen = 0.0
					e.tug = 0.0
					_float("Отдай!", e.pos + Vector2(-20, -100), Color("ff6a5a"))
				else:
					e.state = "home"
		"grab":
			e.grab_t -= dt
			var d := h.pos.distance_to(e.pos)
			if _los(e.pos, h.pos) and not _hero_hidden():
				e.unseen = 0.0
			else:
				e.unseen += dt
			if h.dead or e.grab_t <= 0.0 or e.unseen > 2.5 or e.pos.distance_to(e.home) > 11.0 * TS:
				e.state = "home"
				e.tug = 0.0
				_float("Ну, погоди у меня!", e.pos + Vector2(-50, -100), Color("ffd08a"))
				return
			if d < 42.0 and not _hero_hidden():
				e.tug += dt
				e.anim = "steal"
				e.face = (h.pos - e.pos).angle()
				if e.tug >= 0.9:
					_merchant_reclaim(e)
			else:
				e.tug = maxf(0.0, e.tug - dt * 2.0)
				_follow(e, h.pos, 175.0, dt)
		"home":
			if _follow(e, e.home, 120.0, dt):
				e.state = "watch"
				e.cyc = 3.0


func _merchant_alarm(e: Enemy, line: String) -> void:
	if e == null or e.dead or e.state in ["shout", "grab"]:
		return
	_sfx("shout", e.pos, 1.0, 0.1)
	var h := hero
	if h.steal != null and h.steal.get("m") == e:
		h.steal = null
	h.trade = null
	h.sell = null
	e.state = "shout"
	e.cyc = 0.8
	e.jump = 0.45
	_drop_customer(e)
	e.notice = 0.0
	e.wary_t = 40.0
	e.mood = minf(e.mood, 0.2)
	stat["caught"] += 1
	_float(line, e.pos + Vector2(-60, -110), Color("ff6a5a"))
	_say("%s кричит: «%s»" % [e.nm, line], 3.0)
	shake = maxf(shake, 0.2)
	e.alerted_n = _alarm(h.pos, 12.0)
	_noise(e.pos, 6.0)


# торговец догнал вора и вырвал своё (или взял плату за обиду)
func _merchant_reclaim(e: Enemy) -> void:
	var h := hero
	var c = h.carry
	e.tug = 0.0
	e.state = "home"
	e.wary_t = 40.0
	e.mood = 0.0
	e.refuse_t = 30.0
	if c != null and c["m"] == e:
		var g: Dictionary = GOODS[c["id"]]
		match g["kind"]:
			"weapon":
				if h.weapon != null and h.weapon["id"] == g["wid"]:
					h.weapon = null
			"armor":
				h.max_hp = maxi(1, h.max_hp - 1)
				h.hp = mini(h.hp, h.max_hp)
			"valuable":
				var bi := -1
				for k in h.bag.size():
					if h.bag[k]["id"] == c["id"]:
						bi = k
				if bi >= 0:
					h.bag.remove_at(bi)
				else:
					h.coins = maxi(0, h.coins - int(g["value"]))
			"food":
				h.coins = maxi(0, h.coins - int(g["price"]))
		e.stall["goods"].append(c["id"])
		h.carry = null
		_float("Отнял: %s" % g["name"], e.pos + Vector2(-50, -100), Color("ff9a7a"))
		_say("%s вырвал у тебя: %s." % [e.nm, String(g["name"]).to_lower()], 3.0)
	else:
		var fine := mini(h.coins, 15)
		h.coins -= fine
		_float("-%d" % fine, h.pos + Vector2(0, -90), Color("ff9a7a"))
		_say("%s взял с тебя %d монет за обиду." % [e.nm, fine], 3.0)


func _hurt_civ(e: Enemy, dmg: int, dir: Vector2, stun: float) -> void:
	e.hp -= dmg
	e.flash = 0.18
	e.kb = dir * 260.0
	e.stun = maxf(stun, 1.0)
	e.tug = 0.0
	_noise(e.pos, 4.0)
	if e.hp <= 0:
		_kill_enemy(e, false)
		_float("Без чувств", e.pos + Vector2(-30, -80), Color("ffd0d0"))
		return
	_float("-%d" % dmg, e.pos + Vector2(0, -80), Color("ffd0d0"))
	if e.type == "merchant":
		# не отдаст без боя
		if e.state != "grab":
			e.state = "grab"
			e.grab_t = 8.0
			e.unseen = 0.0
			e.alerted_n = _alarm(hero.pos, 8.0)
	else:
		e.state = "flee"
		e.cyc = 3.0


func _update_citizen(e: Enemy, dt: float) -> void:
	e.cyc -= dt
	e.shout_cd = maxf(0.0, e.shout_cd - dt)
	e.anim = ""
	var h := hero
	match e.state:
		"walk":
			var arrived := _follow(e, e.target, 58.0, dt)
			if arrived and e.shop != null:
				var sm: Enemy = e.shop["m"]
				if sm != null and not sm.dead and sm.customer == null and sm.state in ["watch", "busy"]:
					# встал рядом с торговцем и торгуется с ним
					e.state = "shop"
					e.cyc = randf_range(3.5, 6.5)
					sm.customer = e
				else:
					e.shop = null
					e.state = "idle"
					e.cyc = 1.0
			elif arrived or e.cyc <= 0.0:
				e.shop = null
				e.state = "idle"
				e.cyc = randf_range(1.5, 4.5)
		"idle":
			if e.cyc <= 0.0:
				var sp := _pick_shop()
				var ls := _listen_slot() if bahshi != null and not bahshi.dead and bahshi.state == "perform" else Vector2(-1, -1)
				if ls.x >= 0.0 and randf() < 0.3:
					# пошёл послушать бахши
					e.state = "listen"
					e.home = ls
					e.cyc = randf_range(25.0, 50.0)
				elif not sp.is_empty() and randf() < 0.55:
					e.shop = sp
					e.target = sp["pos"] + Vector2(112, 26)
					e.state = "walk"
					e.cyc = 16.0
				else:
					var t := _civ_spot()
					if t.x >= 0.0:
						e.target = t
						e.state = "walk"
						e.cyc = 14.0
		"perform":
			# бахши играет на дутаре и поёт дастан
			e.anim = "steal"
			e.face = PI / 2.0
		"listen":
			if bahshi == null or bahshi.dead or bahshi.state != "perform" or e.cyc <= 0.0:
				e.state = "idle"
				e.cyc = randf_range(1.0, 3.0)
			elif e.pos.distance_to(e.home) > 8.0 and not _follow(e, e.home, 58.0, dt):
				pass
			else:
				e.face = lerp_angle(e.face, (bahshi.pos - e.pos).angle() + sin(e.t * 0.4 + e.home.x) * 0.25, minf(1.0, dt * 3.0))
		"shop":
			var shm: Enemy = e.shop["m"]
			e.face = (shm.pos - e.pos).angle()
			if e.cyc <= 0.0 or shm.dead or not (shm.state in ["watch", "busy"]):
				if shm.customer == e:
					shm.customer = null
				e.shop = null
				e.state = "idle"
				e.cyc = randf_range(1.0, 3.0)
		"flee":
			if e.shop != null:
				if e.shop["m"].customer == e:
					e.shop["m"].customer = null
				e.shop = null
			var away := (e.pos - h.pos).normalized()
			var np := _slide(e.pos, away * 130.0 * dt, 13.0)
			e.moving = e.pos.distance_to(np) > 0.05
			e.pos = np
			e.face = away.angle()
			if e.cyc <= 0.0:
				e.state = "idle"
				e.cyc = 1.0
	# свидетель: видит кражу или драку и зовёт стражу (покупатель занят торгом и не смотрит)
	if e.state in ["flee", "shop"] or h.dead:
		return
	if _vision(e) > 0.0 and _crime_now():
		e.notice += dt * 1.5
		if e.notice >= 1.0 and e.shout_cd <= 0.0:
			e.notice = 0.0
			e.shout_cd = 8.0
			e.jump = 0.45
			_float("Вор!", e.pos + Vector2(-20, -100), Color("ff6a5a"))
			_say("Прохожий кричит: «Вор! Стража!»", 2.5)
			stat["caught"] += 1
			var own_m = h.steal.get("m") if h.steal != null else null
			_alarm(h.pos, 10.0)
			if own_m != null:
				_merchant_alarm(own_m, "Вор! Держи вора!")
			e.state = "flee"
			e.cyc = 2.5
	else:
		e.notice = maxf(0.0, e.notice - dt * 0.5)


# прилавок, к которому прохожий может подойти за покупкой (у торговца сейчас нет покупателя)
func _pick_shop() -> Dictionary:
	var free := []
	for p in props:
		if p["kind"] == "trade" and p["m"] != null:
			var m: Enemy = p["m"]
			if not m.dead and m.customer == null and m.state in ["watch", "busy"]:
				var taken := false
				for o: Enemy in enemies:
					if o.type == "citizen" and o.shop == p:
						taken = true
				if not taken:
					free.append(p)
	if free.is_empty():
		return {}
	return free[randi() % free.size()]


func _drop_customer(m: Enemy) -> void:
	var cu = m.customer
	m.customer = null
	if cu != null and not cu.dead:
		cu.shop = null
		cu.state = "flee"
		cu.cyc = 2.0


# ---------- торговля ----------

func _good_price(p: Dictionary, gi: int) -> int:
	var id: String = p["goods"][gi]
	var disc := float(p["disc"].get(id, 0.0))
	return maxi(1, int(round(float(GOODS[id]["price"]) * (1.0 - disc))))


func _open_trade(p: Dictionary) -> void:
	var m: Enemy = p["m"]
	if m == null or m.dead:
		return
	if m.refuse_t > 0.0:
		_say("%s отворачивается: «Иди своей дорогой, не продам.»" % m.nm, 2.5)
		return
	var empty := (p["goods"] as Array).is_empty()
	if empty and _sell_list().is_empty():
		_say("Прилавок пуст.", 2.0)
		return
	hero.trade = {"p": p, "sel": 0, "tab": "sell" if empty else "buy", "ssel": 0}
	hero.face = (p["pos"] - hero.pos).angle()
	# хозяин поворачивается к покупателю
	if m.state == "busy":
		m.state = "watch"
		m.cyc = randf_range(1.5, 3.0)
	_say("%s: «%s»" % [m.nm, ["Ассалому алейкум! Заходи, смотри!", "Лучший товар в Самарканде!", "Для тебя хорошая цена, брат!"][randi() % 3]], 2.5)


func _update_trade() -> void:
	var tr: Dictionary = hero.trade
	var p: Dictionary = tr["p"]
	var m: Enemy = p["m"]
	var gl: Array = p["goods"]
	var sl := _sell_list()
	if m == null or m.dead or m.state in ["shout", "grab", "home"] or (gl.is_empty() and sl.is_empty() and hero.sell == null) or hero.pos.distance_to(p["pos"]) > 160.0:
		hero.trade = null
		hero.sell = null
		return
	var num: int = inp["num"]
	# торговец узнал вещь и ждёт ответа: 1-3 оправдание, 4 передумать
	if hero.sell != null:
		if num >= 1 and num <= EXCUSES.size() + 1:
			_excuse(num - 1)
		return
	if inp["tab"]:
		tr["tab"] = "sell" if tr.get("tab", "buy") == "buy" else "buy"
		tr["ssel"] = 0
	if tr.get("tab", "buy") == "sell":
		if sl.is_empty():
			if inp["interact"]:
				_say("Продавать нечего.", 1.5)
			return
		tr["ssel"] = clampi(int(tr.get("ssel", 0)), 0, sl.size() - 1)
		if num >= 1 and num <= sl.size():
			tr["ssel"] = num - 1
		if inp["interact"]:
			_sell_item(m, sl[int(tr["ssel"])])
		return
	if gl.is_empty():
		return
	tr["sel"] = clampi(int(tr["sel"]), 0, gl.size() - 1)
	if num >= 1 and num <= gl.size():
		tr["sel"] = num - 1
	if inp["interact"]:
		_trade_buy()
	elif inp["haggle"]:
		_haggle(m, int(tr["sel"]))
	elif inp["steal2"]:
		_start_stall_theft(p, int(tr["sel"]))


func _trade_buy() -> bool:
	if hero.trade == null:
		return false
	var tr: Dictionary = hero.trade
	var p: Dictionary = tr["p"]
	var m: Enemy = p["m"]
	var gi: int = tr["sel"]
	if m.refuse_t > 0.0:
		_say("%s: «Не продам, уходи.»" % m.nm, 2.0)
		return false
	var id: String = p["goods"][gi]
	var price := _good_price(p, gi)
	if hero.coins < price:
		_say("Не хватает монет: нужно %d, у тебя %d." % [price, hero.coins], 2.5)
		return false
	hero.coins -= price
	(p["goods"] as Array).remove_at(gi)
	p["disc"].erase(id)
	m.mood = minf(1.0, m.mood + 0.15)
	stat["bought"] += 1
	_apply_good(id, false, m)
	_say("%s: «Носи на здоровье!»  Куплено: %s за %d." % [m.nm, GOODS[id]["name"], price], 3.0)
	if (p["goods"] as Array).is_empty() and _sell_list().is_empty():
		hero.trade = null
	return true


# торг: сбить цену на 15% (до 30%). Не вышло — торговец обижается; обиделся совсем — не продаёт
func _haggle(m: Enemy, gi: int, roll: float = -1.0) -> bool:
	var p: Dictionary = m.stall
	if gi < 0 or gi >= (p["goods"] as Array).size():
		return false
	var id: String = p["goods"][gi]
	var disc := float(p["disc"].get(id, 0.0))
	if disc >= 0.3:
		_say("%s: «Дешевле только даром отдать. Не уступлю.»" % m.nm, 2.5)
		return false
	if roll < 0.0:
		roll = randf()
	if roll < 0.2 + 0.5 * m.mood:
		p["disc"][id] = disc + 0.15
		m.mood = maxf(0.0, m.mood - 0.1)
		_say("%s: «Эх, себе в убыток! Бери за %d.»" % [m.nm, _good_price(p, gi)], 2.5)
		return true
	m.mood -= 0.4
	if m.mood <= 0.0:
		m.mood = 0.0
		m.refuse_t = 25.0
		m.wary_t = 30.0
		hero.trade = null
		_say("%s: «Ты меня обидел! Уходи, ничего не продам.»" % m.nm, 3.0)
	else:
		_say("%s: «Смеёшься? Это честная цена!»" % m.nm, 2.5)
	return false


# что даёт товар: оружие в руки, кольчуга +1 сердце, еда лечит, ценности идут в добычу
func _apply_good(id: String, stolen: bool, m: Enemy) -> void:
	var h := hero
	var g: Dictionary = GOODS[id]
	match g["kind"]:
		"weapon":
			var nm: String = m.nm if m != null else ""
			_give_weapon(g["wid"], int(WEAPONS[g["wid"]]["max"]), ("stall:" if stolen else "bought:") + nm)
		"armor":
			h.max_hp += 1
			h.hp += 1
			_float("Кольчуга: +1 сердце", h.pos + Vector2(-40, -90), Color("cfe8ff"))
		"food":
			var bad := false
			if m != null and m.stall != null and id in m.stall.get("spoiled", []):
				bad = true
				(m.stall["spoiled"] as Array).erase(id)
			_eat(id, bad)
		"valuable":
			stat["loot"] += 1
			if stolen:
				# краденое в мешок: сдашь в логово или продашь, если не узнают
				h.bag.append({"id": id, "from": m.nm if m != null else ""})
				_float("В мешке: %s" % g["name"], h.pos + Vector2(-50, -90), Color("f4d03f"))
			else:
				h.coins += int(g["value"])
				_float("+%d" % int(g["value"]), h.pos + Vector2(0, -90), Color("f4d03f"))
	if stolen:
		h.carry = {"id": id, "m": m}
		stat["stolen"] += 1


# ---------- кража с прилавка ----------

# дорогая вещь тянется дольше: лепёшка меньше секунды, кольчуга почти две с половиной
func _steal_time(id: String) -> float:
	return (0.6 + float(GOODS[id]["price"]) / 30.0) * _steal_k()


func _start_stall_theft(p: Dictionary, gi: int) -> void:
	var gl: Array = p["goods"]
	if gl.is_empty():
		_say("Красть нечего: прилавок пуст.", 2.0)
		return
	gi = clampi(gi, 0, gl.size() - 1)
	var id: String = gl[gi]
	var tt := _steal_time(id)
	hero.trade = null
	hero.steal = {"kind": "stall", "obj": p, "m": p["m"], "id": id, "t": tt, "total": tt, "notice": 0.0}
	hero.face = (p["pos"] - hero.pos).angle()


func _update_stall_theft(dt: float) -> void:
	var h := hero
	var s: Dictionary = h.steal
	var p: Dictionary = s["obj"]
	var m = s["m"]
	if not (s["id"] in p["goods"]):
		h.steal = null
		return
	# торговец смотрит в твою сторону — растёт «заметил»; отвернулся или дремлет — тянешь спокойно
	var watching := false
	if m != null and not m.dead and m.stun <= 0.0 and m.state == "watch":
		var to: Vector2 = h.pos - m.pos
		watching = to.length() < 320.0 and _angle_diff(m.face, to.angle()) < 1.15 and _los(m.pos, h.pos)
	if watching:
		# в длинных рукавах чапана руку с товаром не видно
		s["notice"] += dt * (3.4 if m.wary_t > 0.0 else 2.4) * (0.6 if _wearing("chapan") else 1.0)
	else:
		s["notice"] = maxf(0.0, float(s["notice"]) - dt * 0.8)
	if m != null:
		m.notice = s["notice"]
	if s["notice"] >= 1.0:
		_merchant_alarm(m, "Вор! Держи вора!")
		return
	if s["t"] <= 0.0:
		h.steal = null
		(p["goods"] as Array).erase(s["id"])
		_apply_good(s["id"], true, m)
		if m != null:
			m.notice = 0.0
			if not m.dead and m.state == "busy":
				m.missing = true
		_noise(h.pos, 1.0, true)


# ---------- рисование горожан и прилавка ----------

func _draw_civ_mark(e: Enemy) -> void:
	var f := ThemeDB.fallback_font
	var p := e.pos + Vector2(0, -92)
	if e.state in ["shout", "grab"] or (e.type == "citizen" and e.jump > 0.0):
		world.draw_rect(Rect2(p.x - 5, p.y - 14, 12, 28), Color("14101c"))
		world.draw_rect(Rect2(p.x - 3, p.y - 12, 8, 17), Color("ff4a3a"))
		world.draw_rect(Rect2(p.x - 3, p.y + 8, 8, 8), Color("ff4a3a"))
	elif e.notice > 0.05:
		var fill := clampf(e.notice, 0.0, 1.0)
		world.draw_string(f, p + Vector2(-8, 10), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0, 0, 0, 0.8))
		world.draw_string(f, p + Vector2(-9, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.8 - 0.5 * fill, 0.2, 1.0))
	elif e.state == "perform":
		# дутар в руках и ноты над бахши
		var db := e.pos + Vector2(8, -30)
		world.draw_line(db, db + Vector2(26, -30), Color("5a3a1c"), 3.0)
		world.draw_set_transform(db, -0.6, Vector2(1.0, 0.7))
		world.draw_circle(Vector2.ZERO, 9.0, Color("8a5a2e"))
		world.draw_circle(Vector2(-1, -1), 6.0, Color("a8723a"))
		world.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for k in 3:
			var ph := fmod(time * 0.7 + float(k) * 0.33, 1.0)
			var np := e.pos + Vector2(18.0 + sin(ph * 5.0 + float(k)) * 12.0, -70.0 - ph * 50.0)
			var nc := Color(1.0, 0.9, 0.55, 1.0 - ph)
			world.draw_circle(np, 3.5, nc)
			world.draw_line(np + Vector2(3, 0), np + Vector2(3, -12), nc, 2.0)
			world.draw_line(np + Vector2(3, -12), np + Vector2(9, -9), nc, 2.0)
	elif e.type == "merchant" and e.state == "busy":
		var txt := "z z" if e.doze else ". . ."
		world.draw_string(f, p + Vector2(-12, 6 - 3.0 * sin(e.t * 3.0)), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.8, 0.95, 1.0, 0.8))
	# имя торговца, когда вор рядом
	if (e.type == "merchant" or e.state == "perform") and hero.pos.distance_to(e.pos) < 230.0:
		var w := f.get_string_size(e.nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		world.draw_rect(Rect2(e.pos.x - w / 2.0 - 4, e.pos.y + 6, w + 8, 18), Color(0, 0, 0, 0.55))
		world.draw_string(f, Vector2(e.pos.x - w / 2.0, e.pos.y + 20), e.nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e8d2a0"))


# что вор держит в руках: краденая ценность или взятое оружие
func _draw_hero_hold() -> void:
	var h := hero
	if h.atk_t > 0.0 or h.steal != null or h.pick != null:
		return
	var hand := _hand(hero_look[0], hero_look[1], hero_look[2], h.face, h.pos)
	if h.carry != null and GOODS[h.carry["id"]]["kind"] == "valuable":
		Pix.spr(world, GOODS[h.carry["id"]]["spr"], hand + Vector2(0, 10), 2)
	elif _blade_active() or (_stolen_active() and h.weapon["id"] != "bow"):
		var wd := _weapon_def()
		var wspr := String(wd["spr"])
		var rest := 0.75
		if wspr == "spear":
			rest = -1.45
		elif wspr in ["mace", "axe"]:
			rest = 0.9
		Pix.held(world, wspr, hand, _side_ang(h.face, rest), Color("e6a16c"), 6.0 if wspr == "spear" else -1.0)


func _draw_trade(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var tr: Dictionary = hero.trade
	var p: Dictionary = tr["p"]
	var m: Enemy = p["m"]
	var gl: Array = p["goods"]
	var tab: String = tr.get("tab", "buy")
	var sl := _sell_list()
	var rows: int = gl.size() if tab == "buy" else sl.size()
	if hero.sell != null:
		rows = EXCUSES.size() + 2
	var r := Rect2(724, 128, 530, 132 + 34 * maxi(rows, 1))
	c.draw_rect(r, Color(0.05, 0.03, 0.06, 0.9))
	c.draw_rect(r, Color("a06a3a"), false, 2.0)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color("1f6f78"))
	c.draw_string(f, r.position + Vector2(16, 34), m.nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("e8d2a0"))
	var stt := "смотрит на тебя"
	var sc := Color("ffb08a")
	if m.state == "busy":
		stt = "дремлет" if m.doze else ("занят покупателем" if m.customer != null else "отвернулся")
		sc = Color("7ee0a0")
	c.draw_string(f, Vector2(r.position.x, r.position.y + 34), stt, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 18, sc)
	c.draw_string(f, r.position + Vector2(16, 58), "Настроение", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6))
	c.draw_rect(Rect2(r.position.x + 110, r.position.y + 48, 120, 8), Color("2a2438"))
	c.draw_rect(Rect2(r.position.x + 110, r.position.y + 48, 120.0 * clampf(m.mood, 0.0, 1.0), 8), Color("7ee0a0") if m.mood > 0.45 else Color("e8a23a"))
	c.draw_string(f, Vector2(r.position.x, r.position.y + 58), "у тебя %d монет" % hero.coins, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 15, Color("f4d03f"))
	var y0 := r.position.y + 68
	if hero.sell != null:
		# торговец узнал вещь: что ответишь?
		var sd: Dictionary = hero.sell
		var it: Dictionary = sd["e"]
		c.draw_rect(Rect2(r.position.x + 8, y0, r.size.x - 16, 60), Color(0.5, 0.12, 0.08, 0.35))
		_draw_good_icon(c, it["id"], Vector2(r.position.x + 36, y0 + 30))
		c.draw_multiline_string(f, Vector2(r.position.x + 70, y0 + 22), "«%s»" % sd["line"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 86, 16, -1, Color("ffd8b0"))
		for k in EXCUSES.size():
			var ry := y0 + 68 + k * 34
			var ch := _excuse_chance(it, sd["why"], EXCUSES[k]["id"], m)
			c.draw_string(f, Vector2(r.position.x + 18, ry + 22), "%d" % (k + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
			c.draw_string(f, Vector2(r.position.x + 44, ry + 21), EXCUSES[k]["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.92))
			var wc := Color("7ee0a0") if ch >= 0.55 else (Color("e8c060") if ch >= 0.3 else Color("e07060"))
			c.draw_string(f, Vector2(r.position.x, ry + 21), _chance_word(ch), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 20, 14, wc)
		var ry2 := y0 + 68 + EXCUSES.size() * 34
		c.draw_string(f, Vector2(r.position.x + 18, ry2 + 22), "%d" % (EXCUSES.size() + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
		c.draw_string(f, Vector2(r.position.x + 44, ry2 + 21), "Промолчать и уйти", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.7))
		c.draw_string(f, Vector2(r.position.x + 16, r.end.y - 12), "1-3 оправдаться   4 уйти   не поверит — крик и стража", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, 14, Color(1, 1, 1, 0.6))
		return
	# вкладки
	for k in 2:
		var tn: String = ["Купить", "Продать краденое"][k]
		var on := (tab == "buy") == (k == 0)
		var tx := r.position.x + 16 + k * 120
		c.draw_string(f, Vector2(tx, y0 + 16), tn, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f4d03f") if on else Color(1, 1, 1, 0.45))
		if on:
			c.draw_rect(Rect2(tx, y0 + 20, f.get_string_size(tn, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 2), Color("f4d03f"))
	c.draw_string(f, Vector2(r.position.x, y0 + 16), "Tab — %s" % ("продать" if tab == "buy" else "купить"), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 13, Color(1, 1, 1, 0.5))
	y0 += 26
	if tab == "sell":
		if sl.is_empty():
			c.draw_string(f, Vector2(r.position.x + 18, y0 + 22), "Продавать нечего: краденого нет.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
		for i in sl.size():
			var it2: Dictionary = sl[i]
			var g2: Dictionary = GOODS[it2["id"]]
			var ry3 := y0 + i * 34
			if i == int(tr.get("ssel", 0)):
				c.draw_rect(Rect2(r.position.x + 8, ry3, r.size.x - 16, 30), Color(1, 0.85, 0.4, 0.12))
				c.draw_rect(Rect2(r.position.x + 8, ry3, r.size.x - 16, 30), Color("f4d03f"), false, 1.0)
			c.draw_string(f, Vector2(r.position.x + 18, ry3 + 22), "%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
			_draw_good_icon(c, it2["id"], Vector2(r.position.x + 58, ry3 + 15))
			c.draw_string(f, Vector2(r.position.x + 92, ry3 + 21), g2["name"] + (" (в руке)" if it2["src"] == "weapon" else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.92))
			var why := _recognize(it2, m)
			var tag: String = {"own": "с его прилавка!", "mark": "клеймо мастера", "guard": "клеймо стражи", "": "не узнает"}[why]
			c.draw_string(f, Vector2(r.position.x + 300, ry3 + 21), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e07060") if why != "" else Color("7ee0a0"))
			c.draw_string(f, Vector2(r.position.x, ry3 + 22), "%d" % _sale_price(it2), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 24, 20, Color("f4d03f"))
		c.draw_string(f, Vector2(r.position.x + 16, r.end.y - 12), "1-4 выбор   E продать   узнает вещь — спросит, откуда", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.6))
		return
	if gl.is_empty():
		c.draw_string(f, Vector2(r.position.x + 18, y0 + 22), "Прилавок пуст.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
	for i in gl.size():
		var g: Dictionary = GOODS[gl[i]]
		var ry := y0 + i * 34
		if i == int(tr["sel"]):
			c.draw_rect(Rect2(r.position.x + 8, ry, r.size.x - 16, 30), Color(1, 0.85, 0.4, 0.12))
			c.draw_rect(Rect2(r.position.x + 8, ry, r.size.x - 16, 30), Color("f4d03f"), false, 1.0)
		c.draw_string(f, Vector2(r.position.x + 18, ry + 22), "%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
		_draw_good_icon(c, gl[i], Vector2(r.position.x + 58, ry + 15))
		var what: String = {"weapon": "оружие", "armor": "+1 сердце", "food": "лечит", "valuable": "ценность"}[g["kind"]]
		c.draw_string(f, Vector2(r.position.x + 92, ry + 21), g["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.92))
		c.draw_string(f, Vector2(r.position.x + 290, ry + 21), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.5))
		var price := _good_price(p, i)
		var base := int(g["price"])
		c.draw_string(f, Vector2(r.position.x, ry + 22), "%d" % price, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 24, 20, Color("f4d03f") if hero.coins >= price else Color("c07060"))
		if price < base:
			var bx := r.position.x + r.size.x - 100
			c.draw_string(f, Vector2(bx, ry + 21), "%d" % base, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.45))
			c.draw_line(Vector2(bx - 2, ry + 15), Vector2(bx + 24, ry + 15), Color(1, 1, 1, 0.6), 1.5)
	c.draw_string(f, Vector2(r.position.x + 16, r.end.y - 12), "1-3 выбор   E купить   T сбить цену   F украсть   шаг — уйти", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.6))


# значок товара в окне: вещь спрайтом, оружие клинком (центр строки)
func _draw_good_icon(c: CanvasItem, id: String, at: Vector2) -> void:
	var g: Dictionary = GOODS[id]
	if g.get("item", false):
		Pix.spr(c, g["spr"], at + Vector2(0, 11), 2)
	else:
		Pix.weapon(c, g["spr"], at + Vector2(-20, 0), -0.25, 2)


func _trader(name: String) -> Dictionary:
	for p in props:
		if p["kind"] == "trade" and p["def"]["name"] == name:
			return p
	return {}


# снимки дневной ярмарки: --day --demo=trade|steal|caught
func _demo_fair(kind: String) -> void:
	var p := _trader("Оружейник Карим")
	if p.is_empty():
		return
	var m: Enemy = p["m"]
	hero.pos = p["pos"] + Vector2(0, 46)
	hero.face = -PI / 2.0
	cam_f = hero.pos - Vector2(640, 380)
	cam = cam_f.round()
	for e: Enemy in enemies:
		if e.type == "citizen":
			e.shout_cd = 99.0
	match kind:
		"trade":
			hero.coins = 85
			p["disc"]["axe"] = 0.15
			m.state = "watch"
			m.cyc = 99.0
			_open_trade(p)
			hero.trade["sel"] = 2
			m.cyc = 99.0
		"steal":
			# покупатель отвлёк Карима, вор тянет топор
			for e: Enemy in enemies:
				if e.type == "citizen" and e.style == "elder":
					e.pos = p["pos"] + Vector2(112, 26)
					e.shop = p
					e.state = "shop"
					e.cyc = 99.0
					m.customer = e
					break
			m.state = "busy"
			m.cyc = 99.0
			m.busy_face = 0.0
			m.face = 0.0
			_start_stall_theft(p, 2)
		"caught":
			_apply_good("sabre", true, m)
			(p["goods"] as Array).erase("sabre")
			hero.pos += Vector2(-30, 40)
			_merchant_alarm(m, "Вор! Держи вора!")
	msgs = msgs.slice(maxi(0, msgs.size() - 2))


# ---------- укрытия: бочка, фонтан, толпа ----------
# Бочка и фонтан: E рядом — вор запрыгивает или ныряет (анимация HIDE_IN), внутри стража его не видит
# и ищет там, где видела последний раз. В бочке затекают ноги, в фонтане кончается воздух (HIDE_TIME):
# потом вор вылезает сам (из бочки ковыляет, из фонтана выныривает с кашлем). E или Пробел — вылезти раньше.
# Толпа: днём стоишь или крадёшься среди двух и больше прохожих — стража не различает. Кража или удар выдают.

func _hero_hidden() -> bool:
	return (hero.hide != null and hero.hide["phase"] == "inside") or hero.crowd or hero.cover_t > 0.0


func _in_cover() -> bool:
	return hero.hide != null and hero.hide["phase"] == "inside"


func _enter_hide(p: Dictionary) -> void:
	var h := hero
	var kind: String = p["hide"]
	var spot: Vector2
	if kind == "barrel":
		spot = p["pos"] + Vector2(0, -57)
	elif kind == "tree":
		spot = p["pos"] + Vector2(0, -84)
	else:
		var w: Vector2 = p["pos"] + Vector2(0, -39)
		var d := h.pos - w
		d = Vector2(d.x, d.y * 3.0).normalized()
		spot = w + Vector2(d.x * 38.0, d.y * 11.0)
	h.hide = {"kind": kind, "p": p, "phase": "in", "t": 0.0, "left": float(HIDE_TIME[kind]), "from": h.pos, "spot": spot}
	h.steal = null
	h.trade = null
	h.sell = null
	h.crowd = false
	h.roll_t = 0.0
	h.atk_t = 0.0
	h.face = (spot - h.pos).angle()
	_noise(h.pos, {"barrel": 1.2, "tree": 1.6}.get(kind, 2.2) * _quiet_k(), true)
	_sfx({"barrel": "thud", "tree": "rustle"}.get(kind, "splash"), null, -3.0)


func _update_hide(dt: float) -> void:
	var h := hero
	var hd: Dictionary = h.hide
	hd["t"] += dt
	match hd["phase"]:
		"in":
			if hd["t"] >= HIDE_IN:
				hd["phase"] = "inside"
				hd["t"] = 0.0
				# стражник в погоне видел, как вор нырнул, и стоит рядом: вытащит
				for e: Enemy in enemies:
					if e.dead or _is_civ(e) or e.state != "chase" or e.stun > 0.0:
						continue
					if e.pos.distance_to(h.pos) < 95.0 and _los(e.pos, h.pos):
						_float("Вылезай, я видел!", e.pos + Vector2(-60, -100), Color("ff6a5a"))
						_leave_hide(false)
						return
				_say({"barrel": "Спрятался в бочке. E — вылезти.", "tree": "Залез на тутовник: сверху видно, где ходит стража. E — слезть."}.get(hd["kind"], "Нырнул в фонтан. E — вынырнуть."), 2.5)
		"inside":
			hd["left"] -= dt
			if inp["interact"] or inp["roll"]:
				_leave_hide(false)
			elif hd["left"] <= 0.0:
				_leave_hide(true)
		"out":
			if hd["t"] >= HIDE_OUT:
				h.hide = null


func _leave_hide(forced: bool) -> void:
	var h := hero
	var hd: Dictionary = h.hide
	hd["phase"] = "out"
	hd["t"] = 0.0
	if hd["kind"] == "tree":
		_noise(h.pos, 1.4 * _quiet_k(), true)
		if forced:
			h.numb_t = 2.0
			_noise(h.pos, 3.0, true)
			_float("Руки затекли!", h.pos + Vector2(-50, -100), Color("ffd08a"))
			_say("Руки затекли: вор сорвался с тутовника и с треском упал в траву.", 2.5)
	elif hd["kind"] == "barrel":
		_noise(h.pos, 1.5 * _quiet_k(), true)
		if forced:
			h.numb_t = 3.0
			_float("Ноги затекли!", h.pos + Vector2(-50, -100), Color("ffd08a"))
			_say("Ноги затекли: вор вывалился из бочки и пару секунд ковыляет.", 2.5)
	else:
		h.wet_t = 4.0
		_noise(h.pos, 2.0, true)
		if forced:
			# воздух кончился: вынырнул и кашляет на всю площадь
			_float("Кхе! Кхе!", h.pos + Vector2(-30, -100), Color("cfe8ff"))
			_say("Воздух кончился: вор вынырнул и закашлялся.", 2.5)
			_noise(h.pos, 4.0, true)


# толпа: днём вор стоит или крадётся среди двух и больше прохожих
func _update_crowd() -> void:
	var h := hero
	var was := h.crowd
	h.crowd = false
	h.field = false
	# хлопковое поле махалли: пригнувшись, вор скрыт в кустах, пока стража не подойдёт вплотную
	if lvl.key == "mahalla" and h.sneaking and not h.dead and h.hide == null and not _crime_now() and h.roll_t <= 0.0:
		var tl := lvl.tile_of(h.pos)
		if lvl.room_name_at(tl.x, tl.y) == "fields":
			var near := false
			for e: Enemy in enemies:
				if not e.dead and not _is_civ(e) and e.pos.distance_to(h.pos) < 75.0:
					near = true
			if not near:
				h.crowd = true
				h.field = true
				if not was:
					_float("В хлопке", h.pos + Vector2(-30, -100), Color("cfe8ff"))
				return
	if not _is_day() or h.dead or h.hide != null or _crime_now() or h.roll_t > 0.0:
		return
	# в тюбетейке махалли вор свой среди местных: хватит одного прохожего, можно идти
	var local := _wearing("doppi")
	if h.moving and not h.sneaking and not local:
		return
	var n := 0
	for e: Enemy in enemies:
		if e.type == "citizen" and not e.dead and e.state != "flee" and e.pos.distance_to(h.pos) < 85.0:
			n += 1
	h.crowd = n >= (1 if local else 2)
	if h.crowd and not was:
		_float("В толпе", h.pos + Vector2(-30, -100), Color("cfe8ff"))


# бахши с дутаром у фонтана: вокруг собираются слушатели, в этой толпе можно затеряться
func _bahshi() -> void:
	var bp := Vector2(39.0, 31.0) * TS
	var b := _civ("citizen", "elder", bp)
	b.state = "perform"
	b.nm = "Бахши с дутаром"
	b.face = PI / 2.0
	bahshi = b
	for k in 4:
		var slot := _listen_slot()
		var l := _civ("citizen", ["citizen", "citizen_w", "citizen2", "trader_w"][k], slot)
		l.state = "listen"
		l.home = slot
		l.cyc = randf_range(25.0, 60.0)
		l.face = (bp - slot).angle()


# свободное место среди слушателей бахши
func _listen_slot() -> Vector2:
	if bahshi == null:
		return Vector2(-1, -1)
	for a in [0.1, 0.37, 0.63, 0.9, 0.24, 0.76]:
		var sp: Vector2 = bahshi.pos + Vector2.from_angle(PI * a) * (62.0 if a in [0.1, 0.37, 0.63, 0.9] else 104.0)
		var busy := false
		for o: Enemy in enemies:
			if o.type == "citizen" and o.state == "listen" and o.home.distance_to(sp) < 10.0:
				busy = true
		if not busy:
			return sp
	return Vector2(-1, -1)


# ---------- краденое: мешок, продажа, клеймо и оправдания ----------
# Краденые ценности лежат в мешке (hero.bag): при сдаче в логово идут по цене value,
# а у прилавка их можно продать (Tab в окне торговли). Торговец узнаёт вещь, если она с его прилавка,
# на ней клеймо мастера (GOODS[...]["mark"]) или это оружие стражи. Тогда спрашивает, откуда,
# и надо выбрать оправдание (EXCUSES): у каждого свой шанс. Не поверил — зовёт стражу.

func _bag_value() -> int:
	var v := 0
	for it in hero.bag:
		v += int(GOODS[it["id"]]["value"])
	return v


func _loot_total() -> int:
	return hero.coins + _bag_value() + trophies


# что можно продать: ценности из мешка и оружие в руках (если такое продают на ярмарке)
func _sell_list() -> Array:
	var out := []
	for i in hero.bag.size():
		out.append({"src": "bag", "i": i, "id": hero.bag[i]["id"], "from": hero.bag[i]["from"]})
	var w = hero.weapon
	if w != null and GOODS.has(w["id"]):
		var s: String = w.get("src", "")
		out.append({"src": "weapon", "id": w["id"], "from": s.substr(6) if s.begins_with("stall:") else "", "guard": s == "guard", "bought": s.begins_with("bought:")})
	return out


# почему торговец узнал вещь: own (с его прилавка), mark (клеймо мастера), guard (оружие стражи), "" — не узнал
func _recognize(it: Dictionary, m: Enemy) -> String:
	if it.get("bought", false):
		return ""
	if String(it.get("from", "")) != "" and it["from"] == m.nm:
		return "own"
	if it.get("guard", false):
		return "guard"
	if GOODS[it["id"]].has("mark"):
		return "mark"
	return ""


func _sale_price(it: Dictionary) -> int:
	var g: Dictionary = GOODS[it["id"]]
	if it["src"] == "weapon" and hero.weapon != null:
		var k := clampf(float(hero.weapon["dur"]) / float(maxi(1, int(hero.weapon["max"]))), 0.2, 1.0)
		return maxi(1, int(round(float(g["price"]) * 0.6 * k)))
	return maxi(1, int(round(float(g["price"]) * 0.9)))


func _remove_sold(it: Dictionary) -> void:
	var h := hero
	if it["src"] == "bag":
		var i: int = it["i"]
		if i >= 0 and i < h.bag.size():
			h.bag.remove_at(i)
	elif h.weapon != null and h.weapon["id"] == it["id"]:
		h.weapon = null
		h.holster = false
	if h.carry != null and h.carry["id"] == it["id"]:
		h.carry = null


func _sell_item(m: Enemy, it: Dictionary) -> bool:
	var g: Dictionary = GOODS[it["id"]]
	var why := _recognize(it, m)
	if why != "":
		var line := ""
		match why:
			"own":
				line = "Постой... %s с моего прилавка! Откуда это у тебя?" % g["name"]
			"mark":
				line = "На нём %s. Откуда у тебя это?" % g["mark"]
			_:
				line = "Это оружие городской стражи, на нём клеймо арсенала. Откуда?"
		hero.sell = {"e": it, "why": why, "m": m, "line": line}
		m.state = "watch"
		m.cyc = maxf(m.cyc, 3.0)
		_say("%s: «%s»" % [m.nm, line], 3.5)
		return false
	var price := _sale_price(it)
	_remove_sold(it)
	hero.coins += price
	stat["sold"] += 1
	_say("%s: «Хорошая вещь. Беру за %d.»" % [m.nm, price], 2.5)
	return true


# шанс, что торговец поверит: зависит от того, почему он узнал вещь, от самой вещи и от его настроения
func _excuse_chance(it: Dictionary, why: String, ex: String, m: Enemy) -> float:
	var g: Dictionary = GOODS[it["id"]]
	var ch := 0.5
	match ex:
		"found":
			# «нашёл» хорошо работает, когда возвращаешь хозяину его же вещь
			ch = 0.65 if why == "own" else (0.25 if why == "guard" else 0.4)
		"grandpa":
			if why == "own":
				ch = 0.08
			elif why == "guard":
				ch = 0.15
			else:
				ch = 0.6 if g["kind"] == "valuable" else 0.45
		"bukhara":
			if why == "own":
				ch = 0.05
			elif why == "guard":
				ch = 0.1
			else:
				# самаркандское клеймо в Бухаре не купишь, а риштанский ляган или чустский нож — запросто
				ch = 0.2 if g.get("local", false) else 0.6
	ch += (m.mood - 0.5) * 0.3
	return clampf(ch, 0.05, 0.9)


func _chance_word(ch: float) -> String:
	if ch >= 0.55:
		return "скорее поверит"
	if ch >= 0.3:
		return "может поверить"
	return "вряд ли поверит"


# k: номер оправдания (0..2) или EXCUSES.size() — передумал продавать
func _excuse(k: int, roll: float = -1.0) -> bool:
	var sl: Dictionary = hero.sell
	var m: Enemy = sl["m"]
	var it: Dictionary = sl["e"]
	var g: Dictionary = GOODS[it["id"]]
	hero.sell = null
	if k >= EXCUSES.size():
		m.wary_t = 30.0
		m.mood = maxf(0.0, m.mood - 0.3)
		m.refuse_t = 20.0
		hero.trade = null
		_say("%s: «Иди-иди, пока я стражу не позвал.»" % m.nm, 2.5)
		return false
	var ex: Dictionary = EXCUSES[k]
	var ch := _excuse_chance(it, sl["why"], ex["id"], m)
	if roll < 0.0:
		roll = randf()
	if roll < ch:
		if sl["why"] == "own":
			# поверил, что нашёл: забирает своё и благодарит
			var rew := maxi(2, int(round(float(g["price"]) * 0.3)))
			_remove_sold(it)
			(m.stall["goods"] as Array).append(it["id"])
			hero.coins += rew
			_say("Ты: %s.  %s: «Вот спасибо, добрый человек! Держи %d за труды.»" % [ex["text"], m.nm, rew], 3.5)
		else:
			var price := _sale_price(it)
			_remove_sold(it)
			hero.coins += price
			_say("Ты: %s.  %s: «Ну ладно, верю. Беру за %d.»" % [ex["text"], m.nm, price], 3.5)
		stat["sold"] += 1
		m.mood = maxf(0.0, m.mood - 0.1)
		return true
	# не поверил: кричит и зовёт стражу; если стражи нет, сам отнимет вещь
	hero.carry = {"id": it["id"], "m": m}
	_say("Ты: %s" % ex["text"], 2.5)
	_merchant_alarm(m, "Врёшь! Это краденое! Стража!")
	return false


# ---------- зачарованные клинки и писец ----------

func _blade_known(id: String) -> bool:
	return String(BLADES[id]["script"]) in scripts or bool(blades_own.get(id, {}).get("read", false))


func _blade_active() -> bool:
	return hero.blade_on != "" and _blade_known(hero.blade_on)


func _find_blade(id: String) -> void:
	var h := hero
	if id in h.blades:
		return
	h.found.append(id)
	h.blades.append(id)
	blade_card = id
	blade_card_t = 7.0
	_float("Клинок с вязью!", h.pos + Vector2(-60, -110), Color("7ee0d0"))
	if _blade_known(id):
		_say("%s! Надпись тебе понятна: Q — достать клинок." % BLADES[id]["name"], 4.0)
	else:
		_say("%s. Чары держат клинок: пока надпись не прочитана, им не биться." % BLADES[id]["name"], 5.0)


# Q: украденное оружие → клинки с вязью → кинжал. Непрочитанный клинок не достаётся: чары.
func _cycle_weapon() -> void:
	var h := hero
	var opts := []
	if h.weapon != null:
		opts.append("w")
	for b in h.blades:
		opts.append(b)
	opts.append("d")
	var cur := "d"
	if h.blade_on != "":
		cur = h.blade_on
	elif h.weapon != null and not h.holster:
		cur = "w"
	var i := maxi(0, opts.find(cur))
	for k in opts.size():
		i = (i + 1) % opts.size()
		var o: String = opts[i]
		if o == "w" or o == "d" or _blade_known(o):
			break
		_say("%s: чары держат клинок, надпись не прочитана. Прочтёт писец в логове или свиток-ключ из медресе Регистана." % BLADES[o]["name"], 3.5)
		lock_msg_t = 3.5
	var pick: String = opts[i]
	if pick == cur:
		return
	match pick:
		"w":
			h.blade_on = ""
			h.holster = false
			_say("Взял %s." % String(WEAPONS[h.weapon["id"]]["name"]).to_lower(), 1.5)
		"d":
			h.blade_on = ""
			h.holster = true
			_say("Достал кинжал.", 1.5)
		_:
			h.blade_on = pick
			h.holster = true
			_say("В руке: %s." % BLADES[pick]["name"].to_lower(), 1.5)


# прошёл день (забег): писец продвигается с надписями
func _scribe_day() -> void:
	for b in blades_own.keys():
		var st: Dictionary = blades_own[b]
		if int(st["days"]) > 0:
			st["days"] = int(st["days"]) - 1
			if int(st["days"]) <= 0:
				st["days"] = 0
				st["read"] = true
				scribe_news = "Писец Мирзо-домла прочитал надпись: %s. Клинок пойдёт с тобой на дело." % BLADES[b]["name"]


func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


func _days(n: int) -> String:
	if n % 10 == 1 and n % 100 != 11:
		return "%d день" % n
	if n % 10 in [2, 3, 4] and not (n % 100 in [12, 13, 14]):
		return "%d дня" % n
	return "%d дней" % n


# клинок, над которым работает (или возьмётся) писец
func _scribe_blade() -> String:
	for b in BLADES.keys():
		if blades_own.has(b) and not _blade_known(b):
			return b
	return ""


func _scribe() -> bool:
	var b := _scribe_blade()
	if b == "":
		_lair_say("Писец Мирзо-домла: «%s»" % ("Все надписи прочитаны. Принеси новый клинок с вязью." if not blades_own.is_empty() else "Принеси клинок с надписью — прочту, что на нём."))
		return false
	var st: Dictionary = blades_own[b]
	if int(st["days"]) < 0:
		if bank < SCRIBE_COST:
			_lair_say("Писец берёт %d монет, а в тайнике %d." % [SCRIBE_COST, bank])
			return false
		bank -= SCRIBE_COST
		st["days"] = SCRIBE_DAYS
		_save()
		_lair_say("Писец взялся за надпись: %s. Ему нужно %s: сходи на дело или подожди у него." % [BLADES[b]["name"], _days(SCRIBE_DAYS)])
		return true
	if bank < SCRIBE_WAIT:
		_lair_say("Подождать день у писца стоит %d монет на еду и чай, а в тайнике %d." % [SCRIBE_WAIT, bank])
		return false
	bank -= SCRIBE_WAIT
	st["days"] = int(st["days"]) - 1
	if int(st["days"]) <= 0:
		st["days"] = 0
		st["read"] = true
		_lair_say("Прошёл день. Писец прочитал надпись: %s! Клинок пойдёт с тобой на дело." % BLADES[b]["name"])
	else:
		_lair_say("Прошёл день за чаем у писца (−%d). Осталось: %s." % [SCRIBE_WAIT, _days(int(st["days"]))])
	_save()
	return true


# ---------- рисование укрытий, клинков и вязи ----------

# спрайт человека, обрезанный по линии clip_y (всё ниже не рисуется): вор по пояс в бочке или в воде
func _spr_rig_clip(style: String, face: float, anim: String, frame: int, pos: Vector2, clip_y: float, mod: Color = Color.WHITE) -> void:
	var df := Pix.Thief.facing(Vector2.from_angle(face))
	var t := Pix.detailed("rig:%s:%s:%s" % [style, df[0], anim], frame)
	var sz := Vector2(t.get_width(), t.get_height())
	var x := roundf(pos.x - sz.x / 2.0)
	var y := roundf(pos.y - sz.y)
	var vis := floorf(clampf(clip_y - y, 0.0, sz.y))
	if vis <= 0.0:
		return
	var src := Rect2(0, 0, t.get_width(), vis)
	if df[1]:
		world.draw_texture_rect_region(t, Rect2(x, y, -sz.x, vis), src, mod)
	else:
		world.draw_texture_rect_region(t, Rect2(x, y, sz.x, vis), src, mod)


func _draw_hide_hero(p: Dictionary) -> void:
	var c := world
	var h := hero
	var hd: Dictionary = h.hide
	var spot: Vector2 = hd["spot"]
	var from: Vector2 = hd["from"]
	var barrel: bool = hd["kind"] == "barrel"
	var tree: bool = hd["kind"] == "tree"
	var phase: String = hd["phase"]
	var t: float = hd["t"]
	var deep := 92.0 if barrel else (40.0 if tree else 96.0)     # насколько опустить ноги ниже края, чтобы скрылась голова
	if phase == "inside":
		if tree:
			# вор сидит в кроне: видны голова и плечи, вокруг листва
			_spr_rig_clip(_hero_style(), PI / 2.0, "idle", 0, spot + Vector2(sin(time * 1.3) * 1.5, deep), spot.y + 6.0)
			for lf in [[-26, 2, 16], [24, 4, 15], [0, 10, 22], [-12, -2, 9], [14, -4, 9]]:
				c.draw_set_transform(spot + Vector2(lf[0], lf[1]), 0.0, Vector2(1.0, 0.7))
				c.draw_circle(Vector2.ZERO, float(lf[2]), Color("2a5a2a"))
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var frt: float = clampf(float(hd["left"]) / float(HIDE_TIME["tree"]), 0.0, 1.0)
			var tb := spot + Vector2(-32, -78)
			c.draw_rect(Rect2(tb.x - 2, tb.y - 2, 68, 12), Color(0, 0, 0, 0.7))
			c.draw_rect(Rect2(tb.x, tb.y, 64.0 * frt, 8), Color("7ee0a0") if frt >= 0.3 or int(time * 6.0) % 2 == 1 else Color("e0453a"))
			c.draw_string(ThemeDB.fallback_font, tb + Vector2(0, -6), "руки", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.75))
			return
		if barrel:
			# время от времени вор приподнимается и выглядывает из бочки
			var cyc := fmod(t, 3.2)
			var peek := clampf(minf(cyc - 1.6, 2.6 - cyc) * 5.0, 0.0, 1.0)
			if peek > 0.0:
				_spr_rig_clip(_hero_style(), PI / 2.0, "idle", 0, spot + Vector2(0, deep - 40.0 * peek), spot.y)
		else:
			# тень вора под водой, пузыри и круги на воде
			c.draw_set_transform(spot + Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
			c.draw_circle(Vector2.ZERO, 15.0, Color(0.02, 0.15, 0.25, 0.4))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for k in 4:
				var ph := fmod(time * 1.1 + float(k) * 0.25, 1.0)
				var bpos := spot + Vector2(sin(ph * 7.0 + float(k) * 1.7) * 7.0, -ph * 20.0)
				c.draw_arc(bpos, 3.0 + ph * 2.0, 0.0, TAU, 10, Color(0.9, 0.98, 1.0, 0.9 * (1.0 - ph)), 1.5)
			var rr := fmod(time * 0.8, 1.0)
			c.draw_set_transform(spot, 0.0, Vector2(1.0, 0.32))
			c.draw_arc(Vector2.ZERO, 8.0 + rr * 26.0, 0.0, TAU, 20, Color(0.85, 0.97, 1.0, 0.5 * (1.0 - rr)), 2.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# сколько ещё можно сидеть: ноги или воздух
		var frac: float = clampf(float(hd["left"]) / float(HIDE_TIME[hd["kind"]]), 0.0, 1.0)
		var bp: Vector2 = spot + Vector2(-32, -66) if barrel else p["pos"] + Vector2(-32, 16)
		c.draw_rect(Rect2(bp.x - 2, bp.y - 2, 68, 12), Color(0, 0, 0, 0.7))
		var bc := Color("e8a23a") if barrel else Color("6ac8f0")
		if frac < 0.3 and int(time * 6.0) % 2 == 0:
			bc = Color("e0453a")
		c.draw_rect(Rect2(bp.x, bp.y, 64.0 * frac, 8), bc)
		c.draw_string(ThemeDB.fallback_font, bp + Vector2(0, -6), "ноги" if barrel else "воздух", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.75))
		return
	# прыжок внутрь (in) или наружу (out): k 0 — стоит рядом, 0.55 — над укрытием, 1 — скрылся
	var k: float = clampf(t / (HIDE_IN if phase == "in" else HIDE_OUT), 0.0, 1.0)
	if phase == "out":
		k = 1.0 - k
	var anim := "sneak"
	var frame := 1
	var pos: Vector2
	if k < 0.55:
		var q := k / 0.55
		pos = from.lerp(spot, q) + Vector2(0, -sin(q * PI) * 58.0)
		frame = 2 if q < 0.5 else 3
	else:
		var q2 := (k - 0.55) / 0.45
		pos = spot + Vector2(0, q2 * deep)
		anim = "idle"
		frame = 0
	var face: float = (spot - from).angle() if phase == "in" else (from - spot).angle()
	if tree:
		# лезет по стволу, перехватывая руками
		anim = "climb"
		frame = int(time * 8.0) % 2
		face = -PI / 2.0
	if k < 0.55:
		_spr_rig(_hero_style(), face, anim, frame, pos)
	else:
		_spr_rig_clip(_hero_style(), face, anim, frame, pos, spot.y)
	if tree and k > 0.5:
		# крона шуршит
		for j in 5:
			var lp := spot + Vector2(-30.0 + 15.0 * float(j), 4.0 + sin(time * 20.0 + float(j)) * 3.0)
			c.draw_circle(lp, 6.0, Color("2f6030"))
	if not barrel and not tree and k > 0.4:
		# всплеск: брызги и круги
		var s := clampf((k - 0.4) / 0.6, 0.0, 1.0) if phase == "in" else clampf((1.0 - k) * 2.5, 0.0, 1.0)
		for j in 7:
			var a := -PI + PI * float(j) / 6.0
			var dp := spot + Vector2(cos(a) * (8.0 + s * 26.0), -sin(s * PI) * (18.0 + float(j % 3) * 8.0))
			c.draw_rect(Rect2(dp.x - 2, dp.y - 2, 4, 4), Color(0.8, 0.95, 1.0, 0.9 * (1.0 - s * 0.6)))
		c.draw_set_transform(spot, 0.0, Vector2(1.0, 0.32))
		c.draw_arc(Vector2.ZERO, 10.0 + s * 30.0, 0.0, TAU, 20, Color(0.85, 0.97, 1.0, 0.7 * (1.0 - s)), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Стилизованная вязь: узор штрихов, чаш, петель и точек, похожий на письмо, но без смысла и без текста.
# right — правый конец строки (вязь пишется справа налево), fa — наклонная персидская.
func _draw_vyaz(c: CanvasItem, right: Vector2, width: float, hgt: float, seed: int, col: Color, lw: float = 2.0, fa: bool = false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	if fa:
		c.draw_set_transform_matrix(Transform2D(Vector2(1, -0.18), Vector2(-0.35, 1), right))
	else:
		c.draw_set_transform(right, 0.0, Vector2.ONE)
	var x := 0.0
	var seg0 := 0.0
	while x > -width:
		var kind := rng.randi() % 8
		if kind == 7:
			kind = 0
		var x0 := x
		match kind:
			0:
				# высокий штрих
				c.draw_line(Vector2(x, 0), Vector2(x - hgt * 0.08, -hgt * rng.randf_range(0.7, 1.0)), col, lw)
				x -= hgt * 0.28
			1:
				# чаша под строкой
				var w := hgt * rng.randf_range(0.5, 0.85)
				var pts := PackedVector2Array()
				for j in 9:
					var a := PI * float(j) / 8.0
					pts.append(Vector2(x - w * 0.5 + cos(a) * w * 0.5, sin(a) * hgt * 0.38))
				c.draw_polyline(pts, col, lw)
				x -= w
			2:
				# петля над строкой
				c.draw_arc(Vector2(x - hgt * 0.17, -hgt * 0.2), hgt * 0.15, 0.0, TAU, 12, col, lw)
				x -= hgt * 0.4
			3:
				# зубцы
				for j in 3:
					c.draw_line(Vector2(x, 0), Vector2(x, -hgt * 0.24), col, lw)
					x -= hgt * 0.17
			4:
				# растяжка с волной
				var w2 := hgt * rng.randf_range(0.6, 1.1)
				var pts2 := PackedVector2Array()
				for j in 7:
					pts2.append(Vector2(x - w2 * float(j) / 6.0, sin(float(j) / 6.0 * PI) * hgt * 0.06))
				c.draw_polyline(pts2, col, lw)
				x -= w2
			5:
				# хвост, уходящий вниз и влево
				var pts3 := PackedVector2Array()
				for j in 8:
					var a2 := PI * 0.5 * float(j) / 7.0
					pts3.append(Vector2(x - sin(a2) * hgt * 0.55, (1.0 - cos(a2)) * hgt * 0.5))
				c.draw_polyline(pts3, col, lw)
				x -= hgt * 0.3
			6:
				# разрыв между «словами»
				if x - seg0 < -hgt * 0.5:
					c.draw_line(Vector2(seg0, 0), Vector2(x, 0), col, lw)
				x -= hgt * 0.35
				seg0 = x
				continue
		# точки над или под строкой
		if rng.randf() < 0.5:
			var n := 1 + rng.randi() % 3
			var dy := -hgt * 0.55 if rng.randf() < 0.6 else hgt * 0.45
			for j in n:
				var dx := (x0 + x) * 0.5 + float(j) * lw * 2.4 - lw
				c.draw_rect(Rect2(dx, dy, lw * 1.6, lw * 1.6), col)
	c.draw_line(Vector2(seg0, 0), Vector2(maxf(x, -width), 0), col, lw)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# панель находки: клинок, его вязь и что с ним делать
func _draw_blade_card(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var b: Dictionary = BLADES[blade_card]
	var a := clampf(blade_card_t, 0.0, 1.0)
	var r := Rect2(330, 150, 620, 150)
	c.draw_rect(r, Color(0.04, 0.05, 0.08, 0.88 * a))
	c.draw_rect(r, Color(0.49, 0.88, 0.82, 0.8 * a), false, 2.0)
	c.draw_rect(Rect2(r.position.x + 16, r.position.y + 16, 150, 118), Color(0.1, 0.08, 0.06, 0.9 * a))
	_draw_vyaz(c, Vector2(r.position.x + 156, r.position.y + 66), 126, 34, int(b["seed"]), Color(0.95, 0.8, 0.35, a), 3.0, b["script"] == "fa")
	Pix.weapon(c, WEAPONS[blade_card]["spr"], Vector2(r.position.x + 26, r.position.y + 114), 0.0, 4)
	c.draw_string(f, Vector2(r.position.x + 184, r.position.y + 40), b["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.95, 0.85, 0.55, a))
	var txt := ""
	if _blade_known(blade_card):
		txt = "%s тебе понятна. Q — достать клинок. %s" % [_cap(SCRIPTS[b["script"]]), b["desc"]]
	else:
		txt = "На клинке %s, на нём чары: пока надпись не прочитана, им нельзя биться. Прочтёт писец в логове (сдай добычу), или найди свиток-ключ к этой вязи в медресе Регистана." % SCRIPTS[b["script"]]
	c.draw_multiline_string(f, Vector2(r.position.x + 184, r.position.y + 66), txt, HORIZONTAL_ALIGNMENT_LEFT, 420.0, 15, -1, Color(1, 1, 1, 0.85 * a))


# снимки укрытий, продажи и клинков: --demo=barrel|fountain|crowd|sell|blade|scribe (fountain, crowd, sell с --day)
func _demo_new(kind: String) -> void:
	for e: Enemy in enemies:
		if e.type == "citizen" and e.state != "perform":
			e.shout_cd = 99.0
	match kind:
		"coop":
			# двое: Карим обчищает стражника со спины, первый вор крадётся рядом
			coop = true
			_spawn_p2()
			god = true
			var gc: Enemy = null
			for e: Enemy in enemies:
				if e.type == "guard" and gc == null and e.boss == "":
					gc = e
			gc.pos = hero.pos + Vector2(200, -20)
			gc.wps = [gc.pos]
			gc.face = 0.0
			gc.base_face = 0.0
			gc.state = "look"
			gc.wait = 99.0
			p2["pos"] = gc.pos + Vector2(-56, 4)
			p2["face"] = 0.0
			p2["steal"] = {"kind": "enemy", "obj": gc, "t": 0.55}
			hero.face = 0.0
			demo_sneak = true
		"hound":
			# вор в бочке, пёс стражи учуял его и лает, стражник идёт на лай
			var hb: Dictionary = {}
			for p in props:
				if p.get("hide", "") == "barrel" and (hb.is_empty() or p["pos"].distance_to(hero.pos) < hb["pos"].distance_to(hero.pos)):
					hb = p
			enemies = []
			god = true
			hero.pos = hb["pos"] + Vector2(40, 34)
			_enter_hide(hb)
			hero.hide["phase"] = "inside"
			hero.hide["t"] = 1.3
			hero.hide["left"] = 99.0
			var dg := _enemy("hound", 0.0, 0.0, [])
			dg.pos = hb["pos"] + Vector2(-40, 40)
			dg.wps = [dg.pos]
			var gd := _enemy("guard", 0.0, 0.0, [])
			gd.pos = hb["pos"] + Vector2(420, 60)
			gd.wps = [gd.pos]
			gd.face = PI
		"kick":
			# пинок выбивает щит у щитоносца
			kit = "knife"
			enemies = []
			god = true
			var sh := _enemy("shield", 0.0, 0.0, [])
			sh.pos = hero.pos + Vector2(62, 0)
			sh.wps = [sh.pos]
			sh.face = PI
			sh.base_face = PI
			sh.state = "look"
			sh.wait = 99.0
			hero.face = 0.0
			_kick(sh.pos)
			sh.kb = Vector2.ZERO
		"takedown":
			# вор подкрался со спины: над стражником подсказка, рядом тело, которое вор тащит к бочке
			var g0: Enemy = null
			for e: Enemy in enemies:
				if e.type == "guard" and g0 == null:
					g0 = e
			g0.pos = Vector2(33.0, 33.6) * TS
			g0.wps = [g0.pos]
			g0.face = PI / 2.0
			g0.base_face = PI / 2.0
			g0.state = "look"
			g0.wait = 99.0
			hero.pos = g0.pos + Vector2(-6, -52)
			hero.face = PI / 2.0
			demo_sneak = true
			var body := _enemy("guard", 28.6, 33.8, [], 0.0)
			body.dead = true
			body.dead_t = 2.0
			body.state = "dead"
		"stun":
			# камень из пращи: стражник оглушён, над ним звёздочки; вор с пращой
			kit = "sling"
			var g1: Enemy = null
			for e: Enemy in enemies:
				if e.type == "guard" and g1 == null:
					g1 = e
			g1.pos = Vector2(36.0, 33.4) * TS
			g1.wps = [g1.pos]
			g1.stun = 99.0
			hero.pos = Vector2(31.5, 33.4) * TS
			hero.face = 0.0
			_start_attack(g1.pos)
			hero.atk_t = hero.atk_dur * 0.6
			_float("Оглушён", g1.pos + Vector2(-30, -110), Color("cfe8ff"))
			floaters[floaters.size() - 1]["t"] = 30.0
		"friend":
			# Карим бежит свистеть подальше, стражник оборачивается на шум
			hero.pos = Vector2(30.0, 33.4) * TS
			hero.face = 0.0
			friend["pos"] = hero.pos + Vector2(160, -20)
			friend["go"] = hero.pos + Vector2(600, -40)
			friend["walk"] = true
			friend["face"] = 0.0
			_float("Карим: «Сейчас!»", hero.pos + Vector2(-60, -110), Color("cfe8ff"))
			floaters[floaters.size() - 1]["t"] = 30.0
		"fx":
			# вор вскрыл сундук: монеты взлетают, а стражник уже бьёт в колокол
			var cp_: Dictionary = {}
			for p in props:
				if p.get("label", "") == "Сундучок чайханщика":
					cp_ = p
			hero.pos = cp_["pos"] + Vector2(-10, 50)
			hero.face = -PI / 2.0
			_open_chest(cp_)
			_ring_bell()
			_fx_burst(hero.pos, 8, Color(0.7, 0.6, 0.45, 0.6), 60.0, 0.6)
		"tree":
			# вор сидит на тутовнике в саду, внизу проходит стражник; сверху видны маршруты обходов
			var tp_: Dictionary = {}
			for p in props:
				if p.get("hide", "") == "tree" and (p["pos"] / TS).distance_to(Vector2(45.0, 33.8)) < 0.1:
					tp_ = p
			hero.pos = tp_["pos"] + Vector2(30, 30)
			_enter_hide(tp_)
			hero.hide["phase"] = "inside"
			hero.hide["t"] = 1.0
			hero.hide["left"] = 7.0
			for e: Enemy in enemies:
				if e.type == "guard" and (e.pos / TS).distance_to(Vector2(36.0, 36.6)) < 0.5:
					e.pos = Vector2(41.5, 36.4) * TS
		"changer", "captain":
			# вор подкрался к боссу со спины и тянет кошель или связку ключей
			var be: Enemy = null
			for e: Enemy in enemies:
				if e.boss == kind:
					be = e
			if kind == "captain":
				be.pos = Vector2(36.0, 31.6) * TS
				be.wps = [be.pos]
				be.face = PI
				be.base_face = PI
				be.state = "look"
				be.wait = 99.0
				for e: Enemy in enemies:
					if e != be and e.type == "watch":
						e.pos = Vector2(22.0, 23.0) * TS
						e.wps = [e.pos]
			hero.pos = be.pos + (Vector2(-46, -30) if kind == "changer" else Vector2(52, 4))
			hero.face = (be.pos - hero.pos).angle()
			demo_sneak = true
			var tot := 2.0 if kind == "changer" else 1.6
			hero.steal = {"kind": "enemy", "obj": be, "t": tot * 0.75, "total": tot}
		"field":
			# вор пригнулся в хлопке, мираб с фонарём проходит в трёх шагах и не видит
			hero.pos = Vector2(17.0, 37.2) * TS
			hero.face = 0.0
			demo_sneak = true
			for e: Enemy in enemies:
				if e.type == "watch":
					e.pos = Vector2(20.4, 35.4) * TS
					e.wps = [e.pos]
					e.face = PI * 0.82
					e.base_face = e.face
					_float("Арык опять кто-то разрыл…", e.pos + Vector2(-90, -100), Color("ffd08a"))
					floaters[floaters.size() - 1]["t"] = 30.0
		"barrel", "fountain":
			var hp_: Dictionary = {}
			for p in props:
				if kind == "barrel" and p["name"] == "hbarrel" and (p["pos"] / TS).distance_to(Vector2(23.5, 37.6)) < 0.1:
					hp_ = p
				if kind == "fountain" and p["name"] == "fountain":
					hp_ = p
			hero.pos = hp_["pos"] + (Vector2(40, 34) if kind == "barrel" else Vector2(-30, 52))
			_enter_hide(hp_)
			hero.hide["phase"] = "inside"
			hero.hide["t"] = 1.3
			hero.hide["left"] = 99.0
			if daytime:
				wanted = true
				wanted_t = 99.0
			# стражник ищет там, где видел вора последний раз
			var g: Enemy = enemies[0]
			g.pos = hp_["pos"] + (Vector2(150, -40) if kind == "barrel" else Vector2(-150, 70))
			g.state = "search"
			g.last_seen = g.pos
			g.look_t = 99.0
			g.alert = 0.7
			g.face = (hero.pos - g.pos).angle() + 0.9
			_float("Куда он делся?", g.pos + Vector2(-60, -100), Color("ffd08a"))
			floaters[floaters.size() - 1]["t"] = 30.0
			hero.hide["left"] = 3.6 if kind == "barrel" else 2.4
			hero.hide["left"] += shot_wait
		"crowd":
			var slot: Vector2 = bahshi.pos + Vector2.from_angle(PI * 0.5) * 100.0
			hero.pos = slot
			hero.face = -PI / 2.0
			wanted = true
			wanted_t = 99.0
			var g2: Enemy = enemies[2]
			g2.pos = slot + Vector2(-170, 30)
			g2.state = "search"
			g2.last_seen = g2.pos
			g2.look_t = 99.0
			g2.alert = 0.7
			g2.face = 0.2
			_float("Где он?!", g2.pos + Vector2(-40, -100), Color("ffd08a"))
			floaters[floaters.size() - 1]["t"] = 30.0
		"sell":
			var p2 := _trader("Оружейник Карим")
			var m: Enemy = p2["m"]
			hero.pos = p2["pos"] + Vector2(0, 46)
			hero.face = -PI / 2.0
			hero.coins = 34
			hero.bag = [{"id": "kumgan", "from": "Медник Анвар-ака"}, {"id": "lagan", "from": "Медник Анвар-ака"}]
			m.state = "watch"
			m.cyc = 99.0
			_open_trade(p2)
			hero.trade["tab"] = "sell"
			_sell_item(m, _sell_list()[0])
			m.cyc = 99.0
		"blade":
			var ch: Dictionary = {}
			for p in props:
				if String(p.get("blade", "")) != "":
					ch = p
			hero.pos = ch["pos"] + Vector2(10, 48)
			hero.face = -PI / 2.0
			ch["taken"] = true
			_find_blade(ch["blade"])
			ch["blade"] = ""
			blade_card_t = 30.0
			for e: Enemy in enemies:
				if e.pos.distance_to(hero.pos) < 300.0:
					e.pos += Vector2(0, 260)
		"hunger":
			# голодный вор упал в обморок у прилавка ошпаза, над несвежей самсой мухи
			var ps := _trader("Ошпаз Бахтиёр")
			ps["spoiled"] = ["samsa", "non"]
			hero.pos = ps["pos"] + Vector2(-20, 70)
			hunger = 0.0
			hero.faint_t = 99.0
			hero.face = PI
			_float("Обморок от голода!", hero.pos + Vector2(-70, -100), Color("ff9a7a"))
			floaters[floaters.size() - 1]["t"] = 30.0
		"dusk":
			# закат на ярмарке: солнце садится, бахши ещё играет
			clock = DAY_END + 52.0
			hero.pos = Vector2(36.5, 33.5) * TS
			hero.face = -PI / 2.0
		"bed":
			bank = 148
			clock = 1010.0
			day_n = 4
			lair_sel = UPGRADES.size() + 3
			blades_own = {"blade_sabre": {"read": false, "days": 1}}
			_lair_say("Глубокая ночь. Поспать до утра: писец за ночь закончит надпись.")
		"home":
			bank = 312
			rooms_open = ["living", "bedroom", "kitchen"]
			placed = {"living:0": "kovyor", "bedroom:0": "tahta", "kitchen:0": "dastarkhan"}
			furn_stock = {"kazan": 1}
			lair_tab = "home"
			home_sel = 3
			_lair_say("Казан чайханщика донёс до логова. Поставь его на кухне.")
		"kazan":
			# вор уносит казан из чайханы, пока лучник смотрит в другую сторону
			var kp: Dictionary = {}
			for p in props:
				if p["kind"] == "furn" and p["furn"] == "kazan":
					kp = p
			hero.pos = kp["pos"] + Vector2(-34, 20)
			hero.face = 0.0
			hero.steal = {"kind": "prop", "obj": kp, "t": 0.7, "total": 1.6}
		"cover":
			# вор лёг в тени у прилавков и спрятал голову в чапан; стражник проходит мимо
			clothes_own = ["chapan"]
			worn = {"body": "chapan", "head": ""}
			hero.pos = Vector2(28.6, 30.6) * TS
			hero.cover_t = 99.0
			var g3: Enemy = enemies[0]
			g3.pos = hero.pos + Vector2(170, -30)
			g3.state = "search"
			g3.last_seen = g3.pos
			g3.look_t = 99.0
			g3.alert = 0.6
			g3.face = PI
		"uniform":
			# вор в форме стражника проходит мимо поста; стражник присматривается к лицу
			clothes_own = ["uniform"]
			worn = {"body": "uniform", "head": ""}
			hero.pos = Vector2(55.0, 15.0) * TS
			hero.face = PI / 2.0
			for e: Enemy in enemies:
				if e.type == "guard" and e.pos.distance_to(Vector2(55.0, 13.0) * TS) < 60.0:
					e.pos = hero.pos + Vector2(95, -30)
					e.state = "look"
					e.wait = 99.0
					e.face = (hero.pos - e.pos).angle()
					e.recog = 1.0
					e.alert = 0.65
		"wardrobe":
			bank = 205
			clothes_own = ["chapan", "uniform"]
			worn = {"body": "chapan", "head": ""}
			rooms_open = ["living", "kitchen"]
			placed = {"living:0": "kovyor", "kitchen:0": "dastarkhan"}
			lair_tab = "home"
			home_sel = 6
		"inspect":
			bank = 260
			heat = 2
			blades_own = {"blade_sabre": {"read": true, "days": 0}}
			clothes_own = ["uniform"]
			stash = {"coins": 120, "items": [{"type": "cloth", "id": "uniform"}]}
			_start_inspect()
		"jail":
			bank = 180
			stash = {"coins": 90, "items": []}
			_to_jail(2, "Стража схватила вора и бросила в зиндан. Ночью надзиратель задремал.")
			jail["dig"] = 1
			clock = 1000.0
			lair_sel = 3
		"garden":
			bank = 160
			day_n = 6
			garden_day = 6
			rooms_open = ["living", "garden"]
			beds = [{"crop": "sabzi", "grow": 2, "dry": 0, "watered": 5, "rot": false}, {"crop": "qovun", "grow": 2, "dry": 1, "watered": 4, "rot": false}, {"crop": "piyoz", "grow": 0, "dry": 2, "watered": 2, "rot": true}]
			pantry = [{"id": "piyoz", "day": 5}, {"id": "sabzi", "day": 4}]
			lair_tab = "garden"
			garden_sel = 1
			_lair_say("Дыня третий день растёт, а сегодня ещё не полита.")
		"pen":
			bank = 140
			day_n = 7
			garden_day = 7
			rooms_open = ["living", "pen"]
			pen = [{"kind": "dog", "owner": "Чайханщик", "hid": 2}, {"kind": "camel", "owner": "Караванщик", "hid": 0}, {"kind": "cat", "owner": "Медник Анвар-ака", "hid": -1}]
			lair_tab = "pen"
			pen_sel = 1
			_lair_say("У верблюда видно клеймо: на скотном рынке караванщик узнает своего.")
		"pets":
			# вор уводит пса чайханщика и верблюда со двора
			var pp := {}
			for p in props:
				if p["kind"] == "animal":
					pp[p["animal"]] = p
			for k in ["dog", "camel"]:
				pp[k]["taken"] = true
			hero.pos = Vector2(30.0, 34.6) * TS
			hero.face = PI
			hero.pets = [{"kind": "dog", "owner": "Чайханщик", "pos": hero.pos + Vector2(46, 0), "walk": true, "face": -1}, {"kind": "camel", "owner": "Караванщик", "pos": hero.pos + Vector2(120, -4), "walk": true, "face": -1}]
			_float("Пёс идёт за тобой", hero.pos + Vector2(-60, -90), Color("f4d03f"))
		"meal":
			bank = 148
			hunger = 18.0
			lair_sel = UPGRADES.size() + 1
			_lair_say("Живот урчит: сытость 18. Плов с чаем на дастархане — 12 монет.")
		"scribe":
			bank = 236
			blades_own = {"blade_pchak": {"read": true, "days": 0}, "blade_sabre": {"read": false, "days": 1}}
			lair_sel = UPGRADES.size()
			_lair_say("Писец взялся за надпись: сабля с арабской вязью. Ему нужно 2 дня.")
	cam_f = hero.pos - Vector2(640, 380)
	cam = cam_f.round()
	msgs = msgs.slice(maxi(0, msgs.size() - 1)) if kind != "sell" else msgs.slice(maxi(0, msgs.size() - 1))


# ---------- голод ----------

func _eat(id: String, bad: bool) -> void:
	var h := hero
	h.eat_t = 0.8
	_sfx("eat", null, -4.0)
	var g: Dictionary = GOODS[id]
	if bad:
		# несвежее: насыщает вполовину, не лечит, потом тошнит
		hunger = minf(100.0, hunger + float(g["fill"]) * 0.5)
		h.sick_t = 9.0
		h.retch_cd = 1.5
		_float("%s несвежий... Тошнит!" % g["name"], h.pos + Vector2(-60, -90), Color("b8e07a"))
		_say("Еда оказалась несвежей: вора тошнит, он идёт медленнее и шумит.", 3.0)
		return
	hunger = minf(100.0, hunger + float(g["fill"]))
	h.hp = mini(h.max_hp, h.hp + int(g["heal"]))
	h.faint_cd = maxf(h.faint_cd, 15.0)
	_float("%s: сытость +%d" % [g["name"], int(g["fill"])], h.pos + Vector2(-50, -90), Color("ffcf8a"))


func _starving() -> bool:
	return hunger <= 0.0


# каждую секунду забега: голод, урчание, обморок, тошнота
func _update_hunger(dt: float) -> void:
	var h := hero
	if h.dead:
		return
	var k := 1.3 if h.moving and not h.sneaking else 1.0
	hunger = maxf(0.0, hunger - HUNGER_DRAIN * k * dt)
	h.sick_t = maxf(0.0, h.sick_t - dt)
	if h.sick_t > 0.0:
		h.retch_cd -= dt
		if h.retch_cd <= 0.0 and h.hide == null:
			h.retch_cd = 2.6
			_float("Буэ...", h.pos + Vector2(-20, -96), Color("b8e07a"))
			_noise(h.pos, 2.5, true)
	if hunger < HUNGRY and h.snack > 0 and h.faint_t <= 0.0:
		h.snack -= 1
		hunger = minf(100.0, hunger + 40.0)
		_float("Узелок с дастархана: +40", h.pos + Vector2(-60, -96), Color("ffcf8a"))
	if hunger < HUNGRY and h.hide == null:
		h.growl_cd -= dt
		if h.growl_cd <= 0.0:
			h.growl_cd = randf_range(9.0, 15.0)
			_float("Урр-р...", h.pos + Vector2(-24, -96), Color("ffcf8a"))
			_noise(h.pos, 1.3, true)
	if h.faint_t > 0.0:
		h.faint_t -= dt
		if h.faint_t <= 0.0:
			_say("Вор очнулся. Надо поесть.", 2.0)
		return
	if _starving():
		h.faint_cd -= dt
		if h.faint_cd <= 0.0 and h.hide == null and h.roll_t <= 0.0:
			h.faint_cd = randf_range(18.0, 32.0)
			h.faint_t = 2.5
			h.steal = null
			h.pick = null
			h.trade = null
			h.sell = null
			_float("Обморок от голода!", h.pos + Vector2(-70, -100), Color("ff9a7a"))
			_say("Вор упал в обморок от голода. Поешь: купи или укради еду, или поешь в логове.", 3.5)


func _lair_meal() -> bool:
	if hunger >= 99.0:
		_lair_say("Ты сыт. Дастархан подождёт.")
		return false
	var cost := _meal_cost()
	if bank < cost:
		_lair_say("Плов с чаем стоит %d монет, а в тайнике %d." % [cost, bank])
		return false
	bank -= cost
	hunger = 100.0
	_save()
	_lair_say("Плов с чаем (−%d). Сытость полная." % cost)
	return true


# ---------- живые сутки ----------

func _clock_is_day() -> bool:
	return clock >= DAWN_END * 0.5 and clock < (DAY_END + DUSK_END) * 0.5


# свет солнца 0..1: на рассвете растёт, на закате гаснет
func _sun() -> float:
	if clock < DAWN_END:
		return clock / DAWN_END
	if clock < DAY_END:
		return 1.0
	if clock < DUSK_END:
		return 1.0 - (clock - DAY_END) / (DUSK_END - DAY_END)
	return 0.0


# солнце там, где вор: на Базаре под открытым небом; Регистан пока только ночной
func _sun_here() -> float:
	if mode == "lair" or not (DISTRICTS[district] in DAY_DISTRICTS):
		return 0.0
	return _sun()


func _phase_name() -> String:
	if clock < DAWN_END:
		return "рассвет"
	if clock < DAY_END:
		return "день"
	if clock < DUSK_END:
		return "закат"
	return "ночь"


# часы на циферблате: рассвет 05:30–07:00, день 07:00–19:00, закат до 20:30, ночь до 05:30
func _clock_hours() -> float:
	var h := 0.0
	if clock < DAWN_END:
		h = 5.5 + clock / DAWN_END * 1.5
	elif clock < DAY_END:
		h = 7.0 + (clock - DAWN_END) / (DAY_END - DAWN_END) * 12.0
	elif clock < DUSK_END:
		h = 19.0 + (clock - DAY_END) / (DUSK_END - DAY_END) * 1.5
	else:
		h = 20.5 + (clock - DUSK_END) / (CYCLE - DUSK_END) * 9.0
	return fposmod(h, 24.0)


func _clock_text() -> String:
	var h := _clock_hours()
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]


# перевести часы вперёд до нужного времени (через полночь — новый день)
func _advance_clock_to(t: float) -> void:
	if t < clock:
		day_n += 1
	clock = t


func _tick_clock(dt: float) -> void:
	var before := clock
	clock = fposmod(clock + dt, CYCLE)
	if clock < before:
		day_n += 1
	var now_day := _is_day()
	if was_day and not now_day:
		# солнце село посреди ярмарки: торговцы дремлют, стража хватает любого вора
		for e: Enemy in enemies:
			if e.type == "merchant" and lvl.key != "shahizinda":
				e.doze = true
		_say("Солнце село. Ярмарка затихает, торговцы дремлют, а стража теперь хватает любого, кого заметит.", 5.0)
	elif not was_day and _sun_here() > 0.0 and before >= DUSK_END and clock < DAWN_END:
		_say("Светает: вора теперь видно издалека.", 4.0)
	was_day = now_day


# кровать-курпача в логове: проспать до вечера или до утра (сон до утра — день у писца)
func _sleep() -> void:
	var to_morning := not _clock_is_day()
	_advance_clock_to(DAY_START if to_morning else NIGHT_START)
	hunger = maxf(0.0, hunger - (5.0 if _has_furn("tahta") else 20.0))
	if _has_furn("tahta"):
		rested = true
	if to_morning:
		_scribe_day()
	sleep_t = 1.6
	_save()
	var msg := "Выспался на курпаче: %s, %s." % [("утро дня %d" % day_n) if to_morning else "вечер", _clock_text()]
	if scribe_news != "":
		msg += " " + scribe_news
		scribe_news = ""
	_lair_say(msg)


func _draw_sun_icon(c: CanvasItem, at: Vector2) -> void:
	if _clock_is_day():
		c.draw_circle(at, 10.0, Color("f2c230"))
		for k in 8:
			var a := TAU * float(k) / 8.0
			c.draw_line(at + Vector2.from_angle(a) * 13.0, at + Vector2.from_angle(a) * 18.0, Color("f2c230"), 3.0)
	else:
		c.draw_circle(at, 11.0, Color("e8e0c0"))
		c.draw_circle(at + Vector2(5, -4), 10.0, Color("14101c"))


# ---------- логово как дом: комнаты и мебель ----------

func _has_furn(id: String) -> bool:
	return _furn_count(id) > 0


func _furn_count(id: String) -> int:
	var n := 0
	for k in placed.keys():
		if placed[k] == id and String(k).get_slice(":", 0) in rooms_open:
			n += 1
	return n


func _bank_cap() -> int:
	return BANK_BASE + BANK_BASE * _furn_count("sunduk")


func _meal_cost() -> int:
	return LAIR_MEAL / 2 if _has_furn("kazan") else LAIR_MEAL


# строки панели «Дом»: закрытая комната одной строкой, открытая — по строке на место под мебель
func _home_entries() -> Array:
	var out := []
	for r in ROOMS:
		if not (r["id"] in rooms_open):
			out.append({"room": r, "slot": -1})
		else:
			var sl: Array = r["slots"]
			if sl.is_empty():
				out.append({"room": r, "slot": -3})
			for i in sl.size():
				out.append({"room": r, "slot": i, "key": "%s:%d" % [r["id"], i], "want": sl[i]})
	for cid in CLOTHES.keys():
		out.append({"cloth": cid, "slot": -2})
	return out


func _home_rows() -> Array:
	var rows := []
	for i in _home_entries().size():
		rows.append(Rect2(744, 126 + i * 44, 504, 41))
	return rows


func _update_home() -> void:
	var n := _home_entries().size()
	if _jp(KEY_W) or _jp(KEY_UP):
		home_sel = (home_sel - 1 + n) % n
	if _jp(KEY_S) or _jp(KEY_DOWN):
		home_sel = (home_sel + 1) % n
	var mp := get_viewport().get_mouse_position()
	var lmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var click := lmb and not lmb_prev
	lmb_prev = lmb
	var on_row := false
	var rows := _home_rows()
	if mp.distance_to(bot.get("mouse", mp)) > 0.5 or click:
		for i in rows.size():
			if rows[i].has_point(mp):
				home_sel = i
				on_row = true
	bot["mouse"] = mp
	if inp["interact"] or (click and on_row):
		_home_activate(home_sel)
	elif inp["roll"]:
		daytime = _clock_is_day()
		_new_run()


# E на строке: открыть комнату; на пустом месте — поставить мебель из запаса или купить её
func _home_activate(i: int) -> bool:
	var ent: Array = _home_entries()
	if i < 0 or i >= ent.size():
		return false
	var e: Dictionary = ent[i]
	if e.has("cloth"):
		return _cloth_activate(e["cloth"])
	var r: Dictionary = e["room"]
	if int(e["slot"]) == -3:
		_lair_say("%s открыт: смотри вкладку «%s» (Tab)." % [r["name"], "Огород" if r["id"] == "garden" else "Загон"])
		return false
	if int(e["slot"]) < 0:
		if bank < int(r["cost"]):
			_lair_say("Чтобы открыть комнату «%s», нужно %d монет, а в тайнике %d." % [r["name"], r["cost"], bank])
			return false
		bank -= int(r["cost"])
		rooms_open.append(r["id"])
		_save()
		_lair_say("Расчистил комнату: %s. Теперь поставь туда мебель." % r["name"])
		return true
	var key: String = e["key"]
	var want: String = e["want"]
	if placed.has(key):
		_lair_say("%s уже стоит. %s" % [FURN[placed[key]]["name"], FURN[placed[key]]["use"]])
		return false
	if int(furn_stock.get(want, 0)) > 0:
		furn_stock[want] = int(furn_stock[want]) - 1
		placed[key] = want
		if int(hot_stock.get(want, 0)) > 0:
			hot_stock[want] = int(hot_stock[want]) - 1
			hot_slots.append(key)
		_save()
		_lair_say("Поставил: %s. %s" % [FURN[want]["name"], FURN[want]["use"]])
		return true
	var price: int = FURN[want]["price"]
	if bank < price:
		_lair_say("%s стоит %d, а в тайнике %d. Можно и украсть: казан у чайханщика, ковёр во дворе Базара." % [FURN[want]["name"], price, bank])
		return false
	bank -= price
	placed[key] = want
	_save()
	_lair_say("Купил и поставил: %s. %s" % [FURN[want]["name"], FURN[want]["use"]])
	return true


func _draw_home_panel(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var gold := Color("f4d03f")
	c.draw_rect(Rect2(734, 70, 524, 640), Color(0.05, 0.03, 0.06, 0.82))
	c.draw_rect(Rect2(734, 70, 524, 640), Color("a06a3a"), false, 2.0)
	c.draw_rect(Rect2(734, 70, 524, 6), Color("1f6f78"))
	c.draw_string(f, Vector2(754, 116), "Дом вора", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e8d2a0"))
	c.draw_string(f, Vector2(734, 116), "Tab — тайник", HORIZONTAL_ALIGNMENT_RIGHT, 504.0, 14, Color(1, 1, 1, 0.5))
	var ent: Array = _home_entries()
	var rows := _home_rows()
	for i in ent.size():
		var e: Dictionary = ent[i]
		var r: Rect2 = rows[i]
		if i == home_sel:
			c.draw_rect(r, Color(1, 0.85, 0.4, 0.12))
			c.draw_rect(r, gold, false, 2.0)
		if e.has("cloth"):
			var cid: String = e["cloth"]
			var cd: Dictionary = CLOTHES[cid]
			var own: bool = cid in clothes_own
			Pix.spr_center(c, "c_" + cid, Vector2(r.position.x + 34, r.position.y + 21), 2)
			c.draw_string(f, Vector2(r.position.x + 66, r.position.y + 18), "Одежда: %s" % cd["name"], HORIZONTAL_ALIGNMENT_LEFT, 330.0, 18, Color(1, 1, 1, 0.95) if own else Color(1, 1, 1, 0.6))
			var csub := ("надето — E снять" if _wearing(cid) else "E — надеть") if own else ("E — купить" if int(cd["price"]) > 0 else "сними с поверженного стражника")
			c.draw_string(f, Vector2(r.position.x + 66, r.position.y + 35), csub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("7ee0a0") if _wearing(cid) else Color(1, 1, 1, 0.5))
			if not own and int(cd["price"]) > 0:
				c.draw_string(f, Vector2(r.position.x, r.position.y + 28), "%d" % int(cd["price"]), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 22, gold if bank >= int(cd["price"]) else Color("c07060"))
			continue
		var rm: Dictionary = e["room"]
		if int(e["slot"]) == -3:
			c.draw_string(f, Vector2(r.position.x + 16, r.position.y + 18), "%s — открыт" % rm["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.95))
			c.draw_string(f, Vector2(r.position.x + 16, r.position.y + 35), "вкладка «%s» (Tab)" % ("Огород" if rm["id"] == "garden" else "Загон"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("7ee0a0"))
			continue
		if int(e["slot"]) < 0:
			c.draw_string(f, Vector2(r.position.x + 16, r.position.y + 18), "%s — закрыта" % rm["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.6))
			c.draw_string(f, Vector2(r.position.x + 16, r.position.y + 35), "E — расчистить и открыть", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.45))
			var cc := gold if bank >= int(rm["cost"]) else Color("c07060")
			c.draw_string(f, Vector2(r.position.x, r.position.y + 31), "%d" % int(rm["cost"]), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 22, cc)
			continue
		var want: String = e["want"]
		var has: bool = placed.has(e["key"])
		var fd: Dictionary = FURN[want]
		Pix.spr_center(c, "f_" + want, Vector2(r.position.x + 34, r.position.y + 21), 2)
		var title: String = ("%s: %s" % [rm["name"], fd["name"]]) if has else ("%s: место под «%s»" % [rm["name"], fd["name"]])
		c.draw_string(f, Vector2(r.position.x + 66, r.position.y + 18), title, HORIZONTAL_ALIGNMENT_LEFT, 330.0, 18, Color(1, 1, 1, 0.95) if has else Color(1, 1, 1, 0.6))
		var stock := int(furn_stock.get(want, 0))
		var sub := "стоит" if has else ("E — поставить (в запасе %d)" % stock if stock > 0 else "E — купить и поставить")
		c.draw_string(f, Vector2(r.position.x + 66, r.position.y + 35), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("7ee0a0") if has else Color(1, 1, 1, 0.5))
		if not has and stock <= 0:
			var cc2 := gold if bank >= int(fd["price"]) else Color("c07060")
			c.draw_string(f, Vector2(r.position.x, r.position.y + 31), "%d" % int(fd["price"]), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 22, cc2)
	var dy: float = rows[rows.size() - 1].end.y + 6.0
	var se: Dictionary = ent[clampi(home_sel, 0, ent.size() - 1)]
	var dtext := ""
	if se.has("cloth"):
		dtext = CLOTHES[se["cloth"]]["use"]
	elif int(se["slot"]) == -3:
		dtext = "Три грядки: сабзи, лук и дыня. Поливай каждый день, урожай кормит вора бесплатно." if se["room"]["id"] == "garden" else "Загон для уведённых животных: до %d голов. Без загона в подвале поместится одно." % PEN_CAP
	elif int(se["slot"]) < 0:
		dtext = "Открытая комната даёт места под мебель. Мебель покупаешь здесь или крадёшь в забеге и ставишь сам."
	else:
		dtext = FURN[se["want"]]["use"]
	c.draw_string(f, Vector2(754, dy + 16), "Тайник вмещает %d монет" % _bank_cap(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
	c.draw_multiline_string(f, Vector2(754, dy + 38), dtext, HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.85))


# расставленная мебель на картинке логова
func _draw_lair_furniture(c: CanvasItem) -> void:
	if _has_furn("kovyor"):
		Pix.spr(c, "f_kovyor_floor", Vector2(560, 512), 3)
	if _has_furn("tahta"):
		Pix.shadow(c, Vector2(150, 520), 44.0, 0.35)
		Pix.spr(c, "f_tahta", Vector2(150, 524), 3)
	if _has_furn("dastarkhan"):
		Pix.shadow(c, Vector2(470, 467), 34.0, 0.35)
		Pix.spr(c, "f_dastarkhan", Vector2(470, 470), 3)
	if _has_furn("kazan"):
		Pix.shadow(c, Vector2(668, 487), 20.0, 0.35)
		Pix.spr(c, "f_kazan", Vector2(668, 490), 3)
	for k in _furn_count("sunduk"):
		Pix.shadow(c, Vector2(120 + k * 46, 377), 22.0, 0.35)
		Pix.spr(c, "chest", Vector2(120 + k * 46, 380), 2)


# ---------- одежда ----------

func _wearing(id: String) -> bool:
	return worn.get("body", "") == id or worn.get("head", "") == id


func _hero_style() -> String:
	if _wearing("uniform"):
		return "guard"
	if _wearing("chapan"):
		return "hero_chapan_doppi" if _wearing("doppi") else "hero_chapan"
	if _wearing("doppi"):
		return "hero_doppi"
	return "hero"


# лежит под чапаном: стражник, наступивший рядом, находит; душно — встаёт сам
func _update_cover(dt: float) -> void:
	var h := hero
	h.cover_t -= dt
	var mv: Vector2 = inp["move"]
	if inp["cover"] or inp["roll"] or mv.length() > 0.1:
		h.cover_t = 0.0
		return
	if h.cover_t <= 0.0:
		h.cover_t = 0.0
		_say("Под чапаном душно: вор встал.", 2.0)
		return
	for e: Enemy in enemies:
		if e.dead or _is_civ(e) or e.stun > 0.0:
			continue
		if e.pos.distance_to(h.pos) < 55.0:
			h.cover_t = 0.0
			_float("Что за куча?.. Вор!", e.pos + Vector2(-60, -100), Color("ff6a5a"))
			_set_chase(e)
			return


# надеть или снять: тело (чапан или форма) и голова (тюбетейка)
func _toggle_cloth(id: String) -> void:
	var slot: String = CLOTHES[id]["slot"]
	if worn[slot] == id:
		worn[slot] = ""
		_lair_say("Снял: %s." % CLOTHES[id]["name"].to_lower())
	else:
		worn[slot] = id
		_lair_say("Надел: %s. %s" % [CLOTHES[id]["name"].to_lower(), CLOTHES[id]["use"]])
	_save()


func _cloth_activate(id: String) -> bool:
	if id in clothes_own:
		_toggle_cloth(id)
		return true
	var price: int = CLOTHES[id]["price"]
	if price < 0:
		_lair_say("Форму не купишь: сними её с поверженного стражника (E у тела) и донеси до логова.")
		return false
	if bank < price:
		_lair_say("%s стоит %d, а в тайнике %d." % [CLOTHES[id]["name"], price, bank])
		return false
	bank -= price
	clothes_own.append(id)
	_toggle_cloth(id)
	return true


# ---------- тайник под полом, обыск и зиндан ----------

func _stash_has(type: String, id: String) -> bool:
	for it in stash["items"]:
		if it["type"] == type and it["id"] == id:
			return true
	return false


# что можно спрятать под пол: клинки и форма; монеты отдельно
func _stash_entries() -> Array:
	var out := [{"coins": 1}, {"coins": -1}]
	for b in BLADES.keys():
		if blades_own.has(b):
			out.append({"type": "blade", "id": b})
	if "uniform" in clothes_own:
		out.append({"type": "cloth", "id": "uniform"})
	return out


func _stash_rows() -> Array:
	var rows := []
	for i in _stash_entries().size():
		rows.append(Rect2(744, 130 + i * 50, 504, 46))
	return rows


func _update_stash() -> void:
	var n := _stash_entries().size()
	if _jp(KEY_W) or _jp(KEY_UP):
		stash_sel = (stash_sel - 1 + n) % n
	if _jp(KEY_S) or _jp(KEY_DOWN):
		stash_sel = (stash_sel + 1) % n
	if inp["interact"]:
		_stash_activate(stash_sel)
	elif inp["roll"]:
		daytime = _clock_is_day()
		_new_run()


func _stash_activate(i: int) -> bool:
	var ent := _stash_entries()
	if i < 0 or i >= ent.size():
		return false
	var e: Dictionary = ent[i]
	if e.has("coins"):
		if int(e["coins"]) > 0:
			var put := mini(50, mini(bank, STASH_COINS - int(stash["coins"])))
			if put <= 0:
				_lair_say("Под полом места нет: там уже %d монет." % stash["coins"] if bank > 0 else "В тайнике нет монет.")
				return false
			bank -= put
			stash["coins"] = int(stash["coins"]) + put
			_lair_say("Спрятал под пол %d монет (там %d из %d)." % [put, stash["coins"], STASH_COINS])
		else:
			var take := mini(50, int(stash["coins"]))
			if take <= 0:
				_lair_say("Под полом пусто.")
				return false
			stash["coins"] = int(stash["coins"]) - take
			bank += take
			_lair_say("Достал из-под пола %d монет." % take)
		_save()
		return true
	var nm: String = BLADES[e["id"]]["name"] if e["type"] == "blade" else CLOTHES[e["id"]]["name"]
	if _stash_has(e["type"], e["id"]):
		for k in stash["items"].size():
			if stash["items"][k]["type"] == e["type"] and stash["items"][k]["id"] == e["id"]:
				stash["items"].remove_at(k)
				break
		_lair_say("Достал из-под пола: %s." % nm)
	else:
		if stash["items"].size() >= STASH_SLOTS:
			_lair_say("Под полом места только на %d вещи. Сначала достань что-нибудь." % STASH_SLOTS)
			return false
		stash["items"].append({"type": e["type"], "id": e["id"]})
		if e["type"] == "cloth" and worn["body"] == e["id"]:
			worn["body"] = ""
		_lair_say("Спрятал под пол: %s. При обыске не найдут." % nm)
	_save()
	return true


# клинки под полом в забег не берутся, форму из-под пола не надеть
func _blade_home(b: String) -> bool:
	return blades_own.has(b) and not _stash_has("blade", b)


func _inspect_chance() -> float:
	return clampf(0.08 + 0.14 * float(heat) - (0.1 if _pen_has("dog") else 0.0), 0.0, 0.75)


# вопросы обыска: всё подозрительное, что лежит на виду
func _inspect_questions() -> Array:
	var q := []
	if bank > BIG_MONEY:
		q.append({"kind": "coins", "text": "Откуда у тебя %d монет?" % bank, "ans": [["«Таскаю тюки на Сиабе, коплю»", 0.45], ["«Наследство от деда»", 0.4], ["«Выиграл в кости»", 0.3]]})
	for b in BLADES.keys():
		if blades_own.has(b) and not _stash_has("blade", b):
			q.append({"kind": "blade", "id": b, "text": "%s? Такие клинки в медресе хранят. Откуда?" % BLADES[b]["name"], "ans": [["«Наследство от деда»", 0.45], ["«Купил в Бухаре»", 0.4], ["«Нашёл на дороге»", 0.2]]})
	if "uniform" in clothes_own and not _stash_has("cloth", "uniform"):
		q.append({"kind": "uniform", "text": "Форма городской стражи в подвале у вора?!", "ans": [["«Брат служит в страже, оставил»", 0.25], ["«Шью такие на заказ»", 0.2], ["«Нашёл на дороге»", 0.1]]})
	for ai in pen.size():
		var an: Dictionary = pen[ai]
		if int(an["hid"]) == 0:
			q.append({"kind": "animal", "idx": ai, "text": "Ищем пропавшего: %s, примета — %s. Это не он у тебя в загоне?" % [ANIMALS[an["kind"]]["name"].to_lower(), ANIMALS[an["kind"]]["mark"]], "ans": [["«Свой, с детства растил»", 0.25], ["«Купил на скотном рынке»", 0.2], ["«Сам прибился»", 0.15]]})
	for key in hot_slots:
		if placed.has(key):
			q.append({"kind": "furn", "key": key, "text": "%s точь-в-точь как пропавший у чайханщика. Откуда?" % FURN[placed[key]]["name"], "ans": [["«Купил на Сиабе»", 0.5], ["«Сам сделал»", 0.3], ["«Подарили на свадьбу»", 0.4]]})
	return q


func _start_inspect() -> void:
	var q := _inspect_questions()
	if q.is_empty():
		_lair_say("Ночью заходила стража с обыском: ничего подозрительного не нашли.")
		heat = maxi(0, heat - 1)
		_save()
		return
	inspect = {"q": q, "i": 0, "fails": 0, "log": []}
	_lair_say("Стук в дверь: стража с обыском! Отвечай, откуда вещи (1–3).")


func _answer_chance(qd: Dictionary, k: int) -> float:
	return clampf(float(qd["ans"][k][1]) - 0.05 * float(heat), 0.05, 0.9)


func _update_inspect() -> void:
	var num: int = inp["num"]
	if num >= 1 and num <= 3:
		_answer_inspect(num - 1)


# ответ на вопрос обыска; roll для тестов
func _answer_inspect(k: int, roll: float = -1.0) -> bool:
	var qd: Dictionary = inspect["q"][inspect["i"]]
	if roll < 0.0:
		roll = randf()
	var ok := roll < _answer_chance(qd, k)
	if ok:
		inspect["log"].append("Поверили: %s" % qd["ans"][k][0])
	else:
		inspect["fails"] = int(inspect["fails"]) + 1
		match qd["kind"]:
			"coins":
				var fine := bank / 2
				bank -= fine
				inspect["log"].append("Не поверили про деньги: забрали %d." % fine)
			"blade":
				blades_own.erase(qd["id"])
				inspect["log"].append("Забрали: %s." % BLADES[qd["id"]]["name"])
			"uniform":
				clothes_own.erase("uniform")
				if worn["body"] == "uniform":
					worn["body"] = ""
				inspect["log"].append("Забрали форму стражника.")
			"animal":
				var anim_k: String = pen[int(qd["idx"])]["kind"]
				pen.remove_at(int(qd["idx"]))
				# индексы следующих вопросов о животных сдвинулись
				for qi in range(int(inspect["i"]) + 1, inspect["q"].size()):
					if inspect["q"][qi]["kind"] == "animal" and int(inspect["q"][qi]["idx"]) > int(qd["idx"]):
						inspect["q"][qi]["idx"] = int(inspect["q"][qi]["idx"]) - 1
				inspect["log"].append("Забрали: %s, хозяину вернут." % ANIMALS[anim_k]["name"].to_lower())
			"furn":
				var fid: String = placed[qd["key"]]
				placed.erase(qd["key"])
				hot_slots.erase(qd["key"])
				inspect["log"].append("Забрали: %s." % FURN[fid]["name"])
	# форма стражника или чужое животное — сразу зиндан
	var failed_uniform: bool = not ok and qd["kind"] in ["uniform", "animal"]
	inspect["i"] = int(inspect["i"]) + 1
	if failed_uniform or int(inspect["fails"]) >= 2:
		var lg: Array = inspect["log"]
		inspect = null
		heat += 1
		_to_jail((3 if qd["kind"] == "uniform" else 2) if failed_uniform else 2, "Обыск: %s Вора увели в зиндан." % " ".join(lg))
		return ok
	if int(inspect["i"]) >= inspect["q"].size():
		var lg2: Array = inspect["log"]
		inspect = null
		heat = maxi(0, heat - 1)
		_save()
		_lair_say("Стража ушла. " + " ".join(lg2))
	return ok


func _to_jail(days: int, msg: String) -> void:
	jail = {"days": days, "served": 0, "dig": 0, "robbed": false}
	inspect = null
	hunger = minf(hunger, 70.0)
	_save()
	_lair_say(msg)


# строки зиндана: 0 отсидеть день, 1 дождаться ночи, 2 подкуп, 3 ключ, 4 подкоп
func _jail_bribe_cost() -> int:
	return 60 + 30 * int(jail["days"])


func _update_jail() -> void:
	if _jp(KEY_W) or _jp(KEY_UP):
		lair_sel = (lair_sel - 1 + 5) % 5
	if _jp(KEY_S) or _jp(KEY_DOWN):
		lair_sel = (lair_sel + 1) % 5
	var num: int = inp["num"]
	if num >= 1 and num <= 5:
		lair_sel = num - 1
	if inp["interact"]:
		_jail_act(lair_sel)


func _jail_act(k: int, roll: float = -1.0) -> bool:
	if roll < 0.0:
		roll = randf()
	var night := not _clock_is_day()
	match k:
		0:
			_jail_day()
			return true
		1:
			if night:
				_lair_say("Уже ночь.")
				return false
			_advance_clock_to(NIGHT_START)
			_lair_say("Стемнело. Надзиратель клюёт носом у двери.")
			return true
		2:
			var cost := _jail_bribe_cost()
			if int(stash["coins"]) + bank < cost:
				_lair_say("Надзиратель хочет %d монет, а у тебя (под полом и в тайнике) меньше." % cost)
				return false
			# сначала платит друг из тайника под полом, потом из основного
			var from_stash := mini(cost, int(stash["coins"]))
			stash["coins"] = int(stash["coins"]) - from_stash
			bank -= cost - from_stash
			if roll < 0.7:
				_jail_free("Надзиратель взял %d монет и «забыл» запереть дверь. Ты на свободе." % cost, true)
			else:
				jail["days"] = int(jail["days"]) + 1
				_save()
				_lair_say("Надзиратель взял деньги и донёс начальству: срок на день больше.")
			return roll < 0.7
		3:
			if not night:
				_lair_say("Днём надзиратель не спит. Ключ можно стащить только ночью.")
				return false
			if roll < 0.45 + 0.15 * float(_up("fingers")):
				_jail_free("Ключ снят с пояса спящего надзирателя. Ты выскользнул из зиндана!", true)
				return true
			jail["days"] = int(jail["days"]) + 2
			_advance_clock_to(DAY_START)
			_save()
			_lair_say("Надзиратель проснулся и схватил тебя за руку: срок больше на 2 дня.")
			return false
		4:
			if not night:
				_lair_say("Копать можно только ночью, когда никто не слышит.")
				return false
			_advance_clock_to(DAY_START)
			if roll < 0.2:
				jail["dig"] = 0
				jail["days"] = int(jail["days"]) + 2
				_save()
				_lair_say("Утром нашли подкоп и засыпали. Срок больше на 2 дня.")
				return false
			jail["dig"] = int(jail["dig"]) + 1
			if int(jail["dig"]) >= DIG_NIGHTS:
				_jail_free("Последняя ночь с ложкой: лаз выведен к арыку. Ты сбежал!", true)
				return true
			_jail_day(false)
			_lair_say("Ночь с ложкой: подкоп %d из %d. Днём его прикрываешь соломой." % [jail["dig"], DIG_NIGHTS])
			return true
	return false


# прошёл день в зиндане: срок меньше, голод больше, из логова тащат
func _jail_day(skip_clock: bool = true) -> void:
	if skip_clock:
		_advance_clock_to(DAY_START)
	hunger = maxf(0.0, hunger - 25.0)
	var lost := bank / 10
	bank -= lost
	jail["days"] = int(jail["days"]) - 1
	jail["served"] = int(jail["served"]) + 1
	_scribe_day()
	var msg := "День в зиндане: баланда и сырость. Из тайника растащили %d." % lost
	if int(jail["served"]) >= JAIL_ROB_DAY and not jail["robbed"]:
		jail["robbed"] = true
		_rob_lair()
		msg += " Логово обнесли: осталось только то, что под полом."
	if int(jail["days"]) <= 0:
		_jail_free(msg + " Срок вышел, вора отпустили.", false)
		return
	_save()
	_lair_say(msg)


func _rob_lair() -> void:
	bank = 0
	furn_stock = {}
	placed = {}
	hot_slots = []
	for b in blades_own.keys():
		if not _stash_has("blade", b):
			blades_own.erase(b)
	if "uniform" in clothes_own and not _stash_has("cloth", "uniform"):
		clothes_own.erase("uniform")
		if worn["body"] == "uniform":
			worn["body"] = ""


func _jail_free(msg: String, escaped: bool) -> void:
	jail = null
	if escaped:
		heat += 2
	_save()
	_lair_say(msg)


func _draw_jail_room(c: CanvasItem) -> void:
	# сырая яма зиндана: глиняные стены, решётка наверху, надзиратель
	c.draw_rect(Rect2(36, 150, 672, 432), Color("2a1e18"))
	for y in range(160, 580, 22):
		for x in range(40 + (y / 22 % 2) * 20, 704, 44):
			c.draw_rect(Rect2(x, y, 40, 18), Color("3a2a20"))
	c.draw_rect(Rect2(250, 150, 240, 60), Color("0e0a08"))
	for k in 7:
		c.draw_rect(Rect2(262 + k * 34, 150, 6, 60), Color("6a6a76"))
	c.draw_rect(Rect2(36, 500, 672, 82), Color("4a3a2a"))
	Pix.spr(c, "kurpacha", Vector2(170, 530), 3)
	Pix.shadow(c, Vector2(372, 517), 22.0, 0.5)
	Pix.spr(c, "rig:%s:down:idle" % _hero_style(), Vector2(372, 520), 3, int(hero.t * 2.0) % 2)
	var night := not _clock_is_day()
	Pix.spr(c, "rig:watch:down:%s" % ("idle"), Vector2(600, 470), 3, 0)
	if night:
		c.draw_string(ThemeDB.fallback_font, Vector2(622, 380), "z z", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.8, 0.9, 1.0, 0.8))
	for k in int(jail["dig"]):
		c.draw_circle(Vector2(110 + k * 26, 560), 9.0, Color("0e0a08"))


func _draw_jail_panel(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var gold := Color("f4d03f")
	c.draw_string(f, Vector2(40, 72), "Зиндан", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("e07060"))
	c.draw_string(f, Vector2(42, 108), "Яма под крепостью. Осталось сидеть: %s" % _days(int(jail["days"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.75))
	_draw_sun_icon(c, Vector2(560, 60))
	c.draw_string(f, Vector2(584, 66), "день %d, %s" % [day_n, _clock_text()], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.75))
	c.draw_rect(Rect2(36, 600, 672, 54), Color(0, 0, 0, 0.55))
	c.draw_string(f, Vector2(56, 637), "В тайнике %d, под полом %d.  Сытость %d" % [bank, stash["coins"], int(hunger)], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, gold)
	if lair_msg_t > 0.0:
		c.draw_multiline_string(f, Vector2(36, 676), lair_msg, HORIZONTAL_ALIGNMENT_LEFT, 680.0, 16, -1, Color(1, 0.95, 0.8, clampf(lair_msg_t, 0.0, 1.0)))
	c.draw_rect(Rect2(734, 70, 524, 640), Color(0.05, 0.03, 0.06, 0.86))
	c.draw_rect(Rect2(734, 70, 524, 640), Color("a03a2a"), false, 2.0)
	c.draw_string(f, Vector2(754, 116), "Что делать?", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e8d2a0"))
	var night := not _clock_is_day()
	var rows := [
		["Отсидеть день", "Срок −1, сытость −25, из тайника тащат десятую часть"],
		["Дождаться ночи", "Ночью надзиратель засыпает" if not night else "Уже ночь: можно действовать"],
		["Подкупить надзирателя: %d" % _jail_bribe_cost(), "Платит друг из-под пола, потом из тайника. Может и донести"],
		["Украсть ключ у спящего", "Только ночью. Поймают — срок +2 дня" if not night else "Ловкие пальцы помогают. Поймают — срок +2 дня"],
		["Копать ложкой: %d из %d ночей" % [jail["dig"], DIG_NIGHTS], "Только ночью. Найдут подкоп — срок +2 дня"],
	]
	for i in rows.size():
		var r := Rect2(744, 140 + i * 70, 504, 62)
		if i == lair_sel:
			c.draw_rect(r, Color(1, 0.85, 0.4, 0.12))
			c.draw_rect(r, gold, false, 2.0)
		var dim: bool = (i in [3, 4] and not night)
		c.draw_string(f, Vector2(r.position.x + 16, r.position.y + 26), "%d  %s" % [i + 1, rows[i][0]], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.45 if dim else 0.95))
		c.draw_string(f, Vector2(r.position.x + 40, r.position.y + 48), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, 450.0, 14, Color(1, 1, 1, 0.55))
	var warn := "Просидишь %d дня и больше — логово обнесут. Спрятанное под полом уцелеет." % JAIL_ROB_DAY
	if jail["robbed"]:
		warn = "Логово уже обнесли. Уцелело только то, что под полом."
	c.draw_multiline_string(f, Vector2(754, 520), warn, HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color("ff9a7a"))
	c.draw_string(f, Vector2(754, 690), "W/S или 1–5 выбор   E действие", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.5))


func _draw_stash_panel(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var gold := Color("f4d03f")
	c.draw_rect(Rect2(734, 70, 524, 640), Color(0.05, 0.03, 0.06, 0.82))
	c.draw_rect(Rect2(734, 70, 524, 640), Color("a06a3a"), false, 2.0)
	c.draw_rect(Rect2(734, 70, 524, 6), Color("1f6f78"))
	c.draw_string(f, Vector2(754, 116), "Тайник под полом", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e8d2a0"))
	c.draw_string(f, Vector2(734, 116), "Tab — огород", HORIZONTAL_ALIGNMENT_RIGHT, 504.0, 14, Color(1, 1, 1, 0.5))
	var ent := _stash_entries()
	var rows := _stash_rows()
	for i in ent.size():
		var e: Dictionary = ent[i]
		var r: Rect2 = rows[i]
		if i == stash_sel:
			c.draw_rect(r, Color(1, 0.85, 0.4, 0.12))
			c.draw_rect(r, gold, false, 2.0)
		if e.has("coins"):
			Pix.spr_center(c, "coin", Vector2(r.position.x + 32, r.position.y + 23), 3)
			c.draw_string(f, Vector2(r.position.x + 66, r.position.y + 20), "Спрятать 50 монет под пол" if int(e["coins"]) > 0 else "Достать 50 монет из-под пола", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.95))
			c.draw_string(f, Vector2(r.position.x + 66, r.position.y + 38), "под полом %d из %d" % [stash["coins"], STASH_COINS], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.55))
			continue
		var hid := _stash_has(e["type"], e["id"])
		var nm: String = BLADES[e["id"]]["name"] if e["type"] == "blade" else CLOTHES[e["id"]]["name"]
		if e["type"] == "blade":
			Pix.weapon(c, WEAPONS[e["id"]]["spr"], Vector2(r.position.x + 10, r.position.y + 23), 0.0, 2)
		else:
			Pix.spr_center(c, "c_" + String(e["id"]), Vector2(r.position.x + 32, r.position.y + 23), 2)
		c.draw_string(f, Vector2(r.position.x + 66, r.position.y + 20), nm, HORIZONTAL_ALIGNMENT_LEFT, 330.0, 18, Color(1, 1, 1, 0.95))
		c.draw_string(f, Vector2(r.position.x + 66, r.position.y + 38), "под полом — E достать" if hid else "на виду — E спрятать", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("7ee0a0") if hid else Color("e8a23a"))
	var dy: float = rows[rows.size() - 1].end.y + 8.0
	c.draw_string(f, Vector2(754, dy + 16), "Мест под полом: %d из %d.  Розыск: %d" % [stash["items"].size(), STASH_SLOTS, heat], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("7ec8d0"))
	c.draw_multiline_string(f, Vector2(754, dy + 38), "После шумных забегов стража может прийти с обыском (шанс сейчас %d%%). Спросит про клинки с вязью, форму стражника, краденую мебель и деньги больше %d. Спрятанное под полом не найдут. Клинок под полом в забег не берётся." % [int(_inspect_chance() * 100.0), BIG_MONEY], HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.85))


func _draw_inspect(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var qd: Dictionary = inspect["q"][inspect["i"]]
	var r := Rect2(734, 70, 524, 640)
	c.draw_rect(r, Color(0.08, 0.02, 0.02, 0.95))
	c.draw_rect(r, Color("e0453a"), false, 3.0)
	c.draw_string(f, Vector2(754, 116), "Обыск! Вопрос %d из %d" % [int(inspect["i"]) + 1, inspect["q"].size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ff9a7a"))
	Pix.spr(c, "rig:guard:down:alert", Vector2(800, 260), 3, 1)
	c.draw_multiline_string(f, Vector2(850, 170), "Стражник: «%s»" % qd["text"], HORIZONTAL_ALIGNMENT_LEFT, 390.0, 18, -1, Color("ffd8b0"))
	for k in 3:
		var ry := 300 + k * 60
		var ch := _answer_chance(qd, k)
		c.draw_rect(Rect2(744, ry, 504, 52), Color(1, 1, 1, 0.05))
		c.draw_string(f, Vector2(760, ry + 32), "%d  %s" % [k + 1, qd["ans"][k][0]], HORIZONTAL_ALIGNMENT_LEFT, 360.0, 18, Color(1, 1, 1, 0.92))
		var wc := Color("7ee0a0") if ch >= 0.55 else (Color("e8c060") if ch >= 0.3 else Color("e07060"))
		c.draw_string(f, Vector2(744, ry + 32), _chance_word(ch), HORIZONTAL_ALIGNMENT_RIGHT, 490.0, 14, wc)
	c.draw_multiline_string(f, Vector2(754, 520), "Не поверят — вещь заберут. Два провала или форма стражника — зиндан. Розыск %d: каждый уровень отнимает 5%% доверия." % heat, HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.75))


# ---------- огород и запасы ----------

func _garden_open() -> bool:
	return "garden" in rooms_open


func _ensure_beds() -> void:
	while beds.size() < BEDS:
		beds.append({"crop": "", "grow": 0, "dry": 0, "watered": 0, "rot": false})


# прожить дни огорода до сегодняшнего: политое растёт, сухое вянет и гниёт, запасы портятся
func _garden_sync() -> String:
	var news := []
	while garden_day < day_n:
		var d := garden_day
		garden_day += 1
		for an in pen:
			if int(an["hid"]) > 0:
				an["hid"] = int(an["hid"]) - 1
				if int(an["hid"]) == 0:
					news.append("у %s снова видна примета (%s)" % [ANIMALS[an["kind"]]["name"].to_lower(), ANIMALS[an["kind"]]["mark"]])
		for b in beds:
			if b["crop"] == "" or b["rot"] or int(b["grow"]) >= int(CROPS[b["crop"]]["days"]):
				continue
			if int(b["watered"]) >= d:
				b["grow"] = int(b["grow"]) + 1
				b["dry"] = 0
			else:
				b["dry"] = int(b["dry"]) + 1
				if int(b["dry"]) >= 2:
					b["rot"] = true
					news.append("%s на грядке сгнила без полива" % CROPS[b["crop"]]["name"].to_lower())
		var keep := PANTRY_DAYS + (2 if _has_furn("dastarkhan") else 0) + (1 if _pen_has("cat") else 0)
		var fresh := []
		for it in pantry:
			if garden_day - int(it["day"]) > keep:
				news.append("в запасах испортилась %s" % CROPS[it["id"]]["name"].to_lower())
			else:
				fresh.append(it)
		pantry = fresh
	if not news.is_empty():
		var m := "Огород: " + ", ".join(news) + "."
		if mode == "lair":
			_lair_say(m)
		return m
	return ""


func _bed_state(b: Dictionary) -> String:
	if b["crop"] == "":
		return "empty"
	if b["rot"]:
		return "rot"
	if int(b["grow"]) >= int(CROPS[b["crop"]]["days"]):
		return "ripe"
	return "grow"


func _garden_act(i: int) -> bool:
	_ensure_beds()
	if not _garden_open():
		_lair_say("Огорода пока нет: расчисти дворик во вкладке «Дом».")
		return false
	if i == BEDS:
		return _eat_pantry()
	var b: Dictionary = beds[i]
	match _bed_state(b):
		"empty":
			var cr: Dictionary = CROPS[seed_pick]
			if bank < int(cr["seed"]):
				_lair_say("Семена стоят %d монет." % cr["seed"])
				return false
			bank -= int(cr["seed"])
			beds[i] = {"crop": seed_pick, "grow": 0, "dry": 0, "watered": day_n, "rot": false}
			_save()
			_lair_say("Посадил: %s. Поливай каждый день, созреет через %s." % [cr["name"].to_lower(), _days(int(cr["days"]))])
			return true
		"grow":
			if int(b["watered"]) >= day_n:
				_lair_say("Сегодня уже полито.")
				return false
			b["watered"] = day_n
			_save()
			_lair_say("Полил: %s. Осталось расти %s." % [CROPS[b["crop"]]["name"].to_lower(), _days(int(CROPS[b["crop"]]["days"]) - int(b["grow"]))])
			return true
		"ripe":
			pantry.append({"id": b["crop"], "day": day_n})
			_lair_say("Собрал: %s. Лежит в запасах, но испортится через %s." % [CROPS[b["crop"]]["name"].to_lower(), _days(PANTRY_DAYS + (2 if _has_furn("dastarkhan") else 0))])
			beds[i] = {"crop": "", "grow": 0, "dry": 0, "watered": 0, "rot": false}
			_save()
			return true
		"rot":
			beds[i] = {"crop": "", "grow": 0, "dry": 0, "watered": 0, "rot": false}
			_save()
			_lair_say("Выкопал сгнившее. Грядка снова пустая.")
			return true
	return false


# поесть из запасов: самое сытное, которое скорее испортится
func _eat_pantry() -> bool:
	if pantry.is_empty():
		_lair_say("Запасы пусты. Собери урожай с грядок.")
		return false
	if hunger >= 99.0:
		_lair_say("Ты сыт.")
		return false
	var best := 0
	for k in pantry.size():
		if int(pantry[k]["day"]) < int(pantry[best]["day"]):
			best = k
	var it: Dictionary = pantry[best]
	pantry.remove_at(best)
	hunger = minf(100.0, hunger + float(CROPS[it["id"]]["fill"]))
	_save()
	_lair_say("Съел из запасов: %s. Сытость %d." % [CROPS[it["id"]]["name"].to_lower(), int(hunger)])
	return true


func _update_garden() -> void:
	_ensure_beds()
	var n := BEDS + 1
	if _jp(KEY_W) or _jp(KEY_UP):
		garden_sel = (garden_sel - 1 + n) % n
	if _jp(KEY_S) or _jp(KEY_DOWN):
		garden_sel = (garden_sel + 1) % n
	var num: int = inp["num"]
	if num >= 1 and num <= 3:
		seed_pick = ["sabzi", "piyoz", "qovun"][num - 1]
	if inp["interact"]:
		_garden_act(garden_sel)
	elif inp["roll"]:
		daytime = _clock_is_day()
		_new_run()


func _draw_garden_panel(c: CanvasItem) -> void:
	_ensure_beds()
	var f := ThemeDB.fallback_font
	var gold := Color("f4d03f")
	c.draw_rect(Rect2(734, 70, 524, 640), Color(0.05, 0.03, 0.06, 0.82))
	c.draw_rect(Rect2(734, 70, 524, 640), Color("a06a3a"), false, 2.0)
	c.draw_rect(Rect2(734, 70, 524, 6), Color("4a8a45"))
	c.draw_string(f, Vector2(754, 116), "Огород во дворике", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e8d2a0"))
	c.draw_string(f, Vector2(734, 116), "Tab — загон", HORIZONTAL_ALIGNMENT_RIGHT, 504.0, 14, Color(1, 1, 1, 0.5))
	if not _garden_open():
		c.draw_multiline_string(f, Vector2(754, 160), "Огорода пока нет. Расчисти дворик во вкладке «Дом» (%d монет): три грядки под сабзи, лук и дыню." % ROOMS[4]["cost"], HORIZONTAL_ALIGNMENT_LEFT, 486.0, 17, -1, Color(1, 1, 1, 0.8))
		return
	for i in BEDS + 1:
		var r := Rect2(744, 130 + i * 62, 504, 56)
		if i == garden_sel:
			c.draw_rect(r, Color(1, 0.85, 0.4, 0.12))
			c.draw_rect(r, gold, false, 2.0)
		if i == BEDS:
			c.draw_string(f, Vector2(r.position.x + 16, r.position.y + 24), "Поесть из запасов", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 1, 1, 0.95))
			var names := []
			for it in pantry:
				var keep := PANTRY_DAYS + (2 if _has_furn("dastarkhan") else 0)
				names.append("%s (%d д.)" % [CROPS[it["id"]]["name"].to_lower(), maxi(0, keep - (day_n - int(it["day"])))])
			c.draw_string(f, Vector2(r.position.x + 16, r.position.y + 45), "пусто" if names.is_empty() else ", ".join(names), HORIZONTAL_ALIGNMENT_LEFT, 480.0, 13, Color(1, 1, 1, 0.55))
			continue
		var b: Dictionary = beds[i]
		var st := _bed_state(b)
		# грядка: земля и ростки
		c.draw_rect(Rect2(r.position.x + 10, r.position.y + 14, 48, 30), Color("5a3a1c"))
		if st in ["grow", "ripe"]:
			var gfrac := float(b["grow"]) / float(CROPS[b["crop"]]["days"])
			for k in 3:
				var hgt := 6.0 + 14.0 * gfrac
				c.draw_line(Vector2(r.position.x + 18 + k * 14, r.position.y + 40), Vector2(r.position.x + 18 + k * 14, r.position.y + 40 - hgt), Color("4a8a45") if b["dry"] == 0 else Color("a8a040"), 3.0)
				if st == "ripe":
					c.draw_circle(Vector2(r.position.x + 18 + k * 14, r.position.y + 40 - hgt), 4.0, Color("e8a23a") if b["crop"] != "qovun" else Color("e0d050"))
		elif st == "rot":
			c.draw_rect(Rect2(r.position.x + 14, r.position.y + 30, 40, 8), Color("3a3020"))
		var title := "Грядка %d: пусто" % (i + 1)
		var sub := "E — посадить: %s (семена %d)   1 сабзи · 2 лук · 3 дыня" % [CROPS[seed_pick]["name"].to_lower(), CROPS[seed_pick]["seed"]]
		var sc := Color(1, 1, 1, 0.55)
		match st:
			"grow":
				title = "Грядка %d: %s, растёт %d из %d" % [i + 1, CROPS[b["crop"]]["name"].to_lower(), b["grow"], CROPS[b["crop"]]["days"]]
				var dry_today: bool = int(b["watered"]) < day_n
				sub = ("E — полить (сегодня не полито)" if dry_today else "сегодня полито") + ("   вянет!" if int(b["dry"]) > 0 else "")
				sc = Color("e8a23a") if dry_today else Color("7ee0a0")
			"ripe":
				title = "Грядка %d: %s созрела" % [i + 1, CROPS[b["crop"]]["name"].to_lower()]
				sub = "E — собрать урожай"
				sc = Color("7ee0a0")
			"rot":
				title = "Грядка %d: сгнило без полива" % (i + 1)
				sub = "E — выкопать"
				sc = Color("e07060")
		c.draw_string(f, Vector2(r.position.x + 70, r.position.y + 24), title, HORIZONTAL_ALIGNMENT_LEFT, 420.0, 18, Color(1, 1, 1, 0.95))
		c.draw_string(f, Vector2(r.position.x + 70, r.position.y + 45), sub, HORIZONTAL_ALIGNMENT_LEFT, 425.0, 13, sc)
	c.draw_multiline_string(f, Vector2(754, 400), "Поливай каждый день: два дня без воды — урожай сгнил. Собранное лежит в запасах %s (дастархан даёт ещё 2) и бесплатно кормит вора." % _days(PANTRY_DAYS), HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.8))


# ---------- животные и загон ----------

func _pen_cap() -> int:
	return PEN_CAP if "pen" in rooms_open else 1


func _pen_has(kind: String) -> bool:
	for a in pen:
		if a["kind"] == kind:
			return true
	return false


# уведённые животные идут за вором гуськом
func _update_pets(dt: float) -> void:
	var lead: Vector2 = hero.pos
	for k in hero.pets.size():
		var a: Dictionary = hero.pets[k]
		var gap := 46.0 if a["kind"] != "camel" else 70.0
		var to: Vector2 = lead - a["pos"]
		# запас, чтобы животное не дёргалось между «идёт» и «стоит»
		if to.length() > gap + (0.0 if a.get("walk", false) else 14.0):
			var step := minf(to.length() - gap, 320.0 * dt)
			var np: Vector2 = _slide(a["pos"], to.normalized() * step, 10.0)
			# застрял за прилавком: животное протискивается напрямую
			if np.distance_to(a["pos"]) < step * 0.4:
				np = a["pos"] + to.normalized() * step
			a["pos"] = np
			a["walk"] = true
		else:
			a["walk"] = false
		a["face"] = 1 if to.x >= 0.0 else -1
		lead = a["pos"]


func _draw_pet(a: Dictionary) -> void:
	var pos: Vector2 = a["pos"]
	var bob := Vector2(0, -absf(sin(time * 12.0)) * 3.0) if a.get("walk", false) else Vector2.ZERO
	Pix.shadow(world, pos + Vector2(0, -3), 18.0 if a["kind"] != "camel" else 34.0, 0.4)
	Pix.spr(world, "a_" + String(a["kind"]), pos + bob, 3, int(time * 8.0) % 2 if a.get("walk", false) else 0, int(a.get("face", 1)) < 0)


func _pen_hide_mark(i: int) -> bool:
	var a: Dictionary = pen[i]
	var an: Dictionary = ANIMALS[a["kind"]]
	if int(a["hid"]) != 0:
		_lair_say("Примета уже скрыта.")
		return false
	if bank < int(an["cover_cost"]):
		_lair_say("Нужно %d монет." % an["cover_cost"])
		return false
	bank -= int(an["cover_cost"])
	a["hid"] = int(an["cover_days"])
	_save()
	if int(an["cover_days"]) < 0:
		_lair_say("%s: %s. Теперь не узнать." % [an["name"], an["cover"]])
	else:
		_lair_say("%s: %s. Примета скрыта на %s, потом проступит." % [an["name"], an["cover"], _days(int(an["cover_days"]))])
	return true


# продать скупщику; с видной приметой хозяин узнаёт своё
func _pen_sell(i: int) -> bool:
	var a: Dictionary = pen[i]
	var an: Dictionary = ANIMALS[a["kind"]]
	pen.remove_at(i)
	pen_sel = clampi(pen_sel, 0, maxi(0, pen.size() - 1))
	if int(a["hid"]) == 0:
		heat += 2
		_save()
		_lair_say("На скотном рынке %s узнал своего: %s! Животное вернули хозяину, денег нет, розыск растёт." % [a["owner"], an["mark"]])
		return false
	bank += int(an["price"])
	_save()
	_lair_say("Продал скупщику: %s за %d монет." % [an["name"].to_lower(), an["price"]])
	return true


func _update_pen() -> void:
	var n := maxi(1, pen.size())
	if _jp(KEY_W) or _jp(KEY_UP):
		pen_sel = (pen_sel - 1 + n) % n
	if _jp(KEY_S) or _jp(KEY_DOWN):
		pen_sel = (pen_sel + 1) % n
	if not pen.is_empty():
		pen_sel = clampi(pen_sel, 0, pen.size() - 1)
		if inp["interact"] or inp["num"] == 1:
			_pen_hide_mark(pen_sel)
		elif inp["num"] == 2:
			_pen_sell(pen_sel)
			return
	if inp["roll"]:
		daytime = _clock_is_day()
		_new_run()


func _draw_pen_panel(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var gold := Color("f4d03f")
	c.draw_rect(Rect2(734, 70, 524, 640), Color(0.05, 0.03, 0.06, 0.82))
	c.draw_rect(Rect2(734, 70, 524, 640), Color("a06a3a"), false, 2.0)
	c.draw_rect(Rect2(734, 70, 524, 6), Color("c8a060"))
	c.draw_string(f, Vector2(754, 116), "Загон (%d из %d)" % [pen.size(), _pen_cap()], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e8d2a0"))
	c.draw_string(f, Vector2(734, 116), "Tab — оружие", HORIZONTAL_ALIGNMENT_RIGHT, 504.0, 14, Color(1, 1, 1, 0.5))
	if pen.is_empty():
		var t := "Пусто. На Базаре можно увести пса чайханщика, кошку медника или верблюда караванщика (E рядом с животным). Они пойдут следом; сдай добычу, и животное окажется здесь."
		if not "pen" in rooms_open:
			t += " Без загона в подвале поместится одно, загон на четыре головы строится во вкладке «Дом»."
		c.draw_multiline_string(f, Vector2(754, 160), t, HORIZONTAL_ALIGNMENT_LEFT, 486.0, 17, -1, Color(1, 1, 1, 0.8))
		return
	for i in pen.size():
		var a: Dictionary = pen[i]
		var an: Dictionary = ANIMALS[a["kind"]]
		var r := Rect2(744, 130 + i * 92, 504, 86)
		if i == pen_sel:
			c.draw_rect(r, Color(1, 0.85, 0.4, 0.12))
			c.draw_rect(r, gold, false, 2.0)
		Pix.spr(c, "a_" + String(a["kind"]), Vector2(r.position.x + 44, r.position.y + 76), 3 if a["kind"] != "camel" else 3)
		var hid := int(a["hid"])
		c.draw_string(f, Vector2(r.position.x + 96, r.position.y + 24), "%s (хозяин: %s)" % [an["name"], a["owner"]], HORIZONTAL_ALIGNMENT_LEFT, 400.0, 18, Color(1, 1, 1, 0.95))
		var ms := "примета видна: %s" % an["mark"]
		var mc := Color("e07060")
		if hid < 0:
			ms = "примета убрана навсегда"
			mc = Color("7ee0a0")
		elif hid > 0:
			ms = "примета скрыта ещё %s" % _days(hid)
			mc = Color("e8a23a")
		c.draw_string(f, Vector2(r.position.x + 96, r.position.y + 45), ms, HORIZONTAL_ALIGNMENT_LEFT, 400.0, 14, mc)
		c.draw_string(f, Vector2(r.position.x + 96, r.position.y + 66), an["use"], HORIZONTAL_ALIGNMENT_LEFT, 400.0, 13, Color(1, 1, 1, 0.55))
		if i == pen_sel:
			var cost := "бесплатно" if int(an["cover_cost"]) == 0 else "%d монет" % an["cover_cost"]
			c.draw_string(f, Vector2(r.position.x + 96, r.position.y + 82), "E — %s (%s)   2 — продать скупщику за %d" % [an["cover"], cost, an["price"]], HORIZONTAL_ALIGNMENT_LEFT, 400.0, 12, gold)
	c.draw_multiline_string(f, Vector2(754, 520), "Стража ищет пропавших животных по приметам: на обыске чужое животное с видной приметой заберут, а вора посадят в зиндан. Скупщик тоже смотрит на приметы.", HORIZONTAL_ALIGNMENT_LEFT, 486.0, 15, -1, Color(1, 1, 1, 0.8))


# ---------- сюжет ----------
# Подача короткими сценами в логове между забегами и находками в районах (письма).
# Герой — сирота с базара и сын убитого эмира Данияла; Зулмат-бек взял трон в ночь переворота
# и сам убил мать героя (перстень с чёрным камнем и львом). Скупщик Ходжа Салим, вырастивший героя,
# за деньги открыл тогда ворота сада. Друг-сирота Карим и служанка дворца Нигора помогают.
# Все имена, кроме имени героя, вымышленные.

const STORY_ORDER := ["fence_intro", "seal", "friend", "letter_bazaar", "letter_registan", "letter_mahalla", "letter_shahizinda", "maid", "betrayal", "palace", "end_throne", "end_rob"]
const STORY_SCENES := {
	"prologue": {"title": "Воспоминание", "art": "coup", "lines": [
		["", "Мне было шесть. В ту ночь над дворцом эмира стояло зарево."],
		["Мать", "Тише, {name}. Сиди в сундуке и не дыши, что бы ни случилось."],
		["", "Через щель я видел людей с саблями. Впереди шёл человек с перстнем: чёрный камень и золотой лев."],
		["", "Мать заслонила сундук собой. Больше я её не видел."],
		["", "Утром меня подобрал на базаре скупщик Ходжа Салим. От той ночи остался только медальон на шее."]]},
	"fence_intro": {"title": "Скупщик", "lines": [
		["Ходжа Салим", "Ну что, {name}, принёс? Помни, кто кормил тебя под своим прилавком."],
		["Ходжа Салим", "И не свети тем медальоном на базаре. Люди эмира не любят старых печатей."],
		["", "Странно: раньше он никогда не говорил о медальоне."]]},
	"seal": {"title": "Печать на медальоне", "lines": [
		["Мирзо-домла", "Покажи-ка медальон... Руки дрожат, прости старика."],
		["Мирзо-домла", "Это печать эмира Данияла. Её носили только его жена, бегим Ширин, и их сын."],
		["Мирзо-домла", "Того мальчика искали десять лет. Бегим, говорят, похоронена на Шахи-Зинде, без имени на камне."],
		["", "Значит, я сын убитого эмира. А нынешний эмир Зулмат-бек взял трон той ночью."],
		["", "Шахи-Зинда открыта: в строке «Выйти на дело» выбери её клавишами A/D."]]},
	"friend": {"title": "Старый друг", "lines": [
		["Карим", "{name}! Это я, Карим. Помнишь, мы вместе таскали лепёшки у тандыра?"],
		["Карим", "Слышал, ты теперь берёшься за большие дела. Возьми меня: я свистну, и стража побежит за мной."],
		["", "Карим иногда будет ждать в начале забега. G — он отвлечёт стражу шумом. Но он не всегда рядом."]]},
	"letter_bazaar": {"title": "Находка: долговая книга", "lines": [
		["Долговая книга из хранилища", "«Ночь новолуния. Х. С. — за ворота дворцового сада — 300 золотых». Имя кто-то зачеркнул, но буквы видны."]]},
	"letter_registan": {"title": "Находка: летопись медресе", "lines": [
		["Летопись медресе", "«В ночь смуты эмир Даниял пал у тронного зала. Бегим Ширин с сыном бежала к Шахи-Зинде. Сына так и не нашли.»"]]},
	"letter_mahalla": {"title": "Находка: расписка сборщика", "lines": [
		["Расписка сборщика податей", "«Выдано по слову эмира Зулмат-бека: Ходже Салиму, скупщику с базара, за отворённые ворота сада. Пусть молчит.»"]]},
	"letter_shahizinda": {"title": "Письмо матери", "lines": [
		["Письмо матери", "«{name}, если ты читаешь это, ты жив. Медальон — твоя печать. Тот, кто придёт за нами, носит перстень с чёрным камнем и львом.»"],
		["Письмо матери", "«Не мсти сгоряча. Найди Нигору во дворце: она поможет.»"]]},
	"maid": {"title": "Служанка из дворца", "lines": [
		["Нигора", "Меня прислал Карим. Я служу во дворце, мою полы в гареме."],
		["Нигора", "Я помню бегим Ширин. Она учила меня грамоте. У тебя её глаза."],
		["Нигора", "Добудь связку ключей начальника ночной стражи, и я открою калитку гарема изнутри. Вот план залов."]]},
	"betrayal": {"title": "Ворота сада", "lines": [
		["", "Ходжа Салим пришёл за своей долей, как обычно."],
		["{name}", "Ворота сада в ту ночь открыл ты. За триста золотых."],
		["Ходжа Салим", "Я был нищим, а мне сказали, что никто не умрёт... Потом я нашёл тебя и растил, чтобы хоть что-то искупить."]],
		"choice": [["Простить", "spare"], ["Убить", "kill"]],
		"after": {"spare": [["Ходжа Салим", "Я не забуду. Когда придёт час, городские ворота будут открыты для тебя."]],
			"kill": [["", "Скупщик больше никому не откроет ворот. Но и тебе открыть их теперь некому."]]}},
	"palace": {"title": "Калитка гарема", "lines": [
		["Нигора", "Ключи у тебя? Тогда в полночь калитка гарема будет открыта."],
		["", "Дворец эмира открыт: в строке «Выйти на дело» выбери его клавишами A/D."]]},
}
const STORY_STYLES := {"Мать": "trader_w", "Ходжа Салим": "merchant", "Мирзо-домла": "elder", "Карим": "citizen2", "Нигора": "trader_w", "Зулмат-бек": "emir"}
# финалы: основа + слова скупщика (пощадил или нет) + последняя строка
const ENDINGS := {
	"end_throne": {"title": "Трон Самарканда", "lines": [
		["", "Зулмат-бек лежит у подножия трона. Перстень с чёрным камнем и золотым львом у меня."],
		["Нигора", "Стража бросает сабли. Старые слуги помнят эмира Данияла и узнают его печать."]],
		"spare": ["Ходжа Салим", "Я сдержал слово: ворота открыты, и базар на твоей стороне."],
		"kill": ["", "Скупщика больше нет, и город принимает меня настороженно. Доверие придётся заслужить."],
		"last": [["Мирзо-домла", "{name}, сын Данияла, теперь ты эмир Самарканда. Правь лучше того, кто правил до тебя."],
			["", "Конец истории. Но город остаётся: выходи на дело, как прежде, теперь уже по своим улицам."]]},
	"end_rob": {"title": "Дорога в Бухару", "lines": [
		["", "Перстень Зулмат-бека у меня, а он и не заметил. Утром он проснётся без печати и без казны."],
		["Нигора", "Беги, {name}. Без перстня он не эмир: ни мулла, ни купцы не признают его указов."]],
		"spare": ["Ходжа Салим", "Караван в Бухару уходит на рассвете. Караванщику я сказал, что ты мой племянник."],
		"kill": ["", "Скупщика больше нет: из города пришлось уходить ночью, через стену."],
		"last": [["", "Конец истории. В Бухаре тоже есть базар. А в Самарканд можно вернуться: логово ждёт."]]},
}
const LETTER_SPOTS := {"bazaar": Vector2(14.6, 9.6), "registan": Vector2(11.4, 12.4), "mahalla": Vector2(16.4, 6.6), "shahizinda": Vector2(20.2, 8.4)}
const NAME_MAX := 14


func _story_seen(id: String) -> bool:
	return id in story["seen"]


func _story_cond(id: String) -> bool:
	var lt: Array = story["letters"]
	match id:
		"fence_intro":
			return runs >= 1
		"seal":
			return runs >= 2 and _story_seen("fence_intro")
		"friend":
			return runs >= 3 and _story_seen("seal")
		"maid":
			return _story_seen("letter_registan") or bool(story["keys"])
		"betrayal":
			return _story_seen("letter_bazaar") and _story_seen("letter_mahalla")
		"palace":
			return _story_seen("maid") and bool(story["keys"])
		"end_throne":
			return story.get("ending", "") == "throne"
		"end_rob":
			return story.get("ending", "") == "rob"
	if id.begins_with("letter_"):
		return id.substr(7) in lt
	return false


# сцена в логове: одна за визит, если нет обыска и зиндана
func _story_check() -> void:
	if scene != null or jail != null or inspect != null or hero_name == "":
		return
	for id in STORY_ORDER:
		if not _story_seen(id) and _story_cond(id):
			_story_play(id)
			return


func _story_play(id: String) -> void:
	var sd: Dictionary = _scene_def(id)
	scene = {"id": id, "lines": (sd["lines"] as Array).duplicate(), "i": 0, "choice": sd.get("choice", []), "picked": ""}
	if not _story_seen(id):
		story["seen"].append(id)
	if id == "friend":
		story["friend"] = true
	_save()


func _scene_def(id: String) -> Dictionary:
	if not ENDINGS.has(id):
		return STORY_SCENES[id]
	var ed: Dictionary = ENDINGS[id]
	var ls: Array = (ed["lines"] as Array).duplicate()
	var fk: String = "spare" if story.get("fence", "") == "spare" else "kill"
	ls.append(ed[fk])
	ls.append_array(ed["last"])
	return {"title": ed["title"], "lines": ls, "art": "end"}


func _story_fill(t: String) -> String:
	return t.replace("{name}", hero_name if hero_name != "" else "вор")


# E или Пробел — дальше; в сцене с выбором 1 или 2
func _scene_next() -> void:
	if scene == null:
		return
	var ln: Array = scene["lines"]
	if int(scene["i"]) < ln.size() - 1:
		scene["i"] = int(scene["i"]) + 1
		return
	if not (scene["choice"] as Array).is_empty() and scene["picked"] == "":
		return
	var closed: String = scene["id"]
	scene = null
	_story_check_after(closed)


func _scene_choose(k: int) -> void:
	if scene == null or (scene["choice"] as Array).is_empty() or scene["picked"] != "":
		return
	var ln: Array = scene["lines"]
	if int(scene["i"]) < ln.size() - 1:
		return
	var ch: Array = scene["choice"][clampi(k, 0, 1)]
	scene["picked"] = ch[1]
	if scene["id"] == "betrayal":
		story["fence"] = ch[1]
	var after: Array = STORY_SCENES[scene["id"]]["after"][ch[1]]
	ln.append_array(after)
	scene["i"] = int(scene["i"]) + 1
	_save()


# прочитанное письмо или разговор со служанкой сразу ведёт к следующей сцене, если она готова
func _story_check_after(closed: String) -> void:
	if closed.begins_with("letter_") or closed in ["maid", "betrayal"]:
		_story_check()


# для проверок: пролистать сцену до конца (выбор не делается)
func _scene_skip() -> void:
	for k in 40:
		if scene == null:
			return
		_scene_next()


func _update_scene() -> void:
	var num: int = inp["num"]
	if num >= 1 and num <= 2:
		_scene_choose(num - 1)
	elif inp["interact"] or inp["roll"] or _jp(KEY_ENTER):
		_scene_next()


func _spr_rig_on(c: CanvasItem, style: String, face: float, anim: String, frame: int, pos: Vector2, s: int = 3) -> void:
	var df := _dir_flip(face)
	Pix.spr(c, "rig:%s:%s:%s" % [style, df[0], anim], pos, s, frame, df[1])


func _draw_scene(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	var sd: Dictionary = _scene_def(scene["id"])
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.72))
	var box := Rect2(150, 120, 980, 480)
	c.draw_rect(box, Color(0.07, 0.05, 0.07, 0.96))
	c.draw_rect(box, Color("a06a3a"), false, 3.0)
	c.draw_rect(Rect2(box.position, Vector2(box.size.x, 6)), Color("c0392b"))
	c.draw_string(f, box.position + Vector2(28, 50), sd["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("f4d03f"))
	var ln: Array = scene["lines"][int(scene["i"])]
	var who := _story_fill(String(ln[0]))
	var art := Rect2(box.position + Vector2(28, 74), Vector2(300, 300))
	c.draw_rect(art, Color(0.03, 0.03, 0.06))
	if sd.get("art", "") == "coup":
		_draw_coup_art(c, art)
	elif sd.get("art", "") == "end" and who == "":
		_draw_end_art(c, art, String(scene["id"]))
	elif who != "" and STORY_STYLES.has(who):
		_draw_portrait_bg(c, art)
		_spr_rig_on(c, STORY_STYLES[who], PI / 2.0, "idle", int(time * 2.0) % 2, art.position + Vector2(150, 262), 6)
	elif who == _story_fill("{name}"):
		_draw_portrait_bg(c, art)
		_spr_rig_on(c, _hero_style(), PI / 2.0, "idle", int(time * 2.0) % 2, art.position + Vector2(150, 262), 6)
	else:
		_draw_letter_art(c, art)
	c.draw_rect(art, Color("6e4521"), false, 2.0)
	var tx := box.position.x + 356
	if who != "":
		c.draw_string(f, Vector2(tx, box.position.y + 110), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("7ec8d0"))
	c.draw_multiline_string(f, Vector2(tx, box.position.y + 150), _story_fill(String(ln[1])), HORIZONTAL_ALIGNMENT_LEFT, 590.0, 22, -1, Color(1, 1, 1, 0.95))
	var last: bool = int(scene["i"]) >= (scene["lines"] as Array).size() - 1
	var hint := "E — дальше"
	if last and not (scene["choice"] as Array).is_empty() and scene["picked"] == "":
		var ch: Array = scene["choice"]
		hint = "1 — %s      2 — %s" % [ch[0][0], ch[1][0]]
		c.draw_string(f, Vector2(tx, box.end.y - 70), "Решай сам: это повлияет на концовку.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffb08a"))
	elif last:
		hint = "E — закрыть"
	c.draw_string(f, Vector2(tx, box.end.y - 30), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe9a0"))
	c.draw_string(f, Vector2(box.position.x, box.end.y - 30), "%d / %d" % [int(scene["i"]) + 1, (scene["lines"] as Array).size()], HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 28, 16, Color(1, 1, 1, 0.45))


# финал: вор на троне или вор с караваном под звёздами по дороге в Бухару
func _draw_end_art(c: CanvasItem, r: Rect2, id: String) -> void:
	if id == "end_throne":
		_draw_portrait_bg(c, r)
		c.draw_rect(Rect2(r.position + Vector2(20, 20), Vector2(260, 30)), Color("8a2a2a"))
		for k in 13:
			c.draw_rect(Rect2(r.position + Vector2(24 + k * 20, 26), Vector2(10, 18)), Color("e6b422") if k % 2 == 0 else Color("1f5a8a"))
		Pix.spr(c, "throne", r.position + Vector2(150, 250), 7)
		_spr_rig_on(c, _hero_style(), PI / 2.0, "idle", int(time * 2.0) % 2, r.position + Vector2(150, 232), 5)
		return
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 200)), Color("0b1030"))
	for k in 40:
		var sp := Vector2(fmod(float(k) * 73.1, r.size.x), fmod(float(k) * 37.7, 180.0))
		var tw := 0.5 + 0.5 * sin(time * 2.0 + float(k))
		c.draw_rect(Rect2(r.position + sp, Vector2(2, 2)), Color(1, 1, 0.9, 0.4 + 0.5 * tw))
	c.draw_circle(r.position + Vector2(240, 50), 18.0, Color("f4ecd0"))
	c.draw_circle(r.position + Vector2(248, 46), 16.0, Color("0b1030"))
	c.draw_rect(Rect2(r.position + Vector2(0, 200), Vector2(r.size.x, 100)), Color("6a5030"))
	for k in 5:
		c.draw_circle(r.position + Vector2(30 + k * 60, 222), 30.0, Color("7a5c38"))
	c.draw_rect(Rect2(r.position + Vector2(0, 230), Vector2(r.size.x, 70)), Color("7a5c38"))
	var step := int(time * 4.0) % 2
	Pix.spr(c, "a_camel", r.position + Vector2(110, 258), 5, step)
	_spr_rig_on(c, _hero_style(), 0.0, "walk", int(time * 6.0) % 4, r.position + Vector2(210, 262), 4)


func _draw_portrait_bg(c: CanvasItem, r: Rect2) -> void:
	# тёплый свет очага за спиной говорящего
	for k in 5:
		c.draw_circle(r.position + Vector2(150, 170), 140.0 - k * 24.0, Color(0.9, 0.5, 0.2, 0.05))
	c.draw_rect(Rect2(r.position + Vector2(0, 262), Vector2(r.size.x, r.size.y - 262)), Color("3a2414"))


func _draw_letter_art(c: CanvasItem, r: Rect2) -> void:
	# пожелтевший лист с вязью и печатью
	var pr := Rect2(r.position + Vector2(40, 30), Vector2(220, 240))
	c.draw_rect(pr, Color("e8d6a8"))
	c.draw_rect(pr, Color("9a7a48"), false, 3.0)
	for k in 6:
		_draw_vyaz(c, Vector2(pr.end.x - 18, pr.position.y + 40 + k * 32), 180, 18, 300 + k * 7 + scene["id"].length(), Color("4a2e17"), 2.0)
	c.draw_circle(pr.position + Vector2(50, 210), 18.0, Color("a8282a"))
	c.draw_circle(pr.position + Vector2(50, 210), 11.0, Color("c0392b"))


# ночь переворота: дворец в зареве, мать у сундука, человек с перстнем
func _draw_coup_art(c: CanvasItem, r: Rect2) -> void:
	var o := r.position
	for k in 12:
		c.draw_rect(Rect2(o.x, o.y + k * 14, r.size.x, 14), Color(0.05 + 0.04 * float(k), 0.03 + 0.01 * float(k), 0.08, 1))
	for k in 18:
		c.draw_rect(Rect2(o.x + fmod(float(k) * 73.0, 290.0), o.y + fmod(float(k) * 31.0, 90.0), 2, 2), Color(1, 1, 0.9, 0.7))
	# купол и стены дворца
	c.draw_circle(o + Vector2(150, 150), 46.0, Color("1a1224"))
	c.draw_rect(Rect2(o.x + 60, o.y + 150, 180, 70), Color("1a1224"))
	c.draw_rect(Rect2(o.x + 40, o.y + 110, 14, 110), Color("1a1224"))
	c.draw_rect(Rect2(o.x + 246, o.y + 110, 14, 110), Color("1a1224"))
	# зарево и языки огня
	for k in 7:
		var fx := o.x + 70.0 + float(k) * 26.0
		var hh := 20.0 + 14.0 * sin(time * 6.0 + float(k) * 1.7)
		c.draw_rect(Rect2(fx, o.y + 150 - hh, 12, hh), Color(1.0, 0.45 + 0.1 * float(k % 2), 0.1, 0.8))
	c.draw_rect(Rect2(o.x, o.y + 220, r.size.x, 80), Color("2a1a12"))
	Pix.spr(c, "f_sunduk", o + Vector2(90, 280), 5)
	_spr_rig_on(c, "trader_w", 0.0, "idle", 0, o + Vector2(150, 286), 4)
	_spr_rig_on(c, "captain", PI, "idle", int(time * 2.0) % 2, o + Vector2(250, 286), 4)
	# перстень блестит
	var gl := 0.5 + 0.5 * sin(time * 5.0)
	c.draw_circle(o + Vector2(232, 240), 5.0 + gl * 3.0, Color(0.1, 0.1, 0.1, 1))
	c.draw_circle(o + Vector2(232, 240), 9.0 + gl * 4.0, Color(1, 0.85, 0.3, 0.25 * gl))


# ---------- ввод имени ----------

func _input(event: InputEvent) -> void:
	if not (mode in ["name", "diff"]) or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var ek := event as InputEventKey
	if mode == "diff":
		if ek.keycode == KEY_1 or ek.keycode == KEY_KP_1:
			difficulty = "pickpocket"
		elif ek.keycode == KEY_2 or ek.keycode == KEY_KP_2:
			difficulty = "shadow"
		elif ek.keycode == KEY_ENTER or ek.keycode == KEY_KP_ENTER:
			_diff_input(0 if difficulty == "pickpocket" else 1)
		return
	if ek.keycode == KEY_BACKSPACE:
		_name_input("\b")
	elif ek.keycode == KEY_ENTER or ek.keycode == KEY_KP_ENTER:
		_name_input("\n")
	elif ek.unicode > 0:
		_name_input(String.chr(ek.unicode))


func _name_input(ch: String) -> void:
	if ch == "\b":
		name_buf = name_buf.substr(0, maxi(0, name_buf.length() - 1))
	elif ch == "\n":
		var nm := name_buf.strip_edges()
		if nm == "":
			return
		name_buf = nm
		mode = "diff"
	elif name_buf.length() < NAME_MAX and (ch == " " or ch == "-" or ch.to_upper() != ch.to_lower()):
		name_buf += ch


# выбор сложности после имени: 1 или 2, Enter — выбранная
func _diff_input(k: int) -> void:
	difficulty = ["pickpocket", "shadow"][clampi(k, 0, 1)]
	var nm := name_buf.strip_edges()
	_enter_lair()
	hero_name = nm
	_save()
	_story_play("prologue")


func _draw_diff(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	c.draw_rect(Rect2(0, 0, 1280, 720), Color("0b0710"))
	c.draw_string(f, Vector2(0, 170), "%s, как пойдёшь на дело?" % name_buf.strip_edges(), HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 34, Color("f4d03f"))
	var k := 0
	for id in ["pickpocket", "shadow"]:
		var r := Rect2(190 + k * 470, 240, 430, 260)
		var sel: bool = difficulty == id
		c.draw_rect(r, Color(0.12, 0.08, 0.1))
		c.draw_rect(r, Color("f4d03f") if sel else Color("a06a3a"), false, 3.0 if sel else 2.0)
		c.draw_string(f, r.position + Vector2(24, 50), "%d — %s" % [k + 1, DIFFS[id]["name"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("ffe9a0"))
		c.draw_multiline_string(f, r.position + Vector2(24, 100), DIFFS[id]["desc"], HORIZONTAL_ALIGNMENT_LEFT, 310.0, 20, -1, Color(1, 1, 1, 0.85))
		_spr_rig_on(c, "hero" if id == "pickpocket" else "hero_chapan", PI / 2.0, "idle" if id == "pickpocket" else "sneak", int(time * 2.0) % 2, r.position + Vector2(370, 250), 4)
		k += 1
	c.draw_string(f, Vector2(0, 560), "1 или 2 — выбрать, Enter — начать. Сложность потом не меняется.", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 18, Color(1, 1, 1, 0.55))


func _draw_name(c: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	c.draw_rect(Rect2(0, 0, 1280, 720), Color("0b0710"))
	c.draw_string(f, Vector2(0, 230), "Тень Самарканда", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 52, Color("f4d03f"))
	c.draw_string(f, Vector2(0, 300), "Как зовут вора?", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 26, Color(1, 1, 1, 0.85))
	c.draw_rect(Rect2(440, 330, 400, 60), Color(0.12, 0.08, 0.1))
	c.draw_rect(Rect2(440, 330, 400, 60), Color("a06a3a"), false, 2.0)
	var cur := "_" if int(time * 2.0) % 2 == 0 else " "
	c.draw_string(f, Vector2(0, 372), name_buf + cur, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 30, Color("ffe9a0"))
	c.draw_string(f, Vector2(0, 440), "Введи имя и нажми Enter", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 18, Color(1, 1, 1, 0.5))


# ---------- письма в районах ----------

func _place_letter(dk: String) -> void:
	if not LETTER_SPOTS.has(dk) or dk in story["letters"] or dk in hero.letters:
		return
	var sp: Vector2 = LETTER_SPOTS[dk]
	_prop("letter", sp.x, sp.y, [], false, "letter", {"letter": dk, "label": "Старая бумага", "time": 0.5})


# ---------- друг-сирота Карим ----------

func _spawn_friend() -> void:
	friend = null
	if not bool(story["friend"]) or scn_no_friend:
		return
	if randf() > FRIEND_CHANCE and not friend_force:
		return
	friend = {"pos": hero.pos + Vector2(-50, 10), "cd": 0.0, "go": null, "away": 0.0, "face": 0.0, "walk": false}
	_say("Карим ждёт у начала: G — отвлечь стражу.", 5.0)


func _friend_distract() -> bool:
	if friend == null or float(friend["cd"]) > 0.0 or friend["go"] != null or float(friend["away"]) > 0.0:
		return false
	var dir := Vector2.from_angle(hero.face)
	var tgt: Vector2 = hero.pos + dir * 300.0
	var tt := lvl.tile_of(tgt)
	if not lvl.is_floor(tt.x, tt.y):
		tgt = hero.pos - dir * 300.0
		tt = lvl.tile_of(tgt)
		if not lvl.is_floor(tt.x, tt.y):
			tgt = hero.pos + Vector2(0, 200)
	friend["go"] = tgt
	_float("Карим: «Сейчас!»", hero.pos + Vector2(-60, -110), Color("cfe8ff"))
	return true


func _update_friend(dt: float) -> void:
	if friend == null:
		return
	friend["cd"] = maxf(0.0, float(friend["cd"]) - dt)
	if float(friend["away"]) > 0.0:
		friend["away"] = float(friend["away"]) - dt
		if float(friend["away"]) <= 0.0:
			friend["pos"] = hero.pos + Vector2(-50, 10)
			_float("Карим вернулся", hero.pos + Vector2(-60, -110), Color("cfe8ff"))
		return
	if friend["go"] != null:
		var to: Vector2 = (friend["go"] as Vector2) - (friend["pos"] as Vector2)
		friend["walk"] = true
		friend["face"] = to.angle()
		if to.length() < 12.0:
			# свистит и машет руками: стража бежит на шум, Карим убегает и вернётся позже
			_noise(friend["go"], 7.0)
			_sfx("shout", friend["go"], -2.0, 0.2)
			_float("Эй, стража! Ловите!", friend["go"] + Vector2(-80, -100), Color("ffd08a"))
			friend["go"] = null
			friend["away"] = 8.0
			friend["cd"] = FRIEND_CD
			return
		friend["pos"] = (friend["pos"] as Vector2) + to.normalized() * minf(to.length(), 330.0 * dt)
		return
	var tf: Vector2 = hero.pos - (friend["pos"] as Vector2)
	friend["walk"] = tf.length() > (60.0 if friend.get("walk", false) else 74.0)
	if friend["walk"]:
		friend["face"] = tf.angle()
		friend["pos"] = (friend["pos"] as Vector2) + tf.normalized() * minf(tf.length() - 60.0, 300.0 * dt)


func _draw_friend() -> void:
	if friend == null or float(friend["away"]) > 0.0:
		return
	var walk: bool = friend.get("walk", false)
	Pix.shadow(world, friend["pos"] + Vector2(0, -3), 20.0, 0.45)
	_spr_rig("citizen2", float(friend["face"]), "run" if walk else "idle", int(time * 10.0) % 4 if walk else int(time * 2.0) % 2, friend["pos"])


# ---------- автотест: бот проходит уровень ----------

func _bot_goto(goal: Vector2, speed_sneak: bool = false) -> bool:
	var h := hero
	if h.pos.distance_to(goal) < 30.0:
		inp["move"] = Vector2.ZERO
		return true
	var path := lvl.path(h.pos, goal)
	var dest := goal
	if path.size() > 2:
		dest = lvl.center_of(path[1])
		if h.pos.distance_to(dest) < 16.0 and path.size() > 2:
			dest = lvl.center_of(path[2])
	var d := dest - h.pos
	inp["move"] = d.normalized() if d.length() > 4.0 else Vector2.ZERO
	inp["sneak"] = speed_sneak
	return false


func _bot_step() -> void:
	var h := hero
	inp["move"] = Vector2.ZERO
	inp["sneak"] = false
	inp["roll"] = false
	inp["attack"] = false
	inp["throw"] = false
	inp["interact"] = false
	inp["switch"] = false
	if mode != "play" or h.dead:
		return
	bot["t"] += get_process_delta_time()
	# дерёмся с теми, кто рядом и в погоне; начатый взлом не бросаем (бот бессмертен, иначе толпа не даёт доломать замок)
	for e: Enemy in enemies:
		if h.pick == null and not e.dead and e.state == "chase" and e.pos.distance_to(h.pos) < 100.0:
			inp["attack"] = true
			inp["aim"] = e.pos
			if randf() < 0.01:
				inp["roll"] = true
			return
	if district == 1 and int(bot["stage"]) < 4:
		bot["stage"] = 4
	var st: int = bot["stage"]
	var tick := int(bot["t"] * 10.0)
	match st:
		0:
			# сабля с лавки
			if _bot_goto(Vector2(31, 28.2) * TS, true):
				if h.weapon != null:
					bot["stage"] = 1
				elif h.steal == null:
					inp["interact"] = true
		1:
			# карманная кража: подходим к первому стражнику сзади
			var e: Enemy = enemies[0]
			if e.robbed or e.dead or bot["t"] > 70.0:
				bot["stage"] = 2
				return
			var behind: Vector2 = e.pos - Vector2.from_angle(e.face) * 52.0
			_bot_goto(behind, true)
			if h.pos.distance_to(e.pos) < 78.0 and h.steal == null:
				inp["interact"] = true
		2:
			# к сундуку с ключом
			if _bot_goto(Vector2(12.0, 10.6) * TS, true):
				if h.key:
					bot["stage"] = 3
				elif h.pick == null:
					inp["interact"] = true
				else:
					var pk: Dictionary = h.pick
					if absf(pk["pos"] - pk["zone"]) < 0.035:
						inp["interact"] = true
		3:
			if _bot_goto(Vector2(57.0, 10.6) * TS):
				inp["interact"] = true
		4:
			# Регистан: астролябия в библиотеке Улугбека
			if _bot_goto(Vector2(9.0, 10.0) * TS, true):
				if h.key:
					bot["stage"] = 5
				elif h.pick == null:
					inp["interact"] = true
				else:
					var pk4: Dictionary = h.pick
					if absf(pk4["pos"] - pk4["zone"]) < 0.035:
						inp["interact"] = true
		5:
			# ворота Тилля-Кори
			if _bot_goto(Vector2(32.0, 8.6) * TS):
				inp["interact"] = true
	# застревание
	if h.pos.distance_to(bot["last"]) < 2.0 and inp["move"] != Vector2.ZERO:
		bot["stuck"] += get_process_delta_time()
		if bot["stuck"] > 2.0:
			inp["roll"] = true
			bot["stuck"] = 0.0
	else:
		bot["stuck"] = 0.0
	bot["last"] = h.pos
	if tick < 0:
		pass


func _finish_autotest() -> void:
	if mode_t > 0.5:
		print("AUTOTEST_RESULT mode=%s time=%.1f stage=%d district=%s stats=%s coins=%d bank=%d" % [mode, time, bot["stage"], DISTRICTS[district], str(stat), hero.coins, bank])
		get_tree().quit()


func _physics_process(_dt: float) -> void:
	if autotest and mode == "play" and time > 400.0:
		var es := []
		for e: Enemy in enemies:
			es.append("%s:%s:%s" % [e.type, e.state, str(lvl.tile_of(e.pos))])
		print("AUTOTEST_RESULT timeout district=%s stage=%d stats=%s pos=%s hp=%d coins=%d pick=%s steal=%s enemies=%s" % [DISTRICTS[district], bot["stage"], str(stat), str(lvl.tile_of(hero.pos)), hero.hp, hero.coins, str(hero.pick), str(hero.steal != null), str(es)])
		get_tree().quit()


# ---------- сценарные проверки механик ----------

func _step(sec: float) -> void:
	var n := int(sec / 0.02)
	for i in n:
		time += 0.02
		_update_play(0.02)


func _reset_actor(pos_t: Vector2, sneak: bool = true) -> void:
	hero.pos = pos_t * TS
	hero.hp = 5
	hero.dead = false
	hero.inv_t = 0.0
	hero.steal = null
	hero.pick = null
	hero.trade = null
	hero.carry = null
	hero.hide = null
	hero.crowd = false
	hero.sell = null
	hero.numb_t = 0.0
	hero.faint_t = 0.0
	hero.sick_t = 0.0
	hero.cover_t = 0.0
	inp["cover"] = false
	hunger = 100.0
	hero.sneaking = sneak
	inp["sneak"] = sneak
	inp["move"] = Vector2.ZERO
	inp["interact"] = false
	inp["attack"] = false
	inp["steal2"] = false
	inp["haggle"] = false
	inp["num"] = 0
	mode = "play"


func _run_scenarios() -> void:
	var out := []
	# 1. карманная кража со спины
	enemies = []
	var a := _enemy("guard", 30.0, 24.2, [Vector2(30, 24.2)], 0.0)
	_reset_actor(Vector2(28.8, 24.2))
	var tg := _interact_target()
	out.append("1 pickpocket target=%s" % str(tg.get("type", "none")))
	_interact()
	_step(1.5)
	out.append("1 result coins=%d robbed=%s armed=%s weapon=%s state=%s" % [hero.coins, str(a.robbed), str(a.armed), str(hero.weapon), a.state])
	# 2. удар в спину
	enemies = []
	var b := _enemy("guard", 36.0, 24.2, [Vector2(36, 24.2)], 0.0)
	_reset_actor(Vector2(34.8, 24.2))
	hero.weapon = null
	_start_attack(b.pos)
	_step(0.6)
	var chasing := 0
	for e: Enemy in enemies:
		if e.state == "chase":
			chasing += 1
	out.append("2 backstab dead=%s backstab_stat=%d chasing=%d" % [str(b.dead), stat["backstab"], chasing])
	# 3. обезоружить замахнувшегося
	enemies = []
	var c := _enemy("guard", 30.0, 33.0, [])
	c.state = "chase"
	c.windup = 0.4
	c.atk_dir = Vector2(-1, 0)
	c.face = PI
	_reset_actor(Vector2(28.4, 33.0), false)
	hero.weapon = null
	var tg3 := _interact_target()
	out.append("3 disarm target=%s" % str(tg3.get("type", "none")))
	_interact()
	out.append("3 result armed=%s weapon=%s stun=%.1f" % [str(c.armed), str(hero.weapon), c.stun])
	# 4. зрение: свет и тень
	for spot in [["dark yard", Vector2(10, 35), Vector2(5.5, 35)], ["lit market", Vector2(34, 24.2), Vector2(29, 24.2)]]:
		enemies = []
		var g := _enemy("guard", spot[1].x, spot[1].y, [])
		g.face = PI if spot[1].x > spot[2].x else 0.0
		g.face = PI
		g.base_face = PI
		g.state = "look"
		g.wait = 99.0
		_reset_actor(Vector2(spot[2].x, spot[2].y), false)
		var tt := 0.0
		while tt < 8.0 and g.state != "chase":
			_step(0.1)
			tt += 0.1
		out.append("4 %s light=%.2f time_to_chase=%.1f alert=%.2f state=%s" % [spot[0], _light_at(hero.pos), tt, g.alert, g.state])
	# 5. красться в тени
	enemies = []
	var s := _enemy("guard", 10.0, 35.0, [])
	s.face = PI
	s.base_face = PI
	s.state = "look"
	s.wait = 99.0
	_reset_actor(Vector2(5.5, 35.0), true)
	var t5 := 0.0
	while t5 < 8.0 and s.state != "chase":
		_step(0.1)
		t5 += 0.1
	out.append("5 sneak in dark yard time_to_chase=%.1f alert=%.2f state=%s" % [t5, s.alert, s.state])
	out.append(_cam_test(true))
	out.append(_cam_test(false))
	# 6. упор в лавку: не должно быть рывков
	enemies = []
	_reset_actor(Vector2(30.0, 28.5), false)
	var last := hero.pos
	var max_jump := 0.0
	var flips := 0
	var prev_dx := 0.0
	for dirv in [Vector2(0.6, -1.0), Vector2(-0.6, -1.0), Vector2(1.0, -0.2), Vector2(0.0, -1.0)]:
		_reset_actor(Vector2(31.0, 28.6), false)
		last = hero.pos
		prev_dx = 0.0
		for i in 120:
			inp["move"] = dirv
			time += 0.0167
			_update_play(0.0167)
			var step := hero.pos - last
			max_jump = maxf(max_jump, step.length())
			if step.x * prev_dx < -0.01:
				flips += 1
			if absf(step.x) > 0.01:
				prev_dx = step.x
			last = hero.pos
	inp["move"] = Vector2.ZERO
	out.append("6 stall pushing max_step=%.1f flips=%d (ok: step<=4, flips=0)" % [max_jump, flips])
	# 8. сдача добычи через люк, покупка улучшений, сохранение
	bank = 0
	runs = 0
	up = {}
	_new_run()
	_reset_actor(Vector2(8.5, 33.0), false)
	hero.coins = 57
	var tg8 := _interact_target()
	_interact()
	var ok_bank: bool = tg8.get("type", "") == "hatch" and bank == 57 and mode == "win" and bool(win_info.get("escaped", false))
	out.append("8 bank target=%s mode=%s bank=%d ok=%s" % [str(tg8.get("type", "none")), mode, bank, str(ok_bank)])
	_enter_lair()
	var poor := _buy("hp")
	bank = 200
	var b1 := _buy("quiet")
	var b2 := _buy("hp")
	_new_run()
	var ok_buy: bool = (not poor) and b1 and b2 and bank == 90 and hero.max_hp == 6 and hero.hp == 6 and is_equal_approx(_quiet_k(), 0.8) and mode == "play"
	out.append("8 buy poor=%s quiet=%s hp=%s bank=%d max_hp=%d quiet_k=%.2f ok=%s" % [str(poor), str(b1), str(b2), bank, hero.max_hp, _quiet_k(), str(ok_buy)])
	_save()
	bank = 0
	runs = 0
	up = {}
	_load_save()
	var ok_save: bool = bank == 90 and runs == 1 and _up("quiet") == 1 and _up("hp") == 1
	out.append("8 save bank=%d runs=%d up=%s ok=%s" % [bank, runs, str(up), str(ok_save)])
	# 9. Регистан: переход через ворота Базара, дозорный с фонарём, победа с астролябией, люк
	bank = 0
	start_district = 0
	_new_run()
	_reset_actor(Vector2(57.0, 10.6), false)
	hero.key = true
	hero.coins = 40
	_interact()
	var ok_tr: bool = district == 1 and lvl.key == "registan" and hero.coins == 40 and trophies == 100 and not hero.key and mode == "play" and lvl.is_floor(lvl.tile_of(hero.pos).x, lvl.tile_of(hero.pos).y)
	out.append("9 transit district=%s coins=%d trophies=%d enemies=%d props=%d ok=%s" % [lvl.key, hero.coins, trophies, enemies.size(), props.size(), str(ok_tr)])
	# фонарь освещает вора рядом с дозорным
	enemies = []
	var wt := _enemy("watch", 27.0, 39.6, [Vector2(27.0, 39.6)], 0.0)
	var lit_near := _light_at(wt.pos + Vector2(60, 0))
	wt.dead = true
	var lit_off := _light_at(wt.pos + Vector2(60, 0))
	out.append("9 lantern near=%.2f off=%.2f sight=%.0f ok=%s" % [lit_near, lit_off, _sight(wt), str(lit_near > lit_off + 0.25)])
	# цель района: взлом астролябии даёт ключ района, ворота дают победу
	enemies = []
	var astro: Dictionary = {}
	for p in props:
		if p["name"] == "astrolabe":
			astro = p
	_reset_actor(Vector2(9.0, 10.0), false)
	var tga := _interact_target()
	var astro_ok: bool = tga.get("type", "") == "chest" and tga.get("obj") == astro
	hero.key = true
	_reset_actor(Vector2(32.0, 8.6), false)
	var tgg := _interact_target()
	_interact()
	var ok_win: bool = astro_ok and tgg.get("type", "") == "gate" and mode == "win" and bank == 40 + 100 + 200 + 12 and win_info.get("goal", 0) == 200
	out.append("9 registan_win astro_target=%s gate=%s mode=%s bank=%d ok=%s" % [str(astro_ok), str(tgg.get("type", "none")), mode, bank, str(ok_win)])
	# люк в кяриз: добыча и ключ Базара сданы, астролябии нет
	bank = 0
	start_district = 1
	_new_run()
	trophies = 100
	hero.coins = 25
	_reset_actor(Vector2(28.5, 39.8), false)
	var tgh := _interact_target()
	_interact()
	var ok_h: bool = tgh.get("type", "") == "hatch" and bank == 125 and mode == "win" and bool(win_info.get("escaped", false))
	out.append("9 registan_hatch target=%s bank=%d ok=%s" % [str(tgh.get("type", "none")), bank, str(ok_h)])
	# 10. день на Базаре: ярмарка, торговля и торг, кража с прилавка, тревога
	start_district = 0
	bank = 100
	daytime = true
	_new_run()
	var dm := 0
	var dc := 0
	for e: Enemy in enemies:
		if e.type == "merchant":
			dm += 1
		elif e.type == "citizen":
			dc += 1
	var day_light := _light_at(Vector2(34.0, 29.0) * TS)
	var purse_ok: bool = hero.coins == 60 and bank == 40
	daytime = false
	_new_run()
	var nm_ := 0
	var nc := 0
	for e: Enemy in enemies:
		if e.type == "merchant":
			nm_ += 1
		elif e.type == "citizen":
			nc += 1
	var ok_day: bool = dm == 8 and dc >= 6 and day_light > 0.7 and purse_ok and nm_ == 2 and nc == 0 and enemies[0].type == "guard"
	out.append("10 day merchants=%d citizens=%d light=%.2f purse=%s night_merchants=%d night_citizens=%d ok=%s" % [dm, dc, day_light, str(purse_ok), nm_, nc, str(ok_day)])
	# покупка и торг
	daytime = true
	_new_run()
	var ws := _trader("Оружейник Карим")
	var wm: Enemy = ws["m"]
	enemies = [wm]
	_reset_actor((ws["pos"] + Vector2(0, 46)) / TS, false)
	hero.coins = 100
	var tgt := _interact_target()
	_interact()
	var opened: bool = tgt.get("type", "") == "trade" and hero.trade != null
	var si: int = (ws["goods"] as Array).find("sabre")
	hero.trade["sel"] = si
	var p0 := _good_price(ws, si)
	var hg := _haggle(wm, si, 0.0)
	var p1 := _good_price(ws, si)
	var bought := _trade_buy()
	var ok_trade: bool = opened and hg and p1 < p0 and bought and hero.weapon != null and hero.weapon["id"] == "sabre" and hero.coins == 100 - p1 and not ("sabre" in ws["goods"])
	# три неудачных торга подряд: торговец обиделся и не продаёт
	_interact()
	for k in 3:
		_haggle(wm, 0, 0.99)
	var refused: bool = wm.refuse_t > 0.0 and hero.trade == null
	hero.trade = {"p": ws, "sel": 0}
	var bought2 := _trade_buy()
	ok_trade = ok_trade and refused and not bought2
	out.append("10 trade opened=%s price=%d->%d coins=%d weapon=%s refused=%s ok=%s" % [str(opened), p0, p1, hero.coins, str(hero.weapon), str(refused), str(ok_trade)])
	# подошёл покупатель, торговец отвлёкся на него — тянем топор; им можно драться
	_new_run()
	ws = _trader("Оружейник Карим")
	wm = ws["m"]
	enemies = [wm]
	_reset_actor((ws["pos"] + Vector2(0, 46)) / TS, false)
	var cst := _civ("citizen", "citizen", ws["pos"] + Vector2(112, 26))
	cst.shop = ws
	cst.state = "shop"
	cst.cyc = 10.0
	wm.customer = cst
	wm.state = "watch"
	wm.cyc = 10.0
	_step(0.6)
	var distracted: bool = wm.state == "busy" and _angle_diff(wm.face, (cst.pos - wm.pos).angle()) < 0.3
	var t_axe := _steal_time("axe")
	var t_non := _steal_time("non")
	_start_stall_theft(ws, (ws["goods"] as Array).find("axe"))
	_step(2.3)
	var ok_steal: bool = distracted and t_axe > t_non + 0.8 and hero.steal == null and hero.carry != null and hero.carry["id"] == "axe" and hero.weapon != null and hero.weapon["id"] == "axe" and _stolen_active() and _weapon_def()["dmg"] == 3 and not ("axe" in ws["goods"]) and wm.state == "busy" and wm.missing and stat["caught"] == 0
	out.append("10 steal distracted=%s time_axe=%.2f time_non=%.2f carry=%s weapon=%s merchant=%s missing=%s ok=%s" % [str(distracted), t_axe, t_non, str(hero.carry != null), str(hero.weapon), wm.state, str(wm.missing), str(ok_steal)])
	# торговец смотрит: заметил, кричит, стража бежит
	_new_run()
	ws = _trader("Оружейник Карим")
	wm = ws["m"]
	enemies = [wm]
	_reset_actor((ws["pos"] + Vector2(0, 46)) / TS, false)
	var gd := _enemy("guard", ws["pos"].x / TS + 4.0, ws["pos"].y / TS + 5.0, [], PI)
	wm.state = "watch"
	wm.cyc = 10.0
	wm.face = (hero.pos - wm.pos).angle()
	_start_stall_theft(ws, 0)
	_step(1.0)
	var ok_caught: bool = stat["caught"] >= 1 and hero.steal == null and hero.carry == null and ("sabre" in ws["goods"]) and gd.state == "chase" and wanted
	out.append("10 caught merchant=%s guard=%s wanted=%s ok=%s" % [wm.state, gd.state, str(wanted), str(ok_caught)])
	# стражи нет: торговец обернулся, увидел пропажу, догнал и вырвал саблю
	_new_run()
	ws = _trader("Оружейник Карим")
	wm = ws["m"]
	enemies = [wm]
	_reset_actor((ws["pos"] + Vector2(0, 46)) / TS, false)
	wm.state = "busy"
	wm.cyc = 10.0
	wm.face = -PI / 2.0
	wm.busy_face = -PI / 2.0
	_start_stall_theft(ws, (ws["goods"] as Array).find("sabre"))
	_step(2.3)
	var had: bool = hero.weapon != null and hero.weapon["id"] == "sabre"
	wm.cyc = 0.01
	var seen_grab := false
	for k in 40:
		_step(0.1)
		if wm.state == "grab":
			seen_grab = true
	var ok_grab: bool = had and seen_grab and hero.weapon == null and hero.carry == null and ("sabre" in ws["goods"]) and wm.state in ["home", "watch"] and wm.refuse_t > 0.0
	out.append("10 grab had=%s grabbed=%s weapon=%s merchant=%s ok=%s" % [str(had), str(seen_grab), str(hero.weapon), wm.state, str(ok_grab)])
	# днём стража не трогает прохожего, но кражу на глазах видит
	_new_run()
	ws = _trader("Оружейник Карим")
	wm = ws["m"]
	enemies = []
	_reset_actor((ws["pos"] + Vector2(0, 46)) / TS, false)
	var gw := _enemy("guard", ws["pos"].x / TS - 4.0, ws["pos"].y / TS + 1.0, [], 0.0)
	gw.state = "look"
	gw.wait = 99.0
	_step(3.0)
	var innocent: bool = gw.state != "chase" and not wanted
	wm.state = "busy"
	wm.cyc = 10.0
	wm.face = -PI / 2.0
	_start_stall_theft(ws, 0)
	_step(1.0)
	var ok_guard: bool = innocent and gw.state == "chase" and wanted
	out.append("10 guard innocent=%s after_theft=%s ok=%s" % [str(innocent), gw.state, str(ok_guard)])
	# 11. укрытия: бочка — стражник в погоне теряет вора и ищет; ноги затекают, вор вылезает сам
	daytime = false
	start_district = 0
	bank = 0
	blades_own = {}
	scripts = []
	_new_run()
	var n_hb := 0
	var n_hf := 0
	var hb: Dictionary = {}
	for p in props:
		if p["kind"] == "hide":
			if p["hide"] == "barrel":
				n_hb += 1
			else:
				n_hf += 1
		if p["name"] == "hbarrel" and (p["pos"] / TS).distance_to(Vector2(23.4, 23.6)) < 0.1:
			hb = p
	enemies = []
	_reset_actor((hb["pos"] + Vector2(0, 40)) / TS, false)
	var g11 := _enemy("guard", hb["pos"].x / TS + 5.0, hb["pos"].y / TS + 1.0, [Vector2(hb["pos"].x / TS + 5.0, hb["pos"].y / TS + 1.0)], PI)
	_set_chase(g11)
	var tgb := _interact_target()
	_interact()
	_step(HIDE_IN + 0.1)
	var inside := _in_cover()
	var see_in := _vision(g11)
	var hp0 := hero.hp
	var searched := false
	for k in 30:
		_step(0.1)
		if g11.state == "search":
			searched = true
	var still_in := _in_cover()
	_step(5.6)
	var unhurt: bool = hero.hp == hp0
	var out_b: bool = hero.hide == null
	var numb_b := hero.numb_t
	var ok_barrel: bool = n_hb == 8 and n_hf == 1 and tgb.get("type", "") == "hide" and inside and see_in == 0.0 and searched and still_in and hero.hp == hp0 and hero.hide == null and hero.numb_t > 0.0
	# стражник стоял рядом и видел, как вор нырнул: вытаскивает
	enemies = []
	_reset_actor((hb["pos"] + Vector2(0, 40)) / TS, false)
	var g12 := _enemy("guard", hb["pos"].x / TS + 1.5, hb["pos"].y / TS + 0.8, [], PI)
	_set_chase(g12)
	_enter_hide(hb)
	_step(HIDE_IN + 0.05)
	var pulled: bool = hero.hide != null and hero.hide["phase"] == "out"
	ok_barrel = ok_barrel and pulled
	out.append("11 barrel hide_barrels=%d fountains=%d inside=%s see=%.2f searched=%s unhurt=%s out_by_itself=%s numb=%.1f pulled=%s ok=%s" % [n_hb, n_hf, str(inside), see_in, str(searched), str(unhurt), str(out_b), numb_b, str(pulled), str(ok_barrel)])
	# фонтан: нырнул, воздух кончился — вынырнул с кашлем, стражник рядом слышит
	var fp: Dictionary = {}
	for p in props:
		if p["name"] == "fountain":
			fp = p
	enemies = []
	_reset_actor((fp["pos"] + Vector2(0, 50)) / TS, false)
	var gf := _enemy("guard", fp["pos"].x / TS + 3.0, fp["pos"].y / TS + 1.0, [], 0.0)
	gf.state = "look"
	gf.wait = 99.0
	var tgf := _interact_target()
	_interact()
	_step(HIDE_IN + 0.1)
	var f_in: bool = _in_cover() and hero.hide["kind"] == "fountain"
	var calm: bool = gf.state == "look"
	_step(HIDE_TIME["fountain"] + HIDE_OUT + 0.1)
	var ok_fountain: bool = tgf.get("type", "") == "hide" and f_in and calm and hero.hide == null and hero.wet_t > 0.0 and gf.state in ["investigate", "suspicious", "chase"]
	out.append("11 fountain target=%s inside=%s guard_before=%s guard_after=%s wet=%.1f ok=%s" % [str(tgf.get("type", "none")), str(f_in), str(calm), gf.state, hero.wet_t, str(ok_fountain)])
	# толпа: днём среди прохожих стража не видит даже разыскиваемого вора; удар выдаёт; ночью толпы нет
	daytime = true
	_new_run()
	var bahshi_ok: bool = bahshi != null and bahshi.state == "perform"
	var listeners := 0
	for e: Enemy in enemies:
		if e.type == "citizen" and e.state == "listen":
			listeners += 1
	enemies = []
	_reset_actor(Vector2(30.0, 30.0), true)
	var gc := _enemy("guard", 34.0, 30.0, [], PI)
	gc.state = "look"
	gc.wait = 99.0
	var cits := []
	for k in 3:
		var cz := _civ("citizen", "citizen", hero.pos + Vector2.from_angle(TAU * float(k) / 3.0) * 45.0)
		cz.cyc = 99.0
		cits.append(cz)
	wanted = true
	wanted_t = 99.0
	_step(0.1)
	var in_crowd := hero.crowd
	var see_c := _vision(gc)
	for cz in cits:
		cz.pos += Vector2(0, 400)
	_step(0.1)
	var see_open := _vision(gc)
	for cz in cits:
		cz.pos -= Vector2(0, 400)
	_step(0.1)
	var back := hero.crowd
	_start_attack(gc.pos)
	_step(0.04)
	var broke := not hero.crowd
	daytime = false
	_new_run()
	_reset_actor(Vector2(30.0, 30.0), true)
	for k in 3:
		var cn := _civ("citizen", "citizen", hero.pos + Vector2.from_angle(TAU * float(k) / 3.0) * 45.0)
		cn.cyc = 99.0
	_step(0.1)
	var night_crowd := hero.crowd
	var ok_crowd: bool = bahshi_ok and listeners >= 3 and in_crowd and see_c == 0.0 and see_open > 0.0 and back and broke and not night_crowd
	out.append("11 crowd bahshi=%s listeners=%d in_crowd=%s see=%.2f see_open=%.2f broke=%s night=%s ok=%s" % [str(bahshi_ok), listeners, str(in_crowd), see_c, see_open, str(broke), str(night_crowd), str(ok_crowd)])
	# продажа краденого: без клейма продаётся спокойно, клеймо — допрос и оправдание, своя вещь у хозяина — провал зовёт стражу
	daytime = true
	_new_run()
	var sk := _trader("Оружейник Карим")
	var km: Enemy = sk["m"]
	var tz := _trader("Ткач Шерзод")
	var tzm: Enemy = tz["m"]
	enemies = [km, tzm]
	_reset_actor((sk["pos"] + Vector2(0, 46)) / TS, false)
	hero.coins = 0
	_apply_good("lagan", true, km)
	var to_bag: bool = hero.bag.size() == 1 and hero.bag[0]["id"] == "lagan" and hero.coins == 0
	hero.bag = [{"id": "atlas", "from": "Ткач Шерзод"}, {"id": "kumgan", "from": "Медник Анвар-ака"}]
	_interact()
	var opened_s: bool = hero.trade != null
	hero.trade["tab"] = "sell"
	var sl0 := _sell_list()
	var sold_calm := _sell_item(km, sl0[0])
	var coins_calm := hero.coins
	var sl1 := _sell_list()
	var asked: bool = not _sell_item(km, sl1[0]) and hero.sell != null and hero.sell["why"] == "mark"
	var okx := _excuse(2, 0.0)
	var sold2: bool = okx and hero.bag.is_empty() and hero.coins > coins_calm and stat["caught"] == 0
	_reset_actor((tz["pos"] + Vector2(0, 46)) / TS, false)
	var gs := _enemy("guard", tz["pos"].x / TS + 3.0, tz["pos"].y / TS + 4.0, [], PI)
	hero.bag = [{"id": "suzani", "from": "Ткач Шерзод"}]
	_open_trade(tz)
	var sl2 := _sell_list()
	_sell_item(tzm, sl2[0])
	var own_q: bool = hero.sell != null and hero.sell["why"] == "own"
	var ch_found := _excuse_chance(sl2[0], "own", "found", tzm)
	var ch_buk := _excuse_chance(sl2[0], "own", "bukhara", tzm)
	var fail := not _excuse(1, 0.99)
	var ok_sell: bool = to_bag and opened_s and sold_calm and coins_calm == 34 and asked and sold2 and own_q and ch_found > ch_buk and fail and gs.state == "chase" and stat["caught"] >= 1 and hero.carry != null
	# краденое в мешке сдаётся в логово по своей цене
	var bank_b := bank
	hero.bag = [{"id": "lagan", "from": ""}]
	hero.coins = 0
	_escape()
	ok_sell = ok_sell and bank == bank_b + 22
	out.append("11 sell to_bag=%s calm=%s coins=%d asked=%s excuse_ok=%s own=%s found=%.2f bukhara=%.2f guard=%s bank_bag=%d ok=%s" % [str(to_bag), str(sold_calm), coins_calm, str(asked), str(sold2), str(own_q), ch_found, ch_buk, gs.state, bank - bank_b, str(ok_sell)])
	# клинок с вязью: найден в сундуке, чары не пускают в бой, свиток-ключ открывает, писец читает за деньги и дни
	daytime = false
	start_district = 0
	bank = 0
	blades_own = {}
	scripts = []
	_new_run()
	var chb: Dictionary = {}
	for p in props:
		if String(p.get("blade", "")) == "blade_pchak":
			chb = p
	var has_chest := not chb.is_empty()
	enemies = []
	_reset_actor((chb["pos"] + Vector2(0, 46)) / TS, false)
	hero.pick = {"obj": chb, "pins": 1, "cur": 0, "pos": 0.5, "dir": 0.0, "speed": 0.0, "zone": 0.5, "fails": 0, "flash": 0.0}
	inp["interact"] = true
	_update_pick(0.0)
	inp["interact"] = false
	var found_b: bool = "blade_pchak" in hero.blades and "blade_pchak" in hero.found and blade_card_t > 0.0
	_cycle_weapon()
	var locked: bool = hero.blade_on == "" and _weapon_def()["name"] == "Кинжал" and lock_msg_t > 0.0
	var ks := _prop("keyscroll", 10.0, 35.0, [], false, "keyscroll", {"script": "fa", "label": "Свиток-ключ", "time": 0.8})
	_take_prop(ks)
	_cycle_weapon()
	var unlocked: bool = hero.blade_on == "blade_pchak" and int(_weapon_def()["dmg"]) == 3 and not _stolen_active()
	hero.coins = 10
	_escape()
	var owned: bool = blades_own.has("blade_pchak") and hero.found.is_empty()
	blades_own["blade_sabre"] = {"read": false, "days": -1}
	bank = 200
	_enter_lair()
	lair_sel = UPGRADES.size()
	var sc_target := _scribe_blade() == "blade_sabre"
	_lair_activate()
	var paid: bool = bank == 110 and int(blades_own["blade_sabre"]["days"]) == 2 and not _blade_known("blade_sabre")
	_new_run()
	hero.coins = 5
	_escape()
	var day1: bool = int(blades_own["blade_sabre"]["days"]) == 1 and bank == 115
	_enter_lair()
	lair_sel = UPGRADES.size()
	_lair_activate()
	var read_ok: bool = _blade_known("blade_sabre") and bank == 95
	_new_run()
	var carried: bool = "blade_sabre" in hero.blades and "blade_pchak" in hero.blades and _blade_active()
	_save()
	blades_own = {}
	scripts = []
	_load_save()
	var saved: bool = blades_own.has("blade_sabre") and _blade_known("blade_sabre") and "fa" in scripts
	# свитки-ключи лежат в медресе Регистана, до них можно дойти
	scripts = []
	start_district = 1
	_new_run()
	var keys_ok := 0
	for p in props:
		if p["kind"] == "keyscroll":
			var kt := lvl.tile_of(p["pos"])
			if lvl.is_floor(kt.x, kt.y) and lvl.path(lvl.start_pos * TS, p["pos"] + Vector2(0, 30)).size() > 1:
				keys_ok += 1
	start_district = 0
	var ok_blade: bool = has_chest and found_b and locked and unlocked and owned and sc_target and paid and day1 and read_ok and carried and saved and keys_ok == 2
	out.append("11 blade chest=%s found=%s locked=%s key_unlocks=%s owned=%s scribe_paid=%s day=%s read=%s carried=%s saved=%s keys=%d ok=%s" % [str(has_chest), str(found_b), str(locked), str(unlocked), str(owned), str(paid), str(day1), str(read_ok), str(carried), str(saved), keys_ok, str(ok_blade)])
	blades_own = {}
	scripts = []
	# 12. голод: сытость падает, на нуле вор слабее и медленнее и падает в обморок; несвежая еда — тошнит; плов в логове
	daytime = false
	start_district = 0
	bank = 50
	_new_run()
	enemies = []
	_reset_actor(Vector2(30.0, 30.0), false)
	hunger = 50.0
	_step(10.0)
	var drained: bool = hunger < 50.0 - HUNGER_DRAIN * 9.0 and hunger > 50.0 - HUNGER_DRAIN * 14.0
	hunger = 0.0
	hero.faint_cd = 0.5
	var x0 := hero.pos.x
	for k in 30:
		inp["move"] = Vector2(1, 0)
		time += 0.0167
		_update_play(0.0167)
	inp["move"] = Vector2.ZERO
	var slow_v := (hero.pos.x - x0) / (30.0 * 0.0167)
	var fainted := false
	for k in 20:
		_step(0.1)
		if hero.faint_t > 0.0:
			fainted = true
	var x1 := hero.pos.x
	var stuck := true
	if hero.faint_t > 0.0:
		inp["move"] = Vector2(1, 0)
		_update_play(0.05)
		inp["move"] = Vector2.ZERO
		stuck = absf(hero.pos.x - x1) < 0.01
	var w_dmg := 0
	hero.faint_t = 0.0
	var gd12 := _enemy("guard", 31.2, 30.0, [], PI)
	gd12.state = "chase"
	gd12.hp = 10
	hero.weapon = null
	hero.blade_on = ""
	hero.combo = 0
	hero.face = 0.0
	_hero_strike()
	w_dmg = 10 - gd12.hp
	enemies = []
	# свежий плов: сытость и здоровье
	var mk := _civ("merchant", "cook", hero.pos + Vector2(60, 0))
	mk.stall = {"spoiled": ["samsa"], "goods": []}
	hero.hp = 3
	_apply_good("plov", true, mk)
	var fed: bool = hunger >= 59.0 and hero.hp == 5 and hero.sick_t == 0.0
	# несвежая самса: тошнит, шумит
	var h_before := hunger
	_apply_good("samsa", true, mk)
	var sick: bool = hero.sick_t > 0.0 and hunger < h_before + 30.0 * 0.6
	var g13 := _enemy("guard", 32.0, 30.0, [], 0.0)
	g13.state = "look"
	g13.wait = 99.0
	_step(2.0)
	var heard: bool = g13.state in ["investigate", "suspicious", "chase"]
	# плов в логове за монеты
	hunger = 10.0
	_enter_lair()
	lair_sel = UPGRADES.size() + 1
	var bk := bank
	_lair_activate()
	var meal: bool = hunger == 100.0 and bank == bk - LAIR_MEAL
	hunger = 42.0
	_save()
	hunger = 0.0
	_load_save()
	var h_saved: bool = is_equal_approx(hunger, 42.0)
	var ok_hunger: bool = drained and slow_v < 215.0 * 0.8 and slow_v > 100.0 and fainted and stuck and w_dmg == 1 and fed and sick and heard and meal and h_saved
	out.append("12 hunger drained=%s speed_starving=%.0f fainted=%s stuck=%s weak_dmg=%d fed=%s sick=%s heard=%s lair_meal=%s saved=%s ok=%s" % [str(drained), slow_v, str(fainted), str(stuck), w_dmg, str(fed), str(sick), str(heard), str(meal), str(h_saved), str(ok_hunger)])
	hunger = 100.0
	# 13. живые сутки: часы идут, закат на ярмарке делает стражу строже, рассвет светлеет, кровать пропускает день или ночь
	daytime = true
	start_district = 0
	bank = 0
	blades_own = {}
	clock = 1000.0
	day_n = 3
	_new_run()
	var fit_day: bool = _clock_is_day() and is_equal_approx(clock, DAY_START) and day_n == 4 and _is_day()
	var t_txt := _clock_text()
	var light_day := _light_at(Vector2(34.0, 29.0) * TS)
	enemies = enemies.filter(func(e): return e.type == "merchant")
	_reset_actor(Vector2(30.0, 30.0), false)
	clock = DAY_END + 40.0
	was_day = true
	_step(0.1)
	var dusk_sun := _sun()
	_step(10.0)
	var night_now: bool = not _is_day() and _phase_name() == "закат" or _phase_name() == "ночь"
	_step(30.0)
	var dozing := true
	for e: Enemy in enemies:
		if e.type == "merchant" and not e.doze:
			dozing = false
	var light_night := _light_at(Vector2(34.0, 29.0) * TS)
	var strict: bool = not _is_day() and dozing and light_night < light_day - 0.3 and dusk_sun < 1.0 and dusk_sun > 0.0
	# Регистан приходит затемно
	clock = 400.0
	_next_district()
	var reg_night: bool = not _clock_is_day()
	# кровать
	_enter_lair()
	clock = 300.0
	var d0 := day_n
	hunger = 80.0
	blades_own = {"blade_star": {"read": false, "days": 2}}
	lair_sel = UPGRADES.size() + 3
	_lair_activate()
	var slept_evening: bool = is_equal_approx(clock, NIGHT_START) and day_n == d0 and hunger == 60.0 and int(blades_own["blade_star"]["days"]) == 2
	_lair_activate()
	var slept_morning: bool = is_equal_approx(clock, DAY_START) and day_n == d0 + 1 and int(blades_own["blade_star"]["days"]) == 1
	_save()
	clock = 0.0
	day_n = 0
	_load_save()
	var c_saved: bool = is_equal_approx(clock, DAY_START) and day_n == d0 + 1
	var ok_clock: bool = fit_day and t_txt == "08:00" and strict and night_now and reg_night and slept_evening and slept_morning and c_saved
	out.append("13 clock fit_day=%s time=%s dusk_sun=%.2f strict_at_night=%s registan_night=%s sleep_evening=%s sleep_morning=%s saved=%s ok=%s" % [str(fit_day), t_txt, dusk_sun, str(strict), str(reg_night), str(slept_evening), str(slept_morning), str(c_saved), str(ok_clock)])
	blades_own = {}
	clock = 400.0
	hunger = 100.0
	# 14. логово как дом: комнаты за деньги, мебель покупается или крадётся и ставится, каждая вещь даёт пользу
	daytime = false
	start_district = 0
	rooms_open = ["living"]
	furn_stock = {}
	placed = {}
	rested = false
	bank = 0
	_new_run()
	var kz14: Dictionary = {}
	for p in props:
		if p["kind"] == "furn" and p["furn"] == "kazan":
			kz14 = p
	enemies = []
	_reset_actor((kz14["pos"] + Vector2(0, 40)) / TS, false)
	var tgk14 := _interact_target()
	_interact()
	_step(2.0)
	var stole_k14: bool = tgk14.get("type", "") == "prop" and "kazan" in hero.furn
	hero.coins = 30
	_escape()
	var stocked14: bool = int(furn_stock.get("kazan", 0)) == 1 and hero.furn.is_empty()
	_enter_lair()
	lair_tab = "home"
	var ent014 := _home_entries()
	var ki14 := -1
	for i in ent014.size():
		if ent014[i].get("room", {}).get("id", "") == "kitchen":
			ki14 = i
	var poor_room14 := not _home_activate(ki14)
	bank = 1000
	var opened_room14 := _home_activate(ki14)
	var ent114 := _home_entries()
	var kz_i14 := -1
	var ds_i14 := -1
	var lv_i14 := -1
	for i in ent114.size():
		if ent114[i].get("want", "") == "kazan":
			kz_i14 = i
		if ent114[i].get("want", "") == "dastarkhan":
			ds_i14 = i
		if ent114[i].get("want", "") == "kovyor":
			lv_i14 = i
	var b014 := bank
	_home_activate(kz_i14)
	var placed_free14: bool = bank == b014 and _has_furn("kazan") and int(furn_stock["kazan"]) == 0
	_home_activate(ds_i14)
	_home_activate(lv_i14)
	var bought_f: bool = bank == b014 - 60 - 70 and _has_furn("dastarkhan") and _has_furn("kovyor")
	var cheap_meal14: bool = _meal_cost() == 6
	# спальня и сундуки
	for r in ["bedroom", "trophy"]:
		var en14 := _home_entries()
		for i in en14.size():
			if en14[i].get("room", {}).get("id", "") == r and int(en14[i]["slot"]) < 0:
				_home_activate(i)
				break
	var en214 := _home_entries()
	for i in en214.size():
		if en214[i].get("want", "") in ["tahta", "sunduk"]:
			_home_activate(i)
	var cap_ok14: bool = _bank_cap() == BANK_BASE * 4
	# сон на тахте: почти без голода, выспался — ножи
	hunger = 80.0
	clock = 300.0
	_sleep()
	var slept14: bool = hunger == 75.0 and rested
	_new_run()
	var effects14: bool = hero.max_hp == 5 + _up("hp") + 1 and hero.knives == 4 + _up("knives") + 2 and hero.snack == 1 and not rested
	_reset_actor(Vector2(30.0, 30.0), false)
	hero.snack = 1
	hunger = 10.0
	_step(0.2)
	var snack_ok14: bool = hero.snack == 0 and hunger > 45.0
	# тайник переполнен: лишнее не влезает
	placed = {}
	bank = BANK_BASE - 10
	hero.coins = 50
	_escape()
	var capped14: bool = bank == BANK_BASE and bank_overflow == 40
	placed = {"trophy:0": "sunduk", "kitchen:0": "dastarkhan"}
	rooms_open = ["living", "trophy"]
	_save()
	placed = {}
	rooms_open = []
	furn_stock = {}
	_load_save()
	var h_saved14: bool = placed.get("trophy:0", "") == "sunduk" and "trophy" in rooms_open and not _has_furn("dastarkhan")
	var ok_home: bool = stole_k14 and stocked14 and poor_room14 and opened_room14 and placed_free14 and bought_f and cheap_meal14 and cap_ok14 and slept14 and effects14 and snack_ok14 and capped14 and h_saved14
	out.append("14 home stole=%s stocked=%s room_cost=%s placed=%s bought=%s meal=%d cap=%d sleep=%s effects=%s snack=%s overflow=%s saved=%s ok=%s" % [str(stole_k14), str(stocked14), str(poor_room14 and opened_room14), str(placed_free14), str(bought_f), _meal_cost(), _bank_cap(), str(slept14), str(effects14), str(snack_ok14), str(capped14), str(h_saved14), str(ok_home)])
	rooms_open = ["living"]
	furn_stock = {}
	placed = {}
	rested = false
	bank_overflow = 0
	lair_tab = "masters"
	hunger = 100.0
	# 15. одежда: чапан (лечь и спрятаться, рукава при краже), тюбетейка (своя в толпе), форма стражника (посты и опознание)
	daytime = false
	start_district = 0
	clothes_own = []
	worn = {"body": "", "head": ""}
	bank = 200
	_enter_lair()
	lair_tab = "home"
	var en15 := _home_entries()
	var ci15 := -1
	for i in en15.size():
		if en15[i].get("cloth", "") == "chapan":
			ci15 = i
	_home_activate(ci15)
	var chapan_bought: bool = "chapan" in clothes_own and _wearing("chapan") and bank == 150
	lair_tab = "masters"
	_new_run()
	enemies = []
	_reset_actor(Vector2(34.0, 24.4), false)
	var gl15 := _enemy("guard", 39.0, 24.4, [Vector2(39.0, 24.4)], PI)
	gl15.state = "look"
	gl15.wait = 99.0
	var see_open15 := _vision(gl15)
	inp["cover"] = true
	_actions(0.02)
	inp["cover"] = false
	var covered := hero.cover_t > 0.0 and _vision(gl15) == 0.0
	_step(2.0)
	var unseen15: bool = gl15.state != "chase" and hero.cover_t > 0.0
	gl15.pos = hero.pos + Vector2(40, 0)
	_step(0.1)
	var stepped_on: bool = hero.cover_t <= 0.0 and gl15.state == "chase"
	enemies = []
	_reset_actor(Vector2(34.0, 24.4), false)
	inp["cover"] = true
	_actions(0.02)
	inp["cover"] = false
	_step(COVER_TIME + 0.2)
	var stuffy: bool = hero.cover_t <= 0.0
	# рукава чапана: торговец замечает кражу медленнее
	daytime = true
	_new_run()
	var ws15 := _trader("Оружейник Карим")
	var wm15: Enemy = ws15["m"]
	enemies = [wm15]
	_reset_actor((ws15["pos"] + Vector2(0, 46)) / TS, false)
	wm15.state = "watch"
	wm15.cyc = 99.0
	wm15.face = (hero.pos - wm15.pos).angle()
	_start_stall_theft(ws15, 2)
	_step(0.2)
	var n_ch: float = hero.steal["notice"] if hero.steal != null else 1.0
	worn["body"] = ""
	_reset_actor((ws15["pos"] + Vector2(0, 46)) / TS, false)
	wm15.state = "watch"
	wm15.cyc = 99.0
	wm15.notice = 0.0
	_start_stall_theft(ws15, 2)
	_step(0.2)
	var n_plain: float = hero.steal["notice"] if hero.steal != null else 1.0
	var sleeves: bool = n_ch < n_plain * 0.75
	# тюбетейка: днём хватает одного прохожего, и можно идти
	enemies = []
	_reset_actor(Vector2(30.0, 30.0), false)
	var cz15 := _civ("citizen", "citizen", hero.pos + Vector2(40, 0))
	cz15.cyc = 99.0
	for k in 6:
		inp["move"] = Vector2(0, 1) if k % 2 == 0 else Vector2(0, -1)
		time += 0.0167
		_update_play(0.0167)
	var crowd_plain := hero.crowd
	clothes_own.append("doppi")
	worn["head"] = "doppi"
	for k in 6:
		inp["move"] = Vector2(0, 1) if k % 2 == 0 else Vector2(0, -1)
		time += 0.0167
		_update_play(0.0167)
	inp["move"] = Vector2.ZERO
	var crowd_doppi := hero.crowd
	worn["head"] = ""
	# форма: снять с поверженного стражника, посты пропускают, вблизи узнают
	daytime = false
	_new_run()
	enemies = []
	_reset_actor(Vector2(30.0, 24.4), false)
	var dead15 := _enemy("guard", 30.6, 24.4, [], 0.0)
	_kill_enemy(dead15, true)
	var tgs := _interact_target()
	_interact()
	var dressed: bool = tgs.get("type", "") == "strip" and _wearing("uniform") and _hero_style() == "guard"
	dead15.body_hidden = true   # тело раздетого стражника вор спрятал
	var post := _enemy("guard", 35.0, 24.4, [Vector2(35.0, 24.4)], PI)
	post.state = "look"
	post.wait = 99.0
	_step(3.0)
	var passed: bool = post.state != "chase" and not hero.burned
	hero.pos = post.pos + Vector2(-80, 0)
	var caught15 := false
	for k in 30:
		_step(0.1)
		if post.state == "chase":
			caught15 = true
			break
	var recognized: bool = caught15 and hero.burned
	hero.coins = 10
	_escape()
	var kept: bool = "uniform" in clothes_own
	_save()
	clothes_own = []
	worn = {"body": "", "head": ""}
	_load_save()
	var cl_saved: bool = "uniform" in clothes_own and "chapan" in clothes_own and worn["body"] == "uniform"
	var ok_clothes: bool = chapan_bought and see_open15 > 0.0 and covered and unseen15 and stepped_on and stuffy and sleeves and not crowd_plain and crowd_doppi and dressed and passed and recognized and kept and cl_saved
	out.append("15 clothes chapan=%s covered=%s unseen=%s stepped_on=%s stuffy=%s sleeves=%.2f/%.2f doppi_walk=%s/%s uniform=%s post=%s recognized=%s kept=%s saved=%s ok=%s" % [str(chapan_bought), str(covered), str(unseen15), str(stepped_on), str(stuffy), n_ch, n_plain, str(crowd_plain), str(crowd_doppi), str(dressed), str(passed), str(recognized), str(kept), str(cl_saved), str(ok_clothes)])
	clothes_own = []
	worn = {"body": "", "head": ""}
	lair_tab = "masters"
	# 16. тайник под полом, обыск стражи и зиндан с побегом
	daytime = false
	start_district = 0
	stash = {"coins": 0, "items": []}
	heat = 0
	jail = null
	inspect = null
	blades_own = {"blade_sabre": {"read": true, "days": 0}, "blade_pchak": {"read": true, "days": 0}}
	clothes_own = ["uniform"]
	worn = {"body": "uniform", "head": ""}
	rooms_open = ["living"]
	placed = {"living:0": "kovyor"}
	hot_slots = ["living:0"]
	bank = 400
	_enter_lair()
	lair_tab = "stash"
	# спрятать саблю и форму, 100 монет под пол; третья вещь не влезает
	var se16 := _stash_entries()
	var si_s := -1
	var si_u := -1
	var si_p := -1
	for i in se16.size():
		if se16[i].get("id", "") == "blade_sabre":
			si_s = i
		if se16[i].get("id", "") == "uniform":
			si_u = i
		if se16[i].get("id", "") == "blade_pchak":
			si_p = i
	_stash_activate(si_s)
	_stash_activate(si_u)
	var full16 := not _stash_activate(si_p)
	_stash_activate(0)
	_stash_activate(0)
	var stashed: bool = full16 and int(stash["coins"]) == 100 and bank == 300 and worn["body"] == "" and _stash_has("blade", "blade_sabre")
	_new_run()
	var no_sabre: bool = not ("blade_sabre" in hero.blades) and "blade_pchak" in hero.blades and not _wearing("uniform")
	# обыск: спросят про деньги (300 > 200), пчак и краденый ковёр, но не про саблю и форму под полом
	_enter_lair()
	_start_inspect()
	var kinds := []
	for q in inspect["q"]:
		kinds.append(q["kind"])
	var asked_right: bool = kinds == ["coins", "blade", "furn"] and inspect["q"][1]["id"] == "blade_pchak"
	_answer_inspect(0, 0.0)
	_answer_inspect(0, 0.99)
	var lost_pchak: bool = not blades_own.has("blade_pchak") and inspect != null
	_answer_inspect(0, 0.0)
	var passed16: bool = inspect == null and jail == null and placed.has("living:0") and bank == 300
	# второй обыск: два провала — зиндан
	blades_own["blade_pchak"] = {"read": true, "days": 0}
	_start_inspect()
	_answer_inspect(2, 0.99)
	_answer_inspect(2, 0.99)
	var jailed: bool = jail != null and inspect == null and int(jail["days"]) == 2 and bank == 150
	# день в зиндане: срок меньше, из тайника тащат десятую часть
	clock = 300.0
	_jail_act(0)
	var day_ok: bool = jail != null and int(jail["days"]) == 1 and bank == 135
	# ключ днём нельзя, ночью можно
	var key_day := _jail_act(3, 0.0)
	_jail_act(1)
	var key_night := _jail_act(3, 0.0)
	var key_ok: bool = not key_day and key_night and jail == null and heat >= 3
	# подкоп: три ночи
	_to_jail(5, "тест")
	clock = 900.0
	_jail_act(4, 0.5)
	_jail_act(1)
	_jail_act(4, 0.5)
	_jail_act(1)
	_jail_act(4, 0.5)
	var dug: bool = jail == null
	# подкуп из-под пола
	_to_jail(1, "тест")
	var c_before := int(stash["coins"])
	var bribed: bool = _jail_act(2, 0.0) and jail == null and int(stash["coins"]) == c_before - 90
	# долго сидел: логово обнесли, уцелело только под полом
	_to_jail(6, "тест")
	bank = 200
	for k in JAIL_ROB_DAY:
		_jail_act(0)
	var robbed: bool = jail != null and jail["robbed"] and bank == 0 and placed.is_empty() and blades_own.has("blade_sabre") and not blades_own.has("blade_pchak") and "uniform" in clothes_own
	# схватили в забеге — зиндан
	jail = null
	_new_run()
	mode = "dead"
	_enter_lair()
	var caught_jail: bool = jail != null and int(jail["days"]) == 1
	_save()
	jail = null
	stash = {"coins": 0, "items": []}
	_load_save()
	var j_saved: bool = jail != null and _stash_has("blade", "blade_sabre")
	var ok_jail: bool = stashed and no_sabre and asked_right and lost_pchak and passed16 and jailed and day_ok and key_ok and dug and bribed and robbed and caught_jail and j_saved
	out.append("16 jail stash=%s run_without_stashed=%s asked=%s lost=%s passed=%s jailed=%s day=%s key=%s dig=%s bribe=%s robbed=%s caught=%s saved=%s ok=%s" % [str(stashed), str(no_sabre), str(kinds), str(lost_pchak), str(passed16), str(jailed), str(day_ok), str(key_ok), str(dug), str(bribed), str(robbed), str(caught_jail), str(j_saved), str(ok_jail)])
	jail = null
	inspect = null
	stash = {"coins": 0, "items": []}
	heat = 0
	blades_own = {}
	clothes_own = []
	worn = {"body": "", "head": ""}
	placed = {}
	hot_slots = []
	rooms_open = ["living"]
	lair_tab = "masters"
	# 17. огород: посадить, поливать каждый день, собрать; без полива гниёт; запасы портятся; еда из запасов
	rooms_open = ["living"]
	placed = {}
	beds = []
	pantry = []
	day_n = 10
	garden_day = 10
	bank = 200
	hunger = 40.0
	_enter_lair()
	var closed17 := not _garden_act(0)
	var gi17 := -1
	var he17 := _home_entries()
	for i in he17.size():
		if he17[i].get("room", {}).get("id", "") == "garden":
			gi17 = i
	_home_activate(gi17)
	seed_pick = "sabzi"
	var planted := _garden_act(0)
	seed_pick = "qovun"
	_garden_act(1)
	var seeds_paid: bool = bank == 200 - 90 - 3 - 6
	# два дня поливаем сабзи, дыню бросили
	for k in 2:
		_garden_act(0)
		day_n += 1
		_garden_sync()
	day_n += 1
	_garden_sync()
	var ripe17: bool = _bed_state(beds[0]) == "ripe"
	var rot17: bool = _bed_state(beds[1]) == "rot"
	_garden_act(0)
	var harvested: bool = pantry.size() == 1 and _bed_state(beds[0]) == "empty"
	_garden_act(1)
	var cleared: bool = _bed_state(beds[1]) == "empty"
	var ate := _garden_act(BEDS)
	var fed17: bool = ate and hunger == 65.0 and pantry.is_empty()
	# запасы портятся
	pantry = [{"id": "piyoz", "day": day_n}]
	day_n += PANTRY_DAYS + 1
	_garden_sync()
	var spoiled17: bool = pantry.is_empty()
	beds[2] = {"crop": "piyoz", "grow": 1, "dry": 0, "watered": day_n, "rot": false}
	_save()
	beds = []
	_load_save()
	var g_saved: bool = beds.size() == 3 and beds[2]["crop"] == "piyoz" and "garden" in rooms_open
	var ok_garden: bool = closed17 and planted and seeds_paid and ripe17 and rot17 and harvested and cleared and fed17 and spoiled17 and g_saved
	out.append("17 garden closed=%s planted=%s paid=%s ripe=%s rotten_without_water=%s harvest=%s ate=%s spoiled=%s saved=%s ok=%s" % [str(closed17), str(planted), str(seeds_paid), str(ripe17), str(rot17), str(harvested), str(fed17), str(spoiled17), str(g_saved), str(ok_garden)])
	rooms_open = ["living"]
	beds = []
	pantry = []
	hunger = 100.0
	# 18. загон: увести животное, привести в логово, скрыть примету, продать; стража ищет по приметам
	daytime = false
	start_district = 0
	rooms_open = ["living"]
	pen = []
	heat = 0
	bank = 100
	day_n = 20
	garden_day = 20
	_new_run()
	var dg18: Dictionary = {}
	for p in props:
		if p["kind"] == "animal" and p["animal"] == "dog":
			dg18 = p
	enemies = []
	_reset_actor((dg18["pos"] + Vector2(0, 40)) / TS, false)
	var tg18 := _interact_target()
	_interact()
	_step(2.0)
	var took18: bool = tg18.get("type", "") == "prop" and hero.pets.size() == 1 and hero.pets[0]["kind"] == "dog"
	# пёс идёт следом
	var pos18: Vector2 = hero.pets[0]["pos"]
	hero.pos += Vector2(200, 0)
	for k in 60:
		_update_pets(1.0 / 60.0)
	var follows18: bool = hero.pets[0]["pos"].distance_to(hero.pos) < 60.0 and hero.pets[0]["pos"].distance_to(pos18) > 100.0
	hero.coins = 10
	_escape()
	var penned18: bool = pen.size() == 1 and pen[0]["kind"] == "dog" and int(pen[0]["hid"]) == 0
	# без загона второе животное не поместится
	hero = Hero.new()
	hero.pets = [{"kind": "cat", "owner": "Медник Анвар-ака", "pos": Vector2.ZERO}]
	hero.coins = 5
	_bank_loot(5)
	var cap18: bool = pen.size() == 1
	_enter_lair()
	# стража видит примету: обыск, неудачный ответ — пса забирают и вора в зиндан
	var q18 := _inspect_questions()
	var asks18: bool = q18.size() == 1 and q18[0]["kind"] == "animal"
	_start_inspect()
	_answer_inspect(0, 0.99)
	var jailed18: bool = pen.is_empty() and jail != null and int(jail["days"]) == 2
	jail = null
	# загон на четыре головы; скрыть примету и продать
	rooms_open = ["living", "pen"]
	pen = [{"kind": "dog", "owner": "Чайханщик", "hid": 0}, {"kind": "cat", "owner": "Медник Анвар-ака", "hid": 0}, {"kind": "camel", "owner": "Караванщик", "hid": 0}]
	heat = 0
	bank = 100
	var dog_k: float = _inspect_chance()
	_pen_hide_mark(0)
	_pen_hide_mark(1)
	var cover18: bool = int(pen[0]["hid"]) == 3 and int(pen[1]["hid"]) == -1 and bank == 95
	var no_q18: bool = _inspect_questions().size() == 1
	var dogk18: bool = is_equal_approx(dog_k, 0.0)
	# через три дня примета пса проступает
	day_n += 3
	_garden_sync()
	var back18: bool = int(pen[0]["hid"]) == 0 and int(pen[1]["hid"]) == -1
	# верблюда с клеймом скупщик не возьмёт: хозяин узнаёт
	var b18 := bank
	_pen_sell(2)
	var caught18: bool = bank == b18 and heat == 2 and pen.size() == 2
	_pen_sell(1)
	var sold18: bool = bank == b18 + 15 and pen.size() == 1
	_save()
	pen = []
	_load_save()
	var saved18: bool = pen.size() == 1 and pen[0]["kind"] == "dog"
	var ok_pen: bool = took18 and follows18 and penned18 and cap18 and asks18 and jailed18 and cover18 and no_q18 and dogk18 and back18 and caught18 and sold18 and saved18
	out.append("18 pen took=%s follows=%s penned=%s cap=%s guard_asks=%s jailed=%s cover=%s hidden_safe=%s dog=%s mark_back=%s owner_knows=%s sold=%s saved=%s ok=%s" % [str(took18), str(follows18), str(penned18), str(cap18), str(asks18), str(jailed18), str(cover18), str(no_q18), str(dogk18), str(back18), str(caught18), str(sold18), str(saved18), str(ok_pen)])
	rooms_open = ["living"]
	pen = []
	heat = 0
	jail = null
	inspect = null
	# 19. махалля: отдельный выход из логова, поле прячет пригнувшегося, арык плещет, виноград кормит, ворота гузара с податями
	start_district = 0
	dest = "mahalla"
	bank = 0
	_new_run()
	var is_m19: bool = lvl.key == "mahalla" and DISTRICTS[district] == "mahalla"
	var st19 := lvl.tile_of(hero.pos)
	var path19: bool = lvl.is_floor(st19.x, st19.y) and lvl.path(hero.pos, lvl.gate_pos + Vector2(0, 30)).size() > 10
	var goal19 := false
	var gates19 := 0
	var grapes19: Dictionary = {}
	for p in props:
		if p["kind"] == "keychest" and p["label"] == "Сундук сборщика податей":
			goal19 = true
		if p["name"] == "darvoza" and p["kind"] == "chest":
			gates19 += 1
		if p["kind"] == "snack" and p["food"] == "Виноград":
			grapes19 = p
	var arik19: bool = lvl.in_arik(Vector2(8.5, 26.5) * TS) and not lvl.in_arik(Vector2(13.5, 26.5) * TS) and not lvl.in_arik(Vector2(8.5, 24.5) * TS)
	# поле: пригнулся — не видно; стражник вплотную — видно; во весь рост — видно
	enemies = []
	_reset_actor(Vector2(8.0, 38.0), true)
	inp["sneak"] = true
	_step(0.1)
	var hid19: bool = hero.crowd and hero.field and _hero_hidden()
	inp["sneak"] = false
	_step(0.1)
	var up19: bool = not hero.crowd
	inp["sneak"] = true
	_enemy("guard", 8.0 + 1.0, 38.0, [Vector2(9.0, 38.0)], PI)
	_step(0.1)
	var close19: bool = not hero.crowd
	enemies = []
	# арык: шаги крадучись в воде громче, чем на сухой земле, и медленнее
	var nz19 := [0.0, 0.0]
	var dist19 := [0.0, 0.0]
	for k in 2:
		_reset_actor(Vector2(6.0, 26.5) if k == 0 else Vector2(6.0, 24.5), true)
		inp["sneak"] = true
		inp["move"] = Vector2.RIGHT
		noise_vis = 0.0
		var x19 := hero.pos.x
		for i in 40:
			_step(0.02)
			nz19[k] = maxf(nz19[k], noise_vis)
		dist19[k] = hero.pos.x - x19
	inp["move"] = Vector2.ZERO
	inp["sneak"] = false
	var splash19: bool = nz19[0] > nz19[1] * 1.8 and dist19[0] < dist19[1] * 0.9
	# виноград с айвана
	hunger = 50.0
	_reset_actor((grapes19["pos"] + Vector2(0, 30)) / TS, false)
	_interact()
	_step(1.0)
	var ate19: bool = hunger > 63.0 and grapes19["taken"]
	# ворота гузара: без податей не пускают, с податями — победа и 150 при сдаче
	_reset_actor(lvl.gate_pos / TS + Vector2(0, 0.6), false)
	_interact()
	var locked19: bool = mode == "play"
	hero.key = true
	_interact()
	var win19: bool = mode == "win" and win_info.get("district", "") == "mahalla" and bank == 150
	_save()
	dest = "bazaar"
	_load_save()
	var saved19: bool = dest == "mahalla"
	var ok_m: bool = is_m19 and path19 and goal19 and gates19 == 3 and arik19 and hid19 and up19 and close19 and splash19 and ate19 and locked19 and win19 and saved19
	out.append("19 mahalla district=%s path=%s goal=%s darvoza=%d arik=%s field_hidden=%s standing=%s guard_close=%s splash=%.2f/%.2f slow=%.0f/%.0f grapes=%s gate_locked=%s win=%s saved=%s ok=%s" % [str(is_m19), str(path19), str(goal19), gates19, str(arik19), str(hid19), str(up19), str(close19), nz19[0], nz19[1], dist19[0], dist19[1], str(ate19), str(locked19), str(win19), str(saved19), str(ok_m)])
	dest = "bazaar"
	mode = "play"
	hunger = 100.0
	bank = 0
	# 20. боссы: меняла на Базаре и начальник стражи в Регистане; кража со спины и бой дают разное
	daytime = false
	start_district = 0
	bank = 0
	_new_run()
	var ch20: Enemy = null
	for e: Enemy in enemies:
		if e.boss == "changer":
			ch20 = e
	var guards20 := 0
	for e: Enemy in enemies:
		if e != ch20 and e.pos.distance_to(ch20.pos) < 160.0:
			guards20 += 1
	enemies = [ch20]
	_reset_actor(ch20.pos / TS + Vector2(0, -1.0), true)
	var tg20 := _interact_target()
	hero.coins = 0
	_interact()
	_step(1.0)
	var mid20: bool = hero.steal != null and hero.coins == 0
	_step(1.5)
	var purse20: bool = tg20.get("type", "") == "pickpocket" and hero.coins == CHANGER_PURSE and ch20.robbed and ch20.state != "chase"
	# в бою кошель рвётся: на земле меньше
	_new_run()
	for e: Enemy in enemies:
		if e.boss == "changer":
			ch20 = e
	_kill_enemy(ch20, true)
	var spill20 := false
	for p in props:
		if p.get("label", "") == "Рассыпанное серебро" and int(p["value"]) == CHANGER_SPILL:
			spill20 = true
	# провал кражи: меняла зовёт нукеров
	_new_run()
	for e: Enemy in enemies:
		if e.boss == "changer":
			ch20 = e
	_reset_actor(ch20.pos / TS + Vector2(0, -1.0), true)
	_interact()
	ch20.alert = 0.9
	_step(0.1)
	var called20 := 0
	for e: Enemy in enemies:
		if e != ch20 and e.state == "chase":
			called20 += 1
	# начальник стражи: связка ключей открывает замки Регистана сразу
	start_district = 1
	_new_run()
	var cap20: Enemy = null
	for e: Enemy in enemies:
		if e.boss == "captain":
			cap20 = e
	enemies = [cap20]
	cap20.wps = [cap20.pos]
	cap20.face = 0.0
	cap20.base_face = 0.0
	_reset_actor(cap20.pos / TS + Vector2(-1.0, 0), true)
	_interact()
	_step(2.2)
	var keys20: bool = hero.keyring and cap20.robbed
	var chest20: Dictionary = {}
	for p in props:
		if p.get("label", "") == "Сундук казначея":
			chest20 = p
	_reset_actor((chest20["pos"] + Vector2(0, 46)) / TS, true)
	var c0 := hero.coins
	_interact()
	var opened20: bool = chest20["taken"] and hero.pick == null and hero.coins == c0 + int(chest20["value"])
	# убить начальника: ключи падают, но бьют в колокол
	_new_run()
	for e: Enemy in enemies:
		if e.boss == "captain":
			cap20 = e
	_kill_enemy(cap20, false)
	var dropped20 := false
	for p in props:
		if p["kind"] == "keyring":
			dropped20 = true
	var bell20: bool = bell_done
	start_district = 0
	var ok_boss: bool = guards20 >= 2 and mid20 and purse20 and spill20 and called20 >= 2 and keys20 and opened20 and dropped20 and bell20
	out.append("20 bosses bodyguards=%d slow_steal=%s changer_purse=%s fight_spill=%s nukers=%d captain_keys=%s chest_opened=%s keys_dropped=%s bell=%s ok=%s" % [guards20, str(mid20), str(purse20), str(spill20), called20, str(keys20), str(opened20), str(dropped20), str(bell20), str(ok_boss)])
	mode = "play"
	# 21. тутовник в махалле: залезть, сидеть незаметно, руки затекают — сорвался
	start_district = 0
	dest = "mahalla"
	_new_run()
	var trees21 := 0
	var tr21: Dictionary = {}
	for p in props:
		if p.get("hide", "") == "tree":
			trees21 += 1
			if (p["pos"] / TS).distance_to(Vector2(45.0, 33.8)) < 0.1:
				tr21 = p
	enemies = []
	_reset_actor((tr21["pos"] + Vector2(30, 34)) / TS, true)
	var tgt21 := _interact_target()
	_interact()
	_step(1.0)
	var up21: bool = tgt21.get("type", "") == "hide" and _in_cover() and hero.hide["kind"] == "tree" and _hero_hidden()
	var g21 := _enemy("guard", tr21["pos"].x / TS + 1.5, tr21["pos"].y / TS + 1.0, [], PI)
	var see21: float = _vision(g21)
	_step(12.0)
	var fell21: bool = not _in_cover() and hero.numb_t > 0.0
	dest = "bazaar"
	var ok_tree: bool = trees21 >= 9 and up21 and see21 == 0.0 and fell21
	out.append("21 tree trees=%d climbed=%s unseen=%s fell=%s ok=%s" % [trees21, str(up21), str(see21 == 0.0), str(fell21), str(ok_tree)])
	mode = "play"
	# 22. звук и эффекты: все звуки собираются кодом, не пустые и не зашкаливают; события играют свои звуки
	var t22 := Time.get_ticks_msec()
	var bad22 := []
	for nm22 in Sfx.NAMES:
		var w22: AudioStreamWAV = Sfx.get_stream(nm22)
		var pk22 := 0
		for bi in range(0, w22.data.size(), 2):
			pk22 = maxi(pk22, absi(w22.data.decode_s16(bi)))
		var loop_ok: bool = (w22.loop_mode == AudioStreamWAV.LOOP_FORWARD) == nm22.begins_with("amb_")
		if w22.data.size() < 400 or pk22 < 1500 or pk22 >= 32000 or not loop_ok:
			bad22.append("%s:%d" % [nm22, pk22])
	var gen_ms := Time.get_ticks_msec() - t22
	daytime = false
	start_district = 0
	_new_run()
	sfx_log = {}
	fx_parts = []
	enemies = []
	_reset_actor(Vector2(6.5, 35.5), false)
	inp["move"] = Vector2.RIGHT
	_step(1.0)
	inp["move"] = Vector2.ZERO
	var loot22: Dictionary = {}
	for p in props:
		if p["kind"] == "loot" and not p["taken"]:
			loot22 = p
			break
	_take_prop(loot22)
	var coins_fx: bool = fx_parts.size() >= 9
	var g22 := _enemy("guard", 8.0, 35.5, [])
	_set_chase(g22)
	_ring_bell()
	var heard22: bool = sfx_log.get("step", 0) > 0 and sfx_log.get("coin", 0) > 0 and sfx_log.get("shout", 0) > 0 and sfx_log.get("bell", 0) > 0 and bell_flash > 0.0
	var ok_sfx: bool = bad22.is_empty() and heard22 and coins_fx
	out.append("22 sound sounds=%d bad=%s gen_ms=%d heard=%s log=%s particles=%s ok=%s" % [Sfx.NAMES.size(), str(bad22), gen_ms, str(heard22), str(sfx_log), str(coins_fx), str(ok_sfx)])
	mode = "play"
	# 23. баланс животных: украденное не возвращается на базар, верблюд не лезет в люк, животные идут за вором в Регистан
	daytime = false
	start_district = 0
	rooms_open = ["living", "pen"]
	pen = [{"kind": "dog", "owner": "Чайханщик", "hid": 0}]
	_new_run()
	var kinds23 := []
	for p in props:
		if p["kind"] == "animal":
			kinds23.append(p["animal"])
	var nodog23: bool = not ("dog" in kinds23) and "cat" in kinds23 and "camel" in kinds23
	pen = []
	enemies = []
	var hatch23: Dictionary = {}
	for p in props:
		if p["kind"] == "hatch":
			hatch23 = p
	hero.pets = [{"kind": "camel", "owner": "Караванщик", "pos": hero.pos}, {"kind": "cat", "owner": "Медник Анвар-ака", "pos": hero.pos}]
	hero.coins = 5
	_reset_actor((hatch23["pos"] + Vector2(0, 20)) / TS, false)
	_interact()
	var camel23: bool = pen.size() == 1 and pen[0]["kind"] == "cat"
	_new_run()
	hero.pets = [{"kind": "dog", "owner": "Чайханщик", "pos": Vector2(10, 10)}]
	hero.key = true
	_next_district()
	var follow23: bool = lvl.key == "registan" and hero.pets.size() == 1 and hero.pets[0]["pos"].distance_to(hero.pos) < 100.0
	pen = []
	rooms_open = ["living"]
	var ok_bal: bool = nodog23 and camel23 and follow23
	out.append("23 balance stolen_gone=%s camel_no_hatch=%s pets_cross=%s ok=%s" % [str(nodog23), str(camel23), str(follow23), str(ok_bal)])
	mode = "play"
	# 24. до каждой добычи, сундука, люка и ворот в каждом районе можно дойти от старта
	var unreach := []
	for di in DISTRICTS.size():
		start_district = di
		daytime = false
		_new_run()
		var from24: Vector2 = lvl.start_pos * TS
		var goals24 := [{"label": "ворота", "pos": lvl.gate_pos + Vector2(0, 20)}]
		for p in props:
			if p["kind"] in ["loot", "chest", "keychest", "hatch", "animal", "snack", "knives", "heart", "furn", "keyscroll", "trade", "hide", "treat", "npc"]:
				goals24.append({"label": String(p.get("label", p["name"])), "pos": p["pos"]})
		for g in goals24:
			var ok24 := false
			var pt24 := lvl.tile_of(g["pos"])
			for o24 in 25:
				var tg24: Vector2 = lvl.center_of(pt24 + Vector2i(o24 % 5 - 2, o24 / 5 - 2))
				if tg24.distance_to(g["pos"]) > 85.0:
					continue
				var tt24 := lvl.tile_of(tg24)
				if lvl.is_floor(tt24.x, tt24.y) and not lvl.astar.is_point_solid(tt24) and lvl.path(from24, tg24).size() > 0:
					ok24 = true
					break
			if not ok24:
				unreach.append("%s:%s" % [DISTRICTS[di], g["label"]])
	start_district = 0
	out.append("24 reach unreachable=%s ok=%s" % [str(unreach), str(unreach.is_empty())])
	mode = "play"
	# 25. случайная игра: в каждом районе (и на дневной ярмарке) вор 40 секунд жмёт что попало; ошибок быть не должно
	var g25 := god
	god = true
	var runs25 := 0
	for di in 7:
		start_district = [0, 1, 2, 0, 3, 3, 4][di]
		daytime = di == 3 or di == 5
		coop = di % 2 == 0
		kit = KIT_ORDER[di % 3]
		story["friend"] = true
		friend_force = true
		_new_run()
		for k in 200:
			inp["move"] = Vector2.from_angle(randf() * TAU) if randf() < 0.8 else Vector2.ZERO
			inp["sneak"] = randf() < 0.4
			inp["attack"] = randf() < 0.15
			inp["aim"] = hero.pos + Vector2.from_angle(randf() * TAU) * 100.0
			inp["interact"] = randf() < 0.25
			inp["roll"] = randf() < 0.05
			inp["throw"] = randf() < 0.03
			inp["steal2"] = randf() < 0.05
			inp["cover"] = randf() < 0.02
			inp["switch"] = randf() < 0.02
			inp["num"] = randi() % 6 if randf() < 0.1 else 0
			inp["call"] = randf() < 0.05
			inp["kick"] = randf() < 0.04
			inp2["move"] = Vector2.from_angle(randf() * TAU) if randf() < 0.8 else Vector2.ZERO
			inp2["sneak"] = randf() < 0.4
			inp2["strike"] = randf() < 0.1
			inp2["use"] = randf() < 0.2
			inp2["whistle"] = randf() < 0.05
			_step(0.2)
			if mode != "play":
				break
		runs25 += 1
	for key25 in ["move", "aim"]:
		inp[key25] = Vector2.ZERO
	kit = "knife"
	friend_force = false
	story["friend"] = false
	friend = null
	for key25 in ["sneak", "attack", "interact", "roll", "throw", "steal2", "cover", "switch", "call", "kick"]:
		inp[key25] = false
	coop = false
	p2 = null
	inp2 = {"move": Vector2.ZERO, "sneak": false, "strike": false, "use": false, "whistle": false}
	inp["num"] = 0
	god = g25
	daytime = false
	start_district = 0
	out.append("25 fuzz runs=%d ok=%s" % [runs25, str(runs25 == 7)])
	mode = "play"
	# 26. сюжет: имя, пролог, сцены по ходу забегов, письма, друг-сирота, служанка, выбор о скупщике, дворец открыт
	story = {"seen": [], "letters": [], "fence": "", "friend": false, "keys": false, "ending": ""}
	hero_name = ""
	name_buf = ""
	runs = 0
	mode = "name"
	for ch26 in ["Т", "и", "м", "у", "р", "1", "\b", "р"]:
		_name_input(ch26)
	_name_input("\n")
	var diffscr26: bool = mode == "diff"
	_diff_input(0)
	var named26: bool = diffscr26 and hero_name == "Тимур" and mode == "lair" and scene != null and scene["id"] == "prologue"
	var guard26 := 0
	while scene != null and guard26 < 20:
		_scene_next()
		guard26 += 1
	var seen26 := []
	for rr in [1, 2, 3]:
		runs = rr
		mode = "play"
		_enter_lair()
		if scene != null:
			seen26.append(scene["id"])
			_scene_skip()
	var order26: bool = seen26 == ["fence_intro", "seal", "friend"] and bool(story["friend"])
	# письмо на базаре: подобрать, сдать, прочесть в логове
	daytime = false
	start_district = 0
	dest = "bazaar"
	scn_no_friend = true
	_new_run()
	var let26: Dictionary = {}
	for p in props:
		if p["kind"] == "letter":
			let26 = p
	enemies = []
	_reset_actor((let26["pos"] + Vector2(0, 30)) / TS, false)
	_interact()
	_step(1.0)
	var got26: bool = "bazaar" in hero.letters
	hero.coins = 5
	_escape()
	_enter_lair()
	var read26: bool = scene != null and scene["id"] == "letter_bazaar"
	_scene_skip()
	_new_run()
	var gone26 := true
	for p in props:
		if p["kind"] == "letter":
			gone26 = false
	# письмо махалли раскрывает скупщика: выбор
	story["letters"].append("mahalla")
	mode = "play"
	_enter_lair()
	for g26 in 30:
		if scene == null or scene["id"] == "betrayal":
			break
		_scene_next()
	var betray26: bool = scene != null and scene["id"] == "betrayal"
	for g26 in 30:
		if scene == null or int(scene["i"]) >= (scene["lines"] as Array).size() - 1:
			break
		_scene_next()
	_scene_next()
	var waits26: bool = scene != null
	_scene_choose(0)
	_scene_skip()
	var spared26: bool = story["fence"] == "spare"
	# служанка и ключи открывают дворец
	story["keys"] = true
	mode = "play"
	_enter_lair()
	var maid26: bool = scene != null and scene["id"] == "maid"
	_scene_skip()
	var pal26: bool = _story_seen("palace")
	# Карим отвлекает стражу
	scn_no_friend = false
	friend_force = true
	story["friend"] = true
	_new_run()
	enemies = []
	_reset_actor(Vector2(30.0, 33.4), false)
	friend["pos"] = hero.pos + Vector2(-40, 0)
	hero.face = 0.0
	var gd26 := _enemy("guard", 30.0 + 7.0, 33.4, [Vector2(37.0, 33.4)], 0.0)
	var called26 := _friend_distract()
	_step(2.0)
	var lured26: bool = called26 and gd26.state in ["investigate", "search"] and gd26.noise_pos.distance_to(hero.pos) > 150.0
	friend_force = false
	var saved_name := hero_name
	_save()
	hero_name = ""
	story = {"seen": [], "letters": [], "fence": "", "friend": false, "keys": false, "ending": ""}
	_load_save()
	var saved26: bool = hero_name == saved_name and story["fence"] == "spare" and "bazaar" in story["letters"]
	var ok26: bool = named26 and order26 and got26 and read26 and gone26 and betray26 and waits26 and spared26 and maid26 and pal26 and lured26 and saved26
	out.append("26 story named=%s order=%s letter_got=%s letter_read=%s letter_gone=%s betrayal=%s waits_choice=%s spared=%s maid=%s palace=%s friend_lures=%s saved=%s ok=%s" % [str(named26), str(order26), str(got26), str(read26), str(gone26), str(betray26), str(waits26), str(spared26), str(maid26), str(pal26), str(lured26), str(saved26), str(ok26)])
	hero_name = ""
	story = {"seen": [], "letters": [], "fence": "", "friend": false, "keys": false, "ending": ""}
	scene = null
	friend = null
	scn_no_friend = false
	runs = 0
	mode = "play"
	# 27. сложность: «Тень» видит дальше и наказывает строже, «Карманник» мягче
	var gtest := _enemy("guard", 30.0, 30.0, [])
	difficulty = "pickpocket"
	var s_pick := _sight(gtest)
	var v_pick := _vig()
	_new_run()
	var hp_pick := hero.max_hp
	bank = 100
	mode = "dead"
	_enter_lair()
	var jail_pick: int = int(jail["days"]) if jail != null else 0
	var bank_pick := bank
	jail = null
	difficulty = "shadow"
	var s_sh := _sight(gtest)
	var v_sh := _vig()
	_new_run()
	var hp_sh := hero.max_hp
	bank = 100
	mode = "dead"
	_enter_lair()
	var jail_sh: int = int(jail["days"]) if jail != null else 0
	var bank_sh := bank
	jail = null
	inspect = null
	heat = 0
	difficulty = "base"
	var ok27: bool = s_sh > s_pick and v_sh > v_pick and hp_pick == hp_sh + 1 and jail_pick == 1 and jail_sh == 2 and bank_pick == 100 and bank_sh == 80
	out.append("27 difficulty sight=%.0f/%.0f gain=%.2f/%.2f hp=%d/%d jail=%d/%d bank=%d/%d ok=%s" % [s_pick, s_sh, v_pick, v_sh, hp_pick, hp_sh, jail_pick, jail_sh, bank_pick, bank_sh, str(ok27)])
	mode = "play"
	# 28. бой: своё оружие (нож, праща, сабля), тихие убийства, тела и тревога
	bank = 300
	kits_own = ["knife"]
	kit = "knife"
	var buy28: bool = _arms_act(1) and _arms_act(2) and bank == 100 and kits_own == ["knife", "sling", "sabre"] and kit == "sabre"
	_arms_act(0)
	var free28: bool = kit == "knife" and bank == 100
	daytime = false
	start_district = 0
	_new_run()
	enemies = []
	# праща: камень оглушает
	kit = "sling"
	_reset_actor(Vector2(30.0, 33.4), false)
	var gs28 := _enemy("guard", 36.0, 33.4, [Vector2(36.0, 33.4)], PI / 2.0)
	_start_attack(gs28.pos + Vector2(0, -22))
	var stunned28 := false
	for k in 40:
		_step(0.02)
		stunned28 = stunned28 or gs28.stun > 0.0
	var sling28: bool = stunned28 and not gs28.dead
	# праща: стук о стену уводит стражника на звук
	enemies = []
	_reset_actor(Vector2(30.0, 23.4), false)
	var gw28 := _enemy("guard", 34.0, 24.0, [Vector2(34.0, 24.0)], PI / 2.0)
	_start_attack(hero.pos + Vector2(0, -300))
	_step(0.8)
	var lure28: bool = gw28.state in ["investigate", "search"] and gw28.noise_pos.y < 23.0 * TS
	# сабля: третий удар круговой, бьёт всех вокруг
	kit = "sabre"
	enemies = []
	_reset_actor(Vector2(30.0, 30.0), false)
	var ring28 := []
	for v in [Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(0, 1.4)]:
		var ge := _enemy("guard", 30.0 + v.x, 30.0 + v.y, [], 0.0)
		ge.state = "chase"
		ge.hp = 9
		ring28.append(ge)
	hero.combo = 2
	hero.combo_t = 0.5
	_start_attack(hero.pos + Vector2(100, 0))
	_step(0.4)
	var hit_all := true
	for ge in ring28:
		hit_all = hit_all and ge.hp < 9
	var spin28: bool = hit_all
	# нож: тихое убийство со спины, даже вполоборота
	kit = "knife"
	enemies = []
	_reset_actor(Vector2(30.0, 30.0), false)
	var gk28 := _enemy("guard", 30.0 + 0.6, 30.0 + 0.9, [Vector2(30.6, 30.9)], PI / 2.0 - 0.4)
	gk28.state = "look"
	gk28.wait = 99.0
	var can28 := _can_takedown(gk28)
	noise_vis = 0.0
	_start_attack(gk28.pos)
	_step(0.4)
	var td28: bool = can28 and gk28.dead and noise_vis < 0.3
	# тело увидел другой стражник: тревога
	var gseen := _enemy("guard", 34.0, 30.9, [Vector2(34.0, 30.9)], PI)
	gseen.state = "look"
	gseen.wait = 99.0
	_step(0.2)
	var alarm28: bool = gk28.body_seen and alarm_t > 0.0 and gseen.state == "search"
	# тело оттащить к бочке: там его не найдут
	alarm_t = 0.0
	enemies = [gk28]
	gk28.body_seen = false
	_reset_actor(gk28.pos / TS + Vector2(0.4, 0), false)
	inp["steal2"] = true
	_step(0.02)
	inp["steal2"] = false
	var dragging28: bool = hero_drag == gk28
	var hb28: Dictionary = {}
	for p in props:
		if p.get("hide", "") == "barrel":
			hb28 = p
			break
	_reset_actor((hb28["pos"] + Vector2(40, 40)) / TS, false)
	for k in 20:
		_step(0.02)
	_drag_toggle()
	var gwatch := _enemy("guard", gk28.pos.x / TS + 3.0, gk28.pos.y / TS, [Vector2(gk28.pos.x / TS + 3.0, gk28.pos.y / TS)], PI)
	gwatch.state = "look"
	gwatch.wait = 99.0
	_step(0.2)
	var hidden28: bool = dragging28 and gk28.body_hidden and not gk28.body_seen and alarm_t == 0.0
	kit = "knife"
	kits_own = ["knife"]
	bank = 0
	var ok28: bool = buy28 and free28 and sling28 and lure28 and spin28 and td28 and alarm28 and hidden28
	out.append("28 combat buy=%s select=%s sling_stun=%s stone_lure=%s sabre_spin=%s takedown=%s body_alarm=%s body_hidden=%s ok=%s" % [str(buy28), str(free28), str(sling28), str(lure28), str(spin28), str(td28), str(alarm28), str(hidden28), str(ok28)])
	mode = "play"
	# 29. ничего не дёргается: спрайты стражи и горожан не мигают сторонами, герой и животные тоже
	var jit29 := {}
	for di in 4:
		start_district = mini(di, 2)
		daytime = di == 3
		_new_run()
		hero.pos = lvl.start_pos * TS
		var hist29 := {}
		for fr in 900:
			_step(0.02)
			for e: Enemy in enemies:
				if e.dead:
					continue
				var key29 := e.get_instance_id()
				var df29 := _face_dir(e)
				var dk29: String = "%s%s" % [df29[0], str(df29[1])]
				if not hist29.has(key29):
					hist29[key29] = []
				hist29[key29].append(dk29)
		# мигание: сторона вернулась к прежней меньше чем за 0,3 с (15 кадров)
		var flips29 := 0
		for key29 in hist29:
			var hh29: Array = hist29[key29]
			var last_change := -100
			for i in range(1, hh29.size()):
				if hh29[i] != hh29[i - 1]:
					if i - last_change < 15 and i >= 2 and hh29[i] == hh29[last_change - 1]:
						flips29 += 1
					last_change = i
		jit29[["bazaar", "registan", "mahalla", "day"][di]] = flips29
	daytime = false
	start_district = 0
	var ok29 := true
	for k in jit29:
		ok29 = ok29 and int(jit29[k]) <= 2
	# животное за вором: «идёт» и «стоит» не переключаются каждый кадр
	_new_run()
	enemies = []
	_reset_actor(Vector2(30.0, 30.0), false)
	hero.pets = [{"kind": "dog", "owner": "Чайханщик", "pos": hero.pos + Vector2(-60, 0)}]
	inp["move"] = Vector2.RIGHT
	var toggles29 := 0
	var was29 := false
	for fr in 120:
		_step(0.02)
		if fr == 60:
			inp["move"] = Vector2.ZERO
		var w29: bool = hero.pets[0].get("walk", false)
		if w29 != was29:
			toggles29 += 1
		was29 = w29
	hero.pets = []
	ok29 = ok29 and toggles29 <= 3
	out.append("29 jitter flips=%s pet_toggles=%d ok=%s" % [str(jit29), toggles29, str(ok29)])
	mode = "play"
	daytime = false
	start_district = 0
	# 30. Шахи-Зинда: открывается печатью, ночью двое торговцев не спят, днём паломники; плиты-ловушки
	story["seen"] = []
	var closed30: bool = not ("shahizinda" in _dests())
	story["seen"] = ["seal"]
	var open30: bool = "shahizinda" in _dests()
	story["seen"] = []
	start_district = DISTRICTS.find("shahizinda")
	daytime = false
	_new_run()
	var mer30 := 0
	var awake30 := true
	var pil30 := 0
	for e30: Enemy in enemies:
		if e30.type == "merchant":
			mer30 += 1
			awake30 = awake30 and not e30.doze
		elif e30.type == "citizen":
			pil30 += 1
	var goal30 := false
	var letter30 := false
	for p30 in props:
		if p30["kind"] == "keychest" and p30["label"] == "Тайник Зулмат-бека":
			goal30 = true
		if p30["kind"] == "letter" and p30["letter"] == "shahizinda":
			letter30 = true
	var night30: bool = lvl.key == "shahizinda" and not _is_day() and mer30 == 2 and awake30 and pil30 == 2 and goal30 and letter30 and traps.size() == 8
	# ловушка: шагнул не крадучись — минус сердце и шум; крадучись — видна заранее и не срабатывает
	enemies = []
	var tr30: Dictionary = traps[0]
	hero.inv_t = 0.0
	hero.hp = hero.max_hp
	hero.sneaking = false
	hero.pos = lvl.center_of(tr30["t"])
	_update_traps()
	var hit30: bool = tr30["sprung"] and hero.hp == hero.max_hp - 1
	var tr30b: Dictionary = traps[1]
	hero.inv_t = 0.0
	hero.hp = hero.max_hp
	hero.sneaking = true
	hero.pos = lvl.center_of(tr30b["t"]) + Vector2(0, 50)
	_update_traps()
	var seen30: bool = tr30b["seen"]
	hero.pos = lvl.center_of(tr30b["t"])
	_update_traps()
	var safe30: bool = seen30 and not tr30b["sprung"] and hero.hp == hero.max_hp
	hero.sneaking = false
	daytime = true
	_advance_clock_to(DAY_START)
	_new_run()
	var dpil30 := 0
	var dmer30 := 0
	for e30: Enemy in enemies:
		if e30.type == "citizen":
			dpil30 += 1
		elif e30.type == "merchant":
			dmer30 += 1
	var day30: bool = _is_day() and dpil30 >= 8 and dmer30 == 0
	daytime = false
	start_district = 0
	var ok30: bool = closed30 and open30 and night30 and hit30 and safe30 and day30
	out.append("30 shahizinda dests=%s/%s night=%s trap_hit=%s trap_safe=%s day=%s ok=%s" % [str(closed30), str(open30), str(night30), str(hit30), str(safe30), str(day30), str(ok30)])
	mode = "play"
	# 31. дворец эмира и две концовки: открывается сценой «palace»; перстень со спины — «ушёл из города»,
	# убить и поднять перстень — «трон»; финальная сцена учитывает судьбу скупщика; после финала Зулмат-бека нет
	story = {"seen": [], "letters": [], "fence": "spare", "friend": false, "keys": true, "ending": ""}
	hero_name = "Тимур"
	var closed31: bool = not ("palace" in _dests())
	story["seen"] = ["prologue", "fence_intro", "seal", "friend", "maid", "betrayal", "palace"]
	var open31: bool = "palace" in _dests()
	start_district = DISTRICTS.find("palace")
	daytime = false
	_new_run()
	var z31: Enemy = null
	for e31: Enemy in enemies:
		if e31.boss == "zulmat":
			z31 = e31
	var npc31 := false
	for p31 in props:
		if p31["kind"] == "npc":
			npc31 = true
	var boss31: bool = z31 != null and z31.hp == 10 and z31.style == "emir" and npc31 and not hero.key
	z31.robbed = true
	_boss_robbed(z31)
	var rob31: bool = hero.key and pending_ending == "rob" and story["ending"] == ""
	var old_god := god
	god = false
	hero.inv_t = 0.0
	_hurt_hero(100, hero.pos + Vector2.RIGHT)
	god = old_god
	var saved31 = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	rob31 = rob31 and mode == "dead" and saved31["story"]["ending"] == ""
	_new_run()
	rob31 = rob31 and pending_ending == ""
	_ring_taken("rob")
	hero.pos = lvl.gate_pos + Vector2(0, 30)
	enemies = []
	_interact()
	var win31: bool = story["ending"] == "rob" and mode == "win" and win_info.get("district", "") == "palace"
	mode = "play"
	_enter_lair()
	var end31: bool = scene != null and scene["id"] == "end_rob" and str(scene["lines"]).contains("Караван в Бухару")
	_scene_skip()
	# второй путь: в бою, скупщик убит
	story["ending"] = ""
	story["fence"] = "kill"
	story["seen"].erase("end_rob")
	_new_run()
	for e31: Enemy in enemies:
		if e31.boss == "zulmat":
			z31 = e31
	_kill_enemy(z31, true)
	var ring31: Dictionary = {}
	for p31 in props:
		if p31["kind"] == "ring":
			ring31 = p31
	var kill31: bool = not ring31.is_empty() and not hero.key
	if kill31:
		_take_prop(ring31)
	kill31 = kill31 and hero.key and story["ending"] == "" and pending_ending == "throne"
	_win()
	kill31 = kill31 and story["ending"] == "throne"
	mode = "play"
	_enter_lair()
	var end31b: bool = scene != null and scene["id"] == "end_throne" and str(scene["lines"]).contains("через стену") == false and str(scene["lines"]).contains("настороженно")
	_scene_skip()
	_new_run()
	var gone31 := true
	for e31: Enemy in enemies:
		if e31.boss == "zulmat":
			gone31 = false
	start_district = 0
	mode = "play"
	var ok31: bool = closed31 and open31 and boss31 and rob31 and win31 and end31 and kill31 and end31b and gone31
	out.append("31 palace dests=%s/%s boss=%s rob=%s win=%s end_rob=%s kill=%s end_throne=%s post_game=%s ok=%s" % [str(closed31), str(open31), str(boss31), str(rob31), str(win31), str(end31), str(kill31), str(end31b), str(gone31), str(ok31)])
	story = {"seen": [], "letters": [], "fence": "", "friend": false, "keys": false, "ending": ""}
	# 32. новые стражники: пёс чует вора в бочке и лает (стража идёт на лай), лепёшка его успокаивает;
	# щитоносец отбивает удар спереди, со спины ранен; пинок выбивает щит, и удар спереди проходит
	start_district = DISTRICTS.find("mahalla")
	_new_run()
	enemies = []
	var dog32 := _enemy("hound", 20.0, 36.0, [Vector2(20.0, 36.0)])
	var g32 := _enemy("guard", 20.0, 30.0, [Vector2(20.0, 30.0)], -PI / 2.0)
	var bar32: Dictionary = {}
	for p32 in props:
		if p32.get("hide", "") == "barrel":
			bar32 = p32
	hero.pos = dog32.pos + Vector2(80, 0)
	_enter_hide(bar32)
	hero.hide["phase"] = "inside"
	hero.pos = dog32.pos + Vector2(80, 0)
	for k32 in 10:
		_update_enemy(dog32, 0.1)
		_update_enemy(g32, 0.1)
	var bark32: bool = dog32.state == "chase" and g32.state == "investigate"
	hero.hide = null
	hero.treats = 1
	var tg32 := _interact_target()
	var feedable32: bool = tg32.get("type", "") == "feed"
	_interact()
	for k32 in 10:
		_update_enemy(dog32, 0.1)
	var fed32: bool = feedable32 and hero.treats == 0 and dog32.fed_t > 0.0 and dog32.state == "fed"
	enemies = []
	var sh32 := _enemy("shield", 20.0, 30.0, [Vector2(20.0, 30.0)], 0.0)
	_hurt_enemy(sh32, 1, Vector2(-1, 0), 0.0)
	var block32: bool = sh32.hp == 5
	sh32.face = 0.0
	_hurt_enemy(sh32, 1, Vector2(1, 0), 0.0)
	var back32: bool = sh32.hp == 4
	sh32.face = PI
	sh32.stun = 0.0
	sh32.state = "patrol"
	hero.pos = sh32.pos + Vector2(-60, 0)
	hero.kick_cd = 0.0
	_kick(sh32.pos)
	var broke32: bool = sh32.brk_t > 0.0 and sh32.stun > 0.0
	_hurt_enemy(sh32, 1, Vector2(1, 0), 0.0)
	var kicked32: bool = broke32 and sh32.hp == 3
	enemies = []
	start_district = 0
	mode = "play"
	var ok32: bool = bark32 and fed32 and block32 and back32 and kicked32
	out.append("32 guards dog_barks=%s dog_fed=%s shield_blocks=%s shield_back=%s kick_breaks=%s ok=%s" % [str(bark32), str(fed32), str(block32), str(back32), str(kicked32), str(ok32)])
	# 33. музыка: в логове переборы, ночью хиджаз, днём дорийский лад, в погоне остинато и ещё 3 с после;
	# M выключает; дорожки собираются кодом, зациклены и не пустые
	music_on = true
	mode = "lair"
	var lair33: bool = _music_want() == "mus_lair"
	start_district = 0
	daytime = false
	_new_run()
	enemies = []
	var g33 := _enemy("guard", 20.0, 30.0, [Vector2(20.0, 30.0)])
	mus_cur = _music_want()
	var night33: bool = mus_cur == "mus_night"
	g33.state = "chase"
	mus_cur = _music_want()
	var chase33: bool = mus_cur == "mus_chase"
	g33.state = "patrol"
	_update_music(1.0)
	var hold33: bool = _music_want() == "mus_chase"
	_update_music(2.5)
	var back33: bool = _music_want() == "mus_night"
	daytime = true
	_advance_clock_to(DAY_START)
	_new_run()
	mus_cur = ""
	var day33: bool = _music_want() == "mus_day"
	music_on = false
	var off33: bool = _music_want() == ""
	music_on = true
	daytime = false
	start_district = DISTRICTS.find("palace")
	_new_run()
	enemies = []
	mus_cur = ""
	var pal33: bool = _music_want() == "mus_palace"
	start_district = DISTRICTS.find("shahizinda")
	_new_run()
	enemies = []
	var shz33: bool = _music_want() == "mus_shz"
	scene = {"id": "end_rob"}
	var end33: bool = _music_want() == "mus_end"
	scene = null
	start_district = 0
	off33 = off33 and pal33 and shz33 and end33
	music_on = true
	daytime = false
	var w33: AudioStreamWAV = Mus.get_stream("mus_chase")
	var peak33 := 0
	for i33 in range(0, w33.data.size() - 1, 200):
		peak33 = maxi(peak33, absi(w33.data.decode_s16(i33)))
	var track33: bool = w33.loop_mode == AudioStreamWAV.LOOP_FORWARD and absf(float(w33.data.size() / 2) / float(Mus.RATE) - 12.8) < 0.1 and peak33 > 8000
	enemies = []
	mode = "play"
	var ok33: bool = lair33 and night33 and chase33 and hold33 and back33 and day33 and off33 and track33
	out.append("33 music lair=%s night=%s chase=%s hold=%s calm=%s day=%s off=%s track=%s ok=%s" % [str(lair33), str(night33), str(chase33), str(hold33), str(back33), str(day33), str(off33), str(track33), str(ok33)])
	# 37. обучение: подсказки по одной, потом не повторяются
	tutor.enabled = true
	tutor.done = false
	tutor.step = 0
	start_district = 0
	daytime = false
	_enter_lair()
	scene = null
	jail = null
	inspect = null
	var seq := []
	seq.append(tutor.current(self))
	streets.home = Vector2(250, 455)
	tutor.update(self, 0.05)
	seq.append(tutor.current(self))
	streets.walking = false
	lair_tab = "stash"
	tutor.update(self, 0.05)
	seq.append(tutor.current(self))
	streets.walk_again(self)
	tutor.update(self, 0.05)
	seq.append(tutor.current(self))
	streets.walking = false
	tutor.update(self, 0.05)
	streets.walk_again(self)
	tutor.update(self, 0.05)
	seq.append(tutor.current(self))
	_new_run()
	tutor.update(self, 0.05)
	seq.append(tutor.current(self))
	hero.sneaking = true
	hero.moving = true
	for k37 in 30:
		tutor.update(self, 0.05)
	seq.append(tutor.current(self))
	stat["pickpocket"] = 1
	tutor.update(self, 0.05)
	seq.append(tutor.current(self))
	inp["attack"] = true
	inp["roll"] = true
	tutor.update(self, 0.05)
	inp["attack"] = false
	inp["roll"] = false
	seq.append(tutor.current(self))
	for k37 in 420:
		tutor.update(self, 0.05)
	var kept37 = preload("res://tutor.gd").new()
	kept37.restore(tutor.data())
	var want37 := ["walk", "chest", "back", "menu", "door", "sneak", "steal", "fight", "goal"]
	out.append("37 tutor steps=%s done=%s remembered=%s" % [str(seq == want37), str(tutor.done), str(kept37.done)])
	tutor.enabled = false
	mode = "play"
	# 34b. в логове вор ходит сразу, без отдельной кнопки
	_enter_lair()
	var walk34b: bool = streets.walking and streets.station() == -1
	streets.walking = false
	_enter_lair()
	out.append("34b lair walk_by_default=%s" % str(walk34b and streets.walking))
	# 34a. вторым никто не управляет: Карим идёт следом, камера остаётся на первом
	coop = true
	start_district = 0
	daytime = false
	_new_run()
	enemies = []
	hero.pos = lvl.start_pos * TS
	p2["pos"] = hero.pos
	inp2["move"] = Vector2.ZERO
	for k34a in 40:
		hero.pos = _slide(hero.pos, Vector2(215.0 * 0.05, 0.0), HERO_R)
		_update_p2(0.05)
	cam_f = hero.pos - Vector2(640, 380)
	for k34a in 40:
		_update_cam(0.05)
	var want := hero.pos - Vector2(640, 380)
	want.x = clampf(want.x, 0.0, Lvl.W * TS - 1280.0)
	want.y = clampf(want.y, 0.0, Lvl.H * TS - 720.0)
	out.append("34a karim_idle follows=%s camera_on_hero=%s" % [str(p2["pos"].distance_to(hero.pos) < 130.0), str(cam.distance_to(want) < 3.0)])
	p2 = null
	# 34. кооп: Карим на стрелках ходит, не отходит дальше экрана, стражник видит и гонится за ним,
	# тихо убирает со спины, крадёт в общий мешок, свистом уводит стражу, оглушённый возвращается
	coop = true
	start_district = 0
	daytime = false
	_new_run()
	var spawn34: bool = p2 != null and int(p2["hp"]) == 3
	enemies = []
	hero.pos = lvl.start_pos * TS
	p2["pos"] = hero.pos + Vector2(40, 0)
	var p0_34: Vector2 = p2["pos"]
	inp2["move"] = Vector2(1, 0)
	for k34 in 30:
		_update_p2(0.05)
	inp2["move"] = Vector2.ZERO
	var walk34: bool = p2["pos"].x > p0_34.x + 30.0
	inp2["move"] = Vector2(1, 0)
	for k34 in 200:
		_update_p2(0.05)
	inp2["move"] = Vector2.ZERO
	var leash34: bool = p2["pos"].x - hero.pos.x <= P2_LEASH.x + 1.0
	# стражник смотрит на Карима: погоня за ним, а не за первым вором
	hero.pos = lvl.start_pos * TS
	hero.sneaking = true
	p2["pos"] = hero.pos + Vector2(120, 0)
	p2["sneak"] = false
	var g34 := _enemy("guard", 0.0, 0.0, [])
	g34.pos = p2["pos"] + Vector2(180, 0)
	g34.wps = [g34.pos]
	g34.face = PI
	g34.base_face = PI
	for k34 in 40:
		_update_enemy(g34, 0.05)
	var chase34: bool = g34.state == "chase" and g34.chase_p2
	# свист уводит другого стражника к Кариму
	var g34b := _enemy("guard", 0.0, 0.0, [])
	g34b.pos = p2["pos"] + Vector2(0, 200)
	g34b.wps = [g34b.pos]
	g34b.face = PI / 2.0
	p2["whistle"] = 0.0
	inp2["whistle"] = true
	_update_p2(0.05)
	inp2["whistle"] = false
	var whistle34: bool = g34b.state == "investigate"
	# тихо со спины
	enemies = []
	var g34c := _enemy("guard", 0.0, 0.0, [])
	g34c.pos = p2["pos"] + Vector2(50, 0)
	g34c.wps = [g34c.pos]
	g34c.face = 0.0
	g34c.state = "look"
	p2["face"] = 0.0
	p2["cd"] = 0.0
	_p2_strike()
	var kill34: bool = g34c.dead
	# добыча в общий мешок
	var c0_34 := hero.coins + _bag_value()
	var loot34 := _prop("coin", 0.0, 0.0, [], false, "loot", {"label": "Монеты", "value": 20, "time": 0.3})
	loot34["pos"] = p2["pos"] + Vector2(20, 0)
	_p2_use()
	for k34 in 10:
		_update_p2(0.05)
	var loot34ok: bool = loot34["taken"] and hero.coins + _bag_value() > c0_34
	# оглушили — встаёт через 8 секунд рядом с первым
	p2["hp"] = 1
	_p2_hurt(p2["pos"] + Vector2(30, 0))
	var down34: bool = float(p2["down"]) > 0.0
	for k34 in 170:
		_update_p2(0.05)
	var up34: bool = down34 and float(p2["down"]) <= 0.0 and int(p2["hp"]) == 3 and p2["pos"].distance_to(hero.pos) < 80.0
	hero.sneaking = false
	coop = false
	p2 = null
	enemies = []
	mode = "play"
	var ok34: bool = spawn34 and walk34 and leash34 and chase34 and whistle34 and kill34 and loot34ok and up34
	out.append("34 coop spawn=%s walk=%s leash=%s guard_chases_p2=%s whistle=%s backstab=%s shared_loot=%s revive=%s ok=%s" % [str(spawn34), str(walk34), str(leash34), str(chase34), str(whistle34), str(kill34), str(loot34ok), str(up34), str(ok34)])
	out.append("35 streets ok=%s" % str(preload("res://tools/streets_test.gd").run(self)))
	out.append("36 atmosphere ok=%s" % str(preload("res://tools/atmosphere_test.gd").run(self)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	for l in out:
		print("SCN ", l)
	get_tree().quit()

# ровность движения героя на экране (камера + прижатие спрайта к пикселям)
func _cam_test(even: bool) -> String:
	enemies = []
	_reset_actor(Vector2(26.0, 30.0), false)
	cam_f = hero.pos - Vector2(640, 380)
	cam = cam_f.round()
	var prev := 0.0
	var mx := 0.0
	var back := 0.0
	for i in 150:
		var dtv := 0.0167 if even else (0.008 if i % 2 == 0 else 0.026)
		inp["move"] = Vector2(1, 0)
		time += dtv
		var hx0 := hero.pos.x
		_update_play(dtv)
		_update_cam(dtv)
		var sx := roundf(hero.pos.x) - cam.x
		var blocked_now := hero.pos.x - hx0 < 215.0 * dtv * 0.95
		if i > 40 and not blocked_now:
			mx = maxf(mx, absf(sx - prev))
			back = maxf(back, prev - sx)
		prev = sx
	inp["move"] = Vector2.ZERO
	return "7 screen_x %s dt: max_abs_step=%.1f max_backward=%.1f" % ["even" if even else "uneven", mx, back]
