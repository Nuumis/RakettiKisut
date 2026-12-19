extends Node
## The looks the world can be drawn with. She picks one from the graphics menu
## (hud.gd), and how big the picture's pixels are. The models are the same in
## every look; only the light on them and what is done to the finished picture
## change.
##
## From the world's small picture it goes: watercolour (the picture book) -> a chain of
## smaller and smaller blurred copies (the glow) -> the finish, at the
## screen's own size, under the menus. The plain look skips all of it.

const PAINT := preload("res://shaders/look/paint.gdshader")
const SHRINK := preload("res://shaders/look/shrink.gdshader")
const GROW := preload("res://shaders/look/grow.gdshader")
const FINISH := preload("res://shaders/look/finish.gdshader")
const MASK := preload("res://shaders/look/mask.gdshader")
const BRUSH := preload("res://shaders/look/brush.gdshader")

## What she chose is kept here, for this computer and not for a save slot.
const FILE := "user://graphics.cfg"

## The sizes of the pixels: the name, and roughly how many rows of them there
## are from top to bottom (0: no pixels to be seen).
const PIXELS := {
	"big": ["Isot", 270],
	"middle": ["Keskikoko", 400],
	"small": ["Pienet", 540],
	"none": ["Ei ollenkaan", 0],
}

## What a look says nothing about stays as in PLAIN.
const PLAIN := {
	"pixels": "middle",  # the size of pixels that suits it best
	"paint_rows": 0,     # rows of the painted picture when there are no pixels (0: all)
	"edge": Vector4.ZERO, "surface": Vector4(0, 1, 0, 0),  # see cel.gdshaderinc
	"paint": {}, "wobble": 0.0, "line": 0.0, "mask": Vector2(3, 16),
	"lamp": 0.6, "veil": 0.3, "flare": 0.0, "day": 0.0, "night": 0.0, "finish": {},
	"raw": false,
}

## The first one is for those who have not chosen.
const LOOKS := {
	# A picture book: thin dark lines, watercolour and paper.
	"book": {
		"title": "Satukirja", "about": "Ääriviivoja, vesiväriä ja paperia.", "pixels": "none", "paint_rows": 810,
		"edge": Vector4(0.02, 0.14, 0.3, 0.5), "surface": Vector4(0.12, 0.8, 0.34, 0.0),
		"line": 0.8, "wobble": 1.2, "paint": {"by_her": 0.5, "pool": 1.1}, "mask": Vector2(1.5, 13),
		"lamp": 0.5, "veil": 0.2, "flare": 0.12, "day": 0.2, "night": 0.9,
		"finish": {"exposure": 0.95, "saturation": 1.08, "split": 0.4, "curve": 0.1, "paper": 0.34},
	},
	"plain": {"title": "Tavallinen", "about": "Niin kuin ennenkin.", "raw": true},
	# Square pixels, with a smooth glow over them.
	"glow": {
		"title": "Hehkuva", "about": "Lamput ja värit hehkuvat pehmeästi.",
		"edge": Vector4(0.0, 0.0, 0.6, 0.45), "surface": Vector4(0, 1, 0.16, 0.45),
		"lamp": 1.25, "veil": 0.34, "flare": 0.2, "day": 0.5, "night": 2.4,
		"finish": {"exposure": 0.9, "haze": 0.1, "saturation": 1.18, "split": 0.5, "curve": 0.34},
	},
}

const FINISH_PLAIN := {"melt": Vector2.ZERO, "sideways": 0.0, "shine": 0.0, "haze": 0.0, "exposure": 1.0,
	"saturation": 1.0, "split": 0.0, "curve": 0.0, "paper": 0.0}

## What she has chosen.
var look_name: String = LOOKS.keys()[0]
var pixels := _suits(look_name)
var look := {}

var _main: Control
var _world: SubViewport
var _picture: TextureRect
var _parts := {}
var _paint_view: SubViewport
var _finish: ShaderMaterial
var _mask: MeshInstance3D
var _brush: MeshInstance3D


## The start screen is always plain, also after a game in another look.
static func plain_light() -> void:
	RenderingServer.global_shader_parameter_set(&"look_edge", PLAIN["edge"])
	RenderingServer.global_shader_parameter_set(&"look_paint", PLAIN["surface"])


func begin(main: Control, world_view: SubViewport, picture: TextureRect) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # a new look shows at once, while the menu is open
	_main = main
	_world = world_view
	_picture = picture
	_finish = ShaderMaterial.new()
	_finish.shader = FINISH
	_finish.set_shader_parameter(&"shine_color", 1.4)
	# In the order they are drawn: each reads the picture of the one before.
	_paint_view = _pass("Paint", PAINT, _world)
	_pass("A", SHRINK, _paint_view, {"step_kind": 0})
	_pass("B", SHRINK, _parts["A"], {"step_kind": 1})
	_pass("C", SHRINK, _parts["B"], {"step_kind": 2})
	_pass("D", SHRINK, _parts["C"], {"step_kind": 2})
	_pass("E", SHRINK, _parts["D"], {"step_kind": 2})
	_pass("UpD", GROW, _parts["E"], {"same": _parts["D"].get_texture(), "wide": 0.6})
	_pass("UpC", GROW, _parts["UpD"], {"same": _parts["C"].get_texture(), "wide": 0.65})
	_pass("UpB", GROW, _parts["UpC"], {"same": _parts["B"].get_texture(), "wide": 0.72})
	_finish.set_shader_parameter(&"glow", _parts["UpB"].get_texture())
	_finish.set_shader_parameter(&"soft", _parts["A"].get_texture())
	_mask = _sheet(MASK, 127)
	_brush = _sheet(BRUSH, -128)
	_main.move_child(_picture, -1)
	_remember()
	for arg in OS.get_cmdline_user_args():  # (for tests: dev.gd)
		if arg.begins_with("--style=") and LOOKS.has(arg.trim_prefix("--style=")):
			look_name = arg.trim_prefix("--style=")
			pixels = _suits(look_name)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pixels=") and PIXELS.has(arg.trim_prefix("--pixels=")):
			pixels = arg.trim_prefix("--pixels=")
	_wear()


## Picks a look from the menu. The pixels become the size that suits it.
func choose(which: String) -> void:
	look_name = which
	pixels = _suits(which)
	_wear()
	_write_down()


func choose_pixels(which: String) -> void:
	pixels = which
	_wear()
	_write_down()


func _suits(which: String) -> String:
	return LOOKS[which].get("pixels", PLAIN["pixels"])


func _remember() -> void:
	if not Game.save_enabled:
		return
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	var which = file.get_value("graphics", "look", "")
	if not LOOKS.has(which):
		return  # a look that is no longer in the game
	look_name = which
	var size = file.get_value("graphics", "pixels", "")
	pixels = size if PIXELS.has(size) else _suits(look_name)


func _write_down() -> void:
	if not Game.save_enabled:
		return
	var file := ConfigFile.new()
	file.set_value("graphics", "look", look_name)
	file.set_value("graphics", "pixels", pixels)
	file.save(FILE)


## Dresses the world in the look she has chosen.
func _wear() -> void:
	look = PLAIN.duplicate(true)
	look.merge(LOOKS[look_name], true)
	RenderingServer.global_shader_parameter_set(&"look_edge", look["edge"])
	RenderingServer.global_shader_parameter_set(&"look_paint", look["surface"])
	var raw: bool = look["raw"]
	for part in _parts.values():
		part.render_target_update_mode = SubViewport.UPDATE_DISABLED if raw else SubViewport.UPDATE_ALWAYS
	var paints := _paints()
	_paint_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if paints else SubViewport.UPDATE_DISABLED
	_world.transparent_bg = paints
	_mask.visible = paints
	_brush.visible = look["wobble"] > 0.0 or look["line"] > 0.0
	for sheet in [_mask, _brush]:
		sheet.material_override.set_shader_parameter(&"near_at", look["mask"].x)
		sheet.material_override.set_shader_parameter(&"far_at", look["mask"].y)
	var brush: ShaderMaterial = _brush.material_override
	brush.set_shader_parameter(&"by_her", look["paint"].get("by_her", 0.0))
	brush.set_shader_parameter(&"wobble", look["wobble"] / 540.0)
	brush.set_shader_parameter(&"line", look["line"])
	brush.set_shader_parameter(&"light", 0.1 if look["line"] > 0.0 else 0.0)
	_set_on(_paint_view, "pool", look["paint"].get("pool", 0.0))
	_set_on(_parts["B"], "lamp", look["lamp"])
	_set_on(_parts["B"], "veil", look["veil"])
	for part in FINISH_PLAIN:
		_finish.set_shader_parameter(part, look["finish"].get(part, FINISH_PLAIN[part]))
	_picture.material = null if raw else _finish
	_picture.texture = (_paint_view if paints else _world).get_texture()
	_set_on(_parts["A"], "src", _picture.texture)
	fit()
	_follow()


func _paints() -> bool:
	return not look["paint"].is_empty()


## Gives every picture its size: the window may be any size, and each big pixel
## covers a whole number of the screen's own pixels.
func fit() -> void:
	var canvas := _main.get_viewport_rect().size
	var screen := Vector2(DisplayServer.window_get_size())
	if screen.x < 1.0 or screen.y < 1.0:
		screen = canvas
	if canvas.y < 1.0:
		return
	var rows: int = PIXELS[pixels][1]
	var smooth := rows == 0
	var small := Vector2i(screen)
	var covers := screen  # how much of the screen the picture covers: a little over, if the pixels do not fit evenly
	if smooth:
		# No pixels to be seen. Very big screens, and browsers, draw a little
		# smaller than the screen, and the picture is enlarged softly.
		var most := 600 if Controls.light else 1080
		if screen.y > most:
			small = Vector2i(roundi(screen.x / screen.y * most), most)
	else:
		var block := clampi(roundi(screen.y / rows), 1, 12)
		small = Vector2i(ceili(screen.x / block), ceili(screen.y / block))
		covers = Vector2(small * block)
	_world.size = small
	# The lines of the picture book cover the edges; the others smooth them, the
	# plain look only when there are no pixels.
	var smoothed: bool = (smooth or not look["raw"]) and look["line"] == 0.0
	_world.msaa_3d = Viewport.MSAA_4X if smoothed else Viewport.MSAA_DISABLED

	var painted := small
	var most_paint: int = look["paint_rows"]
	if smooth and most_paint > 0 and most_paint < small.y:
		painted = Vector2i(roundi(screen.x / screen.y * most_paint), most_paint)
	_size(_paint_view, painted)
	_brush.material_override.set_shader_parameter(&"thick", maxf(small.y / 1080.0 * 1.6, 1.0))
	_finish.set_shader_parameter(&"small", Vector2(painted if _paints() else small))
	_finish.set_shader_parameter(&"melt", Vector2.ONE if smooth else Vector2.ZERO)

	var height := 360
	for part in ["A", "B", "C", "D", "E"]:
		_size(_parts[part], Vector2i(maxi(2, roundi(covers.x / covers.y * height)), height))
		@warning_ignore("integer_division")
		height = height / 2
	for part in ["B", "C", "D"]:
		_size(_parts["Up" + part], _parts[part].size)
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if look["raw"] and not smooth else CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.position = Vector2.ZERO
	_picture.size = covers * canvas.y / screen.y


func _process(_delta: float) -> void:
	_follow()


## The air, the glow and the sunlight follow the place she is in and its time of day.
func _follow() -> void:
	if look.is_empty() or look["raw"] or _main.space == null:
		return
	var space: Node = _main.space
	var camera: Camera3D = space.rig.camera
	for sheet in [_mask, _brush]:
		if sheet.get_parent() != camera:
			camera.add_child(sheet)
		sheet.material_override.set_shader_parameter(&"girl", space.player.global_position + space.here.planet.up_at(space.player.global_position) * 0.6)
	var day: float = space.here.day
	var indoors: bool = space.player.indoors
	var sky: Dictionary = space.here.sky
	var air: Color = sky["dusk_horizon"].lerp(sky["day_horizon"], clampf(day * 2.0 - 1.0, 0.0, 1.0))
	if day < 0.5:
		air = sky["night_horizon"].lerp(sky["dusk_horizon"], day * 2.0)
	air = air.srgb_to_linear()
	RenderingServer.global_shader_parameter_set(&"look_air", Vector3(air.r, air.g, air.b))
	var surface: Vector4 = look["surface"]
	surface.z *= 0.0 if indoors else 1.0 - space.spaceness
	RenderingServer.global_shader_parameter_set(&"look_paint", surface)
	# The glow is stronger in the dark.
	_finish.set_shader_parameter(&"shine", lerpf(look["night"], look["day"], smoothstep(0.15, 0.9, day)))
	# Sunlight falls into the picture from the side where the sun is.
	var sun: Vector3 = camera.global_basis.inverse() * space.sun_way()
	var at := Vector2(sun.x, -sun.y)
	at = at.normalized() * 1.25 if at.length() > 0.01 else Vector2(0, -1.25)
	var warm := Color(1.0, 0.72, 0.4).lerp(Color(1.0, 0.9, 0.66), clampf(day * 2.0 - 1.0, 0.0, 1.0))
	var strength: float = look["flare"] * smoothstep(0.1, 0.5, day) * clampf(0.65 - sun.z * 0.35, 0.3, 1.0)
	if indoors:
		strength = 0.0
	_finish.set_shader_parameter(&"flare_at", at)
	_finish.set_shader_parameter(&"flare", Vector3(warm.r, warm.g, warm.b) * strength * (1.0 - space.spaceness))


func _exit_tree() -> void:
	for sheet in [_mask, _brush]:
		if sheet != null and sheet.get_parent() == null:
			sheet.free()


func _set_on(view: SubViewport, part: StringName, value: Variant) -> void:
	view.get_child(0).material.set_shader_parameter(part, value)


func _pass(called: String, shader: Shader, from: SubViewport, values := {}) -> SubViewport:
	var view := SubViewport.new()
	view.name = called
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rect := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(&"src", from.get_texture())
	for part in values:
		m.set_shader_parameter(part, values[part])
	rect.material = m
	view.add_child(rect)
	_main.add_child(view)
	_parts[called] = view
	return view


func _size(view: SubViewport, size: Vector2i) -> void:
	view.size = size
	view.get_child(0).size = size
	_set_on(view, &"px", Vector2.ONE / Vector2(size))


## A sheet that always covers the whole picture, drawn inside the world.
func _sheet(shader: Shader, order: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.flip_faces = true
	var m := ShaderMaterial.new()
	m.shader = shader
	m.render_priority = order
	var sheet := MeshInstance3D.new()
	sheet.mesh = quad
	sheet.material_override = m
	sheet.extra_cull_margin = 16384.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position = Vector3(0, 0, -1)
	sheet.visible = false
	return sheet
