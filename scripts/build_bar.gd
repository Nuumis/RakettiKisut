extends Control
## The row of pieces along the bottom of the screen while she builds
## (build_mode.gd). The pictures are photos of the pieces themselves, taken
## once in a small studio of their own: every piece has its square there.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Blocks := preload("res://scripts/blocks.gd")

const ACROSS := 6
const DOWN := 4
const SHOT := 128
const SHOWN := 9
const WIDE := 74.0
const NAMES := {"ready": "Valmis", "take": "Pois"}

## Set by build_mode.gd.
var mode

var _studio: SubViewport
var _poses := {}  # kind -> its model in the studio
var _slide := 0.0
var _was := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_up() -> void:
	if _studio == null:
		_build_studio()
	visible = true
	_was = mode.choice


func _build_studio() -> void:
	_studio = SubViewport.new()
	_studio.size = Vector2i(ACROSS, DOWN) * SHOT
	_studio.transparent_bg = true
	_studio.own_world_3d = true
	_studio.msaa_3d = Viewport.MSAA_4X
	add_child(_studio)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = DOWN
	camera.near = 0.1
	camera.far = 60.0
	camera.basis = Basis.looking_at(Vector3(-0.62, -0.62, -1.0).normalized(), Vector3.UP)
	camera.position = camera.basis.z * 25.0
	_studio.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(-0.25, -0.75, -0.9).normalized(), Vector3.UP)
	_studio.add_child(sun)
	for kind in Blocks.PIECES:
		_pose(kind)
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE


func _pose(kind: String) -> void:
	if _poses.has(kind):
		_poses[kind].queue_free()
	var at: int = Blocks.PIECES.keys().find(kind)
	var frame := Basis.looking_at(Vector3(-0.62, -0.62, -1.0).normalized(), Vector3.UP)
	var model := Blocks.model(kind, mode.color_of(kind))
	if kind == "roof":
		model.free()
		model = Node3D.new()
		Build.cylinder(model, 0.0, 1.9, 2.2, Mat.pair(Blocks.paint(kind, mode.color_of(kind))), Vector3(0.0, 1.1, 0.0), Vector3(0.0, 45.0, 0.0), 4)
	var box := AABB()
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var part: AABB = child.transform * (child as MeshInstance3D).get_aabb()
		if child.get_parent() != model:
			part = (child.get_parent() as Node3D).transform * part
		box = part if box.size == Vector3.ZERO else box.merge(part)
	var size := 1.28 / maxf(box.size.length(), 1.4)
	var middle := frame.x * (at % ACROSS - ACROSS * 0.5 + 0.5) + frame.y * (DOWN * 0.5 - 0.5 - floorf(float(at) / ACROSS))
	model.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), middle - box.get_center() * size)
	for child in model.find_children("*", "", true, false):
		if child is CPUParticles3D or child is Light3D:
			child.queue_free()
	_studio.add_child(model)
	_poses[kind] = model


## The piece has another colour now: a new photo.
func repaint(kind: String) -> void:
	_pose(kind)
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	if not visible:
		return
	size = get_tree().root.get_visible_rect().size
	if mode.choice != _was:
		# The row slides over to the new choice.
		var many: int = mode.choices().size()
		var by := posmod(mode.choice - _was, many)
		if by > many / 2.0:
			by -= many
		_slide = clampf(_slide + by, -3.0, 3.0)
		_was = mode.choice
	_slide = lerpf(_slide, 0.0, 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _draw() -> void:
	var list: Array = mode.choices()
	var kind: String = mode.chosen()
	var middle := Vector2(size.x * 0.5, size.y - 112.0)
	var wide := WIDE * SHOWN + 30.0
	_panel(Rect2(middle.x - wide * 0.5, middle.y - 42.0, wide, 84.0), Color(Pal.LEMON, 0.92), Pal.COFFEE, 18)
	_panel(Rect2(middle.x - 47.0, middle.y - 51.0, 94.0, 102.0), Pal.WHITE[0], Pal.SCARLET, 18)
	@warning_ignore("integer_division")
	for k in range(-SHOWN / 2, SHOWN / 2 + 1):
		var what: String = list[posmod(mode.choice + k, list.size())]
		var off := k + _slide
		if absf(off) > SHOWN * 0.5 - 0.1:
			continue
		var big := lerpf(92.0, 62.0, clampf(absf(off), 0.0, 1.0))
		_picture(what, middle + Vector2(off * WIDE, 0.0), big)
	# Its name and, if it comes in several colours, what they are.
	var font := get_theme_default_font()
	var words: String = NAMES.get(kind, "") if NAMES.has(kind) else Blocks.PIECES[kind]["name"]
	var paints: Array = [] if NAMES.has(kind) else Blocks.PIECES[kind]["paints"]
	var long := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var dots := paints.size() * 22.0 + (14.0 if not paints.is_empty() else 0.0)
	var left := middle.x - (long + dots) * 0.5
	var line := middle.y - 70.0
	_panel(Rect2(left - 16.0, line - 25.0, long + dots + 32.0, 36.0), Color(Pal.LEMON, 0.92), Color(Pal.COFFEE, 0.6), 12, 2)
	draw_string(font, Vector2(left, line + 2.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Pal.COFFEE)
	for k in paints.size():
		var at := Vector2(left + long + 25.0 + k * 22.0, line - 7.0)
		var picked: bool = k == mode.color_of(kind)
		draw_circle(at, 10.5 if picked else 8.0, Pal.COFFEE)
		draw_circle(at, 7.5 if picked else 6.0, Blocks.paint(kind, k)[0])


func _panel(rect: Rect2, fill: Color, edge: Color, corner: int, border := 4) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(corner)
	draw_style_box(box, rect)


func _picture(what: String, at: Vector2, big: float) -> void:
	var r := big * 0.36
	match what:
		"ready":
			draw_circle(at, r, Pal.COFFEE)
			draw_circle(at, r * 0.86, Pal.WILLOW)
			draw_polyline(PackedVector2Array([at + Vector2(-0.45, 0.02) * r, at + Vector2(-0.1, 0.4) * r, at + Vector2(0.5, -0.36) * r]), Pal.WHITE[0], r * 0.24)
		"take":
			# A dustbin.
			var red := Pal.SCARLET
			draw_rect(Rect2(at + Vector2(-0.62, -0.42) * r, Vector2(1.24, 1.3) * r), Pal.COFFEE)
			draw_rect(Rect2(at + Vector2(-0.5, -0.3) * r, Vector2(1.0, 1.06) * r), red)
			draw_rect(Rect2(at + Vector2(-0.82, -0.72) * r, Vector2(1.64, 0.36) * r), Pal.COFFEE)
			draw_rect(Rect2(at + Vector2(-0.72, -0.63) * r, Vector2(1.44, 0.18) * r), red)
			draw_rect(Rect2(at + Vector2(-0.26, -0.96) * r, Vector2(0.52, 0.26) * r), Pal.COFFEE)
			for k in 3:
				draw_rect(Rect2(at + Vector2(-0.34 + k * 0.28, -0.14) * r, Vector2(0.1, 0.72) * r), Pal.LEMON)
		_:
			var index: int = Blocks.PIECES.keys().find(what)
			@warning_ignore("integer_division")
			var from := Vector2(index % ACROSS, index / ACROSS) * SHOT
			draw_texture_rect_region(_studio.get_texture(), Rect2(at - Vector2.ONE * big * 0.5, Vector2.ONE * big), Rect2(from, Vector2.ONE * SHOT))
