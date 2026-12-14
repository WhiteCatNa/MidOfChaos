shader_type canvas_item;
render_mode blend_disabled, unshaded;

// Shafts use the actual window positions. Ink and colour separation survive
// the warm dawn and evening through a luma-dependent highlight roll-off.
uniform sampler2D original : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 sunlight;
uniform vec2 heater;
uniform vec2 light_centres;
uniform vec4 bay_lights;
uniform vec2 player;
uniform float lantern;
uniform float time_sec;
varying vec2 point;
void vertex() { point = VERTEX; }

float pool(vec2 p, vec2 center, vec2 radii) {
	vec2 v = (p-center)/radii;
	return exp(-dot(v,v)*1.53);
}

void fragment() {
	vec3 pigment = texture(original,SCREEN_UV).rgb;
	float luma = dot(pigment,vec3(.267,.631,.102));
	vec2 p = (floor(point*2.)+.5)*.5;
	float clouds = sunlight.w;
	float dawn = sunlight.x*(1.-clouds);
	float gold = sunlight.y*(1.-clouds);
	float moon = sunlight.z;
	float low = max(dawn,gold);
	float sunlight_level = (1.-moon)*(1.-clouds);
	float soft = .85+.15*sin(time_sec*3.4);
	float light = pool(p,heater,vec2(24.,22.))*(.93+.07*sin(time_sec*6.2));
	float lamps = (pool(p,vec2(13.,10.),vec2(22.,26.)) + pool(p,vec2(146.,10.),vec2(22.,26.)))*soft;
	lamps += lantern*(pool(p,vec2(48.,14.),vec2(29.,36.))+pool(p,vec2(108.,14.),vec2(29.,36.)));
	float edge = length((p-vec2(80.,50.))/vec2(98.,66.));
	float corner = smoothstep(.42,1.28,edge);
	float glow = 0.;
	float streak = 0.;
	for (int i = 0; i < 2; i++) {
		vec2 wd = vec2(light_centres[i],10.);
		float y = p.y - wd.y;
		float lateral = p.x - wd.x - y*(.21+.18*dawn-.52*gold);
		float across = 1.-smoothstep(7.5,11.+max(0.,y)*.094,abs(lateral));
		float fan = smoothstep(-4.,5.,y)*(1.-smoothstep(6.,64.,y));
		streak += across*fan*(.42+.58*smoothstep(.44,1.88,abs(lateral)));
		glow += pool(p,wd,vec2(24.,23.));
	}
	// Diffuse daylight through side glazing. Shallow shelves catch the
	// spill from the same room lamps, leaving the eaves in silhouette.
	vec2 inset = vec2(pool(p,vec2(-4.,bay_lights.x),vec2(26.,28.)),
		pool(p,vec2(164.,bay_lights.y),vec2(26.,28.)));
	inset *= step(vec2(1.),bay_lights.xy);
	float glass = dot(inset,bay_lights.zw);
	lamps += dot(inset,vec2(.37)-.19*bay_lights.zw);
	float roll = smoothstep(.11,.76,luma);
	vec3 day = pigment * vec3(1.012,.995,1.) - vec3(.008,.012,.011);
	day *= mix(vec3(1.),vec3(.69,.633,.715),corner);
	day *= vec3(1.+gold*.035,1.-gold*.095,1.-low*.069);
	day = mix(day,day*vec3(.80,.88,1.)+vec3(.01,.015,.043),clouds);
	vec3 colour = vec3(1.,.904,.576);
	colour = mix(colour,vec3(1.,.668,.337),low*.68);
	day += glow*colour*sunlight_level*.155;
	day += vec3(.67,.91,1.)*glass*(.06+.17*sunlight_level)*roll;
	day += streak*colour*sunlight_level*(.11+.11*low)*(.34+.66*roll);
	vec3 twilight = pigment*vec3(.369,.345,.476)+vec3(.048,.045,.117);
	twilight *= 1.-corner*.35;
	twilight += (glow*.11+streak*.14+glass*.19*roll)*vec3(.44,.83,1.);
	float inside = pool(p,vec2(78.,47.),vec2(47.,51.));
	float hero = pool(p,player,vec2(21.,20.));
	twilight = mix(twilight,pigment*vec3(1.,.74,.479),inside*.50+hero*.23);
	vec3 base = mix(day,twilight,moon);
	float power = clamp(lamps*(.48+.64*moon)+light*(.6+.65*moon),0.,1.);
	base = mix(base,pigment*vec3(1.072,.755,.461)+vec3(.089,.029,.009),power);
	base += power*vec3(.075,.037,.012);
	vec3 lit = base/(1.+max(base-.839,vec3(0.))*.68);
	COLOR = vec4(lit,1.);
}
