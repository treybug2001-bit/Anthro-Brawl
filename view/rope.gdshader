shader_type spatial;
// A rope between two posts. Somebody leans into it where the fight is, and pushes it out to one side.

uniform vec3 tint : source_color = vec3(1.0);
uniform float push = 0.0;
// 1 when nobody holds it: then it swings in one bow from post to post.
uniform float loose = 0.0;
// Where the posts stand, and how much of the rope lies flat against him.
uniform float front = 0.93;
uniform float back = -5.75;
uniform float flat_front = 0.42;
uniform float flat_back = -0.60;
varying float along;

void vertex() {
	along = VERTEX.z;
	float t = min(clamp((front - VERTEX.z) / (front - flat_front), 0.0, 1.0), clamp((VERTEX.z - back) / (flat_back - back), 0.0, 1.0));
	float whole = sin(3.14159 * (VERTEX.z - back) / (front - back));
	VERTEX.x += push * mix(t, whole, loose);
	VERTEX.y -= 0.035 * whole;
}

void fragment() {
	ALBEDO = tint * (0.90 + 0.10 * sin(along * 60.0 + UV.x * 6.28318));
	ROUGHNESS = 0.62;
	SPECULAR = 0.3;
}
