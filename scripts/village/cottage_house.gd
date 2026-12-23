extends "res://scripts/building.gd"
## One of the cottages of the building kit with a door that opens (village/cottages.gd): the leaf of the
## door is a shape of its own, and behind it is warm light.

var leaf: Painted
var leaf_at := Transform3D.IDENTITY
var leaf_wide := 0.8


func door_leaf(at: Transform3D, wide: float, high: float, colors: Array, arch := 0.0, whole := 0.0, cut := "round", trim := IRON, to: Painted = out, light := LIGHT) -> void:
	if leaf != null or to != out:
		super(at, wide, high, colors, arch, whole, cut, trim, to, light)
		return
	leaf = Painted.new()
	leaf_at = at
	leaf_wide = wide
	super(Transform3D.IDENTITY, wide, high, colors, arch, whole, cut, trim, leaf, light)
	var hall := []
	var rise := arch * wide * 0.5
	for i in 11:
		var a := PI - i * PI / 10.0
		hall.append(Vector2(wide * 0.5 + cos(a) * wide * 0.49, high - rise + sin(a) * rise))
	hall.push_front(Vector2(wide * 0.01, 0.0))
	hall.append(Vector2(wide * 0.99, 0.0))
	out.add(Painted.plate(hall, 0.004, 0.0), shift(at, 0.0, 0.0, -0.016), [Color("ffe3a1")])
