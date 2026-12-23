// VFX: o ar que treme na onda de choque (entorta a imagem atrás dela). Só no computador.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D tela : hint_screen_texture, filter_linear, repeat_disable;
uniform float q = 0.0;
void vertex(){ vec3 o=MODEL_MATRIX[3].xyz; float s=length(MODEL_MATRIX[0].xyz); vec3 w=o+INV_VIEW_MATRIX[0].xyz*VERTEX.x*s+INV_VIEW_MATRIX[1].xyz*VERTEX.y*s; VERTEX=(VIEW_MATRIX*vec4(w,1.0)).xyz; MODELVIEW_MATRIX=mat4(1.0); }
void fragment(){ vec2 p=UV*2.0-1.0; float r=length(p); float k=exp(-pow((r-mix(0.1,0.86,q))/0.10,2.0))*(1.0-q)*smoothstep(1.0,0.9,r); ALBEDO=texture(tela,SCREEN_UV-vec2(p.x,-p.y)*k*0.035).rgb+k*0.03; ALPHA=smoothstep(0.0,0.05,k); }
