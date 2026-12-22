shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.35, 0.68, 1.0);
// 1 on the frame a hit is blocked, fading out.
uniform float flash = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(tint, vec3(1.0), clamp(rim * 0.6 + flash * 0.7, 0.0, 1.0));
	ALPHA = clamp(0.20 + rim * 0.75 + flash * 0.35, 0.0, 0.95);
}
