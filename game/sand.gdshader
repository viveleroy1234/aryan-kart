shader_type spatial;
render_mode unshaded, cull_disabled;

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float patches(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),
		mix(grain(i+vec2(0,1)),grain(i+vec2(1)),f.x),f.y);
}

void fragment() {
	vec2 p = floor(UV*8.)/8.;
	float grit = grain(p*8.)-.5;
	float streak = patches(p*vec2(2.8,.34));
	float wet = patches(p*vec2(.31,.17))+.23*(streak-.5)+.12*grit;
	float line = p.x+.68*sin(p.y*.126)+.21*sin(p.y*.3);
	float rut = abs(abs(mod(line+2.7,5.4)-2.7)-.93);
	float tire = (1.-smoothstep(.10,.29,rut))*(.36+.64*streak);
	float edge = smoothstep(6.6,10.6,abs(p.x)+streak);
	vec3 sand = mix(vec3(.78,.65,.45),vec3(.39,.28,.19),wet);
	sand += edge*.105+grit*.069+(streak-.5)*.09-tire*.135;
	float pool = smoothstep(.83,.88,wet+.11*tire-.14*edge);
	vec3 reflection = mix(vec3(.39,.39,.33),vec3(.63,.67,.64),grain(vec2(floor(p.x),p.y)));
	ALBEDO = mix(sand,reflection,pool*.83);
}
