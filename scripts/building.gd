extends "res://scripts/building_parts.gd"
## The building kit: small crooked picture book houses out of parts that fit together.
##
## A finished cat cottage (one of COTTAGES, or any of them; `colors` may be left out):
##
##     var house := Building.cottage(rng)                    # a Node3D, its door toward -Z, on y = 0
##     world.stand(house, dir, toward)
##
## A house of one's own is put together like this. First a ROOM (a box of walls), then the holes
## in its walls, then the roof, and then the walls, because they reach up to the roof:
##
##     var b := Building.new(7)                              # the number: how it happens to be crooked
##     b.room(4.0, 3.5, 0.3, 2.2)                            # wide, deep, floor and top of the walls (metres)
##     var door := b.hole("front", 0.0, 0.3, 0.9, 1.6, 1.0)  # wall, x, y, wide, high, how round its top is
##     var window := b.hole("left", 0.0, 1.0, 0.7, 0.8)
##     b.gable_roof(4.2, Pal.LEAF)                           # height of the ridge, colour
##     b.foot()
##     b.walls("boards", Building.OCHRE)                     # plaster, timber, boards, clap, logs, stone
##     b.door(door, Pal.LEAF)
##     b.window(window, Pal.LEAF)                            # colour of the shutters
##     b.chimney(b.place(1.0, 0.0, 0.6), 4.3)
##     add_child(b.finish())                                 # everything in 3 to 5 draws, and what is solid
##
## Walls are called "front" (-Z), "back", "left" (-X; at the right hand of somebody who looks at the
## front) and "right". on("left", 0.5, 1.2) is a FRAME on a wall: its origin 0.5 m along and 1.2 m up,
## its -Z out of the wall. The parts are put on such a frame:
##   on a wall     lamp, awning, flower_box, creeper, sign_board, hanging_sign, shutters, beam, brace, stones, paw, casing
##   at a wall     porch, veranda, outer_stairs, hood, bay, lean_to, steps, cellar_hatch, firewood
##   on the roof   dormer, chimney, stove_pipe, gutter, weather_cat, ear, kite
##   on the ground post, railing, greens, blossom, washing, bunting, lantern
##   inside        inside, inside_roof, deck, hearth and flames (and see wares.gd and sweets.gd for goods to fill it with)
## A second room() makes another box of walls beside or on top of the first (an annex, a tower): give it a place of its
## own, inside beside(func() -> void: ...), which remembers the first. scripts/tests/talot.gd: parts() shows three
## houses with nearly all of these, and the cottages at the end of this file five more.
##
## A house she can WALK INTO is a script that extends open_house.gd, which tells how; solid_walls() leaves its doors open.
##
## The parts go into four painted meshes (painted.gd): `out` what one sees, `inner` the inside of a house
## she can walk into, `cloth` what the wind moves, `caster` the plain big shapes that throw the shadow.
## Colours are [lit, shade] pairs; all houses of the game share the ones at the top of building_parts.gd.

## The side of the house a part is on (Painted.side): sides can be taken away to see in.
const PART := {"middle": 0, "front": 1, "back": 2, "left": 3, "right": 4, "roof": 5, "up": 6, "porch": 7}
const COTTAGES := ["gable", "round", "tall", "log", "bay"]

## The room that is being built: where it stands, its size, its floor and the top of its walls.
var frame := Transform3D.IDENTITY
var wide := 4.0
var deep := 3.5
var low := 0.3
var high := 2.2
var holes := {}
## The slopes of the roof of this room, and how high it is over a place: under.call(x, z) -> metres.
var slopes: Array[Callable] = []
var under := Callable()
## Where those slopes are: the ridge of a roof with two slopes runs along the z of this place.
var roof_at := Transform3D.IDENTITY
## How crooked it all is: wider toward the top, leaning to x and z, twisted (each for a metre up).
var crook := Vector4(0.008, 0.0, 0.0, 0.0)
var damp := 0.55
## Parts go to this side of the house, whatever wall they are on (-1: to the one they are on).
var only_part := -1
## How far the stones of a wall stand out of it: what hangs on it must be so much further out.
var rough := {}


func _init(seed_number := 1) -> void:
	rng.seed = seed_number
	fine.twin = far
	out.with_plain()
	seen_from()
	crook = Vector4(rng.randf_range(0.008, 0.016), rng.randf_range(-0.006, 0.006), rng.randf_range(-0.004, 0.004), rng.randf_range(-0.006, 0.006))


## What comes next is never nearer to an eye than so many metres: shapes are only as exact as can be seen from there.
func seen_from(metres := 2.4) -> void:
	for paint: Painted in [out.near, inner, fine]:
		paint.rough = minf(metres * 0.0025, 0.0095)


# ------------------------------------------------------------ places

func room(new_wide: float, new_deep: float, floor_height := 0.3, wall_top := 2.2, at := Transform3D.IDENTITY) -> void:
	wide = new_wide
	deep = new_deep
	low = floor_height
	high = wall_top
	frame = at
	holes = {"front": [], "back": [], "left": [], "right": []}
	slopes = []
	under = Callable()
	rough = {}


## A place in the room: x to the side, y up, z to the back.
func place(x: float, y: float, z: float) -> Vector3:
	return frame * Vector3(x, y, z)


func on(side: String, along := 0.0, up := 0.0, forward := 0.0) -> Transform3D:
	var it: Transform3D
	match side:
		"back": it = Transform3D(Basis(Vector3.UP, PI), Vector3(along, up, deep * 0.5 + forward))
		"left": it = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-wide * 0.5 - forward, up, along))
		"right": it = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(wide * 0.5 + forward, up, along))
		_: it = Transform3D(Basis.IDENTITY, Vector3(along, up, -deep * 0.5 - forward))
	return frame * it


## Half as long as this wall is.
func half(side: String) -> float:
	return (wide if side == "front" or side == "back" else deep) * 0.5


## The next parts belong to this side of the house.
func part(side: String) -> void:
	var k: int = only_part if only_part >= 0 else PART.get(side, 0)
	out.side = k
	inner.side = k
	cloth.side = k
	fine.side = k


## A hole in a wall: `along` it (x or z in the room), its lower edge `up` from the ground, and how
## round its top is (0 straight, 1 half a circle). A quite round window has `round_low` 1 as well.
func hole(side: String, along: float, up: float, w: float, h: float, arch := 0.0, round_low := 0.0) -> Dictionary:
	var it := {"x": along if side == "front" or side == "right" else -along, "y": up, "wide": w, "high": h, "arch": arch, "low": round_low, "side": side}
	holes[side].append(it)
	return it


# ------------------------------------------------------------ walls

## The four walls (or some of them) in one style: "plaster" (with stones up its corners), "timber" (plaster in
## a frame of beams), "boards" (upright), "clap" (lying boards), "logs", "stone", "plain" (nothing on it).
func walls(style: String, colors: Array, trim: Array = [], sides := ["front", "back", "left", "right"]) -> void:
	for side: String in sides:
		wall(side, style, colors, trim)


func wall(side: String, style: String, colors: Array, trim: Array = []) -> void:
	part(side)
	var at := on(side)
	var top := _top(side)
	var x := half(side)
	match style:
		"plain":
			out.add(flat(cut(side, top, []), 0.0), at, colors)
		"plaster", "timber":
			out.add(flat(cut(side, top, []), 0.0), at, colors)
			if style == "timber":
				_timber(side, trim if trim.size() > 0 else TIMBER)
			else:
				for s: float in [-1.0, 1.0]:
					_quoins(at, s * x, top, s)
			_bricks_show(side, at, x)
		"boards":
			_boards(side, at, top, x, colors)
			_corner_boards(at, x, trim if trim.size() > 0 else CORNER)
		"clap":
			_clap(side, at, top, x, colors)
			_corner_boards(at, x, trim if trim.size() > 0 else CORNER)
		"logs":
			_logs(side, at, top, x, colors)
		"stone":
			rough[side] = 0.07
			out.add(flat(cut(side, top, []), 0.0), at, MORTAR)
			var list: Array = holes[side]
			var free := func(px: float, py: float) -> bool:
				for h: Dictionary in list:
					if absf(px - float(h["x"])) < float(h["wide"]) * 0.5 + 0.02 and py > float(h["y"]) - 0.05 and py < float(h["y"]) + float(h["high"]) + 0.02:
						return false
				if under.is_valid():
					# Under a roof the stones must not come through it.
					return py + 0.17 < minf(_at(top, px - 0.18), _at(top, px + 0.18)) - 0.04
				return py < _at(top, px) - 0.08
			stones(at, -x, x, low, _highest(top), 0.36, colors, free)
	caster.add(flat(cut(side, top, [], true), 0.0), at, colors)
	caster.add(flat(cut(side, top, [], true), 0.02, true), at, colors)


## The upper edge of a wall as points along it: straight, or up to the roof.
func _top(side: String) -> PackedVector2Array:
	var x := half(side)
	if not under.is_valid():
		return PackedVector2Array([Vector2(-x, high), Vector2(x, high)])
	var points := PackedVector2Array()
	var to_room := frame.affine_inverse() * on(side)
	for i in 9:
		var k := -x + x * 2.0 * i / 8.0
		var p := to_room * Vector3(k, 0.0, 0.0)
		points.append(Vector2(k, under.call(p.x, p.z) - 0.025))
	return points


static func _at(top: PackedVector2Array, x: float) -> float:
	for i in top.size() - 1:
		if x <= top[i + 1].x or i == top.size() - 2:
			return lerpf(top[i].y, top[i + 1].y, clampf(inverse_lerp(top[i].x, top[i + 1].x, x), 0.0, 1.0))
	return top[0].y


static func _highest(top: PackedVector2Array) -> float:
	var it := -INF
	for p in top:
		it = maxf(it, p.y)
	return it


## A wall in upright strips with its holes cut out. Each: [xa, xb, low at a, low at b, high at a, high at b].
## `edges`: more places where a strip must end (the boards). `whole`: without the holes.
func cut(side: String, top: PackedVector2Array, edges: Array, whole := false, from := -INF) -> Array:
	var x := half(side)
	var foot := low if from == -INF else from
	var marks: Array[float] = []
	for p in top:
		marks.append(p.x)
	for e: float in edges:
		if e > -x and e < x:
			marks.append(e)
	var list: Array = [] if whole else holes[side]
	for h: Dictionary in list:
		var w: float = h["wide"] * 0.5
		var steps := 10 if h["arch"] > 0.05 or h["low"] > 0.05 else 1
		for i in steps + 1:
			marks.append(clampf(float(h["x"]) - cos(i * PI / steps) * w, -x, x))
	marks.sort()
	var strips := []
	for i in marks.size() - 1:
		var a := marks[i]
		var b := marks[i + 1]
		if b - a < 0.0005:
			continue
		var here := []
		for h: Dictionary in list:
			if absf((a + b) * 0.5 - float(h["x"])) < float(h["wide"]) * 0.5:
				here.append(h)
		here.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["y"] < q["y"])
		var la := foot
		var lb := foot
		for h: Dictionary in here:
			var ha := hole_low(h, a)
			var hb := hole_low(h, b)
			if ha > la + 0.001 or hb > lb + 0.001:
				strips.append([a, b, la, lb, ha, hb])
			la = hole_top(h, a)
			lb = hole_top(h, b)
		strips.append([a, b, la, lb, maxf(_at(top, a), la), maxf(_at(top, b), lb)])
	return strips


## The strips as a flat skin `deep_in` metres behind the wall's face, seen from outside (or, with
## `inward`, from inside).
static func flat(strips: Array, deep_in: float, inward := false) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var n := Vector3.BACK if inward else Vector3.FORWARD
	for s: Array in strips:
		var first := points.size()
		points.append(Vector3(s[0], s[2], deep_in))
		points.append(Vector3(s[0], s[4], deep_in))
		points.append(Vector3(s[1], s[5], deep_in))
		points.append(Vector3(s[1], s[3], deep_in))
		for k in 4:
			normals.append(n)
		along.append(Vector2(s[2], s[0]))
		along.append(Vector2(s[4], s[0]))
		along.append(Vector2(s[5], s[1]))
		along.append(Vector2(s[3], s[1]))
		if inward:
			corners.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
		else:
			corners.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
	return [points, normals, along, corners]


## Upright boards with a narrow batten over each gap.
func _boards(side: String, at: Transform3D, top: PackedVector2Array, x: float, colors: Array, each := 0.27) -> void:
	var tones := Painted.tones(colors, 0.06)
	var count := maxi(3, roundi(x * 2.0 / each))
	var step := x * 2.0 / count
	var edges := []
	for i in range(1, count):
		edges.append(-x + i * step)
	var sorted := [[], [], [], []]
	for s: Array in cut(side, top, edges):
		var board := floori((float(s[0]) + x + 0.001) / step)
		sorted[(board * 5 + board / 3) % 4].append(s)
	for k in 4:
		if sorted[k].size() > 0:
			out.add(flat(sorted[k], 0.0), at, tones[k], 0.6)
	var batten := Painted.tone(colors, 0.03)
	for e: float in edges:
		for piece: Vector2 in _free_up(side, e, top, 0.035):
			out.add(slat_shape(), at * Transform3D(Basis.from_scale(Vector3(0.055, piece.y - piece.x, 0.03)), Vector3(e, piece.x, 0.0)), batten, 0.5)


## The free bits of a wall along an upright line at x: from and to.
func _free_up(side: String, x: float, top: PackedVector2Array, room_beside := 0.0) -> Array:
	var bits := []
	var from := low
	var here := []
	for h: Dictionary in holes[side]:
		if absf(x - float(h["x"])) < float(h["wide"]) * 0.5 + room_beside:
			here.append(h)
	here.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["y"] < q["y"])
	for h: Dictionary in here:
		if hole_low(h, x) > from + 0.05:
			bits.append(Vector2(from, hole_low(h, x)))
		from = hole_top(h, x)
	if _at(top, x) > from + 0.05:
		bits.append(Vector2(from, _at(top, x)))
	return bits


## The free bits of a wall along a lying line from height y0 to y1.
func _free_along(side: String, y0: float, y1: float, top: PackedVector2Array, x: float, more := 0.0) -> Array:
	# Where the wall is high enough.
	var a := -x
	var b := x
	while a < x and _at(top, a) < (y0 + y1) * 0.5:
		a += 0.04
	while b > -x and _at(top, b) < (y0 + y1) * 0.5:
		b -= 0.04
	var bits := []
	if b - a < 0.08:
		return bits
	var here := []
	for h: Dictionary in holes[side]:
		if y1 > float(h["y"]) + 0.03 and y0 < float(h["y"]) + float(h["high"]) - 0.03:
			var w: float = h["wide"] * 0.5
			var mid := (y0 + y1) * 0.5
			# Arches are narrower toward the top.
			var arch: float = h["arch"] * w * _tallness(h)
			var spring: float = h["y"] + h["high"] - arch
			if arch > 0.05 and y0 > spring:
				w *= sqrt(maxf(0.0, 1.0 - pow((y0 - spring) / arch, 2.0)))
			var under_arch: float = h["low"] * float(h["wide"]) * 0.5 * _tallness(h)
			if under_arch > 0.05 and mid < float(h["y"]) + under_arch:
				w *= sqrt(maxf(0.0, 1.0 - pow(1.0 - (mid - float(h["y"])) / under_arch, 2.0)))
			here.append(Vector2(float(h["x"]) - w - more, float(h["x"]) + w + more))
	here.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	for h: Vector2 in here:
		if h.x > a + 0.05:
			bits.append(Vector2(a, h.x))
		a = maxf(a, h.y)
	if b > a + 0.05:
		bits.append(Vector2(a, b))
	return bits


## Lying boards, each with its lower edge over the one below.
func _clap(side: String, at: Transform3D, top: PackedVector2Array, x: float, colors: Array, each := 0.19) -> void:
	var tones := Painted.tones(colors, 0.055)
	out.add(flat(cut(side, top, []), 0.02), at, tones[0])
	var rows := maxi(2, roundi((_highest(top) - low) / each))
	var step := (_highest(top) - low) / rows
	for j in rows:
		var y := low + j * step
		for bit: Vector2 in _free_along(side, y, y + step, top, x):
			var from := bit.x
			# A long row has a joint somewhere.
			var parts := [bit]
			if bit.y - bit.x > 2.4:
				var mid := lerpf(bit.x, bit.y, 0.3 + 0.4 * fposmod(j * 0.618, 1.0))
				parts = [Vector2(from, mid - 0.004), Vector2(mid + 0.004, bit.y)]
			for p: Vector2 in parts:
				out.add(clap_shape(), at * Transform3D(Basis.from_scale(Vector3(p.y - p.x, step * 1.04, 0.045)), Vector3((p.x + p.y) * 0.5, y - rng.randf() * 0.008, 0.02)), tones[rng.randi() % 4], 0.7)


## A lying board 1 by 1 by 1: thick at its lower edge, thin at the upper.
static func clap_shape() -> Array:
	var key := ["clap"]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var face := Vector3(0.0, -0.04, -1.0).normalized()
	for p: Array in [[0.0, 0.0, Vector3.DOWN], [0.0, -0.8, Vector3.DOWN], [0.07, -1.0, face], [1.0, -0.4, face]]:
		for x: float in [-0.5, 0.5]:
			points.append(Vector3(x, p[0], p[1]))
			normals.append(p[2])
			along.append(Vector2(x * 1.6, float(p[0]) * 0.19))
	for j in 3:
		Painted._quad(points, normals, corners, j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2)
	for s: float in [-1.0, 1.0]:
		var first := points.size()
		for p: Vector2 in [Vector2(0.0, 0.0), Vector2(0.0, -0.9), Vector2(1.0, -0.4), Vector2(1.0, 0.0)]:
			points.append(Vector3(s * 0.5, p.x, p.y))
			normals.append(Vector3(s, 0.0, 0.0))
			along.append(Vector2.ZERO)
		Painted._quad(points, normals, corners, first, first + 1, first + 2, first + 3)
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted.sister(Painted._shapes[key], Painted.faces.bind(Painted._shapes[key], [[0, 1, 5, 4], [4, 5, 7, 6]]))


func _corner_boards(at: Transform3D, x: float, colors: Array) -> void:
	for s: float in [-1.0, 1.0]:
		out.add(Painted.bar([Vector3(s * (x - 0.055), low - 0.03, -0.02), Vector3(s * (x - 0.055), high + 0.05, -0.02)], [0.17 * near(1.04, 0.05), 0.17], 0.07, Vector3.FORWARD, 0.018), at, colors, 0.5)


## Round logs with their ends across at the corners.
func _logs(side: String, at: Transform3D, top: PackedVector2Array, x: float, colors: Array, thick := 0.25) -> void:
	var tones := Painted.tones(colors, 0.08)
	var shift_up := 0.0 if side == "front" or side == "back" else -0.5
	var gable := _highest(top) > high + 0.2
	var j := 0
	while true:
		var y := low + (j + 0.5 + shift_up) * thick
		if y - thick * 0.5 > _highest(top) - 0.1:
			break
		var over_corner := y < high + thick * 0.3
		var reach := x + (0.24 if over_corner else 0.0)
		var bits := _free_along(side, y - thick * 0.42, y + thick * 0.42, top, x)
		var tone: Array = tones[rng.randi() % 4]
		for b: Vector2 in bits:
			var a := b.x
			var c := b.y
			if over_corner and a <= -x + 0.05:
				a = -reach - rng.randf() * 0.07
			if over_corner and c >= x - 0.05:
				c = reach + rng.randf() * 0.07
			out.add(log_shape(), at * Transform3D(Basis(Vector3.RIGHT * (c - a), Vector3.UP * thick * 1.03, Vector3.BACK * thick * 1.03), Vector3((a + c) * 0.5, y, thick * 0.3)), tone, 1.0)
			for s: float in [-1.0, 1.0]:
				var end := a if s < 0.0 else c
				if s < 0.0 and a > -x + 0.1 or s > 0.0 and c < x - 0.1:
					continue  # at a window: hidden behind its frame
				out.add(Painted.lathe([Vector2(0.0, 0.03), Vector2(0.4, 0.024), Vector2(0.5, -0.06)], 9),
						at * Transform3D(Basis(Vector3.UP * thick, Vector3.RIGHT * s, Vector3.BACK * thick * s), Vector3(end, y, thick * 0.3)), LOG_END)
		j += 1
		if j > 60:
			break
	if not gable:
		return


## A lying log 1 long and 1 thick, round.
static func log_shape(sides := 9) -> Array:
	var key := ["log", sides]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	for x: float in [-0.5, 0.5]:
		for i in sides:
			var a := (i + 0.5) * TAU / sides
			var out_way := Vector3(0.0, cos(a), -sin(a))
			points.append(Vector3(x, 0.0, 0.0) + out_way * 0.5)
			normals.append(out_way)
			along.append(Vector2(x * 3.0, a * 0.12))
	for r in 1:
		for i in sides:
			Painted._quad(points, normals, corners, r * sides + i, r * sides + (i + 1) % sides, (r + 1) * sides + (i + 1) % sides, (r + 1) * sides + i)
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted._shapes[key] if sides < 7 else Painted.sister(Painted._shapes[key], _plain_log)


## Big stones up the corner of a plastered wall.
static func _plain_log(off: float) -> Array:
	return log_shape(6) if off > 0.01 else []


func _quoins(at: Transform3D, x: float, top: PackedVector2Array, s: float) -> void:
	var y := low
	var i := 0
	var up := minf(_at(top, x), high)
	while y < up - 0.16:
		var tall := near(0.27, 0.05)
		var long := 0.34 if i % 2 else 0.2
		out.add(Painted.block(Vector3(long, 0.24, 0.07), 0.028), shift(at, x - s * (long * 0.5 - 0.02), y + tall * 0.5, 0.005, Vector3(0, 0, near(0.0, 2.0))), pick([STONE, STONE_WARM, STONE]))
		y += tall
		i += 1


## Here and there the plaster has come off, and the bricks show.
func _bricks_show(side: String, at: Transform3D, x: float) -> void:
	for k in 2:
		var px := rng.randf_range(-x + 0.4, x - 0.4)
		var py := lerpf(low + 0.25, high - 0.3, rng.randf())
		var free := true
		for h: Dictionary in holes[side]:
			if absf(px - float(h["x"])) < float(h["wide"]) * 0.5 + 0.5 and py > float(h["y"]) - 0.4 and py < float(h["y"]) + float(h["high"]) + 0.35:
				free = false
		if not free:
			continue
		for row in 3:
			for b in [2, 3, 2][row]:
				var bx: float = px + (b - ([2, 3, 2][row] - 1) * 0.5) * 0.19 + near(0.0, 0.015)
				if absf(bx) < x - 0.18:
					out.add(Painted.block(Vector3(0.17, 0.075, 0.03), 0.012), shift(at, bx, py + (row - 1) * 0.095, 0.004, Vector3(0, 0, near(0.0, 2.5))), pick([[Color("cf8a68"), Color("a4644c")], [Color("dba07c"), Color("b0755a")], [Color("c27c5c"), Color("955a44")]]))


# ------------------------------------------------------------ timber framing

func _timber(side: String, colors: Array) -> void:
	var at := on(side)
	var x := half(side)
	var top := _top(side)
	var gable := _highest(top) > high + 0.3
	var z := -0.035
	var list: Array = holes[side].duplicate()
	list.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["x"] < q["x"])
	var doors := []
	for h: Dictionary in list:
		if float(h["y"]) < low + 0.1:
			doors.append(Vector2(float(h["x"]) - float(h["wide"]) * 0.5, float(h["x"]) + float(h["wide"]) * 0.5))
	# The sill, open where there is a door, and the plate the roof lies on.
	var from := -x - 0.03
	for d: Vector2 in doors:
		if d.x > from + 0.1:
			beam(at, Vector3(from, low + 0.09, z), Vector3(d.x, low + 0.09, z), 0.2, 0.12, colors)
		from = d.y
	if from < x - 0.1:
		beam(at, Vector3(from, low + 0.09, z), Vector3(x + 0.03, low + 0.09, z), 0.2, 0.12, colors)
	if high < _highest(top) + 0.05:
		# (It bends down where the roof sags, or it would come through the shingles.)
		var plate := []
		for i in 7:
			var px := lerpf(-x - 0.05, x + 0.05, i / 6.0)
			var y := high - 0.02
			if under.is_valid():
				y = minf(y, _at(top, clampf(px, -x, x)) - 0.21)
			plate.append(Vector3(px, y, z - 0.012))
		out.add(Painted.bar(plate, 0.2, 0.13, Vector3.FORWARD, 0.022), at, Painted.tone(colors, near(0.0, 0.05)), 0.9)
	# The corners, and a post on both sides of every hole.
	var posts: Array[float] = [-x + 0.08, x - 0.08]
	for h: Dictionary in list:
		if float(h["y"]) > high - 0.2:
			continue
		for s: float in [-1.0, 1.0]:
			var px: float = h["x"] + s * (float(h["wide"]) * 0.5 + 0.2)
			var near_one := false
			for p in posts:
				near_one = near_one or absf(p - px) < 0.3
			if not near_one:
				posts.append(px)
	posts.sort()
	for i in posts.size():
		var edge := i == 0 or i == posts.size() - 1
		beam(at, Vector3(posts[i], low + 0.15, z), Vector3(posts[i], high - 0.1, z), 0.19 if edge else 0.15, 0.115 if edge else 0.1, colors)
	# Between the posts: a curved brace where there is room, or a rail.
	var mid := lerpf(low, high, 0.52)
	for i in posts.size() - 1:
		var a := posts[i] + 0.08
		var b := posts[i + 1] - 0.08
		var taken := false
		for h: Dictionary in list:
			if float(h["y"]) < high - 0.2 and float(h["x"]) > a and float(h["x"]) < b:
				taken = true
				if float(h["y"]) > low + 0.55 and b - a > 0.5:
					# Under a window short upright pieces.
					var below: float = float(h["y"]) - 0.13
					beam(at, Vector3(a, below, z), Vector3(b, below, z), 0.13, 0.09, colors)
					var many := maxi(1, roundi((b - a) / 0.5) - 1)
					for k in many:
						var sx := lerpf(a, b, (k + 1.0) / (many + 1.0))
						beam(at, Vector3(sx, low + 0.15, z + 0.01), Vector3(sx, below, z + 0.01), 0.1, 0.07, colors)
		if taken or b - a < 0.34:
			continue
		if b - a < 1.3:
			if i % 2 == 0:
				brace(at, Vector3(a, low + 0.2, z), Vector3(b, high - 0.14, z), 0.1 if i == 0 else -0.1, 0.13, 0.085, colors)
			else:
				brace(at, Vector3(b, low + 0.2, z), Vector3(a, high - 0.14, z), -0.1, 0.13, 0.085, colors)
		else:
			beam(at, Vector3(a, mid, z), Vector3(b, mid, z), 0.13, 0.09, colors)
			for s: float in [-1.0, 1.0]:
				var corner := a if s < 0.0 else b
				brace(at, Vector3(corner - s * minf(0.75, (b - a) * 0.4), high - 0.1, z), Vector3(corner, mid + 0.05, z), -0.13 * s, 0.12, 0.085, colors)
				brace(at, Vector3(corner - s * minf(0.75, (b - a) * 0.4), low + 0.18, z), Vector3(corner, mid - 0.05, z), 0.13 * s, 0.12, 0.085, colors)
	if gable:
		_timber_gable(side, at, top, x, z, colors)


## The triangle under the roof: beams along its edges, a post in the middle and curved struts.
func _timber_gable(side: String, at: Transform3D, top: PackedVector2Array, x: float, z: float, colors: Array) -> void:
	for s in 2:
		var line := []
		for i in 5:
			var p := top[4 - i] if s == 0 else top[4 + i]
			line.append(Vector3(p.x, p.y - 0.16, z))
		out.add(Painted.bar(line, 0.17, 0.09, Vector3.FORWARD, 0.02), at, colors, 0.9)
	var peak := _highest(top)
	var hole_here: Dictionary = {}
	for h: Dictionary in holes[side]:
		if float(h["y"]) + float(h["high"]) > high + 0.2:
			hole_here = h
	if hole_here.is_empty():
		beam(at, Vector3(0.0, high, z), Vector3(0.0, peak - 0.1, z), 0.16, 0.1, colors)
	else:
		var w: float = float(hole_here["wide"]) * 0.5 + 0.2
		var over: float = float(hole_here["y"]) + float(hole_here["high"]) + 0.2
		for s: float in [-1.0, 1.0]:
			var px: float = float(hole_here["x"]) + s * w
			beam(at, Vector3(px, high, z), Vector3(px, minf(_at(top, px) - 0.1, over), z), 0.14, 0.095, colors)
		if over < peak - 0.35:
			var reach := 0.0
			while _at(top, reach) > over + 0.1 and reach < x:
				reach += 0.05
			beam(at, Vector3(-reach, over, z - 0.01), Vector3(reach, over, z - 0.01), 0.15, 0.1, colors)
			beam(at, Vector3(0.0, over, z), Vector3(0.0, peak - 0.1, z), 0.14, 0.095, colors)
	for s: float in [-1.0, 1.0]:
		var a := x * 0.66
		if hole_here.is_empty():
			brace(at, Vector3(s * 0.05, high + 0.12, z + 0.006), Vector3(s * a * 0.78, _at(top, a * 0.78) - 0.12, z + 0.006), 0.13 * s, 0.12, 0.085, colors)
		else:
			beam(at, Vector3(s * a, high, z + 0.006), Vector3(s * a, _at(top, a) - 0.1, z + 0.006), 0.12, 0.085, colors)


# ------------------------------------------------------------ foot, corners

## A foot of field stones that goes deep into the ground (the planet is round).
func foot(colors := STONE, down := 0.55, out_by := 0.07, sides := ["front", "back", "left", "right"]) -> void:
	for side: String in sides:
		part(side)
		var x := half(side) + out_by
		var at := on(side, 0.0, 0.0, out_by)
		var strip := [[-x, x, -down, -down, low, low]]
		out.add(flat(strip, 0.06), at, MORTAR)
		# (maatila: a foot that goes deeper, on a slope, has its stones further down too)
		stones(at, -x - 0.05, x + 0.05, minf(-0.3, 0.3 - down), low - 0.01, 0.36, colors)
		# A course of flat stones on top, where the wall stands.
		var many := maxi(3, roundi(x * 2.0 / 0.55))
		var step := (x * 2.0 + 0.1) / many
		for i in many:
			out.add(slat_shape(), sized(shift(at, -x - 0.05 + (i + 0.5) * step, low - 0.065 + near(0.0, 0.006), -out_by - 0.02), Vector3(step - 0.015, 0.09, out_by * 2.0 + 0.02 + near(0.0, 0.008))), pick([STONE, STONE_WARM, STONE]))
		solid(on(side), Vector3(x * 2.0, low + 0.6, 0.3), Vector3(0.0, (low - 0.6) * 0.5, 0.1), "floor")


# ------------------------------------------------------------ roofs

## A slope between its upper edge p to q and its lower edge a to b (seen from outside p and a are on
## the right). `bell`: how far it hangs in below a straight line, `sag`: how far the ridge hangs down
## in its middle, `curl`: how far its lower corners turn up. slope.call(u, v): u 0 to 1 along, v 0 (top) to 1.
static func slope(p: Vector3, q: Vector3, a: Vector3, b: Vector3, bell := 0.15, sag := 0.1, curl := 0.12) -> Callable:
	return func(u: float, v: float) -> Vector3:
		var at := p.lerp(q, u).lerp(a.lerp(b, u), v)
		var k := (u * 2.0 - 1.0) * (u * 2.0 - 1.0)
		at.y += curl * v * v * k * k - bell * 4.0 * v * (1.0 - v) - sag * (1.0 - k) * (1.0 - v * 0.6)
		return at


## A roof with two slopes. The ridge runs from the front to the back, or from left to right with
## `along` "x". Its walls reach up to it. `opts`: "over" and "ends" (how far it reaches over the walls
## at its lower edges and at the gables), "bell", "sag", "curl", "rows", "tile" ("round", "square",
## "point"), "ears" (what stands on the front gable: "cat" for a cat's two ears, "cross" for boards that cross),
## "verge" (the colour of the boards along the gables), "lace" (they have a carved hem), "cover" ("shingles", "turf"),
## "one_end" (only its front gable is to be seen).
func gable_roof(top: float, colors: Array, opts := {}) -> void:
	var over: float = opts.get("over", 0.42)
	var ends: float = opts.get("ends", 0.36)
	var bell: float = opts.get("bell", 0.16)
	var sag: float = opts.get("sag", 0.1)
	var curl: float = opts.get("curl", 0.12)
	var sideways: bool = opts.get("along", "z") == "x"
	var across := (deep if sideways else wide) * 0.5
	var long := (wide if sideways else deep) * 0.5
	var reach := across + over
	# How far down the lower edge must be so that the roof passes over the top of the walls.
	var v_wall := across / reach
	var drop := (top - high - 0.09 - bell * 4.0 * v_wall * (1.0 - v_wall)) / v_wall
	var at := frame
	if sideways:
		at = frame * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var l := long + ends
	var low_y := top - drop
	# In `at` the ridge runs along z.
	var left := slope(Vector3(0, top, l), Vector3(0, top, -l), Vector3(-reach, low_y, l), Vector3(-reach, low_y, -l), bell, sag, curl)
	var right := slope(Vector3(0, top, -l), Vector3(0, top, l), Vector3(reach, low_y, -l), Vector3(reach, low_y, l), bell, sag, curl)
	slopes = [left, right]
	roof_at = at
	var height := func(x: float, z: float) -> float:
		var v := clampf(absf(x) / reach, 0.0, 1.0)
		var k := pow(z / l, 2.0)
		return top - drop * v + curl * v * v * k * k - bell * 4.0 * v * (1.0 - v) - sag * (1.0 - k) * (1.0 - v * 0.6)
	under = (func(x: float, z: float) -> float: return height.call(-z, x)) if sideways else height
	part("roof")
	var slant := Vector2(reach, drop).length()
	for k in 2:
		cover(at, slopes[k], slant, colors, opts)
	ridge(at, slopes[0], opts.get("ridge", Painted.tone(colors, -0.14)))
	var ears: String = opts.get("ears", "cat")
	for u: float in [1.0] if opts.get("one_end", false) else [0.0, 1.0]:
		verge(at, slopes[0], u, opts.get("verge", CORNER), ears == "cross", opts.get("lace", false))
		verge(at, slopes[1], 1.0 - u, opts.get("verge", CORNER), ears == "cross", opts.get("lace", false))
	if ears == "cat":
		_gable_ears(at, opts.get("ear_size", 1.0), opts.get("verge", CORNER))
	# What is solid: on each side two thin slabs that follow its bend, so that one can stand up close to it inside.
	for s: float in [-1.0, 1.0]:
		for i in 2:
			var x0 := reach * 0.5 * i
			var x1 := x0 + reach * 0.5
			var a := Vector3(s * x0, height.call(x0, l * 0.5), 0.0)
			var b := Vector3(s * x1, height.call(x1, l * 0.5), 0.0)
			var way := (b - a).normalized() * s
			var turn := Basis(way, Vector3(0, 0, 1).cross(way), Vector3(0, 0, 1))
			solids.append([Vector3(a.distance_to(b) + 0.05, 0.08, l * 2.0), at * Transform3D(turn, a.lerp(b, 0.5) - turn.y * 0.01), "wall"])


## A roof with four slopes. `ridge_long`: how long its ridge is (0: a point), from left to right.
func hip_roof(top: float, colors: Array, ridge_long := 0.8, opts := {}) -> void:
	var over: float = opts.get("over", 0.42)
	var bell: float = opts.get("bell", 0.2)
	var sag: float = opts.get("sag", 0.06)
	var curl: float = opts.get("curl", 0.16)
	var x := wide * 0.5 + over
	var z := deep * 0.5 + over
	var v_wall := deep * 0.5 / z
	var drop := (top - high - 0.09 - bell * 4.0 * v_wall * (1.0 - v_wall)) / v_wall
	var y := top - drop
	roof_at = frame
	var r := ridge_long * 0.5
	var p := Vector3(-r, top, 0.0)
	var q := Vector3(r, top, 0.0)
	slopes = [
		slope(p, q, Vector3(-x, y, -z), Vector3(x, y, -z), bell, sag, curl),
		slope(q, p, Vector3(x, y, z), Vector3(-x, y, z), bell, sag, curl),
		slope(p, p, Vector3(-x, y, z), Vector3(-x, y, -z), bell, 0.0, curl),
		slope(q, q, Vector3(x, y, -z), Vector3(x, y, z), bell, 0.0, curl),
	]
	under = Callable()
	part("roof")
	for k in 4:
		cover(frame, slopes[k], Vector2(z if k < 2 else x - r, drop).length(), colors, opts)
	var cap: Array = opts.get("ridge", Painted.tone(colors, -0.14))
	if r > 0.1:
		ridge(frame, slopes[0], cap)
	for k in [0, 1]:
		for u: float in [0.0, 1.0]:
			var line := []
			for i in 9:
				line.append((slopes[k] as Callable).call(u, 1.0 - i / 8.0))
			_caps(frame, line, cap)
	out.put(Painted.lathe([Vector2(0.0, -0.1), Vector2(0.1, -0.06), Vector2(0.13, 0.04), Vector2(0.07, 0.12), Vector2(0.09, 0.2), Vector2(0.05, 0.3), Vector2(0.0, 0.42)], 9), frame * Vector3(0.0 if r < 0.1 else -r, top - 0.02, 0.0), cap)
	if r >= 0.1:
		out.put(Painted.lathe([Vector2(0.0, -0.1), Vector2(0.1, -0.06), Vector2(0.13, 0.04), Vector2(0.07, 0.12), Vector2(0.09, 0.2), Vector2(0.05, 0.3), Vector2(0.0, 0.42)], 9), frame * Vector3(r, top - 0.02, 0.0), cap)
	for k in 4:
		var s: Callable = slopes[k]
		var a: Vector3 = s.call(0.5, 0.0)
		var b: Vector3 = s.call(0.5, 1.0)
		var way := (b - a).normalized()
		var flat_way := Vector3(way.x, 0.0, way.z).normalized()
		var turn := Basis(Vector3.UP.cross(flat_way), way.cross(Vector3.UP.cross(flat_way)), way)
		solids.append([Vector3((x if k < 2 else z) * 1.35, 0.2, a.distance_to(b)), frame * Transform3D(turn, a.lerp(b, 0.5) - turn.y * 0.1), "wall"])


## One slope only: from the wall `side` of the room outward, its upper edge at `top` on the wall.
## `wide_it`, `forward`: its size; `drop`: how much lower its outer edge is.
func lean_to(side: String, along: float, top: float, wide_it: float, forward: float, drop: float, colors: Array, opts := {}) -> Callable:
	var at := on(side, along)
	var h := wide_it * 0.5
	var it := slope(Vector3(-h, top, 0.04), Vector3(h, top, 0.04), Vector3(-h, top - drop, -forward), Vector3(h, top - drop, -forward),
			opts.get("bell", 0.05), opts.get("sag", 0.03), opts.get("curl", 0.07))
	cover(at, it, Vector2(forward, drop).length(), colors, opts)
	for u: float in [0.0, 1.0]:
		var line := []
		for i in 5:
			line.append(it.call(u, i / 4.0) + Vector3((u - 0.5) * 0.03, -0.015, 0.0))
		out.add(Painted.bar(line, 0.15, 0.05, Vector3.RIGHT * (1.0 if u > 0.5 else -1.0), 0.014), at, opts.get("verge", CORNER), 0.5)
	var mid: Vector3 = (it.call(0.5, 0.0) + it.call(0.5, 1.0)) * 0.5
	var tip := atan2(drop, forward)
	solids.append([Vector3(wide_it, 0.12, Vector2(forward, drop).length()), at * Transform3D(Basis(Vector3.RIGHT, -tip), mid - Vector3(0.0, 0.08, 0.0)), "wall"])
	return it


## A round roof like a pointed hat over `at`, `radius` metres wide at its lower edge. `bend`: how far
## its tip leans over (a vector in metres), as if somebody had sat on it.
func round_roof(at: Transform3D, radius: float, eave: float, top: float, colors: Array, bend := Vector2(0.35, 0.1), opts := {}) -> Callable:
	var bell: float = opts.get("bell", 0.32)
	var it := func(u: float, v: float) -> Vector3:
		var a := -u * TAU
		var r := radius * v
		var y := top - (top - eave) * v - bell * 4.0 * v * (1.0 - v) * (1.0 - v * 0.3)
		var b := pow(1.0 - v, 2.6)
		return Vector3(sin(a) * r + bend.x * b, y - bend.length() * 0.5 * b, cos(a) * r + bend.y * b)
	var slant := Vector2(radius, top - eave).length()
	opts = opts.duplicate()
	opts["round"] = true
	cover(at, it, slant, colors, opts)
	slopes = [it]
	roof_at = at
	return it


## Puts a cover on a slope: shingles or turf, with everything that belongs under it.
func cover(at: Transform3D, it: Callable, slant: float, colors: Array, opts := {}) -> void:
	var round_one: bool = opts.get("round", false)
	if opts.get("cover", "shingles") == "turf":
		_turf(at, it, slant, colors)
	else:
		shingles(at, it, opts.get("rows", maxi(3, roundi(slant / 0.3))), colors, opts.get("each", 0.36), opts.get("tile", "round"), round_one)
	# The boards under it, seen from below.
	var rows := []
	var across := 24 if round_one else 7
	for j in 5:
		var row := []
		for i in across + (0 if round_one else 1):
			row.append(it.call(float(i) / across, 1.0 - (j / 4.0) * 0.98) - Vector3(0.0, 0.075, 0.0))
		rows.append(row)
	out.add(Painted.sheet(rows, round_one), at, opts.get("soffit", TIMBER_PALE))
	# And from above, where there is a gap between two shingles.
	var above := []
	for row: Array in rows:
		above.append(PackedVector3Array(row))
	out.add(Painted.sheet(above, round_one, true), at.translated_local(Vector3(0.0, 0.05, 0.0)), Painted.tone(colors, -0.3))
	# The front edge of those boards.
	var edge := [rows[0], []]
	for i in rows[0].size():
		edge[1].append(it.call(float(i) / across, 1.0) + Vector3(0.0, -0.005, 0.0))
	out.add(Painted.sheet(edge, round_one, true), at, Painted.tone(opts.get("soffit", TIMBER_PALE), 0.05))
	caster.add(Painted.sheet(rows, round_one), at, colors)
	caster.add(Painted.sheet([rows[0], rows[2], rows[4]], round_one, true), at, colors)
	# Ends of the rafters.
	if not round_one and opts.get("rafters", true):
		var a: Vector3 = it.call(0.0, 1.0)
		var b: Vector3 = it.call(1.0, 1.0)
		var many := maxi(3, roundi(a.distance_to(b) / 0.62))
		var room_in: float = opts.get("over", 0.42) / slant * 1.5
		for i in many:
			var u := (i + 0.5) / many
			var tip: Vector3 = it.call(u, 0.985)
			var back: Vector3 = it.call(u, maxf(1.0 - room_in, 0.3))
			var down := Vector3(0.0, -0.125, 0.0)
			out.add(Painted.block(Vector3(0.075, 0.1, back.distance_to(tip)), 0.016), at * Transform3D(Basis.looking_at(tip - back), (back + tip) * 0.5 + down), TIMBER, 0.6)


## Rows of shingles with soft uneven edges, each over the one below.
func shingles(at: Transform3D, it: Callable, rows: int, colors: Array, each := 0.36, tile := "round", round_one := false) -> void:
	var tones := Painted.tones(colors, 0.11, 4)
	var shape := shingle_shape(tile)
	for j in rows:
		var v1 := 1.0 - float(j) / rows
		var v0 := maxf(v1 - 1.32 / rows, 0.0)
		var a: Vector3 = it.call(0.0, v1)
		var b: Vector3 = it.call(0.5 if round_one else 1.0, v1)
		var row_wide := a.distance_to(b) * (PI if round_one else 1.0)
		if row_wide < 0.12:
			continue
		var count := maxi(4 if round_one else 1, roundi(row_wide / each))
		var step := 1.0 / count
		var odd := j % 2 == 1
		for i in (count + 1 if odd and not round_one else count):
			var u0 := (i - (0.5 if odd else 0.0)) * step
			var u1 := u0 + step
			if not round_one:
				u0 = maxf(u0, 0.0)
				u1 = minf(u1, 1.0)
			var u := (u0 + u1) * 0.5
			var tip: Vector3 = it.call(u, v1)
			var up: Vector3 = it.call(u, v0) - tip
			var x: Vector3 = it.call(u1, v1) - it.call(u0, v1)
			var w := x.length() * 0.985
			x /= maxf(w, 0.001)
			var long := up.length()
			var y := up / long
			var z := x.cross(y).normalized()
			var off := rng.randf()
			y = (y + x * (off - 0.5) * 0.05)
			out.add(shape, at * Transform3D(Basis(x * w, y * long, z), tip - y * off * 0.03 - z * (0.006 + off * 0.012)), tones[int(off * 97.0) % 4])


## A shingle: 1 wide, 1 long from its lower edge (y = 0) up, about 5 cm thick there. The outside is -Z.
static func shingle_shape(kind := "round") -> Array:
	var key := ["shingle", kind]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var tip := [Vector2(-0.5, 0.2), Vector2(-0.34, 0.045), Vector2(0.0, 0.0), Vector2(0.34, 0.045), Vector2(0.5, 0.2)]
	if kind == "square":
		tip = [Vector2(-0.5, 0.05), Vector2(-0.45, 0.005), Vector2(0.0, 0.0), Vector2(0.45, 0.005), Vector2(0.5, 0.05)]
	elif kind == "point":
		tip = [Vector2(-0.5, 0.26), Vector2(-0.26, 0.1), Vector2(0.0, 0.0), Vector2(0.26, 0.1), Vector2(0.5, 0.26)]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var thick := 0.05
	# The face: a little pillow.
	for p: Vector2 in tip:
		points.append(Vector3(p.x, p.y, -thick * (1.0 - p.y * 0.8)))
		normals.append(Vector3(p.x * 0.45, -0.25, -1.0).normalized())
		along.append(Vector2(p.y, p.x))
	for x: float in [0.5, -0.5]:
		points.append(Vector3(x, 1.0, -0.012))
		normals.append(Vector3(x * 0.45, 0.0, -1.0).normalized())
		along.append(Vector2(1.0, x))
	for i in range(1, 6):
		corners.append_array([0, i, i + 1])
	# Its thick lower edge.
	var first := points.size()
	for p: Vector2 in tip:
		for z: float in [-thick * (1.0 - p.y * 0.8), 0.02]:
			points.append(Vector3(p.x, p.y, z))
			normals.append(Vector3(p.x * 1.4, -1.0, -0.1).normalized())
			along.append(Vector2.ZERO)
	for i in 4:
		Painted._quad(points, normals, corners, first + i * 2, first + i * 2 + 1, first + i * 2 + 3, first + i * 2 + 2)
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted.sister(Painted._shapes[key], Painted.faces.bind(Painted._shapes[key], [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 5], [0, 5, 6], [7, 8, 12, 11], [11, 12, 16, 15]]))


## Caps along the ridge of a roof, each over the next.
func ridge(at: Transform3D, it: Callable, colors: Array) -> void:
	var line := []
	for i in 13:
		line.append(it.call(i / 12.0, 0.0) + Vector3(0.0, 0.035, 0.0))
	_caps(at, line, colors)


func _caps(at: Transform3D, line: Array, colors: Array, each := 0.36, size := 0.17) -> void:
	var tones := Painted.tones(colors, 0.08)
	var long := 0.0
	for i in line.size() - 1:
		long += (line[i] as Vector3).distance_to(line[i + 1])
	var count := maxi(2, roundi(long / each))
	var walk := func(t: float) -> Vector3:
		var k := clampf(t, 0.0, 1.0) * (line.size() - 1)
		var i := mini(int(k), line.size() - 2)
		return (line[i] as Vector3).lerp(line[i + 1], k - i)
	for i in count:
		var a: Vector3 = walk.call(float(i) / count)
		var b: Vector3 = walk.call((i + 1.25) / count)
		var way := (b - a).normalized()
		var x := way.cross(Vector3.UP).normalized()
		var up := x.cross(way)
		out.add(cap_shape(), at * Transform3D(Basis(x * size, up * size, -way * a.distance_to(b)), a), tones[rng.randi() % 4])


## Half a pipe, 1 long along -Z from the origin, its rim 1 from the middle, a little wider at its start.
static func cap_shape() -> Array:
	var key := ["cap"]
	if Painted._shapes.has(key):
		return Painted._shapes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var sides := 6
	for ring: Array in [[0.0, 1.05], [1.0, 0.8]]:
		for i in sides + 1:
			var a := lerpf(-0.62, 0.62, float(i) / sides) * PI
			points.append(Vector3(sin(a) * ring[1], cos(a) * ring[1] - 0.35, -float(ring[0])))
			normals.append(Vector3(sin(a), cos(a), 0.25 if ring[0] == 0.0 else 0.0).normalized())
			along.append(Vector2(ring[0], a))
	for i in sides:
		Painted._quad(points, normals, corners, i, i + 1, sides + 2 + i, sides + 1 + i)
	var first := points.size()
	points.append(Vector3(0.0, 0.1, 0.0))
	normals.append(Vector3.BACK)
	along.append(Vector2.ZERO)
	for i in sides + 1:
		points.append(points[i])
		normals.append(Vector3.BACK)
		along.append(Vector2.ZERO)
	for i in sides:
		Painted._three(points, normals, corners, first, first + 1 + i, first + 2 + i)
	Painted._shapes[key] = [points, normals, along, corners]
	return Painted.sister(Painted._shapes[key], Painted.faces.bind(Painted._shapes[key], [[0, 2, 9, 7], [2, 4, 11, 9], [4, 6, 13, 11], [14, 15, 17], [14, 17, 19], [14, 19, 21]]))


## The board along the edge of a gable. With `ears` it goes on over the ridge to a point, like a cat's ear.
func verge(at: Transform3D, it: Callable, u: float, colors: Array, ears := false, lace := false) -> void:
	var line := []
	var wides := []
	var a: Vector3 = it.call(u, 0.0)
	var b: Vector3 = it.call(u, 0.12)
	var outward := (a - (it.call(0.5, 0.0) as Vector3)) * Vector3(1.0, 0.0, 1.0)
	outward = outward.normalized()
	if ears:
		line.append(a + (a - b).normalized() * 0.42 + Vector3(0.0, 0.12, 0.0))
		wides.append(0.03)
		line.append(a + (a - b).normalized() * 0.2 + Vector3(0.0, 0.03, 0.0))
		wides.append(0.17)
	for i in 8:
		line.append(it.call(u, i / 7.0 * 1.015) + Vector3(0.0, -0.02, 0.0))
		wides.append(0.21 if i < 7 else 0.17)
	for i in line.size():
		line[i] += outward * 0.03
	out.add(Painted.bar(line, wides, 0.05, outward, 0.014), at, colors, 0.5)
	# A thin strip on top that covers the ends of the shingles.
	var strip := []
	for i in 8:
		strip.append(it.call(u, i / 7.0 * 1.01) + Vector3(0.0, 0.075, 0.0) + outward * 0.015)
	out.add(Painted.bar(strip, 0.13, 0.035, Vector3.UP, 0.01), at, Painted.tone(colors, -0.05), 0.5)
	if lace:
		var long := (it.call(u, 0.0) as Vector3).distance_to(it.call(u, 1.0))
		var many := roundi(long / 0.17)
		var bump := [Vector2(-0.085, 0.06), Vector2(-0.085, -0.01), Vector2(-0.05, -0.055), Vector2(0.0, -0.075), Vector2(0.05, -0.055), Vector2(0.085, -0.01), Vector2(0.085, 0.06)]
		var turned := Basis(Vector3.UP.cross(-outward).normalized(), Vector3.UP, -outward)
		for i in many:
			var p: Vector3 = it.call(u, (i + 0.5) / many)
			out.add(Painted.relief(bump, 0.03, 0.01), at * Transform3D(turned, p + Vector3(0.0, -0.17, 0.0) + outward * 0.02), colors)


## Two cat's ears on the front gable of a roof, pink inside.
func _gable_ears(at: Transform3D, size: float, colors: Array, from := 0.1) -> void:
	for k in 2:
		var u := 1.0 if k == 0 else 0.0
		var it: Callable = slopes[k]
		var a: Vector3 = it.call(u, from)
		var long := (it.call(u, 0.0) as Vector3).distance_to(it.call(u, 1.0))
		var b: Vector3 = it.call(u, from + 0.62 * size / long)
		var x := (b - a).normalized() if k == 1 else (a - b).normalized()
		var y := Vector3(0.0, 0.0, 1.0).cross(x)
		ear(at * Transform3D(Basis(x, y, Vector3(0.0, 0.0, 1.0)), (a + b) * 0.5 + Vector3(0.0, -0.02, 0.05)), size, colors, 0.13 if k == 0 else -0.13)


## A cat's ear that stands on the origin of `at`, 0.62 metres wide and high when `size` is 1. Its tip leans
## `lean` metres to +x.
func ear(at: Transform3D, size := 1.0, colors := CORNER, lean := 0.0, inside := Pal.ROSE) -> void:
	var outline := func(k: float, deep: float) -> Array:
		var p := Vector2(-0.31, 0.0)
		var q := Vector2(0.31, 0.0)
		var tip := Vector2(lean, 0.6)
		var middle := Vector2(lean * 0.4, 0.17)
		var points := []
		for way: Array in [[p, tip, -0.05], [tip, q, -0.05]]:
			for i in 4:
				var t := i / 4.0
				var from_it: Vector2 = way[0]
				var to_it: Vector2 = way[1]
				var bulge := (to_it - from_it).orthogonal().normalized() * sin(t * PI) * float(way[2])
				points.append((middle + (from_it.lerp(to_it, t) + bulge - middle) * k) * size)
		points.append((middle + (q - middle) * k) * size)
		if deep > 0.0:
			points.append(Vector2(q.x * 0.9, -deep) * size)
			points.append(Vector2(p.x * 0.9, -deep) * size)
		return points
	out.add(Painted.plate(outline.call(1.0, 0.1), 0.11 * size, 0.028 * size), at, colors)
	out.add(Painted.plate(outline.call(0.62, 0.0), 0.03, 0.008), shift(at, 0.0, 0.0, 0.055 * size), inside)


## A gutter along the lower edge of a slope (one of `slopes`, `at` is roof_at), and a pipe down the corner of the wall at
## the end `down` of it (0 or 1). It ends 0.86 m over the floor of the room, over a barrel perhaps.
func gutter(at: Transform3D, it: Callable, down := 1.0, colors := IRON) -> void:
	var line := []
	var to_room := frame.affine_inverse() * at
	for i in 7:
		var p: Vector3 = it.call(i / 6.0, 1.0)
		var back: Vector3 = it.call(i / 6.0, 0.9)
		line.append(to_room * (p + ((p - back) * Vector3(1, 0, 1)).normalized() * 0.07 + Vector3(0.0, -0.05 - 0.03 * absf(i / 6.0 - (1.0 - down)), 0.0)))
	out.add(Painted.tube(line, 0.06, 7, 1), frame, colors)
	# The pipe leaves it over the corner of the house, and goes in under the eaves to the wall.
	var a: Vector3 = line[0]
	var c: Vector3 = line[6]
	var k := Vector3.AXIS_X if absf(c.x - a.x) > absf(c.z - a.z) else Vector3.AXIS_Z
	var o := Vector3.AXIS_Z if k == Vector3.AXIS_X else Vector3.AXIS_X
	var room_half := Vector3(wide * 0.5, 0.0, deep * 0.5)
	var u := clampf(inverse_lerp(a[k], c[k], signf(c[k] - a[k]) * (1.0 if down > 0.5 else -1.0) * (room_half[k] - 0.17)), 0.0, 1.0)
	var from: Vector3 = (line[int(u * 5.99)] as Vector3).lerp(line[int(u * 5.99) + 1], u * 5.99 - int(u * 5.99))
	var out_way := Vector3.ZERO
	out_way[o] = signf(from[o])
	var gap := absf(from[o]) - room_half[o] - 0.08
	var pipe := [from, from + Vector3(0.0, -0.12, 0.0), from - out_way * gap * 0.8 + Vector3(0.0, -0.14 - gap * 0.7, 0.0), from - out_way * gap + Vector3(0.0, -0.3 - gap * 0.8, 0.0)]
	pipe.append(Vector3(pipe[3].x, low + 1.06, pipe[3].z))
	pipe.append(pipe[4] + out_way * 0.2 + Vector3(0.0, -0.2, 0.0))
	out.add(Painted.tube(pipe, 0.045, 7, 2), frame, colors)
	for y: float in [0.3, 0.75]:
		out.add(Painted._box(Vector3(0.13, 0.03, 0.13)), Transform3D(frame.basis, frame * (pipe[4] as Vector3).lerp(pipe[3], y)), colors)


## Turf on birch bark: a thick soft mat with grass and flowers, held at its lower edge by a log.
func _turf(at: Transform3D, it: Callable, slant: float, colors: Array) -> void:
	var rows := []
	var across := 9
	var many := maxi(5, roundi(slant / 0.4))
	for j in many + 1:
		var row := []
		var v := 1.0 - float(j) / many
		for i in across + 1:
			var bump := 0.0 if j == 0 or i == 0 or i == across else rng.randf() * 0.05
			row.append(it.call(float(i) / across, v) + Vector3(0.0, 0.13 + bump, 0.0))
		rows.append(row)
	out.add(Painted.sheet(rows, false, true), at, colors)
	# Its edges: earth, and the bark under it.
	for k in 3:
		var upper := []
		var lower := []
		if k == 0:
			upper = rows[0]
			for p: Vector3 in upper:
				lower.append(p + Vector3(0.0, -0.17, 0.0))
		else:
			for j in many + 1:
				var row: Array = rows[many - j if k == 1 else j]
				upper.append(row[0 if k == 1 else across])
				lower.append(upper[-1] + Vector3(0.0, -0.17, 0.0))
		out.add(Painted.sheet([lower, upper], false, true), at, EARTH)
	var line := []
	for i in 6:
		line.append(it.call(i / 5.0, 1.0) + Vector3(0.0, 0.06, 0.0))
	out.add(Painted.tube(line, [0.085, 0.09, 0.08, 0.09, 0.08, 0.075], 8, 1), at, [Color("efe6cf"), Color("bdb092")])
	# Bark showing between the log and the turf.
	for i in roundi((line[0] as Vector3).distance_to(line[-1]) / 0.3):
		var u := (i + rng.randf()) * 0.3 / (line[0] as Vector3).distance_to(line[-1])
		if u < 0.98:
			out.put(Painted.block(Vector3(0.05, 0.03, 0.16), 0.01), at * ((it.call(u, 1.0) as Vector3) + Vector3(0.0, 0.07, 0.0)), TIMBER)
	# Grass and flowers, more of it near the edges.
	var blades := roundi((line[0] as Vector3).distance_to(line[-1]) * slant * 5.0)
	for i in blades:
		var u := rng.randf()
		var v := rng.randf()
		var p: Vector3 = it.call(u, v)
		var size := near(0.2, 0.07)
		var lean := Basis.from_euler(Vector3(near(-0.15, 0.3), rng.randf() * TAU, near(0.0, 0.25))).scaled(Vector3.ONE * size)
		out.add(tuft_shape(), at * Transform3D(lean, p + Vector3(0.0, 0.12, 0.0)), pick([colors, Pal.GRASS, Pal.CLOVER, Pal.HAY, Pal.MOSS]))
		if i % 9 == 0:
			blossom(at * Transform3D(Basis.from_euler(Vector3(near(0.0, 0.4), 0.0, near(0.0, 0.4))), p + Vector3(0.05, 0.14 + size * 0.8, 0.0)), near(0.055, 0.012), pick([FLOWERS[1], FLOWERS[3], FLOWERS[2]]))


# ------------------------------------------------------------ insides (of a house she can walk into)

## The inside of a wall: plaster, with upright boards up to `panel` metres and a rail on them. It is seen from
## the room only. The edges of its holes are closed. `thick`: how thick the wall is.
func inside(side: String, colors: Array, panel := 1.05, boards := TIMBER_PALE, thick := 0.2, rail := TIMBER) -> void:
	part(side)
	var at := on(side)
	var top := _top(side)
	var x := half(side)
	inner.add(flat(cut(side, top, []), thick, true), at, colors)
	if panel > 0.0:
		var count := roundi(x * 2.0 / 0.24)
		var step := x * 2.0 / count
		var edges := []
		for i in range(1, count):
			edges.append(-x + i * step)
		var line := PackedVector2Array([Vector2(-x, low + panel), Vector2(x, low + panel)])
		var tones := Painted.tones(boards, 0.06)
		var sorted := [[], [], [], []]
		for s: Array in cut(side, line, edges):
			sorted[(floori((float(s[0]) + x + 0.001) / step) * 5) % 4].append(s)
		for k in 4:
			if sorted[k].size() > 0:
				inner.add(flat(sorted[k], thick + 0.025, true), at, tones[k], 0.8)
		for bit: Vector2 in _free_along(side, low + panel - 0.04, low + panel + 0.04, PackedVector2Array([Vector2(-x, 99.0), Vector2(x, 99.0)]), x - thick, 0.1):
			inner.add(Painted.bar([Vector3(bit.x, low + panel, thick + 0.045), Vector3(bit.y, low + panel, thick + 0.045)], 0.07, 0.06, Vector3.BACK, 0.015), at, rail, 0.8)
		for bit: Vector2 in _free_along(side, low, low + 0.1, PackedVector2Array([Vector2(-x, 99.0), Vector2(x, 99.0)]), x - thick, 0.06):
			inner.add(Painted.bar([Vector3(bit.x, low + 0.06, thick + 0.04), Vector3(bit.y, low + 0.06, thick + 0.04)], 0.12, 0.04, Vector3.BACK, 0.012), at, rail, 0.8)
	for h: Dictionary in holes[side]:
		reveal(at, h, thick)


## The four edges of a hole, as thick as the wall, and the boards round it on the inside.
func reveal(at: Transform3D, it: Dictionary, thick := 0.2, colors := CORNER) -> void:
	var outer := []
	var within := []
	var edge := hole_edge(it)
	for i in range(edge.size(), -1, -1):
		var p: Vector2 = edge[i % edge.size()]
		outer.append(Vector3(p.x, p.y, -0.01))
		within.append(Vector3(p.x, p.y, thick + 0.03))
	var normals_ok := Painted.sheet([outer, within], false, true)
	inner.add(normals_ok, at, colors)
	var turned := at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, thick)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var there := it.duplicate()
	there["x"] = -float(it["x"])
	casing(turned, there, 0.1, 0.05, colors, float(it["y"]) > low + 0.1, inner)


## The walls as something solid, up to the roof, and the floor. Every hole that begins at the floor and is at least
## `way` metres wide is left open to walk through; windows are not. For a house she can walk into.
func solid_walls(thick := 0.24, way := 0.8, sides := ["front", "back", "left", "right"]) -> void:
	for side: String in sides:
		var at := on(side)
		var x := half(side)
		var top := _top(side)
		var eaves := minf(top[0].y, top[-1].y)
		var gates: Array = [[x, x, 0.0]]
		for it: Dictionary in holes[side]:
			if float(it["y"]) < low + 0.12 and float(it["wide"]) >= way:
				gates.append([float(it["x"]) - float(it["wide"]) * 0.5, float(it["x"]) + float(it["wide"]) * 0.5, float(it["y"]) + float(it["high"])])
		gates.sort_custom(func(a: Array, c: Array) -> bool: return a[0] < c[0])
		var from := -x
		for gate: Array in gates:
			if gate[0] - from > 0.02:
				solid(at, Vector3(gate[0] - from, eaves + 0.4, thick), Vector3((from + gate[0]) * 0.5, (eaves - 0.4) * 0.5, thick * 0.5), "wall")
			if gate[1] > gate[0] and eaves > gate[2]:
				solid(at, Vector3(gate[1] - gate[0], eaves - gate[2], thick), Vector3((gate[0] + gate[1]) * 0.5, (eaves + gate[2]) * 0.5, thick * 0.5), "wall")
			from = gate[1]
		if _highest(top) > eaves + 0.3:
			var gable := PackedVector3Array()
			for p in top:
				gable.append_array([Vector3(p.x, p.y, 0.0), Vector3(p.x, p.y, thick)])
			solids.append([gable, at, "wall"])
	solid(frame, Vector3(wide, 0.9, deep), Vector3(0.0, low - 0.45, 0.0), "floor")


## The boards of the roof seen from inside, its rafters, and a beam along the ridge.
func inside_roof(boards := TIMBER_PALE, beams := TIMBER, many := 6) -> void:
	part("roof")
	var tones := Painted.tones(boards, 0.06)
	for slope_it: Callable in slopes:
		var rows := 9
		for j in rows:
			var strip := []
			for v: float in [1.0 - float(j) / rows, 1.0 - float(j + 1) / rows]:
				var row := []
				for i in 7:
					row.append((slope_it.call(i / 6.0, v) as Vector3) - Vector3(0.0, 0.13, 0.0))
				strip.append(row)
			inner.add(Painted.sheet(strip), roof_at, tones[(j * 3) % 4], 0.8)
		for i in many:
			var u := lerpf(0.12, 0.88, float(i) / (many - 1))
			var line := []
			for k in 6:
				line.append((slope_it.call(u, k * 0.18) as Vector3) - Vector3(0.0, 0.2, 0.0))
			inner.add(Painted.bar(line, 0.12, 0.15, Vector3.UP, 0.02, 0), roof_at, beams, 0.8)
	var ridge_line := []
	for i in 7:
		ridge_line.append(((slopes[0] as Callable).call(lerpf(0.05, 0.95, i / 6.0), 0.0) as Vector3) - Vector3(0.0, 0.3, 0.0))
	inner.add(Painted.bar(ridge_line, 0.16, 0.18, Vector3.UP, 0.025), roof_at, beams, 0.8)


# ------------------------------------------------------------ round houses

## A frame on a round wall `radius` metres from the middle of the room, `turn` degrees from the front (to +x).
func on_round(turn: float, up: float, radius: float) -> Transform3D:
	var a := deg_to_rad(turn)
	return frame * Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * radius, up, -cos(a) * radius))


## A round wall with its foot of field stones, a little wider at the bottom.
func round_wall(radius: float, colors: Array, stone := STONE) -> void:
	part("middle")
	var body_it := Painted.lathe([Vector2(radius * 1.05, low - 0.05), Vector2(radius * 1.01, lerpf(low, high, 0.3)), Vector2(radius * 0.985, lerpf(low, high, 0.65)), Vector2(radius, high + 0.15)], 26)
	both(body_it, frame, colors)
	out.add(Painted.drum(radius * 1.05, radius * 1.03, low + 0.5, 26), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.55, 0.0)), MORTAR)
	var many := roundi(TAU * radius / 0.4)
	for row in 2:
		for i in many:
			var at := on_round((i + row * 0.5 + near(0.0, 0.08)) * 360.0 / many, -0.02 + row * 0.2 * low / 0.3, radius * 1.06)
			out.add(stone_shape(rng.randi() % 6), sized(shift(at, 0.0, 0.0, 0.0, Vector3(0, 0, near(0.0, 7.0))), Vector3(TAU * radius / many * 1.03, 0.25 * low / 0.3, 0.2)), pick([stone, STONE_WARM, STONE_DARK, stone]))
	solid_post(frame * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.4, 0.0)), radius * 1.03, high + 0.6)
	solid_post(frame * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.4, 0.0)), radius * 1.1, low + 0.4)


## A window on a round wall (its frame stands out so far that the wall does not show in it).
func round_window(turn: float, up: float, w: float, h: float, radius: float, arch := 1.0, round_low := 1.0, opts := {}) -> Transform3D:
	var at := on_round(turn, 0.0, radius - 0.05)
	var it := {"x": 0.0, "y": up, "wide": w, "high": h, "arch": arch, "low": round_low}
	var trim: Array = opts.get("trim", CORNER)
	casing(at, it, opts.get("frame", 0.11), 0.13, trim, opts.get("sill", round_low < 0.1))
	bars(at, it, opts.get("down", 1), opts.get("across", 1), trim, 0.035, -0.085)
	pane(at, it, -0.062)
	if opts.has("curtains"):
		curtains(at, it, opts["curtains"], -0.068)
	if opts.has("cat"):
		cat_in_window(shift(at, 0.0, 0.0, 0.102), it, h * 0.6, opts["cat"])
	if opts.has("shutters"):
		shutters(shift(at, 0.0, 0.0, 0.03), it, opts["shutters"], opts.get("cut", "moon"))
	if opts.has("flowers"):
		flower_box(shift(at, 0.0, up - 0.04, 0.05), w + 0.16, opts.get("box", TIMBER_PALE), opts["flowers"])
	return at


# ------------------------------------------------------------ small roofs and rooms on a house

## Remembers the room while `make` builds another one, such as a dormer or a porch.
func beside(make: Callable) -> void:
	var kept := [frame, wide, deep, low, high, holes, slopes, under, only_part, roof_at, rough]
	make.call()
	frame = kept[0]
	wide = kept[1]
	deep = kept[2]
	low = kept[3]
	high = kept[4]
	holes = kept[5]
	slopes = kept[6]
	under = kept[7]
	only_part = kept[8]
	roof_at = kept[9]
	rough = kept[10]


## A dormer: a small gabled room with a window that looks out of the roof toward `side`. `along` is its
## place, `up` the height of its foot, `forward` how far its face stands from the wall below (less than 0: behind it).
func dormer(side: String, along: float, up: float, forward: float, w: float, tall: float, colors: Array, roof_colors: Array, opts := {}) -> void:
	var long: float = opts.get("deep", 1.2)
	var at := on(side, along, 0.0, forward - long * 0.5)
	var from: Array[Vector2i] = []
	for paint: Painted in [out.near, out.afar]:
		from.append(Vector2i(paint._points.size(), paint._corners.size()))
	var depths := PackedFloat32Array()
	if under.is_valid():
		var home := frame.affine_inverse() * at
		for i in 17:
			var p := home * Vector3(0.0, 0.0, i * 0.2 - 1.6)
			depths.append(under.call(p.x, p.z) - 0.05)
	beside(func() -> void:
		only_part = PART["roof"]
		room(w, long, up, up + tall, at)
		var it := hole("front", 0.0, up + 0.12, w * 0.5, tall * 0.92, opts.get("arch", 0.0))
		gable_roof(up + tall + w * opts.get("steep", 0.62), roof_colors, {"over": 0.2, "ends": 0.2, "bell": 0.05, "sag": 0.02, "curl": 0.04, "each": 0.3, "ears": opts.get("ears", ""), "ear_size": opts.get("ear_size", 0.5), "rafters": false, "one_end": true})
		solids.resize(solids.size() - 2)
		walls(opts.get("style", "plain"), colors, opts.get("trim", CORNER), ["front", "left", "right"])
		window(it, [], opts.get("trim", CORNER), {"frame": 0.08, "curtains": Pal.WHITE} if opts.get("curtains", true) else {"frame": 0.08}))
	if not depths.is_empty():
		for i in 2:
			_press_up([out.near, out.afar][i], from[i], at, depths)


## What was added to `paint` after `from` (points, corners) and is under the big roof is pressed up against it from below, so
## that it does not hang into the room. `depths`: how high that roof is, every 0.2 m from 1.6 m before the
## middle of `at` to 1.6 m behind it.
func _press_up(paint: Painted, from: Vector2i, at: Transform3D, depths: PackedFloat32Array) -> void:
	var points := paint._points
	paint._points = PackedVector3Array()
	var there := at.affine_inverse() * points.slice(from.x)
	var hidden := PackedByteArray()
	hidden.resize(there.size())
	for i in there.size():
		var f := clampf((there[i].z + 1.6) * 5.0, 0.0, 15.99)
		var k := int(f)
		var h := lerpf(depths[k], depths[k + 1], f - k)
		if there[i].y < h:
			var p := there[i]
			p.y = h
			points[from.x + i] = at * p
			hidden[i] = 1
	paint._points = points
	var corners := paint._corners.slice(0, from.y)
	for t in range(from.y, paint._corners.size(), 3):
		var a := paint._corners[t]
		var c := paint._corners[t + 1]
		var d := paint._corners[t + 2]
		if hidden[a - from.x] + hidden[c - from.x] + hidden[d - from.x] < 3:
			corners.append(a)
			corners.append(c)
			corners.append(d)
	paint._corners = corners


## A little roof over a door, on two carved brackets.
func hood(side: String, along: float, top: float, w: float, forward: float, colors: Array, wood := TIMBER, opts := {}) -> void:
	part(side)
	var at := on(side, along)
	lean_to(side, along, top, w, forward, forward * 0.62, colors, {"each": 0.26, "rows": 3, "rafters": false, "curl": 0.05, "verge": opts.get("verge", wood)})
	for s: float in [-1.0, 1.0]:
		var x := s * (w * 0.5 - 0.12)
		out.add(Painted.bar([Vector3(x, top - 0.14, -0.05), Vector3(x, top - forward * 0.42 - 0.13, -forward * 0.75)], 0.07, 0.08, Vector3.UP, 0.016), at, wood, 0.8)
		brace(at * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.0, 0.0)), Vector3(0.03, top - 0.75, 0.0), Vector3(forward * 0.62, top - forward * 0.42 - 0.16, 0.0), 0.09, 0.075, 0.07, wood)


## A porch in front of a door: a floor of boards, two or four posts, a railing, a little roof with two
## slopes, and steps. Its floor is as high as the room's. Gives back the frame of its front edge.
func porch(side: String, along: float, w: float, forward: float, top: float, roof_colors: Array, opts := {}) -> Transform3D:
	var at := on(side, along, 0.0, forward * 0.5)
	var wood: Array = opts.get("wood", TIMBER_PALE)
	var floor_y := low
	beside(func() -> void:
		only_part = opts.get("part", -1)
		room(w, forward, floor_y, opts.get("post", 1.55) + floor_y, at)
		part("porch")
		deck_on(at, w, forward, floor_y, wood)
		var x := w * 0.5 - 0.1
		var z := -forward * 0.5 + 0.1
		var post_top := high - 0.02
		for s: float in [-1.0, 1.0]:
			post_on(at, Vector3(s * x, floor_y, z), post_top - floor_y, 0.13, opts.get("post_colors", wood))
			railing(at, Vector3(s * x, floor_y, z), Vector3(s * x, floor_y, forward * 0.5 - 0.02), 0.5, opts.get("post_colors", wood))
			brace(at, Vector3(s * x, post_top - 0.42, z), Vector3(s * (x - 0.36), post_top - 0.02, z), 0.07 * s, 0.075, 0.07, opts.get("post_colors", wood))
			out.add(Painted.bar([Vector3(s * x, post_top, z - 0.1), Vector3(s * x, post_top, forward * 0.5)], 0.12, 0.13, Vector3.UP, 0.02), at, wood, 0.8)
			solid(at, Vector3(0.14, 1.6, 0.14), Vector3(s * x, floor_y + 0.8, z), "thing")
			solid(at, Vector3(0.1, 0.55, forward), Vector3(s * x, floor_y + 0.27, 0.0), "thing")
		out.add(Painted.bar([Vector3(-x - 0.1, post_top + 0.02, z), Vector3(x + 0.1, post_top + 0.02, z)], 0.12, 0.13, Vector3.UP, 0.02), at, wood, 0.8)
		gable_roof(top, roof_colors, {"over": 0.24, "ends": 0.26, "bell": 0.06, "sag": 0.03, "curl": 0.06, "each": 0.32, "ears": opts.get("ears", "cat"), "ear_size": opts.get("ear_size", 0.62), "lace": opts.get("lace", false), "verge": opts.get("verge", CORNER), "one_end": true})
		# The little triangle in front: boards with a heart.
		part("porch")
		only_part = out.side
		wall_gable("front", opts.get("gable", wood), opts.get("cut", "heart")))
	part("porch")
	steps(shift(at, 0.0, 0.0, forward * 0.5), floor_y, minf(w * 0.72, 1.6))
	return shift(at, 0.0, 0.0, forward * 0.5)


## A veranda along a wall: a floor of boards as high as the room's, posts with curved braces, a railing, a roof
## with one slope that meets the wall at `top`, and steps. Its outer edge is `forward` metres from the wall.
## `opts`: "gap" and "gap_at" (how wide the way in is, and where along the veranda), "posts" (where along it the posts
## stand; the way in must be between two of them), "drop" (how much lower than `top` the edge of the roof is),
## "lanterns" (where along the edge they hang), "ends" (a railing at the left and right end, [true, true]), "steps"
## (true), the colours "wood", "beams", "railing", and "roof" (more for cover()). Gives back the frame of its outer edge
## on the ground.
func veranda(side: String, along: float, w: float, forward: float, top: float, roof_colors: Array, opts := {}) -> Transform3D:
	part("porch")
	var at := on(side, along, 0.0, forward)
	var wood: Array = opts.get("wood", TIMBER_PALE)
	var dark: Array = opts.get("beams", TIMBER)
	var rail: Array = opts.get("railing", CORNER)
	var gap: float = opts.get("gap", 1.7)
	var gap_at: float = opts.get("gap_at", 0.0)
	var drop: float = opts.get("drop", 0.5)
	var ends: Array = opts.get("ends", [true, true])
	var x := w * 0.5
	var y := low
	var beam_y := top - drop - 0.08
	var line := 0.16  # the posts stand this far from the edge
	var posts: Array = opts.get("posts", [])
	if posts.is_empty():
		posts = [-x + 0.17, gap_at - gap * 0.5 - 0.1, gap_at + gap * 0.5 + 0.1, x - 0.17]
	# The floor on short stone posts, dark under it. It stays when the roof is taken away to see in.
	part("middle")
	var tones := Painted.tones(wood, 0.07)
	var many := roundi(w / 0.26)
	var step := w / many
	out.add(Painted._box(Vector3(w - 0.03, 0.01, forward - 0.03)), shift(at, 0.0, y - 0.04, -forward * 0.5), UNDER)
	for i in many:
		out.add(top_board(Vector3(step - 0.014, 0.05, (forward + near(0.04, 0.02)) * 1.0)), shift(at, -x + (i + 0.5) * step, y - 0.025 - rng.randf() * 0.006, -forward * 0.5 + 0.01), tones[(i * 7) % 4], 1.0)
	out.add(Painted.bar([Vector3(-x - 0.03, y - 0.13, 0.0), Vector3(x + 0.03, y - 0.13, 0.0)], 0.17, 0.09, Vector3.FORWARD, 0.02), at, dark, 0.8)
	for s: float in [-1.0, 1.0]:
		out.add(Painted.bar([Vector3(s * x, y - 0.13, 0.0), Vector3(s * x, y - 0.13, forward)], 0.17, 0.09, Vector3.RIGHT * s, 0.02), at, dark, 0.8)
	var feet := posts.duplicate()
	for i in posts.size() - 1:
		if absf((float(posts[i]) + float(posts[i + 1])) * 0.5 - gap_at) > gap * 0.4 and float(posts[i + 1]) - float(posts[i]) > 1.6:
			feet.append((float(posts[i]) + float(posts[i + 1])) * 0.5)
	for px: float in feet:
		out.add(stone_shape(absi(int(px * 7.0)) % 6), sized(shift(at, px, -0.05, 0.03), Vector3(0.5, 0.42, 0.3)), STONE)
	out.add(Painted._box(Vector3(w - 0.2, 0.5, 0.02)), shift(at, 0.0, -0.08, -0.12), UNDER)
	for s: float in [-1.0, 1.0]:
		out.add(Painted._box(Vector3(0.02, 0.5, forward - 0.2)), shift(at, s * (x - 0.1), -0.08, -forward * 0.5), UNDER)
	caster.add(Painted._box(Vector3(w, 0.06, forward)), shift(at, 0.0, y - 0.04, -forward * 0.5), wood)
	solid(at, Vector3(w, 0.9, forward + 0.1), Vector3(0.0, y - 0.45, forward * 0.5), "floor")
	if opts.get("steps", true):
		steps(shift(at, gap_at, 0.0), y, gap)
	part("porch")
	# Posts with curved braces, and the beam they carry.
	var row := shift(at, 0.0, 0.0, -line)
	for px: float in posts:
		post_on(row, Vector3(px, y, 0.0), beam_y - y, 0.16, dark)
		out.add(Painted.block(Vector3(0.25, 0.09, 0.25), 0.025), shift(row, px, beam_y - 0.045), dark, 0.6)
		solid_post(shift(row, px, y), 0.1, 1.8, "thing")
		for s: float in [-1.0, 1.0]:
			if absf(px + s * 0.5) < x - 0.1:
				brace(row, Vector3(px + s * 0.06, beam_y - 0.52, 0.0), Vector3(px + s * 0.5, beam_y - 0.03, 0.0), -0.09 * s, 0.095, 0.085, dark)
	beam(row, Vector3(-x - 0.07, beam_y + 0.03, 0.0), Vector3(x + 0.07, beam_y + 0.03, 0.0), 0.17, 0.15, dark, 0.02, out, 1)
	var more := {"each": 0.4, "bell": 0.06, "sag": 0.05, "curl": 0.1, "over": 0.3}
	more.merge(opts.get("roof", {}), true)
	lean_to(side, along, top, w + 0.26, forward + 0.42, drop, roof_colors, more)
	part("porch")
	# The railing: between the posts, and at both ends.
	for i in posts.size() - 1:
		var a: float = posts[i]
		var c: float = posts[i + 1]
		if absf((a + c) * 0.5 - gap_at) < gap * 0.4:
			continue
		railing(row, Vector3(a + 0.07, y, 0.0), Vector3(c - 0.07, y, 0.0), 0.52, rail)
		solid(row, Vector3(c - a, 0.56, 0.1), Vector3((a + c) * 0.5, y + 0.28, 0.0), "thing")
	for k in 2:
		if ends[k]:
			var s := -1.0 if k == 0 else 1.0
			railing(at, Vector3(s * (x - 0.13), y, line + 0.08), Vector3(s * (x - 0.13), y, forward - 0.05), 0.52, rail)
			solid(at, Vector3(0.1, 0.56, forward), Vector3(s * (x - 0.13), y + 0.28, forward * 0.5), "thing")
	for px: float in opts.get("lanterns", []):
		lantern(row * Vector3(px, beam_y - 0.03, 0.0), 1.05)
	return at


## Stairs outside, along a wall, up to a landing in front of a door above. They begin at `from` along the wall and
## go `up` metres, toward +x of the wall (toward -x if `way` is -1). `opts`: "wide", "land" (how long the landing
## is), "wood", "beams", "railing". Gives back where along the wall the middle of the landing is.
func outer_stairs(side: String, from: float, up: float, way := 1.0, opts := {}) -> float:
	part(side)
	var at := on(side)
	var w: float = opts.get("wide", 0.95)
	var land: float = opts.get("land", 1.15)
	var wood: Array = opts.get("wood", TIMBER_PALE)
	var dark: Array = opts.get("beams", TIMBER)
	var rail: Array = opts.get("railing", CORNER)
	var many := maxi(3, roundi(up / 0.19))
	var run := up * 1.12
	var top := from + way * run
	var end := top + way * land
	var z := -0.05 - w * 0.5
	for i in many:
		var t := (i + 0.5) / many
		out.add(Painted.block(Vector3(run / many + 0.05, 0.05, w), 0.014), shift(at, from + way * run * t, up * (i + 1.0) / many - 0.025, -z), Painted.tone(wood, 0.05 * (i % 3) - 0.04), 0.0)
	for k in 2:
		var side_z := -0.08 if k == 0 else -0.05 - w + 0.03
		out.add(Painted.bar([Vector3(from - way * 0.12, -0.12, side_z), Vector3(top, up - 0.12, side_z)], 0.24, 0.06, Vector3.FORWARD, 0.018), at, dark, 0.8)
	# The landing, on two posts with braces.
	var tones := Painted.tones(wood, 0.06)
	var boards := roundi(land / 0.23)
	for i in boards:
		out.add(top_board(Vector3(land / boards - 0.014, 0.05, w + 0.06)), shift(at, top + way * land * (i + 0.5) / boards, up - 0.025, -z), tones[i * 3 % 4], 1.0)
	out.add(Painted._box(Vector3(land - 0.02, 0.02, w - 0.02)), shift(at, (top + end) * 0.5, up - 0.06, -z), UNDER)
	out.add(Painted.bar([Vector3(top, up - 0.13, -w), Vector3(end + way * 0.02, up - 0.13, -w)], 0.16, 0.08, Vector3.FORWARD, 0.018), at, dark, 0.8)
	out.add(Painted.bar([Vector3(end - way * 0.03, up - 0.13, 0.0), Vector3(end - way * 0.03, up - 0.13, -w - 0.03)], 0.16, 0.08, Vector3.RIGHT * way, 0.018), at, dark, 0.8)
	for px: float in [top + way * 0.07, end - way * 0.08]:
		post_on(at, Vector3(px, -0.55, -w + 0.02), up + 0.4, 0.12, dark)
		brace(at * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(px, 0.0, 0.0)), Vector3(0.04, up - 0.75, 0.0), Vector3(w * 0.72, up - 0.16, 0.0), 0.08, 0.08, 0.07, dark)
		solid_post(shift(at, px, 0.0, w - 0.02), 0.08, up, "thing")
	# The railing on the open side, and at the end of the landing.
	var out_z := -w + 0.02
	railing(at, Vector3(from + way * 0.06, 0.12, out_z), Vector3(top, up, out_z), 0.55, rail)
	railing(at, Vector3(top, up, out_z), Vector3(end, up, out_z), 0.55, rail)
	railing(at, Vector3(end - way * 0.02, up, out_z), Vector3(end - way * 0.02, up, -0.08), 0.55, rail)
	for px: float in [from + way * 0.04, top, end - way * 0.02]:
		var foot_y := 0.0 if px == from + way * 0.04 else up
		out.add(Painted.bar([Vector3(px, foot_y - 0.1, out_z), Vector3(px, foot_y + 0.64, out_z)], 0.09, 0.09, Vector3.FORWARD, 0.018), at, rail)
		out.add(Painted.ball(0.06, 8, 5), shift(at, px, foot_y + 0.68, -out_z), rail)
	var tip := atan2(up, run)
	var long := Vector2(up, run).length()
	var ramp := at * Transform3D(Basis(Vector3.BACK, tip * way), Vector3((from + top) * 0.5, up * 0.5 + 0.03, z))
	solid(ramp, Vector3(long + 0.1, 0.16, w), Vector3(0.0, -0.08, 0.0), "floor")
	solid(ramp, Vector3(long, 0.55, 0.06), Vector3(0.0, 0.25, out_z - z), "thing")
	solid(at, Vector3(land, 0.2, w + 0.05), Vector3((top + end) * 0.5, up - 0.1, z), "floor")
	solid(at, Vector3(land, 0.55, 0.06), Vector3((top + end) * 0.5, up + 0.27, out_z), "thing")
	solid(at, Vector3(0.06, 0.55, w), Vector3(end, up + 0.27, z), "thing")
	caster.add(Painted._box(Vector3(land, 0.06, w)), shift(at, (top + end) * 0.5, up - 0.04, -z), wood)
	caster.add(Painted._box(Vector3(long, 0.06, w)), ramp, wood)
	return (top + end) * 0.5


## The triangle between the plate and the roof only, of lying boards, with a cut-out in its middle.
func wall_gable(side: String, colors: Array, cut_out := "") -> void:
	part(side)
	var at := on(side, 0.0, 0.0, -0.12)
	var top := _top(side)
	out.add(flat(cut(side, top, [], true, high - 0.02), 0.0), at, colors, 0.8)
	out.add(flat(cut(side, top, [], true, high - 0.02), 0.02, true), at, Painted.tone(colors, -0.1), 0.8)
	if cut_out != "":
		out.add(Painted.plate(picture(cut_out, 0.24), 0.012, 0.003), shift(at, 0.0, lerpf(high, _highest(top), 0.4)), Painted.tone(colors, -0.45))


## A floor of boards on short posts, in a frame whose origin is in the middle under it.
func deck_on(at: Transform3D, w: float, long: float, y: float, colors: Array) -> void:
	var tones := Painted.tones(colors, 0.07)
	var count := maxi(3, roundi(w / 0.24))
	var step := w / count
	for i in count:
		var board := top_board(Vector3(step - 0.014, 0.05, long + near(0.05, 0.02)))
		out.add(board, shift(at, -w * 0.5 + (i + 0.5) * step, y - 0.025 - rng.randf() * 0.006), tones[(i * 7) % 4], 1.0)
	for s: float in [-1.0, 1.0]:
		out.add(Painted.bar([Vector3(-w * 0.5, y - 0.12, s * (long * 0.5 - 0.05)), Vector3(w * 0.5, y - 0.12, s * (long * 0.5 - 0.05))], 0.14, 0.09, Vector3.FORWARD, 0.018), at, Painted.tone(colors, -0.08), 0.8)
		out.add(Painted.bar([Vector3(s * (w * 0.5 - 0.05), y - 0.12, -long * 0.5), Vector3(s * (w * 0.5 - 0.05), y - 0.12, long * 0.5)], 0.14, 0.09, Vector3.RIGHT, 0.018), at, Painted.tone(colors, -0.08), 0.8)
		for z: float in [-1.0, 1.0]:
			out.add(Painted.drum(0.12, 0.1, y + 0.45, 8, 0.02), at * Transform3D(Basis.IDENTITY, Vector3(s * (w * 0.5 - 0.12), -0.6, z * (long * 0.5 - 0.12))), STONE)
	caster.add(Painted._box(Vector3(w, 0.06, long)), shift(at, 0.0, y - 0.04), colors)
	solid(at, Vector3(w, y + 0.5, long), Vector3(0.0, (y - 0.5) * 0.5, 0.0), "floor")


func post_on(at: Transform3D, foot_at: Vector3, tall: float, thick: float, colors: Array) -> void:
	var shape := Painted.bar([foot_at, foot_at + Vector3(near(0.0, 0.01), tall * 0.5, near(0.0, 0.01)), foot_at + Vector3(0.0, tall, 0.0)], [thick * 1.05, thick * 0.94, thick], thick, Vector3.FORWARD, 0.025)
	both(shape, at, colors, 0.8)
	out.add(Painted.block(Vector3(thick * 1.6, 0.1, thick * 1.6), 0.02), at * Transform3D(Basis.IDENTITY, foot_at + Vector3(0.0, 0.05, 0.0)), colors)


## A railing from `a` to `b`, `tall` metres high, with turned pickets.
func railing(at: Transform3D, a: Vector3, b: Vector3, tall := 0.5, colors := CORNER, to: Painted = out) -> void:
	var way := (b - a).normalized()
	var side_way := way.cross(Vector3.UP)
	for y: float in [tall, 0.1]:
		to.add(Painted.bar([a + Vector3(0, y, 0), b + Vector3(0, y, 0)], 0.075 if y > 0.2 else 0.06, 0.05, Vector3.UP, 0.014), at, colors, 0.6)
	var many := maxi(1, roundi(a.distance_to(b) / 0.2) - 1)
	var picket := Painted.lathe([Vector2(0.02, 0.0), Vector2(0.02, 0.2), Vector2(0.034, 0.42), Vector2(0.02, 0.62), Vector2(0.024, 0.8), Vector2(0.018, 1.0)], 6)
	for i in many:
		var p := a.lerp(b, (i + 1.0) / (many + 1.0))
		to.add(picket, at * Transform3D(Basis.from_scale(Vector3(1.0, tall - 0.11, 1.0)), p + Vector3(0.0, 0.1, 0.0)), colors)
	if side_way == Vector3.ZERO:
		return


## A bay window: three sides of windows that stand out of a wall, with a roof of its own.
func bay(side: String, along: float, up: float, w: float, tall: float, forward: float, colors: Array, roof_colors: Array, opts := {}) -> void:
	part(side)
	var at := on(side, along)
	var slant := forward * 0.9
	var front := w * 0.5 - slant
	var ring := [Vector2(-w * 0.5, 0.0), Vector2(-front, forward), Vector2(front, forward), Vector2(w * 0.5, 0.0)]
	var trim: Array = opts.get("trim", CORNER)
	# Its panes: three faces, each with a window, and a rounded bottom below.
	for i in 3:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[i + 1]
		var mid := (a + b) * 0.5
		var way := (b - a).normalized()
		var x := Vector3(way.x, 0.0, -way.y)
		var face := at * Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(mid.x, 0.0, -mid.y))
		var long := a.distance_to(b)
		out.add(flat([[-long * 0.5, long * 0.5, up - 0.32, up - 0.32, up + tall, up + tall]], 0.0), face, colors, 0.4)
		caster.add(flat([[-long * 0.5, long * 0.5, up - 0.32, up - 0.32, up + tall, up + tall]], 0.0), face, colors)
		var it := {"x": 0.0, "y": up + 0.06, "wide": long - 0.16, "high": tall - 0.14, "arch": 0.0, "low": 0.0}
		pane(face, it, -0.008)
		if i == 1:
			curtains(face, it, opts.get("curtains", Pal.WHITE), -0.013)
			if opts.has("cat"):
				cat_in_window(shift(face, 0.0, 0.0, 0.046), it, tall * 0.5, opts["cat"])
		bars(face, it, 2 if i == 1 else 0, 1, trim, 0.035, -0.03)
		out.add(Painted.bar([Vector3(-long * 0.5, up - 0.02, -0.02), Vector3(long * 0.5, up - 0.02, -0.02)], 0.1, 0.12, Vector3.FORWARD, 0.02), face, trim)
		out.add(Painted.bar([Vector3(-long * 0.5, up + tall - 0.02, -0.02), Vector3(long * 0.5, up + tall - 0.02, -0.02)], 0.12, 0.1, Vector3.FORWARD, 0.02), face, trim)
		for s: float in [-1.0, 1.0]:
			out.add(Painted.bar([Vector3(s * (long * 0.5 - 0.02), up - 0.3, -0.018), Vector3(s * (long * 0.5 - 0.02), up + tall, -0.018)], 0.09, 0.07, Vector3.FORWARD, 0.016), face, trim)
		# A panel under it.
		out.add(Painted.block(Vector3(long - 0.24, 0.17, 0.03), 0.01), shift(face, 0.0, up - 0.17, 0.01), Painted.tone(colors, 0.06))
	# The bottom draws in to the wall.
	var upper := []
	var lower := []
	var hidden := []
	for p: Vector2 in ring:
		upper.append(Vector3(p.x, up - 0.31, -p.y))
		lower.append(Vector3(p.x * 0.72, up - 0.56, -p.y * 0.45))
		hidden.append(Vector3(p.x * 0.5, up - 0.72, 0.02))
	out.add(Painted.sheet([upper, lower, hidden]), at, Painted.tone(colors, -0.08))
	# Its roof: a half hat.
	var top: float = opts.get("top", 0.5)
	var reach := 0.16
	for i in 3:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[i + 1]
		var grow := Vector2(1.0 + reach * 2.0 / w, 1.0 + reach / forward)
		var it := slope(Vector3(0.0, up + tall + top, 0.02) + Vector3(a.x * 0.12, 0, 0), Vector3(0.0, up + tall + top, 0.02) + Vector3(b.x * 0.12, 0, 0),
				Vector3(a.x * grow.x, up + tall - 0.04, -a.y * grow.y), Vector3(b.x * grow.x, up + tall - 0.04, -b.y * grow.y), 0.06, 0.0, 0.03)
		cover(at, it, Vector2(forward + reach, top).length(), roof_colors, {"each": 0.24, "rows": 3, "rafters": false})
	solid(at, Vector3(w * 0.8, tall + 0.9, forward), Vector3(0.0, up + tall * 0.5 - 0.3, -forward * 0.5))


## Stones round the top of a door or an arch.
func stone_arch(at: Transform3D, it: Dictionary, wide_it := 0.24, colors := STONE, thick := 0.14) -> void:
	var w: float = float(it["wide"]) * 0.5
	var spring: float = float(it["y"]) + float(it["high"]) - w * float(it["arch"])
	var y: float = it["y"]
	var i := 0
	while y < spring - 0.05:
		var tall := minf(near(0.26, 0.04), spring - y)
		for s: float in [-1.0, 1.0]:
			var long := wide_it * (1.25 if (i + (0 if s < 0.0 else 1)) % 2 else 0.95)
			out.add(Painted.block(Vector3(long, tall - 0.015, thick), 0.03), shift(at, float(it["x"]) + s * (w + long * 0.5), y + tall * 0.5, 0.0, Vector3(0, 0, near(0.0, 1.5))), pick([colors, STONE_WARM, colors]))
		y += tall
		i += 1
	var many := maxi(5, roundi(PI * (w + wide_it * 0.5) / 0.27)) | 1
	for k in many:
		var a := PI * (k + 0.5) / many
		var out_by := w + wide_it * 0.5 + (0.03 if k == many / 2 else 0.0)
		out.add(Painted.block(Vector3(PI * out_by / many - 0.02, wide_it * (1.25 if k == many / 2 else 1.0), thick), 0.03),
				shift(at, float(it["x"]) + cos(a) * out_by, spring + sin(a) * out_by * float(it["arch"]), 0.0, Vector3(0, 0, rad_to_deg(a) - 90.0)), pick([colors, STONE_WARM, STONE_DARK, colors]))


## A crooked iron pipe with a little hat, out of a stove below.
func stove_pipe(at: Vector3, tall := 1.3, bend := Vector3(0.18, 0.0, 0.0), colors := IRON) -> void:
	var top := at + Vector3(0.0, tall, 0.0) + bend
	out.add(Painted.tube([at, at + Vector3(0.0, tall * 0.4, 0.0), at + Vector3(0.0, tall * 0.55, 0.0) + bend * 0.5, top - Vector3(0.0, tall * 0.25, 0.0), top], 0.085, 9, 2), Transform3D.IDENTITY, colors)
	out.put(Painted.lathe([Vector2(0.085, 0.0), Vector2(0.11, 0.0), Vector2(0.11, 0.05), Vector2(0.085, 0.05)], 9), top - Vector3(0.0, 0.06, 0.0), GILT)
	out.put(Painted.lathe([Vector2(0.0, 0.15), Vector2(0.17, 0.11), Vector2(0.18, 0.13), Vector2(0.09, 0.2), Vector2(0.0, 0.27)], 9), top, colors, Vector3(8.0, 0.0, 6.0))
	extra(smoke(top + Vector3(0.0, 0.2, 0.0), 0.8))


# ------------------------------------------------------------ doors and windows in their holes

## A window in a hole: frame, bars, warm light behind it, and what else one likes: `shutter` colours
## and their cut-out, a flower box. `through`: one sees in.
func window(it: Dictionary, shutter: Array = [], trim := CORNER, opts := {}) -> void:
	part(it["side"])
	var at := on(it["side"])
	casing(at, it, opts.get("frame", 0.11), 0.07, trim)
	bars(at, it, opts.get("down", 1), opts.get("across", 1), trim, 0.035, 0.01)
	if not opts.get("through", false):
		pane(at, it, 0.05)
		if opts.has("curtains"):
			curtains(at, it, opts["curtains"])
		if opts.has("cat"):
			cat_in_window(at, it, float(it["high"]) * 0.58, opts["cat"])
	if shutter.size() > 0:
		shutters(shift(at, 0.0, 0.0, rough.get(it["side"], 0.0)), it, shutter, opts.get("cut", "heart"))
	if opts.has("flowers"):
		flower_box(shift(at, it["x"], float(it["y"]) - 0.04), float(it["wide"]) + 0.2, opts.get("box", TIMBER_PALE), opts["flowers"])


## A shut door in its hole. `opts`: "open" (degrees it stands open; then there is warm light behind it), "double" (two
## leaves), "half" (a stable door: its lower half shut, with a shelf on it, and the upper one open), "cut" (what is
## cut into it, see door_leaf()), "frame" (how broad the boards round it are).
func door(it: Dictionary, colors: Array, trim := CORNER, opts := {}) -> void:
	part(it["side"])
	var at := on(it["side"])
	casing(at, it, opts.get("frame", 0.13), 0.08, trim, false)
	var open: float = opts.get("open", 105.0 if opts.get("half", false) else 0.0)
	if open > 0.0:
		pane(at, it, 0.12, LIGHT_LOW)
	var w: float = it["wide"]
	if opts.get("half", false):
		var h: float = it["high"]
		var hinge: float = float(it["x"]) - w * 0.5
		door_leaf(shift(at, hinge, it["y"]), w, h * 0.5, colors, 0.0, 0.0, "")
		door_leaf(shift(at, hinge, float(it["y"]) + h * 0.52, 0.03, Vector3(0.0, -open, 0.0)), w, h * 0.48, colors, it["arch"], 0.0, opts.get("cut", ""))
		out.add(Painted.block(Vector3(w + 0.06, 0.05, 0.2), 0.016), shift(at, it["x"], float(it["y"]) + h * 0.5 + 0.02, 0.05), trim, 0.6)
	elif opts.get("double", false):
		for s: float in [-1.0, 1.0]:
			door_leaf(shift(at, float(it["x"]) - s * w * 0.5, it["y"], 0.0, Vector3(0.0, -s * open, 0.0)), s * w * 0.5, it["high"], colors, it["arch"], w, opts.get("cut", ""), IRON)
	else:
		door_leaf(shift(at, float(it["x"]) - w * 0.5, it["y"], 0.0, Vector3(0.0, -open, 0.0)), w, it["high"], colors, it["arch"], 0.0, opts.get("cut", "round"), IRON)
	# A doorstep.
	out.add(Painted.block(Vector3(w + 0.2, 0.07, 0.2), 0.02), shift(at, it["x"], float(it["y"]) - 0.02, 0.04), STONE_WARM)


# ------------------------------------------------------------ finished

## The whole house as one node: what is seen, its shadow, what is solid, smoke and other things that move.
func finish() -> Node3D:
	var node := Node3D.new()
	var coat := ShaderMaterial.new()
	coat.shader = Painted.SHADER
	coat.set_shader_parameter(&"crook", crook)
	coat.set_shader_parameter(&"damp", damp)
	for it: Array in [["Outside", out], ["Inside", inner]]:
		for shown in (it[1] as Painted).shown_all():
			shown.name = it[0]
			shown.material_override = coat
			node.add_child(shown, true)
	if not cloth.is_empty():
		var shown := cloth.shown(false, 0.03)
		shown.name = "Cloth"
		var m := ShaderMaterial.new()
		m.shader = Painted.SHADER
		m.set_shader_parameter(&"crook", crook)
		m.set_shader_parameter(&"wind", 0.03)
		shown.material_override = m
		node.add_child(shown)
	if not caster.is_empty():
		var shadow := caster.shown(true)
		shadow.name = "Shadow"
		shadow.material_override = coat
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		node.add_child(shadow)
	for it in extras:
		it.position = crooked(it.position)
		node.add_child(it)
	node.add_child(body())
	return node


## Where a point of the straight house is in the crooked one.
func crooked(at: Vector3) -> Vector3:
	var up := maxf(at.y, 0.0)
	var a := crook.w * up
	var flat_at := Vector2(cos(a) * at.x - sin(a) * at.z, sin(a) * at.x + cos(a) * at.z) * (1.0 + crook.x * up) + Vector2(crook.y, crook.z) * up
	return Vector3(flat_at.x, at.y, flat_at.y)


## What is solid, as one body: everything, or only "wall", "floor" or "thing".
func body(only := "") -> StaticBody3D:
	var it := StaticBody3D.new()
	it.name = "Solid" + only.capitalize()
	it.collision_layer = 1
	it.collision_mask = 0
	for s: Array in solids:
		if only != "" and s[2] != only:
			continue
		var shape := CollisionShape3D.new()
		if s[0] is Vector2:
			var round_shape := CylinderShape3D.new()
			round_shape.radius = s[0].x
			round_shape.height = s[0].y
			shape.shape = round_shape
		elif s[0] is PackedVector3Array:
			var hull := ConvexPolygonShape3D.new()
			hull.points = s[0]
			shape.shape = hull
		else:
			var box := BoxShape3D.new()
			box.size = s[0]
			shape.shape = box
		shape.transform = s[1]
		it.add_child(shape)
	return it


# ------------------------------------------------------------ cottages

## A small cat cottage, about 4 by 3.5 metres, its door toward -Z. `kind`: one of COTTAGES, or "" for any.
## `colors` may give "walls", "roof", "shutters", "door".
static func cottage(from: RandomNumberGenerator, colors := {}, kind := "") -> Node3D:
	if kind == "":
		kind = COTTAGES[from.randi() % COTTAGES.size()]
	var b: RefCounted = load("res://scripts/building.gd").new(from.randi())
	b.call("_cottage_" + kind, colors)
	var node: Node3D = b.finish()
	node.name = "Cottage"
	node.add_to_group("keep_clear")
	node.set_meta("radius", 3.4)
	return node


## Red boards with white corners, a steep roof with the ears of a cat, a window in the gable.
func _cottage_gable(colors: Dictionary) -> void:
	room(3.6, 3.3, 0.28, 1.95)
	var way := hole("front", 0.62, 0.28, 0.86, 1.52, 1.0)
	var big := hole("front", -0.78, 0.98, 0.72, 0.74)
	var attic := hole("front", 0.0, 2.55, 0.5, 0.56, 1.0, 1.0)
	var a := hole("left", 0.1, 0.98, 0.72, 0.74)
	var c := hole("right", -0.1, 0.98, 0.72, 0.74)
	var d := hole("back", 0.0, 0.98, 0.72, 0.74)
	gable_roof(4.35, colors.get("roof", [Color("8d6b52"), Color("5f4639")]), {"bell": 0.2, "sag": 0.13, "curl": 0.16})
	foot()
	walls("boards", colors.get("walls", OCHRE))
	var shutter: Array = colors.get("shutters", Pal.LEAF)
	window(big, shutter, CORNER, {"flowers": [0, 1, 0], "curtains": Pal.WHITE, "cat": 0.1})
	window(attic)
	window(a, shutter, CORNER, {"flowers": [1, 3], "curtains": Pal.WHITE})
	window(c, shutter)
	window(d, [])
	door(way, colors.get("door", Pal.LEAF), CORNER, {"cut": "flap"})
	part("front")
	lamp(on("front", 0.02, 1.62), 0.2, 0.75)
	steps(on("front", 0.62, 0.0, 0.1), 0.26, 1.15)
	chimney(place(-0.75, 2.4, 0.75), 2.1, 0.62)
	for side: String in ["front", "back", "left", "right"]:
		solid(on(side), Vector3(half(side) * 2.0, 2.4, 0.2), Vector3(0.0, 1.3, 0.1))


## A round white hut under a bent hat of a roof.
func _cottage_round(colors: Dictionary) -> void:
	room(3.4, 3.4, 0.3, 2.0)
	var r := 1.66
	var trim := CORNER
	round_wall(r, colors.get("walls", PLASTER))
	part("front")
	var at := on_round(0.0, 0.0, r + 0.02)
	var way := {"x": 0.0, "y": 0.3, "wide": 0.88, "high": 1.5, "arch": 1.0, "low": 0.0}
	stone_arch(shift(at, 0.0, 0.0, -0.02), way, 0.2, STONE, 0.24)
	out.add(flat([[-0.45, 0.45, 0.3, 0.3, 1.5, 1.5]], 0.0), shift(at, 0.0, 0.0, 0.03), Pal.DARK)
	door_leaf(shift(at, -0.44, 0.3, 0.055), 0.88, 1.5, colors.get("door", Pal.RED), 1.0, 0.0, "round")
	out.add(Painted.block(Vector3(1.1, 0.08, 0.3), 0.025), shift(at, 0.0, 0.28, 0.06), STONE_WARM)
	steps(shift(at, 0.0, 0.0, 0.16), 0.26, 1.1)
	round_window(-58.0, 0.98, 0.62, 0.7, r, 1.0, 1.0, {"curtains": Pal.WHITE, "trim": trim, "flowers": [2, 1, 4]})
	round_window(58.0, 0.98, 0.62, 0.7, r, 1.0, 1.0, {"cat": -0.06, "trim": trim, "flowers": [2, 1, 4]})
	round_window(150.0, 1.0, 0.56, 0.62, r, 1.0, 1.0, {"trim": trim})
	round_window(-150.0, 1.0, 0.56, 0.62, r, 1.0, 1.0, {"trim": trim})
	lamp(on_round(27.0, 1.62, r + 0.02), 0.22, 0.75)
	part("roof")
	var roof: Array = colors.get("roof", [Color("4c8f8a"), Color("2f6a70")])
	var it := round_roof(frame, 2.35, 1.72, 5.0, roof, Vector2(0.85, 0.2), {"each": 0.33, "tile": "point"})
	for s: float in [-1.0, 1.0]:
		# The ears stand on the hat, to the left and right of the door.
		var u := 0.5 + s * 0.13
		var foot_at: Vector3 = it.call(u, 0.42)
		var up_it: Vector3 = it.call(u, 0.3)
		var out_way := Vector3(foot_at.x, 0.0, foot_at.z).normalized()
		var x := Vector3(-out_way.z, 0.0, out_way.x)
		var z := -Vector3(0.0, 0.0, -1.0).slerp(out_way, 0.35).normalized()
		x = Vector3.UP.cross(z).normalized()
		ear(frame * Transform3D(Basis(x, Vector3.UP, z).rotated(z, -0.28 * s), foot_at.lerp(up_it, 0.4) - Vector3(0.0, 0.12, 0.0)), 1.0, roof, 0.1 * s)
	out.put(Painted.ball(0.13, 9, 6), frame * ((it.call(0.0, 0.0) as Vector3) + Vector3(0.0, 0.04, 0.0)), GILT)
	stove_pipe(frame * Vector3(-0.95, 2.6, 0.75), 1.5, Vector3(-0.2, 0.0, 0.05))
	solid_post(frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.8, 0.0)), 1.95, 0.9)
	solid_post(frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.6, 0.0)), 1.1, 1.3)


## A narrow house of stone with a wider room of beams and plaster on top of it.
func _cottage_tall(colors: Dictionary) -> void:
	room(2.7, 2.7, 0.3, 1.95)
	var way := hole("front", 0.5, 0.3, 0.86, 1.46, 0.35)
	var small := hole("front", -0.72, 1.0, 0.48, 0.56)
	var a := hole("left", 0.0, 1.0, 0.56, 0.6)
	foot()
	walls("stone", STONE)
	door(way, colors.get("door", Pal.DENIM), TIMBER, {"cut": "heart"})
	window(small, [], TIMBER)
	window(a, [], TIMBER, {"flowers": [3, 1]})
	part("front")
	steps(on("front", 0.5, 0.0, 0.1), 0.26, 1.1)
	for side: String in ["front", "back", "left", "right"]:
		solid(on(side), Vector3(half(side) * 2.0, 2.4, 0.2), Vector3(0.0, 1.3, 0.1))
	# The ends of the beams that carry the upper room.
	for side: String in ["front", "back", "left", "right"]:
		part(side)
		var x := half(side)
		for i in 5:
			out.add(Painted.block(Vector3(0.13, 0.14, 0.34), 0.025), shift(on(side), lerpf(-x + 0.12, x - 0.12, i / 4.0), 1.92, 0.1), TIMBER)
	beside(func() -> void:
		room(3.15, 3.15, 1.99, 3.45)
		var w1 := hole("front", -0.68, 2.45, 0.6, 0.66)
		var w2 := hole("front", 0.68, 2.45, 0.6, 0.66)
		var up := hole("front", 0.0, 3.85, 0.46, 0.5, 1.0, 1.0)
		var w3 := hole("left", 0.0, 2.45, 0.6, 0.66)
		var w4 := hole("right", 0.0, 2.45, 0.6, 0.66)
		gable_roof(5.75, colors.get("roof", [Color("b5563f"), Color("7f3a35")]), {"bell": 0.2, "sag": 0.1, "curl": 0.18, "over": 0.38})
		walls("timber", colors.get("walls", PLASTER_WARM))
		var shutter: Array = colors.get("shutters", Pal.DENIM)
		window(w1, [], CORNER, {"curtains": Pal.WHITE, "flowers": [0, 1, 0]})
		window(w2, [], CORNER, {"cat": 0.0, "flowers": [0, 1, 0]})
		window(up)
		window(w3, shutter, CORNER, {"cut": "moon"})
		window(w4, shutter, CORNER, {"cut": "moon"})
		chimney(place(0.8, 3.7, 0.7), 1.95, 0.56)
		solid(frame, Vector3(3.15, 1.5, 3.15), Vector3(0.0, 2.75, 0.0)))
	part("front")
	lamp(on("front", -0.17, 1.5), 0.2, 0.72)
	part("left")
	firewood(on("left", 0.3, 0.0, 0.36), 1.0, 0.7)


## A cabin of logs with a roof of turf and a porch.
func _cottage_log(colors: Dictionary) -> void:
	room(3.9, 3.0, 0.3, 1.95)
	var way := hole("front", 0.55, 0.3, 0.88, 1.5)
	var big := hole("front", -0.95, 0.95, 0.76, 0.7)
	var a := hole("left", 0.0, 0.95, 0.66, 0.66)
	var c := hole("right", 0.0, 0.95, 0.66, 0.66)
	gable_roof(3.75, colors.get("roof", TURF), {"along": "x", "cover": "turf", "bell": 0.1, "sag": 0.13, "curl": 0.1, "over": 0.45, "ends": 0.42, "ears": "", "verge": TIMBER_PALE, "ridge": TURF})
	foot()
	walls("logs", colors.get("walls", LOG))
	var shutter: Array = colors.get("shutters", Pal.YELLOW)
	door(way, colors.get("door", Pal.YELLOW), TIMBER_PALE, {"cut": "paw"})
	window(big, shutter, TIMBER_PALE, {"curtains": [Color("e8776f"), Color("b9525a")], "cat": -0.08, "flowers": [1, 3, 1]})
	window(a, shutter, TIMBER_PALE)
	window(c, shutter, TIMBER_PALE)
	porch("front", 0.55, 1.7, 1.05, 2.75, colors.get("porch", [Color("8d6b52"), Color("5f4639")]), {"verge": TIMBER_PALE})
	part("front")
	lantern(on("front", 0.55, 1.78, 0.6).origin, 0.8)
	part("back")
	chimney(place(-1.35, 1.9, 0.35), 2.2, 0.6)
	part("right")
	firewood(on("right", 0.35, 0.0, 0.34), 1.3, 0.8)
	for side: String in ["front", "back", "left", "right"]:
		solid(on(side), Vector3(half(side) * 2.0, 2.4, 0.2), Vector3(0.0, 1.3, 0.1))


## A plastered cottage with a bay window and a roof with four slopes.
func _cottage_bay(colors: Dictionary) -> void:
	room(4.0, 3.2, 0.3, 2.0)
	var way := hole("front", 0.98, 0.3, 0.86, 1.52, 1.0)
	var a := hole("left", 0.0, 0.98, 0.66, 0.74)
	var c := hole("right", 0.0, 0.98, 0.66, 0.74)
	var d := hole("back", 0.6, 0.98, 0.66, 0.74)
	var roof: Array = colors.get("roof", Pal.PLUM)
	hip_roof(4.0, roof, 1.1, {"bell": 0.26, "curl": 0.2, "sag": 0.08})
	foot()
	walls("plaster", colors.get("walls", PLASTER_MINT))
	var shutter: Array = colors.get("shutters", Pal.ROSE)
	door(way, colors.get("door", Pal.ROSE), CORNER, {"cut": "heart"})
	window(a, shutter, CORNER, {"flowers": [2, 1]})
	window(c, shutter, CORNER, {"flowers": [2, 1]})
	window(d, shutter)
	bay("front", -0.72, 0.95, 1.62, 0.86, 0.46, colors.get("walls", PLASTER_MINT), roof, {"cat": 0.12, "curtains": Pal.PINK})
	dormer("front", 0.0, 2.36, -0.36, 1.0, 0.52, colors.get("walls", PLASTER_MINT), roof, {"ears": "cat", "arch": 1.0, "ear_size": 0.6})
	part("front")
	lamp(on("front", 0.36, 1.62), 0.22, 0.75)
	steps(on("front", 0.98, 0.0, 0.1), 0.26, 1.15)
	chimney(place(1.0, 2.6, 0.75), 1.75, 0.58, true, [Color("cf8a68"), Color("a4644c")])
	creeper(on("front"), [Vector2(1.72, 0.3), Vector2(1.66, 1.0), Vector2(1.74, 1.6), Vector2(1.56, 1.84)], 0.13, 20, 2)
	for side: String in ["front", "back", "left", "right"]:
		solid(on(side), Vector3(half(side) * 2.0, 2.4, 0.2), Vector3(0.0, 1.3, 0.1))


# ------------------------------------------------------------ for looking at them (studio.gd)

## Cottages (or other parts) by their names.
static func sample(a := "gable", b := "", c := "", d := "", e := "") -> Dictionary:
	var made := {}
	for word: String in [a, b, c, d, e]:
		if word in COTTAGES:
			var dice := RandomNumberGenerator.new()
			dice.seed = 5
			made[word] = cottage(dice, {}, word)
	return made
