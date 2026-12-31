shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A jet of fire that bursts out of the bottom edge of the quad, billows, and burns away. Drawn in flat colours with an
// inked edge.

uniform float age = 0.0;    // 0 to 1 over its whole life
uniform float seed = 0.0;
uniform float life = 58.0;  // that life in frames, for what must not take longer in a longer one
uniform float rise = 0.0;   // how far the heat bends it sideways
uniform vec3 ink : source_color;
uniform vec3 tint : source_color;
uniform vec3 hot : source_color;

// Whole number arithmetic, so neighbouring cells agree exactly and leave no seams.
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 4096);
	uint h = q.x * 374761393u + q.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float size = 0.5;
	for (int i = 0; i < 4; i++) {
		total += noise(p) * size;
		p = p * 2.03 + 17.1;
		size *= 0.5;
	}
	return total;
}

// How far heat is above this line, with an edge as sharp as the screen allows.
float over(float heat, float line, float soft) {
	return smoothstep(line - soft, line + soft, heat);
}

void fragment() {
	float along = 1.0 - UV.y;
	float frame = age * life;
	// All of it is there within a few frames: it is a blast before it is a fire.
	float reach = 1.0 - pow(1.0 - clamp((frame + 2.0) / 5.0, 0.0, 1.0), 3.0);
	float blast = 1.0 - smoothstep(3.0, 17.0, frame);
	float across = (UV.x * 2.0 - 1.0) - rise * along * along * (0.10 + 0.55 * age);
	// The fuel runs out from the root up.
	float spent = smoothstep(0.34, 1.0, age);
	float flow = 6.5 * (1.0 - exp(-2.6 * age));

	vec2 p = vec2(across * 2.1, along * 3.4 - flow) + seed;
	vec2 bend = vec2(fbm(p * 1.3 + 3.7), fbm(p * 1.3 + 9.2)) - 0.47;
	float n = fbm(p * 1.7 + bend * 2.4);

	float body_width = mix(0.13, 0.66, pow(along, 0.75)) * (1.0 + 0.25 * age);
	float side = 1.0 - abs(across + bend.x * 0.55 * along) / body_width;
	float tip = 1.0 - smoothstep(reach - 0.42, reach, along + bend.y * 0.35);
	float heat = min(side * 1.05, 0.85) * tip + (n - 0.47) * 2.3 * (0.35 + along * 0.75);
	heat += 0.30 * (1.0 - along) * (1.0 - spent);
	heat -= spent * (1.0 + 0.75 * (1.0 - along));
	heat *= smoothstep(-0.12, 0.12, side + 0.1);
	heat *= smoothstep(0.0, 0.05, along) * smoothstep(1.0, 0.86, along) * smoothstep(1.0, 0.85, abs(UV.x * 2.0 - 1.0));

	heat += 0.55 * blast * tip * smoothstep(-0.1, 0.35, side);

	float soft = clamp(fwidth(heat), 0.008, 0.05);
	// The edge is as thick as a stroke of the pen wherever the fire ends, however slowly it cools there.
	float pen = length(vec2(dFdx(heat), dFdy(heat))) * VIEWPORT_SIZE.y * 0.0055 * (1.0 - 0.5 * spent);
	float line = 0.03 + clamp(pen, 0.02, 0.16);
	vec3 c = mix(ink, tint * tint * 0.75, over(heat, line, min(soft, line * 0.4)));
	c = mix(c, tint * 1.25, over(heat, max(0.30, line + 0.05), soft));
	c = mix(c, hot * 1.55, over(heat, 0.68, soft));
	ALBEDO = mix(c, vec3(2.4), over(heat, 1.06, soft));
	ALPHA = over(heat, 0.03, min(soft, 0.03)) * (1.0 - smoothstep(0.86, 1.0, age));
}
