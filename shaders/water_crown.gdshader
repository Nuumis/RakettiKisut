// The crown of water that jumps up where something falls in or leaps out (scripts/water_marks.gd).
// The custom data of each: when it was born, how long it lives, how high it goes and a number of its own.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_opaque, fog_disabled;

#include "res://shaders/colors.gdshaderinc"

global uniform vec3 world_tint;
uniform float now = 0.0;
uniform vec4 low : source_color = vec4(0.40, 0.74, 0.66, 1.0);
uniform vec4 top : source_color = vec4(0.96, 0.98, 0.88, 1.0);

varying float v_up;
varying float v_age;
varying float v_turn;

void vertex() {
	float age = (now - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.01);
	v_age = clamp(age, 0.0, 1.0);
	v_up = UV.y;
	v_turn = UV.x;
	// Up at once, a little too far, and then down again while it widens.
	float high = sin(min(pow(v_age, 0.62) * 1.12, 1.0) * PI);
	float jag = 0.62 + 0.38 * sin(UV.x * 6.2832 * 7.0 + INSTANCE_CUSTOM.w * 30.0) * (0.6 + 0.4 * sin(UV.x * 6.2832 * 3.0 + INSTANCE_CUSTOM.w * 17.0));
	float wide = 0.55 + 0.75 * (1.0 - pow(1.0 - v_age, 2.0));
	float y = VERTEX.y * mix(1.0, jag, UV.y) * high * INSTANCE_CUSTOM.z;
	VERTEX = vec3(VERTEX.x * wide * (1.0 + 0.35 * v_up * v_age), y, VERTEX.z * wide * (1.0 + 0.35 * v_up * v_age));
	if (age < 0.0 || age > 1.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float line = 0.42 + 0.12 * sin(v_turn * 6.2832 * 9.0) + v_age * 0.5;
	vec3 paint = v_up > line ? color_in(top.rgb) : color_in(low.rgb);
	// It tears into fingers as it falls.
	float holes = step(v_up * (0.35 + v_age * 0.75), 0.72 + 0.28 * sin(v_turn * 6.2832 * 7.0 + 1.0));
	ALBEDO = color_out(paint * mix(vec3(1.0), world_tint, 0.85));
	ALPHA = holes * (1.0 - smoothstep(0.62, 0.86, v_age));
}
