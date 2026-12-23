// The glass of a mirror at home (scripts/home/mirror.gd): `seen` is what is in it.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform sampler2D seen : source_color, filter_linear, repeat_disable;
uniform vec2 size = vec2(1.0);
uniform vec4 silver : source_color = vec4(0.93, 0.97, 0.93, 1.0);
// Light that runs over the glass when she has changed, 0 to 1 and beyond.
uniform float gleam = 2.0;

void fragment() {
	vec3 c = color_in(texture(seen, UV).rgb);
	// Old silver: a little green and a little darker toward the edges, where its edge is ground.
	vec2 at = (UV - 0.5) * size;
	vec2 edge = size * 0.5 - abs(at);
	float rim = min(edge.x, edge.y);
	c *= silver.rgb * mix(0.86, 1.0, smoothstep(0.0, 0.22, rim));
	c = mix(c, vec3(1.0, 0.99, 0.93), 0.16 * (1.0 - smoothstep(0.028, 0.034, rim)));
	// Slanting strokes of light.
	float slant = -at.x + at.y * 0.6;
	float stroke = smoothstep(0.30, 0.31, slant) * (1.0 - smoothstep(0.42, 0.43, slant)) + smoothstep(0.46, 0.47, slant) * (1.0 - smoothstep(0.49, 0.5, slant));
	c = mix(c, vec3(1.0, 0.99, 0.93), 0.10 * stroke);
	float run = abs(slant - (gleam * 2.0 - 1.0) * (size.x + size.y) * 0.5);
	c = mix(c, vec3(1.0, 0.98, 0.86), 0.55 * (1.0 - smoothstep(0.05, 0.16, run)));
	ALBEDO = color_out(c);
}
