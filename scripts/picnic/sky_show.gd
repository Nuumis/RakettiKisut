extends MeshInstance3D
## What one sees when one lies on the picnic blanket and looks up (outing.gd): a cloud that turns into a cat, a fish,
## a rocket; by night the stars join hands and make the same things. One flat sheet, far away.
##
##   var sky := SkyShow.new(); sky.stars = it_is_dark; sky.first = ["cat"]; add_child(sky)
##   sky.next()      somebody blows at it (or a star falls): it becomes the next thing
##   sky.shown       what it is now ("" while it is only a cloud)
##   sky.became      signal: now one sees what it is

const Shade := preload("res://shaders/picnic_sky.gdshader")
const MANY := 16

## The clouds: round puffs [east, up, how big], and eyes and the like [east, up, how wide, how high].
const CLOUDS := {
	"cat": [[[0, -0.12, 0.46], [-0.27, -0.2, 0.34], [0.27, -0.2, 0.34], [-0.36, 0.2, 0.22], [0.36, 0.2, 0.22], [-0.42, 0.42, 0.14], [0.42, 0.42, 0.14], [-0.46, 0.60, 0.075], [0.46, 0.60, 0.075], [0, 0.12, 0.3], [0.98, -0.5, 0.17], [0.76, -0.56, 0.18], [1.1, -0.28, 0.13], [1.08, -0.06, 0.1], [0.56, -0.5, 0.17]],
			[[-0.21, -0.04, 0.052, 0.085], [0.21, -0.04, 0.052, 0.085], [0, -0.22, 0.06, 0.04]]],
	"fish": [[[-0.1, 0, 0.42], [-0.42, 0, 0.34], [0.22, 0, 0.35], [0.48, 0, 0.23], [0.68, 0.02, 0.14], [0.88, 0.2, 0.17], [0.88, -0.18, 0.17], [1.02, 0.38, 0.12], [1.02, -0.36, 0.12], [-0.05, 0.44, 0.18], [0.16, 0.42, 0.12], [-0.68, -0.02, 0.17], [-0.02, -0.42, 0.12], [-1.12, 0.34, 0.07], [-1.02, 0.56, 0.05]],
			[[-0.5, 0.1, 0.055, 0.075]]],
	"rabbit": [[[-0.42, -0.02, 0.34], [-0.62, -0.1, 0.22], [-0.32, 0.32, 0.15], [-0.26, 0.52, 0.145], [-0.19, 0.72, 0.125], [-0.58, 0.32, 0.15], [-0.62, 0.52, 0.14], [-0.64, 0.72, 0.12], [0.02, -0.42, 0.38], [0.36, -0.44, 0.40], [0.62, -0.42, 0.3], [0.92, -0.3, 0.17], [-0.3, -0.62, 0.18], [0.5, -0.7, 0.18]],
			[[-0.54, 0.06, 0.05, 0.075], [-0.8, -0.05, 0.035, 0.03]]],
	"duck": [[[-0.5, 0.36, 0.30], [-0.42, 0.1, 0.24], [-0.2, -0.22, 0.38], [0.12, -0.3, 0.42], [0.44, -0.26, 0.36], [0.7, -0.06, 0.22], [0.88, 0.12, 0.14], [-0.82, 0.32, 0.12], [-0.96, 0.29, 0.085], [-0.4, -0.38, 0.28], [0.2, -0.04, 0.24]],
			[[-0.56, 0.44, 0.05, 0.07]]],
	"heart": [[[-0.36, 0.26, 0.36], [0.36, 0.26, 0.36], [-0.2, 0.02, 0.36], [0.2, 0.02, 0.36], [0, -0.22, 0.32], [0, -0.48, 0.2], [0, -0.68, 0.11], [-0.24, -0.24, 0.22], [0.24, -0.24, 0.22]], []],
	"rocket": [[[0, 0.82, 0.09], [0, 0.62, 0.18], [0, 0.38, 0.27], [0, 0.1, 0.31], [0, -0.18, 0.31], [0, -0.42, 0.26], [-0.36, -0.36, 0.17], [0.36, -0.36, 0.17], [-0.46, -0.58, 0.12], [0.46, -0.58, 0.12], [0, -0.78, 0.13], [0.14, -0.94, 0.09], [-0.12, -0.98, 0.07]],
			[[0, 0.28, 0.12, 0.12]]],
	"paw": [[[0, -0.30, 0.34], [-0.24, -0.42, 0.24], [0.24, -0.42, 0.24], [0, -0.1, 0.24], [-0.68, 0.02, 0.165], [-0.68, 0.12, 0.15], [-0.27, 0.46, 0.18], [-0.27, 0.58, 0.16], [0.27, 0.46, 0.18], [0.27, 0.58, 0.16], [0.68, 0.02, 0.165], [0.68, 0.12, 0.15]], []],
	"whale": [[[-0.4, -0.12, 0.42], [-0.06, -0.12, 0.42], [0.26, -0.2, 0.34], [0.54, -0.22, 0.24], [0.76, -0.1, 0.16], [0.88, 0.1, 0.13], [0.74, 0.32, 0.13], [1.06, 0.28, 0.13], [-0.66, -0.24, 0.26], [-0.36, 0.42, 0.06], [-0.36, 0.58, 0.08], [-0.52, 0.72, 0.1], [-0.2, 0.72, 0.1], [-0.1, -0.5, 0.14]],
			[[-0.58, -0.02, 0.05, 0.07]]],
	"bear": [[[0, -0.02, 0.48], [-0.24, -0.12, 0.36], [0.24, -0.12, 0.36], [-0.42, 0.44, 0.19], [0.42, 0.44, 0.19], [0, -0.28, 0.32]],
			[[-0.2, 0.1, 0.05, 0.075], [0.2, 0.1, 0.05, 0.075], [0, -0.12, 0.1, 0.065]]],
	"snail": [[[0.18, 0.1, 0.46], [0.18, 0.1, 0.3], [-0.2, -0.46, 0.2], [0.16, -0.48, 0.2], [0.5, -0.5, 0.18], [0.8, -0.54, 0.12], [1.0, -0.57, 0.07], [-0.52, -0.38, 0.2], [-0.62, -0.12, 0.2], [-0.74, 0.12, 0.07], [-0.52, 0.12, 0.07], [-0.8, 0.28, 0.08], [-0.48, 0.28, 0.08]],
			[[-0.7, -0.1, 0.045, 0.065], [0.18, 0.1, 0.1, 0.1]]],
}
## The figures of stars: [east, up, how bright, 1 if a line comes from the one before].
const STARS := {
	"cat": [[-0.5, -0.1, .05, 0], [-0.5, 0.62, .04, 1], [-0.2, 0.36, .035, 1], [0.2, 0.36, .035, 1], [0.5, 0.62, .05, 1], [0.5, -0.1, .04, 1], [0.26, -0.44, .035, 1], [-0.26, -0.44, .04, 1], [-0.5, -0.1, .05, 1], [-0.2, 0.04, .045, 0], [0.2, 0.04, .045, 0], [0, -0.16, .03, 0]],
	"fish": [[1.0, 0.36, .045, 0], [0.55, 0.0, .04, 1], [0.1, 0.36, .035, 1], [-0.4, 0.34, .035, 1], [-0.86, 0.02, .05, 1], [-0.4, -0.32, .035, 1], [0.1, -0.34, .035, 1], [0.55, 0.0, .04, 1], [1.0, -0.36, .045, 1], [1.0, 0.36, .045, 1], [-0.5, 0.08, .045, 0], [-0.95, 0.42, .028, 0], [-1.06, 0.62, .022, 0]],
	"rocket": [[0, 0.86, .055, 0], [0.26, 0.4, .035, 1], [0.26, -0.3, .035, 1], [0.54, -0.64, .045, 1], [0.0, -0.44, .035, 1], [-0.54, -0.64, .045, 1], [-0.26, -0.3, .035, 1], [-0.26, 0.4, .035, 1], [0, 0.86, .055, 1], [0, 0.2, .06, 0], [0.0, -0.76, .035, 0], [0.12, -0.92, .025, 0], [-0.1, -1.0, .022, 0]],
	"heart": [[0, -0.7, .05, 0], [-0.5, -0.16, .035, 1], [-0.7, 0.26, .045, 1], [-0.46, 0.6, .035, 1], [-0.16, 0.56, .035, 1], [0, 0.32, .045, 1], [0.16, 0.56, .035, 1], [0.46, 0.6, .035, 1], [0.7, 0.26, .045, 1], [0.5, -0.16, .035, 1], [0, -0.7, .05, 1]],
	"rabbit": [[-0.62, -0.1, .045, 0], [-0.52, 0.2, .035, 1], [-0.62, 0.8, .045, 1], [-0.38, 0.3, .035, 1], [-0.16, 0.82, .045, 1], [-0.16, 0.14, .035, 1], [0.34, 0.04, .035, 1], [0.76, -0.3, .045, 1], [0.6, -0.68, .035, 1], [-0.3, -0.66, .04, 1], [-0.3, -0.3, .03, 1], [-0.62, -0.1, .045, 1], [-0.4, 0.04, .04, 0], [0.96, -0.2, .05, 0]],
	"whale": [[-0.86, -0.1, .045, 0], [-0.6, 0.24, .035, 1], [-0.1, 0.3, .04, 1], [0.44, 0.04, .035, 1], [0.8, 0.2, .035, 1], [0.7, 0.56, .045, 1], [0.94, 0.4, .03, 1], [1.2, 0.54, .045, 1], [1.0, 0.1, .035, 1], [0.6, -0.36, .035, 1], [-0.1, -0.48, .04, 1], [-0.7, -0.38, .035, 1], [-0.86, -0.1, .045, 1], [-0.58, 0.0, .04, 0], [-0.4, 0.56, .03, 0], [-0.3, 0.76, .035, 1]],
}

signal became(what: String)

var stars := false
## These are shown before the others.
var first: Array = []
var shown := ""

var _paint := ShaderMaterial.new()
var _queue: Array = []
var _from := PackedVector4Array()
var _to := PackedVector4Array()
var _marks := PackedVector4Array()
var _turning := -1.0
var _next := ""
var _here := 0.0
var _stir := 0.0
var _marks_here := 0.0
var _drawn := 0.0
var _told := true


func _init() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3.2, 2.4)
	mesh = sheet
	_paint.shader = Shade
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0


func _ready() -> void:
	_paint.set_shader_parameter(&"stars", stars)
	if stars:
		_paint.set_shader_parameter(&"lit", Color("fff3c4"))
	_from = _plain()
	_to = _from
	_marks.resize(4)
	_show()


## Only a cloud yet: some puffs side by side.
func _plain() -> PackedVector4Array:
	var out := PackedVector4Array()
	for k in MANY:
		var x := lerpf(-1.05, 1.05, (k + 0.5) / MANY)
		var high := 1.0 - absf(x) / 1.2
		out.append(Vector4(x, -0.1 + 0.3 * high * sin(k * 2.4), 0.14 + 0.24 * high, 0.0))
	return out


func names() -> Array:
	return (STARS if stars else CLOUDS).keys()


func next() -> void:
	if _turning >= 0.0 and _turning < 0.8:
		return
	if _queue.is_empty():
		_queue = names().filter(func(n: String) -> bool: return n != shown and not n in first)
		_queue.shuffle()
		for id: String in first:
			if id != shown and id in names():
				_queue.push_front(id)
		first = []
	_next = _queue.pop_front()
	_turning = 0.0
	_stir = 1.0
	_told = false
	_from = _now()


## A star falls across the sky.
func fall() -> void:
	var tail := MeshInstance3D.new()
	var sheet := PrismMesh.new()
	sheet.size = Vector3(0.035, 0.75, 0.001)
	tail.mesh = sheet
	tail.material_override = preload("res://scripts/mat.gd").glow(Color("fff3c4"))
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tail)
	var from := Vector3(1.5, 1.15, 0.02)
	var to := Vector3(-1.2, 0.15, 0.02)
	tail.basis = Basis(Vector3.BACK, (to - from).angle_to(Vector3.DOWN) * -1.0)
	var way := tail.basis
	var fly := tail.create_tween()
	fly.tween_method(func(k: float) -> void: tail.transform = Transform3D(way.scaled_local(Vector3(1.0, sin(k * PI) + 0.02, 1.0)), from.lerp(to, k)), 0.0, 1.0, 0.75)
	fly.tween_callback(tail.queue_free)


func _now() -> PackedVector4Array:
	if _turning < 0.0:
		return _to
	var k := smoothstep(0.0, 1.0, _turning)
	var out := PackedVector4Array()
	for i in MANY:
		out.append(_from[i].lerp(_to[i], k))
	return out


func _shape(id: String) -> PackedVector4Array:
	var list: Array = STARS[id] if stars else CLOUDS[id][0]
	var out := PackedVector4Array()
	for i in MANY:
		if i < list.size():
			out.append(Vector4(list[i][0], list[i][1], list[i][2], list[i][3] if stars else 0.0))
		elif stars:
			out.append(Vector4.ZERO)
		else:
			# (Those that are left over hide inside the others.)
			var in_it: Array = list[i % list.size()]
			out.append(Vector4(in_it[0], in_it[1], in_it[2] * 0.7, 0.0))
	return out


func _process(delta: float) -> void:
	_here = move_toward(_here, 1.0, delta * 0.55)
	_stir = move_toward(_stir, 0.0, delta * 0.8)
	if _next != "" and _stir < 0.75 and (_marks_here <= 0.0 or stars):
		# The old one lets go, the new one begins.
		if not stars or _drawn <= 0.0:
			_from = _to if _from.is_empty() else _from
			_to = _shape(_next)
			if stars:
				_from = _to
			_marks.fill(Vector4.ZERO)
			if not stars:
				var eyes: Array = CLOUDS[_next][1]
				for i in eyes.size():
					_marks[i] = Vector4(eyes[i][0], eyes[i][1], eyes[i][2], eyes[i][3])
			shown = _next
			_next = ""
			_turning = 0.0
	if stars:
		_drawn = move_toward(_drawn, 0.0 if _next != "" else (1.0 if shown != "" else 0.0), delta * (2.6 if _next != "" else 0.5))
	if _next == "" and shown != "" and _turning >= 0.0:
		_turning = minf(_turning + delta / 2.0, 1.0)
	var done := _next == "" and shown != "" and (_drawn >= 0.95 if stars else _turning >= 0.82)
	_marks_here = move_toward(_marks_here, 1.0 if done else 0.0, delta * 3.2)
	if done and not _told:
		_told = true
		became.emit(shown)
	_show()


func _show() -> void:
	_paint.set_shader_parameter(&"puffs", _now())
	_paint.set_shader_parameter(&"marks", _marks)
	_paint.set_shader_parameter(&"marks_here", _marks_here)
	_paint.set_shader_parameter(&"here", smoothstep(0.0, 1.0, _here))
	_paint.set_shader_parameter(&"drawn", _drawn)
	_paint.set_shader_parameter(&"stirred", smoothstep(0.0, 1.0, _stir))
