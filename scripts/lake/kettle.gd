extends Node3D
## The kettle of the camp on its three poles: □ and she has a mug of cocoa. It is always full. camp.gd stands it there.

const Eating := preload("res://scripts/eating.gd")
const Clay := preload("res://scripts/clay.gd")
const FLAME := preload("res://shaders/flame.gdshader")

const REACH := 1.25
const SPOUT := Vector3(0.09, 0.60, -0.22)

var steam: Node3D

var _next := 0.0
var _time := 0.0
var _flames: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group("interactable")
	var ink := ShaderMaterial.new()
	ink.shader = FLAME
	for k in 3:
		var flame := MeshInstance3D.new()
		flame.mesh = Clay.mesh("prop_lake_flame")
		flame.material_override = ink
		flame.position = Vector3(0.09 * sin(k * 2.1), 0.05, 0.09 * cos(k * 2.1))
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)
		_flames.append(flame)


func reach_distance(from: Vector3) -> float:
	var far := from.distance_to(global_position) - 0.55
	return maxf(far, 0.1) + 0.5 if far < REACH else INF


func prompt() -> String:
	return "[E]  Kaada kaakaota"


func interact(who: Node) -> void:
	if who.has_node(^"Eating"):
		return
	Sfx.play("splash", -26.0, 1.7)
	var up := global_basis.y.normalized()
	for k in 3:
		steam.puff(to_global(SPOUT) + up * 0.05, up * (0.5 + 0.2 * k) + global_basis.x * randf_range(-0.12, 0.12), 0.09, 1.7, 0.6, 0.12 * k)
	Eating.start(who, "cocoa")


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 400.0:
		return
	_time += delta
	for k in _flames.size():
		var beat := _time * (5.0 + k) + k * 2.0
		_flames[k].scale = Vector3(0.62, 0.34 + 0.10 * sin(beat), 0.62)
		_flames[k].rotation = Vector3(0.0, k * 2.1 + _time * 0.6, 0.12 * sin(beat * 0.8))
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(0.7, 1.3)
		var up := global_basis.y.normalized()
		steam.puff(to_global(SPOUT), up * 0.55 - global_basis.z * 0.12, randf_range(0.05, 0.08), 1.5, 0.35)
