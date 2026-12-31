shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A beam of light in the haze of a hall. UV.y is 1 at the lamp and 0 at its end, UV.x says how it wanders, 0 stands still.

uniform float cheer = 0.0;
varying float along;

void vertex() {
	along = 1.0 - UV.y;
	VERTEX.x += step(0.5, UV.x) * sin(TIME * 0.42 + UV.x * 5.0) * 6.5 * along;
	VERTEX.z += step(0.5, UV.x) * cos(TIME * 0.31 + UV.x * 3.0) * 1.5 * along;
}

void fragment() {
	float side = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	ALBEDO = COLOR.rgb * pow(side, 2.2) * pow(clamp(1.0 - along, 0.0, 1.0), 1.3) * (0.085 + 0.05 * cheer);
}
