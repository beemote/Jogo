// PELE: foto da pele, poros, brilho de oleosidade na testa e luz que atravessa (sangue por baixo).
shader_type spatial;
uniform sampler2D c:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
instance uniform vec4 tinta:source_color=vec4(1.0); instance uniform float pisca=0.0;
void fragment(){
	vec3 a=texture(c,UV,2.2).rgb; a=mix(a,textureLod(c,UV,7.0).rgb,0.35); a=mix(vec3(dot(a,vec3(0.33))),a,1.25)*1.12; float l=dot(a,vec3(0.3,0.59,0.11)); float fora=clamp(distance(COLOR.rgb,vec3(1.0))*1.4,0.0,1.0);
	a=mix(a,vec3(l)*1.25,fora*0.8)*COLOR.rgb*vec3(0.90,0.82,0.76); ALBEDO=mix(a*tinta.rgb,vec3(1.0),pisca); ROUGHNESS=0.85; SPECULAR=0.42; NORMAL_MAP=texture(n,UV).rgb; NORMAL_MAP_DEPTH=0.0;
	 EMISSION=vec3(pisca*0.6);
}
void light(){
	float d=dot(NORMAL,LIGHT); vec3 w=vec3(0.38,0.16,0.10); vec3 q=clamp((vec3(d)+w)/(1.0+w),0.0,1.0); DIFFUSE_LIGHT+=q*q*(3.0-2.0*q)*ATTENUATION*LIGHT_COLOR/PI;
	vec3 h=normalize(LIGHT+VIEW); float nh=max(dot(NORMAL,h),0.0); float s=pow(nh,38.0)*0.05+pow(nh,10.0)*0.03; SPECULAR_LIGHT+=s*max(d,0.0)*ATTENUATION*LIGHT_COLOR*SPECULAR_AMOUNT;
}
