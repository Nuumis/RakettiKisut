// Slow puffs of smoke from a chimney (building_parts.gd). Each puff knows its turn (UV.x) and
// which way it is a little different (UV.y): it swells as it rises, drifts off with the wind,
// and shrinks away to nothing. The graphics card does it all; nothing runs in the game.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 lit_color : source_color = vec4(1.0);
uniform vec4 shade_color : source_color = vec4(0.8, 0.8, 0.8, 1.0);

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

void vertex() {
	vec3 place = MODEL_MATRIX[3].xyz;
	float life = fract(TIME * 0.085 + UV.x + dot(place, vec3(0.13, 0.07, 0.11)));
	float size = smoothstep(0.0, 0.14, life) * (1.0 - smoothstep(0.45, 1.0, life)) * (0.7 + 1.5 * life) * (0.72 + 0.56 * UV.y);
	float turn = UV.y * 6.283 + life * 2.0;
	v_at = VERTEX + UV.y * 7.0;
	VERTEX = VERTEX * size * vec3(1.0, 0.86, 1.0);
	VERTEX += vec3(life * life * 1.15 + sin(turn) * 0.3 * life, life * 2.3 - life * life * 0.45, life * life * 0.4 + cos(turn) * 0.24 * life);
}

void fragment() {
	vec3 lit = lit_color.rgb;
	vec3 shade = shade_color.rgb;
	v_wobble = paint_over(v_at, length(VERTEX), 3.0, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
