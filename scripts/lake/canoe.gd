extends "res://scripts/lake/row_boat.gd"
## The canoe of the camp, on the water beside the jetty of the sauna. She sits facing the way she goes and paddles left and right by
## turns with a paddle that has a blade at both ends. All else is as in the rowing boat. Nobody lives in it: when she has left it
## somewhere, it drifts home.

const HALF := 0.86  # of the paddle

var _paddle: Node3D
var _right := true
var _around := 0.0   # where the paddle is in its round: 0 to half a round on her right side, from there on her left


func _build() -> void:
	_hull = Node3D.new()
	add_child(_hull)
	_hull.add_child(Props.make("lake_canoe", {}, {"rests": false, "solid": false}))
	var where: Dictionary = Clay.mesh("prop_lake_canoe").get_meta("marks")
	_seat = Node3D.new()
	_seat.position = Vector3(0.0, where["seat1"][1], where["seat1"][2])
	_hull.add_child(_seat)
	_paddle = Props.make("lake_paddle")
	add_child(_paddle)
	_lay_paddle()
	process_priority = 2  # (after her arms have moved)
	var solid := StaticBody3D.new()
	solid.collision_layer = 4
	solid.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.66, 0.40, 2.5)
	shape.position = Vector3(0.0, 0.12, 0.0)
	solid.add_child(shape)
	add_child(solid)


## In the canoe, over the thwarts.
func _lay_paddle() -> void:
	if _paddle.get_parent() != _hull:
		_paddle.reparent(_hull)
	_paddle.transform = Transform3D(Basis(Vector3.UP, 0.10).rotated(Vector3.RIGHT, 0.02), Vector3(0.10, 0.335, -0.10))


func prompt() -> String:
	return "[E]  Nouse maihin" if is_ridden() else "[E]  Melomaan"


func interact(who: Node) -> void:
	super(who)
	_around = 0.0
	_right = true


func _let_go() -> CharacterBody3D:
	_lay_paddle()
	return super()


func _row(wish: Vector3, delta: float) -> void:
	if not is_ridden():
		# Nobody paddles: the lake carries it.
		_beat = 1.0
		if wish != Vector3.ZERO:
			var angle := heading.signed_angle_to(wish.normalized(), dir)
			heading = heading.rotated(dir, clampf(angle, -0.5, 0.5) * delta).normalized()
		speed = move_toward(speed, 0.75 * wish.length(), delta * 0.5)
		_glide(delta)
		return
	var was := _beat
	super(wish, delta)
	if _beat < was:
		_right = not _right
		_rolling += 0.22 * (1.0 if _right else -1.0)


func _blade(_k: int) -> Vector3:
	return _on_water((global_transform * Vector3(0.62 if _right else -0.62, 0.0, _seat.position.z - 0.45 + 0.5 * (_beat - 0.2))).normalized())


func _move_oars(delta: float) -> void:
	var goal := (0.0 if _right else PI) + PI * smoothstep(0.0, 1.0, clampf(_beat, 0.0, 1.0))
	if world.fishing.is_active():
		goal = _around
	_around += wrapf(goal - _around, -PI, PI) * (1.0 - exp(-22.0 * delta))


## The paddle goes where her two hands are.
func _process(_delta: float) -> void:
	if not is_ridden():
		return
	var fishing: bool = world.fishing.is_active()
	if fishing != (_paddle.get_parent() == _hull):
		if fishing:
			_lay_paddle()
		else:
			_paddle.reparent(self)
	if fishing:
		return
	var girl: Node3D = _who.girl
	var left: Vector3 = to_local(girl._own_l.global_position)
	var right: Vector3 = to_local(girl._own_r.global_position)
	var along := (right - left).normalized()
	# The blade that pulls is in the water, the other one high.
	along = (along + Vector3.DOWN * 0.58 * sin(_around)).normalized()
	_paddle.transform = Transform3D(Basis.looking_at(along, Vector3.FORWARD), (left + right) * 0.5)


## How she sits and paddles: girl.pose_as().
func _rowing(_t: float, _girl: Node3D) -> Dictionary:
	if is_ridden() and world.fishing.is_active():
		return {}
	var ahead := cos(_around)
	var low := sin(_around)
	return {"pose": [1.36, 1.36, 0.50, 0.50, 1.22 - 0.34 * ahead + 0.24 * low, 1.22 + 0.34 * ahead - 0.24 * low, 0.20, 0.20, 0.62 + 0.34 * ahead, 0.62 - 0.34 * ahead, 0.12, -0.08 - 0.05 * absf(low)],
			"head": Vector3(0.02, 0.10 * ahead, 0.05 * low), "tail": 0.4}
