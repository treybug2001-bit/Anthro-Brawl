shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Steam off hot water: soft wisps that rise, spread and thin out.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(1.0);
uniform float seed = 0.0;
uniform float most = 0.55;

void fragment() {
	float up = 1.0 - UV.y;
	vec2 p = UV * vec2(0.22, 0.16) + vec2(seed * 0.137, seed * 0.071 + TIME * 0.022);
	p.x += 0.03 * sin(up * 5.0 + TIME * 0.5 + seed);
	float n = textureLod(noise_tex, p, 0.0).r * 0.65 + textureLod(noise_tex, p * 2.3 + vec2(0.3, TIME * 0.018), 0.0).r * 0.35;
	float wide = 0.20 + 0.28 * up;
	float side = smoothstep(wide, wide * 0.25, abs(UV.x - 0.5));
	ALBEDO = color;
	ALPHA = most * smoothstep(0.40, 0.74, n) * side * smoothstep(0.0, 0.10, up) * smoothstep(1.0, 0.35, up);
}
