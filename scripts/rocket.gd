extends Node3D
## The rocket. At first it is old and broken (it leans, smokes, and has holes
## where its parts belong); quests.gd fits the parts as she finds them. Once it
## is fixed she can fly it herself, anywhere on every planet and between them.
##
## Flying works like walking, so there is nothing new to learn:
##   left stick   fly the way the camera looks, or sideways and back
##   right stick  look around
##   ✕            up, away from the ground
##   ○            faster
##   □            land on the spot marked with a ring
## Nothing pulls the rocket down: let go of everything and it stops and floats.
##
## Near the ground the rocket always slows down and turns itself bottom down,
## and it only ever lands on open ground, so a landing cannot go wrong. Getting
## low enough lands it too, without □.
##
## space.gd makes this and sets `space`. The player hands over to fly() on every
## physics step for as long as she is inside.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Model := preload("res://scripts/rocket_model.gd")
const MagicDust := preload("res://scripts/magic_dust.gd")
const Planet := preload("res://scripts/planet.gd")

enum Mode { PARKED, COUNTDOWN, RISING, FLYING, LANDING }

## From the bottom of the rocket to its middle, which it turns around.
const MIDDLE := 2.2
## How far above the rocket the camera rises in space, in metres.
const ABOVE := 3.6
const COUNTDOWN := ["Kolme...", "Kaksi...", "Yksi...", "Lähtö!"]
const COUNT_TIME := 0.7
## Taking off: it rises by itself to this height, clear of every roof and tree.
const CLEAR_HEIGHT := 17.0
const RISE_SPEED := 13.0
## Flying lower than this lands the rocket.
const LOWEST := 13.0
## From this height down □ lands it, and "forward" means along the ground.
const NEAR_HEIGHT := 55.0
## Coming down past this height it turns itself bottom down.
const FLIP_HEIGHT := 75.0
## Top speeds near the ground and out in space, and how much faster ○ is.
const SLOW_SPEED := 13.0
const SPACE_SPEED := 34.0
const TURBO := 1.6
const ACCEL := 24.0
## How fast it turns itself, in radians per second.
const TURN_RATE := 2.0
## It slows down so that it never comes toward the ground faster than this
## many metres per second for each metre that is left.
const BRAKING := 0.8
## While landing it waits at this height until it is upright and over its spot.
const HOVER := 12.0
## For this many steps after a landing □ does not start it again, so that a
## child tapping □ all the way down really gets out.
const REST := 80
## The furthest from a planet it will go before it turns back by itself.
const EDGE := 290.0
## The radius of open ground it needs: room for the rocket, and for her beside it.
const ROOM := 2.6

## Set by space.gd.
var space
## Set by quests.gd, which knows the story.
var quests
var mode := Mode.PARKED
var velocity := Vector3.ZERO

var _model: Node3D
var _engine: Node3D
var _window: Node3D
var _stone: Node3D
var _holes: Array[Node3D] = []
var _star: Array[Node3D] = []  # the one on its nose: dull, and shining
var _wear: Node3D  # planks, a patch and ivy, until it is fixed
var _mark: Label3D
var _leak: CPUParticles3D
var _flame: Node3D
## The glittering trail it leaves out in space.
var dust: MagicDust
var _puffs: CPUParticles3D
var _seat: Node3D
var _ring: Node3D
var _hum: AudioStreamPlayer
var _pilot: CharacterBody3D
var _time := 0.0
var _clock := 0.0
var _counted := 0
var _spot := Vector3.ZERO
var _look_again := 0.0
var _told_edge := -100.0
var _landed_at := -REST
## Coming after her by itself: how many seconds are left, on which planet, and where it will stand.
const COME_TIME := 4.0
const COME_FROM := 45.0
var _coming := 0.0
var _lands_on: Node3D
var _lands_at := Transform3D.IDENTITY
var _power := 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("pointed_at")
	_build()


# ------------------------------------------------------------ standing on the ground

## Puts the rocket where it was left when the game was saved (or at its home).
func put_back() -> void:
	var dir: Vector3 = space.here.rocket_home()
	var saved = Game.extra.get("rocket_at")
	if Game.extra.get("rocket_fixed", false) and typeof(saved) == TYPE_ARRAY and saved.size() == 3:
		var place := Vector3(float(saved[0]), float(saved[1]), float(saved[2]))
		if place.is_finite() and place.length() > 0.5:
			place = place.normalized()
			# Not where a river or the high railway has been built since the game was saved.
			if space.here.planet.bank_distance(place) > 1.0 and space.here.planet.high_distance(place) > 4.0:
				dir = place
	stand_at(dir)


## Stands it on the ground at `dir`.
func stand_at(dir: Vector3) -> void:
	mode = Mode.PARKED
	velocity = Vector3.ZERO
	_coming = 0.0
	_flame.visible = false
	global_transform = Transform3D(space.here.planet.upright_basis(dir, space.here.planet.plaza_dir),
			space.here.planet.ground_point(dir))


## She has flown to this planet by herself, with the jetpack: the rocket comes after her and lands at `dir`.
func come_to(dir: Vector3) -> void:
	stand_at(dir)
	_lands_on = space.here
	_lands_at = global_transform
	_coming = COME_TIME
	_come_down(0.0)


func is_coming() -> bool:
	return _coming > 0.0


func _come_down(delta: float) -> void:
	_coming = maxf(0.0, _coming - delta)
	if _lands_on != space.here:
		_coming = 0.0  # (she is off again already)
		global_transform = _lands_at.translated(_lands_on.position)
	else:
		var left := _coming / COME_TIME
		global_transform = _lands_at.translated(_lands_at.basis.y.normalized() * COME_FROM * left * left)
	_flame.visible = _coming > 0.0
	_flame.scale = Vector3(1.0, 0.8 + 0.12 * sin(_time * 40.0), 1.0)
	_puffs.emitting = _coming > 0.0 and _coming < 1.6
	if _coming <= 0.0 and _lands_on == space.here:
		Sfx.play("land", -8.0, 0.7)


## A place to stand right beside it.
func beside() -> Vector3:
	return (global_position - global_basis.z.normalized() * 1.9).normalized()


func in_flight() -> bool:
	return mode != Mode.PARKED


func body_rid() -> RID:
	var body: StaticBody3D = _model.find_children("*", "StaticBody3D", true, false)[0]
	return body.get_rid()


## Another rocket that looks like this one with all its parts in place, only to
## look at (the other girl's, friend.gd). Its flame is the child "Flame".
func picture() -> Node3D:
	var copy := Node3D.new()
	var shell: Node3D = _model.duplicate(0)
	shell.rotation = Vector3.ZERO  # (this one may be broken and lean)
	for part: Node3D in [_engine, _window, _stone]:
		(shell.get_child(part.get_index()) as Node3D).visible = true
	for old: Node3D in _holes + [_wear, _star[0]]:
		(shell.get_child(old.get_index()) as Node3D).visible = false
	(shell.get_child(_star[1].get_index()) as Node3D).visible = true
	for body in shell.find_children("*", "CollisionObject3D", true, false):
		body.free()
	copy.add_child(shell)
	var flame: Node3D = _flame.duplicate(0)
	flame.name = "Flame"
	copy.add_child(flame)
	return copy


func show_parts(engine: bool, window: bool, stone: bool) -> void:
	_engine.visible = engine
	_window.visible = window
	_stone.visible = stone
	_holes[0].visible = not engine
	_holes[1].visible = not window
	_holes[2].visible = not stone
	var fixed := engine and window and stone
	_leak.emitting = not fixed
	_wear.visible = not fixed
	_star[0].visible = not fixed
	_star[1].visible = fixed
	# A broken rocket leans a little; a fixed one stands straight.
	_model.rotation_degrees.z = 0.0 if fixed else 7.0


func set_mark(text: String) -> void:
	_mark.text = text
	_mark.visible = text != "" and not in_flight()


func reach_distance(from: Vector3) -> float:
	if in_flight() or is_coming() or Engine.get_physics_frames() - _landed_at < REST:
		return INF
	return from.distance_to(global_position) - 0.6


func prompt() -> String:
	match mode:
		Mode.COUNTDOWN, Mode.RISING, Mode.LANDING:
			return ""
		Mode.FLYING:
			return "[E]  Laskeudu" if _height() < NEAR_HEIGHT else ""
	if quests == null:
		return ""
	if quests.can_fly():
		return "[E]  Lennä!"
	if Game.has("rocket_engine") and Game.has("rocket_window"):
		return "[E]  Laita osat paikalleen"
	for pair in [["rocket_engine", "moottori"], ["rocket_window", "ikkuna"], ["magic_stone", "taikakivi"]]:
		if Game.has(pair[0]):
			return "[E]  Laita " + pair[1] + " paikalleen"
	return "[E]  Katso rakettia"


func interact(_who: Node) -> void:
	quests.use_rocket()


## What pointer.gd shows: where the rocket is, if she has left it somewhere and walked off.
func pointer_info() -> Dictionary:
	if in_flight() or is_coming() or not Game.extra.get("rocket_fixed", false) or space.player.indoors \
			or (space.player.riding and space.player.boat == null and space.vehicle() == null):
		return {}
	var dir := global_position.normalized()
	var planet: Planet = space.here.planet
	if space.rocket_land() != space.here:
		# On the planet next door: the way there is to the clearing.
		if space.here.neighbour == null or space.here.by_the_clearing(space.player.global_position):
			return {}
		return {"point": planet.ground_point(space.here.clearing()) + space.here.clearing() * 4.5, "text": "Raketti", "color": Pal.SCARLET, "on_ground": true, "rocket": true}
	var up := planet.up_at(global_position)
	if space.here == space.home and planet.arc(dir, space.home.rocket_home()) < 4.0:
		return {}  # it stands where it always has
	if planet.arc(dir, space.player.global_position.normalized()) < 14.0:
		return {}
	return {"point": global_position + up * 4.5, "text": "Raketti", "color": Pal.SCARLET, "on_ground": true, "rocket": true}


# ------------------------------------------------------------ flying

## She climbs in and the countdown begins.
func climb_in(who: CharacterBody3D) -> void:
	if in_flight():
		return
	_pilot = who
	mode = Mode.COUNTDOWN
	_clock = 0.0
	_counted = 0
	_power = 0.0
	_mark.visible = false
	who.pilot(self, _seat)
	space.rig.take_off(body_rid(), global_position + global_basis.y * MIDDLE)
	_hum.play()
	_show_guide(true)


## The buttons for flying are shown until she has found her first planet.
func _show_guide(on: bool) -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.call("show_guide", "rocket" if on else "", quests != null and not quests.visited().is_empty())


## How high the bottom of the rocket is above the ground, in metres.
func _height() -> float:
	var away := global_position.length()
	var ball: float = space.here.planet.ground_radius
	if space.here.planet.cube_edge > 0.0:
		return space.here.planet.high(global_position)
	if away > ball + 60.0:
		return away - ball
	return away - space.here.planet.height(global_position / away)


## One step of flying, called by the player while she is inside.
func fly(delta: float) -> void:
	var blocked := Game.input_blocked()
	var up := Planet.up(global_position)
	var height := _height()
	_clock += delta
	match mode:
		Mode.COUNTDOWN:
			_count_down()
		Mode.RISING:
			velocity = velocity.move_toward(up * RISE_SPEED, 9.0 * delta)
			_turn_toward(up, delta)
			if height > CLEAR_HEIGHT:
				mode = Mode.FLYING
		Mode.FLYING:
			_steer(delta, blocked, up, height)
		Mode.LANDING:
			_land(delta, blocked, up, height)
	_move(delta)
	if mode == Mode.PARKED:
		return  # it has just touched down and she has climbed out

	if mode != Mode.LANDING:
		space.check_planet()  # (the place it lands on is on this planet)
	up = Planet.up(global_position)
	height = _height()
	_mark_spot(delta, height)
	_show_power(delta, height)
	_pilot.global_transform = _seat.global_transform.orthonormalized()
	var level := clampf(inverse_lerp(NEAR_HEIGHT + 25.0, NEAR_HEIGHT - 15.0, height), 0.0, 1.0)
	# The planets are so small that from up here its edge is far below eye level.
	# Look far enough down to have that edge in the lower half of the picture.
	var ball: float = space.here.planet.ground_radius
	var edge := acos(clampf(ball / (ball + maxf(height, 0.0)), 0.0, 1.0))
	var slope := -maxf(deg_to_rad(16.0), edge - deg_to_rad(14.0))
	if mode == Mode.LANDING:
		# Further down, to see the ring she is landing on, and level again at the end.
		slope = -lerpf(deg_to_rad(16.0), deg_to_rad(38.0), smoothstep(1.0, 9.0, height))
	# Out in space the camera rises above it, so that she sees the whole rocket and
	# its trail, and not only its engines from behind.
	var over: Vector3 = space.rig.global_basis.y * ABOVE * smoothstep(0.2, 1.0, space.spaceness)
	space.rig.fly(delta, global_position + global_basis.y * MIDDLE + over, up, level, slope,
			mode == Mode.LANDING or mode == Mode.COUNTDOWN, velocity.length() / SPACE_SPEED)
	Game.set_prompt("" if Game.ui_open else prompt())
	if not blocked and Input.is_action_just_pressed("interact") and mode == Mode.FLYING:
		if height < NEAR_HEIGHT:
			start_landing()
		else:
			Sfx.play("blip")
			Game.toast.emit("Lennä ensin lähemmäs planeettaa!")


func _count_down() -> void:
	if _clock < _counted * COUNT_TIME:
		return
	if _counted < COUNTDOWN.size():
		Game.toast.emit(COUNTDOWN[_counted])
		Sfx.play("blip" if _counted < COUNTDOWN.size() - 1 else "whistle")
		_counted += 1
		if _counted == COUNTDOWN.size():
			mode = Mode.RISING


## The way she pushes the stick, as an arrow in space. Its length is at most 1.
func _wish(delta: float, blocked: bool, up: Vector3, height: float) -> Vector3:
	if blocked:
		return Vector3.ZERO
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var look: Basis = space.rig.global_basis
	var ahead := -look.z
	# How much the ground matters here: 1 low down, 0 out in space.
	var near := clampf(inverse_lerp(NEAR_HEIGHT, NEAR_HEIGHT - 20.0, height), 0.0, 1.0)
	if near > 0.0:
		# Low down, "forward" means along the ground, unless she looks steeply
		# down or a little up: then that is where she is going.
		var slope := ahead.dot(up)
		var flat := (ahead - up * slope).normalized()
		var kept := signf(slope) * smoothstep(0.82, 0.96, absf(slope))
		if slope > 0.0:
			kept = smoothstep(0.1, 0.6, slope)
		var eased := (flat * sqrt(maxf(0.0, 1.0 - kept * kept)) + up * kept).normalized()
		ahead = ahead.lerp(eased, near).normalized()
	var wish := ahead * -stick.y + look.x * stick.x
	if Input.is_action_pressed("jump"):
		wish += up.lerp(look.y, 1.0 - near).normalized()
	# Pushing sideways also turns the view a little, so one stick is enough.
	space.rig.lean_look(stick.x * 0.9 * delta)
	return wish.limit_length(1.0)


func _steer(delta: float, blocked: bool, up: Vector3, height: float) -> void:
	var wish := _wish(delta, blocked, up, height)
	var top := lerpf(SLOW_SPEED, SPACE_SPEED, smoothstep(CLEAR_HEIGHT, NEAR_HEIGHT * 1.6, height))
	if not blocked and Input.is_action_pressed("run"):
		top *= TURBO
	if global_position.length() - space.here.planet.ground_radius > EDGE:
		# There is nothing further out, so the rocket turns round by itself.
		wish = -up
		if _time - _told_edge > 8.0:
			_told_edge = _time
			Game.toast.emit("Polttoaine ei riitä kauemmas. Käännytään takaisin!")
	velocity = velocity.move_toward(wish * top, ACCEL * delta)
	# Coming toward the ground it slows down, more and more.
	var inward := -velocity.dot(up)
	var allowed := 2.5 + maxf(0.0, height - LOWEST) * BRAKING
	if inward > allowed:
		velocity += up * (inward - allowed)
	if height < LOWEST:
		start_landing()
		return
	# Which way the nose points: where it is going out in space, and up near the
	# ground, leaning a little toward where it is going.
	if height < FLIP_HEIGHT:
		var along := velocity - up * velocity.dot(up)
		_turn_toward((up + along * 0.025).normalized(), delta)
	elif velocity.length() > 3.0:
		_turn_toward(velocity.normalized(), delta)


## Comes down on the nearest open ground. ✕ takes the rocket up again.
func start_landing() -> void:
	var below: Vector3 = space.here.planet.beneath(global_position)
	_spot = space.open_ground(space.here.nearest_land(below), ROOM, 34.0)
	if _spot == Vector3.ZERO:
		_spot = space.here.rocket_home()
	if space.here.planet.arc(below, _spot) > 20.0:
		Game.toast.emit(space.here.no_landing_here)
	mode = Mode.LANDING


func _land(delta: float, blocked: bool, up: Vector3, height: float) -> void:
	if not blocked and Input.is_action_just_pressed("jump"):
		mode = Mode.RISING
		return
	var upright := global_basis.y.angle_to(up) < 0.12
	_turn_toward(up, delta)
	var aside: float = space.here.planet.arc(up, _spot)
	var along := _spot - up * _spot.dot(up)
	if space.here.planet.cube_edge > 0.0:
		along = space.here.planet.ground_point(_spot) - global_position
		along -= up * along.dot(up)
		aside = along.length()
	var across := along.normalized() * minf(aside * 1.5, SLOW_SPEED) if along.length() > 0.00001 else Vector3.ZERO
	# Down to a hover first; the rest of the way once it is upright and over its spot.
	var floor_height := 0.0 if upright and aside < 0.4 else _hover(up)
	var down := clampf((height - floor_height) * BRAKING, -4.0, 14.0)
	if floor_height == 0.0:
		down = maxf(down, 1.1)
	velocity = velocity.move_toward(across - up * down, ACCEL * 1.5 * delta)
	# Never past the hover height too early, even at the end of a fast dive.
	var inward := -velocity.dot(up)
	var allowed := 1.1 + maxf(0.0, height - floor_height) * 1.6
	if inward > allowed:
		velocity += up * (inward - allowed)


## How high it goes over to its spot: lower between two planets that hang close together.
func _hover(up: Vector3) -> float:
	var next: Node3D = space.here.neighbour
	if next == null:
		return HOVER
	var along := up.dot(next.position.normalized())
	return HOVER if along < 0.3 else clampf(next.position.length() * 0.5 / along - space.here.planet.ground_radius - 1.0, 2.5, HOVER)


## Moves the rocket one step, turning about its middle, and never into the ground.
func _move(delta: float) -> void:
	if mode == Mode.COUNTDOWN:
		return
	global_position += velocity * delta
	# Not through the ring of the ringed planet.
	var shove: Vector3 = space.here.push_out(global_position + global_basis.y * MIDDLE)
	if shove != Vector3.ZERO:
		global_position += shove
		var into := velocity.dot(-shove.normalized())
		if into > 0.0:
			velocity += shove.normalized() * into
	if _height() > 0.04:
		return
	if mode == Mode.LANDING:
		_touch_down()
	else:
		var ground: Vector3 = space.here.planet.ground_point(space.here.planet.beneath(global_position))
		global_position = ground + space.here.planet.up_at(ground) * 0.05


## Turns the rocket so that its nose comes nearer to pointing along `way`.
func _turn_toward(way: Vector3, delta: float) -> void:
	var nose := global_basis.y.normalized()
	var angle := nose.angle_to(way)
	if angle < 0.0005:
		return
	var axis := nose.cross(way)
	if axis.length() < 0.01:
		# Pointing exactly the wrong way: tip over forward, as seen on the screen.
		axis = space.rig.global_basis.x
		axis -= nose * axis.dot(nose)
		if axis.length() < 0.01:
			axis = global_basis.x
	# Quick while there is far to go, easing off at the end.
	var step := minf(angle, minf(TURN_RATE, 0.3 + angle * 3.0) * delta)
	var middle := global_position + nose * MIDDLE
	global_basis = global_basis.rotated(axis.normalized(), step).orthonormalized()
	global_position = middle - global_basis.y * MIDDLE


## The rocket stands on the ground again and she climbs out beside it.
func _touch_down() -> void:
	var dir: Vector3 = space.here.planet.beneath(global_position)
	var up := Planet.up(global_position)
	mode = Mode.PARKED
	_landed_at = Engine.get_physics_frames()
	velocity = Vector3.ZERO
	# Exactly upright, keeping the way it was turned.
	var ahead := -global_basis.z - up * (-global_basis.z).dot(up)
	var toward := dir + ahead if ahead.length() > 0.01 else dir + global_basis.x
	global_transform = Transform3D(space.here.planet.upright_basis(dir, toward), space.here.planet.ground_point(dir))
	_hum.stop()
	_show_guide(false)
	_flame.visible = false
	_puffs.emitting = false
	_ring.visible = false
	Sfx.play("land", 0.0, 0.7)
	# She steps out to the side that is on the right of the picture.
	var right: Vector3 = space.rig.global_basis.x
	right = (right - up * right.dot(up)).normalized()
	var ahead_of_her: Vector3 = space.rig.forward(up)
	var out := (global_position + right * 2.0).normalized()
	_pilot.step_out(out, out + ahead_of_her)
	space.rig.touch_down(Planet.up(_pilot.global_position), body_rid())
	_pilot = null
	Game.extra["planet"] = space.planet_number()
	Game.extra["rocket_at"] = [dir.x, dir.y, dir.z]
	Game.extra.erase("rocket_planet")
	Game.save_game()
	quests.has_landed(space.planet_number())


# ------------------------------------------------------------ what it looks and sounds like in flight

## The ring on the ground that shows where □ would land her.
func _mark_spot(delta: float, height: float) -> void:
	if mode == Mode.FLYING and height < NEAR_HEIGHT:
		_look_again -= delta
		if _look_again <= 0.0:
			_look_again = 0.2
			_spot = space.open_ground(space.here.nearest_land(space.here.planet.beneath(global_position)), ROOM, 34.0)
	elif mode != Mode.LANDING:
		_spot = Vector3.ZERO
	_ring.visible = _spot != Vector3.ZERO
	if _ring.visible:
		var planet: Planet = space.here.planet
		_ring.global_transform = Transform3D(planet.upright_basis(_spot, planet.plaza_dir).scaled(
				Vector3.ONE * (1.0 + 0.08 * sin(_time * 4.0))), planet.ground_point(_spot) + planet.up_at(planet.ground_point(_spot)) * 0.12)


func _show_power(delta: float, height: float) -> void:
	var want := 0.0
	match mode:
		Mode.COUNTDOWN:
			want = 0.15 + 0.15 * _counted
		Mode.RISING:
			want = 1.0
		Mode.LANDING:
			want = 0.8
		Mode.FLYING:
			want = clampf(velocity.length() / SPACE_SPEED, 0.12, 1.3)
	_power = move_toward(_power, want, delta * 2.0)
	_flame.visible = mode != Mode.COUNTDOWN or _counted >= 2
	_flame.scale = Vector3(1.0, _power * (1.0 + 0.15 * sin(_time * 40.0)), 1.0) if _power > 0.01 else Vector3.ONE * 0.01
	_puffs.emitting = height < 12.0 and (mode == Mode.RISING or mode == Mode.LANDING or _counted >= 2)
	_hum.volume_db = lerpf(-22.0, -9.0, clampf(_power, 0.0, 1.0))
	_hum.pitch_scale = 0.9 + 0.7 * _power


func _process(delta: float) -> void:
	_time += delta
	if is_coming():
		_come_down(delta)
	_mark.position.y = 5.9 + sin(_time * 3.0) * 0.08
	# Out in space the magic stone colours the fire and leaves a trail of glitter.
	var magic: float = space.spaceness if in_flight() else 0.0
	Model.fire().set_shader_parameter(&"magic", smoothstep(0.35, 1.0, magic))
	dust.fly(delta, global_transform, smoothstep(0.25, 0.9, magic) * lerpf(0.12, 1.0, clampf(velocity.length() / SPACE_SPEED, 0.0, 1.0)))


# ------------------------------------------------------------ building

func _build() -> void:
	_model = Build.pivot(self)
	_model.add_child(Model.shell())
	_seat = Build.pivot(self, Vector3(0.0, 1.6, 0.0))
	# What shows while the parts are missing, and the parts, shown once fitted.
	_holes = Model.holes()
	_wear = Model.wear_and_tear()
	_engine = Model.engine()
	_window = Model.window()
	_stone = Model.stone()
	_star = [Model.star(false), Model.star(true)]
	for piece: Node3D in _holes + [_wear, _engine, _window, _stone] + _star:
		_model.add_child(piece)

	_leak = _smoke(0.15, Pal.GREY, 6, 2.5, 0.3, 0.5)
	_leak.direction = Vector3.UP
	_leak.position = Vector3(-0.45, 2.75, -0.75)
	_puffs = _smoke(0.5, Pal.WHITE, 36, 1.8, 2.0, 4.0)
	_puffs.local_coords = false
	_puffs.direction = Vector3.DOWN
	_puffs.spread = 50.0
	_puffs.position = Vector3(0.0, 0.1, 0.0)
	_puffs.emitting = false

	# The flame hangs from the engine, so scaling it makes it longer downward.
	_flame = Model.flames()
	_flame.position = Vector3(0.0, 0.1, 0.0)
	add_child(_flame)
	dust = MagicDust.new()
	add_child(dust)
	_flame.visible = false

	_ring = Node3D.new()
	_ring.top_level = true
	add_child(_ring)
	Build.torus(_ring, 1.55, 1.85, Mat.glow(Pal.WHITE[0]), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	Build.torus(_ring, 0.5, 0.72, Mat.glow(Pal.SCARLET), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	Build.no_shadows(_ring)
	_ring.visible = false

	_hum = AudioStreamPlayer.new()
	_hum.stream = Sfx.rumble()
	add_child(_hum)

	_mark = Label3D.new()
	_mark.text = "!"
	_mark.font_size = 140
	_mark.pixel_size = 0.01
	_mark.modulate = Pal.SCARLET
	_mark.outline_size = 30
	_mark.outline_modulate = Pal.LEMON
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.position = Vector3(0.0, 5.9, 0.0)
	_mark.visible = false
	add_child(_mark)


func _smoke(size: float, colors: Array, amount: int, lifetime: float, slowest: float, fastest: float) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = size
	puff.height = size * 2.0
	puff.radial_segments = 6
	puff.rings = 3
	smoke.mesh = puff
	smoke.material_override = Mat.pair(colors)
	smoke.amount = amount
	smoke.lifetime = lifetime
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = slowest
	smoke.initial_velocity_max = fastest
	add_child(smoke)
	return smoke
