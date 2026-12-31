extends RefCounted
# Из чего оружие (26.12): дерево, камень, железо. Железное — это прежние виды ("sabre"), остальные отдельными
# записями в WEAPONS: "wood_sabre", "stone_sabre". Приёмы и рисунок у них от железного (base), цвет даёт Pix (mat).
# Стража ходит с деревянным. Каменное и железное носят только в подземелье и в Трущобах. Сковать можно любое.
const KIN := ["dagger", "sabre", "spear", "mace", "axe", "twin", "flail"]
const MATS := ["wood", "stone", "copper"]
const COPPER := ["dagger", "sabre", "spear", "mace", "axe"]      # из меди только эти, у каждого свои удары (copper.gd)
# X — сам материал, w — рукоять
const PLANS := {
	"dagger": ["X..", "w..", "..."],
	"sabre": ["..X", ".X.", "w.."],
	"spear": [".X.", ".w.", ".w."],
	"mace": ["XXX", ".w.", ".w."],
	"axe": ["XX.", "Xw.", ".w."],
	"twin": ["X.X", "w.w", "..."],
	"flail": ["wwX", "w.X", "w.."],
}
const IRON := {"dagger": "Железный нож", "sabre": "Железная сабля", "spear": "Железное копьё", "mace": "Железная булава", "axe": "Железный топор"}      # парные и цеп из железа куются своим чертежом (smithy.gd)
const TIP := {"wood": "Дерево: слабое и быстро ломается", "stone": "Камень: бьёт как железо, но медленнее и крошится", "copper": "Медь: крепче камня, слабее железа, удары свои", "iron": "Железо: сильное и крепкое"}


static func mat(id: String) -> String:
	for m in MATS:
		if id.begins_with(m + "_"):
			return m
	return ""


static func base(id: String) -> String:
	var m := mat(id)
	return id if m == "" else id.substr(m.length() + 1)


# каменное и железное на прилавке втрое дороже (27.12). Скупают и крадут их по прежней цене
static func dear(g, id: String) -> float:
	return 3.0 if g.GOODS[id]["kind"] == "weapon" and id != "shield" and mat(id) != "wood" else 1.0


# картинка: у дерева и камня с пометкой, Pix перекрасит
static func spr(g, id: String, it = null) -> String:
	var m := mat(id)
	if g.Svoe.mine(g, it):      # собранное самим вором: свой вид (svoe.gd)
		m = g.Svoe.mat(g, id, it)
	return String(g.WEAPONS[id]["spr"]) + ("" if m == "" else "@" + m)


# ---------- у кого какое ----------

static func mat_of(g, e) -> String:
	if e.mat == "?":
		e.mat = _roll(g, e)
	return e.mat


static func _roll(g, e) -> String:
	if e.boss != "" or e.straw or e.job.has("bossy"):
		return ""
	var luck: int = posmod(hash(e.net) if e.net != 0 else hash(Vector2i((e.pos / 24.0).round())), 100)
	if g.town == null:
		if g.houses.on:      # в доме и в зале босса карты города нет, а стража всё равно городская
			return "stone" if g.houses.home.get("cell", "") == "slums" and luck >= 40 else "wood"
		if g.lvl == null or g.lvl.key != "deep":
			return ""
		return "" if luck < 25 + 10 * g.deep.floor_n else "stone"
	var n: int = g.town.cell_at(e.pos)
	if n >= 0 and g.town.cells[n]["id"] == "slums":
		return "" if luck < 40 else "stone"
	return "wood"


# что на самом деле в руке у стражника: это и выпадет
static func arm(g, e) -> String:
	var id: String = mat_of(g, e) + "_" + String(e.wid)
	return id if g.WEAPONS.has(id) else String(e.wid)


# ---------- у наковальни ----------

static func todo(g) -> Array:
	var out := []
	for m: String in ["wood", "stone", "copper", "iron"]:
		for k: String in KIN:
			if m == "iron" and not IRON.has(k) or m == "copper" and not k in COPPER:
				continue
			var rows := []
			var n := {"iron": 0, "wood": 0, "stone": 0, "copper": 0}
			for line: String in PLANS[k]:
				rows.append(line.replace("X", m.left(1)))
			var all := "".join(rows)
			for r: String in n:
				n[r] = all.count(r.left(1))
			var it := {"id": k if m == "iron" else m + "_" + k, "iron": n["iron"], "wood": n["wood"], "stone": n["stone"], "copper": n["copper"], "plan": rows, "make": true}
			if m == "iron":
				it["name"] = IRON[k]
			it["tip"] = "%s. %s" % [g.Mettle.fresh(g, it["id"], false), TIP[m]]
			if m == "copper":
				it["tip"] = "%s. Супер: %s" % [g.Mettle.fresh(g, it["id"], false), String(g.Feats.LIST[it["id"]]["tip"]).to_lower()]
			out.append(it)
	return g.Copper.todo() + out


static func room(g, id: String) -> bool:
	return id.begins_with("picks") or id.begins_with("tool_") or g.pause.fits(g, "weapon")


# готово: отмычки в запас, оружие в сумку
static func made(g, id: String, fine := 0, code := "", card := "") -> String:
	if id.begins_with("tool_"):
		return g.Copper.made(id)
	match id:
		"picks":
			g.Yard.picks += g.Picks.MADE
			return "Отмычек: %d" % g.Yard.picks
		"picks_up":
			g.Yard.pick_lv = mini(g.Picks.TOP, g.Yard.pick_lv + 1)
			g.Yard.pick_wear = 0
			return "Отмычки теперь %s" % g.Picks.NAMES[g.Yard.pick_lv]
	var top: int = g.Mettle.Made.tough(g, id, fine)
	var it := {"k": "weapon", "id": id, "dur": top, "max": top, "src": g.Svoe.src(fine, code, card)}
	g.hero.inv.append(it)
	return "%s в сумке" % g.Svoe.name_of(g, id, it)
