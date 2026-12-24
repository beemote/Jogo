// ÁGUA 3D: cor do bioma no vértice (COLOR.rgb), beira com espuma (UV2.x: 0 = fundo, 1 = terra), lava que brilha (COLOR.a = 1)
shader_type spatial;
render_mode specular_disabled, cull_disabled, shadows_disabled;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
global uniform vec4 riscos_area; global uniform vec4 luz_base;
uniform sampler2D riscos : filter_linear, repeat_disable;
vec4 riscado(vec2 p){ vec2 u=(p-riscos_area.xy)/max(riscos_area.zw,vec2(1.0)); return (u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)?vec4(0.0):texture(riscos,u); }
varying vec3 mundo;
// malha de luz da água (células que respiram): 0 no meio, 1 na linha
vec2 hq(vec2 p){ p=fract(p*vec2(0.1031,0.1030)); p+=dot(p,p.yx+33.33); return fract((p.xx+p.yy)*vec2(p.x+0.37,p.y+0.91)*7.31); }
float malha(vec2 p,float t){ vec2 i=floor(p),f=fract(p); float a=9.0,b=9.0; for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ vec2 g=vec2(float(x),float(y)); vec2 h=hq(i+g+17.0); vec2 r=g+0.5+0.42*sin(t+6.2831*h)-f; float d=dot(r,r); if(d<a){ b=a; a=d; } else if(d<b) b=d; } return 1.0-smoothstep(0.02,0.17,sqrt(b)-sqrt(a)); }
void vertex(){
	mundo=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	VERTEX.y+=(sin(mundo.x*0.9+TIME*1.1)+sin(mundo.z*1.3+TIME*0.8))*0.022;
}
void fragment(){
	vec2 p=mundo.xz; float t=TIME;
	float a=texture(grao,p*0.05+vec2(t*0.012,t*0.006)).r; float b=texture(grao,p*0.09+vec2(-t*0.014,t*0.010)).r;
	float c=texture(grao,p*0.33+vec2(t*0.03,-t*0.022)+a*0.12).r;
	vec3 base=pow(COLOR.rgb,vec3(2.2*luz_base.a)); float lava=COLOR.a; float beira=UV2.x;
	vec3 fundo=mix(base*vec3(0.16,0.44,0.50)+vec3(0.002,0.040,0.075),base,lava); vec3 raso=mix(base*vec3(0.55,1.05,0.95)+vec3(0.02,0.16,0.17),base*1.2,lava);
	float prof=smoothstep(0.0,0.62,beira+0.10*(a-0.5)); vec3 cor=mix(fundo,raso,prof*0.8);
	float nuvem=smoothstep(0.42,0.66,texture(grao,p*0.017+vec2(t*0.004,t*0.002)).r*0.7+a*0.3); cor=mix(cor,cor*1.30+vec3(0.020,0.055,0.070),nuvem*0.55*(1.0-lava));   // reflexo largo do céu, calmo
	vec2 tq=vec2(a-0.5,b-0.5)*1.1; float rede=malha(p*0.62+tq+vec2(t*0.05,t*0.03),t*0.55)*0.65+malha(p*1.25-tq-vec2(t*0.04,-t*0.05),t*0.7+2.0)*0.35;
	cor+=mix(vec3(0.03,0.13,0.15),vec3(0.20,0.34,0.32),prof)*rede*(0.35+0.65*smoothstep(0.40,0.62,a))*(1.0-lava);   // rede de luz pintada, mais forte no raso
	float lasca=smoothstep(0.80,0.86,texture(grao,vec2(p.x*0.16+t*0.02,p.y*0.75-t*0.05)).r*0.55+c*0.5)*smoothstep(0.50,0.62,b); cor=mix(cor,vec3(0.85,0.95,0.98),lasca*0.55*(1.0-lava));   // lascas de sol
	float br=smoothstep(0.55,0.70,c*0.6+b*0.5); cor=mix(cor,cor*1.7+0.05,br*lava);
	float onda=0.5+0.5*sin(t*0.9+a*7.0+(mundo.x+mundo.z)*0.25); float q0=beira+0.07*onda+0.16*(c-0.5)+0.10*(b-0.5);
	float esp=smoothstep(0.50,0.53,q0)*(1.0-smoothstep(0.56,0.62,q0))+0.45*smoothstep(0.33,0.345,q0)*(1.0-smoothstep(0.35,0.38,q0)); cor=mix(cor,vec3(0.86,0.95,0.97),clamp(esp,0.0,1.0)*0.75*(1.0-lava));   // dois fios de espuma que vão e voltam
	ALBEDO=cor; ALPHA=mix(mix(mix(0.97,0.80,smoothstep(0.1,0.5,beira)),0.30,smoothstep(0.50,0.72,q0)),0.98,lava); ROUGHNESS=0.4;
	EMISSION=cor*lava*(0.25+0.9*br)+cor*luz_base.rgb;
	vec4 q=riscado(p); vec3 qc=q.rgb/max(q.a,0.01); ALBEDO=mix(ALBEDO,qc,q.a); ALPHA=max(ALPHA,q.a); EMISSION+=qc*q.a*0.35;
}
void light(){ DIFFUSE_LIGHT+=(0.45+0.55*clamp(dot(NORMAL,LIGHT),0.0,1.0))*LIGHT_COLOR*mix(1.0,ATTENUATION,0.35)/PI; }
