// Drops of water and little stars that fly (scripts/water_marks.gd). Each is told once where
// it starts and how, and the rest is worked out here. Its place in the batch is where it was
// born; the rest of that matrix holds
//   its first column    how fast it sets out (metres per second)
//   its second column   how big it is, how long it lives, and when it was born
//   its third column    how hard it is pulled down, how much it spins, and a number of its own
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://shaders/colors.gdshaderinc"

global uniform vec3 world_tint;
uniform float now = 0.0;
// 1: flat shapes that turn to the camera (stars); 0: round drops that stretch as they fly.
uniform float flat_ones = 0.0;
uniform float night = 0.8;

varying vec3 v_color;
varying float v_high;

void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz;
	float size = MODEL_MATRIX[1].x;
	float life = max(MODEL_MATRIX[1].y, 0.01);
	float since = now - MODEL_MATRIX[1].z;
	float age = since / life;
	float pull = MODEL_MATRIX[2].x;
	float spin = MODEL_MATRIX[2].y;
	float own = MODEL_MATRIX[2].z;
	vec3 start = MODEL_MATRIX[3].xyz;
	vec3 up = normalize(start);
	float alive = step(0.0, age) * step(age, 1.0);
	vec3 at = start + speed * since - up * pull * since * since * 0.5;
	vec3 going = speed - up * pull * since;
	v_color = COLOR.rgb;
	if (flat_ones > 0.5) {
		float beat = 0.75 + 0.25 * sin(since * 14.0 + own * 30.0);
		size *= alive * smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.55, 1.0, age)) * beat;
		at = start + speed * (1.0 - exp(-3.0 * since)) / 3.0 - up * pull * since * since * 0.5;
		float a = own * 6.3 + spin * since;
		vec2 corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
		VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(corner, 0.0);
		NORMAL = vec3(0.0, 0.0, 1.0);
		v_high = 1.0;
	} else {
		size *= alive * (1.0 - smoothstep(0.75, 1.0, age) * 0.7);
		float fast = length(going);
		vec3 way = fast > 0.01 ? going / fast : up;
		vec3 side = normalize(cross(way, vec3(0.31, 0.52, 0.79)));
		vec3 other = cross(way, side);
		float longer = 1.0 + min(fast * 0.16, 1.1);
		// Round in front, with a tail behind it.
		float slim = VERTEX.y < 0.0 ? 1.0 + VERTEX.y * 0.45 : 1.0;
		vec3 shape = side * VERTEX.x * slim + other * VERTEX.z * slim + way * VERTEX.y * longer;
		VERTEX = (VIEW_MATRIX * vec4(at + shape * size, 1.0)).xyz;
		NORMAL = normalize((VIEW_MATRIX * vec4(shape, 0.0)).xyz);
		v_high = 0.5 + 0.5 * dot(normalize(shape), up);
	}
}

void fragment() {
	vec3 paint = color_in(v_color) * (v_high > 0.42 ? 1.0 : 0.72);
	ALBEDO = color_out(paint * mix(vec3(1.0), world_tint, night));
}
