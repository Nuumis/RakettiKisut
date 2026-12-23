// The painting of her at home (scripts/home/goods/portrait.gd): `her_picture` was taken once, with nothing behind her.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform sampler2D her_picture : source_color, filter_linear, repeat_disable;
uniform float ready = 0.0;
// 1 while the paint is fresh: it comes in from one side with a brush.
uniform float fresh = 1.0;
global uniform vec3 world_tint;

float bumps(vec2 p) {
	return sin(p.x * 23.0 + sin(p.y * 31.0) * 1.3) * 0.5 + sin(p.y * 41.0 + p.x * 17.0) * 0.5;
}

void fragment() {
	vec2 at = UV + vec2(bumps(UV * 0.8), bumps(UV.yx * 0.7 + 3.0)) * 0.0022;
	// The ground of the canvas: a green blue with a halo of light and strokes of a broad brush.
	float far = distance(UV, vec2(0.5, 0.42));
	float stroke = bumps(vec2(UV.x * 0.25 + UV.y * 0.7, UV.y * 1.4 - UV.x * 0.4));
	vec3 c = mix(vec3(0.99, 0.87, 0.62), vec3(0.42, 0.66, 0.65), smoothstep(0.20, 0.50, far + stroke * 0.022));
	c = mix(c, vec3(0.25, 0.44, 0.50), smoothstep(0.50, 0.74, far + stroke * 0.03));
	vec4 her = texture(her_picture, at);
	vec3 own = her.rgb / max(her.a, 0.001);
	float there = ready * her.a * smoothstep(-0.10, 0.02, fresh * 1.3 - UV.x - 0.06 * stroke);
	c = mix(color_in(c), color_in(own), clamp(there, 0.0, 1.0));
	ALBEDO = color_out(c * mix(vec3(1.0), world_tint, 0.8));
}
