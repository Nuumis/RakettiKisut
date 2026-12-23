extends Node3D
## The playground, west of the village: a big wooden rocket with a slide in the middle,
## and toys, trees and small things round it on soft bark and sand.
##
## home_planet.gd makes this part, sets `world` and adds it to the world. Everything is
## measured in metres from the middle of the place (x east, y south): see at(), and
## scripts/playground/plan.gd, where all places are. The ground is painted by
## scripts/playground/ground.gd. What stands here is made in models/playground.py;
## each toy has a file of its own in scripts/playground/.

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const Plan := preload("res://scripts/playground/plan.gd")
const Ground := preload("res://scripts/playground/ground.gd")
const Yard := preload("res://scripts/playground/yard.gd")
const Timber := preload("res://scripts/playground/timber.gd")
const Tower := preload("res://scripts/playground/tower.gd")
const BigSwing := preload("res://scripts/playground/swing.gd")
const SlidingKitten := preload("res://scripts/playground/slider.gd")
const Clay := preload("res://scripts/clay.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Swinger := preload("res://scripts/playground/swinger.gd")
const Cloth := preload("res://scripts/cloth.gd")
const Trampoline := preload("res://scripts/playground/trampoline.gd")
const Sandpit := preload("res://scripts/playground/sandpit.gd")
const Rider := preload("res://scripts/playground/rider.gd")
const Seesaw := preload("res://scripts/playground/seesaw.gd")
const Helm := preload("res://scripts/playground/helm.gd")
const Dome := preload("res://scripts/playground/dome.gd")
const Merry := preload("res://scripts/playground/merry.gd")
const Playhouse := preload("res://scripts/playground/playhouse.gd")
const Drinking := preload("res://scripts/playground/drinking.gd")
const Bell := preload("res://scripts/playground/bell.gd")
const Stumps := preload("res://scripts/playground/stumps.gd")
const Balloon := preload("res://scripts/playground/balloon.gd")

## What blocks her but not the camera (player.gd).
const GLASS := 4
const PANEL := 1.2             # the length of one piece of the fence
const FENCE_OUT := 10.45       # how far from the middle it stands
## Where the bell hangs, seen from the arch: outside, on the right hand of whoever comes in.
const BELL := Transform3D(Basis.IDENTITY, Vector3(-1.43, 1.30, -0.115))

## Set by world.gd before this part is added to the world.
var world
var tower: Tower
var helm: Helm                    # the wheel on its platform
var swing: BigSwing
var trampoline: Trampoline
var sandpit: Sandpit
var tyre: Swinger
var riders: Array[Node3D] = []   # a snail, a rocket and a cat on springs
var seesaw: Seesaw
var merry: Merry
var dome: Dome
var playhouse: Playhouse
var drinking: Drinking           # a stone cat with a bowl of water
var bell: Bell                    # on the arch
var balloon: Balloon             # a cat on a rope over the rocket
var stumps: Stumps               # five notes to hop along
var digger: Node3D
var granny: Node3D               # knits on the cat bench and looks after them all
var slider: SlidingKitten
var _ridges := {}
var middle: Vector3

var _solid: StaticBody3D
var _bench: Node3D
var _look_again := 1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	middle = world.village(world.PLAYGROUND_AT)
	_rng.seed = 412
	_solid = StaticBody3D.new()
	_solid.collision_layer = GLASS
	_solid.collision_mask = 0
	add_child(_solid)
	var ground := Ground.new()
	ground.world = world
	ground.middle = middle
	ground.transform = frame(Vector2.ZERO, Vector2(0.0, -5.0))
	add_child(ground)
	tower = Tower.new()
	tower.world = world
	world.stand(tower, at(Plan.ROCKET), at(Plan.ROCKET + Vector2(6.0, 0.0)))
	helm = Helm.new()
	helm.tower = tower
	helm.world = world
	helm.transform = Transform3D(Basis.looking_at(tower.way(40.0), Vector3.UP), tower.round_at(40.0, 1.10, Tower.FLOOR))
	tower.add_child(helm)
	balloon = Balloon.new()
	balloon.world = world
	balloon.position = Timber.spot("playground_rocket", "star")
	tower.add_child(balloon)
	world.horizon.watch(balloon, at(Plan.ROCKET), 2.0, 14.0, true)
	helm.balloon = balloon
	swing = BigSwing.new()
	_place(swing, Plan.SWING, Plan.SWING + Vector2(0.0, 5.0), 2.5, 2.8)
	trampoline = Trampoline.new()
	_place(trampoline, Plan.TRAMPOLINE, Plan.ROCKET, 1.9, 1.0)
	tyre = Swinger.new()
	tyre.model = "playground_tyre"
	tyre.beam = 2.42
	tyre.drop = 2.0
	tyre.sits = 0.03
	tyre.grip = Vector3(0.150, 1.60, 0.087)
	_place(tyre, Plan.TYRE, Plan.TYRE + Vector2(-2.7, 4.5))  # (she flies off it between the swing and the riders)
	sandpit = Sandpit.new()
	_place(sandpit, Plan.SANDPIT, Plan.SANDPIT + Vector2(-0.3, -5.0), 2.1, 1.0)
	for k in 3:
		var rider := Rider.new()
		rider.kind = ["snail", "rocket", "cat"][k]
		riders.append(rider)
		_place(rider, Plan.RIDERS[k], Plan.RIDERS[k] + [Vector2(1.5, 5.0), Vector2(3.0, 5.0), Vector2(3.5, 4.0)][k], 0.6, 1.2)
	seesaw = Seesaw.new()
	_place(seesaw, Plan.SEESAW, Plan.SEESAW + Vector2(3.0, -3.0), 1.5, 1.2)
	merry = Merry.new()
	_place(merry, Plan.MERRY, Plan.MERRY + Vector2(3.0, 3.0), 1.5, 1.4)
	dome = Dome.new()
	_place(dome, Plan.DOME, Vector2.ZERO, 1.8, 2.8)
	playhouse = Playhouse.new()
	_place(playhouse, Plan.PLAYHOUSE, Plan.PLAYHOUSE + Vector2(5.0, -2.0), 1.3, 2.0)
	drinking = Drinking.new()
	_place(drinking, Plan.DRINKING, Plan.COURT, 0.7, 1.2)
	# The wild grass stays off the bark, the paths and the chalk drawings (wild.gd).
	for ring: Array in Plan.bare_rings():
		world.mown.append([at(ring[0]), ring[1]])
	bell = Bell.new()
	bell.world = world
	bell.balloon = balloon
	bell.transform = frame(Plan.ARCH, Plan.ARCH + Vector2(5.0, -0.45)) * BELL
	add_child(bell)
	stumps = Stumps.new()
	stumps.world = world
	var tops: Array[Vector3] = []
	for k in Plan.STUMPS.size():
		tops.append(global_transform * (frame(Plan.STUMPS[k], Vector2.ZERO) * Vector3(0.0, Stumps.HIGH[k], 0.0)))
	stumps.set_places(tops)
	add_child(stumps)
	var yard := Yard.new()
	yard.ready_made = Ground.baked(Ground.YARD)
	_put_together(yard)
	add_child(yard.finish())
	_cast(Ground.baked(Ground.SHADE))
	_furnish()
	_bring_cats()
	_plant()


## One simple shape throws the shadow of all that stands still, the rocket and its slide too: nobody sees in a shadow
## that it has a sixth of their triangles, and the sun draws them several times in every picture.
func _cast(shade: ArrayMesh) -> void:
	if shade == null:
		return
	var it := MeshInstance3D.new()
	it.name = "PlaygroundShadow"
	it.mesh = shade
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(it)
	for one: MeshInstance3D in [get_node("PlaygroundYard"), tower.hull, tower.chute]:
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A place in the playground, in metres from its middle (x east, y south).
func at(spot: Vector2) -> Vector3:
	return world.around(world.PLAYGROUND_AT, spot)


## The frame of something that stands at `spot` with its front (-Z) toward `toward`, in the world.
func frame(spot: Vector2, toward: Vector2) -> Transform3D:
	var dir := at(spot)
	return Transform3D(world.planet.upright_basis(dir, at(toward)), world.planet.ground_point(dir))


## Stands a toy at `spot` with its front toward the place `toward`.
## (`wide`: animals and hidden things keep so far from its middle; `high`: from how far it can be seen over
## the horizon.)
func _place(toy: Node3D, spot: Vector2, toward: Vector2, wide := 0.0, high := 2.0) -> void:
	toy.set("world", world)
	world.stand(toy, at(spot), at(toward))
	if wide > 0.0:
		toy.add_to_group("keep_clear")
		toy.set_meta("radius", wide)
		world.note_thing(at(spot), wide)
		world.horizon.watch(toy, at(spot), wide, high)


## Something she bumps into, at a place in the world.
func block(shape: Shape3D, where: Transform3D) -> void:
	var it := CollisionShape3D.new()
	it.shape = shape
	it.transform = where
	_solid.add_child(it)


# ------------------------------------------------------------ the fence, the arch, the edges

func _fence(yard: Yard) -> void:
	var gate := frame(Plan.ARCH, Plan.ARCH + Vector2(5.0, -0.45))
	yard.put("playground_arch", gate)
	yard.put("playground_bell_arm", gate * BELL)
	# The words bend along the board: outside the name, inside "bye-bye".
	_write(yard, gate)
	var post := CylinderShape3D.new()
	post.radius = 0.16
	post.height = 2.6
	for x: float in [-1.44, 1.44]:
		block(post, gate * Transform3D(Basis.IDENTITY, Vector3(x, 1.2, 0.0)))
	var kinds := ["playground_fence_a", "playground_fence_b", "playground_fence_c"]
	var board := BoxShape3D.new()
	board.size = Vector3(PANEL, 1.0, 0.15)
	var step := PANEL / FENCE_OUT
	var number := 0
	for run: Array in [[-17.6, 4, -1.0], [-0.2, 6, 1.0], [56.5, 4, 1.0]]:
		for k in int(run[1]):
			var a := deg_to_rad(run[0]) + (k + 0.5) * step * float(run[2])
			var here := Vector2.from_angle(a) * FENCE_OUT
			var place := frame(here, here * 1.4)
			yard.put(kinds[number % 3], place)
			block(board, place * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.03)))
			number += 1


## The letters on the arch: outside the name of the place, inside "bye-bye". (Slow: see Ground.BAKED.)
func _write(yard: Yard, gate: Transform3D) -> void:
	for side: float in [-1.0, 1.0]:
		var face := Basis(Vector3.UP, PI if side < 0.0 else 0.0)
		yard.words("LEIKKIPUISTO" if side < 0.0 else "HEI HEI!", 0.255, "lemon", func(x: float) -> Transform3D:
			var a := x / 1.40 * PI * 0.5
			var high := 2.262 + 0.212 * cos(a)
			var lean := atan(-0.212 * sin(a) * PI * 0.5 / 1.40)
			return gate * Transform3D(face, Vector3.ZERO) * Transform3D(Basis(Vector3.BACK, lean), Vector3(x, high, 0.058)), 0.035)


## Makes the two files anew (ground.gd, BAKED and YARD).
func bake() -> void:
	var ground := Ground.new()
	ground.world = world
	ground.middle = middle
	add_child(ground)
	ground.transform = frame(Vector2.ZERO, Vector2(0.0, -5.0))
	var skin: ArrayMesh = ground.make()
	skin.set_meta("mark", Ground.mark())
	skin.set_meta("edging", edging())
	ResourceSaver.save(skin, Ground.BAKED, ResourceSaver.FLAG_COMPRESS)
	ground.queue_free()
	var yard := Yard.new()
	var solid := _solid
	_solid = StaticBody3D.new()
	_put_together(yard)
	_solid.free()
	_solid = solid
	var whole := yard.melted(true)
	whole.set_meta("mark", Ground.mark())
	whole.set_meta("print", Ground.fingerprint())
	ResourceSaver.save(whole, Ground.YARD, ResourceSaver.FLAG_COMPRESS)
	var shade := Yard.shadow_of([[whole, Transform3D.IDENTITY, 0.16], [Timber.mesh("playground_rocket"), tower.transform, 0.5], [Timber.mesh("playground_slide"), tower.transform, 0.3]])
	shade.set_meta("mark", Ground.mark())
	ResourceSaver.save(shade, Ground.SHADE, ResourceSaver.FLAG_COMPRESS)
	print("BAKED shadow, ", shade.surface_get_array_index_len(0) / 3, " triangles")
	print("BAKED ", whole.surface_get_array_len(0), " points, ", whole.surface_get_array_index_len(0) / 3, " triangles")


func _put_together(yard: Yard) -> void:
	_fence(yard)
	_edging(yard)
	_small_things(yard)
	_toys(yard)


## Logs and stones along the edge of the bark, with open places between them.
func _edging(yard: Yard) -> void:
	var skin := Ground.baked()
	var laid: Array = skin.get_meta("edging") if skin != null and yard.ready_made != null else edging()
	for bit: Array in laid:
		var on: Vector2 = bit[1]
		var place := frame(on, on + (bit[2] as Vector2))
		yard.put(bit[0], place)
		block(_ridge(bit[3], 0.13, 0.36), place)


## Walks once round the bark and tells what lies where: [model, where, which way it looks, how long]. (Slow: see
## Ground.BAKED.)
func edging() -> Array:
	var laid := []
	_rng.seed = 412
	var here := Vector2(3.0, -11.0)
	for k in 12:
		here -= _slope(here) * Plan.edge(Plan.BARK, here)
	var first := here
	var line := PackedVector2Array([here])
	while line.size() < 1200:
		var out := _slope(here)
		here += Vector2(-out.y, out.x) * 0.1
		here -= _slope(here) * Plan.edge(Plan.BARK, here)
		line.append(here)
		if line.size() > 30 and here.distance_to(first) < 0.1:
			break
	var logs := {"playground_log_a": 7, "playground_log_b": 10, "playground_log_c": 12}
	var i := 0
	var run := 4
	while i < line.size() - 14:
		if run == 0:
			i += _rng.randi_range(9, 24)
			run = _rng.randi_range(3, 7)
			continue
		var stony := run % 4 == 1
		var kind: String = "playground_stones_%s" % ["a", "b"][_rng.randi() % 2] if stony else logs.keys()[_rng.randi() % 3]
		var long: int = 7 if stony else logs[kind]
		var a := line[i]
		var b := line[mini(i + long, line.size() - 1)]
		var on := (a + b) * 0.5
		if minf(minf(Plan.edge(Plan.PATHS, on), Plan.edge(Plan.SAND, on)), on.distance_to(Plan.COURT) - Plan.COURT_WIDE) < 0.55:
			i += 3
			continue
		laid.append([kind, on, _slope(on) * (1.0 if _rng.randf() < 0.5 else -1.0), long * 0.1])
		i += long
		run -= 1
	return laid


## Something low that lies along X, with a slope on either side: she walks over it, with a little step up
## and down, and never gets stuck on it.
func _ridge(long: float, high: float, wide: float) -> ConvexPolygonShape3D:
	var called := "%.2f %.2f" % [long, high]
	if not _ridges.has(called):
		var points := PackedVector3Array()
		for x: float in [-0.5, 0.5]:
			for corner: Vector2 in [Vector2(-wide, -0.06), Vector2(wide, -0.06), Vector2(-0.05, high), Vector2(0.05, high)]:
				points.append(Vector3(x * long, corner.y, corner.x))
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		_ridges[called] = shape
	return _ridges[called]


## The way out from the bark there.
func _slope(p: Vector2) -> Vector2:
	var e := 0.02
	return Vector2(Plan.edge(Plan.BARK, p + Vector2(e, 0.0)) - Plan.edge(Plan.BARK, p - Vector2(e, 0.0)),
			Plan.edge(Plan.BARK, p + Vector2(0.0, e)) - Plan.edge(Plan.BARK, p - Vector2(0.0, e))).normalized()


# ------------------------------------------------------------ small things, benches, trees

func _small_things(yard: Yard) -> void:
	var post := frame(Vector2(8.55, 0.45), Vector2(7.0, -1.6))
	yard.put("playground_mittens", post)
	var round_ := CylinderShape3D.new()
	round_.radius = 0.12
	round_.height = 1.3
	block(round_, post * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, 0.0)))
	# Stumps to hop along, from low to high and down again.
	var top := CylinderShape3D.new()
	top.radius = 0.21
	top.height = 0.6
	for k in Plan.STUMPS.size():
		var kind: int = [0, 1, 2, 1, 0][k]
		var stump := frame(Plan.STUMPS[k], Plan.STUMPS[k] + Vector2.from_angle(k * 1.9))
		yard.put(["playground_stump_a", "playground_stump_b", "playground_stump_c"][kind], stump)
		block(top, stump * Transform3D(Basis.IDENTITY, Vector3(0.0, Stumps.HIGH[k] - 0.3, 0.0)))
	# The arm for the tyre, and a kite that the other tree has caught.
	yard.put("playground_tyre_arm", frame(Plan.TYRE_TREE, Plan.TYRE))
	var tree := frame(Plan.KITE_TREE, Vector2(-3.0, 3.6))
	yard.put("playground_kite", tree * Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, 0.42) * Basis(Vector3.RIGHT, -0.22), Vector3(-0.35, 2.95, -1.32)))
	yard.put("playground_star", tower.transform * Transform3D(Basis.IDENTITY, Timber.spot("playground_rocket", "star")))


## The parts of the toys that stand still.
func _toys(yard: Yard) -> void:
	yard.put("playground_swing", swing.transform)
	yard.put("playground_trampoline", trampoline.transform)
	yard.put("playground_sandpit", sandpit.transform)
	yard.put("playground_bucket", sandpit.transform * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-1.10, 0.05, 1.02)))
	yard.put("playground_sand_toys", sandpit.transform * Transform3D(Basis(Vector3.UP, 2.3), Vector3(-1.30, 0.05, -0.62)))
	# She steps over the posts round the sand; they leave a gap in front.
	const BITS := 18
	for k in range(1, BITS):
		var turn := Basis(Vector3.UP, -k * TAU / BITS)
		block(_ridge(1.96 * TAU / BITS + 0.03, 0.25, 0.40), sandpit.transform * Transform3D(turn, turn * Vector3(0.0, 0.0, -1.95)))
	yard.put("playground_seesaw", seesaw.transform)
	yard.put("playground_playhouse", playhouse.transform)
	yard.put("playground_dome", dome.transform)
	yard.put("playground_dome_mast", dome.transform * Transform3D(Basis.IDENTITY, Timber.spot("playground_dome", "top")))
	var half := ConvexPolygonShape3D.new()
	var round_ := PackedVector3Array()
	for up: float in [-0.04, 0.15, 0.30, 0.45, 0.60, 0.80, 0.97]:
		for k in 12:
			round_.append(Merry.way(k * 30.0) * 1.62 * pow(cos(maxf(up, 0.0) * PI * 0.5), 0.82) + Vector3(0.0, 1.53 * sin(up * PI * 0.5), 0.0))
	half.points = round_
	block(half, dome.transform)
	var house := ConvexPolygonShape3D.new()
	var cone := ConvexPolygonShape3D.new()   # (whoever jumps onto the merry-go-round slides off again)
	var corners := PackedVector3Array([Vector3(0.0, 1.58, -0.80), Vector3(0.0, 1.58, 0.80)])
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			corners.append_array([Vector3(0.80 * x, -0.1, 0.68 * z), Vector3(0.86 * x, 0.96, 0.80 * z)])
	house.points = corners
	corners = PackedVector3Array([Vector3(0.0, 1.55, 0.0)])
	for k in 14:
		corners.append_array([Merry.way(k * 360.0 / 14.0) * 1.16 - Vector3(0.0, 0.1, 0.0), Merry.way(k * 360.0 / 14.0) * 1.12 + Vector3(0.0, 0.2, 0.0)])
	cone.points = corners
	block(house, playhouse.transform)
	var cat := CylinderShape3D.new()
	cat.radius = 0.36
	cat.height = 1.2
	block(cat, drinking.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.22)))
	var bowl := CylinderShape3D.new()
	bowl.radius = 0.30
	bowl.height = 0.70
	block(bowl, drinking.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, -0.10)))
	block(_ridge(0.62, 0.12, 0.30), drinking.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.70)))
	block(cone, merry.transform)
	var across := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	block(_ridge(2.7, 0.80, 0.24), seesaw.transform * across)
	for rider in riders:
		yard.put("playground_rider_foot", rider.transform)
		block(_ridge(0.95, 0.80, 0.24), rider.transform * across)
	var post := CylinderShape3D.new()
	post.radius = 0.1
	post.height = 2.9
	for x: float in [-2.36, 2.36]:
		for side: float in [-1.0, 1.0]:
			block(post, swing.transform * Transform3D(Basis(Vector3.RIGHT, atan(1.06 / 2.46) * -side), Vector3(x, 1.25, 0.54 * side)))


func _furnish() -> void:
	# Little flags from the rocket's nose to the arch, one row to either post: over the head of whoever stands on the
	# platform, and over the camera behind her.
	var gate := global_transform * frame(Plan.ARCH, Plan.ARCH + Vector2(5.0, -0.45))
	for side: float in [-1.0, 1.0]:
		add_child(Props.bunting(tower.to_global(tower.round_at(38.0 * side, 0.82, 7.25)), gate * Vector3(1.44 * side, 2.62, 0.0), 0.55))
	var flag := Cloth.flag("long")
	tower.add_child(flag)
	flag.position = Timber.spot("playground_rocket", "flag_low")
	var set_out := Props.start(world)
	_bench = set_out.put("bench:cat", at(Vector2(8.9, 2.3)), at(Vector2(0.0, 0.4)))
	set_out.put("bench:log", at(Vector2(-1.9, -10.5)), at(Vector2(-1.0, -5.0)))
	set_out.finish()


## The kittens who play here always, and a grown-up who keeps an eye on them.
func _bring_cats() -> void:
	slider = SlidingKitten.new()
	slider.tower = tower
	slider.world = world
	tower.add_child(slider)
	var hole := _stand_in(sandpit, Vector3(-1.22, 0.06, 0.22), Vector3(1.0, 0.0, -0.25))
	Clay.still(hole, "playground_sand_hole").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	digger = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"on": hole, "work": "dig", "greets": true, "pet": true,
			"coat": {"build": "kitten", "fur": [Color("fbf6ea"), Color("d3c6cf")], "belly": [Color("fbf6ea"), Color("d3c6cf")], "patches": [[Color("f0a868"), Color("c57a55")], [Color("7d6a66"), Color("57475a")], [Color("f0a868"), Color("c57a55")]]}})
	# She sits at one end of the bench; there is room beside her.
	var places: Node3D = _bench.get_node("Rest")
	places.taken[0] = true
	granny = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Villa-mummi", "seat": _stand_in(_bench, places.seats[0][0], Vector3.FORWARD), "work": "knit", "also": ["drink", "wash"],
			"tool": {"yarn": Pal.RED, "yarn2": Pal.WHITE}, "every": Vector2(40.0, 90.0),
			"coat": {"build": "fluffy", "fur": [Color("c3b8c4"), Color("8d8099")], "belly": [Color("fffaf0"), Color("d8cbc6")], "socks": [Color("fffaf0"), Color("d8cbc6")], "sock_height": 0.4, "blaze": 0.5, "sleepy": 0.35, "gear": "glasses,scarf_red"},
			"lines": ["Istu viereen! Tästä näkee kaikki pennut.", "Neulon lapasia. Aina joku hukkaa yhden!", "Minäkin laskin raketista mahallani, kun olin pentu.",
					"Kivikissa nukkuu toinen silmä auki. Älä vain paina sen tassua!", "Hiekasta syntyy linna, kissa tai lohikäärme. Pennut toivovat aina lohikäärmettä."]})
	bell.friends = [granny, digger, swing.kitten, seesaw.kitten, playhouse.kitten, slider.cat, merry.kitten.cat]


## Now and then granny looks up from her knitting to see how it goes on the toys.
func _process(delta: float) -> void:
	_look_again -= delta
	if _look_again > 0.0 or granny == null:
		return
	_look_again = randf_range(1.5, 3.0)
	var her: Vector3 = world.player.global_position
	if world.player.riding and her.distance_squared_to(granny.global_position) < 400.0 and her.distance_squared_to(granny.global_position) > 3.0:
		granny.look_at_place(her + her.normalized() * 0.6, randf_range(1.6, 2.6))
		_look_again += 5.0


## A place on something that is not the ground: [seen from it, where it is, which way it looks].
func _stand_in(what: Node3D, where: Vector3, way: Vector3) -> Node3D:
	var place := Node3D.new()
	what.add_child(place)
	place.transform = Transform3D(Basis.looking_at(way, Vector3.UP), where)
	return place


func _plant() -> void:
	var plants: Planting = world.add_part(Planting.new(), "PlaygroundPlants")
	Nature.put(plants, "linden", at(Plan.TYRE_TREE), _rng, {"size": 0.95})
	Nature.put(plants, "linden", at(Plan.KITE_TREE), _rng, {"size": 1.05})
	for spot: Vector2 in [Vector2(-10.9, -3.4), Vector2(-11.0, 1.4), Vector2(-10.4, 4.2), Vector2(-4.2, -10.6), Vector2(3.9, -10.9), Vector2(-2.6, 10.6)]:
		Nature.put(plants, ["bush", "rose_bush", "currant"][_rng.randi() % 3], at(spot), _rng)
	for spot: Vector2 in [Vector2(9.2, -4.6), Vector2(2.9, 0.45), Vector2(8.9, 5.6), Vector2(-7.6, 9.6), Vector2(-10.6, -7.4), Vector2(1.3, -4.2)]:
		Nature.drift(world, plants, at(spot), 1.1, {"daisy": 3, "clover": 2, "buttercup": 2, "tulip": 1}, _rng)
