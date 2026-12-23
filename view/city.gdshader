shader_type spatial;
render_mode shadows_disabled;
// Tower blocks at night. Each block's colour says what it is made of and which windows it has: the windows
// themselves are worked out here, so a whole city costs next to nothing.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float light = 1.0;
varying vec3 at;
varying vec3 side;

void vertex() {
	at = VERTEX;
	side = NORMAL;
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	float block = floor(UV.x + 0.5);
	float flat_top = step(0.5, abs(side.y));
	float u = abs(side.x) > 0.5 ? at.z : at.x;
	vec2 size = vec2(0.55 + 0.35 * fract(block * 0.37), 0.62 + 0.25 * fract(block * 0.71));
	vec2 g = vec2(u, at.y) / size;
	vec2 cell = floor(g);
	vec2 q = fract(g);
	vec2 w = fwidth(g);
	vec2 open_ = vec2(0.16 + 0.16 * fract(block * 0.53), 0.24);
	vec2 a = smoothstep(open_ - w, open_ + w, q) * (1.0 - smoothstep(1.0 - open_ - w, 1.0 - open_ + w, q));
	float pane = a.x * a.y;
	// Far away the windows melt into an even shimmer instead of flickering.
	float blur = clamp(max(w.x, w.y) * 1.4 - 0.25, 0.0, 1.0);
	float floor_lit = step(0.80, hash(vec3(cell.y, block, 5.0)));
	float on = step(0.80 - 0.45 * floor_lit, hash(vec3(cell, block)));
	float kind = hash(vec3(cell.yx, block + 11.0)) * 0.35 + fract(block * 0.29) * 0.65;
	vec3 warm = mix(vec3(1.0, 0.62, 0.28), vec3(1.0, 0.82, 0.55), kind);
	vec3 tint = kind > 0.72 ? vec3(0.45, 0.80, 1.0) : warm;
	float shine = mix(pane * on, 0.13, blur) * (1.0 - flat_top);
	ALBEDO = COLOR.rgb * mix(1.0, 0.45, pane * (1.0 - blur) * (1.0 - flat_top));
	ROUGHNESS = 0.85;
	EMISSION = tint * shine * light * (0.55 + 0.45 * hash(vec3(cell, block + 3.0)));
}
