extends MultiMeshInstance3D
## Golden specks that rise slowly out of the clearing under the neighbour planet, up into the gap between the two, and
## fade there (pair_planet.gd). One draw; each speck is moved by plain sums, so it costs next to nothing.

const MANY := 34
const HIGH := 4.4
const WIDE := 6.5
const SECONDS := 9.0

var _time := 0.0
var _specks: Array = []


static func make(stands: Basis, at: Vector3) -> MultiMeshInstance3D:
	var node: MultiMeshInstance3D = load("res://scripts/rising_specks.gd").new()
	node.transform = Transform3D(stands, at)
	node.name = "Specks"
	return node


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var ball := SphereMesh.new()
	ball.radius = 0.035
	ball.height = 0.07
	ball.radial_segments = 6
	ball.rings = 3
	ball.material = preload("res://scripts/mat.gd").glow(Color("ffe9a6"))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ball
	multimesh.instance_count = MANY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-WIDE, -1.0, -WIDE), Vector3(WIDE * 2.0, HIGH + 2.0, WIDE * 2.0))
	for k in MANY:
		var far := sqrt(rng.randf()) * WIDE
		var a := rng.randf() * TAU
		_specks.append([cos(a) * far, sin(a) * far, rng.randf(), rng.randf_range(0.7, 1.3), rng.randf() * TAU])
	_move()


func _process(delta: float) -> void:
	_time += delta
	_move()


func _move() -> void:
	for k in MANY:
		var one: Array = _specks[k]
		var t := fposmod(_time / SECONDS * one[3] + one[2], 1.0)
		var size := smoothstep(0.0, 0.15, t) * smoothstep(1.0, 0.75, t)
		var sway := Vector3(sin(_time * 0.7 + one[4]), 0.0, cos(_time * 0.6 + one[4])) * 0.22
		multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), Vector3(one[0], HIGH * t * t * 0.6 + HIGH * t * 0.4, one[1]) + sway))
