extends Node3D
## The hero: a child with cat ears, a girl or a boy, built from sculpted models and animated in
## code. She (or he) faces -Z and her feet are at this node's position. (The comments say "she":
## the girl was here first.)
##
## What she looks like is in `look` (see look.gd): set_look() makes her another child at any moment.
## Without it she is the one of the game that is being played. The body, the hair and the clothes come
## from models/hero*.py; hero_body.gd has her bones, outfit.gd dresses her.
##
## Her hair, her skirt, her tail and the bow on her back hang loose: they trail behind when she runs and
## fly up when she falls (see Sway and _move_skirt). Her tricks are played with trick(), see TRICKS.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Look := preload("res://scripts/look.gd")
const Clay := preload("res://scripts/clay.gd")
const HeroBody := preload("res://scripts/hero_body.gd")
const Outfit := preload("res://scripts/outfit.gd")
const Decor := preload("res://scripts/decor.gd")
const Guns := preload("res://scripts/guns.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Sets := preload("res://scripts/clothes_sets.gd")  # (area vaatteet)

const Bone := HeroBody.Bone

const CHEER_TIME := 0.8
## Her middle, which she turns round when she somersaults: metres above her feet.
const MIDDLE := 0.5
## How far forward she tips while she glides: nearly lying down.
const GLIDE_TILT := deg_to_rad(-66.0)
## Every trick and how long it takes, in seconds.
const TRICKS := {"flip": 0.46, "twist": 0.62, "kick": 0.44, "dash": 0.32, "roll": 0.42, "climb": 0.3}
## Things she holds in her right hand, with the left one under them.
const AIMED := Guns.ALL
const TREATS := preload("res://scripts/treats.gd").TREATS
## How far she turns her left shoulder forward then, and where her right hand is:
## while she only carries it, and when she has raised it to her eye.
const TWIST := 0.5
const CARRIED := Vector3(0.12, 0.425, -0.13)
const RAISED := Vector3(0.07, 0.525, -0.185)

## A boy is a little wider over the shoulders: how far out they are, and how much wider his chest is.
const BOY_SHOULDER := 0.127
const BOY_CHEST := Vector3(1.075, 1.0, 1.03)
## Where a tail grows, and where when there is something on her back.
const TAIL_AT := Vector3(0.0, 0.415, 0.070)
const TAIL_UNDER := Vector3(0.0, 0.345, 0.075)

# A pose is a list of angles in radians. Legs and arms swing forward with +,
# knees and elbows bend the way they do, arms and thighs go out to the side.
enum {THIGH_L, THIGH_R, KNEE_L, KNEE_R, ARM_L, ARM_R, OUT_L, OUT_R, ELBOW_L, ELBOW_R, SPREAD, LEAN}

## What she looks like (look.gd): change it with set_look(). Empty until she is made: then it is Game.look().
var look := {}
## Only her head, with the hair and the ears, that does not move: for little pictures (maker_pictures.gd).
var only_head := false

## Set every frame by player.gd.
var speed := 0.0
var on_floor := true
## How fast she turns (radians per second), sliding to a stop, sliding down a wall.
var turning := 0.0
var skidding := false
var on_wall := false

## Her body parts by name, for outfit.gd to hang things on. Joints: body, head, arm_l, arm_r and
## fore_l, fore_r (below the elbow), leg_l, leg_r, shin_l, shin_r (below the knee) and foot_l,
## foot_r. dress: the shapes of the clothes she has on her body.
var parts := {}
## Everything outfit.gd has put on her, so that it can be taken off again.
var outfit_pieces: Array = []
## Loose ends of the clothes she wears, which sway as her hair does (outfit.gd).
var outfit_sways: Array = []
## How her skirt (or the skirts of a coat) hangs, as outfit.gd says: how long it is from the waist
## to the hem, how far out it hangs by itself (radians), and how lightly it moves. Empty: none.
var skirt := {}

## How many tricks she has done: the other player's copy of the game watches this.
var tricks := 0
var trick_name := ""

var _tumble: Node3D
var _body: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _shin_l: Node3D
var _shin_r: Node3D
var _foot_l: Node3D
var _foot_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _fore_l: Node3D
var _fore_r: Node3D
var _head: Node3D
var _ear_l: Node3D
var _ear_r: Node3D
var _tail: Node3D
## Her bones, which all that is worn on the body follows. They copy the joints above (_move_bones).
var _bones: Skeleton3D
var _skin: MeshInstance3D
## The paint of her face: the shader draws the eyes and the mouth (hero_face.gdshader).
var _face: ShaderMaterial
var _hair: Array[ShaderMaterial] = []
var _tail_paint: ShaderMaterial
var _look_pieces: Array[Node] = []
var _boy := false
var _sways: Array[Sway] = []
var _skirt_at := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _skirt_going := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _told_lids := Vector4(-1.0, 0.0, 0.0, 0.0)
var _told_mouth := Vector3(-1.0, 0.0, 0.0)
var _told_gaze := Vector2(9.0, 0.0)
var _told_brows := Vector2(9.0, 0.0)
var _gaze := Vector2.ZERO
var _gaze_to := Vector2.ZERO
var _next_gaze := 2.0
var _laughing := 0.0
var _joy := 0.0
var _wagging := 0.0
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
var _carry := 0.0     # (herkut) how far her left arm is bent to carry a treat in front of her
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
## A pose of its own for what she is doing (pose_as()).
var _posture := Callable()
var _posture_time := 0.0
var _posture_part := 0.0      # how far she has gone over to it from her usual poses
var _posture_mix := 1.0       # ...and from the one before it
var _posture_quick := 5.0     # how quickly, 1 / seconds
var _posture_now := {}        # what she looks like in it just now
var _posture_old := {}        # the pose before it, as it was when this one began
var _head_added := Vector3.ZERO
var _own_l: Node3D            # her hands, for hold_thing()
var _own_r: Node3D
var _own_thing: Node3D
var _head_was := 0.0
var _shaken := 0.0
var _next_twitch := 2.0
var _next_blink := 1.5
var _blink := 0.0
## How she has been moving lately, seen from herself: x right, y up, z back, in metres per second.
var _moved := Vector3.ZERO
var _was_at := Vector3.ZERO
var _seen_before := false


func _ready() -> void:
	_tumble = Build.pivot(self, Vector3(0.0, MIDDLE, 0.0))
	_body = Build.pivot(_tumble, Vector3(0.0, -MIDDLE, 0.0))
	_leg_l = Build.pivot(_body, Vector3(-0.075, 0.31, 0.0))
	_leg_r = Build.pivot(_body, Vector3(0.075, 0.31, 0.0))
	_shin_l = Build.pivot(_leg_l, Vector3(0.0, -0.13, 0.0))
	_shin_r = Build.pivot(_leg_r, Vector3(0.0, -0.13, 0.0))
	_foot_l = Build.pivot(_shin_l, Vector3(0.0, -0.13, 0.0))
	_foot_r = Build.pivot(_shin_r, Vector3(0.0, -0.13, 0.0))
	_arm_l = Build.pivot(_body, Vector3(-0.12, 0.575, 0.0))
	_arm_r = Build.pivot(_body, Vector3(0.12, 0.575, 0.0))
	_fore_l = Build.pivot(_arm_l, Vector3(0.0, -0.115, 0.0))
	_fore_r = Build.pivot(_arm_r, Vector3(0.0, -0.115, 0.0))
	_head = Build.pivot(_body, Vector3(0.0, 0.8, 0.0))
	parts = {"body": _body, "head": _head, "arm_l": _arm_l, "arm_r": _arm_r, "fore_l": _fore_l, "fore_r": _fore_r, "leg_l": _leg_l, "leg_r": _leg_r,
			"shin_l": _shin_l, "shin_r": _shin_r, "foot_l": _foot_l, "foot_r": _foot_r, "dress": []}
	_bones = HeroBody.skeleton()
	_body.add_child(_bones)
	look = Look.of(Game.look() if look.is_empty() else look)
	_build_look()
	if only_head:
		set_process(false)
		return
	_put_on()

	# The fishing rod exists twice: slung on her back, and in her hand while fishing.
	_rod_back = Build.pivot(_body, Vector3(0.03, 0.5, 0.135), Vector3(0.0, 0.0, 28.0))
	_held_l = Build.pivot(_fore_l, Vector3(0.0, -0.155, -0.02))
	_held_r = Build.pivot(_fore_r, Vector3(0.0, -0.128, -0.006))
	_held = _held_l
	_own_l = Build.pivot(_fore_l, _held_l.position)
	_own_r = Build.pivot(_fore_r, _held_r.position)
	_rod_hand = Build.pivot(_fore_r, Vector3(0.0, -0.135, 0.0), Vector3(-125.0, 0.0, 0.0))
	_rod_tip = Build.pivot(_rod_hand, Vector3(0.0, 1.075, 0.0))
	_dress_rods()
	_update_rods()
	_move_bones(0.0)


# ------------------------------------------------------------ what she looks like

## Makes her this child (see look.gd), at any moment. She keeps her clothes, and what she is doing.
func set_look(what: Dictionary) -> void:
	var whole := Look.of(what)
	if whole == look:
		return
	look = whole
	if _bones != null:
		_build_look()
		if not only_head:
			_put_on()


## Her skin, her head with the face, the hair, the ears and the tail.
func _build_look() -> void:
	for piece in _look_pieces:
		if is_instance_valid(piece):
			piece.get_parent().remove_child(piece)
			piece.queue_free()
	_look_pieces.clear()
	_sways.clear()
	_hair.clear()
	_boy = look["kind"] == "boy"
	for side: float in [-1.0, 1.0]:
		(_arm_l if side < 0.0 else _arm_r).position.x = (BOY_SHOULDER if _boy else HeroBody.SHOULDER.x) * side
	var skin: Dictionary = Look.SKINS[look["skin"]]
	if not only_head:
		_skin = HeroBody.put_on(_bones, "hero_body", HeroBody.worn("hero_body", {"skin": skin["color"]}))
		_look_pieces.append(_skin)
	_build_head(skin)
	_build_hair()
	_build_ears(skin)
	if not only_head:
		_build_tail()


func _build_head(skin: Dictionary) -> void:
	var shape := MeshInstance3D.new()
	shape.mesh = Clay.mesh("hero_head_boy" if _boy else "hero_head_girl")
	_face = ShaderMaterial.new()
	_face.shader = HeroBody.FACE
	var brow := _brow_colors()
	var eyes: Array = Look.EYES[look["eyes"]]["color"]
	var extra: Dictionary = Look.EXTRAS[look["extra"]]
	for pair: Array in [["skin_lit", skin["color"][0]], ["skin_shade", skin["color"][1]], ["blush_lit", skin["blush"][0]], ["blush_shade", skin["blush"][1]],
			["lips", skin["lips"]], ["brow_lit", brow[0]], ["brow_shade", brow[1]], ["iris", eyes[0]], ["iris_low", eyes[1]],
			["ink", Color("331d16")], ["lashes", 0.0 if _boy else 1.0], ["brow", Look.BROWS[look["brows"]]["shape"]],
			["extra", extra["number"]], ["extra_color", extra.get("color", skin["dots"])]]:
		_face.set_shader_parameter(pair[0], pair[1])
	_face.set_meta("own", true)
	shape.material_override = _face
	_head.add_child(shape)
	_look_pieces.append(shape)
	_told_lids = Vector4(-1.0, 0.0, 0.0, 0.0)
	_told_mouth = Vector3(-1.0, 0.0, 0.0)
	_told_gaze = Vector2(9.0, 0.0)
	_told_brows = Vector2(9.0, 0.0)


## Without any hair and ears, for a picture of the face alone.
func show_hair(on: bool) -> void:
	for piece in _look_pieces.slice(1):
		if piece is Node3D and piece.get_parent() == _head:
			(piece as Node3D).visible = on


## Her brows have the colour of her hair, but they must show on her skin.
func _brow_colors() -> Array:
	var hair: Array = Look.HAIR_COLORS[look["hair_color"]]["color"]
	var skin: Array = Look.SKINS[look["skin"]]["color"]
	var brow: Color = hair[0]
	if absf(brow.get_luminance() - skin[0].get_luminance()) < 0.2:
		brow = (skin[1] as Color).lerp(Color("4a2a1c"), 0.62) if skin[0].get_luminance() > 0.3 else Color("21130d")
	return [brow, brow.darkened(0.22)]


func _build_hair() -> void:
	var style: Dictionary = Look.HAIR[look["hair"]]
	_add_hair(_head, style["cap"], Vector3.ZERO)
	for piece: Array in style.get("loose", []):
		var side: float = piece[2]
		var at: Vector3 = piece[1] * Vector3(side if side != 0.0 else 1.0, 1.0, 1.0)
		var root := Build.pivot(_head, at)
		_look_pieces.append(root)
		var paint := _add_hair(root, piece[0], piece[1], piece[4])
		if side < 0.0:
			(root.get_child(0) as Node3D).scale.x = -1.0
		_sways.append(Sway.new(root, side, piece[3], paint))


func _add_hair(parent: Node3D, model: String, at: Vector3, long := 0.0) -> ShaderMaterial:
	var style: Dictionary = Look.HAIR[look["hair"]]
	var color: Dictionary = Look.HAIR_COLORS[look["hair_color"]]
	var tied := Pal.pair_named(style.get("tied", "RED"))
	var more := {"locks": true, "gleam_lit": color["gleam"][0], "gleam_shade": color["gleam"][1], "hangs": at, "long": maxf(long, 0.05)}
	if Look.CURLS.has(model):
		more["curls"] = Look.CURLS[model][0]
		more["curls_on"] = Look.CURLS[model][1]
	var paint := HeroBody.paint(HeroBody.HAIR, model, {"hair": color["color"], "tied": tied}, more, true)
	paint.set_meta("own", true)
	var shape := MeshInstance3D.new()
	shape.mesh = Clay.mesh(model)
	shape.material_override = paint
	parent.add_child(shape)
	if parent == _head:
		_look_pieces.append(shape)
	_hair.append(paint)
	return paint


func _build_ears(skin: Dictionary) -> void:
	var color: Dictionary = Look.HAIR_COLORS[look["hair_color"]]
	var model: String = Look.EARS[look["ears"]]["model"]
	var out: Vector2 = Look.HAIR[look["hair"]].get("ears", Vector2.ZERO)
	var inside: Array = skin["blush"]
	var paint := HeroBody.paint(HeroBody.HAIR, model, {"fur": color["color"], "inside": inside, "tip": _tip_colors()}, {"gleam": 0.0})
	for side: float in [-1.0, 1.0]:
		var ear := Build.pivot(_head, Vector3((0.105 + out.x) * side, 0.15 + out.y, 0.0), Vector3(0.0, 0.0, -20.0 * side))
		var shape := MeshInstance3D.new()
		shape.mesh = Clay.mesh(model)
		shape.material_override = paint
		shape.scale.x = side
		ear.add_child(shape)
		_look_pieces.append(ear)
		if side < 0.0:
			_ear_l = ear
		else:
			_ear_r = ear


## The tips of ears and tails: darker than the fur, or pale when the fur is dark already.
func _tip_colors() -> Array:
	var hair: Array = Look.HAIR_COLORS[look["hair_color"]]["color"]
	if (hair[0] as Color).get_luminance() < 0.12:
		return Pal.CREAM
	return [(hair[1] as Color).lerp(Color("3a2219"), 0.62), (hair[1] as Color).lerp(Color("2a1812"), 0.8)]


func _build_tail() -> void:
	_tail = null
	_tail_paint = null
	var kind: Dictionary = Look.TAILS[look["tail"]]
	if not kind.has("model"):
		return
	var color: Dictionary = Look.HAIR_COLORS[look["hair_color"]]
	_tail = Build.pivot(_body, TAIL_AT)
	_tail_paint = HeroBody.paint(HeroBody.HAIR, kind["model"], {"fur": color["color"], "tip": _tip_colors(), "white": Pal.WHITE}, {"gleam": 0.0, "long": kind["long"]}, true)
	_tail_paint.set_meta("own", true)
	var shape := MeshInstance3D.new()
	shape.mesh = Clay.mesh(kind["model"])
	shape.material_override = _tail_paint
	_tail.add_child(shape)
	_look_pieces.append(_tail)


## A hat presses the hair under it flat: from this height above the middle of her head (and so much
## lower for each metre toward the back). What was tied up there hangs under the hat instead. Outfit.dress() calls this.
func cover_hair(from: float, slope := 0.0, ears := true) -> void:
	var under := from < 5.0
	for paint in _hair:
		paint.set_shader_parameter(&"hat", Vector2(slope, from) if under else Vector2(0.0, 9.0))
		paint.set_shader_parameter(&"hat_band", Vector2(9.0, 0.0))
	var loose: Array = Look.HAIR[look["hair"]].get("loose", [])
	for i in mini(loose.size(), _sways.size()):
		var piece: Array = loose[i]
		var mirror := Vector3(-1.0 if piece[2] < 0.0 else 1.0, 1.0, 1.0)
		var place: Variant = piece[5] if under else piece[1]
		_sways[i].node.visible = place != null
		if place != null:
			_sways[i].node.position = (place as Vector3) * mirror
	# The ears come up through the hat, close to the head again; a helmet has covers for them.
	var out: Vector2 = Vector2.ZERO if under else Look.HAIR[look["hair"]].get("ears", Vector2.ZERO)
	for ear in [_ear_l, _ear_r]:
		if ear != null:
			ear.visible = ears
			ear.position = Vector3((0.105 + out.x) * (-1.0 if ear == _ear_l else 1.0), 0.15 + out.y, 0.0)


## A band round her head presses the hair between these two heights, onto a ball `more` metres bigger than under a hat.
func squeeze_hair(from: float, to: float, more := 0.0) -> void:
	for paint in _hair:
		paint.set_shader_parameter(&"hat", Vector2(0.0, from))
		paint.set_shader_parameter(&"hat_band", Vector2(to, more))


## Puts a garment that follows her body on her: a model with her bones (hero_wear.py).
func wear_on_body(model: String, paint: Material) -> MeshInstance3D:
	var shape := HeroBody.put_on(_bones, model, paint)
	outfit_pieces.append(shape)
	return shape


## What the clothes cover of her skin: how far down the arms and the legs, how far up from the soles (metres).
func cover_skin(arms: float, legs: float, feet: float) -> void:
	var skin: Dictionary = Look.SKINS[look["skin"]]
	_skin.material_override = HeroBody.worn("hero_body", {"skin": skin["color"]}, {"covered": Vector4(arms, legs, feet, 0.30), "tuck": 0.011})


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


## Builds a rod standing up from `parent`. (kalastus: the rods are made in fishing_tackle.gd.)
func _make_rod(parent: Node3D, kind: String) -> void:
	load("res://scripts/fishing_tackle.gd").rod(parent, kind)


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
	_carry = move_toward(_carry, 1.0 if _own_thing == null and TREATS.has(_held_id) else 0.0, delta * 5.0)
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
	# She whirls round with her arms out; he jumps like a star with both fists up.
	_blend(pose, [0.12, 0.12, 0.2, 0.2, 2.65, 2.65, 0.6, 0.6, 0.3, 0.3, 0.42, 0.05] if _boy else [0.25, -0.1, 0.5, 0.2, 0.2, 0.2, 2.5, 2.5, 0.2, 0.2, 0.12, 0.0], cheer)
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

	if _carry > 0.0:
		# (herkut) A bun or a cup is carried before her, and her arm swings only a little.
		var one := smoothstep(0.0, 1.0, _carry) * (1.0 - _rope) * (1.0 - _swim) * (1.0 - _ride) * (1.0 - cheer) * (1.0 - _glide) * (1.0 - _cling) * (1.0 - _air * 0.35) * (1.0 if _trick_time < 0.0 else 0.0)
		pose[ARM_L] = lerpf(pose[ARM_L], 0.24 + clampf(pose[ARM_L], -1.0, 1.0) * 0.14, one)
		pose[OUT_L] = lerpf(pose[OUT_L], 0.66, one)
		pose[ELBOW_L] = lerpf(pose[ELBOW_L], 1.18, one)

	var bob := _swing * lerpf(0.03 * (1.0 - absf(s)), 0.075 * absf(s), run) * (1.0 - _swim) * (1.0 - _air)
	var up := lerpf(bob + cheer * 0.28 + sin(_time * 3.0) * 0.03 * _swim, -0.29, _sit)
	_take_posture(pose, turn, up, delta)
	if _posture_part > 0.0:
		_blend(pose, _posture_now["pose"], _posture_part)
		turn = turn.lerp(_posture_now["turn"], _posture_part)
		up = lerpf(up, _posture_now["up"], _posture_part)
		aim *= 1.0 - _posture_part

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
	var breath := sin(_time * 2.1) * 0.008 * (1.0 - _swing)
	_body.position.y = -MIDDLE + up
	_body.scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash + breath, 1.0 + _squash * 0.5)
	var upright := (1.0 - _sit) * (1.0 - _ride) * (1.0 - _swim)
	var whirl := cheer_progress * TAU if _cheer > 0.0 and _ride <= 0.0 and not _boy else 0.0
	_body.rotation = Vector3(pose[LEAN], s * 0.13 * _swing * upright * (1.0 - aim) + whirl - TWIST * aim, _bank * upright)
	_turned_away = TWIST * aim
	_tumble.rotation = turn
	var rolling := trick_name == "roll" and _trick_time >= 0.0
	_tumble.position.y = MIDDLE - (0.17 * sin(clampf(_trick_time / float(TRICKS["roll"]), 0.0, 1.0) * PI) if rolling else 0.0)

	_bend_ankles(pose)
	_move_head(s, cheer, delta)
	_move_loose_ends(delta)
	var chest := sin(_time * 2.1) * 0.010 * (1.0 - _swing) + 0.02 * absf(s) * _swing * run
	_move_bones(chest)
	if _posture.is_valid():
		# Whoever poses her may still bend her arms after this (fishing_poses.gd does): her skin follows them once more
		# when everybody has had their turn in this frame.
		# (Not call_deferred(): that comes after the skin has been bent for this picture.)
		call_deferred_thread_group(&"_move_bones", chest)


## Her soles stay level on the ground; in the air, in the water and on a seat her toes hang down.
func _bend_ankles(pose: Array) -> void:
	var hanging := maxf(maxf(_air, _swim), _glide)
	for side in 2:
		var leg: float = pose[THIGH_L + side] - pose[KNEE_L + side]
		var flat := clampf(-leg * 0.62, -0.55, 0.5)
		(_foot_l if side == 0 else _foot_r).rotation.x = lerpf(lerpf(flat, -0.18, _sit), -0.62, hanging)


## Gives her a pose of its own, for what she is doing: on a slide, digging, eating.
## `how` is a function that is asked every frame: how.call(seconds, girl) gives back a
## Dictionary with any of these in it:
##
##   "pose"   the twelve angles in the order of the enum at the top (null: that one stays as it is)
##   "turn"   Vector3: her whole body tips over round her middle (x: + is on her back), in radians
##   "up"     how far her body goes up from where it stands, in metres (-0.29: she sits on the ground)
##   "head"   Vector3: turns her head this much more
##   "eyes"   how far her eyes are closed, 0 to 1
##   "laugh"  true: she laughs
##   "gaze"   Vector2: where the eyes look, -1 to 1 (x to her left, y up); without it they wander
##   "ears"   how much they flap, 0 to 1; "tail" how gladly it wags, 0 to 1
##
## She glides to it from the pose before it in `seconds`. pose_as() without anything goes back
## to normal: standing, walking, or sitting while she is on a seat. The other player of a
## game for two does not see it, so what she does must make sense there without it too.
func pose_as(how := Callable(), seconds := 0.22) -> void:
	_posture_quick = 1.0 / maxf(seconds, 0.01)
	if how.is_valid():
		_posture_old = _posture_now.duplicate(true)
		_posture_mix = 0.0 if _posture_part > 0.0 else 1.0
		_posture_time = 0.0
	_posture = how


func _take_posture(pose: Array, turn: Vector3, up: float, delta: float) -> void:
	_posture_part = move_toward(_posture_part, 1.0 if _posture.is_valid() else 0.0, delta * _posture_quick)
	if _posture_part <= 0.0:
		_posture_now = {}
		return
	if not _posture.is_valid():
		return  # (it fades away as it was)
	var made: Dictionary = _posture.call(_posture_time, self)
	_posture_time += delta
	var angles: Array = pose.duplicate()
	var wanted: Array = made.get("pose", [])
	for i in mini(wanted.size(), angles.size()):
		if wanted[i] != null:
			angles[i] = float(wanted[i])
	_posture_now = {"pose": angles, "turn": made.get("turn", turn), "up": float(made.get("up", up)), "head": made.get("head", Vector3.ZERO),
			"eyes": float(made.get("eyes", 0.0)), "laugh": made.get("laugh", false), "gaze": made.get("gaze"),
			"ears": float(made.get("ears", 0.0)), "tail": float(made.get("tail", 0.0))}
	_posture_mix = move_toward(_posture_mix, 1.0, delta * _posture_quick)
	if _posture_mix < 1.0 and not _posture_old.is_empty():
		var k := smoothstep(0.0, 1.0, _posture_mix)
		for i in angles.size():
			angles[i] = lerpf(_posture_old["pose"][i], angles[i], k)
		for part: String in ["turn", "head"]:
			_posture_now[part] = (_posture_old[part] as Vector3).lerp(_posture_now[part], k)
		for part: String in ["up", "eyes"]:
			_posture_now[part] = lerpf(_posture_old[part], _posture_now[part], k)


## Puts any model in her hand for a while (a spade, a stick with a marshmallow) in
## place of what she has there from her bag; null gives that back. The hand is at the
## model's origin; its fingers point down (-Y) while her arm hangs, and ahead is -Z.
func hold_thing(thing: Node3D, right := true) -> void:
	if is_instance_valid(_own_thing):
		_own_thing.queue_free()
	_own_thing = thing
	if thing != null:
		(_own_r if right else _own_l).add_child(thing)
	_update_rods()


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
	var elbow := (0.24 if _boy else 0.14) + _swing * lerpf(0.2, 1.35, run)
	var out := (0.19 if _boy else 0.15) + 0.12 * run * _swing + sin(_time * 1.3) * 0.015 + float(parts.get("wide", 0.0))
	# He stands with his feet a little apart.
	var apart := 0.05 * (1.0 - _swing) if _boy else 0.0
	return [s * swing + 0.14 * run, -s * swing + 0.14 * run, bend + maxf(0.0, c) * lift, bend + maxf(0.0, -c) * lift,
			-s * pump, s * pump, out, out, elbow - s * 0.2 * swing, elbow + s * 0.2 * swing, apart, -0.05 * _swing - 0.2 * run]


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
	_head.rotation -= _head_added
	_head.rotation.z = sin(_time * 0.9) * 0.035 - _bank * 0.5
	_head.rotation.y = lerpf(_head.rotation.y, clampf(turning * 0.06, -0.5, 0.5) - s * 0.08 * _swing + _turned_away, 1.0 - exp(-10.0 * delta))
	# Swimming, her head tips back so her face stays out of the water. In the
	# air she looks up on the way up and down on the way down.
	var nod := sin(_time * 0.6) * 0.02 - _body.rotation.x * 0.7 + clampf(_moved.y * 0.03, -0.25, 0.2) * _air
	_head.rotation.x = lerpf(lerpf(nod, 0.45, _swim), 0.75, _glide)
	_head_added = _posture_now["head"] * _posture_part if _posture_part > 0.0 else Vector3.ZERO
	_head.rotation += _head_added
	var fun := cheer > 0.0 or _trick_time >= 0.0 or (not on_floor and absf(_moved.y) > 4.0 and _sit <= 0.0 and _swim <= 0.0)
	if _posture_part > 0.5:
		fun = _posture_now["laugh"]
	_laughing = move_toward(_laughing, 1.0 if fun else 0.0, delta * 9.0)
	_joy = move_toward(_joy, 1.0 if cheer > 0.15 or (_posture_part > 0.5 and _posture_now["laugh"] and _posture_now["eyes"] > 0.5) else 0.0, delta * 10.0)

	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = 0.22 if randf() < 0.15 else randf_range(1.6, 4.6)
		_blink = 0.15
	_blink = maxf(0.0, _blink - delta)
	var closed := sin(clampf(_blink / 0.15, 0.0, 1.0) * PI)
	if _posture_part > 0.0:
		closed = maxf(closed, _posture_now["eyes"] * _posture_part)
	# Now and then her eyes wander off to something, and when she turns they go there first.
	_next_gaze -= delta
	if _next_gaze <= 0.0:
		_next_gaze = randf_range(0.7, 3.2)
		_gaze_to = Vector2.ZERO if randf() < 0.55 else Vector2(randf_range(-0.9, 0.9), randf_range(-0.35, 0.45))
	var to := _gaze_to * (1.0 - _swing) + Vector2(clampf(turning * 0.25, -1.0, 1.0), clampf(_moved.y * 0.12, -0.8, 0.8) * _air)
	if _posture_part > 0.3 and _posture_now["gaze"] != null:
		to = _posture_now["gaze"]
	_gaze = _gaze.lerp(to.limit_length(1.0), 1.0 - exp(-20.0 * delta))
	_paint_face(maxf(closed, _joy), 1.0 if _joy > 0.0 else -1.0, _laughing)

	# Every few seconds one ear gives a little twitch. Running, both lie back.
	_next_twitch -= delta
	var back := 0.3 * _swing * smoothstep(5.0, 8.0, speed) + 0.25 * _air
	if _posture_part > 0.0 and _posture_now["ears"] > 0.0:
		var flap: float = sin(_time * 21.0) * 0.5 * _posture_now["ears"] * _posture_part
		_ear_l.rotation.x = flap
		_ear_r.rotation.x = -flap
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


## Tells the shader what her face does, when it has changed.
func _paint_face(shut: float, how: float, laugh: float) -> void:
	var lids := Vector4(shut, shut, how, 1.0 + 0.04 * laugh)
	if not lids.is_equal_approx(_told_lids):
		_told_lids = lids
		_face.set_shader_parameter(&"lids", lids)
	var mouth := Vector3(laugh, 1.0 + 0.12 * laugh, 0.0)
	if not mouth.is_equal_approx(_told_mouth):
		_told_mouth = mouth
		_face.set_shader_parameter(&"mouth", mouth)
	if _gaze.distance_squared_to(_told_gaze) > 0.0004:
		_told_gaze = _gaze
		_face.set_shader_parameter(&"gaze", _gaze)
	var brows := Vector2(laugh * 0.7, 0.0)
	if not brows.is_equal_approx(_told_brows):
		_told_brows = brows
		_face.set_shader_parameter(&"brows", brows)


func _move_loose_ends(delta: float) -> void:
	var drag := _moved * (0.35 if _sitting or _swimming else 1.0)
	var spin := 0.0
	if _trick_time >= 0.0:
		spin = sin(clampf(_trick_time / float(TRICKS[trick_name]), 0.0, 1.0) * PI)
	elif _cheer > 0.0:
		spin = 0.7 * sin(_cheer / CHEER_TIME * PI)
	var bounce := sin(_stride * 2.0) * _swing
	# When the head is shaken, the hair flies out.
	var shaken := clampf((absf(_head.rotation.y - _head_was) / maxf(delta, 0.001) - 1.5) * 0.16, 0.0, 1.0)
	_head_was = _head.rotation.y
	_shaken = lerpf(_shaken, shaken, 1.0 - exp(-12.0 * delta))
	for sway in _sways:
		sway.move(drag, maxf(spin, _shaken), bounce, delta)
	for sway: Sway in outfit_sways:
		sway.move(drag, spin, bounce, delta)
	_move_tail(drag, spin, delta)
	_move_skirt(drag, spin, bounce, delta)


## Her tail waves slowly by itself, faster when she is glad or runs; it streams behind her and lifts as she falls.
func _move_tail(drag: Vector3, spin: float, delta: float) -> void:
	if _tail == null:
		return
	var glad := maxf(clampf(_cheer * 3.0, 0.0, 1.0), _laughing * 0.6)
	if _posture_part > 0.0:
		glad = maxf(glad, _posture_now["tail"] * _posture_part)
	_wagging += delta * (2.1 + 5.0 * _swing + 9.0 * glad)
	var wide := 0.045 + 0.025 * _swing + 0.05 * glad
	_tail_paint.set_shader_parameter(&"wave", Vector2(wide, _wagging))
	var goal := Vector3(clampf(drag.z * 0.05, -0.2, 0.75) - clampf(drag.y * 0.05, -0.6, 0.35) + 0.25 * _sit, 0.0, clampf(drag.x * 0.05, -0.4, 0.4) + spin * 0.4)
	var under := outfit_on_back()
	_tail.rotation = _tail.rotation.lerp(goal, 1.0 - exp(-7.0 * delta))
	_tail.position = TAIL_UNDER if under else TAIL_AT


## (area vaatteet) A costume with a tail of its own hides hers.
func show_tail(on: bool) -> void:
	if _tail != null:
		_tail.visible = on


## Whether she carries something on her back that her tail must get out from under.
func outfit_on_back() -> bool:
	return _dressed != null and (_dressed.has("pack") or _dressed.has("back"))


## Her skirt hangs from six bones round the waist. Each trails behind when she moves, opens when she
## falls or spins, and never lets a leg through: the cloth lies over her knees when she sits.
func _move_skirt(drag: Vector3, spin: float, bounce: float, delta: float) -> void:
	if skirt.is_empty():
		return
	var light: float = skirt.get("light", 1.0)
	var opened := (clampf(-drag.y * 0.034, -0.07, 0.42) * _air + 0.34 * spin) * light + float(skirt.get("close", 0.0))
	var free := PackedFloat32Array()
	for k in HeroBody.SKIRT_TURNS.size():
		var out := _skirt_out[k]
		free.append(opened + (clampf(-(drag.x * out.x + drag.z * out.z) * 0.021, -0.14, 0.24) + bounce * 0.035 * (1.0 if k % 2 == 0 else -1.0)) * light)
	var goal := _lifted_off_legs(free)
	for k in goal.size():
		_skirt_going[k] += ((goal[k] - _skirt_at[k]) * 170.0 - _skirt_going[k] * 15.0) * delta
		_skirt_at[k] = clampf(_skirt_at[k] + _skirt_going[k] * delta, -0.35, 1.9)
		if goal[k] > free[k] and _skirt_at[k] < goal[k]:
			_skirt_at[k] = goal[k]
			_skirt_going[k] = maxf(_skirt_going[k], 0.0)


## Places down a leg that a skirt must go round: which joint they hang from (0 the hip, 1 the knee, 2 the ankle),
## how far below it, how far ahead of it, and how thick the leg or the shoe is there.
const LEG_PLACES := [[0, 0.075, 0.0, 0.056], [1, 0.0, 0.0, 0.052], [1, 0.045, 0.0, 0.049], [1, 0.09, 0.0, 0.047], [2, 0.0, 0.0, 0.044], [2, 0.026, 0.078, 0.042], [2, 0.036, -0.018, 0.036]]

const FIRST_TURN := -PI / 6.0  # (HeroBody.SKIRT_TURNS[0])
## Between its folds a skirt hangs this much closer to her than `rest` says, in radians.
const FOLDS := 0.05
const FALL_SOFT := 0.05  # (the same as in hero_worn.gdshader)

## How far each bone of the skirt must be lifted so that no leg comes through: `free` is how it would hang by itself.
func _lifted_off_legs(free: PackedFloat32Array) -> PackedFloat32Array:
	var long: float = skirt["long"]
	var rest: float = skirt["rest"]
	var falls: float = skirt.get("falls", 0.0)
	# What each place asks of the cloth in its own direction: [the bone before it, how much that bone and the next one
	# lift the cloth there, how much it must be lifted]. The weights are those of hero_rig.py.
	var asks: Array[Vector4] = []
	for side in 2:
		var joints: Array[Transform3D] = [(_leg_l if side == 0 else _leg_r).transform]
		joints.append(joints[0] * (_shin_l if side == 0 else _shin_r).transform)
		joints.append(joints[1] * (_foot_l if side == 0 else _foot_r).transform)
		for place: Array in LEG_PLACES:
			var at := joints[place[0]] * Vector3(0.0, -float(place[1]), -float(place[2]))
			var thick: float = place[3]
			var out := Vector2(at.x, at.z).length()
			var down := HeroBody.SKIRT_AT - at.y
			# Its two edges: a leg is wide, and there the cloth is lower than over the middle of it.
			var edge := asin(minf(0.75 * thick / maxf(out, 0.01), 0.7))
			var ahead := out * cos(edge) - HeroBody.SKIRT_WIDE
			var middle := sqrt(ahead * ahead + down * down)
			if middle < thick:
				continue
			# How far down the cloth it touches the leg: beyond the hem it does not matter.
			var far := sqrt(middle * middle - 0.64 * thick * thick)
			if far > long + 0.06:
				continue
			var ask := (atan2(ahead, down) + asin(0.8 * thick / middle) + FOLDS - rest) * (1.0 - smoothstep(long + 0.01, long + 0.06, far))
			if falls > 0.0 and far > falls - FALL_SOFT:
				# (There the cloth is lifted less than its bone: hero_worn.gdshader.)
				var over := minf(far - falls + FALL_SOFT, 2.0 * FALL_SOFT)
				ask *= far / (minf(far, falls + FALL_SOFT) - over * over / (4.0 * FALL_SOFT))
			if ask <= -0.3:
				continue
			var turn := atan2(at.x, -at.z) - FIRST_TURN
			for one in [turn - edge, turn + edge]:
				var place_of := fposmod(one, TAU) / (PI / 3.0)
				var part := fposmod(place_of, 1.0)
				asks.append(Vector4(floorf(place_of), smoothstep(0.0, 1.0, 1.0 - part) * cos(part * PI / 3.0), smoothstep(0.0, 1.0, part) * cos((1.0 - part) * PI / 3.0), ask))
	# All ask at once, and each bone does the most it is asked for: so both legs are treated alike. In three steps, for
	# what one leg lifts the other one need not lift again.
	var lifted := free.duplicate()
	for step: float in [0.6, 0.6, 1.0]:
		var before := lifted.duplicate()
		for ask in asks:
			var a := int(ask.x) % 6
			var b := (a + 1) % 6
			var short := ask.w - ask.y * before[a] - ask.z * before[b]
			if short > 0.0:
				short *= step / (ask.y * ask.y + ask.z * ask.z)
				lifted[a] = maxf(lifted[a], before[a] + short * ask.y)
				lifted[b] = maxf(lifted[b], before[b] + short * ask.z)
	return lifted


static var _skirt_out: Array[Vector3] = _round_waist(true)
static var _skirt_from: Array[Vector3] = _round_waist(false)


static func _round_waist(ways: bool) -> Array[Vector3]:
	var list: Array[Vector3] = []
	for k in HeroBody.SKIRT_TURNS.size():
		var a := deg_to_rad(HeroBody.SKIRT_TURNS[k])
		list.append(Vector3(sin(a), 0.0, -cos(a)) if ways else HeroBody.waist(k))
	return list


## Her bones do what her joints do.
func _move_bones(breath: float) -> void:
	var chest := BOY_CHEST if _boy else Vector3.ONE
	_bones.set_bone_pose(Bone.CHEST, Transform3D(Basis.from_scale(chest * Vector3(1.0 + breath * 0.6, 1.0, 1.0 + breath * 1.6)), HeroBody.CHEST))
	for side in 2:
		var arm := (_arm_l if side == 0 else _arm_r).transform
		_bones.set_bone_pose(Bone.ARM_L + side, arm)
		_bones.set_bone_pose(Bone.FORE_L + side, arm * (_fore_l if side == 0 else _fore_r).transform)
		var leg := (_leg_l if side == 0 else _leg_r).transform
		var shin := leg * (_shin_l if side == 0 else _shin_r).transform
		_bones.set_bone_pose(Bone.LEG_L + side, leg)
		_bones.set_bone_pose(Bone.SHIN_L + side, shin)
		_bones.set_bone_pose(Bone.FOOT_L + side, shin * (_foot_l if side == 0 else _foot_r).transform)
	if not skirt.is_empty():
		for k in _skirt_out.size():
			var out := _skirt_out[k]
			_bones.set_bone_pose(Bone.SKIRT + k, Transform3D(Basis(Vector3(-out.z, 0.0, out.x), _skirt_at[k]), _skirt_from[k]))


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


## A happy hop and spin with both arms up. (area vaatteet) In a whole costume she does what belongs to it.
func celebrate() -> void:
	if delight():
		return
	_cheer = CHEER_TIME


## (area vaatteet) If all the clothes of one costume are on (clothes_sets.gd) and she just stands there: what its wearer does, with
## a few stars. Says if there was something to do.
func delight() -> bool:
	var costume := Sets.whole(_dressed) if _dressed != null else ""
	if costume == "" or not on_floor or speed > 0.4 or _sitting or _swimming or on_bike or _posture.is_valid():
		return false
	pose_as(Sets.pose.bind(costume), 0.2)
	if is_inside_tree():
		Puffs.stars(self, global_position + global_basis.y * 0.75, global_basis.y.normalized())
	return true


## How long each thing lasts that react() can do, in seconds, and what is done for a new thing on each part.
const REACTIONS := {"wave": 1.7, "laugh": 1.3, "shoes": 1.9, "hair": 1.2, "tail": 2.0, "clothes": 1.8, "hat": 1.5, "face": 1.5, "ears": 1.3, "hands": 1.6, "back": 2.6}
const REACTS_TO := {"kind": "wave", "hair": "hair", "hair_color": "hair", "skin": "laugh", "eyes": "face", "brows": "face", "ears": "ears", "tail": "tail",
	"extra": "face", "own": "clothes", "dress": "clothes", "shirt": "clothes", "legs": "clothes", "jacket": "clothes", "head": "hat", "glasses": "face",
	"neck": "clothes", "necklace": "clothes", "hands": "hands", "socks": "shoes", "feet": "shoes", "back": "back", "pack": "back"}


## Shows that something new is liked, for a second or two: looks down at the shoes, shakes the hair, wags the tail ...
## `what` is a part of the look (look.gd), a part of the body that got a new garment (clothes.gd), or one of
## REACTIONS ("wave" and "laugh" are good by themselves). Gives back how long it takes. For somebody who stands
## still, on a page or before a mirror: it is a pose_as() that ends by itself.
func react(what: String) -> float:
	what = REACTS_TO.get(what, what)
	if not REACTIONS.has(what):
		return 0.0
	pose_as(_react.bind(what), 0.2)
	return REACTIONS[what]


func _react(t: float, _who: Node3D, what: String) -> Dictionary:
	var long: float = REACTIONS[what]
	if t > long - 0.2:
		pose_as()
	# In at the beginning, out at the end.
	var in_it := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(long - 0.35, long, t))
	var late := smoothstep(long * 0.55, long * 0.7, t)
	match what:
		"wave":
			var hand := sin(t * 12.0) * 0.32
			if _boy:
				# High up, on his toes.
				return {"pose": [0.0, 0.0, 0.0, 0.0, -0.2, 2.75, 0.35, 0.35 + hand, 0.3, 0.25, 0.08, 0.04], "up": 0.02 + absf(sin(t * 6.0)) * 0.025,
					"head": Vector3(0.08, 0.0, 0.06), "gaze": Vector2.ZERO, "laugh": true, "tail": 1.0}
			return {"pose": [0.0, 0.12, 0.0, 0.45, -0.15, 0.4, 0.3, 2.45 + hand, 0.3, 0.3, 0.0, 0.02], "up": 0.0,
				"head": Vector3(0.04, 0.0, 0.16), "gaze": Vector2.ZERO, "laugh": true, "tail": 1.0}
		"laugh":
			var shake := absf(sin(t * 10.0))
			return {"pose": [0.05, 0.05, 0.1, 0.1, 0.75, 0.75, -0.12, -0.12, 1.25, 1.25, 0.03, 0.05], "up": 0.022 * shake,
				"head": Vector3(0.16 - 0.06 * shake, 0.0, 0.05 * sin(t * 5.0)), "eyes": 1.0, "laugh": true, "tail": 1.0}
		"shoes":
			# First one foot is stretched out and looked at, then the other.
			var right := smoothstep(0.1, 0.35, t) * (1.0 - smoothstep(long * 0.42, long * 0.52, t))
			var left := smoothstep(long * 0.48, long * 0.6, t) * (1.0 - smoothstep(long - 0.4, long - 0.1, t))
			return {"pose": [0.52 * left - 0.06 * right, 0.52 * right - 0.06 * left, 0.02, 0.02, -0.3, -0.3, 0.55, 0.55, 0.25, 0.25, 0.03 + 0.05 * (left + right), 0.03],
				"up": -0.008, "head": Vector3(-0.42 * in_it, 0.24 * (left - right), 0.10 * (left - right)), "gaze": Vector2(0.3 * (left - right), -0.95), "laugh": late > 0.5, "tail": 0.6}
		"hair":
			var swing := sin(t * 14.0) * 0.55 * in_it
			return {"pose": [null, null, null, null, 0.1, 0.1, 0.42, 0.42, 0.4, 0.4, null, 0.0], "head": Vector3(-0.05, swing, sin(t * 14.0 + 0.7) * 0.12 * in_it),
				"eyes": 0.0 if t > long * 0.75 else 0.9, "laugh": true, "gaze": Vector2.ZERO}
		"tail":
			# Turns half away and looks back over the shoulder at it.
			return {"pose": [0.05, -0.05, 0.05, 0.1, -0.35, 0.1, 0.45, 0.4, 0.35, 0.4, 0.03, 0.0], "turn": Vector3(0.0, -1.75 * in_it, 0.0),
				"head": Vector3(-0.10, 1.0, 0.10) * in_it, "gaze": Vector2(0.75, -0.35) * in_it, "laugh": late > 0.3, "tail": 1.0}
		"clothes":
			# Turns this way and that, so that the skirt swings.
			return {"pose": [0.0, 0.0, 0.05, 0.05, -0.12, -0.12, 0.62, 0.62, 0.25, 0.25, 0.03, 0.02], "turn": Vector3(0.0, sin(t * 5.6) * 0.5 * in_it, 0.0),
				"head": Vector3(-0.36 * in_it * (1.0 - late), -sin(t * 5.6) * 0.2 * in_it, 0.0), "gaze": Vector2(0.0, -0.9 * (1.0 - late)), "laugh": late > 0.5, "tail": 0.7}
		"hat":
			return {"pose": [null, null, null, null, 2.45, 2.45, 0.55, 0.55, 0.75, 0.75, null, 0.02],
				"head": Vector3(0.10, 0.0, sin(t * 6.5) * 0.10) * in_it, "gaze": Vector2(0.0, 0.95), "laugh": late > 0.5}
		"face":
			# Leans nearer, blinks and tilts the head.
			return {"pose": [null, null, null, null, -0.35, -0.35, 0.25, 0.25, 0.3, 0.3, null, -0.14 * in_it], "head": Vector3(0.10, 0.0, sin(t * 4.2) * 0.17) * in_it,
				"gaze": Vector2.ZERO, "eyes": maxf(0.0, sin(t * 11.0)) if t > 0.25 and t < 0.85 else 0.0, "laugh": late > 0.5}
		"ears":
			return {"head": Vector3(0.0, 0.0, 0.12 * sin(t * 4.8)) * in_it, "ears": in_it, "gaze": Vector2(0.0, 0.7), "laugh": late > 0.5}
		"hands":
			# Holds them up and turns to one and the other.
			var look := sin(t * 4.4)
			return {"pose": [null, null, null, null, 1.35, 1.35, 0.16, 0.16, 0.75 + sin(t * 9.0) * 0.12, 0.75 - sin(t * 9.0) * 0.12, null, 0.02],
				"head": Vector3(-0.18, look * 0.16, 0.0) * in_it, "gaze": Vector2(look * 0.6, -0.5), "laugh": late > 0.5}
		"back":
			# Turns round to show what is there, looks back over the shoulder, and comes round again.
			var round_it := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(long - 0.7, long - 0.15, t))
			return {"pose": [0.08 * sin(t * 12.0) * (1.0 - in_it), -0.08 * sin(t * 12.0) * (1.0 - in_it), 0.05, 0.05, -0.1, -0.1, 0.4, 0.4, 0.3, 0.3, 0.02, 0.02],
				"turn": Vector3(0.0, 2.4 * round_it, 0.0), "head": Vector3(0.0, -1.05 * round_it, 0.0), "gaze": Vector2(-0.7 * round_it, 0.0), "laugh": true, "tail": 1.0}
	return {}


## Dresses her in exactly these clothes: part of her -> item id (see clothes.gd). Where there is
## nothing she has the clothes of her look underneath.
func set_outfit(wearing: Dictionary) -> void:
	if _dressed == wearing:
		return  # (this is asked whenever anything changes)
	_dressed = wearing.duplicate()
	if _bones != null:
		_put_on()


func _put_on() -> void:
	Outfit.dress(self, _dressed if _dressed != null else {})
	if _rod_back != null:
		# The rod hangs outside the jetpack; the baby monkey holds on over the rod.
		_rod_back.position.z = 0.28 if _dressed != null and _dressed.has("pack") else 0.135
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
		var paint := (node as GeometryInstance3D).material_override as ShaderMaterial
		if paint != null and paint.has_meta("own"):
			HeroBody.light_up(paint, _glow > 0.5, _glow_tint)
		elif paint != null and _glow > 0.5:
			node.set_meta("plain", paint)
			node.material_override = HeroBody.shining(paint, _glow_tint) if paint.shader in [HeroBody.WORN, HeroBody.HAIR, Clay.SHADER] else Mat.shine(paint, _glow_tint)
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


## (kalastus) The rod in her hand hangs on this, with her hand at its origin and the rod
## along +Y. fishing_poses.gd turns it, and tells where its tip is when it bends.
func rod_hand() -> Node3D:
	return _rod_hand


func set_rod_tip(at: Vector3) -> void:
	_rod_tip.position = at


func _update_rods() -> void:
	_rod_hand.visible = _has_rod and _holding
	_held_r.visible = not _holding and _own_thing == null  # (that hand has the rod now)
	_held_l.visible = _own_thing == null
	_rod_back.visible = _has_rod and not _holding


## Something that hangs from her and swings on a spring: a bunch of hair, the
## end of a ribbon or of a scarf. With a `paint` of the hair's shader its tip follows a
## little later than its root, so that it bends.
class Sway:
	var node: Node3D
	var _side: float  # -1 hangs on her left, 1 on her right, 0 in the middle
	var _loose: float  # how far it swings
	var _rest: Vector3
	var _paint: ShaderMaterial
	var _at := Vector2.ZERO
	var _going := Vector2.ZERO
	var _tip := Vector2.ZERO
	var _tip_going := Vector2.ZERO
	var _told := Vector2.ZERO

	func _init(what: Node3D, side: float, loose: float, paint: ShaderMaterial = null) -> void:
		node = what
		_side = side
		_loose = loose
		_rest = what.rotation
		_paint = paint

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
		if _paint == null:
			node.rotation = _rest + Vector3(_at.x, 0.0, _at.y)
			return
		_tip_going += ((_at - _tip) * 95.0 - _tip_going * 7.0) * delta
		_tip += _tip_going * delta
		node.rotation = _rest + Vector3(_at.x, 0.0, _at.y) * 0.72
		var bend := _tip * 0.75
		if bend.distance_squared_to(_told) > 0.00002:
			_told = bend
			# (The model on her left side is a mirror picture.)
			_paint.set_shader_parameter(&"bend", Vector2(bend.x, -bend.y if _side < 0.0 else bend.y))
