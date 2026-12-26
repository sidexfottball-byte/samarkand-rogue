extends RefCounted
# Что закалить (27.12): кузнец в городе и кузнец на привале берут любую вещь: своё и чужое оружие, что при тебе, и свою броню.
const PER := 4          # вещей на странице: в окно разговора влезает шесть ответов


static func things(g) -> Array:
	return g.smithy.own(g) + g.Talents.suits(g)


static func step(g, id: String) -> int:
	return g.Talents.lv(id) if g.Suits.KINDS.has(id) else int(g.smithy.temper.get(id, 0))


static func title(g, id: String) -> String:
	return String(g.CLOTHES[id]["name"]) if g.Suits.KINDS.has(id) else String(g.runes.title(g, id))


# show(id) — разговор об одной вещи, back() — назад к кузнецу
static func choose(g, show: Callable, back: Callable, page := 0) -> Dictionary:
	var list := things(g)
	var pages := ceili(list.size() / float(PER))
	page = posmod(page, maxi(1, pages))
	var opts := []
	for id: String in list.slice(page * PER, page * PER + PER):
		opts.append({"t": title(g, id), "sub": "готово" if step(g, id) >= g.smithy.TOP else "ступень %d из %d" % [step(g, id), g.smithy.TOP], "act": func(): return show.call(id)})
	if pages > 1:
		opts.append({"t": "Ещё вещи", "sub": "%d / %d" % [page + 1, pages], "act": func(): return choose(g, show, back, page + 1)})
	opts.append({"t": "Назад", "act": func(): return back.call()})
	return {"line": "Что закалим? Клади на наковальню любую вещь.", "opts": opts}


# броня: pay(монеты, железо, дело) платит так, как принято у этого кузнеца
static func suit(g, id: String, pay: Callable, back: Callable, deep := false) -> Dictionary:
	var n := step(g, id)
	var opts := []
	if n < g.smithy.TOP:
		var price: int = g.smithy.STEP_COINS[n]
		var iron: int = g.smithy.STEP_IRON[n]
		var steel: int = g.Yard.have(g, "iron")
		var purse: int = g.hero.coins if deep else g.Yard.have(g, "coins")
		var it := {"t": "Укрепить: %s, ступень %d" % [title(g, id).to_lower(), n + 1], "sub": "%d монет, железо %d/%d" % [price, steel, iron], "act": func():
			pay.call(price, iron, func(): g.Talents.armor[id] = n + 1)
			g._sfx("quench", null, 0.0)
			if not deep:
				g._save()
			return suit(g, id, pay, back, deep)}
		if steel < iron:
			it["off"] = "Железа мало: нужно %d, у тебя %d." % [iron, steel]
		elif purse < price:
			it["off"] = "Монет не хватает."
		opts.append(it)
	opts.append({"t": "Назад", "act": func(): return back.call()})
	return {"line": "%s: ступень %d из %d. Каждая ступень: броня чаще держит удар." % [title(g, id), n, g.smithy.TOP], "opts": opts}
