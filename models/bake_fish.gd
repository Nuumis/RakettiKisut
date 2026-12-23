extends RefCounted
## Saves the fish that fish_shapes.py has made (models/raw/NAME.clay) for the game, as
## models/NAME.res. bake.gd hands them over to this. Each is a mesh that carries with it:
##   its picture   (meta "skin", packed): how far every place is from the edges of its paints
##   "paints"      the names of the paints, each with its colours
##   "marks"       places on it: the mouth, the eye ...
##   "box"         how big it is when its length is one metre
## See scripts/fish_models.gd.

static func save(name: String, head: Dictionary, file: FileAccess) -> void:
	var count := int(head["points"])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = file.get_buffer(count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = file.get_buffer(count * 8).to_vector2_array()
	# How each point swings when it swims, and when: see shaders/fish.gdshader.
	var ways := file.get_buffer(count * 4)
	var colors := PackedColorArray()
	for i in count:
		colors.append(Color8(ways[i * 4], ways[i * 4 + 1], ways[i * 4 + 2], ways[i * 4 + 3]))
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = file.get_buffer(int(head["corners"]) * 12).to_int32_array()
	var wide := int(head["picture"][0])
	var high := int(head["picture"][1])
	var picture := Image.create_from_data(wide, high, false, Image.FORMAT_RGBA8, file.get_buffer(wide * high * 4))
	var packed := picture.save_webp_to_buffer(false)
	var again := Image.new()
	if again.load_webp_from_buffer(packed) != OK or again.get_format() != Image.FORMAT_RGBA8 or again.get_data() != picture.get_data():
		packed = picture.save_png_to_buffer()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	mesh.set_meta("skin", packed)
	for what: String in ["paints", "marks", "box", "girth", "long", "pages", "far"]:
		mesh.set_meta(what, head[what])
	var to := "res://models/%s.res" % name
	ResourceSaver.save(mesh, to, ResourceSaver.FLAG_COMPRESS)
	print("%-22s %5d points %5d triangles, picture %d KB, file %d KB" % [name, count, int(head["corners"]), packed.size() / 1024,
			FileAccess.get_file_as_bytes(to).size() / 1024])
