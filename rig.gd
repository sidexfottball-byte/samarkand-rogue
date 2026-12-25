extends RefCounted
# Разборная модель человека: тело собирается из частей, поэтому есть три вида
# (down = спереди, up = сзади, right = сбоку, влево зеркалится) и много поз.
# Рисуем на холсте 19x28, потом кладём на широкий холст 29x28 (лёжа тело шире).
# Худоба: lw (ширина ноги), hr/hry (радиусы головы), sw (ширина торса сбоку).
#
# Анимации: idle(2), walk(4), run(4), sneak(4), steal(4), stab(4), pick(4), alert(3), die(3)
# Руки в позах: [вперёд, высота от плеч, в сторону] для ближней и дальней руки.

const W := 19
const H := 28
const G := 26       # линия земли: носок сапога
const CW := 29
const CY := 8       # центр головы
const TOP := 14     # верх туловища
const WHITE := Color("f4efe6")
const STEEL := Color("d4dde8")
const STEEL2 := Color("8a98ab")
const GOLD := Color("f2c230")
const LEATHER := Color("7a4a2a")

const STYLES := {
	"hero": {
		"robe": Color("3b3f6b"), "robe2": Color("272a50"), "trim": Color("f2c230"), "sash": Color("c0392b"), "sash2": Color("8a2418"), "buckle": Color("fff0a0"),
		"shirt": Color("e8dcc0"), "shirt2": Color("bfae8c"), "sleeve": Color("e8dcc0"), "sleeve2": Color("bfae8c"),
		"skin": Color("dca77a"), "skin2": Color("b87f55"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2b1a12"), "hair2": Color("5a3a28"), "hat": "hair",
		"scarf": Color("20a6a6"), "scarf2": Color("157680"),
		"pants": Color("3a3a44"), "pants2": Color("26262e"), "boots": Color("5a3418"), "boots2": Color("3a2010"),
		"skirt": false, "mustache": false, "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": true, "tw": 3,
	},
	# вор в одежде (одежда в логове, «Дом»): длинный чапан до пят и/или тюбетейка махалли
	"hero_chapan": {
		"robe": Color("2a5a6a"), "robe2": Color("1a3a48"), "trim": Color("e0b040"), "sash": Color("c0392b"), "sash2": Color("8a2418"), "buckle": Color("fff0a0"),
		"shirt": Color("e8dcc0"), "shirt2": Color("bfae8c"), "sleeve": Color("2a5a6a"), "sleeve2": Color("1a3a48"),
		"skin": Color("dca77a"), "skin2": Color("b87f55"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2b1a12"), "hair2": Color("5a3a28"), "hat": "hair",
		"scarf": Color("20a6a6"), "scarf2": Color("157680"),
		"pants": Color("3a3a44"), "pants2": Color("26262e"), "boots": Color("5a3418"), "boots2": Color("3a2010"),
		"skirt": true, "mustache": false, "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	"hero_doppi": {
		"robe": Color("3b3f6b"), "robe2": Color("272a50"), "trim": Color("f2c230"), "sash": Color("c0392b"), "sash2": Color("8a2418"), "buckle": Color("fff0a0"),
		"shirt": Color("e8dcc0"), "shirt2": Color("bfae8c"), "sleeve": Color("e8dcc0"), "sleeve2": Color("bfae8c"),
		"skin": Color("dca77a"), "skin2": Color("b87f55"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2b1a12"), "hair2": Color("5a3a28"), "hat": "doppi", "hatc": Color("1b1420"), "hatc2": Color("3a3048"), "gem": Color("f4efe6"),
		"scarf": Color("20a6a6"), "scarf2": Color("157680"),
		"pants": Color("3a3a44"), "pants2": Color("26262e"), "boots": Color("5a3418"), "boots2": Color("3a2010"),
		"skirt": false, "mustache": false, "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": true, "tw": 3,
	},
	"hero_chapan_doppi": {
		"robe": Color("2a5a6a"), "robe2": Color("1a3a48"), "trim": Color("e0b040"), "sash": Color("c0392b"), "sash2": Color("8a2418"), "buckle": Color("fff0a0"),
		"shirt": Color("e8dcc0"), "shirt2": Color("bfae8c"), "sleeve": Color("2a5a6a"), "sleeve2": Color("1a3a48"),
		"skin": Color("dca77a"), "skin2": Color("b87f55"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2b1a12"), "hair2": Color("5a3a28"), "hat": "doppi", "hatc": Color("1b1420"), "hatc2": Color("3a3048"), "gem": Color("f4efe6"),
		"scarf": Color("20a6a6"), "scarf2": Color("157680"),
		"pants": Color("3a3a44"), "pants2": Color("26262e"), "boots": Color("5a3418"), "boots2": Color("3a2010"),
		"skirt": true, "mustache": false, "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	# главный меняла Базара: зелёный шёлковый халат с золотом, огромная чалма с изумрудом
	"changer": {
		"robe": Color("2f7a4a"), "robe2": Color("1f5a34"), "trim": Color("f2c230"), "sash": Color("f2c230"), "sash2": Color("c08a10"), "buckle": Color("fff0a0"),
		"skin": Color("d8a070"), "skin2": Color("b07a50"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "turban", "hatc": Color("f4efe6"), "hatc2": Color("cfc8b8"), "gem": Color("2fd08a"),
		"pants": Color("2a2a3a"), "pants2": Color("1c1c28"), "boots": Color("8a4a1c"), "boots2": Color("5a3010"),
		"skirt": true, "mustache": true, "must": Color("2a1a12"), "lw": 2, "hr": 4, "hry": 5, "sw": 6, "vest": false, "tw": 3,
	},
	# начальник ночной стражи: тёмно-красный халат, чёрные усы, золотая перевязь
	"emir": {
		"robe": Color("f0e8d0"), "robe2": Color("c9bc98"), "trim": Color("e6b422"), "sash": Color("1a1418"), "sash2": Color("0c0a0c"), "buckle": Color("e6b422"),
		"skin": Color("c8906a"), "skin2": Color("a87450"), "mouth": Color("6a3a2a"), "eye": Color("1a0e0a"),
		"hair": Color("120c0a"), "hair2": Color("2a1e18"), "hat": "turban", "hatc": Color("1f6a3a"), "hatc2": Color("144a28"), "gem": Color("1a1418"),
		"pants": Color("5a1a2a"), "pants2": Color("3a1018"), "boots": Color("e6b422"), "boots2": Color("b8860b"),
		"skirt": true, "mustache": true, "must": Color("120c0a"), "lw": 2, "hr": 4, "hry": 5, "sw": 5, "vest": false, "tw": 3,
	},
	# Даниял, отец вора: та же парча, что у эмира, только за десять лет выцвела; чалмы нет
	"father": {
		"robe": Color("b8ab8c"), "robe2": Color("8f8268"), "trim": Color("a8843a"), "sash": Color("3f7f7a"), "sash2": Color("2c5c5a"), "buckle": Color("a8843a"),
		"skin": Color("cf9c74"), "skin2": Color("a87450"), "mouth": Color("8a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("c4beb4"), "hair2": Color("9a948a"), "hat": "hair",
		"pants": Color("4a4238"), "pants2": Color("332d26"), "boots": Color("4a3524"), "boots2": Color("33241a"),
		"skirt": true, "mustache": true, "must": Color("d0cac0"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	"shield": {
		"robe": Color("3a4a6a"), "robe2": Color("2a3650"), "trim": Color("c0c8d0"), "sash": Color("8a2a2a"), "sash2": Color("6a1a1a"), "buckle": Color("e0e6ea"),
		"skin": Color("c08a60"), "skin2": Color("a07048"), "mouth": Color("8a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("1a1210"), "hair2": Color("3a2a20"), "hat": "turban", "hatc": Color("9aa4ae"), "hatc2": Color("6e7880"), "gem": Color("c0392b"),
		"pants": Color("2a2a32"), "pants2": Color("1c1c22"), "boots": Color("2a1a10"), "boots2": Color("1a100a"),
		"skirt": true, "mustache": true, "must": Color("1a1210"), "lw": 2, "hr": 4, "hry": 5, "sw": 5, "vest": false, "tw": 3,
	},
	"captain": {
		"robe": Color("7a1f2a"), "robe2": Color("5a141e"), "trim": Color("f2c230"), "sash": Color("f2c230"), "sash2": Color("c08a10"), "buckle": Color("fff0a0"),
		"skin": Color("c8906a"), "skin2": Color("a87450"), "mouth": Color("8a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("1a1210"), "hair2": Color("3a2a20"), "hat": "turban", "hatc": Color("1d4f8f"), "hatc2": Color("143a6a"), "gem": Color("e6b422"),
		"pants": Color("2a2a3a"), "pants2": Color("1c1c28"), "boots": Color("3a2616"), "boots2": Color("2a1a0e"),
		"skirt": true, "mustache": true, "must": Color("1a1210"), "lw": 2, "hr": 4, "hry": 5, "sw": 5, "vest": false, "tw": 3,
	},
	# разбойник из трущоб: выцветший халат, чёрная чалма, лицо закрыто платком
	"bandit": {
		"robe": Color("5a4636"), "robe2": Color("3c2e24"), "trim": Color("8a6a3a"), "sash": Color("7a2a24"), "sash2": Color("541a18"), "buckle": Color("b8a070"),
		"skin": Color("c08a62"), "skin2": Color("966844"), "mouth": Color("7a3a2a"), "eye": Color("1a0e0a"),
		"hair": Color("1a1210"), "hair2": Color("332420"), "hat": "turban", "hatc": Color("2a2630"), "hatc2": Color("191620"), "gem": Color("8a6a3a"),
		"scarf": Color("7a2a24"), "scarf2": Color("541a18"),
		"pants": Color("38302c"), "pants2": Color("241e1c"), "boots": Color("4a3020"), "boots2": Color("2e1c12"),
		"skirt": false, "mustache": true, "must": Color("1a1210"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": true, "tw": 3,
	},
	"guard": {
		"robe": Color("b8392b"), "robe2": Color("7f2418"), "trim": Color("f2c230"), "sash": Color("f2c230"), "sash2": Color("c08a10"), "buckle": Color("fff0a0"),
		"skin": Color("d39a6c"), "skin2": Color("b07a50"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "turban", "hatc": Color("efe2c0"), "hatc2": Color("c9b88e"), "gem": Color("2ec4d6"),
		"pants": Color("3a2a2a"), "pants2": Color("2a1c1c"), "boots": Color("3a2616"), "boots2": Color("2a1a0e"),
		"skirt": true, "mustache": true, "must": Color("2a1a12"), "lw": 2, "hr": 4, "hry": 5, "sw": 5, "vest": false, "tw": 3,
	},
	# ночной дозорный Регистана: синий халат, белая чалма, седые усы, в руке фонарь
	"watch": {
		"robe": Color("1d4f8f"), "robe2": Color("143a6a"), "trim": Color("f2c230"), "sash": Color("17b0c4"), "sash2": Color("0f7a8a"), "buckle": Color("fff0a0"),
		"skin": Color("d39a6c"), "skin2": Color("b07a50"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("cfc6b4"), "hair2": Color("a89e8a"), "hat": "turban", "hatc": Color("f4efe6"), "hatc2": Color("cfc8b8"), "gem": Color("e6b422"),
		"pants": Color("2a2a3a"), "pants2": Color("1c1c28"), "boots": Color("3a2616"), "boots2": Color("2a1a0e"),
		"skirt": true, "mustache": true, "must": Color("dcd4c4"), "lw": 2, "hr": 4, "hry": 5, "sw": 5, "vest": false, "tw": 3,
	},
	"archer": {
		"robe": Color("4a8a45"), "robe2": Color("2f6a38"), "trim": Color("d9b45a"), "sash": Color("6b4a2b"), "sash2": Color("4a3020"), "buckle": Color("d9b45a"),
		"skin": Color("d39a6c"), "skin2": Color("b07a50"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "hood", "hatc": Color("2f5a2d"), "hatc2": Color("224a28"),
		"pants": Color("4a3a2a"), "pants2": Color("33281c"), "boots": Color("3a2616"), "boots2": Color("2a1a0e"),
		"skirt": false, "mustache": false, "lw": 2, "hr": 4, "hry": 5, "sw": 5, "vest": false, "tw": 3,
	},
	# ---------- горожане дневного базара ----------
	# торговец: зелёный чапан, тюбетейка-доппи с белым узором «калампир»
	"merchant": {
		"robe": Color("2f7a4a"), "robe2": Color("1f5a34"), "trim": Color("f2c230"), "sash": Color("e0b040"), "sash2": Color("a88020"), "buckle": Color("fff0a0"),
		"skin": Color("d39a6c"), "skin2": Color("b07a50"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "doppi", "hatc": Color("1b1420"), "hatc2": Color("3a3048"), "gem": Color("f4efe6"),
		"pants": Color("3a2a2a"), "pants2": Color("2a1c1c"), "boots": Color("3a2616"), "boots2": Color("2a1a0e"),
		"skirt": true, "mustache": true, "must": Color("2a1a12"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	# кузнец: кожаный фартук, белая чалма
	"smith": {
		"robe": Color("5a3a28"), "robe2": Color("3a2416"), "trim": Color("8a5a2e"), "sash": Color("2a1a12"), "sash2": Color("1a100a"), "buckle": Color("aab4c0"),
		"skin": Color("c48a5c"), "skin2": Color("a06a40"), "mouth": Color("8a3a2a"), "eye": Color("2a1a12"),
		"hair": Color("1a100a"), "hair2": Color("3a2416"), "hat": "turban", "hatc": Color("d8c9a0"), "hatc2": Color("b0a07a"), "gem": Color("b8392b"),
		"pants": Color("2a2a30"), "pants2": Color("1c1c22"), "boots": Color("2a1a0e"), "boots2": Color("1a0e06"),
		"skirt": false, "mustache": true, "must": Color("1a100a"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	# ошпаз (повар плова): белый халат, красный пояс, доппи
	"cook": {
		"robe": Color("efe6d4"), "robe2": Color("c9bca0"), "trim": Color("b8392b"), "sash": Color("b8392b"), "sash2": Color("8a2418"), "buckle": Color("fff0a0"),
		"skin": Color("d8a070"), "skin2": Color("b47a4e"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "doppi", "hatc": Color("1b1420"), "hatc2": Color("3a3048"), "gem": Color("f4efe6"),
		"pants": Color("3a3a44"), "pants2": Color("26262e"), "boots": Color("3a2616"), "boots2": Color("2a1a0e"),
		"skirt": true, "mustache": true, "must": Color("2a1a12"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	# аксакал: полосатый лиловый чапан, белая чалма, седые усы
	"elder": {
		"robe": Color("6a5a8a"), "robe2": Color("4a3e66"), "trim": Color("e0b040"), "sash": Color("efe2c0"), "sash2": Color("c9b88e"), "buckle": Color("fff0a0"),
		"skin": Color("c8946a"), "skin2": Color("a87450"), "mouth": Color("8a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("d4ccbc"), "hair2": Color("aaa292"), "hat": "turban", "hatc": Color("f4efe6"), "hatc2": Color("cfc8b8"), "gem": Color("2a8a6a"),
		"pants": Color("2a2a3a"), "pants2": Color("1c1c28"), "boots": Color("3a2616"), "boots2": Color("2a1a0e"),
		"skirt": true, "mustache": true, "must": Color("e8e0d0"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	# торговка: платье из атласа, белый платок
	"trader_w": {
		"robe": Color("c0306a"), "robe2": Color("8a2050"), "trim": Color("f2c230"), "sash": Color("f2c230"), "sash2": Color("c08a10"), "buckle": Color("fff0a0"),
		"skin": Color("dcaa80"), "skin2": Color("b8845a"), "mouth": Color("a04a4a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "hood", "hatc": Color("f4efe6"), "hatc2": Color("cfc8b8"),
		"pants": Color("6a2a4a"), "pants2": Color("4a1a34"), "boots": Color("5a3418"), "boots2": Color("3a2010"),
		"skirt": true, "mustache": false, "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	"citizen": {
		"robe": Color("2d5f9a"), "robe2": Color("1d3f6a"), "trim": Color("efe2c0"), "sash": Color("efe2c0"), "sash2": Color("c9b88e"), "buckle": Color("fff0a0"),
		"skin": Color("d39a6c"), "skin2": Color("b07a50"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "doppi", "hatc": Color("1b1420"), "hatc2": Color("3a3048"), "gem": Color("f4efe6"),
		"pants": Color("3a2a2a"), "pants2": Color("2a1c1c"), "boots": Color("3a2616"), "boots2": Color("2a1a0e"),
		"skirt": true, "mustache": false, "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	"citizen2": {
		"robe": Color("8a5a2e"), "robe2": Color("6a4220"), "trim": Color("e0b040"), "sash": Color("2a8a6a"), "sash2": Color("1a6a4a"), "buckle": Color("fff0a0"),
		"shirt": Color("efe6d4"), "shirt2": Color("c9bca0"), "sleeve": Color("efe6d4"), "sleeve2": Color("c9bca0"),
		"skin": Color("c48a5c"), "skin2": Color("a06a40"), "mouth": Color("8a3a2a"), "eye": Color("2a1a12"),
		"hair": Color("1a100a"), "hair2": Color("3a2416"), "hat": "hair",
		"pants": Color("3a3a44"), "pants2": Color("26262e"), "boots": Color("5a3418"), "boots2": Color("3a2010"),
		"skirt": false, "mustache": true, "must": Color("1a100a"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": true, "tw": 3,
	},
	# странствующий суфий: войлочный колпак, халат из лоскутов
	"dervish": {
		"robe": Color("8c7650"), "robe2": Color("5f4e34"), "trim": Color("c9a24a"), "sash": Color("6a3a2a"), "sash2": Color("4a261c"), "buckle": Color("c9a24a"),
		"skin": Color("b98258"), "skin2": Color("936040"), "mouth": Color("8a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("6e665c"), "hair2": Color("9a9184"), "hat": "kulah", "hatc": Color("cdb68a"), "hatc2": Color("9c8458"), "gem": Color("2f7a5a"),
		"pants": Color("5a4a38"), "pants2": Color("3c3126"), "boots": Color("7a5232"), "boots2": Color("553720"),
		"skirt": true, "mustache": true, "must": Color("8f8678"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	# водонос: бурдюк за спиной
	"saqqo": {
		"robe": Color("5c86a4"), "robe2": Color("3f6078"), "trim": Color("e6dcc0"), "sash": Color("8a5a2e"), "sash2": Color("6a4220"), "buckle": Color("d9b45a"),
		"skin": Color("c08a5c"), "skin2": Color("99683f"), "mouth": Color("8a3a2a"), "eye": Color("2a1a12"),
		"hair": Color("1f140e"), "hair2": Color("3a2418"), "hat": "doppi", "hatc": Color("23405c"), "hatc2": Color("16293c"), "gem": Color("f4efe6"),
		"pants": Color("8a7a60"), "pants2": Color("665842"), "boots": Color("6a4224"), "boots2": Color("482c16"),
		"skirt": false, "mustache": true, "must": Color("1f140e"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
	# дорбоз, канатоходец: алый жилет, жёлтые рукава, бирюзовые шаровары
	"dorboz": {
		"robe": Color("cc3a34"), "robe2": Color("8f2424"), "trim": Color("f6c84a"), "sash": Color("2a8f9a"), "sash2": Color("1c6670"), "buckle": Color("fff0a0"),
		"shirt": Color("f2e2b0"), "shirt2": Color("c9b88e"), "sleeve": Color("eebb3e"), "sleeve2": Color("c08a20"),
		"skin": Color("cf9466"), "skin2": Color("a56d45"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("20130e"), "hair2": Color("43291c"), "hat": "hair",
		"pants": Color("2f8f9a"), "pants2": Color("1f626c"), "boots": Color("a8402c"), "boots2": Color("742a1c"),
		"skirt": false, "mustache": true, "must": Color("20130e"), "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": true, "tw": 3,
	},
	# дети: мальчик в доппи и жилете, девочка в пёстром платье
	"boy": {
		"robe": Color("d9a13a"), "robe2": Color("a87420"), "trim": Color("f4efe6"), "sash": Color("b8392b"), "sash2": Color("8a2418"), "buckle": Color("fff0a0"),
		"shirt": Color("efe6d4"), "shirt2": Color("c9bca0"), "sleeve": Color("efe6d4"), "sleeve2": Color("c9bca0"),
		"skin": Color("dfab7e"), "skin2": Color("b9845a"), "mouth": Color("9a4a3a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "doppi", "hatc": Color("1f3a5a"), "hatc2": Color("142840"), "gem": Color("f4efe6"),
		"pants": Color("4a5a6a"), "pants2": Color("33404c"), "boots": Color("5a3418"), "boots2": Color("3a2010"),
		"skirt": false, "mustache": false, "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": true, "tw": 3, "kid": true,
	},
	"girl": {
		"robe": Color("d2527a"), "robe2": Color("9a2f56"), "trim": Color("ffe08a"), "sash": Color("36a6a0"), "sash2": Color("1f7a76"), "buckle": Color("fff0a0"),
		"skin": Color("e4b48a"), "skin2": Color("bd8a60"), "mouth": Color("a04a4a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "doppi", "hatc": Color("a8324a"), "hatc2": Color("74203a"), "gem": Color("ffe08a"),
		"pants": Color("6a4a8a"), "pants2": Color("4a3264"), "boots": Color("7a3a2a"), "boots2": Color("55261a"),
		"skirt": true, "mustache": false, "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3, "kid": true,
	},
	"citizen_w": {
		"robe": Color("2a8a6a"), "robe2": Color("1a6a4a"), "trim": Color("f2c230"), "sash": Color("f2c230"), "sash2": Color("c08a10"), "buckle": Color("fff0a0"),
		"skin": Color("dcaa80"), "skin2": Color("b8845a"), "mouth": Color("a04a4a"), "eye": Color("2a1a12"),
		"hair": Color("2a1a12"), "hair2": Color("4a3020"), "hat": "hood", "hatc": Color("e0b040"), "hatc2": Color("b08a20"),
		"pants": Color("4a2a5a"), "pants2": Color("341a44"), "boots": Color("5a3418"), "boots2": Color("3a2010"),
		"skirt": true, "mustache": false, "lw": 2, "hr": 4, "hry": 4, "sw": 5, "vest": false, "tw": 3,
	},
}

# сколько кадров в какой анимации
const FRAMES := {"vault": 6, "idle": 2, "walk": 4, "run": 4, "sneak": 4, "steal": 4, "stab": 4, "pick": 4, "alert": 3, "die": 3,
	"slash": 4, "throw": 4, "takedown": 4, "hurt": 2, "climb": 2, "dig": 4, "eat": 2, "drag": 4, "beckon": 2, "play": 2, "search": 2, "doze": 2, "crouch": 2, "kick": 4}


# ---------- рисование ----------

static func _p(i: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < i.get_width() and y < i.get_height():
		i.set_pixel(x, y, c)


static func _r(i: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in h:
		for xx in w:
			_p(i, x + xx, y + yy, c)


static func _in_e(x: int, y: int, cx: int, cy: int, rx: int, ry: int) -> bool:
	var dx := float(x - cx) / (float(rx) + 0.5)
	var dy := float(y - cy) / (float(ry) + 0.5)
	return dx * dx + dy * dy <= 1.0


static func _e(i: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			if _in_e(x, y, cx, cy, rx, ry):
				_p(i, x, y, c)


# рука-линия от плеча до кисти: рукав, потом кожа
static func _limb(i: Image, x0: int, y0: int, x1: int, y1: int, c_sleeve: Color, c_skin: Color, sleeve_part: float) -> void:
	var n := maxi(absi(x1 - x0), absi(y1 - y0))
	for k in range(n + 1):
		var t := 0.0 if n == 0 else float(k) / float(n)
		var x := int(round(lerpf(x0, x1, t)))
		var y := int(round(lerpf(y0, y1, t)))
		_r(i, x, y, 2, 2, c_sleeve if t < sleeve_part else c_skin)


static func _item(i: Image, st: Dictionary, item: String, hx: int, hy: int, dir: String) -> void:
	match item:
		"dagger":
			if dir == "right":
				_p(i, hx + 1, hy, GOLD)
				_r(i, hx + 2, hy, 4, 1, STEEL)
				_p(i, hx + 6, hy, STEEL2)
				_r(i, hx + 2, hy + 1, 3, 1, STEEL2)
			elif dir == "down":
				_p(i, hx, hy + 2, GOLD)
				_r(i, hx, hy + 3, 1, 4, STEEL)
				_p(i, hx, hy + 7, STEEL2)
		"sabre":
			# изогнутая сабля: клинок длиннее кинжала и загибается к острию
			if dir == "right":
				_p(i, hx + 1, hy, GOLD)
				_r(i, hx + 2, hy, 5, 1, STEEL)
				_r(i, hx + 7, hy - 1, 2, 1, STEEL)
				_p(i, hx + 9, hy - 2, STEEL2)
				_r(i, hx + 2, hy + 1, 4, 1, STEEL2)
			else:
				_p(i, hx, hy + 2, GOLD)
				_r(i, hx, hy + 3, 1, 5, STEEL)
				_r(i, hx + 1, hy + 8, 1, 2, STEEL)
				_p(i, hx + 1, hy + 10, STEEL2)
		"sling":
			# праща: ремень свисает, в кармашке камень
			_r(i, hx, hy + 1, 1, 3, LEATHER)
			_r(i, hx - 1, hy + 4, 3, 2, Color("5a3a1c"))
			_p(i, hx, hy + 4, Color("b0a898"))
		"stone":
			_r(i, hx, hy, 2, 2, Color("8a8478"))
			_p(i, hx, hy, Color("b0a898"))
		"spoon":
			_r(i, hx, hy + 1, 1, 4, STEEL2)
			_r(i, hx - 1, hy + 5, 3, 2, STEEL)
		"non":
			_r(i, hx - 1, hy, 4, 3, Color("d89a50"))
			_p(i, hx, hy + 1, Color("f0c888"))
		"dutar":
			# дутар: длинный гриф и грушевидный корпус
			_r(i, hx, hy - 6, 1, 7, Color("6e4521"))
			_r(i, hx - 2, hy + 1, 5, 4, Color("a8622a"))
			_p(i, hx, hy + 2, Color("2a1a10"))
		"purse":
			_r(i, hx, hy + 1, 3, 3, LEATHER)
			_p(i, hx + 1, hy + 1, GOLD)
			_p(i, hx + 1, hy, Color("4a2a16"))
		"pick":
			if dir == "right":
				_r(i, hx + 2, hy, 3, 1, STEEL)
				_p(i, hx + 4, hy - 1, STEEL2)
			else:
				_r(i, hx, hy - 3, 1, 3, STEEL)
				_p(i, hx + 1, hy - 3, STEEL2)


# ---------- позы ----------

static func _pose(anim: String, f: int) -> Dictionary:
	var pz := {"phase": 0, "by": 0, "hd": 0, "crouch": 0, "stride": 2, "lift": 1, "lean": 0, "arm": null}
	match anim:
		"stride", "dash":
			var k := f%8
			var run := anim=="dash"
			pz["phase"] = [0,0,1,2,2,2,3,0][k]
			pz["stride"] = [3,2,0,2,3,2,0,2][k] if run else [2,1,0,1,2,1,0,1][k]
			pz["by"] = [0,-1,-2,-1,0,-1,-2,-1][k] if run else [0,0,-1,-1,0,0,-1,-1][k]
			pz["lean"] = 1 if run else 0
			pz["lift"] = 3 if run else 2
			pz["lift_left"] = [0,1,2,1,0,0,0,0][k]
			pz["lift_right"] = [0,0,0,0,0,1,2,1][k]
			pz["hd"] = 1 if k==3 or k==7 else 0
		"vault":
			var k := clampi(f,0,5)
			pz["lean"] = [2,2,1,1,2,1][k]
			pz["crouch"] = [2,0,0,0,1,3][k]
			pz["by"] = [0,-1,-2,-2,-1,0][k]
			pz["phase"] = [2,0,3,1,0,2][k]
			pz["lift"] = 4
			pz["stride"] = [2,4,3,3,4,2][k]
			pz["arm"] = {"near":[[-4,3,0],[4,-2,0],[6,-3,0],[6,0,0],[4,2,0],[4,5,0]][k],"far":[[3,3,0],[-4,1,0],[-5,1,0],[-4,2,0],[-3,3,0],[-2,4,0]][k],"item":""}
		"walk":
			pz["phase"] = f % 4
			if f % 2 == 1:
				pz["by"] = -1
		"run":
			pz["phase"] = f % 4
			pz["stride"] = 3
			pz["lift"] = 2
			pz["lean"] = 1
			if f % 2 == 1:
				pz["by"] = -2
		"sneak":
			pz["phase"] = f % 4
			pz["crouch"] = 2
			pz["stride"] = 1
			pz["lean"] = 1
			pz["arm"] = {"near": [3, 5, 1], "far": [2, 5, 1], "item": "dagger"}
		"steal":
			pz["crouch"] = 1
			pz["lean"] = 1
			var T := [
				{"near": [3, 4, 1], "far": [1, 5, 0], "item": ""},
				{"near": [6, 3, 0], "far": [2, 5, 0], "item": ""},
				{"near": [6, 4, 0], "far": [2, 5, 0], "item": "purse"},
				{"near": [3, 5, 1], "far": [1, 5, 0], "item": "purse"}]
			pz["arm"] = T[f % 4]
		"stab":
			var S := [
				{"lean": -1, "near": [-2, 2, 2], "far": [2, 5, 0], "item": "dagger"},
				{"lean": 2, "near": [7, 3, 0], "far": [-1, 5, 0], "item": "dagger"},
				{"lean": 2, "near": [7, 3, 0], "far": [-1, 5, 0], "item": "dagger"},
				{"lean": 1, "near": [4, 5, 0], "far": [1, 5, 0], "item": "dagger"}]
			var s: Dictionary = S[f % 4]
			pz["lean"] = s["lean"]
			pz["arm"] = s
		"pick":
			pz["crouch"] = 2
			pz["lean"] = 1
			var wig := [6, 5, 6, 5]
			pz["arm"] = {"near": [4, wig[f % 4], 1], "far": [3, 6, 1], "item": "pick"}
		"alert":
			var A := [
				{"by": -1, "lean": -1, "near": [1, -1, 2], "far": [0, 0, 2]},
				{"by": -2, "lean": -2, "near": [0, -3, 3], "far": [0, -3, 3]},
				{"by": 0, "lean": -1, "near": [3, -3, 3], "far": [0, -2, 3]}]
			var a: Dictionary = A[f % 3]
			pz["by"] = a["by"]
			pz["lean"] = a["lean"]
			pz["arm"] = a
		"return_cut", "fire", "reload", "blast", "prime", "sweep", "haul", "crush", "hook", "retreat", "sidestep", "tumble", "toss", "drawbow", "loose", "span":
			# Продольный вынос ладони, высота, боковое смещение и наклон корпуса.
			var keys: Array
			match anim:
				"loose":
					keys = [[2,5,1,0],[5,1,2,1],[4,2,2,0],[2,5,1,0]]
				"span":
					keys = [[2,5,1,0],[4,5,3,1],[2,3,1,-1],[2,5,1,0]]
					pz.crouch = [0,2,1,0][f%4]
				"blast":
					keys = [[2,5,1,0],[7,1,1,1],[3,-1,2,-2],[2,5,1,0]]
				"prime":
					keys = [[2,5,1,0],[1,2,4,1],[4,4,1,1],[2,5,1,0]]
					pz.crouch = [0,1,2,0][f%4]
				"sweep":
					keys = [[2,5,1,0],[3,1,5,-1],[7,4,0,2],[2,5,1,0]]
					pz.crouch = [0,2,1,0][f%4]
				"haul":
					keys = [[2,5,1,0],[7,4,3,2],[1,2,2,-2],[1,5,1,0]]
				"crush":
					keys = [[1,5,1,0],[8,-2,4,0],[7,6,2,2],[1,5,1,0]]
					pz.crouch = [0,0,2,0][f%4]
				"hook":
					keys = [[2,5,1,0],[7,4,3,2],[4,1,2,1],[1,5,1,0]]
				"sidestep":
					keys = [[1,5,1,0],[-4,3,4,2],[4,2,3,1],[1,5,1,0]]
					pz.crouch = [0,2,1,0][f%4]
				"retreat":
					keys = [[1,5,1,0],[5,3,3,-2],[4,1,2,-1],[1,5,1,0]]
					pz.crouch = [0,1,2,0][f%4]
				"tumble":
					keys = [[2,5,1,1],[4,3,2,2],[3,4,1,2],[1,5,1,0]]
					pz.crouch = [1,3,3,0][f%4]
				"drawbow":
					keys = [[1,4,1,0],[5,2,1,1],[6,1,2,1],[1,5,1,0]]
				"toss":
					keys = [[-2,1,1,-1],[5,0,2,2],[6,3,1,1],[1,5,1,0]]
				"return_cut":
					keys = [[3,6,2,1],[6,5,2,2],[6,0,1,1],[1,1,2,-1]]
				"fire":
					keys = [[1,5,1,0],[4,2,2,1],[2,1,1,-1],[2,5,1,0]]
				_:
					keys = [[2,5,1,0],[4,6,2,1],[3,4,1,1],[1,5,1,0]]
			var key: Array = keys[f%4]
			pz.lean = key[3]
			pz.arm = {"near":key.slice(0,3),"far":[3,3,0]}
		"slash":
			# сабельный взмах: замах из-за плеча, широкий удар, доводка вниз
			var SL := [
				{"lean": -2, "near": [-1, -3, 3], "far": [2, 4, 0], "item": "sabre"},
				{"lean": 1, "near": [5, -1, 1], "far": [1, 5, 0], "item": "sabre"},
				{"lean": 2, "near": [7, 4, 0], "far": [-1, 5, 0], "item": "sabre"},
				{"lean": 1, "near": [4, 6, 0], "far": [1, 5, 0], "item": "sabre"}]
			var sl: Dictionary = SL[f % 4]
			pz["lean"] = sl["lean"]
			pz["arm"] = sl
			pz["phase"] = 1 if f >= 1 else 0
		"throw":
			# праща: раскрутка над головой и бросок вперёд
			var TH := [
				{"lean": -1, "near": [1, -4, 3], "far": [2, 5, 0], "item": "sling"},
				{"lean": -1, "near": [-1, -5, 3], "far": [2, 5, 0], "item": "sling"},
				{"lean": 2, "near": [6, -2, 1], "far": [-1, 5, 0], "item": ""},
				{"lean": 1, "near": [5, 3, 0], "far": [1, 5, 0], "item": ""}]
			var th: Dictionary = TH[f % 4]
			pz["lean"] = th["lean"]
			pz["arm"] = th
		"hush_gag":
			# тихо убрать: ладонь на рот, нож назад, в бок, держит
			pz["crouch"] = 0
			var GG := [
				{"lean": 1, "near": [1, 3, 1], "far": [4, -1, 1], "item": "dagger"},
				{"lean": 1, "near": [-2, 3, 1], "far": [7, -3, 0], "item": "dagger"},
				{"lean": 2, "near": [6, 3, 0], "far": [6, -3, 0], "item": "dagger"},
				{"lean": 1, "near": [4, 3, 0], "far": [6, -2, 0], "item": "dagger"}]
			pz["lean"] = GG[f % 4]["lean"]
			pz["arm"] = GG[f % 4]
		"hush_lock":
			# локоть под подбородок и тянет на себя
			var LK := [
				{"lean": 1, "near": [5, 0, 1], "far": [5, -1, 1], "item": ""},
				{"lean": 0, "near": [6, -2, 0], "far": [5, -1, 0], "item": ""},
				{"lean": -1, "near": [5, -2, 0], "far": [6, -1, 0], "item": ""},
				{"lean": -1, "near": [5, -1, 0], "far": [6, -1, 0], "item": ""}]
			pz["lean"] = LK[f % 4]["lean"]
			pz["by"] = 0 if f % 4 < 2 else 1
			pz["arm"] = LK[f % 4]
		"hush_clout":
			# замах из-за головы и по затылку
			var CL := [
				{"lean": 0, "near": [1, 1, 1], "far": [3, 2, 1], "item": ""},
				{"lean": -1, "near": [-2, -7, 1], "far": [4, 0, 1], "item": ""},
				{"lean": 2, "near": [7, -2, 0], "far": [2, 3, 1], "item": ""},
				{"lean": 1, "near": [4, 4, 1], "far": [1, 4, 1], "item": ""}]
			pz["lean"] = CL[f % 4]["lean"]
			pz["arm"] = CL[f % 4]
		"hush_lay":
			# опускает на землю, чтобы не загремел
			var LY := [
				{"lean": 1, "near": [5, 1, 0], "far": [5, 0, 0], "item": ""},
				{"lean": 2, "near": [5, 4, 0], "far": [5, 3, 0], "item": ""},
				{"lean": 2, "near": [4, 6, 0], "far": [4, 5, 0], "item": ""},
				{"lean": 0, "near": [1, 5, 1], "far": [1, 5, 1], "item": ""}]
			pz["crouch"] = [0, 2, 4, 1][f % 4]
			pz["lean"] = LY[f % 4]["lean"]
			pz["arm"] = LY[f % 4]
		"hush_leap":
			# летит сверху: колени поджаты, руки вперёд
			pz["crouch"] = 2
			pz["lean"] = 1
			pz["arm"] = {"near": [4, -4 + mini(f, 2) * 2, 1], "far": [5, -5 + mini(f, 2) * 2, 1], "item": ""}
		"hush_held":
			# схвачен: цепляется за чужую руку, потом слабеет
			var HD := [
				{"lean": -1, "near": [3, -1, 1], "far": [3, -2, 1], "item": ""},
				{"lean": -1, "near": [1, -4, 1], "far": [2, -3, 1], "item": ""},
				{"lean": 0, "near": [2, -2, 1], "far": [1, -4, 1], "item": ""},
				{"lean": -1, "near": [1, 2, 1], "far": [1, 3, 1], "item": ""}]
			pz["lean"] = HD[f % 4]["lean"]
			pz["hd"] = [-1, -2, -1, 1][f % 4]
			pz["arm"] = HD[f % 4]
		"hush_limp":
			# обмяк: голова на грудь, колени подгибаются
			pz["crouch"] = [0, 2, 4, 5][f % 4]
			pz["hd"] = [1, 3, 4, 5][f % 4]
			pz["lean"] = [0, 0, 1, 1][f % 4]
			pz["arm"] = {"near": [1, 5, 0], "far": [0, 5, 0], "item": ""}
		"takedown":
			# тихое убийство: шаг за спину, ладонь закрывает рот, удар ножом снизу
			pz["crouch"] = 1
			var TD := [
				{"lean": 1, "near": [5, 1, 1], "far": [5, -1, 1], "item": "dagger"},
				{"lean": 2, "near": [7, 0, 0], "far": [6, -2, 0], "item": "dagger"},
				{"lean": 2, "near": [6, 4, 0], "far": [6, -2, 0], "item": "dagger"},
				{"lean": 0, "near": [3, 5, 1], "far": [2, 5, 0], "item": "dagger"}]
			var td: Dictionary = TD[f % 4]
			pz["lean"] = td["lean"]
			pz["arm"] = td
		"hurt":
			pz["lean"] = -2 if f == 0 else -1
			pz["by"] = 0 if f == 0 else -1
			pz["arm"] = {"near": [-2, 2, 2], "far": [-1, 3, 2]}
		"climb":
			pz["by"] = -1 if f == 0 else -2
			pz["phase"] = f % 2
			pz["arm"] = {"near": [1, -5, 3], "far": [0, -4 + f, 3]}
		"dig":
			pz["crouch"] = 3
			pz["lean"] = 2
			var DG := [[4, 6], [5, 8], [6, 9], [4, 7]]
			pz["arm"] = {"near": [DG[f % 4][0], DG[f % 4][1], 1], "far": [3, 7, 1], "item": "spoon"}
		"eat":
			pz["arm"] = {"near": [2, -1 if f == 0 else 1, 3], "far": [1, 5, 0], "item": "non"}
			pz["hd"] = f % 2
		"drag":
			# тащит тело: откинулся назад, руки вперёд и вниз
			pz["phase"] = f % 4
			pz["stride"] = 1
			pz["lean"] = -2
			pz["crouch"] = 1
			pz["arm"] = {"near": [-4, 6, 1], "far": [-4, 6, 1]}
			if f % 2 == 1:
				pz["by"] = -1
		"beckon":
			# торговец зазывает: рука вверх, машет
			pz["arm"] = {"near": [2, -4 if f == 0 else -6, 3], "far": [1, 5, 0]}
			pz["hd"] = f % 2
		"play":
			# бахши играет на дутаре
			pz["arm"] = {"near": [3, 2 + f, 1], "far": [2, 0, 1], "item": "dutar"}
			pz["hd"] = f % 2
		"search":
			# стражник ищет: ладонь козырьком, оглядывается
			pz["arm"] = {"near": [2, -3, 3], "far": [1, 5, 0]}
			pz["lean"] = -1 if f == 0 else 1
		"yawn":
			# зевает: ладонь ко рту, голова назад
			var up: float = [0.0, 0.5, 1.0, 1.0, 1.0, 1.0, 0.6, 0.2][f % 8]
			pz["by"] = -1 if f % 8 in [2, 3, 4, 5] else 0
			pz["hd"] = -1 if f % 8 in [2, 3, 4, 5] else 0
			pz["arm"] = {"near": [lerpf(1, 4, up), lerpf(5, -3.0, up), lerpf(0, -6, up)], "far": [0, 5, 0]}
		"warm":
			# греет ладони у огня
			var rub: float = [0.0, 0.5, 1.0, 0.5][f % 4]
			pz["crouch"] = 1
			pz["lean"] = 1
			pz["arm"] = {"near": [5, 2.0 + rub * 0.5, -4.0 + rub], "far": [4, 2.5 - rub * 0.5, -4.0 + rub]}
		"sip":
			# пьёт чай из пиалы
			var up: float = [0.0, 0.0, 0.0, 0.3, 0.8, 1.0, 1.0, 0.5][f % 8]
			pz["arm"] = {"near": [lerpf(3, 4, up), lerpf(3.5, -2.2, up), lerpf(-3, -6, up)], "far": [2, 4.5, -2]}
		"point":
			pz["arm"] = {"near": [6, 0, 5], "far": [1, 5, 0]}
			pz["by"] = -(f % 2)
		"doze":
			# дремлет: голова на груди, плечи опущены
			pz["crouch"] = 1
			pz["by"] = 1
			pz["hd"] = 1
			pz["arm"] = {"near": [1, 6, 0], "far": [1, 6, 0]}
		"kick":
			# пинок: отклонился назад, нога выброшена вперёд, руки для равновесия
			var K := [[3, 2, 1, -1], [1, 4, 3, -1], [1, 5, 4, -2], [0, 2, 1, 0]]
			var kk: Array = K[f % 4]
			pz["phase"] = kk[0]
			pz["stride"] = kk[1]
			pz["lift"] = kk[2]
			pz["lean"] = kk[3]
			pz["arm"] = {"near": [-2, 4, 1], "far": [3, 3, 0]}
		"crouch":
			# присел и замер: ниже, чем при ходьбе крадучись
			pz["crouch"] = 3
			pz["lean"] = 1
			pz["arm"] = {"near": [3, 6, 1], "far": [2, 6, 1], "item": "dagger"}
			pz["by"] = f % 2
		"die":
			if f == 0:
				pz["lean"] = -2
				pz["arm"] = {"near": [-2, 3, 2], "far": [-2, 3, 2]}
			elif f == 1:
				pz["crouch"] = 3
				pz["lean"] = -2
				pz["arm"] = {"near": [-2, 1, 3], "far": [-2, 1, 3]}
			else:
				pz["lie"] = true
		_:
			pz["hd"] = f % 2
	return pz


static func make(style: String, dir: String, anim: String, frame: int) -> Image:
	var st: Dictionary = STYLES[load("res://dress.gd").plain(style)]
	var pz := _pose(anim, frame)
	var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	var canvas := Image.create(CW, H, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	if pz.has("lie"):
		_side(im, st, _pose("idle", 0))
		im.rotate_90(COUNTERCLOCKWISE)
		var r := im.get_used_rect()
		var reg := im.get_region(r)
		canvas.blend_rect(reg, Rect2i(0, 0, r.size.x, r.size.y), Vector2i((CW - r.size.x) / 2, H - r.size.y))
	else:
		match dir:
			"up":
				_up(im, st, pz)
			"right":
				_side(im, st, pz)
			_:
				_down(im, st, pz)
		if dir == "right" and pz["lean"] != 0:
			im = _shear(im, TOP + 8 + int(pz["crouch"]), int(pz["lean"]))
		canvas.blend_rect(im, Rect2i(0, 0, W, H), Vector2i((CW - W) / 2, 0))
	var Pix = load("res://pix.gd")
	return Pix._outline(Pix._shade(canvas))


# наклон: верх сдвигается тем сильнее, чем выше от пояса
static func _shear(im: Image, hip: int, lean: int) -> Image:
	var out := Image.create(W, H, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in H:
		var k := clampf(float(hip - y) / 12.0, 0.0, 1.0)
		var s := int(round(lean * k))
		for x in W:
			var c := im.get_pixel(x, y)
			if c.a > 0.0:
				_p(out, x + s, y, c)
	return out


# ---------- общие части ----------

static func _legs_front(im: Image, st: Dictionary, pz: Dictionary, lt: int) -> void:
	var lw: int = st["lw"]
	var ph: int = pz["phase"]
	var lf: int = pz["lift"]
	var ll: int = pz.get("lift_left",lf if ph == 1 else 0)
	var lr: int = pz.get("lift_right",lf if ph == 3 else 0)
	var ls := 8 - lw
	var rs := 11
	_r(im, ls, lt, lw, maxi(G - ll - lt, 0), st["pants"])
	_r(im, ls - 1, G - ll, lw + 1, 2, st["boots"])
	_r(im, rs, lt, lw, maxi(G - lr - lt, 0), st["pants"])
	_r(im, rs, G - lr, lw + 1, 2, st["boots"])
	_p(im, ls, lt, st["pants2"])
	_p(im, rs + lw - 1, lt, st["pants2"])
	_r(im, ls - 1, G + 1 - ll, lw + 1, 1, st["boots2"])
	_r(im, rs, G + 1 - lr, lw + 1, 1, st["boots2"])


static func _torso_front(im: Image, st: Dictionary, y0: int, back: bool) -> void:
	var tw: int = st["tw"]
	var skirt: bool = st["skirt"]
	_r(im, 9 - tw, y0, 2 * tw + 1, 10 if skirt else 8, st["robe"])
	if skirt:
		_r(im, 9 - tw - 2, y0 + 8, 2 * tw + 5, 2, st["robe"])
		_r(im, 9 - tw - 2, y0 + 9, 2 * tw + 5, 1, st["robe2"])
		_r(im, 9, y0 + 6, 1, 3, st["robe2"])
	else:
		_r(im, 9 - tw, y0 + 7, 2 * tw + 1, 1, st["robe2"])
	_r(im, 9 - tw, y0 + 5, 2 * tw + 1, 2, st["sash"])
	_r(im, 9 - tw, y0 + 6, 2 * tw + 1, 1, st["sash2"])
	if not back:
		_r(im, 9, y0 + 5, 1, 2, st["buckle"])
	if st["vest"]:
		if back:
			_r(im, 9 - tw, y0 + 7, 2 * tw + 1, 1, st["trim"])
		else:
			_r(im, 8, y0, 3, 3, st["shirt"])
			_p(im, 9, y0 + 3, st["shirt"])
			_p(im, 8, y0 + 3, st["trim"])
			_p(im, 10, y0 + 3, st["trim"])
			_p(im, 7, y0, st["trim"])
			_p(im, 11, y0, st["trim"])
			_p(im, 7, y0 + 1, st["trim"])
			_p(im, 11, y0 + 1, st["trim"])
			_p(im, 9, y0 + 4, st["trim"])
			_r(im, 9 - tw, y0 + 7, 2 * tw + 1, 1, st["trim"])
	_p(im, 6, y0 + 3, st["robe2"])
	_p(im, 12, y0 + 3, st["robe2"])
	_p(im, 6, y0 + 2, st["robe2"])


static func _arms_front(im: Image, st: Dictionary, y0: int, pz: Dictionary, dir: String) -> void:
	var sl: Color = st.get("sleeve", st["robe"])
	var sl2: Color = st.get("sleeve2", st["robe2"])
	var arm = pz["arm"]
	if arm == null:
		var ph: int = pz["phase"]
		var a := 1 if ph == 1 else (-1 if ph == 3 else 0)
		var xl: int = 7 - int(st["tw"])
		var xr: int = 10 + int(st["tw"])
		_r(im, xl, y0 + 1 + a, 2, 3, sl)
		_r(im, xl, y0 + 4 + a, 2, 1, sl2)
		_r(im, xl, y0 + 5 + a, 2, 3, st["skin"])
		_r(im, xr, y0 + 1 - a, 2, 3, sl)
		_r(im, xr, y0 + 4 - a, 2, 1, sl2)
		_r(im, xr, y0 + 5 - a, 2, 3, st["skin"])
		return
	var nf: Array = arm["near"]
	var ff: Array = arm["far"]
	var fx: int = int(ff[0] * 0.5)
	var nx: int = int(nf[0] * 0.5)
	var twd: int = st["tw"]
	var hl := (7 - twd) - int(ff[2]) + fx
	var hr := (10 + twd) + int(nf[2]) - nx
	_limb(im, 7 - twd, y0 + 1, hl, y0 + int(ff[1]), sl, st["skin"], 0.45)
	_limb(im, 10 + twd, y0 + 1, hr, y0 + int(nf[1]), sl, st["skin"], 0.45)
	var item := String(arm.get("item", ""))
	if item != "":
		_item(im, st, item, hr, y0 + int(nf[1]), dir)


# тюбетейка-доппи: чёрная четырёхгранная шапочка с белым узором
static func _doppi(im: Image, st: Dictionary, cy: int, hr: int, hry: int) -> void:
	var top := cy - hry - 1
	var x0 := 9 - hr
	var w := 2 * hr + 1
	_r(im, x0 + 1, top, w - 2, 1, st["hatc"])
	_r(im, x0, top + 1, w, 2, st["hatc"])
	_r(im, x0, top + 3, w, 1, st["hatc2"])
	for k in range(1, w - 1, 3):
		_p(im, x0 + k, top + 1, st["gem"])
		_p(im, x0 + k + 1, top + 2, st["gem"])


# ---------- лицо ----------

static func _face_front(im: Image, st: Dictionary, cy: int, hat: String) -> void:
	var hry: int = st["hry"]
	if hat != "turban":
		_r(im, 6, cy, 2, 1, st["hair"])
		_r(im, 11, cy, 2, 1, st["hair"])
	_p(im, 6, cy + 1, WHITE)
	_p(im, 7, cy + 1, st["eye"])
	_p(im, 11, cy + 1, st["eye"])
	_p(im, 12, cy + 1, WHITE)
	_p(im, 9, cy + 2, st["skin2"])
	if st["mustache"]:
		_r(im, 6, cy + 3, 3, 1, st["must"])
		_r(im, 10, cy + 3, 3, 1, st["must"])
		_p(im, 9, cy + 3, st["skin2"])
	else:
		_r(im, 8, cy + hry - 1, 3, 1, st["mouth"])


static func _face_side(im: Image, st: Dictionary, cy: int, hat: String) -> void:
	var hr: int = st["hr"]
	var hry: int = st["hry"]
	if hat != "turban":
		_r(im, 11, cy, 2, 1, st["hair"])
	_p(im, 11, cy + 1, WHITE)
	_p(im, 12, cy + 1, st["eye"])
	var nx := 16 if hat == "hood" else 9 + hr + 1
	_p(im, nx, cy + 1, st["skin"])
	_p(im, nx, cy + 2, st["skin"])
	_p(im, nx - 1, cy + 2, st["skin2"])
	if st["mustache"]:
		_r(im, 11, cy + 3, 3, 1, st["must"])
	else:
		_r(im, 12, cy + hry - 1, 2, 1, st["mouth"])


# ---------- вид спереди ----------

static func _down(im: Image, st: Dictionary, pz: Dictionary) -> void:
	var y0: int = TOP + int(pz["by"]) + int(pz["crouch"])
	var cy: int = CY + int(pz["by"]) + int(pz["crouch"]) + int(pz["hd"])
	var hr: int = st["hr"]
	var hry: int = st["hry"]
	_legs_front(im, st, pz, y0 + 8)
	_torso_front(im, st, y0, false)
	if st.has("scarf"):
		_r(im, 6, y0 - 1, 7, 2, st["scarf"])
		_r(im, 8, y0 + 1, 3, 2, st["scarf"])
		_r(im, 6, y0, 7, 1, st["scarf2"])
		_p(im, 9, y0 + 2, st["scarf2"])
	else:
		_r(im, 6, y0 - 1, 7, 1, st["robe2"])
	_arms_front(im, st, y0, pz, "down")
	var hat: String = st["hat"]
	if hat == "hood":
		_r(im, 5, y0 - 1, 9, 2, st["hatc"])
		_e(im, 9, cy, hr + 2, hry + 1, st["hatc"])
		_e(im, 9, cy + 1, hr - 1, hry - 1, st["skin"])
		_r(im, 6, cy - 4, 7, 1, st["hatc2"])
		_r(im, 5, cy - 2, 2, 5, st["hatc2"])
		_r(im, 12, cy - 2, 2, 5, st["hatc2"])
	else:
		_e(im, 9, cy, hr, hry, st["skin"])
		_r(im, 9 - hr - 1, cy, 1, 3, st["skin"])
		_r(im, 9 + hr + 1, cy, 1, 3, st["skin"])
		_p(im, 9 - hr - 1, cy + 1, st["skin2"])
		_p(im, 9 + hr + 1, cy + 1, st["skin2"])
		if hat == "hair":
			for y in range(cy - hry, cy + 4):
				for x in range(9 - hr, 9 + hr + 1):
					if _in_e(x, y, 9, cy, hr, hry):
						var hair := y <= cy - 2 or (y == cy - 1 and (x <= 6 or x >= 12 or x == 9)) or ((x <= 9 - hr or x >= 9 + hr) and y <= cy + 2)
						if hair:
							_p(im, x, y, st["hair"])
			_r(im, 7, cy - hry + 1, 4, 1, st["hair2"])
			_p(im, 6, cy - hry + 2, st["hair2"])
			_p(im, 12, cy - hry + 3, st["hair"])
			_p(im, 5, cy - hry + 4, st["hair"])
		elif hat == "doppi":
			_r(im, 9 - hr, cy - 1, 2 * hr + 1, 1, st["hair"])
			_doppi(im, st, cy, hr, hry)
		else:
			_e(im, 9, cy - 4, hr + 1, 4, st["hatc"])
			_r(im, 9 - hr - 1, cy - 2, 2 * hr + 3, 1, st["hatc2"])
			for k in 5:
				_p(im, 6 + k * 2, cy - 6 + (k % 2), st["hatc2"])
			_r(im, 8, cy - 5, 3, 2, st["gem"] if st.has("gem") else st["trim"])
			_p(im, 9, cy - 4, st["trim"])
	_face_front(im, st, cy, hat)


# ---------- вид сзади ----------

static func _up(im: Image, st: Dictionary, pz: Dictionary) -> void:
	var y0: int = TOP + int(pz["by"]) + int(pz["crouch"])
	var cy: int = CY + int(pz["by"]) + int(pz["crouch"]) + int(pz["hd"])
	var hr: int = st["hr"]
	var hry: int = st["hry"]
	_legs_front(im, st, pz, y0 + 8)
	_torso_front(im, st, y0, true)
	if st.has("scarf"):
		_r(im, 8, y0 + 1, 3, 6, st["scarf"])
		_r(im, 8, y0 + 6, 3, 1, st["scarf2"])
		_r(im, 6, y0 - 1, 7, 2, st["scarf"])
	_arms_front(im, st, y0, pz, "up")
	var hat: String = st["hat"]
	if hat == "hood":
		_r(im, 5, y0 - 1, 9, 3, st["hatc"])
		_e(im, 9, cy, hr + 2, hry + 1, st["hatc"])
		_r(im, 9, cy - 1, 1, 7, st["hatc2"])
		_r(im, 6, cy - 4, 7, 1, st["hatc2"])
	else:
		_e(im, 9, cy, hr, hry, st["hair"])
		_r(im, 9 - hr - 1, cy, 1, 3, st["hair"])
		_r(im, 9 + hr + 1, cy, 1, 3, st["hair"])
		_r(im, 7, cy - hry + 1, 4, 1, st["hair2"])
		_r(im, 8, cy + hry - 1, 3, 2, st["skin2"])
		if hat == "turban":
			_e(im, 9, cy - 2, hr + 1, 5, st["hatc"])
			_r(im, 9 - hr - 1, cy + 1, 2 * hr + 3, 1, st["hatc2"])
			for k in 5:
				_p(im, 6 + k * 2, cy - 4 + (k % 2), st["hatc2"])
			_r(im, 8, cy + 2, 3, 2, st["hair"])
		elif hat == "doppi":
			_doppi(im, st, cy, hr, hry)


# ---------- вид сбоку (вправо) ----------

static func _side(im: Image, st: Dictionary, pz: Dictionary) -> void:
	var y0: int = TOP + int(pz["by"]) + int(pz["crouch"])
	var cy: int = CY + int(pz["by"]) + int(pz["crouch"]) + int(pz["hd"])
	var lt := y0 + 8
	var hr: int = st["hr"]
	var hry: int = st["hry"]
	var lw: int = st["lw"]
	var sw: int = st["sw"]
	var sx := 13 - sw
	var ph: int = pz["phase"]
	var stride: int = pz["stride"]
	var lf: int = pz["lift"]
	var d := 0
	var lift_near := 0
	var lift_far := 0
	match ph:
		0:
			d = stride
		2:
			d = -stride
		1:
			lift_far = lf
		3:
			lift_near = lf
	lift_near = pz.get("lift_right",lift_near)
	lift_far = pz.get("lift_left",lift_far)
	var sk: bool = st["skirt"]
	var sl: Color = st.get("sleeve", st["robe"])
	var sl2: Color = st.get("sleeve2", st["robe2"])
	var arm = pz["arm"]
	# дальняя нога и рука
	_r(im, 8 - d, lt, lw, maxi(G - lift_far - lt, 0), st["pants2"])
	_r(im, 8 - d, G - lift_far, lw + 2, 2, st["boots2"])
	if arm == null:
		_r(im, 8 + d, y0 + 1, 2, 4, sl2)
		_r(im, 8 + d, y0 + 5, 2, 3, st["skin2"])
	else:
		var fa: Array = arm["far"]
		_limb(im, 9, y0 + 1, 9 + int(fa[0]), y0 + int(fa[1]), sl2, st["skin2"], 0.45)
	# туловище
	_r(im, sx, y0, sw, 10 if sk else 8, st["robe"])
	if sk:
		_r(im, sx - 1, y0 + 8, sw + 2, 2, st["robe"])
		_r(im, sx - 1, y0 + 9, sw + 2, 1, st["robe2"])
	else:
		_r(im, sx, y0 + 7, sw, 1, st["robe2"])
	_r(im, sx, y0 + 5, sw, 2, st["sash"])
	_r(im, sx, y0 + 6, sw, 1, st["sash2"])
	_r(im, sx + sw - 1, y0 + 5, 1, 2, st["buckle"])
	if st["vest"]:
		_r(im, sx + sw - 2, y0, 2, 3, st["shirt"])
		_r(im, sx, y0 + 7, sw, 1, st["trim"])
	_p(im, sx + 1, y0 + 2, st["robe2"])
	_p(im, sx + 2, y0 + 3, st["robe2"])
	if st.has("scarf"):
		_r(im, sx, y0 - 1, sw, 2, st["scarf"])
		_r(im, sx, y0, sw, 1, st["scarf2"])
		var fl := ph % 2
		var tail := 4 if pz["stride"] < 3 else 3
		for q in tail:
			_r(im, sx - 1 - q, y0 + (q if pz["stride"] < 3 else q / 2) + fl, 2, 2, st["scarf"])
		_p(im, sx - tail, y0 + (tail - 1 if pz["stride"] < 3 else 1) + fl, st["scarf2"])
		_p(im, sx - tail - 1, y0 + (tail if pz["stride"] < 3 else 1) + fl, st["scarf2"])
	else:
		_r(im, sx, y0 - 1, sw, 1, st["robe2"])
	# ближняя нога и рука
	_r(im, 8 + d, lt, lw, maxi(G - lift_near - lt, 0), st["pants"])
	_r(im, 8 + d, G - lift_near, lw + 2, 2, st["boots"])
	_r(im, 8 + d, G + 1 - lift_near, lw + 2, 1, st["boots2"])
	if arm == null:
		_r(im, 8 - d, y0 + 1, 3, 3, sl)
		_r(im, 8 - d, y0 + 4, 3, 1, sl2)
		_r(im, 8 - d, y0 + 5, 3, 3, st["skin"])
	else:
		var na: Array = arm["near"]
		var hx := 9 + int(na[0])
		var hy := y0 + int(na[1])
		_limb(im, 9, y0 + 1, hx, hy, sl, st["skin"], 0.45)
		var item := String(arm.get("item", ""))
		if item != "":
			_item(im, st, item, hx + 1, hy, "right")
		if arm.get("flash", false):
			_p(im, hx + 8, hy, GOLD)
	# голова
	var hat: String = st["hat"]
	if hat == "hood":
		_r(im, 6, y0 - 1, 7, 2, st["hatc"])
		_e(im, 8, cy, hr + 2, hry + 1, st["hatc"])
		_e(im, 12, cy + 1, 3, hry - 1, st["skin"])
		_r(im, 5, cy - 4, 8, 1, st["hatc2"])
		_r(im, 3, cy - 1, 2, 6, st["hatc2"])
	else:
		_e(im, 9, cy, hr, hry, st["skin"])
		_r(im, 8, cy + 1, 1, 2, st["skin2"])
		if hat == "hair":
			for y in range(cy - hry, cy + hry + 1):
				for x in range(9 - hr, 9 + hr + 1):
					if _in_e(x, y, 9, cy, hr, hry):
						if y <= cy - 2 or x <= 7 or (y == cy - 1 and x <= 11):
							_p(im, x, y, st["hair"])
			_r(im, 7, cy - hry + 1, 4, 1, st["hair2"])
		elif hat == "doppi":
			for y in range(cy - 1, cy + 2):
				_r(im, 9 - hr, y, 3, 1, st["hair"])
			_doppi(im, st, cy, hr, hry)
		else:
			_e(im, 9, cy - 4, hr + 1, 4, st["hatc"])
			_r(im, 4, cy - 2, 10, 1, st["hatc2"])
			for k in 5:
				_p(im, 6 + k * 2, cy - 6 + (k % 2), st["hatc2"])
			_r(im, 11, cy - 5, 2, 2, st["gem"] if st.has("gem") else st["trim"])
	_face_side(im, st, cy, hat)
