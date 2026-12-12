extends Node3D
## The greenhouse on Mars: a big glass dome she can walk into. At first it is
## dark in there and the plants sleep. When she has brought the glowing stones
## (mars_quest.gd) set_awake() lights the lamps, and the plants grow and flower.
## Its door is toward -Z.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Critter := preload("res://scripts/critter.gd")

## The outline of the dome from the ground to the top: [how far out, how high].
const OUTLINE := [Vector2(4.4, -0.3), Vector2(4.4, 1.2), Vector2(4.2, 2.4), Vector2(3.55, 3.5), Vector2(2.5, 4.3), Vector2(1.25, 4.8), Vector2(0.0, 4.95)]
## The dome has this many panes round it. The door is where the middle ones in front would be.
const PANES := 20
const DOOR_PANES := [0, PANES - 1]
## The door is as high as this many rows of panes.
const DOOR_ROWS := 2
## What she bumps into but the camera does not, so that it can look in from outside (see player.gd).
const GLASS_LAYER := 4

const GLOW := Color("a8f5dc")

## True when the glowing stones are in and the plants are awake.
var awake := false

var _plants: Array[Node3D] = []
var _bulbs: Array[MeshInstance3D] = []
var _lamp: OmniLight3D
var _stones: Node3D


func _ready() -> void:
	_build_dome()
	_build_inside()
	Build.bake(self)
	set_awake(false, true)


## Where the glowing stones go, in the middle of the house.
func heart() -> Vector3:
	return to_global(Vector3(0.0, 1.2, 0.0))


## Wakes the plants up (or puts them back to sleep), at once or with a show.
func set_awake(on: bool, at_once: bool) -> void:
	awake = on
	_lamp.visible = on
	_stones.visible = on
	for bulb in _bulbs:
		bulb.material_override = Mat.glow(GLOW) if on else Mat.pair(Pal.GREY)
	for i in _plants.size():
		var size := 1.0 if on else 0.22
		if at_once:
			_plants[i].scale = Vector3.ONE * size
		else:
			var grow := create_tween()
			grow.tween_interval(0.3 + 0.17 * i)
			grow.tween_property(_plants[i], "scale", Vector3.ONE * size * 1.15, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			grow.tween_property(_plants[i], "scale", Vector3.ONE * size, 0.2)


func _corner(pane: int, row: int) -> Vector3:
	var a := TAU * pane / PANES - PI * 0.5  # the line between the two door panes is straight ahead (-Z)
	var edge: Vector2 = OUTLINE[row]
	return Vector3(cos(a) * edge.x, edge.y, sin(a) * edge.x)


func _build_dome() -> void:
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color(0.8, 1.0, 0.94, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var frame := Mat.pair(Pal.WHITE)
	var faces := PackedVector3Array()
	for row in OUTLINE.size() - 1:
		for pane in PANES:
			if row < DOOR_ROWS and pane in DOOR_PANES:
				continue
			var a := _corner(pane, row)
			var b := _corner(pane + 1, row)
			var c := _corner(pane + 1, row + 1)
			var d := _corner(pane, row + 1)
			faces.append_array([a, b, c])
			if row < OUTLINE.size() - 2:
				faces.append_array([a, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var dome := MeshInstance3D.new()
	dome.mesh = mesh
	dome.material_override = glass
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)
	var body := StaticBody3D.new()
	body.collision_layer = GLASS_LAYER
	body.collision_mask = 0
	var solid := ConcavePolygonShape3D.new()
	solid.backface_collision = true
	solid.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = solid
	body.add_child(shape)
	add_child(body)

	# The white frame: every second upright, and a ring at the top of each row.
	for row in OUTLINE.size() - 1:
		for pane in PANES:
			var open: bool = row < DOOR_ROWS and pane in DOOR_PANES
			if (pane % 2 == 1 or (row < DOOR_ROWS and pane == 0)) and not (row < DOOR_ROWS and pane == 0):
				Critter.stick(self, _corner(pane, row), _corner(pane, row + 1), 0.055, 0.055, frame)
			if row < OUTLINE.size() - 2 and not (row + 1 < DOOR_ROWS and open):
				Critter.stick(self, _corner(pane, row + 1), _corner(pane + 1, row + 1), 0.045, 0.045, frame)
	# A low white wall all round, except at the door.
	for pane in PANES:
		if pane in DOOR_PANES:
			continue
		var a := _corner(pane, 0)
		var b := _corner(pane + 1, 0)
		var wall := Build.pivot(self, (a + b) * 0.5 + Vector3(0.0, 0.45, 0.0))
		wall.basis = Basis.looking_at((a + b) * Vector3(1.0, 0.0, 1.0), Vector3.UP)
		Build.box(wall, Vector3(1.46, 0.75, 0.16), frame)
		Decor.solid_box(wall, Vector3(1.46, 0.75, 0.16), Vector3.ZERO)
	# Cat's ears on top, and a ball between them.
	for side: float in [-1.0, 1.0]:
		Build.cylinder(self, 0.0, 0.5, 0.95, frame, Vector3(1.15 * side, 5.15, 0.0), Vector3(0.0, 0.0, -16.0 * side), 4)
		Build.cylinder(self, 0.0, 0.3, 0.6, Mat.pair(Pal.PINK), Vector3(1.13 * side, 5.1, -0.2), Vector3(0.0, 0.0, -16.0 * side), 4)
	# The door frame.
	for side: float in [-1.0, 1.0]:
		var at := _corner(1 if side > 0.0 else PANES - 1, 0)
		Build.box(self, Vector3(0.2, 2.8, 0.24), Mat.cel(Color("8fdcb4"), Color("5fae8a")), Vector3(at.x, 1.1, at.z))
	var lintel := _corner(1, 2)
	Build.box(self, Vector3(absf(lintel.x) * 2.0 + 0.5, 0.24, 0.3), Mat.cel(Color("8fdcb4"), Color("5fae8a")), Vector3(0.0, 2.5, lintel.z - 0.1))


func _build_inside() -> void:
	# (The floor is the ground itself, painted by mars_planet.gd. It curves down
	# a little toward the walls, so the beds reach below it.)
	var earth := Mat.cel(Color("7a4a3c"), Color("54302a"))
	var box := Mat.pair(Pal.CREAM)
	# Beds round the back wall, with a plant every step.
	var number := 0
	for k in 7:
		var a := deg_to_rad(-30.0 + k * 40.0)
		var middle := Vector3(cos(a) * 3.35, 0.0, sin(a) * 3.35)
		var bed := Build.pivot(self, middle)
		bed.basis = Basis.looking_at(Vector3(-cos(a), 0.0, -sin(a)), Vector3.UP)
		Build.box(bed, Vector3(1.9, 0.8, 0.85), box, Vector3(0.0, 0.03, 0.0))
		Build.box(bed, Vector3(1.74, 0.06, 0.7), earth, Vector3(0.0, 0.43, 0.0))
		Decor.solid_box(bed, Vector3(1.9, 0.44, 0.85), Vector3(0.0, 0.22, 0.0))
		for x: float in [-0.55, 0.0, 0.55]:
			var plant := Build.pivot(bed, Vector3(x, 0.44, 0.0), Vector3(0.0, number * 67.0, 0.0))
			_plant(plant, number % 4)
			_plants.append(plant)
			number += 1
	# The stand in the middle for the glowing stones.
	Build.cylinder(self, 0.55, 0.7, 0.5, box, Vector3(0.0, 0.25, 0.0), Vector3.ZERO, 12)
	Build.torus(self, 0.46, 0.6, Mat.pair(Pal.WHITE), Vector3(0.0, 0.52, 0.0))
	Decor.solid_cylinder(self, 0.65, 0.85)
	_stones = Build.pivot(self, Vector3(0.0, 0.5, 0.0))
	for k in 5:
		var a := k * TAU / 5.0
		stone(_stones, Vector3(cos(a) * 0.25, 0.0, sin(a) * 0.25), Vector3(sin(a) * 16.0, 0.0, -cos(a) * 16.0), 0.75)
	Critter.halo(_stones, GLOW, Vector3(0.0, 0.35, 0.0), 3.4)
	# Bulbs along the ribs.
	for k in 8:
		var at := _corner(k * 2 + 3, 3)
		_bulbs.append(Build.sphere(self, 0.12, Mat.pair(Pal.GREY), at * Vector3(0.95, 0.97, 0.95), Vector3.ONE, 8))
		_bulbs[-1].set_meta("keep", true)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(0.75, 1.0, 0.9)
	_lamp.light_energy = 1.3
	_lamp.omni_range = 8.5
	_lamp.omni_attenuation = 0.6
	_lamp.shadow_enabled = false
	_lamp.position = Vector3(0.0, 2.6, 0.0)
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 38.0
	_lamp.distance_fade_length = 10.0
	add_child(_lamp)


## One glowing stone (hohtokivi): a blunt six-sided crystal.
static func stone(parent: Node3D, at: Vector3, lean: Vector3, size: float) -> void:
	var s := Build.pivot(parent, at, lean)
	var light := Mat.glow(GLOW)
	Build.cylinder(s, 0.13 * size, 0.1 * size, 0.42 * size, light, Vector3(0.0, 0.21, 0.0) * size, Vector3.ZERO, 6)
	Build.cylinder(s, 0.0, 0.13 * size, 0.18 * size, Mat.glow(Color("f2fffa")), Vector3(0.0, 0.51, 0.0) * size, Vector3.ZERO, 6)


## A martian plant in full flower, about 80 cm high.
func _plant(p: Node3D, kind: int) -> void:
	var leaf := Mat.pair(Pal.GRASS)
	var deep := Mat.pair(Pal.LEAF)
	match kind:
		0:  # Mars strawberries
			for k in 5:
				var a := k * TAU / 5.0
				Build.sphere(p, 0.16, leaf, Vector3(cos(a) * 0.15, 0.17, sin(a) * 0.15), Vector3(1.0, 0.45, 1.0), 8)
				Build.sphere(p, 0.065, Mat.pair(Pal.RED), Vector3(cos(a + 0.5) * 0.26, 0.13, sin(a + 0.5) * 0.26), Vector3(1.0, 1.25, 1.0), 8)
			Build.sphere(p, 0.07, Mat.pair(Pal.WHITE), Vector3(0.0, 0.28, 0.0), Vector3(1.2, 0.5, 1.2), 8)
		1:  # a tall curl
			var from := Vector3.ZERO
			for k in 9:
				var a := k * 0.62
				var to := Vector3(sin(a) * 0.035 * k * 0.8, from.y + 0.12 - k * 0.008, 0.0)
				Critter.stick(p, from, to, 0.035, 0.03, deep)
				from = to
			Build.sphere(p, 0.12, Mat.glow(Color("ffd8f0")), from + Vector3(0.0, 0.08, 0.0), Vector3.ONE, 10)
			for k in 2:
				Build.sphere(p, 0.13, leaf, Vector3(0.1 - 0.2 * k, 0.2 + 0.16 * k, 0.0), Vector3(1.2, 0.3, 0.7), 8)
		2:  # a sunflower that has a cat's face
			Critter.stick(p, Vector3.ZERO, Vector3(0.0, 0.72, 0.0), 0.035, 0.028, deep)
			for k in 8:
				var a := k * TAU / 8.0
				Build.sphere(p, 0.085, Mat.pair(Pal.YELLOW), Vector3(cos(a) * 0.16, 0.78 + sin(a) * 0.16, 0.0), Vector3(1.0, 1.0, 0.45), 7)
			Build.sphere(p, 0.12, Mat.pair(Pal.WOOD), Vector3(0.0, 0.78, -0.02), Vector3(1.0, 1.0, 0.6), 10)
			for side: float in [-1.0, 1.0]:
				Build.sphere(p, 0.016, Mat.glow(Pal.COFFEE), Vector3(0.04 * side, 0.8, -0.092), Vector3.ONE, 5)
				Build.sphere(p, 0.12, leaf, Vector3(0.13 * side, 0.32, 0.0), Vector3(1.2, 0.3, 0.7), 8)
		_:  # a round cactus with a flower
			Build.sphere(p, 0.2, deep, Vector3(0.0, 0.19, 0.0), Vector3(1.0, 1.05, 1.0), 10)
			Build.sphere(p, 0.11, deep, Vector3(0.17, 0.33, 0.0), Vector3.ONE, 8)
			for k in 5:
				var a := k * TAU / 5.0
				Build.sphere(p, 0.05, Mat.pair(Pal.ROSE), Vector3(cos(a) * 0.06, 0.42, sin(a) * 0.06), Vector3.ONE, 6)
			Build.sphere(p, 0.035, Mat.glow(Pal.GOLD), Vector3(0.0, 0.45, 0.0), Vector3.ONE, 6)
