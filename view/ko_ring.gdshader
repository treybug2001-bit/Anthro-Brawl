shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// The ring that runs out from the spot of a knockout, thinner the further it gets.

uniform float age = 0.0;
uniform vec3 ink : source_color;
uniform vec3 tint : source_color;
uniform vec3 hot : source_color;

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float gone = 1.0 - pow(1.0 - clamp(age, 0.0, 1.0), 2.4);
	float half_width = 0.085 * pow(1.0 - clamp(age, 0.0, 1.0), 1.3);
	float in_from_edge = half_width - abs(r - (0.18 + 0.73 * gone));
	float e = max(fwidth(r), 0.0001);
	// The ink gets thinner with the ring, or it would end up black.
	vec3 c = mix(ink, tint * 1.25, smoothstep(-e, e, in_from_edge - half_width * 0.20));
	c = mix(c, mix(hot, vec3(1.0), 0.5) * 2.0, smoothstep(-e, e, in_from_edge - half_width * 0.42));
	ALBEDO = c;
	ALPHA = smoothstep(-e, e, in_from_edge) * step(0.0, age) * step(age, 1.0);
}
