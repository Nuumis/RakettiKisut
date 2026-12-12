extends Node3D
## What there is on the sledding ring besides snow: stars to collect, snow cats
## to crash into, and cats sledding on their own little sleds. The sled
## (sled.gd) calls meet() on every step of a ride, and this tells it what she
## has run into. Everything she takes or breaks is back when she comes round
## the next time.
##
## sled.gd makes this and sets `world` (the ringed planet) and `sled`.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")

const SNOW_CATS := 14
## The ramps: one on the way down each hill, where the stars lead her. How long
## and wide one is, and how high its lip stands above the snow.
const RAMP_LONG := 4.4
const RAMP_HALF := 1.8
const RAMP_HIGH := 1.25
## The lip of each ramp is at this part of its hill, and beside the middle by this much.
const RAMP_PART := 0.5
const SIDES := [-4.2, 3.6, 0.0, 4.4, -2.8, 1.6]
## The hoop after each ramp: how far on, how high its middle is, and how big it is.
const HOOP_AWAY := 12.0
const HOOP_HIGH := 3.5
const HOOP_WIDE := 2.0
## The sled flies through with its seat in the middle of the hoop.
const SEAT := 0.8
const RACERS := 7
## The coats of the sledding cats.
const COATS := [
	{"fur": Pal.GINGER, "belly": Pal.CREAM}, {"fur": Pal.GREY, "belly": Pal.WHITE}, {"fur": Pal.DARK, "belly": Pal.CREAM},
	{"fur": Pal.WHITE, "belly": Pal.WHITE, "ears": Pal.GINGER}, {"fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Pal.DARK},
	{"fur": Pal.GINGER, "belly": Pal.WHITE, "tail_tip": Pal.WHITE}, {"fur": Pal.PLUM, "belly": Pal.CREAM},
]
const CHEERS := ["Juhuu!", "Miauuu!", "Jee!", "Kovempaa!", "Hiii!"]
const BUMPS := ["Hei!", "Miau!", "Hups!", "Hihii!"]

var world
var sled

## Each star or snow cat: {"node", "angle", "aside", "lift", "gone"}.
var stars: Array[Dictionary] = []
var snow_cats: Array[Dictionary] = []
## Each ramp and its hoop: {"node", "lip", "angle", "aside"}; "angle" is where the hoop is.
var hoops: Array[Dictionary] = []
## Each sledding cat: {"node", "cat", "angle", "aside", "middle", "speed", "phase", "rest"}.
var racers: Array[Dictionary] = []

var _bursts: Array[CPUParticles3D] = []
var _time := 0.0
var _last_angle := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	_build_ramps()
	_build_stars()
	_build_snow_cats(rng)
	_build_racers(rng)
	for i in 3:
		_bursts.append(_burst())


## How many metres `there` is ahead of `here` along the track (a minus if behind).
func _ahead(here: float, there: float) -> float:
	return wrapf(there - here, -PI, PI) * world.RING_MIDDLE


## Puts every star and snow cat back, for the start of a new ride.
func restore() -> void:
	for thing: Dictionary in stars + snow_cats:
		thing["gone"] = false
		thing["node"].visible = true


## How much higher than the snow the sled stands here, because of a ramp.
func ramp_height(angle: float, aside: float) -> float:
	for hoop in hoops:
		var to_lip := _ahead(angle, hoop["lip"])
		if to_lip >= 0.0 and to_lip < RAMP_LONG and absf(aside - hoop["aside"]) < RAMP_HALF:
			return RAMP_HIGH * pow(1.0 - to_lip / RAMP_LONG, 1.3)
	return 0.0


## The sled has gone from one angle to the next, on the snow. If it went over the lip of a
## ramp, this is how fast it must rise to fly right through the hoop, else -1000.
## `high` is how far above the plane of the ring it is.
func leap(from: float, to: float, aside: float, high: float, speed: float) -> float:
	for hoop in hoops:
		if _ahead(from, hoop["lip"]) > 0.0 and _ahead(to, hoop["lip"]) <= 0.0 and absf(aside - hoop["aside"]) < RAMP_HALF:
			var way: float = wrapf(hoop["angle"] - to, -PI, PI) * (world.RING_MIDDLE + aside)
			var time := way / maxf(speed, 6.0)
			var goal: float = world.ring_height(hoop["angle"], hoop["aside"]) + HOOP_HIGH - SEAT
			return (goal - high) / time + 0.5 * sled.GRAVITY * time
	return -1000.0


## Has she flown through a hoop on her way from the last place to this one?
func _meet_hoops(angle: float, aside: float, lift: float) -> void:
	for hoop in hoops:
		var was := _ahead(_last_angle, hoop["angle"])
		if was > 0.0 and was < 10.0 and _ahead(angle, hoop["angle"]) <= 0.0 \
				and Vector2(aside - hoop["aside"], lift + SEAT - HOOP_HIGH).length() < HOOP_WIDE + 0.35:
			_through(hoop)
	_last_angle = angle


func _through(hoop: Dictionary) -> void:
	var node: Node3D = hoop["node"]
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 1.35, 0.12)
	tween.tween_property(node, "scale", Vector3.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	Sfx.play("sparkle", 0.0, 1.1)
	Sfx.play("whoosh", -8.0, 1.2)
	puff(node.global_position, 1.2)
	if world.quest != null and world.quest.racing:
		world.quest.through_hoop()
	else:
		sled.stars += 2
		Game.toast.emit("Läpi meni! Kaksi tähteä!")


## Looks at what the sled meets at this place, `lift` metres above the snow.
func meet(angle: float, aside: float, lift: float, _delta: float) -> void:
	_meet_hoops(angle, aside, lift)
	for star in stars:
		var away := _ahead(angle, star["angle"])
		if star["gone"]:
			if absf(away) > 60.0:
				star["gone"] = false
				star["node"].visible = true
		elif absf(away) < 1.3 and absf(aside - star["aside"]) < 1.35 and absf(lift + 0.6 - star["lift"]) < 1.7:
			star["gone"] = true
			star["node"].visible = false
			sled.stars += 1
			Sfx.play("coin", -8.0, 1.0 + 0.06 * mini(sled.stars, 10))
	for thing in snow_cats:
		var away := _ahead(angle, thing["angle"])
		if thing["gone"]:
			if absf(away) > 60.0:
				thing["gone"] = false
				thing["node"].visible = true
		elif absf(away) < 1.0 and absf(aside - thing["aside"]) < 0.85 and lift < 1.1:
			thing["gone"] = true
			thing["node"].visible = false
			puff(thing["node"].global_position, 1.6)
			Sfx.play("splash", -4.0, 0.8)
			sled.bump(0.72)
	for racer in racers:
		if racer["rest"] > 0.0 or lift > 0.9:
			continue
		if absf(_ahead(angle, racer["angle"])) < 1.4 and absf(aside - racer["aside"]) < 1.0:
			# A soft bump: the cat laughs, and is pushed aside and forward.
			racer["rest"] = 2.0
			racer["push"] = 7.0
			racer["middle"] = clampf(racer["aside"] + (1.8 if racer["aside"] > aside else -1.8), -5.0, 5.0)
			racer["cat"].say(BUMPS.pick_random())
			Sfx.play("meow", -4.0, randf_range(1.0, 1.25))
			sled.bump(0.8)


## A cloud of snow at a place in the world.
func puff(at: Vector3, size: float) -> void:
	var burst: CPUParticles3D = _bursts.pop_front()
	_bursts.append(burst)
	burst.global_position = at + world.ring_up() * 0.4
	burst.scale_amount_min = 0.7 * size
	burst.scale_amount_max = 1.4 * size
	burst.restart()


func _physics_process(delta: float) -> void:
	_time += delta
	var riding: bool = world.space.sled != null
	for racer in racers:
		racer["rest"] = maxf(0.0, racer["rest"] - delta)
		racer["push"] = move_toward(racer["push"], 0.0, 4.0 * delta)
		var was: float = racer["angle"]
		var radius: float = world.RING_MIDDLE + racer["aside"]
		racer["angle"] = wrapf(was + (racer["speed"] + racer["push"]) / radius * delta, 0.0, TAU)
		racer["aside"] = lerpf(racer["aside"], racer["middle"] + sin(_time * 0.6 + racer["phase"]) * 1.4, 1.0 - exp(-2.0 * delta))
		_place_racer(racer)
		# A cheer at the top of each hill, if she is near enough to hear it.
		if riding and fposmod(was / TAU * world.HILLS, 1.0) > fposmod(racer["angle"] / TAU * world.HILLS, 1.0) \
				and absf(_ahead(sled.angle(), racer["angle"])) < 35.0:
			racer["cat"].say(CHEERS.pick_random())


func _process(_delta: float) -> void:
	for i in stars.size():
		var node: Node3D = stars[i]["node"]
		if node.visible:
			node.rotation.y = _time * 2.2 + i


func _place_racer(racer: Dictionary) -> void:
	var up: Vector3 = world.ring_normal(racer["angle"], racer["aside"])
	var ahead: Vector3 = world.ring_ahead(racer["angle"])
	ahead = (ahead - up * ahead.dot(up)).normalized()
	# Up a ramp, and down again softly after it.
	var under := ramp_height(racer["angle"], racer["aside"])
	racer["lift"] = maxf(under, racer["lift"] - 2.2 * get_physics_process_delta_time())
	racer["node"].transform = Transform3D(Basis.looking_at(ahead, up), world.ring_point(racer["angle"], racer["aside"], racer["lift"]))


# ------------------------------------------------------------ building

## A wooden ramp on each hill, striped so that it can be seen from afar, and a
## big shining hoop behind it.
func _build_ramps() -> void:
	var step: float = TAU / world.HILLS
	for hill in world.HILLS:
		var lip: float = step * (hill + RAMP_PART)
		var aside: float = SIDES[hill % SIDES.size()]
		var paint: Array = [Pal.RED, Pal.DENIM, Pal.LEAF, Pal.PLUM, Pal.ROSE, Pal.YELLOW][hill % 6]
		# Board by board, so that it follows the snow and bends upward.
		var boards := 9
		var hoop := {"lip": fposmod(lip, TAU), "aside": aside}
		for k in boards:
			var from := -RAMP_LONG * (1.0 - float(k) / boards)
			var to := -RAMP_LONG * (1.0 - float(k + 1) / boards)
			var high := RAMP_HIGH * pow(1.0 + (from + to) * 0.5 / RAMP_LONG, 1.3)
			var a: Vector3 = world.ring_point(lip + from / world.RING_MIDDLE, aside, RAMP_HIGH * pow(1.0 + from / RAMP_LONG, 1.3))
			var b: Vector3 = world.ring_point(lip + to / world.RING_MIDDLE, aside, RAMP_HIGH * pow(1.0 + to / RAMP_LONG, 1.3))
			var board := Node3D.new()
			board.transform = Transform3D(Basis.looking_at((b - a).normalized(), world.ring_up()), (a + b) * 0.5)
			add_child(board)
			Build.box(board, Vector3(RAMP_HALF * 2.0, 0.08, a.distance_to(b) + 0.02), Mat.pair(paint if k % 2 == 0 else Pal.WHITE), Vector3(0.0, -0.04, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.box(board, Vector3(0.14, high + 0.3, a.distance_to(b) + 0.02), Mat.pair(Pal.WOOD), Vector3((RAMP_HALF - 0.02) * side, -(high + 0.3) * 0.5 + 0.06, 0.0))
			Build.no_shadows(board)
		hoop["angle"] = fposmod(lip + HOOP_AWAY / world.RING_MIDDLE, TAU)
		var node := Node3D.new()
		node.transform = world.ring_frame(hoop["angle"], aside, HOOP_HIGH)
		add_child(node)
		hoop["node"] = Build.pivot(node)
		var ring: Node3D = hoop["node"]
		for k in 16:
			# Beads in two colours all the way round: they shine like lamps.
			var a := TAU * k / 16.0
			Build.sphere(ring, 0.2, Mat.glow(paint[0] if k % 2 == 0 else Color("fff0a8")), Vector3(cos(a), sin(a), 0.0) * (HOOP_WIDE + 0.12), Vector3.ONE, 8)
		Build.torus(ring, HOOP_WIDE, HOOP_WIDE + 0.22, Mat.pair(Pal.WHITE), Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
		for side: float in [-1.0, 1.0]:
			Build.cylinder(ring, 0.0, 0.42, 0.8, Mat.pair(paint), Vector3(1.25 * side, HOOP_WIDE + 0.15, 0.0), Vector3(0.0, 0.0, -32.0 * side), 8).scale.z = 0.5
			Build.cylinder(node, 0.07, 0.09, HOOP_HIGH + 0.4, Mat.pair(Pal.DARK), Vector3((HOOP_WIDE + 0.25) * side, -HOOP_HIGH * 0.5 - 0.1, 0.0), Vector3.ZERO, 8)
		Build.no_shadows(node)
		hoops.append(hoop)


## Three stars in a row on the way down each hill, leading to its ramp, and an arch of three in the
## air after the top of every other one.
func _build_stars() -> void:
	var step: float = TAU / world.HILLS
	for hill in world.HILLS:
		var side: float = SIDES[hill % SIDES.size()]
		for k in 3:
			_star(step * (hill + 0.24 + k * 0.07), side * (0.7 + 0.15 * k), 0.75)
		if hill % 2 == 1:
			for k in 3:
				_star(step * (hill + 0.03 + k * 0.05), 0.0, 3.4 - absf(k - 1.0) * 0.5)


func _star(angle: float, aside: float, lift: float) -> void:
	var holder := Node3D.new()
	holder.transform = world.ring_frame(angle, aside, lift)
	add_child(holder)
	var star := Node3D.new()
	holder.add_child(star)
	var gold := Mat.glow(Color("ffd94a"))
	Build.sphere(star, 0.2, gold, Vector3.ZERO, Vector3(1.0, 1.0, 0.6), 8)
	for k in 5:
		var arm := Build.pivot(star, Vector3.ZERO, Vector3(0.0, 0.0, k * 72.0))
		Build.cylinder(arm, 0.0, 0.17, 0.42, gold, Vector3(0.0, 0.28, 0.0), Vector3.ZERO, 6).scale.z = 0.55
	Build.melt(star)
	Build.no_shadows(star)
	stars.append({"node": star, "angle": fposmod(angle, TAU), "aside": aside, "lift": lift, "gone": false})


func _build_snow_cats(rng: RandomNumberGenerator) -> void:
	var step: float = TAU / SNOW_CATS
	for i in SNOW_CATS:
		# On the way down only, so that nothing stands on a jump.
		var angle := step * (i + rng.randf_range(0.1, 0.6))
		var part := fposmod(angle / TAU * world.HILLS, 1.0)
		if part > 0.7 or part < 0.16:
			angle += TAU / world.HILLS * 0.4
		var aside := rng.randf_range(-6.0, 6.0)
		for star in stars:
			if absf(_ahead(angle, star["angle"])) < 5.0 and absf(aside - star["aside"]) < 1.8:
				aside = wrapf(aside + 3.6, -6.0, 6.0)
		for hoop in hoops:
			# Nothing stands on a ramp, or where she comes down after it.
			var away := _ahead(hoop["lip"], angle)
			if away > -9.0 and away < 26.0 and absf(aside - hoop["aside"]) < 3.2:
				aside = clampf(hoop["aside"] + (3.6 if hoop["aside"] < 1.0 else -3.6), -6.2, 6.2)
		var cat: Node3D = world.snow_cat()
		cat.transform = world.ring_frame(angle, aside)
		# It looks up the hill at whoever is coming.
		cat.rotate_object_local(Vector3.UP, PI)
		cat.scale = Vector3.ONE * 1.15
		add_child(cat)
		Build.no_shadows(cat)
		snow_cats.append({"node": cat, "angle": fposmod(angle, TAU), "aside": aside, "lift": 0.0, "gone": false})


func _build_racers(rng: RandomNumberGenerator) -> void:
	for i in RACERS:
		var node := Node3D.new()
		add_child(node)
		var paint := Mat.pair([Pal.YELLOW, Pal.LEAF, Pal.DENIM, Pal.ROSE, Pal.PLUM, Pal.RED, Pal.CREAM][i % 7])
		Build.box(node, Vector3(0.46, 0.05, 0.9), paint, Vector3(0.0, 0.12, 0.0))
		Build.box(node, Vector3(0.46, 0.22, 0.05), paint, Vector3(0.0, 0.21, -0.46), Vector3(-25.0, 0.0, 0.0))
		for side in [-1.0, 1.0]:
			Build.box(node, Vector3(0.05, 0.08, 1.0), Mat.pair(Pal.DARK), Vector3(0.19 * side, 0.05, -0.02))
		var cat := WalkingCat.new()
		var coat: Dictionary = COATS[i % COATS.size()]
		for part in coat:
			cat.set(part, coat[part])
		cat.sitting = true
		cat.position = Vector3(0.0, 0.14, 0.08)
		cat.scale = Vector3.ONE * 1.25
		node.add_child(cat)
		Build.no_shadows(node)
		var aside := rng.randf_range(-4.5, 4.5)
		racers.append({"node": node, "cat": cat, "angle": TAU * (i + 0.35) / RACERS, "aside": aside, "middle": aside,
				"speed": rng.randf_range(8.5, 12.5), "phase": rng.randf() * TAU, "rest": 0.0, "push": 0.0, "lift": 0.0})
		_place_racer(racers[-1])


func _burst() -> CPUParticles3D:
	var burst := CPUParticles3D.new()
	var flake := SphereMesh.new()
	flake.radius = 0.14
	flake.height = 0.28
	flake.radial_segments = 6
	flake.rings = 3
	burst.mesh = flake
	burst.material_override = Mat.glow(Pal.WHITE[0])
	burst.amount = 26
	burst.lifetime = 0.8
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.local_coords = false
	burst.direction = world.ring_up()
	burst.spread = 75.0
	burst.gravity = -world.ring_up() * 8.0
	burst.initial_velocity_min = 2.5
	burst.initial_velocity_max = 6.0
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.emitting = false
	add_child(burst)
	return burst
