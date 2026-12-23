// Cloth that moves in the wind: flags, bunting, the striped roof over those who watch.
// All the cloth of a place is one mesh (scripts/games/cloth.gd).
//   UV   x: which of the colours below
//   UV2  x: how loose it is (0: held fast, 1: free), y: something different for each piece
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 lit_colors[8] : source_color;
uniform vec4 shade_colors[8] : source_color;

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;
varying flat int v_which;

void vertex() {
	v_at = VERTEX;
	v_which = int(UV.x + 0.5);
	float beat = TIME * 3.1 + UV2.y * 6.283;
	float wave = sin(beat - UV2.x * 4.6) + 0.45 * sin(beat * 1.7 - UV2.x * 7.5 + 1.3);
	VERTEX += NORMAL * wave * 0.062 * UV2.x;
}

void fragment() {
	vec3 lit = lit_colors[v_which].rgb;
	vec3 shade = shade_colors[v_which].rgb;
	v_wobble = paint_over(v_at, length(VERTEX), 3.0, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 0.0);
}
