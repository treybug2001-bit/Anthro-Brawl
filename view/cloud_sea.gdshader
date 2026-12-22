shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Soft cloud layer under the stage, fading out before its own edges.

uniform vec3 lit : source_color = vec3(0.96, 0.74, 0.62);
uniform vec3 shade : source_color = vec3(0.40, 0.36, 0.52);
uniform float seed = 0.0;
uniform float speed = 0.02;
uniform float deep = 1.0;   // the quad is this many times taller than the cloud bank, all of it below

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

// The texture already holds five octaves of seamless noise.
float fbm(vec2 p) {
	return textureLod(noise_tex, p * 0.19, 0.0).r;
}

void fragment() {
	vec2 uv = vec2(UV.x, UV.y * deep);
	vec2 p = uv * vec2(9.0, 3.4) + seed + vec2(TIME * speed, 0.0);
	float n = fbm(p);
	float top = 0.30 + 0.34 * fbm(vec2(p.x * 0.8, seed));
	float body = smoothstep(top - 0.03, top + 0.10, uv.y + (n - 0.5) * 0.42);
	float light = smoothstep(top + 0.42, top - 0.02, uv.y + (fbm(p * 1.7 + 4.0) - 0.5) * 0.5);
	ALBEDO = mix(shade, lit, light);
	ALPHA = body * smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x);
}
