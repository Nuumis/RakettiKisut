extends Node3D
## What turns in the lamp room of a lighthouse: a lens of brass and glass. When it is dark it shines, and two beams of
## light go round over the water (shaders/beam.gdshader; by day they are not drawn).

const Clay := preload("res://scripts/clay.gd")
const Paint := preload("res://scripts/props/paint.gd")
const SHADER := preload("res://shaders/beam.gdshader")

## Radians a second.
const PACE := 0.42
## How far the beams reach.
const FAR := 9.0

static var _beams: ArrayMesh
static var _light: ShaderMaterial

## The paints of the lens.
var colors := {}
## Without its beams (the studio measures a thing by all that belongs to it).
var beams := true


func _ready() -> void:
	var lens := MeshInstance3D.new()
	lens.mesh = Clay.mesh("prop_beacon_lens")
	lens.material_override = Paint.of("prop_beacon_lens", colors)
	lens.visibility_range_end = 60.0
	add_child(lens)
	rotation.y = randf() * TAU
	if not beams:
		return
	if _beams == null:
		_beams = _make()
		_light = ShaderMaterial.new()
		_light.shader = SHADER
	var fans := MeshInstance3D.new()
	fans.name = "Beams"
	fans.mesh = _beams
	fans.material_override = _light
	fans.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fans.visibility_range_end = 130.0
	add_child(fans)


func _process(delta: float) -> void:
	rotation.y = fmod(rotation.y + delta * PACE, TAU)


## Two flat fans crossed on each side; UV.x: across (0 to 1), UV.y: how far out (0 to 1).
static func _make() -> ArrayMesh:
	var points := PackedVector3Array()
	var ways := PackedVector2Array()
	var corners := PackedInt32Array()
	for s: float in [-1.0, 1.0]:
		for over: Vector3 in [Vector3.RIGHT, Vector3.UP]:
			for part: Array in [[0.16, 0.07, 0.0], [FAR * 0.4, 0.42, 0.4], [FAR, 0.85, 1.0]]:
				for side: float in [-1.0, 1.0]:
					points.append(Vector3(0.0, 0.0, s * float(part[0])) + over * side * float(part[1]))
					ways.append(Vector2(side * 0.5 + 0.5, part[2]))
			var k := points.size() - 6
			for q: int in [0, 2]:
				corners.append_array([k + q, k + q + 1, k + q + 3, k + q, k + q + 3, k + q + 2])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_TEX_UV] = ways
	all[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return mesh
