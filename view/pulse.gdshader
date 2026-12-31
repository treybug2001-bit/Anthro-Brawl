shader_type spatial;
render_mode unshaded, shadows_disabled;
// The line on a heart monitor: a bright spot runs along it and leaves a tail that fades.

uniform float speed = 5.2;
uniform float apart = 8.6;
varying float along;

void vertex() {
	along = VERTEX.x;
}

void fragment() {
	float behind = fract((TIME * speed - along) / apart);
	float tail = pow(1.0 - behind, 5.0);
	ALBEDO = COLOR.rgb * (0.20 + 2.2 * tail);
}
