extends Node3D
## The sled factory of the ringed planet. Penguins build sleds there, but the
## big machine in the yard is so hot that everything has stopped. Snowballs
## from the snow cannon cool it bit by bit; then the belt starts again and
## new sleds come out of the door.
##
## race_quest.gd makes this, sets `world`, and decides when the machine can be
## hit and what each hit does.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Planet := preload("res://scripts/planet.gd")
const Critter := preload("res://scripts/critter.gd")

const HOT := [Color("ff6a3a"), Color("d63a24")]
const COOL := [Color("8fd0ea"), Color("5c9fc6")]
## The belt: from the door out into the yard, and how fast it goes.
const BELT_X := -1.7
const BELT_LONG := 5.2
const BELT_SPEED := 0.55
const SLEDS := 3

var world
var machine: Machine
## How hot the machine is: 1 at the start, 0 when it works again.
var heat := 1.0

var _shown := -1.0
var _skin: ShaderMaterial
var _boiler: Node3D
var _needle: Node3D
var _smile: Node3D
var _frown: Node3D
var _frost: Node3D
var _steam: CPUParticles3D
var _smoke: CPUParticles3D
var _sleds: Array[Node3D] = []
var _rollers: Array[Node3D] = []
var _workers: Array[Critter] = []
var _wheels: Array[Node3D] = []
var _shake := 0.0
var _time := 0.0


## The hot machine, as the snow cannon sees it (blaster.gd).
class Machine extends Node3D:
	var needs := "snow_cannon"
	var radius := 1.1
	var ready_to_cool := false
	signal hit(point: Vector3)

	func can_be_hit() -> bool:
		return ready_to_cool

	func hit_by_dart(point: Vector3) -> void:
		hit.emit(point)


func _ready() -> void:
	_build_hall()
	_build_belt()
	_build_machine()
	_show_heat()


## Somebody has hit it with a snowball: it hisses and shakes.
func hiss() -> void:
	_shake = 1.0
	_steam.scale_amount_max = 1.6
	Sfx.play("sizzle", -4.0, 1.2)


func works() -> bool:
	return heat <= 0.0


func _process(delta: float) -> void:
	_time += delta
	if not is_equal_approx(_shown, heat):
		_shown = move_toward(maxf(_shown, 0.0) if _shown >= 0.0 else heat, heat, delta * 0.8)
		_show_heat()
	_shake = move_toward(_shake, 0.0, delta * 2.5)
	# Hot, it trembles and puffs; cool, it hums along.
	var tremble := 0.02 * heat + 0.05 * _shake
	_boiler.position.x = sin(_time * 47.0) * tremble
	_boiler.scale = Vector3(1.0, 1.0 + sin(_time * (9.0 if heat > 0.0 else 4.0)) * (0.02 + 0.02 * heat), 1.0)
	_steam.emitting = heat > 0.0 or _shake > 0.0
	_smoke.emitting = works()
	var turning := BELT_SPEED if works() else 0.0
	for wheel in _wheels:
		wheel.rotation.z += turning * 3.0 * delta
	for roller in _rollers:
		roller.rotation.x -= turning * 5.0 * delta
	for i in _sleds.size():
		var sled := _sleds[i]
		var along := fposmod(sled.position.z * -1.0 + turning * delta, BELT_LONG)
		sled.position.z = -along
		# They roll out of the door, and shrink away into the box at the end.
		var size := smoothstep(0.0, 0.5, along) * (1.0 - smoothstep(BELT_LONG - 0.7, BELT_LONG - 0.1, along))
		sled.scale = Vector3.ONE * maxf(size, 0.02)
		sled.visible = size > 0.05
	for i in _workers.size():
		var worker := _workers[i]
		worker.pace = 0.0
		if works() and fposmod(_time + i * 1.3, 5.0) < delta:
			worker.wiggle()


func _show_heat() -> void:
	_skin.set_shader_parameter("lit_color", COOL[0].lerp(HOT[0], _shown))
	_skin.set_shader_parameter("shade_color", COOL[1].lerp(HOT[1], _shown))
	_needle.rotation.z = lerpf(1.9, -1.9, _shown)
	_smile.visible = _shown < 0.02
	_frown.visible = not _smile.visible
	_frost.visible = _shown < 0.5
	_frost.scale = Vector3.ONE * clampf(1.3 - _shown * 1.4, 0.1, 1.0)
	_steam.scale_amount_min = 0.2 + 0.4 * _shown
	_steam.scale_amount_max = 0.4 + 0.8 * _shown


# ------------------------------------------------------------ building

func _build_hall() -> void:
	var hall := Build.pivot(self, Vector3(0.0, 0.0, 3.1))
	var wall := Mat.pair(Pal.CREAM)
	var beam := Mat.pair(Pal.DARK)
	var snow := Mat.pair(Pal.WHITE)
	var roof := Mat.pair(Pal.DENIM)
	Build.box(hall, Vector3(8.4, 4.4, 5.2), wall, Vector3(0.0, 1.3, 0.0))
	Build.box(hall, Vector3(8.7, 1.1, 5.5), Mat.pair(Pal.ROCK), Vector3(0.0, -0.35, 0.0))
	for x: float in [-4.15, -1.4, 1.4, 4.15]:
		for z: float in [-2.62, 2.62]:
			Build.box(hall, Vector3(0.22, 3.4, 0.12), beam, Vector3(x, 1.8, z))
	Build.box(hall, Vector3(8.6, 0.24, 5.4), beam, Vector3(0.0, 3.5, 0.0))
	# A saw-tooth roof: three steps, each with a row of lit windows and snow on top.
	for k in 3:
		var x := -2.8 + k * 2.8
		var tooth := Build.pivot(hall, Vector3(x, 3.55, 0.0))
		Build.box(tooth, Vector3(0.16, 1.25, 5.2), roof, Vector3(-1.25, 0.6, 0.0))
		for z: float in [-1.6, 0.0, 1.6]:
			Build.box(tooth, Vector3(0.06, 0.72, 1.2), Mat.glow(Color("ffe9a0")), Vector3(-1.35, 0.62, z))
		Build.box(tooth, Vector3(2.95, 0.14, 5.3), roof, Vector3(0.12, 0.62, 0.0), Vector3(0.0, 0.0, -24.0))
		Build.box(tooth, Vector3(2.85, 0.14, 5.1), snow, Vector3(0.16, 0.74, 0.0), Vector3(0.0, 0.0, -24.0))
		for z: float in [-2.45, 2.45]:
			Build.box(tooth, Vector3(2.6, 0.62, 0.1), wall, Vector3(0.0, 0.26, z), Vector3(0.0, 0.0, -12.0))
	# The chimney.
	for k in 4:
		Build.cylinder(hall, 0.42 - k * 0.04, 0.46 - k * 0.04, 1.5, Mat.pair(Pal.RED) if k % 2 == 0 else snow, Vector3(3.2, 4.0 + k * 1.4, 1.4), Vector3.ZERO, 12)
	_smoke = _puffs(Mat.pair(Pal.WHITE), 0.34, 14, 4.0)
	_smoke.position = Vector3(3.2, 9.1, 4.5)
	add_child(_smoke)
	# The big door with the belt, a small door, and two round windows.
	Build.box(hall, Vector3(2.0, 2.3, 0.1), Mat.glow(Color("3a2430")), Vector3(BELT_X, 1.15, -2.6))
	for side: float in [-1.0, 1.0]:
		Build.box(hall, Vector3(0.18, 2.5, 0.2), Mat.pair(Pal.RED), Vector3(BELT_X + 1.05 * side, 1.2, -2.64))
	Build.box(hall, Vector3(2.5, 0.22, 0.2), Mat.pair(Pal.RED), Vector3(BELT_X, 2.42, -2.64))
	for x: float in [0.6, 3.0]:
		Build.cylinder(hall, 0.46, 0.46, 0.12, beam, Vector3(x, 1.9, -2.6), Vector3(90.0, 0.0, 0.0), 16)
		Build.cylinder(hall, 0.36, 0.36, 0.16, Mat.glow(Color("ffe9a0")), Vector3(x, 1.9, -2.6), Vector3(90.0, 0.0, 0.0), 16)
	# The sign.
	Build.box(hall, Vector3(5.2, 0.95, 0.14), Mat.pair(Pal.DARK), Vector3(0.9, 3.15, -2.72))
	Build.box(hall, Vector3(5.0, 0.78, 0.18), Mat.pair(Pal.WHITE), Vector3(0.9, 3.15, -2.72))
	var words := Label3D.new()
	words.text = "KELKKATEHDAS"
	words.font_size = 96
	words.pixel_size = 0.0068
	words.modulate = Pal.COFFEE
	words.outline_size = 0
	words.double_sided = false
	words.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	words.position = Vector3(0.9, 3.15, -2.84)
	words.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	hall.add_child(words)
	Decor.solid_box(hall, Vector3(8.5, 7.0, 5.3), Vector3(0.0, 2.0, 0.0))


func _build_belt() -> void:
	var belt := Build.pivot(self, Vector3(BELT_X, 0.0, 0.4))
	var dark := Mat.pair(Pal.DARK)
	Build.box(belt, Vector3(1.0, 0.1, BELT_LONG), Mat.cel(Color("5a4a56"), Color("3c303c")), Vector3(0.0, 0.5, -BELT_LONG * 0.5))
	for side: float in [-1.0, 1.0]:
		Build.box(belt, Vector3(0.1, 0.2, BELT_LONG + 0.1), Mat.pair(Pal.RED), Vector3(0.55 * side, 0.5, -BELT_LONG * 0.5))
		for k in 4:
			Build.box(belt, Vector3(0.1, 1.2, 0.1), dark, Vector3(0.5 * side, -0.1, -0.5 - k * (BELT_LONG - 1.0) / 3.0))
	for k in 9:
		var roller := Build.pivot(belt, Vector3(0.0, 0.53, -0.35 - k * (BELT_LONG - 0.7) / 8.0))
		Build.cylinder(roller, 0.05, 0.05, 0.98, Mat.pair(Pal.GREY), Vector3.ZERO, Vector3(0.0, 0.0, 90.0), 6)
		_rollers.append(roller)
	Decor.solid_box(belt, Vector3(1.2, 1.0, BELT_LONG), Vector3(0.0, 0.1, -BELT_LONG * 0.5))
	for i in SLEDS:
		var sled := Build.pivot(belt, Vector3(0.0, 0.6, -0.8 - i * BELT_LONG / SLEDS))
		_little_sled(sled, [Pal.RED, Pal.YELLOW, Pal.LEAF][i % 3])
		_sleds.append(sled)
	# The box at the end of the belt, and sleds ready to go, leaning on a rack.
	var crate := Build.pivot(belt, Vector3(0.0, -0.1, -BELT_LONG - 0.55))
	Build.box(crate, Vector3(1.4, 1.35, 1.1), Mat.pair(Pal.WOOD), Vector3(0.0, 0.1, 0.0))
	for y: float in [-0.1, 0.6]:
		Build.box(crate, Vector3(1.46, 0.12, 1.16), dark, Vector3(0.0, y, 0.0))
	Decor.solid_box(crate, Vector3(1.4, 1.4, 1.1), Vector3(0.0, 0.2, 0.0))
	for i in 3:
		var ready := Build.pivot(self, Vector3(-3.6, 0.52, -0.2 - i * 0.55), Vector3(74.0, 90.0, 0.0))
		_little_sled(ready, [Pal.DENIM, Pal.ROSE, Pal.RED][i])


func _little_sled(parent: Node3D, paint: Array) -> void:
	var color := Mat.pair(paint)
	for side: float in [-1.0, 1.0]:
		Build.box(parent, Vector3(0.05, 0.05, 1.05), Mat.pair(Pal.DARK), Vector3(0.2 * side, 0.03, 0.0))
		Build.box(parent, Vector3(0.05, 0.12, 0.05), Mat.pair(Pal.DARK), Vector3(0.2 * side, 0.1, 0.25))
	Build.box(parent, Vector3(0.5, 0.05, 0.95), color, Vector3(0.0, 0.17, 0.0))
	Build.box(parent, Vector3(0.5, 0.2, 0.05), color, Vector3(0.0, 0.26, -0.48), Vector3(-22.0, 0.0, 0.0))


func _build_machine() -> void:
	machine = Machine.new()
	machine.position = Vector3(2.5, 1.35, -1.9)
	add_child(machine)
	machine.add_to_group("dart_target")
	_skin = ShaderMaterial.new()
	_skin.shader = Mat.CEL_SHADER
	_skin.set_shader_parameter("tint_amount", 0.4)
	var dark := Mat.pair(Pal.DARK)
	var brass := Mat.pair(Pal.YELLOW)
	var foot := Build.pivot(machine, Vector3(0.0, -1.35, 0.0))
	Build.cylinder(foot, 1.35, 1.5, 0.9, Mat.pair(Pal.ROCK), Vector3(0.0, -0.1, 0.0), Vector3.ZERO, 16)
	_boiler = Build.pivot(foot, Vector3(0.0, 0.3, 0.0))
	Build.cylinder(_boiler, 1.05, 1.15, 1.9, _skin, Vector3(0.0, 1.0, 0.0), Vector3.ZERO, 20)
	Build.sphere(_boiler, 1.05, _skin, Vector3(0.0, 1.95, 0.0), Vector3(1.0, 0.72, 1.0), 18)
	for y: float in [0.22, 1.9]:
		Build.torus(_boiler, 1.02, 1.2, brass, Vector3(0.0, y, 0.0))
	Build.cylinder(_boiler, 0.26, 0.34, 0.7, dark, Vector3(0.0, 2.85, 0.0), Vector3.ZERO, 12)
	Build.torus(_boiler, 0.22, 0.36, brass, Vector3(0.0, 3.2, 0.0))
	# Its face looks out into the yard: big eyes, and a mouth that is glad or sad.
	for side: float in [-1.0, 1.0]:
		Build.sphere(_boiler, 0.19, Mat.glow(Pal.WHITE[0]), Vector3(0.36 * side, 1.5, -0.99), Vector3(1.0, 1.15, 0.45), 12)
		Build.sphere(_boiler, 0.1, Mat.glow(Pal.COFFEE), Vector3(0.33 * side, 1.5, -1.07), Vector3(1.0, 1.15, 0.45), 10)
		Build.sphere(_boiler, 0.1, Mat.glow(Color("ff9fb4")), Vector3(0.6 * side, 1.22, -0.93), Vector3(1.2, 0.8, 0.4), 8)
	_smile = Build.pivot(_boiler, Vector3(0.0, 1.16, -1.1))
	_frown = Build.pivot(_boiler, Vector3(0.0, 1.02, -1.1))
	for k in 5:
		var a := deg_to_rad(-60.0 + k * 30.0)
		Build.sphere(_smile, 0.045, Mat.glow(Pal.COFFEE), Vector3(sin(a) * 0.2, -cos(a) * 0.14, 0.0), Vector3(1.4, 0.9, 0.5), 7)
		Build.sphere(_frown, 0.045, Mat.glow(Pal.COFFEE), Vector3(sin(a) * 0.17, cos(a) * 0.12, 0.0), Vector3(1.4, 0.9, 0.5), 7)
	# The thermometer on its side, and cogs that turn when it works.
	var dial := Build.pivot(_boiler, Vector3(0.0, 0.62, -1.14))
	Build.cylinder(dial, 0.27, 0.27, 0.08, brass, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 16)
	Build.cylinder(dial, 0.21, 0.21, 0.1, Mat.glow(Pal.WHITE[0]), Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 16)
	_needle = Build.pivot(dial, Vector3(0.0, 0.0, -0.07))
	Build.box(_needle, Vector3(0.03, 0.17, 0.02), Mat.glow(Pal.SCARLET), Vector3(0.0, 0.07, 0.0))
	for side: float in [-1.0, 1.0]:
		var cog := Build.pivot(foot, Vector3(1.3 * side, 0.75 + 0.2 * side, -0.55))
		Build.cylinder(cog, 0.3, 0.3, 0.12, brass, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 12)
		for k in 6:
			var tooth := Build.pivot(cog, Vector3.ZERO, Vector3(0.0, 0.0, k * 60.0))
			Build.box(tooth, Vector3(0.12, 0.14, 0.12), brass, Vector3(0.0, 0.34, 0.0))
		Build.cylinder(cog, 0.09, 0.09, 0.16, dark, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 8)
		_wheels.append(cog)
	# The pipe to the hall.
	Build.cylinder(foot, 0.2, 0.2, 2.2, Mat.pair(Pal.GREY), Vector3(0.0, 1.3, 1.7), Vector3(90.0, 0.0, 0.0), 10)
	Build.torus(foot, 0.16, 0.3, brass, Vector3(0.0, 1.3, 1.1), Vector3(90.0, 0.0, 0.0))
	# Snow that stays on it once it has cooled down.
	_frost = Build.pivot(_boiler, Vector3(0.0, 2.0, 0.0))
	Build.sphere(_frost, 0.82, Mat.pair(Pal.WHITE), Vector3(0.0, 0.33, 0.0), Vector3(1.0, 0.6, 1.0), 14)
	for k in 7:
		var a := k * TAU / 7.0 + 0.3
		Build.cylinder(_frost, 0.09, 0.0, 0.4 + 0.12 * (k % 3), Mat.pair(Pal.WHITE), Vector3(cos(a) * 1.04, -0.14, sin(a) * 1.04), Vector3.ZERO, 6)
	Decor.solid_cylinder(foot, 1.45, 3.0)
	_steam = _puffs(Mat.glow(Color("fff4ea")), 0.26, 26, 1.6)
	_steam.position = Vector3(2.5, 3.6, -1.9)
	add_child(_steam)


func _puffs(mat: Material, size: float, amount: int, life: float) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 8
	ball.rings = 4
	puffs.mesh = ball
	puffs.material_override = mat
	puffs.amount = amount
	puffs.lifetime = life
	puffs.direction = Vector3.UP
	puffs.spread = 16.0
	puffs.gravity = Vector3.ZERO
	puffs.initial_velocity_min = 0.7
	puffs.initial_velocity_max = 1.4
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = 0.16
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.4))
	shrink.add_point(Vector2(0.3, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	puffs.scale_amount_curve = shrink
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puffs.emitting = false
	return puffs


## Penguins in yellow helmets along the belt. Called when the factory stands in its place.
func add_workers() -> void:
	for place: Vector3 in [Vector3(-3.0, 0.0, -2.6), Vector3(-0.5, 0.0, -4.4), Vector3(-0.4, 0.0, -1.4)]:
		var worker := Critter.new()
		worker.species = "penguin"
		worker.variant = _workers.size() % 2
		var dir := (global_transform * place).normalized()
		world.stand(worker, dir, (global_transform * Vector3(BELT_X, 0.0, place.z)).normalized())
		worker.scale = Vector3.ONE * 1.35
		helmet(worker)
		_workers.append(worker)


## A yellow helmet for a penguin.
static func helmet(penguin: Critter) -> void:
	var head: Node3D = penguin.find_child("Head", true, false)
	var yellow := Mat.pair(Pal.YELLOW)
	Build.sphere(head, 0.15, yellow, Vector3(0.0, 0.12, 0.01), Vector3(1.0, 0.72, 1.0), 12)
	Build.cylinder(head, 0.17, 0.18, 0.025, yellow, Vector3(0.0, 0.11, -0.02), Vector3.ZERO, 14)
