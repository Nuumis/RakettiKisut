extends Node3D
## A grown-up cat person: made of the hero's own model (girl.gd), but taller and with a smaller head. They are at work and
## look at the child when she comes near. Santtu and Jenni of Piilo are two of them (shop_piilo.gd).
##
##     var jenni := CatPerson.new()
##     jenni.look = {"kind": "girl", "hair": "ponytail", ...}       # see look.gd; "own" is what they wear
##     jenni.tall = 1.42                                            # against the child's 1.0
##     jenni.work = "till"                                          # till, hang or stand
##     jenni.player = world.player
##     add_child(jenni)                                             # stands on the floor and looks toward -Z
##
## StoryCat takes one as its `model`: then she can talk to them.

const Girl := preload("res://scripts/girl.gd")
const Look := preload("res://scripts/look.gd")

## Further away than this they neither move nor are seen (metres).
const AWAKE := 24.0
## They look at her when she is nearer than this.
const NOTICE := 6.0

var look := {}
var wearing := {}
var tall := 1.3
## How big the head is against the child's.
var head := 0.84
var work := "stand"
var player: Node3D
## What is in the right hand (a garment on its hanger); it follows the hand.
var holds: Node3D

var girl: Node3D
var _time := randf() * 9.0
var _next_look := 0.0
var _awake := true
var _seen := 0.0       # how surely they look at her, 0 to 1
var _waving := -1.0
var _was_near := false
var _glad := -1.0


func _ready() -> void:
	girl = Girl.new()
	girl.look = Look.of(look)
	girl.only_rod = ""
	girl.on_floor = true
	girl.scale = Vector3.ONE * tall
	add_child(girl)
	girl.set_outfit(wearing)
	(girl.parts["head"] as Node3D).scale = Vector3.ONE * head
	girl.pose_as(_pose, 0.01)
	if holds != null:
		girl.hold_thing(holds)


## A hop of joy: something went well.
func rejoice() -> void:
	_glad = 0.0


## Puts something else (or nothing) in the hand.
func hold(thing: Node3D) -> void:
	holds = thing
	girl.hold_thing(thing)


func _process(delta: float) -> void:
	_time += delta
	_next_look -= delta
	if player == null:
		return
	var far := global_position.distance_to(player.global_position)
	if _next_look <= 0.0:
		_next_look = 0.4
		var awake := far < AWAKE and is_visible_in_tree()
		if awake != _awake:
			_awake = awake
			girl.visible = awake
			girl.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
	var near := far < NOTICE
	if near and not _was_near:
		_waving = 0.0
	_was_near = near if near else far < NOTICE + 3.0 and _was_near
	if _waving >= 0.0:
		_waving += delta
		if _waving > 1.9:
			_waving = -1.0
	if _glad >= 0.0:
		_glad += delta
		if _glad > 1.3:
			_glad = -1.0
	if holds != null:
		holds.global_basis = global_basis.orthonormalized() * Basis(Vector3.UP, 0.4)
	_seen = move_toward(_seen, 1.0 if near else 0.0, delta * 2.2)


func _pose(_t: float, _who: Node3D) -> Dictionary:
	var breath := sin(_time * 1.7)
	var pose: Array
	var turn := Vector3.ZERO
	var idle := Vector3(-0.05, 0.25 * sin(_time * 0.37), 0.0)
	match work:
		"till":
			# Hands on the counter; when nobody is there they type and fold.
			var busy := (1.0 - _seen) * maxf(0.0, sin(_time * 0.6))
			pose = [0.0, 0.0, 0.0, 0.0, 0.62 + 0.10 * sin(_time * 9.0) * busy, 0.62 - 0.10 * sin(_time * 9.0) * busy, 0.22, 0.22, 0.75, 0.75, 0.05, 0.05 + 0.03 * busy]
			idle = Vector3(-0.32 * busy, 0.3 * sin(_time * 0.37) * (1.0 - busy), 0.0)
		"hang":
			# A garment is held up and looked at: is it clean, and which size is it?
			var up := 0.5 + 0.5 * sin(_time * 0.8)
			pose = [0.0, 0.05, 0.0, 0.0, 0.35 + 0.5 * up, 1.05 + 0.45 * up, 0.25, 0.12, 0.95, 0.35, 0.06, 0.0]
			idle = Vector3(0.10 * up - 0.12, -0.12, 0.05 * sin(_time * 0.8))
		_:
			pose = [0.0, 0.0, 0.0, 0.0, -0.25, -0.25, 0.65, 0.65, 1.35, 1.35, 0.07, 0.0]
	pose[11] = float(pose[11]) + 0.012 * breath
	# Toward her: first the head, and what is left over the whole body does.
	var gaze := idle
	if player != null and _seen > 0.0:
		var to := to_local(player.global_position + global_basis.y.normalized() * 0.8) - Vector3(0.0, 0.85 * tall, 0.0)
		var side := atan2(-to.x, -to.z)
		var body := clampf(side, -0.7, 0.7) * 0.6
		turn.y = body * smoothstep(0.0, 1.0, _seen)
		gaze = idle.lerp(Vector3(clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.5, 0.3), clampf(side - body, -0.9, 0.9), 0.05 * sin(_time * 1.3)), smoothstep(0.0, 1.0, _seen))
	if _waving >= 0.0:
		var k := smoothstep(0.0, 0.25, _waving) * (1.0 - smoothstep(1.55, 1.9, _waving))
		var hand := 4 if holds != null else 5   # (the free one)
		pose[hand] = lerpf(pose[hand], 0.3, k)
		pose[hand + 2] = lerpf(pose[hand + 2], 2.35, k)
		pose[hand + 4] = lerpf(pose[hand + 4], 0.45 + 0.4 * sin(_waving * 12.0), k)
	var lift := 0.012 * absf(sin(_time * 0.9))
	if _glad >= 0.0:
		lift += 0.14 * absf(sin(_glad * 7.0)) * (1.0 - _glad / 1.3)
		if holds == null:
			pose[4] = 2.7
			pose[5] = 2.7
	return {"pose": pose, "turn": turn, "up": lift if _glad >= 0.0 else 0.0, "head": gaze, "laugh": _seen > 0.6, "tail": 0.35 + 0.5 * _seen, "gaze": Vector2.ZERO if _seen > 0.5 else null}
