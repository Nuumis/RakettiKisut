extends Node3D
## Things that play a note when she steps on them or lands on them: the singing mushrooms (mushroom_places.gd) and the
## blocks of the cube planet (cube_places.gd). Each gives way a little under her, and a small star flies up.
##
##     var notes := Notes.new()
##     notes.world = world
##     notes.sound = func(k: int) -> void: ...            plays note number k
##     notes.add_pad(place, 0.42, 0.16, model)            a Transform3D (seen from the planet), radius and height, how it looks
##     notes.played.connect(...)                          played(k)

const Puffs := preload("res://scripts/puffs.gd")

signal played(which: int)

## Half tones over the first one: a major scale, up to the next do.
const SCALE := [0, 2, 4, 5, 7, 9, 11, 12]

var world: Node3D
var sound := Callable()
var pads: Array = []        # [node, radius, height, its model, seconds since it was played]

var _on := -1
var _in_air := false


static func pitch(k: int) -> float:
	return pow(2.0, SCALE[k % SCALE.size()] / 12.0)


## `square`: a block, not a cap.
func add_pad(place: Transform3D, radius: float, high: float, model: Node3D, square := false) -> void:
	var pad := Node3D.new()
	pad.transform = place
	add_child(pad)
	pad.add_child(model)
	# Its sides slope so that she walks up on it.
	var points := PackedVector3Array()
	var many := 4 if square else 10
	for k in many:
		var a := TAU * (k + 0.5) / many
		var out := Vector3(cos(a), 0.0, sin(a)) * (radius * (sqrt(2.0) if square else 1.0))
		points.append(out * 0.92 + Vector3.UP * high)
		# (Low round ones lie on slopes, too: their sides are longer.)
		points.append(out * (1.0 + (high * 1.1 if square or high > 0.3 else 0.50) / radius) - Vector3.UP * (0.05 if square or high > 0.3 else 0.11))
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	shape.shape = hull
	var body := StaticBody3D.new()
	body.add_child(shape)
	pad.add_child(body)
	pads.append([pad, radius, high, model, 9.0])


func _physics_process(delta: float) -> void:
	var her: CharacterBody3D = world.player
	for pad: Array in pads:
		if pad[4] < 1.0:
			pad[4] += delta
			var t: float = pad[4]
			var wave := cos(t * 22.0) * exp(-t * 6.0) * 0.32 if t < 1.0 else 0.0
			(pad[3] as Node3D).scale = Vector3(1.0 + wave * 0.35, 1.0 - wave, 1.0 + wave * 0.35)
	if her == null or pads.is_empty() or her.global_position.distance_squared_to((pads[0][0] as Node3D).global_position) > 200.0:
		return
	var there := -1
	for k in pads.size():
		var at: Vector3 = (pads[k][0] as Node3D).to_local(her.global_position)
		if Vector2(at.x, at.z).length() < float(pads[k][1]) * 1.12 and at.y > float(pads[k][2]) * 0.55 and at.y < float(pads[k][2]) + 0.30:
			there = k
	if not her.is_on_floor():
		_in_air = true
		if there < 0:
			_on = -1
		return
	if there >= 0 and (there != _on or _in_air):
		play(there)
	_on = there
	_in_air = false


func play(k: int) -> void:
	var pad: Node3D = pads[k][0]
	pads[k][4] = 0.0
	if sound.is_valid():
		sound.call(k)
	Puffs._fly(self, pad.to_global(Vector3(0.0, float(pads[k][2]) + 0.1, 0.0)), pad.to_global(Vector3(randf_range(-0.2, 0.2), 1.3, randf_range(-0.2, 0.2))), 0.05, Puffs.Mat.glow(Color("ffe27a")), 0.8)
	played.emit(k)
