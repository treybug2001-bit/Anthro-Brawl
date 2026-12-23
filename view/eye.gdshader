shader_type spatial;
// An eyeball. view/face.gd says where it looks and how wide its pupil is.
render_mode diffuse_lambert_wrap, specular_disabled, cull_back;

uniform vec3 iris : source_color = vec3(0.48, 0.29, 0.11);
uniform vec3 white : source_color = vec3(0.96, 0.95, 0.91);
uniform vec3 tint : source_color = vec3(1.0);
// Sizes as a share of the eyeball.
uniform float iris_size = 0.62;
uniform float pupil_size = 0.34;
// Which way it looks: toward his left, and up.
uniform vec2 look = vec2(0.0);
// 1 is tired or hurt: red at the edges.
uniform float strain = 0.0;

float disc(float d, float r) {
	float soft = max(fwidth(d), 0.001);
	return 1.0 - smoothstep(r - soft, r + soft, d);
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	vec2 p = at - look;
	float d = length(p);
	float turn = atan(p.y, p.x);
	vec3 c = white * mix(1.0, 0.72, smoothstep(0.45, 1.0, length(at)));
	c = mix(c, vec3(0.86, 0.34, 0.28), strain * 0.5 * smoothstep(0.5, 1.0, length(at)));
	float rays = 0.5 + 0.5 * sin(turn * 26.0 + 3.0 * sin(turn * 7.0));
	vec3 ring = iris * mix(0.55, 1.35, smoothstep(0.5, -0.5, p.y / iris_size)) * mix(0.84, 1.12, rays * smoothstep(pupil_size, iris_size, d));
	ring = mix(ring, iris * 0.22, smoothstep(iris_size * 0.80, iris_size, d));
	c = mix(c, ring, disc(d, iris_size));
	c = mix(c, vec3(0.012, 0.010, 0.012), disc(d, pupil_size));
	// Painted lights, so that he looks alive without a gloss on him.
	vec2 spot = at - look * 0.75;
	c = mix(c, vec3(1.0), disc(length(spot - vec2(-0.16, 0.22) * (iris_size / 0.62)), 0.115 * (iris_size / 0.62)));
	c = mix(c, vec3(1.0), 0.75 * disc(length(spot - vec2(0.17, -0.20) * (iris_size / 0.62)), 0.055 * (iris_size / 0.62)));
	ALBEDO = c * tint;
	ROUGHNESS = 1.0;
	// Bright enough to be read from far away.
	EMISSION = ALBEDO * 0.16;
}
