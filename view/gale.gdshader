shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Air twisted into a tube: hard-edged streaks that wind round it like the stripes on a drill, white in the
// middle and blue at the rim, tearing open as the gust dies down.

uniform float unit = 0.1;      // game units to the 3D world
uniform float len = 10.0;      // of the tube, in game units
uniform float front = 6.0;     // its radius at the front and at the back
uniform float back = 9.0;
uniform float nose = 6.0;      // over this length the front closes to a point
uniform float spin = 0.0;      // turns so far
uniform float twist = 0.02;    // turns per game unit
uniform float cover = 0.6;     // how much of it is streaks: 0 is nothing, 1 almost all
uniform float tail = 0.4;      // this share of it thins out toward the back
uniform float seed = 0.0;

varying float x;
varying float turn;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	x = UV.x * len;
	turn = UV.y * TAU;
	float r = mix(back, front, UV.x) * sqrt(clamp((len - x) / nose, 0.0, 1.0));
	r *= 1.0 + 0.10 * sin(turn * 2.0 + TAU * (x * twist - spin)) + 0.06 * sin(x * 0.31 + spin * 9.0);
	VERTEX = vec3(x, cos(turn) * r, sin(turn) * r) * unit;
}

void fragment() {
	float q = turn + TAU * (x * twist - spin);
	vec3 p = vec3(cos(q) * 2.6 + 20.0, sin(q) * 2.6 + 20.0, x * 0.045 + seed);
	float n = noise(p) * 0.62 + noise(p * vec3(2.3, 2.3, 1.7) + 7.7) * 0.38;
	float much = cover * smoothstep(0.0, max(tail, 0.01), UV.x) * smoothstep(1.0, 0.93, UV.x);
	float h = n - (1.0 - much * 0.62);
	float streak = smoothstep(0.0, 0.05, h + 0.22);
	float core = smoothstep(0.0, 0.06, h + 0.10);
	vec3 col = mix(vec3(0.42, 0.66, 0.98), vec3(0.97, 1.0, 1.0), core);
	float a = streak * mix(0.62, 0.96, core);
	if (!FRONT_FACING) {
		// The far side, seen through the near one.
		col = mix(vec3(0.34, 0.50, 0.86), vec3(0.72, 0.84, 1.0), core);
		a *= 0.55;
	}
	ALBEDO = col;
	ALPHA = a;
}
