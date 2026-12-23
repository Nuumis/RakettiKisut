extends Control
## The cabinet of her treasures: five shelves, one for each family, with a hollow place for everything that is
## still in the ground. It is the last leaf of the maps (ui_map.gd). The one with the red ring turns
## slowly, and its name and story stand below.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Treasures := preload("res://scripts/treasures.gd")
const Noises := preload("res://scripts/treasure/noises.gd")
const Fisher := preload("res://scripts/fishing_facts.gd")
const INK_SHADER := preload("res://shaders/fish_page.gdshader")

const BIG := Vector2(1120.0, 652.0)
const SHELF := 109.0
const LEFT := 48.0
const CELL := 128.0
const TOP := 12.0
const HOLLOW := Color("cdb07c")
## So many dots of the screen are one metre of the little world with the models.
const DOTS := 100.0

var kind := "finds"
var first := ""          # the one that is chosen when it opens

var _things := {}        # id -> its holder
var _all: Node3D
var _view: SubViewport
var _name: Label
var _story: Label
var _chosen := ""
var _time := 0.0
var _going := false


func _init() -> void:
	size = BIG


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pictures()
	var family_at := 0
	var start: Control
	for family: String in Treasures.FAMILIES:
		var ids := Treasures.ids(family)
		for k in ids.size():
			var spot := Place.new()
			spot.id = ids[k]
			spot.cabinet = self
			spot.position = Vector2(LEFT + k * CELL + 8.0, TOP + family_at * SHELF + 3.0)
			spot.size = Vector2(CELL - 16.0, SHELF - 14.0)
			add_child(spot)
			if start == null or spot.id == first or (first == "" and Treasures.has(spot.id) and not Treasures.has(start.id)):
				start = spot
		family_at += 1
	var tag := Control.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tag)
	_name = Style.words("", Style.BODY + 3, true)
	_name.position = Vector2(60.0, TOP + 5.0 * SHELF + 9.0)
	_name.size = Vector2(BIG.x - 120.0, 36.0)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name)
	_story = Style.words("", Style.BODY - 2)
	_story.position = Vector2(60.0, TOP + 5.0 * SHELF + 43.0)
	_story.size = Vector2(BIG.x - 120.0, 32.0)
	_story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_story)
	start.grab_focus.call_deferred()


## The models stand in a small world of their own with one camera.
func _pictures() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var fine := clampf(get_window().size.y / 720.0, 1.0, 1.6)
	_view.size = Vector2i(BIG * fine)
	add_child(_view)
	var around := WorldEnvironment.new()
	around.environment = Environment.new()
	around.environment.background_mode = Environment.BG_CLEAR_COLOR
	around.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	around.environment.ambient_light_color = Color.BLACK
	_view.add_child(around)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -26.0, 0.0)
	sun.light_color = Color(1.0, 1.0, 0.985)
	_view.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = BIG.y / DOTS
	camera.position.z = 8.0
	camera.near = 0.5
	camera.far = 20.0
	_view.add_child(camera)
	_all = Node3D.new()
	_view.add_child(_all)
	var row := 0
	for family: String in Treasures.FAMILIES:
		var ids := Treasures.ids(family)
		for k in ids.size():
			_stand(ids[k], Vector2(LEFT + (k + 0.5) * CELL, TOP + (row + 1) * SHELF - 15.0))
		row += 1
	var picture := TextureRect.new()
	picture.texture = _view.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = BIG
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.material = ShaderMaterial.new()
	(picture.material as ShaderMaterial).shader = INK_SHADER
	(picture.material as ShaderMaterial).set_shader_parameter(&"hollow", HOLLOW)
	(picture.material as ShaderMaterial).set_shader_parameter(&"wide", 1.7 * fine)
	add_child(picture)


## One of them on its shelf, its foot at `foot`, turned a little to the side and seen a little from above.
func _stand(id: String, foot: Vector2) -> void:
	var known := Treasures.has(id)
	var it := Treasures.model(id)
	var turn := Basis(Vector3.RIGHT, deg_to_rad(12.0)) * Basis(Vector3.UP, PI + deg_to_rad(-24.0))
	var box: AABB = Transform3D(turn, Vector3.ZERO) * Fisher._room(it, it.transform)
	var much := minf(0.94 / box.size.x, 0.82 / box.size.y)
	var holder := Node3D.new()
	var tilt := Node3D.new()
	tilt.rotation_degrees.x = 12.0
	holder.add_child(tilt)
	var spin := Node3D.new()
	spin.name = "Spin"
	spin.rotation.y = PI + deg_to_rad(-24.0)
	tilt.add_child(spin)
	spin.add_child(it)
	holder.scale = Vector3.ONE * much
	holder.position = Vector3((foot.x - BIG.x * 0.5) / DOTS - box.get_center().x * much, (BIG.y * 0.5 - foot.y) / DOTS - box.position.y * much, 0.0)
	_all.add_child(holder)
	_things[id] = [holder, spin, holder.position]
	var flat: StandardMaterial3D
	if not known:
		flat = StandardMaterial3D.new()
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flat.albedo_color = HOLLOW
	for part: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		if not known:
			part.material_override = flat
		elif part.material_override is ShaderMaterial:
			part.material_override = part.material_override.duplicate()
			(part.material_override as ShaderMaterial).set_shader_parameter(&"tint_amount", 0.0)


func choose(id: String) -> void:
	if _chosen != "" and _things.has(_chosen):
		var was: Array = _things[_chosen]
		create_tween().tween_property(was[1], "rotation:y", PI + deg_to_rad(-24.0), 0.25)
		was[0].position = was[2]
	_chosen = id
	_time = 0.0
	var known := Treasures.has(id)
	_name.text = String(Treasures.LIST[id][1]) if known else ""
	_story.text = String(Treasures.LIST[id][2]) if known else ""


func _process(delta: float) -> void:
	_time += delta
	if _chosen == "" or _going or not Treasures.has(_chosen):
		return
	var it: Array = _things[_chosen]
	# It hops up when it is chosen, and then it turns round to be seen.
	var hop := sin(clampf(_time / 0.28, 0.0, 1.0) * PI) * 0.12
	it[0].position = it[2] + Vector3(0.0, hop, 0.0)
	it[1].rotation.y = PI + deg_to_rad(-24.0) + maxf(0.0, _time - 0.35) * 0.9


func _draw() -> void:
	var item := get_canvas_item()
	var back := Ink.outline(BIG, 16.0, 4, 1.6)
	Ink.shadow(item, back, Vector2(4.0, 7.0))
	Ink.cut_out(item, back, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 16.0)
	Ink.ink(item, back, Vector2.ZERO, 2.6)
	var row := 0
	for family: String in Treasures.FAMILIES:
		var y := TOP + row * SHELF
		var paint: Color = Treasures.FAMILIES[family]["colors"][0]
		var full := Treasures.is_full(family)
		# The wall behind, washed in the colour of the family; it shines when she has all of them.
		var wall := Ink.outline(Vector2(CELL * 8.0 + 14.0, SHELF - 12.0), 9.0, 11 + row, 1.2)
		var lit := Color("fbf0c4").lerp(paint, 0.42 if full else 0.17)
		Ink.cut_out(item, wall, Vector2(LEFT - 7.0, y + 2.0), lit, lit.lerp(paint, 0.26), 14.0)
		var board := Ink.outline(Vector2(CELL * 8.0 + 44.0, 14.0), 4.0, 21 + row, 0.9)
		var at := Vector2(LEFT - 22.0, y + SHELF - 15.0)
		Ink.shadow(item, board, at + Vector2(2.0, 5.0))
		Ink.cut_out(item, board, at, Color("e3ad3c") if full else Style.BOARD, Color("b57a2a") if full else Style.BOARD_SIDE, 5.0)
		Ink.ink(item, board, at, 2.0)
		row += 1


# ------------------------------------------------------------ coming and going (as Paper in ui_map.gd)

func unroll(step: int) -> void:
	var rest := position
	pivot_offset = size * 0.5
	position = rest + (Vector2(step * 420.0, 26.0) if step != 0 else Vector2(0.0, -90.0))
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.1)
	tween.tween_property(self, "position", rest, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	Noises.play("creak", -14.0, 1.5)


func roll_away(step: int) -> void:
	_going = true
	for spot in get_children():
		if spot is Button:
			spot.focus_mode = Control.FOCUS_NONE
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position", position + Vector2(-step * 520.0, 30.0), 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "modulate:a", 0.0, 0.1).set_delay(0.16)
	tween.chain().tween_callback(queue_free)


class Place extends Button:
	var id := ""
	var cabinet: Control

	func _ready() -> void:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", Style.ring(-1.0, 4.5))
		focus_entered.connect(func() -> void:
			cabinet.choose(id)
			Sfx.play("blip", -12.0, randf_range(0.95, 1.05)))
