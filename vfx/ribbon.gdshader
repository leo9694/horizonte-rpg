shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D detail : source_color, repeat_enable;
uniform vec4 tint : source_color;
uniform float opacity=1.;
uniform bool beam=false;
uniform bool bolt=false;
uniform bool frost=false;
void fragment(){
	float x=UV.x*2.-1.;
	float t=UV.y;
	float ax=abs(x);
	float hot=0.;
	float alpha=0.;
	if(beam){
		float ph=t*62.-TIME*13.;
		float helix=abs(ax-abs(sin(ph))*.68);
		float arc=abs(x-.57*sin(ph*1.6)-.15*sin(t*180.+TIME*25.));
		float energy=texture(detail,vec2(UV.x,t*4.-TIME*1.9)).a;
		hot=1.-smoothstep(.065,.21,ax);
		alpha=hot+.9*exp(-helix*45.)+.65*exp(-arc*55.)+(1.-ax)*(.55+energy);
	}else if(bolt){
		hot=1.-smoothstep(.04,.21,ax);
		alpha=hot+pow(1.-ax,2.);
	}else{
		float v=texture(detail,vec2(UV.x,t-TIME*1.7)).a;
		float noise=.11*sin(18.*t+TIME*8.)+.07*sin(33.*t-TIME*14.);
		float d=abs(x+noise*t)/max(.05,1.-t*.78);
		hot=exp(-d*5.)*(1.-t);
		alpha=(1.-smoothstep(.0,1.,d))*(1.-t)*(.85+v);
	}
	vec3 edge=frost ? vec3(.06,.26,.93) : tint.rgb*.62;
	ALBEDO=mix(mix(edge,tint.rgb,clamp(alpha,0.,1.)),vec3(1.,.99,.93),hot);
	ALPHA=clamp(alpha*opacity,0.,1.);
}
