extends Node3D
## Football on the games field (field.gd). A leather ball lies on the grass: run into it and
## it rolls along, press □ and she kicks. Koppari guards the goal by the windmill, Papu and
## Harppu play along and pass to her, and Torkku sleeps in the other goal. With nobody there
## the cats play among themselves. The bell on the board begins a match to three goals: she
## and Papu against Harppu and Koppari.
##
## The ball always finds its way back: a cat fetches it, or the house of the balls swallows
## it and lets it roll out of its chute again.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Clay := preload("res://scripts/clay.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Field := preload("res://scripts/games/field.gd")
const Ball := preload("res://scripts/games/ball.gd")
const Kicker := preload("res://scripts/games/kicker.gd")
const Keeper := preload("res://scripts/games/keeper.gd")
const FieldCat := preload("res://scripts/games/field_cat.gd")
const PlayCat := preload("res://scripts/games/play_cat.gd")
const Noises := preload("res://scripts/games/noises.gd")
const Confetti := preload("res://scripts/games/confetti.gd")
const Props := preload("res://scripts/props.gd")
const Spot := preload("res://scripts/games/spot.gd")

## She plays along when she is this near to the middle of the field, and has left when she is
## this far away.
const COMES := 9.5
const LEAVES := 13.0
const GOALS := 3
## What a match is worth in coins.
const WON := 5
const PLAYED := 2

## Set before it is added.
var world
var games

var field: Field
var ball: Ball
var kicker: Kicker
var keeper: Keeper
var papu: FieldCat
var harppu: FieldCat
var torkku: PlayCat
var crowd: Array[PlayCat] = []

## She is on the field (or near it).
var here := false
## A match: "" (none), "start", "play", "goal", "over".
var match_now := ""
var red := 0
var blue := 0

var _time := 0.0
var _phase := 0.0           # seconds in the present part of the match
var _her := Vector2.ZERO    # where she is on the field
var _ball_at := Vector2.ZERO
var _last := ""             # who touched the ball last
var _after_goal := -1.0     # seconds since a goal, while the joy lasts
var _goal_in: Node3D
var _goal_by := ""
var _shown_red := 0         # what the wooden balls show
var _shown_blue := 0
var _beads := {}            # bone -> where it is now
var _out := 0.0
var _lost := 0.0            # how long the ball has been out of reach
var _from_house := -1.0
var _chute: Array[Vector3] = []
var _bell_swing := 0.0
var _bell_speed := 0.0
var _torkku_awake := 0.0
var _chaser: FieldCat
var _wait := {}             # cat -> seconds until it does something with the ball again
var _spots := {}            # cat -> where it likes to stand just now
var _spot_time := 0.0
var _free_goals := 0
var _greeted := false
var _seat: Node3D


func _ready() -> void:
	field = Field.new()
	field.world = world
	field.name = "Field"
	add_child(field)
	ball = Ball.new()
	ball.world = world
	ball.name = "Ball"
	ball.nets = [field.west, field.east]
	world.add_part(ball, "Football")
	ball.put_down(field.dir(Vector2(-0.6, 0.9)))
	ball.touched.connect(_touched)
	ball.bounced.connect(_bounced)
	kicker = Kicker.new()
	kicker.world = world
	kicker.ball = ball
	kicker.aim = _aim
	add_child(kicker)
	field.west.scored.connect(_goal)
	field.east.scored.connect(_goal)
	_add_cats()
	_add_bell()
	_add_seats()
	for color: String in ["red", "blue"]:
		for k in GOALS:
			_beads["%s%d" % [color, k]] = -0.76 + 0.128 * k
	_slide_beads(1.0)
	var mark := field.house.transform
	_chute = [mark * Clay.mark("game_ball_house_wood", "chute"), mark * Clay.mark("game_ball_house_wood", "chute_end")]
	world.horizon.watch(self, field.middle, 9.0, 4.2, true)


# ------------------------------------------------------------ those who play

func _add_cats() -> void:
	var walls: Array[Rect2] = [Rect2(5.95, -1.45, 1.15, 2.9), Rect2(-7.1, -1.45, 1.15, 2.9), Rect2(-1.6, 4.3, 3.2, 3.2), Rect2(2.4, 4.6, 3.3, 1.5), Rect2(-4.4, 4.9, 2.1, 0.7)]
	keeper = Keeper.new()
	keeper.world = world
	keeper.ball = ball
	keeper.receiver = _receiver
	keeper.size = 1.14
	_add_player(keeper, "Koppari", walls)
	papu = FieldCat.new()
	papu.size = 1.0
	papu.at = Vector2(-1.6, 0.2)
	_add_player(papu, "Papu", walls)
	harppu = FieldCat.new()
	harppu.size = 1.04
	harppu.at = Vector2(1.6, -0.6)
	_add_player(harppu, "Harppu", walls)
	# Torkku sleeps on the line of the other goal, a little to one side.
	torkku = PlayCat.new()
	Cast.dress(torkku, Cast.named("Torkku"))
	torkku.name = "Torkku"
	torkku.sitting = true
	field.stand_at(torkku, Vector2(-5.72, 0.42), Vector2(0.0, -1.2))
	torkku.scale = Vector3.ONE * 1.12
	var belly := StaticBody3D.new()
	belly.collision_layer = 4
	belly.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.20
	shape.position = Vector3(0.0, 0.09, 0.0)
	belly.add_child(shape)
	belly.set_meta("cat", torkku)
	torkku.add_child(belly)
	# Those who watch.
	for k in 3:
		var one := PlayCat.new()
		Cast.dress(one, [Cast.CROWD[4], Cast.CROWD[0], Cast.CROWD[7]][k])
		one.name = "Watcher%d" % k
		one.sitting = true
		one.rest = ["sit", "loaf", "sit"][k]
		field.stand.add_child(one)
		one.position = Clay.mark("game_stand", ["high0", "high2", "low2"][k])
		one.rotation.y = [0.12, -0.1, 0.05][k]
		one.watching = true
		crowd.append(one)


func _add_player(cat: FieldCat, who: String, walls: Array[Rect2]) -> void:
	Cast.dress(cat, Cast.named(who))
	cat.name = who
	cat.ground = field
	cat.walls = walls
	cat.watching = true
	add_child(cat)
	cat.settle(0.016)
	_wait[cat] = 0.0


## One turn of everything on the field.
func _physics_process(delta: float) -> void:
	_time += delta
	_look_round(delta)
	_mind_the_ball(delta)
	_mind_the_match(delta)
	if match_now != "":
		_keep_it_in()
	keeper.awake = here or match_now != ""
	keeper.think(delta)
	if _from_house < 0.0:
		_play(delta)
	for cat: FieldCat in [papu, harppu]:
		_keep_apart(cat, delta)
		cat.settle(delta)
	_torkku_wakes(delta)


func _process(delta: float) -> void:
	_slide_beads(delta)
	# The bell swings until it is still.
	if absf(_bell_swing) > 0.001 or absf(_bell_speed) > 0.01:
		_bell_speed += (-46.0 * _bell_swing - 1.5 * _bell_speed) * delta
		_bell_swing += _bell_speed * delta
		field.bell.rotation = Vector3(_bell_swing * 0.4, 0.0, _bell_swing)
	for cat in crowd:
		cat.watch_point = ball.global_position


func _look_round(_delta: float) -> void:
	var player: CharacterBody3D = world.player
	_her = field.where(player.global_position)
	_ball_at = field.where(ball.global_position)
	var far := _her.length()
	var was := here
	var plays: bool = not player.indoors and not player.riding and player.visible
	here = plays and far < (LEAVES if here else COMES)
	if here and not was:
		_greeted = false
	if was and not here and match_now != "":
		_end_match(false)


# ------------------------------------------------------------ the ball

func _touched(by: String) -> void:
	_last = "her" if by.begins_with("her") else by
	if by == "her":
		Noises.play("boot", -13.0, randf_range(1.05, 1.25))
	elif by == "her stop":
		Noises.play("boot", -15.0, 0.85)
	elif by == "her head":
		Noises.play("bounce", -5.0, 1.25)


func _bounced(speed: float, off: Node) -> void:
	var db := clampf(-21.0 + speed * 2.0, -20.0, -3.0)
	if off == null:
		Noises.at(world, ball.global_position, "bounce", db, randf_range(0.94, 1.06))
		if speed > 4.5:
			Puffs.one(ball, ball.global_position - ball.up() * 0.12, ball.up() * 0.15, 0.05)
	elif off.has_meta("cat"):
		_wake_torkku(speed)
	elif off.name == "Frame":
		Noises.at(world, ball.global_position, "post", db + 3.0, randf_range(0.95, 1.08))
	else:
		Noises.at(world, ball.global_position, "bounce", db, 0.82)


## Helps a shot into the goal when it nearly goes there.
func _aim(from: Vector3, way: Vector3) -> Vector3:
	var at := field.where(from)
	var there3 := field.flat(from, way)
	var there := Vector2(there3.x, there3.z).normalized()
	if absf(at.x) > Field.PITCH.x + 1.0 or absf(at.y) > Field.PITCH.y + 2.0:
		return way
	if match_now != "" and there.x < -0.3:
		# Never into her own goal: past the post of it.
		var own := at.y + there.y / there.x * (-Field.PITCH.x - at.x)
		if absf(own) < 1.5:
			return field.way_at(from, Vector2(-Field.PITCH.x, 2.3 if own > 0.0 else -2.3) - at)
	if match_now != "" and at.x > Field.PITCH.x - 0.7 and absf(at.y) > 0.9 and there.x > -0.5:
		# From the corner: in before the goal.
		return field.way_at(from, there.rotated(clampf(there.angle_to(Vector2(4.3, 0.0) - at), -1.4, 1.4)))
	for s: float in [1.0, -1.0]:
		if match_now != "" and s < 0.0:
			continue
		var ahead := Field.PITCH.x * s - at.x
		if ahead * s < 0.6 or there.x * s < (0.15 if match_now == "" else -0.15):
			continue
		var y := at.y + there.y / there.x * ahead if there.x * s > 0.05 else signf(there.y) * 9.0
		var side := clampf(y, -0.86, 0.86)
		if absf(y) < 0.98:
			return way
		var better := (Vector2(Field.PITCH.x * s, side) - at).normalized()
		var turn := there.angle_to(better)
		if match_now == "" and absf(turn) < deg_to_rad(24.0):
			return field.way_at(from, better)
		if match_now != "":
			# (In a match only one goal is meant: every kick bends toward it, as far as it can without looking odd.)
			return field.way_at(from, there.rotated(clampf(turn, -0.70, 0.70)))
	return way


## Has the ball gone where nobody plays? Then it comes back by itself.
func _mind_the_ball(delta: float) -> void:
	if _from_house >= 0.0:
		_out_of_the_house(delta)
		return
	if ball.held or kicker.is_busy():
		_lost = 0.0
		return
	var player: CharacterBody3D = world.player
	var near_her := player.global_position.distance_to(ball.global_position) < 4.0
	var off := absf(_ball_at.x) > 8.6 or absf(_ball_at.y) > 5.6
	var stuck := ball.velocity.length() < 0.4 and (ball.height() > 0.12 or _behind_something())
	if (off or stuck or ball.in_water) and not near_her:
		_lost += delta
	elif ball.in_water:
		_lost += delta * 0.5
	else:
		_lost = 0.0
	# Out of sight, in the water, or somewhere a cat cannot get it.
	var patience := 3.0 if ball.in_water or stuck else 9.0
	if ball.since_her < 6.0 and not ball.in_water:
		patience = 14.0
	if _lost > patience or _ball_at.length() > 45.0:
		_swallow()


## In a match the ball does not run away over the round planet, however hard somebody kicks: a little beyond
## the lines it turns back, as if off a hedge nobody sees.
func _keep_it_in() -> void:
	if ball.held or _from_house >= 0.0 or match_now != "play":
		return
	# Carried off behind a goal or away over the hill: the house of the balls gives it back to all of them.
	var gone := absf(_ball_at.x) > Field.PITCH.x + 1.7 or absf(_ball_at.y) > Field.PITCH.y + 1.8
	_out = _out + get_physics_process_delta_time() if gone else 0.0
	if _out > 0.5:
		_out = 0.0
		if kicker.is_busy():
			kicker._stop()
		_swallow()
		return
	var speed3 := field.flat(ball.global_position, ball.velocity)
	var speed := Vector2(speed3.x, speed3.z)
	var room := Field.PITCH + Vector2(0.25, 0.40)
	if absf(_ball_at.x) > Field.PITCH.x and absf(_ball_at.y) < 1.3:
		return  # (in the net)
	for axis in 2:
		var out := signf(_ball_at[axis])
		var over := absf(_ball_at[axis]) - room[axis]
		if over <= 0.0:
			continue
		var going := speed[axis] * out
		var back := Vector2.ZERO
		back[axis] = -out
		# (Like long grass, not like a wall: it must not fly from one end to the other.)
		var wanted := -clampf(going * 0.16, 1.2, 2.0) - minf(over, 1.2) * 1.3
		if going > wanted:
			if going > 2.0:
				var along := Vector2.ZERO
				along[1 - axis] = -speed[1 - axis] * 0.6
				ball.velocity += field.way_at(ball.global_position, along) * along.length()
			ball.velocity += field.way_at(ball.global_position, back) * (going - wanted)
			if going > 1.0:
				Noises.at(world, ball.global_position, "bounce", clampf(-19.0 + going, -18.0, -9.0), 0.75)
				Puffs.one(ball, ball.global_position - ball.up() * 0.1, ball.up() * 0.15, 0.05)


func _behind_something() -> bool:
	return absf(_ball_at.x) > 7.0 or _ball_at.y > 4.7


func _swallow() -> void:
	_lost = 0.0
	_from_house = 0.0
	if ball.is_visible_in_tree() and world.player.global_position.distance_to(ball.global_position) < 25.0:
		Puffs.ring(ball, ball.global_position, ball.up(), 5, 0.4)
		Noises.at(world, ball.global_position, "skittle_down", -6.0, 1.4)
	ball.held = true
	ball.visible = false
	ball.velocity = Vector3.ZERO


## The house shakes itself, and the ball rolls out of the chute.
func _out_of_the_house(delta: float) -> void:
	var before := _from_house
	_from_house += delta
	var t := _from_house
	var house := field.house
	const RUMBLE := 0.75
	if t < RUMBLE + 0.4:
		if before < 0.25 and t >= 0.25:
			Noises.at(world, house.global_position, "bounce", -2.0, 0.55)
		if before < 0.5 and t >= 0.5:
			Noises.at(world, house.global_position, "bounce", -1.0, 0.62)
		var k := sin(PI * clampf(t / (RUMBLE + 0.4), 0.0, 1.0))
		var wave := sin(t * 26.0) * 0.022 * k
		house.basis = house.basis.orthonormalized() * Basis.from_scale(Vector3(1.0 - wave, 1.0 + wave * 1.3, 1.0 - wave))
	elif house.basis.get_scale().distance_to(Vector3.ONE) > 0.0001:
		house.basis = house.basis.orthonormalized()
	if t >= RUMBLE:
		if before < RUMBLE:
			ball.visible = true
			Noises.at(world, _chute[0], "clack", -4.0, 0.7)
		var k := clampf((t - RUMBLE) / 0.62, 0.0, 1.0)
		var down := _chute[0].lerp(_chute[1], k * k * 0.75 + k * 0.25)
		var out := down.normalized()
		var was := ball.global_position
		ball.global_position = down + out * (Ball.RADIUS + 0.02)
		if before >= RUMBLE and delta > 0.0:
			ball.spin = out.cross((ball.global_position - was) / delta) / Ball.RADIUS
		if k >= 1.0:
			house.basis = house.basis.orthonormalized()
			_from_house = -1.0
			ball.held = false
			var from := field.where(ball.global_position)
			ball.kick(field.way_at(ball.global_position, Vector2(0.4, -1.2) - from) * Ball.speed_for(from.length() * 0.8) + out * 0.8, "house")


# ------------------------------------------------------------ the two who run

## Where a throw or a pass is wanted.
func _receiver() -> Vector2:
	if here:
		var player: CharacterBody3D = world.player
		var speed := field.flat(player.global_position, player.velocity)
		var to := _her + Vector2(speed.x, speed.z).limit_length(4.0) * 0.45
		return Vector2(clampf(to.x, -5.2, 5.0), clampf(to.y, -3.6, 3.6))
	return papu.at


func _play(delta: float) -> void:
	for cat: FieldCat in _wait:
		_wait[cat] = maxf(0.0, _wait[cat] - delta)
		cat.watch_point = ball.global_position
	_spot_time -= delta
	if _spot_time <= 0.0:
		_spot_time = randf_range(1.6, 2.8)
		_choose_spots()
	if _after_goal >= 0.0:
		_enjoy(delta)
		return
	if match_now == "start" or match_now == "over":
		return  # (the match tells them where to go)
	if match_now == "play":
		_play_match(delta)
	elif here:
		_play_with_her(delta)
	else:
		_play_alone(delta)


## Nice places to stand and wait for a pass.
func _choose_spots() -> void:
	if here:
		if match_now != "" and _ball_at.x < -1.0:
			# In a match he comes to help before their own goal.
			_spots[papu] = _on_pitch(Vector2(_ball_at.x - 0.2, _ball_at.y * 0.5 + (1.0 if _ball_at.y < 0.0 else -1.0)))
			return
		var toward := signf(5.0 - _her.x) if match_now != "" else (1.0 if _her.x < 4.0 else -1.0)
		var side := -1.0 if _her.y > 0.0 else 1.0
		_spots[papu] = _on_pitch(_her + Vector2(toward * randf_range(1.6, 3.0), side * randf_range(1.4, 2.2)))
		_spots[harppu] = _on_pitch(_her + Vector2(-toward * randf_range(0.4, 1.8), -side * randf_range(1.8, 2.6)))
	else:
		_spots[papu] = Vector2(randf_range(-3.4, -0.6), randf_range(-1.8, 1.8))
		_spots[harppu] = Vector2(randf_range(0.8, 3.0), randf_range(-1.8, 1.8))


func _on_pitch(at: Vector2) -> Vector2:
	return Vector2(clampf(at.x, -4.6, 4.4), clampf(at.y, -3.2, 3.2))


## Does nobody need the ball just now, so that a cat may go and get it for her?
func _is_free() -> bool:
	if ball.held or keeper.has_it() or kicker.is_busy():
		return false
	var hers := _her.distance_to(_ball_at)
	return ball.since_her > 1.1 and hers > 1.7 and ball.velocity.length() < 5.0


func _play_with_her(delta: float) -> void:
	var free := _is_free()
	var in_reach := absf(_ball_at.x) < 9.5 and absf(_ball_at.y) < 6.5
	if not free or not in_reach:
		_chaser = null
	elif _chaser == null:
		_chaser = papu if papu.at.distance_to(_ball_at) < harppu.at.distance_to(_ball_at) + 0.4 else harppu
	for cat: FieldCat in [papu, harppu]:
		if cat == _chaser:
			_pass_to(cat, _receiver(), delta, 0.45)
		elif not _touch_on(cat):
			var place: Vector2 = _spots[cat]
			if place.distance_to(_ball_at) < 0.8:
				place += (place - _ball_at).normalized() * 0.9
			if cat.come(place, 3.1, delta, 0.30):
				cat.linger(delta, _her if ball.held else _ball_at, 3.5)


## Runs behind the ball (seen from `to`), and hits it there.
func _pass_to(cat: FieldCat, to: Vector2, delta: float, more := 0.5, by_ground := true) -> void:
	if cat.is_busy():
		cat.stay(delta)
		cat.face(to, delta, 1.4)
		if cat.playing == "bat" and cat.play_time >= 0.19 and _wait[cat] <= 0.0:
			_wait[cat] = 0.7
			if cat.at.distance_to(_ball_at) < 0.75:
				var way := (to - _ball_at)
				var far := way.length()
				var speed := Ball.speed_for(far + more)
				var out := ball.up()
				ball.kick(field.way_at(ball.global_position, way) * speed + out * (0.9 if by_ground else 3.0), String(cat.name))
				Noises.at(world, ball.global_position, "boot", -7.0, 1.3)
				Puffs.one(ball, ball.global_position - out * 0.1, out * 0.12, 0.04)
				_chaser = null
		return
	var speed3 := field.flat(ball.global_position, ball.velocity)
	var moving := Vector2(speed3.x, speed3.z)
	var soon := _ball_at + moving * clampf(cat.at.distance_to(_ball_at) / 4.2, 0.0, 0.8)
	var way := (to - soon).normalized()
	var behind := soon - way * 0.37
	# (Not through the ball: round it.)
	if (cat.at - soon).dot(way) > 0.05 and cat.at.distance_to(soon) < 1.2:
		var side := signf(way.cross(cat.at - soon))
		behind = soon + way.orthogonal() * -(side if side != 0.0 else 1.0) * 0.55 - way * 0.25
	cat.come(behind, 4.3, delta, 0.10)
	var near := cat.at.distance_to(_ball_at)
	if near < 0.52 and moving.length() > 1.2 and _wait[cat] <= 0.0:
		# Stops it first.
		ball.velocity *= 0.25
		_wait[cat] = 0.12
	if near < 0.50 and moving.length() < 1.6 and (cat.at - _ball_at).dot(way) < -0.12 and _wait[cat] <= 0.0 and ball.height() < 0.4:
		cat.side = -1.0 if cat.way.cross(_ball_at - cat.at) < 0.0 else 1.0
		cat.play("bat", 0.05)


## The ball rolls right to a cat that waits: it plays it on with one touch.
func _touch_on(cat: FieldCat) -> bool:
	if cat.is_busy():
		_pass_to(cat, _receiver(), 0.016)
		return true
	if _wait[cat] > 0.0 or ball.held or kicker.is_busy() or ball.height() > 0.4 or cat.at.distance_to(_ball_at) > 0.55:
		return false
	if ball.velocity.length() < 0.8 or _last == String(cat.name):
		return false
	_wait[cat] = 0.0
	ball.velocity *= 0.3
	cat.side = -1.0 if cat.way.cross(_ball_at - cat.at) < 0.0 else 1.0
	cat.play("bat", 0.05)
	return true


## Nobody is there: they pass it between them, and now and then one shoots.
func _play_alone(delta: float) -> void:
	if ball.held or keeper.has_it():
		for cat: FieldCat in [papu, harppu]:
			cat.linger(delta, _ball_at)
		return
	var inside := absf(_ball_at.x) < 9.5 and absf(_ball_at.y) < 6.5
	if _chaser == null and inside and (ball.velocity.length() < 1.2 or ball.since_touch > 2.0):
		_chaser = papu if papu.at.distance_to(_ball_at) < harppu.at.distance_to(_ball_at) else harppu
	for cat: FieldCat in [papu, harppu]:
		var other := harppu if cat == papu else papu
		if cat == _chaser and inside:
			_pass_to(cat, other.at + (cat.at - other.at).normalized() * 0.3, delta, 0.1)
		elif cat.come(_spots.get(cat, cat.at), 1.5, delta, 0.6):
			cat.linger(delta, _ball_at, 4.0)


## Cats do not stand in each other, nor in her.
func _keep_apart(cat: FieldCat, delta: float) -> void:
	var others: Array[Vector2] = [_her, keeper.at, harppu.at if cat == papu else papu.at]
	for other in others:
		var off := cat.at - other
		var far := off.length()
		if far < 0.55 and far > 0.01:
			cat.at += off / far * (0.55 - far) * minf(1.0, delta * 9.0)


# ------------------------------------------------------------ goals

func _goal(goal: Node3D) -> void:
	if _after_goal >= 0.0 or match_now == "over" or match_now == "start" or _from_house >= 0.0:
		return
	_after_goal = 0.0
	_goal_in = goal
	_goal_by = _last
	_chaser = null
	if goal == field.east:
		keeper.beaten()
	var for_red := goal == field.east
	if match_now == "play":
		if for_red:
			red += 1
		else:
			blue += 1
	elif _last == "her":
		_free_goals += 1
		red = _free_goals
		games.count("football", "goals")
	var away: float = world.player.global_position.distance_to(goal.global_position)
	if here or away < 25.0:
		Noises.at(world, goal.global_position, "cheer", 0.0 if here else -8.0, randf_range(0.97, 1.05))
	if _last == "her" and here:
		world.player.girl.celebrate()
	var glad := match_now != "play" or for_red
	if glad and (here or match_now != ""):
		for s: float in [-1.0, 1.0]:
			Confetti.burst(world, goal.global_transform * Vector3(1.25 * s, 1.35, 0.0), 14)
	for k in crowd.size():
		var cat := crowd[k]
		get_tree().create_timer(0.08 + 0.13 * k).timeout.connect(func() -> void: _jump_up(cat))
	if here and (_free_goals % GOALS == 1 or match_now != ""):
		crowd[randi() % crowd.size()].say("Maali!", 1.6)


func _jump_up(cat: PlayCat) -> void:
	if is_instance_valid(cat) and cat.is_inside_tree():
		cat.play("cheer", 0.12)


## The joy after a goal; then the ball goes back into play.
func _enjoy(delta: float) -> void:
	_after_goal += delta
	var for_red := _goal_in == field.east
	for cat: FieldCat in [papu, harppu]:
		var glad: bool = match_now == "" or (cat == papu) == for_red
		if _after_goal < 0.12:
			cat.stay(delta)
		elif _after_goal < 1.75:
			cat.stay(delta)
			if cat.playing == "" and _after_goal < 0.5:
				cat.play("cheer" if glad else "glum", 0.15)
			cat.face(_her if here else _ball_at, delta)
	if _after_goal < 1.75:
		return
	for cat: FieldCat in [papu, harppu]:
		if cat.playing == "glum":
			cat.play("", 0.2)
	if match_now == "play":
		_after_goal = -1.0
		if red >= GOALS or blue >= GOALS:
			_end_match(true)
		else:
			_kick_off()
		return
	# Free play: Koppari throws it out of his net himself, Harppu gets it out of the other.
	if for_red:
		if ball.held or _ball_at.x < 5.4 or _after_goal > 9.0:
			_after_goal = -1.0
		else:
			for cat: FieldCat in [papu, harppu]:
				if cat.come(_spots[cat], 2.6, delta, 0.3):
					cat.linger(delta, _ball_at)
	else:
		if _ball_at.x > -5.6 or _after_goal > 8.0 or ball.held:
			_after_goal = -1.0
		else:
			_fetch_from_net(harppu, delta)
			if papu.come(_spots[papu], 2.6, delta, 0.3):
				papu.linger(delta, _ball_at)
	if _after_goal < 0.0 and _free_goals >= GOALS:
		_free_goals = 0
		red = 0
		games.reward("football", 1)


## In through the mouth of the goal in the west, and the ball out of it.
func _fetch_from_net(cat: FieldCat, delta: float) -> void:
	if cat.is_busy():
		cat.stay(delta)
		cat.face(Vector2(-2.0, _ball_at.y * 0.4), delta, 1.4)
		if cat.playing == "bat" and cat.play_time >= 0.19 and _wait[cat] <= 0.0:
			_wait[cat] = 0.6
			var to := Vector2(-1.5, 0.0) - _ball_at
			ball.kick(field.way_at(ball.global_position, to) * 5.4 + ball.up() * 0.7, String(cat.name))
			Noises.at(world, ball.global_position, "boot", -7.0, 1.25)
		return
	var behind := Vector2(maxf(_ball_at.x - 0.34, -6.62), _ball_at.y)
	var walls := cat.walls
	cat.walls = []
	if cat.at.x > -5.4 and absf(cat.at.y) > 0.9:
		cat.come(Vector2(-5.2, clampf(cat.at.y, -0.8, 0.8)), 3.6, delta)
	elif cat.come(behind, 2.8, delta, 0.12) or cat.at.distance_to(_ball_at) < 0.30:
		if ball.velocity.length() < 1.0:
			cat.play("bat", 0.05)
	cat.walls = walls


# ------------------------------------------------------------ the match

func _add_bell() -> void:
	var spot := Spot.new()
	spot.line = "[E]  Aloita ottelu"
	spot.near = 1.5
	spot.may = func() -> bool: return match_now == "" and _from_house < 0.0 and not keeper.holding
	spot.used.connect(_ring_the_bell)
	field.bell.add_child(spot)
	spot.position = Vector3(0.0, -1.2, -0.25)


func _ring_the_bell() -> void:
	_bell_speed = 7.5
	Sfx.play("bell", -3.0, 1.5)
	start_match()


func start_match() -> void:
	match_now = "start"
	_phase = 0.0
	red = 0
	blue = 0
	_free_goals = 0
	_after_goal = -1.0
	here = true


## After a goal, and at the beginning: everybody goes to their place, and Papu brings the ball.
func _kick_off() -> void:
	match_now = "start"
	_phase = 0.0


func _mind_the_match(delta: float) -> void:
	if match_now == "":
		return
	_phase += delta
	match match_now:
		"start": _get_ready(delta)
		"over": _say_goodbye(delta)
	if match_now != "":
		var to: Vector2 = Vector2(5.6, 0.0)
		keeper.skill = 0.50 + 0.016 * minf(games.noted("football", "won"), 8.0) if red > blue else (0.36 if red == blue else 0.20)
		kicker.allowed = match_now == "play" or match_now == "over"
		if to == Vector2.ZERO:
			return


func _get_ready(delta: float) -> void:
	for cat: FieldCat in [papu, harppu]:
		cat.watch_point = ball.global_position
	var there := harppu.come(Vector2(1.5, 0.35), 3.6, delta, 0.12)
	if there:
		harppu.stay(delta)
		harppu.face(Vector2(0.0, 0.0), delta)
	if ball.held and not keeper.holding and _from_house < 0.0 and _carrier != papu:
		return
	if keeper.has_it():
		# Koppari throws it out to Papu.
		papu.come(Vector2(1.0, -0.4), 3.4, delta, 0.2)
		return
	if _ball_at.length() < 0.22 and _carrier == null:
		ball.velocity *= exp(-9.0 * delta)
		if papu.come(Vector2(-1.3, -1.5), 3.0, delta, 0.15):
			papu.stay(delta)
			papu.face(_ball_at, delta)
			if there and _phase > 1.2:
				match_now = "play"
				_phase = 0.0
				_wait[harppu] = 1.6
				Noises.play("ref", -6.0)
		return
	_bring_ball(papu, Vector2.ZERO, delta)


var _carrier: FieldCat


## Papu pushes the ball along with its nose and its paws, to where it belongs.
func _bring_ball(cat: FieldCat, to: Vector2, delta: float) -> void:
	if _carrier == null:
		var inside_net := absf(_ball_at.x) > 5.9 and absf(_ball_at.y) < 1.3
		var walls := cat.walls
		if inside_net:
			if absf(cat.at.x) < 5.5 or absf(cat.at.y) > 1.2:
				if cat.at.distance_to(Vector2(signf(_ball_at.x) * 5.3, clampf(_ball_at.y, -0.7, 0.7))) > 0.3:
					cat.come(Vector2(signf(_ball_at.x) * 5.3, clampf(_ball_at.y, -0.7, 0.7)), 4.6, delta, 0.25)
					return
			cat.walls = []
		cat.come(_ball_at, 4.6, delta, 0.30)
		cat.walls = walls
		if cat.at.distance_to(_ball_at) < 0.42 and ball.height() < 0.5:
			_carrier = cat
			ball.held = true
		elif _phase > 9.0:
			_swallow()
			_phase = 0.0
		return
	var walls_were := cat.walls
	if absf(cat.at.x) > 5.4:
		cat.walls = []
	var done := cat.come(to - (to - cat.at).normalized() * 0.33, 3.0, delta, 0.06)
	cat.walls = walls_were
	var spot: Vector2 = cat.at + cat.way * 0.36 * cat.size
	var was := ball.global_position
	var goal_point := field.spot(spot, Ball.RADIUS)
	ball.global_position = was.lerp(goal_point, 1.0 - exp(-16.0 * delta))
	ball.spin = ball.up().cross((ball.global_position - was) / maxf(delta, 0.0001)) / Ball.RADIUS
	if done:
		_let_go_of_ball()


func _let_go_of_ball() -> void:
	if _carrier != null:
		_carrier = null
		ball.held = false
		ball.velocity = Vector3.ZERO
		ball.spin = Vector3.ZERO


## Where Papu plays it in a match: to her, or ahead when she is behind it; near the goal he shoots himself.
func _forward() -> Vector2:
	if _ball_at.x > 3.4:
		return Vector2(6.0, 0.5)
	if _her.x > _ball_at.x - 0.5:
		return _receiver()
	return Vector2(minf(_ball_at.x + 3.6, 4.6), _ball_at.y * 0.5)


## Harppu wants the ball, and to put it into the goal where Torkku sleeps. He is not very quick.
func _play_match(delta: float) -> void:
	_let_go_of_ball()
	# Papu helps: he waits for a pass, and plays a ball that nobody has to her.
	if not ball.held and not keeper.has_it() and not kicker.is_busy() and ball.since_her > 0.9 and _her.distance_to(_ball_at) > (2.0 if _ball_at.x > -2.0 else 1.2) and papu.at.distance_to(_ball_at) < harppu.at.distance_to(_ball_at) + 0.6:
		_pass_to(papu, _forward(), delta)
	elif papu.is_busy():
		_pass_to(papu, _forward(), delta)
	elif not _touch_on(papu):
		if papu.come(_spots[papu], 3.3, delta, 0.3):
			papu.linger(delta, _ball_at, 9.0)
	if harppu.is_busy():
		_shoot(harppu, delta)
		return
	if ball.held or keeper.has_it():
		harppu.come(Vector2(1.2, 0.8), 2.6, delta, 0.3)
		return
	var behind_him := _ball_at + Vector2(0.36, 0.0)
	# (He never runs away from her: the more goals he has, the more he dawdles.)
	# When she has won often he takes it more seriously, as long as she leads.
	var practice: float = minf(games.noted("football", "won"), 8.0) / 8.0
	var pace_now := 2.6 + (0.7 if red > blue else 0.3) * practice if blue <= red else (2.0 if blue < 2 else 1.6)
	if _wait[harppu] > 0.0:
		pace_now *= 0.45
	var to_goal := (Vector2(-6.0, -0.35) - _ball_at).normalized()
	behind_him = _ball_at - to_goal * 0.34
	harppu.come(behind_him, pace_now, delta, 0.08)
	var near := harppu.at.distance_to(_ball_at)
	if near < 0.50 and _wait[harppu] <= 0.0 and ball.height() < 0.45 and ball.since_her > 0.22 and not kicker.is_busy():
		if (harppu.at - _ball_at).dot(to_goal) < 0.12:
			if _ball_at.x < -2.4:
				ball.velocity *= 0.3
				harppu.side = -1.0 if harppu.way.cross(_ball_at - harppu.at) < 0.0 else 1.0
				harppu.play("bat", 0.05)
			else:
				# Along with it, in short touches.
				ball.kick(field.way_at(ball.global_position, to_goal.rotated(randf_range(-0.35, 0.35))) * 3.4 + ball.up() * 0.5, "Harppu")
				Noises.at(world, ball.global_position, "boot", -11.0, 1.35)
				_wait[harppu] = 0.55


func _shoot(cat: FieldCat, delta: float) -> void:
	cat.stay(delta)
	var to := Vector2(-6.0, randf_range(-1.0, 0.9))
	cat.face(to, delta, 1.4)
	if cat.playing == "bat" and cat.play_time >= 0.19 and _wait[cat] <= 0.0:
		_wait[cat] = 1.5
		if cat.at.distance_to(_ball_at) < 0.8:
			var off := randf_range(-0.20, 0.20)
			var kind := 0.5 if red >= blue else (0.88 if games.noted("football", "won") > 0 else 1.0)
			if blue == GOALS - 1 and randf() < kind:
				# Past the post, and he is sorry about it: she still gets her turn.
				off = 0.0
				to = Vector2(-6.0, 1.75 * (1.0 if _ball_at.y > 0.0 else -1.0))
			ball.kick(field.way_at(ball.global_position, (to - _ball_at).rotated(off)) * 6.0 + ball.up() * 1.4, "Harppu")
			Noises.at(world, ball.global_position, "boot", -4.0, 1.1)


## Three goals: the long whistle, and everybody comes to her.
func _end_match(finished: bool) -> void:
	_let_go_of_ball()
	kicker.allowed = true
	keeper.skill = 0.42
	if not finished:
		match_now = ""
		red = 0
		blue = 0
		return
	match_now = "over"
	_phase = 0.0
	Noises.play("ref_long", -6.0)


func _say_goodbye(delta: float) -> void:
	var won := red > blue
	var before := _phase - delta
	for k in 2:
		var cat: FieldCat = [papu, harppu][k]
		var place := _her + (cat.at - _her).normalized() * 0.95
		if _phase < 1.1 and cat.at.distance_to(_her) > 1.2:
			cat.come(place, 4.4, delta, 0.1)
		else:
			cat.stay(delta)
			cat.face(_her, delta)
			if cat.playing == "" and _phase < 3.6:
				cat.play("cheer", 0.15)
	if before < 0.75 and _phase >= 0.75:
		Noises.play("cheer", 0.0, 1.0)
		for cat in crowd:
			_jump_up(cat)
		if won:
			var player: CharacterBody3D = world.player
			player.girl.celebrate()
			var up: Vector3 = player.global_position.normalized()
			Confetti.burst(world, player.global_position + up * 1.9, 46)
			games.reward("football", WON)
		else:
			harppu.say("Hyvä peli!", 2.2)
			games.reward("football", PLAYED)
	if before < 2.4 and _phase >= 2.4 and won:
		games.won("football")
	if _phase > 4.6:
		match_now = ""
		red = 0
		blue = 0


# ------------------------------------------------------------ the board with the wooden balls

## The balls slide along the wire, one after the other, from the left to the right.
func _slide_beads(delta: float) -> void:
	for color: String in ["red", "blue"]:
		var goals := mini(red if color == "red" else blue, GOALS)
		for k in GOALS:
			var bone := "%s%d" % [color, k]
			# The first goal moves the ball that is furthest to the right.
			var counted := GOALS - 1 - k < goals
			var want := (0.40 - 0.128 * (GOALS - 1 - k)) if counted else (-0.76 + 0.128 * k)
			var now: float = _beads.get(bone, want)
			if not is_equal_approx(now, want):
				var next := move_toward(now, want, delta * 2.6)
				if is_equal_approx(next, want) and delta < 0.5:
					Noises.at(world, field.board.global_position, "clack", -5.0, randf_range(0.95, 1.05))
				now = next
				_beads[bone] = now
			field.score.set_bone_pose_position(field.score.find_bone(bone), Vector3(-now, 1.555 if color == "red" else 1.165, -0.105))


# ------------------------------------------------------------ those who do not run

func _wake_torkku(speed: float) -> void:
	if speed < 1.0:
		return
	Noises.at(world, torkku.global_position, "bounce", -6.0, 0.7)
	if _torkku_awake <= 0.0:
		Sfx.play("meow2", -13.0, 0.72)
	_torkku_awake = 3.2
	torkku.wiggle()


## The ball has hit his belly: he opens his eyes, looks where it goes, and sleeps on.
func _torkku_wakes(delta: float) -> void:
	_torkku_awake = maxf(0.0, _torkku_awake - delta)
	torkku.rest = "loaf" if _torkku_awake > 0.0 else "sleep"
	torkku.watching = _torkku_awake > 0.0
	torkku.watch_point = ball.global_position


# ------------------------------------------------------------ places to sit and watch

func _add_seats() -> void:
	var seats := []
	for mark: String in ["low0", "low1", "high1"]:
		seats.append([Clay.mark("game_stand", mark), 0.0])
	Props.rest(field.stand, "sit", seats)
