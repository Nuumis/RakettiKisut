extends Node3D
## A campfire for cooking fish. Stand it on the ground and it looks after
## itself: with a raw fish in her bag she presses E, the fish sizzles on a
## stick for a moment, and it becomes a cooked fish.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")

## How long a fish takes to cook, in seconds.
const COOK_SECONDS := 2.5
const FLAME_COLORS := [Color("f08a3c"), Color("f0c75e"), Color("fff3c4")]

## Set to true (before adding it to the world) for a fire on the night side:
## it then also lights the ground around it. By day that would only wash the
## ground out, so day fires leave it off.
var gives_light := false
## Set to true for the fire in her fireplace: no ring of stones and no logs to sit by.
var in_fireplace := false

var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _spit: Node3D
var _cooking := 0.0
var _cooking_what := ""
var _time := 0.0


func _ready() -> void:
	add_to_group("interactable")
	_build()


## Close enough when she is within about two metres of the fire.
func reach_distance(from: Vector3) -> float:
	return maxf(0.0, from.distance_to(global_position) - 0.4) + 0.4


func prompt() -> String:
	if _cooking > 0.0:
		return "Paistuu…"
	var raw := Game.first_cookable()
	if raw != "":
		return "[E]  Paista: " + String(Game.Items.ITEMS[raw]["name"]).to_lower()
	return "%s. Täällä voi paistaa kalaa ja sieniä." % ("Takka" if in_fireplace else "Nuotio")


func interact(_player: Node) -> void:
	if _cooking > 0.0 or Game.first_cookable() == "":
		return
	_cooking = COOK_SECONDS
	_cooking_what = Game.first_cookable()
	_spit.visible = true
	Sfx.play("sizzle")


func _process(delta: float) -> void:
	_time += delta
	# The flames flicker: each one stretches and leans a little, out of step with the others.
	for i in _flames.size():
		var flame := _flames[i]
		var beat := _time * (7.0 + i * 2.3) + i * 1.9
		flame.scale = Vector3(1.0 + 0.08 * sin(beat * 1.3), 1.0 + 0.22 * sin(beat), 1.0 + 0.08 * cos(beat * 1.1))
		flame.rotation.z = 0.08 * sin(beat * 0.7)
	if _light != null:
		_light.light_energy = 2.2 + 0.35 * sin(_time * 9.0) + 0.2 * sin(_time * 23.0)

	if _cooking > 0.0:
		_cooking -= delta
		_spit.rotation.y += delta * 2.5
		if _cooking <= 0.0:
			_spit.visible = false
			if Game.cook(_cooking_what):
				Sfx.play("buy")
				Game.toast.emit(Game.cooked_message(_cooking_what))


func _build() -> void:
	var stone := Mat.pair(Pal.ROCK)
	var wood := Mat.pair(Pal.WOOD)
	var dark := Mat.pair(Pal.DARK)

	# A ring of stones.
	for i in 0 if in_fireplace else 9:
		var a := i * TAU / 9.0
		Build.sphere(self, 0.15, stone, Vector3(cos(a) * 0.55, 0.05, sin(a) * 0.55),
				Vector3(1.2, 0.7, 1.0), 7).rotation.y = a
	# Three logs leaning together, and dark ash under them.
	Build.cylinder(self, 0.5, 0.5, 0.03, dark, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, 10)
	for i in 3:
		var log_joint := Build.pivot(self, Vector3.ZERO, Vector3(0.0, i * 120.0, 0.0))
		Build.cylinder(log_joint, 0.06, 0.07, 0.7, wood, Vector3(0.0, 0.14, 0.2), Vector3(62.0, 0.0, 0.0), 7)

	# Flames: three cones inside one another, from orange outside to pale inside.
	for i in 3:
		var size := 1.0 - i * 0.28
		var flame := Build.cylinder(self, 0.0, 0.24 * size, 0.75 * size, Mat.glow(FLAME_COLORS[i]),
				Vector3(0.0, 0.1 + 0.375 * size, 0.0), Vector3.ZERO, 7)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(flame)

	if gives_light:
		_light = OmniLight3D.new()
		_light.position = Vector3(0.0, 0.8, 0.0)
		_light.omni_range = 7.5
		_light.light_color = Color(1.0, 0.78, 0.5)
		_light.shadow_enabled = false
		add_child(_light)

	# The fish on its stick, shown only while one is cooking.
	_spit = Build.pivot(self, Vector3(0.0, 0.95, 0.0))
	Build.cylinder(_spit, 0.015, 0.015, 1.1, dark, Vector3.ZERO, Vector3(0.0, 0.0, 90.0), 5)
	var fish := Decor.fish()
	fish.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	_spit.add_child(fish)
	_spit.visible = false

	# Two logs to sit by.
	if in_fireplace:
		return
	for side in [-1.0, 1.0]:
		Build.cylinder(self, 0.16, 0.16, 1.1, wood, Vector3(1.25 * side, 0.14, 0.35), Vector3(90.0, 25.0 * side, 0.0), 8)
	Decor.solid_cylinder(self, 0.5, 0.6)
