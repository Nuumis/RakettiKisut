// The fire of the rocket: bright in the middle and orange at the edges, in
// clear steps like everything else, and never quite still. Out in space the
// magic stone colours it: "magic" 1 makes it pink and violet.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform float magic : hint_range(0.0, 1.0) = 0.0;
/// How long the flame is, in metres.
uniform float tall = 2.6;

varying float v_down;
varying vec3 v_axis;

void vertex() {
	v_down = clamp(-VERTEX.y / tall, 0.0, 1.0);
	v_axis = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float shake = sin(TIME * 31.0 + VERTEX.y * 5.0) * 0.6 + sin(TIME * 47.0 - VERTEX.y * 9.0) * 0.4;
	VERTEX.xz *= 1.0 + shake * 0.09 * v_down;
	VERTEX.y *= 1.0 + 0.06 * sin(TIME * 39.0) * v_down;
}

void fragment() {
	// Seen from straight behind, its tip is in the middle, and that is where it is brightest.
	float behind = smoothstep(0.75, 0.97, abs(dot(v_axis, VIEW)));
	float middle = clamp(dot(NORMAL, VIEW), 0.0, 1.0) * (1.0 - 0.45 * v_down);
	middle = mix(middle, 0.25 + 0.9 * v_down, behind) + 0.08 * sin(v_down * 26.0 - TIME * 24.0);
	vec3 edge = mix(vec3(1.0, 0.19, 0.045), vec3(0.62, 0.13, 0.95), magic);
	vec3 body = mix(vec3(1.0, 0.43, 0.045), vec3(1.0, 0.25, 0.62), magic);
	vec3 heart = mix(vec3(1.0, 0.86, 0.36), vec3(1.0, 0.82, 0.62), magic);
	ALBEDO = color_out(middle > 0.72 ? heart : (middle > 0.4 ? body : edge));
}
