shader_type canvas_item;

// 《潮间带》 tidal water – noise / foam / edge.
// u_tide_level 0..1 (TideSystem.height): 0 = low / receded, 1 = high / flooded.
// Driven by WaterOverlay.gd; shader also animates with TIME + u_time.

uniform float u_tide_level : hint_range(0.0, 1.0) = 0.5;
uniform float u_time : hint_range(0.0, 10000.0) = 0.0;

uniform vec4 shallow_color : source_color = vec4(0.32, 0.64, 0.74, 0.82);
uniform vec4 deep_color : source_color = vec4(0.11, 0.28, 0.48, 0.90);
uniform vec4 foam_color : source_color = vec4(0.95, 0.97, 0.92, 1.0);
uniform float edge_noise_strength : hint_range(0.0, 0.06) = 0.018;
uniform float foam_width : hint_range(0.01, 0.08) = 0.034;

// ---- hash / value noise (no texture dependency, Compatibility friendly) ----
float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	// smooth interpolation
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int k = 0; k < 3; k++) {
		v += amp * vnoise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	// Map tide level to a horizontal water edge in UV space.
	// UV.y: 0 top, 1 bottom. Low tide recedes toward bottom.
	float lvl = clamp(u_tide_level, 0.0, 1.0);
	float edge = mix(0.94, 0.18, lvl);

	// Undulating waves + fine noise so edge is not a straight line.
	float w1 = sin(UV.x * 14.0 + u_time * 1.15 + TIME * 0.55) * 0.009;
	float w2 = sin(UV.x * 6.5 - u_time * 0.72 - TIME * 0.30) * 0.011;
	float w3 = sin(UV.x * 22.0 + UV.y * 8.0 + u_time * 0.9) * 0.004;
	vec2 np = UV * vec2(20.0, 6.0) + vec2(u_time * 0.07, u_time * 0.035);
	float n = fbm(np);
	float edge_n = (n - 0.5) * edge_noise_strength * 2.2;
	edge += w1 + w2 + w3 + edge_n;

	float d = UV.y - edge; // <0 above water, >0 below (submerged)

	float crest = foam_width * 0.65;
	vec4 out_col = vec4(0.0);
	if (d >= -crest) {
		// Depth blend – shallow near edge, deep toward bottom.
		float depth = clamp(d * 2.6, 0.0, 1.0);
		// Slight noise in color to break flat fill
		float col_n = vnoise(UV * 28.0 + u_time * 0.08);
		vec4 col = mix(shallow_color, deep_color, clamp(depth + col_n * 0.08, 0.0, 1.0));
		// Soft surface ripple (luminance jitter only near surface)
		float ripple = sin(UV.x * 34.0 + UV.y * 18.0 + u_time * 2.4) * 0.016 * (1.0 - depth);
		ripple += sin(UV.x * 52.0 - u_time * 3.1) * 0.007 * (1.0 - depth);
		col.rgb += ripple;

		// Foam band: irregular white line straddling the edge
		float foam_center = foam_width * 0.38;
		float foam_dist = abs(d - foam_center);
		float foam = 1.0 - smoothstep(0.0, foam_width, foam_dist);
		// Break up foam with noise so it looks patchy, not solid
		float foam_n = vnoise(UV * 46.0 + vec2(u_time * 0.35, -u_time * 0.22));
		foam *= smoothstep(0.30, 0.82, foam_n + 0.32);
		// Fade foam with depth – only near the edge, not in deep water
		foam *= smoothstep(0.55, 0.12, depth);
		float foam_alpha = foam * 0.95;

		// Additional edge highlight (specular-like rim right at the line)
		float rim = 1.0 - smoothstep(0.0, foam_width * 0.95, abs(d));
		rim *= 0.45;

		col.rgb = mix(col.rgb, foam_color.rgb, clamp(foam_alpha + rim * 0.7, 0.0, 1.0));
		col.a = mix(col.a, 1.0, foam_alpha * 0.88);
		col.a = mix(col.a, col.a * 1.0, rim * 0.2);

		// Fade water in just above the edge (antialiased transition)
		float edge_fade = smoothstep(-0.015, 0.055, d);
		col.a *= edge_fade;

		// Extra subtle noise in alpha so flat water isn't perfectly uniform
		col.a *= 0.96 + 0.04 * col_n;

		out_col = col;
	}

	COLOR = out_col;
}
