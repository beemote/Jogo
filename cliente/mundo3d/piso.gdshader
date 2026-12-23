shader_type spatial;
render_mode specular_disabled;
uniform sampler2D tex : filter_linear, repeat_disable;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
global uniform vec4 riscos_area;
uniform sampler2D riscos : filter_linear, repeat_disable;
vec4 riscado(vec2 p){ vec2 u=(p-riscos_area.xy)/max(riscos_area.zw,vec2(1.0)); return (u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)?vec4(0.0):texture(riscos,u); }
uniform float rocha=0.0; uniform float laje=0.0; uniform vec4 tom : source_color = vec4(1.0);
varying vec3 m;
void vertex(){ m=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ float g=texture(grao,m.xz*0.13+m.y*0.07).r; vec3 cp=texture(tex,UV).rgb*tom.rgb*(0.86+0.24*g);
	if(laje>0.1){ vec2 q0=m.xz/laje; q0.x+=0.5*mod(floor(q0.y),2.0); vec2 f=fract(q0); vec2 id=floor(q0); float h=fract(sin(dot(id,vec2(12.9,78.2)))*43758.5); float b=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y)); cp*=(0.86+0.26*h)*mix(0.62,1.0,smoothstep(0.015,0.05,b)); }
	else if(rocha>0.5){ float g2=texture(grao,m.xz*0.55).r; float g3=texture(grao,m.zx*0.045+0.3).r; cp*=(0.80+0.16*smoothstep(0.2,0.8,g2)+0.24*g3); } if(rocha>0.5) cp=mix(cp,COLOR.rgb*(0.66+0.62*texture(grao,vec2(m.x+m.z,m.y*1.3+m.x*0.3)*0.10).r),smoothstep(0.35,0.65,COLOR.a+(g-0.5)*0.5)); ALBEDO=cp; ROUGHNESS=1.0; vec4 q=riscado(m.xz); vec3 qc=q.rgb/max(q.a,0.01); ALBEDO=mix(ALBEDO,qc,q.a); EMISSION=qc*q.a*0.35; }
void light(){ float l=clamp(dot(NORMAL,LIGHT)*0.6+0.4,0.0,1.0); DIFFUSE_LIGHT+=l*ATTENUATION*LIGHT_COLOR/PI; }
