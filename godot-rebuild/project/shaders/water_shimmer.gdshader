shader_type canvas_item;
render_mode blend_mix, unshaded;

// Lightweight pixel-snapped ocean specular shimmer & animated tidewater surface glints.
// Designed for 640x360 world coordinates (PIXEL = 0.5) under GL Compatibility & Forward+.
uniform float time_sec = 0.0;
uniform int season = 0;          // 0: Spring, 1: Summer, 2: Autumn, 3: Winter
uniform float tide_height = 0.5; // Normalized 0.0 (low) .. 1.0 (high)
uniform int weather_code = 0;    // 0: Clear, 1: Cloudy, 2: Rain, 3: Storm, 4: Typhoon
uniform vec2 rect_size = vec2(640.0, 180.0);
uniform float pixel_step = 0.5;
uniform float shimmer_strength = 1.0;
uniform vec3 glint_tint = vec3(1.0, 1.0, 1.0);
uniform float sun_x = 0.5;       // Normalized 0.0 .. 1.0 horizontal reflection corridor
uniform float light_level = 1.0; // 0.25 (moonlit night) .. 1.0 (bright day)

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	float base_a = COLOR.a;
	vec2 safe_size = max(rect_size, vec2(1.0, 1.0));
	float step_sz = max(pixel_step, 0.25);

	// Snap sampling coordinates to the 0.5 world-unit pixel grid to prevent sub-pixel swimming.
	vec2 world_px = floor((UV * safe_size) / step_sz) * step_sz;

	// Season-harmonized specular & shallow crest palettes matching WorldView coastal sea bands.
	vec3 glint_col = vec3(0.86, 0.97, 0.96);   // Spring: crisp aqua-mint
	vec3 crest_col = vec3(0.72, 0.90, 0.90);
	if (season == 1) {
		glint_col = vec3(1.00, 0.96, 0.84);    // Summer: sunlit warm champagne-white
		crest_col = vec3(0.68, 0.92, 0.93);
	} else if (season == 2) {
		glint_col = vec3(0.98, 0.89, 0.72);    // Autumn: golden amber-cream
		crest_col = vec3(0.74, 0.85, 0.84);
	} else if (season == 3) {
		glint_col = vec3(0.90, 0.96, 1.00);    // Winter: crisp glacial silver
		crest_col = vec3(0.78, 0.90, 0.96);
	}

	// Weather reactivity: 0=Clear, 1=Cloudy, 2=Rain, 3=Storm, 4=Typhoon
	float wave_speed = 1.0;
	float sun_factor = 1.0;
	float chop_factor = 0.0;
	float foam_boost = 0.0;
	if (weather_code == 1) {
		wave_speed = 0.95;
		sun_factor = 0.65;
		glint_col = mix(glint_col, vec3(0.82, 0.90, 0.93), 0.45);
	} else if (weather_code == 2) {
		wave_speed = 1.45;
		sun_factor = 0.40;
		chop_factor = 0.55;
		glint_col = mix(glint_col, vec3(0.78, 0.88, 0.94), 0.60);
	} else if (weather_code == 3) {
		wave_speed = 1.90;
		sun_factor = 0.30;
		chop_factor = 0.80;
		foam_boost = 0.45;
		glint_col = vec3(0.84, 0.92, 0.96);
	} else if (weather_code >= 4) {
		wave_speed = 2.40;
		sun_factor = 0.25;
		chop_factor = 1.00;
		foam_boost = 0.75;
		glint_col = vec3(0.88, 0.95, 0.98);
	}

	float t = time_sec * wave_speed;
	float tide = clamp(tide_height, 0.0, 1.0);

	// Soft top & bottom fade so water_rect never shows hard seam edges.
	float edge_fade = smoothstep(0.0, 0.05, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));

	// 1. Horizontal pixel-art wave glint dashes (Stardew/GBA ocean specular language).
	float row_id = floor(world_px.y / 3.0);
	float row_phase = hash12(vec2(row_id, 7.13)) * 6.283185;
	float wave_a = sin(world_px.x * 0.14 + t * 1.45 + row_phase + sin(world_px.y * 0.16 - t * 0.65) * 1.4);
	float wave_b = sin(world_px.x * 0.27 - t * 1.05 + world_px.y * 0.22);
	float sparkle_raw = smoothstep(0.78, 0.97, wave_a * 0.62 + wave_b * 0.38);

	// Subtle sunlit or moonlit reflection corridor that tracks sun_x across the horizon.
	float corridor_center = clamp(sun_x, 0.12, 0.88);
	float dx_corridor = (UV.x - corridor_center) * 2.75;
	float sun_corridor = exp(-(dx_corridor * dx_corridor));
	float safe_light = clamp(light_level, 0.25, 1.25);
	float corridor_boost = 1.0 + sun_corridor * (0.72 * sun_factor * safe_light);
	float star_peak = smoothstep(0.90, 0.99, wave_a * 0.62 + wave_b * 0.38) * 0.08 * sun_factor * safe_light;
	float glint_alpha = (sparkle_raw * (0.14 + 0.14 * sun_factor) * corridor_boost + star_peak) * safe_light;

	// 2. Rolling swell & wind-driven whitecap crests (accentuated by tide & storm/typhoon).
	float swell_coord = world_px.y * 0.13 + sin(world_px.x * 0.045 + t * 0.75) * 1.15 - t * (0.85 + 0.35 * tide);
	float swell_band = smoothstep(0.84 - foam_boost * 0.18, 0.98, sin(swell_coord));
	float crest_break = smoothstep(0.20, 0.85, sin(world_px.x * 0.09 - t * 1.2 + row_phase));
	float crest_alpha = swell_band * crest_break * (0.08 + 0.15 * foam_boost + 0.04 * tide) * mix(0.65, 1.0, safe_light);

	// 3. Rain/storm choppy micro-ripples on water surface.
	float ripple_alpha = 0.0;
	if (chop_factor > 0.01) {
		vec2 cell = floor(world_px / vec2(8.0, 5.0));
		float seed = hash12(cell);
		float cycle = fract(time_sec * (0.9 + seed * 0.7) + seed * 11.3);
		vec2 local = fract(world_px / vec2(8.0, 5.0)) - vec2(0.5, 0.5);
		float dist = length(local * vec2(1.0, 1.6));
		float ring = (1.0 - smoothstep(0.0, 0.08, abs(dist - cycle * 0.42))) * (1.0 - cycle);
		ripple_alpha = ring * chop_factor * 0.15;
	}

	// 4. Gentle shallow-water sheen brightening near southern shoreline (UV.y -> 1.0).
	float shallow_zone = smoothstep(0.62 - tide * 0.08, 0.94, UV.y);
	float shallow_sheen = shallow_zone * (0.05 + 0.05 * sun_factor) * (0.75 + 0.25 * sin(world_px.x * 0.08 + t * 1.3)) * safe_light;

	vec3 graded_glint = clamp(glint_col * clamp(glint_tint, vec3(0.45), vec3(1.25)), vec3(0.0), vec3(1.0));
	vec3 graded_crest = mix(crest_col, graded_glint, 0.25);
	float total_alpha = (glint_alpha + crest_alpha + ripple_alpha + shallow_sheen) * edge_fade * clamp(shimmer_strength, 0.0, 1.5);
	vec3 out_rgb = mix(graded_crest, graded_glint, clamp(glint_alpha * 3.5 + ripple_alpha * 2.0, 0.0, 1.0));

	COLOR = vec4(out_rgb, clamp(total_alpha, 0.0, 0.48) * base_a);
}
