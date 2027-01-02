shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
global uniform vec4 hero_focus;
global uniform vec4 lock_focus;
uniform sampler2D pigment:repeat_enable,filter_linear_mipmap;
global uniform float dungeon_blocked;
uniform int mode=0;
uniform float damp=0.0;
uniform float wear=0.0;
uniform float animation=1.0;
uniform vec4 lamps[12];
uniform vec4 hues[12];
varying vec3 p;
varying vec3 ink;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ink=COLOR.rgb;
	float t=TIME*animation;
	if(mode==2){
		VERTEX.x+=.085*sin(t*2.2+p.z*1.6+p.y*1.8)*UV.y*UV.y;
		VERTEX.z+=.05*cos(t*1.7+p.x+p.y)*UV.y;
	}
	if(mode==3){
		VERTEX.x+=.035*UV.y*sin(t*6.+p.x*4.+p.y*7.);
		VERTEX.y+=.043*UV.y*sin(t*9.+p.z*5.);
	}
	if(mode==4)VERTEX.y+=.036*sin(t*1.4+p.x*.9+p.z*.63);
}
// Recorte de primeiro plano em coordenadas de tela. O zoom e o tamanho da
// sala não alteram a faixa visível. Mantém a superfície sob os pés.
bool dungeon_cover(vec3 view_pos, vec3 world_pos, vec3 normal_world,
		vec4 actor, vec4 focus, bool locked) {
	if (actor.w < .5 || focus.z >= -.05 || view_pos.z <= focus.z) return false;
	float gap = view_pos.z - focus.z;
	if (world_pos.y < actor.y - .91 && abs(normal_world.y) > .63) return false;
	if (locked) {
		vec2 offset = view_pos.xy - focus.xy * (view_pos.z / focus.z);
		vec2 extent = vec2(1.35,1.68) + vec2(.14,.09)*gap;
		return length(offset/extent) < 1.;
	}
	// Recorte sólido, sem mistura de pixels. Uma obstrução da haste libera
	// toda a largura, inclusive as extremidades da tela.
	if (dungeon_blocked > .0 || view_pos.z > -.65) return true;
	// A haste resolve paredes sólidas. Só detalhes sem colisão precisam
	// de um recorte estreito ao redor da linha de visão.
	vec2 delta = view_pos.xy - focus.xy * (view_pos.z / focus.z);
	return length(delta / vec2(.73,1.12)) < 1.;
}
void fragment(){
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL,0.)).xyz;
	if (!IN_SHADOW_PASS && (dungeon_cover(VERTEX,p,wn,hero_focus,VIEW_MATRIX*hero_focus,false) ||
			dungeon_cover(VERTEX,p,wn,lock_focus,VIEW_MATRIX*lock_focus,true))) discard;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	vec2 q=p.xz+p.y*vec2(.57,.93);
	float a=texture(pigment,q*.037).r;
	float b=texture(pigment,q*.145+vec2(.04*a)).r;
	float c=texture(pigment,q*vec2(.26,1.04)+b*.07).r;
	float grain=texture(pigment,q*1.6).r;
	float edge=abs(texture(pigment,q*.065+.015*b).r-.46);
	float crack=1.-smoothstep(.002,.009+fwidth(edge),edge);
	float humid=clamp(damp+smoothstep(-40.,42.,p.x)*.68+.17,0.,1.);
	float moss=smoothstep(.57,.81,.48*a+.34*b+.18*c)*humid*smoothstep(-.4,.6,n.y+.25);
	vec3 base=pow(max(ink,vec3(.001)),vec3(1.8));
	base*=.18+.62*a+.39*b+.36*c+.25*grain;
 float streak=texture(pigment,q*vec2(.047,.21)+.035*c).r;
 base*=mix(.79,1.18,smoothstep(.24,.77,streak));
 base=mix(base,base*vec3(.74,.84,1.27),smoothstep(.45,.79,b)*.58);
 float border=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
 float lip=smoothstep(.0,.055+fwidth(border),border);
 base*=.76+.24*lip;
	base*=1.-crack*(.47+.21*wear)*smoothstep(.33,.61,c);
	if(mode==0)base=mix(base,vec3(.074,.137,.054)*(.5+c),moss);
	float t=TIME*animation;
	ROUGHNESS=.88-.31*humid*smoothstep(.5,.73,b);
	SPECULAR=.18;
	ALBEDO=base;
	EMISSION=base*vec3(.071,.047,.16)*(.7+.3*n.y);
	if(mode==0||mode==2){
		vec3 glow=vec3(0.);
		for(int i=0;i<12;i++){
			vec3 offset=lamps[i].xyz-p;
			float dist2=dot(offset,offset)+.54;
			float fade=max(0.,1.-dist2*lamps[i].w);
			float diffuse=.47+.53*max(0.,dot(n,offset*inversesqrt(dist2)));
			glow+=hues[i].rgb*(diffuse*fade*fade/dist2);
		}
		EMISSION+=base*glow;
		float ground=1.-smoothstep(.06,1.17,abs(p.y));
		EMISSION+=base*ground*vec3(.04,.021,.03);
	}
	if(mode==1||mode==3){
		float glow=mode==3?1.94+.48*sin(t*8.+q.y*3.):0.89+.19*sin(t*1.9+p.x);
		EMISSION=base*glow*(.69+.73*UV.y)+.13*ink;
		ALBEDO*=.45;
		ROUGHNESS=.25;
	}
	if(mode==4||mode==5){
		vec2 flow=mode==4?p.xz*vec2(.046,.13):vec2((p.x+p.z)*.44,p.y*.07);
		float ripple=texture(pigment,flow+vec2(.01,.045)*t).r;
		float r=texture(pigment,flow*1.73+vec2(ripple*.1,t*.067)).r;
		float foam=smoothstep(.68,.87,r*.53+ripple*.47);
		float depth=mode==5?.66:.24+.37*a+.27*smoothstep(-.3,.9,cos(p.z*.19)+r);
		vec3 water=mix(vec3(.003,.027,.143),vec3(.004,.21,.48),depth*depth);
		EMISSION=water*(.25+ripple)+vec3(.17,.61,.74)*foam+base*.19;
		ALBEDO=water+foam*.34;
		ROUGHNESS=.19;
		SPECULAR=.7;
		float glint=pow(max(0.,1.-abs(dot(NORMAL,VIEW))),3.);
		EMISSION+=vec3(.046,.22,.34)*glint*(.17+.55*ripple);
		if(mode==5)EMISSION+=(vec3(.08,.32,.48)+base*.52)*(.12+ripple)*(.24+1.1*r);
		NORMAL=normalize(NORMAL+vec3(r-.5,ripple-.5,r-.5)*.26);
	}
}
