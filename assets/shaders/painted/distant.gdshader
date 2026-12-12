shader_type canvas_item;
render_mode unshaded;
// Painting coordinates, independent of texture density and camera motion.
uniform sampler2D draft : repeat_enable, filter_linear;
uniform float age;
uniform int scene;
uniform float activity;
uniform float spindle;
float cloud(vec2 p) {return texture(draft,p).r;}
float band(float p, float a,float b,float s) {return smoothstep(a-s,a,p)*(1.-smoothstep(b,b+s,p));}
float pool(vec2 p) {return 1.-smoothstep(.1,1.,length(p));}
float beam(float x,float t) {
	return smoothstep(.46,.8,cloud(vec2(x*.006+t*.024,.25+t*.009)))*
	(.21+.72*cloud(vec2(x*.038-t*.004,.51+t*.008)));
}
void fragment() {
	vec2 p=UV*vec2(768.,512.);
	float t=age;
	vec3 c=texture(TEXTURE,UV).rgb;
	if(scene==1) {
		// Cool air in the cut roof. The column emerges from the flue lip.
		float y=136.-p.y;
		float dx=p.x-247.+y*.22+sin(4.+y*.073-t*1.4)*.075*y;
		float plume=band(y,-1.,86.,6.)*(1.-smoothstep(85.,135.,y))*
			(1.-smoothstep(0.,max(1.,9.+y*.21),abs(dx)));
		float soot=cloud(vec2(dx*.012-t*.03,y*.009-t*.28));
		c=mix(c,vec3(.041,.096,.16),plume*smoothstep(.22,.77,soot)*.87);
		float shaft=beam(p.x-p.y*.36,t)*pool((p-vec2(180.,72.))/vec2(165.,218.));
		c+=vec3(.26,.46,.57)*shaft*.48;
		float fire=pool((p-vec2(90.,248.))/24.)+pool((p-vec2(137.,318.))/25.);
		c+=vec3(.92,.36,.07)*fire*(.2+.09*sin(8.7*t)+.06*sin(t*13.));
	} else if(scene==9) {
		// Preserve the round metal gate and stonework, including the ribs.
		float v=p.y-331.;
		float x=p.x+sqrt(max(v,0.))*1.5;
		float main=band(v,4.,84.,6.)*(band(x,488.,551.,6.)+band(x,605.,661.,7.)+.55*band(x,460.,471.,4.));
		float thread=band(p.y,308.,405.,7.)*band(p.x+.085*(p.y-308.),236.,241.,3.);
		float flow=main+thread;
		if(flow>.0) {
			float a=cloud(vec2(x*.028,(p.y-103.*t)*.006));
			float b=cloud(vec2(x*.079,(p.y-158.*t)*.012));
			float crest=smoothstep(.42,.86,a*.69+.46*b);
			c=mix(c,vec3(.59,.89,.98),(.38+.16*activity)*flow*crest);
		}
		float mist=pool((p-vec2(552.,416.))/vec2(190.,40.));
		c+=vec3(.31,.58,.64)*mist*smoothstep(.38,.85,cloud(p*.009+vec2(t*.08,t*.13)));
		if(p.y>424.) {
			float r=sin(2.6*t+2.1*p.y+2.*sin(.07*p.x+t));
			c=texture(TEXTURE,UV+vec2(.0035*r,.0008*r)*smoothstep(424.,444.,p.y)).rgb;
		}
	} else if(scene==14) {
		// Only transmittance changes. No UV displacement on lead or glass.
		float glass=1.-smoothstep(106.,110.,length((p-vec2(544.,138.))*vec2(1.,.95)));
		float cloud_light=cloud(p*.0025+vec2(t*.044,t*.006));
		c*=1.+glass*(.79*cloud_light-.33);
		float col=p.x-p.y*1.58;
		float long_ray=pool((p-vec2(252.,180.))/vec2(299.,169.))*beam(col,t);
		float amber=pool((p-vec2(431.,242.))/vec2(164.,134.))*beam(p.x+p.y*.9,t*.81);
		c+=vec3(.24,.41,.62)*long_ray*.46+vec3(.59,.32,.13)*amber*.37*(1.-glass);
	} else {
		// Dense air moves across openings. Brighter yellow furnaces flicker
		// independently from the cold clerestory and its incident shafts.
		if(scene==-2) {
			// Rotate only the impeller inside the bolted, fixed casing.
			vec2 center=vec2(504.35,122.45);
			vec2 axis=vec2(80.7,83.3);
			vec2 local=(p-center)/axis;
			float r=length(local);
			if(r<1.) {
				float a=sin(spindle);
				float b=cos(spindle);
				vec2 source=center+mat2(vec2(b,-a),vec2(a,b))*local*axis;
				vec3 blade=texture(TEXTURE,source/vec2(768.,512.)).rgb;
				c=mix(c,blade,band(r,.155,.954,.027));
			}
		}
		if(scene==4 || scene==-3) {
			// Advect hot streaks only where the spill actually leaves the lip.
			float fall=scene==4 ? band(p.x,210.,246.,7.)*band(p.y,203.,356.,8.)
				: band(p.x,210.,227.,6.)*band(p.y,113.,231.,6.);
			float streak=cloud(vec2(p.x*.069,p.y*.011-t*.84));
			c+=vec3(.74,.42,.08)*fall*smoothstep(.11,.4,c.r-c.b)*streak;
		}
		if(scene==6) {
			float heavens=pool((p-vec2(384.,89.))/vec2(145.,250.));
			c+=vec3(.15,.23,.33)*heavens*activity;
			c*=1.-activity*.59*smoothstep(.23,.5,c.r-c.b);
		}
		float air=cloud(p*.0035+vec2(t*.047,t*.013));
		float hot=smoothstep(.04,.43,c.r-c.b);
		float fire=cloud(p*vec2(.011,.008)+vec2(t*.038,t*.23));
		float key=beam(p.x+p.y*.61,t);
		c*=1.+.21*(air-.45)+.43*hot*(fire-.38);
		c+=vec3(.95,.42,.08)*hot*fire*fire*.32;
		c+=vec3(.11,.18,.24)*key*smoothstep(.13,.39,c.b)*.72;
	}
	COLOR=vec4(c,1.);
}
