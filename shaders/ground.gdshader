// The planet's ground: grass with clover patches, sandy paths and plazas,
// sandy banks along the water, and a gravel bed under the train track.
// Everything is worked out per pixel from where the pixel sits on the sphere,
// so no textures.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"
#include "res://shaders/shapes.gdshaderinc"

uniform vec4 grass_lit : source_color = vec4(0.53, 0.76, 0.56, 1.0);
uniform vec4 grass_shade : source_color = vec4(0.33, 0.6, 0.44, 1.0);
uniform vec4 clover_lit : source_color = vec4(0.6, 0.82, 0.6, 1.0);
uniform vec4 clover_shade : source_color = vec4(0.38, 0.64, 0.47, 1.0);
uniform vec4 path_lit : source_color = vec4(0.94, 0.89, 0.68, 1.0);
uniform vec4 path_shade : source_color = vec4(0.8, 0.72, 0.53, 1.0);
uniform vec4 sand_lit : source_color = vec4(0.94, 0.89, 0.68, 1.0);
uniform vec4 sand_shade : source_color = vec4(0.8, 0.72, 0.53, 1.0);
uniform vec4 gravel_lit : source_color = vec4(0.82, 0.8, 0.65, 1.0);
uniform vec4 gravel_shade : source_color = vec4(0.64, 0.61, 0.49, 1.0);

// Round paved plazas, one per town.
uniform int plaza_count = 0;
uniform vec3 plaza_dir[4];
uniform float plaza_radius[4];

uniform int path_count = 0;
uniform vec3 path_a[16];
uniform vec3 path_b[16];
uniform vec3 path_n[16];
uniform float path_half_width = 0.8;

// On the cube planet everything is painted in squares this wide, in metres (0 on the others).
uniform float blocks = 0.0;
// Its six sides each have their own colours: up, south, down, north, east, west.
uniform vec3 side_lit[6];
uniform vec3 side_shade[6];
uniform vec3 side_patch_lit[6];
uniform vec3 side_patch_shade[6];
// While she builds, the lines between the places for pieces show round her.
uniform float grid = 0.0;
uniform float grid_size = 2.5;
uniform vec3 grid_at = vec3(0.0);

// Craters: the middle of each, and as w how far from it the rim is. They have
// a dark floor and a pale rim.
uniform int crater_count = 0;
uniform vec4 craters[8];
uniform vec4 crater_floor_lit : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 crater_floor_shade : source_color = vec4(0.4, 0.4, 0.4, 1.0);
uniform vec4 crater_rim_lit : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec4 crater_rim_shade : source_color = vec4(0.6, 0.6, 0.6, 1.0);

varying vec3 v_pos;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

// The point on the flat side of the cube in direction d.
vec3 on_cube(vec3 d) {
	vec3 a = abs(d);
	return d * planet_radius / max(a.x, max(a.y, a.z));
}

// Distance in metres from p to the nearest path or square plaza on the cube.
float cube_paths(vec3 p) {
	float best = 1000.0;
	for (int i = 0; i < path_count; i++) {
		vec3 a = on_cube(path_a[i]);
		vec3 along = on_cube(path_b[i]) - a;
		float t = clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0);
		vec3 off = abs(p - a - along * t);
		best = min(best, max(off.x, max(off.y, off.z)));
	}
	for (int i = 0; i < plaza_count; i++) {
		vec3 off = abs(p - on_cube(plaza_dir[i]));
		best = min(best, max(off.x, max(off.y, off.z)) - plaza_radius[i] + path_half_width);
	}
	return best;
}

void vertex() {
	v_pos = VERTEX;
}

void fragment() {
	vec3 d = normalize(v_pos);
	// Up to about half a metre of wobble so edges look hand-drawn, not ruled.
	float wobble = (vnoise(v_pos * 0.9) - 0.5) * 0.9;
	vec3 p = v_pos;
	if (blocks > 0.0) {
		p = (floor((v_pos + 0.017) / blocks) + 0.5) * blocks;
		wobble = 0.0;
	}

	vec3 lit = grass_lit.rgb;
	vec3 shade = grass_shade.rgb;
	if (blocks > 0.0) {
		vec3 a = abs(v_pos);
		int side = a.y >= a.x && a.y >= a.z ? (v_pos.y > 0.0 ? 0 : 2) : a.z >= a.x ? (v_pos.z > 0.0 ? 1 : 3) : (v_pos.x > 0.0 ? 4 : 5);
		bool patch_here = vnoise(p * 0.22 + 7.3) + (hash(p * 1.37) - 0.5) * 0.3 > 0.58;
		lit = patch_here ? side_patch_lit[side] : side_lit[side];
		shade = patch_here ? side_patch_shade[side] : side_shade[side];
	} else if (vnoise(p * 0.22 + 7.3) > 0.56) {
		lit = clover_lit.rgb;
		shade = clover_shade.rgb;
	}

	for (int i = 0; i < crater_count; i++) {
		float from_middle = length(d - craters[i].xyz) * planet_radius + wobble * 0.7;
		if (from_middle < craters[i].w * 0.66) {
			lit = crater_floor_lit.rgb;
			shade = crater_floor_shade.rgb;
		} else if (abs(from_middle - craters[i].w) < 0.75) {
			lit = crater_rim_lit.rgb;
			shade = crater_rim_shade.rgb;
		}
	}

	// The gravel bed of the train track.
	if (dot(track_axis, track_axis) > 0.5 && track_distance(d) + wobble * 0.25 < 1.25) {
		lit = gravel_lit.rgb;
		shade = gravel_shade.rgb;
	}

	// Paths and plazas.
	float path_dist = 1000.0;
	for (int i = 0; i < path_count; i++) {
		path_dist = min(path_dist, piece_distance(d, path_a[i], path_b[i], path_n[i]));
	}
	for (int i = 0; i < plaza_count; i++) {
		float plaza_dist = length(d - plaza_dir[i]) * planet_radius - plaza_radius[i] + path_half_width;
		path_dist = min(path_dist, plaza_dist);
	}
	if (blocks > 0.0) {
		path_dist = cube_paths(on_cube(p));
	}
	if (path_dist + wobble * 0.5 < path_half_width) {
		lit = path_lit.rgb;
		shade = path_shade.rgb;
	}

	// Sand on the banks of the pools and the river, and under the water.
	if (pool_distance(d) + wobble < 1.0 || river_distance(d) + wobble < river_half_width + 0.7) {
		lit = sand_lit.rgb;
		shade = sand_shade.rgb;
	}

	if (grid > 0.0) {
		vec3 line = abs(fract(v_pos / grid_size + 0.5) - 0.5) * grid_size;
		vec3 side = abs(v_pos) / planet_radius;
		line += step(vec3(0.97), side) * 10.0;  // not across the side itself
		float near = grid * (1.0 - smoothstep(5.0, 9.0, length(v_pos - grid_at)));
		if (min(line.x, min(line.y, line.z)) < 0.05 && max(side.x, max(side.y, side.z)) > 0.99) {
			lit = mix(lit, vec3(1.0), 0.6 * near);
			shade = mix(shade, vec3(1.0), 0.45 * near);
		}
	}

	v_wobble = paint_over(v_pos, length(VERTEX), 0.8, lit, shade) * 0.45;
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 0.0);
}
