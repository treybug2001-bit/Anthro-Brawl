shader_type spatial;
render_mode unshaded, shadows_disabled;
// People in the dark of a hall. They hop in place, higher the more there is to cheer about, and patches of light wander
// over them. White cloth takes the colour that belongs to the seat.

uniform float cheer = 0.0;
// For placards: when they go up and down stands in the model instead of in the seat.
uniform float held = 0.0;
varying vec3 at;
varying vec3 shirt;
varying vec3 up;

void vertex() {
	float when = held > 0.5 ? UV.x : INSTANCE_CUSTOM.a;
	shirt = held > 0.5 ? vec3(1.0) : INSTANCE_CUSTOM.rgb;
	float t = TIME * (3.4 + when * 1.6) + when * 40.0;
	VERTEX.y += abs(sin(t)) * (0.03 + cheer * (0.16 + 0.26 * fract(when * 7.0)));
	VERTEX.x += sin(t * 0.5 + 1.0) * 0.035 * max(VERTEX.y, 0.0) * (1.0 - held);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float patch(vec2 middle, float wide) {
	return smoothstep(wide, wide * 0.25, length((at.xy - middle) * vec2(1.0, 1.5)));
}

void fragment() {
	vec3 c = COLOR.rgb * mix(vec3(1.0), shirt, step(0.93, min(COLOR.r, min(COLOR.g, COLOR.b))));
	float lit = 0.35 + 0.65 * smoothstep(-0.4, 1.0, dot(up, normalize(vec3(0.0, 0.8, 0.6))));
	vec3 light = vec3(0.036, 0.034, 0.052) + cheer * vec3(0.060, 0.052, 0.042);
	light += vec3(1.0, 0.78, 0.46) * 0.26 * patch(vec2(17.0 * sin(TIME * 0.31), 1.8 + sin(TIME * 0.47)), 6.0);
	light += vec3(0.35, 0.86, 0.92) * 0.22 * patch(vec2(19.0 * sin(TIME * 0.23 + 2.4), 2.2 + sin(TIME * 0.39 + 1.0)), 6.5);
	light += vec3(1.0, 0.45, 0.40) * 0.20 * patch(vec2(21.0 * sin(TIME * 0.27 + 4.4), 2.0), 5.5);
	ALBEDO = c * light * lit;
}
