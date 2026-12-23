extends MultiMeshInstance3D
## The clouds that a train leaves behind it. Each one pops out of the chimney, swells up,
## stays behind as the train goes on, and shrinks away to nothing. However many there are,
## they are drawn in one go, and when there are none this does nothing at all.
##
## It belongs to the train (train.gd), not to the engine, so that the clouds stay where they are.

const Clay := preload("res://scripts/clay.gd")
const MOST := 30

## "rail_puff", or "rail_heart" for the one that comes when she has pulled the cord herself.
var model := "rail_puff"
var colors := {}

var _at := PackedVector3Array()
var _way := PackedVector3Array()
var _turn: Array[Basis] = []
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = Clay.mesh(model)
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = Clay.paint(model, colors)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -90.0, Vector3.ONE * 180.0)
	visible = false
	set_process(false)


## One cloud at `at` (from the middle of the planet) that sets off with the speed `way`.
## `size` is how wide it grows, in metres. `facing` is for shapes that have a front.
func puff(at: Vector3, way: Vector3, size: float, seconds: float, facing := Basis()) -> void:
	if _at.size() >= MOST:
		return
	_at.append(at)
	_way.append(way)
	_turn.append(facing if facing != Basis() else Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0.0)))
	_age.append(0.0)
	_life.append(seconds)
	_size.append(size)
	visible = true
	set_process(true)


## All of them are gone at once (the train has been put somewhere else).
func clear() -> void:
	for list in [_at, _way, _turn, _age, _life, _size]:
		list.clear()


func _process(delta: float) -> void:
	var i := 0
	while i < _at.size():
		_age[i] += delta
		var part := _age[i] / _life[i]
		if part >= 1.0:
			for list in [_at, _way, _turn, _age, _life, _size]:
				list.remove_at(i)
			continue
		_at[i] += _way[i] * delta
		_way[i] *= exp(-1.5 * delta)
		# Out it pops, a little too big at first, grows on slowly, and is gone.
		var pop := 1.0 - pow(1.0 - minf(part / 0.22, 1.0), 3.0)
		var bounce := 0.16 * sin(minf(part / 0.34, 1.0) * PI)
		var size := _size[i] * (0.25 + 0.62 * pop + bounce + 0.25 * part) * (1.0 - smoothstep(0.55, 1.0, part))
		multimesh.set_instance_transform(i, Transform3D(_turn[i].scaled(Vector3.ONE * maxf(size, 0.001)), _at[i]))
		i += 1
	multimesh.visible_instance_count = _at.size()
	if _at.is_empty():
		visible = false
		set_process(false)
