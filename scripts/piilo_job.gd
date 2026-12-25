extends "res://scripts/planet_quest.gd"
## The long job for Piilo, the second-hand shop on the mushroom planet, as both planets on which it happens know it: how far
## she is, which clothes there are and where each belongs, and what she carries in her hands. What happens on the mushroom
## planet is in piilo_quest.gd, and at home, where Nöpö waits for a box, in piilo_post.gd.
##
## Two bags lie on the way to the shop; she brings them, and hangs the clothes. Then three boxes come to the landing place,
## and the shop is full enough to send things: somebody orders clothes, she finds each on the rows by its picture, puts it
## in the box on the counter, and takes the box to Helmi, to Do-Re-Mi and at last home to Nöpö, who sends a bag back.
##
## Every garment has one place: its size tells the row (the mouse is small, the rabbit in the middle, the bear big), its hue
## where on the row. Nothing can go wrong and nothing is in a hurry: in a wrong place a garment only wags, and she may quit
## or fly away at any moment. What hangs on the rows follows from how far she is, so there is little to save:
##
##   "piilo" the step, "piilo_bags" and "piilo_boxes" which of them she has picked up, "piilo_hung" how many of this load
##   hang, "piilo_order" whose order it is, "piilo_box" how many garments are in the box, "piilo_day" the last day she was
##   paid, "piilo_seed" which clothes came in today's bag

const Things := preload("res://scripts/piilo_things.gd")
const Painted := preload("res://scripts/painted.gd")
const Touchable := preload("res://scripts/touchable.gd")
const Puffs := preload("res://scripts/puffs.gd")

## (The first five are as they were when the job was short: old saves have them.)
enum STEP { START, BAGS, HANG, THANKS, MORE, BOXES, SORT, ASK, PACK, TAKE, BACK, SORT2, PRIZE, DONE, EXTRA, EXTRA_THANKS }

const RED := Things.HUE.RED
const YELLOW := Things.HUE.YELLOW
const GREEN := Things.HUE.GREEN
const BLUE := Things.HUE.BLUE

## A garment: [its size (which row), its hue (which place on it), its cut and tone].
const FROM_BAGS := [[0, RED, 0], [2, BLUE, 4], [1, YELLOW, 2], [0, BLUE, 3], [2, GREEN, 1], [1, RED, 0]]
const FROM_BOXES := [[1, GREEN, 5], [0, YELLOW, 1], [2, RED, 4], [0, GREEN, 3], [2, YELLOW, 2], [1, BLUE, 1], [0, RED, 2]]
const FROM_HOME := [[0, BLUE, 5], [1, YELLOW, 1], [2, GREEN, 4], [0, YELLOW, 2], [1, RED, 3], [2, BLUE, 0]]
## Who orders what: all of it she has hung herself.
const ORDERS := [
	{"who": "Helmi", "to": "Helmille", "of": "Helmin", "clothes": [[0, BLUE, 3], [0, YELLOW, 1]], "ribbon": Things.CHEEK},
	{"who": "Do-Re-Mi", "to": "Do-Re-Mille", "of": "Do-Re-Min", "clothes": [[1, RED, 0], [1, GREEN, 5]], "ribbon": Things.MUSTARD},
	{"who": "Nöpö", "to": "Nöpölle", "of": "Nöpön", "clothes": [[0, GREEN, 3], [1, BLUE, 1], [0, RED, 2]], "ribbon": Things.AQUA_DEEP},
]
const EXTRA := 4
const BAG_COLORS := [Things.MUSTARD, Things.CHEEK]
## How big the three boxes are, and their ribbons.
const BOXES := [[0.38, Things.CHEEK], [0.34, Things.MUSTARD], [0.30, Things.AQUA_DEEP]]
const BOX := 0.36

## What she carries now ("" for nothing), and what is hers of it: a thing for her right hand, and all the others.
var _carrying := ""
var _in_right: Node3D
var _others: Array[Node3D] = []
var _pose: Callable
var _busy := false   # somebody else has put something in her hand


func _init() -> void:
	key = "piilo"


# ------------------------------------------------------------ how far she is

static func _numbers(name_it: String, many: int) -> Array:
	var list: Variant = Game.extra.get(name_it, [])
	var good := []
	if typeof(list) == TYPE_ARRAY:
		for n: Variant in list:
			if (typeof(n) == TYPE_INT or typeof(n) == TYPE_FLOAT) and int(n) >= 0 and int(n) < many and not int(n) in good:
				good.append(int(n))
	return good


static func _number(name_it: String, most: int) -> int:
	var n: Variant = Game.extra.get(name_it, 0)
	return clampi(int(n), 0, most) if typeof(n) == TYPE_INT or typeof(n) == TYPE_FLOAT else 0


func brought() -> Array:
	return _numbers("piilo_bags", 2)


func boxes() -> Array:
	return _numbers("piilo_boxes", 3)


## The clothes she is to hang now.
func load_now() -> Array:
	match step():
		STEP.HANG, STEP.THANKS: return FROM_BAGS
		STEP.SORT: return FROM_BOXES
		STEP.SORT2, STEP.PRIZE: return FROM_HOME
		STEP.EXTRA, STEP.EXTRA_THANKS: return _extra()
	return []


func hung() -> int:
	return _number("piilo_hung", load_now().size())


func order_number() -> int:
	return _number("piilo_order", ORDERS.size() - 1)


func order() -> Dictionary:
	return ORDERS[order_number()]


func packed() -> int:
	return _number("piilo_box", (order()["clothes"] as Array).size())


## True while she is to carry somebody's box to them.
func taking(who: String) -> bool:
	return step() == STEP.TAKE and order()["who"] == who


## The clothes in the bag of a day after the story: no two for the same place.
func _extra() -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(Game.extra.get("piilo_seed", 1)) + 77
	var places := []
	while places.size() < EXTRA:
		var one := [dice.randi() % 3, dice.randi() % 4]
		if not one in places:
			places.append(one)
	return places.map(func(it: Array) -> Array: return [it[0], it[1], dice.randi() % 15])


## All of hers that hangs on the rows now.
func on_the_rows() -> Array:
	var s := step()
	var list := []
	if s < STEP.HANG:
		return list
	for one: Array in [[FROM_BAGS, STEP.HANG], [FROM_BOXES, STEP.SORT], [FROM_HOME, STEP.SORT2]]:
		if s > one[1]:
			list.append_array(one[0])
		elif s == one[1]:
			list.append_array((one[0] as Array).slice(0, hung()))
	if s >= STEP.ASK:
		for i in ORDERS.size():
			var clothes: Array = ORDERS[i]["clothes"]
			var gone := clothes.size() if s >= STEP.BACK or i < order_number() or i == order_number() and s == STEP.TAKE else (packed() if i == order_number() and s == STEP.PACK else 0)
			for it: Array in clothes.slice(0, gone):
				list.erase(it)
	if s == STEP.EXTRA:
		list.append_array(_extra().slice(0, hung()))
	elif s == STEP.EXTRA_THANKS or s == STEP.DONE and Game.extra.has("piilo_seed"):
		list.append_array(_extra())
	return list


func save_it() -> void:
	Game.save_game()
	Game.changed.emit()


# ------------------------------------------------------------ what is in her hands

## What she should be carrying at this moment, as a word that changes when it does.
func wanted() -> String:
	return ""


## Makes it: puts what goes into her right hand into `_in_right` and the rest where it belongs, with _in_left() and
## _in_arms(), and returns how she holds herself.
func _take(_what: String) -> Callable:
	return Callable()


func _show_hands() -> void:
	var her: Node3D = player()
	var girl: Node3D = her.girl
	# Somebody else gives her something (a fishing rod, food, a hoop): then hers waits until she has it no more.
	_busy = girl._own_thing != null and is_instance_valid(girl._own_thing) and girl._own_thing != _in_right
	var free: bool = not _busy and on_foot() and world.space.here == world and not her.riding and not her.swimming and not (her.fishing != null and her.fishing.is_active())
	var want := wanted() if free else ""
	if want != _carrying:
		_drop()
		_carrying = want
		if want != "":
			_in_right = Node3D.new()
			_pose = _take(want)
			girl.hold_thing(_in_right)
			if _pose.is_valid():
				girl.pose_as(_pose, 0.25)
		_hands_changed()
	# (What hangs from her hands hangs straight down, however she moves her arms.)
	if _carrying != "":
		var straight := girl.global_basis.orthonormalized()
		if is_instance_valid(_in_right) and _in_right.is_inside_tree():
			_in_right.global_basis = straight
		for it in _others:
			if is_instance_valid(it) and it.has_meta("hangs"):
				it.global_basis = straight


func _hands_changed() -> void:
	pass


func _in_left(thing: Node3D) -> void:
	thing.set_meta("hangs", true)
	player().girl._own_l.add_child(thing)
	_others.append(thing)


func _in_arms(thing: Node3D) -> void:
	thing.position = Vector3(0.0, 0.42, -0.30)
	player().girl.add_child(thing)
	_others.append(thing)


## Her hands are empty again.
func _drop() -> void:
	var girl: Node3D = player().girl
	if _pose.is_valid() and girl._posture == _pose:
		girl.pose_as(Callable(), 0.25)
	_pose = Callable()
	if is_instance_valid(_in_right):
		if girl._own_thing == _in_right:
			girl.hold_thing(null)
		else:
			_in_right.queue_free()
	_in_right = null
	for it in _others:
		if is_instance_valid(it):
			it.queue_free()
	_others.clear()
	_carrying = ""
	_hands_changed()


## She goes to another planet: what she carries stays here, or in the rocket.
func left() -> void:
	_drop()


static func _bag_in_hand(colors: Array, size := 0.62) -> Node3D:
	var paint := Painted.new()
	Things.bag(paint, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, -0.66 * size, 0.0)), colors, size)
	var it := Node3D.new()
	it.add_child(paint.shown(true))
	return it


## A pile of boxes, [size, ribbon] each, the biggest below.
static func _pile(list: Array) -> Node3D:
	var paint := Painted.new()
	var up := 0.0
	for k in list.size():
		Things.parcel(paint, Transform3D(Basis(Vector3.UP, 0.12 * (k % 2)), Vector3(0.0, up, 0.0)), list[k][0], list[k][1])
		up += float(list[k][0]) * 0.72 + (0.0 if k == list.size() - 1 else 0.004)
	var it := Node3D.new()
	it.add_child(paint.shown(true))
	return it


## Both arms round a box, also while she walks.
func _hold_box(_t: float, girl: Node3D) -> Dictionary:
	return {"pose": [null, null, null, null, 1.05, 1.05, -0.02, -0.02, 0.55, 0.55, null, null], "laugh": girl.speed < 0.2}
