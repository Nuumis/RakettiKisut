extends Node3D
## Shells to find on the beach: six of them lie in the sand, each with a glint now and then. She picks one up, holds it to her ear and hears
## the water in it; then it flies to its place in a heart that somebody has drawn in the sand. What she has found stays found as long
## as the game is on. When the heart is full, it glitters and the lifeguard waves.

const Props := preload("res://scripts/props.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")

## Degrees round the lake and metres from its middle, and which shell.
const WHERE := [[187.6, 13.6, "fan"], [198.6, 13.1, "spiral"], [214.5, 13.0, "blue"], [226.5, 14.9, "fan"], [236.5, 13.7, "spiral"], [192.5, 17.0, "blue"]]
const HEART := [221.5, 16.3]

static var kept := {}

var world
var side: Node3D

var _shells: Array[Node3D] = []
var _places: Array[Vector3] = []
var _taken := -1
var _since := 0.0
var _glint := 2.0
var _heart: Node3D


func build() -> void:
	add_to_group("interactable")
	_heart = Node3D.new()
	world.stand(_heart, side.shore(HEART[0], HEART[1]), side.shore(HEART[0], 2.0))
	world.note_thing(side.shore(HEART[0], HEART[1]), 0.9)
	_draw()
	for k in 6:
		var spot := _line((k + 0.5) / 6.0 * TAU)
		_places.append(world.planet.ground_point(_heart.to_global(Vector3(spot.x, 0.0, spot.y)).normalized()))
		var shell := Props.make("lake_shell_" + WHERE[k][2], {}, {"solid": false})
		var dir: Vector3 = side.shore(WHERE[k][0], WHERE[k][1])
		world.stand(shell, dir, side.shore(WHERE[k][0] + 25.0 * (k % 3 - 1), 6.0))
		shell.scale = Vector3.ONE * 1.25
		_shells.append(shell)
		if kept.has(k):
			_lay(k)


## The line of the heart, metres to the right and toward one who looks at the lake.
func _line(a: float) -> Vector2:
	return Vector2(16.0 * pow(sin(a), 3.0), -1.35 * (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * 0.042


## The heart, drawn into the sand with a stick: a groove that is wider here and narrower there.
func _draw() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var corners := PackedInt32Array()
	var many := 56
	for k in many + 1:
		var a := 0.06 + (TAU - 0.10) * k / many
		var at := _line(a)
		var on := (_line(a + 0.02) - _line(a - 0.02)).normalized()
		var wide := (0.040 + 0.009 * sin(a * 7.0)) * smoothstep(0.0, 3.0, minf(k, many - k) + 0.4)
		for s: float in [-1.0, 1.0]:
			var up: Vector3 = _heart.to_global(Vector3(at.x - on.y * wide * s, 0.0, at.y + on.x * wide * s)).normalized()
			points.append(_heart.to_local(world.planet.ground_point(up) + up * 0.012))
			normals.append(Vector3.UP)
		if k > 0:
			var c := k * 2
			corners.append_array([c - 2, c, c - 1, c - 1, c, c + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var skin := ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var groove := MeshInstance3D.new()
	groove.mesh = skin
	var ink := (Mat.cel(Color("c59a62"), Color("9c7748")) as Material).duplicate()
	if ink is BaseMaterial3D:
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	groove.material_override = ink
	groove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	groove.visibility_range_end = 30.0
	_heart.add_child(groove)


func _lay(k: int) -> void:
	var up := _places[k].normalized()
	_shells[k].global_transform = Transform3D(world.planet.upright_basis(up, _heart.global_position.normalized()).scaled(Vector3.ONE * 1.25), world.planet.ground_point(up))


func _nearest(from: Vector3) -> int:
	var best := -1
	for k in 6:
		if not kept.has(k) and (best < 0 or from.distance_squared_to(_shells[k].global_position) < from.distance_squared_to(_shells[best].global_position)):
			best = k
	return best


func reach_distance(from: Vector3) -> float:
	var k := _nearest(from)
	if k < 0 or _taken >= 0 or world.player.swimming:
		return INF
	var far := from.distance_to(_shells[k].global_position)
	return far if far < 1.3 else INF


func prompt() -> String:
	return "[E]  Poimi simpukka"


func interact(who: Node) -> void:
	_taken = _nearest(who.global_position)
	if _taken < 0:
		return
	_since = 0.0
	kept[_taken] = true
	who.face_toward(_shells[_taken].global_position.normalized())
	who.girl.pose_as(_posture)


## She bends down for it, rises and holds it to her ear with her eyes shut.
func _posture(seconds: float, _girl: Node) -> Dictionary:
	var down := smoothstep(0.0, 0.32, seconds) * (1.0 - smoothstep(0.42, 0.85, seconds))
	var ear := smoothstep(0.55, 0.95, seconds)
	var pose: Array = [null, null, null, null, null, null, null, null, null, null, null, null]
	if down > 0.02:
		pose[11] = -0.95 * down
	pose[5] = lerpf(1.15 * smoothstep(0.0, 0.3, seconds), 1.55, ear)
	pose[7] = 0.45 * ear
	pose[9] = lerpf(0.1, 2.25, ear)
	return {"pose": pose, "head": Vector3(-0.25 * down, 0.0, -0.20 * ear * (1.0 + 0.15 * sin(seconds * 2.4))), "eyes": 1.0 if ear > 0.9 and seconds < 2.7 else 0.0}


func _process(delta: float) -> void:
	var who: Node3D = world.player
	if _taken < 0:
		_glint -= delta
		if _glint <= 0.0:
			_glint = randf_range(1.6, 3.2)
			var k := _nearest(who.global_position)
			if k >= 0 and who.global_position.distance_squared_to(_shells[k].global_position) < 80.0:
				var up := _shells[k].global_position.normalized()
				Puffs.stars(self, _shells[k].global_position + up * 0.10, up)
		return
	var was := _since
	_since += delta
	var shell := _shells[_taken]
	if was < 0.36 and _since >= 0.36:
		shell.visible = false
		var held := Props.make("lake_shell_" + WHERE[_taken][2], {}, {"solid": false})
		held.rotation = Vector3(0.0, 0.0, PI * 0.5)
		who.girl.hold_thing(held)
		Sfx.play("pop", -12.0, 1.2)
	if was < 1.0 and _since >= 1.0:
		Sfx.play("splash", -26.0, 0.45)
	if was < 1.9 and _since >= 1.9:
		Sfx.play("splash", -28.0, 0.38)
	if _since < 2.9 and not who.swimming and not who.riding:
		return
	who.girl.hold_thing(null)
	who.girl.pose_as()
	var from: Vector3 = who.global_position + who.global_basis.y * 0.9
	var k := _taken
	_taken = -1
	_lay(k)
	var to := shell.global_transform
	var over := from.lerp(to.origin, 0.5) + from.normalized() * (1.2 + from.distance_to(to.origin) * 0.12)
	shell.visible = true
	var fly := func(t: float) -> void:
		shell.global_position = from.lerp(over, t).lerp(over.lerp(to.origin, t), t)
		shell.global_basis = to.basis.rotated(to.origin.normalized(), (1.0 - t) * 9.0)
	fly.call(0.0)
	var tween := create_tween()
	tween.tween_method(fly, 0.0, 1.0, clampf(from.distance_to(to.origin) * 0.09, 0.6, 1.6)).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_landed.bind(k))


func _landed(k: int) -> void:
	var up := _places[k].normalized()
	Sfx.play("pop", -10.0, 0.9 + 0.08 * kept.size())
	Puffs.one(self, _shells[k].global_position + up * 0.05, up * 0.2, 0.06)
	if kept.size() < 6:
		return
	Sfx.play("sparkle", -8.0)
	for place in _places:
		Puffs.stars(self, place + up * 0.12, up)
	var guard: Node3D = side.beach.guard
	if guard != null:
		guard._do("wave")
