extends Node
## She strokes a cat. She kneels down and holds out her hand; the cat leaves what it is doing,
## comes to her (down from its bench, if it sits on one) and stands crosswise before her. Her
## hand goes over its head, along its back and up its tail, again and again: the cat pushes
## its head into her hand, its back rises under it, its eyes close and it purrs.
##
##   Stroking.start(player, cat, done)     `cat` is a walking_cat.gd with nothing in its paws
##
## □ once more goes on with it, and as soon as she wants to walk it is over. `done` is called
## then: whoever owns the cat takes it home (busy_cat.gd does all of this by itself).
##
## A cat that another script moves (wander_cats.gd, story_cat.gd) must be left alone by it until
## `done`: do not set its transform, pace, spin or sitting meanwhile. It stands beside her then,
## and goes on from there.

const Planet := preload("res://scripts/planet.gd")
const CatWay := preload("res://scripts/cat_way.gd")
const Clay := preload("res://scripts/clay.gd")

## How far the middle of the cat is from her, and how long one stroke takes.
const BESIDE := 0.345
## ...and how far it stands ahead, so that its head is not before her face.
const AHEAD := 0.055
const STROKE := 2.05
const STROKES := 3
const THANKS := 1.5
## If they are further apart than this, something has put her somewhere else: it is over.
const APART := 1.0
# Her arm, as in girl.gd: the upper arm, and from the elbow to her palm.
const UPPER := 0.115
const LOWER := 0.134
const KNEEL := -0.150

var player: Node3D
var cat: Node3D
var done := Callable()

var _way: CatWay
var _comes := true
var _time := 0.0          # since she knelt down
var _stroke := 0.0        # since the strokes began
var _left := STROKES
var _side := 1.0          # 1: its head is at her right
var _hand := Vector3.ZERO # where her palm goes, in the world
var _on := 0.0            # how far the hand is on the cat
var _pose: Callable
var _purr: AudioStreamPlayer
var _ends := -1.0
var _hearts := 0
var _wants_away := 0.0
var _start_facing := Vector3.ZERO
var _press := 0.0
var _turned := 0.0
var _thanks := 0.0        # while it looks up at her at the end
var _s := 0.0             # where on the cat the hand is, as in back_spot()


static func start(who: Node3D, which: Node3D, when_over := Callable()) -> Node:
	var before := who.get_node_or_null(^"Stroking")
	if before != null:
		before.name = "Stroked"
		before.stop()
	var one := new()
	one.name = "Stroking"
	one.player = who
	one.cat = which
	one.done = when_over
	who.add_child(one)
	return one


func _ready() -> void:
	add_to_group("interactable")
	process_priority = 5  # after her and the cat
	var up := Planet.up(player.global_position)
	var to: Vector3 = cat.global_position - player.global_position
	to = to - up * to.dot(up)
	to = to.normalized() if to.length() > 0.05 else player.facing
	_start_facing = to
	player.face_toward(player.global_position + to if player.planet.cube_edge > 0.0 else to)
	# It turns the flank to her that needs the least turning.
	var right := to.cross(up)
	_side = 1.0 if (-cat.global_basis.z).dot(right) >= 0.0 else -1.0
	var ahead := right * _side
	var at := CatWay.floor_under(cat, player.global_position + to * BESIDE + ahead * AHEAD, up)
	_way = CatWay.new(cat, Transform3D(Basis(ahead.cross(up), up, -ahead), at), 1.05)
	cat.sitting = false
	cat.watching = true
	cat.stroke_side = -_side  # (she is on its left when its head is at her right)
	_pose = _posture
	player.girl.pose_as(_pose, 0.34)
	_purr = AudioStreamPlayer.new()
	_purr.stream = Sfx.purring()
	_purr.volume_db = -60.0
	add_child(_purr)
	if cat.has_method("glad"):
		cat.glad()
	Sfx.play("meow", -11.0, 1.35)
	player.rig.show_from(_camera, 1.1)


## True while she really does it (not when something else has taken her away).
func going_on() -> bool:
	return _ends < 0.0 and is_instance_valid(cat) and not player.riding and player.girl._posture == _pose \
			and cat.global_position.distance_to(player.global_position) < (APART + 3.0 if _comes else APART)


func reach_distance(_from: Vector3) -> float:
	return -0.5 if _ends < 0.0 else INF


func prompt() -> String:
	return "[E]  Silitä"


func interact(_who: Node) -> void:
	if _comes:
		return
	_left = maxi(_left, 2)
	if _thanks > 0.0:
		_thanks = 0.0
		cat.watching = false
		_stroke = 0.0
		_hearts = 0


func _process(delta: float) -> void:
	_time += delta
	if _ends >= 0.0:
		_ends -= delta
		_purr.volume_db = lerpf(_purr.volume_db, -60.0, delta * 1.5)
		if _ends < 0.0 or not is_instance_valid(cat):
			queue_free()
		return
	if not going_on():
		stop()
		return
	if _wants_to_go(delta):
		stop()
		return
	cat.watch_point = player.global_position + Planet.up(player.global_position) * 0.5
	if _comes:
		if _way.step(delta):
			_comes = false
			cat.watching = false
			_stroke = 0.0
			cat.pace = 0.0
			_purr.play()
		_reach_out(delta)
		return
	if _thanks > 0.0:
		_thanks -= delta
		cat.stroked = move_toward(cat.stroked, 0.0, delta * 2.0)
		cat.stroke_press = 0.0
		_press = 0.0
		_turned = lerpf(_turned, 0.0, 1.0 - exp(-5.0 * delta))
		player.facing = _start_facing.rotated(Planet.up(player.global_position), _turned * _side)
		_reach_out(delta)
		_purr.volume_db = lerpf(_purr.volume_db, -22.0, delta)
		if _thanks <= 0.0:
			stop()
		return
	_stroke += delta
	_pet(delta)
	_purr.volume_db = lerpf(_purr.volume_db, -15.0, 1.0 - exp(-1.6 * delta))


## She pushes the stick for a moment: enough of that.
func _wants_to_go(delta: float) -> bool:
	var pushed := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.35 or Input.is_action_just_pressed("jump")
	_wants_away = _wants_away + delta if pushed and _time > 0.35 else 0.0
	return _wants_away > 0.12


## Before the cat is there: her hand held out, low, with the palm up.
func _reach_out(delta: float) -> void:
	var up := Planet.up(player.global_position)
	var ahead := _start_facing
	var to := player.global_position + ahead * 0.31 + ahead.cross(up) * 0.06 * _side + up * (0.20 + 0.012 * sin(_time * 4.0))
	if _thanks > 0.0:
		# Her hand rests at the side of its neck.
		to = cat.back_spot(0.30).origin - ahead * 0.045 - up * 0.02
	_hand = to if _hand == Vector3.ZERO else _hand.lerp(to, 1.0 - exp(-8.0 * delta))
	_on = move_toward(_on, 0.0, delta * 2.0)


## One stroke after the other. `s` goes from the head (0) along the back to the root of the
## tail (1) and up it.
func _pet(delta: float) -> void:
	var t := fposmod(_stroke, STROKE)
	var round_ := int(_stroke / STROKE)
	var s := 0.0
	if t < 0.30:
		s = 0.0
	else:
		s = smoothstep(0.30, 1.62, t) * 0.55 + clampf((t - 0.30) / 1.32, 0.0, 1.0) * 0.75
	_s = s
	var on := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(1.60, 1.80, t))
	_press = on
	var spot: Transform3D = cat.back_spot(s)
	var first: Transform3D = cat.back_spot(0.0)
	var over := spot.origin + spot.basis.y * lerpf(0.055, 0.0, on)
	if t > 1.60:
		# Back to the head through the air.
		var up := Planet.up(player.global_position)
		var k := smoothstep(1.60, STROKE, t)
		over = spot.origin.lerp(first.origin, k) + up * (0.055 + 0.07 * sin(k * PI))
	_hand = over if _on > 0.99 else _hand.lerp(over, 1.0 - exp(-14.0 * delta))
	_on = move_toward(_on, 1.0, delta * 3.0)
	cat.stroked = move_toward(cat.stroked, 1.0, delta * 2.5)
	cat.stroke_at = s
	cat.stroke_press = on
	# Her whole upper body goes along with her hand: the shoulder comes forward for the far end of the cat.
	var up_ := Planet.up(player.global_position)
	var along := (_hand - player.global_position).dot(_start_facing.cross(up_)) * _side
	_turned = lerpf(_turned, clampf(0.20 - along * 1.35, -0.12, 0.55), 1.0 - exp(-7.0 * delta))
	player.facing = _start_facing.rotated(up_, _turned * _side)
	if round_ > _hearts:
		_hearts = round_
		_heart()
		_left -= 1
		if _left <= 0:
			_thank()
			return
	if t - delta < 0.34 and t >= 0.34:
		Sfx.paws("cat_pet", -9.0, randf_range(0.9, 1.1))


## It has had enough for now: it looks up at her and says so. If she presses the button once more
## before she gets up, they go on.
func _thank() -> void:
	_thanks = THANKS
	cat.watching = true
	cat.glad()
	Sfx.play("meow", -9.0, 1.25)


## A little heart goes up from its head.
func _heart() -> void:
	var up := Planet.up(cat.global_position)
	for k in 2:
		var heart := Clay.still(null, "cat_heart")
		player.get_parent().add_child(heart)
		var at: Vector3 = cat.back_spot(-0.05).origin + up * 0.05
		heart.global_transform = Transform3D(player.rig.camera.global_basis.orthonormalized(), at)
		heart.scale = Vector3.ONE * 0.001
		var away := (cat.global_basis.x.normalized() * (0.05 if k == 0 else -0.07) + up * (0.26 + 0.10 * k))
		var fly := heart.create_tween()
		fly.tween_interval(0.16 * k)
		fly.tween_property(heart, "scale", Vector3.ONE * (1.0 - 0.3 * k), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(heart, "global_position", at + away * 0.55, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		fly.tween_property(heart, "global_position", at + away, 0.6)
		fly.parallel().tween_property(heart, "scale", Vector3.ONE * 0.001, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		fly.tween_callback(heart.queue_free)


## It is over.
func stop() -> void:
	if _ends >= 0.0:
		return
	_ends = 1.6
	remove_from_group("interactable")
	if is_instance_valid(cat):
		cat.stroked = 0.0
		cat.pace = 0.0
		cat.spin = 0.0
		cat.leaping = 0.0
		cat.watching = false
	if player.girl._posture == _pose:
		player.girl.pose_as(Callable(), 0.4)
	player.rig.stop_showing(0.9)
	if done.is_valid():
		done.call()
	done = Callable()


func _stroke_now() -> float:
	return _s


func _exit_tree() -> void:
	if _ends < 0.0:
		stop()


## Kneeling, a little bent forward, one hand on the cat and the other on her knee.
func _posture(_t: float, girl: Node3D) -> Dictionary:
	var lean := lerpf(-0.10, -0.34, _on)
	var bow := 0.03 * sin(_stroke * TAU / STROKE)
	lean += bow
	var pose := [0.16, 0.16, 1.62, 1.62, null, null, null, null, null, null, 0.10, lean]
	var arm := arm_to(girl, _hand, _side, lean, KNEEL)
	var knee := Vector3(-0.100 * _side, 0.222, -0.222)
	var other := arm_to(girl, girl.global_transform * knee, -_side, lean, KNEEL)
	var hand := 1 if _side > 0.0 else 0
	pose[4 + hand] = arm[0]
	pose[6 + hand] = arm[1]
	pose[8 + hand] = arm[2]
	pose[5 - hand] = other[0]
	pose[7 - hand] = other[1]
	pose[9 - hand] = other[2]
	# She looks at it, and laughs when it pushes against her hand.
	var to: Vector3 = girl.global_transform.affine_inverse() * cat.back_spot(0.0).origin
	var turn := clampf(atan2(-to.x, -to.z), -0.6, 0.6)
	# Now and then her eyes close, too.
	var smile := 1.0 if _on > 0.9 and int(_stroke / STROKE) % 2 == 1 and _s > 0.45 and _press > 0.4 else 0.0
	return {"pose": pose, "up": KNEEL, "turn": Vector3.ZERO, "head": Vector3(-0.30 - 0.15 * _on, turn * 0.7, 0.08 * sin(_stroke * TAU / STROKE) * _on), "eyes": smile, "laugh": _on > 0.5 and _press > 0.5 or _thanks > 0.3}


## The three angles (forward, out to the side, elbow) that bring her palm to a place in the world.
## `side`: 1 is her right hand; `lean` and `up` are what the pose does with her body.
static func arm_to(girl: Node3D, where: Vector3, side: float, lean: float, up: float) -> Array:
	var at: Vector3 = girl.global_transform.affine_inverse() * where
	at = Basis(Vector3.RIGHT, -lean) * (at - Vector3(0.0, up, 0.0))
	# (area sankari: a boy's shoulders are broader than a girl's)
	var way: Vector3 = at - girl.parts["arm_r" if side > 0.0 else "arm_l"].position
	var far := clampf(way.length(), 0.08, UPPER + LOWER - 0.002)
	way = way.normalized() * far
	var bend := PI - acos(clampf((UPPER * UPPER + LOWER * LOWER - far * far) / (2.0 * UPPER * LOWER), -1.0, 1.0))
	var down := UPPER + LOWER * cos(bend)
	var out := asin(clampf(way.x * side / down, -0.95, 0.95))
	# In the plane of the swing: where the hand is without it, and where it should be.
	var hand := Vector2(-LOWER * sin(bend), -down * cos(out))
	var swing := Vector2(way.z, way.y).angle_to(hand)
	return [swing, out, bend]


## The camera looks from ahead of the cat and a little from the side: its face and hers.
func _camera() -> Transform3D:
	var up := Planet.up(player.global_position)
	var to := _start_facing
	var ahead := to.cross(up) * _side
	var middle: Vector3 = player.global_position + to * 0.18 + ahead * 0.03 + up * 0.40
	var from: Vector3 = middle + ahead * 0.98 + to * 0.60 + up * 0.27
	var look := PhysicsRayQueryParameters3D.create(middle + up * 0.2, from, 1)
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(look)
	if not hit.is_empty():
		from = middle + (hit["position"] - middle) * 0.85 + up * 0.15
	return Transform3D(Basis(), from).looking_at(middle, up)
