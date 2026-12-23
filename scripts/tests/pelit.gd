extends RefCounted
## The outdoor games (scripts/games.gd): played as a child would, and set up for pictures.
##
## Pictures: stage=pelit:WORD sets up a moment of a game and puts the camera at her side.


## Does something every step, for as long as the pictures are taken.
class Robot:
	extends Node
	var step := Callable()

	func _physics_process(_delta: float) -> void:
		step.call()


func _robot(dev: Node, step: Callable) -> Robot:
	var one := Robot.new()
	one.step = step
	one.add_to_group("game_robot")
	dev.add_child(one)
	return one


func _games(space: Node) -> Dictionary:
	var all: Node = space.find_child("Games", true, false)
	all.finish()
	return all.games


func _wait(dev: Node, seconds: float) -> void:
	await dev.get_tree().create_timer(seconds).timeout


## The camera stands `right`, `up`, `back` of a point (from how she looks), and looks at it.
func _film(space: Node, point: Callable, right: float, up: float, back: float) -> void:
	var player = space.player
	var ahead: Vector3 = player.facing
	player.rig.show_from(func() -> Transform3D:
		var at: Vector3 = point.call()
		var out := at.normalized()
		var on := (ahead - out * ahead.dot(out)).normalized()
		var from := at + on.cross(out) * right + out * up - on * back
		return Transform3D(Basis(), from).looking_at(at, out), 0.05)


func _her_middle(space: Node) -> Callable:
	return func() -> Vector3: return space.player.global_position + space.player.global_position.normalized() * 0.45


func _hold(dev: Node, action: String, seconds: float) -> void:
	Input.action_press(action)
	await _wait(dev, seconds)
	Input.action_release(action)


func _place(space: Node, ground, at: Vector2, look: Vector2) -> void:
	space.player.place(ground.dir(at), ground.dir(look))


## Walks with the real stick toward a point (hard: 0 to 1).
func _walk(player, to: Vector3, hard := 1.0) -> void:
	var out: Vector3 = player.global_position.normalized()
	var way: Vector3 = to - player.global_position
	way = (way - out * way.dot(out))
	if way.length() < 0.05 or hard <= 0.0:
		for a in ["move_left", "move_right", "move_forward", "move_back"]:
			Input.action_release(a)
		return
	way = way.normalized()
	var f: Vector3 = player.rig.forward(out)
	var r := f.cross(out)
	var x := way.dot(r) * hard
	var y := way.dot(f) * hard
	for one in [["move_right", x], ["move_left", -x], ["move_forward", y], ["move_back", -y]]:
		if one[1] > 0.02:
			Input.action_press(one[0], one[1])
		else:
			Input.action_release(one[0])


## (-boy at the end of a word: played by a boy.)
func stage(dev: Node, space: Node, word: String) -> void:
	var games := _games(space)
	var player = space.player
	if word.ends_with("-boy"):
		word = word.trim_suffix("-boy")
		Game.set_look({"kind": "boy"})
	var parts := word.split("-")
	for robot: Node in dev.get_tree().get_nodes_in_group("game_robot"):
		robot.free()
	for action: String in ["interact", "jump", "run", "move_forward", "move_back", "move_left", "move_right"]:
		Input.action_release(action)
	player.rig.stop_showing(0.05)
	match parts[0]:
		# kick-0.5: a kick after so long a wait, seen from the side.
		"kick", "shot", "wind":
			var it = games["football"]
			_place(space, it.field, Vector2(2.0, 0.4), Vector2(6.0, 0.6))
			it.ball.put_down(it.field.dir(Vector2(2.6, 0.45)))
			await _wait(dev, 0.3)
			if parts[0] != "shot":
				_film(space, _her_middle(space), 2.0, 0.25, -0.3)
			else:
				_film(space, func() -> Vector3: return it.field.spot(Vector2(4.6, 0.0), 0.5), 0.6, 1.5, 4.6)
			if parts[0] == "wind":
				# (The list of pictures presses the button: press=interact:0.4.)
				return
			it.kicker.interact(player)
			await _hold(dev, "interact", float(parts[1]) if parts.size() > 1 else 0.6)
		# keeper-dive, -leap, -duck, -catch: what Koppari does, from in front of him.
		"keeper":
			var it = games["football"]
			_place(space, it.field, Vector2(1.6, 0.0), Vector2(6.0, 0.0))
			await _wait(dev, 1.2)
			_film(space, func() -> Vector3: return it.field.spot(Vector2(5.6, 0.0), 0.45), -0.7, 0.35, 2.6)
			await _wait(dev, 0.2)
			var ways := {"dive": Vector2(0.75, 0.30), "low": Vector2(-0.7, 0.05), "leap": Vector2(0.0, 0.05), "duck": Vector2(0.0, 0.3), "catch": Vector2(0.05, 0.2)}
			var to: Vector2 = ways[parts[1]]
			it.keeper.skill = 5.0 if parts[1] != "leap" and parts[1] != "duck" else -5.0
			it.keeper.saves = 0
			var from := Vector2(2.6, 0.0)
			it.ball.put(it.field.spot(from, 0.16))
			it.ball.held = false
			var way: Vector3 = it.field.way_at(it.ball.global_position, Vector2(6.0, to.x) - from)
			it.ball.kick(way * 8.0 + it.ball.up() * (to.y * 9.0), "her kick")
		"match":
			var it = games["football"]
			_place(space, it.field, Vector2(-1.6, 1.2), Vector2(2.0, 0.0))
			it._ring_the_bell()
			if parts.size() > 1:
				# match-play: she runs behind the ball and kicks it toward the goal.
				var held := [-1.0]
				_robot(dev, func() -> void:
					var ball: Vector2 = it.field.where(it.ball.global_position)
					var her: Vector2 = it.field.where(player.global_position)
					var way: Vector2 = (Vector2(6.0, 0.0) - ball).normalized()
					held[0] -= 1.0 / 60.0
					if it.match_now != "play":
						_walk(player, player.global_position, 0.0)
					elif held[0] > 0.0:
						_walk(player, it.field.spot(her + way), 0.5)
					else:
						Input.action_release("interact")
						_walk(player, it.field.spot(ball - way * 0.5), 1.0)
						if held[0] < -0.8 and her.distance_to(ball) < 0.8 and (ball - her).dot(way) > 0.1:
							held[0] = 0.45
							Input.action_press("interact"))
		# molkky-rest, -play (Keila begins), -hers (her turn at once).
		"molkky":
			var it = games["molkky"]
			player.place(it.ground.dir(Vector2(0.3, 3.2)), it.ground.dir(Vector2(0.0, -1.0)))
			if parts[1] != "rest":
				it.begin()
			if parts[1] == "hers":
				it._next(true)
			if parts[1] == "winner":
				# (Three points to 50: a ring shows the peg.)
				it.goal = 50
				it.hers = 47
				it._next(true)
			if parts[1] == "side":
				it._next(true)
				_film(space, _her_middle(space), -1.7, 0.2, -0.2)
			if parts[1] == "end":
				it.hers = 24
				it._next(true)
		# stones-rest, -throw (pressed in time for so many jumps: stones-throw-9).
		"stones":
			var it = games["stones"]
			player.place(it.ground.dir(Vector2(0.0, 0.3)), it.ground.dir(Vector2(0.0, -4.0)))
			if parts[1] == "rest":
				return
			if parts[1] == "gold":
				it._throws = it.GOLDEN - 1
			it.begin()
			var many := int(parts[2]) if parts.size() > 2 else 8
			_robot(dev, func() -> void:
				if it.phase == "flies" and it.stone.jumps < many and it.stone.takes - it.stone.t < 0.06:
					it._press())
			if parts[1] == "side":
				_film(space, _her_middle(space), 1.6, 0.15, -0.35)
		# hopscotch-rest, -play-2 (the third round), -out (out of time).
		"hopscotch":
			var it = games["hopscotch"]
			if parts[1] == "start":
				player.place(it.ground.dir(it.START + Vector2(0.4, 0.9)), it.ground.dir(Vector2(5.0, -2.0)))
				return
			if parts[1] == "rest":
				player.place(it.ground.dir(Vector2(6.4, 0.9)), it.ground.dir(Vector2(5.6, -2.0)))
				it._cat_time = 0.0
				_film(space, func() -> Vector3: return it.ground.spot(Vector2(5.8, -2.0), 0.3), 0.0, 0.7, 2.0)
				return
			player.place(it.ground.dir(it.START), it.ground.dir(Vector2(5.0, -2.0)))
			it.begin()
			if parts[1] == "near":
				_film(space, _her_middle(space), -1.5, 0.1, -0.5)
			if parts.size() > 2:
				it.round_now = int(parts[2])
				it._start_round()
			var out: bool = parts[1] == "out"
			_robot(dev, func() -> void:
				if it.phase == "hops" and it._hop < 0.0 and it._pick < 0.0 and it._since > it._beat * (0.6 if out else 0.96):
					it._press())
		# hide-rest-0 (which yard), -play-0 (she goes from one to the next), -hers-0.
		"hide":
			var it = games["hide"]
			if it.yards.is_empty():
				it._build()
			it._move_to(it.yards[int(parts[2]) if parts.size() > 2 else 0])
			player.place(it.yard.ground.dir(Vector2(0.4, -3.6 if parts[1] == "rest" else -1.0)), it.yard.ground.dir(Vector2.ZERO))
			if parts[1] == "map":
				var eye: Vector3 = it.yard.ground.spot(Vector2(0.0, 0.1), 16.0)
				var view := Transform3D(Basis(), eye).looking_at(it.yard.ground.spot(Vector2.ZERO), (it.yard.ground.spot(Vector2(0.0, -3.0)) - it.yard.ground.spot(Vector2.ZERO)).normalized())
				player.rig.show_from(func() -> Transform3D: return view, 0.05)
				return
			if parts[1] == "rest":
				return
			if parts[1] == "top" or parts[1] == "tiptoe":
				# One in the hollow of the tree; the blanket that walks behind her back.
				await dev.get_tree().physics_frame
				games["hide"].games.count("hide", "rounds")
				it._find_places()
				var box = it.yard.boxes.filter(func(b) -> bool: return b.kind == "blanket")[0]
				for b in it.yard.boxes:
					b.full = b == box
				it._hides[0] = {"at": Vector2.ZERO, "box": null, "top": true, "found": false, "peek": 1.2, "hint": 9.0, "jump": -1.0, "from": Vector2.ZERO}
				it._hides[1] = {"at": box.at, "box": box, "found": false, "peek": 1.2, "hint": 9.0, "jump": -1.0, "from": box.at}
				for k in 4:
					it._settle_in(k)
				it._searched = 0.0
				it._go("seeks")
				if parts[1] == "top":
					player.place(it.yard.ground.dir(Vector2(0.5, -3.6)), it.yard.ground.dir(Vector2.ZERO))
					_film(space, func() -> Vector3: return it.yard.ground.spot(Vector2.ZERO, 1.1), -0.6, 0.5, 2.6)
				else:
					games["hide"].games.count("hide", "rounds")
					player.place(it.yard.ground.dir(box.at + Vector2(0.0, -2.4)), it.yard.ground.dir(box.at + Vector2(0.0, -6.0)))
					_film(space, func() -> Vector3: return box.global_position + box.global_position.normalized() * 0.5, 0.9, 0.7, 2.6)
				return
			if parts[1] == "peek":
				# How one of them hides (hide-peek-0-2), as seen from the side of the tree.
				await dev.get_tree().physics_frame
				it._find_places()
				var which := int(parts[3])
				for k in 4:
					it._settle_in(k)
				it._go("seeks")
				it._hides[which].peek = 2.6
				var at: Vector2 = it._hides[which].at
				player.place(it.yard.ground.dir(at * maxf(0.0, 1.0 - 2.6 / at.length())), it.yard.ground.dir(at + at.normalized().orthogonal() * 1.1))
				return
			it.hers = parts[1] == "hers"
			if parts[1] == "hunt":
				# Hippu looks for her: seen from above, she sits behind the first thing there is.
				await dev.get_tree().physics_frame
				it._find_places()
				var spots: Array = it._hides.filter(func(one: Dictionary) -> bool: return one.box == null)
				var mine: Vector2 = spots[0].at
				player.place(it.yard.ground.dir(mine), it.yard.ground.dir(Vector2.ZERO))
				it._begin_hiding()
				it._t = 9.0
				var eye: Vector3 = it.yard.ground.spot(mine * 0.5 + mine.normalized().orthogonal() * 7.0, 5.0)
				var view := Transform3D(Basis(), eye).looking_at(it.yard.ground.spot(mine * 0.5, 0.0), eye.normalized())
				player.rig.show_from(func() -> Transform3D: return view, 0.05)
				return
			if parts[1] == "lean":
				_film(space, _her_middle(space), 1.7, 0.1, -0.2)
			await dev.get_tree().physics_frame
			it.begin()
			var been := [0.0]
			_robot(dev, func() -> void:
				been[0] += 1.0 / 60.0
				if it.phase == "his_count" and been[0] > 2.0 and been[0] < 2.05:
					var best: Dictionary = {}
					it._find_places()
					for one: Dictionary in it._hides:
						if one.box == null:
							best = one
					if not best.is_empty():
						player.place(it.yard.ground.dir(best.at), it.yard.ground.dir(Vector2.ZERO))
				if it.phase != "seeks" or fmod(been[0], 2.2) > 0.02:
					return
				for one: Dictionary in it._hides:
					if not one.found:
						var at: Vector2 = one.at
						var side := at + at.normalized().orthogonal() * 0.95 - at.normalized() * 0.3
						player.place(it.yard.ground.dir(side), it.yard.ground.dir(at))
						if one.box != null:
							it._open(one.box)
						return)
		# bubbles-rest, -play (small ones, and big ones), -big, -late (burst on her nose), -ring (a tune in the ring), -eat (a big one swallows small ones).
		"bubbles":
			var it = games["bubbles"]
			player.place(it.ground.dir(it.STANDS), it.ground.dir(it.STANDS + Vector2(0.0, -4.0)))
			if parts[1] == "rest":
				player.place(it.ground.dir(Vector2(0.4, 3.2)), it.ground.dir(Vector2(0.2, 0.0)))
				return
			it.begin()
			var time := [0.0]
			_robot(dev, func() -> void:
				time[0] += 1.0 / 60.0
				if parts[1] == "ring":
					it.stance.yaw = -0.3
				var k := fmod(time[0], 3.0)
				var held: bool = {"play": k > 0.7 and k < 0.85 or k > 1.5 and k < 2.4, "big": time[0] > 0.7 and time[0] < 2.9, "late": k > 0.7, "ring": fmod(time[0], 1.3) > 0.7 and fmod(time[0], 1.3) < 0.8, "eat": time[0] > 0.7 and time[0] < 1.7 or time[0] > 2.2 and fmod(time[0], 0.9) < 0.1}[parts[1]]
				if held:
					Input.action_press("interact")
				else:
					Input.action_release("interact"))
		# tag-rest, -runs (she runs after it).
		"tag":
			var it = games["tag"]
			player.place(it.ground.dir(it.HOME + Vector2(1.6, 0.6)), it.ground.dir(it.HOME))
			it._wait = 0.0
			if parts[1] == "tease":
				return
			if parts[1] == "rest":
				_film(space, func() -> Vector3: return it.cat.global_position + it.cat.global_position.normalized() * 0.4, 1.7, 0.4, -0.6)
				return
			it.begin()
			if parts[1] == "side":
				_film(space, func() -> Vector3: return it.cat.global_position + it.cat.global_position.normalized() * 0.25, 1.5, 0.6, 0.6)
			_robot(dev, func() -> void:
				_walk(player, it.cat.global_position, 1.0 if it.phase == "runs" else 0.0))
		# course-rest, -run, -ready.
		"course":
			var it = games["course"]
			player.place(it.ground.dir(it.LINE + Vector2(-1.6, 1.5) if parts[1] == "rest" else it.LINE), it.ground.dir(Vector2(0.0, 0.6) if parts[1] == "rest" else it.GATE))
			if parts[1] == "rest":
				return
			it.begin()
			if parts[1] == "side":
				_film(space, _her_middle(space), 1.7, 0.1, -0.2)
			if parts[1] == "tunnel":
				player.place(it.ground.dir(Vector2(1.2, 1.7)), it.ground.dir(Vector2(4.0, 1.7)))
				it.stance.stop()
				it.phase = "runs"
				_film(space, func() -> Vector3: return it.ground.spot(Vector2(3.4, 1.7), 0.45), 1.3, 0.5, -2.6)
				_robot(dev, func() -> void: _walk(player, it.ground.spot(Vector2(6.0, 1.7)), 0.8))
			if parts[1] == "cat":
				# From above, all of it, with a girl who runs as in the test.
				var eye: Vector3 = it.ground.spot(Vector2(0.0, 6.2), 5.2)
				var view := Transform3D(Basis(), eye).looking_at(it.ground.spot(Vector2(0.0, 0.2), 0.0), eye.normalized())
				var time := [0.0]
				_robot(dev, func() -> void:
					time[0] += 1.0 / 60.0
					if time[0] > 2.6:
						player.rig.show_from(func() -> Transform3D: return view, 0.05)
					if it.phase == "runs" and player.is_on_floor() and time[0] > 2.7:
						Input.action_press("move_forward"))
		# cost-hide, cost-football ...: that game taken away, to measure what it costs (draws and triangles against -rest).
		"cost":
			var it = games[parts[1]]
			it.position = Vector3(0.0, 4000.0, 0.0)  # (horizon.gd shows and hides them itself)
			if parts[1] == "hide":
				player.place(it.yards[0].ground.dir(Vector2(0.4, -3.6)), it.yards[0].ground.dir(Vector2.ZERO))
			elif parts[1] == "course":
				player.place(it.ground.dir(it.LINE + Vector2(-1.6, 1.5)), it.ground.dir(Vector2(0.0, 0.6)))
			elif parts[1] == "molkky":
				player.place(it.ground.dir(Vector2(0.1, 2.5)), it.ground.dir(Vector2(0.0, -3.0)))
		"prize":
			_film(space, func() -> Vector3: return player.global_position + player.global_position.normalized() * 0.8, 0.8, 0.5, -3.4)
			space.find_child("Games", true, false).prize()


# ------------------------------------------------------------ the test

func _steps(dev: Node, seconds: float) -> void:
	for i in int(seconds * 60.0):
		await dev.get_tree().physics_frame


## Waits until `what` is so, but not for longer than `seconds`.
func _until(dev: Node, seconds: float, what: Callable) -> bool:
	for i in int(seconds * 60.0):
		if what.call():
			return true
		await dev.get_tree().physics_frame
	return what.call()


func _tap(dev: Node, action: String, seconds := 0.05) -> void:
	Input.action_press(action)
	await _steps(dev, seconds)
	Input.action_release(action)
	await _steps(dev, 0.05)


func run(dev: Node, space: Node) -> void:
	var player: CharacterBody3D = space.player
	var games := _games(space)
	await _steps(dev, 1.0)
	dev._check(games.size() == 8, "there are eight games (%d)" % games.size())
	await _test_football(dev, player, games["football"])
	await _test_molkky(dev, player, games["molkky"])
	await _test_stones(dev, player, games["stones"])
	await _test_hopscotch(dev, player, games["hopscotch"])
	await _test_hide(dev, player, games["hide"])
	await _test_hide_tricks(dev, player, games["hide"])
	await _test_tag(dev, player, games["tag"])
	await _test_bubbles(dev, player, games["bubbles"])
	await _test_course(dev, player, games["course"])
	dev._check(not player.riding, "she is on her own feet after all of them")


func _test_football(dev: Node, player: CharacterBody3D, it: Node) -> void:
	var ball: Node3D = it.ball
	var field: Node = it.field
	var at: Vector2 = field.where(ball.global_position)
	player.place(field.dir(at + Vector2(-0.8, 0.0)), field.dir(at))
	await _steps(dev, 0.3)
	Input.action_press("interact")
	await _steps(dev, 0.4)
	Input.action_release("interact")
	var flew := await _until(dev, 2.0, func() -> bool: return field.where(ball.global_position).distance_to(at) > 1.5)
	dev._check(flew, "football: □ kicks the ball away")
	# A match: a hard kick over the line comes back, and three goals end it.
	player.place(field.dir(Vector2(-1.6, 1.2)), field.dir(Vector2(2.0, 0.0)))
	await _steps(dev, 0.3)
	it.start_match()
	var plays := await _until(dev, 30.0, func() -> bool: return it.match_now == "play")
	dev._check(plays, "football: the bell begins a match, and the ball is brought to the middle")
	ball.kick(field.way_at(ball.global_position, Vector2(0.2, -1.0)) * 13.0 + ball.up() * 3.0, "her kick")
	var worst := 0.0
	for i in 60 * 4:
		await dev.get_tree().physics_frame
		worst = maxf(worst, absf(field.where(ball.global_position).y))
	dev._check(worst < 6.0, "football: in a match the ball does not run away over the planet (%.1f m)" % worst)
	for goal in 6:
		if it.match_now == "over":
			break
		await _until(dev, 30.0, func() -> bool: return it.match_now == "play" and not ball.held)
		it.keeper.skill = -5.0
		player.place(field.dir(Vector2(3.6, 0.0)), field.dir(Vector2(6.0, 0.0)))
		ball.put(field.spot(Vector2(5.2, 0.4), 0.2))
		ball.kick(field.way_at(ball.global_position, Vector2(1.0, 0.0)) * 9.0, "her kick")
		var before: int = it.red
		await _until(dev, 4.0, func() -> bool: return it.red > before or it.match_now == "over")
	var over := await _until(dev, 12.0, func() -> bool: return it.match_now == "over")
	dev._check(over and it.red >= 2, "football: three goals end it (%d-%d)" % [it.red, it.blue])
	await _until(dev, 8.0, func() -> bool: return it.match_now == "")
	player.place(field.dir(Vector2(0.0, 14.0)), field.dir(Vector2.ZERO))
	await _steps(dev, 0.5)


func _test_molkky(dev: Node, player: CharacterBody3D, it: Node) -> void:
	player.place(it.ground.dir(Vector2(0.1, 2.5)), it.ground.dir(Vector2(0.0, -3.0)))
	await _steps(dev, 0.4)
	await _tap(dev, "interact")
	dev._check(it.phase != "rest", "mölkky: □ begins it")
	var turn := await _until(dev, 25.0, func() -> bool: return it.phase == "hers")
	dev._check(turn, "mölkky: Keila throws first, and then it is her turn")
	await _steps(dev, 0.5)
	await _tap(dev, "interact", 0.7)
	var counted := await _until(dev, 12.0, func() -> bool: return it.phase in ["count", "rise", "keila"])
	dev._check(counted, "mölkky: her throw flies and is counted")
	await _until(dev, 25.0, func() -> bool: return it.phase == "hers")
	await _steps(dev, 0.5)
	# Three more to 50: that peg hops, and stands in its place again when she throws.
	it.goal = 50
	it.hers = 47
	it._t = 0.6
	await _steps(dev, 0.8)
	dev._check(it._hopper == it.pegs[2] and it._ring.visible, "mölkky: the peg that wins shows itself")
	it.hers = 10
	await _steps(dev, 0.1)
	dev._check(not it._ring.visible and it.pegs[2].global_transform.is_equal_approx(it._hopper_at), "mölkky: and stands still again")
	await _tap(dev, "jump")
	var left := await _until(dev, 2.0, func() -> bool: return not player.riding)
	dev._check(left, "mölkky: ✕ lets her go in the middle of it")
	await _steps(dev, 1.0)


func _test_stones(dev: Node, player: CharacterBody3D, it: Node) -> void:
	dev._check(it.world.planet.bank_distance(it.ground.dir(Vector2.ZERO)) > 0.4, "stones: she stands on dry land")
	var wet := true
	for k in 8:
		wet = wet and it.world.planet.water_depth(it.ground.dir(Vector2(0.0, -3.0 - 2.2 * k))) > 0.1
	dev._check(wet, "stones: and there is water before her for 18 metres")
	player.place(it.ground.dir(Vector2(0.0, 0.2)), it.ground.dir(Vector2(0.0, -3.0)))
	await _steps(dev, 0.4)
	await _tap(dev, "interact")
	await _until(dev, 3.0, func() -> bool: return it.phase == "flies")
	await _until(dev, 8.0, func() -> bool: return it.phase != "flies")
	dev._check(it.stone.jumps == 2, "stones: without a press it jumps twice (%d)" % it.stone.jumps)
	await _until(dev, 4.0, func() -> bool: return it.phase == "wait")
	# Pressing all the time is no way to win.
	await _tap(dev, "interact")
	await _until(dev, 3.0, func() -> bool: return it.phase == "flies")
	for i in 60 * 12:
		if it.phase != "flies":
			break
		if i % 14 == 0:
			it._press()
		await dev.get_tree().physics_frame
	dev._check(it.stone.jumps < 9, "stones: pressing all the time does not help (%d)" % it.stone.jumps)
	await _until(dev, 4.0, func() -> bool: return it.phase == "wait")
	await _tap(dev, "interact")
	var last := -1
	for i in 60 * 14:
		if it.phase == "flies" and it.stone.takes - it.stone.t < 0.10 and it.stone.jumps != last and it.stone.jumps < 6:
			last = it.stone.jumps
			Input.action_press("interact")
		elif it.phase in ["sinks", "ends"] and it.stone.jumps > 0:
			break
		else:
			Input.action_release("interact")
		await dev.get_tree().physics_frame
	Input.action_release("interact")
	dev._check(it.stone.jumps >= 7, "stones: pressed in time it goes on jumping (%d)" % it.stone.jumps)
	await _steps(dev, 1.6)
	dev._check(it.record == it.stone.jumps, "stones: that is the record on the stick")
	await _tap(dev, "jump")
	await _steps(dev, 0.5)
	dev._check(not player.riding and it.phase == "rest", "stones: ✕ lets her go")


func _test_hopscotch(dev: Node, player: CharacterBody3D, it: Node) -> void:
	player.place(it.ground.dir(it.START + Vector2(0.3, 0.0)), it.ground.dir(Vector2(5.0, -2.0)))
	await _steps(dev, 0.5)
	await _tap(dev, "interact")
	dev._check(it.phase == "toss", "hopscotch: □ begins it")
	for i in 60 * 14:
		if it.phase == "hops" and it._hop < 0.0 and it._pick < 0.0 and it._since > it._beat * 0.95:
			Input.action_press("interact")
		else:
			Input.action_release("interact")
		if it.round_now > 0:
			break
		await dev.get_tree().physics_frame
	Input.action_release("interact")
	dev._check(it.round_now == 1 and it.sways == 0, "hopscotch: there and back in time with the rings")
	for way: String in ["move_left", "move_right", "move_forward", "move_back"]:
		if it.phase == "rest":
			it.begin()
			await _steps(dev, 1.2)
		Input.action_press(way)
		await _steps(dev, 0.5)
		Input.action_release(way)
		await _steps(dev, 0.4)
		dev._check(not player.riding and it.phase == "rest", "hopscotch: she walks away when she likes (%s)" % way)


func _test_hide(dev: Node, player: CharacterBody3D, it: Node) -> void:
	for k in it.yards.size():
		var yard = it.yards[k]
		dev._check(it.world.planet.bank_distance(yard.ground.dir(Vector2.ZERO)) > 0.5, "hide-and-seek: tree %d stands on dry land" % k)
	for k in it.yards.size():
		it._move_to(it.yards[k])
		var behind := 0
		for time in 5:
			it._find_places()
			behind += it._hides.filter(func(one: Dictionary) -> bool: return one.box == null).size()
		it._everybody_out()
		dev._check(behind >= 5, "hide-and-seek: yard %d has places behind things (%.1f of 4)" % [k, behind / 5.0])
	it._move_to(it.yards[1])
	player.place(it.yard.ground.dir(Vector2(0.0, -1.1)), it.yard.ground.dir(Vector2.ZERO))
	await _steps(dev, 0.5)
	await _tap(dev, "interact")
	dev._check(it.phase == "leans", "hide-and-seek: □ begins it")
	var seeks := await _until(dev, 9.0, func() -> bool: return it.phase == "seeks")
	dev._check(seeks and not player.riding and not it._screen.visible, "hide-and-seek: she has counted to ten")
	for one: Dictionary in it._hides.duplicate():
		var at: Vector2 = one.at
		if one.has("top"):
			player.place(it.yard.ground.dir(Vector2(0.0, 4.0)), it.yard.ground.dir(Vector2.ZERO))
			await _steps(dev, 0.3)
			player.place(it.yard.ground.dir(Vector2(0.0, 1.2)), it.yard.ground.dir(Vector2.ZERO))
			await _steps(dev, 0.6)
			dev._check(one.found, "hide-and-seek: the one in the hollow of the tree is found when she comes back")
			continue
		# (From one side, or from another when something stands there.)
		for a: float in [1.0, -1.0, 2.0, 0.3]:
			player.place(it.yard.ground.dir(at + at.normalized().rotated(a * PI * 0.5) * 1.0), it.yard.ground.dir(at))
			await _steps(dev, 0.6)
			if one.box != null and not one.found:
				await _tap(dev, "interact")
			await _steps(dev, 0.6)
			if one.found:
				break
			print("  (not found from there: ", at, " she is ", it.yard.ground.where(player.global_position), " box ", one.box.kind if one.box != null else "none", " says ", player.near.prompt() if player.get("near") != null else "", ")")
	dev._check(it.found == 4, "hide-and-seek: all four are found (%d)" % it.found)
	await _until(dev, 8.0, func() -> bool: return it.phase == "rest")
	dev._check(it.hers, "hide-and-seek: next it is her turn to hide")
	player.place(it.yard.ground.dir(Vector2(0.0, -1.1)), it.yard.ground.dir(Vector2.ZERO))
	await _steps(dev, 0.4)
	await _tap(dev, "interact")
	dev._check(it.phase == "his_count", "hide-and-seek: Hippu counts")
	var ends := await _until(dev, 45.0, func() -> bool: return it.phase == "ends")
	dev._check(ends, "hide-and-seek: and finds her, or gives up")
	await _until(dev, 6.0, func() -> bool: return it.phase == "rest")


## The one in the hollow, and the blanket that walks when nobody looks.
func _test_hide_tricks(dev: Node, player: CharacterBody3D, it: Node) -> void:
	it.hers = false
	for k in 2:
		it.games.count("hide", "rounds")
	it._find_places()
	var box = it.yard.boxes.filter(func(b) -> bool: return b.kind == "blanket")[0]
	it._hides[0] = {"at": box.at, "box": box, "found": false, "peek": 0.0, "hint": 99.0, "jump": -1.0, "from": box.at}
	it._hides[1] = {"at": Vector2.ZERO, "box": null, "top": true, "found": false, "peek": 0.0, "hint": 99.0, "jump": -1.0, "from": Vector2.ZERO}
	for k in 4:
		it._settle_in(k)
	it.found = 0
	it._go("seeks")
	var home: Vector2 = box.at
	player.place(it.yard.ground.dir(home * 0.5), it.yard.ground.dir(home))
	await _steps(dev, 2.0)
	dev._check(box.at.distance_to(home) < 0.05, "hide-and-seek: the blanket lies still while she looks at it")
	player.place(it.yard.ground.dir(home * 0.5), it.yard.ground.dir(-home))
	await _steps(dev, 3.0)
	var walked: float = box.at.distance_to(home)
	dev._check(walked > 0.15 and walked < 2.6, "hide-and-seek: and walks when she looks away (%.2f m)" % walked)
	player.place(it.yard.ground.dir(Vector2(0.0, 4.5)), it.yard.ground.dir(Vector2(0.0, 9.0)))
	await _steps(dev, 0.3)
	player.place(it.yard.ground.dir(Vector2(0.0, 1.1)), it.yard.ground.dir(Vector2.ZERO))
	await _steps(dev, 0.5)
	dev._check(it._hides[1].found, "hide-and-seek: the one above her head is found when she comes back to the tree")
	player.place(it.yard.ground.dir(Vector2(0.0, 25.0)), it.yard.ground.dir(Vector2(0.0, 40.0)))
	await _steps(dev, 9.0)
	dev._check(it.phase == "rest" and box.at.distance_to(box.home) < 0.3, "hide-and-seek: when she goes away the blanket goes home")


func _test_tag(dev: Node, player: CharacterBody3D, it: Node) -> void:
	player.place(it.ground.dir(it.HOME + Vector2(1.2, 0.4)), it.ground.dir(it.HOME))
	await _steps(dev, 0.4)
	await _tap(dev, "interact")
	dev._check(it.phase == "runs", "tag: □ begins it")
	await _steps(dev, 2.5)
	var dry: bool = it.ground.where(it.cat.global_position).length() < it.ROUND + 2.0
	dev._check(dry, "tag: it keeps to the square")
	player.place(it.ground.dir(it.cat.at + Vector2(0.3, 0.0)), it.ground.dir(it.cat.at))
	var caught := await _until(dev, 1.5, func() -> bool: return it.catches == 1)
	dev._check(caught, "tag: she catches it")
	var touched := await _until(dev, 14.0, func() -> bool: return it.phase == "touched")
	dev._check(touched, "tag: then it catches her")
	player.place(it.ground.dir(Vector2(0.0, 24.0)), it.ground.dir(Vector2.ZERO))
	await _steps(dev, 0.3)
	dev._check(it.phase == "rest", "tag: it ends when she goes away")


func _test_bubbles(dev: Node, player: CharacterBody3D, it: Node) -> void:
	player.place(it.ground.dir(Vector2(0.9, 0.8)), it.ground.dir(Vector2.ZERO))
	await _steps(dev, 0.4)
	await _tap(dev, "interact")
	dev._check(it.phase == "ready", "bubbles: □ takes the hoop")
	await _steps(dev, 0.6)
	await _tap(dev, "interact", 2.1)
	var big := 0.0
	for one in it.bubbles:
		big = maxf(big, one.size if one.on else 0.0)
	dev._check(big > 0.45, "bubbles: held for long it is a big one (%.2f)" % big)
	var flew := await _until(dev, 9.0, func() -> bool: return not it._rides.is_empty())
	dev._check(flew, "bubbles: which takes a kitten along")
	var down := await _until(dev, 8.0, func() -> bool: return it._rides.is_empty())
	dev._check(down and it.cats[0].air.origin.y < 0.01, "bubbles: and lets it down again")
	# Toward the ring of the course: small ones play a tune there.
	var heard := 0
	for k in 7:
		var off := Vector2(it._hoop_at.x, it._hoop_at.z) - it.STANDS as Vector2
		it.stance.yaw = clampf(-atan2(off.x, -off.y), -0.6, 0.6)
		await _tap(dev, "interact")
		await _steps(dev, 1.8)
		heard = maxi(heard, it._note + it._tune * 13)
	await _steps(dev, 8.0)
	heard = maxi(heard, it._note + it._tune * 13)
	print("BUBBLES hoop at ", it._hoop_at, " of 35: ", heard)
	dev._check(heard >= 6, "bubbles: they play a tune in the ring (%d of 35)" % heard)
	await _tap(dev, "jump")
	await _steps(dev, 0.4)
	dev._check(not player.riding, "bubbles: ✕ lets her go")


## With the real buttons: forward, and ✕ before each piece.
func _test_course(dev: Node, player: CharacterBody3D, it: Node) -> void:
	player.place(it.ground.dir(it.LINE + Vector2(-0.4, 0.0)), it.ground.dir(it.LINE + Vector2(3.0, 0.0)))
	await _steps(dev, 0.4)
	await _tap(dev, "interact")
	dev._check(it.phase == "ready", "course: □ begins it")
	await _until(dev, 4.0, func() -> bool: return it.phase == "runs")
	await _lane(dev, player, it, Vector2(-3.9, 1.7), 1.0, [-2.75, -0.55], 4.6)
	dev._check(it.pieces[0].done and it.pieces[1].done and it.pieces[0].fell < 0.0 and it.pieces[1].fell < 0.0, "course: she jumps over the hurdles")
	dev._check(it.pieces[2].done, "course: and runs through the caterpillar")
	await _lane(dev, player, it, Vector2(5.0, -1.7), -1.0, [4.3, -0.55], -4.6)
	dev._check(it.pieces[3].done, "course: along the log")
	dev._check(it.pieces[4].done, "course: and through the ring")
	await _lane(dev, player, it, Vector2(-5.2, 1.7), 1.0, [], -3.4)
	dev._check(it.phase == "done", "course: and through the gate it ends")
	await _steps(dev, 3.4)


func _lane(dev: Node, player: CharacterBody3D, it: Node, from: Vector2, way: float, jumps: Array, to: float) -> void:
	player.place(it.ground.dir(from), it.ground.dir(from + Vector2(way * 3.0, 0.0)))
	await _steps(dev, 0.1)
	Input.action_press("move_forward")
	var next := 0
	for i in 60 * 6:
		var x: float = it.ground.where(player.global_position).x
		if next < jumps.size() and (x - float(jumps[next])) * way > 0.0:
			next += 1
			Input.action_press("jump")
		elif i % 8 == 0:
			Input.action_release("jump")
		if (x - to) * way > 0.0:
			break
		await dev.get_tree().physics_frame
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _steps(dev, 0.15)
