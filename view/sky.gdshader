shader_type sky;
// Dusk sky with a low sun and drifting cloud banks.

uniform vec3 zenith : source_color = vec3(0.13, 0.20, 0.40);
uniform vec3 middle : source_color = vec3(0.36, 0.38, 0.58);
uniform vec3 horizon : source_color = vec3(0.93, 0.58, 0.38);
uniform vec3 below : source_color = vec3(0.42, 0.36, 0.50);
uniform vec3 sun_dir = vec3(0.45, 0.10, -0.88);

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

// The texture already holds five octaves of seamless noise.
float fbm(vec2 p) {
	return textureLod(noise_tex, p * 0.19, 0.0).r;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 c = mix(horizon, middle, smoothstep(0.0, 0.22, h));
	c = mix(c, zenith, smoothstep(0.15, 0.65, h));
	c = mix(c, below, smoothstep(0.0, -0.10, h));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += vec3(1.0, 0.62, 0.30) * pow(s, 14.0) * 0.45;
	c += vec3(1.0, 0.85, 0.60) * smoothstep(0.9985, 0.9992, s) * 1.6;
	vec2 p = vec2(atan(d.x, -d.z) * 3.2, h * 11.0);
	float bank = fbm(p + vec2(TIME * 0.006, 0.0));
	float cover = smoothstep(0.48, 0.80, bank) * smoothstep(0.42, 0.05, abs(h - 0.12));
	float lit = fbm(p + vec2(0.18, 0.35) + vec2(TIME * 0.006, 0.0));
	vec3 cloud = mix(vec3(0.99, 0.78, 0.62), vec3(0.50, 0.42, 0.56), smoothstep(0.35, 0.72, lit));
	c = mix(c, cloud, cover * 0.7);
	COLOR = c;
}
