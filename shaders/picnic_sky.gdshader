shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A cloud that slowly takes the shape of something, or by night a figure of stars (scripts/picnic/sky_show.gd).
// Both are drawn on one flat sheet far away: 16 round puffs that melt together, or 16 stars with a thin line between them.
#include "res://shaders/colors.gdshaderinc"

// By day: x, y, how big. By night: x, y, how bright, and 1 if a line leads there from the one before.
uniform vec4 puffs[16];
// Eyes, a nose, a window: x, y and how big that way and up.
uniform vec4 marks[4];
uniform float here : hint_range(0.0, 1.0) = 0.0;       // is it in the sky at all?
uniform float marks_here : hint_range(0.0, 1.0) = 0.0;
uniform float drawn : hint_range(0.0, 1.0) = 0.0;      // how much of the lines has been drawn
uniform float stirred : hint_range(0.0, 1.0) = 0.0;    // somebody blows at it
uniform bool stars = false;
uniform vec4 lit : source_color = vec4(1.0, 0.99, 0.95, 1.0);
uniform vec4 mid : source_color = vec4(0.98, 0.84, 0.77, 1.0);
uniform vec4 under : source_color = vec4(0.90, 0.64, 0.66, 1.0);
uniform vec4 ink : source_color = vec4(0.55, 0.40, 0.46, 1.0);

const vec2 WIDE = vec2(1.6, 1.2);

float melt(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// How far it is to the edge of the cloud: less than 0 inside.
float cloud(vec2 p) {
	float far = 10.0;
	for (int i = 0; i < 16; i++) {
		if (puffs[i].z > 0.001) {
			far = melt(far, length(p - puffs[i].xy) - puffs[i].z, 0.055);
		}
	}
	return far;
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 along = b - a;
	float t = clamp(dot(p - a, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
	return length(p - a - along * t);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0) * WIDE;
	// The edge is never quite still, and it curls when somebody blows.
	float t = TIME;
	p += 0.012 * vec2(sin(p.y * 7.0 + t * 0.5), sin(p.x * 6.0 + t * 0.4));
	p += stirred * 0.07 * vec2(sin(p.y * 9.0 - t * 5.0), cos(p.x * 8.0 + t * 4.0));
	vec3 col = color_in(lit.rgb);
	float alpha = 0.0;
	if (!stars) {
		float curls = 0.022 * sin(p.x * 15.0 + sin(p.y * 9.0) * 1.6 + t * 0.25) * sin(p.y * 14.0 + 1.0 + sin(p.x * 8.0));
		float far = cloud(p) + curls + (1.0 - here) * 0.55;
		float soft = max(fwidth(far), 0.002) * 1.2;
		alpha = 1.0 - smoothstep(-soft, soft, far);
		// Two darker bands along its underside, as all clouds here have.
		float low = cloud(p + vec2(0.07, -0.21)) + curls * 1.6 + (1.0 - here) * 0.55;
		float lower = cloud(p + vec2(0.03, -0.09)) + curls * 1.6 + (1.0 - here) * 0.55;
		col = mix(col, color_in(mid.rgb), smoothstep(-soft, soft, low));
		col = mix(col, color_in(under.rgb), smoothstep(-soft, soft, lower));
		// A thin line of ink round it, as round everything in this picture book.
		col = mix(col, color_in(ink.rgb), 0.62 * smoothstep(-0.020 - soft, -0.020 + soft, far));
		for (int i = 0; i < 4; i++) {
			if (marks[i].z > 0.0) {
				float eye = length((p - marks[i].xy) / marks[i].zw) - marks_here;
				col = mix(col, color_in(ink.rgb), (1.0 - smoothstep(-0.12, 0.12, eye)) * step(0.05, marks_here));
			}
		}
	} else {
		float glow = 0.0;
		float lines = 0.0;
		for (int i = 0; i < 16; i++) {
			if (puffs[i].z <= 0.001) {
				continue;
			}
			vec2 away = p - puffs[i].xy;
			float r = length(away);
			float born = smoothstep(float(i) / 16.0 - 0.02, float(i) / 16.0 + 0.05, drawn);
			float size = puffs[i].z * (0.88 + 0.12 * sin(t * (1.6 + 0.13 * float(i)) + float(i) * 2.1)) * born;
			glow += (1.0 - smoothstep(size * 0.75, size, r)) * step(0.001, size);
			// Four thin rays.
			float ray = min(abs(away.x), abs(away.y));
			glow += (1.0 - smoothstep(0.0, 0.012, ray)) * (1.0 - smoothstep(0.0, size * 3.4 + 0.001, r)) * 0.8;
			glow += 0.22 * (1.0 - smoothstep(0.0, size * 4.5 + 0.001, r));
			if (i > 0 && puffs[i].w > 0.5) {
				float k = clamp(drawn * 16.0 - float(i) + 1.0, 0.0, 1.0);
				vec2 end = mix(puffs[i - 1].xy, puffs[i].xy, k);
				float thin = line(p, puffs[i - 1].xy, end);
				lines = max(lines, (1.0 - smoothstep(0.006, 0.014, thin)) * step(0.01, k));
			}
		}
		alpha = clamp(max(glow, lines * 0.55), 0.0, 1.0) * here;
	}
	ALBEDO = color_out(col);
	ALPHA = alpha * smoothstep(0.0, 0.25, here);
}
