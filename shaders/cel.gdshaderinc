// Shared two-tone ("cel") lighting used by every surface in the game.
//
// A surface shows either its lit colour or its shade colour, never a blend.
// The shade colour is written as emission, and each light then adds
// (lit - shade) wherever it reaches, so a fully lit surface shows exactly
// its lit colour: the palette colours appear on screen unchanged.

#include "res://shaders/colors.gdshaderinc"

// Set from world.gd: white by day, golden at dusk, plum at night.
global uniform vec3 world_tint;

// The look (looks.gd). All zero: the plain two tones.
// edge: how soft the light's edge is, how much a brush wobbles it, a warm
// glowing band along it, and how far the shade turns toward blue.
global uniform vec4 look_edge;
// paint: patches of paint, how many of them in a metre, how far things fade
// into the air, and a rim of light.
global uniform vec4 look_paint;
global uniform vec3 look_air;

uniform float band_edge : hint_range(-1.0, 1.0) = 0.08;
uniform float band_soft : hint_range(0.0, 0.5) = 0.015;
// 0 = ignore the day/night tint (used for things far away in the sky).
uniform float tint_amount : hint_range(0.0, 1.0) = 1.0;

vec3 cel_tint() {
	return mix(vec3(1.0), world_tint, tint_amount);
}

// How a surface shines in its shade colour, for EMISSION.
vec3 cel_shade(vec3 shade) {
	return color_out(color_in(shade) * cel_tint());
}

float paint_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float paint_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(paint_hash(i), paint_hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(paint_hash(i + vec3(0.0, 1.0, 0.0)), paint_hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(paint_hash(i + vec3(0.0, 0.0, 1.0)), paint_hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(paint_hash(i + vec3(0.0, 1.0, 1.0)), paint_hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

// Paints over the two colours of a surface: patches, bluer shade, and air in
// between. `at` is a place fixed to the thing, `far` metres from the camera.
// Gives back how much the brush moves the light's edge here.
float paint_over(vec3 at, float far, float fineness, inout vec3 lit, inout vec3 shade) {
	vec3 l = color_in(lit);
	vec3 s = color_in(shade);
	float wobble = 0.0;
	if (look_edge.y > 0.0 || look_paint.x > 0.0) {
		vec3 p = at * fineness * look_paint.y;
		float big = paint_noise(p) * 0.62 + paint_noise(p * 2.6 + 4.2) * 0.38;
		wobble = (big * 2.0 - 1.0) * look_edge.y;
		float dab = floor(paint_noise(p * vec3(1.5, 0.9, 1.5) + 9.1) * 5.0) / 4.0;
		float fine = paint_noise(p * 3.7 + 2.2) - 0.5;
		float k = (dab - 0.5) * 2.0 + fine * 0.7;
		vec3 change = (1.0 + k * look_paint.x) * mix(vec3(1.0), mix(vec3(0.9, 1.0, 1.14), vec3(1.1, 1.0, 0.86), dab), look_paint.x * 3.0);
		l *= change;
		s *= change;
	}
	s *= mix(vec3(1.0), vec3(0.84, 0.94, 1.32), look_edge.w);
	float air = look_paint.z * tint_amount * smoothstep(6.0, 44.0, far) * (1.0 - 0.75 * smoothstep(70.0, 200.0, far));
	s = mix(s, l, air * 0.5);
	vec3 color = look_air / max(cel_tint(), vec3(0.05));
	lit = color_out(mix(l, color, air));
	shade = color_out(mix(s, color, air));
	return wobble;
}

vec3 cel_light(vec3 n, vec3 l, float atten, vec3 light_color, vec3 lit, vec3 shade, bool from_afar, float wobble, float edge_on) {
	float soft = band_soft + look_edge.x;
	float toward = dot(n, l) + wobble;
	float facing = smoothstep(band_edge - soft, band_edge + soft, toward);
	float shadow_soft = min(0.15 + look_edge.x * 1.5, 0.48);
	float unshadowed = smoothstep(0.5 - shadow_soft, 0.5 + shadow_soft, atten);
	// LIGHT_COLOR arrives multiplied by PI, hence the division.
	vec3 dark = color_in(shade);
	vec3 added = max(color_in(lit) - dark, vec3(0.0)) * cel_tint() * facing * unshadowed * light_color / PI;
	if (from_afar) {
		float band = look_edge.z * smoothstep(band_edge - 0.2, band_edge + 0.02, toward) * (1.0 - smoothstep(band_edge + 0.04, band_edge + 0.26, toward));
		added += color_in(lit) * vec3(0.62, 0.16, 0.02) * band * cel_tint() * unshadowed * light_color / PI;
		float rim = look_paint.w * smoothstep(0.56, 0.74, edge_on) * facing;
		added += (color_in(lit) * 0.5 + 0.07) * vec3(1.0, 0.9, 0.7) * rim * cel_tint() * unshadowed * light_color / PI;
	}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// In the browser the sunlight (the one light with shadows) is painted in a
	// second round on top of the first. The sun is the only pure white light
	// from afar; the moon is bluish, has no shadows and needs no second round.
	if (from_afar && abs(light_color.r - light_color.b) < 0.001) {
		added = color_in(color_on_top(added, dark * cel_tint()));
	}
#endif
	return added;
}
