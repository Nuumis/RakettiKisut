extends RefCounted
## The animals with four legs: their bodies, how they move and what they do.

const Critter := preload("res://scripts/critter.gd")


## For the studio: critters in a row, e.g. --make=res://scripts/tests/elaimet1.gd:some --with=rabbit:0/rabbit:1/fox:0
## A third word is what it does: a mood (fox:0:sit), a speed (fox:0:1.3), or one of the things in four_legs.gd (fox:0:yawn);
## a fourth, "above", shows it from above (fox:0:sleep:above).
static func some(list: String) -> Dictionary:
	var made := {}
	for word in list.split("/", false):
		made[word] = _critter(word)
		if word.ends_with(":above"):
			var tipped := Node3D.new()
			tipped.add_child(made[word])
			made[word].rotation.x = deg_to_rad(-68.0)
			made[word].position = Vector3(0.0, 0.25, 0.0)
			made[word] = tipped
	return made


static func _critter(word: String) -> Node3D:
	var bits := word.split(":")
	var c := Critter.new()
	c.species = bits[0]
	c.variant = int(bits[1]) if bits.size() > 1 else 0
	# (The box that tells whether it is in sight would count as a part of the model in the studio.)
	c.ready.connect(func() -> void:
		if c.own != null and c.own.get("_seen") != null:
			c.own._seen.aabb = AABB(Vector3(0.0, 0.1, 0.0), Vector3.ONE * 0.01))
	if bits.size() > 2:
		var what := bits[2]
		if what in ["eat", "drink", "sit", "lie", "sleep", "alert", "ride", "hug"]:
			c.mood = what
		elif what.is_valid_float():
			c.pace = float(what)
			c.ready.connect(func() -> void:
				c.own.treadmill = true
				if bits.size() > 3 and bits[3] in ["ridden", "over"]:
					var girl: Node3D = load("res://scripts/girl.gd").new()
					c.own.seat().add_child(girl)
					girl.sit(true)
					girl.pose_as(c.own.rider)
				if bits.size() > 3 and bits[3] in ["jump", "over"]:
					c.get_tree().create_timer(0.35).timeout.connect(func() -> void: c.own.jump()))
		else:
			# (A moment later: being turned to face the camera would end it.)
			c.ready.connect(func() -> void:
				await c.get_tree().create_timer(0.3).timeout
				if is_instance_valid(c):
					c.own.begin(what if what != "joy" else c.own.happy))
	return c


## Only their heads, to look at the faces from near.
static func heads(list: String) -> Dictionary:
	var made := {}
	for word in list.split("/", false):
		made[word] = Bust.new(_critter(word))
	return made


class Bust extends Node3D:
	var _whom: Node3D

	func _init(whom: Node3D) -> void:
		_whom = whom

	func _ready() -> void:
		add_child(_whom)
		_whom.set_process(false)
		_whom.own._seen.free()
		var skin := _whom.find_child("Skin", true, false) as MeshInstance3D
		var bones := skin.get_parent() as Skeleton3D
		var wanted := {}
		for i in bones.get_bone_count():
			var b := i
			while b >= 0:
				if bones.get_bone_name(b) == "head":
					wanted[i] = true
				b = bones.get_bone_parent(b)
		var from := skin.mesh.surface_get_arrays(0)
		var pulls: PackedInt32Array = from[Mesh.ARRAY_BONES]
		var much: PackedFloat32Array = from[Mesh.ARRAY_WEIGHTS]
		var corners: PackedInt32Array = from[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		var place := {}
		var order := PackedInt32Array()
		for t in corners.size() / 3:
			var inside := 0
			for k in 3:
				var v := corners[t * 3 + k]
				var part := 0.0
				for j in 4:
					part += much[v * 4 + j] if wanted.has(pulls[v * 4 + j]) else 0.0
				inside += int(part > 0.3)
			if inside == 3:
				for k in 3:
					var v := corners[t * 3 + k]
					if not place.has(v):
						place[v] = order.size()
						order.append(v)
					keep.append(place[v])
		var to := []
		to.resize(Mesh.ARRAY_MAX)
		for kind in Mesh.ARRAY_MAX:
			if from[kind] == null or kind == Mesh.ARRAY_INDEX:
				continue
			var each: int = from[kind].size() / (from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var list = from[kind].duplicate()
			list.resize(order.size() * each)
			for i in order.size():
				for k in each:
					list[i * each + k] = from[kind][order[i] * each + k]
			to[kind] = list
		to[Mesh.ARRAY_INDEX] = keep
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, to, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		skin.mesh = mesh
		var box := mesh.get_aabb()
		skin.custom_aabb = box.grow(0.2)
		_whom.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		for other in _whom.find_children("*", "GeometryInstance3D", true, false):
			(other as GeometryInstance3D).visible = other == skin or _on_head(other, bones)

	func _on_head(node: Node, bones: Skeleton3D) -> bool:
		while node != null and node != bones:
			if node is BoneAttachment3D:
				return (node as BoneAttachment3D).bone_name in ["head", "jaw", "ear_l", "ear_r"]
			node = node.get_parent()
		return false


## Cats beside them, to compare.
static func cats() -> Dictionary:
	var made := {}
	for build in ["cat", "round", "kitten"]:
		var c = load("res://scripts/walking_cat.gd").new()
		c.build = build
		c.stripes = [Color("b2562a"), Color("8c3f1f")] if build == "cat" else []
		made[build] = c
	return made


## Every species of this area and how many coats each has.
const MOTHERS := preload("res://scripts/wildlife.gd").MOTHERS
const ALL := {"rabbit": 4, "fox": 2, "deer": 3, "doe": 3, "fawn": 3, "hedgehog": 1, "squirrel": 1, "capybara": 1, "mouse": 1, "badger": 1, "bear": 2, "monkey": 5,
		"pony": 2, "sheep": 3, "lamb": 3, "shorn_sheep": 1, "cow": 2, "calf": 2, "pig": 3, "piglet": 3, "goat": 2}


func run(dev: Node, space: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var player = space.player
	var life = space.here.wildlife
	# ---- the bodies
	var bad: Array[String] = []
	var slips: Array[String] = []
	var sinks: Array[String] = []
	var slow := {}
	for kind: String in ALL:
		for coat: int in ALL[kind]:
			var began := Time.get_ticks_usec()
			var c := _critter("%s:%d" % [kind, coat])
			space.add_child(c)
			slow[kind + (" first" if coat == 0 else " next")] = snappedf((Time.get_ticks_usec() - began) / 1000.0, 0.1)
			c.set_process(false)
			c.global_transform = Transform3D.IDENTITY
			if c.own == null or c.own.find_child("Skin", true, false) == null or Critter.name_of(kind) == "eläin":
				bad.append(kind)
			elif coat == 0:
				_try_poses(c, sinks)
				_try_gaits(c, slips)
			c.free()
	dev._check(bad.is_empty(), "every animal has its new body, in every coat %s" % [bad])
	dev._check(slips.is_empty(), "the feet that carry stay where they stand %s" % [slips])
	dev._check(sinks.is_empty(), "nothing goes into the ground, in any pose %s" % [sinks])
	print("  costs to make one, ms: ", slow)
	# ---- the pony
	var pony := _critter("pony:0")
	space.add_child(pony)
	pony.set_process(false)
	pony.global_transform = Transform3D.IDENTITY
	pony.own.driven = true
	var seat: Node3D = pony.own.seat()
	dev._check(absf(seat.position.y - 0.62) < 0.03, "the pony has a seat at 0.62 m (%.2f)" % seat.position.y)
	pony.pace = 5.0
	pony.own.treadmill = true
	var most := 0.0
	for k in 90:
		if k == 20:
			pony.own.jump()
		pony.own.step(1.0 / 60.0)
		most = maxf(most, seat.position.y)
	dev._check(most > 1.05 and not pony.own.is_jumping(), "it jumps with her on its back and lands again (%.2f m)" % most)
	pony.free()
	if life == null:
		return

	# ---- everybody who was asked for is here
	var asked := {}
	for plan: Array in life._planned:
		asked[plan[0]] = int(asked.get(plan[0], 0)) + int(plan[1])
	for one in life.beasts:
		asked[one.kind] = int(asked.get(one.kind, 0)) - 1
	var missing := asked.keys().filter(func(kind: String) -> bool: return asked[kind] != 0)
	dev._check(missing.is_empty(), "everybody has found a home %s" % [missing])

	# ---- petting and feeding
	var keep_counts: Dictionary = Game.counts.duplicate()
	var b = _one(life, "rabbit")
	await _beside(tree, player, life, b)
	dev._check(life.reach_distance(player.global_position) < 2.4 and life.prompt() == "[E]  Silitä (pupu)", "she can pet a rabbit (%s)" % life.prompt())
	await _press(tree)
	dev._check(not life._meal.is_empty() and life._meal["id"] == "", "she presses the button and holds out her hand")
	b = life._meal["beast"]
	var acts := {}
	var touch := INF
	var strokes := 0
	while not life._meal.is_empty() and strokes < 600:
		strokes += 1
		await tree.physics_frame
		acts[b.body.own._act] = true
		if not life._meal.is_empty() and life._meal["on"] > 0.95:
			touch = minf(touch, player.girl._own_r.global_position.distance_to(b.body.own.brow(b.body.own.stroked).origin))
	dev._check(acts.has("petted") and b.body.own._act == b.body.own.happy, "it comes and is stroked, and then it is glad (%s, %.1f s)" % [acts.keys(), strokes / 60.0])
	dev._check(touch < 0.09, "her hand is on its head (%.2f m)" % touch)
	# (And when she wants to go on, she goes.)
	await _beside(tree, player, life, b)
	await _press(tree)
	Input.action_press("move_back")
	for k in 20:
		await tree.physics_frame
	Input.action_release("move_back")
	dev._check(life._meal.is_empty(), "she can walk off at any time")
	Game.counts["carrot"] = 2
	Game.set_treat("carrot")
	await _beside(tree, player, life, b)
	life.reach_distance(player.global_position)
	dev._check(life.prompt() == "[E]  Syötä (pupu)", "with a carrot in her hand she can feed it (%s)" % life.prompt())
	life.interact(player)
	for k in 12:
		await tree.physics_frame
	player.leave(life._near(b.place, 0.1).rotated(b.facing, 0.1), b.place)
	for k in 10:
		await tree.physics_frame
	dev._check(life._meal.is_empty() and Game.count("carrot") == 2, "if she goes away, the carrot is still hers (%d)" % Game.count("carrot"))
	await _beside(tree, player, life, b)
	await _press(tree)
	# (Somebody else may have been nearer.)
	b = life._meal["beast"]
	var nose := -1.0
	var gap := INF
	var waited := 0
	while not life._meal.is_empty() and waited < 600:
		waited += 1
		await tree.physics_frame
		if life._meal.get("eaten", false):
			gap = minf(gap, (b.body.own.bones.global_transform * (b.body.own.bones.get_bone_global_pose(b.body.own.rig.head) * (b.body.own.rig.mouth - b.body.own.rig.rest[b.body.own.rig.head]))).distance_to(player.girl._own_l.global_position))
			var to_hand: Vector3 = player.girl._own_l.global_position - b.body.global_position
			to_hand -= b.place * to_hand.dot(b.place)
			nose = -b.body.global_basis.z.dot(to_hand.normalized())
	dev._check(Game.count("carrot") == 1 and b.friend, "it eats the carrot and is her friend (%d left, %.1f s)" % [Game.count("carrot"), waited / 60.0])
	dev._check(nose > 0.9, "with its nose to her hand (%.2f)" % nose)
	dev._check(gap < 0.09, "and its mouth at her hand (%.2f m)" % gap)
	dev._check(not (Game.extra.get("animal_friends", []) as Array).is_empty(), "and the game remembers it")
	life.reach_distance(player.global_position)
	dev._check(not life.prompt().contains("Syötä (pupu)"), "it is not hungry at once again (%s)" % life.prompt())
	Game.counts = keep_counts
	Game.changed.emit()

	# ---- how they take her
	var shy = null
	for one in life.beasts:
		if one.kind == "rabbit" and not one.friend:
			shy = one
	await _beside(tree, player, life, shy)
	shy.fled = 0.0
	shy.wait = 0.0
	var fled := false
	for k in 40:
		life._rush = 7.0
		player.velocity = (shy.body.global_position - player.global_position).normalized() * 7.0
		life._live(shy, 1.0 / 60.0, 2.5)
		fled = fled or (shy.going and shy.hurry > 2.0)
	var out: float = life._planet.arc(shy.goal, player.global_position.normalized())
	dev._check(fled and out > 3.0, "a rabbit runs off when she comes running (to %.1f m)" % out)
	player.velocity = Vector3.ZERO
	life._rush = 0.0
	# (Standing still: somebody comes to look, sooner or later.)
	var came := false
	# (puisto: 4 m away on a side where nothing stands between them)
	var hers: Vector3 = player.global_position.normalized()
	var side: Vector3 = shy.facing.cross(shy.place).normalized()
	for k in 16:
		shy.place = hers.rotated(side.slide(hers).normalized().rotated(hers, k * TAU / 16.0), 4.0 / life._planet.ground_radius)
		if life.world.may_walk(shy.place) and life._way_is_clear(shy.place, hers):
			break
	shy.going = false
	shy.body.mood = ""
	# (metsat: its sisters may be sitting round her already, and then no more come: send them off a little)
	for other in shy.group.members:
		if other != shy:
			other.visiting = false
			other.body.global_position += side * 6.0
	for k in 60:
		life._still = 9.0
		shy.visited = 0.0
		shy.part = maxi(shy.part, 0)
		life._come_to_look(shy, 4.0)
		came = came or shy.visiting
	dev._check(came, "when she stands still, a curious one comes closer")
	shy.visiting = false
	b.along = 20.0
	b.home = b.place
	var ahead: Vector3 = b.place.rotated(b.facing.cross(b.place).normalized(), 5.0 / life._planet.ground_radius)
	for turn in 12:
		var other_way := ahead.rotated(b.place, turn * TAU / 12.0)
		if life._way_is_clear(b.place, other_way):
			ahead = other_way
			break
	player.leave(ahead, ahead)
	b.going = false
	b.body.mood = ""
	for k in 60 * 9:
		life._tick += 1
		b.along = 20.0
		b.wait = minf(b.wait, 0.1)
		life._live(b, 1.0 / 60.0, b.body.global_position.distance_to(player.global_position))
	var near: float = life._planet.arc(b.place, player.global_position.normalized())
	dev._check(near < 3.2 and near > 0.4, "a friend comes along, and keeps out from under her feet (%.1f m)" % near)
	# ---- what they cost
	var clock := Time.get_ticks_usec()
	var steps := 0
	for one in life.beasts:
		if one.body.own != null and one.body.own.get("rig") != null:
			for k in 10:
				one.body.own.step(1.0 / 60.0)
				steps += 1
	print("  costs %.3f ms for a step of one animal" % ((Time.get_ticks_usec() - clock) / 1000.0 / steps))
	clock = Time.get_ticks_usec()
	for k in 60:
		life._physics_process(1.0 / 60.0)
	print("  costs %.3f ms for the life of all %d in one tick" % [(Time.get_ticks_usec() - clock) / 60000.0, life.beasts.size()])

	# ---- how they live, some time later
	var strays := 0
	var moods := {}
	for other in life.beasts:
		other.awake = true
	for k in 60 * 40:
		life._physics_process(1.0 / 20.0)
		if k % 200 == 0:
			for one in life.beasts:
				moods[one.body.mood] = true
	for one in life.beasts:
		if one.how == "ground" and one.tree.is_empty() and one.aim.is_empty() and space.here.planet.water_depth(one.place) > 0.03:
			strays += 1
	dev._check(strays == 0, "nobody has walked into the water (%d)" % strays)
	dev._check(moods.has("eat") and (moods.has("lie") or moods.has("sit")), "they graze and rest %s" % [moods.keys()])
	# ---- to the water
	var thirsty := 0
	var drank := []
	var far_off := 0.0
	for g in life._groups:
		if g.members.is_empty() or not g.life.has("drink") or g.members[0].mother != null:
			continue
		g.water = null
		var search := Time.get_ticks_usec()
		var found: bool = life._water_of(g) != Vector3.ZERO
		print("  water for %s: %s (%.1f ms)" % [g.kind, found, (Time.get_ticks_usec() - search) / 1000.0])
		if not found:
			continue
		thirsty += 1
		g.doing = "drink"
		g.middle = life._water_of(g)
		g.part += 1
		g.left = 60.0
		for one in g.members:
			one.wait = 0.0
			one.body.mood = ""
		var done := false
		for k in 60 * 20:
			for one in g.members:
				life._live(one, 1.0 / 30.0, 30.0)
				if one.body.mood == "drink":
					done = true
					var lips: Vector3 = (one.place + one.facing * (one.body.own.rig.mouth.z * -1.0) / life._planet.ground_radius).normalized()
					far_off = maxf(far_off, life._to_the_edge(lips, one.facing))
			g.left = 60.0
		if done:
			drank.append(g.kind)
		else:
			print("  does not drink: ", g.kind, " ", g.members[0].body.mood, " ", life._planet.arc(g.members[0].place, g.middle))
	print("  drink: %s of %d, their lips at most %.2f m from the water" % [drank, thirsty, far_off])
	dev._check(thirsty > 1 and drank.size() == thirsty, "they go to the water and drink (%d of %d)" % [drank.size(), thirsty])
	dev._check(far_off < 0.45, "with their lips at the water (%.2f m)" % far_off)
	# ---- up a tree
	var s = _one(life, "squirrel")
	if s != null:
		var there: Array = life._trees_near(s.home, 14.0)
		dev._check(not there.is_empty(), "the squirrel has trees")
		if not there.is_empty():
			s.tree = []
			s.place = (there[0][0] as Vector3).rotated(s.facing, 0.9 / space.here.planet.ground_radius)
			life._show(s)
			life._climb(s, there[0])
			var top := 0.0
			for k in 60 * 25:
				life._on_tree(s, 1.0 / 60.0, 30.0) if not s.tree.is_empty() else null
				top = maxf(top, s.high)
			dev._check(top > 1.5 and s.tree.is_empty(), "it runs up and comes down again (%.1f m)" % top)


func _press(tree: SceneTree) -> void:
	Input.action_press("interact")
	for k in 3:
		await tree.physics_frame
	Input.action_release("interact")
	for k in 3:
		await tree.physics_frame


func _one(life: Node, kind: String):
	for b in life.beasts:
		if b.kind == kind:
			return b
	return null


## Puts her a step away from an animal, which stays where it is for a while.
func _beside(tree: SceneTree, player: Node3D, life: Node, b) -> void:
	b.going = false
	b.wait = 6.0
	b.along = 0.0
	player.leave(b.place.rotated(b.facing.cross(b.place).normalized(), 1.0 / life._planet.ground_radius), b.place)
	for k in 8:
		await tree.physics_frame


func _try_poses(c: Node3D, sinks: Array[String]) -> void:
	for mood in ["", "eat", "drink", "sit", "lie", "sleep", "alert"]:
		c.mood = mood
		for k in 60:
			c.own.step(0.05)
		var low := 0.0
		for i in c.own.bones.get_bone_count():
			low = minf(low, c.own.bones.get_bone_global_pose(i).origin.y)
		if low < -0.1 * c.own.rig.leg:
			sinks.append("%s:%s %.3f" % [c.species, mood, low])
	c.mood = ""
	for k in 40:
		c.own.step(0.05)


func _try_gaits(c: Node3D, slips: Array[String]) -> void:
	var own = c.own
	own.treadmill = true
	for times: float in [0.45, 1.0, 2.2]:
		c.pace = sqrt(9.81 * own.rig.leg) * times
		var slid := 0.0
		var all := 0.0
		var before: Array = []
		for k in 150:
			own.step(1.0 / 60.0)
			var now: Array = []
			for foot in 4:
				var leg: Array = own.rig.legs[foot]
				var last: int = leg[3] if leg[3] >= 0 else leg[2]
				# (The middle of the sole: the foot may roll over it.)
				var pose: Transform3D = own.bones.get_bone_global_pose(last)
				now.append([pose * (own.rig.soles[foot] - own.rig.rest[last]), own._in_air[foot]])
			if k > 60 and not before.is_empty():
				for foot in 4:
					if not now[foot][1] and not before[foot][1]:
						slid += absf((now[foot][0].z - before[foot][0].z) - c.pace / 60.0)
						all += c.pace / 60.0
			before = now
		var worst := slid / maxf(all, 0.001)
		print("  slides %s %.1f m/s: %.0f %%" % [c.species, c.pace, worst * 100.0]) if worst > 0.06 else null
		if worst > 0.2:
			slips.append("%s at %.1f: %.0f %%" % [c.species, c.pace, worst * 100.0])
	own.treadmill = false
	c.pace = 0.0


# ------------------------------------------------------------ pictures

## show/KIND.MOOD+KIND.MOOD   some animals in a row in front of her; feed/KIND, pet/KIND, tree, walk/KIND, near/KIND (she stands by a herd)
func stage(dev: Node, space: Node, word: String) -> void:
	var tree: SceneTree = dev.get_tree()
	var player = space.player
	var life = space.here.wildlife
	var bits := word.split("/")
	var kind := bits[1] if bits.size() > 1 else ""
	match bits[0]:
		"flock":
			# A farm in the meadow, to watch how they live: flock/DOING (what the big ones do).
			var here: Vector3 = player.global_position.normalized()
			for old in life.beasts:
				old.body.queue_free()
			life.beasts.clear()
			life._groups.clear()
			life._nearest = null
			var from_new: int = life.beasts.size()
			for herd: Array in [["sheep", 4, [0, 2, 1]], ["lamb", 3, [0, 1, 2]], ["cow", 1, [0]], ["calf", 1, [0]], ["pony", 1, [0]], ["pig", 1, [1]], ["piglet", 3, [0, 1, 2]], ["goat", 1, [0]]]:
				life._settle_herd(herd[0], herd[1], herd[2], here, 4.5)
			for one in life.beasts.slice(from_new):
				one.awake = true
				if MOTHERS.has(one.kind):
					life._find_mother(one)
				elif kind != "":
					one.group.doing = kind
					one.group.left = 90.0
					one.group.part += 1
			var side: Vector3 = here.cross(Vector3(0.3, 0.2, 0.9)).normalized()
			player.leave(here.rotated(side, 5.0 / life._planet.ground_radius), here)
			var at: Vector3 = life._planet.ground_point(here)
			var from: Vector3 = life._planet.ground_point(here.rotated(side, 7.5 / life._planet.ground_radius)) + here * 2.4
			player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), from).looking_at(at + here * 0.2, here), 0.01)
			await tree.create_timer(6.0).timeout
		"racers", "mamma":
			# A racer on its bike, or the mother with her flower, close up.
			var it: Node3D = space.here.track.riders.riders[0]["node"] if bits[0] == "racers" else null
			if it == null:
				for one in space.here.find_children("*", "Node3D", true, false):
					if one.has_method("put_on_head") and one.scale.x > 1.4:
						it = one
			player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), it.to_global(Vector3(-0.7, 0.75, -1.25).rotated(Vector3.UP, float(bits[1]) if bits.size() > 1 else 0.0) * (1.6 if bits[0] == "racers" else 0.8))).looking_at(it.to_global(Vector3.UP * (0.8 if bits[0] == "racers" else 0.3)), it.global_basis.y), 0.01)
			await tree.create_timer(0.5).timeout
		"see":
			# A herd in its place, seen from her side: see/KIND/WHAT, WHAT is what the group does.
			var b = _one(life, kind)
			b.group.doing = bits[2]
			b.group.left = 60.0
			b.group.part += 1
			for one in b.group.members:
				one.awake = true
				one.wait = 0.0
			player.leave(life._near(b.place, 0.01).rotated(b.facing.cross(b.place).normalized(), 4.6 / life._planet.ground_radius), b.place)
			for k in 60 * 9:
				life._physics_process(1.0 / 30.0) if k % 2 == 0 else null
			var mid: Vector3 = b.place
			player.leave(mid.rotated(b.facing.cross(mid).normalized(), 3.4 / life._planet.ground_radius), mid)
			player.face_toward(b.body.global_position)
			# (The camera beside her, on the whole herd.)
			var up: Vector3 = mid
			var side: Vector3 = b.facing.cross(mid).normalized().rotated(up, float(bits[3]) if bits.size() > 3 else 0.5)
			var at: Vector3 = life._planet.ground_point(mid)
			var from: Vector3 = life._planet.ground_point((mid + side * 4.6 / life._planet.ground_radius).normalized()) + up * 1.35
			player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), from).looking_at(at + up * 0.35, up), 0.01)
			await tree.create_timer(0.4).timeout
		"drink":
			# Those of one kind who have water: drink/KIND.
			for g in life._groups:
				if g.members.size() > 0 and g.kind == kind and life._water_of(g) != Vector3.ZERO:
					g.doing = "drink"
					g.middle = life._water_of(g)
					g.part += 1
					for one in g.members:
						one.awake = true
						one.wait = 0.0
					var bank: Vector3 = g.middle
					var to: Vector3 = life._to_water(bank)
					player.leave(bank.rotated(bank.cross(to), -6.0 / life._planet.ground_radius), bank)
					for k in 30 * 14:
						g.left = 60.0
						for one in g.members:
							life._live(one, 1.0 / 30.0, 30.0)
					var at: Vector3 = life._planet.ground_point(bank)
					var from: Vector3 = at + (to.cross(bank) * 2.6 + to * 0.7) + bank * 1.0
					player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), from).looking_at(at + bank * 0.25 + to * 0.3, bank), 0.01)
					await tree.create_timer(0.8).timeout
					return
		"near", "feed", "pet":
			var b = _one(life, kind)
			if bits.size() > 2:
				b.body.queue_free()
				b.body = _critter(kind + ":" + bits[2])
				life.add_child(b.body)
				life._show(b)
			await _beside(tree, player, life, b)
			if bits[0] == "feed":
				var likes: Array = Critter.fact(kind, "FOOD", [])
				life.feed(b, "apple" if "apple" in likes else ("carrot" if "carrot" in likes else "blueberry"))
			elif bits[0] == "pet":
				life.pet(b)
		"put":
			# Another species before her: put/KIND/COUNT.
			for k in int(bits[2]) if bits.size() > 2 else 1:
				life.add_herd(kind, 1, [k], player.global_position.normalized(), 3.0)
				var plan: Array = life._planned.back()
				life._settle_herd(plan[0], plan[1], plan[2], plan[3], plan[4])
			await tree.create_timer(1.0).timeout
		"give", "stroke":
			# One of any species in the open meadow, and she feeds it or pets it.
			for old in life.beasts:
				old.body.visible = false
			life.add_herd(kind, 1, [int(bits[2]) if bits.size() > 2 else 0], player.global_position.normalized(), 2.0)
			var plan: Array = life._planned.back()
			life._settle_herd(plan[0], plan[1], plan[2], plan[3], plan[4])
			var b = life.beasts.back()
			await _beside(tree, player, life, b)
			if bits[0] == "give":
				var likes: Array = Critter.fact(kind, "FOOD", [])
				life.feed(b, "apple" if "apple" in likes else ("carrot" if "carrot" in likes else "blueberry"))
			else:
				life.pet(b)
		"tree":
			var b = _one(life, "squirrel")
			var there: Array = life._trees_near(b.home, 14.0)
			b.place = (there[0][0] as Vector3).rotated(b.facing, 0.9 / space.here.planet.ground_radius)
			life._show(b)
			player.leave((there[0][0] as Vector3).rotated(b.facing, 3.2 / space.here.planet.ground_radius), there[0][0])
			life._climb(b, there[0])
			var foot: Vector3 = there[0][1]
			var by: Vector3 = (player.global_position - foot).normalized()
			var eye: Vector3 = foot + by * 2.6 + there[0][2] * 1.3 + by.cross(there[0][2]) * 0.8
			player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), eye).looking_at(foot + there[0][2] * 1.0, there[0][2]), 0.01)
			await tree.create_timer(0.3).timeout
