extends Node3D
## The white slide of a play corner (Piilo): "Liu'u" beside it, and she sits down at the top and slides to the floor.
## Its middle is on the floor at the origin, and it runs toward -Z. Metres.

const Painted := preload("res://scripts/painted.gd")
const Touchable := preload("res://scripts/touchable.gd")

const HIGH := 0.86
const HALF := 0.21
const LINE := [Vector3(0.0, HIGH, 0.42), Vector3(0.0, HIGH - 0.02, 0.22), Vector3(0.0, 0.62, -0.02), Vector3(0.0, 0.30, -0.42), Vector3(0.0, 0.14, -0.70), Vector3(0.0, 0.11, -0.90)]

var world
var _who: Node3D
var _mark: Node3D
var _from: Transform3D
var _at := 0.0
var _time := 0.0


func _ready() -> void:
	set_physics_process(false)
	_mark = Node3D.new()
	_mark.top_level = true
	add_child(_mark)
	var touch := Touchable.new()
	touch.word = "Liu'u"
	touch.near = 1.3
	touch.position = Vector3(0.0, 0.2, -0.1)
	touch.done = func() -> void:
		if world != null:
			go(world.player)
	add_child(touch)


## Draws it into `to`, standing at `at`.
static func draw(to: Painted, at: Transform3D, colors: Array, rail: Array, bed: Array) -> void:
	var line := []
	for i in 21:
		line.append(_spot(i / 20.0).origin)
	for s: float in [-1.0, 1.0]:
		var edge := [Vector2(-0.44, 0.0), Vector2(-0.44, HIGH + 0.08)]
		for p: Vector3 in line:
			edge.append(Vector2(-p.z, p.y + 0.10))
		edge.append(Vector2(0.92, 0.06))
		var low := edge.duplicate()
		# (The side: from the ladder down to the end, open below.)
		for i in range(20, 5, -1):
			low.append(Vector2(-line[i].z, maxf(line[i].y - 0.12, 0.0) if i < 17 else 0.0))
		low.append(Vector2(-0.18, 0.0))
		to.add(Painted.plate(low, 0.035, 0.008), at * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * HALF, 0.0, 0.0)), colors)
	for i in 20:
		var a: Vector3 = line[i]
		var c: Vector3 = line[i + 1]
		to.add(Painted.bar([a, c], HALF * 2.0, 0.02, Vector3.RIGHT, 0.0), at, bed)
	# The steps behind, and a bow to hold on to.
	for k in 4:
		to.add(Painted.block(Vector3(HALF * 2.0, 0.03, 0.11), 0.008), at.translated_local(Vector3(0.0, 0.17 + 0.2 * k, 0.40 - 0.0 * k)), colors)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.tube([Vector3(s * HALF, HIGH, 0.42), Vector3(s * HALF, HIGH + 0.27, 0.40), Vector3(s * HALF, HIGH + 0.27, 0.22), Vector3(s * HALF, HIGH + 0.08, 0.16)], 0.016, 6, 3), at, rail)


## A place on the slide, 0 at the top to 1 at its end: -Z runs down it.
static func _spot(part: float) -> Transform3D:
	var along := part * (LINE.size() - 1)
	var i := clampi(floori(along), 0, LINE.size() - 2)
	var t := along - i
	var a: Vector3 = LINE[maxi(i - 1, 0)]
	var b: Vector3 = LINE[i]
	var c: Vector3 = LINE[i + 1]
	var d: Vector3 = LINE[mini(i + 2, LINE.size() - 1)]
	var at := b.cubic_interpolate(c, a, d, t)
	var way := (b.cubic_interpolate(c, a, d, minf(t + 0.05, 1.0)) - b.cubic_interpolate(c, a, d, maxf(t - 0.05, 0.0))).normalized()
	return Transform3D(Basis.looking_at(way, Vector3.UP), at)


## Up she hops, and down she goes.
func go(who: Node3D) -> void:
	if _who != null or who == null or who.riding:
		return
	_who = who
	_at = 0.04
	_time = 0.0
	_from = who.global_transform.orthonormalized()
	_mark.global_transform = _from
	who.board(_mark)
	who.girl.pose_as(_whee, 0.25)
	Sfx.play("jump", -14.0)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _who == null or not is_instance_valid(_who) or not _who.riding or _who._seat != _mark:
		_who = null
		set_physics_process(false)
		return
	_time += delta
	var there := global_transform * _spot(_at) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.0))
	if _time < 0.75:
		var part := clampf(_time / 0.6, 0.0, 1.0)
		_mark.global_transform = _from.interpolate_with(there, smoothstep(0.0, 1.0, part))
		_mark.global_position += global_basis.y * 0.55 * sin(PI * part)
		return
	if _at < 0.05:
		Sfx.play("whirl", -14.0, 1.1)
	_at += delta * lerpf(0.55, 1.5, smoothstep(0.0, 0.5, _at))
	_mark.global_transform = there
	if _at >= 0.97:
		var who := _who
		_who = null
		set_physics_process(false)
		who.girl.pose_as(Callable(), 0.2)
		who.launch(-global_basis.z.normalized() * 1.6 + global_basis.y.normalized() * 1.6)
		who.girl.celebrate()
		Sfx.play("sparkle", -14.0)


func _whee(t: float, _girl: Node3D) -> Dictionary:
	var up := smoothstep(0.7, 1.0, t)
	return {"pose": [1.72, 1.80, 0.22, 0.30, lerpf(0.4, 2.35, up), lerpf(0.4, 2.35, up), 0.30 + up * 0.25, 0.30 + up * 0.25, 0.35, 0.35, 0.04 * sin(t * 9.0), 0.10], "up": -0.29, "turn": Vector3.ZERO,
			"head": Vector3(-0.08, 0.05 * sin(t * 6.0), 0.06 * sin(t * 5.0)), "laugh": t > 0.7}
