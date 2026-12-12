// The cap of a huge glowing mushroom: three flat bands of light from the top
// down to the rim, breathing very slowly. It shines by itself, so day and
// night make no difference to it.
shader_type spatial;
render_mode unshaded;

#include "res://shaders/colors.gdshaderinc"

uniform vec4 top_color : source_color = vec4(1.0, 0.6, 0.7, 1.0);
uniform vec4 side_color : source_color = vec4(0.94, 0.28, 0.44, 1.0);
uniform vec4 rim_color : source_color = vec4(0.75, 0.16, 0.36, 1.0);

// Where a mushroom stands decides when it breathes, so that they do not all do it at once.
varying flat float moment;
varying float v_height;

void vertex() {
	moment = dot(MODEL_MATRIX[3].xyz, vec3(0.31, 0.47, 0.23));
	v_height = normalize(NORMAL).y;
}

void fragment() {
	float breath = 0.5 + 0.5 * sin(TIME * 0.8 + moment);
	float h = v_height + breath * 0.08;
	vec3 col = rim_color.rgb;
	if (h > 0.42) {
		col = side_color.rgb;
	}
	if (h > 0.9) {
		col = top_color.rgb;
	}
	ALBEDO = color_out(color_in(col) * (0.94 + 0.1 * breath));
}
