// GELO das habilidades: cristal cheio, com faces pintadas, miolo claro, veios e beirada branca. "forca" 1→0 = racha e some.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform sampler2D rampa : source_color, filter_linear, repeat_disable;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
uniform float forca = 1.0;
uniform float claro = 1.0;
uniform vec3 sol = vec3(0.4,0.8,0.3);
varying vec3 loc; varying vec3 mundo;
void vertex(){ loc=VERTEX; mundo=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec3 N=normalize((INV_VIEW_MATRIX*vec4(normalize(cross(dFdx(VERTEX),dFdy(VERTEX))),0.0)).xyz); if(dot(N,(INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz)<0.0) N=-N;
	float n=texture(grao,mundo.xz*0.7+mundo.y*vec2(0.35,0.9)).r, n2=texture(grao,loc.xy*2.3+loc.z).r; if(n2<(1.0-forca)*1.1-0.05) discard;
	float l=dot(N,normalize(sol))*0.5+0.5; float f=1.0-abs(dot(N,normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz)));
	float h=0.12+l*0.52+smoothstep(0.55,0.75,n)*0.16+pow(f,3.0)*0.35-smoothstep(0.35,0.0,loc.y)*0.14; float k=h*6.0; h=mix(h,(floor(k)+smoothstep(0.3,0.7,fract(k)))/6.0,0.6);
	vec3 c=texture(rampa,vec2(clamp(h,0.05,0.99),0.5)).rgb; ALBEDO=c*mix(0.75,1.08,claro)*(1.0+0.7*smoothstep(0.86,1.0,h));
}
