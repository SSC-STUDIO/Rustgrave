shader_type canvas_item;
// Only the falling sheet below the open gate and the deep basin refract.
void fragment() {
    vec2 p = UV;
    float head = smoothstep(.61,.68,p.y)*(1.-smoothstep(.81,.84,p.y));
    float current = head*smoothstep(.571,.62,p.x)*(1.-smoothstep(.854,.904,p.x));
    float ripples = sin(p.x*182. + p.y*42. - TIME*8.) + .55*sin(249.*p.y-TIME*18.);
    p.y += current * ripples*.005;
    p.x += .0022*current*sin(135.*p.y-TIME*10.);
    float pool = smoothstep(.81,.85,p.y);
    p.x += .005*pool*sin(p.y*512.+TIME*1.7);
    COLOR = texture(TEXTURE,p) * vec4(vec3(1.+current*ripples*.09),1.);
}
