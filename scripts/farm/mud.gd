extends Node3D
## The mud pool of the pigs: warm brown, with a wet shine. It splashes under her shoes and under the hoofs of a pony,
## and nobody gets dirty for longer than a moment.

const Mat := preload("res://scripts/mat.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Building := preload("res://scripts/building.gd")
const MUD := [Color("9a6b4c"), Color("6e4a3a")]
const WET := [Color("b98a66"), Color("8d6350")]
const WIDE := 1.25

var world
var _next := 0.0


func _ready() -> void:
	_blob(WIDE, 0.045, MUD, 0.0)
	_blob(WIDE * 0.80, 0.058, WET, 1.3)
	_blob(WIDE * 0.66, 0.068, MUD, 2.1)
	# The bubbles of whoever lies in it.
	for i in 5:
		var a := i * 2.4
		var ball := SphereMesh.new()
		ball.radius = 0.05 + 0.02 * (i % 3)
		ball.height = ball.radius * 1.3
		ball.radial_segments = 9
		ball.rings = 4
		var it := MeshInstance3D.new()
		it.mesh = ball
		it.material_override = Mat.pair(WET)
		it.position = Vector3(cos(a) * 0.7, _floor(cos(a) * 0.7, sin(a) * 0.6) + 0.065, sin(a) * 0.6)
		it.visibility_range_end = 25.0
		add_child(it)


## The ground is not even here, so the mud follows it.
func _floor(x: float, z: float) -> float:
	if world == null:
		return Building.ground(x, z)
	return to_local(world.planet.ground_point(to_global(Vector3(x, 0.0, z)).normalized())).y


func _edge(a: float, shift: float) -> float:
	return 1.0 + 0.13 * sin(a * 2.0 + shift) + 0.09 * sin(a * 3.0 + 1.0 + shift) + 0.04 * sin(a * 5.0)


func _blob(radius: float, high: float, colors: Array, shift: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const MANY := 26
	const ROWS := [0.0, 0.55, 0.92, 1.0]
	const DOWN := [0.0, 0.0, 0.006, 0.05]
	for r in ROWS.size():
		for i in MANY:
			var a := i * TAU / MANY
			var far: float = radius * float(ROWS[r]) * _edge(a, shift)
			var at := Vector3(cos(a) * far * 1.15, 0.0, sin(a) * far * 0.9)
			at.y = _floor(at.x, at.z) + high - float(DOWN[r])
			tool.set_normal((Vector3.UP + Vector3(cos(a), 0.0, sin(a)) * (1.2 if r == 3 else 0.0)).normalized())
			tool.add_vertex(at)
	for r in ROWS.size() - 1:
		for i in MANY:
			var j := (i + 1) % MANY
			for k: int in [r * MANY + i, (r + 1) * MANY + i, r * MANY + j, r * MANY + j, (r + 1) * MANY + i, (r + 1) * MANY + j]:
				tool.add_index(k)
	var it := MeshInstance3D.new()
	it.mesh = tool.commit()
	it.material_override = Mat.pair(colors)
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.visibility_range_end = 60.0
	add_child(it)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or world == null or world.player == null:
		return
	var who: Vector3 = to_local(world.player.global_position)
	if Vector2(who.x / 1.15, who.z / 0.9).length() > WIDE or who.y > 0.5 or who.y < -0.6:
		return
	var speed: float = world.player.velocity.length() if not world.player.riding else 3.0
	if speed < 0.6:
		return
	_next = clampf(0.75 / speed, 0.14, 0.5)
	Sfx.play("splash", -16.0, randf_range(0.55, 0.7))
	for i in 7:
		var a := randf() * TAU
		var far := randf_range(0.2, 0.55)
		var from := Vector3(who.x, 0.05, who.z)
		Puffs._fly(world, to_global(from), to_global(from + Vector3(cos(a) * far, randf_range(0.15, 0.5), sin(a) * far)), randf_range(0.02, 0.05), Mat.pair(MUD), 0.42)
