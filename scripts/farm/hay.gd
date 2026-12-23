extends "res://scripts/springy.gd"
## The haystack under the hatch of the barn. A hen naps in it: whoever lands in the hay is told so.

const Critter := preload("res://scripts/critter.gd")

var hen: Critter
var _up := 0.0      # how far out of the hay she is
var _stays := 0.0


func press(hard: float) -> void:
	super(hard)
	if hard < 0.25 or _stays > 0.0:
		return
	if hen == null:
		hen = Critter.new()
		hen.species = "hen"
		hen.variant = 1
		add_child(hen)
	_stays = 3.2
	hen.position = Vector3(-size.x * 0.42, size.y * 0.35, -size.z * 0.30)
	hen.visible = true
	get_tree().create_timer(0.45).timeout.connect(func() -> void: hen.own.joy())


var _fell := 0.0


## (She may also slide off its side instead of bouncing: that is a visit too.)
func _physics_process(delta: float) -> void:
	super(delta)
	if world == null or world.player == null:
		return
	var girl: CharacterBody3D = world.player
	var at := to_local(girl.global_position)
	var over := Vector2(at.x, at.z).length() < 1.9 and at.y > 0.3 and at.y < size.y + 0.8
	var rising: float = girl.velocity.dot(global_basis.y.normalized())
	if over and _fell < -2.0 and rising > -0.5 and _stays <= 0.0:
		press(0.5)
		Sfx.play(sound, -6.0)
	_fell = rising if over else 0.0


func _process(delta: float) -> void:
	if hen == null or not hen.visible:
		return
	_stays -= delta
	_up = move_toward(_up, 1.0 if _stays > 0.4 else 0.0, delta * 3.2)
	hen.position.y = size.y * lerpf(0.30, 0.70, smoothstep(0.0, 1.0, _up))
	hen.watching = true
	hen.watch_point = world.player.global_position + global_basis.y * 0.7
	var to := to_local(world.player.global_position) - hen.position
	hen.rotation.y = lerp_angle(hen.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-6.0 * delta))
	if _stays <= 0.0 and _up <= 0.0:
		hen.visible = false
