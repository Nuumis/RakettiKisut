extends Marker3D
## Keeps her standing in one place while a game needs her there (behind the line of mölkky, on
## the shore with a stone). She turns with the stick, the button is the game's, and she gets away with
## ✕ or by pulling the stick back for a moment.
##
##   stance.start(frame)       she stands there, looking along -Z of it
##   stance.stop()             lets her go; `gone` is sent when she goes of her own will
##   stance.pressed            □ was pressed (the line at the bottom of the screen is `line`)

signal pressed
signal gone

## Set before it is added.
var world
var line := ""
## How far to each side she may turn, in radians, and how quickly.
var widest := 0.42
var turning := 0.75
## Pulling back leaves the game only when this is true.
var may_leave := true
## False: ✕ belongs to the game too, as □ does.
var jump_leaves := true
## True: she walks away whichever way the stick is pushed (for a game that has no other use for it).
var any_way := false
## False: the stick turns nothing just now.
var may_turn := true

var on := false
## Seconds since she began.
var time := 0.0
## How far she has turned from straight ahead (+ is to the left).
var yaw := 0.0
var _frame := Transform3D.IDENTITY
var _pull := 0.0
var _fresh := 0.0


func _ready() -> void:
	add_to_group("interactable")
	process_physics_priority = -10
	top_level = true


func start(frame: Transform3D) -> void:
	_frame = frame
	yaw = 0.0
	_pull = 0.0
	_fresh = 0.25
	time = 0.0
	on = true
	global_transform = _frame
	world.player.board(self)


func stop() -> void:
	if not on:
		return
	on = false
	var player: CharacterBody3D = world.player
	player.girl.pose_as(Callable(), 0.2)
	player.girl.hold_thing(null)
	player.rig.stop_showing(0.7)
	if player.riding and player._seat == self:
		var out := global_position.normalized()
		player.leave(out, (global_position - global_basis.z).normalized())


## Moves her: the game itself carries her along (hopping from square to square).
func carry(frame: Transform3D) -> void:
	_frame = frame


func ahead() -> Vector3:
	return -global_basis.z


func reach_distance(_from: Vector3) -> float:
	return -1.0 if on else INF


func prompt() -> String:
	return line


func interact(_who: Node) -> void:
	if on and _fresh <= 0.0:
		pressed.emit()


func _physics_process(delta: float) -> void:
	if not on:
		return
	var player: CharacterBody3D = world.player
	if not player.riding or player._seat != self:
		# Something else has taken her away.
		on = false
		player.girl.pose_as(Callable(), 0.2)
		player.girl.hold_thing(null)
		player.rig.stop_showing(0.5)
		gone.emit()
		return
	_fresh -= delta
	time += delta
	global_position = _frame.origin
	if Game.input_blocked():
		return
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if may_turn:
		yaw = clampf(yaw - stick.x * absf(stick.x) * turning * delta, -widest, widest)
	global_basis = _frame.basis * Basis(Vector3.UP, yaw)
	_pull = _pull + delta if stick.y > 0.75 and absf(stick.x) < 0.4 or any_way and stick.length() > 0.6 else 0.0
	if may_leave and _fresh <= 0.0 and (_pull > (0.3 if any_way else 0.55) or jump_leaves and Input.is_action_just_pressed("jump")):
		stop()
		gone.emit()
	elif not jump_leaves and _fresh <= 0.0 and Input.is_action_just_pressed("jump"):
		pressed.emit()
