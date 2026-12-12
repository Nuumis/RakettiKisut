extends Node
## Little signs that show where something important is: the meteor, the magic
## stone, the rocket she left somewhere, and the planets while she is flying.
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
##
## space.gd makes this and sets `space`.

const Pal := preload("res://scripts/pal.gd")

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
		if not Game.ui_open:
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
		if space.rocket.in_flight():
			# While flying, every planet: the one she came from and the ones ahead.
			for land in space.lands:
				if land != space.here or space.spaceness > 0.9:
					var away: float = maxf(0.0, girl.distance_to(land.position) - Planet.RADIUS)
					# The sign hangs over the top of the planet as the camera sees it,
					# or shows the way round if the planet she is at hides it.
					var point: Vector3 = land.position
					if land != space.here:
						point = space.way_to(land)
					if point == land.position:
						point += camera.global_basis.y * (Planet.RADIUS + 5.0)
					_add({"point": point, "text": "%s  %d m" % [land.title, roundi(away / 5.0) * 5],
							"color": land.sign_color}, girl, camera, small, whole)

	func _add(info: Dictionary, girl: Vector3, camera: Camera3D, small: Vector2, whole: Vector2) -> void:
		var point: Vector3 = info["point"]
		var up := girl.normalized()
		if info.get("on_ground", false) and Planet.RADIUS * up.angle_to(point) > ROUND_THE_BEND:
			# Far round the planet: point along the ground, the way she would walk there.
			var along := point - up * point.dot(up)
			if along.length() < 0.01:
				return
			point = girl + up * 1.0 + along.normalized() * ROUND_THE_BEND
		# Where it is as the camera sees it: x to the right, y up, -z ahead.
		var seen := camera.global_transform.affine_inverse() * point
		var middle := whole * 0.5
		var entry := {"text": info["text"], "color": info["color"], "in_view": false}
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
		if not space.rocket.in_flight():
			# On foot she cannot look over her head and down behind her, so the
			# arrow says "turn round" until she faces the right way.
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
		for entry in _shown:
			var at: Vector2 = entry["at"]
			var color: Color = entry["color"]
			var bob := sin(_time * 4.0) * 4.0
			var words_at := at
			if entry["in_view"]:
				at += Vector2(0.0, -32.0 + bob)
				_arrow(at, Vector2.DOWN, color)
				words_at = at + Vector2(0.0, -36.0)
			else:
				var way: Vector2 = entry["way"]
				at += way * bob
				_arrow(at, way, color)
				words_at = at + Vector2(0.0, 40.0 if way.y < 0.0 else -40.0)
			_words(entry["text"], words_at)

	func _arrow(at: Vector2, way: Vector2, color: Color) -> void:
		var side := way.orthogonal()
		# Long and narrow with a notch at the back, so it is clear which way it points.
		draw_colored_polygon(PackedVector2Array([at + way * 29.0, at - way * 21.0 + side * 20.0,
				at - way * 10.0, at - way * 21.0 - side * 20.0]), Pal.COFFEE)
		draw_colored_polygon(PackedVector2Array([at + way * 19.0, at - way * 13.0 + side * 12.0,
				at - way * 5.0, at - way * 13.0 - side * 12.0]), color)

	func _words(text: String, centre: Vector2) -> void:
		var font := get_theme_default_font()
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		# Keep the whole name on the screen.
		var x := clampf(centre.x - wide * 0.5, 12.0, size.x - wide - 12.0)
		var at := Vector2(x, centre.y + 7.0)
		for i in 4:
			var mine := Rect2(at - Vector2(4.0, 20.0), Vector2(wide + 8.0, 27.0))
			if not _taken.any(func(other: Rect2) -> bool: return other.intersects(mine)):
				break
			at.y += 28.0
		_taken.append(Rect2(at - Vector2(4.0, 20.0), Vector2(wide + 8.0, 27.0)))
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 8, Pal.LEMON)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Pal.COFFEE)
