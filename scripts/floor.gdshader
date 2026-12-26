shader_type canvas_item;
uniform vec2 offset;
uniform vec2 size = vec2(640.0, 360.0);
uniform float rush : hint_range(0.0, 1.0) = 0.0;
uniform float ruins : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float terrain_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 w = floor(UV * size - size * 0.5 + offset);
	float broad = terrain_noise(w / 65.0);
	float detail = terrain_noise(w / 19.0);
	float ground = broad * 0.72 + detail * 0.28;
	float grain = hash(w);
	vec3 meadow = mix(vec3(0.19, 0.32, 0.17), vec3(0.35, 0.48, 0.23), ground);
	meadow += (grain - 0.5) * 0.045;
	// Irregular patches of exposed soil.
	float soil = 1.0 - smoothstep(0.24, 0.32, ground);
	vec3 earth = mix(vec3(0.32, 0.24, 0.15), vec3(0.43, 0.34, 0.21), detail);
	earth += (grain - 0.5) * 0.06;
	meadow = mix(meadow, earth, soil);
	// Pixel-sized grass blades, scattered in small clusters.
	vec2 patch = floor(w / 12.0);
	vec2 local = mod(w, 12.0);
	float seed = hash(patch);
	vec2 tuft = local - vec2(3.0 + floor(seed * 5.0), 5.0 + floor(hash(patch + 5.0) * 4.0));
	bool blade = (abs(tuft.x) < 1.0 && tuft.y >= -3.0 && tuft.y <= 0.0)
		|| (tuft.x == -2.0 && tuft.y >= -2.0 && tuft.y <= -1.0)
		|| (tuft.x == 2.0 && tuft.y == -2.0);
	if (seed > 0.36 && blade && soil < 0.5) {
		meadow = mix(meadow, vec3(0.43, 0.57, 0.27), 0.8);
	}
	// Small flowers and pebbles provide landmarks without a repeating grid.
	if (seed < 0.10 && soil < 0.5 && abs(tuft.x) <= 1.0 && abs(tuft.y + 2.0) <= 1.0) {
		meadow = (tuft.x == 0.0 && tuft.y == -2.0) ? vec3(0.95, 0.73, 0.28) : vec3(0.88, 0.82, 0.63);
	}
	if (seed > 0.88 && soil > 0.5 && abs(tuft.x) <= 2.0 && abs(tuft.y) <= 1.0) {
		meadow = vec3(0.48, 0.43, 0.33);
	}
	// Later floors gradually expose the tower's stonework.
	vec2 tiled = w + vec2(mod(floor(w.y / 32.0), 2.0) * 24.0, 0.0);
	vec2 cell = floor(tiled / vec2(48.0, 32.0));
	vec2 p = mod(tiled, vec2(48.0, 32.0));
	vec3 stone = mix(vec3(0.12, 0.12, 0.17), vec3(0.19, 0.18, 0.24), hash(cell));
	float edge = min(min(p.x, 47.0 - p.x), min(p.y, 31.0 - p.y));
	if (edge < 1.0) { stone *= 0.55; }
	else if (p.y < 3.0) { stone += 0.035; }
	stone += (grain - 0.5) * 0.025;
	float seam = (1.0 - step(1.0, edge)) * step(0.98 - rush * 0.02, hash(cell + floor(TIME * 3.0)));
	stone = mix(stone, vec3(0.32, 0.53, 0.55), seam * 0.6);
	vec3 col = mix(meadow, stone, ruins);
	// The grid is drawn in screen space so the curvature stays centered.
	vec2 p_grid = (UV - 0.5) * 2.0;
	float radius2 = dot(p_grid, p_grid);
	vec2 bent = p_grid * (1.0 + 0.32 * radius2);
	vec2 grid_pos = bent * (size.y / 2.0) / 22.0;
	vec2 cell_grid = floor(grid_pos);
	vec2 grid_dist = abs(fract(grid_pos + 0.5) - 0.5);
	float line_grid = 1.0 - smoothstep(0.035, 0.075, min(grid_dist.x, grid_dist.y));
	float tile_noise = hash(cell_grid);
	vec3 red_grid = mix(vec3(0.56, 0.12, 0.17), vec3(0.66, 0.17, 0.21), tile_noise);
	red_grid = mix(red_grid, vec3(0.83, 0.28, 0.31), line_grid * 0.85);
	float edge_dark = smoothstep(0.85, 1.95, radius2);
	red_grid *= 1.0 - edge_dark * 0.30;
	// Reveal the grid in square blocks during the transition.
	float block = hash(floor(UV * size / 24.0));
	float reveal = smoothstep(block * 0.55, block * 0.55 + 0.45, glitch_amount);
	col = mix(col, red_grid, reveal);
	COLOR = vec4(col, 1.0);
}
