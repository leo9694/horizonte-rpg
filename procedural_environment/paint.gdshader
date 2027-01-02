shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://procedural_environment/occlusion.gdshaderinc"
uniform sampler2D wash : repeat_enable, filter_linear_mipmap;
uniform int kind=0;
uniform float wind=1.;
varying vec3 world;
varying vec3 ink;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ink=COLOR.rgb;
	float phase=dot(world.xz,vec2(.71,.43));
	if(kind==2 || kind==3){
		float gust=sin(phase+TIME*1.7)+.37*sin(phase*2.9+TIME*3.1);
		VERTEX.xz+=vec2(.09,.055)*gust*wind*(kind==2 ? UV.y*UV.y:.38);
	}
	if(kind==4)VERTEX.z+=.09*sin(TIME*3.+world.y*2.+world.x);
}
void fragment(){
	if (!IN_SHADOW_PASS &&
			(obscures_actor(VERTEX, VIEW_MATRIX * hero_focus, FRAGCOORD.xy) ||
			obscures_actor(VERTEX, VIEW_MATRIX * lock_focus, FRAGCOORD.xy))) discard;
	vec2 p=world.xz+vec2(.34,.87)*world.y;
	float m=texture(wash,p*.039).r;
	float v=texture(wash,p*.127+vec2(.1,m*.13)).r;
	float grit=texture(wash,p*.64).r;
	float strokes=texture(wash,p*vec2(.18,.86)+v*.016).r;
	vec3 c=ink*(.76+.26*m+.10*v+.06*grit+.06*strokes);
	if(kind==0 || kind==1){
		float vein=abs(texture(wash,p*.054+v*.018).r-.48);
		c=mix(c,c*vec3(.81,.74,.77),.48*(1.-smoothstep(.0,.018,vein)));
		c+=vec3(.025,.007,-.018)*(m-.4);
	}
	if(kind==5){
		// Veios de sedimento quebrados pelas fissuras verticais.
		float layer=world.y*.86+.94*m+.23*v+.04*grit;
		float split=abs(fract(layer)-.5);
		float width=max(.008,fwidth(layer));
		float seam=1.-smoothstep(.008,.023+width,split);
		c*=1.-.23*seam*smoothstep(.36,.65,strokes)*(1.-smoothstep(.05,.3,width));
		c=mix(c,vec3(.31,.43,.22),.45*smoothstep(.51,.74,v)*smoothstep(.5,.73,m));
	}
	if(kind==3 || kind==5){
		float stain=texture(wash,p*.22+vec2(v*.02)).r;
		c*=.78+.31*smoothstep(.32,.66,stain)+.14*strokes;
	}
	if(kind==1){ METALLIC=.24; ROUGHNESS=.42; }
	else {ROUGHNESS=.71+.22*v;}
	if(kind==4){
		float w=texture(wash,vec2(UV.x*.12+world.x*.09,UV.y*.64-TIME*.26)).r;
		float f=smoothstep(.52,.81,w+.04*sin(UV.x*25.));
		c=mix(ink,vec3(.94,1.,1.),max(f,smoothstep(.78,1.,UV.y)));
		EMISSION=c*.34;
	}
	ALBEDO=OUTPUT_IS_SRGB ? c : pow(max(c,vec3(.0)),vec3(2.2));
}
