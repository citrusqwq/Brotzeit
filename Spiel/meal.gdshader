shader_type spatial;
render_mode cull_disabled;
uniform sampler2D flecks : source_color, filter_nearest, repeat_disable;
uniform float fill;
varying vec3 grain_pos;

void vertex() {
	VERTEX.y *= fill;
	grain_pos = VERTEX;
}

float noise_at(vec3 p) {
	p = fract(p*.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

void fragment() {
	vec3 p = grain_pos*32.;
	float grain = noise_at(floor(p));
	float fine = noise_at(floor(p*2.7));
	float h = clamp(grain_pos.y*.9 + (grain-.5)*.043,0.,fill);
	vec3 base = texture(flecks,vec2(h,.5)).rgb;
	ALBEDO = base*(.48+.92*grain+.39*fine);
	ROUGHNESS = .91;
}
