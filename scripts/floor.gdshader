shader_type canvas_item;
uniform vec2 offset;
uniform vec2 size = vec2(640.0, 360.0);
uniform float rush : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 w = UV * size - size * 0.5 + offset;
	float band = floor(w.y / 12.0);
	float tick = floor(TIME * 6.0);
	float jump = step(0.94 - 0.10 * rush, hash(vec2(band, tick)));
	w.x += jump * floor((hash(vec2(tick, band)) - 0.5) * 6.0) * (3.0 + 2.0 * rush);
	vec2 cell = floor(w / 48.0);
	vec2 f = mod(w, 48.0);
	float line = max(step(f.x, 1.0), step(f.y, 1.0));
	line *= 1.0 - step(0.93, hash(cell + floor(TIME * 1.5))) * step(12.0, f.x + f.y) * 0.85;
	vec3 base = mix(vec3(0.110, 0.085, 0.165), vec3(0.160, 0.060, 0.105), rush);
	vec3 grid = mix(vec3(0.25, 0.17, 0.43), vec3(0.65, 0.13, 0.24), rush);
	vec3 col = mix(base, grid, line);
	col *= 1.0 - 0.10 * rush * step(2.0, mod(UV.y * size.y + TIME * 20.0, 4.0));
	col = mix(col, col * 0.78, smoothstep(0.35, 0.75, distance(UV, vec2(0.5))));
	COLOR = vec4(col, 1.0);
}
