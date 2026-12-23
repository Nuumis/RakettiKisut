// The two-tone material for things of many colours that are melted into one shape
// (scripts/painted.gd): every point brings its own lit colour and shade colour with
// it, so a whole shop with everything in it is drawn in one go.
//
//   COLOR.rgb    the lit colour            COLOR.a    0: it shines by itself (a lamp, a window)
//   UV2.x        the shade colour, three bytes in one number
//   UV2.y        which side of the house it belongs to (the lowest three bits) and how strong its grain is
//   UV           metres along and across the wood, for the grain
//
// painted.gdshader is this as it is. painted_open.gdshader can also take away whole sides
// of a house, softly like paint in water, so that one sees in (scripts/shop_house.gd).

#include "res://shaders/cel.gdshaderinc"

// Cloth: how far it moves in the wind, in metres, where its weight (the grain) is 1.
uniform float wind = 0.0;
// How much darker and mossier walls get toward the ground, and how high up that reaches.
uniform float damp = 0.0;
uniform float damp_height = 0.9;
uniform vec4 damp_color : source_color = vec4(0.36, 0.46, 0.33, 1.0);

// Nothing built by hand is straight: how much wider each metre up is than the one below,
// how much it leans to the side and toward the back, and how much it is twisted.
uniform vec4 crook = vec4(0.0);
// It hangs or turns: round which way (xyz) and how far to each side (w, radians), and how fast.
uniform vec4 swing = vec4(0.0);
uniform float swing_speed = 1.0;

varying vec3 v_at;
varying vec3 v_own_lit;
varying vec3 v_own_shade;
varying vec3 v_grain;  // metres along and across, and how strong
varying float v_glow;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

#ifdef OPENS
// How far each side of the house is gone, 0 to 1.
uniform float gone[8];
varying float v_gone;
#endif

// A colour kept in the points is as the screen shows it. This makes it what a uniform
// with `source_color` would be with this renderer.
vec3 own_color(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
#endif
}

void vertex() {
	int how = int(UV2.y + 0.5);
	int three = int(UV2.x + 0.5);
	float strong = float(how >> 3) / 31.0;
	v_own_lit = own_color(COLOR.rgb);
	v_own_shade = own_color(vec3(float(three & 255), float((three >> 8) & 255), float(three >> 16)) / 255.0);
	v_glow = 1.0 - COLOR.a;
	v_grain = vec3(UV, strong);
#ifdef OPENS
	v_gone = gone[how & 7];
	if (v_gone > 0.99) {
		VERTEX = vec3(0.0);  // quite gone: nothing is left of it. (Another mesh throws the shadow.)
	}
#endif
	v_at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	if (crook != vec4(0.0)) {
		float up = max(VERTEX.y, 0.0);
		float a = crook.w * up;
		VERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz * (1.0 + crook.x * up) + crook.yz * up;
	}
	if (swing.w != 0.0) {
		vec3 place = MODEL_MATRIX[3].xyz;
		float beat = TIME * swing_speed + dot(place, vec3(0.7, 0.3, 0.5));
		float a = swing.w * (sin(beat) * 0.6 + sin(beat * 1.73 + 1.0) * 0.4);
		vec3 k = swing.xyz;
		VERTEX = VERTEX * cos(a) + cross(k, VERTEX) * sin(a) + k * dot(k, VERTEX) * (1.0 - cos(a));
		NORMAL = NORMAL * cos(a) + cross(k, NORMAL) * sin(a) + k * dot(k, NORMAL) * (1.0 - cos(a));
	}
	if (wind > 0.0) {
		vec3 place = MODEL_MATRIX[3].xyz;
		float beat = TIME * 1.7 + dot(VERTEX, vec3(1.3, 0.4, 0.9)) + dot(place, vec3(0.31, 0.17, 0.23));
		VERTEX += (NORMAL * sin(beat) + vec3(0.35, 0.0, 0.2) * sin(beat * 0.61 + 1.0)) * wind * strong;
		v_grain.z = 0.0;
	}
}

void fragment() {
	float far = length(VERTEX);
#ifdef OPENS
	if (v_gone > 0.0) {
		float wet = paint_noise(v_at * 1.7 + 3.1) * 0.62 + paint_noise(v_at * 6.3 + 7.7) * 0.38;
		if (wet < v_gone * 1.1 - 0.05) {
			discard;
		}
	}
#endif
	vec3 lit = v_own_lit;
	vec3 shade = v_own_shade;
	if (v_glow < 0.5) {
		float near = 1.0 - smoothstep(9.0, 20.0, far);
		if (v_grain.z > 0.01 && near > 0.0) {
			// Dry strokes of a brush along the wood.
			float stroke = paint_noise(vec3(v_grain.x * 1.15, v_grain.y * 30.0, 3.7));
			float fine = paint_noise(vec3(v_grain.x * 2.9, v_grain.y * 71.0, 8.3));
			float dark = smoothstep(0.56, 0.64, stroke) * 0.75 + smoothstep(0.62, 0.7, fine) * 0.4;
			float pale = 1.0 - smoothstep(0.2, 0.27, stroke);
			float k = 1.0 + (pale * 0.12 - dark * 0.26) * v_grain.z * near;
			lit = color_out(color_in(lit) * k);
			shade = color_out(color_in(shade) * k);
		}
		if (damp > 0.0) {
			float low = damp * (1.0 - smoothstep(0.0, damp_height, v_at.y + (paint_noise(v_at * 2.1) - 0.5) * 0.5));
			vec3 d = color_in(damp_color.rgb);
			lit = color_out(mix(color_in(lit), color_in(lit) * d * 1.9, low));
			shade = color_out(mix(color_in(shade), color_in(shade) * d * 1.9, low));
		}
		v_wobble = paint_over(v_at, far, 3.0, lit, shade);
		EMISSION = cel_shade(shade);
	} else {
		v_wobble = 0.0;
		EMISSION = lit;
	}
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	if (v_glow < 0.5) {
		DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	}
}
