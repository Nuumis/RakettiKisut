extends MeshInstance3D
## The fire of the wooden rocket: ribbons of cloth in three rings under the bell of its engine. The wind plays
## with them, and one can run through them. When somebody gives it gas at the ship's wheel they blow
## outward, and smoke rolls out over the ground on all sides.

const Cloth := preload("res://scripts/cloth.gd")
const Paint := preload("res://scripts/props/paint.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Pal := preload("res://scripts/pal.gd")

## How far from the middle, how high they are tied, how many, how long, how wide, which paint.
const RINGS := [[0.80, 1.27, 13, 0.60, 0.27, 0], [0.56, 1.36, 10, 0.86, 0.25, 1], [0.27, 1.46, 6, 1.12, 0.21, 2]]
const PAINTS := [Pal.RED, [Color("f08a3c"), Color("c9632f")], [Color("f9cf52"), Color("dd9e35")]]
## How wide a flame is on its way down.
const SHAPE := [[0.0, 0.62], [0.16, 0.98], [0.38, 1.0], [0.60, 0.70], [0.80, 0.34], [1.0, 0.0]]
const SMOKE := [Color("e2d5cb"), Color("b7a6ab")]

static var _cloud: ArrayMesh

var _paint: ShaderMaterial
var _blow := 0.0


func _ready() -> void:
	var sew := Cloth.Sewing.new()
	var number := 0
	for ring: Array in RINGS:
		for k in int(ring[2]):
			var a := TAU * (k + 0.37 * float(ring[5])) / float(ring[2])
			_flame(sew, Vector3(sin(a), 0.0, -cos(a)), ring, number)
			number += 1
	mesh = sew.done()
	var paints := PAINTS.duplicate()
	while paints.size() < 8:
		paints.append(Pal.WHITE)
	_paint = Paint.with(paints, Cloth.SHADER, {"slack": 0.0, "airy": 0.75}).duplicate()
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 0.5
	visibility_range_end = 60.0
	visibility_range_begin = 2.1  # (the camera may stand among them)
	set_process(false)


func _flame(sew: RefCounted, out: Vector3, ring: Array, number: int) -> void:
	var side := Vector3(-out.z, 0.0, out.x)
	var long := float(ring[3]) * (1.0 + 0.10 * sin(number * 2.4))
	var last := []
	for row: Array in SHAPE:
		var down := float(row[0]) * long
		var half := float(row[1]) * float(ring[4]) * 0.5
		var middle := out * (float(ring[0]) + 0.05 * sin(row[0] * 4.0)) + side * 0.045 * sin(float(row[0]) * 5.0 + number * 1.7) * float(row[0]) + Vector3(0.0, float(ring[1]) - down, 0.0)
		var now := []
		for s: float in ([-1.0, 1.0] if half > 0.0 else [0.0]):
			now.append(sew.point(middle + side * half * s, (out + side * 0.5 * s + Vector3(0.0, 0.25, 0.0)).normalized(), ring[5], Vector2(0.0, fmod(number * 0.382, 1.0)), Vector2(down, 0.0)))
		if last.size() == 2 and now.size() == 2:
			sew.piece4(last[0], last[1], now[1], now[0])
		elif last.size() == 2:
			sew.piece(last[0], last[1], now[0])
		last = now


## Gas!
func blow() -> void:
	_blow = 1.0
	set_process(true)
	for k in 12:
		var a := TAU * (k + randf() * 0.7) / 12.0
		var out := Vector3(sin(a), 0.0, -cos(a))
		_puff(out * 0.75 + Vector3(0.0, randf_range(0.18, 0.40), 0.0), out * randf_range(1.9, 3.0) + Vector3(0.0, randf_range(0.30, 0.85), 0.0), randf_range(0.24, 0.40), randf_range(0.0, 0.16), randf_range(0.9, 1.35))
	# Some of it climbs past the windows, where she sees it from the wheel. (None right before the camera.)
	var camera := get_viewport().get_camera_3d()
	var eye: Vector3 = to_local(camera.global_position) * Vector3(1.0, 0.0, 1.0) if camera != null else Vector3.ZERO
	for k in 9:
		var a := TAU * (k + randf() * 0.8) / 9.0
		var out := Vector3(sin(a), 0.0, -cos(a))
		if eye.length() < 6.0 and eye.distance_to(out * minf(eye.length(), 2.9)) < 1.5:
			continue
		_puff(out * 2.15 + Vector3(0.0, 2.6, 0.0), out * randf_range(2.3, 2.9) + Vector3(0.0, randf_range(5.0, 6.4), 0.0), randf_range(0.22, 0.38), randf_range(0.12, 0.45), randf_range(1.3, 2.0))


func _process(delta: float) -> void:
	_blow = move_toward(_blow, 0.0, delta * 0.85)
	var much := sin(minf(1.0, (1.0 - _blow) * 7.0) * PI * 0.5) * smoothstep(0.0, 0.7, _blow)
	scale = Vector3(1.0 + 0.42 * much, 1.0 + 0.10 * much, 1.0 + 0.42 * much)
	_paint.set_shader_parameter(&"wind", 1.0 + 1.5 * much)
	if _blow <= 0.0:
		set_process(false)


## A cloud that goes from one place to another, grows on its way and is gone.
func _puff(from: Vector3, to: Vector3, big: float, later: float, seconds: float) -> void:
	if _cloud == null:
		var sew := SurfaceTool.new()
		for lump: Array in [[Vector3.ZERO, 0.80], [Vector3(0.62, -0.12, 0.10), 0.58], [Vector3(-0.55, -0.16, 0.22), 0.60], [Vector3(0.05, 0.42, -0.30), 0.55], [Vector3(-0.10, -0.05, -0.62), 0.52], [Vector3(0.22, 0.10, 0.60), 0.50]]:
			sew.append_from(Build.sphere_mesh(1.0, 8), 0, Transform3D(Basis.from_scale(Vector3.ONE * float(lump[1])), lump[0]))
		_cloud = sew.commit()
	var cloud := MeshInstance3D.new()
	cloud.mesh = _cloud
	cloud.material_override = Mat.pair(SMOKE)
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_sibling(cloud)
	cloud.position = position + from
	cloud.rotation = Vector3(0.0, randf() * TAU, 0.0)
	cloud.scale = Vector3.ONE * 0.02
	var move := cloud.create_tween()
	move.tween_interval(later)
	move.tween_property(cloud, "position", position + to, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	move.parallel().tween_property(cloud, "rotation:y", cloud.rotation.y + randf_range(-1.0, 1.0), seconds)
	move.parallel().tween_property(cloud, "scale", Vector3(1.10, 0.95, 1.10) * big, seconds * 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	move.parallel().tween_property(cloud, "scale", Vector3.ONE * 0.02, seconds * 0.62).set_delay(seconds * 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	move.tween_callback(cloud.queue_free)
