extends Node3D
## Mushrooms to pick. They grow in little patches all over the planet, away
## from the towns. Three kinds:
##   - chanterelle (kantarelli): good to eat, sell or cook
##   - false chanterelle (valevahvero): looks almost the same, only a touch
##     more orange and with a thinner stem, but it gives her a tummy ache
##   - magic mushroom (taikasieni): purple with pale spots; it makes her glow
## A picked mushroom grows back after a while.
##
## world.gd makes this part, sets `world` and adds it to the world.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

## How many places mushrooms grow, and how many of those are near the day town.
const PATCHES := 34
const NEAR_TOWN := 10
## How often each kind grows (they add up to 1).
const CHANCE_FALSE := 0.35
const CHANCE_MAGIC := 0.18
## How close she must be to pick one, in metres.
const PICK_REACH := 1.6
## How long a picked mushroom takes to grow back, in seconds.
const REGROW := 120.0

const CAP_GOOD := [Color("f2b33d"), Color("cf8e26")]
const CAP_FALSE := [Color("f0a032"), Color("cc7a1f")]
const CAP_MAGIC := [Color("9b5fc0"), Color("6f3f92")]

## Set by world.gd before this part is added to the world.
var world

var _patches: Array[Dictionary] = []  # {id, node, regrow}
var _nearest := -1


func _ready() -> void:
	add_to_group("interactable")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var tries := 0
	while _patches.size() < PATCHES and tries < 4000:
		tries += 1
		var dir: Vector3
		if _patches.size() < NEAR_TOWN:
			# A few close to the day town, so she finds some early on.
			var bearing := rng.randf() * TAU
			dir = world.village(Vector2(cos(bearing), sin(bearing)) * rng.randf_range(12.0, 24.0))
		else:
			dir = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not world.is_free(dir, 10.0, 1.5):
			continue
		var crowded := false
		for other in _patches:
			if world.planet.arc(dir, other["dir"]) < 4.0:
				crowded = true
				break
		if crowded:
			continue
		var roll := rng.randf()
		var id := "chanterelle"
		if roll < CHANCE_MAGIC:
			id = "magic_mushroom"
		elif roll < CHANCE_MAGIC + CHANCE_FALSE:
			id = "false_chanterelle"
		var node := _model(id, rng)
		world.scatter(node, dir, rng.randf() * TAU)
		_patches.append({"id": id, "dir": dir, "node": node, "regrow": 0.0})


func _process(delta: float) -> void:
	for patch in _patches:
		if patch["regrow"] > 0.0:
			patch["regrow"] -= delta
			if patch["regrow"] <= 0.0:
				var node: Node3D = patch["node"]
				node.visible = true
				node.scale = Vector3.ONE * 0.1
				create_tween().tween_property(node, "scale", Vector3.ONE, 0.6)


# ------------------------------------------------------------ picking

func reach_distance(from: Vector3) -> float:
	_nearest = -1
	var best := PICK_REACH
	for i in _patches.size():
		if _patches[i]["regrow"] > 0.0:
			continue
		var node: Node3D = _patches[i]["node"]
		var distance := from.distance_to(node.global_position)
		if distance < best:
			best = distance
			_nearest = i
	return best if _nearest >= 0 else INF


func prompt() -> String:
	return "[E]  Poimi sieni"


func interact(_who: Node) -> void:
	reach_distance(world.player.global_position)
	if _nearest < 0:
		return
	var patch := _patches[_nearest]
	patch["regrow"] = REGROW
	var node: Node3D = patch["node"]
	var shrink := create_tween()
	shrink.tween_property(node, "scale", Vector3.ONE * 0.05, 0.2)
	shrink.tween_callback(node.hide)
	Game.add(patch["id"])
	Sfx.play("blip")
	Game.toast.emit("Poimit sienen: " + String(Game.Items.ITEMS[patch["id"]]["name"]).to_lower() + ".")


# ------------------------------------------------------------ looks

## A little group of two or three mushrooms of one kind.
func _model(id: String, rng: RandomNumberGenerator) -> Node3D:
	var group := Node3D.new()
	var count := rng.randi_range(2, 3)
	for i in count:
		var at := Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.25, 0.25)) if i > 0 else Vector3.ZERO
		# Big enough to spot from a few steps away, like toadstools in a picture book.
		var size := rng.randf_range(1.5, 1.9) * (1.0 if i == 0 else 0.75)
		var one := Build.pivot(group, at, Vector3(rng.randf_range(-8, 8), rng.randf_range(0, 360), rng.randf_range(-8, 8)))
		one.scale = Vector3.ONE * size
		match id:
			"magic_mushroom":
				_magic(one)
			"false_chanterelle":
				_funnel(one, CAP_FALSE, 0.016)
			_:
				_funnel(one, CAP_GOOD, 0.024)
	Build.no_shadows(group)
	return group


## A chanterelle shape: a stem widening into a wavy funnel-shaped cap.
func _funnel(parent: Node3D, cap: Array, stem_width: float) -> void:
	var colour := Mat.pair(cap)
	Build.cylinder(parent, stem_width * 1.6, stem_width, 0.1, colour, Vector3(0.0, 0.05, 0.0), Vector3.ZERO, 7)
	Build.cylinder(parent, 0.085, stem_width * 1.6, 0.06, colour, Vector3(0.0, 0.12, 0.0), Vector3.ZERO, 9)
	# Little bumps round the rim make it wavy.
	for k in 5:
		var a := k * TAU / 5.0
		Build.sphere(parent, 0.028, colour, Vector3(cos(a) * 0.075, 0.15, sin(a) * 0.075), Vector3(1.0, 0.5, 1.0), 6)


## The magic mushroom: a round purple cap with pale spots, which glow a little.
func _magic(parent: Node3D) -> void:
	Build.cylinder(parent, 0.03, 0.035, 0.12, Mat.pair(Pal.CREAM), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, 7)
	Build.sphere(parent, 0.09, Mat.pair(CAP_MAGIC), Vector3(0.0, 0.13, 0.0), Vector3(1.0, 0.65, 1.0), 10)
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		Build.sphere(parent, 0.017, Mat.glow(Pal.LEMON), Vector3(cos(a) * 0.055, 0.17, sin(a) * 0.055), Vector3.ONE, 5)
