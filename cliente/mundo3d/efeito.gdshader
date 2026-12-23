// PEÇAS SÓLIDAS DOS EFEITOS (cristal, pedra, espinho, escudo, bicho de luz): faces pintadas, quina acesa e miolo de luz; somem comidas pelo ruído.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 cor2 : source_color = vec4(1.0);
uniform float forca = 1.0;
uniform float beira = 0.0;   // 1 = só a beira (vidro, espírito)
uniform float bruto = 0.0;   // 1 = pedra: a cor dela, com sombra de verdade
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
varying vec3 c; varying vec3 o;
void vertex(){ c=COLOR.rgb; o=VERTEX; }
void fragment(){
	vec3 n=normalize(cross(dFdy(VERTEX),dFdx(VERTEX))); if(dot(n,VIEW)<0.0) n=-n; vec3 w=normalize((INV_VIEW_MATRIX*vec4(n,0.0)).xyz);
	float f=pow(1.0-abs(dot(n,normalize(VIEW))),1.7); float g=texture(grao,o.xy*0.35+o.z*0.23).r; float l=clamp(dot(w,normalize(vec3(-0.45,0.8,0.45)))*0.5+0.5,0.0,1.0);
	vec3 k=mix(cor2.rgb*0.55,cor2.rgb,smoothstep(0.1,0.5,l)); k=mix(k,cor.rgb,smoothstep(0.55,1.05,l)); k*=0.82+0.40*g; k=mix(k,c*mix(cor2.rgb,vec3(0.62,0.54,0.50),0.75)*(0.28+0.95*l)*(0.75+0.5*g),bruto);
	k+=mix(cor.rgb,vec3(1.0),0.45)*f*(1.0-bruto)*0.45; k+=cor.rgb*beira*(0.35+1.6*f); ALBEDO=k*mix(c,vec3(1.0),0.25)*mix(1.12,1.0,bruto);
	float come=(1.0-forca)*1.1; float a=smoothstep(come-0.16,come+0.02,g+0.08); ALPHA=a*mix(1.0,0.22+1.1*f,beira)*smoothstep(0.0,0.12,forca);
}
