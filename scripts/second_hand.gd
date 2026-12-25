extends RefCounted
## Second-hand clothes: what Piilo has on its racks today, what it pays for hers and what things cost there. Everything is
## saved in Game.extra under KEY:
##
##   {"day": "2026-12-24", "racks": [what came in today], "red": the one at half of the half, "hers": [what she has sold]}
##
## A garment costs there half of what it costs new, and she gets just as much for her own. What she has sold stays on the
## racks until she buys it back, so nothing she liked is ever lost. Presents and prizes are not for sale anywhere.

const Items := preload("res://scripts/items.gd")
const KEY := "piilo_shop"
## So many garments come in each day.
const MANY := 14


## The shop's book, put right if something in it is missing or odd. A new day brings other clothes.
static func book(extra: Dictionary, today: String, kind: String, has: Callable) -> Dictionary:
	var it: Variant = extra.get(KEY)
	if typeof(it) != TYPE_DICTIONARY:
		it = {}
		extra[KEY] = it
	it["hers"] = _known(it.get("hers"))
	it["racks"] = _known(it.get("racks"))
	if it.get("day") != today or it.get("kind") != kind or it["racks"].is_empty():
		it["day"] = today
		it["kind"] = kind
		it["racks"] = _come_in(today, kind, has, it["hers"])
		it["red"] = it["racks"][it["racks"].size() / 2] if not it["racks"].is_empty() else ""
	return it


## Only garments that there are, each once.
static func _known(list: Variant) -> Array:
	var good := []
	if typeof(list) == TYPE_ARRAY:
		for id: Variant in list:
			if typeof(id) == TYPE_STRING and takes(id) and not id in good:
				good.append(id)
	return good


## Would Piilo buy this? Clothes yes, but no presents, no prizes and nothing one flies with.
static func takes(id: String) -> bool:
	var it: Dictionary = Items.ITEMS.get(id, {})
	return it.has("wear") and int(it.get("price", 0)) > 0 and not it.get("gift", false) and not it.get("gadget", false)


## What it costs there, and what she gets for it.
static func price(id: String) -> int:
	return maxi(1, ceili(int(Items.ITEMS[id]["price"]) * 0.5))


## What it costs today: the one with the red tag only half of that.
static func cost(id: String, book_now: Dictionary) -> int:
	return maxi(1, ceili(price(id) * 0.5)) if id == book_now.get("red", "") and not id in book_now["hers"] else price(id)


## The clothes that have come in today: some of everything, for a child of this kind, and nothing she has.
static func _come_in(today: String, kind: String, has: Callable, hers: Array) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(today)
	var parts := ["dress", "shirt", "legs", "jacket", "feet", "head", "shirt", "dress", "legs", "head", "neck", "jacket", "feet", "glasses", "socks", "shirt", "dress"]
	var list := []
	for part: String in parts:
		if list.size() >= MANY:
			break
		var fit := Items.clothes_for(part).filter(func(id: String) -> bool:
			return takes(id) and Items.ITEMS[id].get("for", kind) == kind and not id in list and not id in hers and not has.call(id))
		if not fit.is_empty():
			list.append(fit[dice.randi() % fit.size()])
	return list


## Her own clothes that Piilo would take, in the order of the racks at home.
static func to_sell(kind: String, has: Callable) -> Array:
	var list := []
	for index in Items.WARDROBE.size():
		for id: String in Items.on_rack(index, kind):
			if has.call(id) and takes(id):
				list.append(id)
	return list
