// VFX em volume: cúpula de proteção (0), furacão/coluna de luz (1), feixe de energia (2), poço negro (3). Cor da paleta, brilho que estoura.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
//DEFINE
uniform int modo = 0;
uniform sampler2D rampa : source_color, filter_linear, repeat_disable;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
uniform float brilho = 2.0;
uniform float forca = 1.0;
uniform float nasce = 1.0;   // 0..1: sobe do chão
uniform float semente = 0.0;
uniform float comprido = 1.0;
varying vec3 loc;
float n(vec2 p){ return texture(grao,p).r; }
float hexa(vec2 p){ p.x*=1.1547; p.y+=mod(floor(p.x),2.0)*0.5; p=abs(mod(p,1.0)-0.5); return abs(max(p.x*1.5+p.y,p.y*2.0)-1.0); }
void vertex(){ loc=VERTEX; if(modo==1){ float y=UV.y; float a=UV.x*6.28318; VERTEX.x+=sin(TIME*5.0+y*5.0+semente*9.0)*0.09*(1.0-y); VERTEX.z+=cos(TIME*4.3+y*4.0+semente*9.0)*0.09*(1.0-y); } }
void fragment(){
	float f=1.0-abs(dot(normalize(NORMAL),normalize(VIEW))); float h=0.0,a=0.0; float t=TIME;
	if(modo==0){ vec3 d=normalize(loc); vec2 e=vec2(atan(d.z,d.x)/6.28318*16.0,d.y*5.0); float hx=smoothstep(0.10,0.0,hexa(e)); float on=smoothstep(0.35,0.75,n(vec2(e.x/16.0*2.0+t*0.05,d.y*0.5-t*0.16))); float pul=smoothstep(0.10,0.0,abs(fract(d.y*0.5-t*0.35+semente)-0.5)); 
		float br=pow(f,2.4); h=br*0.95+hx*(0.10+0.55*on)+pul*0.18; a=br*0.75+hx*0.35*on+0.05+pul*0.06; float bd=smoothstep(nasce*1.05,nasce*1.05-0.05,d.y); h+=smoothstep(0.10,0.0,abs(d.y-nasce))*step(nasce,0.99); a*=bd; }
	else if(modo==1){ float y=1.0-UV.y; float s=n(vec2(UV.x*0.5+y*0.35-t*0.45+semente,y*0.10-t*0.16))*0.62+n(vec2(UV.x*1.5+y*0.6-t*0.8,y*0.20-t*0.28+semente))*0.38; float fio=smoothstep(0.50,0.68,s); a=(fio*0.75+smoothstep(0.30,0.6,s)*0.35)*smoothstep(0.0,0.10,y)*smoothstep(1.0,0.45,y)*smoothstep(0.0,0.35,1.0-f*0.75); h=fio*0.52+smoothstep(0.60,0.85,s)*0.42+0.12; a*=smoothstep(nasce*1.2,nasce*1.2-0.25,y); }
	else if(modo==2){ float x=UV.y*comprido; float s=n(vec2(x*0.10-t*2.1,UV.x*2.0+semente))*0.55+n(vec2(x*0.27-t*3.4,UV.x*3.0+t*0.4))*0.45; float c=1.0-f; h=pow(c,1.6)*0.85+smoothstep(0.45,0.75,s)*0.55; a=smoothstep(0.05,0.55,c)*(0.45+0.8*smoothstep(0.35,0.7,s)); a*=smoothstep(nasce,nasce-0.03,UV.y)*smoothstep(0.0,0.02,UV.y); }
	else { h=pow(f,3.2); a=1.0; }
	float w=(1.0-forca); a*=smoothstep(w*1.1-0.2,w*1.1+0.05,n(UV*vec2(3.0,1.0)+semente)+0.05)*smoothstep(0.0,0.2,forca);
#ifdef MACIO
	if(modo==0){ float pz=texture(fundo,SCREEN_UV).r; vec4 pv=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,pz,1.0); float dist=VERTEX.z-pv.z/pv.w; float ln=smoothstep(0.22,0.0,abs(dist)); h+=ln*0.8*forca; a+=ln*0.5*forca; }
#endif
	h=clamp(h,0.0,1.0); vec3 c=texture(rampa,vec2(h*0.98+0.01,0.5)).rgb; ALBEDO=c*brilho*(0.25+h)*clamp(a,0.0,1.0); ALPHA=modo==3?forca:clamp(a,0.0,1.0)*(modo==1?0.6:0.35);
	if(modo==3) ALBEDO=c*brilho*h*forca;
}
