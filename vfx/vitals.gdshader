shader_type canvas_item;
render_mode unshaded;
uniform sampler2D insignia : source_color, filter_linear;
uniform vec3 level=vec3(1.,0.,1.);
uniform vec3 trail=vec3(1.,0.,1.);
uniform float divisions=5.;

float grain(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float edge(float x,float limit){
	return 1.-smoothstep(limit-.36,limit+.36,x);
}

vec4 strip(vec2 p,float length_px,float amount,float recent,vec3 jewel,float dirt,bool ticks){
	float x=p.x;
	float y=abs(p.y);
	// Narrow fluted end cap with a raised lip.
	float tip=x-length_px;
	float d=max(max(y-5.8,tip-6.),-x-15.);
	d=max(d,tip+y-8.4);
	float shadow=1.-smoothstep(0.,4.8,d);
	vec3 brass=mix(vec3(.32,.25,.14),vec3(.84,.74,.49),.5+.34*sin(p.y*1.18)+.16*dirt);
	vec3 color=mix(vec3(.085,.069,.05),brass,edge(abs(d+1.12),.54));
	color=mix(color,vec3(.22,.17,.105),edge(d,-1.8));
	color=mix(color,brass,edge(abs(tip-2.8),.75)*edge(y,4.6));
	color=mix(color,vec3(.057,.049,.04),edge(abs(tip-1.1),.55)*edge(y,4.));
	float inside=edge(y,3.73)*edge(tip,0.)*step(0.,x);
	float bevel=1.-.46*pow(clamp(y/3.8,0.,1.),2.);
	float filigree=.026*sin(x*.058+p.y*1.7)+.047*dirt;
	vec3 wine=vec3(.072,.065,.058)+jewel*.15;
	vec3 fill=jewel*(bevel+filigree)+vec3(.10,.073,.045)*edge(abs(p.y+2.45),.53);
	vec3 gold=vec3(.96,.72,.25)*(bevel+filigree);
	float head=amount*length_px;
	vec3 channel=mix(wine,gold,edge(x,recent*length_px));
	channel=mix(channel,fill,edge(x,head));
	if(amount>.003 && amount<.999){
		channel+=vec3(.36,.30,.18)*exp(-abs(x-head)*1.1);
	}
	if(ticks){
		float pos=fract(x*divisions/length_px);
		float notch=min(pos,1.-pos)*length_px/divisions;
		channel*=1.-.8*edge(notch,1.)*smoothstep(.6,2.9,p.y);
	}
	color=mix(color,channel,inside);
	color+=vec3(.045,.04,.025)*dirt*(1.-inside);
	return vec4(color,mix(.53*shadow,1.,edge(d,0.)));
}

void fragment(){
	vec2 p=UV*vec2(510.,106.);
	float grit=grain(floor(p*1.5))*2.-1.;
	vec4 ink=vec4(0.);
	float x=p.x-86.;
	if(p.y<47.5){
		ink=strip(vec2(x,p.y-40.),354.,level.r,trail.r,vec3(.72,.102,.115),grit,false);
	}else if(p.y<62.5){
		ink=strip(vec2(x,p.y-55.),223.,level.g,level.g,vec3(.145,.375,.692),grit,false);
	}else{
		ink=strip(vec2(x,p.y-70.),269.,level.b,trail.b,vec3(.32,.61,.244),grit,true);
	}
	vec2 q=p-vec2(58.,55.);
	float r=length(q);
	float a=atan(q.y,q.x);
	float metal=.48+.24*cos(a+1.9)+.085*grit+.09*sin(27.*a);
	vec3 bronze=mix(vec3(.22,.15,.07),vec3(.93,.82,.52),metal);
	if(r<37.){
		float disk=edge(r,29.);
		vec3 relief=texture(insignia,(vec2(58.,49.)+q*1.56)/vec2(textureSize(insignia,0))).rgb;
		vec3 c=mix(vec3(.058,.047,.035),bronze,edge(abs(r-27.7),.96));
		c=mix(c,bronze*.84,edge(abs(r-24.5),.67));
		c=mix(c,bronze,edge(abs(r-26.),.55)*smoothstep(.12,.95,cos(a*48.)));
		c=mix(c,relief*vec3(.86,.84,.78),edge(r,22.7));
		float shade=.48*(1.-smoothstep(28.,36.,r));
		ink.rgb=mix(ink.rgb*(1.-shade),c,disk);
		ink.a=max(ink.a,max(disk,shade));
	}
	COLOR=ink;
}
