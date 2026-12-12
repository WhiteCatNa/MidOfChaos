shader_type canvas_item;
render_mode blend_add, unshaded;

// Lightweight pixel-snapped shallow-coast & tidepool caustic refraction overlay.
// Uses additive blending (SRC_ALPHA, ONE) for crisp sunlit light webs without muddying seabed colors.
uniform float time_sec = 0.0;
uniform vec2 rect_size = vec2(640.0, 24.0);
uniform float pixel_step = 0.5;
uniform vec4 caustic_color : source_color = vec4(0.60, 0.94, 0.90, 0.24);
uniform float tide_height = 0.5;
uniform float intensity = 1.0;
uniform float wave_speed = 1.0;

float caustic_ridge(vec2 p, float t) {
	// Dual counter-drifting harmonic wave interference creating crisp caustic ridges.
	float w1 = sin(p.x * 0.34 + t * 1.25 + sin(p.y * 0.42 - t * 0.85) * 1.35);
	float w2 = cos(p.y * 0.46 + t * 0.95 - cos(p.x * 0.28 + t * 1.10) * 1.20);
	float ridge_a = 1.0 - clamp(abs(w1 + w2) * 0.65, 0.0, 1.0);
	float ridge_a2 = ridge_a * ridge_a;

	vec2 q = vec2(p.x * 0.78 - p.y * 0.45, p.x * 0.45 + p.y * 0.78);
	float w3 = sin(q.x * 0.29 - t * 1.05 + sin(q.y * 0.36 + t * 0.70) * 1.10);
	float w4 = cos(q.y * 0.39 - t * 0.80);
	float ridge_b = 1.0 - clamp(abs(w3 + w4) * 0.72, 0.0, 1.0);
	float ridge_b2 = ridge_b * ridge_b;

	return clamp((ridge_a2 * ridge_a2) * 0.70 + (ridge_b2 * ridge_b2) * 0.45, 0.0, 1.0);
}

void fragment() {
	float base_a = COLOR.a;
	vec2 safe_size = max(rect_size, vec2(1.0, 1.0));
	float step_sz = max(pixel_step, 0.25);

	// Snap to half-world-unit pixel grid for crisp retro harmony.
	vec2 world_px = floor((UV * safe_size) / step_sz) * step_sz;
	float t = time_sec * max(wave_speed, 0.1);
	float tide = clamp(tide_height, 0.0, 1.0);

	// Organic undulating shoreline fade along top and bottom edges.
	float shore_wave = sin(world_px.x * 0.065 + t * 1.15) * 0.06;
	float top_fade = smoothstep(0.02 + shore_wave, 0.34 + shore_wave, UV.y);
	float bot_fade = 1.0 - smoothstep(0.68 - tide * 0.06, 0.99, UV.y);
	float side_fade = smoothstep(0.0, 0.015, UV.x) * (1.0 - smoothstep(0.985, 1.0, UV.x));
	float mask = top_fade * bot_fade * side_fade;

	float web = caustic_ridge(world_px, t);
	// Quantize lightly into 3 crisp light tiers so it reads as intentional pixel-art caustics.
	float stepped_web = floor(web * 4.0 + 0.25) * 0.25;
	float final_web = mix(web, stepped_web, 0.48);

	// Crisp shoreline surf-lace sparkle accent near the breaking water edge (UV.y 0.72..0.94).
	float surf_band = smoothstep(0.68, 0.84, UV.y) * (1.0 - smoothstep(0.88, 0.99, UV.y));
	float surf_lace = smoothstep(0.62, 0.92, sin(world_px.x * 0.24 - t * 1.65 + sin(world_px.y * 0.32 + t) * 0.9));
	float surf_boost = surf_band * surf_lace * (0.28 + 0.16 * tide);

	vec3 out_rgb = mix(caustic_color.rgb, vec3(0.95, 0.99, 0.98), clamp(surf_boost * 1.4, 0.0, 0.55));
	float out_alpha = clamp((final_web + surf_boost) * caustic_color.a * clamp(intensity, 0.0, 1.5) * mask * base_a, 0.0, 0.42);
	COLOR = vec4(out_rgb, out_alpha);
}
