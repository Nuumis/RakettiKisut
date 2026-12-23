// What the skin, the clothes and the hair of the hero have in common (models/hero_rig.py):
// up to seven paints, of which the strongest wins, and in the eighth place how deep in a
// groove a point is: there a darker line is drawn, as a picture book artist would.

#include "res://shaders/cel.gdshaderinc"

uniform vec4 lit_colors[8] : source_color;
uniform vec4 shade_colors[8] : source_color;
// How dark the lines in the grooves are, and how deep a groove must be to have one.
uniform float line_dark : hint_range(0.0, 1.0) = 0.45;
uniform float line_from : hint_range(0.0, 1.0) = 0.24;

varying vec4 v_first;
varying vec4 v_second;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

// How much of this pixel something covers that reaches `inside` metres past it.
float cover(float inside, float px) {
	return clamp(inside / px + 0.5, 0.0, 1.0);
}

// The strongest paint here.
int strongest(vec4 first, vec4 second) {
	float best = first.x;
	int which = 0;
	for (int i = 1; i < 4; i++) {
		if (first[i] > best) {
			best = first[i];
			which = i;
		}
	}
	for (int i = 0; i < 3; i++) {
		if (second[i] > best) {
			best = second[i];
			which = i + 4;
		}
	}
	return which;
}

// The line in a groove: 0 none ... 1.
float groove(float depth) {
	float soft = max(fwidth(depth), 0.02);
	return smoothstep(line_from - soft, line_from + soft, depth) * line_dark;
}

vec3 darker(vec3 color, float how) {
	return mix(color, color * vec3(0.52, 0.42, 0.44), how);
}
