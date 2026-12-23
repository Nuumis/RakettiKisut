extends "res://scripts/playground/act.gd"
## The playhouse, a crooked little house with the ears of a cat. She crawls in at the round door and plays
## peekaboo: at every press she ducks and pops up somewhere else, at a window, at the door or through the hole
## in the roof. A kitten lives in it, looks out also when nobody is there, and plays along.

const BusyCat := preload("res://scripts/busy_cat.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum {WALK, CRAWL, DUCK, PEEK, OUT}
enum {WINDOW, ROOF, DOOR, BACK}

const HIP := 0.29
const LOW := 0.20             # how high her hips are when she is on all fours
const GATE := Vector3(-0.20, 0.0, -1.42)
## Where the kitten sits to look out, and which way it looks (radians).
const CAT := {WINDOW: [Vector3(0.45, 0.42, -0.44), 0.0], ROOF: [Vector3(0.34, 1.12, -0.05), -0.8], DOOR: [Vector3(-0.20, 0.03, -0.60), 0.0], BACK: [Vector3(0.10, 0.38, 0.44), PI]}
const POSES := {
	WINDOW: [0.0, 0.0, 0.1, 0.1, 1.1, 1.1, 0.3, 0.3, 0.9, 0.9, 0.1, -0.10],
	ROOF: [0.0, 0.0, 0.1, 0.1, 0.3, 0.3, 2.2, 2.2, 0.35, 0.35, 0.1, 0.04],
	DOOR: [1.40, 1.40, 1.5, 1.5, 1.6, 1.6, 0.2, 0.2, 0.2, 0.2, 0.14, 0.0],
	BACK: [0.0, 0.0, 0.1, 0.1, 1.1, 1.1, 0.3, 0.3, 0.9, 0.9, 0.1, -0.10],
}

var kitten: Node3D
var hole := WINDOW            # where she looks out

var _phase := WALK
var _since := 0.0
var _walk := 0.5
var _to := WINDOW
var _stick := 0.0
var _seat_of_kitten: Node3D
var _cat_hole := WINDOW
var _cat_to := WINDOW
var _cat_up := 1.0
var _cat_wait := 6.0


func _ready() -> void:
	add_to_group("interactable")
	_seat_of_kitten = Node3D.new()
	add_child(_seat_of_kitten)
	kitten = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"seat": _seat_of_kitten, "moves": true, "work": "", "also": ["sit"], "pet": false,
			"coat": {"build": "kitten", "fur": [Color("f6c79a"), Color("c98f73")], "belly": [Color("fff4e2"), Color("dcc6c4")], "socks": [Color("fff4e2"), Color("dcc6c4")], "stripes": [Color("e39a63"), Color("b26f55")], "bib": 0.8}})
	_set_cat()


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	if absf(at.y) > 1.2:
		return INF
	return minf(Vector2(at.x - GATE.x, at.z - GATE.z).length(), maxf(0.0, Vector2(at.x, at.z).length() - 0.6) + 0.3)


func prompt() -> String:
	return "[E]  Kurkista majaan" if not busy else ("[E]  Kurkista muualta" if _phase == PEEK else "")


func interact(_who: Node) -> void:
	if not busy:
		begin()
		_stick = 0.0
		hole = WINDOW
		_to = WINDOW
		_walk = walk_time(GATE) + 0.25 * absf(wrapf(atan2(seat.position.x, -seat.position.z), -PI, PI))
		_next(WALK)
		Sfx.play("blip", -12.0)
		show_round(_shot, 1.3)
	elif _phase == PEEK and _since > 0.3:
		var others := [WINDOW, ROOF, DOOR, BACK]
		others.erase(hole)
		_to = others[randi() % 3]
		_duck()


func _duck() -> void:
	_next(DUCK)
	Sfx.play("whoosh", -17.0, 1.3)


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


func _physics_process(delta: float) -> void:
	if not busy and player().global_position.distance_squared_to(global_position) > 500.0:
		return
	_move_cat(delta)
	super(delta)


## She lies, or kneels: her hips are here, and she is bent forward so much.
func _on_all_fours(hips: Vector3, facing: Basis, bent: float) -> Transform3D:
	var turned := facing * Basis(Vector3.RIGHT, -bent)
	return Transform3D(turned, hips - turned * Vector3(0.0, HIP, 0.0))


func _place(at: int) -> Transform3D:
	match at:
		WINDOW: return Transform3D(Basis.IDENTITY, Vector3(0.45, -0.15, -0.47))
		ROOF: return Transform3D(Basis(Vector3.UP, -0.75), Vector3(0.33, 0.90, -0.06))
		BACK: return Transform3D(Basis(Vector3.UP, PI), Vector3(0.10, -0.18, 0.47))
	return _on_all_fours(Vector3(-0.20, LOW, -0.27), Basis.IDENTITY, 1.28)


## Where she is out of sight below, or behind, that hole.
func _hidden(at: int) -> Vector3:
	match at:
		WINDOW: return Vector3(-0.10, -0.40, 0.22)
		ROOF: return Vector3(0.0, -0.90, 0.0)
		BACK: return Vector3(0.0, -0.40, -0.22)
	return Vector3(0.0, 0.0, 0.52)


func _act(delta: float) -> void:
	_since += delta
	match _phase:
		WALK:
			walk_round(GATE, Basis(Vector3.UP, PI), 1.34, time / _walk, delta)
			if time >= _walk:
				_from = seat.transform
				_next(CRAWL)
		CRAWL:
			_crawl(_since / 1.25, GATE, Vector3(-0.20, 0.0, 0.12), Basis(Vector3.UP, PI))
			if _since >= 1.25:
				_appear()
		DUCK:
			var k := clampf(_since / 0.17, 0.0, 1.0)
			seat.transform = _place(hole).translated(_hidden(hole) * smoothstep(0.0, 1.0, k))
			if k >= 1.0:
				hole = _to
				_appear()
		PEEK:
			_peek()
			_leave_if_she_wants(delta)
		OUT:
			# Out at the door, head first, and up on her feet.
			_crawl(1.0 - _since / 1.15, GATE + Vector3(0.0, 0.0, 0.06), Vector3(-0.20, 0.0, 0.10), Basis.IDENTITY)
			if _since >= 1.15:
				let_go(Vector3.ZERO, 0.26)


## `k` from 0, on her feet at `from`, to 1, on all fours inside at `to`.
func _crawl(k: float, from: Vector3, to: Vector3, facing: Basis) -> void:
	k = clampf(k, 0.0, 1.0)
	var down := smoothstep(0.0, 0.34, k)
	var on := smoothstep(0.18, 1.0, k)
	var hips := from.lerp(to, on)
	hips.y = lerpf(HIP, LOW, down) + 0.012 * absf(sin(on * 14.0))
	seat.transform = _on_all_fours(hips, facing, 1.30 * down)
	var s := sin(on * 14.0) * 0.34 * down
	body.want([1.40 * down + s, 1.40 * down - s, 1.5 * down, 1.5 * down, 1.55 * down - s, 1.55 * down + s, 0.2, 0.2, 0.2, 0.2, 0.14, 0.0])
	body.head_goal = Vector3(0.95 * down, 0.0, 0.0)


func _appear() -> void:
	_next(PEEK)
	body.start(POSES[hole])
	seat.transform = _place(hole).translated(_hidden(hole))
	Sfx.play("boing", -15.0, randf_range(1.45, 1.7))
	if hole == ROOF:
		Puffs.stars(player(), global_transform * Vector3(0.36, 1.95, -0.06), global_basis.y.normalized())
	# The kitten looks out somewhere else, on the same side of the house.
	var free := [WINDOW, ROOF, DOOR] if hole != BACK else [ROOF]
	free.erase(hole)
	_cat_to = free[randi() % free.size()]


func _peek() -> void:
	var k := clampf(_since / 0.26, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - k, 3.0) + 0.10 * sin(k * PI)
	seat.transform = _place(hole).translated(_hidden(hole) * (1.0 - out))
	var pose: Array = POSES[hole].duplicate()
	var look := sin(_since * 1.7)
	if hole == ROOF:
		# "Here I am!"
		var wave := sin(_since * 9.0) * 0.28 * (1.0 - smoothstep(1.2, 1.8, _since))
		pose[6] += wave
		pose[7] -= wave
		if _since > 1.6:
			pose[6] = 0.9
			pose[7] = 0.9
	body.want(pose)
	body.head_goal = Vector3((0.95 if hole == DOOR else 0.02), 0.20 * look, 0.10 * sin(_since * 2.3))
	body.laugh = _since > 0.1 and _since < 2.2
	body.eyes_goal = 1.0 if _since > 0.5 and _since < 1.0 else 0.0
	if hole == WINDOW:
		for side: float in [-1.0, 1.0]:
			hold(side, Vector3(0.45 + 0.125 * side, 0.525, -0.70))
	elif hole == BACK:
		for side: float in [-1.0, 1.0]:
			hold(side, Vector3(0.10 - 0.14 * side, 0.455, 0.70))
	elif hole == DOOR:
		for side: float in [-1.0, 1.0]:
			hold(side, Vector3(-0.20 + 0.15 * side, 0.03, -0.80))


func _leave_if_she_wants(delta: float) -> void:
	if Game.input_blocked():
		return
	var wish := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5
	_stick = _stick + delta if wish and _since > 0.3 else 0.0
	if Input.is_action_just_pressed("jump") or _stick > 0.25:
		Sfx.play("whoosh", -16.0, 1.2)
		hole = DOOR
		_next(OUT)


# ------------------------------------------------------------ the kitten

func _move_cat(delta: float) -> void:
	if not busy:
		_cat_wait -= delta
		if _cat_wait <= 0.0:
			_cat_wait = randf_range(5.0, 11.0)
			_cat_to = [WINDOW, ROOF, DOOR][randi() % 3]
	elif _phase in [CRAWL, OUT] and _cat_hole == DOOR:
		_cat_to = ROOF  # (out of her way)
	if _cat_to != _cat_hole:
		_cat_up = move_toward(_cat_up, 0.0, delta * 5.0)
		if _cat_up <= 0.0:
			_cat_hole = _cat_to
	elif _cat_up < 1.0:
		_cat_up = move_toward(_cat_up, 1.0, delta * 3.6)
	else:
		return
	_set_cat()


func _set_cat() -> void:
	var spot: Array = CAT[_cat_hole]
	var up := _cat_up * _cat_up * (3.0 - 2.0 * _cat_up) + 0.08 * sin(_cat_up * PI)
	_seat_of_kitten.transform = Transform3D(Basis(Vector3.UP, spot[1]), (spot[0] as Vector3) + _hidden(_cat_hole) * 0.8 * (1.0 - up))


func _shot() -> Array:
	if _phase in [PEEK, DUCK]:
		match _to if _phase == DUCK else hole:
			ROOF: return [Vector3(0.12, 1.08, -0.05), 40.0, 2.35, 0.75, Vector3(0.0, 0.10, 0.0)]
			BACK: return [Vector3(0.05, 0.72, 0.1), 158.0, 2.1, 0.45, Vector3(0.0, 0.06, 0.0)]
	return [Vector3(0.05, 0.72, -0.1), 14.0, 2.3, 0.45, Vector3(0.0, 0.06, 0.0)]
