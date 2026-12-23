// The hero's hair, cat ears and tail. Each piece hangs from a joint of its own; the loose ones bend
// softly from there to the tip. A hat presses the hair under it onto the round of the head.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

#include "res://shaders/hero.gdshaderinc"

// The light on the hair: painted where the locks turn up, in the paint 0 only.
uniform vec4 gleam_lit : source_color = vec4(0.541, 0.373, 0.286, 1.0);
uniform vec4 gleam_shade : source_color = vec4(0.416, 0.267, 0.204, 1.0);
uniform float gleam = 1.0;
// Whether the places of the paints 3 to 6 tell which locks belong together (models/hero_hair.py):
// where two groups meet a thin line is drawn. Without it they are paints as in the ears and the tails.
uniform bool locks = false;
// How far the tip is turned, about x and z (radians), and how long the piece is (metres). It hangs down from y = 0.
uniform vec2 bend = vec2(0.0);
uniform float long = 0.2;
// A tail: how far it waves from side to side (metres at its tip) and where in its wave it is. It
// is as long as `long`, measured along -> the paint of the eighth place is not used in it.
uniform vec2 wave = vec2(0.0);
// A hat: from what height above the middle of the head it covers the hair (y), and how much lower
// for each metre toward the back (x). The hair above that is pressed onto a ball.
uniform vec2 hat = vec2(0.0, 9.0);
// A band instead of a hat: the hair above this height is free again (x), and the ball is so much bigger (y).
uniform vec2 hat_band = vec2(9.0, 0.0);
// Where this piece hangs, seen from the middle of the head.
uniform vec3 hangs = vec3(0.0);

// Small round curls drawn on the hair: how far apart they are in metres (0: none), and the ball they lie on.
uniform float curls = 0.0;
uniform vec4 curls_on = vec4(0.0, 0.06, 0.04, 0.25);

const vec3 BALL = vec3(0.0, 0.025, 0.035);
const float BALL_WIDE = 0.210;

varying vec3 v_at;
varying vec3 v_out;
varying vec3 v_facing;

vec3 turn_about(vec3 p, float x, float z) {
	float cx = cos(x);
	float sx = sin(x);
	p = vec3(p.x, p.y * cx - p.z * sx, p.y * sx + p.z * cx);
	float cz = cos(z);
	float sz = sin(z);
	return vec3(p.x * cz - p.y * sz, p.x * sz + p.y * cz, p.z);
}

void vertex() {
	v_at = VERTEX;
	v_out = NORMAL;
	v_first = COLOR;
	v_second = CUSTOM0;
	if (hat.y < 5.0) {
		vec3 q = VERTEX + hangs - BALL;
		float edge = hat.y - hat.x * (q.z + BALL.z);
		float under = smoothstep(edge - 0.030, edge + 0.012, q.y + BALL.y);
		under *= 1.0 - smoothstep(hat_band.x - 0.012, hat_band.x + 0.030, q.y + BALL.y);
		float far = length(q);
		VERTEX += q / far * (min(far, BALL_WIDE + hat_band.y) - far) * under;
	}
	if (bend.x != 0.0 || bend.y != 0.0) {
		float t = clamp(-VERTEX.y / long, 0.0, 1.3);
		t *= t;
		VERTEX = turn_about(VERTEX, bend.x * t, bend.y * t);
		NORMAL = turn_about(NORMAL, bend.x * t, bend.y * t);
	}
	if (wave.x != 0.0) {
		float t = clamp(length(VERTEX) / long, 0.0, 1.2);
		VERTEX.x += sin(wave.y - t * 2.6) * wave.x * t * t;
	}
	v_facing = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

// How strongly a brush stroke of a curl covers this place: open rings of all turns, not in every cell.
float curl_line(vec3 p, float px) {
	vec3 d = normalize(p - curls_on.xyz);
	float up = asin(clamp(d.y, -1.0, 1.0)) * curls_on.w / curls;
	float row = floor(up);
	float n = max(1.0, floor(6.28318 * curls_on.w * cos((row + 0.5) * curls / curls_on.w) / curls + 0.5));
	float along = (atan(d.x, -d.z) / 6.28318 + 0.5) * n + 0.5 * mod(row, 2.0);
	float col = mod(floor(along), n);
	float any = fract(row * 0.7549 + col * 0.5698 + 0.13);
	if (any < 0.22) {
		return 0.0;
	}
	float a = any * 41.0;
	vec2 q = vec2(fract(along), fract(up)) - 0.5 - vec2(cos(a * 1.7), sin(a * 2.3)) * 0.13;
	float turn = abs(mod(atan(q.y, q.x) - a + 3.14159, 6.28318) - 3.14159);
	float ring = abs(length(q) - 0.17 - 0.09 * fract(any * 7.3) - 0.020 * turn) * curls;
	return cover(0.0024 * smoothstep(2.3, 1.2, turn) - ring, px) * smoothstep(2.35, 2.2, turn);
}

void fragment() {
	// (Both sides are drawn, so that a tiny gap between two locks shows hair; the way out stays the one of the outside.)
	NORMAL = normalize(v_facing);
	int which = locks ? strongest(vec4(v_first.xyz, 0.0), vec4(0.0)) : strongest(v_first, v_second);
	vec3 lit = lit_colors[which].rgb;
	vec3 shade = shade_colors[which].rgb;
	if (which == 0 && gleam > 0.0) {
		// On the head it goes round like a ring, on what hangs it follows the way the lock turns.
		vec3 round_it = normalize(v_at + hangs - BALL);
		vec3 n = normalize(mix(normalize(v_out), round_it, dot(hangs, hangs) < 0.0001 ? 0.72 : 0.0));
		float px = max(fwidth(n.y), 0.004);
		float a = atan(n.x, -n.z);
		// Short strokes of a brush, side by side.
		float stroke = 0.040 + 0.040 * sin(a * 6.0 + 1.0) + 0.020 * sin(a * 15.0 + 0.6);
		float at_height = 0.74 + 0.030 * sin(a * 11.0) + 0.02 * sin(a * 27.0);
		float g = cover(stroke - abs(n.y - at_height), px) * gleam * (1.0 - smoothstep(0.10, 0.25, v_second.w));
		lit = mix(lit, gleam_lit.rgb, g);
		shade = mix(shade, gleam_shade.rgb, g);
	}
	float line = groove(v_second.w);
	if (locks) {
		vec4 g = vec4(v_first.w, v_second.xyz);
		float most = max(max(g.x, g.y), max(g.z, g.w));
		float next = max(min(max(g.x, g.y), max(g.z, g.w)), max(min(g.x, g.y), min(g.z, g.w)));
		float apart = most - next;
		float px = max(fwidth(apart), 0.001);
		// The brush presses now more, now less.
		float press = 0.14 + 0.08 * sin(v_at.y * 41.0 + v_at.x * 23.0) + 0.04 * sin(v_at.z * 67.0 + v_at.x * 31.0);
		line = which == 0 ? cover(press - apart, px) * 0.72 * clamp(press / px, 0.0, 1.0) : line;
	}
	if (curls > 0.0 && which == 0) {
		line = max(line, curl_line(v_at, max(length(fwidth(v_at)) * 0.6, 0.0002)) * 0.55);
	}
	lit = darker(lit, line);
	shade = darker(shade, line);
	v_wobble = paint_over(v_at + hangs, length(VERTEX), 3.0, lit, shade) * 0.6;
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
