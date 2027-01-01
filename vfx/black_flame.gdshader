shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float opacity=1.;
uniform float offset=0.;
uniform float core=0.;
uniform bool trail=false;
varying vec2 flight;
uniform float visibility=1.;
uniform bool vortex=false;
uniform float wind=0.;

void vertex(){
	flight=MODELVIEW_MATRIX[2].xy/max(length(MODELVIEW_MATRIX[2].xyz),.0001);
	vec2 sz=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	if(!vortex) MODELVIEW_MATRIX=mat4(vec4(sz.x,0.,0.,0.),vec4(0.,sz.y,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
}

float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float noise2(vec2 p){
	vec2 cell=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),
		mix(hash(cell+vec2(0.,1.)),hash(cell+vec2(1.)),f.x),f.y);
}

// Correntes em velocidades distintas alongam os filamentos conforme sobem.
void fragment(){
	float t=TIME*1.17+offset;
	if(vortex){
		vec2 p=UV*2.-1.;
		float r=length(p);
		float angle=t*.77-r*4.;
		vec2 spun=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*p;
		float w=noise2(spun*4.+offset)*.68+noise2(spun*11.-t*.42)*.32;
		float ring=r+.22*(w-.5);
		float fissure=1.-smoothstep(.0,.042,abs(ring-.79));
		float spiral=1.-smoothstep(.0,.085,abs(ring-.58));
		ALBEDO=vec3(.012+.29*fissure*w+.11*spiral*w+w*w*.09);
		ALPHA=opacity*(1.-smoothstep(.78,1.,ring))*smoothstep(.0,.23,r)*(.57+.36*w);
	}else{
		vec2 plane=vec2(UV.x-.5,.5-UV.y);
		float y=1.-UV.y;
		float x=UV.x*2.-1.;
		if(trail){
			vec2 axis=length(flight)>.1 ? -normalize(flight) : vec2(0.,1.);
			x=dot(plane,vec2(axis.y,-axis.x))*2.82;
			y=.305+dot(plane,axis)*1.37;
		}
		float h=clamp((y-.14)*1.16,0.,1.);
		float drift=noise2(vec2(x*1.6+offset,h*3.1-t))-.5;
		float bend=wind*h*h+(.08+.43*h)*drift;
		vec2 q=vec2((x-bend)*4.6,h*3.2-t);
		float eddy=noise2(q*1.44+vec2(offset,-t*.31))-.5;
		q+=vec2(eddy*(.4+1.05*h),drift*.51);
		float strands=noise2(q*vec2(1.85,1.07)+vec2(3.,-t*.5));
		float lace=noise2(q*vec2(4.5,2.4)+vec2(2.,-t*.85));
		float flow=.53*noise2(q)+.32*strands+.15*lace;
		float plume=abs(x-bend+.21*eddy);
		// O fogo branco sobe em filamentos independentes dentro do manto de fuligem.
		float fray=noise2(q*vec2(8.4,5.6)+vec2(t,-t*1.7));
		float grain=noise2(vec2(x*29.,y*26.-t*6.)+q*3.);
		float wisps=.38*strands+.31*lace+.19*fray+.12*grain;
		float shape=.63-plume-.84*h+(flow-.51)*(1.12+.62*h);
		shape+=(fray-.5)*.27+(lace-.5)*.26;
		float ball=length(vec2(x,(y-.31)*2.15));
		shape-=core*max(0.,.46-y)*1.7;
		shape=max(shape,core*.49-ball+.22*eddy);
		float smoke=smoothstep(-.37,.19,shape);
		float dense=smoothstep(-.14,.24,shape);
		float ember=wisps+.25*(flow-.5)-.18*h+.043*core;
		float hot=smoothstep(.45,.74,ember+.105*shape);
		float coal=flow*.08+fray*.04;
		float silver=smoothstep(.31,.71,ember)*.49;
		float light=hot*(.84+.48*grain)+silver;
		// Dissipação em pequenas línguas de fogo sem borda contínua.
		float foot=y-.083*abs(x)+.1*(lace-.5);
		float boundary=smoothstep(.085,.244,foot)*(1.-smoothstep(.59,.98,y))*(1.-smoothstep(.74,1.,abs(x)));
		if(trail) boundary*=1.-smoothstep(.39,.5,length(plane));
		float brightness=coal+light*smoothstep(-.17,.19,shape);
		float density=smoke*(.47+.33*flow)+.17*dense;
		vec2 grid=vec2(x*9.,y*8.-t*2.6);
		vec2 id=floor(grid);
		vec2 spark=fract(grid)-.5;
		spark.x+=sin(t*3.+id.y)*.2;
		float fleck=step(.78-.21*core,hash(id))*(1.-smoothstep(.025,.24,length(spark*vec2(1.8,.82))));
		fleck*=smoothstep(.18,.52,y+core*.25);
		ALBEDO=vec3(mix(brightness,1.6,fleck));
		float breakup=1.-smoothstep(.36,.92,h)*(.88-.34*grain);
		ALPHA=max(fleck,max(density,hot*dense)*breakup)*boundary*opacity*visibility;
	}
}
