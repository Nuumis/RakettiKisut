extends Node3D
## A bell on top of a giant cat tree (climb_planet.gd). She rings it by touching
## it; climb_quest.gd is told. A bell that has been rung shines.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

const REACH := 1.45

var rung := false:
	set(value):
		rung = value
		if _gold != null:
			_gold.visible = value
			_grey.visible = not value
## How large it is.
var big := 1.0

var _swing: Node3D
var _gold: Node3D
var _grey: Node3D
var _time := 0.0
var _force := 0.0


func _ready() -> void:
	_swing = Build.pivot(self)
	_swing.scale = Vector3.ONE * big
	_gold = _bell([Color("ffd75a"), Color("d8982c")], true)
	_grey = _bell([Color("c9c3d6"), Color("958dac")], false)
	rung = rung


func _bell(paint: Array, bow: bool) -> Node3D:
	var b := Build.pivot(_swing)
	var metal := Mat.pair(paint)
	Build.lathe(b, [Vector3(0.0, 0.0, 0.0), Vector3(0.16, -0.02, 0.0), Vector3(0.26, -0.14, 0.0), Vector3(0.31, -0.42, 0.0), Vector3(0.42, -0.62, 0.0), Vector3(0.46, -0.7, 0.0), Vector3(0.36, -0.7, 0.0), Vector3(0.0, -0.5, 0.0)], metal, Vector3.ZERO, Vector3.ZERO, 22)
	Build.torus(b, 0.05, 0.1, metal, Vector3(0.0, 0.05, 0.0), Vector3(90.0, 0.0, 0.0))
	Build.sphere(b, 0.12, Mat.pair(Pal.WOOD), Vector3(0.0, -0.74, 0.0), Vector3.ONE, 10)
	if bow:
		for side: float in [-1.0, 1.0]:
			Build.sphere(b, 0.14, Mat.pair(Pal.RED), Vector3(0.15 * side, 0.02, -0.14), Vector3(1.2, 0.8, 0.5), 10)
	Build.bake(b)
	return b


func touches(girl: Vector3, up: Vector3) -> bool:
	return (global_position - up * 0.45).distance_to(girl + up * 0.6) < REACH


func ring() -> void:
	_force = 1.0
	_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	_force = move_toward(_force, 0.0, delta * 0.3)
	_swing.rotation.z = sin(_time * 7.5) * _force * 0.75
