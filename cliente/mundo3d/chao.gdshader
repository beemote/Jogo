// CHÃO DO MUNDO 3D: a foto reduzida dos ladrilhos do mapa (cores certas de cada bioma, estrada e mancha) com um grão pintado por cima.
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D tex : filter_linear, repeat_disable;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
uniform float vivo = 1.0;
varying vec3 mundo;
void vertex(){ mundo=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p=mundo.xz; float g=texture(grao,p*0.045).r; float f=texture(grao,p*0.31).r;
	vec2 t=(vec2(texture(grao,p*0.21).r,texture(grao,p*0.21+0.37).r)-0.5)*0.022;   // borda dos ladrilhos torta (parece pintada à mão)
	vec3 c=texture(tex,clamp(UV+t,0.002,0.998)).rgb;
	float l=dot(c,vec3(0.3,0.59,0.11)); c=mix(vec3(l),c,vivo);
	c*=0.78+0.24*g+0.16*f;
	ALBEDO=mix(c,c*vec3(0.55,0.66,0.72),smoothstep(-0.25,-0.75,mundo.y)*step(mundo.y,-0.05)); ROUGHNESS=1.0;
}
void light(){ float l=clamp(dot(NORMAL,LIGHT)*0.6+0.4,0.0,1.0); DIFFUSE_LIGHT+=l*ATTENUATION*LIGHT_COLOR/PI; }
