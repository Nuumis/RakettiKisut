extends Node3D
## Her home from the inside: one big room. Every planet has the same house
## (house.gd), and every door leads here. In the room there is:
##   - a bed: sleeping saves the game ("Hyvää yötä!")
##   - the coat rack, with all the clothes she is not wearing
##   - a fireplace, where fish and mushrooms can be cooked
##   - a wall where every kind of fish she has caught hangs on a plaque
##   - spots for furniture from the goods shop: a rug, a lamp, a plant, a chair
## □ at the door takes her out again, on the planet where she came in.
##
## The room is not inside the house you see: it floats far above it, closed in
## on every side, so it can be roomy and simple. While she is there,
## player.indoors is true.
##
## space.gd makes this and sets `space`.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Rack := preload("res://scripts/rack.gd")
const Campfire := preload("res://scripts/campfire.gd")

## Where the room is: about this far from the middle of the planet she is on,
## straight above the house. No other planet comes this near.
const ROOM_HEIGHT := 170.0
## The room's size: width, height of the walls, depth.
const ROOM := Vector3(11.0, 3.4, 8.5)
const FADE := 0.25

## Set by space.gd before this is added to it.
var space

var _room: Node3D
var _fish_wall: Node3D
var _shown_fish := []
var _furniture := {}  # item id -> its node in the room
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	_room = Node3D.new()
	add_child(_room)
	_build_room()
	_room.visible = false  # it floats out in space, where the rocket flies
	Game.changed.connect(_refresh)
	_refresh()

	var screen := CanvasLayer.new()
	screen.layer = 9  # under the messages and the pause menu (hud.gd is on 10)
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_fade = ColorRect.new()
	_fade.color = Pal.LEMON
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_fade.size = Vector2(4000.0, 3000.0)
	screen.add_child(_fade)


## Puts the room above the house on the planet she is on now.
func settle() -> void:
	var house: Node3D = space.here.house
	var up: Vector3 = space.here.planet.up_at(house.global_position)
	_room.global_transform = Transform3D(house.global_basis.orthonormalized(), house.global_position + up * (ROOM_HEIGHT - space.here.planet.ground_radius))


## Takes her inside (true) or back outside (false), with a short fade.
func go(inside: bool) -> void:
	if _busy:
		return
	_busy = true
	Sfx.play("open")
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, FADE)
	tween.tween_callback(_move.bind(inside))
	tween.tween_property(_fade, "modulate:a", 0.0, FADE)
	tween.tween_callback(func() -> void: _busy = false)


func _move(inside: bool) -> void:
	var player: CharacterBody3D = space.player
	if player.riding:
		return  # she climbed into the rocket while the door was opening
	_room.visible = inside
	if inside:
		player.indoors = true
		# Far enough in that the camera fits between her and the door.
		var spot := _room.global_transform * Vector3(0.0, 0.05, -ROOM.z * 0.5 + 2.4)
		player.global_transform = Transform3D(_room.global_basis.rotated(_room.global_basis.y, PI), spot)
		player.facing = _room.global_basis.z
		player.velocity = Vector3.ZERO
		space.rig.snap_to(player)
	else:
		player.indoors = false
		player.place(space.here.house.way_out(), space.here.house.view_out())


## The bed: sleeping saves the game.
func sleep() -> void:
	if _busy:
		return
	_busy = true
	var saved := Game.save_game()
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.6)
	tween.tween_callback(func() -> void:
		Sfx.play("sparkle")
		if saved:
			Game.toast.emit("Hyvää yötä! Peli on tallennettu."))
	tween.tween_interval(1.0)
	tween.tween_property(_fade, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func() -> void: _busy = false)


# ------------------------------------------------------------ the room

func _build_room() -> void:
	var wood := Mat.cel(Color("c4935f"), Color("9a6d44"))
	var wall := Mat.pair(Pal.CREAM)
	var trim := Mat.pair(Pal.WOOD)
	var w := ROOM.x
	var h := ROOM.y
	var d := ROOM.z
	# Floor, walls, ceiling: all solid, closed on every side.
	_slab(Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0.0, -0.1, 0.0), wood)
	_slab(Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0.0, h + 0.1, 0.0), Mat.cel(Color("efe6c4"), Color("cfc39c")))
	for side in [-1.0, 1.0]:
		_slab(Vector3(0.2, h, d), Vector3(side * (w * 0.5 + 0.1), h * 0.5, 0.0), wall)
		_slab(Vector3(w, h, 0.2), Vector3(0.0, h * 0.5, side * (d * 0.5 + 0.1)), wall)
	# Skirting along the walls and a beam across the ceiling.
	for side in [-1.0, 1.0]:
		Build.box(_room, Vector3(0.05, 0.15, d), trim, Vector3(side * (w * 0.5 - 0.02), 0.07, 0.0))
		Build.box(_room, Vector3(w, 0.15, 0.05), trim, Vector3(0.0, 0.07, side * (d * 0.5 - 0.02)))
	Build.box(_room, Vector3(0.25, 0.25, d), trim, Vector3(0.0, h - 0.12, 0.0))
	# More beams, and panels along the lower half of the walls.
	for x in [-0.33, 0.33]:
		Build.box(_room, Vector3(0.2, 0.2, d), trim, Vector3(w * x, h - 0.1, 0.0))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			Build.box(_room, Vector3(0.22, h, 0.22), trim, Vector3(x * (w * 0.5 - 0.08), h * 0.5, z * (d * 0.5 - 0.08)))
	for side in [-1.0, 1.0]:
		Build.box(_room, Vector3(0.04, 0.85, d), Mat.pair(Pal.CLOVER), Vector3(side * (w * 0.5 - 0.02), 0.5, 0.0))
		Build.box(_room, Vector3(0.07, 0.07, d), trim, Vector3(side * (w * 0.5 - 0.03), 0.95, 0.0))
		Build.box(_room, Vector3(w, 0.85, 0.04), Mat.pair(Pal.CLOVER), Vector3(0.0, 0.5, side * (d * 0.5 - 0.02)))
		Build.box(_room, Vector3(w, 0.07, 0.07), trim, Vector3(0.0, 0.95, side * (d * 0.5 - 0.03)))
	# Windows with sunny light in them: beside the door, and one over the bed.
	_window(Vector3(-2.6, 1.85, -d * 0.5 + 0.03), 0.0)
	_window(Vector3(2.6, 1.85, -d * 0.5 + 0.03), 0.0)
	_window(Vector3(w * 0.5 - 0.03, 1.95, d * 0.5 - 1.9), 90.0)
	# The door back out, at the front (-Z): the other side of the green one.
	for layer in [[0.64, 0.08, Mat.pair(Pal.WOOD)], [0.5, 0.14, Mat.pair(Pal.LEAF)]]:
		var half: float = layer[0]
		Build.box(_room, Vector3(half * 2.0, 1.55, layer[1]), layer[2], Vector3(0.0, 0.775, -d * 0.5 + 0.02))
		Build.cylinder(_room, half, half, layer[1], layer[2], Vector3(0.0, 1.55, -d * 0.5 + 0.02), Vector3(90.0, 0.0, 0.0), 20)
	Build.sphere(_room, 0.06, Mat.glow(Pal.GOLD), Vector3(0.32, 0.9, -d * 0.5 + 0.13), Vector3.ONE, 6)
	Build.box(_room, Vector3(1.3, 0.02, 0.8), Mat.pair(Pal.RED), Vector3(0.0, 0.01, -d * 0.5 + 0.75))
	var door := Door.new()
	door.home = self
	door.position = Vector3(0.0, 0.0, -d * 0.5 + 0.7)
	_room.add_child(door)
	# Warm lamps hanging from the beams.
	for x in [-0.33, 0.33]:
		var at := Vector3(w * x, 0.0, 0.0)
		Build.cylinder(_room, 0.012, 0.012, 0.4, Mat.pair(Pal.DARK), at + Vector3(0.0, h - 0.35, 0.0), Vector3.ZERO, 5)
		Build.cylinder(_room, 0.05, 0.34, 0.25, Mat.pair(Pal.RED), at + Vector3(0.0, h - 0.6, 0.0), Vector3.ZERO, 12)
		Build.sphere(_room, 0.11, Mat.glow(Pal.GOLD), at + Vector3(0.0, h - 0.74, 0.0), Vector3.ONE, 8)
		var lamp := OmniLight3D.new()
		lamp.position = at + Vector3(0.0, h - 1.0, 0.0)
		lamp.light_color = Color(1.0, 0.88, 0.66)
		lamp.light_energy = 1.5
		lamp.omni_range = 7.5
		lamp.shadow_enabled = false
		_room.add_child(lamp)
	_build_fireplace(Vector3(-w * 0.5 + 0.35, 0.0, 0.6))
	_build_kitchen(Vector3(-w * 0.5 + 0.4, 0.0, -2.45))

	# The bed in the back right corner.
	var bed := Node3D.new()
	bed.position = Vector3(w * 0.5 - 1.1, 0.0, d * 0.5 - 1.3)
	_room.add_child(bed)
	Build.box(bed, Vector3(1.4, 0.45, 2.1), trim, Vector3(0.0, 0.22, 0.0))
	Build.box(bed, Vector3(1.3, 0.2, 2.0), Mat.pair(Pal.WHITE), Vector3(0.0, 0.52, 0.0))
	Build.box(bed, Vector3(1.32, 0.14, 1.3), Mat.pair(Pal.RED), Vector3(0.0, 0.6, -0.33))
	Build.box(bed, Vector3(0.7, 0.16, 0.4), Mat.pair(Pal.CREAM), Vector3(0.0, 0.66, 0.72))
	Build.box(bed, Vector3(1.4, 0.9, 0.1), trim, Vector3(0.0, 0.45, 1.05))
	Decor.solid_box(bed, Vector3(1.4, 0.7, 2.1), Vector3(0.0, 0.35, 0.0))
	var bed_spot := Spot.new()
	bed_spot.label = "[E]  Nuku"
	bed_spot.action = sleep
	bed_spot.position = Vector3(-1.0, 0.0, 0.0)
	bed.add_child(bed_spot)

	# The coat rack stands along the right wall, facing into the room.
	var rack := Rack.new()
	rack.position = Vector3(w * 0.5 - 0.45, 0.0, -1.7)
	rack.rotation_degrees.y = 90.0
	_room.add_child(rack)
	var dark := Mat.pair(Pal.DARK)

	# The fish wall: the back wall, left of the bed.
	_fish_wall = Build.pivot(_room, Vector3(-1.3, 0.0, d * 0.5 - 0.05))
	var sign := Label3D.new()
	sign.text = "KALAKIRJA"
	sign.font_size = 64
	sign.pixel_size = 0.005
	sign.modulate = Pal.COFFEE
	sign.outline_size = 0
	sign.position = Vector3(0.0, 3.0, -0.04)
	sign.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_fish_wall.add_child(sign)

	# Furniture, shown only once bought.
	var rug := Node3D.new()
	Build.cylinder(rug, 1.3, 1.3, 0.02, Mat.pair(Pal.ROSE), Vector3(0.0, 0.01, 0.0), Vector3.ZERO, 20)
	Build.cylinder(rug, 0.9, 0.9, 0.025, Mat.pair(Pal.CREAM), Vector3(0.0, 0.012, 0.0), Vector3.ZERO, 20)
	Build.cylinder(rug, 0.45, 0.45, 0.03, Mat.pair(Pal.RED), Vector3(0.0, 0.014, 0.0), Vector3.ZERO, 16)
	rug.scale = Vector3(1.25, 1.0, 1.25)
	_furnish("furn_rug", rug, Vector3(-2.2, 0.0, 0.7))
	var stand_lamp := Node3D.new()
	Build.cylinder(stand_lamp, 0.18, 0.22, 0.06, dark, Vector3(0.0, 0.03, 0.0), Vector3.ZERO, 10)
	Build.cylinder(stand_lamp, 0.025, 0.025, 1.5, dark, Vector3(0.0, 0.78, 0.0), Vector3.ZERO, 6)
	Build.cylinder(stand_lamp, 0.16, 0.3, 0.35, Mat.pair(Pal.YELLOW), Vector3(0.0, 1.6, 0.0), Vector3.ZERO, 10)
	var warm := OmniLight3D.new()
	warm.position = Vector3(0.0, 1.45, 0.0)
	warm.light_color = Color(1.0, 0.85, 0.55)
	warm.light_energy = 1.2
	warm.omni_range = 3.5
	warm.shadow_enabled = false
	stand_lamp.add_child(warm)
	_furnish("furn_lamp", stand_lamp, Vector3(-w * 0.5 + 0.7, 0.0, d * 0.5 - 0.8))
	var plant := Node3D.new()
	Build.cylinder(plant, 0.2, 0.15, 0.35, Mat.pair(Pal.GINGER), Vector3(0.0, 0.17, 0.0), Vector3.ZERO, 10)
	for k in 5:
		var a := k * TAU / 5.0
		Build.sphere(plant, 0.22, Mat.pair(Pal.LEAF), Vector3(cos(a) * 0.15, 0.6 + (k % 2) * 0.15, sin(a) * 0.15),
				Vector3(0.8, 1.2, 0.8), 8)
	_furnish("furn_plant", plant, Vector3(2.2, 0.0, d * 0.5 - 0.5))
	var chair := Node3D.new()
	var cloth := Mat.pair(Pal.LEAF)
	Build.box(chair, Vector3(0.9, 0.4, 0.8), cloth, Vector3(0.0, 0.3, 0.0))
	Build.box(chair, Vector3(0.9, 0.7, 0.2), cloth, Vector3(0.0, 0.7, 0.35))
	for side in [-1.0, 1.0]:
		Build.box(chair, Vector3(0.18, 0.55, 0.8), cloth, Vector3(side * 0.45, 0.45, 0.0))
	Decor.solid_box(chair, Vector3(1.0, 0.7, 0.9), Vector3(0.0, 0.35, 0.0))
	_furnish("furn_chair", chair, Vector3(-2.5, 0.0, 2.0), 60.0)

	# A round table with two stools and a cake, in the middle of the floor.
	var table := Build.pivot(_room, Vector3(1.5, 0.0, 0.6))
	Build.cylinder(table, 0.75, 0.75, 0.07, trim, Vector3(0.0, 0.52, 0.0), Vector3.ZERO, 18)
	Build.cylinder(table, 0.08, 0.1, 0.5, dark, Vector3(0.0, 0.25, 0.0), Vector3.ZERO, 8)
	Build.cylinder(table, 0.3, 0.36, 0.06, dark, Vector3(0.0, 0.03, 0.0), Vector3.ZERO, 12)
	Build.cylinder(table, 0.26, 0.26, 0.03, Mat.pair(Pal.WHITE), Vector3(0.1, 0.57, 0.0), Vector3.ZERO, 14)
	Build.cylinder(table, 0.2, 0.2, 0.14, Mat.pair(Pal.ROSE), Vector3(0.1, 0.65, 0.0), Vector3.ZERO, 14)
	Build.cylinder(table, 0.205, 0.205, 0.04, Mat.pair(Pal.WHITE), Vector3(0.1, 0.73, 0.0), Vector3.ZERO, 14)
	for k in 5:
		var a := k * TAU / 5.0
		Build.sphere(table, 0.035, Mat.pair(Pal.RED), Vector3(0.1 + cos(a) * 0.13, 0.77, sin(a) * 0.13), Vector3.ONE, 6)
	Decor.solid_cylinder(table, 0.75, 0.85)
	for at in [Vector3(1.05, 0.0, 0.35), Vector3(-0.95, 0.0, -0.45)]:
		Build.cylinder(table, 0.24, 0.24, 0.07, Mat.pair(Pal.RED), at + Vector3(0.0, 0.34, 0.0), Vector3.ZERO, 12)
		for k in 3:
			var leg := Build.pivot(table, at, Vector3(0.0, k * 120.0, 0.0))
			Build.cylinder(leg, 0.025, 0.03, 0.36, dark, Vector3(0.0, 0.16, 0.14), Vector3(-14.0, 0.0, 0.0), 6)


## A window full of sunshine with red curtains. `turn` 0 looks out to the
## front, 90 to the right.
func _window(at: Vector3, turn: float) -> void:
	var win := Build.pivot(_room, at, Vector3(0.0, -turn, 0.0))
	Build.box(win, Vector3(1.5, 1.1, 0.06), Mat.pair(Pal.WOOD))
	Build.box(win, Vector3(1.34, 0.94, 0.08), Mat.glow(Color("fff6c8")))
	Build.box(win, Vector3(0.06, 0.94, 0.1), Mat.pair(Pal.WOOD))
	Build.box(win, Vector3(1.34, 0.06, 0.1), Mat.pair(Pal.WOOD))
	Build.cylinder(win, 0.03, 0.03, 2.1, Mat.pair(Pal.DARK), Vector3(0.0, 0.68, 0.1), Vector3(0.0, 0.0, 90.0), 6)
	for side in [-1.0, 1.0]:
		for k in 3:
			Build.cylinder(win, 0.08, 0.1, 1.3, Mat.pair(Pal.RED), Vector3((0.72 + k * 0.11) * side, 0.02, 0.1), Vector3.ZERO, 7)


## The fireplace on the left wall. The fire in it works like a campfire.
func _build_fireplace(at: Vector3) -> void:
	var place := Build.pivot(_room, at, Vector3(0.0, -90.0, 0.0))  # its front (-Z) is toward the room
	var stone := Mat.pair(Pal.ROCK)
	for side in [-1.0, 1.0]:
		Build.box(place, Vector3(0.45, 1.3, 0.7), stone, Vector3(0.85 * side, 0.65, 0.0))
	Build.box(place, Vector3(2.15, 0.4, 0.7), stone, Vector3(0.0, 1.45, 0.0))
	Build.box(place, Vector3(1.3, ROOM.y - 1.6, 0.5), stone, Vector3(0.0, 1.6 + (ROOM.y - 1.6) * 0.5, 0.08))
	Build.box(place, Vector3(2.4, 0.1, 0.85), Mat.pair(Pal.WOOD), Vector3(0.0, 1.7, -0.04))
	Build.box(place, Vector3(1.3, 1.3, 0.1), Mat.pair(Pal.DARK), Vector3(0.0, 0.65, 0.28))
	Build.box(place, Vector3(2.15, 0.06, 1.2), stone, Vector3(0.0, 0.02, -0.25))
	# Things on the shelf above it: a little rocket and two candles.
	var toy := Decor.rocket()
	for body in toy.find_children("*", "StaticBody3D", true, false):
		body.free()
	toy.scale = Vector3.ONE * 0.11
	toy.position = Vector3(0.0, 1.75, -0.1)
	place.add_child(toy)
	for x in [-0.75, 0.75]:
		Build.cylinder(place, 0.05, 0.05, 0.22, Mat.pair(Pal.WHITE), Vector3(x, 1.86, -0.1), Vector3.ZERO, 8)
		Build.sphere(place, 0.04, Mat.glow(Pal.GOLD), Vector3(x, 2.02, -0.1), Vector3(0.8, 1.5, 0.8), 6)
	var fire := Campfire.new()
	fire.gives_light = true
	fire.in_fireplace = true
	fire.position = Vector3(0.0, 0.05, -0.05)
	place.add_child(fire)
	Decor.solid_box(place, Vector3(2.2, 2.0, 0.75), Vector3(0.0, 1.0, 0.0))


## A counter with a sink, cupboards above it and jars on a shelf.
func _build_kitchen(at: Vector3) -> void:
	var place := Build.pivot(_room, at, Vector3(0.0, -90.0, 0.0))
	var wood := Mat.pair(Pal.WOOD)
	Build.box(place, Vector3(2.7, 0.78, 0.65), Mat.pair(Pal.LEAF), Vector3(0.0, 0.39, 0.0))
	Build.box(place, Vector3(2.8, 0.07, 0.75), wood, Vector3(0.0, 0.81, -0.02))
	for x in [-0.9, 0.0, 0.9]:
		Build.box(place, Vector3(0.78, 0.58, 0.03), Mat.pair(Pal.GRASS), Vector3(x, 0.4, -0.34))
		Build.sphere(place, 0.035, Mat.glow(Pal.GOLD), Vector3(x + 0.28, 0.52, -0.37), Vector3.ONE, 6)
	Build.box(place, Vector3(0.6, 0.04, 0.42), Mat.pair(Pal.GREY), Vector3(0.75, 0.84, 0.0))
	Build.cylinder(place, 0.025, 0.025, 0.3, Mat.pair(Pal.GREY), Vector3(0.75, 0.98, 0.2), Vector3.ZERO, 6)
	Build.box(place, Vector3(0.04, 0.04, 0.2), Mat.pair(Pal.GREY), Vector3(0.75, 1.12, 0.11))
	Build.box(place, Vector3(2.5, 0.06, 0.32), wood, Vector3(0.0, 1.5, 0.14))
	var jars := [Pal.RED, Pal.YELLOW, Pal.ROSE, Pal.CLOVER, Pal.PLUM, Pal.GINGER]
	for i in jars.size():
		Build.cylinder(place, 0.09, 0.09, 0.2, Mat.pair(jars[i]), Vector3(-1.0 + i * 0.4, 1.63, 0.14), Vector3.ZERO, 9)
		Build.cylinder(place, 0.095, 0.095, 0.04, Mat.pair(Pal.CREAM), Vector3(-1.0 + i * 0.4, 1.75, 0.14), Vector3.ZERO, 9)
	Build.cylinder(place, 0.17, 0.15, 0.2, Mat.pair(Pal.RED), Vector3(-0.75, 0.95, 0.0), Vector3.ZERO, 12)
	Build.cylinder(place, 0.175, 0.175, 0.03, Mat.pair(Pal.RED), Vector3(-0.75, 1.06, 0.0), Vector3.ZERO, 12)
	Build.sphere(place, 0.03, Mat.pair(Pal.DARK), Vector3(-0.75, 1.1, 0.0), Vector3.ONE, 6)
	Decor.solid_box(place, Vector3(2.8, 1.2, 0.75), Vector3(0.0, 0.6, 0.0))


func _slab(size: Vector3, at: Vector3, mat: Material) -> void:
	Build.box(_room, size, mat, at)
	Decor.solid_box(_room, size, at)


func _furnish(id: String, node: Node3D, at: Vector3, turn := 0.0) -> void:
	node.position = at
	node.rotation_degrees.y = turn
	_room.add_child(node)
	_furniture[id] = node


## Shows the furniture she owns and a fish for every kind she has caught.
func _refresh() -> void:
	for id in _furniture:
		var node: Node3D = _furniture[id]
		var owned := Game.has(id)
		node.visible = owned
		for body in node.find_children("*", "StaticBody3D", true, false):
			(body as StaticBody3D).collision_layer = 1 if owned else 0
	var kinds := []
	for id in Game.Items.FISH:
		if int(Game.caught().get(id, 0)) > 0:
			kinds.append(id)
	# The wall is built again only when there is a new kind of fish on it.
	if kinds == _shown_fish:
		return
	_shown_fish = kinds
	for child in _fish_wall.get_children():
		if child.has_meta("plaque"):
			child.queue_free()
	for i in kinds.size():
		var plaque := Build.pivot(_fish_wall, Vector3(-1.95 + (i % 4) * 1.3, 2.55 - floori(i / 4.0) * 0.68, -0.02))
		plaque.set_meta("plaque", true)
		Build.box(plaque, Vector3(0.8, 0.5, 0.05), Mat.pair(Pal.WOOD), Vector3.ZERO)
		var fish := Decor.fish(kinds[i])
		fish.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		fish.position = Vector3(0.0, 0.0, -0.08)
		plaque.add_child(fish)


# ------------------------------------------------------------ small helpers

## The door back out.
class Door extends Node3D:
	var home

	func _ready() -> void:
		add_to_group("interactable")

	func reach_distance(from: Vector3) -> float:
		return from.distance_to(global_position)

	func prompt() -> String:
		return "[E]  Ulos"

	func interact(_who: Node) -> void:
		home.go(false)


## A place in the room where □ does something (the bed).
class Spot extends Node3D:
	var label := ""
	var action: Callable

	func _ready() -> void:
		add_to_group("interactable")

	func reach_distance(from: Vector3) -> float:
		return from.distance_to(global_position) + 0.2

	func prompt() -> String:
		return label

	func interact(_who: Node) -> void:
		action.call()
