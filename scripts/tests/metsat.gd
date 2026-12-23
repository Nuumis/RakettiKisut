extends RefCounted
## The three woods (scripts/woods.gd). --test=metsat plays what there is to do; --stage=metsat:WORD sets something up for a picture.

const TreeHouse := preload("res://scripts/woods/tree_house.gd")


func spruces(space: Node) -> Node3D:
	return space.here.get_node("Woods/Spruces")


func house(space: Node) -> Node3D:
	return space.here.find_child("TreeHouse", true, false)


## Puts her on something high: `at` in the metres of `node`, looking along `toward`.
func set_on(space: Node, node: Node3D, at: Vector3, toward: Vector3) -> void:
	var player: Node3D = space.player
	var spot := node.to_global(at)
	player.place(spot.normalized(), node.to_global(toward).normalized())
	player.global_position = spot + spot.normalized() * 0.05
	player.rig.snap_to(player)


func thing(space: Node, name: String) -> Node3D:
	return space.here.find_child(name, true, false)


## She stands so in the metres of a thing, and the button has been pressed there.
func use(space: Node, what: Node3D, at: Vector3) -> bool:
	var player: Node3D = space.player
	set_on(space, what, at, Vector3.ZERO)
	await player.get_tree().physics_frame
	var near: float = what.reach_distance(player.global_position)
	var offers: bool = near < 2.4 and what.prompt() != ""
	what.interact(player)
	return offers


func run(dev: Node, space: Node) -> void:
	var tree := dev.get_tree()
	var player: Node3D = space.player
	var world: Node3D = space.here
	var hud: Node = tree.root.find_child("Hud", true, false)
	for old in ["mesi", "huhu", "ribbons", "ribbon_day"]:
		Game.extra.erase(old)

	# ---- the tree house
	var home := house(space)
	var high: float = home.HIGH
	var tall := func() -> float: return home.to_local(player.global_position).y
	var ladder: Node3D = null
	for one: Node in home.find_children("*", "Node3D", true, false):
		if one.get("up_word") != null:
			ladder = one
	dev._check(ladder != null, "there is a ladder to the tree house")
	set_on(space, home, home.LADDER_WAY.normalized() * 1.9, Vector3.ZERO)
	await dev._ticks(12)
	dev._check(ladder.reach_distance(player.global_position) < 2.4, "at its foot she is offered to climb")
	ladder.interact(player)
	var up: bool = await dev._until(func() -> bool: return not player.riding, 9.0)
	await dev._ticks(20)
	dev._check(up and absf(tall.call() - high) < 0.3 and player.is_on_floor(), "she climbs up and stands on the deck (%.1f m)" % tall.call())
	ladder.interact(player)
	var down: bool = await dev._until(func() -> bool: return not player.riding, 9.0)
	await dev._ticks(20)
	dev._check(down and tall.call() < 0.6, "and down again (%.1f m)" % tall.call())
	var middle: Vector3 = (home.to_global(Vector3(0.0, high, 0.0)) + home.lookout.to_global(Vector3(0.0, high, 0.0))) * 0.5
	player.place(middle.normalized(), home.global_position.normalized())
	player.global_position = middle + middle.normalized() * 0.3
	await dev._ticks(50)
	dev._check(player.is_on_floor() and tall.call() > high - 1.2, "the hanging bridge carries her (%.1f m)" % tall.call())
	var basket: Node3D = null
	for one: Node in home.find_children("*", "Node3D", true, false):
		if one.get("_gift") != null:
			basket = one
	var had := Game.treats().size()
	var offered: bool = await use(space, basket, Vector3(-1.55, high, 0.0))
	var pulled: bool = await dev._until(func() -> bool: return not basket.busy, 9.0)
	dev._check(offered and pulled and Game.treats().size() >= maxi(had, 1), "she pulls the basket up and finds something in it")
	var zip: Node3D = home.zip
	set_on(space, home.lookout, Vector3(0.0, high, -0.9), Vector3(0.0, high, -20.0))
	await dev._ticks(12)
	dev._check(zip.reach_distance(player.global_position) < 2.4, "on the lookout she is offered the rope")
	zip.interact(player)
	var rode: bool = await dev._until(func() -> bool: return not player.riding, 16.0)
	await dev._ticks(40)
	var from_landing: float = world.planet.arc(player.global_position.normalized(), spruces(space).at(5.6, -26.4))
	dev._check(rode and from_landing < 4.0, "the rope takes her over the pond (%.1f m from the straw)" % from_landing)
	await dev._until(func() -> bool: return zip.reach_distance(home.lookout.to_global(Vector3(0.0, high, -0.9))) < 2.4, 14.0)
	set_on(space, home.lookout, Vector3(0.0, high, -0.9), Vector3(0.0, high, -20.0))
	await dev._ticks(12)
	zip.interact(player)
	await tree.create_timer(1.6).timeout
	player.leave(world.village(Vector2.ZERO), world.village(Vector2(0.0, 5.0)))
	await dev._ticks(12)
	dev._check(not zip.busy and not player.riding, "taken away in the middle of it she is free, and so is the rope")

	# ---- the way home, berries, the cub
	var log := thing(space, "FallenGiant")
	dev._check(log != null, "a giant has fallen over the stream")
	if log != null:
		set_on(space, log, Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -4.0))
		await dev._ticks(30)
		dev._check(player.is_on_floor() and log.to_local(player.global_position).y > 0.6, "and carries her over the water")
	var berries := thing(space, "Berries")
	Game.counts.erase("blueberry")
	var patch: Dictionary = berries._patches[0]
	var beside: Vector3 = patch.node.to_global(Vector3(0.9, 0.2, 0.0))
	player.place(beside.normalized(), patch.dir)
	await dev._ticks(10)
	dev._check(berries.reach_distance(player.global_position) < 2.4 and String(berries.prompt()).contains("mustikoita"), "blueberries are there to be picked")
	berries.interact(player)
	var picked: bool = await dev._until(func() -> bool: return not berries.busy, 7.0)
	dev._check(picked and Game.count("blueberry") == 3 and berries.reach_distance(player.global_position) > 2.4, "she picks them, and the bush is bare for a while (%d)" % Game.count("blueberry"))
	patch.regrow = 0.01
	await dev._ticks(5)
	dev._check(berries.reach_distance(player.global_position) < 2.4, "then they have grown back")
	var den := thing(space, "Den")
	den.trust = 0
	Game.extra.erase("mesi")
	set_on(space, den, Vector3(0.3, 0.2, -4.4), Vector3.ZERO)
	var nearer: bool = await dev._until(func() -> bool: return den.trust >= 2, 14.0)
	dev._check(nearer, "when she stands still the cub comes nearer")
	den.interact(player)
	await dev._until(func() -> bool: return den.trust >= 4, 16.0)
	dev._check(den.trust >= 4 and Game.count("blueberry") == 2 and Game.extra.get("mesi", 0) >= 4, "a berry from her hand makes it a friend, and that is remembered")
	dev._check(String(den.prompt()).contains("Mesi"), "after that she can stroke it")
	await dev._until(func() -> bool: return den.reach_distance(player.global_position) < 2.4, 8.0)
	den.interact(player)
	await tree.create_timer(1.6).timeout
	dev._check(not world.wildlife._meal.is_empty(), "it comes to her hand")
	await dev._until(func() -> bool: return den._doing == den.WITH_HER, 12.0)
	dev._check(den._doing == den.WITH_HER, "and then goes along with her")

	var statue := thing(space, "Statue")
	var berry_count := Game.count("blueberry")
	offered = await use(space, statue, Vector3(0.0, 0.1, -1.3))
	var given := Game.count("blueberry") == berry_count - 1
	player.place(world.village(Vector2.ZERO), world.village(Vector2(0.0, 5.0)))
	await dev._ticks(12)
	dev._check(offered and given and String(statue.prompt()).contains("kolikko"), "a berry in the bowl of the statue turns into a coin when nobody looks")
	offered = await use(space, thing(space, "OwlPine"), Vector3(0.0, 0.1, -1.1))
	await tree.create_timer(2.2).timeout
	dev._check(offered and thing(space, "OwlPine")._eyes[0].visible, "a knock wakes the owl in the dead pine")

	# ---- the birch grove
	var logs := thing(space, "Xylophone")
	var coins := Game.coins
	logs.interact(player)
	set_on(space, logs, Vector3(1.0, 0.35, 0.1), Vector3.ZERO)
	await dev._until(func() -> bool: return logs._next == 0, 6.0)
	for one: int in logs._tune.duplicate():
		logs._on = -1
		set_on(space, logs, Vector3(0.0, 0.32, (3 - one) * logs.EACH), Vector3(0.0, 0.3, 9.0))
		await dev._ticks(14)
	await tree.create_timer(2.6).timeout
	dev._check(Game.coins > coins, "she plays the tune of Kaarna on the logs with her feet")
	var net := thing(space, "Hammock")
	offered = await use(space, net, Vector3(0.0, 0.1, -1.1))
	await tree.create_timer(2.8).timeout
	dev._check(offered and player.riding, "she lies in the hammock")
	net.interact(player)
	await dev._ticks(40)
	dev._check(not player.riding and not net.busy, "and gets out of it with the same button")
	var bees := thing(space, "BeeTree")
	Game.counts.erase("honey")
	offered = await use(space, bees, Vector3(0.0, 0.1, -1.3))
	var boats := thing(space, "BarkBoats")
	await tree.create_timer(4.6).timeout
	dev._check(offered and Game.count("honey") == 1, "the bees dance and give honey")
	offered = await use(space, boats, Vector3(0.0, 0.1, 0.3))
	await dev._until(func() -> bool: return not boats.busy, 6.0)
	var began: Vector3 = boats._fleet[0][1] if not boats._fleet.is_empty() else Vector3.ZERO
	await tree.create_timer(3.0).timeout
	dev._check(offered and began != Vector3.ZERO and world.planet.arc(began, boats._fleet[0][1]) > 0.8 and world.planet.is_water(boats._fleet[0][1]), "a boat of bark sails down the river")
	var library := thing(space, "Library")
	offered = await use(space, library, Vector3(0.0, 0.1, -1.3))
	await dev._ticks(5)
	var page: Control = hud._page
	dev._check(offered and page != null and page.tiles.size() == 3, "three tales to choose from")
	page.tiles[1].pressed.emit()
	await dev._ticks(5)
	dev._check(hud._talk_box.visible, "the tale is read")
	var guard := 0
	while hud._talk_box.visible and guard < 30:
		guard += 1
		hud._next_line()
		await dev._ticks(2)

	# ---- the magic forest
	var huhu := thing(space, "Huhu")
	offered = await use(space, huhu, Vector3(0.0, 0.1, -1.3))
	await dev._ticks(5)
	page = hud._page
	var right := -1
	for i in 3:
		if page.tiles[i].title == huhu.Riddles.ALL[huhu._last][1][1]:
			right = i
	page.tiles[(right + 1) % 3].pressed.emit()
	await dev._ticks(5)
	dev._check(offered and right >= 0 and hud._page == page and is_instance_valid(page), "a wrong answer only makes Huhu giggle")
	page.tiles[right].pressed.emit()
	await dev._ticks(5)
	dev._check(int(Game.extra.get("huhu", 0)) == 1 and not Game.ui_open, "the right one is remembered")
	var twice := false
	for riddle: Array in huhu.Riddles.ALL:
		var names := {}
		for k in 3:
			names[riddle[k + 1][1]] = true
		twice = twice or names.size() < 3
	dev._check(huhu.Riddles.ALL.size() == 25 and not twice, "25 riddles, each with three different pictures")
	var stones := thing(space, "SingingStones")
	set_on(space, stones, Vector3(0.0, 0.1, 1.6), Vector3.ZERO)
	for i in 7:
		stones._touch(i)
	await tree.create_timer(2.2).timeout
	dev._check(stones._bloom > 0.0, "when all the stones have sung the forest blooms")
	for name: String in ["HomeBaker", "HomeFrog", "HomeLights", "HomeSleeper", "HomeGiggler"]:
		var door := thing(space, name)
		offered = await use(space, door, Vector3(0.0, 0.1, -1.0))
		if name == "HomeBaker":
			Game.counts.erase("bun")
			await tree.create_timer(2.6).timeout
			dev._check(offered and Game.count("bun") == 1, "a bun flies out of the first door")
		else:
			dev._check(offered, "one can knock at %s" % name)
	var wish := thing(space, "WishingTree")
	offered = await use(space, wish, Vector3(0.0, 0.1, -1.6))
	await dev._ticks(5)
	hud._page.tiles[4].pressed.emit()
	await dev._ticks(5)
	dev._check(offered and Game.extra.get("ribbons", []) == [4] and String(wish.prompt()).contains("Kuuntele"), "one ribbon a day, and it stays in the tree")
	var stairs := thing(space, "MagicStairs")
	var last: Transform3D = stairs._all[3].place
	var top_of: Vector3 = last.origin + last.basis.y.normalized() * 2.7
	player.place(top_of.normalized(), world.village(Vector2.ZERO))
	player.global_position = top_of
	var highest := 0.0
	for i in 260:
		await tree.physics_frame
		highest = maxf(highest, player.global_position.length() - last.origin.length())
	var bough := thing(space, "Bough")
	set_on(space, bough, Vector3(0.0, 3.7, -3.0), Vector3(0.0, 3.6, -9.0))
	await dev._ticks(30)
	dev._check(highest > 4.4 and player.is_on_floor() and bough.to_local(player.global_position).y > 3.3, "the biggest mushroom throws her higher (%.1f m) than the bough, and that carries her" % highest)
	var owls: Node3D = space.here.find_child("Magic", true, false).get_node("TreeBirds")
	dev._check(owls.birds.size() == 1 and owls.birds[0].body.global_position.distance_to(bough.to_global(Vector3(0.0, 3.6, -4.85))) < 0.6, "an owl sits at the end of it")
	for name: String in ["Spruces", "Birches"]:
		dev._check(not space.here.find_child(name, true, false).get_node("TreeBirds").birds.is_empty(), "a woodpecker lives in the wood %s" % name)
	var pond := thing(space, "MagicPond")
	dev._check(pond._all.size() >= 6, "leaves lie on the magic pond (%d)" % pond._all.size())
	var leaf: Array = pond._all[2]
	var on: Vector3 = (leaf[1] as Transform3D).origin
	player.place(on.normalized(), world.village(Vector2.ZERO))
	player.global_position = on + on.normalized() * 0.15
	await dev._ticks(70)
	dev._check(leaf[4] and float(leaf[2]) > 0.02, "a leaf carries her and sinks slowly (%.2f m)" % float(leaf[2]))
	player.place(pond.to_global(Vector3(0.0, 0.0, -8.0)).normalized(), pond.global_position.normalized())
	await dev._ticks(110)
	dev._check(float(leaf[2]) < 0.05, "and comes up again when she has gone")

	# ---- nothing grows into the things one uses
	for name: String in ["Den", "Xylophone", "Library", "Hammock", "BeeTree", "Huhu", "WishingTree"]:
		var it := thing(space, name)
		var free := true
		for trunk: Vector3 in world._trees:
			if world.planet.arc(trunk, it.to_global(Vector3(0.0, 0.0, -1.6)).normalized()) < 0.8:
				free = false
		dev._check(free, "no trunk stands before %s" % name)
	var untold := []
	for name: String in ["Den", "Statue", "OwlPine", "Ants", "Xylophone", "Library", "BeeTree", "Huhu", "WishingTree", "Bough", "HomeBaker", "HomeFrog", "HomeLights", "HomeSleeper", "HomeGiggler", "Hammock"]:
		if not world.is_taken(thing(space, name).global_position.normalized()):
			untold.append(name)
	if not world.is_taken(spruces(space).at(-3.4, -7.6)):
		untold.append("the hollow log")
	if not world.is_taken(home.global_position.normalized()) or not world.is_taken(home.lookout.global_position.normalized()):
		untold.append("TreeHouse")
	dev._check(untold.is_empty(), "the world knows where the big things stand %s" % [untold])
	var many: int = world.planet._paths.size() if world.planet.get("_paths") != null else -1
	dev._check(many <= world.planet.MAX_PATHS, "the ground has room for every bit of path (%d of %d)" % [many, world.planet.MAX_PATHS])
	var kinds := {}
	for p: Dictionary in thing(space, "Mushrooms")._patches:
		kinds[p.id] = int(kinds.get(p.id, 0)) + 1
	dev._check(kinds.size() == 3, "all three kinds of mushrooms grow: %s" % str(kinds))
	await _air(dev, space, player)


## The air of each wood: its own sky inside, the usual one again outside.
func _air(dev: Node, space: Node, player: Node3D) -> void:
	var world: Node3D = space.here
	player.place(world.village(Vector2(6.0, 9.0)), world.planet.plaza_dir)
	await dev._ticks(420)
	var usual: Color = world.sky["day_horizon"]
	var tint: Vector3 = world.day_tint
	for wood: String in ["SPRUCES_AT", "BIRCHES_AT", "MAGIC_AT"]:
		player.place(world.around(world.get(wood), Vector2(1.0, 5.0)), world.village(world.get(wood)))
		await dev._ticks(200)
		dev._check(not world.sky["day_horizon"].is_equal_approx(usual), "the sky is another one in the wood (%s)" % wood)
	player.place(world.village(Vector2(6.0, 9.0)), world.planet.plaza_dir)
	await dev._ticks(420)
	dev._check(world.sky["day_horizon"].is_equal_approx(usual) and world.day_tint.is_equal_approx(tint), "and the usual one again in the village")


func stage(dev: Node, space: Node, word: String) -> void:
	var tree := dev.get_tree()
	var high := TreeHouse.HIGH
	if word.ends_with("_count"):
		await stage(dev, space, word.trim_suffix("_count"))
		word = "count"
	if word.ends_with("_side"):  # seen from her right, wherever she goes
		word = word.trim_suffix("_side")
		var rig: Node3D = space.player.rig
		rig.show_from(func() -> Transform3D:
			var on: Transform3D = space.player.global_transform
			var eye := on * Vector3(3.2, 0.9, -1.2)
			return Transform3D(Basis(), eye).looking_at(on * Vector3(0.0, 0.7, 0.0), on.basis.y), 0.01)
	if word.begins_with("face"):  # seen from the front while she does something: face, or face:DEGREES
		var turn := deg_to_rad(float(word.trim_prefix("face")))
		space.player.rig.show_from(func() -> Transform3D:
			var on: Transform3D = space.player.global_transform
			var front := Basis(on.basis.y, turn) * (on.basis * Vector3(0.5, 0.0, -1.0)).normalized()
			return Transform3D(Basis(), on.origin + front * 2.3 + on.basis.y * 0.9).looking_at(on * Vector3(0.0, 0.45, 0.0), on.basis.y), 0.01)
		return
	if word == "count":  # what is in the picture, and of how many triangles
		var sums := {}
		var lens: Camera3D = space.player.rig.camera
		for one: Node in space.get_parent().find_children("*", "GeometryInstance3D", true, false):
			if not one.is_visible_in_tree() or not (one is MeshInstance3D or one is MultiMeshInstance3D):
				continue
			var shape: Mesh = one.mesh if one is MeshInstance3D else one.multimesh.mesh
			if shape == null:
				continue
			var box: AABB = one.global_transform * one.get_aabb()
			if box.size.length() < 30.0 and (lens.global_transform.affine_inverse() * box.get_center()).z > box.size.length() * 0.5 or one.visibility_range_end > 0.0 and lens.global_position.distance_to(box.get_center()) > one.visibility_range_end:
				continue
			var many := 0
			for k in shape.get_surface_count():
				var a: Array = shape.surface_get_arrays(k)
				many += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			if one is MultiMeshInstance3D:
				many *= one.multimesh.visible_instance_count if one.multimesh.visible_instance_count >= 0 else one.multimesh.instance_count
			var path := String(space.here.get_path_to(one)).split("/")
			var key := "/".join(path.slice(0, 2))
			sums[key] = int(sums.get(key, 0)) + many
		var keys := sums.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return sums[a] > sums[b])
		for key: String in keys.slice(0, 24):
			print("COUNT %7d  %s" % [sums[key], key])
		return
	if word.begins_with("hide_"):  # hide_NAME: how much is drawn without it?
		var gone: Node = space.here.find_child(word.trim_prefix("hide_"), true, false)
		if word == "hide_Garden":
			gone = space.here.get_meta("garden")
		print("hides ", gone)
		if gone != null:
			gone.visible = false
		await tree.create_timer(0.3).timeout
		return
	if word.begins_with("near_"):  # near_NAME_X_Z: she stands there, in the metres of the thing of that name, and looks at it
		var bits := word.split("_")
		var thing: Node3D = space.here.find_child(bits[1], true, false)
		var spot := thing.to_global(Vector3(float(bits[2]), 0.0, float(bits[3])))
		space.player.place(spot.normalized(), thing.global_position.normalized())
		space.player.rig.snap_to(space.player)
		await tree.create_timer(0.4).timeout
		return
	match word:
		"deck":
			set_on(space, house(space), Vector3(0.3, high, -1.5), Vector3(0.5, high, -4.0))
		"door":
			set_on(space, house(space), Vector3(1.0, high, -1.0), Vector3(1.2, high, 1.2))
		"deck_sammal":
			set_on(space, house(space), Vector3(-1.2, high, 0.7), Vector3(-0.2, high, 1.6))
		"cub":
			var den: Node3D = space.here.find_child("Den", true, false)
			Game.counts["blueberry"] = 9
			set_on(space, den, Vector3(0.6, 0.3, -4.6), Vector3(0.0, 0.0, 0.0))
			space.player.rig.show_from(func() -> Transform3D: return den.global_transform * Transform3D(Basis(), Vector3(3.0, 1.5, -5.4)).looking_at(Vector3(0.0, 0.6, -2.6), Vector3.UP), 0.01)
			await tree.create_timer(6.0).timeout
		"owl":
			var pine: Node3D = space.here.find_child("OwlPine", true, false)
			set_on(space, pine, Vector3(0.4, 0.2, -1.2), Vector3.ZERO)
			space.player.rig.show_from(func() -> Transform3D: return pine.global_transform * Transform3D(Basis(), Vector3(-0.7, 2.7, -1.7)).looking_at(Vector3(0.0, 3.2, 0.0), Vector3.UP), 0.01)
			pine.interact(space.player)
			await tree.create_timer(3.6).timeout
		"tales":
			space.here.find_child("Library", true, false).interact(space.player)
			await tree.create_timer(0.6).timeout
		"riddle":
			space.here.find_child("Huhu", true, false).interact(space.player)
			await tree.create_timer(0.6).timeout
		"ribbons":
			space.here.find_child("WishingTree", true, false).interact(space.player)
			await tree.create_timer(0.6).timeout
		"bird_spruces", "bird_birches":
			var wood: Node3D = space.here.find_child(word.trim_prefix("bird_").capitalize(), true, false)
			var bird: Variant = wood.get_node("TreeBirds").birds[0]
			var foot: Vector3 = bird.body.global_position
			var up := foot.normalized()
			var out: Vector3 = (bird.body.global_basis.z).slide(up).normalized()
			space.player.place((foot + out * 2.0).normalized(), up)
		"friend", "game", "taste":  # Mesi knows her already
			var den := thing(space, "Den")
			den.trust = 2 if word == "taste" else 4
			Game.counts["blueberry"] = 5
			set_on(space, den, Vector3(0.3, 0.2, -3.0), Vector3.ZERO)
			await dev._ticks(150)
			den.interact(space.player)
			if word == "game":
				await tree.create_timer(4.0).timeout
				den.interact(space.player)
		"bough":
			set_on(space, thing(space, "Bough"), Vector3(0.0, 3.65, -1.6), Vector3(0.0, 3.6, -9.0))
		"bloom":
			var stones: Node3D = space.here.find_child("SingingStones", true, false)
			set_on(space, stones, Vector3(1.0, 0.1, 5.2), Vector3.ZERO)
			stones.bloom()
			await tree.create_timer(4.0).timeout
		"tie":
			var tree_of: Node3D = thing(space, "WishingTree")
			set_on(space, tree_of, Vector3(0.2, 0.1, -1.6), Vector3.ZERO)
			tree_of._hang(4)
		"bridge":
			set_on(space, house(space), Vector3(0.0, high, -1.7), Vector3(0.0, high, -8.0))
		"lookout":
			set_on(space, house(space).lookout, Vector3(0.0, high, -0.7), Vector3(0.0, high, -20.0))
		"zip":
			set_on(space, house(space).lookout, Vector3(0.0, high, -0.9), Vector3(0.0, high, -20.0))
		"basket":
			set_on(space, house(space), Vector3(-1.5, high, 0.1), Vector3(-4.0, high, 0.0))
	await tree.create_timer(0.3).timeout
