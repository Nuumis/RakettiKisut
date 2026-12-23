extends Node3D
## The light of a lamp: a soft pool of it on the ground, and a glow in the air. When it is added
## to the world it looks whether it is dark there (the night side, or an everlasting sunset);
## if not, there is nothing here that could cost anything.
## In the browser a real light is dear, and a piece of the ground takes no more than eight of them (the night town
## has as many of its own): there the pool is painted on the ground. It looks the same, but lights up nothing else.

const HALO := preload("res://shaders/halo.gdshader")
const POOL := preload("res://shaders/pool.gdshader")
const RINGS := 4
const SIDES := 18

static var painted := RenderingServer.get_current_rendering_method() == "gl_compatibility"

## Paints its pool on the desktop too: for a place with many lamps.
var paints := false

## "auto": looks for itself. "on" and "off": it does not ask.
var when := "auto"
## Where the lights are, and where the glow is, in this node's frame.
var lamps: Array[Vector3] = []
var halos: Array[Vector3] = []
var color := Color(1.0, 0.72, 0.4)
var energy := 1.7
var reach := 3.9
## How wide the glow is, in metres.
var wide := 0.75
## How high the thing the lamp stands on is, in this node's frame: on a terrace the pool lies there, not on the ground below.
var foot := -INF

static var _glow: ShaderMaterial
static var _pools := {}


func _ready() -> void:
	var world := _world()
	if when == "off" or (when == "auto" and not _is_dark(world)):
		return
	var planet: Node3D = world.get("planet") if world != null else null
	if (painted or paints) and planet != null and float(planet.get("cube_edge")) <= 0.0:
		_paint(planet)
	else:
		_shine()
	if not halos.is_empty():
		_halo()


## Real lights.
func _shine() -> void:
	for at in lamps:
		var light := OmniLight3D.new()
		light.position = at
		light.light_color = color
		light.light_energy = energy
		light.omni_range = reach
		light.omni_attenuation = -0.5
		light.shadow_enabled = false
		light.distance_fade_enabled = true
		light.distance_fade_begin = 45.0
		light.distance_fade_length = 8.0
		add_child(light)


## A round piece of the ground under each lamp, all in one shape, for shaders/pool.gdshader.
func _paint(planet: Node3D) -> void:
	var points := PackedVector3Array()
	var spots := PackedVector2Array()
	var highs := PackedVector2Array()
	var unders := PackedFloat32Array()
	var gains := PackedFloat32Array()
	var corners := PackedInt32Array()
	var into: Transform3D = planet.global_transform.affine_inverse() * global_transform
	for at in lamps:
		var lamp := into * at
		var up := lamp.normalized()
		var low: float = planet.height(up)
		var floor_ := 0.0
		if foot > -INF and (into * Vector3(at.x, foot, at.z)).length() > low + 0.1:
			floor_ = (into * Vector3(at.x, foot, at.z)).length()
		var high := lamp.length() - maxf(low, floor_)
		if high >= reach:
			continue
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.UP).normalized()
		var ahead := up.cross(side)
		var far := sqrt(reach * reach - high * high)
		var ground: Array[Vector3] = []
		for ring in RINGS + 1:
			for k in SIDES if ring > 0 else 1:
				var off := Vector2.from_angle(TAU * k / SIDES) * far * ring / RINGS
				var dir := (lamp + side * off.x + ahead * off.y).normalized()
				ground.append(dir * maxf(planet.height(dir), floor_))
		var first := points.size()
		for i in ground.size():
			var ring := ceili(i / float(SIDES))
			var k := (i - 1) % SIDES
			var in_ := maxi(i - SIDES, 0)
			var out := i + SIDES if ring < RINGS else i
			# (The slope here, from the places round it.)
			var slope := up
			if i > 0:
				var start := i - k
				slope = (ground[out] - ground[in_]).cross(ground[start + (k + 2) % SIDES] - ground[start + (k + SIDES - 2) % SIDES]).normalized()
			var to_lamp := lamp - ground[i]
			points.append(into.affine_inverse() * ground[i])
			spots.append(Vector2(to_lamp.dot(side), to_lamp.dot(ahead)))
			highs.append(Vector2(to_lamp.dot(up), to_lamp.dot(slope)))
			var pair := _ground_colors(planet, ground[i].normalized())
			unders.append_array([pair[1].r, pair[1].g, pair[1].b])
			gains.append_array([maxf(pair[0].r - pair[1].r, 0.0), maxf(pair[0].g - pair[1].g, 0.0), maxf(pair[0].b - pair[1].b, 0.0)])
			if i > 0:
				var next := first + i - k + (k + 1) % SIDES
				if ring == 1:
					corners.append_array([first, next, first + i])
				else:
					corners.append_array([first + in_, next, first + i, first + in_, next - SIDES, next])
	if points.is_empty():
		return
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_TEX_UV] = spots
	parts[Mesh.ARRAY_TEX_UV2] = highs
	parts[Mesh.ARRAY_CUSTOM0] = unders
	parts[Mesh.ARRAY_CUSTOM1] = gains
	parts[Mesh.ARRAY_INDEX] = corners
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts, [], {},
			(Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	var called := "%s %s %s" % [color, energy, reach]
	if not _pools.has(called):
		var plain := color.srgb_to_linear() * energy
		var paint := ShaderMaterial.new()
		paint.shader = POOL
		paint.set_shader_parameter(&"light", Vector3(plain.r, plain.g, plain.b))
		paint.set_shader_parameter(&"reach", reach)
		_pools[called] = paint
	var pool := MeshInstance3D.new()
	pool.name = "Pool"
	pool.mesh = shape
	pool.material_override = _pools[called]
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.visibility_range_end = 53.0
	add_child(pool)


## How the ground is painted at `dir`: [lit, shade] as plain amounts of light. (As in shaders/ground.gdshader, but patches
## are mixed with what is round them, and paths and ragged edges are left out.)
static func _ground_colors(planet: Node3D, dir: Vector3) -> Array[Color]:
	var paint: ShaderMaterial = planet.get("ground_material")
	var pair := [paint.get_shader_parameter(&"grass_lit"), paint.get_shader_parameter(&"grass_shade")]
	var other := pair
	for zone: Array in planet.get("zones"):
		if dir.distance_to(zone[0]) * float(planet.get("ground_radius")) < float(zone[1]):
			pair = zone[2]
			other = zone[3] if float(zone[4]) > 0.0 else pair
	return [(pair[0] as Color).srgb_to_linear().lerp((other[0] as Color).srgb_to_linear(), 0.5),
			(pair[1] as Color).srgb_to_linear().lerp((other[1] as Color).srgb_to_linear(), 0.5)]


## The glow in the air round the lamps.
func _halo() -> void:
	if _glow == null:
		_glow = ShaderMaterial.new()
		_glow.shader = HALO
		_glow.set_shader_parameter(&"glow_color", Color(1.0, 0.70, 0.36))
		_glow.set_shader_parameter(&"strength", 0.13)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = QuadMesh.new()
	batch.instance_count = halos.size()
	for i in halos.size():
		batch.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * wide), halos[i]))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = batch
	shown.material_override = _glow
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 60.0
	add_child(shown)


## The world of scripts/world.gd it is in; it knows where the sun is.
func _world() -> Node3D:
	var node := get_parent()
	while node != null:
		if "sun_dir" in node and node is Node3D:
			return node
		node = node.get_parent()
	return null


func _is_dark(world: Node3D) -> bool:
	if world == null:
		return false
	if float(world.get("always")) >= 0.0:
		return float(world.get("always")) < 0.7
	var up := (global_position - world.global_position).normalized()
	return up.dot(world.get("sun_dir")) < 0.10
