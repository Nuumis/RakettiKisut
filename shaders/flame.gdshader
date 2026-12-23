// A tongue of fire (scripts/lake/camp_fire.gd): pale in its heart, yellow round that and orange at its edge, wherever one looks from.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform vec4 edge : source_color = vec4(0.94, 0.52, 0.22, 1.0);
uniform vec4 middle : source_color = vec4(0.98, 0.77, 0.33, 1.0);
uniform vec4 heart : source_color = vec4(1.0, 0.96, 0.76, 1.0);

varying float v_high;

void vertex() {
	v_high = VERTEX.y;
}

void fragment() {
	float into = dot(normalize(NORMAL), normalize(VIEW));
	// The higher up, the less of the light inside shows.
	float yellow = step(0.60 + 0.42 * v_high, into);
	float pale = step(0.82 + 0.42 * v_high, into);
	vec3 paint = mix(color_in(edge.rgb), color_in(middle.rgb), yellow);
	ALBEDO = color_out(mix(paint, color_in(heart.rgb), pale));
}
