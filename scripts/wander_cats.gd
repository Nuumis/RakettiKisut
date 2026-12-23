extends Node3D
## Wandering cats. Seven cats live around the two towns: four by day and three
## by night. Each has a home spot and strolls slowly from place to place near
## it, stops, now and then sits down and looks around, and watches the girl
## when she comes close. She can talk to a cat with E: it stops, turns to her
## and says "Miau!" in a speech bubble.
##
## Cats are not solid and are moved without physics: every tick each cat is
## simply put on the ground a little further along its way. Before setting off
## a cat makes sure there is room for it the whole way, and while walking it
## feels ahead with short "whisker" rays. So it never walks into water, onto
## the railway, far from home, or through a stall, a house, a tree, another
## cat or the girl. And when she walks right up to a resting cat, it takes a
## few steps back to make room, so the two do not stand inside each other.
##
## What a cat looks like and how it moves its body is in walking_cat.gd.
## This script is where the cats live and what they decide to do.

const Planet := preload("res://scripts/planet.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Clone := preload("res://scripts/clone.gd")
const Stroking := preload("res://scripts/stroking.gd")

## What a cat can say. One is picked at random, never the same twice running.
const WORDS := ["Miau!", "Mau!", "Mrrau!", "Miu?"]
## How long a speech bubble stays up, in seconds.
const SAY_SECONDS := 1.8
## How close she has to be to talk to a cat, in metres.
const TALK_DISTANCE := 2.0
## Anything else she can use (a shop counter, say) wins over a cat, unless the
## cat is this much nearer to her. So a passing cat never steals a shop's "press E".
const OTHERS_FIRST := 0.35
## How close she has to come before a cat turns its head to watch her.
const WATCH_DISTANCE := 5.0
## A strolling cat stops to look at her when she comes this close...
const GREET_DISTANCE := 2.3
## ...but not more often than this, in seconds, so that it also gets to walk on.
const GREET_REST := 9.0
## When she comes closer than the first number to a resting cat, it backs away
## from her until they are the second number apart. In metres.
const TOO_CLOSE := 0.7
const ROOM_ENOUGH := 0.85
## How fast a cat backs away at most, in metres per second.
const STEP_BACK_SPEED := 1.3

## Strolling speed in metres per second, and turning speed in radians per second.
const WALK_SPEED := 1.0
const TURN_SPEED := 3.2
## How far from home a cat goes, in metres.
const ROAM := 9.0
## Most walks are a short stroll of between this many metres...
const STROLL_SHORTEST := 2.0
const STROLL_LONGEST := 7.0
## ...and this often (1 = always) a cat instead crosses to anywhere in its patch.
const CROSSING_CHANCE := 0.3
## A cat counts as having arrived when it is this close to where it was going.
const ARRIVE := 0.25
## How often a cat that has arrived somewhere sits down (1 = always). Otherwise
## it just stands about for a moment. It never sits twice running.
const SIT_CHANCE := 0.5

## Cats keep at least this far from the top of a pond or river bank, from the
## middle of the railway line, and (for their home spot) from a railway station.
const FROM_WATER := 1.1
const FROM_TRACK := 3.0
const HOME_FROM_STATION := 6.0
## A cat does not settle down closer than this to the spot where she stands to
## use something (a shop counter, the fishing bank), so it is never in her way.
const KEEP_CLEAR := 3.0
## Cats give each other room: no two rest closer together than this, and a
## walking cat passes a resting one no closer than the second number. In metres.
const BETWEEN_CATS := 1.2
const PASSING_CATS := 0.6

## Elbow room. A cat only goes where a round patch of ground this far around
## it (in metres) is free of solid things, so that it can turn round on the
## spot without poking its nose through a wall.
const ELBOW_ROOM := 0.35
## The patch is felt from this high above the ground (a cat steps over anything
## lower) up to the tips of the cat's ears. In metres.
const FEEL_FROM := 0.07
const FEEL_UP_TO := 0.5
## Before a walk the patch is tried at every step of this length along the way.
const FEEL_EVERY := 0.2

## The whisker rays. A walking cat feels this far ahead, in metres...
const FEEL_AHEAD := 0.7
## ...with six rays. Each is (how far to the side, how high above the ground),
## in metres: two on the left, two up the middle, two on the right, at four
## heights from paw to ear. They notice whatever has turned up in the cat's
## way since it set off, which mostly means the girl.
const WHISKERS: Array[Vector2] = [
	Vector2(-0.13, 0.07), Vector2(-0.13, 0.33), Vector2(0.0, 0.2),
	Vector2(0.0, 0.45), Vector2(0.13, 0.07), Vector2(0.13, 0.33),
]
## What counts as solid: 1 is the world (stalls, houses, trees), 2 is the girl.
const SOLID_WORLD := 1
const SOLID_THINGS := 3

enum Mood { STAND, WALK, SIT, CHAT }


## What one cat is doing. Places are directions from the planet's centre.
class Stroller:
	## The cat's body.
	var cat: WalkingCat
	## The middle of its patch, where it is now, and where it is going.
	var home := Vector3.UP
	var place := Vector3.UP
	var goal := Vector3.UP
	## The way its nose points, as an arrow along the ground.
	var facing := Vector3.FORWARD
	var mood := Mood.STAND
	## Seconds left of standing, sitting or chatting.
	var wait := 0.0
	var speed := 0.0
	var top_speed := 1.0
	## How fast it is backing away from her right now (0 when it is not).
	var stepping_back := 0.0
	## Which way round it went the last time it could not back straight away.
	var swerve := 0.0
	## Seconds until it may stop to look at her again.
	var greet_rest := 0.0
	## True while it is turning its whole body round to look at her.
	var turning_to_her := false
	## How many places in a row it has thought of going to and found no good.
	var misses := 0
	var sat_last_time := false
	var last_word := ""


## Set by world.gd before this part is added to the world.
var world

## Every cat, in the order they are made in _ready(). Day-town cats come first.
var cats: Array[Stroller] = []

var _planet: Planet
var _player: Node3D
var _stations: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _space: PhysicsDirectSpaceState3D
var _ray := PhysicsRayQueryParameters3D.new()
var _patch := PhysicsShapeQueryParameters3D.new()
var _dot := PhysicsShapeQueryParameters3D.new()
## The ground itself never counts as something in the way.
var _only_ground: Array[RID] = []
var _tick := 0
var _settled := false
var _listener: Stroller


func _ready() -> void:
	add_to_group("cat_keeper")  # so the magic banana can find the cats
	_planet = world.planet
	_player = world.player
	var day_station: Vector3 = world.village(world.STATION_AT)
	var night_station: Vector3 = world.night(world.STATION_AT)
	_stations = [day_station, night_station]
	_rng.randomize()
	add_to_group("interactable")

	# Three ways of asking "is something solid here?": the whisker rays, the
	# round patch of elbow room, and a small dot that tells whether a cat is
	# standing inside something. None of them counts the ground.
	_only_ground = [_planet.get_rid()]
	_ray.exclude = _only_ground
	_ray.collision_mask = SOLID_THINGS
	var patch := CylinderShape3D.new()
	patch.radius = ELBOW_ROOM
	patch.height = FEEL_UP_TO - FEEL_FROM
	_patch.shape = patch
	var dot := SphereShape3D.new()
	dot.radius = 0.05
	_dot.shape = dot
	_dot.exclude = _only_ground
	_dot.collision_mask = SOLID_THINGS

	# The cats. The two numbers are the cat's home, in metres from the plaza of
	# its town (see world.gd): east, and toward the railway station. Homes must
	# be at least 6 m from a station. What each looks like is in cat_cast.gd.
	# Day town: on the plaza, on the path to the pond, by the rocket, toward the station.
	var day_homes := [Vector2(1.6, 3.6), Vector2(11.0, 8.6), Vector2(-9.6, 6.0), Vector2(-4.0, 11.0)]
	for i in day_homes.size():
		_add_cat(false, day_homes[i], Cast.BY_DAY[i])
	# Night town: by the campfire, near the kiosk, on the way to the station.
	var night_homes := [Vector2(3.0, 1.6), Vector2(-4.0, -5.0), Vector2(-2.5, 7.0)]
	for i in night_homes.size():
		_add_cat(true, night_homes[i], Cast.BY_NIGHT[i])

	# The plaza cat sits looking at her when the game starts: the first thing she sees.
	var first := cats[0]
	first.facing = _toward(first.place, _player.global_position.normalized())
	_sit(first, _rng.randf_range(6.0, 9.0))
	_show(first)

	# Cats stay out of sight for the first moment, until _settle() has checked their homes.
	visible = false


## Makes one cat. `by_night` says which town `home` is measured in.
## The magic banana: if a cat is within talking distance of `from`, it gets
## `count` copies of itself that run about for `seconds`. True if a cat was there.
func copy_nearest(from: Vector3, seconds: float, count: int) -> bool:
	reach_distance(from)
	if _listener == null:
		return false
	var s := _listener
	talk_to(s)
	for i in count:
		var model := WalkingCat.new()
		for part in WalkingCat.LOOKS:
			model.set(part, s.cat.get(part))
		var copy := Clone.new()
		copy.planet = _planet
		copy.model = model
		copy.home = s.place
		copy.life = seconds - i * 0.4
		world.add_child(copy)
	Sfx.play("sparkle")
	return true


func _add_cat(by_night: bool, home: Vector2, coat: Dictionary) -> void:
	var cat := WalkingCat.new()
	cat.eyes_shine = by_night
	Cast.dress(cat, coat)
	add_child(cat)

	var s := Stroller.new()
	s.cat = cat
	var where: Vector3 = world.night(home) if by_night else world.village(home)
	s.home = where
	s.place = where
	s.goal = where
	s.facing = _flat(Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()), where)
	s.top_speed = WALK_SPEED * _rng.randf_range(0.88, 1.08)
	s.wait = _rng.randf_range(0.5, 6.0)
	cats.append(s)
	_show(s)


# ------------------------------------------------------------ talking

## How far she is from the nearest cat she could talk to.
func reach_distance(from: Vector3) -> float:
	_listener = null
	var nearest := TALK_DISTANCE
	for s in cats:
		var distance := from.distance_to(s.cat.global_position)
		if distance < nearest:
			nearest = distance
			_listener = s
	return nearest + OTHERS_FIRST if _listener != null else INF


## With the magic banana in her hand, □ feeds the cat; otherwise she strokes it.
func prompt() -> String:
	return "[E]  Syötä" if Game.bar_selected() == "banana" else "[E]  Silitä"


## E was pressed next to a cat.
func interact(_who: Node) -> void:
	reach_distance(_player.global_position)
	if _listener == null:
		return
	if Game.bar_selected() == "banana" and Game.count("banana") > 0:
		copy_nearest(_player.global_position, Game.float_seconds("banana"), 3)
		Game.counts["banana"] = Game.count("banana") - 1
		Game.changed.emit()
		Game.save_game()
		Game.toast.emit("Kissa söi taikabanaanin. Nyt kissoja on monta!")
	else:
		_stroke(_listener)


# ---- kissat: she strokes one (stroking.gd). It comes to her, and afterwards goes on from there.

var _stroked: Stroller


func _stroke(s: Stroller) -> void:
	_stroked = s
	s.cat.hush()
	s.cat.sitting = false
	s.speed = 0.0
	s.stepping_back = 0.0
	Stroking.start(_player, s.cat, func() -> void:
		_stroked = null
		s.place = s.cat.global_position.normalized()
		s.facing = _flat(-s.cat.global_basis.z, s.place)
		s.greet_rest = GREET_REST
		_sit(s, _rng.randf_range(4.0, 8.0)))


## Makes a cat stop, turn to her and say something. Only one bubble is ever
## up at a time: a new one takes the place of the old.
func talk_to(s: Stroller) -> void:
	for other in cats:
		other.cat.hush()
	var word: String = WORDS[_rng.randi() % WORDS.size()]
	while word == s.last_word:
		word = WORDS[_rng.randi() % WORDS.size()]
	s.last_word = word
	s.cat.say(word, SAY_SECONDS)
	if _rng.randf() < 0.5:
		s.cat.wiggle()
	Sfx.play("meow" if _rng.randf() < 0.5 else "meow2", 0.0, _rng.randf_range(0.9, 1.25))
	s.mood = Mood.CHAT
	s.speed = 0.0
	s.wait = SAY_SECONDS + _rng.randf_range(0.6, 1.4)
	s.greet_rest = GREET_REST


# ------------------------------------------------------------ every tick

func _physics_process(delta: float) -> void:
	_space = get_world_3d().direct_space_state
	_tick += 1
	if not _settled:
		# Wait a moment, so that everything solid in the world has arrived, and
		# then make sure that no cat begins inside a house or a tree.
		if _tick < 3:
			return
		for s in cats.duplicate():
			_settle(s)
		_settled = true
		visible = true

	var girl := _player.global_position
	for i in cats.size():
		var s := cats[i]
		if s == _stroked:
			continue
		var step := delta
		if Controls.light and s.cat.global_position.distance_squared_to(girl) > 200.0:
			if (i + _tick) % 3 != 0:
				continue  # (in a browser the cats far from her think every third time)
			step = delta * 3.0
		var spin := _think(s, i, step, girl)
		s.cat.pace = maxf(s.speed, s.stepping_back)
		s.cat.spin = spin
		s.cat.sitting = s.mood == Mood.SIT
		_show(s)


## Decides what one cat does this tick. Returns how fast it is turning, in radians per second.
func _think(s: Stroller, index: int, delta: float, girl: Vector3) -> float:
	var girl_place := girl.normalized()
	var girl_distance := s.cat.global_position.distance_to(girl)
	var to_girl := _toward(s.place, girl_place)
	s.cat.watching = girl_distance < WATCH_DISTANCE
	s.cat.watch_point = girl + girl_place * 0.8
	s.wait -= delta
	s.greet_rest -= delta
	_make_room(s, girl_place, girl_distance, delta)

	match s.mood:
		Mood.CHAT:
			# Turn to face her while the bubble is up, then stay for a moment.
			# (If she stands right on top of the cat there is no way to turn.)
			var spin := 0.0
			if _metres(s.place, girl_place) > 0.2:
				spin = _turn(s, to_girl, TURN_SPEED * 1.6, delta)
			if s.wait <= 0.0:
				if _rng.randf() < 0.4 and not _someone_needs(s.place):
					_sit(s, _rng.randf_range(3.0, 6.0))
				else:
					_stand(s, _rng.randf_range(0.3, 1.0))
			return spin
		Mood.WALK:
			if girl_distance < GREET_DISTANCE and s.greet_rest <= 0.0 and not _someone_needs(s.place):
				# There she is! Stop and have a look at her.
				s.greet_rest = GREET_REST
				_stand(s, _rng.randf_range(2.0, 3.5))
				return 0.0
			return _stroll(s, index, delta)
		Mood.SIT:
			if s.cat.rest == "sleep" and girl_distance < WATCH_DISTANCE * 0.7:
				s.cat.rest = "loaf"  # it has heard her
			if s.wait <= 0.0:
				if s.cat.rest == "sleep" or s.cat.rest == "loaf":
					# First a good long stretch.
					s.cat.rest = "stretch"
					s.wait = 1.9
				else:
					# Up again. A short stand gives the legs time to unfold.
					_stand(s, 0.7)
		Mood.STAND:
			# If she is close but too far round to see by turning the head alone,
			# the cat turns its whole body to look at her.
			var spin := 0.0
			var round_to_her := absf(s.facing.signed_angle_to(to_girl, s.place))
			if girl_distance > WATCH_DISTANCE or round_to_her < 0.3:
				s.turning_to_her = false
			elif round_to_her > WalkingCat.HEAD_TURN:
				s.turning_to_her = true
			if s.turning_to_her:
				spin = _turn(s, to_girl, TURN_SPEED * 0.7, delta)
			if s.wait <= 0.0:
				_look_for_somewhere(s, girl_place)
			return spin
	return 0.0


## One tick of walking toward the goal. Returns how fast the cat is turning.
func _stroll(s: Stroller, index: int, delta: float) -> float:
	var left := _planet.arc(s.place, s.goal)
	if left < ARRIVE:
		# There. Have a rest: sitting down, or just standing about.
		if not s.sat_last_time and _rng.randf() < SIT_CHANCE:
			_sit(s, _rng.randf_range(7.0, 14.0), Cast.RESTS[_rng.randi() % Cast.RESTS.size()])
		else:
			s.sat_last_time = false
			_stand(s, _rng.randf_range(2.0, 5.5))
		return 0.0

	var want := _toward(s.place, s.goal)
	var off := absf(s.facing.signed_angle_to(want, s.place))
	var spin := _turn(s, want, TURN_SPEED, delta)
	# Turn on the spot first if the goal is well off to one side, and slow
	# down for the last few steps so as not to walk past it.
	var full := s.top_speed if off < 0.8 else 0.0
	full = minf(full, maxf(0.25, left * 2.5))
	s.speed = move_toward(s.speed, full, 3.0 * delta)
	if s.speed <= 0.0:
		return spin

	var next := (s.place + s.facing * (s.speed * delta / _planet.ground_radius)).normalized()
	var blocked := not _may_step(s, next)
	# Feeling ahead with the whiskers every tick would be a waste: every fourth
	# is plenty. They feel along the way to the goal, and no further than the goal.
	if not blocked and (_tick + index) % 4 == 0:
		var feel_to := s.place.slerp(s.goal, minf(1.0, FEEL_AHEAD / left))
		blocked = _wall_between(s.place, feel_to) or _cat_in_the_way(s, _spot_ahead(s, 0.4), 0.45)
	if blocked:
		# Something is in the way. Stop, think for a moment, and go somewhere else.
		_stand(s, _rng.randf_range(0.3, 0.9))
		return 0.0
	s.place = next
	s.facing = _flat(s.facing, next)
	return spin


## Thinks of one place to go. If it is a good place and the way there is free,
## the cat sets off. Called once a tick while the cat stands ready, until a try
## works: so finding a way never costs much in any one tick.
func _look_for_somewhere(s: Stroller, girl_place: Vector3) -> void:
	s.misses += 1
	if s.misses > 240:
		# Nowhere to go just now (boxed in, perhaps). Rest, and try again later.
		s.misses = 0
		s.wait = _rng.randf_range(2.0, 5.0)
		return
	# Usually a short stroll from where it stands, sometimes a walk right across
	# its patch. After many failed tries the cat is probably hemmed in, and
	# settles for a few steps to one side.
	var hemmed_in := s.misses > 60
	var bearing := _rng.randf() * TAU
	var goal: Vector3
	if hemmed_in:
		goal = _spot_near(s.place, _rng.randf_range(0.6, 2.5), bearing)
	elif _rng.randf() < CROSSING_CHANCE:
		goal = _spot_near(s.home, sqrt(_rng.randf()) * ROAM, bearing)
	else:
		goal = _spot_near(s.place, _rng.randf_range(STROLL_SHORTEST, STROLL_LONGEST), bearing)
	if _planet.arc(goal, s.home) > ROAM:
		return
	if _planet.arc(s.place, goal) < (0.5 if hemmed_in else STROLL_SHORTEST * 0.75):
		return
	# Not right at her feet: it would only have to back away again at once.
	if _metres(goal, girl_place) < ROOM_ENOUGH + 0.3:
		return
	# Being polite about where she needs to stand is given up after a while,
	# so that a cat can never be stuck for want of manners.
	if not _good_spot(s, goal, s.misses <= 30) or not _way_is_free(s, goal):
		return
	s.goal = goal
	s.misses = 0
	s.mood = Mood.WALK


## A resting cat that she walks right up to (or onto: cats are not solid)
## gets up and takes a few steps back, so that the two do not stand inside
## each other. It keeps looking at her as it goes.
func _make_room(s: Stroller, girl_place: Vector3, gap: float, delta: float) -> void:
	# Once it has started backing away it goes on a little further than where it started.
	var enough := ROOM_ENOUGH if s.stepping_back > 0.0 else TOO_CLOSE
	var want := 0.0
	if s.mood != Mood.WALK and gap < enough:
		if s.mood == Mood.SIT:
			_stand(s, _rng.randf_range(1.5, 3.0))
		# The nearer she is the quicker it goes; and not before it is up on its legs.
		want = clampf((enough - gap) * 6.0, 0.25, STEP_BACK_SPEED) * s.cat.how_upright()
	s.stepping_back = move_toward(s.stepping_back, want, 8.0 * delta)
	if s.stepping_back <= 0.0:
		return

	# Straight away from her if there is room that way, otherwise off to one side.
	var away := -s.facing
	if _metres(s.place, girl_place) > 0.05:
		away = -_toward(s.place, girl_place)
	var step := s.stepping_back * delta / _planet.ground_radius
	for choice in [0.0, s.swerve, 1.0, -1.0]:
		var swerve: float = choice
		var next := (s.place + away.rotated(s.place, swerve) * step).normalized()
		if (_may_step(s, next) and not _cat_in_the_way(s, next, 0.5)
				and _room_at(next, SOLID_WORLD, _only_ground)):
			s.place = next
			s.facing = _flat(s.facing, next)
			s.swerve = swerve
			return
	# Nowhere to go (its back is against a wall, say): then it stays where it is.
	s.stepping_back = 0.0


func _stand(s: Stroller, seconds: float) -> void:
	s.mood = Mood.STAND
	s.speed = 0.0
	s.wait = seconds
	s.turning_to_her = false


func _sit(s: Stroller, seconds: float, rest := "sit") -> void:
	s.cat.rest = rest
	s.mood = Mood.SIT
	s.speed = 0.0
	s.wait = seconds
	s.sat_last_time = true


## Turns the cat toward the arrow `want`, no faster than `rate`. Returns the turning speed.
func _turn(s: Stroller, want: Vector3, rate: float, delta: float) -> float:
	var off := s.facing.signed_angle_to(want, s.place)
	var turn := clampf(off, -rate * delta, rate * delta)
	s.facing = _flat(s.facing.rotated(s.place, turn), s.place)
	return turn / delta


## Puts the cat's body where it now is: on the ground, upright for that part
## of the round planet, nose pointing the way it faces.
func _show(s: Stroller) -> void:
	s.cat.transform = Transform3D(Basis.looking_at(s.facing, s.place), s.place * _planet.height(s.place))


# ------------------------------------------------------------ where a cat may go

## True if the cat may put its paws at `next`: dry land, off the railway, near
## home. A cat that is somehow already over one of those lines may always walk back.
func _may_step(s: Stroller, next: Vector3) -> bool:
	var bank := _planet.bank_distance(next)
	if bank < FROM_WATER and bank <= _planet.bank_distance(s.place):
		return false
	var track := _planet.track_distance(next)
	if track < FROM_TRACK and track <= _planet.track_distance(s.place):
		return false
	var from_home := _planet.arc(next, s.home)
	return from_home < ROAM + 0.5 or from_home < _planet.arc(s.place, s.home)


## True if `spot` is a good place for the cat to walk to and rest at: dry, off
## the railway, with elbow room, no other cat there or on its way there and,
## if `polite`, not where she needs to stand to use something.
func _good_spot(s: Stroller, spot: Vector3, polite: bool) -> bool:
	if _planet.bank_distance(spot) < FROM_WATER + 0.3 or _planet.track_distance(spot) < FROM_TRACK + 0.3:
		return false
	for other in cats:
		if other != s and (_metres(spot, other.place) < BETWEEN_CATS or _metres(spot, other.goal) < BETWEEN_CATS):
			return false
	if not _room_at(spot, SOLID_WORLD, _only_ground):
		return false
	return not (polite and _someone_needs(spot))


## True if there is elbow room for a cat at `spot`: nothing solid within
## ELBOW_ROOM of it, between paw height and ear height. `solid` says what
## counts as solid (SOLID_WORLD or SOLID_THINGS) and `ignore` lists things
## that do not count; the ground must always be among them.
func _room_at(spot: Vector3, solid: int, ignore: Array[RID]) -> bool:
	var middle := _planet.ground_point(spot) + spot * ((FEEL_FROM + FEEL_UP_TO) * 0.5)
	_patch.transform = Transform3D(_upright(spot), middle)
	_patch.collision_mask = solid
	_patch.exclude = ignore
	return _space.intersect_shape(_patch, 1).is_empty()


## The ground, plus anything solid that `spot` happens to lie inside. A cat
## that finds itself inside something (a thing put down on top of it, or the
## girl standing on it) is allowed to walk out through it.
func _ground_and_around(spot: Vector3) -> Array[RID]:
	_dot.transform = Transform3D(Basis.IDENTITY, _planet.ground_point(spot) + spot * 0.25)
	var around := _space.intersect_shape(_dot, 4)
	if around.is_empty():
		return _only_ground
	var ignore: Array[RID] = [_planet.get_rid()]
	for found in around:
		var thing: RID = found["rid"]
		ignore.append(thing)
	return ignore


## True if a cat resting at `spot` would be in the way of something else she
## can use with E: in front of a shop counter, by the fishing bank and so on.
func _someone_needs(spot: Vector3) -> bool:
	var things := get_tree().get_nodes_in_group("interactable")
	var point := _planet.ground_point(spot)
	for thing in things:
		if thing != self:
			var reach: float = thing.reach_distance(point)
			if reach < KEEP_CLEAR:
				return true
	# Some things are used from anywhere in a wide area (fishing, from the whole
	# bank) and always come first there. A cat rests a talking distance outside
	# such an area, so that she can talk to it from whichever side she comes.
	for step in 6:
		var beside := _planet.ground_point(_spot_near(spot, TALK_DISTANCE, step * TAU / 6.0))
		for thing in things:
			if thing != self:
				var reach: float = thing.reach_distance(beside)
				if reach <= 0.0:
					return true
	return false


## True if the cat can walk in a straight line to the place `to`: the whole
## way is dry and off the railway, with elbow room at every step and no
## resting cat across it.
func _way_is_free(s: Stroller, to: Vector3) -> bool:
	var pieces := maxi(1, ceili(_planet.arc(s.place, to) / FEEL_EVERY))
	var ignore := _ground_and_around(s.place)
	for i in range(1, pieces + 1):
		var next := s.place.slerp(to, float(i) / pieces)
		if _planet.bank_distance(next) < FROM_WATER + 0.25 or _planet.track_distance(next) < FROM_TRACK + 0.25:
			return false
		for other in cats:
			if other != s and other.mood != Mood.WALK and _metres(next, other.place) < PASSING_CATS:
				return false
		if not _room_at(next, SOLID_THINGS, ignore):
			return false
	return true


## True if something solid stands between two places that are close together
## (under a metre apart). The whisker rays are sent from one to the other,
## following the ground. The ground itself does not count, and neither does
## anything that faces upward like a floor.
func _wall_between(from: Vector3, to: Vector3) -> bool:
	var a := _planet.ground_point(from)
	var b := _planet.ground_point(to)
	var sideways := from.cross(b - a)
	if sideways.length() < 0.0001:
		return false
	sideways = sideways.normalized()
	for whisker in WHISKERS:
		_ray.from = a + sideways * whisker.x + from * whisker.y
		_ray.to = b + sideways * whisker.x + to * whisker.y
		var hit := _space.intersect_ray(_ray)
		if not hit.is_empty():
			var facing_out: Vector3 = hit["normal"]
			if facing_out.dot(to) < 0.7:
				return true
	return false


## True if a cat that stepped to `spot` would be closer than `room` metres to
## another cat. Stepping away from one that is already that close is always allowed.
func _cat_in_the_way(s: Stroller, spot: Vector3, room: float) -> bool:
	for other in cats:
		if other == s:
			continue
		var gap := _metres(spot, other.place)
		if gap < room and gap < _metres(s.place, other.place):
			return true
	return false


## Moves a cat off its home spot if that spot turns out to be a bad one (inside
## something solid that another part of the world has built there, say): the
## nearest good spot around it becomes its home instead.
func _settle(s: Stroller) -> void:
	if _good_home(s.home):
		return
	for ring in range(1, 10):
		for step in 10:
			var spot := _spot_near(s.home, ring * 1.0, step * TAU / 10.0 + ring * 0.3)
			if _good_home(spot):
				s.home = spot
				s.place = spot
				s.goal = spot
				s.facing = _flat(s.facing, spot)
				_show(s)
				return
	# No room anywhere near: better no cat than a cat stuck inside a wall.
	push_warning("A wandering cat found no free spot near its home and stays away.")
	cats.erase(s)
	s.cat.queue_free()


func _good_home(spot: Vector3) -> bool:
	for station in _stations:
		if _planet.arc(spot, station) < HOME_FROM_STATION:
			return false
	return (_planet.bank_distance(spot) > FROM_WATER + 0.6 and _planet.track_distance(spot) > FROM_TRACK + 0.6
			and _room_at(spot, SOLID_WORLD, _only_ground))


# ------------------------------------------------------------ small sums

## Metres between two places that are close together.
func _metres(a: Vector3, b: Vector3) -> float:
	return (a - b).length() * _planet.ground_radius


## The arrow `arrow` laid flat on the ground at the place `up`, with length 1.
func _flat(arrow: Vector3, up: Vector3) -> Vector3:
	var flat := arrow - up * arrow.dot(up)
	if flat.length() < 0.0001:
		flat = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP)
	return flat.normalized()


## The arrow along the ground at `from` that points toward the place `to`.
func _toward(from: Vector3, to: Vector3) -> Vector3:
	return _flat(to - from, from)


## A rotation that stands something upright at the place `up` (turned any way round).
func _upright(up: Vector3) -> Basis:
	return Basis.looking_at(_flat(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP, up), up)


## The place `metres` away from `centre`, in the compass direction `bearing` (radians).
func _spot_near(centre: Vector3, metres: float, bearing: float) -> Vector3:
	var along := _flat(Vector3.RIGHT if absf(centre.x) < 0.9 else Vector3.UP, centre).rotated(centre, bearing)
	var angle := metres / _planet.ground_radius
	return (centre * cos(angle) + along * sin(angle)).normalized()


## The place `metres` in front of a cat's nose.
func _spot_ahead(s: Stroller, metres: float) -> Vector3:
	return (s.place + s.facing * (metres / _planet.ground_radius)).normalized()
