extends RefCounted
# Значки навыков 12 на 12 (skills.gd). Контур и тень добавляет pix.gd.
const INK := {"o": "f2c230", "O": "c98a2a", "w": "f2f6fa", "g": "7a8090", "G": "b4bece", "b": "6b3f22", "B": "a8743f", "r": "b8392b", "R": "e8705a", "t": "2ec7bf", "T": "1b8f8c",
	"u": "2d3f94", "U": "5a74d0", "s": "dca77a", "k": "2a2438", "e": "4fc08d", "E": "2f7d5a", "y": "f0dcb0", "p": "8a7be0", "P": "55489a"}
const MAP := {
	# кошель с монетами
	"ic_purse": ["....bb......", "...b..b..o..", "...rbbr.ooo.", "....rr...o..", "...rrrr.....", "..rrrrrr....", ".rrRoorrr...", ".rRoOOorr.o.", ".rRoOOorrooo", ".rrRoorrr.o.", "..rrrrrr....", "............"],
	# честные глаза
	"ic_calm": ["............", ".bbb....bbb.", "b...b..b...b", "............", ".www....www.", "wwuuw..wwuuw", "wwukw..wwukw", ".www....www.", "............", "...R....R...", "....RRRR....", "............"],
	# плащ в тени
	"ic_gaze": ["....PPPP....", "...PppppP...", "..PpkkkkpP..", "..Pkwkkwkp..", "..PpkkkkpP..", "..PppkkppP..", ".PpppppppPP.", ".PppPpPppPP.", ".PppPpPppPP.", "PpppPpPpppPP", "PppPPpPPppPP", "............"],
	# перемётная сума
	"ic_bag": ["....bbbb....", "...bBBBBb...", ".rrrBBBBrrr.", "rryyrBBryyrr", "rrrrrBBrrrrr", "rtttrBBrtttr", "rtotrBBrtotr", "rtttrBBrtttr", "rrrrrBBrrrrr", "rryyrBBryyrr", ".rrr.BB.rrr.", ".y.y....y.y."],
	# кошачья лапа
	"ic_creep": ["............", "...BB..BB...", "...BB..BB...", ".BB.BB.BB.BB", ".BB......BB.", "....BBBB....", "...BBRRBB...", "..BBRRRRBB..", "..BBRRRRBB..", "...BBBBBB...", "............", "............"],
	# рука держит щит
	"ic_guard": ["..GGGGGGGG..", ".GrrrrrrrrG.", ".GrroooorrG.", ".GroorroorG.", ".GrorwwrorG.", ".GrorwwrorG.", ".GroorroorG.", ".GrroooorrG.", "..GrrrrrrG..", "...GrrrrG...", "....GGGG....", "............"],
	# булава
	"ic_force": [".......GGG..", "......GggGG.", ".....GgwggG.", ".....GggggG.", "......GggG..", ".....BGGG...", "....BB......", "...BB....o..", "..BB....o...", ".bB....o.o..", "bbb.........", ".b.........."],
	# нагрудник
	"ic_plate": [".GG......GG.", ".GgG....GgG.", ".GggGGGGggG.", ".GgwggggggG.", ".GgwggggggG.", "..GggoogGG..", "..GGGoogGG..", "..GgwggggG..", "..GGGGGGGG..", "..GgggggggG.", "..bbbbbbbb..", "............"],
	# скрещённые клинки и искра
	"ic_just": ["w..........w", "Gw...oo...wG", ".Gw.oooo.wG.", "..GwoooowG..", "...GwoowG...", "....GwwG....", "....wGGw....", "...wG..Gw...", ".owG....Gwo.", "..oo....oo..", ".bb.o..o.bb.", "bb........bb"],
	# сердце с клинком
	"ic_thirst": [".RR...RR..w.", "RrrR.RrrRwG.", "RrrrRrrrwG..", "RryrrrrwGR..", "RryrrrwGrR..", "RrrrrwGrrR..", ".RrrwGrrR...", "..RoGrrR....", "..boorR.....", ".bbRrR......", "bb..R.......", "............"],
	# рассвет над тёмной землёй
	"ic_stand": [".....o......", "..o..o..o...", "...o...o....", ".....oo.....", "oo.oooooo.oo", "...oRRRRo...", "..oRRRRRRo..", "kkkkkkkkkkkk", "kk.RR..RR.kk", "kkRRRRRRRRkk", "kk.RRRRRR.kk", "kkkkRRRRkkkk"],
	# кувырок
	"ic_roll": ["....eeee....", "..eeEEEEee..", ".eE......Ee.", "eE..ssss..Ee", "eE.sskkss.Ee", "...suuuus...", "...suuuus.ee", "eE..uuuu.eeE", ".eE...bb..e.", "..eeEEbb....", "....eeee....", "............"],
	# канат и ступня
	"ic_rope": ["............", "...bbb......", "...bBb......", "...bBb......", "...bBBbb....", "...bBBBBb...", "...bbbbbb...", "yByByByByByB", "ByByByByByBy", "............", "............", "............"],
	# подкова
	"ic_rider": ["............", "..GGG..GGG..", ".GgkG..GkgG.", ".Ggg....ggG.", ".GkG....GkG.", ".Ggg....ggG.", ".GkG....GkG.", ".GggG..GggG.", "..GgkGGkgG..", "...GggggG...", "....GGGG....", "............"],
	# пружинящие стрелки
	"ic_quick": ["....e.......", "...eee......", "..eeeee.....", "....e....e..", "....e...eee.", "....e..eeeee", "....E....e..", "....E....e..", ".EEEE....E..", ".........E..", "......EEEE..", "............"],
	# лепёшка
	"ic_belly": ["............", "...OOOOOO...", "..OooooooO..", ".OoyyyyyyoO.", ".OoyOyyOyoO.", ".OoyyOOyyoO.", ".OoyyOOyyoO.", ".OoyOyyOyoO.", ".OoyyyyyyoO.", "..OooooooO..", "...OOOOOO...", "............"],
	# наковальня и искра
	"ic_temper": ["..o.....o...", "...o..o.....", ".....oo.....", "..o.oOOo.o..", "............", "GGGGGGGGGGG.", ".gGGGGGGGGg.", "...gGGGGg...", "....gGGg....", "...gGGGGg...", "..ggggggggg.", "............"],
	# молоток и кладка
	"ic_build": [".GGGGG......", ".GgggG......", "...bb.......", "....bb......", ".....bb.....", "............", "rrr.rrrr.rrr", "rRr.rRRr.rRr", "............", "r.rrrr.rrrr.", "r.rRRr.rRRr.", "............"],
	# пустой рукав
	"ic_slip": ["ttt.........", "tTttt.......", "tTTtttt.....", ".tTTTttt....", "..ttTTttoo..", "....tTtoo...", ".....too..ss", "......o..sss", "..e.....sss.", ".e.e....ss..", "e...e.......", "............"],
}


static func make(name: String) -> Image:
	var i := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	var rows: Array = MAP[name]
	for y in mini(12, rows.size()):
		var s: String = rows[y]
		for x in mini(12, s.length()):
			if s[x] != ".":
				i.set_pixel(x, y, Color(INK[s[x]]))
	return i
