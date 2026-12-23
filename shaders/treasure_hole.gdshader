shader_type spatial;
// A hole in the ground that is not there: a flat round leaf lies on the grass, and what is seen
// through it is worked out as if there were a bowl of soil under it (treasure/dig.gd).
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled;

#include "colors.gdshaderinc"

// Metres from the middle to the edge, and how deep it is.
uniform float wide = 0.3;
uniform float deep = 0.2;
uniform float light = 1.0;
uniform vec3 toward_sun = vec3(0.3, 0.8, 0.3);
uniform vec3 soil : source_color = vec3(0.478, 0.318, 0.227);
uniform vec3 soil_deep : source_color = vec3(0.200, 0.122, 0.094);
uniform vec3 loose : source_color = vec3(0.553, 0.376, 0.267);
uniform vec3 pebble : source_color = vec3(0.788, 0.745, 0.612);

varying vec3 at;
varying vec3 eye;

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, p - i);
	return mix(mix(grain(i), grain(i + vec2(1.0, 0.0)), f.x), mix(grain(i + vec2(0.0, 1.0)), grain(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float far = length(at.xz);
	float a = atan(at.z, at.x);
	float edge = wide * (0.94 + 0.10 * soft(vec2(a * 3.0 + 20.0, 1.5)) + 0.05 * soft(vec2(a * 9.0 + 60.0, 4.5)));
	vec3 color;
	float cover = 1.0;
	if (far < edge) {
		vec3 way = normalize(at - eye);
		vec3 size = vec3(edge, deep, edge);
		vec3 p = at / size;
		vec3 v = way / size;
		p.y = 0.0;
		float vv = dot(v, v);
		float pv = dot(p, v);
		float t = (-pv + sqrt(max(pv * pv - vv * (dot(p, p) - 1.0), 0.0))) / vv;
		vec3 q = p + v * t;  // where one sees the soil: on a ball of 1
		vec3 facing = -normalize(q / size);
		float down = clamp(-q.y, 0.0, 1.0);
		float lit = dot(facing, normalize(toward_sun)) + 0.25 * soft(q.xz * 9.0 + 7.0) - 0.75 * down;
		color = mix(soil_deep, soil, smoothstep(-0.10, 0.10, lit));
		color = mix(color, soil_deep * 0.72, smoothstep(0.45, 0.95, down) * 0.75);
		float ring = q.y + 0.10 * soft(vec2(atan(q.z, q.x) * 4.0 + 30.0, 2.0));
		color *= mix(1.0, 0.80, smoothstep(0.025, 0.0, abs(ring + 0.36)));
		vec2 cell = vec2(atan(q.z, q.x) * 5.0 + 40.0, q.y * 6.0 + 20.0);
		float stone = grain(cell);
		vec2 in_cell = fract(cell) - 0.5;
		if (stone > 0.93 && length(in_cell * vec2(1.0, 1.3)) < 0.26) {
			color = pebble * (lit > 0.0 ? 1.0 : 0.62);
		}
		// The dark line of the picture book round the edge.
		color = mix(color, vec3(0.16, 0.095, 0.075), smoothstep(edge - 0.012, edge - 0.004, far));
	} else {
		float out_there = (far - edge) / (wide * 0.42 + 0.02);
		float crumbs = soft(at.xz * 26.0 + 9.0) * 0.6 + soft(at.xz * 61.0) * 0.4;
		cover = step(out_there * 0.85 + 0.16, crumbs);
		color = mix(soil, loose, step(0.5, soft(at.xz * 40.0 + 3.0)));
	}
	if (cover < 0.5) {
		discard;
	}
	ALBEDO = color_out(color_in(color) * light);
}
