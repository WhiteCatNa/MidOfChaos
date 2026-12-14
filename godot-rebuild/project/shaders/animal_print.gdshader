shader_type canvas_item;
render_mode unshaded, blend_disabled;

// The screen copy is taken after the coastal/room grade, before any
// viewfinder lettering. Keep the original pixel boundaries at all scales.
uniform sampler2D paper : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D sitter : repeat_disable, filter_nearest;
uniform vec4 footprint;
uniform vec2 pixel_count;
uniform float darkness;
uniform float side;

float ink(vec2 texel) {
	if (texel.x < 0.0 || texel.y < 0.0 || texel.x >= 1.0 || texel.y >= 1.0) return 0.0;
	return texture(sitter,texel).a;
}

void fragment() {
	vec3 rgb = textureLod(paper,SCREEN_UV,0.0).rgb;
	vec2 pos = (UV-footprint.xy)/footprint.zw;
	vec2 step_uv = vec2(1.0) / pixel_count;
	float body = ink(pos);
	float rim = body * (1.0-ink(pos-vec2(0., step_uv.y))) * 0.68
		+ body * (1.0-ink(pos-vec2(step_uv.x * side,0.))) * 0.32;
	vec2 center = footprint.xy + footprint.zw * vec2(.50,.56);
	vec2 rad = (UV-center) * vec2(1.2,.93);
	float edge = smoothstep(.13,.88,length(rad));
	float pool = 1.0-smoothstep(.21,1.08,length((pos-.5)*vec2(.95,1.12)));
	float warm = max(0.,1.0-length((UV-vec2(.5-side*.28,.15))*vec2(1.65,1.22)));
	// Keep lamplight on the straw, with a cooler falloff over the boards.
	vec3 reflected = vec3(.95,.73,.42) * (.07+.24*darkness) * pool;
	reflected += vec3(.72,.88,1.) * rim * (.09+.31*darkness);
	reflected += vec3(1.,.70,.32) * warm*warm * (.038+.13*darkness);
	vec3 color = rgb + rgb*(1.0-rgb)*reflected;
	color += (1.-rgb) * (vec3(.092,.096,.12)*rim + vec3(.026,.021,.018)*body) * darkness;
	color *= vec3(1.0)-edge*mix(vec3(.12,.085,.064),vec3(.44,.32,.19),darkness);
	color += vec3(.009,.018,.052)*edge*darkness;
	COLOR=vec4(clamp(color,vec3(0.),vec3(1.)),1.0);
}
