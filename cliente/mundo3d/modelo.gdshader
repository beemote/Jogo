// Material único de TODOS os modelos do jogo: a cor vem do vértice (pintada no Blender).
// (no modo Compatibility do Godot 4.3 o ALBEDO já é em sRGB: não converter)
// UV.x = quanto balança com o vento · UV.y = quanto brilha sozinho
shader_type spatial;
render_mode cull_disabled, specular_disabled;
global uniform float vento_forca;
uniform vec4 tinta : source_color = vec4(1.0);       // cor por cima (monstro de elite, apagado…)
uniform vec4 pisca : source_color = vec4(1.0,1.0,1.0,0.0); // clarão ao levar dano
varying vec3 cor; varying float luz_propria;
void vertex(){
	vec3 m=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz; vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float f=UV.x*vento_forca; float t=TIME*1.7+m.x*0.6+m.z*0.4;
	vec3 d=vec3(sin(t)+0.4*sin(t*2.3+w.y*1.5+w.x), 0.25*sin(t*1.9+w.x*2.0), 0.6*cos(t*0.9)+0.3*sin(t*2.7+w.z*2.0))*0.055*f*(0.4+min(w.y-m.y,5.0)*0.35);
	VERTEX+=(inverse(MODEL_MATRIX)*vec4(d,0.0)).xyz;
	cor=COLOR.rgb; luz_propria=1.0-UV.y; // (o glTF inverte o V)
}
void fragment(){
	vec3 c=mix(cor*tinta.rgb,pisca.rgb,pisca.a);
	ALBEDO=c*(1.0-0.14*smoothstep(0.7,1.0,min(c.r,min(c.g,c.b)))); ROUGHNESS=1.0; EMISSION=c*(luz_propria*1.6+pisca.a*0.6);
	if(tinta.a<0.99){ if(fract(dot(floor(FRAGCOORD.xy),vec2(0.5,0.25))+0.125)>tinta.a) discard; }
}
void light(){
	float l=clamp(dot(NORMAL,LIGHT)*0.6+0.4,0.0,1.0);
	DIFFUSE_LIGHT+=l*ATTENUATION*LIGHT_COLOR/PI;
}
