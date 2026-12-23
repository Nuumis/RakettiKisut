// Things of many colours melted into one shape (scripts/home/paint.gd): every point brings its
// own lit colour and shade colour with it, so a whole room is drawn in one go.
//
//   COLOR.rgb    the lit colour            COLOR.a    0: it shines by itself (a lamp)
//   CUSTOM0.rgb  the shade colour          CUSTOM0.a  a number up to 255: which bunch it belongs to
//                                                     (its lowest four bits) and how strong its grain is
//   UV           metres along and across the wood, for the grain

#include "res://shaders/cel.gdshaderinc"
#include "res://shaders/home_wash.gdshaderinc"

varying vec3 v_at;
varying vec3 v_own_lit;
varying vec3 v_own_shade;
varying vec3 v_grain;  // metres along and across, and how strong
varying float v_glow;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

#ifdef OPENS
// How far each bunch is gone, 0 to 1.
uniform float gone[16];
varying float v_gone;
// What stands between the camera and her has a hole there, so that she is always seen: how far it is
// open, and where in the world her feet, the middle of her head and the camera are. (Neither the
// mirrors nor the shadows know of it: they have cameras of their own.)
uniform float hole = 0.0;
uniform vec3 hole_feet;
uniform vec3 hole_head;
uniform vec3 hole_eye;
uniform float hole_low = -0.145;  // nothing lower than this over her feet is cut: a rug or a step hides nothing
varying flat vec3 v_feet;
varying flat vec3 v_head;
varying flat float v_hole;

float in_the_hole(vec3 at) {
	if (v_hole < 0.01 || at.z < min(v_feet.z, v_head.z) - 0.1 || at.z < (v_feet.z + v_head.z) * 0.5 + 0.36) {
		return 0.0;
	}
	if (dot(at - v_feet, normalize(v_head - v_feet)) < hole_low) {
		return 0.0;
	}
	// Everything as it is seen, in metres where she stands.
	vec2 p = at.xy / -at.z;
	vec2 a = v_feet.xy / -v_feet.z;
	vec2 b = v_head.xy / -v_head.z;
	vec2 up = b - a;
	float d = length(p - a - up * clamp(dot(p - a, up) / max(dot(up, up), 0.00001), 0.0, 1.0)) * -v_head.z;
	return v_hole * (1.0 - smoothstep(0.34, 0.62, d));
}
#endif

void vertex() {
	int how = int(CUSTOM0.a + 0.5);
	v_own_lit = kept_color(COLOR.rgb);
	v_own_shade = kept_color(CUSTOM0.rgb);
	v_glow = 1.0 - COLOR.a;
	v_grain = vec3(UV, float(how >> 4) / 15.0);
#ifdef OPENS
	v_gone = gone[how & 15];
	v_feet = (VIEW_MATRIX * vec4(hole_feet, 1.0)).xyz;
	v_head = (VIEW_MATRIX * vec4(hole_head, 1.0)).xyz;
	v_hole = distance(CAMERA_POSITION_WORLD, hole_eye) < 0.4 ? hole : 0.0;
#endif
	v_at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
#ifdef OPENS
	if (v_gone > 0.99) {
		VERTEX = vec3(0.0);  // quite gone: nothing is left of it
	}
#endif
}

void fragment() {
#ifdef OPENS
	if (washed(v_at, max(v_gone, in_the_hole(VERTEX)))) {
		discard;
	}
#endif
	float far = length(VERTEX);
	vec3 lit = v_own_lit;
	vec3 shade = v_own_shade;
	if (v_glow < 0.5) {
		float near = 1.0 - smoothstep(9.0, 20.0, far);
		if (v_grain.z > 0.03 && near > 0.0) {
			// Dry strokes of a brush along the wood.
			float stroke = paint_noise(vec3(v_grain.x * 1.15, v_grain.y * 30.0, 3.7));
			float fine = paint_noise(vec3(v_grain.x * 2.9, v_grain.y * 71.0, 8.3));
			float dark = smoothstep(0.56, 0.64, stroke) * 0.75 + smoothstep(0.62, 0.7, fine) * 0.4;
			float pale = 1.0 - smoothstep(0.2, 0.27, stroke);
			float k = 1.0 + (pale * 0.12 - dark * 0.26) * v_grain.z * near;
			lit = darker(lit, k);
			shade = darker(shade, k);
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
