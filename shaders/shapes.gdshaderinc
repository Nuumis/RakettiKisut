// Where the water, the river and the train track are on the planet.
// planet.gd fills these in, and uses the very same sums to shape the ground,
// so the picture and the ground always agree.
//
// A place is a direction: an arrow of length 1 from the planet's centre.

uniform float planet_radius = 40.0;

// Round pools (the fishing pond is the first): where, how wide, how deep.
uniform int pool_count = 0;
uniform vec3 pool_dir[12];
uniform float pool_radius[12];
uniform float pool_bank[12];
uniform float pool_depth[12];

// Dry land in the middle of a lake: where (xyz), and how far its shore is from its middle (w).
uniform int islet_count = 0;
uniform vec4 islets[4];

// A planet that is all sea but for one round island (radius 0 means no sea).
uniform vec3 island_dir = vec3(0.0, 1.0, 0.0);
uniform float island_radius = 0.0;
uniform float sea_slope = 5.0;
uniform float sea_depth = 2.6;

// The river: straight pieces from a to b; n is the arrow at right angles to both.
uniform int river_count = 0;
uniform vec3 river_a[28];
uniform vec3 river_b[28];
uniform vec3 river_n[28];
uniform float river_half_width = 2.8;
uniform float river_bank = 2.0;
uniform float river_depth = 1.1;

// The train track is the circle of all places at right angles to this arrow.
// A zero arrow means there is no track.
uniform vec3 track_axis = vec3(0.0);

// How far the water level lies below the smooth ball.
uniform float water_drop = 0.35;

// Distance in metres from place d to the piece a-b. Chords stand in for
// distances along the ground, which is close enough at these sizes.
float piece_distance(vec3 d, vec3 a, vec3 b, vec3 n) {
	vec3 q = normalize(d - n * dot(d, n));
	if (dot(cross(a, q), n) >= 0.0 && dot(cross(q, b), n) >= 0.0) {
		return abs(dot(d, n)) * planet_radius;
	}
	return min(length(d - a), length(d - b)) * planet_radius;
}

float river_distance(vec3 d) {
	float best = 1000.0;
	for (int i = 0; i < river_count; i++) {
		best = min(best, piece_distance(d, river_a[i], river_b[i], river_n[i]));
	}
	return best;
}

// Distance in metres to the nearest pool's bank top or to the sea (negative
// inside the pool and out at sea).
float pool_distance(vec3 d) {
	float best = 1000.0;
	if (island_radius > 0.0) {
		best = island_radius - length(d - island_dir) * planet_radius;
	}
	for (int i = 0; i < pool_count; i++) {
		best = min(best, length(d - pool_dir[i]) * planet_radius - pool_radius[i]);
	}
	return best;
}

// How far the ground has been scooped out at d, in metres.
float scoop(vec3 d) {
	float deepest = 0.0;
	if (island_radius > 0.0) {
		deepest = sea_depth * smoothstep(island_radius, island_radius + sea_slope, length(d - island_dir) * planet_radius);
	}
	for (int i = 0; i < pool_count; i++) {
		float from_middle = length(d - pool_dir[i]) * planet_radius;
		float s = 1.0 - smoothstep(pool_radius[i] - pool_bank[i], pool_radius[i], from_middle);
		deepest = max(deepest, pool_depth[i] * s);
	}
	if (river_count > 0) {
		float s = 1.0 - smoothstep(river_half_width - river_bank, river_half_width, river_distance(d));
		deepest = max(deepest, river_depth * s);
	}
	for (int i = 0; i < islet_count; i++) {
		deepest *= smoothstep(islets[i].w, islets[i].w + 2.2, length(d - islets[i].xyz) * planet_radius);
	}
	return deepest;
}

// Depth of the water at d in metres; zero or less means dry land.
float water_depth(vec3 d) {
	return scoop(d) - water_drop;
}

// Distance in metres from d to the middle of the train track.
float track_distance(vec3 d) {
	return abs(dot(d, track_axis)) * planet_radius;
}
