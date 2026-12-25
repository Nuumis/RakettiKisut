extends "res://scripts/shop_house.gd"
## Piilo: the second-hand shop for children's clothes on the mushroom planet, which Santtu and Jenni keep. There is a real one,
## and this is laid out like it. Coming in by the door one has the L-shaped counter at the left hand, with its pink front and
## the navy wave; behind it white slats, and further on the painted wall, which turns aside to the shut door of the back
## room, with toys for sale before it. Three long rows of clothes stand across the room, with a white board at each end:
## books on the side of the till, mittens on the side of the play corner. The street wall steps back beside the door: there
## are the three windows, and under them the sofa. At the far end the children play, and an open way leads from there to the
## little kitchen, with the toilet (shut) and the table for changing babies. On the roof sits the mouse of the shop.
##
## The house is in metres of its own: x to the left hand of one who comes in, z to the back. What is in it is drawn by
## piilo_things.gd. She sells clothes she does not need and buys others (second_hand.gd). Santtu and Jenni have work for her
## (piilo_quest.gd). And "piilo" is a hiding place: a toy mouse hides somewhere in the shop, and hides again when found.

const Wares := preload("res://scripts/wares.gd")
const Sweets := preload("res://scripts/sweets.gd")
const Wear := preload("res://scripts/shop_wear.gd")
const Touchable := preload("res://scripts/touchable.gd")
const Puffs := preload("res://scripts/puffs.gd")
const CatPerson := preload("res://scripts/cat_person.gd")
const StoryCat := preload("res://scripts/story_cat.gd")
const SecondHand := preload("res://scripts/second_hand.gd")
const Things := preload("res://scripts/piilo_things.gd")
const SmallSlide := preload("res://scripts/small_slide.gd")

const AQUA := Things.AQUA
const AQUA_DEEP := Things.AQUA_DEEP
const BLUSH := Things.BLUSH
const CHEEK := Things.CHEEK
const NAVY := Things.NAVY
const MUSTARD := Things.MUSTARD
const PAPER := Things.PAPER
const METAL := Things.METAL
const PINE := Things.PINE
const MOSS := Things.MOSS
const MINT := Things.MINT
const SLIT := [Color("ddd8c8"), Color("b9b3a4")]
const FLOOR := [Color("e3bb82"), Color("b68b59")]
const SLATE := [Color("66687a"), Color("4a4b5e")]
const LILAC := [Color("dcb9cc"), Color("b48ea9")]
const DUSK := [Color("a9b6c4"), Color("8492a6")]
const GLOW := [Color("fff0bd")]

## The planet it stands on is smaller than home.
const ROUND := 40.0
const FLOOR_Y := 0.3
const CEIL := 2.95
const TOP := 3.7
## The big box of its outer walls ...
const W := 12.2
const FRONT := -4.1
const BACK := 4.2
const MID := (FRONT + BACK) * 0.5
## ... of which the street wall steps back to WIN on this side of STEP: there one stands dry before the windows.
const STEP := 1.1
const WIN := -2.9
## Where the walls are inside. The painted wall turns aside from TURN to END, and hides the back room.
const X := 5.9
const Z := 4.0
const TURN := Vector2(5.9, 1.5)
const END := Vector2(3.1, 4.0)
const DOOR := 2.5
## The shut door of the back room.
const STAFF := 2.5
## The kitchen beside the play corner, its outer walls, and the open way to it (z).
const SIDE := Rect2(-8.6, -2.4, 2.5, 4.5)
const SIDE_CEIL := 2.5
const GAP := 0.55
## The toilet in its corner: shut.
const WC := Rect2(-8.4, 0.72, 1.3, 1.2)

## The three rows of clothes: how far back each is, and how high its rail is. The first has the smallest clothes.
const ROWS := [[-0.75, 1.10], [0.85, 1.24], [2.45, 1.34]]
const ROW_X := Vector2(-3.35, 1.25)
## Each row has a place for each of the four hues, the red ones nearest the till.
const PLACES := 4
const EACH := (ROW_X.y - ROW_X.x) / PLACES
## How high over the rail the sign of a place is.
const SIGN_UP := 0.27
const RAIL_HIGH := 1.24   # of the rail by the painted wall
const COUNTER := 4.05
const COUNTER_Z := Vector2(-3.0, -0.45)
const COUNTER_TOP := FLOOR_Y + 0.785
## Where the box stands on the counter while it is being packed.
const PACK_AT := Vector3(4.32, COUNTER_TOP, -1.22)
## Where the toy mouse may hide: place, which way it looks (degrees; 180 is toward the back).
const HIDES := [[Vector3(1.62, FLOOR_Y, -2.4), 200.0], [Vector3(-3.72, FLOOR_Y, 0.85), 90.0], [Vector3(3.72, FLOOR_Y, -3.5), 60.0], [Vector3(-5.05, FLOOR_Y, 3.62), 20.0], [Vector3(1.75, FLOOR_Y, 3.62), 10.0],
		[Vector3(-8.1, FLOOR_Y, -1.47), 250.0], [Vector3(-6.4, FLOOR_Y, 1.5), 20.0], [Vector3(-3.8, FLOOR_Y, -2.4), 170.0], [Vector3(5.45, FLOOR_Y, 0.0), 60.0]]

var dice := RandomNumberGenerator.new()
var jenni: CatPerson
var santtu: CatPerson
var santtu_cat: StoryCat
var jenni_cat: StoryCat
## The quest hangs clothes here: a node for each place, row by row.
var hung: Array[Node3D] = []
## What the button does at the counter instead of opening the shop, while Santtu's job needs it: [word, what is called].
var at_the_counter: Array = []
## True when it stands there with all that is in it.
var done := false
## How often she has found the mouse.
var found := 0
var mouse: Node3D
var hide_at := 0

var _wave: Node3D            # the screen and the till on the counter
var _mouse_word: Touchable
var _hop := -1.0
var _hers: Node3D
var _shown_hers := []


func _init() -> void:
	plot = Rect2(-8.9, -5.7, 15.3, 10.2)


## It is built piece by piece while she flies here, so that the rocket does not stop for a moment.
func _ready() -> void:
	add_to_group("interactable")
	add_to_group("keep_clear")
	_title = Items.SHOPS[kind]["title"]
	_gone.resize(8)
	set_process(false)
	await _build()
	set_meta("radius", plot.size.length() * 0.5 + 0.5)
	await _rest()
	_put_up()
	b = null
	done = true
	set_process(true)


func _rest() -> void:
	if world != null:
		await world.rest()


func _build() -> void:
	dice.seed = 12
	b = Building.new(11)
	b.crook = Vector4(0.005, 0.002, -0.002, 0.0015)
	bouncy = 0.9
	b.room(W, BACK - FRONT, FLOOR_Y, TOP, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, MID)))
	for piece: Callable in [_shell, _street_side, _front, _mouse_on_the_roof, _kitchen_house, _inside, _mural, _counter, _rows, _coats, _toys_for_sale, _sofa, _play_corner, _play_wall, _hills, _kitchen]:
		piece.call()
		await _rest()
	_people()
	_hiding()
	spots = [Vector3(COUNTER - 0.55, 0.4, -1.75)]
	room = AABB(Vector3(-6.1, 0.0, FRONT), Vector3(W, CEIL, BACK - FRONT))
	porches = [AABB(Vector3(-6.4, -0.7, FRONT - 1.3), Vector3(12.8, 3.4, 1.35)), AABB(Vector3(-6.1, 0.0, FRONT), Vector3(STEP + 6.1, CEIL, WIN - FRONT + 0.05))]
	yard = [Vector2(-8.7, -4.6), Vector2(6.2, -4.6)]
	cuts.append([Vector3.UP, CEIL - 0.1, [Building.PART["roof"]], []])
	door_bell(Vector3(DOOR, 2.42, FRONT + 0.2))
	lamps = [[Vector3(3.4, 2.4, -0.8), 4.2], [Vector3(-0.9, 2.4, 0.8), 4.0], [Vector3(-4.6, 2.4, 0.2), 3.6], [Vector3(-7.2, 2.1, -0.5), 2.3]]


# ------------------------------------------------------------ inside, outside, and seeing in

## Is this place in the shop (1), in the kitchen (2), before the windows (3) or outside (0)? `more`: so much further in.
static func where(at: Vector3, more := 0.0) -> int:
	if at.x > SIDE.position.x + more and at.x < -6.1 and at.z > SIDE.position.y + more and at.z < SIDE.end.y - more:
		return 2
	if at.x < -6.1 or at.x > 6.1 - more or at.z < FRONT + more or at.z > BACK - more:
		return 0
	return 3 if at.x < STEP + more and at.z < WIN + more else 1


func _within(at: Vector3) -> bool:
	return at.y > 0.0 and at.y < CEIL and where(at, 0.0 if inside else 0.25) in [1, 2]


## How far beyond the painted wall that turns aside a place is.
static func _behind_the_turn(at: Vector3) -> float:
	var way := (END - TURN).normalized()
	return (Vector2(at.x, at.z) - TURN).dot(Vector2(-way.y, way.x) * -1.0)


## True if the toilet stands between two places.
static func _past_the_toilet(eye: Vector3, at: Vector3) -> bool:
	return AABB(Vector3(WC.position.x, -9.0, WC.position.y), Vector3(WC.size.x, 18.0, WC.size.y)).grow(0.06).intersects_segment(eye, at) != null


## What stands on the counter steps aside, as the walls do, when it is between the camera and her.
func _see_in(delta: float, at: Vector3, eye: Vector3, through: bool) -> void:
	super(delta, at, eye, through)
	var screen := AABB(Vector3(COUNTER - 0.05, FLOOR_Y + 0.72, COUNTER_Z.x - 0.05), Vector3(0.75, 0.55, 1.20)).grow(0.0 if _wave.visible else 0.08)
	_wave.visible = not (through and eye.x > COUNTER and (screen.intersects_segment(eye, at) or screen.intersects_segment(eye, at + Vector3(0.0, 0.4, 0.0))))


## The house is no simple box: so it says itself which of its walls are between the camera and her.
func _more_cuts(want: Array, at: Vector3, eye: Vector3) -> void:
	var she := where(at)
	var cam := where(eye)
	var goes := func(side: String, yes: bool) -> void:
		if yes:
			want[Building.PART[side]] = 1.0
	# (A wall that has gone comes back only when the camera is a little further in.)
	var near := func(side: String) -> float: return 0.12 if _gone[Building.PART[side]] > 0.5 else 0.0
	var front := func(p: Vector3, more := 0.0) -> bool: return p.z < FRONT + 0.2 + more or p.x < STEP + 0.2 and p.z < WIN + 0.2 + more
	goes.call("front", front.call(eye, near.call("front")) != front.call(at) or she == 3 and eye.z < FRONT)
	goes.call("back", (eye.z > Z - near.call("back")) != (at.z > Z))
	goes.call("right", (eye.x > X - near.call("right") or _behind_the_turn(eye) > -0.05 - near.call("right")) != (at.x > X))
	goes.call("left", (eye.x < -X + near.call("left")) != (at.x < -6.0))
	var beside := eye.x < -6.1 and cam != 2
	if she == 2:
		goes.call("up", eye.x < SIDE.position.x + 0.2 + near.call("up") or eye.z < SIDE.position.y + 0.2 + near.call("up"))
		goes.call("porch", eye.z > SIDE.end.y - 0.2 - near.call("porch") or _past_the_toilet(eye, at))
		goes.call("left", eye.x > -X)
	elif she > 0 and beside or she == 0 and cam == 2:
		goes.call("up", true)
		goes.call("porch", true)
	elif cam == 2:
		goes.call("porch", _past_the_toilet(eye, at))
	goes.call("roof", eye.x < -6.0 and eye.y > SIDE_CEIL - 0.1 or she == 3 and eye.z < FRONT and eye.y > 2.4)


# ------------------------------------------------------------ helpers

## A frame on a wall seen from inside: its -Z looks into the room, its +x is at the left hand of one who looks at it.
## `along`: x or z in the house; on "turn", the painted wall that turns aside, metres from its middle toward the till.
func _in(side: String, along: float, up: float) -> Transform3D:
	match side:
		"back": return Transform3D(Basis.IDENTITY, Vector3(along, up, Z))
		"right": return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(X, up, along))
		"left": return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-X, up, along))
		"window": return Transform3D(Basis(Vector3.UP, PI), Vector3(along, up, WIN + 0.2))
		"turn":
			var way := (TURN - END).normalized()
			var middle := (TURN + END) * 0.5 + way * along
			return Transform3D(Basis(Vector3(way.x, 0.0, way.y), Vector3.UP, Vector3(way.x, 0.0, way.y).cross(Vector3.UP)), Vector3(middle.x, up, middle.y))
		"side_front": return Transform3D(Basis(Vector3.UP, PI), Vector3(along, up, SIDE.position.y + 0.2))
		"side_left": return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(SIDE.position.x + 0.2, up, along))
		"side_back": return Transform3D(Basis.IDENTITY, Vector3(along, up, SIDE.end.y - 0.2))
	return Transform3D(Basis(Vector3.UP, PI), Vector3(along, up, FRONT + 0.2))


## White slats: thin dark lines on a wall from one place to another along it.
func _slats(side: String, from: float, to: float, low := FLOOR_Y + 0.2, high := CEIL - 0.05) -> void:
	var y := FLOOR_Y + 0.2
	while y < high:
		if y >= low - 0.01:
			b.inner.add(Painted.block(Vector3(absf(to - from), 0.014, 0.012), 0.0), _in(side, (from + to) * 0.5, y), SLIT)
		y += 0.2


## A straight piece of wood on a wall from a to c (x and y in `frame`).
static func _beam(to: Painted, frame: Transform3D, a: Vector2, c: Vector2, wide: float, thick: float, colors: Array, forward := 0.0) -> void:
	var long := a.distance_to(c)
	var mid := (a + c) * 0.5
	to.add(Painted.block(Vector3(long, wide, thick), 0.006), Building.shift(frame, mid.x, mid.y, forward + thick * 0.5) * Transform3D(Basis(Vector3.BACK, (c - a).angle()), Vector3.ZERO), colors)


## A shelf on a wall with a wavy lower edge, `wide` metres long; `at` is the middle of its top edge at the wall.
static func _wave_shelf(to: Painted, at: Transform3D, wide: float, colors: Array) -> void:
	to.add(Painted.block(Vector3(wide, 0.022, 0.15), 0.004), at.translated_local(Vector3(0.0, -0.011, -0.075)), colors)
	var edge := [Vector2(-wide * 0.5, 0.0)]
	var many := roundi(wide / 0.13)
	for i in many * 6 + 1:
		var t := float(i) / (many * 6)
		edge.append(Vector2(lerpf(-wide * 0.5, wide * 0.5, t), -0.045 - 0.035 * absf(sin(t * many * PI))))
	edge.append(Vector2(wide * 0.5, 0.0))
	to.add(Painted.relief(edge, 0.02, 0.003), at.translated_local(Vector3(0.0, 0.0, -0.13)), colors)


## How high the ground really is at a place beside the house.
func _low(x: float, z: float) -> float:
	if world == null:
		return Building.ground(x, z, ROUND)
	return (transform.affine_inverse() * world.planet.ground_point((transform * Vector3(x, 0.0, z)).normalized())).y


# ------------------------------------------------------------ the house from outside

func _shell() -> void:
	var door := b.hole("front", DOOR, FLOOR_Y, 1.9, 2.12, 0.35)
	var arch := b.hole("front", -2.45, FLOOR_Y, 6.6, 2.32, 0.1)
	b.hole("left", GAP - MID, FLOOR_Y, 1.6, 2.1, 0.3)
	b.foot(Building.STONE_WARM, 1.1, 0.07)
	b.walls("clap", PAPER, PAPER)
	b.hip_roof(6.5, AQUA_DEEP, 6.9, {"over": 0.4, "bell": 0.3, "sag": 0.08, "curl": 0.18, "each": 0.52, "rows": 10, "rafters": false, "ridge": NAVY})
	b.part("front")
	b.casing(b.on("front"), door, 0.16, 0.1, MUSTARD, false)
	b.casing(b.on("front"), arch, 0.12, 0.08, NAVY, false)
	b.solid_walls(0.24, 0.85)
	# Behind the house: the door where clothes are brought in, and what has just come.
	b.part("back")
	var at := b.shift(b.on("back"), -STAFF, 0.0)
	b.out.add(Painted.block(Vector3(1.14, 2.1, 0.06), 0.015), b.shift(at, 0.0, FLOOR_Y + 1.02, 0.03), NAVY)
	b.out.add(Painted.block(Vector3(0.94, 1.96, 0.06), 0.02), b.shift(at, 0.0, FLOOR_Y + 0.98, 0.06), MUSTARD)
	b.out.add(Painted.ball(0.045, 8, 5), b.shift(at, 0.34, FLOOR_Y + 0.92, 0.13), METAL)
	b.out.add(Painted.block(Vector3(1.4, 0.7, 0.7), 0.04), b.shift(at, 0.0, FLOOR_Y - 0.38, 0.35), Building.STONE_WARM)
	b.solid(at, Vector3(1.4, 0.7, 0.7), Vector3(0.0, FLOOR_Y - 0.38, -0.35), "floor")
	_mouse_face_on("back", 1.6, 1.8, 0.62)
	for it: Array in [[-0.95, 0.52, CHEEK], [-1.6, 0.46, MUSTARD], [-1.0, 0.40, AQUA_DEEP]]:
		var up := 0.0 if it[1] != 0.40 else 0.38
		Things.parcel(b.out, Transform3D(Basis(Vector3.UP, 0.2 * float(it[1]) * 5.0), Vector3(STAFF + it[0], _low(STAFF + it[0], BACK + 0.5) + up, BACK + 0.5)), it[1], it[2])
	b.solid(Transform3D.IDENTITY, Vector3(1.2, 0.8, 0.5), Vector3(STAFF - 1.3, 0.0, BACK + 0.5), "thing")
	# Blobs on the wall toward her house.
	b.part("right")
	var side := b.on("right")
	b.out.add(Painted.relief(Things.cloud(Vector2(0.72, 0.5), 5, 0.12), 0.03, 0.01), b.shift(side, -1.6, 1.6, 0.05), MUSTARD)
	b.out.add(Painted.relief(Things.cloud(Vector2(0.52, 0.6), 3, 0.14, 1.0), 0.03, 0.01), b.shift(side, 0.6, 2.4, 0.05), CHEEK)
	b.out.add(Painted.relief(Things.cloud(Vector2(0.6, 0.42), 4, 0.12, 0.4), 0.03, 0.01), b.shift(side, 2.2, 1.35, 0.05), AQUA_DEEP)
	b.out.add(Painted.tube([Vector3(-0.3, 0.9, -0.07), Vector3(-0.05, 1.15, -0.07), Vector3(-0.25, 1.4, -0.07), Vector3(0.0, 1.65, -0.07)], 0.035, 5, 3), side, NAVY)


func _mouse_face_on(side: String, along: float, up: float, r: float) -> void:
	Things.mouse_face(b.out, b.shift(b.on(side), along, up, 0.05), r)


## The wall that stands back, with its three windows, and the short one that leads to it beside the door.
func _street_side() -> void:
	b.beside(func() -> void:
		var wide := STEP + 0.2 + 6.1
		var mid := (STEP + 0.2 - 6.1) * 0.5
		b.room(wide, 3.0, FLOOR_Y, CEIL + 0.05, Transform3D(Basis.IDENTITY, Vector3(mid, 0.0, WIN + 1.5)))
		var panes := []
		for x: float in [-0.35, -2.5, -4.65]:
			panes.append(b.hole("front", x - mid, 0.98, 1.72, 1.42, 0.12))
		b.only_part = Building.PART["front"]
		b.wall("front", "clap", PAPER, PAPER)
		b.inside("front", PAPER, 0.0)
		for it: Dictionary in panes:
			b.window(it, [], NAVY, {"through": true, "down": 1, "across": 0})
		b.solid_walls(0.24, 0.8, ["front"])
		b.room(3.0, WIN + 0.2 - FRONT, FLOOR_Y, CEIL + 0.05, Transform3D(Basis.IDENTITY, Vector3(STEP + 1.5, 0.0, (WIN + 0.2 + FRONT) * 0.5)))
		b.wall("left", "clap", PAPER, PAPER)
		b.inside("left", PAPER, 0.0)
		b.solid_walls(0.24, 0.8, ["left"])
		b.only_part = -1)
	b.part("middle")
	b.deck(-6.05, STEP + 0.05, FRONT + 0.02, WIN + 0.05, FLOOR_Y, Building.STONE_WARM, 0.3, true)
	# A little of the shop stands outside under the roof: a rail, flowers, a bench to wait on.
	b.part("front")
	Wear.rail(b.out, Transform3D.IDENTITY, Vector3(-3.05, 1.2, WIN - 0.42), Vector3(-4.0, 1.2, WIN - 0.42), dice, ["coat", "dress", "knit"], [Things.HUES[1][0], Things.HUES[3][1], Things.HUES[0][1], Things.HUES[2][1]], 0.2, METAL)
	for x: float in [-3.05, -4.0]:
		b.out.add(Painted.tube([Vector3(x, FLOOR_Y, WIN - 0.42), Vector3(x, 1.2, WIN - 0.42)], 0.018, 6, 1), Transform3D.IDENTITY, METAL)
		b.out.add(Painted.block(Vector3(0.05, 0.03, 0.42), 0.008), Transform3D(Basis.IDENTITY, Vector3(x, FLOOR_Y + 0.015, WIN - 0.42)), METAL)
	b.solid(Transform3D.IDENTITY, Vector3(1.05, 1.1, 0.4), Vector3(-3.52, 0.85, WIN - 0.40), "thing")
	for it: Array in [[-5.65, 0.42], [0.72, 0.4], [-1.45, 0.36]]:
		var there := Vector3(it[0], FLOOR_Y, WIN - 0.32)
		Wares.barrel(b.out, Transform3D(Basis.IDENTITY, there), 0.24, it[1], NAVY, "", dice)
		b.greens(Transform3D(Basis.IDENTITY, there + Vector3(0.0, float(it[1]) + 0.02, 0.0)), 0.42, 0.38, [1, 2, 3], 0.3)
		b.solid_post(Transform3D(Basis.IDENTITY, there), 0.26, float(it[1]) + 0.1, "thing")


func _front() -> void:
	b.part("front")
	var at := b.on("front")
	b.awning(b.shift(at, 0.0, 2.72, 0.02), 11.7, 0.98, 0.42, [CHEEK, PAPER], 25, 0.2, METAL)
	b.solid(at, Vector3(11.7, 0.1, 1.05), Vector3(0.0, 2.44, -0.5), "tent")
	# The board with the name over it.
	var board := b.shift(at, 0.0, 3.2, 0.12)
	b.out.add(Painted.plate(Things.cloud(Vector2(1.72, 0.47), 2, 0.05), 0.08, 0.02), board, NAVY)
	b.out.add(Painted.relief(Things.cloud(Vector2(1.62, 0.39), 2, 0.05), 0.03, 0.01), b.shift(board, 0.0, 0.0, 0.04), AQUA)
	Things.name_sign(b.out, b.shift(board, 0.0, -0.13, 0.075), 0.44, GLOW)
	# Round steps down the round ground: to the door, and to the windows.
	b.part("middle")
	_round_steps(DOOR, [AQUA_DEEP, CHEEK, MUSTARD, PAPER])
	_round_steps(-2.45, [NAVY, AQUA_DEEP, AQUA, PAPER])
	b.out.put(Painted.block(Vector3(2.2, 0.16, 0.5), 0.03), Vector3(DOOR, FLOOR_Y - 0.085, FRONT - 0.14), Building.STONE_WARM)
	b.solid(Transform3D.IDENTITY, Vector3(2.2, 0.4, 0.5), Vector3(DOOR, FLOOR_Y - 0.2, FRONT - 0.12), "floor")
	b.out.put(Painted.block(Vector3(6.6, 0.16, 0.5), 0.03), Vector3(-2.45, FLOOR_Y - 0.085, FRONT - 0.14), Building.STONE_WARM)
	b.solid(Transform3D.IDENTITY, Vector3(6.6, 0.4, 0.5), Vector3(-2.45, FLOOR_Y - 0.2, FRONT - 0.12), "floor")
	# Round stones lead from the landing place to the door.
	var hues := [CHEEK, AQUA, MUSTARD, PAPER, NAVY]
	for i in 5:
		var p := Vector2(DOOR - 0.10 * i * i - 0.1 + 0.3 * (i % 2), FRONT - 4.05 - i * 1.0)
		var up := (Vector3(p.x, _low(p.x, p.y) + ROUND, p.y)).normalized()   # (they lie along the round ground)
		b.out.add(Painted.lathe([Vector2(0.36, -0.1), Vector2(0.37, 0.02), Vector2(0.33, 0.045), Vector2(0.0, 0.05)], 16), Transform3D(Basis(Quaternion(Vector3.UP, up)), Vector3(p.x, _low(p.x, p.y), p.y)), hues[i % 5])
	# Tubs of flowers beside the way in.
	for it: Array in [[1.12, 0.42], [3.9, 0.38], [5.6, 0.46]]:
		var low := _low(it[0], FRONT - 0.42)
		Wares.barrel(b.out, Transform3D(Basis.IDENTITY, Vector3(it[0], low, FRONT - 0.42)), 0.25, it[1], NAVY, "", dice)
		b.greens(Transform3D(Basis.IDENTITY, Vector3(it[0], low + float(it[1]) + 0.02, FRONT - 0.42)), 0.42, 0.38, [1, 2, 3], 0.3)
		b.solid_post(Transform3D(Basis.IDENTITY, Vector3(it[0], low, FRONT - 0.42)), 0.27, float(it[1]) + 0.1, "thing")


func _round_steps(x: float, hues: Array) -> void:
	var k := 0
	for it: Array in [[2.5, -0.26], [2.04, -0.10], [1.6, 0.06], [1.17, 0.225]]:
		var r: float = it[0]
		b.out.add(Painted.lathe([Vector2(r - 0.02, -0.95), Vector2(r, float(it[1]) - 0.05), Vector2(r - 0.05, it[1]), Vector2(0.0, it[1])], 30), Transform3D(Basis.IDENTITY, Vector3(x, 0.0, FRONT - 1.0)), hues[k])
		k += 1
	b.solid_mound(Transform3D(Basis.IDENTITY, Vector3(x, -0.12, FRONT - 1.0)), 2.75, 1.14, 0.345, "floor", ROUND)


## The mouse of Piilo looks out over the roof; one sees its ears from far away.
func _mouse_on_the_roof() -> void:
	b.part("roof")
	var at := b.shift(b.on("front"), 0.0, 4.72, 0.02)
	for s: float in [-1.0, 1.0]:
		b.both(Painted.plate(Painted.round_edge(0.52, 20), 0.2, 0.03), b.shift(at, s * 0.78, 0.78, -0.1), NAVY)
	b.both(Painted.plate(Things.cloud(Vector2(1.18, 1.03), 2, 0.02), 0.22, 0.03), b.shift(at, 0.0, 0.0, -0.1), NAVY)
	Things.mouse_face(b.out, b.shift(at, 0.0, 0.0, 0.0), 1.04, 0.05)
	b.solid(at, Vector3(2.2, 1.9, 0.25), Vector3(0.0, 0.1, 0.1), "wall")


## The small house at the side, with the kitchen in it.
func _kitchen_house() -> void:
	b.beside(func() -> void:
		var mid := SIDE.get_center()
		b.room(SIDE.size.x, SIDE.size.y, FLOOR_Y, 2.7, Transform3D(Basis.IDENTITY, Vector3(mid.x, 0.0, mid.y)))
		var pane := b.hole("left", -0.45 - mid.y, 1.32, 1.0, 0.78, 0.3)
		b.foot(Building.STONE_WARM, 1.5, 0.06, ["back", "left", "front"])
		for it: Array in [["back", "porch"], ["left", "up"], ["front", "up"]]:
			b.only_part = Building.PART[it[1]]
			b.wall(it[0], "clap", BLUSH, PAPER)
			b.inside(it[0], PAPER, 0.0)
		b.only_part = Building.PART["up"]
		b.window(pane, [], NAVY, {"through": true, "down": 1, "across": 0})
		b.only_part = -1
		b.solid_walls(0.24, 0.8, ["back", "left", "front"])
		# (The roof begins behind the wall of the shop, eaves and all.)
		b.room(SIDE.size.x - 0.44, SIDE.size.y, FLOOR_Y, 2.7, Transform3D(Basis.IDENTITY, Vector3(mid.x - 0.22, 0.0, mid.y)))
		b.hip_roof(3.45, AQUA_DEEP, 0.2, {"over": 0.24, "bell": 0.16, "each": 0.5, "rows": 5, "rafters": false, "ridge": NAVY}))
	b.part("roof")
	b.fine.add(Painted.sheet([[Vector3(SIDE.position.x + 0.1, SIDE_CEIL, SIDE.position.y + 0.1), Vector3(-6.05, SIDE_CEIL, SIDE.position.y + 0.1)], [Vector3(SIDE.position.x + 0.1, SIDE_CEIL, SIDE.end.y - 0.1), Vector3(-6.05, SIDE_CEIL, SIDE.end.y - 0.1)]]), Transform3D.IDENTITY, PAPER)
	b.part("middle")
	b.deck(SIDE.position.x + 0.1, -6.0, SIDE.position.y + 0.1, SIDE.end.y - 0.1, FLOOR_Y, FLOOR, 0.24, true)


# ------------------------------------------------------------ the shop inside

func _inside() -> void:
	var to := b.fine
	b.part("middle")
	b.deck(-6.1, 6.1, WIN, BACK - 0.1, FLOOR_Y, FLOOR, 0.24, true)
	b.deck(STEP + 0.1, 6.1, FRONT + 0.04, WIN, FLOOR_Y, FLOOR, 0.24, true)
	for side: String in ["front", "left", "right", "back"]:
		b.inside(side, PAPER, 0.0)
	# The painted wall that turns aside.
	b.part("right")
	var turn := _in("turn", 0.0, 0.0)
	var long := TURN.distance_to(END) + 0.24
	b.inner.add(Painted.sheet([[Vector3(-long * 0.5, FLOOR_Y, 0), Vector3(long * 0.5, FLOOR_Y, 0)], [Vector3(-long * 0.5, CEIL + 0.02, 0), Vector3(long * 0.5, CEIL + 0.02, 0)]], false, true), turn, PAPER)
	b.solid(turn, Vector3(long, CEIL, 0.14), Vector3(0.0, FLOOR_Y + CEIL * 0.5, 0.08), "wall")
	b.part("roof")
	to.add(Painted.sheet([[Vector3(-6.05, CEIL, FRONT), Vector3(6.05, CEIL, FRONT)], [Vector3(-6.05, CEIL, BACK), Vector3(6.05, CEIL, BACK)]]), Transform3D.IDENTITY, PAPER)
	# Long lamps under the ceiling, and small ones that shine on the walls.
	for it: Array in [[3.6, -1.5], [3.2, 1.3], [-0.2, 0.05], [-0.2, 1.65], [-3.4, 0.05], [-4.7, 2.6]]:
		to.put(Painted.block(Vector3(1.5, 0.05, 0.17), 0.012), Vector3(it[0], CEIL - 0.04, it[1]), METAL)
		to.put(Painted.block(Vector3(1.4, 0.02, 0.12), 0.006), Vector3(it[0], CEIL - 0.07, it[1]), GLOW)
	for x: float in [-1.4, -3.0, -4.6]:
		to.add(Painted.drum(0.045, 0.06, 0.12, 9), Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(x, CEIL - 0.18, -1.6)), METAL)
		to.add(Painted.tube([Vector3(x, CEIL, -1.6), Vector3(x, CEIL - 0.1, -1.6)], 0.012, 5, 1), Transform3D.IDENTITY, METAL)
	# White slats behind the counter, along the back wall and round the play corner.
	b.part("right")
	_slats("right", FRONT + 0.2, -0.45)
	b.part("back")
	_slats("back", 1.95, -3.7)
	b.part("left")
	_slats("left", 1.42, 2.72)
	_slats("left", -2.7, -0.32)
	_slats("left", -0.32, 1.42, 2.5)
	b.part("right")
	var plaque := b.shift(_in("right", -2.95, 1.98), 0.0, 0.0, 0.01)
	to.add(Painted.relief(Painted.round_edge(0.50, 30), 0.03, 0.01), plaque, METAL)
	Things.mouse_face(to, b.shift(plaque, 0.0, -0.05, 0.03), 0.31, 0.012)
	for it: Array in [[-2.12, 1.72, 0.21, 0.29, NAVY], [-1.68, 1.95, 0.34, 0.48, Building.TIMBER_PALE]]:
		var sheet := b.shift(_in("right", it[0], it[1]), 0.0, 0.0, 0.01)
		to.add(Painted.block(Vector3(it[2], it[3], 0.02), 0.006), sheet, it[4])
		to.add(Painted.block(Vector3(float(it[2]) - 0.05, float(it[3]) - 0.05, 0.02), 0.004), b.shift(sheet, 0.0, 0.0, 0.006), PAPER)
		for k in 4:
			to.add(Painted.block(Vector3(float(it[2]) * 0.55, 0.012, 0.006), 0.0), b.shift(sheet, 0.0, float(it[3]) * (0.25 - k * 0.15), 0.018), [MUSTARD, NAVY][int(k > 0)])
	# The dark mat along the counter, from the door.
	b.part("middle")
	to.put(Painted.block(Vector3(1.3, 0.014, 3.5), 0.004), Vector3(3.2, FLOOR_Y + 0.006, -2.05), SLATE)
	# The shut door of the back room, at the end of the painted wall.
	b.part("back")
	var door := _in("back", STAFF, FLOOR_Y)
	to.add(Painted.block(Vector3(1.06, 2.12, 0.05), 0.012), b.shift(door, 0.0, 1.06), METAL)
	to.add(Painted.block(Vector3(0.9, 2.02, 0.05), 0.012), b.shift(door, 0.0, 1.01, 0.02), PAPER)
	to.add(Painted.block(Vector3(0.05, 0.16, 0.012), 0.003), b.shift(door, -0.37, 0.98, 0.05), METAL)
	to.add(Painted.tube([Vector3(-0.37, 1.02, -0.05), Vector3(-0.37, 1.02, -0.10), Vector3(-0.27, 1.02, -0.10)], 0.012, 6, 1), door, SLATE)


## The painted wall: big soft blobs, dashes, dots, rings and squiggles, from the counter to the door of the back room.
func _mural() -> void:
	b.part("right")
	var to := b.inner
	# `s`: metres from where the slats end, toward the right hand of one who looks at it; the first two are before the turn.
	var first := TURN.y + 0.45
	var long := TURN.distance_to(END)
	var on := func(s: float, y: float, layer := 0) -> Transform3D:
		return b.shift(_in("right", -0.45 + s, y) if s < first else _in("turn", long * 0.5 - (s - first), y), 0.0, 0.0, 0.002 + 0.009 * layer)
	var flip := func(points: Array) -> Array: return points.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y))
	var soft := func(points: Array, s: float, y: float, colors: Array, layer := 0) -> void:
		to.add(Painted.relief(Things.blob(flip.call(points)), 0.008, 0.004), on.call(s, y, layer), colors)
	# The mustard one with a road of dashes round its edge.
	var road := [Vector2(-0.62, 0.95), Vector2(-0.05, 1.0), Vector2(0.30, 0.82), Vector2(0.24, 0.34), Vector2(0.52, 0.16), Vector2(0.72, -0.2), Vector2(0.56, -0.62), Vector2(0.1, -0.72), Vector2(-0.1, -1.0), Vector2(-0.62, -1.02)]
	soft.call(road, 0.64, 1.92, MUSTARD)
	var dashes: Array = Things.blob(flip.call(road.slice(1, 9).map(func(p: Vector2) -> Vector2: return p * 0.80 + Vector2(-0.05, 0.0))), 6)
	for i in range(1, 6 * 7, 2):
		var p: Vector2 = dashes[i]
		var way: Vector2 = (dashes[i + 1] - p).normalized()
		to.add(Painted.block(Vector3(0.07, 0.045, 0.008), 0.0), (on.call(0.64, 1.92, 1) as Transform3D) * Transform3D(Basis(Vector3.BACK, way.angle()), Vector3(p.x, p.y, 0.0)), NAVY)
	# A cloud that drips, a ring, a hill with a pink one in it.
	soft.call([Vector2(-0.5, 0.3), Vector2(0.45, 0.3), Vector2(0.46, 0.0), Vector2(0.30, -0.2), Vector2(0.16, 0.0), Vector2(0.02, -0.26), Vector2(-0.14, -0.02), Vector2(-0.3, -0.24), Vector2(-0.46, 0.0)], 1.46, 2.66, AQUA_DEEP)
	soft.call([Vector2(-0.95, 0.0), Vector2(-0.85, 0.62), Vector2(-0.3, 0.82), Vector2(0.4, 0.66), Vector2(0.72, 0.3), Vector2(0.8, 0.0)], 1.05, FLOOR_Y + 0.02, AQUA_DEEP, 1)
	soft.call([Vector2(-0.8, 0.0), Vector2(-0.66, 0.36), Vector2(-0.2, 0.5), Vector2(0.3, 0.36), Vector2(0.55, 0.0)], 1.0, FLOOR_Y + 0.02, CHEEK, 2)
	# The tall navy arch, two pairs of dots.
	to.add(Painted.relief([Vector2(-0.21, 0.0), Vector2(-0.21, 1.45), Vector2(-0.16, 1.61), Vector2(-0.07, 1.69), Vector2(0.07, 1.69), Vector2(0.16, 1.61), Vector2(0.21, 1.45), Vector2(0.21, 0.0)], 0.008, 0.004), on.call(2.42, FLOOR_Y + 0.02, 1), NAVY)
	for it: Array in [[2.12, 1.42, 0.075, NAVY], [2.12, 1.27, 0.09, NAVY], [2.78, 1.36, 0.06, CHEEK], [4.42, 1.18, 0.05, NAVY], [4.42, 1.30, 0.06, NAVY], [4.52, 1.24, 0.05, CHEEK]]:
		to.add(Painted.relief(Painted.round_edge(it[2], 14), 0.008, 0.004), on.call(it[0], it[1], 1), it[3])
	# The pink road with dots runs down from the ceiling and bends aside.
	soft.call([Vector2(-0.02, 1.25), Vector2(0.42, 1.25), Vector2(0.24, 0.6), Vector2(0.06, 0.1), Vector2(0.2, -0.35), Vector2(0.42, -0.85), Vector2(0.18, -1.05), Vector2(-0.1, -0.55), Vector2(-0.28, 0.0), Vector2(-0.1, 0.62)], 3.42, 1.72, CHEEK)
	for i in 18:
		var t := i / 17.0
		var bend := lerpf(0.18, -0.12, smoothstep(0.0, 0.55, t)) if t < 0.55 else lerpf(-0.12, 0.24, smoothstep(0.55, 1.0, t))
		to.add(Painted.relief(Painted.round_edge(0.033, 9), 0.006, 0.002), on.call(3.42 + bend + 0.07 * (1.0 if i % 2 else -1.0), 1.72 + lerpf(1.12, -0.86, t), 1), NAVY)
	# Rings, and a square one.
	for it: Array in [[1.62, 1.86, 0.19, 0.16, CHEEK], [4.02, 1.92, 0.10, 0.18, MUSTARD]]:
		var line := []
		for k in 17:
			var a := TAU * k / 16.0
			line.append(Vector3(sin(a) * float(it[2]), cos(a) * float(it[3]), 0.0))
		to.add(Painted.tube(line, 0.034, 5, 1), on.call(it[0], it[1]), it[4])
	soft.call([Vector2(-0.16, 0.05), Vector2(0.0, 0.14), Vector2(0.17, 0.04), Vector2(0.06, -0.12), Vector2(-0.12, -0.1)], 4.16, 1.55, AQUA_DEEP, 1)
	soft.call([Vector2(-0.3, 0.34), Vector2(0.0, 0.37), Vector2(0.3, 0.33), Vector2(0.33, 0.0), Vector2(0.29, -0.35), Vector2(0.0, -0.33), Vector2(-0.3, -0.36), Vector2(-0.32, 0.0)], 4.72, 1.98, AQUA_DEEP)
	soft.call([Vector2(-0.13, 0.14), Vector2(0.13, 0.13), Vector2(0.12, -0.15), Vector2(-0.12, -0.13)], 4.72, 1.98, PAPER, 1)
	# A small mustard arch, a half moon, and the striped hill.
	to.add(Painted.relief([Vector2(-0.12, 0.0), Vector2(-0.12, 0.62), Vector2(-0.06, 0.74), Vector2(0.06, 0.74), Vector2(0.12, 0.62), Vector2(0.12, 0.0)], 0.008, 0.004), on.call(2.88, FLOOR_Y + 0.02, 1), MUSTARD)
	soft.call([Vector2(-0.22, 0.08), Vector2(0.22, 0.08), Vector2(0.17, -0.16), Vector2(0.0, -0.26), Vector2(-0.17, -0.16)], 4.12, 2.84, MUSTARD)
	soft.call([Vector2(-0.62, 0.0), Vector2(-0.6, 0.6), Vector2(-0.25, 1.05), Vector2(0.2, 1.15), Vector2(0.5, 0.95), Vector2(0.55, 0.0)], 5.1, FLOOR_Y + 0.02, MUSTARD)
	for i in 5:
		to.add(Painted.tube([Vector3(0.45 - 0.10 * i, 0.12 + 0.18 * i, 0), Vector3(0.1 - 0.05 * i, 0.26 + 0.17 * i, 0), Vector3(-0.42 + 0.03 * i, 0.20 + 0.18 * i, 0)], 0.022, 5, 3), on.call(5.1, FLOOR_Y, 1), NAVY)
	# The navy cloud over the corner, with pale drops, and pink ones beside it.
	soft.call([Vector2(-0.6, 0.3), Vector2(0.45, 0.3), Vector2(0.48, -0.2), Vector2(0.2, -0.5), Vector2(-0.05, -0.4), Vector2(-0.22, -0.12), Vector2(-0.52, 0.02)], 5.18, 2.66, NAVY, 1)
	for p: Vector2 in [Vector2(-0.05, 0.08), Vector2(0.06, -0.02), Vector2(0.18, 0.06), Vector2(0.08, -0.16), Vector2(0.24, -0.12)]:
		to.add(Painted.relief(Things.cloud(Vector2(0.03, 0.045), 2, 0.0, 0.0, 9), 0.006, 0.002), on.call(5.18 + p.x, 2.66 + p.y, 2), AQUA)
	# Squiggles.
	for it: Array in [[2.86, 2.32, NAVY], [3.02, 2.26, MUSTARD], [1.86, 2.32, NAVY]]:
		var line := []
		for k in 6:
			line.append(Vector3(0.05 * (1.0 if k % 2 else -1.0) + 0.02 * k, 0.26 - 0.11 * k, 0.0))
		to.add(Painted.tube(line, 0.018, 5, 3), on.call(it[0], it[1], 1), it[2])
	# The shelf with sweets and drinks beside the counter.
	var fine := b.fine
	var shelf := _in("right", 0.12, 1.35)
	for y: float in [0.0, 0.42]:
		fine.add(Painted.block(Vector3(0.82, 0.025, 0.2), 0.004), b.shift(shelf, 0.0, y, 0.11), PINE)
	for s: float in [-1.0, 1.0]:
		fine.add(Painted.tube([Vector3(s * 0.41, 0.0, -0.01), Vector3(s * 0.41, 0.72, -0.01)], 0.008, 5, 1), shelf, NAVY)
		fine.add(Painted.tube([Vector3(s * 0.41, 0.70, -0.01), Vector3(s * 0.41, 0.42, -0.20), Vector3(s * 0.41, 0.0, -0.20)], 0.008, 5, 1), shelf, NAVY)
	for i in 5:
		Wares.tin(fine, b.shift(shelf, 0.28 - i * 0.14, 0.433, 0.11), 0.036, 0.13, [CHEEK, Things.HUES[2][1], METAL, Things.HUES[3][0], MUSTARD][i], "", PAPER)
	for i in 4:
		fine.add(Painted.block(Vector3(0.13, 0.14, 0.035), 0.012), b.shift(shelf, 0.26 - i * 0.17, 0.085, 0.10, Vector3(10.0, 0.0, 4.0 * (i % 2))), [CHEEK, AQUA_DEEP, MUSTARD, BLUSH][i])


## The counter: an L, its long side toward the shop. Pink and fluted below, white on top, and the wave at its end.
func _counter() -> void:
	b.part("middle")
	var to := b.fine
	var x := COUNTER
	var z0 := COUNTER_Z.x
	var z1 := COUNTER_Z.y
	var top := FLOOR_Y + 0.76
	var long := z1 - z0
	# Seen from the shop: -Z of this frame looks at the customer; the short side runs from its far end to the wall.
	var front := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, FLOOR_Y, (z0 + z1) * 0.5))
	to.put(Painted.block(Vector3(0.52, 0.74, long), 0.02), Vector3(x + 0.26, FLOOR_Y + 0.37, (z0 + z1) * 0.5), BLUSH)
	to.put(Painted.block(Vector3(X - x - 0.4, 0.74, 0.5), 0.02), Vector3((X + x + 0.5) * 0.5, FLOOR_Y + 0.37, z1 - 0.25), BLUSH)
	to.put(Painted.block(Vector3(0.54, 0.08, long + 0.02), 0.01), Vector3(x + 0.255, FLOOR_Y + 0.04, (z0 + z1) * 0.5), PAPER)
	var flute := Painted.drum(0.026, 0.026, 0.62, 6)
	for i in roundi(long / 0.062):
		to.put(flute, Vector3(x + 0.004, FLOOR_Y + 0.10, z0 + 0.03 + i * 0.062), BLUSH)
	for i in roundi((X - x) / 0.062):
		to.put(flute, Vector3(x + 0.03 + i * 0.062, FLOOR_Y + 0.10, z1 - 0.004), BLUSH)
	for i in 8:
		to.put(flute, Vector3(x + 0.05 + i * 0.062, FLOOR_Y + 0.10, z0 + 0.004), BLUSH)
	to.put(Painted.block(Vector3(0.64, 0.05, long + 0.1), 0.016), Vector3(x + 0.27, top, (z0 + z1) * 0.5), PAPER)
	to.put(Painted.block(Vector3(X - x - 0.4, 0.05, 0.62), 0.016), Vector3((X + x + 0.5) * 0.5, top, z1 - 0.25), PAPER)
	b.solid(Transform3D.IDENTITY, Vector3(0.62, 0.85, long + 0.08), Vector3(x + 0.27, FLOOR_Y + 0.38, (z0 + z1) * 0.5), "thing")
	b.solid(Transform3D.IDENTITY, Vector3(X - x, 0.85, 0.6), Vector3((X + x) * 0.5, FLOOR_Y + 0.38, z1 - 0.25), "thing")
	Things.name_sign(to, b.shift(front, -0.30, 0.29, 0.04, Vector3(0.0, 0.0, 9.0)), 0.33, GLOW)
	# The wave: navy with a white edge and beans of aqua, and a mustard one round the corner. It and the till are a piece of
	# their own: they are not there while the camera looks at her from behind the counter, right through them.
	var on_top := Painted.new()
	to = on_top
	var y := top + 0.02
	var wave := [Vector2(-0.52, 0.0), Vector2(-0.52, 0.16), Vector2(-0.42, 0.30), Vector2(-0.24, 0.29), Vector2(-0.08, 0.42), Vector2(0.14, 0.40), Vector2(0.28, 0.30), Vector2(0.44, 0.33), Vector2(0.53, 0.2), Vector2(0.53, 0.0)]
	var screen := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + 0.02, y, z0 + 0.52))
	to.add(Painted.plate(wave.map(func(p: Vector2) -> Vector2: return Vector2(p.x * 1.04, p.y * 1.07)), 0.03, 0.006), screen, PAPER)
	to.add(Painted.relief(wave, 0.012, 0.004), b.shift(screen, 0.0, 0.0, 0.016), NAVY)
	to.add(Painted.relief(wave, 0.012, 0.004), screen * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, 0.016)), NAVY)
	for p: Vector2 in [Vector2(0.06, 0.30), Vector2(0.2, 0.2), Vector2(0.04, 0.19), Vector2(-0.12, 0.24), Vector2(0.28, 0.08), Vector2(0.12, 0.08)]:
		to.add(Painted.relief(Things.blob([Vector2(-0.045, -0.02), Vector2(-0.03, 0.03), Vector2(0.03, 0.035), Vector2(0.05, 0.0), Vector2(0.01, 0.0)], 3), 0.006, 0.002), b.shift(screen, p.x, p.y, 0.028), AQUA)
	var scallops := []
	for i in 13:
		var t := i / 12.0
		scallops.append(Vector2(lerpf(-0.27, 0.27, t), 0.25 + 0.05 * absf(sin(t * PI * 3.0))))
	scallops.append(Vector2(0.27, 0.0))
	scallops.append(Vector2(-0.27, 0.0))
	to.add(Painted.plate(scallops, 0.03, 0.006), Transform3D(Basis.IDENTITY, Vector3(x + 0.28, y, z0)), MUSTARD)
	# What is on it.
	Sweets.till(to, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x + 0.34, top + 0.03, z0 + 0.53)), 0.28, NAVY)
	_wave = Node3D.new()
	_wave.add_child(on_top.shown(true))
	add_child(_wave)
	to = b.fine
	Wares.bell(to, Transform3D(Basis.IDENTITY, Vector3(x + 0.12, top + 0.025, -1.72)), 0.05)
	Wares.plant(to, Transform3D(Basis.IDENTITY, Vector3(5.45, top + 0.025, z1 - 0.2)), 0.42, "leafy", MUSTARD, dice)
	Wares.blankets(to, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + 0.3, top + 0.025, -0.72)), 0.34, 3, dice, 1)


## The middle of a place on the rows: `row` 0 to 2 (the sizes), `hue` 0 to 3, at the height of the rail.
static func place(row: int, hue: int) -> Vector3:
	return Vector3(ROW_X.y - (hue + 0.5) * EACH, ROWS[row][1], ROWS[row][0])


## Which hue hangs at this x of a row.
static func hue_at(x: float) -> int:
	return clampi(floori((ROW_X.y - x) / EACH), 0, PLACES - 1)


## Three rows across the room, one for each size, and in each the clothes by their hue: over every place stands a round sign
## with the animal of the size, its rim as the clothes. Below are boots on a board, and at each end a white board with a
## round top: books toward the till, mittens and caps toward the play corner.
func _rows() -> void:
	b.part("middle")
	var to := b.fine
	to.rough = 0.006
	var mid := (ROW_X.x + ROW_X.y) * 0.5
	var long := ROW_X.y - ROW_X.x
	for i in ROWS.size():
		var z: float = ROWS[i][0]
		var high: float = ROWS[i][1]
		var size: float = [0.80, 1.0, 1.2][i]
		to.put(Painted.block(Vector3(long, 0.035, 0.56), 0.01), Vector3(mid, FLOOR_Y + 0.13, z), PINE)
		for k in 5:
			to.put(Painted.block(Vector3(0.05, 0.11, 0.5), 0.008), Vector3(lerpf(ROW_X.x + 0.1, ROW_X.y - 0.1, k / 4.0), FLOOR_Y + 0.056, z), PINE)
		to.put(Painted.block(Vector3(long, 0.36, 0.03), 0.004), Vector3(mid, FLOOR_Y + 0.33, z), METAL)
		for k in 36:
			to.put(Painted.block(Vector3(0.012, 0.36, 0.036), 0.0), Vector3(ROW_X.x + (k + 0.5) * long / 36.0, FLOOR_Y + 0.33, z), SLIT)
		to.add(Painted.tube([Vector3(ROW_X.x, high, z), Vector3(ROW_X.y, high, z)], 0.016, 7, 1), Transform3D.IDENTITY, METAL)
		to.put(Painted.block(Vector3(long, 0.03, 0.085), 0.006), Vector3(mid, high + 0.075, z), PINE)
		b.solid(Transform3D.IDENTITY, Vector3(long + 0.1, 1.0, 0.36), Vector3(mid, FLOOR_Y + 0.5, z), "thing")
		for hue in PLACES:
			var there := place(i, hue)
			var hues: Array = Things.HUES[hue]
			# Three garments hang there always; the rest of the place is free for what she brings.
			for k in 3:
				var frame := Transform3D(Basis(Vector3.UP, PI * 0.5 + dice.randf_range(-0.16, 0.16)).scaled(Vector3.ONE * size), Vector3(there.x + EACH * 0.5 - 0.13 - 0.19 * k, high, z))
				Wear.hung(to, frame, Things.KINDS[(k * 2 + hue + i) % 5], hues[k], Wear.BONE, Painted.tone(hues[k], 0.2) if (k + hue + i) % 3 == 0 else [])
			var sign := Transform3D(Basis.IDENTITY, Vector3(there.x, high + SIGN_UP, z))
			for turn: float in [0.0, PI]:
				Things.size_sign(to, sign * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), i, hues[0])
			for s: float in [-1.0, 1.0]:
				Things.boots(to, Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(there.x + 0.18 * s + 0.05 * ((hue + i) % 3), FLOOR_Y + 0.148, z + s * 0.17)), hues[(hue + i) % 3], 0.75 + 0.16 * i)
			var node := Node3D.new()
			node.position = Vector3(there.x + EACH * 0.5 - 0.72, high, z)
			add_child(node)
			hung.append(node)
		_row_end(to, i, 1.0)
		_row_end(to, i, -1.0)
	to.rough = 0.0


## The white board at the end of a row, on the side of the till (`way` 1) or of the play corner (-1).
func _row_end(to: Painted, i: int, way: float) -> void:
	var at := Transform3D(Basis(Vector3.UP, -PI * 0.5 * way), Vector3(ROW_X.y + 0.035 if way > 0.0 else ROW_X.x - 0.035, FLOOR_Y, ROWS[i][0]))
	var w := 0.33
	var tall := 1.42
	var edge := [Vector2(-w, 0.0)]
	for k in 13:
		var a := PI * k / 12.0
		edge.append(Vector2(-cos(a) * w, tall - w + sin(a) * w))
	edge.append(Vector2(w, 0.0))
	to.add(Painted.plate(edge, 0.05, 0.012), at, PAPER)
	b.solid(at, Vector3(w * 2.0, tall, 0.08), Vector3(0.0, tall * 0.5, 0.0), "thing")
	var front := b.shift(at, 0.0, 0.0, 0.026)
	Things.animal(to, b.shift(front, 0.0, tall - 0.27 - 0.02 * i), i, 0.10)
	to.add(Painted.letters(Things.SIZES[i], 0.10, 0.012), b.shift(front, 0.0, tall - 0.51), NAVY)
	var hues := [CHEEK, MUSTARD, AQUA_DEEP, NAVY, MINT, LILAC]
	if way > 0.0:
		for k in 3:
			var y := 0.13 + 0.25 * k
			to.add(Painted.block(Vector3(0.56, 0.018, 0.09), 0.004), b.shift(front, 0.0, y, 0.045), PINE)
			to.add(Painted.block(Vector3(0.56, 0.035, 0.012), 0.003), b.shift(front, 0.0, y + 0.02, 0.088), PINE)
			for n in 3:
				Things.book(to, b.shift(front, 0.18 - 0.18 * n, y + 0.01, 0.045), hues[(n + k * 2 + i) % 6], hues[(n + k + i + 3) % 6], n + k + i)
		return
	for k in 2:
		for n in 2:
			Things.mittens(to, b.shift(front, 0.15 - 0.30 * n, 0.80 - 0.22 * k), hues[(n + k * 2 + i) % 6], PAPER if (n + k) % 2 else hues[(n + i + 4) % 6], 1.05 + 0.1 * i)
	# Below them caps on a small shelf, and rolled socks in a basket.
	to.add(Painted.block(Vector3(0.56, 0.018, 0.16), 0.004), b.shift(front, 0.0, 0.30, 0.08), PINE)
	for n in 3:
		var cap := b.shift(front, 0.18 - 0.18 * n, 0.31, 0.08)
		to.add(Painted.lathe([Vector2(0.074, 0.0), Vector2(0.078, 0.035), Vector2(0.07, 0.075), Vector2(0.045, 0.105), Vector2(0.0, 0.118)], 12), cap, hues[(n + i + 1) % 6])
		to.add(Painted.lathe([Vector2(0.078, 0.0), Vector2(0.084, 0.012), Vector2(0.079, 0.026)], 12), cap, PAPER)
		to.add(Painted.ball(0.022, 7, 5), cap.translated_local(Vector3(0.0, 0.128, 0.0)), PAPER)
	Wares.basket(to, b.shift(front, 0.0, 0.0, 0.18), 0.16, 0.14, Wares.STRAW, [CHEEK, AQUA, MUSTARD, NAVY], 0.05, dice, false)


## Outdoor clothes hang in two lines on the slats of the back wall.
func _coats() -> void:
	b.part("back")
	var to := b.fine
	to.rough = 0.006
	for line in 2:
		for k in 9:
			var at := b.shift(_in("back", 1.35 - 0.53 * k - 0.1 * line, [2.28, 1.42][line]), 0.0, 0.0, 0.12)
			to.add(Painted.tube([Vector3(0, 0.0, 0.11), Vector3(0, 0.0, -0.02)], 0.009, 5, 1), at, METAL)
			var hues: Array = [Things.HUES[(k * 3 + line) % 4][k % 3], NAVY, Things.HUES[0][1], LILAC, Things.HUES[(k + line * 2) % 4][1]][(k * 2 + line) % 5]
			Wear.hung(to, at.scaled_local(Vector3.ONE * (1.12 + 0.1 * line)), ["coat", "coat", "overall"][(k + line) % 3], hues, Wear.BONE if k % 2 else Painted.tone(hues, -0.2), Painted.tone(hues, 0.25) if (k + line) % 4 == 1 else [])
	to.rough = 0.0
	b.solid(Transform3D.IDENTITY, Vector3(4.9, 1.4, 0.22), Vector3(-0.85, 1.5, Z - 0.11), "thing")
	# The kitten of the shop sleeps in a basket below them.
	b.part("middle")
	var basket := Vector3(1.0, FLOOR_Y, Z - 0.38)
	Wares.basket(to, Transform3D(Basis.IDENTITY, basket), 0.26, 0.2, Wares.STRAW, [CHEEK, AQUA, MUSTARD], 0.09, dice, false)
	b.solid_post(Transform3D(Basis.IDENTITY, basket), 0.24, 0.3, "thing")
	a_cat(basket + Vector3(0.0, 0.2, 0.0), 160.0, {"build": "kitten", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": Cast.TABBY_GREY}, "sleep").scale = Vector3.ONE * 0.85


## Along the painted wall: the rail for the last week, everything at half its price, where what she has sold hangs first
## (see _hang_hers), and by the door of the back room the toys that are for sale.
func _toys_for_sale() -> void:
	b.part("right")
	var to := b.fine
	var rail := b.shift(_in("turn", 0.0, 0.0), 0.0, 0.0, 0.38)
	Wear.rail(to, rail, Vector3(0.62, RAIL_HIGH, 0.0), Vector3(-0.42, RAIL_HIGH, 0.0), dice, ["dress", "shirt", "coat", "skirt", "knit"], [CHEEK, NAVY, MUSTARD, AQUA_DEEP, Pal.RED], 0.19, METAL)
	to.add(Painted.tube([Vector3(1.52, RAIL_HIGH, 0.0), Vector3(0.6, RAIL_HIGH, 0.0)], 0.014, 7, 1), rail, METAL)
	for x: float in [1.52, -0.42]:
		to.add(Painted.tube([Vector3(x, FLOOR_Y + 0.04, 0.0), Vector3(x, RAIL_HIGH, 0.0)], 0.018, 7, 1), rail, METAL)
		to.add(Painted.block(Vector3(0.05, 0.035, 0.5), 0.01), rail.translated_local(Vector3(x, FLOOR_Y + 0.02, 0.0)), METAL)
	b.solid(rail, Vector3(1.95, 1.2, 0.36), Vector3(0.55, 0.85, 0.05), "thing")
	var sign := rail.translated_local(Vector3(-0.42, 1.52, 0.0))
	to.add(Painted.tube([Vector3(0, -0.3, 0), Vector3(0, -0.1, 0)], 0.012, 5, 1), sign, METAL)
	for turn: float in [0.0, PI]:
		var side := sign * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
		to.add(Painted.relief(Things.cloud(Vector2(0.30, 0.21), 9, 0.06), 0.02, 0.008), side, Pal.RED)
		to.add(Painted.letters("-50 %", 0.14, 0.02), b.shift(side, 0.0, -0.062, 0.016), PAPER)
	# The toys.
	var shelf := b.shift(_in("turn", -1.2, FLOOR_Y), 0.0, 0.0, 0.0)
	for y: float in [0.06, 0.44, 0.82, 1.18]:
		to.add(Painted.block(Vector3(1.02, 0.03, 0.34), 0.006), b.shift(shelf, 0.0, y, 0.18), PINE)
	for x: float in [-0.52, 0.52]:
		to.add(Painted.block(Vector3(0.03, 1.2, 0.34), 0.006), b.shift(shelf, x, 0.6, 0.18), PAPER)
	b.solid(shelf, Vector3(1.08, 1.4, 0.36), Vector3(0.0, 0.7, -0.18), "thing")
	var on := func(x: float, y: float, turn := 0.0) -> Transform3D: return b.shift(shelf, x, y + 0.016, 0.19, Vector3(0.0, turn, 0.0))
	Things.plush(to, on.call(0.33, 1.18, 8.0), 2, 1.0)
	Things.plush(to, on.call(0.04, 1.18, -6.0), 1, 0.95)
	Things.plush(to, on.call(-0.27, 1.18, 4.0), 0, 0.9)
	Things.rings(to, on.call(0.36, 0.82), 1.15)
	Things.car(to, on.call(0.04, 0.82, 12.0), Things.HUES[0][0])
	Things.car(to, on.call(-0.30, 0.82, -14.0), Things.HUES[3][0], 0.24)
	Things.blocks(to, on.call(0.28, 0.44), 0.075)
	Things.ball(to, on.call(-0.27, 0.44), 0.12, AQUA, CHEEK)
	Wares.box(to, on.call(0.27, 0.06, 5.0), Vector3(0.36, 0.2, 0.24), MUSTARD, NAVY)
	Wares.box(to, on.call(-0.23, 0.06, -4.0), Vector3(0.34, 0.24, 0.24), CHEEK, PAPER)
	b.part("middle")
	Things.ball(to, Transform3D(Basis.IDENTITY, Vector3(3.62, FLOOR_Y, 2.72)), 0.15, MUSTARD, NAVY)


## Where a grown-up may sit while the children play: pink velvet with a pale blue edge, its cushions a picture of hills.
func _sofa() -> void:
	b.part("front")
	var to := b.fine
	var edge := [Color("a9c8cf"), Color("7ea3ad")]
	var at := _in("window", -2.5, FLOOR_Y)
	at = b.shift(at, 0.0, 0.0, 0.38)
	to.add(Painted.block(Vector3(1.7, 0.2, 0.62), 0.05), b.shift(at, 0.0, 0.2), LILAC)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.78, 0.13, 0.56), 0.05), b.shift(at, s * 0.39, 0.345, 0.02), NAVY if s > 0.0 else MOSS)
		to.add(Painted.relief(Things.blob([Vector2(-0.24, -0.16), Vector2(-0.1, 0.1), Vector2(0.12, 0.02), Vector2(0.24, 0.18), Vector2(0.24, -0.18)]), 0.012, 0.004), b.shift(at, s * 0.42, 0.41, 0.02) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), [Building.OCHRE, MUSTARD][int(s > 0.0)])
		to.add(Painted.block(Vector3(0.17, 0.5, 0.66), 0.05), b.shift(at, s * 0.87, 0.31), LILAC)
		to.add(Painted.tube([Vector3(s * 0.87, 0.02, -0.33), Vector3(s * 0.87, 0.565, -0.33), Vector3(s * 0.87, 0.565, 0.33)], 0.014, 5, 1), at, edge)
	to.add(Painted.block(Vector3(1.72, 0.46, 0.15), 0.06), b.shift(at, 0.0, 0.54, -0.25, Vector3(8.0, 0.0, 0.0)), Building.OCHRE)
	for i in 4:
		to.add(Painted.block(Vector3(0.09, 0.44, 0.01), 0.0), b.shift(at, 0.56 - i * 0.36, 0.55, -0.17, Vector3(8.0, 0.0, 26.0)), NAVY if i % 2 else MUSTARD)
	to.add(Painted.tube([Vector3(-0.86, 0.77, 0.27), Vector3(0.86, 0.77, 0.27)], 0.016, 5, 1), at, edge)
	to.add(Painted.block(Vector3(0.32, 0.28, 0.12), 0.055), b.shift(at, 0.6, 0.54, -0.1, Vector3(16.0, 0.0, 8.0)), AQUA)
	b.solid(at, Vector3(1.9, 0.42, 0.56), Vector3(0.0, 0.2, 0.04), "thing")
	for s: float in [-1.0, 1.0]:
		a_seat(b.shift(at, s * 0.38, 0.0, 0.05), 0.41).near = 0.95
	# Balloons on their strings at its end.
	for it: Array in [[-1.15, 1.95, CHEEK], [-1.32, 2.2, AQUA], [-1.0, 2.25, Things.HUES[1][1]]]:
		to.add(Painted.ball(0.12, 12, 8), Transform3D(Basis.from_scale(Vector3(1.0, 1.18, 1.0)), Vector3(it[0], it[1], WIN + 0.46)), it[2])
		to.add(Painted.tube([Vector3(it[0], float(it[1]) - 0.14, WIN + 0.46), Vector3(-1.2, 1.3, WIN + 0.42), Vector3(-1.45, 0.9, WIN + 0.5)], 0.005, 4, 2), Transform3D.IDENTITY, PAPER)


## Where the children play: a white slide, a table with benches, a house for dolls and a pram.
func _play_corner() -> void:
	b.part("middle")
	var to := b.fine
	# A round rug, and the table on it.
	var rug := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-4.72, FLOOR_Y + 0.004, -1.2))
	to.add(Painted.relief(Things.cloud(Vector2(0.86, 0.98), 5, 0.04), 0.012, 0.005), rug, AQUA_DEEP)
	to.add(Painted.relief(Things.cloud(Vector2(0.76, 0.88), 5, 0.04), 0.006, 0.003), rug.translated(Vector3(0.0, 0.012, 0.0)), AQUA)
	var table := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-4.72, FLOOR_Y, -1.2))
	to.add(Painted.block(Vector3(0.9, 0.035, 0.40), 0.008), table.translated_local(Vector3(0, 0.46, 0)), PAPER)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.9, 0.03, 0.17), 0.008), table.translated_local(Vector3(0, 0.26, s * 0.42)), PAPER)
		to.add(Painted.block(Vector3(0.04, 0.045, 0.98), 0.006), table.translated_local(Vector3(s * 0.32, 0.23, 0)), PAPER)
		for t: float in [-1.0, 1.0]:
			to.add(Painted.bar([Vector3(s * 0.345, 0.0, t * 0.36), Vector3(s * 0.345, 0.45, t * 0.12)], 0.06, 0.035, Vector3.RIGHT, 0.006), table, PAPER)
	b.solid(table, Vector3(0.9, 0.48, 0.42), Vector3(0, 0.24, 0), "thing")
	b.solid(table, Vector3(0.9, 0.27, 1.0), Vector3(0, 0.135, 0), "thing")
	to.add(Painted.block(Vector3(0.24, 0.004, 0.17), 0.0), table.translated_local(Vector3(0.14, 0.481, 0.03)) * Transform3D(Basis(Vector3.UP, 0.3), Vector3.ZERO), METAL)
	for k in 5:
		to.add(Painted.tube([Vector3(-0.22 + k * 0.035, 0.486, -0.08), Vector3(-0.24 + k * 0.05, 0.486, 0.06)], 0.007, 5, 1), table, [CHEEK, MUSTARD, MINT, NAVY, AQUA_DEEP][k])
	for s: float in [-1.0, 1.0]:
		a_seat(table * Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0.0, 0.0, s * 0.42)), 0.28).near = 0.8
	# The slide.
	var slide := SmallSlide.new()
	slide.world = world
	slide.transform = Transform3D(Basis.IDENTITY, Vector3(-4.75, FLOOR_Y, 2.62))
	SmallSlide.draw(to, slide.transform, PAPER, METAL, BLUSH)
	b.solid(slide.transform, Vector3(0.46, 0.9, 0.7), Vector3(0.0, 0.45, 0.12), "thing")
	b.solid(slide.transform, Vector3(0.46, 0.34, 0.42), Vector3(0.0, 0.17, -0.40), "thing")
	add_child(slide)
	Things.pram(to, Transform3D(Basis(Vector3.UP, 0.5), Vector3(-5.45, FLOOR_Y, 3.3)))
	b.solid(Transform3D.IDENTITY, Vector3(0.55, 0.6, 0.5), Vector3(-5.45, FLOOR_Y + 0.3, 3.3), "thing")


## The wall behind it: the outline of a house with a toy kitchen in it, a market stall, a house for dolls, and the sign that
## tells the way to the kitchen, the toilet and the mirror.
func _play_wall() -> void:
	b.part("left")
	var to := b.fine
	to.rough = 0.0
	var wall := _in("left", -1.5, FLOOR_Y)
	for s: float in [-1.0, 1.0]:
		_beam(to, wall, Vector2(s * 1.08, 0.0), Vector2(s * 1.08, 1.42), 0.09, 0.07, PINE)
		_beam(to, wall, Vector2(s * 1.16, 1.36), Vector2(0.0, 2.42), 0.09, 0.075, PINE)
	for s: float in [-1.0, 1.0]:
		var a := wall * Vector3(s * 1.06, 1.40, -0.12)
		var c := wall * Vector3(s * 0.04, 2.34, -0.12)
		b.bunting(a, c, [CHEEK, PAPER, MINT, Building.PLASTER_ROSE], 0.10, 0.13)
	# Shelves with plants, a picture of a rabbit, and boards that hang on the wall.
	_wave_shelf(to, b.shift(wall, 0.38, 1.36), 0.66, MOSS)
	for k in 3:
		Wares.plant(to, b.shift(wall, 0.56 - 0.18 * k, 1.36, 0.075), 0.17, "leafy", PINE, dice)
	_wave_shelf(to, b.shift(wall, -0.52, 1.62), 0.66, MOSS)
	var frame := b.shift(wall, -0.40, 1.79, 0.075)
	to.add(Painted.block(Vector3(0.27, 0.33, 0.02), 0.004), frame, PINE)
	to.add(Painted.block(Vector3(0.22, 0.28, 0.02), 0.002), b.shift(frame, 0.0, 0.0, 0.004), PAPER)
	Things.animal(to, b.shift(frame, 0.0, -0.06, 0.016), 1, 0.055)
	Wares.plant(to, b.shift(wall, -0.72, 1.62, 0.075), 0.22, "leafy", BLUSH, dice)
	for x: float in [0.16, -0.14]:
		to.add(Painted.block(Vector3(0.20, 0.26, 0.02), 0.02), b.shift(wall, x, 1.10, 0.015), PINE)
	# The toy kitchen, dark green with golden handles: a fridge, a cooker with a shelf over it, an oven.
	var unit := func(x: float, w: float, h: float, d: float) -> Transform3D:
		to.add(Painted.block(Vector3(w, h, d), 0.012), b.shift(wall, x, h * 0.5, d * 0.5), MOSS)
		return b.shift(wall, x, 0.0, d)
	var it: Transform3D = unit.call(0.66, 0.44, 1.0, 0.38)
	for y: float in [0.27, 0.74]:
		to.add(Painted.block(Vector3(0.40, 0.44, 0.02), 0.01), b.shift(it, 0.0, y, 0.005), Painted.tone(MOSS, 0.07))
		to.add(Painted.tube([Vector3(-0.15, y - 0.08, -0.02), Vector3(-0.15, y - 0.08, -0.045), Vector3(-0.15, y + 0.08, -0.045), Vector3(-0.15, y + 0.08, -0.02)], 0.009, 5, 1), it, Building.GILT)
	to.add(Painted.block(Vector3(0.24, 0.14, 0.2), 0.02), b.shift(wall, 0.66, 1.07, 0.18), PAPER)
	for one: Array in [[0.14, 0.52], [-0.42, 0.52]]:
		it = unit.call(one[0], one[1], 0.52, 0.38)
		to.add(Painted.block(Vector3(float(one[1]) + 0.02, 0.03, 0.40), 0.006), b.shift(it, 0.0, 0.535, -0.18), PAPER)
		to.add(Painted.block(Vector3(0.40, 0.30, 0.02), 0.01), b.shift(it, 0.0, 0.20, 0.005), PAPER)
		to.add(Painted.block(Vector3(0.32, 0.20, 0.02), 0.008), b.shift(it, 0.0, 0.18, 0.012), SLATE)
		to.add(Painted.tube([Vector3(0.14, 0.32, -0.02), Vector3(0.14, 0.32, -0.045), Vector3(-0.14, 0.32, -0.045), Vector3(-0.14, 0.32, -0.02)], 0.008, 5, 1), it, Building.GILT)
		for k in 4:
			to.add(Painted.ball(0.018, 7, 4), b.shift(it, 0.15 - 0.1 * k, 0.43, 0.012), Building.GILT)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.03, 0.36, 0.16), 0.004), b.shift(wall, 0.14 + s * 0.23, 0.73, 0.09), PAPER)
	to.add(Painted.block(Vector3(0.50, 0.025, 0.18), 0.004), b.shift(wall, 0.14, 0.91, 0.09), PAPER)
	for k in 2:
		to.add(Painted.drum(0.07, 0.07, 0.012, 14), b.shift(wall, 0.25 - 0.22 * k, 0.552, 0.2), SLATE)
	to.add(Painted.lathe([Vector2(0.055, 0.0), Vector2(0.06, 0.07), Vector2(0.052, 0.07), Vector2(0.0, 0.03)], 12), b.shift(wall, 0.25, 0.565, 0.2), CHEEK)
	Wares.mug(to, b.shift(wall, 0.05, 0.925, 0.09), 0.08, MUSTARD)
	Wares.mug(to, b.shift(wall, 0.2, 0.925, 0.09), 0.08, CHEEK, 120.0)
	Wares.bottle(to, b.shift(wall, -0.32, 0.55, 0.12), 0.18, Building.OCHRE)
	Wares.bottle(to, b.shift(wall, -0.42, 0.55, 0.12), 0.16, Things.HUES[1][0])
	to.add(Painted.lathe([Vector2(0.09, 0.0), Vector2(0.11, 0.035), Vector2(0.1, 0.035), Vector2(0.0, 0.01)], 14), b.shift(wall, -0.55, 0.552, 0.2), METAL)
	b.solid(wall, Vector3(1.64, 1.0, 0.42), Vector3(0.10, 0.5, -0.2), "thing")
	b.part("middle")
	Things.vacuum(to, Transform3D(Basis(Vector3.UP, 0.6), Vector3(-5.5, FLOOR_Y, -2.36)))
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(-5.5, FLOOR_Y, -2.36)), 0.18, 0.3, "thing")
	# Ivy hangs over it all.
	b.part("left")
	for line: Array in [[Vector2(1.35, 2.52), Vector2(0.75, 2.36), Vector2(0.25, 2.5), Vector2(0.0, 2.3)], [Vector2(1.38, 2.52), Vector2(1.32, 2.0), Vector2(1.36, 1.5)], [Vector2(-1.05, 2.5), Vector2(-0.6, 2.3), Vector2(-0.2, 2.52)], [Vector2(-1.1, 2.5), Vector2(-1.12, 2.05)]]:
		Things.ivy(to, line.map(func(p: Vector2) -> Vector3: return wall * Vector3(p.x, p.y, -0.1)), dice, 26.0)
	# The market stall under the last window.
	b.part("front")
	var stall := _in("window", -4.85, FLOOR_Y)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.035, 1.12, 0.3), 0.006), b.shift(stall, s * 0.38, 0.56, 0.17), PAPER)
	for y: float in [0.1, 0.42, 0.74]:
		to.add(Painted.block(Vector3(0.74, 0.025, 0.3), 0.005), b.shift(stall, 0.0, y, 0.17), PAPER)
	for k in 7:
		to.add(Painted.block(Vector3(0.121, 0.016, 0.42), 0.004), b.shift(stall, 0.363 - 0.121 * k, 1.13, 0.21, Vector3(-14.0, 0.0, 0.0)), PINE if k % 2 else PAPER)
		to.add(Painted.relief(Things.cloud(Vector2(0.058, 0.05), 2, 0.0, 0.0, 12), 0.012, 0.004), b.shift(stall, 0.363 - 0.121 * k, 1.07, 0.41), PINE if k % 2 else PAPER)
	for y: float in [0.115, 0.435, 0.755]:
		for k in 3:
			var here := b.shift(stall, 0.22 - 0.22 * k, y, 0.17)
			match (k + roundi(y * 3.0)) % 3:
				0: Wares.basket(to, here, 0.085, 0.07, Wares.STRAW, [Things.HUES[0][0], Things.HUES[1][0], Things.HUES[2][0]], 0.03, dice, false)
				1: Wares.jar(to, here, 0.04, 0.12, CHEEK, dice)
				2: Wares.tin(to, here, 0.045, 0.12, [AQUA_DEEP, MUSTARD, NAVY][roundi(y * 3.0) % 3])
	b.solid(stall, Vector3(0.82, 1.1, 0.36), Vector3(0.0, 0.55, -0.18), "thing")
	# The house for dolls.
	b.part("left")
	var doll := b.shift(_in("left", 2.08, FLOOR_Y), 0.0, 0.0)
	to.add(Painted.block(Vector3(0.80, 1.05, 0.02), 0.004), b.shift(doll, 0.0, 0.55, 0.02), PAPER)
	for y: float in [0.03, 0.37, 0.70, 1.02]:
		to.add(Painted.block(Vector3(0.82, 0.025, 0.32), 0.005), b.shift(doll, 0.0, y, 0.17), MINT)
	for x: float in [-0.40, 0.0, 0.40]:
		to.add(Painted.block(Vector3(0.022, 1.0, 0.31), 0.004), b.shift(doll, x, 0.53, 0.17), MINT)
	to.add(Painted.plate([Vector2(-0.46, 0.0), Vector2(0.0, 0.34), Vector2(0.46, 0.0)], 0.03, 0.006), b.shift(doll, 0.0, 1.03, 0.05), MINT)
	for s: float in [-1.0, 1.0]:
		_beam(to, b.shift(doll, 0.0, 0.0, 0.03), Vector2(s * 0.48, 1.02), Vector2(0.0, 1.385), 0.035, 0.29, MINT)
	to.add(Painted.relief(Painted.round_edge(0.07, 14), 0.01, 0.003), b.shift(doll, 0.0, 1.17, 0.07), PAPER)
	for one: Array in [[0.2, 0.045, 0.2, CHEEK], [-0.2, 0.045, 0.16, MUSTARD], [0.2, 0.385, 0.16, NAVY], [-0.24, 0.385, 0.1, AQUA_DEEP], [0.12, 0.715, 0.1, MUSTARD], [-0.2, 0.715, 0.22, CHEEK]]:
		to.add(Painted.block(Vector3(one[2], 0.08, 0.1), 0.015), b.shift(doll, one[0], float(one[1]) + 0.04, 0.16), one[3])
		to.add(Painted.ball(0.025, 7, 5), b.shift(doll, float(one[0]) + 0.04, float(one[1]) + 0.11, 0.16), Building.PLASTER_ROSE)
	b.solid(doll, Vector3(0.84, 1.2, 0.36), Vector3(0.0, 0.6, -0.18), "thing")
	# The sign, and its arrow toward the open way.
	var sign := _in("left", 2.08, 2.52)
	for k in 3:
		to.add(Painted.letters(["wc", "sovitus", "imetys"][k], 0.105, 0.014), b.shift(sign, 0.06, -0.15 * k, 0.004), NAVY)
	to.add(Painted.tube([Vector3(-0.38, 0.06, -0.01), Vector3(-0.47, -0.09, -0.01), Vector3(-0.38, -0.24, -0.01)], 0.017, 5, 1), sign, NAVY)
	# A white cupboard for sick toys, with a paw on it.
	var clinic := _in("left", 2.95, FLOOR_Y)
	to.add(Painted.block(Vector3(0.62, 0.52, 0.32), 0.012), b.shift(clinic, 0.0, 0.28, 0.17), PAPER)
	to.add(Painted.block(Vector3(0.27, 0.22, 0.02), 0.006), b.shift(clinic, 0.15, 0.38, 0.33), METAL)
	b.paw(b.shift(clinic, 0.15, 0.36, 0.345), 0.075, NAVY, to, 0.008)
	for k in 6:
		to.add(Painted.block(Vector3(0.022, 0.3, 0.02), 0.004), b.shift(clinic, -0.02 - 0.05 * k, 0.2, 0.335), PINE)
	Things.plush(to, b.shift(clinic, 0.16, 0.54, 0.17), 1, 0.7)
	Things.plush(to, b.shift(clinic, -0.12, 0.54, 0.17), 2, 0.7)
	b.solid(clinic, Vector3(0.64, 0.6, 0.34), Vector3(0.0, 0.3, -0.17), "thing")


## The painted corner beside the slide: hills, a road, a red barn, clouds and a sun.
func _hills() -> void:
	var to := b.inner
	var land := [Color("5e8a63"), Color("426a50")]
	var road := [Color("a3a3ab"), Color("80808c")]
	for part: Array in [["back", "back", -4.8, 1.1], ["left", "left", 3.36, 0.64]]:
		b.part(part[0])
		var half: float = part[3]
		var wall := b.shift(_in(part[1], part[2], FLOOR_Y), 0.0, 0.0, 0.002)
		var on := func(x: float, y: float, layer := 0) -> Transform3D: return b.shift(wall, x, y, 0.009 * layer)
		to.add(Painted.sheet([[Vector3(-half, 0, 0), Vector3(half, 0, 0)], [Vector3(-half, CEIL - FLOOR_Y, 0), Vector3(half, CEIL - FLOOR_Y, 0)]], false, true), wall, DUSK)
		var big: bool = part[0] == "back"
		if big:
			for it: Array in [[0.62, 0.95, 0.34], [0.2, 0.95, 0.42], [-0.25, 0.95, 0.30]]:
				to.add(Painted.relief([Vector2(-it[2], 0.0), Vector2(-0.05, float(it[2]) * 1.5), Vector2(0.05, float(it[2]) * 1.5), Vector2(it[2], 0.0)], 0.006, 0.003), on.call(it[0], it[1], 0), MINT)
				to.add(Painted.relief([Vector2(-0.12, float(it[2]) * 1.15), Vector2(-0.05, float(it[2]) * 1.5), Vector2(0.05, float(it[2]) * 1.5), Vector2(0.12, float(it[2]) * 1.15), Vector2(0.03, float(it[2]) * 1.05)], 0.004, 0.002), on.call(it[0], it[1], 1), PAPER)
			to.add(Painted.relief(Painted.round_edge(0.2, 22), 0.006, 0.003), on.call(0.35, 2.02, 1), MUSTARD)
			to.add(Painted.relief(Things.blob([Vector2(-1.1, 0.0), Vector2(-1.1, 1.05), Vector2(-0.6, 1.28), Vector2(-0.1, 1.0), Vector2(0.4, 1.12), Vector2(1.1, 0.9), Vector2(1.1, 0.0)], 6).map(func(p: Vector2) -> Vector2: return p.clamp(Vector2(-half, 0.0), Vector2(half, 9.0))), 0.006, 0.002), on.call(0.0, 0.0, 2), land)
			# The road winds down the hill.
			for wide: Array in [[0.085, road, 3], [0.008, PAPER, 5]]:
				to.add(Painted.tube([Vector3(-0.75, 1.12, 0), Vector3(-0.35, 0.92, 0), Vector3(-0.62, 0.70, 0), Vector3(0.1, 0.62, 0), Vector3(0.45, 0.42, 0), Vector3(-0.05, 0.22, 0), Vector3(-0.3, 0.02, 0)].map(func(p: Vector3) -> Vector3: return p), wide[0], 6, 4), on.call(0.0, 0.0, wide[2]) * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.12)), Vector3.ZERO), wide[1])
			# A red barn, a pond, and a few cars on the road.
			var barn: Transform3D = on.call(0.72, 0.98, 3)
			to.add(Painted.relief([Vector2(-0.16, 0.0), Vector2(-0.16, 0.2), Vector2(-0.1, 0.3), Vector2(0.0, 0.35), Vector2(0.1, 0.3), Vector2(0.16, 0.2), Vector2(0.16, 0.0)], 0.01, 0.003), barn, Building.OCHRE)
			to.add(Painted.block(Vector3(0.11, 0.14, 0.012), 0.002), b.shift(barn, 0.0, 0.075, 0.012), PAPER)
			to.add(Painted.block(Vector3(0.085, 0.12, 0.012), 0.002), b.shift(barn, 0.0, 0.07, 0.016), Building.OCHRE)
			to.add(Painted.relief(Things.blob([Vector2(-0.2, 0.0), Vector2(0.0, 0.1), Vector2(0.22, 0.02), Vector2(0.02, -0.09)]), 0.006, 0.003), on.call(-0.72, 0.42, 3), Things.HUES[3][1])
			for it: Array in [[-0.15, 0.66, 0], [0.32, 0.5, 1], [-0.45, 0.98, 3]]:
				to.add(Painted.block(Vector3(0.09, 0.045, 0.02), 0.008), on.call(it[0], it[1], 5), Things.HUES[it[2]][0])
		else:
			to.add(Painted.relief([Vector2(-half, 0.0), Vector2(-half, 0.92), Vector2(-0.3, 1.02), Vector2(0.1, 0.9), Vector2(half, 0.94), Vector2(half, 0.0)], 0.006, 0.002), on.call(0.0, 0.0, 2), land)
		for it: Array in ([[0.8, 2.35], [-0.35, 2.3], [-0.85, 1.75], [0.05, 1.62]] if big else [[0.2, 2.3], [-0.3, 1.8]]):
			to.add(Painted.relief(Things.blob([Vector2(-0.18, -0.05), Vector2(-0.12, 0.05), Vector2(-0.02, 0.09), Vector2(0.1, 0.06), Vector2(0.18, -0.04), Vector2(0.0, -0.06)]), 0.006, 0.003), on.call(it[0], it[1], 1), PAPER)
		for k in 7 if big else 3:
			var tree: Transform3D = on.call(half * 0.9 - k * 0.31, [1.0, 0.84, 0.5, 0.3, 0.86, 0.7, 0.28][k], 3)
			to.add(Painted.relief([Vector2(-0.06, 0.0), Vector2(0.0, 0.17), Vector2(0.06, 0.0)], 0.008, 0.003), tree, MINT)


# ------------------------------------------------------------ the kitchen

## A sink, coffee, a table for changing babies with a soft mat, an armchair to feed them in, a mirror with a curtain to try
## clothes on, and the shut door of the toilet.
func _kitchen() -> void:
	var to := b.fine
	b.part("porch")
	# The toilet: two thin walls and a door in the one toward the shop.
	var inner := b.inner
	inner.put(Painted.block(Vector3(WC.size.x, SIDE_CEIL - FLOOR_Y, 0.07), 0.004), Vector3(WC.get_center().x, (SIDE_CEIL + FLOOR_Y) * 0.5, WC.position.y + 0.035), PAPER)
	inner.put(Painted.block(Vector3(0.07, SIDE_CEIL - FLOOR_Y, WC.size.y), 0.004), Vector3(WC.end.x - 0.035, (SIDE_CEIL + FLOOR_Y) * 0.5, WC.get_center().y), PAPER)
	b.solid(Transform3D.IDENTITY, Vector3(WC.size.x, 2.4, WC.size.y), Vector3(WC.get_center().x, 1.4, WC.get_center().y), "wall")
	var door := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(WC.end.x, FLOOR_Y, WC.get_center().y + 0.02))
	to.add(Painted.block(Vector3(0.92, 1.98, 0.04), 0.01), b.shift(door, 0.0, 0.99), METAL)
	to.add(Painted.block(Vector3(0.78, 1.9, 0.04), 0.012), b.shift(door, 0.0, 0.95, 0.018), CHEEK)
	to.add(Painted.ball(0.032, 8, 5), b.shift(door, -0.30, 0.9, 0.055), METAL)
	to.add(Painted.relief(Painted.round_edge(0.15, 20), 0.012, 0.004), b.shift(door, 0.0, 1.38, 0.038), PAPER)
	to.add(Painted.letters("wc", 0.12, 0.012), b.shift(door, 0.0, 1.335, 0.052), NAVY)
	# The mirror at the end of the passage, and its curtain.
	var mirror := _in("side_back", -6.58, FLOOR_Y)
	to.add(Painted.plate([Vector2(-0.26, 0.05), Vector2(-0.26, 1.4), Vector2(-0.18, 1.58), Vector2(0.0, 1.66), Vector2(0.18, 1.58), Vector2(0.26, 1.4), Vector2(0.26, 0.05)], 0.04, 0.01), b.shift(mirror, 0.0, 0.0, 0.03), PINE)
	to.add(Painted.relief([Vector2(-0.21, 0.1), Vector2(-0.21, 1.38), Vector2(-0.14, 1.53), Vector2(0.0, 1.6), Vector2(0.14, 1.53), Vector2(0.21, 1.38), Vector2(0.21, 0.1)], 0.006, 0.002), b.shift(mirror, 0.0, 0.0, 0.05), [Color("dcecee"), Color("b7cfd6")])
	to.add(Painted.tube([Vector3(0.47, 1.9, -0.13), Vector3(-0.50, 1.9, -0.13)], 0.014, 6, 1), mirror, NAVY)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			to.add(Painted.drum(0.040, 0.032, 1.72, 7), b.shift(mirror, s * (0.45 - 0.062 * k), 0.17, 0.12 + 0.03 * (k % 2)), [MUSTARD, Painted.tone(MUSTARD, 0.12)][k % 2])
	b.solid(mirror, Vector3(0.95, 1.7, 0.1), Vector3(0.0, 0.85, -0.05), "thing")
	# The kitchen itself.
	b.part("up")
	var wall := _in("side_left", 0.0, FLOOR_Y)   # (its x is the z of the house)
	to.add(Painted.block(Vector3(0.52, 1.5, 0.5), 0.03), b.shift(wall, 0.42, 0.76, 0.26), PAPER)
	to.add(Painted.block(Vector3(0.50, 0.012, 0.01), 0.0), b.shift(wall, 0.42, 1.0, 0.512), SLIT)
	for y: float in [0.86, 1.2]:
		to.add(Painted.block(Vector3(0.022, 0.2, 0.03), 0.006), b.shift(wall, 0.24, y, 0.52), METAL)
	Things.mouse_face(to, b.shift(wall, 0.46, 1.26, 0.512), 0.06, 0.005)
	for it: Array in [[0.52, 0.7, 0], [0.38, 0.62, 3], [0.55, 0.52, 1]]:
		to.add(Painted.relief(Painted.round_edge(0.022, 9), 0.01, 0.003), b.shift(wall, it[0], it[1], 0.512), Things.HUES[it[2]][0])
	to.add(Painted.block(Vector3(1.36, 0.76, 0.46), 0.012), b.shift(wall, -0.55, 0.38, 0.24), AQUA)
	to.add(Painted.block(Vector3(1.40, 0.04, 0.52), 0.01), b.shift(wall, -0.55, 0.78, 0.26), PINE)
	for k in 3:
		to.add(Painted.block(Vector3(0.42, 0.62, 0.02), 0.01), b.shift(wall, -0.10 - 0.45 * k, 0.38, 0.475), Painted.tone(AQUA, 0.08))
		to.add(Painted.block(Vector3(0.12, 0.016, 0.02), 0.004), b.shift(wall, -0.10 - 0.45 * k, 0.62, 0.49), Building.GILT)
	to.add(Painted.block(Vector3(0.40, 0.012, 0.30), 0.03), b.shift(wall, -0.25, 0.803, 0.26), METAL)
	to.add(Painted.block(Vector3(0.33, 0.012, 0.23), 0.02), b.shift(wall, -0.25, 0.808, 0.26), SLATE)
	to.add(Painted.tube([Vector3(-0.25, 0.80, -0.07), Vector3(-0.25, 1.0, -0.07), Vector3(-0.25, 1.02, -0.20), Vector3(-0.25, 0.95, -0.22)], 0.013, 6, 3), wall, METAL)
	# The coffee machine, mugs, and a bowl of apples.
	var coffee := b.shift(wall, -0.72, 0.80, 0.22)
	to.add(Painted.block(Vector3(0.2, 0.06, 0.24), 0.015), b.shift(coffee, 0.0, 0.03), SLATE)
	to.add(Painted.block(Vector3(0.2, 0.32, 0.09), 0.015), b.shift(coffee, 0.0, 0.16, -0.07), SLATE)
	to.add(Painted.block(Vector3(0.2, 0.08, 0.24), 0.015), b.shift(coffee, 0.0, 0.30), SLATE)
	to.add(Painted.lathe([Vector2(0.05, 0.0), Vector2(0.066, 0.05), Vector2(0.05, 0.11), Vector2(0.0, 0.11)], 12), b.shift(coffee, 0.0, 0.065, 0.03), Building.OCHRE)
	Wares.mug(to, b.shift(wall, -0.96, 0.80, 0.2), 0.09, NAVY)
	Wares.mug(to, b.shift(wall, -1.10, 0.80, 0.28), 0.09, CHEEK, 150.0)
	to.add(Painted.lathe([Vector2(0.05, 0.0), Vector2(0.12, 0.07), Vector2(0.11, 0.07), Vector2(0.0, 0.03)], 14), b.shift(wall, 0.07, 0.80, 0.27), MUSTARD)
	for k in 3:
		to.add(Painted.ball(0.042, 8, 6), b.shift(wall, 0.07 + 0.05 * sin(k * 2.1), 0.87, 0.27 + 0.05 * cos(k * 2.1)), Things.HUES[[0, 2, 0][k]][1])
	b.solid(wall, Vector3(2.0, 1.0, 0.54), Vector3(-0.24, 0.5, -0.27), "thing")
	# The table for changing babies, with a kitten that finds it just right.
	var change := _in("side_front", -7.62, FLOOR_Y)
	for y: float in [0.16, 0.44, 0.74]:
		to.add(Painted.block(Vector3(0.94, 0.03, 0.48), 0.006), b.shift(change, 0.0, y, 0.26), PAPER)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.035, 0.86, 0.48), 0.006), b.shift(change, s * 0.46, 0.43, 0.26), PAPER)
	to.add(Painted.block(Vector3(0.84, 0.07, 0.42), 0.03), b.shift(change, 0.0, 0.785, 0.26), CHEEK)
	to.add(Painted.block(Vector3(0.84, 0.12, 0.06), 0.03), b.shift(change, 0.0, 0.82, 0.07), CHEEK)
	Wares.blankets(to, b.shift(change, 0.22, 0.455, 0.26), 0.34, 3, dice, 2)
	Wares.basket(to, b.shift(change, -0.2, 0.455, 0.26), 0.14, 0.13, Wares.STRAW, [PAPER, AQUA], 0.045, dice, false)
	Wares.blankets(to, b.shift(change, -0.18, 0.175, 0.26), 0.36, 4, dice, 4)
	b.solid(change, Vector3(0.98, 0.9, 0.5), Vector3(0.0, 0.45, -0.25), "thing")
	a_cat(change * Vector3(0.12, 0.82, -0.27), 160.0, {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.WHITE, "stripes": Cast.TABBY}, "loaf", "up").scale = Vector3.ONE * 0.8
	_wave_shelf(to, b.shift(change, 0.0, 1.42), 0.8, MINT)
	for k in 3:
		to.add(Painted.block(Vector3(0.13, 0.09, 0.11), 0.02), b.shift(change, 0.28 - 0.15 * k, 1.465, 0.075), PAPER)
	Things.plush(to, b.shift(change, -0.25, 1.42, 0.075), 0, 0.55)
	# An armchair.
	b.part("up")
	var chair := Transform3D(Basis(Vector3.UP, -PI * 0.86), Vector3(-6.54, FLOOR_Y, -1.76))
	to.add(Painted.block(Vector3(0.56, 0.2, 0.54), 0.06), b.shift(chair, 0.0, 0.2), MINT)
	to.add(Painted.block(Vector3(0.44, 0.12, 0.46), 0.05), b.shift(chair, 0.0, 0.33, 0.03), Painted.tone(MINT, 0.08))
	to.add(Painted.block(Vector3(0.58, 0.62, 0.14), 0.06), b.shift(chair, 0.0, 0.52, -0.24, Vector3(8.0, 0.0, 0.0)), MINT)
	for s: float in [-1.0, 1.0]:
		to.add(Painted.block(Vector3(0.12, 0.34, 0.5), 0.05), b.shift(chair, s * 0.30, 0.32, 0.0), MINT)
	to.add(Painted.block(Vector3(0.28, 0.24, 0.1), 0.045), b.shift(chair, 0.08, 0.52, -0.12, Vector3(16.0, 0.0, 9.0)), MUSTARD)
	b.solid(chair, Vector3(0.66, 0.4, 0.5), Vector3(0.0, 0.2, 0.04), "thing")
	a_seat(b.shift(chair, 0.0, 0.0, 0.05), 0.39).near = 0.9
	b.part("middle")
	var rug := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-7.15, FLOOR_Y + 0.004, -0.55))
	to.add(Painted.relief(Things.cloud(Vector2(0.62, 0.7), 5, 0.05, 0.5), 0.012, 0.005), rug, MUSTARD)
	to.add(Painted.relief(Things.cloud(Vector2(0.52, 0.6), 5, 0.05, 0.5), 0.006, 0.003), rug.translated(Vector3(0.0, 0.012, 0.0)), PAPER)
	b.part("roof")
	to.put(Painted.ball(0.15, 14, 8), Vector3(-7.2, 2.2, -0.55), GLOW)
	to.add(Painted.tube([Vector3(-7.2, 2.34, -0.55), Vector3(-7.2, SIDE_CEIL, -0.55)], 0.01, 4, 1), Transform3D.IDENTITY, NAVY)


# ------------------------------------------------------------ those who keep it

func _people() -> void:
	jenni = CatPerson.new()
	jenni.look = {"kind": "girl", "hair": "ponytail", "hair_color": "honey", "skin": "sunray", "eyes": "lake", "brows": "soft", "ears": "cat", "tail": "slim", "extra": "rosy", "own": "dungarees"}
	jenni.tall = 1.46
	jenni.work = "till"
	jenni_cat = _stand("Jenni", jenni, Vector3(COUNTER + 0.94, FLOOR_Y, -1.75), 90.0)
	jenni_cat.listening = false
	santtu = CatPerson.new()
	santtu.look = {"kind": "girl", "hair": "high_buns", "hair_color": "nut", "skin": "sunray", "eyes": "forest", "brows": "soft", "ears": "tipped", "tail": "striped", "extra": "none", "own": "cardigan"}
	santtu.wearing = {"glasses": "glasses_round"}
	santtu.tall = 1.14
	santtu.work = "hang"
	santtu.holds = Things.garment(1, Things.HUE.GREEN, 3)
	santtu_cat = _stand("Santtu", santtu, Vector3(3.05, FLOOR_Y, 1.75), 8.0)


func _stand(called: String, who: CatPerson, at: Vector3, turn: float) -> StoryCat:
	who.player = world.player if world != null else null
	var it := StoryCat.new()
	it.cat_name = called
	it.model = who
	it.name_height = who.tall + 0.22
	it.voice = "blip"
	it.player = who.player
	it.position = at
	it.rotation_degrees.y = turn
	it.talk = func() -> void: pass
	it.set_meta("side", Building.PART["middle"])
	add_child(it)
	in_the_way.append(it)
	# (In a room the camera comes close to them: then their names step aside.)
	for sign in it.find_children("*", "Label3D", true, false):
		sign.visibility_range_begin = 2.6
	return it


func prompt() -> String:
	return "[E]  " + (str(at_the_counter[0]) if at_the_counter.size() > 0 else _title)


func interact(who: Node) -> void:
	if at_the_counter.size() > 0:
		(at_the_counter[1] as Callable).call()
	else:
		super(who)


## What she has sold lately hangs on the rail by the painted wall, so that she sees it there.
func _hang_hers() -> void:
	var book: Variant = Game.extra.get(SecondHand.KEY)
	var list: Array = []
	if typeof(book) == TYPE_DICTIONARY and typeof(book.get("hers")) == TYPE_ARRAY:
		list = book["hers"].filter(func(id: Variant) -> bool: return typeof(id) == TYPE_STRING and Items.ITEMS.get(id, {}).get("wear", "") in ["dress", "shirt", "jacket", "legs"]).slice(0, 4)
	if list == _shown_hers:
		return
	_shown_hers = list.duplicate()
	if _hers != null:
		_go_with.erase(_hers)
		_hers.queue_free()
	_hers = Node3D.new()
	_hers.set_meta("side", Building.PART["right"])
	add_child(_hers)
	_go_with.append(_hers)
	for i in list.size():
		var paint := Painted.new()
		Wear.hanger(paint, Transform3D.IDENTITY)
		var hook := paint.shown(false)
		hook.transform = Building.shift(_in("turn", 1.38 - i * 0.22, RAIL_HIGH), 0.0, 0.0, 0.38) * Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.15 * (1.0 if i % 2 else -1.0)), Vector3.ZERO)
		var it := Wear.piece(list[i])
		it.position.y = -0.07 if Items.ITEMS[list[i]]["wear"] != "legs" else -0.05
		hook.add_child(it)
		_hers.add_child(hook)


# ------------------------------------------------------------ hide and seek

func _hiding() -> void:
	mouse = Node3D.new()
	mouse.add_child(Things.toy_mouse().shown(true))
	add_child(mouse)
	_mouse_word = Touchable.new()
	_mouse_word.word = "Löytyi!"
	_mouse_word.near = 1.15
	_mouse_word.rest = 3.0
	_mouse_word.done = _find
	add_child(_mouse_word)
	hide_at = randi() % HIDES.size()
	_hide()


## Into the next place: never the same twice.
func _hide() -> void:
	hide_at = (hide_at + 1 + randi() % (HIDES.size() - 1)) % HIDES.size()
	mouse.position = HIDES[hide_at][0]
	mouse.rotation = Vector3(0.0, deg_to_rad(HIDES[hide_at][1]), 0.0)
	mouse.scale = Vector3.ONE
	_mouse_word.position = mouse.position


## She has found it: it jumps out, squeaks, and is gone to hide again. The first ones of a day are worth a coin.
func _find() -> void:
	if _hop >= 0.0:
		return
	_hop = 0.0
	found += 1
	Sfx.play("cat_squeak", 4.0, 1.25)
	Puffs.stars(self, mouse.global_position + global_basis.y.normalized() * 0.4, global_basis.y.normalized())
	world.player.girl.celebrate()
	var today := Time.get_date_string_from_system()
	var seen: Variant = Game.extra.get("piilo_mouse")
	if typeof(seen) != TYPE_DICTIONARY or seen.get("day") != today:
		seen = {"day": today, "many": 0}
	seen["many"] = int(seen.get("many", 0)) + 1
	Game.extra["piilo_mouse"] = seen
	if seen["many"] <= 5:
		Game.coins += 1
		Sfx.play("coin", -4.0)
		Game.changed.emit()


func _near(delta: float, _at: Vector3) -> void:
	if inside:
		_hang_hers()
	if _hop < 0.0:
		# It cannot keep quite still.
		mouse.rotation.z = 0.05 * sin(Time.get_ticks_msec() * 0.004) * (1.0 if fmod(Time.get_ticks_msec() * 0.001, 5.0) < 0.9 else 0.0)
		return
	_hop += delta
	var up := 0.5 * absf(sin(minf(_hop, 1.35) * PI / 0.45))
	mouse.position = (HIDES[hide_at][0] as Vector3) + Vector3(0.0, up, 0.0)
	mouse.rotation.y = deg_to_rad(HIDES[hide_at][1]) + minf(_hop, 1.35) * TAU / 1.35
	mouse.scale = Vector3.ONE * (1.0 - smoothstep(1.5, 1.8, _hop))
	if _hop > 2.0:
		_hop = -1.0
		_hide()
