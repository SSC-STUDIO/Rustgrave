shader_type canvas_item;
render_mode unshaded;
uniform sampler2D draft : repeat_enable, filter_linear;
uniform float age;
void fragment(){
	vec2 p=UV;
	vec2 q=vec2(p.x*1.45-age*.16,p.y*.82);
	float scoria=texture(draft,q*.6).r;
	q+=vec2(.024,.061)*sin(q.yx*23.+age*.82);
	float stone=texture(draft,q+scoria*.14).r+.16*texture(draft,3.4*q-age*.076).r;
	float heat=smoothstep(.16,.48,stone)*(1.-smoothstep(.52,.70,stone));
	float haze=smoothstep(.08,.52,stone);
	vec3 crust=mix(vec3(.17,.052,.032),vec3(.48,.092,.014),haze);
	vec3 molten=mix(vec3(.99,.23,.017),vec3(1.,.84,.32),smoothstep(.55,1.,heat));
	vec3 c=mix(crust,molten,heat);
	c*=.68+.32*smoothstep(0.,.04,min(p.x,1.-p.x));
	COLOR=vec4(c,smoothstep(.0,.06,p.y-.10*scoria));
}
