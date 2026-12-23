extends Node3D
## One car of a little train: the engine that pulls it, or the wagon she rides in.
## Set `style` and `kind` before adding it to the world. A car stands on the rails at its
## own origin with its front toward -Z; train.gd puts it in the right place on the line
## and tells it how far it has rolled, and the car turns its own wheels and rods, bobs,
## puffs and lights its lamps.
##
## What it looks like is modelled beforehand (models/railway.py). Here the models get
## their moving parts, their light, and the driver.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")
const Critter := preload("res://scripts/critter.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Driver := preload("res://scripts/rail/driver.gd")
const Smoke := preload("res://scripts/rail/smoke.gd")

const ENGINE := "engine"
const WAGON := "wagon"

## The steam train of the ground, and the tram of the high bridge.
const STEAM := "steam"
const TRAM := "tram"

## Each rail lies this far from the middle of the line, so the wheels do too.
const RAIL_ASIDE := 0.45
## How long each train is: from the middle of the engine to its nose, from the middle of the
## wagon to its back end, and how far apart the two middles are when coupled together.
const ENGINE_NOSE := 1.5
const WAGON_TAIL := 1.25
const ENGINE_TO_WAGON := {STEAM: 4.36, TRAM: 3.02}
## How far back the engine reaches, behind its middle (the steam engine has a tender).
const ENGINE_BACK := {STEAM: 2.75, TRAM: 1.4}
## The doorways are in the middle of the wagon; she can get on from beside
## this much of its length, to either side of the middle.
const DOOR_HALF := 0.9

## The wheels and rods of the steam engine, as they are in models/railway.py.
const BIG_WHEEL := 0.30
const THROW := 0.13
const ROD := 0.66
const CYLINDER_HIGH := 0.36
const ROD_MIDDLE := 0.25
const LAST_WHEEL := 0.62
## Which bones are axles, and how big their wheels are.
const AXLES := {"lead": 0.19, "drive1": 0.30, "drive2": 0.30, "tender1": 0.20, "tender2": 0.20, "axle1": 0.22, "axle2": 0.22}

## One gentle bob for every so many metres rolled.
const BOB_EVERY := 2.2

## The lamps: a warm colour, how bright, and how slowly the light thins out
## with distance (smaller gives a wider pool).
const LAMP_COLOR := Color("ffd27a")
const LAMP_ENERGY := 2.2
const LAMP_SPREAD := 0.5
## What shines (lamps, the little windows in the roof), by day and by night.
const GLASS_BY_DAY := Color("ffeebb")

const BRASS := [Color("f0c75e"), Color("c4953a")]
## Paler wood: a close relative of the wood colour in pal.gd.
const PLANKS := [Color("b5835a"), Color("875a3c")]

## The roof of the wagon is this high (its eaves, and its middle where one can stand on it).
const EAVES := 1.93
const ROOF_TOP := 2.12

var style := STEAM
## ENGINE or WAGON.
var kind := ENGINE
## Who drives it (one of KEEPERS in cat_cast.gd).
var driver_kind := "train"
## Who the engine's driver (a cat) watches when they come near: the girl.
var watch: Node3D
## Wagon only: the spot on the bench where she sits. Its -Z is the way she faces.
var seat: Node3D
## The driver of the engine, or the passenger who dozes in the wagon.
var cat: WalkingCat
## Where the clouds of the train go (made by train.gd).
var smoke: Smoke

var _body: Node3D  # everything that bobs up and down
var _gear: Skeleton3D     # wheels, rods, bell
var _swings: Skeleton3D   # what hangs from the ceiling of the wagon
var _roof: Node3D
var _roof_body: AnimatableBody3D
var _shine: StandardMaterial3D
var _lamps: Array[OmniLight3D] = []
var _halos: Array[Node3D] = []
var _solid_body: AnimatableBody3D
var _turned := INF
var _night := -1.0
var _bell := 0.0       # seconds the bell goes on swinging
var _hanging := Vector2.ZERO  # how far the lamp hangs from straight down, and how fast that changes
var _pull := 0.0       # how far the cord of the whistle is pulled down, and how fast that changes
var _pull_speed := 0.0
var _pulled_by := 0
var _lid := 1.0        # 1: the roof is on, 0: it is off, so that one can see her inside
var _lid_wanted := 1.0
var _wisp := 0.0
var _lively := 0.0


func _ready() -> void:
	_body = Build.pivot(self)
	_shine = StandardMaterial3D.new()
	_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shine.albedo_color = GLASS_BY_DAY
	if kind == WAGON:
		_build_wagon()
	elif style == TRAM:
		_build_tram()
	else:
		_build_engine()


## Stops the small bits of a model (knobs, lamps, buffers) from casting
## shadows. Nobody would see shadows that small, and each one costs a little
## drawing time. "Small" is smaller than `size` metres in every direction.
static func no_small_shadows(node: Node, size := 0.22) -> void:
	var shape := node as MeshInstance3D
	if shape != null and shape.mesh != null:
		var extent := shape.mesh.get_aabb().size * shape.scale.abs()
		if maxf(extent.x, maxf(extent.y, extent.z)) < size:
			shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		no_small_shadows(child, size)


# ------------------------------------------------------------ what it does

## Called every moment by train.gd. `metres` is how far the train has rolled
## altogether; `lively` is 0 standing still and 1 at full speed.
func roll(metres: float, lively: float) -> void:
	_lively = lively
	if metres != _turned:
		_turned = metres
		_turn_gear(metres)
		var beat := fposmod(metres / BOB_EVERY, 2.0) * TAU
		if kind == WAGON:
			_body.position.y = sin(beat * 0.5 + 2.0) * 0.008 * lively
			_body.rotation.z = sin(beat * 0.5) * 0.005 * lively
		else:
			_body.position.y = sin(beat) * 0.010 * lively
			_body.rotation.x = sin(beat + 1.3) * 0.005 * lively


func _turn_gear(metres: float) -> void:
	if _gear == null:
		return
	for name: String in AXLES:
		var bone := _gear.find_bone(name)
		if bone >= 0:
			_gear.set_bone_pose_rotation(bone, Quaternion(Vector3.RIGHT, -fposmod(metres / float(AXLES[name]), TAU)))
	if style != STEAM or kind != ENGINE:
		return
	# The crank pins: on the right side a quarter of a turn further than on the left.
	var turn := -fposmod(metres / BIG_WHEEL, TAU)
	for side in 2:
		var pin := Vector2(cos(turn), sin(turn)) * THROW if side == 0 else Vector2(-sin(turn), cos(turn)) * THROW  # (up, back)
		var word := "l" if side == 0 else "r"
		var out := -1.0 if side == 0 else 1.0
		_gear.set_bone_pose_position(_gear.find_bone("couple_" + word), Vector3(0.548 * out, BIG_WHEEL + pin.x, ROD_MIDDLE + pin.y))
		var rise := BIG_WHEEL + pin.x - CYLINDER_HIGH
		var slide := Vector3(0.598 * out, CYLINDER_HIGH, LAST_WHEEL + pin.y - sqrt(ROD * ROD - rise * rise))
		var drive := _gear.find_bone("drive_" + word)
		_gear.set_bone_pose_position(drive, slide)
		_gear.set_bone_pose_rotation(drive, Quaternion(Vector3.RIGHT, -asin(rise / ROD)))
		_gear.set_bone_pose_position(_gear.find_bone("slide_" + word), slide + Vector3(0.017 * out, 0.0, 0.0))


## How dark it is where the train is: the lamps shine by night (by day a light would
## only make the sunlit ground too bright).
func set_night(amount: float) -> void:
	if absf(amount - _night) < 0.01:
		return
	_night = amount
	_shine.albedo_color = GLASS_BY_DAY.lerp(LAMP_COLOR, amount)
	for lamp in _lamps:
		lamp.visible = amount > 0.02
		lamp.light_energy = LAMP_ENERGY * amount
	for halo in _halos:
		halo.visible = amount > 0.2


## Solid means she bumps into the car instead of walking through it.
func set_solid(on: bool) -> void:
	_solid_body.collision_layer = 1 if on else 0
	if not on and _roof_body != null:
		_roof_body.collision_layer = 0


## The roof holds her up when she comes down on it, and lets her jump inside the wagon.
## (Cameras pass through it: nothing but her feels layer 4.)
func set_roof_solid(on: bool) -> void:
	if _roof_body != null:
		_roof_body.collision_layer = 4 if on else 0


## Takes the roof off while she walks about inside, so that she can be seen.
func open_roof(on: bool) -> void:
	_lid_wanted = 0.0 if on else 1.0


## One chug: a cloud out of the chimney.
func chug(strength: float) -> void:
	if kind != ENGINE or style != STEAM or smoke == null:
		return
	var from := _body.global_transform * Clay.mark("rail_engine", "chimney")
	var up := global_basis.y
	var ahead := -global_basis.z
	smoke.puff(from, up * lerpf(1.5, 2.6, strength) + ahead * _lively * 1.6 + global_basis.x * randf_range(-0.2, 0.2), lerpf(0.72, 1.05, strength) * randf_range(0.9, 1.1), lerpf(1.9, 2.8, strength))


## Steam out of both cylinders, as it sets off.
func hiss() -> void:
	if kind != ENGINE or style != STEAM or smoke == null:
		return
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var at := global_transform * Vector3(0.72 * side, 0.30, -0.86 + 0.12 * k)
			smoke.puff(at, global_basis * Vector3(side * randf_range(1.2, 2.2), randf_range(0.1, 0.5), randf_range(-0.7, 0.3)), randf_range(0.26, 0.42), randf_range(0.8, 1.3))


## The whistle blows: a little white jet, and the bell swings.
func whistle() -> void:
	_bell = 2.6
	if kind == ENGINE and style == STEAM and smoke != null:
		var from := _body.global_transform * Clay.mark("rail_engine", "whistle")
		for k in 4:
			smoke.puff(from + global_basis.y * 0.04 * k, global_basis * Vector3(randf_range(0.0, 0.5), 2.4 + 0.5 * k, 0.4), 0.16 + 0.05 * k, 0.7 + 0.12 * k)


## A cloud like a heart, because she blew the whistle herself.
func heart(hearts: Smoke) -> void:
	if kind != ENGINE:
		return
	var from := _body.global_transform * (Clay.mark("rail_engine", "chimney") if style == STEAM else Vector3(0.0, 2.3, 0.0))
	hearts.puff(from, global_basis * Vector3(randf_range(-0.25, 0.25), 2.3, -1.6 * _lively), 0.85, 2.6, global_basis)


## The cord of the whistle is pulled down, and springs back when it is let go.
## `hand`: 0 the handle by the bench, 1 the one by the front window.
func pull(hand: int) -> void:
	_pull_speed = 2.6
	_pulled_by = hand


## Where the handle is that she reaches for.
func handle(hand: int) -> Vector3:
	if _swings == null:
		return Vector3.ZERO
	return _swings.get_bone_global_pose(_swings.find_bone("cord" if hand == 0 else "cord2")).origin


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _bell > 0.0 and _gear != null and _gear.find_bone("bell") >= 0:
		_bell -= delta
		_gear.set_bone_pose_rotation(_gear.find_bone("bell"), Quaternion(Vector3.RIGHT, 0.75 * sin(_bell * 11.0) * minf(_bell, 1.0)))
	if kind == WAGON:
		_swing(delta)
		_move_lid(delta)
		_smoke_the_stove(delta)


func _swing(delta: float) -> void:
	if _swings == null:
		return
	# The lamp and the cord hang from the ceiling and follow the wagon a moment late.
	var push := sin(_turned * 1.9) * 0.5 * _lively + sin(_turned * 0.83 + 1.0) * 0.5 * _lively
	_hanging.y += (push * 2.6 - _hanging.x * 26.0 - _hanging.y * 1.3) * delta
	_hanging.x += _hanging.y * delta
	_pull_speed += (-150.0 * _pull - 15.0 * _pull_speed) * delta
	_pull = clampf(_pull + _pull_speed * delta, -0.05, 0.16)
	_swings.set_bone_pose_rotation(_swings.find_bone("lamp"), Quaternion(Vector3.BACK, _hanging.x))
	for k in 2:
		var bone := _swings.find_bone("cord" if k == 0 else "cord2")
		if bone >= 0:
			_swings.set_bone_pose_rotation(bone, Quaternion(Vector3.BACK, _hanging.x * 1.4))
			_swings.set_bone_pose_position(bone, _swings.get_bone_rest(bone).origin - Vector3(0.0, _pull * (1.0 if k == _pulled_by else 0.25), 0.0))


## The roof goes up a little and away, and comes back with a small clap.
func _move_lid(delta: float) -> void:
	if _roof == null or _lid == _lid_wanted:
		return
	_lid = move_toward(_lid, _lid_wanted, delta / 0.22)
	var part := smoothstep(0.0, 1.0, _lid)
	_roof.visible = _lid > 0.02
	_roof.position.y = 0.5 * (1.0 - part)
	_roof.scale = Vector3.ONE * lerpf(0.72, 1.0, part)


func _smoke_the_stove(delta: float) -> void:
	if style != STEAM or smoke == null:
		return
	_wisp -= delta
	if _wisp > 0.0 or _lid < 1.0:
		return
	_wisp = randf_range(0.7, 1.1)
	smoke.puff(_body.global_transform * Clay.mark("rail_wagon_roof", "chimney"), global_basis * Vector3(randf_range(-0.15, 0.15), 0.75, -1.2 * _lively), randf_range(0.17, 0.25), 1.6)


# ------------------------------------------------------------ the engines

func _build_engine() -> void:
	Clay.still(_body, "rail_engine")
	_glows(Clay.still(_body, "rail_engine_glow"))
	_gear = _bones(self, "rail_engine_gear")
	_add_driver(Clay.mark("rail_engine", "driver"))
	# Its headlamp only glows: a real light would cost too much for what it shows.
	_add_halo(Vector3(0.0, 1.66, -1.24), 1.5)
	_make_solid([
		[Vector3(1.2, 1.45, 2.8), Vector3(0.0, 0.725, 0.0)],
		[Vector3(1.36, 0.69, 1.2), Vector3(0.0, 1.735, 0.8)],
		[Vector3(1.24, 1.32, 1.36), Vector3(0.0, 0.66, 2.08)],
		[Vector3(0.8, 0.2, 0.7), Vector3(0.0, 1.4, 2.08)],
	])
	_turn_gear(0.0)


func _build_tram() -> void:
	Clay.still(_body, "rail_tram")
	_glows(Clay.still(_body, "rail_tram_glow"))
	_gear = _bones(self, "rail_tram_gear")
	_add_driver(Clay.mark("rail_tram", "driver"))
	_add_halo(Clay.mark("rail_tram", "lamp"), 1.7)
	_make_solid([
		[Vector3(1.24, 1.05, 2.7), Vector3(0.0, 0.525, 0.0)],
		[Vector3(1.3, 0.3, 2.8), Vector3(0.0, 2.0, 0.0)],
		[Vector3(0.1, 1.0, 2.6), Vector3(-0.58, 1.4, 0.0)],
		[Vector3(0.1, 1.0, 2.6), Vector3(0.58, 1.4, 0.0)],
	])


func _add_driver(at: Vector3) -> void:
	var driver := Driver.new()
	driver.kind = driver_kind
	driver.look_target = watch
	driver.position = at
	_body.add_child(driver)
	Build.no_shadows(driver)  # it sits in the shade of the cab roof anyway
	cat = driver


# ------------------------------------------------------------ the wagons

func _build_wagon() -> void:
	var name := "rail_wagon" if style == STEAM else "rail_trailer"
	Clay.still(_body, name)
	_gear = _bones(self, name + "_gear")
	_swings = _bones(_body, name + "_swing")
	var lights := _bones(_body, name + "_glow")
	_glows(lights.get_node("Skin"))
	# (The glass of the lamp swings with the lamp.)
	_swings.skeleton_updated.connect(func() -> void:
		var lamp := lights.find_bone("lamp")
		if lamp >= 0:
			lights.set_bone_pose_rotation(lamp, _swings.get_bone_pose_rotation(_swings.find_bone("lamp"))))
	if style == STEAM:
		# Curtains hang: they are made upside down, because the wind moves the top of a thing.
		var curtains := Clay.still(_body, name + "_cloth", {}, Clay.mark(name + "_cloth", "rod"), Vector3(0.0, 0.0, 180.0), Vector3.ONE, 0.03)
		curtains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_roof = Build.pivot(_body)
	Clay.still(_roof, name + "_roof")
	if style == STEAM:
		_glows(Clay.still(_roof, name + "_roof_glow"))

	# Where she sits. The marker does not bob with the wagon, so the camera
	# that follows her stays steady.
	seat = Build.pivot(self, Vector3(0.0, 0.99, 0.93))
	seat.name = "Seat"
	_add_lamp(Vector3(0.0, 1.72, -0.1), 5.0)

	# Solid: the floor, the six pieces of wall, the bench at the back, and what stands in front.
	var solid := [
		[Vector3(1.26, 0.62, 2.4), Vector3(0.0, 0.31, 0.0)],
		[Vector3(0.08, 0.42, 0.78), Vector3(-0.6, 0.83, -0.79)],
		[Vector3(0.08, 0.42, 0.78), Vector3(0.6, 0.83, -0.79)],
		[Vector3(0.08, 0.42, 0.78), Vector3(-0.6, 0.83, 0.79)],
		[Vector3(0.08, 0.42, 0.78), Vector3(0.6, 0.83, 0.79)],
		[Vector3(1.26, 0.42, 0.08), Vector3(0.0, 0.83, -1.17)],
		[Vector3(1.26, 0.42, 0.08), Vector3(0.0, 0.83, 1.17)],
		[Vector3(1.06, 0.38, 0.46), Vector3(0.0, 0.8, 0.91)],
	]
	if style == STEAM:
		solid.append([Vector3(0.36, 0.5, 0.34), Vector3(-0.36, 0.85, -0.95)])  # the stove
	solid.append([Vector3(0.46, 0.31, 0.38), Vector3(0.33, 0.775, -0.94)])  # the small bench
	_make_solid(solid)
	_roof_body = _solid([
		[Vector3(1.42, 0.2, 2.86), Vector3(0.0, ROOF_TOP - 0.1, 0.0)],
		[Vector3(0.62, 0.14, 2.1), Vector3(0.0, ROOF_TOP + 0.05, 0.0)],
	])
	_roof_body.collision_layer = 0


# ------------------------------------------------------------ shared pieces

## A model with bones that turns, drawn without a shadow (that of the car covers it).
func _bones(parent: Node3D, model: String) -> Skeleton3D:
	var bones := Clay.body(model)
	parent.add_child(bones)
	(bones.get_node("Skin") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bones


func _glows(shape: MeshInstance3D) -> void:
	shape.material_override = _shine
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_halo(at: Vector3, wide: float) -> void:
	var halo := Critter.halo(_body, LAMP_COLOR, at, wide)
	halo.visible = false
	_halos.append(halo)


## A light that set_night() switches on where it is dark.
func _add_lamp(at: Vector3, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = LAMP_COLOR
	lamp.light_energy = 0.0
	lamp.omni_range = reach
	lamp.omni_attenuation = LAMP_SPREAD
	lamp.shadow_enabled = false
	lamp.position = at
	lamp.visible = false
	_body.add_child(lamp)
	_lamps.append(lamp)


## Gives the car its solid shape out of boxes: `boxes` holds [size, middle] pairs.
func _make_solid(boxes: Array) -> void:
	_solid_body = _solid(boxes)


func _solid(boxes: Array) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	for entry in boxes:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = entry[0]
		shape.shape = box
		shape.position = entry[1]
		body.add_child(shape)
	add_child(body)
	return body
