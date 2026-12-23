extends Node
## She eats or drinks what is in her hand: up to her mouth, a bite, she chews with
## her eyes closed, and again, until it is gone. She may walk about, sit or ride
## meanwhile.
##
##   Eating.start(player, "bun")                    anything from treats.gd or foods.gd
##   Eating.start(player, "bun", when_it_is_gone)   and then this is called
##   Eating.start(player, "bun", done, model)       with a model of your own in her hand
##
## It is only the look of it: that she has one bun less is told by Game.consume().

const Items := preload("res://scripts/items.gd")
const Decor := preload("res://scripts/decor.gd")

const BITES := 3
const LIFT := 0.24    # seconds until it is at her mouth
const BITE := 0.5     # one bite with its chewing
const PLEASED := 0.4  # and a moment afterwards
const MOUTH := Vector3(0.0, -0.048, -0.196)  # (herkut) from the middle of her head

var girl: Node3D
var food: Node3D
var drink := false
var done := Callable()

var pace := 1.0  # (0: time stands still, for pictures)

var _time := 0.0
var _bitten := 0
var _pose: Callable


static func start(player: Node3D, id: String, when_gone := Callable(), model: Node3D = null) -> Node:
	var before := player.get_node_or_null(^"Eating")
	if before != null:
		before.name = "Eaten"
		before.stop()
	var one := new()
	one.name = "Eating"
	one.girl = player.girl
	one.food = model if model != null else Decor.held(id)
	one.drink = Items.ITEMS.get(id, {}).get("drink", false)
	one.done = when_gone
	player.add_child(one)
	return one


func _ready() -> void:
	process_priority = 1  # (after her own, which has moved her arms; before the food's: treat_models.gd)
	girl.hold_thing(food, false)
	_pose = _posture
	girl.pose_as(_pose, LIFT)


## True while she really has it (not when something else has taken her hands).
func going_on() -> bool:
	return is_instance_valid(food) and girl._posture == _pose


func _process(delta: float) -> void:
	if not going_on():
		queue_free()
		return
	_time += delta * pace
	var bites := clampi(int((_time - LIFT) / BITE) + 1, 0, BITES) if _time > LIFT else 0
	if bites > _bitten:
		_bitten = bites
		Sfx.play("gulp" if drink else "crunch", -9.0, randf_range(0.92, 1.12))
		if not drink:
			food.scale = Vector3.ONE * [1.0, 0.82, 0.62, 0.0001][_bitten]
			_crumbs()
	if _time > LIFT + BITE * BITES + PLEASED:
		stop()
		girl.celebrate()
		return
	_to_her_mouth()


## (herkut) How near her mouth it is: 1 when she bites, 0 while she chews.
func _near() -> float:
	if _time < LIFT:
		return 1.0
	if _time > LIFT + BITE * BITES - 0.2:
		return 0.0
	if drink:
		return 1.0
	var since := fposmod(_time - LIFT, BITE)
	return 1.0 - smoothstep(0.02, 0.18, since) + smoothstep(BITE - 0.16, BITE, since)


## Her hand goes where the food meets her mouth, whatever she holds and however she holds it.
func _to_her_mouth() -> void:
	var near := _near()
	var bite := Vector3(0.0, 0.075, 0.015)
	if food.get("bite") != null:
		var lift := smoothstep(0.0, LIFT, _time) * (near if not drink else _sip())
		var tipped := float(food.bite_tip) * lift
		food.tip = Vector3(tipped, 0.0, 0.0)
		bite = Basis(Vector3.RIGHT, deg_to_rad(tipped)) * (food.bite * food.scale.x)
	var mouth: Vector3 = girl._head.transform * MOUTH
	var hand := mouth - bite + Vector3(-0.012, -0.055, -0.035) * (1.0 - near)
	# (Never through her chin: what she cannot reach comes from a little lower.)
	girl._reach(girl._arm_l, girl._fore_l, hand, Vector3(-0.9, -1.0, 0.1), girl._posture_part)


## How far a cup is tipped: slowly up, and down again at the end.
func _sip() -> float:
	return 0.35 + 0.65 * smoothstep(LIFT, LIFT + 0.5, _time) * (1.0 - smoothstep(LIFT + BITE * BITES - 0.3, LIFT + BITE * BITES, _time))


## Puts it away, eaten or not.
func stop() -> void:
	if going_on():
		girl.pose_as()
		girl.hold_thing(null)
	if done.is_valid():
		done.call()
	done = Callable()
	queue_free()


## Her left hand goes to her mouth and stays near it (exactly: _to_her_mouth()), and her head comes to meet it.
func _posture(_t: float, _girl: Node3D) -> Dictionary:
	var near := _near()
	if drink:
		var tips: bool = food.get("bite_tip") == null or float(food.bite_tip) > 20.0
		var sip := _sip() if _time > LIFT else 0.0
		return {"pose": [null, null, null, null, 0.9, null, 0.1, null, 1.2, null], "head": Vector3(0.16 * sip if tips else -0.20, 0.0, 0.0), "eyes": smoothstep(0.3, 0.7, sip)}
	var chew := sin(_time * 21.0) * 0.035 if _time > LIFT else 0.0
	return {
		"pose": [null, null, null, null, 0.9, null, 0.1, null, 1.2, null],
		"head": Vector3(-0.34 * near - 0.05 + chew, 0.0, chew * 0.6),
		"eyes": 1.0 - near if _bitten > 0 else 0.0,
		"laugh": false,
	}


## A few crumbs fall from it.
func _crumbs() -> void:
	var some := CPUParticles3D.new()
	some.emitting = true
	some.one_shot = true
	some.amount = 6
	some.lifetime = 0.5
	some.explosiveness = 0.95
	some.local_coords = false
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.014
	bit.material = load("res://scripts/mat.gd").pair(load("res://scripts/pal.gd").CREAM)
	some.mesh = bit
	some.direction = Vector3.UP
	some.spread = 60.0
	some.initial_velocity_min = 0.3
	some.initial_velocity_max = 0.8
	some.gravity = -girl.global_position.normalized() * 5.0
	some.scale_amount_min = 0.6
	some.scale_amount_max = 1.3
	some.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(some)
	some.global_position = food.global_position
	some.finished.connect(some.queue_free)
