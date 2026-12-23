// A sheet of paper that unrolls from its middle to both sides (ui_map.gd). Seen from above:
// flat paper with the drawing in the middle, and at each end a roll that shows the back of
// the paper and grows thinner as the paper runs out of it. `curl` dots of the paper can stay
// rolled for good, round a turned stick of wood with a knob at each end.
shader_type canvas_item;

uniform vec2 sheet = vec2(1200.0, 656.0); // how big the whole sheet is, in dots of the screen
uniform float room = 44.0;                // dots round it for the rolls and the shadow
uniform float open = 1.0;                 // 0: rolled up, 1: open
uniform float curl = 0.0;                 // dots of paper at each end that stay on the roll
uniform float cut = 1.0;                  // 1: cut with scissors, with an ink line; 0: its own burnt edge
uniform float sticks = 0.0;               // 1: the rolls have sticks in them
uniform float hurry = 0.0;                // how fast it moves now: the paper bends
uniform float night = 0.0;                // 1: dark blue paper on which the ink glows
uniform vec3 back = vec3(0.95, 0.9, 0.72);
uniform vec3 ink = vec3(0.263, 0.161, 0.122);
uniform sampler2D map : filter_linear;
uniform sampler2D grain : repeat_enable, filter_linear;

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float wave(float x, float n) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash1(i + n), hash1(i + 1.0 + n), f * f * (3.0 - 2.0 * f));
}

/// How far inside its own edge a place on the sheet is (dots; negative outside).
float inside(vec2 p) {
	vec2 half_of = sheet * 0.5;
	float side = p.x > 0.0 ? 11.0 : 47.0;
	float up = p.y > 0.0 ? 5.0 : 29.0;
	float from_side = half_of.x - abs(p.x) - 2.0 - 3.0 * wave(p.y * 0.021, side) - 1.2 * wave(p.y * 0.09, side);
	float from_end = half_of.y - abs(p.y) - 2.0 - 3.0 * wave(p.x * 0.019, up) - 1.2 * wave(p.x * 0.083, up);
	return min(from_side, from_end);
}

/// The paper at a place of the sheet: 1 where there is some.
float there(vec2 p) {
	if (cut > 0.5) {
		return smoothstep(-0.6, 0.6, inside(p));
	}
	vec2 uv = p / sheet + 0.5;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		return 0.0;
	}
	return textureLod(map, uv, 0.0).a;
}

/// The drawing at a place, as one sees it. By night the paper is as dark as the sky and all lines glow.
vec3 drawn(vec2 uv) {
	vec3 c = texture(map, uv).rgb;
	if (night < 0.5) {
		return c;
	}
	vec3 q = c / vec3(0.985, 0.957, 0.84);  // (the paper is white)
	float lum = dot(q, vec3(0.30, 0.55, 0.15));
	vec3 hue = q - vec3(lum);
	vec3 sheet_of = mix(vec3(0.050, 0.070, 0.190), vec3(0.120, 0.180, 0.420), smoothstep(0.25, 0.95, lum));
	float line = smoothstep(0.50, 0.24, lum);
	vec3 glows = clamp(vec3(0.70, 0.90, 1.0) + hue * 1.6, 0.0, 1.0);
	vec2 at = uv * sheet;
	vec2 border = min(at, sheet - at);
	float rim = smoothstep(14.0, 46.0, min(border.x, border.y) );
	line *= rim;  // (its burnt edge stays dark)
	// Every paint shines through the dark in its own colour, the bright and warm ones most.
	float strong = length(hue);
	float pale = smoothstep(-0.01, 0.035, q.r - q.g) * smoothstep(0.80, 0.90, lum);  // roads, white walls, birches
	sheet_of = mix(sheet_of, vec3(0.42, 0.41, 0.50), pale * 0.75 * rim);
	vec3 col = sheet_of + (hue * mix(0.55, 1.2, smoothstep(0.14, 0.30, strong)) + vec3(lum) * 0.55 * smoothstep(0.10, 0.42, strong)) * mix(0.15, 1.0, rim);
	col = mix(col, glows, line * 0.92);
	// Stars, small and few.
	vec2 cell = floor(at / 58.0);
	vec2 star = (cell + 0.2 + 0.6 * vec2(hash1(cell.x * 7.0 + cell.y), hash1(cell.y * 13.0 + cell.x + 3.0))) * 58.0;
	float seen = step(0.55, hash1(cell.x * 3.0 + cell.y * 5.0 + 1.0));
	vec2 off = abs(at - star);
	float big = 2.0 + 3.0 * hash1(cell.x + cell.y * 9.0);
	col += vec3(0.75, 0.85, 0.95) * seen * smoothstep(1.0, 0.0, (off.x * off.y * 1.4 + 0.16 * (off.x + off.y)) / big) * smoothstep(big * 2.6, 0.0, off.x + off.y);
	return clamp(col, 0.0, 1.0);
}

/// Outside of a turned stick with knobs at its ends (dots; negative in it).
float stick(vec2 p, float half_high) {
	float y = abs(p.y) - half_high;
	float knob = length(vec2(p.x, y - 19.0)) - 8.5;
	float neck = max(abs(p.x) - 4.6, abs(y - 7.0) - 8.0);
	float lip = length(vec2(p.x * 0.75, (y - 7.5) * 1.7)) - 6.6;
	return min(min(knob, neck), lip);
}

void fragment() {
	vec2 at = UV * (sheet + 2.0 * room) - sheet * 0.5 - room;
	float side = at.x < 0.0 ? -1.0 : 1.0;
	float ax = abs(at.x);
	float half_wide = sheet.x * 0.5;
	// How much lies flat, how much is on each roll, and how thick that roll is.
	float flat_part = mix(4.0, half_wide - curl, open);
	float left = half_wide - flat_part;
	float thick = sqrt(30.0 + left * 0.85) * smoothstep(0.0, 16.0, left);
	vec4 col = vec4(0.0);

	// Its shadow on what is behind it.
	vec2 low = at - vec2(4.0, 9.0) - vec2(0.0, 6.0) * hurry;
	float ax2 = abs(low.x);
	float dark = 0.0;
	if (ax2 < flat_part) {
		dark = there(low);
	} else if (thick > 0.5) {
		dark = smoothstep(thick + 3.0, thick - 2.0, ax2 - flat_part) * there(vec2(sign(low.x) * (half_wide - 12.0), low.y));
	}
	col = vec4(vec3(0.13, 0.06, 0.05), dark * 0.34);

	float n = thick > 0.5 ? (ax - flat_part) / thick : 9.0;
	if (sticks > 0.5) {
		float d = stick(vec2(ax - flat_part, at.y), sheet.y * 0.5 - 4.0);
		float round_of = clamp((ax - flat_part) / 9.0, -1.0, 1.0) * side;
		vec3 wood = mix(vec3(0.82, 0.56, 0.35), vec3(0.5, 0.29, 0.19), smoothstep(-0.5, 0.9, round_of));
		wood = mix(wood, vec3(0.97, 0.8, 0.58), smoothstep(0.35, 0.0, abs(round_of + 0.45)) * 0.7);
		wood = mix(wood, ink, smoothstep(-2.4, -1.2, d));
		col = mix(col, vec4(wood, 1.0), smoothstep(0.6, -0.6, d));
	}
	if (abs(n) <= 1.0) {
		// The roll: the back of the paper, round a corner.
		float turn = 3.14159 - asin(n);
		float along = min(flat_part + thick * turn, half_wide - 9.0);
		vec2 p = vec2(side * along, at.y);
		float is_there = there(p);
		vec3 shown = drawn(p / sheet + 0.5);
		vec3 paper = back * texture(grain, at / 512.0 + 0.3).rgb;
		paper = mix(paper, paper * (0.55 + 0.45 * shown), 0.35);  // the drawing shines through a little
		float burnt = cut > 0.5 ? 1.0 : smoothstep(0.05, 0.6, dot(shown, vec3(0.34)));
		paper *= mix(0.25, 1.0, burnt);
		float nz = sqrt(1.0 - n * n);
		float light = dot(vec2(n * side, nz), normalize(vec2(-0.5, 0.86)));
		vec3 lit = mix(paper * vec3(0.55, 0.45, 0.44), paper * vec3(1.06, 1.05, 1.02), smoothstep(-0.25, 0.85, light));
		// Another turn of the paper shows as a line where the edge of the sheet is.
		lit = mix(lit, ink, smoothstep(2.6, 1.0, (1.0 - abs(n)) * thick) * 0.85);
		if (cut > 0.5) {
			lit = mix(lit, ink, smoothstep(2.9, 1.5, inside(vec2(side * (half_wide - 30.0), at.y))));
		}
		col = mix(col, vec4(lit, 1.0), is_there);
	} else if (ax < flat_part) {
		float is_there = there(at);
		vec2 uv = at / sheet + 0.5;
		vec3 shown = drawn(uv);
		// The paper does not lie quite flat.
		float bend = sin(at.x * 0.0085 + 0.7 + open * 3.0 * hurry) * 0.022 + sin(at.x * 0.021 + at.y * 0.004) * 0.012;
		shown *= 1.0 + bend * (1.0 + 3.0 * hurry);
		// It rises toward the roll, which throws a shadow on it.
		float to_roll = flat_part - thick - ax;
		if (thick > 0.5) {
			shown *= 1.0 - 0.34 * exp(-max(to_roll, 0.0) / (side > 0.0 ? 6.0 : 13.0));
			shown *= 1.0 + 0.05 * exp(-max(to_roll - 26.0, 0.0) / 40.0) * smoothstep(0.0, 30.0, to_roll);
		}
		if (cut > 0.5) {
			shown = mix(shown, ink, smoothstep(2.9, 1.5, inside(at)));
		}
		col = mix(col, vec4(shown, 1.0), is_there);
	}
	COLOR = col * COLOR;
}
