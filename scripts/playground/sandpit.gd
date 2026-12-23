extends "res://scripts/playground/act.gd"
## The sandpit. She kneels down beside its middle and builds: a castle with a moat, a big sleepy
## cat or a sea dragon, each in five parts. With every press she digs a spade of sand, tips it out
## and pats it, and the next part pops up under her hands. A press while she is digging counts for
## the part after. When it is done she can smooth it all out, and the next one begins.
##
## What she has made stays as she left it, also when she goes away and comes back, for as long as
## the game is on. The pit itself is melted into the yard (playground.gd).

const Timber := preload("res://scripts/playground/timber.gd")
const Clay := preload("res://scripts/clay.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")

const WHAT := ["castle", "cat", "dragon"]
const PROMPT := ["[E]  Rakenna hiekkalinna", "[E]  Rakenna hiekkakissa", "[E]  Rakenna hiekkalohikäärme"]
const PARTS := 5
const FLOOR := 0.06           # how high the sand is
const RIM := 1.95
const SAND := [Color("eec37c"), Color("c5925c")]
## Where she kneels, on either side of what she builds (on her left and on her right).
const PLACE := Vector3(1.10, FLOOR, -0.50)
## Which way it looks, in degrees from the open side of the pit: toward the sun, with the trampoline and
## the rocket behind it.
const FRONT := 140.0

enum {WALK, KNEEL, DIG, PLAY, FLAT, RISE}

## How long one spade of sand takes, and when in it she tips it out and pats it.
const LONG := 1.75
const TIP := 0.98
const PAT := 1.12

static var kept := {}         # (jarvi) `left` of every pit by its name: there is one on the beach too
var place := "playground"
var left := [0, 0]            # what is being built, and how many of its parts are there

var _phase := WALK
var _since := 0.0
var _walk := 0.4
var _side := 1.0
var _more := false
var _stick := 0.0
var _home: Node3D             # what is built
var _parts: Array[MeshInstance3D] = []
var _popped := 99.0           # seconds since the newest part came
var _sinking := -1.0          # 0 to 1 while everything is smoothed out
var _sand: CPUParticles3D
var _spade: Node3D            # the one that stands in the sand
var _clump: MeshInstance3D    # what lies on the one in her hand
var _tipped := false
var _patted := 0
var _cheer := 0.0


func _ready() -> void:
	left = kept.get_or_add(place, left)
	add_to_group("interactable")
	_home = Node3D.new()
	_home.position.y = FLOOR
	_home.rotation_degrees.y = -FRONT
	add_child(_home)
	for k in left[1]:
		_put(k)
	_popped = 99.0
	_spade = Timber.still(self, "playground_spade", Vector3(1.22, 0.44, -0.72), Vector3(9.0, 30.0, -12.0))
	_sand = CPUParticles3D.new()
	var grain := SphereMesh.new()
	grain.radius = 0.021
	grain.height = 0.036
	grain.radial_segments = 5
	grain.rings = 2
	grain.material = Mat.pair(SAND)
	_sand.mesh = grain
	_sand.emitting = false
	_sand.one_shot = true
	_sand.explosiveness = 0.85
	_sand.amount = 16
	_sand.lifetime = 0.62
	_sand.local_coords = false
	_sand.spread = 34.0
	_sand.initial_velocity_min = 0.9
	_sand.initial_velocity_max = 2.2
	_sand.scale_amount_min = 0.5
	_sand.scale_amount_max = 1.25
	_sand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sand)


## For the studio: everything of one of them.
static func sample(what := "castle", many := "5") -> Node3D:
	var all := Node3D.new()
	for k in int(many):
		Clay.still(all, "playground_sand_%s_%d" % [what, k + 1])
	return all


## For tests and pictures: this many parts of this one are there.
func set_script_state(which: int, parts: int) -> void:
	for part in _parts:
		part.queue_free()
	_parts.clear()
	left[0] = which
	left[1] = parts
	for k in parts:
		_put(k)
	_popped = 99.0


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	if absf(at.y) > 1.2:
		return INF
	return maxf(Vector2(at.x, at.z).length() - RIM, 0.0) * 1.3 + 0.55


func prompt() -> String:
	if _phase == RISE and busy:
		return ""
	if left[1] >= PARTS:
		return "[E]  Tasoita hiekka"
	if left[1] == 0 or not busy:
		return PROMPT[left[0]]
	return "[E]  Lisää hiekkaa"


func interact(_who: Node) -> void:
	if busy:
		if _phase == PLAY:
			_go_on()
		elif _phase == DIG and _since > 0.35 or _phase == KNEEL:
			_more = true
		return
	begin()
	_more = true
	_stick = 0.0
	_cheer = 0.0
	_side = 1.0 if (_home.basis.inverse() * seat.position).x >= 0.0 else -1.0
	var place := _place()
	var way := absf(wrapf(_angle(place) - _angle(seat.position), -PI, PI))
	_walk = clampf((way * 1.2 + absf(Vector2(seat.position.x, seat.position.z).length() - 1.2)) / 2.5, 0.35, 1.7)
	_next(WALK)
	Sfx.play("blip", -12.0)
	show_round(_shot, 1.4)


func _place() -> Vector3:
	return _home.basis * Vector3(PLACE.x * _side, PLACE.y, PLACE.z)


static func _angle(at: Vector3) -> float:
	return atan2(at.x, -at.z)


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


## Begins the next part, or smooths out what is ready.
func _go_on() -> void:
	_more = false
	if left[1] >= PARTS:
		_next(FLAT)
		_sinking = 0.0
		Sfx.play("snow", -6.0, 0.75)
		return
	_next(DIG)
	_tipped = false
	_patted = 0


func _process(delta: float) -> void:
	if _popped > 1.6:
		return
	_popped += delta
	var part: MeshInstance3D = _parts.back() if not _parts.is_empty() else null
	if part == null:
		return
	# Up from the sand, over its height, and softly to rest; and it gives a little under her pats.
	var up := 1.0 - exp(-_popped * 7.5) * cos(_popped * 15.0)
	var wide := 1.0 + 0.16 * exp(-_popped * 6.0) * cos(_popped * 15.0)
	part.scale = Vector3(wide, maxf(up, 0.02), wide) if _popped < 1.5 else Vector3.ONE


func _put(k: int) -> void:
	_parts.append(Clay.still(_home, "playground_sand_%s_%d" % [WHAT[left[0]], k + 1]))


func _act(delta: float) -> void:
	_since += delta
	match _phase:
		WALK: _come(delta)
		KNEEL:
			_kneel(1.0)
			_hand_rest()
			if _since > 0.32:
				_go_on()
		DIG: _dig(delta)
		PLAY: _play(delta)
		FLAT: _smooth(delta)
		RISE:
			seat.position.y = FLOOR
			body.up_goal = 0.0
			body.want(Puppet.STAND)
			body.head_goal = Vector3.ZERO
			if _since > 0.24:
				let_go(global_basis * (_place().normalized() * 0.9 + Vector3(0.0, 1.5, 0.0)))
	if _phase in [KNEEL, DIG, PLAY, FLAT] and _wants_away(delta):
		_give_spade_back()
		_next(RISE)


func _wants_away(delta: float) -> bool:
	if Game.input_blocked():
		return false
	if Input.is_action_just_pressed("jump"):
		return true
	var wish := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5
	_stick = _stick + delta if wish else 0.0
	return _stick > (0.25 if _phase != DIG else 0.6)


## Round the edge of the pit to her place, never through what is there; over the posts with a hop.
func _come(delta: float) -> void:
	var k := smoothstep(0.0, 1.0, clampf(time / _walk, 0.0, 1.0))
	var place := _place()
	var from := Vector2(_from.origin.x, _from.origin.z).length()
	var turn := _angle(_from.origin) + wrapf(_angle(place) - _angle(_from.origin), -PI, PI) * k
	var out := lerpf(from, Vector2(place.x, place.z).length(), k)
	# (It keeps clear of the middle.)
	out = maxf(out, minf(lerpf(from, 1.2, minf(k * 4.0, 1.0)), 1.2))
	var was := seat.position
	var at := Vector3(sin(turn) * out, 0.0, -cos(turn) * out)
	at.y = lerpf(_from.origin.y, FLOOR, k) + 0.26 * exp(-pow((out - RIM) / 0.24, 2.0))
	seat.position = at
	var way := at - was
	way.y = 0.0
	var facing := Basis.looking_at(-Vector3(place.x, 0.0, place.z).normalized(), Vector3.UP).get_rotation_quaternion()
	if way.length() > 0.002:
		facing = Basis.looking_at(way.normalized(), Vector3.UP).get_rotation_quaternion().slerp(facing, smoothstep(0.55, 1.0, k))
	seat.basis = Basis(seat.basis.get_rotation_quaternion().slerp(facing, 1.0 - exp(-delta * 11.0)))
	_steps += way.length() * 9.5
	var stride := clampf(way.length() / maxf(delta, 0.001) / 2.2, 0.0, 1.0)
	var s := sin(_steps) * stride
	var c := cos(_steps) * stride
	body.want([s * 0.62, -s * 0.62, 0.12 + maxf(0.0, c) * 0.7, 0.12 + maxf(0.0, -c) * 0.7, -s * 0.5, s * 0.5, 0.2, 0.2, 0.35, 0.35, 0.0, -0.05 * stride])
	if time >= _walk + 0.1:
		_next(KNEEL)
		_take_spade()
		Sfx.play("snow", -14.0, 1.1)


## On her knees, sitting on her heels. `low`: 1, or less when she straightens her back to reach.
func _kneel(low: float, lean := -0.20) -> void:
	var place := _place()
	var facing := Basis.looking_at(-Vector3(place.x, 0.0, place.z).normalized(), Vector3.UP)
	seat.basis = Basis(seat.basis.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), 0.2))
	seat.position = seat.position.lerp(place, 0.2)
	body.up_goal = lerpf(-0.135, -0.195, low)
	var knee := lerpf(1.95, 2.45, low)
	var thigh := lerpf(0.55, 1.12, low)
	body.want([thigh, thigh, knee, knee, null, null, null, null, null, null, 0.10, lean])


func _take_spade() -> void:
	_spade.visible = false
	var spade := Timber.still(null, "playground_spade")
	_clump = MeshInstance3D.new()
	var heap := SphereMesh.new()
	heap.radius = 0.062
	heap.height = 0.10
	heap.radial_segments = 9
	heap.rings = 5
	heap.material = Mat.pair(SAND)
	_clump.mesh = heap
	_clump.position = Vector3(0.0, -0.325, -0.030)
	_clump.scale = Vector3.ONE * 0.01
	spade.add_child(_clump)
	player().girl.hold_thing(spade, true)


func _give_spade_back() -> void:
	player().girl.hold_thing(null)
	_clump = null
	_spade.visible = true


## A place beside and ahead of her, in the metres of the pit: x to her right, z ahead.
func _by_her(x: float, y: float, ahead: float) -> Vector3:
	return seat.transform * Vector3(x, y, -ahead)


func _hand_rest() -> void:
	var breath := sin(time * 2.1) * 0.008
	hold(1.0, _by_her(0.19, 0.27 + breath, 0.13))
	hold(-1.0, _by_her(-0.13, 0.20 + breath, 0.15))


## One spade of sand: into the sand beside her, up, over, out, and pat, pat.
func _dig(_delta: float) -> void:
	var t := _since * (1.0 if not _more else 1.18)
	var reach := smoothstep(0.55, 0.95, t) * (1.0 - smoothstep(1.45, 1.75, t))
	var into := smoothstep(0.05, 0.28, t) * (1.0 - smoothstep(0.42, 0.62, t))
	_kneel(1.0 - 0.75 * reach - 0.2 * into, -0.18 - 0.26 * into - 0.24 * reach)
	body.turn_goal.y = -0.42 * into + 0.10 * reach
	var pat := 0.0
	if t > PAT - 0.10:
		pat = absf(sin((t - PAT + 0.10) * 14.0)) * (1.0 - smoothstep(1.50, 1.58, t))
	var right := track(t, Vector3(0.19, 0.27, 0.13), [
		[0.00, 0.26, Vector3(0.27, 0.33, 0.15)],
		[0.26, 0.42, Vector3(0.25, 0.17, 0.25)],
		[0.46, 0.66, Vector3(0.21, 0.34, 0.25)],
		[0.66, 0.94, Vector3(0.03, 0.35, 0.28)],
		[0.98, 1.10, Vector3(0.04, 0.28, 0.30)],
		[1.52, 1.75, Vector3(0.19, 0.27, 0.13)]])
	var other := track(t, Vector3(-0.13, 0.20, 0.15), [
		[0.60, 0.95, Vector3(-0.10, 0.32, 0.26)],
		[0.98, 1.08, Vector3(-0.07, 0.27, 0.31)],
		[1.52, 1.75, Vector3(-0.13, 0.20, 0.15)]])
	hold(1.0, _by_her(right.x, right.y + 0.06 * pat, right.z))
	hold(-1.0, _by_her(other.x, other.y + 0.09 * (1.0 - pat) * smoothstep(1.0, 1.1, t) * (1.0 - smoothstep(1.5, 1.6, t)), other.z))
	body.head_goal = Vector3(-0.30 - 0.12 * into, -0.45 * into + 0.05 * reach, 0.05 * sin(t * 4.0))
	body.laugh = t > PAT
	if _clump != null:
		var full := smoothstep(0.36, 0.46, t) * (1.0 - smoothstep(TIP - 0.02, TIP + 0.10, t))
		_clump.scale = Vector3.ONE * maxf(full, 0.01)
	if t > 0.38 and _patted == 0:
		_patted = 1
		Sfx.play("snow", -7.0, randf_range(0.8, 1.0))
		_throw_sand(_by_her(0.28, 0.02, 0.44), _by_her(0.0, 0.75, 0.0) - seat.position, 10)
	if t > TIP and not _tipped:
		_tipped = true
		_put(left[1])
		left[1] += 1
		_popped = 0.0
		Sfx.play("plop", -5.0, 0.8 + 0.12 * left[1])
		_throw_sand(Vector3(0.0, 0.30, 0.0), Vector3(0.0, 1.0, 0.0), 16)
	if t > PAT + 0.12 and _patted == 1:
		_patted = 2
		_popped = minf(_popped, 0.24)
		Sfx.play("step", -9.0, 0.8)
	if t >= LONG:
		body.turn_goal.y = 0.0
		if left[1] >= PARTS:
			_more = false
			_cheer = 1.5
			Sfx.play("sparkle", -4.0)
			Sfx.play("wee", -9.0, 1.0)
			Puffs.stars(player(), _home.global_position + global_basis.y.normalized() * 0.9, global_basis.y.normalized())
		if _more:
			_go_on()
		else:
			_next(PLAY)


## Between two spades: she looks at what she has made, pats it now and then, and is glad when it is done.
func _play(delta: float) -> void:
	body.laugh = _cheer > 0.0 or left[1] >= PARTS
	if _cheer > 0.0:
		_cheer -= delta
		_kneel(0.0, 0.05)
		var wave := sin(time * 15.0) * 0.16
		body.want([null, null, null, null, 2.75 + wave, 2.75 - wave, 0.42, 0.42, 0.25, 0.25, null, 0.10])
		body.head_goal = Vector3(0.12, 0.0, 0.10 * sin(time * 7.5))
		return
	_kneel(1.0, -0.10)
	_hand_rest()
	body.head_goal = Vector3(-0.20, 0.16 * sin(time * 0.9), 0.10 * sin(time * 0.6))
	if fmod(_since, 4.2) > 3.5:
		var k := (fmod(_since, 4.2) - 3.5) / 0.7
		body.head_goal.z = 0.0
		hold(-1.0, _by_her(-0.07, 0.30 + 0.06 * absf(sin(k * TAU)), 0.31 * sin(k * PI) + 0.1))
	if _more:
		_go_on()


## Both arms sweep over it, and all of it sinks back into the sand.
func _smooth(delta: float) -> void:
	_sinking += delta / 1.1
	_kneel(0.25, -0.34)
	var sweep := sin(_since * 8.5)
	hold(1.0, _by_her(0.12 + 0.14 * sweep, 0.22, 0.32))
	hold(-1.0, _by_her(-0.12 + 0.14 * sweep, 0.20, 0.33))
	body.head_goal = Vector3(-0.32, -0.25 * sweep, 0.0)
	body.laugh = true
	var down := smoothstep(0.0, 1.0, clampf(_sinking, 0.0, 1.0))
	_home.scale = Vector3(1.0 + 0.22 * down, maxf(1.0 - down, 0.02), 1.0 + 0.22 * down)
	if fmod(_since, 0.28) < delta:
		_throw_sand(Vector3(randf_range(-0.5, 0.5), 0.12, randf_range(-0.5, 0.5)), Vector3(0.0, 1.0, 0.0), 12)
		Sfx.play("snow", -9.0, randf_range(0.7, 1.0))
	if _sinking >= 1.0:
		for part in _parts:
			part.queue_free()
		_parts.clear()
		_home.scale = Vector3.ONE
		left[0] = (int(left[0]) + 1) % WHAT.size()
		left[1] = 0
		_next(PLAY)


func _throw_sand(at: Vector3, way: Vector3, many: int) -> void:
	_sand.position = at + Vector3(0.0, FLOOR, 0.0)
	_sand.direction = way.normalized()
	_sand.gravity = global_basis.y.normalized() * -7.0
	_sand.amount = many
	_sand.restart()


func _stopped() -> void:
	if _spade != null and not _spade.visible:
		_give_spade_back()
	if _sinking > 0.0 and _sinking < 1.0:
		# She left in the middle of smoothing it out: it is flat anyway.
		for part in _parts:
			part.queue_free()
		_parts.clear()
		_home.scale = Vector3.ONE
		left[0] = (int(left[0]) + 1) % WHAT.size()
		left[1] = 0
	_sinking = -1.0


## From its front, a little from above: she on one side of the picture, looking across it, and
## what she builds in the middle. [show_round() in act.gd]
func _shot() -> Array:
	return [_home.basis * Vector3(0.40 * _side, 0.0, -0.12) + Vector3(0.0, 0.50, 0.0), FRONT - 22.0 * _side, 2.3, 0.72, Vector3.ZERO]
