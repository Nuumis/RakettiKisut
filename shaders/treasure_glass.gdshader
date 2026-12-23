shader_type spatial;
// Clear glass of small things: hardly seen in the middle, pale at the edges, with one bright streak.
render_mode blend_mix, unshaded, cull_back, depth_draw_never, shadows_disabled;

#include "colors.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.86, 0.96, 0.95);

// How much of what is behind it the glass covers, and how dark the line round it is (a bottle that must be seen in the sand).
uniform float body = 0.10;
uniform float outline = 0.0;

void fragment() {
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	float streak = smoothstep(0.90, 0.93, dot(NORMAL, normalize(vec3(-0.55, 0.45, 0.70))));
	float dark = outline * smoothstep(0.66, 0.74, edge);
	ALBEDO = color_out(color_in(mix(mix(tint, vec3(0.13, 0.27, 0.22), dark), vec3(1.0), streak * (1.0 - dark))));
	ALPHA = clamp(dark + body + 0.55 * smoothstep(0.45, 0.95, edge) + 0.75 * streak, 0.0, 0.9);
}
