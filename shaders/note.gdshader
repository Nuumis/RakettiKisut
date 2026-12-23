// (kalastus) A paper note that hangs from its pin outdoors (scripts/order_board.gd): white
// paper with a picture from ui/icons.png on it, once, twice or three times, and two lines
// of writing that cannot be read. Its lower end moves in the wind.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform sampler2D pictures : source_color, filter_linear_mipmap;
// Which part of them: from x, y so wide and so high (0 to 1). No picture: wide is 0.
uniform vec4 part = vec4(0.0);
uniform int many = 1;
uniform vec4 paper : source_color = vec4(1.0, 0.984, 0.902, 1.0);
uniform vec4 paper_shade : source_color = vec4(0.86, 0.79, 0.61, 1.0);
uniform vec4 ink : source_color = vec4(0.263, 0.161, 0.122, 1.0);

varying vec3 v_lit;
varying vec3 v_shade;

void vertex() {
	float down = UV.y;
	float beat = TIME * 1.7 + dot(MODEL_MATRIX[3].xyz, vec3(3.1, 1.7, 2.3)) * 3.0;
	VERTEX.z += down * down * (0.030 + 0.022 * sin(beat) + 0.010 * sin(beat * 2.7));
	VERTEX.x += down * 0.006 * sin(beat * 0.8);
}

void fragment() {
	vec3 lit = paper.rgb;
	vec3 shade = paper_shade.rgb;
	// The edge is cut by hand.
	vec2 in_ = min(UV, 1.0 - UV) * vec2(0.30, 0.38);
	float cut = 0.004 + 0.003 * sin(UV.y * 31.0) * sin(UV.x * 23.0 + 1.0);
	if (min(in_.x, in_.y) < cut) {
		discard;
	}
	float line = step(min(in_.x, in_.y), cut + 0.007);
	if (part.z > 0.0) {
		float big = many == 1 ? 0.84 : 0.56;
		for (int k = 0; k < many; k++) {
			vec2 middle = many == 1 ? vec2(0.5, 0.40) : vec2(0.31 + 0.38 * float(k % 2), 0.27 + 0.235 * float(k));
			if (many == 3 && k == 2) {
				middle.x = 0.5;
			}
			vec2 there = (UV - middle) / vec2(big, big * 0.30 / 0.38) + 0.5;
			if (there.x > 0.0 && there.x < 1.0 && there.y > 0.0 && there.y < 1.0) {
				vec4 dab = textureLod(pictures, part.xy + there * part.zw, 2.0);
				lit = mix(lit, dab.rgb, dab.a);
				shade = mix(shade, dab.rgb * 0.8, dab.a);
			}
		}
	}
	for (int k = 0; k < 2; k++) {
		float y = 0.80 + 0.075 * float(k) + 0.008 * sin(UV.x * 38.0 + float(k) * 2.0);
		if (abs(UV.y - y) < 0.011 && UV.x > 0.2 && UV.x < (k == 0 ? 0.82 : 0.6)) {
			line = 1.0;
		}
	}
	lit = mix(lit, ink.rgb, line);
	shade = mix(shade, ink.rgb * 0.85, line);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, 0.0, 0.0);
}
