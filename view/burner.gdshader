shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Fire that streams off a body: up along the quad, from a round front around the fighter to ragged tongues behind.

uniform float time = 0.0;
uniform float heat = 0.0;   // 0 is out, 1 is a full blaze
uniform float comet = 0.0;  // 0 licks up around someone standing, 1 streams off someone flying
uniform float veil = 1.0;   // how much it covers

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

vec3 fire(float h) {
	vec3 c = mix(vec3(0.30, 0.02, 0.01), vec3(0.95, 0.09, 0.01), smoothstep(0.02, 0.22, h));
	c = mix(c, vec3(1.65, 0.36, 0.02), smoothstep(0.18, 0.46, h));
	c = mix(c, vec3(2.0, 0.92, 0.10), smoothstep(0.46, 0.80, h));
	return mix(c, vec3(2.4, 2.0, 0.95), smoothstep(0.82, 1.15, h));
}

void fragment() {
	float along = 1.0 - UV.y;
	float across = UV.x * 2.0 - 1.0;
	float speed = mix(1.5, 3.6, comet);
	vec2 p = vec2(across * 2.2, along * mix(3.0, 2.2, comet) - time * speed) + 31.0;
	vec2 bend = vec2(fbm(p * 1.2 + 3.7), fbm(p * 1.2 + 9.2)) - 0.47;
	float n = fbm(p * 1.8 + bend * 2.0);
	// Round at the front, widest around the body, then drawn out to a tail.
	float front = mix(0.10, 0.05, comet);
	float wide = mix(0.30, 0.22, comet);
	float body = smoothstep(front - 0.06, wide, along) * (1.0 - smoothstep(wide + 0.05, 1.0, along + bend.y * 0.3) * mix(0.75, 0.88, comet));
	float half_ = mix(0.72, 0.62, comet) * sqrt(max(body, 0.0)) + 0.001;
	float side = 1.0 - abs(across + bend.x * (0.25 + along * 0.6)) / half_;
	float h = min(side, 0.58) + (n - 0.47) * (1.2 + along * 1.6);
	h -= smoothstep(0.35, 1.0, along) * mix(0.75, 0.55, comet);
	h = h * (0.55 + 0.75 * heat) - (1.0 - heat) * 0.42;
	h *= smoothstep(0.0, 0.06, along) * smoothstep(1.0, 0.88, along) * smoothstep(1.0, 0.86, abs(across));
	ALBEDO = fire(h);
	ALPHA = smoothstep(0.02, 0.20, h) * veil;
}
