extends Node3D
## Strings of Christmas lights that belong to one switch (winter_planet.gd).
## switch_on() sends a wave of light out from the switch, and each bulb comes
## on as the wave gets to it. All bulbs are drawn in one batch, all cords in
## another and the soft light round the bulbs in a third.
##
## Set `source`, hang the lights with add() and string_up(), then call finish().

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const BULB_SHADER := preload("res://shaders/bulb.gdshader")
const HALO_SHADER := preload("res://shaders/bulb_halo.gdshader")

const COLORS := [Color("ff5146"), Color("ffcf3f"), Color("5fe07a"), Color("5fb4ff"), Color("ff86cf")]
const WARM := Color("ffd27a")
## Before it is switched on the wave stands here.
const ASLEEP := -5.0
const CORD := 0.016

## Where the switch is: the wave starts here.
var source := Vector3.ZERO
## How fast the wave goes, in metres per second.
var speed := 13.0
## True for pulses that run along the string and show the way.
var runs := false
var on := false

var _bulbs: Array = []  # [place, colour, size, how far from the switch, halo size]
var _cords: Array = []  # [from, to]
var _wave := ASLEEP
var _furthest := 0.0
var _skins: Array[ShaderMaterial] = []


## One bulb. Without `delay` it is as far from the switch as it looks.
func add(at: Vector3, color: Color, size := 0.07, halo := 0.0, delay := -1.0) -> void:
	_bulbs.append([at, color, size, at.distance_to(source) if delay < 0.0 else delay, halo])


func cord(a: Vector3, b: Vector3) -> void:
	_cords.append([a, b])


## A cord with bulbs from `a` to `b`, hanging `sag` metres down in the middle.
func string_up(a: Vector3, b: Vector3, sag := 0.5, gap := 0.5, size := 0.07, start := 0) -> void:
	var count := maxi(2, roundi(a.distance_to(b) / gap))
	var before := a
	for i in range(1, count + 1):
		var part := float(i) / count
		var at := a.lerp(b, part)
		at -= at.normalized() * sag * 4.0 * part * (1.0 - part)
		cord(before, at)
		before = at
		if i < count:
			add(at - at.normalized() * size, COLORS[(start + i) % COLORS.size()], size, 0.75 if i % 2 == 0 else 0.0)


## Makes the shapes of everything that has been hung.
func finish() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var glass := SphereMesh.new()
	glass.radius = 1.0
	glass.height = 2.3
	glass.radial_segments = 7
	glass.rings = 4
	var shining: Array = []
	for bulb in _bulbs:
		_furthest = maxf(_furthest, bulb[3])
		if bulb[4] > 0.0:
			shining.append(bulb)
	_batch(glass, BULB_SHADER, _bulbs, 2, rng, 0.0)
	var square := QuadMesh.new()
	square.size = Vector2.ONE
	_batch(square, HALO_SHADER, shining, 4, rng, 2.0).visibility_range_end = 0.0  # (they make the planet twinkle from far away)
	if not _cords.is_empty():
		var stick := CylinderMesh.new()
		stick.top_radius = CORD
		stick.bottom_radius = CORD
		stick.height = 1.0
		stick.radial_segments = 4
		stick.rings = 1
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = stick
		batch.instance_count = _cords.size()
		for i in _cords.size():
			var a: Vector3 = _cords[i][0]
			var b: Vector3 = _cords[i][1]
			var along := (b - a).normalized()
			var side := along.cross(a.normalized() if absf(along.dot(a.normalized())) < 0.95 else Vector3(0.36, 0.48, 0.8)).normalized()
			batch.set_instance_transform(i, Transform3D(Basis(side, along * a.distance_to(b), side.cross(along)), (a + b) * 0.5))
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = batch
		shown.material_override = Mat.pair(Pal.PINE)
		shown.visibility_range_end = 140.0 if Controls.light else 200.0
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shown)
	_bulbs.clear()
	_cords.clear()
	set_process(false)


func _batch(mesh: Mesh, shader: Shader, bulbs: Array, size_at: int, rng: RandomNumberGenerator, margin: float) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = bulbs.size()
	for i in bulbs.size():
		var at: Vector3 = bulbs[i][0]
		var up := at.normalized()
		var side := up.cross(Vector3(0.36, 0.48, 0.8)).normalized()
		batch.set_instance_transform(i, Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * float(bulbs[i][size_at])), at))
		batch.set_instance_color(i, (bulbs[i][1] as Color).srgb_to_linear())
		batch.set_instance_custom_data(i, Color(bulbs[i][3], rng.randf(), 0.0, 0.0))
	var skin := ShaderMaterial.new()
	skin.shader = shader
	skin.set_shader_parameter("wave", ASLEEP)
	skin.set_shader_parameter("run", 1.0 if runs else 0.0)
	_skins.append(skin)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = batch
	shown.material_override = skin
	shown.extra_cull_margin = margin
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 140.0 if Controls.light else 200.0
	add_child(shown)
	return shown


## Lets the wave go, or with `at_once` has every bulb on already.
func switch_on(at_once := false) -> void:
	on = true
	_wave = _furthest + 60.0 if at_once else 0.0
	_show()
	set_process(not at_once)


func switch_off() -> void:
	on = false
	_wave = ASLEEP
	_show()
	set_process(false)


## How long it takes before the last bulb is on, in seconds.
func duration() -> float:
	return _furthest / speed


## Which colours they have, see bulb.gdshader.
func set_mode(mode: int) -> void:
	for skin in _skins:
		skin.set_shader_parameter("mode", mode)


func _process(delta: float) -> void:
	_wave += speed * delta
	if _wave > _furthest + 60.0:
		set_process(false)
	_show()


func _show() -> void:
	for skin in _skins:
		skin.set_shader_parameter("wave", _wave)
