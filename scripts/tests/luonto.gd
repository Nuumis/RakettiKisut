extends RefCounted
## The nature kit (nature.gd, planting.gd, garden.gd) and the wild land.

const Pal := preload("res://scripts/pal.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const Garden := preload("res://scripts/garden.gd")


## How many triangles one of a kind may have, near and far.
const MOST := {"wood": [3300, 900], "bush": [1250, 450], "thing": [2300, 320], "small": [300, 110], "water": [300, 110], "oak": [5000, 1600], "fern_big": [400, 110], "blueberry": [400, 110]}


func run(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var planet: Node3D = world.planet
	var tree: SceneTree = dev.get_tree()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	await _wild_land(dev, space)
	_all_kinds(dev, world, rng)
	await _one_wood(dev, space, rng)
	_flowers_and_shores(dev, world, rng)
	await _hard_things(dev, space, rng)

	# What grows only when she comes.
	var plants: Planting = world.add_part(Planting.new(), "TestCarpet")
	var garden: Node3D = Garden.of(world)
	var asked := [0]
	Nature.carpet(plants, 0.6, func(_dir: Vector3, _rng: RandomNumberGenerator) -> String:
		asked[0] += 1
		return "clover")
	for i in 200:
		await tree.process_frame
		if i > 3 and not garden._growing:
			break
	var here: int = asked[0]
	var all := 0
	for piece in garden._pieces:
		all += 1 if piece.grown == garden._growers.size() else 0
	dev._check(here > 500 and all < garden._pieces.size() / 4, "grass grows where she is and not yet on the other side (%d pieces of %d)" % [all, garden._pieces.size()])
	space.player.place(world.around(world.MEADOW_AT, Vector2(0.0, 2.0)), world.village(world.LAKE_AT))
	for i in 60:
		await tree.process_frame
	dev._check(asked[0] > here + 300, "and more of it when she goes somewhere else")
	dev._check(planet.arc(space.player.global_position.normalized(), world.around(world.MEADOW_AT, Vector2(0.0, 2.0))) < 1.0, "she stands on the meadow")


## The open country (wild.gd): it is where it may be, one can go and land there, and what is told of it is true.
func _wild_land(dev: Node, space: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var world: Node3D = space.here
	var planet: Node3D = world.planet
	var garden: Node3D = Garden.of(world)
	var wild: Node3D = world.get_node("Wild")
	dev._check(wild.took < 600.0, "the open country is planted in %.0f ms" % wild.took)
	dev._check(not garden._shades.is_empty() and garden._shades.values().all(func(one: GeometryInstance3D) -> bool: return one.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and one.visibility_range_end > 500.0),
			"what casts the shadows of the plants is itself never seen (space.gd leaves it alone)")
	# Trees: whoever has planted them.
	var trees := 0
	var astray: Array[String] = []
	for piece in garden._pieces:
		for kind: Garden.Kind in piece.plants:
			if kind.high < 2.7 or kind.shade.is_empty():
				continue
			var list: PackedFloat32Array = piece.plants[kind]
			for i in range(0, list.size(), Garden.FLOATS):
				var dir := Vector3(list[i + 3], list[i + 7], list[i + 11]).normalized()
				trees += 1
				if planet.path_distance(dir) < 0.3 or planet.bank_distance(dir) < 0.0 or planet.track_distance(dir) < 2.4 or planet.high_distance(dir) < 2.0:
					astray.append("%.0f,%.0f" % [dir.dot(planet.plaza_east) * planet.ground_radius, dir.dot(planet.plaza_south) * planet.ground_radius])
	dev._check(trees > 400 and astray.is_empty(), "there are %d trees, none on a road, in water or on the rails %s" % [trees, astray])
	# What maps and stories lead to stands where it is said to stand.
	var lost: Array[String] = []
	for name: String in wild.SIGHTS.keys() + wild.NIGHT_SIGHTS.keys():
		var at: Vector3 = wild.sight(name)
		var there := false
		for place: Vector3 in _places(garden, at, 3.4):
			there = true
			break
		if not there and not world.is_taken(at) or planet.bank_distance(at) < 0.0 or planet.track_distance(at) < 2.4:
			lost.append(name)
	dev._check(lost.is_empty(), "every sight is where it should be %s" % [lost])
	# Room to walk and to land.
	var asked := 0
	var walked := 0
	var landed := 0
	var far := 0.0
	for i in 60:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not world.is_free(dir, 0.0, 1.5):
			continue
		asked += 1
		walked += 1 if world.may_walk(dir) else 0
		var spot: Vector3 = space.open_ground(dir, space.rocket.ROOM, 34.0)
		if spot != Vector3.ZERO:
			landed += 1
			far += planet.arc(dir, spot)
	dev._check(asked > 15 and walked > asked * 0.7, "animals can walk about there (%d places of %d)" % [walked, asked])
	dev._check(landed == asked and far / maxi(landed, 1) < 9.0, "the rocket can land there (%d of %d, %.1f m away)" % [landed, asked, far / maxi(landed, 1)])
	_animals(dev, world)
	await _runs(dev, space)
	# No wild grass on the playing field, but beside it.
	var field: Vector3 = world.village(world.FIELD_AT)
	space.player.place(field, world.village(world.MILL_AT))
	await dev.get_tree().process_frame
	for i in 400:
		await dev.get_tree().process_frame
		if i > 3 and not garden._growing:
			break
	var on := _places(garden, field, 6.4).size()
	var beside := _places(garden, field, 13.0).size() - on
	dev._check(on == 0 and beside > 60, "nothing wild grows on the playing field (%d), but round it (%d)" % [on, beside])
	# The tit looks out of its house when she comes, and hides when she is too near.
	var box: Node3D = null
	for child in world.get_children():
		if child.get_script() != null and (child.get_script() as Script).resource_path.ends_with("bird_box.gd"):
			box = child
	var under: Vector3 = box.position.normalized()
	space.player.place(planet.offset_dir(under, planet.upright_basis(under, field).x, planet.upright_basis(under, field).z, Vector2(0.0, -4.0)), under)
	var seen := false
	for i in 300:
		await dev.get_tree().process_frame
		seen = seen or box._out >= 1.0
		if seen:
			break
	dev._check(seen, "a tit looks out of its house when she comes near")
	space.player.place(planet.offset_dir(under, planet.upright_basis(under, field).x, planet.upright_basis(under, field).z, Vector2(0.0, -0.9)), under)
	for i in 60:
		await dev.get_tree().process_frame
	dev._check(box._out <= 0.0, "and goes in when she stands under it")
	await _by_night(dev, space)


## What shines on the night side: the mushrooms that sound, and the fireflies.
## The plants leave room for the animals: each that was planned has found a home (those that find none are left out without a
## word), and those on foot have somewhere to go from there.
func _animals(dev: Node, world: Node) -> void:
	var life: Node3D = world.wildlife
	var wished := {}
	for plan: Array in life._planned:
		wished[plan[0]] = int(wished.get(plan[0], 0)) + int(plan[1])
	var there := {}
	var stuck := []
	var least := [40, ""]
	for beast in life.beasts:
		there[beast.kind] = int(there.get(beast.kind, 0)) + 1
		if beast.how in ["air", "water", "leap"]:
			continue
		var ways := 0
		for i in 40:
			var goal: Vector3 = life._near(beast.home, beast.roam)
			ways += int(world.may_walk(goal) and life._way_is_clear(beast.home, goal))
		if ways < least[0]:
			least = [ways, beast.kind]
		if ways < 5:
			var home: Vector3 = beast.home.normalized()  # (puisto: and where it lives, in village metres)
			var from: Vector2 = Vector2(home.dot(world.planet.plaza_east), home.dot(world.planet.plaza_south)).normalized() * world.planet.arc(home, world.planet.plaza_dir)
			stuck.append("%s %d of 40 at %.0f,%.0f" % [beast.kind, ways, from.x, from.y])
	var short := []
	for kind: String in wished:
		if int(there.get(kind, 0)) < int(wished[kind]):
			short.append("%s %d of %d" % [kind, there.get(kind, 0), wished[kind]])
	dev._check(short.is_empty(), "every animal has found a home %s" % [short])
	dev._check(stuck.is_empty(), "the animals on foot have somewhere to go (the least: %d of 40, %s) %s" % [least[0], least[1], stuck])


func _by_night(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var tree: SceneTree = dev.get_tree()
	var her: CharacterBody3D = space.player
	var organ: Node3D = world.get_node("MushroomRing")
	var flies: Node3D = world.get_node("Fireflies")
	var ring: Vector3 = world.get_node("Wild").sight("mushroom_ring")
	var sounded := 0
	var thrown := 0
	var answered := false
	for i in organ._all.size():
		var place: Transform3D = organ._all[i]["place"]
		var up := place.origin.normalized()
		her.place(ring, up)
		her.global_position = place.origin + up * (0.95 * float(organ._all[i]["size"]) + 0.5)
		var before: int = organ._played.size()
		var most := 0.0
		for k in 50:
			await tree.physics_frame
			answered = answered or organ._answers
			if organ._played.size() > before or answered:
				most = maxf(most, her.velocity.dot(up))
		sounded += 1 if organ._played.size() > before or answered else 0
		thrown += 1 if most > 4.0 else 0
	dev._check(sounded == 8 and thrown == 8, "each of the eight mushrooms sounds (%d) and throws her up (%d)" % [sounded, thrown])
	dev._check(answered, "when all have sounded, they answer")
	# From the ground she can jump onto the highest of them.
	var first: Transform3D = organ._all[0]["place"]
	var toward := first.origin.normalized()
	her.place(toward.lerp(ring, 1.9 / world.planet.arc(toward, ring)).normalized(), toward)
	for i in 20:
		await tree.physics_frame
	Input.action_press("move_forward")
	Input.action_press("jump")
	var on := false
	for i in 70:
		await tree.physics_frame
		on = on or organ._on == 0
	Input.action_release("move_forward")
	Input.action_release("jump")
	dev._check(on, "she can jump onto the highest of them from the ground")
	# The gnomes dance when nobody disturbs them, run home when she comes running, and come out again when she stands still.
	var folk: Node3D = world.get_node("NightGnomes")
	var out := func() -> int: return folk._all.filter(func(one: Dictionary) -> bool: return one["state"] == folk.OUT).size()
	var dance: Vector3 = world.get_node("Wild").sight("shining_ring")
	her.place(world.night(Vector2(5.0, 21.6)), dance)
	for i in 60 * 8:
		await tree.process_frame
	var danced: int = out.call()
	Input.action_press("move_forward")
	Input.action_press("run")
	var least := danced
	for i in 60 * 2:
		await tree.physics_frame
		least = mini(least, out.call())
	Input.action_release("move_forward")
	Input.action_release("run")
	her.place(dance, world.night(Vector2.ZERO))
	for i in 60 * 9:
		await tree.process_frame
	dev._check(danced == 5 and least == 0 and out.call() == 5, "five gnomes dance (%d), run home when she comes running (%d left), and come out to her when she stands still (%d)" % [danced, least, out.call()])
	# The fireflies come to her when she stands still, and are not there by day.
	her.place(ring, toward)
	for i in 300:
		await tree.process_frame
	dev._check(flies._shown.visible and flies._come > 0.3, "fireflies come to her when she stands still (%.1f)" % flies._come)
	her.place(world.village(world.FIELD_AT), world.village(world.MILL_AT))
	for i in 3:
		await tree.process_frame
	dev._check(not flies._shown.visible, "and there are none by day (%d of them by night)" % flies._homes.size())
	# The swing under the oak: it swings higher and higher, and she flies when she lets go.
	var swing: Node3D = world.get_node("TreeSwing")
	var under := swing.position.normalized()
	her.place(world.planet.offset_dir(under, swing.basis.x, swing.basis.z, Vector2(0.0, 0.9)), under)
	swing.interact(her)
	var high := 0.0
	for i in 60 * 6:
		await tree.physics_frame
		high = maxf(high, world.planet.arc(her.global_position.normalized(), under))
	Input.action_press("jump")
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release("jump")
	var flown := her.global_position
	for i in 90:
		await tree.physics_frame
	dev._check(high > 1.2 and not her.riding and not swing._riding and flown.distance_to(her.global_position) > 1.5, "she swings under the oak (%.1f m to each side) and flies off it (%.1f m)" % [high, flown.distance_to(her.global_position)])
	var arm: Node3D = world.get_node("OakArm/Rest")
	her.place(arm.global_position.normalized(), under)
	dev._check(arm.reach_distance(her.global_position) < 2.0 and arm.prompt() == "[E]  Istu", "one can sit on the low arm of the oak")
	# The pile of stones grows, until it has one too many.
	var pile: Node3D = world.get_node("Cairn")
	her.place(world.planet.offset_dir(pile.position.normalized(), pile.basis.x, pile.basis.z, Vector2(0.0, 1.1)), pile.position.normalized())
	dev._check(pile.reach_distance(her.global_position) < 2.4, "she reaches the pile of stones")
	var lowest := []
	for i in 6:
		pile.interact(her)
		for k in 100:
			await tree.process_frame
		lowest.append(pile._stones.map(func(stone: Node3D) -> float: return stone.position.y).min())
	dev._check(lowest[4] > -0.05 and lowest[5] < -1.0 and pile._stones.size() == 6, "five stones stay on the pile, the sixth brings them down %s" % [lowest])


## She runs straight on across the country, wherever it takes her, and is not held up for long: once round the whole planet
## from the park to the north (the park itself has a hedge and a gate), and a few shorter ways.
func _runs(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var planet: Node3D = world.planet
	var tree: SceneTree = dev.get_tree()
	var ran := 0.0
	var could := 0.0
	var held := 0
	var side := "move_right"
	var stuck: Array[String] = []
	for way: Array in [[Vector2(30, -47), Vector2(30, -107), 42], [Vector2(-43, -17), Vector2(-73, -20), 12], [Vector2(10, 40), Vector2(30, 80), 12], [Vector2(50, 10), Vector2(90, 20), 12], [Vector2(-40, 20), Vector2(-70, 50), 12]]:
		space.player.place(world.village(way[0]), world.village(way[1]))
		for i in 10:
			await tree.physics_frame
		Input.action_press("move_forward")
		Input.action_press("run")
		var last: Vector3 = space.player.global_position
		var slow := 0
		var aside := 0
		var line := 0.0
		for i in 60 * int(way[2]):
			await tree.physics_frame
			var step: float = space.player.global_position.distance_to(last)
			last = space.player.global_position
			line += step
			slow = slow + 1 if step < 1.6 / 60.0 else 0
			held = maxi(held, slow)
			# A house or a fence stands in her way: as a child does, she goes round it, to one side and then to the other.
			if slow > 0 and slow % 50 == 0:
				Input.action_release("move_forward")
				Input.action_release(side)
				side = "move_right" if side == "move_left" else "move_left"
				Input.action_press(side)
				aside = 0
			elif slow == 0 and Input.is_action_pressed(side):
				aside += 1
				if aside > 60:
					aside = 0
					Input.action_release(side)
					side = "move_right" if side == "move_left" else "move_left"  # (so that the same side comes next)
					Input.action_press("move_forward")
			if slow == 40:
				var up: Vector3 = last.normalized()
				stuck.append("%.0f,%.0f%s" % [planet.arc(up, planet.plaza_dir) * signf(up.dot(planet.plaza_east)) * absf(up.dot(planet.plaza_east)) / Vector2(up.dot(planet.plaza_east), up.dot(planet.plaza_south)).length(),
						planet.arc(up, planet.plaza_dir) * up.dot(planet.plaza_south) / Vector2(up.dot(planet.plaza_east), up.dot(planet.plaza_south)).length(), " (water)" if space.player.swimming else ""])
		for action: String in ["move_forward", "move_left", "move_right", "run"]:
			Input.action_release(action)
		print("  note  from %s toward %s: %.0f m in %d s" % [way[0], way[1], line, way[2]])
		ran += line
		could += 8.2 * float(way[2])
	dev._check(ran > could * 0.6 and held < 240, "she runs across the country and is never held up for long (%.0f m of %.0f, %.1f s) %s" % [ran, could, held / 60.0, stuck])


## Every kind loads, is not too heavy, and can be planted and made as a thing of its own.
func _all_kinds(dev: Node, world: Node3D, rng: RandomNumberGenerator) -> void:
	var missing: Array[String] = []
	var heavy: Array[String] = []
	var plants: Planting = world.add_part(Planting.new(), "TestKinds")
	var models := {}
	for kind: String in Nature.KINDS:
		var what: Dictionary = Nature.KINDS[kind]
		for name: String in what["models"]:
			models[name] = true
			if not Garden.has(name):
				missing.append(name)
				continue
			var near := Garden.mesh(name).surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3 as int
			var most: Array = MOST.get(name, MOST[what["in"]])
			if near > int(most[0]):
				heavy.append("%s %d" % [name, near])
			if load("res://models/%s.res" % name).has_meta("far"):
				var far := Garden.mesh(name, {}, "far").surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3 as int
				if far > int(most[1]):
					heavy.append("%s (far) %d" % [name, far])
			elif what["in"] == "wood" or what["in"] == "bush":
				missing.append(name + ":far")
		Nature.put(plants, kind, world.around(world.MEADOW_AT, Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0))), rng)
		var thing := Nature.model(kind, {}, rng)
		if thing.get_child_count() == 0 or (float(what.get("solid", 0.0)) > 0.0 or what.has("solids")) != (thing.find_children("*", "StaticBody3D", true, false).size() == 1):
			missing.append(kind + " as a thing")
		thing.free()
	plants.finish()
	dev._check(missing.is_empty(), "all %d models of %d kinds are there %s" % [models.size(), Nature.KINDS.size(), missing])
	dev._check(heavy.is_empty(), "and none has too many triangles %s" % [heavy])
	# An apple tree without its apples, and where each of them hung.
	var hung := Nature.marks("apple", "fruit")
	var fewer := [0, 0]
	for i in 2:
		fewer[i] = Garden.mesh("apple", [{}, Nature.PICKED][i]).surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
	dev._check(hung.size() > 8 and fewer[0] - fewer[1] > hung.size() * 20, "the apples can be picked (%d of them, %d triangles)" % [hung.size(), fewer[0] - fewer[1]])
	plants.free()


func _one_wood(dev: Node, space: Node, rng: RandomNumberGenerator) -> void:
	var world: Node3D = space.here
	var planet: Node3D = world.planet
	var plants: Planting = world.add_part(Planting.new(), "TestWood")
	var middle: Vector3 = world.around(world.SPRUCES_AT, Vector2(0.0, 3.0))
	var began := Time.get_ticks_usec()
	var trees := Nature.grove(world, plants, middle, 13.0, {"spruce": 6, "birch": 2, "young_spruce": 3, "bush": 2, "stump": 1, "fern": 12, "blueberry": 10}, 3.6, rng)
	plants.finish()
	var took := (Time.get_ticks_usec() - began) / 1000.0
	var nearest := 99.0
	var wrong := 0
	for i in trees.size():
		if planet.path_distance(trees[i]) < 1.5 or planet.bank_distance(trees[i]) < 1.0 or planet.track_distance(trees[i]) < 3.0 or planet.arc(trees[i], middle) > 14.5:
			wrong += 1
		for k in i:
			nearest = minf(nearest, planet.arc(trees[i], trees[k]))
	dev._check(trees.size() >= 14, "a wood has trees (%d)" % trees.size())
	dev._check(wrong == 0, "none of them on a road, in water or on the rails (%d)" % wrong)
	dev._check(nearest > 1.1, "and none in another (%.1f m)" % nearest)
	dev._check(took < 150.0, "and it is planted quickly (%.0f ms)" % took)
	# She bumps into a trunk.
	space.player.place(world.around(world.SPRUCES_AT, Vector2(0.0, 16.0)), middle)
	await dev.get_tree().physics_frame
	await dev.get_tree().physics_frame
	var trunk: Vector3 = trees[0]
	var aside: Vector3 = planet.upright_basis(trunk, planet.plaza_dir).x
	var at: Vector3 = planet.ground_point(trunk) + trunk * 0.6
	var hit := _ray(world, at + aside * 1.4, at - aside * 0.2)
	dev._check(not hit.is_empty() and (hit["position"] as Vector3).distance_to(at) < 0.6, "a trunk is solid")
	plants.queue_free()


func _flowers_and_shores(dev: Node, world: Node3D, rng: RandomNumberGenerator) -> void:
	var planet: Node3D = world.planet
	# Drifts are thick in the middle and thin at the edge. (The garden remembers every plant: these are counted in it.)
	var garden: Node3D = Garden.of(world)
	var plants: Planting = world.add_part(Planting.new(), "TestFlowers")
	var middle: Vector3 = world.around(world.MEADOW_AT, Vector2(6.5, 6.5))  # (puisto: beside the walks)
	var before := _places(garden)
	Nature.drift(world, plants, middle, 5.0, {"poppy": 3, "cornflower": 2}, rng, 4.0)
	var inner := 0
	var outer := 0
	var astray := 0
	for place in _newer(garden, before):
		var far: float = planet.arc(place.normalized(), middle)
		if far < 2.5:
			inner += 1
		elif far < 5.0:
			outer += 1
		if planet.path_distance(place.normalized()) < 0.2 or planet.bank_distance(place.normalized()) < 0.3:
			astray += 1
	dev._check(inner > 30 and inner / 19.6 > 1.4 * outer / 58.9, "a drift of flowers is thick in the middle (%d) and thin at the edge (%d)" % [inner, outer])
	dev._check(astray == 0, "and keeps off roads and water (%d)" % astray)
	# At least half of a shore stays open.
	before = _places(garden)
	var pond: Vector3 = world.village(world.POND_AT)
	Nature.shore(world, plants, pond, 10.0, rng)
	var grown: Array[Vector3] = []
	for place in _newer(garden, before):
		grown.append(place.normalized())
	var edge := 0
	var open := 0
	for k in 120:
		# From the middle of the pond outward to where the water ends.
		var way := Vector2.from_angle(k * TAU / 120.0)
		var far := 0.5
		while far < 12.0 and planet.bank_distance(world.around(world.POND_AT, way * far)) < 0.0:
			far += 0.1
		if far >= 12.0 or far < 1.0:
			continue
		edge += 1
		var bank: Vector3 = world.around(world.POND_AT, way * far)
		var free := true
		for place in grown:
			if planet.arc(place, bank) < 0.6:
				free = false
				break
		open += 1 if free else 0
	dev._check(grown.size() > 4, "something grows on the shore (%d)" % grown.size())
	dev._check(edge > 40 and open > edge * 0.5, "and more than half of it is open (%d of %d)" % [open, edge])
	plants.free()


## The things she can walk through, stand on and bump into.
func _hard_things(dev: Node, space: Node, rng: RandomNumberGenerator) -> void:
	var world: Node3D = space.here
	var planet: Node3D = world.planet
	var plants: Planting = world.add_part(Planting.new(), "TestThings")
	var spot := func(x: float, y: float) -> Vector3: return world.around(world.MEADOW_AT, Vector2(x, y))
	Nature.put(plants, "hollow_log", spot.call(-6.0, 4.0), rng, {"size": 1.0, "turn": 0.0})
	Nature.put(plants, "boulder_flat", spot.call(0.0, 5.0), rng, {"size": 1.0, "turn": 0.0})
	Nature.put(plants, "log", spot.call(5.0, 4.0), rng, {"size": 1.0, "turn": 0.0})
	Nature.put(plants, "oak", spot.call(0.0, -6.0), rng, {"size": 1.0, "turn": 0.0})
	# (Without finish(): the planting does it by itself at the end of the frame.)
	for i in 3:
		await dev.get_tree().physics_frame
	var log_at: Vector3 = spot.call(-6.0, 4.0)
	var frame: Basis = planet.upright_basis(log_at, planet.plaza_dir)
	var floor_at: Vector3 = planet.ground_point(log_at)
	var through := true
	for high: float in [0.45, 0.8, 1.1]:
		through = through and _ray(world, floor_at + log_at * high + frame.z * 3.4, floor_at + log_at * high - frame.z * 3.4).is_empty()
	dev._check(through, "one can look and walk through the hollow log")
	dev._check(not _ray(world, floor_at + log_at * 0.6 + frame.x * 3.0, floor_at + log_at * 0.6).is_empty(), "but not through its side")
	var stone: Vector3 = spot.call(0.0, 5.0)
	var hit := _ray(world, planet.ground_point(stone) + stone * 4.0, planet.ground_point(stone))
	dev._check(not hit.is_empty() and (hit["position"] as Vector3).length() - planet.height(stone) > 0.35, "the flat boulder can be stood on")
	var fallen: Vector3 = spot.call(5.0, 4.0)
	hit = _ray(world, planet.ground_point(fallen) + fallen * 3.0, planet.ground_point(fallen))
	dev._check(not hit.is_empty() and (hit["position"] as Vector3).length() - planet.height(fallen) > 0.25, "and a fallen trunk")
	# The old oak has an arm so low that she can hop up and sit on it.
	var oak: Vector3 = spot.call(0.0, -6.0)
	var seat: Vector3 = planet.ground_point(oak) + planet.upright_basis(oak, planet.plaza_dir) * Nature.mark("oak", "seat")
	hit = _ray(world, seat + oak * 0.6, seat - oak * 0.6)
	dev._check(not hit.is_empty() and (hit["position"] as Vector3).distance_to(seat) < 0.12 and seat.length() - planet.height(oak) < 1.25, "she can sit on the old oak's low arm")
	# In a wood the camera must not jump up to her at every tree: it goes through slim trunks, which open there.
	Nature.put(plants, "birch", spot.call(8.0, -6.0), rng, {"size": 1.0, "turn": 0.0, "shape": "birch", "tilt": 0.0})
	plants.finish()
	var reach := {}
	for tree: String in ["birch", "oak"]:
		var at: Vector3 = spot.call(8.0 if tree == "birch" else 0.0, -6.0)
		var toward: Vector3 = planet.upright_basis(at, planet.plaza_dir) * Vector3(1.0, 0.0, 1.0).normalized()
		space.player.global_position = planet.ground_point((at + toward * 2.0 / planet.ground_radius).normalized())
		space.rig._glide = Vector3.ZERO
		for i in 6:
			await dev.get_tree().physics_frame
			space.rig.look_toward(space.rig.global_position + toward * 5.0)
		reach[tree] = space.rig.reach() / space.rig.distance
	dev._check(reach["birch"] > 0.95 and reach["oak"] < 0.7, "the camera goes through a birch, but round the old oak (%.2f, %.2f)" % [reach["birch"], reach["oak"]])
	plants.queue_free()


func _ray(world: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	var asked := PhysicsRayQueryParameters3D.create(world.global_position + from, world.global_position + to, 1)
	asked.hit_from_inside = false
	var hit := world.get_world_3d().direct_space_state.intersect_ray(asked)
	if not hit.is_empty():
		hit["position"] = (hit["position"] as Vector3) - world.global_position
	return hit


## Where everything in the garden stands (its keys); or only what is within `metres` of `near`.
func _places(garden: Node3D, near := Vector3.ZERO, metres := 0.0) -> Dictionary:
	var all := {}
	var ground: float = garden.world.planet.ground_radius
	for piece in garden._pieces:
		if metres > 0.0 and garden.world.planet.arc(piece.dir, near) > metres + 8.0:
			continue
		for list: PackedFloat32Array in piece.plants.values():
			for i in range(0, list.size(), Garden.FLOATS):
				var at := Vector3(list[i + 3], list[i + 7], list[i + 11])
				if metres <= 0.0 or ground * at.angle_to(near) < metres:
					all[at] = true
	return all


## Those that were not there `before`.
func _newer(garden: Node3D, before: Dictionary) -> Array[Vector3]:
	var all: Array[Vector3] = []
	for place: Vector3 in _places(garden):
		if not before.has(place):
			all.append(place)
	return all


## For pictures. "show=oak=birch@far": these in a half circle before her, 9 metres away ("show8=..." 8 metres;
## "apple@picked" without its fruit, "apple@one" as a solid tree of its own).
## "patch=daisy=poppy": a patch of each of these kinds, 4 metres away ("patch6=..." 6 metres).
## "plant": woods, drifts, shores and verges in the places where they would be (once in an album is enough);
## "bare": the plants of the old wild.gd are hidden.
func stage(dev: Node, space: Node, word: String) -> void:
	var words := word.split("=")
	var world: Node3D = space.here
	for old: Node in dev.get_tree().get_nodes_in_group("shown_plant"):
		old.free()
	if words[0].begins_with("show"):
		_show(space, words)
	if words[0].begins_with("patch"):
		_patches(space, words)
	if word == "plant" and not world.has_node("TryPlants"):
		_hide_old(world)
		_plant(world)
	if word == "bare":
		_hide_old(world)
	if words[0] == "who":  # the parts of the world without a name: where they stand and what they are made of
		for child in world.get_children():
			var it := child as Node3D
			if it != null and String(it.name).begins_with("@") and it.is_visible_in_tree():
				var shapes := it.find_children("*", "GeometryInstance3D", true, false)
				if it is GeometryInstance3D or shapes.size() > 0:
					var at: Vector3 = it.global_position.normalized()
					var kinds := {}
					for shape in shapes:
						kinds[shape.get_class()] = int(kinds.get(shape.get_class(), 0)) + 1
					print("shot: who %s %s %d shapes %s, %.0f m from the village toward (%.1f, %.1f)" % [it.get_class(), (it.get_script() as Script).resource_path if it.get_script() != null else "", shapes.size(), kinds,
							world.planet.arc(at, world.planet.plaza_dir), at.dot(world.planet.plaza_east), at.dot(world.planet.plaza_south)])
	if words[0] == "air":  # as from the rocket: air=25=40 is 25 m up, looking 40 degrees down; air=25=40=12 also tells who draws the most
		var rig: Node3D = space.player.rig
		var up: Vector3 = space.player.global_position.normalized()
		var ahead: Vector3 = rig.forward(up)
		space.player.set_physics_process(false)
		space.player.visible = false
		rig.process_mode = Node.PROCESS_MODE_DISABLED
		rig.camera.top_level = true
		rig.camera.fov = 65.0
		rig.camera.global_transform = Transform3D(Basis.looking_at(ahead.rotated(ahead.cross(up).normalized(), -deg_to_rad(float(words[2]))), up), up * (world.planet.ground_radius + float(words[1])))
		await dev.get_tree().create_timer(2.5).timeout
		if words.size() > 3:
			await _costs(dev, space, int(words[3]))
	if words[0] == "room":  # room=7: places of the night side with so many metres free of rails, roads, waters and woods round them
		for y in range(-60, 61, 3):
			for x in range(-60, 61, 3):
				var dir: Vector3 = world.night(Vector2(x, y))
				var least: float = minf(minf(world.planet.track_distance(dir), world.planet.high_distance(dir) - 1.0), minf(world.planet.path_distance(dir), world.planet.bank_distance(dir)))
				least = minf(least, Vector2(x, y).length() - 21.0)
				for one: Array in world.planet.covers:
					least = minf(least, world.planet.arc(dir, one[0]) - float(one[1]) + 2.0)
				if least > float(words[1]):
					print("shot: room %d,%d: %.1f m, dusk line %.0f" % [x, y, least, rad_to_deg(dir.angle_to(world.sun_dir))])
	if words[0] == "near":  # near=x,y=n:x,y: how far it is from these places (n: by night) to roads, waters and rails
		for text in words.slice(1):
			var there: Vector3 = dev._place(world, text)
			print("shot: near %s: road %.1f, water %.1f, rails %.1f, high line %.1f, taken %s, area %s" % [text, world.planet.path_distance(there), world.planet.bank_distance(there),
					world.planet.track_distance(there), world.planet.high_distance(there), world.is_taken(there), not world.get_node("Wild")._outside(there)])
	if words[0] == "use":  # use=TreeSwing=3: she does what the button does there, and three seconds go by
		for turn in int(words[3]) if words.size() > 3 else 1:  # (use=Cairn=1=5: five times)
			world.get_node(words[1]).interact(space.player)
			for i in int(float(words[2]) * 60.0):
				await dev.get_tree().physics_frame
	if words[0] == "ways":  # lines for an album: along every road and both railways where they run through the open country
		_ways(world)
	if words[0] == "hits":  # she runs straight on for two seconds: what does she run into?
		var her: CharacterBody3D = space.player
		Input.action_press("move_forward")
		Input.action_press("run")
		for i in 150:
			await dev.get_tree().physics_frame
			if i % 10 == 9:
				var told := "shot: hits %.2f s, speed %.1f, wall %s:" % [i / 60.0, her.get_real_velocity().length(), her.is_on_wall()]
				for k in her.get_slide_collision_count():
					var hit := her.get_slide_collision(k)
					for j in hit.get_collision_count():
						told += " %s/%s up %.2f" % [((hit.get_collider(j) as Node).get_parent()).name, (hit.get_collider(j) as Node).name, hit.get_normal(j).dot(her.up_direction)]
				print(told)
		Input.action_release("move_forward")
		Input.action_release("run")
	if words[0] == "glide":  # glide=8=14: the camera flies on 8 m high, 14 m in a second: how near is bare ground before it?
		var garden: Node3D = Garden.of(world)
		var camera: Camera3D = space.player.rig.camera
		await stage(dev, space, "air=%s=20" % words[1])
		var least := 99.0
		var each := []
		var began := Time.get_ticks_msec()
		var frames := 0
		while Time.get_ticks_msec() - began < 4000:
			await dev.get_tree().process_frame
			frames += 1
			var up: Vector3 = camera.global_position.normalized()
			var ahead: Vector3 = (-camera.global_basis.z - up * -camera.global_basis.z.dot(up)).normalized()
			var turn := up.cross(ahead).normalized()
			camera.global_transform = Transform3D(Basis(turn, float(words[2]) * dev.get_process_delta_time() / camera.global_position.length())) * camera.global_transform
			var bare := 99.0
			for piece: Garden.Piece in garden._pieces:
				var off: Vector3 = piece.dir * 60.0 - camera.global_position
				if piece.grown < garden._growers.size() and off.length() < bare and (-camera.global_basis.z).angle_to(off) < 0.75:
					bare = off.length()
			least = minf(least, bare)
			if frames % 30 == 0:
				each.append("%.0f" % bare)
		print("shot: glide %s m high, %s m/s: bare ground at %.0f m at the nearest; now and then: %s (%d frames)" % [words[1], words[2], least, ", ".join(each), frames])
	if words[0] == "growth":  # how long the ground takes to grow
		var Its: GDScript = load("res://scripts/garden.gd")
		print("shot: GROWN %d pieces, %.2f ms each" % [Its.grown[0], Its.grown[1] / 1000.0 / maxi(Its.grown[0], 1)])
	if words[0] == "kinds":  # which plants make the triangles of this view
		var garden: Node3D = Garden.of(world)
		var found := []
		for model: String in garden._by_model:
			for entry: Array in garden._by_model[model]:
				for layer: String in ["near", "far"]:
					var shown: MultiMeshInstance3D = entry[2].get(layer)
					if shown != null and shown.visible:
						var tris: int = shown.multimesh.mesh.surface_get_array_index_len(0) / 3
						found.append([tris * shown.multimesh.visible_instance_count / 1000, model, layer, shown.multimesh.visible_instance_count, tris])
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("shot: KINDS %d lists" % found.size())
		for one: Array in found.slice(0, int(words[1]) if words.size() > 1 else 12):
			print("shot:   %4d k  %s %s: %d of %d triangles" % one)
	if words[0] == "behind":  # what is drawn although it is behind the edge of the planet
		var eye: Vector3 = world.get_viewport().get_camera_3d().global_position
		var ground: float = world.planet.ground_radius
		var edge := acos(clampf((ground - 1.0) / eye.length(), -1.0, 1.0))
		var found := {}
		for shape: GeometryInstance3D in world.find_children("*", "GeometryInstance3D", true, false):
			if not shape.is_visible_in_tree() or shape.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or shape is MultiMeshInstance3D:
				continue
			var box := shape.global_transform * shape.get_aabb()
			var at := box.get_center()
			var high := maxf(at.length() + box.size.length() * 0.5, ground)
			var part: Node = shape
			while part.get_parent() != world:
				part = part.get_parent()
			var called := String(part.name) if not String(part.name).begins_with("@") else "(%s)" % ((part.get_script() as Script).resource_path.get_file() if part.get_script() != null else part.get_class())
			if not found.has(called):
				found[called] = [0, 0]
			found[called][1] += 1
			if at.length() > 1.0 and at.angle_to(eye) - box.size.length() * 0.5 / ground > edge + acos((ground - 1.0) / high):
				found[called][0] += 1
		for called: String in found:
			if found[called][0] > 0:
				print("shot: behind %4d of %4d shapes  %s" % [found[called][0], found[called][1], called])
	if words[0] == "lamps":  # the real lights near her, and what they cost here
		var count := func() -> int:
			for k in 3:
				await RenderingServer.frame_post_draw
			return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		dev.get_tree().paused = true
		var all: int = await count.call()
		for lamp: Light3D in dev.get_tree().root.find_children("*", "Light3D", true, false):
			if lamp.is_visible_in_tree():
				lamp.visible = false
				var less: int = await count.call()
				lamp.visible = true
				print("shot: lamp %d draws: %s, light %.1f, reaches %.1f, %.0f m away" % [all - less, lamp.get_path(), lamp.light_energy, lamp.get("omni_range") if lamp is OmniLight3D else 0.0, lamp.global_position.distance_to(space.player.global_position)])
		dev.get_tree().paused = false
	if words[0] == "costs":
		await _costs(dev, space, int(words[1]) if words.size() > 1 else 16)
	if word == "deep":  # an old, dense spruce wood where she stands
		var rng := RandomNumberGenerator.new()
		rng.seed = 8
		var plants: Planting = world.add_part(Planting.new(), "TryDeep")
		var began := Time.get_ticks_msec()
		var trees := Nature.grove(world, plants, space.player.global_position.normalized(), 13.0, {"tall_spruce": 9, "spruce": 9, "young_spruce": 5, "birch": 1, "fern": 75, "blueberry": 85, "moss": 45,
				"stump": 2, "log": 1.4, "root_plate": 0.7, "boulder": 1.4, "stone": 4, "toadstool": 9, "chanterelle": 7, "grass_tall": 20}, 2.7, rng)
		plants.finish()
		print("shot: a deep wood of %d trees took %d ms" % [trees.size(), Time.get_ticks_msec() - began])
	if word == "paints":
		for file in DirAccess.get_files_at("res://models"):
			if file.ends_with(".res"):
				var it: Resource = load("res://models/" + file)
				if not it.has_meta("near") and it.has_meta("paints") and it.get_meta("paints").size() > 4:
					print("shot: %s has %d paints" % [file, it.get_meta("paints").size()])
	if word.begins_with("gpu"):  # what the painted leaves cost: the graphics card's time with them and without
		var view: RID = world.get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(view, true)
		var best := [999.0, 999.0]
		for turn in 8:
			for layer: String in ["near", "far"]:
				(Garden.paint(layer) as ShaderMaterial).set_shader_parameter("close_look", float(turn % 2))
			for frame in 40:
				await dev.get_tree().process_frame
				if frame > 8:
					best[turn % 2] = minf(best[turn % 2], RenderingServer.viewport_get_measured_render_time_gpu(view))
		print("shot: graphics card %.2f ms without painted leaves, %.2f ms with them" % best)
	if word == "speed":
		_speed(world)
	if word == "run":
		await _run(world)
	if word == "arm":
		await _arm(dev, space)
	if word == "sizes":  # how high and wide each kind stands, for the notes
		for kind: String in Nature.KINDS:
			var what: Dictionary = Nature.KINDS[kind]
			var line := ""
			for name: String in what.models:
				if not line.contains(name + " "):
					var box := Garden.mesh(name).get_aabb()
					line += "%s %.1fx%.1f  " % [name, box.end.y, maxf(box.size.x, box.size.z)]
			print("shot: %-16s x%.2f-%.2f  %s" % [kind, what.size[0], what.size[1], line])
	await dev.get_tree().create_timer(0.3).timeout


## Who draws how much in this view: every part of the world and of space is hidden for a moment, one after another.
func _costs(dev: Node, space: Node, most: int) -> void:
	var world: Node3D = space.here
	var groups := {}
	for root: Node in [world, space, world.get_node_or_null("Planet"), world.get_node_or_null("Garden")]:
		if root == null:
			continue
		for child in root.get_children():
			if child == world or child.name == "Planet" or child.name == "Garden" and root == world or not child is Node3D or not (child as Node3D).is_visible_in_tree():
				continue
			var called := String(child.name) if not String(child.name).begins_with("@") else "(%s)" % (child.get_class() if child.get_script() == null else (child.get_script() as Script).resource_path.get_file())
			if root.name == "Garden":
				called = "GARDEN"
			if not groups.has(called):
				groups[called] = []
			groups[called].append(child)
	var count := func() -> Vector2i:
		for k in 3:
			await RenderingServer.frame_post_draw
		return Vector2i(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	var paused := dev.get_tree().paused
	dev.get_tree().paused = true
	var all: Vector2i = await count.call()
	var found := []
	for called: String in groups:
		for node: Node3D in groups[called]:
			node.visible = false
		var less: Vector2i = await count.call()
		for node: Node3D in groups[called]:
			node.visible = true
		found.append([all.x - less.x, (all.y - less.y) / 1000, called, groups[called].size()])
	var suns: Array[Light3D] = []
	for sun: Light3D in dev.get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		if sun.shadow_enabled:
			suns.append(sun)
			sun.shadow_enabled = false
	var flat: Vector2i = await count.call()
	for sun in suns:
		sun.shadow_enabled = true
	dev.get_tree().paused = paused
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("shot: COSTS all %d draws %d k, without the sun's shadows %d draws %d k" % [all.x, all.y / 1000, flat.x, flat.y / 1000])
	for one: Array in found.slice(0, most):
		if one[0] > 1:
			print("shot:   %5d draws %5d k  %s x%d" % one)


## Places every few metres along the roads (rNN_MM), the railway (tNN) and the high line (hNN), each looking on along it.
func _ways(world: Node3D) -> void:
	var planet: Node3D = world.planet
	var wild: Node3D = world.get_node("Wild")
	var spot := func(dir: Vector3) -> String:
		var by_night: bool = dir.dot(planet.plaza_dir) < 0.0
		var middle: Vector3 = -planet.plaza_dir if by_night else planet.plaza_dir
		var south: Vector3 = -planet.plaza_south if by_night else planet.plaza_south
		var at := Vector2(dir.dot(planet.plaza_east), dir.dot(south)).normalized() * middle.angle_to(dir) * float(planet.ground_radius)
		return "%s%.1f,%.1f" % ["n:" if by_night else "", at.x, at.y]
	var country := func(dir: Vector3) -> bool: return wild._outside(dir) and planet.arc(dir, -planet.plaza_dir) > 19.0
	var roads: Array = []
	for piece: Array in planet._paths:
		if not roads.is_empty() and (roads[-1][-1] as Vector3).distance_to(piece[0]) < 0.001:
			roads[-1].append(piece[1])
		else:
			roads.append([piece[0], piece[1]])
	for n in roads.size():
		var steps := PackedVector3Array()
		for i in range(1, roads[n].size()):
			var a: Vector3 = roads[n][i - 1]
			var b: Vector3 = roads[n][i]
			var many := maxi(roundi(planet.arc(a, b)), 1)
			for k in many:
				steps.append(a.slerp(b, float(k) / many))
		steps.append(roads[n][-1])
		for i in range(0, steps.size() - 5, 5):
			if country.call(steps[i]) or country.call(steps[mini(i + 5, steps.size() - 1)]):
				print("shot: way r%02d_%02d at=%s look=%s" % [n, i, spot.call(steps[i]), spot.call(steps[mini(i + 6, steps.size() - 1)])])
	for line: Array in [["t", planet.track_start, planet.track_axis], ["h", planet.high_start, planet.high_axis]]:
		for k in 36:
			var on := func(turn: float) -> Vector3: return (line[1] as Vector3).rotated(line[2], deg_to_rad(turn))
			if country.call(on.call(k * 10.0 + 6.0)):
				print("shot: way %s%02d at=%s look=%s" % [line[0], k, spot.call(on.call(k * 10.0)), spot.call(on.call(k * 10.0 + 8.0))])


func _show(space: Node, words: PackedStringArray) -> void:
	var world: Node3D = space.here
	var far := float(words[0].substr(4)) if words[0].length() > 4 else 9.0
	var here: Vector3 = space.player.global_position.normalized()
	var ahead: Vector3 = space.rig.forward(here)
	var many := words.size() - 1
	for i in many:
		var turn := deg_to_rad((i - (many - 1) * 0.5) * -minf(24.0, 66.0 / maxf(many - 1, 1)))
		var way := ahead.rotated(here, turn)
		var dir: Vector3 = (here + way * tan(far / world.planet.ground_radius)).normalized()
		var parts := words[i + 1].split("@")
		var layer := parts[1] if parts.size() > 1 else "near"
		var kind: Dictionary = Nature.KINDS.get(parts[0], {})
		var one := Nature.model(parts[0]) if layer == "one" else Nature.shape(kind["models"][0] if not kind.is_empty() else parts[0], Nature.PICKED if layer == "picked" else kind.get("colors", [{}])[0], layer if layer != "picked" else "near")
		one.transform = Transform3D(world.planet.upright_basis(dir, here).rotated(dir, 0.6 * i), world.planet.ground_point(dir))
		world.add_child(one)
		one.add_to_group("shown_plant")


func _patches(space: Node, words: PackedStringArray) -> void:
	var world: Node3D = space.here
	var planet: Node3D = world.planet
	var far := float(words[0].substr(5)) if words[0].length() > 5 else 4.0
	var here: Vector3 = space.player.global_position.normalized()
	var ahead: Vector3 = space.rig.forward(here)
	var aside: Vector3 = ahead.cross(here)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var many := words.size() - 1
	for i in many:
		var middle := Vector2((i - (many - 1) * 0.5) * 1.75, far + absf(i - (many - 1) * 0.5) * -0.25)
		for k in 9:
			var off := Vector2.from_angle(k * 2.4) * 0.62 * sqrt(k / 9.0) * rng.randf_range(0.85, 1.15)
			var words_for := {}
			var chosen: Array = Nature._choose(words[i + 1], rng, {}, words_for)
			var dir: Vector3 = planet.offset_dir(here, aside, ahead, middle + off)
			var one := Nature.shape(chosen[0], words_for.get("colors", {}))
			one.transform = Transform3D(planet.upright_basis(dir, here).rotated(dir, chosen[2]).scaled(Vector3.ONE * float(chosen[1])), planet.ground_point(dir))
			world.add_child(one)
			one.add_to_group("shown_plant")


## The trees and tufts that world.gd _sprinkle() and _carpet() made have no names.
func _hide_old(world: Node3D) -> void:
	for child in world.get_children():
		var thing := child as Node3D
		if thing != null and String(thing.name).begins_with("@") and not world._bridge_nodes.has(thing):
			thing.visible = false
	world._things.clear()
	world._cells.clear()
	world._sorted = 0


func _plant(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var plants: Planting = world.add_part(Planting.new(), "TryPlants")
	var began := [Time.get_ticks_msec()]
	var took := func(what: String) -> void:
		print("shot: %s took %d ms" % [what, Time.get_ticks_msec() - began[0]])
		began[0] = Time.get_ticks_msec()

	Nature.grove(world, plants, world.village(world.SPRUCES_AT), 15.0, {"tall_spruce": 7, "spruce": 9, "young_spruce": 7, "pine": 2, "birch": 1, "fern": 50, "blueberry": 60,
			"moss": 34, "stump": 1, "log": 0.7, "root_plate": 0.4, "boulder": 1, "toadstool": 5, "cep": 3, "grass": 14}, 3.4, rng)
	took.call("spruces")
	Nature.grove(world, plants, world.village(world.BIRCHES_AT), 12.5, {"birch": 16, "rowan": 2, "sapling": 4, "bush": 3, "fern": 14, "anemone": 60, "lily_of_the_valley": 32,
			"grass": 34, "grass_tall": 16, "stone": 1.5, "log": 0.4, "chanterelle": 2}, 3.3, rng)
	took.call("birches")
	Nature.grove(world, plants, world.village(world.MAGIC_AT), 13.5, {"magic_tree": 14, "sapling": [1, {"colors": Nature.MAGIC_GREEN}], "fern": [38, {"colors": Nature.MAGIC_GREEN}],
			"grass": 40, "toadstool": 9, "harebell": 14, "stone": 2, "hollow_log": 0.7, "root_plate": 0.6, "stump": 0.7, "moss": 8}, 4.3, rng)
	took.call("magic")
	# A wood of many kinds, in the wild.
	Nature.grove(world, plants, world.village(Vector2(14.0, 66.0)), 13.0, {"oak": 0.6, "young_oak": 3, "linden": 3, "birch": 4, "rowan": 2, "spruce": 2, "sapling": 4, "bush": 5, "juniper": 1,
			"raspberry": 3, "fern": 20, "blueberry": 18, "grass": 30, "grass_tall": 10, "boulder": 0.8, "stone": 1, "stump": 0.6, "daisy": 10, "buttercup": 8}, 3.6, rng)
	took.call("mixed wood")
	# Pines on dry ground with junipers and stones.
	Nature.grove(world, plants, world.village(Vector2(66.0, 18.0)), 11.0, {"pine": 10, "young_spruce": 1, "juniper": 5, "blueberry": 38, "boulder": 2, "stone": 3, "cairn": 0.3, "moss": 8, "grass": 12}, 3.9, rng)
	took.call("pines")
	# The meadow.
	var meadow: Vector2 = world.MEADOW_AT
	Nature.drift(world, plants, world.around(meadow, Vector2(-3.0, -3.0)), 4.5, {"poppy": 4, "cornflower": 3, "hay": 3}, rng, 3.4)
	Nature.drift(world, plants, world.around(meadow, Vector2(5.0, 2.0)), 4.5, {"daisy": 4, "buttercup": 2, "grass_tall": 3}, rng, 3.6)
	Nature.drift(world, plants, world.around(meadow, Vector2(-4.0, 6.0)), 4.0, {"lupin": 4, "grass_tall": 2}, rng, 2.4)
	Nature.drift(world, plants, world.around(meadow, Vector2(6.0, -6.0)), 3.4, {"fireweed": 4, "hay": 3}, rng, 2.6)
	took.call("drifts")
	# Waters.
	Nature.shore(world, plants, world.village(world.POND_AT), 9.5, rng)
	Nature.shore(world, plants, world.village(world.LAKE_AT), 15.0, rng)
	Nature.shore(world, plants, world.village(Vector2(37.0, -37.0)), 7.5, rng)
	Nature.shore(world, plants, world.village(Vector2(36.5, -18.0)), 9.0, rng)
	Nature.put(plants, "willow", world.around(world.POND_AT, Vector2(8.6, 3.6)), rng)
	took.call("shores")
	# Along the roads.
	for at: Vector2 in [Vector2(12.0, -20.0), Vector2(-16.0, -17.5), Vector2(8.0, -28.0), Vector2(20.0, -5.0), Vector2(20.0, 20.0), Vector2(-10.0, 25.5), Vector2(-28.0, -33.0), Vector2(36.0, -20.0)]:
		Nature.verge(world, plants, world.village(at), 10.0, rng)
	took.call("verges")
	# A lone oak, and a hedge.
	Nature.put(plants, "oak", world.village(Vector2(16.5, -13.5)), rng)
	# A little garden: a hedge, sunflowers and tulips along it, and a bed with the low flowers in front.
	Nature.hedge(world, plants, [world.village(Vector2(-41.0, 1.0)), world.village(Vector2(-41.0, -9.0)), world.village(Vector2(-30.0, -9.0))], rng)
	Nature.line(plants, "sunflower", [world.village(Vector2(-39.8, -7.7)), world.village(Vector2(-31.0, -7.7))], 0.8, rng)
	Nature.line(plants, ["tulip", "tulip", "grass"], [world.village(Vector2(-39.9, 0.5)), world.village(Vector2(-39.9, -6.6))], 0.42, rng, {"colors": Nature.ROSE_TULIP})
	Nature.bed(plants, world.village(Vector2(-35.5, -5.0)), world.village(Vector2(-35.5, 2.0)), Vector2(4.2, 1.3), ["marigold", "tulip", "tulip", "cornflower"], rng)
	Nature.line(plants, ["linden"], [world.village(Vector2(-33.0, -12.5)), world.village(Vector2(-50.0, -12.5))], 5.6, rng, {"shape": "linden_tall"})
	# And by night.
	Nature.grove(world, plants, world.night(Vector2(-6.0, -30.0)), 11.0, {"tall_spruce": 8, "spruce": 6, "young_spruce": 4, "magic_tree": 1, "fern": [20, {"colors": Nature.NIGHT_GREEN}],
			"grass": 24, "harebell": 14, "lily_of_the_valley": 8, "toadstool": 3, "boulder": 1, "log": 0.6}, 3.8, rng)
	took.call("night")
	Nature.carpet(plants, 1.5, func(dir: Vector3, chance: RandomNumberGenerator) -> String:
		var r := chance.randf()
		if r < 0.16:
			var here := Nature.patch(dir, 9.0, 1)
			return "daisy" if here > 0.62 else "clover" if here < 0.36 else "dandelion" if r < 0.03 else "grass"
		return "grass" if r < 0.55 else "grass_low")
	plants.finish()
	took.call("finish")


## How long the garden's work takes in each frame while she runs once a quarter round the planet.
func _run(world: Node3D) -> void:
	var garden: Node3D = Garden.of(world)
	var camera: Camera3D = world.get_viewport().get_camera_3d()
	var planet: Node3D = world.planet
	var slow: Array[float] = []
	var grown: Array[float] = []
	var whole := 0.0
	garden.set_process(false)
	garden._eye = Vector3.INF
	var hidden := 0
	for frame in 690:
		await world.get_tree().process_frame  # (else all of it goes to the graphics card at once, and it has to wait)
		var dir: Vector3 = world.around(world.MEADOW_AT, Vector2(-0.137 * frame, 4.0 * sin(frame * 0.01)))
		var next: Vector3 = world.around(world.MEADOW_AT, Vector2(-0.137 * (frame + 1), 4.0 * sin((frame + 1) * 0.01)))
		var eye: Vector3 = planet.ground_point(dir) + dir * 2.0
		var before := 0
		for piece in garden._pieces:
			before += piece.grown
		var kinds: int = garden._kinds.size()
		var began := Time.get_ticks_usec()
		garden._see(camera, eye, (next - dir).normalized())
		var took := (Time.get_ticks_usec() - began) / 1000.0
		whole += took
		if took > 5.0 and frame > 0:
			print("shot: frame %d took %.1f ms, %d new kinds" % [frame, took, garden._kinds.size() - kinds])
		var after := 0
		for piece in garden._pieces:
			after += piece.grown
		(grown if after > before or garden._growing else slow).append(took)
		if frame > 0:  # is all that she could see there already?
			for piece in garden._pieces:
				if piece.grown < garden._growers.size() and (piece.dir * planet.ground_radius).distance_to(eye) < 22.0:
					hidden += 1
	garden.set_process(true)
	var first: float = grown.pop_front()
	slow.sort()
	grown.sort()
	print("shot: the first look took %.1f ms; %d frames without growing at most %.2f ms (half under %.2f); %d frames that grow at most %.2f ms (half under %.2f); all together %.0f ms in 690 frames; %d times a near piece was not there yet" % [
			first, slow.size(), slow[-1], slow[slow.size() / 2], grown.size(), grown[-1], grown[grown.size() / 2], whole, hidden])


## She walks through the wood that is planted here, eight times straight on from its edge: how often do its trunks push
## the camera up to her? (A camera that jumps is hard to look at.)
func _arm(dev: Node, space: Node) -> void:
	var middle: Vector3 = space.player.global_position.normalized()
	var world: Node3D = space.here
	var ticks := 0
	var pushed := 0
	var hidden := 0
	var jumps := 0
	for walk in 8:
		var way: Vector3 = world.planet.upright_basis(middle, world.planet.plaza_dir) * Vector3.FORWARD.rotated(Vector3.UP, TAU * walk / 8.0)
		space.player.global_position = world.planet.ground_point((middle - way * 11.0 / world.planet.ground_radius).normalized())
		space.rig.look_toward(world.planet.ground_point(middle))
		await dev.get_tree().physics_frame
		Input.action_press("move_forward")
		var last := -1.0
		for tick in 300:
			await dev.get_tree().physics_frame
			var now: float = space.rig.reach() / space.rig.distance
			if tick > 20:
				ticks += 1
				pushed += int(now < 0.9)
				hidden += int(space.rig.reach() < 0.8)
				jumps += int(absf(now - last) > 0.15)
			last = now
		Input.action_release("move_forward")
	print("shot: the camera is pushed nearer %.0f %% of the time, so near that she is hidden %.1f %%, and it jumps %.1f times in ten seconds" % [
			100.0 * pushed / ticks, 100.0 * hidden / ticks, jumps / (ticks / 600.0)])


## What the parts of planting cost, in millionths of a second for each call, and what it costs to load the models.
func _speed(world: Node3D) -> void:
	var loading := Time.get_ticks_usec()
	var known := {}
	var layers := 0
	for kind: String in Nature.KINDS:
		for name: String in Nature.KINDS[kind]["models"]:
			if known.has(name):
				continue
			known[name] = true
			for layer in ["near", "far", "shade"]:
				if layer == "near" or load("res://models/%s.res" % name).has_meta(layer):
					Garden.mesh(name, {}, layer)
					layers += 1
	print("shot: loading %d models (%d looks) took %.0f ms" % [known.size(), layers, (Time.get_ticks_usec() - loading) / 1000.0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var dirs: Array[Vector3] = []
	for i in 3000:
		dirs.append(world.around(world.POND_AT, Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0))))
	var plants: Planting = world.add_part(Planting.new(), "SpeedPlants")
	var here := Nature.Frame.new(world, dirs[0], rng)
	var planet: Node3D = world.planet
	var garden: Node3D = Garden.of(world)
	var small := {"tint": Vector2(0.01, 0.01), "far": 30.0, "shadow": false, "tilt": 2.0}
	var tries := {
		"nothing": func(_d: Vector3) -> void: pass,
		"path_distance": func(d: Vector3) -> void: planet.path_distance(d),
		"bank_distance": func(d: Vector3) -> void: planet.bank_distance(d),
		"track_distance": func(d: Vector3) -> void: planet.track_distance(d),
		"height": func(d: Vector3) -> void: planet.height(d),
		"is_plantable": func(d: Vector3) -> void: world.is_plantable(d, 0.5),
		"is_open": func(d: Vector3) -> void: Nature.is_open(world, d, 0.5),
		"is_taken": func(d: Vector3) -> void: world.is_taken(d),
		"upright_basis": func(d: Vector3) -> void: planet.upright_basis(d, planet.plaza_dir),
		"frame.dir": func(d: Vector3) -> void: here.dir(Vector2(d.x, d.y)),
		"frame.much": func(d: Vector3) -> void: here.much(Vector2(d.x, d.y), 1),
		"choose": func(_d: Vector3) -> void: Nature._choose("daisy", rng, {}, {}),
		"garden.add": func(d: Vector3) -> void: garden.add("daisy", {}, Transform3D(Basis.IDENTITY, d * 60.0), Vector2.ZERO, 30.0, false),
		"garden.of": func(_d: Vector3) -> void: Garden.of(world),
		"piece_of": func(d: Vector3) -> void: garden.piece_of(d),
		"planting.put": func(d: Vector3) -> void: plants.put("daisy", d, 1.0, 0.5, small),
		"put daisy": func(d: Vector3) -> void: Nature.put(plants, "daisy", d, rng),
		"put birch": func(d: Vector3) -> void: Nature.put(plants, "birch", d, rng),
	}
	for what: String in tries:
		var try: Callable = tries[what]
		var began := Time.get_ticks_usec()
		for d in dirs:
			try.call(d)
		print("shot: %-16s %.2f" % [what, (Time.get_ticks_usec() - began) / 3000.0])
