extends "res://scripts/open_house.gd"
## A shop of the village: a house she can walk into (open_house.gd tells how that works), with a cat behind the
## counter. This file is what all of them share; each shop has a script of its own which extends it and
## builds its house in _build() with the kit (building.gd): shop_goods.gd is the example.
##
##     var shop := ShopHouse.make("goods")       # its front is toward -Z
##     shop.settle(world, place, toward)
##     world.shops["goods"] = shop
##
## What the rest of the game uses is the same as in the stalls (shop.gd): `kind`, `keeper` (its
## `look_target` is set from outside), reach_distance(), prompt() and interact().
##
## A NEW SHOP is a script beside these two and a line in HOUSES. Besides what every open house has it needs
##   keeper_at(seat)            the cat behind the counter (its seat about 0.85 m up)
##   spots                      where she stands to buy: 0.6 m before the counter, and outside if it has a hatch
## scripts/tests/talot.gd tries every shop in HOUSES by itself.

const Cat := preload("res://scripts/cat.gd")
const Items := preload("res://scripts/items.gd")

## The shops that are houses of their own. Any other kind is an old stall (shop.gd).
const HOUSES := {
	"goods": "res://scripts/shop_goods.gd",
	"kiosk": "res://scripts/shop_kiosk.gd",
	"clothes": "res://scripts/shop_clothes.gd",
	"fishing": "res://scripts/shop_fishing.gd",
	"furniture": "res://scripts/shop_furniture.gd",
	"piilo": "res://scripts/shop_piilo.gd",
}

var kind := "goods"
var keeper: Cat
## Where she stands to buy, in the house. The nearest one counts.
var spots: Array[Vector3] = [Vector3(0.0, 0.5, 0.0)]

var _title := ""


static func make(of_kind: String) -> Node3D:
	var it: Node3D
	if HOUSES.has(of_kind):
		it = load(HOUSES[of_kind]).new()
	else:
		it = load("res://scripts/shop.gd").new()
	it.kind = of_kind
	return it


func _ready() -> void:
	add_to_group("interactable")
	_title = Items.SHOPS[kind]["title"]
	super()


# ------------------------------------------------------------ what the game uses

## How far `from` is from the nearest spot in front of the counter.
func reach_distance(from: Vector3) -> float:
	var at := to_local(from)
	var best := INF
	for spot in spots:
		best = minf(best, at.distance_to(spot))
	return best


func prompt() -> String:
	return "[E]  " + _title


func interact(_player: Node) -> void:
	Game.shop_requested.emit(kind)


## The shopkeeper, sitting at `at` (its seat).
func keeper_at(at: Vector3, turn := 0.0) -> void:
	keeper = Cat.new()
	keeper.kind = kind
	keeper.position = at
	keeper.rotation_degrees.y = turn
	add_child(keeper)
	in_the_way.append(keeper)


# ------------------------------------------------------------ for looking at them (studio.gd)

## Shops by their names, without a world round them.
static func sample(a := "goods", other := "", c := "") -> Dictionary:
	var made := {}
	for word: String in [a, other, c]:
		if HOUSES.has(word):
			made[word] = make(word)
	return made
