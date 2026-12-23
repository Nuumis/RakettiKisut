extends Node3D
## Mushrooms to pick. They grow in rings and in rows, each kind where it feels at home:
##   - chanterelle (kantarelli): good to eat, sell or cook. Under birches and in the moss of the spruce forest.
##   - false chanterelle (valevahvero): looks almost the same, only more orange and thinner, but it gives her a tummy ache.
##     In the dark, by old stumps.
##   - magic mushroom (taikasieni): purple with a pale rim; it makes her glow. In the magic forest and in lonely places.
## A picked place grows back after a while.
##
## world.gd makes this part, sets `world` and adds it to the world.

const Garden := preload("res://scripts/garden.gd")
const Gesture := preload("res://scripts/woods/gesture.gd")

## How many places mushrooms grow, and how many of those are near the day town.
const PATCHES := 34
const NEAR_TOWN := 8
## How often each kind grows outside the forests (they add up to 1).
const CHANCE_FALSE := 0.35
const CHANCE_MAGIC := 0.18
## Those in the forests: which wood, metres east and south of its middle, what, and how they stand: "ring" or "bow".
const IN_WOODS := [
	["SPRUCES_AT", 2.6, 8.6, "chanterelle", "bow"], ["SPRUCES_AT", 5.9, -9.0, "chanterelle", "ring"], ["SPRUCES_AT", -5.4, 2.6, "false_chanterelle", "bow"],
	["SPRUCES_AT", -8.6, -7.4, "chanterelle", "bow"], ["SPRUCES_AT", 9.0, 2.4, "false_chanterelle", "ring"],
	["BIRCHES_AT", -3.4, 3.4, "chanterelle", "ring"], ["BIRCHES_AT", 3.4, -5.6, "chanterelle", "bow"], ["BIRCHES_AT", 7.4, 1.6, "false_chanterelle", "bow"],
	["MAGIC_AT", 3.6, 5.2, "magic_mushroom", "ring"], ["MAGIC_AT", -7.6, 3.0, "magic_mushroom", "bow"], ["MAGIC_AT", 1.6, -7.6, "magic_mushroom", "ring"]]
## How close she must be to pick one, in metres.
const PICK_REACH := 1.6
## How long a picked place takes to grow back, in seconds.
const REGROW := 120.0

const GOOD := {}
const FALSE := {"cap": [Color("f0872f"), Color("bf5a24")], "stalk": [Color("f3a75a"), Color("b9713a")]}
const MAGIC := {"cap": [Color("a868d8"), Color("a868d8")], "rim": [Color("f4e6ff"), Color("f4e6ff")], "stalk": [Color("e9dcf4"), Color("9d86bd")]}
## The model of each kind, its colours, how big (from, to), and how tall and thin it is besides.
const LOOKS := {
	"chanterelle": ["chanterelles", GOOD, 1.7, 2.4, 1.0], "false_chanterelle": ["chanterelles", FALSE, 1.5, 2.1, 1.35],
	"magic_mushroom": ["glow_caps", MAGIC, 0.55, 0.95, 0.9]}

## Set by world.gd before this part is added to the world.
var world

var _patches: Array[Dictionary] = []  # {id, dir, node, regrow}
var _nearest := -1


func _ready() -> void:
	add_to_group("interactable")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for it: Array in IN_WOODS:
		if world.get(it[0]) != null:
			var place: Vector3 = world.around(world.get(it[0]), Vector2(it[1], it[2]))
			_grow(it[3], place, it[4], rng)
			world.note_thing(place, 0.9 if it[4] == "ring" else 0.35)  # (outside the forests they leave the rabbits their way)
	var here := _patches.size()
	var tries := 0
	while _patches.size() < PATCHES and tries < 4000:
		tries += 1
		var dir: Vector3
		if _patches.size() - here < NEAR_TOWN:
			# A few close to the day town, so she finds some early on.
			var bearing := rng.randf() * TAU
			dir = world.village(Vector2(cos(bearing), sin(bearing)) * rng.randf_range(world.DAY_TOWN_SIZE, world.DAY_TOWN_SIZE + 20.0))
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
		_grow(id, dir, "bow", rng)


## One place: a fairy ring one can stand in, or a bow of them. All in one draw.
func _grow(id: String, dir: Vector3, how: String, rng: RandomNumberGenerator) -> void:
	var look: Array = LOOKS[id]
	var node := MultiMeshInstance3D.new()
	world.scatter(node, dir, rng.randf() * TAU)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Garden.mesh(look[0], look[1])
	var ring := how == "ring"
	many.instance_count = 11 if ring else 4
	for k in many.instance_count:
		var a := TAU * k / 11.0 + rng.randf_range(-0.12, 0.12)
		var out := rng.randf_range(0.82, 0.96) if ring else rng.randf_range(0.95, 1.1)
		if not ring:
			a = (k - 1.5) * 0.42 + rng.randf_range(-0.08, 0.08)
		var foot := Vector3(cos(a) * out - (0.0 if ring else 1.0), 0.0, sin(a) * out)
		foot = node.to_local(world.planet.ground_point(node.to_global(foot).normalized()))
		var size: float = rng.randf_range(look[2], look[3]) * (0.72 if k % 3 == 1 else 1.0)
		var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.UP, rng.randf() * TAU)
		many.set_instance_transform(k, Transform3D(lean.scaled_local(Vector3(size / sqrt(look[4]), size * look[4], size / sqrt(look[4]))), foot))
	node.multimesh = many
	node.material_override = Garden.paint("near")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 45.0
	_patches.append({"id": id, "dir": dir, "node": node, "regrow": 0.0})


func _process(delta: float) -> void:
	for patch in _patches:
		if patch["regrow"] > 0.0:
			patch["regrow"] -= delta
			if patch["regrow"] <= 0.0:
				var node: Node3D = patch["node"]
				node.visible = true
				var full: Basis = node.basis.orthonormalized()
				create_tween().tween_method(func(k: float) -> void: node.basis = full.scaled_local(Vector3(k, k, k)), 0.05, 1.0, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	var full: Basis = node.basis.orthonormalized()
	var shrink := create_tween()
	shrink.tween_method(func(k: float) -> void: node.basis = full.scaled_local(Vector3(k, k, k)), 1.0, 0.05, 0.2)
	shrink.tween_callback(func() -> void:
		node.hide()
		node.basis = full)
	# She stoops for them.
	world.player.face_toward(patch["dir"])
	Gesture.gesture(world.player, func(t: float, _girl: Node3D) -> Dictionary:
		var up := smoothstep(0.35, 0.75, t)
		return {"pose": [1.0, 1.0, 1.7, 1.7, 0.3, 1.0 + up * 0.7, 0.2, 0.05, 0.4, 0.2, 0.05, -0.25 + up * 0.2], "up": -0.15 * (1.0 - up * 0.6), "head": Vector3(-0.35 + 0.35 * up, 0.0, 0.0)}, 0.95)
	Game.add(patch["id"])
	Sfx.play("pop", -8.0, 0.9)
	Game.toast.emit("Poimit sienen: " + String(Game.Items.ITEMS[patch["id"]]["name"]).to_lower() + ".")
