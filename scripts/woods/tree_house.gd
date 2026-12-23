extends Node3D
## The tree house of the spruce forest: a deck round the biggest tree there is, five metres up, with a crooked little house
## on it, a ladder, a basket on a rope, and a hanging bridge to the lookout in the next tree, where the zip line begins
## (zip_line.gd). This node stands at the foot of the big tree with its front (-Z) toward the other one.
##
##     house.settle(world, tree, other tree, where the zip line ends)

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Nature := preload("res://scripts/nature.gd")
const Props := preload("res://scripts/props.gd")
const Garden := preload("res://scripts/garden.gd")
const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Ladder := preload("res://scripts/woods/ladder.gd")
const ZipLine := preload("res://scripts/woods/zip_line.gd")
const HangingBridge := preload("res://scripts/woods/hanging_bridge.gd")
const Basket := preload("res://scripts/woods/basket.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")

const HIGH := 5.05            # the deck above the foot of the tree
const TRUNK := 0.56           # how thick the tree is there
const LOOKOUT := 1.4          # how wide (radius) the other deck is
const LOOKOUT_TRUNK := 0.38
const WOOD := [[Color("b5835a"), Color("83583c")], [Color("a97950"), Color("795036")], [Color("bf8f63"), Color("8c6142")]]
const POLE := [Color("8a6243"), Color("5f4230")]
const ROPE := [Color("dcc391"), Color("ab8a5b")]
const LADDER_WAY := Vector3(0.80, 0.0, -0.60)
const HUT := Vector3(1.22, 0.0, 1.42)

var world
var lookout: Node3D           # the other tree, with its deck
var zip: Node3D


func settle(in_world: Node3D, tree: Vector3, other: Vector3, end: Vector3) -> void:
	world = in_world
	world.stand(self, tree, other)
	lookout = Node3D.new()
	world.stand(lookout, other, end)
	for it: Array in [[self, "woods_giant", TRUNK, tree, 3.4], [lookout, "woods_giant_slim", LOOKOUT_TRUNK, other, 2.6]]:
		(it[0] as Node3D).add_child(Nature.shape(it[1]))
		world.horizon.watch(it[0], it[3], it[4], 13.2)
		world.note_thing(it[3], 1.3)
		it[0].add_to_group("keep_clear")
		it[0].set_meta("radius", 4.5)
	_build_deck()
	_build_hut()
	_build_lookout()
	var toward := to_local(lookout.to_global(Vector3(0.0, HIGH, 0.0)))
	var flat := Vector3(toward.x, 0.0, toward.z).normalized()
	var from := Vector3(0.0, HIGH, 0.0) + flat * (_edge(flat) - 0.06)
	var to := toward - (toward - from).normalized() * (LOOKOUT - 0.06)
	var bridge := HangingBridge.new()
	add_child(bridge)
	bridge.build(world, from, to)
	var ladder := Ladder.new()
	ladder.world = world
	var way := LADDER_WAY.normalized()
	var foot := way * (_edge(way) + 0.55)
	foot.y = to_local(world.planet.ground_point(to_global(foot).normalized())).y
	ladder.low = foot
	ladder.top = way * (_edge(way) + 0.05) + Vector3.UP * (HIGH + 0.02)
	ladder.deck = way * (_edge(way) - 0.62) + Vector3.UP * HIGH
	add_child(ladder)
	zip = ZipLine.new()
	zip.world = world
	zip.high = HIGH
	zip.end = end
	lookout.add_child(zip)
	var basket := Basket.new()
	basket.world = world
	basket.high = HIGH
	basket.out = _edge(Vector3.LEFT) + 0.30
	add_child(basket)
	_company()


## How far the big deck reaches that way (flat, 1 long): further under the little house.
static func _edge(way: Vector3) -> float:
	var hut := HUT.normalized()
	var off := acos(clampf(way.dot(hut), -1.0, 1.0))
	return 2.15 + 0.62 * exp(-pow(off / 0.55, 2.0)) + 0.05 * sin(atan2(way.x, way.z) * 5.0)


## Boards from edge to edge along Z, sawn round, with a hole for the trunk.
static func _boards(paint: Painted, y: float, edge: Callable, hole: float, rng: RandomNumberGenerator) -> void:
	var wide := 0.215
	for k in range(-15, 16):
		var x := (k + 0.5) * wide
		var ends: Array[float] = []
		for side: float in [-1.0, 1.0]:
			var far := -1.0
			for step in 60:  # how far this board goes before the edge
				var z := step * 0.05
				if Vector2(x, z).length() > float(edge.call(Vector3(x, 0.0, side * z).normalized())):
					break
				far = z
			ends.append(far + rng.randf_range(0.0, 0.07))
		if ends[0] < 0.15 or ends[1] < 0.15:
			continue
		var gap := sqrt(maxf(pow(hole + 0.04, 2.0) - pow(maxf(absf(x) - wide * 0.5, 0.0), 2.0), 0.0))
		var spans: Array = [[-ends[0], ends[1]]] if gap <= 0.02 else [[-ends[0], -gap], [gap, ends[1]]]
		for span: Array in spans:
			if span[1] - span[0] < 0.12:
				continue
			var lift := rng.randf_range(-0.006, 0.006)
			paint.add(Painted.bar([Vector3(0.0, 0.0, span[0]), Vector3(0.0, 0.0, span[1])], wide - 0.018, 0.055, Vector3.UP, 0.012), Transform3D(Basis(), Vector3(x, y - 0.028 + lift, 0.0)),
					WOOD[rng.randi() % 3], 0.7)


## Crooked posts round a deck with two rails of branches and a rope wound where they meet. `gaps`: [way, half the angle in radians] each.
static func _rail(paint: Painted, y: float, edge: Callable, gaps: Array, solid: StaticBody3D, rng: RandomNumberGenerator, many := 13) -> void:
	var posts := []
	for k in many:
		var a := TAU * k / many
		posts.append(a)
	for gap: Array in gaps:  # a post on each side of every gap
		var mid := atan2((gap[0] as Vector3).x, (gap[0] as Vector3).z)
		posts = posts.filter(func(a: float) -> bool: return absf(wrapf(a - mid, -PI, PI)) > float(gap[1]) + 0.12)
		posts.append(wrapf(mid - float(gap[1]), 0.0, TAU))
		posts.append(wrapf(mid + float(gap[1]), 0.0, TAU))
	posts.sort()
	var spots: Array[Vector3] = []
	for a: float in posts:
		var way := Vector3(sin(a), 0.0, cos(a))
		var at := way * (float(edge.call(way)) - 0.09) + Vector3.UP * y
		spots.append(at)
		var tall := 0.78 + rng.randf_range(-0.03, 0.05)
		var lean := Vector3(rng.randf_range(-0.03, 0.03), tall, rng.randf_range(-0.03, 0.03))
		paint.add(Painted.tube([Vector3(0.0, -0.20, 0.0), lean * 0.5 + way * 0.015, lean], [0.052, 0.046, 0.040], 7, 2), Transform3D(Basis(), at), POLE, 0.6)
		paint.put(Painted.drum(0.058, 0.056, 0.075, 7), at + lean * 0.86, ROPE)
	for k in spots.size():
		var a: Vector3 = spots[k]
		var b: Vector3 = spots[(k + 1) % spots.size()]
		var mid := (Vector3(a.x, 0.0, a.z) + Vector3(b.x, 0.0, b.z)).normalized()
		var shut := false
		for gap: Array in gaps:
			shut = shut or mid.dot((gap[0] as Vector3).normalized()) > cos(float(gap[1]) * 0.6)
		if shut:
			continue
		var way := (b - a).normalized()
		for bar: Array in [[0.69, 0.034], [0.36, 0.027]]:
			var sag := Vector3(0.0, rng.randf_range(-0.035, 0.03), 0.0)
			paint.add(Painted.tube([a - way * 0.10 + Vector3.UP * (bar[0] + rng.randf_range(-0.02, 0.02)), (a + b) * 0.5 + Vector3.UP * bar[0] + sag, b + way * 0.10 + Vector3.UP * (bar[0] + rng.randf_range(-0.02, 0.02))],
					[bar[1], bar[1] * 0.9, bar[1] * 1.05], 6, 2), Transform3D.IDENTITY, WOOD[rng.randi() % 3], 0.5)
		_wall(solid, a, b, 0.74)


## Something solid between two points, `tall` metres high.
static func _wall(solid: StaticBody3D, a: Vector3, b: Vector3, tall: float, thick := 0.09) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(thick, tall, a.distance_to(b))
	_solid(solid, box, Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5 + Vector3.UP * tall * 0.5))


static func _solid(on: StaticBody3D, shape: Shape3D, at: Transform3D) -> void:
	var part := CollisionShape3D.new()
	part.shape = shape
	part.transform = at
	on.add_child(part)


static func _body(on: Node3D, through := false) -> StaticBody3D:
	var it := StaticBody3D.new()
	it.collision_mask = 0
	if through:
		it.tree_entered.connect(Garden.let_through.bind(it))
	on.add_child(it)
	return it


static func _disc(on: StaticBody3D, y: float, edge: Callable) -> void:
	var points := PackedVector3Array()
	for k in 20:
		var way := Vector3(sin(TAU * k / 20.0), 0.0, cos(TAU * k / 20.0))
		for low: float in [0.0, 0.12]:
			points.append(way * float(edge.call(way)) + Vector3.UP * (y - low))
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	_solid(on, hull, Transform3D.IDENTITY)


## Beams from the trunk, and braces that carry them, with rope wound round the tree where they rest.
static func _carry(paint: Painted, y: float, edge: Callable, trunk: float, many: int, turn: float) -> void:
	for k in many:
		var a := turn + TAU * k / many
		var way := Vector3(sin(a), 0.0, cos(a))
		var far := float(edge.call(way)) - 0.16
		paint.add(Painted.bar([way * trunk * 0.7 + Vector3.UP * (y - 0.12), way * far + Vector3.UP * (y - 0.12)], 0.13, 0.13, Vector3.UP, 0.02), Transform3D.IDENTITY, POLE, 0.7)
		var low := y - 0.35 - far * 0.72
		paint.add(Painted.tube([way * trunk * 0.95 + Vector3.UP * low, way * (far * 0.55) + Vector3.UP * (lerpf(low, y - 0.2, 0.5) - 0.05), way * (far - 0.16) + Vector3.UP * (y - 0.18)], [0.075, 0.068, 0.062], 7, 2),
				Transform3D.IDENTITY, POLE, 0.6)
	for k in 4:
		paint.put(Painted.lathe([Vector2(trunk * 1.10, -0.035), Vector2(trunk * 1.10 + 0.045, 0.0), Vector2(trunk * 1.10, 0.035)], 14), Vector3(0.0, y - 0.35 - 2.0 * 0.72 + 0.075 * k, 0.0), ROPE, Vector3(k * 1.5 - 2.0, k * 40.0, 0.0))


func _build_deck() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var paint := Painted.new()
	_boards(paint, HIGH, _edge, TRUNK, rng)
	_carry(paint, HIGH, _edge, TRUNK, 7, 0.4)
	var rails := _body(self, true)
	_rail(paint, HIGH, _edge, [[Vector3.FORWARD, 0.27], [LADDER_WAY, 0.17], [HUT, 0.62]], rails, rng)
	_ladder(paint)
	var shown := paint.shown()
	add_child(shown)
	var floor_ := _body(self)
	_disc(floor_, HIGH, _edge)
	var post := CylinderShape3D.new()
	post.radius = TRUNK + 0.03
	post.height = 9.0
	_solid(floor_, post, Transform3D(Basis(), Vector3.UP * 4.3))


## Two long poles that go on past the deck to hold on to, and rungs of round wood tied to them.
func _ladder(paint: Painted) -> void:
	var way := LADDER_WAY.normalized()
	var low := way * (_edge(way) + 0.55)
	low.y = to_local(world.planet.ground_point(to_global(low).normalized())).y
	var top := way * (_edge(way) + 0.05) + Vector3.UP * (HIGH + 0.02)
	var up := (top - low).normalized()
	var side := up.cross(way).normalized()
	for s: float in [-1.0, 1.0]:
		paint.add(Painted.tube([low - up * 0.35 + side * s * 0.25, low + up * 1.8 + side * s * (0.225), low + up * 3.6 + side * s * 0.24, top + up * 0.78 + side * s * 0.23], [0.052, 0.046, 0.043, 0.036], 7, 3), Transform3D.IDENTITY, POLE, 0.6)
	var many := floori(low.distance_to(top) / Ladder.RUNG)
	for k in range(1, many + 1):
		var at := low + up * Ladder.RUNG * k
		paint.add(Painted.tube([at - side * 0.31, at + side * 0.31], [0.024, 0.021], 6, 1), Transform3D.IDENTITY, WOOD[k % 3], 0.5)
		for s: float in [-1.0, 1.0]:
			paint.put(Painted.ball(0.052, 6, 4), at + side * s * 0.235, ROPE, Vector3.ZERO, Vector3(1.0, 0.8, 1.0))


## The little house: red boards, a crooked roof with a cat's ears, a round window that looks toward the village.
func _build_hut() -> void:
	var b := Building.new(23)
	var at := Transform3D(Basis(Vector3.UP, deg_to_rad(-9.0)), HUT)
	b.room(1.62, 1.42, HIGH, HIGH + 1.34, at)
	var door := b.hole("front", -0.30, HIGH, 0.66, 1.16, 1.0)
	var village := b.hole("right", -0.02, HIGH + 0.52, 0.50, 0.50, 1.0, 1.0)
	var small := b.hole("front", 0.42, HIGH + 0.62, 0.32, 0.36)
	b.gable_roof(HIGH + 2.42, Pal.LEAF, {"ears": "cat", "over": 0.26, "ends": 0.24, "sag": 0.12})
	b.walls("boards", Building.OCHRE)
	b.door(door, Pal.LEAF, Building.CORNER, {"cut": "heart"})
	b.window(village, [], Building.CORNER)
	b.window(small, [], Building.CORNER)
	b.flower_box(b.on("right", -0.02, HIGH + 0.48, 0.0), 0.62)
	b.stove_pipe(b.place(0.40, HIGH + 1.7, 0.35), 0.95)
	b.lamp(b.on("front", 0.10, HIGH + 1.24, 0.0), 0.26, 0.72)
	add_child(b.finish())
	var walls := _body(self, true)
	var box := BoxShape3D.new()
	box.size = Vector3(1.62, 1.5, 1.42)
	_solid(walls, box, at * Transform3D(Basis(), Vector3.UP * (HIGH + 0.75)))
	Props.shine(self, at * Vector3(0.1, HIGH + 1.1, -1.0), 2.6)


func _build_lookout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var round_ := func(way: Vector3) -> float: return LOOKOUT + 0.03 * sin(atan2(way.x, way.z) * 4.0)
	var paint := Painted.new()
	_boards(paint, HIGH, round_, LOOKOUT_TRUNK, rng)
	_carry(paint, HIGH, round_, LOOKOUT_TRUNK, 6, 0.2)
	var toward := lookout.to_local(to_global(Vector3(0.0, HIGH, 0.0)))
	toward.y = 0.0
	var rails := _body(lookout, true)
	_rail(paint, HIGH, round_, [[toward.normalized(), 0.40], [Vector3.FORWARD, 0.42]], rails, rng, 10)
	# A little flag on a stick, high enough to be seen from the trail.
	var pole := Vector3(sin(2.2), 0.0, cos(2.2)) * (LOOKOUT - 0.1)
	paint.add(Painted.tube([pole + Vector3.UP * HIGH, pole + Vector3.UP * (HIGH + 1.0), pole + Vector3(0.05, HIGH + 1.95, 0.0)], [0.036, 0.03, 0.022], 6, 2), Transform3D.IDENTITY, POLE, 0.5)
	lookout.add_child(paint.shown())
	var cloth := Painted.new()
	cloth.add(Painted.plate([Vector2(0.0, 0.0), Vector2(0.62, 0.17), Vector2(0.0, 0.36)], 0.012), Transform3D(Basis(Vector3.UP, 0.8), pole + Vector3(0.05, HIGH + 1.54, 0.0)), Pal.RED)
	lookout.add_child(cloth.shown(false, 0.05))
	var floor_ := _body(lookout)
	_disc(floor_, HIGH, round_)
	var post := CylinderShape3D.new()
	post.radius = LOOKOUT_TRUNK + 0.03
	post.height = 9.0
	_solid(floor_, post, Transform3D(Basis(), Vector3.UP * 4.3))


## Sammal lives here. Lanterns hang from its roof to the other tree.
func _company() -> void:
	var a := to_global(Vector3(-0.62, HIGH + 1.95, -0.35))
	var b := lookout.to_global(Vector3(0.0, HIGH + 1.75, 0.0)) 
	world.add_child(Props.lights(a, a.lerp(b, 0.95), 0.75))
	var spot := Node3D.new()
	spot.position = Vector3(-0.35, HIGH, 1.42)
	spot.rotation.y = deg_to_rad(80.0)
	add_child(spot)
	BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Sammal", "coat": "Sammal", "on": spot, "work": "knit", "also": ["drink", "wash", "wave"], "moves": true,
			"lines": ["Hei! Minä olen Sammal. Asun täällä ylhäällä oravien kanssa.",
				"Kun tuulee, talo keinuu vähän. Silloin on paras nukkua.",
				"Istu hiljaa karhunpesän lähellä. Joku kurkistaa sieltä.",
				"Köydellä pääsee lammen yli. Pidä vain lujasti kiinni!",
				"Vanha kuusi kaatui puron yli ennen kuin minä synnyin."]})
