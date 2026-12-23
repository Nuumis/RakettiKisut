// The front of the aquarium: nearly nothing, with two slanting lights on it.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

#include "res://shaders/colors.gdshaderinc"

void fragment() {
	float slant = UV.x * 2.3 + UV.y * 0.9;
	float light = smoothstep(0.62, 0.66, slant) * (1.0 - smoothstep(0.86, 0.90, slant)) + smoothstep(0.98, 1.0, slant) * (1.0 - smoothstep(1.04, 1.06, slant));
	ALBEDO = color_out(color_in(mix(vec3(0.45, 0.78, 0.84), vec3(1.0), light)));
	ALPHA = 0.10 + 0.13 * light;
}
