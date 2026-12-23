extends Node
## She strokes something that stays where it is: a cat in its basket, a cat on its tree, a big bear.
## Her palm goes to and fro over it, hearts rise and it purrs. It is over after a while, or as soon
## as she wants to walk.
##
##     Pat.start(who, func() -> Vector3: return the place in the world, true, hearts)   true: she kneels

const Stroking := preload("res://scripts/stroking.gd")
const KNEEL := -0.150
const LASTS := 4.2

var who: Node3D
var where: Callable
var kneels := true
var hearts: Node3D
var along := Vector3.RIGHT

var _time := 0.0
var _beat := 0
var _from := Vector3.ZERO


static func start(her: Node3D, spot: Callable, down: bool, rising: Node3D = null) -> void:
	if her.get_node_or_null("Pat") != null:
		return
	var it: Node = (load("res://scripts/home/goods/pat.gd") as GDScript).new()
	it.name = "Pat"
	it.who = her
	it.where = spot
	it.kneels = down
	it.hearts = rising
	her.add_child(it)


func _ready() -> void:
	_from = who.global_position
	var way: Vector3 = where.call() - who.global_position
	way -= who.global_basis.y * way.dot(who.global_basis.y)
	if way.length() > 0.05:
		who.facing = way.normalized()
	who.girl.pose_as(_pose, 0.35)
	Sfx.paws("cat_purr", -9.0)


func _process(delta: float) -> void:
	_time += delta
	if int(_time / 1.4) > _beat:
		_beat += 1
		if _time < LASTS - 0.4:
			Sfx.paws("cat_purr", -10.0, randf_range(0.95, 1.05))
		if hearts != null:
			hearts.fling(hearts.global_transform.affine_inverse() * (where.call() + who.global_basis.y * 0.16), 0.9)
	if _time > LASTS or not is_instance_valid(who) or who.riding or who.velocity.length() > 0.7 or who.global_position.distance_to(_from) > 0.2:
		if is_instance_valid(who) and who.girl._posture == Callable(self, "_pose"):
			who.girl.pose_as(Callable(), 0.3)
		queue_free()


func _pose(t: float, girl: Node3D) -> Dictionary:
	var place: Vector3 = where.call()
	var stroke := sin(t * 3.0)
	place += girl.global_basis.x * stroke * 0.085 + girl.global_basis.y * (0.02 + 0.015 * cos(t * 6.0))
	var up := KNEEL if kneels else 0.0
	var lean := -0.30 if kneels else -0.08
	var arm: Array = Stroking.arm_to(girl, place, 1.0, lean, up)
	var at: Vector3 = girl.global_transform.affine_inverse() * place
	var legs := [0.16, 0.16, 1.62, 1.62] if kneels else [0.0, 0.0, 0.0, 0.0]
	return {"pose": legs + [0.35 if kneels else 0.12, arm[0], 0.08, arm[1], 0.75 if kneels else 0.2, arm[2], 0.08, lean], "up": up, "turn": Vector3.ZERO,
			"head": Vector3(clampf((at.y - 0.80 - up) * 0.9, -0.40, 0.35), clampf(-at.x * 0.5, -0.4, 0.4), 0.09 * stroke), "eyes": 1.0 if fmod(t, 2.8) > 1.9 else 0.0, "laugh": t > 0.6, "tail": 0.8}
