extends Node3D
## What the water does when something touches it: rings that spread, drops that fly, a
## crown of water that jumps up, foam, bubbles, and little stars for good moments. All of
## one sort are drawn in one go, and nothing at all is drawn while the water is still.
##
##     marks.ring(point, 0.8)              a ring that grows to 0.8 metres
##     marks.splash(point, 1.0)            all of it at once; 0.3 a small fish, 1 a big one, 2 a huge one
##     marks.bubble(point), marks.foam(point, 0.4)
##     marks.stars(point, 9, colors)       little stars that burst out and go
##
## `point` is a place in the world. The planet she is on has its middle at the origin, so
## what falls falls toward that. fishing.gd makes this.

const Build := preload("res://scripts/build.gd")
const RING := preload("res://shaders/water_ring.gdshader")
const DROP := preload("res://shaders/water_drop.gdshader")
const CROWN := preload("res://shaders/water_crown.gdshader")

const RINGS := 40
const DROPS := 96
const CROWNS := 6
const STARS := 48
const GOLDEN := [Color("ffc93c"), Color("fff2b8"), Color("ffe27a")]
const WATERY := [Color("d9f3e6"), Color("a9dccb"), Color("f3fbee")]

var _time := 0.0
var _batches := {}  # kind -> {"shown", "batch", "ink", "next", "until"}


func _ready() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(2.0, 2.0)
	_add("ring", sheet, RINGS, RING, false, 3)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 7
	ball.rings = 4
	_add("drop", ball, DROPS, DROP, true, 5)
	_add("star", load("res://scripts/magic_dust.gd").star_mesh(), STARS, DROP, true, 6)
	(_batches["star"]["ink"] as ShaderMaterial).set_shader_parameter(&"flat_ones", 1.0)
	(_batches["star"]["ink"] as ShaderMaterial).set_shader_parameter(&"night", 0.0)
	_add("crown", _crown(), CROWNS, CROWN, false, 4)


func _add(kind: String, mesh: Mesh, many: int, shader: Shader, colored: bool, later: int) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = not colored
	batch.use_colors = colored
	batch.mesh = mesh
	batch.instance_count = many
	for i in many:
		batch.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3(0.0, 0.01, -1000.0), Vector3.ZERO), Vector3.ZERO))
		if not colored:
			batch.set_instance_custom_data(i, Color(-1000.0, 0.1, 0.0, 0.0))
	var ink := ShaderMaterial.new()
	ink.shader = shader
	ink.render_priority = later
	var shown := MultiMeshInstance3D.new()
	shown.name = kind.capitalize()
	shown.multimesh = batch
	shown.material_override = ink
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0)
	shown.visible = false
	add_child(shown)
	_batches[kind] = {"shown": shown, "batch": batch, "ink": ink, "next": 0, "until": 0.0}


func _process(delta: float) -> void:
	_time += delta
	for kind: String in _batches:
		var it: Dictionary = _batches[kind]
		var alive: bool = _time < float(it["until"])
		(it["shown"] as Node3D).visible = alive
		if alive:
			(it["ink"] as ShaderMaterial).set_shader_parameter(&"now", _time)


## How many sorts are being drawn just now (for the tests).
func busy() -> int:
	var many := 0
	for kind: String in _batches:
		many += 1 if (_batches[kind]["shown"] as Node3D).visible else 0
	return many


## She has gone to another planet.
func clear() -> void:
	for kind: String in _batches:
		_batches[kind]["until"] = 0.0
		(_batches[kind]["shown"] as Node3D).visible = false


# ------------------------------------------------------------ one at a time

## A ring that grows to `wide` metres from its middle.
func ring(point: Vector3, wide := 0.6, seconds := 1.3, wait := 0.0) -> void:
	_flat(point, wide, seconds, 0.0, wait)


## A bubble comes up, bursts and leaves a little ring.
func bubble(point: Vector3, wide := 0.16, seconds := 0.7, wait := 0.0) -> void:
	_flat(point, wide, seconds, 1.0, wait)


func foam(point: Vector3, wide := 0.4, seconds := 1.0, wait := 0.0) -> void:
	_flat(point, wide, seconds, 2.0, wait)


func crown(point: Vector3, wide: float, high: float, seconds := 0.5) -> void:
	var up := point.normalized()
	_put("crown", _upright(up).scaled_local(Vector3(wide, 1.0, wide)), point, seconds, 0.0, Color(_time, seconds, high, randf()))


func _flat(point: Vector3, wide: float, seconds: float, kind: float, wait: float) -> void:
	var up := point.normalized()
	_put("ring", _upright(up).rotated(up, randf() * TAU).scaled_local(Vector3(wide, 1.0, wide)), point + up * 0.02, seconds, wait, Color(_time + wait, seconds, kind, randf()))


## One drop that sets out with this speed.
func drop(point: Vector3, speed: Vector3, size := 0.03, seconds := 0.7, color := Color("d9f3e6")) -> void:
	var it: Dictionary = _batches["drop"]
	_fly(it, point, speed, size, seconds, 11.0, 0.0, color)


## Stars that burst out of a place and hang in the air a moment.
func stars(point: Vector3, many := 8, colors: Array = GOLDEN, quick := 2.2, size := 0.055, seconds := 0.75) -> void:
	var up := point.normalized()
	var frame := _upright(up)
	var turn := randf() * TAU
	for k in many:
		var a := turn + k * TAU / many + randf_range(-0.2, 0.2)
		var way := (frame.x * cos(a) + frame.z * sin(a)) * randf_range(0.7, 1.0) + up * randf_range(0.25, 1.1)
		_fly(_batches["star"], point, way * quick * randf_range(0.75, 1.2), size * randf_range(0.7, 1.3), seconds * randf_range(0.75, 1.15), 0.6, randf_range(-5.0, 5.0), colors[k % colors.size()])


# ------------------------------------------------------------ all of it

## Something goes into the water or comes out of it. `much`: 0.3 a small fish, 1 a big one.
func splash(point: Vector3, much := 0.5, toward := Vector3.ZERO) -> void:
	var up := point.normalized()
	var frame := _upright(up)
	ring(point, 0.35 + 0.7 * much, 1.0 + 0.5 * much)
	ring(point, 0.2 + 0.4 * much, 0.8 + 0.4 * much, 0.16)
	if much > 0.25:
		crown(point, 0.1 + 0.19 * much, 0.14 + 0.4 * much, 0.36 + 0.14 * much)
		foam(point, 0.18 + 0.32 * much, 0.8 + 0.5 * much)
	var many := int(lerpf(4.0, 15.0, clampf(much / 1.5, 0.0, 1.0)))
	var turn := randf() * TAU
	for k in many:
		var a := turn + k * TAU / many + randf_range(-0.3, 0.3)
		var out := frame.x * cos(a) + frame.z * sin(a)
		var speed := out * randf_range(0.5, 1.3) * (0.55 + much * 0.75) + up * randf_range(1.5, 2.9) * (0.55 + 0.45 * much) + toward
		drop(point + out * 0.06, speed, randf_range(0.014, 0.03) * (0.75 + 0.45 * much), randf_range(0.45, 0.75), WATERY[k % WATERY.size()])


# ------------------------------------------------------------

func _upright(up: Vector3) -> Basis:
	var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	return Basis(side, up, side.cross(up))


func _put(kind: String, basis: Basis, point: Vector3, seconds: float, wait: float, custom: Color) -> void:
	var it: Dictionary = _batches[kind]
	var i := _take(it, seconds + wait)
	(it["batch"] as MultiMesh).set_instance_transform(i, Transform3D(basis, point))
	(it["batch"] as MultiMesh).set_instance_custom_data(i, custom)


func _fly(it: Dictionary, point: Vector3, speed: Vector3, size: float, seconds: float, pull: float, spin: float, color: Color) -> void:
	var i := _take(it, seconds)
	(it["batch"] as MultiMesh).set_instance_transform(i, Transform3D(Basis(speed, Vector3(size, seconds, _time), Vector3(pull, spin, randf())), point))
	(it["batch"] as MultiMesh).set_instance_color(i, color)


## The place in the batch for a new one: the oldest gives way.
func _take(it: Dictionary, seconds: float) -> int:
	var i: int = it["next"]
	it["next"] = (i + 1) % (it["batch"] as MultiMesh).instance_count
	it["until"] = maxf(it["until"], _time + seconds)
	(it["shown"] as Node3D).visible = true
	(it["ink"] as ShaderMaterial).set_shader_parameter(&"now", _time)
	return i


## A low round wall that leans out, 1 metre from its middle and 1 metre high.
static func _crown() -> ArrayMesh:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 28
	var rows := [[0.62, 0.0], [0.74, 0.34], [0.9, 0.7], [1.08, 1.0]]
	for r in rows.size():
		for k in around + 1:
			var a := k * TAU / around
			sheet.set_uv(Vector2(float(k) / around, rows[r][1]))
			sheet.set_normal(Vector3.UP)
			sheet.add_vertex(Vector3(cos(a) * float(rows[r][0]), rows[r][1], sin(a) * float(rows[r][0])))
	for r in rows.size() - 1:
		for k in around:
			var a := r * (around + 1) + k
			var b := a + around + 1
			for i in [a, b, a + 1, a + 1, b, b + 1]:
				sheet.add_index(i)
	return sheet.commit()
