extends Node3D
## (kalastus) The board beside the fishing shop where cats of the town pin their wishes:
## who would like which fish (fisher.gd: orders()). She looks at it with □ and gives the fish
## on the page that opens (ui_orders.gd). On its rim are the stickers she has been given.
## Before the rocket has been mended the board is empty.
##
## home_planet.gd makes this part, sets `world` and adds it to the world.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")
const Items := preload("res://scripts/items.gd")
const Icon := preload("res://scripts/icon.gd")
const Fisher := preload("res://scripts/fisher.gd")
const Tackle := preload("res://scripts/fishing_tackle.gd")
const NOTE := preload("res://shaders/note.gdshader")

## Where it stands, in metres from the middle of the square, and what it is turned to: those
## who walk from the square to the pond pass it.
const AT := Vector2(11.0, 4.9)
const TOWARD := Vector2(8.4, 3.6)
## A child reads it from this near.
const REACH := 1.9
## The middle of the cork, and how far apart the notes are.
const CORK := Vector3(0.0, 0.985, -0.05)
const APART := 0.36
const COLORS := [Pal.ROSE, Pal.YELLOW, Pal.LEAF, Pal.DENIM, Pal.RED, Pal.PLUM, Pal.GINGER]

var world

var _notes: Array[MeshInstance3D] = []
var _small: MeshInstance3D   # the pins and the stickers
var _seen := ""


func _ready() -> void:
	add_to_group("interactable")
	var dir: Vector3 = world.village(AT)
	transform = Transform3D(world.planet.upright_basis(dir, world.village(TOWARD)), world.planet.ground_point(dir))
	world.note_thing(dir)
	Clay.still(self, "fishing_board")
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.9, 0.2)
	shape.shape = box
	shape.position = Vector3(0.0, 0.9, 0.0)
	body.add_child(shape)
	add_child(body)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.30, 0.38)
	sheet.subdivide_depth = 5
	for k in 3:
		var paper := MeshInstance3D.new()
		paper.mesh = sheet
		var paint := ShaderMaterial.new()
		paint.shader = NOTE
		paint.set_shader_parameter(&"pictures", Icon.PAINTED)
		paper.material_override = paint
		paper.position = CORK + Vector3((1 - k) * APART, -0.012 * (k % 2), 0.0)
		paper.rotation_degrees = Vector3(0.0, 180.0, [2.5, -1.5, -3.0][k])
		paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(paper)
		_notes.append(paper)
	_small = MeshInstance3D.new()
	add_child(_small)
	Game.changed.connect(_look)
	_look()


func reach_distance(from: Vector3) -> float:
	if not Fisher.open():
		return INF
	# From in front of it.
	var way := to_local(from)
	if way.z > 0.1:
		return INF
	return maxf(0.0, Vector2(way.x * 0.8, way.z).length() - REACH + 0.9) + 0.6


func prompt() -> String:
	return "[E]  Katso kalatoiveita"


func interact(_player: Node) -> void:
	Game.page_requested.emit("res://scripts/ui_orders.gd", {})


## The notes on the board are the ones on the page.
func _look() -> void:
	var there := Fisher.open()
	var orders: Array = Fisher.orders() if there else []
	var seen := str(orders.map(func(one: Dictionary) -> Array: return [one["fish"], one["many"]]), Fisher.stickers().size(), there)
	if seen == _seen:
		return
	_seen = seen
	for k in _notes.size():
		_notes[k].visible = there
		if not there:
			continue
		var paint: ShaderMaterial = _notes[k].material_override
		var number := Icon.Painted.NAMES.find(orders[k]["fish"])
		var part := Vector4.ZERO
		if number >= 0:
			var whole := Icon.PAINTED.get_size()
			@warning_ignore("integer_division")
			part = Vector4(float(number % Icon.Painted.COLUMNS) * Icon.Painted.CELL / whole.x, float(number / Icon.Painted.COLUMNS) * Icon.Painted.CELL / whole.y,
					Icon.Painted.CELL / whole.x, Icon.Painted.CELL / whole.y)
		paint.set_shader_parameter(&"part", part)
		paint.set_shader_parameter(&"many", int(orders[k]["many"]))
	var model := Node3D.new()
	if there:
		for paper in _notes:
			Build.sphere(model, 0.021, Mat.pair(Pal.RED), paper.position + Vector3(0.0, 0.165, -0.022), Vector3.ONE, 9)
		var stickers := Fisher.stickers()
		for k in range(maxi(0, stickers.size() - 26), stickers.size()):
			_stick(model, k, int(stickers[k]))
	_small.mesh = Tackle.melt(model) if model.get_child_count() > 0 else null
	if _small.mesh != null and _small.material_override == null:
		var ink := ShaderMaterial.new()
		ink.shader = Tackle.PAINTED
		_small.material_override = ink
	model.free()


## A round sticker with a white edge, somewhere on the wooden rim.
func _stick(model: Node3D, k: int, what: int) -> void:
	var n := k * 11 % 26
	var at := Vector3.ZERO
	if n < 9:
		at = Vector3(-0.56 + n * 0.14, 0.352, 0.0)
	elif n < 18:
		at = Vector3(0.56 - (n - 9) * 0.14, -0.352, 0.0)
	else:
		at = Vector3(0.598 * (1.0 if n % 2 == 0 else -1.0), -0.24 + floorf((n - 18) * 0.5) * 0.16, 0.0)
	at += Vector3(CORK.x, CORK.y, -0.036) + Vector3(sin(k * 5.1), cos(k * 3.7), 0.0) * 0.008
	Build.cylinder(model, 0.030, 0.030, 0.004, Mat.pair(Pal.WHITE), at, Vector3(90.0, 0.0, 0.0))
	Build.cylinder(model, 0.021, 0.021, 0.007, Mat.pair(COLORS[what % COLORS.size()]), at + Vector3(0.0, 0.0, -0.001), Vector3(90.0, 0.0, 0.0))
