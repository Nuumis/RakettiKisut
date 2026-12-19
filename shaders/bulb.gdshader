// The bulbs of the Christmas lights (fairy_lights.gd), all of a string in one
// batch. Each knows how far from the switch it is (INSTANCE_CUSTOM.x, metres)
// and comes on when the wave of light reaches it.
shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

global uniform vec3 world_tint;

// How far the light has come, in metres.
uniform float wave = -5.0;
// Above 0: pulses run along the string, away from the switch.
uniform float run = 0.0;
// 0 = every bulb its own colour, 1 = warm white, 2 = ice, 3 = a wandering rainbow.
uniform int mode = 0;

varying flat vec3 v_color;

vec3 rainbow(float k) {
	return clamp(abs(fract(k + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

void vertex() {
	float delay = INSTANCE_CUSTOM.x;
	float own = INSTANCE_CUSTOM.y;
	vec3 c = COLOR.rgb;
	if (mode == 1) {
		c = vec3(1.0, 0.72, 0.32);
	} else if (mode == 2) {
		c = own < 0.5 ? vec3(0.32, 0.62, 1.0) : vec3(0.85, 0.95, 1.0);
	} else if (mode == 3) {
		c = rainbow(delay * 0.035 - TIME * 0.12) * 0.9 + 0.08;
	}
	float lit = step(delay, wave);
	float beat = 0.86 + 0.14 * sin(TIME * (1.6 + own * 1.7) + own * 40.0);
	if (run > 0.0) {
		beat = 0.5 + 0.8 * smoothstep(0.4, 1.0, sin(delay * 0.45 - TIME * 4.5));
	}
	// It flares up as it comes on.
	float flash = lit * exp(-max(wave - delay, 0.0) * 0.35);
	v_color = mix(c * 0.16 * world_tint + vec3(0.003), c * beat + vec3(flash * 0.7), lit);
	VERTEX *= 1.0 + flash * 0.8 + lit * (beat - 0.8) * 0.5;
}

void fragment() {
	// Whiter in the middle, like a real bulb.
	float middle = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	ALBEDO = color_out(v_color + v_color * middle * 0.5 + max(v_color.r, max(v_color.g, v_color.b)) * middle * 0.3);
}
