extends Node2D
# Тень Самарканда: Базар. Вор, скрытность, кража, бой.
# Управление: WASD ходьба, Shift красться, Пробел перекат, ЛКМ удар,
# E украсть или взять, Tab — сумка.
# Между забегами: логово вора (mode = "lair"), где добыча тратится на улучшения.
# Тест: Godot --headless --fixed-fps 60 --path . -- --autotest
# Снимок: Godot --path . -- --shot=файл.png --tp=6,35 --wait=1.0

const Pix := preload("res://pix.gd")
const Rig := preload("res://rig.gd")
const Lvl := preload("res://level.gd")
const Sfx := preload("res://sfx.gd")
const Ears := preload("res://ears.gd")
const Mus := preload("res://music.gd")
const Ost := preload("res://ost.gd")
const TS := 48.0
const HERO_R := 13.0
const Opt := preload("res://options.gd")      # настройки: графика, звук, эффекты
const SAVE := "user://save.json"
const AUTOSAVE_SECONDS := 60.0

const WEAPONS := {
	"halberd": {"name":"Алебарда","spr":"halberd","range":126.0,"arc":2.4,"dmg":2,"dur":0.55,"cd":0.83,"noise":4.0,"stun":0.16,"max":-1,"kind":"melee"},
	"scatter": {"name":"Мушкетон","spr":"scatter","range":260.0,"arc":0.36,"dmg":1,"dur":0.30,"cd":1.25,"noise":10.0,"max":-1,"kind":"scatter"},
	"crossbow": {"name":"Арбалет","spr":"crossbow","range":0.0,"arc":0.0,"dmg":3,"dur":0.58,"cd":1.55,"noise":3.0,"max":-1,"kind":"crossbow"},
	"warhammer": {"name":"Боевой молот","spr":"warhammer","range":101.0,"arc":1.5,"dmg":3,"dur":0.62,"cd":0.86,"noise":5.5,"stun":0.45,"max":-1,"kind":"melee"},
	"sickle": {"name":"Боевой серп","spr":"sickle","range":95.0,"arc":1.65,"dmg":1,"dur":0.35,"cd":0.48,"noise":1.7,"max":-1,"kind":"melee"},
	"matchlock": {"name":"Фитильное ружьё","spr":"matchlock","range":0.0,"arc":0.0,"dmg":5,"dur":0.54,"cd":2.4,"noise":13.0,"max":-1,"kind":"gun"},
	"shamshir": {"name":"Шамшир","spr":"shamshir","range":122.0,"arc":1.85,"dmg":2,"dur":0.37,"cd":0.52,"noise":2.8,"max":-1,"kind":"melee"},
	# своё оружие вора (комплект выбирается в логове, вкладка «Оружие»)
	# сковано дома (smithy.gd)
	"my_pchak": {"name": "Чустский пчак", "spr": "pchak", "range": 76.0, "arc": 2.0, "dmg": 2, "dur": 0.24, "cd": 0.28, "noise": 1.0, "max": -1, "kind": "melee", "double": true},
	"my_axe": {"name": "Ойболта", "spr": "axe", "range": 96.0, "arc": 2.5, "dmg": 3, "dur": 0.48, "cd": 0.7, "noise": 4.0, "max": -1, "stun": 0.7, "kind": "melee", "cleave": true, "push": 420.0},
	"my_mace": {"name": "Шашпар", "spr": "mace", "range": 92.0, "arc": 1.9, "dmg": 2, "dur": 0.44, "cd": 0.62, "noise": 4.0, "max": -1, "stun": 0.5, "kind": "melee", "cleave": true, "push": 260.0},
	"my_spear": {"name": "Найза", "spr": "spear", "range": 152.0, "arc": 0.8, "dmg": 3, "dur": 0.42, "cd": 0.58, "noise": 2.2, "max": -1, "kind": "melee", "push": 420.0},
	"bulat": {"name": "Булатная сабля", "spr": "bl_sabre", "range": 114.0, "arc": 2.5, "dmg": 3, "dur": 0.33, "cd": 0.4, "noise": 2.4, "max": -1, "kind": "melee", "cleave": true},
	"sling": {"name": "Праща", "spr": "sling", "range": 56.0, "arc": 1.8, "dmg": 1, "dur": 0.32, "cd": 0.7, "noise": 0.6, "max": -1, "kind": "sling", "stun": 1.6},
	"kit_sabre": {"name": "Своя сабля", "spr": "sword", "range": 100.0, "arc": 2.5, "dmg": 2, "dur": 0.34, "cd": 0.44, "noise": 3.2, "max": -1, "kind": "melee"},
	"dagger": {"name": "Кинжал", "spr": "dagger", "range": 64.0, "arc": 2.0, "dmg": 1, "dur": 0.30, "cd": 0.36, "noise": 2.5, "max": -1, "kind": "melee"},
	"spear": {"name": "Копьё", "spr": "spear", "range": 150.0, "arc": 0.7, "dmg": 2, "dur": 0.42, "cd": 0.6, "noise": 3.0, "max": 28, "kind": "melee"},
	"mace": {"name": "Булава", "spr": "mace", "range": 86.0, "arc": 2.2, "dmg": 3, "dur": 0.6, "cd": 0.9, "noise": 5.0, "max": 26, "stun": 1.3, "kind": "melee"},
	"sabre": {"name": "Сабля", "spr": "sword", "range": 96.0, "arc": 2.4, "dmg": 2, "dur": 0.36, "cd": 0.46, "noise": 3.5, "max": 30, "kind": "melee"},
	"bow": {"name": "Лук", "spr": "bow", "range": 0.0, "arc": 0.0, "dmg": 2, "dur": 0.35, "cd": 0.62, "noise": 1.5, "max": 34, "kind": "bow"},
	# с прилавков дневной ярмарки
	"axe": {"name": "Топор", "spr": "axe", "range": 84.0, "arc": 2.4, "dmg": 3, "dur": 0.5, "cd": 0.75, "noise": 4.5, "max": 24, "stun": 0.6, "kind": "melee"},
	"pchak": {"name": "Пчак", "spr": "pchak", "range": 70.0, "arc": 2.0, "dmg": 2, "dur": 0.26, "cd": 0.3, "noise": 2.0, "max": 38, "kind": "melee"},
	"shield": {"name": "Щит", "spr": "shield", "range": 60.0, "arc": 2.0, "dmg": 1, "dur": 0.3, "cd": 0.5, "noise": 3.0, "max": 36, "stun": 1.4, "kind": "melee", "block": true},
	# зачарованные клинки (BLADES): не ломаются, бьют только когда надпись прочитана
	"blade_pchak": {"name": "Персидский пчак", "spr": "bl_pchak", "range": 76.0, "arc": 2.1, "dmg": 3, "dur": 0.24, "cd": 0.28, "noise": 1.0, "max": -1, "kind": "melee"},
	"blade_sabre": {"name": "Сабля с вязью", "spr": "bl_sabre", "range": 104.0, "arc": 2.6, "dmg": 4, "dur": 0.36, "cd": 0.46, "noise": 3.0, "max": -1, "stun": 0.5, "kind": "melee"},
	"blade_star": {"name": "Звёздный клинок", "spr": "bl_star", "range": 116.0, "arc": 3.0, "dmg": 3, "dur": 0.34, "cd": 0.42, "noise": 2.5, "max": -1, "stun": 0.8, "kind": "melee"},
	# приёмы и супер-удары всего оружия: feats.gd. Новое (24.12) только в конец: по номеру в этом списке друг по сети узнаёт, что в руке
	"whip": {"name": "Кнут", "spr": "whip", "range": 176.0, "arc": 0.55, "dmg": 1, "dur": 0.42, "cd": 0.6, "noise": 3.4, "max": 40, "kind": "melee"},
	"flail": {"name": "Цеп", "spr": "flail", "range": 108.0, "arc": 1.9, "dmg": 2, "dur": 0.5, "cd": 0.74, "noise": 4.4, "max": 29, "kind": "melee"},
	"twin": {"name": "Парные кинжалы", "spr": "twin", "range": 70.0, "arc": 2.0, "dmg": 1, "dur": 0.27, "cd": 0.32, "noise": 1.8, "max": 50, "kind": "melee"},
	"kard": {"name": "Кард", "spr": "kard", "range": 86.0, "arc": 1.1, "dmg": 2, "dur": 0.32, "cd": 0.44, "noise": 1.8, "max": 35, "kind": "melee"},
	"kisten": {"name": "Кистень", "spr": "kisten", "range": 118.0, "arc": 1.7, "dmg": 2, "dur": 0.42, "cd": 0.62, "noise": 3.2, "max": 33, "kind": "melee"},
	"staff": {"name": "Посох дервиша", "spr": "staff", "range": 118.0, "arc": 2.6, "dmg": 1, "dur": 0.36, "cd": 0.44, "noise": 2.4, "max": 45, "kind": "melee"},
	"chekan": {"name": "Чекан", "spr": "chekan", "range": 84.0, "arc": 1.5, "dmg": 2, "dur": 0.44, "cd": 0.64, "noise": 3.4, "max": 31, "kind": "melee"},
	"claws": {"name": "Тигриные когти", "spr": "claws", "range": 58.0, "arc": 2.2, "dmg": 1, "dur": 0.22, "cd": 0.26, "noise": 0.4, "max": 58, "kind": "melee"},
	# голые руки, пока копьё торчит в стене (javelin.gd)
	"fist": {"name": "Кулаки", "spr": "fist", "range": 64.0, "arc": 1.3, "dmg": 1, "dur": 0.24, "cd": 0.3, "noise": 1.0, "max": -1, "stun": 0.25, "kind": "melee", "push": 180.0},
	# новое (26.12): newarms.gd
	"zulfikar": {"name": "Зульфикар", "spr": "zulfikar", "range": 126.0, "arc": 2.8, "dmg": 3, "dur": 0.58, "cd": 0.82, "noise": 4.2, "stun": 0.3, "max": 32, "kind": "melee", "cleave": true, "push": 320.0},
	"chakra": {"name": "Чакра", "spr": "chakra", "range": 0.0, "arc": 0.0, "dmg": 2, "dur": 0.34, "cd": 0.46, "noise": 1.4, "max": 44, "kind": "disc"},
	"throwing": {"name": "Метательные ножи", "spr": "throwing", "range": 0.0, "arc": 0.0, "dmg": 1, "dur": 0.24, "cd": 0.3, "noise": 0.5, "max": 70, "kind": "knives"},
	"fire_pot": {"name": "Огненный горшок", "spr": "fire_pot", "range": 0.0, "arc": 0.0, "dmg": 1, "dur": 0.5, "cd": 1.5, "noise": 2.0, "max": 16, "kind": "pot"},
	"blowpipe": {"name": "Духовая трубка", "spr": "blowpipe", "range": 0.0, "arc": 0.0, "dmg": 1, "dur": 0.44, "cd": 1.2, "noise": 0.2, "max": 25, "kind": "pipe"},
	"war_fan": {"name": "Боевые веера", "spr": "war_fan", "range": 76.0, "arc": 2.4, "dmg": 1, "dur": 0.25, "cd": 0.29, "noise": 1.2, "max": 54, "kind": "melee"},
	# из дерева и камня (tiers.gd): железные выше
	"wood_dagger": {"name": "Деревянный нож", "spr": "dagger", "range": 64.0, "arc": 2.0, "dmg": 1, "dur": 0.30, "cd": 0.36, "noise": 2.5, "max": 14, "kind": "melee"},
	"stone_dagger": {"name": "Каменный нож", "spr": "dagger", "range": 64.0, "arc": 2.0, "dmg": 1, "dur": 0.30, "cd": 0.42, "noise": 2.5, "max": 23, "kind": "melee"},
	"wood_sabre": {"name": "Деревянная сабля", "spr": "sword", "range": 96.0, "arc": 2.4, "dmg": 1, "dur": 0.36, "cd": 0.46, "noise": 3.5, "max": 12, "kind": "melee"},
	"stone_sabre": {"name": "Каменная сабля", "spr": "sword", "range": 96.0, "arc": 2.4, "dmg": 2, "dur": 0.36, "cd": 0.54, "noise": 3.5, "max": 20, "kind": "melee"},
	"wood_spear": {"name": "Деревянное копьё", "spr": "spear", "range": 150.0, "arc": 0.7, "dmg": 1, "dur": 0.42, "cd": 0.6, "noise": 3.0, "max": 11, "kind": "melee"},
	"stone_spear": {"name": "Каменное копьё", "spr": "spear", "range": 150.0, "arc": 0.7, "dmg": 2, "dur": 0.42, "cd": 0.71, "noise": 3.0, "max": 19, "kind": "melee"},
	"wood_mace": {"name": "Деревянная булава", "spr": "mace", "range": 86.0, "arc": 2.2, "dmg": 2, "dur": 0.6, "cd": 0.9, "noise": 5.0, "max": 10, "stun": 1.3, "kind": "melee"},
	"stone_mace": {"name": "Каменная булава", "spr": "mace", "range": 86.0, "arc": 2.2, "dmg": 3, "dur": 0.6, "cd": 1.06, "noise": 5.0, "max": 18, "stun": 1.3, "kind": "melee"},
	"wood_axe": {"name": "Деревянный топор", "spr": "axe", "range": 84.0, "arc": 2.4, "dmg": 2, "dur": 0.5, "cd": 0.75, "noise": 4.5, "max": 9, "stun": 0.6, "kind": "melee"},
	"stone_axe": {"name": "Каменный топор", "spr": "axe", "range": 84.0, "arc": 2.4, "dmg": 3, "dur": 0.5, "cd": 0.88, "noise": 4.5, "max": 17, "stun": 0.6, "kind": "melee"},
	"wood_twin": {"name": "Деревянные кинжалы", "spr": "twin", "range": 70.0, "arc": 2.0, "dmg": 1, "dur": 0.27, "cd": 0.32, "noise": 1.8, "max": 22, "kind": "melee"},
	"stone_twin": {"name": "Каменные кинжалы", "spr": "twin", "range": 70.0, "arc": 2.0, "dmg": 1, "dur": 0.27, "cd": 0.38, "noise": 1.8, "max": 36, "kind": "melee"},
	"wood_flail": {"name": "Деревянный цеп", "spr": "flail", "range": 108.0, "arc": 1.9, "dmg": 1, "dur": 0.5, "cd": 0.74, "noise": 4.4, "max": 13, "kind": "melee"},
	"stone_flail": {"name": "Каменный цеп", "spr": "flail", "range": 108.0, "arc": 1.9, "dmg": 2, "dur": 0.5, "cd": 0.87, "noise": 4.4, "max": 21, "kind": "melee"},
	# награда из Шахи-Зинды (zinda.gd): обухом, тихо и без сил с первого удара
	"blade_zinda": {"name": "Пчак с вязью", "spr": "bl_pchak", "range": 76.0, "arc": 2.0, "dmg": 2, "dur": 0.26, "cd": 0.32, "noise": 0.6, "max": -1, "stun": 1.5, "kind": "melee"},
	# медное (copper.gd): только своей ковки, между каменным и железным
	"copper_dagger": {"name": "Медный нож", "spr": "dagger", "range": 66.0, "arc": 2.0, "dmg": 1, "dur": 0.29, "cd": 0.35, "noise": 2.2, "max": 30, "kind": "melee"},
	"copper_sabre": {"name": "Медная сабля", "spr": "sword", "range": 98.0, "arc": 2.4, "dmg": 2, "dur": 0.37, "cd": 0.49, "noise": 3.8, "max": 26, "kind": "melee"},
	"copper_spear": {"name": "Медное копьё", "spr": "spear", "range": 148.0, "arc": 0.9, "dmg": 2, "dur": 0.43, "cd": 0.64, "noise": 3.2, "max": 24, "kind": "melee"},
	"copper_mace": {"name": "Медная булава", "spr": "mace", "range": 88.0, "arc": 2.2, "dmg": 3, "dur": 0.6, "cd": 0.97, "noise": 6.0, "max": 22, "stun": 1.3, "kind": "melee"},
	"copper_axe": {"name": "Медный топор", "spr": "axe", "range": 88.0, "arc": 2.4, "dmg": 3, "dur": 0.5, "cd": 0.8, "noise": 4.6, "max": 21, "stun": 0.6, "kind": "melee"},
	# древнее (relics.gd): каждое находят один раз за игру, купить и сковать нельзя
	"akinak": {"name": "Акинак", "spr": "akinak", "range": 76.0, "arc": 1.1, "dmg": 1, "dur": 0.22, "cd": 0.27, "noise": 1.4, "max": -1, "kind": "melee"},
	"orlat": {"name": "Меч Орлата", "spr": "orlat", "range": 132.0, "arc": 2.2, "dmg": 3, "dur": 0.52, "cd": 0.76, "noise": 4.0, "stun": 0.2, "max": -1, "kind": "melee", "push": 240.0},
	"mahayra": {"name": "Махайра", "spr": "mahayra", "range": 100.0, "arc": 1.9, "dmg": 2, "dur": 0.42, "cd": 0.58, "noise": 3.2, "max": -1, "kind": "melee"},
	"gurz": {"name": "Бычий гурз", "spr": "gurz", "range": 90.0, "arc": 1.9, "dmg": 3, "dur": 0.62, "cd": 0.92, "noise": 5.0, "max": -1, "stun": 0.5, "kind": "melee", "cleave": true, "push": 260.0},
	"baktra": {"name": "Топор Бактрии", "spr": "baktra", "range": 90.0, "arc": 2.0, "dmg": 3, "dur": 0.5, "cd": 0.74, "noise": 4.2, "max": -1, "stun": 0.3, "kind": "melee", "push": 200.0},
}

# Зачарованные клинки: на клинке вязь (арабская или персидская), на нём чары.
# Пока надпись не прочитана, клинком нельзя биться совсем. Прочесть: писец в логове (деньги и дни)
# или свиток-ключ к этой вязи из медресе Регистана (сразу). Надписи рисуются как узор, без текста.
const BLADES := {
	"blade_pchak": {"name": "Пчак с персидской вязью", "script": "fa", "seed": 7, "where": "сундук с монетами в хранилище Базара", "desc": "Бьёт быстро и почти беззвучно."},
	"blade_sabre": {"name": "Сабля с арабской вязью", "script": "ar", "seed": 19, "where": "сундук казначея в медресе Шердор", "desc": "Тяжёлый удар: 4 урона, оглушает."},
	"blade_star": {"name": "Клинок звёздной вязи", "script": "ar", "seed": 31, "where": "сундук мударриса в медресе Улугбека", "desc": "Самый длинный и широкий взмах."},
	"blade_zinda": {"name": "Пчак с вязью из Шахи-Зинды", "script": "us", "seed": 53, "where": "подарок отца Жасура", "desc": "Бей обухом: тихо, и враг надолго оглушён."},
}
const SCRIPTS := {"ar": "арабская вязь", "fa": "персидская вязь", "us": "старая вязь мастеров"}
const SCRIBE_COST := 90      # писец берётся за надпись
const SCRIBE_DAYS := 2       # столько забегов (дней) он читает
const SCRIBE_WAIT := 20      # подождать день у писца: еда и чай

# Укрытия: в бочке затекают ноги, в фонтане кончается воздух; потом вор вылезает сам.
# В толпе (только днём) можно стоять или красться среди прохожих.
const HIDE_TIME := {"nook": 45.0, "barrel": 8.0, "fountain": 6.0, "tree": 12.0, "bale": 90.0}
const HIDE_IN := 0.5
const HIDE_OUT := 0.4

# Голод: сытость 0..100 падает за забег (быстрее на бегу), хранится между забегами. За сутки уходит примерно один обед (плов).
# Ниже HUNGRY урчит живот (слышно рядом), на нуле вор слабеет, медленнее и иногда падает в обморок.
# Еда на прилавках иногда несвежая (над ней мухи): от неё тошнит.
const HUNGER_DRAIN := 100.0 / (38.0 * 60.0)  # в секунду: от полной до нуля почти двое суток
const HUNGRY := 25.0


# Живые сутки, как в Minecraft: цикл 20 минут (clock, секунды 0..CYCLE, сохраняется).
# 0–90 рассвет, 90–690 день, 690–780 закат, 780–1200 ночь. Время идёт и в забеге, и в логове.
# Кровать в логове проспит до утра или до вечера.
const CYCLE := 1200.0
const DAWN_END := 90.0
const DAY_END := 690.0
const DUSK_END := 780.0
const DAY_START := 140.0      # выход «днём», если сейчас ночь: утро, 08:00
const FIRST_EVENING := 660.0  # первый выход новой игры: у своей двери, 18:24, ещё светло
const NIGHT_START := 803.4    # выход «ночью», если сейчас день: вечер, 21:00

# Животные: на Базаре можно увести пса чайханщика, кошку с прилавка и верблюда из двора.
# У каждого примета, по ней хозяин и стража узнают своё. Скрыть: сменить ошейник (навсегда),
# постричь или перекрасить хной (на несколько дней, потом примета проступает). Продать можно скупщику.
const Pets := preload("res://pets.gd")
const Steed := preload("res://steed.gd")             # верхом
const Feats := preload("res://feats.gd")
const Combos := preload("res://combos.gd")
const Moves := preload("res://moves.gd")          # боевые приёмы вдвоём со стражником
const Look := preload("res://look.gd")               # куда смотрит вор
const Goals := preload("res://goals.gd")             # цели
const Road := preload("res://road.gd")               # места открываются по сюжету
const Chapter := preload("res://chapter.gd")         # первая глава: задания вместо уроков
const Guides := preload("res://guides.gd")          # подсказки при первом открытии окон
const Chapter2 := preload("res://chapter2.gd")       # вторая глава: лавка
const Lesson := preload("res://lesson.gd")           # уроки меди и закалки
const MoveLevels := preload("res://move_levels.gd")   # приём за уровень
const Cart := preload("res://cart.gd")               # арба: доехать до цели
const News := preload("res://news.gd")               # что открылось после побочного задания
const Power := preload("res://power.gd")            # страница «Сила»: чем и где становиться сильнее
const Supply := preload("res://supply.gd")           # добыча и огород: что, где и зачем
const Talents := preload("res://talents.gd")         # очки талантов
const Spoils := preload("res://spoils.gd")           # еда и оружие в сундуках подземелья
const Lines := preload("res://lines.gd")             # канаты над провалами
const Way := preload("res://way.gd")                 # где что находится
const Ward := preload("res://ward.gd")               # блок на ПКМ
const Holds := preload("res://holds.gd")
const Mob := preload("res://mob3d.gd")
const Strangers := preload("res://strangers.gd")
const Band := preload("res://band.gd")
const Fest := preload("res://fest.gd")
const Talk := preload("res://talk.gd")
const Dwellers := preload("res://dwellers.gd")
const Robe := preload("res://robe.gd")
const Sochki := preload("res://sochki.gd")
const Guide := preload("res://guide.gd")
const ANIMALS := {
	"dog": {"name": "Пёс", "price": 30, "mark": "белое пятно на морде", "cover": "постричь", "cover_days": 3, "cover_cost": 0, "use": "Лает на чужих: обыск вдвое реже."},
	"cat": {"name": "Кошка", "price": 15, "mark": "ошейник с колокольчиком", "cover": "сменить ошейник", "cover_days": -1, "cover_cost": 5, "use": "Ловит мышей: запасы с огорода лежат на день дольше."},
	"monkey": {"name": "Обезьянка", "price": 55, "mark": "красная жилетка", "cover": "перешить жилетку", "cover_days": -1, "cover_cost": 6, "use": "Прыгает стражнику на голову: тот вора не видит."},
	"falcon": {"name": "Сокол", "price": 70, "mark": "кольцо бека на лапе", "cover": "снять кольцо", "cover_days": -1, "cover_cost": 8, "use": "Кружит в небе: стража задирает головы."},
	"camel": {"name": "Верблюд", "price": 120, "mark": "клеймо на боку", "cover": "замазать хной", "cover_days": 3, "cover_cost": 8, "use": "Возит материал для двора: ещё 44. Клеймо проступает быстро."},
	"donkey": {"name": "Осёл", "price": 60, "mark": "рваное ухо", "cover": "замазать хной", "cover_days": 3, "cover_cost": 6, "use": "Возит материал для двора: ещё 20 на спине."},
	"horse": {"name": "Конь", "price": 120, "mark": "белая полоса на морде", "cover": "замазать хной", "cover_days": 3, "cover_cost": 8, "use": "Возит материал для двора: ещё 34 на спине."},
}
const PEN_CAP := 4

# Огород (открывается в «Доме», грядки на вкладке «Огород»): сажаешь, поливаешь каждый день.
# Без воды не растёт, не в сезон вянет (farm.gd). Собранное лежит в запасах и портится (на дастархане дольше).
const CROPS := {
	"sabzi": {"name": "Морковь-сабзи", "seed": 3, "days": 2, "fill": 25},
	"piyoz": {"name": "Лук", "seed": 2, "days": 2, "fill": 15},
	"qovun": {"name": "Дыня", "seed": 6, "days": 4, "fill": 40},
	"turp": {"name": "Редька", "seed": 2, "days": 2, "fill": 12},
	"tarvuz": {"name": "Арбуз", "seed": 7, "days": 4, "fill": 30},
	"qovoq": {"name": "Тыква", "seed": 4, "days": 4, "fill": 20},
	"sut": {"name": "Молоко", "seed": 0, "days": 1, "fill": 14},      # хлев (herd.gd)
	"tuxum": {"name": "Яйца", "seed": 0, "days": 1, "fill": 12},
	"jun": {"name": "Шерсть", "seed": 0, "days": 3, "fill": 0},
	"qimiz": {"name": "Кумыс", "seed": 0, "days": 1, "fill": 16},
	"par": {"name": "Пух", "seed": 0, "days": 2, "fill": 0},
	"pat": {"name": "Перо фазана", "seed": 0, "days": 3, "fill": 0},
	"bugdoy": {"name": "Пшеница", "seed": 1, "days": 3, "fill": 0},      # поле: идёт в муку (land.gd)
	"uzum": {"name": "Виноград", "seed": 0, "days": 3, "fill": 15},      # лоза на своей земле
	# деревья: дни вместе с первыми плодами (orchard.gd)
	"olma": {"name": "Яблоки", "seed": 0, "days": 6, "fill": 14},
	"orik": {"name": "Урюк", "seed": 0, "days": 6, "fill": 12},
	"gilos": {"name": "Черешня", "seed": 0, "days": 6, "fill": 10},
	"shaftoli": {"name": "Персики", "seed": 0, "days": 7, "fill": 16},
	"anor": {"name": "Гранаты", "seed": 0, "days": 7, "fill": 16},
	"tut": {"name": "Шелковица", "seed": 0, "days": 5, "fill": 9},
}
const FURN := {
	"kovyor": {"name": "Ковёр", "price": 70, "use": "Уют и отдых: +1 сердце в каждом забеге."},
	"tahta": {"name": "Сандал-тахта", "price": 90, "use": "Кровать: сон почти без голода (−5), выспался — в следующем забеге дыхание возвращается быстрее."},
	"dastarkhan": {"name": "Дастархан", "price": 60, "use": "Хранит еду: в забег берёшь узелок, вор съест его сам, когда проголодается (+40)."},
	"kazan": {"name": "Казан", "price": 80, "use": "Две порции плова из риса, мяса, масла, лука и моркови."},
	"sunduk": {"name": "Сундук", "price": 60, "use": "Место под добычу: тайник вмещает ещё 500 монет."},
	# мелочь из домов и с прилавков (houses.gd, nab)
	"brass": {"name": "Медный светильник", "price": 25, "use": "Светит."},
	"dishes": {"name": "Полка с посудой", "price": 20, "use": "Уют."},
	"books": {"name": "Полка с книгами", "price": 30, "use": "Уют."},
	"samovar": {"name": "Самовар", "price": 35, "use": "Греет комнату."},
	"vase_blue": {"name": "Ваза с тюльпанами", "price": 15, "use": "Уют."},
	"plant": {"name": "Цветок в горшке", "price": 10, "use": "Уют."},
}
const BANK_BASE := 1500       # столько вмещает тайник без сундуков: хватает накопить на любой дом
const BANK_MORE := 500        # и ещё столько за каждый сундук

# Одежда (логово, «Дом»): наряды с пользой. Чапан до пят: C — лечь и спрятать голову (стража не видит,
# пока не наступит), в длинных рукавах крадёшь с прилавка незаметнее. Тюбетейка махалли: днём сливаешься
# с местными (хватит одного прохожего рядом, можно идти). Форма стражника: стража не трогает на вид, но
# вблизи присматривается и узнаёт лицо — тревога. Форму снимаешь с поверженного стражника.
const CLOTHES := {
	"lamellar": {"name":"Ламеллярный доспех","price":420,"slot":"body","use":"Пластины поглощают 1 урон раз в 18 с."},
	"leather": {"name":"Кожаный доспех","price":250,"slot":"body","use":"Уклонение восстанавливается за 0,5 с."},
	"chapan": {"name": "Чапан до пят", "price": 50, "slot": "body", "use": "V — лечь и спрятать голову в чапан: стража не видит, пока не наступит (до 10 с). В длинных рукавах крадёшь с прилавка незаметнее. Тяжёлый: чуть медленнее."},
	"doppi": {"name": "Тюбетейка махалли", "price": 30, "slot": "head", "use": "Днём сливаешься с местными: хватит одного прохожего рядом, и можно идти, а не только стоять."},
	"uniform": {"name": "Форма стражника", "price": -1, "slot": "body", "use": "Стража не трогает на вид даже ночью и пропускает посты. Вблизи стражник присматривается: узнал лицо — тревога. Сними форму с поверженного стражника (E у тела)."},
	"mail": {"name": "Кольчуга", "price": 220, "slot": "body", "short": "+1 сердце, звенит на бегу", "use": "Держит клинок: +1 сердце. На бегу звенит, стража слышит издалека."},
	"heavy": {"name": "Тяжёлый панцирь", "price": 520, "slot": "body", "short": "лучше держит, тяжёлый", "use": "+1 сердце и съедает 1 урон раз в 7 с. Бегаешь медленнее, прыжок и перекат короче."},
	"black": {"name": "Чёрный доспех", "price": 380, "slot": "body", "short": "шагов почти не слышно", "use": "Шаги в три раза тише. Защита слабая: съедает 1 урон раз в 45 с."},
	"spike": {"name": "Шипастый доспех", "price": 340, "slot": "body", "short": "ударил вора, укололся сам", "use": "Кто бьёт тебя вплотную, ранится сам. Съедает 1 урон раз в 30 с."},
	"mirror": {"name": "Зеркальный доспех", "price": 460, "slot": "body", "short": "на солнце слепит врага", "use": "Чар-айна, четыре зеркала. В солнечный день на улице слепит того, кто замахнулся рядом, раз в 9 с. Ночью обычная броня."},
	"dev": {"name": "Броня из шкуры дэва", "price": 240, "slot": "body", "short": "не берёт огонь", "use": "Огонь и жар не берут. Съедает 1 урон раз в 16 с. Шьётся из шкуры дэва."},
	"pocket": {"name": "Куртка с карманами", "price": 280, "slot": "body", "short": "+5 мест в сумке", "use": "В сумку влезает на 5 вещей больше, с прилавка тянешь быстрее. От ударов не спасает."},
	"postin": {"name": "Овчинный тулуп", "price": 110, "slot": "body", "short": "в мороз греет вчетверо дольше", "use": "Самое тёплое, что есть: зимой мёрзнешь вчетверо медленнее. Ходить чуть тяжелее."},
	"felt": {"name": "Войлочный доспех", "price": 180, "slot": "body", "short": "держит удар раз в 24 с", "use": "Тёплый войлок пастухов: съедает 1 урон раз в 24 с."},
}
const COVER_TIME := 10.0

# Проверка стражи в логове: после шумных забегов растёт «розыск» (heat), и стража приходит с обыском.
# Спрашивает про всё, что на виду: клинки с вязью, форму стражника, краденую мебель, большие деньги.
# Тайник под полом: что там лежит, не найдут, но места мало (STASH_SLOTS вещи и STASH_COINS монет).
# Не оправдался — вещь заберут; форма стражника или два провала — зиндан.
const STASH_SLOTS := 2
const STASH_COINS := 400
const BIG_MONEY := 600       # столько монет на виду уже вызывает вопросы
# Зиндан: срок в днях. Пока сидишь, каждый день из тайника пропадает десятая часть, а голод растёт.
# Побег: подкупить надзирателя, ночью украсть ключ у уснувшего надзирателя или копать ложкой три ночи.
# Поймали на побеге — срок больше. Просидишь 4 дня и больше — логово обнесут (останется только тайник под полом).
const JAIL_ROB_DAY := 4
const DIG_NIGHTS := 3

# товары ярмарки: kind weapon (берёшь в руки), armor (+1 сердце на забег), food (лечит), valuable (добыча)
# price — цена у торговца; чем дороже вещь, тем дольше тянуть её с прилавка (_steal_time)
# DEAR — во сколько раз дороже просят за оружие и броню. Скупают их по прежней цене, поэтому заработок не вырос
const DEAR := {"weapon": 2.0, "armor": 2.0}
static var GOODS := {
	"sabre": {"name": "Сабля", "kind": "weapon", "wid": "sabre", "spr": "sword", "price": 40, "mark": "клеймо оружейника Карима", "local": true},
	"axe": {"name": "Топор", "kind": "weapon", "wid": "axe", "spr": "axe", "price": 34},
	"pchak": {"name": "Пчак", "kind": "weapon", "wid": "pchak", "spr": "pchak", "price": 22, "mark": "клеймо чустских ножовщиков"},
	"spear": {"name": "Копьё", "kind": "weapon", "wid": "spear", "spr": "spear", "price": 30},
	"mace": {"name": "Булава", "kind": "weapon", "wid": "mace", "spr": "mace", "price": 36},
	"shield": {"name": "Щит", "kind": "weapon", "wid": "shield", "spr": "shield", "price": 30, "item": true},
	"whip": {"name": "Кнут", "kind": "weapon", "wid": "whip", "spr": "whip", "price": 34, "mark": "клеймо погонщиков"},
	"flail": {"name": "Цеп", "kind": "weapon", "wid": "flail", "spr": "flail", "price": 42},
	"twin": {"name": "Парные кинжалы", "kind": "weapon", "wid": "twin", "spr": "twin", "price": 40},
	"kard": {"name": "Кард", "kind": "weapon", "wid": "kard", "spr": "kard", "price": 32, "mark": "клеймо персидского мастера"},
	"kisten": {"name": "Кистень", "kind": "weapon", "wid": "kisten", "spr": "kisten", "price": 38},
	"staff": {"name": "Посох дервиша", "kind": "weapon", "wid": "staff", "spr": "staff", "price": 24},
	"chekan": {"name": "Чекан", "kind": "weapon", "wid": "chekan", "spr": "chekan", "price": 40},
	"claws": {"name": "Тигриные когти", "kind": "weapon", "wid": "claws", "spr": "claws", "price": 46},
	"zulfikar": {"name": "Зульфикар", "kind": "weapon", "wid": "zulfikar", "spr": "zulfikar", "price": 60, "mark": "клеймо оружейника с двумя языками"},
	"chakra": {"name": "Чакра", "kind": "weapon", "wid": "chakra", "spr": "chakra", "price": 48, "mark": "клеймо индийского мастера"},
	"throwing": {"name": "Метательные ножи", "kind": "weapon", "wid": "throwing", "spr": "throwing", "price": 34},
	"fire_pot": {"name": "Огненный горшок", "kind": "weapon", "wid": "fire_pot", "spr": "fire_pot", "price": 44},
	"blowpipe": {"name": "Духовая трубка", "kind": "weapon", "wid": "blowpipe", "spr": "blowpipe", "price": 40},
	"war_fan": {"name": "Боевые веера", "kind": "weapon", "wid": "war_fan", "spr": "war_fan", "price": 46},
	"wood_dagger": {"name": "Деревянный нож", "kind": "weapon", "wid": "wood_dagger", "spr": "dagger@wood", "price": 8},
	"stone_dagger": {"name": "Каменный нож", "kind": "weapon", "wid": "stone_dagger", "spr": "dagger@stone", "price": 16},
	"wood_sabre": {"name": "Деревянная сабля", "kind": "weapon", "wid": "wood_sabre", "spr": "sword@wood", "price": 8},
	"stone_sabre": {"name": "Каменная сабля", "kind": "weapon", "wid": "stone_sabre", "spr": "sword@stone", "price": 16},
	"wood_spear": {"name": "Деревянное копьё", "kind": "weapon", "wid": "wood_spear", "spr": "spear@wood", "price": 8},
	"stone_spear": {"name": "Каменное копьё", "kind": "weapon", "wid": "stone_spear", "spr": "spear@stone", "price": 16},
	"wood_mace": {"name": "Деревянная булава", "kind": "weapon", "wid": "wood_mace", "spr": "mace@wood", "price": 8},
	"stone_mace": {"name": "Каменная булава", "kind": "weapon", "wid": "stone_mace", "spr": "mace@stone", "price": 16},
	"wood_axe": {"name": "Деревянный топор", "kind": "weapon", "wid": "wood_axe", "spr": "axe@wood", "price": 8},
	"stone_axe": {"name": "Каменный топор", "kind": "weapon", "wid": "stone_axe", "spr": "axe@stone", "price": 16},
	"wood_twin": {"name": "Деревянные кинжалы", "kind": "weapon", "wid": "wood_twin", "spr": "twin@wood", "price": 8},
	"stone_twin": {"name": "Каменные кинжалы", "kind": "weapon", "wid": "stone_twin", "spr": "twin@stone", "price": 16},
	"wood_flail": {"name": "Деревянный цеп", "kind": "weapon", "wid": "wood_flail", "spr": "flail@wood", "price": 8},
	"stone_flail": {"name": "Каменный цеп", "kind": "weapon", "wid": "stone_flail", "spr": "flail@stone", "price": 16},
	"copper_dagger": {"name": "Медный нож", "kind": "weapon", "wid": "copper_dagger", "spr": "dagger@copper", "price": 18, "craft": true},
	"copper_sabre": {"name": "Медная сабля", "kind": "weapon", "wid": "copper_sabre", "spr": "sword@copper", "price": 18, "craft": true},
	"copper_spear": {"name": "Медное копьё", "kind": "weapon", "wid": "copper_spear", "spr": "spear@copper", "price": 18, "craft": true},
	"copper_mace": {"name": "Медная булава", "kind": "weapon", "wid": "copper_mace", "spr": "mace@copper", "price": 18, "craft": true},
	"copper_axe": {"name": "Медный топор", "kind": "weapon", "wid": "copper_axe", "spr": "axe@copper", "price": 18, "craft": true},
	# своё оружие вора: на прилавках города его нет, это цена в своей лавке (peddle.gd)
	"kit_knife": {"name": "Нож", "kind": "weapon", "wid": "dagger", "spr": "dagger", "price": 24},
	"kit_sabre": {"name": "Своя сабля", "kind": "weapon", "wid": "kit_sabre", "spr": "sword", "price": 50},
	"kit_bow": {"name": "Лук", "kind": "weapon", "wid": "bow", "spr": "bow", "price": 32},
	"my_pchak": {"name": "Чустский пчак", "kind": "weapon", "wid": "my_pchak", "spr": "pchak", "price": 40},
	"my_axe": {"name": "Ойболта", "kind": "weapon", "wid": "my_axe", "spr": "axe", "price": 56},
	"my_mace": {"name": "Шашпар", "kind": "weapon", "wid": "my_mace", "spr": "mace", "price": 58},
	"my_spear": {"name": "Найза", "kind": "weapon", "wid": "my_spear", "spr": "spear", "price": 58},
	"bulat": {"name": "Булатная сабля", "kind": "weapon", "wid": "bulat", "spr": "bl_sabre", "price": 110},
	"halberd": {"name": "Алебарда", "kind": "weapon", "wid": "halberd", "spr": "halberd", "price": 70},
	"scatter": {"name": "Мушкетон", "kind": "weapon", "wid": "scatter", "spr": "scatter", "price": 62},
	"crossbow": {"name": "Арбалет", "kind": "weapon", "wid": "crossbow", "spr": "crossbow", "price": 74},
	"warhammer": {"name": "Боевой молот", "kind": "weapon", "wid": "warhammer", "spr": "warhammer", "price": 64},
	"sickle": {"name": "Боевой серп", "kind": "weapon", "wid": "sickle", "spr": "sickle", "price": 42},
	"matchlock": {"name": "Фитильное ружьё", "kind": "weapon", "wid": "matchlock", "spr": "matchlock", "price": 70},
	"shamshir": {"name": "Шамшир", "kind": "weapon", "wid": "shamshir", "spr": "shamshir", "price": 56},
	"armor": {"name": "Кольчуга", "kind": "armor", "suit": "mail", "spr": "armor", "price": 55, "item": true},
	"plov": {"name": "Плов", "kind": "food", "heal": 2, "fill": 60, "spr": "plov", "price": 12, "item": true},
	"samsa": {"name": "Самса", "kind": "food", "heal": 1, "fill": 30, "spr": "samsa", "price": 5, "item": true},
	"non": {"name": "Лепёшка", "kind": "food", "heal": 1, "fill": 22, "spr": "non", "price": 4, "item": true},
	"shurpa": {"name": "Шурпа", "kind": "food", "heal": 3, "fill": 40, "wet": 35, "spr": "shurpa", "price": 14, "item": true},
	"lagman": {"name": "Лагман", "kind": "food", "heal": 1, "fill": 45, "wet": 10, "spr": "lagman", "price": 11, "item": true},
	"manty": {"name": "Манты", "kind": "food", "heal": 1, "fill": 40, "spr": "manty", "price": 9, "item": true},
	"shashlik": {"name": "Шашлык", "kind": "food", "heal": 1, "fill": 35, "spr": "shashlik", "price": 10, "item": true},
	"baliq": {"name": "Жареная рыба", "kind": "food", "heal": 2, "fill": 40, "spr": "baliq", "price": 12, "item": true},
	"kompot": {"name": "Компот", "kind": "food", "heal": 1, "fill": 12, "wet": 60, "spr": "kompot", "price": 9, "item": true},
	"qsamsa": {"name": "Самса с тыквой", "kind": "food", "heal": 1, "fill": 34, "spr": "qsamsa", "price": 8, "item": true},
	"shirguruch": {"name": "Ширгуруч", "kind": "food", "heal": 2, "fill": 42, "wet": 15, "spr": "shirguruch", "price": 10, "item": true},
	"barak": {"name": "Тухум-барак", "kind": "food", "heal": 1, "fill": 38, "spr": "barak", "price": 9, "item": true},
	"melon": {"name": "Дыня", "kind": "food", "heal": 1, "fill": 25, "wet": 30, "spr": "melon", "price": 6, "item": true},
	"grapes": {"name": "Виноград", "kind": "food", "heal": 1, "fill": 15, "wet": 15, "spr": "grapes", "price": 5, "item": true},
	# зимняя еда: лежит месяцами (cellar.gd, winter.gd)
	"quruq": {"name": "Сухофрукты", "kind": "food", "heal": 1, "fill": 20, "spr": "quruq", "price": 8, "item": true},
	"yongoq": {"name": "Орехи с миндалём", "kind": "food", "heal": 1, "fill": 22, "spr": "yongoq", "price": 8, "item": true},
	"tuzbaliq": {"name": "Солёная рыба", "kind": "food", "heal": 1, "fill": 32, "spr": "tuzbaliq", "price": 9, "item": true},
	"kumgan": {"name": "Медный кумган", "kind": "valuable", "value": 26, "spr": "kumgan", "price": 32, "item": true, "mark": "клеймо медника Анвар-ака", "local": true},
	"lagan": {"name": "Риштанский ляган", "kind": "valuable", "value": 22, "spr": "lagan", "price": 28, "item": true, "mark": "клеймо риштанского гончара"},
	"atlas": {"name": "Хан-атлас", "kind": "valuable", "value": 30, "spr": "atlas", "price": 38, "item": true},
	"suzani": {"name": "Сюзане", "kind": "valuable", "value": 34, "spr": "suzani", "price": 42, "item": true},
	# товары караванов (caravan.gd): купцы привозят их по очереди, star_* — редкость из ларя
	"farfor": {"name": "Китайский фарфор", "kind": "valuable", "value": 38, "spr": "farfor", "price": 48, "item": true},
	"chai": {"name": "Чай в плитках", "kind": "valuable", "value": 24, "spr": "chai", "price": 30, "item": true},
	"spice": {"name": "Шафран", "kind": "valuable", "value": 36, "spr": "spice", "price": 45, "item": true},
	"ivory": {"name": "Слоновая кость", "kind": "valuable", "value": 44, "spr": "ivory", "price": 55, "item": true},
	"gilam": {"name": "Бухарский ковёр", "kind": "valuable", "value": 40, "spr": "gilam", "price": 50, "item": true},
	"karakul": {"name": "Каракуль", "kind": "valuable", "value": 32, "spr": "karakul", "price": 40, "item": true},
	"firuza": {"name": "Бирюза", "kind": "valuable", "value": 42, "spr": "firuza", "price": 52, "item": true},
	"mini": {"name": "Книга миниатюр", "kind": "valuable", "value": 36, "spr": "mini", "price": 46, "item": true},
	"sobol": {"name": "Соболий мех", "kind": "valuable", "value": 46, "spr": "sobol", "price": 58, "item": true},
	"yantar": {"name": "Янтарь", "kind": "valuable", "value": 34, "spr": "yantar", "price": 43, "item": true},
	"ladan": {"name": "Ладан", "kind": "valuable", "value": 30, "spr": "ladan", "price": 38, "item": true},
	"hot_brick": {"name": "Жаркий кирпич", "kind": "valuable", "value": 64, "spr": "hot_brick", "price": 80, "item": true},      # сердце голема (golem.gd)
	# урожай со своей земли: корзинами на свой прилавок (supply.gd)
	"h_sabzi": {"name": "Корзина моркови", "kind": "valuable", "value": 6, "spr": "sabzi", "price": 9, "item": true},
	"h_piyoz": {"name": "Корзина лука", "kind": "valuable", "value": 5, "spr": "piyoz", "price": 7, "item": true},
	"h_qovun": {"name": "Корзина дынь", "kind": "valuable", "value": 14, "spr": "melon", "price": 22, "item": true},
	"h_turp": {"name": "Корзина редьки", "kind": "valuable", "value": 5, "spr": "b_turp", "price": 7, "item": true},
	"h_tarvuz": {"name": "Корзина арбузов", "kind": "valuable", "value": 16, "spr": "b_tarvuz", "price": 25, "item": true},
	"h_qovoq": {"name": "Корзина тыкв", "kind": "valuable", "value": 11, "spr": "b_qovoq", "price": 17, "item": true},
	"h_sut": {"name": "Кувшин молока", "kind": "valuable", "value": 7, "spr": "b_sut", "price": 11, "item": true},
	"h_tuxum": {"name": "Корзина яиц", "kind": "valuable", "value": 5, "spr": "b_tuxum", "price": 7, "item": true},
	"h_jun": {"name": "Каракулевая шерсть", "kind": "valuable", "value": 18, "spr": "b_jun", "price": 28, "item": true},
	"h_qimiz": {"name": "Бурдюк кумыса", "kind": "valuable", "value": 12, "spr": "b_qimiz", "price": 19, "item": true},
	"h_par": {"name": "Корзина пуха", "kind": "valuable", "value": 12, "spr": "b_par", "price": 19, "item": true},
	"h_pat": {"name": "Перья фазана", "kind": "valuable", "value": 22, "spr": "b_pat", "price": 34, "item": true},
	"h_uzum": {"name": "Корзина винограда", "kind": "valuable", "value": 6, "spr": "grapes", "price": 9, "item": true},
	"h_olma": {"name": "Корзина яблок", "kind": "valuable", "value": 7, "spr": "b_olma", "price": 11, "item": true},
	"h_orik": {"name": "Корзина урюка", "kind": "valuable", "value": 7, "spr": "b_orik", "price": 10, "item": true},
	"h_gilos": {"name": "Корзина черешни", "kind": "valuable", "value": 8, "spr": "b_gilos", "price": 12, "item": true},
	"h_shaftoli": {"name": "Корзина персиков", "kind": "valuable", "value": 9, "spr": "b_shaftoli", "price": 13, "item": true},
	"h_anor": {"name": "Корзина гранатов", "kind": "valuable", "value": 10, "spr": "b_anor", "price": 15, "item": true},
	"h_tut": {"name": "Корзина шелковицы", "kind": "valuable", "value": 5, "spr": "b_tut", "price": 7, "item": true},
	# улов (fishing.gd)
	"f_usach": {"name": "Усач", "kind": "valuable", "value": 14, "spr": "fish_usach", "price": 18, "item": true},
	"f_forel": {"name": "Форель", "kind": "valuable", "value": 24, "spr": "fish_forel", "price": 30, "item": true},
	"f_som": {"name": "Сом", "kind": "valuable", "value": 34, "spr": "fish_som", "price": 42, "item": true},
	"pearl": {"name": "Жемчуг", "kind": "valuable", "value": 46, "spr": "pearl", "price": 58, "item": true},
	"chertej": {"name": "Чертёж булата", "kind": "valuable", "value": 140, "spr": "chertej", "price": 175, "item": true},
	# редкий товар: только у спасённых торговцев (night.gd)
	"r_iron": {"name": "Связка железа, 3 шт.", "kind": "rare", "spr": "ingots", "price": 135, "item": true},
	"r_plan": {"name": "Секрет булата", "kind": "rare", "spr": "chertej", "price": 140, "item": true},
	"r_script": {"name": "Ключ к вязи", "kind": "rare", "spr": "mini", "price": 95, "item": true},
	"r_tumar": {"name": "Тумар: +1 сердце", "kind": "rare", "spr": "star_ruby", "price": 60, "item": true},
	# одежда с тел (taken.gd)
	"cl_guard": {"name": "Форма стражника", "kind": "valuable", "value": 23, "spr": "cl_guard", "price": 34, "item": true, "suit": "guard"},
	"cl_watch": {"name": "Форма дозорного", "kind": "valuable", "value": 32, "spr": "cl_watch", "price": 46, "item": true, "suit": "watch"},
	"cl_shield": {"name": "Форма щитоносца", "kind": "valuable", "value": 30, "spr": "cl_shield", "price": 44, "item": true, "suit": "shield"},
	"cl_archer": {"name": "Форма лучника", "kind": "valuable", "value": 26, "spr": "cl_archer", "price": 38, "item": true, "suit": "archer"},
	"cl_captain": {"name": "Форма сотника", "kind": "valuable", "value": 56, "spr": "cl_captain", "price": 80, "item": true, "suit": "captain"},
	"cl_bandit": {"name": "Одежда разбойника", "kind": "valuable", "value": 16, "spr": "cl_bandit", "price": 24, "item": true, "suit": "bandit"},
	"cl_merchant": {"name": "Халат купца", "kind": "valuable", "value": 36, "spr": "cl_merchant", "price": 52, "item": true, "suit": "merchant"},
	"cl_smith": {"name": "Одежда кузнеца", "kind": "valuable", "value": 18, "spr": "cl_smith", "price": 26, "item": true, "suit": "smith"},
	"cl_cook": {"name": "Одежда повара", "kind": "valuable", "value": 16, "spr": "cl_cook", "price": 24, "item": true, "suit": "cook"},
	"cl_elder": {"name": "Халат аксакала", "kind": "valuable", "value": 25, "spr": "cl_elder", "price": 36, "item": true, "suit": "elder"},
	"cl_changer": {"name": "Парча менялы", "kind": "valuable", "value": 54, "spr": "cl_changer", "price": 78, "item": true, "suit": "changer"},
	"cl_citizen": {"name": "Халат горожанина", "kind": "valuable", "value": 19, "spr": "cl_citizen", "price": 28, "item": true, "suit": "citizen"},
	"cl_citizen2": {"name": "Одежда подмастерья", "kind": "valuable", "value": 12, "spr": "cl_citizen2", "price": 18, "item": true, "suit": "citizen2"},
	"cl_dervish": {"name": "Хирка с тела", "kind": "valuable", "value": 15, "spr": "cl_dervish", "price": 22, "item": true, "suit": "dervish"},
	"cl_saqqo": {"name": "Одежда водоноса", "kind": "valuable", "value": 12, "spr": "cl_saqqo", "price": 18, "item": true, "suit": "saqqo"},
	"cl_dorboz": {"name": "Костюм канатоходца", "kind": "valuable", "value": 21, "spr": "cl_dorboz", "price": 30, "item": true, "suit": "dorboz"},
	"star_vase": {"name": "Императорская ваза", "kind": "valuable", "value": 190, "spr": "star_vase", "price": 230, "item": true, "fragile": true},
	"star_ruby": {"name": "Рубин Бадахшана", "kind": "valuable", "value": 160, "spr": "star_ruby", "price": 200, "item": true},
	"star_rug": {"name": "Ковёр падишаха", "kind": "valuable", "value": 150, "spr": "star_rug", "price": 190, "item": true},
	"star_dagger": {"name": "Кинжал шаха", "kind": "valuable", "value": 155, "spr": "star_dagger", "price": 195, "item": true},
	"star_fur": {"name": "Горностаевая мантия", "kind": "valuable", "value": 150, "spr": "star_fur", "price": 190, "item": true},
	"star_pearl": {"name": "Жемчужина Бахрейна", "kind": "valuable", "value": 170, "spr": "star_pearl", "price": 210, "item": true},
	# броня с прилавка (suits.gd): купил или стащил, и она сразу на плечах
	"a_heavy": {"name": "Панцирь", "kind": "armor", "suit": "heavy", "spr": "c_heavy", "price": 210, "item": true},
	"a_spike": {"name": "Шипастый доспех", "kind": "armor", "suit": "spike", "spr": "c_spike", "price": 140, "item": true},
	"a_mirror": {"name": "Зеркальный доспех", "kind": "armor", "suit": "mirror", "spr": "c_mirror", "price": 190, "item": true},
	"a_black": {"name": "Чёрный доспех", "kind": "armor", "suit": "black", "spr": "c_black", "price": 155, "item": true},
	"a_pocket": {"name": "Куртка с карманами", "kind": "armor", "suit": "pocket", "spr": "c_pocket", "price": 115, "item": true},
	"skin": {"name": "Бурдюк для воды", "kind": "skin", "spr": "waterskin", "price": 18, "item": true},
	"d_farmer": {"name": "Одежда дехканина", "kind": "cloth", "dress": "farmer", "spr": "c_farmer", "price": 25, "item": true},
	"d_water": {"name": "Одежда водоноса", "kind": "cloth", "dress": "water", "spr": "c_water", "price": 30, "item": true},
	"d_trader": {"name": "Одежда купца", "kind": "cloth", "dress": "trader", "spr": "c_trader", "price": 60, "item": true},
	"d_dervish": {"name": "Хирка дервиша", "kind": "cloth", "dress": "dervish", "spr": "c_dervish", "price": 40, "item": true},
	"a_postin": {"name": "Овчинный тулуп", "kind": "armor", "suit": "postin", "spr": "c_postin", "price": 45, "item": true},
	"a_felt": {"name": "Войлочный доспех", "kind": "armor", "suit": "felt", "spr": "c_felt", "price": 70, "item": true},
}
const Wares := preload("res://wares.gd")


static func _static_init() -> void:
	Wares.fill(GOODS, CROPS, INGREDIENTS, CLOTHES)



# торговцы Базара по прилавкам: верхний ряд слева направо, потом нижний.
# Днём торгуют все, ночью только двое последних (и те дремлют).
const STALL_TRADERS := [
	{"name": "Оружейник Карим", "style": "merchant", "goods": ["sabre", "pchak", "axe"]},
	{"name": "Кузнец Рустам", "style": "smith", "goods": ["shield", "armor", "spear"]},
	{"name": "Ошпаз Бахтиёр", "style": "cook", "goods": ["plov", "shurpa", "shashlik", "non"]},
	{"name": "Медник Анвар-ака", "style": "elder", "goods": ["kumgan", "lagan", "mace"]},
	{"name": "Дильноза-опа", "style": "trader_w", "goods": ["melon", "grapes", "non"]},
	{"name": "Ткач Шерзод", "style": "merchant", "goods": ["atlas", "suzani", "pchak"]},
	{"name": "Ножовщик из Чуста", "style": "smith", "goods": ["pchak", "mace", "axe"]},
	{"name": "Зухра-опа", "style": "trader_w", "goods": ["samsa", "grapes", "melon"]},
]
const CIV_STYLES := ["merchant", "smith", "cook", "elder", "trader_w", "citizen", "citizen2", "citizen_w"]
# навыки вора: древо, опыт и уровни (skills.gd)
const Skills := preload("res://skills.gd")
const UPGRADES := Skills.LIST
const LAIR_O := Vector2(36, 150)   # где на экране лежит картинка логова (масштаб 3)

const STALLS := [["Пряности", 18], ["Ткани", 24], ["Лампы", 14], ["Фрукты", 10], ["Украшения", 34]]

# добыча, которую уносят целиком (после кражи её не видно)
const PORTABLE := ["kumgan", "candle", "suzani"]

# районы забега по порядку: ворота одного ведут в следующий, ворота последнего — домой с победой
# первые шесть — отдельные карты, остальные — новые места (places.gd). В игре все они части одного города (town.gd)
const Places := preload("res://places.gd")
const Town := preload("res://town.gd")
const Caravan := preload("res://caravan.gd")
const Koksaray := preload("res://koksaray.gd")
const Tricks := preload("res://tricks.gd")
const Crew := preload("res://boss_crew.gd")
const Gear := preload("res://gear_path.gd")
const FirstArm := preload("res://first_arm.gd")   # первый меч: сабля из дерева или праща
const Ropes := preload("res://ropes.gd")     # канаты между крышами
const Father := preload("res://father.gd")   # конец первой главы
const Tents := preload("res://tents.gd")     # навесы лавок пружинят
const Leaps := preload("res://leaps.gd")
const Parkour := preload("res://parkour.gd")
const Torch := preload("res://torch.gd")
const GolemRide := preload("res://golem_ride.gd")
const Fool := preload("res://fool.gd")
const DISTRICTS := ["bazaar", "registan", "mahalla", "shahizinda", "palace", "school", "home", "koksaray", "gur", "bibi", "observatory", "craft", "caravan", "rich", "slums", "village", "oldgrave", "deep"]
var GOAL_VALUE := {"bazaar": 100, "registan": 200, "mahalla": 150, "shahizinda": 180, "palace": 250, "school": 0}   # сколько стоит цель района при сдаче
var DTEXT := {
	"bazaar": {
		"name": "Базар", "sub": "Ночной базар Сиаб",
		"goal_line": "Цель: ключ из хранилища — и к северным воротам",
		"got": "Золотой ключ у тебя! Северные ворота ведут в Регистан.", "got_float": "Ключ!",
		"hud": "Золотой ключ: к воротам!", "gate_open": "Пройти в Регистан", "gate_locked": "Ворота заперты: нужен ключ",
		"gate_msg": "Ворота заперты. Нужен золотой ключ из хранилища.", "goal": "Ключ", "left": "Ключ остался в хранилище",
	},
	"registan": {
		"name": "Регистан", "sub": "Площадь трёх медресе",
		"goal_line": "Цель: астролябия из библиотеки — и к воротам Тилля-Кори",
		"got": "Астролябия Улугбека у тебя! Уходи через ворота Тилля-Кори.", "got_float": "Астролябия!",
		"hud": "Астролябия: к воротам Тилля-Кори!", "gate_open": "Уйти с астролябией", "gate_locked": "Без астролябии не уйти",
		"gate_msg": "Ради астролябии Улугбека и шли. Без неё через ворота не уходи.", "goal": "Астролябия", "left": "Астролябия осталась в медресе",
	},
	"mahalla": {
		"name": "Махалля", "sub": "Окраина: поля, сады и арыки",
		"goal_line": "Цель: сундук сборщика податей — и к воротам гузара",
		"got": "Сундук сборщика податей вскрыт! Уходи через ворота гузара.", "got_float": "Подати!",
		"hud": "Подати: к воротам гузара!", "gate_open": "Уйти с податями", "gate_locked": "Ворота гузара: сначала подати",
		"gate_msg": "Шли за податями. Без них через ворота гузара не уходи.", "goal": "Подати", "left": "Подати остались в сундуке",
	},
	"shahizinda": {
		"name": "Шахи-Зинда", "sub": "Улица мавзолеев",
		"goal_line": "Цель: серебро из склепа — и к арке",
		"got": "Тайник Зулмат-бека вскрыт! Уходи через арку в конце улицы.", "got_float": "Тайник!",
		"hud": "Серебро Зулмат-бека: к арке!", "gate_open": "Уйти с серебром", "gate_locked": "Арка: сначала тайник",
		"gate_msg": "Шли за серебром Зулмат-бека. Без него через арку не уходи.", "goal": "Тайник", "left": "Тайник остался в склепе",
	},
	"palace": {
		"name": "Дворец эмира", "sub": "Ночь перстня",
		"goal_line": "Цель: Зулмат-бек и его перстень",
		"got": "Перстень Зулмат-бека у тебя! Уходи через ворота зала стражи.", "got_float": "Перстень!",
		"hud": "Перстень: к воротам зала стражи!", "gate_open": "Уйти с перстнем", "gate_locked": "Ворота: сначала перстень",
		"gate_msg": "Без перстня Зулмат-бека уходить незачем.", "goal": "Перстень", "left": "Перстень остался у Зулмат-бека",
	},
	"school": {
		"name": "Уроки вора", "sub": "Двор Ходжи Салима",
		"goal_line": "", "got": "Кошель у тебя! Беги к воротам.", "got_float": "Кошель Салима!",
		"hud": "К воротам!", "gate_open": "Выйти в город", "gate_locked": "Сначала кошель",
		"gate_msg": "Ходжа Салим ждёт свой кошель.", "goal": "Кошель", "left": "Кошель остался в сундуке",
	},
}


class Hero:
	var pos := Vector2.ZERO
	var face := 0.0
	var hp := 5
	var max_hp := 5
	var inv_t := 0.0
	var dodge := "tumble"
	var dodge_duration := 0.3
	var dodge_distance := 138.0
	var roll_t := 0.0
	var armor_cd := 0.0
	var roll_cd := 0.0
	var roll_dir := Vector2.RIGHT
	var torch := 0          # факел: 0 нет, 1 за поясом, 2 горит в левой руке (torch.gd)
	var breath := 1.0       # дыхание на рывок, сальто и прыжок от стены (leaps.gd)
	var leap := {}          # откуда и куда летит
	var after_t := 0.0      # только что встал из переката: ещё можно в рывок
	var grip := false       # правая кнопка зажата ради стены (walls.gd)
	var chain_t := 0.0      # только что сел после прыжка со стены
	var along := Vector2.ZERO
	var off := Vector2.ZERO
	var eager := 0.0        # щёлкнул на лету: ударит, когда приземлится
	var atk_t := 0.0
	var atk_dur := 0.3
	var hooked_enemy: Enemy
	var atk_hit := true
	var atk_cd := 0.0
	# приёмы оружия (feats.gd)
	var primed := false     # это нажатие уже ударило: дальше копится супер
	var feat := ""          # какой супер бьёт сейчас
	var feat_hit: Array = []
	var streak := 0         # попаданий подряд (парные кинжалы, посох)
	var streak_t := 0.0
	var run_t := 0.0        # сколько бежит без остановки
	var slid := 0.0         # только что пронёсся рывком
	var spun := 0.0         # сколько держит полный замах
	var lash_t := 0.0
	var lash := {}          # кнут летит на супере (feats_art.gd)
	var dust_t := 0.0       # пыль и след переката (fx.gd rolling)
	var rolled := 0.0
	var tip := Vector2.ZERO # остриё оружия на экране
	var whirl_t := 0.0
	var dash := {}
	var pounce := {}
	var hurl := {}
	var reverse_cut := false
	var parried := false
	var look_t := 0.0       # бой: смотрит на курсор (look.gd)
	var turn_t := 0.0
	# блок (ward.gd)
	var ward := 1.0         # силы держать удары
	var ward_on := false
	var ward_t := 9.0       # сколько назад нажал: в первый миг отбивает начисто
	var ward_up := 0.0
	var ward_gap := 9.0     # сколько прошло с прошлого нажатия
	var ward_seen := 0.0    # только что видел врага перед собой
	var ward_lock := 0.0    # блок пробит
	var ward_jolt := 0.0
	var ward_rev := 0.0     # ответный удар сильнее
	var ward_mute := false
	var fired := false
	var throwing := false
	var last_kit := ""
	var combo := 0
	var combo_t := 0.0
	var move := ""              # каким движением бьёт (combos.gd); пусто — прежний мах
	var move_i := 0
	var move_w := ""
	var move_t := 0.0
	var steal = null
	var pick = null
	var hush := 1.0         # рядом ревёт мельница: шагов не слышно (craft.gd)
	var runes := {}         # руны этой вылазки: имя -> ступень (runes.gd)
	var blood := 0          # руна крови: копится до лечения
	var calm := 1.0         # дар джинна: тихий шаг до конца вылазки
	var ride = null         # бежит по крышам или скользит по канату сам (tricks.gd)
	var rope = null         # где он на канате (ropes.gd); у друга по сети собран из письма
	var fresh := false      # выспался на тахте: дышится легче
	var weapon = null
	var coins := 0
	var key := false
	var dead := false
	var dead_t := 0.0
	var t := 0.0
	var moving := false
	var step_dir := Vector2.ZERO
	var gait := 0.0
	var show := {}          # друг по сети: движение, кадр и вещь в руках (net_show.gd)
	var sneaking := false
	var kb := Vector2.ZERO
	var step_t := 0.0
	var flash := 0.0
	var holster := false
	var trade = null        # открытый прилавок: {"p": прилавок, "sel": номер товара}
	var carry = null        # краденое в руках: {"id": товар, "m": торговец}
	var claim = null        # выброшенное или съеденное краденое: торговец всё равно помнит
	var purse0 := 0         # сколько монет взял из тайника на дневной базар
	var purse_left := 0     # сколько из этого кошелька ещё не потрачено
	var food_loot: Array = []      # краденые продукты: лягут на кухню, когда донесёт
	var hide = null         # укрытие: {"kind": barrel|fountain, "p": предмет, "phase": in|inside|out, "t", "left", "from"}
	var crowd := false      # днём смешался с толпой
	var numb_t := 0.0       # затекли ноги после бочки: идёт медленно
	var wet_t := 0.0        # мокрый после фонтана
	var inv: Array = []     # оружие и еда в инвентаре (bag.gd)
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
	var charge := 0.0       # раскрутка пращи
	var hurt_t := 0.0       # отшатнулся от удара
	var eat_t := 0.0        # жуёт
	var keyring := false    # связка ключей начальника стражи: замки Регистана открываются сразу
	var cellkeys := false   # ключи темницы Кок-Сарая: камеры открываются сразу
	var letters: Array = [] # найденные письма: прочтёшь в логове, когда сдашь добычу
	var pets: Array = []    # уведённые животные: идут следом, станут твоими, когда сдашь добычу
	var snack := 0          # узелок с едой с дастархана
	var treats := 0         # лепёшки для собак стражи
	var kick_t := 0.0       # пинок: идёт анимация
	var kick_cd := 0.0
	var cover_t := 0.0      # лежит, спрятав голову в чапан
	var burned := false     # в форме стражника опознали: в этом забеге она уже не обманет
	var new_clothes: Array = []   # снятая в забеге одежда: станет твоей, когда сдашь добычу


class Enemy:
	var cone: Array = []             # край конуса зрения: место, взгляд, дальность, точки
	var type := "guard"
	var pos := Vector2.ZERO
	var face := 0.0
	var cut := 0                    # который удар: бойцы бьют по-разному, см. smear.gd
	var hp := 4
	var chip := 0                   # десятые доли ударов, что ещё не сложились в целую жизнь (mettle.gd)
	var state := "patrol"
	var alert := 0.0
	var wps: Array = []
	var wpi := 0
	var wait := 0.0
	var path: Array = []
	var path_i := 0
	var path_goal := Vector2i(-1, -1)
	var repath := 0.0
	var jam_t := 0.0         # сколько упирается в стену, не сходя с места (_follow)
	var jam_at := Vector2.INF
	var last_seen := Vector2.ZERO
	var unseen := 0.0
	var look_t := 0.0
	var stun := 0.0
	var windup := 0.0
	var swing := 0.0
	var cd := 0.0
	var armed := true
	var straw := false       # чучело на уроке: стоит, не видит и не слышит
	var gang := false        # разбойник: сам за себя, стражу не зовёт
	var loot := 0            # что разбойник отобрал у вора
	var wid := "spear"
	var mat := "?"            # из чего оружие, решает tiers.gd
	var flash := 0.0
	var t := 0.0
	var stagger_t := 0.0
	var jump := 0.0
	var job := {}               # занятие в караван-сарае: носильщик или часовой у входа (caravan.gd)
	var dead := false
	var dead_t := 0.0
	var moving := false
	var step_dir := Vector2.ZERO
	var gait := 0.0
	var heard := {}            # что от него уже прозвучало (ears.gd)
	var base_face := 0.0
	var robbed := false
	var offer := {}          # сделка с прохожим: что купит или продаст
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
	var was := Vector2.INF   # где стоял кадр назад и сколько шагов уже посчитано (Stroll.feet)
	var paced := Vector2.ZERO
	var owed := 0.0          # сколько времени проспал за краем экрана (_drowsy)
	var searched := false    # тело уже обыскали (bodies.gd)
	var stroll_t := 0.0      # когда снова искать себе обход (stroll.gd)
	var stripped := false    # с поверженного стражника сняли форму
	var body_seen := false   # тело уже видела стража
	var body_hidden := false # тело спрятано в темноте или у укрытия
	var last_dir: Array = []  # сторона спрайта в прошлом кадре (без мигания у диагонали)
	var fed_t := 0.0         # пёс накормлен: не лает
	var bark_cd := 0.0
	var over_t := 0.0        # вор перелетел через него: сперва теряет из виду, потом знает эту хитрость
	var brk_t := 0.0         # щитоносец сбит пинком: щит опущен
	var chase_p2 := false    # гонится за вторым вором
	var net := 0             # имя для игры вдвоём (net_men.gd)
	var far := false         # занят чужим вором, не мной
	var gaze := 0.0          # прохожий провожает взглядом: 0 своё дело, 1 смотрит на вора
	var gaze_t := 0.0
	var gone := false        # ушёл домой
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
var grade_mat: ShaderMaterial     # палитра места: пол и стены (grade.gdshader)
var people_mat: ShaderMaterial    # свет на людях от огня рядом
var floor_layer: Node2D      # мостовая и тени на ней
var folk = preload("res://folk.gd").new()   # живая улица: дети, чаёвники, пар, дым
var puddles                  # лужи и отражения
var world_top: Node2D        # слой поверх света: подсказки и метки
var lights_cache: Array = []
var cam := Vector2.ZERO
var cam_f := Vector2.ZERO
var shake := 0.0
# звук: пул проигрывателей, фон района, счётчик сыгранного (для проверок без звуковой карты)
var torch := Torch.new()
var parkour := Parkour.new()      # провалы и следы на стенах
var wall_known := 0               # 1 — бегал по стене над провалом, 2 — прыгал с неё
var ears := Ears.new()       # что звучит, с какой стороны и насколько громко
var mus_player: AudioStreamPlayer = null
var mus_ready := false        # музыка собирается в фоне после звуков
var music_on := true          # в проверках музыку выключают целиком; громкость — в options.gd
var mus_cur := ""             # что играет сейчас
var ost := Ost.new()          # записанные дорожки и переходы между ними
var mus_calm := 0.0
# кооп на одной клавиатуре: второй вор (Карим) на стрелках
var coop := false             # P в логове — включить второго игрока
var p2 = null                 # {pos, face, hp, down, cd, steal, whistle, t, moving, sneak}
var inp2 := {"move": Vector2.ZERO, "sneak": false, "strike": false, "use": false, "whistle": false}           # сколько секунд нет погони (музыка погони держится ещё немного)
var sfx_log := {}
var sfx_ready := false        # звуки собираются в фоновом потоке при запуске
# частицы: пыль, брызги, искры, монеты; вспышка колокола на весь экран
var fx_parts: Array = []
var juice = preload("res://juice.gd").new()   # искры, пыль, осколки, толчок камеры
const Glory := preload("res://glory.gd")      # золотой след, замедление, выход босса
var gorge = preload("res://gorge.gd").new()  # бой с дэвом в объёме
var fx = preload("res://fx.gd").new()         # эффекты боя: пролом, камни, огонь, следы оружия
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
var inp := {"move": Vector2.ZERO, "sneak": false, "roll": false, "attack": false, "throw": false, "wall": false, "interact": false, "switch": false, "aim": Vector2.ZERO, "steal2": false, "haggle": false, "num": 0, "tab": false, "cover": false, "map": false, "left_click": false, "left_double": false}
var prev_keys := {}
var _left_double_pending := false
var autotest := false
var god := false
var shot := ""
var shot_wait := 1.0
var film := 0
var film_n := 0
var shot_tp := Vector2(-99, -99)
var bot := {}
var noise_vis := 0.0
var lamps: Array = []
var scn := false
var live := false        # в настоящей игре: курсор-прицел, вор смотрит на него, праща раскручивается
var strikes: Array = []        # следы ударов: у каждого оружия свой
var shotdir := ""
var shot_seen := {}
var save_path := SAVE
var autosave_elapsed := 0.0
var _returned_from_pause := false
var _title_input_after := 0.0
var up := {}                 # купленные улучшения: id -> уровень
var lair_tex: ImageTexture
var lair_torches: Array = []  # экранные позиции пламени в логове
var hero_name := ""
var kit := "sling"            # своё оружие: праща, нож или сабля
var kits_own: Array = ["sling"]
var hero_look := ["hero", "breathe", 0,0.0]   # что сейчас нарисовано: чтобы найти ладонь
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
var story := {"seen": [], "letters": [], "fence": "", "friend": false, "keys": false, "ending": "", "scenes": [], "beast": false}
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
var booting := false          # игра ещё запускается, впереди главное меню
var district := 0             # номер района в DISTRICTS
var town = null               # весь город одной картой (town.gd); null — отдельный район или урок
var city_on := false          # --district=city: город и в проверках
var build_off := Vector2.ZERO # куда сдвинуты вещи, пока строится место города, плитки
var blink := 0.0              # затемнение, когда вор лезет в колодец или на леса
var places_seen: Array = ["home"]   # где вор уже бывал: оттуда можно начинать
var trespass_was := false
var traps: Array = []         # плиты-ловушки Шахи-Зинды: {t, seen, sprung}
var start_district := 0       # с какого района начинать (для проверок и снимков: --district=registan)
var trophies := 0             # цели прошлых районов этого забега (ключ Базара), сдаются вместе с добычей
var title_t := 0.0            # заставка с названием района
var town_slums := {}          # уговор с разбойниками Трущоб (slums.gd)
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
var first_out := false        # новая игра, вор ещё ни разу не выходил из логова (сохраняется)
var day_n := 1                # какой по счёту день
var was_day := false          # днём на ярмарке: заметить, когда сядет солнце
var sleep_t := 0.0            # затемнение, пока вор спит в логове
var furn_stock := {}          # мебель в запасе: id -> сколько
var rested := false           # выспался на тахте: бонус в следующий забег
var bank_overflow := 0        # сколько не влезло в тайник при последней сдаче
var clothes_own: Array = []   # купленная или снятая одежда (сохраняется)
var worn := {"body": "", "head": ""}   # что надето
var stash := {"coins": 0, "items": []}  # тайник под полом: монеты и вещи {"type": blade|cloth, "id"}
var museum = preload("res://museum.gd").new()      # коллекция редкостей в комнате трофеев
var convoy = preload("res://convoy.gd").new()      # караван между районами
const Weak := preload("res://weak.gd")
const Prowl := preload("res://prowl.gd")
const Mate := preload("res://mate.gd")
const Yard := preload("res://yard.gd")
const Moving := preload("res://moving.gd")
const Stead := preload("res://stead.gd")
const Masters := preload("res://masters.gd")
const Shop := preload("res://shop.gd")
const Lavka := preload("res://lavka.gd")          # побочка: своя лавка
const Kuznya := preload("res://kuznya.gd")        # побочка: крюк у кузнеца
const Karvon := preload("res://karvon.gd")        # побочка: караван Сардора
const Kishlak := preload("res://kishlak.gd")      # побочка: заслонки на арыке
const Mahalla := preload("res://mahalla.gd")      # побочка: семья домой, сосед-работник
const Gilam := preload("res://gilam.gd")      # побочка: мамин ковёр
const Mozaika := preload("res://mozaika.gd")      # побочка: узор у Биби-Ханым
const Kitob := preload("res://kitob.gd")      # побочка: книга смотрителя
const Zinda := preload("res://zinda.gd")      # побочка: пропавший мальчик и пчак с вязью
const Peddle := preload("res://peddle.gd")      # своё оружие на прилавок
const Travel := preload("res://travel.gd")      # стрелка и ромб у цели
const Under := preload("res://under.gd")       # ходы под городом и вагонетка
const Works := preload("res://works.gd")
const Mask := preload("res://mask.gd")
const Guild := preload("res://guild.gd")
const Vaults := preload("res://vaults.gd")
const Acro := preload("res://acro.gd")      # перекладина, столб, от стены к стене
const Hides := preload("res://hides.gd")             # батут из натянутой кожи
const Skids := preload("res://skids.gd")             # подкат под решётку
const Sneaks := preload("res://sneaks.gd")
const Grapple := preload("res://grapple.gd")      # крюк с верёвкой: бросок, качание, смотка
const Skies := preload("res://skies.gd")         # гроза, жара, приметы погоды
const Chill := preload("res://chill.gd")         # промок под дождём, простыл, чихает
const Rooftops := preload("res://rooftops.gd")   # край крыши над улицей: сюда лезут по верёвке
const Siab := preload("res://siab.gd")            # ущелье: вода, скала, карниз, крюк
const Fishing := preload("res://fishing.gd")
const Korvon := preload("res://korvon.gd")       # караван идёт по улицам: торг, вьюки, охрана
const Herd := preload("res://herd.gd")           # корова, козы, овцы и куры: хлев, базар, чужие дворы
const Garden := preload("res://garden.gd")       # огород: семена, полив, движения у грядки
const Farm := preload("res://farm.gd")           # полоса инструментов, времена года, качество
const Pouch := preload("res://pouch.gd")         # материал, семена и плоды в сумке, сундучок логова
const Mettle := preload("res://mettle.gd")       # атака и прочность каждого оружия
const Svoe := preload("res://svoe.gd")          # своё оружие, собранное из частей у наковальни
const Tiers := preload("res://tiers.gd")         # оружие из дерева, камня и железа
const Kovka := preload("res://kovka.gd")         # ковка: мехи, молот, бадья
const Relics := preload("res://relics.gd")
const Oils := preload("res://oils.gd")          # смазки: яд, масло, смола, перец      # древнее оружие, находки
const Copper := preload("res://copper.gd")       # медное оружие и инструмент
const Picks := preload("res://picks.gd")         # отмычки: тратятся, куются, улучшаются
const Strip := preload("res://strip.gd")         # руны, черты и навыки: на экране один значок, список в инвентаре
const Tub := preload("res://tub.gd")             # купель в логове: мыться даром
const Annex := preload("res://annex.gd")         # своя комната: растянуть мышью в стройке
const Lounge := preload("res://lounge.gd")       # посиделки: крупный план на диване
const Tableware := preload("res://tableware.gd")   # посуда, чай и уют
const Cosy := preload("res://cosy.gd")           # мебель логова: сесть, поспать, поесть, погасить свет
const Orchard := preload("res://orchard.gd")     # плодовые деревья: саженцы, рост, рубка
const Spent := preload("res://spent.gd")         # украденное не вырастает до утра
const Doves := preload("res://doves.gd")         # голубятня на крыше
const Petting := preload("res://petting.gd")     # погладить зверя
const Bosses := preload("res://bosses.gd")
const Suits := preload("res://suits.gd")
const Pain := preload("res://pain.gd")
const Meals := preload("res://meals.gd")
const Sofra := preload("res://sofra.gd")
const Floats := preload("res://floats.gd")
const Scandal := preload("res://scandal.gd")
const Javelin := preload("res://javelin.gd")
const Wash := preload("res://wash.gd")
const Bath := preload("res://bath.gd")
const Dishes := preload("res://dishes.gd")           # блюда с пользой
const Needs := preload("res://needs.gd")             # жажда, бурдюк и вид голода
const Dress := preload("res://dress.gd")
var dress = Dress.new()                            # наряды по сюжету
var bounty = preload("res://bounty.gd").new()      # награда за голову и плакаты
var heat := 0                 # насколько вора ищут: шумные забеги и побеги поднимают, тихие опускают
var hot_stock := {}           # краденая мебель в запасе: id -> сколько
var inspect = null            # обыск: {"q": вопросы, "i": текущий, "fails": провалы, "log": итог}
var own_purse := 0           # кошелёк дома, когда вас двое: сундук общий, это своё
var guests := {}             # кошельки друзей, что приходили по сети: имя -> монеты
var jail = null               # зиндан: {"days": осталось, "served": отсижено, "dig": ночей подкопа, "robbed": логово обнесли}
var stash_sel := 0
var pantry: Array = []        # запасы с огорода: {"id": культура, "day": когда собрано}
var garden_day := 1           # до какого дня огород уже прожил
var seed_pick := "sabzi"
var pen: Array = []           # животные в загоне: {"kind", "owner", "hid": дней скрыта примета (-1 навсегда, 0 видна)}
var pen_sel := 0
var demo_move := Vector2.ZERO  # для съёмки: идёт туда настоящим шагом, как от клавиш
var demo_aim := Vector2.ZERO   # для съёмки: куда смотрит, вместо мыши
var demo_sneak := false       # для снимков: вор всё время крадётся
var dest := "bazaar"          # куда выходить из логова: Базар (потом Регистан) или Махалля      # днём у фонтана играет бахши, вокруг толпа


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	randomize()
	GOAL_VALUE.merge(Places.VALUE)
	AIR.merge(Places.AIR)
	for id in Places.NAMES:
		DTEXT[id] = Places.text(id)
	if "--seed" in OS.get_cmdline_user_args():
		seed(7)
	Opt.sound()      # дорожки «Музыка» и «Звуки» нужны проигрывателям
	menu.g = self
	title_screen.menu = menu
	if DisplayServer.get_name() != "headless":
		ears.setup(self)
		mus_player = AudioStreamPlayer.new()
		mus_player.bus = "Music"
		add_child(mus_player)
		ost.setup(mus_player)
		sfx_job = WorkerThreadPool.add_task(_sfx_build)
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
		if a.begins_with("--zoom="):
			zoom_shot = float(a.substr(7))
		if a.begins_with("--season="):
			season_force = int(a.substr(9))
		if a.begins_with("--film="):
			film = int(a.substr(7))       # сколько кадров снять подряд
		if a == "--no-grade":
			grade_on = false          # снимок «до»: без палитр
		if a == "--clean":
			clean_shot = true
		if a == "--old-art":
			Pix.Hero3D.on = false          # снимок «до»: всё нарисовано кодом, как по F2
		if a.begins_with("--weather="):
			air.forced = air.KEYS.find(a.substr(10))
		if a == "--day":
			daytime = true
		if a.begins_with("--district="):
			city_on = a.begins_with("--district=city")
			start_district = maxi(0, DISTRICTS.find(a.substr(11)))
			if city_on:
				# --district=city или --district=city:registan
				dest = a.substr(16) if a.length() > 16 else "home"
				daytime = true
		if a.begins_with("--dayn="):
			day_n = int(a.trim_prefix("--dayn="))
		if a.begins_with("--tp="):
			var parts := a.substr(5).split(",")
			shot_tp = Vector2(float(parts[0]), float(parts[1]))
	# тесты и снимки не трогают настоящее сохранение игрока
	var to_dev := "--gorge" in OS.get_cmdline_user_args()      # сразу к дэву (gorge.gd)
	if autotest or scn or shot != "" or shotdir != "" or to_dev:
		save_path = "user://save_test.json"
		start_lair = false
		if to_dev:
			Opt.read()
	else:
		Opt.saves = true
		Opt.read()
		get_tree().auto_accept_quit = false      # крестик окна сначала спросит, если есть что терять
		Weak.restore(null)
		Mate.restore(null)
		Yard.restore(null)
		Works.restore(null)
		Guild.restore(null)
		Vaults.restore(null)
		Sneaks.restore(null)
		Siab.restore(null)
		Rooftops.restore(null)
		Chill.restore(null)
		Skies.restore(null)
		Doves.restore(null)
		Spent.restore(null)
		Orchard.restore(null)
		Garden.restore(null)
		Farm.restore(null)
		Herd.restore(null)
		Mourn.restore(null)
		Korvon.restore(null)
		Fishing.restore(null)
		Bosses.restore(null)
		Mettle.Made.restore(null, self)
		Suits.restore(null)
		pause.Carry.restore(null)
		Pouch.restore(self, null)
		Needs.restore(null)
		Seasons.shift = 0
		Frost.restore(null)
		Winter.seen = -1
		Cellar.restore(self, null)
		Dishes.restore(null)
		Wash.restore(self, null)
		Bath.restore(null)
		Fest.restore(null)
		Dwellers.restore(null)
		Guide.restore(null)
		Way.restore(null)
		Goals.restore(null)
		Goals.Kin.restore(null)
		Road.restore(self, null, true)
		Supply.restore(null)
		Power.restore(null)
		Ropes.restore(null)
		Talents.restore(null)
		Moves.restore(null)
		Skills.restore(null)
		Strangers.restore({})                    # общие для всех сцен числа: новая игра начинает с нуля
		if net.guest():
			net.dress(self)
			tutor.tips.visit()
		else:
			tutor.tips.begin(not FileAccess.file_exists(save_path))
			_load_save()
	for a in OS.get_cmdline_user_args():
		if a == "--lair":
			start_lair = true
		if a.begins_with("--fest="):
			Fest.force = a.substr(7)
		if a.begins_with("--bounty="):
			bounty.gold = int(a.substr(9))
		if a.begins_with("--bank="):
			bank = int(a.substr(7))
		if a.begins_with("--up="):
			for kv in a.substr(5).split(","):
				var pr := kv.split(":")
				if pr.size() == 2:
					up[pr[0]] = int(pr[1])
	# снизу вверх: мостовая, отражения в лужах, всё остальное
	floor_layer = Node2D.new()
	floor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_layer.draw.connect(_draw_floor)
	grade_mat = ShaderMaterial.new()
	grade_mat.shader = load("res://grade.gdshader")
	floor_layer.material = grade_mat
	var puffs := FastNoiseLite.new()
	puffs.frequency = 0.03
	puffs.fractal_octaves = 2
	grade_mat.set_shader_parameter("clouds", ImageTexture.create_from_image(puffs.get_seamless_image(128, 128)))
	add_child(floor_layer)
	puddles = load("res://puddles.gd").new()
	add_child(puddles.start(self))
	world = Node2D.new()
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.draw.connect(_draw_world)
	people_mat = ShaderMaterial.new()
	people_mat.shader = load("res://people.gdshader")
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
	world_top = Node2D.new()
	world_top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_top.z_index = 55
	world_top.draw.connect(_draw_marks)
	add_child(world_top)
	Opt.apply(self)
	var live_start := not scn and not autotest and shot == "" and shotdir == ""
	_prewarm()
	_bake_lair()
	# Loading a saved den only needs the prepared map, not a second paid expedition.
	_new_run(not (start_lair and not hero_name.strip_edges().is_empty()))
	if start_lair:
		# сцену покажем после «Играть»: иначе она считалась бы увиденной ещё в главном меню
		booting = live_start
		_enter_lair()
		booting = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--demo="):
			var parts := a.substr(7).split(":")
			hero.coins = int(parts[1]) if parts.size() > 1 else 0
			if parts[0] == "room" and not streets.doors.is_empty() and shot != "":
				streets.index = clampi(hero.coins,0,2)
				hero.coins = 0
				hunger = 75
				streets.enter(self)
			elif parts[0] == "lesson":
				# --district=school --demo=lesson:НОМЕР — урок с этого шага
				school.jump(self, hero.coins)
				hero.coins = 0
			elif parts[0] == "bale":
				# --district=city:caravan --day --demo=bale:секунды — поездка в тюке
				Caravan.demo(self, float(parts[1]) if parts.size() > 1 else 20.0)
			elif parts[0] == "cells":
				# --district=city:koksaray --demo=cells:секунды — узники на воле столько секунд, 0 — ещё сидят
				Koksaray.demo(self, float(parts[1]) if parts.size() > 1 else 0.0)
			elif parts[0] == "house":
				# --district=city:home --demo=house:poor|upper|rich|tea|bath[:up|cops|hide][:номер]
				hero.coins = 0
				houses.demo(self, parts[1], parts[2] if parts.size() > 2 else "", int(parts[3]) if parts.size() > 3 else 0)
			elif parts[0] == "foes":
				# --district=city:oldgrave --demo=foes[:ярус] — чудища подземелья рядом, каждое в своём движении
				hero.coins = 0
				deep.demo(self, int(parts[1]) if parts.size() > 1 else 3)
			elif parts[0] == "torch":
				# --district=city:oldgrave --demo=torch[:0 нет|1 за поясом|2 в руке][:ярус][:комната][:зерно][:0 стен не знает|1 бегал|2 прыгал] — живое подземелье и факел
				hero.torch = hero.coins
				deep.enter(self)
				if parts.size() > 2 and int(parts[2]) > 1 or parts.size() > 4:
					deep.floor_n = int(parts[2])
					if parts.size() > 4:
						seed(int(parts[4]))
					if parts.size() > 5:
						wall_known = int(parts[5])
					deep._open(self)
				if parts.size() > 3:
					var b: Rect2i = deep.rooms[int(parts[3])]["box"]
					hero.pos = Vector2(b.get_center()) * TS
				hero.coins = 0
			elif parts[0] == "night":
				night.demo(self, hero.coins)
			elif parts[0] == "stage":
				hero.coins = 0
				Stage.start(self, parts[1])
			elif parts[0] == "fx":
				load("res://tools/fx_demo.gd").start(self, parts[1], parts[2] if parts.size() > 2 else "")
			elif parts[0] == "depths":
				load("res://tools/depths_demo.gd").start(self, parts[1], parts[2] if parts.size() > 2 else "")
			elif parts[0] == "golem":
				load("res://tools/golem_demo.gd").start(self, parts[1], int(parts[2]) if parts.size() > 2 else 1)
			elif parts[0] == "air":
				load("res://tools/air_demo.gd").start(self, parts[1])
			elif parts[0] == "fool":
				Fool.demo(self, hero.coins)
			elif parts[0] == "map":
				hero.coins = 0
				places_seen = ["home", "bazaar", "registan", "mahalla", "craft", "slums", "caravan", "village"]
				if town != null:
					town.mark = "registan"
				pause.open_map(self)
				pause._map_reveal = 1.0
			elif parts[0] == "escape":
				_escape()
			elif parts[0] == "win":
				hero.key = true
				_win()
			elif parts[0] in ["trade", "steal", "caught"]:
				_demo_fair(parts[0])
			elif parts[0] in ["barrel", "fountain", "crowd", "sell", "blade", "scribe", "hunger", "meal", "dusk", "bed", "home", "kazan", "cover", "uniform", "wardrobe", "inspect", "jail", "garden", "pen", "pets", "field", "changer", "captain", "tree", "fx", "takedown", "stun", "hound", "kick", "coop", "spar", "smash"]:
				_demo_new(parts[0])
			elif parts[0] == "name":
				mode = "name"
				name_buf = ""
			elif parts[0] == "arms":
				_enter_lair()
				bank = 160
				kits_own = ["knife", "sling"]
				kit = "sling"
				arms_sel = 2
			elif parts[0] == "diff":
				mode = "diff"
				name_buf = ""
				difficulty = "shadow"
				title_screen.show_difficulty(true, time - TitleScreen.DIFF_TRANSITION_SECS)
			elif parts[0] == "friend":
				story["friend"] = true
				friend_force = true
				_spawn_friend()
				_demo_new("friend")
			elif parts[0].begins_with("scene_"):
				_enter_lair()
				msgs = []
				_story_play(parts[0].substr(6))
				if scene["choice"].size() > 0:
					scene["i"] = scene["lines"].size() - 1
				else:
					scene["i"] = mini(1, scene["lines"].size() - 1)
				if parts.size() > 1:
					scene["i"] = clampi(int(parts[1]), 0, scene["lines"].size() - 1)
	if shot != "":
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--clock="):
				clock = fposmod(float(arg.substr(8)),CYCLE)
				air.update(self,0)
	if scn or autotest:
		difficulty = "base"
		kits_own = ["knife"]
		kit = "knife"
	live = not scn and not autotest
	Glory.clear()
	tutor.enabled = not scn and not autotest and shot == "" and shotdir == ""
	# Обычный запуск открывает главное меню; тесты и демо обходят его.
	if not scn and not autotest and shot == "" and shotdir == "":
		mode = "title"
		net.ask_firewall(self)
		if to_dev:
			gorge.demo(self)
		if not fresh_start.is_empty():
			# новая игра поверх старой: имя и сложность уже выбраны
			name_buf = fresh_start["name"]
			_diff_input(int(fresh_start["diff"]))
			fresh_start = {}
		if foreign:
			mode = "play"
			net.arrived(self)
	if scn:
		call_deferred("_run_scenarios")


func _prewarm() -> void:
	# походка вора и стражи нужна сразу, остальные позы рисуются по мере надобности
	for st in ["hero", "guard"]:
		for d in ["right", "down", "up", "se", "ne"]:
			for f in 12:
				Pix.detailed("rig:%s:%s:upper_stride" % [st, d], f)
				Pix.detailed("rig:%s:%s:feet_stride" % [st, d], f)
	for n in ["c_chapan", "c_doppi", "c_uniform", "kurpacha", "f_kovyor", "kovyor_roll", "f_kovyor_floor", "f_tahta", "f_dastarkhan", "f_kazan", "kazan", "f_sunduk", "hbarrel", "keyscroll", "bl_pchak", "bl_sabre", "bl_star", "ic_scribe", "barrel", "crate", "sack", "plant", "urn", "stall", "pillar", "fountain", "table", "cushion", "chest", "coin", "heart", "heart0", "dagger", "spear", "bow", "mace", "sword", "kumgan", "scrolls", "candle", "suzani", "astrolabe", "lampstand", "lantern", "axe", "pchak", "shield", "armor", "plov", "samsa", "non", "melon", "grapes", "lagan", "atlas"]:
		Pix.tex(n)
	Pix.tex("astrolabe", 1)
	Pix.tex("lantern", 1)


func _load_save() -> void:
	save_broken = false
	if FileAccess.file_exists(save_path):
		var text := FileAccess.get_file_as_string(save_path)
		save_seen = text.hash()
		var d = JSON.parse_string(text)
		var ok = false
		if d is Dictionary:
			ok = _apply_save(d)
		if ok != true:
			# испорченный (целиком или частью) файл сохраняем рядом: вдруг его ещё можно спасти
			DirAccess.copy_absolute(save_path, save_path.trim_suffix(".json") + "_bad.json")
			save_broken = true


# возвращает true, только если прочитано всё: на ошибке посреди чтения функция обрывается
func _apply_save(d: Dictionary) -> bool:
	streets.restore(d.get("streets", {}))
	houses.restore(d.get("houses", {}))
	tutor.restore(d.get("tutor", {}))
	Mettle.Made.restore(d.get("made"), self, d)
	smithy.restore(d.get("smith", {}))
	Copper.restore(d.get("copper", {}))
	Relics.restore(d.get("relics", {}))
	Oils.restore(d.get("oils", {}))
	Yard.Smelt.restore(d.get("smelt"))
	Mettle.restore(d.get("mettle", {}))
	runes.restore(d.get("runes", {}))
	Strangers.restore(d.get("strangers", {}))
	Fest.restore(d.get("fest", null))
	Dwellers.restore(d.get("dwellers", null))
	Guide.restore(d.get("guide", null))
	Way.restore(d.get("way", null))
	Goals.restore(d.get("goals", null))
	Goals.Kin.restore(d.get("kin", null))
	Road.restore(self, d.get("road", null), int(d.get("runs", 0)) == 0)
	Supply.restore(d.get("supply", null))
	Power.restore(d.get("power", null))
	Ropes.restore(d.get("ropes", null))
	night.restore(d.get("night", {}))
	bank = int(d.get("bank", 0))
	own_purse = maxi(0, int(d.get("own_purse", 0)))
	var gu = d.get("guests", {})
	if gu is Dictionary:
		for nm in gu:
			guests[String(nm)] = maxi(0, int(gu[nm]))
	runs = int(d.get("runs", 0))
	daytime = bool(d.get("day", false))
	hunger = clampf(float(d.get("hunger", 100.0)), 0.0, 100.0)
	clock = fposmod(float(d.get("clock", 400.0)), CYCLE)
	furn_stock = {}
	var fs = d.get("furn", {})
	if fs is Dictionary:
		for k in fs.keys():
			if FURN.has(String(k)):
				furn_stock[String(k)] = int(fs[k])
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
	bounty.restore(d.get("bounty", null), heat)
	museum.restore(d.get("museum", null))
	pantry = []
	for it in d.get("pantry", []):
		if it is Dictionary and (CROPS.has(String(it.get("id", ""))) or String(it.get("id", "")) == "fish"):
			pantry.append({"id": String(it["id"]), "day": int(it.get("day", 1))})
			if it.get("age") is float:
				pantry[-1]["age"] = float(it["age"])
			if int(it.get("q", 0)) > 0:
				pantry[-1]["q"] = clampi(int(it["q"]), 1, 2)
	garden_day = int(d.get("garden_day", day_n))
	dest = String(d.get("dest", "bazaar"))
	first_out = bool(d.get("first_out", false))
	if not (dest in DISTRICTS) or dest in ["school", "deep"]:
		dest = "home"
	for id in d.get("seen", []):
		if id in DISTRICTS and not (id in places_seen):
			places_seen.append(id)
	if not d.has("seen") and runs > 0:
		# старое сохранение: в этих районах вор уже бывал
		places_seen.append_array(["bazaar", "mahalla", "registan"])
	hero_name = String(d.get("name", ""))
	# старые сохранения: бесплатного ножа больше нет, все начинают с пращой
	var fresh: bool = bool(d.get("sling_start", false))
	larder = {}
	for lk in d.get("larder", {}):
		if INGREDIENTS.has(lk):
			larder[lk] = int(d["larder"][lk])
	Hush.Prank.restore(d.get("pranks", []))
	Mourn.restore(d.get("mourn", null))
	stock_bag = []
	for it in d.get("loot_bag", []):
		if it is Dictionary and GOODS.has(it.get("id", "")) and GOODS[it["id"]]["kind"] == "valuable":
			stock_bag.append(pause.Coffer._item("loot", it["id"], it, self))
	stock_inv = []
	for it in d.get("inv", []):
		if it is Dictionary and it.get("k", "") == "weapon" and WEAPONS.has(it.get("id", "")):
			var wmax := int(it.get("max", WEAPONS[it["id"]]["max"]))
			stock_inv.append(pause.Carry.load_item({"k": "weapon", "id": it["id"], "dur": int(it.get("dur", wmax)), "max": wmax, "src": String(it.get("src", ""))}, it))
		elif it is Dictionary and it.get("k", "") == "food" and GOODS.has(it.get("id", "")):
			stock_inv.append(pause.Carry.load_item({"k": "food", "id": it["id"], "bad": bool(it.get("bad", false))}, it))
	stock_hand = {}
	var hand = d.get("inventory_hand", {})
	if hand is Dictionary and WEAPONS.has(hand.get("id", "")) and not BLADES.has(hand["id"]) and (int(hand.get("dur", 0)) > 0 or Svoe.mine(self, hand)):
		stock_hand = hand.duplicate(true)
		stock_hand["dur"] = int(hand["dur"])
		stock_hand["max"] = maxi(int(hand.get("max", 0)), stock_hand["dur"])
		stock_hand["src"] = str(hand.get("src", ""))
	kits_own = ["sling"]
	for kk in d.get("kits", []):
		if KITS.has(String(kk)) and not (String(kk) in kits_own) and (fresh or String(kk) != "knife"):
			kits_own.append(String(kk))
	kit = String(d.get("kit", "sling"))
	if not (kit in kits_own):
		kit = "sling"
	difficulty = String(d.get("diff", "pickpocket"))
	if not DIFFS.has(difficulty):
		difficulty = "pickpocket"
	var sto = d.get("story", {})
	if sto is Dictionary:
		for k in story.keys() + ["sling_gone", "gear", "arm_best", "nigora_down", "akmal", "lavka_door", "mozaika_fame", "hod", "ch1", "ch2", "guides", "news", "lesson", "newmove", "lairs", "lairs_n"]:
			if sto.has(k):
				story[k] = sto[k]
		story.erase("open")
		if str(sto.get("open", "")) == "end_road":
			story["open"] = "end_road"
	Crew.mend(self)
	pen = []
	for a in d.get("pen", []):
		if a is Dictionary and ANIMALS.has(String(a.get("kind", ""))):
			pen.append({"kind": String(a["kind"]), "owner": String(a.get("owner", "")), "hid": int(a.get("hid", 0)), "lv": int(a.get("lv", 1)), "own": bool(a.get("own", false)), "with": bool(a.get("with", false))})
	hot_stock = {}
	var hs = d.get("hot_stock", {})
	if hs is Dictionary:
		for k in hs.keys():
			hot_stock[String(k)] = int(hs[k])
	inspect = _inspect_from(d.get("inspect", null))
	jail = null
	var jd = d.get("jail", null)
	if jd is Dictionary:
		jail = {"days": int(jd.get("days", 1)), "served": int(jd.get("served", 0)), "dig": int(jd.get("dig", 0)), "robbed": bool(jd.get("robbed", false))}
		if jd.get("key", false):
			jail["key"] = true
	worn = {"body": "", "head": ""}
	var wd = d.get("worn", {})
	if wd is Dictionary:
		for k in ["body", "head"]:
			var cid := String(wd.get(k, ""))
			if cid in clothes_own:
				worn[k] = cid
	day_n = int(d.get("day_n", 1))
	wall_known = int(d.get("walls", 0))
	up = {}
	var u = d.get("up", {})
	if u is Dictionary:
		for k in u.keys():
			up["wind" if k == "knives" else String(k)] = int(u[k])      # пояс метателя из старых сохранений — теперь пояс канатоходца
	for pair in [["temirchi", "temper"], ["usta", "build"]]:      # подарок соседа из старого сохранения виден в древе как взятый
		if Goals.Kin.perk(pair[0]):
			up[pair[1]] = 1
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
	dress.restore(self, d.get("dress", null))
	Weak.restore(d.get("weak", null))
	Mate.restore(d.get("mate", null))
	Yard.restore(d.get("yard", null))
	Works.restore(d.get("works", null))
	Guild.restore(d.get("guild", null))
	Vaults.restore(d.get("vaults", null))
	Sneaks.restore(d.get("sneaks", null))
	Siab.restore(d.get("siab", null))
	Rooftops.restore(d.get("roofs", null))
	Chill.restore(d.get("chill", null))
	Skies.restore(d.get("skies", null))
	Doves.restore(d.get("doves", null))
	Spent.restore(d.get("spent", null))
	Orchard.restore(d.get("orchard", null))
	Yard.Estate.trees()
	Garden.restore(d.get("garden_seed", null))
	Farm.restore(d.get("farm", null))
	Herd.restore(d.get("herd", null))
	Korvon.restore(d.get("korvon", null))
	Fishing.restore(d.get("fishing", null))
	Bosses.restore(d.get("bosses", null))
	Suits.restore(d.get("suits", null))
	pause.Carry.restore(d.get("carry", null))
	Pouch.restore(self, d.get("pouch", null))
	Needs.restore(d.get("needs", null))
	Seasons.restore(d.get("year", null), day_n)
	Frost.restore(d.get("frost", null))
	Winter.seen = -1
	Cellar.restore(self, d.get("cellar", null))
	Dishes.restore(d.get("dishes", null))
	Wash.restore(self, d.get("wash", null))
	Bath.restore(d.get("bath", null))
	Father.mend(self)
	seized = d["seized"] if d.get("seized") is Dictionary else {}
	Talents.restore(d.get("talents", null))
	Moves.restore(d.get("moves", null))
	Skills.restore(d.get("skills", null), up)
	if not d.get("talents") is Dictionary:
		Talents.settle(self)      # прежние подвиги тоже считаются
	if Moving.out(self, d):
		scribe_news = "Кузница, кухня, загон и всё добро ждут в запасе. Нажми B в логове и расставь даром. " + scribe_news
	elif Yard.Burrow.news > 0:
		scribe_news = "Кухня, кузница и стойки со двора ждут в логове. Нажми B и расставь даром. " + scribe_news
	return true


func _save() -> void:
	if school.active or foreign:
		return      # на уроке вещи и деньги ненастоящие, в чужом городе вор в гостях
	if save_broken and hero_name.strip_edges() == "":
		return      # файл не прочитался: пустой игрой его не затираем
	if _save_stale():
		_save_foreign()
		return
	if mode == "lair":
		_remember_stock_hand()
	var data := JSON.stringify({"roofs": Rooftops.data(), "chill": Chill.data(), "skies": Skies.data(), "copper": Copper.data(), "relics": Relics.data(), "oils": Oils.data(), "loot_bag": stock_bag, "pouch": Pouch.data(self), "smelt": Yard.Smelt.data(), "pranks": Hush.Prank.data(), "mourn": Mourn.data(), "sneaks": Sneaks.data(), "siab": Siab.data(), "doves": Doves.data(), "spent": Spent.data(self), "skills": Skills.data(), "orchard": Orchard.data(), "garden_seed": Garden.data(), "farm": Farm.data(), "herd": Herd.data(), "korvon": Korvon.data(), "fishing": Fishing.data(), "streets": streets.data(), "houses": houses.data(), "tutor": tutor.data(), "bank": bank, "moved": true, "walls": wall_known, "own_purse": own_purse, "guests": guests, "runs": runs, "up": up, "day": daytime, "blades": blades_own, "scripts": scripts, "hunger": hunger, "clock": clock, "day_n": day_n, "furn": furn_stock, "rested": rested, "clothes": clothes_own, "worn": worn, "stash": stash, "heat": heat, "bounty": bounty.data(), "dress": dress.data(), "weak": Weak.data(), "mate": Mate.data(), "yard": Yard.data(), "works": Works.data(), "guild": Guild.data(), "vaults": Vaults.data(), "bosses": Bosses.data(), "suits": Suits.data(), "carry": pause.Carry.data(), "needs": Needs.data(), "year": [Seasons.shift, Seasons.YEAR], "frost": Frost.data(), "cellar": Cellar.data(), "dishes": Dishes.data(), "wash": Wash.data(), "bath": Bath.data(), "seized": seized, "museum": museum.data(), "hot_stock": hot_stock, "jail": jail, "pantry": pantry, "garden_day": garden_day, "pen": _pen_with_walkers(), "dest": dest, "first_out": first_out, "seen": places_seen, "name": hero_name, "story": _story_kept(), "diff": difficulty, "kit": kit, "kits": kits_own, "inv": stock_inv, "inventory_hand": stock_hand, "larder": larder, "sling_start": true, "inspect": _inspect_data(), "smith": smithy.data(), "mettle": Mettle.data(), "runes": runes.data(), "made": Mettle.Made.data(), "strangers": Strangers.data(), "fest": Fest.data(), "dwellers": Dwellers.data(), "guide": Guide.data(), "way": Way.data(), "ropes": Ropes.data(self), "goals": Goals.data(), "kin": Goals.Kin.data(), "supply": Supply.data(), "power": Power.data(), "road": Road.data(), "talents": Talents.data(), "moves": Moves.data(), "night": night.data()})
	# пишем рядом и подменяем: свет погас посреди записи — старое сохранение цело
	var f := FileAccess.open(save_path + ".new", FileAccess.WRITE)
	if f == null:
		_save_failed()
		return
	f.store_string(data)
	f.close()
	# диск мог кончиться посреди записи: недописанный файл не подменяет исправный
	if FileAccess.get_file_as_string(save_path + ".new") != data:
		DirAccess.remove_absolute(save_path + ".new")
		_save_failed()
		return
	if DirAccess.rename_absolute(save_path + ".new", save_path) != OK:
		_save_failed()
		return
	save_seen = data.hash()
	save_bad = false
	autosave_elapsed = 0.0


# пока игра стояла, другая её копия начала или продолжила другую игру: её запись не затираем
var _told_foreign := false
func _save_foreign() -> void:
	autosave_elapsed = 0.0
	if _told_foreign:
		return
	_told_foreign = true
	var text := "Игра открыта второй раз, и запись там новее. Здесь больше ничего не сохранится: выйди в меню и нажми «Играть»."
	if mode == "lair":
		_lair_say(text)
	else:
		_say(text, 8.0)


const SAVE_FAIL := "Не удалось записать сохранение: проверь место на диске. Прежнее цело."
var save_bad := false        # последняя запись не удалась
var _fail_t := -99.0
func _save_failed() -> void:
	var text := SAVE_FAIL
	save_bad = true
	autosave_elapsed = 0.0
	if mode == "lair":
		_fail_t = time
		_lair_say(text)
	else:
		_say(text, 5.0)


# свои звери на прогулке тоже в сохранении: иначе после обрыва игры их нет ни с вором, ни в загоне
func _pen_with_walkers() -> Array:
	var out := pen.duplicate()
	if hero != null:
		for a in hero.pets:
			if a.get("own", false) and not a.has("herd"):
				out.append({"kind": a["kind"], "owner": a["owner"], "hid": int(a.get("hid", 0)), "lv": int(a.get("lv", 1)), "own": bool(a.get("mine", true)), "with": bool(a.get("with", false))})
	return out


# другая копия игры переписала сохранение, пока эта стояла на заставке
func _save_stale() -> bool:
	return live and not foreign and FileAccess.file_exists(save_path) and FileAccess.get_file_as_string(save_path).hash() != save_seen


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
	return int(costs[lv]) if lv < costs.size() and Skills.open(self, id) else -1


func _buy(id: String) -> bool:
	var cost := _up_cost(id)
	var u := _up_def(id)
	if cost < 0:
		_lair_say("%s: %s." % [u["name"], Skills.why(self, id).to_lower()])
		return false
	if not Talents.pay(cost):
		_lair_say("Мало талантов: нужно %d, есть %d. Их дают новые уровни, цели и боссы." % [cost, Talents.points])
		return false
	up[id] = _up(id) + 1
	_save()
	_lair_say("%s: уровень %d." % [u["name"], _up(id)])
	return true


func _quiet_k() -> float:
	return (1.0 - 0.2 * float(_up("quiet"))) * hero.hush * Dishes.hush() * (0.85 if Under.gift("rich") else 1.0) * (0.8 if Goals.Kin.perk("lola") else 1.0)


func _edge_k() -> float:
	return 1.0 + 0.3 * float(_up("edge"))


func _steal_k() -> float:
	return (1.0 - 0.2 * float(_up("fingers"))) * Fest.luck(self)


# ---------- запуск забега ----------

var air := preload("res://atmosphere.gd").new()
var streets = preload("res://streets.gd").new()
var houses = preload("res://houses.gd").new()   # дома изнутри и память махалли
var den = preload("res://den.gd").new()
var zindan = preload("res://zindan.gd").new()
var hit_pause := 0.0
var scars := []
var arsenal = preload("res://arsenal.gd").new()
var pause = preload("res://bag.gd").new()
var deep = preload("res://deep.gd").new()       # подземелье под кладбищем
var runes = preload("res://runes.gd").new()     # руны и камень предков
var night = preload("res://night.gd").new()     # дэв выходит в город, спасённые торговцы
var smithy = preload("res://smithy.gd").new()   # горн и наковальня на своём участке
# продукты с базара: из них дома готовят плов и самсу
const INGREDIENTS := {"ris": ["Рис", 6], "gosht": ["Мясо", 10], "sabzi": ["Морковь", 3], "piyoz": ["Лук", 2], "un": ["Мука", 4], "oil": ["Масло", 5]}
var larder := {}               # что лежит на кухне
var loot_tag := 0              # номер краденого экземпляра
var save_seen := 0             # что в файле сохранения, по мнению этой копии игры
var save_broken := false       # сохранение не прочиталось или прочиталось не целиком
var stock_inv: Array = []
var stock_bag: Array = []        # добыча, что вор взял дома из сундука
var stock_hand: Dictionary = {}  # донесённое оружие в руке не занимает ячейку сумки
const CITIZEN_WARES := ["non", "samsa", "melon", "grapes", "plov"]      # вещи, донесённые до логова: идут с вором в следующий забег
var tutor = preload("res://tutor.gd").new()
var school = preload("res://school.gd").new()   # уроки Ходжи Салима: шесть комнат перед первым делом
var pending_ending := ""


func _remember_stock_hand() -> void:
	Javelin.back(self)
	stock_hand = {} if hero.weapon == null else hero.weapon.duplicate(true)
	if not stock_hand.is_empty():
		stock_hand["holster"] = hero.holster


func _restore_stock_hand() -> void:
	hero.weapon = null if stock_hand.is_empty() else stock_hand.duplicate(true)
	hero.holster = bool(stock_hand.get("holster", false))
	if hero.weapon != null:
		hero.weapon.erase("holster")


func _new_run(begin_excursion: bool = true) -> void:
	if autotest or scn:
		Needs.water = 100.0
		Dishes.restore(null)
		Ropes.restore(null)
	Talk.close()
	Guide.tour = null
	deep.run = {}
	deep.rooms = []
	deep.Halt.reset()
	houses.reset()
	arsenal.reset()
	if mode == "lair":
		_remember_stock_hand()
	streets.reset_run()
	net.world.pick_salt()
	pending_ending = ""
	mode = "play"
	mode_t = 0.0
	# нажатие, которым вышли из логова, не должно сработать в забеге
	inp["roll"] = false
	inp["interact"] = false
	inp["steal2"] = false
	inp["bite"] = false
	inp["haggle"] = false
	inp["num"] = 0
	ever_chase = false
	trophies = 0
	museum.got = []
	museum.fresh = []
	museum.worth = 0
	stat = {"kills": 0, "backstab": 0, "pickpocket": 0, "disarm": 0, "loot": 0, "hits": 0, "bell": 0, "picks": 0, "bought": 0, "stolen": 0, "caught": 0, "sold": 0}
	# свои звери, оставшиеся от прошлого выхода, сперва возвращаются домой
	_pets_home()
	_keep_letters()
	hero = Hero.new()
	if begin_excursion:
		_pets_out()
	hero.face = 0.0
	_restore_stock_hand()
	hero.max_hp = 5 + _up("hp") + int(Under.gift("koksaray")) + (1 if _has_furn("kovyor") else 0) + int(DIFFS[difficulty]["hp"]) + Tableware.heart(self, begin_excursion)      # выспался в уютном доме
	hero.hp = hero.max_hp
	hero.fresh = rested
	hero.inv = stock_inv.duplicate(true)
	hero.bag = stock_bag
	stock_bag = []
	# принесённое из дома помечено: добычей считается только взятое на этой вылазке
	if hero.weapon != null:
		hero.weapon["old"] = true
	for it in hero.inv:
		if it["k"] == "weapon":
			it["old"] = true
	if begin_excursion:
		runes.fresh(self)
	pause.open = ""
	strikes = []
	juice.clear()
	scars.clear()
	hit_pause=0
	Meals.restore()
	Scandal.restore()
	Javelin.restore()
	hero.snack = 1 if _has_furn("dastarkhan") else 0
	for k in ["body", "head"]:
		if worn[k] != "" and (not (worn[k] in clothes_own) or _stash_has("cloth", worn[k])):
			worn[k] = ""
	Suits.fit(self, "", String(worn["body"]))
	if begin_excursion:
		rested = false
	# прочитанные клинки из логова идут с вором; первый сразу в руке
	for b in BLADES.keys():
		if _blade_home(b) and _blade_known(b):
			hero.blades.append(b)
	if not hero.blades.is_empty():
		hero.blade_on = hero.blades[0]
		hero.holster = true
	# деньги одни и те же дома и на улице (_means): платишь откуда угодно, а при себе только то, что добыл
	hero.purse0 = 0
	# первый выход: вечер, ещё светло, ночь придёт сама. Кто проспал дома, выходит в своё время
	var first_eve := first_out and begin_excursion and _use_city() and day_n == 1 and clock < DAY_END
	if begin_excursion and _use_city():
		first_out = false
	if first_eve and clock < FIRST_EVENING:
		clock = FIRST_EVENING
	var to_d: int = start_district if start_district != 0 else maxi(0, DISTRICTS.find(dest))
	if begin_excursion:
		if _use_city():
			daytime = _clock_is_day()     # в городе время идёт само
		elif not (DISTRICTS[to_d] in DAY_DISTRICTS):
			daytime = false
		# выбор «днём» или «ночью» подводит часы: ночью до утра, днём до вечера
		if daytime and not _clock_is_day():
			_advance_clock_to(DAY_START)
		elif not daytime and _clock_is_day():
			_advance_clock_to(NIGHT_START)
	district = to_d
	_load_district()
	was_day = _is_day()
	if first_eve:
		_say("Вечереет. Это твоя дверь: сюда неси добычу. Базар на севере, за махаллёй.", 9.0)
	bot = {"stage": 0, "t": 0.0, "stuck": 0.0, "last": Vector2.ZERO}
	friend = null
	# Старый спутник доступен только в явно заданном сценарии автотеста.
	if scn and friend_force:
		_spawn_friend()
	_spawn_p2()


# В настоящей игре вор выходит в общий город. Уроки, проверки и снимки могут открыть один район отдельно.
func _use_city() -> bool:
	return not school.active and (city_on or live and not scn and start_district == 0)


# загрузка района: карта, предметы, стража, свет. Герой и его добыча переходят как есть.
func _load_district() -> void:
	var dk: String = DISTRICTS[district]
	var big := _use_city()
	# в Регистан вор приходит затемно: там пока только ночь
	var dusk_walk := not big and dk in ["registan", "mahalla"] and _clock_is_day()
	if dusk_walk:
		_advance_clock_to(NIGHT_START)
	net.hush()
	var t0 := Time.get_ticks_msec()
	var old = town
	if old != null:
		old.finish_work()
	town = null
	if big:
		lvl = Town.new()
		lvl.season = season()
		lvl.build()
		town = lvl
		if old != null and old.season == town.season:
			town.adopt(old)
	else:
		lvl = Lvl.new()
		lvl.key = dk
		lvl.route_variant = runs%3 if dk in ["mahalla","bazaar"] else 0
		lvl.season = 1 if dk == "school" else season()      # во дворе урока всегда лето: тутовник там не оголяется
		lvl.build()
	if shot != "":
		print("BAKE ", Time.get_ticks_msec() - t0, " мс")
	RenderingServer.set_default_clear_color(Pix.PAL[lvl.look]["void"])
	enemies = []
	props = []
	projs = []
	floaters = []
	msgs = []
	chase_time = 0.0
	bell_done = false
	wanted = false
	wanted_t = 0.0
	Robe.fresh()
	Witness.fresh()
	Sochki.fresh()
	bahshi = null
	traps = []
	hero.key = false
	hero_drag = null
	alarm_t = 0.0
	hero.steal = null
	hero.pick = null
	var first: Vector2 = town.cell_of(dk)["start"] if big else lvl.start_pos
	for a in hero.pets:
		a["pos"] = first * TS + Vector2(-40, 10)
	if friend != null:
		friend["pos"] = first * TS + Vector2(-50, 20)
		friend["go"] = null
	if p2 != null:
		p2["pos"] = first * TS + Vector2(50, 10)
	hero.trade = null
	hero.carry = null
	hero.hide = null
	hero.ride = null
	hero.rope = null
	hero.crowd = false
	hero.pos = first * TS
	hero.face = -PI / 2.0 if dk == "registan" else 0.0
	lamps = []
	night.begin(self)
	if big:
		town.fill(self)
		streets.settle(self)
		houses.settle(self)
	else:
		_fill_place(dk)
		streets.arrive(self)
		_spawn_grocer()
	for a in hero.pets:
		if a.get("own", false):
			a["pos"] = hero.pos + Vector2(-40, 16)
	air.setup(self)
	puddles.fill()
	if big:
		town.watch("trees", air, "fruit_trees", func(t, at): return town._close(t, at, 1.2))
		town.watch("shade", air, "shade", func(r, at): return town._close(r.position, at, 1.2))
		town.watch("birds", air, "birds", func(b, at): return town._close(b.p, at, 1.2))
		folk.clear(self)
	else:
		folk.fill(self)
	if shot_tp.x > -90.0:
		hero.pos = shot_tp * TS + (town.cell_off(dk) * TS if big else Vector2.ZERO)
	_bake_light()
	if big:
		town.stream(self, 1.0)
		town.ready_now(self)
		if shot != "":
			print("CITY ", Time.get_ticks_msec() - t0, " мс")
	cam_f = hero.pos - Vector2(640, 360)
	cam = cam_f.round()
	var goal_line: String = DTEXT[dk]["goal_line"]
	if big and Places.CITY.has(dk):
		# в городе у старых мест свои слова: добычу несут домой, а не к воротам
		goal_line = String(Places.CITY[dk][0]) if dk != "palace" or _story_seen("palace") else ""
	if goal_line != "":
		_say(("Пока ты добирался, стемнело. " if dusk_walk else "") + goal_line, 6.0)
	title_t = 3.2
	if clean_shot:
		msgs = []
		title_t = 0.0


# вещи и люди одного места. В городе вызывается для каждого места со сдвигом build_off
func _fill_place(dk: String) -> void:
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
	elif dk == "school":
		school.build(self)
	elif dk == "bazaar":
		_props_bazaar()
		_enemies_bazaar()
		if town != null:
			preload("res://bazaar.gd").add(self)
		_merchants_bazaar()
	else:
		Places.fill(self, dk)
		_merchants()
	houses.wares(self, dk)
	_place_hideouts(dk)
	if town != null:
		night.fill(self, dk)
	if dk == "bazaar":
		# мебель для логова, которую можно унести: казан чайханщика и свёрнутый ковёр во дворе
		_prop("kazan", 56.8, 34.8, [], false, "furn", {"furn": "kazan", "label": "Казан чайханщика", "time": 1.6})
		_prop("kovyor_roll", 14.0, 36.6, [], false, "furn", {"furn": "kovyor", "label": "Свёрнутый ковёр", "time": 1.4})
		# животные: пёс чайханщика, кошка у прилавков, верблюд во дворе
		# уведённое и не возвращённое хозяину животное на базар не вернётся
		if not _have_beast("dog", "Чайханщик"):
			_prop("a_dog", 59.6, 34.4, [], false, "animal", {"animal": "dog", "owner": "Чайханщик", "label": "пса чайханщика", "time": 1.3})
		if not _have_beast("cat", "Медник Анвар-ака"):
			_prop("a_cat", 40.6, 23.6, [], false, "animal", {"animal": "cat", "owner": "Медник Анвар-ака", "label": "кошку медника", "time": 0.9})
		# верблюд привязан у ворот, и в люк он не пролезет: уводить только через ворота
		if not _have_beast("camel", "Караванщик"):
			_prop("a_camel", 59.8, 11.8, [], false, "animal", {"animal": "camel", "owner": "Караванщик", "label": "верблюда караванщика", "time": 2.2})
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
		lamps.append(Vector4((build_off.x + 32.0) * TS, (build_off.y + 8.6) * TS, 240.0, 0.6))
		lamps.append(Vector4((build_off.x + 32.0) * TS, (build_off.y + 40.0) * TS, 200.0, 0.45))
	elif dk == "palace":
		lamps.append(Vector4((build_off.x + 32.0) * TS, (build_off.y + 6.0) * TS, 300.0, 0.8))
		lamps.append(Vector4((build_off.x + 53.0) * TS, (build_off.y + 34.0) * TS, 240.0, 0.6))
		lamps.append(Vector4((build_off.x + 10.0) * TS, (build_off.y + 34.0) * TS, 200.0, 0.55))
		lamps.append(Vector4((build_off.x + 9.0) * TS, (build_off.y + 14.0) * TS, 140.0, 0.4))
	elif dk == "shahizinda":
		lamps.append(Vector4((build_off.x + 32.0) * TS, (build_off.y + 6.6) * TS, 230.0, 0.6))
		lamps.append(Vector4((build_off.x + 21.5) * TS, (build_off.y + 6.4) * TS, 150.0, 0.5))
		lamps.append(Vector4((build_off.x + 32.0) * TS, (build_off.y + 39.0) * TS, 260.0, 0.6))
	elif dk == "mahalla":
		lamps.append(Vector4((build_off.x + 32.5) * TS, (build_off.y + 6.4) * TS, 240.0, 0.6))
		lamps.append(Vector4((build_off.x + 48.0) * TS, (build_off.y + 9.0) * TS, 260.0, 0.7))
		lamps.append(Vector4((build_off.x + 12.5) * TS, (build_off.y + 9.0) * TS, 220.0, 0.55))
		lamps.append(Vector4((build_off.x + 6.5) * TS, (build_off.y + 38.6) * TS, 200.0, 0.45))
	elif dk == "bazaar":
		lamps.append(Vector4((build_off.x + 56.5) * TS, (build_off.y + 31.0) * TS, 260.0, 0.7))
		lamps.append(Vector4((build_off.x + 12.0) * TS, (build_off.y + 11.8) * TS, 300.0, 0.8))
		lamps.append(Vector4((build_off.x + 57.0) * TS, (build_off.y + 12.5) * TS, 260.0, 0.6))
		lamps.append(Vector4((build_off.x + 7.0) * TS, (build_off.y + 34.5) * TS, 200.0, 0.5))
	if town != null and dk in ["bazaar", "home"]:
		_spawn_grocer()
	if town != null and dk == "palace" and not _story_seen("palace"):
		# дворец закрыт, пока Зебо не откроет калитку
		_prop("palace_door", 1.4, 36.0, [[Vector2(0, -20), 30.0], [Vector2(0, -68), 30.0]], true, "npc", {"label": "Ворота дворца", "say": "Заперто изнутри. Нужен свой человек во дворце.", "time": 0.0})


# ворота пройдены: цель района становится трофеем, вор идёт в следующий район
func _next_district() -> void:
	trophies += int(GOAL_VALUE[DISTRICTS[district]])
	district += 1
	_load_district()


# продавец продуктов на базаре и в махалле: мешки с ценой, без окон
func _spawn_grocer() -> void:
	if town == null and not (lvl.key in ["bazaar", "mahalla"]):
		return
	var base: Vector2 = streets.clear_point(self, lvl.start_pos * TS + Vector2(230, -150))
	var i := 0
	for id in INGREDIENTS.keys():
		var p := _prop("sack", 0.0, 0.0, [], false, "grocery", {"good": id, "label": INGREDIENTS[id][0], "grocer": i == 0})
		p["pos"] = streets.clear_point(self,base + Vector2(i * 82, 0))
		if p.pos==lvl.start_pos: p.pos=base
		i += 1


func _grocery_slot(i: int) -> Rect2:
	return Rect2(412,215+i*47,456,41)

func _market_input(tr: Dictionary):
	if inp["throw"] or hero.pos.distance_to(tr.p.pos)>168:
		hero.trade = null
		return
	var pointer := get_viewport().get_mouse_position()
	if inp["left_click"]:
		if inp["left_double"]: return
		for i in INGREDIENTS.size():
			if _grocery_slot(i).has_point(pointer):
				tr.sel=i
				_buy_grocery({"good":INGREDIENTS.keys()[i],"pos":tr.p.pos})
				return
		hero.trade=null
	elif inp.get("trade_enter", false):
		_buy_grocery({"good":INGREDIENTS.keys()[tr.sel],"pos":tr.p.pos})

func _market_draw(c,tr: Dictionary):
	var font := ThemeDB.fallback_font
	var pointer := get_viewport().get_mouse_position()
	var paper := Color("fce8bc")
	var gold := Color("ffcb73")
	c.draw_rect(Rect2(0,0,1280,720),Color(0.04,0.06,0.1,0.52))
	c.draw_rect(Rect2(388,109,504,481),Color("172334"))
	c.draw_rect(Rect2(394,115,492,469),Color("c08c50"),false,2)
	Pix.spr(c,"rig:cook:down:breathe",Vector2(455,205),3,int(time*5)%16)
	c.draw_string(font,Vector2(511,157),"Рынок  /  Бакалейщик",0,342,24,gold)
	c.draw_string(font,Vector2(511,189),"Доступно  %d монет"%[_means()],0,342,17,paper)
	for i in INGREDIENTS.size():
		var id: String = INGREDIENTS.keys()[i]
		var item: Array = INGREDIENTS[id]
		var r := _grocery_slot(i)
		var focus := r.has_point(pointer)
		c.draw_rect(r,Color("236764") if focus else Color("27394b"))
		if i==tr.sel: c.draw_rect(r,Color("e1ac59"),false,2)
		c.draw_string(font,r.position+Vector2(15,27),item[0],0,144,18,paper)
		c.draw_string(font,r.position+Vector2(160,27),"Дома  %d"%den.have(self,id),0,100,16,Color("8dddd0"))
		c.draw_string(font,r.position+Vector2(265,27),"Купить за %d мон."%item[1],2,175,17,gold if item[1]<=_means() else Color("fc9279"))
	c.draw_string(font,Vector2(417,523),"Плов   •   рис, мясо, морковь, лук, масло",0,451,16,paper)
	c.draw_string(font,Vector2(417,548),"Самса   •   мука, мясо, лук",0,451,16,paper)
	c.draw_string(font,Vector2(417,574),"ЛКМ купить  ·  Enter ещё раз  ·  ПКМ закрыть",0,451,16,gold)

# чем вор платит на улице: монеты с собой, потом тайник. Вдвоём сундук общий, поэтому вместо него свой кошелёк
func _means() -> int:
	return hero.coins + (own_purse if net.den.on(self) else bank)


# заплатить: сперва тем, что при себе, остальное из тайника
func _pay(n: int) -> void:
	var own := mini(hero.coins, n)
	hero.coins -= own
	hero.purse_left = maxi(0, hero.purse_left - own)
	if net.den.on(self):
		own_purse -= n - own
	else:
		bank -= n - own


func _spend(price: int) -> void:
	_pay(price)

# еда на кухню; гость несёт её в логово хозяина
func _to_larder(id: String) -> void:
	larder[id] = int(larder.get(id, 0)) + 1
	if foreign:
		net.den.food(self, id)


func _buy_grocery(p: Dictionary) -> void:
	var id: String = p["good"]
	var price: int = INGREDIENTS[id][1]
	if _means() < price:
		_say("Не хватает монет.", 1.5)
		return
	_spend(price)
	_to_larder(id)
	_sfx("coin", null, -6.0)
	_float("+ %s" % INGREDIENTS[id][0], p["pos"] + Vector2(-24, -60), Color("7ee0a0"))
	_save()


const Trees := preload("res://trees.gd")

func _prop(name: String, tx: float, ty: float, cols: Array, los_block: bool = false, kind: String = "deco", extra: Dictionary = {}) -> Dictionary:
	var stands := true
	if name == "tut" and town != null:
		var spot := Trees.settle(self, Vector2(tx, ty) + build_off)
		stands = spot != Vector2.INF
		if stands:
			tx = spot.x - build_off.x
			ty = spot.y - build_off.y
	var p := {"name": name, "pos": (Vector2(tx, ty) + build_off) * TS, "cols": cols, "los": los_block, "kind": kind, "taken": false, "t": 0.0}
	p.merge(extra, true)
	if not stands:
		return p
	if cols.is_empty() and Sofra.solid(p):      # на столик с едой не наступают
		cols = Sofra.COLS.duplicate(true)
		p["cols"] = cols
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
	_prop("sack", 12.6, 36.0, [], false, "loot", {"time": 0.4, "value": 9, "label": "Мешок миндаля"})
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
			ex = {"label": st[0], "value": st[1] + net.world.luck(self, st[0]).randi() % 8, "time": 0.9}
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
			ex = {"label": st[0], "value": st[1] + net.world.luck(self, st[0]).randi() % 8, "time": 0.9}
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
	_prop("sack", 53.6, 34.8, [], false, "loot", {"time": 0.4, "value": 9, "label": "Мешок миндаля"})
	# переулок
	_prop("barrel", 30.0, 11.6, _circ(16))
	_prop("barrel", 31.1, 11.5, _circ(16))
	_prop("crate", 38.0, 14.8, _circ(20))
	_prop("barrel", 44.5, 14.7, _circ(16))
	_prop("sack", 36.0, 14.4, [], false, "loot", {"time": 0.4, "value": 9, "label": "Мешок миндаля"})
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
	e.pos = (Vector2(tx, ty) + build_off) * TS
	e.face = face
	e.base_face = face
	e.hp = int({"guard": 13, "archer": 10, "watch": 14, "hound": 5, "shield": 15}[type])
	e.wid = String({"guard": "spear", "archer": "bow", "watch": "sabre", "hound": "dagger", "shield": "mace"}[type])
	if type == "hound":
		e.armed = false
	for w in wps:
		e.wps.append((Vector2(w) + build_off) * TS)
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
	_prop("sack", 35.8, 41.9, [], false, "loot", {"time": 0.4, "value": 9, "label": "Мешок миндаля"})
	# площадь: фонари на столбах, менялы, звезда в мостовой
	for lp in [Vector2(24.0, 24.0), Vector2(40.0, 24.0), Vector2(24.0, 32.6), Vector2(40.0, 32.6)]:
		_prop("lampstand", lp.x, lp.y, [[Vector2(0, -4), 10.0]], true)
	_prop("stall", 21.5, 28.6, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "loot", {"label": "Лавка менялы", "value": 30 + net.world.luck(self, "Лавка менялы").randi() % 8, "time": 0.9})
	_prop("stall", 43.0, 28.6, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "loot", {"label": "Бухарский шёлк", "value": 26 + net.world.luck(self, "Бухарский шёлк").randi() % 8, "time": 0.9})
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
	_prop("sack", 59.6, 13.2, [], false, "loot", {"time": 0.4, "value": 9, "label": "Мешок миндаля"})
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
	_prop("sack", 8.5, 32.6, [], false, "loot", {"time": 0.4, "value": 9, "label": "Мешок миндаля"})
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
	_prop("barrel", 48.0, 22.4, _circ(16))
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
	_prop("sack", 44.4, 14.6, [], false, "loot", {"time": 0.4, "value": 9, "label": "Мешок миндаля"})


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
	{"name": "Водонос Хуршида", "style": "trader_w", "goods": ["melon", "non", "grapes", "skin"]},
]
const TRAP_SEE := 1.5


func _props_shahizinda() -> void:
	# площадь у ворот: люк в кяриз, миндаль, фонари
	_prop("hatch", 25.4, 41.4, [], false, "hatch", {"time": 0.0, "label": "Люк в кяриз"})
	_prop("sack", 37.0, 37.4, [], false, "loot", {"time": 0.4, "value": 9, "label": "Мешок миндаля"})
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
	_prop("sack", 57.6, 11.0, [], false, "loot", {"time": 0.4, "value": 6, "label": "Мешок миндаля"})
	for tr in Lvl.DISTRICTS["shahizinda"].get("traps", []):
		traps.append({"t": Vector2i(tr[0], tr[1]) + Vector2i(build_off), "seen": false, "sprung": false})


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
			_sfx("click", tc, -4.0, 0.2)
		if tr["t"] == ht and h.roll_t <= 0.0:
			if h.sneaking:
				continue
			tr["sprung"] = true
			tr["seen"] = true
			stat["traps"] = int(stat.get("traps", 0)) + 1
			_sfx("latch", tc, 2.0)
			_sfx("throw", tc, 2.0, 0.1)
			var side := Vector2(-1, 0) if lvl.is_floor(ht.x - 3, ht.y) == false else Vector2(1, 0)
			_fx_burst(h.pos + Vector2(0, -50), 6, Color("c9b48a"), 160.0, 0.3)
			_float("Дротик!", h.pos + Vector2(-30, -100), Color("ff8a6a"))
			_hurt_hero(1, h.pos + side * 60.0)
			_noise(tc, 6.0, true)


# Плита торчит из пола, в стене над ней дырки, рядом кости: опасное видно заранее и без слов
func _draw_traps(c: CanvasItem) -> void:
	if not Stage.on.is_empty() and Stage.on["id"] == "zinda":
		return      # в тихом задании плит-ловушек не показываем
	for tr in traps:
		var t: Vector2i = tr["t"]
		var tc := lvl.center_of(t)
		if not _in_view(tc, 200.0):
			continue
		for k in range(1, 7):
			if not lvl.is_floor(t.x, t.y - k):
				if k < 6:
					Pix.spr(c, "dart_holes", Vector2(tc.x, (t.y - k + 1) * TS - 18.0), 3)
				break
		if (t.x + t.y * 3) % 2 == 0 and lvl.key != "school" and lvl.is_floor(t.x + 1, t.y):
			Pix.spr(c, "bones", tc + Vector2(44, 6), 3)
		Pix.spr(c, "trap", tc + Vector2(0, 24), 3, 1 if tr["sprung"] else 0)
		if not tr["sprung"] and tc.distance_to(hero.pos) < 150.0:
			var pulse := 0.25 + 0.2 * sin(time * 5.0)
			c.draw_rect(Rect2(tc - Vector2(22, 24), Vector2(44, 44)), Color(1, 0.55, 0.3, pulse), false, 2.0)


# ---------- дворец эмира: финал ----------
# Вход через калитку гарема (её открывает кухарка Зебо). Зулмат-бек ходит по тронному залу с двумя нукерами.
# Снял перстень со спины или ударил исподтишка — личина спадает, и начинается бой в тронном зале (bosses.gd).
# Дальше сюжет ведёт tale.gd. Вдвоём играют старую сцену прощания (father.gd)
func _props_palace() -> void:
	# гарем: калитка (выход в логово), Зебо, ковры и тахта
	_prop("hatch", 5.2, 39.6, [], false, "hatch", {"time": 0.0, "label": "Калитка гарема"})
	_prop("rig:trader_w:down:idle", 9.6, 36.4, _circ(14), false, "npc", {"label": "Поговорить: кухарка Зебо", "time": 0.0,
		"say": "Зебо: «Зулмат-бек ходит по тронному залу. Нукеры смотрят в двери, а не на трон. В казне на востоке ещё и серебро.»"})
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
	_prop("sack", 41.0, 39.6, [], false, "loot", {"time": 0.4, "value": 9, "label": "Мешок миндаля"})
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
	_prop("sack", 58.6, 11.4, [], false, "loot", {"time": 0.4, "value": 6, "label": "Мешок миндаля"})


func _enemies_palace() -> void:
	if story.get("ending", "") == "" and not Bosses.beaten.has("palace") and not story.get("beast", false):
		var z := _enemy("guard", 26.0, 10.2, [Vector2(26.0, 10.2), Vector2(38.0, 10.2)])
		z.boss = "zulmat"
		z.style = "emir"
		z.nm = "Зулмат-бек"
		z.hp = 10
		z.wid = "sabre"
		_enemy("shield", 30.0, 13.6, [Vector2(30.0, 13.6)], PI / 2.0)
		_enemy("shield", 34.0, 13.6, [Vector2(34.0, 13.6)], PI / 2.0)
	# псы дворца: в саду и у казны; Зебо оставила лепёшки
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


# перстень у вора, отца больше нет. В городе история кончается тут же: что бы ни случилось по дороге, финал уже не потерять.
# Отдельный район без города (старые проверки) запоминает её до ворот
func _ring_taken() -> void:
	var city: bool = town != null or houses.on      # в зале босса town пуст: город ждёт снаружи
	hero.key = not city
	if story.get("ending", "") == "":
		pending_ending = "road"
		if city:
			story["ending"] = "road"
	if city:
		_trophy("palace")
	_say("Перстень холодный и лёгкий. Дверь открыта.", 5.0)
	_save()


# личина спала: дальше только бой
func _zulmat_wakes(e: Enemy, how: String) -> void:
	e.gone = true
	fx.smoke(e.pos, 16, Color(0.20, 0.15, 0.30, 0.9), 34.0, 60.0)
	_say(how, 5.0)
	if town == null:
		_ring_taken()
	else:
		Bosses.woke = true


# ---------- новые стражники: пёс-ищейка, щитоносец; пинок ----------
# Пёс ходит с дозором и чует вора за два с половиной шага: в бочке, в толпе, в хлопке и в темноте.
# Учуял — лает, лай слышно далеко: стража идёт смотреть. Не чует только в воде (фонтан, арык)
# и на дереве. Лепёшка (E рядом) — пёс грызёт её полминуты и молчит. Убить можно, но визжит.
# Щитоносец спереди отбивает удары и камни; со спины или после пинка (C) щит опущен.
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
	var pact: bool = night.pact(self, e) and e.state != "chase"
	var smell := not pact and _hound_smells(e)
	var see := 0.0 if pact else _vision(e)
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
			_sfx("bark", e.pos, 0.0, 0.08)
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
	h.spin = false
	h.throwing = false
	h.kick_cd = 2.2
	h.atk_t = 0.25
	h.atk_dur = 0.25
	h.atk_hit = true
	_sfx("sw_kick", null, 0.0)
	_noise(h.pos, 3.0 * _quiet_k(), true)
	net.acts.tell(self, "kick")
	fx.smear.swing(self, h, "boot", KICK_RANGE, h.face, 2.2, 1.0 if cos(h.face) >= 0.0 else -1.0, 0.18, 14.0)
	_smash_around(KICK_RANGE, 2.2)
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
	_sfx("hit_blunt", best.pos, -2.0)
	_fx_burst(best.pos + Vector2(0, -30), 6, Color(0.7, 0.6, 0.45, 0.7), 120.0, 0.3)
	if best.type == "shield":
		best.brk_t = 2.4
		_float("Щит выбит!", best.pos + Vector2(-50, -100), Color("ffe08a"))
	elif best.type == "hound":
		_float("Скулит!", best.pos + Vector2(-30, -70), Color("ffd08a"))
		Weak.boot(self, best)
	else:
		_float("Пинок!", best.pos + Vector2(-30, -100), Color("ffe08a"))
	if best.state != "chase":
		if night.pact(self, best):
			_set_chase(best)
		best.alert = 1.0
		best.last_seen = h.pos
	stat["kicks"] = int(stat.get("kicks", 0)) + 1


func _draw_hound(e: Enemy) -> void:
	var c := world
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
	Pets.hound(self, e, mod, by)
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
		_sfx("whistle", p2["pos"], 0.0)
		_float("Фьюить!", p2["pos"] + Vector2(-30, -100), Color("cfe8ff"))
	if inp2["strike"] and float(p2["cd"]) <= 0.0:
		_p2_strike()
	if inp2["use"]:
		_p2_use()


func _p2_strike() -> void:
	p2["cd"] = 0.45
	p2["strike_t"] = 0.25
	_sfx("sw_light", p2["pos"], 0.0)
	fx.smear.swing(self, p2, "dagger", 80.0, float(p2["face"]), 2.4)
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
			Hush.sink(self, e)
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
		if p["taken"] or not (p["kind"] in ["loot", "heart", "snack", "treat"]):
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
		var gain: int = runes.coins(self, 8 + randi() % 12)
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
			fx.jab(self, e, reach)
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
	_sfx("hurt", p2["pos"], 0.0)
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
		anim = "smooth_stab"
		fr = clampi(roundi((1.0 - float(p2["strike_t"]) / 0.25) * 24), 0, 24)
	elif p2["steal"] != null:
		anim = "steal"
		fr = int(float(p2["t"]) * 5.0) % 4
	elif p2["moving"]:
		anim = "prowl" if p2.sneak else "dash"
		fr = int(p2.get("gait",0))
	var stride: Vector2 = p2.get("step_dir",Vector2.ZERO) if p2.moving and anim!="die" else Vector2.ZERO
	_spr_rig("citizen2",float(p2.face),anim,fr,pp,Color.WHITE,stride,"prowl" if p2.sneak else "dash",int(p2.get("gait",0)))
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
# Псарь ночной стражи в Регистане (сам начальник — зверь в караульне, bosses.gd): обходит площадь с фонарём. Обокрасть со спины (1,6 с) —
# связка ключей: все замки Регистана открываются сразу. Убить — ключи падают рядом, но бьют в колокол.
const CHANGER_PURSE := 120
const CHANGER_SPILL := 50


func _boss_changer() -> void:
	if town != null and Bosses.beaten.get("bazaar", "") == "force":
		return      # меняла побит и уехал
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
	if town != null and Bosses.beaten.get("registan", "") == "force":
		return
	var c := _enemy("watch", 20.5, 22.0, [Vector2(20.5, 22.0), Vector2(43.5, 22.0), Vector2(43.5, 34.4), Vector2(20.5, 34.4)])
	c.boss = "captain"
	c.style = "captain"
	c.nm = "Псарь ночной стражи"
	c.hp = 6


func _boss_robbed(e: Enemy) -> void:
	var h := hero
	_sfx("coin", null, -2.0)
	_fx_coins(h.pos)
	match e.boss:
		"zulmat":
			_zulmat_wakes(e, "Перстень твой, но Зулмат-бек уже обернулся.")
		"changer":
			h.coins += CHANGER_PURSE
			_float("Кошель менялы! +%d" % CHANGER_PURSE, h.pos + Vector2(-90, -100), Color("f4d03f"))
			_say("Кошель менялы твой!", 4.0)
		"captain":
			h.keyring = true
			story["keys"] = true
			h.coins += 30
			_float("Связка ключей!", h.pos + Vector2(-70, -100), Color("f4d03f"))
			_say("Ключи стражи: замки открыты.", 5.0)


func _boss_down(e: Enemy) -> void:
	match e.boss:
		"zulmat":
			_zulmat_wakes(e, "Зулмат-бек вскочил и схватился за саблю.")
		"changer":
			if not e.robbed:
				var p := _prop("coin", 0.0, 0.0, [], false, "loot", {"label": "Рассыпанное серебро", "value": CHANGER_SPILL, "time": 0.6})
				p["pos"] = e.pos + Vector2(-20, 10)
				_say("Кошель порвался!", 4.0)
		"captain":
			if not e.robbed:
				var k := _prop("keyring", 0.0, 0.0, [], false, "keyring", {"label": "Связка ключей", "time": 0.3})
				k["pos"] = e.pos + Vector2(-24, 12)
			if not bell_done:
				_say("Псарь стражи пал!", 3.0)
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
		var pt: Vector2 = p["pos"] / TS - build_off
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


# дело вора по назначенной клавише: только что нажал
func _ja(act: String) -> bool:
	var down: bool = Opt.down(act)
	var was: bool = prev_keys.get("@" + act, false)
	prev_keys["@" + act] = down
	return down and not was


# вор сам себе хозяин: не в окне, не в разговоре и не на стройке
func _hands_free() -> bool:
	return mode == "play" and pause.open == "" and menu.page == "" and hero.trade == null and Talk.on == null and scene == null and inspect == null and not Yard.building


func _poll_input() -> void:
	if autotest:
		_bot_step()
		return
	var mv := Vector2.ZERO
	var world_arrows := not coop and hero.trade == null
	if Opt.down("left") or (Input.is_key_pressed(KEY_LEFT) and world_arrows):
		mv.x -= 1.0
	if Opt.down("right") or (Input.is_key_pressed(KEY_RIGHT) and world_arrows):
		mv.x += 1.0
	if Opt.down("up") or (Input.is_key_pressed(KEY_UP) and world_arrows):
		mv.y -= 1.0
	if Opt.down("down") or (Input.is_key_pressed(KEY_DOWN) and world_arrows):
		mv.y += 1.0
	inp["move"] = mv if demo_move.is_zero_approx() else demo_move
	inp["sneak"] = Opt.down("sneak") or demo_sneak
	for act in ["roll", "interact", "switch", "steal2", "bite", "tab", "map", "cover", "call", "build", "mask", "sochki", "sip", "kick", "cart"]:
		inp[act] = _ja(act)
	inp["wheel"] = wheel
	wheel = 0
	inp["torch"] = Opt.down("torch")
	inp["coat"] = Opt.down("coat")
	inp["build_hold"] = Opt.down("build")
	if coop:
		_poll_p2()
	inp["num"] = 0
	for nk in 9:
		if _jp(KEY_1 + nk):
			inp["num"] = nk + 1
	# в окнах мышь всегда мышь, а в городе удар и блок там, где их назначил игрок
	var lmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var click: bool = lmb and not prev_keys.get("lmb", false)
	var rclick: bool = rmb and not prev_keys.get("rmb", false)
	prev_keys["lmb"] = lmb
	prev_keys["rmb"] = rmb
	var hit := _ja("attack")
	var ward := _ja("throw")
	var free := _hands_free()
	inp["attack"] = Opt.down("attack") if free else lmb
	inp["left_click"] = hit if free else click
	inp["left_double"] = inp["left_click"] and _left_double_pending
	_left_double_pending = false
	inp["throw"] = ward if free else rclick
	inp["wall"] = Opt.down("throw") if free else rmb
	inp["aim"] = get_viewport().get_mouse_position() / zoom + cam_view if demo_aim.is_zero_approx() else demo_aim
	gorge.steer(self)


# ---------- главный цикл ----------

func _process(delta: float) -> void:
	if story_video != null:
		net.tick(self, minf(delta, 0.05))      # пока идёт кино, друг в городе не должен потерять связь
		if not story_video.tick(delta):
			_finish_movie(story_video.last_position >= story_video.duration - 0.25)
		return
	var dt := minf(delta, 0.05)
	var was_paused := live and pause.is_game_paused()
	var last_time := time
	var last_mode_time := mode_t
	net.tick(self, dt)
	if not was_paused:
		time += dt
		mode_t += dt
	_poll_input()
	ears.menus(self)
	if live and not (shot != "" and shot_wait < 900.0 and pause.open == "map") and pause.update(self, dt):
		school.looked = school.looked or pause.open == "inv"   # с открытой сумкой урок стоит, а заглянул — засчитано
		Chapter.peek(self)
		# Freeze the visual clock too; the short UI fade has its own update step.
		if not was_paused and pause.is_game_paused():
			time = last_time
			mode_t = last_mode_time
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		gorge.held = false
		world.queue_redraw()
		floor_layer.queue_redraw()
		world_top.queue_redraw()
		return
	if live:
		var aiming: bool = mode == "play" and streets.place == "street" and hero.trade == null and not hero.dead and Talk.on == null and scene == null and inspect == null      # в любом окне курсор виден: ответы жмут мышью
		gorge.held = aiming and gorge.grips(self)
		var hand := Input.MOUSE_MODE_CAPTURED if gorge.held else (Input.MOUSE_MODE_HIDDEN if aiming and focused else Input.MOUSE_MODE_VISIBLE)
		if Input.mouse_mode != hand:
			Input.mouse_mode = hand

	var key_enter := _jp(KEY_ENTER)
	inp["trade_enter"] = _jp(KEY_KP_ENTER) or key_enter
	if mode == "lair" and not Stage.on.is_empty():
		Stage.tick(self, dt)
		Tale.after(self)
	elif mode == "lair":
		_update_lair(dt, key_enter)
	elif _run_result_ready() and (key_enter or inp["interact"]):
		_enter_lair()
	if mode == "lair":
		pass
	elif mode == "play":
		dt = Glory.time(self, dt)
		var frozen := minf(hit_pause,dt)
		hit_pause -= frozen
		if Stage.on.is_empty():
			_update_play(maxf(0.00001,dt-frozen))
		else:
			Stage.tick(self, dt)
			Tale.after(self)
	else:
		hero.t += dt
		if hero.dead:
			hero.dead_t += dt
		_update_fx(dt)
		if autotest:
			_finish_autotest()
	if live and mode in ["play", "lair"] and scene == null and not hero_name.strip_edges().is_empty():
		autosave_elapsed += dt
		if autosave_elapsed >= AUTOSAVE_SECONDS - 0.000001:
			autosave_elapsed = 0.0
			_save()
	tutor.update(self, dt)
	Chapter.tick(self, dt)
	Chapter2.tick(self, dt)
	Lesson.tick(self)
	MoveLevels.tick(self)
	Guides.tick(self, dt)
	Cart.tick(self, dt)
	News.tick(self)
	_update_cam(dt)
	gorge.update(self, dt)
	_update_lights()
	ears.update(self, dt)
	_update_music(dt)
	world.queue_redraw()
	floor_layer.queue_redraw()
	puddles.refresh()
	world_top.queue_redraw()
	if shotdir != "":
		_event_shots()
	if shot != "" and time > shot_wait:
		if film > 0:
			if smash_demo and film_n in [6, 26]:
				hero.atk_cd = 0.0
				_start_attack(hero.pos + (Vector2(4, -60) if film_n == 6 else Vector2(-60, 0)))
			if spar != null:
				_spar_step()
			if fx_demo != null:
				fx_demo.film(self, film_n)
			if fx_demo == null or fx_demo.scene != "many":
				get_viewport().get_texture().get_image().save_png(shot.replace(".png", "_%03d.png" % film_n))
			film_n += 1
			if film_n < film:
				return
		get_viewport().get_texture().get_image().save_png(shot)
		print("SHOT ", shot, "  вызовов рисования: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), ", расчёт кадра: %.1f мс" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0))
		get_tree().quit()


# снимок поединка: удары по счёту кадров
var spar: Enemy
var smash_demo := false
var fx_demo = null            # tools/fx_demo.gd: постановка для съёмки эффектов
func _spar_step() -> void:
	var to := spar.pos + Vector2(0, -26)
	spar.stun = 1.0
	spar.pos = spar.pos.lerp(hero.pos + Vector2(66, 4), 0.12)
	if film_n in [2, 16, 30, 62]:
		hero.atk_cd = 0.0
		_start_attack(to)
	if film_n == 46:
		_clash((hero.pos + spar.pos) * 0.5 + Vector2(0, -40), PI)


func _sfx_build() -> void:
	for n in Sfx.NAMES:
		Sfx.takes(n)
	set_deferred("sfx_ready", true)
	for n in Mus.NAMES:
		Mus.get_stream(n)
	set_deferred("mus_ready", true)


# ---------- музыка: дутар и дойра ----------
# логово — тихие переборы, день — дорийский лад с дойрой, ночь — медленный хиджаз,
# погоня — быстрое остинато. Погоня держится ещё 3 секунды после того, как все отстали.
const MUS_VOL := {"mus_lair": -14.0, "mus_day": -13.0, "mus_night": -15.0, "mus_chase": -11.0, "mus_shz": -14.0, "mus_palace": -12.0, "mus_end": -11.0, "mus_title": -7.0}


func _music_want() -> String:
	if not music_on:
		return ""
	if scene != null and String(scene["id"]).begins_with("end_"):
		return "mus_end"
	if mode in ["title", "settings", "name", "diff"]:
		return "mus_title"
	if mode == "lair":
		return "mus_lair"
	var chasing := false
	for e: Enemy in enemies:
		if not e.dead and not _is_civ(e) and e.state == "chase" and not e.far:
			chasing = true
	if chasing:
		mus_calm = 0.0
		return "mus_chase"
	if mus_cur == "mus_chase" and mus_calm < 3.0:
		return "mus_chase"
	if town != null and Fest.by and Fest.on(self):
		return "mus_at_fest"
	if town != null and Band.by:
		return "mus_at_tea"
	if lvl != null and lvl.key == "shahizinda":
		return "mus_shz"
	if lvl != null and lvl.key == "palace":
		return "mus_palace"
	if town != null and Mus.TUNES.has(lvl.key):
		return "mus_at_" + String(lvl.key) + ("" if _is_day() else "_n")
	return "mus_day" if _is_day() else "mus_night"


# громкость дорожки; за монету чайхана играет громче
func _mus_loud(name: String) -> float:
	if name == "mus_at_tea":
		return -6.0 if Band.loud > 0.0 else -10.0
	return float(MUS_VOL.get(name, -14.0))


func _update_music(dt: float) -> void:
	mus_calm += dt
	var want := _music_want()
	mus_cur = want                  # что должно звучать по смыслу; переливы между дорожками делает ost.gd
	if mus_player != null:
		ost.update(self, want, dt)


# сыграть звук; pos — где он раздался (без места — у самого вора), vol — громче или тише обычного в дБ, pv — разброс высоты
func _sfx(name: String, pos = null, vol: float = 0.0, pv: float = 0.06) -> void:
	sfx_log[name] = int(sfx_log.get(name, 0)) + 1
	if net.swapped:
		# ход чужого вора: шумит он, а слушает свой
		var other := hero
		hero = net.me
		ears.play(self, name, pos if pos != null else other.pos, vol, pv)
		hero = other
		return
	ears.play(self, name, pos, vol, pv)


func _update_play(dt: float) -> void:
	if Tale.next != "":
		Tale.go_on(self)
		return
	title_t = maxf(0.0, title_t - dt)
	if town != null:
		town.stream(self, dt)
		_warn_closed()
	blink = maxf(0.0, blink - dt * 2.5)
	if lvl.key != "school":
		_tick_clock(net.clock_step(self, dt))
		_update_hunger(dt)
	air.update(self,dt)
	if not autotest and streets.street(self,dt):
		_update_fx(dt)
		return
	if live: arsenal.update(self,dt)
	school.update(self, dt)
	if mode != "play":
		return
	Talk.update(self, dt)
	Fest.pull(self, dt)
	if garden_day < day_n and not Stead.lot_here(self).is_empty():      # переночевал на участке: грядки растут и здесь
		var grew := _garden_sync()
		if grew != "":
			_say(grew, 5.0)
	Farm.input(self)
	Stead.input(self, dt)
	Yard.input(self, dt)
	Shop.tick(self)
	Mask.update(self)
	Sochki.input(self)
	Needs.keys(self)
	Oils.keys(self, dt)
	Oils.tick(self, dt)
	Guild.input(self, dt)
	Orchard.input(self)
	Grapple.tick(self, dt)
	_update_hero(dt)
	if not Acro.tick(self) and not Hides.tick(self) and not Lines.tick(self) and not Vaults.catch(self):
		parkour.update(self)
	torch.update(self, dt)
	Road.tick(self, dt)
	Tale.tick(self, dt)
	if not Stage.on.is_empty():
		return
	Power.tick(self, dt)
	Doves.tick(self, dt)
	Orchard.tick(self, dt)
	Herd.tick(self, dt)
	Korvon.tick(self, dt)
	Goals.tick(self)
	Yard.Market.lead(self)
	Talents.tick(self)
	Skills.tick(self, dt)
	if not enemies.is_empty():      # по одному за кадр: кто рядом, тому заранее готовим фигурку
		var next: Enemy = enemies[Engine.get_process_frames() % enemies.size()]
		if not next.dead and next.pos.distance_squared_to(hero.pos) < 1440000.0:
			Pix.Hero3D.warm(next.style if next.style != "" else next.type, ["stride", "breathe"])
	Sight.begin(self)
	for e: Enemy in enemies:
		var step := dt
		if _drowsy(e):
			e.owed += dt
			if (Engine.get_process_frames() + e.get_instance_id() / 64) % 4 != 0:
				continue
		if e.owed > 0.0:
			step = maxf(dt, e.owed)
			e.owed = 0.0
		var start := e.pos
		net.men.run(self, e, step)
		e.step_dir = e.pos-start
		e.paced += e.step_dir
		Stroll.check(self, e, step)
		if e.moving:
			e.gait = fposmod(e.gait+e.step_dir.length()/(6.0 if e.state in ["chase","grab","flee"] else 5.0),12.0)
	Sight.end()
	if town != null:
		Places.update(self, dt)
		Strangers.update(self, dt)
		Ropes.update(self, dt)
		Band.update(self, dt)
		Fest.update(self, dt)
		night.update(self, dt)
		Prowl.update(self, dt)
		Shop.street(self, dt)
		Works.update(self, dt)
		Guild.street(self, dt)
		Bosses.watch(self)
	elif lvl.key == "deep":
		deep.update(self, dt)
	elif houses.on:
		houses.update(self, dt)
	if homeward and not houses.on:
		homeward = false
		go_home(true)
		return
	Stroll.feet(self, dt)
	_update_projs(dt)
	for s in strikes:
		s["t"] -= dt
	strikes = strikes.filter(func(s): return s["t"] > 0.0)
	_update_fx(dt)
	# колокол: если долго гоняют, приходит подкрепление
	var chasing := false
	for e: Enemy in enemies:
		if not e.dead and e.state == "chase" and not e.gang and not e.far:
			chasing = true
	if chasing:
		chase_time += dt
	elif chase_time > 0.0:
		chase_time = maxf(0.0, chase_time - dt * 0.5)
	if chase_time > 9.0 and not bell_done:
		_ring_bell()
	Witness.update(self, dt)
	# когда стража перестала искать, вор снова просто прохожий
	if wanted:
		var hunting := false
		for e: Enemy in enemies:
			if not e.dead and not _is_civ(e) and not e.gang and not e.far and e.state in ["chase", "search"]:
				hunting = true
		if hunting or houses.on and houses.sought():
			wanted_t = 12.0
		else:
			wanted_t -= dt
			if wanted_t <= 0.0:
				wanted = false
				_say("Шум улёгся. Ты снова просто прохожий.", 3.0)


# днём в чужие комнаты и дворы нельзя: увидят — поднимут тревогу. Переодетому стражником можно
func _trespass() -> bool:
	if houses.on:
		return houses.private(self)
	if town == null or _wearing("uniform") and not hero.burned:
		return false
	var t := lvl.tile_of(hero.pos)
	return town.closed.has(lvl.room_name_at(t.x, t.y))


func _warn_closed() -> void:
	var here := _is_day() and _trespass()
	if here and not trespass_was:
		_float("Чужим сюда нельзя", hero.pos + Vector2(-80, -110), Color("ffd08a"))
	trespass_was = here


# вор вошёл в новое место города
func enter_place(first: bool) -> void:
	var id: String = lvl.key
	streets.swap(self)
	folk.travel(self)
	var shut: bool = not Road.open(self, id)
	if not (id in places_seen) and not shut:
		places_seen.append(id)
	if not first and not town.shown.has(id):
		title_t = 3.0
		if DTEXT[id]["goal_line"] != "" and not shut and not (id == "palace" and not _story_seen("palace")):
			_say(DTEXT[id]["goal_line"] if Places.NAMES.has(id) else String(Places.CITY[id][0]), 6.0)
	town.shown[id] = true


# цель места взята: она идёт в трофеи и сдаётся дома вместе с добычей
func _trophy(id: String) -> void:
	museum.got.append(id)
	trophies += int(GOAL_VALUE[id])
	(town if town != null else houses.run["town"]).gone[id] = true
	_say(DTEXT[id]["got"] if Places.NAMES.has(id) else String(Places.CITY[id][1]), 5.0)
	if id == "palace":      # над отцом монеты не звенят
		Dwellers.tell(self, "Слыхал? Эмира больше нет, трон стоит пустой.")
		return
	Dwellers.tell(self, "Слыхал? Из места «%s» вынесли главную ценность. Стража рвёт на себе усы." % DTEXT[id]["name"])
	_float("%s +%d" % [DTEXT[id]["got_float"], int(GOAL_VALUE[id])], hero.pos + Vector2(-60, -90), Color("f4d03f"))


# вор вернулся домой: своей дверью или подземным ходом
func go_home(tunnel := false) -> void:
	for e: Enemy in enemies:
		if not tunnel and not e.dead and e.state == "chase" and not e.far and e.pos.distance_to(hero.pos) < 700.0:
			_say("Погоня! Нельзя вести их к своей двери.", 3.0)
			return
	var empty: bool = pending_ending == "" and not _can_use_hatch()
	museum.keep(self)
	if Shop.take_bag(self) == 0 and pause.Coffer.keep(self, Yard.Burrow.lot) > 0:
		scribe_news = (scribe_news + " " if scribe_news != "" else "") + "Добыча легла в сундук логова."
	Yard.Market.home(self)
	var total := hero.coins
	if pending_ending != "" and story.get("ending", "") == "":
		story["ending"] = pending_ending
	pending_ending = ""
	var bonus := 0 if ever_chase else int(maxi(0, total - hero.purse0) * 0.3)
	total += int(streets.finish(self))
	_bank_loot(total + bonus + trophies, not empty)
	town.finish_work()
	if empty:
		# зашёл домой пустым: это не выход на дело
		_enter_lair()
		return
	win_info = {"coins": total, "bonus": bonus, "key": trophies, "goal": 0, "district": lvl.key, "bank": bank, "escaped": tunnel, "city": true}
	mode = "win"
	mode_t = 0.0
	_sfx("hatch", null, -3.0)


func _ring_bell() -> void:
	bell_done = true
	_sfx("bell", null, -2.0, 0.0)
	bell_flash = 1.0
	stat["bell"] += 1
	_say("Колокол! Вся стража бежит к тебе.", 4.0)
	shake = 0.5
	for e: Enemy in enemies:
		if not e.dead and e.state != "chase" and not _is_civ(e) and not e.gang:
			Witness.learn(self, e)
			e.state = "search"
			e.last_seen = hero.pos
			e.alert = 1.0
			e.look_t = 4.0
			e.path_goal = Vector2i(-1, -1)
	for k in 2:
		var post: Vector2 = lvl.bell_pos + Vector2(0, k * 0.9)
		if _blocked(post * TS, 13.0) and not _blocked((lvl.bell_pos - Vector2(0, 0.9 * k + 0.4)) * TS, 13.0):
			post = lvl.bell_pos - Vector2(0, 0.9 * k + 0.4)      # порог дома: за спиной первого уже стена
		var ne := _enemy("guard", post.x, post.y, [])
		ne.state = "chase"
		ne.alert = 1.0
		ne.last_seen = hero.pos


func _say(text: String, t: float = 3.0) -> void:
	if net.swapped:
		return       # это сказали бы другу
	msgs.append({"text": Opt.say(text), "t": t})
	if msgs.size() > 4:
		msgs.pop_front()


func _float(text: String, pos: Vector2, col: Color = Color.WHITE) -> void:
	if mode == "lair":
		den.pop(text, pos + Vector2(60, 0))
		return
	var wide := text.length() * 10.0
	for pass_n in 5:      # слова и цифры не налезают друг на друга: длинное название приёма занимает всю свою длину
		var free := true
		for fl in floaters:
			if (absf(fl["pos"].x - pos.x) < 100.0 or pos.x < fl["pos"].x + String(fl["text"]).length() * 10.0 and fl["pos"].x < pos.x + wide) and absf(fl["pos"].y - pos.y) < 23.0:
				pos.y = fl["pos"].y - 23.0
				free = false
		if free:
			break
	floaters.append({"text": Opt.say(text), "pos": pos, "t": 1.1, "col": col})


func _impact(seconds:float):
	if live: hit_pause=maxf(hit_pause,seconds)


func _scar(pos:Vector2,axis:=Vector2.ZERO):
	if scars.size()>=24: scars.pop_front()
	scars.append({"pos":pos,"axis":axis,"t":1.1 if axis==Vector2.ZERO else 4.0})


func _ground_cracks(c):
	for mark in scars:
		if mark.axis!=Vector2.ZERO: continue
		var ink := Color("392931",minf(mark.t*2,0.82))
		for j in 6:
			var ray := Vector2.from_angle(j*1.047+0.21)*Vector2(1,0.56)
			var p:Vector2=mark.pos+ray*4
			for i in 3:
				var q:=p+ray*(7+j%3)+ray.orthogonal()*(3 if (i+j)%2 else -3)
				c.draw_line(p,q,ink,3-i*0.8)
				p=q


func _update_fx(dt: float) -> void:
	for i in range(scars.size()-1,-1,-1):
		scars[i].t-=dt
		if scars[i].t<=0: scars.remove_at(i)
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
	juice.step(dt, _open_at)
	fx.step(self, dt)
	if mode == "play":
		Sight.again(self)
		folk.step(dt)
		Sight.end()
	for f in flashes:
		f["t"] -= dt
	flashes = flashes.filter(func(f): return f["t"] > 0.0)


func _open_at(p: Vector2) -> bool:
	return lvl.is_floor(int(p.x / TS), int(p.y / TS))


# облачко частиц: пыль, брызги, искры
func _fx_burst(pos: Vector2, n: int, col: Color, speed: float, life: float) -> void:
	if fx_parts.size() > 260:
		return
	for k in Opt.few(n):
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
	juice.draw_low(c, _in_view)
	fx.draw_low(self, c)
	torch.draw_world(self, c)
	for p in fx_parts:
		var a: float = clampf(float(p["t"]) / float(p["life"]), 0.0, 1.0)
		var col: Color = p["col"]
		var sz: float = p["size"]
		var r := Rect2(roundf(p["pos"].x - sz / 2.0), roundf(p["pos"].y - sz / 2.0), sz, sz)
		if sz >= 8.0:
			c.draw_rect(r.grow(1.0), Color(0.1, 0.06, 0.02, 0.6 * a))
		c.draw_rect(r, Color(col.r, col.g, col.b, col.a * a))


# мягкое приближение: тихое снятие, кража, вход в район. На прицел и свет не влияет: они знают о масштабе
var zoom := 1.0
var zoom_shot := 1.0
var cam_view := Vector2.ZERO     # левый верхний угол кадра с учётом масштаба
var zoom_hit := 0.0              # сколько ещё держать крупный план
func _zoom_step(dt: float) -> void:
	zoom_hit = maxf(0.0, zoom_hit - dt)
	var want := zoom_shot
	if mode == "play" and not hero.dead and not autotest and not scn and Opt.v["zoom"]:
		if Bosses.Hound.held(Bosses):
			want = 1.55      # в зубах у зверя: крупно
		elif zoom_hit > 0.0:
			want = 1.12
		elif not Glory.close(self).is_empty():
			want = Glory.close(self)[1]
		elif hero.steal != null or hero.pick != null:
			want = 1.06
		elif title_t > 1.2:
			want = 1.09
	zoom = lerpf(zoom, want, 1.0 - exp(-dt * (9.0 if zoom_hit > 0.0 else 3.2)))
	if absf(zoom - want) < 0.002:
		zoom = want
	# середина приближения — вор
	var eye := hero.pos + Vector2(0, -30) - cam
	if not Glory.close(self).is_empty():
		eye = Glory.close(self)[0] - cam
	eye = Vector2(clampf(eye.x, 0.0, 1280.0), clampf(eye.y, 0.0, 720.0))
	cam_view = cam + eye * (1.0 - 1.0 / zoom)


func _update_cam(dt: float) -> void:
	if mode == "lair" and not Stage.on.is_empty():
		Stage.camera(self)
		return
	if mode == "lair":
		cam = Vector2.ZERO
		cam_f = cam
		var view: Vector2 = Vector2.ZERO if jail != null else den.cam(self)
		zoom = 1.0 if jail != null else Lounge.step(self, dt, view)      # сел на диван: кадр ближе
		world.position = Vector2.ZERO if jail != null else -(view + Lounge.shift) * zoom
		floor_layer.position = world.position
		if zoom > 1.0:
			world_top.position = world.position
			puddles.node.position = world.position
		cam_view = cam
		for n: Node2D in [world, world_top, floor_layer, puddles.node]:
			n.scale = Vector2(zoom, zoom)
		return
	if not Stage.on.is_empty():
		Stage.camera(self)
		return
	var focus: Vector2 = Grapple.eye(hero) if Grapple.on(hero) else Acro.eye(hero)
	if p2 != null and not hero.dead and not _p2_afk():
		focus = (hero.pos + p2["pos"]) * 0.5
	if lvl.key == "deep":
		focus = deep.Foes.Ajdaha.eye(self, focus)      # длинный змей помещается в кадр
		focus = deep.Foes.Nigora.eye(self, focus)
	var target := focus - Vector2(640, 380) + Look.camera(self, dt)
	target.x = clampf(target.x, 0.0, lvl.W * TS - 1280.0)
	target.y = clampf(target.y, 0.0, lvl.H * TS - 720.0)
	cam_f = cam_f.lerp(target, 1.0-exp(-7.5*dt))
	cam = cam_f.round()
	_zoom_step(dt)
	world.position = -cam_view * zoom + ((Vector2(randf() - 0.5, randf() - 0.5) * shake * 14.0 + juice.kick) * float(Opt.v["shake"])).round()
	world_top.position = world.position
	floor_layer.position = world.position
	puddles.node.position = world.position
	for n: Node2D in [world, world_top, floor_layer, puddles.node]:
		n.scale = Vector2(zoom, zoom)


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
	if r <= Sight.R and Sight.ready(self):
		return Sight.pen(p, r)
	var worst := 0.0
	for pr in props:
		for c in pr["cols"]:
			var cp: Vector2 = pr["pos"] + c[0]
			var pen: float = r + float(c[1]) - p.distance_to(cp)
			if pen > worst:
				worst = pen
	return worst


# стена не пускает. Кого уже вдавило в угол (рывок, толчок), того выпускает: шаг наружу всегда можно
func _walled(from: Vector2, to: Vector2, r: float) -> bool:
	if not _blocked(to, r):
		return false
	if not _blocked(from, r):
		return true
	return to == from or _wall_pen(to, r) > _wall_pen(from, r) - 0.001


# ни вверх, ни вниз, ни вбок не шагнуть
func _wedged(p: Vector2, r: float, step: float) -> bool:
	var pen := _prop_pen(p, r) + 0.001
	for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		if not _walled(p, p + v * step, r) and _prop_pen(p + v * step, r) <= pen:
			return false
	return true


# насколько круг вошёл в стены вокруг
func _wall_pen(p: Vector2, r: float) -> float:
	var sum := 0.0
	for ty in range(floori((p.y - r) / TS), floori((p.y + r) / TS) + 1):
		for tx in range(floori((p.x - r) / TS), floori((p.x + r) / TS) + 1):
			if not lvl.is_floor(tx, ty):
				sum += minf(minf(p.x + r - tx * TS, (tx + 1) * TS - p.x + r), minf(p.y + r - ty * TS, (ty + 1) * TS - p.y + r))
	return sum


# движение по осям: шаг принимается, только если не упирается в стену
# и не вдавливается глубже в предмет (никаких выталкиваний и рывков)
func _slide(p: Vector2, d: Vector2, r: float) -> Vector2:
	var base_pen := _prop_pen(p, r)
	var np := p + Vector2(d.x, 0.0)
	var pen1 := _prop_pen(np, r)
	var edge := not parkour.tiles.is_empty() and not parkour.at(p)      # край провала держит
	if _walled(p, np, r) or pen1 > base_pen + 0.001 or edge and parkour.at(np):
		np.x = p.x
		pen1 = base_pen
	var np2 := np + Vector2(0.0, d.y)
	if _walled(np, np2, r) or _prop_pen(np2, r) > pen1 + 0.001 or edge and parkour.at(np2):
		np2.y = np.y
	if np2 == p and d.length_squared() > 0.01 and _wedged(p, r, d.length()):
		# зажат между прилавками со всех сторон: наискось проход есть, им и вошёл
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var q := p + d.rotated(turn) * (1.0 if turn == 0.0 else 0.6)
			if not _walled(p, q, r) and _prop_pen(q, r) <= base_pen + 0.001 and not (edge and parkour.at(q)):
				return q
	return np2


func _los(a: Vector2, b: Vector2) -> bool:
	if not lvl.los(a, b):
		return false
	var d := b - a
	var dist := d.length()
	if dist < 1.0:
		return true
	if Sight.ready(self):
		return Sight.clear(a, b)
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
		if e.type == "watch" and not e.dead and not e.job.get("dark", false):
			var d3 := ((p - _lantern_pos(e)) * Vector2(1.0, 1.3)).length()
			var t3 := clampf(1.0 - d3 / 230.0, 0.0, 1.0)
			l += t3 * t3 * 0.9
	l += torch.light_at(self, p) + net.light_at(self, p) + Oils.light_at(self, p)
	var sun := _sun_here()
	if sun > 0.0:
		# днём светло: тень только в переулке, а в хранилище полумрак; на рассвете и закате светлеет и темнеет
		var tt := lvl.tile_of(p)
		var rn := lvl.room_name_at(tt.x, tt.y)
		var direct := float({"vault":0.3,"alley":0.6,"s_dark":0.0,"s_shop":0.45,"s_cellar":0.45,"s_exam":0.0}.get(rn,0.85))*sun
		if air.outside(self,p):
			l *= 1.0-0.64*sun
			direct *= air.daylight(p)
		l = maxf(l,direct)
	return clampf(l + 0.08 + (Skies.flash() * 0.8 if air.outside(self, p) else 0.0), 0.0, 1.0)


# ---------- шум ----------

func _noise(pos: Vector2, radius_tiles: float, source_hero: bool = false) -> void:
	if source_hero:
		radius_tiles *= Skies.hush(self)      # под гром не слышно
		noise_vis = maxf(noise_vis, clampf(radius_tiles / 6.0, 0.0, 1.0))
	net.men.heard(self, pos, radius_tiles)
	houses.hear(self, pos, radius_tiles)
	var r := radius_tiles * TS * (Band.hush(self, pos) if source_hero and town != null else 1.0)      # у чайханы шаги тонут в музыке
	for e: Enemy in enemies:
		if e.dead or e.stun > 0.0 or _is_civ(e) or net.men.is_puppet(e):
			continue
		if e.job.has("fool"):
			Fool.hear(self, e, pos, r, source_hero)
			continue
		if e.job.has("hear"):
			e.job["hear"].call(self, e, pos, r)      # груда голема (golem.gd)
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
		var own: String = Svoe.of(hero.weapon)      # собрал сам: части меняют удар
		return Svoe.def(self, hero.weapon["id"], own) if own != "" and Svoe.fits(self, hero.weapon["id"]) else WEAPONS[hero.weapon["id"]]
	return WEAPONS[KITS[kit]["wid"]]


# ---------- бой: своё оружие, тихие убийства, тела ----------
# Нож: быстрый, третий удар сильнее, со спины убивает тихо даже вполоборота.
# Праща: камень летит далеко, оглушает на 1,6 с, о стену стучит — стража идёт на стук (отвлечь).
# Сабля: широкий взмах, третий удар — круговой, бьёт всех вокруг и отбрасывает. Убийство со спины громче.
# Тело стражника видят другие: тревога. Тело можно утащить (F) в темноту или к укрытию — там не найдут.
const KITS := {
	"halberd": {"name":"Алебарда","wid":"halberd","cost":360,"desc":"Широкий взмах. Край лезвия отбрасывает врагов."},
	"scatter": {"name":"Мушкетон","wid":"scatter","cost":310,"desc":"Три дробины веером. Эффективен вблизи."},
	"crossbow": {"name":"Арбалет","wid":"crossbow","cost":390,"desc":"Болт пробивает две цели. Щит останавливает его."},
	"warhammer": {"name":"Боевой молот","wid":"warhammer","cost":320,"desc":"Пробивает щит и оглушает. Медленный замах."},
	"sickle": {"name":"Боевой серп","wid":"sickle","cost":210,"desc":"Подтягивает врага с края взмаха. Не цепляет щит."},
	"matchlock": {"name":"Фитильное ружьё","wid":"matchlock","cost":350,"desc":"Громкий выстрел. Перезарядка 2,4 с."},
	"shamshir": {"name":"Шамшир","wid":"shamshir","cost":280,"desc":"Кончик клинка наносит двойной урон."},
	"my_pchak": {"name": "Чустский пчак", "wid": "my_pchak", "cost": 0, "forged": true, "desc": "Своя работа. Второй укол следом, почти без шума."},
	"my_axe": {"name": "Ойболта", "wid": "my_axe", "cost": 0, "forged": true, "desc": "Своя работа. Сбивает щиты и отбрасывает."},
	"my_mace": {"name": "Шашпар", "wid": "my_mace", "cost": 0, "forged": true, "desc": "Своя работа. Дробит кости и щиты, оглушает."},
	"my_spear": {"name": "Найза", "wid": "my_spear", "cost": 0, "forged": true, "desc": "Своя работа. Длинное копьё, отталкивает врага."},
	"bulat": {"name": "Булатная сабля", "wid": "bulat", "cost": 0, "forged": true, "desc": "Своя работа. Режет щиты."},
	"fist": {"name": "Кулаки", "wid": "fist", "cost": 0, "bare": true, "desc": "Пращи больше нет. Сделай себе оружие на наковальне."},
	"sling": {"name": "Праща", "wid": "sling", "cost": 0, "desc": "Держи кнопку — раскрути, отпусти — кинь: камень оглушает. Вплотную со спины — тихо."},
	# новое (24.12): стойка у западной стены логова (den.gd, "rack")
	"whip": {"name": "Кнут", "wid": "whip", "cost": 220, "rack": true, "desc": "Выбивает оружие из рук, стягивает товар с прилавка."},
	"flail": {"name": "Цеп", "wid": "flail", "cost": 300, "rack": true, "desc": "Бьёт поверх щита. Держи: крутится всё шире."},
	"twin": {"name": "Парные кинжалы", "wid": "twin", "cost": 260, "rack": true, "desc": "Каждый удар подряд быстрее. Промах сбивает серию."},
	"kard": {"name": "Кард", "wid": "kard", "cost": 190, "rack": true, "desc": "Укол проходит сквозь щит и доспех."},
	"kisten": {"name": "Кистень", "wid": "kisten", "cost": 250, "rack": true, "desc": "Гиря на цепи достаёт из-за угла и за щитом."},
	"staff": {"name": "Посох дервиша", "wid": "staff", "cost": 140, "rack": true, "desc": "Третий удар подсекает. Держи: отбивает стрелы."},
	"chekan": {"name": "Чекан", "wid": "chekan", "cost": 280, "rack": true, "desc": "Клювом срывает щит, потом бьёт."},
	"claws": {"name": "Тигриные когти", "wid": "claws", "cost": 330, "rack": true, "desc": "Без звука. Из темноты бьют вдвое."},
	"zulfikar": {"name": "Зульфикар", "wid": "zulfikar", "cost": 420, "rack": true, "desc": "Большой меч с двумя остриями. Медленный, сносит всех."},
	"chakra": {"name": "Чакра", "wid": "chakra", "cost": 340, "rack": true, "desc": "Кольцо скачет от стен и возвращается в руку."},
	"throwing": {"name": "Метательные ножи", "wid": "throwing", "cost": 240, "rack": true, "desc": "Тихо и издали. Врасплох бьют вдвое."},
	"fire_pot": {"name": "Огненный горшок", "wid": "fire_pot", "cost": 320, "rack": true, "desc": "Разбивается, и пол горит."},
	"blowpipe": {"name": "Духовая трубка", "wid": "blowpipe", "cost": 280, "rack": true, "desc": "Без звука. Стражник засыпает."},
	"war_fan": {"name": "Боевые веера", "wid": "war_fan", "cost": 330, "rack": true, "desc": "Быстрые. Отбивают стрелы."},
	"knife": {"name": "Нож", "wid": "dagger", "cost": 120, "desc": "Быстрый, третий удар — выпад. Со спины убивает тихо."},
	"sabre": {"name": "Сабля", "wid": "kit_sabre", "cost": 240, "desc": "Широкий взмах по 2 урона, третий удар — круговой по всем вокруг. Шумная, со спины убивает громко."},
	# древние находки: relics.gd. На стойке видны, только когда найдены
	"akinak": {"name": "Акинак", "wid": "akinak", "cost": 0, "forged": true, "relic": true, "desc": "Быстрые уколы. Третий проходит сквозь щит и доспех."},
	"orlat": {"name": "Меч Орлата", "wid": "orlat", "cost": 0, "forged": true, "relic": true, "desc": "Двуручный. Держи: выпад сквозь весь строй."},
	"mahayra": {"name": "Махайра", "wid": "mahayra", "cost": 0, "forged": true, "relic": true, "desc": "Рубит сверху и выбивает оружие из рук."},
	"gurz": {"name": "Бычий гурз", "wid": "gurz", "cost": 0, "forged": true, "relic": true, "desc": "Медленный. Третий удар поддевает рогами."},
	"baktra": {"name": "Топор Бактрии", "wid": "baktra", "cost": 0, "forged": true, "relic": true, "desc": "Бьёт лезвием, потом обухом. Срывает щит."},
}
const KIT_ORDER := ["sling", "knife", "sabre", "shamshir", "matchlock", "sickle", "warhammer", "crossbow", "halberd", "scatter", "my_pchak", "my_axe", "bulat", "my_mace", "my_spear", "whip", "flail", "twin", "kard", "kisten", "staff", "chekan", "claws", "zulfikar", "chakra", "throwing", "fire_pot", "blowpipe", "war_fan", "akinak", "orlat", "mahayra", "gurz", "baktra"]


var arms_sel := 0


# вкладка «Оружие»: купить или взять с собой нож, пращу или саблю
func _arms_act(i: int) -> bool:
	var id: String = KIT_ORDER[i]
	if id == "sling" and Crew.gone(self):
		_lair_say("Пращи больше нет: зверь разгрыз. Такую уже не сплести.")
		return false
	if KITS[id].has("forged") and not id in kits_own:
		return false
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
	Mettle.mend(KITS[id]["wid"])
	kit = id
	_sfx("good", null, 0.0)
	_save()
	_lair_say("Купил: %s. Берёшь её на дело." % KITS[id]["name"].to_lower())
	return true


func _behind_angle() -> float:
	return 1.6 if _weapon_def()["spr"] == "dagger" and not _stolen_active() and not _blade_active() else 1.2


# можно убрать тихо: стражник не в погоне, не насторожен, вор у него за спиной и достаёт
func _can_takedown(e: Enemy) -> bool:
	if e.dead or _is_civ(e) or e.state == "chase" or e.alert >= 0.95 or hero.dead or e.job.has("bossy"):
		return false
	var w := _weapon_def()
	if w["kind"] != "melee" or Feats.long_arm(self):
		return false
	var to: Vector2 = e.pos - hero.pos
	if to.length() > float(w["range"]) + 14.0:
		return false
	return _angle_diff(e.face, to.angle()) < _behind_angle()


# стражник видит тело товарища: тревога, все вокруг настораживаются
func _check_bodies(e: Enemy) -> void:
	if e.type == "merchant" or e.type == "citizen" or e.state == "chase":
		return
	for b: Enemy in (Sight.fallen if Sight.on else enemies):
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
		if e.dead and not e.body_hidden and e.pos.distance_to(h.pos) < 70.0:
			hero_drag = e
			e.body_seen = false
			_float("Тащишь тело", h.pos + Vector2(-40, -100), Color("cfe8ff"))
			return true
	return false


func _body_near() -> bool:
	for e: Enemy in enemies:
		if e.dead and not e.body_hidden and e.pos.distance_to(hero.pos) < 70.0:
			return true
	return false


func _hiding_place(p: Vector2) -> bool:
	if _light_at(p) < 0.3:
		return true
	for q in props:
		if q["kind"] == "hide" and q["pos"].distance_to(p) < 80.0:
			return true
	var t := lvl.tile_of(p)
	return lvl.room_name_at(t.x, t.y) in ["fields", "vl_field"]


func _update_drag() -> void:
	if hero_drag == null:
		return
	var b: Enemy = hero_drag
	if hero.dead or hero.hide != null:
		hero_drag = null
		return
	Hush.haul(self, b)


func _update_hero(dt: float) -> void:
	var h := hero
	if h.dead:
		h.dead_t += dt
		Hush.mind(self, dt)
		return
	h.t += dt
	Hush.mind(self, dt)
	h.inv_t = maxf(0.0, h.inv_t - dt)
	h.armor_cd = maxf(0,h.armor_cd-dt)
	Suits.tick(self, dt)
	Dress.Plain.tick(self)
	Robe.tick(self, dt)
	Sochki.tick(self, dt)
	h.roll_cd = maxf(0.0, h.roll_cd - dt)
	h.atk_cd = maxf(0.0, h.atk_cd - dt)
	h.flash = maxf(0.0, h.flash - dt)
	h.numb_t = maxf(0.0, h.numb_t - dt)
	h.td_t = maxf(0.0, h.td_t - dt)
	h.hurt_t = maxf(0.0, h.hurt_t - dt)
	h.eat_t = maxf(0.0, h.eat_t - dt)
	h.after_t = maxf(0.0, h.after_t - dt)
	Leaps.tick(self, dt)
	Feats.tick(self, dt)
	Javelin.tick(self, dt)
	NewArms.tick(self, dt)
	Combos.tick(h, dt)
	Ward.cool(self, dt)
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
	if h.ride != null and not GolemRide.on(h):
		Pets.heal(self, dt)
		Tricks.ride(self, dt)
		return
	if h.faint_t > 0.0:
		h.moving = false
		h.crowd = false
		return
	if Moves.on(self):      # идёт приём: вором и стражником водит расписание
		Moves.mind(self, dt)
		return
	if h.cover_t > 0.0:
		h.moving = false
		h.crowd = false
		_update_cover(dt)
		return
	var mv: Vector2 = inp["move"]
	h.sneaking = bool(inp["sneak"])
	h.moving = false
	var rooted := h.steal != null or h.pick != null or h.trade != null or Talk.on != null
	if h.kb.length() > 5.0:
		h.pos = _slide(h.pos, h.kb * dt, HERO_R)
		h.kb *= maxf(0.0, 1.0 - dt * 9.0)
	if h.roll_t > 0.0 or h.after_t > 0.0 and not rooted:
		Leaps.again(self)
	if h.ride != null:
		GolemRide.tick(self, dt)
	elif h.roll_t > 0.0:
		if Leaps.mine(h):
			Leaps.advance(self, dt)
		else:
			_advance_dodge(dt)
			if h.roll_t <= 0.0:
				h.after_t = 0.16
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
			speed = 105.0 * (1.0 + 0.15 * _up("creep"))
		speed *= runes.speed(self)
		if h.numb_t > 0.0:
			speed *= 0.45
		if _starving():
			speed *= 0.75
		if h.sick_t > 0.0:
			speed *= 0.8
		if _wearing("chapan"):
			speed *= 0.93
		speed *= Skies.pace(self) * Frost.pace(self) * Suits.val(self, "speed", 1.0) * Dishes.pace() * (1.0 + 0.05 * _up("speed"))
		if Needs.parched() and not _starving():
			speed *= 0.8
		speed *= Guild.drag(self) * Feats.drag(self) * Ward.drag(self)
		if hero_drag != null:
			speed *= 0.55
		var in_arik := lvl.in_arik(h.pos) and not Kishlak.dry_now
		if in_arik:
			speed *= 0.8
		speed *= Siab.pace(self) * deep.Foes.Depths.pace(self) * Oils.pace()
		if h.atk_t > 0.0:
			speed *= 0.45
		if h.kick_t > 0.0:
			speed *= 0.2       # стоит на одной ноге: иначе едет по земле без шагов
		speed *= Scandal.drag()
		# торговец вцепился в вора и тянет товар к себе
		for e: Enemy in enemies:
			if e.type == "merchant" and not e.dead and e.state == "grab" and e.tug > 0.0:
				speed *= 0.45
				break
		if mv.length() > 0.1:
			var v := mv.normalized() * speed
			var old_pos := h.pos
			h.pos = preload("res://glide.gd").hero(self, h.pos, v*dt, HERO_R)      # упёрся краем: обходит сам
			h.step_dir = h.pos-old_pos
			h.gait = fposmod(h.gait+h.step_dir.length()/(4.0 if h.sneaking else 5.0),12.0)
			h.moving = not h.step_dir.is_zero_approx()
			Look.step(self, v, dt)
			h.step_t -= dt
			if h.step_t <= 0.0 and h.moving:
				h.step_t = 0.4 if not h.sneaking else 0.5
				# в арыке каждый шаг плещет, даже крадучись
				air.trail(self,h.pos)
				_noise(h.pos, air.steps(self,h.pos) * (0.9 if h.sneaking else 3.4) * _quiet_k() * Suits.val(self, "noise", 1.0) * (2.2 if in_arik else 1.0), true)
				if in_arik:
					_sfx("splash", null, -4.0 if h.sneaking else 0.0, 0.1)
					_fx_burst(h.pos + Vector2(0, -4), 6, Color("9ad0ec"), 90.0, 0.4)
				else:
					ears.hero_step(self)
					if not h.sneaking:
						juice.dust(h.pos + Vector2(0, -2), 1, -(inp["move"] as Vector2), 0.6, _dust_col(h.pos))
				if in_arik and int(h.t * 2.0) % 3 == 0:
					_float("плюх", h.pos + Vector2(-16, -70), Color("9ad0ec"))
		Look.tick(self, dt)
		Ward.tick(self, dt)
		_actions(dt)
	_update_crowd()
	_update_traps()
	h.kick_t = maxf(0.0, h.kick_t - dt)
	h.kick_cd = maxf(0.0, h.kick_cd - dt)
	_update_pets(dt)
	_update_friend(dt)
	var prev: Vector2 = p2.pos if p2!=null else Vector2.ZERO
	_update_p2(dt)
	if p2!=null and p2.moving:
		p2.step_dir = p2.pos-prev
		p2.gait = fposmod(float(p2.get("gait",0))+p2.step_dir.length()/(4.0 if p2.sneak else 6.0),12.0)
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


func _start_grocery_theft(p: Dictionary):
	if Spent.empty(self, p["good"]):
		_say("Ящик пуст. Привезут утром.", 2.0)
		return
	var st := 1.2 * _steal_k()
	hero.steal = {"kind":"prop","obj":p,"t":st,"total":st}
	hero.face = (p.pos-hero.pos).angle()

# Направление относительно прицела. Без движения — привычный перекат вперёд.
func _begin_dodge(move: Vector2, aim: Vector2):
	var h := hero
	var sight := h.pos.direction_to(aim)
	if sight.is_zero_approx(): sight = Vector2.from_angle(h.face)
	h.roll_dir = move.normalized() if move.length()>=0.1 else sight
	var dot := sight.dot(h.roll_dir)
	h.dodge = "retreat" if dot < -0.55 else ("sidestep" if dot < 0.55 else "tumble")
	h.face = h.roll_dir.angle() if h.dodge=="tumble" else sight.angle()
	h.dodge_duration = {"retreat":0.24,"sidestep":0.22,"tumble":0.30}[h.dodge]
	h.dodge_distance = {"retreat":86.0,"sidestep":104.0,"tumble":138.0}[h.dodge]
	h.roll_t = h.dodge_duration
	Caravan.shaken(self)
	h.dodge_distance *= Suits.val(self, "dodge", 1.0) * (1.0 + 0.1 * _up("roll"))
	deep.Halt.rolled(self)
	h.roll_cd = (0.50 if _wearing("leather") else (1.0 if _wearing("heavy") else 0.75)) * runes.roll(self) * (1.0 - 0.12 * _up("quick"))
	h.inv_t = maxf(h.inv_t,h.roll_t)
	h.step_dir = Vector2.ZERO


func _advance_dodge(dt: float):
	var h := hero
	var a := 1.0-h.roll_t/h.dodge_duration
	h.roll_t = maxf(0,h.roll_t-dt)
	var b := 1.0-h.roll_t/h.dodge_duration
	var distance := h.dodge_distance*(smoothstep(0,1,b)-smoothstep(0,1,a))
	var count := maxi(1,ceili(distance/8.0))
	for k in count:
		h.pos = _slide(h.pos,h.roll_dir*(distance/count),HERO_R)


func _actions(_dt: float) -> void:
	var h := hero
	var aim: Vector2 = inp["aim"]
	if inp["roll"] and GolemRide.hop(self):
		return
	if inp["roll"] and h.roll_cd <= 0.0 and h.atk_t <= 0.0 and h.numb_t <= 0.0:
		if Leaps.press(self, inp.move, aim):
			return
		_begin_dodge(inp.move,aim)
		_noise(h.pos, 3.0 * _quiet_k(), true)
		_sfx("roll", null, 0.0)
		juice.dust(h.pos, 3, -h.roll_dir, 1.0, _dust_col(h.pos))
		fx.roll(self)
		return
	if h.eager > 0.0 and h.atk_cd <= 0.0 and h.atk_t <= 0.0 and not (live and kit == "sling" and not _stolen_active() and not _blade_active()):
		h.eager = 0.0
		_start_attack(aim)
		return
	# Открытая сумка уже перехватывает Q. На ходу это только оружие в руке.
	if live and inp["switch"] and h.atk_t <= 0.0 and h.kick_t <= 0.0 and not inp["attack"] and not inp["throw"] and _drop_active_weapon():
		return
	if Moves.press(self, aim):
		return
	if Hush.press(self, aim) or Combos.club(self, aim):
		return
	var sling := live and kit == "sling" and not _stolen_active() and not _blade_active()
	if sling:
		if inp["attack"] and h.atk_cd <= 0.0 and h.atk_t <= 0.0:
			h.charge = minf(0.6, h.charge + _dt)
			h.face = (aim - h.pos).angle()
		elif h.charge > 0.0 and h.atk_t <= 0.0:
			var held := h.charge
			_start_attack(aim)
			h.charge = held
			return
	elif Feats.on(self):
		if Feats.press(self, _dt, aim):
			return
	elif inp["attack"] and h.atk_cd <= 0.0 and h.atk_t <= 0.0:
		_start_attack(aim)
		return
	if inp["throw"] and h.atk_t<=0:
		var goods := _interact_target(true)
		if goods.get("type","")=="deal":
			_haggle_deal(goods.obj)
			return
		if goods.get("type","")=="grocery":
			_start_grocery_theft(goods.obj)
			return
	if inp["throw"]:
		h.grip = true          # кнопка не понадобилась прилавку: держится за стену
	if Leaps.Walls.tick(self, _dt):
		return
	if inp.get("call", false):
		# пёс бежит к прицелу и лает: стража идёт на лай
		Pets.order(self, h.pos + (aim - h.pos).limit_length(420.0))

	if inp.get("kick", false) and h.kick_cd <= 0.0 and h.atk_t <= 0.0:
		_kick(aim)
		return
	if inp["cover"]:
		if _wearing("chapan"):
			h.cover_t = COVER_TIME
			h.crowd = false
			_noise(h.pos, 0.8 * _quiet_k(), true)
			_say("Лёг и спрятал голову в чапан. V или шаг — встать.", 2.5)
			return
		else:
			_say("Нужен длинный чапан.", 2.5)
	if inp["steal2"] and (hero_drag != null or _body_near()):
		_drag_toggle()
		return
	if inp["steal2"]:
		# F везде торгует
		if _interact_target(true).get("type", "") in ["trade", "grocery", "deal"]:
			_interact()
			return
	if inp.get("bite", false):
		var food := _interact_target()
		if food.get("type", "") == "prop" and food["obj"].has("meal"):      # поднос: съесть, не отходя
			food["obj"]["eat"] = true
			_interact()
		else:
			Meals.bite(self)
		return
	if inp["interact"]:
		# E везде крадёт, а где красть нечего, берёт, открывает и входит
		var tgs := _interact_target(true)
		match tgs.get("type", ""):
			"trade", "freestall":
				if (tgs["obj"]["goods"] as Array).is_empty():
					_say("Красть тут нечего. F: торговать.", 2.0)
				else:
					_start_stall_theft(tgs["obj"], 0)
			"grocery":
				_start_grocery_theft(tgs["obj"])
			"deal":
				_say("В карман лезут со спины. F: торговать.", 2.0)
			_:
				_interact()


# камень летит от груди ровно в курсор
const SHOT_LIFT := 26.0
var aim_at := Vector2.ZERO


func _shot_dir() -> Vector2:
	if not live:
		return Vector2.from_angle(hero.face)
	if gorge.on:
		return hero.pos.direction_to(aim_at)
	return (aim_at - hero.pos + Vector2(0, SHOT_LIFT)).normalized()


func _start_attack(aim: Vector2) -> void:
	aim_at = aim
	var h := hero
	var w := _weapon_def()
	h.face = (aim - h.pos).angle()
	h.atk_dur = float(w["dur"])
	h.atk_t = h.atk_dur
	h.atk_hit = false
	h.hooked_enemy = null
	h.throwing = false
	h.fired = false
	if h.last_kit != kit or _stolen_active() or _blade_active():
		h.combo = 0
	h.last_kit = kit
	h.parried = false
	h.reverse_cut = h.combo == 1 and w.spr in ["sword","shamshir"] or w.spr in ["twin", "claws", "staff", "flail", "kisten", "fist", "war_fan"] and not h.reverse_cut
	h.spin = kit == "sabre" and not _stolen_active() and not _blade_active() and h.combo >= 2
	_sfx(ears.swing(w), null, 0.0, 0.08)
	h.atk_cd = float(w["cd"])
	if not _stolen_active() and not _blade_active():
		h.combo += 1
		h.combo_t = 0.7
	Feats.pace(self)
	Combos.next(self)


func _hero_strike() -> void:
	if lvl.key == "deep":
		deep.Foes.Ajdaha.bat(self)
		deep.Foes.Knight.bat(self)
		deep.Foes.Nigora.bat(self)
	deep.Foes.Ajdaha.lend(self)      # длинного змея бьют туда, где достали
	_strike_now()
	deep.Foes.Ajdaha.back(self)


func _strike_now() -> void:
	if Combos.strike(self) or Feats.strike(self):
		return
	var h := hero
	var w := _weapon_def()
	var dmg: int = Feats.sharp(self, int(w["dmg"]) + smithy.edge(self))
	dmg = Ward.sharp(self, dmg)
	var spin := h.spin
	if not _stolen_active() and not _blade_active() and h.combo >= 3:
		dmg += 1
		h.combo = 0
	if _starving():
		dmg = maxi(1, dmg - 1)
	_noise(h.pos, float(w["noise"]), true)
	if NewArms.shoot(self, dmg):
		return
	if w.kind=="crossbow":
		var flight := _shot_dir()
		if flight.is_zero_approx(): flight = Vector2.from_angle(h.face)
		h.fired = true
		projs.append({"pos":h.pos+flight*14,"vel":flight*890,"dmg":dmg,"own":"hero","kind":"bolt","life":1.15,"lift":SHOT_LIFT,"pierced":null})
		Feats.Art.fire(self, flight, false)
		_use_weapon()
		return
	if w.kind in ["gun","scatter"]:
		h.fired = true
		var shot := _shot_dir()
		if shot.is_zero_approx(): shot = Vector2.from_angle(h.face)
		var short: bool = w.kind=="scatter"
		Feats.Art.fire(self, shot, false)
		_use_weapon()
		h.kb = -shot*104
		if short:
			for n in [-1,0,1]:
				var ray := shot.rotated(n*w.arc/2.0)
				projs.append({"pos":h.pos+ray*12,"vel":ray*800,"dmg":dmg,"own":"hero","kind":"ball","life":0.31,"lift":SHOT_LIFT})
			return
		projs.append({"pos":h.pos+shot*12,"vel":shot*1050,"dmg":dmg,"own":"hero","kind":"ball","life":0.8,"lift":SHOT_LIFT})
		return
	if w["kind"] == "bow":
		# стрела летит от лука, а не от сапог, и ровно в прицел
		var dir := _shot_dir()
		if dir.is_zero_approx(): dir = Vector2.from_angle(h.face)
		projs.append({"pos": h.pos + dir * 24.0, "vel": dir * 780.0, "dmg": dmg, "own": "hero", "kind": "arrow", "life": 1.4, "lift": SHOT_LIFT if live else 0.0})
		Feats.Art.fire(self, dir, false)
		_use_weapon()
		return
	if w["kind"] == "sling":
		# праща: камень оглушает, о стену стучит; раскрученный летит быстрее и дольше оглушает. Урон тот же, что на карточке («удар 11»)
		var k := h.charge / 0.6 if live else 0.5
		h.charge = 0.0
		if _quiet_takedown(62.0):
			return
		var sd := _shot_dir()
		Feats.Art.fire(self, sd, k >= 1.0)
		_use_weapon()
		projs.append({"pos": h.pos + sd * 20.0, "vel": sd * (520.0 + 420.0 * k if live else 640.0), "dmg": 1 + maxi(0, dmg - int(w["dmg"])), "own": "hero", "kind": "stone", "life": 1.1, "stun": float(w["stun"]) * (0.5 + k), "lift": SHOT_LIFT if live else 0.0, "hop": k >= 1.0})
		return
	_strike_look(w, spin)
	net.swings += 1
	fx.by = fx.way(w)
	fx.fine = spin or dmg > int(w["dmg"])
	if spin:
		_float("Круговой!", h.pos + Vector2(-40, -110), Color("ffe08a"))
	var hit_any := false
	for e: Enemy in enemies:
		if e.dead:
			continue
		var to: Vector2 = e.pos - h.pos
		var d := maxf(0.0, to.length() - float(e.job.get("girth", 0.0)))
		if d > float(w["range"]) + 14.0:
			continue
		if d > 30.0 and (not lvl.los(h.pos, e.pos) or _pillared(h.pos, e.pos)) and not Feats.corner(self, e):
			continue          # сквозь сплошную стену не достать
		if night.on and night.spares(self, e, float(w["range"])):
			continue
		if spin:
			if d > float(w["range"]) + 24.0:
				continue
		elif _angle_diff(h.face, to.angle()) > float(w["arc"]) * 0.5 and _angle_diff(h.face, (to + Vector2(0, -34)).angle()) > float(w["arc"]) * 0.5 and d > 26.0:
			continue
		hit_any = true
		var unaware: bool = e.state != "chase" and e.alert < 0.95
		var behind := _angle_diff(e.face, to.angle()) < _behind_angle()
		if unaware and behind and not _is_civ(e) and not Feats.long_arm(self):
			stat["backstab"] += 1
			var loud: bool = kit in ["sabre","warhammer","halberd"] and not _stolen_active() and not _blade_active()
			_float("Тихо!" if not loud else "Со спины!", e.pos + Vector2(0, -90), Color("7ee0ff"))
			_kill_enemy(e, true)
			Hush.sink(self, e)
			_noise(e.pos, 3.0 if loud else 0.6, true)
			h.td_t = 0.42
			h.face = to.angle()
			if _dull_blade():
				_thud_mark(e.pos)
			else:
				_fx_burst(e.pos + Vector2(0, -40), 5, Color(0.6, 0.1, 0.1, 0.8), 60.0, 0.5)
		else:
			if Feats.touch(self, e, dmg, to):
				continue
			var wid: String = Tiers.base(hero.weapon["id"]) if _stolen_active() else ""
			# топор и булава сбивают щит
			if (wid in ["axe", "mace"] or w.spr=="warhammer" or w.has("cleave")) and e.type == "shield":
				e.brk_t = 2.5
			var hooked: bool = w.spr=="sickle" and d>=62 and not _is_civ(e) and not _shield_blocks(e,to.normalized())
			_hurt_enemy(e, dmg*2 if w.spr=="shamshir" and d>=92 else dmg, to.normalized(), float(w.get("stun", 0.0)))
			if _dull_blade():
				_thud_mark(e.pos)
			if w.spr=="halberd" and d>=90 and not e.dead and not _shield_blocks(e,to.normalized()):
				e.kb=to.normalized()*480
				e.stagger_t=0.15
			if w.spr=="warhammer": e.stagger_t=0.22
			if hooked and not e.dead:
				h.hooked_enemy=e
				h.kb=-to.normalized()*64
				e.kb = -to.normalized()*minf(390,(d-36)*9)
				_fx_burst(e.pos+Vector2.UP*40,4,Color("65e2cb"),98,0.18)
			# у каждого свой отброс: копьё толкает вдаль, щит отшвыривает, топор рубит с разворота
			var push: float = {"spear": 440.0, "shield": 560.0, "axe": 380.0, "mace": 300.0}.get(wid, float(w.get("push", 0.0)))
			if push > 0.0:
				e.kb = to.normalized() * push
			if wid == "shield":
				e.stun = maxf(e.stun, 1.6)
			# пчак: второй укол следом
			if (wid == "pchak" or w.has("double")) and not e.dead:
				_hurt_enemy(e, 1, to.normalized(), 0.0)
			if spin:
				e.kb = to.normalized() * 420.0
	Feats.after(self, hit_any)
	fx.by = ""
	fx.fine = false
	if _smash_around(float(w["range"]), 6.3 if spin else float(w["arc"])):
		juice.bump(Vector2.from_angle(h.face), 3.0)
	if hit_any:
		if w.spr in ["warhammer","sickle","halberd"]: _impact(0.065 if w.spr=="warhammer" else 0.035)
		_use_weapon()
		shake = maxf(shake, 0.12)


# ---------- бьющееся ----------
# Кувшины, цветочные горшки, ящики и бочки разлетаются от удара. Грохот слышен: этим можно и выдать себя, и отвлечь стражу.
const FRAGILE := {
	"urn": {"noise": 4.0, "sfx": "pot", "n": 14, "cols": [Color("c8794a"), Color("8f4a2c"), Color("e0a06a"), Color("2f7f8f")]},
	"plant": {"noise": 4.0, "sfx": "pot", "n": 13, "cols": [Color("b8623a"), Color("7c3f28"), Color("4f8a3c"), Color("4a3226")]},
	"crate": {"noise": 5.0, "sfx": "crate", "n": 15, "cols": [Color("a8713f"), Color("7a4c2a"), Color("d09a5c")]},
	"oil_jar": {"noise": 4.0, "sfx": "pot", "n": 12, "cols": [Color("a8713a"), Color("7a4a24"), Color("2a160c"), Color("e8a838")]},
	"barrel": {"noise": 5.0, "sfx": "crate", "n": 16, "cols": [Color("8a5a34"), Color("5f3b24"), Color("b98048"), Color("6d7486")]},
}


func _fragile(p: Dictionary) -> bool:
	return p["kind"] == "deco" and FRAGILE.has(p["name"]) and not p.get("broken", false) and p.get("hide", "") == ""


func _smash_around(reach: float, arc: float) -> bool:
	var any := false
	for p in props:
		if not _fragile(p):
			continue
		var to: Vector2 = p["pos"] + Vector2(0, -8) - hero.pos
		if to.length() < reach + 12.0 and (_angle_diff(hero.face, to.angle()) < arc * 0.5 or to.length() < 26.0):
			_smash(p, to.normalized())
			any = true
	# от задетого прилавка летят щепки и лоскуты навеса. Еда на землю не падает никогда
	for p in props:
		if p["name"] == "stall" and p["pos"].distance_to(hero.pos) < reach + 30.0 and _angle_diff(hero.face, (p["pos"] - hero.pos).angle()) < arc * 0.5:
			juice.chips(p["pos"] + Vector2(0, -6), 7, [Color("8a5a34"), Color("b07a48"), Color("e8dcc0"), Color("b8493c")], Vector2.from_angle(hero.face), 1.0, 14.0)
	return any


func _smash(p: Dictionary, dir: Vector2) -> void:
	var f: Dictionary = FRAGILE[p["name"]]
	var at: Vector2 = p["pos"]
	p["broken"] = true
	p["cols"] = []
	var bits: Array = Pix.Props.shards(p["name"] if p["name"] != "oil_jar" else "urn")      # вещь раскалывается на собственные куски
	for b in bits:
		juice.roll(at + b[1] * Vector2(1.0, 0.25), b[0], dir * 0.7 + (b[1] as Vector2) * 0.012, 24.0)
	juice.chips(at + Vector2(0, -8), int(f["n"]) / (2 if bits.size() > 0 else 1), f["cols"], dir, 1.0, 26.0)
	juice.dust(at, 6, dir, 1.1)
	juice.star(at + Vector2(0, -20), 22.0)
	_sfx(f["sfx"], at, 0.0, 0.1)
	_noise(at, float(f["noise"]), true)
	if p["name"] == "oil_jar":
		torch.spill(self, at)


# вплотную со спины: тихо придушить, чем бы вор ни был вооружён
func _quiet_takedown(reach: float) -> bool:
	for e: Enemy in enemies:
		if e.dead or _is_civ(e) or e.state == "chase" or e.alert >= 0.95 or e.type == "hound" or night.pact(self, e):
			continue
		var to := e.pos - hero.pos
		if to.length() < reach and _angle_diff(e.face, to.angle()) < _behind_angle():
			stat["backstab"] += 1
			_float("Тихо!", e.pos + Vector2(0, -90), Color("7ee0ff"))
			_kill_enemy(e, true)
			Hush.sink(self, e)
			_noise(e.pos, 0.6, true)
			hero.td_t = 0.42
			hero.face = to.angle()
			return true
	return false


# дуга, вихрь кругового и пыль из-под булавы. Друг по сети видит ровно это же (net.gd)
func _strike_fx(w: Dictionary, spin: bool) -> void:
	var h := hero
	fx.smear.hero(self, w, spin)
	if spin:
		fx.whirl(self, h.pos, float(w["range"]))
	if String(w["spr"]) in ["mace", "warhammer"] and Combos.ground(h):
		fx.slam(self, h.pos + Vector2.from_angle(h.face) * 52.0, false, 9 if w["spr"] == "warhammer" else 6)


# след удара и то, что оружие делает помимо урона
func _strike_look(w: Dictionary, spin: bool) -> void:
	var h := hero
	var wid: String = Tiers.base(h.weapon["id"]) if _stolen_active() else ("blade" if _blade_active() else kit)
	var look: String = {"spear": "thrust", "my_spear": "thrust", "mace": "slam", "my_mace": "slam", "warhammer":"slam", "sickle":"hook", "axe": "chop", "shield": "bash", "pchak": "double", "knife": "jab", "sabre": "arc", "blade": "arc", "my_pchak": "double", "my_axe": "chop"}.get(wid, "arc")
	var ink := Color("7ee0ff") if wid == "blade" else Color("fff2c8")
	if _dull_blade():      # обухом: короткий толчок вместо дуги пореза
		look = "bash"
		ink = Color("ffd9a0")
	strikes.append({"reverse":h.reverse_cut,"k": "ring" if spin else look, "p": h.pos + Vector2(0, -28), "a": h.face, "r": float(w["range"]), "arc": float(w["arc"]), "t": 0.24, "c": ink})
	_strike_fx(w, spin)
	Combos.step(self)
	if wid == "knife" and h.combo == 0:
		h.kb = Vector2.from_angle(h.face) * 300.0      # третий удар — выпад
	if wid in ["mace","my_mace","warhammer"]:
		shake = maxf(shake, 0.25)
		_noise(h.pos + Vector2.from_angle(h.face) * 50.0, 4.0, true)


# пыль под ногами: в дождь её нет, вместо неё брызги
func _dust_col(p: Vector2) -> Color:
	return Color(0.62, 0.74, 0.90, 0.45) if air.wet > 0.25 and air.outside(self, p) else Color(0.80, 0.69, 0.55, 0.55)


func _draw_strikes() -> void:
	var c := world_top
	for s in strikes:
		var u := 1.0 - float(s["t"]) / 0.24
		var p: Vector2 = s["p"]
		var a: float = s["a"]
		var r: float = s["r"]
		var col: Color = s["c"]
		col.a = 1.0 - u
		var dir := Vector2.from_angle(a)
		match s["k"]:
			"clash":
				if u < 0.3:
					c.draw_circle(p, 12.0 * (1.0 - u * 3.0), Color("fffbe4"))
			"hook":
				if hero.hooked_enemy==null or hero.hooked_enemy.dead: continue
				var tip := hero.hooked_enemy.pos+Vector2.UP*38-dir*12
				c.draw_arc(tip,17,a-1.6,a+1.6,14,Color(0.42,1,0.92,1-u),3)
			_:
				pass     # дугу ведёт fx.smear, трещину и пыль кладёт fx.slam


func _use_weapon() -> void:
	if Javelin.bare(hero):
		return
	if Mettle.own(self):      # своё, с руной или закалкой: не тупится и не ломается
		Mettle.wear(self)
		return
	if Mettle.forged(hero.weapon):      # сковал сам
		return
	hero.weapon["dur"] -= 1
	if hero.weapon["dur"] <= 0:
		_say("%s сломалось!" % WEAPONS[hero.weapon["id"]]["name"], 2.5)
		if hero.weapon.has("took") and deep.run.has("eaten"):
			deep.run["eaten"].append(int(hero.weapon["took"]))      # городское сломалось внизу: целым не вернётся
		_carry_release(hero.weapon)
		hero.weapon = null


func _hurt_enemy(e: Enemy, dmg: int, dir: Vector2, stun: float) -> void:
	if dir == Vector2.ZERO or not _shield_blocks(e, dir):      # в щит — доли удара не копятся
		dmg = Mettle.hit(self, e, dmg)
	if e.job.has("ward") and e.job["ward"].call(self, e):
		return
	if e.job.has("rope") and Ropes.struck(self, e):
		return
	Witness.hit(self, e)
	if _is_civ(e):
		_hurt_civ(e, dmg, dir, stun)
		return
	if dir != Vector2.ZERO and _shield_blocks(e, dir):
		e.flash = 0.08
		_sfx("block", e.pos)
		_clash(e.pos+Vector2.from_angle(e.face)*22+Vector2.UP*40,e.face)
		_fx_burst(e.pos + Vector2.from_angle(e.face) * 22.0 + Vector2(0, -40), 6, Color("cfe8ff"), 180.0, 0.25)
		_float("Щит!", e.pos + Vector2(-20, -100), Color("cfe8ff"))
		Oils.clang(self, e)
		if e.pos.distance_to(hero.pos) < 150.0:
			hero.kb = dir * -160.0
		if e.state != "chase":
			_set_chase(e)
		return
	dmg = Weak.hit(self, e, dmg, dir) + runes.power(self) + (0 if runes.alien or runes.deep else Dishes.power())
	dmg = Moves.hold(self, e, dmg)
	e.hp -= dmg
	e.flash = 0.18
	e.kb = dir * 260.0
	_sfx(ears.flesh(e, fx.by), e.pos, mini(dmg - 1, 3), 0.08)
	_fx_burst(e.pos + Vector2(0, -50), 4, Color("ffe8a0"), 160.0, 0.3)
	juice.star(e.pos + Vector2(0, -46) - dir * 10.0, 24.0 + 5.0 * mini(dmg, 5))
	juice.sparks(e.pos + Vector2(0, -46), dir.angle(), 7 + 2 * mini(dmg, 5), Color("ffc36a"), 0.8)
	juice.dust(e.pos, 3, dir)
	juice.bump(dir, 3.0 + dmg)
	_flash(e.pos + Vector2(0, -30), 130.0, 0.6, 0.12, Color(1.0, 0.86, 0.62))
	if stun > 0.0:
		e.stun = stun
		e.windup = 0.0
	fx.hit(self, e, dmg, dir)
	runes.hit(self, e)
	if e.hp <= 0:
		_kill_enemy(e, false)
		return
	_float(Mettle.shown(dmg), e.pos + Vector2(0, -80), Color("ffd0d0"))
	if e.state != "chase":
		_set_chase(e)
	_noise(e.pos, 5.0)


const FAINT := 8.0      # столько лежит житель из заданий, потом встаёт и убегает

# именной житель: у него задания и поручения, поэтому насмерть его не убить (31.12: убил, и задание встало до утра)
func _named(e: Enemy) -> bool:
	return e.boss == "" and ["dweller", "kin", "master", "akmal"].any(func(k): return e.job.has(k))


func _faint(e: Enemy, silent: bool) -> void:
	if silent:
		_sfx("choke", e.pos)
		zoom_hit = 0.55
	else:
		_noise(e.pos, 4.0)
	juice.dust(e.pos + Vector2(0, -4), 9, Vector2.ZERO, 1.25)
	if e.customer != null:
		_drop_customer(e)
	if hero.trade != null and hero.trade["p"] is Dictionary and hero.trade["p"].get("m") == e:
		hero.trade = null
	e.dead = true
	e.dead_t = 0.0
	e.state = "dead"
	e.windup = 0.0
	e.moving = false
	e.tug = 0.0
	e.job["faint"] = FAINT
	e.job["saw"] = not silent


# очнулся: с земли, из-под руки или из стога, и бегом прочь
func _wake(e: Enemy) -> void:
	e.job.erase("faint")
	e.job.erase("laid")
	if hero_drag == e:
		hero_drag = null
	e.body_hidden = false
	e.dead = false
	e.dead_t = 0.0
	e.hp = 2
	e.stun = 0.0
	e.alert = 0.0
	e.state = "flee"
	e.cyc = 4.0
	e.jump = 0.3
	_float("Очнулся", e.pos + Vector2(-30, -90), Color("cfe0f0"))
	if e.job.get("saw", false) and Witness.law(self):      # видел, кто бил: пойдёт жаловаться, как всякий побитый
		Witness.tell(self, e, 8.0)


func _kill_enemy(e: Enemy, silent: bool) -> void:
	if e.job.has("end"):
		e.job["end"].call(self, e)
		return
	if _named(e):
		_faint(e, silent)
		return
	if silent:
		_sfx("choke", e.pos)
		zoom_hit = 0.55
	juice.dust(e.pos + Vector2(0, -4), 9, Vector2.ZERO, 1.25)
	e.dead = true
	e.dead_t = 0.0
	e.state = "dead"
	e.windup = 0.0
	e.moving = false
	e.tug = 0.0
	if e.customer != null:      # покупатель убитого торговца уходит, а не ждёт сдачи
		_drop_customer(e)
	if hero.trade != null and hero.trade["p"] is Dictionary and hero.trade["p"].get("m") == e:
		hero.trade = null
	stat["kills"] += 1
	Witness.killed(self, e)
	Mourn.fell(self, e)
	runes.slain(self, e)
	if e.armed:
		var wid: String = Tiers.arm(self, e)
		var dur: int = FoeArms.dur(self, wid) / 2 + randi() % 3
		var p := _prop("sack", 0.0, 0.0, [], false, "drop", {"wid": wid, "dur": dur, "label": WEAPONS[wid]["name"], "time": 0.4})
		p["pos"] = e.pos + Vector2(26, 6)
		p["name"] = "weapon_drop"
		e.armed = false
	if e.loot > 0:
		var back := _prop("coinpile", 0.0, 0.0, [], false, "loot", {"label": "Свои монеты", "value": e.loot, "time": 0.2})
		back["pos"] = e.pos + Vector2(-22, 8)
		e.loot = 0
	if not silent:
		_noise(e.pos, 4.0)
	if e.job.has("keys") and not e.robbed:
		Koksaray.drop_keys(self, e)
	if e.boss != "":
		_boss_down(e)


const Taken := preload("res://taken.gd")           # одежда с тел
const Hush := preload("res://hush.gd")
const Tale := preload("res://tale.gd")             # когда эти сценки включаются
const Stage := preload("res://stage.gd")           # сюжетные сценки прямо в городе
const Mourn := preload("res://mourn.gd")           # что бывает, если убил торговца
const Witness := preload("res://witness.gd")

func _set_chase(e: Enemy) -> void:
	var law := Witness.law(self)
	Witness.learn(self, e)
	if (_is_day() or law) and not _is_civ(e) and not e.gang:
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
		ever_chase = ever_chase or not e.gang
		if not _is_civ(e) and not e.gang:
			Dress.Plain.spot(self)
			Robe.spot(self)
		# соседи слышат тревогу; в городе стражник сперва добежит и позовёт (witness.gd)
		if law and not e.gang:
			Witness.shout(e)
		for o: Enemy in enemies:
			if (e.gang or not law) and o != e and not o.dead and not _is_civ(o) and o.gang == e.gang and o.state in ["patrol", "look", "suspicious"]:
				if o.pos.distance_to(e.pos) < 7.0 * TS:
					o.state = "investigate"
					o.noise_pos = hero.pos
					o.alert = maxf(o.alert, 0.5)
					o.path_goal = Vector2i(-1, -1)
	e.last_seen = hero.pos


# от удара по площади спасает только перекат: рывок быстрый, но не щит
func _rolled_away() -> bool:
	return hero.roll_t > 0.0 and not hero.dodge in ["rush", "wallrun"]


func _hurt_hero(dmg: int, from: Vector2, shield := true) -> void:
	var h := hero
	if net.swapped:
		net.men.hurt(self, dmg, from)      # достали друга: что с ним стало, решит его игра
		return
	if h.inv_t > 0.0 or h.dead or _in_cover() or Leaps.Walls.safe(self, from) or gorge.calm():
		return
	if h.rope != null and Ropes.sway(self, from) or Tents.above(h):
		return
	if GolemRide.on(h):
		GolemRide.shield(self, dmg, from)
		return
	var held_off := Ward.covers(self, from)
	if shield and held_off:
		dmg = Ward.meet(self, dmg, from)
		if dmg <= 0:
			return
	# щит в руке держит удар спереди
	if shield and not held_off and _stolen_active() and WEAPONS[h.weapon["id"]].get("block", false) and _angle_diff(h.face, (from - h.pos).angle()) < 1.0:
		h.inv_t = 0.4
		_clash(h.pos+Vector2.from_angle(h.face)*32+Vector2.UP*38,h.face)
		_sfx("block", null)
		fx.block(h.pos + Vector2.from_angle(h.face) * 30.0 + Vector2.UP * 38, h.face)
		_float("Блок!", h.pos + Vector2(0, -90), Color("cfe8ff"))
		_use_weapon()
		return
	Suits.answer(self, from)
	dmg += Wash.harder(self, from)      # от пахнущего вора чудища злее
	if Dishes.guard(self, dmg):
		h.inv_t = 0.55
		return
	if Suits.soak(self, dmg, from):
		dmg-=1
		if dmg==0:
			h.inv_t=0.55
			return
	if dmg > 0 and Gear.helm(self):
		dmg -= 1
		if dmg == 0:
			h.inv_t = 0.55
			return
	stat["hits"] += 1
	h.hurt_t = 0.28
	Pain.hit(self, from)
	net.acts.tell(self, "hurt", "", from)
	_sfx("hurt", null, 0.0)
	_fx_burst(h.pos + Vector2(0, -50), 8, Color("ff6a5a"), 140.0, 0.35)
	if god:
		h.inv_t = 0.6
		return
	if Guild.grab(self, dmg):
		return
	if deep.Halt.holds(self) or Skills.stand(self, dmg):
		return
	h.hp -= dmg
	Feats.drop(self)
	Caravan.shaken(self)
	h.inv_t = 0.9 + 0.25 * _up("slip")
	h.flash = 0.25
	h.kb = (h.pos - from).normalized() * 320.0
	shake = 0.6
	juice.bump(h.pos - from, 8.0)
	juice.star(h.pos + Vector2(0, -46), 30.0, Color("ff9a80"))
	fx.hurt(self, from)
	if h.hp <= 0 and (deep.Halt.saves(self) or lvl.key != "school" and Pets.save_life(self)):
		return
	if h.hp <= 0 and lvl.key == "school":
		school.fail(self, "Ещё раз!")
	elif h.hp <= 0 and lvl.key == "deep":
		deep.fail(self)
	elif h.hp <= 0:
		h.dead = true
		h.dead_t = 0.0
		h.hp = 0
		_sfx("hero_down", null, 0.0, 0.0)
		_arrest("Тебя схватили. Вся несданная добыча потеряна.")


# поймали: забег кончен, дальше зиндан
func _pets_home() -> void:
	if hero == null:
		return
	for a in hero.pets:
		if a.get("own", false) and not a.has("herd"):      # из хлева лавки (zoo.gd): тот вернётся к себе
			pen.append({"kind": a["kind"], "owner": a["owner"], "hid": int(a.get("hid", 0)), "lv": int(a.get("lv", 1)), "own": bool(a.get("mine", true)), "with": bool(a.get("with", false))})
	hero.pets = hero.pets.filter(func(a): return not a.get("own", false))


# звери, которых взял с собой, идут следом
func _pets_out() -> void:
	for i in range(pen.size() - 1, -1, -1):
		if pen[i].get("with", false):
			var a: Dictionary = pen[i]
			pen.remove_at(i)
			hero.pets.append({"kind": a["kind"], "owner": a["owner"], "hid": a["hid"], "lv": int(a.get("lv", 1)), "own": true, "mine": bool(a.get("own", false)), "with": true, "pos": Vector2.ZERO})


# что было в руках, забирает стража; домашнее оружие и сундуки целы. Сбежал из зиндана — забрал своё из караулки
var seized := {}
# отобрали вместе с закалкой и рунами: вернёт своё, вернётся и это
func _seize_edge(id: String) -> void:
	seized["temper"] = int(smithy.temper.get(id, 0))
	seized["runes"] = runes.inside(id).duplicate()
	smithy.temper.erase(id)
	runes.arms.erase(id)


func _seize() -> String:
	seized = {}
	runes.roll_back(self)
	if net.den.on(self):
		return ""
	var names := []
	if _blade_active():
		seized["blade"] = hero.blade_on
		seized["read"] = blades_own.get(hero.blade_on, {})
		_seize_edge(hero.blade_on)
		blades_own.erase(hero.blade_on)
		names.append(String(BLADES[hero.blade_on]["name"]).to_lower())
	elif kit != "sling" and kit in kits_own:
		seized["kit"] = kit
		_seize_edge(kit)
		kits_own.erase(kit)
		names.append(String(KITS[kit]["name"]).to_lower())
		kit = Crew.spare(self)
	return " Отобрали: %s." % ", ".join(names) if not names.is_empty() else ""


func _give_back() -> String:
	var what := ""
	if seized.has("kit") and KITS.has(seized["kit"]) and not seized["kit"] in kits_own:
		kits_own.append(seized["kit"])
		kit = seized["kit"]
		what = KITS[kit]["name"]
	if seized.has("blade") and BLADES.has(seized["blade"]):
		blades_own[seized["blade"]] = {"read": bool(seized["read"].get("read", false)), "days": int(seized["read"].get("days", -1))}
		what = BLADES[seized["blade"]]["name"]
	var back: String = str(seized.get("kit", seized.get("blade", "")))
	if what != "" and int(seized.get("temper", 0)) > 0:
		smithy.temper[back] = clampi(int(seized["temper"]), 0, smithy.TOP)
		runes.arms[back] = Array(seized.get("runes", [])).map(func(x): return str(x)).filter(func(x): return x in runes.ARMS).slice(0, int(smithy.temper[back]))
		runes.sync(self, true)
	seized = {}
	return " В караулке нашёл своё: %s." % what.to_lower() if what != "" else ""


func _arrest(msg: String) -> void:
	_keep_letters()
	msg += _seize()
	Yard.drop_all()
	houses.leave(self, Vector2.INF, true)
	_pets_home()
	stock_inv = []      # при аресте всё отбирают
	stock_bag = []
	stock_hand = {}
	hero.dead = true
	hero.dead_t = 0.0
	mode = "dead"
	mode_t = 0.0
	runs += 1
	_scribe_day()
	jail_news = ""
	if not net.den.on(self):
		_sentence()      # срок, розыск и убыток сразу: перезапуск на экране «Пойман» их не отменит
	_save()
	_say(msg, 6.0)


# ---------- действия: кража, взлом, подбор ----------

const Bodies := preload("res://bodies.gd")

func _nearby_guard_uniform(at: Vector2) -> Dictionary:
	return Taken.near(self, at)


func _interact_target(include_house := false) -> Dictionary:
	if Tents.above(hero) or hero.roll_t > 0.0 and hero.leap.has("drop"):      # летит над лавками или падает
		return {}
	var h := hero
	if h.ride != null or Fest.tug != null or Talk.on != null:
		return {}          # на канате и на бегу по крышам руки заняты
	var pit: Dictionary = net.den.pit_target(self)
	if not pit.is_empty():
		return pit
	pit = net.yard.target(self)
	if not pit.is_empty():
		return pit
	pit = Shop.Guests.target(self)
	if not pit.is_empty():
		return pit
	pit = Stead.target(self)
	if not pit.is_empty():
		return pit
	if lvl.key == "deep":
		var giant := GolemRide.offer(self)
		if not giant.is_empty():
			return giant
	var can_route: bool = include_house and not autotest and lvl.key != "deep" and streets.place == "street" and hero_drag == null and h.faint_t <= 0 and h.atk_t <= 0
	if can_route:
		var doorway: Dictionary = streets.access_target(h.pos,22.0)
		if doorway.is_empty():
			doorway = houses.near(h.pos, 22.0, self)
		if not doorway.is_empty():
			var body := _nearby_guard_uniform(h.pos)
			if not body.is_empty():
				return body
			return doorway
	# обезоружить: стражник замахивается рядом. Если E сейчас идёт в приём, не предлагаем
	for e: Enemy in ([] if Moves.takes_e(self) else enemies):
		if e.dead or not e.armed or e.job.has("bossy"):
			continue
		if e.windup > 0.0 and e.pos.distance_to(h.pos) < 110.0:
			return {"type": "disarm", "obj": e, "label": "Обезоружить"}
	# собаке стражи — лепёшку: замолкает и машет хвостом
	if h.treats > 0:
		for e: Enemy in enemies:
			if e.type == "hound" and not e.dead and e.fed_t <= 0.0 and e.pos.distance_to(h.pos) < 110.0:
				return {"type": "feed", "obj": e, "label": "Угостить пса лепёшкой (%d)" % h.treats}
	# карманная кража со спины
	for e: Enemy in enemies:
		if e.dead or e.robbed or e.state == "chase" or e.alert > 0.8 or _is_civ(e) or e.type == "hound":
			continue
		var to := h.pos - e.pos
		if to.length() < 78.0 and _angle_diff(e.face, to.angle()) > 1.9:
			return {"type": "pickpocket", "obj": e, "label": "Обокрасть"}
	# обыскать поверженного, потом снять с него форму
	var fallen := Bodies.near(self)
	if not fallen.is_empty():
		return fallen
	var uniform := _nearby_guard_uniform(h.pos)
	if not uniform.is_empty():
		return uniform
	var mate := Guide.near(self)
	if mate.is_empty():
		mate = Sneaks.near(self)
	if mate.is_empty():
		mate = Siab.near(self)
	if mate.is_empty():
		mate = Rooftops.near(self)
	if mate.is_empty():
		mate = Masters.near(self)
	if mate.is_empty():
		mate = Goals.Kin.near(self)
	if mate.is_empty():
		mate = Dwellers.near(self)
	if mate.is_empty():
		mate = Mahalla.near(self)
	if mate.is_empty():
		mate = Orchard.near(self)
	if mate.is_empty():
		mate = Korvon.near(self)
	if mate.is_empty():
		mate = Herd.near(self)
	if not mate.is_empty():
		return mate
	var jug := Fool.offer(self, 330.0)      # дэв рядом: вино важнее бочки под рукой
	if not jug.is_empty():
		return jug
	var best = null
	var bd := 90.0
	for p in props:
		if p["taken"]:
			continue
		var k: String = p["kind"]
		if k in ["deco"] or p.has("node"):      # жилы, камень, глина, тополя: только левой кнопкой (orchard.gd)
			continue
		if p.has("who") and p["who"].all(func(e): return e.dead or e.stun > 0.0):
			continue
		var d: float = h.pos.distance_to(p["pos"])
		if p.get("grocer",false): d=minf(d,h.pos.distance_to(p.pos-Vector2(64,6)))
		if p["name"] == "stall":
			d = h.pos.distance_to(p["pos"] + Vector2(0, 14)) - 30.0
		elif p["name"] == "fountain":
			d = h.pos.distance_to(p["pos"] + Vector2(0, -22)) - 52.0
		if d < bd:
			bd = d
			best = p
	if can_route:
		var access: Dictionary = streets.access_target(h.pos, bd)
		if access.is_empty():
			access = houses.near(h.pos, bd, self)
		if not access.is_empty():
			return access
	if best != null:
		var lab: String = best.get("label", "Взять")
		if best["kind"] == "trade":
			var tm: Enemy = best["m"]
			var gl: Array = best["goods"]
			if night.can_hide(self, best):
				return {"type": "use", "obj": {"use": func(gm, _p): gm.night.shelter(gm, best)}, "label": "Спрятаться у друга"}
			if gl.is_empty():
				return {"type": "emptystall", "obj": best, "label": "Прилавок пуст"}
			if tm == null or tm.dead:
				return {"type": "freestall", "obj": best, "label": "Хозяина нет, взять: %s" % GOODS[gl[0]]["name"]}
			if tm.refuse_t > 0.0 or Mourn.cross(best):
				return {"type": "trade", "obj": best, "label": ("Украсть: %s    F  поговорить" if Mourn.cross(best) else "Украсть: %s (торговать не станет)") % tm.nm}
			return {"type": "trade", "obj": best, "label": "Украсть: %s    F  торговать" % tm.nm}
		if best["kind"] == "grocery":
			return {"type": "grocery", "obj": best, "label": ("Ящик пуст    F  торговать" if Spent.empty(self, best["good"]) else "Украсть: %s    F  торговать" % lab.to_lower())}
		if best["kind"] == "hide":
			return {"type": "hide", "obj": best, "label": lab}
		if best["kind"] == "use":
			return {"type": "use", "obj": best, "label": lab}
		if best["kind"] == "poster":
			return {"type": "prop", "obj": best, "label": bounty.label(best)}
		if best["kind"] == "npc":
			return {"type": "prop", "obj": best, "label": lab}
		if best["kind"] == "robe":
			return {"type": "prop", "obj": best, "label": "Стащить: " + lab}
		if best["kind"] == "hatch":
			if _can_use_hatch():
				var label := "Уйти в логово с заказом" if streets.cargo and _loot_total() <= 0 else "Уйти в логово с добычей (%d)" % _loot_total()
				return {"type": "hatch", "obj": best, "label": label}
			return {"type": "hatch", "obj": best, "label": "%s: пока нечего унести" % lab if town == null else "Уйти в логово"}
		if best["kind"] in ["chest", "keychest"]:
			return {"type": "chest", "obj": best, "label": "Взломать: " + lab + ("" if Picks.ready(self) else " (нет отмычек)")}
		if best["kind"] in ["loot", "furn", "animal"]:
			return {"type": "prop", "obj": best, "label": "Своровать: " + lab}
		return {"type": "prop", "obj": best, "label": "Взять: " + lab}
	var wine := Fool.offer(self)
	if not wine.is_empty():
		return wine
	# прохожие: кошелёк со спины
	for e: Enemy in enemies:
		if e.dead or e.robbed or e.type != "citizen" or e.stun > 0.0 or e.alert > 0.5:
			continue
		var to := h.pos - e.pos
		if to.length() < 70.0 and (_angle_diff(e.face, to.angle()) > 1.9 or e.job.has("gaze")):
			return {"type": "pickpocket", "obj": e, "label": "Залезть в карман"}
	var wet := Needs.offer(self)
	if not wet.is_empty():
		return wet
	# с любым прохожим можно поторговаться
	for e: Enemy in enemies:
		if not _citizen_trade_available(e):
			continue
		var of := _offer(e)
		return {"type": "deal", "obj": e, "key": "F", "label": "Купить: %s за %d" % [GOODS[of["id"]]["name"], of["price"]]}
	if h.pos.distance_to(lvl.gate_pos) < 110.0:
		var dgt: Dictionary = DTEXT[DISTRICTS[district]]
		return {"type": "gate", "obj": null, "label": dgt["gate_open"] if h.key else dgt["gate_locked"]}
	var ore := Orchard.mine_hint(self)
	if not ore.is_empty():
		return ore
	var saddle := Steed.near(self)
	return saddle if not saddle.is_empty() else Petting.near(self)


func _citizen_trade_available(e: Enemy) -> bool:
	return e != null and not e.dead and e.type == "citizen" and e.stun <= 0.0 and e.alert <= 0.5 and e.state != "flee" and not e.offer.get("done",false) and hero.pos.distance_to(e.pos) < 70.0


# у прохожего всегда есть что-нибудь на продажу; краденого он не купит (market.gd)
func _offer(e: Enemy) -> Dictionary:
	if e.offer.is_empty():
		var id: String = CITIZEN_WARES[int(e.get_instance_id() % 997) % CITIZEN_WARES.size()]
		e.offer = {"id": id, "price": int(GOODS[id]["price"]), "tries": 0}
	return e.offer


func _deal(e: Enemy) -> void:
	var of := _offer(e)
	if of.get("done",false):
		return
	var price: int = of["price"]
	if _means() < price:
		_float("Мало монет", e.pos + Vector2(-40, -90), Color("ff8a7a"))
		return
	if not _apply_good(of["id"], false, null):
		return
	_spend(price)
	_sfx("coin", null, 0.0)
	e.offer = {"done": true}
	_float("«Рахмат!»", e.pos + Vector2(-30, -90), Color("cfe8ff"))


func _haggle_deal(e: Enemy, roll: float = -1.0) -> void:
	var of := _offer(e)
	if of.get("done",false):
		return
	if roll < 0.0:
		roll = randf()
	if roll < 0.6 - 0.2 * float(of["tries"]):
		# уступят не больше десятой части
		var low := maxi(1, int(GOODS[of["id"]]["price"]) - maxi(1, int(round(float(GOODS[of["id"]]["price"]) * 0.1))))
		if of["price"] <= low:
			_float("«Дешевле никак»", e.pos + Vector2(-50, -90), Color("ffd08a"))
			return
		of["price"] -= 1
		of["tries"] += 1
		_float("«Ладно, %d»" % of["price"], e.pos + Vector2(-40, -90), Color("7ee0a0"))
	elif of["tries"] > 0 or roll > 0.85:
		e.offer = {"done": true}
		_float("«Всё, передумал!»", e.pos + Vector2(-60, -90), Color("ff8a7a"))
	else:
		of["tries"] += 1
		_float("«Нет»", e.pos + Vector2(-20, -90), Color("ffd08a"))


func _interact() -> void:
	var tg := _interact_target(true)
	if tg.is_empty():
		return
	var h := hero
	match tg["type"]:
		"use":
			tg["obj"]["use"].call(self, tg["obj"])
		"house_access":
			if tg.has("house"):
				houses.enter(self, tg["house"])
			else:
				streets.enter_from_street(self,tg)
		"climb":
			GolemRide.mount(self, tg["obj"])
		"disarm":
			var e: Enemy = tg["obj"]
			if not _give_weapon(Tiers.arm(self, e), FoeArms.dur(self, Tiers.arm(self, e)) * 3 / 4, "guard"):
				return
			e.armed = false
			e.stun = 1.4
			e.windup = 0.0
			e.swing = 0.0
			stat["disarm"] += 1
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
			_sfx("eat", fe.pos, 0.0)
			_float("Пёс грызёт лепёшку", fe.pos + Vector2(-70, -60), Color("7ee0a0"))
		"pickpocket":
			_start_pocket(tg["obj"])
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
			if not Picks.ready(self):
				Picks.none(self)
				return
			h.pick = {"obj": p, "pins": Picks.pins(self, int(p["pins"])), "cur": 0, "pos": 0.0, "dir": 1.0, "speed": float(p["speed"]), "zone": randf_range(0.3, 0.7), "fails": 0, "flash": 0.0}
			h.face = (p["pos"] - h.pos).angle()
		"trade":
			_open_trade(tg["obj"])
		"grocery":
			hero.trade={"p":tg.obj,"tab":"grocery","citizen":false,"sel":INGREDIENTS.keys().find(tg.obj.good)}
		"deal":
			_open_citizen_trade(tg["obj"])
		"hide":
			_enter_hide(tg["obj"])
		"strip":
			Taken.strip(self, tg["obj"])
		"freestall":
			_start_stall_theft(tg["obj"], 0)
		"hatch":
			if town != null or _can_use_hatch():
				for a in h.pets.duplicate():
					if a["kind"] == "camel":
						h.pets.erase(a)
						_say("Верблюд в люк не лезет.", 4.0)
				_sfx("hatch", null, 0.0)
				if town != null:
					go_home(true)
				else:
					_escape()
			else:
				_say("Пустым в логово? Сначала укради что-нибудь.", 2.5)
		"gate":
			if h.key and lvl.key == "school":
				school.finish(self, false)
			elif h.key and DISTRICTS[district] == "bazaar":
				_next_district()
			elif h.key:
				_win()
			else:
				_say(DTEXT[DISTRICTS[district]]["gate_msg"], 3.0)


func _give_weapon(wid: String, dur: int, src: String = "") -> bool:
	# Пока прежнее оружие не поместилось в сумку, новое нельзя подтверждать.
	if hero.weapon != null and not Javelin.bare(hero) and not pause.store_weapon(self, hero.weapon):
		_say("Сумка полна. Освободи место для оружия.", 2.5)
		return false
	var d2 := maxi(int(round(float(dur) * _edge_k())), 3)
	var own: String = Svoe.of({"src": src})
	if own != "" and dur <= 0:
		d2 = 0
	hero.weapon = {"id": wid, "dur": d2, "max": maxi(int(round(float(Mettle.Made.tough(self, wid, Mettle.Made.of({"src": src})) if src.begins_with("craft:") else WEAPONS[wid]["max"]) * _edge_k())), d2), "src": src}
	hero.holster = false
	hero.blade_on = ""
	_say("+ %s" % Svoe.name_of(self, wid, hero.weapon), 2.0)
	return true

func _drop_active_weapon() -> bool:
	var h := hero
	# Праща/другой личный комплект и сюжетный клинок не хранятся в слоте h.weapon.
	if not _stolen_active() or Javelin.bare(h):
		return false
	var item: Dictionary = h.weapon.duplicate(true)
	item["k"] = "weapon"
	if not _put_bag_item_on_ground("weapon", item):
		return false
	_carry_release(item)
	h.weapon = null
	h.holster = false
	# _weapon_def() уже умеет возвращать личное оружие при пустой руке.
	return true


# Тот же наземный drop, что у оружия стражника, но без перерасчёта износа,
# автосъедания еды и превращения добычи в монеты.
func _put_bag_item_on_ground(kind: String, item: Dictionary) -> bool:
	var h := hero
	if mode != "play" or streets.place != "street" or scene != null or jail != null or inspect != null or h.dead or h.hide != null or h.cover_t > 0.0:
		return false
	if item.get("quest", false) or item.get("protected", false):
		return false
	var id: String = item.get("id", "")
	var info: Dictionary
	if kind == "weapon":
		if item.get("k", "") != "weapon" or id in BLADES or not WEAPONS.has(id):
			return false
		info = WEAPONS[id]
	elif kind in ["food", "loot"]:
		if not GOODS.has(id) or GOODS[id]["kind"] != ("valuable" if kind == "loot" else "food"):
			return false
		info = GOODS[id]
	else:
		return false
	# Предмет должен оставаться видимым и доступным с той стороны стены, где стоит герой.
	var at := Vector2.INF
	for angle in [0.0, PI/3.0, -PI/3.0, 2.0*PI/3.0, -2.0*PI/3.0, PI]:
		var next := h.pos + Vector2.from_angle(h.face+angle)*44.0
		if _blocked(next, 12.0) or _prop_pen(next, 12.0) > 0.0 or not _los(h.pos, next):
			continue
		var occupied := false
		for p in props:
			if p.get("bag_kind", "") != "" and not p["taken"] and p["pos"].distance_to(next) < 14.0:
				occupied = true
				break
		if not occupied:
			at = next
			break
	if not at.is_finite():
		return false
	_prop("weapon_drop" if kind == "weapon" else "bag_drop", 0.0, 0.0, [], false, "drop", {
		"pos": at, "wid": id, "label": Svoe.name_of(self, id, item) if kind == "weapon" else info["name"], "spr": info["spr"], "time": 0.0,
		"bag_kind": kind, "bag_item": item.duplicate(true),
	})
	return true


func _take_prop(p: Dictionary) -> void:
	var h := hero
	match p["kind"]:
		"grocery":
			var gid: String = p["good"]
			if Spent.empty(self, gid):
				return
			Spent.took(self, gid)
			stat["stolen"] += 1
			if foreign:
				_to_larder(gid)
			else:
				h.food_loot.append(gid)
			_float("+ %s" % INGREDIENTS[gid][0], h.pos + Vector2(-30, -90), Color("f4d03f"))
			return
		"poster":
			bounty.rip(self, p)
			return
		"robe":
			Robe.take(self, p)
			return
		"npc":
			_say(String(p["say"]), 5.0)
			return
		"treat":
			p["taken"] = true
			h.treats += 1
			_sfx("rustle", null, 0.0)
			_float("Лепёшка для пса", h.pos + Vector2(-60, -90), Color("f4d03f"))
			return
		"loot":
			_sfx("coin", null, 0.0)
			_fx_coins(p["pos"])
			p["taken"] = true
			if p["name"] in PORTABLE or p.get("vanish", false) and not p.has("camel"):
				p["cols"] = []
			if p.has("good"):
				_to_bag(p["good"])
				return
			h.coins += runes.coins(self, int(p["value"]))
			stat["loot"] += 1
			_float("+%d" % runes.coins(self, int(p["value"])), h.pos + Vector2(0, -90), Color("f4d03f"))
		"weapon":
			if not p["taken"] and _give_weapon(p["wid"], int(WEAPONS[p["wid"]]["max"]), "stall:"):
				p["taken"] = true
		"drop":
			if p["taken"]:
				return
			if p.has("bag_item"):
				var item: Dictionary = p["bag_item"]
				if p["bag_kind"] == "loot":
					h.bag.append(item.duplicate(true))
				else:
					if not pause.fits(self, p["bag_kind"], item["id"], bool(item.get("bad", false))):
						_float("В сумке нет места", h.pos + Vector2(-60, -90), Color("eabf86"))
						return
					h.inv.append(item.duplicate(true))
				p["taken"] = true
				return
			if _give_weapon(p["wid"], int(p["dur"]), String(p.get("src", "guard"))):
				p["taken"] = true
		"letter":
			p["taken"] = true
			h.letters.append(p["letter"])
			_sfx("paper", null, 0.0)
			_float("Важная бумага!", h.pos + Vector2(-60, -100), Color("f4d03f"))
			_say("Она у тебя, уже не потеряется. Неси домой: прочтёшь в логове.", 6.0)
		"keyring":
			p["taken"] = true
			h.keyring = true
			story["keys"] = true
			_float("Связка ключей!", h.pos + Vector2(-70, -100), Color("f4d03f"))
			_say("Замки открыты.", 4.0)
		"snack":
			if p.has("meal"):
				Meals.grab(self, p)
				return
			h.eat_t = 0.8
			_sfx("eat", null, 0.0)
			p["taken"] = true
			var mend := Meals.feed(self, float(p["fill"]))
			_float("%s: сытость +%d%s" % [p["food"], int(p["fill"]), Meals.hearts(mend)], h.pos + Vector2(-60, -90), Color("7ee0a0"))
		"animal":
			p["taken"] = true
			h.pets.append({"kind": p["animal"], "owner": p["owner"], "pos": p["pos"]})
			_float("%s идёт за тобой" % ANIMALS[p["animal"]]["name"], h.pos + Vector2(-60, -90), Color("f4d03f"))
		"furn":
			p["taken"] = true
			h.furn.append(p["furn"])
			p["cols"] = []
			_sfx("rustle", null, 0.0)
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
				_say("Прочитано: %s." % SCRIPTS[sc], 5.0)
			else:
				_say("%s: %s — выбрать в сумке." % [SCRIPTS[sc], ", ".join(names)], 5.0)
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
	if s["kind"] == "stall":
		_update_stall_theft(dt)
	else:
		if s["t"] <= 0.0:
			h.steal = null
			_take_prop(s["obj"])
			_noise(h.pos, 1.0, true)


# кошелёк у человека: та же полоска, что у замка; промахнулся дважды — поймали
func _start_pocket(e: Enemy) -> void:
	var pins := 1 if _is_civ(e) else int({"changer": 3, "captain": 3, "zulmat": 4}.get(e.boss, 2))
	var speed := 0.75 if _is_civ(e) else (1.2 if e.boss != "" else 0.95)
	hero.pick = {"who": e, "pins": pins, "cur": 0, "pos": 0.0, "dir": 1.0, "speed": speed * _steal_k(), "w": 0.1 * Wash.pocket(self), "zone": randf_range(0.35, 0.7), "fails": 0, "flash": 0.0}
	if e.job.has("gaze"):
		# зевака смотрит на канат: руки в кармане не чует
		hero.pick["speed"] *= 0.7
		hero.pick["w"] = 0.17
	hero.face = (e.pos - hero.pos).angle()


func _pocket_caught(e: Enemy) -> void:
	hero.pick = null
	if e.job.has("practice"):      # зевака первой главы: без тревоги, пробуй ещё
		e.alert = 0.0
		_say("Салим: «Заметил! Зайди со спины и тихо. Ещё раз.»", 3.5)
		return
	Dwellers.caught(self, e)
	_say("Заметил!", 1.5)
	if e.dead:
		return
	if _is_civ(e):
		e.alert = 1.0
		_float("Вор! Держите!", e.pos + Vector2(-60, -100), Color("ff6a5a"))
		_alarm(hero.pos, 7.0, e)
		streets.report_crime(self)
		return
	if e.state != "chase":
		e.alert = 1.0
		_set_chase(e)
	if e.boss in ["changer", "zulmat"]:
		_float("Нукеры, держи вора!", e.pos + Vector2(-80, -110), Color("ff6a5a"))
		for o: Enemy in enemies:
			if not o.dead and o != e and not _is_civ(o) and o.pos.distance_to(e.pos) < 400.0:
				o.alert = 1.0
				o.last_seen = hero.pos
				_set_chase(o)


func _pocket_done(e: Enemy) -> void:
	hero.pick = null
	e.robbed = true
	stat["pickpocket"] += 1
	if e.boss != "":
		_boss_robbed(e)
		return
	if e.job.has("keys"):
		Koksaray.keys(self)
		return
	Fest.guilt(self)
	Dwellers.pocketed(self, e)
	Goals.Kin.count(self, "pocket")
	var gain: int = Skills.coins(self, runes.coins(self, (3 + randi() % 8) if _is_civ(e) else (8 + randi() % 12 + 5 * _up("fingers"))))
	hero.coins += gain
	_sfx("coin", null, -2.0)
	_float("+%d" % gain, hero.pos + Vector2(0, -90), Color("f4d03f"))
	if e.job.has("on_rob"):
		e.job["on_rob"].call(self, e)
		return
	if e.armed and randf() < 0.65:
		if _give_weapon(Tiers.arm(self, e), FoeArms.dur(self, Tiers.arm(self, e)) * 3 / 4, "guard"):
			e.armed = false
	else:
		_say("Кошелёк у тебя.", 1.5)


func _update_pick(dt: float) -> void:
	var h := hero
	if h.pick == null:
		return
	var pk: Dictionary = h.pick
	if pk.has("who"):
		var v: Enemy = pk["who"]
		var to := h.pos - v.pos
		if v.dead or v.state == "chase" or v.alert > 0.85 or to.length() > 120.0:
			_pocket_caught(v)
			return
		# идёт — крадёмся следом, пока он спиной
		if _angle_diff(v.face, to.angle()) > 1.9 and to.length() > 50.0:
			h.pos = _slide(h.pos, -to.normalized() * minf(110.0 * dt, to.length() - 50.0), HERO_R)
		h.face = (v.pos - h.pos).angle()
	pk["pos"] += pk["dir"] * dt * pk["speed"] * 1.1
	if pk["pos"] > 1.0:
		pk["pos"] = 1.0
		pk["dir"] = -1.0
	elif pk["pos"] < 0.0:
		pk["pos"] = 0.0
		pk["dir"] = 1.0
	pk["flash"] = maxf(0.0, pk["flash"] - dt)
	if inp["interact"]:
		var width: float = pk["w"] / 2.0 if pk.has("who") else 0.075 + Picks.wide(self) + 0.02 * float(_up("picks"))
		if absf(pk["pos"] - pk["zone"]) < width:
			pk["cur"] += 1
			pk["flash"] = 0.2
			pk["zone"] = randf_range(0.15, 0.85)
			_sfx("pin", null, 0.0)
			if pk["cur"] >= pk["pins"]:
				if pk.has("who"):
					_pocket_done(pk["who"])
				else:
					h.pick = null
					if not pk.has("free"):
						Picks.used(self)
					_open_chest(pk["obj"], true)
		elif pk.has("who"):
			pk["fails"] += 1
			pk["pos"] = 0.0
			pk["dir"] = 1.0
			var v2: Enemy = pk["who"]
			if pk["fails"] >= 2:
				_pocket_caught(v2)
			else:
				v2.alert = minf(0.8, v2.alert + 0.4)
				_float("Эй?..", v2.pos + Vector2(-20, -100), Color("ffd28a"))
		else:
			pk["fails"] += 1
			pk["pos"] = 0.0
			pk["dir"] = 1.0
			_noise(h.pos, 3.5, true)
			_float("Скрежет!", h.pos + Vector2(0, -90), Color("ffb08a"))
			_sfx("scrape", null, 0.0)
			if pk["fails"] >= 3 + _up("picks"):
				h.pick = null
				if not pk.has("free"):
					Picks.lose(self)
				_say("Отмычка сломалась.", 2.0)


# вещь каравана ложится в мешок: дома уйдёт по цене, на ярмарке её можно продать
func _to_bag(id: String) -> void:
	if id == "chertej":
		smithy.learn(self)
	hero.bag.append({"id": id, "from": ""})
	stat["loot"] += 1
	_float("%s  %d" % [GOODS[id]["name"], int(GOODS[id]["value"])], hero.pos + Vector2(-60, -90), Color("f4d03f"))


func _open_chest(p: Dictionary, by_hand := false) -> void:
	if p.has("man"):
		Koksaray.unlock(self, p)
		return
	var h := hero
	_sfx("chest", null)
	_sfx("coins", null)
	_fx_coins(p["pos"])
	p["taken"] = true
	p["locked"] = false
	stat["picks"] += 1
	if by_hand:
		Goals.Kin.count(self, "lock")
	if p["kind"] == "keychest" and town != null:
		_trophy(lvl.key)
	elif p.has("good"):
		_to_bag(p["good"])
		_say(String(p.get("tip", "")), 5.0)
	elif p["kind"] == "keychest":
		h.key = true
		var dgt: Dictionary = DTEXT[DISTRICTS[district]]
		_say(dgt["got"], 5.0)
		_float(dgt["got_float"], h.pos + Vector2(0, -90), Color("f4d03f"))
	else:
		var sum: int = Skills.coins(self, runes.coins(self, int(p["value"])))
		h.coins += sum
		if sum > 0:
			_float("+%d" % sum, h.pos + Vector2(0, -90), Color("f4d03f"))
	if String(p.get("blade", "")) != "":
		_find_blade(p["blade"])
		p["blade"] = ""
	if p.has("spill"):
		Spoils.burst(self, p)


# сдача добычи: всё, что вор вынес из района, переходит в тайник логова
# counts: это был выход на дело (считается вылазкой, двигает розыск и писца)
func _bank_loot(amount: int, counts := true) -> void:
	Pouch.home(self)             # донёс: материал записан сразу, даже если закрыть игру на экране добычи
	# Если в сумке нет места, донесённое оружие остаётся в отдельном слоте руки.
	stock_hand = {}
	if hero.weapon != null:
		if not pause.store_weapon(self, hero.weapon):
			_remember_stock_hand()
		hero.weapon = null
	stock_inv = hero.inv.duplicate(true)
	net.den.bring(self)
	if net.den.on(self):
		net.den.pocket(self, amount)
	else:
		var room := maxi(0, _bank_cap() - bank)
		bank_overflow = maxi(0, amount - room)
		bank += mini(amount, room)
	if counts:
		runs += 1
	for id in hero.food_loot:
		_to_larder(id)
	hero.food_loot = []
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
		if a.has("herd"):
			continue
		if a.get("own", false) or pen.size() < _pen_cap():      # свой зверь не убежит, даже если загон стал мал
			pen.append({"kind": a["kind"], "owner": a["owner"], "hid": int(a.get("hid", 0)), "lv": int(a.get("lv", 1)), "own": bool(a.get("own", false)), "with": bool(a.get("with", false))})
		else:
			scribe_news = (scribe_news + " " if scribe_news != "" else "") + "Животное некуда деть: %s убежал(а). Открой загон." % ANIMALS[a["kind"]]["name"].to_lower()
	hero.pets = []
	for lt in hero.letters:
		if not (lt in story["letters"]):
			story["letters"].append(lt)
	hero.letters = []
	# розыск: шумный забег поднимает, тихий опускает
	bounty.grow(amount + museum.worth - hero.purse_left if counts else 0, ever_chase or int(stat.get("caught", 0)) > 0, (2.0 if Fest.today(self) == "hayit" else 1.0) * Mask.gold_k())
	Mask.fresh()
	Robe.fresh()
	if not counts:
		pass
	elif ever_chase or int(stat.get("caught", 0)) > 0:
		heat += 1
	else:
		heat = maxi(0, heat - 1)
	# найденные клинки с вязью теперь твои: висят в логове, писец может их прочесть
	for b in hero.found:
		if not blades_own.has(b):
			blades_own[b] = {"read": false, "days": -1}
	hero.found = []
	if counts:
		_scribe_day()
	_save()


# ворота последнего района: добыча, трофеи прошлых районов, цель этого района и бонус за тишину
func _win() -> void:
	if lvl.key == "palace" and hero.key and pending_ending != "" and story.get("ending", "") == "":
		story["ending"] = pending_ending
	pending_ending = ""
	museum.keep(self)
	Yard.Market.home(self)
	var total := hero.coins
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
	museum.keep(self)
	Yard.Market.home(self)
	var total := hero.coins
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
	if e.job.get("dark", false):
		base *= 0.45          # фонарь разбит (weak.gd)
	if Prowl.fierce(e):
		base *= Prowl.KEEN
	return base * air.vision(self,e.pos) * Fest.dim(self, e.pos) * float(DIFFS[difficulty]["sight"]) * (1.0 + 0.04 * mini(heat,5))


# стража Регистана бдительнее: тревога растёт быстрее
func _vig() -> float:
	return (1.25 if DISTRICTS[district] == "registan" else 1.0) * float(DIFFS[difficulty]["gain"]) * (1.3 if alarm_t > 0.0 else 1.0)


# где фонарь дозорного: в руке сбоку, на высоте пояса
func _lantern_pos(e: Enemy) -> Vector2:
	var side := Vector2.from_angle(e.face + PI / 2.0)
	return e.pos + side * 18.0 + Vector2(0, -26)


func _vision(e: Enemy) -> float:
	if hero.dead or _hero_hidden() or e.job.has("paid") or e.job.get("rider", 0.0) > time:
		return 0.0
	var to := hero.pos - e.pos
	var d := to.length()
	var light := Sight.light(self, hero.pos)
	var vis := lerpf(0.32, 1.0, clampf(light * 1.5, 0.0, 1.0))
	if hero.sneaking and hero.moving:
		vis *= 0.8
	elif hero.sneaking:
		vis *= 0.65
	if hero.roll_t > 0.0:
		vis *= 1.2
	if Torch.lit(hero) and _sun_here() < 0.5:
		vis *= 1.35          # огонь в темноте видно издалека
	var above := Ropes.aloft(hero)
	if above:
		vis *= Ropes.SEEN        # вор на канате: наверх смотрят редко
	var rng := _sight(e) * vis
	var near := d < 80.0 and not above
	var ang := _angle_diff(e.face, to.angle())
	if near and ang > 2.5 and hero.sneaking:
		return 0.0
	if d > rng and not near:
		return 0.0
	if not near and ang > _fov_half(e):
		return 0.0
	if not _los(e.pos, hero.pos):
		return 0.0
	if not Sochki.heaps.is_empty() and not _is_civ(e) and Sochki.hides(self, e.pos, hero.pos):
		return 0.0
	return clampf((1.0 - d / maxf(rng, 1.0) * 0.6) * (0.5 + vis * 0.5), 0.15, 1.0)


# стражник далеко, вор ни в чём не замечен: взгляд всё равно ничего не решит (ниже see обнулят), и считать его не надо
func _calm(e: Enemy) -> bool:
	return Witness.law(self) and not e.gang and e.state != "chase" and e.pos.distance_to(hero.pos) > 150.0 and not Witness.aware(self, e) and not Witness.deed(self) and not _trespass()


# За краем экрана мирные люди живут через три кадра на четвёртый, зато сразу за все четыре: в городе тихо, а кадр легче.
const NAP_STATES := ["patrol", "look", "walk", "idle", "listen", "watch", "busy", "cell", "perform", "shop"]
func _drowsy(e: Enemy) -> bool:
	return live and town != null and not net.there and not wanted and not e.dead and e.state in NAP_STATES and e.alert <= 0.0 and e.stun <= 0.0 \
		and e.windup <= 0.0 and e.swing <= 0.0 and e.type != "hound" and e.kb.length_squared() < 25.0 and not _in_view(e.pos, 260.0) \
		and (e.job.is_empty() or not ["run", "rope", "brain", "soaked", "bogged", "hand"].any(func(k): return e.job.has(k)))


func _update_enemy(e: Enemy, dt: float) -> void:
	e.stagger_t=maxf(0,e.stagger_t-dt)
	e.t += dt
	e.flash = maxf(0.0, e.flash - dt)
	e.jump = maxf(0.0, e.jump - dt)
	if e.kb.length() > 5.0:
		e.pos = _slide(e.pos, e.kb * dt, 13.0)
		e.kb *= maxf(0.0, 1.0 - dt * 10.0)
	if e.dead:
		e.dead_t += dt
		if e.job.has("faint"):
			e.job["faint"] -= dt
			if e.job["faint"] <= 0.0:
				_wake(e)
		return
	if e.job.has("soaked"):
		Ropes.tick(self, e, dt)
	if e.job.has("rope"):
		Ropes.guard(self, e, dt)      # на канате своя жизнь
		return
	e.cd = maxf(0.0, e.cd - dt)
	e.moving = false
	e.over_t = maxf(0.0, e.over_t - dt)
	if e.stun > 0.0:
		e.stun -= dt
		return
	if e.over_t > Leaps.FOOLED - Leaps.LOST:
		return
	if e.type == "merchant":
		_update_merchant(e, dt)
		return
	if e.type == "citizen":
		_update_citizen(e, dt)
		return
	if e.job.has("brain"):
		e.job["brain"].call(self, e, dt * Wash.fury(self, e))     # джинн (jinn.gd)
		return
	e.brk_t = maxf(0.0, e.brk_t - dt)
	if Pets.busy(self, e, dt):
		return
	if e.type == "hound":
		_update_hound(e, dt)
		return
	if not e.gang:
		_check_bodies(e)
	var see := 0.0 if _calm(e) else _vision(e)
	if Robe.fooled(self, e):      # чужой халат: издали вора не узнать (robe.gd)
		see = 0.0
	# чутьё на близкого героя в погоне
	if e.state == "chase":
		_update_chase(e, dt, see)
		return
	var gain := 1.9 * _vig()
	if see > 0.0 and Dress.Plain.fooled(self, e):      # в простой одежде на своём месте замечают не все
		see = 0.0
	if see > 0.0 and Taken.kin(self, e) and not _crime_now() and e.pos.distance_to(hero.pos) > 40.0:
		see = 0.0
	if see > 0.0 and Hush.Prank.dull(self, e):
		see = 0.0
	var pact: bool = night.pact(self, e)      # дэв рядом: страже не до вора (night.gd)
	if pact:
		if _crime_now():
			gain *= 2.5
		else:
			see = 0.0
	elif _wearing("uniform") and not hero.burned and not wanted and not _crime_now() and not e.gang:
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
	var law := Witness.law(self) and not e.gang
	if law:
		# пока вор ничего не сделал, он прохожий и днём, и ночью (witness.gd)
		if Witness.aware(self, e) or Witness.deed(self):
			gain *= 2.5
		else:
			if bounty.known(self, e, see, dt) or Witness.shoo(self, e, see, dt):
				return
			see = 0.0
	elif _is_day() and not e.gang:
		# днём вор для стражи прохожий: тревогу поднимает только кража или драка на глазах
		if not wanted and not _crime_now():
			if not _trespass():
				if bounty.known(self, e, see, dt):
					return
				see = 0.0
		else:
			gain *= 2.5
	# второй вор: если его видно лучше, стражник следит за ним
	e.chase_p2 = false
	var see2 := _vision_p2(e)
	if (_is_day() or pact or law) and not wanted and (p2 == null or p2["steal"] == null):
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
		e.alert = minf(1.2, e.alert + see * dt * gain * (1.0 - 0.12 * _up("gaze")))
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
				if arrived or _jammed(e):
					e.look_t = 2.2
		"search":
			if e.look_t > 0.0 and e.pos.distance_to(e.last_seen) < 60.0:
				e.look_t -= dt
				e.face += dt * 1.8
				if e.look_t <= 0.0:
					e.state = "patrol"
					e.alert = 0.0
			elif e.look_t > 0.0 and _jammed(e):
				# до того места дороги нет: осмотрелся у стены и ушёл
				e.look_t -= dt
				e.face += dt * 1.8
				if e.look_t <= 0.0:
					e.state = "patrol"
					e.alert = 0.0
			else:
				_follow(e, e.last_seen, 105.0, dt)
				if (e.pos.distance_to(e.last_seen) < 60.0 or _jammed(e)) and e.look_t <= 0.0:
					e.look_t = 3.5


const Stroll := preload("res://stroll.gd")
const Sight := preload("res://sight.gd")
const NewArms := preload("res://newarms.gd")
const FoeArms := preload("res://foe_arms.gd")

func _patrol(e: Enemy, dt: float) -> void:
	if e.wps.size() <= 1:
		Stroll.post(self, e)      # постовой обходит свой угол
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
	if arrived or _jammed(e):
		e.jam_t = 0.0
		e.wpi = (e.wpi + 1) % e.wps.size()
		e.state = "look"
		e.wait = 1.2 + randf() * 0.8


const JAM := 1.0        # столько толкается в стену, потом стоит и смотрит
const JAM_WAIT := 4.0   # потом пробует снова: вдруг дверь открыли

# упёрся: дороги к цели нет
func _jammed(e: Enemy) -> bool:
	return e.jam_t > JAM


# движение по пути к точке; true, если пришёл
func _follow(e: Enemy, target: Vector2, speed: float, dt: float) -> bool:
	if e.pos.distance_to(target) < 22.0:
		return true
	speed *= Sochki.mud(self, e) * Oils.drag(e)
	var goal := lvl.tile_of(target)
	e.repath -= dt
	if goal != e.path_goal or e.repath <= 0.0:
		e.path = lvl.path(e.pos, target)
		e.path_i = 1
		if goal != e.path_goal:
			e.jam_t = 0.0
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
	if e.jam_t > JAM:
		e.moving = false
		e.jam_t += dt
		if e.jam_t > JAM + JAM_WAIT:
			e.jam_t = 0.0
		return false
	var np := _slide(e.pos, dir * speed * dt, 13.0)
	e.moving = e.pos.distance_to(np) > 0.05
	e.pos = np
	if e.pos.distance_to(e.jam_at) > 8.0:
		e.jam_at = e.pos
		e.jam_t = 0.0
	else:
		e.jam_t += dt
	e.face = lerp_angle(e.face, dir.angle(), minf(1.0, dt * 9.0))
	return false


# бежит прочь. Упёрся в стену или прилавок — сворачивает вдоль, а не толкается в них
func _run_off(e: Enemy, away: Vector2, speed: float, dt: float) -> void:
	var side: float = e.job.get("veer", 0.0)
	e.job["veer_t"] = float(e.job.get("veer_t", 0.0)) - dt
	if e.job["veer_t"] <= 0.0:
		side = 0.0
	for turn: float in [side, 0.0, 0.7, -0.7, 1.4, -1.4]:
		var dir := away.rotated(turn)
		var np := _slide(e.pos, dir * speed * dt, 13.0)
		if np.distance_to(e.pos) > speed * dt * 0.75:
			if turn != side:
				e.job["veer"] = turn
				e.job["veer_t"] = 0.6
			e.pos = np
			e.moving = true
			e.face = lerp_angle(e.face, dir.angle(), minf(1.0, dt * 12.0))
			return
	e.moving = false


func _update_chase(e: Enemy, dt: float, see: float) -> void:
	if e.chase_p2:
		_update_chase_p2(e, dt)
		return
	if hero.rope != null and Ropes.hunt(self, e, dt):
		return
	var to := hero.pos - e.pos
	var d := to.length()
	var hidden := _hero_hidden() or Robe.fooled(self, e)
	var dust: float = air.dust(self, hero.pos)       # в песчаной буре вора теряют быстрее и бегут за ним тяжелее
	if see > 0.0 or (d < 110.0 - 50.0 * dust and not hidden):
		e.last_seen = hero.pos
		e.unseen = 0.0
	else:
		e.unseen += dt
		# вор в укрытии: стражник быстро теряет его и начинает искать там, где видел
		if e.unseen > (1.6 if hidden else lerpf(4.0, 1.2, dust)):
			e.state = "search"
			e.look_t = 0.0
			e.alert = 0.6
			e.path_goal = Vector2i(-1, -1)
			if hidden or dust > 0.4:
				_float(["Куда он делся?", "Где он?!", "Только что был здесь..."][randi() % 3], e.pos + Vector2(-60, -100), Color("ffd08a"))
			return
	if e.windup > 0.0:
		e.windup -= dt
		FoeArms.aim(self, e)
		e.face = lerp_angle(e.face, e.atk_dir.angle(), minf(1.0, dt * 4.0))
		if e.windup <= 0.0:
			_enemy_strike(e)
		return
	if e.swing > 0.0:
		e.swing -= dt
		return
	if e.type == "archer" and e.armed:
		var los_ok := _los(e.pos, hero.pos)
		if d < 190.0 and los_ok and not Moves.aimed(self, e):
			var away := (e.pos - hero.pos).normalized()
			_run_off(e, away, 120.0, dt)
			e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 9.0))
		elif d > 440.0 or not los_ok:
			_follow(e, e.last_seen, 125.0, dt)
		else:
			e.face = lerp_angle(e.face, to.angle(), minf(1.0, dt * 9.0))
		if los_ok and not hidden and d < 480.0 and e.cd <= 0.0:
			e.windup = FoeArms.up(e, 0.7)
			e.atk_dir = to.normalized()
			e.cd = FoeArms.cd(e, 1.6) if not Prowl.fierce(e) else 1.3
		return
	if FoeArms.again(self, e, d):
		return
	var reach := FoeArms.far(e, 108.0 if e.type == "watch" else 120.0) if e.armed else 62.0
	if d < reach and not hidden and _los(e.pos, hero.pos) and e.cd <= 0.0:
		e.windup = (FoeArms.up(e, 0.5) if e.armed else 0.32) * (Prowl.QUICK if Prowl.fierce(e) else 1.0)
		e.atk_dir = to.normalized()
		e.cd = FoeArms.cd(e, 1.0)
		return
	_follow(e, e.last_seen if see <= 0.0 else hero.pos, (118.0 if e.type == "shield" else 148.0) * FoeArms.pace(e) * (1.0 - 0.12 * dust) * (Prowl.FAST if Prowl.fierce(e) else 1.0), dt)


func _clash(at: Vector2, angle: float):
	if at.distance_to(hero.pos) < 130.0:
		net.acts.tell(self, "clash", "", at, angle)
	_impact(0.03)
	strikes.append({"k":"clash","t":0.24,"p":at,"a":angle,"r":0.0,"c":Color("fff0a8")})
	juice.sparks(at, angle, 18)
	fx.clash(at, angle)
	juice.star(at, 34.0)
	juice.bump(Vector2.from_angle(angle), -5.0)
	_flash(at, 210.0, 1.1, 0.16, Color(1.0, 0.72, 0.38))
	_sfx("clash",at)


func _parry(e: Enemy) -> bool:
	var h := hero
	if not e.armed or h.dead or h.inv_t>0 or h.atk_hit or h.atk_t<=0 or h.atk_dur-h.atk_t>0.13:
		return false
	if _weapon_def().spr not in ["sickle","sword","shamshir","bl_sabre","dagger","pchak","bl_pchak","bl_star","twin","kard","staff"]:
		return false
	var toward := e.pos-h.pos
	if _angle_diff(h.face,toward.angle())>0.88: return false
	_clash(h.pos+toward*0.5+Vector2.UP*42,h.face)
	e.stun = maxf(e.stun,0.65)
	e.windup = 0.0
	e.swing = 0.0
	e.kb = toward.normalized()*110
	h.parried = true
	h.inv_t = 0.16
	_float("Парирование!",h.pos+Vector2(-46,-100),Color("ffe199"))
	return true


func _enemy_strike(e: Enemy) -> void:
	e.swing = 0.3
	if FoeArms.strike(self, e):
		return
	if e.type == "archer" and e.armed:
		projs.append({"pos": e.pos + e.atk_dir * 22.0 + Vector2(0, -20), "vel": e.atk_dir * 440.0, "dmg": 1, "own": "enemy", "kind": "arrow", "life": 1.6})
		fx.twang(e.pos + e.atk_dir * 26.0 + Vector2(0, -20), e.atk_dir.angle())
		return
	var reach := (116.0 if e.type == "watch" else 130.0) if e.armed else 70.0
	fx.jab(self, e, reach)
	var to := hero.pos - e.pos
	if to.length() < reach + 12.0 and _angle_diff(e.atk_dir.angle(), to.angle()) < (0.6 if e.armed else 0.9):
		if net.swapped:
			net.men.reached(self, e)
		else:
			_struck(e)


# удар стражника дошёл до вора
func _struck(e: Enemy) -> void:
	if _parry(e):
		return
	# до вора на стене, верхом на големе и в укрытии руки не дотянутся: монеты целы
	var far: bool = GolemRide.on(hero) or Leaps.Walls.safe(self, e.pos) or _in_cover() or Ward.covers(self, e.pos)
	if e.gang and hero.coins > 0 and hero.inv_t <= 0.0 and not hero.dead and not far:
		var take := mini(hero.coins, 8 + randi() % 10)
		_pay(take)
		e.loot += take
		_float("Отобрал %d монет" % take, hero.pos + Vector2(-60, -120), Color("ffb07a"))
	_hurt_hero(1, e.pos)


func _update_projs(dt: float) -> void:
	# Короткие шаги исключают пролёт пули через цель при просадке кадров.
	for p in projs:
		if p["own"] == "hero" and not p.has("runes"):
			p["runes"] = Oils.load_shot(self, hero.runes.duplicate())      # руны и смазка того оружия, что выстрелило
	var steps := maxi(1,ceili(dt*1050.0/15.0))
	for step in steps:
		_projectile_step(dt/steps)
	fx.by = ""

# высокая сплошная колонна (не ящик и не бочка: через них снаряд перелетает)
func _in_pillar(at: Vector2) -> bool:
	for pr in props:
		if pr["name"] == "pillar":
			for c in pr["cols"]:
				if at.distance_to(pr["pos"] + c[0]) < float(c[1]):
					return true
	return false


# между точками стоит колонна
func _pillared(a: Vector2, b: Vector2) -> bool:
	for pr in props:
		if pr["name"] == "pillar":
			for c in pr["cols"]:
				var at: Vector2 = pr["pos"] + c[0]
				if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < float(c[1]) * 0.8:
					return true
	return false


func _projectile_step(dt: float) -> void:
	for p in projs:
		p["pos"] += p["vel"] * dt
		p["life"] -= dt
		var t := lvl.tile_of(p["pos"])
		if _in_pillar(p["pos"]):
			p["life"] = 0.0
			_sfx("stick", p["pos"], -4.0)
			juice.dust(p["pos"] + Vector2(0, -float(p.get("lift", 0.0))), 3)
			continue
		if p.kind=="bolt":
			var axis:Vector2=p.vel.normalized()
			var point:Vector2=p.pos+Vector2.UP*p.lift
			for pr in props:
				if pr.name not in ["crate","barrel"] or not _fragile(pr): continue
				if p.pos.distance_squared_to(pr.pos)>484: continue
				_scar(point,axis)
				_sfx("stick",p.pos)
				juice.chips(point,7,[Color("bd8344"),Color("f6cf8c")],-axis,0.6,2.0)
				p.life=0
				break
			if p.life<=0: continue
		if not lvl.is_floor(t.x, t.y):
			if p.kind=="bolt":
				var point:Vector2=p.pos+Vector2.UP*p.lift
				juice.chips(point,5,[Color("b1a696"),Color("87796d")],-p.vel.normalized(),0.55,1.5)
				juice.dust(point,4)
			fx.wall(self, p)
			if p["kind"] != "stone":
				_sfx("stone_hit" if p["kind"] == "ball" else "stick", p["pos"], 0.0 if p["own"] == "hero" else -4.0)
			p["life"] = 0.0
			if p["kind"] == "stone":
				# стук камня о стену: стража идёт проверить
				var back: Vector2 = p["pos"] - (p["vel"] as Vector2).normalized() * 30.0
				_noise(back, 5.0)
				_sfx("stone_hit", back, 0.0)
				juice.chips(back, 5, [Color("a89a86"), Color("7f7264")], -(p["vel"] as Vector2).normalized(), 0.7, 3.0)
				juice.dust(back, 3)
			continue
		if p["own"] == "hero" and p["kind"] in ["stone", "ball"]:
			# камень разбивает кувшин или горшок и падает; ящикам он не страшен
			for pr in props:
				if pr["name"] in ["urn", "plant"] and _fragile(pr) and (pr["pos"] + Vector2(0, -12)).distance_to(p["pos"]) < 17.0:
					_smash(pr, (p["vel"] as Vector2).normalized())
					p["life"] = 0.0
					break
			if p["life"] <= 0.0:
				continue
		if p["own"] == "hero":
			var in_hand: Dictionary = hero.runes
			hero.runes = p.get("runes", in_hand)
			for e: Enemy in enemies:
				if e.dead or e.job.has("jug") and e.job.get("step", "") == "smoke":
					continue
				var lift: float = p.get("lift", 0.0)
				var body: Vector2 = deep.Foes.Ajdaha.near(e, p["pos"]) if e.job.has("chain") else e.pos
				var hit: bool = (body + Vector2(0, -22)).distance_to(p["pos"]) < 20.0
				if lift > 0.0:
					# прицельный выстрел: попадание в любую часть тела, от ног до шапки
					var at: Vector2 = p["pos"] + Vector2(0, -lift)
					hit = Geometry2D.get_closest_point_to_segment(at, body + Vector2(0, -60), body + Vector2(0, -8)).distance_to(at) < 19.0
				if gorge.on:
					hit = e.pos.distance_to(p["pos"]) < 20.0 + float(e.job.get("girth", 0.0))
				if hit:
					fx.by = fx.WAY.get(p["kind"], "")
				if hit and p["kind"] == "stone" and e.job.get("bossy", false) and Crew.swats(self, p, e):
					p["life"] = 0.0
					break
				if hit and p.has("arm"):
					NewArms.hits(self, p, e)
					break
				if hit and p.has("feat"):
					if e in p["past"] or Feats.flies(self, p, e): continue
					break
				if hit and p.kind=="bolt":
					if p.pierced==e: continue
					var flight: Vector2 = p.vel.normalized()
					var stop: bool = p.pierced!=null or _shield_blocks(e,flight)
					if not _shield_blocks(e,flight):
						e.stagger_t=0.16
						_impact(0.03)
					_hurt_enemy(e,p.dmg,flight,0.0)
					if stop:
						p.life = 0.0
						break
					p.pierced = e
					p.dmg = maxi(1,p.dmg-1)
					continue
				if hit:
					p["life"] = 0.0
					var unaware: bool = e.state != "chase" and e.alert < 0.95
					if e.job.has("fool") and p["kind"] in ["stone", "ball"] and Fool.pelt(self, e):
						pass       # дэв решил, что камень кинул стражник
					elif p["kind"] == "stone" and _shield_blocks(e, (p["vel"] as Vector2).normalized()):
						_hurt_enemy(e, int(p["dmg"]), (p["vel"] as Vector2).normalized(), 0.0)      # звякнул о щит
					elif p["kind"] == "stone":
						Weak.stone(self, e)
						# камень оглушает; в погоню стражник бросается, только если уже видел вора
						e.stun = maxf(e.stun, float(p.get("stun", 1.6)))
						e.windup = 0.0
						e.flash = 0.18
						_sfx("hit_blunt", e.pos, -3.0)
						if not e.job.get("big", false):      # великана камнем не оглушить
							_float("Оглушён", e.pos + Vector2(-30, -90), Color("cfe8ff"))
						if not unaware:
							_hurt_enemy(e, int(p["dmg"]), p["vel"].normalized(), float(p.get("stun", 1.6)))
						else:
							e.alert = maxf(e.alert, 0.5)
							e.last_seen = hero.pos
					else:
						_hurt_enemy(e, Feats.hidden(self, p, e, unaware), p["vel"].normalized(), 0.0)
					if p["kind"] == "stone":
						Feats.hop(self, p, e)
					break
			if is_same(hero.runes, p.get("runes")):
				hero.runes = in_hand
		elif p["own"] != "friend":
			if (hero.pos + Vector2(0, -22)).distance_to(p["pos"]) < 18.0 and (hero.roll_t <= 0.0 or hero.dodge in ["rush", "wallrun"]) and not _in_cover():
				p["life"] = 0.0
				_hurt_hero(int(p["dmg"]), p["pos"] - p["vel"])
	for p in projs:
		if p["life"] <= 0.0:
			NewArms.ends(self, p)
	projs = projs.filter(func(p): return p["life"] > 0.0)


# ---------- свет ----------

const FIRE := Color(1.0, 0.60, 0.27, 1.0)
const HONEY := Color(1.0, 0.78, 0.45, 1.0)
var dyn_lights: Array = []   # движущийся свет этого кадра: [экранная точка с радиусом и силой, цвет]

const Relight := preload("res://relight.gd")      # один светильник: кусок света в стороне от кадра
var light_map: ImageTexture                       # карта света дома или подземелья, в городе её ведёт town
func _bake_light() -> void:
	Relight.drop()
	light_map = null
	light_mat.set_shader_parameter("world", Vector2(lvl.W, lvl.H) * TS)
	if town != null:
		var m: Dictionary = town.start_light()
		light_mat.set_shader_parameter("baked", m["map"])
		light_mat.set_shader_parameter("solid", m["solid"])
		light_img = town.light_im
		return
	var r: Dictionary = load("res://lightmap.gd").new().build(self)
	light_mat.set_shader_parameter("baked", r["map"])
	light_mat.set_shader_parameter("solid", r["solid"])
	light_map = r["map"]
	light_img = light_map.get_image()


# Ночью луна красит всё в синий. Людям возвращаем их цвета: лицо, чалма и халат узнаются и в тени,
# а у огня поправка тает, чтобы одежда не выгорала. k — насколько рядом огонь.
var light_img: Image
func _skin_light(at: Vector2) -> Color:
	var night: float = 1.0 - minf(1.0, air.sun * 1.6)
	if night <= 0.0 or mode == "lair" or light_img == null:
		return Color.WHITE
	var x := clampi(int(at.x / 12.0), 0, light_img.get_width() - 1)
	var y := clampi(int(at.y / 12.0), 0, light_img.get_height() - 1)
	var m := light_img.get_pixel(x, y)
	var k := clampf((m.r * 1.2 + m.g + m.b) * 1.5, 0.0, 1.0)
	return Color.WHITE.lerp(Color(1.56, 1.36, 1.14).lerp(Color(1.12, 1.08, 1.05), k), night)


# свет неба: ночью луна, на заре розовый, днём солнце, на закате медь; в непогоду тусклее и серее
var AIR := {"bazaar": Color(1.12, 1.02, 0.86), "registan": Color(0.99, 1.01, 1.04), "mahalla": Color(1.06, 1.03, 0.90), "shahizinda": Color(0.88, 1.08, 1.08), "palace": Color(1.22, 0.94, 0.90)}
const HEARTH := {"bazaar": Color(1.0, 0.62, 0.27), "registan": Color(1.0, 0.68, 0.36), "mahalla": Color(1.0, 0.60, 0.26), "shahizinda": Color(1.0, 0.70, 0.40), "palace": Color(1.0, 0.55, 0.22)}
var own_air := Color.WHITE
func _sky_light() -> Color:
	if lvl != null and lvl.key == "deep":
		# под землёй неба нет: еле видный отсвет камня в цвет яруса, остальное — огонь
		var hue: Array = _palette()["air"]
		return Color(hue[0], hue[1], hue[2]) * Color(0.85, 0.98, 1.22) * Torch.DARK
	var sun: float = air.sun
	var moon := Color(0.42, 0.51, 0.90)
	if lvl != null and lvl.season == 3:
		moon = Color(0.46, 0.53, 0.74)     # снег и так светлый: синевы меньше
	var noon := Color(1.05, 1.01, 0.93)
	var gold := Color(1.10, 0.80, 0.60)
	var c := moon.lerp(noon, smoothstep(0.0, 0.75, sun)).lerp(gold, air.amber * 0.8)
	# у каждого района свой воздух: Базар золотой, Регистан синий, дворец красно-золотой
	var own: Color = AIR.get(DISTRICTS[district], Color.WHITE)
	if grade_on and _palette() != Palettes.PLAIN:
		var tint: Array = _palette()["air"]
		own = own.lerp(Color(tint[0], tint[1], tint[2]), 1.0 - sun if lvl.key != "deep" else 1.0)
	if town != null:
		# на границе мест воздух меняется плавно
		own_air = own_air.lerp(own, 0.03)
		own = own_air
	own = own.lerp(Color.WHITE, 0.45 * sun)
	c = Color(c.r * own.r, c.g * own.g, c.b * own.b)
	return c.lerp(Color(0.62, 0.68, 0.80) * (0.62 + 0.38 * sun), 0.55 * air.strength).lerp(Color(1.25, 1.35, 1.6), Skies.flash() * 0.8)


func _update_lights() -> void:
	Relight.tick(self)
	var home := mode == "lair"
	var sun: float = air.sun if not houses.on or Bosses.F.is_empty() else 0.0      # в зале босса светят только лампы
	light_mat.set_shader_parameter("time", fmod(time, 600.0))
	light_mat.set_shader_parameter("cam", Vector2.ZERO if home else cam_view)
	light_mat.set_shader_parameter("zoom", zoom)
	light_mat.set_shader_parameter("map_on", 0.0 if home else 1.0)
	light_mat.set_shader_parameter("vignette", 0.42 if home else lerpf(0.32, 0.16, sun))
	light_mat.set_shader_parameter("night", 1.0 if home or lvl.key == "deep" else 1.0 - sun)
	if home:
		light_mat.set_shader_parameter("sky", Vector3(0.46, 0.36, 0.42))
		_lair_lights()
		return
	var sky := _sky_light() if sun > 0.0 or Bosses.F.is_empty() else Bosses.sky()
	light_mat.set_shader_parameter("sky", Vector3(sky.r, sky.g, sky.b))
	var roof: Color = Color(0.36, 0.34, 0.52).lerp(Color(0.70, 0.62, 0.60), sun) if lvl.key != "deep" else sky
	light_mat.set_shader_parameter("shade", Vector3(roof.r, roof.g, roof.b))
	light_mat.set_shader_parameter("fire", HEARTH.get(DISTRICTS[district], Color(1.0, 0.60, 0.27)))
	var day := 1.0 - 0.62 * (sun if lvl.key != "deep" else 0.0)
	light_mat.set_shader_parameter("power", Vector3(1.25 * day, 1.05 * day, 0.95 * (1.0 - sun)))
	# в карте лежит всё неподвижное, здесь только то, что ходит и летает
	dyn_lights = []
	for e: Enemy in enemies:
		if e.type == "watch" and not e.dead and not e.job.get("dark", false):
			var at := _lantern_pos(e) - cam_view
			if at.x > -300.0 and at.x < 1580.0 and at.y > -300.0 and at.y < 1020.0:
				dyn_lights.append([Vector4(at.x, at.y + 20.0, 230.0, 0.85 * (0.94 + 0.06 * sin(time * 11.0 + e.pos.x))), HONEY])
	# вещи со своим светом: джинн, огонёк, угли. glow() отдаёт [место, радиус, сила, цвет] или пусто
	for q in props:
		if q.has("glow"):
			var gl: Array = q["glow"].call()
			if not gl.is_empty() and _in_view(gl[0], gl[1]):
				var gp: Vector2 = gl[0] - cam_view
				dyn_lights.append([Vector4(gp.x, gp.y, gl[1], gl[2]), Color(gl[3], 0.0)])
	var hp := hero.pos - cam_view
	if lvl.key == "deep":
		for e: Enemy in enemies:
			if e.job.get("kind", "") == "spark" and not e.dead:
				dyn_lights.append([Vector4(e.pos.x - cam_view.x, e.pos.y - cam_view.y - 34.0, 150.0, 0.8), Color(1.0, 0.62, 0.3, 0.0)])
			elif e.job.get("kind", "") == "marid" and not e.dead:
				# старший джинн светится сам: спокойный голубым, разъярённый лиловым
				var mad: bool = deep.Foes.rage(e)
				var glow: float = (1.15 if e.job["step"] in ["wind", "burn", "lift"] else 0.85) + 0.08 * sin(time * 6.0)
				dyn_lights.append([Vector4(e.pos.x - cam_view.x, e.pos.y - cam_view.y - 70.0, 250.0, 0.35 if e.job["step"] == "jug" else glow), Color(0.95, 0.6, 1.0, 0.0) if mad else Color(0.6, 0.85, 1.0, 0.0)])
			elif e.job.has("chain") and not e.dead:
				deep.Foes.Ajdaha.lights(self, e, dyn_lights)
			elif e.job.has("knight") and not e.dead:
				deep.Foes.Knight.lights(self, e, dyn_lights)
			elif e.job.has("witch") and not e.dead:
				deep.Foes.Nigora.lights(self, e, dyn_lights)
			elif deep.Foes.Depths.mine(e.job.get("kind", "")) and not e.dead:
				var own: Array = deep.Foes.Depths.light(e)
				dyn_lights.append([Vector4(own[0].x - cam_view.x, own[0].y - cam_view.y, own[1], own[2]), Color(own[3], 0.0)])
			elif e.job.get("kind", "") == "bones" and not e.dead:
				# холодный отсвет от горящих глаз: кости видно и там, куда не достаёт факел. На заметность вора не влияет
				var low: bool = e.job["step"] == "bones"
				var beat: float = 0.92 + 0.08 * sin(time * 7.0 + e.pos.x)
				var ahead := Vector2(cos(e.face) * 16.0, sin(e.face) * 6.0) if not low else Vector2.ZERO
				dyn_lights.append([Vector4(e.pos.x + ahead.x - cam_view.x, e.pos.y + ahead.y - cam_view.y - (12.0 if low else 36.0), 88.0, (0.4 if low else 0.85) * beat), Color(0.5, 0.95, 0.9, 0.0)])
	else:
		dyn_lights.append([Vector4(hp.x, hp.y - 24.0, 150.0, 0.40), Color(0.86, 0.84, 0.92, 0.0)])
	Prowl.lights(self, dyn_lights)
	Bosses.lights(self, dyn_lights)
	Mate.lights(self, dyn_lights)
	torch.lights(self, dyn_lights)
	Oils.lights(self, dyn_lights)
	net.lights(self, dyn_lights)
	for p in projs:
		var pp: Vector2 = p["pos"] - cam_view
		dyn_lights.append([Vector4(pp.x, pp.y, 70.0, 0.35), Color(1.0, 0.85, 0.6, 0.0)])
	for f in flashes:
		var fp: Vector2 = f["pos"] - cam_view
		dyn_lights.append([Vector4(fp.x, fp.y, f["r"], f["k"] * f["t"] / f["life"]), f["col"]])
	_push_lights(dyn_lights)
	_people_light()
	_grade()


# палитры мест (palettes.gd): карта цветов на весь город, в подземелье свой цвет у каждых трёх ярусов
const Palettes := preload("res://palettes.gd")
var grade_on := true
var grade_at := ""
func _palette() -> Dictionary:
	if not grade_on or houses.on:
		return Palettes.PLAIN
	if lvl.key == "deep":
		return deep.theme()["pal"]
	return Palettes.of(lvl)


func _grade() -> void:
	var q := _palette()
	var id := "town" if town != null and lvl == town else "%s:%s" % [lvl.key, q["fog"]]
	if not grade_on or houses.on:
		id = "off"
	if grade_at != id:
		grade_at = id
		grade_mat.set_shader_parameter("grade", 0.0 if id == "off" else 1.0)
		if id == "off":
			puddles.pool.modulate = Color.WHITE
			return
		grade_mat.set_shader_parameter("zones", Palettes.town_map(town) if id == "town" else Palettes.flat(q))
		grade_mat.set_shader_parameter("houses", Palettes.house_mask(town) if id == "town" else null)
		grade_mat.set_shader_parameter("world", Vector2(lvl.W, lvl.H) * TS)
	if id == "off":
		return
	grade_mat.set_shader_parameter("baked", light_mat.get_shader_parameter("baked"))
	grade_mat.set_shader_parameter("night", 1.0 - air.sun)
	grade_mat.set_shader_parameter("snow", 1.0 if lvl.season == 3 and id == "town" else 0.0)
	grade_mat.set_shader_parameter("time", fmod(time, 600.0))
	var wet := Color.WHITE.lerp(Color(q["fog"]) * 1.4, 0.7 * lerpf(q["k"][0], q["k"][1], 1.0 - air.sun))
	puddles.pool.modulate = puddles.pool.modulate.lerp(Color(wet, 1.0), 0.05)


# откуда светит на людей: солнце идёт по небу, ночью луна, рядом факелы, фонари и окна
func _people_light() -> void:
	var list := []
	var fire: Color = HEARTH.get(DISTRICTS[district], Color(1.0, 0.60, 0.27))
	var day := 1.0 - 0.8 * (air.sun if lvl.key != "deep" else 0.0)
	for t: Vector2 in lvl.torches:
		if _in_view(t, 260.0):
			list.append([Vector4(t.x, t.y + 34.0, 330.0, 1.0 * day), fire])
	for l: Vector4 in lamps:
		if _in_view(Vector2(l.x, l.y), 260.0):
			list.append([Vector4(l.x, l.y + 24.0, l.z, l.w * day), HONEY])
	for q in dyn_lights:
		if q[0].z > 160.0:
			list.append([Vector4(q[0].x + cam_view.x, q[0].y + cam_view.y, q[0].z, q[0].w * day), q[1]])
	if list.size() > 12:
		var mid := cam_view + Vector2(640, 360)
		list.sort_custom(func(a, b): return Vector2(a[0].x, a[0].y).distance_squared_to(mid) < Vector2(b[0].x, b[0].y).distance_squared_to(mid))
		list.resize(12)
	var at := PackedVector4Array()
	var tint := PackedColorArray()
	for k in 12:
		at.append(list[k][0] if k < list.size() else Vector4(0, 0, 1, 0))
		tint.append(Color(list[k][1], 1.0) if k < list.size() else Color.BLACK)
	people_mat.set_shader_parameter("fires", at)
	people_mat.set_shader_parameter("glows", tint)
	people_mat.set_shader_parameter("count", list.size())
	# утром солнце справа, к вечеру слева; луна стоит слева
	var hour := _clock_hours()
	var side := clampf((13.0 - hour) / 7.0, -1.0, 1.0) * 0.8
	var dir := Vector3(-0.5, 0.62, 0.6).lerp(Vector3(side if absf(side) > 0.12 else -0.12, 0.62, 0.66), smoothstep(0.1, 0.6, air.sun))
	people_mat.set_shader_parameter("sky", dir.normalized())
	people_mat.set_shader_parameter("sky_k", lerpf(0.75, 1.0, air.sun))


# короткие вспышки: искры клинков, выстрел, колокол
var flashes: Array = []
func _flash(at: Vector2, r: float, k: float, life: float, col: Color) -> void:
	flashes.append({"pos": at, "r": r, "k": k * float(Opt.v["flash"]), "t": life, "life": life, "col": Color(col, 0.0)})


func _push_lights(list: Array) -> void:
	var arr := PackedVector4Array()
	var tints := PackedVector4Array()
	for it in list.slice(0, 24):
		arr.append(it[0])
		var c: Color = it[1]
		tints.append(Vector4(c.r, c.g, c.b, c.a))
	light_mat.set_shader_parameter("light_count", arr.size())
	while arr.size() < 24:
		arr.append(Vector4(0, 0, 1, 0))
		tints.append(Vector4.ZERO)
	light_mat.set_shader_parameter("lights", arr)
	light_mat.set_shader_parameter("tints", tints)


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


func _spr_rig(style: String, face: float, anim: String, frame: int, pos: Vector2, mod: Color = Color.WHITE, step_dir := Vector2.ZERO, gait := "stride", phase := 0) -> void:
	var df := Pix.Thief.facing(Vector2.from_angle(face))
	# ночью люди чуть светлее мостовой: силуэт и лицо читаются и в тени
	var lift := _skin_light(pos)
	mod = Color(mod.r * lift.r, mod.g * lift.g, mod.b * lift.b, mod.a)
	var shine: bool = mode != "lair" and puddles.near(pos) and air.outside(self, pos)
	if not step_dir.is_zero_approx():
		# Ступни направлены по ходу движения, оружие и голова следуют за прицелом.
		var feet := Pix.Thief.facing(step_dir)
		Pix.spr(world,"rig:%s:%s:feet_%s"%[style,feet[0],gait],pos,3,phase,feet[1],mod)
		if shine:
			puddles.add("rig:%s:%s:feet_%s"%[style,feet[0],gait],pos,3,phase,feet[1],Color(mod,mod.a))
		anim = "upper_"+anim
	Pix.spr(world, "rig:%s:%s:%s" % [style, df[0], anim], pos, 3, frame, df[1], mod)
	if shine:
		puddles.add("rig:%s:%s:%s" % [style, df[0], anim], pos, 3, frame, df[1], mod)


func _in_view(p: Vector2, margin: float = 120.0) -> bool:
	var sp := p - cam
	return sp.x > -margin and sp.x < 1280.0 + margin and sp.y > -margin - 120.0 and sp.y < 720.0 + margin + 120.0


func _draw_floor() -> void:
	if mode in ["title", "name", "settings", "diff", "lair"]:
		return
	if town != null:
		town.draw_floor(self, floor_layer)
	else:
		floor_layer.draw_texture_rect(lvl.texture, Rect2(Vector2.ZERO, Vector2(lvl.W, lvl.H) * TS), false)
	air.ground(self, floor_layer)
	_ground_cracks(floor_layer)
	fx.draw_marks(self, floor_layer)
	parkour.draw_floor(self, floor_layer)
	torch.draw_floor(self, floor_layer)
	Oils.Art.low(self, floor_layer, Oils.marks)


# то, что отразится в воде этого кадра
func _mirror_prop(p: Dictionary) -> void:
	var nm: String = p["name"]
	if nm in ["stall", "lampstand", "pillar", "tut", "barrel", "hbarrel", "plant", "jug", "crate"] and puddles.near(p["pos"]) and air.outside(self, p["pos"]):
		var pos: Vector2 = p["pos"]
		if nm == "stall":
			var shop := Facades.stall(p, int(pos.x/48.0)%4)
			puddles.add("awning", pos + Vector2(0, 24), 3, int(pos.x / 48.0) % 4 * 8 + (32 if shop >= 0 else 0), false, Color(1, 1, 1, 0.9))
			puddles.add("stall", pos, 3, maxi(4, shop), false, Color(0.9, 0.9, 0.95, 0.9))
		else:
			puddles.add(nm, pos, 3, lvl.season if nm == "tut" else 0, false, Color(0.95, 0.95, 1.0, 0.9))


var price_tags: Array = []    # ценники бакалейщика этого кадра
func _draw_world() -> void:
	var c := world
	puddles.list.clear()
	var shown := Rect2(cam - Vector2(500, 500), Vector2(2280, 1720))
	puddles.close = puddles.forever.filter(func(r): return r.intersects(shown))
	if mode in ["title", "name", "settings", "diff"]:
		return
	if mode == "lair":
		_draw_lair()
		return
	# пламя факелов
	for tp: Vector2 in lvl.torches:
		if _in_view(tp, 60.0):
			Pix.spr(c, "flame", tp + Vector2(0, 9), 3, int(time * 11.0 + tp.x) % 8)
			if Pix.Props.has("puff"):
				air.Motes.torch(c, tp, time, air.wind)
			else:
				for k in 2:
					var ph := fmod(time * 0.9 + float(k) * 0.5 + tp.x * 0.01, 1.0)
					c.draw_rect(Rect2(tp.x + sin(ph * 6.0 + float(k)) * 8.0, tp.y - 20.0 - ph * 50.0, 3, 3), Color(1, 0.6, 0.2, 1.0 - ph))
	# метка ворот
	if hero.key:
		var g: Vector2 = lvl.gate_pos
		var a := 0.5 + 0.5 * sin(time * 4.0)
		c.draw_rect(Rect2(g.x - 48, g.y - 40, 96, 6), Color(1, 0.9, 0.3, 0.25 + a * 0.25))
	_draw_traps(c)
	NewArms.draw_floor(self, c)
	# конусы зрения
	for e: Enemy in enemies:
		if school.trial or not Stage.on.is_empty():
			break
		if not e.dead and e.stun <= 0.0 and _in_view(e.pos, 500.0) and e.type != "citizen" and not e.straw and not e.job.has("brain"):
			if e.type == "merchant" and e.state != "watch":
				continue
			if not ((e.job.has("from_roof") or e.job.has("called")) and e.state == "chase") and (Bosses.F.is_empty() or not houses.on):      # толпа гильдии и люди босса и так тебя видят
				_draw_cone(e)
	Sight.paint(c)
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
	if not lvl.key in ["deep", "school"]:      # у подземелья те же места на карте: городским дверям и вывескам там не бывать
		streets.draw_street(self,c)
		houses.draw_street(self, c)
	if town != null and lvl.key != "deep":
		night.draw_low(self, c)
		Prowl.draw_low(self)
		Strangers.draw_low(self, c)
	if lvl.key == "deep":
		deep.draw_low(self, c)
	if houses.on:
		houses.draw_low(self, c)
	if not Stage.on.is_empty():
		Stage.draw_low(self, c)
	fx.draw_ghosts(self, c)
	# список рисуемых: [y, kind, obj]
	var ents := []
	var seen := Rect2(cam - Vector2(380, 500), Vector2(2040, 1720))
	for p in props:
		if not seen.has_point(p["pos"]) or not Stage.on.is_empty() and Stage.bare(p):
			continue
		if p.get("broken", false) or p["taken"] and p.get("vanish", false):
			continue
		if p["taken"] and not Sofra.stays(p) and (p["kind"] in ["drop", "heart", "keyscroll", "furn", "animal", "snack", "keyring", "letter", "treat"] or p["name"] in PORTABLE or p["name"] == "coin"):
			continue
		if _in_view(p["pos"], 380.0 if p.has("big") else 160.0):
			ents.append([p["pos"].y if not p.get("flat", false) else -INF, "prop", p])      # узор на полу всегда под ногами
	for e: Enemy in enemies:
		if _in_view(e.pos, 160.0) and (Stage.on.is_empty() or not Stage.hidden(e)):
			ents.append([e.pos.y - (40.0 if e.dead else 0.0), "enemy", e])
	if Stage.on.is_empty():
		ents.append([hero.pos.y, "hero", hero])
		folk.ents(ents)
	else:
		Stage.ents(self, ents)
	if lvl.key == "school":
		school.ents(ents)
	for ry: float in air.rows:
		if ry > cam.y - 20.0 and ry < cam.y + 770.0:
			ents.append([ry, "cotton", ry])
	for a in hero.pets:
		if Steed.out(self, a) or Steed.mounted(self, a) and not hero.dead:
			continue
		ents.append([a["pos"].y + (6.0 if a.get("lift", 0.0) > 50.0 else 0.0), "pet", a])      # на чужой голове: поверх
	if Mate.have and Mate.pos != Vector2.INF:
		ents.append([(Mate.big["at"].y if not Mate.big.is_empty() else Mate.pos.y), "mate", null])
	if friend != null:
		ents.append([friend["pos"].y, "friend", friend])
	if p2 != null:
		ents.append([p2["pos"].y, "p2", p2])
	net.ents(self, ents)
	ents.sort_custom(func(a, b): return a[0] < b[0])
	for it in ents:
		match it[1]:
			"prop":
				_draw_prop(it[2])
				_mirror_prop(it[2])
			"enemy":
				_draw_enemy(it[2])
				if it[2].boss != "" and not it[2].dead:
					_draw_boss_tag(it[2])
				if mode == "play" and _can_takedown(it[2]):
					world.draw_circle(it[2].pos + Vector2(0, -104), 4.0, Color("7ee0ff"))   # можно убрать тихо
			"stage":
				Stage.draw(self, it[2])
			"mate":
				Mate.draw(self)
			"cotton":
				air.bushes(self, c, it[2])
			"extra":
				_draw_enemy(it[2])
			"tea":
				folk.draw_tea(it[2])
			"school_sack":
				school.draw_sack(self, it[2])
			"hero":
				if not Bath.draw_hero(self) and not Meals.draw_hero(self):
					_draw_hero()
				Wash.draw(self, world)
			"pet":
				_draw_pet(it[2])
			"friend":
				_draw_friend()
			"p2":
				_draw_p2()
			"net":
				if it[2] is Vector2:
					net.den.draw_pit(self)
				elif it[2] is Dictionary:
					net.life.draw(self, it[2])
				else:
					net.draw_ghost(self)
	if not Stage.on.is_empty():
		price_tags.clear()
	# ценники поверх вещей: мешок или кувшин впереди их не закроет
	for tag: Array in price_tags:
		var tw: float = ThemeDB.fallback_font.get_string_size(tag[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12.0
		c.draw_rect(Rect2(tag[0].x - tw * 0.5, tag[0].y + 4, tw, 17), Color(0, 0, 0, 0.6))
		c.draw_string(ThemeDB.fallback_font, Vector2(tag[0].x - tw * 0.5, tag[0].y + 17), tag[1], HORIZONTAL_ALIGNMENT_CENTER, tw, 12, Color("f4d03f"))
	price_tags.clear()
	folk.draw_air(c)
	for mark in scars:
		if mark.axis!=Vector2.ZERO: _bolt(mark.pos,mark.axis)
	if not houses.on and Stage.on.is_empty():      # в сценке лучи не должны выбеливать лица
		air.sky_pass(self,c)
	_draw_fx(c)
	# снаряды
	for p in projs:
		_draw_proj(p)
		Oils.Art.shot(self, world, p, p["pos"] + Vector2(0, -float(p.get("lift", 0.0))), (p["vel"] as Vector2).normalized())
	Javelin.draw_fly(self, c)
	NewArms.draw_air(self, c)
	net.life.draw_fly(self, c)
	Feats.Art.marks(self, c)


# Подсказки, шкалы, числа и метки тревоги лежат поверх света: ночью они такие же яркие, как днём.
var hint_tg := {}
func _draw_marks() -> void:
	var c := world_top
	if mode in ["title", "name", "settings", "diff", "lair"]:
		return
	if not Stage.on.is_empty():
		Stage.draw_top(self)
		return
	_draw_strikes()
	runes.draw_over(self, c)
	Strangers.draw_over(self, c)
	if town != null and not houses.on:
		Ropes.draw_over(self, c)
		Grapple.draw_low(self, c)
		Grapple.draw_high(self, c)
		Chill.draw_low(self, c)
		Chill.draw_high(self, c)
		Skies.draw_high(self, c)
		Rooftops.draw_high(self, c)
	Fest.draw_over(self, c)
	night.draw_over(self, c)
	Weak.draw(self, c)
	Works.draw_over(self, c)
	if lvl.key == "deep":
		deep.draw_high(self, c)
		GolemRide.draw_over(self, c)
	if houses.on:
		houses.draw_high(self, c)
	Fishing.draw_line(self, c)
	Orchard.draw_over(self, c)
	Garden.draw_over(self, c)
	Farm.draw_over(self, c)
	Petting.draw_over(self, c)
	Doves.draw_watch(self, c)
	if not houses.on and lvl.key != "deep":
		Stead.draw_high(self, c)
	juice.draw_high(c)
	fx.draw_high(self, c)
	net.draw_over(self, c)
	if lvl.key == "school" and mode == "play":
		school.draw_marks(self, c)
	elif mode == "play":
		tutor.tips.draw_mark(self, c)
		Chapter.mark(self, c)
		Chapter2.mark(self, c)
		Lesson.mark(self, c)
		Guides.mark(self, c)
	# метки тревоги и имена: под подсказкой, а не поверх
	for e: Enemy in enemies:
		if not e.dead and _in_view(e.pos):
			if _is_civ(e):
				if not e.job.has("heap"):      # бежит за монетами, а не от страха
					_draw_civ_mark(e)
			elif not e.job.has("brain"):
				_draw_mark(e)
	if mode == "play":
		Leaps.draw_breath(self, c)
		parkour.draw_top(self, c)
	torch.draw_top(self, c)
	# подсказка у цели
	var hints: Array = []
	if mode == "play" and hero.hide != null and Hush.hint(self) != "":      # из укрытия видно, кого можно утянуть
		var say := Opt.say(Hush.hint(self))
		var wide := ThemeDB.fallback_font.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var from: Vector2 = hero.hide["p"]["pos"] + Vector2(-wide / 2.0, 44.0)
		hints.append(Rect2(from.x - 8, from.y - 18, wide + 16, 25))
		c.draw_rect(hints[-1], Color(0, 0, 0, 0.7))
		c.draw_string(ThemeDB.fallback_font, from, say, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9a0"))
	if mode == "play" and not hero.dead and hero.steal == null and hero.pick == null and hero.trade == null and hero.hide == null and hero.faint_t <= 0.0:
		if Engine.get_process_frames() % 3 == 0 or autotest or scn:      # что под рукой, ищем раз в три кадра
			hint_tg = _interact_target(true)
		var tg := {} if Meals.seated() or Scandal.rough() else hint_tg
		var lines: Array = []
		var txt := "" if tg.get("label","") == "" or Bosses.small_hint(self, c, tg) else String(tg.get("key", "E")) + "  " + (Meals.label(tg["obj"]) if tg.get("type", "") == "prop" and tg["obj"].has("meal") else String(tg["label"]))
		var bite := "" if Scandal.rough() else Meals.hint(self)
		if bite != "" and not "X  " in txt:
			txt += ("      " if txt != "" else "") + bite
		var hush := Hush.hint(self)
		if hush != "":
			txt += ("      " if txt != "" else "") + hush
		if txt != "":
			lines.append([Opt.say(txt), hero.pos.y - 108.0])
		var sp: String = streets.prompt(self)
		if sp != "":
			lines.append([Opt.say(sp), hero.pos.y + 34.0])   # под ногами: не закрывает листовку
		for line in lines:
			var w := ThemeDB.fallback_font.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			hints.append(Rect2(hero.pos.x - w / 2.0 - 8, line[1] - 18, w + 16, 25))
			c.draw_rect(hints[-1], Color(0, 0, 0, 0.7))
			c.draw_string(ThemeDB.fallback_font, Vector2(hero.pos.x - w / 2.0, line[1]), line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9a0"))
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
	Floats.draw(c, floaters, hints)


func _draw_cone(e: Enemy) -> void:
	if e.job.has("rope") or e.job.has("bogged"):
		return
	var half := _fov_half(e)
	var rng := _sight(e)
	# стоящий смотрит туда же: край не пересчитываем. У идущего раз в три кадра, между ними конус едет с ним
	var turned := absf(angle_difference(e.face, e.cone[1])) if not e.cone.is_empty() else 9.0
	var stale: bool = turned > 0.12 or absf(rng - e.cone[2]) > 12.0
	if not stale and (turned > 0.004 or absf(rng - e.cone[2]) > 1.0 or e.pos.distance_squared_to(e.cone[0]) > 0.01):
		stale = (Engine.get_process_frames() + e.get_instance_id() / 64) % (3 + mini(6, enemies.size() / 12)) == 0      # в толпе реже
	if stale:
		e.cone = [e.pos, e.face, rng, Sight.edge(lvl, e.pos, e.face, half, rng)]
	var pts: PackedVector2Array = Transform2D(0.0, e.pos - e.cone[0]) * (e.cone[3] as PackedVector2Array)
	if pts.size() < 3:
		return
	var col := Color(1.0, 0.92, 0.45, 0.13)
	if e.type == "merchant":
		col = Color(0.65, 0.9, 1.0, 0.11 + 0.25 * clampf(e.notice, 0.0, 1.0))
	elif e.state == "chase":
		col = Color(1.0, 0.25, 0.2, 0.2)
	elif e.alert > 0.3 or e.state in ["suspicious", "investigate", "search"]:
		col = Color(1.0, 0.6, 0.2, 0.18)
	# ночью синий свет гасит жёлтый: конус плотнее и с ясным краем, иначе его не разглядеть
	col.a *= lerpf(1.75, 1.0, air.sun)
	Sight.fan(pts, col, Color(col, minf(0.55, col.a * 1.9)))


func _draw_mark(e: Enemy) -> void:
	var p := e.pos + Vector2(0, -92 - (sin(e.t * 8.0) * 3.0 if e.state == "chase" else 0.0))
	if e.job.has("rope"):
		p.y -= e.job["rope"]["up"]
	elif e.job.has("bogged") and e.job["soaked"][0] == "hay":
		p.y -= 32.0
	if e.state == "chase":
		world_top.draw_rect(Rect2(p.x - 5, p.y - 14, 12, 28), Color("14101c"))
		world_top.draw_rect(Rect2(p.x - 3, p.y - 12, 8, 17), Color("ff4a3a"))
		world_top.draw_rect(Rect2(p.x - 3, p.y + 8, 8, 8), Color("ff4a3a"))
	elif e.alert > 0.3 or e.state in ["suspicious", "investigate", "search"]:
		var fill := clampf(e.alert, 0.0, 1.0)
		world_top.draw_string(ThemeDB.fallback_font, p + Vector2(-8, 10), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0, 0, 0, 0.8))
		world_top.draw_string(ThemeDB.fallback_font, p + Vector2(-9, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.8 - 0.3 * fill, 0.2, 1.0))


func _draw_prop(p: Dictionary) -> void:
	var c := world
	if p.has("draw"):
		p["draw"].call(c, p)
		return
	if Sofra.bare(p):
		Sofra.draw(self, c, p)      # еда на хонтахте, а не на полу
		return
	var pos: Vector2 = p["pos"]
	var nm: String = p["name"]
	if nm in ["a_dog", "a_cat", "a_monkey", "a_falcon"]:
		if not p["taken"]:
			Pix.shadow(c, pos + Vector2(0, -3), 18.0, 0.4)
			Pets.sprite(c, nm.trim_prefix("a_"), 2, "sit", int(time * 5.0), pos, 3, hero.pos.x < pos.x)
		return
	if nm == "a_camel" and not p["taken"] and Mob.draw(c, "camel", "idle", int(time * 5.0), pos, Vector2(hero.pos.x - pos.x, 0.0)):
		return
	if nm in ["stash", "stone_door"]:
		Pix.spr(c, nm, pos, 3, 1 if p.get("open", false) else 0)
		return
	if nm == "bag_drop":
		c.draw_circle(pos + Vector2(0, -6), 18.0, Color(1, 0.9, 0.5, 0.1 + 0.08 * sin(time * 5.0)))
		Pix.spr(c, p["spr"], pos, 3)
		return
	if nm == "weapon_drop":
		var wid: String = p["wid"]
		c.draw_circle(pos + Vector2(0, -6), 18.0, Color(1, 0.9, 0.5, 0.1 + 0.08 * sin(time * 5.0)))
		Pix.weapon(c, Tiers.spr(self, wid, p.get("bag_item")), pos + Vector2(-20, -8), 0.2, 3)
		return
	var hiding: bool = hero.hide != null and hero.hide["p"] == p
	if hiding and nm == "hbarrel" and hero.hide["phase"] == "inside" and float(hero.hide["left"]) < 2.5:
		# ноги затекают: бочка ходит ходуном
		pos += Vector2(roundf(sin(time * 38.0) * 2.0), 0)
	var tall := nm in ["tut","pillar", "fountain", "stall", "lampstand"]
	var slim := nm in ["pillar", "lampstand"]
	if tall:
		if not air.outside(self,pos):
			Pix.cast_shadow(c,pos,30 if slim else 120,80,0.34)
		Pix.shadow(c, pos + Vector2(0, -3), 70.0 if not slim else 14.0, 0.45)
	elif nm not in ["cushion", "hatch", "mosaic", "stash", "rope", "bones", "ladder", "ladder_top", "stone_door", "palace_door"]:
		Pix.shadow(c, pos + Vector2(0, -3), 24.0, 0.4)
	var mod := Color.WHITE
	if p["kind"] in ["chest", "keychest"] and p["taken"]:
		mod = Color(0.6, 0.6, 0.6) if not Pix.Props.has(nm) else Color(0.82, 0.80, 0.82)      # открытый виден и так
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
	if tall and not hiding and hero.pos.y<pos.y and hero.pos.y>pos.y-98 and absf(hero.pos.x-pos.x)<(21 if slim else 59):
		mod.a = 0.42
	if nm in ["tut", "plant"]:
		# листва в тени не проваливается в черноту
		var leaf := _skin_light(pos)
		mod = Color(mod.r * lerpf(1.0, leaf.r, 0.7), mod.g * lerpf(1.0, leaf.r, 0.8), mod.b * lerpf(1.0, leaf.b, 0.8), mod.a)
	if nm=="tut" and not hiding and hero.pos.y<pos.y and hero.pos.y>pos.y-142 and absf(hero.pos.x-pos.x)<72:
		mod.a = 0.36
	if p["kind"] == "grocery":
		if p["grocer"]:
			streets.person(c, "cook", pos + Vector2(-64, -6), Vector2.DOWN, time, true)
		price_tags.append([pos, "%s %d" % [p["label"], INGREDIENTS[p["good"]][1]]])
	if p.kind=="grocery":
		Pix.spr(c,"crate",pos,2)
		if Spent.empty(self, p["good"]):
			pass      # растащил: пустой ящик
		elif p.good=="oil":
			Pix.spr(c,"kumgan",pos-Vector2(0,17),2)
		else:
			var dye: Color = {"ris":Color("f3d9a1"),"gosht":Color("b74132"),"sabzi":Color("f08c3d"),"piyoz":Color("c2859c"),"un":Color("fff0ca")}[p.good]
			for n in 9:
				var at := pos+Vector2(n%3*8-8+(n/3)*2,-22-(n/3)*5)
				c.draw_rect(Rect2(at,Vector2(7,6)),dye.darkened(n%3*0.08))
				c.draw_rect(Rect2(at,Vector2(6,2)),dye.lightened(0.35))
	else:
		var variant := (int(pos.x/48)+int(pos.y/48)+runs)%4 if nm=="stall" else int(nm=="astrolabe" and p["taken"])
		if nm=="tut":
			variant = Orchard.seen(self)
		if Pix.Props.LIDS.has(nm):
			variant = Pix.Props.lid(p, nm, time)
		if nm=="fountain" and Pix.Props.has(nm):
			variant = int(time*7.0)%6
		if nm=="stall":
			var shop := Facades.stall(p, int(pos.x/48.0)%4)
			if shop >= 0: variant = shop      # лавка из Blender, товар по ряду
			elif p["kind"]=="trade": variant += 4   # на прилавке лежит товар торговца, корзины не нужны
		if p.has("tree"):
			Orchard.paint_wild(self,c,p,air.gust(pos)*5.0,mod)
		elif nm in ["tut","plant"]:
			Pix.Props.green(c,nm,pos,variant,time,air.gust(pos)*(5.0 if nm=="tut" else 2.5)+(_brush(pos) if nm=="plant" else 0.0),mod)
		else:
			Pix.spr(c,nm,pos + Vector2(0, 9 if nm=="stall" and variant>=8 else 0),3,variant,false,mod)
	if mod.a>0.8:
		air.prop(c,nm,pos,self)
	if nm == "stall" and p["kind"] != "trade" and air.sun < 0.5 and p["taken"]:
		Pix.spr(c, "cover", pos + Vector2(0, 2), 3, int(pos.x / 48.0) % 4)
	if hiding:
		_draw_hide_hero(p)
	if p["kind"] == "trade":
		# товар на прилавке
		var gl: Array = p["goods"]
		for k in mini(gl.size(), 3):
			var g: Dictionary = GOODS[gl[k]]
			var gp: Vector2 = pos + Vector2(-26 + k * 26, -31)
			var seller = p["m"]
			if seller != null and seller.state == "busy" and seller.customer == null and not seller.doze and int(time * 0.7) % mini(gl.size(), 3) == k:
				# перекладывает товар: берёт, осматривает, кладёт на место
				gp += (Vector2(fmod(time * 0.7, 1.0) * 6.0, -14.0 * sin(fmod(time * 0.7, 1.0) * PI)) / 1.5).round() * 1.5
			if g.get("item", false):
				Pix.spr(c, g["spr"], gp, 2)
			else:
				Pix.weapon(c, g["spr"], gp + Vector2(-12, -6), -0.45, 2)
			if gl[k] in p.get("spoiled", []):
				# над несвежей едой вьются мухи
				for j in 3:
					var fa := time * (5.0 + float(j)) + float(j) * 2.1
					c.draw_rect(Rect2(gp.x + cos(fa) * 9.0 - 1.0, gp.y - 22.0 + sin(fa * 1.3) * 6.0, 3, 3), Color(0.08, 0.08, 0.1, 0.9))
	if nm == "hatch" and (_loot_total() > 0 or streets.cargo):
		var kk := 0.5 + 0.5 * sin(time * 3.0)
		c.draw_rect(Rect2(pos.x - 27, pos.y - 36, 54, 36), Color(1, 0.85, 0.4, 0.06 + 0.08 * kk), false, 3.0)
	# блеск на добыче
	if not p["taken"] and p["kind"] in ["loot", "weapon", "chest", "keychest", "heart", "keyscroll", "furn"]:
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


# задел куст на ходу: ветки отклоняются
func _brush(at: Vector2) -> float:
	var d := at - hero.pos
	return signf(d.x + 0.01) * 9.0 * (1.0 - absf(d.x) / 44.0) if hero.moving and absf(d.x) < 44.0 and absf(d.y) < 30.0 else 0.0


# движение и кадр: их же уносит письмо другу (net_show.gd)
func _hero_pose(style: String) -> Array:
	var h := hero
	if net.swapped and net.show.rules(h):
		return net.show.pose(h)
	var anim := "idle"
	var frame := 0
	if h.dead:
		anim = "die"
		frame = 0 if h.dead_t < 0.15 else (1 if h.dead_t < 0.45 else 2)
	elif h.faint_t > 0.0:
		anim = "die"
		frame = 2 if h.faint_t > 0.4 else 1
	elif h.rope != null:
		return Ropes.pose(h)
	elif Lines.on(h):
		return Lines.pose(h)
	elif Hides.on(h):
		return Hides.pose(h)
	elif Acro.on(h):
		return Acro.pose(h)
	elif Grapple.on(h):
		return Grapple.pose(h)
	elif Rooftops.on(h):
		return Rooftops.act(h)
	elif Father.knees(self) and not net.swapped:
		return ["kneel", int(time * 4.0) % 8]
	elif h.cover_t > 0.0:
		anim = "die"
		frame = 2
	elif h.roll_t > 0.0:
		anim = "smooth_"+h.dodge
		frame = clampi(roundi((1.0-h.roll_t/h.dodge_duration)*24),0,24)
		if h.dodge == "wallrun":
			anim = Leaps.Walls.anim(h)
			frame = Leaps.Walls.frame(h)
	elif h.kick_t > 0.0:
		anim = "smooth_kick"
		frame = clampi(roundi((1.0 - h.kick_t / 0.36) * 24), 0, 24)
	elif h.td_t > 0.0:
		anim = "smooth_takedown"
		frame = clampi(roundi((1.0 - h.td_t / 0.42) * 24), 0, 24)
	elif h.hurt_t > 0.0:
		anim = "hurt"
		frame = 0 if h.hurt_t > 0.14 else 1
	elif Sochki.toss > 0.0 and not net.swapped:
		anim = "smooth_lob"
		frame = clampi(roundi(lerpf(24.0, 9.0, Sochki.toss / 0.4)), 0, 24)
	elif h.atk_t > 0.0:
		anim = "smooth_"+_atk_anim()
		frame = clampi(roundi((1.0 - h.atk_t / h.atk_dur) * 24.0), 0, 24)
		if anim in ["smooth_throw", "smooth_lob"] and frame < 12:      # рука уже над головой: бросок идёт прямо из раскрутки
			frame = roundi(lerpf(3.0 if anim == "smooth_throw" else 5.0, 12.0, frame / 12.0))
	elif Ward.shown(self):
		return Ward.pose(h)
	elif h.fired and h.atk_cd>0 and _weapon_def().kind=="scatter" and h.pick==null and h.steal==null and h.carry==null:
		anim = "smooth_prime"
		frame = roundi(_prime_phase()*24)
	elif h.fired and h.atk_cd>0 and _weapon_def().kind=="crossbow" and h.pick==null and h.steal==null and h.carry==null:
		anim = "smooth_span"
		frame = roundi(_span_phase()*24)
	elif h.fired and h.atk_cd>0 and _weapon_def().kind=="gun" and h.pick==null and h.steal==null and h.carry==null:
		anim = "smooth_reload"
		frame = roundi(_reload_phase()*24)
	elif Feats.charging(self) and h.pick == null and h.steal == null and h.carry == null:
		anim = "smooth_"+_atk_anim()
		frame = clampi(roundi(Feats.Art.wind(self) * 24.0), 0, 24)
	elif Holds.whirling(self) and h.steal == null and h.pick == null:
		anim = "whirl"
		frame = int(h.spun) % 12
	elif h.steal != null:
		anim = "steal"
		var s: Dictionary = h.steal
		frame = clampi(int((1.0 - float(s["t"]) / float(s["total"])) * 4.0), 0, 3)
	elif h.pick != null and h.pick.has("who"):
		anim = "steal"
		frame = int(h.t * 6.0) % 4
	elif h.pick != null:
		anim = "pick"
		frame = int(h.t * 6.0) % 4
	elif hero_drag != null:
		anim = "drag"
		frame = int(h.t * 6.0) % 4 if h.moving and h.step_dir != Vector2.ZERO else 0
	elif not net.swapped and mode == "play" and Stead.busy(self):
		var toil: Array = Stead.pose(self)
		anim = toil[0]
		frame = toil[1]
	elif Chill.on() and not net.swapped:
		return Chill.pose()
	elif Oils.on() and not net.swapped:
		return Oils.pose()
	elif h.eat_t > 0.0:
		anim = "eat"
		frame = int(h.t * 5.0) % 2
		if Meals.on() and Pix.Hero3D.on:
			anim = Meals.hero_anim()
			frame = Meals.beat()
	elif style.begins_with("hero") and Holds.ported(self):
		var port := Holds.port(self)
		anim = port[0]
		frame = port[1]
	elif h.moving:
		anim = "prowl" if h.sneaking else "stride"
		frame = int(h.gait)
	else:
		anim = "crouch" if h.sneaking else "idle"
		frame = int(h.t * 1.5) % 2
		if not h.sneaking and style.begins_with("hero"):
			anim = "breathe"
			frame = int(h.t*5)%16
	return [anim, frame]


# что в руке, тем и нарисовано всё время: деревянное копьё не становится железным, пока вор стоит или прыгает
func _draw_hero() -> void:
	Pix.mat = _arm_mat()
	Pix.coat = Oils.look(self)
	Pix.coat_t = time
	_draw_hero_all()
	Pix.mat = ""
	Pix.coat = {}


func _arm_mat() -> String:
	return Svoe.mat(self, hero.weapon["id"], hero.weapon) if _stolen_active() else ""


func _draw_hero_all() -> void:
	var h := hero
	var c := world
	if h.hide != null:
		return   # вор в укрытии: рисуется вместе с бочкой или фонтаном (_draw_hide_hero)
	if not net.swapped and not h.dead and Bosses.Hound.held(Bosses):
		return   # в зубах у зверя: рисуется вместе с ним (hound_fight.gd)
	if Moves.draw_hero(self):
		return
	if GolemRide.on(h):
		deep.Foes.Ajdaha.draw_caught(self)      # змей сдавил: вор виден между кольцами
		return   # на голове голема: рисуется вместе с ним (golem_ride.gd)
	if h.ride != null and h.ride.get("how", "") == "hang":
		Vaults.draw_hang(self)      # висит на краю или на перекладине
		return
	if Lines.on(h) and not h.dead:
		Lines.draw_hero(self)
		return
	if Acro.on(h) and not h.dead:
		Acro.draw_hero(self)
		return
	if Grapple.draw_hero(self) or Rooftops.draw_hero(self) or Under.draw_hero(self) or Hides.draw_hero(self) or Siab.draw_hero(self) or Fishing.draw_hero(self) or Petting.draw_hero(self) or Steed.draw_hero(self) or Hush.draw_hero(self) or Orchard.draw_hero(self) or Garden.draw_hero(self):
		return
	if h.rope != null and not h.dead:
		Ropes.draw_hero(self)
		return
	var style := _hero_style()
	var face := h.face
	var act := _hero_pose(style)
	var anim: String = act[0]
	var frame: int = act[1]
	var mod := Color.WHITE
	if h.flash > 0.0:
		mod = Color(1.6, 0.6, 0.6)
	elif h.inv_t > 0.0 and h.roll_t <= 0.0 and h.ward_jolt <= 0.0 and not Ward.up(self) and int(h.t * 20.0) % 2 == 0:
		mod = Color(1, 1, 1, 0.45)
	elif h.crowd:
		mod = Color(0.82, 0.86, 0.95, 0.72)
	elif h.sick_t > 0.0:
		mod = Color(0.8, 1.05, 0.7)
	var aloft := Leaps.lift(h)
	Pix.shadow(c, h.pos + Vector2(0, -3), 22.0 - aloft * 0.09, 0.5 - aloft * 0.002)
	if h.crowd:
		# зелёное кольцо: растворился среди людей
		c.draw_set_transform(h.pos + Vector2(0, -3), 0.0, Vector2(1.0, 0.45))
		c.draw_arc(Vector2.ZERO, 30.0 + sin(time * 3.0) * 2.0, 0.0, TAU, 24, Color(0.49, 0.88, 0.63, 0.75), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if h.atk_t>0 and h.spin:
		face += TAU * smoothstep(0.0,1.0,1.0-h.atk_t/h.atk_dur)
	if anim == "drag" and hero_drag != null:
		face = Hush.tow(self)      # пятится лицом к ноше
	var motion := h.step_dir if anim != "drag" and h.moving and not h.dead and h.kick_t<=0 and h.roll_t<=0 and h.cover_t<=0 and h.faint_t<=0 else Vector2.ZERO
	if style == "hero@bath" and not motion.is_zero_approx():      # полотенце снято целым кадром: верх и ноги не разделяем
		face = motion.angle()
		motion = Vector2.ZERO
	hero_look = [style,anim if motion.is_zero_approx() else "upper_"+anim,frame,face]
	var flame_back := torch.behind(self)
	if flame_back:
		torch.draw_hand(self)
	# если вор смотрит от нас, оружие за телом
	var back_view: bool = String(Pix.Thief.facing(Vector2.from_angle(face))[0]) in ["up", "ne"]
	var rest_spear: bool = h.atk_t <= 0.0 and Feats.id(self) in ["spear", "my_spear", "copper_spear"] and h.carry == null and not Ward.shown(self)
	var behind: bool = back_view or rest_spear or Javelin.pose(self) and absf(cos(face)) > 0.35      # копьё у плеча не закрывает лица
	var toil: bool = not net.swapped and mode == "play" and Stead.busy(self) and h.atk_t <= 0.0 and h.roll_t <= 0.0 and not h.dead      # в руке молот или шумовка
	var dining: bool = toil or anim in ["dine", "sup", "gnaw", "achoo"]      # руки заняты едой или прикрывают чих
	var ready_arm: bool = not dining and not h.dead and h.roll_t <= 0.0 and h.cover_t <= 0.0 and h.faint_t <= 0.0 and not Ward.shown(self) and Holds.mine(self)      # лук, ружья, праща: готовый слой
	var dish: Array = net.show.dish(self) if dining and not toil else []
	if not dish.is_empty() and back_view:
		Meals.food(self, c, style, anim, frame, face, h.pos, dish[0], dish[1])
	if not ready_arm and not dining and not h.dead and h.roll_t <= 0.0 and h.cover_t <= 0.0:
		Combos.draw(self, false)
		Feats.Art.hold_left(self, false)
	if behind and not ready_arm and not dining and not h.dead and h.roll_t <= 0.0 and h.cover_t <= 0.0:
		_draw_hero_weapon()
		_draw_hero_hold()
	var gait := "prowl" if h.sneaking else "stride"
	if h.atk_t > 0.0 and h.spin:
		# круговой удар саблей: вор крутится на месте
		_spr_rig(style,face,anim,frame,h.pos,mod,motion,gait,int(h.gait))
	elif Leaps.mine(h) and Pix.Hero3D.on:
		Leaps.draw(self, style, frame, mod)
	elif h.roll_t > 0.0 and h.dodge == "tumble" and Pix.Hero3D.on:
		_spr_rig(style,face,anim,frame,h.pos,mod)
	elif h.roll_t > 0.0:
		var prog := 1.0-h.roll_t/h.dodge_duration
		var lift := sin(PI*prog)
		if h.dodge=="tumble" or Leaps.TIME.has(h.dodge):
			anim = "smooth_tumble"          # прежний вор (F2) новых движений не знает
			var sgn := 1.0 if cos(h.face)>=0 else -1.0
			c.draw_set_transform(h.pos+Vector2(0,-34-5*lift-aloft),smoothstep(0.06,0.94,prog)*TAU*sgn,Vector2.ONE)
			_spr_rig(style,face,anim,frame,Vector2(0,34),mod)
			c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		else:
			var rise := 13.0 if h.dodge=="retreat" else 4.0
			for i in [1,2,3]:
				var dust: Vector2 = h.pos-h.roll_dir*(10+i*8)*lift+Vector2(0,-i*2)
				c.draw_rect(Rect2(dust,Vector2(5,3)),Color(0.98,0.79,0.53,0.6*lift))
			_spr_rig(style,face,anim,frame,h.pos+Vector2.UP*roundf(rise*lift),mod)
	else:
		_spr_rig(style,face,anim,frame,h.pos,mod,motion,gait,int(h.gait))
	if h.cover_t > 0.0:
		# голова спрятана в чапан: на полу просто полосатая куча
		c.draw_set_transform(h.pos + Vector2(0, -16), 0.0, Vector2(1.5, 0.6))
		c.draw_circle(Vector2.ZERO, 32.0, Color("1a3a48"))
		c.draw_circle(Vector2(-3, -3), 28.0, Color("2a5a6a"))
		for k in 4:
			c.draw_line(Vector2(-24 + k * 15, -24), Vector2(-20 + k * 15, 26), Color("e0b040"), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if ready_arm:
		Holds.draw(self, mod)
	elif not dining and not h.dead and h.roll_t <= 0.0:
		Combos.draw(self, true)
		Feats.Art.hold_left(self, true)
	if dining:
		if toil:
			Stead.tool(self, c, _hand(style, anim, frame, face, h.pos))
		elif not back_view and not dish.is_empty():
			Meals.food(self, c, style, anim if motion.is_zero_approx() else "upper_" + anim, frame, face, h.pos, dish[0], dish[1])
	elif ready_arm:
		pass
	elif not behind and not h.dead and h.roll_t <= 0.0:
		_draw_hero_weapon()
		_draw_hero_hold()
	elif rest_spear and not back_view and not h.dead and h.roll_t <= 0.0 and h.steal == null and h.pick == null:
		Pix.fist(c, _hand(style, anim, frame, face, h.pos), Color("e6a16c"))
	if not flame_back:
		torch.draw_hand(self)
	Feats.Art.over(self)
	Ward.bar(self)
	var drip := h.wet_t if net.swapped else maxf(h.wet_t, Chill.drip())
	if drip > 0.0:
		# с мокрого халата капает
		for k in 4:
			var ph := fmod(time * 1.6 + float(k) * 0.27, 1.0)
			var dx := (-14.0 + float(k) * 9.0)
			c.draw_rect(Rect2(h.pos.x + dx, h.pos.y - 60.0 + ph * 56.0, 3, 4), Color(0.55, 0.85, 1.0, (1.0 - ph) * clampf(drip, 0.0, 1.0)))
	if h.numb_t > 0.0:
		c.draw_string(ThemeDB.fallback_font, h.pos + Vector2(-18, -96), "~ ~", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.85, 0.6, 0.8))


# анимация удара по оружию: рубящие — взмах, праща — раскрутка и бросок, остальное — укол
func _atk_anim() -> String:
	var w := _weapon_def()
	if hero.throwing: return "toss"
	if Javelin.pose(self): return "cast"
	if Javelin.bare(hero): return "twin_l" if hero.reverse_cut else "stab"
	if Combos.on(self): return hero.move
	if hero.atk_t <= 0.0 and Combos.SUPER.has(Feats.id(self)): return Combos.SUPER[Feats.id(self)]["m"]      # замах супера у древнего оружия
	if NewArms.POSE.has(w.kind): return NewArms.POSE[w.kind]
	if w.kind=="crossbow": return "loose"
	if w.kind=="bow": return "drawbow"
	if w.spr=="warhammer": return "crush"
	if w.spr=="sickle": return "haul" if hero.hooked_enemy!=null else "hook"
	if w.spr=="halberd": return "sweep"
	if w.kind=="scatter": return "blast"
	if w.kind=="gun": return "fire"
	if hero.spin: return "pivot"
	if hero.parried: return "brace"
	if hero.reverse_cut: return "return_cut"
	if w["kind"] == "sling":
		return "throw"
	if String(w["spr"]) in ["shamshir","sword", "axe", "mace", "bl_sabre", "bl_star", "chekan", "whip", "flail", "kisten", "twin", "claws", "war_fan"]:
		return "slash"
	if w.spr in ["staff", "zulfikar"]: return "sweep"
	return "stab"


# ладонь персонажа в нужном кадре
func _hand(style: String, anim: String, frame: int, face: float, pos: Vector2) -> Vector2:
	var df := Pix.Thief.facing(Vector2.from_angle(face))
	return Pix.hand_of("rig:%s:%s:%s" % [style, df[0], anim], frame, pos, df[1])


# угол для стороны: a задан для взгляда вправо
func _side_ang(face: float, a: float) -> float:
	return a if cos(face) >= -0.01 else PI - a


func _prime_phase() -> float:
	var w: Dictionary = WEAPONS.scatter
	return net.show.phase(hero) if net.swapped else clampf(1.0-hero.atk_cd/(w.cd-w.dur),0,1)


func _span_phase() -> float:
	var w: Dictionary = WEAPONS.crossbow
	return net.show.phase(hero) if net.swapped else clampf(1.0-hero.atk_cd/(w.cd-w.dur),0,1)


func _bolt(tip: Vector2, axis: Vector2):
	var tail := tip-axis*27
	world.draw_line(tail,tip,Color("422638"),5)
	world.draw_line(tail,tip,Color("efc378"),2)
	for side: int in [-1,1]:
		var fin := axis.orthogonal()*side
		world.draw_line(tail+axis*9,tail+fin*4,Color("2ec7bf"),3)
		world.draw_line(tip,tip-axis*6+fin*3,Color("e9f8ff"),2)


func _crossbow(hand: Vector2, angle: float, tension: float, loaded: bool, reach := false, insert := 1.0):
	var axis := Vector2.from_angle(angle)
	var nock := hand+axis*(40-33*tension)*Pix.ARM
	if hero.atk_t>0 and hero.atk_hit:
		var age := hero.atk_dur*0.5-hero.atk_t
		nock+=axis*sin(age*110)*6*exp(-age*18)
	Pix.held(world,"crossbow",hand,angle)
	for side: int in [-1,1]:
		var end := hand+(axis*39+axis.orthogonal()*side*30)*Pix.ARM
		world.draw_line(end,nock,Color("ffefbb"),1.6)
	if loaded:
		var tip:=nock+axis*38*Pix.ARM+Vector2.UP*(1-insert)*20
		_bolt(tip,axis)
		if insert<1: Pix.fist(world,tip-axis*24,Color("e6a16c"))
	if reach:
		Pix.fist(world,nock,Color("e6a16c"))


func _draw_hero_weapon() -> void:
	_draw_hero_arm()


func _draw_hero_arm() -> void:
	var h := hero
	var held := h.atk_t <= 0.0 and Feats.charging(self)
	if h.atk_t <= 0.0 and not held or h.kick_t>0 or h.throwing or Combos.mine(self):
		return
	var w := _weapon_def()
	var prog := 1.0 - h.atk_t / h.atk_dur if not held else Feats.Art.wind(self)
	var hand := _hand(hero_look[0],hero_look[1],hero_look[2],hero_look[3],h.pos)
	if Javelin.draw_hand(self, prog, hand):
		return
	if Javelin.bare(h):
		return
	if held and Combos.wind(self, prog, hand):
		return
	if held and Feats.Art.turning(self, hand) or Feats.Art.swing(self, hand, prog):
		return
	_draw_hero_swing(h, w, prog, hand, held)
	h.tip = Pix.tip if w["kind"] != "bow" else hand + Vector2.from_angle(h.face) * 26.0


func _draw_hero_swing(h: Hero, w: Dictionary, prog: float, hand: Vector2, held: bool) -> void:
	var dir := Vector2.from_angle(h.face)
	if w.kind=="scatter":
		var aim := _shot_dir()
		var recoil := sin(PI*clampf((prog-0.5)*2.5,0,1))
		var angle := lerp_angle(_side_ang(h.face,0.5),aim.angle(),smoothstep(0,0.32,prog)-smoothstep(0.7,1,prog))
		Pix.held(world,w.spr,hand-aim*recoil*8,angle-signf(dir.x)*0.46*recoil)
		return
	if w.spr=="halberd":
		var side := 1.0 if dir.x>=0 else -1.0
		var arc := side*lerpf(-1.25,1.15,smoothstep(0.23,0.75,prog))
		var angle := lerp_angle(_side_ang(h.face,0.28),h.face+arc,smoothstep(0,0.23,prog)-smoothstep(0.78,1,prog))
		Pix.held(world,w.spr,hand,angle)
		Pix.fist(world,hand+Vector2.from_angle(angle)*15,Color("e6a16c"))
		return
	if w.kind=="crossbow":
		var aim := _shot_dir()
		var angle := h.face if aim.is_zero_approx() else aim.angle()
		var draw := smoothstep(0,0.34,prog)-smoothstep(0.62,1,prog)
		_crossbow(hand-dir*6*sin(PI*clampf((prog-0.5)*3,0,1)),lerp_angle(_side_ang(h.face,0.32),angle,draw),1-smoothstep(0.47,0.54,prog),held or not h.atk_hit)
		return
	if w.kind=="gun":
		var aim := _shot_dir()
		var angle := h.face if aim.is_zero_approx() else aim.angle()
		Pix.held(world,"matchlock",hand,_fire_angle(h.face,angle,prog))
		return
	if w["kind"] == "bow":
		Pix.held(world, "bow", hand, h.face)
		return
	if w["kind"] == "sling":
		# раскрутка пращи над головой
		var ra := prog * TAU * 2.0
		var tip := hand + Vector2(0, -16 if h.move != "lob" else 6) + Vector2.from_angle(ra) * 22.0
		world.draw_line(hand, tip, Color("8a6a40"), 2.0)
		world.draw_circle(tip, 4.0, Color("8a8478"))
		return
	var rng: float = float(w["range"])
	if _stolen_active() and Tiers.base(h.weapon["id"]) == "spear":
		var ext := sin(prog * PI) * 70.0
		# древко скользит в ладони: копьё выходит вперёд, а рука остаётся на нём
		Pix.held(world, "spear", hand, h.face, Color("e6a16c"), maxf(0.0, 11.0 - ext * 0.2))
		return
	if w.spr in ["warhammer","sickle"]:
		var side := 1.0 if dir.x>=0 else -1.0
		var hammer: bool = w.spr=="warhammer"
		var swing := smoothstep(0.24,0.59,prog)
		var offset := lerpf(-1.42,0.48,swing) if hammer else lerpf(1.05,-0.73,swing)
		var ang := lerp_angle(_side_ang(h.face,0.31),h.face+side*offset,smoothstep(0,0.27 if hammer else 0.19,prog)-smoothstep(0.71,1,prog))
		Pix.held(world,w.spr,hand,ang)
		if not hammer and prog>0.26 and prog<0.72:
			var tip:=hand+Vector2.from_angle(ang)*34
			world.draw_line(tip-Vector2.UP*4,tip+Vector2.UP*4,Color("ffffdc"),2)
			world.draw_line(tip-Vector2.RIGHT*4,tip+Vector2.RIGHT*4,Color("ffffdc"),2)
			if h.hooked_enemy!=null and not h.hooked_enemy.dead:
				var fold:=h.hooked_enemy.pos+Vector2.UP*38
				world.draw_line(fold,fold.move_toward(tip,14),Color("823831"),6)
				world.draw_line(fold,fold.move_toward(tip,14),Color("ffb973"),2)
		if hammer: Pix.fist(world,hand+Vector2.from_angle(ang)*10,Color("e6a16c"))
		return
	var arc: float = float(w["arc"])
	prog = smoothstep(0.02,0.96,prog)
	var a0: float = hero_look[3] if h.spin else h.face + arc*(prog-0.5)*(-1 if h.reverse_cut else 1)
	var spr := String(w["spr"])
	if not h.spin and spr in ["sword","shamshir"]:
		var rest := _side_ang(h.face,0.28)
		var swing := smoothstep(0,0.14,prog)-smoothstep(0.90,1,prog)
		a0 = lerp_angle(rest,a0,swing)
	Pix.held(world, spr, hand, a0)


# скучающая ночная стража: зевает раз в тринадцать секунд, у факела греет руки
func _guard_idle(e: Enemy) -> String:
	if air.sun > 0.5:
		return ""
	if fmod(e.t, 13.0) < 1.75:
		return "yawn"
	for t: Vector2 in lvl.torches:
		if absf(t.x - e.pos.x) < 85.0 and e.pos.y - t.y > 0.0 and e.pos.y - t.y < 190.0 and fmod(e.t, 13.0) > 6.0:
			return "warm"
	return ""


func _draw_enemy(e: Enemy) -> void:
	var up := Relics.lift(e)
	if up > 0.0:      # подброшен рогами: тень на земле, сам в воздухе
		Pix.shadow(world, e.pos + Vector2(0, -3), 18.0, 0.4)
		e.pos.y -= up
		_draw_foe(e)
		e.pos.y += up
		return
	_draw_foe(e)


func _draw_foe(e: Enemy) -> void:
	var c := world
	if e.job.has("draw"):
		e.job["draw"].call(self, e)
		return
	if e.job.has("rope") and not e.dead:
		Ropes.draw_guard(self, e)
		return
	if e.job.has("bogged") and not e.dead and Ropes.draw_bogged(self, e):
		return
	if e.type == "hound":
		_draw_hound(e)
		return
	if e.straw:
		school.draw_straw(self, e)
		return
	if NewArms.draw_asleep(self, e):
		return
	var style := e.style if e.style != "" else e.type
	var anim := "idle"
	var frame := 0
	var bite := ""                  # что жуёт (meals.gd)
	var look := e.face if e.gaze <= 0.0 else lerp_angle(e.face, (hero.pos - e.pos).angle(), e.gaze)
	if e.dead and e.job.has("laid"):
		var lie := Hush.lying(self, e, style)
		anim = lie[0]
		frame = lie[1]
		look = lie[2]
	elif e.dead:
		anim = "die"
		frame = 0 if e.dead_t < 0.15 else (1 if e.dead_t < 0.4 else 2)
	elif e.stagger_t>0:
		anim="hurt"
		frame=0 if e.stagger_t>0.08 else 1
	elif e.jump > 0.0:
		anim = "alert"
		frame = clampi(int((1.0 - e.jump / 0.45) * 3.0), 0, 2)
	elif e.windup > 0.0:
		anim = FoeArms.anim(e, "smooth_drawbow" if e.type=="archer" and e.armed else ("smooth_slash" if e.wid in ["sabre", "mace"] else "smooth_stab"))
		var duration := FoeArms.up(e, 0.7 if e.type=="archer" else (0.5 if e.armed else 0.32))
		frame = roundi((14 if anim=="smooth_drawbow" else 5)*smoothstep(0,duration,duration-e.windup))
	elif e.swing > 0.0:
		anim = FoeArms.anim(e, "smooth_drawbow" if e.type=="archer" and e.armed else ("smooth_slash" if e.wid in ["sabre", "mace"] else "smooth_stab"))
		frame = roundi(lerpf(14 if anim=="smooth_drawbow" else 5,24,clampf(1.0-e.swing/0.3,0,1)))
	elif e.job.has("felled") and e.stun > 0.0:
		# сбили с ног: лежит, под конец поднимается
		anim = "die"
		frame = 2 if e.stun > 0.35 else 1
	elif e.stun > 0.0:
		# оглушён: шатается, над головой кружат звёздочки
		anim = "hurt"
		frame = int(e.t * 3.0) % 2
		for k in 3:
			var sa := time * 5.0 + float(k) * TAU / 3.0
			c.draw_rect(Rect2(e.pos.x + cos(sa) * 16.0 - 2.0, e.pos.y - 96.0 + sin(sa) * 5.0, 4, 4), Color("ffe08a"))
	elif e.moving:
		var fast := e.state in ["chase", "grab", "flee"] or e.state == "home" and e.mood > 100.0      # домой бегом: ноги бегут, а не идут
		anim = "dash" if fast else "stride"
		frame = int(e.gait)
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
	elif Meals.snack(self, e) != "":
		bite = Meals.snack(self, e)
		anim = Meals.anim(bite, 0)
		frame = int(e.t * 9.0) % Meals.FRAMES
	elif e.anim in ["sip", "point"]:
		anim = e.anim
		frame = int(e.t * 4.0) % (8 if anim == "sip" else 2)
	elif not _is_civ(e) and e.state == "patrol" and e.alert < 0.05 and _guard_idle(e) != "":
		anim = _guard_idle(e)
		frame = int(fmod(e.t, 13.0) * 4.5) if anim == "yawn" else int(e.t * 3.0) % 4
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
	mod.a = clampf(float(e.job.get("exit", 1.0)), 0.0, 1.0)      # входит в дверь
	if not e.dead:
		Pix.shadow(c, e.pos + Vector2(0, -3), 22.0, 0.5 * mod.a)
	var lantern_back := e.type == "watch" and sin(e.face) < -0.3
	if e.type == "watch" and lantern_back and not e.dead:
		Pix.spr(c, "lantern", _lantern_pos(e) + Vector2(0, 14), 3, 0)
	# оружие: если стражник смотрит от нас, оно за телом
	var back_view: bool = String(Pix.Thief.facing(Vector2.from_angle(e.face))[0]) in ["up", "ne"]
	# копьё в дозоре стоит за плечом, чтобы древко не пересекало лицо
	var rest_spear: bool = e.type == "guard" and not e.gang and e.wid != "sabre" and FoeArms.of(e).is_empty() and e.armed and not e.dead and not (e.windup > 0.0 or e.swing > 0.0 or e.state == "chase")
	var behind: bool = back_view or rest_spear
	var motion := e.step_dir if e.moving and not e.dead else Vector2.ZERO
	var pose := anim if motion.is_zero_approx() else "upper_"+anim
	if behind:
		_draw_enemy_weapon(e,style,pose,frame)
	var gait := "dash" if e.state in ["chase","grab","flee"] or e.state == "home" and e.mood > 100.0 else "stride"
	if bite != "" and sin(look) < -0.3:      # ест лицом к нам, а не к прилавку
		look = 0.3 if posmod(int(e.home.x), 2) else PI - 0.3
	_spr_rig(style,look,anim,frame,e.pos+Vector2(0,8 if e.dead else 0),mod,motion,gait,int(e.gait))
	if bite != "":
		Meals.food(self, c, style, anim, frame, look, e.pos, bite, 0.3)
	if not behind:
		_draw_enemy_weapon(e,style,pose,frame)
	elif rest_spear and not back_view:
		Pix.fist(c, _hand(style, pose, frame, e.face, e.pos), Rig.STYLES[Dress.plain(style)]["skin"])
	if e.type == "watch":
		if e.dead:
			Pix.spr(c, "lantern", e.pos + Vector2(30, 4), 3, 1)
		elif not lantern_back:
			Pix.spr(c, "lantern", _lantern_pos(e) + Vector2(0, 14), 3, 0)
	Prowl.eyes(self, e)
	if e.job.has("keys") and not e.robbed and not e.dead:
		Pix.spr(c, "keyring", e.pos + Vector2(-13, -22 + (2 if e.moving and int(e.gait) % 6 < 3 else 0)), 2)


func _draw_enemy_weapon(e: Enemy, style: String, anim: String, frame: int) -> void:
	if e.dead or not e.armed:
		return
	var mat_was: String = Pix.mat      # жертву рисуют посреди вора: его оружие не должно сменить цвет
	Pix.mat = Tiers.mat_of(self, e)
	_draw_enemy_arm(e, style, anim, frame)
	Pix.mat = mat_was


func _draw_enemy_arm(e: Enemy, style: String, anim: String, frame: int) -> void:
	if e.dead or not e.armed:
		return
	var c := world
	var hand := _hand(style, anim, frame, e.face, e.pos)
	var skin: Color = Rig.STYLES[Dress.plain(style)]["skin"]
	if FoeArms.draw(self, e, hand, skin):
		return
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
	# обратный удар идёт снизу вверх: оружие отведено в другую сторону
	var hx := sx
	if e.armed and (e.windup > 0.0 or e.swing > 0.0) and fx.smear.now(e) == "back":
		hx = -sx
	if e.type == "shield":
		# щит впереди (сбит пинком — опущен), булава в руке
		var ma := _side_ang(face, 0.85)
		if e.windup > 0.0:
			ma = face - 1.6 * hx
		elif e.swing > 0.0:
			ma = face + (-1.6 + 2.2 * swing_k) * hx
		Pix.held(c, "mace", hand, ma, skin)
		var sp := e.pos + dir * (20.0 if e.brk_t <= 0.0 else 8.0) + Vector2(0, -30 if e.brk_t <= 0.0 else -10)
		if sin(e.face) < -0.3:
			sp.y -= 4.0
		Pix.spr(c, "shield", sp + Vector2(0, 18), 3, 0, false, Color(0.8, 0.8, 0.8) if e.brk_t > 0.0 else Color.WHITE)
	elif e.gang:
		# разбойник бьёт сплеча тем, что нашёл
		var ga := _side_ang(face, 0.75)
		if e.windup > 0.0:
			ga = face - 1.8 * hx
		elif e.swing > 0.0:
			ga = face + (-1.8 + 2.5 * swing_k) * hx
		Pix.held(c, {"dagger": "dagger", "mace": "mace"}.get(e.wid, "shamshir"), hand, ga, skin)
	elif e.type == "guard" and e.wid != "sabre":
		if fight:
			var ext := 0.0
			if e.swing > 0.0:
				ext = sin(swing_k * PI) * 40.0
			elif e.windup > 0.0:
				ext = -14.0
			# третий удар — древком вбок
			var side: bool = fx.smear.now(e) == "side"
			var turn := (0.9 if e.windup > 0.0 else 0.9 - 1.8 * swing_k) * sx if side and (e.windup > 0.0 or e.swing > 0.0) else 0.0
			Pix.held(c, "spear", hand, face - turn, skin, maxf(0.0, 11.0 - (0.0 if side else ext) / 3.0))
		else:
			# копьё стоймя, остриём вверх
			Pix.held(c, "spear", hand, -PI / 2.0 + 0.17 * sx, skin, 6.0)
	elif e.type == "watch" or e.wid == "sabre":
		# сабля: в замахе отведена назад, в ударе проходит дугой
		var sa := _side_ang(face, 0.75)
		if e.windup > 0.0:
			sa = face - 2.0 * hx
		elif e.swing > 0.0:
			sa = face + (-2.0 + 2.8 * swing_k) * hx
		Pix.held(c, "sword", hand, sa, skin)
	else:
		# лук: целится по выстрелу, в дозоре держит стоймя
		if e.windup>0:
			var pull := smoothstep(0,0.7,0.7-e.windup)
			var nock := hand-dir*(9+22*pull)
			for k in [-1,1]:
				c.draw_line(hand+dir.orthogonal()*18*k,nock,Color("f7ddb3"),1.5)
			c.draw_line(nock,nock+dir*42,Color("eab879"),3)
			Pix.fist(c,nock,skin)
		Pix.held(c, "bow", hand + (dir * 4.0 if fight else Vector2(sx * 9.0, 0.0)), face if fight else _side_ang(face, 0.0), skin)

func _draw_proj(p: Dictionary) -> void:
	var pos: Vector2 = p["pos"] + Vector2(0, -float(p.get("lift", 0.0)))
	var dir: Vector2 = p["vel"].normalized()
	if p.kind=="bolt":
		world.draw_line(pos-dir*65,pos-dir*28,Color("79ebe369"),2)
		_bolt(pos,dir)
		return
	if p.kind in ["knife", "dart"]:
		NewArms.draw_proj(world, p, pos, dir)
		return
	if p.kind=="ball":
		world.draw_line(pos-dir*22,pos,Color("ffce83"),3)
		world.draw_circle(pos,4,Color("563b32"))
		return
	if p["kind"] == "stone":
		world.draw_circle(pos, 5.0, Color("8a8478"))
		world.draw_circle(pos + Vector2(-1, -1), 2.5, Color("b0a898"))
		return
	var col := Color("d8c8a0") if p["own"] == "hero" else Color("ffb08a")
	world.draw_line(pos - dir * 18.0, pos + dir * 6.0, col, 3.0)
	world.draw_rect(Rect2(pos.x - 3, pos.y - 3, 6, 6), Color("f2f6fa"))


func _draw_pick() -> void:
	var pk: Dictionary = hero.pick
	var bp: Vector2 = hero.pos + Vector2(-90, -135)
	world_top.draw_rect(Rect2(bp.x - 6, bp.y - 6, 192, 58), Color(0, 0, 0, 0.78))
	world_top.draw_rect(Rect2(bp.x, bp.y + 14, 180, 14), Color("2a2438"))
	var zone: float = pk["zone"]
	var half: float = pk["w"] / 2.0 if pk.has("who") else 0.075 + Picks.wide(self) + 0.02 * float(_up("picks"))
	world_top.draw_rect(Rect2(bp.x + 180.0 * (zone - half), bp.y + 14, 360.0 * half, 14), Color("49b36a"))
	var mx: float = bp.x + 180.0 * float(pk["pos"])
	world_top.draw_rect(Rect2(mx - 2, bp.y + 9, 5, 24), Color("ffe08a") if pk["flash"] <= 0.0 else Color("ffffff"))
	for i in int(pk["pins"]):
		var col := Color("f4d03f") if i < int(pk["cur"]) else Color("5a5470")
		world_top.draw_rect(Rect2(bp.x + i * 22, bp.y - 2, 16, 8), col)
	world_top.draw_string(ThemeDB.fallback_font, Vector2(bp.x, bp.y + 47), Opt.say("E в зелёном"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))


# ---------- интерфейс ----------

# Одна раскладка жизненных показателей для улицы, крыш и домов.
func draw_vitals(c: CanvasItem, first_heart: Vector2) -> void:
	for k in hero.max_hp:
		var at := first_heart + Vector2(k * Vitals.STEP, 0)
		Pix.spr_center(c, "heart" if k < hero.hp else "heart0", at, 2)
		if not net.swapped and not Meals.mended.is_empty() and k >= int(Meals.mended["from"]) and k < int(Meals.mended["to"]):      # от еды: сердце вспыхивает и растёт на миг
			var u: float = float(Meals.mended["t"]) / 0.9
			c.draw_arc(at, 8.0 + 14.0 * (1.0 - u), 0.0, TAU, 20, Color(1.0, 0.72, 0.72, u), 3.0)
			if u > 0.6:
				Pix.spr_center(c, "heart", at, 3)
	# Каждому контейнеру сердца соответствует одна лепёшка; сытость по-прежнему 0..100.
	var total_halves := hero.max_hp * 2
	var halves := clampi(ceili(hunger * total_halves / 100.0), 0, total_halves)
	var art := "bread_sick" if hero.sick_t > 0 else ("bread_low" if hunger < 25 else "bread")
	for k in hero.max_hp:
		var bob := 0 if hunger >= 25 else roundi(sin(time * 5 + k) * 1.5)
		Pix.spr_center(c, art, first_heart + Vector2(k * Vitals.STEP, 21 + bob), 2, clampi(halves - 2 * k, 0, 2))
	Needs.draw(self, c, first_heart + Vector2(0, 42), Vitals.STEP)


func draw_hud(c: CanvasItem) -> void:
	if not Stage.on.is_empty():
		Stage.draw_hud(self, c)
		pause.draw(self, c)
		return
	if Kovka.on(self):
		Kovka.draw(self, c)
		pause.draw(self, c)
		return
	Needs.screen(self)
	Pain.screen(self)
	if mode == "play" and streets.place == "street":
		Vitals.shades(c)
	if mode in ["play", "lair"] and jail == null and scene == null:
		Frost.draw(self, c)
		Chill.draw(self, c)
		Skies.draw(self, c)
	Bosses.Buran.screen(self, c)      # песок в глазах от атамана
	if mode == "play" and streets.place != "street":
		streets.draw_inside(self,c)
		pause.draw(self, c)
		return
	var f := ThemeDB.fallback_font
	if blink > 0.0 and mode == "play":
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.05, minf(1.0, blink * 1.4)))
	if bell_flash > 0.0:
		# колокол: экран вспыхивает тревожным красно-золотым
		# слабая вспышка не мигает
		var bf: float = bell_flash * (0.6 + 0.4 * sin(time * 30.0) if Opt.v["flash"] >= 1.0 else 0.8) * float(Opt.v["flash"])
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0.9, 0.35, 0.15, 0.22 * bf))
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(1.0, 0.7, 0.3, 0.6 * bf), false, 10.0)
	if mode in ["title", "name", "settings", "diff"]:
		title_screen.saved = "" if hero_name.strip_edges() == "" else menu.about(hero_name, day_n, bank)
		title_screen.render(c, mode, name_buf, time, get_viewport().get_mouse_position(), DIFFS, 0 if difficulty == "pickpocket" else 1)
		if menu.waiting:
			menu.draw_wait(c)
		elif menu.page == "ask":
			menu.draw_ask(c)
		return
	if mode == "lair":
		_draw_lair_hud(c)
		if not Chapter.active(self):      # идёт обучение: панель уюта не лезет под карточку
			Tableware.draw_hud(self, c)
		tutor.draw(self, c)
		_draw_sleep(c)
		pause.draw(self, c)
		Chapter.draw(self, c)
		Chapter2.draw(self, c)
		Lesson.draw(self, c)
		Guides.draw(self, c)
		Cart.draw(self, c)
		if scene != null:
			_draw_scene(c)
		return
	# заставка района: полосы, имя и подзаголовок
	if title_t > 0.0 and mode == "play" and hero.trade == null:
		var intro: Dictionary = DTEXT[DISTRICTS[district]]
		var under := String(intro.get("sub", ""))
		if _is_day():
			under = "Ярмарка Сиаб" if district == 0 else ("Дневная улица" if town == null else under)
		Frame.title(c, String(intro["name"]), under, TitleScreen.MOSAIC, f, 3.2 - title_t, 3.2)
	Vitals.medal(self, c)
	draw_vitals(c, Vitals.FIRST)
	Vitals.coat(self, c)
	Pix.spr_center(c, "coin", Vitals.COINS, 2)
	_ink(c, f, Vitals.COINS + Vector2(14, 6), "%d" % _means(), HORIZONTAL_ALIGNMENT_LEFT, 72.0, 17, Color("f4d03f"))
	var purse_end := Vitals.pocket(self, c, f, Vitals.COINS.x + 14.0 + f.get_string_size(str(_means()), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
	Dishes.draw(self, c, Vector2(maxf(116.0, purse_end + 24.0), 98))
	var dtx: Dictionary = DTEXT[DISTRICTS[district]]
	if hero.key or town != null and trophies > 0:
		# цель у вора: золотой ключик вместо длинной надписи
		var kp := Vector2(46, 137)
		c.draw_circle(kp, 10.0, Color(0.07, 0.05, 0.05, 0.85))
		c.draw_rect(Rect2(kp.x + 4, kp.y - 4, 29, 13), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_circle(kp, 8.0, Color("f4d03f"))
		c.draw_circle(kp, 3.0, Color("2a2438"))
		c.draw_rect(Rect2(kp.x + 6, kp.y - 2, 24, 5), Color("f4d03f"))
		c.draw_rect(Rect2(kp.x + 22, kp.y + 3, 4, 6), Color("f4d03f"))
		c.draw_rect(Rect2(kp.x + 28, kp.y + 3, 3, 4), Color("f4d03f"))
	Strip.hud(self, c, 159.0 if hero.key or town != null and trophies > 0 else 127.0)
	# район и время; ниже — только то, что сейчас важно
	var dname: String = "%s  %d/%d" % [dtx["name"], district + 1, 2] if district < 2 and town == null else String(dtx["name"])
	if houses.on:
		dname = houses.title(self)
	var ctext := _clock_text()
	var stext: String = Seasons.NAMES[season()] + Skies.sign_(self)
	if Fest.title(self) != "":
		stext = Seasons.NAMES[season()] + ", " + Fest.title(self)
	# без плашки: место крупно, под ним время года и часы
	_ink(c, f, Vector2(0, 34), dname, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 19, Color("f6e6c4"))
	_ink(c, f, Vector2(0, 58), ctext, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 15, Color("ffe08a"))
	var cw := f.get_string_size(ctext, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	c.draw_set_transform(Vector2(1250.0 - cw - 16.0, 53), 0.0, Vector2(0.62, 0.62))
	c.draw_circle(Vector2.ZERO, 19.0 if _clock_is_day() else 14.0, Color(0.07, 0.05, 0.05, 0.45))
	_draw_sun_icon(c, Vector2.ZERO)
	c.draw_set_transform(Vector2.ZERO)
	_ink(c, f, Vector2(0, 58), stext, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0 - cw - 34.0, 14, [Color("f7c9d6"), Color("cfe39a"), Color("f0b45a"), Color("cfe0f5")][season()])
	var ry := 82.0
	if wanted:
		_ink(c, f, Vector2(0, ry), "Тебя ищут!", HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 16, Color("ff6a5a"))
		ry += 20.0
	elif heat > 0:
		_ink(c, f, Vector2(0, ry), "Розыск %d" % heat, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 14, Color("ff9a7a"))
		ry += 20.0
	if bounty.gold > 0 and lvl.key != "school":
		_ink(c, f, Vector2(0, ry), bounty.text(), HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 14, Color("ffc46a"))
		ry += 20.0
	if Dwellers.task != null and town != null:
		_ink(c, f, Vector2(0, ry), "Поручение: " + Dwellers.goal(self), HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 14, Color("9fe0c0"))
		ry += 20.0
	ry = Goals.draw(self, c, f, ry)
	var works_line: String = Yard.Estate.line(self) if lvl.key != "school" else ""
	if works_line != "":
		_ink(c, f, Vector2(0, ry), works_line, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 14, Color("e8c088"))
		ry += 20.0
	ry = Doves.draw_line(self, c, f, ry)
	var beds_line := Supply.line(self)
	if beds_line != "":
		_ink(c, f, Vector2(0, ry), beds_line, HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 14, Color("a8d878"))
		ry += 20.0
	if town != null:
		ry = _draw_way(c, f, ry)
	if streets.task() != "":
		_ink(c, f, Vector2(0, ry), streets.task(), HORIZONTAL_ALIGNMENT_RIGHT, 1250.0, 14, Color("86e5d1"))
	arsenal.draw(self,c,get_viewport().get_mouse_position())
	# укрытие и толпа
	var hs := ""
	if hero.hide != null and hero.hide["phase"] == "inside":
		hs = "E — вылезти"
	elif night.sign_text(self) != "":
		hs = night.sign_text(self)
	elif hero.crowd:
		hs = ""      # достаточно зелёного кольца под вором
	elif hero.cover_t > 0.0:
		hs = "Под чапаном %d" % int(ceil(hero.cover_t))
	elif Robe.on != "" and not houses.on:
		hs = "Чужой халат: не подпускай близко"
	if hs != "":
		var hw := f.get_string_size(hs, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var hy := 104.0 if lvl.key == "school" else 83.0     # на уроке сверху слова Салима
		Frame.panel(c, Rect2(640 - hw / 2.0 - 16, hy, hw + 32, 33), 1.0, false)
		c.draw_string(f, Vector2(0, hy + 23), hs, HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 18, Color("cfe8ff"))
	if blade_card_t > 0.0 and blade_card != "":
		_draw_blade_card(c)
	# заметность: свет и шум
	var light := _light_at(hero.pos)
	Vitals.senses(self, c, light, noise_vis)
	# тревога
	var chasing := 0
	for e: Enemy in enemies:
		if not e.dead and e.state == "chase" and not e.far:
			chasing += 1
	Glory.draw_hud(self, c)
	if lvl.key == "deep":
		deep.draw_hud(self, c)
	elif chasing > 0:
		c.draw_string(f, Vector2(0, 140 if hs != "" or lvl.key == "school" else 108), "" if not Guild.show.is_empty() or not Bosses.F.is_empty() else "ПОГОНЯ", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 26, Color("ff5a4a"))
	# сообщение: одно, самое свежее, внизу между панелями
	if mode == "play" and not msgs.is_empty() and Talk.on == null:
		var m: Dictionary = msgs[msgs.size() - 1]
		var a := clampf(m["t"], 0.0, 1.0)
		var sz := f.get_multiline_string_size(m["text"], HORIZONTAL_ALIGNMENT_CENTER, 660.0, 18, 2)
		var top := 700.0 - sz.y
		Frame.panel(c, Rect2(640.0 - sz.x / 2.0 - 18.0, top - 8.0, sz.x + 36.0, sz.y + 16.0), a, false)
		c.draw_multiline_string(f, Vector2(310, top + f.get_ascent(18)), m["text"], HORIZONTAL_ALIGNMENT_CENTER, 660.0, 18, 2, Color(1, 1, 1, a))
	tutor.draw(self, c)
	if lvl.key == "school" and mode == "play":
		school.draw_hud(self, c)
	if hero.trade != null and mode == "play":
		_draw_trade(c)
	if mode == "play":
		Yard.draw_hud(self, c, f)
		Farm.draw_hud(self, c)
		Guild.draw_hud(self, c, f)
		Bosses.draw_hud(self, c, f)
		Talk.draw(self, c, f)
	# курсор-прицел
	if live and mode == "play" and hero.trade == null and Talk.on == null and pause.open == "" and not pause.is_game_paused() and not hero.dead and (gorge.above() or gorge.u >= 1.0):
		var at := Vector2(640, 360) if gorge.held else get_viewport().get_mouse_position()
		var gap := 7.0 - 4.0 * hero.charge / 0.6
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			c.draw_line(at + d * gap, at + d * (gap + 9.0), Color(0, 0, 0, 0.8), 5.0)
			c.draw_line(at + d * (gap + 1.0), at + d * (gap + 8.0), Color("7ee0a0") if hero.charge >= 0.6 else (Color("fff04a") if gorge.held and gorge.sight != null else Color.WHITE), 2.0)
		c.draw_circle(at, 2.0, Color("ff6a5a"))
	pause.draw(self, c)
	Chapter.draw(self, c)
	Chapter2.draw(self, c)
	Lesson.draw(self, c)
	Guides.draw(self, c)
	Cart.draw(self, c)
	if mode in ["dead","win"]:
		_draw_run_result(c)


# под часами: куда идти домой и к метке на карте
# надпись без подложки: тёмный ободок, чтобы читалась и на светлой мостовой днём
func _ink(c: CanvasItem, f: Font, at: Vector2, text: String, side: int, width: float, size: int, col: Color) -> void:
	c.draw_string_outline(f, at, text, side, width, size, 5, Color(0.07, 0.05, 0.05, 0.85))
	c.draw_string(f, at, text, side, width, size, col)


func _draw_way(c: CanvasItem, f: Font, y: float) -> float:
	var list := [["Дом", (town.cell_off("home") + Vector2(40.0, 14.6)) * TS]]
	if town.mark != "" and town.mark != lvl.key:
		list.append([String(DTEXT[town.mark]["name"]) if town.mark in places_seen else "Метка", town.cell_of(town.mark)["start"] * TS])
	list.append_array(Way.signs(self))
	if night.on and not night.won:
		list.append(["Дэв", night.spot])
	if net.with_friend():
		list.append(net.way(self))
	for it in list:
		var to: Vector2 = it[1] - hero.pos
		if to.length() < 420.0:
			continue
		var v := to.normalized()
		var side := Vector2(-v.y, v.x)
		var o := Vector2(1240, y - 5)
		c.draw_colored_polygon(PackedVector2Array([o + v * 13.0, o - v * 9.5 + side * 9.5, o - v * 5.0, o - v * 9.5 - side * 9.5]), Color(0.07, 0.05, 0.05, 0.85))
		c.draw_colored_polygon(PackedVector2Array([o + v * 9.0, o - v * 6.0 + side * 6.0, o - v * 2.5, o - v * 6.0 - side * 6.0]), Color("ffe08a"))
		_ink(c, f, Vector2(0, y), String(it[0]), HORIZONTAL_ALIGNMENT_RIGHT, 1222.0, 14, Color("f1ddb2"))
		y += 20.0
	Way.draw_arrow(self, c)
	return y


func _run_result_ready() -> bool:
	return not autotest and mode in ["dead","win"] and mode_t > 1.0


func _draw_run_result(c:CanvasItem) -> void:
	var win := mode == "win"
	var age := maxf(0.0,mode_t)
	var fade := smoothstep(0.05,0.65,age)
	var rise := smoothstep(0.16,0.74,age)
	var ink := Color("efe7d4") if win else Color("f0d7c6")
	var trim := Color("d7b777") if win else Color("af7970")
	var shade := Color("193331") if win else Color("33232b")
	var f := ThemeDB.fallback_font
	var r := Rect2(205,186+18*(1-rise),870,343) if win else Rect2(330,224-16*(1-rise),620,254)
	var p := r.position
	var cx := r.size.x/2
	c.draw_rect(Rect2(0,0,1280,720),Color(0.025,0.055,0.075,0.55*fade) if win else Color(0.09,0.04,0.06,0.58*fade))
	c.draw_rect(Rect2(p+Vector2(4,8),r.size),Color(0,0,0,0.3*rise))
	c.draw_rect(r,Color(shade,0.97*rise))
	c.draw_rect(r,Color(trim,0.9*rise),false,2)
	c.draw_rect(r.grow(-6),Color(trim,0.29*rise),false,1)
	var crest := p+Vector2(cx,42)
	if win:
		for j in 8:
			var dir := Vector2.RIGHT.rotated(j*PI/4)
			c.draw_line(crest+dir*14,crest+dir*22,Color(trim,rise),1.5,true)
		c.draw_circle(crest,12,Color(trim,0.92*rise))
		c.draw_arc(crest,8,0,TAU,32,Color(shade,rise),1,true)
	else:
		# Three iron bars, enclosed rather than a gold success seal.
		for j in [-1,0,1]:
			c.draw_line(crest+Vector2(j*8,-11),crest+Vector2(j*8,11),Color(trim,rise),3,true)
		c.draw_line(crest+Vector2(-13,-5),crest+Vector2(13,-5),Color(trim,rise),2)
		c.draw_line(crest+Vector2(-13,6),crest+Vector2(13,6),Color(trim,rise),2)
	c.draw_line(crest+Vector2(-112,0),crest+Vector2(-32,0),Color(trim,0.52*rise),1)
	c.draw_line(crest+Vector2(32,0),crest+Vector2(112,0),Color(trim,0.52*rise),1)
	var title := "Тебя поймали"
	var detail := "Добыча потеряна"
	if win:
		var wdt:Dictionary=DTEXT[win_info.get("district","bazaar")]
		if win_info.get("city",false):
			title="Зулмат-бека больше нет" if town!=null and town.gone.has("palace") else "Добыча дома!"
			detail="Добыча: %d" % win_info.coins
			if int(win_info.key)>0: detail+="   Трофеи: +%d" % win_info.key
		elif win_info.get("escaped",false):
			title="Ты ушёл подземным ходом"
			detail="Сдано в тайник: %d   %s" % [int(win_info.coins)+int(win_info.key),wdt.left]
		else:
			title={"registan":"Ты ушёл с астролябией Улугбека!","mahalla":"Ты ушёл с податями махалли!","shahizinda":"Ты ушёл с серебром Зулмат-бека!","palace":"Зулмат-бека больше нет"}.get(win_info.get("district",""),"Ты ушёл с добычей!")
			detail="Добыча: %d" % win_info.coins
			if int(win_info.key)>0: detail+="   Ключ: +%d" % win_info.key
			detail+="   %s: +%d" % [wdt.goal,win_info.get("goal",0)]
	var ht := 36
	while ht>22 and TitleScreen.MOSAIC.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,ht).x > r.size.x-70: ht-=1
	c.draw_string(TitleScreen.MOSAIC,p+Vector2(25,112),title,HORIZONTAL_ALIGNMENT_CENTER,r.size.x-50,ht,Color(ink,rise))
	c.draw_string(f,p+Vector2(28,155),detail,HORIZONTAL_ALIGNMENT_CENTER,r.size.x-56,20,Color(ink,rise))
	if win:
		if int(win_info.bonus)>0:
			c.draw_string(f,p+Vector2(28,194),"Бонус за тихое прохождение: +%d" % win_info.bonus,HORIZONTAL_ALIGNMENT_CENTER,r.size.x-56,18,Color(Color("a8d1c3"),rise))
		c.draw_string(f,p+Vector2(28,232),"В логове теперь %d монет" % win_info.bank,HORIZONTAL_ALIGNMENT_CENTER,r.size.x-56,22,Color(trim,rise))
		if not museum.fresh.is_empty():
			c.draw_string(f,p+Vector2(28,174),"Для коллекции: "+", ".join(museum.fresh),HORIZONTAL_ALIGNMENT_CENTER,r.size.x-56,16,Color(Color("ffe08a"),rise))
		if bounty.gain>0:
			c.draw_string(f,p+Vector2(28,262),"Награда за твою голову: %d  (+%d)" % [bounty.gold,bounty.gain],HORIZONTAL_ALIGNMENT_CENTER,r.size.x-56,16,Color(Color("e8a27c"),rise))
	var footer:=p+Vector2(34,r.size.y-59)
	c.draw_line(footer,footer+Vector2(r.size.x-68,0),Color(trim,0.48*rise),1)
	if _run_result_ready():
		var return_label: String = Opt.say("E — в логово" if win else "E — в зиндан")
		c.draw_string(f,footer+Vector2(0,32),return_label,HORIZONTAL_ALIGNMENT_CENTER,r.size.x-68,17,ink)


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
	den.bake()


func _enter_lair() -> void:
	var came := mode
	mode = "lair"
	mode_t = 0.0
	Yard.building = false
	Talk.close()
	den.enter()
	Yard.Burrow.furnish(self)
	if came == "dead":
		net.den.caught(self)
	# дома инвентарь — это то, что донесено
	hero.inv = stock_inv
	Pouch.home(self)
	hero.bag = stock_bag      # достал из сундука — понесёт с собой
	_restore_stock_hand()
	smithy.come_home(self, came)
	runes.come_home(self, came)
	hero.bag = []
	hero.pick = null
	hero.charge = 0.0
	pause.open = ""
	msgs = []
	floaters = []
	shake = 0.0
	lair_msg = ""
	lair_msg_t = 0.0
	if came == "win":
		_lair_say("Добыча у тебя. В общий сундук положишь сам, если захочешь." if net.den.on(self) else "Добыча в тайнике.")
	elif came == "dead":
		_lair_say("Еле унёс ноги.")
	if scribe_news != "":
		_lair_say(scribe_news)
		scribe_news = ""
	elif Talents.points > 0 and not Talents.spent:
		_lair_say("Есть %d %s. Трать в навыках (Tab) и на наковальне." % [Talents.points, Talents.word(Talents.points)])
	if bank_overflow > 0 and came == "win":
		_lair_say("Тайник полон: %d монет пропало. Нужен сундук." % bank_overflow)
		bank_overflow = 0
	if came == "dead":
		if jail != null and jail_news != "":
			_lair_say(jail_news)
		else:
			_sentence()
			_lair_say(jail_news)
		jail_news = ""
	elif came == "win" and not scn and not foreign and randf() < _inspect_chance():
		_start_inspect()
	if not booting and not foreign:
		_story_check()


var jail_news := ""


# схватили: стража отводит вора в зиндан
func _sentence() -> void:
	heat += 1
	var jd: int = int(DIFFS[difficulty]["jail"])
	var lost := 0 if net.den.on(self) else int(float(bank) * float(DIFFS[difficulty]["bank_loss"]))
	bank -= lost
	jail_news = "Стража схватила вора и бросила в зиндан на %s.%s" % ["день" if jd == 1 else _days(jd), (" Из тайника растащили %d монет." % lost) if lost > 0 else ""]
	_to_jail(jd, jail_news)


func _lair_say(text: String) -> void:
	if time - _fail_t < 4.0:
		text = SAVE_FAIL      # «Куплено» не закроет то, что покупка не записалась
	lair_msg = Opt.say(text)
	lair_msg_t = 4.0


func _update_lair(dt: float, key_enter: bool) -> void:
	Father.tell(self)
	if scene != null:
		_update_scene(key_enter)
		return
	hero.t += dt
	Skills.flash = maxf(0.0, Skills.flash - dt)
	Shop.tick(self)
	sleep_t = maxf(0.0, sleep_t - dt)
	if clock + dt >= CYCLE:
		day_n += 1       # рассвет застал дома: день сменился и здесь
	if first_out and day_n == 1 and clock < FIRST_EVENING:
		clock = minf(clock + dt, FIRST_EVENING)     # новичок осматривается в логове: вечер его дождётся
	else:
		clock = fposmod(clock + dt, CYCLE)
	lair_msg_t -= dt
	_garden_sync()
	Cellar.tick(self, dt)
	Winter.tick(self)
	if jail == null:
		Frost.lair(self, dt)
		Chill.soak = maxf(0.0, Chill.soak - 12.0 * dt)      # дома сухо
		Skies.home(self, dt)
	if jail == null and inspect == null:
		museum.morning(self)
	net.den.alone(self)
	if jail != null:
		if not net.den.jail(self, dt):
			_update_jail()
		return
	if inspect != null:
		_update_inspect(dt)
		return
	Talk.update(self, dt)
	FirstArm.tick(self, dt)
	den.update(self, dt)
	Lesson.tick(self)
	MoveLevels.tick(self)
	News.tick(self)
	Cart.tick(self, dt)


# куда можно выйти из логова: новые места открывает сюжет
func _dests() -> Array:
	if city_on or live and not scn:
		# своя дверь и станции, куда из логова лежат рельсы
		dest = "home"
		return Under.places()
	var dl := ["bazaar", "mahalla"]
	if "shahizinda" in DISTRICTS and _story_seen("fence_intro"):
		dl.append("shahizinda")
	if "palace" in DISTRICTS and _story_seen("palace"):
		dl.append("palace")
	if not (dest in dl):
		dest = "bazaar"
	return dl


func _lair_lights() -> void:
	var list := []
	for v: Vector4 in (zindan.lights() if jail != null else den.lights(self, time)):
		if zoom > 1.0:
			v.x -= Lounge.shift.x      # кадр подъехал к дивану: свет едет с ним
			v.y -= Lounge.shift.y
		# сильные — огонь факелов, слабые — ровный свет фонарей зала
		list.append([v, Color(1.0, 0.64, 0.32, 0.0) if v.w > 0.74 else Color(0.80, 0.62, 0.42, 0.0)])
	_push_lights(list)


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
	if jail != null:
		_draw_jail_room(world)
		return
	den.draw(self, world)
	Chapter.mark(self, world)
	Chapter2.mark(self, world)
	Lesson.mark(self, world)


func _draw_lair_hud(c: CanvasItem) -> void:
	if jail != null:
		zindan.hud(self, c)
		return
	var f := ThemeDB.fallback_font
	if scene != null:
		return
	Vitals.medal(self, c)
	Pix.spr_center(c, "coin", Vector2(106, 34), 2)
	_ink(c, f, Vector2(120, 41), "%d / %d" % [bank, _bank_cap()], HORIZONTAL_ALIGNMENT_LEFT, 180.0, 18, Color("f4d03f"))
	c.draw_set_transform(Vector2(106, 61), 0.0, Vector2(0.62, 0.62))
	_draw_sun_icon(c, Vector2.ZERO)
	c.draw_set_transform(Vector2.ZERO)
	var dayl := "день %d, %s" % [day_n, _clock_text()]
	_ink(c, f, Vector2(120, 66), dayl, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Color("f6e6c4"))
	if Talents.points > 0:      # есть что потратить
		var sx := 134.0 + f.get_string_size(dayl, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		Talents.star(c, Vector2(sx, 61), 7.0)
		_ink(c, f, Vector2(sx + 11, 67), str(Talents.points), HORIZONTAL_ALIGNMENT_LEFT, 28.0, 15, Talents.TINT)
	if net.den.on(self):
		Frame.panel(c, Rect2(24, 102, 214, 34))
		c.draw_string(f, Vector2(38, 125), "твой кошелёк: %d" % own_purse, HORIZONTAL_ALIGNMENT_LEFT, 190.0, 17, Color("f4d03f"))
	if jail == null and inspect == null and not foreign and not Yard.building and Talk.on == null:
		var hint: String = Opt.say("B  строить     B держать у вещи  переставить" + ("     ЛКМ по стене  копать" if Yard.Burrow.untouched() else ""))
		var hw := f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_ink(c, f, Vector2(1250.0 - hw, 34), hint, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color("ffe9a0"))
	if inspect == null:
		Yard.draw_hud(self, c, f)
		Talk.draw(self, c, f)
	if lair_msg_t > 0.0 and lair_msg != "" and not Yard.building and Talk.on == null:
		var a := clampf(lair_msg_t, 0.0, 1.0)
		var sz := f.get_multiline_string_size(lair_msg, HORIZONTAL_ALIGNMENT_CENTER, 640.0, 17, 2)
		var mid := 640.0 if inspect == null else 360.0   # справа вопросы стражи
		Frame.panel(c, Rect2(mid - sz.x / 2.0 - 18.0, 700.0 - sz.y - 8.0, sz.x + 36.0, sz.y + 16.0), a, false)
		c.draw_multiline_string(f, Vector2(mid - 320.0, 700.0 - sz.y + f.get_ascent(17)), lair_msg, HORIZONTAL_ALIGNMENT_CENTER, 640.0, 17, 2, Color(1, 0.95, 0.8, a))
	if inspect != null:
		_draw_inspect(c)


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


const Frame := preload("res://frame.gd")
const Seasons := preload("res://seasons.gd")
const Frost := preload("res://frost.gd")      # холод зимой
const Cellar := preload("res://cellar.gd")    # сколько лежит еда, ледник, сушильня
const Winter := preload("res://winter.gd")    # зимний торг
const Facades := preload("res://facades.gd")
const DAY_DISTRICTS := ["bazaar", "shahizinda", "school"]


func _is_day() -> bool:
	if town != null or houses.on:
		return _clock_is_day()
	return daytime and DISTRICTS[district] in DAY_DISTRICTS and _clock_is_day()


func _is_civ(e: Enemy) -> bool:
	return e.type == "merchant" or e.type == "citizen"


# вор сейчас делает что-то, за что хватают: тянет товар, обчищает карман, взламывает, бьёт
func _crime_now() -> bool:
	var h := hero
	return h.steal != null or h.pick != null or Mask.odd(self) or h.atk_t > 0.0 and not night.truce(self)      # бить дэва не преступление


func _trade_stall(tx: float, ty: float, d: Dictionary) -> void:
	if Mourn.place(self, tx, ty, d):
		return
	if Winter.closed(self, d.get("name", "")):
		Winter.shut(self, tx, ty, d)
		return
	d = Winter.stock(self, Mourn.heir(d))
	if night.broken(d["name"], day_n):
		night.wreck(self, tx, ty, d)
		return
	# часть еды несвежая (ночью на прилавке пролежала дольше): над ней вьются мухи
	var bad := []
	for gid in d["goods"]:
		if GOODS[gid]["kind"] == "food" and randf() < Winter.stale(self, _is_day()):
			bad.append(gid)
	_prop("stall", tx, ty, [[Vector2(-24, -16), 24.0], [Vector2(24, -16), 24.0]], true, "trade", {"label": d["name"], "def": d, "goods": (d["goods"] as Array).duplicate(), "disc": {}, "m": null, "time": 0.0, "spoiled": bad})


# человек для декорации: рисуется как все, в списке enemies его нет
func _new_man(style: String, pos: Vector2) -> Enemy:
	var e := Enemy.new()
	e.type = "citizen"
	e.style = style
	e.pos = pos
	e.armed = false
	e.state = "walk"
	return e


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
	_merchants()
	if not _is_day():
		return
	_bahshi()
	var n := 0
	var tries := 0
	while n < Winter.folk(self, 9) and tries < 200:
		tries += 1
		var t := _civ_spot()
		if t.x < 0.0:
			continue
		var c := _civ("citizen", ["citizen", "citizen2", "citizen_w", "elder"][n % 4], t)
		c.cyc = randf_range(0.5, 3.0)
		c.face = randf() * TAU
		n += 1


# у каждого прилавка встаёт его хозяин
func _merchants() -> void:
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


# где днём бродят прохожие: рыночная площадь Базара, улица и площадь у ворот Шахи-Зинды
const CIV_AREAS := {"bazaar": [Rect2i(23, 23, 24, 15)], "shahizinda": [Rect2i(28, 8, 8, 21), Rect2i(25, 37, 14, 5)]}


func _civ_spot(from := Vector2.INF) -> Vector2:
	if town != null and from != Vector2.INF:
		# по городу ходят и улицами, и дворами, где не гонят
		return town.street_spot(town.cells[town.cell_at(from)])
	var areas: Array = CIV_AREAS.get(lvl.key, CIV_AREAS["bazaar"])
	for k in 40:
		var ar: Rect2i = areas[randi() % areas.size()]
		var t := Vector2i(build_off) + Vector2i(randi_range(ar.position.x, ar.end.x - 1), randi_range(ar.position.y, ar.end.y - 1))
		if lvl.is_floor(t.x, t.y) and not lvl.astar.is_point_solid(t):
			var w := lvl.center_of(t)
			if w.distance_to(hero.pos) > 3.0 * TS:
				return w
	return Vector2(-1, -1)


# крик «Вор!»: стража в радиусе бежит к вору; сколько стражников откликнулось
# who — кто кричит: в городе он сперва добежит или наберёт воздуха, и его ещё можно остановить (witness.gd)
func _alarm(pos: Vector2, tiles: float, who: Enemy = null) -> int:
	if who != null and Witness.law(self):
		Witness.tell(self, who, tiles)
		return 0
	var n := 0
	for g: Enemy in enemies:
		if g.dead or _is_civ(g) or g.gang:
			continue
		if g.pos.distance_to(pos) < tiles * TS:
			if g.state != "chase":
				g.stun = 0.0
				_set_chase(g)
			n += 1
	if n > 0 if Witness.law(self) else _is_day():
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
				if Witness.deed(self) and _vision(e) > 0.0:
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
			if d < 42.0 and not _hero_hidden() and not Ropes.aloft(h):      # до крыши рукой не достать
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
	_sfx("thief", e.pos, 0.0)
	night.wronged(self, e)
	var h := hero
	if h.steal != null and h.steal.get("m") == e:
		h.steal = null
	h.trade = null
	e.state = "shout"
	e.cyc = 0.8
	e.jump = 0.45
	_drop_customer(e)
	e.notice = 0.0
	e.wary_t = 40.0
	e.mood = minf(e.mood, 0.2)
	stat["caught"] += 1
	_float(line, e.pos + Vector2(-60, -110), Color("ff6a5a"))
	net.life.words(self, line, e.pos + Vector2(-60, -110), Color("ff6a5a"))
	_say("%s кричит: «%s»" % [e.nm, line], 3.0)
	shake = maxf(shake, 0.2)
	e.alerted_n = _alarm(h.pos, 12.0, e)
	_noise(e.pos, 6.0)
	Scandal.crowd(self, e)


# торговец догнал вора и вырвал своё (или взял плату за обиду)
func _merchant_reclaim(e: Enemy) -> void:
	var h := hero
	var c = h.carry if h.carry != null else h.claim
	e.tug = 0.0
	e.state = "home"
	e.wary_t = 40.0
	e.mood = 0.0
	e.refuse_t = 30.0
	if c != null and c["m"] == e:
		var g: Dictionary = GOODS[c["id"]]
		var back := true       # вещь и правда вернулась на прилавок
		match g["kind"]:
			"weapon":
				back = _take_tagged(int(c.get("tag", 0)))
			"armor":
				back = Suits.give_back(self, g["suit"])
			"valuable":
				if not _take_tagged(int(c.get("tag", 0))):
					h.coins = maxi(0, h.coins - int(g["value"]))
			"food":
				if not _take_tagged(int(c.get("tag", 0))):
					h.coins = maxi(0, h.coins - int(g["price"]))
					back = false       # съедено: платит, но на прилавок возвращать нечего
			"skin":
				Needs.skin = false
				Needs.sips = 0
			"cloth":
				back = dress.give_back(self, g["dress"])
			"rare":
				if c["id"] == "r_iron" and smithy.bag >= 3:
					smithy.bag -= 3
				elif c["id"] == "r_tumar":
					h.max_hp = maxi(1, h.max_hp - 1)
					h.hp = mini(h.hp, h.max_hp)
				else:
					back = false       # выученное назад не отберёшь
		h.carry = null
		h.claim = null
		if back:
			e.stall["goods"].append(c["id"])
			_float("Отнял: %s" % g["name"], e.pos + Vector2(-50, -100), Color("ff9a7a"))
			_say("%s вырвал у тебя: %s." % [e.nm, String(g["name"]).to_lower()], 3.0)
		else:
			_say("%s: «Попадёшься ещё!»" % e.nm, 3.0)
	else:
		var fine := mini(h.coins, 15)
		_pay(fine)
		_float("-%d" % fine, h.pos + Vector2(0, -90), Color("ff9a7a"))
		_say("%s взял с тебя %d монет за обиду." % [e.nm, fine], 3.0)


# забрать помеченный экземпляр, где бы он ни был: в руке, в сумке, в мешке или на земле
func _take_tagged(tag: int) -> bool:
	var h := hero
	if tag == 0:
		return false
	if h.weapon != null and int(h.weapon.get("tag", 0)) == tag:
		h.weapon = null
		h.holster = false
		return true
	for bucket in [h.inv, h.bag]:
		for i in bucket.size():
			if int(bucket[i].get("tag", 0)) == tag:
				bucket.remove_at(i)
				return true
	for p in props:
		if p.get("bag_kind", "") != "" and not p["taken"] and int(p["bag_item"].get("tag", 0)) == tag:
			p["taken"] = true
			p["gone"] = true
			return true
	return false


# вещь продали, выбросили или съели: в руках её больше нет
func _carry_release(item) -> void:
	var h := hero
	if h.carry != null and item != null and int(item.get("tag", 0)) != 0 and int(h.carry.get("tag", 0)) == int(item["tag"]):
		h.claim = h.carry     # торговец всё ещё помнит, что у него взяли
		h.carry = null


func _hurt_civ(e: Enemy, dmg: int, dir: Vector2, stun: float) -> void:
	e.hp -= dmg
	e.flash = 0.18
	e.kb = dir * 260.0
	e.stun = maxf(stun, 1.0)
	e.tug = 0.0
	_noise(e.pos, 4.0)
	if e.hp <= 0:
		_kill_enemy(e, false)
		_float("Без чувств" if e.type != "merchant" else "Убит", e.pos + Vector2(-30, -80), Color("ffd0d0"))
		return
	_float(Mettle.shown(dmg), e.pos + Vector2(0, -80), Color("ffd0d0"))
	if e.type == "merchant":
		# не отдаст без боя
		if e.state != "grab":
			e.state = "grab"
			e.grab_t = 8.0
			e.unseen = 0.0
			e.alerted_n = _alarm(hero.pos, 8.0, e)
	else:
		e.state = "flee"
		e.cyc = 3.0
		if Witness.law(self):
			Witness.tell(self, e, 8.0)      # избитый пойдёт жаловаться


func _update_citizen(e: Enemy, dt: float) -> void:
	e.shout_cd = maxf(0.0, e.shout_cd - dt)
	e.anim = ""
	if e.job.has("hand") and Caravan.porter(self, e, dt):
		return
	if e.job.has("run"):
		e.job["run"].call(self, e, dt)
		return
	if Witness.run(self, e, dt):
		return
	var h := hero
	var dialog: bool = h.trade != null and h.trade.get("citizen",false) and h.trade["p"]["m"] == e
	# Не меняем цель, путь и таймер маршрута. Паника, толчок и реакция свидетеля
	# продолжают работать, а после сделки/закрытия прохожий пойдёт дальше.
	if not (dialog and e.state in ["walk","idle","listen"] and _citizen_trade_available(e)):
		e.cyc -= dt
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
						var t := _civ_spot(e.pos)
						if t.x >= 0.0:
							e.target = t
							e.state = "walk"
							e.cyc = 14.0 if town == null else 40.0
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
				_run_off(e, away, 130.0, dt)
				if e.cyc <= 0.0:
					e.state = "idle"
					e.cyc = 1.0
	# свидетель: видит кражу или драку и зовёт стражу (покупатель занят торгом и не смотрит)
	if e.state in ["flee", "shop"] or h.dead:
		return
	if Witness.deed(self) and _vision(e) > 0.0:      # сперва дешёвое: пока вор ничего не делает, глядеть незачем
		e.notice += dt * 1.5
		if e.notice >= 1.0 and e.shout_cd <= 0.0:
			e.notice = 0.0
			e.shout_cd = 8.0
			e.jump = 0.45
			if Witness.law(self):
				Witness.tell(self, e, 10.0)
				return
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

# полная цена на прилавке, до торга, праздников и беды
func _ask_price(id: String) -> int:
	return int(round(float(GOODS[id]["price"]) * float(DEAR.get(GOODS[id]["kind"], 1.0)) * Tiers.dear(self, id)))


func _good_price(p: Dictionary, gi: int) -> int:
	var id: String = p["goods"][gi]
	var disc := float(p["disc"].get(id, 0.0))
	var full := float(_ask_price(id)) * night.price(self, p) * Mourn.price(p) * Wash.price(self) * Winter.price(self, id)
	var price := int(round(full * (1.0 - disc)))
	if disc > 0.0:      # у дешёвой вещи сбавят хотя бы монету
		price = mini(price, int(round(full)) - 1)
	return maxi(price, _resale(id) + 1)


# за сколько купленное тут же ушло бы обратно: дешевле этого не отдадут ни торгом, ни по дружбе
func _resale(id: String) -> int:
	var it: Dictionary = GOODS[id]
	match it["kind"]:
		"valuable": return int(it["value"])
		"weapon": return int(round(float(it["price"]) * 0.6 * Fest.rich(self)))
	return 0


func _open_trade(p: Dictionary) -> void:
	var m: Enemy = p["m"]
	if m == null or m.dead:
		return
	if m.refuse_t > 0.0:
		_say("%s отворачивается: «Иди своей дорогой, не продам.»" % m.nm, 2.5)
		return
	if Mourn.cross(p):
		Mourn.ask(self, p)
		return
	if (p["goods"] as Array).is_empty():
		_say("Прилавок пуст.", 2.0)
		return
	_open_trade_window(p)
	hero.face = (p["pos"] - hero.pos).angle()
	# хозяин поворачивается к покупателю
	if m.state == "busy":
		m.state = "watch"
		m.cyc = randf_range(1.5, 3.0)
	_say("%s: «%s»" % [m.nm, Mourn.greet(p) if p.get("def", {}).has("first") else ["Ассалому алейкум! Заходи, смотри!", "Лучший товар в Самарканде!", "Для тебя хорошая цена, брат!"][randi() % 3]], 2.5)


const TRADE_ROWS_Y := 222.0


func _open_trade_window(p: Dictionary, citizen := false) -> void:
	hero.trade = {"p": p, "sel": 0, "tab": "buy", "citizen": citizen,
		"up": Input.is_key_pressed(KEY_UP), "down": Input.is_key_pressed(KEY_DOWN)}


func _open_citizen_trade(e: Enemy) -> void:
	_open_trade_window({"m": e, "goods": [_offer(e)["id"]]}, true)
	hero.face = (e.pos - hero.pos).angle()


func _trade_box(rows: int) -> Rect2:
	return Rect2(724,128,530,132+34*maxi(rows,1))


func _trade_row(at: float, row: int) -> Rect2:
	return Rect2(732,at+row*34,514,30)


func _trade_confirm_box(rows: int) -> Rect2:
	var bottom := _trade_box(rows).end
	return Rect2(bottom.x-145,bottom.y-34,132,26)


func _trade_move(tr: Dictionary) -> int:
	var up_pressed := Input.is_key_pressed(KEY_UP)
	var down_pressed := Input.is_key_pressed(KEY_DOWN)
	var step := 0
	if up_pressed and not down_pressed and not tr["up"]:
		step = -1
	elif down_pressed and not up_pressed and not tr["down"]:
		step = 1
	tr["up"] = up_pressed
	tr["down"] = down_pressed
	return step


func _update_trade_buy(tr: Dictionary, m: Enemy, goods: Array, step: int, pointer: Vector2, click: bool, enter: bool) -> void:
	if goods.is_empty():
		return
	tr["sel"] = clampi(int(tr["sel"]),0,goods.size()-1)
	if click:
		for i in goods.size():
			if _trade_row(TRADE_ROWS_Y,i).has_point(pointer):
				tr["sel"] = i
				return
		if not _trade_confirm_box(goods.size()).has_point(pointer):
			return
	elif step != 0:
		tr["sel"] = posmod(int(tr["sel"])+step,goods.size())
		return
	if click or enter:
		if tr["citizen"]:
			_deal(m)
			if m.offer.get("done", false):
				hero.trade = null
		else:
			_trade_buy()
	elif inp["steal2"] or inp.get("throw",false):
		if tr["citizen"]:
			_haggle_deal(m)
			if m.offer.get("done", false):
				hero.trade = null
		else:
			_haggle(m,int(tr["sel"]))
	elif inp["interact"] and not tr["citizen"]:
		_start_stall_theft(tr["p"],int(tr["sel"]))


func _update_trade() -> void:
	if inp.get("bite", false) and not Meals.quick.is_empty():      # купил и сразу ест
		hero.trade = null
		Meals.bite(self)
		return
	if hero.trade.tab=="grocery":
		_market_input(hero.trade)
		return
	var tr: Dictionary = hero.trade
	var p: Dictionary = tr["p"]
	var m: Enemy = p["m"]
	var gl: Array = p["goods"]
	var citizen: bool = tr["citizen"]
	var invalid := m == null or m.dead
	if not invalid:
		if citizen:
			invalid = not _citizen_trade_available(m)
		else:
			invalid = m.state in ["shout","grab","home"] or hero.pos.distance_to(p["pos"]) > 160.0
	if invalid or gl.is_empty():
		hero.trade = null
		return
	var step := _trade_move(tr)
	var click: bool = inp.get("left_click",false)
	# Повторный клик — не новый выбор/ответ после смены состояния окна.
	if click and inp.get("left_double",false):
		return
	var enter: bool = inp.get("trade_enter",false)
	var pointer := get_viewport().get_mouse_position()
	_update_trade_buy(tr,m,gl,step,pointer,click,enter)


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
	if _means() < price:
		_say("Не хватает монет: нужно %d, у тебя %d." % [price, _means()], 2.5)
		return false
	if not _apply_good(id, false, m):
		return false
	_pay(price)
	(p["goods"] as Array).remove_at(gi)
	p["disc"].erase(id)
	m.mood = minf(1.0, m.mood + 0.15)
	stat["bought"] += 1
	_say("%s: «Носи на здоровье!»  Куплено: %s за %d." % [m.nm, GOODS[id]["name"], price], 3.0)
	if (p["goods"] as Array).is_empty():
		hero.trade = null
	return true


# торг: сбить цену на 5%, самое большее на 10%. Не вышло — торговец обижается; обиделся совсем — не продаёт
func _haggle(m: Enemy, gi: int, roll: float = -1.0) -> bool:
	var p: Dictionary = m.stall
	if gi < 0 or gi >= (p["goods"] as Array).size():
		return false
	var id: String = p["goods"][gi]
	var disc := float(p["disc"].get(id, 0.0))
	if disc >= 0.099 or _good_price(p, gi) <= _resale(id) + 1:
		_say("%s: «Дешевле только даром отдать. Не уступлю.»" % m.nm, 2.5)
		return false
	if roll < 0.0:
		roll = randf()
	if roll < 0.2 + 0.5 * m.mood:
		p["disc"][id] = disc + 0.05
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
func _apply_good(id: String, stolen: bool, m: Enemy) -> bool:
	var h := hero
	var g: Dictionary = GOODS[id]
	var stored := false
	match g["kind"]:
		"weapon":
			var nm: String = m.nm if m != null else ""
			if not _give_weapon(g["wid"], int(WEAPONS[g["wid"]]["max"]), ("stall:" if stolen else "bought:") + nm):
				return false
		"armor":
			var suit: String = g["suit"]
			if suit in clothes_own or suit in h.new_clothes:
				_say("Такая броня у тебя уже есть.", 3.0)
				return false
			Suits.take(self, suit)
		"skin":
			if not Needs.buy(self):
				return false
		"cloth":
			if not Dress.Plain.buy(self, g["dress"]):
				return false
		"rare":
			if id == "r_plan" and smithy.plan or id == "r_script" and SCRIPTS.keys().all(func(k): return k in scripts):
				_say("Это ты уже знаешь: платить не за что.", 3.0)
				return false
			night.give(self, id)
		"food":
			var bad := false
			if m != null and m.stall != null and id in m.stall.get("spoiled", []):
				bad = true
				(m.stall["spoiled"] as Array).erase(id)
			# в игре еда ложится в инвентарь: Tab открыть, E съесть
			stored = live and pause.store_food(self, id, bad)
			if stored:
				_float("+ %s" % g["name"], h.pos + Vector2(-40, -90), Color("7ee0a0"))
				Meals.fresh(self, h.inv[-1])
			else:
				_eat(id, bad)
		"valuable":
			stat["loot"] += 1
			if stolen:
				# краденое в мешок: сдашь в логово или продашь, если не узнают
				h.bag.append({"id": id, "from": m.nm if m != null else ""})
				_float("В мешке: %s" % g["name"], h.pos + Vector2(-50, -90), Color("f4d03f"))
			else:
				# куплено честно: в своей лавке такую вещь никто не узнает
				h.bag.append({"id": id, "from": "", "ware": Shop.ware(self, id, false)})
				_float("В мешке: %s" % g["name"], h.pos + Vector2(-50, -90), Color("f4d03f"))
	if stolen:
		# метка на самом экземпляре: отобрать или выбросить можно только его, не такой же свой
		loot_tag += 1
		if g["kind"] == "weapon":
			h.weapon["tag"] = loot_tag
		elif g["kind"] == "valuable":
			h.bag[-1]["tag"] = loot_tag
		elif g["kind"] == "food" and stored:
			h.inv[-1]["tag"] = loot_tag
		h.carry = {"id": id, "m": m, "tag": loot_tag}
		h.claim = null
		if live and g["kind"] == "food" and not stored:      # сумка полна, съел на месте: руки пусты, но торговец помнит
			h.claim = h.carry
			h.carry = null
		stat["stolen"] += 1
	return true


# ---------- кража с прилавка ----------

# дорогая вещь тянется дольше: лепёшка меньше секунды, кольчуга почти две с половиной
func _steal_time(id: String) -> float:
	return minf(4.6, 0.6 + float(GOODS[id]["price"]) / 30.0) * _steal_k() * (0.8 if _wearing("pocket") else 1.0)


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
		s["notice"] += dt * (3.4 if m.wary_t > 0.0 else 2.4) * (0.6 if _wearing("chapan") else 1.0) * (1.0 - 0.2 * _up("calm"))
	else:
		s["notice"] = maxf(0.0, float(s["notice"]) - dt * 0.8)
	if m != null:
		m.notice = s["notice"]
	if s["notice"] >= 1.0:
		_merchant_alarm(m, "Вор! Держи вора!")
		return
	if s["t"] <= 0.0:
		h.steal = null
		if m != null:
			m.notice = 0.0
		if not _apply_good(s["id"], true, m):
			return
		(p["goods"] as Array).erase(s["id"])
		if m != null:
			if not m.dead and m.state == "busy":
				m.missing = true
		_noise(h.pos, 1.0, true)


# ---------- рисование горожан и прилавка ----------

func _draw_civ_mark(e: Enemy) -> void:
	var f := ThemeDB.fallback_font
	var p := e.pos + Vector2(0, -92)
	if e.state in ["shout", "grab"] or (e.type == "citizen" and e.jump > 0.0):
		world_top.draw_rect(Rect2(p.x - 5, p.y - 14, 12, 28), Color("14101c"))
		world_top.draw_rect(Rect2(p.x - 3, p.y - 12, 8, 17), Color("ff4a3a"))
		world_top.draw_rect(Rect2(p.x - 3, p.y + 8, 8, 8), Color("ff4a3a"))
	elif e.notice > 0.05:
		var fill := clampf(e.notice, 0.0, 1.0)
		world_top.draw_string(f, p + Vector2(-8, 10), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0, 0, 0, 0.8))
		world_top.draw_string(f, p + Vector2(-9, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.8 - 0.5 * fill, 0.2, 1.0))
	elif e.state == "perform":
		# дутар в руках и ноты над бахши
		var db := e.pos + Vector2(8, -30)
		world_top.draw_line(db, db + Vector2(26, -30), Color("5a3a1c"), 3.0)
		world_top.draw_set_transform(db, -0.6, Vector2(1.0, 0.7))
		world_top.draw_circle(Vector2.ZERO, 9.0, Color("8a5a2e"))
		world_top.draw_circle(Vector2(-1, -1), 6.0, Color("a8723a"))
		world_top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for k in 3:
			var ph := fmod(time * 0.7 + float(k) * 0.33, 1.0)
			var np := e.pos + Vector2(18.0 + sin(ph * 5.0 + float(k)) * 12.0, -70.0 - ph * 50.0)
			var nc := Color(1.0, 0.9, 0.55, 1.0 - ph)
			world_top.draw_circle(np, 3.5, nc)
			world_top.draw_line(np + Vector2(3, 0), np + Vector2(3, -12), nc, 2.0)
			world_top.draw_line(np + Vector2(3, -12), np + Vector2(9, -9), nc, 2.0)
	elif e.type == "merchant" and e.state == "busy":
		var txt := "z z" if e.doze else ". . ."
		world_top.draw_string(f, p + Vector2(-12, 6 - 3.0 * sin(e.t * 3.0)), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.8, 0.95, 1.0, 0.8))
	# имя торговца, когда вор рядом
	if (e.type == "merchant" or e.state == "perform" or e.job.has("title") and not e.job.has("row") and hero.pos.distance_to(e.pos) < 150.0) and hero.pos.distance_to(e.pos) < 230.0:
		var w := f.get_string_size(e.nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		world_top.draw_rect(Rect2(e.pos.x - w / 2.0 - 4, e.pos.y + 6, w + 8, 18), Color(0, 0, 0, 0.55))
		world_top.draw_string(f, Vector2(e.pos.x - w / 2.0, e.pos.y + 20), e.nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e8d2a0"))


# что вор держит в руках: краденая ценность или взятое оружие
func _reload_phase() -> float:
	var w: Dictionary = WEAPONS.matchlock
	return net.show.phase(hero) if net.swapped else clampf(1.0-hero.atk_cd/(w.cd-w.dur),0,1)


func _fire_angle(face: float, aim: float, t: float) -> float:
	var rest := _side_ang(face,0.48)
	var line := lerp_angle(rest,aim,smoothstep(0,0.35,t))
	var kick := sin(PI*clampf((t-0.5)*3.3,0,1))
	line -= (0.25 if cos(face)>=0 else -0.25)*kick
	return lerp_angle(line,rest,smoothstep(0.76,1,t))


func _load_gun(hand: Vector2, face: float, t: float):
	var lift := smoothstep(0,0.24,t)-smoothstep(0.75,1,t)
	var angle := _side_ang(face,0.48-1.63*lift)
	var axis := Vector2.from_angle(angle)
	var grip := 5.0+12.0*lift
	var muzzle := hand+axis*(26.0-grip)*3.0*Pix.ARM
	Pix.held(world,"matchlock",hand,angle,Color("e6a16c"),grip)
	if t>0.24 and t<0.75:
		var step := (t-0.24)/0.51
		var tip := muzzle+axis*(2+19*pow(sin(TAU*step),2))
		world.draw_line(muzzle,tip,Color("3a2330"),5)
		world.draw_line(muzzle,tip,Color("eacb8f"),2)
		world.draw_circle(tip,3,Color("b27641"))
		var support := tip-axis*3
		var elbow := hand+Vector2(12 if cos(face)>=0 else -12,-14)
		world.draw_line(elbow,support,Color("241d33"),10)
		world.draw_line(elbow,support,Color("176477"),6)
		Pix.fist(world,support,Color("e6a16c"))


func _draw_hero_hold() -> void:
	var h := hero
	if Ward.shown(self):
		Ward.draw(self)
		return
	if h.atk_t > 0.0 or h.steal != null or h.pick != null or houses.bare() and h.carry == null or h.carry == null and Feats.charging(self):
		return
	if h.carry == null and Javelin.bare(h):
		return
	var hand := _hand(hero_look[0], hero_look[1], hero_look[2], h.face, h.pos)
	if Oils.rubbing(self):
		Oils.rub(self, world, hand)
		return
	if h.carry == null and Feats.Art.hold(self, hand):
		return
	if h.carry != null and GOODS[h.carry["id"]]["kind"] == "valuable":
		Pix.spr(world, GOODS[h.carry["id"]]["spr"], hand + Vector2(0, 10), 2)
	elif _weapon_def().kind=="scatter":
		var u := _prime_phase() if h.fired else 1.0
		var angle := _side_ang(h.face,0.5-1.6*sin(u*PI))
		Pix.held(world,"scatter",hand,angle)
		if u>0.18 and u<0.86:
			Pix.fist(world,hand+Vector2.from_angle(angle)*(29-20*smoothstep(0.35,0.72,u))*Pix.ARM,Color("ebb580"))
	elif _weapon_def().kind=="crossbow":
		var u := _span_phase() if h.fired else 1.0
		var tilt := smoothstep(0,0.25,u)-smoothstep(0.74,1,u)
		_crossbow(hand,_side_ang(h.face,0.32-0.93*tilt),smoothstep(0.2,0.69,u),u>=0.7,u>0.15 and u<0.7,smoothstep(0.70,0.9,u))
	elif _weapon_def().kind=="gun":
		if h.fired and h.atk_cd>0:
			_load_gun(hand,h.face,_reload_phase())
			world.draw_rect(Rect2(h.pos+Vector2(-20,5),Vector2(40,4)),Color("281d2a"))
			world.draw_rect(Rect2(h.pos+Vector2(-20,5),Vector2(40*_reload_phase(),4)),Color("ffcf78"))
		else:
			Pix.held(world,"matchlock",hand,_side_ang(h.face,0.48))
	elif _blade_active() or (_stolen_active() and h.weapon["id"] != "bow") or _weapon_def().spr in ["shamshir","sword","sickle","warhammer","halberd","bl_sabre","pchak","axe","mace","spear"]:
		var wd := _weapon_def()
		var wspr := String(wd["spr"])
		var rest := 0.75
		if wspr in ["shamshir","sword","sickle","warhammer","halberd"]: rest = 0.28
		if wspr == "spear":
			rest = -1.0 if String(Pix.Thief.facing(Vector2.from_angle(h.face))[0]) == "right" else -1.45      # в профиль отвесное копьё пряталось за спиной
		elif wspr in ["mace", "axe"]:
			rest = 0.9
		Pix.held(world, wspr, hand, _side_ang(h.face, rest), Color("e6a16c"), 6.0 if wspr == "spear" else -1.0)


func _draw_trade(c: CanvasItem) -> void:
	if hero.trade.tab=="grocery":
		_market_draw(c,hero.trade)
		return
	var f := ThemeDB.fallback_font
	var tr: Dictionary = hero.trade
	var p: Dictionary = tr["p"]
	var m: Enemy = p["m"]
	var gl: Array = p["goods"]
	var citizen: bool = tr["citizen"]
	var rows: int = gl.size()
	var pointer := get_viewport().get_mouse_position()
	var r := _trade_box(rows)
	Frame.panel(c, r.grow(4), 1.12)
	c.draw_string(f, r.position + Vector2(16, 34), "Прохожий" if citizen else m.nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("e8d2a0"))
	# лицо того, с кем говоришь: по нему видно настроение
	var face := Rect2(Vector2(r.end.x - 154, r.end.y + 10), Vector2(150, 150))
	if face.end.y < 632.0:
		Frame.panel(c, face.grow(6), 1.0, false)
		var temper := "angry" if m.mood < 0.25 else ("glad" if m.mood > 0.6 else "calm")
		c.draw_texture_rect(Portrait.tex(Portrait.face_of(m.nm, m.style), temper, m.doze or fmod(time, 3.7) < 0.13), face, false)
	var stt := "смотрит на тебя"
	var sc := Color("ffb08a")
	if m.state == "busy":
		stt = "дремлет" if m.doze else ("занят покупателем" if m.customer != null else "отвернулся")
		sc = Color("7ee0a0")
	c.draw_string(f, Vector2(r.position.x, r.position.y + 34), stt, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 18, sc)
	c.draw_string(f, r.position + Vector2(16, 58), "Настроение", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6))
	Frame.bar(c, Rect2(r.position.x + 110, r.position.y + 48, 120, 8), m.mood, Color("6cc98e") if m.mood > 0.45 else Color("e8a23a"))
	c.draw_string(f, Vector2(r.position.x, r.position.y + 58), ("с тайником %d монет" % _means() if hero.trade != null and hero.trade.get("citizen", false) and _means() > hero.coins else "у тебя %d монет" % hero.coins), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 15, Color("f4d03f"))
	var y0 := r.position.y + 68
	y0 += 26
	if gl.is_empty():
		c.draw_string(f, Vector2(r.position.x + 18, y0 + 22), "Прилавок пуст.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
	for i in gl.size():
		var g: Dictionary = GOODS[gl[i]]
		var ry := y0 + i * 34
		_draw_trade_row(c,_trade_row(TRADE_ROWS_Y,i),i==int(tr["sel"]),pointer)
		_draw_good_icon(c, gl[i], Vector2(r.position.x + 58, ry + 15))
		var what: String = String(CLOTHES[g["suit"]]["short"]) if g["kind"] == "armor" else {"weapon": "оружие", "food": "лечит", "valuable": "ценность", "rare": "редкость", "cloth": "меньше узнают", "skin": "4 глотка"}[g["kind"]]
		if Dishes.MEALS.has(gl[i]):
			what = Dishes.MEALS[gl[i]]["use"]
		c.draw_string(f, Vector2(r.position.x + 92, ry + 21), g["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.92))
		c.draw_string(f, Vector2(r.position.x + 290, ry + 21), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.5))
		var price := int(m.offer["price"]) if citizen else _good_price(p,i)
		var base := _ask_price(gl[i])
		var available := hero.coins + (bank if citizen else 0)
		c.draw_string(f, Vector2(r.position.x, ry + 22), str(price), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 24, 20, Color("f4d03f") if available >= price else Color("c07060"))
		if price < base:
			var bx := r.position.x + r.size.x - 100
			c.draw_string(f, Vector2(bx, ry + 21), "%d" % base, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.45))
			c.draw_line(Vector2(bx - 2, ry + 15), Vector2(bx + 24, ry + 15), Color(1, 1, 1, 0.6), 1.5)
	_draw_trade_footer(c,rows,Opt.say(("↑↓ выбор   " if Meals.quick.is_empty() else "X съесть   ") + "Enter купить   F торг" + ("" if citizen else "   E украсть")),"Купить",not gl.is_empty(),pointer)


func _draw_trade_row(c: CanvasItem, r: Rect2, chosen: bool, pointer: Vector2) -> void:
	if chosen or r.has_point(pointer):
		c.draw_rect(r,Color(1,0.85,0.4,0.12 if chosen else 0.05))
		if chosen:
			c.draw_rect(r,Color("f4d03f"),false,1.0)


func _draw_trade_footer(c: CanvasItem, rows: int, hint: String, action: String, active: bool, pointer: Vector2) -> void:
	var at := _trade_box(rows)
	var r := _trade_confirm_box(rows)
	var f := ThemeDB.fallback_font
	var color := Color("f4d03f") if active else Color("827778")
	c.draw_rect(r,Color("3a342a") if active and r.has_point(pointer) else Color("252025"))
	c.draw_rect(r,color,false,1)
	c.draw_string(f,r.position+Vector2(0,18),action,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,16,color)
	c.draw_string(f,Vector2(at.position.x+16,at.end.y-14),hint,HORIZONTAL_ALIGNMENT_LEFT,372,14,Color(1,1,1,0.62))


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
			p["disc"]["axe"] = 0.05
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
			if _apply_good("sabre", true, m):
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
	return (hero.hide != null and hero.hide["phase"] == "inside") or hero.crowd or hero.cover_t > 0.0 or hero.ride != null and hero.rope == null and not GolemRide.on(hero) and not Steed.on(hero) and not Hush.bare(hero) and not Grapple.open(hero)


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
	elif kind == "bale":
		spot = p["pos"] + Vector2(0, -40)
	elif kind == "nook":
		spot = p["pos"]
	else:
		var w: Vector2 = p["pos"] + Vector2(0, -39)
		var d := h.pos - w
		d = Vector2(d.x, d.y * 3.0).normalized()
		spot = w + Vector2(d.x * 38.0, d.y * 11.0)
	h.hide = {"kind": kind, "p": p, "phase": "in", "t": 0.0, "left": float(HIDE_TIME[kind]), "from": h.pos, "spot": spot}
	h.steal = null
	h.trade = null
	h.crowd = false
	h.roll_t = 0.0
	h.atk_t = 0.0
	h.face = (spot - h.pos).angle()
	_noise(h.pos, {"barrel": 1.2, "tree": 1.6, "bale": 1.0, "nook": 1.0}.get(kind, 2.2) * _quiet_k(), true)
	_sfx({"barrel": "lid", "tree": "rustle", "bale": "rustle", "nook": "rustle"}.get(kind, "dive"), null, 0.0)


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
				_say(hd["p"]["hide_say"] if hd["p"].has("hide_say") else {"nook": "Сиди тихо. E — вылезти.", "barrel": "Спрятался в бочке. E — вылезти.", "tree": "Залез на тутовник: сверху видно, где ходит стража. E — слезть.", "bale": "Сиди тихо: носильщик понесёт тюк вместе с тобой." if _is_day() else "В тюке тебя не видно. E — вылезти."}.get(hd["kind"], "Нырнул в фонтан. E — вынырнуть."), 2.5)
		"inside":
			hd["left"] -= dt
			if Hush.on(self) or Hush.press(self, inp["aim"]):
				return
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
	_sfx({"barrel": "lid", "tree": "rustle", "bale": "rustle", "nook": "rustle"}.get(hd["kind"], "emerge"), null)
	if hd["kind"] == "tree":
		_noise(h.pos, 1.4 * _quiet_k(), true)
		if forced:
			h.numb_t = 2.0
			_noise(h.pos, 3.0, true)
			_float("Руки затекли!", h.pos + Vector2(-50, -100), Color("ffd08a"))
			_say("Сорвался!", 2.5)
	elif hd["kind"] == "barrel":
		_noise(h.pos, 1.5 * _quiet_k(), true)
		if forced:
			h.numb_t = 3.0
			_float("Ноги затекли!", h.pos + Vector2(-50, -100), Color("ffd08a"))
			_say("Вывалился!", 2.5)
	elif hd["kind"] == "nook":
		_noise(h.pos, 1.0 * _quiet_k(), true)
		if forced:
			h.numb_t = 2.0
			_float("Душно!", h.pos + Vector2(-30, -100), Color("ffd08a"))
	elif hd["kind"] == "bale":
		_noise(h.pos, 1.0 * _quiet_k(), true)
		Caravan.left(self, hd["p"])
		if forced:
			_sfx("sneeze", null)
			_float("А-а-апчхи!", h.pos + Vector2(-50, -100), Color("ffd08a"))
			_say("Чихнул от пыли!", 2.5)
			_noise(h.pos, 5.0, true)
	else:
		h.wet_t = 4.0
		air.cool = air.COOL
		Frost.dip(self)
		_noise(h.pos, 2.0, true)
		if forced:
			# воздух кончился: вынырнул и кашляет на всю площадь
			_sfx("cough", null)
			_float("Кхе! Кхе!", h.pos + Vector2(-30, -100), Color("cfe8ff"))
			_say("Воздух кончился: вор вынырнул и закашлялся.", 2.5)
			_noise(h.pos, 4.0, true)


# толпа: днём вор стоит или крадётся среди двух и больше прохожих
func _update_crowd() -> void:
	var h := hero
	var was := h.crowd
	h.crowd = false
	h.field = false
	if lvl.key == "bazaar" and town != null and not h.dead and h.hide == null and not _crime_now() and h.roll_t <= 0.0 and preload("res://bazaar.gd").covered(self):
		h.crowd = true
		if not was:
			_float("За шёлком", h.pos + Vector2(-46, -100), Color("cfe8ff"))
		return
	if lvl.key in ["village", "bazaar"] and not h.dead and h.hide == null and not _crime_now() and h.roll_t <= 0.0 and preload("res://village.gd").covered(self):
		h.crowd = true
		if not was:
			_float("Среди овец", h.pos + Vector2(-46, -100), Color("cfe8ff"))
		return
	# хлопковое поле махалли: пригнувшись, вор скрыт в кустах, пока стража не подойдёт вплотную
	if lvl.key in ["mahalla", "village"] and h.sneaking and not h.dead and h.hide == null and not _crime_now() and h.roll_t <= 0.0:
		var tl := lvl.tile_of(h.pos)
		if lvl.room_name_at(tl.x, tl.y) in ["fields", "vl_field"]:
			var near := false
			for e: Enemy in enemies:
				if not e.dead and not _is_civ(e) and e.pos.distance_to(h.pos) < 75.0:
					near = true
			if not near:
				h.crowd = true
				h.field = true
				if not was:
					_float("В хлопке", h.pos + Vector2(-30, -128), Color("cfe8ff"))
				return
	if not _is_day() or h.dead or h.hide != null or _crime_now() or h.roll_t > 0.0:
		return
	# в тюбетейке махалли вор свой среди местных: хватит одного прохожего, можно идти
	var local := _wearing("doppi")
	# уже растворился — держится, пока люди не отойдут подальше
	var reach := 140.0 if was else 105.0
	var n := 0
	for e: Enemy in enemies:
		if e.type == "citizen" and not e.dead and e.state != "flee" and (not e.job.has("run") or e.job.has("gaze")) and e.pos.distance_to(h.pos) < reach:
			n += 1
	# стоя или крадучись хватает одного человека рядом, на ходу нужны двое
	var walking: bool = h.moving and not h.sneaking and not local
	h.crowd = n >= (2 if walking else 1) + (1 if Wash.smell(self) > 0 else 0)      # пахнущий вор выделяется
	if h.crowd and not was:
		_float("В толпе", h.pos + Vector2(-30, -128), Color("cfe8ff"))


# бахши с дутаром у фонтана: вокруг собираются слушатели, в этой толпе можно затеряться
func _bahshi() -> void:
	var bp := (Vector2(39.0, 31.0) + build_off) * TS
	var b := _civ("citizen", "elder", bp)
	b.state = "perform"
	b.nm = "Бахши с дутаром"
	b.face = PI / 2.0
	bahshi = b
	for k in Winter.folk(self, 4):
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
# Краденые ценности лежат в мешке (hero.bag). Продаёт их только своя лавка, без неё они ждут дома (market.gd).

func _bag_value() -> int:
	var v := 0
	for it in hero.bag:
		v += int(GOODS[it["id"]]["value"])
	return v


func _loot_total() -> int:
	return hero.coins + _bag_value() + trophies


func _can_use_hatch() -> bool:
	var h := hero
	return Pouch.gained(self) or streets.cargo or h.coins > h.purse_left or trophies > 0 or not h.bag.is_empty() or not h.furn.is_empty() or not h.found.is_empty() \
		or not h.letters.is_empty() or not h.new_clothes.is_empty() or not h.food_loot.is_empty() or h.pets.any(func(a): return not a.get("own", false)) or _new_arms()


# есть ли оружие, добытое на этой вылазке (не своё из дома и не купленное)
func _new_arms() -> bool:
	var list: Array = hero.inv.filter(func(it): return it["k"] == "weapon")
	if hero.weapon != null:
		list.append(hero.weapon)
	return list.any(func(w): return not w.get("old", false) and not String(w.get("src", "")).begins_with("bought:"))


# вещь из дома ушла насовсем: деньги за неё уже потрачены, дома её больше нет
# Двух одинаковых различаем по износу: уходит ближайшее по прочности, а не первое попавшееся
func _unstock(w: Dictionary) -> void:
	var best := -2
	var gap := 1 << 30
	var worn_out := int(w.get("dur", 0))
	if not stock_hand.is_empty() and stock_hand["id"] == w["id"] and int(stock_hand["dur"]) >= worn_out:
		best = -1
		gap = int(stock_hand["dur"]) - worn_out
	for i in stock_inv.size():
		var s: Dictionary = stock_inv[i]
		if s["k"] == "weapon" and s["id"] == w["id"] and int(s["dur"]) >= worn_out and int(s["dur"]) - worn_out < gap:
			best = i
			gap = int(s["dur"]) - worn_out
	if best == -1:
		stock_hand = {}
	elif best >= 0:
		stock_inv.remove_at(best)


func _chance_word(ch: float) -> String:
	if ch >= 0.55:
		return "скорее поверит"
	if ch >= 0.3:
		return "может поверить"
	return "вряд ли поверит"


# ---------- зачарованные клинки и писец ----------

func _blade_known(id: String) -> bool:
	return String(BLADES[id]["script"]) in scripts or bool(blades_own.get(id, {}).get("read", false))


func _blade_active() -> bool:
	return hero.blade_on != "" and _blade_known(hero.blade_on)


# пчаком с вязью бьют обухом: ни крови, ни дуги пореза, только глухой толчок
func _dull_blade() -> bool:
	return hero.blade_on == "blade_zinda" and _blade_active() and not _stolen_active()


func _thud_mark(at: Vector2) -> void:
	fx.smear.blast(self, at + Vector2(0, -40), 6.0, 34.0, Color("ffe6b0"), 0.22, 6.0, 0.0)
	_float("тук!", at + Vector2(0, -88), Color("ffe6b0"))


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
		_say("%s! Надпись тебе понятна: Tab — выбрать клинок в сумке." % BLADES[id]["name"], 4.0)
	else:
		_say("%s: надпись не прочитана." % BLADES[id]["name"], 5.0)


# Проверочный перебор: украденное оружие → клинки с вязью → кинжал. Непрочитанный клинок не достаётся: чары.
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
		_say("%s: надпись не прочитана." % BLADES[o]["name"], 3.5)
		lock_msg_t = 3.5
	var pick: String = opts[i]
	if pick == cur:
		return
	match pick:
		"w":
			h.blade_on = ""
			h.holster = false
			_say("Взял %s." % Svoe.low(self, h.weapon["id"], h.weapon), 1.5)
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
		if blades_own.has(b) and not _blade_known(b) and BLADES[b]["script"] != "us":      # эту читает только Равшан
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
		_lair_say("Писец читает: %s (%s)." % [BLADES[b]["name"], _days(SCRIBE_DAYS)])
		return true
	if bank < SCRIBE_WAIT:
		_lair_say("Нужно %d монет, есть %d." % [SCRIBE_WAIT, bank])
		return false
	bank -= SCRIBE_WAIT
	st["days"] = int(st["days"]) - 1
	if int(st["days"]) <= 0:
		st["days"] = 0
		st["read"] = true
		_lair_say("Прочитано: %s!" % BLADES[b]["name"])
	else:
		_lair_say("Прошёл день за чаем у писца (−%d). Осталось: %s." % [SCRIBE_WAIT, _days(int(st["days"]))])
	_save()
	return true


# ---------- рисование укрытий, клинков и вязи ----------

# спрайт человека, обрезанный по линии clip_y (всё ниже не рисуется): вор по пояс в бочке или в воде
func _spr_rig_clip(style: String, face: float, anim: String, frame: int, pos: Vector2, clip_y: float, mod: Color = Color.WHITE) -> void:
	var df := Pix.Thief.facing(Vector2.from_angle(face))
	var t := Pix.detailed("rig:%s:%s:%s" % [style, df[0], anim], frame)
	var sz := t.get_size() * 1.5
	var x := roundf(pos.x - sz.x / 2.0)
	var y := roundf(pos.y - sz.y)
	var vis := floorf(clampf(clip_y - y, 0.0, sz.y))
	if vis <= 0.0:
		return
	var src := Rect2(0, 0, t.get_width(), vis / 1.5)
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
	var bale: bool = hd["kind"] == "bale"
	var phase: String = hd["phase"]
	var t: float = hd["t"]
	var deep := 92.0 if barrel else 70.0 if bale else (40.0 if tree else 96.0)     # насколько опустить ноги ниже края, чтобы скрылась голова
	if phase == "inside":
		if Hush.draw_pull(self, p):
			return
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
	Frame.panel(c, r, a * 1.1)
	c.draw_rect(Rect2(r.position.x + 16, r.position.y + 16, 150, 118), Color(0.1, 0.08, 0.06, 0.9 * a))
	_draw_vyaz(c, Vector2(r.position.x + 156, r.position.y + 66), 126, 34, int(b["seed"]), Color(0.95, 0.8, 0.35, a), 3.0, b["script"] == "fa")
	Pix.weapon(c, WEAPONS[blade_card]["spr"], Vector2(r.position.x + 26, r.position.y + 114), 0.0, 4)
	c.draw_string(f, Vector2(r.position.x + 184, r.position.y + 40), b["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.95, 0.85, 0.55, a))
	var txt := ""
	if _blade_known(blade_card):
		txt = "%s тебе понятна. Tab — выбрать клинок в сумке. %s" % [_cap(SCRIPTS[b["script"]]), b["desc"]]
	else:
		txt = "Старую вязь мастеров писец не разберёт. Покажи клинок мастеру Равшану в квартале мастеров." if b["script"] == "us" else "На клинке %s, на нём чары: пока надпись не прочитана, им нельзя биться. Прочтёт писец на Регистане (сдай добычу), или найди свиток-ключ к этой вязи в медресе Регистана." % SCRIPTS[b["script"]]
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
		"smash":
			# разнести бочки и ящик у стены
			god = true
			kits_own = ["knife", "sling", "sabre"]
			kit = "sabre"
			smash_demo = true
			hero.pos = Vector2(24.0, 24.6) * TS
			hero.face = -PI / 2.0
			_prop("urn", 24.9, 24.3, [], false)
			_prop("crate", 23.0, 24.6, [], false)
		"spar":
			# поединок на Базаре: удар, парирование, удар с разворота
			god = true
			kits_own = ["knife", "sling", "sabre"]
			kit = "sabre"
			for e: Enemy in enemies:
				if e.armed and not _is_civ(e):
					e.pos = hero.pos + Vector2(64, 4)
					e.face = PI
					e.hp = 99
					spar = e
					break
			_set_chase(spar)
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
			_start_pocket(be)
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
			blades_own = {"blade_sabre": {"read": false, "days": 1}}
			_lair_say("Ночь. Поспи.")
		"home":
			bank = 312
			_plot(["kovyor", "tahta", "dastarkhan"])
			furn_stock = {"kazan": 1}
			_lair_say("Казан дома!")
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
			_plot(["kovyor", "dastarkhan"])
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
		"garden":
			bank = 160
			day_n = 6
			garden_day = 6
			pantry = [{"id": "piyoz", "day": 5}, {"id": "sabzi", "day": 4}]
			_lair_say("Дыня третий день растёт, а сегодня ещё не полита.")
		"pen":
			bank = 140
			day_n = 7
			garden_day = 7
			pen = [{"kind": "dog", "owner": "Чайханщик", "hid": 2}, {"kind": "camel", "owner": "Караванщик", "hid": 0}, {"kind": "cat", "owner": "Медник Анвар-ака", "hid": -1}]
			pen_sel = 1
			_lair_say("На верблюде клеймо!")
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
			_lair_say("Живот урчит.")
		"scribe":
			bank = 236
			blades_own = {"blade_pchak": {"read": true, "days": 0}, "blade_sabre": {"read": false, "days": 1}}
			_lair_say("Писец читает: 2 дня.")
	cam_f = hero.pos - Vector2(640, 380)
	cam = cam_f.round()
	msgs = msgs.slice(maxi(0, msgs.size() - 1)) if kind != "sell" else msgs.slice(maxi(0, msgs.size() - 1))


# ---------- голод ----------

# seat — место за столом: вор ест сидя (meals.gd)
func _eat(id: String, bad: bool, seat := Vector2.INF, view := 0.25) -> void:
	var h := hero
	Meals.begin(self, id, seat, view)
	_sfx("eat", null, 0.0)
	var g: Dictionary = GOODS[id]
	if bad:
		# несвежее: насыщает вполовину, не лечит, потом тошнит
		hunger = minf(100.0, hunger + float(g["fill"]) * 0.5)
		h.sick_t = 9.0
		h.retch_cd = 1.5
		_float("%s несвежий... Тошнит!" % g["name"], h.pos + Vector2(-60, -90), Color("b8e07a"))
		_say("Тухлое!", 3.0)
		return
	var n := Meals.feed(self, float(g["fill"]), int(g["heal"]), float(g.get("wet", 0)))
	Dishes.eaten(self, id)
	Frost.ate(self, id)
	_float("%s: сытость +%d%s" % [g["name"], int(g["fill"]), Meals.hearts(n)], h.pos + Vector2(-50, -90), Color("ff9a9a") if n > 0 else Color("ffcf8a"))


func _starving() -> bool:
	return hunger <= 0.0


# каждую секунду забега: голод, урчание, обморок, тошнота
# идёт в полный шаг. Shift на канате такой же тихий шаг, как на земле
func _hurries() -> bool:
	return hero.moving and not hero.sneaking and not (hero.ride != null and hero.ride.get("how", "") in ["rope_walk", "line"] and inp["sneak"])


func _update_hunger(dt: float) -> void:
	var h := hero
	if h.dead:
		return
	var k: float = (1.3 if _hurries() else 1.0) * (1.0 + 0.6 * air.sweat(self))
	if Chapter.active(self) or Chapter2.active(self):      # идёт обучение: еду ещё взять негде, голод не тратится
		hunger = maxf(hunger, 55.0)
	else:
		hunger = maxf(0.0, hunger - HUNGER_DRAIN * k * dt * Dishes.thrift() * (1.0 - 0.15 * _up("belly")))
	Dishes.tick(self, dt)
	Needs.tick(self, dt)
	Frost.tick(self, dt)
	Chill.tick(self, dt)
	Skies.tick(self, dt)
	Cellar.tick(self, dt)
	Winter.tick(self)
	Yard.Burrow.Gears.away(self)
	Wash.tick(self, dt)
	Meals.tick(self, dt)
	Scandal.tick(self, dt)
	Mourn.tick(self, dt)
	h.sick_t = maxf(0.0, h.sick_t - dt)
	if h.sick_t > 0.0:
		h.retch_cd -= dt
		if h.retch_cd <= 0.0 and h.hide == null:
			h.retch_cd = 2.6
			_float("Буэ...", h.pos + Vector2(-20, -96), Color("b8e07a"))
			_noise(h.pos, 2.5, true)
	if hunger < HUNGRY and h.snack > 0 and h.faint_t <= 0.0:
		h.snack -= 1
		var mend := Meals.feed(self, 40.0, 1)
		_float("Узелок с дастархана: +40" + Meals.hearts(mend), h.pos + Vector2(-60, -96), Color("ffcf8a"))
	if hunger < HUNGRY and h.hide == null:
		h.growl_cd -= dt
		if h.growl_cd <= 0.0:
			h.growl_cd = randf_range(9.0, 15.0)
			_float("Урр-р...", h.pos + Vector2(-24, -96), Color("ffcf8a"))
			_noise(h.pos, 1.3, true)
	if h.faint_t > 0.0:
		h.faint_t -= dt
		if h.faint_t <= 0.0:
			_say("Вор очнулся. Надо %s." % ("попить" if Needs.parched() and not _starving() else "поесть"), 2.0)
		return
	if not _starving() and not Needs.parched():
		h.faint_cd = maxf(h.faint_cd, Needs.WARN + 4.0)      # успеть поесть: сперва всё плывёт (needs.gd)
	else:
		h.faint_cd -= dt
		if h.faint_cd <= 0.0 and h.hide == null and h.roll_t <= 0.0:
			h.faint_cd = randf_range(18.0, 32.0)
			h.faint_t = 2.5
			h.steal = null
			h.pick = null
			h.trade = null
			var dry: bool = Needs.parched() and not _starving()
			_float("Обморок от жажды!" if dry else "Обморок от голода!", h.pos + Vector2(-70, -100), Color("ff9a7a"))
			_say("Нужна вода: колодец, арык, фонтан." if dry else "Голодный обморок!", 3.5)


func _lair_meal() -> bool:
	if Meals.full(self):
		_lair_say("Ты сыт. Дастархан подождёт.")
		return false
	# вор ест любую еду: сперва самую сытную из сумки, потом урожай с грядок
	var best := -1
	for i in hero.inv.size():
		var item: Dictionary = hero.inv[i]
		if item.k=="food" and not item.get("bad",false) and (best < 0 or GOODS[item.id]["fill"] > GOODS[hero.inv[best].id]["fill"]):
			best = i
	if best >= 0:
		var id: String = hero.inv[best].id
		hero.inv.remove_at(best)
		_eat(id,false)
		_save()
		return true
	if not pantry.is_empty():
		return _eat_pantry()
	_lair_say("Еды нет. Купи на базаре, собери с грядок или приготовь на кухне.")
	return false


# ---------- живые сутки ----------

func _clock_is_day() -> bool:
	return clock >= DAWN_END * 0.5 and clock < (DAY_END + DUSK_END) * 0.5


# свет солнца 0..1: на рассвете растёт, на закате гаснет
func _sun() -> float:
	if lvl != null and lvl.key == "deep":
		return 0.0
	if clock < DAWN_END:
		return clock / DAWN_END
	if clock < DAY_END:
		return 1.0
	if clock < DUSK_END:
		return 1.0 - (clock - DAY_END) / (DUSK_END - DAY_END)
	return 0.0


# солнце там, где вор: на Базаре под открытым небом; Регистан пока только ночной
func _sun_here() -> float:
	if mode == "lair" or town == null and not (DISTRICTS[district] in DAY_DISTRICTS):
		return 0.0
	return _sun()


# как выглядит небо: рассвет виден в любом районе. Заметность вора по-прежнему считает _sun_here
func _sun_seen() -> float:
	return 0.0 if mode == "lair" else _sun()


var season_force := -1       # снимки: --season=0..3
func season() -> int:
	return season_force if season_force >= 0 else Seasons.of_day(day_n)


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
# отсидел день: и перед рассветом это уже следующее утро, а не то же самое
func _next_morning() -> void:
	if clock < DAY_START:
		day_n += 1
	_advance_clock_to(DAY_START)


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
		_civs_home()
		_say("Ночь: стража хватает всех.", 5.0)
	elif not was_day and _sun_here() > 0.0 and before >= DUSK_END and clock < DAWN_END:
		_say("Светает: вора теперь видно издалека.", 4.0)
	was_day = now_day


# солнце село: прохожие расходятся по домам, на улице остаются стража и сонные торговцы
func _civs_home() -> void:
	bahshi = null
	for e: Enemy in enemies:
		if e.type == "citizen" and not e.job.has("run") and not e.dead and e.stun <= 0.0 and not (hero.trade != null and hero.trade.get("citizen", false) and hero.trade["p"]["m"] == e):
			_drop_customer(e)
			if e.shop != null and e.shop["m"] != null and e.shop["m"].customer == e:
				e.shop["m"].customer = null
			e.shop = null
			if e.job.has("hand"):
				Caravan._drop(e)
			e.gone = true
			folk._go_home(e, 62.0)
	enemies = enemies.filter(func(e): return not e.gone)


# кровать-курпача в логове: проспать до вечера или до утра (сон до утра — день у писца)
func _sleep() -> void:
	if foreign:
		_lair_say("В гостях не спится: время идёт у хозяина.")
		return
	var to_morning := not _clock_is_day()
	_advance_clock_to(DAY_START if to_morning else NIGHT_START)
	var cosy_: float = [1.0, 0.5, 0.0][Yard.Burrow.Grow.plus("bed")]      # спальню улучшили
	hunger = maxf(0.0, hunger - (5.0 if _has_furn("tahta") else 20.0) * cosy_)
	Needs.water = maxf(0.0, Needs.water - 20.0 * cosy_)
	var cold := Frost.slept(self)
	if _has_furn("tahta") and not cold:
		rested = true
	if to_morning:
		_scribe_day()
	sleep_t = 1.6
	var snug: String = Tableware.slept(self) if mode == "lair" and not cold else ""
	_save()
	var msg := "Выспался на курпаче: %s, %s." % [("утро дня %d" % day_n) if to_morning else "вечер", _clock_text()]
	msg += snug
	if cold:
		msg += " Замёрз во сне и не отдохнул: зажги жаровню, повесь войлок."
	if scribe_news != "":
		msg += " " + scribe_news
		scribe_news = ""
	_lair_say(msg)


# ширина рамки часов: название района сверху, под ним время года, светило и часы — и никто никого не задевает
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
	return Stead.count(self, id)


func _bank_cap() -> int:
	return BANK_BASE + BANK_MORE * _furn_count("sunduk") + 250 * Yard.Burrow.Grow.plus("hall") + 500 * Yard.Burrow.Grow.plus("vault")




# ---------- одежда ----------

func _wearing(id: String) -> bool:
	if id == "uniform":      # чужая одежда бывает и не формой
		return Taken.guard(self)
	return worn.get("body", "") == id or worn.get("head", "") == id


func _hero_style() -> String:
	var look := _hero_dress()
	return look + "_torch" if Torch.lit(hero) and worn.get("body", "") != "uniform" and Pix.Hero3D.on else look


func _hero_dress() -> String:
	if Bath.on and not net.swapped:
		return "hero@bath"
	var robe := Robe.now(self)
	if robe != "":
		return Dress.style(robe, "", _wearing("doppi"), Mask.on)
	if worn.get("body", "") == "uniform":
		return Taken.style(self)
	return Dress.style(dress.on, String(worn.get("body", "")), _wearing("doppi"), Mask.on)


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
			if Witness.law(self) and not Witness.aware(self, e):
				_float("Чего разлёгся? Вставай!", e.pos + Vector2(-80, -100), Color("ffd08a"))
				return
			_float("Что за куча?.. Вор!", e.pos + Vector2(-60, -100), Color("ff6a5a"))
			_set_chase(e)
			return


# надеть или снять: тело (чапан или форма) и голова (тюбетейка)
func _toggle_cloth(id: String) -> void:
	var slot: String = CLOTHES[id]["slot"]
	var was: String = worn["body"]
	if worn[slot] == id:
		worn[slot] = ""
		_lair_say("Снял: %s." % CLOTHES[id]["name"].to_lower())
	else:
		worn[slot] = id
		_lair_say("Надел: %s. %s" % [CLOTHES[id]["name"].to_lower(), CLOTHES[id]["use"]])
	if mode == "play":
		Suits.fit(self, was, worn["body"])
	_save()


func _cloth_activate(id: String) -> bool:
	if id in clothes_own:
		if _stash_has("cloth", id):
			_lair_say("Сначала достань из-под ковра.")
			return false
		_toggle_cloth(id)
		return true
	var price: int = CLOTHES[id]["price"]
	if price < 0:
		_lair_say("Форму сними со стражника.")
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


# что можно спрятать под ковёр: клинки и форма; монеты отдельно
func _stash_entries() -> Array:
	var out := [{"coins": 1}, {"coins": -1}]
	for b in BLADES.keys():
		if blades_own.has(b):
			out.append({"type": "blade", "id": b})
	if "uniform" in clothes_own:
		out.append({"type": "cloth", "id": "uniform"})
	return out


func _stash_activate(i: int) -> bool:
	var ent := _stash_entries()
	if i < 0 or i >= ent.size():
		return false
	var e: Dictionary = ent[i]
	if e.has("coins"):
		if int(e["coins"]) > 0:
			var put := mini(50, mini(bank, STASH_COINS - int(stash["coins"])))
			if put <= 0:
				_lair_say("Под ковром места нет: там уже %d монет." % stash["coins"] if bank > 0 else "В тайнике нет монет.")
				return false
			bank -= put
			stash["coins"] = int(stash["coins"]) + put
			_lair_say("Спрятал под ковёр %d монет (там %d из %d)." % [put, stash["coins"], STASH_COINS])
		else:
			var take := mini(50, mini(int(stash["coins"]), maxi(0, _bank_cap() - bank)))
			if take <= 0:
				_lair_say("Под ковром пусто." if int(stash["coins"]) <= 0 else "Тайник полон: класть некуда.")
				return false
			stash["coins"] = int(stash["coins"]) - take
			bank += take
			_lair_say("Достал из-под ковра %d монет." % take)
		_save()
		return true
	var nm: String = BLADES[e["id"]]["name"] if e["type"] == "blade" else CLOTHES[e["id"]]["name"]
	if _stash_has(e["type"], e["id"]):
		for k in stash["items"].size():
			if stash["items"][k]["type"] == e["type"] and stash["items"][k]["id"] == e["id"]:
				stash["items"].remove_at(k)
				break
		_lair_say("Достал из-под ковра: %s." % nm)
	else:
		if stash["items"].size() >= STASH_SLOTS:
			_lair_say("Под ковром мест: %d." % STASH_SLOTS)
			return false
		stash["items"].append({"type": e["type"], "id": e["id"]})
		if e["type"] == "cloth" and worn["body"] == e["id"]:
			worn["body"] = ""
		_lair_say("Спрятал под ковёр: %s. При обыске не найдут." % nm)
	_save()
	return true


# клинки под полом в забег не берутся, форму из-под ковра не надеть
func _blade_home(b: String) -> bool:
	return blades_own.has(b) and not _stash_has("blade", b)


func _inspect_chance() -> float:
	var risk := clampf(0.0002 * float(heat), 0.0, 0.001)
	return risk * 0.5 if _pen_has("dog") else risk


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
	for id in FURN:
		if Pouch.Hoard.hot(self, id) > 0:
			q.append({"kind": "furn", "id": id, "text": ("%s точь-в-точь как пропавший у чайханщика. Откуда?" if id in ["kazan", "kovyor", "tahta", "dastarkhan", "sunduk"] else "%s: точь-в-точь такое пропало у соседей. Откуда?") % FURN[id]["name"], "ans": [["«Купил на Сиабе»", 0.5], ["«Сам сделал»", 0.3], ["«Подарили на свадьбу»", 0.4]]})
	return q


func _start_inspect() -> void:
	_garden_sync()      # шерсть отросла за эти дни: сначала считаем, потом спрашиваем
	var q := _inspect_questions()
	if q.is_empty():
		_lair_say("Был обыск: чисто.")
		heat = maxi(0, heat - 1)
		_save()
		return
	inspect = {"q": q, "i": 0, "fails": 0, "log": []}
	den.crawl = 0.0      # стража застала вора уже внутри
	lair_msg_t = 0.0


# обыск в сохранении: вопросы и ответы, без того, что нужно только экрану
func _inspect_data():
	return null if inspect == null else {"q": inspect["q"], "i": inspect["i"], "fails": inspect["fails"], "log": inspect["log"]}


func _inspect_from(d):
	if not d is Dictionary or not d.get("q") is Array:
		return null
	var out := {"q": d["q"], "i": int(d.get("i", 0)), "fails": int(d.get("fails", 0)), "log": d.get("log", [])}
	return out if out["i"] >= 0 and out["i"] < out["q"].size() else null


func _answer_chance(qd: Dictionary, k: int) -> float:
	return clampf(float(qd["ans"][k][1]) - 0.05 * float(heat), 0.05, 0.9)


# Положение и область клика вычисляются одинаково, даже в движении.
func _inspection_extra() -> float:
	var q:Dictionary = inspect.q[inspect.i]
	var h := ThemeDB.fallback_font.get_multiline_string_size(String(q.text),HORIZONTAL_ALIGNMENT_LEFT,414,18).y
	return maxf(0.0,ceilf(h-44.0))


func _inspection_box() -> Rect2:
	var u := clampf(float(inspect.get("intro",0.0))/0.25,0.0,1.0)
	var glide := pow(1.0-u,3.0)
	return Rect2(797+26*glide,216+10*glide,451,285+_inspection_extra())


func _inspection_row(k:int) -> Rect2:
	return Rect2(_inspection_box().position+Vector2(16,100+_inspection_extra()+45*k),Vector2(419,39))


func _update_inspect(dt:float) -> void:
	if inspect.get("ui_question",-1) != inspect.i:
		_save()      # выйти из игры посреди обыска — не способ его отменить
		inspect.ui_question = inspect.i
		inspect.sel = 0
		inspect.glow = 0.0
		inspect.intro = 0.0
		inspect.last_mouse = Vector2.INF
	inspect.intro = minf(0.25,float(inspect.intro)+dt)
	var mouse := get_viewport().get_mouse_position()
	var hover := -1
	for k in 3:
		if _inspection_row(k).has_point(mouse):
			hover = k
			break
	if mouse != inspect.last_mouse and hover >= 0:
		inspect.sel = hover
	inspect.last_mouse = mouse
	var up_pressed := _jp(KEY_UP)
	var down_pressed := _jp(KEY_DOWN)
	inspect.sel = posmod(int(inspect.sel)+int(down_pressed)-int(up_pressed),3)
	inspect.glow = lerpf(float(inspect.glow),float(inspect.sel),1.0-exp(-21.0*dt))
	# Пропускаем только один ответ за кадр и не считаем продолжение двойного клика ответом.
	if inp.get("left_click",false) and not inp.get("left_double",false) and hover >= 0:
		_answer_inspect(hover)
	elif inp.get("trade_enter",false):
		_answer_inspect(int(inspect.sel))
	return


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
				var fid: String = qd["id"]
				Pouch.Hoard.seize(self, fid)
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
	if bounty.paid() > 0:
		msg += " Награду за тебя выплатили, плакаты сняли."
		jail_news = msg
	net.den.sentence(self)
	zindan.enter()
	inspect = null
	hunger = 100.0      # смерть и зиндан голода не стоят: вышел сытым
	_save()
	_lair_say(msg)


# строки зиндана: 0 отсидеть день, 1 дождаться ночи, 2 подкуп, 3 ключ, 4 подкоп
func _jail_bribe_cost() -> int:
	return 60 + 30 * int(jail["days"])


func _update_jail() -> void:
	zindan.update(self, get_process_delta_time())


func _jail_act(k: int, roll: float = -1.0) -> bool:
	if roll < 0.0:
		roll = randf()
	var night := not _clock_is_day()
	if net.den.on(self):
		return net.den.jail_act(self, k, roll)
	match k:
		0:
			_jail_day()
			return true
		1:
			if night:
				_lair_say("Уже ночь.")
				return false
			_advance_clock_to(NIGHT_START)
			_lair_say("Стемнело. Надзиратель уснул.")
			return true
		2:
			var cost := _jail_bribe_cost()
			if int(stash["coins"]) + bank < cost:
				_lair_say("Мало монет.")
				return false
			# сначала платит друг из тайника под полом, потом из основного
			var from_stash := mini(cost, int(stash["coins"]))
			stash["coins"] = int(stash["coins"]) - from_stash
			bank -= cost - from_stash
			if roll < 0.7:
				_jail_free("Надзиратель взял %d и открыл дверь." % cost, true)
			else:
				jail["days"] = int(jail["days"]) + 1
				_save()
				_lair_say("Взял монеты и донёс: +1 день.")
			return roll < 0.7
		3:
			if not night:
				_lair_say("Только ночью.")
				return false
			if roll < 0.45 + 0.15 * float(_up("fingers")):
				_jail_free("Ключ снят с пояса спящего надзирателя. Ты выскользнул из зиндана!", true)
				return true
			jail["days"] = int(jail["days"]) + 2
			_advance_clock_to(DAY_START)
			_save()
			_lair_say("Проснулся! +2 дня.")
			return false
		4:
			if not night:
				_lair_say("Копать можно только ночью, когда никто не слышит.")
				return false
			_next_morning()
			if roll < 0.2:
				jail["dig"] = 0
				jail["days"] = int(jail["days"]) + 2
				_save()
				_lair_say("Подкоп нашли: +2 дня.")
				return false
			jail["dig"] = int(jail["dig"]) + 1
			if int(jail["dig"]) >= DIG_NIGHTS:
				_jail_free("Лаз вышел к арыку. Сбежал!", true)
				return true
			_jail_day(false)
			if jail == null:
				return true      # последняя ночь срока: выпустили раньше, чем докопал
			_lair_say("Подкоп %d из %d." % [jail["dig"], DIG_NIGHTS])
			return true
	return false


# прошёл день в зиндане: срок меньше, голод больше, из логова тащат
func _jail_day(skip_clock: bool = true) -> void:
	if skip_clock:
		_next_morning()
	hunger = 100.0      # в зиндане кормят: срок голода не тратит
	Needs.water = maxf(40.0, Needs.water)
	var lost := bank / 10
	bank -= lost
	jail["days"] = int(jail["days"]) - 1
	jail["served"] = int(jail["served"]) + 1
	_scribe_day()
	var msg := "Прошёл день." + (" Из тайника пропало %d." % lost if lost > 0 else "")
	if int(jail["served"]) >= JAIL_ROB_DAY and not jail["robbed"]:
		jail["robbed"] = true
		_rob_lair()
		msg += " Логово обнесли: пропали деньги из тайника и краденая мебель. Под ковром всё цело."
	if int(jail["days"]) <= 0:
		_jail_free(msg + " Срок вышел, вора отпустили.", false)
		return
	_save()
	_lair_say(msg)


func _rob_lair() -> void:
	bank = 0
	furn_stock = {}
	hot_stock = {}
	for b in blades_own.keys():
		if not _stash_has("blade", b):
			blades_own.erase(b)
	if "uniform" in clothes_own and not _stash_has("cloth", "uniform"):
		clothes_own.erase("uniform")
		if worn["body"] == "uniform":
			worn["body"] = ""


func _jail_free(msg: String, escaped: bool) -> void:
	jail = null
	hunger = 100.0
	Needs.water = 100.0
	if escaped:
		heat += 2
		bounty.escaped()
		Dwellers.tell(self, "Из зиндана кто-то сбежал! Надзиратель говорит, что не спал.")
		msg += _give_back()
	seized = {}
	_save()
	_lair_say(msg)


func _draw_jail_room(c: CanvasItem) -> void:
	zindan.draw(self, c)


# ---------- огород и запасы ----------


func _inspection_consequence(kind: String) -> String:
	if kind in ["uniform","animal"]:
		return "Не поверят — заберут и отправят в зиндан."
	if kind == "coins":
		return "Не поверят — заберут половину денег. Два провала — зиндан."
	return "Не поверят — вещь заберут. Два провала — зиндан."


func _draw_inspect(c:CanvasItem) -> void:
	var r := _inspection_box()
	var p := r.position
	var t := clampf(float(inspect.get("intro",0.0))/0.25,0.0,1.0)
	var a := smoothstep(0.0,0.85,t)
	var f := ThemeDB.fallback_font
	var q: Dictionary = inspect.q[inspect.i]
	c.draw_rect(Rect2(p+Vector2(4,6),r.size),Color(0,0,0,0.30*a))
	c.draw_rect(r,Color(Color("162424"),0.97*a))
	c.draw_rect(r,Color(Color("91774e"),0.82*a),false,1.5)
	c.draw_rect(r.grow(-5),Color(Color("3c5250"),0.65*a),false,1)
	var gold := Color(Color("ebca91"),a)
	var text_col := Color(Color("f3e8d4"),a)
	var sub_col := Color(Color("a8b9b1"),a)
	var seal := p+Vector2(28,27)
	c.draw_colored_polygon(PackedVector2Array([seal+Vector2(0,-8),seal+Vector2(8,0),seal+Vector2(0,8),seal+Vector2(-8,0)]),Color(Color("b36048"),a))
	c.draw_string(f,p+Vector2(48,34),"ОБЫСК",HORIZONTAL_ALIGNMENT_LEFT,-1,18,gold)
	c.draw_string(f,p+Vector2(190,33),"Вопрос %d из %d" % [int(inspect.i)+1,inspect.q.size()],HORIZONTAL_ALIGNMENT_RIGHT,240,15,sub_col)
	c.draw_multiline_string(f,p+Vector2(19,63),q.text,HORIZONTAL_ALIGNMENT_LEFT,414,18,-1,text_col)
	var focus := Rect2(p+Vector2(16,100+_inspection_extra()+45*float(inspect.get("glow",0))),Vector2(419,39))
	c.draw_rect(focus,Color(Color("384e49"),0.95*a))
	c.draw_rect(Rect2(focus.position,Vector2(3,39)),gold)
	for k in 3:
		var row := _inspection_row(k)
		c.draw_rect(row,Color(Color("718178"),0.42*a),false,1)
		c.draw_string(f,row.position+Vector2(12,26),q.ans[k][0],HORIZONTAL_ALIGNMENT_LEFT,273,16,text_col)
		c.draw_string(f,row.position+Vector2(265,24),_chance_word(_answer_chance(q,k)),HORIZONTAL_ALIGNMENT_RIGHT,144,14,sub_col)
	var consequence := _inspection_consequence(String(q.kind))
	c.draw_string(f,p+Vector2(19,256+_inspection_extra()),consequence,HORIZONTAL_ALIGNMENT_LEFT,415,15,sub_col)
	c.draw_string(f,p+Vector2(19,275+_inspection_extra()),"↑ ↓ выбрать   ·   Enter или ЛКМ ответить",HORIZONTAL_ALIGNMENT_LEFT,415,13,sub_col)


# ---------- огород и запасы ----------


# прожить дни огорода до сегодняшнего: политое растёт, не в сезон вянет, запасы портятся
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
		Yard.Burrow.Gears.Chores.morning(self, d)
		news.append_array(Yard.Land.morning(self, d))
		news.append_array(Mahalla.morning(self, d))      # сосед: грядки или скот
		Herd.morning(self, d)
		Yard.Burrow.Grow.morning(self)
		Farm.before(self, d)
		for b in Stead.beds(self):
			if Orchard.mine(b):
				Orchard.grow(self, b, d)
				continue
			if b["crop"] == "" or b["rot"] or int(b["grow"]) >= int(CROPS[b["crop"]]["days"]):
				continue
			if int(b["watered"]) >= d:
				b["grow"] = mini(int(CROPS[b["crop"]]["days"]), int(b["grow"]) + (2 if Kishlak.done(self) else 1) + Farm.step(b))      # кишлак и зола помогают
				b["dry"] = 0
			else:
				b["dry"] = int(b["dry"]) + 1      # без воды не растёт, но и не гибнет
				if b.has("miss"):
					b["miss"] = int(b["miss"]) + 1
		news.append_array(Farm.after(self, d))
	var gone := Cellar.sync(self)
	if not news.is_empty() or gone != "":
		var m := ("Огород: " + ", ".join(news) + ". " if not news.is_empty() else "") + gone
		if mode == "lair":
			_lair_say(m)
		return m
	return ""


# участок с этими деталями в ряд: для проверок и снимков
func _plot(ids: Array) -> Dictionary:
	var lot: Dictionary = Yard.make("проба", "home", net.yard.me())
	lot["land"] = Yard.Land.OLD.duplicate()
	for i in ids.size():
		lot["blocks"]["%d,%d" % [2 + i % 8, 3 + i / 8 * 2]] = [ids[i], int(Yard.B.LIST[ids[i]]["hp"])]
	Yard.lots = [lot]
	return lot


func _bed_state(b: Dictionary) -> String:
	if b["crop"] == "":
		return "empty"
	if b["rot"]:
		return "rot"
	if int(b["grow"]) >= int(CROPS[b["crop"]]["days"]):
		return "ripe"
	return "grow"


# посадить, полить, собрать или выкопать: одинаково в логове и на своём участке
func _bed_act(b: Dictionary) -> bool:
	match _bed_state(b):
		"empty":
			var cr: Dictionary = CROPS[seed_pick]
			if mode != "lair" and not Farm.in_season(self, seed_pick):
				_lair_say("Не сезон: %s растёт %s. Другие семена: ПКМ." % [String(cr["name"]).to_lower(), Farm.when(seed_pick)])
				return false
			var fee := Garden.cost(self, seed_pick)
			if bank < fee:
				_lair_say("Семена стоят %d монет." % fee)
				return false
			bank -= fee
			Garden.sown(seed_pick)
			Farm.sow(self, b, seed_pick)
			_save()
			_lair_say("Посадил: %s. Теперь полей, без воды не растёт. Созреет за %s." % [cr["name"].to_lower(), _days(int(cr["days"]))])
			return true
		"grow":
			if int(b["watered"]) >= day_n:
				_lair_say("Сегодня уже полито.")
				return false
			if Farm.water <= 0:
				_lair_say("Кумган пуст: набери воды у кувшина, хауза, колодца или арыка.")
				return false
			Farm.water -= 1
			b["watered"] = day_n
			_save()
			_lair_say("Полил: %s. Осталось расти %s. Воды в кумгане: %d." % [CROPS[b["crop"]]["name"].to_lower(), _days(int(CROPS[b["crop"]]["days"]) - int(b["grow"])), Farm.water])
			return true
		"ripe":
			var q: int = Farm.quality(b)
			for n in 2 if Goals.Kin.perk("umid") else 1:
				pantry.append({"id": b["crop"], "day": day_n} if q == 0 else {"id": b["crop"], "day": day_n, "q": q})
			if q > 0:
				_float("Урожай %s!" % Farm.GRADE[q], hero.pos + Vector2(-60, -120), Color("ffd95e") if q == 2 else Color("cfe0f5"))
			Garden.saved(self, b["crop"])
			Goals.Kin.count(self, "crop")
			Supply.did["crop"] = true
			_lair_say("Собрал: %s, и горсть семян на новую посадку. Лежит в запасах и не испортится ещё %s." % [CROPS[b["crop"]]["name"].to_lower(), _days(Cellar.left(self, {"day": day_n}, b["crop"], Cellar.built() and Cellar.ice > 0.0, Cellar.bonus(self)))])
			b.merge(Stead.blank(), true)
			_save()
			return true
		"rot":
			b.merge(Stead.blank(), true)
			_save()
			_lair_say("Выкопал сгнившее. Грядка снова пустая.")
			return true
	return false


# поесть из запасов: самое сытное, которое скорее испортится
func _eat_pantry() -> bool:
	if pantry.is_empty():
		_lair_say("Запасы пусты. Собери урожай с грядок.")
		return false
	if Meals.full(self):
		_lair_say("Ты сыт.")
		return false
	var best := -1
	for k in pantry.size():
		if pantry[k]["id"] in ["jun", "par", "pat"]:
			continue
		if best < 0 or int(pantry[k]["day"]) < int(pantry[best]["day"]):
			best = k
	if best < 0:
		_lair_say("В запасах нет еды: только шерсть, пух и перья.")
		return false
	var it: Dictionary = pantry[best]
	pantry.remove_at(best)
	var n := Meals.feed(self, (float(CROPS[it["id"]]["fill"]) if CROPS.has(it["id"]) else 12.0) * (1.0 + 0.35 * int(it.get("q", 0))), -1, 30.0 if it["id"] in ["qovun", "tarvuz", "sut", "qimiz"] else 0.0)
	_save()
	_lair_say("Съел из запасов: %s. Сытость %d.%s" % [CROPS[it["id"]]["name"].to_lower() if CROPS.has(it["id"]) else "сушёная рыба", int(hunger), Meals.hearts(n)])
	return true


# ---------- животные и загон ----------

func _pen_cap() -> int:
	return PEN_CAP if Stead.has(self, "trough") else 1


# этот зверь уже у вора: в загоне или идёт рядом
func _have_beast(kind: String, owner: String) -> bool:
	return (pen + (hero.pets if hero != null else [])).any(func(a): return a["kind"] == kind and String(a.get("owner", "")) == owner)


func _pen_has(kind: String) -> bool:
	for a in pen:
		if a["kind"] == kind:
			return true
	return false


# звери вора: идут следом и дерутся (pets.gd)
func _update_pets(dt: float) -> void:
	Pets.update(self, dt)
	Mate.update(self, dt)


func _draw_pet(a: Dictionary) -> void:
	Pets.draw(self, a)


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


# продать через свою лавку; с видной приметой хозяин узнаёт своё
func _pen_sell(i: int) -> bool:
	var a: Dictionary = pen[i]
	var an: Dictionary = ANIMALS[a["kind"]]
	var lot := Yard.Market.shop(self)
	if lot.is_empty():
		Yard.Market.refuse(self)
		return false
	pen.remove_at(i)
	pen_sel = clampi(pen_sel, 0, maxi(0, pen.size() - 1))
	if int(a["hid"]) == 0:
		heat += 2
		_save()
		_lair_say("%s узнал своего: %s! Розыск растёт." % [a["owner"], an["mark"]])
		return false
	Yard.Market.earn(self, lot, an["name"], int(an["price"]))
	_save()
	_lair_say("Лавка продала: %s. В кассе +%d." % [an["name"].to_lower(), an["price"]])
	return true


# ---------- сюжет ----------
# Подача короткими сценами в логове между забегами и находками в районах (письма).
# Герой — сирота с базара. Наставник отдаёт ему письмо мамы: отец жив, он за дверью во дворце. Дверь открывает скрижаль из четырёх
# частей, они у боссов. За дверью зверь, и это заколдованный отец. Сценки: tale.gd и stage.gd. Нигору вор до дворца не знает.
# Все имена, кроме имени героя, вымышленные.

const STORY_ORDER := ["fence_intro", "friend", "maid", "palace", "end_road"]
const STORY_SCENES := {
	"prologue": {"title": "Воспоминание", "art": "coup", "lines": [
		["", "Мне было шесть. В ту ночь над дворцом эмира стояло зарево."],
		["Мать", "Тише, {name}. Сиди в сундуке и не дыши, что бы ни случилось."],
		["", "Через щель я видел людей с саблями. Над ними качалось чёрное знамя с золотым львом."],
		["", "Мать заслонила сундук собой. Больше я её не видел."],
		["", "Утром на базаре меня накормил Ходжа Салим. Так я и остался среди торговцев и воров."]]},
	"school_done": {"title": "Последний урок", "lines": [
		["Ходжа Салим", "Кошель принёс, стражу оставил с носом. Больше мне учить тебя нечему, {name}."],
		["Ходжа Салим", "Живи в моём старом погребе. Краденое на Базаре не возьмут: узнают. Придёт время, найдём тебе свою лавку."],
		["", "Мне шестнадцать, и весь Самарканд снаружи."]]},
	"fence_intro": {"title": "Письмо мамы", "lines": [
		["Наставник", "Сядь, {name}. Я долго это хранил. Письмо твоей мамы."],
		["Письмо мамы", "«Сынок, твой отец жив. Найди его. Он там, за дверью во дворце.»"],
		["Наставник", "Ту дверь открывает скрижаль. Её раскололи на четыре части и раздали четверым."],
		["Наставник", "Первая часть у менялы Абдулла-бая. Ступай на Базар."]]},
	"friend": {"title": "Старый друг", "lines": [
		["Карим", "{name}! Это я, Карим. Помнишь, мы вместе таскали лепёшки у тандыра?"],
		["Карим", "Слышал, ты теперь берёшься за большие дела. Если что, я на твоей стороне."]]},
	"maid": {"title": "Свой человек во дворце", "lines": [
		["Карим", "Я нашёл тебе помощь. Кухарка Зебо работает во дворце и не любит Зулмат-бека."],
		["Карим", "Ключи начальника ночной стражи у тебя. С ними она откроет калитку изнутри."]]},
	"palace": {"title": "Калитка дворца", "lines": [
		["Кухарка Зебо", "Ключи у тебя? Тогда приходи ночью, я открою калитку."],
		["", "Дворец эмира стоит на западе города. Калитка теперь открыта."]]},
}
const STORY_STYLES := {"Мать": "trader_w", "Ходжа Салим": "merchant", "Карим": "citizen2", "Наставник": "elder", "Кухарка Зебо": "trader_w", "Зулмат-бек": "emir"}
# финал словами: его видят, только когда играют вдвоём, одному показывает сценка (tale.gd)
# третье поле — картинка (father.gd, draw_road)
const ENDINGS := {
	"end_road": {"title": "Дороги", "lines": [
		["", "Трон опустел. Отца я нашёл слишком поздно.", 0],
		["", "Дома пусто. Лежанка наставника убрана, чай ещё тёплый. На столе записка.", 2],
		["Записка наставника", "«Спасибо, что открыл мне дверь. Не ищи меня.»"],
		["", "Я всё равно его найду, как бы далеко он ни ушёл.", 1],
		["", "Конец первой главы. Погреб цел, добро на месте, Самарканд ждёт.", 4]]},
}
const NAME_MAX := 14


func _story_seen(id: String) -> bool:
	return id in story["seen"]


func _story_cond(id: String) -> bool:
	match id:
		"fence_intro":
			return (runs >= 1 or tutor.schooled or tutor.done) and not Chapter.active(self)      # письмо мамы: сразу после уроков
		"friend":
			return runs >= 3 and _story_seen("fence_intro")
		"maid":
			return bool(story["keys"])
		"palace":
			return _story_seen("maid") and bool(story["keys"]) and Road.open(self, "palace")
		"end_road":
			return story.get("ending", "") == "road" and not Tale.waits(self)
	return false


# сцена в логове: одна за визит, если нет обыска и зиндана
func _story_check() -> void:
	if scene != null or jail != null or inspect != null or hero_name == "":
		return
	# игру закрыли посреди сцены, а выбор не сделан: сцена повторится
	if String(story.get("open", "")) == "end_road":
		story["seen"].erase("end_road")
	if Tale.home(self):
		return
	for id in STORY_ORDER:
		if not _story_seen(id) and _story_cond(id):
			_story_play(id)
			return


const StoryVideo = preload("res://prologue.gd")
var story_video: StoryVideo

func _finish_movie(completed: bool) -> void:
	if story_video == null: return
	var closed := story_video.story_id
	story_video.close()
	story_video = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hold_keys()
	prev_keys[KEY_ESCAPE] = Input.is_key_pressed(KEY_ESCAPE)
	if completed and scene != null and scene.id == closed:
		scene.i = scene.lines.size() - 1
		_scene_next()


func _story_play(id: String) -> void:
	var sd: Dictionary = _scene_def(id)
	scene = {"id": id, "lines": (sd["lines"] as Array).duplicate(), "i": 0, "choice": sd.get("choice", []), "picked": ""}
	_hold_keys()
	if ILLUMINATED_STORIES.has(id):
		scene.opened_at = time
		scene.page_at = time
	if not _story_seen(id):
		story["seen"].append(id)
	if id == "end_road":
		story["open"] = id      # не долистал: в другой раз начнётся снова
	if id == "friend":
		story["friend"] = true
	# рассказали дорогу: место появляется на карте
	var told: String = "palace" if id == "palace" else ""
	if told != "" and not (told in places_seen) and Road.open(self, told):
		places_seen.append(told)
	_save()
	if StoryVideo.FILMS.has(id) and live and shot.is_empty() and shotdir.is_empty():
		var movie := StoryVideo.new()
		if movie.start(self, id):
			story_video = movie
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		else:
			movie.free()


func _scene_def(id: String) -> Dictionary:
	if not ENDINGS.has(id):
		return STORY_SCENES[id]
	var ed: Dictionary = ENDINGS[id]
	return {"title": ed["title"], "lines": (ed["lines"] as Array).duplicate(), "art": "end"}


func _story_fill(t: String) -> String:
	return t.replace("{name}", hero_name if hero_name != "" else "вор")


# E или Пробел — дальше; в сцене с выбором 1 или 2
func _scene_next() -> void:
	if scene == null:
		return
	var ln: Array = scene["lines"]
	if int(scene["i"]) < ln.size() - 1:
		scene["i"] = int(scene["i"]) + 1
		if ILLUMINATED_STORIES.has(scene.id):
			scene.page_at = time
		return
	if not (scene["choice"] as Array).is_empty() and scene["picked"] == "":
		return
	var closed: String = scene["id"]
	scene = null
	if story.has("open"):
		story.erase("open")
		_save()
	dress.after(self, closed)
	if closed == "prologue" and live and not tutor.done and not tutor.schooled:
		_first_lessons()
		return
	_story_check_after(closed)


func _scene_choose(k: int) -> void:
	if scene == null or (scene["choice"] as Array).is_empty() or scene["picked"] != "":
		return
	var ln: Array = scene["lines"]
	if int(scene["i"]) < ln.size() - 1:
		return
	var ch: Array = scene["choice"][clampi(k, 0, 1)]
	scene["picked"] = ch[1]
	var after: Array = STORY_SCENES[scene["id"]]["after"][ch[1]]
	ln.append_array(after)
	scene["i"] = int(scene["i"]) + 1
	if ILLUMINATED_STORIES.has(scene.id):
		scene.page_at = time
	_save()


# разговор со служанкой сразу ведёт к следующей сцене, если она готова
func _story_check_after(closed: String) -> void:
	if closed == "maid":
		_story_check()


# для проверок: пролистать сцену до конца (выбор не делается)
func _scene_skip() -> void:
	for k in 40:
		if scene == null:
			return
		_scene_next()


# бросить всё, чем занят вор: кражу, торг, укрытие, ношу
func _leave_everything() -> void:
	Javelin.back(self)
	hero.steal = null
	hero.pick = null
	hero.trade = null
	hero.carry = null
	hero.claim = null
	hero.hide = null
	hero.ride = null
	hero.rope = null
	hero.crowd = false
	hero.roll_t = 0.0
	hero.atk_t = 0.0
	hero.charge = 0.0
	hero.cover_t = 0.0
	hero_drag = null


# последняя строка сцены, и ответа ещё нет
func _scene_asks() -> bool:
	return int(scene["i"]) >= (scene["lines"] as Array).size() - 1 and not (scene["choice"] as Array).is_empty() and scene["picked"] == ""


func _choice_box(k: int) -> Rect2:
	return Rect2(648 + k * 238, 515, 228, 36)


func _update_scene(key_enter: bool) -> void:
	var num: int = inp["num"]
	if _scene_asks():
		for k in 2:
			if inp.get("left_click", false) and _choice_box(k).has_point(get_viewport().get_mouse_position()):
				num = k + 1
	if num >= 1 and num <= 2:
		_scene_choose(num - 1)
	elif inp["interact"] or inp["roll"] or key_enter:
		_scene_next()


func _spr_rig_on(c: CanvasItem, style: String, face: float, anim: String, frame: int, pos: Vector2, s: int = 3, opacity: float = 1.0) -> void:
	var df := _dir_flip(face)
	Pix.spr(c, "rig:%s:%s:%s" % [style, df[0], anim], pos, s, frame, df[1], Color(Color.WHITE,opacity))


# Four approved story pages use the same lacquer, copper and tile lettering as the title.
const ILLUMINATED_STORIES := {"prologue":"b77358","school_done":"c49b62","fence_intro":"c49b62","friend":"91ac84","maid":"bea0b3","palace":"83aca5","end_road":"8ba1bd"}

const Portrait := preload("res://portrait.gd")
const Vitals := preload("res://vitals.gd")      # лицо, сердца, полоски на экране
func _portrait_who(speaker: String) -> String:
	if Portrait.WHO.has(speaker):
		return Portrait.WHO[speaker]
	var style := _hero_style().trim_suffix("_torch")
	for id in Suits.LIFE:      # броня лица не меняет
		style = style.replace("_" + id, "")
	return style if "@" in style or Portrait.LOOK.has(style) else "hero"


# портрет говорящего: моргает раз в несколько секунд
func _draw_face(c: CanvasItem, r: Rect2, who: String, mood: String, opacity := 1.0) -> void:
	var blink := fmod(time + who.length() * 0.7, 3.7) < 0.13
	c.draw_texture_rect(Portrait.tex(who, mood, blink), r, false, Color(1, 1, 1, opacity))


func _story_page(c:CanvasItem) -> void:
	var id:String = scene.id
	var born:float = float(scene.get("opened_at",time-1.0))
	var age:float = maxf(0.0,time-born)
	var opening:float = smoothstep(0.0,0.30,age)
	var line_age:float = maxf(0.0,time-float(scene.get("page_at",born)))
	var reading:float = smoothstep(0.0,0.19,line_age)
	var f := ThemeDB.fallback_font
	var gold := Color("dbbb82")
	var a := Color(ILLUMINATED_STORIES[id])
	var page := Rect2(Vector2(137,160+20*(1-opening)),Vector2(1006,401))
	var p := page.position
	c.draw_rect(Rect2(0,0,1280,720),Color(0.025,0.055,0.07,0.54*opening))
	c.draw_rect(Rect2(p+Vector2(5,9),page.size),Color(0,0,0,0.28*opening))
	c.draw_rect(page,Color(Color("15292c"),0.985*opening))
	c.draw_rect(page,Color(gold,0.67*opening),false,2)
	c.draw_rect(page.grow(-6),Color(Color("457277"),0.80*opening),false,1)
	var art := Rect2(p+Vector2(23,26),Vector2(300,300))
	var ln:Array = scene.lines[int(scene.i)]
	var speaker := _story_fill(String(ln[0]))
	if opening > 0.0:
		c.draw_rect(art,Color(Color("1c3339"),opening))
		if id == "prologue" and not STORY_STYLES.has(speaker):
			_draw_coup_art(c,art,opening)
		elif id == "end_road" and speaker == "":
			Father.draw_road(self,c,art,int(ln[2]),opening)
		else:
			_draw_face(c,art,_portrait_who(speaker),Portrait.mood_of(String(ln[1]),_portrait_who(speaker)),opening)
		# A brief vellum wash unifies the illustration with the moving panel.
		c.draw_rect(art,Color(Color("102025"),0.02*opening))
		c.draw_rect(art,Color(a,0.84*opening),false,2)
	var left := p+Vector2(352,0)
	var total:int = scene.lines.size()
	var current:int = scene.i
	c.draw_line(left+Vector2(0,43),left+Vector2(43,43),Color(a,opening),2)
	c.draw_string(f,left+Vector2(54,48),"ТЕНЬ САМАРКАНДА",HORIZONTAL_ALIGNMENT_LEFT,400,14,Color(a,opening))
	var heading:String = _scene_def(id).title
	var heading_size := 34
	while heading_size > 23 and TitleScreen.MOSAIC.get_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,-1,heading_size).x > 615:
		heading_size -= 1
	c.draw_string(TitleScreen.MOSAIC,left+Vector2(0,101),heading,HORIZONTAL_ALIGNMENT_LEFT,622,heading_size,Color(Color("f4e5c4"),opening))
	c.draw_line(left+Vector2(0,122),left+Vector2(622,122),Color(a,0.40*opening),1)
	var who := speaker if speaker != "" else (hero_name if hero_name != "" else "Вор")
	var ink := Color(Color("f5eddb"),reading*opening)
	var body := left+Vector2(0,0.0+7*(1-reading))
	c.draw_string(f,body+Vector2(0,166),who,HORIZONTAL_ALIGNMENT_LEFT,607,19,Color(a,reading*opening))
	c.draw_multiline_string(f,body+Vector2(0,210),Opt.say(_story_fill(String(ln[1])), false),HORIZONTAL_ALIGNMENT_LEFT,606,23,-1,ink)
	# Page markers replace the old large footer and leave the portrait free.
	var foot := p+Vector2(23,348)
	c.draw_line(foot,foot+Vector2(960,0),Color(gold,0.4*opening),1)
	for i in total:
		var dot := foot+Vector2(10+i*20,24)
		c.draw_colored_polygon(PackedVector2Array([dot+Vector2(0,-4),dot+Vector2(4,0),dot+Vector2(0,4),dot+Vector2(-4,0)]),Color(a,opening if i<=current else 0.25*opening))
	c.draw_string(f,foot+Vector2(198,30),"%d / %d" % [current+1,total],HORIZONTAL_ALIGNMENT_RIGHT,100,15,Color(gold,opening))
	var hint: String = Opt.say("E   ·   "+("Закрыть" if current+1==total else "Дальше"))
	if current+1==total and not (scene.choice as Array).is_empty() and scene.picked == "":
		c.draw_string(f,left+Vector2(0,316),"Решай сам: назад пути не будет.",HORIZONTAL_ALIGNMENT_LEFT,600,17,Color(a,opening))
		hint = ""
		_draw_choices(c)
	c.draw_string(f,foot+Vector2(360,30),hint,HORIZONTAL_ALIGNMENT_RIGHT,597,17,Color(Color("f1debb"),opening))


# две кнопки ответа: жмутся мышью
func _draw_choices(c: CanvasItem) -> void:
	for k in 2:
		var q := _choice_box(k)
		var hot := q.has_point(get_viewport().get_mouse_position())
		c.draw_rect(q, Color("457277") if hot else Color("1c3339"))
		c.draw_rect(q, Color("dbbb82"), false, 2.0)
		c.draw_string(ThemeDB.fallback_font, Vector2(q.position.x, q.position.y + 25), scene["choice"][k][0], HORIZONTAL_ALIGNMENT_CENTER, q.size.x, 19, Color("f4e5c4"))


func _draw_scene(c: CanvasItem) -> void:
	if ILLUMINATED_STORIES.has(scene.id):
		_story_page(c)
		return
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
		Father.draw_road(self, c, art, int(ln[2]), 1.0)
	elif who != "":
		_draw_face(c, art, _portrait_who(who), Portrait.mood_of(String(ln[1]), _portrait_who(who)))
	else:
		_draw_letter_art(c, art)
	c.draw_rect(art, Color("6e4521"), false, 2.0)
	var tx := box.position.x + 356
	if who != "":
		c.draw_string(f, Vector2(tx, box.position.y + 110), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("7ec8d0"))
	c.draw_multiline_string(f, Vector2(tx, box.position.y + 150), Opt.say(_story_fill(String(ln[1])), false), HORIZONTAL_ALIGNMENT_LEFT, 590.0, 22, -1, Color(1, 1, 1, 0.95))
	var last: bool = int(scene["i"]) >= (scene["lines"] as Array).size() - 1
	var hint := "E — дальше"
	if last and not (scene["choice"] as Array).is_empty() and scene["picked"] == "":
		hint = ""
		_draw_choices(c)
		c.draw_string(f, Vector2(tx, box.end.y - 104), "Решай сам: назад пути не будет.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffb08a"))
	elif last:
		hint = "E — закрыть"
	c.draw_string(f, Vector2(tx, box.end.y - 30), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe9a0"))
	c.draw_string(f, Vector2(box.position.x, box.end.y - 30), "%d / %d" % [int(scene["i"]) + 1, (scene["lines"] as Array).size()], HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 28, 16, Color(1, 1, 1, 0.45))


func _draw_portrait_bg(c: CanvasItem, r: Rect2, opacity: float = 1.0) -> void:
	# тёплый свет очага за спиной говорящего
	for k in 5:
		c.draw_circle(r.position + Vector2(150, 170), 140.0 - k * 24.0, Color(0.9, 0.5, 0.2, 0.05*opacity))
	c.draw_rect(Rect2(r.position + Vector2(0, 262), Vector2(r.size.x, r.size.y - 262)), Color(Color("3a2414"),opacity))


func _draw_letter_art(c: CanvasItem, r: Rect2, opacity: float = 1.0) -> void:
	# пожелтевший лист с вязью и печатью
	var pr := Rect2(r.position + Vector2(40, 30), Vector2(220, 240))
	c.draw_rect(pr, Color(Color("e8d6a8"),opacity))
	c.draw_rect(pr, Color(Color("9a7a48"),opacity), false, 3.0)
	for k in 6:
		_draw_vyaz(c, Vector2(pr.end.x - 18, pr.position.y + 40 + k * 32), 180, 18, 300 + k * 7 + scene["id"].length(), Color(Color("4a2e17"),opacity), 2.0)
	c.draw_circle(pr.position + Vector2(50, 210), 18.0, Color(Color("a8282a"),opacity))
	c.draw_circle(pr.position + Vector2(50, 210), 11.0, Color(Color("c0392b"),opacity))


# ночь переворота: дворец в зареве, мать у сундука, человек с перстнем
func _draw_coup_art(c: CanvasItem, r: Rect2, opacity: float = 1.0) -> void:
	var o := r.position
	for k in 12:
		c.draw_rect(Rect2(o.x, o.y + k * 14, r.size.x, 14), Color(0.05 + 0.04 * float(k), 0.03 + 0.01 * float(k), 0.08, opacity))
	for k in 18:
		c.draw_rect(Rect2(o.x + fmod(float(k) * 73.0, 290.0), o.y + fmod(float(k) * 31.0, 90.0), 2, 2), Color(1, 1, 0.9, 0.7*opacity))
	# купол и стены дворца
	c.draw_circle(o + Vector2(150, 150), 46.0, Color(Color("1a1224"),opacity))
	c.draw_rect(Rect2(o.x + 60, o.y + 150, 180, 70), Color(Color("1a1224"),opacity))
	c.draw_rect(Rect2(o.x + 40, o.y + 110, 14, 110), Color(Color("1a1224"),opacity))
	c.draw_rect(Rect2(o.x + 246, o.y + 110, 14, 110), Color(Color("1a1224"),opacity))
	# зарево и языки огня
	for k in 7:
		var fx := o.x + 70.0 + float(k) * 26.0
		var hh := 20.0 + 14.0 * sin(time * 6.0 + float(k) * 1.7)
		c.draw_rect(Rect2(fx, o.y + 150 - hh, 12, hh), Color(1.0, 0.45 + 0.1 * float(k % 2), 0.1, 0.8*opacity))
	c.draw_rect(Rect2(o.x, o.y + 220, r.size.x, 80), Color(Color("2a1a12"),opacity))
	Pix.spr(c, "f_sunduk", o + Vector2(90, 280), 5, 0, false, Color(Color.WHITE,opacity))
	_spr_rig_on(c, "trader_w", 0.0, "idle", 0, o + Vector2(150, 286), 4, opacity)
	_spr_rig_on(c, "captain", PI, "idle", int(time * 2.0) % 2, o + Vector2(250, 286), 4, opacity)
	# перстень блестит
	var gl := 0.5 + 0.5 * sin(time * 5.0)
	c.draw_circle(o + Vector2(232, 240), 5.0 + gl * 3.0, Color(0.1, 0.1, 0.1, opacity))
	c.draw_circle(o + Vector2(232, 240), 9.0 + gl * 4.0, Color(1, 0.85, 0.3, 0.25 * gl*opacity))


# ---------- ввод имени ----------

const TitleScreen = preload("res://title_screen.gd")
var title_screen := TitleScreen.new()
var menu = preload("res://menu.gd").new()       # настройки, вопросы «точно выйти?», новая игра
var sfx_job := -1


# новая игра или копия: сцена собирается заново, поэтому от старой игры ничего не остаётся
static var fresh_start := {}
static var net = preload("res://net.gd").new()      # игра с другом по Wi-Fi: переживает пересборку сцены
var wheel := 0                # колесо мыши за кадр: в стройке листает детали
var homeward := false         # вышел из тронного зала победителем: сразу домой
var foreign := false          # вор в чужом городе: это состояние не сохраняем
func _restart(start: Dictionary) -> void:
	menu.waiting = true
	fresh_start = start
	for k in 3:
		await get_tree().process_frame      # успеть показать «Готовим город»
	if sfx_job >= 0:
		WorkerThreadPool.wait_for_task_completion(sfx_job)
		sfx_job = -1
	Mus.finish()
	if town != null:
		town.finish_work()
	get_tree().reload_current_scene()


var focused := true      # окно игры впереди: в чужом окне мышь не держим
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = what == NOTIFICATION_APPLICATION_FOCUS_IN
	if what == NOTIFICATION_WM_CLOSE_REQUEST and live and menu.g != null:
		menu.window_close()


func _return_to_title_from_pause() -> void:
	net.close()
	if foreign:
		_restart({})      # из гостей: своя игра читается с диска заново
		return
	menu.settle()
	Tale.quit(self)
	school.quit(self)
	houses.leave(self, Vector2.INF, true)
	_pets_home()
	_save()
	_returned_from_pause = true
	_title_input_after = time + 0.22
	title_screen.clear_settings_transition()
	title_screen.focused_item = TitleScreen.Action.PLAY
	mode = "title"
	mode_t = 0.0
	if save_bad:
		menu.question("ИГРА НЕ ЗАПИСАЛАСЬ", "Проверь место на диске и продолжай: пока игра открыта, всё на месте.", [["ПОНЯТНО", Callable()]])


# клавиша, которой нажали «Играть» или «Начать», не должна сразу перелистнуть первую строку сцены
func _hold_keys() -> void:
	if Input.is_key_pressed(KEY_ENTER):
		prev_keys[KEY_ENTER] = true
	for act in ["interact", "roll"]:
		if Opt.down(act):
			prev_keys["@" + act] = true


func _play_from_title() -> void:
	_hold_keys()
	title_screen.clear_settings_transition()
	if hero_name.strip_edges().is_empty():
		_returned_from_pause = false
		title_screen.open_name(time)
		mode = "name"
	elif _returned_from_pause:
		_returned_from_pause = false
		# Going home is not a new expedition: do not take a second market purse.
		streets.reset_run()
		pending_ending = ""
		hero.coins = 0
		hero.purse0 = 0
		_enter_lair()
		_school_if_new()
	else:
		mode = "lair"
		if scene == null and inspect == null and jail == null:
			_story_check()
		_school_if_new()


# новичок вышел посреди уроков: начинаем их снова. Кто уже ходил на дело, того не трогаем
func _school_if_new() -> void:
	if live and runs == 0 and scene == null and not tutor.done and not tutor.schooled and not tutor.legacy and _story_seen("prologue"):
		_first_lessons()


# новичку: первая глава на площади у дома (chapter.gd); в проверках по-прежнему уроки
func _first_lessons() -> void:
	if Chapter.wanted(self):
		Chapter.begin(self)
	else:
		school.start(self)


func _activate_title_item(item: int) -> void:
	title_screen.focused_item = item
	if item in [TitleScreen.Action.PLAY, TitleScreen.Action.NEW] and _save_stale():
		_restart({})      # сохранение поменяли: сначала читаем свежее
		return
	match item:
		TitleScreen.Action.PLAY:
			if save_broken and menu.copy_about() != "":
				menu.broken_save(_play_from_title)
			elif not FileAccess.file_exists(save_path) and hero_name.strip_edges() == "" and menu.copy_about() != "":
				menu.lone_copy(_play_from_title)
			else:
				_play_from_title()
		TitleScreen.Action.NEW:
			menu.new_game(func():
				menu.kept = difficulty
				name_buf = ""
				title_screen.clear_settings_transition()
				title_screen.open_name(time)
				mode = "name")
		TitleScreen.Action.FRIEND:
			net.guest_menu(self)
		TitleScreen.Action.SETTINGS:
			title_screen.open_settings(time)
			menu.settings(_settings_back)
			mode = "settings"
		TitleScreen.Action.EXIT:
			menu.quit_now()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		gorge.feel(event)
	if live and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		Opt.put("full", not Opt.v["full"])
		Opt.write()
		Opt.screen(get_window())
		return
	if story_video != null:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_finish_movie(true)
		return
	if menu.input(event):
		return
	if pause.open == "craft" and event is InputEventKey and event.pressed and pause.Bench.Own.key(self, event):      # имя и отмена на холсте
		return
	if live and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		Pix.Hero3D.toggle(Pix._texs, Pix._grips)
		Pix.forget_quick()
		for n in Pix.Hero3D.ICONS:
			Pix._fines.erase(n + "#0")
		Pix.Props.forget([Pix._texs, Pix._fines, load("res://house_art.gd")._texs])
		Pix.forget_quick()
		return
	if live and mode=="play" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_9 and not Yard.building and Talk.on==null:      # в разговоре цифры выбирают ответ
			arsenal.cycle(self,0,event.keycode-KEY_1+1)
	if live and mode=="lair" and pause.open=="" and Yard.building and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		wheel=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
	if live and mode=="play" and pause.open=="" and event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and hero.trade==null:
			if Yard.building:
				wheel=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			elif Talk.on!=null:
				Talk.turn(self,1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			else:
				arsenal.cycle(self,1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_left_double_pending = event.pressed and event.double_click
	if pause.open == "craft" and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		pause.Bench.wheel = 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
	if pause.open == "box" and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		pause.Coffer.wheel = 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
	if pause.open == "inv" and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			pause.scroll_inventory(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1, event.position)
	if mode == "title":
		if time < _title_input_after:
			return
		if event is InputEventMouseMotion:
			var hover := title_screen.menu_item_at(event.position, time)
			if hover >= 0:
				title_screen.focused_item = hover
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var item := title_screen.menu_item_at(event.position, time)
			if item >= 0:
				_activate_title_item(item)
		elif event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_UP:
					title_screen.step_focus(-1)
				KEY_DOWN:
					title_screen.step_focus(1)
				KEY_ENTER, KEY_KP_ENTER:
					if title_screen.title_controls_visible(time):
						_activate_title_item(title_screen.focused_item)
		return
	if mode == "name":
		_name_menu_input(event)
		return
	if mode == "diff":
		_difficulty_menu_input(event)


func _difficulty_back() -> void:
	title_screen.show_difficulty(false, time)
	title_screen.focus_name(TitleScreen.NamePart.FIELD, time)
	mode = "name"


func _difficulty_menu_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		match title_screen.difficulty_part_at(event.position, time):
			TitleScreen.DifficultyPart.PICKPOCKET:
				difficulty = "pickpocket"
			TitleScreen.DifficultyPart.SHADOW:
				difficulty = "shadow"
			TitleScreen.DifficultyPart.START:
				_diff_input(0 if difficulty == "pickpocket" else 1)
			TitleScreen.DifficultyPart.BACK:
				_difficulty_back()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	match key.keycode:
		KEY_ESCAPE:
			_difficulty_back()
		KEY_1, KEY_KP_1:
			difficulty = "pickpocket"
		KEY_2, KEY_KP_2:
			difficulty = "shadow"
		KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT:
			difficulty = "shadow" if difficulty == "pickpocket" else "pickpocket"
		KEY_ENTER, KEY_KP_ENTER:
			if title_screen.difficulty_controls_visible(time):
				_diff_input(0 if difficulty == "pickpocket" else 1)


func _settings_back() -> void:
	title_screen.close_settings(time)
	title_screen.focused_item = TitleScreen.Action.SETTINGS
	mode = "title"


func _name_back() -> void:
	menu.unpick()
	title_screen.focused_item = TitleScreen.Action.PLAY
	mode = "title"


func _attempt_name() -> void:
	if not title_screen.name_controls_after_difficulty(time):
		return
	if name_buf.strip_edges().is_empty():
		title_screen.name_warning = true
		title_screen.focus_name(TitleScreen.NamePart.FIELD, time)
	else:
		_name_input("\n")


func _name_menu_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		match title_screen.name_part_at(event.position, time):
			TitleScreen.NamePart.FIELD:
				title_screen.focus_name(TitleScreen.NamePart.FIELD, time)
			TitleScreen.NamePart.NEXT:
				_attempt_name()
			TitleScreen.NamePart.BACK:
				_name_back()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	match key.keycode:
		KEY_ESCAPE:
			_name_back()
		KEY_UP, KEY_LEFT:
			title_screen.step_name_focus(-1, not name_buf.strip_edges().is_empty(), time)
		KEY_DOWN, KEY_RIGHT:
			title_screen.step_name_focus(1, not name_buf.strip_edges().is_empty(), time)
		KEY_ENTER, KEY_KP_ENTER:
			if title_screen.name_focus == TitleScreen.NamePart.BACK:
				_name_back()
			else:
				_attempt_name()
		_:
			if title_screen.name_focus != TitleScreen.NamePart.FIELD:
				return
			var before := name_buf
			if key.keycode == KEY_BACKSPACE:
				_name_input("\b")
			elif key.unicode > 0:
				_name_input(String.chr(key.unicode))
			if name_buf != before:
				title_screen.caret_started = time
				if not name_buf.strip_edges().is_empty():
					title_screen.name_warning = false


func _name_input(ch: String) -> void:
	if ch == "\b":
		name_buf = name_buf.substr(0, maxi(0, name_buf.length() - 1))
	elif ch == "\n":
		var nm := name_buf.strip_edges()
		if nm == "":
			return
		name_buf = nm
		title_screen.show_difficulty(true, time)
		mode = "diff"
	elif name_buf.length() < NAME_MAX and (ch == " " or ch == "-" or ch.to_upper() != ch.to_lower()):
		name_buf += ch


# выбор сложности после имени: 1 или 2, Enter — выбранная
func _diff_input(k: int) -> void:
	difficulty = ["pickpocket", "shadow"][clampi(k, 0, 1)]
	var nm := name_buf.strip_edges()
	if hero_name.strip_edges() != "":
		menu.begin(nm, k)      # была другая игра: она уходит в копию, город собирается заново
		return
	_enter_lair()
	# новая игра начинается у своей двери, а не посреди чужого Базара
	first_out = true
	dest = "home"
	hero_name = nm
	_save()
	_story_play("prologue")


# ---------- письма в районах ----------

# важная бумага не пропадает: поймали или вышел из игры, а она всё равно дома
func _keep_letters() -> void:
	if hero == null or foreign:
		return
	for lt in hero.letters:
		if not (lt in story["letters"]):
			story["letters"].append(lt)
	hero.letters = []


func _story_kept() -> Dictionary:
	var out := story.duplicate(true)
	for lt in hero.letters if hero != null else []:
		if not (lt in out["letters"]):
			out["letters"].append(lt)
	return out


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
			_sfx("whistle", friend["go"], 0.0)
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

func _bot_goto(goal: Vector2, speed_sneak: bool = false, tolerance := 30.0) -> bool:
	var h := hero
	if h.pos.distance_to(goal) < tolerance:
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
			if h.pick != null:
				inp["move"] = Vector2.ZERO
				if absf(h.pick["pos"] - h.pick["zone"]) < 0.035:
					inp["interact"] = true
				return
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
			if _bot_goto(Vector2(12.0, 10.6) * TS, true, 12.0):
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
			if _bot_goto(Vector2(9.0, 10.0) * TS, true, 12.0):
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


func _crack_pocket() -> void:
	while hero.pick != null and hero.pick.has("who"):
		hero.pick["pos"] = hero.pick["zone"]
		inp["interact"] = true
		_update_pick(0.0)
		inp["interact"] = false


func _run_scenarios() -> void:
	bounty.on = false
	Prowl.off = true
	Fest.off = true
	Works.off = true
	Guild.off = true
	Bosses.off = true
	var out := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			# одна проверка из tools: --scn --only=school_test
			print("ONLY ", load("res://tools/%s.gd" % a.substr(7)).run(self))
			get_tree().quit()
			return
	# 1. карманная кража со спины
	enemies = []
	var a := _enemy("guard", 30.0, 24.2, [Vector2(30, 24.2)], 0.0)
	_reset_actor(Vector2(28.8, 24.2))
	var tg := _interact_target()
	out.append("1 pickpocket target=%s" % str(tg.get("type", "none")))
	_interact()
	_step(0.1)
	_crack_pocket()
	_step(0.3)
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
	Talents.points = 0
	var poor := _buy("hp")
	Talents.points = 2
	bank = 200
	var b1 := _buy("quiet")
	var b2 := _buy("hp")
	_new_run()
	var ok_buy: bool = (not poor) and b1 and b2 and bank == 200 and Talents.points == 0 and hero.max_hp == 6 and hero.hp == 6 and is_equal_approx(_quiet_k(), 0.8) and mode == "play"
	out.append("8 buy poor=%s quiet=%s hp=%s bank=%d max_hp=%d quiet_k=%.2f ok=%s" % [str(poor), str(b1), str(b2), bank, hero.max_hp, _quiet_k(), str(ok_buy)])
	_save()
	bank = 0
	runs = 0
	up = {}
	_load_save()
	var ok_save: bool = bank == 200 and runs == 1 and _up("quiet") == 1 and _up("hp") == 1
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
	var purse_ok: bool = hero.coins == 0 and bank == 100 and _means() == 100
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
	hero.coins = 300
	var tgt := _interact_target()
	_interact()
	var opened: bool = tgt.get("type", "") == "trade" and hero.trade != null
	var si: int = (ws["goods"] as Array).find("sabre")
	hero.trade["sel"] = si
	var p0 := _good_price(ws, si)
	var hg := _haggle(wm, si, 0.0)
	var p1 := _good_price(ws, si)
	var bought := _trade_buy()
	var ok_trade: bool = opened and hg and p1 < p0 and bought and hero.weapon != null and hero.weapon["id"] == "sabre" and hero.coins == 300 - p1 and not ("sabre" in ws["goods"])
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
	# краденое у прилавка не берут, дома без лавки оно ждёт, со своей лавкой ложится на её склад
	daytime = true
	_new_run()
	var sk := _trader("Оружейник Карим")
	var km: Enemy = sk["m"]
	enemies = [km]
	_reset_actor((sk["pos"] + Vector2(0, 46)) / TS, false)
	hero.coins = 0
	_apply_good("lagan", true, km)
	var to_bag: bool = hero.bag.size() == 1 and hero.bag[0]["id"] == "lagan" and hero.coins == 0
	_open_trade(sk)
	var only_buy: bool = hero.trade != null and hero.trade["tab"] == "buy"
	sk["goods"] = []
	_update_trade()
	var shut_s: bool = hero.trade == null and _interact_target().get("type", "") != "trade"
	Yard.fresh()
	var bank_b := bank
	hero.carry = null
	hero.bag = [{"id": "lagan", "from": ""}]
	hero.coins = 0
	_escape()
	var waits_s: bool = bank == bank_b and Yard.Market.wait.size() == 1
	var lot_s := _plot(["counter"])
	Yard.Market.flush(self)
	var ok_sell: bool = to_bag and only_buy and shut_s and waits_s and Yard.Market.wait.is_empty() and lot_s["shop"]["goods"].size() == 1
	Yard.fresh()
	out.append("11 sell to_bag=%s only_buy=%s shut=%s waits=%s ok=%s" % [str(to_bag), str(only_buy), str(shut_s), str(waits_s), str(ok_sell)])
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
	var sc_target := _scribe_blade() == "blade_sabre"
	_scribe()
	var paid: bool = bank == 110 and int(blades_own["blade_sabre"]["days"]) == 2 and not _blade_known("blade_sabre")
	_new_run()
	hero.coins = 5
	_escape()
	var day1: bool = int(blades_own["blade_sabre"]["days"]) == 1 and bank == 115
	_enter_lair()
	_scribe()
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
	Needs.restore(null)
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
	# Стол расходует одну порцию, деньги остаются в тайнике.
	hunger = 10.0
	_enter_lair()
	var bk := bank
	hero.inv.clear()
	var no_meal := not _lair_meal() and hunger==10 and bank==bk
	pause.store_food(self,"plov",false)
	_lair_meal()
	var meal: bool = no_meal and hunger==70.0 and bank==bk and hero.inv.is_empty()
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
	_sleep()
	var slept_evening: bool = is_equal_approx(clock, NIGHT_START) and day_n == d0 and hunger == 60.0 and int(blades_own["blade_star"]["days"]) == 2
	_sleep()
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
	# 14. свой дом на участке: мебель покупается или крадётся и ставится, каждая вещь даёт пользу
	daytime = false
	start_district = 0
	furn_stock = {}
	Yard.fresh()
	Yard.Burrow.ready = true
	Yard.Burrow.halls = true      # обстановку здесь ставит сама проверка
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
	# мебель на своём участке: каждая вещь даёт пользу, казан из запаса ставится даром
	var lot14 := _plot([])
	var free14: Dictionary = Yard.bill(self, [["kazan", Vector2i(3, 3), false]])
	var placed_free14: bool = free14.is_empty() and Yard._use_stock(self, "kazan") and int(furn_stock["kazan"]) == 0 and int(hot_stock.get("kazan", 0)) == 0
	var paid14: bool = Yard.bill(self, [["dastarkhan", Vector2i(3, 3), false]]) == {"coins": 60}
	lot14 = _plot(["kovyor", "dastarkhan", "tahta", "sunduk", "sunduk", "sunduk"])
	var bought_f: bool = paid14 and _has_furn("dastarkhan") and _has_furn("kovyor") and lot14["blocks"].size() == 6
	var cap_ok14: bool = _bank_cap() == BANK_BASE + BANK_MORE * 3
	# сон на тахте: почти без голода, выспался — дышится легче
	hunger = 80.0
	clock = 300.0
	_sleep()
	var slept14: bool = hunger == 75.0 and rested
	_new_run()
	var effects14: bool = hero.max_hp == 5 + _up("hp") + 1 and hero.fresh and hero.snack == 1 and not rested
	_reset_actor(Vector2(30.0, 30.0), false)
	hero.snack = 1
	hunger = 10.0
	_step(0.2)
	var snack_ok14: bool = hero.snack == 0 and hunger > 45.0
	# тайник переполнен: лишнее не влезает
	_plot([])
	bank = BANK_BASE - 10
	hero.coins = 50
	_escape()
	var capped14: bool = bank == BANK_BASE and bank_overflow == 40
	# прежнее большое логово: сохранение переезжает в запас участка и только один раз
	furn_stock = {}
	hot_stock = {}
	Yard.fresh()
	var old14 := {"runs": 3, "rooms": ["living", "kitchen", "trophy", "garden", "pen"], "placed": {"living:0": "kovyor", "trophy:0": "sunduk", "bedroom:0": "tahta"}, "hot_slots": ["living:0"],
		"decor": [{"id": "divan", "x": 700, "y": 600}], "beds": [{"crop": "qovun", "grow": 1, "dry": 0, "watered": 2, "rot": false}], "bank": 70, "sling_start": true}
	_save()
	var whole14: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	whole14.erase("moved")
	whole14.merge(old14, true)
	var read14 := _apply_save(whole14)
	var c14: Dictionary = Yard.crates
	var h_saved14: bool = read14 and bank == 70 and furn_stock == {"kovyor": 1, "sunduk": 1} and hot_stock == {"kovyor": 1} and Yard.gift and pantry.size() == 1 \
		and [c14.get("anvil"), c14.get("horn"), c14.get("tandir"), c14.get("trough"), c14.get("trophy"), c14.get("bed"), c14.get("divan")] == [1, 1, 1, 1, 4, 3, 1]
	_save()
	_load_save()
	h_saved14 = h_saved14 and Yard.crates.get("anvil") == 1 and Yard.crates.get("bed") == 3 and furn_stock.get("sunduk") == 1 and pantry.size() == 1
	pantry = []
	hot_stock = {}
	var ok_home: bool = stole_k14 and stocked14 and placed_free14 and bought_f and cap_ok14 and slept14 and effects14 and snack_ok14 and capped14 and h_saved14
	out.append("14 home stole=%s stocked=%s placed=%s bought=%s cap=%s sleep=%s effects=%s snack=%s overflow=%s moved=%s ok=%s" % [str(stole_k14), str(stocked14), str(placed_free14), str(bought_f), str(cap_ok14), str(slept14), str(effects14), str(snack_ok14), str(capped14), str(h_saved14), str(ok_home)])
	furn_stock = {}
	Yard.fresh()
	rested = false
	bank_overflow = 0
	hunger = 100.0
	# 15. одежда: чапан (лечь и спрятаться, рукава при краже), тюбетейка (своя в толпе), форма стражника (посты и опознание)
	daytime = false
	start_district = 0
	clothes_own = []
	worn = {"body": "", "head": ""}
	bank = 200
	_enter_lair()
	_cloth_activate("chapan")
	var chapan_bought: bool = "chapan" in clothes_own and _wearing("chapan") and bank == 150
	_new_run()
	enemies = []
	_reset_actor(Vector2(34.0, 24.4), false)
	var gl15 := _enemy("guard", 38.4, 24.4, [Vector2(38.4, 24.4)], PI)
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
	dead15.searched = true      # первое нажатие обыскивает, второе снимает форму (bodies.gd)
	var tgs := _interact_target()
	_interact()
	var dressed: bool = tgs.get("type", "") == "strip" and _wearing("uniform") and _hero_style() == "as_guard"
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
	furn_stock = {"kovyor": 1}
	hot_stock = {"kovyor": 1}
	bank = 1000
	_enter_lair()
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
	var stashed: bool = full16 and int(stash["coins"]) == 100 and bank == 900 and worn["body"] == "" and _stash_has("blade", "blade_sabre")
	_new_run()
	var no_sabre: bool = not ("blade_sabre" in hero.blades) and "blade_pchak" in hero.blades and not _wearing("uniform")
	# обыск: спросят про деньги (900 > 600), пчак и краденый ковёр, но не про саблю и форму под полом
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
	var passed16: bool = inspect == null and jail == null and furn_stock["kovyor"] == 1 and bank == 900
	# второй обыск: два провала — зиндан
	blades_own["blade_pchak"] = {"read": true, "days": 0}
	_start_inspect()
	_answer_inspect(2, 0.99)
	_answer_inspect(2, 0.99)
	var jailed: bool = jail != null and inspect == null and int(jail["days"]) == 2 and bank == 450
	# день в зиндане: срок меньше, из тайника тащат десятую часть
	clock = 300.0
	_jail_act(0)
	var day_ok: bool = jail != null and int(jail["days"]) == 1 and bank == 405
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
	var robbed: bool = jail != null and jail["robbed"] and bank == 0 and furn_stock.is_empty() and blades_own.has("blade_sabre") and not blades_own.has("blade_pchak") and "uniform" in clothes_own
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
	furn_stock = {}
	hot_stock = {}
	# 17. огород: посадить, поливать каждый день, собрать; без полива не растёт; запасы портятся; еда из запасов
	var lot17 := _plot(["bed", "bed", "bed"])
	var bk17: Array = lot17["blocks"].keys()
	var b17 := func(n: int) -> Dictionary: return Stead.bed(lot17, bk17[n])
	pantry = []
	day_n = 10
	garden_day = 10
	season_force = 1
	Farm.restore(null)
	Farm.luck = 0.99      # урожай без звёздочки: сытость считается ровно
	bank = 200
	hunger = 40.0
	_enter_lair()
	seed_pick = "sabzi"
	var planted := _bed_act(b17.call(0))
	seed_pick = "qovun"
	_bed_act(b17.call(1))
	var seeds_paid: bool = bank == 200 - 3 - 6
	# два дня поливаем сабзи, дыню бросили
	for k in 2:
		_bed_act(b17.call(0))
		day_n += 1
		_garden_sync()
	day_n += 1
	_garden_sync()
	var ripe17: bool = _bed_state(b17.call(0)) == "ripe"
	var rot17: bool = _bed_state(b17.call(1)) == "grow" and int(b17.call(1)["grow"]) == 0      # без воды стоит
	b17.call(1)["rot"] = true
	_bed_act(b17.call(0))
	var harvested: bool = pantry.size() == 1 and _bed_state(b17.call(0)) == "empty"
	_bed_act(b17.call(1))
	var cleared: bool = _bed_state(b17.call(1)) == "empty"
	var ate := _eat_pantry()
	var fed17: bool = ate and hunger == 65.0 and pantry.is_empty()
	# запасы портятся
	pantry = [{"id": "piyoz", "day": day_n}]
	Cellar.upto = day_n
	day_n += 20
	Cellar.sync(self)
	var spoiled17: bool = pantry.is_empty()
	season_force = -1
	Farm.luck = -1.0
	lot17["beds"][bk17[2]] = {"crop": "piyoz", "grow": 1, "dry": 0, "watered": day_n, "rot": false}
	_save()
	Yard.fresh()
	_load_save()
	var g_saved: bool = Stead.beds(self).size() == 3 and Stead.beds(self).any(func(b): return b["crop"] == "piyoz")
	var ok_garden: bool = planted and seeds_paid and ripe17 and rot17 and harvested and cleared and fed17 and spoiled17 and g_saved
	out.append("17 garden planted=%s paid=%s ripe=%s dry_waits=%s harvest=%s ate=%s spoiled=%s saved=%s ok=%s" % [str(planted), str(seeds_paid), str(ripe17), str(rot17), str(harvested), str(fed17), str(spoiled17), str(g_saved), str(ok_garden)])
	Yard.fresh()
	pantry = []
	hunger = 100.0
	# 18. загон: увести животное, привести в логово, скрыть примету, продать; стража ищет по приметам
	daytime = false
	start_district = 0
	Yard.fresh()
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
	# пёс идёт следом за чистым вором: от грязного он то и дело отбегает (wash.gd)
	Wash.last = day_n
	hero.pets[0].erase("balk")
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
	_plot(["trough"])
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
	_plot(["trough", "counter"])
	_pen_sell(2)
	var caught18: bool = bank == b18 and heat == 2 and pen.size() == 2
	_pen_sell(1)
	var sold18: bool = bank == b18 and int(Yard.lots[0]["shop"]["till"]) == 15 and pen.size() == 1
	_save()
	pen = []
	_load_save()
	var saved18: bool = pen.size() == 1 and pen[0]["kind"] == "dog"
	var ok_pen: bool = took18 and follows18 and penned18 and cap18 and asks18 and jailed18 and cover18 and no_q18 and dogk18 and back18 and caught18 and sold18 and saved18
	out.append("18 pen took=%s follows=%s penned=%s cap=%s guard_asks=%s jailed=%s cover=%s hidden_safe=%s dog=%s mark_back=%s owner_knows=%s sold=%s saved=%s ok=%s" % [str(took18), str(follows18), str(penned18), str(cap18), str(asks18), str(jailed18), str(cover18), str(no_q18), str(dogk18), str(back18), str(caught18), str(sold18), str(saved18), str(ok_pen)])
	Yard.fresh()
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
	_step(0.1)
	var mid20: bool = hero.pick != null and hero.coins == 0
	_crack_pocket()
	_step(0.3)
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
	_step(0.1)
	_crack_pocket()
	_step(0.3)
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
		for w22: AudioStreamOggVorbis in Sfx.takes(nm22):
			var loop_ok: bool = w22.loop == (nm22.begins_with("amb_") or nm22.begins_with("lp_"))
			if w22.get_length() < 0.03 or not loop_ok:
				bad22.append(nm22)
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
	var heard22: bool = sfx_log.keys().any(func(k): return k.begins_with("step_")) and sfx_log.get("coin", 0) > 0 and sfx_log.get("shout", 0) > 0 and sfx_log.get("bell", 0) > 0 and bell_flash > 0.0
	var ok_sfx: bool = bad22.is_empty() and heard22 and coins_fx
	out.append("22 sound sounds=%d bad=%s gen_ms=%d heard=%s log=%s particles=%s ok=%s" % [Sfx.NAMES.size(), str(bad22), gen_ms, str(heard22), str(sfx_log), str(coins_fx), str(ok_sfx)])
	mode = "play"
	# 23. баланс животных: украденное не возвращается на базар, верблюд не лезет в люк, животные идут за вором в Регистан
	daytime = false
	start_district = 0
	_plot(["trough"])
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
	Yard.fresh()
	var ok_bal: bool = nodog23 and camel23 and follow23
	out.append("23 balance stolen_gone=%s camel_no_hatch=%s pets_cross=%s ok=%s" % [str(nodog23), str(camel23), str(follow23), str(ok_bal)])
	mode = "play"
	# 24. до каждой добычи, сундука, люка и ворот в каждом районе можно дойти от старта
	var unreach := []
	for di in Lvl.DISTRICTS.size():      # новые места проверяет tools/city_test.gd прямо в городе
		start_district = di
		daytime = false
		_new_run()
		if lvl.key == "school":                    # над ямой бегут по стене, это проверяет урок (44)
			for t24 in parkour.tiles:
				lvl.astar.set_point_solid(t24, false)
		var from24: Vector2 = lvl.start_pos * TS
		var goals24 := [{"label": "ворота", "pos": lvl.gate_pos + Vector2(0, 20)}]
		for p in props:
			if p["kind"] in ["loot", "chest", "keychest", "hatch", "animal", "snack", "heart", "furn", "keyscroll", "trade", "hide", "treat", "npc"]:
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
	# 26. сюжет: имя, пролог, сцены по ходу забегов, записки, друг-сирота, свой человек во дворце, дворец открыт
	jail = null          # случайная игра могла кончиться зинданом: в тюрьме сцен дома нет
	inspect = null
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
	var order26: bool = seen26 == ["fence_intro", "friend"] and bool(story["friend"])
	daytime = false
	start_district = 0
	dest = "bazaar"
	scn_no_friend = true
	_new_run()
	var gone26 := true      # старых записок в городе больше нет
	for p in props:
		if p["kind"] == "letter":
			gone26 = false
	# кухарка и ключи открывают дворец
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
	var saved26: bool = hero_name == saved_name and "maid" in story["seen"]
	var ok26: bool = named26 and order26 and gone26 and maid26 and pal26 and lured26 and saved26
	out.append("26 story named=%s order=%s no_notes=%s maid=%s palace=%s friend_lures=%s saved=%s ok=%s" % [str(named26), str(order26), str(gone26), str(maid26), str(pal26), str(lured26), str(saved26), str(ok26)])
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
	bank = 600
	kits_own = ["sling"]
	kit = "sling"
	var buy28: bool = _arms_act(1) and _arms_act(2) and bank == 240 and kits_own == ["sling", "knife", "sabre"] and kit == "sabre"
	_arms_act(0)
	var free28: bool = kit == "sling" and bank == 240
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
	_reset_actor(Vector2(27.4, 23.4), false)
	var gw28 := _enemy("guard", 31.8, 24.0, [Vector2(31.8, 24.0)], PI / 2.0)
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
	hero.last_kit = kit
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
	kits_own = ["knife", "sling"]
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
	story["seen"] = ["fence_intro"]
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
	for p30 in props:
		if p30["kind"] == "keychest" and p30["label"] == "Тайник Зулмат-бека":
			goal30 = true
	var night30: bool = lvl.key == "shahizinda" and not _is_day() and mer30 == 2 and awake30 and pil30 == 2 and goal30 and traps.size() == 8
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
	# 31. дворец эмира и одна концовка: открывается сценой «palace»; перстень со спины и удар исподтишка ведут к одному и тому же;
	# после финала Зулмат-бека нет
	story = {"seen": [], "letters": [], "fence": "spare", "friend": false, "keys": true, "ending": ""}
	hero_name = "Тимур"
	var closed31: bool = not ("palace" in _dests())
	story["seen"] = ["prologue", "fence_intro", "friend", "maid", "palace"]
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
	var rob31: bool = hero.key and pending_ending == "road" and story["ending"] == "" and z31.gone
	var old_god := god
	god = false
	hero.inv_t = 0.0
	_hurt_hero(100, hero.pos + Vector2.RIGHT)
	god = old_god
	var saved31 = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	rob31 = rob31 and mode == "dead" and saved31["story"]["ending"] == ""
	jail = null      # приговор записывается уже в миг ареста, а сценарию дальше нужен свободный вор
	_new_run()
	rob31 = rob31 and pending_ending == ""
	_ring_taken()
	hero.pos = lvl.gate_pos + Vector2(0, 30)
	enemies = []
	_interact()
	var win31: bool = story["ending"] == "road" and mode == "win" and win_info.get("district", "") == "palace"
	mode = "play"
	_enter_lair()
	var end31: bool = scene != null and scene["id"] == "end_road" and str(scene["lines"]).contains("Не ищи меня")
	_scene_skip()
	# второй путь: удар исподтишка
	story["ending"] = ""
	story["seen"].erase("end_road")
	_new_run()
	for e31: Enemy in enemies:
		if e31.boss == "zulmat":
			z31 = e31
	_kill_enemy(z31, true)
	var kill31: bool = hero.key and story["ending"] == "" and pending_ending == "road"
	_win()
	kill31 = kill31 and story["ending"] == "road"
	mode = "play"
	_enter_lair()
	var end31b: bool = scene != null and scene["id"] == "end_road" and str(scene["lines"]).contains("Не ищи меня")
	_scene_skip()
	_new_run()
	var gone31 := true
	for e31: Enemy in enemies:
		if e31.boss == "zulmat":
			gone31 = false
	start_district = 0
	mode = "play"
	var ok31: bool = closed31 and open31 and boss31 and rob31 and win31 and end31 and kill31 and end31b and gone31
	out.append("31 palace dests=%s/%s boss=%s rob=%s win=%s end=%s kill=%s end_kill=%s post_game=%s ok=%s" % [str(closed31), str(open31), str(boss31), str(rob31), str(win31), str(end31), str(kill31), str(end31b), str(gone31), str(ok31)])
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
	var block32: bool = sh32.hp == 15
	sh32.face = 0.0
	_hurt_enemy(sh32, 1, Vector2(1, 0), 0.0)
	var back32: bool = sh32.hp == 14
	sh32.face = PI
	sh32.stun = 0.0
	sh32.state = "patrol"
	hero.pos = sh32.pos + Vector2(-60, 0)
	hero.kick_cd = 0.0
	_kick(sh32.pos)
	var broke32: bool = sh32.brk_t > 0.0 and sh32.stun > 0.0
	_hurt_enemy(sh32, 1, Vector2(1, 0), 0.0)
	var kicked32: bool = broke32 and sh32.hp == 13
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
	mode = "title"
	lair33 = lair33 and _music_want() == "mus_title" and Mus.get_stream("mus_title").loop and Mus.get_stream("mus_title").get_length() > 60.0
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
	scene = {"id": "end_road"}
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
	den.pos = den.START + Vector2(-90, 0)
	tutor.update(self, 0.05)
	seq.append(tutor.current(self))
	den.used = true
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
	var want37 := ["walk", "use", "door", "sneak", "steal", "fight", "goal"]
	out.append("37 tutor steps=%s done=%s remembered=%s" % [str(seq == want37), str(tutor.done), str(kept37.done)])
	tutor.enabled = false
	mode = "play"
	# 34b. логово без меню: вор ходит, комната покупается у двери, вещь действует по E
	_enter_lair()
	scene = null
	jail = null
	inspect = null
	var walk34b := true
	inp["move"] = Vector2.LEFT
	inp["interact"] = false
	inp["steal2"] = false
	for k34b in 120:
		den.update(self, 0.05)
	walk34b = den.pos.x < den.START.x and den.FLOOR.has_point(den.pos)
	inp["move"] = Vector2.ZERO
	var kinds34: Array = den.objects(self).map(func(o): return o["kind"])
	var small34: bool = kinds34.slice(0, 4) == ["exit", "rug", "trunk", "lessons"] and kinds34.filter(func(k): return k != "room").size() == 4 + Stead.objects(self, Yard.Burrow.lot).size()
	bank = 90
	stash = {"coins": 0, "items": []}
	for o34: Dictionary in den.objects(self):
		if o34["kind"] == "rug":
			den.use(self, o34)
	var rug34: bool = stash["coins"] == 50 and bank == 40
	# обратно на улицу тем же туннелем
	for o34: Dictionary in den.objects(self):
		if o34["kind"] == "exit":
			den.use(self, o34)
	var still34: bool = mode == "lair"
	for k34b in 20:
		if mode == "lair":
			den.update(self, 0.05)
	out.append("34b lair walk=%s small=%s rug=%s tunnel=%s" % [str(walk34b), str(small34), str(rug34), str(still34 and mode == "play")])
	stash = {"coins": 0, "items": []}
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
	want.x = clampf(want.x, 0.0, lvl.W * TS - 1280.0)
	want.y = clampf(want.y, 0.0, lvl.H * TS - 720.0)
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
	out.append("42 evasion ok=%s"%str(preload("res://tools/evasion_test.gd").run(self)))
	out.append("43 gear ok=%s"%str(preload("res://tools/gear_test.gd").run(self)))
	out.append("40 footwork ok=%s"%str(preload("res://tools/footwork_test.gd").run(self)))
	out.append("39 duel ok=%s"%str(preload("res://tools/duel_test.gd").run(self)))
	out.append("38 workshop ok=%s"%str(preload("res://tools/workshop_test.gd").run(self)))
	out.append("36 atmosphere ok=%s" % str(preload("res://tools/atmosphere_test.gd").run(self)))
	var lessons: Array = preload("res://tools/school_test.gd").run(self)
	out.append("44 school ok=%s %s" % [str(lessons[0]), lessons[1]])
	var pretty: Array = preload("res://tools/graphics_test.gd").run(self)
	out.append("41 graphics ok=%s %s" % [str(pretty.is_empty()), ",".join(pretty)])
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
