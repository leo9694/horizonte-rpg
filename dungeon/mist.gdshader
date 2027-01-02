shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform sampler2D pigment:repeat_enable,filter_linear_mipmap;
uniform float animation=1.0;
varying vec3 world;
varying vec3 color;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	color=COLOR.rgb;
}
void fragment(){
	vec2 q=world.xz*.042+world.y*vec2(.035,.009);
	float time=TIME*animation*.012;
	float a=texture(pigment,q+vec2(time,0.)).r;
	float b=texture(pigment,q*vec2(4.,.55)+vec2(.04*a,time)).r;
	float fade=sin(UV.x*3.14159)*sin(UV.y*3.14159);
	ALBEDO=color;
	ALPHA=fade*(.045+.18*a*b)*smoothstep(1.,4.,length(VERTEX));
}
