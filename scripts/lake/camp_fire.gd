extends "res://scripts/campfire.gd"
## The campfire of the lake camp: sculpted stones and logs, and tongues of flame that lick. A raw fish in her bag can be cooked here as at
## any campfire; without one it says nothing, because one sits down beside it and roasts sausages (roast.gd).

const Clay := preload("res://scripts/clay.gd")
const Props := preload("res://scripts/props.gd")
const FLAME := preload("res://shaders/flame.gdshader")

## [where from the middle, how high, how wide, turn]
const TONGUES := [[Vector2(0.0, 0.03), 0.95, 1.15, 0.0], [Vector2(-0.17, -0.05), 0.62, 0.88, 2.0], [Vector2(0.17, 0.0), 0.72, 0.92, 4.2], [Vector2(0.03, -0.17), 0.50, 0.76, 1.0], [Vector2(-0.03, 0.18), 0.52, 0.78, 3.4]]

var steam: Node3D

var _heat := 0.0
var _next_smoke := 0.0


func _build() -> void:
	add_child(Props.make("lake_fire"))
	var ink := ShaderMaterial.new()
	ink.shader = FLAME
	for it: Array in TONGUES:
		var flame := MeshInstance3D.new()
		flame.mesh = Clay.mesh("prop_lake_flame")
		flame.material_override = ink
		flame.position = Vector3(it[0].x, 0.09, it[0].y)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)
		_flames.append(flame)
	_spit = Build.pivot(self, Vector3(0.0, 1.0, 0.0))
	_spit.add_child(Decor.fish())
	_spit.visible = false


## The flames leap up for a moment.
func flare() -> void:
	_heat = 1.0


func reach_distance(from: Vector3) -> float:
	return super(from) if _cooking > 0.0 or Game.first_cookable() != "" else INF


func _process(delta: float) -> void:
	super(delta)
	_next_smoke -= delta
	if steam != null and _next_smoke <= 0.0:
		_next_smoke = randf_range(0.5, 0.8)
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_squared_to(global_position) < 500.0:
			var up := global_basis.y.normalized()
			steam.puff(global_position + up * 1.05 + global_basis.x * randf_range(-0.1, 0.1), up * 1.5 + global_basis.x * 0.15, randf_range(0.10, 0.16), 3.0, 0.30)
	_heat = move_toward(_heat, 0.0, delta * 0.9)
	for i in _flames.size():
		var it: Array = TONGUES[i]
		var beat := _time * (5.2 + i * 1.3) + i * 2.1
		# Each tongue leaps, thins out and starts again a little to the side.
		var leap := 0.5 + 0.5 * sin(beat) * cos(beat * 0.37 + i)
		_flames[i].scale = Vector3(it[2] * (1.08 - 0.22 * leap), it[1] * (0.74 + 0.42 * leap + 0.5 * _heat), it[2] * (1.08 - 0.22 * leap))
		_flames[i].rotation = Vector3(0.09 * sin(beat * 0.6), float(it[3]) + _time * 0.7, 0.10 * sin(beat * 0.8 + 1.0))
