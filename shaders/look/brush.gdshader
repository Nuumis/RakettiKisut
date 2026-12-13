// A sheet over the whole picture, inside the world: makes edges wobble as if
// a brush had drawn them, and draws thin lines round things. The wobble is
// fixed to the places themselves, so that it stays put when the camera turns.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 girl;
uniform float near_at = 3.0;
uniform float far_at = 16.0;
uniform float by_her = 0.2;     // how much of the wobble right by the girl
uniform float wobble = 0.0;     // how far edges move, as a part of the picture's height
uniform float line = 0.0;       // how dark the lines are (0: none)
uniform float light = 0.0;      // and how bright the ridges
uniform float thick = 1.0;      // in pixels
uniform vec3 ink : source_color = vec3(0.26, 0.12, 0.14);

const float WAVES = 60.0;       // how many wobbles there are from the top of the picture to the bottom

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (wobble > 0.0) {
		float depth = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
		vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
		vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
		v.xyz /= v.w;
		vec3 place = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz;
		float k = mix(by_her, 1.0, smoothstep(near_at, far_at, distance(place, girl)));
		// The waves look the same size near and far: each distance has two
		// sizes of them, in metres, one fading into the other.
		float size = log2(max(-v.z, 0.1) * 2.0 / (WAVES * abs(PROJECTION_MATRIX[1][1])));
		float coarse = exp2(floor(size));
		vec3 p = place / coarse;
		vec3 q = p * 0.5;
		vec2 push = mix(vec2(vnoise(p), vnoise(p + 31.7)), vec2(vnoise(q), vnoise(q + 31.7)), fract(size)) - 0.5;
		vec2 there = uv + push * 2.0 * wobble * k * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
		// What stands in front is not smeared over what is behind it.
		if (texture(depth_tex, there).r < depth * 1.25 + 1e-6) {
			uv = there;
		}
	}
	vec3 c = color_in(texture(screen_tex, uv).rgb);
	if (line > 0.0) {
		vec2 px = thick / VIEWPORT_SIZE;
		float d = texture(depth_tex, uv).r;
		float x = texture(depth_tex, uv - vec2(px.x, 0.0)).r + texture(depth_tex, uv + vec2(px.x, 0.0)).r - 2.0 * d;
		float y = texture(depth_tex, uv - vec2(0.0, px.y)).r + texture(depth_tex, uv + vec2(0.0, px.y)).r - 2.0 * d;
		float edge = -min(x, y) / max(d, 1e-7);
		float z = 0.15 / max(d, 1e-7);
		float dark = smoothstep(0.03, 0.07, edge) * (1.0 - smoothstep(22.0, 60.0, z)) * line;
		float ridge = smoothstep(0.004, 0.009, edge) * (1.0 - smoothstep(0.02, 0.03, edge)) * (1.0 - smoothstep(6.0, 16.0, z));
		c = c * (1.0 - dark) + ink * dark * 0.35 + vec3(1.0, 0.93, 0.8) * ridge * light;
	}
	ALBEDO = color_out(c);
}
