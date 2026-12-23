extends Node3D
## The obstacle course beside the football field: over two hurdles, through a caterpillar, round, along
## a log, through a ring and back to the gate. The cat Vilkas runs with her and shows the way; it is exactly as
## fast as her own best time, so that whoever beats Vilkas has a new record. A flag goes up at each piece
## that is done. What was missed only waits with its flag down until she comes back to it.

const Pal := preload("res://scripts/pal.gd")
const Clay := preload("res://scripts/clay.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Patch := preload("res://scripts/games/patch.gd")
const Stance := preload("res://scripts/games/stance.gd")
const Spot := preload("res://scripts/games/spot.gd")
const FieldCat := preload("res://scripts/games/field_cat.gd")
const Noises := preload("res://scripts/games/noises.gd")
const ScorePop := preload("res://scripts/games/score_pop.gd")
const Confetti := preload("res://scripts/games/confetti.gd")

## The middle of it, east of the field (village metres).
const AT := Vector2(55.6, 4.4)
## Each piece: its kind, where it is and which way one runs through it.
const PIECES := [
	["hurdle", Vector2(-1.9, 1.7), Vector2(1.0, 0.0)],
	["hurdle", Vector2(0.3, 1.7), Vector2(1.0, 0.0)],
	["tunnel", Vector2(3.0, 1.7), Vector2(1.0, 0.0)],
	["beam", Vector2(2.3, -1.7), Vector2(-1.0, 0.0)],
	["ring", Vector2(-1.6, -1.7), Vector2(-1.0, 0.0)],
]
const GATE := Vector2(-4.1, 1.7)
const LINE := Vector2(-4.5, 1.7)
const CAT_LINE := Vector2(-4.5, 2.35)
## Vilkas's way: where, and how high it is there.
const ROUTE := [
	[Vector2(-4.5, 2.35), 0.0], [Vector2(-2.5, 1.95), 0.0], [Vector2(-1.9, 1.9), 0.62], [Vector2(-1.3, 1.8), 0.0], [Vector2(-0.3, 1.8), 0.0], [Vector2(0.3, 1.75), 0.62], [Vector2(0.9, 1.7), 0.0],
	[Vector2(4.3, 1.7), 0.0], [Vector2(5.1, 1.0), 0.0], [Vector2(5.3, 0.0), 0.0], [Vector2(5.0, -1.1), 0.0], [Vector2(4.2, -1.7), 0.0], [Vector2(3.6, -1.7), 0.30], [Vector2(1.0, -1.7), 0.30], [Vector2(0.6, -1.7), 0.0],
	[Vector2(-0.7, -1.7), 0.0], [Vector2(-1.6, -1.7), 0.85], [Vector2(-2.5, -1.7), 0.0], [Vector2(-4.6, -1.5), 0.0], [Vector2(-5.5, -0.6), 0.0], [Vector2(-5.6, 0.8), 0.0], [Vector2(-5.0, 1.9), 0.0], [Vector2(-3.4, 2.1), 0.0],
]
const FIRST_TIME := 17.0
## Half as long as the caterpillar is, for one who runs through it bent down.
const INSIDE := 0.95

## Set before it is added.
var world
var games

var ground: Patch
var stance: Stance
var cat: FieldCat
## "rest", "ready", "runs", "done"
var phase := "rest"
var clock := 0.0
var pieces: Array = []        # {"kind", "node", "flag", "done", "was", "up", "shiver", "bar", "fell"}

var _t := 0.0
var _way := 0.0
var _long := 0.0
var _pace := 12.0
var _gate: Node3D
var _gate_was := 1.0
var _cat_done := false
var _low := false
var _stride := 0.0
var _shot := Transform3D.IDENTITY


func _ready() -> void:
	ground = Patch.new()
	ground.name = "CourseGround"
	ground.lay(world, world.village(AT), world.village(AT + Vector2(0.0, -6.0)))
	add_child(ground)
	stance = Stance.new()
	stance.world = world
	stance.may_turn = false
	stance.gone.connect(_quit)
	add_child(stance)
	_gate = _piece("game_course_gate", GATE, Vector2(-1.0, 0.0), [[Vector3(-1.04, 1.0, 0.0), Vector3(0.13, 2.0, 0.13), 1], [Vector3(1.04, 1.0, 0.0), Vector3(0.13, 2.0, 0.13), 1]])
	for what: Array in PIECES:
		var one := {"kind": what[0], "done": false, "was": 1.0, "up": 0.0, "shiver": 9.0, "bar": null, "fell": -1.0}
		match what[0]:
			"hurdle":
				one.node = _piece("game_hurdle", what[1], what[2], [[Vector3(-0.88, 0.3, 0.0), Vector3(0.12, 0.6, 0.12), 1], [Vector3(0.88, 0.3, 0.0), Vector3(0.12, 0.6, 0.12), 1]])
				one.bar = Node3D.new()
				Clay.still(one.bar, "game_hurdle_bar")
				one.node.add_child(one.bar)
				one.bar.position = Vector3(0.0, 0.365, -0.02)
			"tunnel":
				# (Its face looks at those who come.)
				one.node = _piece("game_tunnel", what[1], -(what[2] as Vector2), [[Vector3(-0.80, 0.6, 0.0), Vector3(0.14, 1.2, 2.1), 4], [Vector3(0.80, 0.6, 0.0), Vector3(0.14, 1.2, 2.1), 4]])
			"beam":
				one.node = _piece("game_beam", what[1], what[2], [[Vector3(0.0, 0.14, 0.0), Vector3(0.26, 0.285, 2.85), 1]])
			"ring":
				one.node = _piece("game_jump_ring", what[1], what[2], [[Vector3(-0.88, 0.95, 0.0), Vector3(0.12, 1.9, 0.12), 1], [Vector3(0.88, 0.95, 0.0), Vector3(0.12, 1.9, 0.12), 1]])
		var flag := Node3D.new()
		Clay.still(flag, "game_pennant")
		var wide: float = {"hurdle": 1.12, "tunnel": 1.05, "beam": 0.55, "ring": 1.12}[what[0]]
		var out: Vector2 = Vector2(0.0, 1.0) if what[1].y > 0.0 else Vector2(0.0, -1.0)
		ground.stand_at(flag, what[1] + out * wide, what[1] + out * wide + Vector2(0.0, -1.0))
		one.flag = flag
		one.rest = flag.transform
		pieces.append(one)
	ground.mow(Vector2(4.9, 0.95), Pal.LAWN, Pal.LAWN_PATCH, Vector2(0.0, 1.7))
	ground.mow(Vector2(4.9, 0.95), Pal.LAWN, Pal.LAWN_PATCH, Vector2(0.0, -1.7))
	ground.keep(Vector2(0.0, 0.0), Vector2(6.0, 3.0))
	var spot := Spot.new()
	spot.line = "[E]  Juokse esterata"
	spot.near = 1.6
	spot.may = func() -> bool: return phase == "rest"
	spot.used.connect(begin)
	ground.add_child(spot)
	spot.position = ground.spot(LINE, 0.4)
	cat = FieldCat.new()
	Cast.dress(cat, Cast.named("Vilkas"))
	cat.name = "Vilkas"
	cat.voice = "Vilkas"
	cat.ground = ground
	cat.at = CAT_LINE
	cat.way = Vector2(1.0, 0.0)
	cat.sitting = true
	cat.watching = true
	add_child(cat)
	cat.settle(0.016)
	for k in range(1, ROUTE.size()):
		_long += (ROUTE[k][0] as Vector2).distance_to(ROUTE[k - 1][0])
	world.horizon.watch(self, ground.dir(Vector2.ZERO), 6.5, 2.1, true)


func _piece(model: String, at: Vector2, toward: Vector2, boxes: Array) -> Node3D:
	var node := Node3D.new()
	Clay.still(node, model)
	for box: Array in boxes:
		var body := StaticBody3D.new()
		body.collision_layer = int(box[2])
		var shape := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = box[1]
		shape.shape = form
		shape.position = box[0]
		body.add_child(shape)
		node.add_child(body)
	ground.stand_at(node, at, at + toward)
	return node


func begin() -> void:
	stance.start(ground.frame(LINE, LINE + Vector2(3.0, 0.0)))
	stance.line = ""
	world.player.girl.pose_as(_marks, 0.2)
	var from := ground.spot(LINE + Vector2(-2.3, 1.7), 1.45)
	_shot = Transform3D(Basis(), from).looking_at(ground.spot(LINE + Vector2(1.6, -0.35), 0.6), from.normalized())
	world.player.rig.show_from(func() -> Transform3D: return _shot, 0.45)
	for one: Dictionary in pieces:
		one.done = false
		one.was = 1.0
		if one.bar != null:
			one.fell = -1.0
			one.bar.transform = Transform3D(Basis(), Vector3(0.0, 0.365, -0.02))
	var best: float = games.noted("course", "time")
	_pace = clampf(best if best > 0.0 else FIRST_TIME, 4.5, 16.0)
	_way = 0.0
	_cat_done = false
	clock = 0.0
	_gate_was = 1.0
	cat.at = CAT_LINE
	cat.way = Vector2(1.0, 0.0)
	cat.sitting = false
	_go("ready")


func _go(what: String) -> void:
	phase = what
	_t = 0.0


func _quit() -> void:
	if phase == "ready":
		_go("rest")


func _marks(t: float, _girl: Node3D) -> Dictionary:
	# On your marks: down, one foot ahead, elbows bent.
	var rock := 0.03 * sin(t * 6.0)
	return {"pose": [0.95, -0.35, 1.05, 0.75, -0.55, 0.85, 0.12, 0.12, 1.35, 1.35, 0.06, -0.46 - rock], "up": -0.075, "head": Vector3(0.30, 0.0, 0.0)}


func _physics_process(delta: float) -> void:
	_t += delta
	var player: CharacterBody3D = world.player
	match phase:
		"ready":
			for k in 3:
				var when := 0.45 + k * 0.5
				if _t >= when and _t - delta < when:
					Noises.play("mallet", -5.0, 0.75)
					ScorePop.show_at(self, ground.spot(GATE, 1.35), str(3 - k), 1.2, 0.32)
			if _t > 1.95:
				Noises.play("ref", -9.0, 1.1)
				stance.stop()
				_go("runs")
		"runs":
			clock += delta
			_show(_time(clock))
			_check(player)
			_duck_or_not(player)
			_show_the_next()
			if ground.where(player.global_position).length() > 15.0 or clock > 90.0 or player.riding:
				_show("")
				_go("rest")
				_duck_or_not(player)
		"done":
			if _t > 3.0:
				_show("")
				_go("rest")
	_mind_cat(delta)
	_mind_pieces(delta)


## The flag of what comes next waves at her.
func _show_the_next() -> void:
	if fmod(clock, 1.6) > 1.0 / 60.0 or clock < 1.0:
		return
	for one: Dictionary in pieces:
		if not one.done:
			one.shiver = 0.0
			return


## Inside the caterpillar she runs bent down, her hands before her.
func _duck_or_not(player: CharacterBody3D) -> void:
	var low := false
	for one: Dictionary in pieces:
		if one.kind == "tunnel":
			var place: Vector3 = (one.node as Node3D).global_transform.affine_inverse() * player.global_position
			low = phase == "runs" and absf(place.z) < INSIDE and absf(place.x) < 0.5
	if low != _low:
		_low = low
		player.girl.pose_as(_bent if low else Callable(), 0.14)


func _bent(_t2: float, _girl: Node3D) -> Dictionary:
	var player: CharacterBody3D = world.player
	_stride += minf(player.velocity.length(), 7.0) * get_process_delta_time() * 3.4
	var s := sin(_stride)
	var c := cos(_stride)
	return {"pose": [0.75 + 0.75 * s, 0.75 - 0.75 * s, 0.95 + 0.55 * c, 0.95 - 0.55 * c, 0.95 - 0.5 * s, 0.95 + 0.5 * s, 0.15, 0.15, 0.7, 0.7, 0.06, -0.78],
			"up": -0.10 + 0.02 * absf(c), "head": Vector3(0.55, 0.0, 0.0)}


func _show(text: String) -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.show_race(text)


static func _time(seconds: float) -> String:
	return ("%.1f" % seconds).replace(".", ",")


## Whether she has just gone through a piece as one should.
func _check(player: CharacterBody3D) -> void:
	var left := 0
	for k in pieces.size():
		var one: Dictionary = pieces[k]
		var place: Vector3 = (one.node as Node3D).global_transform.affine_inverse() * player.global_position
		var along := place.z * (-1.0 if one.kind == "tunnel" else 1.0)
		var crossed: bool = one.was > 0.0 and along <= 0.0
		one.was = along
		if one.done:
			continue
		left += 1
		if not crossed or absf(place.x) > 1.6:
			continue
		var good := false
		match one.kind:
			"hurdle":
				good = absf(place.x) < 0.9
				if good and place.y < 0.22:
					# Down it comes. Never mind!
					one.fell = 0.0
					Noises.at(world, one.node.global_position, "clack", -2.0, 0.8)
			"tunnel":
				good = absf(place.x) < 0.75
			"beam":
				good = absf(place.x) < 0.35 and place.y > 0.18
			"ring":
				good = Vector2(place.x, place.y + 0.60 - 1.06).length() < 0.72 and place.y > 0.20
		if good:
			one.done = true
			left -= 1
			var many := pieces.size() - left
			Noises.play("mallet", -6.0, pow(2.0, [0, 2, 4, 7, 9][many - 1] / 12.0))
			Puffs.stars(self, (one.flag as Node3D).global_position + player.global_position.normalized() * 0.45, player.global_position.normalized())
		else:
			one.shiver = 0.0
			Noises.play("pebble", -12.0, 0.7)
	var at: Vector3 = _gate.global_transform.affine_inverse() * player.global_position
	var there := _gate_was < 0.0 and at.z >= 0.0 or _gate_was > 0.0 and at.z <= 0.0
	_gate_was = at.z
	if there and absf(at.x) < 1.05 and clock > 2.0:
		if left == 0:
			_finish()
		else:
			for one: Dictionary in pieces:
				if not one.done:
					one.shiver = 0.0


func _finish() -> void:
	_go("done")
	var before: float = games.noted("course", "time")
	var new := games.best("course", "time", snappedf(clock, 0.1), true) as bool
	_show(_time(clock))
	Noises.play("cheer", -7.0, 1.1)
	world.player.girl.celebrate()
	if new:
		Confetti.burst(world, _gate.global_position + _gate.global_position.normalized() * 1.9, 44)
		games.reward("course", 5 if before > 0.0 else 3)
	else:
		games.reward("course", 2)
	cat.play("clap", 0.15)
	games.won("course", ground.spot(LINE + Vector2(3.2, 1.6)))


func _mind_pieces(delta: float) -> void:
	for one: Dictionary in pieces:
		one.up = move_toward(one.up, 1.0 if one.done or phase == "rest" else 0.0, delta * 3.2)
		one.shiver += delta
		var k: float = one.up
		var spring := k * k * (3.0 - 2.0 * k) + 0.22 * sin(k * PI) * k
		var shake := 0.30 * exp(-one.shiver * 3.5) * sin(one.shiver * 24.0)
		(one.flag as Node3D).transform = (one.rest as Transform3D) * Transform3D(Basis(Vector3.BACK, (1.0 - spring) * -1.32 + shake), Vector3.ZERO)
		if one.fell >= 0.0 and one.fell < 1.0:
			one.fell += delta
			var t: float = one.fell
			var high := maxf(0.035, 0.365 - 4.6 * t * t)
			if t > 0.27:
				high = 0.035 + 0.05 * absf(sin((t - 0.27) * 16.0)) * exp(-(t - 0.27) * 7.0)
			one.bar.transform = Transform3D(Basis(Vector3.BACK, 0.12 * sin(minf(t, 0.6) * 9.0)) * Basis(Vector3.UP, 0.25 * minf(t * 2.0, 1.0)), Vector3(0.0, high, -0.02 - 0.42 * minf(1.0, t * 2.2)))
		elif phase == "rest" and one.bar != null and one.fell >= 1.0 and _t > 2.0:
			one.fell = -1.0
			one.bar.transform = Transform3D(Basis(), Vector3(0.0, 0.365, -0.02))


# ------------------------------------------------------------ Vilkas

func _mind_cat(delta: float) -> void:
	cat.watch_point = world.player.global_position + world.player.global_position.normalized() * 0.7
	match phase:
		"ready":
			cat.stay(delta)
			cat.air = Transform3D(Basis(), Vector3(0.0, 0.02 * absf(sin(_t * 9.0)), 0.0))
		"runs", "done":
			if not _cat_done:
				_run_route(delta)
			else:
				cat.stay(delta)
				cat.face(ground.where(world.player.global_position), delta)
		_:
			cat.air = Transform3D.IDENTITY
			cat.leaping = 0.0
			if cat.come(CAT_LINE, 3.0, delta, 0.1):
				cat.linger(delta, LINE + Vector2(3.0, 0.0), 0.8)
	cat.settle(delta)


func _run_route(delta: float) -> void:
	_way += _long / _pace * delta
	var gone := _way
	for k in range(1, ROUTE.size()):
		var a: Vector2 = ROUTE[k - 1][0]
		var b: Vector2 = ROUTE[k][0]
		var part := a.distance_to(b)
		if gone > part:
			gone -= part
			continue
		var f := gone / part
		var before := cat.at
		cat.at = a.lerp(b, f)
		cat.going = (cat.at - before) / maxf(delta, 0.0001)
		cat.face(b + (b - a) * 0.4, delta, 1.4)
		var high_a: float = ROUTE[k - 1][1]
		var high_b: float = ROUTE[k][1]
		# Up like a spring and down like a stone thrown: a leap, not a slope.
		var rise := high_a + (high_b - high_a) * (sin(f * PI * 0.5) if high_b > high_a else 1.0 - cos(f * PI * 0.5))
		var leaps := high_a != high_b
		cat.air = Transform3D(Basis(Vector3.RIGHT, (0.35 if high_b > high_a else -0.30) * (1.0 - f if high_b > high_a else f)) if leaps else Basis(), Vector3(0.0, rise, 0.0))
		cat.leaping = move_toward(cat.leaping, 1.0 if leaps else 0.0, delta * 9.0)
		return
	_cat_done = true
	cat.air = Transform3D.IDENTITY
	cat.leaping = 0.0
	cat.going = Vector2.ZERO
	if phase == "runs":
		cat.play("wave", 0.15)
