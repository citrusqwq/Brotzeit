shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec2 profile[8];
uniform vec3 up;
uniform float height;
uniform float base;
uniform float level;
uniform float head;
uniform float tilt;
varying vec3 local;
varying float lid;

void vertex() {
	lid=step(1.5,UV.x);
	if(lid>.5){
		vec3 u=normalize(cross(up,vec3(1.,0.,0.)));
		VERTEX=up*level+u*VERTEX.x+cross(up,u)*VERTEX.z;
	}
	local=VERTEX;
}

// A broken raft of foam viewed through the mouth of the glass.
float hash(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 cell=floor(p);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),f.x),
	           mix(hash(cell+vec2(0,1)),hash(cell+vec2(1)),f.x),f.y);
}

void fragment() {
	float t=(local.y-base)/height;
	float depth=level-dot(up,local);
	if(lid>.5){
		if(t<0. || t>1.) discard;
		float r=profile[0].y;
		for(int i=1;i<8;i++){
			r=mix(r,profile[i].y,clamp((t-profile[i-1].x)/(profile[i].x-profile[i-1].x),0.,1.));
		}
		float gap=r-length(local.xz);
		if(gap<0.) discard;
		vec2 p=vec2(local.x,local.z*up.y-local.y*up.z);
		float lacing=.54*noise2(p*4.)+.3*noise2(p*12.)+.16*noise2(p*44.);
		float grain=noise2(p*130.);
		float foam=lacing+.22*(1.-smoothstep(.0,.08,gap))+.16*grain;
		float threshold=.32+.43*smoothstep(.15,1.52,tilt);
		vec3 amber=mix(vec3(.85,.21,.01),vec3(1.65,.62,.025),lacing);
		vec3 top=vec3(1.46,1.13,.69)*(.75+.25*grain+.18*lacing);
		ALBEDO=mix(amber,top,smoothstep(threshold-.09,threshold+.06,foam));
		ALBEDO+=.35*smoothstep(.77,.91,grain);
	}else{
		if(depth<0.) discard;
		float edge=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
		vec3 beer=mix(vec3(.64,.103,.001),vec3(1.55,.59,.006),pow(1.-edge,.75));
		beer*=1.24-.28*sin(local.y*1.65);
		vec3 cream=vec3(1.5,1.26,.91)*(.84+.16*edge);
		ALBEDO=mix(cream,beer,smoothstep(head,head+.02,depth));
	}
}
