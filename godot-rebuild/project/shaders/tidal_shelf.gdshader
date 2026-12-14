shader_type canvas_item;
render_mode unshaded, blend_mix;

// Half-unit art pixels in map coordinates. The linearly interpolated depth
// (positive at sea) follows all 641 core samples including the last column.
uniform sampler2D shore : filter_nearest, repeat_disable;
uniform sampler2D banks : filter_nearest, repeat_disable;
uniform float time_sec;
uniform float dike;
uniform float beam_x;
uniform vec4 light; // low sun, moon, overcast, snow
varying vec2 world;

void vertex() {
	world = VERTEX;
}

float hash21(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(.1031, .1030, .0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x+p3.y)*p3.z);
}

float cloud(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 w = f*f*(3.0-2.0*f);
	float a = mix(hash21(i),hash21(i+vec2(1,0)),w.x);
	float b = mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),w.x);
	return mix(a,b,w.y);
}

float stair(float a, float n) {
	return floor(clamp(a,0.0,1.0)*n+.5)/n;
}

float waterline(float x) {
	float cx = clamp(x,0.0,640.0);
	int i = min(int(cx),639);
	return mix(texelFetch(shore,ivec2(i,0),0).r,
			texelFetch(shore,ivec2(i+1,0),0).r,cx-float(i));
}

void fragment() {
	vec2 p = (floor(world*2.0)+.5)*.5;
	float t = floor(time_sec*12.0)/12.0;
	float h = waterline(p.x)-p.y;
	float sun = light.x*(1.0-light.z), moon = light.y, grey = light.z;
	float wave = sin(p.x*.235+t*.98+sin(p.x*.034)*1.6);
	float kelp = cloud(p*vec2(.042,.103)+vec2(40.0,6.0));
	float rock = cloud(p*vec2(.117,.19)+kelp*.65);
	float dent = cloud(p*vec2(.31,.52));
	float grain = hash21(floor(p*2.0));
	float breeze = .5+.5*sin(p.x*.14+p.y*.72-t*1.26+2.9*kelp);
	float broken = cloud(p*vec2(.21,1.47)+vec2(-t*.34,-t*.36));
	float catchlight = smoothstep(.77,.94,broken+.16*breeze);
	float spec = smoothstep(.966,1.032,broken+.085*breeze);
	float focus = abs(p.x-beam_x-8.0*wave-16.*(kelp-.5));
	float path = exp(-focus*focus/(230.+p.y*5.5))*(1.-grey);
	float sky_sun = .72*sun+.53*moon;
	float wash = smoothstep(.0,.8,1.0-abs(wave))*.4+.6;
	// The reflected sky tail on the sand is discontinuous. It never moves
	// the actual leading edge by more than one art pixel.
	float toe = h+.29*wave+.21*sin(p.x*.72-t*1.55);
	vec3 pearl = mix(vec3(.99,1.,.91),vec3(1.,.91,.66),sun);
	pearl = mix(pearl,vec3(.49,1.,.98),moon*.88);
	vec3 paint;
	float alpha;
	if (toe > -.48) {
		// Indigo channels, celadon shallows. Broad strokes reveal the
		// submerged dunes. Narrow strokes run across the direction of swell.
		float relief = (kelp-.5)*13.0 + (rock-.5)*4.2 + (dent-.5)*1.6;
		float depth = max(h + relief + 1.8*breeze,0.0);
		vec3 deep = vec3(.065,.285,.475);
		vec3 middle = vec3(.068,.508,.621);
		vec3 shallows = vec3(.106,.731,.705);
		vec3 jade = vec3(.497,.864,.749);
		paint = mix(jade,shallows,stair(smoothstep(.0,14.5,depth),5.0));
		paint = mix(paint,middle,stair(smoothstep(9.0,43.0,depth),7.0));
		paint = mix(paint,deep,stair(smoothstep(40.,105.,depth),6.0));
		paint = mix(paint,vec3(.35,.70,.77),light.w*.28);
		paint += vec3(.014,.037,.043)*(breeze+grain*.18-.50);
		float under = smoothstep(.69,.88,cloud(p*vec2(.024,.044))+rock*.09);
		float reef = stair(under,3.) * smoothstep(7.,22.,depth);
		paint *= 1.-vec3(.20,.145,.099)*reef;
		// An inner breaker rolls up the slope and sheds pockets of foam.
		float run = h*.43+t*1.42+wave*.59+kelp*2.6+dent*.74;
		float cap = smoothstep(.77,1.0,sin(run))*(1.-smoothstep(4.,28.,h));
		float hole = smoothstep(.28,.76,rock*.42+dent*.46+broken*.2);
		float lace = step(toe,1.40+(sin(t*1.64+kelp*7.0)+1.0)*1.25+dent*1.6);
		float foam = .44*cap*stair(hole,3.0);
		foam = max(foam,lace*stair(hole,4.0)*.93);
		foam = max(foam,step(toe,.68+dent*.7)*.96);
		foam = max(foam,step(toe,2.25)*.35);
		float rim = smoothstep(.7,1.0,sin(run+1.1))*step(h,18.0);
		paint *= 1.-.09*rim;
		paint = mix(paint,pearl,foam);
		float slice = stair(catchlight,3.);
		float streaks = slice*.111+spec*.52;
		float field = path*(.13+sky_sun);
		streaks += field*(.2+.22*breeze+.8*slice);
		float sky = smoothstep(.52,.92,kelp*.46+breeze*.28+broken*.31);
		paint = mix(paint,vec3(1.,.704,.43),sun*(.055+sky*.3+.37*path));
		paint = mix(paint,pearl,clamp(streaks,0.,1.)*(1.-.56*grey));
		paint = mix(paint,vec3(.33,.536,.594)+paint*.19,grey*.37);
		alpha = 1.;
	} else {
		// Tidal rills are stationary depressions in the sand. They fill
		// and empty with exposure, separate from the playable shoreline.
		float wet = (1.-smoothstep(4.,106.,-h)) * smoothstep(0.,40.,dike-p.y);
		float inset = (kelp-.5)*8.0+(dent-.5)*2.1;
		float ripple = sin(p.y*.67+p.x*.065+inset*.65);
		float basin = kelp*.67+rock*.28+dent*.07+ripple*.035;
		float creek = sin(p.x*.051+p.y*.084+kelp*1.9+rock*.28);
		float drain = 1.-smoothstep(.0,.24,abs(creek));
		float mirror = max(basin,drain*.21+basin*.75);
		float levels = mirror+.13*wet+.26*(1.-smoothstep(1.,14.,-h));
		float pocket = stair(smoothstep(.69,.826,levels),4.);
		float lip = step(.69,levels)-step(.724,levels);
		float beach = 1.-smoothstep(10.,70.,-h+inset);
		float lut = stair(.5+.25*ripple+.12*grain+.36*(kelp-.5),4.);
		vec3 ochre = mix(vec3(.79,.534,.334),vec3(1.,.852,.588),lut);
		vec3 wet_silt = mix(vec3(.596,.539,.523),vec3(.99,.81,.602),lut);
		paint = mix(ochre,wet_silt,beach*.94);
		vec3 sky = mix(vec3(.54,.686,.699),vec3(.714,.857,.794),lut);
		sky = mix(sky,vec3(1.,.757,.539),sun*.60);
		paint = mix(paint,sky,pocket*(.76+.24*beach));
		paint = mix(paint,pearl,lip*(.23+.32*lut));
		paint = mix(paint,pearl,pocket*stair(catchlight,3.)*.85);
		paint = mix(paint,vec3(.98,.809,.518),step(-h,1.64+wash)*.42);
		paint = mix(paint,vec3(.72,.806,.82),light.w*.37);
		alpha = (.42+.27*beach+.27*pocket)*smoothstep(0.,9.,dike-p.y)*(.38+.62*wet);
	}
	// A shallow, moving channel runs into the breaking water. Scallop
	// the silt and the glints only. The wet channel stays inside the two
	// projected banks and the swell is still sampled at this exact x.
	if (p.y >= 0. && p.y < 360. && h < 6.) {
		vec2 span = texelFetch(banks,ivec2(0,clamp(int(p.y*2.),0,719)),0).rg;
		float inset = min(p.x-span.x,span.y-p.x);
		if (span.y > span.x && inset > -2.) {
			float slow = cloud(p*vec2(.34,.16)+vec2(60.,9.));
			float current = cloud(p*vec2(.29,.92)+vec2(0.,t*.41));
			float crossing = .5+.5*sin(p.y*1.23+slow*5.+t*2.1);
			float body = stair(smoothstep(.2,4.2,inset+slow*1.6-.8),5.);
			vec3 stream = mix(vec3(.345,.756,.677),vec3(.107,.525,.595),body);
			float bar = stair(smoothstep(.28,.89,slow+.3*current),4.);
			stream = mix(stream,vec3(.09,.392,.541),bar*body*.80);
			float ripple = stair(smoothstep(.75,1.,current+crossing*.215),4.);
			float eddy = stair(smoothstep(.79,1.,broken+.22*slow),3.);
			float seam = stair(smoothstep(-4.,10.,-h+2.*slow),5.);
			float lagoon = stair(smoothstep(-2.,25.,-h+4.*(rock-.5)),6.);
			vec3 plume = mix(vec3(.53,.875,.763),stream,lagoon);
			plume = mix(plume,vec3(1.,.77,.45),sun*(.23+crossing*.24)*(1.-lagoon*.67));
			plume = mix(plume,pearl,clamp(.42*eddy+.57*ripple,0.,1.)*(1.-grey*.63));
			plume = mix(plume,vec3(.51,.71,.75),.22*light.w+.18*grey);
			if (inset >= 0.) {
				float ledge = smoothstep(dike-4.,dike+.1,p.y)*(1.-smoothstep(dike+6.,dike+11.,p.y));
				float bridge = smoothstep(dike-7.,dike+2.,p.y)*(1.-smoothstep(dike+29.,dike+38.,p.y));
				plume *= 1.-.21*ledge-.14*bridge;
				if (inset < .76 && -h > 2.7) {
					plume = mix(plume,vec3(.21,.38,.31),.32+.27*kelp);
				}
				float weight = h < 0. ? 1. : (1.-smoothstep(.0,5.0,h))*smoothstep(-.55,1.4,inset);
				paint = mix(paint,plume,weight);
				alpha = max(alpha,weight);
			} else if (h < 0.) {
				float line = inset+.35+slow*1.8+grain*.36;
				float rim = smoothstep(-.28,.4,line)*smoothstep(.12,7.,-h)*seam;
				vec3 lip = mix(vec3(.47,.43,.395),vec3(.84,.677,.426),stair(slow,3.));
				if (line>.1 && line<.57 && grain>.31) lip = vec3(.97,.82,.564);
				float land = smoothstep(dike-2.,dike+13.,p.y);
				lip = mix(lip,vec3(.15,.295,.294)+.17*slow,land);
				float wall = smoothstep(dike-4.,dike-1.,p.y)*(1.-smoothstep(dike+7.,dike+10.,p.y));
				lip = mix(lip,vec3(.177,.28,.29),wall);
				paint = mix(paint,lip,rim*.88);
				alpha = max(alpha,rim*.97);
			}
		}
	}
	COLOR = vec4(paint,alpha);
}
