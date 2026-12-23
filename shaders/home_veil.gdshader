// Behind a treasure she looks at near by: the room grows a little dark and soft round it, so that only it is seen.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

#include "res://shaders/colors.gdshaderinc"

uniform float much : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float off = length((UV - 0.5) * vec2(2.0, 1.5));
	ALBEDO = color_out(color_in(mix(vec3(0.30, 0.15, 0.16), vec3(0.09, 0.05, 0.08), smoothstep(0.0, 0.75, off))));
	ALPHA = much * mix(0.62, 0.80, smoothstep(0.05, 0.6, off));
}
