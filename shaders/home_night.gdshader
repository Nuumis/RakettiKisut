// What one sees through the telescope behind the planets: deep blue, a soft band of light, and stars.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_front;

#include "res://shaders/colors.gdshaderinc"

varying vec3 v_way;

void vertex() {
	v_way = VERTEX;
}

float dice(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	vec3 way = normalize(v_way);
	float band = exp(-8.0 * pow(way.y - 0.35 * way.x + 0.05, 2.0));
	vec3 c = mix(color_in(vec3(0.115, 0.13, 0.27)), color_in(vec3(0.30, 0.24, 0.43)), band * 0.75);
	for (int k = 0; k < 2; k++) {
		vec3 p = way * (k == 0 ? 17.0 : 34.0);
		vec3 cell = floor(p);
		float luck = dice(cell + float(k) * 7.0);
		vec3 middle = 0.5 + 0.3 * vec3(dice(cell + 1.0) - 0.5, dice(cell + 2.0) - 0.5, dice(cell + 3.0) - 0.5);
		float far = length(fract(p) - middle);
		float shine = 0.75 + 0.25 * sin(TIME * (1.0 + luck * 3.0) + luck * 40.0);
		c = mix(c, color_in(vec3(1.0, 0.94, 0.76)), step(0.80, luck) * smoothstep(0.17, 0.10, far) * shine);
	}
	ALBEDO = color_out(c);
}
