shader_type sky;
uniform vec3 cima : source_color=vec3(0.36,0.62,0.88); uniform vec3 horizonte : source_color=vec3(0.81,0.9,0.96); uniform float estrelas=0.0;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
void sky(){
	float h=EYEDIR.y; vec3 c=mix(horizonte,cima,smoothstep(0.02,0.55,h));
	if(h>0.02){
		vec2 p=EYEDIR.xz/(h+0.18); float n=texture(grao,p*0.13+vec2(TIME*0.0016,0.0)).r*0.65+texture(grao,p*0.37+vec2(TIME*0.003,0.4)).r*0.35;
		float nu=smoothstep(0.54,0.72,n)*smoothstep(0.02,0.18,h); c=mix(c,mix(vec3(1.0),horizonte,0.25)*(1.0-0.82*estrelas),nu*0.85);
		vec2 g=floor(p*70.0); float r=fract(sin(dot(g,vec2(12.99,78.23)))*43758.5); c+=vec3(1.0)*step(0.994,r)*estrelas*(1.0-nu)*0.8;
	}
	COLOR=c;
}
