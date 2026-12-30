shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 tint:source_color;
uniform float opacity=1.;
uniform float phase=0.;
uniform int form=0;
uniform bool ground=false;

void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float t=TIME*2.4+phase;
	float veins=sin(p.x*13.+sin(p.y*7.+t)+t)+cos(p.y*17.+sin(p.x*11.+t*.5)-t);
	float ripple=sin(23.*r-t*3.+veins*.72);
	float noise=.5+.25*veins;
	vec3 rgb=tint.rgb;
	float alpha=.94;
	if(form==0 || form==9){
		float hot=smoothstep(.12,.0+0.13,.25-abs(veins));
		rgb=mix(vec3(.17,.05,.025)+tint.rgb*noise*.45,tint.rgb+vec3(.3,.25,.04),hot);
	}else if(form==12 || form==14 || form==2){
		rgb=tint.rgb*(.47+noise*.68)+vec3(.16)*smoothstep(.86,.94,ripple);
	}else if(form==3 || form==7 || form==13){
		rgb=mix(tint.rgb*.72,vec3(.87,1.,1.),smoothstep(.46,1.,ripple));
		alpha=.73;
	}else{
		rgb=tint.rgb*(.82+noise*.48);
	}
	if(ground){
		float edge=1.-smoothstep(.77,1.,r+.065*veins);
		alpha*=edge;
	}else{
		float rim=1.-abs(dot(normalize(NORMAL),normalize(VIEW)));
		rgb+=pow(rim,3.)*tint.rgb*.68;
	}
	ALBEDO=rgb;
	ALPHA=alpha*opacity;
}
