// The last step, at the screen's own size: enlarges the small picture with
// hard or soft pixels, lays the glow over it, and gives the whole its mood.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D glow : filter_linear, repeat_disable;
uniform sampler2D soft : filter_linear, repeat_disable;
uniform vec2 small = vec2(640.0, 360.0);
uniform vec2 melt = vec2(0.0);      // 0: hard square pixels, 1: they run into each other
uniform float sideways = 0.0;       // an old television's smear, in pixels
uniform float exposure = 1.0;        // less than 1 leaves room for the glow above bright colours
uniform float shine = 0.0;          // how much glow
uniform vec3 shine_tint = vec3(1.0);
uniform float shine_color = 1.3;    // how colourful the glow is
uniform float haze = 0.0;           // soft focus: the blurred picture over the sharp one
uniform vec3 filter_color = vec3(1.0);
uniform float saturation = 1.0;
uniform float split = 0.0;          // warm in the light, cool in the dark
uniform float curve = 0.0;
uniform vec3 black = vec3(0.0);
uniform float vignette = 0.0;
uniform float paper = 0.0;
uniform vec2 flare_at = vec2(1.2, -1.2);
uniform vec3 flare = vec3(0.0);

float hash2(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 square_up(vec3 c) {
	return c * c;
}

void fragment() {
	vec2 p = UV * small;
	vec2 seam = floor(p + 0.5);
	vec2 w = mix(min(fwidth(p), vec2(1.0)), vec2(1.0), melt);
	vec2 uv = (seam + clamp((p - seam) / w, vec2(-0.5), vec2(0.5))) / small;
	vec3 c = textureLod(TEXTURE, uv, 0.0).rgb;
	if (sideways > 0.0) {
		vec2 s = vec2(sideways / small.x, 0.0);
		c = c * 0.5 + 0.25 * (textureLod(TEXTURE, uv - s, 0.0).rgb + textureLod(TEXTURE, uv + s, 0.0).rgb);
	}
	c = pow(c, vec3(2.2)) * exposure;
	if (haze > 0.0) {
		vec3 blurred = square_up(textureLod(soft, UV, 0.0).rgb) * exposure;
		// Soft focus only ever spreads light, so dark outlines melt and faces keep their brightness.
		c = mix(c, max(c, blurred), haze) * (1.0 - haze * 0.25) + blurred * haze * 0.25;
	}
	if (shine > 0.0) {
		vec3 g = square_up(textureLod(glow, UV, 0.0).rgb);
		float l = dot(g, vec3(0.2126, 0.7152, 0.0722));
		g = max(mix(vec3(l), g, shine_color), vec3(0.0)) * shine_tint * shine;
		// Light spreads out from a bright thing onto what is round it. The thing
		// itself keeps its colour: whole red or turquoise planets would turn neon.
		g = max(g - c * 0.88, vec3(0.0));
		g = g / (1.0 + g * 0.35);
		c = c + g * (1.0 - clamp(c, 0.0, 1.0));
	}
	vec2 q = UV * 2.0 - 1.0;
	float f = 1.0 - clamp(length(flare_at - q) * 0.5, 0.0, 1.0);
	c += flare * f * f * (1.0 - clamp(c, 0.0, 1.0));
	c = pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));
	c *= filter_color;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	// Pale colours get stronger; those that are strong already stay as they are.
	float most = max(c.r, max(c.g, c.b));
	float strong = (most - min(c.r, min(c.g, c.b))) / max(most, 1e-4);
	c = mix(vec3(l), c, mix(saturation, 1.0, smoothstep(0.35, 0.8, strong)));
	c += split * (vec3(-0.02, -0.005, 0.05) * (1.0 - smoothstep(0.0, 0.55, l)) + vec3(0.03, 0.01, -0.035) * smoothstep(0.45, 1.0, l));
	c = clamp(c, 0.0, 1.0);
	c = mix(c, c * c * (3.0 - 2.0 * c), curve);
	c = black + c * (1.0 - black);
	if (paper > 0.0) {
		vec2 at = FRAGCOORD.xy;
		float grain = noise2(at * 0.42) * 0.5 + noise2(at * 0.9 + 7.0) * 0.3 + noise2(at * vec2(0.08, 0.11)) * 0.2 - 0.5;
		float d = 1.0 + grain * paper * 2.0;
		c = c * (1.0 - (1.0 - c) * (d - 1.0)) * (1.0 + grain * paper * 0.35);
	}
	c *= mix(vec3(1.0), vec3(0.80, 0.72, 0.74), vignette * smoothstep(0.75, 1.75, length(q * vec2(0.95, 1.0))));
	c += (hash2(FRAGCOORD.xy + 0.5) - 0.5) / 255.0;
	COLOR = vec4(c, 1.0);
}
