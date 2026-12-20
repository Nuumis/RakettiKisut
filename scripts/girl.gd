extends Node3D
## The girl with cat ears, built from simple shapes and animated in code.
## She faces -Z and her feet are at this node's position.
##
## Her hair, her skirt and the bow on her back hang loose: they trail behind
## when she runs and fly up when she falls (see Sway). Her tricks are played
## with trick(), see TRICKS.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Outfit := preload("res://scripts/outfit.gd")
const Decor := preload("res://scripts/decor.gd")
const Guns := preload("res://scripts/guns.gd")

const CHEER_TIME := 0.8
## Her middle, which she turns round when she somersaults: metres above her feet.
const MIDDLE := 0.5
## How far forward she tips while she glides: nearly lying down.
const GLIDE_TILT := deg_to_rad(-66.0)
## Every trick and how long it takes, in seconds.
const TRICKS := {"flip": 0.46, "twist": 0.62, "kick": 0.44, "dash": 0.32, "roll": 0.42, "climb": 0.3}
## Things she holds in her right hand, with the left one under them.
const AIMED := Guns.ALL
## How far she turns her left shoulder forward then, and where her right hand is:
## while she only carries it, and when she has raised it to her eye.
const TWIST := 0.5
const CARRIED := Vector3(0.12, 0.425, -0.13)
const RAISED := Vector3(0.07, 0.525, -0.185)

const IRIS := Color("a5633a")
const LIPS := [Color("b03a45"), Color("8a2636")]
const HAIR_SHINE := [Color("8a5f49"), Color("6a4434")]

# A pose is a list of angles in radians. Legs and arms swing forward with +,
# knees and elbows bend the way they do, arms and thighs go out to the side.
enum {THIGH_L, THIGH_R, KNEE_L, KNEE_R, ARM_L, ARM_R, OUT_L, OUT_R, ELBOW_L, ELBOW_R, SPREAD, LEAN}

## Set every frame by player.gd.
var speed := 0.0
var on_floor := true
## How fast she turns (radians per second), sliding to a stop, sliding down a wall.
var turning := 0.0
var skidding := false
var on_wall := false

## Her body parts by name, for outfit.gd to hang clothes on. Joints: body,
## head, arm_l, arm_r and fore_l, fore_r (below the elbow), leg_l, leg_r and
## shin_l, shin_r (below the knee). Lists of shapes: dress, trim, shoes, puffs
## (her short sleeves), fringe (hair on her forehead) and tuft (hair on top).
## bow is the bow on the back of her dress.
var parts := {}
## Everything outfit.gd has put on her, so that it can be taken off again.
var outfit_pieces: Array = []
## Loose ends of the clothes she wears, which sway as her hair does (outfit.gd).
var outfit_sways: Array = []

## How many tricks she has done: the other player's copy of the game watches this.
var tricks := 0
var trick_name := ""

var _tumble: Node3D
var _body: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _shin_l: Node3D
var _shin_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _fore_l: Node3D
var _fore_r: Node3D
var _head: Node3D
var _ear_l: Node3D
var _ear_r: Node3D
var _eyes: Array[Node3D] = []
var _smile: Node3D
var _laugh: Node3D
var _skirt: Node3D
var _sways: Array[Sway] = []
var _glow := 0.0
var _glow_tint := Color.WHITE
var _rod_back: Node3D
var _rod_hand: Node3D
var _rod_kind := "none"
## The rod she has in a picture of another game than this one (portrait.gd).
var only_rod = null
var _held: Node3D    # what is in her hand hangs from this: one of the next two
var _held_l: Node3D
var _held_r: Node3D
var _held_id := ""
## The gun in her hand (guns.gd), or null.
var gun: Node3D
## How far she has raised it to her eye (0 to 1), and how far up it points then.
var raised := 0.0
var aim_pitch := 0.0
## True while the hook is out, and how far its reel has turned (hook.gd).
var hook_away := false
var reel := 0.0
var _raise := 0.0
var _shots := 0
var _since_shot := 9.0
var _dressed = null  # the clothes set_outfit() made last
var _rod_tip: Node3D

var _time := 0.0
var _stride := 0.0
var _swing := 0.0
var _air := 0.0
var _squash := 0.0
var _squash_speed := 0.0
var _has_rod := false
var _holding := false
var _hold := 0.0
var _aim := 0.0
var _cast_kick := 0.0
var _cheer := 0.0
var _sitting := false
var _sit := 0.0
var _swimming := false
var _swim := 0.0
## True while she rides a dirt bike (dirt_bike.gd): hands on the handlebars.
var on_bike := false
var _ride := 0.0
var _skid := 0.0
var _cling := 0.0
var _bank := 0.0
var _turned_away := 0.0  # how far her body is turned from where she is going
## True while she glides with the butterfly wings: head first, lying on the air.
var gliding := false
var _glide := 0.0
## True while she flies after the grappling hook, and how steeply she goes up (radians).
var roped := false
var rope_slope := 0.0
var _rope := 0.0
var _trick_time := -1.0
var _next_twitch := 2.0
var _next_blink := 1.5
var _blink := 0.0
var _flare := 0.0
## How she has been moving lately, seen from herself: x right, y up, z back, in metres per second.
var _moved := Vector3.ZERO
var _was_at := Vector3.ZERO
var _seen_before := false


func _ready() -> void:
	_tumble = Build.pivot(self, Vector3(0.0, MIDDLE, 0.0))
	_body = Build.pivot(_tumble, Vector3(0.0, -MIDDLE, 0.0))
	parts = {"body": _body, "dress": [], "trim": [], "shoes": [], "puffs": [], "fringe": [], "tuft": []}
	for side: float in [-1.0, 1.0]:
		_build_leg(side)
	_build_dress()
	for side: float in [-1.0, 1.0]:
		_build_arm(side)
	_build_head()

	# The fishing rod exists twice: slung on her back, and in her hand while fishing.
	_rod_back = Build.pivot(_body, Vector3(0.03, 0.5, 0.135), Vector3(0.0, 0.0, 28.0))
	_held_l = Build.pivot(_fore_l, Vector3(0.0, -0.155, -0.02))
	_held_r = Build.pivot(_fore_r, Vector3(0.0, -0.128, -0.006))
	_held = _held_l
	_rod_hand = Build.pivot(_fore_r, Vector3(0.0, -0.135, 0.0), Vector3(-125.0, 0.0, 0.0))
	_rod_tip = Build.pivot(_rod_hand, Vector3(0.0, 1.075, 0.0))
	_dress_rods()
	_update_rods()


# ------------------------------------------------------------ her body

func _build_leg(side: float) -> void:
	var skin := Mat.pair(Pal.SKIN)
	var sock := Mat.pair(Pal.WHITE)
	var hip := Build.pivot(_body, Vector3(0.075 * side, 0.31, 0.0))
	Build.rope(hip, [Vector3(0.0, 0.03, 0.0), Vector3(0.0, -0.06, -0.003), Vector3(0.0, -0.13, 0.0)], [0.048, 0.044, 0.037], skin, 10)
	var knee := Build.pivot(hip, Vector3(0.0, -0.13, 0.0))
	Build.rope(knee, [Vector3.ZERO, Vector3(0.0, -0.05, 0.005), Vector3(0.0, -0.11, 0.0)], [0.037, 0.036, 0.031], skin, 10)
	# A white sock with a red stripe.
	Build.lathe(knee, [Vector3(0.037, -0.042, 0.0), Vector3(0.043, -0.048, 0.0), Vector3(0.043, -0.062, 0.0), Vector3(0.039, -0.07, 0.0), Vector3(0.036, -0.12, 0.0)],
			sock, Vector3.ZERO, Vector3.ZERO, 12)
	Build.lathe(knee, [Vector3(0.0395, -0.074, 0.0), Vector3(0.0405, -0.077, 0.0), Vector3(0.0395, -0.087, 0.0), Vector3(0.038, -0.09, 0.0)],
			Mat.pair(Pal.RED), Vector3.ZERO, Vector3.ZERO, 12)
	# The shoe: round toe, pale sole, and a strap with a button.
	var foot := Build.pivot(knee, Vector3(0.0, -0.13, 0.0), Vector3(0.0, -7.0 * side, 0.0))
	var shoe := Mat.pair(Pal.DARK)
	var upper := Build.sphere(foot, 1.0, shoe, Vector3(0.0, -0.013, -0.02), Vector3(0.05, 0.036, 0.074), 14)
	var strap := Build.rope(foot, [Vector3(-0.043, -0.008, 0.012), Vector3(-0.032, 0.022, 0.004), Vector3(0.0, 0.035, 0.0), Vector3(0.032, 0.022, 0.004), Vector3(0.043, -0.008, 0.012)],
			[0.008, 0.008, 0.008, 0.008, 0.008], shoe, 6, 2)
	for shape: Node in [upper, strap]:
		shape.set_meta("keep", true)
		(parts["shoes"] as Array).append(shape)
	Build.sphere(foot, 1.0, Mat.pair(Pal.CREAM), Vector3(0.0, -0.038, -0.02), Vector3(0.053, 0.012, 0.078), 14)
	Build.sphere(foot, 0.009, Mat.pair(Pal.YELLOW), Vector3(0.036 * side, 0.014, 0.0), Vector3.ONE, 7)
	Build.bake(hip)
	if side < 0.0:
		_leg_l = hip
		_shin_l = knee
	else:
		_leg_r = hip
		_shin_r = knee
	parts["leg_l" if side < 0.0 else "leg_r"] = hip
	parts["shin_l" if side < 0.0 else "shin_r"] = knee


func _build_arm(side: float) -> void:
	var skin := Mat.pair(Pal.SKIN)
	var shoulder := Build.pivot(_body, Vector3(0.12 * side, 0.575, 0.0))
	Build.rope(shoulder, [Vector3(0.0, 0.01, 0.0), Vector3(0.0, -0.05, 0.0), Vector3(0.0, -0.115, 0.0)], [0.034, 0.033, 0.028], skin, 10)
	# A little puffed sleeve with a pale cuff.
	var puff := Build.sphere(shoulder, 1.0, Mat.pair(Pal.RED), Vector3(0.0, -0.014, 0.0), Vector3(0.056, 0.05, 0.056), 12)
	var cuff := Build.lathe(shoulder, [Vector3(0.036, -0.046, 0.0), Vector3(0.043, -0.052, 0.0), Vector3(0.041, -0.064, 0.0), Vector3(0.034, -0.066, 0.0)],
			Mat.pair(Pal.CREAM), Vector3.ZERO, Vector3.ZERO, 12)
	for shape: Node in [puff, cuff]:
		shape.set_meta("keep", true)
		(parts["puffs"] as Array).append(shape)
	(parts["dress"] as Array).append(puff)
	(parts["trim"] as Array).append(cuff)
	var elbow := Build.pivot(shoulder, Vector3(0.0, -0.115, 0.0))
	Build.rope(elbow, [Vector3.ZERO, Vector3(0.0, -0.05, 0.0), Vector3(0.0, -0.1, 0.0)], [0.028, 0.027, 0.024], skin, 10)
	# Her hand, with a thumb.
	Build.sphere(elbow, 1.0, skin, Vector3(0.0, -0.126, 0.0), Vector3(0.031, 0.038, 0.036), 12)
	Build.rope(elbow, [Vector3(0.0, -0.11, -0.024), Vector3(-0.006 * side, -0.128, -0.044), Vector3(-0.008 * side, -0.142, -0.048)], [0.013, 0.013, 0.011], skin, 7, 2)
	Build.bake(shoulder)
	if side < 0.0:
		_arm_l = shoulder
		_fore_l = elbow
	else:
		_arm_r = shoulder
		_fore_r = elbow
	parts["arm_l" if side < 0.0 else "arm_r"] = shoulder
	parts["fore_l" if side < 0.0 else "fore_r"] = elbow


## Her dress: a fitted top with a round collar and two buttons, a belt, a skirt
## with soft folds over a white petticoat, and a big bow at the back.
func _build_dress() -> void:
	var dress := Mat.pair(Pal.RED)
	var trim := Mat.pair(Pal.CREAM)
	var body: Array = parts["dress"]
	var pale: Array = parts["trim"]
	Build.cylinder(_body, 0.044, 0.05, 0.1, Mat.pair(Pal.SKIN), Vector3(0.0, 0.64, 0.0), Vector3.ZERO, 12)
	body.append(Build.lathe(_body, [Vector3(0.05, 0.63, 0.0), Vector3(0.086, 0.612, 0.0), Vector3(0.1, 0.578, 0.0), Vector3(0.1, 0.535, 0.0),
			Vector3(0.096, 0.49, 0.0), Vector3(0.1, 0.455, 0.0)], dress, Vector3.ZERO, Vector3.ZERO, 20))
	# The collar: a round lobe on each side, and a ring round her neck.
	pale.append(Build.torus(_body, 0.046, 0.092, trim, Vector3(0.0, 0.616, 0.006), Vector3(5.0, 0.0, 0.0), Vector3(1.0, 0.6, 1.0)))
	for side: float in [-1.0, 1.0]:
		pale.append(Build.add(_body, Build.sphere_mesh(1.0, 12), trim, Vector3(0.04 * side, 0.598, -0.074), Vector3(-38.0, -20.0 * side, 0.0), Vector3(0.046, 0.013, 0.037)))
	for height: float in [0.556, 0.516]:
		pale.append(Build.sphere(_body, 0.0115, trim, Vector3(0.0, height, -0.1), Vector3(1.0, 1.0, 0.6), 8))
	# The belt.
	pale.append(Build.lathe(_body, [Vector3(0.098, 0.49, 0.0), Vector3(0.106, 0.484, 0.0), Vector3(0.108, 0.464, 0.0), Vector3(0.1, 0.454, 0.0)],
			trim, Vector3.ZERO, Vector3.ZERO, 20))
	# The skirt swings on its own.
	_skirt = Build.pivot(_body, Vector3(0.0, 0.47, 0.0))
	body.append(Build.lathe(_skirt, [Vector3(0.09, 0.01, 0.0), Vector3(0.107, -0.008, 0.001), Vector3(0.142, -0.05, 0.004), Vector3(0.177, -0.11, 0.009),
			Vector3(0.203, -0.165, 0.013), Vector3(0.212, -0.188, 0.015), Vector3(0.2, -0.186, 0.014), Vector3(0.1, -0.06, 0.0)],
			dress, Vector3.ZERO, Vector3.ZERO, 50, 10))
	pale.append(Build.lathe(_skirt, [Vector3(0.2055, -0.166, 0.0133), Vector3(0.2185, -0.19, 0.0155), Vector3(0.2175, -0.199, 0.0155), Vector3(0.2, -0.192, 0.013)],
			trim, Vector3.ZERO, Vector3.ZERO, 50, 10))
	Build.lathe(_skirt, [Vector3(0.16, -0.12, 0.0), Vector3(0.196, -0.185, 0.006), Vector3(0.206, -0.216, 0.013), Vector3(0.196, -0.215, 0.012), Vector3(0.14, -0.12, 0.0)],
			Mat.pair(Pal.WHITE), Vector3.ZERO, Vector3.ZERO, 56, 14)
	# The bow at the back.
	var bow := Build.pivot(_body, Vector3(0.0, 0.478, 0.108))
	for side: float in [-1.0, 1.0]:
		pale.append(Build.rope(bow, [Vector3(0.004 * side, 0.0, 0.0), Vector3(0.045 * side, 0.03, 0.012), Vector3(0.088 * side, 0.02, 0.01),
				Vector3(0.082 * side, -0.02, 0.01), Vector3(0.04 * side, -0.014, 0.012), Vector3(0.004 * side, 0.0, 0.0)],
				[0.012, 0.02, 0.022, 0.02, 0.016, 0.01], trim, 8, 3, 0.7))
		var end := Build.pivot(bow, Vector3(0.01 * side, -0.006, 0.006))
		pale.append(Build.rope(end, [Vector3.ZERO, Vector3(0.018 * side, -0.05, 0.026), Vector3(0.036 * side, -0.115, 0.05)], [0.009, 0.019, 0.024], trim, 8, 3, 0.35))
		_sways.append(Sway.new(end, side, 0.7))
	pale.append(Build.sphere(bow, 0.02, trim, Vector3(0.0, 0.0, 0.01), Vector3(1.0, 1.1, 0.9), 10))
	parts["bow"] = bow


func _build_head() -> void:
	var skin := Mat.pair(Pal.SKIN)
	var hair := Mat.pair(Pal.DARK)
	var pink := Mat.pair(Pal.PINK)
	var dark := Mat.glow(Pal.COFFEE)
	var shine := Mat.glow(Pal.WHITE[0])
	_head = Build.pivot(_body, Vector3(0.0, 0.8, 0.0))
	parts["head"] = _head
	# The face, with round cheeks and a small nose.
	Build.sphere(_head, 0.2, skin, Vector3.ZERO, Vector3(1.0, 0.97, 0.98), 24)
	for side: float in [-1.0, 1.0]:
		Build.sphere(_head, 0.1, skin, Vector3(0.085 * side, -0.06, -0.083), Vector3.ONE, 14)
		Build.sphere(_head, 0.034, pink, Vector3(0.122 * side, -0.056, -0.156), Vector3(1.0, 0.6, 0.35), 12)
	Build.sphere(_head, 0.012, pink, Vector3(0.0, -0.028, -0.197), Vector3(1.1, 0.8, 0.7), 8)

	# Big eyes with long lashes, which blink.
	for side: float in [-1.0, 1.0]:
		var eye := Build.pivot(_head, Vector3(0.075 * side, 0.0, -0.181), Vector3(0.0, -19.0 * side, 0.0))
		Build.sphere(eye, 1.0, dark, Vector3.ZERO, Vector3(0.034, 0.047, 0.012), 16)
		Build.sphere(eye, 1.0, Mat.glow(IRIS), Vector3(0.0, -0.014, -0.006), Vector3(0.024, 0.026, 0.0085), 14)
		Build.sphere(eye, 1.0, dark, Vector3(0.0, -0.004, -0.0095), Vector3(0.014, 0.019, 0.0065), 12)
		Build.sphere(eye, 0.0125, shine, Vector3(0.011, 0.019, -0.011), Vector3(1.0, 1.1, 0.6), 10)
		Build.sphere(eye, 0.0065, shine, Vector3(-0.012, -0.02, -0.0135), Vector3(1.0, 1.0, 0.6), 8)
		Build.rope(eye, [Vector3(-0.034 * side, 0.028, 0.002), Vector3(-0.012 * side, 0.047, -0.004), Vector3(0.018 * side, 0.044, -0.004),
				Vector3(0.038 * side, 0.026, 0.003), Vector3(0.052 * side, 0.034, 0.012)], [0.003, 0.0065, 0.0075, 0.007, 0.0], dark, 6, 3)
		Build.bake(eye)
		_eyes.append(eye)
		# The eyebrow.
		Build.rope(_head, [Vector3(0.046 * side, 0.07, -0.188), Vector3(0.08 * side, 0.08, -0.179), Vector3(0.112 * side, 0.07, -0.162)], [0.003, 0.0055, 0.002], hair, 6, 3)
	# A small smile, and a wide laugh for when she has fun.
	_smile = Build.pivot(_head)
	Build.rope(_smile, [Vector3(-0.032, -0.067, -0.187), Vector3(-0.016, -0.079, -0.192), Vector3(0.016, -0.079, -0.192), Vector3(0.032, -0.067, -0.187)],
			[0.0035, 0.0048, 0.0048, 0.0035], Mat.pair(LIPS), 6, 3)
	_laugh = Build.pivot(_head, Vector3(0.0, -0.078, -0.184), Vector3(-14.0, 0.0, 0.0))
	Build.sphere(_laugh, 1.0, Mat.glow(LIPS[1]), Vector3.ZERO, Vector3(0.031, 0.024, 0.012), 14)
	Build.sphere(_laugh, 1.0, Mat.glow(Color("ee8f8f")), Vector3(0.0, -0.011, -0.006), Vector3(0.018, 0.011, 0.0085), 10)
	_laugh.visible = false

	_build_hair(hair)
	_ear_l = _ear(-1.0, hair, pink)
	_ear_r = _ear(1.0, hair, pink)
	Build.bake(_head)


## Her hair: smooth on top, parted locks over her forehead, a lock in front of
## each ear, and two bunches tied with red bobbles.
func _build_hair(hair: Material) -> void:
	Build.sphere(_head, 0.212, hair, Vector3(0.0, 0.025, 0.035), Vector3.ONE, 24)
	Build.sphere(_head, 1.0, hair, Vector3(0.0, -0.09, 0.07), Vector3(0.172, 0.11, 0.12), 16)
	var fringe: Array = parts["fringe"]
	for k in 6:
		var u := lerpf(-1.0, 1.0, k / 5.0)
		var over := u * u
		fringe.append(Build.rope(_head, [Vector3(0.03 + 0.03 * u, 0.222, -0.01), Vector3(0.02 + 0.1 * u, 0.2 - 0.03 * over, -0.11 + 0.045 * over),
				Vector3(0.125 * u, 0.135 - 0.03 * over, -0.178 + 0.062 * over), Vector3(0.015 * (1.0 if u > 0.0 else -1.0) + 0.13 * u, 0.062 - 0.05 * over, -0.201 + 0.066 * over)],
				[0.02, 0.04, 0.037, 0.0], hair, 8, 3))
	# Light gleams along the top of her hair.
	var gleam := []
	for k in 9:
		var a := lerpf(-1.15, 1.15, k / 8.0)
		var high := 0.86 + 0.05 * cos(k * 2.6)
		gleam.append(Vector3(sin(a) * cos(high), sin(high), -cos(a) * cos(high)) * 0.2125 + Vector3(0.0, 0.025, 0.035))
	fringe.append(Build.rope(_head, gleam, [0.0, 0.005, 0.0085, 0.006, 0.0095, 0.006, 0.0085, 0.005, 0.0], Mat.pair(HAIR_SHINE), 6, 3))
	(parts["tuft"] as Array).append(Build.rope(_head, [Vector3(0.0, 0.225, 0.03), Vector3(0.01, 0.27, 0.02), Vector3(0.045, 0.285, 0.0), Vector3(0.062, 0.262, -0.01)],
			[0.013, 0.013, 0.009, 0.0], hair, 7, 3))
	for shape: Node in fringe + parts["tuft"]:
		shape.set_meta("keep", true)
	for side: float in [-1.0, 1.0]:
		Build.rope(_head, [Vector3(0.15 * side, 0.12, -0.07), Vector3(0.193 * side, 0.02, -0.085), Vector3(0.197 * side, -0.065, -0.078), Vector3(0.172 * side, -0.14, -0.095)],
				[0.026, 0.03, 0.025, 0.0], hair, 8, 3)
		Build.sphere(_head, 0.032, Mat.pair(Pal.RED), Vector3(0.194 * side, -0.035, 0.085), Vector3.ONE, 12)
		Build.sphere(_head, 0.019, Mat.pair(Pal.RED), Vector3(0.212 * side, -0.02, 0.055), Vector3.ONE, 9)
		var bunch := Build.pivot(_head, Vector3(0.205 * side, -0.042, 0.092))
		Build.rope(bunch, [Vector3.ZERO, Vector3(0.034 * side, -0.052, 0.008), Vector3(0.042 * side, -0.125, 0.004), Vector3(0.008 * side, -0.205, -0.012)],
				[0.026, 0.051, 0.045, 0.0], hair, 10, 4)
		Build.rope(bunch, [Vector3.ZERO, Vector3(0.03 * side, -0.05, 0.034), Vector3(0.05 * side, -0.11, 0.04), Vector3(0.048 * side, -0.165, 0.028)],
				[0.02, 0.036, 0.03, 0.0], hair, 8, 3)
		Build.rope(bunch, [Vector3(0.038 * side, -0.022, -0.024), Vector3(0.07 * side, -0.06, -0.03), Vector3(0.076 * side, -0.11, -0.026)],
				[0.0, 0.0075, 0.0], Mat.pair(HAIR_SHINE), 6, 3)
		Build.bake(bunch)
		_sways.append(Sway.new(bunch, side, 1.0))


func _ear(side: float, fur: Material, inner: Material) -> Node3D:
	var ear := Build.pivot(_head, Vector3(0.105 * side, 0.15, 0.0), Vector3(0.0, 0.0, -20.0 * side))
	var outline := [Vector3(0.0, 0.158, 0.0), Vector3(0.012, 0.145, 0.0), Vector3(0.043, 0.085, 0.0), Vector3(0.073, 0.03, 0.0), Vector3(0.08, -0.02, 0.0)]
	Build.lathe(ear, outline, fur, Vector3.ZERO, Vector3.ZERO, 14).scale.z = 0.72
	Build.lathe(ear, outline, inner, Vector3(0.0, -0.004, -0.029), Vector3.ZERO, 14).scale = Vector3(0.64, 0.78, 0.5)
	for k in 2:
		# Soft white fluff inside.
		var x := 0.018 - 0.036 * k
		Build.rope(ear, [Vector3(x * 1.4, 0.0, -0.052), Vector3(x, 0.035, -0.056), Vector3(x * 0.3, 0.066, -0.046)], [0.012, 0.01, 0.0], Mat.pair(Pal.WHITE), 6, 3)
	Build.bake(ear)
	return ear


# ------------------------------------------------------------ her fishing rod

## Puts her best rod on her back and in her hand, each kind with its own looks.
func _dress_rods() -> void:
	var kind: String = only_rod if only_rod != null else Game.best_rod()
	if kind == _rod_kind:
		return
	_rod_kind = kind
	for holder: Node3D in [_rod_back, _rod_hand]:
		for child in holder.get_children():
			if child != _rod_tip:
				child.free()
		_make_rod(holder, kind)
		_spread_glow(holder)


## Builds a rod standing up from `parent`: a plain stick, one with a reel, or the golden one.
func _make_rod(parent: Node3D, kind: String) -> void:
	var stick: Material = Mat.pair({"rod_good": Pal.DENIM, "rod_best": Pal.YELLOW}.get(kind, Pal.WOOD))
	var metal := Mat.pair(Pal.GREY)
	Build.cylinder(parent, 0.006, 0.016, 1.15, stick, Vector3(0.0, 0.5, 0.0), Vector3.ZERO, 7)
	# The cork handle.
	Build.lathe(parent, [Vector3(0.014, 0.12, 0.0), Vector3(0.023, 0.1, 0.0), Vector3(0.02, 0.03, 0.0), Vector3(0.023, -0.05, 0.0), Vector3(0.026, -0.15, 0.0), Vector3(0.018, -0.17, 0.0)],
			Mat.pair(Pal.RED if kind == "rod_best" else Pal.SAND), Vector3.ZERO, Vector3.ZERO, 10)
	# Little rings that guide the line.
	for k in 4:
		Build.torus(parent, 0.008 - k * 0.001, 0.015 - k * 0.0015, metal, Vector3(0.0, 0.42 + k * 0.2, -0.016), Vector3(90.0, 0.0, 0.0))
	if kind == "rod_good" or kind == "rod_best":
		# The reel, with a handle to turn.
		Build.cylinder(parent, 0.036, 0.036, 0.034, stick, Vector3(0.0, 0.07, -0.05), Vector3(0.0, 0.0, 90.0), 14)
		Build.cylinder(parent, 0.028, 0.028, 0.044, Mat.pair(Pal.WHITE), Vector3(0.0, 0.07, -0.05), Vector3(0.0, 0.0, 90.0), 12)
		Build.box(parent, Vector3(0.01, 0.012, 0.05), metal, Vector3(0.028, 0.07, -0.066))
		Build.sphere(parent, 0.011, Mat.pair(Pal.RED), Vector3(0.036, 0.07, -0.09), Vector3.ONE, 8)
	else:
		for k in 3:
			Build.torus(parent, 0.012, 0.021, Mat.pair(Pal.RED), Vector3(0.0, 0.15 + k * 0.014, 0.0))
	Build.bake(parent)


# ------------------------------------------------------------ moving

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	_feel_motion(delta)
	var walking := on_floor and speed > 0.3
	var run := smoothstep(4.8, 7.6, speed)
	_swing = lerpf(_swing, clampf(speed / 3.4, 0.0, 1.0) if walking else 0.0, 1.0 - exp(-14.0 * delta))
	if walking:
		_stride += delta * lerpf(4.5 + speed * 1.9, 5.5 + speed * 1.55, run)
	_air = lerpf(_air, 0.0 if on_floor else 1.0, 1.0 - exp(-13.0 * delta))
	_hold = move_toward(_hold, 1.0 if _holding else 0.0, delta * 4.0)
	_aim = move_toward(_aim, 1.0 if _held_id in AIMED and not _holding else 0.0, delta * 5.0)
	_cast_kick = move_toward(_cast_kick, 0.0, delta * 2.5)
	_cheer = maxf(_cheer - delta, 0.0)
	var cheer_progress := 1.0 - _cheer / CHEER_TIME if _cheer > 0.0 else 0.0
	var cheer := sin(cheer_progress * PI)
	_sit = move_toward(_sit, 1.0 if _sitting else 0.0, delta * 5.0)
	_swim = move_toward(_swim, 1.0 if _swimming else 0.0, delta * 4.0)
	_ride = move_toward(_ride, 1.0 if on_bike else 0.0, delta * 5.0)
	_skid = move_toward(_skid, 1.0 if skidding else 0.0, delta * 7.0)
	_cling = move_toward(_cling, 1.0 if on_wall else 0.0, delta * 8.0)
	_glide = lerpf(_glide, 1.0 if gliding and not on_floor and not _sitting else 0.0, 1.0 - exp(-8.0 * delta))
	_rope = lerpf(_rope, 1.0 if roped else 0.0, 1.0 - exp(-16.0 * delta))
	_bank = lerpf(_bank, clampf(turning * 0.045, -0.4, 0.4) * smoothstep(2.0, 7.0, speed), 1.0 - exp(-9.0 * delta))
	# The squash is a spring: she is pressed flat, shoots up and settles.
	_squash_speed += (-330.0 * _squash - 17.0 * _squash_speed) * delta
	_squash = clampf(_squash + _squash_speed * delta, -0.3, 0.42)

	var s := sin(_stride)
	var c := cos(_stride)
	var pose := _pose_on_feet(s, c, run)
	_blend(pose, _pose_in_air(), _air * (1.0 - _swim))
	_blend(pose, [0.75, 0.35, 0.25, 0.5, -0.4, 0.5, 1.0, 1.2, 0.6, 0.6, 0.1, 0.3], _skid)
	_blend(pose, [0.95, 0.35, 1.5, 0.8, 2.3, 2.0, 0.25, 0.35, 0.4, 0.5, 0.15, 0.05], _cling)
	_blend(pose, [0.25, -0.1, 0.5, 0.2, 0.2, 0.2, 2.5, 2.5, 0.2, 0.2, 0.12, 0.0], cheer)
	var kick := sin(_time * 9.0) * 0.45
	var paddle := sin(_time * 5.0) * 0.7
	_blend(pose, [-0.25 + kick, -0.25 - kick, 0.25 - kick * 0.4, 0.25 + kick * 0.4, 2.2 + paddle, 2.2 - paddle, 0.3, 0.3, 0.3, 0.3, 0.05, -0.6], _swim)
	_blend(pose, [1.42, 1.42, 0.12, 0.12, pose[ARM_L], pose[ARM_R], pose[OUT_L], pose[OUT_R], 0.35, 0.35, 0.02, 0.0], _sit)

	# Gliding: legs straight out behind her, arms spread, and she leans into the turns.
	var legs := sin(_time * 4.0) * 0.07
	_blend(pose, [-0.12 + legs, -0.12 - legs, 0.2, 0.12, 0.35, 0.35, 1.5, 1.5, 0.12, 0.12, 0.05, 0.0], _glide)
	var turn := _play_trick(pose, delta)
	if _trick_time < 0.0:
		turn += Vector3(GLIDE_TILT * _glide, 0.0, clampf(turning * 0.12, -0.5, 0.5) * _glide)
	if _rope > 0.01:
		# After the hook: the arm with it stretched out ahead, and the rest of her behind it.
		_blend(pose, [-0.25 + legs * 2.0, 0.55, 0.3, 1.3, 0.35, 2.9, 0.7, 0.05, 0.5, 0.0, 0.05, 0.0], _rope)
		turn = turn.lerp(Vector3(clampf(rope_slope - PI * 0.5, -1.75, 0.0), 0.0, 0.0), _rope)
	if _hold > 0.0:
		# The right arm holds the rod out in front; a cast flicks it back, then forward.
		pose[ARM_R] = lerpf(pose[ARM_R], 1.25 - sin(_cast_kick * PI) * 1.5, _hold)
		pose[OUT_R] = lerpf(pose[OUT_R], 0.0, _hold)
		pose[ELBOW_R] = lerpf(pose[ELBOW_R], 0.0, _hold)
	_raise = lerpf(_raise, raised, 1.0 - exp(-16.0 * delta))
	var aim := _aim * (1.0 - _rope) * (1.0 - _swim) * (1.0 - _ride) * (1.0 - _air * 0.4 * (1.0 - _raise)) * (1.0 - cheer) if _trick_time < 0.0 else 0.0
	# On a dirt bike her feet are on the pegs and her hands on the handlebars.
	_blend(pose, [0.72, 0.72, 0.1, 0.1, 1.12 + cheer * 1.2, 1.12 + cheer * 1.2, 0.2, 0.2, 0.0, 0.0, 0.3, -0.2], _ride)

	_leg_l.rotation = Vector3(pose[THIGH_L], 0.0, -pose[SPREAD])
	_leg_r.rotation = Vector3(pose[THIGH_R], 0.0, pose[SPREAD])
	_shin_l.rotation.x = -pose[KNEE_L]
	_shin_r.rotation.x = -pose[KNEE_R]
	_arm_l.rotation = Vector3(pose[ARM_L], 0.0, -pose[OUT_L])
	_arm_r.rotation = Vector3(pose[ARM_R], 0.0, pose[OUT_R])
	_fore_l.rotation = Vector3(pose[ELBOW_L], 0.0, 0.0)
	_fore_r.rotation = Vector3(pose[ELBOW_R], 0.0, 0.0)
	_held_r.rotation = Vector3(-1.35 * _rope, 0.0, 0.0)
	_hold_gun(aim, delta)

	# Bob while walking, bounce while running, breathe while standing still.
	# Sitting, her whole body drops so that her hips rest on this node's position.
	var bob := _swing * lerpf(0.03 * (1.0 - absf(s)), 0.075 * absf(s), run) * (1.0 - _swim) * (1.0 - _air)
	var breath := sin(_time * 2.1) * 0.008 * (1.0 - _swing)
	_body.position.y = -MIDDLE + lerpf(bob + cheer * 0.28 + sin(_time * 3.0) * 0.03 * _swim, -0.29, _sit)
	_body.scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash + breath, 1.0 + _squash * 0.5)
	var upright := (1.0 - _sit) * (1.0 - _ride) * (1.0 - _swim)
	var whirl := cheer_progress * TAU if _cheer > 0.0 and _ride <= 0.0 else 0.0
	_body.rotation = Vector3(pose[LEAN], s * 0.13 * _swing * upright * (1.0 - aim) + whirl - TWIST * aim, _bank * upright)
	_turned_away = TWIST * aim
	_tumble.rotation = turn
	var rolling := trick_name == "roll" and _trick_time >= 0.0
	_tumble.position.y = MIDDLE - (0.17 * sin(clampf(_trick_time / float(TRICKS["roll"]), 0.0, 1.0) * PI) if rolling else 0.0)

	_move_head(s, cheer, delta)
	_move_loose_ends(delta)


## Both hands on the gun, as far as `aim` says: the right one on its grip, the
## left one under it. It points ahead, or along `aim_pitch` when she has raised it.
func _hold_gun(aim: float, delta: float) -> void:
	_since_shot += delta
	if gun == null:
		return
	Guns.pose(gun, _shots, _since_shot, hook_away, reel)
	if aim <= 0.001:
		return
	# The kick of a shot: back and up at once, and then softly down again.
	var kick := exp(-_since_shot * 9.0) * minf(1.0, _since_shot * 60.0)
	var slope := lerpf(-0.2, clampf(aim_pitch, -0.9, 1.2), _raise) + kick * 0.3
	# (Her body is turned, and the gun must still point ahead.)
	var ahead := Basis(Vector3.UP, TWIST * aim + lerpf(0.12, 0.0, _raise)) * Basis(Vector3.RIGHT, slope)
	var hand := CARRIED.lerp(RAISED, _raise)
	# Pointing up or down, it turns about her shoulders.
	var shoulders := Vector3(0.0, 0.6, 0.0)
	hand = shoulders + Basis(Vector3.RIGHT, slope * 0.75 * _raise) * (hand - shoulders) + Vector3(0.0, 0.012, 0.045) * kick
	hand = Basis(Vector3.UP, TWIST * aim) * hand
	_reach(_arm_r, _fore_r, hand, Vector3(0.75, -1.0, 0.35), aim)
	var arm := _arm_r.basis * _fore_r.basis
	_held_r.basis = Basis(_held_r.basis.get_rotation_quaternion().slerp((arm.inverse() * ahead).get_rotation_quaternion(), aim))
	var fore := gun.get_node(^"Fore") as Node3D
	_reach(_arm_l, _fore_l, hand + ahead * (fore.position + gun.position + Vector3(0.0, -0.02, 0.0)), Vector3(-0.9, -1.0, 0.1), aim)


## Bends an arm so that the middle of her hand comes to `to` (a place on her body),
## with the elbow out toward `elbow`. `part` is how much of the way it goes there.
func _reach(arm: Node3D, fore: Node3D, to: Vector3, elbow: Vector3, part: float) -> void:
	const UPPER := 0.115
	const LOWER := 0.126
	var way := to - arm.position
	var far := clampf(way.length(), 0.06, UPPER + LOWER - 0.002)
	var u := way.normalized()
	var bend := PI - acos(clampf((UPPER * UPPER + LOWER * LOWER - far * far) / (2.0 * UPPER * LOWER), -1.0, 1.0))
	# Where her hand is when the elbow bends so much and the shoulder not at all.
	var hand := Vector3(0.0, -UPPER - LOWER * cos(bend), -LOWER * sin(bend)).normalized()
	var out := (elbow - u * elbow.dot(u)).normalized()
	var turned := Basis(out.cross(u), u, -out) * Basis(Vector3.RIGHT, hand, Vector3.RIGHT.cross(hand)).inverse()
	arm.quaternion = arm.quaternion.slerp(turned.get_rotation_quaternion(), part)
	fore.rotation.x = lerpf(fore.rotation.x, bend, part)


## The gun in her hand has gone off.
func shoot() -> void:
	_shots += 1
	_since_shot = 0.0


## Where the shot comes out.
func muzzle() -> Vector3:
	return (gun.get_node(^"Muzzle") as Node3D).global_position if gun != null else _held.global_position


## Standing, walking and running, with knees and elbows that bend.
func _pose_on_feet(s: float, c: float, run: float) -> Array:
	var swing := _swing * lerpf(0.55, 1.0, run)
	var pump := swing * lerpf(0.8, 1.05, run)
	var bend := _swing * lerpf(0.15, 0.3, run)
	var lift := _swing * lerpf(0.5, 1.5, run)
	var elbow := 0.14 + _swing * lerpf(0.2, 1.35, run)
	var out := 0.15 + 0.12 * run * _swing + sin(_time * 1.3) * 0.015 + (0.2 if parts.get("jacket", false) else 0.0)
	return [s * swing + 0.14 * run, -s * swing + 0.14 * run, bend + maxf(0.0, c) * lift, bend + maxf(0.0, -c) * lift,
			-s * pump, s * pump, out, out, elbow - s * 0.2 * swing, elbow + s * 0.2 * swing, 0.0, -0.05 * _swing - 0.2 * run]


## In the air: one knee up and arms flung out on the way up, flapping on the way down.
func _pose_in_air() -> Array:
	var rising := smoothstep(-2.5, 2.5, _moved.y)
	var flap := sin(_time * 17.0) * 0.28 * smoothstep(-4.0, -9.0, _moved.y)
	return [lerpf(0.5, 1.15, rising), lerpf(0.05, -0.35, rising), lerpf(0.7, 1.6, rising), lerpf(1.0, 0.5, rising),
			lerpf(0.2, 0.5, rising), lerpf(0.2, -0.2, rising), lerpf(1.75, 1.35, rising) + flap, lerpf(1.75, 1.6, rising) + flap,
			0.25, 0.25, 0.1, lerpf(0.02, -0.08, rising)]


func _blend(pose: Array, other: Array, part: float) -> void:
	if part > 0.0:
		for i in pose.size():
			pose[i] = lerpf(pose[i], other[i], part)


## Starts one of her TRICKS.
func trick(what: String) -> void:
	trick_name = what
	tricks += 1
	_trick_time = 0.0
	_cheer = 0.0


## The trick that is going on: bends `pose` and gives back how far she has turned over.
func _play_trick(pose: Array, delta: float) -> Vector3:
	if _trick_time < 0.0:
		return Vector3.ZERO
	var length: float = TRICKS[trick_name]
	# If she lands in the middle of it she finishes quickly.
	var hurry := 2.6 if (on_floor or _swimming or _sitting) and trick_name != "roll" and _trick_time > 0.12 else 1.0
	_trick_time += delta * hurry
	if _trick_time >= length:
		_trick_time = -1.0
		return Vector3.ZERO
	var t := _trick_time / length
	var part := sin(t * PI)
	var tuck := minf(1.0, part * 1.7)
	# Turning starts quickly and ends gently.
	var round_once := TAU * (1.0 - pow(1.0 - t, 1.7))
	match trick_name:
		"flip", "roll":
			_blend(pose, [2.0, 2.0, 2.2, 2.2, 1.5, 1.5, 0.15, 0.15, 1.5, 1.5, 0.06, 0.0], tuck)
			return Vector3(-round_once, 0.0, 0.0)
		"kick":
			_blend(pose, [1.1, 0.4, 1.8, 1.2, 0.6, 0.6, 1.7, 1.7, 0.2, 0.2, 0.15, 0.0], tuck)
			return Vector3(round_once, 0.0, 0.0)
		"twist":
			_blend(pose, [0.15, -0.15, 0.1, 0.35, 0.1, 0.1, 2.35, 2.35, 0.1, 0.1, 0.22, 0.0], tuck)
			return Vector3(0.0, round_once * 2.0, 0.22 * part)
		"dash":
			_blend(pose, [-0.3, -0.45, 0.25, 0.15, 2.95, 2.95, 0.1, 0.1, 0.0, 0.0, 0.02, 0.0], tuck)
			return Vector3(-1.3 * minf(1.0, part * 1.5), 0.0, 0.0)
		"climb":
			var reach := lerpf(2.8, 0.2, t)
			_blend(pose, [1.5, 0.9, 1.9, 1.2, reach, reach, 0.3, 0.3, 0.5, 0.5, 0.1, -0.15], tuck)
	return Vector3.ZERO


## Her head looks where she is turning, and her face shows how she feels.
func _move_head(s: float, cheer: float, delta: float) -> void:
	_head.rotation.z = sin(_time * 0.9) * 0.035 - _bank * 0.5
	_head.rotation.y = lerpf(_head.rotation.y, clampf(turning * 0.06, -0.5, 0.5) - s * 0.08 * _swing + _turned_away, 1.0 - exp(-10.0 * delta))
	# Swimming, her head tips back so her face stays out of the water. In the
	# air she looks up on the way up and down on the way down.
	var nod := sin(_time * 0.6) * 0.02 - _body.rotation.x * 0.7 + clampf(_moved.y * 0.03, -0.25, 0.2) * _air
	_head.rotation.x = lerpf(lerpf(nod, 0.45, _swim), 0.75, _glide)
	var fun := cheer > 0.0 or _trick_time >= 0.0 or (not on_floor and absf(_moved.y) > 4.0 and _sit <= 0.0 and _swim <= 0.0)
	_laugh.visible = fun
	_smile.visible = not fun

	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = 0.22 if randf() < 0.15 else randf_range(1.6, 4.6)
		_blink = 0.15
	_blink = maxf(0.0, _blink - delta)
	var closed := sin(clampf(_blink / 0.15, 0.0, 1.0) * PI)
	for eye in _eyes:
		eye.scale.y = lerpf(1.0, 0.1, closed)

	# Every few seconds one ear gives a little twitch. Running, both lie back.
	_next_twitch -= delta
	var back := 0.3 * _swing * smoothstep(5.0, 8.0, speed) + 0.25 * _air
	for ear: Node3D in [_ear_l, _ear_r]:
		ear.rotation.y = lerpf(ear.rotation.y, 0.0, 1.0 - exp(-6.0 * delta))
		ear.rotation.x = lerpf(ear.rotation.x, back, 1.0 - exp(-12.0 * delta))
	if _next_twitch <= 0.0:
		_next_twitch = randf_range(1.8, 5.0)
		var ear := _ear_l if randf() < 0.5 else _ear_r
		ear.rotation.x += 0.45
		ear.rotation.y += 0.3


## Works out how she moves from where she is, so that it works wherever this
## model is used: as the player, as a magic copy or as the other girl.
func _feel_motion(delta: float) -> void:
	var now := global_position
	var step := (now - _was_at) / maxf(delta, 0.001)
	_was_at = now
	if not _seen_before or step.length() > 60.0:
		_seen_before = true
		return
	_moved = _moved.lerp(global_basis.orthonormalized().inverse() * step, 1.0 - exp(-14.0 * delta))


func _move_loose_ends(delta: float) -> void:
	var drag := _moved * (0.35 if _sitting or _swimming else 1.0)
	var spin := 0.0
	if _trick_time >= 0.0:
		spin = sin(clampf(_trick_time / float(TRICKS[trick_name]), 0.0, 1.0) * PI)
	elif _cheer > 0.0:
		spin = 0.7 * sin(_cheer / CHEER_TIME * PI)
	var bounce := sin(_stride * 2.0) * _swing
	for sway in _sways:
		sway.move(drag, spin, bounce, delta)
	for sway: Sway in outfit_sways:
		sway.move(drag, spin, bounce, delta)
	# The skirt: it trails behind her, and opens like an umbrella when she falls or spins.
	var open := clampf(-drag.y * 0.028, -0.06, 0.3) * _air + 0.22 * spin
	_flare = lerpf(_flare, open, 1.0 - exp(-11.0 * delta))
	var loose := 0.25 if parts.get("long_coat", false) else 1.0
	_skirt.scale = Vector3(1.0 + _flare * loose, 1.0 - _flare * 0.75 * loose, 1.0 + _flare * loose)
	var follow := 1.0 - exp(-10.0 * delta)
	_skirt.rotation.x = lerpf(_skirt.rotation.x, (clampf(drag.z * 0.016, -0.16, 0.1) * (1.0 - _sit) + bounce * 0.03) * loose, follow)
	_skirt.rotation.z = lerpf(_skirt.rotation.z, clampf(-drag.x * 0.02, -0.12, 0.12) * loose, follow)


## Sitting pose on or off (on a train bench, for example).
func sit(on: bool) -> void:
	_sitting = on


## Swimming pose on or off.
func swim(on: bool) -> void:
	_swimming = on


## She has landed: 1 is an ordinary jump, more is harder.
func land(how_hard := 1.0) -> void:
	_squash_speed += 6.4 * how_hard


func jump() -> void:
	_squash_speed -= 4.6


## A happy hop and spin with both arms up.
func celebrate() -> void:
	_cheer = CHEER_TIME


## Dresses her in exactly these clothes: part of her -> item id (see items.gd).
func set_outfit(wearing: Dictionary) -> void:
	if _dressed == wearing:
		return  # making the clothes is slow, and this is asked whenever anything changes
	_dressed = wearing.duplicate()
	# While she shines, the new colours of her dress and shoes must not be mistaken for the shine.
	for part in ["dress", "trim", "shoes"]:
		for shape: Node in parts[part]:
			if shape.has_meta("plain"):
				shape.remove_meta("plain")
	Outfit.dress(self, wearing)
	# The rod hangs outside the jetpack; the baby monkey holds on over the rod.
	_rod_back.position.z = 0.28 if wearing.has("pack") else 0.135
	_spread_glow(self)


## Lets `node`, a loose end of something she wears, sway as she moves.
func sway(node: Node3D, side: float, loose: float) -> void:
	outfit_sways.append(Sway.new(node, side, loose))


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
	_dress_rods()
	_has_rod = has_rod
	_update_rods()


## Puts a small model of item `id` in her left hand ("" for empty hands), or a gun in her right hand.
func hold_item(id: String) -> void:
	if id == _held_id:
		return
	_held_id = id
	for child in _held.get_children():
		child.queue_free()
	_held = _held_r if id in AIMED else _held_l
	gun = null
	if id != "":
		var thing := Decor.held(id)
		_held.add_child(thing)
		if id in AIMED:
			gun = thing.get_child(0)
			_since_shot = 9.0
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
	_held_r.visible = not _holding  # (that hand has the rod now)
	_rod_back.visible = _has_rod and not _holding


## Something that hangs from her and swings on a spring: a bunch of hair, the
## end of a ribbon or of a scarf.
class Sway:
	var node: Node3D
	var _side: float  # -1 hangs on her left, 1 on her right, 0 in the middle
	var _loose: float  # how far it swings
	var _rest: Vector3
	var _at := Vector2.ZERO
	var _going := Vector2.ZERO

	func _init(what: Node3D, side: float, loose: float) -> void:
		node = what
		_side = side
		_loose = loose
		_rest = what.rotation

	## `moved` is how she moves (x right, y up, z back), `spin` how much she is
	## whirling round, `bounce` the bounce of her steps.
	func move(moved: Vector3, spin: float, bounce: float, delta: float) -> void:
		if not is_instance_valid(node):
			return
		var lifted := clampf(moved.y * 0.075, -1.1, 0.35) * (0.45 if _side != 0.0 else 1.0)
		var back := clampf(moved.z * 0.085, -0.95, 0.5) + lifted
		var out := clampf(-moved.y * 0.11, -0.25, 1.35) + spin * 1.1
		var goal := Vector2(back + bounce * 0.12, out * _side + clampf(-moved.x * 0.08, -0.5, 0.5)) * _loose
		_going += ((goal - _at) * 150.0 - _going * 12.5) * delta
		_at += _going * delta
		node.rotation = _rest + Vector3(_at.x, 0.0, _at.y)
