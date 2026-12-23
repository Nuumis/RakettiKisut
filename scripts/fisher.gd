extends RefCounted
## (kalastus) What makes her want just one more fish: how good a fisher she is and what that
## brings, what lures and luck do, the legend of each water, what lies at the bottom, and
## what the cats have ordered. Only rules and numbers; fishing.gd and the pages show them.
##
##   Fisher.rank_name(), Fisher.rank() (0 to 9), Fisher.part()     for the card and the fish book
##   Fisher.earn(Fisher.points_for(catch))      more points; tells if she got a new rank, and its gifts
##   Fisher.chance("pike", "lake", "lure_spoon", 3.0)     how likely a fish is there
##   Fisher.legend_of("lake"), Fisher.legend_ready("lake", luck)
##   Fisher.find("pond"), Fisher.take_find(id)  a boot, a crown, a message in a bottle ...
##   Fisher.orders(), Fisher.can_give(order), Fisher.give(0)       the board at the fishing shop
##
## All of it is kept in Game.extra: "fisher" = {"points", "rank" (the last one she was given),
## "orders", "met" (she has looked at them), "given" (how many), "stickers", "contests", "cups"}
## and "finds" = {id: how many}.
## Nothing of it is shown before the rocket is mended: see open().

const Items := preload("res://scripts/items.gd")
const Facts := preload("res://scripts/fishing_facts.gd")
const Gear := preload("res://scripts/gear.gd")

## The ranks: what they are called, how many points they take, and what each brings.
const RANKS := [
	{"name": "Onkija", "at": 0, "gifts": []},
	{"name": "Kohonvahti", "at": 22, "gifts": ["float_paw"]},
	{"name": "Vavanviuhtoja", "at": 55, "gifts": ["lure_feather"]},
	{"name": "Suomukaveri", "at": 100, "gifts": ["line_long"]},
	{"name": "Koukkumestari", "at": 160, "gifts": ["hat_fisher"]},
	{"name": "Kelamestari", "at": 240, "gifts": ["float_star"]},
	{"name": "Haukikuiskaaja", "at": 340, "gifts": ["line_strong"]},
	{"name": "Vesien viisas", "at": 470, "gifts": ["vest_fisher"]},
	{"name": "Kalakapteeni", "at": 640, "gifts": ["lure_gold"]},
	{"name": "Kalavelho", "at": 860, "gifts": ["float_crown", "trophy_fish"]},
]

## Points for a usual, an uncommon and a rare fish, and for the legend of a water.
const POINTS := [2, 4, 7, 25]
const FOR_FIRST := 8
const FOR_RECORD := 3
const FOR_GOLDEN := 12
const FOR_PERFECT := 1
const FOR_FIND := 3
const FOR_ORDER := 6
const FOR_CONTEST := 6

## So many kinds of the same water, or so much luck, and its legend bites.
const LEGEND_KINDS := 4
const LEGEND_LUCK := 4.0


# ------------------------------------------------------------ what she is

static func book() -> Dictionary:
	if typeof(Game.extra.get("fisher")) != TYPE_DICTIONARY:
		Game.extra["fisher"] = {}
	return Game.extra["fisher"]


## Nothing is said of ranks, luck and orders before the rocket has been mended.
static func open() -> bool:
	return bool(Game.extra.get("rocket_fixed", false))


static func points() -> int:
	var it := book()
	if not it.has("points"):
		# Somebody who has fished before all this: her fish book speaks for her.
		var many := 0
		for id: String in Game.caught():
			many += int(Game.caught()[id])
		it["points"] = Game.caught().size() * FOR_FIRST + mini(many, 40) if open() else 0
	return int(it["points"])


## The rank she has, 0 to 9.
static func rank() -> int:
	return clampi(int(book().get("rank", 0)), 0, RANKS.size() - 1)


static func rank_name(number := -1) -> String:
	return RANKS[number if number >= 0 else rank()]["name"]


## The rank that so many points are enough for.
static func rank_for(much: int) -> int:
	var best := 0
	for k in RANKS.size():
		if much >= int(RANKS[k]["at"]):
			best = k
	return best


## How far she is on her way to the next rank, 0 to 1.
static func part(much := -1) -> float:
	if much < 0:
		much = points()
	var now := rank_for(much)
	if now >= RANKS.size() - 1:
		return 1.0
	var from := float(RANKS[now]["at"])
	return clampf((much - from) / (float(RANKS[now + 1]["at"]) - from), 0.0, 1.0)


static func points_for(what: Dictionary) -> int:
	if what.get("find", false):
		return FOR_FIND
	var much: int = POINTS[clampi(int(what.get("rare", 0)), 0, 3)]
	if what.get("first", false):
		much += FOR_FIRST
	elif what.get("record", false):
		much += FOR_RECORD
	if what.get("golden", false):
		much += FOR_GOLDEN
	if what.get("perfect", false):
		much += FOR_PERFECT
	return much


## She gets points, and perhaps a new rank with its gifts. Gives {"got", "before", "now" (points),
## "from", "to" (parts of the way, for the strip on the card), "rank_up", "rank", "name", "gifts"}.
static func earn(much: int) -> Dictionary:
	var it := book()
	var before := points()
	var was := rank()
	var now := before + much
	it["points"] = now
	var told := {"got": much, "before": before, "now": now, "from": part(before) if rank_for(before) == was else 0.0, "to": part(now), "rank_up": false, "rank": was, "name": rank_name(was), "gifts": []}
	if not open():
		return told
	var higher := rank_for(now)
	if higher <= was:
		return told
	it["rank"] = higher
	told["rank_up"] = true
	told["rank"] = higher
	told["name"] = rank_name(higher)
	for k in range(was + 1, higher + 1):
		for id: String in RANKS[k]["gifts"]:
			if Items.ITEMS.has(id) and not Game.has(id):
				_give(id)
				told["gifts"].append(id)
	return told


## Points that are not for a catch: her next catch shows them, and the new rank if there is one.
static func add_points(much: int) -> void:
	book()["points"] = points() + much


## A gift. A new lure goes on her line, if there is none yet (and a new float always: see Game.add).
static func _give(id: String) -> void:
	Game.add(id)
	if Items.ITEMS[id].has("lure") and Game.lure() == "":
		Game.set_lure(id)


# ------------------------------------------------------------ rods and lines

## Metres that her rod and her lines add to how far she can throw.
static func reach() -> float:
	var more := float(Game.rod_stats().get("reach", 0.0))
	for id: String in Gear.GEAR:
		if Gear.GEAR[id].has("reach") and Game.has(id):
			more += float(Gear.GEAR[id]["reach"])
	return more


## Her rod as the fight feels it: {"reel", "hold", "rare"}.
static func rod() -> Dictionary:
	var it := Game.rod_stats().duplicate()
	for id: String in Gear.GEAR:
		if Game.has(id):
			it["hold"] = float(it["hold"]) * float(Gear.GEAR[id].get("hold", 1.0))
			it["reel"] = float(it["reel"]) * float(Gear.GEAR[id].get("reel", 1.0))
	return it


## Which float hangs on her line: the name of its shape, "" for the plain one.
static func float_kind() -> String:
	return str(Items.ITEMS[float_id()].get("float", ""))


## The same as an item of gear.gd.
static func float_id() -> String:
	var id := str(Game.extra.get("float", ""))
	return id if Items.ITEMS.has(id) and Items.ITEMS[id].has("float") and Game.has(id) else "float_plain"


static func set_float(id: String) -> void:
	Game.extra["float"] = id if id != "float_plain" else ""
	Game.changed.emit()
	Game.save_game()


## All floats she has besides the plain one.
static func floats() -> Array:
	return Gear.GEAR.keys().filter(func(id: String) -> bool: return Gear.GEAR[id].has("float") and Game.has(id))


# ------------------------------------------------------------ which fish

## What a lure says about `what` (see gear.gd), 1 if it says nothing.
static func lure_says(lure: String, what: String) -> float:
	if lure == "" or not Items.ITEMS.has(lure):
		return 1.0
	return float((Items.ITEMS[lure].get("lure", {}) as Dictionary).get(what, 1.0))


## Does this fish come for this lure?
static func likes(id: String, lure: String) -> bool:
	return lure != "" and (lure in Facts.of(id)["likes"] or lure_says(lure, id) > 1.0)


## How likely the fish `id` is in a water of this kind; 0 if it does not live there. Legends
## are not among them: they come when they like.
static func chance(id: String, kind: String, lure := "", luck := 0.0) -> float:
	var info := Facts.of(id)
	var much := float((info["waters"] as Dictionary).get(kind, 0.0))
	var rare := int(info["rare"])
	if much <= 0.0 or rare >= 3:
		return 0.0
	much *= maxf(lure_says(lure, id), 2.2 if lure != "" and lure in info["likes"] else 0.0)
	var middle: float = (float(info["cm"][0]) + float(info["cm"][1])) * 0.5
	if middle < 28.0:
		much *= lure_says(lure, "small")
	elif middle > 60.0:
		much *= lure_says(lure, "big")
	if rare > 0:
		much *= lure_says(lure, "rare") * (1.0 + luck * 0.13 * rare)
	if info["escape"]:
		much *= float(Game.rod_stats()["rare"])
	return much


## So many fish since the last one of a new kind: the longer, the likelier it is that one comes.
static var nothing_new := 0


## A fish for this water, by chance.
static func pick(kind: String, lure := "", luck := 0.0) -> String:
	var choices := {}
	var total := 0.0
	for id: String in Facts.all():
		var much := chance(id, kind, lure, luck)
		if int(Game.caught().get(id, 0)) == 0 and open():
			much *= 2.0 + 0.35 * minf(nothing_new, 16.0)  # what she has not met yet is curious
			if int(Facts.of(id)["rare"]) == 0:
				much *= 2.0  # (kalat: she soon has met all that are common)
		if much > 0.0:
			choices[id] = much
			total += much
	var roll := randf() * total
	for id: String in choices:
		roll -= float(choices[id])
		if roll <= 0.0:
			return id
	return "fish"


## How likely it is that a fish is a golden one.
static func golden_chance(lure := "", luck := 0.0) -> float:
	return (0.02 + 0.005 * luck) * lure_says(lure, "golden")


# ------------------------------------------------------------ the legends

## The legend of a water, or "" if it has none.
static func legend_of(kind: String) -> String:
	var found := ""
	for id: String in Facts.all():
		var info := Facts.of(id)
		if int(info["rare"]) >= 3 and (info["waters"] as Dictionary).has(kind):
			if info["home"] == kind or found == "":
				found = id
	return found


## How many kinds of this water (without its legend) she has caught, and how many there are.
static func kinds(kind: String) -> Vector2i:
	var hers := 0
	var all := 0
	for id: String in Facts.all():
		var info := Facts.of(id)
		if int(info["rare"]) < 3 and (info["waters"] as Dictionary).has(kind):
			all += 1
			hers += 1 if int(Game.caught().get(id, 0)) > 0 else 0
	return Vector2i(hers, all)


## Does the legend of this water take her hook already?
static func legend_ready(kind: String, luck := 0.0) -> bool:
	if not open():
		return false
	var hers := kinds(kind)
	return hers.x >= mini(LEGEND_KINDS, maxi(hers.y - 1, 1)) or luck >= LEGEND_LUCK


# ------------------------------------------------------------ what lies at the bottom

## How often a cast brings up a thing instead of a fish; `good`: 0 to 1, how near to the bubbles.
static func find_chance(good: float, lure := "") -> float:
	return (0.04 + 0.13 * good) * lure_says(lure, "finds")


## One of the things in a water of this kind.
static func find(kind: String) -> String:
	var choices := {}
	var total := 0.0
	for id: String in Gear.FINDS:
		var often: Dictionary = Gear.FINDS[id]["often"]
		var much := float(often.get(kind, often["any"]))
		# What she has not seen yet comes sooner.
		if int(finds().get(id, 0)) == 0:
			much *= 1.7
		if much > 0.0:
			choices[id] = much
			total += much
	var roll := randf() * total
	for id: String in choices:
		roll -= float(choices[id])
		if roll <= 0.0:
			return id
	return "find_boot"


## What she has found, for the fish book: id -> how many.
static func finds() -> Dictionary:
	if typeof(Game.extra.get("finds")) != TYPE_DICTIONARY:
		Game.extra["finds"] = {}
	return Game.extra["finds"]


## She has it in her hands: writes it down and gives what is in it. Gives {"first", "count", "line",
## "coins" (how many), "item" (an id or ""), "luck"}.
static func take_find(id: String) -> Dictionary:
	var it: Dictionary = Gear.FINDS[id]
	var list := finds()
	var told := {"first": int(list.get(id, 0)) == 0, "count": int(list.get(id, 0)) + 1, "line": it["line"], "coins": 0, "item": "", "luck": float(it.get("luck", 0.0)), "bottle": bool(it.get("bottle", false))}
	list[id] = told["count"]
	for gift: String in it.get("gives", []):
		if Items.ITEMS.has(gift) and not Game.has(gift):
			told["item"] = gift
			_give(gift)
			break
	if told["item"] == "" and not told["bottle"]:
		told["coins"] = randi_range(int(it["coins"][0]), int(it["coins"][1]))
		Game.coins += int(told["coins"])
	return told


# ------------------------------------------------------------ what the cats have ordered

## Who they are: what their faces look like (fur, face, ears or marks) and what they write.
const GIVERS := [
	{"name": "Mummo Mirja", "fur": Color("d9d3c4"), "face": Color("fffbe2"), "mark": Color("a59f90"), "glasses": true,
			"says": ["Keitän keittoa koko kylälle.", "Paistan ne voissa.", "Vieraita tulossa!", "Teen kalapiirakkaa."]},
	{"name": "Mirri", "fur": Color("ea9550"), "face": Color("f4f0bb"), "mark": Color("c06a3a"),
			"says": ["Retkieväät loppuivat!", "Illalla grillataan.", "Maha kurnii, miau!"]},
	{"name": "Nöpö", "fur": Color("bdb7a8"), "face": Color("fffbe2"), "mark": Color("8f96a6"),
			"says": ["Yksi minulle ja loput kaverille.", "Pikkuisen on nälkä...", "Lupasin yllättää äidin."]},
	{"name": "Unikki", "fur": Color("57505f"), "face": Color("8f96a6"), "mark": Color("3b3546"),
			"says": ["Yöpalaa, haukotus...", "Näin tästä unta.", "Herätä, kun tulet!"]},
	{"name": "Opettaja Aatto", "fur": Color("7a5340"), "face": Color("f4f0bb"), "mark": Color("4c2e20"), "glasses": true,
			"says": ["Näytän sen koululaisille.", "Tutkimme suomuja!", "Mittaamme sen viivaimella."]},
	{"name": "Taiteilija Tuuli", "fur": Color("fffbe2"), "face": Color("fffbe2"), "mark": Color("ee8a8a"),
			"says": ["Maalaan siitä kuvan.", "Millainen ihana väri!", "Se saa istua mallina."]},
	{"name": "Leipuri Pulla", "fur": Color("efe3ae"), "face": Color("fffbe2"), "mark": Color("b08a62"),
			"says": ["Kalakukko on uunissa!", "Uusi resepti, miau!", "Taikina jo nousee."]},
	{"name": "Pikku-Tirri", "fur": Color("c06a3a"), "face": Color("fffbe2"), "mark": Color("6b432d"),
			"says": ["Synttärit!", "Haluan sen akvaarioon.", "Onko sillä nimi?"]},
]
const STICKERS := ["paw", "heart", "star", "fish", "sun", "flower", "moon", "boat", "apple", "bee", "cake", "drop"]
## The waters of the home planet; the others count once she has caught something there.
const HOME_WATERS := ["pond", "river", "lake", "forest", "magic", "night"]
## What a cat gives for every third order besides the coins: the first of these she has not.
const THANKS := ["lure_worm", "float_heart", "lure_fly", "float_berry", "lure_spoon", "float_mushroom", "lure_cheese", "float_boat"]
const TREATS := ["bun", "blueberry", "strawberry", "candy"]


## The three notes on the board: {"who" (number of the giver), "says", "fish", "many", "over" (cm, or 0), "coins", "item"}.
static func orders() -> Array:
	var it := book()
	if typeof(it.get("orders")) != TYPE_ARRAY:
		it["orders"] = []
	var list: Array = it["orders"]
	# (A fish that is no longer there cannot be ordered.)
	for k in range(list.size() - 1, -1, -1):
		if typeof(list[k]) != TYPE_DICTIONARY or not Facts.all().has(str(list[k].get("fish", ""))) or int(list[k].get("who", 0)) >= GIVERS.size():
			list.remove_at(k)
	while list.size() < 3:
		list.append(_new_order(list))
	return list


## How many orders she has filled.
static func given() -> int:
	return int(book().get("given", 0))


static func stickers() -> Array:
	if typeof(book().get("stickers")) != TYPE_ARRAY:
		book()["stickers"] = []
	return book()["stickers"]


## Has she the fish for it?
static func can_give(order: Dictionary) -> bool:
	var id: String = order["fish"]
	if Game.count(id) < int(order["many"]):
		return false
	var over := float(order.get("over", 0.0))
	return over <= 0.0 or Game.longest_in_bag(id) >= over


## Does a fish that she has just caught go to one of the cats? Gives the number of the order, or -1.
static func ordered(id: String, cm: float) -> int:
	if not open() or not book().get("met", false):
		return -1  # (she has not looked at the board yet: ui_orders.gd)
	var list := orders()
	for k in list.size():
		if list[k]["fish"] == id and cm >= float(list[k].get("over", 0.0)) and Game.count(id) <= int(list[k]["many"]):
			return k
	return -1


## She gives the fish of order number `k`; another note takes its place. Gives {"coins", "item", "sticker"}.
static func give(k: int) -> Dictionary:
	var list := orders()
	var order: Dictionary = list[k]
	if not can_give(order):
		return {}
	Game.take_fish(order["fish"], int(order["many"]), float(order.get("over", 0.0)))
	var it := book()
	it["given"] = given() + 1
	var sticker: int = (given() * 5 + randi() % 3) % STICKERS.size()
	stickers().append(sticker)
	var told := {"coins": int(order["coins"]), "item": str(order.get("item", "")), "sticker": sticker}
	Game.coins += int(order["coins"])
	if told["item"] != "" and Items.ITEMS.has(told["item"]) and (Items.ITEMS[told["item"]].get("stack", false) or not Game.has(told["item"])):
		_give(told["item"])
	else:
		told["item"] = ""
	add_points(FOR_ORDER)
	list[k] = {}
	var others := list.filter(func(one: Dictionary) -> bool: return not one.is_empty())
	list[k] = _new_order(others, int(order["who"]))
	Game.changed.emit()
	Game.save_game()
	return told


## Waters she knows the way to.
static func known_waters() -> Array:
	var list := HOME_WATERS.duplicate()
	for id: String in Game.caught():
		for kind: String in Facts.of(id)["waters"]:
			if not kind in list and (Facts.of(id)["waters"] as Dictionary).size() == 1:
				list.append(kind)
	return list


static func _new_order(others: Array, not_him := -1) -> Dictionary:
	var done := given()
	var waters := known_waters()
	# The first ones are the easiest: a couple of usual fish from the ponds.
	var hardest := 0 if done < 2 else (1 if Game.best_rod() in ["", "rod"] or done < 6 else 2)
	var taken := others.map(func(one: Dictionary) -> String: return one["fish"])
	var list := []
	for id: String in Facts.all():
		var info := Facts.of(id)
		if info["keep"] or int(info["rare"]) > hardest or id in taken or (info["escape"] and Game.best_rod() in ["", "rod"]):
			continue
		var most := 0.0
		for kind: String in info["waters"]:
			if kind in waters and (done >= 2 or kind in ["pond", "river", "lake"]):
				most = maxf(most, float(info["waters"][kind]))
		if most > (2.0 if int(info["rare"]) == 0 else 0.3):
			list.append(id)
	var id: String = list.pick_random() if not list.is_empty() else "fish"
	var info := Facts.of(id)
	var rare := int(info["rare"])
	var over := 0.0
	var many := 1
	if done >= 1 and randf() < 0.35:
		# A big one: longer than so much, which more than every third of them is.
		over = snappedf(lerpf(float(info["cm"][0]), float(info["cm"][1]), randf_range(0.36, 0.48)), 5.0 if float(info["cm"][1]) >= 40.0 else 1.0)  # (kalat: a minnow is never 10 cm)
	elif rare == 0:
		many = randi_range(1, 2) if done < 2 else randi_range(2, 3)
	elif rare == 1:
		many = randi_range(1, 2)
	var who := randi() % GIVERS.size()
	for tries in 20:
		if who != not_him and not others.any(func(one: Dictionary) -> bool: return int(one["who"]) == who):
			break
		who = (who + 1) % GIVERS.size()
	var order := {"who": who, "says": randi() % (GIVERS[who]["says"] as Array).size(), "fish": id, "many": many, "over": over,
			"coins": int(ceilf(float(info["sell"]) * many * 1.6)) + (8 if over > 0.0 else 3), "item": ""}
	# Every third brings a thing as well.
	if (done + others.size()) % 3 == 2:
		for gift: String in THANKS:
			if Items.ITEMS.has(gift) and not Game.has(gift) and not others.any(func(one: Dictionary) -> bool: return one.get("item", "") == gift):
				order["item"] = gift
				break
		if order["item"] == "":
			var treat: String = TREATS.pick_random()
			order["item"] = treat if Items.ITEMS.has(treat) else ""
	return order
