// The glass in the windows of her home (scripts/home/outside.gd). What is seen through it is
// the planet where the house stands: four still pictures taken from its place when she came
// in, one toward each side, shown so that they seem far away.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform sampler2D ahead : source_color, filter_linear, repeat_disable;   // toward -Z
uniform sampler2D right : source_color, filter_linear, repeat_disable;   // toward +X
uniform sampler2D behind : source_color, filter_linear, repeat_disable;  // toward +Z
uniform sampler2D left : source_color, filter_linear, repeat_disable;    // toward -X
// 0: no pictures yet.
uniform float taken = 0.0;
// She sees more of the ground than one would from so high up: it is lifted this much.
uniform float lifted = 0.3;
uniform vec4 plain : source_color = vec4(0.99, 0.95, 0.78, 1.0);

varying vec3 v_way;
varying float v_frost;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float smooth_noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 outside(vec3 way) {
	way.y = way.y * 0.8 - lifted * max(abs(way.x), abs(way.z));
	vec3 far = abs(way);
	if (far.z >= far.x) {
		vec2 p = way.xy / max(far.z, 0.0001);
		p.x *= way.z < 0.0 ? 1.0 : -1.0;
		vec2 uv = clamp(vec2(p.x, -p.y) * 0.5 + 0.5, vec2(0.002), vec2(0.998));
		return way.z < 0.0 ? texture(ahead, uv).rgb : texture(behind, uv).rgb;
	}
	vec2 p = way.zy / max(far.x, 0.0001);
	p.x *= way.x > 0.0 ? 1.0 : -1.0;
	vec2 uv = clamp(vec2(p.x, -p.y) * 0.5 + 0.5, vec2(0.002), vec2(0.998));
	return way.x > 0.0 ? texture(right, uv).rgb : texture(left, uv).rgb;
}

void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	v_way = VERTEX - eye;
	v_frost = COLOR.r;  // how milky the glass is
	// From between the glass and the room (the camera is in the wall, and the wall is gone) it is not seen.
	if (dot(eye - VERTEX, NORMAL) < COLOR.g) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec3 way = v_way;
	if (v_frost > 0.02) {
		vec2 at = UV * 26.0;
		way = normalize(way);
		way += vec3(smooth_noise(at) - 0.5, smooth_noise(at + 9.1) - 0.5, smooth_noise(at + 17.7) - 0.5) * 0.7 * v_frost;
	}
	vec3 c = mix(plain.rgb, outside(way), taken);
	c = color_in(c);
	// Milky glass, with flowers of frost in it.
	float petals = smoothstep(0.52, 0.6, smooth_noise(UV * 9.0) * 0.6 + smooth_noise(UV * 21.0) * 0.4);
	c = mix(c, color_in(plain.rgb), v_frost * (0.55 + 0.25 * petals));
	// The sky glances off it in slanting strokes.
	float slant = UV.x + UV.y * 0.55;
	float glance = smoothstep(0.30, 0.31, fract(slant * 0.62)) * (1.0 - smoothstep(0.42, 0.43, fract(slant * 0.62)));
	glance += smoothstep(0.46, 0.47, fract(slant * 0.62)) * (1.0 - smoothstep(0.49, 0.5, fract(slant * 0.62)));
	c = mix(c, vec3(1.0, 0.98, 0.9), 0.10 * glance);
	ALBEDO = color_out(c);
}
