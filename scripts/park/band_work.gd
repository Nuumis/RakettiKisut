extends "res://scripts/cat_works/work.gd"
## Two cats of the band in the park, who play what stands before them on the stage (band.gd):
##   "park_drum"    the drum .30 ahead (its skin .345 up) and a cymbal to its right
##   "park_horn"    the horn on its stand, its mouthpiece .47 up and .17 ahead
## Whether they play now is told by the meta "plays" of the body (walking_cat.gd); its `beat` is the time.
## [listed in cat_works/all.gd]

var horn := false
var _on := 0.0


static func make(what: String) -> RefCounted:
	var one := new()
	one.horn = what == "park_horn"
	return one


func _init() -> void:
	pose = "upright"
	seats = []
	lengths = {"play": 600.0}
	main = ["play"]
	still = "play"
	waver = RIGHT


func _beats() -> float:
	return float(cat.get_meta("beats", 0.0))


func move(p: PackedFloat32Array) -> void:
	_on = move_toward(_on, 1.0 if cat.get_meta("plays", false) else 0.0, 0.05)
	var b := _beats()
	var sway := sin(b * PI * 0.5) * _on
	p[K.LEAN] += 0.10 * sway
	p[K.HIP_Y] += 0.010 * absf(sin(b * PI)) * _on
	p[K.HEAD_ROLL] += 0.14 * sway
	p[K.TAIL_YAW] += 0.5 * sin(b * PI * 0.5) * _on
	if horn:
		p[K.HEAD] -= 0.10 * _on * maxf(0.0, sin(b * PI))
		p[K.LID] = lerpf(p[K.LID], -0.2, _on * 0.8)
	else:
		bliss(p, 0.8 * _on)


func hands() -> void:
	var b := _beats()
	if horn:
		for k in 2:
			var s := -1.0 if k == LEFT else 1.0
			var push := 0.012 * maxf(0.0, sin(b * PI + k * PI)) * _on
			paw(k, Vector3(0.050 * s, 0.40 - push, -0.255), Vector3(-0.2 * s, 0.25, -1.0), Vector3(-s, 0.0, 0.0), f.basis * Vector3(s, -0.9, 0.3))
		return
	for k in 2:
		var s := -1.0 if k == LEFT else 1.0
		# The left paw strikes on one and three, the right one in between, and now and then the cymbal.
		var turn := fposmod(b * 0.5 + (0.0 if k == LEFT else 0.5), 1.0)
		var up_ := 0.13 * pow(sin(turn * PI), 0.8) * _on
		var where := Vector3(0.075 * s, 0.372 + up_, -0.27)
		if k == RIGHT and int(floorf(b * 0.5 + 0.5)) % 4 == 3 and _on > 0.5:
			where = Vector3(0.27, 0.485 + up_, -0.26)
		paw(k, where, Vector3(0.0, 0.25 * _on * sin(turn * PI), -1.0), Vector3(0.0, -1.0, 0.0), f.basis * Vector3(s, -0.8, 0.4))
