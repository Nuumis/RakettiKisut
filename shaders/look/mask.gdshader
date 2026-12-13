// Writes into the picture's alpha how far from the girl everything is, so the
// painting that comes after can leave her and her surroundings clean.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 girl;
uniform float near_at = 3.0;
uniform float far_at = 16.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 place = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	ALBEDO = vec3(1.0);
	ALPHA = smoothstep(near_at, far_at, distance(place, girl));
}
