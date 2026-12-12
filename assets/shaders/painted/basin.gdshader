shader_type canvas_item;
render_mode unshaded;
uniform sampler2D behind : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 deep : source_color;
uniform vec3 glint : source_color;
uniform float line;
uniform float drift;
uniform float time;
uniform vec2 impact = vec2(-5.);

float grain(vec2 cell) {
    vec3 k = fract(cell.xyx * vec3(.1031,.1030,.0973));
    k += dot(k,k.yzx + 33.33);
    return fract((k.x + k.y)*k.z);
}

float field(vec2 uv) {
    vec2 a = floor(uv);
    vec2 b = smoothstep(vec2(0.),vec2(1.),fract(uv));
    return mix(mix(grain(a),grain(a+vec2(1,0)),b.x),
               mix(grain(a+vec2(0,1)),grain(a+1.),b.x),b.y);
}

void fragment() {
    vec2 p = SCREEN_UV;
    float d = max(0.,p.y-line);
    vec2 q = vec2((p.x+drift)*19.,d*147.);
    float swell = field(q*.47-vec2(time*.66,time*.9));
    float chop = field(q+vec2(-time*1.2,time*1.68)+swell);
    float fleck = field(q*vec2(3.6,2.8)-vec2(.6,time*2.4)+chop*1.3);
    float r = length((p-impact)*vec2(1.,3.8));
    float splash = sin(r*282.-time*16.)*exp(-14.*r);
    float ripple = .9*(chop-.5)+.53*(fleck-.5)+.34*(swell-.5)+splash;
    vec2 uv = vec2(p.x+.017*ripple,line-d*1.24+.038*ripple);
    vec3 c = texture(behind,uv).rgb;
    vec3 col = mix(c*vec3(.5,.75,.85),deep,.24+min(.53,d*2.2));
    float foam = smoothstep(.52,.71,ripple)*(.13+.53*swell);
    col += glint*(foam+.14*smoothstep(.79,.99,fleck)+(.2+swell*.34)*exp(-d*220.));
    COLOR = vec4(col,.96);
}
