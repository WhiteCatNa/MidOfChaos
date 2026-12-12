shader_type canvas_item;
render_mode blend_mix, unshaded;

// Lightweight subtle warm/cool filmic edge vignette & atmospheric color grade.
// Renders in screen space strictly below SampleUI (CanvasLayer 0 vs HUD CanvasLayer 1)
// so HUD text and modals remain 100% crisp and unobstructed.
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float vignette_strength = 0.0; // 0.0 (off) .. 1.0 (strongest subtle edge frame)
uniform float warmth = 0.0;            // -1.0 (cool moonlit/storm) .. 0.0 (neutral) .. +1.0 (warm golden/cozy)
uniform float time_sec = 0.0;
uniform float sun_glow = 0.0;          // 0.0 (off) .. 1.0 (subtle directional sky-edge bloom)
uniform vec2 sun_uv = vec2(0.5, 0.08); // Screen UV focus for horizon bloom

void fragment() {
	float base_a = COLOR.a;
	float vig_str = clamp(vignette_strength, 0.0, 1.0);
	float warm = clamp(warmth, -1.0, 1.0);
	float tint_a = clamp(tint.a, 0.0, 0.42);
	float glow_str = clamp(sun_glow, 0.0, 1.0);

	// Fast no-op when completely neutral.
	if (vig_str <= 0.001 && tint_a <= 0.001 && abs(warm) <= 0.001 && glow_str <= 0.001) {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	} else {
		// Elliptical radial distance from screen center; keep central gameplay completely clear.
		vec2 centered = (UV - vec2(0.5, 0.5)) * vec2(1.12, 1.0);
		float dist = length(centered);
		float edge = smoothstep(0.36, 0.92, dist);
		float vig_curve = edge * edge;

		// Ultra-subtle organic atmospheric breathing along outer screen edges only.
		float breath = 1.0 + 0.025 * sin(time_sec * 0.65 + UV.x * 2.6 - UV.y * 1.9);

		// Temperature-graded vignette edge color:
		// warm > 0 -> cozy golden-sepia (dawn / sunset / warm hearth interiors)
		// warm < 0 -> deep twilight coastal indigo (moonlit night / rainy storm / typhoon)
		vec3 neutral_edge = vec3(0.08, 0.10, 0.14);
		vec3 warm_edge = vec3(0.28, 0.14, 0.05);
		vec3 cool_edge = vec3(0.04, 0.09, 0.22);
		vec3 edge_rgb = warm >= 0.0
			? mix(neutral_edge, warm_edge, warm)
			: mix(neutral_edge, cool_edge, -warm);

		// Subtle upper-horizon warm sunlight bloom or cool moonlit mist sheen.
		float top_grad = 1.0 - smoothstep(0.0, 0.58, UV.y);
		vec3 horizon_rgb = warm >= 0.0 ? vec3(1.00, 0.78, 0.44) : vec3(0.44, 0.62, 0.88);
		float horizon_a = top_grad * abs(warm) * 0.055 * (0.45 + 0.55 * vig_str);

		// Optional directional golden-hour / moonlit sky-edge bloom that stays strictly off center gameplay.
		if (glow_str > 0.001) {
			vec2 sun_delta = (UV - clamp(sun_uv, vec2(0.0), vec2(1.0))) * vec2(1.25, 1.8);
			float sun_rad = exp(-dot(sun_delta, sun_delta) * 3.8);
			float bloom_a = sun_rad * glow_str * 0.095 * (1.0 - smoothstep(0.38, 0.78, UV.y));
			vec3 bloom_col = warm >= 0.0 ? vec3(1.00, 0.82, 0.48) : vec3(0.66, 0.80, 0.98);
			horizon_rgb = mix(horizon_rgb, bloom_col, clamp(bloom_a * 8.0, 0.0, 1.0));
			horizon_a = clamp(horizon_a + bloom_a, 0.0, 0.14);
		}

		// Deterministic micro-dither (<= 0.5/255) to prevent 8-bit gradient banding.
		float dither = (fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.003;

		// Porter-Duff alpha-over composite: base tint -> upper horizon sheen -> edge vignette.
		vec3 out_rgb = tint.rgb;
		float out_a = tint_a;

		if (horizon_a > 0.0005) {
			float inv_h = 1.0 - horizon_a;
			float next_a = horizon_a + out_a * inv_h;
			if (next_a > 0.0001) {
				out_rgb = (horizon_rgb * horizon_a + out_rgb * (out_a * inv_h)) / next_a;
				out_a = next_a;
			}
		}

		float vig_a = clamp(vig_curve * vig_str * 0.42 * breath + dither * vig_curve, 0.0, 0.44);
		if (vig_a > 0.0005) {
			float inv_v = 1.0 - vig_a;
			float next_a = vig_a + out_a * inv_v;
			if (next_a > 0.0001) {
				out_rgb = (edge_rgb * vig_a + out_rgb * (out_a * inv_v)) / next_a;
				out_a = next_a;
			}
		}

		// Cap total opacity so the world never crushes to unreadable black.
		COLOR = vec4(clamp(out_rgb, vec3(0.0), vec3(1.0)), clamp(out_a, 0.0, 0.56) * base_a);
	}
}
