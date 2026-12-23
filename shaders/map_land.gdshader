// The ground of a drawn map (planet_map.gd): watercolour on paper with ink lines. It knows
// where the waters, roads and rails are from the very same numbers as the ground itself
// (shapes.gdshaderinc), so the map is always right. It is drawn once into a picture.
//
// Lengths called "dots" are dots of a screen that is 720 high; `fine` real dots make one.
shader_type canvas_item;

#include "res://shaders/shapes.gdshaderinc"

uniform vec2 dots = vec2(1000.0, 600.0);  // how big the picture is
uniform float fine = 1.0;
uniform float number = 0.0;               // another number, other blots

// The middle of the map: where on the planet and where on the picture (in dots), and how many
// dots one metre is there. Distances and directions from the middle are true.
uniform vec3 centre = vec3(0.0, 1.0, 0.0);
uniform vec3 east = vec3(1.0, 0.0, 0.0);
uniform vec3 south = vec3(0.0, 0.0, 1.0);
uniform vec2 middle = vec2(500.0, 300.0);
uniform float metre = 4.0;
// If more than 0 the planet is a disc this many metres wide from its middle, with sky round it.
uniform float rim = 0.0;
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
// 1 draws the roads and the rails, 0 leaves them out.
uniform float ways = 1.0;

uniform int plaza_count = 0;
uniform vec3 plaza_dir[8];
uniform float plaza_radius[8];
uniform int path_count = 0;
uniform vec4 path_a[232];  // (planet_map.gd puts MAX_PATHS of planet.gd here, whatever stands here)
uniform vec3 path_b[232];
uniform int zone_count = 0;
uniform vec4 zone_at[14];
uniform vec2 zone_how[14];
uniform vec3 high_axis = vec3(0.0);
uniform vec3 track_start = vec3(0.0, 0.0, 1.0);
uniform vec3 high_start = vec3(0.0, 0.0, 1.0);
// How far from the middle of each water its shore is, in metres.
uniform float pool_shore[12];
uniform float river_shore = 2.0;
uniform float islet_shore[4];

uniform vec3 paper = vec3(0.973, 0.945, 0.796);
uniform vec3 ink = vec3(0.263, 0.161, 0.122);
uniform vec3 paint_land = vec3(0.72, 0.86, 0.6);
uniform vec3 paint_land_2 = vec3(0.8, 0.88, 0.58);
uniform vec3 paint_water = vec3(0.5, 0.76, 0.8);
uniform vec3 paint_road = vec3(0.97, 0.88, 0.66);
uniform vec3 paint_sky = vec3(0.72, 0.8, 0.9);
uniform vec3 paint_dusk = vec3(0.72, 0.66, 0.84);
uniform vec3 paint_rail = vec3(0.86, 0.72, 0.58);
uniform vec3 zone_paint[14];
uniform sampler2D grain : repeat_enable, filter_linear;

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloudy(vec2 p) {
	return soft(p) * 0.5 + soft(p * 2.03 + 17.1) * 0.27 + soft(p * 4.1 + 5.3) * 0.15 + soft(p * 8.3 + 41.7) * 0.08;
}

// A line of ink: how black it is `off` dots from its middle. It is thicker here and thinner
// there, and `gaps` (0 to 1) of it is missing.
float ink_line(float off, float wide, float gaps, vec2 at) {
	float w = wide * (0.62 + 0.76 * soft(at * 0.055 + 3.0));
	float there = smoothstep(gaps - 0.06, gaps + 0.1, soft(at * 0.045 + 77.0) + 0.02);
	return (1.0 - smoothstep(w * 0.5 - 0.35, w * 0.5 + 0.75, abs(off))) * mix(1.0, there, step(0.001, gaps));
}

vec3 wash(vec3 under, vec3 paint, float much) {
	return under * pow(paint, vec3(max(much, 0.0)));
}

void fragment() {
	vec2 at = UV * dots;
	float grainy = texture(grain, at / 430.0).r;       // 0.87 to 1
	float valley = clamp((0.975 - grainy) * 14.0, -1.0, 1.0);  // where paint settles in the paper
	// The hand is not quite steady.
	vec2 shake = (vec2(soft(at * 0.041 + number), soft(at * 0.041 + 37.0 + number)) - 0.5) * 5.0
			+ (vec2(soft(at * 0.15 + 9.0), soft(at * 0.15 + 51.0)) - 0.5) * 1.7;
	vec2 p = (at + shake - middle) / metre;
	float far = length(p);
	vec2 way = far > 0.0001 ? p / far : vec2(0.0);
	float a = far / planet_radius;
	vec3 d = normalize(centre * cos(a) + (east * way.x + south * way.y) * sin(a));

	// ------------ how far things are, in dots
	float water = 1000.0;
	for (int i = 0; i < pool_count; i++) {
		water = min(water, length(d - pool_dir[i]) * planet_radius - pool_shore[i]);
	}
	if (river_count > 0) {
		water = min(water, river_distance(d) - river_shore);
	}
	for (int i = 0; i < islet_count; i++) {
		water = max(water, islet_shore[i] - length(d - islets[i].xyz) * planet_radius);
	}
	water *= metre;  // less than 0 is in the water
	float road = 1000.0;
	if (ways > 0.0) {
		for (int i = 0; i < path_count; i++) {
			vec3 from = path_a[i].xyz;
			road = min(road, piece_distance(d, from, path_b[i], normalize(cross(from, path_b[i]))) - path_a[i].w);
		}
		for (int i = 0; i < plaza_count; i++) {
			road = min(road, length(d - plaza_dir[i]) * planet_radius - plaza_radius[i]);
		}
	}
	road *= metre;
	float disc = rim > 0.0 ? (rim - far) * metre : 1000.0;  // more than 0 is on the planet

	// ------------ the paper
	vec3 col = paper * mix(1.0, grainy, 0.75);
	float blot = cloudy(at * 0.011 + number * 3.1);
	float fine_blot = cloudy(at * 0.05 + 8.0);
	float settle = valley * 0.16;

	// ------------ the land
	float bare = (soft(at * 0.035 + 21.0) - 0.42) * 5.5;  // here and there the paint does not reach the line
	float dry = smoothstep(bare - 0.5, bare + 0.9, water) * smoothstep(-0.6, 0.6, disc - max(bare * 0.6, 0.0));
	vec3 land = mix(paint_land, paint_land_2, smoothstep(0.42, 0.62, cloudy(at * 0.017 + 60.0)));
	float much = 0.7 + (blot - 0.5) * 1.05 + (fine_blot - 0.5) * 0.35;
	float pooled = 0.0;
	for (int i = 0; i < zone_count; i++) {
		float reach = zone_at[i].w + (cloudy(p * 0.16 + float(i) * 13.0) - 0.5) * (2.5 + zone_how[i].y * 1.6);
		float inside = (reach - length(d - zone_at[i].xyz) * planet_radius) * metre;
		float m = smoothstep(-1.2, 1.6, inside);
		land = mix(land, zone_paint[i], m);
		much = mix(much, 0.86 + (blot - 0.5) * 1.3 + (fine_blot - 0.5) * 0.4, m);
		pooled = mix(pooled, 0.0, m);
		pooled += m * 0.42 * exp(-max(inside, 0.0) / 3.2);
	}
	pooled += 0.34 * exp(-max(water - bare, 0.0) / 3.0) + (rim > 0.0 ? 0.5 * exp(-max(disc, 0.0) / 4.0) : 0.0);
	// Where a wet wash ran back into a dry one, it left a rim.
	float run = cloudy(at * 0.0085 + 140.0 + number);
	pooled += 0.16 * exp(-abs(run - 0.5) * 95.0) + 0.1 * exp(-abs(run - 0.6) * 120.0);
	vec3 on_land = wash(col, land, much + pooled + settle);

	// Roads: bare sandy paper between two thin lines.
	if (ways > 0.0) {
		float on_road = smoothstep(0.7, -0.7, road);
		vec3 sand = wash(col, paint_road, 0.55 + (fine_blot - 0.5) * 0.8 + 0.5 * exp(-max(-road, 0.0) / 1.8) + settle * 0.5);
		on_land = mix(on_land, sand, on_road);
		on_land = mix(on_land, ink, ink_line(road, 0.95, 0.34, at) * 0.62);
	}
	vec3 out_col = mix(col, on_land, dry);

	// ------------ the water
	float wet = smoothstep(0.5, -0.8, water + max(bare * 0.35, 0.0)) * smoothstep(-0.5, 0.5, disc);
	float deep = 0.62 + (blot - 0.5) * 0.9 + (fine_blot - 0.5) * 0.35 + 0.75 * exp(-max(-water, 0.0) / 5.0);
	vec3 sea = wash(col, paint_water, deep + settle);
	// A few strokes of bare paper: the light on the water.
	float glint = soft(vec2(at.x * 0.028, at.y * 0.24) + 12.0) * smoothstep(-9.0, -16.0, water);
	sea = mix(sea, col, smoothstep(0.74, 0.8, glint) * 0.75);
	// Ripples that follow the shore.
	vec3 blue = mix(ink, vec3(0.2, 0.46, 0.54), 0.8);
	sea = mix(sea, blue, ink_line(water + 4.6, 0.8, 0.36, at) * 0.6);
	sea = mix(sea, blue, ink_line(water + 9.6, 0.7, 0.5, at + 30.0) * 0.42);
	sea = mix(sea, blue, ink_line(water + 15.5, 0.6, 0.6, at + 60.0) * 0.28);
	out_col = mix(out_col, sea, wet);
	out_col = mix(out_col, ink, ink_line(water, 1.65, 0.0, at) * 0.92 * smoothstep(-1.0, 0.5, disc));

	// ------------ the rails
	if (ways > 0.0) {
		float size = clamp(metre / 9.0, 0.75, 1.5);
		if (dot(track_axis, track_axis) > 0.5) {
			float off = track_distance(d) * metre;
			float along = atan(dot(d, cross(track_axis, track_start)), dot(d, track_start)) * planet_radius * metre;
			float ties = smoothstep(0.55, 0.05, abs(mod(along + soft(at * 0.1) * 1.5, 6.5 * size) - 1.5 * size) - 0.75 * size) * smoothstep(0.8, 0.0, off - 4.1 * size);
			float bed = smoothstep(1.0, -1.0, off - 5.2 * size);
			vec3 gravel = wash(col, paint_rail, 0.55 + (fine_blot - 0.5));
			float shown = step(0.0, disc);
			out_col = mix(out_col, gravel, bed * 0.85 * shown);
			out_col = mix(out_col, ink, ties * 0.72 * shown);
			out_col = mix(out_col, ink, max(ink_line(off - 2.1 * size, 0.95, 0.0, at), 0.0) * 0.9 * shown);
		}
		if (dot(high_axis, high_axis) > 0.5) {
			// The high line: a white bridge with a shadow under it.
			float side = dot(d, high_axis) * planet_radius * metre;
			float along = atan(dot(d, cross(high_axis, high_start)), dot(d, high_start)) * planet_radius * metre;
			vec2 low = vec2(2.6, 5.4) * size;
			float shown = step(0.0, disc);
			vec2 across = vec2(dFdx(side), dFdy(side));
			float under = side - dot(across, low);
			out_col = mix(out_col, out_col * vec3(0.72, 0.74, 0.8), smoothstep(1.0, -1.0, abs(under) - 3.6 * size) * 0.75 * shown);
			vec3 stone = wash(col, paint_rail, 0.2 + (fine_blot - 0.5) * 0.5);
			out_col = mix(out_col, stone, smoothstep(0.8, -0.8, abs(side) - 3.6 * size) * shown);
			float ties = smoothstep(0.5, 0.0, abs(mod(along, 9.0 * size) - 2.0) - 0.4) * smoothstep(0.5, -0.5, abs(side) - 3.4 * size);
			out_col = mix(out_col, ink, ties * 0.5 * shown);
			out_col = mix(out_col, ink, ink_line(abs(side) - 3.6 * size, 1.25, 0.0, at) * 0.92 * shown);
		}
	}

	// ------------ the planet is a ball, and beyond it is the sky
	if (rim > 0.0) {
		float r = far / rim;
		float shade = smoothstep(0.45, 1.05, r) * (0.55 + 0.45 * dot(way, vec2(0.62, 0.78)));
		out_col *= mix(vec3(1.0), vec3(0.83, 0.85, 0.93), shade * smoothstep(-0.5, 0.5, disc));
		float day = dot(d, sun);
		float dusk = smoothstep(0.34, 0.0, day + (cloudy(at * 0.02) - 0.5) * 0.16) * smoothstep(-0.5, 0.5, disc);
		out_col = wash(out_col, paint_dusk, dusk * 0.95);
		float away = -disc;
		float airy = smoothstep(-0.5, 1.5, away - max((soft(at * 0.03 + 90.0) - 0.4) * 6.0, 0.0));
		float thin = exp(-max(away, 0.0) / 120.0) * (1.0 + (blot - 0.5) * 1.9) + 0.4 * exp(-max(away, 0.0) / 6.0);
		// The wash of the sky ends in an uneven edge before the paper does.
		vec2 border = min(at, dots - at);
		float edge = min(border.x, border.y) - 16.0 - cloudy(at * 0.02 + 70.0) * 34.0;
		thin = max(thin, 0.34 + (blot - 0.5) * 0.8) * smoothstep(-1.0, 1.0, edge) + 0.22 * exp(-max(edge, 0.0) / 3.0) * smoothstep(-1.0, 0.6, edge);
		vec3 air = mix(paint_sky, paint_dusk, smoothstep(0.42, 0.66, cloudy(at * 0.0065 + 31.0)) * 0.75);
		out_col = mix(out_col, wash(col, air, thin + settle * 0.7), airy * step(0.0, away));
		out_col = mix(out_col, ink, ink_line(disc, 2.3, 0.0, at) * 0.95);
	}
	COLOR = vec4(out_col, 1.0);
}
