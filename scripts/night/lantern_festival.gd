extends Node3D
## The lantern festival. She lights a paper lantern with the face of a cat, carries it before her and lets it go wherever
## she likes; it rises, sways, and drifts on the night wind over the whole planet for five minutes, so that one sees it from the
## village too, and even from the rocket. The cats by the pool let a few of theirs go after hers.
##
##     festival.carry(player)                    # a lit lantern into her hands; the button lets it go
##     festival.set_free(from, colour)           # one that nobody holds: a place, and 0 (yellow) or 1 (rose)
##     festival.friends = [Transform3D ...]      # from where the others follow hers
##
## Two draws for all of them and one for their glow.

const Painted := preload("res://scripts/painted.gd")
const Mat := preload("res://scripts/mat.gd")
const HALO := preload("res://shaders/halo.gdshader")

const ROOM := 16            # so many of each colour fit into the sky
const LIFE := 320.0
const RISE := 34.0          # seconds until it is as high as it gets
const WIND := 1.15          # metres in a second
const PAPER := [[Color("ffedb0"), Color("fbd27a"), Color("f2ac5c")], [Color("ffd9cc"), Color("f7a99c"), Color("e27f83")]]

var world
var friends: Array = []

var _shown: Array[MultiMesh] = []
var _glow: MultiMesh
## Each of them: [seconds since it was let go, its direction then, its axis, how high it was, how high it goes, its own number], or empty.
var _sky: Array = []
var _time := 0.0
var _held: Node3D
var _holder: Node
var _follow: Array = []     # [seconds left, where, colour]


func _ready() -> void:
	for c in 2:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = shape(c)
		batch.instance_count = ROOM
		_shown.append(batch)
		_show(batch, null)
	_glow = MultiMesh.new()
	_glow.transform_format = MultiMesh.TRANSFORM_3D
	_glow.mesh = QuadMesh.new()
	_glow.instance_count = ROOM * 2
	var paint := ShaderMaterial.new()
	paint.shader = HALO
	paint.set_shader_parameter("glow_color", Color(1.0, 0.72, 0.36))
	paint.set_shader_parameter("strength", 0.15)
	_show(_glow, paint)
	for i in ROOM * 2:
		_sky.append([])
		_hide(i)
	# Some have been let go before she came, and there are always a few.
	for i in 9:
		_begin(i % 2, world.night(Vector2(16.0, -13.0)), 1.0)
		var it: Array = _sky[(i % 2) * ROOM + i / 2]
		it[0] = 14.0 + i * 33.0
	_move()


func _show(batch: MultiMesh, paint: Material) -> void:
	var it := MultiMeshInstance3D.new()
	it.multimesh = batch
	it.material_override = paint if paint != null else Painted.coat()
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wide: float = world.planet.ground_radius + 25.0
	batch.custom_aabb = AABB(-Vector3.ONE * wide, Vector3.ONE * wide * 2.0)
	add_child(it)


# ------------------------------------------------------------ what a lantern looks like

## A paper lantern, 0.42 m high, zero in its middle: paper over thin hoops, the ears of a cat, a sleepy face, a flame below.
static func shape(colour := 0) -> ArrayMesh:
	var wood := Painted.new()
	var paper: Array = PAPER[colour]
	var side := [Vector2(0.075, -0.20), Vector2(0.135, -0.16), Vector2(0.178, -0.08), Vector2(0.190, 0.01), Vector2(0.172, 0.10), Vector2(0.120, 0.165), Vector2(0.0, 0.195)]
	# Brighter below, where the flame is.
	for band: Array in [[0, 2, paper[0]], [2, 4, paper[1]], [4, 6, paper[2]]]:
		var line := []
		for i in range(band[0], int(band[1]) + 1):
			line.append(side[i])
		wood.add(Painted.lathe(line, 14), Transform3D.IDENTITY, [band[2]])
	for i in [1, 2, 4]:
		var ring: Vector2 = side[i]
		wood.add(Painted.lathe([ring + Vector2(-0.002, -0.006), ring + Vector2(0.006, 0.0), ring + Vector2(-0.002, 0.006)], 14), Transform3D.IDENTITY, [paper[2].darkened(0.12)])
	for s: float in [-1.0, 1.0]:
		wood.add(Painted.plate([Vector2(-0.055, 0.0), Vector2(0.055, 0.0), Vector2(0.030 * s, 0.105)], 0.05, 0.012), Transform3D(Basis(Vector3.BACK, -0.35 * s), Vector3(0.098 * s, 0.130, 0.0)), [paper[1]])
		var eye := []
		for i in 5:
			var a := PI + PI * i / 4.0
			eye.append(Vector3(s * 0.070 + cos(a) * 0.030, 0.015 + sin(a) * 0.020, -0.180))
		wood.add(Painted.tube(eye, 0.0065, 4, 1), Transform3D.IDENTITY, [Color("8a4f3c")])
		for k in 2:
			wood.add(Painted.tube([Vector3(s * 0.112, -0.030 - k * 0.024, -0.156), Vector3(s * 0.176, -0.026 - k * 0.034, -0.104)], 0.0045, 3, 1), Transform3D.IDENTITY, [Color("8a4f3c")])
	wood.add(Painted.tube([Vector3(-0.028, -0.040, -0.182), Vector3(-0.014, -0.054, -0.182), Vector3(0.0, -0.040, -0.187), Vector3(0.014, -0.054, -0.182), Vector3(0.028, -0.040, -0.182)], 0.0058, 4, 1), Transform3D.IDENTITY, [Color("8a4f3c")])
	wood.add(Painted.lathe([Vector2(0.0, -0.225), Vector2(0.030, -0.205), Vector2(0.024, -0.165), Vector2(0.0, -0.125)], 7), Transform3D.IDENTITY, [Color("fffbe0")])
	wood.add(Painted.lathe([Vector2(0.068, -0.205), Vector2(0.080, -0.205), Vector2(0.080, -0.190), Vector2(0.068, -0.190), Vector2(0.068, -0.205)], 14), Transform3D.IDENTITY, [Color("9a5a40")])
	return wood.mesh()


# ------------------------------------------------------------ hers

func has_one() -> bool:
	return is_instance_valid(_held)


## She holds a lit lantern before her with both hands, and may walk about with it.
func carry(who: Node) -> void:
	if has_one():
		return
	_holder = who
	_held = Held.new()
	_held.festival = self
	var it := MeshInstance3D.new()
	it.mesh = shape(0)
	it.material_override = Painted.coat()
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.rotation.y = PI
	_held.add_child(it)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.76, 0.44)
	lamp.light_energy = 1.3
	lamp.omni_range = 2.6
	lamp.omni_attenuation = -0.5
	lamp.shadow_enabled = false
	_held.add_child(lamp)
	who.girl.add_child(_held)
	_held.position = Vector3(0.0, 0.62, -0.40)
	_held.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_held, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	who.girl.pose_as(func(seconds: float, _g: Node) -> Dictionary:
		var sway := sin(seconds * 2.0) * 0.03
		return {"pose": [null, null, null, null, 1.02 + sway, 1.02 + sway, 0.45, 0.45, null, null, null, null]}, 0.3)
	Sfx.play("chime", -8.0, 1.2)


## She lets it go: arms up, and it leaves.
func let_go() -> void:
	if not has_one():
		return
	var from := _held.global_position
	_held.queue_free()
	_held = null
	set_free(from, 0, 0.55)
	Sfx.play("chime", -6.0, 0.9)
	Sfx.play("whoosh", -16.0, 0.7)
	var girl: Node = _holder.girl if is_instance_valid(_holder) else null
	if girl != null:
		girl.pose_as(func(seconds: float, _g: Node) -> Dictionary:
			var up := smoothstep(0.0, 0.7, seconds)
			if seconds > 3.0:
				girl.pose_as()
			return {"pose": [null, null, null, null, 1.0 + up * 1.65, 1.0 + up * 1.65, 0.3, 0.3, null, null, null, null], "head": Vector3(0.42 * up, 0.0, 0.0), "gaze": Vector2(0.0, up), "laugh": seconds > 0.6}, 0.12)
	if _follow.is_empty():
		for i in friends.size():
			_follow.append([1.3 + i * 1.25, friends[i], (i + 1) % 2])


# ------------------------------------------------------------ the sky

## Lets one go from a place. `slow`: how fast it leaves at first (metres in a second).
func set_free(from: Vector3, colour := 0, slow := 0.4) -> void:
	_begin(colour, from, slow)


func _begin(colour: int, from: Vector3, _slow: float) -> void:
	# A free place, or that of the oldest one.
	var best := colour * ROOM
	for i in range(colour * ROOM, (colour + 1) * ROOM):
		if _sky[i].is_empty():
			best = i
			break
		if _sky[i][0] > _sky[best][0]:
			best = i
	var up := from.normalized()
	var number := best * 0.618 + _time * 0.13
	# The wind goes over the town and on, round the planet; each takes a slightly other way.
	var over: Vector3 = world.night(Vector2(-3.0, 2.0) + Vector2.from_angle(number * 5.0) * 5.0)
	var axis := up.cross(over).normalized()
	var ground: float = world.planet.ground_radius
	_sky[best] = [0.0, up, axis if axis.length() > 0.5 else up.cross(Vector3.RIGHT).normalized(), from.length() - ground if from.length() > 10.0 else 0.6, 8.5 + fposmod(number * 7.3, 1.0) * 7.0, number]


func _hide(i: int) -> void:
	var nothing := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO)
	_shown[i / ROOM].set_instance_transform(i % ROOM, nothing)
	_glow.set_instance_transform(i, nothing)


func _process(delta: float) -> void:
	_time += delta
	for it: Array in _follow:
		it[0] -= delta
		if it[0] <= 0.0:
			_begin(it[2], it[1], 0.4)
			Sfx.play("chime", -16.0, 1.1 + 0.12 * _follow.size())
	_follow = _follow.filter(func(it: Array) -> bool: return it[0] > 0.0)
	for it: Array in _sky:
		if not it.is_empty():
			it[0] += delta
	if has_one():
		if not is_instance_valid(_holder) or _holder.riding or _holder.swimming or not _holder.visible:
			let_go()
	_move()


func _move() -> void:
	var ground: float = world.planet.ground_radius
	# (kyla: only up to the last one that is in the sky; the others were counted and sent to be drawn, too.)
	for c in 2:
		var last := ROOM - 1
		while last >= 0 and _sky[c * ROOM + last].is_empty():
			last -= 1
		_shown[c].visible_instance_count = last + 1
	for i in _sky.size():
		var it: Array = _sky[i]
		if it.is_empty():
			continue
		var t: float = it[0]
		if t > LIFE:
			# (One goes out: soon another is let go by the pool, so that the sky is never empty.)
			_sky[i] = []
			_hide(i)
			_begin(i / ROOM, world.night(Vector2(16.0 + sin(_time) * 1.5, -12.0)), 0.4)
			continue
		var n: float = it[5]
		var u := clampf(t / RISE, 0.0, 1.0)
		var high: float = lerpf(it[3], it[4], 1.0 - pow(1.0 - u, 2.2)) if t > 0.0 else it[3]
		# At first it only goes up, a little unsure.
		high -= 0.5 * (1.0 - exp(-t * 0.9)) * exp(-t * 0.35)
		high += 0.5 * sin(t * 0.21 + n * 6.0) * u
		var far := WIND * (t - 7.0 * (1.0 - exp(-t / 7.0)))
		var dir: Vector3 = (it[1] as Vector3).rotated(it[2], far / (ground + high))
		var aside: Vector3 = it[2]
		dir = (dir + aside * (sin(t * 0.17 + n) - sin(n)) * 0.9 / ground).normalized()
		var basis: Basis = world.planet.upright_basis(dir, dir + aside.cross(dir))
		basis = basis.rotated(dir, n * TAU + t * 0.12)
		basis = basis * Basis(Vector3.RIGHT, 0.07 * sin(t * 0.9 + n * 3.0)) * Basis(Vector3.BACK, 0.07 * sin(t * 0.73 + n * 5.0))
		# From afar they are a little bigger than life: one should see them from the other side of the planet.
		var size := (1.0 + 0.9 * u) * minf(1.0, (LIFE - t) / 12.0)
		var place := Transform3D(basis.scaled_local(Vector3.ONE * size), dir * (ground + high))
		_shown[i / ROOM].set_instance_transform(i % ROOM, place)
		_glow.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size * 1.05), place.origin))


## The lantern in her hands. The button lets it go, unless there is something else quite near.
class Held extends Node3D:
	var festival

	func _ready() -> void:
		add_to_group("interactable")

	func reach_distance(_from: Vector3) -> float:
		return 1.15

	func prompt() -> String:
		return "[E]  Päästä lyhty lentoon"

	func interact(_who: Node) -> void:
		festival.let_go()
