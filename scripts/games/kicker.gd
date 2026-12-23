extends Node3D
## Her foot. It belongs to a ball (ball.gd) and goes where that goes: near it she can kick with
## □. A tap is a pass; held, the leg goes further back and the shot is harder. While she
## holds it the ball stays at her feet, and she can still run and turn.

signal struck(how_hard: float)

const Ball := preload("res://scripts/games/ball.gd")
const Noises := preload("res://scripts/games/noises.gd")
const Puffs := preload("res://scripts/puffs.gd")

## Seconds until the leg is as far back as it goes.
const LONGEST := 0.75
const NEAR := 1.75
## Where the ball waits for the kick: this far before her.
const FOOT := 0.40
## From the end of the wait to the moment when the foot meets the ball.
const SWING := 0.07
const SPEEDS := [7.6, 14.5]
const RISES := [4.0, 19.0]

## Set before it is added.
var world
var ball: Ball
## Helps her to aim: func(from: Vector3, way: Vector3) -> Vector3.
var aim := Callable()
## False: just now nobody may kick it (a cat holds it, the match has not begun).
var allowed := true

var charge := -1.0
var _since := -1.0      # since the leg began to swing forward
var _hit := false
var _much := 0.0
var _trail := 0.0
var _next_streak := 0.0


func _ready() -> void:
	add_to_group("interactable")


func reach_distance(from: Vector3) -> float:
	if not allowed or ball.held or not ball.is_visible_in_tree() or is_busy():
		return INF
	var player: CharacterBody3D = world.player
	if player.riding or player.swimming or player.indoors:
		return INF
	var far := from.distance_to(ball.global_position)
	return far * 0.6 if far < NEAR else INF


func prompt() -> String:
	return "[E]  Potkaise"


func interact(_who: Node) -> void:
	charge = 0.0
	_since = -1.0
	ball.for_her = false
	world.player.girl.pose_as(_pose, 0.09)


func is_busy() -> bool:
	return charge >= 0.0 or _since >= 0.0


func _physics_process(delta: float) -> void:
	if charge >= 0.0:
		_wind_up(delta)
	elif _since >= 0.0:
		_strike(delta)
	if _trail > 0.0:
		_trail -= delta
		_next_streak -= delta
		if _next_streak <= 0.0 and ball.velocity.length() > 6.0 and not ball.held:
			_next_streak = 0.05
			Puffs.streak(self, ball.global_position, ball.velocity.normalized(), ball.up())


func _wind_up(delta: float) -> void:
	var player: CharacterBody3D = world.player
	if player.riding or player.swimming or player.indoors or Game.input_blocked() or ball.held or not allowed:
		_stop()
		return
	charge += delta
	_keep_ball(delta)
	if charge >= 0.09 and not Input.is_action_pressed("interact"):
		_much = clampf((charge - 0.09) / LONGEST, 0.0, 1.0)
		charge = -1.0
		_since = 0.0
		_hit = false


## The ball rolls along just before her feet.
func _keep_ball(delta: float) -> void:
	var player: CharacterBody3D = world.player
	var out: Vector3 = player.global_position.normalized()
	var foot: Vector3 = player.global_position + player.facing * FOOT + player.facing.cross(out) * 0.045
	foot = foot.normalized() * (world.planet.height(foot.normalized()) + Ball.RADIUS)
	var to := foot - ball.global_position
	var hers: Vector3 = player.velocity - out * player.velocity.dot(out)
	ball.velocity = hers + (to * 14.0).limit_length(11.0)
	ball.since_touch = 0.0
	ball.since_her = 0.0


func _strike(delta: float) -> void:
	_since += delta
	if not _hit:
		_keep_ball(delta)
		if _since >= SWING:
			_hit = true
			_send()
	elif _since > 0.16:
		ball.for_her = true
	if _since > 0.52:
		_since = -1.0
		ball.for_her = true
		world.player.girl.pose_as(Callable(), 0.16)


func _send() -> void:
	var player: CharacterBody3D = world.player
	var out: Vector3 = ball.up()
	var way: Vector3 = (player.facing - out * player.facing.dot(out)).normalized()
	if aim.is_valid():
		way = aim.call(ball.global_position, way)
	var hers := maxf(0.0, player.velocity.dot(way))
	var speed := lerpf(SPEEDS[0], SPEEDS[1], pow(_much, 0.85)) + hers * 0.22
	var rise := deg_to_rad(lerpf(RISES[0], RISES[1], _much))
	ball.kick(way * cos(rise) * speed + out * sin(rise) * speed, "her kick")
	Noises.play("boot" if _much < 0.35 else "boot_hard", lerpf(-5.0, -1.0, _much), randf_range(0.94, 1.06))
	var ground: Vector3 = ball.global_position - out * Ball.RADIUS
	if _much > 0.3:
		Puffs.ring(self, ground, out, 3 + int(_much * 4.0), 0.3 + 0.3 * _much)
		_trail = 0.35 * _much
	else:
		Puffs.one(self, ground, way * 0.2 + out * 0.12, 0.05)
	struck.emit(_much)


func _stop() -> void:
	charge = -1.0
	_since = -1.0
	ball.for_her = true
	world.player.girl.pose_as(Callable(), 0.15)


static func _ease(t: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - from) / (to - from), 0.0, 1.0))


## Her right leg goes back, swings through and comes down again; her arms go the other way.
func _pose(_t: float, _girl: Node3D) -> Dictionary:
	var much := clampf((charge - 0.09) / LONGEST, 0.0, 1.0) if charge >= 0.0 else _much
	var back := _ease(charge, 0.0, 0.13) if charge >= 0.0 else 1.0
	var tremble := sin(Time.get_ticks_msec() * 0.045) * 0.025 if much >= 1.0 and charge >= 0.0 else 0.0
	var thigh := -(0.55 + 0.60 * much) * back + tremble
	var knee := (0.75 + 0.75 * much) * back
	var arm_l := (0.45 + 0.65 * much) * back
	var arm_r := -(0.35 + 0.55 * much) * back
	var lean := (0.06 + 0.13 * much) * back
	var up := -0.012 * much * back
	if _since >= 0.0:
		var through := _ease(_since, 0.0, 0.14)
		var home := _ease(_since, 0.20, 0.50)
		thigh = lerpf(lerpf(thigh, 1.05 + 0.45 * much, through), 0.0, home)
		knee = lerpf(lerpf(knee, 0.03, _ease(_since, 0.02, 0.10)), 0.0, home)
		arm_l = lerpf(lerpf(arm_l, -0.55 - 0.5 * much, through), 0.0, home)
		arm_r = lerpf(lerpf(arm_r, 0.55 + 0.6 * much, through), 0.0, home)
		lean = lerpf(lerpf(lean, -0.12 - 0.20 * much, through), 0.0, home)
		up = lerpf(0.055 * much * sin(PI * clampf((_since - 0.05) / 0.30, 0.0, 1.0)), 0.0, home)
	return {"pose": [null, thigh, null, knee, arm_l, arm_r, 0.35, 0.35, 0.35, 0.25, 0.03, lean], "up": up,
			"head": Vector3(-0.10, 0.0, 0.0), "laugh": _since > 0.1 and much > 0.5}
