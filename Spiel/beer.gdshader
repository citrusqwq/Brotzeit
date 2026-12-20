shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec2 profile[8];
uniform vec3 up;
uniform float height;
uniform float base;
uniform float level;
uniform float head;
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

void fragment() {
	float t=(local.y-base)/height;
	float depth=level-dot(up,local);
	if(lid>.5){
		if(t<0. || t>1.) discard;
		float r=profile[0].y;
		for(int i=1;i<8;i++){
			r=mix(r,profile[i].y,clamp((t-profile[i-1].x)/(profile[i].x-profile[i-1].x),0.,1.));
		}
		if(length(local.xz)>r) discard;
	}else if(depth<0.) discard;
	float edge=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	vec3 beer=mix(vec3(.64,.103,.001),vec3(1.55,.59,.006),pow(1.-edge,.75));
	beer*=1.24-.28*sin(local.y*1.65);
	vec3 cream=vec3(1.5,1.26,.91)*(.84+.16*edge);
	ALBEDO=mix(cream,beer,smoothstep(head,head+.02,depth));
}
