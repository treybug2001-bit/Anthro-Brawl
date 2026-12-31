shader_type spatial;
render_mode unshaded, shadows_disabled;
// The screen over the way in: rays that turn behind the emblem, made of small lamps.

uniform float cheer = 0.0;

void fragment() {
	vec2 lamps = vec2(180.0, 96.0);
	vec2 q = (floor(UV * lamps) + 0.5) / lamps;
	vec2 d = (q - vec2(0.5, 0.45)) * vec2(1.87, 1.0);
	float rays = smoothstep(-0.25, 0.25, sin(atan(d.y, d.x) * 9.0 + TIME * 0.35));
	float r = length(d);
	vec3 c = mix(vec3(0.012, 0.10, 0.12), vec3(0.05, 0.36, 0.40), rays) * (1.15 - r * 0.9);
	float ring = smoothstep(0.05, 0.0, abs(fract(r * 1.4 - TIME * 0.35) - 0.5)) * 0.25;
	c += vec3(0.95, 0.60, 0.12) * (ring + cheer * (0.35 + 0.35 * sin(TIME * 22.0)));
	vec2 dot_ = fract(UV * lamps) - 0.5;
	float seen = clamp(1.0 - fwidth(UV.x * lamps.x) * 1.2, 0.0, 1.0);
	ALBEDO = c * mix(0.75, smoothstep(0.55, 0.25, length(dot_)) * 1.35, seen);
}
