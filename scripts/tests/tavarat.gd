extends RefCounted
## The props kit (scripts/props.gd): everything is made, she sits on every kind of seat and gets up
## again, fences stop her and can be jumped, gates open, and nothing is left behind.
##
##   gd.sh test  AREA --only --test=tavarat
##   album:      NAME at=field stage=tavarat:sit,bench,side       she sits on it: side, front, back or free (sit,bench,side,0.3,boy: he does)
##               NAME at=field stage=tavarat:square | corner | fences | strings | night | row,barrel,crate:apples
##               NAME at=field:0,6 stage=tavarat:yard              a farm yard and a garden
##               NAME at=field:0,6 stage=tavarat:play              what one plays with
##               NAME at=n:-13,-5 stage=tavarat:camp               a camp and the lamp of a lighthouse where it is dark
##               NAME at=16,37 look=26,43 stage=tavarat:shore      a beach with a jetty (tavarat:jetty,WIDTH,HEAD: only that)

const Lit := preload("res://scripts/props/lit.gd")
const Props := preload("res://scripts/props.gd")
const Pal := preload("res://scripts/pal.gd")

static var _staged: Array[Node] = []


func run(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var player = space.player
	var tree: SceneTree = dev.get_tree()
	var planet: Node3D = world.planet
	_making(dev)
	await _sitting(dev, space)
	await _leaving(dev, space)
	await _fences(dev, space)
	await _jetties(dev, space)
	await _boating(dev, space)
	await _playing(dev, space)
	await _furnishing(dev, space)
	_clear()
	player.place(world.village(Vector2(0.0, 9.0)), world.village(Vector2.ZERO))
	await tree.physics_frame


# ------------------------------------------------------------ everything is there

func _making(dev: Node) -> void:
	var names := Props.list()
	dev._check(names.size() >= 200, "the kit has %d things" % names.size())
	var bad := []
	var began := Time.get_ticks_msec()
	for what in names:
		var thing := Props.make(what)
		if thing == null or thing.get_child_count() == 0 or Props.radius(what) <= 0.0:
			bad.append(what)
			continue
		var draws := [0, 0]
		Props._count(thing, draws)
		if draws[0] > 5:
			bad.append("%s: %d draws" % [what, draws[0]])
		if draws[1] > (9000 if Props.SETS.has(what) else 7000):
			bad.append("%s: %d triangles" % [what, draws[1]])
		thing.free()
	dev._check(bad.is_empty(), "all of it can be made, with few draws %s" % [bad])
	print("tavarat: made everything once in %d ms" % (Time.get_ticks_msec() - began))
	var pair := Props.clay("barrel")
	dev._check(pair[0] is Mesh and pair[1] is Material, "clay() gives a mesh and a material")
	var red := Props.make("barrel", {Props.paints("barrel")[0]: Pal.RED})
	dev._check((red.get_child(0) as MeshInstance3D).material_override != pair[1], "it can have other colours")
	red.free()


# ------------------------------------------------------------ sitting

func _sitting(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var player = space.player
	var tree: SceneTree = dev.get_tree()
	var at: Vector3 = world.village(world.FIELD_AT)
	var north: Vector3 = world.around(world.FIELD_AT, Vector2(0.0, -20.0))
	for what: String in ["bench", "bench:log", "picnic_table", "cafe_set", "stool", "deck_chair", "hammock", "swing_seat", "blanket", "cushion", "planter_round", "fountain",
			"hay_bale", "haystack", "tent:open", "sleeping_bag", "towel", "rowing_boat", "canoe"]:
		_clear()
		var thing := Props.make(what)
		_put(world, thing, at, north)
		player.place(world.around(world.FIELD_AT, _beside(what)), at)
		for i in 24:
			await tree.physics_frame
		var rest: Node3D = _rest_of(thing, player.global_position)
		if rest == null:
			dev._check(false, "%s has a place to sit" % what)
			continue
		var near: float = rest.reach_distance(player.global_position)
		dev._check(near < 2.4 and near >= 0.0, "%s: the button shows beside it (%.2f)" % [what, near])
		rest.interact(player)
		for i in 60:
			await tree.physics_frame
		var there: Transform3D = rest._place_of(rest._at)
		dev._check(player.riding and player.global_position.distance_to(there.origin) < 0.03 and rest.reach_distance(player.global_position) < 0.0, "%s: she sits on it" % what)
		# □ again and she is up, on the ground and free to walk.
		rest.interact(player)
		for i in 90:
			await tree.physics_frame
		var up: Vector3 = player.global_position.normalized()
		var over: float = player.global_position.length() - (planet_ground(world, player.global_position) as Vector3).length()
		dev._check(not player.riding and over < 0.12 and player.is_on_floor(), "%s: and gets up again (%.2f m over the ground)" % [what, over])
		dev._check(not rest.in_use() and not player.girl._posture.is_valid() and up.length() > 0.0, "%s: nothing goes on after that" % what)
	_clear()


## Where a child would stand to sit down on it: metres from its middle.
static func _beside(what: String) -> Vector2:
	match what:
		"cafe_set":
			return Vector2(-0.95, -0.75)
		"hammock", "swing_seat", "blanket":
			return Vector2(0.1, -0.95)
		"rowing_boat", "canoe":
			return Vector2(-1.05, 0.0)
		"tent:open":
			return Vector2(0.0, -1.12)
	return Vector2(0.3, -Props.radius(what) - 0.45)


## She gets up with the stick, with the jump button, and something else may take her away.
func _leaving(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var player = space.player
	var tree: SceneTree = dev.get_tree()
	var at: Vector3 = world.village(world.FIELD_AT)
	var north: Vector3 = world.around(world.FIELD_AT, Vector2(0.0, -20.0))
	var bench := Props.make("bench")
	_put(world, bench, at, north)
	var rest: Node3D = _rest_of(bench)
	for how: String in ["stick", "jump", "taken away"]:
		player.place(world.around(world.FIELD_AT, Vector2(0.0, -1.1)), at)
		for i in 20:
			await tree.physics_frame
		rest.interact(player)
		for i in 45:
			await tree.physics_frame
		match how:
			"stick":
				Input.action_press("move_forward")
				for i in 20:
					await tree.physics_frame
				Input.action_release("move_forward")
			"jump":
				Input.action_press("jump")
				for i in 3:
					await tree.physics_frame
				Input.action_release("jump")
			"taken away":
				player.place(world.village(Vector2(0.0, 9.0)), world.village(Vector2.ZERO))
		for i in 60:
			await tree.physics_frame
		dev._check(not player.riding and not rest.in_use() and not player.girl._posture.is_valid(), "the bench lets her go: %s" % how)
	# A cat has the seat in the middle: she takes another.
	rest.taken[1] = true
	player.place(world.around(world.FIELD_AT, Vector2(0.0, -1.1)), at)
	for i in 10:
		await tree.physics_frame
	rest.interact(player)
	for i in 40:
		await tree.physics_frame
	dev._check(player.riding and rest._at != 1, "she does not sit down on a cat")
	# The bench goes away under her.
	_clear()
	for i in 20:
		await tree.physics_frame
	dev._check(not player.riding, "and when the bench goes away she stands on her own feet")
	player.girl.pose_as()


# ------------------------------------------------------------ fences

func _fences(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var player = space.player
	var tree: SceneTree = dev.get_tree()
	for kind: String in ["picket", "rail", "log", "stone", "woven"]:
		var line := []
		for x: float in [-7.0, 0.0, 7.0]:
			line.append(world.around(world.FIELD_AT, Vector2(x, 0.0)))
		var fence := Props.fence(world, kind, line, [world.around(world.FIELD_AT, Vector2(3.0, 0.0))])
		_staged.append(fence)
		var draws := [0, 0]
		Props._count(fence, draws)
		dev._check(draws[0] <= 4, "%s fence: %d draws, %d triangles for 14 m" % [kind, draws[0], draws[1]])
		# It stops her …
		var south: Vector3 = world.around(world.FIELD_AT, Vector2(-3.0, 1.6))
		var north: Vector3 = world.around(world.FIELD_AT, Vector2(-3.0, -1.6))
		player.place(south, north)
		await _walk(tree, player, north, 50, false)
		var behind: float = _over(world, player.global_position)
		dev._check(behind > 0.0, "%s fence: she cannot walk through it (%.2f)" % [kind, behind])
		# … but she can jump over it,
		player.place(south, north)
		await _walk(tree, player, north, 60, true)
		behind = _over(world, player.global_position)
		dev._check(behind < 0.0, "%s fence: but jump over it (%.2f)" % [kind, behind])
		# and the gate opens for her.
		player.place(world.around(world.FIELD_AT, Vector2(3.0, 1.8)), world.around(world.FIELD_AT, Vector2(3.0, -2.0)))
		await _walk(tree, player, world.around(world.FIELD_AT, Vector2(3.0, -2.0)), 70, false)
		behind = _over(world, player.global_position)
		dev._check(behind < 0.0, "%s fence: and walk through its gate (%.2f)" % [kind, behind])
		_clear()
		await tree.physics_frame


## Metres south of the line of the fence.
func _over(world: Node3D, at: Vector3) -> float:
	var south: Vector3 = (world.around(world.FIELD_AT, Vector2(0.0, 1.0)) - world.village(world.FIELD_AT)).normalized()
	return at.dot(south) - (world.planet.ground_point(world.village(world.FIELD_AT)) as Vector3).dot(south)


## Pushes the stick so that she walks toward `to`.
func _walk(tree: SceneTree, player: Node3D, to: Vector3, steps: int, jump: bool) -> void:
	for i in steps:
		var up: Vector3 = player.global_position.normalized()
		var ahead: Vector3 = player.rig.forward(up)
		var way: Vector3 = to - player.global_position.normalized() * to.dot(up)
		way = (to * player.global_position.length() - player.global_position)
		way = (way - up * way.dot(up)).normalized()
		var side: Vector3 = ahead.cross(up)
		_stick(Vector2(way.dot(side), way.dot(ahead)))
		if jump and i == 6:
			Input.action_press("jump")
		if jump and i == 24:
			Input.action_release("jump")
		await tree.physics_frame
	_stick(Vector2.ZERO)
	Input.action_release("jump")


func _stick(way: Vector2) -> void:
	for pair: Array in [["move_right", way.x], ["move_left", -way.x], ["move_forward", way.y], ["move_back", -way.y]]:
		if pair[1] > 0.05:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


# ------------------------------------------------------------ jetties

## (jarvi) Where these jetties go: the lake has a jetty of its own now at (-4.7, -8.9), and here the water is free.
const OPEN_WATER := [Vector2(-14.0, -1.5), Vector2(-9.9, -0.3), Vector2(-4.6, 1.0)]


## A jetty with a bend from the beach out over the lake.
func _lake_jetty(world: Node3D, width := 1.4, how := {}, places := [Vector2(-11.9, -7.6), Vector2(-7.8, -5.2), Vector2(-4.4, -6.2)]) -> Node3D:
	var line := []
	for at: Vector2 in places:
		line.append(world.around(world.LAKE_AT, at))
	var jetty: Node3D = Props.jetty(world, line.slice(0, 2), line[2], width, how)
	_staged.append(jetty)
	return jetty


func _jetties(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var player = space.player
	var planet: Node3D = world.planet
	var tree: SceneTree = dev.get_tree()
	var began := Time.get_ticks_usec()
	var jetty := _lake_jetty(world, 1.4, {}, OPEN_WATER)
	var took := (Time.get_ticks_usec() - began) / 1000.0
	var draws := [0, 0]
	Props._count(jetty, draws)
	dev._check(draws[0] <= 2 and took < 150.0, "a jetty of %.1f m: %d draws, %d triangles, %.1f ms" % [jetty.long, draws[0], draws[1], took])
	# She walks from the sand to its end and is dry all the way.
	player.place(jetty.spot(0.5).origin.normalized(), jetty.spot(3.0).origin.normalized())
	for i in 12:
		await tree.physics_frame
	var wet := false
	for along: float in [1.0, 3.0, 5.0, 7.0, jetty.long]:
		await _walk(tree, player, (jetty.spot(along) as Transform3D).origin, 48, false)
		wet = wet or player.swimming
	var end: Vector3 = (jetty.end() as Transform3D).origin
	var off: float = end.distance_to(player.global_position)
	dev._check(off < 0.9 and not wet, "she walks to the end of it with dry feet (%.2f m from the middle)" % off)
	dev._check(planet.water_depth(end.normalized()) > 0.6, "there is water under it (%.2f m)" % planet.water_depth(end.normalized()))
	# She swims against it, and cannot get under it,
	var beside: Vector3 = (jetty.spot(jetty.long, 3.2) as Transform3D).origin.normalized()
	player.place(beside, end.normalized())
	for i in 30:
		await tree.physics_frame
	var swam: bool = player.swimming
	await _walk(tree, player, end, 70, false)
	var side: float = _aside(jetty, player.global_position)
	dev._check(swam and side > jetty.head - 0.05, "she swims to it and does not get under the planks (%.2f m from its middle)" % side)
	# but she can leap up onto it,
	for k in 3:
		await _walk(tree, player, end, 40, true)
		if not player.swimming and player.is_on_floor():
			break
	side = _aside(jetty, player.global_position)
	dev._check(not player.swimming and side < jetty.head, "she leaps out of the water onto it (%.2f m from its middle)" % side)
	# and sit at its edge.
	player.place(end.normalized(), (jetty.spot(jetty.long + 5.0) as Transform3D).origin.normalized())
	player.global_position = (jetty.spot(jetty.long + 0.3) as Transform3D).origin
	for i in 12:
		await tree.physics_frame
	var rest := _rest_of(jetty)
	dev._check(rest.reach_distance(player.global_position) >= 0.0, "one can sit down at its edge")
	rest.interact(player)
	for i in 60:
		await tree.physics_frame
	dev._check(player.riding, "she sits with her feet over the water")
	rest.interact(player)
	for i in 90:
		await tree.physics_frame
	dev._check(not player.riding and not player.swimming and _aside(jetty, player.global_position) < jetty.head, "and gets up on the planks again")
	# A footbridge to the islet.
	var bridge: Node3D = Props.jetty(world, world.around(world.LAKE_AT, Vector2(13.9, 6.4)), world.around(world.ISLET_AT, Vector2(0.6, 0.3)), 1.1)
	_staged.append(bridge)
	dev._check(bridge.head == 0.0 and bridge.get_node_or_null("Rest") == null, "between two shores it is a bridge (%.1f m)" % bridge.long)
	_clear()
	player.place(world.village(Vector2(0.0, 9.0)), world.village(Vector2.ZERO))
	for i in 10:
		await tree.physics_frame


## A rowing boat tied to a jetty: she steps in, it dips, she steps out again, or into the water on the other side.
func _boating(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var player = space.player
	var planet: Node3D = world.planet
	var tree: SceneTree = dev.get_tree()
	var jetty := _lake_jetty(world, 1.4, {}, OPEN_WATER)
	var where: Vector3 = (jetty.spot(jetty.long - 2.6, 1.55) as Transform3D).origin.normalized()
	var ahead: Vector3 = (jetty.spot(jetty.long - 4.6, 1.55) as Transform3D).origin.normalized()
	var boat: Node3D = Props.afloat(world, "rowing_boat", where, ahead, {"tie": jetty})
	_staged.append(boat)
	var draws := [0, 0]
	Props._count(boat, draws)
	var deep: float = planet.water_level - boat.thing.global_position.length()
	dev._check(draws[0] <= 2 and absf(deep - 0.075) < 0.03 and planet.water_depth(where) > 0.3, "a boat lies on the water: %d draws, %.3f m deep, %.2f m of water" % [draws[0], deep, planet.water_depth(where)])
	var rope: MeshInstance3D = boat._rope
	var ends := [rope.global_transform * Vector3(0.0, 0.114, 0.0), rope.global_transform * Vector3(1.0, 0.114, 0.0)]
	dev._check(ends[0].distance_to(jetty.post_near(where * planet.water_level)) < 0.01 and ends[1].distance_to(boat.thing.global_transform * boat._bow) < 0.01, "its rope goes from a post to its bow (%.1f m)" % ends[0].distance_to(ends[1]))
	var plank: Vector3 = (jetty.spot(jetty.long - 2.6, 0.45) as Transform3D).origin
	var rest := _rest_of(boat)
	for how: String in ["button", "over the side"]:
		player.place(plank.normalized(), where)
		player.global_position = plank
		for i in 14:
			await tree.physics_frame
		dev._check(rest.reach_distance(player.global_position) < 1.6, "she reaches it from the planks (%.2f m)" % rest.reach_distance(player.global_position))
		rest.interact(player)
		var low := 0.0
		for i in 70:
			await tree.physics_frame
			low = minf(low, boat._sink)
		var seat: Vector3 = boat.thing.global_transform * (rest.seats[rest._at][0] as Vector3)
		dev._check(player.riding and low < -0.012 and rest._mark.global_position.distance_to(seat) < 0.35, "she sits in it, and it dips (%.3f m)" % low)
		if how == "button":
			rest.interact(player)
		else:
			# Pushing toward the open water.
			var out: Vector3 = (jetty.spot(jetty.long - 2.6, 5.0) as Transform3D).origin
			var up: Vector3 = player.global_position.normalized()
			var way: Vector3 = (out - player.global_position).slide(up).normalized()
			var front: Vector3 = player.rig.forward(up)
			_stick(Vector2(way.dot(front.cross(up)), way.dot(front)))
			for i in 8:
				await tree.physics_frame
			_stick(Vector2.ZERO)
		for i in 90:
			await tree.physics_frame
		if how == "button":
			dev._check(not player.riding and not player.swimming and player.global_position.distance_to(plank) < 2.2, "and steps back onto the planks")
		else:
			dev._check(not player.riding and player.swimming, "or slips into the water on the other side")
			dev._check(rest.reach_distance(player.global_position) < 1.7, "from where she can climb in again (%.2f m)" % rest.reach_distance(player.global_position))
	_clear()
	player.place(world.village(Vector2(0.0, 9.0)), world.village(Vector2.ZERO))
	for i in 10:
		await tree.physics_frame


## Metres from the middle of the end of a jetty, on the level.
func _aside(jetty: Node3D, at: Vector3) -> float:
	var end: Transform3D = jetty.end()
	var off := at - end.origin
	return (off - end.basis.y * off.dot(end.basis.y)).length()


# ------------------------------------------------------------ what does something

func _playing(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var player = space.player
	var tree: SceneTree = dev.get_tree()
	var spot: Vector2 = world.FIELD_AT
	# A chest opens and shuts, also when it was put down by the kit.
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	var chest: Node3D = set_out.put("treasure_chest", world.around(spot, Vector2(-3.0, -2.0)), world.village(spot))
	set_out.put("barrel", world.around(spot, Vector2(-4.0, -2.0)), world.village(spot))
	set_out.finish()
	var told := [0, 0]
	chest.opened.connect(func() -> void: told[0] += 1)
	chest.closed.connect(func() -> void: told[1] += 1)
	chest.open()
	for i in 100:
		await tree.physics_frame
	dev._check(chest.treasure.visible, "one sees the treasure")
	dev._check(chest.is_open and told[0] == 1 and absf(chest.lid.rotation.x - deg_to_rad(chest.FAR)) < 0.02 and not chest.lid.find_children("*", "MeshInstance3D", true, false).is_empty(), "the treasure chest opens")
	chest.close()
	for i in 60:
		await tree.physics_frame
	dev._check(not chest.is_open and told[1] == 1 and absf(chest.lid.rotation.x) < 0.02 and not chest.treasure.visible, "and shuts")
	chest.full = false
	chest.open(true)
	dev._check(chest.is_open and not chest.treasure.visible, "the treasure can be taken")
	# She runs into a ball: it rolls away, comes to rest and is still on the ground.
	var ball := Props.make("ball", {}, {"rolls": true})
	_put(world, ball, world.village(spot), world.around(spot, Vector2(0.0, -20.0)))
	var from: Vector3 = ball.global_position
	player.place(world.around(spot, Vector2(0.0, 1.6)), world.village(spot))
	for i in 6:
		await tree.physics_frame
	await _walk(tree, player, world.around(spot, Vector2(0.0, -1.0)), 40, false)
	var rolled: float = ball.global_position.distance_to(from)
	for i in 300:
		await tree.physics_frame
	var ground: float = ball.global_position.length() - planet_ground(world, ball.global_position).length()
	dev._check(rolled > 0.5 and ball._speed.length() < 0.2 and absf(ground) < 0.02 and ball.global_position.distance_to(player.global_position) > 0.3, "a ball rolls when she runs into it (%.1f m, then %.1f m)" % [rolled, ball.global_position.distance_to(from)])
	var beach := Props.make("beach_spot", {}, {"rolls": true})
	dev._check(beach.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_method("go_home")).size() == 1, "the ball of the beach rolls too")
	beach.free()
	# Skittles: the ball knocks them over, they hop up again and the ball comes back.
	var game := Props.make("skittles", {}, {"rolls": true})
	var there: Vector2 = spot + Vector2(4.0, 0.0)
	_put(world, game, world.village(there), world.around(there, Vector2(0.0, 20.0)))
	var won := [0]
	game.all_down.connect(func() -> void: won[0] += 1)
	player.place(world.around(there, Vector2(-0.1, 3.2)), world.village(there))
	for i in 6:
		await tree.physics_frame
	await _walk(tree, player, planet_ground(world, world.around(there, Vector2(-0.1, 0.9))), 40, false)
	for i in 80:
		await tree.physics_frame
	var fell: int = game.down()
	dev._check(fell >= 3 and won[0] == (1 if fell == 6 else 0), "the skittles tumble (%d of 6)" % fell)
	for i in 760:
		await tree.physics_frame
		if game.down() == 0 and game._pins.all(func(pin: Dictionary) -> bool: return pin["is"] == 0):
			break
	for i in 60:
		await tree.physics_frame
	dev._check(game.down() == 0 and game.ball.global_position.distance_to(game.to_global(Vector3(0.06, 0.0, -1.05))) < 1.3, "and get up again, and the ball is back (%.1f m from its place)" % game.ball.global_position.distance_to(game.to_global(Vector3(0.06, 0.0, -1.05))))
	# Under the wind chimes and past the windmill: they feel it.
	var chimes := Props.make("wind_chimes")
	_put(world, chimes, world.around(spot, Vector2(-5.0, 1.0)), world.around(spot, Vector2(-5.0, 20.0)))
	chimes.position += chimes.position.normalized() * 1.75
	var mill := Props.make("windmill")
	_put(world, mill, world.around(spot, Vector2(-4.5, -1.0)), world.around(spot, Vector2(-4.5, 20.0)))
	player.place(world.around(spot, Vector2(-5.0, 3.0)), world.around(spot, Vector2(-5.0, 0.0)))
	for i in 50:
		await tree.physics_frame
	var swung := 0.0
	var spun := 0.0
	for i in 5:
		await _walk(tree, player, planet_ground(world, world.around(spot, Vector2(-5.0, -4.0))), 14, false)
		swung = maxf(swung, absf(chimes.get_node("Chimes")._swing))
		spun = maxf(spun, mill.get_node("Turning")._extra)
	dev._check(swung > 0.05 and spun > 2.0, "wind chimes swing and a windmill whirls when she runs by (%.2f, %.1f)" % [swung, spun])
	# Chalk lies on the real ground.
	var drawing: Node3D = Props.chalk(world, "hopscotch", world.around(spot, Vector2(3.0, -1.0)), world.around(spot, Vector2(3.0, -20.0)))
	_staged.append(drawing)
	var worst := 0.0
	for p: Vector3 in ((drawing as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		var at := drawing.position + p
		worst = maxf(worst, absf(at.length() - planet_ground(world, at).length() - 0.014))
	dev._check(worst < 0.004, "chalk lies on the ground with all its bumps (%.4f)" % worst)
	# Washing hangs between any two points, for one draw.
	var line: Node3D = Props.washing(Vector3(0.0, 1.4, 0.0), Vector3(5.0, 1.6, 0.0), 0.2)
	var draws := [0, 0]
	Props._count(line, draws)
	dev._check(draws[0] == 1 and draws[1] < 2500, "five metres of washing: %d draw, %d triangles" % draws)
	line.free()
	_clear()
	player.place(world.village(Vector2(0.0, 9.0)), world.village(Vector2.ZERO))
	await tree.physics_frame


# ------------------------------------------------------------ a whole place

func _furnishing(dev: Node, space: Node) -> void:
	var world: Node3D = space.here
	var began := Time.get_ticks_usec()
	var set_out: RefCounted = _corner(world, world.FIELD_AT)
	var took := (Time.get_ticks_usec() - began) / 1000.0
	var draws := [0, 0]
	Props._count(set_out._all, draws)
	dev._check(draws[0] <= 5, "%d things together: %d draws, %d triangles, %.0f ms" % [_corner_size, draws[0], draws[1], took])
	var seats := 0
	for node in dev.get_tree().get_nodes_in_group("interactable"):
		if set_out._all.is_ancestor_of(node):
			seats += 1
	dev._check(seats >= 3, "one can still sit there (%d)" % seats)
	_clear()
	await dev.get_tree().process_frame
	# Lamps: real lights here, painted pools in the browser, and by day neither.
	for painted: bool in [false, true]:
		var before: bool = Lit.painted
		Lit.painted = painted
		var start := Time.get_ticks_usec()
		_lamps(world, Vector2(-32.0, 0.0))
		var spent := (Time.get_ticks_usec() - start) / 1000.0
		var night := [_staged[0].find_children("*", "OmniLight3D", true, false).size() + _staged[1].find_children("*", "OmniLight3D", true, false).size(),
				_staged[0].find_children("Pool*", "MeshInstance3D", true, false).size() + _staged[1].find_children("Pool*", "MeshInstance3D", true, false).size()]
		dev._check(night[0] == (0 if painted else 3) and night[1] == (3 if painted else 0), "%s light the ground at night %s (%.1f ms)" % ["painted pools" if painted else "real lamps", night, spent])
		_clear()
		await dev.get_tree().process_frame
		Lit.painted = before
	var own := Node3D.new()
	Props.shine(own, Vector3(0.0, 1.5, 0.0), 3.2, {"lit": "painted"})
	_put(world, own, world.night(Vector2(-32.0, 6.0)), world.night(Vector2(-32.0, 20.0)))
	dev._check(own.find_child("Pool", true, false) != null and own.find_children("*", "OmniLight3D", true, false).is_empty(), "a thing of one's own can shine too")
	_clear()
	await dev.get_tree().process_frame
	var by_day := Props.make("lamp")
	_put(world, by_day, world.village(world.FIELD_AT), world.around(world.FIELD_AT, Vector2(0.0, 20.0)))
	dev._check(by_day.get_node("Light").get_child_count() == 0, "a lamp costs nothing by day")
	_clear()
	await dev.get_tree().process_frame


# ------------------------------------------------------------ pictures

func stage(dev: Node, space: Node, word: String) -> void:
	var world: Node3D = space.here
	var player = space.player
	var words := word.split(",")
	_clear()
	var spot: Vector2 = world.FIELD_AT
	if words[0] in ["sit", "edge", "boat"]:
		player.girl.set_look({"kind": "boy"} if words.size() > 4 and words[4] == "boy" else {})
	match words[0]:
		"camp":
			_camp(world, Vector2(-13.0, -8.4))
		"skittles":
			# She has just run into the ball: skittles,SECONDS,side (or "front": near, and nobody has touched them)
			var game := Props.make("skittles", {}, {"rolls": true})
			_put(world, game, world.village(spot), world.around(spot, Vector2(0.0, 20.0)))
			player.place(world.around(spot, Vector2(-0.12, 3.2)), world.village(spot))
			await dev.get_tree().create_timer(0.3).timeout
			if words.size() > 2:
				# Seen from the side.
				var middle: Vector3 = world.planet.ground_point(world.village(spot)) + world.village(spot) * 0.3
				var eye: Vector3 = world.planet.ground_point(world.around(spot, Vector2(3.0, 0.6))) + world.village(spot) * 1.5
				if words[2] == "front":
					eye = world.planet.ground_point(world.around(spot, Vector2(0.5, 2.1))) + world.village(spot) * 0.75
					player.place(world.around(spot, Vector2(0.9, 0.2)), world.around(spot, Vector2(0.0, 0.2)))
				player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), eye).looking_at(middle, world.village(spot)), 0.05)
				if words[2] == "front":
					await dev.get_tree().create_timer(float(words[1])).timeout
					return
			await _walk(dev.get_tree(), player, world.planet.ground_point(world.around(spot, Vector2(-0.10, 0.9))), 36, false)
			if words.size() > 1:
				await dev.get_tree().create_timer(float(words[1])).timeout
			return
		"tower":
			# The lamp of the lighthouse where it belongs: on a tower (a bare one, only to look at the light): tower,HOW HIGH
			var tower := MeshInstance3D.new()
			var tube := CylinderMesh.new()
			tube.height = float(words[1]) if words.size() > 1 else 7.0
			tube.top_radius = 0.75
			tube.bottom_radius = 1.25
			tower.mesh = tube
			tower.material_override = preload("res://scripts/mat.gd").pair(Pal.CREAM)
			var foot: Vector3 = world.night(Vector2(-15.0, -20.0))
			_all_staged(world, _placed(world, Node3D.new(), foot, world.night(Vector2.ZERO)))
			var stand: Node3D = _staged.back()
			tower.position.y = tube.height * 0.5
			stand.add_child(tower)
			var lamp := Props.make("lighthouse_lamp")
			lamp.position.y = tube.height
			lamp.scale = Vector3.ONE * 1.5
			stand.add_child(lamp)
		"sit":
			var thing := Props.make(words[1])
			_put(world, thing, world.village(spot), world.around(spot, Vector2(0.0, -20.0)))
			player.place(world.around(spot, _beside(words[1])), world.village(spot))
			await dev.get_tree().create_timer(0.3).timeout
			var rest := _rest_of(thing, player.global_position)
			rest.interact(player)
			if words.size() > 3:
				await dev.get_tree().create_timer(float(words[3])).timeout
			_watch(player, words[2] if words.size() > 2 else "side", rest, thing)
			await dev.get_tree().create_timer(1.2).timeout
		"row":
			# Side by side with a small step between them, whatever their size, and turned a little.
			var x := 0.0
			var places := []
			for i in range(1, words.size()):
				var half := maxf(Props.size(words[i]).size.x * 0.5, 0.12)
				places.append(x + half)
				x += half * 2.0 + 0.45
			for i in range(1, words.size()):
				var node := Props.make(words[i], {}, {"open": true})
				var hung := Props.size(words[i]).position.y < -0.13 and not words[i].begins_with("buoy")
				var at: Vector3 = world.around(spot, Vector2(places[i - 1] - (x - 0.45) * 0.5, 0.0))
				_put(world, node, at, world.around(spot, Vector2(-5.0, 20.0)))
				if hung or words[i] == "buoys":
					node.position += at * (0.35 - Props.size(words[i]).position.y)
		"corner":
			_corner(world, spot)
		"yard":
			_yard(world, spot)
		"play":
			_play(world, spot)
		"shore":
			_shore(world)
		"jetty":
			_lake_jetty(world, float(words[1]) if words.size() > 1 else 1.4, {"head": float(words[2])} if words.size() > 2 else {})
		"edge":
			# On the edge of the jetty, seen as "sit": edge,NUMBER OF THE SEAT,side,0.3,boy
			var out := _lake_jetty(world)
			await dev.get_tree().create_timer(0.1).timeout
			var rim: Node3D = out.get_node("Rest")
			var seat := int(words[1])
			for i in (rim.seats as Array).size():
				if i != seat:
					rim.taken[i] = true
			player.place((out.end() as Transform3D).origin.normalized(), world.village(world.LAKE_AT))
			player.global_position = (out.end() as Transform3D).origin
			await dev.get_tree().create_timer(0.4).timeout
			rim.interact(player)
			await dev.get_tree().create_timer(float(words[3]) if words.size() > 3 else 0.3).timeout
			_watch(player, words[2], rim, rim)
			await dev.get_tree().create_timer(1.2).timeout
		"boat":
			# In the rowing boat at its mooring, seen as "sit": boat,NUMBER OF THE SEAT,side,0.3,boy
			_shore(world)
			var hull: Node3D = _staged.filter(func(n: Node3D) -> bool: return n.name == "Afloat")[0]
			var bench: Node3D = _rest_of(hull)
			for i in (bench.seats as Array).size():
				if i != int(words[1]):
					bench.taken[i] = true
			var deck: Transform3D = _staged[0].end()
			player.place(deck.origin.normalized(), world.village(world.LAKE_AT))
			player.global_position = deck.origin
			await dev.get_tree().create_timer(0.4).timeout
			bench.interact(player)
			await dev.get_tree().create_timer(float(words[3]) if words.size() > 3 else 0.3).timeout
			_watch(player, words[2], bench, bench)
			await dev.get_tree().create_timer(0.3).timeout
		"square":
			_square(world, spot)
		"fences":
			var y := -5.0
			for kind: String in ["stone", "woven", "log", "rail", "picket"]:
				var line := []
				for x: float in [-7.0, -4.0, 0.0, 3.0, 7.0]:
					line.append(world.around(spot, Vector2(x, y - 0.10 * x * x * 0.35)))
				_staged.append(Props.fence(world, kind, line, [world.around(spot, Vector2(1.2, y))]))
				y += 2.3
		"bends":
			# One of a kind (or of two), with a soft bend, a sharp one, and round a corner.
			for i in range(1, words.size()):
				var line := []
				for at: Vector2 in [Vector2(-6.5, 0.6), Vector2(-4.5, 0.1), Vector2(-2.0, 0.0), Vector2(1.0, 0.45), Vector2(3.5, -0.6), Vector2(3.2, -4.5), Vector2(-1.0, -5.0)]:
					line.append(world.around(spot, at + Vector2(0.0, (i - 1) * 2.4)))
				_staged.append(Props.fence(world, words[i], line))
		"strings":
			_strings(world, spot)
		"evening":
			_evening(world, Vector2(-13.0, -5.0))
		"lamps":
			_lamps(world, Vector2(float(words[1]), float(words[2])), words.size() > 3)
		"pools":
			# The same with painted light, as in the browser.
			Lit.painted = true
			_lamps(world, Vector2(float(words[1]), float(words[2])), words.size() > 3)
	await dev.get_tree().create_timer(0.3).timeout


## The camera stands still beside her while she sits.
func _watch(player: Node3D, from: String, rest: Node3D, thing: Node3D) -> void:
	if from == "free":
		return
	var there: Transform3D = rest._place_of(rest._at)
	var up := there.origin.normalized()
	var ways := {"side": Vector3(1.0, 0.15, -0.12), "front": Vector3(0.18, 0.2, -1.0), "back": Vector3(0.3, 0.45, 1.0), "corner": Vector3(0.8, 0.45, -0.8), "top": Vector3(0.05, 1.0, -0.3)}
	var way: Vector3 = there.basis * (ways[from] as Vector3).normalized()
	var middle := thing.global_position + up * 0.42 if from in ["corner", "back"] else there.origin + up * 0.12
	var far := 2.1 if from in ["side", "front", "top"] else 3.4
	player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), middle + way * far).looking_at(middle, up), 0.05)


var _corner_size := 0

## A corner of a market, made with Props.start().
func _corner(world: Node3D, spot: Vector2) -> RefCounted:
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	var south: Vector3 = world.around(spot, Vector2(0.0, 30.0))
	var things := [
		["market_stall:fruit", Vector2(0.0, -2.2), 0.0], ["crate:apples", Vector2(-1.35, -1.55), 12.0], ["crate:cabbages", Vector2(-1.72, -2.05), -18.0],
		["barrel:apples", Vector2(1.5, -1.9), 0.0], ["sack:flour", Vector2(1.95, -1.4), 20.0], ["sack", Vector2(2.25, -1.8), -30.0],
		["basket:berries", Vector2(1.42, -1.22), 60.0], ["cafe_set", Vector2(-3.4, 0.6), 30.0], ["market_umbrella", Vector2(-4.1, 0.1), 0.0],
		["flower_bucket", Vector2(-1.1, -1.05), 0.0], ["bench", Vector2(3.3, 0.7), -50.0], ["planter_box", Vector2(4.2, -0.2), -60.0], ["picnic_table:cloth", Vector2(-0.4, 2.0), 20.0],
	]
	_corner_size = things.size() + 4
	var table: Node3D
	for thing: Array in things:
		var node := set_out.put(thing[0], world.around(spot, thing[1]), south, {"turn": thing[2]})
		if thing[0] == "picnic_table:cloth":
			table = node
	set_out.on(table, "strawberry_cake", Vector2(-0.22, 0.05), 20.0)
	set_out.on(table, "juice", Vector2(0.18, -0.08), -40.0)
	set_out.on(table, "buns", Vector2(0.52, 0.10))
	set_out.on(table, "plates", Vector2(-0.58, -0.10))
	set_out.finish()
	return set_out


## A farm yard and a garden.
func _yard(world: Node3D, spot: Vector2) -> void:
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	var south: Vector3 = world.around(spot, Vector2(0.0, 30.0))
	for thing: Array in [
		["scarecrow", Vector2(1.5, -3.6), 0.0], ["row", Vector2(0.4, -2.6), 0.0], ["row:cabbage", Vector2(0.4, -1.85), 0.0], ["row:carrot", Vector2(0.4, -1.1), 0.0],
		["row:strawberry", Vector2(2.4, -2.6), 0.0], ["row:pumpkin", Vector2(2.4, -1.85), 0.0], ["row:cabbage", Vector2(2.4, -1.1), 180.0], ["bean_poles", Vector2(4.2, -2.8), 0.0],
		["compost", Vector2(5.9, -2.6), -14.0], ["watering_can", Vector2(-0.75, -1.2), 60.0], ["spade", Vector2(3.55, -1.7), 20.0], ["beehives", Vector2(-3.0, -3.4), 12.0],
		["haystack", Vector2(-6.3, -1.6), 20.0], ["hay_pole", Vector2(-7.6, 0.6), 0.0], ["hay_bales", Vector2(-4.6, 1.5), 24.0], ["hay_bale:round", Vector2(-6.4, 2.6), -30.0],
		["milk_stand", Vector2(6.8, 0.4), -34.0], ["bucket:milk", Vector2(5.7, 1.0), 0.0], ["trough:feed", Vector2(4.6, 3.6), 10.0], ["clothes_line", Vector2(2.6, 1.6), 0.0],
		 ["bird_bath", Vector2(-0.3, 1.0), 0.0], ["gnome_cat", Vector2(-0.7, 2.8), -20.0], ["sundial", Vector2(-3.0, 0.2), 0.0], ["cat_house", Vector2(-4.0, 4.4), 36.0],
		["birdhouse:post", Vector2(-2.9, 3.0), 0.0], ["tool_rack", Vector2(0.6, 4.2), 0.0], ["bucket:water", Vector2(-0.6, 4.4), 0.0], ["milk_churn", Vector2(2.2, 4.4), 0.0],
	]:
		set_out.put(thing[0], world.around(spot, thing[1]), south, {"turn": thing[2]})
	# Wind chimes hang in the arch of roses.
	set_out.on(set_out.put("rose_arch", world.around(spot, Vector2(-1.7, 2.2)), south), "wind_chimes", Vector3(0.0, 1.98, 0.0))
	set_out.finish()


## What one plays with and wonders at.
func _play(world: Node3D, spot: Vector2) -> void:
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	var south: Vector3 = world.around(spot, Vector2(0.0, 30.0))
	var table := set_out.put("cafe_table", world.around(spot, Vector2(-3.9, 1.7)), south)
	set_out.on(table, "globe", Vector2(0.02, 0.0), 0.0)
	for thing: Array in [
		["kite", Vector2(-1.2, -2.2), 180.0], ["balloons", Vector2(-2.8, 0.4), 0.0], ["hoop", Vector2(-4.9, -0.4), 0.0], ["easel", Vector2(3.6, 0.2), -20.0], ["telescope", Vector2(5.2, -1.2), 130.0],
		["treasure_chest", Vector2(0.0, 2.6), 14.0], ["map", Vector2(1.05, 3.1), 0.0], ["map:rolled", Vector2(0.8, 2.4), 60.0], ["windmill", Vector2(-1.5, 2.0), 10.0], ["windmill", Vector2(-1.75, 2.25), -20.0], ["wind_spinner", Vector2(4.6, 1.6), 30.0],
		["kite:lying", Vector2(-2.6, 3.4), 40.0],
	]:
		var node := set_out.put(thing[0], world.around(spot, thing[1]), south, {"turn": thing[2]})
		if thing[0] == "treasure_chest":
			node.open()
	set_out.finish()
	for thing: Array in [["ball", Vector2(2.3, 2.4)], ["beach_ball", Vector2(2.9, 2.9)], ["skittles", Vector2(2.0, 0.2)]]:
		_put(world, Props.make(thing[0], {}, {"rolls": true}), world.around(spot, thing[1]), south)
	for thing: Array in [["hopscotch", Vector2(-6.0, 2.6)], ["cat", Vector2(-0.4, 4.6)], ["sun", Vector2(1.4, 4.5)], ["rocket", Vector2(3.0, 4.4)], ["flower", Vector2(-1.9, 4.9)], ["fish", Vector2(4.5, 4.2)]]:
		_staged.append(Props.chalk(world, thing[0], world.around(spot, thing[1]), world.around(spot, thing[1] + Vector2(0.0, -20.0))))


## A beach with a jetty, boats and a camp.
func _shore(world: Node3D) -> void:
	var jetty := _lake_jetty(world)
	var lake: Vector2 = world.LAKE_AT
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	var out: Vector3 = world.village(lake)
	for thing: Array in [
		["beach_spot", Vector2(-13.6, -4.4), 0.0], ["sand_castle", Vector2(-13.2, -6.6), 20.0], ["life_ring:post", Vector2(-12.6, -8.9), 180.0], ["canoe", Vector2(-12.0, -10.6), 60.0], ["surfboards", Vector2(-15.8, -2.6), 180.0],
		["net_rack", Vector2(-13.4, -12.2), 200.0], ["fish_trap", Vector2(-14.6, -11.0), 40.0], ["tent:open", Vector2(-18.2, -8.4), 0.0], ["tent:tipi", Vector2(-18.4, -11.8), 10.0], ["kettle_tripod", Vector2(-16.0, -8.6), 0.0],
		["fire_ring", Vector2(-16.0, -8.6), 0.0], ["chopping_block", Vector2(-16.4, -10.6), 0.0], ["backpack", Vector2(-16.6, -7.2), 40.0], ["sleeping_bag", Vector2(-15.2, -7.2), 90.0],
	]:
		set_out.put(thing[0], world.around(lake, thing[1]), out, {"turn": thing[2]})
	set_out.finish()
	_staged.append(Props.afloat(world, "rowing_boat:oars", world.around(lake, Vector2(-5.2, -3.9)), world.around(lake, Vector2(-7.0, -4.6)), {"tie": jetty}))
	_staged.append(Props.afloat(world, "buoy", world.around(lake, Vector2(-1.0, -3.0)), world.around(lake, Vector2(-12.0, -8.0))))
	_staged.append(Props.afloat(world, "toy_boat", world.around(lake, Vector2(-7.4, -7.0)), world.around(lake, Vector2(-7.4, -3.0)), {"tie": jetty}))
	var chair := Props.make("lighthouse_lamp")
	chair.transform = (jetty.end() as Transform3D).translated_local(Vector3(0.0, 0.0, 0.1)).scaled_local(Vector3.ONE * 0.8)
	jetty.add_child(chair)


## A camp where it is always night, and the lamp of a lighthouse.
func _camp(world: Node3D, spot: Vector2) -> void:
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	var middle: Vector3 = world.night(spot)
	var south: Vector3 = world.night(spot + Vector2(0.0, 20.0))
	for thing: Array in [["tent:open", Vector2(-2.3, -1.0), 20.0], ["tent:tipi", Vector2(2.6, -1.4), -16.0], ["kettle_tripod", Vector2(0.2, 0.0), 0.0], ["fire_ring", Vector2(0.2, 0.0), 0.0],
			["bench:log", Vector2(0.3, -1.5), 0.0], ["backpack", Vector2(1.3, 0.4), 30.0], ["gnome_cat", Vector2(-1.0, 0.7), 10.0], ["chopping_block", Vector2(3.0, 0.7), 0.0]]:
		set_out.put(thing[0], world.night(spot + thing[1]), south, {"turn": thing[2]})
	set_out.finish()
	_all_staged(world, _placed(world, Props.make("lighthouse_lamp"), world.night(spot + Vector2(-0.6, -4.4)), middle))


func _placed(world: Node3D, node: Node3D, dir: Vector3, toward: Vector3) -> Node3D:
	node.transform = Transform3D(world.planet.upright_basis(dir, toward), world.planet.ground_point(dir))
	return node


## A small square with all that belongs to one.
func _square(world: Node3D, spot: Vector2) -> void:
	var planet: Node3D = world.planet
	var middle: Vector3 = world.village(spot)
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	set_out.put("fountain", middle, world.around(spot, Vector2(0.0, 20.0)))
	var poles: Array[Vector3] = []
	for k in 5:
		var a := (k + 0.5) / 5.0 * TAU
		var at: Vector3 = world.around(spot, Vector2(sin(a), cos(a)) * 5.6)
		set_out.put("pole", at, middle)
		poles.append(planet.ground_point(at) + at * 2.42)
	for k in 5:
		var string: Node3D = Props.bunting(poles[k], poles[(k + 1) % 5], 0.55) if k % 2 == 0 else Props.lights(poles[k], poles[(k + 1) % 5], 0.6)
		_all_staged(world, string)
	for k in 4:
		var a := (k + 0.5) / 4.0 * TAU
		set_out.put(["bench", "bench:cat"][k % 2], world.around(spot, Vector2(sin(a), cos(a)) * 3.5), middle)
	set_out.put("clock_post", world.around(spot, Vector2(-4.4, -2.0)), middle)
	set_out.put("lamp", world.around(spot, Vector2(4.4, -2.0)), middle)
	set_out.put("notice_board", world.around(spot, Vector2(-5.6, 0.6)), middle)
	set_out.stand(Props.signpost([["Maatila", world.village(world.FARM_AT)], ["Puisto", world.village(world.PARK_AT)], ["Järvi", world.village(world.LAKE_AT)]]), world.around(spot, Vector2(4.2, 2.6)), middle, 0.3)
	set_out.finish()


## Lamps and lanterns, on the side of the planet where it is always night (n:-13,-5).
func _evening(world: Node3D, spot: Vector2) -> void:
	var planet: Node3D = world.planet
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	var south: Vector3 = world.night(spot + Vector2(0.0, 20.0))
	var last := Vector3.ZERO
	for k in 3:
		var at: Vector3 = world.night(spot + Vector2(-3.4 + 3.4 * k, -1.8 - (k % 2) * 0.6))
		set_out.put("pole", at, south)
		var top: Vector3 = planet.ground_point(at) + at * 2.42
		if k > 0:
			_all_staged(world, Props.lights(last, top, 0.45))
		last = top
	set_out.put("lamp", world.night(spot + Vector2(4.4, -0.8)), south)
	var table := set_out.put("cafe_table:cloth", world.night(spot + Vector2(-1.2, -0.2)), south)
	set_out.put("cafe_chair", world.night(spot + Vector2(-1.95, 0.0)), world.night(spot + Vector2(-1.2, -0.2)))
	set_out.on(table, "teapot", Vector2(0.10, -0.05), 40.0)
	set_out.on(table, "cookies", Vector2(-0.14, 0.08))
	set_out.put("bench:cat", world.night(spot + Vector2(1.6, -0.6)), south)
	set_out.put("market_stall:fruit", world.night(spot + Vector2(-4.6, 0.6)), world.night(spot + Vector2(0.0, 3.0)))
	set_out.put("clock_post", world.night(spot + Vector2(3.1, -1.6)), south)
	var floor_: Vector3 = world.night(spot + Vector2(0.4, 0.5))
	set_out.put("lantern", floor_, south, {"lift": 0.32})
	set_out.finish()


## Everything that shines, somewhere on the night side (metres from the night town), or anywhere (metres from the village).
func _lamps(world: Node3D, spot: Vector2, from_village := false) -> void:
	var place := func(at: Vector2) -> Vector3: return world.village(at) if from_village else world.night(at)
	var south: Vector3 = place.call(spot + Vector2(0.0, 20.0))
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	set_out.put("lamp", place.call(spot + Vector2(-3.0, 0.0)), south)
	set_out.put("lantern", place.call(spot + Vector2(0.2, 1.4)), south, {"lift": 0.32})
	set_out.put("bench", place.call(spot + Vector2(-1.2, -0.4)), south)
	var ends := []
	for x: float in [2.0, 7.5]:
		var at: Vector3 = place.call(spot + Vector2(x, 0.0))
		set_out.put("pole", at, south)
		ends.append(world.planet.ground_point(at) + at * 2.42)
	_all_staged(world, Props.lights(ends[0], ends[1], 0.45))
	set_out.finish()


func _strings(world: Node3D, spot: Vector2) -> void:
	var planet: Node3D = world.planet
	var set_out := Props.start(world)
	_staged.append(set_out._all)
	var last := Vector3.ZERO
	for k in 4:
		var at: Vector3 = world.around(spot, Vector2(-4.5 + 3.0 * k, -1.0 - (k % 2) * 2.0))
		set_out.put("pole", at, world.village(spot))
		var top: Vector3 = planet.ground_point(at) + at * 2.42
		if k > 0:
			_all_staged(world, Props.bunting(last, top, 0.4) if k % 2 == 1 else Props.lights(last, top, 0.45))
		last = top
	set_out.finish()


func _all_staged(world: Node3D, node: Node3D) -> void:
	world.add_child(node)
	_staged.append(node)


func _put(world: Node3D, node: Node3D, dir: Vector3, toward: Vector3) -> void:
	world.stand(node, dir, toward)
	_staged.append(node)


## The seats under `node`; if there are several, the nearest to `from`.
func _rest_of(node: Node, from := Vector3.INF) -> Node3D:
	var best: Node3D = null
	for rest in node.find_children("*", "Node3D", true, false) + [node]:
		if rest.has_signal("sat") and (best == null or (from != Vector3.INF and rest.reach_distance(from) < best.reach_distance(from))):
			best = rest
	return best


static func planet_ground(world: Node3D, at: Vector3) -> Vector3:
	return world.planet.ground_point(at.normalized())


static func _clear() -> void:
	for node in _staged:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.queue_free()
	_staged.clear()
