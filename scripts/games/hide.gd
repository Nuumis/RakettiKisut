extends Node3D
## Hide-and-seek with four kittens: Hippu, Tahvo, Pilke and Nipsu. They play round an old
## tree in the village, at the edge of the spruces and at the farm: wherever she is, they are at the
## nearest. She leans on the tree with her eyes shut while they run; then she looks for them,
## behind whatever stands there and in the barrel, the heap of leaves and under the blanket. The next time it
## is her turn to hide, and Hippu looks for her.
##
## Now and then one is right above her head in the hollow of the tree she counted at, the blanket tiptoes away
## when she looks elsewhere, and dry leaves make a nose tickle.
##
## The hiding places are found when the game begins: behind anything that world.note_thing()
## was told of, if it really covers the kitten from the tree.

const Pal := preload("res://scripts/pal.gd")
const Clay := preload("res://scripts/clay.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Style := preload("res://scripts/ui_style.gd")
const Patch := preload("res://scripts/games/patch.gd")
const Stance := preload("res://scripts/games/stance.gd")
const Spot := preload("res://scripts/games/spot.gd")
const FieldCat := preload("res://scripts/games/field_cat.gd")
const Noises := preload("res://scripts/games/noises.gd")
const ScorePop := preload("res://scripts/games/score_pop.gd")
const Confetti := preload("res://scripts/games/confetti.gd")
const Props := preload("res://scripts/props.gd")
const LIDS := preload("res://shaders/game_lids.gdshader")

const NAMES := ["Hippu", "Tahvo", "Pilke", "Nipsu"]
const FAR := 12.0
## What stands round each tree besides, to hide behind.
const BEHIND := [["crates", "hay_bale:round", "barrels"], [], ["hay_bale:round", "wagon:hay", "hay_bales"]]
const COUNTS := 0.46
## How high the kitten sits in the hollow of the tree: only its ears show; and when it peeps.
const HOLLOW := [0.86, 1.13]


## A place with a tree to count at.
class Yard:
	var ground: Patch
	var tree: Node3D
	var boxes: Array = []


## A barrel, a heap of leaves or a blanket: something to look into.
class Box:
	extends Node3D
	var kind := ""
	var at := Vector2.ZERO
	var lid: Node3D
	var spot: Marker3D
	var full := false
	var open_time := -1.0
	var shiver := 9.0
	# The blanket walks: from here, to there.
	var home := Vector2.ZERO
	var goal := Vector2.INF
	var steps := 0.0
	var walks := false


## Set before it is added.
var world
var games

var yards: Array[Yard] = []
var yard: Yard
var cats: Array = []          # FieldCat
## "rest", "leans", "counts", "seeks", "all", "his_count", "hunts", "ends"
var phase := "rest"
var stance: Stance
## Whose turn it is to hide next.
var hers := false
var found := 0

var _t := 0.0
var _hides: Array = []        # for each kitten: {"at", "box", "from", "found", "peek", "hint", "jump"}
var _trail: Array[Vector2] = []
var _lids: ColorRect
var _screen: CanvasLayer
var _number: Label
var _counted := 0
var _shot := Transform3D.IDENTITY
var _wanted := Transform3D.IDENTITY
var _visits: Array = []
var _visit := 0
var _looks := 0.0
var _still := 0.0
var _searched := 0.0         # seconds since she last found one
var _crouched := false
var _start_spot: Marker3D
var _beside := 0.0
var _moves := 0.0
var _places: Array = []


func _ready() -> void:
	stance = Stance.new()
	stance.world = world
	stance.may_turn = false
	stance.may_leave = false
	stance.gone.connect(_quit)
	add_child(stance)
	_start_spot = Spot.new()
	_start_spot.near = 1.9
	_start_spot.may = func() -> bool: return phase == "rest"
	_start_spot.used.connect(begin)
	add_child(_start_spot)
	_screen = CanvasLayer.new()
	_screen.layer = 6
	_screen.visible = false
	add_child(_screen)
	_lids = ColorRect.new()
	_lids.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = LIDS
	_lids.material = paint
	_screen.add_child(_lids)
	_number = Label.new()
	_number.set_anchors_preset(Control.PRESET_FULL_RECT)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.add_theme_font_override("font", Style.NAME)
	_number.add_theme_font_size_override("font_size", 190)
	_number.add_theme_color_override("font_color", Pal.CREAM[0])
	_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_number)
	_places = [
		[world.village(Vector2(-24.5, 2.0)), world.village(Vector2(-18.0, 5.0))],  # (kyla: the cafe is where it was; here, behind the furniture shop, is room)
		[world.village(world.SPRUCES_AT + Vector2(1.5, 15.0)), world.village(world.SPRUCES_AT + Vector2(1.5, 24.0))],
		[world.village(world.FARM_AT + Vector2(9.0, -9.0)), world.village(world.FARM_AT + Vector2(16.0, -16.0))],
	]


## The trees are put up when everything else stands, so that they find room between it.
func _build() -> void:
	for place: Array in _places:
		var one := Yard.new()
		one.ground = Patch.new()
		one.ground.lay(world, _room(place[0], 1.3), place[1])
		add_child(one.ground)
		one.tree = _put(one.ground, "game_hide_tree", Vector2.ZERO, Vector2(0.0, -4.0), 0.42, 1.2)
		one.tree.name = "HideTree"
		_furnish(one, BEHIND[yards.size()])
		var turn := randf() * TAU
		for k in 3:
			var kind: String = ["barrel", "leaves", "blanket"][k]
			var at := one.ground.where(_room(one.ground.dir(Vector2.from_angle(turn + k * TAU / 3.0) * (5.2 + k * 1.1)), 1.0) * 60.0)
			one.boxes.append(_box(one, kind, at))
		yards.append(one)
		world.horizon.watch(one.ground, one.ground.dir(Vector2.ZERO), 9.0, 1.7, true)
	for k in NAMES.size():
		var cat := FieldCat.new()
		Cast.dress(cat, Cast.named(NAMES[k]))
		cat.name = NAMES[k]
		cat.voice = NAMES[k]
		cat.watching = true
		add_child(cat)
		cats.append(cat)
	_move_to(yards[0])


## Things a kitten fits behind, where the place itself has few: goods for the train, hay of the farm.
func _furnish(one: Yard, things: Array) -> void:
	if things.is_empty():
		return
	var set_out := Props.start(world)
	for k in things.size():
		var wide: float = Props.radius(things[k])
		var near := one.ground.dir(Vector2.from_angle(0.5 + k * TAU / things.size()) * (6.0 + 1.1 * (k % 2)))
		set_out.put(things[k], _room(near, wide + 0.35), one.ground.dir(Vector2.ZERO), {"turn": 14.0 - 22.0 * (k % 3)})
	set_out.finish()


## The nearest place round there where something may stand: `wide` metres free round it.
func _room(near: Vector3, wide: float) -> Vector3:
	var try := Patch.new()
	try.lay(world, near, (near + Vector3(0.01, 0.02, 0.013)).normalized())
	var best := near
	for k in 160:
		var here := try.dir(Vector2.from_angle(k * 2.399) * 0.55 * sqrt(float(k)))
		var good: bool = world.is_open(here, wide) and not world.is_taken(here)
		for a in 6:
			good = good and not world.is_taken(try.dir(try.where(here * 60.0) + Vector2.from_angle(a * TAU / 6.0) * wide * 0.8))
		if good:
			best = here
			break
	try.free()
	return best


func _put(ground: Patch, model: String, at: Vector2, ahead: Vector2, wide: float, high: float) -> Node3D:
	var node := Node3D.new()
	Clay.still(node, model)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = wide
	round_.height = high
	shape.shape = round_
	shape.position.y = high * 0.5
	body.add_child(shape)
	node.add_child(body)
	ground.stand_at(node, at, ahead)
	world.note_thing(ground.dir(at), wide + 0.4)
	return node


func _box(one: Yard, kind: String, at: Vector2) -> Box:
	var box := Box.new()
	box.kind = kind
	box.at = at
	box.home = at
	var model: String = {"barrel": "game_hide_barrel", "leaves": "game_leaf_heap", "blanket": "game_hide_blanket"}[kind]
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 0.36 if kind == "barrel" else 0.46
	round_.height = 0.66 if kind == "barrel" else 0.42
	shape.shape = round_
	shape.position.y = round_.height * 0.5
	body.add_child(shape)
	box.add_child(body)
	if kind == "barrel":
		Clay.still(box, model)
		box.lid = Node3D.new()
		Clay.still(box.lid, "game_hide_lid")
		box.lid.position.y = 0.635
	else:
		box.lid = Node3D.new()
		Clay.still(box.lid, model)
	box.add_child(box.lid)
	one.ground.stand_at(box, at, Vector2.ZERO)
	box.spot = Spot.new()
	box.spot.line = "[E]  Kurkista"
	box.spot.near = 1.25
	box.spot.may = func() -> bool: return yard == one and phase in ["rest", "seeks"] and box.open_time < 0.0
	box.spot.used.connect(func() -> void: _open(box))
	box.add_child(box.spot)
	box.spot.position.y = 0.45
	world.note_thing(one.ground.dir(at), 0.8)
	return box


func _go(what: String) -> void:
	phase = what
	_t = 0.0


# ------------------------------------------------------------ where they are

func _ring(k: int) -> Vector2:
	return Vector2.from_angle(-PI * 0.5 + (k - 1.5) * 0.62) * (1.45 + 0.2 * (k % 2))


func _move_to(to: Yard) -> void:
	yard = to
	for k in cats.size():
		var cat: FieldCat = cats[k]
		cat.ground = yard.ground
		cat.at = _ring(k)
		cat.way = Vector2(0.0, -1.0)
		cat.sitting = true
		cat.visible = true
		cat.settle(0.016)
	_start_spot.global_position = yard.ground.spot(Vector2(0.0, -0.55), 0.5)
	_say_line()


func _say_line() -> void:
	_start_spot.line = "[E]  Mene piiloon" if hers else "[E]  Leiki piilosta"


# ------------------------------------------------------------ she counts

func begin() -> void:
	if hers:
		_begin_hiding()
		return
	stance.start(yard.ground.frame(Vector2(0.0, -0.62), Vector2(0.0, 2.0)))
	stance.line = ""
	world.player.girl.pose_as(_lean, 0.3)
	_shot = world.player.rig.camera.global_transform
	var from := yard.ground.spot(Vector2(1.7, -3.1), 1.45)
	_wanted = Transform3D(Basis(), from).looking_at(yard.ground.spot(Vector2(-0.2, -0.3), 0.55), from.normalized())
	world.player.rig.show_from(func() -> Transform3D: return _shot, 0.4)
	_go("leans")
	_find_places()
	if games.count("hide", "rounds") > 1 and randf() < 0.45:
		# One is right above her head, in the hollow of the tree.
		for one: Dictionary in _hides:
			if one.box == null:
				one.at = Vector2.ZERO
				one.from = Vector2.ZERO
				one.top = true
				break
	found = 0
	for k in cats.size():
		(cats[k] as FieldCat).sitting = false
		Noises.at(world, cats[k].global_position, "giggle", -8.0, 1.0 + 0.1 * k)


func _lean(_t2: float, _girl: Node3D) -> Dictionary:
	var peeps := 0.05 * sin(_t * 3.0)
	return {"pose": [0.05, -0.05, 0.05, 0.05, 1.75, 1.75, 0.30, 0.30, 1.75, 1.75, 0.07, -0.24], "up": 0.0, "head": Vector3(-0.34, peeps, 0.0), "eyes": 0.0}


## Four different places: in the boxes, and behind things that hide a kitten from the tree.
func _find_places() -> void:
	var ground := yard.ground
	var free: Array = []
	var space := world.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var eye := ground.spot(Vector2(0.0, -0.75), 0.75)
	var seen := {}
	var reach := FAR + 2.0
	var middle := ground.middle * 60.0
	var cell := int(ceil(reach / world.CELL))
	var home := Vector3i((middle / world.CELL).floor())
	for x in range(-cell, cell + 1):
		for y in range(-cell, cell + 1):
			for z in range(-cell, cell + 1):
				for thing: Array in world._cells.get(home + Vector3i(x, y, z), []):
					var at := ground.where((thing[0] as Vector3) * 60.0)
					var key := Vector2i(at.round())
					if at.length() < 3.0 or at.length() > FAR or seen.has(key):
						continue
					seen[key] = true
					var size := acos(minf(1.0, float(thing[1]))) * 60.0
					var spot := _behind(space, eye, at, size)
					if spot != Vector2.INF:
						free.append(spot)
	free.shuffle()
	var chosen: Array[Vector2] = []
	for at: Vector2 in free:
		if chosen.size() >= 4:
			break
		if chosen.all(func(o: Vector2) -> bool: return o.distance_to(at) > 2.4) and yard.boxes.all(func(b: Box) -> bool: return b.at.distance_to(at) > 1.0):
			chosen.append(at)
	var boxes := yard.boxes.duplicate()
	boxes.shuffle()
	for box: Box in yard.boxes:
		box.full = false
	# One or two in the boxes, the others behind things (or all three boxes if there is nothing).
	var in_boxes := maxi(randi_range(1, 2), 4 - chosen.size())
	_hides.clear()
	for k in 4:
		if k < in_boxes and k < boxes.size():
			boxes[k].full = true
			_hides.append({"at": boxes[k].at, "box": boxes[k]})
		elif k >= in_boxes and k - in_boxes < chosen.size():  # (metsat: with nothing to hide behind there was no place -1)
			_hides.append({"at": chosen[k - in_boxes], "box": null})
		else:
			_hides.append({"at": Vector2.from_angle(k * 2.0 + 0.6) * 7.5, "box": null})
	_hides.shuffle()
	for one: Dictionary in _hides:
		one.merge({"found": false, "peek": randf_range(1.0, 3.0), "hint": randf_range(5.0, 12.0), "jump": -1.0, "from": one.at})


## A place where a kitten fits and that something covers from the tree.
func _behind(space: PhysicsDirectSpaceState3D, eye: Vector3, at: Vector2, size: float) -> Vector2:
	var ground := yard.ground
	var away := at.normalized()
	var ball := SphereShape3D.new()
	ball.radius = 0.24
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.collision_mask = 5
	for k: float in [0.35, 0.55, 0.75, 1.0]:
		var here := at + away * (size * k + 0.12)
		var dir := ground.dir(here)
		if world.planet.bank_distance(dir) < 0.5 or world.planet.track_distance(dir) < 2.6:
			return Vector2.INF
		ask.transform = Transform3D(Basis(), ground.spot(here, 0.40))
		if not space.intersect_shape(ask, 1).is_empty():
			continue
		var hid := true
		for lift: float in [0.12, 0.36]:
			hid = hid and not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, ground.spot(here, lift), 5)).is_empty()
		if hid and _can_reach(space, here):
			return here
	return Vector2.INF


## She can come there: nothing over it (a porch, a stair), and room for her beside it.
func _can_reach(space: PhysicsDirectSpaceState3D, here: Vector2) -> bool:
	var ground := yard.ground
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(ground.spot(here, 0.2), ground.spot(here, 1.7), 5)).is_empty():
		return false
	var ball := SphereShape3D.new()
	ball.radius = 0.36
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.collision_mask = 5
	var away := here.normalized()
	for side: Vector2 in [away.orthogonal(), -away.orthogonal(), away]:
		var free := true
		for far: float in [0.9, 1.9]:
			ask.transform = Transform3D(Basis(), ground.spot(here + side * far, 0.75))
			free = free and space.intersect_shape(ask, 1).is_empty() and world.planet.bank_distance(ground.dir(here + side * far)) > 0.3
		if free:
			return true
	return false


# ------------------------------------------------------------ every step

func _physics_process(delta: float) -> void:
	if yards.is_empty():
		_moves += delta
		if _moves > 0.4:
			_build()
		return
	_t += delta
	var player: CharacterBody3D = world.player
	var her := yard.ground.where(player.global_position)
	match phase:
		"rest":
			_rest(delta, her)
		"leans":
			_run_off(delta)
			if _t > 0.95:
				_screen.visible = true
				_counted = 0
				_go("counts")
		"counts":
			_run_off(delta)
			_count()
		"seeks":
			_seek(delta, her)
		"all":
			_all_found(delta, her)
		"his_count", "hunts", "ends":
			_hunt(delta, her)
	for box: Box in yard.boxes:
		_mind_box(box, delta)


func _process(delta: float) -> void:
	if stance.on:
		_shot = _shot.interpolate_with(_wanted, 1.0 - exp(-4.0 * delta))


func _rest(delta: float, her: Vector2) -> void:
	var player: CharacterBody3D = world.player
	_moves -= delta
	if _moves < 0.0:
		_moves = 1.0
		if her.length() > 26.0:
			for one: Yard in yards:
				if one != yard and one.ground.where(player.global_position).length() < 24.0:
					_move_to(one)
					return
	if her.length() > 30.0:
		return
	for k in cats.size():
		var cat: FieldCat = cats[k]
		cat.watch_point = player.global_position + player.global_position.normalized() * 0.65
		if cat.come(_ring(k), 2.6, delta, 0.12):
			cat.linger(delta, her, 0.8)
			if k == 0 and her.length() < 5.0 and her.length() > 2.0 and not cat.is_busy() and fmod(_t, 7.0) < delta:
				cat.play("wave", 0.15)
		_keep_out(cat)
		cat.settle(delta)
	for box: Box in yard.boxes:
		if box.at.distance_to(box.home) > 0.1:
			_tiptoe(box, delta, her, false)
		else:
			box.walks = false


## While she shuts her eyes they run, each to its place.
func _run_off(delta: float) -> void:
	for k in cats.size():
		var cat: FieldCat = cats[k]
		var to: Vector2 = _hides[k].at
		cat.come(to, 5.2, delta, 0.1)
		_keep_out(cat)
		cat.settle(delta)


func _count() -> void:
	# The lids close, ten numbers, and they open again.
	var shut := smoothstep(0.0, 0.35, _t) - smoothstep(0.35 + COUNTS * 10.4, 0.8 + COUNTS * 10.4, _t)
	(_lids.material as ShaderMaterial).set_shader_parameter("shut", shut)
	var now := clampi(int((_t - 0.35) / COUNTS) + 1, 0, 10) if _t > 0.35 else 0
	if now != _counted and now > 0:
		_counted = now
		_number.text = str(now)
		Noises.play("mallet", -8.0, 0.75 if now < 10 else 1.5)
		var player: CharacterBody3D = world.player
		var side := Vector2.from_angle(now * 2.2) * 2.6
		if now % 3 == 1 and now < 9:
			Noises.at(world, yard.ground.spot(side + Vector2(0.0, -1.0), 0.5), "giggle", -4.0, 1.0 + 0.06 * now)
		elif now < 9:
			for step in 3:
				get_tree().create_timer(step * 0.11).timeout.connect(func() -> void:
					if is_instance_valid(player):
						Noises.at(world, yard.ground.spot(side * (1.0 + step * 0.35), 0.1), "hop", -5.0, 1.3))
	var beat := fposmod(_t - 0.35, COUNTS) / COUNTS
	_number.pivot_offset = _number.size * 0.5
	_number.scale = Vector2.ONE * (1.0 + 0.22 * exp(-beat * 9.0))
	_number.modulate.a = (1.0 - smoothstep(0.75, 1.0, beat)) if _counted > 0 and _t < 0.35 + COUNTS * 10.0 else 0.0
	if _t > 0.3 + COUNTS * 6.0:
		# (In the dark they get there in time, however far it is.)
		for k in cats.size():
			_settle_in(k)
	if _t > 0.85 + COUNTS * 10.4:
		_screen.visible = false
		stance.stop()
		_trail.clear()
		_searched = 0.0
		_go("seeks")


func _settle_in(k: int) -> void:
	var cat: FieldCat = cats[k]
	var one: Dictionary = _hides[k]
	cat.at = one.at
	cat.going = Vector2.ZERO
	cat.way = -(one.at as Vector2).normalized() if one.at != Vector2.ZERO else Vector2(0.3, -1.0).normalized()
	cat.visible = one.box == null
	cat.sitting = false
	if one.has("top"):
		cat.air = Transform3D(Basis(), Vector3(0.0, HOLLOW[0], 0.0))
		cat.settle(0.016)


## Something else took her away while she counted.
func _quit() -> void:
	if phase in ["leans", "counts"]:
		_screen.visible = false
		_everybody_out()
		_go("rest")


func _everybody_out() -> void:
	for box: Box in yard.boxes:
		box.full = false
	for cat: FieldCat in cats:
		cat.visible = true
		cat.air = Transform3D.IDENTITY
		cat.leaping = 0.0
		cat.size = 1.0


# ------------------------------------------------------------ she looks for them

func _seek(delta: float, her: Vector2) -> void:
	if her.length() > 24.0 or _t > 240.0:
		# She has gone away: they come out by themselves.
		_everybody_out()
		_go("rest")
		return
	if _trail.is_empty() or _trail[-1].distance_to(her) > 0.25:
		_trail.append(her)
		if _trail.size() > 40:
			_trail.pop_front()
	var place := 0
	_searched += delta
	for k in cats.size():
		var cat: FieldCat = cats[k]
		var one: Dictionary = _hides[k]
		var away: float = her.distance_to(cat.at)
		cat.watch_point = world.player.global_position + world.player.global_position.normalized() * 0.65
		if one.found:
			_come_along(cat, one, place, delta, her)
			place += 1
			continue
		one.hint -= delta
		var lost := _searched > 11.0
		if (away < 7.5 or lost) and one.hint < 0.0:
			# A giggle from there: warmer, warmer.
			one.hint = randf_range(3.2, 6.0) if away < 4.0 else randf_range(6.0, 9.0)
			var itches: bool = one.box != null and one.box.kind == "leaves"
			Noises.at(world, yard.ground.spot(cat.at, 0.3), "sneeze" if itches else "giggle", -3.0 if itches else -5.0, 0.95 + 0.11 * k)
			if itches:
				var box: Box = one.box
				get_tree().create_timer(0.5).timeout.connect(func() -> void:
					if is_instance_valid(box):
						box.shiver = 0.0
						_leaves(box))
			elif one.box != null:
				one.box.shiver = 0.0
		if one.box != null:
			if one.box.kind == "blanket":
				_tiptoe(one.box, delta, her, true)
				one.at = one.box.at
				one.from = one.at
				cat.at = one.at
			continue
		if one.has("top"):
			_in_the_hollow(k, one, delta, her)
			continue
		# It cannot help peeping out from behind there.
		one.peek += delta
		var out := smoothstep(1.6, 1.95, one.peek) * (1.0 - smoothstep(3.6, 3.85, one.peek))
		# When she has looked for long they cannot keep still at all: they hop to see where she is.
		if lost and out > 0.9:
			cat.air.origin.y = 0.42 * absf(sin(one.peek * 5.0))
			cat.leaping = 0.6
		else:
			cat.air = Transform3D.IDENTITY
			cat.leaping = 0.0
		if one.peek > 4.6:
			one.peek = randf_range(0.0, 1.5)
		var side := (one.from as Vector2).normalized().orthogonal() * (1.0 if k % 2 == 0 else -1.0)
		var to: Vector2 = one.from + side * 0.40 * out
		cat.going = (to - cat.at) / maxf(delta, 0.001) * 0.4
		cat.at = to
		cat.face(her, delta)
		cat.settle(delta)
		if away < 1.35 or away < 2.6 and out > 0.6 and _sees(her, cat.at):
			_find(k)


## It sits above the place where she counted, and sees her go. When she has been away and comes back, it is found.
func _in_the_hollow(k: int, one: Dictionary, delta: float, her: Vector2) -> void:
	var cat: FieldCat = cats[k]
	one.peek += delta
	if her.length() > 3.2:
		one.away = true
	var out := smoothstep(1.6, 1.9, one.peek) * (1.0 - smoothstep(3.6, 3.8, one.peek))
	if one.peek > 4.4 or her.length() < 1.6 and not one.has("away"):
		one.peek = 0.6
		out = 0.0
	cat.at = Vector2.ZERO
	cat.going = Vector2.ZERO
	cat.leaping = 0.0
	cat.air = Transform3D(Basis(), Vector3(0.0, lerpf(HOLLOW[0], HOLLOW[1], out) + 0.02 * out * sin(_t * 9.0), 0.0))
	cat.face(her, delta)
	cat.settle(delta)
	if one.has("away") and (her.length() < 1.7 or her.length() < 2.8 and out > 0.6):
		_find(k)


## The blanket goes a few steps on tiptoe while she is not looking, or is far off. As soon as she
## turns round it is a blanket again. (What she looks at counts, not the camera: so one may see it happen behind her back.)
func _tiptoe(box: Box, delta: float, her: Vector2, plays: bool) -> void:
	var player: CharacterBody3D = world.player
	var to := box.global_position - player.global_position
	var watched := to.length() < 8.0 and to.normalized().dot(player.facing) > 0.45
	var away := her.distance_to(box.at)
	box.walks = false
	if box.open_time >= 0.0 or away < 1.7 or plays and (watched or away > 16.0 or games.noted("hide", "rounds") < 2.0):
		return
	if box.goal == Vector2.INF or box.at.distance_to(box.goal) < 0.08:
		box.goal = box.home
		if plays:
			var there := box.home + Vector2.from_angle(randf() * TAU) * randf_range(1.0, 2.4)
			if world.may_walk(yard.ground.dir(there)) and _sees(box.at + (there - box.at).normalized() * 0.6, there, 0.3, 0.3):
				box.goal = there
		if box.at.distance_to(box.goal) < 0.08:
			return
	box.walks = true
	var before := box.steps
	box.steps += delta
	var way := (box.goal - box.at).normalized()
	# (In little hops: hop, hop, stop.)
	var hop := fmod(box.steps, 0.34) / 0.34
	if fmod(before, 0.34) > fmod(box.steps, 0.34):
		Noises.at(world, box.global_position, "hop", -13.0, 1.5)
	box.at += way * 1.5 * delta * sin(PI * hop)
	box.global_transform = yard.ground.frame(box.at, box.at + way)


## Nothing stands between the two places.
func _sees(a: Vector2, b: Vector2, up_a := 0.7, up_b := 0.35) -> bool:
	var space := world.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(yard.ground.spot(a, up_a), yard.ground.spot(b, up_b), 5)).is_empty()


func _find(k: int) -> void:
	var one: Dictionary = _hides[k]
	var cat: FieldCat = cats[k]
	one.found = true
	one.jump = 0.0
	one.from = cat.at
	found += 1
	_searched = 0.0
	cat.air = Transform3D.IDENTITY
	games.count("hide", "found")
	cat.visible = true
	cat.sitting = false
	Noises.at(world, cat.global_position, "giggle", 0.0, 1.15)
	Noises.play("mallet", -5.0, pow(2.0, [0, 4, 7, 12][found - 1] / 12.0))
	var up: Vector3 = yard.ground.dir(cat.at)
	Puffs.stars(self, yard.ground.spot(cat.at, 0.6), up)
	if found == 4:
		_go("all")


## Out it jumps, and then it runs behind her to look for the others.
func _come_along(cat: FieldCat, one: Dictionary, place: int, delta: float, her: Vector2) -> void:
	if one.jump >= 0.0:
		one.jump += delta
		var k := clampf(one.jump / 0.55, 0.0, 1.0)
		var land: Vector2 = one.from + (her - one.from).normalized() * minf(0.85, maxf(0.0, her.distance_to(one.from) - 0.55))
		if one.box == null:
			land = (one.from as Vector2).lerp(land, 0.6)
		cat.at = (one.from as Vector2).lerp(land, k)
		cat.going = Vector2.ZERO
		cat.air = Transform3D(Basis(Vector3.RIGHT, 0.5 * cos(PI * k) * sin(PI * k)), Vector3(0.0, (2.6 if one.box != null else 1.7) * k * (1.0 - k), 0.0))
		if one.has("top"):
			cat.air.origin.y = 0.9 * k * (1.0 - k) + HOLLOW[1] * (1.0 - k * k)
		cat.leaping = sin(PI * k)
		cat.size = lerpf(0.75, 1.0, k) if one.box != null else 1.0
		cat.face(her, delta)
		if k >= 1.0 and one.jump - delta < 0.55:
			cat.air = Transform3D.IDENTITY
			cat.leaping = 0.0
			cat.play("cheer", 0.12)
		if one.jump > 1.7:
			one.jump = -1.0
			cat.play("", 0.2)
		cat.settle(delta)
		return
	# Along the way she went, one behind the other.
	var back := mini(_trail.size() - 1, 3 + place * 3)
	var goal := _trail[_trail.size() - 1 - back] if _trail.size() > back and back >= 0 else her
	if cat.at.distance_to(her) < 0.75 + place * 0.55 and cat.at.distance_to(goal) < 1.0 or not cat.come(goal, 4.2, delta, 0.25) and false:
		cat.stay(delta)
		cat.face(her, delta, 0.5)
	_keep_out(cat)
	cat.settle(delta)


func _open(box: Box) -> void:
	box.open_time = 0.0
	Noises.at(world, box.global_position, {"barrel": "clack", "leaves": "swish", "blanket": "swish"}[box.kind], -3.0, 0.9)
	if box.kind == "leaves":
		_leaves(box)
	box.walks = false
	if phase != "seeks" or not box.full:
		Noises.at(world, box.global_position, "pebble", -14.0, 0.7)
		return
	for k in _hides.size():
		if _hides[k].box == box and not _hides[k].found:
			box.full = false
			_find(k)


func _leaves(box: Box) -> void:
	for k in 9:
		var a := k * TAU / 9.0
		var way := (box.global_basis * Vector3(cos(a), 1.7, sin(a))).normalized()
		Puffs.one(self, box.global_position + way * 0.35, way * 0.8, 0.05)


## Its lid flies up and falls back; now and then it shivers when somebody is inside.
func _mind_box(box: Box, delta: float) -> void:
	box.shiver += delta
	var rest := 0.635 if box.kind == "barrel" else 0.0
	var turn := 0.0
	var up := 0.0
	var squash := 0.0
	if box.open_time >= 0.0:
		box.open_time += delta
		var t := box.open_time
		if box.kind == "barrel":
			up = 0.72 * sin(PI * clampf(t / 0.62, 0.0, 1.0)) + 0.06 * sin(PI * clampf((t - 0.62) / 0.16, 0.0, 1.0))
			turn = sin(PI * clampf(t / 0.62, 0.0, 1.0)) * 1.1
			if t >= 0.62 and t - delta < 0.62:
				Noises.at(world, box.global_position, "clack", -7.0, 0.7)
		else:
			squash = 0.42 * exp(-t * 4.0) * sin(t * 15.0)
		if t > 1.3:
			box.open_time = -1.0
	elif box.shiver < 0.7:
		var k := 1.0 - box.shiver / 0.7
		up = 0.035 * k * absf(sin(box.shiver * 26.0)) if box.kind == "barrel" else 0.0
		turn = 0.10 * k * sin(box.shiver * 31.0) if box.kind == "barrel" else 0.0
		squash = 0.10 * k * sin(box.shiver * 28.0)
	if box.walks:
		var hop := sin(PI * fmod(box.steps, 0.34) / 0.34)
		up = 0.07 * hop
		squash = 0.16 * hop - 0.05
		turn = 0.10 * sin(PI * box.steps / 0.34)
	box.lid.transform = Transform3D(Basis(Vector3.BACK, turn), Vector3(0.0, rest + up, 0.0))
	if box.kind != "barrel":
		box.lid.scale = Vector3(1.0 - squash * 0.4, 1.0 + squash, 1.0 - squash * 0.4)


## All four: they dance round her.
func _all_found(delta: float, her: Vector2) -> void:
	for k in cats.size():
		var cat: FieldCat = cats[k]
		var one: Dictionary = _hides[k]
		if one.jump >= 0.0 and one.jump < 0.7:
			_come_along(cat, one, k, delta, her)
			continue
		var to := her + Vector2.from_angle(k * TAU / 4.0 + _t * 1.4) * 1.05
		if _t < 3.2:
			cat.come(to, 3.6, delta, 0.05)
		else:
			cat.stay(delta)
			cat.face(her, delta)
			if not cat.is_busy() and _t < 3.4:
				cat.play("cheer", 0.12)
		_keep_out(cat)
		cat.settle(delta)
	if _t > 0.7 and _t - delta <= 0.7:
		world.player.girl.celebrate()
		Noises.play("cheer", -7.0, 1.15)
		Confetti.burst(world, world.player.global_position + world.player.global_position.normalized() * 1.6, 36)
	if _t > 1.6 and _t - delta <= 1.6:
		games.reward("hide", 4)
	if _t > 4.8:
		games.won("hide")
		hers = true
		_say_line()
		_everybody_out()
		_go("rest")


# ------------------------------------------------------------ the other way round

func _begin_hiding() -> void:
	_go("his_count")
	_counted = 0
	Noises.at(world, cats[0].global_position, "giggle", -4.0)
	for box: Box in yard.boxes:
		box.full = false


func _hunt(delta: float, her: Vector2) -> void:
	var seeker: FieldCat = cats[0]
	var player: CharacterBody3D = world.player
	# The others sit by the tree and keep the secret, with their paws over their mouths.
	for k in range(1, cats.size()):
		var cat: FieldCat = cats[k]
		cat.watch_point = seeker.global_position if phase == "hunts" else player.global_position
		if cat.come(_ring(k) + Vector2(0.0, -0.35), 2.6, delta, 0.12):
			cat.linger(delta, her, 0.4)
		_keep_out(cat)
		cat.settle(delta)
	if her.length() > 26.0:
		seeker.play("", 0.2)
		_crouch(false)
		_go("rest")
		return
	if phase != "ends":
		_mind_crouch(delta)
	match phase:
		"his_count":
			seeker.watching = false
			if seeker.come(Vector2(0.0, -0.66), 3.0, delta, 0.1) and seeker.face(Vector2.ZERO, delta):
				if seeker.playing != "duck":
					seeker.play("duck", 0.2)
				seeker.still_at = 0.45
			var now := clampi(int((_t - 0.8) / 1.0) + 1, 0, 10) if _t > 0.8 else 0
			if now != _counted:
				_counted = now
				ScorePop.show_at(self, yard.ground.spot(Vector2(0.0, -0.2), 1.75), str(now), 1.1, 0.5)
				Noises.at(world, seeker.global_position, "mallet", -2.0, 1.0 if now < 10 else 1.5)
			if _t > 11.0:
				seeker.still_at = -1.0
				seeker.play("", 0.2)
				seeker.watching = true
				_plan_hunt(her)
				_go("hunts")
			seeker.settle(delta)
		"hunts":
			seeker.watch_point = player.global_position if _looks < 0.0 else yard.ground.spot(_visits[mini(_visit, _visits.size() - 1)], 0.3)
			_looks -= delta
			if seeker.at.distance_to(her) < 4.5 and _crouched and (fmod(_t, 0.85) < delta or fmod(_t + 0.65, 0.85) < delta):
				# So near! Her heart goes thump-thump.
				Noises.play("bounce", -15.0, 0.62)
			var away := seeker.at.distance_to(her)
			var in_front := seeker.way.dot((her - seeker.at).normalized()) > (0.55 if away > 1.6 else -0.2)
			if (away < 6.5 and in_front or away < 0.9) and _t > 0.6 and _sees(seeker.at, her, 0.42, 0.34):
				_caught(true)
			elif _visit >= _visits.size():
				_caught(false)
			elif seeker.come(_visits[_visit], 2.7, delta, 0.35):
				if not seeker.is_busy() and _looks < -0.1:
					seeker.play(["peek", "shake"][_visit % 2], 0.15)
					_looks = 1.5
					Noises.at(world, seeker.global_position, "pebble", -10.0, 1.2)
				elif _looks < 0.1:
					_visit += 1
					_looks = 0.0
			_keep_out(seeker)
			seeker.settle(delta)
		"ends":
			if _t < 0.75:
				var k := _t / 0.75
				seeker.stay(delta)
				seeker.face(her, delta)
				seeker.air.origin.y = 1.5 * k * (1.0 - k)
				seeker.leaping = sin(PI * k)
			else:
				seeker.air = Transform3D.IDENTITY
				seeker.leaping = 0.0
				# (He comes all the way to her, and only then is it over.)
				if seeker.at.distance_to(her) > 1.2 and _t < 6.0:
					_beside = _t
				if seeker.at.distance_to(her) < 1.0 or seeker.come(her + (seeker.at - her).normalized() * 0.9, 3.8, delta, 0.1):
					seeker.stay(delta)
					seeker.face(her, delta)
					if seeker.playing == "" and _t < _beside + 0.9:
						seeker.play("cheer", 0.12)
			_keep_out(seeker)
			seeker.settle(delta)
			if _t > maxf(3.4, _beside + 2.2):
				hers = false
				_say_line()
				_go("rest")


## Where Hippu looks: the boxes and things round there. She herself is found at the end if she
## does not hide well: the last places are near her.
func _plan_hunt(her: Vector2) -> void:
	_find_places()
	_visits.clear()
	for box: Box in yard.boxes:
		box.full = false
		_visits.append(box.at + (Vector2.ZERO - box.at).normalized() * 0.7)
	for one: Dictionary in _hides:
		if one.box == null and (one.at as Vector2).distance_to(her) > 2.2:
			_visits.append((one.at as Vector2) - (one.at as Vector2).normalized() * 0.4 + (one.at as Vector2).normalized().orthogonal() * 0.8)
	_visits.shuffle()
	_visits.resize(mini(_visits.size(), 5))
	_visit = 0
	_looks = 0.0


func _caught(by_him: bool) -> void:
	_crouch(false)
	_go("ends")
	_beside = 0.0
	var seeker: FieldCat = cats[0]
	seeker.play("", 0.1)
	Noises.at(world, seeker.global_position, "giggle", 0.0, 1.05)
	if by_him:
		# Seen! They laugh together.
		games.reward("hide", 1)
		Noises.play("mallet", -7.0, 1.0)
	else:
		# He gives up: such a good place!
		games.count("hide", "hidden")
		seeker.say("Missä sinä olet? Minä luovutan!", 2.4)
		games.reward("hide", 4)
		world.player.girl.celebrate()
		Confetti.burst(world, world.player.global_position + world.player.global_position.normalized() * 1.6, 36)
		Noises.play("cheer", -7.0, 1.15)


## She makes herself small when she keeps still.
func _mind_crouch(delta: float) -> void:
	var player: CharacterBody3D = world.player
	_still = _still + delta if player.velocity.length() < 0.15 and player.is_on_floor() and not player.riding else 0.0
	_crouch(_still > 0.25)


func _crouch(down: bool) -> void:
	if down == _crouched:
		return
	_crouched = down
	world.player.girl.pose_as(_small if down else Callable(), 0.22)


func _small(t: float, _girl: Node3D) -> Dictionary:
	return {"pose": [1.55, 1.45, 2.15, 2.1, 1.15, 1.15, 0.05, 0.05, 1.5, 1.5, 0.05, -0.42], "up": -0.150 + 0.004 * sin(t * 2.4), "head": Vector3(0.16, 0.5 * sin(t * 0.9), 0.0)}


# ------------------------------------------------------------ walking

## Kittens do not walk through what stands there.
func _keep_out(cat: FieldCat) -> void:
	var push := Vector2.ZERO
	for box: Box in yard.boxes:
		push += _off(cat.at, box.at, 0.55)
	push += _off(cat.at, Vector2.ZERO, 0.55)
	cat.at += push


static func _off(at: Vector2, from: Vector2, wide: float) -> Vector2:
	var way := at - from
	var far := way.length()
	return way / far * (wide - far) * 0.35 if far < wide and far > 0.01 else Vector2.ZERO
