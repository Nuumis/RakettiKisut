// Photographs and drawings in their frames at home (scripts/home/memories.gd): a picture on paper, in the light of the room.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform sampler2D pictures : source_color, filter_linear_mipmap, repeat_disable;
global uniform vec3 world_tint;

void fragment() {
	vec3 c = texture(pictures, UV).rgb;
	ALBEDO = color_out(color_in(c) * mix(vec3(1.0), world_tint, 0.85));
}
