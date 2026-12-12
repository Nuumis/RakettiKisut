// A big soap bubble: nearly clear in the middle, with a bright rim that
// shifts between pink, yellow and blue, and a shining spot.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled, depth_draw_never;

#include "res://shaders/colors.gdshaderinc"

varying vec3 v_at;

void vertex() {
	v_at = VERTEX;
	VERTEX += NORMAL * 0.03 * sin(TIME * 2.3 + VERTEX.y * 4.0 + VERTEX.x * 3.0);
}

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float shift = sin(v_at.y * 2.6 + rim * 5.0 + TIME * 0.8);
	vec3 pink = vec3(1.0, 0.62, 0.82);
	vec3 blue = vec3(0.6, 0.9, 1.0);
	vec3 color = mix(pink, blue, 0.5 + 0.5 * shift);
	float step_rim = rim > 0.82 ? 0.9 : (rim > 0.62 ? 0.42 : 0.16);
	float shine = step(0.955, dot(normalize(NORMAL), normalize(vec3(-0.45, 0.62, 0.65))));
	ALBEDO = color_out(mix(color, vec3(1.0), max(shine, rim > 0.9 ? 0.6 : 0.0)));
	ALPHA = max(step_rim, shine * 0.95);
}
