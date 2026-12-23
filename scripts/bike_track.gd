extends Node3D
## The dirt bike track of the jungle planet. It goes right round the planet and
## joins up with itself, so it never ends. It winds from side to side, and on
## it there are jumps, rows of small bumps, mud pits, arrows that give speed,
## and bananas.
##
## A place on the track is two numbers: how many metres along it, from the
## start (0) up to `length`, and how many metres aside from its middle, + to
## the right. height() says how high the track is there above the smooth ball
## of the planet. The jumps are in the surface itself, right across it, so she
## cannot miss them.
##
## jungle_planet.gd makes this, calls prepare() before it makes the ground
## (which has to be flat under the track) and adds it to itself afterwards.
## The monkeys that ride here are in monkey_riders.gd, her bike in dirt_bike.gd.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Critter := preload("res://scripts/critter.gd")
const MonkeyRiders := preload("res://scripts/monkey_riders.gd")

## She has taken a banana.
signal banana_taken

const DIRT := [Color("d7935f"), Color("a96a45")]
const RUT := [Color("bd7b4e"), Color("925838")]
const BANK := [Color("e6b07c"), Color("bb8459")]
const EARTH := [Color("a66f49"), Color("7a4c36")]
const MUD := [Color("7a5140"), Color("573729")]
const MUD_SHINE := [Color("99705a"), Color("6f4b3c")]

## She can ride this far from the middle; the banks go on to EDGE, and from
## there the earth slopes down to the ground at SKIRT. The bike parks at PARKED.
const HALF := 4.4
const EDGE := 5.4
const SKIRT := 7.8
const PARKED := 8.7
## The ground is flat this far from the middle.
const FLAT := 10.5
## Her bike waits here: just after the start, on the side of the village.
const STATION := 7.0
const STATION_ASIDE := -PARKED
## The track is this much higher than the ground round it.
const BASE := 0.12
const BERM := 0.42
## How much the track leans into its bends.
const TILT := 4.0
## How far it winds from side to side: [how many times round the planet, metres].
const WINDING := [[2.0, 8.0], [5.0, -2.0], [8.0, -0.75]]
const WIDEST := 9.6
const SAMPLE := 0.25

## The jumps, each with the place where it begins, in metres from the start:
##   ["hump", where, how long, how high]            a round hill
##   ["bumps", where, how many, how long, how high]  a row of small ones
##   ["kicker", where, how long, how high]          a ramp that ends in the air
##   ["table", where, ramp, flat part, how high]    up, along and down
const JUMPS := [
	["bumps", 30.0, 4, 5.5, 0.5],
	["kicker", 74.0, 7.0, 1.5],
	["hump", 121.0, 16.0, 1.15],
	["table", 148.0, 7.0, 9.0, 1.6],
	["bumps", 184.0, 5, 5.0, 0.45],
	["kicker", 224.0, 8.0, 2.0],
	["hump", 268.0, 18.0, 1.4],
	["kicker", 298.0, 7.0, 1.5],
	["bumps", 333.0, 3, 6.0, 0.55],
]
## The mud pits: [where, aside, how wide from the middle to the edge]. There is
## always room to go round them.
const MUDS := [
	[58.0, 2.6, 1.7], [67.0, -2.7, 1.5], [108.0, -2.0, 1.9], [114.5, 2.9, 1.5], [142.0, 2.6, 1.6], [178.0, -2.5, 1.7],
	[214.0, 2.3, 1.8], [257.0, -2.2, 1.9], [291.0, 2.7, 1.6], [326.0, 2.5, 1.7], [357.0, -2.5, 1.7],
]
## The arrows that give speed: [where, aside].
const BOOSTS := [[64.0, 0.6], [216.0, -1.9], [314.0, -1.2], [362.0, 2.0]]
## Rows of bananas: [where the first one is, metres between them, aside from, aside to, how many, how high].
const BANANAS := [
	[14.0, 4.0, -2.0, 1.0, 3, 0.9], [84.0, 4.0, 0.0, 0.0, 3, 2.6], [104.0, 4.0, 1.5, 2.6, 3, 0.9], [152.0, 5.0, -1.5, 1.5, 3, 0.9],
	[206.0, 4.0, -1.0, -2.0, 3, 0.9], [235.0, 4.5, 0.0, 0.0, 3, 3.0], [273.0, 4.0, 2.0, -1.0, 3, 1.0], [308.0, 4.0, 0.0, -1.2, 3, 2.4],
	[348.0, 5.0, 1.5, 0.5, 3, 0.9],
]
## Every so many bananas give a coin.
const PER_COIN := 3

## Set by the planet.
var world
var bike
var riders: MonkeyRiders

var length := 0.0

## The circle round the planet that the track winds about: at right angles to
## `axis`, from `start` towards `onward`.
var axis := Vector3(0.0, 0.43, -0.9028)
var start := Vector3.BACK
var onward := Vector3.RIGHT

var _radius := 60.0
# One entry for every SAMPLE metres along the track (near enough; see _space).
var _middle := PackedVector3Array()
var _along := PackedVector3Array()
var _bend := PackedFloat32Array()
var _high := PackedFloat32Array()
var _climb := PackedFloat32Array()
var _space := SAMPLE
# How far the track is from the circle, for each of 2048 directions along it.
var _swing := PackedFloat32Array()
var _narrow := PackedFloat32Array()

var _bananas: Array[Dictionary] = []  # {node, at, aside, lift, gone}
var _taken := 0
var _puffs: Array[CPUParticles3D] = []
var _muds: Array = []
var _in_mud := 0.0
var _time := 0.0


# ------------------------------------------------------------ the shape

## Works out the shape of the track for a planet of this size.
func prepare(radius: float) -> void:
	_radius = radius
	axis = axis.normalized()
	start = (Vector3.UP - axis * axis.y).normalized()
	onward = axis.cross(start)
	var fine := 4096
	var ring := PackedVector3Array()
	var far := PackedFloat32Array()
	for i in fine + 1:
		ring.append(_winding_place(TAU * i / fine))
		far.append(0.0 if i == 0 else far[-1] + ring[i].distance_to(ring[i - 1]) * radius)
	length = far[-1]
	var count := roundi(length / SAMPLE)
	_space = length / count
	var k := 0
	for i in count:
		var want := i * _space
		while far[k + 1] < want:
			k += 1
		_middle.append(ring[k].lerp(ring[k + 1], (want - far[k]) / maxf(far[k + 1] - far[k], 0.00001)).normalized())
		_high.append(_profile(want))
	for i in count:
		var way := _middle[(i + 2) % count] - _middle[(i - 2 + count) % count]
		_along.append((way - _middle[i] * way.dot(_middle[i])).normalized())
	for i in count:
		# Over six metres, so that the track leans over softly.
		var a := _along[(i - 12 + count) % count]
		var b := _along[(i + 12) % count]
		_bend.append(-a.cross(b).dot(_middle[i]) / (24.0 * _space))
		var back := _high[i] - _high[(i - 1 + count) % count]
		var on := _high[(i + 1) % count] - _high[i]
		# The edge of a jump does not count: there she is already in the air.
		if on < -0.4:
			on = back
		if back < -0.4:
			back = on
		_climb.append((back + on) * 0.5 / _space)
	for i in 2048:
		var angle := TAU * i / 2048.0
		_swing.append(_winding(angle))
		var slope := (_winding(angle + 0.01) - _winding(angle - 0.01)) / (0.02 * radius)
		_narrow.append(1.0 / sqrt(1.0 + slope * slope))


func _winding(angle: float) -> float:
	var aside := 0.0
	for wave in WINDING:
		aside += sin(angle * float(wave[0])) * float(wave[1])
	return aside


func _winding_place(angle: float) -> Vector3:
	var turn := _winding(angle) / _radius
	return (start * cos(angle) + onward * sin(angle)) * cos(turn) + axis * sin(turn)


## How high the jumps make the middle of the track at `at`.
func _profile(at: float) -> float:
	for jump in JUMPS:
		var into: float = at - float(jump[1])
		if into < 0.0:
			continue
		match jump[0]:
			"hump":
				if into < jump[2]:
					return jump[3] * pow(sin(PI * into / jump[2]), 2.0)
			"bumps":
				if into < jump[2] * jump[3]:
					return jump[4] * pow(sin(PI * into / jump[3]), 2.0)
			"kicker":
				if into <= jump[2]:
					return jump[3] * pow(into / jump[2], 1.6)
			"table":
				var ramp: float = jump[2]
				if into < ramp:
					return jump[4] * smoothstep(0.0, 1.0, into / ramp)
				if into < ramp + jump[3]:
					return jump[4]
				if into < ramp * 2.0 + jump[3]:
					return jump[4] * smoothstep(1.0, 0.0, (into - ramp - jump[3]) / ramp)
	return 0.0


func wrap_at(at: float) -> float:
	return fposmod(at, length)


## How many metres `there` is ahead of `here` along the track (a minus if behind).
func ahead(here: float, there: float) -> float:
	return wrapf(there - here, -length * 0.5, length * 0.5)


## True if she has just gone over the starting line.
func crossed_line(was: float, now: float) -> bool:
	return was > length * 0.75 and now < length * 0.25


func _from_table(table: PackedFloat32Array, at: float) -> float:
	var i := fposmod(at, length) / _space
	var k := int(i)
	var n := table.size()
	return lerpf(table[k % n], table[(k + 1) % n], i - k)


func middle(at: float) -> Vector3:
	var i := fposmod(at, length) / _space
	var k := int(i)
	var n := _middle.size()
	return _middle[k % n].lerp(_middle[(k + 1) % n], i - k).normalized()


## The way the track goes here.
func forward(at: float) -> Vector3:
	var i := fposmod(at, length) / _space
	var k := int(i)
	var n := _along.size()
	return _along[k % n].lerp(_along[(k + 1) % n], i - k).normalized()


## To the right, straight across the track.
func side(at: float) -> Vector3:
	return forward(at).cross(middle(at)).normalized()


## How sharply it bends: + to the right. One divided by this is the radius of the bend.
func bend(at: float) -> float:
	return _from_table(_bend, at)


## The direction from the middle of the planet to a place on the track.
func place(at: float, aside: float) -> Vector3:
	var turn := aside / _radius
	return (middle(at) * cos(turn) + side(at) * sin(turn)).normalized()


## How high the track is here above the smooth ball of the planet. Beside the
## track that is the ground.
func height(at: float, aside: float) -> float:
	return maxf(0.0, _surface(_from_table(_high, at), bend(at), aside))


func _surface(high: float, curve: float, aside: float) -> float:
	var out := absf(aside)
	var inside := clampf(aside, -EDGE, EDGE)
	var tilt := curve * TILT
	var top := BASE + high - tilt * inside + absf(tilt) * EDGE + BERM * smoothstep(HALF - 0.5, HALF + 0.6, out)
	if out <= EDGE:
		return top
	return lerpf(top, -0.35, smoothstep(EDGE, SKIRT, out))


## The point on the track, `lift` metres above it.
func point(at: float, aside: float, lift := 0.0) -> Vector3:
	return place(at, aside) * (_radius + height(at, aside) + lift)


## Straight out from the surface of the track.
func normal(at: float, aside: float) -> Vector3:
	if absf(aside) > EDGE:
		return place(at, aside)
	var high := _from_table(_high, at)
	var curve := bend(at)
	var across := (_surface(high, curve, minf(aside + 0.4, EDGE)) - _surface(high, curve, maxf(aside - 0.4, -EDGE))) / 0.8
	return (place(at, aside) - forward(at) * _from_table(_climb, at) - side(at) * across).normalized()


## A frame standing on the track: its -Z is the way the track goes.
func frame(at: float, aside: float, lift := 0.0) -> Transform3D:
	var up := normal(at, aside)
	var way := forward(at)
	return Transform3D(Basis.looking_at((way - up * way.dot(up)).normalized(), up), point(at, aside, lift))


## Where on the track a direction is: x is how far along it, y how far aside.
func nearest(dir: Vector3) -> Vector2:
	var angle := atan2(dir.dot(onward), dir.dot(start))
	var at := fposmod(angle / TAU, 1.0) * length
	for i in 6:
		var step := dir.dot(forward(at)) * _radius
		at = fposmod(at + clampf(step, -12.0, 12.0), length)
		if absf(step) < 0.05:
			break
	return Vector2(at, asin(clampf(dir.dot(side(at)), -1.0, 1.0)) * _radius)


## How far a direction is from the middle of the track, in metres.
func distance(dir: Vector3) -> float:
	var from_circle := absf(asin(clampf(dir.dot(axis), -1.0, 1.0))) * _radius
	if from_circle > WIDEST + 25.0:
		return from_circle - WIDEST
	return absf(nearest(dir).y)


## Nearly the same, but quicker: the ground asks this for every one of its corners.
func roughly(dir: Vector3) -> float:
	var from_circle := asin(clampf(dir.dot(axis), -1.0, 1.0)) * _radius
	if absf(from_circle) > WIDEST + 25.0:
		return absf(from_circle) - WIDEST
	var i := int(fposmod(atan2(dir.dot(onward), dir.dot(start)) / TAU, 1.0) * 2048.0) % 2048
	return absf(from_circle - _swing[i]) * _narrow[i]


# ------------------------------------------------------------ what is on it

func mud_at(at: float, aside: float) -> bool:
	for mud in MUDS:
		var away := ahead(mud[0], at)
		if absf(away) < 4.0 and Vector2(away / 1.35, aside - float(mud[1])).length() < mud[2]:
			return true
	return false


## Puts every banana back, for the start of a ride.
func restore() -> void:
	for banana in _bananas:
		banana["gone"] = false
		banana["node"].visible = true


## Takes the bananas at this place, `lift` metres above the track.
func pick(at: float, aside: float, lift: float) -> void:
	for banana in _bananas:
		var away := ahead(at, banana["at"])
		if banana["gone"]:
			if absf(away) > 60.0:
				banana["gone"] = false
				banana["node"].visible = true
		elif absf(away) < 1.4 and absf(aside - banana["aside"]) < 1.5 and absf(lift + 0.7 - banana["lift"]) < 1.9:
			banana["gone"] = true
			banana["node"].visible = false
			_got_banana()


## Looks at what she meets at this place, `lift` metres above the track.
func meet(at: float, aside: float, lift: float, delta: float) -> void:
	pick(at, aside, lift)
	if lift < 0.4:
		for arrow in BOOSTS:
			if absf(ahead(at, arrow[0])) < 2.8 and absf(aside - arrow[1]) < 1.6:
				bike.boost()
		if mud_at(at, aside):
			if _in_mud <= 0.0:
				Sfx.play("splash", -6.0, 0.6)
				puff(point(at, aside), 1.0, true)
			_in_mud = 0.5
	_in_mud -= delta
	riders.meet(at, aside, lift)


func _got_banana() -> void:
	_taken += 1
	Sfx.play("coin", -9.0, 1.0 + 0.07 * (_taken % 6))
	if _taken % PER_COIN == 0:
		Game.coins += 1
		Game.changed.emit()
	banana_taken.emit()


# The bike asks these; the race is in monkey_riders.gd.

func holds_her() -> bool:
	return riders.counting()


func racing() -> bool:
	return riders.racing()


func round_done() -> void:
	riders.round_done()


func got_off() -> void:
	riders.got_off()


## A cloud of dirt, or a splash of mud, at a place in the world.
func puff(at: Vector3, size: float, muddy := false) -> void:
	var burst: CPUParticles3D = _puffs.pop_front()
	_puffs.append(burst)
	var up := at.normalized()
	burst.global_position = at + up * 0.2
	burst.direction = up
	burst.gravity = -up * 9.0
	burst.color = MUD[0] if muddy else BANK[0]
	burst.scale_amount_min = 0.6 * size
	burst.scale_amount_max = 1.3 * size
	burst.restart()


func _process(delta: float) -> void:
	_time += delta
	for i in _bananas.size():
		var node: Node3D = _bananas[i]["node"]
		if node.visible:
			(node.get_child(0) as Node3D).rotation.y = _time * 2.4 + i * 0.5
	# On her own bike, or in the rover, she can pick the bananas as well.
	var mine: Node3D = world.space.vehicle()
	if mine != null:
		var spot := nearest(mine.global_position.normalized())
		if absf(spot.y) < EDGE:
			pick(spot.x, spot.y, mine.global_position.length() - _radius - height(spot.x, spot.y))


# ------------------------------------------------------------ building

## Makes everything, with a pause here and there (world.gd, rest()).
func build() -> void:
	await _build_ground()
	await world.rest()
	_build_muds()
	_build_boosts()
	_build_bananas()
	await world.rest()
	_build_start()
	await world.rest()
	_build_posts()
	await world.rest()
	for i in 4:
		_puffs.append(_make_puff())
	riders = MonkeyRiders.new()
	riders.name = "MonkeyRiders"
	riders.track = self
	riders.world = world
	add_child(riders)


## The track is made of strips that run all the way round it, each with its own colour.
func _build_ground() -> void:
	# The rows across the track: every third sample, and all of them at the edge of a jump.
	var rows: Array[int] = []
	var count := _middle.size()
	for i in count:
		var lip := absf(_high[(i + 1) % count] - _high[i]) > 0.4 or absf(_high[i] - _high[(i - 1 + count) % count]) > 0.4
		if i % 3 == 0 or lip:
			rows.append(i)
	rows.append(count)  # the first one again
	var solid := PackedVector3Array()
	for strip in [
		[[-SKIRT, -7.0, -6.2, -EDGE], EARTH], [[-EDGE, -HALF - 0.45, -HALF, -HALF + 0.55], BANK], [[-HALF + 0.55, -3.0, -2.1], DIRT],
		[[-2.1, -1.45], RUT], [[-1.45, 0.0, 1.25], DIRT], [[1.25, 1.9], RUT], [[1.9, 3.0, HALF - 0.55], DIRT],
		[[HALF - 0.55, HALF, HALF + 0.45, EDGE], BANK], [[EDGE, 6.2, 7.0, SKIRT], EARTH],
	]:
		var sides: Array = strip[0]
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var corners := PackedInt32Array()
		for i in rows:
			var at := i * _space
			var k := i % count
			for aside: float in sides:
				# The wheel tracks wander a little.
				var wander := sin(at * 0.21) * 0.35 + sin(at * TAU / length * 23.0) * 0.2 if absf(aside) < 2.5 and absf(aside) > 0.1 else 0.0
				wander *= smoothstep(0.0, 12.0, at) * smoothstep(0.0, 12.0, length - at)
				var out: float = aside + wander
				points.append(place(at, out) * (_radius + _surface(_high[k], _bend[k], out)))
				normals.append(_edge_normal(at, out))
		var across := sides.size()
		for r in rows.size() - 1:
			for s in across - 1:
				var a := r * across + s
				corners.append_array([a, a + across, a + 1, a + 1, a + across, a + across + 1])
		_add_mesh(points, normals, corners, Mat.pair(strip[1]))
		for c in corners:
			solid.append(points[c])
		await world.rest()
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var faces := ConcavePolygonShape3D.new()
	faces.backface_collision = true
	faces.set_faces(solid)
	shape.shape = faces
	body.add_child(shape)
	add_child(body)


func _edge_normal(at: float, aside: float) -> Vector3:
	if absf(aside) <= EDGE:
		return normal(at, aside)
	# The earth beside it slopes down and away.
	return (place(at, aside) + side(at) * signf(aside) * (0.35 + _from_table(_high, at))).normalized()


func _add_mesh(points: PackedVector3Array, normals: PackedVector3Array, corners: PackedInt32Array, mat: Material) -> void:
	# Godot wants triangles clockwise seen from outside. If the first one is not, turn them all.
	var turned := (points[corners[2]] - points[corners[0]]).cross(points[corners[1]] - points[corners[0]])
	if turned.dot(normals[corners[0]]) < 0.0:
		for t in range(0, corners.size(), 3):
			var swap := corners[t + 1]
			corners[t + 1] = corners[t + 2]
			corners[t + 2] = swap
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = mat
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shape)


## Brown puddles lying on the track, with a shiny part and a few bubbles.
func _build_muds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for mud in MUDS:
		var phase := rng.randf() * TAU
		_blob(mud, 1.0, phase, 0.03, Mat.pair(MUD))
		_blob(mud, 0.62, phase + 1.7, 0.045, Mat.pair(MUD_SHINE))
		for k in 4:
			var a := rng.randf() * TAU
			var out := rng.randf_range(0.2, 0.7) * float(mud[2])
			var bubble := Build.sphere(self, rng.randf_range(0.08, 0.16), Mat.pair(MUD_SHINE),
					point(mud[0] + cos(a) * out * 1.3, mud[1] + sin(a) * out, 0.03), Vector3.ONE, 8)
			bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _blob(mud: Array, size: float, phase: float, lift: float, mat: Material) -> void:
	var points := PackedVector3Array([point(mud[0], mud[1], lift)])
	var normals := PackedVector3Array([normal(mud[0], mud[1])])
	var corners := PackedInt32Array()
	var spokes := 28
	for ring in 2:
		for k in spokes:
			var a := TAU * k / spokes
			var out: float = float(mud[2]) * size * (0.5 if ring == 0 else 1.0) * (1.0 + 0.1 * sin(a * 3.0 + phase) + 0.06 * sin(a * 5.0 - phase))
			var at: float = mud[0] + cos(a) * out * 1.35
			var aside: float = mud[1] + sin(a) * out
			points.append(point(at, aside, lift))
			normals.append(normal(at, aside))
	for k in spokes:
		var on := (k + 1) % spokes
		corners.append_array([0, 1 + k, 1 + on])
		corners.append_array([1 + k, 1 + spokes + k, 1 + on, 1 + on, 1 + spokes + k, 1 + spokes + on])
	_add_mesh(points, normals, corners, mat)


func _build_boosts() -> void:
	for arrow in BOOSTS:
		var node := Node3D.new()
		node.transform = frame(arrow[0], arrow[1], 0.04)
		add_child(node)
		for k in 3:
			var paint := Mat.glow([Color("fff3a0"), Color("ffd94a"), Color("ffb23f")][k])
			for half: float in [-1.0, 1.0]:
				# Long and pointed, as she sees them from far behind and low down.
				Build.box(node, Vector3(2.5, 0.04, 0.62), paint, Vector3(0.62 * half, 0.0, 2.3 - k * 1.9), Vector3(0.0, -58.0 * half, 0.0))
		Build.no_shadows(node)
		Build.bake(node)


func _build_bananas() -> void:
	for row in BANANAS:
		for k in int(row[4]):
			var part := float(k) / maxf(1.0, row[4] - 1.0)
			var at: float = row[0] + row[1] * k
			var aside := lerpf(row[2], row[3], part)
			# In the air they make an arch, the way she flies.
			var lift: float = row[5] + (0.5 * (1.0 - absf(part * 2.0 - 1.0)) if row[5] > 1.5 else 0.0)
			var holder := Node3D.new()
			holder.transform = frame(at, aside, lift)
			add_child(holder)
			var fruit := banana(1.0)
			holder.add_child(fruit)
			Critter.halo(holder, Color("ffe98a"), Vector3.ZERO, 1.1)
			_bananas.append({"node": holder, "at": wrap_at(at), "aside": aside, "lift": lift, "gone": false})


## One banana, as long as her arm so that it can be seen from afar.
static func banana(size: float) -> Node3D:
	var b := Node3D.new()
	var peel := Mat.cel(Color("ffe14d"), Color("e0aa2e"))
	var tip := Mat.pair(Pal.DARK)
	var at := Vector3(-0.28, 0.12, 0.0) * size
	for k in 7:
		var a := lerpf(-1.0, 1.0, (k + 1) / 7.0)
		var to := Vector3(a * 0.28, 0.12 * a * a - 0.06 + 0.02, 0.0) * size
		if k == 0:
			at = Vector3(-0.28, 0.08, 0.0) * size
		var thick := (0.085 - 0.045 * a * a) * size
		Critter.stick(b, at, to, thick, thick, peel)
		Build.sphere(b, thick, peel, to, Vector3.ONE, 7)
		at = to
	for end: float in [-1.0, 1.0]:
		Build.sphere(b, 0.035 * size, tip, Vector3(0.3 * end, 0.1, 0.0) * size, Vector3.ONE, 6)
	b.rotation_degrees = Vector3(0.0, 0.0, 24.0)
	Build.no_shadows(b)
	Build.bake(b)
	var holder := Node3D.new()
	holder.add_child(b)
	return holder


## A bamboo gate over the starting line, with chequered squares on the ground.
func _build_start() -> void:
	var gate := Node3D.new()
	gate.transform = frame(0.0, 0.0)
	add_child(gate)
	var cane := Mat.cel(Color("cfd27a"), Color("9aa552"))
	var knot := Mat.cel(Color("a9b05a"), Color("7c8a41"))
	for half: float in [-1.0, 1.0]:
		for k in 2:
			var foot := Vector3((6.1 + k * 0.42) * half, -0.5, 0.0)
			Build.cylinder(gate, 0.13, 0.16, 5.9, cane, foot + Vector3(0.0, 2.95, 0.0), Vector3.ZERO, 9)
			for n in 5:
				Build.cylinder(gate, 0.175, 0.175, 0.07, knot, foot + Vector3(0.0, 0.9 + n * 1.1 + k * 0.4, 0.0), Vector3.ZERO, 9)
		# A torch on each side.
		Critter.halo(gate, Color("ffc46b"), Vector3(6.3 * half, 5.75, 0.0), 2.6)
		Build.sphere(gate, 0.24, Mat.glow(Color("ffb84d")), Vector3(6.3 * half, 5.7, 0.0), Vector3(0.8, 1.4, 0.8), 9)
		Build.sphere(gate, 0.13, Mat.glow(Color("fff0a8")), Vector3(6.3 * half, 5.62, -0.12), Vector3(0.8, 1.4, 0.8), 8)
	for k in 2:
		Build.cylinder(gate, 0.12, 0.12, 13.4, cane, Vector3(0.0, 3.75 + k * 1.35, 0.0), Vector3(0.0, 0.0, 90.0), 9)
	Build.box(gate, Vector3(9.0, 1.15, 0.12), Mat.pair(Pal.CREAM), Vector3(0.0, 4.43, 0.0))
	for k in 18:
		for row in 2:
			if (k + row) % 2 == 0:
				Build.box(gate, Vector3(0.5, 0.16, 0.16), Mat.pair(Pal.DARK), Vector3(-4.25 + k * 0.5, 3.96 + row * 0.94, 0.0))
	for face: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = "VIIDAKKORATA"
		label.font_size = 110
		label.pixel_size = 0.0078
		label.modulate = Pal.COFFEE
		label.outline_size = 0
		label.double_sided = false
		label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		label.position = Vector3(0.0, 4.43, 0.1 * face)
		label.rotation_degrees = Vector3(0.0, 0.0 if face > 0.0 else 180.0, 0.0)
		gate.add_child(label)
	# Leaves hanging from the top.
	var leaf := Mat.pair(Pal.LEAF)
	for k in 15:
		Build.sphere(gate, 0.34, leaf, Vector3(-6.3 + k * 0.9, 5.2 + sin(k * 2.1) * 0.12, sin(k * 1.3) * 0.1), Vector3(0.75, 0.5 + 0.25 * sin(k * 1.7), 0.5), 7)
	Build.bake(gate)
	# The chequered line.
	for k in 18:
		for row in 2:
			var square := Node3D.new()
			square.transform = frame((row - 0.5) * 0.48, -4.08 + k * 0.48, 0.012)
			add_child(square)
			Build.box(square, Vector3(0.47, 0.02, 0.47), Mat.pair(Pal.WHITE if (k + row) % 2 == 0 else Pal.DARK)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Bamboo stakes along both sides, and flags where the jumps end.
func _build_posts() -> void:
	var stakes: Array[Transform3D] = []
	var bands: Array[Transform3D] = []
	var many := int(length / 6.0)
	for i in many:
		var at := length * i / many
		if minf(at, length - at) < 4.0 or (at > 4.0 and at < 12.0):
			continue  # the gate, and the way to the bike
		for half: float in [-1.0, 1.0]:
			var up := place(at, 5.75 * half)
			var foot := up * (_radius + maxf(0.0, _surface(_from_table(_high, at), bend(at), 5.75 * half)))
			var basis_there := Basis.looking_at(forward(at), up)
			stakes.append(Transform3D(basis_there, foot + up * 0.4))
			bands.append(Transform3D(basis_there, foot + up * 0.86))
	var stake := CylinderMesh.new()
	stake.top_radius = 0.07
	stake.bottom_radius = 0.085
	stake.height = 1.2
	stake.radial_segments = 7
	stake.rings = 1
	_batch(stake, Mat.cel(Color("cfd27a"), Color("9aa552")), stakes)
	var band := CylinderMesh.new()
	band.top_radius = 0.1
	band.bottom_radius = 0.1
	band.height = 0.2
	band.radial_segments = 7
	band.rings = 1
	_batch(band, Mat.pair(Pal.RED), bands)
	for jump in JUMPS:
		if jump[0] == "bumps" or jump[0] == "hump":
			continue
		var edge: float = jump[1] + jump[2]
		for half: float in [-1.0, 1.0]:
			var flag := Node3D.new()
			flag.transform = frame(edge - 0.3, 5.6 * half)
			add_child(flag)
			Build.cylinder(flag, 0.045, 0.055, 2.6, Mat.pair(Pal.WOOD), Vector3(0.0, 1.0, 0.0), Vector3.ZERO, 7)
			var cloth := Build.cylinder(flag, 0.0, 0.42, 0.95, Mat.pair(Pal.YELLOW if half > 0.0 else Pal.ROSE), Vector3(0.46 * half, 2.0, 0.0), Vector3(0.0, 0.0, -90.0 * half), 4)
			cloth.scale = Vector3(1.0, 1.0, 0.12)
		if jump[0] == "kicker":
			# A painted edge, so that she sees it coming.
			for k in 8:
				var tile := Node3D.new()
				tile.transform = frame(edge - 0.55, -3.5 + k * 1.0, 0.015)
				add_child(tile)
				Build.box(tile, Vector3(0.98, 0.03, 0.75), Mat.pair(Pal.YELLOW if k % 2 == 0 else Pal.WHITE)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _batch(mesh: Mesh, mat: Material, places: Array[Transform3D]) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var all := MultiMeshInstance3D.new()
	all.multimesh = many
	all.material_override = mat
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(all)


func _make_puff() -> CPUParticles3D:
	var burst := CPUParticles3D.new()
	var crumb := SphereMesh.new()
	crumb.radius = 0.12
	crumb.height = 0.24
	crumb.radial_segments = 6
	crumb.rings = 3
	burst.mesh = crumb
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	burst.material_override = paint
	burst.amount = 18
	burst.lifetime = 0.7
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.local_coords = false
	burst.spread = 70.0
	burst.initial_velocity_min = 2.0
	burst.initial_velocity_max = 5.0
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.emitting = false
	add_child(burst)
	return burst
