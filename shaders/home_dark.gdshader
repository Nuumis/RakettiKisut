// What is outside the rooms of her home when the camera stands behind a wall and looks in: warm
// darkness, a little lighter straight ahead, like the inside of a theatre. The far side of
// everything is this, and so are the backs of the rooms she is not in.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform vec4 middle : source_color = vec4(0.33, 0.21, 0.19, 1.0);
uniform vec4 edge : source_color = vec4(0.17, 0.105, 0.11, 1.0);

varying vec3 v_way;
varying vec3 v_up;

void vertex() {
	v_way = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	v_up = normalize(MODEL_MATRIX[1].xyz);
}

void fragment() {
	float k = smoothstep(0.0, 0.7, abs(dot(normalize(v_way), v_up)));
	ALBEDO = color_out(mix(color_in(middle.rgb), color_in(edge.rgb), k));
}
