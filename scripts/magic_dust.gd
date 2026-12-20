extends MultiMeshInstance3D
## The glittering trail behind the rocket out in space: hundreds of little
## stars that fly out with the flames, twinkle and go out. The magic stone
## makes it. rocket.gd calls fly() on every picture; friend.gd does the same for
## the other girl's rocket.
##
## Only the birth of a star is worked out here; the rest happens on the
## graphics card (shaders/sparkle.gdshader), so that it costs next to nothing.

const Build := preload("res://scripts/build.gd")
const Model := preload("res://scripts/rocket_model.gd")
const SPARKLE := preload("res://shaders/sparkle.gdshader")

## Gold most of all, then pink, mint, violet and the blue of the magic stone.
const COLORS := ["ffc93c", "fff2b8", "ffc93c", "ff7fb3", "66e0ff", "7fe8a4", "b487ff", "ff9fc4"]
## How many stars are made in a second at full speed, and how long they live at most.
const EVERY_SECOND := 260.0
const LONGEST := 3.2

var _time := 0.0
var _next := 0
var _owed := 0.0
var _was := Transform3D.IDENTITY
var _flew := false
var _ink: ShaderMaterial


func _ready() -> void:
	top_level = true
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = star_mesh()
	batch.instance_count = int(EVERY_SECOND * LONGEST * (0.5 if Controls.light else 1.0))
	for i in batch.instance_count:
		batch.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3(0.0, 0.01, -1000.0), Vector3.ZERO), Vector3.ZERO))
	multimesh = batch
	_ink = ShaderMaterial.new()
	_ink.shader = SPARKLE
	material_override = _ink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -3000.0, Vector3.ONE * 6000.0)


## A star with four points, 2 metres from tip to tip.
static func star_mesh() -> ArrayMesh:
	var points := PackedVector3Array([Vector3.ZERO])
	var corners := PackedInt32Array()
	for k in 8:
		var out := Vector2.from_angle(k * TAU / 8.0) * (1.0 if k % 2 == 0 else 0.38)
		points.append(Vector3(out.x, out.y, 0.0))
		corners.append_array([0, 1 + k, 1 + (k + 1) % 8])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## One step of the trail of a rocket that is at `at` now. `strength` says how
## much dust it leaves: 0 is none, 1 is at full speed far out in space.
func fly(delta: float, at: Transform3D, strength: float) -> void:
	_time += delta
	_ink.set_shader_parameter(&"now", _time)
	if strength <= 0.01:
		_flew = false
		return
	# A jump is not a flight: everything was moved, or it was put somewhere else.
	if not _flew or _was.origin.distance_to(at.origin) > 20.0:
		_was = at
		_flew = true
	var batch := multimesh
	_owed += EVERY_SECOND * strength * delta * float(batch.instance_count) / (EVERY_SECOND * LONGEST)
	var made := mini(int(_owed), 40)
	_owed = fposmod(_owed, 1.0)
	var speed := (at.origin - _was.origin) / maxf(delta, 0.001)
	for k in made:
		var part := (k + randf()) / made
		var here := Transform3D(at.basis, _was.origin.lerp(at.origin, part))
		# Some from the big engine, some from the pods, and some from the star on
		# its nose: those whirl back past the whole rocket.
		var which := randf()
		var a := (randi() % 3) * TAU / 3.0
		var from := Vector3(randf_range(-0.4, 0.4), -0.6, randf_range(-0.4, 0.4))
		var out := Vector3(randfn(0.0, 2.2), -randf_range(0.0, 4.0), randfn(0.0, 2.2))
		if which < 0.35:
			from = Vector3(sin(a) * Model.POD_OUT, -0.2, cos(a) * Model.POD_OUT)
		elif which < 0.6:
			a = _time * 7.0 + part * 0.4 + (PI if k % 2 == 0 else 0.0)
			from = Vector3(sin(a) * 0.5, 4.9, cos(a) * 0.5)
			out = Vector3(sin(a) * 3.4, 0.0, cos(a) * 3.4)
		# They keep some of the rocket's speed, so that they stay with it for a while.
		var away := at.basis.orthonormalized() * out + speed * randf_range(0.35, 0.8)
		var size := 0.13 + 0.3 * pow(randf(), 2.0)
		batch.set_instance_color(_next, Color(COLORS[randi() % COLORS.size()]).srgb_to_linear())
		batch.set_instance_transform(_next, Transform3D(Basis(away, Vector3(size, randf_range(1.5, LONGEST), _time - delta * (1.0 - part)),
				Vector3(randf_range(-2.0, 2.0), randf_range(0.05, 0.35), randf())), here * from - global_position))
		_next = (_next + 1) % batch.instance_count
	_was = at


## Everything has been moved by this much (space.gd), and the trail with it.
func shift(by: Vector3) -> void:
	global_position += by
	_was.origin += by
