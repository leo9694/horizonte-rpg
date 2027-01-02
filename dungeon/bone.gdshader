shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec2 grain_uv;
void vertex(){
	grain_uv=UV2;
	if (UV2==vec2(0.)) grain_uv=VERTEX.xy+VERTEX.z*vec2(.42,-.74);
}
float hash21(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 cell=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(cell),hash21(cell+vec2(1,0)),f.x),
		mix(hash21(cell+vec2(0,1)),hash21(cell+vec2(1,1)),f.x),f.y);
}
void fragment(){
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	float metal=1.-step(.8,COLOR.a);
	float cloth=step(.80,COLOR.a)*(1.-step(.96,COLOR.a));
	float worn=noise2(grain_uv*37.);
	float fleck=noise2(grain_uv*161.);
	float fine=1.-smoothstep(.002,.011,length(fwidth(grain_uv)));
	float streak=noise2(grain_uv*vec2(54.,524.)+worn)*fine;
	float patina=.69+.27*worn+.18*fleck+.09*streak;
	float rim=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
	vec3 base=pow(COLOR.rgb,vec3(2.05));
	ALBEDO=base*patina;
	ALBEDO*=mix(vec3(1.),vec3(.74,.62,.52),smoothstep(.5,.85,worn)*.72);
	ALBEDO+=vec3(.16,.14,.11)*metal*smoothstep(.72,.96,streak);
	ROUGHNESS=mix(.74,.31+.27*worn,metal);
	METALLIC=metal*.66;
	RIM=.21*cloth;
	RIM_TINT=.78;
	EMISSION=ALBEDO*.16+rim*vec3(.032,.046,.065);
	if(COLOR.a<.2){
		EMISSION=base*(3.2+.37*sin(TIME*3.4));
		METALLIC=0.;
	}
}
