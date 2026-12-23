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
uniform vec3 plaza_dir[8];
uniform float plaza_radius[8];

uniform int path_count = 0;
uniform vec4 path_a[232];  // (w: from the middle of the path to its edge)
uniform vec3 path_b[232];
uniform float path_half_width = 0.8;

// Ground of another colour, such as the floor of a forest: where (xyz) and how far (w), its two
// colours, those of the patches on it, how much is patches (x) and how ragged its edge is (y).
uniform int zone_count = 0;
uniform vec4 zone_at[14];
uniform vec2 zone_how[14];
uniform vec4 zone_lit[14] : source_color;
uniform vec4 zone_shade[14] : source_color;
uniform vec4 zone_patch_lit[14] : source_color;
uniform vec4 zone_patch_shade[14] : source_color;

// The floors of the open country (planet.gd `covers`): woods, fields, heaths. There are many of them but only eight
// kinds; how far inside each kind a corner of the ground is, is worked out in vertex().
uniform int cover_count = 0;
uniform vec4 cover_at[80];   // (w: its radius)
uniform int cover_which[80];
uniform vec2 cover_how[8];
uniform vec4 cover_lit[8] : source_color;
uniform vec4 cover_shade[8] : source_color;
uniform vec4 cover_patch_lit[8] : source_color;
uniform vec4 cover_patch_shade[8] : source_color;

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

// kyla: the paving of the village square: rings of cobbles round its middle (xyz; w: how far they reach, 0: none),
// and worn slabs from it to the doors: which way from the middle (x east, y south), and from and to how many metres.
uniform vec4 paving = vec4(0.0);
uniform vec3 paving_south = vec3(0.0, 0.0, 1.0);
uniform vec4 paving_way[8];
// Smaller rounds of the same cobbles: their middles (metres east and south) and how far they reach.
uniform vec3 paving_yard[4];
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
		vec3 a = on_cube(path_a[i].xyz);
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

// How far the edge of the nearest path is and that of the nearest sandy bank, in metres (below
// zero on them). There can be many, so they are worked out at the corners of the ground's
// triangles, which are less than a metre apart, and not for every dot on the screen.
varying float v_path;
varying float v_bank;
varying vec4 v_cover_a;
varying vec4 v_cover_b;

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// How far inside a stone of the size `size` with round corners the point `at` is, in metres from its middle.
float in_stone(vec2 at, vec2 size, float round_by) {
	vec2 off = abs(at) - size * 0.5 + round_by;
	return round_by - length(max(off, 0.0)) - min(max(off.x, off.y), 0.0);
}

// The colours of the stones: four of sand and honey, and two of brick (`which` from 2 on).
vec3 stone_color(float which) {
	if (which >= 2.0) {
		return which > 2.5 ? vec3(0.87, 0.56, 0.42) : vec3(0.80, 0.48, 0.38);
	}
	vec3 pale = which < 0.25 ? vec3(0.93, 0.86, 0.68) : vec3(0.86, 0.80, 0.64);
	vec3 warm = which < 0.75 ? vec3(0.90, 0.78, 0.58) : vec3(0.94, 0.81, 0.66);
	return which < 0.5 ? pale : warm;
}

// What the paving is at the point q (metres east and south of the middle of the square): how far inside
// a stone (x; less than 0: between them), which colour it has (y: 0 to 1, 2 and more: brick) and whether
// there is any paving at all (z).
vec3 paved(vec2 q, float rough) {
	vec3 best = vec3(-1.0, 0.0, 0.0);
	for (int i = -1; i < 4; i++) {
		vec2 off = i < 0 ? q : q - paving_yard[i].xy;
		float reach = i < 0 ? paving.w : paving_yard[i].z;
		float r = length(off) + rough * 0.16;
		if (best.z > 0.0 || reach <= 0.0 || r > reach + 1.2) {
			continue;
		}
		float wide = i < 0 ? 0.40 : 0.36;
		float ring = floor(r / wide);
		float mid = (ring + 0.5) * wide;
		float count = max(floor(TAU * mid / (wide * 1.3)), 3.0);
		float turn = (atan(off.y, off.x) / TAU + 0.5) * count + hash2(vec2(ring, 3.7)) + rough * 0.3;
		float which = floor(mod(turn, count));
		float luck = hash2(vec2(ring, which + float(i + 1) * 37.0));
		if (r + (luck - 0.5) * 1.9 < reach) {
			vec2 at = vec2((fract(turn) - 0.5) * TAU * mid / count, r - mid);
			bool band = i < 0 && (ring == 11.0 || ring == 17.0) || i >= 0 && ring == 4.0;
			best = vec3(in_stone(at, vec2(TAU * mid / count - 0.05, wide - 0.05) * (0.97 + 0.05 * hash2(vec2(which, ring))), 0.11), band ? 2.0 + luck : luck, 1.0);
		}
	}
	for (int i = 0; i < 8; i++) {
		vec4 way = paving_way[i];
		float along = dot(q, way.xy);
		float side = q.x * way.y - q.y * way.x + rough * 0.1;
		if (best.z == 0.0 && way.w > 0.0 && along > way.z && along < way.w && abs(side) < 0.85) {
			float row = floor(along / 0.66);
			float luck = hash2(vec2(row, float(i) + 8.0));
			float cut = (luck - 0.5) * 0.7;
			float to_side = 0.62 + 0.2 * fract(luck * 7.0);
			vec2 ends = side < cut ? vec2(-to_side, cut) : vec2(cut, to_side);
			vec2 at = vec2(side - (ends.x + ends.y) * 0.5, (fract(along / 0.66) - 0.5) * 0.66);
			best = vec3(in_stone(at, vec2(ends.y - ends.x - 0.08, 0.57), 0.15), fract(luck * 13.0 + (side < cut ? 0.4 : 0.0)), 1.0);
		}
	}
	return best;
}

void vertex() {
	v_pos = VERTEX;
	v_path = 1000.0;
	v_bank = 1000.0;
	v_cover_a = vec4(-100.0);
	v_cover_b = vec4(-100.0);
	if (!IN_SHADOW_PASS && blocks == 0.0) {
		vec3 d = normalize(VERTEX);
		for (int i = 0; i < path_count; i++) {
			vec3 a = path_a[i].xyz;
			v_path = min(v_path, piece_distance(d, a, path_b[i], normalize(cross(a, path_b[i]))) - path_a[i].w);
		}
		for (int i = 0; i < plaza_count; i++) {
			v_path = min(v_path, length(d - plaza_dir[i]) * planet_radius - plaza_radius[i]);
		}
		v_bank = min(pool_distance(d) - 1.0, river_distance(d) - river_half_width - 0.7);
		for (int i = 0; i < islet_count; i++) {
			v_bank = max(v_bank, islets[i].w - 0.6 - length(d - islets[i].xyz) * planet_radius);
		}
		for (int i = 0; i < cover_count; i++) {
			vec4 inside = vec4(cover_at[i].w - length(d - cover_at[i].xyz) * planet_radius);
			int which = cover_which[i];
			v_cover_a = max(v_cover_a, mix(vec4(-100.0), inside, vec4(equal(ivec4(which), ivec4(0, 1, 2, 3)))));
			v_cover_b = max(v_cover_b, mix(vec4(-100.0), inside, vec4(equal(ivec4(which), ivec4(4, 5, 6, 7)))));
		}
	}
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

	if (zone_count + cover_count > 0) {
		float drift = (vnoise(p * 0.19 + 3.1) - 0.5) * 2.0;
		float speck = vnoise(p * 0.31 + 11.7);
		if (cover_count > 0) {
			float inside[8] = {v_cover_a.x, v_cover_a.y, v_cover_a.z, v_cover_a.w, v_cover_b.x, v_cover_b.y, v_cover_b.z, v_cover_b.w};
			for (int i = 0; i < 8; i++) {
				if (inside[i] > drift * cover_how[i].y + wobble) {
					bool patch_here = speck < cover_how[i].x * 0.6 + 0.2 * step(0.01, cover_how[i].x);
					lit = patch_here ? cover_patch_lit[i].rgb : cover_lit[i].rgb;
					shade = patch_here ? cover_patch_shade[i].rgb : cover_shade[i].rgb;
				}
			}
		}
		for (int i = 0; i < zone_count; i++) {
			if (length(d - zone_at[i].xyz) * planet_radius + drift * zone_how[i].y + wobble < zone_at[i].w) {
				bool patch_here = speck < zone_how[i].x * 0.6 + 0.2 * step(0.01, zone_how[i].x);
				lit = patch_here ? zone_patch_lit[i].rgb : zone_lit[i].rgb;
				shade = patch_here ? zone_patch_shade[i].rgb : zone_shade[i].rgb;
			}
		}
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
	float path_dist = blocks > 0.0 ? cube_paths(on_cube(p)) - path_half_width : v_path;
	if (path_dist + wobble * 0.5 < 0.0) {
		lit = path_lit.rgb;
		shade = path_shade.rgb;
	}

	if (paving.w > 0.0 && dot(d, paving.xyz) > cos(16.0 / planet_radius)) {
		vec2 q = vec2(dot(d, cross(paving.xyz, paving_south)), dot(d, paving_south)) * planet_radius;
		float dot_wide = max(length(dFdx(q)), length(dFdy(q)));
		float rough = vnoise(v_pos * 1.6 + 5.0) - 0.5 + (vnoise(v_pos * 5.0) - 0.5) * 0.35;
		vec3 stone = paved(q, rough);
		if (stone.z > 0.0) {
			vec3 own = stone_color(stone.y);
			#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
			own = pow(own, vec3(2.2));
			#endif
			vec3 dark = own * vec3(0.74, 0.68, 0.66);
			// Moss in the cracks, more of it where nobody walks.
			float moss = step(vnoise(v_pos * 1.1 + 21.0) + 0.12, smoothstep(3.0, paving.w + 1.0, length(q)) * 0.9);
			vec3 crack_lit = mix(path_shade.rgb * 0.8, grass_shade.rgb, moss);
			vec3 crack_shade = crack_lit * 0.72;
			// Far away the cracks are thinner than a dot: they fade away before they flicker.
			float inside = smoothstep(-dot_wide * 0.7, dot_wide * 0.7, stone.x);
			float seen = 1.0 - smoothstep(0.07, 0.24, dot_wide);
			inside = mix(0.84, inside, seen);
			// A paler rim where the light catches the worn edge.
			own *= 1.0 + 0.05 * step(stone.x, 0.05) * seen;
			lit = mix(crack_lit, own, inside);
			shade = mix(crack_shade, dark, inside);
		}
	}

	// Sand on the banks of the pools and the river, and under the water.
	if (v_bank + wobble < 0.0) {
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
