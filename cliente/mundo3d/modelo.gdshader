// Material único de TODOS os modelos do mundo, pintado a pincel: a cor vem do vértice (pintada no Blender, em sRGB) e COLOR.a diz qual pincelada
// (assets/pintado/peca_c.jpg: madeira, muro, telha, casca…) vai por cima, nas medidas da peça (UV2, em metros).
// UV.x = quanto balança com o vento · UV.y = quanto brilha sozinho
shader_type spatial;
render_mode cull_disabled, specular_disabled;
global uniform float vento_forca; global uniform vec4 luz_base;
uniform sampler2DArray pincel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D folhinhas : filter_linear_mipmap_anisotropic, repeat_enable;   // R recorte · G luz (blender/pintar_folhas.py)
uniform vec4 tinta : source_color = vec4(1.0);       // cor por cima (monstro de elite, apagado…)
uniform vec4 pisca : source_color = vec4(1.0,1.0,1.0,0.0); // clarão ao levar dano
uniform float pintado = 1.0;
varying vec3 cor; varying float luz_propria; varying flat float mat; varying float alt; varying vec3 macia; varying float miolo; varying float lamina; varying vec3 onde; varying flat float corre;
void vertex(){
	vec3 m=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz; vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float f=UV.x*vento_forca; float t=TIME*1.7+m.x*0.6+m.z*0.4;
	vec3 d=vec3(sin(t)+0.4*sin(t*2.3+w.y*1.5+w.x), 0.25*sin(t*1.9+w.x*2.0), 0.6*cos(t*0.9)+0.3*sin(t*2.7+w.z*2.0))*0.055*f*(0.4+min(w.y-m.y,5.0)*0.35);
	mat=min(floor(COLOR.a*16.0),15.0); alt=w.y-m.y;
	macia=(MODELVIEW_MATRIX*vec4(normalize(vec3(VERTEX.x,1.2+abs(VERTEX.y)*0.25,VERTEX.z)),0.0)).xyz;   // folhagem: luz macia da copa inteira
	VERTEX+=(inverse(MODEL_MATRIX)*vec4(d,0.0)).xyz;
	cor=pow(COLOR.rgb,vec3(2.2*luz_base.a)); luz_propria=1.0-UV.y; miolo=step(0.005,luz_propria)*step(luz_propria,0.035); luz_propria*=1.0-miolo; lamina=step(0.045,luz_propria)*step(luz_propria,0.075); luz_propria*=1.0-lamina; corre=abs(luz_propria-0.41)<0.004?1.0:0.0; onde=w; if(corre>0.5) luz_propria=0.13; // (o glTF inverte o V)
}
void fragment(){
	vec3 fc=normalize(cross(dFdy(VERTEX),dFdx(VERTEX))); if(dot(fc,VIEW)<0.0) fc=-fc;   // os modelos não trazem normais: a luz é por face, sempre virada para quem olha
	vec3 nn=normalize(NORMAL); if(dot(nn,fc)<0.0) nn=-nn; nn=dot(nn,fc)>0.3?nn:fc;   // curva redonda gravada no modelo (blender/suavizar.py); quina de verdade continua quina
	bool folha=mat>14.5; float fl=1.0;
	if(folha&&lamina<0.5){ vec4 h=texture(folhinhas,UV2*0.80); if(miolo<0.5&&h.r<0.38) discard; fl=mix(0.62,1.38,h.g*mix(0.75,1.0,h.r)); }
	NORMAL=folha?normalize(mix(nn,normalize(macia),0.72)):nn;
	const float R[16]={0.4,0.55,0.55,0.35,0.42,0.38,0.42,0.6,0.55,0.5,0.8,0.7,0.5,0.45,0.42,0.6};
	vec3 k=pow(texture(pincel,vec3(UV2*R[int(mat)],mat)).rgb,vec3(2.2))/0.214; k=mix(vec3(1.0),k,pintado*(1.0-luz_propria)*(mat>14.5?0.35:0.85));
	vec3 c=mix(cor*k*tinta.rgb,pisca.rgb,pisca.a); vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
	c*=mix(vec3(fl),vec3(fl,fl*fl*0.35+fl*0.65,fl*0.92),0.6); c*=mix(vec3(0.80,0.80,1.0),vec3(1.07,1.04,0.96),n.y*0.5+0.5); c*=mix(vec3(0.72,0.72,0.86),vec3(1.0),smoothstep(0.0,0.9,alt+luz_propria+(mat>14.5?0.55:0.0)));   // frio embaixo, quente em cima, pé escuro
	if(corre>0.5){ float par=1.0-smoothstep(0.5,0.9,abs(n.y)); float desce=sin(onde.y*17.0+TIME*11.0+sin(onde.x*9.0)+sin(onde.z*8.0)); vec2 q=onde.xz; float anel=sin(q.x*7.0+sin(q.y*5.0+TIME*1.7)*1.6+TIME*1.3)*sin(q.y*8.0+sin(q.x*6.0-TIME*1.4)*1.5-TIME*1.1);
		c=mix(c*(0.92+0.35*smoothstep(0.35,0.75,abs(anel))),c*(0.98+0.26*desce),par); }   // fonte: a água desce pelos jatos e ondula na bacia
	ALBEDO=c; ROUGHNESS=1.0; EMISSION=c*(luz_propria*2.2+pisca.a*0.6)+c*luz_base.rgb;
	if(tinta.a<0.99){ if(fract(dot(floor(FRAGCOORD.xy),vec2(0.5,0.25))+0.125)>tinta.a) discard; }
}
void light(){
	float l=dot(NORMAL,LIGHT); if(mat>14.5) l=l*0.75+0.25;
	DIFFUSE_LIGHT+=smoothstep(-0.2,0.95,l)*ATTENUATION*LIGHT_COLOR/PI;
}
