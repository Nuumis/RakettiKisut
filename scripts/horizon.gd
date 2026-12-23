extends Node3D
## Hides what is behind the round edge of the planet, so that a big planet full of
## trees and houses costs no more to draw than what she can see of it.
##
## home_planet.gd makes this. Anything big or made of many shapes should be told to it:
##
##     world.horizon.watch(node, dir, radius, height)
##     world.horizon.watch(node, dir, radius, height, true)   # and it stands still while it is hidden
##
## `dir` is where it stands, `radius` how far it reaches from there along the ground
## and `height` how high above the ground its top is, all in metres.
##
## From the air, where the whole planet is in sight at once, it also hides what is so
## far away that it would only be a few dots: a flower pot long before a house.
##
## Everything that nobody has told about is found by itself when the planet is ready (find_others()): cats, animals,
## trains, stalls ... Such a thing keeps its `visible`, for that belongs to its own script: only the renderer is told not
## to draw its shapes while it is behind the edge. What is added to the planet later is drawn as always, unless somebody
## calls find_others() again.

const Planet := preload("res://scripts/planet.gd")

## Hills may be this much lower than the smooth ball: one sees over them a little further.
const DIP := 1.0
## All of them are looked through once in this many frames.
const ROUNDS := 6
## A thing is hidden when it is this many times its own size away: on the desktop, and in the browser.
const TOO_FAR := [75.0, 42.0]

## Set by the planet's script before this is added to it.
var world

var _nodes: Array[Node3D] = []
var _dirs := PackedVector3Array()
var _spans := PackedFloat32Array()  # how far over the edge it can still be seen, as an angle
var _fars := PackedFloat32Array()   # hidden when it is further away than this
var _rests: Array[bool] = []
var _shown: Array[bool] = []
var _next := 0
var _ground: Node
var _was := Vector3.ZERO

# What was found by itself: things of at most this many metres across, or single shapes.
const WHOLE := 8.0
const OTHER_ROUNDS := 8
var _others: Array = []            # the node that moves it
var _middles := PackedVector3Array()  # its middle, as that node sees it
var _radii := PackedFloat32Array()
var _shapes: Array = []            # its shapes
var _in_sight := PackedByteArray()
var _known := {}
var _turn := 0
var _rounds := 0


## (`one`: how big one of them is, when `node` is a whole patch of small things.)
func watch(node: Node3D, dir: Vector3, radius: float, height: float, rests := false, one := 0.0) -> void:
	var ground: float = world.planet.ground_radius
	_nodes.append(node)
	_dirs.append(dir)
	_spans.append(radius / ground + acos((ground - DIP) / (ground + maxf(height, 0.0))))
	_fars.append(maxf(one if one > 0.0 else maxf(radius, height), 1.0) * TOO_FAR[1 if Controls.light else 0])
	_rests.append(rests)
	_shown.append(true)


## The ground itself. (Its shadow, which keeps the sun off the night side, is thrown by a plainer ball: planet.gd.)
func watch_ground() -> void:
	for piece: MeshInstance3D in world.planet.ground_pieces:
		var box := piece.get_aabb()
		var dir := box.get_center().normalized()
		var reach := 0.0
		for k in 8:
			reach = maxf(reach, dir.angle_to(box.get_endpoint(k)) * world.planet.ground_radius)
		watch(piece, dir, reach, 5.0)


func _ready() -> void:
	_ground = world.planet.get_node("Ground")
	watch_ground()


## Finds everything on the planet that is not watched yet (see above). It is safe to call it many times.
func find_others() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			_known[node.get_instance_id()] = true
	for node: Node in [world.get("player"), world.get("rig"), world.get("planet"), world.get_meta(&"garden", null), self]:
		if node != null:
			_known[node.get_instance_id()] = true
	for child in world.get_children():
		_find(child)
	if world.space != null and world.space.get("rocket") is Node3D:
		_find(world.space.rocket)


func _find(node: Node) -> void:
	if _known.has(node.get_instance_id()):
		return
	var parts := node.get_children()
	var shapes := []
	var box := AABB()
	if node is Node3D:
		var back: Transform3D = (node as Node3D).global_transform.affine_inverse()
		var all := node.find_children("*", "GeometryInstance3D", true, false)
		if node is GeometryInstance3D:
			all.append(node)
		for shape: GeometryInstance3D in all:
			if _known.has(shape.get_instance_id()):
				return
			var own := back * shape.global_transform * shape.get_aabb()
			box = own if shapes.is_empty() else box.merge(own)
			shapes.append(shape)
		if shapes.is_empty():
			return
		# Those that move by themselves are followed one by one: animals, wagons, cats.
		var movers := 0
		for part in parts:
			movers += int(part is Node3D and part.get_script() != null)
		if (box.size.length() > WHOLE or movers > 1) and not parts.is_empty():
			shapes = [node] if node is GeometryInstance3D else []
			if not shapes.is_empty():
				box = (node as GeometryInstance3D).get_aabb()
		else:
			parts = []
		if not shapes.is_empty() and box.size.length() < 60.0:
			_known[node.get_instance_id()] = true
			_others.append(node)
			_middles.append(box.get_center())
			_radii.append(box.size.length() * 0.5 * (node as Node3D).global_basis.get_scale().x)
			_shapes.append(shapes)
			_in_sight.append(1)
	for part in parts:
		_find(part)


func _look_at_others(eye: Vector3, toward: Vector3, high: float, edge: float, all: bool) -> void:
	var ground: float = world.planet.ground_radius
	var here: Vector3 = world.global_position
	var too_far: float = TOO_FAR[1 if Controls.light else 0]
	for k in _others.size() if all else ceili(_others.size() / float(OTHER_ROUNDS)):
		_turn = (_turn + 1) % _others.size()
		_rounds += 1 if _turn == 0 else 0
		var node: Variant = _others[_turn]
		if not is_instance_valid(node):
			continue
		var at: Vector3 = (node as Node3D).global_transform * _middles[_turn] - here
		var radius := _radii[_turn]
		var top := at.length()
		var seen := at.distance_to(eye) < radius + 8.0
		if not seen and top > 1.0:
			seen = toward.dot(at / top) > cos(minf(edge + (radius + 1.5) / ground + acos(minf((ground - DIP) / (top + radius), 1.0)), PI)) and high < maxf(radius, 1.0) * too_far
		# (Those that are hidden are told so again now and then: a script that shows its thing shows it here too.)
		if seen != (_in_sight[_turn] == 1) or not seen and (_rounds + _turn) % 5 == 0:
			_in_sight[_turn] = int(seen)
			for shape: Variant in _shapes[_turn]:
				if is_instance_valid(shape):
					RenderingServer.instance_set_visible((shape as GeometryInstance3D).get_instance(), seen and (shape as GeometryInstance3D).is_visible_in_tree())


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _nodes.is_empty():
		return
	var eye: Vector3 = camera.global_position - world.global_position
	var far: float = eye.length()
	if far < 1.0:
		return
	var toward := eye / far
	var ground: float = world.planet.ground_radius
	var edge := acos(clampf((ground - DIP) / far, -1.0, 1.0))
	var many := ceili(_nodes.size() / float(ROUNDS))
	if not _others.is_empty():
		_look_at_others(eye, toward, far - ground, edge, eye.distance_to(_was) > 4.0)
	if eye.distance_to(_was) > 4.0:
		many = _nodes.size()  # she has been moved to another place
		_next = 0
	_was = eye
	for k in many:
		var i := (_next + k) % _nodes.size()
		var node := _nodes[i]
		if not is_instance_valid(node):
			continue
		var seen := toward.dot(_dirs[i]) > cos(minf(edge + _spans[i], PI)) and (far - ground < _fars[i] or node.get_parent() == _ground)
		if seen != _shown[i]:
			_shown[i] = seen
			node.visible = seen
			if _rests[i]:
				node.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	_next = (_next + many) % _nodes.size()
