extends "res://scripts/rover.gd"
## Her own dirt bike (crossipyörä), with which she can ride anywhere on any
## planet. She gets its remote control from Kiki after her first ride on the
## jungle track (jungle_quest.gd). With that chosen in the action bar, △ calls
## it, just like the rover, which this is made of (rover.gd):
##   □            get on, and off again
##   left stick   ride that way
##   ○            faster
##   ✕            hop (hills make good ramps)
##   △            a somersault in the air, and a wheelie on the ground
## On water it floats on a swimming ring.
##
## (The bike that waits beside the jungle track is another one: dirt_bike.gd.)

const DirtBike := preload("res://scripts/dirt_bike.gd")

const TURNING_OVER := 0.7
const WHEELIE := 0.9
## The middle it turns over round: this high above the ground.
const MIDDLE := 0.62

var _ring: Node3D
var _flip := 0.0      # seconds left of a somersault
var _flips := 0
var _wheelie := 0.0   # seconds left of riding on one wheel
var _lean := 0.0
var _hum: AudioStreamPlayer


func _init() -> void:
	kind = "my_bike"
	cruise = 10.0
	fast = 16.5
	accel = 13.0
	turn_rate = 3.6
	hop = 7.6
	girth = 0.5
	hold = 0.22
	words = {"inside": "Crossipyörä ei mahdu sisälle. Kutsu se ulkona!", "busy": "Nouse ensin pois kyydistä!",
			"full": "Täällä ei ole tilaa pyörälle. Kokeile vähän kauempana!", "get_in": "[E]  Hyppää pyörän selkään"}


func _make() -> void:
	_shell = DirtBike.model(Pal.ROSE, Pal.YELLOW)
	add_child(_shell)
	_seat = Build.pivot(_shell, Vector3(0.0, 0.66, 0.16))
	_wheels = [_shell.get_node("Wheel0"), _shell.get_node("Wheel1")]
	_steering = [_shell.get_node("Front")]
	_ring = Build.pivot(_shell, Vector3(0.0, 0.34, -0.05))
	for k in 12:
		var a := k * TAU / 12.0
		Build.sphere(_ring, 0.17, Mat.pair(Pal.YELLOW if k % 2 == 0 else Pal.WHITE), Vector3(sin(a) * 0.5, 0.0, cos(a) * 0.82), Vector3(1.0, 0.95, 1.15), 10)
	Build.bake(_ring)
	_ring.visible = false
	_hum = AudioStreamPlayer.new()
	_hum.stream = Sfx.engine()
	_hum.volume_db = -19.0
	add_child(_hum)


func _got_in() -> void:
	_who.girl.on_bike = true
	_hum.play()


func _let_go() -> CharacterBody3D:
	var who := super()
	if who != null:
		who.girl.on_bike = false
	_hum.stop()
	_flip = 0.0
	_wheelie = 0.0
	return who


func show_off() -> void:
	if _air > 0.08:
		if _flip <= 0.0:
			_flip = TURNING_OVER
			_flips += 1
			Sfx.play("flip", -3.0, 0.9)
	elif _wheelie <= 0.0:
		_wheelie = WHEELIE
		Sfx.play("go", -10.0, 1.3)


func _landed() -> void:
	if _flips > 0 and _flip <= 0.2:
		Game.toast.emit("Mahtava voltti!" if _flips == 1 else "Huh! %d volttia!" % _flips)
		Sfx.play("sparkle")
	_flips = 0
	_flip = 0.0


func _pose(delta: float) -> void:
	super(delta)
	_flip = maxf(0.0, _flip - delta)
	_wheelie = maxf(0.0, _wheelie - delta)
	if _air <= 0.0:
		_flips = 0  # (a hop too short to be praised)
	var floating: bool = out and _high <= 0.0 and space.here.planet.water_depth(global_position.normalized()) > FLOAT_DEPTH and _air < 0.2
	_ring.visible = floating
	_lean = lerpf(_lean, clampf(-_turning * speed * 0.055, -0.55, 0.55), 1.0 - exp(-9.0 * delta))
	if not is_ridden():
		_lean = 0.0 if floating or _high > 0.0 else 0.14  # on its stand
	# Leaning, its nose up or down in the air, on one wheel, or right over.
	var nose := clampf(_rising * 0.045, -0.35, 0.4) if _air > 0.08 else 0.0
	if _wheelie > 0.0:
		nose += 0.75 * sin(_wheelie / WHEELIE * PI)
	if _flip > 0.0:
		nose += TAU * smoothstep(0.0, 1.0, 1.0 - _flip / TURNING_OVER)
	var middle := Vector3(0.0, MIDDLE, 0.0) if _flip > 0.0 else Vector3(0.0, 0.0, 0.45 if _wheelie > 0.0 else 0.0)
	_shell.transform = _shell.transform * Transform3D(Basis(Vector3.BACK, _lean), Vector3.ZERO) \
			* Transform3D(Basis(Vector3.RIGHT, nose), middle) * Transform3D(Basis.IDENTITY, -middle)
	_hum.pitch_scale = 0.75 + speed * 0.05 + (0.25 if _air > 0.1 else 0.0)
