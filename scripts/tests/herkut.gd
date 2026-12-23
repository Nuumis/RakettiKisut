extends RefCounted
## The small models of the good things to eat (prop_treats.py, treat_models.gd): in her hand, at her mouth, on a plate.

const Treats := preload("res://scripts/treats.gd")
const TreatModels := preload("res://scripts/treat_models.gd")
const Props := preload("res://scripts/props.gd")


func run(dev: Node, space: Node) -> void:
	var tree: SceneTree = dev.get_tree()
	var player = space.player
	var girl: Node3D = player.girl
	var poor := []
	var heavy := []
	for id: String in Treats.TREATS:
		var item: Dictionary = Treats.TREATS[id]
		var name := Props.model(TreatModels.look(id))
		if not ResourceLoader.exists("res://models/%s.res" % name) or not item.has("photo") or not TreatModels.HOLDS.has(id) or not Props.list().has(TreatModels.look(id)):
			poor.append(id)
			continue
		var thing := TreatModels.stand(id)
		var shapes := thing.find_children("*", "MeshInstance3D", true, false)
		var mesh: Mesh = shapes[0].mesh
		if shapes.size() != 1 or mesh.get_surface_count() != 1 or mesh.get_faces().size() / 3 > 2400:
			heavy.append(id)
		thing.free()
	dev._check(poor.is_empty(), "every treat has a model, a picture and a way to hold it %s" % [poor])
	dev._check(heavy.is_empty(), "each of them is one draw %s" % [heavy])

	# A mug in her hand stays upright while she runs, jumps and sits.
	Game.add("cocoa", 2)
	Game.set_treat("cocoa")
	girl.hold_item("cocoa")
	var worst := 1.0
	for part: String in ["move_forward", "jump", ""]:
		if part != "":
			Input.action_press(part)
		else:
			girl.sit(true)
		for i in 40:
			await tree.process_frame
			var cups: Array = girl._held_l.get_children().filter(func(one: Node) -> bool: return one is TreatModels and not one.is_queued_for_deletion())
			if cups.size() == 1:
				worst = minf(worst, (cups[0] as Node3D).global_basis.y.normalized().dot(girl._body.global_basis.y.normalized()))
			elif i > 5:
				worst = -1.0
		if part != "":
			Input.action_release(part)
	girl.sit(false)
	dev._check(worst > 0.99, "a mug in her hand stays upright whatever she does (%.2f)" % worst)
	for i in 60:
		await tree.physics_frame

	# What she eats meets her mouth, whatever it is, and she can be taken away in the middle of it.
	var far := []
	var Eating: GDScript = load("res://scripts/eating.gd")
	for id: String in Treats.TREATS:
		if not Treats.TREATS[id].get("treat", false):
			continue
		var meal: Node = Eating.start(player, id)
		meal.set("_time", Eating.LIFT)
		meal.set("pace", 0.0)
		for i in 24:
			await tree.process_frame
		var food: Node3D = meal.food
		var at: Vector3 = food.global_transform * (food.bite as Vector3)
		var mouth: Vector3 = girl._head.global_transform * Eating.MOUTH
		if at.distance_to(mouth) > 0.075:
			far.append("%s %.3f" % [id, at.distance_to(mouth)])
	dev._check(far.is_empty(), "what she eats comes to her mouth %s" % [far])
	var last: Node = player.get_node(^"Eating")
	girl.pose_as()
	for i in 5:
		await tree.process_frame
	dev._check(not is_instance_valid(last) or last.is_queued_for_deletion(), "when something else takes her, the meal is over")
	girl.hold_thing(null)
	girl.hold_item("")
	Game.counts.erase("cocoa")


## For the studio, a row of children who each hold one of them:
##   gd.sh studio AREA NAME --make=res://scripts/tests/herkut.gd:held --with=girl,0:8 --row --wait=1.5
## The first word: girl or boy; the second: which ones, from:to (or their ids with + between them);
## the third, if there is one: how many seconds she has been eating.
static func held(who := "girl", which := "0:8", eating := "") -> Dictionary:
	var ids: Array = Treats.TREATS.keys()
	ids = ids.slice(int(which.get_slice(":", 0)), int(which.get_slice(":", 1))) if which.contains(":") else Array(which.split("+"))
	var made := {}
	for id: String in ids:
		var stand := Child.new()
		var girl: Node3D = load("res://scripts/girl.gd").new()
		stand.girl = girl
		stand.ready.connect(func() -> void:
			if who == "boy":
				girl.set_look(Game.Look.of({"kind": "boy"}))
			if eating == "":
				girl.hold_item(id)
			else:
				var meal: Node = load("res://scripts/eating.gd").start(stand, id)
				meal.set("_time", float(eating))
				meal.set("pace", 0.0))
		stand.add_child(girl)
		made[id] = stand
	return made


class Child extends Node3D:
	var girl: Node3D


## For pictures in the game: stage=herkut:hold+cocoa, stage=herkut:eat+cocoa+0.6 (the meal stands still
## at so many seconds from its beginning).
func stage(_dev: Node, space: Node, word: String) -> void:
	var what := word.split("+")
	var girl: Node3D = space.player.girl
	if what[0] == "hold":
		Game.add(what[1], 2)
		Game.set_treat(what[1])
		girl.hold_item(what[1])
	elif what[0] == "eat":
		var meal: Node = load("res://scripts/eating.gd").start(space.player, what[1])
		meal.set("_time", float(what[2]))
		meal.set("pace", 0.0)


## The treats alone, as they are painted, for the studio (--make=res://scripts/tests/herkut.gd:plates --with=0:11).
static func plates(which := "0:33") -> Dictionary:
	var made := {}
	for id: String in Treats.TREATS.keys().slice(int(which.get_slice(":", 0)), int(which.get_slice(":", 1))):
		made[id] = TreatModels.picture(id)
	return made


## One child who eats, each part of the meal side by side (--make=res://scripts/tests/herkut.gd:meal --with=boy,cocoa).
static func meal(who := "girl", id := "bun") -> Dictionary:
	var made := {}
	for at: float in [0.05, 0.16, 0.26, 0.38, 0.5, 0.66, 0.8, 1.2]:
		made["%.2f" % at] = held(who, id, str(at))[id]
	return made
