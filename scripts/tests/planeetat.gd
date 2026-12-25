extends RefCounted
## Tests of what there is to do on the other planets (scripts/far/): digging, and the small places.
## --test=planeetat; with --only-planets=6,7 only those, with --only-places not the digging.
##
## For pictures: stage=planeetat:dig,6 begins to dig up a place on Mars, stage=planeetat:place,6,1 stands before the
## second of the small places there (with a word more its plaything is used first: place,6,1,play).

const Finds := preload("res://scripts/far/far_finds.gd")
const Seat := preload("res://scripts/props/rest.gd")


func run(dev: Node, space: Node) -> void:
	var list := range(2, 14)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only-planets="):
			list = Array(arg.trim_prefix("--only-planets=").split(",")).map(func(one: String) -> int: return int(one))
	for number: int in list:
		await _go_to(dev, space, number)
		if not "--only-places" in OS.get_cmdline_user_args():
			await _digs(dev, space, number)
		await _places(dev, space, number)


func _go_to(dev: Node, space: Node, number: int) -> void:
	var land: Node3D = space.lands[number - 1]
	var player: Node3D = space.player
	if player.riding:
		player.leave(player.global_position.normalized(), land.planet.plaza_dir)
	space._change_planet(land)
	player.place(land.rocket_home(), land.village(Vector2(0.0, -8.0)))
	await dev._ticks(30)


func _digs(dev: Node, space: Node, number: int) -> void:
	var land: Node3D = space.lands[number - 1]
	var player: Node3D = space.player
	var digs: Node3D = land.get_node_or_null("Digs")
	var it := "planet %d: " % number
	dev._check(digs != null and digs.number == number, it + "there are things in the ground")
	if digs == null:
		return
	# Nonsense in the saved game does no harm.
	Game.extra["far_digs"] = [5, {str(number): {"day": 3}}, {str(number): {"day": Time.get_date_string_from_system(), "at": [["x", 1, 2], 7], "dug": [0]}}, "no"][number % 4]
	Game.owned.erase("spade")
	var began := Time.get_ticks_msec()
	for k in 900:
		if digs._spots.size() == 4:
			break
		await dev._ticks(1)
	dev._check(digs._spots.size() == 4, it + "four places with a sign (%d, after %d looks and %d ms)" % [digs._spots.size(), digs._tried, Time.get_ticks_msec() - began])
	if digs._spots.is_empty():
		return
	var far: Array = digs._spots.values().map(func(spot: Node3D) -> int: return roundi(land.planet.arc(spot.dir, land.rocket_home())))
	print("      metres from the rocket: ", far, "  where: ", digs._spots.values().map(func(spot: Node3D) -> Vector2: return metres(land, spot.dir)))
	for spot: Node3D in digs._spots.values():
		if not digs.soft_ground(spot.dir) or land.planet.is_water(spot.dir):
			dev._check(false, it + "a place on bad ground")
	# Without the spade there is no button.
	var spot: Node3D = digs._spots.values()[0]
	var k: int = spot.map["number"]
	player.place(beside(land, spot.dir, 1.4), spot.dir)
	await dev._ticks(20)
	dev._check(spot.reach_distance(player.global_position) == INF, it + "no button without the spade")
	Game.add("spade")
	await dev._ticks(4)
	dev._check(spot.reach_distance(player.global_position) < 3.0, it + "[E]  Kaiva with the spade")
	var id := Finds.on_planet(number)
	var coins: int = Game.coins
	var many: int = Game.count(id)
	dev._press("interact")
	await dev._ticks(20)
	dev._check(digs.digging != null, it + "she digs")
	if digs.digging == null:
		return
	var tilt: float = digs.digging.global_basis.y.normalized().dot(land.planet.up_at(player.global_position))
	dev._check(tilt > 0.97, it + "the hole lies flat (%.3f)" % tilt)
	for n in 900:
		if digs.digging == null or digs.digging._stage == "show" and digs.digging._time > 1.6:
			break
		await dev._ticks(1)
	dev._check(digs.digging != null and digs.digging._card != null, it + "the card shows what it is")
	dev._press("interact")
	for n in 400:
		if digs.digging == null:
			break
		await dev._ticks(1)
	await dev._ticks(30)
	dev._check(digs.digging == null and not player.riding and Game.count(id) == many + 1 and Game.coins >= coins + 4 and Game.coins <= coins + 9,
			it + "%s and %d coins" % [Finds.ITEMS[id]["name"], Game.coins - coins])
	digs._look_again = 0.0
	await dev._ticks(10)
	dev._check(not digs._spots.has(k) and digs._spots.size() == 3, it + "it stays empty today")
	# Somewhere else there is something funny.
	var other := Vector3.ZERO
	for n in 400:
		other = beside(land, land.rocket_home(), 3.0 + n * 0.03, n * 2.4)
		if digs.soft_ground(other) and digs.nearest()[1] > 0.0 and digs._spots.values().all(func(one: Node3D) -> bool: return land.planet.arc(one.dir, other) > 4.0):
			break
	digs._last_wrong = "boot"
	player.place(beside(land, other, 0.7), other)
	await dev._ticks(20)
	get_tree_of(dev).call_group("treasure_spade", "call_here")
	await dev._ticks(5)
	dev._check(digs.digging != null and digs.digging.find != "chest", it + "a hole anywhere: %s" % ("nothing" if digs.digging == null else digs.digging.find))
	for n in 700:
		if digs.digging == null:
			break
		await dev._ticks(1)
	dev._check(digs.digging == null and not player.riding, it + "and she stands on her feet again")


# ------------------------------------------------------------ the small places

func _places(dev: Node, space: Node, number: int) -> void:
	var land: Node3D = space.lands[number - 1]
	var player: Node3D = space.player
	var it := "planet %d: " % number
	var places: Node3D = land.get_node_or_null("Places")
	dev._check(places != null and places.all.size() >= 2, it + "there are small places (%d)" % (0 if places == null else places.all.size()))
	if places == null:
		return
	await _go_to(dev, space, number)
	var home: Vector3 = land.rocket_home()
	var nearest: Node3D = places.all[0]
	var where := []
	for here: Node3D in places.all:
		var far: float = land.planet.arc(here.middle, home)
		where.append([metres(land, here.middle), roundi(far), here.cats.size()])
		if far < here.size + 3.5 or land.planet.is_water(here.middle) or here._awake != (far < places.SEEN):
			dev._check(false, it + "a place too near the rocket, in the water or awake far away: %s" % [where[-1]])
		for cat: Node3D in here.cats:
			if cat.global_position.distance_to(land.global_position + here.point(Vector2.ZERO)) > here.size + 0.5:
				dev._check(false, it + "a cat is not in its place: %s" % cat.cat_name)
		if far < land.planet.arc(nearest.middle, home):
			nearest = here
	print("      where, metres from the rocket, cats: ", where)
	var stands: float = await _walk(space, land, nearest.at(Vector2(0.0, -nearest.size * 0.75)))
	dev._check(stands < 1.2, it + "she walks to the nearest one (%.1f m left)" % stands)
	await call("_play_%d" % number, dev, space, land, places)
	if player.riding:
		player.leave(player.global_position.normalized(), land.planet.plaza_dir)


## Walks there with the stick, and jumps when something is in the way. How many metres are left.
func _walk(space: Node, land: Node3D, goal: Vector3, most := 1500, near := 0.5) -> float:
	var player: Node3D = space.player
	var tree: SceneTree = space.get_tree()
	var point: Vector3 = land.global_position + land.planet.ground_point(goal)
	var last: Vector3 = player.global_position
	var aside := 0.0
	Input.action_press("move_forward")
	for n in most:
		if player.global_position.distance_to(point) < near:
			break
		if n % 30 == 29:
			# Something is in the way: a little to the side of it.
			aside = 1.1 if player.global_position.distance_to(last) < 0.5 else 0.0
			last = player.global_position
		var up: Vector3 = land.planet.up_at(player.global_position)
		player.rig.look_toward(player.global_position + (point - player.global_position).rotated(up, aside))
		await tree.physics_frame
	Input.action_release("move_forward")
	return player.global_position.distance_to(point)


func _stand(dev: Node, space: Node, here: Node3D, place: Vector2, look: Vector2) -> void:
	space.player.place(here.at(place), here.at(look))
	await dev._ticks(25)


func _use(dev: Node, wait := 6) -> void:
	dev._press("interact")
	await dev._ticks(wait)


func _play_2(dev: Node, space: Node, land: Node3D, places: Node3D) -> void:
	var here: Node3D = places.all[0]
	var heard := []
	places.notes.played.connect(func(k: int) -> void: heard.append(k))
	await _stand(dev, space, here, Vector2(-2.6, -2.9), Vector2(-1.5, -1.8))
	for k in 8:
		await _walk(space, land, (places.notes.pads[k][0].global_position - land.global_position).normalized(), 200, 0.3)
	dev._check(heard.size() >= 8 and [0, 1, 2, 3, 4, 5, 6, 7].all(func(k: int) -> bool: return k in heard), "planet 2: the eight mushrooms sing: %s" % [heard])
	dev._check(places.dancer.work == "dance", "planet 2: the cat dances to it")
	space.player.place((places.notes.pads[3][0].global_position - land.global_position).normalized(), here.middle)
	await dev._ticks(40)
	var many := heard.size()
	dev._press("jump")
	await dev._ticks(80)
	dev._check(heard.size() == many + 1, "planet 2: and again when she jumps (%d)" % (heard.size() - many))
	await _stand(dev, space, here, Vector2(0.0, -4.4), Vector2.ZERO)
	await dev._ticks(260)
	dev._check(places.dancer.work == "" and heard.size() == many + 1, "planet 2: then it rests")


func _play_3(dev: Node, space: Node, _land: Node3D, places: Node3D) -> void:
	var here: Node3D = places.all[0]
	var man: Node3D = places.snowman
	await _stand(dev, space, here, Vector2(0.0, -1.1), Vector2.ZERO)
	dev._check(man.reach_distance(space.player.global_position) < 2.0, "planet 3: [E]  Tee lumiukko")
	for k in 4:
		await _use(dev, 45)
	dev._check(man.step == 4 and man._parts.size() == 4 and man.reach_distance(space.player.global_position) == INF, "planet 3: the snowman is ready after four presses")
	var waves := []
	for k in 40:
		waves.append(man._arm.rotation.z)
		await dev._ticks(2)
	dev._check(waves.max() > 0.6, "planet 3: it waves (%.2f)" % waves.max())
	await _go_to(dev, space, 3)
	man._away = man.NEW_AFTER - 0.2
	await dev._ticks(60)
	dev._check(man.step == 0, "planet 3: later there is new snow")


func _play_4(dev: Node, space: Node, _land: Node3D, places: Node3D) -> void:
	var here: Node3D = places.all[0]
	await _stand(dev, space, here, Vector2(-0.2, -2.3), Vector2(-0.2, -1.6))
	dev._check(places.shell.reach_distance(space.player.global_position) < 2.0, "planet 4: [E]  Kuuntele")
	await _use(dev, 60)
	dev._check(space.player.girl._posture.is_valid(), "planet 4: she listens to the shell")
	await dev._ticks(260)
	dev._check(not space.player.girl._posture.is_valid(), "planet 4: and stands up again")


func _play_5(dev: Node, space: Node, _land: Node3D, places: Node3D) -> void:
	var here: Node3D = places.all[1]
	await _stand(dev, space, here, Vector2(0.0, -0.7), Vector2.ZERO)
	for k in places.MOST_UP:
		await _use(dev, 70)
	# (With all of them up, the button talks to the cat beside.)
	dev._check(not Game._prompt.contains("lyhty"), "planet 5: no more than that (%s)" % Game._prompt)
	dev._check(places.up.size() == places.MOST_UP, "planet 5: lanterns in the air: %d" % places.up.size())
	var first: Node3D = places.up[0][0]
	var high: float = first.position.length() - here.point(Vector2.ZERO).length()
	dev._check(high > 4.0, "planet 5: the first is %.1f m up" % high)
	await dev._ticks(48 * 60)
	dev._check(places.up.is_empty(), "planet 5: in the end they are gone")


func _play_6(dev: Node, space: Node, land: Node3D, places: Node3D) -> void:
	await _stand(dev, space, places.all[1], Vector2(0.0, -1.2), Vector2.ZERO)
	var most := 0.0
	await _use(dev)
	dev._check(places.rocket.time >= 0.0, "planet 6: [E]  Laukaise")
	for k in 900:
		most = maxf(most, places.rocket._body.position.y)
		if places.rocket.time < 0.0:
			break
		await dev._ticks(1)
	dev._check(most > 7.5 and places.rocket.time < 0.0, "planet 6: the rocket was %.1f m up and stands there again" % most)
	var jelly: Node3D = places.jellies[0]
	space.player.place((jelly.global_position - land.global_position).normalized(), land.village(Vector2.ZERO))
	space.player.global_position += land.planet.up_at(space.player.global_position) * 2.0
	var rises := 0.0
	for k in 90:
		await dev._ticks(1)
		rises = maxf(rises, space.player.velocity.dot(land.planet.up_at(space.player.global_position)))
	dev._check(rises > 3.0, "planet 6: the jelly throws her up (%.1f m/s)" % rises)


func _play_7(dev: Node, space: Node, _land: Node3D, places: Node3D) -> void:
	var here: Node3D = places.all[0]
	var heard := []
	places.drums.played.connect(func(k: int) -> void: heard.append(k))
	for k in 3:
		var drum: Vector2 = places.DRUMS[k][0]
		await _stand(dev, space, here, drum + Vector2(0.0, -0.95), drum)
		await _use(dev, 20)
	dev._check(heard == [0, 1, 2], "planet 7: the three drums: %s" % [heard])
	dev._check(places.dancers.all(func(one: Node3D) -> bool: return one.work == "dance"), "planet 7: the cats dance")
	await dev._ticks(220)
	dev._check(places.dancers.all(func(one: Node3D) -> bool: return one.work == ""), "planet 7: and rest")


func _play_8(dev: Node, space: Node, land: Node3D, places: Node3D) -> void:
	dev._check(places.all.size() == 7, "planet 8: a picnic and six surprises")
	# Each end can be walked into, from the middle of the last cell but one.
	for here: Node3D in places.all.slice(1):
		await _stand(dev, space, here, Vector2(0.0, -5.0), Vector2.ZERO)
		var left: float = await _walk(space, land, here.at(Vector2(0.0, -1.8)), 400)
		dev._check(left < 0.7, "planet 8: she comes to the end at %s (%.1f)" % [metres(land, here.middle), left])


func _play_9(dev: Node, space: Node, _land: Node3D, places: Node3D) -> void:
	for one: Node3D in places.lanterns:
		var dir: Vector3 = (one.global_position - space.here.global_position).normalized()
		space.player.place(beside(space.here, dir, 0.9), dir)
		await dev._ticks(20)
		await _use(dev, 10)
	dev._check(places.lanterns.all(func(one: Node3D) -> bool: return one.burns), "planet 9: the six lanterns burn")
	await dev._ticks(120)


func _play_10(dev: Node, space: Node, land: Node3D, places: Node3D) -> void:
	var heard := []
	places.notes.played.connect(func(k: int) -> void: heard.append(k))
	var here: Node3D = places.all[0]
	await _stand(dev, space, here, Vector2(4.0, 0.0), Vector2.ZERO)
	await _walk(space, land, here.at(Vector2(-3.9, 0.0)), 400)
	dev._check(heard == [0, 1, 2, 3, 4, 5, 6, 7], "planet 10: the blocks play a scale: %s" % [heard])
	var free := []
	for one: Array in [places.NOTES_AT[0], places.CHESS_AT[0]]:
		free.append(land.blocks.is_closed(one[0], Vector3(one[1].x, 0.0, one[1].y), "f"))
	dev._check(free == [true, true], "planet 10: nothing can be built on them")
	var house: Vector2 = (Vector2(land.MODEL_CELLS.get_center()) + Vector2(0.5, 0.5)) * land.blocks.CELL - Vector2.ONE * land.blocks.HALF
	dev._check(places._room([[0, house]], 3.6).is_empty(), "planet 10: where a house stands there is no corner")


func _play_11(dev: Node, space: Node, land: Node3D, places: Node3D) -> void:
	var here: Node3D = places.all[1]
	var dot: Node3D = places.dot
	var by := [0, 0]
	dot.caught.connect(func(hers: bool) -> void: by[0 if hers else 1] += 1)
	await _stand(dev, space, here, Vector2(0.0, -0.8), Vector2.ZERO)
	await _use(dev)
	dev._check(dot.left > 0.0, "planet 11: [E]  Punainen piste")
	Input.action_press("move_forward")
	var widest := 0.0
	for k in 1900:
		if dot.left <= 0.0:
			break
		space.player.rig.look_toward(dot._dot.global_position)
		widest = maxf(widest, dot._at.length())
		await dev._ticks(1)
	Input.action_release("move_forward")
	dev._check(dot.left <= 0.0 and by[0] >= 1 and by[1] >= 1 and widest < 5.0, "planet 11: she caught it %d times, the cats %d (it went %.1f m away)" % [by[0], by[1], widest])
	await dev._ticks(500)
	dev._check(dot._cats.all(func(one: Array) -> bool: return one[0].sitting), "planet 11: the cats sit again")
	var ball: Node3D = places.balls[0]
	space.player.place((ball.global_position - land.global_position).normalized(), land.village(Vector2.ZERO))
	space.player.global_position += land.planet.up_at(space.player.global_position) * 2.2
	var rises := 0.0
	for k in 90:
		await dev._ticks(1)
		rises = maxf(rises, space.player.velocity.dot(land.planet.up_at(space.player.global_position)))
	dev._check(rises > 3.0, "planet 11: the yarn throws her up (%.1f m/s)" % rises)


## The lake planet: out on the jetty of the big lake, where one can fish.
func _play_12(dev: Node, space: Node, land: Node3D, places: Node3D) -> void:
	await _on_the_jetty(dev, space, land, places.all[1], land.BIG_LAKE, 7.2, "planet 12: ")


## The forest planet: the same on the forest lake.
func _play_13(dev: Node, space: Node, land: Node3D, places: Node3D) -> void:
	await _on_the_jetty(dev, space, land, places.all[1], land.LAKE, 5.8, "planet 13: ")


func _on_the_jetty(dev: Node, space: Node, land: Node3D, here: Node3D, lake: Vector2, far: float, it: String) -> void:
	var player: Node3D = space.player
	var from: Vector2 = metres(land, here.middle)
	var goal: Vector3 = land.village(lake + (from - lake).normalized() * far)
	player.place(here.at(Vector2(0.0, 0.8)), goal)
	await dev._ticks(20)
	await _walk(space, land, goal, 240, 2.4)
	var left: float = land.planet.arc(player.global_position.normalized(), goal)
	dev._check(left < 1.8 and not player.swimming and player.is_on_floor(), it + "she walks out on the jetty (%.1f m left)" % left)
	player.rig.look_toward(land.global_position + land.planet.ground_point(land.village(lake)))
	player.facing = player.rig.forward(player.global_position.normalized())
	Game.add("rod")
	Game.bar_index = Game.bar_items().find("rod")
	Game.changed.emit()
	await dev._ticks(10)
	player.fishing.start()
	await dev._ticks(60)
	dev._check(player.fishing.is_active(), it + "and casts her line there")
	player.fishing.stop()
	await dev._ticks(20)


static func get_tree_of(dev: Node) -> SceneTree:
	return dev.get_tree()


## The metres of a place from the plaza, east and south.
static func metres(land: Node3D, dir: Vector3) -> Vector2:
	return preload("res://scripts/treasure/places.gd").metres_of(land, dir).snapped(Vector2(0.1, 0.1))


## A place so many metres from another, on any planet.
static func beside(land: Node3D, dir: Vector3, far: float, turn := 0.0) -> Vector3:
	var planet: Node3D = land.planet
	var frame: Basis = planet.upright_basis(dir, planet.plaza_dir if planet.arc(dir, planet.plaza_dir) > 0.5 else planet.plaza_south)
	return (planet.ground_point(dir) as Vector3 + frame * (Vector3(sin(turn), 0.0, cos(turn)) * far)).normalized()


## "spot,3": she stands a little way from a place to dig on planet 3. "dig,3": the chest is open and the card is there.
func stage(dev: Node, space: Node, what: String) -> void:
	var words := what.split(",")
	var number := int(words[1]) if words.size() > 1 else 6
	await _go_to(dev, space, number)
	var land: Node3D = space.lands[number - 1]
	if words[0] == "place":
		await _stage_place(dev, space, land, words)
		return
	var digs: Node3D = land.get_node("Digs")
	for k in 300:
		if not digs._spots.is_empty():
			break
		await dev._ticks(1)
	var spot: Node3D = digs._spots.values()[0]
	Game.add("spade")
	space.player.place(beside(land, spot.dir, 1.6 if words[0] == "dig" else 2.6, 0.5), spot.dir)
	await dev._ticks(30)
	if words[0] == "dig":
		digs.dig_up(spot)
		for k in 900:
			if digs.digging == null or digs.digging._stage == "show" and digs.digging._time > 2.6:
				break
			await dev._ticks(1)


func _stage_place(dev: Node, space: Node, land: Node3D, words: PackedStringArray) -> void:
	var here: Node3D = land.get_node("Places").all[int(words[2])]
	var front := Vector2(0.0, -here.size * 0.75)
	var look := Vector2.ZERO
	for word in words:
		if ":" in word:  # (from:to, metres in the corner: place,9,0,1.0:-0.5:0.0:2.0)
			var four := Array(word.split(":")).map(func(one: String) -> float: return float(one))
			front = Vector2(four[0], four[1])
			look = Vector2(four[2], four[3])
	space.player.place(here.at(front), here.at(look))
	space.player.rig.look_toward(land.global_position + here.point(look))
	await dev._ticks(40)
	if not "play" in words:
		return
	# Everything with a button in it is used once (a snowman four times), and she stands before it again.
	for n in 4 if int(words[1]) == 3 else 1:
		for one in here.get_children():
			if one.has_method("prompt") and one.has_method("interact") and one.has_method("reach_distance") and not one is Seat and not one in here.cats:
				one.interact(space.player)
				await dev._ticks(40)
