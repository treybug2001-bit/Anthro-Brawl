shader_type spatial;
render_mode shadows_disabled;
// A hot spring seen at a flat angle: milky green water with slow ripples that catch the sky.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.20, 0.55, 0.56);
uniform vec3 milky : source_color = vec3(0.62, 0.86, 0.82);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float waves(vec2 p) {
	return texture(noise_tex, p * 0.16 + vec2(TIME * 0.010, TIME * 0.006)).r + texture(noise_tex, p * 0.21 - vec2(TIME * 0.008, -TIME * 0.011)).r;
}

void fragment() {
	vec2 e = vec2(0.05, 0.0);
	float w = waves(at.xz);
	vec2 slope = vec2(waves(at.xz + e.xy) - w, waves(at.xz + e.yx) - w) / e.x;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x * 0.16, 1.0, -slope.y * 0.16)), 0.0)).xyz);
	ALBEDO = mix(deep, milky, smoothstep(0.75, 1.25, w));
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
