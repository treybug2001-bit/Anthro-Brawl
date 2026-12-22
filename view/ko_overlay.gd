extends ColorRect
## Darkens the edges of the screen in red, with streaks racing toward the hit,
## while a hit that will probably KO plays out. Decoration only.

const CODE := "
shader_type canvas_item;
uniform float strength = 0.0;
uniform vec2 center = vec2(0.5);
uniform float aspect = 1.78;
uniform float seed = 0.0;

float noise(float n) { return fract(sin(n * 91.7 + seed * 17.3) * 43758.5); }

void fragment() {
	vec2 d = (UV - center) * vec2(aspect, 1.0);
	float r = length(d);
	float edge = smoothstep(0.16, 0.85, r);
	float turn = (atan(d.y, d.x) / 6.28319 + 0.5) * 90.0;
	float n = noise(floor(turn));
	float across = 1.0 - abs(fract(turn) - 0.5) * 2.0;
	float start = 0.34 + 0.4 * noise(floor(turn) + 200.0);
	float streak = step(0.55, n) * smoothstep(0.2, 0.8, across) * smoothstep(start, start + 0.25, r);
	vec3 col = mix(vec3(0.42, 0.0, 0.03), vec3(1.0, 0.16, 0.10), streak);
	COLOR = vec4(col, strength * max(edge * 0.82, streak * 0.75));
}
"

var main


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = CODE
	material = ShaderMaterial.new()
	material.shader = shader
	visible = false


func _process(_delta: float) -> void:
	visible = main.ko_focus > 0.01
	if not visible:
		return
	material.set_shader_parameter("strength", main.ko_focus)
	material.set_shader_parameter("center", main.to_screen(main.ko_spot.x, main.ko_spot.y) / size)
	material.set_shader_parameter("aspect", size.x / size.y)
	material.set_shader_parameter("seed", float(Engine.get_physics_frames() / 4 % 97))
