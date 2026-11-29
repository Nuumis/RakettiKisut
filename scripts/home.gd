extends Node3D
## Her home: a cottage in the day town. □ at the door takes her inside (the
## screen fades), where there is:
##   - a bed: sleeping saves the game ("Hyvää yötä!")
##   - a coat rack for changing clothes (the same window as the shop's rack)
##   - a wall where every kind of fish she has caught hangs on a plaque
##   - spots for furniture from the goods shop: a rug, a lamp, a plant, a chair
## □ at the door inside takes her back out.
##
## The room is not inside the cottage you see: it floats far out in space
## above it, closed in on every side, so it can be roomy and simple. While she
## is there, player.indoors is true.
##
## world.gd makes this part, sets `world` and adds it to the world.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Rack := preload("res://scripts/rack.gd")

## Where the room is: this far from the planet's centre, straight above the cottage.
const ROOM_HEIGHT := 400.0
## The room's size: width, height of the walls, depth.
const ROOM := Vector3(7.0, 3.0, 6.0)
const FADE := 0.25

## Set by world.gd before this part is added to the world.
var world

var _cottage: Node3D
var _room: Node3D
var _fish_wall: Node3D
var _furniture := {}  # item id -> its node in the room
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	var dir: Vector3 = world.village(world.HOME_AT)
	var toward: Vector3 = world.village(Vector2.ZERO)
	var maker: Node3D = load("res://scripts/night_town.gd").new()
	_cottage = maker.call("_cottage", Vector3(4.6, 2.4, 4.2), Pal.CREAM, Pal.RED, 0.0, 1.0)
	maker.free()
	world.stand(_cottage, dir, toward)
	var door := Door.new()
	door.home = self
	door.outside = true
	door.position = Vector3(0.0, 0.0, -2.6)
	_cottage.add_child(door)

	_room = Node3D.new()
	_room.transform = Transform3D(world.planet.upright_basis(dir, toward), dir * ROOM_HEIGHT)
	add_child(_room)
	_build_room()
	Game.changed.connect(_refresh)
	_refresh()

	var screen := CanvasLayer.new()
	screen.layer = 20
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_fade = ColorRect.new()
	_fade.color = Pal.LEMON
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_fade.size = Vector2(4000.0, 3000.0)
	screen.add_child(_fade)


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
	var player: CharacterBody3D = world.player
	if inside:
		player.indoors = true
		var spot := _room.global_transform * Vector3(0.0, 0.05, -ROOM.z * 0.5 + 1.0)
		player.global_transform = Transform3D(_room.global_basis.rotated(_room.global_basis.y, PI), spot)
		player.facing = _room.global_basis.z
		player.velocity = Vector3.ZERO
		world.rig.snap_to(player)
	else:
		player.indoors = false
		var out := _cottage.global_transform * Vector3(0.0, 0.0, -3.4)
		player.place(out.normalized(), world.village(Vector2.ZERO))


## The bed: sleeping saves the game.
func sleep() -> void:
	if _busy:
		return
	_busy = true
	Game.save_game()
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.6)
	tween.tween_callback(func() -> void:
		Sfx.play("sparkle")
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
	# A window with sunny light in it, on the left wall.
	Build.box(_room, Vector3(0.06, 1.0, 1.3), Mat.pair(Pal.DARK), Vector3(-w * 0.5 + 0.02, 1.6, 0.6))
	Build.box(_room, Vector3(0.07, 0.86, 1.16), Mat.glow(Color("fff6c8")), Vector3(-w * 0.5 + 0.03, 1.6, 0.6))
	# The door back out, at the front (-Z).
	Build.box(_room, Vector3(1.0, 1.9, 0.08), Mat.pair(Pal.WOOD), Vector3(0.0, 0.95, -d * 0.5 + 0.02))
	Build.sphere(_room, 0.05, Mat.glow(Pal.GOLD), Vector3(0.32, 0.95, -d * 0.5 + 0.08), Vector3.ONE, 6)
	var door := Door.new()
	door.home = self
	door.outside = false
	door.position = Vector3(0.0, 0.0, -d * 0.5 + 0.7)
	_room.add_child(door)
	# A warm light hanging from the beam.
	Build.cylinder(_room, 0.0, 0.3, 0.25, Mat.pair(Pal.RED), Vector3(0.0, h - 0.5, 0.0), Vector3.ZERO, 10)
	Build.sphere(_room, 0.1, Mat.glow(Pal.GOLD), Vector3(0.0, h - 0.66, 0.0), Vector3.ONE, 8)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, h - 0.8, 0.0)
	lamp.light_color = Color(1.0, 0.88, 0.66)
	lamp.light_energy = 1.6
	lamp.omni_range = 7.0
	lamp.shadow_enabled = false
	_room.add_child(lamp)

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

	# The coat rack by the door.
	var rack := Build.pivot(_room, Vector3(w * 0.5 - 0.6, 0.0, -d * 0.5 + 0.7))
	var dark := Mat.pair(Pal.DARK)
	Build.cylinder(rack, 0.04, 0.05, 1.8, dark, Vector3(0.0, 0.9, 0.0), Vector3.ZERO, 8)
	Build.cylinder(rack, 0.22, 0.26, 0.08, dark, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, 10)
	for k in 4:
		var hook := Build.pivot(rack, Vector3(0.0, 1.7, 0.0), Vector3(0.0, k * 90.0 + 45.0, 0.0))
		Build.box(hook, Vector3(0.04, 0.04, 0.26), dark, Vector3(0.0, 0.03, -0.13), Vector3(25.0, 0.0, 0.0))
	rack.add_child(Rack.new())
	Decor.solid_cylinder(rack, 0.2, 1.8)

	# The fish wall: the back wall, left of the bed.
	_fish_wall = Build.pivot(_room, Vector3(-0.8, 0.0, d * 0.5 - 0.05))
	var sign := Label3D.new()
	sign.text = "KALAKIRJA"
	sign.font_size = 64
	sign.pixel_size = 0.005
	sign.modulate = Pal.COFFEE
	sign.outline_size = 0
	sign.position = Vector3(0.0, 2.45, -0.04)
	sign.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_fish_wall.add_child(sign)

	# Furniture, shown only once bought.
	var rug := Node3D.new()
	Build.cylinder(rug, 1.3, 1.3, 0.02, Mat.pair(Pal.ROSE), Vector3(0.0, 0.01, 0.0), Vector3.ZERO, 20)
	Build.cylinder(rug, 0.9, 0.9, 0.025, Mat.pair(Pal.CREAM), Vector3(0.0, 0.012, 0.0), Vector3.ZERO, 20)
	Build.cylinder(rug, 0.45, 0.45, 0.03, Mat.pair(Pal.RED), Vector3(0.0, 0.014, 0.0), Vector3.ZERO, 16)
	_furnish("furn_rug", rug, Vector3(-0.6, 0.0, -0.2))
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
	_furnish("furn_lamp", stand_lamp, Vector3(-w * 0.5 + 0.6, 0.0, d * 0.5 - 0.6))
	var plant := Node3D.new()
	Build.cylinder(plant, 0.2, 0.15, 0.35, Mat.pair(Pal.GINGER), Vector3(0.0, 0.17, 0.0), Vector3.ZERO, 10)
	for k in 5:
		var a := k * TAU / 5.0
		Build.sphere(plant, 0.22, Mat.pair(Pal.LEAF), Vector3(cos(a) * 0.15, 0.6 + (k % 2) * 0.15, sin(a) * 0.15),
				Vector3(0.8, 1.2, 0.8), 8)
	_furnish("furn_plant", plant, Vector3(-w * 0.5 + 0.5, 0.0, -0.4))
	var chair := Node3D.new()
	var cloth := Mat.pair(Pal.LEAF)
	Build.box(chair, Vector3(0.9, 0.4, 0.8), cloth, Vector3(0.0, 0.3, 0.0))
	Build.box(chair, Vector3(0.9, 0.7, 0.2), cloth, Vector3(0.0, 0.7, 0.35))
	for side in [-1.0, 1.0]:
		Build.box(chair, Vector3(0.18, 0.55, 0.8), cloth, Vector3(side * 0.45, 0.45, 0.0))
	Decor.solid_box(chair, Vector3(1.0, 0.7, 0.9), Vector3(0.0, 0.35, 0.0))
	_furnish("furn_chair", chair, Vector3(1.2, 0.0, 0.0), 200.0)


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
	for child in _fish_wall.get_children():
		if child.has_meta("plaque"):
			child.queue_free()
	var kinds := []
	for id in Game.Items.FISH:
		if int(Game.caught().get(id, 0)) > 0:
			kinds.append(id)
	for i in kinds.size():
		var plaque := Build.pivot(_fish_wall, Vector3(-1.5 + (i % 4) * 1.0, 1.9 - floori(i / 4.0) * 0.8, -0.02))
		plaque.set_meta("plaque", true)
		Build.box(plaque, Vector3(0.8, 0.5, 0.05), Mat.pair(Pal.WOOD), Vector3.ZERO)
		var fish := Decor.fish(kinds[i])
		fish.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		fish.position = Vector3(0.0, 0.0, -0.08)
		plaque.add_child(fish)


# ------------------------------------------------------------ small helpers

## A door: inside or out.
class Door extends Node3D:
	var home
	var outside := true

	func _ready() -> void:
		add_to_group("interactable")

	func reach_distance(from: Vector3) -> float:
		return from.distance_to(global_position)

	func prompt() -> String:
		return "[E]  Mene kotiin" if outside else "[E]  Ulos"

	func interact(_who: Node) -> void:
		home.go(outside)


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
