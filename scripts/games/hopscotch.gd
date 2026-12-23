extends Node3D
## Hopscotch on the court of the playground (its squares are drawn there: playground/plan.gd).
## The kitten Pomppu hops it when somebody comes. She throws a stone into a square and
## hops there and back in time with the rings, on one leg and on two, over the square with the
## stone, and picks it up on the way home. Each round the stone goes one square further and the beat is
## a little quicker. Out of time she only sways; three times in a round, and she tries it again.
## After the eighth round, when she has done them all once before, it goes on: the stone falls anywhere and
## the beat gets quicker and quicker, until she sways three times. How far did she get?

const Pal := preload("res://scripts/pal.gd")
const Clay := preload("res://scripts/clay.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Plan := preload("res://scripts/playground/plan.gd")
const Patch := preload("res://scripts/games/patch.gd")
const Stance := preload("res://scripts/games/stance.gd")
const Spot := preload("res://scripts/games/spot.gd")
const Stones := preload("res://scripts/games/stones.gd")
const FieldCat := preload("res://scripts/games/field_cat.gd")
const Noises := preload("res://scripts/games/noises.gd")
const ScorePop := preload("res://scripts/games/score_pop.gd")
const Confetti := preload("res://scripts/games/confetti.gd")

const START := Vector2(7.12, -2.08)
const PAIRS := [[0], [1], [2, 3], [4], [5, 6], [7]]
const CAT_AT := Vector2(6.35, -3.05)
## A press may be this much before or after the beat, in seconds.
const CLOSE := 0.17
const SWAYS := 3
const PICKS := 0.42
const ROUNDS := 8
const TUNES := [
	[0, 4, 7, 12, 9, 7, 9, 5, 4, 7, 4, 2, 0],
	[0, 2, 4, 7, 7, 9, 7, 4, 4, 2, 4, 2, 0],
	[7, 4, 0, 4, 7, 12, 9, 12, 9, 7, 5, 2, 0],
	[0, 0, 7, 7, 9, 9, 7, 5, 5, 4, 4, 2, 0],
]

## Set before it is added.
var world
var games

var ground: Patch
var cat: FieldCat
var stance: Stance
## "rest", "toss", "hops", "done" (a round), "again", "over"
var phase := "rest"
var round_now := 0
var sways := 0
## It goes on after the eighth round.
var on_and_on := false

var _t := 0.0
var _way: Array = []          # the places of this round: [middle, two feet?, squares, back?]
var _next := 0
var _here := START
var _hop := -1.0              # seconds since she left the ground
var _hop_takes := 0.3
var _from := START
var _to := START
var _beat := 0.6
var _since := 0.0             # seconds since she landed
var _two := true              # on both feet
var _sway := -1.0
var _picked := false
var _pick := -1.0
var _look := Vector2(-1.0, 0.0)
var _look_from := Vector2(-1.0, 0.0)
var _clean := 0
var _square := 0              # where the stone lies in this round
var _tune := 0
var _pebble: Node3D
var _pebble_at := START
var _rings: Array[MeshInstance3D] = []
var _dots: Array[MeshInstance3D] = []
var _cat_act := ""
var _cat_t := 0.0
var _cat_step := 0
var _cat_time := 1.0
var _shot := Transform3D.IDENTITY
var _record := false


func _ready() -> void:
	ground = Patch.new()
	ground.name = "HopCourt"
	ground.lay(world, world.village(world.PLAYGROUND_AT), world.around(world.PLAYGROUND_AT, Vector2(0.0, -6.0)))
	add_child(ground)
	stance = Stance.new()
	stance.world = world
	stance.may_turn = false
	stance.jump_leaves = false
	stance.any_way = true
	stance.pressed.connect(_press)
	stance.gone.connect(_leave)
	add_child(stance)
	var spot := Spot.new()
	spot.line = "[E]  Hypi ruutua"
	spot.near = 1.5
	spot.may = func() -> bool: return phase == "rest"
	spot.used.connect(begin)
	ground.add_child(spot)
	spot.position = ground.spot(START, 0.4)
	_pebble = Node3D.new()
	Clay.still(_pebble, "game_pebble")
	_pebble.scale = Vector3.ONE * 1.15
	add_child(_pebble)
	_lay_pebble(START + Vector2(0.05, 0.42))
	for k in 4:
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(Pal.LEMON, 0.0)
		var node := MeshInstance3D.new()
		node.mesh = Stones._ring_mesh(0.82 if k < 2 else 0.0)
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		(_rings if k < 2 else _dots).append(node)
	cat = FieldCat.new()
	Cast.dress(cat, Cast.named("Pomppu"))
	cat.name = "Pomppu"
	cat.voice = "Pomppu"
	cat.ground = ground
	cat.at = CAT_AT
	cat.way = Vector2(0.0, 1.0)
	cat.sitting = true
	cat.watching = true
	add_child(cat)
	cat.settle(0.016)
	world.horizon.watch(self, ground.dir(Vector2(5.7, -2.0)), 3.0, 1.4, true)


func _lay_pebble(at: Vector2) -> void:
	_pebble_at = at
	_pebble.global_transform = ground.frame(at, at + Vector2(-1.0, 0.3), 0.045)
	_pebble.scale = Vector3.ONE * 1.15


# ------------------------------------------------------------ the rounds

func begin() -> void:
	round_now = 0
	on_and_on = false
	stance.start(ground.frame(START, START + Vector2(-3.0, 0.0)))
	world.player.girl.pose_as(_pose, 0.15)
	_shot = _view()
	world.player.rig.show_from(func() -> Transform3D: return _shot, 0.8)
	_start_round()


func _start_round() -> void:
	_beat = maxf(0.30, 0.62 - 0.026 * (round_now + (0 if games.noted("hopscotch", "won") == 0 else 2)))
	_square = round_now if round_now < ROUNDS else (_square + randi_range(1, ROUNDS - 1)) % ROUNDS
	_tune = [0, 0, 1, 1, 2, 2, 3, 3][round_now] if round_now < ROUNDS else randi() % TUNES.size()
	_here = START
	_look = Vector2(-1.0, 0.0)
	_look_from = _look
	_next = 0
	_hop = -1.0
	_sway = -1.0
	_pick = -1.0
	_two = true
	_picked = false
	sways = 0
	_clean = 0
	_way = _path(_square)
	stance.line = ""
	_go("toss")


func _go(what: String) -> void:
	phase = what
	_t = 0.0


## There and back, without the square where the stone lies.
static func _path(stone: int) -> Array:
	var out := []
	for back: bool in [false, true]:
		var groups := PAIRS.duplicate()
		if back:
			groups.reverse()
			groups.pop_front()  # (she turns round in the last one)
		for group: Array in groups:
			var free := group.filter(func(k: int) -> bool: return k != stone)
			if free.is_empty():
				continue
			var middle := Vector2.ZERO
			for k: int in free:
				middle += Plan.HOPS[k] / free.size()
			out.append([middle, free.size() == 2, free, back])
	out.append([START, true, [], true])
	return out


func _leave() -> void:
	_go("rest")
	stance.stop()
	_hide_rings()
	cat.play("", 0.2)
	_lay_pebble(START + Vector2(0.05, 0.42))
	_cat_time = 4.0


## (A quick beat leaves less room: else any press would be right.)
func _close() -> float:
	return minf(CLOSE, _beat * 0.36)


func _press() -> void:
	if phase != "hops" or _hop >= 0.0 or _next >= _way.size() or _pick >= 0.0:
		return
	# (The beat goes on: she may wait for the next one.)
	var off := fposmod(_since + _beat * 0.5, _beat) - _beat * 0.5
	var late := _since > _beat * 0.5
	var good := late and absf(off) <= _close()
	if not good and _since < 0.10:
		return  # (pressed twice)
	_leap(good)


func _leap(good: bool) -> void:
	_from = _here
	_to = _way[_next][0]
	_hop = 0.0
	_hop_takes = clampf(_beat * 0.52, 0.20, 0.30) + (0.05 if _from.distance_to(_to) > 0.6 else 0.0)
	_look_from = _look
	_look = Vector2(1.0, 0.0) if _next + 1 < _way.size() and _way[_next + 1][3] else _look
	if _next == _way.size() - 1:
		_look = Vector2(-1.0, 0.0)
	Noises.play("hop", -15.0, 1.4)
	if good:
		_clean += 1
		_sway = -1.0
	else:
		sways += 1
		_sway = 0.0
		Noises.play("pebble", -20.0, 0.6)


func _land() -> void:
	_here = _to
	_hop = -1.0
	_since = 0.0
	_two = _way[_next][1]
	var up := ground.dir(_here)
	var good := _sway < 0.0
	Noises.play("hop", -6.0, randf_range(0.94, 1.06))
	Noises.play("mallet", -8.0 if good else -17.0, pow(2.0, float(TUNES[_tune][_next % TUNES[0].size()]) / 12.0))
	Puffs.one(self, ground.spot(_here, 0.03), up * 0.12, 0.04)
	if good:
		Puffs.one(self, ground.spot(_here + Vector2(0.0, 0.16), 0.03), up * 0.1, 0.03)
	var back: bool = _way[_next][3] or _way[_next][2].has(7)
	_next += 1
	if sways >= SWAYS and on_and_on:
		_go("done")
		_hide_rings()
		return
	if sways >= SWAYS and _next < _way.size():
		_go("again")
		_hide_rings()
		return
	if _next >= _way.size():
		_go("done")
		_hide_rings()
		return
	# The stone lies just ahead of her on the way home: she bends down for it.
	if back and not _picked and _ahead_is_stone():
		_picked = true
		_pick = 0.0


func _ahead_is_stone() -> bool:
	var stone: Vector2 = Plan.HOPS[_square]
	return absf(stone.x - _here.x) < 0.65


func _physics_process(delta: float) -> void:
	_t += delta
	match phase:
		"toss":
			_toss()
		"hops":
			_since += delta
			if _hop >= 0.0:
				_hop += delta
				if _hop >= _hop_takes:
					_land()
			elif _pick >= 0.0:
				_pick += delta
				_since = 0.0
				if _pick > 0.18 and _pick - delta <= 0.18:
					_pebble.visible = false
					Noises.play("pebble", -8.0, 1.2)
				if _pick > PICKS:
					_pick = -1.0
			if _sway >= 0.0:
				_sway += delta
				if _sway > 0.8:
					_sway = -1.0
			_show_rings()
		"done":
			if _t > 0.12 and _t - delta <= 0.12:
				_round_done()
			if _t > (0.95 if not _last_round() else 2.0):
				if _last_round():
					_finish()
				else:
					on_and_on = round_now >= ROUNDS
					_start_round()
		"again":
			# She puts her foot down, laughs, and goes back to the beginning.
			if _t > 0.75:
				var k := clampf((_t - 0.75) / 0.6, 0.0, 1.0)
				_here = _to.lerp(START, smoothstep(0.0, 1.0, k))
			if _t > 1.45:
				_start_round()
	if stance.on:
		var at := _here
		var up := 0.0
		if _hop >= 0.0:
			var k := clampf(_hop / _hop_takes, 0.0, 1.0)
			at = _from.lerp(_to, k)
			up = (0.17 + 0.10 * _from.distance_to(_to)) * 4.0 * k * (1.0 - k)
		elif phase == "again" and _t > 0.75:
			up = 0.05 * absf(sin(_t * 14.0))
		elif phase == "done" and _two:
			up = 0.22 * absf(sin(PI * clampf((_t - 0.1) / 0.35, 0.0, 1.0)))
		var turn := 1.0 if _hop < 0.0 else smoothstep(0.0, 1.0, _hop / _hop_takes)
		var a := _look_from.angle() + wrapf(_look.angle() - _look_from.angle(), -PI, PI) * turn
		if _look.distance_to(_look_from) > 1.0 and _hop < 0.0:
			_look_from = _look
			a = _look.angle()
		stance.carry(ground.frame(at, at + Vector2.from_angle(a), up + 0.01))
	_mind_cat(delta)


## The stone flies into its square.
func _toss() -> void:
	var stone: Vector2 = Plan.HOPS[_square]
	_pebble.visible = true
	if _t < 0.30:
		var player: CharacterBody3D = world.player
		var hand := player.global_transform * Vector3(0.16, 0.42 + 0.1 * _t, -0.18)
		_pebble.global_position = hand
		return
	var k := clampf((_t - 0.30) / 0.42, 0.0, 1.0)
	if k < 1.0:
		var at := (START + Vector2(-0.25, -0.12)).lerp(stone, k)
		_pebble.global_transform = ground.frame(at, at + Vector2(-1.0, 0.0), 0.045 + lerpf(0.5, 0.0, k) + 1.3 * k * (1.0 - k)).rotated_local(Vector3.RIGHT, k * 9.0)
		_pebble.scale = Vector3.ONE * 1.15
	elif _pebble_at != stone:
		_lay_pebble(stone)
		Noises.play("pebble", -6.0, 1.0)
	if _t > 0.95:
		stance.line = "[E]  Hyppää"
		_since = 0.0
		_go("hops")


func _last_round() -> bool:
	return round_now >= ROUNDS and games.noted("hopscotch", "won") == 0 or on_and_on and sways >= SWAYS


func _round_done() -> void:
	if _last_round():
		# As far as she got: that many rounds.
		ScorePop.show_at(self, ground.spot(_here, 1.35), str(round_now), 2.0, 1.2)
		if _record:
			Confetti.burst(world, ground.spot(_here, 1.7), 44)
			Sfx.play("sparkle", -6.0)
		Noises.play("cheer", -5.0)
		return
	round_now += 1
	_record = games.best("hopscotch", "rounds", round_now) and round_now > ROUNDS
	_pebble.visible = true
	_lay_pebble(START + Vector2(0.05, 0.42))
	ScorePop.show_at(self, ground.spot(START, 1.35), str(round_now), 1.3, 0.55)
	Sfx.play("sparkle", -10.0, 1.0 + round_now * 0.04)
	if _clean == _way.size():
		# Every hop in time.
		Puffs.stars(self, ground.spot(START, 0.6), ground.dir(START))
		games.reward("hopscotch", 1)
	if round_now == ROUNDS:
		Confetti.burst(world, ground.spot(START, 1.7), 44)
		Noises.play("cheer", -5.0)


func _finish() -> void:
	stance.stop()
	games.reward("hopscotch", 6 if round_now <= ROUNDS else mini(6 + round_now - ROUNDS, 14))
	world.player.girl.celebrate()
	_leave()
	games.won("hopscotch", ground.spot(START + Vector2(1.2, 0.3)))


# ------------------------------------------------------------ the rings on the squares

func _hide_rings() -> void:
	for node: MeshInstance3D in _rings + _dots:
		node.visible = false


func _show_rings() -> void:
	if _hop >= 0.0 or _next >= _way.size():
		_hide_rings()
		return
	var step: Array = _way[_next]
	var squares: Array = step[2]
	# The beat: the ring closes, and begins again if she waits.
	var part := fposmod(_since, _beat) / _beat
	var near := absf(fposmod(_since + _beat * 0.5, _beat) - _beat * 0.5) <= _close() and _since > _beat * 0.5
	for k in 2:
		var there: bool = k < maxi(1, squares.size())
		_rings[k].visible = there
		_dots[k].visible = there
		if not there:
			continue
		var at: Vector2 = Plan.HOPS[squares[k]] if not squares.is_empty() else START
		var frame := ground.frame(at, at + Vector2(-1.0, 0.0), 0.05)
		_dots[k].global_transform = frame.scaled_local(Vector3.ONE * (0.13 if not near else 0.16))
		_rings[k].global_transform = frame.scaled_local(Vector3.ONE * lerpf(0.42, 0.13, part))
		(_dots[k].material_override as StandardMaterial3D).albedo_color = Color(Pal.WHITE[0] if near else Pal.LEMON, 0.8 if near else 0.45)
		(_rings[k].material_override as StandardMaterial3D).albedo_color = Color(Pal.WHITE[0] if near else Pal.LEMON, 0.9)


# ------------------------------------------------------------ how she hops

static func _ease(t: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - from) / (to - from), 0.0, 1.0))


func _pose(t: float, _girl: Node3D) -> Dictionary:
	var calm := [0.04, -0.04, 0.05, 0.05, 0.10, 0.10, 0.30, 0.30, 0.35, 0.35, 0.05, -0.03]
	if phase == "toss":
		# Under the arm, with a little swing.
		var back := _ease(_t, 0.0, 0.18)
		var go := _ease(_t, 0.20, 0.36)
		var home := _ease(_t, 0.55, 0.85)
		calm[5] = lerpf(lerpf(-0.75 * back, 1.45, go), 0.1, home)
		calm[11] = lerpf(-0.22 * back, -0.03, home)
		calm[2] = 0.2 * back * (1.0 - home)
		calm[3] = 0.2 * back * (1.0 - home)
		return {"pose": calm, "up": -0.015 * back * (1.0 - home)}
	if phase == "again":
		var glad := 1.0 - _ease(_t, 0.7, 1.0)
		var roll := sin(_t * 9.0) * 0.16 * glad
		return {"pose": [0.1, -0.1, 0.1, 0.1, 0.5 * glad, 0.5 * glad, 0.3 + 0.9 * glad, 0.3 + 0.9 * glad, 0.3, 0.3, 0.12, 0.05], "up": 0.0, "turn": Vector3(0.0, 0.0, roll), "laugh": true}
	if phase == "done":
		var high := sin(PI * clampf(_t / 0.6, 0.0, 1.0))
		return {"pose": [0.05, -0.05, 0.35 * (1.0 - high), 0.35 * (1.0 - high), 2.5 * high, 2.5 * high, 0.35, 0.35, 0.15, 0.15, 0.08, -0.05], "up": 0.0, "laugh": true}
	var two_next: bool = _way[_next][1] if _next < _way.size() else true
	var in_air := 0.0
	var part := 0.0
	if _hop >= 0.0:
		part = clampf(_hop / _hop_takes, 0.0, 1.0)
		in_air = sin(PI * part)
	# From two legs to one, and back, on the way.
	var on_one := lerpf(0.0 if _two else 1.0, 0.0 if two_next else 1.0, _ease(part, 0.15, 0.8)) if _hop >= 0.0 else (0.0 if _two else 1.0)
	var press := 0.0
	if _hop < 0.0:
		press = exp(-_since * 11.0) * cos(_since * 13.0)
		# She sinks down a little just before the beat.
		press += 0.35 * _ease(fposmod(_since, _beat) / _beat, 0.72, 0.97)
	var bend := 0.10 + 0.42 * press
	var wide := lerpf(0.52, 0.0, on_one) if not _two or _hop < 0.0 else lerpf(0.4, 0.0, on_one)
	if _two and _next == 0 or two_next and _next == _way.size() - 1 and _hop >= 0.0:
		wide = 0.08
	var arms := 0.55 + 0.45 * on_one + 0.55 * in_air
	var flap := sin(t * 5.0) * 0.06 * on_one
	var pose := [
		lerpf(bend, 0.45, on_one), bend + 0.10 * in_air,
		lerpf(bend * 1.9, 1.75, on_one), bend * 1.9 + 0.25 * in_air,
		0.10 + 0.5 * in_air, 0.10 + 0.5 * in_air,
		arms + flap, arms - flap, 0.35 - 0.2 * in_air, 0.35 - 0.2 * in_air, wide, -0.06 - 0.12 * press]
	var tip := 0.0
	if _sway >= 0.0:
		# Out of step: her arms go round like a windmill.
		var fades := 1.0 - _ease(_sway, 0.4, 0.8)
		tip = sin(_sway * 13.0) * 0.24 * fades
		pose[4] += sin(_sway * 19.0) * 1.1 * fades
		pose[5] -= sin(_sway * 19.0) * 1.1 * fades
		pose[6] += 0.5 * fades
		pose[7] += 0.5 * fades
	var low := 0.0
	if _pick >= 0.0:
		# Down on the leg she stands on, the other one out behind her, and the hand to the ground.
		low = smoothstep(0.0, 0.13, _pick) * (1.0 - smoothstep(0.23, PICKS, _pick))
		var to := [-0.15, 1.35, 0.95, 1.95, -0.7, 1.55, 0.7, 0.05, 0.1, 0.02, pose[10], -0.62]
		if _two:
			to = [1.25, 1.25, 1.85, 1.85, 0.5, 1.5, 0.5, 0.05, 0.3, 0.02, pose[10], -0.60]
		for i in 12:
			pose[i] = lerpf(pose[i], to[i], low)
	return {"pose": pose, "up": -0.055 * press * (1.0 - low) - 0.185 * low, "turn": Vector3(0.0, 0.0, tip + 0.05 * on_one), "laugh": _clean >= 5 and _sway < 0.0, "tail": 0.6}


# ------------------------------------------------------------ Pomppu

func _mind_cat(delta: float) -> void:
	var player: CharacterBody3D = world.player
	var away := player.global_position.distance_to(ground.spot(Vector2(5.8, -2.0)))
	cat.watch_point = player.global_position + player.global_position.normalized() * 0.6
	_cat_t += delta
	cat.leaping = 0.0
	if phase != "rest":
		cat.air = Transform3D.IDENTITY
		_cat_act = ""
		if cat.come(CAT_AT, 3.0, delta, 0.08):
			cat.stay(delta)
			cat.face(_here, delta)
			cat.sitting = true
			if phase == "done" and cat.playing == "":
				cat.play("cheer", 0.12)
		cat.settle(delta)
		return
	match _cat_act:
		"":
			_cat_time -= delta
			if away < 8.5 and away > 0.9 and _cat_time <= 0.0:
				_cat_act = "goes"
				_cat_step = 0
			elif cat.come(CAT_AT, 1.8, delta, 0.08):
				cat.linger(delta, _here + Vector2(0.0, 2.0), 0.4)
		"goes":
			cat.sitting = false
			if cat.come(START, 2.2, delta, 0.06) and cat.face(START + Vector2(-2.0, 0.0), delta):
				_cat_act = "hops"
				_cat_t = 0.0
				_from = START
		"hops":
			_cat_hops(delta)
	cat.settle(delta)


## Pomppu's own way there and back: a leap for every place.
func _cat_hops(delta: float) -> void:
	var way := _path(-1)
	const TAKES := 0.27
	const RESTS := 0.17
	if away_from_court():
		_cat_act = ""
		cat.air = Transform3D.IDENTITY
		_cat_time = 5.0
		return
	var before: Vector2 = START if _cat_step == 0 else way[_cat_step - 1][0]
	var to: Vector2 = way[_cat_step][0]
	var k := clampf(_cat_t / TAKES, 0.0, 1.0)
	cat.going = Vector2.ZERO
	cat.at = before.lerp(to, k)
	cat.air = Transform3D(Basis(Vector3.RIGHT, 0.35 * cos(PI * k) * sin(PI * k)), Vector3(0.0, 0.62 * k * (1.0 - k), 0.0))
	cat.leaping = sin(PI * k)
	if (to - before).length() > 0.05:
		cat.face(cat.at + (to - before), delta, 1.6)
	if k >= 1.0 and _cat_t - delta < TAKES:
		Noises.at(world, cat.global_position, "hop", -14.0, 1.5)
		Noises.at(world, cat.global_position, "mallet", -17.0, pow(2.0, float(TUNES[0][_cat_step % TUNES[0].size()]) / 12.0) * 2.0)
	if _cat_t >= TAKES + RESTS:
		_cat_t = 0.0
		_cat_step += 1
		if _cat_step >= way.size():
			_cat_act = ""
			_cat_time = randf_range(5.0, 9.0)
			cat.air = Transform3D.IDENTITY


func away_from_court() -> bool:
	return world.player.global_position.distance_to(ground.spot(START)) < 0.8


# ------------------------------------------------------------ the camera

## From the side, going along with her.
func _view() -> Transform3D:
	var at := lerpf(5.85, _here.x if _hop < 0.0 else lerpf(_from.x, _to.x, clampf(_hop / _hop_takes, 0.0, 1.0)), 0.62)
	var from := ground.spot(Vector2(at + 0.30, 0.42), 1.22)
	return Transform3D(Basis(), from).looking_at(ground.spot(Vector2(at - 0.10, -2.2), 0.40), from.normalized())


func _process(delta: float) -> void:
	if phase != "rest":
		_shot = _shot.interpolate_with(_view(), 1.0 - exp(-4.0 * delta))
