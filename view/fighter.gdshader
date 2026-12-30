shader_type spatial;
// Matte skin for the fighters. The colours and the fine relief are painted by art/blender/skin.py.
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rough = 0.95;
uniform float metal = 0.0;
// 0 takes every highlight away.
uniform float shine = 0.0;
// How high white is above black in the relief, in metres.
uniform float height = 0.010;
uniform vec3 glow : source_color = vec3(0.0);
// How much of its own colour it shows in the dark.
uniform float own_light = 0.0;
// A soft light along whatever faces up and away from the camera. It cuts the fighters out of the stage behind them, dark ones most.
uniform float edge_light = 1.0;
uniform vec3 edge_color : source_color = vec3(1.0, 0.98, 0.94);
// How much of its colour a fighter keeps in the shade, on every stage.
uniform float shade_light = 0.10;

void fragment() {
	ALBEDO = texture(skin, UV).rgb;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = shine;
	// NORMAL is still the smooth one here: the relief would tear this light to pieces.
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.8) * smoothstep(-0.35, 0.75, NORMAL.y) * edge_light;
	// It takes on most of the colour below it, so that brown lights up brown and not grey. What is truly black stays black.
	float bright = max(max(ALBEDO.r, ALBEDO.g), max(ALBEDO.b, 0.02));
	edge *= mix(0.2, 1.0, smoothstep(0.018, 0.042, bright));
	EMISSION = glow + ALBEDO * (own_light + shade_light) + mix(edge_color, ALBEDO / bright, 0.62) * edge * (0.44 - 0.18 * bright);
	// The surface leans the way its relief climbs from one pixel to the next. It needs no tangents,
	// and is right in a mirror too.
	float here = texture(relief, UV).r;
	float right = texture(relief, UV + dFdx(UV)).r - here;
	float up = texture(relief, UV + dFdy(UV)).r - here;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 rx = cross(py, NORMAL);
	vec3 ry = cross(NORMAL, px);
	float area = dot(px, rx);
	vec3 climb = sign(area) * (right * rx + up * ry) * height;
	NORMAL = normalize(abs(area) * NORMAL - climb);
}
