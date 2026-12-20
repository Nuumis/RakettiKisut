// The magic dust that flies out behind the rocket (magic_dust.gd): little
// stars that are made, float away, twinkle and go out. Nobody moves them: each
// one is told once where and when it was born, and the rest is worked out here.
//
// Its place in the batch says where it was born. The rest of that matrix holds
//   its first column    how fast it sets out (metres per second)
//   its second column   how big it is, how long it lives, and when it was born
//   its third column    how fast it turns, how wide it sways, and a number of its own
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, skip_vertex_transform;

#include "res://shaders/colors.gdshaderinc"

uniform float now = 0.0;
uniform float big = 1.0;

varying flat vec3 v_color;

void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz;
	float size = MODEL_MATRIX[1].x;
	float age = (now - MODEL_MATRIX[1].z) / max(MODEL_MATRIX[1].y, 0.01);
	float turn = MODEL_MATRIX[2].x;
	float sway = MODEL_MATRIX[2].y;
	float own = MODEL_MATRIX[2].z;
	float since = now - MODEL_MATRIX[1].z;
	float alive = step(0.0, age) * step(age, 1.0);
	// It slows down soon, and then sways about.
	vec3 at = MODEL_MATRIX[3].xyz + speed * (1.0 - exp(-1.7 * since)) / 1.7;
	at += vec3(sin(since * 1.9 + own * 6.3), sin(since * 1.5 + own * 11.0), sin(since * 2.3 + own * 17.0)) * sway * min(since, 1.5);
	float twinkle = 0.55 + 0.45 * sin(since * (7.0 + own * 6.0) + own * 40.0);
	size *= big * alive * smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.45, 1.0, age)) * twinkle;
	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	// The camera flies through the trail: near it they stay small, and are gone
	// before they come right in front of it.
	float near = length(seen);
	size = min(size, near * 0.027) * smoothstep(2.0, 6.0, near);
	float a = turn * since + own * 6.3;
	vec2 corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	VERTEX = seen + vec3(corner, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	v_color = mix(COLOR.rgb, vec3(1.0), 0.35 * smoothstep(0.92, 1.0, twinkle));
}

void fragment() {
	ALBEDO = color_out(v_color);
}
