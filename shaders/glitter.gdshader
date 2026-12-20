// Wisps of magic dust that hang between the planets, and twinkle as the rocket
// flies past them. They live in a box round the camera that never ends, just
// like the specks of stardust.gdshader, but each is a little star that faces
// the camera. Its custom data is its place in the box and a number of its own.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, skip_vertex_transform;

#include "res://shaders/colors.gdshaderinc"

uniform float box = 90.0;
uniform vec3 drift = vec3(0.0);
uniform float amount : hint_range(0.0, 1.0) = 1.0;

varying flat vec3 v_color;

void vertex() {
	float own = INSTANCE_CUSTOM.w;
	vec3 sway = vec3(sin(TIME * 0.5 + own * 20.0), sin(TIME * 0.4 + own * 31.0), sin(TIME * 0.6 + own * 47.0)) * 0.5;
	vec3 place = mod(INSTANCE_CUSTOM.xyz * box - drift + sway, box) - box * 0.5;
	vec3 from_edge = box * 0.5 - abs(place);
	float fade = smoothstep(0.0, 10.0, min(from_edge.x, min(from_edge.y, from_edge.z)));
	fade *= smoothstep(4.0, 10.0, length(place));
	float beat = sin(TIME * (1.4 + own * 2.4) + own * 60.0);
	float size = (0.18 + 0.36 * fract(own * 7.0)) * (0.35 + 0.65 * smoothstep(-0.6, 1.0, beat)) * fade * amount;
	float a = own * 6.3 + TIME * (own - 0.5) * 1.2;
	vec2 corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4(place, 1.0)).xyz + vec3(corner, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	v_color = mix(COLOR.rgb, vec3(1.0), 0.4 * smoothstep(0.9, 1.0, beat));
}

void fragment() {
	ALBEDO = color_out(v_color);
}
