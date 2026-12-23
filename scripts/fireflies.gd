extends Node3D
## Fireflies in the dark: all of a world in one draw, moved by their shader (shaders/fireflies.gdshader).
##
##     var lights := world.add_part(Fireflies.new(), "Fireflies")
##     lights.swarm(dir, 9, 2.5)            # nine of them within two and a half metres of there
##     lights.finish()                      # when all are told
##
## When she stands still for a little while, those that are near come and fly round her. (Nobody tells her: she finds out.)

const SHADER := preload("res://shaders/fireflies.gdshader")
const Lit := preload("res://scripts/props/lit.gd")
## So long she must stand still, and so long they take to come and to go again (seconds).
const STILL := 1.4
const COME := 2.6

## Set by add_part().
var world

var _homes: Array = []  # [Vector3, how far it roams]
var _paint: ShaderMaterial
var _shown: MultiMeshInstance3D
var _still := 0.0
var _come := 0.0
var _at := Vector3.ZERO


## `many` fireflies within `wide` metres of `dir`, from knee to head height and up to `high` metres above the ground.
func swarm(dir: Vector3, many: int, wide: float, high := 1.7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(dir.snapped(Vector3.ONE * 0.001))
	var frame: Basis = world.planet.upright_basis(dir, world.planet.plaza_dir)
	for i in ceili(many * (0.7 if Controls.light else 1.0)):
		var there: Vector3 = world.planet.offset_dir(dir, frame.x, frame.z, Vector2.from_angle(rng.randf() * TAU) * wide * sqrt(rng.randf()))
		_homes.append([world.planet.ground_point(there) + there * rng.randf_range(0.45, high), rng.randf_range(0.5, 1.1)])


func finish() -> void:
	if _homes.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true  # (the browser's renderer mixes up the numbers of a list that has only the other)
	batch.use_custom_data = true
	batch.mesh = QuadMesh.new()
	batch.instance_count = _homes.size()
	for i in _homes.size():
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, _homes[i][0]))
		batch.set_instance_color(i, Color.WHITE)
		batch.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.28, 0.55), _homes[i][1], rng.randf_range(0.16, 0.26)))
	var wide: float = world.planet.ground_radius + 6.0
	batch.custom_aabb = AABB(-Vector3.ONE * wide, Vector3.ONE * wide * 2.0)
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	_shown = MultiMeshInstance3D.new()
	_shown.multimesh = batch
	_shown.material_override = _paint
	_shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shown)


func _process(delta: float) -> void:
	if _shown == null:
		return
	# In the light of the day they sleep, and cost nothing.
	var camera := get_viewport().get_camera_3d()
	_shown.visible = camera != null and (camera.global_position - world.global_position).normalized().dot(world.sun_dir) < 0.45
	if not _shown.visible:
		_tell_halos(Vector4.ZERO)
		return
	var her: Node3D = world.get("player")
	var here: bool = her != null and her.get("planet") == world.planet and her.is_visible_in_tree()
	var at: Vector3 = her.global_position if here else Vector3.ZERO
	_still = _still + delta if here and at.distance_to(_at) < 0.3 * delta + 0.002 else 0.0
	_at = at
	_come = move_toward(_come, 1.0 if _still > STILL else 0.0, delta / COME)
	_paint.set_shader_parameter(&"her", Vector4(at.x, at.y, at.z, _come))
	_tell_halos(Vector4(at.x, at.y, at.z, 1.0) if here else Vector4.ZERO)


var _told := Vector4.ZERO

## The glow round a lamp makes way where it would lie over her (shaders/halo.gdshader).
func _tell_halos(where: Vector4) -> void:
	if where != _told and Lit._glow != null:
		_told = where
		Lit._glow.set_shader_parameter(&"walker", where)
