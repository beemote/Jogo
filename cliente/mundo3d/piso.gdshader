shader_type spatial;
render_mode specular_disabled;
uniform sampler2D tex : filter_linear, repeat_disable;
uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
varying vec3 m;
void vertex(){ m=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ ALBEDO=texture(tex,UV).rgb*(0.86+0.24*texture(grao,m.xz*0.13).r); ROUGHNESS=1.0; }
void light(){ float l=clamp(dot(NORMAL,LIGHT)*0.6+0.4,0.0,1.0); DIFFUSE_LIGHT+=l*ATTENUATION*LIGHT_COLOR/PI; }
