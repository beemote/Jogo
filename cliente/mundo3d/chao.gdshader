// CHÃO DO MUNDO 3D, pintado a pincel: "ids" diz qual pintura vai em cada ponto (assets/pintado/chao_c.jpg, 16 quadros); as beiradas se misturam
// pela parte clara/escura de cada pintura, tortas, e uma mancha grande de luz quebra a repetição.
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform sampler2D ids : filter_nearest, repeat_disable;
uniform sampler2DArray tinta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
uniform float vivo = 1.0;
global uniform vec4 riscos_area;
uniform sampler2D riscos : source_color, filter_linear, repeat_disable;
vec4 riscado(vec2 p){ vec2 u=(p-riscos_area.xy)/max(riscos_area.zw,vec2(1.0)); return (u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)?vec4(0.0):texture(riscos,u); }
varying vec3 mundo;
void vertex(){ mundo=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=mundo.xz; vec2 t=(vec2(texture(grao,p*0.17).r,texture(grao,p*0.17+0.37).r)-0.5)*0.55+(vec2(texture(grao,p*0.7).r,texture(grao,p*0.7+0.37).r)-0.5)*0.16;
	vec2 q=clamp((UV*32.0+t)*8.0-0.5,vec2(0.0),vec2(254.999)); ivec2 i=ivec2(q); vec2 f=smoothstep(0.0,1.0,fract(q));
	float W[4]={(1.0-f.x)*(1.0-f.y),f.x*(1.0-f.y),(1.0-f.x)*f.y,f.x*f.y}; float d[4]; for(int k=0;k<4;k++) d[k]=floor(texelFetch(ids,i+ivec2(k&1,k>>1),0).r*15.9375);
	vec2 gx=dFdx(p)*0.125; vec2 gy=dFdy(p)*0.125; vec3 c=vec3(0.0); float s=0.0;
	for(int k=0;k<4;k++){
		float w=W[k]; bool visto=false; for(int j=0;j<k;j++) if(d[j]==d[k]) visto=true;
		if(visto) continue;
		for(int j=k+1;j<4;j++) if(d[j]==d[k]) w+=W[j];
		vec3 a=textureGrad(tinta,vec3(p*0.125,d[k]),gx,gy).rgb; w*=0.55+dot(a,vec3(0.4)); w=w*w*w*w; c+=a*w; s+=w;
	}
	c/=max(s,0.0001);
	float g=texture(grao,p*0.021).r; float m=texture(grao,p*0.063+0.4).r; c=mix(c*vec3(0.66,0.74,0.88),c*vec3(1.02,1.02,0.96),smoothstep(0.28,0.72,g*0.6+m*0.4));   // manchas largas de luz e sombra
	float l=dot(c,vec3(0.3,0.59,0.11)); c=mix(vec3(l),c,vivo);
	c=mix(c,c*vec3(0.42,0.52,0.62),smoothstep(-0.05,-0.75,mundo.y));
	vec4 r=riscado(p); vec3 rc=r.rgb/max(r.a,0.01); ALBEDO=mix(c,rc,r.a); EMISSION=rc*r.a*0.35; ROUGHNESS=1.0;
}
void light(){ float l=smoothstep(-0.2,0.95,dot(NORMAL,LIGHT)); DIFFUSE_LIGHT+=l*ATTENUATION*LIGHT_COLOR/PI; }
