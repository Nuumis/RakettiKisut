extends "res://scripts/shop_house.gd"
## Tavarakauppa: the big general store at the end of the square. Beams and cream plaster under a
## steep green roof with the ears of a cat, a veranda full of goods, and a hoist over the door of
## the loft. Inside there is a counter with shelves up to the roof behind it, a fire, and stairs
## to the loft, from where one can climb out on the roof of the veranda and jump into the hay
## on the cart below. (And from the hay one bounces back up.)

const Wares := preload("res://scripts/wares.gd")

const ROOF := [Color("5a9a72"), Color("37705a")]
const ROOF_LOW := [Color("6aa676"), Color("41785c")]
const DOORS := [Color("2f7d62"), Color("1f5a4a")]
const FLOOR := [Color("c08b5a"), Color("8f6240")]
const WALL_IN := [Color("f1e2b4"), Color("cdb482")]
const HAY := [Color("e6c873"), Color("b99447")]

## The middle of the big room is this far behind the place of the shop; how high its floor and the loft are.
const BACK := 0.35
const FLOOR_Y := 0.3
const LOFT_Y := 2.72
const FRONT := BACK - 2.6
## The loft reaches from the front wall this far in.
const LOFT_EDGE := -0.62
## The stairs come up through it at the left wall: from here to there, and this far from the middle.
const STAIRS_TOP := -1.24
const STAIRS_FOOT := 1.18
const STAIRS_SIDE := -2.42
## The veranda's outer edge.
const EDGE := -3.88

## The cart with the hay stands here.
const CART := Vector2(3.1, -5.45)

var dice := RandomNumberGenerator.new()


func _build() -> void:
	dice.seed = 8
	b = Building.new(12)
	b.crook = Vector4(0.007, 0.004, 0.0, 0.003)
	b.room(7.6, 5.2, FLOOR_Y, 3.1, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, BACK)))
	_shell()
	_veranda()
	_hoist()
	_annex()
	_yard()
	_inside()
	_hay_cart()
	_cats()
	keeper_at(Vector3(0.55, 0.88, 1.42))
	spots = [Vector3(0.4, 0.4, -0.05)]
	yard = [CART, CART + Vector2(-1.3, 0.0), Vector2(4.4, 2.0), Vector2(-1.6, 4.4), Vector2(-3.4, 4.4)]
	room = AABB(Vector3(-3.8, 0.0, FRONT), Vector3(7.6, 6.8, 5.2))
	# The veranda and its roof.
	porches = [AABB(Vector3(-3.95, 0.0, EDGE - 0.1), Vector3(7.9, 1.9, FRONT - EDGE + 0.3)), AABB(Vector3(-4.0, 2.0, EDGE - 0.5), Vector3(8.0, 1.8, FRONT - EDGE + 0.7))]
	cut_room({"front": ["porch"]})
	cut_roof()
	# The roof of the veranda, when she is under it and the camera above, or the other way round.
	cuts.append([Vector3(0.0, 0.96, -0.281), 3.12, [Building.PART["porch"]], []])
	door_bell(Vector3(0.0, 2.5, FRONT + 0.2))
	lamps = [[Vector3(0.1, 2.35, 0.35), 3.55]]


# ------------------------------------------------------------ the house from outside

var _door := {}
var _loft := {}


func _shell() -> void:
	_door = b.hole("front", 0.0, FLOOR_Y, 2.1, 2.0, 0.3)
	var shop_1 := b.hole("front", -2.52, 0.95, 1.6, 1.12, 0.22)
	var shop_2 := b.hole("front", 2.52, 0.95, 1.6, 1.12, 0.22)
	_loft = b.hole("front", 0.0, LOFT_Y + 0.02, 1.46, 1.62, 0.7)
	var up_1 := b.hole("front", -2.08, 3.3, 0.62, 0.68)
	var up_2 := b.hole("front", 2.08, 3.3, 0.62, 0.68)
	var eye := b.hole("front", 0.0, 5.3, 0.56, 0.56, 1.0, 1.0)
	var side_1 := b.hole("right", -1.2, 1.0, 1.1, 0.98)
	var side_2 := b.hole("right", 1.2, 1.0, 1.1, 0.98)
	var side_3 := b.hole("left", -1.3, 1.0, 1.1, 0.98)
	var back_1 := b.hole("back", 0.0, 3.5, 0.9, 0.9, 1.0)
	b.gable_roof(7.2, ROOF, {"bell": 0.36, "sag": 0.2, "curl": 0.32, "over": 0.62, "ends": 0.52, "each": 0.42, "rows": 15, "ear_size": 1.45, "lace": true})
	b.foot(Building.STONE, 0.7, 0.09)
	b.walls("timber", Building.PLASTER, [], ["left", "right", "back"])
	b.wall("front", "plain", Building.PLASTER)
	_front_timber()
	for it: Dictionary in [shop_1, shop_2]:
		b.window(it, [], Building.CORNER, {"through": true, "down": 2, "across": 1})
		b.flower_box(b.shift(b.on("front"), it["x"], 0.86), 1.7, DOORS, [0, 1, 0])
	for it: Dictionary in [up_1, up_2]:
		b.window(it, [], Building.CORNER, {"through": true, "flowers": [0, 1, 0]})
	b.window(eye, [], Building.CORNER, {"through": true, "frame": 0.13})
	for it: Dictionary in [side_1, side_2, side_3]:
		b.window(it, DOORS, Building.CORNER, {"through": true, "cut": "paw" if it == side_2 else "heart"})
	b.window(back_1, [], Building.CORNER, {"through": true, "down": 2})
	# The two leaves of the shop door and of the loft stand open against the wall.
	b.part("front")
	var at := b.on("front")
	b.casing(at, _door, 0.17, 0.1, Building.TIMBER, false)
	b.casing(at, _loft, 0.15, 0.09, Building.TIMBER, false)
	for s: float in [-1.0, 1.0]:
		b.door_leaf(b.shift(at, s * 0.74, LOFT_Y + 0.02, 0.05, Vector3(0.0, s * 14.0, 0.0)), s * 0.73, 1.62, DOORS, 0.7, 1.46, "heart", Building.IRON, b.out, Color("cfe9d2"))
	# A dormer on each side of the roof.
	for side: String in ["left", "right"]:
		b.dormer(side, -0.1, 3.75, -0.55, 1.15, 0.62, Building.PLASTER, ROOF, {"arch": 0.6, "deep": 1.5, "ears": "cat", "ear_size": 0.6})
	_chimney()
	b.weather_cat(b.place(0.0, 7.06, 1.7), 1.15)


## The beams of the front, round its doors and windows.
func _front_timber() -> void:
	b.part("front")
	var at := b.on("front")
	var z := -0.04
	for s: float in [-1.0, 1.0]:
		b.beam(at, Vector3(s * 3.86, FLOOR_Y + 0.1, z), Vector3(s * 1.24, FLOOR_Y + 0.1, z), 0.22, 0.13)
		b.beam(at, Vector3(s * 3.7, FLOOR_Y + 0.1, z), Vector3(s * 3.7, 3.08, z), 0.22, 0.13)
		b.beam(at, Vector3(s * 1.36, FLOOR_Y + 0.2, z), Vector3(s * 1.36, 2.7, z), 0.18, 0.12)
		b.beam(at, Vector3(s * 3.6, 0.78, z), Vector3(s * 1.44, 0.78, z), 0.13, 0.1)
		b.beam(at, Vector3(s * 3.6, 2.32, z), Vector3(s * 1.44, 2.32, z), 0.15, 0.1)
		# The plate, up to the door of the loft, and the posts of that door.
		b.beam(at, Vector3(s * 3.9, 3.1, z - 0.012), Vector3(s * 0.92, 3.1, z - 0.012), 0.21, 0.14)
		b.beam(at, Vector3(s * 0.98, 2.7, z), Vector3(s * 0.98, 4.62, z), 0.17, 0.12)
		b.beam(at, Vector3(s * 1.6, 3.18, z), Vector3(s * 1.6, 4.62, z), 0.13, 0.1)
		b.beam(at, Vector3(s * 2.56, 3.18, z), Vector3(s * 2.56, 4.15, z), 0.13, 0.1)
		b.brace(at, Vector3(s * 2.62, 3.2, z), Vector3(s * 3.2, 3.62, z), -0.08 * s, 0.12, 0.09)
		b.brace(at, Vector3(s * 0.5, 4.75, z), Vector3(s * 1.45, 5.18, z), 0.12 * s, 0.12, 0.09)
		b.beam(at, Vector3(s * 0.46, 4.7, z), Vector3(s * 0.46, 6.0, z), 0.13, 0.1)
		var line := []
		for i in 6:
			var p: Vector3 = b.slopes[1].call(0.0, lerpf(0.02, 0.86, i / 5.0))
			line.append(Vector3(p.x * s, p.y - 0.23, z))
		b.out.add(Painted.bar(line, 0.2, 0.11, Vector3.FORWARD, 0.02, 0, false), at, Building.TIMBER, 0.9)
	b.beam(at, Vector3(-2.3, 4.62, z - 0.01), Vector3(2.3, 4.62, z - 0.01), 0.2, 0.13)
	b.beam(at, Vector3(-0.9, 6.02, z - 0.01), Vector3(0.9, 6.02, z - 0.01), 0.15, 0.11)
	b.beam(at, Vector3(0.0, 6.02, z), Vector3(0.0, 6.75, z), 0.14, 0.1)


## A big chimney of field stones up the back wall, wide at its foot.
func _chimney() -> void:
	b.part("back")
	var at := b.on("back", 1.9, 0.0, 0.0)
	for piece: Array in [[1.5, 0.75, -0.6, 2.3], [0.86, 0.6, 2.3, 7.35]]:
		var w: float = piece[0]
		var d: float = piece[1]
		var y0: float = piece[2]
		var y1: float = piece[3]
		b.both(Painted.block(Vector3(w - 0.08, y1 - y0, d), 0.05), b.shift(at, 0.0, (y0 + y1) * 0.5, d * 0.5 - 0.1), Building.MORTAR)
		var low := maxf(y0, -0.25)
		b.stones(b.shift(at, 0.0, 0.0, d - 0.12), -w * 0.5, w * 0.5, low, y1, 0.4)
		for s: float in [-1.0, 1.0]:
			b.stones(b.shift(at, s * (w * 0.5 - 0.05), 0.0, d * 0.5 - 0.1, Vector3(0.0, -s * 90.0, 0.0)), -d * 0.5, d * 0.5, low, y1, 0.4)
		b.solid(at, Vector3(w, y1 - y0, d), Vector3(0.0, (y0 + y1) * 0.5, -d * 0.5 + 0.1))
	# The shoulders, where it gets narrower.
	for s: float in [-1.0, 1.0]:
		b.both(Painted.block(Vector3(0.5, 0.12, 0.8), 0.04), b.shift(at, s * 0.55, 2.42, 0.28, Vector3(0.0, 0.0, -s * 38.0)), Building.STONE_WARM)
	# Toward the front, above the roof: seen over the ridge, and from the loft when the roof is away.
	b.stones(b.shift(at, 0.0, 0.0, -0.08, Vector3(0.0, 180.0, 0.0)), -0.43, 0.43, 4.2, 7.3, 0.4)
	b.both(Painted.block(Vector3(1.16, 0.14, 0.94), 0.045), b.shift(at, 0.0, 7.36, 0.2), Building.STONE_WARM)
	b.both(Painted.block(Vector3(0.98, 0.13, 0.78), 0.04), b.shift(at, 0.03, 7.48, 0.2), Building.STONE)
	for s: float in [-1.0, 1.0]:
		b.out.add(Painted.lathe([Vector2(0.15, 0.0), Vector2(0.13, 0.18), Vector2(0.17, 0.22), Vector2(0.16, 0.28), Vector2(0.1, 0.28), Vector2(0.09, 0.12)], 10), b.shift(at, s * 0.22, 7.52, 0.2), [Color("d98a5c"), Color("a85f40")])
	b.extra(Building.smoke(at * Vector3(0.22, 7.78, -0.2), 1.25))


# ------------------------------------------------------------ the veranda

func _veranda() -> void:
	b.veranda("front", 0.0, 7.9, FRONT - EDGE, 2.7, ROOF_LOW, {"gap": 2.6, "posts": [-3.78, -1.5, 1.5, 3.78], "drop": 0.6,
			"lanterns": [-0.98, 0.98], "roof": {"each": 0.42, "rows": 6}})
	# The big sign on the edge of the veranda's roof.
	var sign_at := Transform3D(Basis.from_euler(Vector3(0.06, 0.0, 0.0)), Vector3(0.0, 2.17, EDGE - 0.2))
	var tall := b.sign_board(sign_at, "TAVARAKAUPPA", 0.44, DOORS, [Color("fdf1c4"), Color("d9bd7c")], Building.GILT, 5.3)
	for s: float in [-1.0, 1.0]:
		b.out.add(Painted.bar([Vector3(s * 1.7, 0.1, 0.07), Vector3(s * 1.7, tall * 0.8, 0.07)], 0.09, 0.07, Vector3.BACK, 0.015), sign_at, Building.TIMBER)
		b.out.add(Painted.bar([Vector3(s * 1.7, tall * 0.7, 0.09), Vector3(s * 1.7, 0.3, 0.75)], 0.07, 0.06, Vector3.UP, 0.015), sign_at, Building.TIMBER)
		# A paw, cut out of wood, at both ends.
		b.paw(b.shift(sign_at, s * 2.4, tall * 0.5, 0.042), 0.3, Building.GILT, b.out, 0.03)
	b.solid(sign_at, Vector3(5.3, tall, 0.12), Vector3(0.0, tall * 0.5, 0.0), "thing")
	# Toward the road from home hangs a smaller one, with a picture.
	b.hanging_sign(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(3.88, 1.78, EDGE + 0.16)), "basket", 0.6, Building.PLASTER, DOORS)
	_veranda_goods()


## What stands on the veranda. The way to the door stays free.
func _veranda_goods() -> void:
	var y := FLOOR_Y
	var place := func(x: float, z: float, turn := 0.0) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z))
	var to := b.out
	# To the left of somebody who comes: the greengrocer's corner.
	Wares.crate(to, place.call(3.2, -2.72, 6.0), Vector3(0.66, 0.36, 0.46), Building.TIMBER_PALE, Wares.APPLE, 0.075, dice)
	Wares.crate(to, place.call(2.42, -2.66, -5.0), Vector3(0.62, 0.36, 0.44), [Color("7ba08d"), Color("55786c")], [[Color("ee9a4e"), Color("c46d38")], [Color("e9823c"), Color("ba5a30")]], 0.07, dice)
	Wares.basket(to, place.call(2.86, -3.26, 20.0), 0.21, 0.2, Wares.STRAW, [[Color("7fb56a"), Color("4f8757")], [Color("a3cf7d"), Color("6fa164")]], 0.09, dice)
	Wares.milk_can(to, place.call(1.82, -2.55, 0.0), 0.15, 0.52)
	b.solid(Transform3D.IDENTITY, Vector3(1.75, 0.42, 0.75), Vector3(2.75, y + 0.2, -2.72), "thing")
	# To the right: a barrel full of brooms, sacks, and a bench for whoever waits.
	Wares.barrel(to, place.call(-3.32, -2.62), 0.27, 0.6, Building.TIMBER_PALE, "", dice)
	for i in 3:
		var a := i * 2.1 + 0.4
		Wares.broom(to, Transform3D(Basis.from_euler(Vector3(cos(a) * 0.13 + PI, a, sin(a) * 0.13)), Vector3(-3.32 + sin(a) * 0.12, y + 1.72, -2.62 + cos(a) * 0.1)), Wares.STRAW, Building.TIMBER_PALE, Wares.GAY[i * 2 % 7])
	Wares.sack(to, place.call(-2.66, -2.6, 12.0), 0.22, 0.48, Wares.JUTE, [], 0.03, dice, "heart")
	Wares.sack(to, place.call(-2.2, -2.56, -8.0), 0.2, 0.36, Wares.LINEN, [[Color("e9d28c"), Color("bd9f5c")]], 0.03, dice)
	Wares.bucket(to, place.call(-1.74, -2.5, 30.0), 0.14, 0.23, Wares.TIN)
	Wares.watering_can(to, place.call(-3.5, -3.25, 140.0), 0.12)
	b.solid(Transform3D.IDENTITY, Vector3(1.9, 0.6, 0.6), Vector3(-2.7, y + 0.3, -2.62), "thing")
	# A rocking chair, to look at the square.
	var chair := a_seat(place.call(-2.5, -3.22, -14.0), 0.36)
	chair.rocks = 0.2
	chair.off = Vector3(0.72, 0.0, 0.05)
	var wood := Painted.new()
	Wares.rocking_chair(wood, Transform3D.IDENTITY, DOORS, Pal.CREAM)
	chair.moving.add_child(wood.shown(true))
	# Hanging under the roof.
	for it: Array in [[-3.0, 0.62], [-2.3, 0.5]]:
		var hook := Vector3(it[0], 2.08, EDGE + 0.2)
		b.out.add(Painted.tube([hook, hook - Vector3(0.0, 0.2, 0.0)], 0.008, 4, 1), Transform3D.IDENTITY, Building.IRON)
		Wares.basket(to, Transform3D(Basis.IDENTITY, hook - Vector3(0.0, 0.62, 0.0)), 0.15, 0.14, Wares.STRAW, [], 0.05, dice)
		b.greens(Transform3D(Basis.IDENTITY, hook - Vector3(0.0, 0.5, 0.0)), 0.3, 0.26, [1, 2] if it[0] < -2.5 else [3, 0], 0.13)
	Wares.onions(to, Transform3D(Basis.IDENTITY, Vector3(2.3, 2.06, EDGE + 0.17)), 7, dice)
	Wares.pan(to, Transform3D(Basis.IDENTITY, Vector3(2.75, 2.06, EDGE + 0.17)), 0.13)
	Wares.pan(to, Transform3D(Basis.IDENTITY, Vector3(3.12, 2.06, EDGE + 0.17)), 0.1)


# ------------------------------------------------------------ the hoist, the annex, the yard

func _hoist() -> void:
	b.part("front")
	var at := b.on("front")
	b.beam(at, Vector3(0.0, 4.86, 0.2), Vector3(0.0, 4.9, -1.75), 0.18, 0.2, Building.TIMBER, 0.0, b.out, 1)
	b.brace(b.on("front") * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), Vector3(0.04, 4.62, 0.0), Vector3(0.95, 4.8, 0.0), 0.02, 0.1, 0.1)
	var end := at * Vector3(0.0, 4.72, -1.55)
	# The wheel, and the rope over it into the loft.
	var turn := Basis(Vector3.BACK, PI * 0.5)
	b.out.add(Painted.lathe([Vector2(0.0, -0.05), Vector2(0.17, -0.05), Vector2(0.17, -0.03), Vector2(0.13, 0.0), Vector2(0.17, 0.03), Vector2(0.17, 0.05), Vector2(0.0, 0.05)], 14), Transform3D(turn, end), Building.GILT)
	b.out.add(Painted.tube([end + Vector3(0.0, 0.14, 0.02), end + Vector3(0.0, -0.1, 0.9), end + Vector3(0.0, -0.5, 1.9)], 0.018, 5, 2), Transform3D.IDENTITY, Wares.STRAW)
	# What hangs from it swings a little: a basket with apples and a kitten in it.
	var hung := Painted.new()
	hung.put(Painted.tube([Vector3(0, 0, 0), Vector3(0, -0.72, 0)], 0.018, 5, 1), Vector3.ZERO, Wares.STRAW)
	hung.put(Painted.lathe([Vector2(0.0, -0.05), Vector2(0.04, -0.03), Vector2(0.045, 0.01), Vector2(0.0, 0.04)], 7), Vector3(0, -0.74, 0), Building.IRON)
	for k in 4:
		var a := (k + 0.5) * PI * 0.5
		hung.put(Painted.tube([Vector3(0, -0.76, 0), Vector3(sin(a) * 0.3, -1.12, cos(a) * 0.3)], 0.012, 4, 1), Vector3.ZERO, Wares.STRAW)
	Wares.basket(hung, Transform3D(Basis.IDENTITY, Vector3(0.0, -1.42, 0.0)), 0.32, 0.3, Wares.STRAW, Wares.APPLE, 0.075, dice, false)
	b.extra(Building.turning(hung, end + Vector3(0.0, 0.0, -0.17), Vector3(0.94, 0.0, 0.34), 0.07, 1.4))


## A low shed of green boards at the side, with firewood under its eaves.
func _annex() -> void:
	b.beside(func() -> void:
		b.room(1.9, 2.7, 0.18, 1.62, Transform3D(Basis.IDENTITY, Vector3(-4.7, 0.0, 1.45)))
		b.only_part = Building.PART["left"]
		b.part("left")
		var way := b.hole("front", -0.05, 0.18, 0.84, 1.34)
		var small := b.hole("left", 0.1, 0.85, 0.5, 0.46)
		b.foot(Building.STONE, 0.7, 0.06, ["front", "back", "left"])
		b.under = func(x: float, _z: float) -> float: return 1.98 + x * 0.42
		b.walls("boards", [Color("7ba08d"), Color("55786c")], Building.CORNER, ["front", "back", "left"])
		b.under = Callable()
		b.door(way, Building.TIMBER_PALE, Building.CORNER, {"cut": "heart", "frame": 0.1})
		b.window(small)
		b.solid(b.frame, Vector3(1.9, 2.0, 2.7), Vector3(0.0, 0.9, 0.0)))
	b.part("left")
	b.lean_to("left", 1.1, 2.5, 3.15, 2.25, 0.98, ROOF_LOW, {"each": 0.4, "rows": 7, "bell": 0.05, "curl": 0.1, "over": 0.35})
	b.firewood(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-5.98, 0.0, 1.9)), 1.5, 0.85)
	Wares.bucket(b.out, Transform3D(Basis.IDENTITY, Vector3(-5.35, 0.0, -0.18)), 0.16, 0.26, Wares.TIN, true)


## The other side: roses up the wall, a bench, a barrel under the gutter, and a ladder against the eaves.
func _yard() -> void:
	b.part("right")
	var at := b.on("right")
	b.gutter(b.roof_at, b.slopes[1], 0.0)
	var low := Building.ground(4.28, -2.15)
	Wares.barrel(b.out, Transform3D(Basis.IDENTITY, Vector3(4.28, low, -2.15)), 0.33, 0.82, Building.TIMBER_PALE, "water", dice)
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(4.28, low, -2.15)), 0.35, 0.82, "thing")
	b.creeper(at, [Vector2(2.3, 0.1), Vector2(2.36, 0.9), Vector2(2.28, 1.7), Vector2(2.05, 2.4), Vector2(1.2, 2.62), Vector2(0.4, 2.5), Vector2(-0.4, 2.62)], 0.17, 15, 0)
	ladder(b.out, Vector3(4.95, -0.22, 0.05), Vector3(4.42, 2.9, 0.05), 0.42)
	low = Building.ground(4.22, 1.8)
	bench(b.out, b.shift(at, 1.45, low + 0.06, 0.42), 1.25)
	b.solid(at, Vector3(1.3, 0.75, 0.42), Vector3(1.45, low + 0.36, -0.42), "thing")
	var seat := a_seat(b.shift(at, 1.6, low, 0.44), 0.38)
	seat.near = 1.25
	Wares.mug(b.out, b.shift(at, 1.0, low + 0.39, 0.45), 0.09, Pal.RED)
	_behind()


## Behind the house: crates, the hatch of the cellar with somebody in it, washing, and a kite on the roof.
func _behind() -> void:
	b.part("back")
	var back := b.on("back")
	var low := Building.ground(2.5, 3.4)
	Wares.crate(b.out, b.shift(back, -2.2, low, 0.42), Vector3(0.7, 0.5, 0.56), Building.TIMBER_PALE)
	Wares.crate(b.out, b.shift(back, -2.95, low - 0.03, 0.4, Vector3(0.0, 12.0, 0.0)), Vector3(0.6, 0.42, 0.5), [Color("7ba08d"), Color("55786c")])
	Wares.crate(b.out, b.shift(back, -2.3, low + 0.5, 0.4, Vector3(0.0, -8.0, 0.0)), Vector3(0.52, 0.36, 0.44), Building.LOG_END)
	b.solid(back, Vector3(1.6, 0.8, 0.6), Vector3(-2.5, 0.2, -0.42), "thing")
	b.cellar_hatch(b.shift(back, -0.45, Building.ground(0.4, 3.4)), 1.25, DOORS)
	var ends: Array[Vector3] = []
	for p: Vector2 in [Vector2(-4.7, 4.0), Vector2(-1.5, 5.0)]:
		ends.append(Vector3(p.x, Building.ground(p.x, p.y) + 1.45, p.y))
	b.washing(ends[0], ends[1], ["towel", "dress", "sock", "sock", "trousers", "shirt"], [Pal.CREAM, Pal.RED, Pal.YELLOW, Pal.YELLOW, Pal.DENIM, Pal.ROSE], Vector2(1.45, 1.45))
	# Somebody's kite has come down on the roof and leans on the dormer, its tail down the shingles.
	b.part("roof")
	var tail := []
	for i in 6:
		var x := -2.62 - i * 0.24
		tail.append(b.place(x, b.under.call(x, -1.0) + 0.14, -1.05 - 0.16 * i + 0.09 * sin(i * 2.4)))
	b.kite(Transform3D(Basis.from_euler(Vector3(0.3, 0.55, -0.35)), b.place(-2.62, b.under.call(-2.62, -1.0) + 0.02, -1.02)), 1.0, [Pal.RED, Pal.YELLOW], tail)


## A hand cart full of hay in front of the veranda: soft to fall into.
func _hay_cart() -> void:
	b.part("middle")
	var low := Building.ground(CART.x, CART.y)
	var at := Transform3D(Basis(Vector3.UP, -PI * 0.5).rotated(Vector3.BACK, -0.05), Vector3(CART.x, low, CART.y))
	Wares.hand_cart(b.out, at, Vector3(1.05, 0.3, 1.4))
	b.solid(at, Vector3(1.2, 0.62, 1.55), Vector3(0.0, 0.42, 0.0), "thing")
	var soft := Painted.new()
	Wares.hay(soft, Transform3D.IDENTITY, Vector2(0.52, 0.7), 0.56, HAY, dice)
	var hay := a_springy(at.translated_local(Vector3(0.0, 0.44, 0.0)), Vector3(1.3, 0.45, 1.66), soft)
	hay.name = "Hay"
	hay.bits = HAY


## The cats of the house: one in the shop window, one asleep on the warm roof of the veranda, a kitten in the hay.
func _cats() -> void:
	a_cat(Vector3(2.2, 0.95, FRONT + 0.4), 14.0, {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Cast.SOOT], "tail_tip": Cast.SOOT, "gear": "collar_red"}, "sit", "front")
	a_cat(Vector3(-3.2, 2.36, -3.45), 62.0, {"build": "round", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": Cast.TABBY, "sleepy": 1.0}, "sleep", "porch").rotation_degrees.x = -4.0
	a_cat(Vector3(2.42, LOFT_Y + 0.27, -1.42), 150.0, {"build": "kitten", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": Cast.TABBY_GREY, "socks": Pal.WHITE}, "loaf")
	cat_places = {
		"porch": Transform3D(Basis(Vector3.UP, 0.3), Vector3(1.75, FLOOR_Y, -3.2)),
		"counter": Transform3D(Basis(Vector3.UP, PI + 0.3), Vector3(1.75, FLOOR_Y, -0.15)),
		"fire": Transform3D(Basis(Vector3.UP, 2.4), Vector3(-1.95, FLOOR_Y, 2.2)),
		"washing": Transform3D(Basis(Vector3.UP, 0.4), Vector3(-2.9, Building.ground(2.9, 5.2), 5.2)),
	}


## A ladder from `foot` up to `top`.
static func ladder(to: Painted, foot: Vector3, top: Vector3, wide: float, colors := Building.TIMBER_PALE) -> void:
	var way := (top - foot).normalized()
	var side_way := Vector3.UP.cross(way).normalized() * wide * 0.5
	for s: float in [-1.0, 1.0]:
		to.add(Painted.tube([foot + side_way * s * 1.08, foot.lerp(top, 0.5) + side_way * s, top + side_way * s * 0.9 + way * 0.1], [0.032, 0.028, 0.025], 6, 1), Transform3D.IDENTITY, colors)
	var many := roundi(foot.distance_to(top) / 0.3)
	for i in many:
		var p := foot.lerp(top, (i + 0.7) / many)
		to.add(Painted.tube([p - side_way * 1.12, p + side_way * 1.12], 0.018, 5, 1), Transform3D.IDENTITY, Painted.tone(colors, 0.08))


## A bench with a low back, against a wall.
static func bench(to: Painted, at: Transform3D, wide: float, colors := Building.TIMBER_PALE) -> void:
	for k in 2:
		to.add(Painted.block(Vector3(wide, 0.045, 0.15), 0.015), Building.shift(at, 0.0, 0.3, 0.08 - k * 0.165), Painted.tone(colors, 0.04 - k * 0.08), 0.9)
	to.add(Painted.bar([Vector3(-wide * 0.5, 0.56, 0.2), Vector3(0.0, 0.62, 0.21), Vector3(wide * 0.5, 0.56, 0.2)], 0.13, 0.035, Vector3.FORWARD, 0.014), at, colors, 0.9)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.bar([Vector3(s * wide * 0.4, -0.12, 0.12), Vector3(s * wide * 0.4, 0.29, 0.12), Vector3(s * wide * 0.4, 0.62, 0.23)], 0.07, 0.06, Vector3.FORWARD, 0.015), at, colors)
		to.add(Painted.bar([Vector3(s * wide * 0.4, -0.12, -0.12), Vector3(s * wide * 0.4, 0.29, -0.1)], 0.07, 0.06, Vector3.FORWARD, 0.015), at, colors)


# ------------------------------------------------------------ the inside

func _inside() -> void:
	var to := b.fine
	var x := 3.6
	var z0 := FRONT + 0.2
	var z1 := BACK + 2.4
	for side: String in ["front", "back", "left", "right"]:
		b.inside(side, WALL_IN, 1.0 if side != "back" else 0.0)
	b.inside_roof()
	b.part("middle")
	b.deck(-x, x, FRONT + 0.02, z1, FLOOR_Y, FLOOR, 0.3)
	b.solid(Transform3D.IDENTITY, Vector3(7.6, 0.9, 5.2), Vector3(0.0, FLOOR_Y - 0.45, BACK), "floor")
	_walls_solid()
	_rug(Vector3(0.1, FLOOR_Y, -1.05), 1.02)
	_counter()
	_shelves(z1)
	_loft_floor(x, z0)
	_stairs(x)
	_corners(x, z0)
	_fireside(z1)


## A fire between the shelves and the stairs, and over it the clock with a tail that wags.
func _fireside(z1: float) -> void:
	b.part("back")
	var to := b.fine
	var x := -2.13
	var at := Transform3D(Basis.IDENTITY, Vector3(x, FLOOR_Y, z1 + 0.02))
	var place := b.hearth(at, {"wide": 0.95, "tall": 1.02, "deep": 0.2, "breast": Building.PLASTER, "up": 2.78})
	b.solid(at, Vector3(1.1, 2.6, 0.3), Vector3(0.0, 1.2, -0.1), "thing")
	var fire := Building.flames(0.34)
	fire.transform = place
	b.extra(fire)
	fires.append(fire)
	var clock := Transform3D(Basis.IDENTITY, Vector3(x, 2.12, z1 - 0.2))
	Wares.cat_clock(to, clock, 0.2)
	var tail := Painted.new()
	tail.put(Painted.tube([Vector3(0, 0, 0), Vector3(0.01, -0.17, 0), Vector3(-0.02, -0.3, 0), Vector3(0.05, -0.38, 0), Vector3(0.1, -0.33, 0)], [0.02, 0.022, 0.024, 0.024, 0.016], 6, 2), Vector3.ZERO, Pal.DARK)
	var wag := Building.turning(tail, clock.origin + Vector3(0.0, -0.17, -0.02), Vector3.BACK, 0.4, 3.0, false)
	wag.visibility_range_end = 16.0
	b.extra(wag)
	var shelf := FLOOR_Y + 1.02 + 0.115
	Wares.teapot(to, Transform3D(Basis(Vector3.UP, 0.4), Vector3(x - 0.33, shelf, z1 - 0.2)), 0.075, Pal.DENIM, 30.0)
	Wares.mug(to, Transform3D(Basis.IDENTITY, Vector3(x + 0.2, shelf, z1 - 0.2)), 0.08, Pal.RED)
	Wares.tin(to, Transform3D(Basis.IDENTITY, Vector3(x + 0.38, shelf, z1 - 0.2)), 0.06, 0.15, Pal.YELLOW, "fish")


## The walls as boxes, with the door and the way out of the loft left open.
func _walls_solid() -> void:
	for side: String in ["back", "left", "right"]:
		b.solid(b.on(side), Vector3(b.half(side) * 2.0, 3.4, 0.24), Vector3(0.0, 1.6, 0.12))
	var at := b.on("front")
	for s: float in [-1.0, 1.0]:
		b.solid(at, Vector3(2.75, 3.4, 0.24), Vector3(s * 2.425, 1.6, 0.12))
		b.solid(at, Vector3(0.36, 0.6, 0.24), Vector3(s * 0.91, 3.0, 0.12))
		# The slanting parts of the gable.
		b.solid(at, Vector3(1.7, 1.2, 0.24), Vector3(s * 1.6, 3.7, 0.12))
		b.solid(b.on("back"), Vector3(1.7, 1.2, 0.24), Vector3(s * 1.6, 3.7, 0.12))
	b.solid(at, Vector3(2.1, 0.42, 0.24), Vector3(0.0, 2.5, 0.12))
	b.solid(at, Vector3(2.4, 2.4, 0.24), Vector3(0.0, 5.55, 0.12))
	b.solid(b.on("back"), Vector3(2.4, 3.6, 0.24), Vector3(0.0, 4.9, 0.12))


## A round plaited rug.
func _rug(at: Vector3, r: float) -> void:
	var colors := [Pal.RED, Pal.CREAM, Pal.RED, [Color("e7b04a"), Color("b98434")], Pal.CREAM, DOORS, Pal.CREAM]
	for i in colors.size():
		var a := r * (1.0 - float(i) / colors.size())
		var c := r * (1.0 - float(i + 1) / colors.size())
		b.inner.put(Painted.lathe([Vector2(a, 0.004), Vector2(a - 0.02, 0.022), Vector2(c + 0.015, 0.024), Vector2(c, 0.012)], 30), at, colors[i])


func _counter() -> void:
	var to := b.fine
	var x0 := -1.4
	var x1 := 2.5
	var z := 0.62
	var top := FLOOR_Y + 0.74
	var wood := [Color("a86f45"), Color("7a4c32")]
	var mid := (x0 + x1) * 0.5
	var long := x1 - x0
	var at := Transform3D(Basis.IDENTITY, Vector3(mid, FLOOR_Y, z))
	to.add(Painted.block(Vector3(long, 0.7, 0.42), 0.02), b.shift(at, 0.0, 0.35, -0.22), wood, 0.7)
	to.add(Painted.block(Vector3(long + 0.06, 0.1, 0.05), 0.015), b.shift(at, 0.0, 0.05, 0.005), Painted.tone(wood, -0.18), 0.7)
	# Panels with pictures in them.
	var many := 5
	for i in many:
		var px := (i + 0.5 - many * 0.5) * long / many
		var w := long / many - 0.14
		to.add(Painted.relief([Vector2(-w * 0.5, 0.16), Vector2(w * 0.5, 0.16), Vector2(w * 0.5, 0.48), Vector2(w * 0.34, 0.57), Vector2(0.0, 0.6), Vector2(-w * 0.34, 0.57), Vector2(-w * 0.5, 0.48)], 0.016, 0.012), b.shift(at, px, 0.0, 0.01), [DOORS, Building.PLASTER][i % 2])
		if i % 2 == 0:
			b.paw(b.shift(at, px, 0.38, 0.03), 0.24, Building.GILT, to)
		else:
			to.add(Painted.relief(Building.picture(["", "fish", "", "heart"][i], 0.22), 0.014, 0.006), b.shift(at, px, 0.38, 0.026), Pal.RED)
		if i > 0:
			to.add(Building.slat_shape(), b.sized(b.shift(at, (i - many * 0.5) * long / many, 0.1, 0.005), Vector3(0.07, 0.6, 0.035)), Painted.tone(wood, 0.06), 0.7)
	for s: float in [-0.5, 0.5]:
		to.add(Painted.block(Vector3(0.07, 0.62, 0.05), 0.012), b.shift(at, s * (long - 0.05), 0.4, 0.014), Painted.tone(wood, 0.06), 0.7)
	to.add(Painted.block(Vector3(long + 0.2, 0.06, 0.62), 0.025), b.shift(at, 0.0, 0.74, -0.2), [Color("e3c08a"), Color("b48d5b")], 0.9)
	b.solid(at, Vector3(long + 0.16, 0.82, 0.6), Vector3(0.0, 0.38, 0.22), "thing")
	# Drawers on the side of the cat. One of them does not close: it is full of yarn.
	var back := Transform3D(Basis(Vector3.UP, PI), Vector3(mid, FLOOR_Y, z + 0.43))
	var wide := long / 6.0
	for i in 12:
		var out := 0.15 if i == 8 else 0.0
		var front := b.shift(back, (i % 6 - 2.5) * wide, 0.21 if i < 6 else 0.51, 0.012 + out)
		to.add(Painted.block(Vector3(wide - 0.07, 0.25, 0.036), 0.013), front, Painted.tone(Building.TIMBER_PALE, [0.02, -0.04, 0.0, -0.02][(i * 3 + i / 6) % 4]), 0.8)
		to.add(Painted.ball(0.028, 8, 5), b.shift(front, 0.0, 0.0, 0.035), Building.GILT)
		if out > 0.0:
			to.add(Painted.block(Vector3(wide - 0.11, 0.19, 0.16), 0.01), b.shift(front, 0.0, -0.02, -0.085), Building.TIMBER)
			Wares.ball_of_wool(to, b.shift(front, -0.11, 0.02, -0.085), 0.08, Pal.ROSE, dice)
			Wares.ball_of_wool(to, b.shift(front, 0.07, 0.03, -0.085), 0.07, Pal.YELLOW, dice)
	# On the counter.
	var on := func(px: float, pz := 0.2, turn := 0.0) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(px, top + 0.03, z + pz))
	Wares.scales(to, on.call(1.95, 0.2, 8.0), 0.4)
	Wares.ledger(to, on.call(-0.35, 0.16, 6.0), 0.34)
	Wares.bell(to, on.call(0.08, 0.02), 0.055)
	Wares.jar(to, on.call(-1.05, 0.12), 0.105, 0.27, Wares.CANDY[0], dice, Pal.RED, true)
	Wares.jar(to, on.call(-0.8, 0.28), 0.085, 0.21, Wares.CANDY[2], dice, DOORS)
	Wares.box(to, on.call(1.35, 0.24, -14.0), Vector3(0.24, 0.13, 0.2), Pal.DENIM, Pal.CREAM)
	Wares.box(to, Transform3D(Basis(Vector3.UP, 0.3), Vector3(1.36, top + 0.16, z + 0.24)), Vector3(0.17, 0.1, 0.15), Pal.ROSE, Pal.RED)
	# Its stool, and a stool on this side with a cushion.
	to.put(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.21, 0.0), Vector2(0.18, 0.06), Vector2(0.09, 0.14), Vector2(0.08, 0.36), Vector2(0.2, 0.46), Vector2(0.27, 0.5), Vector2(0.27, 0.54), Vector2(0.0, 0.58)], 12), Vector3(0.55, FLOOR_Y, 1.42), Pal.RED)


## Shelves up to the beams, full of everything.
func _shelves(z1: float) -> void:
	b.part("back")
	var to := b.fine
	to.rough = 0.008
	var x0 := -1.62
	var x1 := 3.52
	var deep := 0.36
	var wood := Building.TIMBER_PALE
	var z := z1 - deep * 0.5
	var levels := [FLOOR_Y + 0.05, 0.98, 1.46, 1.94, 2.42, 2.94]
	to.put(Painted.block(Vector3(x1 - x0, 3.0, 0.03), 0.005), Vector3((x0 + x1) * 0.5, FLOOR_Y + 1.5, z1 - 0.02), Painted.tone(wood, -0.28), Vector3.ZERO, 1.0, 0.5)
	for y: float in levels:
		to.put(Painted.block(Vector3(x1 - x0, 0.045, deep), 0.012), Vector3((x0 + x1) * 0.5, y - 0.022, z), wood, Vector3.ZERO, 1.0, 0.9)
	var bays := 4
	var step := (x1 - x0) / bays
	for i in bays + 1:
		to.put(Painted.block(Vector3(0.055, 3.02, deep + 0.03), 0.014), Vector3(x0 + i * step, FLOOR_Y + 1.51, z - 0.01), Painted.tone(wood, 0.05), Vector3.ZERO, 1.0, 0.8)
	# A carved board along the top.
	var line := []
	for i in 9:
		line.append(Vector3(lerpf(x0 - 0.06, x1 + 0.06, i / 8.0), 3.36 + 0.07 * sin(i / 8.0 * PI), z - deep * 0.5 - 0.02))
	to.add(Painted.bar(line, 0.18, 0.05, Vector3.FORWARD, 0.018), Transform3D.IDENTITY, DOORS)
	b.solid(Transform3D.IDENTITY, Vector3(x1 - x0, 3.1, deep), Vector3((x0 + x1) * 0.5, FLOOR_Y + 1.55, z), "thing")
	var put := func(bay: int, level: int, part: float, turn := 0.0, forward := 0.0) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x1 - (bay + part) * step, float(levels[level]), z - 0.02 - forward))
	# Seen from the front the bays go from the left to the right.
	# The lowest shelf: big and heavy things.
	Wares.sack(to, put.call(0, 0, 0.27), 0.2, 0.44, Wares.JUTE, [[Color("b9824f"), Color("8a5a38")]], 0.035, dice)
	Wares.sack(to, put.call(0, 0, 0.72), 0.2, 0.42, Wares.LINEN, [], 0.03, dice, "paw")
	Wares.crate(to, put.call(1, 0, 0.5), Vector3(0.9, 0.34, 0.32), wood, Wares.APPLE, 0.06, dice)
	Wares.barrel(to, put.call(2, 0, 0.3), 0.17, 0.42, wood, "", dice)
	Wares.barrel(to, put.call(2, 0, 0.72), 0.17, 0.42, wood, "", dice)
	Wares.basket(to, put.call(3, 0, 0.3), 0.18, 0.2, Wares.STRAW, [Pal.CREAM, [Color("e5c9a0"), Color("b99a70")]], 0.045, dice)
	Wares.rug_roll(to, (put.call(3, 0, 0.6) as Transform3D) * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.22, 0.11, 0.0)), 0.42, 0.1, Pal.RED)
	Wares.rug_roll(to, (put.call(3, 0, 0.6) as Transform3D) * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.2, 0.31, 0.0)), 0.4, 0.09, DOORS)
	# Pots, plates and tea.
	Wares.teapot(to, put.call(0, 1, 0.3), 0.11, Pal.RED, 200.0)
	Wares.mug(to, put.call(0, 1, 0.58), 0.12, Pal.DENIM)
	Wares.mug(to, put.call(0, 1, 0.73), 0.12, Pal.YELLOW)
	Wares.mug(to, put.call(0, 1, 0.88), 0.12, Pal.ROSE)
	Wares.plates(to, put.call(1, 1, 0.24), 0.15, 6, Pal.WHITE)
	Wares.plates(to, put.call(1, 1, 0.6), 0.11, 5, Pal.DENIM)
	Wares.teapot(to, put.call(1, 1, 0.84), 0.08, Pal.YELLOW, 150.0)
	for i in 4:
		Wares.tin(to, put.call(2, 1, 0.16 + i * 0.22), 0.085, 0.24 - 0.04 * (i % 2), Wares.GAY[[0, 2, 1, 3][i]], ["fish", "paw", "heart", "star"][i])
	for i in 3:
		Wares.bottle(to, put.call(3, 1, 0.18 + i * 0.2), 0.34, [[Color("7fb69a"), Color("4f8a78")], [Color("c9824f"), Color("985a3a")], [Color("7fb69a"), Color("4f8a78")]][i])
	Wares.jar(to, put.call(3, 1, 0.8), 0.1, 0.26, Wares.CANDY[1], dice, Pal.RED)
	# Jars.
	for i in 4:
		Wares.jar(to, put.call(0, 2, 0.15 + i * 0.235), 0.09, 0.27 - 0.05 * (i % 2), Wares.CANDY[i], dice, [Pal.RED, DOORS, Pal.YELLOW, Pal.DENIM][i])
	Wares.books(to, put.call(1, 2, 0.1, 180.0), 7, 0.3, dice)
	Wares.box(to, put.call(1, 2, 0.77, 10.0), Vector3(0.26, 0.2, 0.22), DOORS, Pal.CREAM)
	Wares.jar(to, put.call(2, 2, 0.17), 0.1, 0.28, Wares.CANDY[4], dice, Pal.YELLOW)
	Wares.jar(to, put.call(2, 2, 0.44), 0.1, 0.28, Wares.CANDY[6], dice, Pal.RED, true)
	Wares.bell(to, put.call(2, 2, 0.8), 0.1)
	for i in 4:
		Wares.tin(to, put.call(3, 2, 0.16 + i * 0.22), 0.08, 0.2 + 0.05 * (i % 2), Wares.GAY[[4, 6, 5, 0][i]], ["moon", "heart", "paw", "fish"][i])
	# Wool and cloth.
	Wares.blankets(to, put.call(0, 3, 0.3), 0.42, 4, dice, 0)
	Wares.blankets(to, put.call(0, 3, 0.75), 0.36, 3, dice, 4)
	for i in 3:
		Wares.ball_of_wool(to, put.call(1, 3, 0.18 + i * 0.26, 0.0, 0.03 * (i % 2)), 0.095, Wares.GAY[[0, 1, 3][i]], dice)
	Wares.ball_of_wool(to, (put.call(1, 3, 0.31) as Transform3D).translated(Vector3(0, 0.15, 0)), 0.09, Wares.GAY[4], dice)
	Wares.watering_can(to, put.call(2, 3, 0.3), 0.12, Pal.RED, 160.0)
	Wares.plant(to, put.call(2, 3, 0.75), 0.4, "leafy", [Color("d98a5c"), Color("a85f40")], dice)
	Wares.blankets(to, put.call(3, 3, 0.3), 0.4, 3, dice, 2)
	Wares.rope_coil(to, put.call(3, 3, 0.75), 0.14, 5)
	# Boxes and hampers near the top.
	Wares.box(to, put.call(0, 4, 0.3, 4.0), Vector3(0.44, 0.24, 0.3), Pal.ROSE, Pal.CREAM)
	Wares.box(to, put.call(0, 4, 0.77, -5.0), Vector3(0.34, 0.32, 0.28), Pal.DENIM, Pal.YELLOW)
	Wares.bucket(to, put.call(1, 4, 0.25), 0.14, 0.24, Wares.COPPER)
	Wares.books(to, put.call(1, 4, 0.45, 180.0), 8, 0.32, dice)
	Wares.box(to, put.call(2, 4, 0.28, 6.0), Vector3(0.4, 0.2, 0.3), Pal.YELLOW, Pal.RED)
	Wares.jar(to, put.call(2, 4, 0.72), 0.12, 0.34, Wares.CANDY[3], dice, Pal.RED)
	Wares.basket(to, put.call(3, 4, 0.3), 0.18, 0.18, Wares.STRAW, [], 0.05, dice, false)
	Wares.tin(to, put.call(3, 4, 0.72), 0.12, 0.32, DOORS, "paw")
	# On the very top.
	Wares.basket(to, put.call(0, 5, 0.4), 0.2, 0.2, Wares.STRAW, Wares.APPLE, 0.05, dice)
	Wares.plant(to, put.call(1, 5, 0.3), 0.42, "tall", Pal.DENIM, dice)
	Wares.milk_can(to, put.call(2, 5, 0.55), 0.14, 0.44)
	Wares.basket(to, put.call(3, 5, 0.45), 0.22, 0.24, Wares.STRAW, [], 0.05, dice, false)
	# A ladder on the shelves, and lamps in front of them.
	ladder(to, Vector3(-0.72, FLOOR_Y, z - 0.75), Vector3(-0.72, 3.0, z - 0.25), 0.36, Building.LOG_END)
	to.rough = 0.006


## The floor of the loft over the front half, on beams, with a railing toward the room.
func _loft_floor(x: float, z0: float) -> void:
	b.part("up")
	var to := b.fine
	var side := STAIRS_SIDE
	b.deck(side, x, z0, LOFT_EDGE, LOFT_Y, Painted.tone(FLOOR, -0.06), 0.28, true)
	b.deck(-x, side, z0, STAIRS_TOP, LOFT_Y, Painted.tone(FLOOR, -0.06), 0.28, true)
	# From below: boards and the beams that carry them.
	var tones := Painted.tones(Building.TIMBER_PALE, 0.05)
	for i in 6:
		var a := lerpf(z0, LOFT_EDGE, i / 6.0)
		var c := lerpf(z0, LOFT_EDGE, (i + 1) / 6.0)
		to.add(Painted.sheet([[Vector3(x, LOFT_Y - 0.06, a), Vector3(side, LOFT_Y - 0.06, a)], [Vector3(x, LOFT_Y - 0.06, c), Vector3(side, LOFT_Y - 0.06, c)]], false, true), Transform3D.IDENTITY, tones[i % 4], 0.7)
	to.add(Painted.sheet([[Vector3(side, LOFT_Y - 0.06, z0), Vector3(-x, LOFT_Y - 0.06, z0)], [Vector3(side, LOFT_Y - 0.06, STAIRS_TOP), Vector3(-x, LOFT_Y - 0.06, STAIRS_TOP)]], false, true), Transform3D.IDENTITY, tones[0], 0.7)
	for i in 5:
		var px := lerpf(-1.98, 3.3, i / 4.0)
		to.add(Painted.bar([Vector3(px, LOFT_Y - 0.13, z0), Vector3(px, LOFT_Y - 0.13, LOFT_EDGE)], 0.12, 0.13, Vector3.UP, 0.02, 0), Transform3D.IDENTITY, Building.TIMBER, 0.8)
	to.add(Painted.bar([Vector3(side - 0.05, LOFT_Y - 0.12, LOFT_EDGE + 0.02), Vector3(0.5, LOFT_Y - 0.13, LOFT_EDGE + 0.02), Vector3(x, LOFT_Y - 0.1, LOFT_EDGE + 0.02)], 0.26, 0.15, Vector3.BACK, 0.03, 1), Transform3D.IDENTITY, Building.TIMBER, 0.9)
	to.add(Painted.bar([Vector3(side, LOFT_Y - 0.12, z0), Vector3(side, LOFT_Y - 0.12, LOFT_EDGE)], 0.22, 0.12, Vector3.LEFT, 0.025, 0), Transform3D.IDENTITY, Building.TIMBER, 0.9)
	to.add(Painted.bar([Vector3(-x, LOFT_Y - 0.12, STAIRS_TOP + 0.01), Vector3(side, LOFT_Y - 0.12, STAIRS_TOP + 0.01)], 0.22, 0.1, Vector3.BACK, 0.025, 0), Transform3D.IDENTITY, Building.TIMBER, 0.9)
	# The post that carries its corner beside the stairs.
	to.add(Painted.bar([Vector3(side + 0.03, FLOOR_Y, LOFT_EDGE + 0.02), Vector3(side + 0.03, LOFT_Y - 0.2, LOFT_EDGE + 0.02)], 0.15, 0.15, Vector3.BACK, 0.025, 0), Transform3D.IDENTITY, Building.TIMBER, 0.9)
	to.add(Painted.bar([Vector3(side + 0.05, LOFT_Y - 0.72, LOFT_EDGE + 0.02), Vector3(side + 0.26, LOFT_Y - 0.42, LOFT_EDGE + 0.02), Vector3(side + 0.56, LOFT_Y - 0.22, LOFT_EDGE + 0.02)], 0.1, 0.09, Vector3.BACK, 0.02, 0), Transform3D.IDENTITY, Building.TIMBER, 0.9)
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(side + 0.03, FLOOR_Y, LOFT_EDGE + 0.02)), 0.09, 2.3, "thing")
	b.solid(Transform3D.IDENTITY, Vector3(x - side, 0.16, LOFT_EDGE - FRONT), Vector3((x + side) * 0.5, LOFT_Y - 0.08, (LOFT_EDGE + FRONT) * 0.5), "floor")
	b.solid(Transform3D.IDENTITY, Vector3(x + side, 0.16, STAIRS_TOP - FRONT), Vector3((side - x) * 0.5, LOFT_Y - 0.08, (STAIRS_TOP + FRONT) * 0.5), "floor")
	# The railing goes round the hole of the stairs and leaves their top free.
	b.railing(Transform3D.IDENTITY, Vector3(side, LOFT_Y, LOFT_EDGE), Vector3(x, LOFT_Y, LOFT_EDGE), 0.5, Building.CORNER, to)
	b.solid(Transform3D.IDENTITY, Vector3(x - side, 0.5, 0.08), Vector3((x + side) * 0.5, LOFT_Y + 0.25, LOFT_EDGE), "thing")
	# Beams across the high room, with lamps.
	for z: float in [0.35, 1.75]:
		to.add(Painted.bar([Vector3(-3.7, 3.12, z), Vector3(0.0, 3.07, z), Vector3(3.7, 3.12, z)], 0.17, 0.19, Vector3.UP, 0.025, 0), Transform3D.IDENTITY, Building.TIMBER, 0.9)
	for it: Array in [[-1.75, 0.35, 0.5], [0.1, 0.35, 0.34], [1.95, 0.35, 0.5]]:
		var hook := Vector3(it[0], 3.0, it[1])
		to.add(Painted.tube([hook, hook - Vector3(0.0, it[2], 0.0)], 0.009, 4, 1), Transform3D.IDENTITY, Building.IRON)
		b.lantern(hook - Vector3(0.0, it[2], 0.0), 1.15, Building.IRON, to)
	Wares.onions(to, Transform3D(Basis.IDENTITY, Vector3(-0.85, 3.0, 0.35)), 8, dice)
	Wares.pan(to, Transform3D(Basis.IDENTITY, Vector3(1.05, 3.0, 0.35)), 0.15)
	Wares.pan(to, Transform3D(Basis.IDENTITY, Vector3(1.4, 3.0, 0.35)), 0.11)
	Wares.basket(to, Transform3D(Basis.IDENTITY, Vector3(2.8, 2.52, 0.35)), 0.2, 0.18, Wares.STRAW, [], 0.05, dice)
	# What is up there: hay, sacks, a trunk.
	for it: Array in [[2.75, -1.55, 0.62, 0.42], [2.15, -1.7, 0.5, 0.3], [3.1, -1.05, 0.4, 0.26]]:
		var bale := Transform3D(Basis(Vector3.UP, float(it[0])), Vector3(it[0], LOFT_Y, it[1]))
		to.add(Painted.lathe([Vector2(1.0, 0.0), Vector2(1.02, 0.12), Vector2(0.9, 0.42), Vector2(0.66, 0.7), Vector2(0.36, 0.92), Vector2(0.0, 1.0)], 11), Transform3D(bale.basis.scaled_local(Vector3(float(it[2]), float(it[3]), float(it[2]) * 0.8)), bale.origin), HAY)
		for k in 9:
			var a := k * 2.4
			to.add(Building.tuft_shape(), Transform3D(Basis.from_euler(Vector3(sin(a) * 0.7, a, cos(a) * 0.7)).scaled(Vector3.ONE * 0.16), bale.origin + Vector3(sin(a) * float(it[2]) * 0.75, float(it[3]) * 0.75, cos(a) * float(it[2]) * 0.6)), [HAY, Wares.STRAW][k % 2])
	Wares.sack(to, Transform3D(Basis.IDENTITY, Vector3(1.35, LOFT_Y, -1.72)), 0.2, 0.46, Wares.JUTE, [], 0.03, dice, "fish")
	Wares.sack(to, Transform3D(Basis(Vector3.UP, 0.6), Vector3(-1.02, LOFT_Y, -1.8)), 0.2, 0.44, Wares.LINEN, [], 0.03, dice)
	Wares.crate(to, Transform3D(Basis(Vector3.UP, 0.12), Vector3(-1.55, LOFT_Y, -1.78)), Vector3(0.56, 0.38, 0.42), Building.TIMBER_PALE, [], 0.06, dice)


## Stairs up the left wall (for somebody who comes in: the right one) to the loft.
func _stairs(x: float) -> void:
	b.part("left")
	var to := b.fine
	var low := Vector3(STAIRS_SIDE - 0.5, FLOOR_Y, STAIRS_FOOT)
	var high := Vector3(STAIRS_SIDE - 0.5, LOFT_Y, STAIRS_TOP)
	var many := 11
	var wood := Building.TIMBER_PALE
	for i in many:
		var t := (i + 1.0) / many
		var p := low.lerp(high, t)
		to.put(Painted.block(Vector3(0.88, 0.05, 0.27), 0.015), p + Vector3(0.0, -0.025, 0.11), Painted.tone(wood, 0.05 * (i % 2)), Vector3.ZERO, 1.0, 0.9)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.bar([low + Vector3(s * 0.45, -0.02, 0.2), high + Vector3(s * 0.45, -0.14, -0.02)], 0.26, 0.06, Vector3.RIGHT, 0.018), Transform3D.IDENTITY, Building.TIMBER, 0.9)
	var rail_a := low + Vector3(0.45, 0.52, 0.12)
	var rail_b := high + Vector3(0.45, 0.52, 0.0)
	to.add(Painted.bar([rail_a, rail_b], 0.07, 0.06, Vector3.UP, 0.016), Transform3D.IDENTITY, Building.CORNER)
	for i in 6:
		var p := rail_a.lerp(rail_b, i / 5.0)
		to.add(Painted.tube([p - Vector3(0.0, 0.56, 0.0), p], 0.02, 5, 1), Transform3D.IDENTITY, Building.CORNER)
	to.put(Painted.ball(0.06, 8, 5), rail_a + Vector3(0.0, 0.05, 0.03), Pal.RED)
	# What she walks on: a slope that ends exactly at the edge of the loft.
	var foot := low + Vector3(0.0, 0.0, 0.12)
	var head := high + Vector3(0.0, 0.0, 0.02)
	var ramp := Transform3D(Basis(Vector3.RIGHT, atan2(head.y - foot.y, foot.z - head.z)), (foot + head) * 0.5)
	var long := foot.distance_to(head)
	b.solid(ramp, Vector3(0.92, 0.16, long + 0.1), Vector3(0.0, -0.08, 0.05), "floor")
	b.solid(ramp, Vector3(0.06, 0.55, long - 0.15), Vector3(0.47, 0.25, 0.05), "thing")
	# Under the stairs: what did not fit elsewhere.
	Wares.barrel(to, Transform3D(Basis.IDENTITY, Vector3(-x + 0.34, FLOOR_Y, -0.22)), 0.24, 0.6, wood, "apples", dice)
	Wares.sack(to, Transform3D(Basis.IDENTITY, Vector3(-x + 0.36, FLOOR_Y, 0.24)), 0.18, 0.36, Wares.JUTE, [], 0.03, dice, "star")


## The corners at the front: things for a home to one side, a stove and rods to the other.
func _corners(x: float, z0: float) -> void:
	var to := b.fine
	b.part("front")
	# The shop window: a broad shelf inside it.
	to.add(Painted.block(Vector3(1.72, 0.05, 0.42), 0.015), Transform3D(Basis.IDENTITY, Vector3(2.52, 0.925, z0 + 0.2)), Building.TIMBER_PALE, 0.9)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.bar([Vector3(2.52 + s * 0.66, 0.62, z0 + 0.03), Vector3(2.52 + s * 0.66, 0.89, z0 + 0.32)], 0.06, 0.05, Vector3.RIGHT, 0.014), Transform3D.IDENTITY, Building.TIMBER)
	Wares.globe(to, Transform3D(Basis.IDENTITY, Vector3(2.98, 0.95, z0 + 0.18)), 0.12)
	Wares.teapot(to, Transform3D(Basis.IDENTITY, Vector3(1.86, 0.95, z0 + 0.16)), 0.09, Pal.YELLOW, 20.0)
	b.solid(Transform3D.IDENTITY, Vector3(1.72, 0.5, 0.42), Vector3(2.52, 0.72, z0 + 0.2), "thing")
	b.part("right")
	Wares.floor_lamp(to, Transform3D(Basis.IDENTITY, Vector3(x - 0.35, FLOOR_Y, z0 + 0.42)), 1.45)
	Wares.chair(to, Transform3D(Basis(Vector3.UP, -0.9), Vector3(x - 0.9, FLOOR_Y, z0 + 0.6)))
	Wares.plant(to, Transform3D(Basis.IDENTITY, Vector3(x - 0.34, FLOOR_Y, z0 + 1.15)), 0.85, "tall", Pal.DENIM, dice)
	b.solid(Transform3D.IDENTITY, Vector3(1.0, 0.8, 1.3), Vector3(x - 0.42, FLOOR_Y + 0.4, z0 + 0.72), "thing")
	for i in 3:
		Wares.rug_roll(to, Transform3D(Basis.from_euler(Vector3(0.0, i * 0.7, 0.12)), Vector3(x - 0.26, FLOOR_Y, -0.02 + i * 0.24)), 1.15 - i * 0.12, 0.1, [Pal.RED, [Color("e7b04a"), Color("b98434")], DOORS][i])
	b.solid(Transform3D.IDENTITY, Vector3(0.45, 1.1, 0.75), Vector3(x - 0.2, FLOOR_Y + 0.55, 0.2), "thing")
	b.part("left")
	# The rods stand in a rack by the window.
	var rack := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-x + 0.02, FLOOR_Y, z0 + 0.9))
	for y: float in [0.28, 1.12]:
		to.add(Painted.bar([Vector3(-0.62, y, -0.1), Vector3(0.62, y, -0.1)], 0.07, 0.09, Vector3.FORWARD, 0.015), rack, Building.TIMBER, 0.8)
	for i in 5:
		var px := (i - 2) * 0.24
		var tall := 1.5 + 0.12 * (i % 3)
		to.add(Painted.tube([Vector3(px, 0.02, -0.2), Vector3(px, 0.3, -0.18), Vector3(px, 1.1, -0.16), Vector3(px + 0.02, tall, -0.13)], [0.02, 0.018, 0.011, 0.005], 5, 1), rack, [Building.TIMBER_PALE, Pal.RED, DOORS, Building.LOG_END, Pal.DENIM][i])
		to.add(Painted.tube([Vector3(px, 0.08, -0.2), Vector3(px, 0.3, -0.18)], 0.027, 6, 1), rack, Building.LOG_END)
		to.add(Painted.lathe([Vector2(0.0, -0.022), Vector2(0.05, -0.022), Vector2(0.05, 0.022), Vector2(0.0, 0.022)], 9), b.shift(rack, px + 0.03, 0.42, 0.2, Vector3(0.0, 0.0, 90.0)), Building.GILT)
	b.solid(rack, Vector3(1.3, 1.3, 0.24), Vector3(0.0, 0.65, -0.12), "thing")
