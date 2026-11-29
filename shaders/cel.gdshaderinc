// Shared two-tone ("cel") lighting used by every surface in the game.
//
// A surface shows either its lit colour or its shade colour, never a blend.
// The shade colour is written as emission, and each light then adds
// (lit - shade) wherever it reaches, so a fully lit surface shows exactly
// its lit colour: the palette colours appear on screen unchanged.

// Set from world.gd: white by day, golden at dusk, plum at night.
global uniform vec3 world_tint;

uniform float band_edge : hint_range(-1.0, 1.0) = 0.08;
uniform float band_soft : hint_range(0.0, 0.5) = 0.015;
// 0 = ignore the day/night tint (used for things far away in the sky).
uniform float tint_amount : hint_range(0.0, 1.0) = 1.0;

vec3 cel_tint() {
	return mix(vec3(1.0), world_tint, tint_amount);
}

vec3 cel_light(vec3 n, vec3 l, float atten, vec3 light_color, vec3 lit, vec3 shade) {
	float facing = smoothstep(band_edge - band_soft, band_edge + band_soft, dot(n, l));
	float unshadowed = smoothstep(0.35, 0.65, atten);
	// LIGHT_COLOR arrives multiplied by PI, hence the division.
	return max(lit - shade, vec3(0.0)) * cel_tint() * facing * unshadowed * light_color / PI;
}
