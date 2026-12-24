// VFX EM VOLUME: bolas de fogo, fumaça e energia com relevo e traço pintado (faixas de cor), que incham, racham e se desfazem.
// Uma nuvem inteira é UM MultiMesh: cada bola lê a própria semente, atraso e tamanho; o relógio é só o "q". Nada de foto nem de placa virada para a câmera.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, fog_disabled;
uniform sampler2D rampa : source_color, filter_linear, repeat_disable;
uniform vec3 fumo : source_color = vec3(0.3);
uniform float q = 0.0;          // 0..1 da camada
uniform float calor = 1.0;      // 0 = só fumaça/poeira · 1 = fogo que vira fumaça · 2 = energia (não faz fumaça)
uniform float brilho = 2.2;
uniform float claro = 1.0;      // luz do dia
uniform float espalha = 1.0;    // metros que as bolas andam para fora
uniform float sobe = 0.6;
uniform float peca = 0.0;       // 1 = partícula (idade vem dela)
uniform float ciclo = 0.0;      // >0 = labareda sem fim: voltas por segundo
uniform float estica = 1.0;     // língua de fogo: afina para cima
uniform float tampa = 1.0;      // quanto a fumaça tampa
uniform vec3 sol = vec3(0.4,0.8,0.3);
varying vec3 loc; varying vec3 nn; varying float id; varying float se;
float hs(vec3 p){ p=fract(p*0.3183099+vec3(0.71,0.113,0.419)); p*=17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float ru(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.0-2.0*f); return mix(mix(mix(hs(i),hs(i+vec3(1,0,0)),f.x),mix(hs(i+vec3(0,1,0)),hs(i+vec3(1,1,0)),f.x),f.y),mix(mix(hs(i+vec3(0,0,1)),hs(i+vec3(1,0,1)),f.x),mix(hs(i+vec3(0,1,1)),hs(i+vec3(1,1,1)),f.x),f.y),f.z); }
float gomo(vec3 d){ float a=abs(ru(d*2.1+se*13.0+vec3(0.0,-id*1.4,0.0))*2.0-1.0); float b=abs(ru(d*4.6+se*31.0+vec3(0.0,-id*2.2,0.0))*2.0-1.0); a=a*a*(3.0-2.0*a); return a*0.34+b*0.12; }   // gomos redondos, como nuvem pintada
vec3 pele(vec3 d){ return d*(0.76+gomo(d)); }
void vertex(){
	vec4 c=INSTANCE_CUSTOM; float tam=1.0; vec3 vai=vec3(0.0);
	if(peca>0.5){ id=c.y; se=fract(c.z*7.31+float(INSTANCE_ID)*0.137); }
	else { se=c.x; id=ciclo>0.0?fract(TIME*ciclo*(0.8+0.4*c.x)+c.y):clamp((q-c.y)/max(0.05,1.0-c.y),0.0,1.0);
		tam=ciclo>0.0?smoothstep(0.0,0.18,id)*(1.0-id*0.75):(1.0-exp(-id*11.0))*(0.82+0.30*id); if(ciclo<=0.0&&q<=c.y) tam=0.0;
		vec3 d=COLOR.rgb*2.0-1.0; vai=d*vec3(1.0,0.75,1.0)*espalha*(1.0-exp(-id*6.5))*c.w+vec3(0.0,sobe*(ciclo>0.0?id:id*id),0.0); }
	vec3 d=normalize(VERTEX); vec3 t=normalize(cross(d,abs(d.y)<0.9?vec3(0.0,1.0,0.0):vec3(1.0,0.0,0.0))); vec3 b=cross(d,t); const float PQ=0.10;
	vec3 p=pele(d),pt=pele(normalize(d+t*PQ)),pb=pele(normalize(d+b*PQ)); vec3 n=normalize(cross(pt-p,pb-p)); if(dot(n,d)<0.0) n=-n;
	if(estica>1.01){ float y=d.y*0.5+0.5; p.xz*=mix(1.0,0.16,y*y); p.y*=estica; p.xz+=vec2(sin(TIME*9.0+se*20.0+y*4.0),cos(TIME*7.6+se*17.0+y*3.5))*0.13*y*y; n=normalize(vec3(n.x,n.y*0.5,n.z)); }
	n=normalize(mix(n,d,0.45)); if(ciclo<=0.0&&peca<0.5) tam*=1.0-0.45*smoothstep(0.62,1.0,id); loc=d; VERTEX=p*tam; mat3 M=mat3(MODEL_MATRIX); VERTEX+=inverse(M)*vai; nn=normalize(M*n); NORMAL=n;
}
void fragment(){
	vec3 N=normalize(nn); vec3 V=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz); float f=1.0-clamp(dot(N,V),0.0,1.0);
	float r=ru(loc*3.4+vec3(se*19.0,-id*3.0+se*7.0,se*5.0))*0.62+ru(loc*7.5+vec3(se*3.0,-id*4.0,se*23.0))*0.38;
	bool lingua=estica>1.01; if(lingua) r=ru(vec3(loc.x*2.2,loc.y*1.3-TIME*3.2,loc.z*2.2)+se*19.0);
	// desfaz: buracos que crescem, com beirada nítida
	float come=smoothstep(calor>1.5?0.32:0.50,1.0,id); if(lingua) come=smoothstep(-0.1,1.25,loc.y+id*0.7)*0.62; else if(ciclo>0.0) come=smoothstep(0.55,1.0,id); float falta=r-(come*1.12-0.08); if(falta<0.0) discard;
	// calor: branco no nascimento, some de fora para dentro
	float h=0.0; if(calor>0.01){ float vive=calor>1.5?1.0-id*0.62:1.12-smoothstep(0.02,0.52,id)*1.18; if(lingua) vive=0.98-(loc.y*0.5+0.5)*0.42-id*0.25; else if(ciclo>0.0) vive=1.02-id*0.55; h=vive-(f*0.30)+(r-0.5)*(lingua?0.45:0.75)-(lingua?0.0:N.y*0.10); h=clamp(h,0.0,1.0); }
	float p=h*5.0; float fx=(floor(p)+smoothstep(0.30,0.70,fract(p)))/5.0; h=mix(h,fx,0.72);   // faixas pintadas
	vec3 fogo=texture(rampa,vec2(clamp(0.24+h*0.75,0.0,0.99),0.5)).rgb; fogo*=mix(0.95,brilho,smoothstep(0.55,1.0,h));
	float l=dot(N,normalize(sol))*0.5+0.5+(r-0.5)*0.30; float lb=smoothstep(0.18,0.46,l)*0.42+smoothstep(0.52,0.66,l)*0.34+smoothstep(0.80,0.92,l)*0.24;   // sombra macia, meio-tom e luz, com pincelada
	vec3 som=mix(fumo*vec3(0.50,0.46,0.60),fumo*vec3(1.90,1.74,1.55),lb)*mix(0.55,1.0,claro); som=mix(som,texture(rampa,vec2(0.62,0.5)).rgb,(1.0-smoothstep(0.25,0.62,id))*smoothstep(0.55,0.15,l)*step(0.01,calor)*0.55);   // o fogo ainda clareia a fumaça por baixo
	float quente=calor>1.5||lingua?1.0:smoothstep(0.10,0.24,h)*step(0.01,calor);
	vec3 c=mix(som,fogo,quente); if(calor>0.01) c=mix(texture(rampa,vec2(0.80,0.5)).rgb*brilho*0.8,c,smoothstep(0.0,0.07,falta+(calor>1.5?0.0:smoothstep(0.30,0.5,id)*0.07)+step(come,0.001)));   // a beirada que racha acende
	ALBEDO=c; float leve=1.0-quente; ALPHA=clamp(mix(1.0,smoothstep(1.0,0.42,f)*(1.0-0.55*smoothstep(0.45,1.0,id))*tampa,leve),0.0,1.0)*smoothstep(0.0,mix(0.02,0.16,leve),falta);
}
