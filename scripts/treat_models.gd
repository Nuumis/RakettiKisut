extends Node3D
## What the good things of treats.gd look like, and how she holds each of them.
##
##     TreatModels.look("juice")          its model in props.gd: "juice:glass", one portion of it
##     TreatModels.stand("juice")         that model as it stands on a plate or a table (with "photo" its picture)
##     Decor.held("juice")                the same in a hand (this node): zero is the middle of the hand, +Y is up, -Z ahead
##
## In her hand it stays upright by itself, however her arm goes, in any pose: a cup is not spilt and ice cream does not
## fall. `tip` turns it from there (degrees): eating.gd tips a glass, and brings what one bites to her mouth.
## In other hands (a cat's), on a plate or in a picture it simply keeps the turn it was given.

const Treats := preload("res://scripts/treats.gd")

## How each is held: [the place in the model that is in the middle of her hand, its turn (degrees), its size,
## and if it is not one that lies on her palm: where she bites or drinks, measured from her hand (+Z is toward her), and
## how far it is tipped to her then, in degrees]. Slices lie on her palm, their tip toward her.
const HOLDS := {
	"bun": [Vector3(0.0, -0.022, 0.0), Vector3(0.0, 20.0, 0.0), 1.25],
	"cinnamon_bun": [Vector3(0.0, -0.020, 0.0), Vector3(0.0, 40.0, 0.0), 1.2],
	"bread": [Vector3(0.0, -0.020, 0.0), Vector3(0.0, 65.0, 0.0), 1.25],
	"sandwich": [Vector3(0.0, -0.022, 0.0), Vector3(16.0, 160.0, 0.0), 1.25],
	"cookie": [Vector3(0.0, 0.008, 0.052), Vector3(66.0, 180.0, 0.0), 1.35, Vector3(0.0, 0.110, -0.020), 40.0],
	"star_cookie": [Vector3(0.0, 0.006, 0.040), Vector3(66.0, 180.0, 0.0), 1.3, Vector3(0.0, 0.110, -0.020), 40.0],
	"pancake": [Vector3(0.0, -0.022, 0.0), Vector3(-18.0, 0.0, 0.0), 1.25],
	"strawberry_cake": [Vector3(0.0, -0.024, 0.0), Vector3(0.0, 160.0, 0.0), 1.2],
	"blueberry_pie": [Vector3(0.0, -0.024, 0.0), Vector3(16.0, 160.0, 0.0), 1.25],
	"carrot_cake": [Vector3(0.0, -0.024, 0.0), Vector3(0.0, 25.0, 0.0), 1.2],
	"pizza": [Vector3(0.0, -0.018, 0.045), Vector3(16.0, 165.0, 0.0), 1.25],
	"ice_cream": [Vector3(0.0, 0.052, 0.0), Vector3(-6.0, 0.0, 6.0), 1.25, Vector3(0.0, 0.115, 0.034), 22.0],
	"ice_cream_strawberry": [Vector3(0.0, 0.052, 0.0), Vector3(-6.0, 0.0, 6.0), 1.25, Vector3(0.0, 0.125, 0.030), 22.0],
	"ice_cream_blueberry": [Vector3(0.0, 0.052, 0.0), Vector3(-6.0, 0.0, 6.0), 1.25, Vector3(0.0, 0.120, 0.030), 22.0],
	"juice": [Vector3(0.0, 0.050, 0.034), Vector3(0.0, -90.0, 0.0), 1.25, Vector3(0.0, 0.158, 0.040), 6.0],
	"cocoa": [Vector3(0.072, 0.044, 0.0), Vector3(0.0, 225.0, 0.0), 1.2, Vector3(0.062, 0.066, -0.012), 30.0],
	"milk": [Vector3(-0.032, 0.055, 0.008), Vector3(0.0, -20.0, 0.0), 1.2, Vector3(0.045, 0.148, -0.008), 8.0],
	"sausage": [Vector3(0.0, 0.040, 0.0), Vector3(-10.0, 0.0, 6.0), 1.25, Vector3(0.0, 0.200, 0.020), 30.0],
	"marshmallow": [Vector3(0.0, 0.050, 0.0), Vector3(-10.0, 0.0, 6.0), 1.25, Vector3(0.0, 0.165, 0.040), 25.0],
	"apple": [Vector3(0.0, -0.006, 0.0), Vector3(0.0, 0.0, 0.0), 1.2],
	"strawberry": [Vector3(0.0, -0.014, 0.0), Vector3(0.0, 0.0, 0.0), 1.4],
	"blueberry": [Vector3(0.0, -0.018, 0.0), Vector3(0.0, 0.0, 0.0), 1.25],
	"lingonberry": [Vector3(0.0, -0.018, 0.0), Vector3(0.0, 0.0, 0.0), 1.25],
	"raspberry": [Vector3(0.0, -0.018, 0.0), Vector3(0.0, 0.0, 0.0), 1.3],
	"carrot": [Vector3(0.0, 0.030, 0.015), Vector3(66.0, 0.0, 8.0), 1.3, Vector3(-0.020, 0.160, -0.060), 38.0],
	"pea": [Vector3(0.0, -0.014, 0.0), Vector3(0.0, 0.0, 0.0), 1.35],
	"honey": [Vector3(0.0, -0.022, 0.0), Vector3(0.0, 0.0, 0.0), 1.0],
	"egg": [Vector3(0.0, -0.020, 0.0), Vector3(0.0, 0.0, 0.0), 1.3],
	"flour": [Vector3(0.0, -0.022, 0.0), Vector3(0.0, 0.0, 0.0), 1.2],
	"pumpkin": [Vector3(0.0, -0.030, 0.0), Vector3(0.0, 0.0, 0.0), 0.7],
	"sunflower": [Vector3(0.0, 0.020, 0.0), Vector3(-4.0, 0.0, 8.0), 1.37],
	"wool": [Vector3(0.0, -0.016, 0.0), Vector3(0.0, 0.0, 0.0), 1.25],
	"bouquet": [Vector3(0.0, 0.036, 0.0), Vector3(-8.0, 0.0, 6.0), 1.31],
}

const SLANTED := {"sausage": 42.0, "marshmallow": 38.0, "ice_cream": 14.0, "ice_cream_strawberry": 14.0, "ice_cream_blueberry": 14.0, "milk": 14.0, "sunflower": 24.0}

## What lies on her palm lies a little ahead of the middle of her hand, and she bites the side that is toward her.
const PALM := Vector3(0.0, 0.0, -0.022)
const BITE := Vector3(0.010, 0.088, 0.026)
const BITE_TIP := 14.0

var tip := Vector3.ZERO
var bite := BITE         # where her mouth meets it, before it is tipped
var bite_tip := BITE_TIP

var _girl: Node3D


static func look(id: String) -> String:
	return Treats.TREATS[id].get("model", id)


static func stand(id: String) -> Node3D:
	return load("res://scripts/props.gd").make(look(id), {}, {"solid": false, "rests": false})


## For its small picture (ui/photo.gd): what is long and thin lies across it from corner to corner, so that it is seen better.
static func picture(id: String) -> Node3D:
	var thing := stand(id)
	if SLANTED.has(id):
		thing.rotation_degrees.z = SLANTED[id]
	return thing


static func held(id: String) -> Node3D:
	var hand: Node3D = load("res://scripts/treat_models.gd").new()
	var how: Array = HOLDS.get(id, [Vector3.ZERO, Vector3.ZERO, 1.0])
	var thing := stand(id)
	var turned := Basis.from_euler(_radians(how[1])).scaled(Vector3.ONE * float(how[2]))
	thing.transform = Transform3D(turned, -(turned * (how[0] as Vector3)))
	if how.size() > 3:
		hand.bite = how[3]
		hand.bite_tip = how[4]
	else:
		thing.position += PALM
	hand.add_child(thing)
	return hand


func _enter_tree() -> void:
	_girl = null
	var above := get_parent()
	while above != null and not above.has_method("hold_thing"):
		above = above.get_parent()
	_girl = above as Node3D
	set_process(_girl != null)
	process_priority = 2  # (after eating.gd too)


## (After her own _process, which has moved her arm.)
func _process(_delta: float) -> void:
	if _girl == null:  # (metsat) (the engine starts _process again after _enter_tree: a treat that nobody holds)
		set_process(false)
		return
	var much := scale
	var body: Node3D = _girl.get("_body")
	var to := (get_parent() as Node3D).global_basis.orthonormalized().inverse() * body.global_basis.orthonormalized()
	basis = (to * Basis.from_euler(_radians(tip))).orthonormalized().scaled_local(much)


static func _radians(degrees: Vector3) -> Vector3:
	return Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))
