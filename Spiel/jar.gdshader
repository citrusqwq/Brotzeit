shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Pale bottle glass. Two elongated window reflections trace the curved sides.
uniform bool sealed=false;

void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = pow(1.0 - abs(dot(VIEW, n)), 3.2);
	float window = smoothstep(.905,.922,n.x) * (1.-smoothstep(.936,.95,n.x));
	window += smoothstep(-.83,-.80,n.x) * (1.-smoothstep(-.76,-.73,n.x));
	float gloss = window * (1.-smoothstep(.54,.91,abs(n.y))) * (.26+.74*UV.y);
	float rim = smoothstep(.89,.99,UV.y)+.38*(1.-smoothstep(.022,.08,UV.y));
	ALBEDO = mix(vec3(.25,.55,.57),vec3(.96,1.,.94),min(1.,gloss+edge+rim*.72));
	ALPHA = (.055+.56*edge+.68*gloss+.22*rim)*(FRONT_FACING ? 1. : .38);
	if (sealed) {
		// Oval paper seal with a little wheat ear on the front.
		vec2 q = (UV-vec2(.88,.431))*vec2(9.8,4.6);
		float r = length(q);
		float stalk = abs(q.x) < .043 && abs(q.y)<.68 ? 1. : 0.;
		vec2 leaf = vec2(abs(q.x)-.19,mod(q.y-abs(q.x)*.75+.32,.31)-.155);
		float seed = length(leaf*vec2(6.6,10.))<1. && abs(q.y)<.53 ? 1. : 0.;
		vec3 print_color = mix(vec3(.96,.75,.41),vec3(.29,.057,.006),max(max(stalk,seed),step(.84,r)));
		ALBEDO=mix(ALBEDO,print_color,1.-smoothstep(.96,1.,r));
		ALPHA=max(ALPHA,1.-smoothstep(.96,1.,r));
	}
}
