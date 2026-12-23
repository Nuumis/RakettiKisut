extends "res://scripts/critters/small_body.gd"
## What the otter and the beaver share: a long low body on four short legs, at home on land and in the water.
## They walk, bound along with an arched back when they hurry, sit up on their hind legs, curl up to sleep, and swim.
## The numbers below are filled by the species for every picture, then _hold() turns the bones.

## How long one round of all four legs carries it, and how far a leg swings and lifts.
var stride_long := 0.17
var leg_swing := 0.42
var arch := 0.30
## How high it carries the end of its tail (the beaver shows its paddle).
var tail_lift := 0.0
## How deep it lies when it swims.
var draft := 0.150
## Where its back is when it lies on it in the water.
var back_draft := 0.115

# --- how it holds itself just now
var up := 0.0          # the whole body higher
var pitch := 0.0
var roll := 0.0
var yaw := 0.0
var sit := 0.0         # 1: it sits up on its hind legs
var curl := 0.0        # 1: it lies curled up
var on_back := 0.0     # 1: it floats on its back
var bend := 0.0        # its back arched up (+) or down
var snake := Vector2.ZERO    # its spine to a side: the front, the rear
var head := Vector3.ZERO     # more turning of its head: up, left, tilted
var tail_up := 0.0
var tail_side := 0.0
var arms := [Vector3.ZERO, Vector3.ZERO]    # more turning of its fore legs: ahead, twist, out
var hands_free := 0.0                       # 1: the fore legs do not walk
var toy := 0.0
var toy_at := Vector3.ZERO  # where it holds it, from where the model has it

var _stride := 0.0
var _gone_round := 0.0


func _clear() -> void:
	up = 0.0
	pitch = 0.0
	roll = 0.0
	yaw = 0.0
	sit = 0.0
	curl = 0.0
	on_back = 0.0
	bend = 0.0
	snake = Vector2.ZERO
	head = Vector3.ZERO
	tail_up = 0.0
	tail_side = 0.0
	arms = [Vector3.ZERO, Vector3.ZERO]
	hands_free = 0.0
	toy = 0.0


func _pose(delta: float) -> void:
	_clear()
	if critter.mood == "sleep":
		if afloat:
			on_back = 1.0
		else:
			curl = 1.0
	elif critter.mood in ["sit", "lie"] and not afloat:
		curl = 0.35
	elif critter.mood == "alert" and not afloat:
		sit = 1.0
	_plan(delta)
	_hold(delta)


## To be written by the species: what it does now.
func _plan(_time_gone: float) -> void:
	pass


func _hold(delta: float) -> void:
	var wet := s("wet", 1.0 if afloat else 0.0, 1.4, 1.0)
	var going := s("going", clampf(speed / 0.12, 0.0, 1.0), 2.2, 1.0) * (1.0 - wet)
	var fast := s("fast", smoothstep(0.65, 1.0, speed), 1.6, 1.0)
	_stride = fposmod(_stride + delta * clampf(speed / (stride_long * (1.0 + 0.9 * fast)), 0.0, 4.2), 1.0)
	var turn_round := _stride * TAU
	sit = s("sit", sit * (1.0 - going), 1.7, 0.75)
	curl = s("curl", curl * (1.0 - going), 0.9, 1.0)
	on_back = s("back", on_back * wet, 0.9, 0.9)
	var lean := pitch + sit * 1.05 - 0.20 * curl
	var bound := sin(turn_round) * fast * going
	var spine := bend + arch * bound + 0.05 * sin(turn_round * 2.0) * going * (1.0 - fast)
	var wag := sin(time * (2.0 + 3.0 * clampf(speed, 0.0, 1.0))) * wet * (0.10 + 0.16 * clampf(speed * 2.0, 0.0, 1.0)) * (1.0 - on_back * 0.6)
	# Its hips stay where they are when it sits up, and its whole body turns round its middle when it rolls over.
	var hip: Vector3 = _rest["hip"]
	var middle: Vector3 = _rest["body"]
	var bob := 0.006 * sin(turn_round * 2.0) * going + 0.045 * maxf(0.0, bound) + 0.008 * sin(time * 1.9) * wet
	var turned := Basis.from_euler(Vector3(lean, yaw, 0.0)) * Basis(Vector3.BACK, roll + PI * on_back)
	var low := hip + Vector3(0.0, -0.035 * sit - (hip.y - 0.085) * curl, 0.02 * sit)
	var at := low - Basis.from_euler(Vector3(lean, yaw, 0.0)) * (hip - middle)
	at.y += up + bob - wet * lerpf(draft, middle.y - back_draft * 0.12, on_back)
	bones.set_bone_pose_position(_joint["body"], at)
	bones.set_bone_pose_rotation(_joint["body"], turned.get_rotation_quaternion())
	var breath := 1.0 + 0.012 * sin(time * 2.2)
	grow("chest", Vector3(breath, breath, 1.0))
	turn("hip", spine, snake.y - 0.75 * curl - wag * 0.8, 0.0)
	turn("chest", -spine * 0.8 + 0.18 * sit * 0.5, snake.x + 0.85 * curl + wag * 0.5, 0.0)
	# Its head stays level whatever its body does.
	var level := -(lean - spine * 0.8) * (1.0 - on_back * 1.0) + 0.20 * wet * (1.0 - on_back) - 0.85 * on_back - 0.55 * (1.0 - cos(roll)) * (1.0 - wet)
	turn("neck", level * 0.5 - 0.25 * curl, gaze.x * 0.45 + 0.75 * curl, 0.0)
	turn("head", level * 0.5 + gaze.y * 0.7 + head.x - 0.10 * curl, gaze.x * 0.55 + head.y + 0.35 * curl, head.z)
	var sway := sin(time * 1.7) * 0.10 + sin(turn_round - 0.8) * 0.16 * going + tail_side
	sway += (0.42 + 0.20 * sin(time * 0.8)) * on_back  # (on its back its tail drifts to one side, like a rudder left alone)
	# (A bone that points backward goes up when it is turned the other way.)
	var tail_level := -(lean + spine + 0.55) * sit - tail_up
	turn("tail1", tail_level - 0.10 * wet * (1.0 - on_back) - 0.30 * bound - 0.2 * on_back, sway * 0.6 - 0.7 * curl - wag * 1.2, 0.0)
	turn("tail2", -tail_lift * (1.0 - wet) * (1.0 - curl) + 0.18 * sit - 0.30 * curl - tail_up * 0.5 + 0.22 * on_back - 0.2 * bound, sway * 0.8 - 0.8 * curl - wag * 1.6, 0.0)
	if _joint.has("tail3"):
		turn("tail3", -tail_up * 0.3 + (0.40 + 0.12 * sin(time * 1.1)) * on_back, sway - 0.8 * curl - wag * 1.8, 0.0)
	for n: String in ["l", "r"]:
		var i := 0 if n == "l" else 1
		var side := -1.0 if n == "l" else 1.0
		# On land: one after the other when it walks, front and back in pairs when it bounds. In the water they paddle.
		var fore := stride(_stride + lerpf(0.0 if n == "l" else 0.5, 0.42 + 0.06 * i, fast))
		var rear := stride(_stride + lerpf(0.75 if n == "l" else 0.25, 0.92 + 0.06 * i, fast))
		var paddle := sin(time * 6.0 + PI * i) * wet * (1.0 - on_back) * clampf(0.35 + speed * 2.0, 0.0, 1.0)
		var walk := going * (1.0 - hands_free) * (1.0 - sit)
		var much := leg_swing * (1.0 + 0.5 * fast)
		var arm: Vector3 = arms[i]
		var ax := fore.x * much * walk + arm.x + 0.55 * paddle - 0.35 * wet * (1.0 - on_back) + 1.25 * curl + 0.55 * on_back
		turn("arm_" + n, ax, arm.y, side * (arm.z + 0.16 * wet + 0.25 * curl))
		shift("arm_" + n, Vector3(0.0, fore.y * 0.022 * walk + 0.045 * curl, 0.0))
		turn("hand_" + n, -ax * 0.75 - fore.y * 0.7 * walk - 0.8 * maxf(sit, on_back))
		var lx := rear.x * much * going * (1.0 - sit) - 0.55 * paddle - 0.9 * wet * (1.0 - on_back) - lean * 0.92 * sit - spine * 0.5 + 1.1 * curl - 0.5 * on_back
		turn("leg_" + n, lx, 0.0, side * (0.12 * wet + 0.18 * on_back + 0.12 * sit))
		shift("leg_" + n, Vector3(0.0, rear.y * 0.024 * going + 0.03 * curl + 0.02 * sit, 0.0))
		turn("foot_" + n, -lx - lean * sit * 0.08 + 0.5 * on_back + 0.12 * sin(time * 2.4 + i) * on_back - rear.y * 0.7 * going - 0.9 * wet * (1.0 - on_back))
	shift("toy", toy_at)
	grow("toy", Vector3.ONE * maxf(s("toy", toy, 4.0, 0.7), 0.001))
	if critter.mood == "sleep":
		shut = 1.0
