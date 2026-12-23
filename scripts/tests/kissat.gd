extends RefCounted
## Cats at work (busy_cat.gd, cat_works/, stroking.gd, cat_group.gd): their paws are where their
## tools are, they say hello once, talk, are stroked, go home again, and play ball together.

const BusyCat := preload("res://scripts/busy_cat.gd")
const Works := preload("res://scripts/cat_works/all.gd")
const Planet := preload("res://scripts/planet.gd")
const Pal := preload("res://scripts/pal.gd")
const Decor := preload("res://scripts/decor.gd")

const MORE := ["knead", "bake", "sack", "water", "feed", "laundry", "tray", "sell", "fish", "roast", "sauna", "telescope", "snooze", "kite", "pram", "cheer", "dance", "box", "push", "tail", "claw", "chess", "lantern", "bubbles", "pounce", "fiddle", "pass"]
const TEN := ["wave", "sweep", "knit", "read", "paint", "drink", "accordion", "stir", "throw", "lounge"]
const BUILDS := ["cat", "slim", "round", "fluffy", "kitten"]


func run(dev: Node, space: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var player = space.player
	var world = space.here
	var hud = tree.root.find_child("Hud", true, false)
	await _rests(dev, world)
	await _paws(dev, world)
	await _seats(dev, world)
	await _more(dev, world)
	await _clothes(dev, world)
	# --- she comes near, it says hello, she talks to it
	var cat = BusyCat.place(world, _spot(player, 2.6, 0.0), Planet.up(player.global_position), {"name": "Villa", "coat": {"build": "round", "fur": Pal.CREAM},
			"work": "knit", "also": ["drink", "loaf"], "lines": ["Yksi silmukka ja toinen silmukka.", "Tästä tulee pitkä huivi."]})
	cat.body.always = true
	for i in 90:
		await tree.physics_frame
	dev._check(cat._hello_in > 90.0, "the cat sees her and says hello")
	dev._check(cat.body.work == "knit" and cat.work == "knit", "and it goes on knitting")
	await _walk_to(tree, player, cat, 1.2)
	dev._check(cat.prompt() == "[E]  Juttele (Villa)", "she can talk to it (%s)" % cat.prompt())
	var said: Array = []
	var changed := 0
	cat.called.connect(func(what: String) -> void: said.append(what))
	# (Other cats and animals walk about in the village: none of them may stand nearer than this one.)
	for other in tree.get_nodes_in_group("interactable"):
		if other != cat and other.can_process() and other.reach_distance(player.global_position) < 6.0:
			other.remove_from_group("interactable")
	for k in 3:
		cat._pet_next = 0.0
		await _press(tree, "interact")
		await _frames(tree, 6)
		dev._check(Game.ui_open and cat.body._doing != null and cat.body._doing._paused > 0.0, "the talk box opens and the cat rests its paws")
		var line: int = cat._last_line
		for i in 40:
			if not Game.ui_open:
				break
			await _press(tree, "interact")
			await _frames(tree, 4)
		dev._check(not Game.ui_open, "and closes after one line")
		await _frames(tree, 60)
		if k > 0:
			changed += 1 if line != _was else 0
		_was = line
	dev._check(changed == 2 and said == ["talk", "talk", "talk"], "it never says the same twice in a row")
	dev._check(hud != null, "")
	# --- she strokes it
	dev._check(cat.prompt() == "[E]  Silitä", "after that she can stroke it (%s)" % cat.prompt())
	await _press(tree, "interact")
	var strokes: Node = player.get_node_or_null(^"Stroking")
	dev._check(strokes != null and cat.body.work == "", "it puts its work away")
	var closest := INF
	var shut := 0.0
	for i in 420:
		await tree.process_frame
		if not is_instance_valid(strokes) or strokes._ends >= 0.0:
			break
		if strokes._stroke > 0.8:
			if strokes._press > 0.9:
				var hand: Vector3 = _palm(player.girl, strokes._side)
				closest = minf(closest, hand.distance_to(cat.body.back_spot(strokes._stroke_now()).origin))
			shut = maxf(shut, cat.body.stroked)
	dev._check(closest < 0.03, "her hand lies on its back (%.3f m)" % closest)
	dev._check(shut > 0.9, "and it enjoys it")
	var left := 15.0
	while left > 0.0:
		await tree.process_frame
		left -= tree.root.get_process_delta_time()
		if player.get_node_or_null(^"Stroking") == null and cat._doing == BusyCat.AT_WORK:
			break
	dev._check(cat._doing == BusyCat.AT_WORK and cat.body.position.length() < 0.02 and cat.body.work != "" or cat.work == "", "then it goes home and works again (%.3f m from its place)" % cat.body.position.length())
	dev._check(not player.girl._posture.is_valid(), "and she stands up")
	# --- she walks away in the middle of it
	await _walk_to(tree, player, cat, 1.0)
	cat._pet_next = 10.0
	await _press(tree, "interact")
	await _frames(tree, 90)
	dev._check(player.get_node_or_null(^"Stroking") != null, "she strokes it again")
	Input.action_press("move_back", 1.0)
	await _frames(tree, 50)
	Input.action_release("move_back")
	dev._check(not player.girl._posture.is_valid(), "she can walk away in the middle")
	left = 15.0
	while left > 0.0:
		await tree.process_frame
		left -= tree.root.get_process_delta_time()
		if cat._doing == BusyCat.AT_WORK:
			break
	dev._check(cat._doing == BusyCat.AT_WORK and cat.body.position.length() < 0.02, "and the cat goes home by itself")
	# --- or a story puts her somewhere else in the middle of it
	await _walk_to(tree, player, cat, 1.0)
	cat._pet_next = 10.0
	for attempt in 3:  # (the cat may still be turning round)
		await _press(tree, "interact")
		await _frames(tree, 150)
		if player.girl._posture.is_valid():
			break
	dev._check(player.girl._posture.is_valid(), "and once more")
	var was_at: Vector3 = Planet.up(player.global_position)
	player.place(_spot(player, -9.0, 0.0), was_at)
	await _frames(tree, 10)
	dev._check(not player.girl._posture.is_valid(), "when a story takes her away she gets up")
	player.place(was_at, Planet.up(cat.global_position))
	cat.queue_free()
	await _frames(tree, 5)
	dev._check(player.get_node_or_null(^"Stroking") == null or player.get_node(^"Stroking")._ends >= 0.0, "")
	# --- two throw a ball to each other
	var a = BusyCat.place(world, _spot(player, 3.0, -1.2), _spot(player, 3.0, 1.2), {"work": "throw", "greets": false})
	var b = BusyCat.place(world, _spot(player, 3.0, 1.2), _spot(player, 3.0, -1.2), {"work": "throw", "greets": false})
	var game = BusyCat.group([a, b], {"as": "ball"})
	var holders := {}
	left = 25.0  # (in seconds, not in pictures: those go by fast or slowly)
	while left > 0.0:
		await tree.process_frame
		left -= tree.root.get_process_delta_time()
		holders[game._has] = true
		if holders.size() == 2 and game._caught_times >= 2:
			break
	dev._check(game._caught_times >= 2, "two cats throw a ball to each other and catch it (%d times)" % game._caught_times)
	a.queue_free()
	b.queue_free()
	await _frames(tree, 5)


var _was := -1


## It goes from work to rest and back, by itself and when it is told to.
func _rests(dev: Node, world: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var cat = BusyCat.place(world, _spot(world.player, 5.0, 0.0), Planet.up(world.player.global_position),
			{"work": "loaf", "also": ["wash", "knit"], "every": Vector2(0.2, 0.4), "greets": false})
	dev._check(cat.work == "" and cat.body.work == "" and cat.body.sitting and cat.body.rest == "loaf", "a cat rests (%s)" % cat.body.rest)
	var seen := {}
	for i in 240:
		await tree.process_frame
		seen[cat.body.work if cat.body.work != "" else cat.body.rest] = true
		if seen.size() == 3:
			break
	dev._check(seen.size() == 3, "and does something else now and then %s" % [seen.keys()])
	cat._choices = []
	cat.work = "drink"
	dev._check(cat.work == "drink" and cat.body.work == "drink" and not cat.body.sitting, "it drinks when it is told to")
	cat.rest("sleep")
	dev._check(cat.work == "" and cat.body.work == "" and cat.body.rest == "sleep", "and sleeps when it is told to")
	cat.work = ""
	dev._check(cat.work == "" and cat.body.rest == "sit", "and sits when it has nothing to do")
	cat._doing = BusyCat.TALKING
	cat.work = "read"
	dev._check(cat.body.work == "", "while it talks it goes on listening")
	cat._go_on()
	dev._check(cat.body.work == "read", "and then takes up its book")
	cat.queue_free()
	await tree.process_frame


## Every work with every build: the paws really are on what they hold.
func _paws(dev: Node, world: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var player = world.player
	var cats: Array = []
	var began_ := Time.get_ticks_usec()
	for i in TEN.size():
		if i == 1:
			print("the first five cats took %.0f ms" % ((Time.get_ticks_usec() - began_) / 1000.0))
			began_ = Time.get_ticks_usec()
		for k in BUILDS.size():
			var cat = BusyCat.place(world, _spot(player, 6.0 + k * 1.6, (i - 4.5) * 1.6), Planet.up(player.global_position), {"coat": {"build": BUILDS[k]}, "work": TEN[i], "greets": false, "solid": false})
			cats.append(cat)
			cat.body.always = true
			dev._check(cat.body.work == TEN[i] and cat.body._doing != null, "%s does %s" % [BUILDS[k], TEN[i]]) if cat.body.work != TEN[i] else null
	print("and the other 45 of them %.1f ms each" % ((Time.get_ticks_usec() - began_) / 45000.0))
	var off := {}
	for step in 60:
		await tree.process_frame
		await tree.process_frame
		await tree.process_frame
		for cat in cats:
			for paw in 2:
				if cat.body._free[paw] > 0.99:
					var away: float = cat.body.global_transform.affine_inverse().basis.get_scale().x * (cat.body.global_transform * cat.body.paw_now(paw)).origin.distance_to(cat.body.global_transform * cat.body._goal[paw].origin)
					away = absf(away - 0.021)  # (one is the wrist, the other the middle of the pads)
					var key: String = cat.body.work
					if away > 0.012:
						print("MISS %.3f %s %s %s t %.2f of %.2f, mix %.2f, paw %d, goal %s, hand %s, shoulder %s, %.2f long, %d ms" % [away, key, cat.body.build, cat.body._doing.act, cat.body._doing.t, cat.body._doing.long, cat.body._doing._mix, paw,
								cat.body._goal[paw].origin, cat.body._places[cat.body.Bone.HAND_L + paw * 3], cat.body._places[cat.body.Bone.ARM_L + paw * 3], cat.body._long[paw], tree.root.get_process_delta_time() * 1000.0])
					if away > float(off.get(key, [0.0])[0]):
						off[key] = [away, cat.body.build, cat.body._doing.act, paw]
	for what in TEN:
		var worst: Array = off.get(what, [0.0, "-", "-", 0])
		dev._check(float(worst[0]) < 0.012, "%s: the paws are where they should be (%.3f m: %s, %s, paw %d)" % [what, worst[0], worst[1], worst[2], worst[3]])
	# How much one costs, in view and out of it.
	var cost := [0, 0]
	for seen in 2:
		for cat in cats:
			cat.body.always = seen == 0
		var began := Time.get_ticks_usec()
		for round in 20:
			for cat in cats:
				cat.body._process(1.0 / 60.0)
		cost[seen] = (Time.get_ticks_usec() - began) / (20 * cats.size())
	print("a cat at work costs %.2f ms a frame, and %.2f ms while nobody sees it" % [cost[0] / 1000.0, cost[1] / 1000.0])
	for cat in cats:
		cat.queue_free()
	await tree.process_frame


## On a bench it does what can be done there, and nothing else; and a band keeps time.
func _seats(dev: Node, world: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var player = world.player
	var bench := Node3D.new()
	world.stand(bench, _spot(player, 3.0, 0.0), Planet.up(player.global_position))
	var band: Array = []
	for i in 3:
		var seat := Node3D.new()
		seat.position = Vector3(0.4 * (i - 1), 0.30, 0.0)
		bench.add_child(seat)
		var cat = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"work": ["accordion", "accordion", "knit"][i], "also": ["read", "wash"], "every": Vector2(90, 99), "seat": seat, "greets": false})
		cat.body.always = true
		dev._check(cat.body._doing != null and cat.body._doing.pose == "chair", "a cat works on a seat (%s)" % cat.work)
		dev._check(cat._can("read") and cat.solid == null, "and is in nobody's way there")
		if i < 2:
			band.append(cat)
	# On a stage it stands as on the ground, with its own pot, and hops down to be stroked.
	var stage := Node3D.new()
	stage.position = Vector3(0.0, 0.30, 0.9)
	bench.add_child(stage)
	var cook = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"work": "stir", "on": stage, "greets": false})
	dev._check(cook.body.seat == "" and cook.body.work == "stir" and cook.solid != null, "a cat works on a stage")
	# Behind an edge it peeps over it, and hides to say hello.
	var edge := Node3D.new()
	edge.position = Vector3(0.0, 0.42, -0.9)
	bench.add_child(edge)
	var shy = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"work": "peek", "also": ["knit", "sit"], "seat": edge, "greets": false})
	shy.body.always = true
	dev._check(shy.body._doing != null and shy.body._doing.pose == "peek" and shy._choices == ["peek"], "a cat looks over an edge, and does nothing else there (%s)" % [shy._choices])
	shy.greet()
	var high: float = shy.body._places[5].y
	await _frames(tree, 55)
	dev._check(shy.body._places[5].y < high - 0.10, "it hides to say hello (%.2f m lower)" % (high - shy.body._places[5].y))
	await _frames(tree, 190)
	dev._check(absf(shy.body._places[5].y - high) < 0.05, "and there it is again")
	var beats := [0]
	var group = BusyCat.group(band, {"as": "band", "beat": 0.25, "on_beat": func(_n: int) -> void: beats[0] += 1})
	await _frames(tree, 240)
	dev._check(group._playing and beats[0] >= 10, "a band counts its beats (%d)" % beats[0])
	dev._check(absf(band[0].body._doing._where() - band[1].body._doing._where()) < 0.2, "and all of it plays the same one")
	bench.queue_free()
	await tree.process_frame


## The works of the second half: every act of each of them, one build after the other; and two at a chess board.
func _more(dev: Node, world: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	for i in MORE.size():
		var what: String = MORE[i]
		var how := {"coat": {"build": BUILDS[i % BUILDS.size()]}, "work": what, "greets": false, "solid": false}
		if what == "snooze":
			how["lies"] = 0.0
		var cat = BusyCat.place(world, _spot(world.player, 5.0, 0.0), Planet.up(world.player.global_position), how)
		var body = cat.body
		body.set_process(false)
		var fine: bool = body.work == what and body._doing != null
		var off := 0.0
		if fine:
			for act: String in body._doing.lengths:
				body._doing.go(act)
				var acts := 0
				while body._doing.act == act and body._doing.t < body._doing.long - 0.06 and acts < 400:
					acts += 1
					body._time += 1.0 / 30.0
					body._live(1.0 / 30.0)
					body._bend()
					for paw in 2:
						if body._free[paw] > 0.99:
							off = maxf(off, absf(body.paw_now(paw).origin.distance_to(body._goal[paw].origin) - 0.021))
		dev._check(fine and off < 0.02, "%s: a %s cat does all of it, its paws are where they should be (%.3f m)" % [what, how["coat"]["build"], off])
		cat.queue_free()
	await tree.process_frame
	var two: Array = []
	for i in 2:
		two.append(BusyCat.place(world, _spot(world.player, 4.0 + 0.56 * i, 0.0), _spot(world.player, 4.56 - 0.56 * i, 0.0), {"work": "chess", "greets": false, "solid": false}))
		two[i].body.set_process(false)
	var game = BusyCat.group(two, {"as": "chess"})
	var before: Array = two[0].body._doing.cells.duplicate()
	var moved := {}
	for i in 1500:
		game._process(1.0 / 30.0)
		for cat in two:
			cat.body._time += 1.0 / 30.0
			cat.body._live(1.0 / 30.0)
			cat.body._bend()
		var now: Array = two[0].body._doing.cells
		for k in 8:
			if now[k] != before[k]:
				moved[k / 4] = int(moved.get(k / 4, 0)) + 1
		before = now.duplicate()
	dev._check(int(moved.get(0, 0)) >= 1 and absi(int(moved.get(0, 0)) - int(moved.get(1, 0))) <= 1, "two cats play chess, each with its own pieces and in turn %s" % [moved])
	for cat in two:
		cat.queue_free()
	await tree.process_frame


## Everything there is to wear can be sewn onto every build.
func _clothes(dev: Node, world: Node) -> void:
	const Gear := preload("res://scripts/cat_gear.gd")
	var list := ["straw_red,shades_yellow,shawl_plum,apron", "chef,flour,medal,belt", "captain,whistle,backpack_red", "beret_red,satchel", "miller,ring_red", "visor_red", "headscarf_rose", "towel", "felt", "wreath", "crown", "phones_red", "bobble_red", "rainhat"]
	var bad := []
	var most := 0
	for i in list.size():
		for build in (BUILDS if i == 0 else [BUILDS[i % BUILDS.size()]]):
			var cat = BusyCat.place(world, _spot(world.player, 5.0, 0.0), Planet.up(world.player.global_position), {"coat": {"build": build}, "gear": list[i], "greets": false, "solid": false})
			var made: Array = Gear._sewn["%s|%s" % [build, list[i]]]
			if made[0] == null or (made[0] as Mesh).get_aabb().size.length() > 1.2:
				bad.append([build, list[i]])
			elif made[0] != null:
				most = maxi(most, (made[0] as Mesh).surface_get_array_index_len(0) / 3)
			cat.queue_free()
	dev._check(bad.is_empty(), "all clothes fit all cats %s (the most: %d triangles)" % [bad, most])
	await dev.get_tree().process_frame


static func _palm(girl: Node3D, side: float) -> Vector3:
	var fore: Node3D = girl._fore_r if side > 0.0 else girl._fore_l
	return fore.global_transform * Vector3(0.0, -0.126, 0.0)


func _frames(tree: SceneTree, many: int) -> void:
	for i in many:
		await tree.physics_frame


func _press(tree: SceneTree, action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		for i in 3:
			await tree.physics_frame
			await tree.process_frame


func _walk_to(tree: SceneTree, player: Node3D, cat: Node3D, near: float) -> void:
	var up := Planet.up(player.global_position)
	var way := cat.global_position - player.global_position
	way = (way - up * way.dot(up)).normalized()
	var to := cat.global_position - way * near
	player.set_physics_process(false)
	player.global_position = to.normalized() * (cat.global_position.length() + 0.02)
	player.facing = way
	player.set_physics_process(true)
	await _frames(tree, 30)


## A place on the ground so many metres before her and to her right.
static func _spot(player: Node3D, ahead: float, right: float) -> Vector3:
	var up := Planet.up(player.global_position)
	var f: Vector3 = player.facing
	f = (f - up * f.dot(up)).normalized()
	return (player.global_position + f * ahead + f.cross(up) * right).normalized()


# ------------------------------------------------------------ for pictures

const COATS := ["Mirri", "Nöpö", "jungle", "Kippari", "Lumi", "goods", "Raapa", "mars", "furniture", "Unikki"]


## stage=kissat:square, pet, pet:side, one:sweep, bench, company, band, story, ball, chess, party ...
## stage=kissat:see:WORK[:ACT:SECONDS[:TURN:METRES[:HIGH]]]  the nearest cat of a place that does this work, seen from
## before it (TURN in radians to the side, METRES away); print says where it is
func stage(dev: Node, space: Node, word: String) -> void:
	var tree: SceneTree = dev.get_tree()
	for old in tree.get_nodes_in_group("kissat_staged"):
		old.free()
	var player = space.player
	var world = space.here
	var parts := word.split(":")
	var up := Planet.up(player.global_position)
	match parts[0]:
		"square":
			var spots := [Vector2(-2.1, 3.0), Vector2(-1.1, 4.4), Vector2(0.0, 3.4), Vector2(1.1, 4.6), Vector2(2.1, 3.2), Vector2(-3.0, 5.4), Vector2(-0.4, 6.0), Vector2(2.6, 5.6), Vector2(-1.8, 7.0), Vector2(1.2, 7.0)]
			var order := ["sweep", "paint", "drink", "stir", "knit", "wave", "accordion", "throw", "lounge", "read"]
			for i in 10:
				var at: Vector2 = spots[i]
				var turn := -0.75 if order[i] in ["paint", "throw"] else (0.5 if i % 2 == 0 else -0.5)
				_put(world, player, at.y, at.x, turn, {"coat": COATS[i], "work": order[i], "greets": false})
			if parts.size() > 1:
				_eye(player, 0.2, 0.0, 0.95, 5.0, 0.0, 0.2)
		"see":
			var best: Node3D = null
			for one in tree.get_nodes_in_group("interactable"):
				if one is BusyCat and parts[1] in one._choices and (best == null or player.global_position.distance_to(one.global_position) < player.global_position.distance_to(best.global_position)):
					best = one
			if best == null:
				print("photo: no cat with the work ", parts[1])
				return
			best.greets = false
			best.work = parts[1]
			var from := Transform3D(best.global_basis.orthonormalized(), best.global_position)
			var turn := float(parts[4]) if parts.size() > 4 else 0.6
			var far := float(parts[5]) if parts.size() > 5 else 1.8
			var high := float(parts[6]) if parts.size() > 6 else 0.62
			player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), from * Vector3(sin(turn) * far, high, -cos(turn) * far)).looking_at(from * Vector3(0.0, 0.32, -0.12), from.basis.y), 0.01)
			await tree.create_timer(0.8).timeout
			if best.body._doing != null and parts.size() > 3:
				best.body._doing.go(parts[2])
				await tree.create_timer(float(parts[3])).timeout
			print("photo: ", parts[1], " is ", snappedf(player.global_position.distance_to(best.global_position), 0.1), " m from her, does ", best.body.work, " ", best.body._doing.act if best.body._doing != null else "nothing")
		"far":
			# far:METRES[:full]  ten cats so far away; "full" draws them with all their triangles, to compare
			for i in 10:
				var cat := _put(world, player, float(parts[1]) + 0.9 * (i / 5), ((i % 5) - 2) * 0.8, 0.4 * ((i % 5) - 2), {"coat": COATS[i], "work": ["sweep", "dance", "tray", "", "cheer"][i % 5], "gear": ["straw_red", "", "apron", "backpack_denim", ""][i % 5], "greets": false})
				if parts.size() > 2:
					for shape: GeometryInstance3D in cat.find_children("*", "MeshInstance3D", true, false):
						shape.lod_bias = 128.0
			await tree.create_timer(0.8).timeout
		"empty":
			_eye(player, 0.2, 0.0, 0.95, 5.0, 0.0, 0.2)
		"one":
			_put(world, player, 1.9, 0.0, float(parts[2]) if parts.size() > 2 else 0.6, {"coat": parts[3] if parts.size() > 3 else "Mirri", "work": parts[1], "greets": false})
			_eye(player, 0.75, 0.0, 0.62, 1.9, 0.0, 0.27)
		"hands":
			# reach(), hold() and carry() of any cat: two show what they have, one reaches, one carries
			var Cats := preload("res://scripts/walking_cat.gd")
			var Cast := preload("res://scripts/cat_cast.gd")
			var cats: Array = []
			for i in 5:
				var cat = Cats.new()
				Cast.dress(cat, Cast.NAMED.get(COATS[i], Cast.KEEPERS.get(COATS[i], {})))
				cat.sitting = i == 2
				cat.rest = "sit"
				var at := _spot(player, [2.0, 2.0, 1.75, 2.6, 1.75][i], [-1.05, -0.45, 0.10, 1.15, 0.85][i])
				world.stand(cat, at, (at + (player.global_position.normalized() - at).normalized().rotated(at, [0.5, -0.4, 1.2, 1.5, -1.2][i]) * 0.05).normalized())
				cat.add_to_group("kissat_staged")
				cats.append(cat)
			await tree.process_frame
			cats[0].hold(Decor.fish(), cats[0].BOTH, Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 0.30), Vector3.ZERO))
			cats[1].hold(Decor.held("lollipop"), cats[1].RIGHT, Transform3D(Basis(Vector3.UP, 0.3).scaled(Vector3.ONE * 1.1), Vector3.ZERO))
			cats[3].carry(Decor.fish(), Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 0.30), Vector3.ZERO))
			var bell := Decor.candy()
			world.add_child(bell)
			bell.add_to_group("kissat_staged")
			bell.global_transform = cats[2].global_transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.10), Vector3(0.05, 0.36, -0.30))
			var ball := preload("res://scripts/clay.gd").still(world, "cat_ball")
			ball.add_to_group("kissat_staged")
			ball.global_transform = cats[4].global_transform * Transform3D(Basis.IDENTITY, Vector3(0.05, 0.045, -0.34))
			var from: Vector3 = cats[3].global_position
			var way: Vector3 = -cats[3].global_basis.z
			var began := Time.get_ticks_msec()
			_eye(player, 0.25, 0.05, 0.80, 2.0, 0.05, 0.27)
			var each := func() -> void:
				if not is_instance_valid(cats[3]) or not cats[3].is_inside_tree():
					return
				var s := (Time.get_ticks_msec() - began) / 1000.0
				cats[2].reach(cats[2].RIGHT, bell.global_position + cats[2].global_basis * Vector3(0.0, -0.03 + 0.03 * sin(s * 5.0), 0.03), cats[2].global_basis * Vector3(0.0, 0.2, -1.0))
				cats[4].reach(cats[4].RIGHT, ball.global_position + cats[4].global_basis * Vector3(0.0, 0.05 + 0.05 * absf(sin(s * 4.0)), 0.01))
				cats[4].watching = true
				cats[4].watch_point = ball.global_position
				cats[2].watching = true
				cats[2].watch_point = bell.global_position
				cats[3].pace = 0.45
				cats[3].global_position = from + way * (fmod(s, 5.0) * 0.45 - 1.1)
			tree.process_frame.connect(each)
			cats[3].tree_exiting.connect(func() -> void: tree.process_frame.disconnect(each))
			if parts.size() > 1:
				await tree.create_timer(1.0).timeout
				cats[0]._doing.go("show")
				cats[1]._doing.go("show")
		"stray":
			# she strokes one of the cats that wander about in the village (wander_cats.gd)
			var strays = tree.get_first_node_in_group("cat_keeper")
			var one = strays.cats[0]
			one.place = _spot(player, 1.3, 0.5)
			strays._show(one)
			await tree.create_timer(0.3).timeout
			strays.interact(player)
		"talk":
			# talk:WORK:name  she talks to it, in the box; talk:WORK  in its bubble
			var cat = _put(world, player, 1.0, 0.62, 0.5, {"coat": "Raapa", "name": parts[2] if parts.size() > 2 else "", "work": parts[1], "greets": false,
					"lines": ["Tästä tulee pitkä huivi. Hyvin pitkä.", "Yksi silmukka, ja toinen silmukka."]})
			await tree.create_timer(1.0).timeout
			cat.interact(player)
		"pet":
			# pet:VIEW:COAT:TURN  she begins to stroke a cat that sits before her
			var view := parts[1] if parts.size() > 1 else ""
			var cat = _put(world, player, 1.1, 0.35, float(parts[3]) if parts.size() > 3 else 0.7, {"coat": parts[2] if parts.size() > 2 else "Mirri", "work": "knit", "greets": false})
			await tree.create_timer(0.3).timeout
			cat.interact(player)
			if view != "":
				var from: Vector3 = {"side": Vector3(1.15, 0.35, 0.1), "over": Vector3(0.2, 1.5, 0.4), "face": Vector3(0.1, 0.5, 1.5), "left": Vector3(-1.2, 0.4, 0.3), "near": Vector3(0.62, 0.40, 0.62), "far": Vector3(1.9, 0.9, 1.5)}[view]
				player.rig.show_from(func() -> Transform3D:
					var f: Vector3 = player.get_node(^"Stroking")._start_facing if player.get_node_or_null(^"Stroking") != null else player.facing
					var middle: Vector3 = player.global_position + f * 0.14 + up * 0.32
					return Transform3D(Basis(), middle + f.cross(up) * from.x + up * from.y + f * from.z).looking_at(middle, up), 0.01)
		"bench":
			# bench:WORK:TURN  one that sits on a bench; bench:WORK:TURN:pet strokes it
			var bench := Node3D.new()
			var Build := preload("res://scripts/build.gd")
			var wood := preload("res://scripts/mat.gd").pair(Pal.WOOD)
			Build.box(bench, Vector3(0.9, 0.05, 0.30), wood, Vector3(0.0, 0.275, 0.0))
			for x: float in [-0.36, 0.36]:
				Build.box(bench, Vector3(0.06, 0.26, 0.24), wood, Vector3(x, 0.13, 0.0))
			Decor.solid_box(bench, Vector3(0.9, 0.30, 0.30), Vector3(0.0, 0.15, 0.0))
			bench.add_to_group("kissat_staged")
			var dir := _spot(player, 1.5, 0.1)
			var turn := float(parts[2]) if parts.size() > 2 else 0.4
			var to_her: Vector3 = player.global_position.normalized() - dir
			to_her = (to_her - dir * to_her.dot(dir)).normalized().rotated(dir, turn)
			world.stand(bench, dir, (dir + to_her * 0.05).normalized())
			var seat := Node3D.new()
			seat.position = Vector3(-0.12, 0.30, 0.0)
			bench.add_child(seat)
			var cat = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"coat": "Kippari", "work": parts[1], "seat": seat, "greets": false})
			await tree.create_timer(0.3).timeout
			if parts.size() > 3:
				cat.interact(player)
			else:
				_eye(player, 0.35, 0.0, 0.85, 1.5, 0.1, 0.42)
		"pot":
			# pot:TURN  it stands on a stool and stirs a pot that is not its own
			var kitchen := Node3D.new()
			var Build := preload("res://scripts/build.gd")
			var Mat := preload("res://scripts/mat.gd")
			Build.box(kitchen, Vector3(0.34, 0.12, 0.30), Mat.pair(Pal.WOOD), Vector3(0.0, 0.06, 0.05))
			Build.box(kitchen, Vector3(0.42, 0.24, 0.30), Mat.pair(Pal.ROCK), Vector3(0.0, 0.12, -0.30))
			Build.cylinder(kitchen, 0.115, 0.095, 0.12, Mat.pair(Pal.DENIM), Vector3(0.0, 0.30, -0.28))
			Build.cylinder(kitchen, 0.10, 0.10, 0.01, Mat.pair(Pal.CREAM), Vector3(0.0, 0.358, -0.28))
			var dir := _spot(player, 1.5, 0.1)
			var turn := float(parts[1]) if parts.size() > 1 else 0.4
			var to_her: Vector3 = player.global_position.normalized() - dir
			to_her = (to_her - dir * to_her.dot(dir)).normalized().rotated(dir, turn)
			kitchen.add_to_group("kissat_staged")
			world.stand(kitchen, dir, (dir + to_her * 0.05).normalized())
			var stool := Node3D.new()
			stool.position = Vector3(0.0, 0.12, 0.0)
			kitchen.add_child(stool)
			BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"coat": "Kippari", "work": "stir", "on": stool, "pot": Vector3(0.0, 0.24, -0.28), "greets": false})
			await tree.create_timer(0.3).timeout
			_eye(player, 0.35, 0.0, 0.85, 1.5, 0.1, 0.42)
		"peek":
			# peek:TURN[:pet[:over]]  two look over a garden wall (one comes to be stroked, seen from here)
			var wall := Node3D.new()
			var Build := preload("res://scripts/build.gd")
			var Mat := preload("res://scripts/mat.gd")
			Build.box(wall, Vector3(1.5, 0.42, 0.10), Mat.pair(Pal.ROCK), Vector3(0.0, 0.21, 0.0))
			Build.box(wall, Vector3(1.56, 0.03, 0.14), Mat.pair(Pal.CREAM), Vector3(0.0, 0.42, 0.0))
			Decor.solid_box(wall, Vector3(1.5, 0.44, 0.12), Vector3(0.0, 0.22, 0.0))
			var dir := _spot(player, 1.6, 0.1)
			var turn := float(parts[1]) if parts.size() > 1 else 0.2
			var to_her: Vector3 = player.global_position.normalized() - dir
			to_her = (to_her - dir * to_her.dot(dir)).normalized().rotated(dir, turn)
			wall.add_to_group("kissat_staged")
			world.stand(wall, dir, (dir + to_her * 0.05).normalized())
			var cats := []
			for i in 2:
				var edge := Node3D.new()
				edge.position = Vector3(-0.22 if i == 0 else 0.24, 0.435, 0.045)
				wall.add_child(edge)
				cats.append(BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"coat": ["Kippari", {"build": "kitten", "fur": Pal.GINGER, "socks": Pal.WHITE, "bib": 0.5}][i], "work": "peek", "seat": edge}))
			await tree.create_timer(0.3).timeout
			if parts.size() > 2:
				cats[0].interact(player)
			if parts.size() != 3:
				_eye(player, 0.35, 0.6 if parts.size() > 2 else 0.0, 0.80, 1.4, 0.1, 0.38)
		"company", "band", "story", "ball", "chess", "party", "row":
			_together(world, player, parts[0])
			_eye(player, 1.5, 0.45 if parts[0] == "story" else 0.0, 0.72, 3.1, 0.2 if parts[0] == "story" else 0.0, 0.27)


## The camera stands so many metres before her and looks at a place further on.
func _eye(player: Node3D, ahead: float, right: float, high: float, to_ahead: float, to_right: float, to_high: float) -> void:
	var up := Planet.up(player.global_position)
	var f: Vector3 = player.facing
	var x := f.cross(up)
	var from: Vector3 = _spot(player, ahead, right) * player.global_position.length() + up * high
	var to: Vector3 = _spot(player, to_ahead, to_right) * player.global_position.length() + up * to_high
	player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), from).looking_at(to, up), 0.01)


func _put(world, player: Node3D, ahead: float, right: float, turn: float, how: Dictionary) -> Node3D:
	# `turn`: 0 looks at her, + to her right.
	var dir := _spot(player, ahead, right)
	var up := dir
	var to_her := (player.global_position.normalized() - dir)
	to_her = (to_her - up * to_her.dot(up)).normalized().rotated(up, turn)
	var cat = BusyCat.place(world, dir, (dir + to_her * 0.05).normalized(), how)
	cat.add_to_group("kissat_staged")
	return cat


func _together(world, player: Node3D, kind: String) -> void:
	var cats: Array = []
	match kind:
		"company":
			for i in 3:
				cats.append(_put(world, player, 3.0 + (0.35 if i == 1 else 0.0), (i - 1) * 0.62, (1 - i) * 0.7, {"coat": COATS[i], "work": "drink"}))
		"band":
			for i in 3:
				cats.append(_put(world, player, 3.0, (i - 1) * 0.8, (1 - i) * 0.3, {"coat": COATS[i + 3], "work": ["fiddle", "accordion", "fiddle"][i], "gear": ["beret_red", "", "bow_red"][i]}))
		"story":
			cats.append(_put(world, player, 3.0, 0.7, 0.7, {"coat": "goods", "work": "read"}))
			for i in 3:
				var cat = _put(world, player, 2.5 + i * 0.42, -0.4 + 0.10 * absf(i - 1), 0.0, {"coat": {"build": "kitten", "fur": [Pal.GINGER, Pal.GREY, Pal.WHITE][i], "belly": Pal.WHITE}, "work": "sit"})
				cat.look_at(cats[0].global_position, Planet.up(cat.global_position))
				cats.append(cat)
		"chess":
			for i in 2:
				cats.append(_put(world, player, 2.6, 0.28 * (1 - 2 * i), 0.0, {"coat": ["Kippari", "Raapa"][i], "work": "chess", "gear": ["glasses", "beret_red"][i]}))
			cats[0].look_at(cats[1].global_position, Planet.up(cats[0].global_position))
			cats[1].look_at(cats[0].global_position, Planet.up(cats[1].global_position))
		"party":
			for i in 5:
				cats.append(_put(world, player, 3.0 + 0.5 * (i % 2), (i - 2) * 0.62, 0.3 * (2 - i), {"coat": COATS[i + 2], "work": ["dance", "cheer", "accordion", "dance", "park_drum"][i], "gear": ["wreath", "crown", "", "bobble_red", ""][i]}))
		"row":
			for i in 4:
				cats.append(_put(world, player, 3.0, (i - 1.5) * 0.44, 0.0, {"coat": COATS[i + 1], "work": "pass", "gear": ["straw_red", "", "headscarf_rose", "cap_denim"][i]}))
			cats.reverse()
		"ball":
			cats.append(_put(world, player, 3.2, -1.2, 0.0, {"coat": "Mirri", "work": "throw"}))
			cats.append(_put(world, player, 3.2, 1.2, 0.0, {"coat": "Raapa", "work": "throw"}))
			cats[0].look_at(cats[1].global_position, Planet.up(cats[0].global_position))
			cats[1].look_at(cats[0].global_position, Planet.up(cats[1].global_position))
	BusyCat.group(cats, {"as": kind})
