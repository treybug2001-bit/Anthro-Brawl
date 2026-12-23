shader_type sky;
// A sky with a low sun or a moon, stars, and drifting cloud banks. Every stage sets its own colours.

uniform vec3 zenith : source_color = vec3(0.10, 0.27, 0.42);
uniform vec3 middle : source_color = vec3(0.33, 0.52, 0.60);
uniform vec3 horizon : source_color = vec3(0.97, 0.68, 0.42);
uniform vec3 below : source_color = vec3(0.36, 0.48, 0.54);
uniform vec3 sun_dir = vec3(0.45, 0.10, -0.88);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.80);
uniform vec3 sun_glow : source_color = vec3(1.0, 0.81, 0.58);
uniform float sun_light = 1.6;
uniform float sun_size = 0.0;    // extra degrees across
uniform float glow_light = 0.45;
uniform float moon = 0.0;        // 1 draws the marks of a moon on it
uniform float stars = 0.0;
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.93, 0.83);
uniform vec3 cloud_shade : source_color = vec3(0.701, 0.755, 0.786);
uniform float cover_most = 0.7;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

// The texture already holds five octaves of seamless noise.
float fbm(vec2 p) {
	return textureLod(noise_tex, p * 0.19, 0.0).r;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 c = mix(horizon, middle, smoothstep(0.0, 0.22, h));
	c = mix(c, zenith, smoothstep(0.15, 0.65, h));
	c = mix(c, below, smoothstep(0.0, -0.10, h));
	vec2 flat_dir = vec2(atan(d.x, -d.z), h);
	if (stars > 0.0) {
		vec2 g = flat_dir * 90.0;
		vec2 cell = floor(g);
		vec2 spot = 0.2 + 0.6 * vec2(hash(cell), hash(cell + 7.3));
		float big = hash(cell + 3.1);
		float dist = length(fract(g) - spot);
		float on = step(0.72, big) * smoothstep(0.02 + 0.10 * (big - 0.72), 0.0, dist);
		c += vec3(0.85, 0.90, 1.0) * on * stars * (0.7 + 0.3 * sin(TIME * (1.0 + big * 3.0) + big * 90.0)) * smoothstep(0.02, 0.25, h);
	}
	vec3 to_sun = normalize(sun_dir);
	float s = max(dot(d, to_sun), 0.0);
	c += sun_glow * pow(s, 14.0) * glow_light;
	float edge = cos(acos(0.9992) + radians(sun_size) * 0.5);
	float disc = smoothstep(edge - 0.0007, edge, s);
	vec3 face = sun_color * sun_light;
	if (moon > 0.0) {
		vec2 at = vec2(dot(d, normalize(cross(to_sun, vec3(0.0, 1.0, 0.0)))), d.y - to_sun.y) * 9.0;
		face *= 1.0 - moon * 0.38 * smoothstep(0.42, 0.62, fbm(at + 2.4));
		c = mix(c, vec3(0.0), disc);
	}
	c += face * disc;
	vec2 p = vec2(flat_dir.x * 3.2, h * 11.0);
	float bank = fbm(p + vec2(TIME * 0.006, 0.0));
	float cover = smoothstep(0.48, 0.80, bank) * smoothstep(0.42, 0.05, abs(h - 0.12));
	float lit = fbm(p + vec2(0.18, 0.35) + vec2(TIME * 0.006, 0.0));
	vec3 cloud = mix(cloud_lit, cloud_shade, smoothstep(0.35, 0.72, lit));
	c = mix(c, cloud, cover * cover_most);
	COLOR = c;
}
