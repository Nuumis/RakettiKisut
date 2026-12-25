extends RefCounted
## Piilo, the second-hand shop on the mushroom planet: walking in and round in it, selling and buying clothes, the long job
## Santtu and Jenni give, and the mouse that hides. In parts, to run side by side: --test=piilo --part=1 (the house) to 4.
## stage() sets things up for pictures.

const SecondHand := preload("res://scripts/second_hand.gd")
const Items := preload("res://scripts/items.gd")
const Talot := preload("res://scripts/tests/talot.gd")
const Shop := preload("res://scripts/shop_piilo.gd")
const Job := preload("res://scripts/piilo_quest.gd")

var dev: Node
var space: Node
var world: Node3D
var shop: Node3D
var girl: CharacterBody3D
var help := Talot.new()


func run(the_dev: Node, the_space: Node) -> void:
	dev = the_dev
	space = the_space
	world = space.here
	girl = space.player
	help.dev = dev
	help.space = space
	help.girl = girl
	shop = world.shops["piilo"]
	var part := int(dev._args.get("part", 0))
	if part in [0, 1]:
		_free_ground()
		await _walk_in()
		await _mouse()
	if part in [0, 2]:
		await _shopping()
		_places()
		await _first_part()
	if part in [0, 3]:
		await _second_part()
	if part in [0, 4]:
		await _old_saves()
		await _home()
	if part == 5:
		await _real_saves()


## Nothing of the planet stands in the shop, and its floor is above the ground.
func _free_ground() -> void:
	var least := 99.0
	for x in 21:
		for z in 13:
			var at := Vector3(lerpf(-8.5, 6.0, x / 20.0), 0.0, lerpf(-4.0, 4.1, z / 12.0))
			if Shop.where(at) > 0:
				least = minf(least, 0.3 - shop.to_local(world.planet.ground_point(shop.to_global(at).normalized())).y)
	dev._check(least > 0.03, "the floor is over the ground everywhere (%.2f m)" % least)
	var most := -99.0
	for at: Vector2 in [Vector2(-8.6, -2.4), Vector2(-8.6, 2.1), Vector2(6.1, 4.2), Vector2(-6.1, 4.2), Vector2(6.1, -4.1), Vector2(-6.1, -4.1)]:
		most = maxf(most, -shop.to_local(world.planet.ground_point(shop.to_global(Vector3(at.x, 0.0, at.y)).normalized())).y - (1.5 if at.x < -8.0 else 1.1))
	dev._check(most < 0.0, "and its foot reaches down to the ground at every corner (%.2f m to spare)" % -most)
	var cost: Vector2i = help._cost(shop)
	dev._check(cost.x < 110 and cost.y < 260000, "the shop with all in it is %d draws and %d triangles" % [cost.x, cost.y])
	help._tell("piilo", shop)
	var inside := []
	for it in world.get_children():
		if it is Node3D and it != shop and it.global_position.length() > 20.0:
			var at: Vector3 = shop.to_local(it.global_position)
			if absf(at.y) < 4.0 and shop.plot.grow(0.4).has_point(Vector2(at.x, at.z)):
				inside.append("%s (%.1f, %.1f)" % [it.name, at.x, at.z])
	dev._check(inside.is_empty(), "nothing big of the planet stands where the shop is %s" % [inside])


func _walk_in() -> void:
	var held := []
	for k in 6:
		var x: float = Shop.DOOR + [-0.55, 0.0, 0.55][k % 3]
		help.put_in(space, shop, Vector3(x, 0.1, -7.6), Vector3(x, 0.0, 0.0))
		await help._wait(0.15)
		if not await help._walk(shop, Vector3(clampf(x, 2.2, 2.8), 0.0, -3.0), 2.8 if k < 3 else 1.8, k > 2, 0.4):
			held.append("%s %.2f: %s" % ["walking" if k < 3 else "running", x, help._at(shop)])
	dev._check(held.is_empty(), "she comes in through the door wherever she aims %s" % [held])
	dev._check(await help._walk(shop, shop.spots[0], 4.0) and shop.inside, "and on to the counter (%s)" % help._at(shop))
	await help._wait(0.3)
	dev._check(shop.reach_distance(girl.global_position) < 1.2 and shop.prompt() != "", "Jenni serves her there")
	# Every way there is: behind the counter, along the painted wall, both aisles, the play corner, and through the open way into the kitchen.
	var stuck := []
	for way: Array in [[Vector3(3.4, 0, -3.35), "to the end of the counter"], [Vector3(5.2, 0, -3.35), "behind the counter"], [Vector3(5.2, 0, -2.6), "to the till"], [Vector3(5.2, 0, -3.35), "back"], [Vector3(2.4, 0, -3.35), "out of there"],
			[Vector3(2.2, 0, 0.0), "past the rows"], [Vector3(4.6, 0, 0.35), "to the painted wall"], [Vector3(2.3, 0, 1.2), "past Santtu"], [Vector3(2.2, 0, 3.2), "to the shut door"], [Vector3(-3.9, 0, 3.3), "along the coats"], [Vector3(-3.95, 0, 1.65), "to the slide"],
			[Vector3(1.9, 0, 1.65), "between the rows"], [Vector3(1.9, 0, 0.05), "round"], [Vector3(-3.95, 0, 0.05), "back between them"], [Vector3(-5.2, 0, 0.55), "to the open way"], [Vector3(-6.7, 0, 0.55), "through it"], [Vector3(-7.4, 0, -0.6), "into the kitchen"],
			[Vector3(-6.6, 0, 1.35), "to the mirror"], [Vector3(-6.6, 0, 0.55), "back"], [Vector3(-5.0, 0, 0.45), "out of the kitchen"], [Vector3(-3.9, 0, -0.1), "past the table"], [Vector3(-3.6, 0, -1.75), "to the sofa"], [Vector3(1.6, 0, -1.75), "along the windows"], [Vector3(2.5, 0, -3.0), "to the door"]]:
		if not await help._walk(shop, way[0], 5.0, false, 0.35):
			stuck.append("%s: %s" % [way[1], help._at(shop)])
			help.put_in(space, shop, way[0] + Vector3(0, 0.4, 0), Vector3.ZERO)
			await help._wait(0.2)
	dev._check(stuck.is_empty(), "she can walk everywhere in it %s" % [stuck])
	# Through the shut doors and into the walls she cannot go.
	var through := []
	for way: Array in [[Vector3(2.5, 0.4, 3.3), Vector3(2.5, 0, 6.0)], [Vector3(4.3, 0.4, 1.9), Vector3(5.6, 0, 3.6)], [Vector3(-6.6, 0.4, 1.0), Vector3(-7.9, 0, 1.4)], [Vector3(-1.0, 0.4, -1.8), Vector3(-0.35, 0, -3.8)]]:
		help.put_in(space, shop, way[0], way[1])
		if await help._walk(shop, way[1], 1.6, false, 0.5):
			through.append(way[1])
	dev._check(through.is_empty(), "the shut doors and the walls hold her %s" % [through])
	var least := 99.0
	var hidden := []
	for place: Vector3 in [Vector3(2.4, 0.4, -1.0), Vector3(-1.0, 0.4, 0.05), Vector3(-1.0, 0.4, 1.65), Vector3(-4.0, 0.4, 0.4), Vector3(-7.0, 0.4, -0.5), Vector3(-6.6, 0.4, 1.2), Vector3(3.6, 0.4, 0.6), Vector3(5.2, 0.4, -3.2)]:
		help.put_in(space, shop, place, Vector3.ZERO)
		for turn in 6:
			space.rig.look_toward(girl.global_position + shop.global_basis * (Vector3(sin(turn * TAU / 6.0), 0.0, cos(turn * TAU / 6.0)) * 5.0))
			await help._wait(0.35)
			least = minf(least, space.rig.camera.global_position.distance_to(girl.global_position + shop.global_basis.y.normalized() * 0.8))
			var wall := _wall_between(shop.to_local(space.rig.camera.global_position), shop.to_local(girl.global_position) + Vector3(0, 0.9, 0))
			if wall != "":
				hidden.append("%s %d: %s" % [place, turn, wall])
	dev._check(least > 1.5, "whichever way she looks inside, the camera stays %.1f m away" % least)
	dev._check(hidden.is_empty(), "and no wall is ever between them %s" % [hidden])
	help.put_in(space, shop, Vector3(2.5, 0.4, -2.6), Vector3(2.5, 0.0, -9.0))
	await help._wait(0.2)
	dev._check(await help._walk(shop, Vector3(2.5, 0.0, -8.0), 4.0, true) and not shop.inside, "and out again (%s)" % help._at(shop))
	await help._wait(0.6)
	dev._check(shop._gone.count(0.0) == 8, "from outside it has all its walls")
	# Before the windows, up the other steps.
	help.put_in(space, shop, Vector3(-2.45, 0.1, -7.6), Vector3(-2.45, 0.0, 0.0))
	await help._wait(0.15)
	dev._check(await help._walk(shop, Vector3(-2.4, 0.0, -3.7), 3.0) and not shop.inside, "she can stand before the windows too (%s)" % help._at(shop))
	# The slide.
	help.put_in(space, shop, Vector3(-4.2, 0.4, 1.7), Vector3(-4.75, 0, 2.6))
	await help._wait(0.4)
	dev._check(Game._prompt.contains("Liu'u"), "by the slide the button says so (%s)" % Game._prompt)
	dev._press("interact")
	await help._wait(0.7)
	var high: float = shop.to_local(girl.global_position).y
	await help._wait(2.2)
	var at: Vector3 = shop.to_local(girl.global_position)
	dev._check(high > 0.9 and not girl.riding and at.z < 2.0 and at.y < 0.5 and shop.inside, "up she goes (%.1f m) and down she slides (%s)" % [high, help._at(shop)])


## Which wall that is still drawn stands between two places in the house, or "".
func _wall_between(eye: Vector3, at: Vector3) -> String:
	for it: Array in [["back", Vector3(-6.1, 0.3, 4.1), Vector3(6.1, 3.0, 4.1)], ["front", Vector3(1.1, 0.3, -4.0), Vector3(1.5, 3.0, -4.0)], ["front", Vector3(3.5, 0.3, -4.0), Vector3(6.1, 3.0, -4.0)], ["front", Vector3(-6.1, 0.3, -2.8), Vector3(1.1, 1.0, -2.8)],
			["left", Vector3(-6.0, 0.3, -2.9), Vector3(-6.0, 3.0, -0.3)], ["left", Vector3(-6.0, 0.3, 1.4), Vector3(-6.0, 3.0, 4.2)], ["right", Vector3(6.0, 0.3, -4.1), Vector3(6.0, 3.0, 4.2)],
			["up", Vector3(-8.5, 0.3, -2.4), Vector3(-8.5, 2.5, 2.1)], ["up", Vector3(-8.6, 0.3, -2.3), Vector3(-6.1, 2.5, -2.3)], ["porch", Vector3(-8.6, 0.3, 2.0), Vector3(-6.1, 2.5, 2.0)], ["porch", Vector3(-7.1, 0.3, 0.72), Vector3(-7.1, 2.5, 2.1)],
			["roof", Vector3(-6.1, 2.95, -4.1), Vector3(6.1, 2.95, 4.2)], ["roof", Vector3(-8.6, 2.5, -2.4), Vector3(-6.1, 2.5, 2.1)]]:
		if shop._gone[Shop.Building.PART[it[0]]] < 0.5 and AABB(it[1], it[2] - it[1]).grow(0.01).intersects_segment(eye, at):
			return it[0]
	return ""


# ------------------------------------------------------------ clothes

func _shopping() -> void:
	var hud: Node = dev.get_tree().root.find_child("Hud", true, false)
	var kind: String = Game.look()["kind"]
	for id: String in ["dress_yellow", "scarf_red"]:
		if not Game.has(id):
			Game.add(id)
	Game.coins = 100
	Game.extra.erase(SecondHand.KEY)
	help.put_in(space, shop, shop.spots[0] + Vector3(0, 0.1, 0), Vector3(3.6, 0, -0.1))
	await help._wait(0.4)
	dev._press("interact")
	await help._wait(0.5)
	dev._check(Game.ui_open and hud._window != null, "the button opens the shop")
	var book: Dictionary = Game.extra[SecondHand.KEY]
	dev._check(book["racks"].size() >= 10, "%d garments have come in today: %s" % [book["racks"].size(), book["racks"]])
	dev._check(book["racks"].all(func(id: String) -> bool: return SecondHand.takes(id) and not Game.has(id) and Items.ITEMS[id].get("for", kind) == kind), "all are for her, and none a present or hers already")
	dev._check(hud._basket.has("dress_yellow") and hud._basket.all(func(id: String) -> bool: return Game.has(id) and SecondHand.takes(id)), "her own clothes are in the basket: %s" % [hud._basket])
	# She sells her yellow dress, and it hangs there.
	var coins: int = Game.coins
	var paid := SecondHand.price("dress_yellow")
	hud._sell_used("dress_yellow", 0)
	await help._wait(0.2)
	dev._check(not Game.has("dress_yellow") and not Game.is_wearing("dress_yellow") and Game.coins == coins + paid, "she sells a dress for %d coins and it is off" % paid)
	dev._check(Game.extra[SecondHand.KEY]["hers"] == ["dress_yellow"], "it is on the racks now")
	await help._wait(0.2)
	dev._check(shop._shown_hers == ["dress_yellow"], "and she sees it hang by the wall")
	# She may have it back for the same coins.
	hud._buy_used("dress_yellow", 0)
	await help._wait(0.2)
	dev._check(Game.has("dress_yellow") and Game.coins == coins and Game.extra[SecondHand.KEY]["hers"].is_empty(), "she buys it back for just as much")
	# She buys another one, for half of what it costs new, and the red tag is half of that.
	var other: String = book["racks"].filter(func(id: String) -> bool: return id != book["red"])[0]
	var red: String = book["red"]
	dev._check(SecondHand.cost(other, book) == ceili(int(Items.ITEMS[other]["price"]) * 0.5) and SecondHand.cost(red, book) == ceili(SecondHand.price(red) * 0.5), "half the price, and the red tag half of that (%d of %d; %d of %d)" % [
			SecondHand.cost(other, book), Items.ITEMS[other]["price"], SecondHand.cost(red, book), Items.ITEMS[red]["price"]])
	coins = Game.coins
	hud._buy_used(other, 0)
	await help._wait(0.2)
	dev._check(Game.has(other) and Game.coins == coins - SecondHand.cost(other, book), "she buys %s" % other)
	Game.coins = 0
	hud._buy_used(red, 0)
	dev._check(not Game.has(red) and Game.coins == 0, "without coins nothing is sold")
	await help._close_page()
	# Tomorrow there are others, and odd books are put right.
	var next := SecondHand.book({SecondHand.KEY: {"day": "2020-01-01", "racks": ["x"], "hers": ["scarf_red", "nothing", 3]}}, "2026-12-25", kind, Game.has)
	dev._check(next["hers"] == ["scarf_red"] and next["racks"] != book["racks"] and next["racks"].size() >= 10, "tomorrow other clothes have come")
	for i in 20:
		var some := SecondHand.book({}, "day %d" % i, "boy" if i % 2 else "girl", func(_id: String) -> bool: return false)
		if some["racks"].size() < 12:
			dev._check(false, "only %d garments on day %d" % [some["racks"].size(), i])
	var all := SecondHand.book({}, "x", kind, func(_id: String) -> bool: return true)
	dev._check(all["racks"].is_empty(), "one who has everything finds empty racks, and nothing breaks")


# ------------------------------------------------------------ the job

func _forget() -> void:
	for word: String in ["piilo", "piilo_bags", "piilo_boxes", "piilo_hung", "piilo_order", "piilo_box", "piilo_again", "piilo_day", "piilo_seed"]:
		Game.extra.erase(word)
	for id: String in [Job.PRIZE, Job.PRIZE_LAST]:
		Game.owned.erase(id)
	Game.changed.emit()


func _talk_through() -> void:
	await dev._skip_talk()
	await help._wait(0.2)


## Goes to Santtu and talks with her, as the button does it.
func _to_santtu() -> void:
	help.put_in(space, shop, Vector3(2.75, 0.4, 0.55), Vector3(3.05, 0.0, 1.75))
	await help._wait(0.35)
	dev._check(Game._prompt.contains("Santtu"), "beside Santtu the button talks to her (%s)" % Game._prompt)
	dev._press("interact")
	await help._wait(0.3)
	await _talk_through()


## Before a place on the rows, on the side from which it is reached without anything else near.
func _before(row: int, hue: int) -> void:
	var at: Vector3 = Shop.place(row, hue)
	var z := at.z - 0.62 if row < 2 else at.z - 0.66
	help.put_in(space, shop, Vector3(at.x, 0.4, z), Vector3(at.x, 0.0, at.z))
	await help._wait(0.3)


## The same save again, as after quitting: what she carries comes back by itself.
func _as_after_quitting(job: Node3D) -> void:
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Game.extra))
	job.left()
	job._picked = false
	Game.extra = kept
	Game.changed.emit()
	await help._wait(0.7)


## Every garment has one place and there is room for all; what is ordered hangs there, once.
func _places() -> void:
	var most := 0
	var here := {}
	for one: Array in Job.FROM_BAGS + Job.FROM_BOXES + Job.FROM_HOME:
		var place := "%d %d" % [one[0], one[1]]
		here[place] = here.get(place, 0) + 1
		most = maxi(most, here[place])
	dev._check(here.size() == 12 and most <= 2, "she fills all 12 places, with at most %d on one" % most)
	var rack: Array = (Job.FROM_BAGS + Job.FROM_BOXES).duplicate(true)
	var all_there := true
	for one: Dictionary in Job.ORDERS:
		for it: Array in one["clothes"]:
			all_there = all_there and it in rack
			rack.erase(it)
	dev._check(all_there, "all that is ordered she has hung before")
	for list: Array in [Job.FROM_BAGS, Job.FROM_BOXES, Job.FROM_HOME]:
		var sizes := {}
		var hues := {}
		for it: Array in list:
			sizes[it[0]] = true
			hues[it[1]] = true
		dev._check(sizes.size() == 3 and hues.size() == 4, "each load has all three sizes and all four colours")
	var seeds_ok := true
	for i in 40:
		Game.extra["piilo_seed"] = i
		var some: Array = world.side_quest._extra()
		for a in some.size():
			for c in a:
				seeds_ok = seeds_ok and not (some[a][0] == some[c][0] and some[a][1] == some[c][1])
	Game.extra.erase("piilo_seed")
	dev._check(seeds_ok, "and a bag of another day has four for four places")


## Hangs everything of this load, with the wrong size and the wrong colour tried on the way.
func _hang_load(job: Node3D, called: String) -> void:
	var list: Array = job.load_now()
	var bad := []
	for i in list.size():
		await help._wait(0.35)
		if job._carrying != "garment" or job.hung() != i:
			bad.append("%d: %s, %d hang" % [i, job._carrying, job.hung()])
		if i in [1, 3]:
			var wrong := [(int(list[i][0]) + 1) % 3, list[i][1]] if i == 1 else [list[i][0], (int(list[i][1]) + 1) % 4]
			await _before(wrong[0], wrong[1])
			dev._press("interact")
			await help._wait(0.3)
			if job.hung() != i or job._carrying != "garment":
				bad.append("%d hangs in a wrong place %s" % [i, wrong])
		if i == 2:
			await _as_after_quitting(job)
			if job.hung() != i or job._carrying != "garment":
				bad.append("after quitting: %s, %d hang" % [job._carrying, job.hung()])
		await _before(list[i][0], list[i][1])
		if not Game._prompt.contains("Ripusta"):
			bad.append("%d: the button says %s" % [i, Game._prompt])
		dev._press("interact")
		await help._wait(0.35)
		if job.hung() != i + 1 and i < list.size() - 1:
			bad.append("%d does not hang in its place" % i)
	dev._check(bad.is_empty(), "%s: all %d hang where their size and colour is, and nowhere else %s" % [called, list.size(), bad])
	dev._check(job._carrying == "", "and her hands are empty")
	dev._check(job.shown == job.on_the_rows(), "what one sees on the rows is what hangs there (%d)" % job.shown.size())


func _first_part() -> void:
	var job: Node3D = world.side_quest
	_forget()
	await help._wait(0.2)
	dev._check(shop.santtu_cat._mark.text == "!" and job.step() == job.STEP.START and job._bags[0].visible and not job._boxes[0].visible, "at the start Santtu has something to ask, and two bags lie outside")
	await _to_santtu()
	dev._check(job.step() == job.STEP.BAGS, "she asks for the bags")
	for i in 2:
		help.put_in(space, shop, shop.to_local(job._bags[i].global_position) + Vector3(0.4, 0.4, 0.0), Vector3.ZERO)
		await help._wait(0.5)
	dev._check(job.brought().size() == 2 and not job._bags[0].visible and job._carrying.begins_with("bags"), "she carries both, one in each hand (%s)" % job._carrying)
	await _as_after_quitting(job)
	dev._check(job.brought().size() == 2 and job._carrying.begins_with("bags"), "also after quitting (%s)" % job._carrying)
	await _to_santtu()
	await _hang_load(job, "from the bags")
	dev._check(job.step() == job.STEP.THANKS, "then they thank her")
	var coins: int = Game.coins
	await _to_santtu()
	dev._check(job.step() == job.STEP.MORE and Game.has(Job.PRIZE) and Game.is_wearing(Job.PRIZE) and Game.coins == coins + Job.COINS, "she gets the ears of the mouse and %d coins" % (Game.coins - coins))
	# The boxes from the landing place.
	dev._check(shop.santtu_cat._mark.text == "!" and job._boxes.all(func(it: Node3D) -> bool: return it.visible), "and there is more to do: three boxes stand by the landing place")
	await _to_santtu()
	dev._check(job.step() == job.STEP.BOXES, "Santtu asks for them")
	var up := 0.0
	for i in 3:
		help.put_in(space, shop, shop.to_local(job._boxes[i].global_position) + Vector3(0.3, 0.4, 0.3), Vector3.ZERO)
		await help._wait(0.4)
		if not job._others.is_empty():
			var box: AABB = (job._others[0].get_child(0) as MeshInstance3D).get_aabb()
			dev._check(box.size.y > up, "a pile of %d in her arms, %.2f m high" % [job.boxes().size(), box.size.y])
			up = box.size.y
	dev._check(job.boxes().size() == 3 and job._carrying.begins_with("boxes"), "she has all three (%s)" % job._carrying)
	# Somebody else gives her something: then the boxes wait.
	var other := Node3D.new()
	girl.girl.hold_thing(other)
	await help._wait(0.2)
	dev._check(job._carrying == "" and girl.girl._own_thing == other, "a thing somebody gives her stays in her hand")
	girl.girl.hold_thing(null)
	await help._wait(0.2)
	dev._check(job._carrying.begins_with("boxes"), "and after it the boxes are there again")
	await _to_santtu()
	await _hang_load(job, "from the boxes")
	dev._check(job.step() == job.STEP.ASK and shop.jenni_cat._mark.text == "!", "then Jenni has something to ask")


## Packs the order of the moment into the box on the counter.
func _pack(job: Node3D) -> void:
	var who: String = job.order()["who"]
	help.put_in(space, shop, shop.spots[0] + Vector3(0, 0.1, 0), Vector3(5.0, 0, -1.75))
	await help._wait(0.4)
	dev._check(Game._prompt.contains("Jenni"), "at the counter the button talks to Jenni (%s)" % Game._prompt)
	dev._press("interact")
	await help._wait(0.3)
	await _talk_through()
	dev._check(job.step() == job.STEP.PACK and job._open_box != null and not Game.ui_open, "%s: an open box stands on the counter" % who)
	var list: Array = job.order()["clothes"]
	var bad := []
	for i in list.size():
		await help._wait(0.5)
		if job._carrying != "order":
			bad.append("%d: she has %s" % [i, job._carrying])
		var before: int = job.shown.size()
		await _before((int(list[i][0]) + 1) % 3, list[i][1])
		dev._press("interact")
		await help._wait(0.25)
		if job._carrying != "order":
			bad.append("%d: she takes a wrong one" % i)
		await _before(list[i][0], list[i][1])
		if not Game._prompt.contains("Ota"):
			bad.append("%d: the button says %s" % [i, Game._prompt])
		dev._press("interact")
		await help._wait(0.35)
		if job._carrying != "picked" or job.shown.size() != before - 1:
			bad.append("%d: she has %s, %d hang" % [i, job._carrying, job.shown.size()])
		if i == 1:
			# Quitting with it in her hand: it is on its rail again.
			await _as_after_quitting(job)
			if job._carrying != "order" or job.shown.size() != before or job.packed() != i:
				bad.append("after quitting she has %s, %d hang, %d packed" % [job._carrying, job.shown.size(), job.packed()])
			await _before(list[i][0], list[i][1])
			dev._press("interact")
			await help._wait(0.35)
		help.put_in(space, shop, shop.spots[0] + Vector3(0, 0.1, 0), Vector3(5.0, 0, -1.75))
		await help._wait(0.35)
		if not Game._prompt.contains("laatikkoon"):
			bad.append("%d: the counter says %s" % [i, Game._prompt])
		dev._press("interact")
		await help._wait(0.35)
	dev._check(bad.is_empty(), "%s: she finds all %d by their pictures and packs them %s" % [who, list.size(), bad])
	await _talk_through()
	await help._wait(0.4)
	dev._check(job.step() == job.STEP.TAKE and job._carrying == "box" and job._open_box == null, "%s: the box is shut and in her arms (%s)" % [who, job._carrying])


func _second_part() -> void:
	var job: Node3D = world.side_quest
	_forget()
	Game.extra["piilo"] = job.STEP.ASK
	Game.changed.emit()
	await help._wait(0.2)
	dev._check(job.shown.size() == Job.FROM_BAGS.size() + Job.FROM_BOXES.size(), "all she has hung is on the rows (%d)" % job.shown.size())
	await _pack(job)
	# To Helmi, who has her own story as well.
	var helmi: Node3D = world.quest._helmi
	dev._check(helmi._mark.text == "!", "Helmi waits for it")
	girl.global_position = helmi.global_position + helmi.global_basis * Vector3(0.0, 0.3, -1.3)
	await help._wait(0.4)
	dev._press("interact")
	await help._wait(0.3)
	await _talk_through()
	dev._check(job.step() == job.STEP.ASK and job.order_number() == 1 and job._carrying == "", "Helmi has her box, and there is another order")
	dev._press("interact")
	await help._wait(0.3)
	await _talk_through()
	dev._check(world.quest.step() > 0 or job.order_number() == 1, "after that she talks of her pie again")
	await _pack(job)
	# To Do-Re-Mi on the other side of the lake.
	await help._wait(0.5)
	var dancer: Node3D = job._dancer()
	dev._check(dancer != null and job._dancer_mark != null and job._dancer_mark.visible, "a mark is over Do-Re-Mi")
	dev._check(not job.pointer_info().is_empty(), "and a sign shows the way at once, for they are far away")
	girl.global_position = dancer.global_position + dancer.global_basis * Vector3(0.0, 0.3, -1.2)
	await help._wait(0.8)
	dev._check(Game._prompt.contains("Anna laatikko"), "beside them the button gives the box (%s)" % Game._prompt)
	dev._press("interact")
	await help._wait(0.3)
	await _talk_through()
	dev._check(job.step() == job.STEP.ASK and job.order_number() == 2, "Do-Re-Mi has the clothes to dance in")
	await help._wait(0.5)
	dev._check(not job._dancer_mark.visible, "and the mark is gone")
	await _pack(job)
	dev._check(job.tasks()[1].size() == 2, "the last box goes home: %s" % [job.tasks()[1]])
	job.left()
	dev._check(job._others.is_empty() and girl.girl._own_thing == null, "when she leaves, nothing is left in her hands")
	# Nöpö's bag comes back.
	Game.extra["piilo"] = job.STEP.BACK
	Game.changed.emit()
	await help._wait(0.3)
	dev._check(job._carrying == "back", "the bag is in her hand (%s)" % job._carrying)
	await _to_santtu()
	await _hang_load(job, "from Nöpö")
	dev._check(job.step() == job.STEP.PRIZE, "and that was all of it")
	var coins: int = Game.coins
	await _to_santtu()
	dev._check(job.step() == job.STEP.DONE and Game.has(Job.PRIZE_LAST) and Game.is_wearing(Job.PRIZE_LAST) and Game.coins == coins + Job.COINS_LAST, "she gets the sweater of Piilo and %d coins" % (Game.coins - coins))
	dev._check(not job._new_day() and job.tasks().is_empty() and shop.santtu_cat._mark.text == "", "and there is nothing more today")
	Game.extra["piilo_day"] = "2020-01-01"
	Game.changed.emit()
	await _to_santtu()
	dev._check(job.step() == job.STEP.EXTRA, "another day there is a new bag")
	await _hang_load(job, "another day")
	coins = Game.coins
	await _to_santtu()
	dev._check(job.step() == job.STEP.DONE and Game.coins == coins + Job.DAILY, "and she gets %d coins for it" % (Game.coins - coins))
	await help._close_page()
	help.put_in(space, shop, shop.spots[0] + Vector3(0, 0.1, 0), Vector3(5.0, 0, -1.75))
	await help._wait(0.4)
	dev._press("interact")
	await help._wait(0.4)
	dev._check(Game.ui_open, "the counter is the shop again")
	await help._close_page()


# ------------------------------------------------------------ old saves, and the way home

func _old_saves() -> void:
	var job: Node3D = world.side_quest
	for old: Array in [[{"piilo": 4.0, "piilo_hung": 6.0, "piilo_bags": [0.0, 1.0], "piilo_day": "2026-12-24"}, 4, "done"], [{"piilo": 2.0, "piilo_hung": 1.0, "piilo_again": true, "piilo_bags": [1.0, 0.0]}, 4, "a bag of another day half hung"],
			[{"piilo": 3.0, "piilo_hung": 4.0, "piilo_again": true}, 4, "not thanked yet for a bag of another day"], [{"piilo": 2.0, "piilo_hung": 3.0, "piilo_bags": [0.0, 1.0]}, 2, "in the middle of the first clothes"],
			[{"piilo": 1.0, "piilo_bags": [1.0]}, 1, "one bag brought"], [{"piilo": 99.0}, 0, "nonsense"], [{"piilo": 8.0, "piilo_order": "x", "piilo_box": [2], "piilo_hung": null}, 8, "odd words in it"]]:
		_forget()
		Game.owned.erase(Job.PRIZE)
		if old[2] == "done":
			Game.add(Job.PRIZE)
		Game.extra.merge(old[0], true)
		job._mend_old()
		Game.changed.emit()
		help.put_in(space, shop, Vector3(2.2, 0.4, -1.6), Vector3(2.2, 0, 3.0))
		await help._wait(0.5)
		dev._check(job.step() == old[1] and not Game.extra.has("piilo_again"), "an old save, %s: goes on at step %d with %d on the rows" % [old[2], job.step(), job.shown.size()])
		if old[2] == "done":
			dev._check(Game.has(Job.PRIZE) and shop.santtu_cat._mark.text == "!" and job.shown.size() == 6, "the ears stay hers, and Santtu has more for her to do")


## --part=5 --saves=FOLDER: copies of saved games (never the real files) are read, and Santtu goes on from there.
func _real_saves() -> void:
	var job: Node3D = world.side_quest
	var folder: String = dev._args.get("saves", "")
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".json"):
			continue
		Game.save_path = folder.path_join(file)
		Game.save_enabled = true
		Game.load_game()
		Game.save_enabled = false
		var was: int = job.step()
		var owned: int = Game.owned.size()
		job._mend_old()
		Game.changed.emit()
		help.put_in(space, shop, Vector3(2.2, 0.4, -1.6), Vector3(2.2, 0, 3.0))
		await help._wait(0.5)
		var on: int = job.step()
		dev._check(on == was and job.shown == job.on_the_rows() and Game.owned.size() == owned, "%s: step %d, %d on the rows, %d coins" % [file, on, job.shown.size(), Game.coins])
		if shop.santtu_cat._mark.text == "!":
			await _to_santtu()
			dev._check(job.step() > on or job.step() == job.STEP.EXTRA, "Santtu goes on from step %d to %d" % [on, job.step()])


## With the last box home to Nöpö, and back with the bag.
func _home() -> void:
	_forget()
	var job: Node3D = world.side_quest
	Game.extra.merge({"piilo": job.STEP.TAKE, "piilo_order": 2, "piilo_box": 0, "story": 11}, true)
	Game.changed.emit()
	await help._wait(0.3)
	dev._check(job._carrying == "box", "she has Nöpö's box")
	var home: Node3D = space.lands[0]
	await _travel(1)
	var post: Node3D = home.side_quest
	dev._check(post != null and post.taking("Nöpö") and post._carrying == "box", "at home she steps out with it in her arms (%s)" % (post._carrying if post != null else "?"))
	dev._check(girl.girl._own_thing == post._in_right and job._others.is_empty(), "and only once")
	var hud: Node = dev.get_tree().root.find_child("Hud", true, false)
	dev._check(post.tasks().size() == 2 and hud != null, "the list says where to: %s" % [post.tasks()])
	var nopo: Node3D = post._nopo
	dev._check(nopo._mark.text == "!", "Nöpö waits")
	girl.global_position = nopo.global_position + nopo.global_basis * Vector3(0.0, 0.3, -1.1)
	await help._wait(0.5)
	dev._press("interact")
	await help._wait(0.3)
	await _talk_through()
	dev._check(post.step() == post.STEP.BACK and post._carrying == "back", "Nöpö has the box, and gives her a bag (%s)" % post._carrying)
	dev._press("interact")
	await help._wait(0.3)
	await _talk_through()
	dev._check(post.step() == post.STEP.BACK, "after that Nöpö talks as always")
	await _travel(2)
	dev._check(post._others.is_empty() and job._carrying == "back" and shop.santtu_cat._mark.text == "!", "back on the mushroom planet the bag is in her hand, and Santtu waits (%s)" % job._carrying)
	# In the rocket her hands are free.
	space.rocket.interact(girl)
	await help._wait(0.6)
	dev._check(space.rocket.in_flight() and job._carrying == "" and girl.girl._own_thing == null, "in the rocket her hands are free (%s)" % job._carrying)


func _travel(number: int) -> void:
	await dev._visit(space, number)
	await help._wait(0.6)


# ------------------------------------------------------------ the mouse

func _mouse() -> void:
	# Every hiding place can be reached from the floor.
	var far := []
	for i in Shop.HIDES.size():
		shop.hide_at = i
		shop.mouse.position = Shop.HIDES[i][0]
		shop._mouse_word.position = shop.mouse.position
		var best := 99.0
		for turn in 8:
			var a := TAU * turn / 8.0
			var at: Vector3 = (Shop.HIDES[i][0] as Vector3) + Vector3(sin(a), 0.0, cos(a)) * 0.75
			if not Shop.where(at, 0.35) in [1, 2] or Shop._behind_the_turn(at) > -0.3:
				continue
			help.put_in(space, shop, at + Vector3(0, 0.12, 0), Shop.HIDES[i][0])
			await help._wait(0.12)
			var off: Vector3 = shop.to_local(girl.global_position)
			if off.y < 0.5:
				best = minf(best, shop._mouse_word.reach_distance(girl.global_position))
		if best > 2.2:
			far.append([i, best])
	dev._check(far.is_empty(), "the mouse can be found in each of its %d places %s" % [Shop.HIDES.size(), far])
	var was: int = shop.hide_at
	shop._find()
	await help._wait(2.4)
	dev._check(shop.found == 1 and shop.hide_at != was and shop.mouse.scale.x > 0.9, "it is found, and hides somewhere else")


# ------------------------------------------------------------ for pictures

## "x,y,z/x,y,z" stands her in the shop, looking toward the second place; before that may come "sell/", "prize/" or how far the
## job is, "s2.3/": step 2 with 3 hung (or in the box), "s8.1.2/" whose order it is. A last "/f" shows her from in front,
## "/w" walking to the right.
func stage(the_dev: Node, the_space: Node, word: String) -> void:
	world = the_space.here
	shop = world.shops["piilo"] if world.shops.has("piilo") else null
	if word == "what":
		what()
		return
	var parts := word.split("/")
	if parts[0].begins_with("s") and parts[0] != "sell":
		var n := parts[0].substr(1).split(".")
		Game.extra["piilo_bags"] = [0, 1] if n[0] != "1" else [[], [0], [0, 1]][int(n[1])]
		Game.extra["piilo_boxes"] = [0, 1, 2] if n[0] != "5" else range(int(n[1]))
		Game.extra["piilo_hung"] = int(n[1]) if n.size() > 1 else 0
		Game.extra["piilo_box"] = int(n[1]) if n.size() > 1 else 0
		Game.extra["piilo_order"] = int(n[2]) if n.size() > 2 else 0
		world.side_quest.go_to(int(n[0]))
	match parts[0]:
		"prize":
			for id: String in [Job.PRIZE, Job.PRIZE_LAST]:
				Game.add(id)
		"sell":
			Game.coins = 60
			for id: String in ["dress_yellow", "jacket_cardigan", "scarf_red", "hat_beanie", "jacket_denim"]:
				if Items.ITEMS.has(id):
					Game.add(id)
	if not parts[0].contains(","):
		parts.remove_at(0)
	if parts.is_empty():
		return
	var at := parts[0].split_floats(",")
	var to := parts[1].split_floats(",")
	Talot.put_in(the_space, shop, Vector3(at[0], at[1], at[2]), Vector3(to[0], to[1], to[2]))
	if parts.size() > 2 and parts[2] == "f":   # (seen from in front)
		the_space.rig.look_toward(the_space.player.global_position - the_space.player.facing * 5.0)
	if parts.size() > 2 and parts[2] == "w":   # (walking, seen from the side)
		Input.action_press("move_right")
	if word.begins_with("sell"):
		shop.interact(the_space.player)
	await the_dev.get_tree().create_timer(1.0).timeout


## What stands on the ground of the shop that is not the shop (for whoever moves it).
func what() -> void:
	for it in world.get_children():
		if it is Node3D and it != shop:
			var at: Vector3 = shop.to_local(it.global_position)
			if at.length() < 16.0 and it.global_position.length() > 20.0:
				print("NEAR %s %s (%.1f, %.1f) radius %s" % [it.name, it.get_script().resource_path.get_file() if it.get_script() else it.get_class(), at.x, at.z, it.get_meta("radius", "-")])
