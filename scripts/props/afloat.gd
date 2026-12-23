extends Node3D
## What lies on the water moves with it: a boat rolls at its mooring, a buoy nods, a toy boat hops. It dips when she
## steps in and when she gets up, and a rope can hold its bow. Props.afloat() makes one.
##
## It stands still while she is far away, and costs one draw more than on land only if it has a rope.

const Paint := preload("res://scripts/props/paint.gd")
const Rest := preload("res://scripts/props/rest.gd")

const NEAR := 40.0
## How deep each lies in the water, how far it rolls and nods (radians), how far it goes up and down (metres), and the
## seconds of one roll.
const WAYS := {
	"rowing_boat": [0.075, 0.034, 0.012, 0.011, 3.3],
	"canoe": [0.05, 0.045, 0.010, 0.010, 2.7],
	"buoy": [0.0, 0.11, 0.10, 0.030, 2.9],
	"toy_boat": [0.0, 0.13, 0.09, 0.012, 1.7],
	"ball": [0.05, 0.16, 0.16, 0.014, 2.1],
	"beach_ball": [0.06, 0.16, 0.16, 0.016, 2.3],
}
const USUAL := [0.02, 0.06, 0.05, 0.014, 2.5]
## How high the ends of the rope are in its model, and how far it hangs there.
const KNOT := 0.114

## The thing itself: it moves, this node stands still.
var thing: Node3D
var planet: Node3D

var _still := Transform3D.IDENTITY
var _way: Array = USUAL
var _time := randf() * 60.0
var _wait := 0.0
var _near := true
var _roll := 0.0
var _rolling := 0.0
var _sink := 0.0
var _sinking := 0.0
var _load := 0
var _bow := Vector3.ZERO
var _post := Vector3.INF
var _rope: MeshInstance3D


## Lays `what` on the water of `world` at `dir`, its front toward `toward`. `tie`: a point in the world.
func lay(world: Node3D, node: Node3D, what: String, dir: Vector3, toward: Vector3, tie := Vector3.INF) -> void:
	planet = world.planet
	thing = node
	_way = WAYS.get(what.get_slice(":", 0), USUAL)
	process_physics_priority = -20  # (before the seat in it)
	_still = Transform3D(planet.upright_basis(dir, toward), dir * (float(planet.water_level) - float(_way[0])))
	add_child(thing)
	thing.transform = _still
	# What she bumps into stands still: the water moves a boat less than the width of a plank.
	var hull: Array[RID] = []
	for child in thing.get_children():
		if child is StaticBody3D:
			child.reparent(self, false)
			child.transform = _still
			hull.append(child.get_rid())
	for child in thing.get_children():
		if child is Rest:
			child.planet = planet
			child.hull = hull
			child.sat.connect(_boarded.bind(child, 1))
			child.rose.connect(_boarded.bind(child, -1))
	if thing.has_meta("bow") and tie != Vector3.INF:
		_bow = thing.get_meta("bow")
		_post = tie
		_rope = MeshInstance3D.new()
		_rope.name = "Rope"
		_rope.mesh = preload("res://scripts/clay.gd").mesh("prop_jetty_rope")
		_rope.material_override = Paint.of("prop_jetty_rope")
		_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rope.visibility_range_end = 45.0
		_rope.set_meta("keep", true)
		add_child(_rope)
	_float()


## Something heavy lands on it: it dips to that side (`way` in the world) and swings back.
func dip(way := Vector3.ZERO, much := 1.0) -> void:
	_rolling += signf((_still.basis.inverse() * way).x + 0.001) * -0.42 * much
	_sinking -= 0.17 * much


func _boarded(seat: int, rest: Node3D, more: int) -> void:
	_load += more
	var who: Node3D = rest._who
	var way := Vector3.ZERO if who == null else who.global_position - rest.to_global(rest.seats[seat][0])
	dip(way, 1.0 if more > 0 else 0.7)
	planet.splash(rest.to_global(rest.seats[seat][0]))
	Sfx.play("plop", -20.0, randf_range(0.62, 0.74))


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.7
		var camera := get_viewport().get_camera_3d()
		_near = camera != null and camera.global_position.distance_squared_to(global_transform * _still.origin) < NEAR * NEAR
	if not _near:
		return
	_time += delta
	# Springs in the water: it rolls out in three swings.
	_rolling += (-_roll * 24.0 - _rolling * 2.1) * delta
	_roll += _rolling * delta
	_sinking += ((-0.014 * _load - _sink) * 46.0 - _sinking * 3.4) * delta
	_sink += _sinking * delta
	_float()


func _float() -> void:
	var t: float = _time / float(_way[4]) * TAU
	var up: float = float(_way[3]) * sin(t * 0.83 + 2.0) + _sink + float(planet.swell(_still.basis.y))
	thing.transform = _still * Transform3D(Basis.from_euler(Vector3(float(_way[2]) * sin(t * 0.73 + 1.0), 0.045 * sin(t * 0.21), float(_way[1]) * sin(t) + _roll)),
			Vector3(0.035 * sin(t * 0.31 + 2.0), up, 0.05 * sin(t * 0.24)))
	if _rope != null:
		var up_there := _still.basis.y
		var line := thing.transform * _bow - _post
		var hang := clampf(line.length() * 0.75, 0.5, 2.2)
		_rope.transform = Transform3D(Basis(line, up_there * hang, line.cross(up_there).normalized()), _post - up_there * KNOT * hang)
