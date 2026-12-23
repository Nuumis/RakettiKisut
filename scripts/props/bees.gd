extends RefCounted
## Bees that fly out of a hive, round its flowers and home again. All of them are one draw, and their flight is in
## shaders/bees.gdshader: nothing is worked out for them every frame.

const Pal := preload("res://scripts/pal.gd")
const Cloth := preload("res://scripts/cloth.gd")
const Paint := preload("res://scripts/props/paint.gd")
const SHADER := preload("res://shaders/bees.gdshader")

const SEEN := 24.0

static var _mesh: ArrayMesh
static var _look: ShaderMaterial


## `at`: the door of the hive; they fly out toward -Z.
static func swarm(at: Vector3) -> MeshInstance3D:
	if _mesh == null:
		_mesh = _sew()
		_look = Paint.with([Pal.YELLOW, Pal.DARK, Pal.WHITE, Pal.WHITE, Pal.WHITE, Pal.WHITE, Pal.WHITE, Pal.WHITE], SHADER)
	var bees := MeshInstance3D.new()
	bees.name = "Bees"
	bees.mesh = _mesh
	bees.material_override = _look
	bees.position = at
	bees.visibility_range_end = SEEN
	bees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bees.custom_aabb = AABB(Vector3(-1.9, -0.9, -2.1), Vector3(3.8, 1.8, 2.5))
	bees.set_meta("keep", true)
	return bees


## Eight bees, each with its number in UV.x; UV.y tells how far out on a wing a point is.
static func _sew() -> ArrayMesh:
	var sew := Cloth.Sewing.new()
	var rings := [[-0.034, 0.006, 1], [-0.026, 0.0135, 0], [-0.012, 0.0185, 1], [-0.002, 0.0195, 0], [0.010, 0.0180, 1], [0.019, 0.0140, 0], [0.032, 0.002, 0]]
	for bee in 8:
		var number := (bee + 0.5) / 8.0
		for k in rings.size() - 1:
			for i in 5:
				var four := []
				for part: Array in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
					var a: float = part[1] / 5.0 * TAU
					var out := Vector3(sin(a), cos(a), 0.0)
					four.append(sew.point(out * float(rings[part[0]][1]) + Vector3(0.0, 0.0, rings[part[0]][0]), out, rings[k][2], Vector2(number, 0.0)))
				sew.piece4(four[0], four[1], four[2], four[3])
		for s: float in [-1.0, 1.0]:
			var a := sew.point(Vector3(0.006 * s, 0.017, -0.012), Vector3.UP, 2, Vector2(number, 0.0))
			var b := sew.point(Vector3(0.036 * s, 0.024, -0.016), Vector3.UP, 2, Vector2(number, 0.030))
			var c := sew.point(Vector3(0.042 * s, 0.024, 0.004), Vector3.UP, 2, Vector2(number, 0.036))
			var d := sew.point(Vector3(0.020 * s, 0.020, 0.014), Vector3.UP, 2, Vector2(number, 0.014))
			sew.piece4(a, b, c, d)
	return sew.done()
