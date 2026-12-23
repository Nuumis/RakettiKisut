// The skin of the fish (models/fish_shapes.py, scripts/fish_models.gd): the same two
// tones as everything else, with up to 13 paints on top of each other.
//
// The picture tells how far each place is from the edge of a paint, not what colour it
// is. So a small picture gives sharp edges however near one looks, and the same fish can
// be given other colours (a golden one).
//
// Every point of the skin knows which way it swings and when (COLOR), and swims in the
// beat it is given. Nothing here belongs to one fish only: each that moves has a
// material of its own (a browser can only tell the first 16 things with instance
// uniforms apart).
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

const int MOST = 13;
const float SWING = 0.25;           // the same as in fish_shapes.py

uniform sampler2D skin : filter_linear_mipmap, repeat_disable;
uniform int pages = 1;              // the paints 1-4 are on the first page, 5-8 on the second below it, 9-12 on the third
uniform int paints = 13;
uniform float far = 4.0;            // how many dots from an edge the picture still knows
uniform vec4 lits[13] : source_color;
uniform vec4 shades[13] : source_color;
// 1: its edge is soft, 2: it only darkens or lightens what is under it, 4: it shines by itself.
uniform int kinds[13];

uniform vec2 beat = vec2(0.0);      // where in its beat the body is, and the fins that fan by themselves
uniform vec2 swing = vec2(0.0);     // how far they go
uniform float along = 5.7;          // how quickly the wave goes through it: radians in its length
uniform vec2 bend = vec2(0.0);      // how much it is curved sideways and up or down as a whole
uniform float flow = 0.0;           // beats in a second without anybody giving them (for shoals)

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;
varying float v_shine;

void vertex() {
	v_at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 way = (COLOR.rgb * 255.0 - 127.0) / 127.0 * SWING;
	bool alone = COLOR.a > 0.755;
	float late = alone ? (COLOR.a - 0.76) / 0.24 * TAU : COLOR.a / 0.75 * 2.0 * TAU;
	vec2 now = beat + vec2(1.0, 0.45) * (TIME * flow * TAU + dot(MODEL_MATRIX[3].xyz, vec3(3.1, 1.7, 2.3)) * step(0.0001, flow));
	float at = (alone ? now.y : now.x) - late;
	float much = alone ? swing.y : swing.x;
	float slope = alone ? 0.0 : dot(way, NORMAL) * cos(at) * much * along;
	VERTEX += way * sin(at) * much;
	// As a whole it bends more the farther from the middle.
	vec2 curved = bend * VERTEX.z * VERTEX.z;
	slope -= dot(bend, NORMAL.xy) * VERTEX.z * 2.0;
	VERTEX.xy += curved;
	NORMAL = normalize(NORMAL + vec3(0.0, 0.0, slope));
}

void fragment() {
	vec2 at = vec2(UV.x, UV.y / float(pages));
	vec2 dots = vec2(textureSize(skin, 0));
	vec2 px = fwidth(at * dots);
	// How many dots of the picture there are in one of the screen.
	float fine = clamp(length(px) * 0.75, 0.02, far * 2.0);
	vec4 page[3];
	page[0] = texture(skin, at);
	page[1] = pages > 1 ? texture(skin, at + vec2(0.0, 1.0 / float(pages))) : vec4(0.0);
	page[2] = pages > 2 ? texture(skin, at + vec2(0.0, 2.0 / float(pages))) : vec4(0.0);
	vec3 lit = color_in(lits[0].rgb);
	vec3 shade = color_in(shades[0].rgb);
	float shine = (kinds[0] & 4) != 0 ? 1.0 : 0.0;
	for (int i = 1; i < MOST; i++) {
		if (i >= paints) {
			break;
		}
		float inside = page[(i - 1) / 4][(i - 1) % 4];
		float how = (kinds[i] & 1) != 0 ? smoothstep(0.02, 0.98, inside) : clamp((inside - 0.5) * far * 2.0 / fine + 0.5, 0.0, 1.0);
		vec3 l = color_in(lits[i].rgb);
		vec3 s = color_in(shades[i].rgb);
		if ((kinds[i] & 2) != 0) {
			// White would be twice as light, and middle grey changes nothing.
			lit = min(mix(lit, lit * l * 4.7, how), vec3(1.0));
			shade = min(mix(shade, shade * s * 4.7, how), vec3(1.0));
		} else {
			lit = mix(lit, l, how);
			shade = mix(shade, s, how);
			shine = mix(shine, (kinds[i] & 4) != 0 ? 1.0 : 0.0, how);
		}
	}
	lit = color_out(lit);
	shade = color_out(shade);
	vec3 plain = lit;
	v_wobble = paint_over(v_at, length(VERTEX), 9.0, lit, shade);
	v_lit = mix(lit, plain, shine);
	v_shade = mix(shade, plain, shine);
	v_shine = shine;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mix(cel_shade(v_shade), plain, shine);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
