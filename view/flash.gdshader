shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Somebody takes a picture. Each of these small squares lights up now and then, all of them when there is a reason.

uniform float cheer = 0.0;
varying float on;

void vertex() {
	float when = fract(TIME * 0.11 + INSTANCE_CUSTOM.a);
	float round_ = floor(TIME * 0.11 + INSTANCE_CUSTOM.a);
	float chance = fract(sin(round_ * 12.9 + INSTANCE_CUSTOM.r * 78.2) * 43758.5);
	on = step(when, 0.011) * (1.0 - when / 0.011) * step(1.0 - 0.45 - cheer * 0.55, chance);
	float more = fract(TIME * 1.1 + INSTANCE_CUSTOM.g * 9.0);
	on = max(on, cheer * step(more, 0.10) * (1.0 - more / 0.10) * step(0.45, INSTANCE_CUSTOM.b));
	VERTEX *= step(0.001, on);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float star = 0.030 / (abs(q.x) + 0.03) * 0.030 / (abs(q.y) + 0.03) * 14.0;
	float r = length(q);
	ALBEDO = vec3(0.86, 0.94, 1.0) * on * (star + 1.6 * exp(-r * r * 30.0)) * smoothstep(1.0, 0.5, r);
}
