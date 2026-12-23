extends "res://scripts/playground/act.gd"
## The merry-go-round: a round floor with three bows and a planet in the middle. She takes hold of a bow, runs
## round with it until it goes by itself, hops on and leans out over the rim. Every press is a push with her
## foot, and it goes faster. Whoever gets off after a wild ride is dizzy for a moment and sees stars.

const Timber := preload("res://scripts/playground/timber.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")
const Kitten := preload("res://scripts/playground/merry_kitten.gd")

enum {WALK, PUSH, HOP, RIDE, OFF, DIZZY}

const FLOOR := 0.24
const BARK := [Color("c98f5a"), Color("97663f")]
const OUT := 1.42             # so far from the middle she runs
const BEHIND := 33.0          # degrees behind the middle of the bow she has hold of
const PLACE := 37.0           # and there she stands when she rides
const RUN := 2.3              # radians per second
const LEAST := 1.9
const MOST := 4.4
const MORE := 0.6

var plate: Node3D
var kitten: Kitten            # who rides with her
var turning := 0.0            # radians per second
var spin := 0.0

var _phase := WALK
var _since := 0.0
var _walk := 0.5
var _bow := 0
var _kick := 0.0
var _pressed := -9.0
var _stick := 0.0
var _off := false
var _carried: Transform3D
var _land: Transform3D
var _giddy := 0.0
var _stars := 0.0
var _clicks := 0


func _ready() -> void:
	carries = true
	add_to_group("interactable")
	plate = Node3D.new()
	add_child(plate)
	Timber.still(plate, "playground_merry")
	kitten = Kitten.new()
	kitten.merry = self
	kitten.world = world
	plate.add_child(kitten)


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	return maxf(0.0, Vector2(at.x, at.z).length() - 1.0) if absf(at.y) < 1.3 else INF


func prompt() -> String:
	return "[E]  Pyöritä" if not busy else ("[E]  Vauhtia" if _phase == RIDE else "")


func interact(_who: Node) -> void:
	if not busy:
		begin()
		_stick = 0.0
		_giddy = 0.0
		_kick = 0.0
		_pressed = -9.0
		_off = false
		var here := rad_to_deg(atan2(seat.position.x, -seat.position.z))
		var best := 999.0
		for k in 3:
			var turn := wrapf(k * 120.0 + BEHIND - rad_to_deg(spin) - here, -180.0, 180.0)
			if absf(turn) < absf(best):
				best = turn
				_bow = k
		_walk = clampf((absf(deg_to_rad(best)) * 1.5 + absf(Vector2(seat.position.x, seat.position.z).length() - OUT)) / 2.8, 0.25, 1.4)
		_next(WALK)
		Sfx.play("blip", -12.0)
		show_round(_shot, 1.3)
	elif _phase == RIDE and time - _pressed > 0.33:
		_pressed = time
		_push()


func _push() -> void:
	turning = minf(MOST, turning + MORE)
	_kick = 1.0
	Sfx.play("whoosh", -14.0 + turning, 0.8 + 0.12 * turning * randf_range(0.96, 1.04))
	# Bits of bark fly up behind her foot.
	var behind := _angle(PLACE + 6.0)
	for k in 5:
		var from := to_global(way(behind + randf_range(-3.0, 3.0)) * randf_range(1.36, 1.46) + Vector3(0.0, 0.04, 0.0))
		Puffs._fly(player(), from, from + global_basis * (_ahead(behind) * Vector3(randf_range(-0.25, 0.25), randf_range(0.10, 0.34), randf_range(0.35, 0.8))), randf_range(0.016, 0.030), Mat.pair(BARK), 0.36)
	if turning >= MOST - 0.01 and _stars <= 0.0:
		_stars = 6.0
		Sfx.play("wee", -8.0, randf_range(0.98, 1.08))


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


static func way(degrees: float) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(sin(a), 0.0, -cos(a))


## Where a place of the plate, so many degrees behind the middle of her bow, is now.
func _angle(plus: float) -> float:
	return _bow * 120.0 + plus - rad_to_deg(spin)


## Looking where it turns to, at that angle.
func _ahead(degrees: float) -> Basis:
	var a := deg_to_rad(degrees)
	return Basis.looking_at(Vector3(-cos(a), 0.0, -sin(a)), Vector3.UP)


## The end of the bow in front of her.
func _post(high: float, out: float) -> Vector3:
	return way(_angle(24.0)) * out + Vector3(0.0, high, 0.0)


func _physics_process(delta: float) -> void:
	if busy or turning > 0.0:
		if not busy or _phase >= OFF:
			turning = turning * exp(-0.5 * delta) if turning > 0.04 else 0.0
		elif _phase == WALK:
			turning *= exp(-5.0 * delta)
		spin = fposmod(spin + turning * delta, TAU)
		plate.rotation.y = spin
		var click := int(spin / TAU * 6.0)
		if click != _clicks:
			_clicks = click
			if turning > 0.3:
				Sfx.play("ratchet", -28.0 + 1.6 * turning, 0.7 + 0.08 * turning)
	super(delta)


func _act(delta: float) -> void:
	_since += delta
	_kick = move_toward(_kick, 0.0, delta * 2.6)
	_stars = maxf(0.0, _stars - delta)
	match _phase:
		WALK:
			walk_round(way(_angle(BEHIND)) * OUT, _ahead(_angle(BEHIND)), 1.42, time / _walk, delta)
			if time > _walk * 0.7:
				hold(-1.0, _post(0.60, 1.12))
			if time >= _walk:
				_next(PUSH)
		PUSH:
			turning = move_toward(turning, RUN, 1.8 * delta)
			var was := seat.position
			var at := _angle(BEHIND)
			seat.position = way(at) * OUT - Vector3(0.0, OUT * OUT / 120.0, 0.0)
			step_along(was, _ahead(at), 0.0, delta)
			hold(-1.0, _post(0.60, 1.12))
			if _since > 1.7:
				_carried = plate.transform.affine_inverse() * seat.transform
				_next(HOP)
				player().girl.jump()
				Sfx.play("jump", -10.0, 1.25)
		HOP:
			var k := clampf(_since / 0.38, 0.0, 1.0)
			var on := _carried.interpolate_with(_standing(0.0), smoothstep(0.0, 1.0, k))
			on.origin.y += 0.22 * sin(k * PI)
			seat.transform = plate.transform * on
			var up := sin(k * PI)
			body.want([0.95 * up, 0.35 * up, 1.1 * up, 0.8 * up, 0.8, 0.4, 0.4, 1.2, 0.3, 0.2, 0.1, 0.0])
			hold(-1.0, _post(0.66, 1.09))
			if k >= 1.0:
				_next(RIDE)
		RIDE:
			_ride(delta)
			_leave_if_she_wants(delta)
		OFF:
			var k := clampf(_since / 0.46, 0.0, 1.0)
			seat.transform = _carried.interpolate_with(_land, k)
			seat.position.y += 0.46 * sin(k * PI)
			body.want([0.7, 0.2, 0.9, 0.7, 1.6, 1.6, 0.9, 0.9, 0.2, 0.2, 0.12, -0.05])
			if k >= 1.0:
				Sfx.play("step", -8.0, 0.9)
				body.jolt(-1.3)
				if _giddy > 0.1:
					_stars = 0.0
					_next(DIZZY)
				else:
					let_go(Vector3.ZERO, 0.24)
		DIZZY:
			_sway(delta)


## Where she stands on the plate, seen from it, leaning out so much.
func _standing(out: float) -> Transform3D:
	var a := _bow * 120.0 + PLACE
	var facing := Basis.looking_at(way(a), Vector3.UP) * Basis(Vector3.UP, 0.42)
	return Transform3D(facing * Basis(Vector3.RIGHT, -out), way(a) * 1.0 + Vector3(0.0, FLOOR, 0.0))


func _ride(delta: float) -> void:
	turning = maxf(turning - 0.17 * delta, minf(turning, LEAST))
	var fast := clampf((turning - LEAST) / (MOST - LEAST), 0.0, 1.0)
	# With one foot she pushes against the ground, like on a scooter.
	var push := sin((1.0 - _kick) * PI) if _kick > 0.0 else 0.0
	var place := _standing(0.08 + 0.25 * fast + 0.10 * push)
	place.basis *= Basis(Vector3.BACK, 0.05 * sin(time * 2.3) - 0.10 * push)
	seat.transform = plate.transform * place
	body.up_goal = -0.075 * push
	body.want([0.15 + 0.35 * push, 0.10 + 0.55 * push - 0.9 * push * _kick, 0.30 + 0.55 * push, 0.22, 0.7, 0.35 + 0.3 * sin(time * 5.0) * fast, 0.4,
			lerpf(0.75, 1.65, fast) + 0.14 * sin(time * 7.3), 0.3, 0.12, 0.16, 0.10 + 0.22 * fast])
	body.head_goal = Vector3(0.10 + 0.20 * fast, 0.22, 0.08 * sin(time * 2.3))
	body.laugh = fast > 0.2 or push > 0.1
	body.eyes_goal = 1.0 if fast > 0.86 else 0.0
	hold(-1.0, _post(0.66, 1.09))


func _leave_if_she_wants(delta: float) -> void:
	if not Game.input_blocked():
		var wish := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5
		_stick = _stick + delta if wish and _since > 0.5 else 0.0
		if Input.is_action_just_pressed("jump") or _stick > 0.3:
			_off = true
	if not _off:
		return
	# She lets go where there is room to land: not toward the fence.
	var middle := to_local(world.planet.ground_point(world.village(world.PLAYGROUND_AT)))
	var at := _angle(PLACE) - 24.0
	if absf(wrapf(at - rad_to_deg(atan2(middle.x, -middle.z)), -180.0, 180.0)) > 105.0:
		return
	_giddy = clampf((turning - 2.4) / (MOST - 2.4), 0.0, 1.0)
	_carried = seat.transform
	_land = Transform3D(_ahead(at) * Basis(Vector3.UP, -0.5), way(at) * 2.0 - Vector3(0.0, 2.0 * 2.0 / 120.0, 0.0))
	player().girl.jump()
	Sfx.play("jump", -8.0, 1.2)
	stop_showing(0.9)
	_next(OFF)


func _sway(delta: float) -> void:
	var long := 0.9 + 0.9 * _giddy
	var left := 1.0 - smoothstep(0.3, 1.0, _since / long)
	var a := _since * 6.4
	var much := (0.08 + 0.13 * _giddy) * left
	seat.transform = Transform3D(_land.basis * Basis(Vector3.BACK, sin(a) * much) * Basis(Vector3.RIGHT, cos(a) * much * 0.8), _land.origin)
	seat.position += _land.basis * Vector3(0.07 * sin(a * 0.5), 0.0, -0.05 * _since)
	var step := sin(a) * left
	body.want([0.12 + 0.35 * maxf(0.0, step), 0.12 + 0.35 * maxf(0.0, -step), 0.2 + 0.5 * maxf(0.0, step), 0.2 + 0.5 * maxf(0.0, -step), 0.3, 0.3,
			0.5 + 0.7 * left, 0.5 + 0.7 * left, 0.4, 0.4, 0.14, 0.05])
	body.head_goal = Vector3(0.22 * cos(a), 0.0, 0.30 * sin(a)) * left
	body.eyes_goal = 1.0 if _since < long * 0.55 else 0.0
	body.laugh = _since > long * 0.5
	if _stars <= 0.0 and _since < long * 0.7:
		_stars = 0.34
		Puffs.stars(player(), seat.global_transform * Vector3(0.0, 1.02, 0.0), global_basis.y.normalized())
	var wish := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5 and not Game.input_blocked()
	if _since >= long or (wish and _since > 0.5):
		let_go(Vector3.ZERO, 0.3)


func _shot() -> Array:
	return [Vector3(0.0, 0.62, 0.0), 8.0, 2.70, 0.58, Vector3(0.0, 0.05, 0.0)]
