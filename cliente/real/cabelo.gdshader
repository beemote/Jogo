// CABELO, BARBA, SOBRANCELHA: mechas recortadas pela transparência, com o brilho comprido do fio.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D c:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float corte=0.32; uniform float claro=1.9; uniform float fofo=0.0;
instance uniform vec4 tinta:source_color=vec4(1.0); instance uniform float pisca=0.0;
varying vec3 fio;
void fragment(){ fio=normalize(BINORMAL);
	vec4 t=texture(c,UV); ALBEDO=mix(t.rgb*claro*COLOR.rgb*tinta.rgb,vec3(1.0),pisca); ALPHA=t.a; ALPHA_SCISSOR_THRESHOLD=corte; ALPHA_ANTIALIASING_EDGE=0.3; ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(c,0));
	ROUGHNESS=0.55; SPECULAR=0.3; if(!FRONT_FACING) NORMAL=-NORMAL; NORMAL=normalize(mix(NORMAL,normalize(vec3(NORMAL.xy*0.5,1.0)),fofo)); BACKLIGHT=t.rgb*COLOR.rgb*0.35;
}
void light(){
	float d=clamp(dot(NORMAL,LIGHT)*0.6+0.4,0.0,1.0); DIFFUSE_LIGHT+=d*d*ATTENUATION*LIGHT_COLOR/PI;
	vec3 h=normalize(LIGHT+VIEW); float bt=dot(fio,h); float s1=pow(sqrt(max(1.0-bt*bt,0.0)),70.0); SPECULAR_LIGHT+=(s1*0.22*(1.0-fofo))*clamp(dot(NORMAL,LIGHT)+0.3,0.0,1.0)*ATTENUATION*LIGHT_COLOR*(0.35+ALBEDO*2.0);
}
