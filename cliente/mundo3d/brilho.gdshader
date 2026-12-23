// LUZ PINTADA DOS EFEITOS: um quadrado liso vira clarão, onda de choque, círculo mágico, rastro de golpe, coluna de luz, redemoinho, labareda ou raio.
// modo: 0 clarão · 1 onda · 2 círculo mágico · 3 rastro de golpe · 4 queimado no chão · 5 coluna · 6 redemoinho · 7 labareda · 8 raio · 9 cúpula vista de cima
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
uniform int modo = 0;
uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 cor2 : source_color = vec4(1.0);
uniform float forca = 1.0;      // 1 = inteiro, 0 = sumiu (some comido pelo ruído, como tinta)
uniform float anda = 1.0;       // quanto já varreu (rastro de golpe)
uniform float arco = 3.4;       // tamanho do rastro, em radianos
uniform float semente = 0.0;
uniform float vira = 0.0;       // 1 = sempre de frente para a câmera; 2 = de frente, mas em pé
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
float n1(vec2 p){ return texture(grao,p).r; }
void vertex(){
	if(vira>0.5){ mat4 mv; vec3 o=MODEL_MATRIX[3].xyz; float sx=length(MODEL_MATRIX[0].xyz); float sy=length(MODEL_MATRIX[1].xyz);
		vec3 dir=normalize(INV_VIEW_MATRIX[0].xyz); vec3 up=vira>1.5?vec3(0.0,1.0,0.0):normalize(INV_VIEW_MATRIX[1].xyz); vec3 fr=normalize(cross(dir,up));
		mv[0]=vec4(dir*sx,0.0); mv[1]=vec4(up*sy,0.0); mv[2]=vec4(fr,0.0); mv[3]=vec4(o,1.0); MODELVIEW_MATRIX=VIEW_MATRIX*mv; }
}
float traco(float d,float w){ return smoothstep(w,w*0.35,abs(d)); }
float quad(vec2 p,float g,float t){ float c=cos(g),s=sin(g); p=vec2(p.x*c-p.y*s,p.x*s+p.y*c); return max(abs(p.x),abs(p.y))-t; }
void fragment(){
	vec2 p=UV*2.0-1.0; float r=length(p); float a=atan(p.y,p.x); float t=TIME+semente*7.0; float m=0.0; float quente=0.0; float ru=n1(p*0.22+vec2(semente,t*0.05));
	if(modo==0){ m=pow(clamp(1.0-r,0.0,1.0),1.7)*1.25; quente=m; float raios=n1(vec2(a*0.32+semente,0.3+t*0.03)); m+=smoothstep(0.55,0.75,raios)*smoothstep(1.0,0.15,r)*0.45; }
	else if(modo==1){ float w=n1(vec2(a*0.48+semente,r*0.30-t*0.10)); float rr=r+(w-0.5)*0.16; m=smoothstep(0.42,0.84,rr)*smoothstep(0.985,0.87,rr); m*=0.55+0.9*smoothstep(0.35,0.7,w); quente=smoothstep(0.74,0.86,rr)*smoothstep(0.95,0.88,rr); m+=quente*0.6; }
	else if(modo==2){
		float g=t*0.25; float w=0.010; m=traco(r-0.955,w*1.5)+traco(r-0.90,w*0.7)+traco(r-0.62,w)+traco(r-0.585,w*0.6)+traco(r-0.24,w);
		if(r<0.60) m+=traco(quad(p,g,0.405),w)+traco(quad(p,g+0.785,0.405),w);
		float s=(a-g*0.6)/6.28318*28.0; float id=mod(floor(s),28.0); vec2 q=vec2(fract(s),(r-0.67)/0.18);
		if(q.y>0.0&&q.y<1.0&&q.x>0.16&&q.x<0.84){ vec2 c=vec2((q.x-0.16)/0.68*3.0,q.y*4.0); vec2 cc=floor(c); vec2 f=abs(fract(c)-0.5); float h=fract(sin(dot(vec2(id,cc.x+cc.y*3.0),vec2(12.9,78.2)))*43758.5); float h2=fract(h*17.3); if(h>0.42) m+=smoothstep(0.24,0.12,h2>0.5?f.x:f.y); }
		float s2=(a+g)/6.28318*48.0; m+=smoothstep(0.30,0.18,abs(fract(s2)-0.5))*step(0.905,r)*step(r,0.945)*0.8;
		m*=0.72+0.5*n1(vec2(a*0.3,t*0.12)); quente=m*0.55; m+=(0.10+0.42*pow(r,3.0))*step(r,0.96)*(0.45+0.9*ru)+smoothstep(1.0,0.955,r)*smoothstep(0.80,0.955,r)*0.45; m*=smoothstep(1.0,0.965,r); }
	else if(modo==3){
		float cab=anda*(arco+0.6)-0.2; float x=cab-(mod(a+3.14159,6.28318)); float q=clamp(x/arco,0.0,1.0); float vivo=step(0.0,x)*step(x,arco); float cauda=pow(1.0-q,1.35);
		float meio=0.80-0.05*q; float larg=0.17*(1.0-0.75*q)*smoothstep(0.0,0.10,q+0.02); float d=(r-meio); float f=n1(vec2(a*0.30+semente,r*2.6+semente*3.0));
		float corpo=smoothstep(larg*1.9,0.0,d<0.0?-d*0.62:d*1.7); m=corpo*(0.35+1.15*smoothstep(0.30,0.72,f))*cauda*vivo; quente=smoothstep(0.055,0.0,abs(d-larg*0.18))*cauda*vivo; m+=quente; }
	else if(modo==4){ float w=n1(vec2(a*0.32+semente,semente))-0.5; m=smoothstep(0.98,0.42,r+w*0.55)*(0.5+0.6*ru); }
	else if(modo==5){ float f=n1(vec2(p.x*0.55+semente,p.y*0.13+t*0.42)); float b=exp(-p.x*p.x*5.0); m=b*smoothstep(-1.0,-0.72,-p.y+0.02)*smoothstep(1.0,-0.4,-p.y)*(0.45+0.9*smoothstep(0.35,0.7,f)); quente=exp(-p.x*p.x*38.0)*m; }
	else if(modo==6){ float b=a+log(max(r,0.02))*2.6-t*4.2; float f=n1(vec2(b*0.4775,r*0.7+semente)); float k=0.5+0.5*sin(b*3.0); m=(smoothstep(0.35,0.95,k)*0.8+smoothstep(0.5,0.75,f)*0.6)*smoothstep(1.0,0.72,r)*smoothstep(0.02,0.30,r); quente=smoothstep(0.36,0.0,r); m+=quente*0.9; quente+=smoothstep(0.88,1.0,k)*0.35*m; }
	else if(modo==7){ float f=n1(vec2(p.x*0.30+semente,p.y*0.30+t*0.55+semente))*0.65+n1(vec2(p.x*0.8-semente,p.y*0.7+t*0.9))*0.35; vec2 o=vec2(p.x*(1.25+0.35*(-p.y)),p.y*0.92-0.08); float d=length(o)+(f-0.5)*0.95; m=smoothstep(0.86,0.52,d); quente=smoothstep(0.52,0.18,d+(-p.y)*0.22); }
	else if(modo==8){ float ts=floor(t*18.0); float d=1.0; float y=p.y; for(int i=0;i<3;i++){ float s=float(i)*0.37+ts*0.13+semente; float x=(n1(vec2(s,y*0.33+s))-0.5)*1.05+(n1(vec2(s*1.7,y*1.4))-0.5)*0.34; x*=0.55+0.45*float(i); d=min(d,abs(p.x-x)*(1.0+0.9*float(i))); } m=clamp(0.030/max(d,0.004)-0.06,0.0,1.6); quente=smoothstep(0.045,0.0,d); m*=smoothstep(1.0,0.86,abs(y)); }
	else { float b=pow(clamp(r,0.0,1.0),4.0)*smoothstep(1.0,0.96,r); float f=n1(p*0.5+vec2(t*0.04,0.0)); m=b*0.9+smoothstep(0.52,0.60,f)*smoothstep(0.68,0.60,f)*0.55*step(r,0.97)+0.10*step(r,0.97); quente=smoothstep(0.86,0.95,r)*smoothstep(1.0,0.96,r)*0.6; }
	float come=(1.0-forca)*1.15; m=clamp(m,0.0,1.5)*smoothstep(come-0.28,come+0.10,ru+0.10)*smoothstep(0.0,0.22,forca);
	vec3 c=mix(cor2.rgb*0.92,cor.rgb,smoothstep(0.18,0.95,m)); c=mix(c,vec3(1.0),clamp(quente,0.0,1.0)*0.55);
	if(modo==4) c=cor2.rgb*0.10+vec3(0.02,0.015,0.02); else c*=1.02+0.70*clamp(quente+m*0.35,0.0,1.0);
	ALBEDO=c; ALPHA=clamp(m,0.0,1.0)*(modo==4?0.62:1.0);
}
