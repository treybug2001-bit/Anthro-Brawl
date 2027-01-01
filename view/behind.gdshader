shader_type canvas_item;
// The fight behind the menus: out of focus and darker, so that it moves but does not ask to be read.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
// How dark, 0 to 1, and how far out of focus, in parts of the screen's height.
uniform float dark = 0.16;
uniform float soft = 0.011;
const vec3 NIGHT = vec3(0.05, 0.05, 0.11);

void fragment() {
	vec2 far = soft * vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0);
	// The smaller pictures of the screen are soft already, so a few looks around are enough.
	float level = log2(max(soft / SCREEN_PIXEL_SIZE.y * 0.55, 1.0));
	vec3 sum = textureLod(screen, SCREEN_UV, level).rgb * 1.4;
	float much = 1.4;
	for (int i = 0; i < 16; i++) {
		float around = float(i) * 2.39996;
		float out_ = sqrt((float(i) + 0.5) / 16.0);
		float w = exp(-out_ * out_ * 1.6);
		sum += textureLod(screen, SCREEN_UV + vec2(cos(around), sin(around)) * out_ * far, level).rgb * w;
		much += w;
	}
	COLOR = vec4(mix(sum / much, NIGHT, dark), 1.0);
}
