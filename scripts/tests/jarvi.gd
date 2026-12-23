extends RefCounted
## The lake: the diving tower, the rowing boat, the hut, the ice box, the bell and the seal. stage() sets up pictures:
##   stage=jarvi:dive   she runs from the platform over the board and turns a somersault (dive2: two; seen from the side: dive_side)
##   stage=jarvi:row    she rows across the lake (row_side: seen from the side)
##   stage=jarvi:cards  a jump has just been judged
##   stage=jarvi:hut    she changes her clothes

var _dev: Node
var _space: Node
var _world: Node
var _player: CharacterBody3D
var _lake: Node


func _begin(dev: Node, space: Node) -> void:
	_dev = dev
	_space = space
	_player = space.player
	_lake = space.find_child("LakeSide", true, false)
	_world = _lake.world


func _wait(seconds: float) -> void:
	await _dev.get_tree().create_timer(seconds).timeout


func _steps(many: int) -> void:
	for i in many:
		await _dev.get_tree().physics_frame


func _press(action: String, seconds := 0.08) -> void:
	Input.action_press(action)
	await _steps(maxi(int(seconds * 60.0), 2))
	Input.action_release(action)


## She stands on the platform and looks along the board.
func _onto_platform() -> void:
	var tower: Node3D = _lake.tower
	var at: Vector3 = tower.to_global(Vector3(0.0, tower.HIGH + 0.05, -tower.STAIRS - 0.25))
	var ahead: Vector3 = tower.to_global(Vector3(0.0, 0.0, -30.0)).normalized()
	_player.place(at.normalized(), ahead)
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.rig.snap_to(_player)
	_player.rig.look_toward(_lake.at(_lake.RAFT) * 60.0)
	await _steps(4)


## Which parts of the lake have the most triangles, as they are drawn from here (for the log of a picture).
func _costs() -> void:
	var camera := _player.get_viewport().get_camera_3d()
	var sums := {}
	for shape: GeometryInstance3D in _world.find_children("*", "GeometryInstance3D", true, false):
		var far: float = camera.global_position.distance_to(shape.global_transform * shape.get_aabb().get_center())
		if not shape.is_visible_in_tree() or (shape.visibility_range_end > 0.0 and far > shape.visibility_range_end) or far < shape.visibility_range_begin:
			continue
		var many := 1
		var mesh: Mesh = null
		if shape is MultiMeshInstance3D:
			mesh = shape.multimesh.mesh
			many = shape.multimesh.visible_instance_count if shape.multimesh.visible_instance_count >= 0 else shape.multimesh.instance_count
		elif shape is MeshInstance3D:
			mesh = shape.mesh
		if mesh == null:
			continue
		var triangles := 0
		for k in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(k)
			var index: Variant = arrays[Mesh.ARRAY_INDEX]
			triangles += (index.size() if index != null and index.size() > 0 else arrays[Mesh.ARRAY_VERTEX].size()) / 3
		var path := str(_world.get_path_to(shape)).split("/")
		var key := "/".join(path.slice(0, 3))
		sums[key] = sums.get(key, 0) + triangles * many * (2 if shape.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 1)
	var keys := sums.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return sums[a] > sums[b])
	for key: String in keys.slice(0, 45):
		print("  COST %7d  %s" % [sums[key], key])


func stage(dev: Node, space: Node, word: String) -> void:
	_begin(dev, space)
	if word == "near":  # (what stands round her, for the log)
		await _wait(0.5)
		for shape: Node3D in _world.find_children("*", "Node3D", true, false):
			if shape.global_position.distance_to(_player.global_position) < 2.6 and shape.is_visible_in_tree() and not _player.is_ancestor_of(shape):
				print("  NEAR ", _world.get_path_to(shape), " ", shape.scene_file_path, " ", shape.get_class(), " ", _player.to_local(shape.global_position).snappedf(0.1), " ", (shape as MeshInstance3D).mesh.resource_path if shape is MeshInstance3D and (shape as MeshInstance3D).mesh != null else "")
		return
	if word == "without" or word == "nocats":  # (the same view without the lake's things, or without its cats: what they cost)
		for part: Node in [_lake] + _lake.beside:
			for shape: GeometryInstance3D in part.find_children("*", "GeometryInstance3D", true, false):
				var above: Node = shape
				while above != null and above.get_script() != load("res://scripts/busy_cat.gd"):
					above = above.get_parent()
				if word == "without" or above != null:
					shape.transparency = 0.0
					shape.layers = 0
		await _wait(0.5)
		return
	if word == "costs":
		await _wait(1.0)
		_costs()
		return
	var rig: Node3D = _player.rig
	if word.begins_with("night"):  # (it is never night at the lake; only to see its lamps and fires: "night" and then the same words)
		_world.sun_dir = -_lake.at(Vector2.ZERO)
		word = word.trim_prefix("night").trim_prefix("_")
	match word:
		"dive", "dive2", "dive_side", "dive_side2", "platform":
			await _onto_platform()
			rig.look_toward((_lake.tower as Node3D).to_global(Vector3(0.0, 2.0, -30.0)))
			if word.contains("side"):
				var tower: Node3D = _lake.tower
				rig.show_from(func() -> Transform3D:
					var eye: Vector3 = tower.to_global(Vector3(7.8, 2.6, -8.6))
					return Transform3D(Basis(), eye).looking_at(tower.to_global(Vector3(0.0, 2.2, -8.4)), eye.normalized()), 0.01)
			if word != "platform":
				_dive(2 if word.ends_with("2") else 1)
			await _wait(0.12)
		"cards":
			await _onto_platform()
			await _dive(2)
			await _wait(3.0)
		"row", "row_side", "row_front", "canoe", "canoe_side", "canoe_front":
			var boat: Node3D = _lake.canoe if word.begins_with("canoe") else _lake.boat
			word = word.replace("canoe", "row")
			boat.dir = _lake.at(Vector2(-7.5, -4.6))
			boat.heading = (_lake.at(Vector2(4.0, -1.8)) - boat.dir).normalized()
			boat._float(0.016)
			_player.place(boat.dir, _lake.at(Vector2(4.0, -1.8)))
			boat.interact(_player)
			rig.look_toward(_lake.at(Vector2(4.0, -1.8)) * 60.0)
			Input.action_press("move_forward")
			if word != "row":
				var off := Vector3(3.2, 1.1, 0.2) if word == "row_side" else Vector3(1.2, 1.4, 3.0)
				rig.show_from(func() -> Transform3D:
					var eye: Vector3 = boat.to_global(off)
					return Transform3D(Basis(), eye).looking_at(boat.to_global(Vector3(0.0, 0.45, 0.2)), eye.normalized()), 0.01)
			await _wait(1.6)
			_later("move_forward", 5.0)
		"sauna", "sauna_sit", "loyly", "loyly3", "steams":
			var sauna: Node3D = _lake.sauna
			_player.place(sauna.to_global(Vector3(0.28, 0.0, 0.2)).normalized(), sauna.to_global(Vector3(0.28, 0.0, 3.0)).normalized())
			_player.global_position = sauna.to_global(Vector3(0.28, 0.32, -0.1))
			rig.snap_to(_player)
			rig.look_toward(sauna.to_global(Vector3(0.2, 0.0, 4.0)))
			await _wait(0.5)
			if word != "sauna":
				sauna.seat.interact(_player)
				await _wait(0.6)
			for k in (3 if word == "loyly3" else 0):
				sauna.seat.interact(_player)
				await _wait(3.2)
			if word.begins_with("loyly"):
				rig.show_from(func() -> Transform3D:
					var eye: Vector3 = sauna.to_global(Vector3(-0.75, 1.75, -1.45))
					return Transform3D(Basis(), eye).looking_at(sauna.to_global(Vector3(0.55, 1.0, 1.2)), eye.normalized()), 0.01)
			if word == "loyly":
				sauna.seat.interact(_player)
			if word == "steams":
				sauna.heat = 3.0
				await _press("jump")
				await _wait(0.6)
				_player.place(sauna.to_global(Vector3(-0.85, 0.0, -4.6)).normalized(), _lake.at(Vector2.ZERO))
				rig.look_toward(_lake.at(Vector2(2.0, 0.0)) * 60.0)
				Input.action_press("move_forward")
				_later("move_forward", 4.0)
		"kettle":
			_player.place(_lake.camp.at(-1.2, -2.35), _lake.camp.at(_lake.camp.KETTLE.x, _lake.camp.KETTLE.y))
			rig.show_from(func() -> Transform3D:
				var eye: Vector3 = _world.planet.ground_point(_lake.camp.at(0.6, -3.9)) * 1.0165
				return Transform3D(Basis(), eye).looking_at(_world.planet.ground_point(_lake.camp.at(-1.45, -2.9)) * 1.0075, eye.normalized()), 0.01)
			await _wait(0.5)
			await _press("interact")
			await _wait(1.0)
		"fire", "roast", "golden", "black", "guitar", "fish_raw", "fish":
			var rest: Node3D = _lake.camp.benches[0]
			_player.place(rest.get_parent().to_global(Vector3(0.0, 0.0, -0.6)).normalized(), _lake.camp.at(0.0, 0.0))
			rig.snap_to(_player)
			rest.interact(_player)
			rig.look_toward(_lake.camp.fire.global_position)
			await _wait(0.6)
			if word == "guitar":
				rig.show_from(func() -> Transform3D:
					var eye: Vector3 = _lake.camp.fire.to_global(Vector3(0.9, 1.15, -1.7))
					return Transform3D(Basis(), eye).looking_at(_lake.camp.riuku.global_position + eye.normalized() * 0.35, eye.normalized()), 0.01)
				await _wait(1.0)
			elif word != "fire":
				if word.begins_with("fish"):
					Game.add("pike")
					rest._turn = 2
				rest.interact(_player)
				var off := Vector3(1.5, 1.0, 1.0)
				rig.show_from(func() -> Transform3D:
					var eye: Vector3 = rest.get_parent().to_global(Vector3(1.7, 1.05, -1.9))
					return Transform3D(Basis(), eye).looking_at(rest.get_parent().to_global(Vector3(-0.1, 0.60, -0.55)), eye.normalized()), 0.01)
				await _wait({"roast": 2.5, "golden": 7.6, "black": 13.6, "fish_raw": 1.5, "fish": 5.6}[word])
				if word in ["golden", "black"]:
					rest.interact(_player)
					await _wait(0.5)
		"tent":
			var tent: Node3D = _lake.camp.tent
			_player.place(tent.to_global(Vector3(0.0, 0.0, -1.9)).normalized(), tent.global_position.normalized())
			rig.look_toward(tent.global_position)
			await _wait(0.2)
			tent.get_node("Rest").interact(_player)
			await _wait(2.0)
		"shell", "heart", "thief":
			var shells: Node3D = _lake.beach.shells
			if word == "thief":
				await _put(_lake.shore(197.5, 15.6), _lake.beach.chips.global_position.normalized())
				rig.look_toward(_lake.beach.chips.global_position)
				_lake.gulls.steal()
				var chips: Node3D = _lake.beach.chips
				rig.show_from(func() -> Transform3D:
					var eye: Vector3 = chips.to_global(Vector3(0.9, 0.7, -0.9))
					return Transform3D(Basis(), eye).looking_at(chips.to_global(Vector3(0.1, 0.12, 0.0)), eye.normalized()), 0.01)
				for i in 2400:
					await _steps(1)
					if _lake.gulls._birds.any(func(it: Dictionary) -> bool: return it.get("thief", false)):
						break
				return
			shells.kept.clear()
			if word == "heart":
				for k in 5:
					shells.kept[k] = true
					shells._lay(k)
				await _put(shells._shells[5].global_position.normalized(), _lake.shore(210.0, 6.0))
				shells.interact(_player)
				await _wait(3.0)
				await _put(_lake.shore(224.5, 17.4), shells._heart.global_position.normalized())
				var middle: Vector3 = shells._heart.global_position
				rig.show_from(func() -> Transform3D:
					var eye: Vector3 = shells._heart.to_global(Vector3(-0.3, 1.7, 2.0))
					return Transform3D(Basis(), eye).looking_at(middle, eye.normalized()), 0.01)
				await _wait(1.4)
				return
			await _put(_lake.shore(198.6, 13.9), shells._shells[1].global_position.normalized())
			rig.show_from(func() -> Transform3D:
				var eye: Vector3 = _player.to_global(Vector3(-1.5, 1.0, -1.7))
				return Transform3D(Basis(), eye).looking_at(_player.to_global(Vector3(0.0, 0.7, 0.0)), eye.normalized()), 0.01)
			shells.interact(_player)
		"hut":
			var hut: Node3D = _find(_lake.Beach.Hut)
			_player.place(hut.to_global(Vector3(0.0, 0.0, -2.2)).normalized(), hut.global_position.normalized())
			rig.look_toward(hut.global_position)
			await _wait(0.4)
			hut.interact(_player)


func _later(action: String, seconds: float) -> void:
	await _wait(seconds)
	Input.action_release(action)


## Runs over the board; `turns` somersaults in the air.
func _dive(turns: int) -> void:
	Input.action_press("move_forward")
	var tower: Node3D = _lake.tower
	for i in 240:
		await _steps(1)
		if tower.to_local(_player.global_position).z < -tower.BACK - 1.1 and not _player.is_on_floor():
			break
	await _wait(0.25)
	for k in turns:
		await _press("jump")
		await _wait(0.5)
	Input.action_release("move_forward")


func _check(ok: bool, what: String) -> void:
	_dev._check(ok, what)


func _put(dir: Vector3, toward: Vector3) -> void:
	_player.place(dir, toward)
	_player.rig.look_toward(toward * 60.0)
	await _steps(6)


## Holds the stick toward a place until `done` or for so many seconds.
func _walk(to: Vector3, seconds: float, done: Callable, run := false) -> bool:
	Input.action_press("move_forward")
	if run:
		Input.action_press("run")
	var good := false
	for i in int(seconds * 60.0):
		_player.rig.look_toward(to)
		await _steps(1)
		if done.call():
			good = true
			break
	Input.action_release("move_forward")
	Input.action_release("run")
	return good


func run(dev: Node, space: Node) -> void:
	_begin(dev, space)
	await _tower()
	await _boat()
	await _canoe()
	await _under_the_jetty()
	await _on_the_beach()
	await _on_the_islet()
	await _in_the_sauna()
	await _in_the_camp()
	await _round_the_lake()
	await _on_the_sand()


## Six shells for the heart, and a gull that comes for the chips.
func _on_the_sand() -> void:
	var shells: Node3D = _lake.beach.shells
	var beach_gulls: Node3D = _lake.gulls
	await _put(_lake.shore(196.0, 17.5), _lake.beach.chips.global_position.normalized())
	beach_gulls.steal()
	var stood := false
	var carried := false
	for i in 2400:
		await _steps(1)
		stood = stood or beach_gulls._birds.any(func(it: Dictionary) -> bool: return it.get("thief", false))
		carried = carried or beach_gulls._birds.any(func(it: Dictionary) -> bool: return it.get("chip") != null and (it["body"] as Node3D).visible)
		if carried:
			break
	_check(stood and carried, "a gull takes a chip and flies off with it")
	shells.kept.clear()
	for k in 6:
		await _put(shells._shells[k].global_position.normalized(), _lake.shore(210.0, 6.0))
		if shells.reach_distance(_player.global_position) < 1.0:
			shells.interact(_player)
		await _wait(3.2)
	await _wait(2.0)
	var at_home := 0
	for k in 6:
		at_home += 1 if shells._shells[k].global_position.distance_to(shells._places[k]) < 0.15 else 0
	_check(shells.kept.size() == 6 and at_home == 6 and shells.reach_distance(_player.global_position) == INF, "six shells make a heart (%d, %d in it)" % [shells.kept.size(), at_home])
	_check(not _player.girl._posture.is_valid(), "her hands are free again")


func _round_the_lake() -> void:
	var hop: Node3D = _lake.way_round.hop.thing
	_player.global_position = hop.to_global(Vector3(0.0, 1.2, 0.1))
	_player.velocity = Vector3.ZERO
	var highest := 0.0
	await _steps(40)
	for i in 200:
		await _steps(1)
		highest = maxf(highest, hop.to_local(_player.global_position).y)
	_check(highest > 1.2 and Vector2(hop.to_local(_player.global_position).x, hop.to_local(_player.global_position).z).length() < 1.3, "she bounces on the bathing raft (%.1f m)" % highest)
	var on_top := 0
	for stone: Node3D in _lake.way_round.steps:
		_player.global_position = stone.to_global(Vector3(0.0, 0.5, 0.0))
		_player.velocity = Vector3.ZERO
		await _steps(40)
		on_top += 1 if _player.is_on_floor() and not _player.swimming and absf(stone.to_local(_player.global_position).y - 0.11) < 0.1 else 0
	_check(on_top == 3, "%d of 3 stones carry her over the river" % on_top)
	# All the way round on foot, 14.3 metres from the middle: nothing shuts the way, and she never has to swim but in the rivers.
	var stuck := ""
	await _put(_lake.shore(-80.0, 14.6), _lake.shore(-70.0, 14.6))
	var began := Time.get_ticks_msec()
	for degrees in range(-72, 142, 8):
		var goal: Vector3 = _lake.shore(degrees, 14.4)
		var there: bool = await _walk(goal * 60.0, 6.0, func() -> bool: return _world.planet.arc(_player.global_position.normalized(), goal) < 1.0, true)
		if not there:
			await _press("jump")
			there = await _walk(goal * 60.0, 3.0, func() -> bool: return _world.planet.arc(_player.global_position.normalized(), goal) < 1.6, true)
		if not there:
			stuck += " %d" % degrees
			await _put(goal, _lake.shore(degrees + 8.0, 14.4))
	print("    the way round: %.0f s, in the way at:%s" % [(Time.get_ticks_msec() - began) * 0.001, stuck])
	_check(stuck.length() < 9, "she can run round the lake (stuck at%s)" % stuck)


func _in_the_camp() -> void:
	var camp: Node3D = _lake.camp
	await _put(camp.at(-4.6, -4.6), camp.at(0.0, 0.0))
	var bench: Node3D = camp.benches[0]
	var there: bool = await _walk(bench.get_parent().global_position, 9.0, func() -> bool: return bench.reach_distance(_player.global_position) < 1.0)
	_check(there, "she comes from the road to the fire (%.1f m from the log)" % _player.global_position.distance_to(bench.get_parent().global_position))
	await _put(bench.get_parent().to_global(Vector3(0.0, 0.0, 0.7)).normalized(), camp.at(0.0, 0.0))
	await _press("interact")
	await _wait(0.8)
	_check(bench.in_use() and camp.riuku.work == "guitar", "she sits on a log and Riuku plays")
	var told := []
	bench.ready_now.connect(func(how: String) -> void: told.append(how))
	await _press("interact")
	await _wait(1.0)
	await _press("interact")
	await _wait(0.3)
	_check(bench.roasting and told.is_empty(), "a raw one goes back over the fire")
	for i in 900:
		await _steps(1)
		if bench.over_fire > 6.6:
			break
	await _press("interact")
	await _wait(0.4)
	_check(told == ["golden"] and _player.has_node(^"Eating"), "a golden one is eaten (%s)" % str(told))
	await _wait(3.2)
	await _press("interact")
	for i in 1200:
		await _steps(1)
		if bench.over_fire > 13.0:
			break
	await _press("interact")
	await _wait(0.6)
	_check(told.size() == 2 and told[1] == "black", "a black one makes them laugh")
	await _wait(3.0)
	var raw_before := Game.count("fish")
	var cooked_before := Game.count("cooked_fish")
	Game.add("fish")
	_check(bench.prompt().contains("kala"), "with a fish in her bag she can roast that (%s)" % bench.prompt())
	await _press("interact")
	for i in 900:
		await _steps(1)
		if bench.over_fire > 6.0:
			break
	await _press("interact")
	await _wait(0.4)
	_check(Game.count("fish") == raw_before and Game.count("cooked_fish") == cooked_before + 1, "and has a cooked one")
	await _press("jump")
	await _wait(0.8)
	_check(not _player.riding and not _player.girl._posture.is_valid(), "she gets up again")
	await _put(camp.at(-1.0, -2.2), camp.at(camp.KETTLE.x, camp.KETTLE.y))
	await _press("interact")
	await _wait(0.3)
	_check(_player.has_node(^"Eating"), "she pours herself cocoa from the kettle")
	await _wait(0.5)
	var tent: Node3D = camp.tent
	await _put(tent.to_global(Vector3(0.0, 0.0, -1.95)).normalized(), tent.global_position.normalized())
	_check(tent.get_node("Rest").reach_distance(_player.global_position) < _player.REACH, "she stands before the tent")
	await _press("interact")
	await _wait(1.6)
	_check(_player.riding and tent.to_local(_player.global_position).z > -0.4, "and crawls in")
	await _press("jump")
	await _wait(1.0)
	_check(not _player.riding and tent.to_local(_player.global_position).z < -1.4, "and out again")
	_check(camp.story.reach_distance(camp.naava.global_position) < 1.0, "Naava can be asked for a story")


func _in_the_sauna() -> void:
	var sauna: Node3D = _lake.sauna
	var out: Vector3 = sauna.to_global(Vector3(-0.85, 0.0, -4.4))
	await _put(out.normalized(), sauna.global_position.normalized())
	await _walk(sauna.to_global(Vector3(-0.85, 0.25, -0.9)), 5.0, func() -> bool: return sauna.to_local(_player.global_position).z > -1.2)
	var in_there: bool = await _walk(sauna.to_global(Vector3(0.28, 0.25, 0.3)), 4.0, func() -> bool: return sauna.to_local(_player.global_position).distance_to(Vector3(0.28, 0.25, 0.25)) < 0.5)
	_check(in_there and sauna.inside, "she walks into the sauna %s" % str(sauna.to_local(_player.global_position).snappedf(0.1)))
	await _press("interact")
	await _wait(0.4)
	_check(sauna.seat.is_ridden(), "she sits on the bench")
	await _wait(1.2)
	var eye: Vector3 = sauna.to_local(_player.get_viewport().get_camera_3d().global_position)
	_check(sauna._gone[5] > 0.9 or eye.y < 1.9, "and no roof is between her and the camera (%s, %s)" % [str(eye.snappedf(0.1)), str(sauna._gone)])
	for k in 3:
		await _press("interact")
		await _wait(2.6)
	_check(sauna.heat > 2.7 and sauna._painted > 0.8, "three times water on the stones: she is hot (%.1f)" % sauna.heat)
	await _press("jump")
	await _wait(0.8)
	_check(not _player.riding and not _player.girl._posture.is_valid(), "and hops down")
	await _walk(sauna.to_global(Vector3(-0.85, 0.25, -0.6)), 4.0, func() -> bool: return sauna.to_local(_player.global_position).distance_to(Vector3(-0.85, 0.25, -0.6)) < 0.4)
	await _walk(sauna.to_global(Vector3(-0.85, 0.25, -5.0)), 4.0, func() -> bool: return sauna.to_local(_player.global_position).z < -4.4)
	var wet: bool = await _walk(_lake.at(Vector2(4.0, -2.0)) * 60.0, 6.0, func() -> bool: return _player.swimming, true)
	await _wait(0.3)
	_check(wet and sauna.heat < 1.0, "she runs along the jetty into the lake, and it hisses")


func _tower() -> void:
	var tower: Node3D = _lake.tower
	await _put(_lake.shore(243.0, 15.2), _lake.at(_lake.JETTY[0]))
	_check(await _walk(_lake.at(_lake.JETTY[1]) * 60.0, 6.0, func() -> bool: return _player.global_position.distance_to(_lake.at(_lake.JETTY[1]) * _player.global_position.length()) < 0.7), "she walks out on the jetty")
	await _walk(tower.global_position, 5.0, func() -> bool: return _player.global_position.distance_to(tower.global_position) < 0.8)
	var top: Vector3 = tower.to_global(Vector3(0.0, tower.HIGH, -tower.STAIRS - 0.5))
	var up: bool = await _walk(top, 5.0, func() -> bool: return tower.to_local(_player.global_position).y > tower.HIGH - 0.1)
	_check(up, "and up the stairs of the tower (%.2f m)" % tower.to_local(_player.global_position).y)
	for turns in 3:
		await _onto_platform()
		_player.rig.look_toward(tower.to_global(Vector3(0.0, 2.0, -30.0)))
		tower.scores = []
		_dive(turns)
		var highest := 0.0
		for i in 420:
			await _steps(1)
			highest = maxf(highest, tower.to_local(_player.global_position).y)
			if not (tower.scores as Array).is_empty():
				break
		_check((tower.scores as Array).size() == 3 and (tower.scores as Array).min() >= 7, "a jump from the board (%.1f m up, asked %d turns, counted %d, landed %s) gets cards: %s" % [
				highest, turns, tower.turns, str(tower.to_local(_player.global_position).snappedf(0.1)), str(tower.scores)])
		await _wait(1.9)
	_check(tower.cards[2].visible, "the judges hold them up")
	var out: bool = await _walk(_lake.shore(250.0, 16.0) * 60.0, 14.0, func() -> bool: return not _player.swimming and _player.is_on_floor())
	_check(out, "she swims back to the shore")
	# Nobody is caught under the stairs, wherever she comes up.
	for z: float in [-2.0, -2.6, -4.2]:
		_player.global_position = tower.to_global(Vector3(0.0, -0.9, z))
		_player.velocity = Vector3.ZERO
		var free: bool = await _walk(tower.to_global(Vector3(9.0, 0.0, z)), 5.0, func() -> bool: return absf(tower.to_local(_player.global_position).x) > 2.0)
		_check(free, "she swims out from under the tower at %.1f" % z)


## Nothing over the water traps her under it.
func _under_the_jetty() -> void:
	var level: float = _world.planet.water_level
	for it: Array in [["the jetty", _lake.at(_lake.JETTY[2]), _lake.at(Vector2(0.0, -8.6))], ["the sauna's jetty", _lake.at(Vector2(9.4, 0.5)), _lake.at(Vector2(6.0, -2.0))], ["the raft of the judges", _lake.at(_lake.RAFT), _lake.at(Vector2(6.0, -4.0))],
			["the bathing raft", _lake.at(_lake.Shore.HOP), _lake.at(Vector2.ZERO)]]:
		await _put(it[1], it[2])
		await _wait(0.5)
		var under: float = _player.global_position.length() - level
		var out: bool = await _walk(it[2] * 60.0, 6.0, func() -> bool: return _player.swimming and _world.planet.arc(_player.global_position.normalized(), it[1]) > 2.2)
		print("    under %s: %.2f, out %s" % [it[0], under, str(out)])
		_check(out or under > 0.2, "she comes out from under %s (%.2f m from the water's face)" % [it[0], under])


func _canoe() -> void:
	var canoe: Node3D = _lake.canoe
	var stern: Vector3 = canoe.to_global(Vector3(0.0, 0.0, 1.9)).normalized()
	await _put(stern, canoe.dir)
	var from: float = canoe.reach_distance(_player.global_position)
	_check(from < _player.REACH, "the canoe can be used from the shore (%.2f)" % from)
	canoe.interact(_player)
	await _wait(1.2)
	_check(canoe.is_ridden() and _player.riding, "she sits in the canoe")
	var began: Vector3 = canoe.dir
	var fastest := 0.0
	for i in 420:
		_player.rig.look_toward(canoe.global_position + (_lake.at(Vector2(3.0, -9.0)) - canoe.dir) * 100.0)
		Input.action_press("move_forward")
		await _steps(1)
		fastest = maxf(fastest, canoe.speed)
	Input.action_release("move_forward")
	_check(_world.planet.arc(began, canoe.dir) > 5.0 and fastest > 1.8, "and paddles out (%.1f m, %.1f m/s at most)" % [_world.planet.arc(began, canoe.dir), fastest])
	await _press("jump")
	await _wait(1.0)
	_check(not _player.riding and canoe._paddle.get_parent() == canoe._hull, "over the side: the paddle lies in the canoe")
	await _put(_lake.shore(12.0, 14.6), canoe.dir)
	canoe._alone = 13.95
	var home := false
	for i in 2400:
		await _steps(1)
		if canoe.at_home():
			home = true
			break
	_check(home, "and it drifts home (%.1f m from it)" % _world.planet.arc(canoe.dir, canoe.mooring))


func _boat() -> void:
	var boat: Node3D = _lake.boat
	boat.moor()
	await _put(_lake.jetty.spot(1.9, -0.45).origin.normalized(), boat.dir)
	_player.global_position = _lake.jetty.spot(1.9, -0.4).origin + _player.global_position.normalized() * 0.05
	await _steps(10)
	_check(boat.reach_distance(_player.global_position) < _player.REACH, "the boat can be used from the jetty (%.2f)" % boat.reach_distance(_player.global_position))
	for thing in _dev.get_tree().get_nodes_in_group("interactable"):
		var far: float = thing.reach_distance(_player.global_position)
		if far < 2.4:
			print("    near: %s %.2f %s" % [thing.get_path(), far, thing.prompt()])
	await _press("interact")
	await _wait(0.3)
	_check(boat.is_ridden() and _player.riding, "she sits in it")
	await _wait(1.0)
	var began: Vector3 = boat.dir
	var fastest := 0.0
	var islet: Vector3 = _world.village(_world.ISLET_AT)
	Input.action_press("move_forward")
	var there := false
	for i in 60 * 16:
		_player.rig.look_toward(islet * 60.0)
		await _steps(1)
		fastest = maxf(fastest, boat.speed)
		if _world.planet.arc(boat.dir, islet) < 5.2:
			there = true
			break
	Input.action_release("move_forward")
	_check(there and fastest > 2.0, "she rows to the islet (%.1f m, %.1f m/s at most)" % [_world.planet.arc(began, boat.dir), fastest])
	await _wait(1.5)
	_check(boat.reach_distance(Vector3.ZERO) < 1.0, "and can step ashore there")
	await _press("interact")
	await _wait(0.6)
	_check(not _player.riding and _world.planet.arc(_player.global_position.normalized(), islet) < 4.2 and not _player.swimming, "she stands on the islet")
	# Somewhere else in the middle of it all.
	await _put(_lake.shore(150.0, 17.5), islet)
	boat._alone = 13.9
	var home := false
	for i in 60 * 50:
		await _steps(1)
		if boat.at_home():
			home = true
			break
	_check(home, "Tyrsky rows the boat home by himself (%.1f m from it)" % _world.planet.arc(boat.dir, boat.mooring))
	boat.dir = _lake.at(Vector2(-6.0, -4.5))
	boat._float(0.016)
	boat.interact(_player)
	await _wait(0.3)
	await _press("jump")
	await _wait(0.8)
	_check(not _player.riding and _player.swimming and not boat.is_ridden(), "she can jump out into the water")
	boat.interact(_player)
	await _wait(0.2)
	_player.place(_world.village(_world.SPAWN), _world.village(_world.GOODS_AT))
	_player.riding = false
	_player.boat = null
	await _wait(0.4)
	_check(not boat.is_ridden() and not _player.girl._posture.is_valid(), "when something takes her away the boat lets go of her")
	# It never touches land, however she steers.
	var worst := 9.0
	boat.dir = _lake.at(Vector2(-4.0, -4.0))
	for i in 1500:
		boat._row(Vector3.RIGHT.rotated(Vector3.UP, i * 0.004).cross(boat.dir).normalized(), 1.0 / 60.0)
		worst = minf(worst, boat._room(boat.dir))
	_check(worst > -0.35, "it keeps off the shore and the posts (%.2f m)" % worst)
	boat.moor()


func _on_the_beach() -> void:
	var out: Vector3 = _world.village(_world.LAKE_AT)
	var hut: Node3D = _find(_lake.Beach.Hut)
	var before: Dictionary = Game.wearing.duplicate()
	await _put(hut.to_global(Vector3(0.0, 0.0, -1.9)).normalized(), hut.global_position.normalized())
	_check(hut.reach_distance(_player.global_position) < _player.REACH, "the hut can be used")
	hut.interact(_player)
	await _wait(4.2)
	_check(hut._is_wet() and not _player.riding, "she comes out in swimming things: %s" % str(Game.wearing))
	hut.interact(_player)
	await _wait(4.2)
	_check(Game.wearing == before and not _player.riding, "and then in her own clothes again")
	hut.interact(_player)
	await _wait(0.9)
	_player.leave(_lake.shore(215.0, 15.0), out)
	await _wait(0.3)
	_check(hut._who == null, "the hut lets go of her when she is taken away")
	var box: Node3D = _find(_lake.Beach.IceBox)
	await _put(box.to_global(Vector3(0.0, 0.0, -1.0)).normalized(), box.global_position.normalized())
	await _press("interact")
	await _wait(0.9)
	_check(_player.has_node(^"Eating"), "an ice cream out of the box")
	var pit: Node3D = _find(_lake.Beach.Sandpit)
	_check(pit.place == "beach" and pit.reach_distance(pit.global_position) < _player.REACH, "she can build in the sand")
	var from_above := 0
	for degrees in range(200, 240, 4):
		var place: Vector3 = _lake.shore(degrees, 13.6)
		from_above += 1 if _world.planet.water_depth(place) == 0.0 else 0
	_check(from_above == 10, "the beach is dry")


func _on_the_islet() -> void:
	var islet: Node3D = _lake.islet
	await _put(islet.at(-1.0, -1.2), islet._bell.global_position.normalized())
	var bell: Vector3 = islet._bell.global_position.normalized()
	var near: bool = await _walk(bell * 60.0, 3.0, func() -> bool: return islet.reach_distance(_player.global_position) < 1.6)
	_check(near, "she comes near enough to ring the bell (%.2f)" % islet.reach_distance(_player.global_position))
	islet.interact(_player)
	await _wait(0.2)
	_check(_lake.boat._goal != Vector3.ZERO, "the bell calls the boat")
	var came := false
	for i in 60 * 40:
		await _steps(1)
		if _lake.boat._goal == Vector3.ZERO:
			came = true
			break
	_check(came and _world.planet.arc(_lake.boat.dir, _world.village(_world.ISLET_AT)) < 7.0, "and it comes (%.1f m from the islet)" % _world.planet.arc(_lake.boat.dir, _world.village(_world.ISLET_AT)))
	_check(_lake.gulls._birds.size() == 3, "there are gulls")


func _find(what: Script) -> Node3D:
	for node in _world.find_children("*", "Node3D", true, false):
		if node.get_script() == what and (not what.resource_path.contains("sandpit") or node.place == "beach"):
			return node
	return null
