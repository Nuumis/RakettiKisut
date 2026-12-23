extends RefCounted
## Tests and pictures of the birds, the water animals and the small ones.
##
## For the studio (scripts/studio.gd):
##   --make=res://scripts/tests/elaimet2.gd:show --with=bird:0,duck:1      each from all sides, or --row
##   --make=res://scripts/tests/elaimet2.gd:strip --with=bird:0,peck,8,0.1 --row     one act, 8 moments of it
## For an album (stage=elaimet2:...), animals round her:  bird:0@1,2@peck+duck:4@0,5@swim
##   what@metres to her right, metres ahead of her@what it does (go, swim, fly, a mood, the name of an act; nothing: it stands)
##   and maybe @which way it looks (degrees; 0: the way she looks, 180: at her).
##   by@0.9,0.3,0.5@0.15 puts the camera beside the first of them (to its right, ahead, up) and lets it look 0.15 m above its feet.
##   cam@2,1,0.8@0,3,0.2 puts the camera 2 m to her right, 1 m ahead and 0.8 m up, and lets it look at the second place.
## The words for strip: the animal, what it does (the name of an act, or go, swim, fly, sit, sleep, watch,
## alert, stand), how many pictures, seconds between them, and maybe when the first one is and how fast it goes.

const Critter := preload("res://scripts/critter.gd")


## The animals named, e.g. "bird:0", "duck:1".
static func show(a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "") -> Dictionary:
	var made := {}
	for word: String in [a, b, c, d, e, f, g, h]:
		if word == "":
			continue
		made[word] = _animal(word)
	return made


## All of these made equally big, for looking at faces and outlines: "bird:0+duck:1+..."
static func faces(words := "") -> Dictionary:
	var made := {}
	for word: String in words.split("+", false):
		var one := Portrait.new()
		one.animal = word
		made[word] = one
	return made


## An animal blown up (or down) to one metre.
class Portrait extends Node3D:
	var animal := ""

	func _ready() -> void:
		var one: Node3D = load("res://scripts/tests/elaimet2.gd")._animal(animal)
		add_child(one)
		one.set_process(false)
		if one.own == null:
			return
		one.own.rng.seed = 3
		one.own.settle()
		for i in 40:
			one.own.live(1.0 / 60.0)
		var box := AABB()
		for m: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
			if m.mesh is ArrayMesh:
				var b: AABB = one.global_transform.affine_inverse() * m.global_transform * m.mesh.get_aabb()
				box = b if box.size == Vector3.ZERO else box.merge(b)
		var much := 1.0 / maxf(maxf(box.size.x * 0.8, box.size.z), box.size.y)
		one.scale = Vector3.ONE * much
		one.position = Vector3(-box.get_center().x, -minf(box.position.y, 0.0), -box.get_center().z) * much


static func _animal(word: String) -> Node3D:
	var parts := word.split(":")
	var one := Critter.new()
	one.species = parts[0]
	one.variant = int(parts[1]) if parts.size() > 1 else 0
	return one


## Several moments of one movement, side by side.
static func strip(animal := "bird:0", what := "peck", many := "8", every := "0.1", first := "0.0", fast := "0.8", side := "1") -> Array:
	var row := []
	for i in int(many):
		var one := Moment.new()
		one.animal = animal
		one.what = what
		one.at = float(first) + i * float(every)
		one.fast = float(fast)
		one.side = float(side)
		row.append(one)
	return row


## Many acts in one picture, a row for each: "otter:0", "go/0.1/0/0.5+stand/0.4/0.2" (the act, seconds between, the first, how fast).
static func film(many := "8", animal := "bird:0", acts := "peck") -> Array:
	var all := []
	for word: String in acts.split("+"):
		var w := word.split("/")
		var who := animal
		if w[0].contains("="):  # (another animal for this row: "bee:0=fly")
			who = w[0].get_slice("=", 0)
			w[0] = w[0].get_slice("=", 1)
		all.append_array(strip(who, w[0], many, w[1] if w.size() > 1 else "0.15", w[2] if w.size() > 2 else "0.1", w[3] if w.size() > 3 else "0.8"))
	return all


## One animal, frozen at a moment of what it does.
class Moment extends Node3D:
	var animal := ""
	var what := ""
	var at := 0.0
	var fast := 0.8
	var side := 1.0
	var _body: Node3D

	func _ready() -> void:
		var one: Node3D = load("res://scripts/tests/elaimet2.gd")._animal(animal)
		add_child(one)
		one.set_process(false)
		var own: Node3D = one.own
		if own == null:
			return
		if what.ends_with("~"):  # ("float~": the act, done in the water)
			what = what.trim_suffix("~")
			one.swimming = true
		var room := MeshInstance3D.new()  # (room above it, so that nothing is cut off)
		room.mesh = SphereMesh.new()
		room.scale = Vector3.ONE * 0.001
		room.position.y = own.top() * 1.25
		add_child(room)
		own.rng.seed = 7
		own.quick = own.quick
		const STEP := 1.0 / 60.0
		var play_at := 0.0
		match what:
			"go", "swim":
				one.swimming = what == "swim"
			"fly":
				pass
			"sit", "lie", "sleep", "alert", "eat", "drink":
				one.mood = what
				play_at = -1.6
			"watch":
				one.watching = true
				one.watch_point = global_transform * Vector3(-0.5, 0.8, -1.5)
			"stand":
				pass
			_:
				own._next_act = 100.0
		if not what in ["go", "swim", "fly", "sit", "lie", "sleep", "alert", "eat", "drink", "watch", "stand"]:
			own.play(what, side)
		own.settle()
		own._look(0.0)
		var t := play_at
		var length := 6.0
		while t < at:
			t += STEP
			if what == "go" or what == "swim":
				one.position.z -= fast * STEP
				one.pace = fast
			elif what == "fly":
				var k := clampf(t / 1.8, 0.0, 1.0)
				one.flying = t > 0.0 and k < 1.0
				one.position.z = -k * length
				one.position.y = sin(k * PI) * 2.2
			own.live(STEP)
		# Back to the middle of its cell, for the picture.
		if what == "go":
			var gone := one.position.z
			one.position.z = 0.0
			for i in own._foot_at.size():
				own._foot_at[i].z -= gone
			_post(-fposmod(-gone, 0.2))
		elif what == "fly" or what == "swim":
			one.position = Vector3.ZERO

	## A stick in the ground every 20 centimetres, that stays where it is while the animal goes past.
	func _post(z: float) -> void:
		for k in range(-1, 3):
			var post := MeshInstance3D.new()
			post.mesh = BoxMesh.new()
			post.mesh.size = Vector3(0.004, 0.02, 0.004)
			post.position = Vector3(0.07, 0.01, z + k * 0.2 + 0.0)
			post.material_override = load("res://scripts/mat.gd").pair(load("res://scripts/pal.gd").RED)
			add_child(post)


# ------------------------------------------------------------ the test

## Every species of this area, with how many variants it has.
const ALL := {"bird": 7, "duck": 5, "swan": 2, "crane": 2, "heron": 1, "hen": 5, "rooster": 1, "chick": 2, "penguin": 3, "owl": 3,
		"woodpecker": 1, "parrot": 4, "gull": 1, "frog": 4, "turtle": 3, "snail": 3, "crab": 3, "seal": 3, "dolphin": 2, "otter": 2,
		"beaver": 3, "newt": 3, "ladybug": 4, "butterfly": 6, "bee": 1, "bumblebee": 1, "dragonfly": 3, "caterpillar": 3, "jelly": 3}
const STEP := 1.0 / 30.0


func run(dev: Node, space: Node) -> void:
	var tree := dev.get_tree()
	var world: Node3D = space.home
	var up: Vector3 = world.player.global_position.normalized()
	var there := Transform3D(Basis.looking_at(up.cross(Vector3(0.3, 0.5, 0.8)).normalized(), up), world.player.global_position)
	var slowest := ["", 0.0]
	var costliest := ["", 0.0]
	for species: String in ALL:
		var wrong := ""
		for variant: int in ALL[species]:
			var t := Time.get_ticks_usec()
			var one := Critter.new()
			one.species = species
			one.variant = variant
			world.add_child(one)
			one.global_transform = there
			one.set_process(false)
			var long := (Time.get_ticks_usec() - t) / 1000.0
			if long > slowest[1]:
				slowest = ["%s:%d" % [species, variant], long]
			if one.own == null:
				wrong = "it still has its old body"
				break
			var said := _try_all(one, there, species, variant)
			if said != "":
				wrong = "%s:%d %s" % [species, variant, said]
			t = Time.get_ticks_usec()
			for i in 120:
				one.global_position += -one.global_basis.z * 0.01
				one.own._far = 1
				one.own.live(1.0 / 60.0)
			var each := (Time.get_ticks_usec() - t) / 120.0
			if each > costliest[1]:
				costliest = ["%s:%d" % [species, variant], each]
			one.free()
		dev._check(wrong == "", "%s: %d kinds move in every way they know%s" % [species, ALL[species], "" if wrong == "" else ": " + wrong])
		await tree.process_frame
	print("  slowest to make: %s %.1f ms; dearest to move: %s %.0f us a picture" % (slowest + costliest))
	dev._check(slowest[1] < 150.0, "none of them takes long to make")

	# What the stories need: a head for a helmet, and small ones that follow their mother.
	var penguin := _put("penguin", 0, world, there)
	dev._check(penguin.find_child("Head", true, false) != null, "a penguin has a head for the helmet")
	penguin.free()
	for mother: String in ["duck:4", "hen:3"]:
		var one := _put(mother.get_slice(":", 0), int(mother.get_slice(":", 1)), world, there)
		await tree.process_frame
		var brood: RefCounted = one.own._brood
		for i in 150:
			one.global_position += -one.global_basis.z * 0.6 * STEP
			one.own.live(STEP)
		var near: bool = brood != null and brood.little.size() > 1
		if near:
			for child: Node3D in brood.little:
				near = near and child.global_position.distance_to(one.global_position) < 2.2
		dev._check(near, "the little ones of %s follow her" % mother)
		one.queue_free()
		await tree.process_frame

	# The guests of flowers.
	var guests: Node3D = load("res://scripts/critters/flower_guests.gd").new()
	guests.world = world
	world.add_child(guests)
	var tops: Array[Vector3] = []
	for i in 9:
		tops.append(there * Vector3(-1.5 + 0.5 * i, 0.5, -2.0 - 0.4 * (i % 3)))
	guests.visit(tops, {"bee": 2, "bumblebee": 1, "butterfly": [0, 2]})
	guests.hover(up, 4.0, {"dragonfly": 2})
	var sat := {}
	var moved := {}
	for i in 60 * 14:
		guests._process(1.0 / 60.0)
		for g: RefCounted in guests.guests:
			if g.body.mood == "sit" and tops.any(func(p: Vector3) -> bool: return p.distance_to(g.body.global_position) < 0.02):
				sat[g] = true
			else:
				moved[g] = true
	dev._check(sat.size() == 5 and moved.size() == 7, "bees and butterflies fly from flower to flower and sit on them (%d sat, %d flew)" % [sat.size(), moved.size()])
	guests.free()

	# Round her at home some live among the flowers that grow there.
	var roaming: Node3D = world.get_node("FlowerGuests")
	var flowers: Array = []
	for at in [Vector2(-14.0, 24.0), Vector2(-22.0, 27.0), Vector2(0.0, 12.0)]:
		world.player.place(world.village(at), world.village(Vector2.ZERO))
		for i in 200:
			await tree.physics_frame
		flowers = roaming._round_her
		if not flowers.is_empty():
			break
	print("  flowers round her: ", flowers.size())
	dev._check(not flowers.is_empty() and roaming.guests.all(func(g: RefCounted) -> bool: return g.body.global_position.distance_to(world.player.global_position) < 30.0), "bees and butterflies live among the flowers round her")
	world.player.place(up, world.village(Vector2.ZERO))
	for i in 20:
		await tree.physics_frame

	# The birds of the trees: she can pet the one that sits low, and it flies off and comes back.
	var birds: Node3D = load("res://scripts/critters/tree_birds.gd").new()
	birds.world = world
	world.add_child(birds)
	var foot := there * Vector3(0.0, 0.0, -1.4)
	birds.on_trunk("woodpecker", 0, foot, up, 0.23, 3.6)
	birds.on_branch("owl", 0, there * Vector3(1.2, 0.0, -1.6), up, 0.23, 3.4)
	var reach := INF
	for i in 60 * 6:
		await tree.physics_frame
		reach = minf(reach, birds.reach_distance(world.player.global_position))
		if reach < 5.0:
			break
	dev._check(birds.birds.size() == 2 and reach < 5.0, "a bird on a trunk can be petted")
	if reach < 5.0:
		birds.interact(world.player)
	for i in 60:
		await tree.physics_frame
	# In the woods they find their own trunks (world.trunks, filled by the planting).
	if world.get("trunks") != null and not world.trunks.is_empty():
		var wood: Vector3 = world.trunks[0][0]
		var had: int = birds.birds.size()
		birds.woodpecker(wood, 12.0)
		birds.owl(wood, 12.0)
		for i in 30:
			await tree.physics_frame
		dev._check(birds.birds.size() > had, "a woodpecker and an owl find a tree in the woods (%d trunks)" % world.trunks.size())
	birds.queue_free()

	var strange := ALL.keys().filter(func(kind: String) -> bool: return Critter.name_of(kind) == "eläin" or Critter.fact(kind, "HABIT") == null)
	dev._check(strange.is_empty() and Critter.fact("bumblebee", "HABIT")[0] == "air", "every one has a name and a way of life %s" % [strange])

	# Those who swim go round the big lily leaves, also when their way leads right through one.
	var life: Node3D = world.wildlife
	var pads: Array = world.get_node("LilyPads")._leaves
	var closest := INF
	var across := 0
	for b: RefCounted in life.beasts.filter(func(one: RefCounted) -> bool: return one.how == "water").slice(0, 4):
		var pad: Dictionary = pads[0]
		var mid: Vector3 = world.planet.to_local(pad["node"].global_position).normalized()
		var metres: float = pad["size"] + 0.9
		var way: Vector3 = mid.cross(Vector3(0.2, 0.9, 0.4)).normalized().rotated(mid, across * 0.3) * metres / world.planet.ground_radius
		b.place = (mid - way).normalized()
		b.goal = (mid + way).normalized()
		b.going = true
		b.rise = 0.0
		for i in 60 * 24:
			life._live(b, STEP, 50.0)
			if not b.going:
				across += 1
				break
			closest = minf(closest, world.planet.arc(b.place, mid) - pad["size"])
	dev._check(across == 4 and closest > 0.05, "%d of 4 swimmers get past a lily leaf, never nearer than %.2f m to its edge" % [across, closest])

	# On every planet the animals of this area have their new bodies.
	var old := {}
	var many := 0
	for land: Node in space.lands:
		if land.get("wildlife") == null:
			continue
		for b: RefCounted in land.wildlife.beasts:
			if ALL.has(b.body.species):
				many += 1
				if b.body.own == null:
					old[b.body.species] = true
	dev._check(old.is_empty() and many > 0, "all %d animals of the planets are the new ones %s" % [many, old.keys()])


func _put(species: String, variant: int, world: Node3D, there: Transform3D) -> Node3D:
	var one := Critter.new()
	one.species = species
	one.variant = variant
	world.add_child(one)
	one.global_transform = there
	one.set_process(false)
	return one


## Lets one animal do everything there is; says what went wrong.
func _try_all(one: Node3D, there: Transform3D, _species: String, variant: int) -> String:
	var own: Node3D = one.own
	own.rng.seed = 5 + variant
	own.settle()
	var said := ""
	for mood: String in ["", "eat", "drink", "sit", "lie", "sleep", "alert"]:
		one.mood = mood
		for i in 24:
			own._far = 1
			own.live(STEP)
		said = _look_over(own, "mood " + mood, said)
	one.mood = ""
	var acts: Array = own.lasts.keys() + own.acts.keys()
	for wet: bool in [false, true]:
		one.swimming = wet
		for i in 20:
			own.live(STEP)
		for act: String in acts:
			own.play(act)
			for i in 40:
				own._far = 1
				own.live(STEP * 2.0)
				if i % 8 == 0:
					said = _look_over(own, act + (" afloat" if wet else ""), said)
			own.act = ""
	one.swimming = false
	one.global_transform = there
	one.wiggle()
	one.watching = true
	one.watch_point = there * Vector3(1.0, 1.0, 1.0)
	for i in 90:
		one.global_position += -there.basis.z * 0.9 * STEP
		one.pace = 0.9
		own.live(STEP)
	said = _look_over(own, "a walk", said)
	one.flying = true
	for i in 60:
		one.global_position += (-there.basis.z * 3.0 + there.basis.y * (2.0 if i < 30 else -2.0)) * STEP
		own.live(STEP)
	said = _look_over(own, "a flight", said)
	one.flying = false
	for i in 60:
		own.live(STEP)
	return _look_over(own, "a rest", said)


## Is every bone somewhere sensible?
func _look_over(own: Node3D, what: String, said: String) -> String:
	if said != "" or own.bones == null:
		return said
	for i in own.bones.get_bone_count():
		var at: Transform3D = own.bones.get_bone_global_pose(i)
		if not at.is_finite():
			return "%s: %s is nowhere" % [what, own.bones.get_bone_name(i)]
		if at.origin.length() > 2.6:
			return "%s: %s is %.1f m away" % [what, own.bones.get_bone_name(i), at.origin.length()]
	return ""


# ------------------------------------------------------------ pictures in the game

## Sets animals down round her (see the top) and lets them live for a moment.
func stage(dev: Node, space: Node, word: String) -> void:
	for old in dev.get_tree().get_nodes_in_group("staged_animals"):
		old.queue_free()
	var here: Node = space.here
	var at: Vector3 = space.player.global_position
	var ahead: Vector3 = -space.rig.camera.global_basis.z
	var up_here := at.normalized()
	var on_here := (ahead - up_here * ahead.dot(up_here)).normalized()
	var first: Array[Node3D] = []
	for part in word.split("+", false):
		var bits := part.split("@")
		if bits[0] == "tree":  # tree@1.5,2@woodpecker@0: a trunk with a bird on it
			var birds: Node3D = load("res://scripts/critters/tree_birds.gd").new()
			birds.world = here
			birds.add_to_group("staged_animals")
			here.add_child(birds)
			var n := bits[1].split_floats(",")
			var dir: Vector3 = (at + on_here.cross(up_here) * n[0] + on_here * n[1]).normalized()
			var foot: Vector3 = here.planet.ground_point(dir)
			var post := MeshInstance3D.new()
			post.mesh = CylinderMesh.new()
			post.mesh.top_radius = 0.17
			post.mesh.bottom_radius = 0.23
			post.mesh.height = 3.6
			post.material_override = load("res://scripts/mat.gd").pair(load("res://scripts/pal.gd").WOOD)
			post.transform = Transform3D(here.planet.upright_basis(dir, at), foot + dir * 1.8)
			birds.add_child(post)
			var one: RefCounted
			if bits[2] == "woodpecker":
				one = birds.on_trunk("woodpecker", 0, foot, dir, 0.23, 3.6)
				one.side = birds._east_of(dir).signed_angle_to(on_here.cross(up_here) * -float(bits[3]) - on_here * 0.4, dir)
			else:
				one = birds.on_branch(bits[2], int(bits[3]), foot, dir, 0.21, 1.4, at + on_here.cross(up_here) * 1.5)
			first.append(one.body)
			continue
		if bits[0] == "by":
			var n := bits[1].split_floats(",")
			var high := float(bits[2]) if bits.size() > 2 else 0.15
			space.player.rig.show_from(func() -> Transform3D:
				var it: Transform3D = first[0].transform
				var up: Vector3 = it.basis.y.normalized()
				return Transform3D(Basis(), it * Vector3(n[0], n[2], -n[1])).looking_at(it.origin + up * high, up), 0.02)
			space.player.visible = false
			continue
		if bits[0] == "herd":
			# herd@seal@0@1.2,1.6,0.7@0.2: goes to one that lives on this planet, and looks at it from its right, its front, above.
			# (herd@secret@parrot@...: the hidden thing with that name)
			var it: Node3D
			if bits[1] == "secret":
				for thing: Dictionary in here.secrets._hidden:
					if thing["id"] == bits[2]:
						it = thing["node"]
			elif bits[1] == "story":  # herd@story@snail@...: the one of that kind that belongs to a story, not to a herd
				var wild: Array = here.wildlife.beasts.map(func(b: RefCounted) -> Node3D: return b.body)
				var those := here.find_children("*", "Node3D", true, false).filter(func(one: Node) -> bool:
					return "species" in one and one.species == bits[2].get_slice(":", 0) and not wild.has(one) and one.is_visible_in_tree())
				if not those.is_empty():  # (penguin:3 is the fourth)
					it = those[int(bits[2].get_slice(":", 1)) % those.size() if ":" in bits[2] else 0]
			elif bits[1] == "guest":  # herd@guest@2@...: the third of the bees and butterflies round her
				for i in 300:
					await dev.get_tree().process_frame
				var guest: RefCounted = here.get_node("FlowerGuests").guests[int(bits[2])]
				for i in 1500:  # (until it sits; then it stays there for the picture)
					if guest.awake and guest.k >= 1.0 and guest.body.mood == "sit":
						break
					await dev.get_tree().process_frame
				guest.wait = 60.0
				it = guest.body
				print("  guest %s: awake %s, sits %s, %.1f m from her" % [bits[2], guest.awake, guest.body.mood, it.global_position.distance_to(at)])
			else:
				var them: Array = here.wildlife.beasts.filter(func(b: RefCounted) -> bool: return b.kind == bits[1])
				if not them.is_empty():
					it = them[int(bits[2]) % them.size()].body
			if it == null:
				print("there is no ", bits[1], " here")
				return
			for lid: Node in it.find_children("Surprise", "", true, false):
				lid.visible = true
			var up: Vector3 = it.global_position.normalized()
			var side: Vector3 = up.cross(Vector3(0.3, 0.5, 0.8)).normalized()
			if bits[1] != "guest":
				space.player.global_position = here.planet.ground_point((it.global_position + side * 5.0).normalized()) + up * 0.1
				space.player.visible = false  # (the guests of the flowers go away with her)
				if bits.size() > 5:  # ...@near: she stands beside it, to show how big it is
					space.player.visible = true
					var beside: Vector3 = (it.global_position - it.global_basis.x.normalized() * float(bits[5])).normalized()
					space.player.place(beside, (beside * 20.0 - it.global_basis.z.normalized()).normalized())
			var n := bits[3].split_floats(",")
			var high := float(bits[4]) if bits.size() > 4 else 0.15
			var from := [Vector3.ZERO]
			space.player.rig.show_from(func() -> Transform3D:
				var to: Vector3 = it.global_position
				var top: Vector3 = to.normalized()
				if from[0] == Vector3.ZERO or (from[0] as Vector3).distance_to(to) > Vector3(n[0], n[1], n[2]).length() * 1.4:
					from[0] = to + it.global_basis.x.normalized() * n[0] - it.global_basis.z.normalized() * n[1] + top * n[2]
				return Transform3D(Basis(), from[0]).looking_at(to + top * high, top), 0.02)
			continue
		if bits[0] == "cam":
			var spots: Array[Vector3] = []
			for k in [1, 2]:
				var n := bits[k].split_floats(",")
				var dir: Vector3 = (at + on_here.cross(up_here) * n[0] + on_here * n[1]).normalized()
				spots.append(dir * (maxf(here.planet.ground_point(dir).length(), here.planet.water_level) + n[2]))
			space.player.visible = false
			space.player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), spots[0]).looking_at(spots[1], spots[0].normalized()), 0.02)
			continue
		var place := Vector2(0.0, 2.0)
		if bits.size() > 1 and bits[1] != "":
			place = Vector2(float(bits[1].split(",")[0]), float(bits[1].split(",")[1]))
		var one := Roamer.new()
		one.add_to_group("staged_animals")
		one.planet = here.planet
		one.what = bits[2] if bits.size() > 2 else ""
		one.body = _animal(bits[0])
		var up := at.normalized()
		var on := (ahead - up * ahead.dot(up)).normalized()
		one.middle = (at + on.cross(up) * place.x + on * place.y).normalized()
		one.facing = on.rotated(up, deg_to_rad(float(bits[3]) if bits.size() > 3 else 180.0))
		one.girl = space.player
		here.add_child(one)
		first.append(one.body)
	for i in 100:
		await dev.get_tree().process_frame


## Keeps one animal where it was set down, or lets it go round and round there.
class Roamer extends Node3D:
	var planet: Node
	var girl: Node3D
	var body: Node3D
	var what := ""
	var middle := Vector3.UP
	var facing := Vector3.FORWARD
	var _t := 0.0

	func _ready() -> void:
		add_child(body)
		body.swimming = what == "swim" or planet.water_depth(middle) > 0.1
		if what in ["eat", "drink", "sit", "lie", "sleep", "alert"]:
			body.mood = what
		_physics_process(0.0)

	func _physics_process(delta: float) -> void:
		_t += delta
		var dir := middle
		var look := facing
		if what in ["go", "swim", "fly"]:
			var wide := {"go": 1.0, "swim": 1.3, "fly": 3.0}[what] as float
			var fast := {"go": 0.7, "swim": 0.5, "fly": 5.0}[what] as float
			var a := _t * fast / wide
			var east := facing.cross(middle).normalized()
			var out := east * cos(a) + facing * sin(a)
			dir = (middle * float(planet.ground_radius) + (out - east) * wide).normalized()
			look = facing * cos(a) - east * sin(a)
			body.pace = fast
			body.flying = what == "fly"
		var up := dir
		var level: float = planet.water_level if body.swimming else planet.ground_point(dir).length()
		if what == "fly":
			level += 1.2 + sin(_t * 1.1) * 0.7
		look = (look - up * look.dot(up)).normalized()
		body.transform = Transform3D(Basis.looking_at(look, up), dir * level)
		if what == "watch":
			body.watching = true
			body.watch_point = girl.global_position + up * 0.8
		var own: Node3D = body.own
		if own != null and own.act == "" and not what in ["", "go", "swim", "fly", "watch"] and body.mood == "":
			own.play(what)
