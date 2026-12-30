shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 tint : source_color;
uniform vec4 edge : source_color;
uniform float phase;
uniform int family;
varying vec3 local_pos;
void vertex() {
	local_pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz - MODEL_MATRIX[3].xyz;
}
void fragment() {
	vec3 p = local_pos;
	float t = TIME * 2. + phase;
	float wave = sin(24.*p.y - t + 2.*sin(p.x*13.+t));
	float pattern = wave;
	if (family == 1) {
		// Hot fissures.
		float cracks = sin(19.*p.x + sin(16.*p.y-t)) + cos(23.*p.y-t);
		pattern = 1.-smoothstep(.03,.33,abs(cracks));
	} else if (family == 2) {
		// Cut crystal facets.
		pattern = step(.62,fract(7.*(p.x+p.y))) * step(.4,fract(9.*(p.z-p.y)));
	} else if (family == 3) {
		pattern = smoothstep(.38,.98,wave);
	} else {
		pattern = smoothstep(.76,.98,cos(32.*p.y+phase+sin(p.x*18.)-t));
	}
	float rim = pow(1.-max(0.,dot(NORMAL,VIEW)),2.);
	ALBEDO = mix(tint.rgb*.44, edge.rgb, pattern*.74);
	ROUGHNESS = .33;
	METALLIC = .32;
	EMISSION = tint.rgb*(.14+.28*pattern) + edge.rgb*(.87*rim+.32*pattern);
}
