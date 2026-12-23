extends Node
## Pictures and the test of the clothes (clothes*.gd, outfit.gd, outfit/shapes.gd, clothes_sets.gd).
##
## For the studio (--make=res://scripts/tests/vaatteet.gd:NAME --with=word,word):
##   fresh   the new garments for one part of the body, each on a child: fresh --with=girl,dress,0,20 (from which, how many), then
##           what they do ("run", "sit" ... as in sankari.gd) and other words: fresh --with=boy,head,0,20,stand,hair:afro (--row --across=10)
##   sets    the sets, whole: sets --with=girl,run
##           what they do when it is all on, at 0.4 of it: sets --with=girl,delight,0.4
##   mixes   random children in random clothes: mixes --with=boy,20,3,run (how many, which throw, what they do)

const Hero := preload("res://scripts/tests/sankari.gd")
const Look := preload("res://scripts/look.gd")
const Outfit := preload("res://scripts/outfit.gd")
const Clothes := preload("res://scripts/clothes.gd")
const Items := preload("res://scripts/items.gd")
const Sets := preload("res://scripts/clothes_sets.gd")
const Hud := preload("res://scripts/hud.gd")


static func _fresh(kind: String, part: String) -> Array:
	var ids := []
	for list: Dictionary in [Clothes.Girls.CLOTHES if kind == "girl" else Clothes.Boys.CLOTHES, Clothes.Both.CLOTHES]:
		ids.append_array(list.keys().filter(func(id: String) -> bool: return list[id]["wear"] == part))
	return ids


static func fresh(kind := "girl", part := "dress", from := "0", many := "20", what := "stand", a := "", b := "", c := "") -> Dictionary:
	var row := {}
	for id: String in _fresh(kind, part).slice(int(from), int(from) + int(many)):
		var words := ["kind:" + kind, "wear:" + id, a, b, c]
		if part == "shirt" and a == "":
			words.append("wear:legs_jeans")
		row[id] = Hero._made(words)
		row[id].ready.connect(Hero._do.bind(row[id], what))
	return row


static func sets(kind := "girl", what := "stand", part := "0.5") -> Dictionary:
	var row := {}
	for name: String in Sets.SETS:
		var pieces: Array = Sets.SETS[name]["wear"]
		if not pieces.all(func(id: String) -> bool: return Items.ITEMS[id].get("for", kind) == kind):
			continue
		row[name] = Hero._made(["kind:" + kind] + pieces.map(func(id: String) -> String: return "wear:" + id))
		if what == "delight":
			var long: float = Sets.SETS[name]["long"]
			row[name].ready.connect(row[name].pose_as.bind(func(_t: float, _girl: Node3D) -> Dictionary: return Sets._pose(Sets.SETS[name]["does"], float(part) * long, long, 1.0)))
		else:
			row[name].ready.connect(Hero._do.bind(row[name], what))
	return row


static func mixes(kind := "girl", many := "20", throw := "1", what := "stand") -> Dictionary:
	seed(int(throw))
	var row := {}
	for i in int(many):
		var look := Look.random(kind)
		var words := []
		for part: String in look:
			words.append("%s:%s" % [part, look[part]])
		var parts := ["dress"] if randf() < 0.45 else ["shirt", "legs"]
		for part: String in ["jacket", "head", "glasses", "neck", "necklace", "hands", "feet", "socks", "pack"]:
			if randf() < 0.42:
				parts.append(part)
		for part: String in parts:
			var ids := Items.clothes_for(part).filter(func(id: String) -> bool: return Look.suits(id, look))
			words.append("wear:" + str(ids.pick_random()))
		row[str(i)] = Hero._made(words)
		row[str(i)].ready.connect(Hero._do.bind(row[str(i)], what))
	return row


# ------------------------------------------------------------ the test (tests.sh vaatteet only --test=vaatteet)

func run(dev: Node, _space: Node) -> void:
	_test_lists(dev)
	await _test_costumes(dev)
	await _test_shop(dev)
	await _test_weight(dev)
	await _test_legs(dev)  # (the last one: it puts things of its own among the items)


## What is sold, when it comes, and what others give.
func _test_lists(dev: Node) -> void:
	var fresh := {}
	for list: Dictionary in [Clothes.Girls.CLOTHES, Clothes.Boys.CLOTHES, Clothes.Both.CLOTHES]:
		for id: String in list:
			dev._check(not fresh.has(id) and not Clothes.CLOTHES.has(id), "%s is there only once" % id)
			fresh[id] = list[id]
	dev._check(fresh.size() >= 130 and Clothes.Girls.CLOTHES.size() >= 45 and Clothes.Boys.CLOTHES.size() >= 40 and Clothes.Both.CLOTHES.size() >= 45,
			"enough clothes: %d for girls, %d for boys, %d for both" % [Clothes.Girls.CLOTHES.size(), Clothes.Boys.CLOTHES.size(), Clothes.Both.CLOTHES.size()])
	var wrong := []
	for id: String in fresh:
		var item: Dictionary = Items.ITEMS[id]
		if not item.has("photo") or item.get("price", 0) < 4 or item["price"] > 40 or item.get("bought", "") == "" or item["name"].length() > 30:
			wrong.append(id)
	dev._check(wrong.is_empty(), "every garment has a picture, a price from 4 to 40 and words (%s)" % [wrong])
	var names := {}
	for id: String in Clothes.all():
		names.get_or_add(Items.ITEMS[id]["name"], []).append(id)
	dev._check(names.values().all(func(ids: Array) -> bool: return ids.size() == 1), "no two have the same name (%s)" % [names.values().filter(func(ids: Array) -> bool: return ids.size() > 1)])
	var seen := {}
	wrong = []
	for i in Sets.COMES.size():
		for id: String in Sets.COMES[i]:
			if seen.has(id) or not Items.ITEMS.has(id) or not Items.ITEMS[id].has("wear"):
				wrong.append(id)
			seen[id] = i
	dev._check(wrong.is_empty(), "what comes later is real and comes once (%s)" % [wrong])
	var gifts := []
	wrong = []
	for from: String in Sets.GIFTS:
		for id: String in Sets.GIFTS[from]:
			if id in gifts or not Items.ITEMS.get(id, {}).get("gift", false):
				wrong.append(id)
			gifts.append(id)
	for id: String in fresh:
		if fresh[id].get("gift", false) and not id in gifts:
			wrong.append(id)
	dev._check(wrong.is_empty() and gifts.size() >= 20, "%d presents, and every one of them is a present in clothes_*.gd too (%s)" % [gifts.size(), wrong])
	for kind: String in ["girl", "boy"]:
		var many := []
		for wave in Sets.COMES.size() + 1:
			many.append(Clothes.all().keys().filter(func(id: String) -> bool:
				return Items.ITEMS[id].get("for", kind) == kind and not Items.ITEMS[id].get("gift", false) and Sets.comes(id) == wave).size())
		dev._check(many[0] >= 55 and many[0] <= 95 and many.slice(1).all(func(n: int) -> bool: return n >= 5), "the shop has %s for a %s, first and then after each story" % [many, kind])
	dev._check(Sets.arrived({}) == 0 and Sets.arrived({"rocket_fixed": true, "mars": 4.0, "race": 2}) == 2 and Sets.arrived({"shop_days": {"day": "x", "many": 6.0}}) == 3, "clothes come with stories, or with days")
	var extra := {}
	for day: String in ["a", "a", "b", "c", "c"]:
		Sets.come_in(extra, day)
	dev._check(int(extra["shop_days"]["many"]) == 2, "days are counted once each")
	dev._check(Sets.gift("fishing", "boy", func(id: String) -> bool: return id == "glasses_goggles") == "shoes_flippers", "a present is something she does not have")


## Every costume is made of clothes one child can wear together, and its wearer does something that ends.
func _test_costumes(dev: Node) -> void:
	dev._check(Sets.SETS.size() >= 12, "%d costumes" % Sets.SETS.size())
	for name: String in Sets.SETS:
		var on := {}
		var kinds := {}
		for id: String in Sets.SETS[name]["wear"]:
			Game.put_in(on, id)
			kinds[Items.ITEMS[id].get("for", "both")] = true
		var kind := "boy" if kinds.has("boy") else "girl"
		var fits: bool = not (kinds.has("boy") and kinds.has("girl")) and on.size() == Sets.SETS[name]["wear"].size()
		var child := Hero._made(["kind:" + kind])
		dev.add_child(child)
		child.set_process(false)
		child.set_outfit(on)
		child._process(0.016)
		var glad: bool = child.delight()
		for i in int(Sets.SETS[name]["long"] * 30.0) + 20:
			child._process(1.0 / 30.0)
		dev._check(fits and Sets.whole(on) == name and glad and not child._posture.is_valid(), "the costume of the %s is whole and its wearer glad" % name)
		on.erase(on.keys()[0])
		dev._check(Sets.whole(on) == "", "and without a piece it is not")
		child.free()
	await dev.get_tree().process_frame


## No leg comes through any skirt. (sankari.gd has the same with only the worst; this one names them all.)
func _test_legs(dev: Node) -> void:
	var bad := []
	for part: String in Outfit.Shapes.STYLES:
		for style: String in Outfit.Shapes.STYLES[part]:
			var row := Outfit.style_of(part, {"style": style}, false)
			if not row.has("skirt") or float(row["skirt"]["rest"]) > 0.9:
				continue
			for what: String in ["run", "sit", "slide", "bike", "tuck"]:
				var girl := Hero._tries_on([], part, style, 0)
				dev.add_child(girl)
				girl.set_process(false)
				Hero._do(girl, what)
				var worst := 0.0
				for i in 80:
					girl._process(1.0 / 60.0)
					if i == 79 or (what == "run" and i > 40 and i % 5 == 0):
						worst = maxf(worst, Hero.poking(girl))
				if worst > 0.008:
					bad.append("%s %s %d" % [style, what, worst * 1000.0])
				girl.free()
			await dev.get_tree().process_frame
	dev._check(bad.is_empty(), "no leg comes through the new skirts (%s)" % ", ".join(bad))


## The clothes shop: what has come since the last time hangs first on its rack, and the rack has a star until it is seen.
func _test_shop(dev: Node) -> void:
	var tree := dev.get_tree()
	var hud: Node = tree.root.find_child("Hud", true, false)
	var before := Game.wearing.duplicate()
	var had := Game.extra.duplicate(true)
	var coins := Game.coins
	for key: String in ["racks_seen", "shop_days", "rocket_fixed"] + Sets.STORIES.keys():
		Game.extra.erase(key)
	Game.wearing.clear()
	Game.shop_requested.emit("clothes")
	await dev._ticks(3)
	var stars := func() -> int: return hud._shelves._racks.filter(func(rack: Button) -> bool: return rack.get_children().any(func(one: Node) -> bool: return one is Hud.Shelves.NewStar and not one.is_queued_for_deletion())).size()
	dev._check(stars.call() == 0, "the first time there are no stars")
	var first: Array = hud._shelves.tiles.map(func(tile: Control) -> String: return tile.kind)
	await dev._pad(JOY_BUTTON_B)
	await dev._ticks(20)
	Game.extra["rocket_fixed"] = true
	Game.extra["mars"] = 4
	Game.shop_requested.emit("clothes")
	await dev._ticks(3)
	var many: int = stars.call()
	dev._check(many >= 4, "after two stories %d racks have a star" % many)
	hud._show_rack(Items.rack_of("jacket"))
	await dev._ticks(2)
	var now: Array = hud._shelves.tiles.map(func(tile: Control) -> String: return tile.kind)
	dev._check(now.size() > first.size() and Sets.comes(now[0]) > 0 and Sets.comes(now[-1]) == 0, "and there the new clothes hang first (%s)" % now[0])
	for i in Items.WARDROBE.size():
		hud._show_rack(i)
		await dev._ticks(1)
	dev._check(stars.call() == 0, "when she has looked at them all the stars are gone")
	# She buys a whole costume and puts it on: the child in the mirror is glad.
	Game.coins = 500
	for id: String in Sets.SETS["dino"]["wear"]:
		Game.add(id)
		Game.wear(id)
	hud._show_rack(Items.rack_of("feet"))
	await dev._ticks(6)
	dev._check(Sets.whole(Game.wearing) == "dino" and hud._shelves._mirror.girl._posture.is_valid(), "in a whole costume the child in the mirror does something")
	await dev._pad(JOY_BUTTON_B)
	await dev._ticks(20)
	dev._check(not Game.ui_open, "and the window closes")
	for id: String in Sets.SETS["dino"]["wear"]:
		Game.counts.erase(id)
	Game.wearing.clear()
	Game.wearing.merge(before)
	Game.extra = had
	Game.coins = coins
	Game.changed.emit()


## How many triangles there are in what the child has on, and that what is on the back is there over a coat too.
func _test_weight(dev: Node) -> void:
	var worst := {}
	for kind: String in ["girl", "boy"]:
		var kid := Hero.Girl.new()
		kid.look = Look.starts(kind)[0]
		dev.add_child(kid)
		kid.set_outfit({})
		var bare := _triangles(kid)
		# The heaviest garment for each part of the body...
		var heavy := {}
		var weights := {}
		for id: String in Items.ITEMS:
			var part: String = Items.ITEMS[id].get("wear", "")
			if part == "" or not Look.suits(id, kid.look):
				continue
			kid.set_outfit({part: id})
			var more := _triangles(kid) - bare
			if more > weights.get(part, -100000):
				weights[part] = more
				heavy[part] = id
		# ...and all of them at once.
		dev._check(maxi(weights["dress"], maxi(weights["jacket"], weights["head"])) < 3700, "%s: no garment is too heavy: %s" % [kind, weights])
		heavy.erase("shirt")
		heavy.erase("legs")
		heavy.erase("back")
		kid.set_outfit(heavy)
		worst[kind] = _triangles(kid)
		var lone := []
		for id: String in Items.ITEMS:
			if Items.ITEMS[id].get("wear", "") == "pack" and not Items.ITEMS[id].get("gadget", false):
				kid.set_outfit({"pack": id})
				var pieces: int = kid.outfit_pieces.size()
				kid.set_outfit({"jacket": "jacket_denim"})
				var coat: int = kid.outfit_pieces.size()
				kid.set_outfit({"pack": id, "jacket": "jacket_denim"})
				if kid.outfit_pieces.size() - coat < 1 or pieces < 1:
					lone.append(id)
		dev._check(lone.is_empty(), "%s: what is on the back is there over a coat too %s" % [kind, lone])
		kid.queue_free()
		await dev.get_tree().process_frame
	# (Two children with everything on at once are still less than one house.)
	dev._check(worst["girl"] < 36000 and worst["boy"] < 36000, "nobody is too heavy in the heaviest clothes of all: %d and %d triangles" % [worst["girl"], worst["boy"]])


static func _triangles(of: Node) -> int:
	var sum := 0
	if of is MeshInstance3D and (of as MeshInstance3D).is_visible_in_tree() and (of as MeshInstance3D).mesh != null:
		var mesh := (of as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(i)
			var index: Variant = arrays[Mesh.ARRAY_INDEX]
			sum += ((index as PackedInt32Array).size() if index != null and not (index as PackedInt32Array).is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	for child in of.get_children():
		sum += _triangles(child)
	return sum
