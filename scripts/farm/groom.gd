extends "res://scripts/farm/work.gd"
## She brushes a pony: long strokes from its shoulder over its side, dust and sparkles fly, it leans toward the brush with
## closed eyes; and at the end she plaits something pretty into its mane (finery.gd), each time something else.
## pony.gd uses it; the brush comes from the box beside the paddock (brush_box.gd).

const Painted := preload("res://scripts/painted.gd")
const Finery := preload("res://scripts/farm/finery.gd")
const Wildlife := preload("res://scripts/wildlife.gd")

const STROKES := 5
const ONE := 0.78
const TIES := 2.3

var pony
var _walk := 0.4
var _place := Transform3D.IDENTITY
var _brush: Node3D
var _side := 1.0
var _heard := -1
var _tied := false


func start() -> void:
	begin()
	_side = 1.0 if seat.position.x >= 0.0 else -1.0
	_heard = -1
	_tied = false
	_place = Transform3D(Basis(Vector3.UP, PI * 0.5 * _side), Vector3(0.50 * _side, 0.0, 0.03))
	_walk = walk_time(_place.origin) + 0.12
	_brush = brush()
	add_child(_brush)
	show_round(func() -> Array: return [Vector3(0.0, 0.1, -0.1), 26.0 * _side, 1.95, 0.66, Vector3(0.0, 0.52, 0.0)], 1.1)


func _act(delta: float) -> void:
	var own = pony.critter.own
	if time < _walk:
		walk_round(_place.origin, _place.basis, 0.95, time / _walk, delta)
		_brush.position = before_her(0.34, 0.16)
		hold(1.0, _brush.position)
		return
	var t := time - _walk
	var ties := t > STROKES * ONE
	var goes := _place
	if ties:
		goes.origin.z = -0.23
	seat.transform = seat.transform.interpolate_with(goes, 1.0 - exp(-9.0 * delta))
	body.step_on(1.0, Vector3(0.08, 0.0, 0.0))
	body.step_on(-1.0, Vector3(-0.08, 0.0, 0.0))
	if not ties:
		var i := int(t / ONE)
		var u := fmod(t, ONE) / ONE
		# From its shoulder back along its side, lifted, and forward again.
		var along := smoothstep(0.0, 0.66, u) if u < 0.66 else 1.0 - smoothstep(0.66, 1.0, u)
		var off := 0.0 if u < 0.66 else sin((u - 0.66) / 0.34 * PI)
		var high: float = [0.52, 0.42, 0.56, 0.46, 0.54][i % 5]
		var bulge := 0.165 - pow((high - 0.46) / 0.19, 2.0) * 0.06
		var spot := Vector3(_side * (bulge + 0.015 + off * 0.10), high + off * 0.05 - along * 0.03, lerpf(-0.16, 0.20, along))
		_brush.transform = Transform3D(Basis(Vector3.BACK, -_side * (PI * 0.5 - (high - 0.46) * 2.0)), spot)
		body.want([0.08, 0.08, 0.16, 0.16, 0.6, 0.6, 0.2, 0.2, 0.5, 0.5, 0.04, -0.12 - 0.08 * along])
		hold(1.0 if _side < 0.0 else -1.0, spot + Vector3(_side * 0.035, 0.012, 0.0))
		hold(-1.0 if _side < 0.0 else 1.0, Vector3(_side * 0.17, 0.60, -0.10))
		body.head_goal = Vector3(-0.12, (along - 0.4) * -0.5 * _side, 0.0)
		if u < 0.6 and _heard != i:
			_heard = i
			Sfx.play("cloth", -11.0, 0.95 + 0.07 * (i % 3))
			puff(spot + Vector3(_side * 0.04, 0.02, 0.0), [Color("f6e7c8"), Color("d8bf98")], 4, 0.16, 0.6)
			if i == 1:
				own.begin("bliss")
		own.stroked = 1.0
		body.laugh = i >= 2
		return
	# Both hands in its mane: a twist, and there it is.
	var k := t - STROKES * ONE
	if is_instance_valid(_brush):
		_brush.queue_free()
		_brush = null
	if k > 1.05:
		# A step back to look at it, and she claps her hands.
		goes.origin = Vector3(0.66 * _side, 0.0, -0.36)
		seat.transform = seat.transform.interpolate_with(goes, 1.0 - exp(-5.0 * delta))
		var clap := absf(sin(k * 9.0)) * 0.10
		body.want([0.03, 0.03, 0.06, 0.06, 0.9, 0.9, 0.2, 0.2, 0.6, 0.6, 0.04, 0.03])
		body.up_goal = 0.02 * absf(sin(k * 9.0))
		hold(1.0, seat.transform * Vector3(0.012 + clap, 0.60, -0.24))
		hold(-1.0, seat.transform * Vector3(-0.012 - clap, 0.60, -0.24))
		body.head_goal = Vector3(0.05, 0.0, 0.16)
		if k > TIES:
			let_go(Vector3.ZERO)
		return
	var twist := 0.02 * sin(k * 15.0) * (1.0 - smoothstep(0.7, 0.9, k))
	var mane := Vector3(_side * 0.145, 0.655, -0.26)
	body.want([0.02, 0.02, 0.05, 0.05, 1.4, 1.4, 0.2, 0.2, 0.4, 0.4, 0.02, -0.08])
	body.up_goal = 0.03
	hold(1.0, mane + Vector3(0.0, twist, 0.035))
	hold(-1.0, mane + Vector3(0.0, -twist, -0.035))
	body.head_goal = Vector3(0.10, 0.0, 0.10 * sin(k * 3.0))
	body.laugh = true
	if k > 0.8 and not _tied:
		_tied = true
		pony.wear(int(Game.extra.get("pony_finery", {}).get(pony.called, -1)) + 1)
		Sfx.play("sparkle", -7.0, 1.15)
		Puffs.stars(world, to_global(Vector3(0.0, 0.85, -0.3)), global_basis.y)
		own.begin("mane")
		Wildlife.heart(world, to_global(Vector3(0.0, 1.2, -0.45)), global_basis.y)


func _stopped() -> void:
	if is_instance_valid(_brush):
		_brush.queue_free()
	_brush = null
	body.up_goal = 0.0
	body.laugh = false
	pony.critter.own.stroked = 0.0
	pony.brushed()


## A round-backed brush with a strap; its bristles look down (-Y).
static func brush() -> Node3D:
	var p := Painted.new()
	for it: Array in [[0.010, Vector3(0.036, 0.016, 0.060), [Color("c4824c"), Color("8d5733")]], [-0.008, Vector3(0.031, 0.016, 0.054), [Color("f3e0b8"), Color("c9ad80")]]]:
		p.add(Painted.ball(1.0, 14, 7), Transform3D(Basis.from_scale(it[1]), Vector3(0.0, it[0], 0.0)), it[2])
	p.add(Painted.bar([Vector3(-0.037, 0.010, 0.0), Vector3(-0.026, 0.036, 0.0), Vector3(0.0, 0.043, 0.0), Vector3(0.026, 0.036, 0.0), Vector3(0.037, 0.010, 0.0)], 0.024, 0.005, Vector3.UP, 0.002), Transform3D.IDENTITY, [Color("d9483f"), Color("9d2f36")])
	return p.shown(true)
