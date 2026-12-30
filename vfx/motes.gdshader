shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 tint : source_color;
uniform float phase = 0.;
uniform int style = 0;
uniform float radius = 1.;
uniform float strength = 1.;
uniform float seed = 0.;
varying float fade;
varying float hot;
void vertex(){
	float n=float(INSTANCE_ID)+seed;
	float u=fract(n*.61803399);
	float v=fract(n*.41421356);
	float a=n*2.39996;
	float t=phase;
	vec3 pos;
	vec2 sz;
	if(style==0){
		t=fract(u+phase*(.46+.42*v));
		a+=phase*2.8+t*1.9;
		float r=(.28+strength*.53)*(.74+.62*t);
		pos=vec3(cos(a)*r,t*(1.75+strength*1.1),sin(a)*r);
		sz=vec2(.035+.05*v,.065+.20*u);
	}else if(style==1){
		float d=radius*(.35+.65*v)*(1.-(1.-t)*(1.-t));
		pos=vec3(cos(a)*d,(u*2.4+.22)*t*(1.-t)*sqrt(radius),sin(a)*d);
		sz=vec2(.04+.09*v,.11+.22*u);
	}else if(style==2){
		t=fract(u+phase*2.5);
		pos=vec3(cos(a),sin(a),0.)*(.06+t*.32)*v+vec3(0.,0.,t*radius);
		sz=vec2(.04+.09*v);
	}else{
		t=fract(u+phase*.32);
		a+=phase*1.6;
		pos=vec3(cos(a)*radius,t*1.45,sin(a)*radius);
		sz=vec2(.07,.16)*(.55+v);
	}
	fade=sin(clamp(t,0.,1.)*3.14159);
	hot=v;
	vec3 center=(MODELVIEW_MATRIX*vec4(pos,1.)).xyz;
	vec2 d=VERTEX.xy*sz*sqrt(max(0.,fade));
	float k=style==1 ? cos(a)*1.15 : .35*sin(a);
	center.xy+=mat2(vec2(cos(k),-sin(k)),vec2(sin(k),cos(k)))*d;
	POSITION=PROJECTION_MATRIX*vec4(center,1.);
}
void fragment(){
	vec2 q=abs(UV*2.-1.);
	float f=max(0.,1.-q.x-q.y);
	ALBEDO=mix(tint.rgb,vec3(1.),f*hot);
	ALPHA=fade*smoothstep(.0,.34,f);
}
