shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// What a screen shows on top of its picture. It shines by itself, however dark the hall is.

void fragment() {
	ALBEDO = COLOR.rgb * 0.82;
}
