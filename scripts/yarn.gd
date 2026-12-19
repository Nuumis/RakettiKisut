extends Node3D
## The magic ball of yarn (taikakerä) from Siiri. △ lets it go: it rolls ahead
## through the maze the way she has to go, and leaves a red thread behind it on
## the ground. It waits for her when she falls behind. After a while it is back
## in her pocket and can be let go again.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Puffs := preload("res://scripts/puffs.gd")

const SIZE := 0.26
const SPEED := 9.5
## It never gets further ahead of her than this, in metres.
const AHEAD := 9.0
## How far it rolls in one go, in metres.
const FAR := 62.0
## The thread: how long one stitch is, how many there are, and how long they stay (seconds).
const STITCH := 0.55
const STITCHES := 150
const STAYS := 40.0

var world
var quest

var _ball: Node3D
var _line: Array[Vector3] = []
var _at := Vector3.UP
var _next := 0
var _gone := 0.0
var _since := 0.0
var _rolling := false
var _thread: MultiMesh
var _ages := PackedFloat32Array()
var _last := 0
var _bump := 0.0


func _ready() -> void:
	add_to_group("magic_yarn")
	_ball = model()
	_ball.visible = false
	add_child(_ball)
	_thread = MultiMesh.new()
	_thread.transform_format = MultiMesh.TRANSFORM_3D
	_thread.mesh = Build.cylinder_mesh(0.035, 0.035, STITCH * 1.02, 6)
	_thread.instance_count = STITCHES
	_ages.resize(STITCHES)
	for i in STITCHES:
		_hide_stitch(i)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _thread
	shown.material_override = Mat.glow(Pal.SCARLET)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
	add_child(shown)


static func model() -> Node3D:
	var b := Node3D.new()
	Build.sphere(b, SIZE, Mat.pair(Pal.RED), Vector3.ZERO, Vector3.ONE, 16)
	for k in 7:
		Build.torus(b, SIZE * 0.93, SIZE * 1.04, Mat.pair(Pal.ROSE if k % 2 == 0 else Pal.RED), Vector3.ZERO, Vector3(k * 51.0, k * 77.0, k * 23.0))
	Build.bake(b)
	return b


## △ with the yarn chosen.
func call_here() -> void:
	var player: Node3D = world.player
	if world.space.here != world:
		Sfx.play("nope")
		Game.toast.emit("Taikakerä näyttää tietä vain Sokkeloplaneetalla!")
		return
	if player.indoors or (_rolling and _bump < 1.0):
		return  # (if it has been waiting for her, it starts again from where she is)
	var girl := player.global_position.normalized()
	var from: int = world.maze.cell_at(girl)
	var to: int = quest.goal()
	_line = world.maze.trail(world.maze.way(from, to))
	if from == to:
		_line[0] = world.maze.place(to)
	elif from == world.maze.outside:
		_line[0] = world.maze.gate()
	elif _line.size() > 2 and world.planet.arc(girl, _line[1]) < world.planet.arc(_line[0], _line[1]):
		_line.remove_at(0)  # she is already past the middle of her cell
	if world.planet.arc(girl, _line[-1]) < 3.0 or (from == to and to == world.maze.outside):
		Sfx.play("blip")
		Game.toast.emit("Olet perillä!")
		return
	_at = girl
	_next = 0
	_gone = 0.0
	_since = 0.0
	_bump = 0.0
	_rolling = true
	_ball.visible = true
	Sfx.play("jump", -4.0, 1.5)


func _physics_process(delta: float) -> void:
	_wear_off(delta)
	if not _rolling:
		return
	var girl: Vector3 = world.player.global_position
	var radius: float = world.planet.ground_radius
	var ahead := radius * _at.angle_to(girl.normalized())
	if ahead > 30.0 or _next >= _line.size() or _gone > FAR:
		_stop()
		return
	var left := SPEED * clampf((AHEAD - ahead) * 0.6, 0.0, 1.0) * delta
	if left < 0.02:
		_bump += delta  # it hops on the spot until she comes
	while left > 0.0 and _next < _line.size():
		var goal := _line[_next]
		var gap := radius * _at.angle_to(goal)
		if gap < 0.05:
			_next += 1
			continue
		var step := minf(left, gap)
		var to := _at.slerp(goal, step / gap).normalized()
		var axis := _at.cross(to)
		if axis.length() > 0.000001:
			_ball.basis = (Basis(axis.normalized(), step / SIZE) * _ball.basis).orthonormalized()
		_since += step
		if _since > STITCH:
			_since = 0.0
			_stitch(_at, to)
		_at = to
		_gone += step
		left -= step
	_ball.position = world.planet.ground_point(_at) + _at * (SIZE + absf(sin(_bump * 6.0)) * 0.25)


func _stitch(from: Vector3, to: Vector3) -> void:
	var along := to - from
	along = (along - to * along.dot(to)).normalized()
	_thread.set_instance_transform(_last, Transform3D(Basis(along.cross(to), along, to).orthonormalized(), world.planet.ground_point(to) + to * 0.05))
	_ages[_last] = STAYS
	_last = (_last + 1) % STITCHES


func _hide_stitch(i: int) -> void:
	_thread.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))


func _wear_off(delta: float) -> void:
	for i in STITCHES:
		if _ages[i] > 0.0:
			_ages[i] -= delta
			if _ages[i] <= 0.0:
				_hide_stitch(i)


func _stop() -> void:
	_rolling = false
	_ball.visible = false
	Puffs.stars(world.player, _ball.global_position, _at)
	Sfx.play("blip", -6.0, 1.5)
