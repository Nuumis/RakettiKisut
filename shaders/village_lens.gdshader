shader_type canvas_item;
// What one sees through the telescope of the bell tower (village/telescope.gd): a round picture with an inked edge, and round it
// the dark inside of the tube.

#include "colors.gdshaderinc"

uniform float wide = 1.7777;   // the screen's width for its height
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform vec4 dark : source_color = vec4(0.23, 0.15, 0.12, 1.0);
uniform vec4 brass : source_color = vec4(0.79, 0.57, 0.23, 1.0);

void fragment() {
	vec2 at = (UV - 0.5) * vec2(wide, 1.0);
	float a = atan(at.y, at.x);
	// Drawn by hand: not quite round.
	float wobble = 0.0030 * sin(a * 2.0 + 0.7) + 0.0016 * sin(a * 5.0 + 2.0);
	float edge = mix(1.15, 0.462, open) + wobble;
	float d = length(at);
	float out_of = smoothstep(edge - 0.002, edge + 0.002, d);
	float ring = smoothstep(edge + 0.010, edge + 0.013, d) * (1.0 - smoothstep(edge + 0.026 + wobble, edge + 0.029 + wobble, d));
	// A ring of brass between two lines of ink, brighter above on the left.
	float light = 0.75 + 0.35 * dot(normalize(at), normalize(vec2(-0.5, -0.8)));
	vec3 tone = mix(dark.rgb, brass.rgb * light, ring);
	float shade = (1.0 - out_of) * smoothstep(edge - 0.075, edge, d) * 0.28;
	COLOR = vec4(tone, max(out_of, shade));
}
