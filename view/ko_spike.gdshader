shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// One spike of the blast of a knockout. It shoots out of the bottom edge of the quad, thins out and lets go of it.

uniform float age = 0.0;    // 0 to 1 over its whole life
uniform vec3 ink : source_color;
uniform vec3 tint : source_color;
uniform vec3 hot : source_color;

void fragment() {
	float along = 1.0 - UV.y;
	float tip = 1.0 - pow(1.0 - clamp(age * 4.5 + 0.55, 0.0, 1.0), 2.0);
	float tail = 0.85 * smoothstep(0.35, 1.0, age);
	float t = (along - tail) / max(tip - tail, 0.001);
	// Widest a little way in, and a point at both ends.
	float wide = pow(max(1.0 - t, 0.0), 0.7) * smoothstep(-0.02, 0.12, t + 0.10 * (1.0 - smoothstep(0.3, 0.4, age)));
	// The ink gets thinner with the spike, or it would end up black.
	float full = 1.0 - smoothstep(0.15, 1.0, age);
	wide *= full;
	float in_from_edge = wide - abs(UV.x * 2.0 - 1.0);
	float e = max(fwidth(in_from_edge), 0.0001);
	vec3 c = mix(ink, tint * 1.25, smoothstep(-e, e, in_from_edge - full * 0.12));
	c = mix(c, hot * 1.55, smoothstep(-e, e, in_from_edge - full * 0.28));
	c = mix(c, vec3(2.4), smoothstep(-e, e, in_from_edge - full * 0.44));
	ALBEDO = c;
	ALPHA = smoothstep(-e, e, in_from_edge) * step(0.0, age) * step(age, 1.0);
}
