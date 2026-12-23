// Things that hang in the air and move in the wind: bunting, strings of paper lanterns, flags,
// washing (scripts/cloth.gd). The skin lies in a frame of its own: X along the rope, Y up, Z across,
// and the wind blows along Z. Each point knows
//   UV.x   how far its place on the rope swings (0 at the ends, 1 in the middle)
//   UV.y   when it moves (each flag has a moment of its own)
//   UV2.x  how many metres it hangs below the rope: it swings round it
//   UV2.y  how many metres it is from the pole a flag is tied to: waves run along it
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;  // (Godot turns the normals of back sides round by itself)

#include "res://shaders/props.gdshaderinc"

uniform vec4 lit_colors[8] : source_color;
uniform vec4 shade_colors[8] : source_color;
// How far the middle of the rope swings, in metres.
uniform float slack = 0.05;
// How hard it blows (1 is a mild day).
uniform float wind = 1.0;
// How much what hangs is lifted by the wind: light flags 1, heavy lanterns 0.4.
uniform float airy = 1.0;

void vertex() {
	v_at = VERTEX;
	v_first = COLOR;
	v_second = CUSTOM0;
	float own = dot(MODEL_MATRIX[3].xyz, vec3(0.31, 0.17, 0.23));
	float moment = UV.y * 6.2832;
	float gust = wind * (0.62 + 0.38 * sin(TIME * 0.47 + own + UV.y * 1.7));
	// The rope.
	float beat = TIME * 0.95 + own;
	VERTEX.z += sin(beat) * UV.x * slack * wind;
	VERTEX.y += (cos(beat * 2.0) - 1.0) * UV.x * slack * 0.2 * wind;
	// What hangs from it.
	float a = airy * gust * (0.30 + 0.34 * sin(TIME * 2.1 + moment + own) + 0.16 * sin(TIME * 3.7 + moment * 2.3));
	float s = sin(a);
	float c = cos(a);
	VERTEX.z += s * UV2.x;
	VERTEX.y += (1.0 - c) * UV2.x;
	NORMAL.yz = vec2(c * NORMAL.y + s * NORMAL.z, c * NORMAL.z - s * NORMAL.y);
	// What is tied at one side: waves run along it, and grow.
	float far = UV2.y;
	if (far > 0.0) {
		float grow = min(far * 1.6, 0.55 + far * 0.35);
		float run = far * 7.5 - TIME * 5.2 + own + VERTEX.y * 1.4;
		float high = 0.085 * grow * (0.75 + 0.25 * gust);
		VERTEX.z += sin(run) * high + sin(run * 0.43 + 1.0) * high * 0.6;
		VERTEX.y -= far * far * 0.05 * (1.6 - gust) - sin(run * 0.5 + 2.0) * 0.02 * far;
		NORMAL = normalize(NORMAL + vec3(-cos(run) * high * 7.5 * sign(NORMAL.z), 0.0, 0.0));
	}
}

void fragment() {
	int which = paint_here(v_first, v_second);
	vec3 lit = lit_colors[which].rgb;
	vec3 shade = shade_colors[which].rgb;
	v_shine = shade_colors[which].a < 0.5 ? how_dark() : 0.0;
	v_wobble = paint_over(v_at, length(VERTEX), 3.0, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = own_light(lit, shade, v_shine);
}

void light() {
	DIFFUSE_LIGHT += (1.0 - v_shine) * cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
