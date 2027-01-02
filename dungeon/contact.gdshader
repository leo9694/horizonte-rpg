shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
void fragment(){
	float d=length(UV-.5)*2.;
	ALBEDO=vec3(.012,.007,.028);
	ALPHA=.62*(1.-smoothstep(.14,.98,d));
}
