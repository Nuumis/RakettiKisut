extends Node
## Little signs that show where something important is: the meteor, the magic
## stone, the rocket she left somewhere. While she flies there are none: the
## planets are easy to see as they are.
## If the thing is in view, its name floats above it. If it is not, an arrow at
## the edge of the screen shows which way to turn.
##
## Anything in the group "pointed_at" can have a sign. It needs a method
## pointer_info() giving {} for "no sign now", or:
##   point      where it is
##   text       its name
##   color      the colour of the arrow
##   on_ground  true for things on the ground: if it is far round the planet,
##              the sign shows the way to walk instead of pointing through the ground
##   rocket     true draws a little rocket in place of the arrow
##
## space.gd makes this and sets `space`.

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")

## Further than this round the planet the sign shows the way to walk.
const ROUND_THE_BEND := 24.0

var space


func _ready() -> void:
	var screen := CanvasLayer.new()
	screen.layer = 7
	screen.custom_viewport = get_tree().root
	add_child(screen)
	var signs := Signs.new()
	signs.space = space
	screen.add_child(signs)


class Signs extends Control:
	const Planet := preload("res://scripts/planet.gd")
	## The size of the arrows, and of the letters under them.
	const ARROW := 0.75
	const LETTERS := 23
	var space
	var _shown: Array[Dictionary] = []
	## Where names have already been written in this picture, so that no name covers another.
	var _taken: Array[Rect2] = []
	var _time := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS  # so the signs go away behind the pause menu

	func _process(delta: float) -> void:
		_time += delta
		_shown.clear()
		if not Game.ui_open and not space.rocket.in_flight():
			_gather()
		size = get_tree().root.get_visible_rect().size
		queue_redraw()

	func _gather() -> void:
		var girl: Vector3 = space.player.global_position
		var camera: Camera3D = space.rig.camera
		var small := Vector2(camera.get_viewport().get_visible_rect().size)
		var whole := get_tree().root.get_visible_rect().size
		if small.x < 1.0 or small.y < 1.0:
			return
		var asked: Array = get_tree().get_nodes_in_group("pointed_at")
		for thing in asked:
			if not thing.can_process():
				continue
			var info: Dictionary = thing.pointer_info()
			if not info.is_empty():
				_add(info, girl, camera, small, whole)

	func _add(info: Dictionary, girl: Vector3, camera: Camera3D, small: Vector2, whole: Vector2) -> void:
		var point: Vector3 = info["point"]
		var up: Vector3 = space.here.planet.up_at(girl)
		var far: bool = space.here.planet.ground_radius * up.angle_to(point) > ROUND_THE_BEND
		if space.here.planet.cube_edge > 0.0:
			far = up.dot(space.here.planet.up_at(point)) < 0.9  # on another side of the cube
		if info.get("on_ground", false) and far:
			# Far round the planet: point along the ground, the way she would walk there.
			var along := point - up * point.dot(up)
			if along.length() < 0.01:
				return
			point = girl + up * 1.0 + along.normalized() * ROUND_THE_BEND
		# Where it is as the camera sees it: x to the right, y up, -z ahead.
		var seen := camera.global_transform.affine_inverse() * point
		var middle := whole * 0.5
		var entry := {"text": info["text"], "color": info["color"], "rocket": info.get("rocket", false), "in_view": false}
		if seen.z < -0.1:
			var at := camera.unproject_position(point) / small * whole
			var room := Rect2(Vector2(70.0, 60.0), whole - Vector2(140.0, 230.0))
			# The corners belong to the coins and the list of tasks.
			var covered := Rect2(whole.x - 330.0, 0.0, 330.0, 190.0).has_point(at) or Rect2(0.0, 0.0, 240.0, 130.0).has_point(at)
			if room.has_point(at) and not covered:
				entry["in_view"] = true
				entry["at"] = at
				_shown.append(entry)
				return
		var way := Vector2(seen.x, -seen.y)
		way = way.normalized() if way.length() > 0.001 else Vector2.RIGHT
		# She cannot look over her head and down behind her, so the arrow says
		# "turn round" until she faces the right way.
		var flat := point - camera.global_position
		flat -= up * flat.dot(up)
		var turn: float = space.rig.forward(up).signed_angle_to(flat, up)
		if absf(turn) > 0.6:
			way = Vector2(-signf(turn), 0.0)
		entry["way"] = way
		entry["at"] = middle + Vector2(way.x * whole.x * 0.4, way.y * whole.y * 0.24)
		_shown.append(entry)

	func _draw() -> void:
		_taken.clear()
		var bob := sin(_time * 4.0) * 3.0
		for entry in _shown:
			var at: Vector2 = entry["at"]
			var words_at := at
			if entry["in_view"]:
				at += Vector2(0.0, -24.0 + bob)
				_sign(entry, at, Vector2.DOWN)
				words_at = at + Vector2(0.0, -28.0)
			else:
				var way: Vector2 = entry["way"]
				# Two signs on the same side of the screen: one below the other.
				for k in 3:
					if not _taken.any(func(other: Rect2) -> bool: return other.grow(20.0).has_point(at)):
						break
					at.y += 66.0
				at += way * bob
				_sign(entry, at, way)
				words_at = at + Vector2(0.0, 30.0 if way.y < 0.0 else -30.0)
			entry["words_at"] = words_at
			_taken.append(Rect2(at - Vector2(11.0, 11.0), Vector2(22.0, 22.0)))
		for entry in _shown:
			_words(entry["text"], entry["words_at"])

	func _sign(entry: Dictionary, at: Vector2, way: Vector2) -> void:
		if entry["rocket"]:
			_little_rocket(at, way)
		else:
			_arrow(at, way, entry["color"])

	func _arrow(at: Vector2, way: Vector2, color: Color) -> void:
		# Cut out of paper, long and narrow with a notch at the back, so it is clear which way it points.
		var side := way.orthogonal()
		var edge := PackedVector2Array()
		for corner: Vector2 in [Vector2(0.0, 25.0), Vector2(17.0, -17.0), Vector2(0.0, -8.0), Vector2(-17.0, -17.0)]:
			edge.append(at + (side * corner.x + way * corner.y) * ARROW)
		var item := get_canvas_item()
		Ink.shadow(item, edge, Vector2(1.5, 3.0))
		draw_colored_polygon(edge, color)
		Ink.ink(item, edge, Vector2.ZERO, 3.4, Style.INK, 4)

	## A little red rocket with its nose toward the real one.
	func _little_rocket(at: Vector2, way: Vector2) -> void:
		var flicker := 3.0 * sin(_time * 22.0)
		_shape(at, way, 1.0, [Vector2(-5.0, -12.0), Vector2(5.0, -12.0), Vector2(0.0, -23.0 - flicker)], Color("f7a83c"))
		for edge in 2:
			# First everything a little bigger in dark brown, then the colours on top.
			var fat := 2.4 if edge == 0 else 0.0
			for side: float in [-1.0, 1.0]:
				_shape(at, way, 1.0, [Vector2((5.0 - fat) * side, 1.0 + fat), Vector2((12.0 + fat) * side, -8.0),
						Vector2((12.0 + fat) * side, -15.0 - fat), Vector2((5.0 - fat) * side, -10.0 - fat)], Pal.COFFEE if edge == 0 else Pal.TURF)
			_shape(at, way, 1.0, [Vector2(0.0, 20.0 + fat * 1.4), Vector2(5.0 + fat, 12.0), Vector2(7.5 + fat, 3.0), Vector2(6.0 + fat, -12.0 - fat),
					Vector2(-6.0 - fat, -12.0 - fat), Vector2(-7.5 - fat, 3.0), Vector2(-5.0 - fat, 12.0)], Pal.COFFEE if edge == 0 else Pal.SCARLET)
		draw_circle(at + way * 3.0, 4.6, Pal.COFFEE)
		draw_circle(at + way * 3.0, 3.1, Pal.LEMON)

	## A shape whose corners are given as (to the side, toward `way`).
	func _shape(at: Vector2, way: Vector2, scaled: float, corners: Array, color: Color) -> void:
		var side := way.orthogonal()
		var points := PackedVector2Array()
		for corner: Vector2 in corners:
			points.append(at + (side * corner.x + way * corner.y) * scaled)
		draw_colored_polygon(points, color)

	## Its name, on a little tag of paper.
	func _words(text: String, centre: Vector2) -> void:
		var font := Style.font_names()
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x
		var tag := Rect2(centre - Vector2(wide * 0.5 + 10.0, 15.0), Vector2(wide + 20.0, 31.0))
		# Keep the whole name on the screen.
		tag.position.x = clampf(tag.position.x, 12.0, size.x - tag.size.x - 12.0)
		for i in 4:
			if not _taken.any(func(other: Rect2) -> bool: return other.intersects(tag)):
				break
			tag.position.y += 34.0
		_taken.append(tag)
		var item := get_canvas_item()
		var edge := Ink.outline(tag.size, 6.0, text.length() + 2, 1.1)
		Ink.shadow(item, edge, tag.position + Vector2(1.5, 3.0))
		Ink.cut_out(item, edge, tag.position, Style.PAPER, Style.PAPER.lerp(Style.PAPER_DEEP, 0.7), 7.0)
		Ink.ink(item, edge, tag.position, 1.9, Style.INK, text.length())
		draw_string(font, tag.position + Vector2(10.0, 23.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS, Style.INK)
