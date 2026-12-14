shader_type canvas_item;
render_mode blend_disabled, unshaded;

uniform sampler2D original : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D lamplight : repeat_disable, filter_linear;
uniform vec4 sunlight; // sunrise, sunset, moon, overcast
uniform vec2 player;
uniform float season;
uniform float time_sec;
varying vec2 position;

void vertex() {
	position = VERTEX;
}

float speck(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float drift(vec2 p) {
	vec2 tile = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(speck(tile),speck(tile+vec2(1.,0.)),f.x),
			mix(speck(tile+vec2(0.,1.)),speck(tile+vec2(1.,1.)),f.x),f.y);
}

void fragment() {
	vec2 p = (floor(position*2.)+.5)*.5;
	vec3 base = texture(original,SCREEN_UV).rgb;
	float t = time_sec;
	float cloud = sunlight.w;
	float wet = smoothstep(.30,.96,cloud);
	float dawn = sunlight.x*(1.-cloud);
	float gold = sunlight.y*(1.-cloud);
	float night = sunlight.z;
	float tone = dot(base,vec3(.257,.624,.119));
	float hi = smoothstep(.37,.84,tone);
	float shine = smoothstep(.63,.95,tone);
	vec2 pp = (p-player)*vec2(1.,.78);
	float near_hero = 1.-smoothstep(5.,23.,length(pp));
	float glen = smoothstep(.01,.22,base.g-max(base.r,base.b));
	float ocean = smoothstep(.015,.42,min(base.b,base.g)-base.r);
	// Broken cloud banks drift with the same wind as the flowers and the
	// flags. The light is fixed in the map, even while panning the camera.
	vec2 wind = (p-vec2(t*2.1,t*.63))*vec2(.012,.020);
	wind.x -= wind.y*.33;
	float bank = drift(wind+vec2(17.,9.))*.73+drift(wind*2.38)*.27;
	float cover = smoothstep(.46,.745,bank);
	cover = floor(cover*6.+.5)/6.;
	float sun = (1.-night)*(1.-cloud);
	float light = (1.-cover*.74)*sun;
	float local_shade = (1.-near_hero*.6)*cover*sun;
	vec3 shade = vec3(.72,.83,.949);
	vec3 day = (base-.47)*1.052+.472;
	day *= mix(vec3(1.),shade,local_shade*.68);
	day += vec3(.036,.024,.003)*light*hi;
	day += (1.-hi)*vec3(-.004,.003,.027);
	day += vec3(.012,.015,.034)*glen;
	day += vec3(.015,.01,.025)*step(2.5,season);
	// Keep the dark roof and clothing pigments intact. Low sun shifts the
	// highlights toward peach, the shaded sides toward mulberry and lilac.
	float sunbeam = 1.-smoothstep(-.08,.75,SCREEN_UV.x*.59+SCREEN_UV.y*.54);
	float rim = (1.-cover*.76)*(.45+.55*sunbeam);
	vec3 blush = day*vec3(1.082,.97,.992)+vec3(.048,.001,.033);
	blush += vec3(.088,.054,.034)*hi*rim;
	blush += vec3(.083,.027,.025)*sunbeam*(1.-hi*.8);
	blush = mix(blush,day+vec3(.039,.018,.051),ocean*.64);
	day = mix(day,blush,dawn*.74);
	vec3 amber = day*vec3(1.108,.896,.803)+vec3(.052,-.005,.018);
	amber += vec3(.064,.078,.052)*shine;
	amber += vec3(.079,.053,.012)*rim*hi;
	amber += vec3(.009,-.002,.057)*(1.-hi);
	amber += vec3(.053,.018,.015)*sunbeam;
	amber += vec3(.091,.012,.005)*glen;
	amber = mix(amber,day*vec3(1.10,.87,.94)+vec3(.037,.013,.052),ocean*.78);
	// Roll off the brightest plaster and sand before the output clips.
	amber = mix(amber,day,shine*.31*(1.-ocean));
	day = mix(day,amber,gold);
	// Cool rain and wet wood. Bright accents on the houses survive in the
	// cloud cover. Night has its own hue ramp, from ink to moonlit cyan.
	vec3 rain = day*vec3(.73,.874,.923)+vec3(.009,.022,.073);
	rain = mix(rain,vec3(.044,.075,.161)+tone*vec3(.69,.823,.898),.22);
	rain += vec3(.021,.042,.053)*shine;
	day = mix(day,rain,cloud);
	vec3 blue = vec3(.034,.046,.119)+tone*vec3(.143,.21,.327);
	blue += day*vec3(.217,.25,.309);
	blue += vec3(-.065,.045,.032)*glen;
	blue += vec3(-.047,.085,.102)*ocean;
	blue += vec3(.11,.155,.177)*shine;
	blue += vec3(.022,-.002,.037)*(1.-hi);
	blue *= vec3(1.-wet*.07,1.-wet*.07,1.-wet*.095);
	vec3 lit = mix(day,blue,night);
	lit = mix(lit,day,near_hero*(.56*night+.22*wet));
	float on = max(.38*gold+.115*dawn,max(night,.41*wet));
	if (on > .005) {
		vec3 mask = texture(lamplight,p/vec2(640.,360.)).rgb;
		float flutter = .964+.036*sin(p.x*.58+t*2.9);
		float halo = mask.r*on*flutter;
		vec3 pool = base*vec3(1.07,.769,.482)+vec3(.118,.072,.014);
		lit = mix(lit,pool,halo*.85);
		lit += halo*vec3(.070,.034,.008);
		float bulb = smoothstep(.16,.82,mask.g)*on;
		lit = mix(lit,base*vec3(1.18,.804,.385)+vec3(.164,.093,.021),bulb);
		lit += vec3(.119,.084,.024)*bulb*(.27+hi);
		float stroke = drift(p*vec2(.43,1.49)+vec2(0.,-floor(t*6.)*.08));
		float reflection = mask.b*on*wet*smoothstep(.33,.84,stroke);
		lit += vec3(.74,.468,.112)*reflection;
	}
	// Feather into a subtle painted edge, retaining the brightness of
	// screen-centred tasks. UI cards are on a separate, ungraded canvas.
	float edge = smoothstep(.32,.77,length((SCREEN_UV-.5)*vec2(1.13,.91)));
	lit *= 1.-edge*mix(.066,.179,max(night,cloud));
	COLOR = vec4(clamp(lit,vec3(0.),vec3(1.)),1.);
}
