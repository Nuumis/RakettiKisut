extends RefCounted
## What the good things to eat look like on the blanket: each stands on zero, a little bigger than life.
##
##   Food.model("bun")        a node with the treat on it
##   Food.on_blanket()        ids of all she has with her that can be set out: her own treats
##
## As soon as the kit (props.gd) has a model of the treat's own name, that one is used.

const Props := preload("res://scripts/props.gd")
const Decor := preload("res://scripts/decor.gd")
const Build := preload("res://scripts/build.gd")
const Items := preload("res://scripts/items.gd")

## Until then these stand in: [name in the kit, size].
const STAND_IN := {
	"bread": ["bread", 0.8], "juice": ["juice", 1.0], "apple": ["apple", 1.6], "bun": ["buns", 0.72], "cinnamon_bun": ["buns", 0.8], "sandwich": ["sandwiches", 0.8],
	"cookie": ["cookies", 0.8], "star_cookie": ["cookies", 0.8], "pancake": ["pancakes", 0.8], "strawberry_cake": ["strawberry_cake", 0.8], "blueberry_pie": ["pie", 0.9],
	"carrot_cake": ["cake", 0.8], "pizza": ["pie", 1.0], "ice_cream": ["ice_cream", 1.1], "ice_cream_strawberry": ["ice_cream", 1.1], "ice_cream_blueberry": ["ice_cream", 1.1],
	"cocoa": ["cup", 1.5], "milk": ["cup", 1.5], "strawberry": ["berries", 0.7], "blueberry": ["berries", 0.7], "lingonberry": ["berries", 0.7], "raspberry": ["berries", 0.7],
	"carrot": ["carrots", 0.62], "pea": ["carrots", 0.5], "honey": ["honey", 1.0],
}
## What is more than one portion or wide on its own needs no plate.
const NO_PLATE := ["bread", "juice", "strawberry_cake", "blueberry_pie", "carrot_cake", "pizza", "cocoa", "milk", "honey", "ice_cream", "ice_cream_strawberry", "ice_cream_blueberry"]
## No bigger than this on the blanket, and no smaller, in metres.
const MOST := 0.40
const LEAST := 0.17
## On the blanket all of it is a little bigger than life, so that one sees what it is.
const BIGGER := 1.3

static var _known := {}


## A treat may also be something of foods.gd that is simply good to eat.
static func on_blanket() -> Array:
	var list := []
	for id: String in Game.treats():
		if not id in ["bread", "juice", "apple"]:
			list.append(id)
	for id: String in ["candy", "cooked_fish", "cooked_chanterelle"]:
		if Game.count(id) > 0:
			list.append(id)
	return list


static func _kit_name(id: String) -> String:
	if not _known.has(id):
		var called: String = Items.ITEMS.get(id, {}).get("model", id)
		_known[id] = called if ResourceLoader.exists("res://models/%s.res" % Props.model(called)) else ""
	return _known[id]


static func model(id: String, plate := false) -> Node3D:
	var node := Node3D.new()
	var called := _kit_name(id)
	var size := 1.0
	if STAND_IN.has(id) and (called == "" or called == STAND_IN[id][0]):
		called = STAND_IN[id][0]
		size = STAND_IN[id][1]
	var thing: Node3D
	if called != "":
		thing = Props.make(called, {}, {"rests": false, "solid": false})
		var box := Props.size(called)
		var wide := maxf(box.size.x, maxf(box.size.y, box.size.z)) * size
		if not STAND_IN.has(id):
			size *= clampf(wide, LEAST, MOST) / maxf(wide, 0.01)
		thing.position.y = -minf(box.position.y, 0.0) * size
	else:
		thing = Decor.held(id)
		size = 1.6
		thing.position.y = 0.14
	size *= BIGGER
	thing.position.y *= BIGGER
	thing.scale = Vector3.ONE * size
	node.add_child(thing)
	if plate and not id in NO_PLATE:
		var dish: Node3D = Props.make("plate", {}, {"rests": false, "solid": false})
		dish.scale = Vector3.ONE * 1.35
		node.add_child(dish)
		thing.position.y += 0.02
	return node


## For its picture in the bag.
static func basket() -> Node3D:
	return Props.make("picnic_basket", {}, {"rests": false, "solid": false})
