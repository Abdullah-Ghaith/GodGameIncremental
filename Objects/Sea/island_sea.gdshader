shader_type canvas_item;
// The skill tree's sea, but the land comes from a map of cells
// (land_map: one pixel per cell, 0 = sea, 1 = land) and it scrolls.

uniform sampler2D land_map : filter_linear, repeat_disable;
uniform sampler2D field_map : filter_nearest, repeat_disable;   // colour = what uses the land, alpha = who. 0 = nobody
uniform float cell_size = 16.0;                  // must match the TileSet
uniform vec2 view_size = vec2(640.0, 360.0);     // filled in by sea.gd
uniform vec2 camera = vec2(0.0);                 // filled in by sea.gd
uniform vec2 ripple_at = vec2(0.0);              // filled in by sea.gd
uniform float ripple : hint_range(0.0, 1.0) = 1.0;

uniform float anim_fps = 10.0;                   // stepped, looks hand-animated
uniform float drift_speed = 0.02;
uniform float ripple_speed = 0.25;
uniform float glint_amount : hint_range(0.0, 1.0) = 0.12;
uniform float dither : hint_range(0.0, 1.0) = 0.5;   // 0 = hard edges between shades

group_uniforms land;
uniform float coast_wobble : hint_range(0.0, 1.0) = 0.55;   // in cells
uniform float beach : hint_range(0.0, 0.5) = 0.2;
uniform vec4 sand : source_color = vec4(0.906, 0.788, 0.545, 1.0);
uniform vec4 sand_wet : source_color = vec4(0.710, 0.565, 0.384, 1.0);
uniform vec4 grass : source_color = vec4(0.420, 0.612, 0.290, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.231, 0.443, 0.282, 1.0);

group_uniforms fields;
uniform float field_wobble : hint_range(0.0, 1.0) = 0.25;   // in cells
uniform float furrow_gap = 3.0;                             // pixels between furrows
uniform float furrow_shade : hint_range(0.0, 1.0) = 0.85;   // lower = darker furrows

group_uniforms palette;
uniform vec4 bg_color : source_color = vec4(0.039, 0.165, 0.263, 1.0);  // deepest
uniform vec4 c1 : source_color = vec4(0.055, 0.239, 0.345, 1.0);
uniform vec4 c2 : source_color = vec4(0.071, 0.337, 0.435, 1.0);
uniform vec4 c3 : source_color = vec4(0.110, 0.471, 0.533, 1.0);
uniform vec4 c4 : source_color = vec4(0.184, 0.651, 0.627, 1.0);
uniform vec4 c5 : source_color = vec4(0.498, 0.847, 0.769, 1.0);
uniform vec4 c6 : source_color = vec4(0.957, 0.914, 0.757, 1.0);        // foam

// Random 0-1 per grid cell.
float rand(vec2 cell) {
	uvec2 q = uvec2(ivec2(floor(cell)) + 4000) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 16u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) / 4294967295.0;
}

vec2 slope(vec2 cell) {
	float a = rand(cell) * TAU;
	return vec2(cos(a), sin(a));
}

// Checker-like 4x4 pattern, -0.5 to 0.5. Decides which pixels switch shade first.
float bayer(vec2 px) {
	const float pattern[16] = float[](
		0.0, 8.0, 2.0, 10.0,
		12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0,
		15.0, 7.0, 13.0, 5.0);
	ivec2 p = ivec2(mod(px, 4.0));
	return (pattern[p.y * 4 + p.x] + 0.5) / 16.0 - 0.5;
}

// Smooth blobs, 0-1.
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(slope(i), f);
	float b = dot(slope(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(slope(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(slope(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return clamp(mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 0.8 + 0.5, 0.0, 1.0);
}

// Blobs with smaller blobs on top.
float fbm(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.0 + 17.0) * 0.28 + noise(p * 4.0 + 31.0) * 0.12;
}

// How much land is at this spot, 0-1. The coast is where it crosses 0.5.
float land_at(vec2 cell) {
	return textureLod(land_map, cell / vec2(textureSize(land_map, 0)) + 0.5, 0.0).r;
}

// Who uses the land here, and what it looks like.
vec4 field_at(vec2 cell) {
	return textureLod(field_map, cell / vec2(textureSize(field_map, 0)) + 0.5, 0.0);
}

// The same, averaged over a wide area: high near land, 0 far out.
float shelf_at(vec2 cell) {
	float sum = land_at(cell);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * TAU / 8.0;
		vec2 dir = vec2(cos(a), sin(a));
		sum += land_at(cell + dir * 1.2) + land_at(cell + dir * 2.4);
	}
	return sum / 17.0;
}

void fragment() {
	float t = floor(TIME * anim_fps) / anim_fps;
	vec2 px = floor(UV * view_size) + floor(camera);   // world pixels
	vec2 uv = px / 270.0;
	vec2 sea = uv * vec2(1.0, 2.0);   // squashed, as if seen at an angle

	// 1. Land. Noise bends the coast so the cells don't show.
	vec2 cell = px / cell_size;
	vec2 bend = vec2(noise(cell * 0.7), noise(cell * 0.7 + 50.0)) - 0.5;
	bend += (vec2(noise(cell * 2.1 + 90.0), noise(cell * 2.1 + 130.0)) - 0.5) * 0.4;
	vec2 bent = cell + bend * coast_wobble * 2.0;
	float land = land_at(bent) - 0.5;
	float shelf = smoothstep(0.0, 0.5, shelf_at(bent));

	// 2. Depth: cloudy noise, slow cloud shadows, and shallows near land.
	float depth = fbm(sea * 2.0 + vec2(t * drift_speed, noise(sea * 3.0 + t * 0.1) * 0.25));
	float shadow = smoothstep(0.5, 0.62, fbm(sea * 0.8 + vec2(-t * drift_speed * 2.0, 40.0)));
	float level = (depth - 0.25) * 6.5 - shadow * 0.8;
	level = mix(level, 4.7, shelf);

	// 3. Cut it into flat bands. This is what makes it read as pixel art.
	float dots = bayer(px) * dither;
	int band = clamp(int(floor(level + dots)), 0, 3 + int(shelf * 2.0));

	// 4. Ripple lines: wherever two moving noises are nearly equal.
	vec2 rp = sea * vec2(3.85, 7.0);
	float r1 = noise(rp + vec2(t * ripple_speed, t * ripple_speed * 0.4));
	float r2 = noise(rp * 1.3 + vec2(-t * ripple_speed * 0.8, 7.0));
	if (abs(r1 - r2) < 0.045 && noise(sea * 2.2 + vec2(t * 0.05, 90.0)) > 0.5) {
		band += 1;
	}

	// 5. Rings that spread out when villages merge.
	float d = length((px - ripple_at) * vec2(1.0, 1.4)) / 270.0;
	for (int k = 0; k < 3; k++) {
		float r = ripple * 1.1 - float(k) * 0.08;
		if (ripple < 1.0 && r > 0.0 && abs(d - r) < 0.011 * (1.0 - ripple * 0.5)) {
			band = min(band + (ripple < 0.6 ? 2 : 1), 5);
		}
	}

	// 6. Sun glints: one short dash per grid cell that grows and shrinks.
	vec2 grid = vec2(13.0, 7.0);
	vec2 spot = floor(px / grid);
	float clock = rand(spot + 200.0) * 13.0 + t * 0.35;
	float turn = floor(clock);
	if (rand(spot + turn * 31.0) < glint_amount * (0.4 + float(min(band, 3)) * 0.4)) {
		vec2 at = floor(vec2(rand(spot + turn + 300.0) * 7.0, rand(spot + turn + 400.0) * 5.0)) + vec2(3.0, 1.0);
		vec2 q = px - spot * grid - at;
		if (q.y == 0.0 && abs(q.x) < floor(sin(fract(clock) * PI) * 3.5)) {
			band = 6;
		}
	}

	vec4 pal[7] = vec4[](bg_color, c1, c2, c3, c4, c5, c6);
	vec3 col = pal[clamp(band, 0, 6)].rgb;

	// 7. Foam, wet sand, sand, grass.
	float surf = 0.1 + 0.06 * sin(t * 1.4 + noise(uv * 6.0) * 9.0);
	if (land > -surf) {
		col = c6.rgb;   // foam, breathing in and out
	}
	if (land > 0.0) {
		col = land < 0.08 ? sand_wet.rgb : sand.rgb;
	}
	float green = land - beach + dots * 0.08;
	if (green > 0.0) {
		col = (green < 0.05 || noise(uv * 26.0) + dots * 0.2 > 0.62) ? grass_dark.rgb : grass.rgb;

		// Fields, with a hedge wherever a different building uses the land.
		vec2 plot = cell + bend * field_wobble;
		vec4 field = field_at(plot);
		if (field.a > 0.0 && green > 0.05) {
			vec2 step_px = vec2(1.0 / cell_size, 0.0);
			bool hedge = field_at(plot + step_px.xy).a != field.a || field_at(plot + step_px.yx).a != field.a;
			float furrow = mod(px.y + floor(noise(uv * 12.0) * 4.0), furrow_gap) < 1.0 ? furrow_shade : 1.0;
			col = hedge ? grass_dark.rgb : field.rgb * furrow;
		}
	}
	COLOR = vec4(col, 1.0);
}
