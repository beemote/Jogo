// ÁGUA 3D: cor do bioma no vértice (COLOR.rgb), beira com espuma (UV2.x: 0 = fundo, 1 = terra), lava que brilha (COLOR.a = 1)
shader_type spatial;
render_mode specular_disabled, cull_disabled, shadows_disabled;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
global uniform vec4 riscos_area;
uniform sampler2D riscos : filter_linear, repeat_disable;
vec4 riscado(vec2 p){ vec2 u=(p-riscos_area.xy)/max(riscos_area.zw,vec2(1.0)); return (u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)?vec4(0.0):texture(riscos,u); }
varying vec3 mundo;
void vertex(){
	mundo=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	VERTEX.y+=(sin(mundo.x*0.9+TIME*1.1)+sin(mundo.z*1.3+TIME*0.8))*0.022;
}
void fragment(){
	vec2 p=mundo.xz; float t=TIME;
	float a=texture(grao,p*0.05+vec2(t*0.012,t*0.006)).r; float b=texture(grao,p*0.09+vec2(-t*0.014,t*0.010)).r;
	float c=texture(grao,p*0.33+vec2(t*0.03,-t*0.022)+a*0.12).r;
	vec3 cor=COLOR.rgb*(0.72+0.5*a);
	float br=smoothstep(0.60,0.70,c*0.6+b*0.5); cor=mix(cor,cor*1.35+0.10,br*0.75);
	float beira=UV2.x; float onda=0.5+0.5*sin(t*1.3+a*9.0+(mundo.x+mundo.z)*0.35);
	float q0=beira+0.12*onda+0.30*(c-0.5); float esp=smoothstep(0.34,0.46,q0)*(1.0-smoothstep(0.52,0.74,q0)); cor=mix(cor,vec3(0.93,0.98,1.0),esp*0.75*(1.0-COLOR.a));   // um fio de espuma que vai e volta
	ALBEDO=cor; ALPHA=mix(mix(mix(0.93,0.7,smoothstep(0.0,0.5,beira)),0.38,smoothstep(0.5,0.8,q0)),0.98,COLOR.a); ROUGHNESS=0.4;
	EMISSION=cor*COLOR.a*(0.12+0.45*br);
	vec4 q=riscado(p); vec3 qc=q.rgb/max(q.a,0.01); ALBEDO=mix(ALBEDO,qc,q.a); ALPHA=max(ALPHA,q.a); EMISSION+=qc*q.a*0.35;
}
void light(){ DIFFUSE_LIGHT+=(0.45+0.55*clamp(dot(NORMAL,LIGHT),0.0,1.0))*LIGHT_COLOR*mix(1.0,ATTENUATION,0.35)/PI; }
