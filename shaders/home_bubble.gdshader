// A soap bubble: only its rim, a little of the rainbow, and one small light.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

#include "res://shaders/colors.gdshaderinc"

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 tint = 0.72 + 0.28 * cos(6.283 * (rim * 0.8 + vec3(0.05, 0.38, 0.62)));
	float shine = smoothstep(0.90, 0.95, dot(NORMAL, normalize(vec3(-0.45, 0.6, 0.66))));
	ALBEDO = color_out(color_in(mix(tint, vec3(1.0), shine)));
	ALPHA = clamp(smoothstep(0.12, 0.85, rim) * 0.95 + shine, 0.16, 0.96);
}
