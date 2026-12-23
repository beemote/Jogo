// BICHOS E MONSTROS pintados: cor e luz no vértice (sRGB), pincelada de assets/pintado/peca_c.jpg (COLOR.a diz qual), UV.y = brilho próprio, UV2 = medidas da peça parada
shader_type spatial;
render_mode cull_disabled;
uniform sampler2DArray pincel : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec4 tinta:source_color=vec4(1.0); instance uniform float pisca=0.0;
varying vec3 cor; varying flat float mat; varying float luz_propria;
void vertex(){ cor=pow(COLOR.rgb,vec3(2.2)); mat=min(floor(COLOR.a*16.0),15.0); luz_propria=1.0-UV.y; }
void fragment(){
	vec3 fc=normalize(cross(dFdx(VERTEX),dFdy(VERTEX))); if(dot(fc,VIEW)<0.0) fc=-fc; vec3 ns=normalize(NORMAL); NORMAL=normalize(mix(ns,fc,0.55*step(0.2,dot(ns,fc))));   // planos esculpidos
	float metal=(mat>8.5&&mat<9.5)?1.0:0.0;
	vec3 k=pow(texture(pincel,vec3(UV2*0.9,mat)).rgb,vec3(2.2))/0.214; float p1=pow(textureLod(pincel,vec3(UV2*0.55,3.0),2.5).r,2.2)/0.214; p1=floor(clamp(p1,0.4,1.6)*8.0+0.5)/8.0;
	vec3 a=cor*mix(vec3(1.0),k*mix(1.0,p1,0.5),0.85*(1.0-luz_propria))*tinta.rgb; vec3 w=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
	a*=mix(vec3(0.76,0.78,0.98),vec3(1.12,1.07,0.96),w.y*0.5+0.5); float risco=smoothstep(0.35,0.75,w.y*0.6+0.35*sin(w.x*5.0)); a=mix(a,a*mix(0.6,1.7,risco),metal);
	ALBEDO=mix(a,vec3(1.0),pisca); ROUGHNESS=mix(0.95,0.45,metal); SPECULAR=mix(0.1,0.5,metal);
	EMISSION=a*(luz_propria*2.0+pow(1.0-max(dot(NORMAL,VIEW),0.0),4.0)*0.35)+vec3(pisca*0.6);
	if(tinta.a<0.99){ if(fract(dot(floor(FRAGCOORD.xy),vec2(0.5,0.25))+0.125)>tinta.a) discard; }
}
void light(){ float l=dot(NORMAL,LIGHT); DIFFUSE_LIGHT+=smoothstep(-0.35,0.95,l)*ATTENUATION*LIGHT_COLOR/PI; }
