extends Node
## Saves work for the computer: what stands far from the camera casts no shadow (nobody can see it there), and the
## smallest things and the cats are not drawn from the other end of the village. The shadows of everything else on this planet are seen to as well.
## Looks at a few of them each frame.

const AT_ONCE := 70
## How far away one sees through the windows what is inside a shop, and its small parts.
const ROOMS := 27.0

var village

var _shapes: Array[GeometryInstance3D] = []
## From how far its shadow is still cast.
var _far := PackedFloat32Array()
var _next := 0
var _wait := 1.0


func _ready() -> void:
	# Where the sun is high the ground throws no shadow that anybody could see, but it is drawn whole into each of the sun's pictures.
	for piece: GeometryInstance3D in village.world.planet.ground_pieces:
		if piece.get_aabb().get_center().normalized().dot(village.world.sun_dir) > 0.3:
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Everything that the village has put up. Of the shops only the cats and small things: their houses see to themselves.
func _gather() -> void:
	var shops: Array = village.world.shops.values()
	# The big shapes that only cast: of the shops, and of the whole playground, which one sees from the square.
	for caster: GeometryInstance3D in shops.map(func(shop: Node) -> Node: return shop.get_node_or_null("Shadow")) + village.world.find_children("PlaygroundShadow", "", true, false):
		if caster != null:
			_shapes.append(caster)
			_far.append(28.0)
			caster.set_meta("casts", GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	for shop: Node in shops:
		for part: String in ["Inside", "Far"]:
			var shape := shop.get_node_or_null(part) as GeometryInstance3D
			if shape != null and shape.visibility_range_end > ROOMS:
				shape.visibility_range_end = ROOMS
	var cats: Array = village.own + shops + village.world.find_children("WanderCats", "", false, false)
	for node in cats:
		if is_instance_valid(node):
			_take(node, node in shops, true)
	# Then everything else on the planet, one thing in each frame: railways, the playground, the park, animals ... Whoever goes
	# there comes near them, and near they cast.
	for node in village.world.get_children():  # (no type: some are gone when their turn comes)
		if not is_instance_valid(node) or node in cats or node == village or node in [village.world.player, village.world.planet, village.world.get("rocket")] or node.name == &"Garden":
			continue
		await get_tree().process_frame
		if is_instance_valid(node):
			_take(node, false, false)


func _take(node: Node, a_shop: bool, ours: bool) -> void:
	if is_instance_valid(node):
		var all: Array = node.find_children("*", "GeometryInstance3D", true, false)
		if node is GeometryInstance3D:
			all.append(node)
		for shape: GeometryInstance3D in all:
			var box := shape.get_aabb().size
			var size := maxf(box.x, maxf(box.y, box.z))
			var cat := shape.name.begins_with("Skin") or shape.name.begins_with("Worn")
			if a_shop and not cat and size > 1.2 or shape.has_meta("casts"):
				continue
			if ours and cat and shape.visibility_range_end <= 0.0:
				shape.visibility_range_end = 25.0
			if node.name == &"GameHide" and cat and shape.visibility_range_end <= 0.0:
				shape.visibility_range_end = 25.0  # (they wait by their tree, far beyond the furniture shop)
			if shape.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON or ours and shape.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				_shapes.append(shape)
				_far.append(10.0 if cat or size < 1.2 else (15.0 if size < 5.0 else (22.0 if size < 9.0 else 32.0)))
				shape.set_meta("casts", shape.cast_shadow)


## A string of lanterns or flags throws no shadow: it would be some dots on the ground, for 20 000 triangles.
static func no_shadow(string: Node) -> void:
	for shape: GeometryInstance3D in string.find_children("*", "GeometryInstance3D", true, false) + ([string] if string is GeometryInstance3D else []):
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_gather()
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or _shapes.is_empty():
		return
	var eye := camera.global_position
	for k in mini(AT_ONCE, _shapes.size()):
		_next = (_next + 1) % _shapes.size()
		var shape = _shapes[_next]
		if not is_instance_valid(shape) or not shape.is_inside_tree():
			continue
		# (Its middle: the parts of a sewn patch lie round their own.)
		var away: float = eye.distance_to(shape.global_transform * shape.get_aabb().get_center())
		var how: int = shape.get_meta("casts")
		if how == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			shape.visible = away < _far[_next] + 2.0
		else:
			var now: bool = away < _far[_next] + (1.5 if shape.cast_shadow != 0 else 0.0)
			shape.cast_shadow = how if now else 0
