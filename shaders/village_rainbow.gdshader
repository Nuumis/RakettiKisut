shader_type spatial;
// The rainbow over the fountain (village/wishes.gd): seven soft bands of paint, whose edges are uneven.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "colors.gdshaderinc"

uniform float grown = 1.0;
uniform float there = 1.0;

void fragment() {
	vec3 bands[6] = vec3[6](vec3(0.89, 0.36, 0.36), vec3(0.94, 0.62, 0.36), vec3(0.96, 0.82, 0.42), vec3(0.52, 0.76, 0.52), vec3(0.45, 0.66, 0.80), vec3(0.66, 0.52, 0.74));
	float wave = 0.045 * sin(UV.x * 37.0) + 0.03 * sin(UV.x * 83.0 + 1.0);
	float v = UV.y * 6.0 + wave;
	vec3 color = bands[int(clamp(v, 0.0, 5.0))];
	float edge = smoothstep(0.0, 0.25, v) * smoothstep(6.0, 5.6, v);
	float brush = 0.88 + 0.12 * sin(UV.x * 210.0 + floor(v) * 2.4) * sin(v * 11.0);
	ALBEDO = color_out(pow((color + 0.055) / 1.055, vec3(2.4)));
	ALPHA = 0.62 * edge * brush * there * smoothstep(0.0, 0.05, grown - UV.x) * smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
}
