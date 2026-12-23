shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never, specular_disabled;
// Falling water: streaks that run down, torn open at the edges and further down.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.80, 0.92, 0.95);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fine = texture(noise_tex, vec2(at.x * 0.62, at.y * 0.050 + TIME * 0.30)).r;
	float wide = texture(noise_tex, vec2(at.x * 0.21 + 0.4, at.y * 0.028 + TIME * 0.21)).r;
	float n = fine * 0.6 + wide * 0.4;
	float side = min(UV.x, 1.0 - UV.x) * 2.0;
	ALBEDO = mix(color * vec3(0.45, 0.66, 0.74), vec3(1.0), smoothstep(0.38, 0.64, n));
	ALPHA = clamp(smoothstep(0.0, 0.32, side + (n - 0.5) * 0.7) * (0.62 + 0.6 * smoothstep(0.35, 0.65, n)), 0.0, 1.0);
	ROUGHNESS = 0.6;
}
