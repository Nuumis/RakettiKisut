// Fireflies (scripts/fireflies.gd): each is a dot of light with a soft ring round it, on a square that faces the camera. Nobody
// moves them: each one roams round its home on a slow winding way of its own, and glows up and fades again.
// If she stands still for a while, those near her come and fly round her.
// INSTANCE_CUSTOM: a number of its own (x), how fast it is (y), how far it roams (z), how big it is (w), in metres.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

#include "res://shaders/colors.gdshaderinc"

uniform vec4 glow_color : source_color = vec4(1.0, 0.90, 0.45, 1.0);
// Where she is, and how much they come to her (0 to 1).
uniform vec4 her = vec4(0.0);

varying float v_glow;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	vec3 up = normalize(home);
	vec3 side = normalize(cross(up, abs(up.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 ahead = cross(up, side);
	float own = INSTANCE_CUSTOM.x;
	float t = TIME * INSTANCE_CUSTOM.y + own * 40.0;
	vec3 way = side * (sin(t * 1.10) + 0.35 * sin(t * 2.7 + own * 9.0)) + ahead * (sin(t * 0.87 + own * 17.0) + 0.35 * sin(t * 2.3)) + up * 0.42 * sin(t * 1.31 + own * 5.0);
	vec3 at = home + way * INSTANCE_CUSTOM.z;
	float come = her.w * (1.0 - smoothstep(4.0, 7.5, distance(home, her.xyz)));
	float round_her = TIME * (0.55 + 0.5 * fract(own * 7.0)) + own * 6.2832;
	vec3 ring = her.xyz + (side * cos(round_her) + ahead * sin(round_her)) * (0.55 + 0.35 * fract(own * 13.0)) + up * (0.75 + 0.45 * sin(t * 0.9) + 0.2 * fract(own * 3.0));
	at = mix(at, ring, smoothstep(0.0, 1.0, come));
	float light = 0.18 + 0.82 * smoothstep(-0.35, 0.55, sin(TIME * (0.8 + 0.7 * fract(own * 23.0)) + own * 90.0));
	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	float far = length(seen);
	float size = max(INSTANCE_CUSTOM.w, far * 0.010) * (1.0 - smoothstep(44.0, 56.0, far)) * smoothstep(0.5, 1.2, far) * (0.6 + 0.4 * light);
	VERTEX = seen + vec3(VERTEX.xy * size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	v_glow = light;
}

void fragment() {
	float from_middle = length(UV - 0.5) * 2.0;
	float light = step(from_middle, 0.26) * 0.9 + step(from_middle, 0.60) * 0.14 + step(from_middle, 0.96) * 0.09;
	ALBEDO = color_on_top(color_in(glow_color.rgb) * light * v_glow, vec3(0.05));
}
