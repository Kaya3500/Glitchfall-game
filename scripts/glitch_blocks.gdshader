shader_type canvas_item;
uniform vec2 viewport_size = vec2(640.0, 360.0);
uniform float strength = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.31, 289.17))) * 43758.5453);
}

void fragment() {
	float frame = floor(TIME * 14.0);
	vec2 pixel = UV * viewport_size;
	vec2 cell = floor(pixel / 12.0);
	float n = hash(cell + vec2(frame * 7.0, frame));
	float active = step(1.0 - strength * 0.32, n);
	vec2 local = fract(pixel / 12.0);
	float inset = step(0.08, local.x) * step(local.x, 0.92)
		* step(0.08, local.y) * step(local.y, 0.92);
	vec3 tint = mix(vec3(0.95, 0.18, 0.23), vec3(1.0, 0.59, 0.53), hash(cell + frame));
	COLOR = vec4(tint, active * inset * strength * 0.78);
}
