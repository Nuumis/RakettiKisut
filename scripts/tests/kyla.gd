extends RefCounted
## The village: its square, the bell tower, the café, the doors one can knock on.
##   gd.sh test kyla --only --test=kyla
## stage(): situations for pictures: stage=kyla:tower (on the balcony), kyla:cafe, kyla:cafe_served, kyla:menu ...

func village_script() -> GDScript:
	return load("res://scripts/village.gd")


func _part(space: Node, called: String) -> Node:
	return space.find_child(called, true, false)


func stage(dev: Node, space: Node, word: String) -> void:
	var world: Node3D = space.here
	var player: Node3D = world.player
	var cafe := _part(space, "VillageCafe")
	var turn := float(word.trim_prefix("balcony").trim_prefix("bell")) if word.begins_with("b") else 0.0
	if word.begins_with("b"):
		word = "bell" if word.begins_with("bell") else "balcony"
	if word.begins_with("weigh"):  # what each part of the world costs in this view: stage=kyla:weigh
		await _weigh(dev, world, [Vector2(20, -6), Vector2(0.5, 18), Vector2(-22, 2), Vector2(-22, -4), Vector2(5, -24), Vector2(0.5, 14.5), Vector2(4, 13)][int(word.right(1))], word.trim_prefix("weigh").rstrip("0123456789"))
		return
	if word == "pour":  # beside Pisara as she waters the flowers
		for one: Node3D in world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("errand.gd")):
			if one.what == "water":
				one._place = world.village(Vector2(-7.5, 2.9))
				one._next = 2
				one._rest = 0.0
				var at: Vector3 = world.village(Vector2(-5.6, 3.4))
				player.place(at, world.village(Vector2(-7.4, 1.9)))
		return
	if word.begins_with("errand"):  # beside the cat with the basket (errand0) or with the can (errand1), NN seconds later
		var found: Array = world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("errand.gd"))
		var one: Node3D = found[int(word.substr(6, 1))]
		await dev.get_tree().create_timer(float(word.substr(7))).timeout
		var there: Vector3 = one.cat.position.normalized()
		var side: Basis = one.cat.global_basis.orthonormalized()
		world.player.place((there * 60.0 + side.x * 1.5 + side.z * 0.3).normalized(), (there * 60.0 - side.z * 1.7).normalized())
		return
	if word.begins_with("flock"):  # beside a flock (flockN)
		var flock: Object = _part(space, "VillageRoofBirds")._flocks[int(word.substr(5))]
		var bird: Node3D = flock.birds[1].body
		player.place((bird.global_position - bird.global_basis.z * 5.5).normalized(), bird.global_position.normalized())
		player.set_physics_process(false)
		player.global_position = bird.global_position - bird.global_basis.z * 2.2 - bird.global_position.normalized() * 0.9
		return
	if word == "perches":  # prints where a bird could sit on the ridges of the shops (for village/roof_birds.gd)
		for shop: String in world.shops:
			var tops := {}
			for shape: MeshInstance3D in world.shops[shop].find_children("Outside*", "MeshInstance3D", false, false) + world.shops[shop].find_children("Fine", "MeshInstance3D", false, false):
				var solid: TriangleMesh = shape.mesh.generate_triangle_mesh()
				for i in range(-9, 10):
					for k in range(-24, 25):
						var hit := solid.intersect_ray(shape.transform.affine_inverse() * Vector3(i * 0.6, 14.0, k * 0.2), Vector3.DOWN)
						if not hit.is_empty() and (hit["position"] as Vector3).y > (tops.get(i, Vector3.ZERO) as Vector3).y:
							tops[i] = shape.transform * (hit["position"] as Vector3)
			var words := []
			for i: int in tops:
				words.append("%.1f,%.2f,%.1f" % [tops[i].x, tops[i].y, tops[i].z])
			print("PERCH ", shop, "  ", "  ".join(words))
		return
	if word.begins_with("scope"):  # through the telescope; scopeNN: turned NN degrees
		var glass: Node3D = world.find_child("Village", true, false).tower.telescope
		var spot: Vector3 = glass.global_transform * Vector3(-0.75, 0.0, 0.55)
		player.place(spot.normalized(), glass.global_position.normalized())
		player.global_position = spot
		await dev.get_tree().create_timer(0.8).timeout
		if word == "scope":
			return
		glass.interact(player)
		player.rig.global_basis = player.rig.global_basis.rotated(spot.normalized(), -deg_to_rad(float(word.substr(5))))
		return
	if word == "statue":  # the golden statue where the feast leaves it
		world.add_child((load("res://scripts/treasure/feast.gd") as GDScript).statue_for(world, {}))
		return
	if word == "home":
		var house: Node3D = world.house
		player.place(house.global_transform * Vector3(-1.6, 0.0, -9.5) if world.planet.cube_edge > 0.0 else (house.transform * Vector3(-1.6, 0.0, -9.5)).normalized(), house.transform.origin.normalized())
		return
	if word.begins_with("note"):
		var notes: Array = _part(space, "VillageNotices").NOTES
		Game.page_requested.emit("res://scripts/ui_note.gd", {"notes": notes, "first": int(word.trim_prefix("note"))})
		return
	if word.begins_with("wish"):
		player.place(world.village(Vector2(0.0, 2.1)), world.village(Vector2.ZERO))
		await dev.get_tree().create_timer(0.3).timeout
		_part(space, "VillageWishes").call(["_rainbow", "_fish", "_coins"][int(word.trim_prefix("wish"))].trim_suffix("")) if word != "wish1" else _part(space, "VillageWishes")._fish(1.0)
		return
	match word:
		"balcony", "bell":
			var tower: Node3D = world.find_child("Village", true, false).tower
			var at: Transform3D = tower.global_transform * tower.balcony(turn, 2.7)
			player.place(at.origin.normalized(), (at.origin - at.basis.z * 20.0).normalized())
			player.global_position = at.origin
			if word == "bell":
				tower.ring()
		"cafe", "cafe_served", "cafe_eat", "menu":
			var seat: Node3D = cafe._tables[0]["seat"]
			player.place(world.village(cafe.TABLES[0] * 0.86), world.village(cafe.TABLES[0]))
			await dev.get_tree().create_timer(0.3).timeout
			seat.interact(player)
			await dev.get_tree().create_timer(0.8).timeout
			if word == "menu":
				cafe.open_menu(0)
			elif word != "cafe":
				cafe.order("strawberry_cake", 0)
				await dev.get_tree().create_timer(9.0).timeout
				if word == "cafe_eat":
					seat.interact(player)


func run(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var player: Node3D = world.player
	var tree := dev.get_tree()
	Game.coins = 50

	# The golden statue of the great feast has its room before the two lindens.
	var statue: Vector3 = (load("res://scripts/treasure/feast.gd") as GDScript).place_for(world)
	var off: float = world.planet.arc(statue, world.village(village_script().STATUE_AT))
	dev._check(off < 1.6, "the place of the golden statue is the one kept free for it (%.1f m from there)" % off)

	# The wind chimes over the station road ring for whoever runs under them.
	var chimes: Node3D = _part(space, "Village").get_node("Chimes")
	var under: Vector3 = chimes.global_position
	var drop: float = under.length() - (world.planet.ground_point(under.normalized()) as Vector3).length()
	dev._check(drop < 2.55 and drop > 1.9, "the chimes hang low enough to ring, and over her head (%.2f m)" % drop)

	# Up the stair of the tower on her own feet, and the bell.
	var village: Node3D = _part(space, "Village")
	var tower: Node3D = village.tower
	await _climb(dev, player, tower)
	var here: Vector3 = tower.global_transform.affine_inverse() * player.global_position
	dev._check(here.y > tower.FLOOR - 0.3, "she climbs the stair of the bell tower to the balcony (%.1f m up)" % here.y)
	dev._check(tower.reach_distance(player.global_position) < 2.4, "the bell can be rung there")
	tower.interact(player)
	await tree.create_timer(1.2).timeout
	dev._check(absf(tower._bell.rotation.x) > 0.05 or absf(tower._speed) > 0.3, "the bell swings")
	dev._check(tower.reach_distance(world.planet.ground_point(world.village(Vector2.ZERO))) == INF, "and not from the ground")

	var birds: Node3D = _part(space, "VillageRoofBirds")
	dev._check(birds.in_the_air() == 8, "the birds on the roofs take wing: %d in the air" % birds.in_the_air())
	# The telescope up there: through it she sees from above the hat, and it ends when she walks off.
	var glass: Node3D = tower.telescope
	player.global_position = glass.global_transform * Vector3(-0.72, 0.05, 0.5)
	await tree.create_timer(0.4).timeout
	dev._check(glass.reach_distance(player.global_position) < tower.reach_distance(player.global_position), "beside the telescope the button is the telescope's")
	glass.interact(player)
	await tree.create_timer(1.5).timeout
	var eye: Vector3 = player.rig.camera.global_position
	dev._check(glass.looking and eye.length() > 60.0 + 12.0, "she looks from the top of the tower (%.1f m up)" % (eye.length() - 60.0))
	Input.action_press("move_back")
	await tree.create_timer(0.5).timeout
	Input.action_release("move_back")
	await tree.create_timer(1.6).timeout
	dev._check(not glass.looking and player.rig.camera.position.length() < 0.1 and not glass._lens.visible, "she walks off and sees with her own eyes again")
	var waits := 0.0
	while birds.in_the_air() > 0 and waits < 25.0:
		await tree.create_timer(0.5).timeout
		waits += 0.5
	dev._check(birds.in_the_air() == 0, "the birds have come down on other roofs in %.0f s" % waits)

	# The café: sit down, pick, eat, get up.
	var cafe := _part(space, "VillageCafe")
	for i in 3:
		var seat: Node3D = cafe._tables[i]["seat"]
		var before: int = Game.coins
		player.place(world.village(cafe.TABLES[i] + (-cafe.TABLES[i] as Vector2).normalized() * 1.5), world.village(cafe.TABLES[i]))
		await tree.create_timer(0.3).timeout
		dev._check(seat.reach_distance(player.global_position) < 2.4, "she can sit down at table %d of the café" % i)
		seat.interact(player)
		await tree.create_timer(0.7).timeout
		dev._check(player.riding and seat.prompt() == "[E]  Tilaa jotain", "she sits and may ask for something")
		cafe.order(["cocoa", "strawberry_cake", "ice_cream"][i], i)
		var waited := 0.0
		while cafe._tables[i]["state"] != "served" and waited < 20.0:
			await tree.create_timer(0.25).timeout
			waited += 0.25
		dev._check(cafe._tables[i]["state"] == "served" and Game.coins < before, "Kuppi brings it in %.0f seconds" % waited)
		seat.interact(player)
		await tree.create_timer(5.5).timeout
		dev._check(cafe._tables[i]["state"] == "", "she has eaten it")
		seat.get_up()
		await tree.create_timer(0.8).timeout
		dev._check(not player.riding, "and is on her feet again")

	# Every door in the ring of cottages can be knocked on, and nobody lives in the way of a road.
	var doors := tree.get_nodes_in_group("interactable").filter(func(it: Node) -> bool: return it.has_method("interact") and "home" in it and "leaf" in it)
	dev._check(doors.size() == 8, "%d doors to knock on" % doors.size())
	for door: Node3D in doors:
		var step: Vector3 = door.to_global(door._step(1.0))
		player.place(step.normalized(), door.global_position.normalized())
		await tree.create_timer(0.25).timeout
		if door.reach_distance(player.global_position) > 2.0:
			dev._check(false, "she gets to the door of " + door.home["who"])
	for home: Dictionary in _part(space, "VillageCottages").HOMES:
		var dir: Vector3 = world.village(home["at"])
		dev._check(world.planet.path_distance(dir) > 2.9 and world.planet.bank_distance(dir) > 2.0 and world.planet.track_distance(dir) > 4.0,
				"the house of %s stands clear (road %.1f, water %.1f, rails %.1f)" % [home["who"], world.planet.path_distance(dir), world.planet.bank_distance(dir), world.planet.track_distance(dir)])
	var one: Node3D = doors[0]
	one.interact(player)
	await tree.create_timer(2.6).timeout
	dev._check(one._open, "the door opens and somebody comes out")
	await _lives(dev, space, tower)


## The bell and who hears it, the coin and the wish, the board, the kittens, the two on their errands, and the ways over the water.
func _lives(dev: Node, space: Node, tower: Node3D) -> void:
	var world: Node3D = space.here
	var player: Node3D = world.player
	var tree := dev.get_tree()
	var life: Node3D = _part(space, "VillageLife")
	var hud: Node = tree.root.find_child("Hud", true, false)
	for i in 4:  # what the one at the door had to say
		if Game.ui_open:
			hud._next_line()
			await tree.create_timer(0.4).timeout
	dev._check(not Game.ui_open, "the talk at the door comes to its end")
	await tree.create_timer(2.0).timeout
	player.place(world.village(Vector2(0.0, -4.6)), world.village(Vector2(0.0, 0.0)))
	await tree.create_timer(1.0).timeout
	var heard := [0]
	tower.rung.connect(func() -> void: heard[0] += 1, CONNECT_ONE_SHOT)
	tower.ring()
	var looking := {}
	for i in 30:
		await tree.create_timer(0.1).timeout
		for cat in life.cats:
			if "_look_for" in cat and cat._look_for > 0.0 and cat._look_place != Vector3.INF:
				looking[cat] = true
	dev._check(heard[0] == 1 and looking.size() >= 6, "the bell rings and %d cats look up at it" % looking.size())

	# The two on their errands get on with it, and the one with the can waters something.
	var errands := life.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("errand.gd"))
	var from := []
	for errand in errands:
		from.append(errand.cat.global_position)
	var poured := false
	var furthest := [0.0, 0.0]
	player.place(world.village(Vector2(0.0, 9.0)), world.village(Vector2(0.0, 0.0)))
	for i in 220:
		await tree.create_timer(0.1).timeout
		for k in errands.size():
			furthest[k] = maxf(furthest[k], from[k].distance_to(errands[k].cat.global_position))
			poured = poured or errands[k]._pour > 0.9
		if poured and furthest.min() > 4.0:
			break
	dev._check(errands.size() == 2 and furthest.min() > 3.0 and poured, "one carries a basket about, one waters the flowers (%.1f and %.1f m on)" % furthest)
	player.place(world.village(Vector2(0.0, 9.0)), errands[0].cat.position.normalized())
	var beside: Vector3 = (errands[0].cat.position + errands[0].cat.basis.x.normalized() * 1.2).normalized()
	player.place(beside, errands[0].cat.position.normalized())
	await tree.create_timer(0.4).timeout
	dev._check(errands[0].cat.reach_distance(player.global_position) < 2.0 and errands[0].cat.prompt().contains("Vanttu"), "it stops for her and can be talked to")

	# A coin into the fountain.
	var wishes: Node3D = _part(space, "VillageWishes")
	var coins: int = Game.coins
	var made: int = Game.extra.get("wishes", 0)
	player.place(world.village(Vector2(0.0, 2.3)), world.village(Vector2.ZERO))
	await tree.create_timer(0.3).timeout
	wishes._throw(1.0)
	await tree.create_timer(2.5).timeout
	dev._check(int(Game.extra.get("wishes", 0)) == made + 1 and Game.coins >= coins - 1, "a coin goes into the fountain and a wish is made")

	# Kittens are stroked, and she is let go again.
	var kittens: Node3D = life.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("kittens.gd"))[0]
	var near: Node3D = kittens.cats[0]
	player.place((near.global_position * 1.0 + near.global_basis.x.normalized() * 0.9).normalized(), near.global_position.normalized())
	await tree.create_timer(0.15).timeout
	if kittens.reach_distance(player.global_position) < 2.5:
		kittens.interact(player)
		await tree.create_timer(12.0).timeout
	Input.action_press("move_back")
	var was := player.global_position
	await tree.create_timer(1.0).timeout
	Input.action_release("move_back")
	if player.global_position.distance_to(was) < 0.5:  # (the fountain may be behind her)
		Input.action_press("move_forward")
		await tree.create_timer(1.0).timeout
		Input.action_release("move_forward")
	dev._check(player.global_position.distance_to(was) > 0.5, "after a kitten is stroked she can walk away")

	# Over the brook on the stones and out on the jetty: nowhere does she stick.
	var pond: Node3D = world.pond
	player.place(pond.spot(-0.95, 6.6), pond.dir)
	await tree.create_timer(0.8).timeout
	Input.action_press("move_forward")
	await tree.create_timer(1.6).timeout
	Input.action_release("move_forward")
	await tree.create_timer(0.3).timeout
	var out: float = world.planet.arc(player.global_position.normalized(), pond.dir)
	dev._check(out < pond.water_radius - 0.6, "she walks out on the jetty (%.1f m from the middle of the pond)" % out)
	dev._check(not player.swimming, "she stands on the jetty of the pond")


## She walks round and round, always toward the next step.
func _climb(dev: Node, player: Node3D, tower: Node3D) -> void:
	var tree := dev.get_tree()
	var foot: Vector3 = tower.global_transform * tower._round(tower.STAIR_FROM - 20.0, 1.95, 0.2)
	player.place(foot.normalized(), (tower.global_transform * tower._round(60.0, 1.95, 0.0)).normalized())
	await tree.create_timer(0.3).timeout
	Input.action_press("move_forward")
	var t := 0.0
	while t < 14.0:
		var here: Vector3 = tower.global_transform.affine_inverse() * player.global_position
		var turn := rad_to_deg(atan2(here.x, -here.z))
		if here.y > tower.FLOOR - 0.15:
			break
		var next: Vector3 = tower.global_transform * tower._round(turn + 25.0, 1.9, here.y)
		var up := player.global_position.normalized()
		var way := next - player.global_position
		way = (way - up * way.dot(up)).normalized()
		player.rig.global_basis = Basis.looking_at(way, up)
		await tree.physics_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	await tree.create_timer(0.2).timeout


## Prints what the picture costs without each part of the world (needs a window: gd.sh pic ... --stage=kyla:weigh).
func _weigh(dev: Node, world: Node3D, from: Vector2, inside := "") -> void:
	var tree := dev.get_tree()
	world.player.place(world.village(from), world.village(Vector2.ZERO))
	await tree.create_timer(6.0).timeout
	tree.paused = true
	var count := func() -> int:
		await tree.process_frame
		await tree.process_frame
		await RenderingServer.frame_post_draw
		return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var whole: int = await count.call()
	var suns: Array = tree.root.find_children("*", "DirectionalLight3D", true, false).filter(func(one: DirectionalLight3D) -> bool: return one.shadow_enabled)
	var shade := func(on: bool) -> void:
		for sun: DirectionalLight3D in suns:
			sun.shadow_enabled = on
	shade.call(false)
	print("WEIGH from ", from, ": the shadows of everything ", (whole - await count.call()) / 1000, "k of ", whole / 1000, "k")
	shade.call(true)
	var list := []
	var small := 0
	var parts := []
	for node in world.get_children():
		# (What the kit has put up is looked at thing by thing.)
		parts.append_array(node.get_children() if String(node.name).begins_with("@") and node.get_child_count() > 8 and node.find_child("Outside", false, false) == null else [node])
	var shops := inside == "shops"
	if inside != "" and not shops:  # stage=kyla:weighTrain5: what is in the part of that name
		parts = world.get_node(inside).get_children()
	if shops:  # stage=kyla:weighshops5: what is in the shops, part by part
		parts.clear()
		for shop: Node3D in world.shops.values():
			parts.append_array(shop.get_children().filter(func(one: Node) -> bool: return one is Node3D))
	for node in parts:
		if not node is Node3D or not node.visible or node == world.player or node is GPUParticles3D:
			continue
		var before: int = await count.call()
		node.visible = false
		var less: int = before - await count.call()
		var bare: int = 0
		if less > 1500:
			shade.call(false)
			bare = await count.call()
			node.visible = true
			bare = (await count.call()) - bare
			shade.call(true)
		node.visible = true
		if less <= 1500:
			small += less
		if less > 1500:
			var what := (String(node.name) if not shops else String(world.shops.find_key(node.get_parent())) + ": " + String(node.name))
			for it in node.find_children("*", "", true, false):
				if not String(it.name).begins_with("@"):
					what += "/" + String(it.name)
					if what.length() > 70:
						break
			var home: Vector3 = (node as Node3D).global_position
			if home.length() < 5.0 and node.get_child_count() > 0 and node.get_child(0) is Node3D:
				home = (node.get_child(0) as Node3D).global_position
			var at := Vector2.INF
			var best := INF
			for x in range(-40, 41):
				for y in range(-40, 41):
					var far: float = world.village(Vector2(x, y)).distance_to(home.normalized())
					if far < best:
						best = far
						at = Vector2(x, y)
			list.append([less, what, at, less - bare])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	world.player.visible = false
	print("WEIGH whole ", whole, ", she ", whole - await count.call(), ", small things together ", small)
	world.player.visible = true
	for node in parts:
		if node is Node3D and node != world.player and node.visible:
			node.visible = false
			node.set_meta("weighed", true)
	print("WEIGH without all of it ", await count.call())
	for node in parts:
		if node.has_meta("weighed"):
			node.visible = true
	for it: Array in list:
		print("WEIGH ", it[0] / 1000, "k (shadow ", it[3] / 1000, "k) ", it[2], " ", it[1])
	tree.paused = false
