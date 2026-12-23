extends "res://scripts/playground/act.gd"
## The drinking fountain: a fat stone cat that hugs a bowl. It sleeps, with one eye that opens when somebody
## comes near. She hops onto the stone before it, leans over the bowl and drinks from the arc of water,
## gulp after gulp. Whoever presses its paw meanwhile gets the water in the face.

const Clay := preload("res://scripts/clay.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Mat := preload("res://scripts/mat.gd")
const SHADER := preload("res://shaders/playground.gdshader")

enum {WALK, STEP, DRINK, WET, WIPE}

const GULPS := 3
const GULP := 0.62            # seconds for one
const LEAN := -0.60
## How the water comes out (shaders/playground.gdshader): up, ahead, seconds one sees it, how thick.
const TRICKLE := Vector4(0.10, 0.36, 0.232, 0.0085)
const ARC := Vector4(1.05, 1.52, 0.172, 0.0135)
const SQUIRT := Vector4(0.75, 3.30, 0.092, 0.025)
const DROP := [Color("c9ecea"), Color("8ecbd2")]

var drunk := 0                # gulps, for the test
var squirted := 0

var _water: ShaderMaterial
var _jet := TRICKLE
var _lids: Array[MeshInstance3D] = []
var _open: Array[float] = [0.0, 0.0]
var _phase := WALK
var _since := 0.0
var _walk := 0.4
var _stone: Vector3
var _paw: Vector3
var _press := 0.0
var _look := 0.0


func _ready() -> void:
	add_to_group("interactable")
	Clay.still(self, "playground_fountain")
	var marks: Dictionary = Clay.mesh("playground_fountain").get_meta("marks")
	var eye := _mark(marks, "eye")
	for side: float in [-1.0, 1.0]:
		_lids.append(Clay.still(self, "playground_fountain_lid", {}, eye + Vector3(0.112 * side, 0.0, 0.0), Vector3(0.0, -24.0 * side, 0.0)))
	_stone = _mark(marks, "stand")
	_paw = _mark(marks, "paw")
	_water = ShaderMaterial.new()
	_water.shader = SHADER
	_water.set_shader_parameter(&"what", 2)
	_water.set_shader_parameter(&"spout", _mark(marks, "mouth"))
	_water.set_shader_parameter(&"jet", _jet)
	var skin := MeshInstance3D.new()
	skin.mesh = _make_water(marks["water"])
	skin.material_override = _water
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skin)


func _mark(marks: Dictionary, called: String) -> Vector3:
	return Vector3(marks[called][0], marks[called][1], marks[called][2])


## The water in the bowl (its marks: x, how high, z, how wide) and a tube for the jet.
func _make_water(bowl: Array) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(at: Vector3, uv: Vector2, kind: float) -> void:
		made.set_normal(Vector3.UP)
		made.set_uv(uv)
		made.set_uv2(Vector2(kind, 0.0))
		made.add_vertex(at)
	const ROUND := 18
	var middle := Vector3(bowl[0], bowl[1], bowl[2])
	for k in ROUND:
		var a := Vector3(sin(k * TAU / ROUND), 0.0, cos(k * TAU / ROUND)) * float(bowl[3])
		var b := Vector3(sin((k + 1) * TAU / ROUND), 0.0, cos((k + 1) * TAU / ROUND)) * float(bowl[3])
		for corner: Vector3 in [middle, middle + b, middle + a]:
			put.call(corner, Vector2.ZERO, 0.0)
	const LONG := 12
	const SIDES := 6
	for j in LONG:
		for k in SIDES:
			for corner: Vector2 in [Vector2(k, j), Vector2(k + 1, j), Vector2(k + 1, j + 1), Vector2(k, j), Vector2(k + 1, j + 1), Vector2(k, j + 1)]:
				# (Where it is thrown to is only known in the shader: here it lies inside the box round the whole.)
				put.call(middle + Vector3(0.0, 0.35 * corner.y / LONG, 0.2), Vector2(corner.x / SIDES, corner.y / LONG), 1.0)
	return made.commit()


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	return Vector2(at.x, at.z + 0.45).length() if absf(at.y) < 1.2 else INF


func prompt() -> String:
	return "[E]  Juo vettä" if not busy else ("[E]  Paina tassua" if _phase == DRINK else "")


func interact(_who: Node) -> void:
	if not busy:
		begin()
		_walk = clampf(walk_time(Vector3(0.0, 0.0, -1.1)), 0.25, 1.1)
		_next(WALK)
		drunk = 0
		Sfx.play("blip", -12.0)
		show_round(_shot, 1.1)
	elif _phase == DRINK and _since > 0.45:
		_next(WET)
		squirted += 1
		_press = 1.0


func _next(phase: int) -> void:
	_phase = phase
	_since = 0.0


## It sleeps, and peeps with one eye when somebody comes.
func _process(delta: float) -> void:
	var who := player()
	if who == null or not is_visible_in_tree():
		return
	_look -= delta
	var near: bool = busy or who.global_position.distance_squared_to(global_position) < 9.0
	if not near and _open[0] <= 0.0 and _open[1] <= 0.0 and _jet.is_equal_approx(TRICKLE):
		return
	for k in 2:
		var wish := 0.0
		if busy:
			wish = 1.0 if _phase == WET or (_phase == WIPE and squirted > 0) else (0.55 if k == 0 and _phase == DRINK else 0.0)
		elif near and k == 0:
			wish = 0.7 if fmod(-_look, 5.0) > 0.18 else 0.0
		_open[k] = move_toward(_open[k], wish, delta * (9.0 if _phase == WET else 3.5))
		_lids[k].scale = Vector3(1.0, 1.0 - 0.70 * _open[k], 1.0 - 0.25 * _open[k])
		_lids[k].position.y = 0.893 + 0.038 * _open[k]
	var goal := TRICKLE
	if busy and _phase == DRINK:
		goal = ARC
	elif busy and _phase == WET:
		goal = SQUIRT if _since < 0.55 else TRICKLE
	elif busy and _phase != WIPE:
		goal = TRICKLE.lerp(ARC, 0.7)
	_jet = _jet.lerp(goal, 1.0 - exp(-delta * (22.0 if _phase == WET else 9.0)))
	if _jet.distance_squared_to(goal) < 0.00001:
		_jet = goal
	_water.set_shader_parameter(&"jet", _jet)


func _act(delta: float) -> void:
	_since += delta
	match _phase:
		WALK:
			walk_round(Vector3(0.0, 0.0, -1.10), Basis.looking_at(Vector3.BACK, Vector3.UP), 1.0, time / _walk, delta)
			if time >= _walk:
				_from = seat.transform
				_next(STEP)
				Sfx.play("jump", -16.0, 1.4)
		STEP:
			var k := clampf(_since / 0.34, 0.0, 1.0)
			seat.transform = _from.interpolate_with(Transform3D(Basis.looking_at(Vector3.BACK, Vector3.UP), _stone), smoothstep(0.0, 1.0, k))
			seat.position.y += 0.10 * sin(k * PI)
			body.want([0.9 * sin(k * PI), 0.35 * sin(k * PI), 1.1 * sin(k * PI) + 0.03, 0.5 * sin(k * PI) + 0.03, 0.6 * k, 0.6 * k, 0.3, 0.3, 0.6, 0.6, 0.0, -0.12])
			if k >= 1.0:
				_next(DRINK)
		DRINK:
			var part := smoothstep(0.0, 0.40, _since)
			var beat := (_since - 0.52) / GULP
			var bob := 0.0
			if beat > 0.0:
				bob = maxf(0.0, sin(fposmod(beat, 1.0) * TAU)) * 0.10
				if int(beat) >= drunk and drunk < GULPS and fposmod(beat, 1.0) > 0.08:
					drunk += 1
					Sfx.play("gulp", -10.0, randf_range(0.96, 1.12))
			body.want([0.10 * part, 0.10 * part, 0.12, 0.12, 0.9, 0.9, 0.2, 0.2, 0.4, 0.4, 0.02, LEAN * part + bob * 0.25])
			body.head_goal = Vector3(0.30 * part - bob, 0.0, 0.0)
			body.eyes_goal = 1.0 if beat > 0.0 else 0.0
			if part > 0.3:
				_hold_on()
			if beat > GULPS:
				_next(WIPE)
		WET:
			_get_wet()
		WIPE:
			# The back of her hand over her mouth, a deep breath, and down from the stone.
			var up := smoothstep(0.0, 0.25, _since)
			body.want([0.0, 0.0, 0.03, 0.03, 0.2, null, 0.2, null, 0.3, null, 0.0, 0.07 * up])
			body.head_goal = Vector3(0.12 * up, 0.0, 0.0)
			body.eyes_goal = 1.0 if _since < 0.62 else 0.0
			body.laugh = _since > 0.3
			if _since < 0.55:
				hold(1.0, seat.transform * Vector3(lerpf(0.10, -0.07, smoothstep(0.18, 0.5, _since)), 0.66, -0.205))
			elif _since > 0.75:
				_off()
	if _phase != WIPE and _phase != WALK and _since > 0.5 and not Game.input_blocked():
		if Input.get_axis("move_forward", "move_back") > 0.5 or absf(Input.get_axis("move_left", "move_right")) > 0.6 or Input.is_action_just_pressed("jump"):
			_next(WIPE)
			_since = 0.6


## One hand on the edge of the bowl, the other on its paw.
func _hold_on() -> void:
	hold(-1.0, Vector3(0.160, 0.580, -0.335))
	hold(1.0, _paw * Vector3(-1.0, 1.0, 1.0) + Vector3(0.0, 0.012 - 0.02 * _press, -0.02))
	for side: float in [-1.0, 1.0]:
		stand_on(side, _stone + Vector3(-0.07 * side, 0.0, 0.0))


func _get_wet() -> void:
	_press = move_toward(_press, 0.0, get_physics_process_delta_time() * 3.0)
	var t := _since
	if t < 0.10:
		_hold_on()
		return
	if t - get_physics_process_delta_time() < 0.10:
		Sfx.play("splash", -9.0, 1.5)
		Sfx.play("wee", -8.0, 1.15)
		_drops(12, 0.75)
	# Back from it with both arms up, then she shakes the water out of her hair like a puppy, and laughs.
	var hit := smoothstep(0.10, 0.22, t) * (1.0 - smoothstep(0.55, 0.85, t))
	var shaken := smoothstep(0.62, 0.75, t) * (1.0 - smoothstep(1.20, 1.40, t))
	body.want([0.12 * hit, -0.10 * hit, 0.25 * hit + 0.05, 0.10, 1.9 * hit + 0.3, 1.9 * hit + 0.3, 0.7 * hit + 0.35, 0.7 * hit + 0.35, 1.2 * hit + 0.3, 1.2 * hit + 0.3, 0.05, 0.26 * hit - 0.14 * shaken])
	body.head_goal = Vector3(0.22 * hit - 0.12 * shaken, sin(t * 34.0) * 0.55 * shaken, 0.0)
	body.eyes_goal = 1.0 if t < 1.35 else 0.0
	body.laugh = t > 0.5
	if t > 0.75 and t < 1.2 and int(t * 11.0) != int((t - get_physics_process_delta_time()) * 11.0):
		_drops(3, 0.45)
	if t > 1.65:
		_next(WIPE)
		_since = 0.56


## Drops fly from her face.
func _drops(many: int, wide: float) -> void:
	var face := seat.global_transform * Vector3(0.0, 0.80, -0.16)
	for k in many:
		var out := seat.global_basis * Vector3(randf_range(-1.0, 1.0), randf_range(-0.35, 0.85), randf_range(-0.9, 0.4)).normalized()
		Puffs._fly(player(), face + out * 0.10, face + out * wide * randf_range(0.5, 1.0), randf_range(0.014, 0.030), Mat.pair(DROP), randf_range(0.35, 0.6))


func _off() -> void:
	Sfx.play("jump", -14.0, 1.3)
	let_go(global_basis * Vector3(0.0, 2.1, -1.5), 0.2)


func _stopped() -> void:
	_press = 0.0
	_look = 0.0


func _shot() -> Array:
	return [Vector3(0.0, 0.70, -0.30), -88.0, 1.80, 0.20, Vector3(0.0, 0.02, 0.0)]
