extends Node3D
## The wishing tree. Once a day she may tie a ribbon to it, in a colour of her choice, and make a wish. The ribbons stay there
## (Game.extra.ribbons); some were there before she came.

const Nature := preload("res://scripts/nature.gd")
const Painted := preload("res://scripts/painted.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Gesture := preload("res://scripts/woods/gesture.gd")

const COLORS := [[Color("e8475a"), "Punainen"], [Color("f7a43c"), "Oranssi"], [Color("f7d75a"), "Keltainen"], [Color("6cc070"), "Vihreä"], [Color("5aa6e0"), "Sininen"], [Color("b077d6"), "Violetti"]]
const OLD := {3: 4, 11: 2, 17: 0, 24: 5, 30: 3}      # the ribbons of others: [which place]: colour

var world
var _places: PackedVector3Array
var _hung := {}                  # place -> colour
var _lists: Array[MultiMesh] = []
var _time := 0.0
var _new := -1
var _fresh := 1.0
var _rest := 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_child(Nature.shape("woods_wish"))
	Gesture.solid(self, 0.42, 2.0)
	_places = Nature.marks("woods_wish", "ribbon")
	_hung = OLD.duplicate()
	var hers: Variant = Game.extra.get("ribbons", [])
	if hers is Array:
		for k in (hers as Array).size():
			_hung[_place_for(k)] = clampi(int(hers[k]), 0, COLORS.size() - 1)
	for color: Array in COLORS:
		var paint := Painted.new()
		var pair := [color[0], (color[0] as Color).darkened(0.25)]
		for side: float in [-1.0, 1.0]:
			var rows := []
			for k in 6:
				var t := k / 5.0
				var x := side * (0.012 + 0.045 * t) + 0.012 * sin(t * 7.0 + side)
				var z := 0.022 * sin(t * 6.0 + side * 1.4)
				var y := -0.02 - (0.50 + 0.06 * side) * t
				rows.append([Vector3(x - 0.024, y, z), Vector3(x + 0.024, y - 0.012, z)])
			paint.skin(rows, pair, false, 0.0, true)
		paint.put(Painted.ball(0.030, 7, 5), Vector3.ZERO, pair)
		var one := paint.shown()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = one.mesh
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = one.material_override if one.material_override != null else one.mesh.surface_get_material(0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-3.0, 0.0, -3.0), Vector3(6.0, 4.0, 6.0))
		node.visibility_range_end = 60.0
		add_child(node)
		one.free()
		_lists.append(many)
	_count()


## Hers go round the tree, first where one sees them best; a new one takes the place of the oldest when all are full.
func _place_for(k: int) -> int:
	var free: Array = range(_places.size()).filter(func(i: int) -> bool: return not OLD.has(i))
	return free[(k * 11) % free.size()]


func _count() -> void:
	for c in COLORS.size():
		_lists[c].instance_count = _hung.values().count(c)
	_sway()


func _sway() -> void:
	var at := PackedInt32Array()
	at.resize(COLORS.size())
	for place: int in _hung:
		var c: int = _hung[place]
		var size := 1.0
		if place == _new:
			size = maxf(0.01, _fresh)
		var turn := Basis(Vector3.UP, place * 1.3 + 0.35 * sin(_time * 0.9 + place)) * Basis(Vector3.RIGHT, 0.16 * sin(_time * 1.7 + place * 0.8))
		_lists[c].set_instance_transform(at[c], Transform3D(turn.scaled(Vector3(size, size, size)), _places[place]))
		at[c] += 1


func _today() -> String:
	return Time.get_date_string_from_system()


func reach_distance(from: Vector3) -> float:
	var away := from.distance_to(global_position)
	return away * 0.8 if away < 2.3 and _rest <= 0.0 else INF


func prompt() -> String:
	return "[E]  Kuuntele puuta" if Game.extra.get("ribbon_day", "") == _today() else "[E]  Ripusta nauha"


func interact(_who: Node) -> void:
	world.player.face_toward(global_position.normalized())
	if Game.extra.get("ribbon_day", "") == _today():
		# The tree hums, and a few blossoms come sailing down.
		_rest = 3.0
		Gesture.gesture(world.player, func(_t: float, _girl: Node3D) -> Dictionary:
			return {"pose": [0.0, 0.0, 0.03, 0.03, 1.35, 1.35, 0.2, 0.2, 0.3, 0.3, 0.0, -0.12], "eyes": -1.0, "head": Vector3(0.0, 0.5, 0.15)}, 2.6)
		for k in 4:
			Sfx.play("chime", -13.0, [0.5, 0.63, 0.75, 1.0][k])
			Puffs.stars(self, to_global(_places[(k * 9) % _places.size()]), global_basis.y)
			await get_tree().create_timer(0.55).timeout
		return
	Game.page_requested.emit("res://scripts/woods/choose.gd", {"sign": "Toivomuspuu", "does": "Tämä nauha",
			"list": COLORS, "done": _tie})


func _tie(color: int) -> bool:
	_hang(color)
	return true


func _hang(color: int) -> void:
	get_tree().root.find_child("Hud", true, false).close_window()
	var hers: Array = Game.extra.get("ribbons", []) if Game.extra.get("ribbons", []) is Array else []
	hers.append(color)
	var room := _places.size() - OLD.size()
	if hers.size() > room:
		hers = hers.slice(hers.size() - room)
	Game.extra["ribbons"] = hers
	Game.extra["ribbon_day"] = _today()
	Game.save_game()
	_new = _place_for(hers.size() - 1)
	_hung[_new] = color
	_fresh = 0.0
	_rest = 3.0
	_count()
	Gesture.look_on(world.player, self, Vector3(2.2, 1.15, -3.0), Vector3(0.0, 1.35, -0.6), 3.6)
	# She stretches up on her toes, and shuts her eyes for the wish.
	Gesture.gesture(world.player, func(t: float, _girl: Node3D) -> Dictionary:
		var tying := 1.0 - smoothstep(1.1, 1.5, t)
		var folded := smoothstep(1.2, 1.7, t)
		return {"pose": [0.0, 0.0, 0.03, 0.03, lerpf(1.3, 2.75, tying), lerpf(1.3, 2.85, tying), 0.1, 0.1, lerpf(1.5, 0.3, tying), lerpf(1.5, 0.3, tying), 0.0, 0.0], "up": 0.03 * tying, "eyes": -1.0 * folded, "head": Vector3(0.35 * tying - 0.25 * folded, 0.0, 0.0)}, 3.0)
	Sfx.play("cloth", -8.0, 1.2)
	await get_tree().create_timer(0.7).timeout
	create_tween().tween_property(self, "_fresh", 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.0).timeout
	Sfx.play("sparkle", -6.0, 0.9)
	for k in 5:
		Puffs.stars(self, to_global(_places[(k * 7) % _places.size()] + Vector3.UP * 0.3), global_basis.y)
		await get_tree().create_timer(0.12).timeout


func _process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if world.player.global_position.distance_to(global_position) > 30.0:
		return
	_time += delta
	_sway()
