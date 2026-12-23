// Little lamps round something at home: they breathe a little, and when `party` is up the light
// runs round `middle`. The colour of each is in its points.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"
#include "res://shaders/home_wash_color.gdshaderinc"

uniform vec3 middle = vec3(0.0);
uniform vec3 aside = vec3(1.0, 0.0, 0.0);
uniform float party = 0.0;

varying float v_round;
varying vec3 v_color;

void vertex() {
	vec3 at = VERTEX - middle;
	v_round = atan(dot(at, aside), at.y);
	v_color = kept_color(COLOR.rgb);
}

void fragment() {
	float n = floor(v_round * 4.0 + 0.5);
	float calm = 0.94 + 0.06 * sin(TIME * 1.3 + n * 2.1);
	float run = 0.55 + 0.6 * step(0.0, sin(TIME * 13.0 + n * 1.57));
	vec3 c = color_in(v_color) * mix(calm, run, party);
	ALBEDO = color_out(min(c, vec3(1.0)));
}
