extends "res://scripts/farm/work.gd"
## Pilvi the sheep waits by the gate of the pasture, as round as a cloud. She kneels beside it with the shears: every
## press of □ takes a tuft off it, snip, and the tufts fly into the basket. After seven the last of it falls off all at
## once, and there stands a small pink sheep with a bow, and dances. Its wool grows back in a few minutes, or while
## nobody looks. She may leave at any moment with ✕; the sheep looks toward -Z.

const News := preload("res://scripts/farm/news.gd")
const Critter := preload("res://scripts/critter.gd")
const Build := preload("res://scripts/build.gd")
const Wildlife := preload("res://scripts/wildlife.gd")

const SNIPS := 7
const GROWS_BACK := 200.0
const PLACE := Vector3(-0.58, 0.0, 0.0)
const BASKET := Vector3(-0.55, 0.0, -0.62)
const WOOL := [Color("fffaf0"), Color("ddd3c8")]

var sheep: Critter
var _basket: Node3D
var _heap: Node3D
var _tool: Node3D
var _walk := 0.4
var _snips := 0
var _beat := 9.0
var _ends := -1.0
var _bare_since := -1000.0
var _taken := false


func _ready() -> void:
	add_to_group("interactable")
	_dress("sheep")
	_basket = Props.make("basket", {}, {"solid": false})
	_basket.position = BASKET
	add_child(_basket)
	_heap = Node3D.new()
	_basket.add_child(_heap)
	for i in SNIPS:
		var a := i * 2.4
		var tuft := _tuft()
		tuft.position = Vector3(cos(a) * 0.075 * float(i > 0), 0.13 + i * 0.012, sin(a) * 0.075 * float(i > 0))
		tuft.visible = false
		_heap.add_child(tuft)


func _dress(species: String) -> void:
	if sheep != null:
		sheep.queue_free()
	sheep = Critter.new()
	sheep.species = species
	sheep.variant = 0
	add_child(sheep)


## A small curly tuft of wool.
func _tuft() -> MeshInstance3D:
	var it := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.09
	ball.radial_segments = 9
	ball.rings = 5
	it.mesh = ball
	it.material_override = Mat.pair(WOOL)
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it


func is_bare() -> bool:
	return sheep.species == "shorn_sheep"


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	return maxf(at.length() - 0.35, 0.02) if not is_bare() and at.length() < 1.7 else INF


func prompt() -> String:
	if busy:
		return "[E]  Keritse" if _ends < 0.0 and _snips < 3 and time > _walk else ""
	return "[E]  Keritse Pilvi"


func interact(_who: Node) -> void:
	if busy:
		if _ends < 0.0 and time > _walk + 0.2 and _beat > 0.2:
			_snip()
		return
	begin()
	_snips = 0
	_beat = 9.0
	_ends = -1.0
	_taken = false
	sheep.mood = ""
	_walk = walk_time(PLACE) + 0.15
	_tool = _shears()
	add_child(_tool)
	show_round(func() -> Array: return [Vector3(-0.15, 0.05, -0.05), 14.0, 1.95, 0.85, Vector3(0.0, 0.36, 0.0)], 1.2)


## Old iron shears: two blades and a bow.
func _shears() -> Node3D:
	var node := Node3D.new()
	var iron := Mat.pair([Color("8f9aa0"), Color("5f6a72")])
	for s: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.name = "L" if s < 0.0 else "R"
		half.position = Vector3(0.0, 0.0, 0.05)
		Build.box(half, Vector3(0.018, 0.006, 0.12), iron, Vector3(s * 0.010, 0.0, -0.09), Vector3(0.0, s * 3.0, 0.0))
		Build.box(half, Vector3(0.010, 0.010, 0.09), Mat.pair(Pal.RED), Vector3(s * 0.020, 0.0, 0.0), Vector3(0.0, -s * 8.0, 0.0))
		node.add_child(half)
	return node


## Where the shears are at work: along its side from behind to its neck.
func _spot(i: int) -> Vector3:
	var k := i / float(SNIPS - 1)
	return Vector3(-0.27 + 0.05 * absf(k - 0.5), 0.36 + 0.10 * sin(k * 5.0), lerpf(0.20, -0.22, k))


func _snip() -> void:
	_beat = 0.0
	Sfx.play("snip", -4.0, randf_range(0.92, 1.1))
	var tuft := _tuft()
	add_child(tuft)
	tuft.position = _spot(_snips)
	tuft.scale = Vector3.ONE * 1.25
	var n := _snips
	fly(tuft, BASKET + Vector3(0.0, 0.18, 0.0), 0.45, 0.45, func() -> void:
		tuft.queue_free()
		if n < _heap.get_child_count():
			(_heap.get_child(n) as Node3D).visible = true
			Sfx.play("pop", -15.0, 0.9 + n * 0.08), 1.0)
	puff(_spot(_snips), WOOL, 3, 0.16, 0.5)
	_snips += 1
	if _snips == 3:
		Sfx.play("bleat", -8.0, 1.05)
	if _snips >= SNIPS:
		_ends = 0.0


func _act(delta: float) -> void:
	var here := Transform3D(Basis.looking_at(Vector3(1.0, 0.0, 0.0), Vector3.UP), PLACE)
	if time < _walk:
		walk_to(here, time / _walk, delta)
		_tool.visible = false
		return
	_tool.visible = _ends < 0.5
	_beat += delta
	seat.transform = seat.transform.interpolate_with(here, 1.0 - exp(-9.0 * delta))
	if _ends < 0.0:
		if time > _walk + 0.5 and not Game.input_blocked() and Input.is_action_just_pressed("jump"):
			let_go(global_basis * Vector3(-1.3, 1.6, 0.0))
			return
		crouch(0.45, 0.32)
		body.goal[Puppet.LEAN] = -0.30
		var to := _spot(mini(_snips, SNIPS - 1))
		var open := clampf(_beat / 0.18, 0.0, 1.0)
		var at := to + Vector3(-0.10, 0.0, 0.0) + Vector3(-0.03, 0.0, 0.0) * sin(clampf(_beat / 0.25, 0.0, 1.0) * PI)
		_tool.position = _tool.position.lerp(at, 1.0 - exp(-14.0 * delta)) if time > _walk + 0.05 else at
		_tool.basis = Basis.looking_at(Vector3(1.0, 0.1, -0.25), Vector3.UP)
		for s: float in [-1.0, 1.0]:
			(_tool.get_node("L" if s < 0.0 else "R") as Node3D).rotation.y = -s * 0.22 * open
		hold(1.0, _tool.position + Vector3(-0.05, 0.0, 0.0))
		hold(-1.0, Vector3(-0.27, 0.46, _tool.position.z + 0.16))
		sheep.own.stroked = 0.6
		body.head_goal = Vector3(0.05, 0.0, 0.0)
		return
	_ends += delta
	var e := _ends
	if e >= 0.25 and not is_bare():
		# All of it falls off at once.
		_dress("shorn_sheep")
		_bare_since = Time.get_ticks_msec() / 1000.0
		Sfx.play("foomp", -4.0, 1.2)
		puff(Vector3(0.0, 0.35, 0.0), WOOL, 16, 0.6, 0.8)
		puff(Vector3(0.0, 0.5, 0.0), WOOL, 9, 0.35, 0.9)
	if e > 0.55 and e - delta <= 0.55:
		sheep.own.begin(sheep.own.happy)
		Sfx.play("bleat", -5.0, 1.35)
	body.want([0.0, 0.0, 0.05, 0.05, 1.9 if e > 0.3 else 0.4, 1.9 if e > 0.3 else 0.4, 0.5, 0.5, 0.5, 0.5, 0.06, 0.06])
	body.up_goal = 0.0
	body.laugh = true
	if e > 1.0 and not _taken:
		_taken = true
		Game.add("wool", 1)
		News.helped("wool")
		Game.save_game()
		Sfx.play("sparkle", -8.0)
		Wildlife.heart(world, global_transform * Vector3(0.0, 1.05, -0.2), global_basis.y)
	if e > 2.1:
		let_go(global_basis * Vector3(-0.3, 0.0, 0.0))


func _stopped() -> void:
	if is_instance_valid(_tool):
		_tool.queue_free()
	body.up_goal = 0.0
	sheep.own.stroked = 0.0
	for tuft in _heap.get_children():
		tuft.visible = false


func _process(delta: float) -> void:
	super._process(delta)
	var girl: Vector3 = world.player.global_position
	var away := girl.distance_squared_to(global_position)
	sheep.watching = away < 36.0 and not busy
	if sheep.watching:
		sheep.watch_point = girl + global_basis.y * 0.8
	if is_bare() and not busy and Time.get_ticks_msec() / 1000.0 - _bare_since > GROWS_BACK * (0.4 if away > 900.0 else 1.0):
		_dress("sheep")
		if away < 100.0:
			Sfx.play("foomp", -9.0, 1.5)
			puff(Vector3(0.0, 0.4, 0.0), WOOL, 10, 0.4, 0.6)
