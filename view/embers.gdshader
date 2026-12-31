shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Sparks thrown out with the fire. Each quad carries its own random numbers in COLOR.
// Local x is across the jet and local y along it, both measured in jet lengths.

uniform float age = 0.0;
uniform vec2 up = vec2(0.0, 1.0);   // the way hot air rises, in the jet's own directions

uniform vec3 tint : source_color;
uniform vec3 hot : source_color;

varying vec4 luck;

void vertex() {
	luck = COLOR;
	float start = luck.a * 0.12;
	float t = max(age - start, 0.0) * (0.75 + luck.b * 0.7);
	float gone = 1.0 - exp(-4.5 * t);
	float angle = (luck.r - 0.5) * 1.15;
	vec2 at = vec2(sin(angle), cos(angle)) * gone * (0.55 + luck.g * 0.95);
	at += up * t * t * 0.45;
	at.x += sin(t * 14.0 + luck.g * 40.0) * 0.02 * t;
	float size = (0.006 + 0.011 * luck.b) * clamp(1.0 - t * 1.05, 0.0, 1.0) * step(start, age);
	VERTEX = vec3(at + VERTEX.xy * size, 0.0);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = mix(tint * 2.4, hot * 3.0, 1.0 - r);
	ALPHA = smoothstep(1.0, 0.5, r);
}
