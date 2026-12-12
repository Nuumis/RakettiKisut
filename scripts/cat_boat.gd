extends Node3D
## A cat out at sea in a boat of its own. Most of them lie and rock on the
## waves, fishing; some sail slowly round the island with the line trailing
## behind. Now and then a fish bites, and flies into the boat. □ says hello:
## the first time the cat gives her a fish.
##
## water_planet.gd makes these and sets `world` and where the boat belongs.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Planet := preload("res://scripts/planet.gd")
const Boat := preload("res://scripts/boat.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")

const SIZE := 0.85
## A fishing boat drifts in a ring this wide; a sailing one goes this fast, in metres per second.
const DRIFT := 2.0
const DRIFT_SPEED := 0.22
const SAIL_SPEED := 1.3
const COATS := [
	{"fur": Pal.GINGER, "belly": Pal.CREAM}, {"fur": Pal.GREY, "belly": Pal.WHITE}, {"fur": Pal.DARK, "belly": Pal.CREAM},
	{"fur": Pal.WHITE, "belly": Pal.WHITE, "ears": Pal.GINGER}, {"fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Pal.DARK},
	{"fur": Pal.PLUM, "belly": Pal.CREAM}, {"fur": Pal.GINGER, "belly": Pal.WHITE, "tail_tip": Pal.WHITE},
	{"fur": Pal.DENIM, "belly": Pal.WHITE},
]
const PAINTS := [Pal.YELLOW, Pal.LEAF, Pal.RED, Pal.ROSE, Pal.CREAM, Pal.DENIM, Pal.PLUM, Pal.GRASS]
const HELLOS := ["Miau! Kala syö hyvin.", "Ahoi!", "Shh... kalat kuulevat.", "Kaunis päivä merellä!", "Mrrau! Moikka!",
		"Oletko nähnyt lohta?"]
const CATCHES := ["Kala!", "Sain sen!", "Nam!", "Jee, silakka!"]

var world
var number := 0
## Where a fishing boat stays, and where on its way round a sailing boat begins
## (its bearing from the island in radians, and its distance in metres).
var anchor := Vector3.UP
var bearing := 0.0
var away := 30.0
var sails := false

## Where the boat is now.
var dir := Vector3.UP
var cat: WalkingCat

var _body: Node3D
var _float: Node3D
var _line: MeshInstance3D
var _tip: Node3D
var _fish: Node3D
var _time := 0.0
var _until_bite := 8.0
var _hop := -1.0  # how far the caught fish has flown, 0 to 1 (below 0: no fish)
var _gave := false


func _ready() -> void:
	add_to_group("interactable")
	_time = number * 3.7
	_until_bite = 4.0 + number * 2.3
	_build()
	_go(0.0)


func reach_distance(from: Vector3) -> float:
	var near := from.distance_to(global_position) - 2.0
	# Saying hello comes before fishing from the boat (which counts as 1.2 m).
	return minf(near, 1.0) if near < 2.4 else INF


func prompt() -> String:
	return "[E]  Moikkaa kissaa"


func interact(_who: Node) -> void:
	Sfx.play("meow", 0.0, randf_range(0.9, 1.2))
	cat.wiggle()
	if not _gave:
		_gave = true
		cat.say("Ota silakka!", 2.6)
		Game.note_catch("herring")
		Game.add("herring")
		Game.toast.emit("Sait kissalta silakan!")
		return
	cat.say(HELLOS.pick_random(), 2.6)


func _physics_process(delta: float) -> void:
	_time += delta
	_go(delta)


func _process(delta: float) -> void:
	var girl: Vector3 = world.player.global_position
	cat.watching = girl.distance_to(global_position) < 14.0
	cat.watch_point = girl + dir * 0.8
	_fish_on(delta)


## Moves the boat along its little ring or round the island.
func _go(delta: float) -> void:
	var ahead: Vector3
	if sails:
		# Slower when she is close, so that she can catch up and say hello.
		var pace := SAIL_SPEED
		if world.player.global_position.distance_to(global_position) < 7.0:
			pace = 0.35
		bearing += pace / (Planet.RADIUS * sin(away / Planet.RADIUS)) * delta
		dir = world.village(Vector2.from_angle(bearing) * away)
		ahead = world.village(Vector2.from_angle(bearing + 0.05) * away)
	else:
		var turn := _time * DRIFT_SPEED / DRIFT
		var planet: Planet = world.planet
		var east := anchor.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var south := anchor.cross(east).normalized()
		dir = planet.offset_dir(anchor, east, south, Vector2.from_angle(turn) * DRIFT)
		ahead = planet.offset_dir(anchor, east, south, Vector2.from_angle(turn + 0.2) * DRIFT)
	var way := (ahead - dir * ahead.dot(dir)).normalized()
	var bob: float = sin(_time * 1.4) * 0.05 + world.planet.swell(dir)
	transform = Transform3D(Basis.looking_at(way, dir), dir * (Planet.WATER_LEVEL + bob))
	_body.rotation = Vector3(sin(_time * 1.1) * 0.03, 0.0, sin(_time * 0.9) * 0.05)


## The float bobs; when a fish bites it dips, and then the fish jumps into the boat.
func _fish_on(delta: float) -> void:
	_until_bite -= delta
	var dip := 0.0
	if _until_bite < 0.0 and _hop < 0.0:
		dip = 0.12 + 0.04 * sin(_time * 30.0)
		if _until_bite < -1.2:
			_hop = 0.0
			_fish.visible = true
			if world.player.global_position.distance_to(global_position) < 25.0 and not world.fishing.is_active():
				world.planet.splash(_float.global_position)
				Sfx.play("splash", -14.0)
	_float.position.y = sin(_time * 2.3) * 0.03 - dip
	if _hop >= 0.0:
		_hop += delta / 0.9
		var k := minf(_hop, 1.0)
		_fish.position = _float.position.lerp(Vector3(0.0, 0.35, 0.25), k) + Vector3.UP * sin(k * PI) * 1.3
		_fish.rotation = Vector3(_hop * 9.0, 0.0, 0.0)
		if _hop >= 1.0:
			_hop = -1.0
			_fish.visible = false
			_until_bite = randf_range(9.0, 20.0)
			cat.say(CATCHES.pick_random(), 1.8)
			cat.wiggle()
	# The line, from the tip of the rod to the float.
	var tip := to_local(_tip.global_position)
	var along := _float.position - tip
	var turned := Basis(Quaternion(Vector3.UP, along.normalized()))
	_line.transform = Transform3D(turned * Basis.from_scale(Vector3(1.0, along.length(), 1.0)), tip + along * 0.5)


func _build() -> void:
	_body = Build.pivot(self)
	Boat.hull(_body, PAINTS[number % PAINTS.size()], SIZE)
	if sails:
		Build.cylinder(_body, 0.035, 0.045, 2.9, Mat.pair(Pal.WOOD), Vector3(0.0, 1.5, -0.5), Vector3.ZERO, 8)
		var cloth := Build.pivot(_body, Vector3(0.0, 0.35, -0.5), Vector3(0.0, 16.0, 0.0))
		cloth.scale = Vector3.ONE * 0.9
		Boat.sail(cloth, [Pal.WHITE, PAINTS[(number + 2) % PAINTS.size()]])
	cat = WalkingCat.new()
	var coat: Dictionary = COATS[number % COATS.size()]
	for part in coat:
		cat.set(part, coat[part])
	cat.sitting = true
	cat.scale = Vector3.ONE * 1.5
	# Sitting sideways on the bench, toward the float.
	cat.position = Vector3(0.0, 0.27, 0.42)
	cat.rotation_degrees.y = -55.0
	_body.add_child(cat)
	Decor.solid_box(self, Vector3(1.0, 0.5, 2.3), Vector3(0.0, 0.0, 0.0))

	var rod := Build.pivot(_body, Vector3(0.28, 0.45, 0.2), Vector3(-38.0, -55.0, 0.0))
	Build.cylinder(rod, 0.012, 0.03, 1.5, Mat.pair(Pal.DARK), Vector3(0.0, 0.6, 0.0), Vector3.ZERO, 5)
	Build.cylinder(rod, 0.05, 0.05, 0.05, Mat.pair(Pal.RED), Vector3(0.0, 0.12, 0.04), Vector3(90.0, 0.0, 0.0), 8)
	_tip = Build.pivot(rod, Vector3(0.0, 1.35, 0.0))
	_float = Build.pivot(self, Vector3(1.9, 0.0, -0.95))
	Build.sphere(_float, 0.1, Mat.pair(Pal.RED), Vector3(0.0, 0.04, 0.0), Vector3.ONE, 8)
	Build.sphere(_float, 0.09, Mat.pair(Pal.WHITE), Vector3(0.0, -0.03, 0.0), Vector3.ONE, 8)
	_line = Build.cylinder(self, 0.008, 0.008, 1.0, Mat.glow(Pal.WHITE[0]), Vector3.ZERO, Vector3.ZERO, 4)
	_fish = Decor.fish("herring")
	_fish.visible = false
	add_child(_fish)
	# A bucket for the catch.
	Build.cylinder(_body, 0.16, 0.12, 0.25, Mat.pair(Pal.GREY), Vector3(-0.22, 0.2, -0.45), Vector3.ZERO, 10)
	Build.no_shadows(self)
