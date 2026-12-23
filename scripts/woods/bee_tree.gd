extends Node3D
## The old linden of the bees. They go in and out all day. When she asks nicely they stop, dance for her in the air, and let honey
## drip into her jar; it takes them a while to make more.

const Nature := preload("res://scripts/nature.gd")
const Painted := preload("res://scripts/painted.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Gesture := preload("res://scripts/woods/gesture.gd")

const MANY := 16
const DANCE := 4.6
const REST := 200.0

var world
var _bees: MultiMesh
var _wings: MultiMesh
var _time := 0.0
var _dance := 0.0
var _rest := 0.0
var _much := 0.0
var _hole := Vector3.ZERO
var _drop: MeshInstance3D


func _ready() -> void:
	add_to_group("interactable")
	add_child(Nature.shape("woods_beetree"))
	Gesture.solid(self, 0.58, 3.5)
	_hole = Nature.mark("woods_beetree", "hole")
	var paint := Painted.new()
	for it: Array in [[0.026, 0.030, false], [0.0, 0.034, true], [-0.026, 0.028, false], [0.048, 0.020, true]]:
		paint.put(Painted.ball(it[1], 7, 5), Vector3(0.0, 0.0, it[0]), [Color("4b342a"), Color("33221f")] if it[2] else [Color("ffc944"), Color("d48e2c")])
	paint.put(Painted.ball(0.021, 7, 5), Vector3(0.0, 0.002, -0.055), [Color("4b342a"), Color("33221f")])
	_bees = _many(paint.shown())
	var wing := Painted.new()
	for side: float in [-1.0, 1.0]:
		wing.put(Painted.plate([Vector2(0.0, 0.0), Vector2(0.022, 0.030), Vector2(0.018, 0.062), Vector2(-0.004, 0.066), Vector2(-0.014, 0.034)], 0.002), Vector3(side * 0.008, 0.026, -0.004), [Color("f6fbff"), Color("cfdcec")], Vector3(52.0, 0.0, -side * 58.0))
	_wings = _many(wing.shown())


func _many(one: MeshInstance3D) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = one.mesh
	many.instance_count = MANY
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = one.material_override if one.material_override != null else one.mesh.surface_get_material(0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 24.0
	node.custom_aabb = AABB(Vector3(-3.0, -0.5, -4.0), Vector3(6.0, 5.0, 7.0))
	add_child(node)
	one.free()
	return many


func reach_distance(from: Vector3) -> float:
	var away := from.distance_to(to_global(Vector3(0.0, 0.0, -0.95)))
	return away if away < 1.5 and _dance <= 0.0 else INF


func prompt() -> String:
	return "[E]  Pyydä hunajaa"


func interact(_who: Node) -> void:
	_dance = DANCE
	Gesture.look_on(world.player, self, Vector3(2.5, 1.2, -2.6), Vector3(0.0, 1.0, -0.7), DANCE + 0.8)
	world.player.face_toward(global_position.normalized())
	Gesture.gesture(world.player, func(t: float, _girl: Node3D) -> Dictionary:
		# A small bow, and then she sways with them.
		var bow := sin(clampf(t / 0.9, 0.0, 1.0) * PI)
		var sway := sin(t * 4.2) * smoothstep(0.9, 1.4, t)
		return {"pose": [0.0, 0.0, 0.05 + 0.2 * maxf(sway, 0.0), 0.05 + 0.2 * maxf(-sway, 0.0), 0.3 + 0.9 * absf(sway), 0.3 + 0.9 * absf(sway), 0.5, 0.5, 0.8, 0.8, 0.06, -0.55 * bow], "head": Vector3(0.12 * (1.0 - bow), 0.0, 0.16 * sway), "laugh": t > 1.2}, DANCE - 0.3)
	Sfx.play("cat_purr", -13.0, 2.1)
	get_tree().create_timer(DANCE - 0.7).timeout.connect(_give)


func _give() -> void:
	if _rest <= 0.0:
		_rest = REST
		Game.add("honey")
		Game.changed.emit()
		Sfx.play("plop", -5.0, 0.8)
		Puffs.stars(self, to_global(_hole + Vector3(0.0, -0.5, -0.3)), global_basis.y)
		world.player.girl.celebrate()
	else:
		Sfx.play("chirp", -14.0, 1.6)


func _process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if world.player.global_position.distance_to(global_position) > 24.0:
		return
	_dance = maxf(_dance - delta, 0.0)
	_much = move_toward(_much, 1.0 if _dance > 0.6 else 0.0, delta * 1.3)
	_time += delta * (1.0 + _much * 0.7)
	for i in MANY:
		var now := _place(i, _time)
		var soon := _place(i, _time + 0.05)
		var way := soon - now
		var frame := Basis.looking_at(way.normalized() if way.length() > 0.001 else Vector3.FORWARD, Vector3.UP)
		_bees.set_instance_transform(i, Transform3D(frame, now))
		_wings.set_instance_transform(i, Transform3D(frame.scaled_local(Vector3(1.0 + 0.3 * sin(_time * 70.0 + i), 1.0, 1.0)), now))


## Out of the hole, round about in the air, and home again; or the figure of eight they dance.
func _place(i: int, t: float) -> Vector3:
	var a := t * (0.55 + 0.06 * (i % 5)) + i * TAU / MANY * 3.0
	var out := 0.5 - 0.5 * cos(a)
	var free := _hole + Vector3(sin(a * 1.7 + i) * 1.1 * out, 0.12 * sin(t * 5.0 + i * 2.0) + (sin(a * 0.9 + i * 1.3) * 0.6 + 0.2) * out, -0.02 - (0.35 + 0.16 * (i % 6)) * out)
	var b := t * 1.5 + i * TAU / MANY
	var eight := Vector3(sin(b) * 0.62, 1.30 + 0.30 * sin(b * 2.0), -1.30 + 0.10 * cos(b))
	return free.lerp(eight, smoothstep(0.0, 1.0, _much))
