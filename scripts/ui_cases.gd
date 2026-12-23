extends Control
## (koti) She stands before the treasure cases at home and looks at what lies in them. The page is hardly there:
## the cases themselves are seen, a red ring is round one place, and a tag tells the name of what lies in it.
## □ takes it in her hand: it comes near, she turns it with the stick, and reads what is told of it.
##
##     Game.page_requested.emit("res://scripts/ui_cases.gd", {"room": room, "cases": cases, "family": "king"})
##     ... {"room": room, "crown": node}       only the great crown on its cushion (kokoelmahuone.gd)

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Icon := preload("res://scripts/icon.gd")
const Treasures := preload("res://scripts/treasures.gd")
const Cases := preload("res://scripts/home/treasure_cases.gd")
const Noises := preload("res://scripts/treasure/noises.gd")
const VEIL := preload("res://shaders/home_veil.gdshader")

## How long a treasure takes to come near, in seconds, and how far from the camera it is then.
const COME := 0.42
const NEAR := 0.66
const TURN_SPEED := 3.4

var hud
var info := {}

var chosen := ""
var near := false

var _room: Node3D
var _cases: Cases        # null when she looks at the crown
var _frame: Node3D       # the cases or the crown: everything here is measured in its frame
var _held := {}          # what can be moved: id -> its Node3D
var _family := ""
var _places := {}        # id -> its Place
var _lift := {}          # id -> [how far it has come out of its place, how far to her]
var _tag: Tag
var _eye := Transform3D.IDENTITY
var _pan := 0.0
var _turn := Vector2.ZERO
var _speed := Vector2.ZERO
var _touched := false
var _hop := 1.0
var _veil: MeshInstance3D
var _dragged := false


func _ready() -> void:
	_room = info["room"]
	_cases = info.get("cases")
	_frame = _cases if _cases != null else info["crown"]
	mouse_filter = Control.MOUSE_FILTER_STOP
	for one in get_parent().get_children():
		if one is ColorRect:
			one.visible = false
	_tag = Tag.new()
	_tag.page = self
	add_child(_tag)
	_make_veil()
	var space: Node = _room.home.space
	space.rig.show_from(func() -> Transform3D: return _frame.global_transform.orthonormalized() * _eye, 0.7)
	space.player.visible = false
	if _cases == null:
		_held = {"great": _frame.get_node("Crown")}
		chosen = "great"
		_place_eye()
		take.call_deferred()
		return
	for id: String in Treasures.LIST:
		var place := Place.new()
		place.id = id
		place.page = self
		add_child(place)
		_places[id] = place
	for id: String in _places:
		for way: Array in [[Vector2i(-1, 0), "focus_neighbor_left"], [Vector2i(1, 0), "focus_neighbor_right"], [Vector2i(0, -1), "focus_neighbor_top"], [Vector2i(0, 1), "focus_neighbor_bottom"]]:
			_places[id].set(way[1], _places[id].get_path_to(_places[_beside(id, way[0])]))
	_pan = Cases.middle_of(info["family"])
	_place_eye()
	# The first of hers in this case, or its first place.
	var ids := Treasures.ids(info["family"])
	var hers := Treasures.found(info["family"])
	choose(hers[0] if not hers.is_empty() else ids[0], true)
	_places[chosen].grab_focus.call_deferred()


## The place that is beside this one in the cases: they are one wide shelf for the stick.
static func _beside(id: String, way: Vector2i) -> String:
	var family := Treasures.family_of(id)
	var k := Treasures.ids(family).find(id)
	var at := Vector2i(Cases.ORDER.find(family) * 2 + k % 2, k / 2) + way
	at.y = posmod(at.y, 4)
	at.x = posmod(at.x, 10)
	return Treasures.ids(Cases.ORDER[at.x / 2])[at.y * 2 + at.x % 2]


func choose(id: String, quietly := false) -> void:
	if near or id == chosen:
		return
	chosen = id
	var family := Treasures.family_of(id)
	if family != _family:
		_family = family
		_lift.clear()
		_cases.take_out(family)
		_held = _cases.held
	_tag.tell(_row()[1] if Treasures.has(id) else "", "")
	if not quietly:
		Sfx.play("blip", -14.0, randf_range(0.95, 1.05))


## □: it comes to her, and once more: it does something.
func take() -> void:
	if _cases != null and not Treasures.has(chosen):
		Sfx.play("pop", -18.0, 0.7)
		return
	if near:
		_hop = 0.0
		_sound_of(chosen)
		return
	near = true
	_turn = Vector2.ZERO
	_speed = Vector2.ZERO
	_touched = false
	_tag.tell(_row()[1], _row()[2])
	Sfx.play("pop", -10.0, 1.25)


## Its family, its name and what is told of it.
func _row() -> Array:
	return Treasures.GREAT if chosen == "great" else Treasures.LIST[chosen]


func _sound_of(id: String) -> void:
	if id == "great":
		Sfx.play("sparkle", -8.0, 0.9)
		return
	var pitch := 0.92 + 0.045 * (Treasures.LIST.keys().find(id) % 8)
	match id:
		"king_bell":
			Sfx.play("bell", -8.0, 1.2)
			return
	match _family:
		"king":
			Sfx.play("sparkle", -10.0, pitch)
		"space":
			Noises.play("rise", -14.0, pitch)
		"toys":
			Noises.play("squeak", -12.0, pitch)
		"sea":
			Sfx.play("splash", -16.0, pitch + 0.5)
		"forest":
			Noises.play("tok", -8.0, pitch + 0.2)


## ○ lays it back first (hud.gd asks this).
func may_close() -> bool:
	if not near or _cases == null:
		return true
	near = false
	_tag.tell(_row()[1], "")
	Sfx.play("pop", -14.0, 0.85)
	_places[chosen].grab_focus()
	return false


func leaving() -> void:
	var space: Node = _room.home.space
	space.rig.stop_showing(0.7)
	space.player.visible = true
	if _cases != null:
		_cases.put_back()
	else:
		_held["great"].transform = _held["great"].get_meta("home")
	if is_instance_valid(_veil):
		_veil.queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_veil):
		_veil.queue_free()


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if _cases != null:
		_pan = lerpf(_pan, Cases.middle_of(_family), 1.0 - exp(-delta * 6.0))
		_place_eye()
	var way := Vector2.ZERO
	if near:
		way = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") + Input.get_vector("look_left", "look_right", "look_up", "look_down")
		way = way.limit_length(1.0)
	if way.length() > 0.15:
		_touched = true
	_speed = _speed.lerp(way * TURN_SPEED, 1.0 - exp(-delta * 9.0))
	if not _touched and near:
		_speed.x = lerpf(_speed.x, 0.55, 1.0 - exp(-delta * 2.0))
	_turn += _speed * delta
	_turn.y = clampf(_turn.y, -0.9, 0.9)
	if way.length() < 0.15:
		_turn.y = lerpf(_turn.y, 0.0, 1.0 - exp(-delta * 1.5))
	_hop = minf(_hop + delta / 0.55, 1.0)
	for id: String in _held:
		_move(id, delta)
	_veil.transform = _eye * Transform3D(Basis(), Vector3(0.0, 0.0, -NEAR - 0.42))
	var dark: float = move_toward(_veil.get_meta("dark", 0.0), 1.0 if near else 0.0, delta / COME)
	_veil.set_meta("dark", dark)
	_veil.visible = dark > 0.0
	(_veil.material_override as ShaderMaterial).set_shader_parameter(&"much", smoothstep(0.0, 1.0, dark))
	_put_places()


## Where the camera is, in the frame of the cases.
func _place_eye() -> void:
	if _cases == null:
		_eye = Transform3D(Basis(), Vector3(0.0, 0.62, 1.15)).looking_at(Vector3(0.0, 0.08, 0.0), Vector3.UP)
		return
	var at := Vector3(_pan * 0.80, 1.53, 1.86)
	_eye = Transform3D(Basis(), at).looking_at(Vector3(_pan * 0.90, 1.265, 0.12), Vector3.UP)


func _move(id: String, delta: float) -> void:
	if not _lift.has(id):
		_lift[id] = [0.0, 0.0]
	var how: Array = _lift[id]
	how[0] = move_toward(how[0], 1.0 if id == chosen else 0.0, delta / 0.22)
	how[1] = move_toward(how[1], 1.0 if id == chosen and near else 0.0, delta / COME)
	var one: Node3D = _held[id]
	var home_at: Transform3D = one.get_meta("home")
	var up := _settle(how[0])
	# A little out of its place, with a small nod: this is the one.
	var out := home_at * Transform3D(Basis(Vector3.UP, 0.0), Vector3(0.0, 0.016 * up, 0.075 * up))
	out.basis = out.basis.scaled(Vector3.ONE * (1.0 + 0.07 * up))
	var much := _settle(how[1])
	if how[1] > 0.0:
		var jump := sin(_hop * PI) * (1.0 - _hop * 0.3) if _hop < 1.0 else 0.0
		var close := _eye * Transform3D(Basis(Vector3.RIGHT, _turn.y) * Basis(Vector3.UP, _turn.x), Vector3(0.0, 0.050 + jump * 0.035, -NEAR))
		close.basis = close.basis.scaled(Vector3(1.0 - 0.10 * jump, 1.0 + 0.14 * jump, 1.0 - 0.10 * jump) * 1.12)
		# (It flies in a soft bow, first out of the case and then to her.)
		var at := out.origin.lerp(close.origin, much)
		at += _eye.basis.y * 0.10 * sin(clampf(how[1], 0.0, 1.0) * PI)
		var turn := out.basis.orthonormalized().get_rotation_quaternion().slerp(close.basis.orthonormalized().get_rotation_quaternion(), clampf(much, 0.0, 1.0))
		out = Transform3D(Basis(turn).scaled_local(out.basis.get_scale().lerp(close.basis.get_scale(), much)), at)
	one.transform = out


static func _settle(x: float) -> float:
	return 0.0 if x <= 0.0 else 1.0 - pow(1.0 - x, 3.0) * cos(x * 5.0)


## The places on the screen lie where they are seen.
func _put_places() -> void:
	var camera: Camera3D = _room.home.space.rig.camera
	_tag.position = Vector2((size.x - _tag.size.x) * 0.5, size.y - _tag.size.y - 24.0)
	var to_world := _frame.global_transform
	var shift := size / camera.get_viewport().get_visible_rect().size
	for id: String in _places:
		var foot := to_world * Cases.place_of(id)
		var low := camera.unproject_position(foot * Vector3(-0.118, -0.028, 0.02)) * shift
		var top := camera.unproject_position(foot * Vector3(0.118, 0.300, 0.02)) * shift
		var place: Place = _places[id]
		place.position = Vector2(minf(low.x, top.x), minf(low.y, top.y))
		place.size = (top - low).abs()
		place.focus_mode = Control.FOCUS_NONE if near else Control.FOCUS_ALL
		place.mouse_filter = Control.MOUSE_FILTER_IGNORE if near else Control.MOUSE_FILTER_STOP


func _make_veil() -> void:
	_veil = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(5.0, 3.0)
	_veil.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = VEIL
	_veil.material_override = paint
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.visible = false
	_frame.add_child(_veil)


func _gui_input(event: InputEvent) -> void:
	if not near:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += Vector2(event.relative.x, event.relative.y) * 0.008
		_touched = true
		_dragged = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragged = false
		elif not _dragged:
			take()


func _unhandled_input(event: InputEvent) -> void:
	if near and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		take()


## One place in the cases: a ring is round it while it is chosen.
class Place extends Button:
	var id := ""
	var page: Control

	func _init() -> void:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", Style.ring(1.0, 4.5))

	func _ready() -> void:
		focus_entered.connect(func() -> void: page.choose(id))
		pressed.connect(func() -> void: page.take())


## The tag under it: the name, and when she has it in her hand, what is told of it and how it turns.
class Tag extends Control:
	const LOW := 62.0
	const HIGH := 106.0

	var page: Control
	var _name := ""
	var _story := ""
	var _tall := LOW
	var _wide := 420.0

	func _init() -> void:
		size = Vector2(_wide, LOW)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func tell(title: String, story: String) -> void:
		_name = title
		_story = story
		visible = title != ""
		var wide := Style.font_names().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x + 150.0
		if story != "":
			wide = maxf(wide, Style.font_read().get_string_size(story, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.BODY).x + 196.0)
		_wide = maxf(wide, 300.0)
		_tall = HIGH if story != "" else LOW
		pivot_offset = Vector2(_wide, _tall) * 0.5
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector2.ONE, 0.16).from(Vector2(0.94, 0.90)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		size = Vector2(_wide, _tall)
		queue_redraw()

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(size, 15.0, 12, 1.8)
		Ink.shadow(item, edge, Vector2(3.0, 6.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 15.0)
		Ink.ink(item, edge, Vector2.ZERO, 2.7)
		if _story == "":
			draw_string(Style.font_names(), Vector2(28.0, 42.0), _name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 90.0, 31, Style.INK)
			Icon.paint(self, "ps_square", Rect2(size.x - 60.0, 13.0, 36.0, 36.0))
			return
		draw_string(Style.font_names(), Vector2(30.0, 45.0), _name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 130.0, 33, Style.INK)
		draw_string(Style.font_read(), Vector2(30.0, 82.0), _story, HORIZONTAL_ALIGNMENT_LEFT, -1, Style.BODY, Style.INK)
		Icon.paint(self, "ps_stick_l", Rect2(size.x - 104.0, 14.0, 38.0, 38.0))
		Icon.paint(self, "ps_circle", Rect2(size.x - 58.0, 14.0, 36.0, 36.0))
