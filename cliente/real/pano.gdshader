// PANO, COURO, METAL, MADEIRA… no estilo pintado: a cor e a luz das quinas vêm do vértice; a textura só dá uma pincelada bem leve por cima.
shader_type spatial;
render_mode cull_back;
uniform sampler2D c:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D r:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float vezes=1.0; uniform float claro=1.55; uniform float relevo=1.0; uniform float penugem=0.0; uniform float brilho=0.0; uniform float cinza=0.0; uniform float metal=0.0;
instance uniform vec4 tinta:source_color=vec4(1.0); instance uniform float pisca=0.0;
void fragment(){
	vec2 u=UV*vezes*0.6; float g=dot(texture(c,u,2.0).rgb,vec3(0.33))/max(dot(textureLod(c,u,9.0).rgb,vec3(0.33)),0.02);
	vec2 pq=UV*vec2(5.0,1.6); float p1=dot(textureLod(c,pq*0.21,3.5).rgb,vec3(0.33))/max(dot(textureLod(c,pq,9.0).rgb,vec3(0.33)),0.02); p1=floor(clamp(p1,0.4,1.6)*7.0+0.5)/7.0;   // pincelada larga em degraus
	vec3 a=COLOR.rgb*mix(1.0,g,0.42)*mix(1.0,p1,mix(0.55,0.35,metal))*tinta.rgb; vec3 w=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
	a*=mix(vec3(0.80,0.82,0.96),vec3(1.08,1.04,0.96),w.y*0.5+0.5);   // sombra fria embaixo, luz quente em cima
	a*=mix(1.0,0.50,metal); a=mix(vec3(dot(a,vec3(0.33))),a,mix(1.12,1.25,metal));
	float risco=smoothstep(0.35,0.75,w.y*0.6+0.35*sin(w.x*5.0+UV.y*3.0)); a=mix(a,a*1.7+0.04,metal*risco); a*=1.0-metal*0.25*(1.0-risco);   // reflexo pintado do metal
	ALBEDO=mix(a,vec3(1.0),pisca); ROUGHNESS=mix(0.92,0.42,metal); METALLIC=metal*0.25; SPECULAR=mix(0.18,0.6,metal);
	NORMAL_MAP=texture(n,u,1.5).rgb; NORMAL_MAP_DEPTH=relevo*0.18; EMISSION=COLOR.rgb*brilho+vec3(pisca*0.6)+a*pow(1.0-max(dot(NORMAL,VIEW),0.0),4.0)*0.2;
}
void light(){ float l=dot(NORMAL,LIGHT); float d=smoothstep(-0.35,0.95,l); DIFFUSE_LIGHT+=d*ATTENUATION*LIGHT_COLOR/PI;
	vec3 h=normalize(LIGHT+VIEW); SPECULAR_LIGHT+=pow(max(dot(NORMAL,h),0.0),mix(12.0,46.0,metal))*mix(0.03,0.55,metal)*max(l,0.0)*ATTENUATION*LIGHT_COLOR; }
