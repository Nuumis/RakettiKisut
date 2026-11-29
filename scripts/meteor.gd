extends Node3D
## The meteor. Once the story wakes it (see quests.gd), a glowing, rumbling
## rock circles the planet low over the night town. Five foam darts make it
## wobble and crash outside the night town, leaving a smoking crater with a
## magic stone (taikakivi) to pick up with □.
##
## After the rocket is fixed, a smaller meteor still turns up now and then,
## rumbling more quietly. Shooting that one down leaves stardust: a few coins.
##
## world.gd makes this part, sets `world` and adds it to the world.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

enum State { HIDDEN, FLYING, FALLING, CRASHED }

## How high above the ground it flies, and how long one lap takes, in seconds.
const HEIGHT := 13.0
const LAP := 50.0
## How many darts bring it down.
const HITS_NEEDED := 5
const FALL_TIME := 2.6
## After the rocket is fixed, a small meteor comes this often (seconds).
const EVERY := 180.0
const STARDUST_COINS := 10

## Set by world.gd before this part is added to the world.
var world
var state := State.HIDDEN
## How big it looks to the foam darts (see blaster.gd).
var radius := 1.4
## True for the big story meteor, which leaves the magic stone.
var story := true

var _rock: Node3D
var _trail: CPUParticles3D
var _light: OmniLight3D
var _rumble: AudioStreamPlayer
var _angle := 0.0
var _axis := Vector3.RIGHT
var _start := Vector3.UP
var _hits := 0
var _wobble := 0.0
var _time := 0.0
var _fall_from := Vector3.ZERO
var _crater: Node3D
var _prize: Node3D
var _next_small := EVERY


func _ready() -> void:
	add_to_group("dart_target")
	add_to_group("interactable")
	# The path goes right over the night town.
	var over: Vector3 = world.night(Vector2(4.0, -4.0))
	_start = over
	_axis = over.cross(world.planet.plaza_east.rotated(over, 0.5)).normalized()
	_build()
	_rumble = AudioStreamPlayer.new()
	var noise: AudioStreamWAV = Sfx._noise(2.0, 0.55, 0.05, 42.0)
	noise.loop_mode = AudioStreamWAV.LOOP_FORWARD
	noise.loop_end = noise.data.size() / 2
	_rumble.stream = noise
	add_child(_rumble)
	_set_visible(false)


## Wakes the meteor: it starts circling the planet.
func spawn(big := true) -> void:
	if state == State.FLYING or state == State.FALLING:
		return
	story = big
	radius = 1.4 if big else 0.9
	_rock.scale = Vector3.ONE * (1.0 if big else 0.6)
	_hits = 0
	_angle = randf() * TAU
	state = State.FLYING
	_set_visible(true)
	_rumble.play()


## A foam dart reached it.
func hit_by_dart(_point: Vector3) -> void:
	if state != State.FLYING:
		return
	_hits += 1
	_wobble = 1.0
	Sfx.play("land", -2.0, 1.4)
	if _hits >= HITS_NEEDED:
		state = State.FALLING
		_time = 0.0
		_fall_from = global_position
		Game.toast.emit("Osui! Meteori putoaa!")


func _process(delta: float) -> void:
	_time += delta
	_wobble = maxf(0.0, _wobble - delta * 2.0)
	var player: Node3D = world.player
	match state:
		State.FLYING:
			_angle = fposmod(_angle + TAU / LAP * delta, TAU)
			var dir := (_start * cos(_angle) + _axis.cross(_start) * sin(_angle)).normalized()
			global_position = dir * (world.planet.RADIUS + HEIGHT)
			_rock.rotation += Vector3(0.7, 1.1, 0.4) * delta
			_rock.position = Vector3(sin(_time * 30.0), 0.0, cos(_time * 27.0)) * 0.25 * _wobble
		State.FALLING:
			var k := minf(_time / FALL_TIME, 1.0)
			var ground: Vector3 = world.planet.ground_point(world.night(world.METEOR_CRASH_AT))
			var up := ground.normalized()
			global_position = _fall_from.lerp(ground, k * k) + up * sin(k * PI) * 4.0
			_rock.rotation += Vector3(4.0, 5.0, 3.0) * delta
			if k >= 1.0:
				_crash()
	if _rumble.playing:
		var away := global_position.distance_to(player.global_position)
		var quieter := 0.0 if story else 10.0
		_rumble.volume_db = lerpf(-6.0, -40.0, clampf(away / 70.0, 0.0, 1.0)) - quieter
	# After the rocket is fixed, a small meteor comes by now and then.
	if Game.extra.get("rocket_fixed", false) and state != State.FLYING and state != State.FALLING:
		_next_small -= delta
		if _next_small <= 0.0:
			_next_small = EVERY
			spawn(false)


## Lands with a thump: a smoking crater and, inside it, the prize.
func _crash() -> void:
	state = State.CRASHED
	_rumble.stop()
	_set_visible(false)
	Sfx.play("land", 2.0, 0.6)
	Sfx.play("splash", 0.0, 0.5)
	world.planet.splash(global_position)
	_make_crater()
	if story:
		Game.extra["stone_dropped"] = true
		Game.save_game()
		Game.toast.emit("Meteori putosi yökylän laitaan! Mene katsomaan.")
	else:
		Game.toast.emit("Pieni meteori putosi. Siellä on tähtipölyä!")


## Puts the crater back after a game is loaded, if the stone is still lying there.
func restore_crater() -> void:
	state = State.CRASHED
	story = true
	_make_crater()


# ------------------------------------------------------------ picking up the prize

func reach_distance(from: Vector3) -> float:
	if _prize == null or not _prize.visible:
		return INF
	return from.distance_to(_prize.global_position)


func prompt() -> String:
	return "[E]  Poimi taikakivi" if story else "[E]  Poimi tähtipölyä"


func interact(_who: Node) -> void:
	if _prize == null or not _prize.visible:
		return
	_prize.visible = false
	Sfx.play("sparkle")
	if story:
		Game.extra.erase("stone_dropped")
		Game.add("magic_stone")
		Game.toast.emit("Sait taikakiven! Vie se raketille.")
	else:
		Game.coins += STARDUST_COINS
		Game.changed.emit()
		Game.save_game()
		Game.toast.emit("Tähtipölyä! Sait %d kolikkoa." % STARDUST_COINS)
	state = State.HIDDEN


# ------------------------------------------------------------ looks

func _build() -> void:
	_rock = Build.pivot(self)
	var stone := Mat.cel(Color("7a5a4a"), Color("4f3a30"))
	Build.sphere(_rock, 1.2, stone, Vector3.ZERO, Vector3(1.0, 0.85, 0.95), 12)
	for bump in [Vector3(0.7, 0.4, 0.3), Vector3(-0.5, -0.5, 0.6), Vector3(0.1, 0.7, -0.7), Vector3(-0.8, 0.2, -0.3)]:
		Build.sphere(_rock, 0.5, stone, bump, Vector3.ONE, 8)
	# Glowing cracks.
	var hot := Mat.glow(Color("ffb050"))
	for crack in [Vector3(1.05, 0.1, 0.2), Vector3(-0.3, 0.95, 0.3), Vector3(0.2, -0.6, 0.9), Vector3(-0.9, -0.2, -0.5)]:
		Build.sphere(_rock, 0.22, hot, crack, Vector3(1.0, 0.4, 1.0), 6)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.65, 0.35)
	_light.light_energy = 2.0
	_light.omni_range = 9.0
	_light.shadow_enabled = false
	add_child(_light)
	_trail = CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.35
	puff.height = 0.7
	puff.radial_segments = 6
	puff.rings = 3
	_trail.mesh = puff
	_trail.material_override = Mat.glow(Color("f0c080"))
	_trail.amount = 30
	_trail.lifetime = 1.4
	_trail.local_coords = false
	_trail.gravity = Vector3.ZERO
	_trail.initial_velocity_min = 0.2
	_trail.initial_velocity_max = 0.6
	_trail.scale_amount_min = 0.4
	_trail.scale_amount_max = 1.0
	add_child(_trail)
	Build.no_shadows(self)


func _set_visible(on: bool) -> void:
	_rock.visible = on
	_light.visible = on
	_trail.emitting = on


func _make_crater() -> void:
	if _crater != null:
		_crater.queue_free()
	var dir: Vector3 = world.night(world.METEOR_CRASH_AT)
	_crater = Node3D.new()
	world.stand(_crater, dir, world.night(Vector2.ZERO))
	var dark := Mat.pair(Pal.DARK)
	Build.cylinder(_crater, 2.2, 2.4, 0.08, dark, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, 14)
	for k in 8:
		var a := k * TAU / 8.0
		Build.sphere(_crater, 0.35, Mat.pair(Pal.ROCK), Vector3(cos(a) * 2.3, 0.05, sin(a) * 2.3), Vector3(1.2, 0.6, 1.0), 6)
	# The cooled meteor, half sunk into the ground.
	var cold := Mat.cel(Color("6a4a3a"), Color("45302a"))
	Build.sphere(_crater, 0.8, cold, Vector3(0.6, 0.1, 0.4), Vector3(1.0, 0.7, 0.9), 10)
	var smoke := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.3
	puff.height = 0.6
	puff.radial_segments = 6
	puff.rings = 3
	smoke.mesh = puff
	smoke.material_override = Mat.pair(Pal.GREY)
	smoke.amount = 10
	smoke.lifetime = 3.0
	smoke.direction = Vector3.UP
	smoke.spread = 15.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.8
	smoke.position = Vector3(0.6, 0.6, 0.4)
	_crater.add_child(smoke)
	# The prize: a glowing crystal (story) or a little heap of stardust.
	_prize = Node3D.new()
	_prize.position = Vector3(-0.5, 0.25, -0.3)
	_crater.add_child(_prize)
	if story:
		var crystal := Mat.glow(Color("8ff0ff"))
		Build.cylinder(_prize, 0.0, 0.2, 0.5, crystal, Vector3(0.0, 0.25, 0.0), Vector3.ZERO, 6)
		Build.cylinder(_prize, 0.2, 0.0, 0.25, crystal, Vector3(0.0, -0.12, 0.0), Vector3.ZERO, 6)
		var glow := OmniLight3D.new()
		glow.light_color = Color(0.6, 0.95, 1.0)
		glow.light_energy = 1.5
		glow.omni_range = 4.0
		glow.position = Vector3(0.0, 0.4, 0.0)
		_prize.add_child(glow)
	else:
		for k in 6:
			Build.sphere(_prize, 0.07, Mat.glow(Pal.GOLD), Vector3(randf_range(-0.2, 0.2), 0.05, randf_range(-0.2, 0.2)),
					Vector3.ONE, 5)
