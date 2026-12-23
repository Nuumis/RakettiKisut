extends "res://scripts/playground/act.gd"
## A spring rider: a painted snail, a rocket or a cat on a thick spring. She climbs on, takes the handles
## and rocks; a press as it turns makes it go deeper, until the nose nearly touches the ground, and with
## the stick she sways to the sides. Each of them answers in its own way when it goes well.

const Timber := preload("res://scripts/playground/timber.gd")
const Puffs := preload("res://scripts/puffs.gd")

enum {WALK, MOUNT, RIDE, OFF}

const NAMES := {"snail": "[E]  Keiku etanalla", "rocket": "[E]  Keiku raketilla", "cat": "[E]  Keiku kissalla"}
const STIFF := 40.0           # there and back in one second
const EASY := 0.15            # how deep she rocks by herself, and how deep at most (radians)
const MOST := 0.46
const MORE := 0.09

var kind := "snail"           # set before it is added
var tilt := 0.0               # + : its nose is up
var going := 0.0
var sway := 0.0
var swaying := 0.0
var animal: Node3D

var _phase := WALK
var _since := 0.0
var _walk := 0.3
var _aim := 0.0
var _kick := 0.0
var _stick := 0.0
var _side := 1.0
var _on: Vector3
var _grip: Vector3
var _bar: Vector3


func _ready() -> void:
	carries = true
	add_to_group("interactable")
	animal = Node3D.new()
	add_child(animal)
	var model := "playground_rider_" + kind
	Timber.still(animal, model)
	_on = Timber.spot(model, "seat")
	_grip = Timber.spot(model, "grip")
	_bar = Timber.spot(model, "foot")


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	return Vector2(at.x, at.z).length() * 0.85 if absf(at.y) < 1.2 else INF


func prompt() -> String:
	return NAMES[kind] if not busy else ("[E]  Vauhtia" if _phase == RIDE else "")


func interact(_who: Node) -> void:
	if not busy:
		begin()
		_side = 1.0 if seat.position.x >= 0.0 else -1.0
		_aim = 0.0
		_kick = 0.0
		_stick = 0.0
		_walk = walk_time(Vector3(0.42 * _side, 0.0, _on.z))
		_next(WALK)
		Sfx.play("blip", -12.0)
		show_round(_shot, 1.2)
	elif _phase == RIDE:
		if absf(going) < _aim * sqrt(STIFF) * 0.65:
			_aim = minf(MOST, _aim + MORE)
			_kick = 1.0
			if _aim > 0.3:
				_answer()
			else:
				Sfx.play("whoosh", -12.0, 1.3)
		else:
			_kick = maxf(_kick, 0.3)


## What it does when it goes well.
func _answer() -> void:
	var up := global_basis.y.normalized()
	match kind:
		"rocket":
			Sfx.play("foomp", -9.0, 1.2)
			for k in 3:
				Puffs.one(player(), animal.to_global(Vector3(randf_range(-0.1, 0.1), _on.y - 0.1, 0.66)), global_basis * Vector3(0.0, 0.1, 0.6 + 0.2 * k), 0.16)
		"cat":
			Sfx.play("meow2", -9.0, randf_range(1.1, 1.3))
		"snail":
			Sfx.play("boing", -10.0, randf_range(0.75, 0.9))
	if _aim >= MOST - 0.01:
		Puffs.stars(player(), animal.to_global(_on + Vector3(0.0, 0.6, 0.0)), up)


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


func _physics_process(delta: float) -> void:
	if busy or absf(tilt) + absf(going) + absf(sway) + absf(swaying) > 0.002:
		going += (-STIFF * tilt - (0.4 if busy and _phase == RIDE else 2.4) * going) * delta
		if busy and _phase == RIDE:
			# She works to keep it going as deep as she means it.
			var now := sqrt(tilt * tilt + going * going / STIFF)
			going += clampf((_aim - now) * 14.0, -1.6, 2.4) * (signf(going) if absf(going) > 0.05 else 1.0) * delta * 2.0
		var wish := 0.0
		if busy and _phase == RIDE and not Game.input_blocked():
			wish = Input.get_axis("move_left", "move_right")
		swaying += (-55.0 * sway - 5.0 * swaying - wish * 16.0) * delta
		var was := tilt
		tilt += going * delta
		sway += swaying * delta
		if signf(was) != signf(tilt) and absf(going) > 1.3:
			Sfx.play("creak", -19.0 + 3.0 * absf(going), randf_range(1.25, 1.45))
		# A spring bends: its top goes along as it tips, and comes down a little.
		animal.transform = Transform3D(Basis(Vector3.BACK, sway) * Basis(Vector3.RIGHT, tilt), Vector3(-sway * 0.10, -absf(tilt) * 0.05, tilt * 0.10))
	super(delta)


func _act(delta: float) -> void:
	_since += delta
	_kick = move_toward(_kick, 0.0, delta * 1.6)
	match _phase:
		WALK:
			walk_to(Transform3D(Basis.IDENTITY, Vector3(0.42 * _side, 0.0, _on.z + 0.05)), time / _walk, delta)
			if time >= _walk:
				_from = seat.transform
				_next(MOUNT)
				Sfx.play("jump", -14.0, 1.3)
		MOUNT:
			var k := clampf(_since / 0.46, 0.0, 1.0)
			seat.transform = _from.interpolate_with(_place(), smoothstep(0.0, 1.0, k))
			seat.position.y += 0.20 * sin(k * PI)
			body.up_goal = Puppet.SEAT * smoothstep(0.3, 1.0, k)
			# The outer leg swings over.
			var over := sin(k * PI)
			body.want([1.1 + (0.5 if _side < 0.0 else 0.0) * over, 1.1 + (0.5 if _side > 0.0 else 0.0) * over, 0.8, 0.8, 1.2, 1.2, 0.3, 0.3, 0.3, 0.3, 0.30, -0.1])
			if k > 0.55:
				_take_hold()
			if k >= 1.0:
				_aim = EASY
				going -= 0.7
				_next(RIDE)
		RIDE:
			_ride()
			_leave_if_she_wants(delta)
		OFF:
			seat.transform = _place()


func _place() -> Transform3D:
	return animal.transform * Transform3D(Basis.IDENTITY, _on)


func _take_hold() -> void:
	for side: float in [-1.0, 1.0]:
		hold(side, animal.transform * Vector3(_grip.x * side, _grip.y, _grip.z))
		stand_on(side, animal.transform * Vector3(_bar.x * side, _bar.y, _bar.z))


func _ride() -> void:
	seat.transform = _place()
	# She throws herself back as its nose comes up, and forward over the handles as it goes down.
	var deep := clampf(_aim / MOST, 0.0, 1.0)
	var ahead := clampf(going / (maxf(_aim, 0.1) * sqrt(STIFF)), -1.0, 1.0)
	var back := (0.10 + 0.34 * deep) * ahead - tilt * 0.55 + 0.12 * _kick
	body.up_goal = Puppet.SEAT + 0.05 * deep * maxf(0.0, -ahead)
	body.want([1.15, 1.15, 0.85, 0.85, 1.2, 1.2, 0.3, 0.3, 0.3, 0.3, 0.32, back])
	body.head_goal = Vector3(-back * 0.5 + 0.08, 0.0, -sway * 1.4)
	body.laugh = _aim > EASY + 0.05
	body.eyes_goal = 1.0 if _aim > MOST - 0.06 and ahead < -0.4 else 0.0
	_take_hold()


func _leave_if_she_wants(delta: float) -> void:
	if Game.input_blocked():
		return
	var back := Input.get_axis("move_forward", "move_back")
	_stick = _stick + delta if absf(back) > 0.5 and _since > 0.5 else 0.0
	if Input.is_action_just_pressed("jump") or _stick > 0.3:
		player().girl.jump()
		Sfx.play("jump", -8.0, 1.2)
		var side := _side if absf(sway) < 0.05 else -signf(sway)
		let_go(global_basis * Vector3(2.7 * side, 3.4 + 1.4 * _aim, -0.5), 0.26)


func _shot() -> Array:
	# (So near that its neighbours are not in the picture before it.)
	var how: Vector2 = {"snail": Vector2(54.0, 1.95), "rocket": Vector2(38.0, 2.2), "cat": Vector2(40.0, 1.72)}[kind]
	return [Vector3(0.0, 0.68 + 0.3 * sin(tilt), 0.0), how.x * _side, how.y, 0.34, Vector3(0.0, 0.02, 0.0)]
