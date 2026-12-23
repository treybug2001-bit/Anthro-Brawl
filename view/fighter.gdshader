shader_type spatial;
// Matte skin for the fighters. The colours and the fine relief are painted by art/blender/skin.py.
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.95;
uniform float metal = 0.0;
// 0 takes every highlight away.
uniform float shine = 0.0;
// How high white is above black in the relief, in metres.
uniform float height = 0.010;
uniform vec3 glow : source_color = vec3(0.0);
// How much of its own colour it shows in the dark.
uniform float own_light = 0.0;

void fragment() {
	ALBEDO = texture(skin, UV).rgb * tint;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = shine;
	EMISSION = glow + ALBEDO * own_light;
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
