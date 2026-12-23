extends Node3D
## The grooming box on the fence of the ponies: □ and the brush is in her hand, and now □ brushes the pony she stands beside
## (groom.gd). When a pony has been brushed, the brush lies in its box again.

const Painted := preload("res://scripts/painted.gd")
const Groom := preload("res://scripts/farm/groom.gd")

const WOOD := [Color("d8a86c"), Color("9c7145")]
const RIM := [Color("c4473c"), Color("8c2f35")]
const HANDLE := [Color("a87b4d"), Color("7a5537")]

var world
var _lies: Node3D
var _carried: Node3D


func _ready() -> void:
	add_to_group("interactable")
	add_child(_box())
	_lies = Groom.brush()
	_lies.transform = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.25), Vector3(-0.07, 0.385, 0.0))
	add_child(_lies)


func carries_brush() -> bool:
	return is_instance_valid(_carried)


func reach_distance(from: Vector3) -> float:
	if world.player.riding:
		return INF
	var at := to_local(from)
	return Vector2(at.x, at.z).length() * 0.8 if absf(at.y) < 0.8 else INF


func prompt() -> String:
	return "[E]  Vie harja takaisin" if carries_brush() else "[E]  Ota harja"


func interact(_who: Node) -> void:
	if carries_brush():
		put_back()
		return
	_carried = Node3D.new()
	var it := Groom.brush()
	it.transform = Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-0.012, -0.05, 0.0))
	_carried.add_child(it)
	world.player.girl.hold_thing(_carried)
	Sfx.play("pop", -10.0, 1.1)


func put_back() -> void:
	if carries_brush():
		world.player.girl.hold_thing(null)
	_carried = null


func _process(_delta: float) -> void:
	if carries_brush():
		var girl: Node3D = world.player
		if girl.riding or girl.swimming or world.planet.arc(girl.global_position.normalized(), global_position.normalized()) > 30.0:
			put_back()
	_lies.visible = not carries_brush()


## A wooden box with a handle, on a stump of a post, with a comb, ribbons and a bottle in it.
func _box() -> Node3D:
	var p := Painted.new()
	p.add(Painted.tube([Vector3(0.0, -0.15, 0.0), Vector3(0.012, 0.10, 0.004), Vector3(0.0, 0.29, 0.0)], [0.105, 0.088, 0.096], 11, 3), Transform3D.IDENTITY, [Color("8d6a4c"), Color("614536")])
	p.add(Painted.block(Vector3(0.40, 0.03, 0.25), 0.012), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.300, 0.0)), WOOD)
	for s: float in [-1.0, 1.0]:
		p.add(Painted.block(Vector3(0.40, 0.095, 0.022), 0.008), Transform3D(Basis(Vector3.RIGHT, s * 0.10), Vector3(0.0, 0.355, s * 0.120)), WOOD)
		p.add(Painted.plate(PackedVector2Array([Vector2(-0.120, -0.045), Vector2(0.120, -0.045), Vector2(0.128, 0.050), Vector2(0.050, 0.075), Vector2(0.028, 0.170), Vector2(-0.028, 0.170), Vector2(-0.050, 0.075), Vector2(-0.128, 0.050)]), 0.022, 0.007), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * 0.196, 0.355, 0.0)), RIM)
	p.add(Painted.tube([Vector3(-0.205, 0.500, 0.0), Vector3(0.0, 0.507, 0.0), Vector3(0.205, 0.500, 0.0)], 0.013, 8, 2), Transform3D.IDENTITY, HANDLE)
	# A comb, a bottle, and ribbons that hang over the edge.
	p.add(Painted.block(Vector3(0.085, 0.022, 0.012), 0.004), Transform3D(Basis(Vector3.BACK, 1.1), Vector3(0.065, 0.400, 0.062)), [Color("7ba7cf"), Color("4b7299")])
	for i in 6:
		p.add(Painted.block(Vector3(0.006, 0.030, 0.007), 0.002), Transform3D(Basis(Vector3.BACK, 1.1), Vector3(0.065, 0.400, 0.062)) * Transform3D(Basis.IDENTITY, Vector3(-0.036 + 0.0145 * i, -0.022, 0.0)), [Color("7ba7cf"), Color("4b7299")])
	p.add(Painted.lathe([Vector2(0.026, 0.0), Vector2(0.029, 0.012), Vector2(0.029, 0.065), Vector2(0.012, 0.085), Vector2(0.012, 0.100), Vector2(0.0, 0.102)], 12), Transform3D(Basis(Vector3.BACK, -0.12), Vector3(0.130, 0.315, -0.040)), [Color("9dc58a"), Color("66905d")])
	var i := 0
	for color: Array in [[Color("f2a3ac"), Color("c4707f")], [Color("f6c945"), Color("c08f2c")], [Color("d9483f"), Color("9d2f36")]]:
		var x := 0.02 + 0.040 * i
		p.add(Painted.bar([Vector3(x, 0.395, -0.070), Vector3(x + 0.004, 0.414, -0.126), Vector3(x + 0.006, 0.385, -0.150), Vector3(x - 0.006, 0.310 - 0.02 * i, -0.156), Vector3(x + 0.012, 0.245 - 0.02 * i, -0.150)], 0.026, 0.005, Vector3.BACK, 0.0015), Transform3D.IDENTITY, color)
		i += 1
	return p.shown(true)


static func sample(_list := "") -> Dictionary:
	return {"box": load("res://scripts/farm/brush_box.gd").new()._box(), "brush": Groom.brush()}
