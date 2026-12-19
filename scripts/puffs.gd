extends RefCounted
## Little clouds of dust, streaks of wind and stars for her jumps and dashes.
## Everything made here floats away and is gone by itself.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

## No more than this many at a time, or a child who jumps without end would
## slow the game down.
const MOST := 70

static var _alive := 0


## One little cloud at `at` that drifts by `drift` while it fades.
static func one(near: Node3D, at: Vector3, drift: Vector3, size: float) -> void:
	_fly(near, at, at + drift, size, Mat.pair(Pal.WHITE), 0.4)


## A ring of clouds round `at`, spreading `wide` metres at right angles to `up`.
static func ring(near: Node3D, at: Vector3, up: Vector3, count: int, wide: float) -> void:
	var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var other := up.cross(side)
	var start := randf() * TAU
	for k in count:
		var a := start + k * TAU / count + randf_range(-0.2, 0.2)
		var out := side * cos(a) + other * sin(a)
		_fly(near, at + out * 0.12 + up * 0.05, at + out * wide + up * randf_range(0.08, 0.2), randf_range(0.05, 0.085), Mat.pair(Pal.WHITE), 0.36)


## Stars that fly up round her at the big third jump.
static func stars(near: Node3D, at: Vector3, up: Vector3) -> void:
	var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var other := up.cross(side)
	for k in 8:
		var a := k * TAU / 8.0
		var out := side * cos(a) + other * sin(a)
		_fly(near, at, at + out * 0.75 + up * randf_range(0.5, 1.1), 0.05, Mat.glow(Color("ffd86b") if k % 2 == 0 else Color("fff6cf")), 0.6)


## A streak of wind beside her, along the way she dashes.
static func streak(near: Node3D, at: Vector3, way: Vector3, up: Vector3) -> void:
	if _alive >= MOST or not near.is_inside_tree():
		return
	var side := way.cross(up).normalized()
	var line := MeshInstance3D.new()
	var start := at + side * randf_range(-0.35, 0.35)
	line.mesh = Build.cylinder_mesh(0.012, 0.012, 0.7, 5)
	line.material_override = Mat.glow(Color("fffbe2"))
	_add(near, line, Transform3D(Basis(side, way, side.cross(way)), start - way * 0.3), 0.26, start - way * 0.75, Vector3(0.1, 0.4, 0.1))


static func _fly(near: Node3D, from: Vector3, to: Vector3, size: float, mat: Material, seconds: float) -> void:
	if _alive >= MOST or not near.is_inside_tree():
		return
	var cloud := MeshInstance3D.new()
	cloud.mesh = Build.sphere_mesh(1.0, 8)
	cloud.material_override = mat
	_add(near, cloud, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), from), seconds, to, Vector3.ONE * 0.08)


static func _add(near: Node3D, shape: MeshInstance3D, at: Transform3D, seconds: float, to: Vector3, shrink: Vector3) -> void:
	_alive += 1
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	near.get_parent().add_child(shape)
	shape.global_transform = at
	shape.tree_exited.connect(func() -> void: _alive -= 1, CONNECT_ONE_SHOT)
	var fade := shape.create_tween()
	fade.tween_property(shape, "global_position", to, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	fade.parallel().tween_property(shape, "scale", shape.scale * shrink, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fade.tween_callback(shape.queue_free)
