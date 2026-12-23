extends "res://scripts/shop_house.gd"
## Vaatekauppa: a tall rose house of lying boards under a plum roof, with a round tower at its corner that wears a
## straw hat: a whole one, with a scarlet ribbon, flowers and a nest of birds. Its doorstep is a button, its sign a
## measuring tape, and a thread from a giant spool sews the front together. In the round window stand dress forms in
## real clothes of the game. Inside there is a mirror in which she sees herself (mirror_twin.gd) with a stage to twirl
## on, and a booth where she tries on whole outfits (try_on.gd). From the spool one gets on the awning, and from there,
## if one bounces well, up on the brim of the hat.

const Wares := preload("res://scripts/wares.gd")
const Sweets := preload("res://scripts/sweets.gd")
const Wear := preload("res://scripts/shop_wear.gd")
const TryOn := preload("res://scripts/try_on.gd")
const MirrorTwin := preload("res://scripts/mirror_twin.gd")
const Touchable := preload("res://scripts/touchable.gd")
const Puffs := preload("res://scripts/puffs.gd")

const WALL := [Color("f7bcae"), Color("d8948f")]
const ROOF := [Color("94729f"), Color("684b73")]
const TRIM := Building.CORNER
const STRAW := [Color("f4d98a"), Color("cfa854")]
const PLUM := [Color("a884b4"), Color("7b5a88")]
const FLOOR := [Color("e4bd86"), Color("b58d5c")]
const PAPER := [Color("fbead2"), Color("dcc3a2")]
const PAPER_STRIPE := [Color("f7d3c4"), Color("d9a99c")]
const STONE_PINK := [Color("d9c3b0"), Color("a99280")]

## The room: how far its middle is behind the place of the shop, its front wall, floor, ceiling and the top of the walls.
const BACK := 0.35
const FRONT := BACK - 2.45
const FLOOR_Y := 0.3
const CEIL := 3.15
const TOP := 4.95
const X := 3.3
const Z1 := BACK + 2.25
## The middle of the door, of the tower at the corner, and how wide that is round.
const DOOR := 0.5
const TOWER := Vector2(-2.38, FRONT)
const R := 1.32
const TOWER_TOP := 5.15
const SHOW := 0.62    # the floor of the show window
const HAT := 5.26
const BRIM := 2.12
## The hollow behind the mirror, the stage before it, and the booth.
const GLASS_Z := 1.2
const MIRROR_X := -2.57
const STAGE := Vector2(MIRROR_X, 0.5)
const BOOTH := Vector2(2.42, 1.62)
const SPOOL := Vector2(4.25, -2.75)

var dice := RandomNumberGenerator.new()
var booth: TryOn
var mirror: MirrorTwin
## How often she has twirled on the stage and said hello to the birds.
var twirls := 0
var greetings := 0

var _posing := -1.0     # seconds since she struck a pose before the mirror; less than 0: she does not
var _pose_number := 0
var _birds: Node3D
var _chirp := -1.0


func _build() -> void:
	dice.seed = 21
	b = Building.new(5)
	b.crook = Vector4(0.007, -0.003, 0.002, -0.003)
	bouncy = 0.93
	b.room(7.0, 4.9, FLOOR_Y, TOP, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, BACK)))
	_walls_and_roof()
	_tower()
	_hat()
	_front()
	_round_the_house()
	_inside()
	keeper_at(Vector3(0.4, 0.88, 1.72))
	spots = [Vector3(0.4, 0.4, 0.42)]
	yard = [SPOOL, SPOOL + Vector2(0.72, -0.62), Vector2(-1.8, 4.3), Vector2(0.2, 4.4), Vector2(2.0, 4.3)]
	room = AABB(Vector3(-3.5, 0.0, FRONT), Vector3(7.0, CEIL, 4.9))
	plot = Rect2(-4.0, -4.2, 9.2, 8.0)
	porches = [AABB(Vector3(TOWER.x - R, 0.0, FRONT - R), Vector3(R * 2.0, 2.8, R)), AABB(Vector3(-1.2, 0.0, FRONT - 1.1), Vector3(4.7, 2.2, 1.2))]
	cut_room({"front": ["porch"], "left": ["porch"]})
	cuts.append([Vector3.UP, CEIL - 0.1, [Building.PART["roof"]], []])
	door_bell(Vector3(DOOR, 2.42, FRONT + 0.2))
	lamps = [[Vector3(0.0, 2.3, 0.1), 3.7]]


## Seen from the hollow behind the mirror the shelves would hide her too.
func _more_cuts(want: Array, at: Vector3, eye: Vector3) -> void:
	if eye.z > GLASS_Z - 0.05 and eye.x < -1.75 and at.z < GLASS_Z:
		want[Building.PART["back"]] = 1.0


# ------------------------------------------------------------ the house from outside

func _walls_and_roof() -> void:
	# First the holes one sees through, from both sides; then the inside; then the windows that only shine.
	var door := b.hole("front", DOOR, FLOOR_Y, 2.1, 2.15, 0.4)
	var show := b.hole("front", 2.55, 1.0, 1.4, 1.15)
	b.hole("front", TOWER.x + 0.03, FLOOR_Y, 2.06, 2.4, 0.4)
	var side_1 := b.hole("right", -1.05, 1.98, 0.85, 0.72)
	var side_2 := b.hole("right", 0.55, 1.98, 0.85, 0.72)
	_papered_walls()
	var up := []
	for it: Array in [["front", 0.05], ["front", 2.62], ["right", -1.2], ["right", 0.35], ["right", 1.55], ["left", 1.3], ["left", 0.1], ["back", -2.1], ["back", 2.1]]:
		up.append(b.hole(it[0], it[1], 3.82, 0.74, 0.86, 0.45))
	var side_3 := b.hole("left", 1.15, 1.05, 0.8, 1.15, 0.3)
	var back_door := b.hole("back", 0.75, FLOOR_Y, 0.78, 1.62, 0.5)
	var back_1 := b.hole("back", -1.3, 1.1, 0.95, 1.0)
	b.foot(STONE_PINK, 0.65, 0.08)
	b.walls("clap", WALL, TRIM)
	b.hip_roof(7.35, ROOF, 2.3, {"over": 0.46, "bell": 0.44, "sag": 0.12, "curl": 0.22, "each": 0.48, "rows": 11, "rafters": false, "ridge": Painted.tone(ROOF, -0.2)})
	b.window(show, [], TRIM, {"through": true, "down": 2, "across": 0})
	for it: Dictionary in [side_1, side_2]:
		b.window(it, [], TRIM, {"through": true, "down": 1, "across": 0})
	b.seen_from(4.0)
	for i in up.size():
		var more := {"curtains": [Pal.WHITE, PAPER_STRIPE][i % 2], "frame": 0.1}
		if i < 2:
			more["flowers"] = [2, 1, 2]
			more["box"] = PLUM
		if i in [1, 6]:
			more["cat"] = 0.08
		b.window(up[i], PLUM if i < 2 else [], TRIM, more)
	b.seen_from()
	b.window(side_3, PLUM, TRIM, {"curtains": Pal.WHITE, "flowers": [1, 2, 4], "cut": "heart"})
	b.window(back_1, PLUM, TRIM, {"curtains": PAPER_STRIPE, "cut": "heart"})
	b.door(back_door, PLUM, TRIM, {"cut": "heart"})
	b.part("front")
	b.casing(b.on("front"), door, 0.17, 0.1, TRIM, false)
	# The cornice under the eaves, with little brackets.
	for side: String in ["front", "back", "left", "right"]:
		b.part(side)
		var x := b.half(side)
		b.out.add(Painted.bar([Vector3(-x - 0.05, TOP - 0.08, -0.07), Vector3(x + 0.05, TOP - 0.08, -0.07)], 0.2, 0.12, Vector3.FORWARD, 0.03, 0), b.on(side), TRIM)
		var many := roundi(x * 2.0 / 0.5)
		for i in many:
			b.out.add(Painted.block(Vector3(0.09, 0.2, 0.16), 0.03), b.shift(b.on(side), ((i + 0.5) / many - 0.5) * x * 2.0, TOP - 0.27, 0.07), TRIM)
	b.part("roof")
	b.seen_from(4.0)
	b.dormer("front", 1.1, 5.12, -0.42, 1.15, 0.66, WALL, ROOF, {"arch": 0.7, "deep": 1.7, "ears": "cat", "ear_size": 0.62})
	b.dormer("right", 0.0, 5.12, -0.42, 1.0, 0.6, WALL, ROOF, {"arch": 0.7, "deep": 1.6})
	# A slim chimney.
	b.chimney(b.place(2.35, 5.3, 1.35), 2.35, 0.52, true, Building.STONE_WARM)
	b.seen_from()


## Paper with broad stripes over white boards, all round the room.
func _papered_walls() -> void:
	for side: String in ["front", "back", "left", "right"]:
		b.inside(side, PAPER, 0.92, TRIM, 0.2, PLUM)
		var x := b.half(side)
		var many := roundi(x * 2.0 / 0.3)
		var edges := []
		for i in range(1, many):
			edges.append(-x + x * 2.0 * i / many)
		var picked := []
		for s: Array in b.cut(side, PackedVector2Array([Vector2(-x, CEIL + 0.05), Vector2(x, CEIL + 0.05)]), edges, false, FLOOR_Y + 0.96):
			if floori((float(s[0]) + x + 0.001) / (x * 2.0) * many) % 2 == 0:
				picked.append(s)
		b.inner.add(Building.flat(picked, 0.193, true), b.on(side), PAPER_STRIPE)


# ------------------------------------------------------------ the tower and its hat

## A piece of a round wall of the tower, from `a0` to `a1` degrees (0 is the front, 90 the side of the door), from
## `y0` to `y1`, `r0` metres wide round below and `r1` above.
func _arc(to: Painted, a0: float, a1: float, y0: float, y1: float, r0: float, r1: float, colors: Array, inward := false, grain := 0.0, each := 13.0) -> void:
	var many := maxi(1, ceili(absf(a1 - a0) / each))
	var low := []
	var high := []
	for i in many + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / many))
		low.append(Vector3(sin(a) * r0, y0, -cos(a) * r0))
		high.append(Vector3(sin(a) * r1, y1, -cos(a) * r1))
	to.add(Painted.sheet([low, high], false, not inward), Transform3D(Basis.IDENTITY, Vector3(TOWER.x, 0.0, TOWER.y)), colors, grain)


## A frame on the wall of the tower: its -Z looks out.
func _on_tower(degrees: float, y: float, r := R) -> Transform3D:
	var a := deg_to_rad(degrees)
	return Transform3D(Basis(Vector3.UP, -a), Vector3(TOWER.x + sin(a) * r, y, TOWER.y - cos(a) * r))


func _tower() -> void:
	b.part("porch")
	var middle := Transform3D(Basis.IDENTITY, Vector3(TOWER.x, 0.0, TOWER.y))
	var from := -128.0
	var to := 90.0
	# The foot of stones.
	_arc(b.out, from, to, -0.62, 0.33, R + 0.07, R + 0.05, Building.MORTAR)
	for row in 2:
		var many := 15
		for i in many:
			var at := _on_tower(lerpf(from, to, (i + 0.5 + row * 0.35) / many), -0.05 + row * 0.24, R + 0.06)
			b.out.add(Building.stone_shape(b.rng.randi() % 6), b.sized(at, Vector3(0.36, 0.26, 0.2)), b.pick([STONE_PINK, Building.STONE_WARM, Building.STONE, STONE_PINK]))
	# White panels under the show window, inside and out.
	_arc(b.out, from, to, 0.32, SHOW + 0.06, R + 0.02, R + 0.02, TRIM)
	_arc(b.inner, from, to, SHOW, SHOW + 0.06, R - 0.07, R - 0.07, TRIM, true)
	var panes := 6
	var step := (to - from) / panes
	var glass := [[Color("f6c9c0")], [Color("fbe6a6")], [Color("bfe3cf")], [Color("c3dcea")], [Color("e2c9e8")]]
	for y: Array in [[SHOW + 0.07, 0.09, 0.09], [0.34, 0.07, 0.07], [2.06, 0.05, 0.03], [2.42, 0.09, 0.06], [2.86, 0.11, 0.1], [TOWER_TOP - 0.1, 0.2, 0.12]]:
		var line := []
		for i in 25:
			var a := deg_to_rad(lerpf(from, to, i / 24.0))
			line.append(Vector3(sin(a) * (R + 0.01 + float(y[2]) * 0.3), y[0], -cos(a) * (R + 0.01 + float(y[2]) * 0.3)))
		b.out.add(Painted.bar(line, y[1], float(y[2]) + 0.05, Vector3.UP, 0.02, 0) if y[1] < 0.06 else Painted.bar(line, float(y[2]) + 0.06, y[1], Vector3.UP, 0.02, 0), middle, TRIM)
	for i in panes + 1:
		var at := _on_tower(from + step * i, 0.0)
		b.out.add(Painted.bar([Vector3(0, SHOW + 0.05, 0.02), Vector3(0, 2.45, 0.02)], 0.085, 0.1, Vector3.FORWARD, 0.02, 0), at, TRIM)
		if i < panes:
			# A panel below, and coloured glass above.
			var mid := _on_tower(from + step * (i + 0.5), 0.0, R + 0.0)
			b.out.add(Painted.block(Vector3(0.5, 0.17, 0.03), 0.012), b.shift(mid, 0.0, 0.5, 0.02), WALL)
			for k in 3:
				var a0 := from + step * (i + (k + 0.12) / 3.0)
				var a1 := from + step * (i + (k + 0.88) / 3.0)
				for inward: bool in [false, true]:
					_arc(b.out if not inward else b.inner, a0, a1, 2.1, 2.38, R - 0.01, R - 0.01, glass[(i * 3 + k) % 5], inward)
	# The band over the window, and the round wall above it up to the hat.
	_arc(b.out, from, to, 2.4, 2.84, R, R, WALL)
	_arc(b.inner, from, to, 2.38, 2.8, R - 0.06, R - 0.06, TRIM, true)
	b.inner.add(Painted.lathe([Vector2(0.0, 0.0), Vector2(R - 0.02, 0.0)], 22), middle.translated(Vector3(0, 2.78, 0)), PAPER)
	var tones := Painted.tones(WALL, 0.045)
	var y := 2.9
	var row_number := 0
	while y < TOWER_TOP - 0.2:
		# Only what sticks out of the roof goes all the way round.
		var all_round := y > TOP - 0.3
		_arc(b.out, -180.0 if all_round else from, 180.0 if all_round else to + 4.0, y, y + 0.2, R + 0.022, R - 0.004, tones[(row_number * 3) % 4], false, 0.5, 15.0)
		y += 0.19
		row_number += 1
	_arc(b.out, from, to + 4.0, 2.82, TOWER_TOP, R - 0.01, R - 0.01, WALL, false, 0.0, 18.0)
	b.caster.add(Painted.lathe([Vector2(R - 0.01, -0.3), Vector2(R - 0.01, TOWER_TOP)], 14), middle, WALL)
	for turn: float in [-64.0, -8.0, 48.0]:
		var at := _on_tower(turn, 0.0, R + 0.015)
		var it := {"x": 0.0, "y": 3.5, "wide": 0.62, "high": 0.95, "arch": 1.0, "low": 0.0}
		b.casing(at, it, 0.09, 0.09, TRIM, true)
		b.bars(at, it, 1, 1, TRIM, 0.032, -0.05)
		b.pane(at, it, -0.03)
		b.curtains(at, it, PAPER_STRIPE, -0.036)
		b.flower_box(b.shift(at, 0.0, 3.44, 0.03), 0.72, PLUM, [2, 1, 3], 0.2)
	# What is solid of it: its wall all round, and the floor of the show window.
	for i in 7:
		var at := _on_tower(from + (i + 0.5) * (to - from) / 7.0, 0.0, R - 0.05)
		b.solid(at, Vector3(0.78, 3.4, 0.16), Vector3(0.0, 1.2, 0.0), "wall")
	b.solid_post(middle.translated(Vector3(0, 2.86, 0)), R, TOWER_TOP - 2.8, "wall")
	b.solid_post(middle.translated(Vector3(0, -0.4, 0)), R - 0.04, SHOW + 0.4, "floor")
	b.solid(Transform3D.IDENTITY, Vector3(2.06, SHOW + 0.2, 0.26), Vector3(TOWER.x + 0.03, SHOW * 0.5 - 0.1, FRONT + 0.1), "floor")
	_show_window(middle)


## Who stands in the round window: two forms in clothes of the game, hats, a kitten asleep in a hat box.
func _show_window(middle: Transform3D) -> void:
	b.part("porch")
	var to := b.fine
	to.add(Painted.lathe([Vector2(R - 0.03, SHOW), Vector2(0.0, SHOW)], 24), middle, FLOOR)
	to.add(Painted.lathe([Vector2(0.62, SHOW + 0.004), Vector2(0.6, SHOW + 0.016), Vector2(0.0, SHOW + 0.016)], 20), middle.translated(Vector3(0.0, 0, -0.45)), PLUM)
	to.put(Painted.block(Vector3(2.06, 0.05, 0.3), 0.015), Vector3(TOWER.x + 0.03, SHOW - 0.018, FRONT + 0.13), FLOOR, Vector3.ZERO, 1.0, 0.6)
	# In the room it is a round stage: a white front with buttons, and a step to it.
	_arc(to, 88.0, 236.0, FLOOR_Y, SHOW - 0.03, R - 0.05, R - 0.05, TRIM)
	var edge := []
	for i in 14:
		var a := deg_to_rad(lerpf(86.0, 238.0, i / 13.0))
		edge.append(Vector3(sin(a) * (R - 0.04), SHOW - 0.028, -cos(a) * (R - 0.04)))
	to.add(Painted.bar(edge, 0.09, 0.055, Vector3.UP, 0.018, 0), middle, PLUM)
	for i in 6:
		Wear.button(to, _on_tower(106.0 + i * 19.0, (SHOW + FLOOR_Y) * 0.5 - 0.01, R - 0.045), 0.085, Wear.RAINBOW[[0, 3, 5, 9, 1, 7][i]], [], 12)
	_arc(to, 118.0, 186.0, FLOOR_Y, FLOOR_Y + 0.13, R + 0.24, R + 0.24, PLUM)
	var tread := [[], []]
	for i in 7:
		var a := deg_to_rad(lerpf(118.0, 186.0, i / 6.0))
		for k in 2:
			tread[k].append(Vector3(sin(a), 0.0, -cos(a)) * (R + 0.26 - 0.34 * k) + Vector3(0, FLOOR_Y + 0.135, 0))
	to.add(Painted.sheet(tread, false, true), middle, FLOOR, 0.6)
	for a: float in [118.0, 186.0]:
		to.add(Painted.block(Vector3(0.03, 0.14, 0.32), 0.01), _on_tower(a, FLOOR_Y + 0.07, R + 0.1), PLUM)
	for i in 5:
		var ramp := _on_tower(104.0 + i * 24.0, 0.0, 0.0)
		b.solid(ramp * Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0.0, (SHOW + FLOOR_Y) * 0.5, -R - 0.18)), Vector3(0.74, 0.1, 0.56), Vector3(0, -0.05, 0), "floor")
	# One is dressed for a girl and one for a boy.
	var girls := TryOn.pick("girl", _luck(4), {})
	var boys := TryOn.pick("boy", _luck(11), {})
	dressed_form(Transform3D(Basis(Vector3.UP, 0.42), Vector3(TOWER.x - 0.62, SHOW, TOWER.y - 0.42)), _one_piece(girls, "girl"))
	dressed_form(Transform3D(Basis(Vector3.UP, -0.32), Vector3(TOWER.x + 0.5, SHOW, TOWER.y - 0.62)), boys)
	Wear.hat_box(to, Transform3D(Basis(Vector3.UP, 0.3), Vector3(TOWER.x - 0.06, SHOW, TOWER.y - 0.98)), 0.21, 0.15, Pal.ROSE, Wear.BONE, Pal.RED, false)
	a_cat(Vector3(TOWER.x - 0.06, SHOW + 0.075, TOWER.y - 0.98), 40.0, {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "stripes": Cast.TABBY}, "sleep", "porch").scale = Vector3.ONE * 0.8
	Wear.hat_box(to, Transform3D(Basis(Vector3.UP, 0.9), Vector3(TOWER.x + 1.02, SHOW, TOWER.y - 0.3)), 0.16, 0.17, Pal.DENIM, Wear.BONE, Pal.YELLOW)
	Wear.hat_box(to, Transform3D(Basis(Vector3.UP, 0.2), Vector3(TOWER.x - 0.98, SHOW, TOWER.y + 0.16)), 0.17, 0.2, PLUM, Wear.BONE, Pal.RED)


func _luck(number: int) -> RandomNumberGenerator:
	var it := RandomNumberGenerator.new()
	it.seed = number
	return it


## The same outfit with a dress in it, if there is one for sale.
func _one_piece(worn: Dictionary, who: String) -> Dictionary:
	var all: Array = Wear.sold("dress", who)
	if not worn.has("dress") and all.size() > 0:
		Game.put_in(worn, all[all.size() / 2])
	return worn


## A dress form with real clothes on it: those with a pattern are nodes of their own, the others are painted in.
func dressed_form(at: Transform3D, worn: Dictionary, side := "porch") -> void:
	var tall := 0.82
	Wear.form(b.inner, at, tall)
	for part: String in ["dress", "legs", "shirt", "jacket", "neck", "necklace", "head"]:
		if not worn.has(part):
			continue
		var id: String = worn[part]
		var up := {"legs": tall - 0.183, "head": tall + 0.055, "neck": tall, "necklace": tall - 0.03}.get(part, tall) as float
		var there := at * Transform3D(Basis.IDENTITY, Vector3(0.0, up, -0.02 if part == "head" else 0.0))
		if Wear.has_pattern(id):
			var it := Wear.piece(id)
			it.transform = Transform3D(there.basis, b.crooked(there.origin))
			it.set_meta("side", Building.PART[side])
			for shape: GeometryInstance3D in it.find_children("*", "GeometryInstance3D", true, false):
				shape.visibility_range_end = 24.0
			add_child(it)
		else:
			Wear.real(b.inner, there, id, 0.5)


## The straw hat on the tower: a wavy brim, a crown, a scarlet ribbon with a bow, flowers and a nest.
func _hat() -> void:
	b.part("roof")
	var at := Transform3D(Basis.from_euler(Vector3(-0.19, 0.0, 0.09)), Vector3(TOWER.x, HAT, TOWER.y))
	var wave := func(a: float, r: float) -> float:
		var k := clampf((r - 1.1) / (BRIM - 1.1), 0.0, 1.0)
		return k * k * (0.17 * sin(a * 3.0 + 0.7) + 0.06 * sin(a * 5.0 + 2.0)) - 0.12 * k + 0.1 * k * k
	var tones := [STRAW, Painted.tone(STRAW, 0.1), Painted.tone(STRAW, -0.09)]
	var many := 40
	var bands := 6
	for i in bands:
		var r0 := lerpf(1.05, BRIM, float(i) / bands)
		var r1 := lerpf(1.05, BRIM, float(i + 1) / bands)
		var above := [[], []]
		var below := [[], []]
		for k in many:
			var a := TAU * k / many
			for j in 2:
				var r := r1 if j == 0 else r0
				var p := Vector3(sin(a) * r, wave.call(a, r), cos(a) * r)
				above[j].append(p + Vector3(0, 0.05, 0))
				below[j].append(p - Vector3(0, 0.03, 0))
		b.out.add(Painted.sheet(above, true), at, tones[i % 3], 0.5)
		b.out.add(Painted.sheet(below, true, true), at, Painted.tone(tones[i % 3], -0.12), 0.3)
	var rim := []
	for k in many + 1:
		var a := TAU * k / many
		rim.append(Vector3(sin(a) * BRIM, wave.call(a, BRIM) + 0.01, cos(a) * BRIM))
	b.out.add(Painted.tube(rim, 0.052, 5, 1), at, Painted.tone(STRAW, -0.05))
	# The crown, in rings of straw, with a dent on its top.
	var line := [Vector2(1.17, 0.0), Vector2(1.15, 0.22), Vector2(1.13, 0.46), Vector2(1.11, 0.7), Vector2(1.07, 0.94), Vector2(0.98, 1.17), Vector2(0.8, 1.34), Vector2(0.5, 1.4), Vector2(0.22, 1.32), Vector2(0.0, 1.27)]
	for i in line.size() - 1:
		b.out.add(Painted.lathe([line[i], line[i + 1]], 26), at, tones[(i * 2) % 3], 0.4)
	b.out.add(Painted.lathe([Vector2(1.2, 0.04), Vector2(1.185, 0.22), Vector2(1.165, 0.46), Vector2(1.12, 0.47)], 26), at, Pal.RED)
	b.caster.add(Painted.lathe([Vector2(0.0, -0.1), Vector2(BRIM - 0.05, -0.1), Vector2(BRIM - 0.05, 0.05), Vector2(1.1, 0.1), Vector2(1.0, 0.9), Vector2(0.6, 1.2), Vector2(0.0, 1.2)], 18), at, STRAW)
	# The bow, toward the square, and its ends, which hang over the brim and move in the wind.
	var knot := at * Transform3D(Basis(Vector3.UP, 0.55), Vector3(-sin(0.55), 0.24, -cos(0.55)) * Vector3(1.24, 1.0, 1.24))
	Wear.bow(b.out, knot, 0.62, Pal.RED, 0.0)
	for s: float in [-1.0, 1.0]:
		_ribbon_end(knot, s)
	# Flowers beside the bow.
	for it: Array in [[-0.32, 0.27, 0.34, Pal.WHITE], [-0.72, 0.2, 0.27, Pal.YELLOW], [-0.52, 0.52, 0.22, Pal.ROSE], [-1.0, 0.33, 0.2, Pal.WHITE], [1.35, 0.25, 0.25, Pal.ROSE], [1.66, 0.2, 0.2, Pal.WHITE]]:
		var a: float = it[0]
		var there := at * Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -PI * 0.42), Vector3(sin(a) * 1.17, it[1], -cos(a) * 1.17))
		b.blossom(there, it[2], it[3])
		b.out.add(Painted.ball(float(it[2]) * 0.3, 8, 5), there.translated_local(Vector3(0, float(it[2]) * 0.12, 0)), Building.GILT)
		for s: float in [-1.0, 1.0]:
			b.out.add(Building.leaf_shape(), b.sized(there * Transform3D(Basis(Vector3.UP, s * 1.3 + 0.4) * Basis(Vector3.RIGHT, 0.9), Vector3(0, -0.03, 0)), Vector3.ONE * float(it[2]) * 1.5), Pal.LEAF)
	b.solid_post(at.translated_local(Vector3(0, -0.12, 0)), BRIM - 0.12, 0.16, "wall")
	b.solid_post(at, 1.12, 1.28, "wall")
	_nest(at)


## One end of the ribbon: down over the brim, its tip cut like a swallow's tail.
func _ribbon_end(at: Transform3D, s: float) -> void:
	var line := [Vector3(s * 0.05, -0.02, 0.0), Vector3(s * 0.22, -0.16, -0.36), Vector3(s * 0.34, -0.13, -0.78), Vector3(s * 0.4, -0.42, -0.98), Vector3(s * 0.46, -0.95, -0.98), Vector3(s * 0.44, -1.4 - s * 0.12, -0.94)]
	for flip in 2:
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var weights := []
		for i in line.size():
			var p: Vector3 = line[i]
			var w := 0.13 + 0.05 * i / 5.0
			for k in 3:
				var tip := -0.2 if i == line.size() - 1 and k != 1 else 0.0
				points.append(p + Vector3((k - 1) * w, tip, 0.0))
				var up := i < 3
				normals.append((Vector3(0, 1, -0.2) if up else Vector3(0, 0.1, -1)).normalized() * (1.0 if flip == 0 else -1.0))
				weights.append(maxf(0.0, (i - 2) / 3.0))
		b._cloth_piece(points, normals, weights, line.size(), 3, Pal.RED if flip == 0 else Painted.tone(Pal.RED, -0.12), at, flip == 1)


## A nest on the crown with three small birds: they peep when she comes up and says hello.
func _nest(at: Transform3D) -> void:
	var there := at.translated_local(Vector3(0.12, 1.27, -0.1))
	for k in 5:
		b.out.add(Painted.tube(_loop(0.27 - 0.02 * (k % 2), 0.05 + k * 0.035, k * 1.1), 0.035, 5, 1), there, [Wares.STRAW, Wares.STRAW_DARK][k % 2])
	b.out.add(Painted.lathe([Vector2(0.25, 0.06), Vector2(0.0, 0.05)], 10), there, Wares.STRAW_DARK)
	_birds = Node3D.new()
	_birds.transform = Transform3D(there.basis, b.crooked(there.origin))
	for i in 3:
		var bird := Painted.new()
		var coat: Array = [Pal.YELLOW, Pal.DENIM, Pal.ROSE][i]
		bird.put(Painted.ball(0.085, 9, 6), Vector3(0, 0.1, 0), coat, Vector3.ZERO)
		bird.put(Painted.ball(0.06, 9, 6), Vector3(0, 0.205, -0.02), coat)
		bird.put(Painted.lathe([Vector2(0.018, 0.0), Vector2(0.0, 0.045)], 6), Vector3(0, 0.2, -0.07), Pal.GINGER, Vector3(-95, 0, 0))
		for s: float in [-1.0, 1.0]:
			bird.put(Painted.ball(0.012, 6, 4), Vector3(s * 0.03, 0.222, -0.068), Pal.DARK)
			bird.add(Painted.ball(1.0, 8, 5), b.sized(Transform3D(Basis.from_euler(Vector3(0.35, 0.0, s * -0.22)), Vector3(s * 0.076, 0.105, 0.02)), Vector3(0.022, 0.05, 0.07)), Painted.tone(coat, -0.14))
		var it := bird.shown(false)
		it.visibility_range_end = 26.0
		var a := i * TAU / 3.0 + 0.4
		it.position = Vector3(sin(a) * 0.12, 0.05, cos(a) * 0.12)
		it.rotation.y = -a + PI
		_birds.add_child(it)
	_birds.set_meta("side", Building.PART["roof"])
	add_child(_birds)
	var hello := Touchable.new()
	hello.word = "Tervehdi lintuja"
	hello.near = 1.9
	hello.rest = 1.2
	hello.done = func() -> void:
		greetings += 1
		_chirp = 0.0
	hello.position = _birds.position - Vector3(0, 0.9, 0)
	add_child(hello)


func _loop(r: float, y: float, turn: float) -> Array:
	var line := []
	for i in 11:
		var a := i * TAU / 10.0 + turn
		line.append(Vector3(cos(a) * r, y + 0.014 * sin(a * 3.0), sin(a) * r))
	return line


# ------------------------------------------------------------ the front

func _front() -> void:
	b.part("front")
	var at := b.on("front")
	# Curtains tied to both sides of the door, and a hood of cloth over the door and the window.
	for s: float in [-1.0, 1.0]:
		_drape(Transform3D(Basis.IDENTITY, Vector3(DOOR + s * 1.05, 0.0, FRONT + 0.12)), s)
	b.awning(b.shift(at, 1.27, 2.74, 0.02), 4.5, 1.08, 0.5, [Pal.ROSE, TRIM], 13, 0.19, Building.GILT)
	b.solid(at, Vector3(4.5, 0.1, 1.15), Vector3(1.27, 2.42, -0.55), "tent")
	_tape_sign(b.shift(at, 1.27, 2.93, 0.1))
	# The big button between the windows, sewn on, and the seam along the top of the house.
	Wear.button(b.out, b.shift(at, 1.34, 4.26, 0.03), 0.44, Pal.YELLOW, Pal.RED, 24)
	var x := -0.92
	while x < 3.2:
		b.out.add(Painted.tube([Vector3(x, TOP - 0.42, 0.02), Vector3(x + 0.13, TOP - 0.41, -0.06), Vector3(x + 0.27, TOP - 0.42, 0.02)], 0.028, 5, 2), at, Pal.RED)
		x += 0.44
	_doorstep()
	_giant_spool()
	_window_corner()


## A curtain at the side of the door, held by a ribbon.
func _drape(at: Transform3D, s: float) -> void:
	for flip in 2:
		var rows := []
		for it: Array in [[2.32, 0.44, 0.0], [1.9, 0.4, 0.02], [1.45, 0.27, 0.04], [1.22, 0.14, 0.05], [0.95, 0.2, 0.05], [0.33, 0.25, 0.03]]:
			var row := []
			for k in 7:
				var u := k / 6.0
				row.append(Vector3(-s * u * float(it[1]), it[0], float(it[2]) - 0.035 * (1.0 if k % 2 else -1.0)))
			rows.append(row)
		b.inner.add(Painted.sheet(rows, false, (flip == 1) == (s < 0.0)), at, PLUM)
	b.inner.add(Painted.tube([Vector3(0.01 * s, 1.3, -0.05), Vector3(-s * 0.09, 1.21, -0.07), Vector3(-s * 0.17, 1.25, 0.0)], 0.028, 5, 2), at, Building.GILT)


## The name on a measuring tape that is rolled up at both ends.
func _tape_sign(at: Transform3D) -> void:
	var wide := 4.62
	var tall := 0.68
	b.both(Painted.block(Vector3(wide, tall, 0.05), 0.012), b.shift(at, 0.0, tall * 0.5), Wear.TAPE)
	var name_it := Painted.letters("VAATEKAUPPA", 0.4, 0.05)
	b.out.add(name_it, b.shift(at, 0.0, 0.205, 0.025), Pal.RED)
	# Marks and numbers along the lower edge, marks along the upper one.
	var many := 44
	for i in many:
		var x := ((i + 0.5) / many - 0.5) * (wide - 0.1)
		var long := 0.13 if i % 5 == 2 else 0.065
		b.out.add(Building.slat_shape(), b.sized(b.shift(at, x, 0.012, 0.022), Vector3(0.017, long, 0.009)), Wear.INK)
		if i % 2 == 0:
			b.out.add(Building.slat_shape(), b.sized(b.shift(at, x, tall - 0.07, 0.022), Vector3(0.014, 0.058, 0.009)), Wear.INK)
	for s: float in [-1.0, 1.0]:
		var roll := b.shift(at, s * (wide * 0.5 + 0.1), 0.0, 0.05)
		b.both(Painted.lathe([Vector2(0.0, -0.01), Vector2(0.17, -0.01), Vector2(0.175, 0.01), Vector2(0.175, tall - 0.01), Vector2(0.17, tall + 0.01), Vector2(0.0, tall + 0.01)], 14), roll, Painted.tone(Wear.TAPE, 0.05))
		for k in 7:
			var a := k * 0.42 - 1.2
			b.out.add(Building.slat_shape(), b.sized(roll * Transform3D(Basis(Vector3.UP, a), Basis(Vector3.UP, a) * Vector3(0, 0.012, -0.17)), Vector3(0.016, 0.11 if k % 3 == 1 else 0.06, 0.01)), Wear.INK)
	# Its loose end hangs down beside the door.
	var end := b.shift(at, wide * 0.5 + 0.17, 0.05, 0.1)
	for flip in 2:
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var weights := []
		for i in 7:
			for k in 2:
				points.append(Vector3((k - 0.5) * 0.19, -0.26 * i, 0.03 * sin(i * 1.3)))
				normals.append(Vector3(0, 0.1, -1.0).normalized() * (1.0 if flip == 0 else -1.0))
				weights.append(i / 6.0)
		b._cloth_piece(points, normals, weights, 7, 2, Wear.TAPE, end, flip == 1)
	b.solid(at, Vector3(wide, tall, 0.2), Vector3(0, tall * 0.5, 0), "wall")


## The doorstep: a button lying on the ground, big enough to dance on.
func _doorstep() -> void:
	b.part("middle")
	for it: Array in [[1.5, -0.2, 0.12, Pal.YELLOW, 34], [1.06, 0.06, 0.24, Pal.RED, 30]]:
		var r: float = it[0]
		var at := Transform3D(Basis.IDENTITY, Vector3(DOOR, it[1], FRONT - 1.0))
		var high: float = float(it[2]) - float(it[1])
		b.out.add(Painted.lathe([Vector2(r - 0.03, 0.0), Vector2(r, 0.03), Vector2(r, high - 0.06), Vector2(r - 0.05, high), Vector2(r - 0.14, high + 0.012), Vector2(r - 0.2, high - 0.012), Vector2(r - 0.24, high - 0.03), Vector2(0.0, high - 0.026)], it[4]), at, it[3])
	var top := Transform3D(Basis.IDENTITY, Vector3(DOOR, 0.214, FRONT - 1.0))
	for k in 4:
		var a := (k + 0.5) * PI * 0.5
		b.out.put(Painted.lathe([Vector2(0.15, 0.0), Vector2(0.14, 0.006), Vector2(0.0, 0.005)], 12), top * Vector3(cos(a) * 0.32, 0.0, sin(a) * 0.32), Painted.tone(Pal.RED, -0.4))
		b.out.put(Painted.lathe([Vector2(0.19, -0.006), Vector2(0.17, 0.014), Vector2(0.15, 0.01)], 12), top * Vector3(cos(a) * 0.32, 0.0, sin(a) * 0.32), Painted.tone(Pal.RED, 0.12))
	b.solid_mound(Transform3D(Basis.IDENTITY, Vector3(DOOR, -0.12, FRONT - 1.0)), 1.95, 1.12, 0.345)
	b.out.put(Painted.block(Vector3(2.4, 0.16, 0.5), 0.03), Vector3(DOOR, FLOOR_Y - 0.085, FRONT - 0.14), Building.STONE_WARM, Vector3.ZERO, 1.0, 0.0)
	b.solid(Transform3D.IDENTITY, Vector3(2.4, 0.4, 0.5), Vector3(DOOR, FLOOR_Y - 0.2, FRONT - 0.12), "floor")
	# Smaller buttons lie in the grass on the way to the round window.
	for it: Array in [[-1.15, -4.05, 0.24, 3], [-1.85, -4.32, 0.19, 7], [-2.55, -4.38, 0.23, 10], [-3.25, -4.2, 0.18, 5]]:
		var low := Building.ground(it[0], it[1])
		Wear.button(b.out, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(it[0], low + 0.01, it[1])), it[2], Wear.RAINBOW[it[3]], [], 14)


## The spool of scarlet thread at the corner: it holds the thread that sews the house, with the needle stuck in it.
func _giant_spool() -> void:
	b.part("right")
	var low := Building.ground(SPOOL.x, SPOOL.y)
	var at := Transform3D(Basis.IDENTITY, Vector3(SPOOL.x, low - 0.02, SPOOL.y))
	Wear.spool(b.out, at, 0.5, 1.5, Pal.RED, Building.LOG_END, 18)
	b.solid_post(at, 0.49, 1.5, "floor")
	# A pile of buttons to step on.
	var pile := Vector2(SPOOL.x + 0.72, SPOOL.y - 0.62)
	var foot_of_it := Building.ground(pile.x, pile.y) - 0.03
	for i in 4:
		var r: float = [0.47, 0.42, 0.45, 0.4][i]
		Wear.button(b.out, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, i * 0.8), Vector3(pile.x + [0.0, 0.05, -0.03, 0.02][i], foot_of_it + i * 0.17, pile.y + [0.0, -0.03, 0.04, 0.0][i])).scaled_local(Vector3(1, 1, [2.0, 2.3, 2.1, 2.4][i])), r, [Pal.DENIM, Pal.YELLOW, Pal.LEAF, Pal.ROSE][i], [] if i < 3 else TRIM, 18)
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(pile.x, foot_of_it, pile.y)), 0.42, 0.7, "floor")
	var foot := at * Vector3(-0.3, 0.2, -0.42)
	var head := foot + Vector3(0.62, 1.95, -0.2)
	b.out.add(Painted.tube([foot, foot.lerp(head, 0.6), head.lerp(foot, 0.1)], [0.006, 0.028, 0.034], 7, 1), Transform3D.IDENTITY, Wear.STEEL)
	var way := (head - foot).normalized()
	var side := way.cross(Vector3.BACK).normalized()
	var eye := []
	for i in 11:
		var a := i * TAU / 10.0
		eye.append(head.lerp(foot, 0.05) + side * sin(a) * 0.055 + way * cos(a) * 0.15)
	b.out.add(Painted.tube(eye, 0.022, 5, 1), Transform3D.IDENTITY, Wear.STEEL)
	# The thread: from the spool through the eye and up to the seam.
	b.out.add(Painted.tube([at * Vector3(0.46, 1.2, 0.1), at * Vector3(0.66, 1.55, -0.2), head.lerp(foot, 0.05), at * Vector3(0.66, 2.6, -0.1), Vector3(4.05, 3.5, FRONT - 0.32), Vector3(3.55, 4.2, FRONT - 0.12), Vector3(3.26, TOP - 0.42, FRONT + 0.01)], 0.022, 5, 3), Transform3D.IDENTITY, Pal.RED)


## Under the smaller window: tulips in a long box, and a sign toward the road.
func _window_corner() -> void:
	b.part("front")
	b.flower_box(b.shift(b.on("front"), 2.55, 0.93), 1.55, PLUM, [2, 1, 3, 2])
	b.hanging_sign(Transform3D(_on_tower(-78.0, 0.0).basis, _on_tower(-78.0, 3.02, R + 0.03).origin), "button", 0.62, Building.PLASTER, PLUM)


# ------------------------------------------------------------ beside and behind it

func _round_the_house() -> void:
	_outside_rail()
	b.part("right")
	var at := b.on("right")
	b.creeper(at, [Vector2(-2.3, 0.0), Vector2(-2.34, 0.9), Vector2(-2.2, 1.9), Vector2(-1.7, 2.9), Vector2(-0.8, 3.1), Vector2(0.2, 3.05), Vector2(1.1, 3.2)], 0.2, 14, 2)
	var low := Building.ground(3.9, 0.9)
	for it: Array in [[0.35, 0.44, 3], [1.0, 0.36, 7]]:
		Wares.barrel(b.out, b.shift(at, it[0], low, 0.42), 0.24, it[1], Building.TIMBER_PALE, "", dice)
		b.greens(b.shift(at, it[0], low + float(it[1]) + 0.02, 0.42), 0.4, 0.36, [1, 2, 4], 0.3)
		b.solid_post(b.shift(at, it[0], low, 0.42), 0.26, float(it[1]) + 0.1, "thing")
	_dyer()


## On the side toward the park a rail of clothes stands out in the air under a little awning, with a mirror for hats.
func _outside_rail() -> void:
	b.part("left")
	var at := b.on("left")
	b.awning(b.shift(at, -0.36, 2.62, 0.02), 1.85, 0.8, 0.38, [PLUM, TRIM], 7, 0.17, Building.GILT)
	b.solid(at, Vector3(1.85, 0.1, 0.85), Vector3(-0.36, 2.4, -0.42), "tent")
	var low := Building.ground(-3.95, 0.0)
	var frame := Transform3D(Basis.IDENTITY, Vector3(-4.0, low, 0.0))
	var hues := [Pal.RED, Pal.YELLOW, Pal.DENIM, Pal.ROSE, Pal.LEAF, Pal.GINGER]
	Wear.rail(b.out, frame, Vector3(0, 1.16, -0.62), Vector3(0, 1.16, 0.6), dice, ["dress", "coat", "shirt", "knit", "dress", "overall"], hues, 0.19, Building.TIMBER_PALE)
	for z: float in [-0.66, 0.64]:
		b.out.add(Painted.tube([Vector3(0, 0.1, z), Vector3(0, 1.22, z)], 0.024, 7, 1), frame, Building.TIMBER_PALE)
		b.out.add(Painted.bar([Vector3(-0.24, 0.09, z), Vector3(0.0, 0.12, z), Vector3(0.24, 0.09, z)], 0.05, 0.05, Vector3.UP, 0.014), frame, Building.TIMBER_PALE)
		b.out.put(Painted.ball(0.042, 8, 5), frame * Vector3(0, 1.25, z), Pal.RED)
		for x: float in [-0.22, 0.22]:
			b.out.add(Painted.drum(0.055, 0.055, 0.04, 10), frame * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.055, z - 0.02)), Pal.RED)
	b.out.add(Painted.tube([Vector3(0, 0.16, -0.66), Vector3(0, 0.16, 0.64)], 0.02, 6, 1), frame, Building.TIMBER_PALE)
	b.solid(frame, Vector3(0.36, 1.3, 1.45), Vector3(0, 0.6, 0), "thing")
	Wear.hat_box(b.out, frame * Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.05, 0.18, -0.32)), 0.15, 0.2, Pal.ROSE, Wear.BONE, Pal.RED)
	Wear.hat_box(b.out, frame * Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.02, 0.18, 0.08)), 0.17, 0.15, Pal.DENIM, Wear.BONE, Pal.YELLOW)


## Behind the house cloth is dyed: three tubs of colour, and lengths of every colour on the line.
func _dyer() -> void:
	b.part("back")
	var colors := [[Color("e0525a"), Color("ab3645")], [Color("4d9fb0"), Color("33748a")], [Color("eebf4a"), Color("bd9131")]]
	for i in 3:
		var p := Vector2(-2.2 + i * 1.3, 3.75 + 0.18 * (i % 2))
		var low := Building.ground(p.x, p.y)
		var at := Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(p.x, low, p.y))
		b.out.add(Painted.lathe([Vector2(0.36, 0.0), Vector2(0.42, 0.16), Vector2(0.45, 0.46), Vector2(0.45, 0.52), Vector2(0.4, 0.52), Vector2(0.38, 0.4)], 16), at, Building.TIMBER_PALE, 0.6)
		for y: float in [0.13, 0.38]:
			b.out.add(Painted.lathe([Vector2(0.415 + y * 0.09, y - 0.025), Vector2(0.422 + y * 0.09, y + 0.025)], 16), at, Building.IRON)
		b.out.add(Painted.lathe([Vector2(0.4, 0.41), Vector2(0.0, 0.42)], 14), at, colors[i])
		b.out.add(Painted.bar([Vector3(-0.1, 0.42, 0.1), Vector3(-0.1, 0.56, -0.34), Vector3(-0.1, 0.56, -0.44), Vector3(-0.12, 0.3, -0.5), Vector3(-0.09, 0.06, -0.49)], [0.2, 0.26, 0.28, 0.3, 0.32], 0.02, Vector3.UP, 0.006), at, Painted.tone(colors[i], 0.12))
		b.solid_post(at, 0.44, 0.52, "thing")
	b.out.add(Painted.tube([Vector3(-0.75, 0.0, 3.95), Vector3(-0.98, 1.0, 4.0)], 0.02, 6, 1), Transform3D.IDENTITY, Building.LOG_END)
	var ends: Array[Vector3] = []
	for p: Vector2 in [Vector2(-3.1, 5.1), Vector2(0.1, 5.35), Vector2(3.0, 4.9)]:
		ends.append(Vector3(p.x, Building.ground(p.x, p.y) + 1.5, p.y))
	var hues := []
	for i in 10:
		hues.append(Wear.RAINBOW[i])
	b.washing(ends[0], ends[1], ["towel", "towel", "towel", "towel", "towel"], hues.slice(0, 5), Vector2(1.5, 1.5))
	b.washing(ends[1], ends[2], ["towel", "towel", "towel", "towel", "towel"], hues.slice(5, 10), Vector2(0.0, 1.5))


# ------------------------------------------------------------ the inside

func _inside() -> void:
	var to := b.fine
	b.part("middle")
	b.deck(-X - 0.05, X + 0.05, FRONT + 0.02, Z1 + 0.05, FLOOR_Y, FLOOR, 0.24)
	b.solid_walls(0.24, 0.85)
	# The ceiling, with a moulding round it.
	b.part("roof")
	to.add(Painted.sheet([[Vector3(-X - 0.2, CEIL, FRONT), Vector3(X + 0.2, CEIL, FRONT)], [Vector3(-X - 0.2, CEIL, Z1 + 0.2), Vector3(X + 0.2, CEIL, Z1 + 0.2)]], false, true), Transform3D.IDENTITY, PAPER)
	for side: String in ["front", "back", "left", "right"]:
		var h := b.half(side) - 0.2
		to.add(Painted.bar([Vector3(-h, CEIL - 0.07, 0.24), Vector3(h, CEIL - 0.07, 0.24)], 0.14, 0.1, Vector3.BACK, 0.03, 0), b.on(side), TRIM)
	_rug()
	_counter()
	_shelves()
	_mirror_corner()
	_hats_and_ribbons()
	_racks()
	_sewing_corner()
	_chandelier(Vector3(0.1, CEIL, -0.5))
	_booth()
	cat_places = {
		"mirror": Transform3D(Basis(Vector3.UP, PI * 0.8), Vector3(-1.55, FLOOR_Y, 0.1)),
		"counter": Transform3D(Basis(Vector3.UP, PI + 0.4), Vector3(1.35, FLOOR_Y, 0.2)),
		"window": Transform3D(Basis(Vector3.UP, PI), Vector3(TOWER.x, Building.ground(TOWER.x, -4.7), -4.7)),
		"tubs": Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.55, Building.ground(0.5, 4.4), 4.4)),
	}


## A rug like a flower.
func _rug() -> void:
	b.part("middle")
	var at := Transform3D(Basis.IDENTITY, Vector3(DOOR, FLOOR_Y, -0.72))
	var colors := [Pal.ROSE, Wear.BONE, PLUM, Wear.BONE, Pal.YELLOW]
	for i in colors.size():
		var r := 0.96 * (1.0 - i * 0.19)
		var rim := []
		var hub := []
		for k in 40:
			var a := TAU * k / 40.0
			var deep := 0.06 * absf(sin(a * 4.0)) * (1.0 if i < 3 else 0.0)
			rim.append(Vector3(sin(a), 0.0, cos(a)) * (r * (0.94 + deep)) + Vector3(0, 0.006 + i * 0.006, 0))
			hub.append(Vector3(0, 0.008 + i * 0.006, 0))
		b.inner.add(Painted.sheet([rim, hub], true), at, colors[i])


func _counter() -> void:
	b.part("middle")
	var to := b.fine
	var x0 := -0.85
	var x1 := 1.6
	var z := 0.95
	var top := FLOOR_Y + 0.74
	var long := x1 - x0
	var at := Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, FLOOR_Y, z))
	to.add(Painted.block(Vector3(long, 0.7, 0.4), 0.03), b.shift(at, 0.0, 0.35, -0.2), WALL)
	to.add(Painted.block(Vector3(long + 0.06, 0.1, 0.06), 0.018), b.shift(at, 0.0, 0.05, 0.0), PLUM)
	to.add(Painted.block(Vector3(long + 0.04, 0.05, 0.04), 0.014), b.shift(at, 0.0, 0.66, 0.0), PLUM)
	for i in 5:
		var px := (i - 2) * long / 5.0
		to.add(Painted.relief(Painted.round_edge(0.215, 18), 0.012, 0.01), b.shift(at, px, 0.365, 0.0), TRIM)
		Wear.button(to, b.shift(at, px, 0.365, 0.012), 0.165, Wear.RAINBOW[[0, 3, 5, 7, 9][i]], TRIM, 16)
	to.add(Painted.block(Vector3(long + 0.16, 0.06, 0.6), 0.025), b.shift(at, 0.0, 0.74, -0.2), FLOOR, 0.9)
	b.solid(at, Vector3(long + 0.14, 0.82, 0.6), Vector3(0.0, 0.38, 0.22), "thing")
	var on := func(px: float, pz := 0.2, turn := 0.0) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(px, top + 0.03, z + pz))
	Sweets.till(to, on.call(1.25, 0.22, 10.0), 0.3, PLUM)
	# A length of cloth is being measured and cut.
	Wear.bolt(to, on.call(-0.42, 0.2, 4.0), 0.46, 0.07, Pal.DENIM, Wear.BONE)
	to.add(Painted.bar([Vector3(0, 0.01, 0.05), Vector3(0, 0.012, -0.16), Vector3(0, 0.0, -0.255), Vector3(0.01, -0.16, -0.27), Vector3(-0.01, -0.34, -0.265)], 0.44, 0.012, Vector3.UP, 0.004), on.call(-0.42, 0.13, 4.0), Painted.tone(Pal.DENIM, 0.06))
	Wear.tape(to, on.call(0.08, 0.1, -20.0), [Vector3(-0.2, 0.006, 0.05), Vector3(0.0, 0.01, -0.02), Vector3(0.14, 0.008, 0.02), Vector3(0.24, 0.008, 0.16)], 0.034)
	Wear.scissors(to, on.call(-0.1, 0.32, 60.0), 0.2)
	Wear.pincushion(to, on.call(0.86, 0.02))
	Wares.bell(to, on.call(0.72, 0.24), 0.05)
	Wear.hat_stand(to, on.call(-0.76, 0.3), 0.26)
	var hats: Array = Wear.plain_ones("head", 9)
	if hats.size() > 2:
		Wear.on_stand(to, on.call(-0.76, 0.3), 0.26, hats[2])
	# Its stool.
	to.put(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.21, 0.0), Vector2(0.18, 0.06), Vector2(0.08, 0.14), Vector2(0.075, 0.36), Vector2(0.2, 0.46), Vector2(0.26, 0.5), Vector2(0.26, 0.54), Vector2(0.0, 0.58)], 12), Vector3(0.4, FLOOR_Y, 1.72), PLUM)


## Behind the counter: bolts of cloth, shoes in pairs, folded clothes, hat boxes.
func _shelves() -> void:
	b.part("back")
	var to := b.fine
	to.rough = 0.008
	var x0 := -1.74
	var x1 := 1.56
	var deep := 0.34
	var z := Z1 - deep * 0.5
	var levels := [FLOOR_Y + 0.06, 0.99, 1.44, 1.92, 2.36]
	to.put(Painted.block(Vector3(x1 - x0, 2.1, 0.03), 0.005), Vector3((x0 + x1) * 0.5, FLOOR_Y + 1.04, Z1 - 0.02), Painted.tone(PLUM, 0.12), Vector3.ZERO, 1.0, 0.0)
	for y: float in levels:
		to.put(Painted.block(Vector3(x1 - x0 + 0.04, 0.045, deep), 0.012), Vector3((x0 + x1) * 0.5, y - 0.022, z), TRIM)
	var bays := 3
	var step := (x1 - x0) / bays
	for i in bays + 1:
		to.put(Painted.block(Vector3(0.055, 2.1, deep + 0.03), 0.014), Vector3(x0 + i * step, FLOOR_Y + 1.05, z - 0.01), TRIM)
	b.solid(Transform3D.IDENTITY, Vector3(x1 - x0, 2.2, deep), Vector3((x0 + x1) * 0.5, FLOOR_Y + 1.1, z), "thing")
	var put := func(bay: int, level: int, part: float, turn := 0.0) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x1 - (bay + part) * step, float(levels[level]), z - 0.02))
	for bay in 3:
		for k in 4:
			var there: Transform3D = put.call(bay, 0, 0.5)
			var hue: Array = Wear.RAINBOW[(bay * 4 + k * 3) % 11]
			Wear.bolt(to, there.translated(Vector3(0, [0.0, 0.17, 0.17, 0.34][k], [-0.08, 0.08, -0.07, 0.0][k])), 0.96, 0.083, hue, Wear.BONE if k % 2 else [])
	var shoes: Array = Wear.plain_ones("feet", 8)
	for i in shoes.size():
		Wear.real(to, put.call(i / 3, 1, 0.18 + 0.32 * (i % 3), 158.0), shoes[i], 0.24)
	Wares.blankets(to, put.call(0, 2, 0.3), 0.42, 4, dice, 0)
	Wares.blankets(to, put.call(0, 2, 0.76), 0.36, 3, dice, 3)
	for i in 4:
		Wear.spool(to, put.call(1, 2, 0.16 + i * 0.225), 0.075, 0.2 + 0.07 * (i % 2), Wear.RAINBOW[[0, 3, 5, 8][i]])
	Wares.blankets(to, put.call(2, 2, 0.27), 0.38, 4, dice, 5)
	Wares.blankets(to, put.call(2, 2, 0.74), 0.4, 3, dice, 1)
	for i in 6:
		Wear.hat_box(to, put.call(i / 2, 3, 0.27 + 0.47 * (i % 2)), 0.17 - 0.02 * (i % 3), 0.21 + 0.03 * (i % 2), [Pal.ROSE, PLUM, Pal.YELLOW, Pal.DENIM, Pal.RED, Pal.LEAF][i], Wear.BONE, [Pal.RED, Pal.YELLOW, Pal.RED, Pal.RED, Pal.YELLOW, Pal.ROSE][i])
	# On the top: a big hat box, a plant, and the round clock over it all.
	Wear.hat_box(to, put.call(0, 4, 0.45), 0.22, 0.27, PLUM, Wear.BONE, Pal.RED)
	Wares.plant(to, put.call(2, 4, 0.5), 0.45, "leafy", Pal.ROSE, dice)
	Wear.button(to, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, 2.68, Z1 - 0.03)), 0.24, Pal.ROSE, TRIM, 20)
	to.rough = 0.006


## The mirror stands in a frame of gold in the corner, before it a round stage.
func _mirror_corner() -> void:
	var to := b.fine
	var opening := {}
	b.beside(func() -> void:
		b.only_part = Building.PART["back"]
		b.part("back")
		b.room(1.5, Z1 - GLASS_Z, FLOOR_Y, CEIL, Transform3D(Basis.IDENTITY, Vector3(-2.55, 0.0, (Z1 + GLASS_Z) * 0.5)))
		var it := b.hole("front", MIRROR_X + 2.55, FLOOR_Y + 0.14, 1.12, 1.92, 1.0)
		var front := b.on("front")
		to.add(Building.flat(b.cut("front", b._top("front"), []), 0.0), front, PAPER_STRIPE)
		to.add(Building.flat(b.cut("right", b._top("right"), []), 0.0), b.on("right"), PAPER)
		b.casing(front, it, 0.13, 0.1, Building.GILT, false, to)
		b.casing(b.shift(front, 0.0, 0.0, 0.02), it, 0.05, 0.13, Painted.tone(Building.GILT, 0.14), false, to)
		# What one sees in it besides oneself: the paper, the door and the light in it, paler than they are.
		var pale := [Painted.tone(PAPER, 0.12), Painted.tone(PAPER_STRIPE, 0.1)]
		var z := b.deep - 0.02
		for i in 5:
			var xa := -0.75 + i * 0.3
			to.add(Painted.sheet([[Vector3(xa, CEIL, z), Vector3(xa + 0.3, CEIL, z)], [Vector3(xa, FLOOR_Y, z), Vector3(xa + 0.3, FLOOR_Y, z)]]), front, pale[i % 2])
		for s: float in [-1.0, 1.0]:
			to.add(Painted.sheet([[Vector3(0.74 * s, CEIL, 0.0), Vector3(0.74 * s, CEIL, z)], [Vector3(0.74 * s, FLOOR_Y, 0.0), Vector3(0.74 * s, FLOOR_Y, z)]], false, s < 0.0), front, Painted.tone(PAPER, 0.04))
		to.add(Painted.sheet([[Vector3(-0.75, FLOOR_Y + 0.01, z), Vector3(0.75, FLOOR_Y + 0.01, z)], [Vector3(-0.75, FLOOR_Y + 0.01, 0.0), Vector3(0.75, FLOOR_Y + 0.01, 0.0)]]), front, Painted.tone(FLOOR, 0.1), 0.5)
		to.add(Painted.sheet([[Vector3(-0.75, CEIL, 0.0), Vector3(0.75, CEIL, 0.0)], [Vector3(-0.75, CEIL, z), Vector3(0.75, CEIL, z)]]), front, PAPER)
		var far := {"x": 0.12, "y": FLOOR_Y + 0.02, "wide": 0.62, "high": 1.35, "arch": 0.4, "low": 0.0}
		b.pane(front, far, z - 0.012, Color("fff3cf"), to)
		b.casing(b.shift(front, 0.0, 0.0, -z + 0.012), far, 0.06, 0.02, TRIM, false, to)
		# Its crown: a cat's ears and a bow.
		var up := FLOOR_Y + 0.14 + 1.92
		for s: float in [-1.0, 1.0]:
			var ear := [Vector2(s * 0.4, -0.1), Vector2(s * 0.5, 0.22), Vector2(s * 0.14, 0.07)]
			if s < 0.0:
				ear.reverse()
			to.add(Painted.relief(ear, 0.07, 0.016), b.shift(front, it["x"], up, 0.0), Building.GILT)
		Wear.bow(to, b.shift(front, it["x"], up + 0.08, 0.1), 0.22, Pal.RED)
		opening.merge(it))
	b.part("back")
	b.solid(Transform3D.IDENTITY, Vector3(1.55, 2.8, Z1 - GLASS_Z), Vector3(-2.55, 1.6, (Z1 + GLASS_Z) * 0.5), "thing")
	mirror = MirrorTwin.new()
	mirror.world = world
	mirror.wide = opening["wide"]
	mirror.high = opening["high"]
	mirror.deep = Z1 - GLASS_Z
	mirror.position = Vector3(MIRROR_X, FLOOR_Y + 0.14, GLASS_Z)
	mirror.set_meta("side", Building.PART["back"])
	add_child(mirror)
	# The stage.
	b.part("middle")
	var at := Vector3(STAGE.x, FLOOR_Y, STAGE.y)
	to.put(Painted.lathe([Vector2(0.58, 0.0), Vector2(0.58, 0.05), Vector2(0.55, 0.075), Vector2(0.0, 0.075)], 26), at, TRIM)
	to.put(Painted.lathe([Vector2(0.5, 0.074), Vector2(0.49, 0.09), Vector2(0.0, 0.09)], 26), at, Pal.RED)
	to.put(Painted.lathe([Vector2(0.24, 0.09), Vector2(0.23, 0.096), Vector2(0.0, 0.096)], 20), at, Wear.BONE)
	b.solid_mound(Transform3D(Basis.IDENTITY, at), 0.72, 0.52, 0.085)
	var twirl := Touchable.new()
	twirl.word = "Katso peiliin"
	twirl.near = 0.75
	twirl.rest = 0.6
	twirl.done = _pose
	twirl.position = at + Vector3(0, 0.09, 0)
	add_child(twirl)


## The wall of hats, and ribbons of all colours under it.
func _hats_and_ribbons() -> void:
	b.part("left")
	var to := b.fine
	var wall := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-X + 0.03, 0.0, -0.13))
	Wear.ribbons(to, b.shift(wall, 0.0, FLOOR_Y + 0.12, 0.0), 1.95, 3, dice, TRIM)
	b.solid(wall, Vector3(2.0, 1.0, 0.3), Vector3(0, FLOOR_Y + 0.5, -0.13), "thing")
	var hats: Array = Wear.plain_ones("head", 9)
	for j in 2:
		var y := 1.32 + j * 0.5
		to.add(Painted.block(Vector3(2.06, 0.04, 0.27), 0.012), b.shift(wall, 0.0, y, 0.13), TRIM)
		for s: float in [-0.9, 0.0, 0.9]:
			to.add(Painted.bar([Vector3(s, y - 0.18, 0.0), Vector3(s, y - 0.1, -0.05), Vector3(s, y - 0.02, -0.2)], 0.03, 0.035, Vector3.BACK, 0.01), wall, Building.GILT)
		for i in 4:
			var k := j * 4 + i
			if k < hats.size():
				var there := b.shift(wall, -0.75 + i * 0.5, y + 0.02, 0.14)
				Wear.hat_stand(to, there, 0.14 + 0.05 * (i % 2))
				Wear.on_stand(to, there, 0.14 + 0.05 * (i % 2), hats[k])


## Two rails of clothes along the wall, one over the other.
func _racks() -> void:
	b.part("right")
	var to := b.fine
	var z0 := -1.62
	var z1 := 0.74
	var x := X - 0.27
	var one := []
	var other := []
	for i in 11:
		one.append(Wear.RAINBOW[i])
		other.append(Painted.tone(Wear.RAINBOW[(i * 4 + 6) % 11], 0.08))
	var wood := Building.GILT
	Wear.rail(to, Transform3D.IDENTITY, Vector3(x, 1.72, z0), Vector3(x, 1.72, z1), dice, ["dress", "dress", "coat", "shirt", "dress"], one, 0.2, wood)
	Wear.rail(to, Transform3D.IDENTITY, Vector3(x, 1.02, z0), Vector3(x, 1.02, z1), dice, ["trousers", "knit", "skirt", "overall", "shirt"], other, 0.2, wood)
	for y: float in [1.72, 1.02]:
		for z: float in [z0 + 0.12, (z0 + z1) * 0.5, z1 - 0.12]:
			to.add(Painted.tube([Vector3(X + 0.02, y + 0.03, z), Vector3(x, y + 0.03, z), Vector3(x - 0.02, y, z)], 0.013, 5, 2), Transform3D.IDENTITY, wood)
	to.put(Painted.block(Vector3(0.4, 0.05, z1 - z0 + 0.1), 0.014), Vector3(X - 0.2, FLOOR_Y + 0.14, (z0 + z1) * 0.5), TRIM)
	var socks: Array = Wear.plain_ones("feet", 12)
	for i in mini(6, socks.size()):
		if i * 2 + 1 < socks.size():
			Wear.real(to, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.2), Vector3(X - 0.2, FLOOR_Y + 0.165, z0 + 0.2 + i * 0.4)), socks[i * 2 + 1])
	b.solid(Transform3D.IDENTITY, Vector3(0.5, 1.6, z1 - z0 + 0.1), Vector3(X - 0.24, FLOOR_Y + 0.8, (z0 + z1) * 0.5), "thing")


## Before the window somebody sews.
func _sewing_corner() -> void:
	b.part("front")
	var to := b.fine
	var at := Transform3D(Basis(Vector3.UP, 0.08), Vector3(2.35, FLOOR_Y, FRONT + 0.5))
	Wear.sewing_table(to, at, Pal.YELLOW)
	b.solid(at, Vector3(0.9, 0.6, 0.46), Vector3(0, 0.3, 0), "thing")
	var stool := Vector3(2.3, FLOOR_Y, FRONT + 1.0)
	b.part("middle")
	to.put(Painted.lathe([Vector2(0.0, 0.24), Vector2(0.17, 0.26), Vector2(0.18, 0.3), Vector2(0.15, 0.335), Vector2(0.0, 0.34)], 12), stool, Pal.RED)
	for k in 3:
		var a := k * TAU / 3.0
		to.put(Painted.tube([Vector3(sin(a) * 0.09, 0.27, cos(a) * 0.09), Vector3(sin(a) * 0.15, 0.0, cos(a) * 0.15)], 0.017, 5, 1), stool, Building.TIMBER_PALE)
	b.solid_post(Transform3D(Basis.IDENTITY, stool), 0.2, 0.34, "thing")
	a_cat(stool + Vector3(0, 0.34, 0.0), 4.0, {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": Cast.TABBY_GREY, "socks": Pal.WHITE, "gear": "glasses"}, "sit", "middle").scale = Vector3.ONE * 0.86


## Bobbins of thread and light bulbs round a ring of gold.
func _chandelier(at: Vector3) -> void:
	b.part("roof")
	var to := b.fine
	var hang := at - Vector3(0, 0.62, 0)
	to.add(Painted.lathe([Vector2(0.0, -0.05), Vector2(0.1, -0.04), Vector2(0.17, 0.0)], 12), Transform3D(Basis.IDENTITY, at), TRIM)
	to.add(Painted.tube([at, hang], 0.012, 5, 1), Transform3D.IDENTITY, Building.GILT)
	to.add(Painted.tube(_loop(0.52, 0.0, 0.0), 0.022, 6, 1), Transform3D(Basis.IDENTITY, hang), Building.GILT)
	for k in 6:
		var a := k * TAU / 6.0
		var way := Vector3(sin(a), 0, cos(a))
		to.add(Painted.tube([hang + Vector3(0, 0.3, 0), hang + way * 0.3 + Vector3(0, 0.16, 0), hang + way * 0.52], 0.009, 4, 2), Transform3D.IDENTITY, Building.GILT)
		Wear.spool(to, Transform3D(Basis.IDENTITY, hang + way * 0.52), 0.055, 0.11, Wear.RAINBOW[k * 2 % 11])
		to.put(Painted.ball(0.06, 8, 5), hang + way * 0.52 + Vector3(0, 0.16, 0), [Color("fff0b8")])
		# Threads hang in loops between them, with a button on each.
		var next := Vector3(sin(a + TAU / 6.0), 0, cos(a + TAU / 6.0))
		to.add(Painted.tube([hang + way * 0.52, hang + (way + next).normalized() * 0.49 - Vector3(0, 0.17, 0), hang + next * 0.52], 0.007, 4, 3), Transform3D.IDENTITY, Pal.RED)
		var middle := (way + next).normalized()
		Wear.button(to, Transform3D(Basis(Vector3.UP, atan2(-middle.x, -middle.z)), hang + middle * 0.5 - Vector3(0, 0.22, 0)), 0.055, Wear.RAINBOW[(k * 2 + 1) % 11], [], 10)


func _booth() -> void:
	booth = TryOn.new()
	booth.world = world
	var at := Transform3D(Basis(Vector3.UP, 0.5), Vector3(BOOTH.x, FLOOR_Y, BOOTH.y))
	booth.transform = at
	booth.set_meta("side", Building.PART["middle"])
	add_child(booth)
	for it: Array in [[Vector3(0.06, 1.8, 1.1), Vector3(-0.6, 0.9, 0.0)], [Vector3(0.06, 1.8, 1.1), Vector3(0.6, 0.9, 0.0)], [Vector3(1.26, 1.8, 0.06), Vector3(0.0, 0.9, 0.53)]]:
		b.solid(at, it[0], it[1], "thing")


# ------------------------------------------------------------ what happens in it

func _go_out() -> void:
	booth.give_back()


## On the stage: she looks at herself in the mirror, and the camera comes round to her side so that one sees it. The
## first time she twirls so that her skirt flies, and every time she is asked again she strikes another pose.
func _pose() -> void:
	var girl: Node3D = world.player
	if _posing < 0.0:
		_pose_number = 0
		girl.rig.show_from(_mirror_view, 0.7, true)
	else:
		_pose_number = (_pose_number + 1) % 5
	twirls += 1
	_posing = 0.0
	# She stands in the middle of the stage and faces the glass.
	girl.facing = global_basis.z.normalized()
	girl.velocity = Vector3.ZERO
	girl.girl.global_basis = Basis.looking_at(girl.facing, global_basis.y.normalized())
	girl.girl.pose_as(_posture, 0.18)
	Sfx.play("whoosh" if _pose_number == 0 else "blip", -12.0, [1.25, 1.0, 1.12, 0.92, 1.2][_pose_number])


const TWIRL := 1.45
## How long she goes on looking at herself, in seconds.
const LOOKS := 4.2


func _mirror_view() -> Transform3D:
	var up := global_basis.y.normalized()
	var at := to_global(Vector3(-1.42, FLOOR_Y + 1.0, -1.12))
	return Transform3D(Basis.IDENTITY, at).looking_at(to_global(Vector3(-2.42, FLOOR_Y + 0.68, 1.1)), up)


func _posture(_seconds: float, _girl: Node3D) -> Dictionary:
	var t := _posing
	var up := smoothstep(0.0, 0.22, t)
	match _pose_number:
		0:
			# She winds up a little the other way, goes round twice, a little too far, and stands.
			var k := clampf(t / TWIRL, 0.0, 1.0)
			var a := -0.35 * sin(minf(k / 0.16, 1.0) * PI) if k < 0.16 else TAU * 2.0 * ease((k - 0.16) / 0.84, -2.2)
			if k >= 0.995:
				a = 0.0
			var out := sin(clampf((k - 0.08) / 0.86, 0.0, 1.0) * PI)
			var after := smoothstep(TWIRL, TWIRL + 0.3, t)
			return {"pose": [0.0, 0.32 * out, 0.0, 0.62 * out, 0.1, 0.1, 0.25 + 1.15 * out + 0.3 * after, 0.25 + 1.15 * out + 0.3 * after, 0.3 + 0.9 * after, 0.3 + 0.9 * after, 0.03, 0.0], "up": 0.05 * out,
					"turn": Vector3(0.0, a, 0.0), "laugh": true, "tail": 1.0, "head": Vector3(0.0, 0.0, 0.12 * after)}
		1:
			# Hands on her hips, looking over one shoulder and over the other.
			var look := sin(t * 2.2) * 0.45
			return {"pose": [0.0, 0.0, 0.0, 0.1, -0.35 * up, -0.35 * up, 0.95 * up, 0.95 * up, 1.75 * up, 1.75 * up, 0.09, 0.0], "up": 0.0,
					"turn": Vector3(0.0, look, 0.0), "head": Vector3(0.0, -look * 0.8, 0.0), "tail": 0.8}
		2:
			# Up on her toes, arms high like a star.
			var hop := absf(sin(t * 6.0)) * 0.1 * (1.0 - smoothstep(0.9, 1.3, t))
			return {"pose": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.45 * up, 2.45 * up, 0.12, 0.12, 0.3 * up, 0.0], "up": hop, "laugh": true, "tail": 1.0, "ears": 1.0 - smoothstep(0.8, 1.2, t)}
		3:
			# A bow, as on a stage.
			var low := sin(clampf(t / 1.7, 0.0, 1.0) * PI)
			return {"pose": [0.0, -0.3 * low, 0.1 * low, 0.1 * low, 0.5 * low, -0.4 * low, 0.35, 0.9 * low + 0.25, 0.9 * low, 0.4, 0.04, 0.75 * low], "up": -0.02 * low, "head": Vector3(-0.25 * low, 0.0, 0.0), "eyes": 0.6 * low, "tail": 0.6}
	# She waves to the one in the glass.
	return {"pose": [0.0, 0.0, 0.0, 0.0, 0.1, 0.35 * up, 0.25, 2.3 * up, 0.3, 0.45 + 0.42 * sin(t * 11.0) * up, 0.05, 0.0], "up": 0.0, "laugh": true, "tail": 0.9, "head": Vector3(0.0, 0.0, 0.12 * sin(t * 3.0))}


func _near(delta: float, _at: Vector3) -> void:
	if _posing >= 0.0:
		var before := _posing
		_posing += delta
		var girl: Node3D = world.player
		if _pose_number == 0 and before < TWIRL * 0.55 and _posing >= TWIRL * 0.55:
			Sfx.play("sparkle", -6.0, 1.1)
			Puffs.stars(self, girl.global_position + girl.global_basis.y * 0.6, girl.global_basis.y.normalized())
		if _posing > LOOKS or girl.riding or girl.girl.speed > 1.2 or not inside:
			_posing = -1.0
			girl.girl.pose_as(Callable(), 0.2)
			girl.rig.stop_showing(0.7)
	if _chirp >= 0.0:
		var before := _chirp
		_chirp += delta
		for i in 3:
			var bird: Node3D = _birds.get_child(i)
			var t := _chirp - i * 0.17
			var up := absf(sin(t * 9.0)) * exp(-t * 1.6) if t > 0.0 else 0.0
			bird.position.y = 0.05 + 0.11 * up
			bird.scale = Vector3(1.0 - 0.1 * up, 1.0 + 0.14 * up, 1.0 - 0.1 * up)
			if before < i * 0.17 + 0.02 and _chirp >= i * 0.17 + 0.02 or before < 0.55 + i * 0.13 and _chirp >= 0.55 + i * 0.13:
				Sfx.play("chirp", -7.0, [1.0, 1.22, 0.88][i] * randf_range(0.96, 1.04))
		if _chirp > 2.6:
			_chirp = -1.0
