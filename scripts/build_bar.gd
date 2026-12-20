extends Control
## The row of pieces along the bottom of the screen while she builds
## (build_mode.gd). The pictures are photos of the pieces themselves, taken
## once in a small studio of their own: every piece has its square there.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Blocks := preload("res://scripts/blocks.gd")

const EDGE := preload("res://shaders/ink_edge.gdshader")

const ACROSS := 6
const DOWN := 4
const SHOT := 160
const SHOWN := 9
const WIDE := 74.0
const NAMES := {"ready": "Valmis", "take": "Pois"}

## Set by build_mode.gd.
var mode

var _studio: SubViewport
var _poses := {}  # kind -> its model in the studio
var _photos: Photos
var _slide := 0.0
var _was := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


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
	_photos = Photos.new()
	_photos.texture = _studio.get_texture()
	add_child(_photos)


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
	var size := 1.06 / maxf(box.size.length(), 1.3)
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
	var item := get_canvas_item()
	var list: Array = mode.choices()
	var kind: String = mode.chosen()
	var middle := Vector2(size.x * 0.5, size.y - 124.0)
	_photos.list.clear()
	_photos.queue_redraw()
	var wide := WIDE * SHOWN + 30.0
	_paper(Rect2(middle.x - wide * 0.5, middle.y - 41.0, wide, 82.0), 12, Style.PAPER)
	var card := Rect2(middle.x - 48.0, middle.y - 53.0, 96.0, 104.0)
	_paper(card, 5, Style.PAGE, false)
	Ink.ring_round(item, card, 5.5, Style.CHOSEN, 3)
	@warning_ignore("integer_division")
	for k in range(-SHOWN / 2, SHOWN / 2 + 1):
		var what: String = list[posmod(mode.choice + k, list.size())]
		var off := k + _slide
		if absf(off) > SHOWN * 0.5 - 0.1:
			continue
		_picture(what, middle + Vector2(off * WIDE, 0.0), lerpf(92.0, 60.0, clampf(absf(off), 0.0, 1.0)))
	# Its name and, if it comes in several colours, a dab of each.
	var font := Style.font_names()
	var words: String = NAMES.get(kind, "") if NAMES.has(kind) else Blocks.PIECES[kind]["name"]
	var paints: Array = [] if NAMES.has(kind) else Blocks.PIECES[kind]["paints"]
	var long := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var dots := paints.size() * 25.0 + (14.0 if not paints.is_empty() else 0.0)
	var left := middle.x - (long + dots) * 0.5
	var line := middle.y - 82.0
	_paper(Rect2(left - 18.0, line - 21.0, long + dots + 36.0, 42.0), 8, Style.PAPER)
	draw_string(font, Vector2(left, line + 9.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Style.INK)
	for k in paints.size():
		var picked: bool = k == mode.color_of(kind)
		var dab := Ink.by_hand(Ink.egg(Vector2(left + long + 27.0 + k * 25.0, line), Vector2.ONE * (11.5 if picked else 8.0)), 0.8, k + 2)
		Ink.cut_out(item, dab, Vector2.ZERO, Blocks.paint(kind, k)[0], Blocks.paint(kind, k)[1], 4.0)
		Ink.ink(item, dab, Vector2.ZERO, 3.2 if picked else 1.8, Style.INK, k)


func _paper(rect: Rect2, number: int, fill: Color, line := true) -> void:
	var item := get_canvas_item()
	var edge := Ink.outline(rect.size, 11.0, number, 1.3)
	if line:
		Ink.shadow(item, edge, rect.position + Vector2(2.0, 4.0))
	Ink.cut_out(item, edge, rect.position, fill, fill.lerp(Style.PAPER_DEEP, 0.6), 10.0)
	if line:
		Ink.ink(item, edge, rect.position, 2.3, Style.INK, number)


func _picture(what: String, at: Vector2, big: float) -> void:
	if NAMES.has(what):
		Icon.paint(self, what, Rect2(at - Vector2.ONE * big * 0.36, Vector2.ONE * big * 0.72))
		return
	var index: int = Blocks.PIECES.keys().find(what)
	@warning_ignore("integer_division")
	var from := Vector2(index % ACROSS, index / ACROSS) * SHOT
	_photos.list.append([Rect2(at - Vector2.ONE * big * 0.56, Vector2.ONE * big * 1.12), Rect2(from, Vector2.ONE * SHOT)])


## The photos on the paper, each with an ink line round it.
class Photos extends Control:
	var texture: Texture2D
	var list: Array = []  # [where on the screen, which part of the picture]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = ShaderMaterial.new()
		(material as ShaderMaterial).shader = EDGE

	func _draw() -> void:
		for photo: Array in list:
			draw_texture_rect_region(texture, photo[0], photo[1])
