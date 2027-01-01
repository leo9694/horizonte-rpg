shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool skull=false;
varying vec3 local_pos;
float grain(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
void vertex(){
	local_pos=VERTEX;
}
void fragment(){
	float edge=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),1.7);
	float pulse=sin(local_pos.y*21.-TIME*5.+local_pos.x*7.)*.06;
	float bone=smoothstep(.13,.52,COLOR.r);
	float eyes=smoothstep(.8,.99,COLOR.r);
	vec3 shade=vec3(.064,.053,.085)+vec3(.42,.4,.51)*(.43+.37*NORMAL.y+pulse);
	if(skull){
		vec3 p=local_pos*27.+vec3(TIME*3.,-TIME*6.,TIME*8.);
		float f=fract(p.z);
		vec3 cell=floor(p);
		float ash=mix(grain(cell),grain(cell+vec3(0.,0.,1.)),smoothstep(.0,1.,f))*.36+grain(floor(p*2.8))*.2;
		float wave=sin(p.z+sin(p.y*.78)+sin(p.x*.6))*.19;
		shade=vec3(.024+smoothstep(.19,.7,ash+wave+local_pos.y*.7));
		edge*=.34;
	}
	ALBEDO=mix(vec3(.008),shade+vec3(1.15,1.13,1.24)*edge,bone)+vec3(1.1)*eyes;
}
