extends Node3D
## Mushrooms as wide as a table (the model "table_mushroom"), low enough to hop on. They throw her up again like a soft
## trampoline, dip and swing back, and each has a note of its own: a ring of them can be played like an instrument.
##
##     var ring := SpringMushrooms.new()
##     world.add_part(ring, "MushroomRing")
##     ring.add(dir, 1.0, 0)      # where, how big, and which note: 0 is the lowest one of ten
##     ring.finish()              # when all are told
##
## When she has made every one of a ring sound, they answer: all of them play, one after another.

const Garden := preload("res://scripts/garden.gd")
const Mat := preload("res://scripts/mat.gd")
const BOUNCE := 0.72
## Five tones that sound well one after another in any order: C, D, E, G, A.
const TONES := [0, 2, 4, 7, 9]
const HIGH := 0.95     # the top of the model, and how wide its hat is
const WIDE := 0.76

## Set by add_part().
var world

var _all: Array[Dictionary] = []  # {place, size, note, body, swing}
var _on := -1
var _played := {}                 # which of them have sounded since she came
var _answers := false
var _middle := Vector3.ZERO
var _near: MultiMeshInstance3D
var _far: MultiMeshInstance3D
var _dust: CPUParticles3D


func add(dir: Vector3, size: float, note: int) -> void:
	var place := Transform3D(world.planet.upright_basis(dir, world.planet.plaza_dir).rotated(dir, _all.size() * 2.4), world.planet.ground_point(dir))
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.add_to_group("trampoline")
	body.set_meta("bounce", BOUNCE)
	body.transform = place
	var hat := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for ring: Vector2 in [Vector2(0.24, 0.945), Vector2(0.54, 0.86), Vector2(0.78, 0.66), Vector2(0.70, 0.60)]:
		for k in 12:
			points.append(Vector3(cos(k * TAU / 12.0) * ring.x, ring.y, sin(k * TAU / 12.0) * ring.x) * size)
	hull.points = points
	hat.shape = hull
	body.add_child(hat)
	add_child(body)
	var stalk := StaticBody3D.new()
	stalk.collision_mask = 0
	stalk.transform = place
	var post := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = 0.16 * size
	tube.height = 0.7 * size
	post.shape = tube
	post.position.y = 0.3 * size
	stalk.add_child(post)
	add_child(stalk)
	world.note_thing(dir, WIDE * size + 0.3)
	_all.append({"place": place, "size": size, "note": note, "swing": null, "body": body})
	_middle = (_middle * (_all.size() - 1) + place.origin) / _all.size()


## Draws them, when all are told: one draw for all of them together.
func finish() -> void:
	_near = _show("near", 0.0, 34.0)
	_far = _show("far", 34.0, 130.0)
	for i in _all.size():
		_pose(Vector3.ONE, i)


func _show(layer: String, from: float, to: float) -> MultiMeshInstance3D:
	var list := MultiMesh.new()
	list.transform_format = MultiMesh.TRANSFORM_3D
	list.use_colors = true  # (as in garden.gd)
	list.use_custom_data = true
	list.mesh = Garden.mesh("table_mushroom", {}, layer)
	list.instance_count = _all.size()
	for i in _all.size():
		list.set_instance_color(i, Color.WHITE)
		# (They sink a little where the camera would run into them, as flowers do: shaders/plant.gdshader.)
		list.set_instance_custom_data(i, Color(0.0, 0.0, 400.0, 0.0))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = list
	shown.material_override = Garden.paint(layer)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_begin = from
	shown.visibility_range_end = to
	add_child(shown)
	return shown


## How much one of them is pressed together or stretched just now.
func _pose(much: Vector3, i: int) -> void:
	var place: Transform3D = _all[i]["place"]
	place.basis = place.basis.scaled_local(much * float(_all[i]["size"]))
	_near.multimesh.set_instance_transform(i, place)
	_far.multimesh.set_instance_transform(i, place)


func _physics_process(_delta: float) -> void:
	var her: CharacterBody3D = world.get("player")
	if her == null or her.get("planet") != world.planet or her.global_position.distance_to(global_transform * _middle) > 14.0:
		_on = -1
		_played.clear()
		return
	var on := -1
	for i in _all.size():
		var at: Vector3 = (_all[i]["place"] as Transform3D).affine_inverse() * to_local(her.global_position)
		var size: float = _all[i]["size"]
		if Vector2(at.x, at.z).length() < WIDE * size + 0.1 and at.y > 0.6 * size and at.y < HIGH * size + 0.12:
			on = i
	if on >= 0 and on != _on and not _answers:
		_play(on)
		_played[on] = true
		if _played.size() == _all.size():
			_answer()
	_on = on


## When she has made every one of them sound, all of them answer: one after another, up and down again.
func _answer() -> void:
	_played.clear()
	_answers = true
	var turn := create_tween()
	turn.tween_interval(0.7)
	for k in _all.size() * 2 - 1:
		turn.tween_callback(_play.bind(_all.size() - 1 - absi(_all.size() - 1 - k), -9.0))
		turn.tween_interval(0.15)
	turn.tween_callback(func() -> void: _answers = false)


## It gives way under her and swings back, and sounds: a soft wooden tone, and pale dust flies up from it.
func _play(i: int, loud := -5.0) -> void:
	var one := _all[i]
	var note: int = one["note"]
	Sfx.paws("mushroom", loud, pow(2.0, (TONES[note % 5] + 12 * (note / 5)) / 12.0))
	if one["swing"] != null:
		(one["swing"] as Tween).kill()
	var swing := create_tween()
	one["swing"] = swing
	swing.tween_method(_pose.bind(i), Vector3.ONE, Vector3(1.10, 0.74, 1.10), 0.07).set_ease(Tween.EASE_OUT)
	swing.tween_method(_pose.bind(i), Vector3(1.10, 0.74, 1.10), Vector3(0.95, 1.10, 0.95), 0.12).set_trans(Tween.TRANS_SINE)
	swing.tween_method(_pose.bind(i), Vector3(0.95, 1.10, 0.95), Vector3.ONE, 0.75).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _dust == null:
		_dust = _make_dust()
	_dust.transform = (one["place"] as Transform3D).translated_local(Vector3.UP * HIGH * float(one["size"]))
	_dust.restart()


func _make_dust() -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	var grain := SphereMesh.new()
	grain.radius = 0.035
	grain.height = 0.07
	grain.radial_segments = 6
	grain.rings = 3
	dust.mesh = grain
	dust.material_override = Mat.glow(Color("ffe9a0"))
	dust.emitting = false
	dust.one_shot = true
	dust.amount = 12
	dust.lifetime = 1.3
	dust.explosiveness = 0.9
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 0.7
	dust.emission_ring_inner_radius = 0.4
	dust.emission_ring_height = 0.05
	dust.direction = Vector3.UP
	dust.spread = 40.0
	dust.gravity = Vector3.ZERO
	dust.damping_min = 0.8
	dust.damping_max = 1.4
	dust.initial_velocity_min = 0.7
	dust.initial_velocity_max = 1.5
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.6))
	fade.add_point(Vector2(0.25, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	dust.scale_amount_curve = fade
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	return dust
