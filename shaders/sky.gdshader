// The sky, drawn on a huge inside-out ball that follows the camera.
// "up_dir" is which way is up for the player right now, so the horizon glow
// stays at the horizon as she walks around the planet. "day" goes from 1 on
// the sunny side through 0.5 at the sunset line to 0 on the night side.
shader_type spatial;
// Note: do not add depth_draw_never here. It would move the sky into the
// see-through drawing pass, where it paints over floating text such as the "!".
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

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

varying vec3 v_dir;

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
		horizon = mix(dusk_horizon.rgb, day_horizon.rgb, k);
		zenith = mix(dusk_zenith.rgb, day_zenith.rgb, k);
		cloud = mix(cloud_dusk.rgb, cloud_day.rgb, k);
	} else {
		float k = day * 2.0;
		horizon = mix(night_horizon.rgb, dusk_horizon.rgb, k);
		zenith = mix(night_zenith.rgb, dusk_zenith.rgb, k);
		cloud = mix(cloud_night.rgb, cloud_dusk.rgb, k);
	}
	vec3 col = mix(horizon, zenith, t);

	// Stars come out as the day fades.
	float night = 1.0 - smoothstep(0.15, 0.6, day);
	if (night > 0.0 && height > -0.25) {
		vec3 p = dir * 70.0;
		vec3 cell = floor(p);
		float pick = hash(cell);
		if (pick > 0.982) {
			vec3 centre = cell + 0.5;
			float twinkle = 0.65 + 0.35 * sin(TIME * (1.0 + pick * 3.0) + pick * 90.0);
			float star = 1.0 - smoothstep(0.18, 0.42, length(p - centre));
			col = mix(col, star_color.rgb, star * twinkle * night);
		}
	}

	// Flat cartoon clouds: one colour, with a darker band along the underside
	// only (wherever the sky just below this spot is clear).
	float amount = cloud_amount(dir);
	if (amount > cloud_cover) {
		float just_below = cloud_amount(normalize(dir - up_dir * 0.05));
		vec3 under_col = mix(cloud * 0.86, cloud_day_under.rgb, clamp((day - 0.5) * 2.0, 0.0, 1.0));
		col = just_below > cloud_cover ? cloud : under_col;
	}

	// A big flat sun with two soft rings around it.
	float toward_sun = dot(dir, sun_dir);
	col = mix(col, sun_color.rgb, 0.18 * step(0.985, toward_sun));
	col = mix(col, sun_color.rgb, 0.3 * step(0.993, toward_sun));
	col = mix(col, sun_color.rgb, step(0.9975, toward_sun));

	ALBEDO = col;
}
