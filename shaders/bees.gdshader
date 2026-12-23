// Bees round a hive (scripts/props/bees.gd): zero is its door and they fly out toward -Z.
//   UV.x   which bee it is (0 to 1), and so when and where it flies
//   UV.y   how far out on a wing a point is
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

#include "res://shaders/props.gdshaderinc"

uniform vec4 lit_colors[8] : source_color;
uniform vec4 shade_colors[8] : source_color;

// Where bee `n` is at the moment `s` of its round (0 to 1): out of the door, about the flowers and home.
vec3 round_trip(float s, float n) {
	float a = s * 6.2832;
	float far = 0.95 + 0.75 * fract(n * 7.13);
	float turn = (n - 0.5) * 2.1;
	float away = 0.5 - 0.5 * cos(a);
	float busy = smoothstep(0.12, 0.6, away);
	vec3 ahead = vec3(sin(turn), 0.0, -cos(turn));
	vec3 side = vec3(cos(turn), 0.0, sin(turn));
	vec3 at = ahead * away * far + side * sin(a) * 0.34 * far;
	at.y = -0.20 * away + busy * (0.16 * sin(a * 3.0 + n * 40.0) + 0.05 * sin(a * 11.0 + n * 17.0));
	at += busy * 0.09 * vec3(sin(a * 8.0 + n * 31.0), 0.0, cos(a * 7.0 + n * 23.0));
	return at;
}

void vertex() {
	v_at = VERTEX;
	v_first = COLOR;
	v_second = CUSTOM0;
	float n = UV.x;
	float own = dot(MODEL_MATRIX[3].xyz, vec3(0.31, 0.17, 0.23));
	float s = fract(TIME * (0.075 + 0.035 * fract(n * 3.7)) + n * 5.31 + own);
	vec3 at = round_trip(s, n);
	vec3 way = round_trip(s + 0.004, n) - round_trip(s - 0.004, n);
	way.y *= 0.4;
	vec3 z = -normalize(way + vec3(0.0, 0.0, -0.0001));
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	vec3 y = cross(z, x);
	vec3 p = VERTEX;
	p.y += UV.y * sin(TIME * 47.0 + n * 90.0) * 0.9;
	// (It comes out of the dark of the door and goes back into it.)
	float big = smoothstep(0.0, 0.035, 0.5 - 0.5 * cos(s * 6.2832)) * 1.15;
	VERTEX = at + (x * p.x + y * p.y + z * p.z) * big;
	NORMAL = normalize(x * NORMAL.x + y * NORMAL.y + z * NORMAL.z);
}

void fragment() {
	int which = paint_here(v_first, v_second);
	v_shine = 0.0;
	v_wobble = 0.0;
	v_lit = lit_colors[which].rgb;
	v_shade = shade_colors[which].rgb;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = own_light(v_lit, v_shade, 0.0);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
