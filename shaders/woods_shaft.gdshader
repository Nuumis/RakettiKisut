// Shafts of sunlight that fall between the trees (scripts/woods/shafts.gd). Each is a flat strip that turns round its own
// length to face the camera: MODEL_MATRIX[1] is its way and length, INSTANCE_CUSTOM: how wide, how strong, its own number.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform vec3 light : source_color = vec3(1.0, 0.95, 0.72);

varying vec3 v_own;
varying float v_seen;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 way = MODEL_MATRIX[1].xyz;
	vec3 along = normalize(way);
	vec3 eye = normalize(foot + way * 0.35 - CAMERA_POSITION_WORLD);
	vec3 side = cross(along, eye);
	v_seen = smoothstep(0.25, 0.7, length(side));  // (not when one looks along it)
	vec3 place = foot + way * VERTEX.y + normalize(side + 0.0001) * VERTEX.x * INSTANCE_CUSTOM.x * mix(1.25, 0.8, VERTEX.y);
	v_own = INSTANCE_CUSTOM.xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float own = v_own.z;
	// (An edge of leaves above: the light comes in fingers that wander a little.)
	float finger = 0.72 + 0.28 * sin(x * 7.0 + own * 40.0 + sin(TIME * 0.21 + own * 9.0) * 1.2) * sin(x * 3.1 - TIME * 0.13 + own * 17.0);
	float much = smoothstep(1.0, 0.45, abs(x)) * finger;
	much *= smoothstep(0.0, 0.10, UV.y) * (1.0 - smoothstep(0.35, 1.0, UV.y));
	much *= 0.8 + 0.2 * sin(TIME * 0.35 + own * 60.0);
	much *= smoothstep(1.6, 4.5, -VERTEX.z) * (1.0 - smoothstep(26.0, 36.0, -VERTEX.z)) * v_seen;
	ALBEDO = color_out(light);
	ALPHA = clamp(much * v_own.y, 0.0, 1.0);
}
