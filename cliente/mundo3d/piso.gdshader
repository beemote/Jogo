// PISO DE SALAS E MASMORRAS, pintado a pincel: a cor vem do mapa original (tex), o desenho vem das folhas pintadas.
// pinta = 0-15 quadro de chao_c.jpg · 16-31 quadro de peca_c.jpg; paredes de rocha usam o quadro "rocha" pelos três lados.
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray tinta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray pincel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 riscos_area;
uniform sampler2D riscos : source_color, filter_linear, repeat_disable;
vec4 riscado(vec2 p){ vec2 u=(p-riscos_area.xy)/max(riscos_area.zw,vec2(1.0)); return (u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)?vec4(0.0):texture(riscos,u); }
uniform float rocha=0.0; uniform float pinta=5.0; uniform float medida=0.2; uniform float forca=1.0; uniform float vivo=1.0; uniform float torto=0.35; uniform float borrao=0.0;
uniform sampler2D clareira : hint_default_black, filter_linear, repeat_disable;   // luz das tochas e cristais, já calculada
uniform vec4 tom : source_color = vec4(1.0);
varying vec3 m; varying vec3 nm;
void vertex(){ m=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; nm=NORMAL; }
vec3 quadro(float q,vec2 p){ if(q>15.5){ vec3 a=texture(pincel,vec3(p,q-16.0)).rgb; return a/0.23; } vec3 a=texture(tinta,vec3(p,q)).rgb; vec3 b=textureLod(tinta,vec3(p,q),9.0).rgb; float l=dot(a,vec3(0.3,0.59,0.11))/max(dot(b,vec3(0.3,0.59,0.11)),0.02); return mix(vec3(l),a/max(b,vec3(0.03)),0.6); }
void fragment(){
	float g=texture(grao,m.xz*0.13+m.y*0.07).r; vec3 k=quadro(pinta,m.xz*medida); float kl=dot(k,vec3(0.333));
	vec2 cas=vec2(textureSize(tex,0)); vec2 e=(vec2(texture(grao,m.xz*0.31).r,texture(grao,m.xz*0.31+0.37).r)-0.5)*3.2+(vec2(texture(grao,m.xz*1.1).r,texture(grao,m.xz*1.1+0.37).r)-0.5)*1.6+(kl-1.0)*1.2;
	vec2 uv=UV+e*torto*2.2/cas; vec3 cp=texture(tex,uv).rgb; if(borrao>0.1){ for(int i=0;i<8;i++){ float a=float(i)*0.785; cp+=texture(tex,uv+vec2(cos(a),sin(a))*borrao*(0.55+0.45*float(i&1))/cas).rgb; } cp/=9.0; } cp*=tom.rgb; float cl=dot(cp,vec3(0.3,0.59,0.11)); cp=mix(vec3(cl),cp,vivo);
	cp*=mix(vec3(1.0),k,forca)*mix(vec3(0.74,0.78,0.92),vec3(1.10,1.07,1.0),smoothstep(0.3,0.7,texture(grao,m.xz*0.045).r*0.6+g*0.4));
	if(rocha>0.5){
		vec3 w=pow(abs(normalize(nm)),vec3(3.0)); w/=w.x+w.y+w.z; vec3 r=quadro(21.0,m.zy*0.22)*w.x+quadro(21.0,m.xz*0.22)*w.y+quadro(21.0,m.xy*0.22)*w.z;
		vec3 c=COLOR.rgb*r*(0.80+0.34*g); c*=mix(vec3(0.62,0.62,0.80),vec3(1.06,1.03,0.98),smoothstep(-0.2,2.2,m.y));   // pé da parede frio e escuro
		cp=mix(cp,c,smoothstep(0.38,0.62,COLOR.a+(g-0.5)*0.5+(kl-1.0)*0.25)); }
	ALBEDO=cp; ROUGHNESS=1.0; vec4 q=riscado(m.xz); vec3 qc=q.rgb/max(q.a,0.01); ALBEDO=mix(ALBEDO,qc,q.a); vec3 lz=texture(clareira,UV+e*0.25/cas).rgb; lz*=lz*(0.93+0.07*sin(TIME*7.0+m.x)*sin(TIME*4.3+m.z)); EMISSION=qc*q.a*0.35+(ALBEDO*(rocha>0.5?1.05-0.45*COLOR.a:1.2)+0.03)*lz;
}
void light(){ float l=smoothstep(-0.2,0.95,dot(NORMAL,LIGHT)); DIFFUSE_LIGHT+=l*ATTENUATION*LIGHT_COLOR/PI; }
