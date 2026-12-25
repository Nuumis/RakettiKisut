extends RefCounted
## Tests of the two planets that hang close together, the lake planet and the forest planet: --test=naapurit --part=N
##   1   she jumps from one to the other and back, many times, from different places and at different speeds
##   2   both stories from start to end, with a jetpack: the six meteors, the big one, the sky stone
##   3   the same without a jetpack, which she buys afterwards; and what is saved is there again on both planets
##   4   with the endless jetpack from the lake planet home, and from home to Mars
##   5   to the maze planet and to the climbing planet, and away again
##   6   to the ringed planet, the water planet and the cube
##   8   holding the button down in the clearing with the endless jetpack, and letting go above the giant Christmas tree
##   7   (with --nosave --save=COPY.json before it) a saved game begins where it was left, and has the new stories
##
## For pictures: --stage=naapurit:jump,0.5 is half a second into the jump.

const Planet := preload("res://scripts/planet.gd")

var dev: Node
var space: Node
var player: Node3D


func run(on_dev: Node, on_space: Node) -> void:
	_know(on_dev, on_space)
	var part := "all"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = arg.trim_prefix("--part=")
	if part in ["all", "1"]:
		await _jumps()
	if part in ["all", "2"]:
		await _stories(true)
	if part in ["all", "3"]:
		await _stories(false)
		await _saved()
	if part in ["all", "4"]:
		await _flights([[12, 1], [1, 6]])
	if part in ["all", "8"]:
		await _held_down()
		await _over_the_tree()
	if part in ["all", "5"]:
		await _flights([[13, 8], [12, 11]])
	if part == "7":
		await _begun()
	if part in ["all", "6"]:
		await _flights([[12, 3], [3, 4], [4, 10]])


func _know(on_dev: Node, on_space: Node) -> void:
	dev = on_dev
	space = on_space
	player = space.player


func pond() -> Node3D:
	return space.lands[11]


func forest() -> Node3D:
	return space.lands[12]


## Puts her on this planet, at this place.
func go(land: Node3D, dir: Vector3, look := Vector3.ZERO) -> void:
	if player.riding:
		player.leave(player.global_position.normalized(), land.planet.plaza_dir)
	if space.here != land:
		space._change_planet(land)
	player.place(dir, look if look != Vector3.ZERO else land.clearing())
	await dev._ticks(20)


## Jumps with the button held down this long, and waits until she stands again: [did she cross, seconds in the air,
## how upright she lands, how quickly the picture turned at most (degrees in a frame), how far the camera leapt at most].
func jump(hold := 20, most := 420) -> Array:
	var from: Node3D = space.here
	var rig: Node3D = player.rig
	Input.action_press("jump")
	var turned := 0.0
	var leapt := 0.0
	var basis: Basis = rig.camera.global_basis
	var beside: Vector3 = rig.camera.global_position - _middle_of_her()
	var ticks := 0
	while ticks < most:
		await dev._ticks(1)
		await dev.get_tree().process_frame
		ticks += 1
		if ticks == hold:
			Input.action_release("jump")
		var now: Basis = rig.camera.global_basis
		turned = maxf(turned, rad_to_deg(basis.get_rotation_quaternion().angle_to(now.get_rotation_quaternion())))
		var there: Vector3 = rig.camera.global_position - _middle_of_her()
		leapt = maxf(leapt, there.distance_to(beside))
		beside = there
		basis = now
		if ticks > hold and ticks > 12 and player.is_on_floor():
			break
	Input.action_release("jump")
	var stands: float = player.girl.global_basis.y.normalized().dot(Planet.up(player.global_position))
	return [space.here != from, ticks / 60.0, stands, turned, leapt]


func _middle_of_her() -> Vector3:
	return player.global_position + Planet.up(player.global_position) * 0.5


func _jumps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	await go(pond(), pond().clearing())
	dev._check(pond().neighbour == forest() and forest().neighbour == pond(), "the two know each other")
	var gap: float = pond().position.distance_to(forest().position) - pond().planet.ground_radius - forest().planet.ground_radius
	dev._check(absf(gap - pond().GAP) < 0.01, "%.1f metres between them" % gap)
	var bad := 0
	var worst := [0.0, 1.0, 0.0, 0.0]
	for k in 26:
		var land: Node3D = space.here
		var far := rng.randf() * 7.0
		var a := rng.randf() * TAU
		var middle: Vector3 = land.clearing()
		var frame: Basis = land.planet.upright_basis(middle, land.planet.plaza_dir)
		var dir := (middle + (frame.x * cos(a) + frame.z * sin(a)) * far / 40.0).normalized()
		player.place(dir, (middle * 2.0 - dir).normalized())
		await dev._ticks(10)
		var how: String = ["standing", "walking", "running"][k % 3]
		if k % 3 > 0:
			Input.action_press("move_forward")
			if k % 3 == 2:
				Input.action_press("run")
			await dev._ticks(8)
		var got := await jump([12, 20, 30][k / 3 % 3])
		for action in ["move_forward", "run"]:
			Input.action_release(action)
		var good: bool = got[0] and got[2] > 0.97 and got[1] < 4.5
		if not good:
			bad += 1
		worst = [maxf(worst[0], got[1]), minf(worst[1], got[2]), maxf(worst[2], got[3]), maxf(worst[3], got[4])]
		print("      %2d %s, %.1f m from the middle: crossed %s, %.2f s, stands %.3f, turned %.1f deg, camera leapt %.2f m" % [k, how, far, got[0], got[1], got[2], got[3], got[4]])
		await dev._ticks(45)
	dev._check(bad == 0, "every jump takes her over, and she lands on her feet (%d did not; the longest took %.1f s)" % [bad, worst[0]])
	dev._check(worst[2] < 6.0 and worst[3] < 1.0, "the picture turns calmly (at most %.1f degrees and %.2f m in a frame)" % [worst[2], worst[3]])
	# Beside the clearing a jump is an ordinary jump.
	var land: Node3D = space.here
	await go(land, land.clearing(17.0))
	var got := await jump()
	dev._check(not got[0] and got[1] < 1.6, "17 m from the middle she jumps as anywhere (%.2f s)" % got[1])
	await go(land, land.clearing(2.0))
	got = await jump(3)
	print("      a very small jump: crossed %s, %.2f s" % [got[0], got[1]])
	dev._check(player.is_on_floor(), "after a small one she stands on one of them")


# ------------------------------------------------------------ the stories

func sky() -> Node3D:
	return space.get_node(^"SkyMeteors")


## Turns the camera so that this place is in the middle of the picture.
func look(at: Vector3) -> void:
	var up := Planet.up(player.global_position)
	var way: Vector3 = (at - player.rig.camera.global_position).normalized()
	player.rig.global_basis = Basis.looking_at((way - up * way.dot(up)).normalized(), up)
	player.rig.pitch = clampf(asin(clampf(way.dot(up), -1.0, 1.0)), -1.2, 1.35)


## Points at the rock and shoots until it is hit so many times or gone. Gives back how many shots it took, or -1.
func shoot(rock: Node3D, hits: int) -> int:
	var was: int = rock.left
	for k in 24:
		look(rock.global_position)
		await dev._ticks(2)
		dev._press("fire")
		for n in 70:
			await dev._ticks(1)
			if not is_instance_valid(rock) or rock.falling >= 0.0 or was - rock.left >= hits:
				return k + 1
			if n % 6 == 0:
				look(rock.global_position)
	return -1


func _forget() -> void:
	for word in ["sky", "sky_shot", "sky_stone", "sky_stone_on", "big_tank", "rocket_planet"]:
		Game.extra.erase(word)
	for id in ["star_cannon", "jetpack", "blaster"]:
		Game.take_off(id)
		Game.owned.erase(id)
	Game.changed.emit()


func _stories(with_jetpack: bool) -> void:
	_forget()
	if with_jetpack:
		Game.add("jetpack")
	var quest: Node3D = pond().quest
	await go(pond(), pond().village(Vector2(4.0, -14.0)))
	dev._check(quest.tasks()[1][0][0].contains("Tuikkeen") and forest().quest.tasks().size() == 2, "the list says whom to talk to, on both planets")
	dev._check(sky().rocks.is_empty() and not sky()._rumble.playing, "the sky is empty and quiet before that")
	await dev._hear(space, quest._tuike)
	dev._check(quest.step() == 1 and Game.has("star_cannon") and Game.bar_selected() == "star_cannon", "Tuike gives her the star cannon, and it is in her hand")
	await dev._ticks(20)
	dev._check(sky().rocks.size() == 6, "six meteors are up")
	# How fast, how high, how loud.
	var before: Array = sky().rocks.map(func(rock: Node3D) -> Vector3: return rock.global_position)
	await dev._ticks(60)
	var paces: Array = []
	for k in 6:
		paces.append(sky().rocks[k].global_position.distance_to(before[k]))
	dev._check(paces.min() > 1.4 and paces.max() < 3.4, "they go %.1f to %.1f m/s" % [paces.min(), paces.max()])
	var loudest := -99.0
	for k in 60:
		player.place(pond().planet.beneath(sky().nearest(player.global_position, pond()).global_position), pond().clearing())
		await dev._ticks(2)
		loudest = maxf(loudest, sky()._rumble.volume_db)
	dev._check(sky()._rumble.playing and loudest <= -24.0, "right under one of them it murmurs at %.0f dB, and only one is heard" % loudest)
	# The three here, then over with a jump, and the three there.
	await go(pond(), pond().clearing(2.0))
	var shots := []
	for land: Node3D in [pond(), forest()]:
		if space.here != land:
			await go(space.here, space.here.clearing(2.0))
			var got := await jump()
			dev._check(got[0] and space.here == land, "she jumps over to the other three")
		for n in 3:
			var rock: Node3D = null
			for wait in 1800:
				rock = sky().nearest(player.global_position, land)
				if rock == null or rock.global_position.distance_to(player.global_position) < 40.0:
					break
				await dev._ticks(1)
			if rock == null:
				break
			var far: float = rock.global_position.distance_to(player.global_position)
			shots.append(await shoot(rock, 1))
			print("      %.0f m away, %d shots" % [far, shots[-1]])
	await dev._ticks(150)
	dev._check(shots.size() == 6 and shots.min() >= 1 and shots.max() <= 2, "every one is hit at the first or second shot (%s)" % [shots])
	dev._check(quest.step() == 2 and sky().rocks.is_empty(), "all six are down (%s)" % [Game.extra.get("sky_shot")])
	dev._check(forest().quest.tasks()[1][1][0].contains("Tuikkeelle"), "the list says to tell Tuike")
	await go(space.here, space.here.clearing(1.0))
	await jump()
	await dev._hear(space, quest._tuike)
	await dev._ticks(10)
	dev._check(quest.step() == 3 and sky().rocks.size() == 1 and sky().rocks[0].big, "then there is the big one")
	var rock: Node3D = sky().rocks[0]
	var was := rock.global_position
	await dev._ticks(60)
	dev._check(rock.global_position.distance_to(was) > 5.0, "it is fast (%.1f m/s)" % rock.global_position.distance_to(was))
	await go(pond(), pond().clearing(2.0))
	var many := 0
	for n in 3:
		var got := await shoot(rock, 1)
		many += got if got > 0 else 99
		await dev._ticks(30)
	dev._check(many <= 6, "three hits bring it down (%d shots)" % many)
	await dev._ticks(200)
	dev._check(quest.step() == 4 and quest._stone.visible, "it leaves the stone by the clearing")
	await go(pond(), pond().clearing(6.2), pond().clearing())
	dev._check(quest.reach_distance(player.global_position) < player.REACH, "she can reach it")
	dev._press("interact")
	await dev._ticks(30)
	if with_jetpack:
		dev._check(quest.step() == 6 and Game.extra.get("sky_stone", false) and Game.is_wearing("jetpack") and player.jetpack.endless(), "it goes into her jetpack")
	else:
		dev._check(quest.step() == 5 and not Game.extra.get("sky_stone", false) and not quest._stone.visible, "without a jetpack it waits")
		dev._check(quest.tasks()[1][0][0].contains("rakettireppu"), "and the list says what she needs")
		await dev._hear(space, quest._tuike)
		Game.add("jetpack")
		Game.changed.emit()
		await dev._ticks(10)
		dev._check(quest.step() == 6 and player.jetpack.endless() and Game.is_wearing("jetpack"), "as soon as she has bought one, the stone is in it")
	await dev._ticks(10)
	dev._check(player.jetpack._stone != null and player.jetpack._stone.visible and quest.tasks().is_empty(), "one sees it on her back, and the list is empty")
	await dev._hear(space, quest._tuike)


## What the game remembers when she is on one of them and the rocket on the other.
func _saved() -> void:
	for pair: Array in [[pond(), forest()], [forest(), pond()]]:
		await go(pair[0], pair[0].rocket_home())
		space.rocket.put_back()
		Game.extra["planet"] = space.planet_number()
		Game.extra.erase("rocket_planet")
		await go(pair[0], pair[0].clearing(2.0))
		var got := await jump()
		await dev._ticks(10)
		dev._check(got[0] and int(Game.extra["planet"]) == space.lands.find(pair[1]) + 1 and int(Game.extra["rocket_planet"]) == space.lands.find(pair[0]) + 1,
				"after a jump the game remembers where she is and where the rocket is (%s, %s)" % [Game.extra["planet"], Game.extra["rocket_planet"]])
		dev._check(space.rocket_land() == pair[0], "the rocket stands where it stood")
		await go(space.here, space.here.clearing(1.0))
		await jump()
		await dev._ticks(10)
		dev._check(int(Game.extra["planet"]) == space.lands.find(pair[0]) + 1 and not Game.extra.has("rocket_planet"), "and when she jumps back, too")


## A saved game has just begun. (Copies only: nothing is written.)
func _begun() -> void:
	dev._check(not Game.save_enabled, "nothing is written")
	var number := clampi(int(Game.extra.get("planet", 1)), 1, 13)
	var stands := clampi(int(Game.extra.get("rocket_planet", number)), 1, 13)
	var owned: Array = Game.owned.keys()
	print("      planet %d, the rocket on %d, %d things, story %s, sky %s" % [number, stands, owned.size(), Game.extra.get("story"), Game.extra.get("sky")])
	dev._check(space.planet_number() == number, "she is on the planet where she was")
	dev._check(space.lands.find(space.rocket_land()) + 1 == stands, "and the rocket stands where it was")
	dev._check(player.global_position.length() < 90.0 and not space.here.planet.is_water(player.global_position.normalized()), "she stands on dry land")
	if number >= 12:
		await go(space.here, space.here.clearing(2.0))
		for n in 2:
			var got := await jump()
			dev._check(got[0] and got[2] > 0.96, "she jumps over")
			await go(space.here, space.here.clearing(2.0))
	await go(pond(), pond().village(Vector2(4.0, -14.0)))
	dev._check(int(Game.extra.get("sky", 0)) == 0 and pond().quest._tuike._mark.text == "!", "Tuike waits for her")
	await dev._hear(space, pond().quest._tuike)
	await dev._ticks(20)
	dev._check(Game.has("star_cannon") and sky().rocks.size() == 6, "and the first new story begins")
	var now: Array = Game.owned.keys()
	dev._check(owned.all(func(id: Variant) -> bool: return now.has(id)), "nothing she had is gone")


# ------------------------------------------------------------ with the jetpack that never runs dry

func _flights(trips: Array) -> void:
	_forget()
	Game.add("jetpack")
	Game.extra["sky"] = 6
	Game.extra["sky_stone"] = true
	Game.wear("jetpack")
	Game.changed.emit()
	for trip: Array in trips:
		await _flight(space.lands[trip[0] - 1], space.lands[trip[1] - 1])


func _held_down() -> void:
	_forget()
	Game.add("jetpack")
	Game.extra["sky"] = 6
	Game.extra["sky_stone"] = true
	Game.wear("jetpack")
	Game.changed.emit()
	for aside: float in [0.5, 2.0, 5.0, 9.0, 14.0, 20.0, 27.0]:
		await go(pond(), pond().clearing(aside))
		var was: Node3D = space.here
		var over := 0
		dev._press("jump")
		await dev._ticks(16)
		Input.action_press("jump")
		for n in 600:
			await dev._ticks(1)
			if space.here != was:
				over += 1
				was = space.here
		Input.action_release("jump")
		if aside > 13.5:
			dev._check(over <= 1 and player.soar.on and player.jetpack.above_ground() > 60.0, "%.0f m from the middle she flies off (%.0f m up, over %d times)" % [aside, player.jetpack.above_ground(), over])
			player.soar.stop()
			continue
		dev._check(over <= 1, "%.1f m from the middle she holds the button for ten seconds: over %d times" % [aside, over])
		for n in 1200:
			if player.is_on_floor() or player.swimming:
				break
			await dev._ticks(1)
		dev._check(player.is_on_floor() or player.swimming, "and then she stands again")


func _over_the_tree() -> void:
	var land: Node3D = space.lands[8]
	space._change_planet(land)
	player.place(land.rocket_home(), land.village(Vector2(0.0, -8.0)))
	Game.wear("jetpack")
	await dev._ticks(60)
	land.finished = true  # (the giant tree has grown)
	var best: Vector3 = land.square
	dev._check(land.push_out(best * (land.planet.ground_radius + 24.0)) != Vector3.ZERO, "there is a giant tree to fly over")
	player.global_position = best * (land.planet.ground_radius + 45.0)
	player.velocity = best * 2.0
	player.jetpack.height = 45.0
	player.jetpack.burning = true
	dev._check(player.soar.begins(), "she flies over it")
	await dev._ticks(20)
	dev._check(player.jetpack.above_ground() > 35.0 and player.soar.on, "she is high above it (%.0f m)" % player.jetpack.above_ground())
	var ticks := 0
	while ticks < 60 * 40 and not (player.is_on_floor() or player.swimming):
		await dev._ticks(1)
		ticks += 1
	dev._check(player.is_on_floor(), "hands off she comes down beside it (%.0f s, %.0f m away)" % [ticks / 60.0, land.planet.arc(best, player.global_position.normalized())])


func _flight(from: Node3D, to: Node3D) -> void:
	var it := "%s -> %s: " % [from.title, to.title]
	if space.here != from:
		space._change_planet(from)
	player.place(from.rocket_home(), from.village(Vector2(0.0, -20.0)))
	space.rocket.put_back()
	Game.extra["planet"] = space.lands.find(from) + 1
	Game.extra.erase("rocket_planet")
	# (Where she comes from the jetpack may not work yet.)
	if from.takes_her_down():
		dev._check(false, it + "one cannot fly from here")
		return
	player.place(from.clearing(16.0) if from.neighbour != null else space.open_ground(from.rocket_home(), 3.0, 40.0), from.village(Vector2(0.0, -20.0)))
	Game.wear("jetpack")
	await dev._ticks(20)
	dev._press("jump")
	await dev._ticks(16)
	Input.action_press("jump")
	var began := 0
	while not player.soar.on and began < 600:
		await dev._ticks(1)
		began += 1
	dev._check(player.soar.on, it + "up she goes (%.1f s)" % (began / 60.0))
	while player.jetpack.above_ground() < 60.0 and began < 1200:
		await dev._ticks(1)
		began += 1
	Input.action_release("jump")
	Input.action_press("move_forward")
	var turned := 0.0
	var basis: Basis = player.rig.camera.global_basis
	var ticks := 0
	while space.here != to and ticks < 60 * 70:
		# (She turns the camera toward it, a little at a time.)
		var way: Vector3 = (to.global_position - player.rig.global_position).normalized()
		var round_it: Vector3 = Planet.up(player.global_position)
		if way.dot(round_it) < 0.2 and player.global_position.length() < 130.0:
			way = (way + round_it * 1.2).normalized()
		var rig: Node3D = player.rig
		var now: Quaternion = rig.global_basis.get_rotation_quaternion()
		var wanted := Basis.looking_at(way, rig.global_basis.y if absf(rig.global_basis.y.dot(way)) < 0.98 else rig.global_basis.x).get_rotation_quaternion()
		rig.global_basis = Basis(now.slerp(wanted, minf(1.0, 0.03 / maxf(now.angle_to(wanted), 0.0001))))
		await dev._ticks(1)
		ticks += 1
	Input.action_release("move_forward")
	dev._check(space.here == to, it + "she comes there in %.0f s" % (ticks / 60.0))
	if space.here != to:
		return
	# Hands off: she comes down by herself.
	basis = player.rig.camera.global_basis
	var down := 0
	var hard := 0.0
	while down < 60 * 60 and not (player.is_on_floor() or player.swimming) :
		var pace: float = -player.velocity.dot(Planet.up(player.global_position))
		await dev._ticks(1)
		await dev.get_tree().process_frame
		var now: Basis = player.rig.camera.global_basis
		turned = maxf(turned, rad_to_deg(basis.get_rotation_quaternion().angle_to(now.get_rotation_quaternion())))
		basis = now
		if player.is_on_floor():
			hard = pace
		down += 1
	await dev._ticks(60)
	var at: Vector3 = player.global_position.normalized()
	var stands: float = player.girl.global_basis.y.normalized().dot(space.here.planet.up_at(player.global_position))
	dev._check((player.is_on_floor() or player.swimming) and not player.soar.on, it + "she %s after %.0f s, %.1f m/s fast at the end" % ["swims" if player.swimming else "stands", down / 60.0, hard])
	dev._check(stands > 0.96 and turned < 6.0, it + "on her feet (%.2f), and the picture turned calmly (at most %.1f degrees in a frame)" % [stands, turned])
	dev._check(int(Game.extra.get("planet", 1)) == space.lands.find(to) + 1, it + "the game remembers where she is")
	await dev._ticks(330)
	var rocket: Node3D = space.rocket
	dev._check(space.rocket_land() == to and not rocket.is_coming() and rocket.global_position.distance_to(player.global_position) < 90.0 and rocket.global_position.distance_to(player.global_position) > 3.0,
			it + "the rocket has come after her (%.0f m away)" % rocket.global_position.distance_to(player.global_position))
	dev._check(to.may_land(rocket.global_position.normalized()) and to.planet.bank_distance(to.planet.beneath(rocket.global_position)) > 0.5, it + "and stands on good ground")
	# She can walk away.
	if not player.swimming:
		var start: Vector3 = player.global_position
		var best := 0.0
		for turn in 6:
			player.rig.global_basis = player.rig.global_basis.rotated(player.rig.global_basis.y.normalized(), 1.1)
			Input.action_press("move_forward")
			await dev._ticks(50)
			Input.action_release("move_forward")
			best = maxf(best, player.global_position.distance_to(start))
			if best > 2.0:
				break
		dev._check(best > 2.0, it + "she can walk about there (%.1f m)" % best)
	dev._check(player.global_position.length() > 20.0 and is_finite(player.global_position.x), it + "nothing is broken (%s)" % at)


## For pictures.
func stage(on_dev: Node, on_space: Node, word: String) -> void:
	_know(on_dev, on_space)
	var words := word.split(",")
	match words[0]:
		"jump":
			await go(forest() if words.size() > 2 else pond(), pond().clearing(3.0) if words.size() <= 2 else forest().clearing(3.0))
			await dev._ticks(40)
			Input.action_press("jump")
			await dev._ticks(roundi(float(words[1]) * 60.0))
		"cannon", "meteors", "big", "bigger":
			# The star cannon in her hand, and what is to be shot. Words after that: the planet, how far from the clearing, how the camera is tipped.
			Game.add("star_cannon")
			Game.bar_index = Game.bar_items().find("star_cannon")
			Game.extra["sky"] = 3 if words[0].begins_with("big") else 1 if words[0] == "meteors" else 0
			Game.extra["sky_shot"] = []
			Game.changed.emit()
			var land := forest() if words.size() > 1 and words[1] == "13" else pond()
			await go(land, land.clearing(float(words[2]) if words.size() > 2 else 3.0))
			await dev._ticks(20)
			if words[0] != "cannon":
				look(sky().nearest(player.global_position, land).global_position)
		"stone":
			Game.extra["sky"] = 4
			Game.extra["sky_stone_on"] = 12
			Game.changed.emit()
			await go(pond(), pond().clearing(7.4))
		"pack", "fly":
			_forget()
			Game.add("jetpack")
			Game.extra["sky"] = 6
			Game.extra["sky_stone"] = true
			Game.wear("jetpack")
			Game.changed.emit()
			await go(pond(), pond().clearing(27.0))
			if words[0] == "fly":
				dev._press("jump")
				await dev._ticks(16)
				Input.action_press("jump")
				await dev._ticks(roundi(float(words[1]) * 60.0))
				if words.size() > 2:
					Input.action_release("jump")
					Input.action_press("move_forward")
					look(space.lands[int(words[2]) - 1].global_position)
					var rig: Node3D = player.rig
					rig.global_basis = Basis.looking_at((space.lands[int(words[2]) - 1].global_position - rig.global_position).normalized(), rig.global_basis.y)
					await dev._ticks(roundi(float(words[3]) * 60.0))
		"gun":
			# From in front, close by.
			Game.add("star_cannon")
			Game.bar_index = Game.bar_items().find("star_cannon")
			Game.changed.emit()
			await go(pond(), pond().village(Vector2(4.0, 3.0)))
			await dev._ticks(30)
			var rig: Node3D = player.rig
			var up := Planet.up(player.global_position)
			rig.process_mode = Node.PROCESS_MODE_DISABLED
			rig.camera.top_level = true
			rig.camera.global_position = player.global_position + up * 0.9 - player.global_basis.z * 1.9 + player.global_basis.x * 1.1
			rig.camera.look_at(player.global_position + up * 0.62, up)
