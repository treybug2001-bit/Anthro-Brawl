shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Smoke, violet unless told otherwise, painted like the clouds behind the stage: a white flash first, then soft billows
// that swell, roll upward and thin out one after another.

uniform float age = 0.0;
uniform float seed = 0.0;
uniform float flash = 1.0;
uniform vec3 dark = vec3(0.055, 0.03, 0.12);
uniform vec3 middle = vec3(0.24, 0.13, 0.42);
uniform vec3 bright = vec3(0.58, 0.42, 0.84);

const int PUFFS = 22;

float hash(float n) {
	n = fract(n * 0.1031);
	n *= n + 33.33;
	n *= n + n;
	return fract(n);
}

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float grow = 1.0 - pow(1.0 - min(age * 1.5, 1.0), 3.0);
	// Ragged edges: the picture is stirred a little before the puffs are laid on it.
	vec2 stir = p * 5.0 + vec2(seed + 40.0, 60.0 - age * 3.0);
	vec2 warp = vec2(noise(stir), noise(stir + 31.7)) - 0.5;
	stir = stir * 2.3 + 11.0;
	warp += (vec2(noise(stir), noise(stir + 17.3)) - 0.5) * 0.55;
	vec2 w = p + warp * (0.12 + 0.20 * age);
	vec3 col = vec3(0.05, 0.03, 0.10);
	float cover = 0.0;
	for (int i = 0; i < PUFFS; i++) {
		float n = float(i);
		float h = hash(n + seed * 13.0);
		float g = hash(n * 3.7 + 5.0 + seed * 7.0);
		// The outer ones come first, so the middle of the cloud lies on top.
		float out_ = sqrt(1.0 - (n + 0.5) / float(PUFFS));
		float turn = n * 2.399963 + seed + (h - 0.5) * 0.8;
		vec2 at = vec2(cos(turn), sin(turn)) * out_ * (0.14 + 0.44 * grow) + vec2(0.0, age * age * 0.26 * (0.4 + g));
		float left = 1.0 - smoothstep(0.25 + 0.35 * h, 0.66 + 0.34 * g, age);
		float size = mix(0.20, 0.36, g) * (0.45 + 0.55 * grow) * (0.55 + 0.45 * left);
		vec2 off = (w - at) / size;
		float inside = 1.0 - length(off);
		float a = smoothstep(0.0, 0.38, inside) * left;
		float lit = clamp(dot(off, vec2(-0.35, 0.94)) * 0.62 + 0.42 + (h - 0.5) * 0.25, 0.0, 1.0);
		vec3 body = mix(dark, middle, smoothstep(0.10, 0.60, lit));
		body = mix(body, bright, smoothstep(0.58, 1.0, lit));
		col = mix(col, body, a);
		cover = cover + a * (1.0 - cover);
	}
	float r = length(p);
	float white = flash * (1.0 - smoothstep(0.03, 0.17, age)) * smoothstep(0.80, 0.30, r + age * 2.0);
	ALBEDO = mix(col, vec3(1.0, 0.95, 1.0) * 1.4, white);
	ALPHA = max(cover * 0.96, white);
}
