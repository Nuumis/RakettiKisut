extends Node3D
## The telescope on the balcony of the bell tower. She looks through it from the top of the tower: the picture turns by itself
## slowly from place to place, and wherever she turns the camera, there it looks. It ends when she presses the button again or walks away.
##
## bell_tower.gd puts it at the railing. Its front (-Z) is where it points when nobody looks.

const Props := preload("res://scripts/props.gd")
const LENS := preload("res://shaders/village_lens.gdshader")

## How many degrees narrower the view is than usual, and how steeply it looks down at first.
const NARROW := 26.0
const DOWN := -0.27
## From so high up the edge of this little planet lies far below: the tube points so much lower than the camera would.
const LOWER := 0.33
## Where the eye is: over the hat of the tower, metres above this thing's feet, and so far ahead of the tower's middle.
const EYE := 7.6
const AHEAD := 1.5
## Radians a second when it turns by itself, and seconds after her last touch before it does.
const DRIFT := 0.075
const WAITS := 2.5

var world

var looking := false
var _stand: Node3D
var _lens: ColorRect
var _paint: ShaderMaterial
var _open := 0.0
var _still := 0.0
var _way := Vector3.ZERO
var _wake := Vector3.ZERO


func _ready() -> void:
	add_to_group("interactable")
	process_priority = 40  # (after the camera's rig)
	set_process(false)
	_stand = Props.make("telescope")
	add_child(_stand)


func reach_distance(from: Vector3) -> float:
	if looking:
		return -1.0
	var at := global_transform.affine_inverse() * from
	return Vector2(at.x, at.z).length() * 0.9 if absf(at.y) < 0.6 and Vector2(at.x, at.z).length() < 1.15 else INF


func prompt() -> String:
	return "[E]  Laske kaukoputki" if looking else "[E]  Katso kaukoputkeen"


func interact(who: Node) -> void:
	if looking:
		stop()
		return
	looking = true
	_still = WAITS
	_open = 0.0
	_wake = who.global_position
	Sfx.play("blip", -14.0, 1.15)
	var rig: Node3D = who.rig
	var up := global_position.normalized()
	_way = -global_basis.z
	who.face_toward((global_position + _way * 8.0).normalized())
	_set_rig(rig, up)
	rig.pitch = DOWN
	rig.narrow = NARROW
	rig.show_from(_view, 0.9)
	if _lens == null:
		var layer := CanvasLayer.new()
		layer.layer = 4  # (under the words and buttons of the screen)
		add_child(layer)
		_lens = ColorRect.new()
		_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lens.set_anchors_preset(Control.PRESET_FULL_RECT)
		_paint = ShaderMaterial.new()
		_paint.shader = LENS
		_lens.material = _paint
		layer.add_child(_lens)
	_lens.visible = true
	set_process(true)


## The camera's rig looks where the telescope does: then what she turns is the telescope.
func _set_rig(rig: Node3D, up: Vector3) -> void:
	var flat := (_way - up * _way.dot(up)).normalized()
	rig.global_basis = Basis.looking_at(flat, up)


func _view() -> Transform3D:
	var rig: Node3D = world.player.rig
	var up := global_position.normalized()
	var flat: Vector3 = -rig.global_basis.z
	flat = (flat - up * flat.dot(up)).normalized()
	var side := flat.cross(up).normalized()
	var eye: Vector3 = (get_parent() as Node3D).global_transform * (position * Vector3(0.0, 1.0, 0.0)) + up * EYE + flat * AHEAD
	return Transform3D(Basis.looking_at(flat.rotated(side, clampf(rig.pitch, -0.95, 0.35) - LOWER), up), eye)


func _process(delta: float) -> void:
	var player: Node3D = world.player
	_open = move_toward(_open, 1.0 if looking else 0.0, delta * (1.3 if looking else 2.4))
	_paint.set_shader_parameter(&"open", smoothstep(0.0, 1.0, _open))
	var size := get_viewport().get_visible_rect().size
	_paint.set_shader_parameter(&"wide", size.x / maxf(size.y, 1.0))
	if not looking:
		if _open <= 0.0:
			_lens.visible = false
			set_process(false)
		return
	if player.riding or not is_visible_in_tree() or player.global_position.distance_to(_wake) > 0.45:
		stop()
		return
	var rig: Node3D = player.rig
	var up := global_position.normalized()
	var ahead: Vector3 = -rig.global_basis.z
	if ahead.angle_to(_way) > 0.004:
		_still = 0.0
	_still += delta
	if _still > WAITS:
		rig.global_basis = rig.global_basis.rotated(up, DRIFT * delta * smoothstep(WAITS, WAITS + 1.5, _still))
	_way = -rig.global_basis.z
	# The tube turns with it.
	var flat := (_way - up * _way.dot(up)).normalized()
	_stand.global_basis = _stand.global_basis.orthonormalized().slerp(Basis.looking_at(flat, up), 1.0 - exp(-6.0 * delta))


func stop() -> void:
	if not looking:
		return
	looking = false
	Sfx.play("blip", -16.0, 0.95)
	world.player.rig.narrow = 0.0
	world.player.rig.pitch = deg_to_rad(-14.0)
	world.player.rig.stop_showing(0.8)


func _exit_tree() -> void:
	if looking:
		stop()
