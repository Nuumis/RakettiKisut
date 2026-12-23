extends MultiMeshInstance3D
## Little notes, hearts or bubbles that rise from something, sway and grow small again. One draw for
## all of them, and none when nothing rises.
##
##     _notes = Rising.of("note"); add_child(_notes)
##     _notes.fling(Vector3(0, 1, 0))

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/home/paint.gd")
const MOST := 14

static var _meshes := {}

## For how many seconds one rises, how fast, and how far it sways.
var lasts := 2.1
var climbs := 0.30
var sways := 0.07

var _all: Array[Dictionary] = []


static func of(what: String) -> Node3D:
	if not _meshes.has(what):
		var p := Paint.new()
		match what:
			"note":
				p.add(Paint.ball(0.026, 9, 6), Transform3D(Basis(Vector3.BACK, 0.4) * Basis.from_scale(Vector3(1.25, 0.9, 0.7)), Vector3.ZERO), Pal.DARK)
				p.add(Paint.bar([Vector3(0.027, 0.0, 0.0), Vector3(0.027, 0.115, 0.0)], 0.009, 0.009, Vector3.BACK, 0.002), Transform3D.IDENTITY, Pal.DARK)
				p.add(Paint.bar([Vector3(0.027, 0.113, 0.0), Vector3(0.052, 0.085, 0.0), Vector3(0.058, 0.055, 0.0)], [0.020, 0.018, 0.006], 0.008, Vector3.BACK, 0.002), Transform3D.IDENTITY, Pal.DARK)
			"heart":
				p.add(Paint.plate(Paint.heart(0.085), 0.026, 0.009), Transform3D.IDENTITY, Pal.ROSE)
			"star":
				p.add(Paint.plate(Paint.star(5, 0.046, 0.021), 0.018, 0.006), Transform3D.IDENTITY, [Color("ffe9a0")])
			"flake":
				p.add(Paint.ball(0.010, 6, 4), Transform3D(Basis.from_scale(Vector3(1.0, 0.4, 1.0)), Vector3.ZERO), Pal.GINGER)
		_meshes[what] = p.mesh()
	var it: MultiMeshInstance3D = (load("res://scripts/home/goods/rising.gd") as GDScript).new()
	it.multimesh = MultiMesh.new()
	it.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	it.multimesh.mesh = _meshes[what]
	it.multimesh.instance_count = MOST
	it.multimesh.visible_instance_count = 0
	it.material_override = Paint.coat()
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.custom_aabb = AABB(Vector3(-1.5, -1.0, -1.5), Vector3(3.0, 3.5, 3.0))
	return it


func _ready() -> void:
	set_process(false)


## One more, from `at` in this node's frame.
func fling(at: Vector3, big := 1.0) -> void:
	if _all.size() >= MOST:
		_all.pop_front()
	_all.append({"at": at, "age": 0.0, "big": big * randf_range(0.85, 1.15), "phase": randf() * TAU, "turn": randf_range(-0.7, 0.7), "way": randf_range(-0.10, 0.10)})
	set_process(true)


func _process(delta: float) -> void:
	for one: Dictionary in _all:
		one["age"] += delta
	_all = _all.filter(func(one: Dictionary) -> bool: return one["age"] < lasts)
	multimesh.visible_instance_count = _all.size()
	var eye := get_viewport().get_camera_3d()
	var face := Basis() if eye == null else global_basis.inverse() * eye.global_basis.orthonormalized()
	for k in _all.size():
		var one := _all[k]
		var t: float = one["age"] / lasts
		var size: float = one["big"] * smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.72, 1.0, t))
		var at: Vector3 = one["at"] + face.x * (sin(one["phase"] + t * 7.0) * sways + one["way"] * t * 3.0) + Vector3.UP * climbs * lasts * (1.0 - (1.0 - t) * (1.0 - t)) * 0.75
		multimesh.set_instance_transform(k, Transform3D(face * Basis(Vector3.BACK, one["turn"] * 0.5 + sin(one["phase"] + t * 5.0) * 0.18) * Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), at))
	if _all.is_empty():
		set_process(false)
