extends RefCounted
## The night side and the two railways: the trains, their wagons and their stations.


## For pictures. The word is a few settings with "/" between them:
##   train=1 or 2      which railway (1 on the ground, 2 on the high bridge)
##   go=RADIANS        puts that train there and stops it (0 the day station, 3.1416 the night station)
##   by=engine|wagon|station0|station1|nX,Y   (nX,Y: that spot of the night town, x east, z south) what `eye` and `see` are measured from
##   eye=X,Y,Z         where the camera is, in metres (x to the right, y up, -z ahead)
##   see=X,Y,Z         what it looks at
##   fov=DEGREES
##   roll=SPEED        the train runs at this speed (metres a second)
##   sit               she sits in the wagon; in=X,Z: she stands in it there
##   spot=0..3         ...leaning out of the left window, on the left or the right seat, leaning out to the right
##   yaw=DEG, tilt=DEG which way the camera looks, against the way the train goes (90 is to the right)
##   secs=S            how long to wait before the picture
##   hide              she is not in the picture
##   choir=N           she conducts the frogs, and number N sings
##   lantern=SECONDS   she holds a lantern (0), or has let it go so many seconds ago
##   star=NAME, joined=N  the window of the telescope with that picture, N lines of it drawn
##   hedgehog=METRES   close to the lamplighter, so far along her round
##   meteor=METRES    close to the meteor, from so far away
##   gate=0|1, lit=N   she stands by the tunnel of branches (0 into the night, 1 into the morning), N of its arches shine;
##                     by=gate measures from its middle (-z the way the train goes); ride=SECONDS: she rides through it
##   crater=story|dust its crater by the square, with the stone or with stardust
##   most=METRES      prints what has the most triangles so near to her
##   count             prints how many shapes and triangles the trains and the town have
##   signs             all star pictures are ready and stand in the sky
func stage(dev: Node, space: Node, word: String) -> void:
	var set := {}
	for part in word.split("/", false):
		var pair := part.split("=", true, 1)
		set[pair[0]] = pair[1] if pair.size() > 1 else ""
	var land: Node = space.here
	var train: Node3D = land.get_node("BridgeTrain" if set.get("train", "1") == "2" else "Train")
	if set.has("go"):
		train.jump_to(float(set["go"]))
		train.freeze(true)
	if set.has("roll"):
		train.freeze(false)
		train.at_station = false
		train.speed = float(set["roll"])
	var gate: Node3D = null
	if set.has("gate"):
		gate = train.gates[int(set["gate"])]
		var there: float = gate._along[4]
		if set.has("ride"):
			train.jump_to(there - 16.0 / train._r)
			train.freeze(false)
			train.at_station = false
			train.speed = train._top_speed
		else:
			space.player.place(train._spot(there - 13.0 / train._r, 3.0), train._spot(there, 0.0))
			for i in int(set.get("lit", "0")):
				gate._goal[i] = 1.0
			gate._quiet = -100.0
			gate.lit = 1
	if set.has("sit") or set.has("in"):
		var at := set.get("in", "0,0").split(",") as PackedStringArray
		space.player.global_transform = train._wagon.global_transform * Transform3D(Basis(), Vector3(float(at[0]), 0.66, float(at[1])))
		space.player.facing = -train._wagon.global_basis.z
		await dev.get_tree().physics_frame
		space.player.rig.snap_to(space.player)
	if set.has("sit"):
		train.interact(space.player)
		if set.has("spot"):
			train._ride._go(int(set["spot"]))
			train._ride._turn_time = 0.0
	if set.has("ride"):
		await dev.get_tree().create_timer(float(set["ride"])).timeout
	if set.has("choir"):
		var choir: Node3D = land.get_node("FrogChoir")
		choir.interact(space.player)
		await dev.get_tree().create_timer(1.4).timeout
		choir._sound(int(set["choir"]))
	if set.has("lantern"):
		var festival: Node3D = land.get_node("LanternFestival")
		festival.carry(space.player)
		await dev.get_tree().create_timer(0.6).timeout
		if float(set["lantern"]) > 0.0:
			festival.let_go()
			await dev.get_tree().create_timer(float(set["lantern"])).timeout
	if set.has("star"):
		var many := int(set.get("joined", "0"))
		Game.page_requested.emit("res://scripts/ui_stars.gd", {"sign": set["star"]})
		await dev.get_tree().create_timer(0.3).timeout
		var page: Control = (dev.get_tree().root.find_child("Hud", true, false) as Node)._page
		for i in many:
			if not page._is_ready():
				page._join()
		await dev.get_tree().create_timer(2.0).timeout
	if set.has("hedgehog"):
		var it: Node3D = land.get_node("Lamplighter")
		it._gone = float(set["hedgehog"])
		await _look_at(dev, space, it._body, Vector3(1.0, 0.62, -1.0), Vector3(0.0, 0.2, 0.35))
	if set.has("meteor"):
		var rock: Node3D = land.get_node("Meteor")
		if rock.state != rock.State.FLYING:
			rock.spawn()
		await dev.get_tree().create_timer(0.3).timeout
		await _look_at(dev, space, rock, Vector3(2.6, -1.2, float(set["meteor"])), Vector3.ZERO)
	if set.has("crater"):
		# crater=story or crater=dust, where the album line says she looks: 3 m ahead of her
		var rock: Node3D = land.get_node("Meteor")
		rock.story = set["crater"] == "story"
		rock.state = rock.State.CRASHED
		rock._lies_at = land.night(Vector2(-1.5, 3.2))
		rock._make_crater()
	if set.has("count"):
		for part: String in ["Train", "BridgeTrain", "NightTown", "Observatory", "Lamplighter", "steam train", "tram"]:
			# (The trains alone, without what stands along the line.)
			var node: Node = {"steam train": land.get_node("Train")._engine, "tram": land.get_node("BridgeTrain")._engine}.get(part, null)
			if node == null:
				node = land.find_child(part, true, false)
			var own := [0, 0]
			for shape: Node in node.find_children("*", "GeometryInstance3D", true, false) if node != null else []:
				var mesh: Mesh = shape.multimesh.mesh if shape is MultiMeshInstance3D else (shape.mesh if shape is MeshInstance3D else null)
				if mesh != null and shape.is_visible_in_tree():
					own[0] += mesh.get_surface_count()
					own[1] += mesh.get_faces().size() / 3
			if part in ["steam train", "tram"]:
				var other: Node3D = land.get_node("Train" if part == "steam train" else "BridgeTrain")._wagon
				for shape: Node in other.find_children("*", "MeshInstance3D", true, false):
					if shape.mesh != null and shape.is_visible_in_tree():
						own[0] += shape.mesh.get_surface_count()
						own[1] += shape.mesh.get_faces().size() / 3
			print("photo: ", part, " ", own[0], " shapes, ", own[1], " triangles")
	if set.has("most"):
		# What costs most within so many metres of her: triangles of each shape, added up by the names above it.
		var sums := {}
		for shape: Node in land.find_children("*", "GeometryInstance3D", true, false):
			if not shape.is_visible_in_tree():
				continue
			var mesh: Mesh = null
			var many := 1
			if shape is MultiMeshInstance3D and shape.multimesh != null:
				mesh = shape.multimesh.mesh
				many = shape.multimesh.instance_count if shape.multimesh.visible_instance_count < 0 else shape.multimesh.visible_instance_count
			elif shape is MeshInstance3D:
				mesh = shape.mesh
			var spot: Vector3 = (shape.global_transform * shape.get_aabb()).get_center()
			if mesh == null or spot.distance_to(space.player.global_position) > float(set["most"]):
				continue
			if shape.visibility_range_end > 0.0 and spot.distance_to(space.player.global_position) > shape.visibility_range_end:
				continue
			var name_ := String(land.get_path_to(shape)).get_slice("/", 0) + ("*" if shape.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "") + ("" if many == 1 else " x")
			var sum: Array = sums.get_or_add(name_, [0, 0])
			for k in mesh.get_surface_count():
				sum[0] += many * (mesh.surface_get_array_index_len(k) if mesh is ArrayMesh and mesh.surface_get_array_index_len(k) > 0 else mesh.get_faces().size()) / 3
				sum[1] += 1
		var names := sums.keys()
		names.sort_custom(func(a: String, b: String) -> bool: return sums[a][0] > sums[b][0])
		for name_: String in names.slice(0, 28):
			print("photo: ", sums[name_][0] / 1000, " k in ", sums[name_][1], "  ", name_)
	if set.has("signs"):
		Game.extra["stars"] = (load("res://scripts/night/star_signs.gd").SIGNS as Dictionary).keys()
		land.get_node("StarSigns")._look()
	if set.has("hide"):
		space.player.visible = false
	if set.has("eye"):
		var eye := _three(set["eye"])
		var see := _three(set.get("see", "0,1,0"))
		var by: String = set.get("by", "wagon")
		var frame := func() -> Transform3D:
			if by == "engine":
				return train._engine.global_transform
			if by.begins_with("n") and by.contains(","):
				var spot := by.substr(1).split(",")
				var here_ := Vector2(float(spot[0]), float(spot[1]))
				var dir: Vector3 = land.night(here_)
				return Transform3D(land.planet.upright_basis(dir, land.night(here_ + Vector2(0.0, -3.0))), land.planet.ground_point(dir))
			if by == "gate":
				return train._on_track(gate._along[4], 0.0)
			if by.begins_with("station"):
				var which := int(by.right(1))
				var at: Vector3 = train._station_spot(which, 0.0, 0.0)
				var toward: Vector3 = train._station_spot(which, 0.0, 1.0)
				return Transform3D(land.planet.upright_basis(at, toward), at * train._r)
			return train._wagon.global_transform
		space.player.rig.show_from(func() -> Transform3D:
			var at: Transform3D = frame.call()
			return Transform3D(Basis(), at * eye).looking_at(at * see, (at * eye).normalized()), 0.01)
		if set.has("fov"):
			space.player.rig.camera.fov = float(set["fov"])
	if set.has("yaw") or set.has("tilt"):
		if train._ride != null:
			train._ride._turn_time = 0.0
		var wagon: Basis = train._wagon.global_basis
		var a := deg_to_rad(float(set.get("yaw", "0")))
		space.player.rig.global_basis = Basis.looking_at(wagon * Vector3(sin(a), 0.0, -cos(a)), wagon.y)
		space.player.rig.pitch = deg_to_rad(float(set.get("tilt", "-8")))
	await dev.get_tree().create_timer(float(set.get("secs", "0.35"))).timeout


## The camera close to something that moves, in its own measure.
func _look_at(the_dev: Node, the_space: Node, what: Node3D, eye: Vector3, see: Vector3) -> void:
	the_space.player.rig.show_from(func() -> Transform3D:
		var at := what.global_transform.orthonormalized()
		return Transform3D(Basis(), at * eye).looking_at(at * see, at.basis.y), 0.01)
	await the_dev.get_tree().create_timer(0.4).timeout


func _three(text: String) -> Vector3:
	var parts := text.split(",")
	return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))


var dev: Node
var space: Node
var land: Node
var player


func run(the_dev: Node, the_space: Node) -> void:
	dev = the_dev
	space = the_space
	land = space.here
	player = space.player
	await _riding(land.get_node("Train"), "the steam train")
	await _riding(land.get_node("BridgeTrain"), "the tram")
	await _night_gate()
	await _bell()
	_room_under_the_bridge()
	await _town()
	await _choir_sings()
	await _lanterns_fly()
	await _stars()


## Stands her at a place of the night town (metres), looking at another.
func _night(at: Vector2, look: Vector2) -> void:
	var dir: Vector3 = land.night(at)
	await _put(Transform3D(land.planet.upright_basis(dir, land.night(look)), land.planet.ground_point(dir) + dir * 0.3))
	player.facing = -player.global_basis.z
	await _ticks(14)


## Walks her there with the stick held up, the camera behind her.
func _walk_to(at: Vector2, seconds: float) -> float:
	var goal: Vector3 = land.night(at)
	Input.action_press("move_forward")
	for i in int(seconds * 60.0):
		player.rig.global_basis = land.planet.upright_basis(player.global_position.normalized(), goal)
		await _ticks(1)
		if land.planet.arc(player.global_position.normalized(), goal) < 0.35:
			break
	Input.action_release("move_forward")
	await _ticks(10)
	return land.planet.arc(player.global_position.normalized(), goal)


## The kiosk in the moon, the stalls, and that nothing stands in the roads.
func _town() -> void:
	await _night(Vector2(0.0, 15.0), Vector2.ZERO)
	var left := await _walk_to(Vector2(0.0, 2.9), 6.0)
	dev._check(left < 0.8, "she walks through the market to the fire (%.1f m left)" % left)
	await _night(Vector2(0.62, -4.0), Vector2(0.62, -8.0))
	await _walk_to(Vector2(0.62, -7.0), 1.6)
	var shop: Node3D = land.shops["night"]
	dev._check(shop.reach_distance(player.global_position) < 0.9, "to the counter of the night kiosk (%.2f)" % shop.reach_distance(player.global_position))
	await _night(Vector2(3.6, -1.0), Vector2(12.0, -10.0))
	await _walk_to(Vector2(8.6, -3.9), 3.0)
	left = await _walk_to(Vector2(12.6, -9.8), 3.5)
	dev._check(left < 0.8, "along the road to the pool (%.1f m left)" % left)
	var had: int = Game.count("star_cookie")
	await _night(Vector2(-1.7, 9.4), Vector2(-3.0, 9.4))
	await _tap("interact")
	dev._check(Game.count("star_cookie") == had + 1, "she gets a star biscuit")
	had = Game.count("cocoa")
	await _night(Vector2(1.8, 10.9), Vector2(3.0, 10.9))
	await _tap("interact")
	dev._check(Game.count("cocoa") == had + 1, "and cocoa")


func _choir_sings() -> void:
	var choir: Node3D = land.get_node("FrogChoir")
	await _night(Vector2(12.9, -10.3), Vector2(17.0, -15.0))
	await _tap("interact")
	dev._check(choir.on and player.riding, "she conducts the frogs")
	var sung: int = choir.sung
	Input.action_press("move_left")
	await _ticks(10)
	Input.action_release("move_left")
	await _ticks(10)
	Input.action_press("move_right")
	await _ticks(10)
	Input.action_release("move_right")
	dev._check(choir.sung == sung + 2 and choir.heard() == 2, "the stick makes two of them sing (%d)" % (choir.sung - sung))
	await _tap("jump")
	dev._check(choir.sung >= sung + 5 and player.riding, "and the button all together")
	await _tap("interact")
	await _ticks(20)
	dev._check(not choir.on and not player.riding and player.is_on_floor(), "and she is done, and stands on the shore")
	dev._check(not land.planet.is_water(player.global_position.normalized()), "on dry ground")


func _lanterns_fly() -> void:
	var festival: Node3D = land.get_node("LanternFestival")
	await _night(Vector2(-1.7, 13.1), Vector2(-3.0, 13.1))
	await _tap("interact")
	dev._check(festival.has_one(), "she gets a lantern at the market")
	await _night(Vector2(0.0, 11.9), Vector2(0.0, 0.0))
	await _ticks(20)
	var young := func() -> int:
		return festival._sky.filter(func(it: Array) -> bool: return not it.is_empty() and it[0] < 3.0).size()
	var before: int = young.call()
	await _tap("interact")
	dev._check(not festival.has_one() and young.call() == before + 1, "and lets it go where she likes")
	await _ticks(150)
	dev._check(young.call() > before + 1, "others follow it")
	var hog: Node3D = land.get_node("Lamplighter")
	await _night(Vector2(6.4, -0.6), Vector2(8.6, -3.9))
	var gone: float = hog._gone
	await _ticks(420)
	dev._check(hog._gone > gone + 0.5, "the hedgehog pulls its cart from lamp to lamp")


## The observatory: she walks in, looks through the telescope and joins one picture.
func _stars() -> void:
	var tower: Node3D = land.get_node("Observatory")
	await _night(Vector2(-11.4, 2.2), Vector2(-16.6, 2.4))
	await _walk_to(Vector2(-14.7, 2.35), 2.4)
	dev._check(tower.inside, "she walks into the observatory")
	var eye: Vector3 = tower.global_transform * Vector3(-1.4, 0.32, -0.25)
	await _put(Transform3D(land.planet.upright_basis(eye.normalized(), tower.global_transform * Vector3(0.0, 1.0, 0.0)), eye))
	await _ticks(14)
	var kept: Variant = Game.extra.get("stars", [])
	Game.extra["stars"] = []
	await _tap("interact")
	var hud: Node = dev.get_tree().root.find_child("Hud", true, false)
	var page: Control = hud._page
	dev._check(is_instance_valid(page) and page.has_method("_join"), "and looks through the telescope")
	if is_instance_valid(page):
		await _ticks(10)
		for i in 40:
			if page._is_ready():
				break
			await _tap("jump")
			await _ticks(45)
		dev._check(page._is_ready() and Game.extra["stars"] == ["cat"], "she joins the first picture star by star (%d of %d)" % [page._done, page._sign()["way"].size() - 1])
		await _ticks(80)
		await _tap("jump")
		dev._check(page._ids[page._at] != "cat", "and goes on to the next")
		hud.close_window()
	await _ticks(80)
	dev._check(land.get_node("StarSigns")._shown != null and land.get_node("StarSigns")._shown.visibility_range_end == 0.0, "the picture stands in the sky")
	Game.extra["stars"] = kept
	await _night(Vector2(-8.0, 1.6), Vector2.ZERO)


func _ticks(n: int) -> void:
	for i in n:
		await dev.get_tree().physics_frame


## Puts her somewhere, standing still.
func _put(at: Transform3D) -> void:
	player.global_transform = at
	player.velocity = Vector3.ZERO
	await _ticks(3)


func _tap(action: String, ticks := 4) -> void:
	Input.action_press(action)
	await _ticks(ticks)
	Input.action_release(action)
	await _ticks(2)


## She sits by the window, looks out of both, leans out, blows the whistle, gets up; is taken away in the middle.
func _riding(train, what: String) -> void:
	train.jump_to(0.8)
	train.speed = 2.0
	var wagon: Node3D = train._wagon
	await _put(wagon.global_transform * Transform3D(Basis(), Vector3(0.0, 0.66, 0.1)))
	dev._check(train._in_wagon(), "she stands in %s" % what)
	await _ticks(20)
	dev._check(wagon._lid < 0.5, "whose roof is off so that she is seen")
	await _tap("interact")
	dev._check(player.riding and train._ride.is_on(), "she sits down by the window")
	await _ticks(40)
	var sits: Vector3 = wagon.global_transform.affine_inverse() * player.global_position
	dev._check(absf(absf(sits.x) - 0.3) < 0.1 and absf(sits.z - 0.93) < 0.15, "at one of the two (%.2f, %.2f)" % [sits.x, sits.z])
	dev._check(wagon._lid > 0.9, "and the roof is on again")
	train._ride._go(1)
	await _ticks(40)
	var spot: int = train._ride.spot
	for i in 60:
		var up: Vector3 = wagon.global_basis.y
		player.rig.global_basis = Basis.looking_at(-wagon.global_basis.z, up)
		Input.action_press("move_right")
		await _ticks(1)
	Input.action_release("move_right")
	dev._check(train._ride.spot > spot, "the stick takes her to the other window (%d, then %d)" % [spot, train._ride.spot])
	var hearts: MultiMesh = train._ride._hearts.multimesh
	Input.action_press("jump")
	await _ticks(12)
	dev._check(train._ride.whistle.is_blowing(), "it blows as long as she pulls the cord")
	dev._check(hearts.visible_instance_count > 0, "and a heart comes out")
	Input.action_release("jump")
	await _ticks(30)
	dev._check(not train._ride.whistle.is_blowing(), "and stops when she lets go")
	dev._check(player.riding, "she still sits there")
	await _tap("interact")
	dev._check(not player.riding and train._in_wagon(), "she stands up inside")
	await _ticks(20)
	await _put(wagon.global_transform * Transform3D(Basis(), Vector3(0.0, 0.66, -0.4)))
	dev._check(train._ride.prompt().begins_with("[E]  ") and train._ride.reach_distance(player.global_position) < 0.0, "in front there is another cord")
	await _tap("interact", 14)
	dev._check(not player.riding, "which she pulls standing")
	# Somebody else takes her away while she sits.
	await _put(wagon.global_transform * Transform3D(Basis(), Vector3(0.0, 0.66, 0.1)))
	await _tap("interact")
	player.leave(land.village(Vector2(4.0, 8.0)), land.village(Vector2(0.0, 0.0)))
	await _ticks(30)
	dev._check(not train._ride.is_on() and not train._aboard and not player.riding, "taken away in the middle, she is free and the bench too")


## The bell calls the train, wherever it is; the ticket window gives a ticket; nobody sees the train jump.
func _bell() -> void:
	for name: String in ["Train", "BridgeTrain"]:
		var train = land.get_node(name)
		for which in 2:
			var station = train._stations[which]
			var bell: Node3D = station.bell
			train.jump_to(PI * which + 0.35)
			train.speed = 3.0
			var rope: Vector3 = bell.global_transform * Vector3(0.0, 0.0, -0.75)
			var up := rope.normalized()
			await _put(Transform3D(land.planet.upright_basis(up, bell.global_position.normalized()), up * (train._r + 0.2)))
			await _ticks(12)
			dev._check(bell.reach_distance(player.global_position) < 1.2 and player.is_on_floor(), "%s %d: she stands under the bell (%.2f)" % [name, which, bell.reach_distance(player.global_position)])
			await _tap("interact")
			dev._check(bell.rung > 0, "and rings it")
			var steps := [0.0, 0.0]
			var from := Time.get_ticks_msec()
			var ticks := 0
			while not (train.at_station and train.station == which) and ticks < 60 * 30:
				var was: Vector3 = train._wagon.global_position
				await _ticks(1)
				ticks += 1
				var far: float = was.distance_to(player.global_position)
				if was.distance_to(train._wagon.global_position) > 1.0:
					steps[0] += 1.0
					if far < 60.0 or train._wagon.global_position.distance_to(player.global_position) < 38.0:
						steps[1] += 1.0
			dev._check(train.at_station and train.station == which, "the train comes in %.0f seconds" % (ticks / 60.0))
			dev._check(steps[1] == 0.0, "and she does not see it take a short way")
	var station = land.get_node("Train")._stations[0]
	var window: Node3D
	for node in station.find_children("*", "Node3D", true, false):
		if node.has_method("prompt") and node.prompt().contains("matkalippu"):
			window = node
	var at: Vector3 = window.global_transform * Vector3(0.0, 0.0, -0.4)
	await _put(Transform3D(land.planet.upright_basis(at.normalized(), window.global_position.normalized()), at.normalized() * (land.get_node("Train")._r + 0.2)))
	await _ticks(12)
	await _tap("interact")
	dev._check(station.clerk.is_waving() and player.girl._own_thing != null, "the cat at the window gives her a ticket and waves")


## The first train has room to pass under the high bridge everywhere.
## The tunnel of branches: its stars light up one after the other as she rides through, and go out again later.
func _night_gate() -> void:
	var train: Node3D = land.get_node("Train")
	dev._check(train.gates.size() == 2 and train.gates[0].name == &"NightGate", "there is a tunnel into the night and one into the morning")
	var gate: Node3D = train.gates[0]
	var middle: float = gate._along[gate.ARCHES / 2]
	train.jump_to(middle - 13.0 / train._r)
	_put(train._wagon.global_transform * Transform3D(Basis(), Vector3(0.0, 0.7, 0.0)))
	await _ticks(6)
	var before: float = player.daylight
	train.interact(player)
	train.freeze(false)
	train.at_station = false
	train.speed = train._top_speed
	var ticks := 0
	while gate.lit < gate.ARCHES and ticks < 900:
		await _ticks(1)
		ticks += 1
	dev._check(gate.lit == gate.ARCHES, "every arch lights up on the way (%d in %.0f s)" % [gate.lit, ticks / 60.0])
	await _ticks(180)
	dev._check(player.daylight < 0.3 and before > 0.6, "and the day has become night (%.2f, then %.2f)" % [before, player.daylight])
	dev._check(gate._is[0] == 1.0 and gate._is[gate.ARCHES - 1] == 1.0, "the stars shine")
	gate._quiet = gate.STAYS
	await _ticks(180)
	dev._check(gate._is[0] == 0.0, "and are of paper again when it is long past")
	player.leave(train._spot(middle, 3.4), train._spot(middle, 0.0))
	await _ticks(20)
	_put(Transform3D(land.planet.upright_basis(train._dir(middle), train._spot(middle, 3.0)), land.planet.ground_point(train._dir(middle)) + train._dir(middle) * 0.2))
	await _ticks(30)
	dev._check(gate.lit > gate.ARCHES, "somebody on foot wakes them too")


func _room_under_the_bridge() -> void:
	var low = land.get_node("Train")
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	ray.exclude = [player.get_rid(), low._engine._solid_body.get_rid(), low._wagon._solid_body.get_rid()]
	var hits := 0
	for i in 900:
		var a: Vector3 = low._dir(TAU * i / 900.0)
		var b: Vector3 = low._dir(TAU * (i + 1) / 900.0)
		for high: float in [0.6, 1.4, 2.2]:
			for aside: float in [-0.65, 0.0, 0.65]:
				ray.from = a * (low._r + high) + low._axis * aside
				ray.to = b * (low._r + high) + low._axis * aside
				if not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					hits += 1
	dev._check(hits == 0, "nothing stands in the way of the first train (%d)" % hits)


## For the studio (--make=res://scripts/tests/yopuoli.gd:parts --with=rail_engine+rail_engine_gear): models put
## together as the game does, one after another with "+" between them; "rail_wagon@4.3" stands 4.3 m further back.
## A name that ends in _glow shines, and one that ends in _cloth hangs.
static func parts(names: String) -> Node3D:
	var clay := load("res://scripts/clay.gd")
	var shine: Material = load("res://scripts/mat.gd").glow(Color("ffd27a"))
	var whole := Node3D.new()
	for word in names.split("+", false):
		var name := word.get_slice("@", 0)
		var part: Node3D
		if (clay.mesh(name).get_meta("bones") as Array).is_empty():
			part = clay.still(whole, name)
			if name.ends_with("_glow"):
				part.material_override = shine
			elif name.ends_with("_cloth"):
				part.position = clay.mark(name, "rod")
				part.rotation_degrees.z = 180.0
		else:
			part = clay.body(name)
			whole.add_child(part)
			if name.ends_with("_glow"):
				part.get_node("Skin").material_override = shine
		if "@" in word:
			part.position.z += float(word.get_slice("@", 1))
	return whole


## Things of the night town for the studio: --make=res://scripts/tests/yopuoli.gd:things --with=kiosk
static func things(names: String) -> Node3D:
	var whole := Node3D.new()
	for word in names.split("+", false):
		match word:
			"kiosk": whole.add_child(load("res://scripts/night/moon_kiosk.gd").new())
			"stall_star", "stall_cocoa", "stall_lantern":
				whole.add_child(load("res://scripts/night/stall.gd").bare(word.trim_prefix("stall_")))
			"lantern":
				var it := MeshInstance3D.new()
				it.mesh = load("res://scripts/night/lantern_festival.gd").shape()
				whole.add_child(it)
			"dome": whole.add_child(load("res://scripts/night/observatory.gd").new())
	return whole
