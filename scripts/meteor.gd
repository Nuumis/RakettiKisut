extends Node3D
## The meteor. Once the story wakes it (see quests.gd), a glowing, softly
## murmuring rock circles slowly and low over the night town, and never leaves it. One
## soft dart brings it down. It falls to the nearest open ground below, and
## there it lies in a smoking crater with a magic stone (taikakivi) to pick up
## with □. A sign shows where it is while she is near (pointer.gd).
##
## After the rocket is fixed, a smaller, quieter meteor still turns up over the
## night town now and then. That one leaves stardust: a few coins.
##
## world.gd makes this part, sets `world` and adds it to the world.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const HALO_SHADER := preload("res://shaders/halo.gdshader")

enum State { HIDDEN, FLYING, FALLING, CRASHED }

## It flies in a circle this big round this spot in the night town (in its
## metres), this high above the ground: just clear of the roofs and the pines.
const CIRCLE_AT := Vector2(0.0, -1.5)
const CIRCLE := 9.0
const HEIGHT := 8.5
## How long one time round takes, in seconds. That is about 1.3 metres a second.
const LAP := 44.0
const FALL_TIME := 1.3
## It can be heard this far away, in metres, and is this loud right under it: a
## murmur, a little softer than the music.
const HEARD := 45.0
const LOUDEST := -24.0
const SILENT := -60.0
## The sign that points to it shows when she is at most this far away.
const SIGN_REACH := 60.0
## How wide the crater is, from its middle to its rim, and how long it stays
## once the prize has been picked up, in seconds.
const CRATER := 1.7
const CRATER_STAYS := 8.0
## After the rocket is fixed, a small meteor comes this often (seconds).
const EVERY := 180.0
const STARDUST_COINS := 10

## Set by world.gd before this part is added to the world.
var world
var state := State.HIDDEN
## How big it looks to the soft darts (see blaster.gd). Bigger than it is, to be kind.
var radius := 1.8
## True for the big story meteor, which leaves the magic stone.
var story := true

var _rock: Node3D
var _halo: MeshInstance3D
var _trail: CPUParticles3D
var _light: OmniLight3D
var _rumble: AudioStreamPlayer
var _angle := 0.0
var _time := 0.0
var _fall_from := Vector3.ZERO
## The place on the planet where it falls, or has fallen.
var _lies_at := Vector3.UP
var _crater: Node3D
var _prize: Node3D
var _next_small := EVERY


func _ready() -> void:
	add_to_group("dart_target")
	add_to_group("interactable")
	add_to_group("pointed_at")
	_build()
	_rumble = AudioStreamPlayer.new()
	_rumble.stream = Sfx.rumble()
	_rumble.volume_db = SILENT
	add_child(_rumble)
	_set_visible(false)


## Wakes the meteor: it starts circling over the night town.
func spawn(big := true) -> void:
	if state == State.FLYING or state == State.FALLING:
		return
	story = big
	radius = 1.8 if big else 1.2
	_rock.scale = Vector3.ONE * (1.0 if big else 0.6)
	_take_prize_away()
	_angle = randf() * TAU
	state = State.FLYING
	_set_visible(true)
	_rumble.play()


## True while there is something to shoot at (asked by blaster.gd).
func can_be_hit() -> bool:
	return state == State.FLYING or state == State.FALLING


## A soft dart reached it. One is enough.
func hit_by_dart(_point: Vector3) -> void:
	if state != State.FLYING:
		return
	state = State.FALLING
	_time = 0.0
	_fall_from = global_position
	_lies_at = world.space.open_ground(global_position.normalized(), CRATER, 14.0, false)
	if _lies_at == Vector3.ZERO:
		_lies_at = world.night(world.METEOR_CRASH_AT)
	Sfx.play("land", -4.0, 1.4)
	Game.toast.emit("Osuma! Nyt meteori putoaa!")


## Where it is in its circle at `angle`, as a place on the planet.
func _over(angle: float) -> Vector3:
	return world.night(CIRCLE_AT + Vector2(cos(angle), sin(angle)) * CIRCLE)


func _process(delta: float) -> void:
	_time += delta
	match state:
		State.FLYING:
			_angle = fposmod(_angle + TAU / LAP * delta, TAU)
			global_position = _over(_angle) * (world.planet.RADIUS + HEIGHT + 0.4 * sin(_time * 0.9))
			_rock.rotation += Vector3(0.5, 0.8, 0.3) * delta
		State.FALLING:
			var k := minf(_time / FALL_TIME, 1.0)
			global_position = _fall_from.lerp(world.planet.ground_point(_lies_at), k * k)
			_rock.rotation += Vector3(4.0, 5.0, 3.0) * delta
			if k >= 1.0:
				_crash()
	if _rumble.playing:
		var away := global_position.distance_to(world.player.global_position)
		var quieter := 0.0 if story else 6.0
		_rumble.volume_db = lerpf(LOUDEST, SILENT, clampf((away - HEIGHT) / HEARD, 0.0, 1.0)) - quieter
	# After the rocket is fixed, a small meteor comes by now and then.
	if Game.extra.get("rocket_fixed", false) and state == State.HIDDEN:
		_next_small -= delta
		if _next_small <= 0.0:
			_next_small = EVERY
			spawn(false)


## Lands with a thump: a smoking crater and, inside it, the prize.
func _crash() -> void:
	state = State.CRASHED
	_rumble.stop()
	_set_visible(false)
	Sfx.play("land", -6.0, 0.6)
	Sfx.play("splash", -9.0, 0.5)
	world.planet.splash(global_position)
	_make_crater()
	if story:
		Game.extra["stone_dropped"] = true
		Game.extra["stone_at"] = [_lies_at.x, _lies_at.y, _lies_at.z]
		Game.changed.emit()
		Game.save_game()
		Game.toast.emit("Meteori putosi! Siellä hohtaa jotain...")
	else:
		Game.toast.emit("Pieni meteori putosi. Siellä on tähtipölyä!")


## Puts the crater back after a game is loaded, if the stone is still lying there.
func restore_crater() -> void:
	state = State.CRASHED
	story = true
	_lies_at = world.night(world.METEOR_CRASH_AT)
	var saved = Game.extra.get("stone_at")
	if typeof(saved) == TYPE_ARRAY and saved.size() == 3:
		var place := Vector3(float(saved[0]), float(saved[1]), float(saved[2]))
		if place.is_finite() and place.length() > 0.5:
			_lies_at = place.normalized()
	_make_crater()


## The sign that shows where it is, while she is on the night side.
func pointer_info() -> Dictionary:
	var girl: Vector3 = world.player.global_position
	if (world.player.riding and world.space.vehicle() == null) or world.player.indoors:
		return {}
	if state == State.FLYING and (story or Game.has("blaster")) and girl.distance_to(global_position) < SIGN_REACH:
		return {"point": global_position + global_position.normalized() * 1.6, "text": "Meteori", "color": Color("ff9a3c")}
	if _prize != null and girl.distance_to(_prize.global_position) < SIGN_REACH:
		return {"point": _prize.global_position + _lies_at * 1.0, "text": "Taikakivi" if story else "Tähtipölyä",
				"color": Color("8ff0ff") if story else Pal.GOLD, "on_ground": true}
	return {}


# ------------------------------------------------------------ picking up the prize

func reach_distance(from: Vector3) -> float:
	if _prize == null:
		return INF
	return from.distance_to(_prize.global_position)


func prompt() -> String:
	return "[E]  Poimi taikakivi" if story else "[E]  Poimi tähtipölyä"


func interact(_who: Node) -> void:
	if _prize == null:
		return
	_prize.queue_free()
	_prize = null
	Sfx.play("sparkle")
	if story:
		Game.extra.erase("stone_dropped")
		Game.extra.erase("stone_at")
		Game.add("magic_stone")
		Game.toast.emit("Sait taikakiven! Vie se raketille.")
	else:
		Game.coins += STARDUST_COINS
		Game.changed.emit()
		Game.save_game()
		Game.toast.emit("Tähtipölyä! Sait %d kolikkoa." % STARDUST_COINS)
	# The crater stays a little while and then sinks away.
	var old := _crater
	_crater = null
	var away := old.create_tween()
	away.tween_interval(CRATER_STAYS)
	away.tween_property(old, "scale", Vector3.ONE * 0.02, 1.5)
	away.tween_callback(old.queue_free)
	state = State.HIDDEN


# ------------------------------------------------------------ looks

func _build() -> void:
	_rock = Build.pivot(self)
	# Red hot all over, in the same colours by day and night, so it stands out in the dark sky.
	var stone := Mat.cel(Color("d9603a"), Color("8c3328"), false)
	Build.sphere(_rock, 1.2, stone, Vector3.ZERO, Vector3(1.0, 0.85, 0.95), 12)
	for bump in [Vector3(0.7, 0.4, 0.3), Vector3(-0.5, -0.5, 0.6), Vector3(0.1, 0.7, -0.7), Vector3(-0.8, 0.2, -0.3)]:
		Build.sphere(_rock, 0.5, stone, bump, Vector3.ONE, 8)
	# Glowing cracks.
	var hot := Mat.glow(Color("ffb050"))
	for crack in [Vector3(1.05, 0.1, 0.2), Vector3(-0.3, 0.95, 0.3), Vector3(0.2, -0.6, 0.9), Vector3(-0.9, -0.2, -0.5),
			Vector3(0.6, -0.75, -0.4), Vector3(0.35, 0.45, 1.0), Vector3(0.5, 0.3, -1.0), Vector3(-0.85, 0.45, 0.5)]:
		Build.sphere(_rock, 0.34, hot, crack, Vector3(1.0, 0.5, 1.0), 6)
	# A ring of light round it.
	_halo = MeshInstance3D.new()
	var square := QuadMesh.new()
	square.size = Vector2.ONE * 6.5
	_halo.mesh = square
	var shine := ShaderMaterial.new()
	shine.shader = HALO_SHADER
	shine.set_shader_parameter("glow_color", Color("ff8a3c"))
	shine.set_shader_parameter("strength", 0.26)
	_halo.material_override = shine
	_halo.extra_cull_margin = 4.0
	add_child(_halo)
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
	_trail.amount = 36
	_trail.lifetime = 3.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))
	_trail.scale_amount_curve = shrink
	_trail.local_coords = false
	_trail.add_to_group("loose_smoke")
	_trail.gravity = Vector3.ZERO
	_trail.initial_velocity_min = 0.2
	_trail.initial_velocity_max = 0.6
	_trail.scale_amount_min = 0.4
	_trail.scale_amount_max = 1.0
	add_child(_trail)
	Build.no_shadows(self)


func _set_visible(on: bool) -> void:
	_rock.visible = on
	_halo.visible = on
	_light.visible = on
	_trail.emitting = on


func _take_prize_away() -> void:
	if _crater != null:
		_crater.queue_free()
	_crater = null
	_prize = null


func _make_crater() -> void:
	_take_prize_away()
	_crater = Node3D.new()
	world.stand(_crater, _lies_at, world.night(Vector2.ZERO) if _lies_at.distance_to(world.night(Vector2.ZERO)) > 0.01
			else world.night(world.STATION_AT))
	var dark := Mat.pair(Pal.DARK)
	Build.cylinder(_crater, CRATER - 0.15, CRATER, 0.08, dark, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, 14)
	for k in 8:
		var a := k * TAU / 8.0
		Build.sphere(_crater, 0.35, Mat.pair(Pal.ROCK), Vector3(cos(a) * CRATER, 0.05, sin(a) * CRATER), Vector3(1.2, 0.6, 1.0), 6)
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
	smoke.add_to_group("loose_smoke")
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
