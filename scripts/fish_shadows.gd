extends Node3D
## The fish that live in the water round her, seen as shadows that glide under the surface:
## little ones in small shoals, middling ones, now and then a big slow one. Each is a real
## fish of its own kind and length, and it is these that bite. They turn at the shore, dart
## off and glide on, and sometimes one leaps out. Where bubbles come up they like to be.
## A golden one shimmers. Now and then the legend of the water glides through: a huge
## shadow with lights along its sides, and the small ones make way for it.
##
## They live only while she is near water, and only near her; the rest of the time this
## does nothing. All of them are drawn in one go (shaders/fish_shadow.gdshader).
##
## fishing.gd makes this and leads the fish that comes to her float (lead()).

const Facts := preload("res://scripts/fishing_facts.gd")
const Marks := preload("res://scripts/water_marks.gd")
const SHADER := preload("res://shaders/fish_shadow.gdshader")

const MOST := 11
## Water this near (metres to the top of its bank) wakes them, and they stay within FAR of her.
const NEAR := 9.0
const FAR := 14.0
## The least depth for the four sizes of shadow, in metres.
const DEPTHS := [0.32, 0.42, 0.62, 0.9]
## The lights along the sides of a legend, by the kind of its water.
const LIGHTS := {
	"pond": Color("ffcf52"), "river": Color("9fe2ff"), "lake": Color("6fe0c8"), "forest": Color("9be070"), "magic": Color("d98cff"), "night": Color("86b4ff"),
	"sea": Color("5fd8f5"), "jungle": Color("ffb04a"), "mars": Color("ff8562"),
}
## The legend comes by after so many seconds, and again and again (from-to).
const LEGEND_FIRST := [6.0, 14.0]
const LEGEND_AGAIN := [38.0, 75.0]
## A cast this near to the bubbles has better luck.
const GOOD := 1.5

enum Mood { ROAM, LED, HELD, AIR, AWAY }

var player: Node3D
var planet: Node3D
var marks: Marks
var sounds: Node
## Which fish there are: a function that gives the id of one for the water at a place (fishing.gd).
var pick := Callable()
## How big they are: the same for a length.
var measure := Callable()
## Is the next one a golden one? And which fish is the legend of a kind of water ("" if none is to be seen)?
var gild := Callable()
var legend_of := Callable()

var fish: Array[Fish] = []
## Where the bubbles come up, or Vector3.ZERO.
var good := Vector3.ZERO

var _shown: MultiMeshInstance3D
var _batch: MultiMesh
var _awake := false
var _was := Vector3.ZERO
var _look := 0.0
var _next := 0.0
var _bubble := 0.0
var _good_left := 0.0
var _leap := 5.0
var _leaps_now: Array[Leap] = []
var _legend_in := 8.0
var _leaves: Array = []       # [middle, radius] of what floats on the water here
var _leaves_at := Vector3.ZERO
var _sparkle := 0.0
var _parties := 0.0


func _ready() -> void:
	_batch = MultiMesh.new()
	_batch.transform_format = MultiMesh.TRANSFORM_3D
	_batch.use_custom_data = true
	_batch.use_colors = true
	_batch.mesh = _shape()
	_batch.instance_count = MOST + 3
	_batch.visible_instance_count = 0
	var ink := ShaderMaterial.new()
	ink.shader = SHADER
	ink.render_priority = 1
	_shown = MultiMeshInstance3D.new()
	_shown.name = "Shadows"
	_shown.multimesh = _batch
	_shown.material_override = ink
	_shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shown.custom_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0)
	_shown.visible = false
	add_child(_shown)


# ------------------------------------------------------------ what fishing.gd asks

## All gone: she is on another planet, or has been put somewhere else.
func clear() -> void:
	fish.clear()
	good = Vector3.ZERO
	_awake = false
	_shown.visible = false
	_look = 0.0
	_leaves = []
	_leaves_at = Vector3.ZERO
	_parties = 0.0
	_end_leaps()


## How near the bubbles `dir` is: 1 right there, 0 far from them.
func luck_at(dir: Vector3) -> float:
	if good == Vector3.ZERO:
		return 0.0
	return 1.0 - smoothstep(GOOD * 0.6, GOOD, _metres(dir, good))


## The bubbles have been fished out: soon they come up somewhere else.
func move_bubbles() -> void:
	_good_left = minf(_good_left, 5.0)


## The nearest fish to a place that is free to come, within `metres`; the ones that like
## `lure` come from further away. Null if there is none. The legend comes only if `legend`,
## and then it comes from far.
func nearest(dir: Vector3, metres: float, lure := "", legend := false) -> Fish:
	var best: Fish = null
	var least := metres
	for one in fish:
		if one.mood != Mood.ROAM or one.fade < 0.3:
			continue
		var away := _metres(dir, one.dir)
		if one.legend:
			if legend and away < metres + 3.5:
				return one
			continue
		if lure != "" and likes(one.id, lure):
			away -= 1.6
		# A big one is what she has aimed at.
		away -= 0.35 * one.size
		if away < least:
			least = away
			best = one
	return best


static func likes(id: String, lure: String) -> bool:
	return load("res://scripts/fisher.gd").likes(id, lure)


## A fish that comes out of the deep near `dir`, when no other is there.
func call_up(dir: Vector3, metres := 3.0, id := "", cm := 0.0) -> Fish:
	var one := _new_fish(id if id != "" else String(pick.call(dir)), cm)
	var from := dir
	for k in 14:
		var a := randf() * TAU
		var there := _beside(dir, Vector2(cos(a), sin(a)) * randf_range(metres * 0.6, metres * 1.1))
		if planet.water_depth(there) > (0.3 if k > 8 else DEPTHS[one.size] * 0.8):
			from = there
			break
	one.dir = from
	one.head = _toward(from, dir)
	one.deep = 1.0
	one.fade = 0.0
	_make_room()
	fish.append(one)
	return one


## The float has come down at `dir`: those near it turn their heads, and one that is hit on
## the nose jumps aside.
func plop(dir: Vector3) -> void:
	for one in fish:
		if one.mood != Mood.ROAM:
			continue
		var away := _metres(one.dir, dir)
		if away < 0.45:
			one.head = -_toward(one.dir, dir)
			one.dart(2.4, 0.3)
			one.curious = 2.2
		elif away < 4.2:
			one.curious = 1.6
		one.look_at = dir


## Something at the bottom, right under the float: no shadow tells of it.
func sink(dir: Vector3, id: String) -> Fish:
	var one := Fish.new()
	one.id = id
	one.thing = true
	one.cm = 30.0
	one.size = 1
	one.long = 0.45
	one.wide = 0.4
	one.dir = dir
	one.home = dir
	one.head = _any_way(dir)
	one.deep = 1.0
	one.fade = 1.0
	one.mood = Mood.HELD
	fish.append(one)
	return one


## The legend of the water at `dir`, or null.
func legend_here() -> Fish:
	for one in fish:
		if one.legend and one.mood != Mood.AWAY:
			return one
	return null


## How far the legend is from a place, in metres.
func legend_near(dir: Vector3) -> float:
	var one := legend_here()
	return _metres(one.dir, dir) if one != null else INF


## The legend has a look at what hangs there: it swims right by, and on. False if it is too far away.
func tempt_legend(dir: Vector3, metres: float) -> bool:
	var one := legend_here()
	if one == null or one.mood != Mood.ROAM or _metres(one.dir, dir) > metres:
		return false
	var way := _toward(one.dir, dir)
	var side := way.cross(dir)
	one.tour = [_moved(dir, side * 0.35), _moved(dir, way * 1.6 + side * 0.9), _deep_place(_moved(dir, way * 5.0), 3.0)]
	one.deep_goal = 0.05
	return true


## The legend comes by, right away. `near`: a place it passes.
func send_legend(near := Vector3.ZERO) -> Fish:
	var here: Vector3 = player.global_position.normalized()
	if near == Vector3.ZERO:
		near = _deep_place(here, 5.0)
	var kind: String = planet.water_kind(near)
	var id := String(legend_of.call(kind)) if legend_of.is_valid() and kind != "" else ""
	if id == "" or legend_here() != null:
		return null
	# It comes from one side and goes to the other, in a slow curve past her.
	var from := here
	var to := here
	var most := 0.0
	for k in 16:
		var a := randf() * TAU
		var there := _beside(near, Vector2(cos(a), sin(a)) * randf_range(3.5, 7.0))
		var depth: float = planet.water_depth(there)
		if depth > most:
			most = depth
			from = there
	if most < 0.45:
		return null
	most = 0.0
	for k in 16:
		var a := randf() * TAU
		var there := _beside(near, Vector2(cos(a), sin(a)) * randf_range(3.5, 8.0))
		var worth := minf(planet.water_depth(there), 1.0) + 0.25 * _metres(there, from)
		if planet.water_depth(there) > 0.45 and worth > most:
			most = worth
			to = there
	var one := _new_fish(id, 0.0, true)
	one.legend = true
	one.tint = LIGHTS.get(kind, Color("ffe9b0"))
	one.dir = from
	one.home = near
	one.head = _toward(from, near)
	one.deep = 1.0
	one.deep_goal = 0.3
	one.tour = [near, to]
	_make_room()
	fish.append(one)
	return one


## The small ones make way for a big one.
func scatter_from(dir: Vector3, metres: float) -> void:
	for one in fish:
		if one.mood == Mood.ROAM and not one.legend and _metres(one.dir, dir) < metres:
			one.head = -_toward(one.dir, dir)
			one.dart(randf_range(1.9, 2.8), randf_range(0.5, 0.9))


## A feast: for so many seconds the fish of the water leap round her, one after another.
func feast(seconds: float) -> void:
	_parties = seconds
	_leap = 0.0


# ---- leaves on the water

## A place beside the big leaves that float there, `room` metres from their edges.
func beside_leaves(dir: Vector3, room: float) -> Vector3:
	for leaf: Array in _leaves:
		var away := _metres(dir, leaf[0])
		var least: float = float(leaf[1]) + room
		if away < least:
			# (Right in its middle: toward her.)
			var out := _toward(leaf[0], dir if away > 0.05 else player.global_position.normalized())
			dir = _moved(leaf[0], out * least)
	return dir


## The same place, but this side of a big leaf if one lies between her and it: what she fishes
## with must be seen.
func before_leaves(dir: Vector3, room: float) -> Vector3:
	var here: Vector3 = player.global_position.normalized()
	for leaf: Array in _leaves:
		var to_leaf := _metres(here, leaf[0])
		if to_leaf > _metres(here, dir):
			continue
		var way := _toward(here, dir)
		var off := absf(way.signed_angle_to(_toward(here, leaf[0]), here))
		if off * to_leaf < float(leaf[1]) * 0.9:
			return _moved(here, way * maxf(to_leaf - float(leaf[1]) - room, 0.5))
	return dir


func _find_leaves() -> void:
	var here: Vector3 = player.global_position
	if here.distance_to(_leaves_at) < 2.5 and _leaves_at != Vector3.ZERO:
		return
	_leaves_at = here
	_leaves = []
	for leaf: Node in get_tree().get_nodes_in_group("trampoline"):
		if not leaf is Node3D or (leaf as Node3D).global_position.distance_to(here) > 18.0:
			continue
		var at := (leaf as Node3D).global_position
		if absf(at.length() - float(planet.water_level)) > 0.5 or planet.water_depth(at.normalized()) < 0.1:
			continue
		for child in leaf.get_children():
			if child is CollisionShape3D and (child as CollisionShape3D).shape is CylinderShape3D:
				_leaves.append([at.normalized(), ((child as CollisionShape3D).shape as CylinderShape3D).radius])


## Takes a fish out of the water for good (it has been caught).
func remove(one: Fish) -> void:
	fish.erase(one)
	_next = maxf(_next, 2.5)


## Lets go of a fish that fishing.gd has led or held: it swims off, quickly if `scared`.
func free_fish(one: Fish, scared := false) -> void:
	if one == null or not one in fish:
		return
	one.mood = Mood.ROAM
	one.curious = 0.0
	one.deep_goal = 0.5
	if scared:
		one.dart(3.0, 0.7)


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if planet == null or player == null:
		return
	delta = minf(delta, 0.1)
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_wake()
	if not _awake:
		return
	_come_and_go(delta)
	for one in fish:
		if not one.thing:
			_swim(one, delta)
	_bubbles(delta)
	_leaps(delta)
	_draw_them()
	_glitter(delta)


## Is she near water?
func _wake() -> void:
	var here: Vector3 = player.global_position.normalized()
	var high: float = player.global_position.length() - float(planet.ground_radius)
	var wanted: bool = not player.indoors and high < 30.0 and float(planet.cube_edge) <= 0.0 and float(planet.bank_distance(here)) < NEAR
	# (Brought somewhere else at once, by a train or a tube: everything begins again there.)
	var jumped := _was != Vector3.ZERO and _metres(here, _was) > 8.0
	_was = here
	if wanted:
		_find_leaves()
	if wanted == _awake and not (wanted and jumped):
		return
	fish.clear()
	_awake = wanted
	_shown.visible = wanted
	_end_leaps()
	if not wanted:
		good = Vector3.ZERO
		_parties = 0.0
		return
	_next = 0.0
	_legend_in = randf_range(LEGEND_FIRST[0], LEGEND_FIRST[1])
	sounds.prepare()
	# When she comes to the water it is already full of life.
	for k in 9:
		_spawn(2.0, true)
	_find_good()


## New ones come out of the deep now and then, and those left behind are forgotten.
func _come_and_go(delta: float) -> void:
	var here: Vector3 = player.global_position.normalized()
	for i in range(fish.size() - 1, -1, -1):
		var one := fish[i]
		if one.mood in [Mood.LED, Mood.HELD, Mood.AIR]:
			continue
		if _metres(one.dir, here) > FAR + 4.0:
			one.mood = Mood.AWAY
		if one.mood == Mood.AWAY:
			one.fade -= delta * (0.45 if one.legend else 1.2)
			if one.fade <= 0.0:
				fish.remove_at(i)
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(1.6, 3.6) if fish.size() > 5 else 0.3
		if fish.size() < MOST - 3:
			_spawn(5.0, false)
	_good_left -= delta
	if _good_left <= 0.0:
		_find_good()
	_legend_in -= delta
	if _legend_in <= 0.0:
		_legend_in = randf_range(LEGEND_AGAIN[0], LEGEND_AGAIN[1])
		send_legend()


## One fish (or a little shoal) somewhere in the water round her, at least `away` metres off.
func _spawn(away: float, at_once: bool) -> void:
	var here: Vector3 = player.global_position.normalized()
	for k in 12:
		var a := randf() * TAU
		var there := _beside(here, Vector2(cos(a), sin(a)) * randf_range(away, 11.0 if not at_once else 9.0))
		var depth: float = planet.water_depth(there)
		if depth < DEPTHS[0]:
			continue
		var one := _new_fish(String(pick.call(there)))
		if depth < DEPTHS[one.size]:
			continue
		one.dir = there
		one.home = there
		one.head = _any_way(there)
		one.fade = randf_range(-0.4, 0.2) if at_once else 0.0
		one.deep = 1.0 if not at_once else one.deep_goal
		fish.append(one)
		if one.size == 0 and Facts.of(one.id)["rare"] == 0:
			for n in randi_range(1, 3):
				if fish.size() >= MOST:
					break
				var mate := _new_fish(one.id, 0.0, true)
				mate.leader = one
				mate.place = Vector2(randf_range(-0.6, 0.6), randf_range(0.35, 1.1))
				mate.dir = _beside(there, Vector2(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6)))
				if planet.water_depth(mate.dir) < 0.25:
					mate.dir = there
				mate.head = one.head
				mate.home = there
				mate.fade = one.fade - 0.15 * n
				mate.deep = one.deep
				fish.append(mate)
		return


func _new_fish(id: String, cm := 0.0, plain := false) -> Fish:
	var one := Fish.new()
	one.id = id
	one.golden = not plain and gild.is_valid() and bool(gild.call())
	grow(one, cm if cm > 0.0 else float(measure.call(id)))
	one.beat = randf() * TAU
	one.deep_goal = randf_range(0.0, 0.5)
	return one


## Makes a fish `cm` long, and its shadow with it.
func grow(one: Fish, cm: float) -> void:
	one.cm = cm
	one.size = Facts.size_of(one.id, cm)
	one.long = shadow_length(cm)
	one.wide = one.long * _slimness(one.id)
	one.calm = [1.0, 0.82, 0.62, 0.45][one.size]


## How long the shadow of a fish is, in metres: the water makes them bigger than they are.
static func shadow_length(cm: float) -> float:
	return 0.3 + cm * 0.0148 if cm < 60.0 else 1.188 + (cm - 60.0) * 0.0115


## How broad it looks from above, compared with its length.
static func _slimness(id: String) -> float:
	var look: Dictionary = {"pike": 0.74, "flounder": 2.0, "bream": 1.0, "salmon": 0.86, "mackerel": 0.84, "ruffe": 1.15, "goldfish": 1.2, "marsfish": 1.2, "piranha": 1.2, "eel": 0.4}
	var entry: Dictionary = Facts.Fishes.FISHES.get(id, {})
	return float(entry.get("broad", look.get(id, 0.95)))


## Room for one more: the furthest free one goes.
func _make_room() -> void:
	if fish.size() < MOST + 2:
		return
	var here: Vector3 = player.global_position.normalized()
	var worst: Fish = null
	var most := 0.0
	for one in fish:
		if one.mood == Mood.ROAM and _metres(one.dir, here) > most:
			most = _metres(one.dir, here)
			worst = one
	if worst != null:
		fish.erase(worst)


## A spot where bubbles come up, in deepish water that she can reach.
func _find_good() -> void:
	_good_left = randf_range(35.0, 60.0)
	good = Vector3.ZERO
	var here: Vector3 = player.global_position.normalized()
	for k in 24:
		var a := randf() * TAU
		var there := _beside(here, Vector2(cos(a), sin(a)) * randf_range(2.6, 9.0))
		if planet.water_depth(there) > 0.55 and beside_leaves(there, 0.35) == there:
			good = there
			break


## The deepest of some places round `dir`.
func _deep_place(dir: Vector3, metres: float) -> Vector3:
	var best := dir
	var most: float = planet.water_depth(dir)
	for k in 14:
		var a := randf() * TAU
		var there := _beside(dir, Vector2(cos(a), sin(a)) * randf_range(0.3, 1.0) * metres)
		if planet.water_depth(there) > most + 0.05:
			most = planet.water_depth(there)
			best = there
	return best


func _bubbles(delta: float) -> void:
	if good == Vector3.ZERO:
		return
	_bubble -= delta
	if _bubble <= 0.0:
		# Three or four in a row, and then a little rest.
		_bubble = randf_range(0.14, 0.4) if randf() < 0.72 else randf_range(1.0, 2.2)
		var at := _beside(good, Vector2(randfn(0.0, 0.22), randfn(0.0, 0.22)))
		marks.bubble(on_water(at), randf_range(0.09, 0.2), randf_range(0.55, 0.95))


# ------------------------------------------------------------ swimming

func _swim(one: Fish, delta: float) -> void:
	if one.mood != Mood.AWAY:
		one.fade = minf(1.0, one.fade + delta * 1.4)
	if one.mood == Mood.AIR:
		return
	if one.mood != Mood.HELD:
		if one.mood == Mood.LED:
			_be_led(one, delta)
		else:
			_roam(one, delta)
		one.speed = move_toward(one.speed, one.want, (14.0 if one.want > one.speed else 2.2) * delta)
		one.spin = lerpf(one.spin, one.turn, 1.0 - exp(-9.0 * delta))
		one.head = one.head.rotated(one.dir, one.spin * delta)
		var step := one.speed * delta / float(planet.ground_radius)
		var next := (one.dir * cos(step) + one.head * sin(step)).normalized()
		# Never up on the land.
		if planet.water_depth(next) > 0.16 or planet.water_depth(next) > planet.water_depth(one.dir):
			one.dir = next
		else:
			one.head = one.head.rotated(one.dir, PI * 0.5 * delta * 6.0)
	one.head = (one.head - one.dir * one.head.dot(one.dir)).normalized()
	one.deep = move_toward(one.deep, one.deep_goal, delta * 0.7)
	# The tail beats as fast as it swims, and rests while it glides.
	var pace := one.speed / maxf(one.long, 0.2)
	one.beat += delta * (3.0 + minf(pace * 7.0, 26.0) + one.thrash * 22.0)
	one.wag = lerpf(one.wag, clampf(0.05 + pace * 0.085, 0.05, 0.2) + one.thrash * 0.16, 1.0 - exp(-8.0 * delta))
	one.bend = lerpf(one.bend, clampf(-one.spin * 0.09, -0.4, 0.4), 1.0 - exp(-10.0 * delta))


## A fish on its own: it cruises, glides, turns, and darts off for no reason at all.
func _roam(one: Fish, delta: float) -> void:
	one.rest -= delta
	one.curious = maxf(0.0, one.curious - delta)
	one.hurry = maxf(0.0, one.hurry - delta)
	if one.leader != null and (not one.leader in fish or one.leader.mood != Mood.ROAM):
		one.leader = null
		one.rest = 0.0
	if one.rest <= 0.0:
		var luck := randf()
		one.rest = randf_range(0.7, 2.4) / one.calm
		if luck < 0.10 * one.calm:
			one.dart(randf_range(1.6, 2.4) * lerpf(0.8, 1.0, one.calm), randf_range(0.18, 0.4))
			one.wish = randf_range(-2.6, 2.6)
		elif luck < 0.42:
			one.want = randf_range(0.06, 0.2)
			one.wish = randf_range(-0.5, 0.5)
		else:
			one.want = randf_range(0.28, 0.62) * lerpf(1.0, 0.85, 1.0 - one.calm)
			one.wish = randf_range(-1.1, 1.1) * one.calm
		if randf() < 0.3:
			one.deep_goal = randf_range(0.0, 0.7)
	if one.hurry <= 0.0 and one.want > 1.0:
		one.want = 0.4
	one.turn = one.wish
	if one.legend and one.hurry <= 0.0:
		_glide(one)
		return
	if one.leader != null:
		# Beside its leader, a little late.
		var lead := one.leader
		var right := lead.head.cross(lead.dir)
		var spot := _moved(lead.dir, right * one.place.x - lead.head * one.place.y)
		var gap := _metres(one.dir, spot)
		one.turn = clampf(one.head.signed_angle_to(_toward(one.dir, spot), one.dir) * 2.4, -4.0, 4.0) * smoothstep(0.05, 0.5, gap)
		if gap < 0.5:
			one.turn += clampf(one.head.signed_angle_to(lead.head, one.dir) * 1.5, -2.0, 2.0)
		if one.hurry <= 0.0:
			one.want = clampf(lead.speed + (gap - 0.12) * 1.5, 0.05, 2.0)
	elif one.curious > 0.0 and one.look_at != Vector3.ZERO and one.hurry <= 0.0:
		one.turn = clampf(one.head.signed_angle_to(_toward(one.dir, one.look_at), one.dir) * 4.0, -4.5, 4.5)
		one.want = 0.12
	elif good != Vector3.ZERO and one.hurry <= 0.0 and _metres(one.dir, good) > 2.4 and one.fond:
		one.turn += clampf(one.head.signed_angle_to(_toward(one.dir, good), one.dir), -0.8, 0.8)
	# She wades or swims right beside it.
	var away := _metres(one.dir, player.global_position.normalized())
	if away < 1.3 and one.hurry <= 0.0 and planet.water_depth(player.global_position.normalized()) > 0.05:
		one.head = one.head.slerp(-_toward(one.dir, player.global_position.normalized()), 0.6).normalized()
		one.dart(2.2, 0.5)
	# The shore is ahead: it turns to where it is deeper.
	var feel := 0.35 + one.long * 0.6 + one.speed * 0.45
	var need: float = DEPTHS[one.size] * 0.85
	if planet.water_depth(_moved(one.dir, one.head * feel)) < need:
		var left: float = planet.water_depth(_moved(one.dir, one.head.rotated(one.dir, 0.9) * feel))
		var right: float = planet.water_depth(_moved(one.dir, one.head.rotated(one.dir, -0.9) * feel))
		if absf(left - right) < 0.02:
			left += 0.03 if one.wish >= 0.0 else -0.03
		one.turn = (4.2 if left > right else -4.2) * lerpf(1.0, 0.6, float(one.size) / 3.0)
		one.want = minf(one.want, 0.5) if one.hurry <= 0.0 else one.want
		if planet.water_depth(one.dir) < need * 0.7 and one.home != Vector3.ZERO:
			one.turn = clampf(one.head.signed_angle_to(_toward(one.dir, one.home), one.dir) * 5.0, -5.0, 5.0)
			one.want = maxf(one.want, 0.6)


## The legend: slow and heavy along its way, and then it is gone.
func _glide(one: Fish) -> void:
	if one.tour.is_empty():
		one.mood = Mood.AWAY
		one.deep_goal = 1.0
		one.want = 0.5
		one.turn = 0.0
		return
	var goal: Vector3 = one.tour[0]
	var gap := _metres(one.dir, goal)
	one.want = 0.72
	one.turn = clampf(one.head.signed_angle_to(_toward(one.dir, goal), one.dir) * 1.7, -1.5, 1.5)
	if gap < 0.55 or (gap < 1.4 and one.head.dot(_toward(one.dir, goal)) < 0.1):
		one.tour.pop_front()


## A fish that fishing.gd leads: it swims to `goal` at `pace`, and turns to `look_at` when it is there.
func _be_led(one: Fish, _delta: float) -> void:
	var gap := _metres(one.dir, one.goal)
	if gap > 0.1:
		var off := one.head.signed_angle_to(_toward(one.dir, one.goal), one.dir)
		one.turn = clampf(off * 6.0, -8.0, 8.0)
		# It slows down for a sharp turn, and as it comes near.
		one.want = one.pace * clampf(1.15 - absf(off) * 0.45, 0.25, 1.0) * clampf(gap * 2.2, 0.12, 1.0)
	else:
		one.want = 0.03
		one.turn = clampf(one.head.signed_angle_to(_toward(one.dir, one.look_at), one.dir) * 7.0, -7.0, 7.0) if one.look_at != Vector3.ZERO else 0.0


# ------------------------------------------------------------ one leaps out

func _leaps(delta: float) -> void:
	_leap -= delta
	_parties = maxf(0.0, _parties - delta)
	if _leap <= 0.0:
		_leap = randf_range(7.0, 16.0) if _parties <= 0.0 else randf_range(0.14, 0.4)
		_begin_leap()
	for k in range(_leaps_now.size() - 1, -1, -1):
		if not _live_leap(_leaps_now[k], delta):
			_end_leap(_leaps_now[k])
			_leaps_now.remove_at(k)


## One leap goes on; false when it is over.
func _live_leap(it: Leap, delta: float) -> bool:
	it.time += delta / 0.85
	if it.time < 0.0:
		return true  # it is still gathering speed below
	if it.model == null:
		it.one.mood = Mood.AIR
		it.model = Facts.model(it.one.id, it.one.cm, it.one.golden)
		add_child(it.model)
		marks.splash(on_water(it.from), clampf(it.one.long * 0.42, 0.2, 1.0))
		_sound("small_splash", it.from, -9.0, 1.25 - it.one.long * 0.2)
	if it.time >= 1.0:
		it.one.dir = it.to
		marks.splash(on_water(it.to), clampf(it.one.long * 0.5, 0.25, 1.1))
		_sound("small_splash", it.to, -7.0, 1.0 - it.one.long * 0.15)
		return false
	var up := it.from.slerp(it.to, 0.5)
	var at := on_water(it.from).lerp(on_water(it.to), it.time) + up * sin(it.time * PI) * it.high
	var ahead := (on_water(it.to) - on_water(it.from)).normalized()
	var slope := cos(it.time * PI) * 0.95
	var nose := (ahead * cos(slope) + up * sin(slope)).normalized()
	var turned := Basis.looking_at(nose, up).rotated(nose, sin(it.time * PI) * 0.7 * it.one.lean)
	it.model.global_transform = Transform3D(turned.rotated(up, sin(it.time * 19.0) * 0.16), at)
	Facts.wiggle(it.model, 4.0, delta)
	if randf() < delta * 26.0:
		marks.drop(at, ahead * 0.3 + up * 0.4, 0.018, 0.5)
	return true


func _begin_leap() -> void:
	var here: Vector3 = player.global_position.normalized()
	var list: Array[Fish] = []
	for one in fish:
		var away := _metres(one.dir, here)
		if one.mood == Mood.ROAM and not one.legend and (one.leader == null or _parties > 0.0) and not one.leaps and away > 2.2 and away < 12.0 and one.fade > 0.9:
			list.append(one)
	if list.is_empty():
		return
	var one: Fish = list.pick_random()
	var far := 0.7 + minf(one.long, 1.6) * 0.75
	var to := _moved(one.dir, one.head * (far + 0.5))
	if planet.water_depth(to) < DEPTHS[one.size] * 0.8 or beside_leaves(to, 0.1) != to:
		return
	var it := Leap.new()
	it.one = one
	it.from = _moved(one.dir, one.head * 0.5)
	it.to = to
	it.high = 0.32 + minf(one.long, 1.5) * 0.42 + (0.25 if _parties > 0.0 else 0.0)
	it.time = -0.4 if _parties <= 0.0 else -0.15
	_leaps_now.append(it)
	one.leaps = true
	one.lean = 1.0 if randf() < 0.5 else -1.0
	one.dart(2.6, 0.5)
	one.wish = 0.0
	one.rest = 0.6
	one.deep_goal = 0.0


func _end_leap(it: Leap) -> void:
	it.one.leaps = false
	if it.one.mood == Mood.AIR:
		it.one.mood = Mood.ROAM
		it.one.speed = 1.2
		it.one.want = 0.5
		it.one.deep_goal = 0.6
	if it.model != null:
		it.model.queue_free()
		it.model = null


func _end_leaps() -> void:
	for it in _leaps_now:
		_end_leap(it)
	_leaps_now.clear()


func _sound(what: String, dir: Vector3, loud: float, pitch: float) -> void:
	var away := _metres(dir, player.global_position.normalized())
	if away < 12.0:
		sounds.play(what, loud - away * 1.5, pitch * randf_range(0.92, 1.08))


# ------------------------------------------------------------ drawing

func _draw_them() -> void:
	var many := 0
	for one in fish:
		if one.fade <= 0.01 or one.mood == Mood.AIR or one.thing or many >= _batch.instance_count:
			continue
		var up := one.dir
		var right := one.head.cross(up)
		var small := lerpf(1.0, 0.82, one.deep)
		var frame := Basis(right * one.wide * small, up, -one.head * one.long * small)
		_batch.set_instance_transform(many, Transform3D(frame, on_water(up)))
		_batch.set_instance_custom_data(many, Color(one.beat, one.wag * one.long / one.wide, one.bend * one.long / one.wide, clampf(one.deep, 0.0, 1.0) + (4.0 if one.legend else (2.0 if one.golden else 0.0))))
		_batch.set_instance_color(many, Color(one.tint.r, one.tint.g, one.tint.b, clampf(one.fade, 0.0, 1.0)))
		many += 1
	_batch.visible_instance_count = many


## Little stars come up from the golden ones.
func _glitter(delta: float) -> void:
	_sparkle -= delta
	if _sparkle > 0.0:
		return
	_sparkle = 0.3
	for one in fish:
		if one.golden and one.fade > 0.5 and one.mood != Mood.AIR and one.mood != Mood.HELD:
			marks.stars(on_water(_moved(one.dir, one.head * randf_range(-0.4, 0.4) * one.long)) + one.dir * 0.04, 1, Marks.GOLDEN, 0.4, 0.045, 0.7)


## The place on the surface in this direction, with the waves of the sea.
func on_water(dir: Vector3) -> Vector3:
	return dir * (float(planet.water_level) + 0.015 + float(planet.swell(dir)))


func _metres(a: Vector3, b: Vector3) -> float:
	return a.angle_to(b) * float(planet.ground_radius)


func _moved(dir: Vector3, by: Vector3) -> Vector3:
	return (dir + by / float(planet.ground_radius)).normalized()


func _beside(dir: Vector3, by: Vector2) -> Vector3:
	var side := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	return _moved(dir, side * by.x + side.cross(dir) * by.y)


static func _toward(from: Vector3, to: Vector3) -> Vector3:
	var way := to - from * to.dot(from)
	if way.length() < 0.00001:
		return from.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	return way.normalized()


func _any_way(dir: Vector3) -> Vector3:
	return dir.cross(Vector3(0.31, 0.2, 0.93)).normalized().rotated(dir, randf() * TAU)


## The outline of a fish from above, one metre long (nose at z = -0.5), its body 0.3 wide:
## a round head, a round belly, two side fins, the thin root of the tail and the tail. UV.x
## is 0 at the edge and 1 along the middle.
static func _shape() -> ArrayMesh:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := [[-0.5, 0.0], [-0.492, 0.03], [-0.47, 0.062], [-0.43, 0.094], [-0.37, 0.124], [-0.29, 0.146], [-0.19, 0.154], [-0.08, 0.146], [0.03, 0.12], [0.13, 0.086],
			[0.21, 0.056], [0.27, 0.04], [0.31, 0.043], [0.355, 0.07], [0.41, 0.108], [0.46, 0.134], [0.5, 0.142]]
	var count := 0
	for row: Array in body:
		var z: float = row[0]
		var wide: float = row[1]
		for x: float in [-wide, 0.0, wide]:
			# (The tail is forked: its middle ends sooner.)
			var back := z - (0.085 * smoothstep(0.36, 0.5, z) if x == 0.0 else 0.0)
			sheet.set_uv(Vector2(1.0 if x == 0.0 else 0.0, 0.0))
			sheet.set_normal(Vector3.UP)
			sheet.add_vertex(Vector3(x, 0.0, back))
		count += 1
	for r in count - 1:
		var a := r * 3
		for k in 2:
			for i in [a + k, a + k + 3, a + k + 1, a + k + 1, a + k + 3, a + k + 4]:
				sheet.add_index(i)
	# The side fins, swept back, round at their ends.
	var first := count * 3
	for side: float in [-1.0, 1.0]:
		for corner: Array in [[0.1, -0.24, 1.0], [0.1, -0.11, 0.7], [0.175, -0.06, 0.0], [0.215, -0.075, 0.0], [0.222, -0.115, 0.0], [0.195, -0.18, 0.0], [0.14, -0.27, 0.0]]:
			sheet.set_uv(Vector2(corner[2], 0.0))
			sheet.set_normal(Vector3.UP)
			sheet.add_vertex(Vector3(float(corner[0]) * side, 0.0, corner[1]))
		for i in [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5, 0, 5, 6]:
			sheet.add_index(first + i)
		first += 7
	return sheet.commit()


# ------------------------------------------------------------ one of them

class Fish:
	var id := "fish"
	var cm := 20.0
	## Which of the four sizes of shadow: 0 small, 1 middle, 2 big, 3 huge.
	var size := 0
	var golden := false
	## The legend of the water: `tint` is the colour of its lights, `tour` where it swims.
	var legend := false
	var tint := Color.WHITE
	var tour: Array = []
	## Not a fish at all, but something that lies at the bottom.
	var thing := false
	## It is about to leap, or in the air.
	var leaps := false
	var long := 0.5
	var wide := 0.5
	var mood := Mood.ROAM
	## Where it is and which way it swims.
	var dir := Vector3.UP
	var head := Vector3.FORWARD
	var speed := 0.3
	var want := 0.3
	var spin := 0.0
	var turn := 0.0
	var deep := 0.5
	var deep_goal := 0.4
	var fade := 0.0
	var beat := 0.0
	var wag := 0.05
	var bend := 0.0
	## 0 to 1: it thrashes about.
	var thrash := 0.0
	var calm := 1.0
	var rest := 0.0
	var wish := 0.0
	var hurry := 0.0
	var curious := 0.0
	var fond := randf() < 0.45
	var lean := 1.0
	var home := Vector3.ZERO
	var leader: Fish
	var place := Vector2.ZERO
	## While it is led.
	var goal := Vector3.UP
	var pace := 0.8
	var look_at := Vector3.ZERO

	func dart(fast: float, seconds: float) -> void:
		want = fast
		speed = maxf(speed, fast * 0.7)
		hurry = seconds


## One fish on its way through the air.
class Leap:
	var one: Fish
	var model: Node3D
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var time := 0.0
	var high := 0.7
