extends Node3D
## Tag with Vekkuli, a kitten who cannot leave anybody in peace: it runs up to her on the square, turns round
## and tickles her with the tip of its tail. When she has caught it (it gets tired before
## she does), it is her turn to run. It ends when she has caught it three times, or when she walks away.

const Pal := preload("res://scripts/pal.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Patch := preload("res://scripts/games/patch.gd")
const Spot := preload("res://scripts/games/spot.gd")
const FieldCat := preload("res://scripts/games/field_cat.gd")
const Noises := preload("res://scripts/games/noises.gd")
const ScorePop := preload("res://scripts/games/score_pop.gd")
const Confetti := preload("res://scripts/games/confetti.gd")

const HOME := Vector2(-3.6, 3.4)
## How far from the middle of the square it runs.
const ROUND := 9.5
const TIMES := 3
const SKIDS := 0.34

## Set before it is added.
var world
var games

var ground: Patch
var cat: FieldCat
## "rest", "teases", "runs", "caught", "counts", "chases", "touched", "won"
var phase := "rest"
var catches := 0

var _t := 0.0
var _wait := 3.0
var _dir := Vector2(0.0, 1.0)
var _think := 0.0
var _asked := 0
var _skid := 0.0
var _dust := 0.0
var _spot: Marker3D
var _goal := Vector2.ZERO
var _before := Vector2.ZERO


func _ready() -> void:
	ground = Patch.new()
	ground.name = "TagGround"
	ground.lay(world, world.village(Vector2.ZERO), world.village(Vector2(0.0, -5.0)))
	add_child(ground)
	cat = FieldCat.new()
	Cast.dress(cat, Cast.named("Vekkuli"))
	cat.name = "Vekkuli"
	cat.voice = "Vekkuli"
	cat.size = 1.15
	cat.ground = ground
	cat.at = HOME
	cat.sitting = true
	cat.watching = true
	add_child(cat)
	cat.settle(0.016)
	_spot = Spot.new()
	_spot.line = "[E]  Hippasille"
	_spot.near = 1.9
	_spot.may = func() -> bool: return phase in ["rest", "teases"]
	_spot.used.connect(begin)
	add_child(_spot)
	world.horizon.watch(cat, ground.dir(HOME), 1.0, 1.0)


func _go(what: String) -> void:
	phase = what
	_t = 0.0


func begin() -> void:
	catches = 0
	_asked = 0
	cat.play("", 0.1)
	Noises.at(world, cat.global_position, "giggle", -1.0, 1.15)
	cat.say("Et saa kiinni!", 1.6)
	_go("runs")


func _physics_process(delta: float) -> void:
	var player: CharacterBody3D = world.player
	var her := ground.where(player.global_position)
	var away := her.distance_to(cat.at)
	if phase == "rest" and her.length() > 34.0:
		return
	_t += delta
	cat.watch_point = player.global_position + player.global_position.normalized() * 0.7
	if phase not in ["rest", "teases"] and (her.length() > ROUND + 9.0 or player.riding):
		# She has had enough: so has Vekkuli.
		_end()
	match phase:
		"rest":
			_wait -= delta
			if cat.come(HOME, 2.4, delta, 0.15):
				cat.linger(delta, her, 1.0)
			if _wait < 0.0 and away < 5.0 and her.length() < ROUND and player.velocity.length() < 5.0:
				_go("teases")
		"teases":
			_tease(delta, her, away)
		"runs":
			_run(delta, her, away)
		"caught":
			_caught(delta, her)
		"counts":
			cat.stay(delta)
			cat.face(her, delta)
			if _t < 0.2 and cat.playing == "":
				cat.play("duck", 0.12)
				cat.still_at = 0.4
			for k in 3:
				if _t >= 0.35 + k * 0.5 and _t - delta < 0.35 + k * 0.5:
					Noises.at(world, cat.global_position, "mallet", -3.0, 0.8 + 0.12 * k)
					ScorePop.show_at(self, ground.spot(cat.at, 0.95), str(k + 1), 0.8, 0.35)
			if _t > 1.9:
				cat.still_at = -1.0
				cat.play("", 0.12)
				_go("chases")
		"chases":
			_chase(delta, her, away)
		"touched":
			_touched(delta, her)
		"won":
			if _t < 2.4:
				cat.stay(delta)
				cat.face(her, delta)
				if cat.playing == "" and _t < 0.5:
					cat.play("cheer", 0.1)
			else:
				games.won("tag")
				_end()
	cat.settle(delta)
	# (A shop door or a cat to talk to comes first, unless it stands there and asks.)
	_spot.weight = 0.8 if phase == "teases" else 1.4
	_spot.global_position = cat.global_position + cat.global_position.normalized() * 0.3


func _end() -> void:
	cat.still_at = -1.0
	cat.play("", 0.2)
	cat.air = Transform3D.IDENTITY
	cat.leaping = 0.0
	_wait = 45.0
	_go("rest")


## It comes close, turns its back on her, and the tail goes tickle, tickle.
func _tease(delta: float, her: Vector2, away: float) -> void:
	if _t > 8.0 or away > 9.0 or her.length() > ROUND + 1.0:
		# (Asked twice without an answer: then it lets her be for a good while.)
		_asked += 1
		_wait = 9.0 if _asked < 2 else 100.0
		_go("rest")
		return
	var side := (cat.at - her).normalized()
	var place := her + side * 0.75
	if _t < 2.6 and away > 0.95:
		cat.come(place, 4.0, delta, 0.12)
	else:
		cat.stay(delta)
		cat.sitting = false
		cat.face(cat.at + side, delta)
		if fmod(_t, 2.2) < delta:
			Noises.at(world, cat.global_position, "giggle", -9.0, 1.2)
			cat.wiggle()
		var hop := fmod(_t, 1.1)
		cat.air.origin.y = 0.16 * sin(PI * clampf(hop / 0.28, 0.0, 1.0))


## Away from her, round what stands there, with sharp turns; and slower as it gets tired.
func _run(delta: float, her: Vector2, away: float) -> void:
	cat.air = Transform3D.IDENTITY
	# (She may walk or run: a walking child must catch it too. Each time it lasts a little longer.)
	var lasts: float = [7.0, 9.0, 11.0][mini(catches, 2)]
	var fresh := clampf(1.0 - _t / lasts, 0.0, 1.0)
	var speed := lerpf(2.7, 6.4, pow(fresh, 0.8))
	if _t < 1.0:
		speed = 7.4
	if _t > lasts + 1.0:
		# Out of breath: it stops and pants, and hops on for a bit, and stops again.
		var part := fmod(_t - lasts - 1.0, 2.6)
		if part < 1.5:
			cat.stay(delta)
			cat.face(her, delta, 0.6)
			cat.air = Transform3D(Basis.from_scale(Vector3(1.0, 1.0 + 0.045 * sin(_t * 17.0), 1.0)), Vector3.ZERO)
			if part < delta:
				Noises.at(world, cat.global_position, "giggle", -6.0, 0.9)
			if away < 0.78:
				_catch()
			return
	if away > 4.6 and _t > 1.0:
		# Too easy. It stops and waves its tail until she comes nearer.
		cat.stay(delta)
		cat.face(her, delta)
		if not cat.is_busy() and fmod(_t, 2.0) < delta:
			cat.play("wave", 0.12)
			cat.wiggle()
		_think = 0.0
		return
	if cat.is_busy():
		cat.play("", 0.08)
	_think -= delta
	if _think <= 0.0:
		_think = 0.12
		var before := _dir
		_dir = _best_way(her)
		if before.dot(_dir) < 0.35 and cat.going.length() > 2.6 and _skid <= 0.0:
			_skid = SKIDS
			_dust = 0.0
			Noises.at(world, cat.global_position, "swish", -7.0, 1.4)
	var up := cat.global_position.normalized()
	_dust -= delta
	if _skid > 0.0:
		# Round a corner it slides on sideways, its paws against it, in a cloud of dust.
		_skid -= delta
		cat.going = cat.going.move_toward(Vector2.ZERO, 11.0 * delta)
		cat.at += cat.going * delta
		cat.face(cat.at + _dir, delta, 1.3)
		var turned := cat.way.angle_to(cat.going) if cat.going.length() > 0.3 else 0.0
		var k := sin(PI * clampf(_skid / SKIDS, 0.0, 1.0))
		cat.air = Transform3D(Basis(Vector3.BACK, clampf(turned, -1.0, 1.0) * 0.55 * k) * Basis(Vector3.RIGHT, 0.22 * k), Vector3.ZERO)
		if _dust <= 0.0:
			_dust = 0.05
			var on := ground.spot(cat.at + cat.going.normalized() * 0.16, 0.04)
			Puffs.one(self, on, (ground.way_at(on, cat.going) * 0.5 + up * 0.35), 0.13)
	else:
		cat.come(cat.at + _dir * 2.0, speed, delta, 0.05)
		cat.air = Transform3D(Basis(Vector3.BACK, clampf(cat.way.angle_to(_dir), -0.5, 0.5) * 0.45), Vector3.ZERO)
		if _dust <= 0.0 and cat.going.length() > 3.0:
			# (Little clouds behind it, so that one sees from far away where it is.)
			_dust = 0.17
			Puffs.one(self, ground.spot(cat.at - cat.way * 0.2, 0.05), up * 0.25, 0.075)
	# (It begins right beside her: first it must get away.)
	if away < 0.72 and _t > 1.8:
		_catch()


func _best_way(her: Vector2) -> Vector2:
	var best := _dir
	var most := -INF
	for k in 16:
		var way := Vector2.from_angle(k * TAU / 16.0)
		var ahead := cat.at + way * 1.6
		var worth := ahead.distance_to(her) * 1.5 + way.dot(_dir) * 0.55
		worth -= maxf(0.0, ahead.length() - ROUND + 1.5) * 1.6
		if not _open(cat.at + way * 0.6):
			worth -= 6.0
		if not _open(ahead):
			worth -= 2.5
		if not _open(cat.at + way * 2.6):
			worth -= 0.8
		# It likes to run past her sometimes.
		worth += sin(_t * 1.7 + k) * 0.35
		if worth > most:
			most = worth
			best = way
	return best


func _open(at: Vector2) -> bool:
	return world.may_walk(ground.dir(at))


func _catch() -> void:
	catches += 1
	games.count("tag", "caught")
	Noises.play("mallet", -4.0, [1.0, 1.26, 1.5][mini(catches - 1, 2)])
	Noises.at(world, cat.global_position, "giggle", 0.0, 1.05)
	Puffs.stars(self, ground.spot(cat.at, 0.45), ground.dir(cat.at))
	ScorePop.show_at(self, ground.spot(cat.at, 1.0), str(catches), 1.1, 0.5)
	cat.air = Transform3D.IDENTITY
	if catches >= TIMES:
		cat.play("", 0.05)
		world.player.girl.celebrate()
		Noises.play("cheer", -8.0, 1.15)
		Confetti.burst(world, world.player.global_position + world.player.global_position.normalized() * 1.6, 30)
		games.reward("tag", 5)
		_go("won")
	else:
		cat.play("roll", 0.05)
		_go("caught")


func _caught(delta: float, her: Vector2) -> void:
	cat.stay(delta)
	if _t > 0.85:
		cat.face(her, delta)
	if _t > 1.3:
		_go("counts")


## Now it is after her. It is quick, but it runs out of breath.
func _chase(delta: float, her: Vector2, away: float) -> void:
	var speed := lerpf(2.2, 5.2, smoothstep(0.0, 8.0, _t)) - 2.2 * smoothstep(13.0, 20.0, _t)
	_goal = her
	var way := (her - cat.at).normalized()
	if not _open(cat.at + way * 0.7):
		# Round it.
		for turn: float in [0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
			if _open(cat.at + way.rotated(turn) * 0.8):
				_goal = cat.at + way.rotated(turn) * 1.2
				break
	cat.come(_goal, speed, delta, 0.05)
	if away < 0.68 and _t > 1.5:
		cat.play("leap", 0.06)
		Noises.at(world, cat.global_position, "giggle", -1.0, 1.15)
		Noises.play("mallet", -8.0, 0.75)
		_before = her
		_go("touched")
	elif _t > 20.0:
		# It lies down on its back: she runs too fast.
		games.count("tag", "escaped")
		games.reward("tag", 2)
		cat.play("roll", 0.1)
		Noises.at(world, cat.global_position, "giggle", -4.0, 0.9)
		_go("touched")


## A tap with the paw, and it is off again: she is "it".
func _touched(delta: float, her: Vector2) -> void:
	cat.stay(delta)
	cat.face(her, delta)
	if _t > 1.0:
		cat.play("", 0.1)
		_dir = (cat.at - her).normalized()
		_go("runs")
