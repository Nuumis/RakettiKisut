extends RefCounted
## A red rosette with a paw on it and two ribbons, the prize of the jumping course. It faces -Z.

const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Pal := preload("res://scripts/pal.gd")


static func make(size := 1.0) -> Node3D:
	var p := Painted.new()
	var at := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3.ZERO)
	for s: float in [-1.0, 1.0]:
		p.add(Painted.bar([Vector3(s * 0.012, 0.0, 0.004), Vector3(s * 0.032, -0.07, 0.0), Vector3(s * 0.045, -0.15, 0.006)], [0.034, 0.036, 0.044], 0.005, Vector3.BACK, 0.001), at, Pal.RED if s < 0.0 else Pal.CREAM)
	for i in 11:
		var a := i * TAU / 11.0
		p.add(Painted.ball(0.017, 7, 5), at * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.043, sin(a) * 0.043, 0.0)) * Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.5)), Vector3.ZERO), Pal.RED)
	p.add(Painted.ball(0.034, 11, 6), at * Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.42)), Vector3(0.0, 0.0, -0.006)), Pal.YELLOW)
	var node := Node3D.new()
	node.add_child(p.shown(false))
	return node
