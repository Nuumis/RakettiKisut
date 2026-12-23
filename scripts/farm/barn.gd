extends "res://scripts/open_house.gd"
## The red barn of the farm: the big shape one sees from far away. Its doors stand open to the yard; inside there is hay,
## and steep steps go up to the loft. From the loft she can jump out through the hatch into the haystack before the
## barn, or over the edge into the hay on the floor. On its north side a shed where Mansikki is milked, on its south
## side a stable with two stalls for the ponies, open to their paddock.
##
## Its front (-Z) is toward the yard. Left (-X) is the milking shed, right (+X) the stable.

const Wares := preload("res://scripts/wares.gd")

const WIDE := 6.4
const DEEP := 6.6
const LOW := 0.16
## The floor of the loft, and how far back it reaches.
const LOFT := 2.72
const LOFT_END := -0.35
## Where the hatch is (along the front), and the middle of the haystack under it.
const HATCH := 1.25
const STACK := Vector3(1.55, 0.0, -5.0)
## The sheds at both sides: how far out they reach, and how long they are.
const SHED := 2.7
const SHED_LONG := 5.6

const ROOF := [Color("7f6b5b"), Color("564640")]
const HAY := [Color("eccb6b"), Color("bd9440")]
const HAY_LIGHT := [Color("f5dd8a"), Color("cda553")]
const WHITE := Building.CORNER


func _build() -> void:
	b = Building.new(11)
	b.room(WIDE, DEEP, LOW, 3.05)
	b.hole("front", -1.25, LOW, 2.2, 2.2, 0.45)
	var hatch := b.hole("front", HATCH, LOFT, 1.2, 1.5, 0.5)
	var eye := b.hole("front", 0.0, 4.95, 0.7, 0.7, 1.0, 1.0)
	var panes := [b.hole("back", -1.6, 1.1, 0.9, 0.8), b.hole("back", 1.6, 1.1, 0.9, 0.8), b.hole("back", 0.0, 3.5, 0.9, 0.9, 1.0)]
	b.gable_roof(6.75, ROOF, {"ears": "cross", "tile": "square", "bell": 0.10, "over": 0.42, "ends": 0.55, "sag": 0.16})
	b.foot()
	b.walls("boards", Building.OCHRE)
	_front(hatch, eye)
	for it: Dictionary in panes:
		b.window(it, [], WHITE, {"through": true, "down": 1, "across": 1})
	_sheds()
	_inside()
	b.solid_walls(0.24, 1.6, ["back", "left", "right"])
	_open_hatch()
	plot = Rect2(-WIDE * 0.5 - SHED, -DEEP * 0.5 - 2.9, WIDE + SHED * 2.0, DEEP + 3.2)
	room = AABB(Vector3(-WIDE * 0.5 + 0.2, 0.0, -DEEP * 0.5 + 0.1), Vector3(WIDE - 0.4, 6.6, DEEP - 0.2))
	room_camera = 4.2
	porches = [AABB(Vector3(-WIDE * 0.5 - SHED, 0.0, -SHED_LONG * 0.5), Vector3(SHED, 2.8, SHED_LONG)),
			AABB(Vector3(WIDE * 0.5, 0.0, -SHED_LONG * 0.5), Vector3(SHED, 2.8, SHED_LONG))]
	lamps = [[Vector3(-0.8, 2.3, 0.9), 3.4]]
	cut_room({"left": ["porch"], "right": ["porch"]})
	cut_roof()


## What is on the gable: the open doors, the hatch with its beam and rope, the round window, a paw, the weather cat.
func _front(hatch: Dictionary, eye: Dictionary) -> void:
	b.part("front")
	var at := b.on("front")
	var way: Dictionary = b.holes["front"][0]
	b.casing(at, way, 0.17, 0.10, WHITE, false)
	var red := [Color("a5402f"), Color("7a2b2b")]
	for s: float in [-1.0, 1.0]:
		var hinge := Building.shift(at, float(way["x"]) - s * 1.18, LOW + 0.03, 0.07, Vector3(0.0, -s * 168.0, 0.0))
		b.door_leaf(hinge, s * 1.1, 2.12, red, 0.45, 2.2, "", Building.IRON)
		# The white cross every barn door has: on the side one sees now.
		var back := hinge * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.075))
		var x0 := s * 0.09
		var x1 := s * 1.02
		for line: Array in [[Vector3(x0, 0.12, 0), Vector3(x1, 0.12, 0)], [Vector3(x0, 1.0, 0), Vector3(x1, 1.0, 0)], [Vector3(x0, 0.16, 0), Vector3(x1, 0.96, 0)], [Vector3(x0, 1.05, 0), Vector3(x1, 1.62, 0)]]:
			b.out.add(Painted.bar([line[0], line[1]], 0.035, 0.11, Vector3.BACK, 0.01), back, WHITE, 0.5)
	b.steps(b.on("front", float(way["x"])), LOW, 2.5, Building.STONE_WARM)
	# The hatch: its own two shutters stand open, over it a beam with a wheel and a rope.
	b.casing(at, hatch, 0.13, 0.08, WHITE)
	for s: float in [-1.0, 1.0]:
		var leaf := Building.shift(at, float(hatch["x"]) - s * 0.66, LOFT + 0.02, 0.06, Vector3(0.0, -s * 160.0, 0.0))
		b.door_leaf(leaf, s * 0.6, 1.42, red, 0.5, 1.2, "", Building.IRON)
	var over := LOFT + 1.95
	b.beam(at, Vector3(HATCH, over, 0.3), Vector3(HATCH, over, -1.25), 0.15, 0.18, Building.TIMBER, 0.0)
	b.brace(at, Vector3(HATCH, over - 0.62, -0.04), Vector3(HATCH, over - 0.06, -0.62), 0.06, 0.09, 0.08)
	b.out.add(Painted.drum(0.12, 0.12, 0.05, 12, 0.012), at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(HATCH + 0.025, over - 0.17, -1.08)), Building.TIMBER_PALE)
	b.out.add(Painted.bar([Vector3(HATCH, over - 0.06, -1.2), Vector3(HATCH + 0.01, over - 0.9, -1.21), Vector3(HATCH - 0.02, over - 1.25, -1.2)], 0.028, 0.028, Vector3.BACK, 0.006), at, HAY)
	b.out.add(Painted.tube([Vector3(HATCH - 0.02, over - 1.22, -1.2), Vector3(HATCH - 0.02, over - 1.42, -1.2), Vector3(HATCH + 0.06, over - 1.5, -1.2), Vector3(HATCH + 0.12, over - 1.4, -1.2)], 0.018, 5, 3), at, Building.IRON)
	# Hay hangs out over its sill.
	for i in 9:
		var x := HATCH + lerpf(-0.5, 0.5, i / 8.0)
		var long := b.rng.randf_range(0.14, 0.34)
		b.out.add(Painted.bar([Vector3(x, LOFT + 0.08, 0.12), Vector3(x + b.rng.randf_range(-0.05, 0.05), LOFT + 0.07, -0.12), Vector3(x + b.rng.randf_range(-0.1, 0.1), LOFT - long, -0.17)], [0.05, 0.05, 0.012], 0.02, Vector3.BACK, 0.004), at, HAY if i % 2 else HAY_LIGHT)
	b.window(eye, [], WHITE, {"down": 1, "across": 1, "frame": 0.12})
	b.part("front")
	b.hanging_sign(b.on("front", -2.75, 2.75), "paw", 0.62)
	b.lamp(b.on("front", 0.14, 2.35), 0.4, 1.1)
	b.weather_cat(b.place(0.0, 6.72, -DEEP * 0.5 + 0.6), 1.25)
	b.creeper(b.on("front"), [Vector2(3.02, 0.0), Vector2(2.95, 1.2), Vector2(3.0, 2.3), Vector2(2.72, 3.1)], 0.34, 26)


## The two open sheds that lean on the barn.
func _sheds() -> void:
	for side: String in ["left", "right"]:
		b.part("porch")
		b.lean_to(side, 0.0, 2.75, SHED_LONG + 0.5, SHED + 0.35, 0.78, ROOF, {"tile": "square"})
		var at := b.on(side)
		var h := SHED_LONG * 0.5
		var tops := []
		for i in 3:
			var x := lerpf(-h, h, i / 2.0)
			var down := Building.ground(WIDE * 0.5 + SHED, x)
			var foot_at := at * Vector3(x, down - 0.1, -SHED)
			b.post_on(at, Vector3(x, down - 0.12, -SHED), 2.12 - down, 0.16, WHITE)
			b.solid_post(Transform3D(Basis.IDENTITY, foot_at), 0.12, 2.0, "wall")
			tops.append(Vector3(x, 2.0, -SHED))
			for s: float in [-1.0, 1.0]:
				if absf(x + s * 0.5) < h:
					b.brace(at, Vector3(x + s * 0.03, 1.5, -SHED), Vector3(x + s * 0.5, 1.96, -SHED), 0.07, 0.08, 0.08, WHITE)
		b.beam(at, tops[0] - Vector3(0.18, 0, 0), tops[2] + Vector3(0.18, 0, 0), 0.14, 0.15, WHITE, 0.012)
		# A floor of beaten earth and straw, and rails at the sides.
		for i in 26:
			var a := b.rng.randf() * TAU
			var x := b.rng.randf_range(-h + 0.2, h - 0.2)
			var z := b.rng.randf_range(-SHED + 0.1, -0.25)
			var y := Building.ground(WIDE * 0.5 - z, x) + 0.02
			b.out.add(Painted.bar([Vector3(-0.12, 0.0, 0.0), Vector3(0.0, 0.018, 0.02), Vector3(0.12, 0.0, 0.0)], 0.035, 0.02, Vector3.UP, 0.004), at * Transform3D(Basis(Vector3.UP, a), Vector3(x, y, z)), HAY if i % 2 else HAY_LIGHT)
	# The stable: a wall of boards between two stalls, and one at each end; hay racks on the barn's wall.
	var s_at := b.on("right")
	var half := SHED_LONG * 0.5
	for x: float in [-half, 0.0, half]:
		b.part("porch")
		for k in 4:
			var y := 0.3 + k * 0.24
			b.out.add(Painted.bar([Vector3(x, y, -0.05), Vector3(x, y - 0.01, -SHED * 0.5), Vector3(x, y - 0.03, -SHED + (0.02 if absf(x) > 0.1 else 0.5))], 0.05, 0.19, Vector3.UP, 0.012), s_at, Building.TIMBER_PALE if k % 2 else Building.LOG, 0.5)
		b.solid(s_at, Vector3(0.12, 1.1, SHED - 0.3), Vector3(x, 0.6, -SHED * 0.5 + 0.1), "wall")
	b.post_on(s_at, Vector3(0.0, 0.0, -SHED + 0.5), 1.35, 0.13, Building.TIMBER)
	for x: float in [-half * 0.5, half * 0.5]:
		_rack(s_at, x)
		b.part("porch")
		b.out.add(Painted.block(Vector3(0.62, 0.2, 0.04), 0.012), Building.shift(s_at, x, 1.98, 0.11), WHITE)
	# The milking shed: a rack and a trough at its yard end, where Mansikki's head is; milk cans on a shelf.
	var m_at := b.on("left")
	b.part("porch")
	for i in 3:
		Wares.milk_can(b.out, m_at * Transform3D(Basis.IDENTITY, Vector3(-half + 0.55 + i * 0.42, Building.ground(3.6, 2.2) + 0.02, -0.34 - 0.06 * (i % 2))), 0.16, 0.5 + 0.05 * (i % 2))
	b.solid(m_at, Vector3(1.4, 0.6, 0.45), Vector3(-half + 0.97, 0.3, -0.36), "thing")
	for k in 3:
		b.out.add(Painted.bar([Vector3(-half + 0.02, 0.34 + k * 0.27, -0.1), Vector3(-half + 0.02, 0.33 + k * 0.27, -SHED + 0.05)], 0.05, 0.15, Vector3.UP, 0.012), m_at, WHITE, 0.4)
	b.solid(m_at, Vector3(0.12, 1.0, SHED), Vector3(-half, 0.5, -SHED * 0.5), "wall")


## A hay rack on a wall: slanting bars with hay behind them.
func _rack(at: Transform3D, x: float) -> void:
	b.part("porch")
	for y: float in [0.86, 1.36]:
		b.out.add(Painted.bar([Vector3(x - 0.52, y, -0.12 - (y - 0.86) * 0.5), Vector3(x + 0.52, y, -0.12 - (y - 0.86) * 0.5)], 0.06, 0.06, Vector3.UP, 0.01), at, Building.TIMBER)
	for i in 6:
		var u := x + lerpf(-0.46, 0.46, i / 5.0)
		b.out.add(Painted.bar([Vector3(u, 0.86, -0.13), Vector3(u, 1.36, -0.38)], 0.035, 0.035, Vector3.RIGHT, 0.006), at, Building.TIMBER_PALE)
	Wares.hay(b.out, at * Transform3D(Basis.IDENTITY, Vector3(x, 0.95, -0.13)), Vector2(0.46, 0.13), 0.52, HAY, b.rng)


# ------------------------------------------------------------ inside

func _inside() -> void:
	var w := WIDE * 0.5
	var d := DEEP * 0.5
	for side: String in ["front", "back", "left", "right"]:
		b.inside(side, Building.TIMBER_PALE, 3.0, Building.TIMBER_PALE)
	b.inside_roof(Building.TIMBER_PALE, Building.TIMBER, 5)
	b.part("middle")
	b.deck(-w + 0.18, w - 0.18, -d + 0.02, d - 0.18, LOW, Building.TIMBER_PALE, 0.42)
	# The loft: a floor of boards on beams, with a rail along its edge.
	b.part("up")
	b.deck(-w + 0.2, w - 0.2, -d + 0.2, LOFT_END, LOFT, Building.LOG, 0.34)
	for x: float in [-w + 0.35, -1.0, 1.0, w - 0.35]:
		b.beam(b.frame, Vector3(x, LOFT - 0.14, -d + 0.2), Vector3(x, LOFT - 0.14, LOFT_END - 0.02), 0.13, 0.16, Building.TIMBER, 0.02, b.inner)
	b.beam(b.frame, Vector3(-w + 0.2, LOFT - 0.13, LOFT_END - 0.04), Vector3(w - 0.2, LOFT - 0.13, LOFT_END - 0.04), 0.17, 0.2, Building.TIMBER, 0.03, b.inner)
	b.solid(b.frame, Vector3(WIDE - 0.4, 0.16, LOFT_END + d - 0.2), Vector3(0.0, LOFT - 0.08, (LOFT_END - d + 0.2) * 0.5), "floor")
	b.part("middle")
	for x: float in [-1.0]:
		b.post(Vector3(x, LOW, LOFT_END - 0.05), LOFT - LOW - 0.2, 0.17, Building.TIMBER, true, b.inner)
		b.solid_post(Transform3D(Basis.IDENTITY, Vector3(x, LOW, LOFT_END - 0.05)), 0.12, 2.2, "thing")
	# The rail: open in the middle, over the hay, and at the steps.
	b.part("up")
	b.railing(b.frame, Vector3(-w + 0.3, LOFT, LOFT_END - 0.06), Vector3(-1.55, LOFT, LOFT_END - 0.06), 0.55, Building.TIMBER_PALE, b.inner)
	b.railing(b.frame, Vector3(0.75, LOFT, LOFT_END - 0.06), Vector3(1.95, LOFT, LOFT_END - 0.06), 0.55, Building.TIMBER_PALE, b.inner)
	b.solid(b.frame, Vector3(w - 1.75, 0.7, 0.08), Vector3((-w + 0.2 - 1.55) * 0.5, LOFT + 0.35, LOFT_END - 0.06), "thing")
	b.solid(b.frame, Vector3(1.2, 0.7, 0.08), Vector3(1.35, LOFT + 0.35, LOFT_END - 0.06), "thing")
	# Bales and loose hay up there, a lantern, somebody's book and cushion.
	for it: Array in [[-2.35, -2.5, 8.0, 0.0], [-2.4, -1.75, -6.0, 0.0], [-2.38, -2.15, 3.0, 0.42], [-1.45, -2.65, 84.0, 0.0]]:
		_bale(Transform3D(Basis(Vector3.UP, deg_to_rad(it[2])), Vector3(it[0], LOFT + it[3], it[1])), "up")
	Wares.hay(b.inner, Transform3D(Basis.IDENTITY, Vector3(-0.2, LOFT, -2.55)), Vector2(0.85, 0.6), 0.5, HAY, b.rng)
	Wares.hay(b.inner, Transform3D(Basis.IDENTITY, Vector3(HATCH, LOFT, -2.95)), Vector2(0.55, 0.28), 0.12, HAY_LIGHT, b.rng)
	Wares.books(b.inner, Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.35, LOFT + 0.02, -1.4)), 2, 0.2, b.rng)
	# Steep steps along the south wall.
	_steps_up()
	# Below: the big heap of hay under the edge of the loft, stacked bales, a cart wheel, tools, sacks.
	b.part("middle")
	for it: Array in [[-2.55, 2.5, 90.0, 0.0], [-2.55, 1.6, 90.0, 0.0], [-2.5, 2.05, 87.0, 0.42], [-1.75, 2.75, 2.0, 0.0]]:
		_bale(Transform3D(Basis(Vector3.UP, deg_to_rad(it[2])), Vector3(it[0], LOW + it[3], it[1])), "middle")
	b.solid(b.frame, Vector3(0.62, 0.8, 1.9), Vector3(-2.55, 0.5, 2.05), "thing")
	b.solid(b.frame, Vector3(0.95, 0.42, 0.56), Vector3(-1.75, 0.36, 2.75), "thing")
	Wares.wheel(b.inner, Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, 0.16), Vector3(-w + 0.46, LOW + 0.5, -0.6)), 0.5, Pal.RED, 10)
	for i in 3:
		Wares.sack(b.inner, Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(-w + 0.55 + i * 0.5, LOW, -2.75 + (i % 2) * 0.16)), 0.24, 0.5, Wares.JUTE, [], 0.03, b.rng)
	b.solid(b.frame, Vector3(1.5, 0.6, 0.6), Vector3(-w + 1.0, LOW + 0.3, -2.7), "thing")
	Wares.broom(b.inner, Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0.75, LOW, d - 0.42)))
	Wares.milk_can(b.inner, Transform3D(Basis.IDENTITY, Vector3(1.6, LOW, d - 0.5)), 0.17, 0.52)
	b.lantern(Vector3(-0.8, 2.6, 0.5), 1.2, Building.IRON, b.inner)


func _bale(at: Transform3D, side: String) -> void:
	b.part(side)
	b.inner.add(Painted.block(Vector3(0.88, 0.40, 0.54), 0.07), at * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), HAY if b.rng.randf() < 0.5 else HAY_LIGHT, 0.8)
	for x: float in [-0.24, 0.24]:
		b.inner.add(Painted.block(Vector3(0.03, 0.425, 0.565), 0.012), at * Transform3D(Basis.IDENTITY, Vector3(x, 0.2, 0)), Building.TIMBER)
	for i in 7:
		var a := b.rng.randf_range(-0.42, 0.42)
		b.inner.add(Painted.bar([Vector3(a, 0.39, b.rng.randf_range(-0.2, 0.2)), Vector3(a + 0.1, 0.44, b.rng.randf_range(-0.3, 0.3))], [0.03, 0.008], 0.015, Vector3.UP, 0.003), at, HAY_LIGHT)


func _steps_up() -> void:
	b.part("middle")
	var foot := Vector3(2.52, LOW, 2.75)
	var head := Vector3(2.52, LOFT, LOFT_END - 0.05)
	for s: float in [-1.0, 1.0]:
		b.beam(b.frame, foot + Vector3(s * 0.46, 0.02, 0.1), head + Vector3(s * 0.46, 0.02, 0.0), 0.07, 0.22, Building.TIMBER, 0.0, b.inner)
	var many := 11
	for i in many:
		var at := foot.lerp(head, (i + 0.6) / float(many))
		b.inner.add(Painted.block(Vector3(0.9, 0.05, 0.27), 0.014), Transform3D(Basis(Vector3.UP, b.rng.randf_range(-0.02, 0.02)), at), Building.LOG if i % 2 else Building.TIMBER_PALE, 0.6)
	b.beam(b.frame, foot + Vector3(-0.46, 0.75, 0.0), head + Vector3(-0.46, 0.72, 0.15), 0.06, 0.06, Building.TIMBER_PALE, 0.0, b.inner)
	for k: float in [0.02, 0.5, 0.97]:
		var at := foot.lerp(head, k)
		b.beam(b.frame, at + Vector3(-0.46, 0.0, 0.0), at + Vector3(-0.46, 0.76, 0.0), 0.06, 0.06, Building.TIMBER_PALE, 0.0, b.inner)
	var way := head - foot
	var tip := atan2(way.y, -way.z)
	b.solid(Transform3D(Basis(Vector3.RIGHT, tip), (foot + head) * 0.5), Vector3(0.95, 0.12, way.length() + 0.3), Vector3(0.0, -0.05, 0.0), "floor")


## The front wall, with two ways through it: the doors, and the hatch above.
func _open_hatch() -> void:
	var at := b.on("front")
	var w := WIDE * 0.5
	var way: Dictionary = b.holes["front"][0]
	var a: float = float(way["x"]) - 1.1
	var c: float = float(way["x"]) + 1.1
	var l := HATCH - 0.6
	var r := HATCH + 0.6
	for it: Array in [[-w, a, 0.0, 3.0], [a, c, LOW + 2.2, 3.0], [c, w, 0.0, LOFT - 0.02], [r, w, 2.6, 4.6], [c, l, 2.6, 6.2], [-w, c, 2.9, 4.2], [-1.7, c, 4.1, 5.6], [l, r, LOFT + 1.6, 5.8]]:
		b.solid(at, Vector3(it[1] - it[0], it[3] - it[2], 0.24), Vector3((it[0] + it[1]) * 0.5, (it[2] + it[3]) * 0.5, 0.12), "wall")


## What she and the animals do here is put into it by farm.gd; this gives the places, in the barn's own metres.
func stall(which: int) -> Vector3:
	var x := WIDE * 0.5 + 1.5
	var z := SHED_LONG * 0.25 * (-1.0 if which == 0 else 1.0)
	return Vector3(x, Building.ground(x, z), z)


func milking_place() -> Vector3:
	return Vector3(-WIDE * 0.5 - 1.35, Building.ground(WIDE * 0.5 + 1.35, 0.4), 0.35)


## For the studio.
static func sample() -> Dictionary:
	return {"barn": (load("res://scripts/farm/barn.gd") as GDScript).new()}
