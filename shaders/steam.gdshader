// Puffs of warm steam (scripts/lake/steam.gd): soft clouds as one would paint them, a pale middle and a slightly darker lower side,
// which swell, lift and come apart. Each knows its age (custom.x, 0 to 1), a number of its own (y) and how thick it is (z).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/colors.gdshaderinc"

global uniform vec3 world_tint;
uniform vec4 lit : source_color = vec4(1.0, 0.99, 0.94, 1.0);
uniform vec4 shade : source_color = vec4(0.88, 0.86, 0.80, 1.0);

varying flat vec4 v_own;

void vertex() {
	v_own = INSTANCE_CUSTOM;
	// It always looks at the camera.
	float size = length(MODEL_MATRIX[0].xyz);
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	POSITION = PROJECTION_MATRIX * (middle + vec4(VERTEX.xy * size, 0.0, 0.0));
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float own = v_own.y * 40.0;
	float age = v_own.x;
	float turn = own + age * 0.7;
	vec2 p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * at;
	// Five balls in one.
	float body = 1.0 - length(p) / 0.62;
	for (int i = 0; i < 5; i++) {
		float a = float(i) * 1.2566 + own;
		vec2 c = vec2(cos(a), sin(a)) * 0.46;
		body = max(body, 1.0 - length(p - c) / (0.34 + 0.09 * sin(own * 3.0 + float(i) * 2.1)));
	}
	float hole = smoothstep(0.35, 1.0, age) * 0.75;
	float w = max(fwidth(body), 0.01);
	float seen = smoothstep(hole, hole + w * 2.0 + 0.06, body);
	float low = smoothstep(0.10, -0.05, at.y + 0.25 * body);
	ALBEDO = color_out(mix(color_in(lit.rgb), color_in(shade.rgb), low * 0.8) * mix(vec3(1.0), world_tint, 0.8));
	ALPHA = seen * v_own.z * smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(0.55, 1.0, age));
}
