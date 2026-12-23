// TECIDO, COURO, METAL, PELO…: textura sem emenda (cor, relevo, aspereza) pintada com a cor do vértice.
shader_type spatial;
render_mode cull_back;
uniform sampler2D c:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D r:hint_default_white,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float vezes=1.0; uniform float claro=1.55; uniform float relevo=1.0; uniform float penugem=0.0; uniform float brilho=0.0; uniform float cinza=0.0;
instance uniform vec4 tinta:source_color=vec4(1.0); instance uniform float pisca=0.0;
void fragment(){
	vec2 u=UV*vezes; vec3 k=texture(r,u).rgb; vec3 a=texture(c,u).rgb; a=mix(a,vec3(dot(a,vec3(0.4,0.45,0.15))),cinza)*claro*COLOR.rgb; float m=k.b;
	ALBEDO=mix(a*tinta.rgb,vec3(1.0),pisca); ROUGHNESS=k.g; METALLIC=m; AO=k.r; AO_LIGHT_AFFECT=0.35; NORMAL_MAP=texture(n,u).rgb; NORMAL_MAP_DEPTH=relevo; SPECULAR=0.4;
	RIM=penugem; RIM_TINT=0.7; EMISSION=COLOR.rgb*brilho+vec3(pisca*0.6);
}
