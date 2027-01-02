shader_type sky;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
void sky(){
	float h=max(EYEDIR.y,.001);
	vec2 p=EYEDIR.xz/(h+.08)*.14;
	float n=texture(cloud,p).r*.78+texture(cloud,p*2.6).r*.22;
	vec3 blue=mix(vec3(.77,.927,1.),vec3(.117,.51,.86),smoothstep(0.,.82,h));
	COLOR=mix(blue,vec3(1.,.958,.88),smoothstep(.53,.72,n)*.83*smoothstep(.03,.36,h));
}
