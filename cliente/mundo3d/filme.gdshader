// VFX: passa os quadros de um fluido simulado (assets/vfx, feitos por blender/vfx) como um filme, com a cor vinda de uma paleta.
// Folha: R = calor (brilha) · G = luz da fumaça · B = miúdo · A = quanto tampa. O fogo SOMA luz e a fumaça TAMPA o fundo, na mesma conta.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
//DEFINE
uniform sampler2D folha : filter_linear_mipmap, repeat_disable;
uniform sampler2D rampa : source_color, filter_linear, repeat_disable;
uniform vec2 quadros = vec2(8.0,4.0);
uniform vec2 faixa = vec2(0.0,31.0);   // primeiro e último quadro
uniform float q = 0.0;            // 0..1 no filme
uniform float gira_q = 0.0;       // >0 = ciclo: quadros por segundo
uniform float brilho = 2.4;       // força da luz (passa de 1 → estoura no brilho da tela)
uniform float tampa = 1.0;        // quanto a fumaça tampa (0 = só luz)
uniform vec3 fumo : source_color = vec3(0.3);
uniform float claro = 1.0;        // luz do dia em cima da fumaça
uniform float forca = 1.0;        // 1 inteiro → 0 some comido pelas beiras
uniform float vira = 0.0;         // 0 deitado/solto · 1 de frente · 2 de frente em pé · 3 esticado no eixo X dele · 4 esticado no eixo Y dele
uniform float giro = 0.0;
uniform float calor = 1.0;         // <1 = segura o branco e deixa a cor aparecer
uniform float solido = 0.0;       // 1 = coisa de verdade (folha, pena, pedra): cor cheia com relevo
uniform float peca = 0.0;         // 1 = partícula (quadro vem da partícula)
uniform vec4 rastro = vec4(0.0);  // x=1 liga · y = onde está a ponta (0..1) · z = tamanho da cauda · w = linha da folha
uniform float perto = 0.0;        // metros que a placa anda para a câmera (sem mudar o desenho): a fumaça não corta reta no chão
uniform float macio = 0.55;       // metros para sumir perto do chão
varying float qp; varying vec4 tinta;
void vertex(){
	tinta=COLOR; qp=mix(q,INSTANCE_CUSTOM.z,peca);
	float g=giro+peca*INSTANCE_CUSTOM.x; float c=cos(g),s=sin(g);
	if(vira>0.5){ vec3 o=MODEL_MATRIX[3].xyz; float sx=length(MODEL_MATRIX[0].xyz),sy=length(MODEL_MATRIX[1].xyz); vec3 d=normalize(INV_VIEW_MATRIX[0].xyz),u=normalize(INV_VIEW_MATRIX[1].xyz);
		if(vira>3.5){ u=normalize(MODEL_MATRIX[1].xyz); vec3 olho=normalize(INV_VIEW_MATRIX[3].xyz-o); d=normalize(cross(u,olho)); }
		else if(vira>2.5){ d=normalize(MODEL_MATRIX[0].xyz); vec3 olho=normalize(INV_VIEW_MATRIX[3].xyz-o); u=normalize(cross(olho,d)); if(u.y<0.0) u=-u; }
		else if(vira>1.5){ u=normalize(mix(vec3(0.0,1.0,0.0),u,0.35)); }
		vec2 p=VERTEX.xy; p=vec2(p.x*c-p.y*s,p.x*s+p.y*c); vec3 w=o+d*p.x*sx+u*p.y*sy; VERTEX=(VIEW_MATRIX*vec4(w,1.0)).xyz; float dc=max(0.5,-VERTEX.z); VERTEX*=max(0.3,1.0-perto/dc); MODELVIEW_MATRIX=mat4(1.0); }
	else if(peca<0.5&&giro!=0.0){ VERTEX.xz=vec2(VERTEX.x*c-VERTEX.z*s,VERTEX.x*s+VERTEX.z*c); }
}
vec4 quadro(float n,vec2 uv){ vec2 m=vec2(mod(n,quadros.x),floor(n/quadros.x+0.001)); vec2 b=0.6/vec2(textureSize(folha,0))*quadros; return textureGrad(folha,(m+clamp(uv,b,1.0-b))/quadros,dFdx(uv)/quadros,dFdy(uv)/quadros); }
void fragment(){
	vec4 t; vec2 uv=UV;
	if(rastro.x>0.5){ float x=1.0-(rastro.y-uv.x)/max(rastro.z,0.01); float ok=step(0.0,x)*step(x,1.0); t=texture(folha,vec2(clamp(x,0.002,0.998),(rastro.w+clamp(uv.y,0.01,0.99))/quadros.y))*ok; }
	else { float n=faixa.y-faixa.x+1.0; float f=gira_q>0.0?mod(TIME*gira_q+q*n,n):clamp(qp,0.0,1.0)*(n-1.0); float a=floor(f); float b=gira_q>0.0?mod(a+1.0,n):min(a+1.0,n-1.0); t=mix(quadro(faixa.x+a,uv),quadro(faixa.x+b,uv),f-a); }
	t.a=max(t.a,t.r*0.92);   // o que brilha também tampa: a cor não lava no sol
	float v=forca*tinta.a; float come=(1.0-v); 
	float a=t.a*smoothstep(come*1.02-0.22,come*1.02+0.06,t.a*0.55+t.b*0.2+t.r*0.3+0.02)*smoothstep(0.0,0.18,v);
	float h=clamp(t.r*mix(0.55,1.0,v)*calor,0.0,1.0);
#ifdef MACIO
	float pz=texture(fundo,SCREEN_UV).r; vec4 pv=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,pz,1.0); float dist=VERTEX.z-pv.z/pv.w; if(macio>0.0) a*=smoothstep(0.0,macio,dist);
#endif
	vec3 luz=texture(rampa,vec2(h*0.98+0.01,0.5)).rgb; luz*=luz*0.35+0.65; float qh=smoothstep(0.03,0.42,h);
	vec3 som=mix(fumo,luz,solido)*tinta.rgb*(0.30+0.95*t.g)*claro;
	if(solido>0.5){ som=texture(rampa,vec2(clamp(0.22+t.g*0.62,0.0,1.0),0.5)).rgb*tinta.rgb*mix(claro,1.0,0.35); ALBEDO=(som+luz*h*brilho)*a; ALPHA=a; }
	else { ALBEDO=(som*(1.0-qh)*tampa+luz*qh*brilho*(0.35+h)*tinta.rgb)*a; ALPHA=clamp(a*mix(tampa,mix(0.62,0.80,claro)*smoothstep(0.0,0.25,brilho),qh),0.0,1.0); }
}
