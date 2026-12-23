// The two-tone material of everything that grows, and of stones (scripts/nature.gd, garden.gd).
// There is one for all of them: each point carries its own colours.
//
// COLOR: the lit colour, and how many metres the wind moves this point (a).
// UV2: the shade colour as one number (red + 256 green + 65536 blue), and what kind of surface it is.
// (Not in CUSTOM0: the browser's renderer reads bytes there wrongly.)
// UV: on a trunk or a branch, how far along it (metres) and round it (turns): its cracks follow it. -1000: not known.
// On a leaf, where on it: along (0 to 1, less 3) and aside (-1 to 1), and on a bough with needles both in metres
// (along less 12): veins and needles are painted there when one stands near. On a clump of leaves: how long they
// are (metres, less 32) and how wide: then the leaves themselves are painted there.
// NORMAL: leaves face the way their whole clump does, so that light and shade stay large and calm.
// INSTANCE_CUSTOM: a little lighter or darker (x), warmer or cooler (y); so many metres from the
// camera it has sunk into the ground (z), for small plants, instead of vanishing (0: it never does; less than 0: a tree
// with a trunk this thick, which the camera goes through); how tall it is (w).
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

#include "res://shaders/cel.gdshaderinc"

// Where she walks (w is 1; 0: nobody is there), and where she was a moment ago: leaves and grass bend aside.
uniform vec4 walker = vec4(0.0);
uniform vec4 trail = vec4(0.0);
// (puisto) A picnic blanket lies here (w: how far round it, 0: none): small plants lie down under it.
uniform vec4 laid = vec4(0.0);
uniform float breeze = 1.0;
// For trees that are not one of many: how thick a trunk the camera goes through (0: it goes round).
uniform float single = 0.0;
// 1: leaves, veins and needles are painted on what is near. Less: only on what is nearer still. 0: never.
uniform float close_look = 1.0;
uniform vec4 moss_lit : source_color = vec4(0.47, 0.66, 0.36, 1.0);
uniform vec4 moss_shade : source_color = vec4(0.29, 0.47, 0.32, 1.0);

const vec3 WIND = vec3(0.35, 0.22, 0.91);  // it blows round this axis of the planet

varying vec3 v_at;
varying vec3 v_own_lit;
varying vec3 v_own_shade;
varying vec3 v_lit;
varying vec3 v_shade;
varying vec3 v_gap;    // in a trunk: how high above the lens this is, how much of its paint is gone (1: it is only a drawing),
                       // and how much of the drawing too, right before the lens; in leaves: are they in the way of the lens (z)
varying vec3 v_how;    // what kind of surface, how much it faces up, whether it makes way for the camera
varying vec3 v_face;   // the way it faces, as the thing itself stands
varying float v_wobble;

vec3 painted(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
#endif
}

vec3 aside(vec4 who, vec3 place, vec3 up) {
	vec3 off = place - who.xyz;
	float high = dot(off, up);
	vec3 along = off - up * high;
	float near = length(along);
	float k = who.w * (1.0 - smoothstep(0.12, 0.85, near)) * (1.0 - smoothstep(0.8, 1.5, high));
	// (puisto) Not by less than 0.3: right under her feet the two edges of one blade of grass were pulled apart into a board.
	return (along / max(near, 0.3) * 0.34 - up * 0.2) * k;
}

void vertex() {
	vec3 scl = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 up = MODEL_MATRIX[1].xyz / scl.y;
	v_at = VERTEX * scl;
	vec3 change = 1.0 + INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y * vec3(1.0, 0.25, -0.8);
	v_own_lit = painted(COLOR.rgb) * change;
	vec3 dark = floor(mod(vec3(UV2.x + 0.5) / vec3(1.0, 256.0, 65536.0), 256.0)) / 255.0;
	// (Grass wears the colour of the ground: its list has given COLOR another colour, and the shade is a share of it.)
	v_own_shade = painted(UV2.y > 7.5 && UV2.y < 8.5 ? COLOR.rgb * dark : dark) * change;
	v_face = normalize(NORMAL / scl);
	v_how = vec3(UV2.y, v_face.y, 0.0);

	float much = COLOR.a;
	vec3 push = vec3(0.0);
	if (much > 0.0) {
		vec3 across = normalize(cross(up, WIND));
		vec3 along = cross(across, up);
		float slow = sin(TIME * 1.15 - dot(place, vec3(0.33, 0.27, 0.39)));
		float gust = max(sin(TIME * 0.5 - dot(place, vec3(0.14, 0.11, 0.17))), 0.0);
		float quick = sin(TIME * 3.3 + dot(place, vec3(2.3, 1.9, 2.7)));
		push = (along * (slow * 0.5 + gust * gust * 0.9) + (across + up * 0.4) * quick * (0.2 + 0.3 * gust)) * much * breeze;
		push += (aside(walker, place, up) + aside(trail, place, up) * 0.7) * min(much * 8.0, 1.0);
	}
	bool young = INSTANCE_CUSTOM.z < 0.0 && INSTANCE_CUSTOM.z > -0.08;  // (a tree with hardly a trunk)
	if (INSTANCE_CUSTOM.z > 0.0 || young) {
		// It shrinks into the ground where it is far away, and where it would stand right before the lens.
		vec3 root = MODEL_MATRIX[3].xyz;
		vec3 lens = CAMERA_POSITION_WORLD;
		float tall = INSTANCE_CUSTOM.w;
		float off = distance(root + up * clamp(dot(lens - root, up), 0.4, max(tall * 0.8, 0.4)), lens);
		float gone = max(young ? 0.0 : smoothstep(INSTANCE_CUSTOM.z * 0.72, INSTANCE_CUSTOM.z, off), 1.0 - smoothstep(1.15, 2.0, off));
		if (laid.w > 0.0) {
			gone = max(gone, 1.0 - smoothstep(laid.w * 0.86, laid.w, distance(root, laid.xyz)));
		}
		if (tall > 0.8 && walker.w > 0.0) {
			// And those that are as tall as she is duck where they would stand between her and the camera.
			vec3 way = walker.xyz + normalize(walker.xyz) * 0.7 - lens;
			vec3 from = root + up * tall * 0.5 - lens;
			float t = dot(from, way) / dot(way, way);
			gone = max(gone, (1.0 - smoothstep(0.5, 1.0, length(from - way * t))) * (1.0 - smoothstep(0.86, 0.96, t)) * smoothstep(0.8, 1.1, tall) * (1.0 - 0.45 / tall));
		}
		push -= gone * (place - root + up * 0.1);
	}
	VERTEX += vec3(dot(push, MODEL_MATRIX[0].xyz), dot(push, MODEL_MATRIX[1].xyz), dot(push, MODEL_MATRIX[2].xyz)) / (scl * scl);
	v_gap = vec3(0.0, 0.0, -1.0);
	if (!IN_SHADOW_PASS && walker.w > 0.0 && INSTANCE_CUSTOM.z <= 0.0 && !young) {
		// Of trees and bushes all that is higher than her knees makes way for the camera.
		v_how.z = smoothstep(0.2, 0.4, dot(place - walker.xyz, up));
		vec3 lens = CAMERA_POSITION_WORLD;
		vec3 trunk = MODEL_MATRIX[3].xyz - lens;
		float root = dot(trunk, up);
		trunk -= up * root;
		vec3 her = walker.xyz - lens;
		float fall = dot(her, up);
		her -= up * fall;
		float t = dot(trunk, her) / max(dot(her, her), 0.01);
		float thick = max(-INSTANCE_CUSTOM.z, single);
		if (UV2.y < 0.5 || UV2.y > 4.5 && UV2.y < 5.5) {
			// (Leaves: a bush that is lower than the line to her hides nothing and stays whole.)
			v_gap.z = INSTANCE_CUSTOM.w > 0.0 ? smoothstep(-0.1, 0.5, root + INSTANCE_CUSTOM.w - (fall + 0.7) * clamp(t, 0.0, 1.0)) : 1.0;
		} else if (thick > 0.0) {
			// The camera goes through this one (garden.gd, let_through()). Where its trunk hides her, its paint draws back
			// to its edges, from root to crown at once, until only its outline is left, as if it had been drawn but not
			// painted yet. Right before the lens the outline goes too.
			float beside = length(trunk - her * t) - thick * 0.85 - 0.3 * t;
			float hides = (1.0 - smoothstep(0.0, 0.30, beside)) * step(0.0, t) * (1.0 - smoothstep(0.93, 0.98, t));
			float near = 1.0 - smoothstep(1.1, 1.6, length(trunk) - thick);
			v_gap = vec3(dot(place - lens, up), max(hides, near), near);
		}
	}
}

// How strongly a stroke is painted here: rows of them one apart, `wide` of that each; `fine`: rows in a pixel.
float strokes(float row, float wide, float fine) {
	float off = abs(fract(row) - 0.5) - 0.5 + wide * 0.5;
	return smoothstep(-fine * 0.7, fine * 0.7, off) * (1.0 - smoothstep(0.20, 0.42, fine));
}

// The leaves of a clump, one over the other like tiles and hanging a little: how much lighter or darker the top one is
// here (-1 to 1; -1 in the gaps between them too), and how near its edge or its rib this is (0 to 1).
vec2 foliage(vec3 at, vec3 n, float wide) {
	at *= 1.55;
	vec3 first = floor(at - 0.5);
	float top = -9.0;
	vec2 found = vec2(-1.0, 0.0);
	for (int i = 0; i < 8; i++) {
		vec3 cell = first + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
		vec3 h = vec3(paint_hash(cell), paint_hash(cell + 17.3), paint_hash(cell + 31.7));
		vec3 off = at - cell - 0.5 - (h - 0.5) * 0.4;
		float deep = dot(off, n);
		off -= n * deep;
		vec3 way = vec3(h.x * 2.0 - 1.0, -0.6, h.y * 2.0 - 1.0);
		way = normalize(way - n * dot(way, n) + 0.001);
		float u = dot(off, way) / 0.8;
		float v = abs(dot(off, cross(n, way)));
		float inside = wide * (1.0 - u * u) * (1.0 - 0.4 * u) - v;
		if (inside > 0.0 && abs(deep) < 0.65 && h.z - deep > top) {
			top = h.z - deep;
			found = vec2(h.z * 1.7 - 0.85, max(1.0 - smoothstep(0.03, 0.09, inside), 0.6 - smoothstep(0.01, 0.05, v)));
		}
	}
	return found;
}

void fragment() {
	vec2 fine = fwidth(UV);
	float leaf_fine = length(fwidth(v_at));
	// She is never lost behind a tree: its leaves leave a round window between her and the camera, and those right in front
	// of the camera open too. Of a trunk only the outline is left (v_gap). Boughs, stones and fallen trunks have a window
	// that is only as wide as she is.
	float drawn = 0.0;
	if (v_gap.z > -0.5 && (v_how.x > 0.5 && v_how.x < 3.5 || abs(v_how.x - 6.0) < 0.5) && length(v_at.xz) < 0.9 + v_at.y * 0.1) {
		// (How near this is to the edge of the trunk, as one sees it: whatever way the trunk leans.)
		vec3 up = normalize((VIEW_MATRIX * vec4(normalize(walker.xyz), 0.0)).xyz);
		vec3 toward = normalize(VIEW - up * dot(VIEW, up));
		drawn = smoothstep(0.55, 1.0, v_gap.y);
		float open = v_gap.y > 0.01 ? mix(1.04, 0.42 - 0.5 * v_gap.z, sqrt(v_gap.y)) + (paint_noise(v_at * 3.0) - 0.5) * 0.24 * (1.0 - drawn) : 2.0;
		if (!FRONT_FACING || abs(dot(normalize(NORMAL), toward)) > open || fract(v_gap.x * 3.6) > 1.01 - 0.39 * drawn) {
			discard;
		}
	} else if (v_how.z > 0.5) {
		vec3 her = (VIEW_MATRIX * vec4(walker.xyz + normalize(walker.xyz) * 0.7, 1.0)).xyz;
		float way = length(her);
		float t = dot(VERTEX, her) / (way * way);
		float torn = paint_noise(v_at * 3.0);
		bool leafy = v_how.x < 0.5 || abs(v_how.x - 5.0) < 0.5;
		if (leafy) {
			if (t < 0.96 && length(VERTEX - her * t) < mix(0.45, 0.85, t) + 0.12 * torn || length(VERTEX) < (clamp(way * 0.45, 1.0, 2.6) + torn * 0.7) * v_gap.z) {
				discard;
			}
		} else if (t < 0.96 && length(VERTEX - her * t) < (FRONT_FACING ? 0.05 + 0.5 * t + 0.06 * torn : 1.2)) {
			discard;
		}
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;  // both sides of a leaf are lit alike
	}
	vec3 lit = v_own_lit;
	vec3 shade = v_own_shade;
	int kind = int(v_how.x + 0.5);
	float far = length(VERTEX);
	if (drawn > 0.0) {
		shade *= 1.0 - 0.38 * drawn;
		lit = mix(lit, shade, drawn);
		kind = drawn > 0.5 ? 0 : kind;
	}
	vec4 grain = vec4(v_at.x, 0.0, v_at.z, v_at.y);
	if (UV.x > -500.0) {
		grain = vec4(cos(UV.y * TAU) * 0.2, 0.0, sin(UV.y * TAU) * 0.2, UV.x);
	}
	float lean = 0.0;
	bool mossy = false;
	if (kind == 1 || kind == 6 || kind == 7) {
		// Bark: long wavering cracks, and moss at the foot of old trees and on top of fallen ones.
		float n = paint_noise(grain.xyz * 7.0 + vec3(0.0, grain.w * 1.3, 3.0));
		float crack = (1.0 - smoothstep(0.03, 0.07, abs(n - 0.5))) * (1.0 - smoothstep(9.0, 20.0, far));
		lit = mix(lit, shade, crack * 0.75);
		shade = mix(shade, shade * 0.72, crack * 0.75);
		float moss = kind == 6 ? v_how.y * 0.75 - v_at.y * 0.30 + 0.16 : kind == 7 ? v_how.y * 0.8 + 0.1 : -9.0;
		mossy = moss + paint_noise(v_at * 2.6) * 0.9 > 0.92;
	} else if (kind == 4) {
		// Moss on whatever faces up, and close up a few cracks and pale spots of lichen in the stone.
		mossy = v_how.y + (paint_noise(v_at * 2.2) - 0.5) * 1.1 > 0.72;
		if (!mossy && far < 14.0 && close_look > 0.0) {
			float near = 1.0 - smoothstep(7.0, 14.0, far);
			float where = paint_noise(v_at * 2.1 + 5.3);
			float crack = (1.0 - smoothstep(0.004, 0.022, abs(paint_noise(v_at * vec3(1.7, 2.3, 1.7) + 1.7) - 0.5))) * smoothstep(0.62, 0.74, where) * near;
			float spot = smoothstep(0.68, 0.73, paint_noise(v_at * 8.5 + 3.1)) * smoothstep(0.50, 0.36, where) * near;
			lit = mix(mix(lit, lit * vec3(1.07, 1.09, 0.95), spot), shade, crack * 0.85);
			shade = mix(mix(shade, lit, spot * 0.25), shade * 0.72, crack * 0.85);
		}
	}
	if (mossy) {
		lit = moss_lit.rgb;
		shade = moss_shade.rgb;
	}
	if (mossy || (UV.x > -40.0 && UV.x < -25.0)) {
		// The leaves on a clump, or the small tufts of moss.
		float long = mossy ? 0.12 : UV.x + 32.0;
		float near = 1.0 - smoothstep(0.08, 0.18, leaf_fine / (long * close_look + 0.0001));
		if (near > 0.0) {
			vec2 leaf = foliage(v_at / long, normalize(v_face), mossy ? 0.24 : UV.y);
			lean = leaf.x * 0.24 * near;
			float edge = leaf.y * 0.62 * near;
			float dark = max(-leaf.x, 0.0) * 0.62 * near;
			float light = max(leaf.x, 0.0) * near;
			lit = mix(mix(lit, lit * vec3(1.20, 1.14, 0.94), light), shade, max(dark, edge));
			shade = mix(mix(shade, lit, light * 0.22), shade * 0.76, max(dark, edge));
		}
	} else if (UV.x > -20.0 && UV.x < -1.5 && close_look > 0.0) {
		// A leaf has its veins, and a twig of a spruce its needles: they point outward and forward from its middle.
		bool needles = UV.x < -6.0;
		float side = abs(UV.y);
		float line = needles
				? strokes((UV.x - side * 1.15) / 0.085, 0.34, (fine.x + fine.y * 1.15) / 0.085)
				: strokes((UV.x - side * 0.34) * 5.0, 0.13, (fine.x + fine.y * 0.34) * 5.0) * 0.8;
		line = max(line, (1.0 - smoothstep(0.0, fine.y * 1.4, side - (needles ? 0.006 : 0.05))) * (1.0 - smoothstep(0.03, 0.09, needles ? fine.y * 2.0 : fine.y)));
		if (line > 0.01) {
			line *= 0.35 + 0.65 * smoothstep(0.32, 0.55, paint_noise(v_at * 5.0));
			lit = mix(lit, shade, line * 0.80);
			shade = mix(shade, shade * 0.70, line * 0.80);
		}
	} else if (kind == 2) {
		// Birch: dark dashes lying across the white, more of them low down.
		float n = paint_noise(grain.xyz * 5.0 + vec3(0.0, grain.w * 11.0, 1.7));
		if (n > 0.70 + 0.05 * smoothstep(0.3, 2.5, grain.w)) {
			lit = lit * vec3(0.27, 0.22, 0.20);
			shade = shade * vec3(0.32, 0.27, 0.28);
		}
	} else if (kind == 3) {
		// Pine: big flakes.
		float n = paint_noise(grain.xyz * 6.0 + vec3(0.0, grain.w * 2.6, 5.0));
		float crack = (1.0 - smoothstep(0.02, 0.06, abs(n - 0.42))) * (1.0 - smoothstep(9.0, 20.0, far));
		lit = mix(lit, shade, crack * 0.8);
		shade = mix(shade, shade * 0.72, crack * 0.8);
	}
	if (kind == 5) {
		// It shines by itself.
		v_wobble = 0.0;
		v_lit = lit;
		v_shade = lit;
		EMISSION = lit;
	} else {
		v_wobble = paint_over(v_at, far, 3.0, lit, shade) + lean;
		v_lit = lit;
		v_shade = shade;
		EMISSION = cel_shade(shade);
	}
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
