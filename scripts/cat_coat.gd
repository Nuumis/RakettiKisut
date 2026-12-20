extends RefCounted
## What a cat's fur looks like. Makes the material for cat.gdshader from a coat
## (the variables at the top of walking_cat.gd) and remembers it: cats with the
## same build and the same coat share one.

const Pal := preload("res://scripts/pal.gd")
const SKIN_SHADER := preload("res://shaders/cat.gdshader")

## Eye colours, as [lit, shade] pairs.
const GREEN := [Color("a9cf6a"), Color("7aa04a")]
const AMBER := [Color("f4b84a"), Color("cc8a30")]
const BLUE := [Color("8fc7e6"), Color("5e97bf")]
const YELLOW := [Color("f0dc6c"), Color("c4a942")]
const COPPER := [Color("e58f48"), Color("b96632")]
const PINK := [Color("f2a79c"), Color("d07f7c")]

## Where the patches of a many-coloured cat are, on an ordinary cat: over one
## ear and eye, on the other ear, on the shoulder, the back, the rump and the
## root of the tail. [where, how big, which of the cat's patch colours].
const PATCHES := [
	[Vector3(-0.072, 0.385, -0.200), 0.066, 0], [Vector3(0.075, 0.420, -0.190), 0.052, 1],
	[Vector3(0.062, 0.272, -0.070), 0.058, 1], [Vector3(-0.030, 0.295, 0.030), 0.062, 2],
	[Vector3(0.045, 0.275, 0.130), 0.056, 0], [Vector3(-0.065, 0.190, 0.130), 0.044, 1],
]

static var _made := {}


## `coat` has the parts of a coat by name (see walking_cat.gd), `made` is the
## build from cat_shape.gd.
static func paint(coat: Dictionary, build: String, made: Dictionary) -> ShaderMaterial:
	var key := build + var_to_str(coat)
	if _made.has(key):
		return _made[key]
	var fur: Array = coat["fur"]
	var lits := PackedColorArray()
	var shades := PackedColorArray()
	var patches: Array = coat["patches"]
	var pink: Array = PINK if fur[0].get_luminance() > 0.3 else [Color("d98f86"), Color("b06a68")]
	for pair: Array in [fur, coat["belly"], coat["socks"], coat["tail_tip"], coat["ears"], coat["stripes"],
			_one(patches, 0), _one(patches, 1), _one(patches, 2), pink, coat["mask"]]:
		var used: Array = fur if pair.is_empty() else pair
		lits.append(used[0])
		shades.append(used[1])
	var m := ShaderMaterial.new()
	m.shader = SKIN_SHADER
	m.set_shader_parameter(&"lits", lits)
	m.set_shader_parameter(&"shades", shades)
	var eyes: Array = coat["eyes"]
	if eyes.is_empty():
		eyes = _eyes_for(fur, patches)
	if coat["eyes_shine"]:
		eyes = [eyes[0].lerp(Pal.GOLD, 0.5) if not (coat["eyes"] as Array).is_empty() else Pal.GOLD, Color("e0a848")]
	m.set_shader_parameter(&"iris_lit", eyes[0])
	m.set_shader_parameter(&"iris_shade", eyes[1])
	m.set_shader_parameter(&"eye_glow", 1.0 if coat["eyes_shine"] else 0.0)
	m.set_shader_parameter(&"ink", Pal.COFFEE if fur[0].get_luminance() > 0.12 else Color("241512"))
	var high: float = coat["sock_height"]
	m.set_shader_parameter(&"from", Vector3(2.0 if coat["socks"].is_empty() else 0.70 - high * 0.3,
			2.0 if coat["socks"].is_empty() else 0.74 - high * 0.3, 2.0 if coat["tail_tip"].is_empty() else 1.0 - coat["tip_length"]))
	m.set_shader_parameter(&"tabby", 1.0 if not coat["stripes"].is_empty() and not coat["freckles"] else 0.0)
	m.set_shader_parameter(&"freckles", 1.0 if not coat["stripes"].is_empty() and coat["freckles"] else 0.0)
	m.set_shader_parameter(&"ear_paint", 0.0 if coat["ears"].is_empty() else 1.0)
	m.set_shader_parameter(&"mask", 0.0 if coat["mask"].is_empty() else 1.0)
	m.set_shader_parameter(&"bib", coat["bib"])
	m.set_shader_parameter(&"blaze", coat["blaze"])
	var face: Dictionary = made["face"]
	var j: Array = made["joints"]
	var spots := []
	var colors := PackedInt32Array()
	for i in PATCHES.size():
		var at: Vector3 = PATCHES[i][0]
		# The places are moved along with the build.
		if i < 2:
			at = (at - Vector3(0.0, 0.372, -0.218)) * float(face["head_big"]) + Vector3(face["head_at"])
		else:
			at = Vector3(at.x, at.y - 0.235 + j[0].y, at.z * float(face["long"]))
		spots.append(Vector4(at.x, at.y, at.z, PATCHES[i][1] if not patches.is_empty() else 0.0))
		colors.append(6 + PATCHES[i][2])
	m.set_shader_parameter(&"spots", spots)
	m.set_shader_parameter(&"spot_color", colors)
	for part: String in ["head_at", "head_big", "eye", "back_y", "belly_y", "chest_z", "haunch", "haunch_wide"]:
		m.set_shader_parameter(StringName(part), face[part])
	m.set_shader_parameter(&"tail_z", j[23].z)
	m.set_shader_parameter(&"paws", Vector4(absf(j[9].x), j[11].z - 0.018, absf(j[15].x), j[18].z - 0.024))
	_made[key] = m
	return m


static func _one(list: Array, i: int) -> Array:
	return [] if list.is_empty() else list[mini(i, list.size() - 1)]


## A cat whose eyes are not told gets a colour that suits its fur.
static func _eyes_for(fur: Array, patches: Array) -> Array:
	var c: Color = fur[0]
	if not patches.is_empty():
		return AMBER
	if c.get_luminance() > 0.75:
		return BLUE
	if c.s < 0.2:
		return YELLOW
	return AMBER if c.get_luminance() < 0.15 else GREEN
