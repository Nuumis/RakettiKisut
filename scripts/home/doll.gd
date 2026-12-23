extends Node3D
## Stands in for the child when clothes are put on something else (Outfit.dress()): a dress form.
## Afterwards everything that was put on hangs below this node, as on her body with its feet at zero.

const HeroBody := preload("res://scripts/hero_body.gd")

## How far the empty sleeves stand out, in degrees.
const SLEEVES := 26.0

var look := {}
var parts := {}
var skirt := {}
var outfit_pieces: Array = []
var outfit_sways: Array = []


## `wearing`: part of the body -> item id, as in Game.wearing.
static func dressed(wearing: Dictionary, of: Dictionary) -> Node3D:
	var doll := new()
	doll.look = of
	for name: String in ["body", "head"]:
		var part := Node3D.new()
		part.position.y = 0.8 if name == "head" else 0.0
		doll.add_child(part)
		doll.parts[name] = part
	load("res://scripts/outfit.gd").dress(doll, wearing)
	return doll


func wear_on_body(model: String, paint: Material) -> MeshInstance3D:
	var shape := HeroBody.lying(model, paint, SLEEVES, 2.0)
	add_child(shape)
	outfit_pieces.append(shape)
	return shape


func sway(_what: Node3D, _side := 0.0, _much := 0.0, _more: Variant = null) -> void:
	pass


func cover_skin(_arms: float, _legs: float, _feet: float) -> void:
	pass


func cover_hair(_from: float, _slope: Variant = 0.0, _more: Variant = null) -> void:
	pass


func show_tail(_on: bool) -> void:
	pass
