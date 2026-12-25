// The little pictures on clothes. Each fits in a circle of radius 1 with its top at +y and is
// given back as how far inside its outline a place is (x), and inside its details (y).
// The numbers are those of MOTIFS in scripts/outfit.gd.

float m_ball(vec2 p, vec2 at, vec2 r) {
	return (1.0 - length((p - at) / r)) * min(r.x, r.y);
}

float m_line(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return mix(ra, rb, t) - length(p - a - ab * t);
}

float m_star(vec2 p, float r, float dent) {
	float a = atan(p.x, p.y);
	float k = 6.28318 / 5.0;
	a = abs(mod(a + 0.5 * k, k) - 0.5 * k);
	vec2 q = length(p) * vec2(sin(a), cos(a));
	vec2 tip = vec2(0.0, r);
	vec2 dip = r * dent * vec2(sin(k * 0.5), cos(k * 0.5));
	vec2 e = dip - tip;
	return -dot(q - tip, normalize(vec2(-e.y, e.x)));
}

float m_heart(vec2 p) {
	p = vec2(abs(p.x), p.y);
	float round_top = 0.50 - length(p - vec2(0.40, 0.30));
	// The straight side down to the point.
	vec2 n = normalize(vec2(0.86, -0.80));
	float side = 0.905 * 0.62 - dot(p - vec2(0.0, 0.08), n);
	float low = min(side, 0.42 - p.y);
	low = min(low, p.x < 0.86 ? 1.0 : -0.1);
	return max(round_top, min(low, 0.88 - length(p - vec2(0.0, 0.10))));
}

vec2 draw_motif(int which, vec2 p) {
	if (which == 1) {        // a dot
		return vec2(0.62 - length(p), -1.0);
	} else if (which == 2) { // a heart
		return vec2(m_heart(p), -1.0);
	} else if (which == 3) { // a star
		return vec2(m_star(p, 1.0, 0.50), -1.0);
	} else if (which == 4) { // a flower
		float k = 6.28318 / 5.0;
		float a = abs(mod(atan(p.x, p.y) + 0.5 * k, k) - 0.5 * k);
		vec2 q = length(p) * vec2(sin(a), cos(a));
		return vec2(max(m_ball(q, vec2(0.0, 0.58), vec2(0.36, 0.40)), 0.45 - length(p)), 0.27 - length(p));
	} else if (which == 5) { // a paw
		float d = max(m_ball(p, vec2(0.0, -0.32), vec2(0.52, 0.42)), m_ball(p, vec2(0.0, -0.50), vec2(0.60, 0.28)));
		vec2 q = vec2(abs(p.x), p.y);
		d = max(d, m_ball(q, vec2(0.24, 0.52), vec2(0.21, 0.29)));
		return vec2(max(d, m_ball(q, vec2(0.66, 0.20), vec2(0.19, 0.27))), -1.0);
	} else if (which == 6) { // a fish
		float d = m_ball(p, vec2(-0.18, 0.0), vec2(0.70, 0.44));
		float tail = min(min(p.x - 0.36, 0.92 - p.x), 0.10 + (p.x - 0.36) * 0.75 - abs(p.y));
		d = max(d, tail);
		float eye = 0.09 - length(p - vec2(-0.55, 0.10));
		float gill = 0.045 - abs(length(p - vec2(-0.62, 0.0)) - 0.42) - max(0.0, abs(p.y) - 0.20) - max(0.0, -0.3 - p.x);
		return vec2(d, max(eye, gill));
	} else if (which == 7) { // a moon
		return vec2(min(0.86 - length(p), length(p - vec2(0.42, 0.22)) - 0.62), m_star(p - vec2(0.46, 0.26), 0.34, 0.5));
	} else if (which == 8) { // a cat's face
		vec2 q = vec2(abs(p.x), p.y);
		float d = max(m_ball(p, vec2(0.0, -0.20), vec2(0.86, 0.66)), m_ball(p, vec2(0.0, -0.34), vec2(0.94, 0.48)));
		// Upright ears: a triangle each.
		float ear = min(min(dot(q - vec2(0.10, 0.30), vec2(0.590, -0.807)), dot(q - vec2(0.66, 0.92), vec2(-0.966, -0.259)) * 1.0), q.y + 0.30);
		d = max(d, ear);
		float eyes = m_ball(q, vec2(0.36, -0.12), vec2(0.105, 0.165));
		float nose = min(-0.32 - p.y, 0.10 - q.x * 0.8 + (p.y + 0.34) * 0.8);
		float mouth = 0.036 - abs(length(q - vec2(0.13, -0.44)) - 0.13) - max(0.0, p.y + 0.44);
		float hairs = 0.026 - abs(p.y + 0.34 - (q.x - 0.66) * 0.12) - max(0.0, 0.58 - q.x);
		return vec2(max(d, min(hairs, 1.10 - q.x)), max(max(eyes, nose), max(mouth, min(hairs, d))));
	} else if (which == 9) { // a rocket
		vec2 q = vec2(abs(p.x), p.y);
		float hull = min(0.80 - length(vec2(q.x + 0.42, p.y * 0.72 - 0.06)), p.y + 0.62);
		float fins = min(min(0.62 - q.x, p.y + 0.86 - q.x * 0.3), -0.16 - p.y - (q.x - 0.30) * 1.1);
		float flame = m_ball(p, vec2(0.0, -0.76), vec2(0.17, 0.24));
		return vec2(max(max(hull, fins), flame), max(0.17 - length(p - vec2(0.0, 0.20)), min(flame, -0.62 - p.y)));
	} else if (which == 10) { // a strawberry
		vec2 q = vec2(abs(p.x), p.y);
		float d = max(m_line(p, vec2(0.0, 0.08), vec2(0.0, -0.66), 0.60, 0.22), m_line(q, vec2(0.26, 0.14), vec2(0.06, -0.60), 0.46, 0.24));
		// Five leaves on top, and a stalk.
		vec2 e = p - vec2(0.0, 0.56);
		float a = atan(e.x, -e.y);
		float leaves = 0.30 + 0.20 * cos(a * 5.0) - length(e * vec2(0.86, 1.15));
		leaves = max(leaves, m_line(p, vec2(0.0, 0.62), vec2(0.10, 0.96), 0.07, 0.06));
		// The seeds.
		float seeds = max(max(m_ball(q, vec2(0.33, 0.08), vec2(0.06, 0.09)), m_ball(p, vec2(0.0, -0.10), vec2(0.06, 0.09))),
				max(m_ball(q, vec2(0.24, -0.28), vec2(0.06, 0.09)), m_ball(p, vec2(0.0, -0.50), vec2(0.06, 0.09))));
		return vec2(max(d, leaves), max(leaves, seeds));
	} else if (which == 11) { // a cloud
		float d = max(m_ball(p, vec2(-0.42, -0.14), vec2(0.42, 0.36)), m_ball(p, vec2(0.46, -0.16), vec2(0.40, 0.32)));
		d = max(d, m_ball(p, vec2(0.04, 0.12), vec2(0.48, 0.46)));
		return vec2(min(max(d, min(0.62 - abs(p.x), 0.24 - abs(p.y + 0.24))), p.y + 0.48), -1.0);
	} else if (which == 12) { // a leaf
		vec2 q = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p;
		float d = 1.18 - length(vec2(abs(q.x) + 0.72, q.y));
		return vec2(max(d, m_line(q, vec2(0.0, -0.8), vec2(0.0, -1.05), 0.06, 0.05)), min(d - 0.08, 0.045 - abs(q.x)));
	} else if (which == 13) { // lightning
		float d = max(m_line(p, vec2(0.22, 0.86), vec2(-0.30, 0.02), 0.16, 0.20), m_line(p, vec2(0.30, 0.04), vec2(-0.18, -0.88), 0.20, 0.03));
		return vec2(max(d, m_line(p, vec2(-0.30, 0.04), vec2(0.32, 0.04), 0.17, 0.17)), -1.0);
	} else if (which == 14) { // a snowflake
		float k = 6.28318 / 6.0;
		float a = abs(mod(atan(p.x, p.y) + 0.5 * k, k) - 0.5 * k);
		vec2 q = length(p) * vec2(sin(a), cos(a));
		float d = min(0.09 - q.x, 0.95 - q.y);
		return vec2(max(d, m_line(q, vec2(0.0, 0.48), vec2(0.26, 0.74), 0.085, 0.07)), -1.0);
	} else if (which == 15) { // a mushroom
		float cap = min(m_ball(p, vec2(0.0, 0.02), vec2(0.88, 0.74)), p.y + 0.06);
		float stalk = min(m_ball(p, vec2(0.0, -0.36), vec2(0.34, 0.56)), 0.10 - p.y);
		float dots = max(m_ball(vec2(abs(p.x), p.y), vec2(0.46, 0.20), vec2(0.15, 0.13)), m_ball(p, vec2(0.0, 0.42), vec2(0.18, 0.15)));
		return vec2(max(cap, stalk), max(dots, min(stalk, -0.08 - p.y)));
	} else if (which == 16) { // the sun
		float k = 6.28318 / 10.0;
		float a = abs(mod(atan(p.x, p.y) + 0.5 * k, k) - 0.5 * k);
		vec2 q = length(p) * vec2(sin(a), cos(a));
		return vec2(max(0.52 - length(p), min(q.y - 0.62, min(0.10 - q.x, 0.98 - q.y))), -1.0);
	} else if (which == 17) { // a carrot
		vec2 q = mat2(vec2(0.88, -0.48), vec2(0.48, 0.88)) * p;
		float root = m_line(q, vec2(0.0, 0.18), vec2(0.0, -0.92), 0.30, 0.04);
		float green = max(m_line(q, vec2(0.0, 0.42), vec2(-0.24, 0.92), 0.08, 0.11), max(m_line(q, vec2(0.0, 0.42), vec2(0.0, 0.98), 0.08, 0.11), m_line(q, vec2(0.0, 0.42), vec2(0.24, 0.92), 0.08, 0.11)));
		return vec2(max(root, green), green);
	} else if (which == 18) { // a football
		float d = 0.84 - length(p);
		float k = 6.28318 / 5.0;
		float a = abs(mod(atan(p.x, p.y) + 0.5 * k, k) - 0.5 * k);
		vec2 q = length(p) * vec2(sin(a), cos(a));
		float patches = max(0.26 - q.y * cos(0.0), min(min(q.y - 0.62, 0.17 - q.x + (q.y - 0.62) * 0.4), d));
		return vec2(d, max(patches, min(min(0.035 - q.x, q.y - 0.2), 0.66 - q.y)));
	} else if (which == 19) { // (area vaatteet) two cherries
		vec2 q = vec2(p.x, p.y);
		float d = max(0.42 - length(q - vec2(-0.42, -0.42)), 0.42 - length(q - vec2(0.46, -0.30)));
		float stalks = max(m_line(p, vec2(-0.36, -0.10), vec2(0.10, 0.80), 0.055, 0.05), m_line(p, vec2(0.42, 0.0), vec2(0.10, 0.80), 0.055, 0.05));
		float leaf = m_ball(mat2(vec2(0.90, 0.44), vec2(-0.44, 0.90)) * (p - vec2(0.46, 0.76)), vec2(0.0), vec2(0.40, 0.19));
		return vec2(max(max(d, stalks), leaf), max(stalks, leaf));
	} else if (which == 20) { // an anchor
		vec2 q = vec2(abs(p.x), p.y);
		float d = max(m_line(p, vec2(0.0, 0.50), vec2(0.0, -0.76), 0.10, 0.12), m_line(q, vec2(0.0, 0.30), vec2(0.38, 0.30), 0.085, 0.085));
		d = max(d, 0.09 - abs(length(p - vec2(0.0, 0.70)) - 0.17));
		d = max(d, min(0.11 - abs(length(p - vec2(0.0, -0.10)) - 0.70), -0.22 - p.y));
		return vec2(max(d, min(min(-0.06 - p.y, 0.24 - abs(q.x - 0.70) - (p.y + 0.34) * 0.75), p.y + 0.36)), -1.0);
	} else if (which == 21) { // a bee
		float d = m_ball(p, vec2(-0.06, -0.20), vec2(0.66, 0.44));
		float wings = max(m_ball(p, vec2(0.16, 0.42), vec2(0.30, 0.40)), m_ball(p, vec2(-0.32, 0.40), vec2(0.28, 0.36)));
		float stripes = min(d, max(0.09 - abs(p.x - 0.04), 0.09 - abs(p.x - 0.36)));
		return vec2(max(d, wings), max(stripes, 0.08 - length(p - vec2(-0.46, -0.10))));
	} else if (which == 22) { // a dinosaur with a long neck
		float d = m_ball(p, vec2(0.10, -0.22), vec2(0.50, 0.36));
		d = max(d, max(m_line(p, vec2(-0.20, -0.12), vec2(-0.52, 0.48), 0.20, 0.13), m_line(p, vec2(-0.52, 0.52), vec2(-0.74, 0.46), 0.17, 0.12)));
		d = max(d, max(m_line(p, vec2(0.44, -0.24), vec2(0.96, -0.52), 0.22, 0.03), max(m_line(p, vec2(-0.16, -0.40), vec2(-0.18, -0.82), 0.14, 0.13), m_line(p, vec2(0.34, -0.40), vec2(0.36, -0.82), 0.14, 0.13))));
		float spikes = max(m_line(p, vec2(-0.14, 0.10), vec2(-0.10, 0.36), 0.12, 0.02), max(m_line(p, vec2(0.14, 0.12), vec2(0.20, 0.38), 0.12, 0.02), m_line(p, vec2(0.42, 0.0), vec2(0.52, 0.24), 0.11, 0.02)));
		return vec2(max(d, spikes), max(spikes, 0.055 - length(p - vec2(-0.56, 0.56))));
	} else if (which == 23) { // a butterfly
		vec2 q = vec2(abs(p.x), p.y);
		float d = max(m_ball(mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * (q - vec2(0.48, 0.34)), vec2(0.0), vec2(0.52, 0.38)), m_ball(q, vec2(0.38, -0.40), vec2(0.34, 0.36)));
		float body = max(m_line(p, vec2(0.0, 0.34), vec2(0.0, -0.52), 0.10, 0.07), m_line(q, vec2(0.02, 0.40), vec2(0.20, 0.82), 0.035, 0.05));
		return vec2(max(d, body), max(body, max(0.13 - length(q - vec2(0.52, 0.40)), 0.10 - length(q - vec2(0.40, -0.42)))));
	} else if (which == 24) { // a planet with a ring
		float d = 0.58 - length(p);
		vec2 q = mat2(vec2(0.95, -0.31), vec2(0.31, 0.95)) * p;
		float ring = (1.0 - abs(length(q / vec2(1.0, 0.30)) - 0.88) / 0.13) * 0.09;
		if (q.y > 0.0 && d > 0.0) {
			ring = -1.0;
		}
		return vec2(max(d, ring), ring);
	} else if (which == 25) { // a cat's skull is only a funny face over two crossed fish bones: a pirate's flag
		vec2 q = vec2(abs(p.x), p.y);
		float d = max(m_ball(p, vec2(0.0, 0.20), vec2(0.56, 0.48)), m_ball(p, vec2(0.0, -0.10), vec2(0.34, 0.32)));
		d = max(d, min(min(dot(q - vec2(0.08, 0.50), vec2(0.590, -0.807)), dot(q - vec2(0.44, 0.92), vec2(-0.966, -0.259))), q.y - 0.10));
		float bones = m_line(q, vec2(0.0, -0.52), vec2(0.72, -0.84), 0.075, 0.075);
		bones = max(bones, max(0.13 - length(q - vec2(0.78, -0.76)), 0.13 - length(q - vec2(0.70, -0.92))));
		float eyes = m_ball(q, vec2(0.22, 0.18), vec2(0.13, 0.16));
		float nose = min(0.02 - p.y, 0.09 - q.x + p.y * 0.9);
		return vec2(max(d, bones), max(eyes, nose));
	} else if (which == 26) { // the number seven
		float d = max(m_line(p, vec2(-0.44, 0.66), vec2(0.42, 0.66), 0.17, 0.17), m_line(p, vec2(0.42, 0.62), vec2(-0.10, -0.74), 0.17, 0.18));
		return vec2(d, -1.0);
	} else if (which == 27) { // the seed of a strawberry, or a drop
		return vec2(m_line(p, vec2(0.0, -0.20), vec2(0.0, 0.46), 0.30, 0.04), -1.0);
	} else if (which == 28) { // a crown
		vec2 q = vec2(abs(p.x), p.y);
		float d = min(0.72 - q.x + (p.y + 0.5) * 0.16, p.y + 0.56);
		float top = max(0.62 - q.x * 1.9, max(0.40 - abs(q.x - 0.80) * 1.7, -0.14)) - p.y;
		d = min(d, top * 0.55);
		return vec2(max(d, max(0.13 - length(p - vec2(0.0, 0.70)), 0.12 - length(q - vec2(0.80, 0.48)))), max(m_ball(p, vec2(0.0, -0.22), vec2(0.13, 0.15)), m_ball(q, vec2(0.42, -0.24), vec2(0.09, 0.11))));
	} else if (which == 29) { // the mouse of Piilo: round ears, rosy cheeks, its eyes and nose are the cloth
		vec2 q = vec2(abs(p.x), p.y);
		float d = max(m_ball(p, vec2(0.0, -0.22), vec2(0.70, 0.58)), 0.38 - length(q - vec2(0.56, 0.44)));
		float holes = max(max(0.085 - length(q - vec2(0.24, -0.10)), m_ball(p, vec2(0.0, -0.24), vec2(0.10, 0.07))), m_ball(p, vec2(0.0, -0.40), vec2(0.13, 0.035)));
		d = min(d, -holes);
		return vec2(d, max(0.21 - length(q - vec2(0.58, 0.47)), m_ball(q, vec2(0.45, -0.32), vec2(0.15, 0.11))));
	}
	return vec2(-1.0);
}
