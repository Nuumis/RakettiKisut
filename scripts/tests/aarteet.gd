extends RefCounted
## Tests and staged pictures of the treasure maps.

const PlanetMap := preload("res://scripts/planet_map.gd")
const Landmarks := preload("res://scripts/treasure/landmarks.gd")
const Maps := preload("res://scripts/treasure/maps.gd")
const Pictures := preload("res://scripts/treasure/map_pictures.gd")

const OUT := "E:/RakettiKisut/build/kehitys/kuvat/aarteet/"


func run(dev: Node, space: Node) -> void:
	var world: Node3D = space.home
	var hunt: Node3D = world.get_node("Treasure")
	var who: Node3D = space.player
	var Treasures: GDScript = load("res://scripts/treasures.gd")
	var hud: Node = dev.get_tree().root.find_child("Hud", true, false)
	hunt.places.finish()
	hunt.rng.seed = 11

	# What is in the bag of a new game, or of an old one with nonsense in it.
	Game.extra["maps"] = ["nonsense", {"at": [1.0]}, {"at": [0.0, 0.0, "x"]}, 7]
	Game.extra["treasures"] = 5
	Game.extra["digs"] = "many"
	Game.extra["captain"] = []
	dev._check(Maps.all().is_empty() and hunt.digs() == 0 and Treasures.found().size() == 0, "a broken save does no harm")
	for key: String in ["maps", "treasures", "digs", "captain"]:
		Game.extra.erase(key)
	_random_maps(dev, hunt, 300)
	await _drawn_right(dev, space, hunt)

	# From the captain to the first treasure, with the button.
	var captain: Node3D = hunt.ship.captain
	if who.riding:
		who.leave(world.village(Vector2(-44.0, -1.0)), world.village(Vector2.ZERO))
	who.place((captain.to_global(Vector3(0.0, 0.0, -1.15))).normalized(), captain.global_position.normalized())
	await dev._ticks(25)
	dev._check(captain.cat._mark.visible, "the captain waves to her: he has something for her")
	dev._press("interact")
	await dev._ticks(12)
	dev._check(hud._talk_box.visible and Maps.all().size() == 1 and Game.has("spade") and Game.has("map_case"), "he gives her a map and his spade")
	# (_press() makes no event, and the talk box waits for one: its lines are turned here.)
	for k in 24:
		if hud._talk_box.visible and not hud._talk_lines.is_empty() or Game.ui_open and hud._window == null:
			hud._next_line()
			await dev._ticks(14)
	await dev._ticks(70)
	dev._check(hud._page != null and hud._page.shown == 1, "and she sees the map at once")
	hud.close_window()
	await dev._ticks(40)
	var map: Dictionary = Maps.all()[0]
	var at := Maps.dir_of(map)
	dev._check(map["kind"] == "trail" and world.planet.arc(at, Landmarks.dir_of(world, "ship")) < 30.0, "the first one leads a little way from the ship")
	dev._check(hunt._spots.size() == 1, "there is one sign in the grass")

	# Beside the place her ears twitch, and she digs.
	var side: Vector3 = world.planet.offset_dir(at, hunt._spots.values()[0].frame.basis.x, hunt._spots.values()[0].frame.basis.z, Vector2(-0.4, 1.2))
	who.place(side, at)
	await dev._ticks(25)
	dev._check(who.girl._posture.is_valid(), "her ears twitch near it")
	await dev._ticks(100)
	var coins: int = Game.coins
	dev._press("interact")
	await dev._ticks(8)
	dev._check(hunt.digging != null and Treasures.found().size() == 1 and Maps.all().is_empty(), "she digs, and the treasure is hers from the first stroke on")
	var waited := 0
	while hunt.digging != null and hunt.digging._stage != "show" and waited < 1500:
		waited += 1
		await dev._ticks(1)
	dev._check(hunt.digging != null and hunt.digging._stage == "show", "the chest opens after %.1f seconds" % (waited / 60.0))
	await dev._ticks(130)
	dev._press("interact")
	waited = 0
	while hunt.digging != null and waited < 400:
		waited += 1
		await dev._ticks(1)
	dev._check(hunt.digging == null and Game.coins > coins and not who.riding, "she takes it with her and is on her own feet (%d coins)" % (Game.coins - coins))
	await dev._ticks(40)
	dev._check(hunt._spots.is_empty(), "the sign is gone")
	var before: Vector3 = who.global_position
	await dev._push_for("move_forward:0.7")
	dev._check(who.global_position.distance_to(before) > 1.2, "and she can walk on")

	# A wrong place, and she runs away in the middle of it.
	who.place(world.village(Vector2(-24.0, 5.0)), world.village(Vector2(-24.0, 0.0)))
	await dev._ticks(20)
	for find: String in ["worm", "boot", "potato", "mole", ""]:
		hunt._dig_there((who.global_position + who.facing * 0.7).normalized(), find)
		hunt.add_child(hunt.digging)
		waited = 0
		while hunt.digging != null and waited < 1300:
			waited += 1
			await dev._ticks(1)
		dev._check(hunt.digging == null and not who.riding, "a wrong place with \"%s\" in it is over after %.1f seconds" % [find, waited / 60.0])
	hunt._dig_there((who.global_position + who.facing * 0.7).normalized(), "worm")
	hunt.add_child(hunt.digging)
	await dev._ticks(60)
	who.leave(who.global_position.normalized(), world.village(Vector2.ZERO))
	await dev._ticks(60)
	dev._check(hunt.digging == null and not who.girl._posture.is_valid(), "whoever is taken away while she digs is free")

	# Whoever does not find the place asks the captain.
	Game.extra["maps"] = []
	hunt.give_map("trail")
	var help: Array = captain._hint()
	var missing := []
	for id: String in Landmarks.LIST:
		if Landmarks.LIST[id][5] != 0 and not captain.NEAR.has(id):
			missing.append(id)
	dev._check(help.size() == 2 and String(help[0]).ends_with("punainen rasti.") and missing.is_empty(), "the captain tells where to look: %s (no words for %s)" % [help[0], missing])

	# One more map lies at the bottom of a chest.
	Game.extra["maps"] = []
	hunt._dig_there((who.global_position + who.facing * 0.7).normalized(), "chest")
	hunt.digging.treasure = "king_cup"
	hunt.digging.coins = 3
	hunt._one_more()
	hunt.add_child(hunt.digging)
	waited = 0
	while hunt.digging != null and waited < 1500:
		waited += 1
		if hunt.digging._stage == "show" and hunt.digging._time > 1.0:
			hunt.digging.interact(who)
		await dev._ticks(1)
	waited = 0
	while hud._page == null and waited < 120:
		waited += 1
		await dev._ticks(1)
	dev._check(Maps.all().size() == 1 and hud._page != null and not hud.ceremony, "a map from the bottom of a chest unrolls at once")
	hud.close_window()
	await dev._ticks(50)

	# A map of the night side: its treasure lies there, and one can walk to it from the fire.
	var by_night := Maps.make_new(hunt.places, hunt.rng, 9, "night")
	dev._check(by_night.get("kind") == "night" and hunt.places.is_night(Maps.dir_of(by_night)) and hunt.places.is_good(Maps.dir_of(by_night), 1.2) and hunt.places.can_come(Maps.dir_of(by_night)), "there is a map of the night side")

	# A torn map: the half that lies in the grass comes first.
	Game.extra["maps"] = []
	var torn: Dictionary = {}
	for k in 12:
		torn = Maps.make_new(hunt.places, hunt.rng, 9, "torn")
		if torn.get("kind") == "torn":
			break
	dev._check(torn.get("kind") == "torn", "there is a torn map")
	Maps.add(torn)
	hunt._look_again = 0.0
	await dev._ticks(5)
	var half: Node3D = hunt._spots.values()[0]
	who.place(world.planet.offset_dir(half.dir, half.frame.basis.x, half.frame.basis.z, Vector2(0.0, 1.0)), half.dir)
	await dev._ticks(20)
	dev._press("interact")
	await dev._ticks(80)
	if not torn["whole"]:
		print("torn: scrap at %s, she %.1f m from it, uses %s, digging %s, ui %s" % [hunt.places.metres_of(world, half.dir), world.planet.arc(half.dir, who.position.normalized()), who.current_target() if who.has_method("current_target") else who.get("target"), hunt.digging, Game.ui_open])
	dev._check(torn["whole"] and hud._page != null, "she finds its other half, and sees the whole map")
	hud.close_window()
	await dev._ticks(50)
	dev._check(hunt._spots.size() == 1 and hunt._spots.values()[0].dir.is_equal_approx(Maps.dir_of(torn)), "and now the treasure lies there")

	# Five are the most; a bottle has one too.
	Game.extra["maps"] = []
	var item: String = Game.found_bottle()
	dev._check(item == "map_case" and Maps.all().size() == 1, "there is a map in a bottle")
	for k in 6:
		hunt.give_map()
	dev._check(Maps.all().size() == 5 and hunt.give_map().is_empty(), "she carries five at the most")
	coins = Game.coins
	dev._check(Game.found_bottle() == "" and Game.coins > coins, "and then there are coins in the bottle")

	# A bottle on the shore of the lake, once she has dug up something.
	Game.extra["maps"] = []
	Game.extra["digs"] = 3
	Game.extra.erase("washed")
	hunt.bottle._look = 0.0
	await dev._ticks(5)
	dev._check(hunt.bottle.visible and hunt.places.can_come(hunt.bottle.dir), "a bottle lies on the shore")
	who.place(world.planet.offset_dir(hunt.bottle.dir, hunt.bottle._rest.basis.x, hunt.bottle._rest.basis.z, Vector2(0.0, 0.9)), hunt.bottle.dir)
	await dev._ticks(20)
	dev._press("interact")
	await dev._ticks(110)
	dev._check(Maps.all().size() == 1 and hud._page != null and not hunt.bottle.is_time(), "there is a map in it, and no other bottle comes before she has dug again")
	hud.close_window()
	await dev._ticks(50)

	dev._check(PlanetMap._land_for(world.planet.MAX_PATHS).code.contains("path_a[%d]" % world.planet.MAX_PATHS) and PlanetMap._land_for(77).code.contains("path_b[77]"), "the maps have room for all the roads of the planet")

	# The next one comes down the river.
	var beach: Vector3 = hunt.bottle.dir
	Game.extra["maps"] = []
	Game.extra["digs"] = 6
	hunt.bottle._look = 0.0
	await dev._ticks(5)
	var by_river: float = world.planet.river_distance(hunt.bottle.dir)
	dev._check(hunt.bottle.visible and by_river < world.planet.river_half_width and world.planet.arc(beach, hunt.bottle.dir) > 8.0, "the next bottle comes down the river (%.1f m from its middle)" % by_river)
	who.place(world.planet.offset_dir(hunt.bottle.dir, hunt.bottle._rest.basis.x, hunt.bottle._rest.basis.z, Vector2(0.0, 1.3)), hunt.bottle.dir)
	await dev._ticks(20)
	dev._press("interact")
	await dev._ticks(110)
	dev._check(Maps.all().size() == 1 and hud._page != null, "and she can open it from the bank")
	hud.close_window()
	await dev._ticks(50)

	# The great treasure, once she has found twenty.
	Game.extra["maps"] = []
	Game.extra["digs"] = 20
	dev._check(hunt.great() == 0 and not hunt.give_great().is_empty() and hunt.great() == 1, "the captain finds the last piece of his own map")
	hunt._look_again = 0.0
	await dev._ticks(5)
	var islet: Node3D = hunt._spots.values()[0]
	dev._check(world.planet.arc(islet.dir, world.village(Landmarks.Home.ISLET_AT)) < 2.0 and hunt.places.can_come(islet.dir), "it leads to the islet, and one can come there")
	who.place(world.planet.offset_dir(islet.dir, islet.frame.basis.x, islet.frame.basis.z, Vector2(0.0, 0.8)), islet.dir)
	await dev._ticks(20)
	dev._press("interact")
	await dev._ticks(700)
	dev._press("interact")
	waited = 0
	while world.get_node_or_null("GoldenStatue") == null and waited < 900:
		waited += 1
		await dev._ticks(1)
	dev._check(world.has_node("GoldenStatue") and hunt.great() == 2 and Game.has("hat_crown"), "the crown is hers, and a golden statue stands on the square")
	await dev._ticks(720)
	dev._check(not who.riding and world.has_node("Feast"), "she can walk about at the feast")
	who.place(world.village(Vector2(-44.0, -1.0)), world.village(Vector2.ZERO))
	await dev._ticks(30)
	dev._check(not world.has_node("Feast") and world.has_node("GoldenStatue"), "it is over when she has gone, and the statue stays")

	# All forty, each once, with a present for each family.
	Game.extra["maps"] = []
	Game.extra.erase("treasures")
	var gifts := 0
	var seen := {}
	for k in 40:
		var id: String = Treasures.next(hunt.rng)
		var full: bool = Treasures.is_full(Treasures.family_of(id))
		Treasures.take(id)
		seen[id] = true
		if hunt._present(id, full) != "":
			gifts += 1
	dev._check(seen.size() == 40 and Treasures.found().size() == 40 and gifts >= 4, "forty treasures, no one twice before she has all, and %d presents" % gifts)
	await _wonders(dev, space, hunt, hud)


## The five wonders for five full families: the captain gives them one after the other, and each does what it should.
func _wonders(dev: Node, space: Node, hunt: Node3D, hud: Node) -> void:
	var world: Node3D = space.home
	var who: Node3D = space.player
	var yard: Node3D = hunt.wonders
	Game.extra["wonders"] = ["nonsense", 4]
	dev._check(yard.given().is_empty() and yard.waiting() != "" and yard.things.is_empty(), "five wonders wait for her, and nonsense in a save does no harm")
	var captain: Node3D = hunt.ship.captain
	who.place((captain.to_global(Vector3(0.0, 0.0, -1.15))).normalized(), captain.global_position.normalized())
	await dev._ticks(70)
	dev._check(captain.cat._mark.visible, "the captain waves: he has something great for her")
	var first: String = yard.waiting()
	dev._press("interact")
	await dev._ticks(12)
	for k in 24:
		if yard.giving != "":
			break
		if Game.ui_open:
			hud._next_line()
		await dev._ticks(14)
	dev._check(yard.giving == first and yard.given() == [first] and yard.things.has(first), "he gives the first of them (%s), and it is written down at once" % first)
	await dev._ticks(330)
	dev._check(yard.giving == "" and yard.things[first].scale.is_equal_approx(Vector3.ONE) and yard.waiting() != first and yard.waiting() != "", "it stands behind his ship, and the next one waits")
	for family: String in yard.ANGLES:
		if not family in yard.given():
			yard.give(family)
			await dev._ticks(5)
			yard._process(9.0)
	dev._check(yard.waiting() == "" and yard.things.size() == 5, "she has all five")
	for family: String in yard.ANGLES:
		var there: Vector3 = yard.to_global(yard.place_of(family)) - world.global_position
		dev._check(world.planet.path_distance(there.normalized()) > 1.5 and world.planet.track_distance(there.normalized()) > 1.8 and hunt.soft_ground(there.normalized()) == false, "the place of %s is free, and no treasure lies under it" % family)
	var stand := func(family: String, off: float) -> void:
		var at: Vector3 = yard.place_of(family)
		who.place((yard.to_global(at * (1.0 - off / at.length())) - world.global_position).normalized(), (yard.to_global(at) - world.global_position).normalized())

	stand.call("sea", 0.8)
	await dev._ticks(20)
	dev._press("interact")
	await dev._ticks(75)
	var bell: Node3D = yard.things["sea"]
	dev._check(bell.rung == 1 and absf(bell._angle) + absf(bell._going) > 0.05, "she rings the ship's bell")
	await dev._ticks(60)
	dev._check(not who.riding and not bell.busy, "and she is on her own feet again")

	stand.call("toys", 0.9)
	await dev._ticks(20)
	dev._press("interact")
	await dev._ticks(150)
	var horse: Node3D = yard.things["toys"]
	dev._check(who.riding and horse.busy and horse._phase == horse.RIDE, "she rides Kopo")
	var swung := 0.0
	for k in 5:
		dev._press("interact")
		for q in 12:
			swung = maxf(swung, absf(horse.tilt))
			await dev._ticks(4)
	dev._check(swung > 0.16, "and rocks deeper with each press (%.2f)" % swung)
	dev._press("jump")
	await dev._ticks(70)
	dev._check(not who.riding and not horse.busy, "she jumps off")

	stand.call("king", 1.1)
	await dev._ticks(20)
	dev._press("interact")
	await dev._ticks(110)
	var throne: Node3D = yard.things["king"]
	dev._check(who.riding and throne._out > 0.98, "she sits on the throne, and the carpet lies before her")
	dev._press("interact")
	await dev._ticks(90)
	dev._check(not who.riding and throne._out < 0.02, "it rolls up when she goes")

	stand.call("forest", 1.2)
	await dev._ticks(20)
	dev._press("interact")
	await dev._ticks(40)
	var lamp: Node3D = yard.things["forest"]
	dev._check(lamp.dancing > 0.0 and lamp._flowers.size() > 8, "the fairy lantern wakes, and flowers come up")

	stand.call("space", 1.2)
	await dev._ticks(20)
	dev._press("interact")
	await dev._ticks(60)
	var jar: Node3D = yard.things["space"]
	dev._check(jar._since > 0.0 and jar._star.position.y > 1.0, "the star flies out of its jar")
	# In the middle of it she is somewhere else.
	who.place(world.village(Vector2(0.0, 5.0)), world.village(Vector2.ZERO))
	jar._exit_tree()
	await dev._ticks(420)
	dev._check(not who.rig._shot.is_valid(), "the camera is hers again")
	Game.extra.erase("wonders")


## So many maps as she would get them: each place can be walked to and dug, is on the sheet, and has
## something near it by which it can be found.
func _random_maps(dev: Node, hunt: Node3D, count: int) -> void:
	var world: Node3D = hunt.world
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var bad := []
	var kinds := {}
	var started := Time.get_ticks_msec()
	var sheet := Rect2(Vector2.ZERO, Maps.SHEET).grow(-58.0)
	for k in count:
		Game.extra["maps"] = []
		var map := Maps.make_new(hunt.places, rng, 0 if k < 20 else rng.randi_range(1, 30))
		if map.is_empty():
			bad.append("no place for map %d" % k)
			continue
		var kind: String = map["kind"]
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		var at := Maps.dir_of(map)
		var said := "%d %s at %s near %s" % [k, kind, hunt.places.metres_of(world, at), map["mark"]]
		if not hunt.places.is_good(at, 1.2) or not hunt.soft_ground(at):
			bad.append(said + ": no ground to dig in")
		if not hunt.places.can_come(at):
			bad.append(said + ": no way there")
		var how := Maps.drawing(hunt.places, map, 1.0)
		if kind in ["trail", "marks", "torn"]:
			if not sheet.has_point(Maps._place_on(world, how, at)):
				bad.append(said + ": the cross is not on the sheet")
			var marks := Maps.marks_on(world, how).size()
			if marks < (1 if kind == "trail" else 2):
				bad.append(said + ": only %d landmarks to find it by" % marks)
		if kind == "steps":
			var from := Landmarks.dir_of(world, map["steps"][0])
			var far: float = world.planet.arc(from, at) - float(Landmarks.LIST[map["steps"][0]][4])
			if absf(far - float(map["steps"][2]) * Maps.STEP) > 0.1:
				bad.append(said + ": the steps are wrong")
		if kind == "views":
			var last: Array = how["frames"][2]
			var small: SubViewport = PlanetMap.make(world, last[1])
			var spot: Vector2 = small.place(at)
			small.free()
			if not Rect2(Vector2.ZERO, last[0].size).grow(-24.0).has_point(spot):
				bad.append(said + ": the cross is not on the last picture %s" % spot)
	dev._check(bad.is_empty(), "%d random maps can be read, walked to and dug (%s, %d ms) %s" % [count, kinds, Time.get_ticks_msec() - started, "\n        ".join(bad.slice(0, 8))])
	Game.extra["maps"] = []


## The red cross is where the treasure is: looked at in the picture itself.
func _drawn_right(dev: Node, space: Node, hunt: Node3D) -> void:
	var lost := []
	for id: String in Landmarks.LIST:
		var by_table: Vector3 = space.home.night(Landmarks.LIST[id][1] + Landmarks.LIST[id][2]) if id.begins_with("night_") else space.home.around(Landmarks.LIST[id][1], Landmarks.LIST[id][2])
		if space.home.planet.arc(Landmarks.dir_of(space.home, id), by_table) > 16.0 or not Landmarks.maybe(space.home, id):
			lost.append(id)
	dev._check(lost.is_empty(), "every landmark of the maps stands where its place is %s" % [lost])
	if DisplayServer.get_name() == "headless":
		return  # (Nothing is drawn there: stage=aarteet:oikein makes these checks where there are pictures.)
	for kind: String in ["trail", "marks", "torn"]:
		var map := {}
		for k in 12:
			map = Maps.make_new(hunt.places, hunt.rng, 9, kind)
			if map.get("kind") == kind:
				break
		if kind == "torn":
			map["whole"] = true
		var sheet := PlanetMap.make(space.home, Maps.drawing(hunt.places, map, 1.0))
		dev.get_tree().root.add_child(sheet)
		await sheet.drawn
		var picture: Image = sheet.get_texture().get_image()
		var spot: Vector2 = sheet.place(Maps.dir_of(map))
		var red := 0
		for x in range(-3, 4):
			for y in range(-3, 4):
				var dot := picture.get_pixel(clampi(int(spot.x) + x, 0, picture.get_width() - 1), clampi(int(spot.y) + y, 0, picture.get_height() - 1))
				if dot.r > 0.4 and dot.g < dot.r * 0.6:
					red += 1
		var back: float = space.home.planet.arc(sheet.dir_at(spot), Maps.dir_of(map))
		sheet.queue_free()
		dev._check(red > 25 and back < 0.05, "on a map of the kind \"%s\" the red cross is where the treasure is" % kind)


func stage(dev: Node, space: Node, word: String) -> void:
	var parts := word.split(":")
	match parts[0]:
		"kuvat":
			await _sheet(dev, 22.0, 1.5, "piirrokset", 0.0)
		"pienet":
			await _sheet(dev, 6.0, 1.0, "piirrokset_pienet", 0.0)
		"vanhat":
			await _sheet(dev, 14.0, 1.5, "piirrokset_vanhat", 0.35)
		"kartta":
			await _map(dev, space, PlanetMap.whole(Vector2(1200.0, 690.0), 1.5), "kartta")
		"ihme":
			# He gives her one: ihme:sea:SECONDS
			var yard: Node3D = space.here.get_node("Treasure").wonders
			Game.extra["wonders"] = []
			space.player.place((yard.to_global(Vector3(-0.6, 0.0, -1.6)) - space.here.global_position).normalized(), (yard.to_global(yard.place_of(parts[1])) - space.here.global_position).normalized())
			await dev.get_tree().create_timer(0.8).timeout
			yard.give(parts[1])
			await dev.get_tree().create_timer(float(parts[2]) if parts.size() > 2 else 3.0).timeout
		"ihmeet":
			# All five stand there: ihmeet:METRES:TURN (0: from the ship's side), or ihmeet:FAMILY:METRES beside one of them; ihmeet:0 only the stones
			var yard: Node3D = space.here.get_node("Treasure").wonders
			var planet: Node3D = space.here.planet
			for family: String in yard.ANGLES:
				if not yard.things.has(family) and parts[1] != "0":
					yard._put(family)
				var at: Vector3 = (yard.to_global(yard.place_of(family)) - space.here.global_position).normalized()
				print("ihmeet %s road %.1f water %.1f rails %.1f high %.1f trees %s" % [family, planet.path_distance(at), planet.bank_distance(at), planet.track_distance(at), planet.high_distance(at), space.here.is_taken(at)])
			var to := Vector3.ZERO
			var from := Vector3(0.0, 0.0, -6.5)
			if yard.ANGLES.has(parts[1]):
				to = yard.place_of(parts[1])
				from = to * (1.0 - (float(parts[2]) if parts.size() > 2 else 1.3) / to.length())
			else:
				from = Vector3(0.0, 0.0, -maxf(float(parts[1]), 6.0)).rotated(Vector3.UP, deg_to_rad(float(parts[2]) if parts.size() > 2 else 0.0))
			space.player.place((yard.to_global(from) - space.here.global_position).normalized(), (yard.to_global(to) - space.here.global_position).normalized())
		"maamerkki":
			# A landmark as it stands in the world, to compare with its drawing: maamerkki:ID:METRES:TURN
			var mark: Vector3 = Landmarks.dir_of(space.here, parts[1])
			var frame: Basis = space.here.planet.upright_basis(mark, space.here.village(Vector2.ZERO) if not parts[1].begins_with("night") else space.here.night(Vector2.ZERO))
			var turn := deg_to_rad(float(parts[3])) if parts.size() > 3 else 0.0
			var far := float(parts[2]) if parts.size() > 2 else 10.0
			print("maamerkki ", parts[1], " sure ", Landmarks.sure(space.here, parts[1]))
			space.player.place(space.here.planet.offset_dir(mark, frame.x, -frame.z, Vector2(sin(turn), cos(turn)) * far), mark)
		"kaiva":
			# kaiva:WHAT:from where one looks (side, front, own):seconds to wait first
			await _staged_dig(dev, space, parts[1], parts[2] if parts.size() > 2 else "side", float(parts[3]) if parts.size() > 3 else 0.0)
		"kaappi":
			# The cabinet with so many treasures: kaappi:24
			var rng := RandomNumberGenerator.new()
			rng.seed = 8
			var finds: GDScript = load("res://scripts/treasures.gd")
			Game.extra.erase("treasures")
			for k in int(parts[1]):
				finds.take(finds.next(rng))
			Game.page_requested.emit("res://scripts/ui_map.gd", {"finds": ""})
			await dev.get_tree().create_timer(1.5).timeout
		"sivu":
			# The page with her newest map: sivu:views:SEED
			var its: Node3D = space.here.get_node("Treasure")
			its.places.finish()
			its.rng.seed = int(parts[2])
			Game.extra["maps"] = []
			Game.extra["digs"] = 9
			its.give_map(parts[1])
			its.look_at_maps()
			await dev.get_tree().create_timer(1.6).timeout
		"matka":
			# She walks with the map of sivu:KIND:SEED: matka:KIND:SEED:PART, where PART is how much of the way is behind her.
			var on: Node3D = space.here.get_node("Treasure")
			on.places.finish()
			on.rng.seed = int(parts[2])
			Game.extra["maps"] = []
			Game.extra["digs"] = 9
			var hers: Dictionary = on.give_map(parts[1])
			on._keep_spots()
			while on._spots.is_empty() or not on._spots.has(int(hers["number"])):
				on._look_again = 0.0
				await dev.get_tree().process_frame
			var goal: Vector3 = on._spots[int(hers["number"])].dir
			var way: Array = on.places.way(space.here.village(Vector2(0.0, 4.0)), goal)
			var step := clampi(int(float(parts[3]) * way.size()), 0, way.size() - 2)
			var part := float(parts[3])
			var stands: Vector3 = way[step]
			if part >= 1.0:
				stands = space.here.planet.offset_dir(goal, (way[way.size() - 3] as Vector3 - goal).normalized(), goal.cross(way[way.size() - 3] as Vector3 - goal).normalized(), Vector2(3.4 * part, 0.0))
			var ahead_: Vector3 = goal if part >= 0.85 else way[mini(step + 14, way.size() - 1)]
			space.player.place(stands, ahead_)
			# (A little past it, so that she does not stand before what one wants to see.)
			var past := (ahead_ - stands).rotated(stands, 0.0 if part < 1.0 else 0.34 / part)
			space.player.rig.look_toward(space.here.global_position + space.here.planet.ground_point((stands + past).normalized()))
			if parts.size() > 4:
				# matka:KIND:SEED:PART:near = from near by, at the sign and the sparks
				await dev._ticks(30)
				var where: Transform3D = on._spots[int(hers["number"])].frame
				space.player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), where * Vector3(-0.5, 0.95, 2.3)).looking_at(where * Vector3(0.3, 0.35, 0.0), where.basis.y), 0.1)
				await dev._ticks(60)
			print("matka ", parts[1], " ", parts[2], " mark ", hers["mark"], " sign ", hers["sign"], " metres left ", snappedf(on.places.length_of(way.slice(step)), 0.1))
			await dev._ticks(30)
			var sees: Camera3D = space.player.get_viewport().get_camera_3d()
			var sign_: Node3D = on._spots[int(hers["number"])].get_child(0)
			print("  its sign: ", sees.unproject_position(sign_.global_position), " of ", space.player.get_viewport().get_visible_rect().size, " seen ", sign_.is_visible_in_tree(), " size ", sign_.global_basis.get_scale(), " metres ", snappedf(sees.global_position.distance_to(sign_.global_position), 0.1))
		"laiva":
			# On board: laiva:deck, laiva:nest, laiva:glass, laiva:climb, laiva:cabin
			var ship: Node3D = space.here.get_node("Treasure").ship
			var spots := {"deck": Vector3(0.0, 1.35, 1.2), "nest": Vector3(-0.75, 4.95, -0.35), "glass": Vector3(0.45, 4.95, -0.75), "climb": Vector3(0.0, 1.35, 2.35), "cabin": Vector3(0.5, 1.35, 1.6), "gate": Vector3(3.6, 0.4, -0.8)}
			var ahead := {"deck": Vector3(0.0, 1.35, -3.0), "nest": Vector3(3.0, 4.95, 0.0), "glass": Vector3(0.3, 4.95, -3.0), "climb": Vector3(0.0, 1.35, -1.0), "cabin": Vector3(0.6, 1.35, 3.0), "gate": Vector3(0.0, 0.4, -0.8)}
			var who: Node3D = space.player
			who.global_position = ship.ship.to_global(spots[parts[1]])
			who.face_toward(ship.ship.to_global(ahead[parts[1]]).normalized())
			who.reset_physics_interpolation()
			for k in 30:
				await dev.get_tree().physics_frame
			who.rig.reset() if who.rig.has_method("reset") else null
			if parts.size() > 2:
				dev._press("interact")
				await dev.get_tree().create_timer(float(parts[2])).timeout
		"juhla":
			# The feast, from the moment she has the crown: juhla:SECONDS
			var it: Node3D = space.here.get_node("Treasure")
			Game.add("hat_crown")
			it.Feast.begin(space.here, it)
			if parts.size() > 1:
				await dev.get_tree().create_timer(float(parts[1])).timeout
		"pullo":
			Game.extra["digs"] = 3
			if parts.size() > 1 and parts[1] == "joki":
				Game.extra["washed"] = 0
				Game.extra["bottles"] = 1
			var shore: Node3D = space.here.get_node("Treasure").bottle
			shore.hunt.places.finish()
			while not shore.visible:
				shore._look = 0.0
				await dev.get_tree().process_frame
			space.player.place(space.here.planet.offset_dir(shore.dir, shore._rest.basis.x, shore._rest.basis.z, Vector2(-1.1, 1.0)), shore.dir)
			space.player.rig.look_toward(shore.to_global(Vector3(0.3, 0.0, 0.0)))
			await dev._ticks(30)
			space.player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), shore.to_global(Vector3(0.35, 0.62, 1.05))).looking_at(shore.to_global(Vector3(0.0, 0.05, 0.0)), shore.global_basis.y), 0.1)
			await dev._ticks(20)
		"suuri":
			Game.extra["maps"] = []
			space.here.get_node("Treasure").give_great()
			space.here.get_node("Treasure").look_at_maps()
			await dev.get_tree().create_timer(1.6).timeout
		"hylly":
			# The treasures in their cases at home: hylly:TURN
			for id: String in load("res://scripts/treasures.gd").ids().slice(0, 30):
				Game.extra.get_or_add("treasures", {})[id] = 1
			await load("res://scripts/tests/koti.gd").new().stage(dev, space, "at/kokoelmahuone/-9.3/-3.0/%s" % parts[1])
		"yo":
			# On the night side by a treasure: yo:SEED:METRES
			var dark: Node3D = space.here.get_node("Treasure")
			dark.places.finish()
			dark.rng.seed = int(parts[1])
			Game.extra["maps"] = []
			Game.extra["digs"] = 9
			Game.add("spade")
			var blue: Dictionary = dark.give_map("night")
			print("night map: ", blue)
			while not dark._spots.has(int(blue["number"])):
				dark._look_again = 0.0
				await dev.get_tree().process_frame
			var lies: Vector3 = dark._spots[int(blue["number"])].dir
			var fire: Vector3 = space.here.night(Vector2.ZERO)
			var away := (fire - lies).slide(lies).normalized()
			space.player.place(space.here.planet.offset_dir(lies, away, lies.cross(away).normalized(), Vector2(float(parts[2]), 0.0)), lies)
			space.player.rig.look_toward(space.here.global_position + space.here.planet.ground_point(lies))
			await dev._ticks(40)
		"saari":
			# The great treasure on the islet: saari:METRES (she stands that far from it), saari:METRES:SECONDS (and digs)
			var great: Node3D = space.here.get_node("Treasure")
			great.places.finish()
			Game.extra["maps"] = []
			Game.extra["digs"] = 20
			var last: Dictionary = great.give_great()
			Game.add("spade")
			while not great._spots.has(int(last["number"])):
				great._look_again = 0.0
				await dev.get_tree().process_frame
			var here_: Vector3 = great._spots[int(last["number"])].dir
			var shore_: Vector3 = space.here.village(load("res://scripts/home_planet.gd").BEACH_AT)
			var out_ := (shore_ - here_).normalized()
			space.player.place(space.here.planet.offset_dir(here_, out_, here_.cross(out_).normalized(), Vector2(float(parts[1]), 0.5)), here_)
			space.player.rig.look_toward(space.here.global_position + space.here.planet.ground_point(here_))
			await dev._ticks(40)
			if parts.size() > 2:
				great.dig_up(great._spots[int(last["number"])])
				await dev.get_tree().create_timer(float(parts[2])).timeout
		"oikein":
			space.here.get_node("Treasure").places.finish()
			await _drawn_right(dev, space, space.here.get_node("Treasure"))
		"paikat":
			_speed(space)
		"arvo":
			# Some random maps of one kind: arvo:trail:4
			var hunt: Node3D = space.here.get_node("Treasure")
			var rng := RandomNumberGenerator.new()
			rng.seed = int(parts[3]) if parts.size() > 3 else 5
			hunt.places.finish()
			for k in int(parts[2]):
				var map := Maps.make_new(hunt.places, rng, 5, parts[1])
				if parts.size() > 4:
					map["whole"] = true
				var started := Time.get_ticks_msec()
				var how := Maps.drawing(hunt.places, map, 1.0)
				print("map %s at %s near %s: worked out in %d ms" % [parts[1], map.get("at"), map.get("mark"), Time.get_ticks_msec() - started])
				await _map(dev, space, how, "%s_%d" % [parts[1], k])
		"vanha":
			var world: Node3D = space.here
			await _map(dev, space, {"size": Vector2(940.0, 640.0), "fine": 1.5, "centre": world.village(Vector2(-20.0, -14.0)), "metre": 11.0, "old": 1.0, "ways": true, "woods": true,
					"show": "all", "grow": 1.05, "ring": Vector2(180.0, 140.0), "cross": world.village(Vector2(-41.0, -8.0)), "sign": "sign_flowers", "number": 3,
					"trail": [world.village(Vector2(0.0, 0.0)), world.village(Vector2(-11.0, -4.4)), world.village(Vector2(-17.5, -5.2)), world.village(Vector2(-30.0, -9.0)), world.village(Vector2(-40.0, -8.5))]}, "vanha")


## She digs up a treasure (its id) or something else, in the open near the playground.
func _staged_dig(dev: Node, space: Node, what: String, from: String, wait: float) -> void:
	var hunt: Node3D = space.here.get_node("Treasure")
	var world: Node3D = space.here
	hunt.places.finish()
	var place: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	Game.extra["maps"] = []
	for near: Vector2 in [Vector2(-45.0, 4.0), Vector2(-20.0, 6.0)]:
		place = hunt.places.pick(rng, {"near": world.village(near), "from": 0.0, "to": 7.0})
		if not place.is_empty():
			break
	var at: Vector3 = place["at"]
	var south := world.village(Vector2(-45.0, 30.0)) as Vector3
	var player: Node3D = space.player
	player.place(world.planet.offset_dir(at, Vector3.RIGHT, (world.village(Vector2(-20.0, 60.0)) - at).slide(at).normalized(), Vector2(0.0, 1.3)), at)
	for k in 3:
		await dev.get_tree().physics_frame
	var is_treasure := what.contains("_")
	hunt._dig_there(at, "chest" if is_treasure else what)
	var dig: Node3D = hunt.digging
	if is_treasure:
		dig.treasure = what
		dig.coins = 12
		dig.chest_colors = hunt.CHESTS[load("res://scripts/treasures.gd").family_of(what)]
		load("res://scripts/treasures.gd").take(what)
		if from == "gift":
			dig.gift = "boots_red" if load("res://scripts/items.gd").ITEMS.has("boots_red") else "bow"
	elif what == "mole":
		dig.point_at = world.village(Vector2(-60.0, 0.0))
	if from == "map":
		hunt._one_more()
	hunt.add_child(dig)
	if from in ["side", "front", "map"]:
		var eye := Vector3(1.7, 0.75, 0.30) if from != "front" else Vector3(0.9, 0.9, -1.3)
		player.rig.show_from(func() -> Transform3D:
			return Transform3D(Basis(), dig.global_transform * eye).looking_at(dig.global_transform * Vector3(0.0, 0.36, 0.25), dig.global_basis.y), 0.1)
	if wait > 0.0:
		await dev.get_tree().create_timer(wait).timeout


## How long the ground takes to look through, and which landmarks there are.
func _speed(space: Node) -> void:
	var hunt: Node3D = space.here.get_node("Treasure")
	var started := Time.get_ticks_msec()
	var fresh: RefCounted = load("res://scripts/treasure/places.gd").new(space.here)
	fresh.finish()
	print("the net of the ground: %d ms" % (Time.get_ticks_msec() - started))
	started = Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 20:
		fresh.pick(rng)
	print("20 places: %d ms" % (Time.get_ticks_msec() - started))
	var here := []
	var not_here := []
	for id: String in Landmarks.LIST:
		(here if Landmarks.sure(space.here, id) else not_here).append(id)
	print("landmarks: ", here, "  not there yet: ", not_here)
	print(hunt.places.ready)


## One map as a picture of its own.
func _map(dev: Node, space: Node, how: Dictionary, file: String) -> void:
	how["tell"] = true
	var map := PlanetMap.make(space.here, how)
	dev.get_tree().root.add_child(map)
	await map.drawn
	map.get_texture().get_image().save_png(OUT + file + ".png")
	map.queue_free()


## All the little drawings on one sheet.
func _sheet(dev: Node, size: float, fine: float, file: String, fade: float) -> void:
	var names := []
	for method in (load("res://scripts/treasure/map_pictures.gd") as GDScript).get_script_method_list():
		var called: String = method["name"]
		if called.begins_with("_") and method["args"].size() == 2 and method["args"][1]["type"] == TYPE_INT and not called in ["_init"]:
			names.append(called.substr(1))
	var cell := Vector2(size * 11.5, size * 12.0)
	var across := int(1900.0 / cell.x)
	var many := {"spruce": 4, "tree": 4, "birch": 3, "pine": 3, "magic": 4, "mushroom": 2, "planet": 4, "hill": 2, "sign_twigs": 1}
	var list := []
	for called: String in names:
		for k in int(many.get(called, 1)):
			list.append([called, k])
	var view := SubViewport.new()
	view.size = Vector2i(int(across * cell.x), int(ceili(float(list.size()) / across) * cell.y))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var paper := Drawn.new()
	paper.list = list
	paper.cell = cell
	paper.across = across
	paper.size_of_metre = size
	paper.fine = fine
	paper.fade = fade
	paper.custom_minimum_size = Vector2(view.size)
	view.add_child(paper)
	dev.get_tree().root.add_child(view)
	for k in 3:
		await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(OUT + file + ".png")
	view.queue_free()


class Drawn extends Control:
	var list := []
	var cell := Vector2.ONE
	var across := 1
	var size_of_metre := 10.0
	var fine := 1.0
	var fade := 0.0

	func _draw() -> void:
		var started := Time.get_ticks_usec()
		draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), Color("e0d3a4") if fade > 0.0 else Color("cfe0b0"))
		RenderingServer.canvas_item_set_default_texture_repeat(get_canvas_item(), RenderingServer.CANVAS_ITEM_TEXTURE_REPEAT_ENABLED)
		for i in list.size():
			var corner := Vector2(i % across, i / across) * cell
			var large := size_of_metre
			if list[i][0] in ["compass", "cross", "moon", "star", "planet", "paw", "sign_twigs", "sign_flowers", "sign_stones"]:
				large *= 4.0
			var pen: RefCounted = Pictures.of(list[i][0], large, list[i][1], fine, fade)
			var box: Rect2 = pen.bounds()
			pen.stamp(get_canvas_item(), corner + Vector2(cell.x * 0.5 - box.get_center().x, cell.y - 12.0 * fine - box.end.y))
			draw_string(ThemeDB.fallback_font, corner + Vector2(4.0, 14.0), "%s %d" % list[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.0, 0.0, 0.0, 0.5))
		print("%d drawings in %d ms" % [list.size(), (Time.get_ticks_usec() - started) / 1000])
