extends Node3D
## The den of the bear cub Mesi, a cave under a boulder. It is shy: it looks out when she is quiet, comes a little nearer each time
## she stands or sits still, and hides when she runs. Berries help. When it has got to know her it plays with her and
## goes about in the forest with her; it remembers her the next time too (Game.extra.mesi).
## This node is where the den stands, its door toward -Z.

const Critter := preload("res://scripts/critter.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const Nature := preload("res://scripts/nature.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Props := preload("res://scripts/props.gd")
const Eating := preload("res://scripts/eating.gd")

const BERRIES := ["blueberry", "lingonberry", "raspberry", "strawberry", "honey"]
const FRIEND := 4                  # it trusts her quite when it has come so near
const STEPS := [0.95, 1.7, 2.6, 3.4, 4.2]   # how far from the middle of the cave it comes
const PATIENCE := 3.2              # seconds of quiet for a step
const HOME_RANGE := 20.0           # it does not go further from the den than this

enum {HIDING, PEEPING, BY_HAND, WITH_HER, PLAYING, GOING_HOME}

var world
var cub: Node3D
var trust := 0

var _doing := HIDING
var _time := 0.0
var _quiet := 0.0
var _dir := Vector3.UP
var _facing := Vector3.FORWARD
var _speed := 0.0
var _play := 0
var _goal := Vector3.UP
var _yawn := 9.0
var _pets := 0
var _stuck := 0.0
var _beast: Wildlife.Beast        # the cub, as wildlife.gd knows an animal that she feeds or strokes
var _ate := ""
var _eaten := false


func _ready() -> void:
	add_to_group("interactable")
	add_child(Nature.shape("woods_den"))
	var body := StaticBody3D.new()
	body.collision_mask = 0
	for it: Array in [[Vector3(-1.35, 0.7, 0.35), Vector3(1.1, 1.6, 2.4)], [Vector3(1.15, 0.7, 0.35), Vector3(1.1, 1.6, 2.4)], [Vector3(-0.1, 1.75, 0.5), Vector3(3.2, 0.9, 2.6)], [Vector3(-0.1, 0.8, 1.5), Vector3(3.2, 1.8, 1.4)]]:
		var part := CollisionShape3D.new()
		part.shape = BoxShape3D.new()
		part.shape.size = it[1]
		part.position = it[0]
		body.add_child(part)
	add_child(body)
	trust = clampi(int(Game.extra.get("mesi", 0)), 0, FRIEND)
	cub = Critter.new()
	cub.species = "bear" if ResourceLoader.exists("res://scripts/critters/bear.gd") else "capybara"  # (elaimet1 makes the bear)
	cub.scale = Vector3.ONE * (1.0 if cub.species == "bear" else 0.8)
	cub.top_level = true
	add_child(cub)
	_set_place(_spot(0.1))
	_facing = _ahead()


func _ahead() -> Vector3:
	return -global_basis.z


## A place before the door, so many metres from the middle of the cave.
func _spot(out: float) -> Vector3:
	return to_global(Vector3(-0.12, 0.0, -out)).normalized()


func _set_place(dir: Vector3) -> void:
	_dir = dir
	cub.global_position = world.planet.ground_point(dir)


func _has_berries() -> String:
	for id: String in BERRIES:
		if Game.count(id) > 0:
			return id
	return ""


# ------------------------------------------------------------ the button

func reach_distance(from: Vector3) -> float:
	if _doing == HIDING or _doing == BY_HAND or _doing == GOING_HOME or not cub.visible:
		return INF
	var away := from.distance_to(cub.global_position)
	if trust >= FRIEND:
		return maxf(away - 0.3, 0.1) if away < 1.6 else INF
	return away * 0.7 if away < 3.2 and _has_berries() != "" else INF


func prompt() -> String:
	if trust < FRIEND:
		return "[E]  Tarjoa marjoja"
	return "[E]  Silitä Mesiä" if _pets % 3 < 2 else "[E]  Leiki Mesin kanssa"


func interact(_who: Node) -> void:
	if trust < FRIEND:
		var id := _has_berries()
		if id == "":
			return
		_by_hand(id)
		return
	_pets += 1
	if _pets % 3 == 0:
		_play = 7
		_doing = PLAYING
		_goal = _dir
		_time = 0.0
		cub.wiggle()
		Sfx.play("squeak", -10.0, 0.8)
		return
	_by_hand("")


## She feeds it or strokes it as she does every animal: wildlife.gd leads both of them until it is over.
func _by_hand(food: String) -> void:
	if _beast == null:
		_beast = Wildlife.Beast.new()
		_beast.body = cub
		_beast.kind = cub.species
		_beast.size = 0.5
		_beast.called = "home/bear/den/0"
	_beast.home = _dir
	_beast.place = _dir
	_beast.facing = _facing
	_ate = food
	_eaten = false
	_doing = BY_HAND
	_time = 0.0
	if food != "":
		world.wildlife.feed(_beast, food)
	else:
		world.wildlife.pet(_beast)


func _learn(more: int) -> void:
	trust = clampi(trust + more, 0, FRIEND)
	Game.extra["mesi"] = trust
	if trust >= FRIEND:
		Game.save_game()


# ------------------------------------------------------------ what it does

func _process(delta: float) -> void:
	var player: Node3D = world.player
	var here: Vector3 = player.global_position
	var from_den := here.distance_to(global_position)
	var away: bool = from_den > 45.0 or world.space.here != world or player.indoors
	cub.visible = not away
	if away:
		if _doing != HIDING:
			_doing = HIDING
			_set_place(_spot(0.1))
		return
	delta = minf(delta, 0.05)
	_time += delta
	var up := here.normalized()
	var pace: float = (player.velocity - up * player.velocity.dot(up)).length()
	var near := here.distance_to(cub.global_position)
	_quiet = _quiet + delta if pace < 0.6 else 0.0
	cub.watching = near < 9.0
	cub.watch_point = here + up * 0.75
	match _doing:
		HIDING:
			cub.mood = "sit"
			if from_den < 12.0 and from_den > 1.9 and pace < 5.0 and _time > 1.2:
				_doing = PEEPING
				_time = 0.0
		PEEPING:
			_peep(delta, pace, near, from_den)
		BY_HAND:
			_follow_hand(near)
		WITH_HER:
			_go_with(delta, here, near)
		PLAYING:
			_romp(delta, here, near)
		GOING_HOME:
			cub.mood = ""
			if _walk(delta, _spot(1.0), 3.0) < 0.4:
				_doing = HIDING if trust < FRIEND else PEEPING
				_time = 0.0


## It looks out of the cave, and if all is quiet it comes a step nearer to her.
func _peep(delta: float, pace: float, near: float, from_den: float) -> void:
	if trust < FRIEND and (pace > 6.0 and near < 6.0 or near < 0.95 and pace > 2.0):
		# Whoops, back in!
		if _walk(delta, _spot(0.1), 4.2) < 0.15:
			_doing = HIDING
			_time = -2.0
			_quiet = 0.0
		return
	if from_den > 14.0:
		_doing = GOING_HOME
		return
	var step := STEPS[mini(trust, STEPS.size() - 1)] as float
	if trust >= FRIEND:
		if near < 5.0 or from_den < 6.0:
			_doing = WITH_HER
			Sfx.play("squeak", -12.0, 0.75)
			cub.wiggle()
			return
	# Never closer than an arm's length from where she stands.
	var player_out: float = -to_local(world.player.global_position).z
	step = minf(step, maxf(player_out - 1.1, 0.95)) if player_out > 0.0 else step
	var left := _walk(delta, _spot(step), 0.9)
	if left < 0.12:
		cub.mood = "alert" if fmod(_time, 9.0) < 5.0 else "sit"
		if _quiet > PATIENCE and from_den < 8.0 and trust < FRIEND - 1:
			_quiet = 0.0
			_learn(1)
			cub.wiggle()
			Sfx.play("squeak", -16.0, 0.9)


## While she feeds or strokes it, and the moment after, when it shows how glad it is.
func _follow_hand(near: float) -> void:
	cub.watching = false
	var meal: Dictionary = world.wildlife._meal
	if not meal.is_empty() and meal["beast"] == _beast:
		_eaten = _eaten or bool(meal["eaten"])
		_dir = _beast.place
		_facing = _beast.facing
		_time = 0.0
		return
	cub.pace = 0.0
	if _time < 2.4 and near < 2.0:
		return
	_time = 0.0
	if _ate != "" and _eaten:
		_learn(2)
		if trust >= FRIEND:
			Sfx.play("sparkle", -8.0)
	_doing = WITH_HER if trust >= FRIEND else PEEPING


## A friend: it trots after her, sits down when she stops, and yawns.
func _go_with(delta: float, here: Vector3, near: float) -> void:
	if world.planet.arc(here.normalized(), global_position.normalized()) > HOME_RANGE or near > 15.0:
		_doing = GOING_HOME
		_time = 0.0
		return
	if near > 2.1 or cub.pace > 0.1 and near > 1.4:
		cub.mood = ""
		_walk(delta, here.normalized(), clampf((near - 0.9) * 1.8, 1.0, 6.4))
		return
	cub.pace = 0.0
	_speed = 0.0
	_turn_to(here, delta)
	_yawn -= delta
	cub.mood = "sit" if _quiet > 1.6 else ""
	if _yawn < 0.0:
		_yawn = randf_range(9.0, 20.0)
		cub.wiggle()


## It runs round her in rings, now this way and now that, stops, looks whether she comes, and is off again.
func _romp(delta: float, here: Vector3, near: float) -> void:
	cub.mood = ""
	if _play <= 0 or near > 9.0:
		_doing = WITH_HER
		_time = 0.0
		cub.wiggle()
		Wildlife.heart(world, cub.global_position + _dir * 0.75, _dir)
		return
	if _walk(delta, _goal, 5.2) < 0.4 or _time > 1.6:
		_time = 0.0
		_play -= 1
		var up := here.normalized()
		var out := (_dir - up * _dir.dot(up)).normalized().rotated(up, randf_range(0.9, 1.7) * (1.0 if _play > 3 else -1.0))
		_goal = (up + out * randf_range(2.0, 3.0) / world.planet.ground_radius).normalized()
		if _play % 2 == 0:
			Sfx.play("squeak", -14.0, randf_range(0.75, 0.95))


# ------------------------------------------------------------ its feet

## One step toward `to`; it goes round what is in its way. Gives back how far it still is.
func _walk(delta: float, to: Vector3, pace: float) -> float:
	var left: float = world.planet.arc(_dir, to)
	if left < 0.1:
		cub.pace = 0.0
		_speed = 0.0
		return left
	_speed = move_toward(_speed, minf(pace, left * 3.0 + 0.3), delta * 7.0)
	var want := (to - _dir * to.dot(_dir)).normalized()
	var way := want
	if left > 1.0:
		for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
			way = want.rotated(_dir, turn)
			var next: Vector3 = (_dir + way * 0.55 / world.planet.ground_radius).normalized()
			if _open(next):
				break
	var was := _facing
	_facing = _facing - _dir * _facing.dot(_dir)
	_facing = _facing.slerp(way, 1.0 - exp(-delta * 8.0)).normalized()
	cub.turning = _facing.signed_angle_to(was, _dir) / maxf(delta, 0.001) * -1.0
	_set_place((_dir + _facing * _speed * delta / world.planet.ground_radius).normalized())
	cub.global_basis = _upright()
	cub.pace = _speed
	return left


func _open(dir: Vector3) -> bool:
	if world.planet.water_depth(dir) > 0.15:
		return false
	return not world.is_taken(dir) or world.planet.arc(dir, global_position.normalized()) < 2.6


func _turn_to(place: Vector3, delta: float) -> void:
	var way := place - cub.global_position
	way = (way - _dir * way.dot(_dir)).normalized()
	_facing = _facing.slerp(way, 1.0 - exp(-delta * 5.0)).normalized()
	cub.global_basis = _upright()


func _upright() -> Basis:
	var ahead := (_facing - _dir * _facing.dot(_dir)).normalized()
	return Basis.looking_at(ahead, _dir).scaled(cub.scale)
