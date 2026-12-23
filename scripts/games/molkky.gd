extends Node3D
## Mölkky on the meadow: twelve numbered pegs of birch, a throwing stick and the cat Keila, who
## always throws first, so that everybody sees how it goes. She turns with the stick, holds □
## (her arm goes back, and dots on the grass tell how far it will fly) and lets go. One peg down
## gives its number, several give as many as there are; the pegs are stood up where they fell. The
## first game goes to 25, the others to exactly 50, and over it one falls back to 25.
## Two wooden cats climb the board beside the field and ring the bell at its top.
##
## Places are metres on a patch (patch.gd): x to the right, minus y ahead, the line at y = 2.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Clay := preload("res://scripts/clay.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Props := preload("res://scripts/props.gd")
const Style := preload("res://scripts/ui_style.gd")
const Patch := preload("res://scripts/games/patch.gd")
const Stones := preload("res://scripts/games/stones.gd")
const Stance := preload("res://scripts/games/stance.gd")
const Spot := preload("res://scripts/games/spot.gd")
const FieldCat := preload("res://scripts/games/field_cat.gd")
const Noises := preload("res://scripts/games/noises.gd")
const Confetti := preload("res://scripts/games/confetti.gd")
const ScorePop := preload("res://scripts/games/score_pop.gd")

## The middle of the pegs, and the places behind the line.
const PEGS := Vector2(0.0, -0.85)
const HERS := Vector2(0.42, 2.42)
const KEILAS := Vector2(-0.42, 2.42)
const WAITS := Vector2(-1.55, 1.75)
const BOARD := Vector2(1.85, -1.15)
## How they stand at the beginning, as in the real game: from the nearest row to the furthest.
const ROWS := [[1, 2], [3, 10, 4], [5, 11, 12, 6], [7, 9, 8]]
const APART := 0.200
const GRAVITY := 11.0
const PEG_RADIUS := 0.082
const LAYER := 32
## The arm is as far back as it goes after this many seconds.
const LONGEST := 1.25
## Where the stick comes down, in metres ahead of the line she stands on.
## (A quick tap already reaches the first pegs; the arm grows slowly at first, where most of them stand.)
const NEAREST := 2.75
const FURTHEST := 4.9
const RISE := 0.36     # radians
const GOES := 0.13     # from letting go of the button until the stick leaves the hand
const WON := 6
const PLAYED := 3

## Set before it is added.
var world
var games

var ground: Patch
var keila: FieldCat
var stance: Stance
## "rest", "keila", "hers", "flies", "count", "rise", "over"
var phase := "rest"
var goal := 25
var hers := 0
var keilas := 0
var pegs: Array[RigidBody3D] = []
var stick: RigidBody3D
var charge := -1.0

var _t := 0.0
var _turn_of_her := false
var _swing := -1.0
var _much := 0.0
var _aim_off := 0.0
var _down: Array[int] = []
var _counted := 0
var _points := 0
var _landed := -1.0
var _last_knock := 0.0
var _risen: Array = []          # [peg, from, to, begins after] while they stand up
var _climbs := [0.0, 0.0]       # how high the wooden cats are, 0 to 1
var _climbers: Array[Node3D] = []
var _slates: Array[Label3D] = []
var _dots: MultiMeshInstance3D
var _hopper: RigidBody3D
var _hopper_at := Transform3D.IDENTITY
var _ring: MeshInstance3D        # round the peg that would win her the game
var _near := false
var _greeted := -100.0
var _knocked := -1.0
var _keila_throw := {}
var _shot := Transform3D.IDENTITY
var _shot_wanted := Transform3D.IDENTITY
var _rolls := 0
var _said := {}


func _ready() -> void:
	ground = Patch.new()
	ground.name = "MolkkyGround"
	var middle: Vector3 = world.around(world.MEADOW_AT, Vector2(6.5, 2.5))
	ground.lay(world, middle, world.around(world.MEADOW_AT, Vector2(12.5, 2.5)))
	add_child(ground)
	ground.mow(Vector2(1.75, 3.3), Pal.LAWN, Pal.LAWN_PATCH, Vector2(0.0, -0.4))
	ground.keep(Vector2(0.0, -0.3), Vector2(1.9, 3.6))
	_build_things()
	_build_pegs()
	_build_cat()
	stance = Stance.new()
	stance.world = world
	stance.widest = 0.40
	stance.pressed.connect(_draw_back)
	stance.gone.connect(_leave)
	add_child(stance)
	var spot := Spot.new()
	spot.line = "[E]  Pelaa mölkkyä"
	spot.near = 1.9
	spot.may = func() -> bool: return phase == "rest"
	spot.used.connect(begin)
	ground.add_child(spot)
	spot.position = ground.spot(Vector2(0.1, 2.3), 0.4)
	world.horizon.watch(self, middle, 4.5, 2.2, true)


# ------------------------------------------------------------ what stands there

func _build_things() -> void:
	var line := Node3D.new()
	Clay.still(line, "game_throw_line")
	ground.stand_at(line, Vector2(0.0, 1.98), Vector2(0.0, -4.0))
	_solid(line, Vector3(0.0, 0.1, 0.0), Vector3(1.6, 0.2, 0.14))
	var board := Node3D.new()
	Clay.still(board, "game_climb_board")
	ground.stand_at(board, BOARD, Vector2(0.8, 3.6))
	_solid(board, Vector3(0.0, 0.9, 0.03), Vector3(0.80, 1.8, 0.16))
	for k in 2:
		var cat := Node3D.new()
		Clay.still(cat, "game_climber", {} if k == 0 else {"coat": Pal.LEAF, "fur": Cast.NAMED["Keila"]["fur"]})
		cat.scale = Vector3.ONE * 1.45
		board.add_child(cat)
		_climbers.append(cat)
		var slate := Label3D.new()
		slate.font = Style.NAME
		slate.font_size = 80
		slate.pixel_size = 0.0021
		slate.modulate = Pal.WHITE[0]
		slate.outline_size = 0
		slate.position = Vector3(-0.17 if k == 0 else 0.17, 0.375, -0.040)
		slate.rotation.y = PI
		slate.double_sided = false
		board.add_child(slate)
		_slates.append(slate)
	_show_score()
	# A log at the far end stops what flies too far, and somewhere to sit and watch.
	var far := Node3D.new()
	Clay.still(far, "log_mossy")
	ground.stand_at(far, Vector2(0.2, -4.25), Vector2(4.0, -4.35))
	_solid(far, Vector3(0.0, 0.18, 0.0), Vector3(0.5, 0.36, 2.6))
	ground.stand_at(Props.make("bench:log"), Vector2(-2.35, 0.2), Vector2(0.4, -0.9))
	ground.stand_at(Props.make("thermos"), Vector2(-2.0, 2.35), Vector2(0.0, 0.0))
	ground.stand_at(Props.make("cup"), Vector2(-1.86, 2.18), Vector2(3.0, 0.0))
	# Dots on the grass: how far it will fly.
	var dot := CylinderMesh.new()
	dot.top_radius = 0.042
	dot.bottom_radius = 0.042
	dot.height = 0.006
	dot.radial_segments = 10
	dot.rings = 0
	_dots = MultiMeshInstance3D.new()
	_dots.multimesh = MultiMesh.new()
	_dots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_dots.multimesh.mesh = dot
	_dots.multimesh.instance_count = 12
	_dots.material_override = Mat.glow(Pal.WHITE[0])
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dots.visible = false
	add_child(_dots)
	_ring = MeshInstance3D.new()
	_ring.mesh = Stones._ring_mesh(0.74)
	_ring.material_override = Mat.glow(Pal.LEMON)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


func _solid(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)
	parent.add_child(body)


func _build_pegs() -> void:
	var shape := CylinderShape3D.new()
	shape.radius = PEG_RADIUS
	shape.height = 0.40
	var wood := PhysicsMaterial.new()
	wood.friction = 0.42
	wood.bounce = 0.18
	for number in range(1, 13):
		var peg := _body("game_skittle_%d" % number, shape, Vector3(0.0, 0.20, 0.0), wood)
		peg.mass = 0.12
		peg.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		peg.center_of_mass = Vector3(0.0, 0.19, 0.0)
		peg.set_meta("number", number)
		pegs.append(peg)
	_set_up()
	var billet := CylinderShape3D.new()
	billet.radius = 0.060
	billet.height = 0.38
	stick = _body("game_stick", billet, Vector3.ZERO, wood)
	(stick.get_child(1) as Node3D).rotation.z = PI * 0.5
	stick.mass = 1.3
	_lay_stick()


func _body(model: String, shape: Shape3D, at: Vector3, wood: PhysicsMaterial) -> RigidBody3D:
	var body := RigidBody3D.new()
	Clay.still(body, model)
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.position = at
	body.add_child(solid)
	body.gravity_scale = 0.0
	body.collision_layer = 0
	body.collision_mask = 0
	body.freeze = true
	body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	body.physics_material_override = wood
	body.linear_damp = 0.08
	body.angular_damp = 0.8
	body.contact_monitor = true
	body.max_contacts_reported = 4
	body.continuous_cd = true
	body.body_entered.connect(_hit.bind(body))
	add_child(body)
	return body


## Their places at the beginning of a game.
func _first_places() -> Dictionary:
	var all := {}
	for r in ROWS.size():
		var row: Array = ROWS[r]
		for k in row.size():
			all[row[k]] = PEGS + Vector2((k - (row.size() - 1) * 0.5) * APART, (1.5 - r) * APART * 0.94)
	return all


func _set_up() -> void:
	var places := _first_places()
	for peg in pegs:
		peg.global_transform = _upright(places[peg.get_meta("number")])


func _upright(at: Vector2) -> Transform3D:
	return ground.frame(at, Vector2(at.x * 0.4, 6.0), -0.004)


## The stick waits on the beam.
func _lay_stick() -> void:
	stick.freeze = true
	stick.visible = true
	stick.global_transform = ground.frame(Vector2(-0.05, 1.98), Vector2(0.0, -4.0), 0.222)


func _build_cat() -> void:
	keila = FieldCat.new()
	keila.size = 1.12
	keila.at = WAITS
	keila.way = Vector2(1.0, 0.4).normalized()
	Cast.dress(keila, Cast.named("Keila"))
	keila.name = "Keila"
	keila.voice = "Keila"
	keila.ground = ground
	keila.sitting = true
	keila.watching = true
	keila.always = true
	add_child(keila)
	keila.settle(0.016)


# ------------------------------------------------------------ the game

func begin() -> void:
	if phase != "rest":
		return
	goal = 50 if games.noted("molkky", "won") > 1 else 25
	hers = 0
	keilas = 0
	_rolls = 0
	_show_score()
	_wake(false)
	_set_up()
	stance.start(ground.frame(HERS, Vector2(0.1, -2.6)))
	world.player.girl.pose_as(_stand, 0.2)
	_shot = world.player.rig.camera.global_transform
	_shot_wanted = _behind(false)
	world.player.rig.show_from(_film, 0.7)
	_next(false)


## Her turn, or Keila's.
func _next(her: bool) -> void:
	_turn_of_her = her
	_shot_wanted = _behind(her)
	stick.visible = false
	_landed = -1.0
	stance.may_turn = her
	if her:
		_go("hers")
		charge = -1.0
		_swing = -1.0
		stance.line = "[E]  Heitä"
		world.player.girl.hold_thing(_stick_in_hand())
	else:
		_go("keila")
		stance.line = ""
		_aim_keila()


func _go(what: String) -> void:
	phase = what
	_t = 0.0


## She has gone away in the middle of it.
func _leave() -> void:
	if phase == "over":
		return
	_tidy()


func _tidy() -> void:
	_go("rest")
	stance.stop()
	_dots.visible = false
	charge = -1.0
	_swing = -1.0
	_wake(false)
	keila.give(null)
	keila.play("", 0.2)
	_lay_stick()
	_rise_all(true)


func _stick_in_hand() -> Node3D:
	var node := Node3D.new()
	var model := Clay.still(node, "game_stick")
	# It is held at one end, and hangs down from the hand.
	model.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), PI * 0.5), Vector3(0.0, -0.10, 0.0))
	return node


# ------------------------------------------------------------ every step

func _physics_process(delta: float) -> void:
	_t += delta
	var player: CharacterBody3D = world.player
	var away := player.global_position.distance_to(ground.spot(Vector2.ZERO))
	_pull(delta)
	_ring_the_winner()
	match phase:
		"rest": _rest(delta, away)
		"keila": _keila_throws(delta)
		"hers": _she_throws(delta)
		"flies": _wait_for_pegs(delta)
		"count": _count(delta)
		"rise": _wait_to_stand(delta)
		"over": _celebrate(delta)
	if phase != "rest" and phase != "keila":
		if keila.come(WAITS, 2.2, delta, 0.08):
			keila.linger(delta, PEGS if phase in ["flies", "count"] else HERS, 0.8)
	keila.watch_point = player.global_position + player.global_position.normalized() * 0.8 if phase in ["rest", "hers", "over"] else ground.spot(PEGS, 0.2)
	keila.settle(delta)
	_stand_up(delta)


func _rest(delta: float, away: float) -> void:
	if keila.come(WAITS, 1.6, delta, 0.08):
		keila.linger(delta, HERS + Vector2(0.0, 1.0), 0.5)
	if away < 6.5 and not _near and Time.get_ticks_msec() * 0.001 - _greeted > 25.0 and keila.sitting:
		_greeted = Time.get_ticks_msec() * 0.001
		keila.play("wave", 0.2)
	_near = away < 6.5
	# She runs into the pegs: over they go, and up they come again.
	if away < 5.0 and _risen.is_empty():
		var player: CharacterBody3D = world.player
		if _knocked < 0.0 and player.is_on_floor() and player.velocity.length() > 1.0:
			for peg in pegs:
				if peg.global_position.distance_to(player.global_position) < 0.36:
					_knocked = 0.0
					_wake(true)
					break
		if _knocked >= 0.0:
			_knocked += delta
			var up := player.global_position.normalized()
			for peg in pegs:
				var off := peg.global_position - player.global_position
				off -= up * off.dot(up)
				if off.length() < 0.36 and player.velocity.length() > 0.6:
					peg.apply_impulse((off.normalized() * 0.5 + player.velocity.normalized()) * 0.10 * player.velocity.length() * delta * 8.0, up * 0.22)
			if _knocked > 1.8:
				_knocked = -1.0
				_wake(false)
				_rise_all(true)


## All that can fall is pulled down, since the planet is round.
func _pull(_delta: float) -> void:
	for body: RigidBody3D in pegs + [stick]:
		if not body.freeze:
			body.apply_central_force(-body.global_position.normalized() * GRAVITY * body.mass)


## The pegs and the stick begin to obey the laws of nature, or stand still again.
func _wake(on: bool) -> void:
	for peg in pegs:
		peg.collision_layer = LAYER if on else 0
		peg.collision_mask = (1 | 4 | LAYER) if on else 0
		peg.freeze = not on
		if on:
			peg.linear_velocity = Vector3.ZERO
			peg.angular_velocity = Vector3.ZERO
			peg.sleeping = true


func _hit(other: Node, body: RigidBody3D) -> void:
	var speed := body.linear_velocity.length()
	if body == stick and _landed < 0.0:
		_landed = 0.0
	var now := Time.get_ticks_msec() * 0.001
	if speed < 0.5 or now - _last_knock < 0.035:
		return
	_last_knock = now
	var db := clampf(-17.0 + speed * 3.2, -16.0, -2.0)
	if other is RigidBody3D:
		Noises.at(world, body.global_position, "skittle_low" if body == stick or other == stick else "skittle", db, randf_range(0.90, 1.12))
	elif body == stick or speed > 1.0:
		Noises.at(world, body.global_position, "skittle_down", db - 2.0, randf_range(0.85, 1.1))


# ------------------------------------------------------------ throwing

## Lets the stick fly from `from`, so that it comes down `far` metres ahead along `way`.
func _throw(from: Vector3, way: Vector3, far: float) -> void:
	var up := from.normalized()
	way = (way - up * way.dot(up)).normalized()
	var high := maxf(0.1, from.length() - float(world.planet.height(up)))
	var speed := sqrt(GRAVITY * far * far / (2.0 * cos(RISE) * cos(RISE) * (high + far * tan(RISE))))
	stick.visible = true
	stick.freeze = false
	stick.collision_layer = LAYER
	stick.collision_mask = 1 | 4 | LAYER
	stick.global_transform = Transform3D(Basis(way.cross(up), up, -way).rotated(up, randf_range(-0.25, 0.25)), from)
	stick.linear_velocity = way * cos(RISE) * speed + up * sin(RISE) * speed
	stick.angular_velocity = way.cross(up) * -9.0 + up * randf_range(-0.8, 0.8)
	_go("flies")
	_ring_the_winner()
	_wake(true)
	_landed = -1.0
	_rolls += 1
	stance.line = ""
	Noises.at(world, from, "swish", -9.0, randf_range(0.9, 1.0))


func _draw_back() -> void:
	if phase == "hers" and charge < 0.0 and _swing < 0.0:
		charge = 0.0


func _she_throws(delta: float) -> void:
	if charge >= 0.0:
		charge += delta
		_much = _strength(charge)
		if charge > 0.10 and not Input.is_action_pressed("interact"):
			charge = -1.0
			_swing = 0.0
			Noises.play("swish", -14.0, 1.2)
	elif _swing >= 0.0:
		_swing += delta
		if _swing >= GOES:
			var player: CharacterBody3D = world.player
			player.girl.hold_thing(null)
			var out := player.global_position.normalized()
			var way := stance.ahead()
			var far := _far(_much)
			if games.count("molkky", "throws") <= 2:
				# The very first throws of her life hit, however long she held the button.
				far = lerpf(far, HERS.distance_to(PEGS), 0.75)
			var hand := player.global_position + out * 0.52 + way * 0.34 + way.cross(out) * 0.13
			var helped := _help(way, far, player.global_position)
			_throw(hand, helped[0], helped[1] - 0.34)
			_dots.visible = false
			return
	_draw_dots()


## Up to the furthest in a second, and slowly back and forth after that.
func _strength(held: float) -> float:
	var t := (held - 0.08) / LONGEST
	return clampf(t if t < 1.0 else 1.0 - 0.35 * absf(sin((t - 1.0) * 1.6)), 0.0, 1.0)


## The peg that brings her to exactly 50, or null when she is not near it yet.
func _winner() -> RigidBody3D:
	var need := goal - hers
	return pegs[need - 1] if goal == 50 and need >= 1 and need <= 12 else null


## It hops among the others, and a ring lies round its foot: everybody sees which one she needs.
func _ring_the_winner() -> void:
	var peg := _winner() if phase == "hers" and _risen.is_empty() else null
	_ring.visible = peg != null
	if peg != _hopper:
		if _hopper != null and _hopper.freeze:
			_hopper.global_transform = _hopper_at
		_hopper = peg
		if peg != null:
			_hopper_at = peg.global_transform
	if peg != null:
		var hop := fmod(_t, 1.15)
		var k := clampf(hop / 0.42, 0.0, 1.0)
		var up := _hopper_at.basis.y.normalized()
		peg.global_transform = Transform3D(_hopper_at.basis.rotated(up, 0.5 * sin(PI * k)).rotated(_hopper_at.basis.x.normalized(), 0.14 * sin(TAU * k) * (1.0 - k)), _hopper_at.origin + up * 0.20 * sin(PI * k))
		if hop < 1.0 / 60.0 and _t > 0.5:
			Noises.at(world, peg.global_position, "skittle_down", -15.0, 1.5)
		var at := ground.where(_hopper_at.origin)
		_ring.global_transform = ground.frame(at, at + Vector2(0.0, 1.0), 0.03).scaled_local(Vector3.ONE * (0.185 + 0.03 * sin(_t * 5.0)))


## A throw that nearly goes to that peg goes a little nearer to it.
func _help(way: Vector3, far: float, from: Vector3) -> Array:
	var peg := _winner()
	if peg == null:
		return [way, far]
	var up := from.normalized()
	var to := peg.global_position - from
	to -= up * to.dot(up)
	if absf(way.angle_to(to)) > 0.13:
		return [way, far]
	return [way.slerp(to.normalized(), 0.6), lerpf(far, to.length(), 0.5) if absf(far - to.length()) < 0.6 else far]


static func _far(much: float) -> float:
	return lerpf(NEAREST, FURTHEST, pow(much, 1.6))


func _draw_dots() -> void:
	_dots.visible = true
	var player: CharacterBody3D = world.player
	var way2 := ground.flat(player.global_position, stance.ahead())
	var ahead := Vector2(way2.x, way2.z).normalized()
	var from := HERS + ahead.orthogonal() * -0.13
	var far := _far(_much) if charge >= 0.0 or _swing >= 0.0 else NEAREST
	var many := _dots.multimesh.instance_count
	for k in many:
		var t := float(k + 1) / many
		var last := k == many - 1
		var at := from + ahead * lerpf(0.75, far, t)
		var frame := ground.frame(at, at + ahead, 0.024)
		var size := 2.1 + 0.35 * sin(_t * 7.0) if last else lerpf(0.55, 1.0, t)
		_dots.multimesh.set_instance_transform(k, frame.scaled_local(Vector3(size, 1.0, size)))


# ------------------------------------------------------------ how she stands

static func _ease(t: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - from) / (to - from), 0.0, 1.0))


## She stands behind the line; the arm with the stick swings back, and then through.
func _stand(t: float, _girl: Node3D) -> Dictionary:
	var breath := sin(t * 2.2) * 0.02
	if phase == "hers" and (charge >= 0.0 or _swing >= 0.0):
		var back := _much if charge < 0.0 else _much * _ease(charge, 0.0, 0.16)
		var arm := -0.25 - 1.55 * back
		var lean := -0.08 - 0.32 * back
		var bend := 0.10 + 0.26 * back
		var other := 0.35 + 0.65 * back
		if _swing >= 0.0:
			var through := _ease(_swing, 0.0, GOES + 0.05)
			arm = lerpf(arm, 1.35, through)
			lean = lerpf(lean, -0.06, through)
			bend = lerpf(bend, 0.12, through)
			other = lerpf(other, -0.5, through)
		return {"pose": [0.30 + bend * 0.5, -0.32 - bend * 0.2, bend, 0.18 + bend * 0.7, other, arm, 0.45, 0.10, 0.45, 0.08, 0.02, lean], "up": -0.030 - 0.035 * bend,
				"head": Vector3(-lean * 0.6, 0.0, 0.0)}
	if phase == "flies":
		# After the throw: up on her toes, looking after it.
		var s := _ease(_t, 0.0, 0.18)
		var home := _ease(_t, 0.5, 1.0)
		if _turn_of_her:
			return {"pose": [lerpf(0.34, 0.05, home), lerpf(-0.42, -0.05, home), 0.1, lerpf(0.4, 0.05, home), lerpf(-0.5, 0.3, home), lerpf(lerpf(1.35, 2.25, s), 0.5, home), 0.35, lerpf(0.12, 0.3, home), 0.4, lerpf(0.05, 0.9, home), 0.02, lerpf(-0.06, 0.06, home)],
					"up": 0.012 * s * (1.0 - home), "head": Vector3(0.0, 0.0, 0.0)}
	return {"pose": [0.03, -0.03, 0.03, 0.03, 0.05 + breath, 0.05 - breath, 0.22, 0.22, 0.18, 0.18, 0.05, 0.02], "up": breath * 0.1}


# ------------------------------------------------------------ Keila

## What Keila tries: a peg, or the middle of them, and never too well.
func _aim_keila() -> void:
	var target := PEGS
	var need := goal - keilas
	var standing := pegs.duplicate()
	standing.shuffle()
	var peg: RigidBody3D = standing[0]
	for one: RigidBody3D in standing:
		if one.get_meta("number") == need:
			peg = one
	if _rolls > 1 or need <= 12:
		target = ground.where(peg.global_position)
	var won: float = games.noted("molkky", "won")
	var off := lerpf(0.42, 0.28, minf(won - 1.0, 8.0) / 8.0) if won > 0.0 else 0.62
	# She is kind: she does not run away from a child, and seldom ends the game herself.
	if keilas > hers + 2 or need <= 12 and hers < goal * 0.75 and randf() < 0.8:
		off = 0.80
	elif _rolls > 30:
		off = 0.12  # (it has gone on for long: somebody should win)
	# Ahead of a child her throws have a way of flying over everything.
	if keilas > hers + 1 and _rolls <= 30 and randf() < 0.7:
		target += Vector2(randf_range(-0.3, 0.3), -1.7)
		off = 0.2
	# And the throw that would end it goes past, until the child has had her own turns at it.
	elif need <= 12 and _rolls <= 30 and hers < goal and randf() < (0.95 if hers < goal - 12 else 0.6):
		target += Vector2(1.5 if randf() < 0.5 else -1.5, -0.4)
		off = 0.2
	_keila_throw = {"to": target + Vector2(randfn(0.0, off), randfn(0.0, off * 1.3)), "gone": false}


func _keila_throws(delta: float) -> void:
	if _t < 0.05:
		keila.sitting = false
	if not _keila_throw.get("ready", false):
		if keila.come(KEILAS, 2.6, delta, 0.07):
			keila.stay(delta)
			if keila.face(_keila_throw["to"], delta):
				_keila_throw["ready"] = true
				_t = 0.0
				keila.drawn = 0.0
				keila.give(_stick_in_paw())
				keila.play("aim", 0.22)
		return
	keila.stay(delta)
	keila.face(_keila_throw["to"], delta)
	if keila.playing == "aim":
		keila.drawn = _ease(_t, 0.25, 0.95)
		if _t > 1.12:
			keila.play("swing", 0.05)
			_t = 0.0
	elif _t >= 0.15:
		keila.give(null)
		var from := keila.global_position + keila.global_position.normalized() * 0.34
		var to: Vector3 = ground.spot(_keila_throw["to"])
		var way := to - from
		var up := from.normalized()
		var far := (way - up * way.dot(up)).length()
		_throw(from + (way - up * way.dot(up)).normalized() * 0.22, way, maxf(1.2, far - 0.50))


func _stick_in_paw() -> Node3D:
	var node := Node3D.new()
	var model := Clay.still(node, "game_stick")
	model.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), PI * 0.5), Vector3(0.0, -0.09, 0.0))
	return node


# ------------------------------------------------------------ what fell

func _wait_for_pegs(delta: float) -> void:
	if _landed >= 0.0:
		_landed += delta
	if _landed > 0.05 or _t > 0.75:
		_shot_wanted = _close()
	var still := true
	for body: RigidBody3D in pegs + [stick]:
		if not body.sleeping and (body.linear_velocity.length() > 0.30 or body.angular_velocity.length() > 1.6):
			still = false
			break
	if (_landed > 0.75 and still) or _landed > 2.1 or _t > 3.6:
		_wake(false)
		_down.clear()
		for peg in pegs:
			if peg.global_basis.y.normalized().dot(peg.global_position.normalized()) < 0.80:
				_down.append(peg.get_meta("number"))
		_down.sort()
		_points = _down[0] if _down.size() == 1 else _down.size()
		_counted = 0
		_go("count")


func _count(_delta: float) -> void:
	if _down.is_empty():
		if _t > 0.25 and _counted == 0:
			_counted = 1
			Noises.at(world, ground.spot(PEGS), "mallet", -12.0, 0.5)
		if _t > 0.6:
			_score()
		return
	if _down.size() == 1:
		if _counted == 0:
			_counted = 1
			ScorePop.show_at(self, pegs[_down[0] - 1].global_position + ground.middle * 0.18, str(_points), 1.5)
			Noises.play("mallet", -5.0, 1.0)
			Sfx.play("sparkle", -14.0, 1.2)
		if _t > 0.95:
			_score()
		return
	# One after the other: one, two, three ...
	var step := 0.17
	while _counted < _down.size() and _t > _counted * step:
		var peg := pegs[_down[_counted] - 1]
		_counted += 1
		ScorePop.show_at(self, peg.global_position + ground.middle * 0.12, str(_counted), 0.85 if _counted < _down.size() else 1.4, 0.5)
		Noises.play("mallet", -7.0, pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26][mini(_counted - 1, 11)] / 12.0))
	if _t > _down.size() * step + 0.75:
		_score()


func _score() -> void:
	var now := (hers if _turn_of_her else keilas) + _points
	var fell := false
	if now > goal:
		if goal == 50:
			now = 25
			fell = true
		else:
			now = goal
	if _turn_of_her:
		hers = now
	else:
		keilas = now
	_show_score()
	if fell:
		Noises.play("mallet", -8.0, 0.6)
	if _turn_of_her and _points >= 7 and not _said.has("good"):
		_said["good"] = true
		keila.say("Hieno heitto!", 1.8)
	elif _turn_of_her and _points >= 5:
		keila.play("clap", 0.15)
	if now == goal:
		_finish()
		return
	_shot_wanted = _behind(not _turn_of_her)
	stick.visible = false
	Puffs.one(self, stick.global_position, stick.global_position.normalized() * 0.2, 0.08)
	stick.freeze = true
	_rise_all(false)
	_go("rise")


## Those that lie are stood up where they fell (or all go home, when the game is over).
func _rise_all(home: bool) -> void:
	_risen.clear()
	var places := _first_places()
	var taken: Array[Vector2] = []
	var lying: Array[RigidBody3D] = []
	for peg in pegs:
		var at := ground.where(peg.global_position)
		var straight := peg.global_basis.y.normalized().dot(peg.global_position.normalized()) > 0.985
		if not home and straight and absf(at.x) < 1.35:
			taken.append(at)
		else:
			lying.append(peg)
	for peg in lying:
		var at: Vector2 = places[peg.get_meta("number")]
		if not home:
			# The foot of a peg that lies, and not too near to another.
			at = ground.where(peg.global_transform * Vector3(0.0, 0.10, 0.0))
			at = Vector2(clampf(at.x, -1.25, 1.25), clampf(at.y, -3.1, 0.35))
			for turn in 8:
				var free := true
				for other in taken:
					var off := at - other
					if off.length() < 0.195:
						at = other + (off.normalized() if off.length() > 0.01 else Vector2.RIGHT.rotated(turn)) * 0.200
						free = false
				if free:
					break
			taken.append(at)
		var to := _upright(at)
		if peg.global_transform.origin.distance_to(to.origin) > 0.004 or peg.global_basis.y.dot(to.basis.y) < 0.999:
			_risen.append([peg, peg.global_transform, to, _risen.size() * 0.045])
	_rise_time = 0.0


var _rise_time := 0.0


func _stand_up(delta: float) -> void:
	if _risen.is_empty():
		return
	_rise_time += delta
	var done := true
	for one: Array in _risen:
		var peg: RigidBody3D = one[0]
		var k := clampf((_rise_time - float(one[3])) / 0.34, 0.0, 1.0)
		if k < 1.0:
			done = false
		elif not one.size() > 4:
			one.append(true)
			Noises.at(world, peg.global_position, "skittle_down", -15.0, randf_range(1.2, 1.5))
		var from: Transform3D = one[1]
		var to: Transform3D = one[2]
		var e := smoothstep(0.0, 1.0, k)
		var frame := Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), _ease_over(k))), from.origin.lerp(to.origin, e))
		frame.origin += to.basis.y * 0.24 * sin(PI * k) * (1.0 if from.origin.distance_to(to.origin) > 0.03 or from.basis.y.dot(to.basis.y) < 0.9 else 0.2)
		peg.global_transform = frame
	if done:
		_risen.clear()


static func _ease_over(k: float) -> float:
	var s := k - 1.0
	return 1.0 + 2.4 * s * s * s + 1.4 * s * s


func _wait_to_stand(_delta: float) -> void:
	if _risen.is_empty() and _t > 0.55:
		_next(not _turn_of_her)


# ------------------------------------------------------------ the end

func _finish() -> void:
	_go("over")
	_rolls = 0
	_said.clear()
	stance.may_turn = false
	stance.line = ""
	games.count("molkky", "games")
	_shot_wanted = _look(ground.spot(Vector2(0.75, 0.75), 1.15), ground.spot(BOARD, 1.0))


func _celebrate(_delta: float) -> void:
	var before := _t - get_physics_process_delta_time()
	var won := hers >= goal
	var player: CharacterBody3D = world.player
	if before < 0.9 and _t >= 0.9:
		Sfx.play("bell", -4.0, 1.3)
	if before < 1.35 and _t >= 1.35:
		keila.play("cheer" if not won else "clap", 0.15)
		_rise_all(true)
		_shot_wanted = _all_of_them()
		if won:
			player.girl.pose_as(Callable(), 0.15)
			player.girl.celebrate()
			Noises.play("cheer", -6.0, 1.05)
			Confetti.burst(world, player.global_position + player.global_position.normalized() * 1.9, 40)
			games.reward("molkky", WON)
		else:
			keila.say("Hyvä peli!", 1.8)
			games.reward("molkky", PLAYED)
	if before < 3.4 and _t >= 3.4:
		stance.stop()
		if won:
			games.won("molkky")
	if _t > 3.8:
		_go("rest")
		keila.play("", 0.2)
		_lay_stick()


func _show_score() -> void:
	for k in 2:
		_slates[k].text = str([hers, keilas][k])


func _process(delta: float) -> void:
	for k in 2:
		var want := clampf(float([hers, keilas][k]) / goal, 0.0, 1.0)
		var now: float = _climbs[k]
		if not is_equal_approx(now, want):
			var next := move_toward(now, want, delta * (0.42 if want > now else 1.2))
			if floorf(next * 10.0) != floorf(now * 10.0) and delta < 0.2:
				Noises.at(world, _climbers[k].global_position, "clack", -9.0, 0.9 + next * 0.6)
			_climbs[k] = next
		var wag := sin(next_wave(k)) * 0.10 if not is_equal_approx(now, want) else 0.0
		_climbers[k].position = Vector3(-0.17 if k == 0 else 0.17, 0.66 + 0.84 * float(_climbs[k]), -0.012)
		_climbers[k].rotation.z = wag
	if phase != "rest":
		var quick := 1.0 - exp(-4.2 * delta)
		_shot = _shot.interpolate_with(_shot_wanted, quick)


func next_wave(k: int) -> float:
	return float(_climbs[k]) * 95.0


# ------------------------------------------------------------ the camera

func _film() -> Transform3D:
	return _shot


func _look(from: Vector3, at: Vector3) -> Transform3D:
	return Transform3D(Basis(), from).looking_at(at, from.normalized())


## Over the shoulder of the one who throws.
func _behind(her: bool) -> Transform3D:
	if her:
		return _look(ground.spot(HERS + Vector2(0.74, 0.80), 1.34), ground.spot(Vector2(0.14, -0.9), 0.16))
	var x := 0.25
	return _look(ground.spot(Vector2(x + 0.72, HERS.y + 2.2), 1.45), ground.spot(Vector2(-0.1, -0.9), 0.28))


## Near the pegs, to see what falls.
func _close() -> Transform3D:
	# (From the right, so that the way there does not go through her head.)
	return _look(ground.spot(Vector2(0.98, 0.62), 1.12), ground.spot(Vector2(-0.10, -1.15), 0.10))


## Both of them and the board.
func _all_of_them() -> Transform3D:
	return _look(ground.spot(Vector2(-0.15, -0.35), 1.0), ground.spot(Vector2(-0.42, 2.1), 0.62))
