// The evening sky behind the child on the page where the hero is made (maker_stage.gd): layers of
// watercolour from apricot to violet, a moon with a cat's paw on it, stars and slow clouds.
// It is painted on one flat sheet far behind. Everything is in metres on that sheet, from its middle.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform vec4 low : source_color = vec4(0.97, 0.73, 0.50, 1.0);
uniform vec4 rosy : source_color = vec4(0.88, 0.56, 0.55, 1.0);
uniform vec4 high : source_color = vec4(0.53, 0.42, 0.65, 1.0);
uniform vec4 top : source_color = vec4(0.30, 0.27, 0.52, 1.0);
uniform vec4 moon_color : source_color = vec4(0.98, 0.93, 0.76, 1.0);
uniform vec4 star_color : source_color = vec4(0.99, 0.95, 0.76, 1.0);
uniform vec4 cloud_color : source_color = vec4(0.96, 0.75, 0.66, 1.0);
// How far the sky has moved to the side, as the view went over to one child.
uniform float pan = 0.0;
// The moon: its middle and how big it is. It does not pan: it is put where there is room for it.
uniform vec3 moon = vec3(0.0, 6.0, 2.4);
// A wish: a shooting star on its way, 0 to 1, or less than 0 for none.
uniform float wish = -1.0;
uniform vec2 wish_from = vec2(-14.0, 10.0);

varying vec2 v_at;

void vertex() {
	v_at = VERTEX.xy;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.31);
}

float noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 paint_at(float t) {
	vec3 c = mix(color_in(low.rgb), color_in(rosy.rgb), smoothstep(0.0, 0.34, t));
	c = mix(c, color_in(high.rgb), smoothstep(0.30, 0.68, t));
	return mix(c, color_in(top.rgb), smoothstep(0.62, 1.0, t));
}

float round_spot(vec2 p, vec2 at, float r, float soft) {
	return 1.0 - smoothstep(r - soft, r + soft, length(p - at));
}

// A cloud with a flat foot: heaps of balls, cut off below.
float cloud(vec2 p, float big, float soft) {
	p /= big;
	soft /= big;
	float d = length((p - vec2(-1.25, 0.08)) * vec2(0.8, 1.0)) - 0.42;
	d = min(d, length(p - vec2(-0.55, 0.30)) - 0.55);
	d = min(d, length(p - vec2(0.25, 0.42)) - 0.68);
	d = min(d, length(p - vec2(0.98, 0.20)) - 0.46);
	d = min(d, length((p - vec2(1.55, 0.02)) * vec2(0.8, 1.0)) - 0.30);
	d = max(d, -(p.y + 0.10 + 0.03 * sin(p.x * 5.0)));
	return 1.0 - smoothstep(-soft, soft, d);
}

void fragment() {
	float px = fwidth(v_at.y);
	vec2 at = v_at + vec2(pan, 0.0);

	// The layers of paint, each with an edge that a wet brush has left.
	const float LAYERS = 9.0;
	float up = (v_at.y + 9.5) / 22.0 + (noise(at * vec2(0.13, 0.05)) - 0.5) * 0.16 + (noise(at * vec2(0.7, 0.9) + 7.0) - 0.5) * 0.012;
	float t = up * LAYERS;
	float edge = fract(t);
	float soft = clamp(fwidth(t) * 1.2, 0.0, 0.5);
	float layer = (floor(t) + smoothstep(0.5 - soft, 0.5 + soft, edge)) / LAYERS;
	vec3 c = paint_at(clamp(layer, 0.0, 1.0));
	// A little more paint has gathered along each edge.
	c *= 1.0 - 0.05 * smoothstep(0.22, 0.0, abs(edge - 0.5));

	// Stars, more of them higher up. Some twinkle.
	float dark = smoothstep(0.42, 0.95, up);
	vec2 cell = floor(at / 2.1);
	vec2 spot = (vec2(hash(cell + 3.1), hash(cell + 17.7)) * 0.62 + 0.19) * 2.1;
	vec2 d = abs(at - cell * 2.1 - spot);
	float chance = hash(cell + 41.3);
	float big = mix(0.10, 0.30, pow(hash(cell + 5.9), 3.0)) * (0.82 + 0.18 * sin(TIME * (1.0 + chance * 2.0) + chance * 40.0));
	// Four points: thin arms and a small heart.
	float star = pow(d.x + 0.0001, 0.55) + pow(d.y + 0.0001, 0.55);
	float shines = (1.0 - smoothstep(pow(big, 0.55) - 0.09, pow(big, 0.55) + 0.02, star)) * step(chance, 0.62 * dark);

	// The moon, with two soft rings of light round it.
	vec2 m = v_at - moon.xy;
	float far = length(m);
	float on_moon = 1.0 - smoothstep(moon.z - px, moon.z + px, far);
	vec3 light = color_in(moon_color.rgb);
	c = mix(c, light, 0.13 * (1.0 - smoothstep(moon.z * 1.42 - px, moon.z * 1.42 + px, far + noise(m * 1.3) * 0.12)));
	c = mix(c, light, 0.10 * (1.0 - smoothstep(moon.z * 2.0 - px, moon.z * 2.0 + px, far + noise(m * 1.1 + 4.0) * 0.2)));
	shines *= 1.0 - smoothstep(moon.z * 1.9, moon.z * 1.5, far);
	c = mix(c, color_in(star_color.rgb), shines);
	vec2 q = m / moon.z;
	vec3 face = light * (0.94 + 0.08 * noise(q * 3.0 + 2.0));
	// (The shaded side, and the paw: one big pad and four toes.)
	face *= mix(vec3(1.0), vec3(0.93, 0.86, 0.82), smoothstep(-px, px, (length(q - vec2(-0.20, 0.17)) - 1.0) * moon.z));
	float paw = round_spot(q * vec2(0.86, 1.0), vec2(0.02, -0.22), 0.25, px / moon.z);
	paw = max(paw, round_spot(q, vec2(-0.36, 0.06), 0.105, px / moon.z));
	paw = max(paw, round_spot(q, vec2(-0.13, 0.27), 0.12, px / moon.z));
	paw = max(paw, round_spot(q, vec2(0.17, 0.27), 0.12, px / moon.z));
	paw = max(paw, round_spot(q, vec2(0.40, 0.05), 0.105, px / moon.z));
	face = mix(face, face * vec3(0.90, 0.79, 0.72), paw * 0.8);
	c = mix(c, face, on_moon);

	// Clouds drift by, one behind another.
	for (int k = 0; k < 4; k++) {
		float n = float(k);
		float width = 62.0;
		float x = mod(at.x * (0.9 + n * 0.05) + TIME * (0.16 + 0.05 * n) + n * 17.0, width) - width * 0.5;
		float high_up = -1.6 + 3.1 * hash(vec2(n, 2.0)) + (n > 1.5 ? 5.2 : 0.0);
		float size = 1.9 + 1.1 * hash(vec2(n, 9.0));
		float here = cloud(vec2(x, v_at.y - high_up), size, px);
		float below = cloud(vec2(x + 0.25, v_at.y - high_up - size * 0.24), size, px);
		vec3 lit = mix(color_in(cloud_color.rgb), paint_at(clamp((high_up + 9.5) / 22.0, 0.0, 1.0)), 0.30 + 0.10 * n);
		c = mix(c, mix(lit * vec3(0.90, 0.84, 0.90), lit, below), here * 0.92);
	}

	// Somebody's wish.
	if (wish >= 0.0) {
		vec2 way = normalize(vec2(1.0, -0.36));
		vec2 head = wish_from + way * wish * 26.0;
		vec2 off = v_at - head;
		float along = dot(off, -way);
		float side = abs(dot(off, vec2(way.y, -way.x)));
		float tail = step(0.0, along) * (1.0 - smoothstep(0.0, 7.0, along));
		float glow = (1.0 - smoothstep(0.0, 0.20 * tail + 0.02, side)) * tail;
		glow = max(glow, 1.0 - smoothstep(0.16, 0.34, length(off)));
		c = mix(c, color_in(star_color.rgb), glow * sin(clamp(wish, 0.0, 1.0) * PI));
	}
	ALBEDO = color_out(c);
}
