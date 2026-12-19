extends Node3D
## Everything that has been built on the cube planet, and the trees that were
## there from the beginning. Each side of the cube is a grid of SIDE x SIDE
## cells, with several floors on top of each other. A piece sits
##   "f"  on the floor of a cell
##   "x"  on the edge between a cell and the one to the west of it (a wall)
##   "z"  on the edge between a cell and the one to the north of it
##   "t"  in the middle of a cell (a bed, stairs, a tree)
##   "r"  on top of a cell (the roof)
##   "c"  on the roof (a chimney)
## There is room for one piece in each place. The roof finds its own shape: it
## rises from its edges toward the middle, however many cells it covers.
##
## build_mode.gd puts pieces here and takes them away; cube_quest.gd asks
## best_house() how far the house has come. All of it is saved in
## Game.extra["blocks"].

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")

## A cell is this wide and this high, in metres.
const CELL := 2.5
const SIDE := 16
const HALF := CELL * SIDE * 0.5
## How many floors can be built.
const TOP := 6
## More pieces than this cannot be built (the game would begin to stutter).
const MOST := 900
## The camera sees through these (see player.gd and greenhouse.gd).
const LAYER := 4

## The six sides: which way is up there, and which way is east.
const FACES := [
	[Vector3.UP, Vector3.RIGHT], [Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.RIGHT],
	[Vector3.FORWARD, Vector3.RIGHT], [Vector3.RIGHT, Vector3.FORWARD], [Vector3.LEFT, Vector3.BACK],
]

const PAINTS := [Pal.CREAM, Pal.RED, Pal.YELLOW, Pal.GRASS, Pal.DENIM, Pal.ROSE, Pal.PLUM, Pal.WHITE, Pal.WOOD]
const LEAVES := [Pal.GRASS, [Color("f5a9c4"), Color("d97b9f")], [Color("f0a045"), Color("c9702c")], [Color("eef5fb"), Color("b9cde2")], Pal.LEAF, [Color("b99be0"), Color("8a69b8")]]
const STONE := [Color("d9d4c2"), Color("a9a28c")]

## Every kind of piece: its name, its place (see above; "e" is either edge), and
## the colours it comes in.
const PIECES := {
	"floor": {"name": "Lattia", "slot": "f", "paints": [8, 0, 1, 2, 3, 4, 5, 6, 7]},
	"wall": {"name": "Seinä", "slot": "e", "paints": [0, 1, 2, 3, 4, 5, 6, 7, 8]},
	"window": {"name": "Ikkuna", "slot": "e", "paints": [0, 1, 2, 3, 4, 5, 6, 7, 8]},
	"door": {"name": "Ovi", "slot": "e", "paints": [0, 1, 2, 3, 4, 5, 6, 7, 8]},
	"roof": {"name": "Katto", "slot": "r", "paints": [1, 4, 3, 2, 6, 5, 8, 0, 7]},
	"stairs": {"name": "Portaat", "slot": "t", "paints": [8, 0, 1, 2, 3, 4, 5, 6, 7]},
	"fence": {"name": "Aita", "slot": "e", "paints": [7, 8, 1, 2, 3, 4, 5, 6, 0]},
	"chimney": {"name": "Savupiippu", "slot": "c", "paints": [1, 0, 4, 5, 8]},
	"cube": {"name": "Kuutio", "slot": "t", "paints": [2, 1, 4, 3, 5, 6, 7, 0, 8]},
	"bed": {"name": "Sänky", "slot": "t", "paints": [1, 4, 5, 2, 3, 6]},
	"table": {"name": "Pöytä", "slot": "t", "paints": [8, 7, 1, 4, 5]},
	"lamp": {"name": "Lamppu", "slot": "t", "paints": [2, 1, 5, 4, 3]},
	"sofa": {"name": "Sohva", "slot": "t", "paints": [4, 1, 5, 3, 6, 2]},
	"shelf": {"name": "Kirjahylly", "slot": "t", "paints": [8, 7, 1, 4]},
	"flower": {"name": "Kukkaruukku", "slot": "t", "paints": [1, 2, 5, 6, 7]},
	"tree": {"name": "Puu", "slot": "t", "paints": [0, 1, 2, 3, 4, 5], "leaves": true},
	"bush": {"name": "Pensas", "slot": "t", "paints": [0, 1, 2, 3, 4, 5], "leaves": true},
	"cactus": {"name": "Kaktus", "slot": "t", "paints": [3, 4]},
	"crystal": {"name": "Kristalli", "slot": "t", "paints": [6, 4, 5, 2]},
	"snowman": {"name": "Lumiukko", "slot": "t", "paints": [1, 4, 3, 6]},
	"trampoline": {"name": "Trampoliini", "slot": "t", "paints": [1, 4, 5, 2]},
	"balloons": {"name": "Ilmapallot", "slot": "t", "paints": [1, 2, 4, 5]},
	"flag": {"name": "Lippu", "slot": "t", "paints": [1, 4, 5, 2, 3]},
}

## Set by cube_planet.gd before this is added to it.
var world

## key() -> {kind, f, l, i, j, slot, turn, color, wild, node}
var pieces := {}
## Grows every time something is built or taken away.
var version := 0

var _sides: Array[Node3D] = []
var _doors := {}  # the pieces that are doors
var _cleared := {}  # the wild trees she has taken away
var _closed: Array = []  # [side, Rect2 in metres] where nothing may be built
var _molds := {}
var _hidden := {}  # the pieces that are see-through just now
var _look_again := 0.0
var _unsaved := -1.0
var _plan := []  # the last roof_plan(), and what it was for
var _planned := []
var _loading := false


func _ready() -> void:
	for f in FACES.size():
		var side := Node3D.new()
		side.name = "Side%d" % f
		side.transform = frame(f)
		add_child(side)
		_sides.append(side)


# ------------------------------------------------------------ places

## Where side `f` is: its middle, with east as X, up as Y and south as Z.
func frame(f: int) -> Transform3D:
	var up: Vector3 = FACES[f][0]
	var east: Vector3 = FACES[f][1]
	return Transform3D(Basis(east, up, east.cross(up)), up * world.planet.ground_radius)


## The side that `point` is above, or -1 over a rounded edge.
func side_at(point: Vector3) -> int:
	var up: Vector3 = world.planet.up_at(point)
	for f in FACES.size():
		if up.dot(FACES[f][0]) > 0.995:
			return f
	return -1


static func key(f: int, l: int, i: int, j: int, slot: String) -> String:
	return "%d %d %d %d %s" % [f, l, i, j, slot]


static func in_grid(l: int, i: int, j: int, slot: String) -> bool:
	return l >= 0 and l < TOP + 1 and i >= 0 and j >= 0 and i < SIDE + (1 if slot == "x" else 0) and j < SIDE + (1 if slot == "z" else 0)


## The middle of a place on its side, on the floor.
static func spot(l: int, i: int, j: int, slot: String) -> Vector3:
	return Vector3((i + (0.0 if slot == "x" else 0.5)) * CELL - HALF, l * CELL, (j + (0.0 if slot == "z" else 0.5)) * CELL - HALF)


func piece(f: int, l: int, i: int, j: int, slot: String) -> Dictionary:
	return pieces.get(key(f, l, i, j, slot), {})


## Nothing may be built within `size` metres of `at` (metres east and south of the middle) on side `f`.
func close_off(f: int, at: Vector2, size: float) -> void:
	_closed.append([f, Rect2(at - Vector2.ONE * size, Vector2.ONE * size * 2.0)])


## (`at` is the middle of the piece. A wall may stand on the border: it is
## closed only if the cells on both sides of it are.)
func is_closed(f: int, at: Vector3, slot: String) -> bool:
	if slot == "x" or slot == "z":
		var half := (Vector3.RIGHT if slot == "x" else Vector3.BACK) * CELL * 0.5
		return is_closed(f, at - half, "f") and is_closed(f, at + half, "f")
	var size := Vector2.ONE * (CELL - 0.1)
	var ground := Rect2(Vector2(at.x, at.z) - size * 0.5, size)
	for entry in _closed:
		if entry[0] == f and ground.intersects(entry[1]):
			return true
	return false


## True where an animal would walk into something.
func is_taken(dir: Vector3) -> bool:
	var ground: Vector3 = world.planet.ground_point(dir)
	var f := side_at(ground)
	if f < 0:
		return true
	var at := frame(f).affine_inverse() * ground
	var i := floori((at.x + HALF) / CELL)
	var j := floori((at.z + HALF) / CELL)
	if pieces.has(key(f, 0, i, j, "t")) or pieces.has(key(f, 0, i, j, "f")):
		return true
	for edge in [[i, j, "x"], [i + 1, j, "x"], [i, j, "z"], [i, j + 1, "z"]]:
		if pieces.has(key(f, 0, edge[0], edge[1], edge[2])):
			return true
	return false


func built() -> int:
	var count := 0
	for id in pieces:
		if not pieces[id]["wild"]:
			count += 1
	return count


# ------------------------------------------------------------ putting and taking

## Puts a piece in its place, instead of what was there.
func put(kind: String, f: int, l: int, i: int, j: int, slot: String, turn := 0, color := 0, wild := false) -> void:
	var id := key(f, l, i, j, slot)
	if pieces.has(id):
		_remove(id)
	if kind == "stairs":
		_remove(key(f, l + 1, i, j, "f"))  # (or she would bump her head)
	if slot == "f":
		if piece(f, l, i, j, "t").get("wild", false):
			_remove(key(f, l, i, j, "t"))  # a tree makes room for a house
		if l == 0:
			world.trample(f, i, j, true)
		else:
			_remove(key(f, l, i, j, "r"))  # what was the roof is now a floor
	elif slot == "t" and l == 0:
		world.trample(f, i, j, true)
	var entry := {"kind": kind, "f": f, "l": l, "i": i, "j": j, "slot": slot, "turn": turn, "color": color, "wild": wild, "node": null}
	pieces[id] = entry
	if kind == "stairs" or (slot == "f" and l > 0):
		# The way up must be open: no roof over stairs that lead to a floor.
		var above := l + 1 if kind == "stairs" else l
		for c: Vector2i in [Vector2i(i, j), Vector2i(i - 1, j), Vector2i(i + 1, j), Vector2i(i, j - 1), Vector2i(i, j + 1)]:
			if _opens_upstairs(f, above, c):
				_remove(key(f, above, c.x, c.y, "r"))
	if slot == "r":
		_shape_roofs(f, l)
	else:
		_make(entry)
	version += 1
	if not _loading:
		_pop(pieces[id]["node"])
		_changed()


func take(id: String) -> void:
	if not pieces.has(id):
		return
	if pieces[id]["wild"]:
		_cleared[id] = true
	_remove(id)
	version += 1
	_changed()


func _remove(id: String) -> void:
	if not pieces.has(id):
		return
	var entry: Dictionary = pieces[id]
	pieces.erase(id)
	_hidden.erase(id)
	_doors.erase(id)
	if entry["wild"]:
		_cleared[id] = true
	if entry["l"] == 0 and entry["slot"] in ["f", "t"] and not pieces.has(key(entry["f"], 0, entry["i"], entry["j"], "t" if entry["slot"] == "f" else "f")):
		world.trample(entry["f"], entry["i"], entry["j"], false)
	if is_instance_valid(entry["node"]):
		entry["node"].queue_free()
	if entry["slot"] == "r":
		_shape_roofs(entry["f"], entry["l"])


## Where a piece goes, on its side of the cube.
func where(f: int, l: int, i: int, j: int, slot: String, turn: int) -> Transform3D:
	var at := spot(l, i, j, slot)
	if slot == "c":
		at.y += roof_height(f, l, i * 2 + 1, j * 2 + 1) - 0.5
	var angle := turn * PI * 0.5
	if slot == "x":
		angle = PI * 0.5 if turn == 0 else -PI * 0.5
	elif slot == "z":
		angle = 0.0 if turn == 0 else PI
	return Transform3D(Basis(Vector3.UP, angle), at)


func _make(entry: Dictionary) -> void:
	var node := copy_of(entry["kind"], entry["color"])
	node.transform = where(entry["f"], entry["l"], entry["i"], entry["j"], entry["slot"], entry["turn"])
	_sides[entry["f"]].add_child(node)
	entry["node"] = node
	if entry["kind"] == "door":
		_doors[key(entry["f"], entry["l"], entry["i"], entry["j"], entry["slot"])] = node.get_node("Leaf")


## A new piece jumps into its place, `wait` seconds from now.
func _pop(node: Node3D, wait := 0.0) -> void:
	if not is_instance_valid(node):
		return
	node.scale = Vector3(0.7, 0.25, 0.7)
	var t := node.create_tween()
	t.tween_property(node, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)


## Puts a whole roof up at once: see roof_plan().
func put_roof(f: int, plan: Array, color: int) -> void:
	var levels := {}
	for c in plan:
		for l in range(1, TOP + 1):
			if l != c[0]:
				_remove(key(f, l, c[1], c[2], "r"))  # (an old one at another height)
		var id := key(f, c[0], c[1], c[2], "r")
		if pieces.has(id):
			pieces[id]["color"] = color
		else:
			pieces[id] = {"kind": "roof", "f": f, "l": c[0], "i": c[1], "j": c[2], "slot": "r", "turn": 0, "color": color, "wild": false, "node": null}
		levels[c[0]] = true
	for l in levels:
		_shape_roofs(f, l)
	for k in plan.size():
		_pop(pieces[key(f, plan[k][0], plan[k][1], plan[k][2], "r")]["node"], minf(k * 0.05, 1.2))
	version += 1
	_changed()


func _changed() -> void:
	# (In the saved game at once, as she may stop playing at any moment; written
	# to the disk a little later, as she often puts down many pieces in a row.)
	keep()
	_unsaved = 1.5
	Game.changed.emit()


# ------------------------------------------------------------ saving

## Keeps what she has built in the saved game.
func keep() -> void:
	var list := []
	for id in pieces:
		var p: Dictionary = pieces[id]
		if not p["wild"]:
			list.append([p["kind"], p["f"], p["l"], p["i"], p["j"], p["slot"], p["turn"], p["color"]])
	Game.extra["blocks"] = list
	Game.extra["blocks_cleared"] = _cleared.keys()


## The model house: pieces [kind, side, level, i, j, slot, turn, color] that
## are always there and cannot be taken away.
func show_model(list: Array) -> void:
	_loading = true
	for p in list:
		put(p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7], true)
	_loading = false


## Puts everything from the saved game back, and the wild things in `wild`:
## [kind, side, i, j, turn, color] each.
func restore(wild: Array) -> void:
	_loading = true
	var gone = Game.extra.get("blocks_cleared", [])
	if typeof(gone) == TYPE_ARRAY:
		for id in gone:
			_cleared[str(id)] = true
	for w in wild:
		if not _cleared.has(key(w[1], 0, w[2], w[3], "t")) and not is_closed(w[1], spot(0, w[2], w[3], "t"), "t"):
			put(w[0], w[1], 0, w[2], w[3], "t", w[4], w[5], true)
	var roofs := {}
	var saved = Game.extra.get("blocks", [])
	if typeof(saved) == TYPE_ARRAY:
		for p in saved:
			if typeof(p) != TYPE_ARRAY or p.size() != 8 or not PIECES.has(str(p[0])) or not ["f", "x", "z", "t", "r", "c"].has(str(p[5])):
				continue
			var f := int(p[1])
			if f < 0 or f >= FACES.size() or not in_grid(int(p[2]), int(p[3]), int(p[4]), str(p[5])):
				continue
			if str(p[5]) == "r":
				# All pieces of a roof first, and then its shape once.
				pieces[key(f, int(p[2]), int(p[3]), int(p[4]), "r")] = {"kind": "roof", "f": f, "l": int(p[2]), "i": int(p[3]), "j": int(p[4]),
						"slot": "r", "turn": 0, "color": int(p[7]), "wild": false, "node": null}
				roofs[[f, int(p[2])]] = true
			else:
				put(str(p[0]), f, int(p[2]), int(p[3]), int(p[4]), str(p[5]), int(p[6]) % 4, int(p[7]))
	for which in roofs:
		_shape_roofs(which[0], which[1])
	_loading = false


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if _unsaved >= 0.0:
		_unsaved -= delta
		if _unsaved < 0.0:
			Game.save_game()
	var girl: Vector3 = world.player.global_position
	_look_again -= delta
	if _look_again <= 0.0:
		_look_again = 0.06
		_see_through(girl, world.rig.camera.global_position)
	for id in _doors:
		var leaf: Node3D = _doors[id]
		var near: bool = (leaf.get_parent() as Node3D).global_position.distance_to(girl) < 1.9 and not world.player.indoors
		leaf.rotation.y = lerpf(leaf.rotation.y, -1.9 if near else 0.0, 1.0 - exp(-9.0 * delta))


## True if there is a roof or a floor over her head at `point`.
func is_inside(point: Vector3) -> bool:
	return _over(point) >= 0


## The lowest floor or roof above `point`, as its level, or -1.
func _over(point: Vector3) -> int:
	var f := side_at(point)
	if f < 0:
		return -1
	var at := frame(f).affine_inverse() * point
	var i := floori((at.x + HALF) / CELL)
	var j := floori((at.z + HALF) / CELL)
	for l in range(maxi(1, ceili((at.y + 0.5) / CELL)), TOP + 1):
		if pieces.has(key(f, l, i, j, "r")) or pieces.has(key(f, l, i, j, "f")):
			return l
	return -1


## What is between her and the camera cannot be seen (only its shadow stays):
## the walls on the way, and everything above her when she is indoors.
func _see_through(girl: Vector3, eye: Vector3) -> void:
	var now := {}
	var f := side_at(girl)
	if f >= 0 and not pieces.is_empty():
		var into := frame(f).affine_inverse()
		var her := into * girl + Vector3.UP * 0.7
		var cam := into * eye
		var over := _over(girl)
		var eye_under := _over(eye - world.planet.up_at(eye) * 1.2) if over < 0 else -1  # the camera is in a house she is not in
		for id in pieces:
			var p: Dictionary = pieces[id]
			if p["f"] != f:
				continue
			var at := spot(p["l"], p["i"], p["j"], p["slot"])
			if absf(at.x - her.x) > 26.0 or absf(at.z - her.z) > 26.0:
				continue
			if over >= 0 and p["l"] >= over:
				now[id] = true
				continue
			if eye_under >= 0 and p["l"] >= eye_under and Vector2(at.x - cam.x, at.z - cam.z).length() < 9.0:
				now[id] = true
				continue
			match p["slot"]:
				"x", "z":
					var across := 0 if p["slot"] == "x" else 2
					var run := cam[across] - her[across]
					if absf(run) < 0.01 or p["kind"] == "fence":
						continue
					var part := (at[across] - her[across]) / run
					if part < 0.0 or part > 1.0:
						continue
					var hit := her.lerp(cam, part)
					if absf(hit[2 - across] - at[2 - across]) < CELL * 0.75 and hit.y > at.y - 0.3 and hit.y < at.y + CELL + 0.6:
						now[id] = true
				"r", "c":
					# The roof hides her when the camera is above it.
					var line := cam - her
					if absf(line.y) > 0.01:
						var part := (at.y + 0.8 - her.y) / line.y
						var hit := her + line * part
						if part > 0.0 and part < 1.0 and absf(hit.x - at.x) < CELL and absf(hit.z - at.z) < CELL:
							now[id] = true
				"t":
					if p["kind"] in ["cube", "tree"] and Geometry3D.get_closest_point_to_segment(at + Vector3.UP * 1.6, her, cam).distance_to(at + Vector3.UP * 1.6) < 1.3 and at.distance_to(her) > 1.0:
						now[id] = true
	for id in _hidden:
		if not now.has(id) and pieces.has(id):
			_show(pieces[id]["node"], true)
	for id in now:
		if not _hidden.has(id):
			_show(pieces[id]["node"], false)
	_hidden = now


func _show(node: Node, on: bool) -> void:
	if not is_instance_valid(node):
		return
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for child in node.get_children():
		_show(child, on)


# ------------------------------------------------------------ is it a house?

## How far the best house has come: {cells, floors, walls (how many are
## missing), roofs (missing), door, window, ready, things}. Empty if there is
## no floor yet. `things` are the kinds of furniture in it.
func best_house() -> Dictionary:
	var best := {}
	var most := -1.0
	# Counted in two ways, and the better one is right: every floor that hangs
	# together, and only the rooms that are whole, without what lies outside
	# the walls (a porch, a path to the door).
	var floors := {}
	for id in pieces:
		var p: Dictionary = pieces[id]
		if p["slot"] == "f" and p["l"] == 0 and not p["wild"]:
			floors[id] = p
	for among: Dictionary in [floors, _whole_rooms(floors)]:
		var seen := {}
		for id in among:
			if seen.has(id):
				continue
			var house := _house_from(among[id]["f"], among[id]["i"], among[id]["j"], seen, among)
			if house["part"] > most:
				most = house["part"]
				best = house
	return best


## Those of the `floors` that are in a room with a roof and walls all round.
func _whole_rooms(floors: Dictionary) -> Dictionary:
	var good := {}
	var seen := {}
	for id in floors:
		if seen.has(id):
			continue
		seen[id] = true
		var f: int = floors[id]["f"]
		var room := [id]
		var whole := true
		var at := 0
		while at < room.size():
			var c := Vector2i(floors[room[at]]["i"], floors[room[at]]["j"])
			at += 1
			whole = whole and _is_covered(f, c)
			for side: Array in _sides_of(c):
				if _is_wall(f, 0, side[1], side[2], side[3]):
					continue
				var beyond := key(f, 0, side[0].x, side[0].y, "f")
				if not floors.has(beyond):
					whole = false
				elif not seen.has(beyond):
					seen[beyond] = true
					room.append(beyond)
		if whole:
			for one in room:
				good[one] = floors[one]
	return good


func _is_covered(f: int, c: Vector2i) -> bool:
	return pieces.has(key(f, 1, c.x, c.y, "f")) or _has_roof(f, c.x, c.y)


## The house round this cell, as far as the floors `among` go.
func _house_from(f: int, i: int, j: int, seen: Dictionary, among: Dictionary) -> Dictionary:
	var cells: Array[Vector2i] = [Vector2i(i, j)]
	seen[key(f, 0, i, j, "f")] = true
	var house := {"f": f, "cells": cells, "floors": 0, "walls": 0, "roofs": 0, "door": false, "window": false, "things": {}, "ready": false, "part": 0.0}
	var have := 0
	var at := 0
	while at < cells.size():
		var c := cells[at]
		at += 1
		if _is_covered(f, c):
			have += 1
		else:
			house["roofs"] += 1
		for l in TOP:
			# (Upstairs too.)
			var thing := piece(f, l, c.x, c.y, "t")
			if not thing.is_empty():
				house["things"][thing["kind"]] = true
		for side: Array in _sides_of(c):
			var wall := piece(f, 0, side[1], side[2], side[3])
			var kind: String = wall.get("kind", "")
			house["door"] = house["door"] or kind == "door"
			house["window"] = house["window"] or kind == "window"
			var next: Vector2i = side[0]
			var beyond := key(f, 0, next.x, next.y, "f")
			if among.has(beyond):
				if not seen.has(beyond):
					seen[beyond] = true
					cells.append(next)
			elif kind in ["wall", "window", "door"]:
				have += 1
			else:
				house["walls"] += 1
	house["floors"] = cells.size()
	have += mini(cells.size(), 4)
	var need: int = have + house["walls"] + house["roofs"] + maxi(0, 4 - cells.size())
	house["ready"] = cells.size() >= 4 and house["walls"] == 0 and house["roofs"] == 0 and house["door"] and house["window"]
	house["part"] = float(have) / need + (1.0 if house["ready"] else 0.0) + cells.size() * 0.001
	return house


func _has_roof(f: int, i: int, j: int) -> bool:
	for l in range(1, TOP + 1):
		if pieces.has(key(f, l, i, j, "r")) or pieces.has(key(f, l, i, j, "f")):
			return true
	return false


## A cell of the house where somebody can sit, as near its middle as possible.
func free_cell(house: Dictionary) -> Vector2i:
	var middle := Vector2.ZERO
	for c: Vector2i in house["cells"]:
		middle += Vector2(c) / house["cells"].size()
	var best: Vector2i = house["cells"][0]
	var nearest := INF
	for c: Vector2i in house["cells"]:
		if pieces.has(key(house["f"], 0, c.x, c.y, "t")):
			continue
		var away := Vector2(c).distance_to(middle)
		if away < nearest:
			nearest = away
			best = c
	return best


## Where a whole roof goes if she puts one over this cell: [level, i, j] for
## every cell of the same floor. Where there is another floor above, it goes on
## top of that, and over the stairs as high as over the room they lead to.
## Without a floor it is just this one cell.
func roof_plan(f: int, from: int, i: int, j: int) -> Array:
	var want := [f, from, i, j, version]
	if want == _planned:
		return _plan
	_planned = want
	_plan = []
	var cells: Array[Vector2i] = [Vector2i(i, j)]
	if pieces.has(key(f, from, i, j, "f")):
		cells = _same_floor(f, from, i, j)
	var low := cells.filter(func(c: Vector2i) -> bool: return not _has_more_above(f, from, c))
	var high := from + 1
	while high < TOP and low.any(func(c: Vector2i) -> bool: return _is_high_hall(f, high, c)):
		high += 1
	for c in cells:
		var level := high if low.has(c) else from + 1
		for l in range(from + 1, TOP):
			if pieces.has(key(f, l, c.x, c.y, "f")) or (level == l and _opens_upstairs(f, l, c)):
				level = l + 1
		if in_grid(level, c.x, c.y, "r"):
			_plan.append([level, c.x, c.y])
	return _plan


func _has_more_above(f: int, from: int, c: Vector2i) -> bool:
	for l in range(from + 1, TOP):
		if pieces.has(key(f, l, c.x, c.y, "f")):
			return true
	return piece(f, from, c.x, c.y, "t").get("kind", "") == "stairs"


## True if the cell has a wall on level `l` that is not that of a room beside it up there.
func _is_high_hall(f: int, l: int, c: Vector2i) -> bool:
	for side: Array in _sides_of(c):
		if _is_wall(f, l, side[1], side[2], side[3]) and not pieces.has(key(f, l, side[0].x, side[0].y, "f")):
			return true
	return false


## The cells of the floor that this one is part of.
func _same_floor(f: int, l: int, i: int, j: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [Vector2i(i, j)]
	var seen := {cells[0]: true}
	var at := 0
	while at < cells.size() and at < 150:
		for side: Array in _sides_of(cells[at]):
			var next: Vector2i = side[0]
			if not seen.has(next) and pieces.has(key(f, l, next.x, next.y, "f")):
				seen[next] = true
				cells.append(next)
		at += 1
	return cells


## The four ways out of a cell: [the cell beyond, and the edge between: i, j, slot].
static func _sides_of(c: Vector2i) -> Array:
	return [[c + Vector2i.LEFT, c.x, c.y, "x"], [c + Vector2i.RIGHT, c.x + 1, c.y, "x"], [c + Vector2i.UP, c.x, c.y, "z"], [c + Vector2i.DOWN, c.x, c.y + 1, "z"]]


func _is_wall(f: int, l: int, i: int, j: int, slot: String) -> bool:
	return piece(f, l, i, j, slot).get("kind", "") in ["wall", "window", "door"]


## True over a cell with stairs, if the floor they lead to is beside it on level `l`.
func _opens_upstairs(f: int, l: int, c: Vector2i) -> bool:
	if piece(f, l - 1, c.x, c.y, "t").get("kind", "") != "stairs":
		return false
	for side: Array in _sides_of(c):
		if pieces.has(key(f, l, side[0].x, side[0].y, "f")) and not _is_wall(f, l, side[1], side[2], side[3]):
			return true
	return false


## Are there walls round the floor that this cell is part of?
func has_walls(f: int, l: int, i: int, j: int) -> bool:
	for c in _same_floor(f, l, i, j):
		for side: Array in _sides_of(c):
			if _is_wall(f, l, side[1], side[2], side[3]):
				return true
	return false


# ------------------------------------------------------------ the roof

const STEEP := 0.72
const EAVES := 0.35
const THICK := 0.12
const FLAT_FROM := 5.0  # half cells from the edge: further in the roof is level

## How high the roof is above its lowest edge at a corner of the half-cell grid.
func roof_height(f: int, l: int, hx: int, hz: int) -> float:
	return _roof_steps(f, l, hx, hz) * CELL * 0.5 * STEEP


## How far it is to the nearest cell without a roof, in half cells.
func _roof_steps(f: int, l: int, hx: int, hz: int) -> float:
	var best := FLAT_FROM
	var ci := floori(hx * 0.5)
	var cj := floori(hz * 0.5)
	for i in range(ci - 3, ci + 4):
		for j in range(cj - 3, cj + 4):
			if pieces.has(key(f, l, i, j, "r")):
				continue
			var dx := maxi(maxi(2 * i - hx, hx - 2 * i - 2), 0)
			var dz := maxi(maxi(2 * j - hz, hz - 2 * j - 2), 0)
			best = minf(best, maxi(dx, dz))
	return best


## Makes all roof pieces of one side and level again: each depends on those round it.
func _shape_roofs(f: int, l: int) -> void:
	for id in pieces:
		var p: Dictionary = pieces[id]
		if p["f"] != f or p["l"] != l:
			continue
		if p["slot"] == "r":
			if is_instance_valid(p["node"]):
				p["node"].queue_free()
			var node := _roof_piece(f, l, p["i"], p["j"], p["color"])
			node.position = spot(l, p["i"], p["j"], "r")
			_sides[f].add_child(node)
			p["node"] = node
			_hidden.erase(id)
		elif p["slot"] == "c" and is_instance_valid(p["node"]):
			p["node"].position.y = l * CELL + roof_height(f, l, p["i"] * 2 + 1, p["j"] * 2 + 1) - 0.5


func _roof_piece(f: int, l: int, i: int, j: int, color: int) -> Node3D:
	var ring := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 1)]
	var corners := PackedVector3Array()
	for c: Vector2i in ring:
		corners.append(_roof_corner(f, l, i, j, c))
	var hub := _roof_corner(f, l, i, j, Vector2i(1, 1))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var under := Vector3.DOWN * THICK
	for k in 8:
		var a := corners[k]
		var b := corners[(k + 1) % 8]
		_triangle(points, normals, hub, a, b, Vector3.UP)
		_triangle(points, normals, hub + under, a + under, b + under, Vector3.DOWN)
		# A board along the edge where the roof ends.
		@warning_ignore("integer_division")
		var way: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][k / 2]
		if not pieces.has(key(f, l, i + way.x, j + way.y, "r")):
			var out := Vector3(way.x, 0.0, way.y)
			_triangle(points, normals, a, b, a + under, out)
			_triangle(points, normals, b, b + under, a + under, out)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := Node3D.new()
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = Mat.pair(paint("roof", color))
	node.add_child(shape)
	var body := StaticBody3D.new()
	body.collision_layer = LAYER
	var solid := CollisionShape3D.new()
	var skin := ConcavePolygonShape3D.new()
	skin.backface_collision = true
	skin.set_faces(points)
	solid.shape = skin
	body.add_child(solid)
	node.add_child(body)
	return node


## One corner of a roof piece, measured from the middle of its cell. At the
## eaves it is moved out over the wall.
func _roof_corner(f: int, l: int, i: int, j: int, c: Vector2i) -> Vector3:
	var hx := 2 * i + c.x
	var hz := 2 * j + c.y
	var steps := _roof_steps(f, l, hx, hz)
	var at := Vector3((c.x - 1) * CELL * 0.5, steps * CELL * 0.5 * STEEP, (c.y - 1) * CELL * 0.5)
	if steps > 0.0:
		return at
	var push := Vector2i.ZERO
	for dx: int in [-1, 1]:
		for dz: int in [-1, 1]:
			var cell_i := floori((hx + dx * 0.5) * 0.5)
			var cell_j := floori((hz + dz * 0.5) * 0.5)
			if not pieces.has(key(f, l, cell_i, cell_j, "r")):
				push += Vector2i(dx, dz)
	return at + Vector3(signi(push.x) * EAVES, -EAVES * STEEP, signi(push.y) * EAVES)


## Adds a triangle that is seen from the side that `out` points to.
static func _triangle(points: PackedVector3Array, normals: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(out) < 0.0:
		normal = -normal
		points.append_array([a, c, b])
	else:
		points.append_array([a, b, c])
	normals.append_array([normal, normal, normal])


# ------------------------------------------------------------ what the pieces look like

static func paint(kind: String, color: int) -> Array:
	var list: Array = PIECES[kind]["paints"]
	var number: int = list[posmod(color, list.size())]
	return LEAVES[number] if PIECES[kind].get("leaves", false) else PAINTS[number]


## A piece to put in the world. Each kind and colour is only built once.
func copy_of(kind: String, color: int) -> Node3D:
	var id := [kind, posmod(color, PIECES[kind]["paints"].size())]
	if not _molds.has(id):
		_molds[id] = model(kind, color)
	return (_molds[id] as Node3D).duplicate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for id in _molds:
			_molds[id].free()


static func _solid(parent: Node3D, size: Vector3, at: Vector3, turn := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	body.rotation_degrees = turn
	parent.add_child(body)
	return body


## Posts, sill and beam: the frame that every wall has.
static func _frame(n: Node3D, wood: Material) -> void:
	for side: float in [-1.0, 1.0]:
		Build.box(n, Vector3(0.3, CELL, 0.3), wood, Vector3(CELL * 0.5 * side, CELL * 0.5, 0.0))
	Build.box(n, Vector3(CELL, 0.2, 0.28), wood, Vector3(0.0, CELL - 0.1, 0.0))
	Build.box(n, Vector3(CELL, 0.14, 0.28), wood, Vector3(0.0, 0.07, 0.0))


## One piece. Walls are along X; furniture has its back toward -Z... its front is +Z.
static func model(kind: String, color: int) -> Node3D:
	var n := Node3D.new()
	var main := Mat.pair(paint(kind, color)) if kind != "roof" else Mat.pair(PAINTS[1])
	var wood := Mat.pair(Pal.WOOD)
	var dark := Mat.pair(Pal.DARK)
	var white := Mat.pair(Pal.WHITE)
	match kind:
		"floor":
			Build.box(n, Vector3(CELL, 0.18, CELL), main, Vector3(0.0, -0.03, 0.0))
			for k in 4:
				Build.box(n, Vector3(CELL, 0.02, 0.04), dark if paint(kind, color) != Pal.WOOD else dark, Vector3(0.0, 0.055, -CELL * 0.5 + (k + 0.5) * CELL * 0.25))
			_solid(n, Vector3(CELL, 0.18, CELL), Vector3(0.0, -0.03, 0.0))
		"wall":
			_frame(n, wood)
			Build.box(n, Vector3(CELL, CELL, 0.18), main, Vector3(0.0, CELL * 0.5, 0.0))
			_solid(n, Vector3(CELL + 0.2, CELL, 0.26), Vector3(0.0, CELL * 0.5, 0.0))
		"window":
			_frame(n, wood)
			Build.box(n, Vector3(CELL, 0.95, 0.18), main, Vector3(0.0, 0.475, 0.0))
			Build.box(n, Vector3(CELL, 0.45, 0.18), main, Vector3(0.0, CELL - 0.225, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.box(n, Vector3(0.6, CELL, 0.18), main, Vector3((CELL * 0.5 - 0.3) * side, CELL * 0.5, 0.0))
				Build.box(n, Vector3(0.09, 1.2, 0.26), white, Vector3(0.66 * side, 1.5, 0.0))
			Build.box(n, Vector3(1.3, 1.1, 0.05), Mat.cel(Color("bfe6ee"), Color("8cc4d4")), Vector3(0.0, 1.5, 0.0))
			Build.box(n, Vector3(0.07, 1.1, 0.14), white, Vector3(0.0, 1.5, 0.0))
			Build.box(n, Vector3(1.3, 0.07, 0.14), white, Vector3(0.0, 1.5, 0.0))
			Build.box(n, Vector3(1.4, 0.09, 0.26), white, Vector3(0.0, 2.08, 0.0))
			# Flower boxes on both sides.
			for face: float in [-1.0, 1.0]:
				Build.box(n, Vector3(1.4, 0.22, 0.26), wood, Vector3(0.0, 0.84, 0.24 * face))
				for k in 5:
					Build.box(n, Vector3.ONE * 0.15, Mat.pair([Pal.RED, Pal.YELLOW, Pal.ROSE][k % 3]), Vector3(-0.54 + k * 0.27, 1.0 + 0.03 * (k % 2), 0.24 * face))
			_solid(n, Vector3(CELL + 0.2, CELL, 0.26), Vector3(0.0, CELL * 0.5, 0.0))
		"door":
			_frame(n, wood)
			for side: float in [-1.0, 1.0]:
				Build.box(n, Vector3(0.55, CELL, 0.18), main, Vector3((CELL * 0.5 - 0.275) * side, CELL * 0.5, 0.0))
				Build.box(n, Vector3(0.1, 2.1, 0.28), white, Vector3(0.7 * side, 1.05, 0.0))
				_solid(n, Vector3(0.62, CELL, 0.26), Vector3((CELL * 0.5 - 0.26) * side, CELL * 0.5, 0.0))
			Build.box(n, Vector3(1.5, 0.4, 0.18), main, Vector3(0.0, CELL - 0.2, 0.0))
			Build.box(n, Vector3(1.5, 0.1, 0.28), white, Vector3(0.0, 2.1, 0.0))
			_solid(n, Vector3(1.5, 0.4, 0.26), Vector3(0.0, CELL - 0.2, 0.0))
			var leaf := Build.pivot(n, Vector3(-0.65, 0.0, 0.0))
			leaf.name = "Leaf"
			var red := Mat.pair(Pal.RED if paint(kind, color) != Pal.RED else Pal.YELLOW)
			Build.box(leaf, Vector3(1.28, 2.0, 0.09), red, Vector3(0.65, 1.05, 0.0))
			for face: float in [-1.0, 1.0]:
				Build.box(leaf, Vector3(0.5, 0.5, 0.02), Mat.cel(Color("bfe6ee"), Color("8cc4d4")), Vector3(0.65, 1.5, 0.05 * face))
				Build.box(leaf, Vector3.ONE * 0.1, Mat.pair(Pal.YELLOW), Vector3(1.12, 1.0, 0.07 * face))
		"roof":
			# (Only for the see-through picture of it: the real one is made by _roof_piece.)
			Build.cylinder(n, 0.0, CELL * 0.75, CELL * 0.45, main, Vector3(0.0, CELL * 0.2, 0.0), Vector3(0.0, 45.0, 0.0), 4)
		"stairs":
			# Up toward -Z.
			for k in 8:
				Build.box(n, Vector3(CELL * 0.8, CELL / 8.0, CELL / 8.0 + 0.05), main, Vector3(0.0, (k + 0.5) * CELL / 8.0, CELL * 0.5 - (k + 0.5) * CELL / 8.0))
			for side: float in [-1.0, 1.0]:
				Build.box(n, Vector3(0.12, 0.3, CELL * 1.414), wood, Vector3(CELL * 0.4 * side, CELL * 0.5 - 0.1, 0.05), Vector3(45.0, 0.0, 0.0))
			var ramp := StaticBody3D.new()
			ramp.collision_layer = LAYER
			var shape := CollisionShape3D.new()
			var wedge := ConvexPolygonShape3D.new()
			var h := CELL * 0.5
			wedge.points = PackedVector3Array([Vector3(-h * 0.84, 0.0, h), Vector3(h * 0.84, 0.0, h), Vector3(-h * 0.84, 0.0, -h), Vector3(h * 0.84, 0.0, -h),
					Vector3(-h * 0.84, CELL + 0.06, -h), Vector3(h * 0.84, CELL + 0.06, -h)])
			shape.shape = wedge
			ramp.add_child(shape)
			n.add_child(ramp)
		"fence":
			for k in 5:
				Build.box(n, Vector3(0.2, 0.85, 0.09), main, Vector3(-1.0 + k * 0.5, 0.45, 0.0))
				Build.box(n, Vector3(0.14, 0.14, 0.09), main, Vector3(-1.0 + k * 0.5, 0.88, 0.0), Vector3(0.0, 0.0, 45.0))
			for y: float in [0.28, 0.66]:
				Build.box(n, Vector3(CELL, 0.1, 0.06), main, Vector3(0.0, y, 0.0))
			_solid(n, Vector3(CELL, 0.95, 0.16), Vector3(0.0, 0.47, 0.0))
		"chimney":
			Build.box(n, Vector3(0.75, 1.9, 0.75), main, Vector3(0.0, 0.95, 0.0))
			Build.box(n, Vector3(0.95, 0.2, 0.95), Mat.pair(STONE), Vector3(0.0, 1.95, 0.0))
			Build.box(n, Vector3(0.5, 0.06, 0.5), dark, Vector3(0.0, 2.06, 0.0))
			_solid(n, Vector3(0.8, 2.0, 0.8), Vector3(0.0, 1.0, 0.0))
			n.add_child(_smoke())
		"cube":
			Build.box(n, Vector3.ONE * (CELL - 0.06), main, Vector3(0.0, CELL * 0.5, 0.0))
			for face in 4:
				var plate := Build.pivot(n, Vector3(0.0, CELL * 0.5, 0.0), Vector3(0.0, face * 90.0, 0.0))
				Build.box(plate, Vector3(CELL * 0.66, CELL * 0.66, 0.06), white, Vector3(0.0, 0.0, CELL * 0.5 - 0.02))
				_paw(plate, main, Vector3(0.0, -0.1, CELL * 0.5 + 0.02))
			_solid(n, Vector3.ONE * CELL, Vector3(0.0, CELL * 0.5, 0.0))
		"bed":
			Build.box(n, Vector3(1.5, 0.3, 2.1), wood, Vector3(0.0, 0.25, 0.0))
			Build.box(n, Vector3(1.4, 0.2, 2.0), white, Vector3(0.0, 0.48, 0.0))
			Build.box(n, Vector3(1.46, 0.16, 1.35), main, Vector3(0.0, 0.54, 0.33))
			Build.box(n, Vector3(1.46, 0.05, 0.2), white, Vector3(0.0, 0.62, -0.3))
			Build.box(n, Vector3(0.9, 0.16, 0.42), white, Vector3(0.0, 0.64, -0.7))
			Build.box(n, Vector3(1.6, 1.0, 0.14), wood, Vector3(0.0, 0.6, -1.08))
			Build.box(n, Vector3(1.6, 0.6, 0.12), wood, Vector3(0.0, 0.4, 1.08))
			_solid(n, Vector3(1.5, 0.6, 2.2), Vector3(0.0, 0.3, 0.0))
		"table":
			Build.box(n, Vector3(1.2, 0.12, 1.2), main, Vector3(0.0, 0.75, 0.0))
			Build.box(n, Vector3(0.24, 0.7, 0.24), main, Vector3(0.0, 0.38, 0.0))
			Build.box(n, Vector3(0.7, 0.08, 0.7), main, Vector3(0.0, 0.08, 0.0))
			Build.box(n, Vector3(0.36, 0.16, 0.36), Mat.pair(Pal.ROSE), Vector3(0.12, 0.89, -0.1))  # a cube cake
			Build.box(n, Vector3(0.38, 0.06, 0.38), white, Vector3(0.12, 0.99, -0.1))
			Build.box(n, Vector3.ONE * 0.09, Mat.pair(Pal.RED), Vector3(0.12, 1.06, -0.1))
			for side: float in [-1.0, 1.0]:
				Build.box(n, Vector3(0.14, 0.16, 0.14), Mat.pair(Pal.DENIM), Vector3(-0.35 * side, 0.88, 0.36 * side))
				Build.box(n, Vector3(0.42, 0.42, 0.42), wood, Vector3(0.0, 0.21, 0.95 * side))
				Build.box(n, Vector3(0.44, 0.08, 0.44), Mat.pair(Pal.RED), Vector3(0.0, 0.45, 0.95 * side))
				_solid(n, Vector3(0.42, 0.48, 0.42), Vector3(0.0, 0.24, 0.95 * side))
			_solid(n, Vector3(1.2, 0.82, 1.2), Vector3(0.0, 0.41, 0.0))
		"lamp":
			Build.box(n, Vector3(0.42, 0.08, 0.42), dark, Vector3(0.0, 0.1, 0.0))
			Build.box(n, Vector3(0.07, 1.3, 0.07), dark, Vector3(0.0, 0.75, 0.0))
			Build.box(n, Vector3(0.55, 0.5, 0.55), Mat.glow(Color("fff0b4")), Vector3(0.0, 1.55, 0.0))
			Build.box(n, Vector3(0.68, 0.1, 0.68), main, Vector3(0.0, 1.84, 0.0))
			Build.box(n, Vector3(0.68, 0.08, 0.68), main, Vector3(0.0, 1.28, 0.0))
			_solid(n, Vector3(0.42, 1.9, 0.42), Vector3(0.0, 0.95, 0.0))
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.86, 0.6)
			light.light_energy = 0.5
			light.omni_range = 4.5
			light.position = Vector3(0.0, 1.6, 0.0)
			light.distance_fade_enabled = true
			light.distance_fade_begin = 22.0
			light.distance_fade_length = 6.0
			n.add_child(light)
		"sofa":
			Build.box(n, Vector3(2.0, 0.4, 0.95), main, Vector3(0.0, 0.3, 0.0))
			Build.box(n, Vector3(2.0, 0.7, 0.28), main, Vector3(0.0, 0.75, -0.36))
			for side: float in [-1.0, 1.0]:
				Build.box(n, Vector3(0.28, 0.65, 0.95), main, Vector3(0.9 * side, 0.42, 0.0))
				Build.box(n, Vector3(0.74, 0.14, 0.62), white, Vector3(0.38 * side, 0.55, 0.12))
				Build.box(n, Vector3(0.36, 0.36, 0.12), Mat.pair([Pal.YELLOW, Pal.ROSE][0 if side < 0.0 else 1]), Vector3(0.5 * side, 0.8, -0.14), Vector3(-14.0, 0.0, 12.0 * side))
			_solid(n, Vector3(2.0, 0.6, 0.95), Vector3(0.0, 0.3, 0.0))
			_solid(n, Vector3(2.0, 1.1, 0.28), Vector3(0.0, 0.55, -0.36))
		"shelf":
			for side: float in [-1.0, 1.0]:
				Build.box(n, Vector3(0.1, 2.0, 0.5), main, Vector3(0.85 * side, 1.0, -0.8))
			Build.box(n, Vector3(1.8, 2.0, 0.06), main, Vector3(0.0, 1.0, -1.03))
			for row in 5:
				Build.box(n, Vector3(1.8, 0.08, 0.5), main, Vector3(0.0, 0.08 + row * 0.47, -0.8))
			for row in 4:
				for k in 7:
					if (k + row * 3) % 5 == 4:
						continue
					var tall := 0.24 + 0.09 * ((k * 7 + row) % 3)
					Build.box(n, Vector3(0.15, tall, 0.3), Mat.pair([Pal.RED, Pal.DENIM, Pal.YELLOW, Pal.LEAF, Pal.ROSE, Pal.PLUM][(k + row * 2) % 6]), Vector3(-0.66 + k * 0.2, 0.12 + row * 0.47 + tall * 0.5, -0.8))
			_solid(n, Vector3(1.8, 2.1, 0.5), Vector3(0.0, 1.05, -0.8))
		"flower":
			Build.box(n, Vector3(0.5, 0.45, 0.5), Mat.pair(Pal.GINGER), Vector3(0.0, 0.28, 0.0))
			Build.box(n, Vector3(0.58, 0.1, 0.58), Mat.pair(Pal.GINGER), Vector3(0.0, 0.5, 0.0))
			Build.box(n, Vector3(0.07, 0.7, 0.07), Mat.pair(Pal.LEAF), Vector3(0.0, 0.85, 0.0))
			Build.box(n, Vector3(0.3, 0.06, 0.14), Mat.pair(Pal.LEAF), Vector3(0.16, 0.8, 0.0), Vector3(0.0, 0.0, 25.0))
			Build.box(n, Vector3(0.3, 0.06, 0.14), Mat.pair(Pal.LEAF), Vector3(-0.16, 0.92, 0.0), Vector3(0.0, 0.0, -25.0))
			Build.box(n, Vector3(0.18, 0.18, 0.18), Mat.pair(Pal.YELLOW if paint(kind, color) != Pal.YELLOW else Pal.RED), Vector3(0.0, 1.28, 0.0))
			for k in 4:
				var a := k * PI * 0.5
				Build.box(n, Vector3(0.2, 0.2, 0.12), main, Vector3(cos(a) * 0.19, 1.28 + sin(a) * 0.19, 0.0))
			_solid(n, Vector3(0.55, 1.0, 0.55), Vector3(0.0, 0.5, 0.0))
		"tree":
			Build.box(n, Vector3(0.42, 1.6, 0.42), wood, Vector3(0.0, 0.75, 0.0))
			Build.box(n, Vector3(1.9, 1.1, 1.9), main, Vector3(0.0, 1.95, 0.0))
			Build.box(n, Vector3(1.3, 0.8, 1.3), main, Vector3(0.0, 2.85, 0.0))
			Build.box(n, Vector3(0.7, 0.5, 0.7), main, Vector3(0.0, 3.45, 0.0))
			Build.box(n, Vector3(0.6, 0.6, 0.6), main, Vector3(0.85, 1.75, 0.5))
			Build.box(n, Vector3(0.5, 0.5, 0.5), main, Vector3(-0.8, 2.3, -0.6))
			_solid(n, Vector3(0.5, 1.6, 0.5), Vector3(0.0, 0.75, 0.0))
			_solid(n, Vector3(1.9, 1.1, 1.9), Vector3(0.0, 1.95, 0.0))
			_solid(n, Vector3(1.3, 0.8, 1.3), Vector3(0.0, 2.85, 0.0))
		"bush":
			Build.box(n, Vector3(1.3, 0.8, 1.1), main, Vector3(0.0, 0.4, 0.0))
			Build.box(n, Vector3(0.8, 0.5, 0.7), main, Vector3(-0.15, 0.95, 0.05))
			Build.box(n, Vector3(0.5, 0.5, 0.6), main, Vector3(0.75, 0.25, 0.2))
			for k in 6:
				Build.box(n, Vector3.ONE * 0.14, Mat.pair([Pal.RED, Pal.WHITE, Pal.YELLOW][k % 3]), Vector3(-0.5 + k * 0.2, 0.55 + 0.2 * (k % 2), 0.57))
			_solid(n, Vector3(1.3, 0.85, 1.1), Vector3(0.0, 0.42, 0.0))
		"cactus":
			Build.box(n, Vector3(0.6, 2.2, 0.6), main, Vector3(0.0, 1.1, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.box(n, Vector3(0.5, 0.35, 0.35), main, Vector3(0.5 * side, 1.0 + 0.25 * side, 0.0))
				Build.box(n, Vector3(0.36, 0.8, 0.36), main, Vector3(0.75 * side, 1.35 + 0.25 * side, 0.0))
			Build.box(n, Vector3(0.36, 0.2, 0.36), Mat.pair(Pal.ROSE), Vector3(0.0, 2.3, 0.0))
			_solid(n, Vector3(0.7, 2.3, 0.7), Vector3(0.0, 1.15, 0.0))
		"crystal":
			for spike: Array in [[Vector3(0.0, 0.0, 0.0), 2.0, 0.5, 0.0], [Vector3(0.5, 0.0, 0.2), 1.2, 0.38, -16.0], [Vector3(-0.45, 0.0, 0.25), 1.4, 0.36, 14.0], [Vector3(0.1, 0.0, -0.5), 0.9, 0.34, 6.0]]:
				var lean := Build.pivot(n, spike[0], Vector3(0.0, 30.0, spike[3]))
				Build.box(lean, Vector3(spike[2], spike[1], spike[2]), main, Vector3(0.0, float(spike[1]) * 0.45, 0.0))
				Build.box(lean, Vector3.ONE * float(spike[2]) * 0.7, white, Vector3(0.0, float(spike[1]) * 0.95, 0.0))
			_solid(n, Vector3(1.0, 1.8, 0.9), Vector3(0.0, 0.9, 0.0))
		"snowman":
			var snow := Mat.cel(Color("fbfdff"), Color("c5d4ea"))
			Build.box(n, Vector3.ONE * 1.0, snow, Vector3(0.0, 0.5, 0.0))
			Build.box(n, Vector3.ONE * 0.72, snow, Vector3(0.0, 1.32, 0.0))
			Build.box(n, Vector3.ONE * 0.52, snow, Vector3(0.0, 1.9, 0.0))
			Build.box(n, Vector3(0.1, 0.1, 0.36), Mat.pair(Pal.GINGER), Vector3(0.0, 1.88, 0.4))
			for side: float in [-1.0, 1.0]:
				Build.box(n, Vector3.ONE * 0.08, dark, Vector3(0.13 * side, 2.02, 0.27))
				Build.box(n, Vector3(0.6, 0.06, 0.06), dark, Vector3(0.6 * side, 1.45, 0.0), Vector3(0.0, 0.0, 28.0 * side))
			Build.box(n, Vector3(0.78, 0.16, 0.78), main, Vector3(0.0, 1.66, 0.0))
			Build.box(n, Vector3(0.6, 0.08, 0.6), dark, Vector3(0.0, 2.2, 0.0))
			Build.box(n, Vector3(0.38, 0.34, 0.38), dark, Vector3(0.0, 2.38, 0.0))
			_solid(n, Vector3(1.0, 2.4, 1.0), Vector3(0.0, 1.2, 0.0))
		"trampoline":
			Build.box(n, Vector3(2.2, 0.14, 2.2), main, Vector3(0.0, 0.5, 0.0))
			Build.box(n, Vector3(1.8, 0.16, 1.8), dark, Vector3(0.0, 0.51, 0.0))
			for x: float in [-0.95, 0.95]:
				for z: float in [-0.95, 0.95]:
					Build.box(n, Vector3(0.12, 0.5, 0.12), white, Vector3(x, 0.25, z))
			var sheet := _solid(n, Vector3(2.2, 0.58, 2.2), Vector3(0.0, 0.29, 0.0))
			sheet.add_to_group("trampoline", true)
		"balloons":
			Build.box(n, Vector3(0.3, 0.3, 0.3), Mat.pair(STONE), Vector3(0.0, 0.15, 0.0))
			var tones := [paint(kind, color), Pal.YELLOW, Pal.WHITE, Pal.ROSE, Pal.DENIM]
			for k in 5:
				var a := k * TAU / 5.0
				var top := Vector3(cos(a) * 0.55, 2.1 + 0.4 * (k % 2), sin(a) * 0.55)
				Build.box(n, Vector3(0.5, 0.6, 0.5), Mat.pair(tones[k]), top, Vector3(0.0, k * 31.0, 0.0))
				Build.rope(n, [Vector3(0.0, 0.3, 0.0), top * Vector3(0.6, 0.55, 0.6), top - Vector3(0.0, 0.3, 0.0)], [0.012, 0.012, 0.012], white, 4, 2)
			_solid(n, Vector3(0.4, 0.4, 0.4), Vector3(0.0, 0.2, 0.0))
		"flag":
			Build.box(n, Vector3(0.1, 4.2, 0.1), white, Vector3(0.0, 2.1, 0.0))
			Build.box(n, Vector3.ONE * 0.2, Mat.pair(Pal.YELLOW), Vector3(0.0, 4.25, 0.0))
			Build.box(n, Vector3(1.6, 1.0, 0.05), main, Vector3(0.85, 3.6, 0.0))
			_paw(n, white, Vector3(0.85, 3.52, 0.03))
			var back := Build.pivot(n, Vector3(0.85, 3.52, -0.03), Vector3(0.0, 180.0, 0.0))
			_paw(back, white, Vector3.ZERO)
			Build.box(n, Vector3(0.5, 0.2, 0.5), Mat.pair(STONE), Vector3(0.0, 0.1, 0.0))
			_solid(n, Vector3(0.3, 4.2, 0.3), Vector3(0.0, 2.1, 0.0))
	Build.bake(n)
	return n


## A square paw print.
static func _paw(n: Node3D, mat: Material, at: Vector3) -> void:
	Build.box(n, Vector3(0.42, 0.34, 0.04), mat, at)
	for k in 3:
		Build.box(n, Vector3(0.16, 0.18, 0.04), mat, at + Vector3((k - 1) * 0.22, 0.34 - absf(k - 1) * 0.05, 0.0))


static func _smoke() -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.mesh = Build._box_mesh(Vector3.ONE * 0.28)
	smoke.material_override = Mat.pair(Pal.WHITE)
	smoke.amount = 7
	smoke.lifetime = 3.2
	smoke.position = Vector3(0.0, 2.1, 0.0)
	smoke.local_coords = true
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 0.8
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.4))
	shrink.add_point(Vector2(0.3, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	smoke.scale_amount_curve = shrink
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke
