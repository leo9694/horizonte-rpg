shader_type canvas_item;
uniform vec4 tint : source_color;
uniform float intensity=0.;
void fragment(){
	vec2 p=UV*2.-1.;
	float edge=smoothstep(.42,1.6,dot(p,p));
	COLOR=vec4(tint.rgb*.24,intensity*edge);
}
