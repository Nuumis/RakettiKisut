extends Node3D
## She changes her clothes: she spins round, bands of cloth in the colours of what she puts on wind
## up round her, and when they fall away she has it on.
##
##     Whirl.round_her(player, room, colours, func(): …)       the function changes the clothes, in the middle

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/home/paint.gd")

const LASTS := 1.25
const CHANGES := 0.52
const TURNS := 2.0

var player: CharacterBody3D
var swap := Callable()

var _time := 0.0
var _bands: Array[Node3D] = []
var _bits: MultiMeshInstance3D


static func round_her(who: CharacterBody3D, parent: Node3D, colors: Array, change := Callable()) -> void:
	var it := new()
	it.player = who
	it.swap = change
	parent.add_child(it)
	it._build(colors if not colors.is_empty() else [Pal.RED, Pal.CREAM, Pal.YELLOW])
	it._follow()
	Sfx.play("whirl", -6.0, randf_range(0.95, 1.06))
	who.velocity = Vector3.ZERO
	who.girl.pose_as(it._pose, 0.12)


func _build(colors: Array) -> void:
	for k in 3:
		var paint := Paint.new()
		var pair: Array = colors[k % colors.size()]
		var low := PackedVector3Array()
		var middle := PackedVector3Array()
		var top := PackedVector3Array()
		for i in 25:
			var t := i / 24.0
			var a := t * TAU * 1.35 + k * TAU / 3.0
			var wide := 0.115 * pow(sin(PI * clampf(t * 1.02, 0.0, 1.0)), 0.6) + 0.002
			var r := 0.40 + 0.05 * sin(t * 7.0 + k)
			var y := 0.10 + t * 1.0
			var out := Vector3(cos(a), 0.0, sin(a))
			low.append(out * (r + 0.012) + Vector3.UP * (y - wide))
			middle.append(out * (r - 0.012) + Vector3.UP * y)
			top.append(out * (r + 0.012) + Vector3.UP * (y + wide))
		paint.skin([low, middle, top], pair, false, 0.0, true)
		var band := paint.shown(false)
		add_child(band)
		_bands.append(band)
	var bit := Paint.new()
	bit.add(Paint.cushion(Vector3(0.05, 0.05, 0.012), 0.004, 0.006, 2), Transform3D.IDENTITY, [Color.WHITE, Color(0.8, 0.8, 0.8)])
	_bits = MultiMeshInstance3D.new()
	_bits.multimesh = MultiMesh.new()
	_bits.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_bits.multimesh.use_colors = true
	_bits.multimesh.mesh = bit.mesh()
	_bits.multimesh.instance_count = 22
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bits.material_override = m
	_bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 22:
		_bits.multimesh.set_instance_color(k, colors[k % colors.size()][0])
	add_child(_bits)


func _follow() -> void:
	global_transform = player.global_transform.orthonormalized()


func _process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(player) or player.riding or _time > LASTS:
		_finish()
		return
	_follow()
	if _time > CHANGES and swap.is_valid():
		var change := swap
		swap = Callable()
		change.call()
		Sfx.play("sparkle", -8.0, randf_range(1.0, 1.12))
	var t := _time / LASTS
	# The bands come from the floor, close in, and fly apart.
	var here := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.52, 0.92, t))
	for k in _bands.size():
		var band := _bands[k]
		band.rotation.y = -_time * (9.5 + k * 0.9) - k
		var out := lerpf(1.5, 0.95, smoothstep(0.0, 0.3, t)) + 1.3 * smoothstep(0.45, 1.0, t)
		var all := smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.80, 0.93, t))
		band.scale = Vector3(out * all, lerpf(0.42, 1.0, here) * all, out * all).max(Vector3.ONE * 0.001)
		band.position.y = lerpf(0.0, 0.35, smoothstep(0.35, 1.0, t)) + 0.25 * (1.0 - here) * smoothstep(0.5, 1.0, t)
	for k in _bits.multimesh.instance_count:
		var own := fposmod(sin(k * 12.9898) * 43758.5453, 1.0)
		var from := own * 0.35
		var u := clampf((t - from) / 0.62, 0.0, 1.0)
		var a := k * 2.4 + _time * (7.0 + own * 4.0)
		var r := 0.32 + u * (0.45 + own * 0.5)
		var at := Vector3(cos(a) * r, 0.1 + own * 0.9 + sin(u * PI) * 0.35 - u * u * 0.4, sin(a) * r)
		_bits.multimesh.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(a * 1.3, a, own * 6.0)).scaled(Vector3.ONE * sin(u * PI)), at))


## Her own spin: she winds up a little, goes round, and lands with her arms out.
func _pose(t: float, _girl: Node3D) -> Dictionary:
	var k := clampf(t / (LASTS * 0.82), 0.0, 1.0)
	var spin := k * k * (3.0 - 2.0 * k)
	var wind := -0.35 * sin(clampf(t / 0.16, 0.0, 1.0) * PI) * (1.0 - k)
	var hop := 0.10 * sin(PI * clampf((t - 0.12) / 0.75, 0.0, 1.0))
	var open := smoothstep(0.62, 0.85, t)
	var out := lerpf(1.05, 1.55, open)
	return {"pose": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, out, out, 0.25 * (1.0 - open), 0.25 * (1.0 - open), 0.0, 0.0],
			"turn": Vector3(0.0, fposmod(spin * TURNS * TAU, TAU) + wind if k < 1.0 else 0.0, 0.0), "up": hop, "laugh": t > CHANGES, "ears": 0.7 * (1.0 - k), "tail": open}


func _finish() -> void:
	set_process(false)
	if swap.is_valid():
		swap.call()
	if is_instance_valid(player):
		player.girl.pose_as()
	queue_free()
