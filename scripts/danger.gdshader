shader_type canvas_item;
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 d = abs(UV - vec2(0.5)) * 2.0;
	float edge = smoothstep(0.68, 1.05, max(d.x, d.y));
	float pulse = 0.75 + 0.25 * sin(TIME * 4.0);
	COLOR = vec4(0.9, 0.05, 0.15, edge * strength * pulse);
}
