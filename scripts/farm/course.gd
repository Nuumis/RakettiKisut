extends Node3D
## The show jumping course in the ponies' paddock: four little jumps in a ring, each painted in its own way. When the pony
## is over one, a bell rings, each a step higher than the one before, and petals fly; after all four the pony gets a
## rosette for its bridle, and the next round begins at the lowest bell again.

const Building := preload("res://scripts/building.gd")
const Painted := preload("res://scripts/painted.gd")
const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Puffs := preload("res://scripts/puffs.gd")

const WIDE := 1.9
const HIGH := 0.52
## The bells: a pentatonic ladder.
const NOTES := [1.0, 1.122, 1.26, 1.498, 1.682, 2.0]

var world
var ponies: Array = []
var _jumps: Array[Node3D] = []
var _done: Array[Node3D] = []


## `places`: [where it stands, where one rides to over it] as directions.
func build(places: Array) -> void:
	for i in places.size():
		var jump := _make(i)
		world.stand(jump, places[i][0], places[i][1])
		world.note_thing(places[i][0], 1.3)
		_jumps.append(jump)
	for pony in ponies:
		pony.jumped.connect(_jumped.bind(pony))


func _jumped(from: Vector3, to: Vector3, pony: Node3D) -> void:
	for jump in _jumps:
		var a := jump.to_local(from)
		var z := jump.to_local(to)
		if a.z * z.z >= 0.0 or absf(a.z) > 6.0:
			continue
		if absf(lerpf(a.x, z.x, a.z / (a.z - z.z))) > WIDE * 0.5 + 0.15:
			continue
		if _done.has(jump):
			_done.clear()  # a new round
		_done.append(jump)
		Sfx.play("chime", -7.0, NOTES[_done.size() - 1])
		var up := jump.global_basis.y
		for k in 9:
			var at := jump.to_global(Vector3(randf_range(-0.9, 0.9), 0.6, 0.0))
			var color: Array = [Pal.RED, Pal.YELLOW, Pal.WHITE, Pal.ROSE][k % 4]
			Puffs._fly(world, at, at + up * randf_range(0.6, 1.3) + jump.global_basis.x * randf_range(-0.7, 0.7), randf_range(0.03, 0.05), Mat.pair(color), 0.7)
		if _done.size() == _jumps.size():
			_round(pony)


func _round(pony: Node3D) -> void:
	_done.clear()
	Sfx.play("sparkle", -3.0)
	Puffs.stars(world, pony.global_position + pony.global_basis.y * 1.2, pony.global_basis.y)
	pony.show_off()
	pony.wear_rosette()
	var ribbons: Array = Game.extra.get("pony_rosettes", [])
	if not ribbons.has(pony.called):
		ribbons.append(pony.called)
		Game.extra["pony_rosettes"] = ribbons
		Game.save_game()


# ------------------------------------------------------------ what they look like

func _make(which: int) -> Node3D:
	var p := Painted.new()
	var one: Array = [Pal.RED, Pal.LEAF, Pal.YELLOW, Pal.DENIM][which]
	var white := Building.CORNER
	var h := WIDE * 0.5
	for s: float in [-1.0, 1.0]:
		# A stand on two feet, with a cat's head on top and a wing of slats beside it.
		p.add(Painted.bar([Vector3(s * h, 0.0, 0.0), Vector3(s * h, 0.86, 0.0)], 0.085, 0.085, Vector3.BACK, 0.014), Transform3D.IDENTITY, white, 0.5)
		p.add(Painted.bar([Vector3(s * h, 0.035, -0.3), Vector3(s * h, 0.07, 0.0), Vector3(s * h, 0.035, 0.3)], 0.08, 0.07, Vector3.UP, 0.014), Transform3D.IDENTITY, white, 0.5)
		p.add(Painted.bar([Vector3(s * (h + 0.44), 0.0, 0.0), Vector3(s * (h + 0.44), 0.56, 0.0)], 0.06, 0.06, Vector3.BACK, 0.012), Transform3D.IDENTITY, white, 0.5)
		p.add(Painted.bar([Vector3(s * (h + 0.44), 0.035, -0.2), Vector3(s * (h + 0.44), 0.035, 0.2)], 0.07, 0.06, Vector3.UP, 0.012), Transform3D.IDENTITY, white, 0.5)
		for k in 3:
			var y := 0.2 + k * 0.17
			p.add(Painted.bar([Vector3(s * h, y + 0.1, 0.0), Vector3(s * (h + 0.44), y - 0.02, 0.0)], 0.03, 0.09, Vector3.UP, 0.01), Transform3D.IDENTITY, one if k % 2 == 0 else white, 0.5)
		var face := Transform3D(Basis.IDENTITY, Vector3(s * h, 0.94, 0.0))
		p.add(Painted.ball(0.105, 12, 8), face * Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.86, 0.62)), Vector3.ZERO), one)
		for e: float in [-1.0, 1.0]:
			p.add(Painted.bar([Vector3(e * 0.062, 0.05, 0.0), Vector3(e * 0.085, 0.145, 0.0)], [0.075, 0.012], 0.045, Vector3.BACK, 0.006), face, one)
			for side: float in [-1.0, 1.0]:
				p.add(Painted.ball(0.013, 7, 5), face * Transform3D(Basis.IDENTITY, Vector3(e * 0.038, 0.012, side * 0.062)), Pal.DARK)
				p.add(Painted.ball(0.010, 6, 4), face * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.018, side * 0.066)), Pal.ROSE)
	match which:
		0:  # crossed poles under a straight one
			_pole(p, Vector3(-h, 0.14, 0.05), Vector3(h, 0.44, 0.05), one)
			_pole(p, Vector3(-h, 0.44, -0.05), Vector3(h, 0.14, -0.05), one)
			_pole(p, Vector3(-h, HIGH, 0.0), Vector3(h, HIGH, 0.0), one)
		1:  # a box of flowers and a pole
			p.add(Painted.block(Vector3(WIDE - 0.16, 0.2, 0.3), 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.0)), Building.TIMBER_PALE, 0.6)
			var b := Building.new(4)
			b.greens(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, 0.0)), WIDE - 0.24, 0.24, [0, 1, 3], 0.2, p)
			_pole(p, Vector3(-h, HIGH, 0.0), Vector3(h, HIGH, 0.0), one)
		2:  # a painted wall of bricks
			for row in 3:
				var many := 5 if row % 2 == 0 else 4
				for i in many:
					var x := (i - (many - 1) * 0.5) * 0.36
					p.add(Painted.block(Vector3(0.345, 0.145, 0.24 - row * 0.02), 0.022), Transform3D(Basis(Vector3.UP, 0.02 * ((i * 7 + row) % 3 - 1)), Vector3(x, 0.075 + row * 0.15, 0.0)), Painted.tone(Pal.ROSE if (i + row) % 3 else one, 0.03 * ((i + row) % 3)), 0.3)
			_pole(p, Vector3(-h, HIGH, 0.0), Vector3(h, HIGH, 0.0), one)
		3:  # two planks, blue as waves, and a fish on them
			for k in 2:
				p.add(Painted.bar([Vector3(-h, 0.17 + k * 0.19, 0.0), Vector3(0.0, 0.155 + k * 0.19, 0.0), Vector3(h, 0.17 + k * 0.19, 0.0)], 0.04, 0.16, Vector3.UP, 0.014), Transform3D.IDENTITY, one if k == 0 else white, 0.5)
			for side: float in [0.0, PI]:
				Building.emblem(p, Transform3D(Basis(Vector3.UP, side), Vector3(0.0, 0.26, 0.0)) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.03)), "fish", 0.36)
			_pole(p, Vector3(-h, HIGH, 0.0), Vector3(h, HIGH, 0.0), one)
	var jump := Node3D.new()
	jump.name = "Jump%d" % which
	jump.set_script(load("res://scripts/farm/still.gd"))
	jump.add_child(p.shown(true))
	var body := StaticBody3D.new()
	body.collision_layer = 4
	for box: Array in [[Vector3(WIDE, HIGH + 0.04, 0.16), Vector3(0.0, HIGH * 0.5, 0.0)], [Vector3(0.6, 0.8, 0.14), Vector3(-h - 0.22, 0.4, 0.0)], [Vector3(0.6, 0.8, 0.14), Vector3(h + 0.22, 0.4, 0.0)]]:
		var shape := CollisionShape3D.new()
		var solid := BoxShape3D.new()
		solid.size = box[0]
		shape.shape = solid
		shape.position = box[1]
		body.add_child(shape)
	jump.add_child(body)
	return jump


## A round pole with stripes.
func _pole(p: Painted, a: Vector3, z: Vector3, color: Array) -> void:
	for i in 6:
		var from := a.lerp(z, i / 6.0)
		var to := a.lerp(z, (i + 1) / 6.0)
		p.add(Painted.tube([from, from.lerp(to, 0.5), to], 0.042, 8, 1), Transform3D.IDENTITY, color if i % 2 == 0 else Building.CORNER)
