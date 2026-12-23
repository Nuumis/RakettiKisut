// A football: 12 dark five-sided patches and 20 pale six-sided ones, sewn together. The
// patches are worked out for every dot from which way it is from the middle of the ball, so
// the seams are as sharp close by as far away. (scripts/games/ball.gd)
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec3 five[12];
uniform vec3 six[20];
uniform vec4 pale_lit : source_color;
uniform vec4 pale_shade : source_color;
uniform vec4 dark_lit : source_color;
uniform vec4 dark_shade : source_color;
uniform vec4 seam_lit : source_color;
uniform vec4 seam_shade : source_color;

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

void vertex() {
	v_at = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(v_at);
	float near5 = -1.0;
	float near6 = -1.0;
	float next6 = -1.0;
	for (int i = 0; i < 12; i++) {
		near5 = max(near5, dot(d, five[i]));
	}
	for (int i = 0; i < 20; i++) {
		float k = dot(d, six[i]);
		if (k > near6) {
			next6 = near6;
			near6 = k;
		} else if (k > next6) {
			next6 = k;
		}
	}
	float a5 = acos(clamp(near5, -1.0, 1.0)) + 0.054;
	float a6 = acos(clamp(near6, -1.0, 1.0));
	float b6 = acos(clamp(next6, -1.0, 1.0));
	bool dark = a5 < a6;
	float seam = (dark ? a6 - a5 : min(a5 - a6, b6 - a6)) * 0.62;
	vec3 lit = dark ? dark_lit.rgb : pale_lit.rgb;
	vec3 shade = dark ? dark_shade.rgb : pale_shade.rgb;
	float wide = max(0.030, fwidth(seam) * 0.8);
	if (seam < wide) {
		lit = seam_lit.rgb;
		shade = seam_shade.rgb;
	}
	// The leather is a little worn here and there.
	v_wobble = paint_over(v_at * 0.5, length(VERTEX), 3.0, lit, shade);
	// (Every patch is stuffed: it bends in toward its seam.)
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
