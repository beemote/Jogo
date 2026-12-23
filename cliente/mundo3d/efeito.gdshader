// Material dos EFEITOS (habilidades): luz própria, some aos poucos (forca), beira mais acesa (esferas e domos)
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 cor2 : source_color = vec4(1.0);
uniform float forca = 1.0;
uniform float beira = 0.0;   // 1 = só a beira (domo)
varying vec3 c; varying vec3 nm;
void vertex(){ c=COLOR.rgb; nm=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	float f=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),1.6);
	ALBEDO=c*mix(cor2.rgb,cor.rgb,mix(clamp(dot(normalize(nm),normalize(vec3(-0.4,0.8,0.5)))*0.6+0.45,0.0,1.0),f,beira));
	ALPHA=clamp(forca,0.0,1.0)*mix(0.95,0.12+0.85*f,beira);
}
