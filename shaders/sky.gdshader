// The sky, drawn on a huge inside-out ball that follows the camera.
// "up_dir" is which way is up for the player right now, so the horizon glow
// stays at the horizon as she walks around the planet. "day" goes from 1 on
// the sunny side through 0.5 at the sunset line to 0 on the night side.
// "space" goes from 0 on the ground to 1 far out between the planets, where
// the sky is dark all round and full of stars.
shader_type spatial;
// Note: do not add depth_draw_never here. It would move the sky into the
// see-through drawing pass, where it paints over floating text such as the "!".
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform vec3 up_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float day : hint_range(0.0, 1.0) = 1.0;
uniform float bands = 9.0;

uniform vec4 day_horizon : source_color = vec4(0.99, 0.98, 0.92, 1.0);
uniform vec4 day_zenith : source_color = vec4(0.98, 0.95, 0.85, 1.0);
uniform vec4 dusk_horizon : source_color = vec4(0.95, 0.6, 0.4, 1.0);
uniform vec4 dusk_zenith : source_color = vec4(0.5, 0.3, 0.4, 1.0);
uniform vec4 night_horizon : source_color = vec4(0.3, 0.2, 0.28, 1.0);
uniform vec4 night_zenith : source_color = vec4(0.13, 0.09, 0.14, 1.0);
uniform vec4 sun_color : source_color = vec4(1.0, 0.98, 0.86, 1.0);
uniform vec4 star_color : source_color = vec4(0.96, 0.94, 0.73, 1.0);

// Clouds: a top colour and a slightly darker underside, by day and by night.
uniform vec4 cloud_day : source_color = vec4(0.96, 0.94, 0.73, 1.0);
uniform vec4 cloud_day_under : source_color = vec4(0.91, 0.87, 0.65, 1.0);
uniform vec4 cloud_dusk : source_color = vec4(0.98, 0.76, 0.6, 1.0);
uniform vec4 cloud_night : source_color = vec4(0.36, 0.26, 0.34, 1.0);
// How much of the sky is cloud: lower is cloudier.
uniform float cloud_cover : hint_range(0.3, 0.9) = 0.63;

uniform float space : hint_range(0.0, 1.0) = 0.0;
uniform vec4 space_low : source_color = vec4(0.11, 0.16, 0.26, 1.0);
// On the way up by day the sky first turns this colour, high up in the air.
uniform vec4 space_edge : source_color = vec4(0.42, 0.5, 0.74, 1.0);
uniform vec4 space_high : source_color = vec4(0.05, 0.07, 0.14, 1.0);

// The great night sky of the home planet (space.gd _dress_sky): 1 paints a band of
// the Milky Way, northern lights along the horizon, falling stars and a full moon.
uniform float great_night : hint_range(0.0, 1.0) = 0.0;
uniform vec3 moon_way = vec3(0.0, 1.0, 0.0);
uniform vec3 milky_axis = vec3(1.0, 0.0, 0.0);
uniform vec3 lights_way = vec3(0.0, 0.0, 1.0);

varying vec3 v_dir;

// A colour written here as one sees it on a screen, in plain amounts of light (with both renderers).
vec3 tint_of(vec3 c) {
	return pow((c + 0.055) / 1.055, vec3(2.4));
}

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

// Big soft lumps plus two finer layers, drifting very slowly.
float cloud_amount(vec3 dir) {
	vec3 p = dir * 3.8 + vec3(TIME * 0.006, 0.0, TIME * 0.004);
	return vnoise(p) * 0.6 + vnoise(p * 2.3 + 5.1) * 0.28 + vnoise(p * 5.2 + 9.7) * 0.12;
}

// The Milky Way: how thick it is here (0 to about 1), with a darker lane along its middle.
float milky(vec3 dir) {
	float off = dot(dir, milky_axis);
	if (abs(off) > 0.42) {
		return 0.0;
	}
	float ragged = vnoise(dir * 5.0 + 21.0);
	float fine = vnoise(dir * 13.0 + 4.0);
	float wide = 0.13 + 0.16 * ragged;
	float body = 1.0 - smoothstep(wide * 0.25, wide, abs(off + (fine - 0.5) * 0.07));
	float lane = 1.0 - smoothstep(0.0, 0.035 + 0.05 * fine, abs(off - 0.03 + (ragged - 0.5) * 0.12));
	return body * (0.72 + 0.28 * fine) * (1.0 - 0.55 * lane);
}

// Northern lights: two folded curtains that hang low in the sky and sway. xyz is their light.
vec3 northern_lights(vec3 dir, float height) {
	vec3 ahead = normalize(lights_way - up_dir * dot(lights_way, up_dir));
	vec3 aside = cross(up_dir, ahead);
	float turn = atan(dot(dir, aside), dot(dir, ahead));
	float ends = 1.0 - smoothstep(0.75, 1.45, abs(turn));
	if (ends <= 0.0 || height < 0.02 || height > 0.8) {
		return vec3(0.0);
	}
	vec3 light = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		float f = float(k);
		float foot = 0.15 + 0.10 * f + 0.055 * sin(turn * (3.1 + f) + TIME * 0.05 + f * 2.0)
				+ 0.03 * sin(turn * 7.7 - TIME * 0.08 + f);
		float over = height - foot;
		float rays = vnoise(vec3(turn * 15.0 + 0.8 * sin(TIME * 0.06 + turn * 4.0), f * 9.0, TIME * 0.07));
		float tall = 0.15 + 0.20 * rays;
		float curtain = smoothstep(-0.012, 0.012, over) * (1.0 - smoothstep(0.0, tall, over));
		curtain *= (0.45 + 0.55 * rays) * (1.0 - 0.35 * f);
		// Painted in a few steps, like the rest of the sky.
		curtain = floor(curtain * 6.0 + 0.5) / 6.0;
		vec3 paint = mix(tint_of(vec3(0.42, 0.93, 0.74)), tint_of(vec3(0.72, 0.48, 0.95)), smoothstep(0.02, tall * 0.9, over));
		light += paint * curtain;
	}
	return light * ends;
}

// The full moon with a paw in its face, and two soft rings round it.
vec3 with_moon(vec3 col, vec3 dir, float night) {
	float toward = dot(dir, moon_way);
	if (toward < 0.97) {
		return col;
	}
	vec3 pale = tint_of(vec3(1.0, 0.95, 0.80));
	vec3 aside = normalize(cross(moon_way, up_dir));
	vec3 above = cross(aside, moon_way);
	// In moon radiuses from its middle.
	vec2 p = vec2(dot(dir, aside), dot(dir, above)) / 0.075;
	float r = length(p);
	col = mix(col, tint_of(vec3(1.0, 0.88, 0.66)), (0.06 * (1.0 - smoothstep(2.65, 2.75, r)) + 0.07 * (1.0 - smoothstep(2.0, 2.08, r)) + 0.10 * (1.0 - smoothstep(1.42, 1.48, r))) * night);
	if (r < 1.05) {
		vec3 face = pale;
		// A softer edge down on one side, so that it is round and not a plate.
		face = mix(face, tint_of(vec3(0.96, 0.80, 0.60)), smoothstep(0.93, 0.97, length(p - vec2(-0.16, 0.14))) );
		float pad = length((p - vec2(0.0, -0.20)) * vec2(1.0, 1.25 + 0.25 * step(0.0, p.y + 0.2))) - 0.27;
		pad = min(pad, length((p - vec2(-0.40, 0.12)) * vec2(1.25, 0.95)) - 0.115);
		pad = min(pad, length((p - vec2(-0.15, 0.36)) * vec2(1.25, 0.95)) - 0.125);
		pad = min(pad, length((p - vec2(0.15, 0.36)) * vec2(1.25, 0.95)) - 0.125);
		pad = min(pad, length((p - vec2(0.40, 0.12)) * vec2(1.25, 0.95)) - 0.115);
		pad = min(pad, length(p - vec2(0.62, -0.42)) - 0.09);
		pad = min(pad, length(p - vec2(-0.55, -0.52)) - 0.07);
		face = mix(face, tint_of(vec3(0.93, 0.80, 0.58)), 1.0 - smoothstep(0.0, 0.03, pad));
		col = mix(col, face, (1.0 - smoothstep(0.98, 1.0, r)) * night);
	}
	return col;
}

// Now and then a star falls: a thin streak that is gone in a moment.
float falling_star(vec3 dir) {
	float beat = TIME / 7.0;
	float turn = floor(beat);
	float now = fract(beat) * 7.0;
	if (now > 1.1) {
		return 0.0;
	}
	vec3 luck = vec3(hash(vec3(turn, 1.7, 0.3)), hash(vec3(2.1, turn, 5.9)), hash(vec3(7.7, 3.3, turn))) - 0.5;
	vec3 from = normalize(up_dir * 0.52 + normalize(luck - up_dir * dot(luck, up_dir)) * 0.8);
	vec3 way = normalize(cross(from, normalize(luck.zxy + 0.01)));
	way = normalize(way - up_dir * (0.55 + dot(way, up_dir)));
	vec3 head = from + way * now * 0.42;
	vec3 gone = dir / max(dot(dir, from), 0.2) - head;
	float back = clamp(dot(gone, -way), 0.0, 0.22);
	float far = length(gone + way * back);
	float thin = 0.0062 * (1.0 - back / 0.22);
	return (1.0 - smoothstep(thin * 0.5, thin + 0.0012, far)) * (1.0 - smoothstep(0.7, 1.1, now)) * step(0.2, dot(dir, from));
}

void vertex() {
	v_dir = VERTEX;
}

void fragment() {
	vec3 dir = normalize(v_dir);
	float height = dot(dir, up_dir);

	// Stepped gradient from horizon to straight up, for a painted look.
	float t = smoothstep(-0.12, 0.85, height);
	t = floor(t * bands + 0.5) / bands;

	vec3 horizon;
	vec3 zenith;
	vec3 cloud;
	if (day > 0.5) {
		float k = (day - 0.5) * 2.0;
		horizon = mix(color_in(dusk_horizon.rgb), color_in(day_horizon.rgb), k);
		zenith = mix(color_in(dusk_zenith.rgb), color_in(day_zenith.rgb), k);
		cloud = mix(color_in(cloud_dusk.rgb), color_in(cloud_day.rgb), k);
	} else {
		float k = day * 2.0;
		horizon = mix(color_in(night_horizon.rgb), color_in(dusk_horizon.rgb), k);
		zenith = mix(color_in(night_zenith.rgb), color_in(dusk_zenith.rgb), k);
		cloud = mix(color_in(cloud_night.rgb), color_in(cloud_dusk.rgb), k);
	}
	vec3 col = mix(horizon, zenith, t);
	// Out in space: soft dark bands that do not depend on which way is up.
	float drift = floor(vnoise(dir * 2.2 + 3.7) * 6.0 + 0.5) / 6.0;
	vec3 edge = mix(color_in(space_low.rgb), color_in(space_edge.rgb), clamp(day * 2.0, 0.0, 1.0));
	col = mix(col, edge, smoothstep(0.0, 0.42, space));
	col = mix(col, mix(color_in(space_high.rgb), color_in(space_low.rgb), drift), smoothstep(0.35, 0.95, space));

	// Stars come out as the day fades.
	float night = max(1.0 - smoothstep(0.15, 0.6, day), smoothstep(0.35, 0.9, space));
	float great = great_night * (1.0 - smoothstep(0.1, 0.5, day)) * (1.0 - smoothstep(0.0, 0.5, space));
	float way = 0.0;
	if (great > 0.0 && height > -0.25) {
		way = milky(dir);
		float steps = floor(way * 5.0 + 0.5) / 5.0;
		vec3 milk = mix(tint_of(vec3(0.36, 0.33, 0.66)), tint_of(vec3(0.80, 0.66, 0.83)), steps);
		col = mix(col, milk, steps * 0.62 * great);
		col += northern_lights(dir, height) * 0.42 * great;
	}
	if (night > 0.0 && (height > -0.25 || space > 0.0)) {
		vec3 p = dir * 70.0;
		vec3 cell = floor(p);
		float pick = hash(cell);
		if (pick > 0.982) {
			vec3 centre = cell + 0.5;
			float twinkle = 0.65 + 0.35 * sin(TIME * (1.0 + pick * 3.0) + pick * 90.0);
			float star = 1.0 - smoothstep(0.18, 0.42, length(p - centre));
			col = mix(col, color_in(star_color.rgb), star * twinkle * night);
		}
		// Many more small ones, thickest in the Milky Way.
		if (great > 0.0) {
			p = dir * 150.0;
			cell = floor(p);
			pick = hash(cell + 31.0);
			if (pick > 0.988 - 0.055 * way) {
				float dot_ = 1.0 - smoothstep(0.12, 0.36, length(p - cell - 0.5));
				col = mix(col, color_in(star_color.rgb), dot_ * (0.45 + 0.4 * fract(pick * 977.0)) * great);
			}
			col = mix(col, color_in(star_color.rgb), falling_star(dir) * great);
		}
	}

	if (great > 0.0) {
		col = with_moon(col, dir, great);
	}

	// Flat cartoon clouds: one colour, with a darker band along the underside
	// only (wherever the sky just below this spot is clear).
	// Out in space they thin out and are gone.
	float amount = cloud_amount(dir);
	// (The great night sky has few and thin ones: there is so much to see behind them.)
	float cover = cloud_cover + space * 0.6 + 0.07 * great;
	if (amount > cover) {
		float just_below = cloud_amount(normalize(dir - up_dir * 0.05));
		vec3 under_col = mix(cloud * 0.86, color_in(cloud_day_under.rgb), clamp((day - 0.5) * 2.0, 0.0, 1.0));
		col = mix(just_below > cover ? cloud : under_col, col, max(smoothstep(0.2, 0.7, space), 0.5 * great));
	}

	// A big flat sun with two soft rings around it.
	float toward_sun = dot(dir, sun_dir);
	col = mix(col, color_in(sun_color.rgb), 0.18 * step(0.985, toward_sun));
	col = mix(col, color_in(sun_color.rgb), 0.3 * step(0.993, toward_sun));
	col = mix(col, color_in(sun_color.rgb), step(0.9975, toward_sun));

	ALBEDO = color_out(col);
}
