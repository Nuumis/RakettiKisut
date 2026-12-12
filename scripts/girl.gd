extends Node3D
## The girl with cat ears, built from simple shapes and animated in code.
## She faces -Z and her feet are at this node's position.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Outfit := preload("res://scripts/outfit.gd")
const Decor := preload("res://scripts/decor.gd")

const CHEER_TIME := 0.8

## Set every frame by player.gd.
var speed := 0.0
var on_floor := true

## Her body parts by name, for outfit.gd to hang clothes on: body, head, arm_l,
## arm_r, leg_l, leg_r (joints), dress, hem, collar, shoe_l, shoe_r (shapes)
## and fringe (the two locks of hair on her forehead).
var parts := {}
## Everything outfit.gd has put on her, so that it can be taken off again.
var outfit_pieces: Array = []

var _body: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _head: Node3D
var _ear_l: Node3D
var _ear_r: Node3D
var _glow := 0.0
var _glow_tint := Color.WHITE
var _rod_back: Node3D
var _rod_hand: Node3D
var _held: Node3D
var _held_id := ""
var _rod_tip: Node3D

var _time := 0.0
var _stride := 0.0
var _swing := 0.0
var _air := 0.0
var _lean := 0.0
var _squash := 0.0
var _has_rod := false
var _holding := false
var _hold := 0.0
var _cast_kick := 0.0
var _cheer := 0.0
var _sitting := false
var _sit := 0.0
var _swimming := false
var _swim := 0.0
## True while she rides the dirt bike (dirt_bike.gd): hands on the handlebars.
var on_bike := false
var _ride := 0.0
var _next_twitch := 2.0


func _ready() -> void:
	var skin := Mat.pair(Pal.SKIN)
	var dress := Mat.pair(Pal.RED)
	var cream := Mat.pair(Pal.CREAM)
	var hair := Mat.pair(Pal.DARK)
	var pink := Mat.pair(Pal.PINK)
	var dark := Mat.glow(Pal.COFFEE)
	var shine := Mat.glow(Pal.WHITE[0])

	_body = Build.pivot(self)

	# Legs swing from the hips; the round ends are her shoes.
	_leg_l = _limb(_body, Vector3(-0.075, 0.31, 0.0), 0.26, 0.042, skin, hair, 0.058)
	_leg_r = _limb(_body, Vector3(0.075, 0.31, 0.0), 0.26, 0.042, skin, hair, 0.058)

	# Dress with a pale hem and collar.
	var dress_shape := Build.cylinder(_body, 0.085, 0.215, 0.34, dress, Vector3(0.0, 0.44, 0.0))
	var hem_shape := Build.cylinder(_body, 0.22, 0.225, 0.035, cream, Vector3(0.0, 0.275, 0.0))
	var collar_shape := Build.cylinder(_body, 0.1, 0.115, 0.04, cream, Vector3(0.0, 0.605, 0.0))

	# Arms swing from the shoulders; the round ends are her hands.
	_arm_l = _limb(_body, Vector3(-0.125, 0.575, 0.0), 0.24, 0.034, skin, skin, 0.043)
	_arm_r = _limb(_body, Vector3(0.125, 0.575, 0.0), 0.24, 0.034, skin, skin, 0.043)

	# Head: face in front, hair over the top and back, a fringe and two bunches.
	_head = Build.pivot(_body, Vector3(0.0, 0.8, 0.0))
	Build.sphere(_head, 0.2, skin)
	Build.sphere(_head, 0.212, hair, Vector3(0.0, 0.025, 0.035))
	var fringe := []
	for side in [-1.0, 1.0]:
		fringe.append(Build.sphere(_head, 0.075, hair, Vector3(0.07 * side, 0.125, -0.125), Vector3(1.0, 0.7, 0.8), 10))
		Build.sphere(_head, 0.075, hair, Vector3(0.185 * side, -0.07, 0.06), Vector3.ONE, 10)
		Build.sphere(_head, 0.052, hair, Vector3(0.205 * side, -0.165, 0.07), Vector3.ONE, 10)
		Build.sphere(_head, 0.031, dark, Vector3(0.075 * side, 0.0, -0.186), Vector3(1.0, 1.3, 0.5), 10)
		Build.sphere(_head, 0.011, shine, Vector3(0.075 * side + 0.012, 0.016, -0.2), Vector3.ONE, 8)
		Build.sphere(_head, 0.032, pink, Vector3(0.122 * side, -0.052, -0.156), Vector3(1.0, 0.6, 0.35), 10)
	Build.sphere(_head, 0.013, dress, Vector3(0.0, -0.068, -0.19), Vector3(1.7, 0.8, 0.5), 8)
	_ear_l = _ear(-1.0, hair, pink)
	_ear_r = _ear(1.0, hair, pink)

	# Clothes from the shop are put on by outfit.gd, which needs to know her parts.
	parts = {
		"body": _body, "head": _head,
		"arm_l": _arm_l, "arm_r": _arm_r, "leg_l": _leg_l, "leg_r": _leg_r,
		"dress": dress_shape, "hem": hem_shape, "collar": collar_shape,
		"shoe_l": _leg_l.get_meta("end"), "shoe_r": _leg_r.get_meta("end"),
		"fringe": fringe,
	}

	# The fishing rod exists twice: slung on her back, and in her hand while fishing.
	_rod_back = Build.pivot(_body, Vector3(0.03, 0.5, 0.135), Vector3(0.0, 0.0, 28.0))
	_make_rod(_rod_back)
	_held = Build.pivot(_arm_l, Vector3(0.0, -0.27, -0.02))
	_rod_hand = Build.pivot(_arm_r, Vector3(0.0, -0.25, 0.0), Vector3(-125.0, 0.0, 0.0))
	_rod_tip = _make_rod(_rod_hand)
	_update_rods()


func _limb(parent: Node3D, at: Vector3, length: float, radius: float, mat: Material,
		end_mat: Material, end_radius: float) -> Node3D:
	var joint := Build.pivot(parent, at)
	Build.capsule(joint, radius, length, mat, Vector3(0.0, -length * 0.5, 0.0))
	var end := Build.sphere(joint, end_radius, end_mat, Vector3(0.0, -length, 0.0), Vector3.ONE, 10)
	joint.set_meta("end", end)  # the hand or shoe, so clothes can recolour it
	return joint


func _ear(side: float, fur: Material, inner: Material) -> Node3D:
	var ear := Build.pivot(_head, Vector3(0.105 * side, 0.15, 0.0), Vector3(0.0, 0.0, -20.0 * side))
	Build.cylinder(ear, 0.0, 0.08, 0.16, fur, Vector3(0.0, 0.07, 0.0), Vector3.ZERO, 8)
	Build.cylinder(ear, 0.0, 0.048, 0.11, inner, Vector3(0.0, 0.055, -0.03), Vector3.ZERO, 8)
	return ear


## Builds a rod standing up from `parent` and returns a marker at its tip.
func _make_rod(parent: Node3D) -> Node3D:
	Build.cylinder(parent, 0.009, 0.02, 1.25, Mat.pair(Pal.WOOD), Vector3(0.0, 0.45, 0.0), Vector3.ZERO, 6)
	Build.cylinder(parent, 0.035, 0.035, 0.03, Mat.pair(Pal.RED), Vector3(0.03, 0.06, 0.0),
			Vector3(0.0, 0.0, 90.0), 8)
	return Build.pivot(parent, Vector3(0.0, 1.075, 0.0))


func _process(delta: float) -> void:
	_time += delta
	var walking := on_floor and speed > 0.3
	var target_swing := clampf(speed / 4.0, 0.0, 1.5) * 0.55 if walking else 0.0
	_swing = lerpf(_swing, target_swing, 1.0 - exp(-12.0 * delta))
	if walking:
		_stride += delta * (5.5 + speed * 1.5)
	_air = lerpf(_air, 0.0 if on_floor else 1.0, 1.0 - exp(-10.0 * delta))
	_hold = move_toward(_hold, 1.0 if _holding else 0.0, delta * 4.0)
	_cast_kick = move_toward(_cast_kick, 0.0, delta * 2.5)
	_squash = lerpf(_squash, 0.0, 1.0 - exp(-9.0 * delta))
	_cheer = maxf(_cheer - delta, 0.0)
	var cheer_progress := 1.0 - _cheer / CHEER_TIME if _cheer > 0.0 else 0.0
	var cheer := sin(cheer_progress * PI)

	_sit = move_toward(_sit, 1.0 if _sitting else 0.0, delta * 5.0)
	_swim = move_toward(_swim, 1.0 if _swimming else 0.0, delta * 4.0)
	_ride = move_toward(_ride, 1.0 if on_bike else 0.0, delta * 5.0)

	# Legs and arms swing in opposite pairs. A positive turn swings a limb forward.
	# Sitting, both legs point straight out in front. Swimming, the legs kick
	# and the arms paddle out in front, one after the other.
	var step := sin(_stride) * _swing
	var kick := sin(_time * 9.0) * 0.45
	_leg_l.rotation.x = lerpf(lerpf(step + _air * 0.35, -0.25 + kick, _swim), 1.45, _sit)
	_leg_r.rotation.x = lerpf(lerpf(-step - _air * 0.2, -0.25 - kick, _swim), 1.45, _sit)
	var arm_swing := -step * 0.85
	var arms_out := (_air * 1.1 + cheer * 2.3) * (1.0 - _swim)
	var paddle := sin(_time * 5.0) * 0.7
	_arm_l.rotation = Vector3(lerpf(arm_swing, 2.2 + paddle, _swim), 0.0, -0.14 - arms_out - 0.15 * _swim)
	# While fishing the right arm holds the rod out in front; a cast flicks it back then forward.
	var rod_arm := 1.25 - sin(_cast_kick * PI) * 1.5
	_arm_r.rotation = Vector3(lerpf(lerpf(-arm_swing, 2.2 - paddle, _swim), rod_arm, _hold), 0.0,
			(0.14 + arms_out + 0.15 * _swim) * (1.0 - _hold))
	# On the dirt bike her feet are on the pegs and her hands on the handlebars.
	if _ride > 0.0:
		_leg_l.rotation = Vector3(lerpf(_leg_l.rotation.x, 0.72, _ride), 0.0, -0.3 * _ride)
		_leg_r.rotation = Vector3(lerpf(_leg_r.rotation.x, 0.72, _ride), 0.0, 0.3 * _ride)
		var up := cheer * 1.2
		_arm_l.rotation = _arm_l.rotation.lerp(Vector3(1.12 + up, 0.0, -0.2), _ride)
		_arm_r.rotation = _arm_r.rotation.lerp(Vector3(1.12 + up, 0.0, 0.2), _ride)
	elif _leg_l.rotation.z != 0.0:
		_leg_l.rotation.z = 0.0
		_leg_r.rotation.z = 0.0

	# Bob while walking, hop and spin when happy, squash when landing, lean when running.
	# Sitting, her whole body drops so that her hips rest on this node's position.
	# Swimming, she leans well forward and bobs with the water.
	var bob := absf(sin(_stride)) * 0.035 * (_swing / 0.55) * (1.0 - _swim)
	_body.position.y = lerpf(bob + cheer * 0.28 + sin(_time * 3.0) * 0.03 * _swim, -0.29, _sit)
	_body.scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash, 1.0 + _squash * 0.5)
	_lean = lerpf(_lean, clampf((speed - 4.5) / 2.5, 0.0, 1.0) * 0.16 if on_floor else 0.0,
			1.0 - exp(-8.0 * delta))
	_body.rotation.x = lerpf(lerpf(-_lean, -0.6, _swim), -0.2, _ride)
	_body.rotation.y = cheer_progress * TAU if _cheer > 0.0 and _ride <= 0.0 else 0.0
	_head.rotation.z = sin(_time * 0.9) * 0.035
	# Swimming, her head tips back so her face stays out of the water.
	_head.rotation.x = lerpf(sin(_time * 0.6) * 0.02, 0.45, _swim)

	# Every few seconds one ear gives a little twitch.
	_next_twitch -= delta
	if _next_twitch <= 0.0:
		_next_twitch = randf_range(1.8, 5.0)
		var ear := _ear_l if randf() < 0.5 else _ear_r
		var twitch := create_tween()
		twitch.tween_property(ear, "rotation:x", 0.45, 0.07)
		twitch.tween_property(ear, "rotation:x", 0.0, 0.16)


## Sitting pose on or off (on a train bench, for example).
func sit(on: bool) -> void:
	_sitting = on


## Swimming pose on or off.
func swim(on: bool) -> void:
	_swimming = on


func land() -> void:
	_squash = 0.28


func jump() -> void:
	_squash = -0.18


## A happy hop and spin with both arms up.
func celebrate() -> void:
	_cheer = CHEER_TIME


## Dresses her in exactly these clothes: part of her -> item id (see items.gd).
func set_outfit(wearing: Dictionary) -> void:
	Outfit.dress(self, wearing)
	# The rod hangs outside the jetpack; the baby monkey holds on over the rod.
	_rod_back.position.z = 0.26 if wearing.has("back") and wearing["back"] != "monkey_pal" else 0.135
	_spread_glow(self)


## 1 makes her shine in her own bright colours whatever the light (the
## lollipop); 0 is normal. `tint` colours the shine (purple for the magic mushroom).
func set_glow(amount: float, tint := Color.WHITE) -> void:
	_glow = amount
	_glow_tint = tint
	_spread_glow(self)


func _spread_glow(node: Node) -> void:
	if node is GeometryInstance3D:
		# While she shines, her things wear a plain bright colour instead of their own material.
		if node.has_meta("plain"):
			node.material_override = node.get_meta("plain")
			node.remove_meta("plain")
		if _glow > 0.5 and node.material_override is ShaderMaterial:
			node.set_meta("plain", node.material_override)
			node.material_override = Mat.shine(node.material_override, _glow_tint)
	for child in node.get_children():
		_spread_glow(child)


func set_rod(has_rod: bool) -> void:
	_has_rod = has_rod
	_update_rods()


## Puts a small model of item `id` in her left hand ("" for empty hands).
func hold_item(id: String) -> void:
	if id == _held_id:
		return
	_held_id = id
	for child in _held.get_children():
		child.queue_free()
	if id != "":
		_held.add_child(Decor.held(id))
	_spread_glow(self)


func hold_rod(on: bool) -> void:
	_holding = on
	_update_rods()


func cast() -> void:
	_cast_kick = 1.0


## Where the tip of the rod is in the world while she holds it.
func rod_tip() -> Vector3:
	return _rod_tip.global_position


func _update_rods() -> void:
	_rod_hand.visible = _has_rod and _holding
	_rod_back.visible = _has_rod and not _holding
