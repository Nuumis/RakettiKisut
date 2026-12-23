extends Node3D
## A monkey of the jungle planet (Viidakkoplaneetta) that talks, sits or races on a dirt bike (bike_track.gd).
## It faces -Z and what it sits on is at this node's position. Set `coat` and `pose` before adding it.
##
## Its body is the same critter as that of the wild ones that stroll about (critters/monkey.gd).

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Voices := preload("res://scripts/voices.gd")
const Critter := preload("res://scripts/critter.gd")

## Each coat: [fur, face and tummy].
const COATS := [
	[[Color("a06a42"), Color("71462c")], [Color("f6d9b4"), Color("d3ad86")]],
	[[Color("6b4a3c"), Color("472e26")], [Color("eec6a0"), Color("c69a76")]],
	[[Color("e0a14e"), Color("b07434")], [Color("fdebc8"), Color("dcc096")]],
	[[Color("8a8f9c"), Color("5f6470")], [Color("f4e0d0"), Color("cfb4a4")]],
	[[Color("c4693e"), Color("8e452b")], [Color("fbdcbc"), Color("d8ae8c")]],
]

var coat := 0
## "sit" on the ground, "ride" with its hands on the handlebars, or "hug" (the
## little one that holds on to somebody's back).
var pose := "sit"
## True makes it turn its head toward `watch_point` (a point in the world).
var watching := false
var watch_point := Vector3.ZERO
## Whose voice it has (voices.gd).
var voice := "Apina"
## A racer leans its head into the turns.
var lean := 0.0

var _critter: Node3D
var _bubble: Label3D
var _pop: Tween
var _say_left := 0.0


func _ready() -> void:
	_critter = Critter.new()
	_critter.species = "monkey"
	_critter.variant = coat
	_critter.mood = pose
	add_child(_critter)
	_bubble = Label3D.new()
	_bubble.font_size = 56
	_bubble.pixel_size = 0.006
	_bubble.modulate = Pal.COFFEE
	_bubble.outline_size = 16
	_bubble.outline_modulate = Pal.WHITE[0]
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.position = Vector3(0.0, 1.15, 0.0)
	_bubble.visible = false
	add_child(_bubble)


## A few words over its head.
func say(text: String, seconds := 1.6) -> void:
	var words := Voices.find(voice, text)
	var camera := get_viewport().get_camera_3d()
	if words != null and camera != null:
		# Each has its own voice, a little higher or lower than the others.
		Sfx.call_out(self, words, camera.global_position.distance_to(global_position), Voices.pitch(voice) * (0.92 + 0.04 * (get_instance_id() / 64 % 5)))
	_bubble.text = text
	_bubble.visible = true
	_say_left = seconds
	_critter.own.begin("cheer")
	if _pop != null:
		_pop.kill()
	_bubble.scale = Vector3.ONE * 0.5
	_pop = create_tween()
	_pop.tween_property(_bubble, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Both arms up in the air for a moment.
func cheer() -> void:
	_critter.own.begin("cheer")


## Something on its head, for example a flower behind its ear; `at` is seen from the monkey that stands on all fours.
func put_on_head(thing: Node3D, at: Vector3) -> void:
	_critter.own.hang_on("head").add_child(thing)
	thing.position = at


func _process(delta: float) -> void:
	if _say_left > 0.0:
		_say_left -= delta
		if _say_left <= 0.0:
			_bubble.visible = false
	_critter.watching = watching and pose != "ride"
	_critter.watch_point = watch_point
	_critter.own.lean = lean
