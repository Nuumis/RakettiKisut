extends Node3D
## One animal. It faces -Z and its feet are on this node's position. This is only
## the body: where it goes is decided by whoever owns it (wildlife.gd, or a story),
## which sets `pace`, `mood`, `watching` and `watch_point` while the game runs.
##
## Set `species` (see NAMES) and `variant` (which coat) before adding it.
##
## What each looks like and how it moves is in the folder critters/, in a script
## named after the species. Those that have none yet are built here, from simple shapes.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const HALO_SHADER := preload("res://shaders/halo.gdshader")

## What she reads on the button when she may pet one: what it is called.
const NAMES := {
	"rabbit": "pupu", "fox": "kettu", "hedgehog": "siili", "frog": "sammakko", "duck": "sorsa", "bird": "lintu",
	"penguin": "pingviini", "turtle": "kilpikonna", "crab": "rapu", "ladybug": "leppäkerttu", "snail": "etana",
	"deer": "peura", "doe": "peura", "fawn": "vasa", "crane": "kurki", "capybara": "kapybara", "seal": "norppa",
	"monkey": "apina", "parrot": "papukaija", "cube_sheep": "lammas", "cube_chick": "tipu", "cube_pig": "possu",
}
## How each moves: "walk" swings its legs, "hop" jumps along, "waddle" rocks
## from side to side, "glide" slides, "flap" beats its wings, "pulse" floats.
const GAITS := {
	"rabbit": "hop", "frog": "hop", "bird": "hop", "fox": "walk", "hedgehog": "walk", "deer": "walk", "doe": "walk", "fawn": "walk",
	"capybara": "walk", "penguin": "waddle", "crane": "walk", "duck": "glide", "turtle": "walk", "crab": "walk",
	"ladybug": "walk", "snail": "glide", "butterfly": "flap", "jelly": "pulse", "seal": "glide", "dolphin": "glide",
	"monkey": "walk", "parrot": "hop", "cube_sheep": "walk", "cube_chick": "waddle", "cube_pig": "walk",
}
## These take off when she comes running, and fly a little way (wildlife.gd).
const FLIERS := ["bird", "parrot"]
## These have the script of another in the folder critters/.
const KIN := {"doe": "deer", "fawn": "deer", "lamb": "sheep", "shorn_sheep": "sheep", "calf": "cow", "piglet": "pig", "foal": "pony"}

static var _facts := {}


## What the body script of a species tells about it: one of its constants (NAME, HABIT, VOICE, FOOD, FLIES ..., see
## wildlife.gd), or `otherwise`. A dictionary with the species' name in it gives what stands there.
static func fact(kind: String, what: String, otherwise: Variant = null) -> Variant:
	if not _facts.has(kind):
		var file := "res://scripts/critters/%s.gd" % KIN.get(kind, kind)
		_facts[kind] = {}
		# (With what it has from the scripts it is made on: the bumblebee lives like the bee.)
		var script: Script = load(file) if ResourceLoader.exists(file) else null
		while script != null:
			(_facts[kind] as Dictionary).merge(script.get_script_constant_map())
			script = script.get_base_script()
	var found: Variant = _facts[kind].get(what, otherwise)
	return found[kind] if found is Dictionary and (found as Dictionary).has(kind) else found


static func name_of(kind: String) -> String:
	return NAMES.get(kind, str(fact(kind, "NAME", "eläin")))


static func flies(kind: String) -> bool:
	return kind in FLIERS or fact(kind, "FLIES", false)


## Every kind of animal is only built once. The next ones are copies of it.
static var _molds := {}

## The colours of glowing antlers, for white and for brown deer.
const ANTLER_LIGHT := [Color("ffd0ea"), Color("ffe6b0")]

var species := "rabbit"
var variant := 0
## How fast it is going, in metres per second.
var pace := 0.0
## True makes it turn its head toward `watch_point` (a point in the world).
var watching := false
var watch_point := Vector3.ZERO
## True while it is up in the air on its wings (birds).
var flying := false
## How fast it turns to the left, in radians per second.
var turning := 0.0
## What it does while it stands still: "" (it looks about), "eat", "drink", "sit",
## "lie", "sleep" or "alert". An animal that cannot do that does something like it.
var mood := ""
## True while it floats in the water.
var swimming := false

## Its body, if the folder critters/ has one for it (critters/body.gd).
var own: Node3D

var _body: Node3D
var _head: Node3D
var _head_rest := Vector3.ZERO
var _legs: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _tail: Node3D
var _time := randf() * 10.0
var _stride := 0.0
var _joy := 0.0
var _peck := 0.0
var _next_peck := 3.0


func _ready() -> void:
	var file := "res://scripts/critters/%s.gd" % KIN.get(species, species)
	if ResourceLoader.exists(file):
		own = load(file).new()
		own.critter = self
		add_child(own)
		return
	var key := "%s %d" % [species, variant]
	if not _molds.has(key):
		_build()
		_molds[key] = _pack()
	_body = (_molds[key] as PackedScene).instantiate()
	add_child(_body)
	_head = _body.find_child("Head", true, false)
	if _head != null:
		_head_rest = _head.rotation
	_tail = _body.find_child("Tail", true, false)
	_legs.assign(_body.find_children("Leg*", "Node3D", true, false))
	_wings.assign(_body.find_children("Wing*", "Node3D", true, false))


## Builds the model once, as a mold for all animals of this kind.
func _build() -> void:
	_body = Node3D.new()
	match species:
		"rabbit": _rabbit()
		"fox": _fox()
		"hedgehog": _hedgehog()
		"frog": _frog()
		"duck": _duck()
		"bird": _bird()
		"penguin": _penguin()
		"turtle": _turtle()
		"crab": _crab()
		"ladybug": _ladybug()
		"snail": _snail()
		"butterfly": _butterfly()
		"jelly": _jelly()
		"deer", "doe", "fawn": _deer()
		"crane": _crane()
		"capybara": _capybara()
		"seal": _seal()
		"dolphin": _dolphin()
		"parrot": _parrot()
		"cube_sheep", "cube_chick", "cube_pig": _cube_animal()
	Build.bake(_body)
	if species in ["butterfly", "jelly", "bird", "ladybug", "frog", "crab", "snail", "duck", "parrot"]:
		Build.no_shadows(_body)


func _pack() -> PackedScene:
	# The joints that move are found again by their names.
	if _head != null:
		_head.name = "Head"
	if _tail != null:
		_tail.name = "Tail"
	for i in _legs.size():
		_legs[i].name = "Leg%d" % i
	for i in _wings.size():
		_wings[i].name = "Wing%d" % i
	_give_owner(_body)
	var mold := PackedScene.new()
	mold.pack(_body)
	_body.free()
	_legs.clear()
	_wings.clear()
	return mold


func _give_owner(node: Node) -> void:
	for child in node.get_children():
		child.owner = _body
		_give_owner(child)


## A happy little hop, for when she pets it.
func wiggle() -> void:
	_joy = 1.0
	if own != null:
		own.joy()


func _process(delta: float) -> void:
	if own != null:
		own.live(delta)
		return
	_time += delta
	_joy = move_toward(_joy, 0.0, delta * 1.4)
	var gait: String = GAITS[species]
	var lively := clampf(pace / 1.2, 0.0, 1.0)
	_stride += delta * (3.0 + pace * 5.0) * (1.0 if pace > 0.05 else 0.0)
	var lift := absf(sin(_joy * PI * 2.0)) * 0.16 * _size()
	var rock := 0.0
	var tip := 0.0
	match gait:
		"walk":
			for i in _legs.size():
				# Legs that stand opposite each other swing together.
				var side := 1.0 if i in [0, 3, 4] else -1.0
				_legs[i].rotation.x = sin(_stride * 2.0) * 0.5 * lively * side
			lift += absf(sin(_stride * 2.0)) * 0.02 * lively * _size()
		"hop":
			var hop := maxf(0.0, sin(_stride * 2.2)) * lively
			if not flying:
				lift += hop * 0.2 * _size()
				tip = cos(_stride * 2.2) * 0.28 * lively
			for leg in _legs:
				leg.rotation.x = -hop * 0.9
		"waddle":
			rock = sin(_stride * 2.4) * 0.16 * lively
			for i in _legs.size():
				_legs[i].rotation.x = sin(_stride * 2.4) * 0.5 * lively * (1.0 if i == 0 else -1.0)
			for i in _wings.size():
				_wings[i].rotation.z = (0.25 + 0.2 * sin(_time * 2.0) * lively + _joy) * (-1.0 if i == 0 else 1.0)
		"glide":
			lift += sin(_time * 1.7) * 0.012
			if species == "seal":
				tip = absf(sin(_stride * 1.8)) * 0.1 * lively
		"flap":
			for i in _wings.size():
				_wings[i].rotation.z = sin(_time * 11.0) * 0.9 * (-1.0 if i == 0 else 1.0)
			lift += sin(_time * 3.1) * 0.1
		"pulse":
			var beat := sin(_time * 1.6)
			_body.scale = Vector3(1.0 + beat * 0.07, 1.0 - beat * 0.09, 1.0 + beat * 0.07)
			lift += beat * 0.12
			for i in _legs.size():
				_legs[i].rotation = Vector3(sin(_time * 1.3 + i) * 0.16, 0.0, cos(_time * 1.1 + i) * 0.16)
	if species in FLIERS:
		for i in _wings.size():
			var beat := sin(_time * (24.0 if species == "bird" else 15.0)) if flying else 0.0
			_wings[i].rotation.z = beat * (-1.0 if i == 0 else 1.0)
			_wings[i].scale.x = 1.0 if flying else 0.35
	_body.position.y = lift
	_body.rotation.z = rock
	_body.rotation.x = tip
	if _tail != null:
		_tail.rotation.y = sin(_time * 2.6) * 0.25 + sin(_time * 17.0) * 0.35 * _joy
	if _head != null:
		_look(delta)


func _size() -> float:
	return 2.0 if species in ["deer", "doe", "crane"] else 1.0


## Turns the head toward what it watches; otherwise it looks about, and grazes now and then.
func _look(delta: float) -> void:
	var want := Vector3.ZERO
	if watching:
		var at := _head.get_parent_node_3d().to_local(watch_point) - _head.position
		want.y = clampf(atan2(-at.x, -at.z), -1.1, 1.1)
		_next_peck = maxf(_next_peck, 2.0)
		_peck = 0.0  # it lifts its head out of the grass to look at her
	else:
		want.y = sin(_time * 0.5) * 0.4
		_next_peck -= delta
		if _next_peck < 0.0 and pace < 0.05:
			_peck += delta
			if _peck > 2.6:
				_peck = 0.0
				_next_peck = randf_range(3.0, 9.0)
	if _peck > 0.0:
		var down: float = {"deer": -1.35, "doe": -1.35, "fawn": -1.0, "crane": -1.5, "bird": -0.9, "rabbit": -0.35, "capybara": -0.3, "parrot": -0.7}.get(species, 0.0)
		want.x = down * sin(clampf(_peck / 2.6, 0.0, 1.0) * PI) if pace < 0.05 else 0.0
	_head.rotation = _head.rotation.lerp(_head_rest + want, 1.0 - exp(-5.0 * delta))


# ------------------------------------------------------------ parts

## The animals of the cube planet are all made of boxes.
func _cube_animal() -> void:
	var dark := Mat.pair(Pal.COFFEE_PAIR)
	if species == "cube_chick":
		var yellow := Mat.pair(Pal.YELLOW)
		Build.box(_body, Vector3(0.26, 0.24, 0.3), yellow, Vector3(0.0, 0.24, 0.0))
		for side: float in [-1.0, 1.0]:
			var wing := Build.pivot(_body, Vector3(0.14 * side, 0.32, 0.0))
			Build.box(wing, Vector3(0.04, 0.16, 0.2), yellow, Vector3(0.01 * side, -0.07, 0.0))
			_wings.append(wing)
			var leg := Build.pivot(_body, Vector3(0.07 * side, 0.14, 0.0))
			Build.box(leg, Vector3(0.04, 0.14, 0.04), Mat.pair(Pal.GINGER), Vector3(0.0, -0.07, 0.0))
			_legs.append(leg)
		_head = Build.pivot(_body, Vector3(0.0, 0.36, -0.12))
		Build.box(_head, Vector3(0.22, 0.22, 0.2), yellow, Vector3(0.0, 0.1, 0.0))
		Build.box(_head, Vector3(0.1, 0.05, 0.1), Mat.pair(Pal.GINGER), Vector3(0.0, 0.07, -0.13))
		for side: float in [-1.0, 1.0]:
			Build.box(_head, Vector3(0.035, 0.05, 0.02), dark, Vector3(0.07 * side, 0.14, -0.105))
		return
	var pig := species == "cube_pig"
	var coat := Mat.pair(Pal.PINK if pig else [Pal.WHITE, Pal.GREY, Pal.ROSE][variant % 3])
	var skin := Mat.pair(Pal.PINK if pig else Pal.SKIN)
	var deep := 0.42 if pig else 0.52
	Build.box(_body, Vector3(deep, deep * 0.9, 0.7), coat, Vector3(0.0, 0.2 + deep * 0.45, 0.0))
	for at: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		var leg := Build.pivot(_body, Vector3(deep * 0.32 * at.x, 0.24, 0.24 * at.y))
		Build.box(leg, Vector3(0.12, 0.24, 0.12), skin, Vector3(0.0, -0.12, 0.0))
		_legs.append(leg)
	_head = Build.pivot(_body, Vector3(0.0, 0.24 + deep * 0.7, -0.38))
	Build.box(_head, Vector3(0.32, 0.32, 0.28), skin, Vector3(0.0, 0.04, -0.08))
	if pig:
		Build.box(_head, Vector3(0.16, 0.11, 0.08), Mat.pair(Pal.ROSE), Vector3(0.0, -0.02, -0.24))
	else:
		Build.box(_head, Vector3(0.38, 0.16, 0.3), coat, Vector3(0.0, 0.2, -0.04))
	for side: float in [-1.0, 1.0]:
		Build.box(_head, Vector3(0.05, 0.06, 0.02), dark, Vector3(0.1 * side, 0.08, -0.225))
		Build.box(_head, Vector3(0.1, 0.08, 0.06), skin, Vector3(0.2 * side, 0.1 if not pig else 0.2, -0.02))
	_tail = Build.pivot(_body, Vector3(0.0, 0.24 + deep * 0.7, 0.35))
	Build.box(_tail, Vector3(0.08, 0.08, 0.1), coat, Vector3(0.0, 0.0, 0.04))


## A rod from `a` to `b`, `thick` at its start and `thin` at its end.
static func stick(parent: Node3D, a: Vector3, b: Vector3, thick: float, thin: float, mat: Material) -> MeshInstance3D:
	var rod := Build.cylinder(parent, thin, thick, a.distance_to(b), mat, (a + b) * 0.5, Vector3.ZERO, 6)
	var way := (b - a).normalized()
	rod.basis = Basis(Quaternion(Vector3.UP, way)) if way.dot(Vector3.UP) > -0.999 else Basis.from_euler(Vector3(PI, 0.0, 0.0))
	return rod


## A pair of branching antlers standing on `parent`, about `size` metres high.
static func antlers(parent: Node3D, mat: Material, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		var points: Array[Vector3] = [Vector3(0.1 * side, 0.0, 0.0), Vector3(0.3 * side, 0.24, 0.08),
				Vector3(0.42 * side, 0.58, 0.05), Vector3(0.34 * side, 1.0, -0.08)]
		for i in 3:
			stick(parent, points[i] * size, points[i + 1] * size, (0.062 - i * 0.012) * size, (0.05 - i * 0.012) * size, mat)
			Build.sphere(parent, (0.052 - i * 0.011) * size, mat, points[i + 1] * size, Vector3.ONE, 6)
		# The side branches, pointing up and forward.
		for branch: Array in [[0, Vector3(0.22, 0.36, -0.26)], [1, Vector3(0.64, 0.56, -0.02)], [2, Vector3(0.6, 0.94, 0.0)], [2, Vector3(0.2, 0.86, -0.22)]]:
			var from: Vector3 = points[int(branch[0]) + 1] * size
			var to: Vector3 = branch[1]
			to.x *= side
			stick(parent, from, to * size, 0.034 * size, 0.014 * size, mat)
			Build.sphere(parent, 0.02 * size, mat, to * size, Vector3.ONE, 5)


## The two feelers of a martian kitty, with glowing balls at their tips, on a
## head about `size` metres wide. Returns the joints they sway on.
static func feelers(parent: Node3D, at: Vector3, size: float, stalk: Material, glow: Color) -> Array[Node3D]:
	var joints: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var joint := Build.pivot(parent, at + Vector3(0.1 * size * side, 0.0, 0.0), Vector3(0.0, 0.0, -14.0 * side))
		var bend := Vector3(0.05 * side, 0.36, -0.02) * size
		var tip := Vector3(0.17 * side, 0.62, -0.08) * size
		stick(joint, Vector3.ZERO, bend, 0.05 * size, 0.04 * size, stalk)
		stick(joint, bend, tip, 0.04 * size, 0.03 * size, stalk)
		Build.sphere(joint, 0.1 * size, Mat.glow(glow), tip, Vector3.ONE, 8)
		joints.append(joint)
	return joints


## Soft light round something that glows.
static func halo(parent: Node3D, color: Color, at: Vector3, wide: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = HALO_SHADER
	m.set_shader_parameter("glow_color", color)
	var square := QuadMesh.new()
	square.size = Vector2.ONE * wide
	var shine := Build.add(parent, square, m, at)
	shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shine.extra_cull_margin = wide
	shine.set_meta("keep", true)  # not to be melted together with the rest
	return shine


## Two eyes, on either side of the middle at `at`.
func _eyes(parent: Node3D, at: Vector3, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		Build.sphere(parent, size, Mat.glow(Pal.COFFEE), Vector3(at.x * side, at.y, at.z), Vector3(0.7, 1.2, 0.7), 8)
		Build.sphere(parent, size * 0.35, Mat.glow(Pal.WHITE[0]), Vector3((at.x + size * 0.25) * side, at.y + size * 0.45, at.z - size * 0.5), Vector3.ONE, 5)


func _leg(at: Vector3, length: float, thick: float, mat: Material, foot: Material) -> void:
	var leg := Build.pivot(_body, at)
	Build.cylinder(leg, thick, thick * 0.72, length, mat, Vector3(0.0, -length * 0.5, 0.0), Vector3.ZERO, 7)
	Build.sphere(leg, thick * 1.05, foot, Vector3(0.0, -length + thick * 0.5, -thick * 0.2), Vector3(1.0, 0.8, 1.2), 7)
	_legs.append(leg)


# ------------------------------------------------------------ the animals

func _rabbit() -> void:
	var coat: Array = [[Color("c8a27c"), Color("9a7656")], Pal.GREY, Pal.WHITE, Pal.CREAM][variant % 4]
	var fur := Mat.pair(coat)
	var white := Mat.pair(Pal.WHITE)
	Build.sphere(_body, 0.15, fur, Vector3(0.0, 0.17, 0.04), Vector3(0.9, 0.95, 1.25), 10)
	Build.sphere(_body, 0.065, white, Vector3(0.0, 0.19, 0.23), Vector3.ONE, 8)
	for side: float in [-1.0, 1.0]:
		var foot := Build.pivot(_body, Vector3(0.08 * side, 0.06, 0.08))
		Build.sphere(foot, 0.055, fur, Vector3(0.0, -0.02, -0.02), Vector3(0.8, 0.7, 1.7), 8)
		_legs.append(foot)
		Build.sphere(_body, 0.04, fur, Vector3(0.06 * side, 0.04, -0.13), Vector3(0.8, 0.8, 1.2), 7)
	_head = Build.pivot(_body, Vector3(0.0, 0.27, -0.15))
	Build.sphere(_head, 0.1, fur, Vector3(0.0, 0.02, -0.03), Vector3(0.95, 0.95, 1.05), 10)
	Build.sphere(_head, 0.045, white, Vector3(0.0, -0.015, -0.12), Vector3(1.1, 0.8, 0.7), 8)
	Build.sphere(_head, 0.016, Mat.pair(Pal.ROSE), Vector3(0.0, 0.005, -0.152), Vector3.ONE, 6)
	_eyes(_head, Vector3(0.062, 0.045, -0.095), 0.019)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_head, 0.036, fur, Vector3(0.045 * side, 0.2, 0.02), Vector3(0.85, 3.2, 0.5), 8)
		Build.sphere(_head, 0.022, Mat.pair(Pal.PINK), Vector3(0.045 * side, 0.2, 0.004), Vector3(0.8, 3.6, 0.4), 6)


func _fox() -> void:
	var coat: Array = [[Color("e27b3a"), Color("b2562a")], Pal.WHITE][variant % 2]
	var fur := Mat.pair(coat)
	var white := Mat.pair(Pal.WHITE)
	var dark := Mat.pair(Pal.DARK) if variant % 2 == 0 else Mat.pair(Pal.GREY)
	Build.sphere(_body, 0.15, fur, Vector3(0.0, 0.32, 0.0), Vector3(0.9, 0.95, 1.9), 10)
	Build.sphere(_body, 0.11, white, Vector3(0.0, 0.29, -0.2), Vector3(0.9, 1.0, 0.9), 8)
	for z: float in [-0.17, 0.17]:
		for side: float in [-1.0, 1.0]:
			_leg(Vector3(0.075 * side, 0.26, z), 0.26, 0.034, dark, dark)
	_tail = Build.pivot(_body, Vector3(0.0, 0.34, 0.26))
	Build.sphere(_tail, 0.085, fur, Vector3(0.0, 0.05, 0.17), Vector3(0.95, 0.95, 2.2), 9)
	Build.sphere(_tail, 0.06, white, Vector3(0.0, 0.09, 0.36), Vector3(0.9, 0.9, 1.5), 8)
	_head = Build.pivot(_body, Vector3(0.0, 0.44, -0.26))
	Build.sphere(_head, 0.115, fur, Vector3(0.0, 0.02, -0.03), Vector3(1.05, 0.9, 1.0), 10)
	Build.cylinder(_head, 0.02, 0.07, 0.15, white, Vector3(0.0, -0.015, -0.17), Vector3(-90.0, 0.0, 0.0), 8)
	Build.sphere(_head, 0.022, Mat.glow(Pal.COFFEE), Vector3(0.0, -0.01, -0.245), Vector3.ONE, 6)
	_eyes(_head, Vector3(0.06, 0.04, -0.12), 0.019)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(_head, 0.0, 0.05, 0.13, fur, Vector3(0.07 * side, 0.15, 0.0), Vector3(0.0, 0.0, -10.0 * side), 6)
		Build.cylinder(_head, 0.0, 0.028, 0.08, dark, Vector3(0.07 * side, 0.145, -0.022), Vector3(0.0, 0.0, -10.0 * side), 6)


func _hedgehog() -> void:
	var skin := Mat.cel(Color("e8c79a"), Color("c09a70"))
	var spikes := Mat.cel(Color("7a5640"), Color("513628"))
	Build.sphere(_body, 0.13, skin, Vector3(0.0, 0.1, -0.03), Vector3(0.95, 0.75, 1.25), 9)
	Build.sphere(_body, 0.15, spikes, Vector3(0.0, 0.13, 0.04), Vector3(1.0, 0.85, 1.15), 10)
	for k in 22:
		var a := k * 2.4
		var up := 0.15 + 0.8 * fposmod(k * 0.382, 1.0)
		var out := sqrt(1.0 - up * up)
		var way := Vector3(cos(a) * out, up, sin(a) * out * 1.1)
		if way.z < -0.6:
			continue
		stick(_body, Vector3(0.0, 0.12, 0.04) + way * 0.12, Vector3(0.0, 0.13, 0.05) + way * 0.2, 0.02, 0.002, spikes)
	for z: float in [-0.08, 0.1]:
		for side: float in [-1.0, 1.0]:
			_leg(Vector3(0.07 * side, 0.06, z), 0.06, 0.022, skin, skin)
	_head = Build.pivot(_body, Vector3(0.0, 0.1, -0.15))
	Build.cylinder(_head, 0.018, 0.07, 0.13, skin, Vector3(0.0, 0.0, -0.05), Vector3(-90.0, 0.0, 0.0), 8)
	Build.sphere(_head, 0.022, Mat.glow(Pal.COFFEE), Vector3(0.0, 0.0, -0.12), Vector3.ONE, 6)
	_eyes(_head, Vector3(0.04, 0.035, -0.045), 0.014)


func _frog() -> void:
	var green := Mat.pair([Pal.GRASS, Pal.LEAF, Pal.ROSE][variant % 3])
	Build.sphere(_body, 0.1, green, Vector3(0.0, 0.09, 0.0), Vector3(1.05, 0.8, 1.15), 10)
	Build.sphere(_body, 0.085, Mat.pair(Pal.CREAM), Vector3(0.0, 0.065, -0.03), Vector3(1.0, 0.7, 1.05), 8)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_body, 0.036, green, Vector3(0.055 * side, 0.165, -0.06), Vector3.ONE, 8)
		Build.sphere(_body, 0.02, Mat.glow(Pal.COFFEE), Vector3(0.06 * side, 0.172, -0.085), Vector3.ONE, 6)
		var leg := Build.pivot(_body, Vector3(0.09 * side, 0.06, 0.05))
		Build.sphere(leg, 0.045, green, Vector3(0.015 * side, 0.0, 0.0), Vector3(0.8, 0.9, 1.5), 7)
		Build.sphere(leg, 0.028, green, Vector3(0.035 * side, -0.045, -0.03), Vector3(1.0, 0.4, 1.8), 6)
		_legs.append(leg)


func _duck() -> void:
	var looks: Array = [[Pal.WOOD, Pal.LEAF], [Pal.CREAM, Pal.WOOD], [Pal.WHITE, Pal.WHITE], [Pal.YELLOW, Pal.YELLOW]]
	var look: Array = looks[variant % 4]
	var body := Mat.pair(look[0])
	var s := 0.6 if variant % 4 == 3 else 1.0
	_body.scale = Vector3.ONE * s
	Build.sphere(_body, 0.16, body, Vector3(0.0, 0.06, 0.0), Vector3(0.85, 0.75, 1.4), 10)
	Build.cylinder(_body, 0.0, 0.07, 0.14, body, Vector3(0.0, 0.12, 0.23), Vector3(60.0, 0.0, 0.0), 6)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_body, 0.1, Mat.pair(Pal.WOOD) if variant % 4 < 2 else body, Vector3(0.11 * side, 0.09, 0.03), Vector3(0.35, 0.6, 1.3), 8)
	_head = Build.pivot(_body, Vector3(0.0, 0.16, -0.15))
	Build.cylinder(_head, 0.045, 0.055, 0.12, Mat.pair(look[1]), Vector3(0.0, 0.04, 0.0), Vector3.ZERO, 8)
	Build.sphere(_head, 0.075, Mat.pair(look[1]), Vector3(0.0, 0.13, -0.02), Vector3.ONE, 9)
	Build.box(_head, Vector3(0.06, 0.02, 0.09), Mat.pair(Pal.GINGER), Vector3(0.0, 0.115, -0.11))
	_eyes(_head, Vector3(0.045, 0.15, -0.075), 0.013)


func _bird() -> void:
	var looks: Array = [[Pal.YELLOW, Pal.DENIM], [Pal.RED, Pal.GREY], [Pal.WHITE, Pal.WHITE], [Pal.PINK, Pal.ROSE]]
	var look: Array = looks[variant % 4]
	Build.sphere(_body, 0.075, Mat.pair(look[0]), Vector3(0.0, 0.1, 0.0), Vector3(0.95, 0.95, 1.15), 9)
	Build.sphere(_body, 0.07, Mat.pair(look[1]), Vector3(0.0, 0.118, 0.025), Vector3(0.95, 0.85, 1.15), 8)
	Build.box(_body, Vector3(0.05, 0.012, 0.11), Mat.pair(look[1]), Vector3(0.0, 0.11, 0.13), Vector3(12.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		var wing := Build.pivot(_body, Vector3(0.05 * side, 0.12, 0.0))
		Build.sphere(wing, 0.07, Mat.pair(look[1]), Vector3(0.06 * side, 0.0, 0.01), Vector3(1.3, 0.16, 0.75), 7)
		_wings.append(wing)
		Build.cylinder(_body, 0.006, 0.006, 0.05, Mat.pair(Pal.DARK), Vector3(0.022 * side, 0.025, 0.0), Vector3.ZERO, 4)
	_head = Build.pivot(_body, Vector3(0.0, 0.17, -0.05))
	Build.sphere(_head, 0.05, Mat.pair(look[1]), Vector3(0.0, 0.015, 0.0), Vector3.ONE, 8)
	Build.cylinder(_head, 0.0, 0.014, 0.04, Mat.pair(Pal.GINGER), Vector3(0.0, 0.01, -0.06), Vector3(-90.0, 0.0, 0.0), 5)
	_eyes(_head, Vector3(0.03, 0.025, -0.036), 0.009)


## A big bright parrot with a long tail.
func _parrot() -> void:
	var looks: Array = [
		[["e8423f", "b52f3a"], ["3f86d6", "2c62a8"], ["f2d24c", "c9a52e"]],
		[["4fb85a", "348a48"], ["f2d24c", "c9a52e"], ["e8423f", "b52f3a"]],
		[["3f9fe0", "2c74b0"], ["f2b33d", "cf8e26"], ["f4f6ee", "cfd8d4"]],
		[["ff8fb8", "d8648f"], ["fff0f4", "e8c8d4"], ["7fe0d0", "4fb8a8"]],
	]
	var look: Array = looks[variant % 4]
	var main := Mat.cel(Color(look[0][0]), Color(look[0][1]))
	var second := Mat.cel(Color(look[1][0]), Color(look[1][1]))
	var third := Mat.cel(Color(look[2][0]), Color(look[2][1]))
	Build.sphere(_body, 0.11, main, Vector3(0.0, 0.2, 0.02), Vector3(0.9, 1.25, 1.0), 11)
	Build.sphere(_body, 0.09, third, Vector3(0.0, 0.2, -0.035), Vector3(0.8, 1.1, 0.8), 9)
	for k: int in 3:
		Build.box(_body, Vector3(0.035, 0.014, 0.3), [main, second, third][k], Vector3((k - 1) * 0.024, 0.12 - k * 0.006, 0.2), Vector3(24.0, (k - 1) * 7.0, 0.0))
	for side: float in [-1.0, 1.0]:
		var wing := Build.pivot(_body, Vector3(0.08 * side, 0.25, 0.02))
		Build.sphere(wing, 0.1, main, Vector3(0.09 * side, 0.0, 0.0), Vector3(1.2, 0.18, 0.75), 8)
		Build.sphere(wing, 0.1, second, Vector3(0.15 * side, -0.004, 0.04), Vector3(1.25, 0.14, 0.7), 8)
		Build.sphere(wing, 0.08, third, Vector3(0.19 * side, -0.008, 0.085), Vector3(1.2, 0.12, 0.6), 7)
		_wings.append(wing)
		Build.cylinder(_body, 0.011, 0.011, 0.09, Mat.pair(Pal.DARK), Vector3(0.04 * side, 0.045, 0.0), Vector3.ZERO, 5)
	_head = Build.pivot(_body, Vector3(0.0, 0.33, -0.01))
	Build.sphere(_head, 0.085, main, Vector3(0.0, 0.03, 0.0), Vector3.ONE, 11)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_head, 0.034, Mat.pair(Pal.WHITE), Vector3(0.052 * side, 0.04, -0.05), Vector3.ONE, 8)
	Build.sphere(_head, 0.034, Mat.pair(Pal.DARK), Vector3(0.0, 0.015, -0.085), Vector3(0.8, 1.0, 1.0), 8)
	Build.cylinder(_head, 0.026, 0.0, 0.05, Mat.pair(Pal.DARK), Vector3(0.0, -0.015, -0.1), Vector3(12.0, 0.0, 0.0), 6)
	for k in 3:
		Build.cylinder(_head, 0.0, 0.016, 0.07, second, Vector3(0.0, 0.115 - k * 0.012, 0.0 + k * 0.03), Vector3(20.0 + k * 22.0, 0.0, 0.0), 5)
	_eyes(_head, Vector3(0.07, 0.045, -0.068), 0.012)


func _penguin() -> void:
	var dark := Mat.cel(Color("4a4652"), Color("302c38")) if variant % 3 != 2 else Mat.pair(Pal.GREY)
	var white := Mat.pair(Pal.WHITE)
	var orange := Mat.pair(Pal.GINGER)
	var s := 1.0 if variant % 3 != 2 else 0.62  # the third kind is a grey chick
	_body.scale = Vector3.ONE * s
	Build.sphere(_body, 0.2, dark, Vector3(0.0, 0.3, 0.0), Vector3(0.95, 1.35, 0.9), 12)
	Build.sphere(_body, 0.18, white, Vector3(0.0, 0.28, -0.05), Vector3(0.88, 1.28, 0.82), 12)
	for side: float in [-1.0, 1.0]:
		var foot := Build.pivot(_body, Vector3(0.08 * side, 0.07, 0.0))
		Build.sphere(foot, 0.06, orange, Vector3(0.0, -0.045, -0.05), Vector3(0.9, 0.35, 1.5), 7)
		_legs.append(foot)
		var wing := Build.pivot(_body, Vector3(0.17 * side, 0.42, 0.0))
		Build.sphere(wing, 0.1, dark, Vector3(0.03 * side, -0.12, 0.0), Vector3(0.3, 1.5, 0.75), 8)
		_wings.append(wing)
	_head = Build.pivot(_body, Vector3(0.0, 0.55, 0.0))
	Build.sphere(_head, 0.135, dark, Vector3(0.0, 0.06, 0.0), Vector3.ONE, 12)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_head, 0.06, white, Vector3(0.05 * side, 0.06, -0.085), Vector3(1.0, 1.2, 0.7), 8)
	Build.cylinder(_head, 0.005, 0.035, 0.09, orange, Vector3(0.0, 0.03, -0.17), Vector3(-90.0, 0.0, 0.0), 7)
	_eyes(_head, Vector3(0.055, 0.08, -0.125), 0.018)


func _turtle() -> void:
	var skin := Mat.pair(Pal.GRASS)
	Build.sphere(_body, 0.24, Mat.pair(Pal.LEAF), Vector3(0.0, 0.12, 0.0), Vector3(1.0, 0.62, 1.15), 12)
	Build.cylinder(_body, 0.25, 0.27, 0.05, Mat.pair(Pal.SAND), Vector3(0.0, 0.09, 0.0), Vector3.ZERO, 12)
	for k in 6:
		var a := k * TAU / 6.0
		Build.sphere(_body, 0.06, Mat.pair(Pal.PINE), Vector3(cos(a) * 0.14, 0.215, sin(a) * 0.16), Vector3(1.0, 0.3, 1.0), 6)
	for z: float in [-0.17, 0.17]:
		for side: float in [-1.0, 1.0]:
			var fin := Build.pivot(_body, Vector3(0.19 * side, 0.08, z))
			Build.sphere(fin, 0.07, skin, Vector3(0.08 * side, -0.03, -0.01), Vector3(1.6, 0.3, 0.8), 7)
			_legs.append(fin)
	_head = Build.pivot(_body, Vector3(0.0, 0.14, -0.28))
	Build.sphere(_head, 0.085, skin, Vector3(0.0, 0.02, -0.04), Vector3(0.9, 0.85, 1.15), 9)
	_eyes(_head, Vector3(0.05, 0.05, -0.1), 0.017)


func _crab() -> void:
	var red := Mat.pair(Pal.RED) if variant % 2 == 0 else Mat.pair(Pal.GINGER)
	Build.sphere(_body, 0.11, red, Vector3(0.0, 0.1, 0.0), Vector3(1.35, 0.65, 1.0), 10)
	for side: float in [-1.0, 1.0]:
		Build.cylinder(_body, 0.01, 0.012, 0.08, red, Vector3(0.04 * side, 0.19, -0.05), Vector3.ZERO, 5)
		Build.sphere(_body, 0.02, Mat.glow(Pal.COFFEE), Vector3(0.04 * side, 0.235, -0.055), Vector3.ONE, 6)
		for z: float in [-0.04, 0.03, 0.09]:
			var leg := Build.pivot(_body, Vector3(0.12 * side, 0.09, z))
			stick(leg, Vector3.ZERO, Vector3(0.09 * side, -0.085, 0.0), 0.016, 0.008, red)
			_legs.append(leg)
		stick(_body, Vector3(0.12 * side, 0.1, -0.06), Vector3(0.17 * side, 0.15, -0.14), 0.018, 0.018, red)
		Build.sphere(_body, 0.05, red, Vector3(0.17 * side, 0.18, -0.17), Vector3(0.9, 0.7, 1.2), 7)


func _ladybug() -> void:
	var shell := Mat.pair(Pal.RED) if variant % 2 == 0 else Mat.cel(Color("ffd166"), Color("d8a13a"))
	var dark := Mat.pair(Pal.DARK)
	Build.sphere(_body, 0.19, shell, Vector3(0.0, 0.12, 0.02), Vector3(1.0, 0.75, 1.15), 12)
	Build.box(_body, Vector3(0.012, 0.02, 0.36), dark, Vector3(0.0, 0.258, 0.02))
	for side: float in [-1.0, 1.0]:
		for spot: Vector3 in [Vector3(0.09, 0.225, -0.06), Vector3(0.12, 0.2, 0.06), Vector3(0.07, 0.235, 0.12)]:
			Build.sphere(_body, 0.034, dark, Vector3(spot.x * side, spot.y, spot.z), Vector3(1.0, 0.5, 1.0), 6)
		for z: float in [-0.08, 0.02, 0.12]:
			var leg := Build.pivot(_body, Vector3(0.15 * side, 0.07, z))
			stick(leg, Vector3.ZERO, Vector3(0.07 * side, -0.065, 0.0), 0.014, 0.01, dark)
			_legs.append(leg)
	_head = Build.pivot(_body, Vector3(0.0, 0.11, -0.2))
	Build.sphere(_head, 0.085, dark, Vector3(0.0, 0.0, -0.01), Vector3(1.1, 0.9, 0.8), 9)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_head, 0.024, Mat.glow(Pal.WHITE[0]), Vector3(0.045 * side, 0.02, -0.066), Vector3.ONE, 6)
		Build.sphere(_head, 0.012, Mat.glow(Pal.COFFEE), Vector3(0.045 * side, 0.02, -0.086), Vector3.ONE, 5)
		stick(_head, Vector3(0.03 * side, 0.06, -0.02), Vector3(0.07 * side, 0.16, -0.07), 0.008, 0.005, dark)


func _snail() -> void:
	var glow: Color = [Color("ffd166"), Color("ef6f9a"), Color("5fd0d8")][variant % 3]
	var skin := Mat.cel(Color("f6dcc0"), Color("cfa98e"))
	Build.sphere(_body, 0.11, skin, Vector3(0.0, 0.06, 0.0), Vector3(0.75, 0.55, 2.2), 9)
	# The shell: a spiral of balls, getting smaller toward the middle.
	for k in 9:
		var a := k * 0.72
		var r := 0.13 - k * 0.013
		Build.sphere(_body, 0.1 - k * 0.0075, Mat.glow(glow.lerp(Color.WHITE, 0.08 * k)),
				Vector3(0.02 * k * 0.4, 0.23 + sin(a) * r, 0.05 - cos(a) * r), Vector3(0.8, 1.0, 1.0), 9)
	_head = Build.pivot(_body, Vector3(0.0, 0.08, -0.22))
	Build.sphere(_head, 0.075, skin, Vector3(0.0, 0.05, 0.0), Vector3(0.95, 1.1, 1.0), 9)
	for side: float in [-1.0, 1.0]:
		stick(_head, Vector3(0.035 * side, 0.1, -0.01), Vector3(0.06 * side, 0.22, -0.04), 0.012, 0.01, skin)
		Build.sphere(_head, 0.024, Mat.glow(Pal.COFFEE), Vector3(0.06 * side, 0.235, -0.045), Vector3.ONE, 6)
		Build.sphere(_head, 0.016, Mat.pair(Pal.PINK), Vector3(0.05 * side, 0.04, -0.06), Vector3.ONE, 5)


func _butterfly() -> void:
	var color: Color = [Pal.YELLOW[0], Pal.ROSE[0], Pal.DENIM[0], Color("ffd9ec"), Color("6fe0d0")][variant % 5]
	var wing_mat := Mat.glow(color)
	Build.capsule(_body, 0.012, 0.11, Mat.pair(Pal.DARK), Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		var wing := Build.pivot(_body)
		Build.sphere(wing, 0.07, wing_mat, Vector3(0.075 * side, 0.0, -0.03), Vector3(1.0, 0.05, 0.85), 8)
		Build.sphere(wing, 0.05, wing_mat, Vector3(0.06 * side, 0.0, 0.05), Vector3(1.0, 0.05, 0.9), 7)
		_wings.append(wing)


func _jelly() -> void:
	var color: Color = [Color("ef6f9a"), Color("ffd166"), Color("4fc8d8")][variant % 3]
	var dome := SphereMesh.new()
	dome.radius = 0.34
	dome.height = 0.34
	dome.is_hemisphere = true
	dome.radial_segments = 14
	dome.rings = 5
	Build.add(_body, dome, Mat.glow(color), Vector3(0.0, 0.0, 0.0))
	Build.cylinder(_body, 0.34, 0.2, 0.09, Mat.glow(color.lerp(Color.WHITE, 0.45)), Vector3(0.0, -0.04, 0.0), Vector3.ZERO, 14)
	for k in 4:
		var a := k * TAU / 4.0 + 0.5
		Build.sphere(_body, 0.045, Mat.glow(Color("fff6d8")), Vector3(cos(a) * 0.2, 0.24, sin(a) * 0.2), Vector3(1.0, 0.5, 1.0), 6)
	for k in 6:
		var a := k * TAU / 6.0
		var arm := Build.pivot(_body, Vector3(cos(a) * 0.18, -0.06, sin(a) * 0.18))
		Build.cylinder(arm, 0.02, 0.006, 0.62, Mat.glow(color.lerp(Color.WHITE, 0.3)), Vector3(0.0, -0.3, 0.0), Vector3.ZERO, 5)
		_legs.append(arm)
	_eyes(_body, Vector3(0.09, 0.1, -0.31), 0.03)
	halo(_body, color, Vector3(0.0, 0.05, 0.0), 1.9)


## A stag ("deer"), a doe or a fawn, white (0) or brown (1). Its antlers glow.
func _deer() -> void:
	var white_one := variant % 2 == 0
	var coat: Array = [Color("fff6f2"), Color("e3c8cc")] if white_one else [Color("9a6a4c"), Color("6c4632")]
	var belly: Array = Pal.WHITE if not white_one else [Color("ffffff"), Color("efdcdf")]
	var fur := Mat.pair(coat)
	var pale := Mat.pair(belly)
	var dark := Mat.pair(Pal.DARK)
	var little := species == "fawn"
	var s := 0.55 if little else (0.92 if species == "doe" else 1.05)
	_body.scale = Vector3.ONE * s
	var hips := 0.78 if not little else 0.7
	# The body: a deep chest and round hindquarters.
	Build.sphere(_body, 0.25, fur, Vector3(0.0, hips + 0.14, -0.2), Vector3(0.85, 1.05, 1.15), 12)
	Build.sphere(_body, 0.26, fur, Vector3(0.0, hips + 0.14, 0.2), Vector3(0.88, 1.0, 1.1), 12)
	Build.sphere(_body, 0.23, fur, Vector3(0.0, hips + 0.14, 0.0), Vector3(0.88, 1.0, 1.4), 12)
	Build.sphere(_body, 0.2, pale, Vector3(0.0, hips + 0.03, 0.0), Vector3(0.8, 0.9, 1.8), 10)
	for z: float in [-0.27, 0.27]:
		for side: float in [-1.0, 1.0]:
			_leg(Vector3(0.12 * side, hips + 0.02, z), hips + 0.02, 0.05 if not little else 0.056, fur, dark)
	_tail = Build.pivot(_body, Vector3(0.0, hips + 0.26, 0.45))
	Build.sphere(_tail, 0.07, pale, Vector3(0.0, 0.02, 0.04), Vector3(0.8, 1.3, 0.8), 8)
	if little or not white_one:
		# Pale spots along the back.
		for k in 9:
			var side := 1.0 if k % 2 == 0 else -1.0
			Build.sphere(_body, 0.03, pale, Vector3((0.12 + 0.05 * (k % 3)) * side, hips + 0.335 - 0.035 * (k % 3), -0.28 + k * 0.075), Vector3(1.0, 0.6, 1.0), 6)
	# The neck and head, as one joint that can reach down to graze.
	_head = Build.pivot(_body, Vector3(0.0, hips + 0.24, -0.36))
	var reach := 0.42 if not little else 0.3
	var top := Vector3(0.0, reach, -0.2)
	stick(_head, Vector3(0.0, -0.1, 0.06), top, 0.15, 0.095, fur)
	stick(_head, Vector3(0.0, -0.1, -0.03), top + Vector3(0.0, -0.08, -0.04), 0.11, 0.06, pale)
	var big := 1.25 if little else 1.0
	Build.sphere(_head, 0.12 * big, fur, top + Vector3(0.0, 0.05, -0.03), Vector3(0.9, 0.95, 1.1), 12)
	Build.cylinder(_head, 0.05 * big, 0.085 * big, 0.2 * big, fur, top + Vector3(0.0, 0.015, -0.18 * big), Vector3(-82.0, 0.0, 0.0), 9)
	Build.sphere(_head, 0.052 * big, pale, top + Vector3(0.0, 0.0, -0.27 * big), Vector3(1.0, 0.85, 0.8), 8)
	Build.sphere(_head, 0.028 * big, Mat.glow(Pal.COFFEE), top + Vector3(0.0, 0.02, -0.305 * big), Vector3(1.1, 0.8, 0.8), 7)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_head, 0.031 * big, Mat.glow(Pal.COFFEE), top + Vector3(0.088 * big * side, 0.075, -0.1), Vector3(0.6, 1.15, 0.8), 8)
		Build.sphere(_head, 0.01 * big, Mat.glow(Pal.WHITE[0]), top + Vector3(0.1 * big * side, 0.09, -0.115), Vector3.ONE, 5)
		var ear := Build.sphere(_head, 0.055 * big, fur, top + Vector3(0.15 * big * side, 0.13, 0.03), Vector3(1.6, 0.75, 0.5), 8)
		ear.rotation_degrees = Vector3(0.0, 0.0, 22.0 * side)
		var inside := Build.sphere(_head, 0.035 * big, Mat.pair(Pal.PINK), top + Vector3(0.15 * big * side, 0.13, 0.008), Vector3(1.7, 0.7, 0.5), 7)
		inside.rotation_degrees = Vector3(0.0, 0.0, 22.0 * side)
	if species == "doe":
		return
	var light: Color = ANTLER_LIGHT[variant % 2]
	var crown := Build.pivot(_head, top + Vector3(0.0, 0.13, 0.0))
	if little:
		# Two glowing little knobs.
		for side: float in [-1.0, 1.0]:
			stick(crown, Vector3(0.06 * side, 0.0, 0.0), Vector3(0.09 * side, 0.13, 0.0), 0.024, 0.018, Mat.glow(light))
			Build.sphere(crown, 0.026, Mat.glow(light), Vector3(0.09 * side, 0.14, 0.0), Vector3.ONE, 7)
		halo(crown, light, Vector3(0.0, 0.1, 0.0), 0.9)
	else:
		antlers(crown, Mat.glow(light), 0.72)
		halo(crown, light, Vector3(0.0, 0.4, 0.0), 2.3)


func _crane() -> void:
	var white := Mat.pair(Pal.WHITE)
	var dark := Mat.pair(Pal.DARK)
	Build.sphere(_body, 0.19, white, Vector3(0.0, 0.78, 0.02), Vector3(0.8, 0.8, 1.5), 11)
	Build.sphere(_body, 0.12, dark, Vector3(0.0, 0.78, 0.3), Vector3(0.75, 0.75, 1.3), 8)
	for side: float in [-1.0, 1.0]:
		var leg := Build.pivot(_body, Vector3(0.06 * side, 0.68, 0.03))
		Build.cylinder(leg, 0.013, 0.013, 0.68, dark, Vector3(0.0, -0.34, 0.0), Vector3.ZERO, 5)
		Build.box(leg, Vector3(0.07, 0.015, 0.12), dark, Vector3(0.0, -0.67, -0.03))
		_legs.append(leg)
	_head = Build.pivot(_body, Vector3(0.0, 0.86, -0.22))
	var points: Array[Vector3] = [Vector3(0.0, -0.03, 0.03), Vector3(0.0, 0.16, -0.12), Vector3(0.0, 0.38, -0.08), Vector3(0.0, 0.55, -0.12)]
	for i in 3:
		stick(_head, points[i], points[i + 1], 0.052 - i * 0.008, 0.045 - i * 0.008, dark if i == 2 else white)
	Build.sphere(_head, 0.058, white, points[3] + Vector3(0.0, 0.015, -0.015), Vector3(0.9, 0.9, 1.15), 8)
	Build.sphere(_head, 0.032, Mat.pair(Pal.RED), points[3] + Vector3(0.0, 0.055, -0.01), Vector3(1.0, 0.6, 1.2), 7)
	stick(_head, points[3] + Vector3(0.0, 0.01, -0.06), points[3] + Vector3(0.0, -0.02, -0.25), 0.018, 0.004, Mat.pair(Pal.SAND))
	_eyes(_head, points[3] + Vector3(0.038, 0.02, -0.05), 0.01)


func _capybara() -> void:
	var fur := Mat.cel(Color("a87850"), Color("7c5438"))
	Build.sphere(_body, 0.23, fur, Vector3(0.0, 0.32, 0.05), Vector3(0.95, 0.95, 1.5), 12)
	for z: float in [-0.17, 0.25]:
		for side: float in [-1.0, 1.0]:
			_leg(Vector3(0.12 * side, 0.2, z), 0.2, 0.05, fur, Mat.pair(Pal.DARK))
	_head = Build.pivot(_body, Vector3(0.0, 0.48, -0.3))
	Build.sphere(_head, 0.15, fur, Vector3(0.0, 0.03, -0.05), Vector3(0.88, 0.9, 1.25), 11)
	Build.box(_head, Vector3(0.17, 0.15, 0.1), fur, Vector3(0.0, 0.0, -0.2))
	Build.box(_head, Vector3(0.12, 0.05, 0.02), Mat.pair(Pal.DARK), Vector3(0.0, 0.045, -0.253))
	for side: float in [-1.0, 1.0]:
		# Eyes closed, very happy.
		Build.box(_head, Vector3(0.012, 0.012, 0.055), Mat.glow(Pal.COFFEE), Vector3(0.125 * side, 0.08, -0.1))
		Build.sphere(_head, 0.034, fur, Vector3(0.08 * side, 0.165, 0.02), Vector3(0.8, 1.0, 0.6), 6)
	Build.sphere(_head, 0.06, Mat.pair(Pal.GINGER), Vector3(0.0, 0.215, -0.03), Vector3(1.0, 0.85, 1.0), 9)
	Build.sphere(_head, 0.016, Mat.pair(Pal.LEAF), Vector3(0.0, 0.27, -0.03), Vector3.ONE, 5)


## A ringed seal (norppa), lying on its tummy.
func _seal() -> void:
	var fur := Mat.cel(Color("9aa3ad"), Color("6c7580"))
	var pale := Mat.cel(Color("e4e6e0"), Color("bcc2c0"))
	Build.sphere(_body, 0.27, fur, Vector3(0.0, 0.23, 0.05), Vector3(1.0, 0.85, 1.6), 14)
	Build.sphere(_body, 0.25, pale, Vector3(0.0, 0.18, 0.0), Vector3(0.95, 0.75, 1.55), 12)
	Build.sphere(_body, 0.16, fur, Vector3(0.0, 0.16, 0.48), Vector3(0.9, 0.75, 1.4), 10)
	for k in 8:
		# The pale rings on its back.
		var side := 1.0 if k % 2 == 0 else -1.0
		var ring := Build.torus(_body, 0.028, 0.045, pale, Vector3((0.1 + 0.04 * (k % 3)) * side, 0.425 - 0.028 * (k % 3), -0.16 + k * 0.075), Vector3(0.0, 0.0, -28.0 * side))
		ring.scale = Vector3(1.0, 0.6, 1.0)
	for side: float in [-1.0, 1.0]:
		var fin := Build.pivot(_body, Vector3(0.23 * side, 0.14, -0.12))
		Build.sphere(fin, 0.09, fur, Vector3(0.08 * side, -0.05, 0.02), Vector3(1.3, 0.35, 0.8), 8)
		_legs.append(fin)
		Build.sphere(_body, 0.1, fur, Vector3(0.09 * side, 0.12, 0.72), Vector3(0.7, 0.3, 1.5), 8)
	_head = Build.pivot(_body, Vector3(0.0, 0.36, -0.36))
	Build.sphere(_head, 0.19, fur, Vector3(0.0, 0.07, -0.04), Vector3(1.0, 0.95, 1.0), 14)
	Build.sphere(_head, 0.11, pale, Vector3(0.0, 0.02, -0.16), Vector3(1.15, 0.75, 0.8), 10)
	Build.sphere(_head, 0.026, Mat.glow(Pal.COFFEE), Vector3(0.0, 0.055, -0.245), Vector3(1.3, 0.8, 0.8), 7)
	_eyes(_head, Vector3(0.085, 0.115, -0.195), 0.034)
	for side: float in [-1.0, 1.0]:
		for k in 2:
			Build.box(_head, Vector3(0.14, 0.006, 0.006), Mat.glow(Pal.COFFEE), Vector3(0.14 * side, 0.02 - k * 0.03, -0.22), Vector3(0.0, 14.0 * side, 6.0 * side * (1 - 2 * k)))


func _dolphin() -> void:
	var back := Mat.cel(Color("6fa0bd"), Color("4b7c9c"))
	var pale := Mat.pair(Pal.WHITE)
	Build.sphere(_body, 0.34, back, Vector3(0.0, 0.0, 0.0), Vector3(0.85, 0.9, 2.5), 14)
	Build.sphere(_body, 0.31, pale, Vector3(0.0, -0.07, -0.08), Vector3(0.82, 0.82, 2.3), 12)
	Build.sphere(_body, 0.25, back, Vector3(0.0, 0.05, -0.7), Vector3(0.9, 0.9, 1.0), 12)
	Build.cylinder(_body, 0.06, 0.11, 0.3, back, Vector3(0.0, -0.02, -1.0), Vector3(-90.0, 0.0, 0.0), 8)
	stick(_body, Vector3(0.0, 0.25, 0.05), Vector3(0.0, 0.62, 0.3), 0.15, 0.02, back).scale.x = 0.35
	stick(_body, Vector3(0.0, 0.0, 0.65), Vector3(0.0, 0.05, 1.15), 0.16, 0.06, back)
	_eyes(_body, Vector3(0.2, 0.07, -0.78), 0.032)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_body, 0.16, back, Vector3(0.18 * side, 0.06, 1.25), Vector3(1.3, 0.2, 0.7), 8)
		Build.sphere(_body, 0.15, back, Vector3(0.32 * side, -0.16, -0.3), Vector3(1.3, 0.22, 0.65), 8)
