shader_type canvas_item;
render_mode unshaded;
uniform sampler2D behind : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 deep : source_color;
uniform vec3 glint : source_color;
uniform float line;
uniform float drift;
uniform float time;
uniform vec2 impact = vec2(-5.);
void fragment() {
    vec2 p=SCREEN_UV;
    float d=max(0.,p.y-line);
    vec2 q=vec2(p.x+drift,p.y);
    float f=sin(420.*d+time*1.7+sin(q.x*19.+time)*1.6);
    float g=sin(965.*d-time*3.1+sin(q.x*73.+time*1.2)*2.);
    float h=sin(104.*q.x+sin(302.*q.y-time*2.1)*3.+time*.85);
    float r=length((p-impact)*vec2(1.,3.8));
    float splash=sin(r*282.-time*16.)*exp(-14.*r);
    float ripple=f*.48+g*.27+h*.19+splash;
    vec2 uv=vec2(p.x+.009*ripple,line-d*.92+.024*ripple);
    vec3 c=texture(behind,uv).rgb;
    vec3 col=mix(c*vec3(.43,.63,.74),deep,.39+min(.52,d*2.2));
    float foam=smoothstep(.74,.97,ripple)*(.42+.49*sin(q.x*41.+time*.3));
    col+=glint*(foam+.17*smoothstep(.77,1.,h)+.5*exp(-d*250.));
    COLOR=vec4(col,.96);
}
