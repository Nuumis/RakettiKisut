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
const Painted := preload("res://scripts/painted.gd")
const Build := preload("res://scripts/build.gd")
const Kiosk := preload("res://scripts/night/moon_kiosk.gd")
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
			global_position = _over(_angle) * (world.planet.ground_radius + HEIGHT + 0.4 * sin(_time * 0.9))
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
	# A hot ball, and round it a crust that has cracked into plates: the heat shines between them. All of it is in
	# colours that shine by themselves, for it must stand out in the dark sky.
	var wood := Painted.new()
	_stone(wood, Transform3D.IDENTITY, [Color("ffb650")], [[Color("b04a35")], [Color("8d3833")], [Color("c65b3a")], [Color("9c4034")]])
	_rock.add_child(wood.shown(false))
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


## The meteor itself, a metre big: its core, and the plates of crust round it in four colours.
static func _stone(to: Painted, at: Transform3D, core: Array, crust: Array) -> void:
	to.add(Painted.ball(1.0, 18, 12), at * Transform3D(Basis.from_scale(Vector3(1.05, 0.96, 1.0)), Vector3.ZERO), core)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 30:
		var up := 1.0 - (i + 0.5) * 2.0 / 30.0
		var way := Vector3(cos(i * 2.39996) * sqrt(1.0 - up * up), up, sin(i * 2.39996) * sqrt(1.0 - up * up))
		way = (way + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.10).normalized()
		var big := rng.randf_range(0.72, 1.45)
		var line := []
		var corners := 5 + i % 3
		for k in corners:
			line.append(Vector2.from_angle(-TAU * (k + rng.randf_range(-0.22, 0.22)) / corners) * rng.randf_range(0.20, 0.34) * big)
		var thick := rng.randf_range(0.14, 0.52)
		var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		line.reverse()
		to.add(Painted.plate(line, thick, 0.05), at * Transform3D(Basis(side, way.cross(side), way).orthonormalized(), way * Vector3(1.05, 0.96, 1.0) * 1.0), crust[(i * 3) % 4])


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


## The ground is seldom level: the crater leans as the ground does, and is lifted so that no grass comes through its floor.
func _lie_flat(it: Node3D) -> void:
	var frame := it.transform
	var rim: Array[Vector3] = []
	for k in 8:
		rim.append(world.planet.ground_point((frame * (Vector3(cos(TAU * k / 8.0), 0.0, sin(TAU * k / 8.0)) * 1.2)).normalized()))
	var up := Vector3.ZERO
	for k in 4:
		up += (rim[(k + 2) % 8] - rim[(k + 6) % 8]).cross(rim[k] - rim[k + 4]).normalized()
	up = up.normalized()
	if up.dot(frame.basis.y) < 0.0:
		up = -up
	var ahead := (frame.basis.z - up * frame.basis.z.dot(up)).normalized()
	it.basis = Basis(up.cross(ahead), up, ahead)
	var lift := 0.0
	rim.append(world.planet.ground_point(frame.origin.normalized()))
	for k in 5:
		rim.append(world.planet.ground_point((frame * (Vector3(cos(TAU * k / 5.0), 0.0, sin(TAU * k / 5.0)) * 0.6)).normalized()))
	for p in rim:
		lift = maxf(lift, (p - frame.origin).dot(up))
	it.position += up * minf(lift, 0.22)


func _make_crater() -> void:
	_take_prize_away()
	_crater = Node3D.new()
	world.stand(_crater, _lies_at, world.night(Vector2.ZERO) if _lies_at.distance_to(world.night(Vector2.ZERO)) > 0.01
			else world.night(world.STATION_AT))
	_lie_flat(_crater)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var earth := [Color("8a6450"), Color("5f4340")]
	var burnt := [Color("5c4442"), Color("3f2e35")]
	var to := Painted.new()
	# The hollow it made: burnt earth, a soft lip of what was thrown up, clods of it all round and turf hanging over.
	to.add(Painted.lathe([Vector2(CRATER + 0.12, -0.25), Vector2(CRATER + 0.02, 0.03), Vector2(CRATER - 0.16, 0.12), Vector2(CRATER - 0.36, 0.10),
			Vector2(CRATER - 0.62, 0.035), Vector2(CRATER - 0.95, 0.022), Vector2(0.0, 0.020)], 26), Transform3D.IDENTITY, burnt, 0.5)
	for k in 19:
		var a := (k + rng.randf_range(-0.3, 0.3)) * TAU / 19.0
		var big := rng.randf_range(0.17, 0.34)
		var at := Vector3(cos(a), 0.0, sin(a)) * (CRATER + rng.randf_range(-0.16, 0.10)) + Vector3(0.0, 0.04, 0.0)
		to.add(Painted.ball(1.0, 8, 5), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(big * 1.25, big * 0.62, big)), at), earth if k % 3 != 0 else burnt, 0.4)
	for k in 9:
		# Clods that flew further, smaller and smaller.
		var a := rng.randf() * TAU
		var far := rng.randf_range(0.35, 1.3)
		var big := rng.randf_range(0.06, 0.13) * (1.5 - far * 0.6)
		to.add(Painted.ball(1.0, 7, 4), Transform3D(Basis(Vector3.UP, a * 3.0) * Basis.from_scale(Vector3(big * 1.3, big * 0.8, big)), Vector3(cos(a), 0.0, sin(a)) * (CRATER + far) + Vector3(0.0, big * 0.3, 0.0)), earth)
	# Rays of heat still shine in the cracks of the ground.
	for k in 9:
		var a := (k + 0.35 * sin(k * 5.0)) * TAU / 9.0
		var long := rng.randf_range(0.45, 0.85)
		var line := [Vector2(-0.045, 0.0), Vector2(0.01, long * 0.45), Vector2(-0.05, long), Vector2(0.045, long * 0.52), Vector2(0.05, 0.0)]
		to.add(Painted.plate(line, 0.016, 0.004), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.35, 0.026, 0.25) + Basis(Vector3.UP, a) * Vector3(0.0, 0.0, -0.38)), [Color("ff9d4a")])
	# The stone, cold now, half sunk into the ground; deep in its cracks it still glows a little.
	var crust := [[Color("7a5a58"), Color("51404c")], [Color("6a4c4e"), Color("463743")], [Color("8a6a62"), Color("5c4851")], [Color("715260"), Color("4b3a4a")]]
	_stone(to, Transform3D(Basis(Vector3(0.4, 0.7, 0.2).normalized(), 1.1) * Basis.from_scale(Vector3.ONE * 0.62), Vector3(0.6, 0.12, 0.4)), [Color("f27d40")], crust)
	_crater.add_child(to.shown(false))
	var smoke := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.17
	puff.height = 0.34
	puff.radial_segments = 9
	puff.rings = 5
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.25))
	swell.add_point(Vector2(0.35, 1.0))
	swell.add_point(Vector2(1.0, 0.0))
	smoke.scale_amount_curve = swell
	smoke.scale_amount_min = 0.7
	smoke.mesh = puff
	smoke.add_to_group("loose_smoke")
	smoke.material_override = Mat.pair(Pal.GREY)
	smoke.amount = 7
	smoke.lifetime = 3.2
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.direction = Vector3.UP
	smoke.spread = 15.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.8
	smoke.position = Vector3(0.6, 0.72, 0.4)
	_crater.add_child(smoke)
	# The prize: a glowing crystal (story) or a little heap of stardust.
	_prize = Node3D.new()
	_prize.position = Vector3(-0.5, 0.25, -0.3)
	_crater.add_child(_prize)
	if story:
		# A cluster of crystals, each with a lit side, a dark side and a bright edge.
		var gem := Painted.new()
		for one: Array in [[0.0, 0.0, 0.62, 0.13], [0.42, 0.7, 0.40, 0.085], [0.50, 2.6, 0.34, 0.075], [0.38, 4.4, 0.44, 0.09], [0.75, 5.6, 0.24, 0.055]]:
			var lean := Basis(Vector3.UP, one[1]) * Basis(Vector3.RIGHT, one[0])
			var tall: float = one[2]
			var wide: float = one[3]
			for k in 6:
				var u := Vector2.from_angle(TAU * k / 6.0) * wide
				var v := Vector2.from_angle(TAU * (k + 1) / 6.0) * wide
				var foot := [Vector3(u.x * 0.7, -0.22, u.y * 0.7), Vector3(v.x * 0.7, -0.22, v.y * 0.7)]
				var belly := [Vector3(u.x, tall * 0.62, u.y), Vector3(v.x, tall * 0.62, v.y)]
				var tip := Vector3(0.0, tall, 0.0)
				var tone: Color = [Color("8ff0ff"), Color("5fc9ea"), Color("c9fbff"), Color("7ddcf5"), Color("49b0dc"), Color("a9f5ff")][k]
				var out := (lean * Vector3(u.x + v.x, 0.0, u.y + v.y)).normalized()
				var list := PackedVector3Array()
				for p: Vector3 in [foot[0], belly[0], foot[1], belly[0], belly[1], foot[1], belly[0], tip, belly[1]]:
					list.append(lean * p)
				var normals := PackedVector3Array()
				normals.resize(9)
				normals.fill(out)
				var along := PackedVector2Array()
				along.resize(9)
				gem.raw(list, normals, along, PackedInt32Array([0, 1, 2, 3, 4, 5, 6, 7, 8]), [tone])
		_prize.add_child(gem.shown(false))
		var glow := OmniLight3D.new()
		glow.light_color = Color(0.6, 0.95, 1.0)
		glow.light_energy = 1.5
		glow.omni_range = 4.0
		glow.position = Vector3(0.0, 0.4, 0.0)
		_prize.add_child(glow)
	else:
		# A little heap of stars.
		var heap := Painted.new()
		for k in 9:
			var lie := Basis(Vector3.UP, k * 2.4) * Basis(Vector3.RIGHT, -1.25 + 0.5 * sin(k * 3.0))
			Kiosk.star(heap, Transform3D(lie, Vector3(cos(k * 2.4) * 0.17, 0.02 + 0.05 * (k % 3), sin(k * 2.4) * 0.17) * (1.0 if k < 7 else 0.4) + Vector3(0.0, 0.10 if k >= 7 else 0.0, 0.0)),
					0.10 + 0.02 * (k % 3), [Color("ffd75e") if k % 2 == 0 else Color("ffeaa0")], 0.05)
		_prize.add_child(heap.shown(false))
