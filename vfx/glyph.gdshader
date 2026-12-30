shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D art : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float opacity = 1.0;
uniform float spin = 0.0;
uniform float turbulence = 0.0;
uniform float halo = 0.0;
uniform bool billboard = false;
uniform bool flare = false;
uniform bool fire = false;
void vertex() {
	if (billboard) {
		vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
		MODELVIEW_MATRIX = mat4(vec4(size.x,0.,0.,0.),vec4(0.,size.y,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
	}
}
void fragment() {
	vec2 p=UV-0.5;
	float r=length(p);
	float a=spin*TIME+sin(r*22.-TIME*5.)*turbulence;
	vec2 q=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
	q+=turbulence*.12*vec2(sin(21.*p.y+TIME*8.),cos(19.*p.x-TIME*6.));
	vec4 tex=texture(art,q+0.5);
	float glow=halo*pow(max(0.,1.-2.*r),2.);
	vec3 rgb=tex.rgb*tint.rgb;
	if(fire) rgb=mix(rgb,vec3(1.,.88,.33),(1.-smoothstep(0.,.25,r))*.65);
	if(flare){
		tex.a*=smoothstep(.12,.95,tex.r);
		rgb=mix(tint.rgb,vec3(1.),pow(max(0.,1.-r*3.),2.));
	}
	ALBEDO=rgb+glow*tint.rgb;
	ALPHA=clamp((tex.a+glow)*opacity,0.,1.);
}

