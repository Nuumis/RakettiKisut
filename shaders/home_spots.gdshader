// Spots of light on the walls of a room (scripts/home/goods/spots.gd). A point's place is the way its
// ray goes from the lamp; here the ray turns, and the spot is laid on the first wall it meets.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform vec3 lamp;
uniform vec4 planes[10];
uniform int count = 6;
uniform float turned = 0.0;
uniform float bright = 0.0;
uniform float star = 0.0;
// The doors and windows in the walls (x, z of the middle, half as wide, the top; the lower edge in `sills`): no spot hangs in them.
uniform vec4 holes[10];
uniform float sills[10];
uniform int hole_count = 0;

varying vec2 at;
varying vec3 tint;
varying float fade;
varying vec3 place;

void vertex() {
	float c = cos(turned);
	float s = sin(turned);
	vec3 way = vec3(VERTEX.x * c + VERTEX.z * s, VERTEX.y, VERTEX.z * c - VERTEX.x * s);
	float near = 1e6;
	vec4 wall = planes[0];
	for (int i = 0; i < count; i++) {
		float toward = -dot(planes[i].xyz, way);
		if (toward > 0.0001) {
			float far = (dot(planes[i].xyz, lamp) - planes[i].w) / toward;
			if (far < near) {
				near = far;
				wall = planes[i];
			}
		}
	}
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.001), way));
	vec3 up = cross(way, side);
	vec3 ray = normalize(way + (side * UV.x + up * UV.y) * COLOR.a * mix(0.25, 0.19, star) * min(1.0, 3.0 / near));
	float far = min((dot(wall.xyz, lamp) - wall.w) / max(-dot(wall.xyz, ray), 0.02), near * 1.35);
	place = lamp + ray * far;
	VERTEX = lamp + ray * far + wall.xyz * 0.014;
	NORMAL = wall.xyz;
	at = UV;
	tint = COLOR.rgb;
	fade = smoothstep(11.0, 2.5, near) * smoothstep(0.10, 0.36, -dot(wall.xyz, way));
	// None on a wall that the camera looks through from behind, or nearly.
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	fade *= smoothstep(0.1, 0.7, dot(wall.xyz, eye) - wall.w);
	if (abs(wall.y) > 0.5) {
		place.y = -99.0;
	}
}

void fragment() {
	float r = length(at);
	float a = atan(at.x, at.y);
	// A star with five round points, or a soft round dot.
	const float FIFTH = 0.6283185;
	float from_point = abs(mod(a + FIFTH, FIFTH * 2.0) - FIFTH);
	float five = 0.50 * sin(FIFTH) / (sin(from_point) + 0.50 * sin(FIFTH - from_point));
	five = min(five, 0.90);
	float edge = mix(1.0, five, star);
	float soft = mix(0.16, 0.07, star);
	float light = smoothstep(edge, edge - soft, r) * (1.0 - 0.35 * r);
	for (int i = 0; i < hole_count; i++) {
		float off = distance(place.xz, holes[i].xy) / holes[i].z;
		float half_high = (holes[i].w - sills[i]) * 0.5;
		float up = (place.y - sills[i] - half_high) / half_high;
		if (off < 1.0 && pow(off, 3.0) + pow(max(up, 0.0), 3.0) < 1.0 && up > -1.0) {
			discard;
		}
	}
	ALBEDO = color_out(color_in(tint));
	ALPHA = light * bright * fade;
}
