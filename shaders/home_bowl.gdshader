// The water in a goldfish bowl: pale and clear, deeper toward its rim, with its surface lighter.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

#include "res://shaders/colors.gdshaderinc"

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float top = smoothstep(0.9, 0.98, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	vec3 blue = mix(vec3(0.62, 0.86, 0.90), vec3(0.36, 0.68, 0.78), rim);
	ALBEDO = color_out(color_in(mix(blue, vec3(0.86, 0.97, 0.98), top)));
	ALPHA = mix(0.20 + 0.36 * rim * rim, 0.42, top);
}
