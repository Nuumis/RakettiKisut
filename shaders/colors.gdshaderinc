// Colours that come out the same on every computer and in the browser.
//
// The browser version draws with Godot's simpler "compatibility" renderer. It
// hands the colours of a material to the shader ready for the screen (gamma
// curve and all) and wants them back the same way, while the usual renderer
// uses plain amounts of light both ways. Sums and mixes only come out alike
// when they are done with plain amounts of light. So every shader:
//   takes its colours in with color_in(), and gives them out with color_out().
// With the usual renderer these do nothing at all.

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY

vec3 color_in(vec3 c) {
	return pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4));
}

vec3 color_out(vec3 c) {
	return max(1.055 * pow(max(c, vec3(0.0)), vec3(0.416666667)) - 0.055, vec3(0.0));
}

// What to paint on top of `under` (adding) so that the sum looks right.
vec3 color_on_top(vec3 added, vec3 under) {
	return max(color_out(under + added) - color_out(under), vec3(0.0));
}

#else

vec3 color_in(vec3 c) {
	return c;
}

vec3 color_out(vec3 c) {
	return c;
}

vec3 color_on_top(vec3 added, vec3 under) {
	return added;
}

#endif
