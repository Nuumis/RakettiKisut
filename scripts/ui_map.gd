extends Control
## The maps, a page of its own: paper that unrolls with a rustle.
##
##     Game.page_requested.emit("res://scripts/ui_map.gd", {})               the whole planet
##     Game.page_requested.emit("res://scripts/ui_map.gd", {"treasure": 0})  her first treasure map
##     Game.page_requested.emit("res://scripts/ui_map.gd", {"finds": "king_cup"})  the treasures she has found
##
## The map of the whole planet shows the names of the places, and herself as a small cat
## face that looks where she looks. A treasure map does not show her: finding her own way by
## the landmarks is the game. L1 and R1 turn from one map to the next.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Block := preload("res://scripts/ui_button.gd")
const PlanetMap := preload("res://scripts/planet_map.gd")
const Maps := preload("res://scripts/treasure/maps.gd")
const Noises := preload("res://scripts/treasure/noises.gd")
const Cabinet := preload("res://scripts/treasure/cabinet.gd")
const Treasures := preload("res://scripts/treasures.gd")
const Pen := preload("res://scripts/treasure/pen.gd")
const ROLL := preload("res://shaders/map_roll.gdshader")
const GRAIN := preload("res://ui/paper.png")

## How big the map of the whole planet is on the screen (720 from top to bottom).
const WHOLE := Vector2(1200.0, 652.0)
## How far from the top the middle of every sheet is.
const MIDDLE := 341.0
## How long a sheet takes to unroll and to roll up, in seconds.
const UNROLL := 0.62
const ROLL_UP := 0.24

var hud
var info := {}

var world: Node3D
var sheets := []       # what one can turn to: {"kind": "planet"} or {"kind": "treasure", "number": 0}
var shown := 0
var paper: Control     # the sheet that lies open

var _row: Row
var _shut: Block


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var space: Node = get_tree().root.find_child("Space", true, false)
	world = space.home
	sheets = [{"kind": "planet"}]
	for i in Maps.all().size():
		sheets.append({"kind": "treasure", "number": i})
	if Treasures.found().size() > 0:
		sheets.append({"kind": "finds"})
	shown = clampi(int(info.get("treasure", -1)) + 1, 0, sheets.size() - 1)
	if info.has("finds"):
		shown = sheets.size() - 1
	_shut = Block.new("Sulje", "ps_circle", "quiet", 32.0)
	_shut.focus_mode = Control.FOCUS_NONE
	_shut.pressed.connect(func() -> void: hud.step_back())
	add_child(_shut)
	_row = Row.new()
	_row.sheets = sheets
	_row.visible = sheets.size() > 1
	_row.picked.connect(func(which: int) -> void: _go_to(which, 1 if which > shown else -1))
	add_child(_row)
	resized.connect(_put_in_place)
	_put_in_place()
	_open(0)


func _put_in_place() -> void:
	_shut.size = Vector2(134.0, 50.0)
	_shut.position = Vector2(size.x * 0.5 + 466.0, size.y - 54.0)
	_row.size = Vector2(120.0 + 54.0 * sheets.size(), 50.0)
	_row.position = Vector2((size.x - _row.size.x) * 0.5, size.y - 53.0)
	if paper != null:
		paper.position = _rest_of(paper)


func _rest_of(of: Control) -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.5 - 360.0 + MIDDLE) - of.size * 0.5


## L1 and R1.
func turn(step: int) -> void:
	if sheets.size() > 1:
		_go_to(posmod(shown + step, sheets.size()), step)


func _go_to(which: int, step: int) -> void:
	if which == shown:
		return
	shown = which
	paper.roll_away(step)
	_open(step)


## Unrolls the sheet that is turned to; it comes from the side `step` (0: from where it lies).
func _open(step: int) -> void:
	_row.chosen = shown
	_row.queue_redraw()
	if sheets[shown]["kind"] == "finds":
		paper = Cabinet.new()
		paper.first = String(info.get("finds", ""))
	else:
		paper = Paper.new()
		paper.how = _how(sheets[shown])
		paper.world = world
		paper.kind = sheets[shown]["kind"]
	add_child(paper)
	move_child(paper, 0)
	paper.position = _rest_of(paper)
	paper.unroll(step)


## How the sheet is drawn (the words are explained in planet_map.gd).
func _how(sheet: Dictionary) -> Dictionary:
	var fine := clampf(get_window().size.y / 720.0, 1.0, 1.6)
	if sheet["kind"] == "planet":
		return PlanetMap.whole(WHOLE, fine)
	return Maps.drawing(world.get_node("Treasure").places, Maps.all()[sheet["number"]], fine)


# ------------------------------------------------------------ one sheet

class Paper extends Control:
	const ROOM := 44.0
	var world: Node3D
	var how := {}
	var kind := ""
	var map: SubViewport
	var _face: ColorRect
	var _paint: ShaderMaterial
	var _me: Me
	var _going := false
	var _open_now := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = how["size"]
		var whole: bool = kind == "planet"
		_paint = ShaderMaterial.new()
		_paint.shader = ROLL
		_paint.set_shader_parameter("sheet", size)
		_paint.set_shader_parameter("room", ROOM)
		_paint.set_shader_parameter("curl", 34.0 if whole else 0.0)
		_paint.set_shader_parameter("sticks", 1.0 if whole else 0.0)
		_paint.set_shader_parameter("cut", 1.0 if whole else 0.0)
		_paint.set_shader_parameter("grain", GRAIN)
		var plain := Color("f3e6b8") if whole else Color("dcbc80")
		if how.get("night", false):
			plain = Color("3b4a80")
			_paint.set_shader_parameter("night", 1.0)
		_paint.set_shader_parameter("back", Vector3(plain.r, plain.g, plain.b))
		_set_open(0.0)
		_face = ColorRect.new()
		_face.material = _paint
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.position = -Vector2.ONE * ROOM
		_face.size = size + Vector2.ONE * ROOM * 2.0
		add_child(_face)
		map = PlanetMap.make(world, how)
		add_child(map)
		_paint.set_shader_parameter("map", map.get_texture())
		if whole:
			_me = Me.new()
			_me.map = map
			add_child(_me)

	func _set_open(much: float) -> void:
		_paint.set_shader_parameter("hurry", clampf((much - _open_now) * 14.0, 0.0, 1.0))
		_open_now = much
		_paint.set_shader_parameter("open", much)

	## It comes rolled up (from the side `step`) and opens.
	func unroll(step: int) -> void:
		var rest := position
		position = rest + (Vector2(step * 420.0, 26.0) if step != 0 else Vector2(0.0, -90.0))
		modulate.a = 0.0
		rotation = 0.05 * (step if step != 0 else 1)
		pivot_offset = size * 0.5
		var tween := create_tween().set_parallel()
		tween.tween_property(self, "modulate:a", 1.0, 0.1)
		tween.tween_property(self, "position", rest, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(self, "rotation", 0.0, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_callback(func() -> void: Noises.play("paper", -9.0, randf_range(0.94, 1.06))).set_delay(0.14)
		# It opens a little too far and settles.
		tween.tween_method(_set_open, 0.0, 1.0, UNROLL).set_delay(0.16).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
		if _me != null:
			tween.tween_callback(_me.come).set_delay(0.16 + UNROLL * 0.72)

	## It rolls up and goes the other way.
	func roll_away(step: int) -> void:
		_going = true
		if _me != null:
			_me.visible = false
		var tween := create_tween()
		tween.tween_method(_set_open, _open_now, 0.0, ROLL_UP).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(self, "position", position + Vector2(-step * 520.0, 30.0), ROLL_UP + 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(self, "modulate:a", 0.0, 0.1).set_delay(ROLL_UP)
		tween.tween_callback(queue_free)


# ------------------------------------------------------------ where she is

## A small cat face on the map: herself. The point beside it shows where she looks.
class Me extends Control:
	var map: SubViewport
	var _time := 0.0
	var _spring := 0.0
	var _look := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func come() -> void:
		visible = true
		_spring = 0.0
		var tween := create_tween()
		tween.tween_property(self, "_spring", 1.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
		Sfx.play("pop", -12.0, 1.3)

	func _process(delta: float) -> void:
		if not visible:
			return
		_time += delta
		var space: Node = get_tree().root.find_child("Space", true, false)
		if space == null or space.here != map.world:
			visible = false
			return
		var player: Node3D = space.player
		var dir := player.global_position.normalized()
		var at: Vector2 = map.place(dir)
		_look = map.turn_of(dir, -player.model.global_basis.z if "model" in player else -player.global_basis.z)
		# On the other side of the planet she peeps out from behind its edge.
		var out: Vector2 = at - map._middle
		var edge: float = (float(map.how["rim"]) + 2.0) * float(map._metre)
		position = map._middle + out.limit_length(edge)
		queue_redraw()

	func _draw() -> void:
		var bob := sin(_time * 3.2) * 1.6
		draw_set_transform(Vector2(0.0, -5.0 + bob) * _spring, sin(_time * 1.6) * 0.05, Vector2.ONE * 0.92 * _spring)
		Faces.draw(self, _look)


class Faces:
	## The face, about 40 dots across, with its middle at (0, 0).
	static func draw(on: CanvasItem, look: float) -> void:
		var item := on.get_canvas_item()
		# The point: a red drop round the face, whose tip shows the way.
		var drop := PackedVector2Array()
		for k in 25:
			var a := lerpf(0.62, TAU - 0.62, k / 24.0)
			drop.append(Vector2.from_angle(look + a) * 24.5)
		drop.append(Vector2.from_angle(look) * 39.0)
		Ink.shadow(item, drop, Vector2(1.5, 4.0), Color(0.19, 0.1, 0.09, 0.3))
		Ink.cut_out(item, drop, Vector2.ZERO, Color("da2c38"), Color("b02031"), 5.0)
		Ink.ink(item, drop, Vector2.ZERO, 2.2)
		on.draw_circle(Vector2.ZERO, 19.5, Color("fbf2cf"), true, -1.0, true)
		# Hair with two ears, the face, and a happy look.
		var hair := Color("7a4a35")
		for side: float in [-1.0, 1.0]:
			var ear := PackedVector2Array([Vector2(3.0 * side, -11.0), Vector2(12.5 * side, -19.0), Vector2(14.5 * side, -3.0)])
			Ink.cut_out(item, ear, Vector2.ZERO, hair, hair.darkened(0.2), 2.0)
			Ink.ink(item, ear, Vector2.ZERO, 1.8)
			on.draw_colored_polygon(PackedVector2Array([Vector2(6.5 * side, -11.0), Vector2(11.3 * side, -15.0), Vector2(12.0 * side, -7.0)]), Color("f2a9a0"))
		var head := Ink.egg(Vector2(0.0, -0.5), Vector2(15.5, 13.5), 24)
		Ink.cut_out(item, head, Vector2.ZERO, hair, hair.darkened(0.2), 4.0)
		Ink.ink(item, head, Vector2.ZERO, 2.0)
		on.draw_colored_polygon(PackedVector2Array([Vector2(-11.5, 0.5), Vector2(-9.0, -5.0), Vector2(-3.0, -3.0), Vector2(2.0, -6.0), Vector2(9.0, -4.5), Vector2(11.5, 0.5), Vector2(9.5, 6.5), Vector2(4.5, 10.2),
				Vector2(-4.5, 10.2), Vector2(-9.5, 6.5)]), Color("f9d3b0"))
		for side: float in [-1.0, 1.0]:
			on.draw_circle(Vector2(5.0 * side, 1.4), 1.9, Color("43291f"), true, -1.0, true)
			on.draw_circle(Vector2(5.0 * side - 0.6, 0.7), 0.65, Color.WHITE, true, -1.0, true)
			on.draw_circle(Vector2(8.0 * side, 5.0), 1.9, Color(0.95, 0.55, 0.5, 0.7), true, -1.0, true)
		on.draw_arc(Vector2(0.0, 4.2), 2.6, 0.25, PI - 0.25, 8, Color("43291f"), 1.3, true)


# ------------------------------------------------------------ the row of rolled maps

## Which maps she has: the planet and little rolled papers, the chosen one with a red ring.
class Row extends Control:
	signal picked(which: int)
	var sheets := []
	var chosen := 0

	func _at(which: int) -> Vector2:
		return Vector2(60.0 + 27.0 + which * 54.0, size.y * 0.5)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for i in sheets.size():
				if absf(event.position.x - _at(i).x) < 27.0:
					picked.emit(i)
			accept_event()

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(size, 12.0, 4, 1.4)
		Ink.shadow(item, edge, Vector2(2.0, 4.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 12.0)
		Ink.ink(item, edge, Vector2.ZERO, 2.2)
		Icon.paint(self, "ps_l1", Rect2(10.0, size.y * 0.5 - 18.0, 36.0, 36.0))
		Icon.paint(self, "ps_r1", Rect2(size.x - 46.0, size.y * 0.5 - 18.0, 36.0, 36.0))
		for i in sheets.size():
			var at := _at(i)
			if sheets[i]["kind"] == "planet":
				var ball := Ink.egg(at, Vector2(15.0, 15.0), 24)
				Ink.cut_out(item, ball, Vector2.ZERO, Color("b9dc95"), Color("8fbf7c"), 4.0)
				Ink.cut_out(item, Ink.egg(at + Vector2(-4.0, 4.5), Vector2(5.6, 4.0), 24), Vector2.ZERO, Color("8ccbd2"), Color("6fb3c0"), 2.0)
				Ink.ink(item, ball, Vector2.ZERO, 2.0)
				Ink.stroke(item, PackedVector2Array([at + Vector2(-13.0, -4.0), at + Vector2(0.0, -7.0), at + Vector2(13.0, -3.0)]), 2.4, Color("f6e2ab"))
			elif sheets[i]["kind"] == "finds":
				# A little chest.
				var low := Ink.outline(Vector2(30.0, 14.0), 2.0, 6, 0.6)
				Ink.cut_out(item, low, at + Vector2(-15.0, -1.0), Color("a9744c"), Color("7c5136"), 4.0)
				Ink.ink(item, low, at + Vector2(-15.0, -1.0), 1.9)
				var lid := PackedVector2Array([Vector2(-16.0, -1.0), Vector2(-14.0, -9.0), Vector2(-7.0, -13.5), Vector2(7.0, -13.5), Vector2(14.0, -9.0), Vector2(16.0, -1.0)])
				Ink.cut_out(item, lid, at, Color("c08a5a"), Color("8f6040"), 4.0)
				Ink.ink(item, lid, at, 1.9)
				Ink.cut_out(item, Ink.egg(at + Vector2(0.0, 1.0), Vector2(4.0, 5.0), 12), Vector2.ZERO, Color("f2c94c"), Color("c98f2c"), 2.0)
				Ink.ink(item, Ink.egg(at + Vector2(0.0, 1.0), Vector2(4.0, 5.0), 12), Vector2.ZERO, 1.5)
			else:
				draw_set_transform(at, -0.18 + 0.12 * (i % 3), Vector2.ONE)
				var roll := Ink.outline(Vector2(34.0, 15.0), 5.0, 7 + i, 0.8)
				var by_night: bool = Maps.all()[sheets[i]["number"]].get("kind") == "night"
				Ink.cut_out(item, roll, Vector2(-17.0, -7.5), Color("5a6cb0") if by_night else Color("e2c488"), Color("38477f") if by_night else Color("b98d55"), 5.0)
				Ink.ink(item, roll, Vector2(-17.0, -7.5), 1.9)
				Ink.stroke(item, PackedVector2Array([Vector2(-17.0, 1.0), Vector2(17.0, 0.0)]), 1.2, Color(0.26, 0.16, 0.12, 0.5))
				Ink.stroke(item, PackedVector2Array([Vector2(-4.0, -4.0), Vector2(4.0, 4.0)]), 3.2, Ink.RED)
				Ink.stroke(item, PackedVector2Array([Vector2(4.0, -4.0), Vector2(-4.0, 4.0)]), 3.2, Ink.RED)
				draw_set_transform(Vector2.ZERO)
			if i == chosen:
				Ink.ring_round(item, Rect2(at - Vector2(23.0, 19.0), Vector2(46.0, 38.0)), 4.0)
