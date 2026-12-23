extends "res://scripts/cat_works/work.gd"
## A kitten digs a hole in the sand: its nose down, its tail up, sand flying out behind it. Now and
## then it puts its nose into the hole, and looks up to see whether anybody saw that.
## [listed in cat_works/all.gd as "dig"]

const Particles := Color("eec37c")

var _sand: CPUParticles3D


static func make(_what: String) -> RefCounted:
	return new()


func _init() -> void:
	pose = "stretch"
	seats = []
	uses = [false, false, false, false]
	lengths = {"dig": 2.6, "sniff": 1.7, "look": 2.0}
	main = ["dig"]
	rounds = Vector2i(2, 4)
	breaks = ["sniff", "look"]
	still = "look"


func begin() -> void:
	_sand = CPUParticles3D.new()
	var grain := SphereMesh.new()
	grain.radius = 0.015
	grain.height = 0.026
	grain.radial_segments = 5
	grain.rings = 2
	grain.material = Mat.cel(Particles, Color("c5925c"))
	_sand.mesh = grain
	_sand.amount = 18
	_sand.lifetime = 0.55
	_sand.local_coords = true
	_sand.emitting = false
	_sand.direction = Vector3(0.0, 1.0, 1.15)
	_sand.spread = 16.0
	_sand.gravity = Vector3(0.0, -7.0, 0.0)
	_sand.initial_velocity_min = 1.3
	_sand.initial_velocity_max = 2.3
	_sand.scale_amount_min = 0.5
	_sand.position = Vector3(0.0, 0.03, -0.02)
	_sand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cat.add_child(_sand)


func leave() -> void:
	if is_instance_valid(_sand):
		_sand.queue_free()
	super()


func move(p: PackedFloat32Array) -> void:
	match act:
		"dig":
			var go_ := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(long - 0.3, long, t))
			var beat := t * 26.0
			p[K.HAND_LZ] += (0.045 + 0.055 * cos(beat)) * go_
			p[K.HAND_LY] += maxf(0.0, sin(beat)) * 0.045 * go_
			p[K.HAND_RZ] += (0.045 - 0.055 * cos(beat)) * go_
			p[K.HAND_RY] += maxf(0.0, -sin(beat)) * 0.045 * go_
			p[K.HIP_Y] += 0.006 * sin(beat) * go_
			p[K.HIP_ROLL] += 0.05 * sin(beat * 0.5) * go_
			p[K.NECK] -= 0.34 * go_
			p[K.HEAD] -= 0.42 * go_
			p[K.HEAD_YAW] += 0.10 * sin(beat * 0.5) * go_
			p[K.TAIL_YAW] += 0.5 * sin(t * 9.0)
			p[K.LID] = lerpf(p[K.LID], 0.75, 0.8)
			p[K.LID_LOW] = lerpf(p[K.LID_LOW], -0.75, 0.8)
		"sniff":
			var down := hump(0.1, long - 0.1, t)
			p[K.HEAD] -= 0.50 * down
			p[K.NECK] -= 0.35 * down
			p[K.HEAD_ROLL] += 0.12 * sin(t * 7.0) * down
			p[K.TAIL_YAW] += 0.35 * sin(t * 5.0)
		"look":
			var up_ := hump(0.0, long, t)
			p[K.NECK] += 0.42 * up_
			p[K.HEAD] += 0.18 * up_
			p[K.LID] = lerpf(p[K.LID], 1.0, up_)
			p[K.LID_LOW] = lerpf(p[K.LID_LOW], -1.0, up_)
			p[K.TAIL_YAW] += 0.25 * sin(t * 4.0)


func happen() -> void:
	if is_instance_valid(_sand):
		_sand.emitting = act == "dig" and t > 0.2 and t < long - 0.35 and cat.global_position.distance_to(cat.get_viewport().get_camera_3d().global_position) < 18.0
	if act == "dig" and at(0.4):
		sound("snow", -16.0, 1.5)
