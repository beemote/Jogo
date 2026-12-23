shader_type spatial;
uniform sampler2D c:source_color,filter_linear_mipmap_anisotropic; uniform float luz=0.0;
instance uniform vec4 tinta:source_color=vec4(1.0); instance uniform float pisca=0.0;
void fragment(){ vec3 a=texture(c,UV).rgb; float iris=smoothstep(0.10,0.35,max(a.r,max(a.g,a.b))-min(a.r,min(a.g,a.b))); ALBEDO=a*mix(vec3(0.92),COLOR.rgb,iris)*tinta.rgb; ROUGHNESS=0.06; SPECULAR=0.6; CLEARCOAT=1.0; CLEARCOAT_ROUGHNESS=0.03; EMISSION=COLOR.rgb*luz+vec3(pisca*0.6); }
