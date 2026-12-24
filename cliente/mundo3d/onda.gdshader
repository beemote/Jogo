// VFX: onda de choque pintada no chão — crista nítida que corre para fora e línguas que se desfazem atrás dela. Cor da paleta.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D rampa : source_color, filter_linear, repeat_disable;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
uniform float q = 0.0;
uniform float brilho = 2.0;
uniform float semente = 0.0;
void fragment(){
	vec2 p=UV*2.0-1.0; float r=length(p); vec2 d=p/max(r,0.001); float cor=0.93; float larg=mix(0.42,0.10,q);
	float n1=texture(grao,d*0.55+vec2(semente,r*0.10-q*0.35)).r, n2=texture(grao,d*1.35+vec2(r*0.22-q*0.6,semente)).r; float n=n1*0.6+n2*0.4;
	float fora=cor-0.035*n2; float x=clamp((fora-r)/larg,-1.0,1.0);          // 0 na crista, 1 no fim da cauda
	float aa=max(fwidth(r),0.002); float borda=smoothstep(0.0,aa*1.5,fora-r);
	float lingua=smoothstep(0.02,0.10,n*1.25-x*0.95-q*0.42+0.12)*step(0.0,x)*borda*step(x,0.999);
	float crista=smoothstep(0.16,0.10,x)*borda; float h=max(crista*0.95,(1.0-x)*0.62+(n-0.5)*0.5); float k=h*4.0; h=mix(h,(floor(k)+smoothstep(0.35,0.65,fract(k)))/4.0,0.75);
	float some=smoothstep(1.0,0.55,q); float a=max(crista*smoothstep(q*1.15-0.25,q*1.15,n+0.12),lingua*0.85)*some;
	vec3 c=texture(rampa,vec2(clamp(0.22+h*0.72,0.0,0.99),0.5)).rgb; ALBEDO=c*mix(0.9,brilho,smoothstep(0.6,1.0,h))*a; ALPHA=a*0.82;
}
