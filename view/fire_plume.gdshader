shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A jet of fire that bursts out of the bottom edge of the quad, billows, and burns away.

uniform float age = 0.0;    // 0 to 1 over its whole life
uniform float seed = 0.0;
uniform float rise = 0.0;   // how far the heat bends it sideways

// Whole number arithmetic, so neighbouring cells agree exactly and leave no seams.
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 4096);
	uint h = q.x * 374761393u + q.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float size = 0.5;
	for (int i = 0; i < 4; i++) {
		total += noise(p) * size;
		p = p * 2.03 + 17.1;
		size *= 0.5;
	}
	return total;
}

vec3 fire(float heat) {
	vec3 c = mix(vec3(0.09, 0.03, 0.03), vec3(0.62, 0.04, 0.01), smoothstep(0.02, 0.22, heat));
	c = mix(c, vec3(1.55, 0.27, 0.015), smoothstep(0.18, 0.46, heat));
	c = mix(c, vec3(1.9, 0.78, 0.06), smoothstep(0.46, 0.82, heat));
	return mix(c, vec3(2.3, 1.75, 0.65), smoothstep(0.85, 1.25, heat));
}

void fragment() {
	float along = 1.0 - UV.y;
	float reach = 1.0 - pow(1.0 - clamp(age / 0.26, 0.0, 1.0), 3.0);
	float across = (UV.x * 2.0 - 1.0) - rise * along * along * (0.10 + 0.55 * age);
	// The fuel runs out from the root up.
	float spent = smoothstep(0.34, 1.0, age);
	float flow = 6.5 * (1.0 - exp(-2.6 * age));

	vec2 p = vec2(across * 2.1, along * 3.4 - flow) + seed;
	vec2 bend = vec2(fbm(p * 1.3 + 3.7), fbm(p * 1.3 + 9.2)) - 0.47;
	float n = fbm(p * 1.7 + bend * 2.4);

	float body_width = mix(0.13, 0.66, pow(along, 0.75)) * (1.0 + 0.25 * age);
	float side = 1.0 - abs(across + bend.x * 0.55 * along) / body_width;
	float tip = 1.0 - smoothstep(reach - 0.42, reach, along + bend.y * 0.35);
	float heat = min(side * 1.05, 0.85) * tip + (n - 0.47) * 2.3 * (0.35 + along * 0.75);
	heat += 0.30 * (1.0 - along) * (1.0 - spent);
	heat -= spent * (1.0 + 0.75 * (1.0 - along));
	heat *= smoothstep(-0.12, 0.12, side + 0.1);
	heat *= smoothstep(0.0, 0.05, along) * smoothstep(1.0, 0.86, along) * smoothstep(1.0, 0.85, abs(UV.x * 2.0 - 1.0));

	ALBEDO = fire(heat);
	ALPHA = smoothstep(0.02, 0.17, heat) * (1.0 - smoothstep(0.86, 1.0, age));
}
