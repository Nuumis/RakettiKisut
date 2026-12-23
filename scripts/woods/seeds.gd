extends CPUParticles3D
## Seeds of light that rise out of the moss of the magic forest and sail through the air, each under a small parasol like the
## seeds of a dandelion. One draw. It stands on the ground in the middle of where they are.

const Painted := preload("res://scripts/painted.gd")
const Mat := preload("res://scripts/mat.gd")

var wide := 11.0


func _ready() -> void:
	var seed_of_light := Painted.new()
	seed_of_light.put(Painted.ball(0.016, 6, 4), Vector3(0.0, -0.055, 0.0), [Color("fff3c4")])
	seed_of_light.put(Painted.tube([Vector3(0.0, -0.05, 0.0), Vector3(0.0, 0.03, 0.0)], 0.004, 4, 1), Vector3.ZERO, [Color("fff3c4")])
	for k in 7:
		var a := TAU * k / 7.0
		var out := Vector3(cos(a), 0.0, sin(a))
		seed_of_light.put(Painted.tube([Vector3(0.0, 0.03, 0.0), out * 0.03 + Vector3.UP * 0.052, out * 0.062 + Vector3.UP * 0.058], 0.0045, 4, 1), Vector3.ZERO, [Color("fff3c4")])
	var shown := seed_of_light.shown()
	mesh = shown.mesh
	shown.free()
	material_override = Mat.glow(Color("fff0b8"))
	amount = 46
	lifetime = 13.0
	preprocess = 13.0
	randomness = 0.6
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(wide, 0.3, wide)
	direction = Vector3(0.35, 1.0, 0.2)
	spread = 24.0
	gravity = Vector3.ZERO
	initial_velocity_min = 0.14
	initial_velocity_max = 0.34
	tangential_accel_min = -0.03
	tangential_accel_max = 0.03
	angle_min = -14.0
	angle_max = 14.0
	scale_amount_min = 0.8
	scale_amount_max = 1.5
	var grows := Curve.new()  # (they come and go by growing and shrinking)
	for p: Vector2 in [Vector2(0.0, 0.0), Vector2(0.12, 1.0), Vector2(0.85, 1.0), Vector2(1.0, 0.0)]:
		grows.add_point(p)
	scale_amount_curve = grows
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 40.0
