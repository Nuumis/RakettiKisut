extends Node3D
## The five stumps ring like a marimba when somebody lands on them, each with a note of its own. Who hops over
## all five without touching the ground gets the whole chord.

const Plan := preload("res://scripts/playground/plan.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")

const NOTES := [1.0, 1.125, 1.25, 1.5, 1.6667]
const COLORS := [[Color("ec5a4a"), Color("b8393f")], [Color("f2a04c"), Color("c8743a")], [Color("f8d25a"), Color("d8a23c")], [Color("7cc48a"), Color("4c9670")], [Color("85bfe0"), Color("5a92bb")]]
const HIGH: Array[float] = [0.22, 0.36, 0.50, 0.36, 0.22]
const NEAR := 25.0            # metres squared

var world
var done := 0                 # how many times all five

var _tops: Array[Vector3] = []
var _on := -1
var _air := 0.0
var _row: Array[int] = []
var _wait := 0.0


## `places`: the stumps, in the world.
func set_places(places: Array[Vector3]) -> void:
	_tops = places


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var who: Node3D = world.player
	var at: Vector3 = who.global_position
	if at.distance_squared_to(_tops[2]) > NEAR:
		_wait = 0.4
		return
	if who.riding:
		return
	if not who.is_on_floor():
		_air += delta
		if _air > 0.08:
			_on = -1
		return
	var up: Vector3 = at.normalized()
	for k in _tops.size():
		var off: Vector3 = at - _tops[k]
		if absf(off.dot(up)) < 0.10 and (off - up * off.dot(up)).length() < 0.30:
			if k != _on:
				_land(k, up)
			_air = 0.0
			return
	_air = 0.0
	_on = -1
	_row.clear()


func _land(k: int, up: Vector3) -> void:
	_on = k
	if not _row.has(k):
		_row.append(k)
	Sfx.play("log", -5.0, NOTES[k])
	for i in 5:
		var out := up.cross(Vector3(0.31, 0.2, 0.93)).normalized().rotated(up, TAU * (i + randf() * 0.5) / 5.0)
		Puffs._fly(world.player, _tops[k] + out * 0.20 + up * 0.02, _tops[k] + out * randf_range(0.30, 0.42) + up * randf_range(0.25, 0.6), randf_range(0.022, 0.036), Mat.pair(COLORS[k]), 0.55)
	if _row.size() == _tops.size():
		_row.clear()
		done += 1
		_sing(up)


## All five at once, one after the other, and stars.
func _sing(up: Vector3) -> void:
	for k in NOTES.size() + 1:
		get_tree().create_timer(0.22 + 0.085 * k).timeout.connect(func() -> void: Sfx.play("log", -7.0, NOTES[k] if k < NOTES.size() else 2.0))
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		if is_inside_tree():
			Puffs.stars(world.player, world.player.global_position + up * 0.9, up))
