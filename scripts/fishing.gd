extends Node3D
## The fishing game. Cast, wait for the float to dip, then pull.
## There is no way to lose: a missed bite just means waiting for the next one,
## pulling too early only earns a reminder, and only walking away ends it.
## `player`, `planet` and `pond` must be set before this is added to the world.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")

enum State { IDLE, CAST, WAIT, BITE, REEL }

## How long a fish takes to come along, in seconds: somewhere between these two.
const WAIT_SHORTEST := 4.5
const WAIT_LONGEST := 9.0
## How long she has to react to a bite, in seconds. Generous on purpose.
const BITE_WINDOW := 1.8
## A pull this soon after the bite ended still catches the fish.
const LATE_GRACE := 0.6
const CAST_TIME := 0.6
const REEL_TIME := 0.65

var player: Node3D
var planet: Node3D
var pond: Node3D
var state := State.IDLE

var _time := 0.0
var _wait := 0.0
var _target := Vector3.ZERO  # where the float rests on the water
var _just_missed := false
var _hinted_at := -100000
var _float: Node3D
var _line: MeshInstance3D
var _alert: Label3D
var _fish: Node3D


func _ready() -> void:
	_float = Node3D.new()
	Build.sphere(_float, 0.08, Mat.pair(Pal.RED), Vector3(0.0, 0.03, 0.0), Vector3.ONE, 8)
	Build.sphere(_float, 0.07, Mat.pair(Pal.WHITE), Vector3(0.0, -0.03, 0.0), Vector3.ONE, 8)
	Build.cylinder(_float, 0.012, 0.012, 0.14, Mat.pair(Pal.DARK), Vector3(0.0, 0.14, 0.0), Vector3.ZERO, 5)
	add_child(_float)

	var thread := CylinderMesh.new()
	thread.top_radius = 0.012
	thread.bottom_radius = 0.012
	thread.height = 1.0
	thread.radial_segments = 4
	thread.rings = 1
	_line = MeshInstance3D.new()
	_line.mesh = thread
	_line.material_override = Mat.glow(Pal.WHITE[0])
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)

	_alert = Label3D.new()
	_alert.text = "!"
	_alert.font_size = 160
	_alert.pixel_size = 0.011
	_alert.modulate = Pal.SCARLET
	_alert.outline_size = 36
	_alert.outline_modulate = Pal.LEMON
	_alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert.no_depth_test = true
	add_child(_alert)

	_fish = Decor.fish()
	add_child(_fish)
	_hide_all()


func is_active() -> bool:
	return state != State.IDLE


## What the "press E" line should say while fishing.
func prompt() -> String:
	match state:
		State.WAIT:
			return "Odota, että koho uppoaa…"
		State.BITE:
			return "[E]  VEDÄ!"
	return ""


## Throws the line out toward the middle of the pond.
func start() -> void:
	if state != State.IDLE:
		return
	var here := player.global_position.normalized()
	var middle: Vector3 = pond.dir
	var radius: float = planet.RADIUS
	var from_middle: float = planet.arc(here, middle)
	var reach := clampf(from_middle - 3.4, 0.0, pond.water_radius - 1.3)
	var landing := middle.slerp(here, reach / maxf(from_middle, 0.01))
	# Aim a little to her right, so the float is not hidden behind her from the camera.
	var toward_middle := (middle - here * middle.dot(here)).normalized()
	landing = (landing + toward_middle.cross(here) * (1.3 / radius)).normalized()
	# ...but never onto the bank.
	var out: float = planet.arc(landing, middle)
	var furthest: float = pond.water_radius - 0.9
	if out > furthest:
		landing = middle.slerp(landing, furthest / out)
	_target = landing.normalized() * (planet.WATER_LEVEL + 0.04)
	player.face_toward(landing)
	player.girl.hold_rod(true)
	player.girl.cast()
	_float.visible = true
	_line.visible = true
	_set_state(State.CAST)
	Sfx.play("cast")


## The use key was pressed while fishing.
func press() -> void:
	match state:
		State.BITE:
			_reel_in()
		State.WAIT:
			if _just_missed and _time < LATE_GRACE:
				# A pull a moment too late still counts: nobody loses a fish to a slow finger.
				_reel_in()
			elif Time.get_ticks_msec() - _hinted_at > 4000:
				# Pressing too early never spoils anything; it only earns a gentle reminder.
				_hinted_at = Time.get_ticks_msec()
				Game.toast.emit("Odota, että koho uppoaa!")


func _reel_in() -> void:
	_set_state(State.REEL)
	_alert.visible = false
	_fish.visible = true
	_fish.global_position = _target
	_splash()
	Sfx.play("splash")


## Reels in and puts the rod away without a fish.
func stop() -> void:
	_set_state(State.IDLE)
	_hide_all()
	player.girl.hold_rod(false)


func _process(delta: float) -> void:
	if state == State.IDLE:
		return
	_time += delta
	var up := _target.normalized()
	match state:
		State.CAST:
			var k := minf(_time / CAST_TIME, 1.0)
			var tip: Vector3 = player.girl.rod_tip()
			_float.global_position = tip.lerp(_target, k) + up * sin(k * PI) * 1.6
			if k >= 1.0:
				_wait_for_bite()
				_splash()
				Sfx.play("plop")
		State.WAIT:
			_float.global_position = _target + up * sin(_time * 2.4) * 0.025
			if _time >= _wait:
				_set_state(State.BITE)
				_alert.visible = true
				_alert.global_position = _target + up * 1.3
				_splash()
				Sfx.play("bite")
		State.BITE:
			_float.global_position = _target - up * (0.1 + 0.03 * sin(_time * 30.0))
			_alert.scale = Vector3.ONE * (1.0 + 0.15 * sin(_time * 14.0))
			if _time >= BITE_WINDOW:
				# It got away. Never mind, another one will come along.
				_alert.visible = false
				_wait_for_bite(true)
		State.REEL:
			var k := minf(_time / REEL_TIME, 1.0)
			var above_her: Vector3 = player.global_position + player.global_basis.y * 1.6
			_fish.global_position = _target.lerp(above_her, k) + up * sin(k * PI) * 1.8
			_fish.rotate_object_local(Vector3.RIGHT, delta * 13.0)
			_float.global_position = _fish.global_position
			if k >= 1.0:
				stop()
				Game.add("fish")
				# The first fish also says what to do with it.
				Game.toast.emit("Sait ahvenen! Myy se kioskille." if Game.count("fish") == 1 else "Sait ahvenen!")
				Sfx.play("catch")
				player.girl.celebrate()
	if state != State.IDLE:
		_update_line()


func _wait_for_bite(after_a_miss := false) -> void:
	_set_state(State.WAIT)
	_wait = randf_range(WAIT_SHORTEST, WAIT_LONGEST)
	_just_missed = after_a_miss


func _set_state(next: State) -> void:
	state = next
	_time = 0.0


func _splash() -> void:
	planet.splash(_target)


func _hide_all() -> void:
	_float.visible = false
	_line.visible = false
	_alert.visible = false
	_fish.visible = false


## Stretches the thin line from the tip of the rod to the float.
func _update_line() -> void:
	var from: Vector3 = player.girl.rod_tip()
	var along := _float.global_position - from
	var length := along.length()
	if length < 0.01:
		return
	var y := along / length
	var x := y.cross(Vector3(0.3, 0.9, 0.1))
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	_line.global_transform = Transform3D(Basis(x, y * length, x.cross(y)), from + along * 0.5)
