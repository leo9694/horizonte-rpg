shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float power = 0.0;
uniform bool wave = true;
void fragment(){
	vec2 q=UV*2.-1.;
	float r=length(q);
	float mask=wave ? 1.-smoothstep(0.,.17,abs(r-.79)) : (1.-smoothstep(.22,1.,r));
	vec2 offset=wave ? q*sin(45.*r-TIME*14.) : vec2(sin(q.y*25.+TIME*11.),cos(q.x*18.+TIME*7.));
	ALBEDO=textureLod(screen,SCREEN_UV+offset*power*mask,0.).rgb;
	ALPHA=mask;
}
