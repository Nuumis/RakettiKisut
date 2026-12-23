extends "res://scripts/playground/act.gd"
## The brass bell on a post of the arch. She takes its cord with a real hand and pulls: it swings and rings, and one
## after the other the kittens of the playground look up from what they do and wave to her.
##
## Zero is where its arm sits on the post, 1.3 m above the ground; -Z is out of the playground.

const Timber := preload("res://scripts/playground/timber.gd")

const POST := 1.30            # how high it hangs
## Where she stands: the cord is by her right hand, and she looks in through the arch.
const STAND := Vector3(0.26, -POST - 0.012, -0.40)
const REACH := 0.24           # seconds: her hand goes up to the bead,
const PULL := 0.40            # pulls it,
const AWAY := 0.86            # and she is on her own again
const STIFF := 46.0

## Who waves: cats with greet() (busy_cat.gd, walking_cat.gd).
var friends: Array = []
var rung := 0
var balloon: Node3D

var _bell: Node3D
var _cord: Node3D             # it hangs down however the bell swings
var _bead := Vector3.ZERO
var _angle := 0.0
var _going := 0.0
var _since := 0.0
var _down := 0.0
var _pulls := false
var _rang := false


func _ready() -> void:
	add_to_group("interactable")
	_bell = Node3D.new()
	_bell.position = Timber.spot("playground_bell_arm", "hook")
	add_child(_bell)
	Timber.still(_bell, "playground_bell")
	_cord = Node3D.new()
	_cord.position = _bell.position
	add_child(_cord)
	Timber.still(_cord, "playground_bell_cord").visibility_range_end = 30.0
	_bead = Timber.spot("playground_bell_cord", "bead")
	set_process(false)


func reach_distance(from: Vector3) -> float:
	if busy or world.player.riding:
		return INF
	var at := to_local(from)
	return Vector2(at.x, at.z + 0.26).length() + 0.25 if at.y < 0.3 and at.y > -2.0 else INF


func prompt() -> String:
	return "[E]  Soita kelloa"


func interact(_who: Node) -> void:
	if busy:
		return
	begin()
	_since = 0.0
	_rang = false
	set_process(true)


func _act(delta: float) -> void:
	var there := walk_time(STAND)
	var on := Transform3D(Basis(Vector3.UP, PI), STAND)
	if time < there:
		walk_to(on, time / there, delta)
		return
	seat.transform = on
	_since += delta
	var up := smoothstep(0.0, REACH, _since)
	var pulled := smoothstep(REACH, PULL, _since)
	var over := smoothstep(PULL, PULL + 0.2, _since)
	body.want([0.0, 0.0, 0.03, 0.03, 0.10 - 0.35 * pulled * (1.0 - over), 2.6 * (1.0 - over), 0.17, 0.30, 0.16, 0.2, 0.0, 0.04 * up])
	body.up_goal = 0.045 * up - 0.085 * pulled + 0.04 * over
	body.head_goal = Vector3(0.24 * up - 0.10 * over, -0.42 * up + 0.42 * over, 0.0)
	body.laugh = _since > PULL - 0.05
	_pulls = _since > REACH and _since < PULL
	if _since > REACH * 0.35 and _since < PULL:
		hold(1.0, _cord.transform * _bead)
	if _since >= PULL and not _rang:
		_ring()
	if _since > AWAY:
		let_go(Vector3.ZERO)


func _stopped() -> void:
	_pulls = false
	body.laugh = false


func _ring() -> void:
	rung += 1
	_rang = true
	_going -= 5.4
	_clang(1.0)
	if balloon != null:
		balloon.nod(0.7)
	for k in friends.size():
		var friend: Node3D = friends[k]
		get_tree().create_timer(0.30 + 0.20 * k + randf() * 0.2).timeout.connect(func() -> void:
			if is_instance_valid(friend) and friend.is_visible_in_tree():
				friend.greet())


func _clang(how: float) -> void:
	Sfx.play("doorbell", -9.0 + 8.0 * (how - 1.0), 0.5 * randf_range(0.985, 1.015))


func _process(delta: float) -> void:
	_down = lerpf(_down, 1.0 if _pulls else 0.0, 1.0 - exp(-delta * (14.0 if _pulls else 22.0)))
	if _pulls:
		_angle = lerpf(_angle, 0.34, 1.0 - exp(-delta * 14.0))
		_going = 0.0
	else:
		var was := _going
		_going += (-STIFF * _angle - 1.5 * _going) * delta
		_angle += _going * delta
		if signf(was) != signf(_going) and absf(_angle) > 0.24:
			_clang(clampf(absf(_angle) * 0.9, 0.2, 0.8))
	_bell.rotation = Vector3(_angle, 0.0, _angle * 0.25)
	_cord.rotation = Vector3(-0.13 * _angle, 0.0, 0.10 * _angle)
	_cord.position.y = _bell.position.y - 0.085 * _down
	if not busy and absf(_angle) + absf(_going) < 0.02:
		set_process(false)
