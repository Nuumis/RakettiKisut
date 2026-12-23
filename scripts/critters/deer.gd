extends "res://scripts/critters/four_legs.gd"
## The deer: the buck with his antlers, the doe and the fawn (KIN in critter.gd). White ones and brown ones
## with glowing antlers live on the sakura planet; coat 2 is the plain brown deer of the woods.

const Critter := preload("res://scripts/critter.gd")

const HABIT := ["ground", 1.0, 10.0]
const VOICE := "bleat"
const FOOD := ["apple", "berries", "carrot"]

const COATS := [
	{"fur": [Color("fff6f0"), Color("dcc6cf")], "pale": [Color("ffffff"), Color("ecdce2")], "hoof": [Color("a58a94"), Color("75606c")], "ear": [Color("ffd2d6"), Color("d8a0ac")],
			"nose": [Color("6e4650"), Color("4a2e38")], "spot": [Color("ffe3e6"), Color("e2bcc8")]},
	{"fur": [Color("a8714c"), Color("744733")], "pale": [Color("fff0dc"), Color("d3b697")], "spot": [Color("ffeccf"), Color("d0ae8c")]},
	{"fur": [Color("b9784e"), Color("85503a")]},
]


func build() -> void:
	var coat: int = critter.variant % COATS.size()
	var little: bool = critter.species == "fawn"
	model = critter.species
	colors = COATS[coat]
	look = {"eyes": [Color("8a5638"), Color("40231a")], "fuzz": Vector2(0.09, 46.0), "plain": not little and coat != 1,
			"ring": [Color("fff3e2"), Color("dcc4ac")] if coat > 0 else [Color("ffffff"), Color("ecdce2")], "ring_wide": 0.30}
	numbers = {
		"gaits": ["walk", "trot", "leap"], "changes": [0.60, 1.35],
		"stand": {K.TAIL_UP: -0.05},
		"nose_up": true, "graze": Vector2(2.30, 1.25), "dip": 0.52, "eat": {K.HEAD_YAW: 0.05},
		"hooves": true, "instead": {"sit": "lie"},
		"lie": {K.NECK: 0.05},
		"sleep": {K.CURL: 0.55, K.NECK: -0.95, K.NECK_YAW: 1.9, K.HEAD: -0.30, K.HEAD_YAW: 2.35, K.TAIL_YAW: 0.0, K.TAIL_TURN: 0.0, K.EARS: 0.35},
		"alert": {K.NECK: 0.22, K.TAIL_UP: 0.9, K.EARS: -0.10},
		"turn": 1.35, "tail": [0.05, 2.1, 0.30], "ears": 0.9,
		"idle": ["sniff", "shake", "yawn", "sniff"], "idle_lie": ["yawn", "sniff"],
		"often": Vector2(6.0, 16.0),
	}
	happy = "pronk" if little else "nuzzle"
	super()
	if critter.species == "doe":
		return
	# The buck's antlers, or the two little knobs of a fawn.
	var crown := hang_on("head")
	crown.position += Clay.mark(model, "crown")
	var light: Color = Critter.ANTLER_LIGHT[coat % 2]
	var shines := coat < 2
	if not little:
		var horns := Clay.still(crown, "antlers", {}, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.15)
		if shines:
			horns.material_override = Mat.glow(light)
			_soft(Critter.halo(crown, light, Vector3(0.0, 0.27, -0.02), 1.15))
	elif shines:
		for side: float in [-1.0, 1.0]:
			Critter.stick(crown, Vector3(0.030 * side, -0.015, 0.0), Vector3(0.042 * side, 0.052, 0.004), 0.013, 0.010, Mat.glow(light))
			Build.sphere(crown, 0.0165, Mat.glow(light), Vector3(0.043 * side, 0.060, 0.004), Vector3.ONE, 7)
		Build.bake(crown)
		_soft(Critter.halo(crown, light, Vector3(0.0, 0.05, 0.0), 0.50))


## In a herd many of these lights overlap: each of them is only a breath.
func _soft(light: MeshInstance3D) -> void:
	(light.mesh.surface_get_material(0) if light.material_override == null else light.material_override).set_shader_parameter(&"strength", 0.085)
